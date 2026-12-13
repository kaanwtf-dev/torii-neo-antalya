# Dev: --roadcheck (headless is fine): builds every Props cell of the city at once and looks for things standing where
# nothing may stand. Prints one line per find, then "ROADCHECK n=<things looked at> bad=<finds>", and quits.
#   ROAD   a solid prop / shop / stall / bench / rack ... with its footprint on a carriageway or the bridge deck
#   WALL   a shopfront with no wall behind it (a floating one)
#   BLDG   a ground prop standing more than .4 m inside a building's footprint
#   PAIR   two solid props (or a solid one and a shopfront) inside each other, also across cell borders
#   BODY   anything else with a collider in the way on a street at bumper height (the real city, stalls, quest things)
# Fine by design: parked vehicles at the curb ("road": true kinds, outside the traffic lanes), road marks (decals),
# signs and traffic lights ("block": true, on the kerb), animals, grass.
extends RefCounted

const SKIP := ["surfaces_", "life_cat", "life_dog", "life_pig", "life_gull", "life_crow", "grit_", "nature_grass", "nature_wild", "nature_reed",
	"dressing_upper", "dressing_roof", "dressing_wallart", "vic_plate", "coast_patch", "canopy_ivy", "nature_bougain", "brick_lit", "brick_bulbs", "brick_mural", "brick_ghost",
	"bustle_walk", "bustle_bike", "life_people"]      # (walkers and riders move; a street person belongs to their stall)
const GAP := .12

static func run(P: Props) -> void:
	P._frozen = true
	var tr := P.get_tree()
	for i in 240: await tr.physics_frame            # the city's own fixes (the airfield, the Capitol, Old Sacramento) finish first
	var all := build_all(P); var bad := 0
	await tr.physics_frame; await tr.physics_frame
	var boxes := {}                                # Vector2i (12 m) -> [[id, centre, half, axis x, lo, hi]]
	var n := 0
	var fl := [0, 0]                               # window flags: Turkish, Antalya
	for e in all:
		if e[0]["id"] == "dressing_upper" and int(e[1].get("v", 0)) in [9, 10]: fl[int(e[1]["v"]) - 9] += 1
	print("ROADCHECK window flags: %d Turkish, %d Antalya" % fl)
	for e in all:
		var K: Dictionary = e[0]; var p: Dictionary = e[1]; var id: String = K["id"]
		if SKIP.any(func(s): return id.begins_with(s)) or float(K.get("lift", 0.0)) > .5: continue
		n += 1
		var at: Vector3 = p["at"]; var yaw := float(p.get("yaw", 0.0)); var sc: float = float(p["scale"]) if p.get("scale") is float else 1.0
		var F := Props.footprint(K); var half: Vector2 = F[0]; var off: float = F[1]; var h := float(K.get("free_h", 1.4))
		var solid := Props.is_solid(K); var col = K.get("collider")
		if col is Dictionary: h = col["box"].y if col.has("box") else (col["cyl"] as Vector2).y
		half *= sc
		var ax := Vector2(cos(yaw), -sin(yaw)); var az := Vector2(sin(yaw), cos(yaw)); var c := Vector2(at.x, at.z) + az * off
		var why := ""
		if not K.get("road", false) and not K.get("block", false):
			for o in [Vector2.ZERO, Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				var q: Vector2 = c + ax * half.x * o.x + az * half.y * o.y
				if CityMap.surface(q.x, q.y) in [CityMap.ROAD, CityMap.DECK]: why = "ROAD"; break
		elif K.get("road", false) and CityMap.has_traffic(at.x, at.z): why = "ROAD lane"
		if why == "" and id == "dressing_shop" and not _wall(P, at, az): why = "WALL"
		if why == "" and id != "dressing_shop" and not id.begins_with("brick_") and not id.begins_with("vic_"):
			var b := CityMap.building_at(at.x, at.z)
			if b >= 0:
				var B: Dictionary = CityMap.buildings[b]
				if minf(B["hw"] - absf(at.x - B["x"]), B["hd"] - absf(at.z - B["z"])) > .4: why = "BLDG %d" % b
		if why == "" and solid and not id.begins_with("brick_") and not id.begins_with("vic_"):
			var k := Vector2i(int(floor(c.x / 12.0)), int(floor(c.y / 12.0)))
			for gx in [-1, 0, 1]:
				for gz in [-1, 0, 1]:
					for o in boxes.get(k + Vector2i(gx, gz), []):
						if at.y < o[5] and o[4] < at.y + h and _hit(c, half, ax, o[1], o[2], o[3]): why = "PAIR %s (%.1f %.1f)" % [o[0], o[1].x, o[1].y]; break
			if not boxes.has(k): boxes[k] = []
			(boxes[k] as Array).append([id, c, half, ax, at.y, at.y + h])
		if why != "": bad += 1; print("ROADCHECK %s %s at (%.1f, %.1f, %.1f)" % [why, id, at.x, at.y, at.z])
	var b2 := await _streets(P) + _city(P, all) + _reach(P)
	print("ROADCHECK n=%d bad=%d" % [n, bad + b2])
	tr.quit()

# every Props cell of the city at once: [[kind, placement], ...] (decals left out)
static func build_all(P: Props) -> Array:
	P._frozen = true; P._read_settings()
	var all := []
	for cx in range(-9, 4):
		for cz in range(-7, 6):
			var key := Vector2i(cx, cz)
			if P._cells.has(key): P._free_cell(key)
			var C := P._new_cell(key)
			while C["next"] < P.order.size(): P._plan(C, key)
			for i in P.order.size():
				var K: Dictionary = P.kinds[P.order[i]]
				if not K.get("decal", false):
					for p in C["plans"][i]: all.append([K, p])
			for u in P._units(C):
				if u >= P.BAND_UNIT: while not P._show_band(C, u - P.BAND_UNIT): pass
				else: P._show(C, u)
	return all

static func _wall(P: Props, at: Vector3, out: Vector2) -> bool:
	var w := P.world.get_world_3d().direct_space_state; var o := Vector3(out.x, 0, out.y); var a := at + o * 1.2 + Vector3.UP * 1.5
	var q := PhysicsRayQueryParameters3D.create(a, a - o * 1.8); q.collision_mask = Props.NOT_PROPS
	return not w.intersect_ray(q).is_empty()

# two boxes on the ground (centre, half, x axis), a little slack: do they overlap?
static func _hit(c: Vector2, h: Vector2, a: Vector2, d: Vector2, g: Vector2, b: Vector2) -> bool:
	for n in [a, Vector2(-a.y, a.x), b, Vector2(-b.y, b.x)]:
		var r := h.x * absf(a.dot(n)) + h.y * absf(Vector2(-a.y, a.x).dot(n)) + g.x * absf(b.dot(n)) + g.y * absf(Vector2(-b.y, b.x).dot(n))
		if absf((d - c).dot(n)) > r - GAP: return false
	return true

# 9.6: can she walk to it? The flat city flooded metre by metre from her spawn (everything solid counts, props too): every
# mission step, pickup, delivery, quest giver, quest step, plaque, tutor, hotspot, shop, shrine and chest within 2.5 m of it
static func _reach(P: Props) -> int:
	var w := P.world.get_world_3d().direct_space_state; var sh := BoxShape3D.new(); sh.size = Vector3(.7, 1.0, .7)
	var q := PhysicsShapeQueryParameters3D.new(); q.shape = sh; q.collision_mask = 0xFFFFFFFF
	var seen := {}; var go := [Vector2i(-24, -8)]; seen[go[0]] = true
	while not go.is_empty():
		var c: Vector2i = go.pop_back()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n := c + d
			if seen.has(n) or n.x < -199 or n.x > 128 or n.y < -244 or n.y > 200: continue
			q.transform = Transform3D(Basis(), Vector3(n.x, 1.1, n.y))
			if w.intersect_shape(q, 4).any(func(h): return h["collider"] is StaticBody3D): continue
			seen[n] = true; go.append(n)
	var T := []
	var add := func(nm: String, x, z) -> void: T.append([nm, float(x), float(z)])
	var J := func(f: String): return JSON.parse_string(FileAccess.get_file_as_string("res://assets/" + f))
	var i := 0
	for m in J.call("missions/missions.json")["missions"]:
		i += 1
		for st in m["steps"]:
			if st.has("x"): add.call("mission %d" % i, st["x"], st["z"])
			if st.get("to") is Array: add.call("mission %d to" % i, st["to"][0], st["to"][1])
		for k in m.get("pickups", []): add.call("mission %d pickup" % i, k["x"][0], k["z"][0])
	var Q: Dictionary = J.call("side/quests.json")
	for g in Q["QGIVERS"]: if float(g.get("y", 0.0)) < 1.0: add.call("giver " + g["id"], g["x"], g["z"])
	for qd in Q["QUESTS"]: for part in qd["parts"]: for st in part["steps"]:
		if st.has("x") and st.has("z") and float(st.get("y", 0.0)) < 1.0: add.call("quest " + qd["id"], st["x"], st["z"])
		for k in ["to", "from"]: if st.get(k) is Array: add.call("quest " + qd["id"], st[k][0], st[k][1])
		for k in ["pts", "path", "pickups", "stops", "cats"]:
			if st.get(k) is Array: for pt in st[k]: if pt is Array and pt.size() >= 2 and (pt.size() < 3 or not (pt[2] is float) or pt[2] < 1.0): add.call("quest %s %s" % [qd["id"], k], pt[0], pt[1])
	for a in [["hotspot", J.call("side/hotspots.json")["HOTSPOTS"]], ["tutor", J.call("side/tutors.json")["NPCS"]], ["tavla", J.call("side/tavla.json")["TVNPC"]], ["shop", J.call("side/shop.json")["VENDORS"]], ["god", J.call("story/story72.json")["gods"]], ["plaque", Tarih.data()]]:
		for e in a[1]: add.call(a[0] + " " + str(e.get("id", e.get("n", ""))), e["x"], e["z"])
	var I: Dictionary = J.call("items/items.json")
	for k in ["CHEST_SPOTS", "WSPOTS", "NZ_SPOTS"]: for e in I[k]: if e.size() < 3 or not (e[2] is float) or e[2] < 1.0: add.call(k, e[0], e[1])
	for e in Interactables.SIMIT + Interactables.FOUNTAINS + Spawner.STINK_SPOTS: add.call("E thing", e[0], e[1])
	var bad := 0; var n2 := 0
	for e in T:
		if e[1] < -197.0 or e[1] > 127.0 or e[2] < -243.0 or e[2] > 199.0: continue
		n2 += 1; var ok := false
		for dx in range(-3, 4): for dz in range(-3, 4):
			var c := Vector2i(roundi(e[1]) + dx, roundi(e[2]) + dz)
			if Vector2(c).distance_to(Vector2(e[1], e[2])) <= 2.9 and seen.has(c): ok = true
		if not ok: bad += 1; print("ROADCHECK REACH %s at (%.1f, %.1f)" % e)
	print("ROADCHECK reach: %d cells, %d spots, bad=%d" % [seen.size(), n2, bad])
	return bad

# 9.6: the big things against each other: baked buildings, the landmarks, the mall's towers, trees and lamp posts, and the
# solid props against all of them. STREET = a building reaches into a street, OVER = two footprints in each other,
# TREE / LAMP = one in a wall, on a street or in the next one, IN = a prop inside a landmark or a tree
static func _city(P: Props, all: Array) -> int:
	var bad := 0; var R := []                        # [name, Rect2]
	for b in CityMap.buildings: if b["x"] < 400.0 and b["id"] != 42: R.append(["bld%d" % b["id"], b["rect"]])
	for t in Bulvar.TOWERS: R.append([t[0], t[1]])
	R.append(["kongre", Kongre.BODY]); R.append(["kongre_door", Kongre.PORT]); R.append(["zig", Sacramento.ZIG]); R.append(["calstrs", Sacramento.CAL]); R.append(["garage", Sacramento.POD])
	for t in Carsi.solids(): R.append(t)
	for q in EskiSehir.BLOCKS + Airfield.BLOCKS: R.append(["old_air", Rect2(q[0] - q[2], q[1] - q[3], q[2] * 2.0, q[3] * 2.0)])
	var say := func(w: String) -> void: print("ROADCHECK ", w)
	for i in R.size():
		var r: Rect2 = (R[i][1] as Rect2).grow(-.15); var hit := Vector2.INF
		for a in 17: for q in [Vector2(r.position.x + r.size.x * a / 16.0, r.position.y), Vector2(r.position.x + r.size.x * a / 16.0, r.end.y), Vector2(r.position.x, r.position.y + r.size.y * a / 16.0), Vector2(r.end.x, r.position.y + r.size.y * a / 16.0)]:
			if q.x > -200.0 and q.x < 99.0 and CityMap._on_street(q.x, q.y): hit = q
		if hit != Vector2.INF: bad += 1; say.call("STREET %s at %s" % [R[i][0], hit])
		for j in i:
			if [R[j][0], R[i][0]] in [["bld32", "gokdelen"], ["kongre", "kongre_door"]]: continue
			if r.intersects((R[j][1] as Rect2).grow(-.15)) and not (R[i][0] == "old_air" and R[j][0] == "old_air"): bad += 1; say.call("OVER %s / %s %s" % [R[i][0], R[j][0], r])
	var T := []                                      # [kind, at, radius]
	for h: Vector3 in Kongre.me._homes: T.append(["TREE", Vector2(h.x, h.z), h.y])
	for h: Vector3 in Bulvar.me.trees: T.append(["TREE", Vector2(h.x, h.z), h.y])
	for h: Vector3 in Carsi.me.trees: T.append(["TREE", Vector2(h.x, h.z), h.y])
	for l in CityMap.lamp_posts: if l.y < 205.0 and l.x < 400.0: T.append(["LAMP", l, .14])
	for i in T.size():
		var p: Vector2 = T[i][1]; var why := ""
		for q in R: if (q[1] as Rect2).grow(float(T[i][2])).has_point(p): why = q[0]
		if CityMap.surface(p.x, p.y) == CityMap.ROAD: why = "street"
		for j in i: if p.distance_to(T[j][1]) < float(T[i][2]) + float(T[j][2]) + .3: why = "%s %s" % [T[j][0], T[j][1]]
		if why != "": bad += 1; say.call("%s at %s: %s" % [T[i][0], p, why])
	for e in all:
		var K: Dictionary = e[0]; var id: String = K["id"]; var at: Vector3 = e[1]["at"]
		if not Props.is_solid(K) or at.y > 2.0 or float(K.get("lift", 0.0)) > .5: continue
		var c := Vector2(at.x, at.z); var why := ""
		for t in Bulvar.TOWERS: if (t[1] as Rect2).has_point(c): why = t[0]
		if Kongre.BODY.has_point(c) or Kongre.PORT.has_point(c) or Sacramento.inside(c.x, c.y) or EskiSehir.inside(c.x, c.y): why = "landmark"
		for q in T: if q[0] == "TREE" and c.distance_to(q[1]) < float(q[2]) + .25: why = "tree %s" % q[1]
		if why != "": bad += 1; say.call("IN %s at %s: %s" % [id, at, why])
	say.call("city: %d footprints, %d trees + lamps, bad=%d" % [R.size(), T.size(), bad])
	return bad

# every street metre by metre: a box at bumper height, 4 m either side of the centre line
static func _streets(P: Props) -> int:
	var w := P.world.get_world_3d().direct_space_state; var sh := BoxShape3D.new(); sh.size = Vector3(1, 1.2, 1)
	var q := PhysicsShapeQueryParameters3D.new(); q.shape = sh; q.collision_mask = 0xFFFFFFFF
	var seen := {}; var bad := 0
	for x in range(-250, 100):
		for z in range(-244, 157):
			var s := CityMap.surface(x + .5, z + .5)
			if s != CityMap.ROAD and s != CityMap.DECK: continue
			if s == CityMap.ROAD and not (CityMap.is_road(x - .2, z + .5) and CityMap.is_road(x + 1.2, z + .5) and CityMap.is_road(x + .5, z - .2) and CityMap.is_road(x + .5, z + 1.2)): continue
			var y := 0.0 if s == CityMap.ROAD else CityMap.ground_y(x + .5, z + .5)
			if s == CityMap.DECK and absf(z + .5) > 4.0: continue
			q.transform = Transform3D(Basis(), Vector3(x + .5, y + 1.2, z + .5))
			for h in w.intersect_shape(q, 6):
				var o: Object = h["collider"]
				if not o is StaticBody3D: continue
				var id := str(o.get_meta("kit_prop", ""))
				if id != "" and (P.kinds[id].get("road", false) or P.kinds[id].get("block", false)): continue
				var k := "%d/%d" % [o.get_instance_id(), h["shape"]]
				if seen.has(k): continue
				seen[k] = 1; bad += 1
				print("ROADCHECK BODY %s at (%d, %d)" % [id if id != "" else str((o as Node).get_path()).right(70), x, z])
	return bad

# ---------------------------------------------------------------- --faceshots=DIR
static func _snap(m: Node, f: String) -> void:
	for i in 4: await m.get_tree().process_frame
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png(f)

static func _press(m: Node, k: Key) -> void:
	for on in [true, false]:
		var ev := InputEventKey.new(); ev.keycode = k; ev.physical_keycode = k; ev.pressed = on; Input.parse_input_event(ev); for i in 4: await m.get_tree().physics_frame
	await m.get_tree().physics_frame; await m.get_tree().physics_frame

static func shots(m: Node, p: CharacterBody3D, hud: Hud, dir: String) -> void:
	var tr := m.get_tree(); var W: Node3D = p.get_parent()
	await tr.create_timer(3.0).timeout
	await m.call("_dev_clear", hud)
	if Menus.me: Menus.me.close_patch()
	if "--facegrid" in OS.get_cmdline_user_args(): await _grid(m, p, hud, dir, W); tr.root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST); return
	if dir != "cards": await _places(m, p, hud, dir, W)      # (--faceshots=cards: only the cards test, works headless)
	# the reading cards
	hud.visible = true; p.call("snap_camera"); (p.find_children("*", "Camera3D", true, false)[0] as Camera3D).make_current()
	p.global_position = Vector3(113, 1, 60); await tr.create_timer(1.0).timeout
	for i in 40:                                       # the first-time dialogues out of the way
		await tr.create_timer(.1).timeout
		if hud.box.visible: hud.skip_say()
		await m.call("_dev_clear", hud)
	hud._rq.clear(); hud._rd.visible = false; hud._rd_seen.clear()
	for i in 6: hud.toast("🌙 [b]Kart %d.[/b] Night: more monsters, and meaner. [i]gece[/i] = night" % i, 6.0)
	hud.toast("🌙 [b]Kart 5.[/b] Night: more monsters, and meaner. [i]gece[/i] = night", 6.0)
	if dir != "cards": await _snap(m, dir + "/card.png")
	print("CARDS mode %s, %d waiting (want %d), secs %.1f, E free %s, prompt '%s'" % [Reading.label(), hud._rq.size(), hud.RQ_MAX, hud._rd_t, hud.read_takes_e(), Menus.me._prompt_text()])
	await _press(m, KEY_E); print("CARDS after E: %d waiting (want 2)" % hud._rq.size())
	var bike: Node3D = p.get("bike"); bike.global_position = p.global_position + Vector3(1.2, 0, 0); await _press(m, KEY_E)
	print("CARDS E beside the bike: on_bike %s (want true), %d waiting (want 2)" % [p.get("on_bike"), hud._rq.size()])
	p.set("bspeed", 12.0); await _press(m, KEY_E); print("CARDS E riding: on_bike %s (want true), %d waiting (want 1)" % [p.get("on_bike"), hud._rq.size()])
	p.set("bspeed", 0.0); await _press(m, KEY_E); print("CARDS E standing on the bike: on_bike %s (want false), %d waiting (want 1)" % [p.get("on_bike"), hud._rq.size()])
	await _press(m, KEY_ENTER); print("CARDS Enter: %d waiting (want 0), card %s" % [hud._rq.size(), hud._rd.visible])
	await tr.create_timer(hud._rd_t + 1.0).timeout; print("CARDS by itself: card up %s (want false), log %d" % [hud._rd.visible, Reading.lines.size()])
	tr.root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)

# 9.7.1 --faceshots=DIR --facegrid: every outfit of both bases with a look, front / 3/4 / left / right -> DIR/facegrid_male.png, _female.png
static func _grid(m: Node, p: CharacterBody3D, hud: Hud, dir: String, W: Node3D) -> void:
	var tr := m.get_tree()
	var cam := Camera3D.new(); cam.fov = 14; W.add_child(cam); cam.make_current()
	p.global_position = Vector3(110, 1, 60)
	hud.visible = false
	for c in tr.root.find_children("*", "CanvasLayer", true, false): if c is Menus: c.visible = false
	for kind in ["male", "female"]:
		var all := []
		for i in 8:
			var n := Npc.new(); W.add_child(n); n.setup(kind, "res://assets/npc/%s_%d.png" % [kind, i % 6], 1.0, p, 11 + i * 17); n.position = Vector3(112 + i * 4, 70, 50); n.base_y = 70.0; all.append(n); n.process_mode = Node.PROCESS_MODE_DISABLED
		await tr.create_timer(.5).timeout
		var C := 200; var sheet := Image.create(4 * C, all.size() * C, false, Image.FORMAT_RGB8)
		for i in all.size():
			var sk: Skeleton3D = all[i].find_children("*", "Skeleton3D", true, false)[0]
			var at: Vector3 = (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("head"))).origin + Vector3(0, .12, 0)
			var k := 0
			for v in [0.0, .7, PI * .5, -PI * .5]:
				all[i].rotation.y = v; cam.global_position = at + Vector3(0, .05, 2.0); cam.look_at(at); await tr.process_frame; await tr.process_frame; await RenderingServer.frame_post_draw
				var im := m.get_viewport().get_texture().get_image(); var q := mini(im.get_width(), im.get_height()); im = im.get_region(Rect2i((im.get_width() - q) / 2, 0, q, q)); im.resize(C, C); im.convert(Image.FORMAT_RGB8)
				sheet.blit_rect(im, Rect2i(0, 0, C, C), Vector2i(k * C, i * C)); k += 1
		sheet.save_png(dir + "/facegrid_%s.png" % kind)
		for n in all: n.queue_free()
	print("FACEGRID done")
	# and the places of 9.7.1's look-over: the TORİİ SULTAN's flag close and from the promenade, then K Caddesi (Carsi's own views)
	cam.fov = 55; cam.far = 600.0
	if SkyCycle.me: SkyCycle.me._pin_h = 13.0
	for v in [["mast", Vector3(-202.5, 18.6, -47.0), Vector3(-211.2, 19.2, -39.2)], ["mast_prom", Vector3(-189.0, 2.2, -28.0), Vector3(-211.2, 13.0, -50.0)]]:
		p.global_position = Vector3(-190, .4, -40); cam.global_position = v[1]; cam.look_at(v[2]); cam.make_current()
		await tr.create_timer(2.0).timeout; cam.make_current(); await _snap(m, dir + "/%s.png" % v[0])
	if Carsi.me and "--carviews" in " ".join(OS.get_cmdline_user_args()): await Carsi.me._dev_shots(dir)

static func _places(m: Node, p: CharacterBody3D, hud: Hud, dir: String, W: Node3D) -> void:
	var tr := m.get_tree()
	var cam := Camera3D.new(); cam.fov = 24; W.add_child(cam); cam.make_current()
	# the heads: copies of the three on the open sand, all round
	p.global_position = Vector3(110, 1, 60)
	var who := [["male", "res://assets/npc/male_base.png", -1], ["male", "res://assets/npc/male_2.png", 5], ["female", "res://assets/npc/female_1.png", 9], ["female", "res://assets/npc/female_base.png", -1]]
	var all := []
	for i in who.size():                              # up in the sky: nothing else in the picture
		var n := Npc.new(); W.add_child(n); n.setup(who[i][0], who[i][1], 1.0, p, who[i][2]); n.position = Vector3(112 + i * 4, 70, 50); n.base_y = 70.0; all.append(n); n.process_mode = Node.PROCESS_MODE_DISABLED
	hud.visible = false
	for c in tr.root.find_children("*", "CanvasLayer", true, false): if c is Menus: c.visible = false
	await tr.create_timer(.5).timeout
	for i in all.size():
		var sheet := Image.create(4 * 400, 400, false, Image.FORMAT_RGB8); var at: Vector3 = all[i].position + Vector3(0, 1.9, 0)
		var k := 0
		for v in [0.0, .8, PI * .5, -PI * .5]:
			all[i].rotation.y = v; cam.global_position = at + Vector3(0, .08, 2.1); cam.look_at(at); await tr.process_frame; await tr.process_frame; await RenderingServer.frame_post_draw
			var im := m.get_viewport().get_texture().get_image(); var q := mini(im.get_width(), im.get_height()); im = im.get_region(Rect2i((im.get_width() - q) / 2, 0, q, q)); im.resize(400, 400); im.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(im, Rect2i(0, 0, 400, 400), Vector2i(k * 400, 0)); k += 1
		sheet.save_png(dir + "/face_%d.png" % i)
	for n in all: n.queue_free()
	# the places
	cam.fov = 60
	for v in [["eczane", Vector3(3, 3.4, 88), Vector3(0, 1.2, 108)], ["flag", Vector3(-67, 5.5, 34), Vector3(-67, 6.6, 48)], ["street51", Vector3(-36, 6, -150), Vector3(-44, 1, -172)], ["chest", Vector3(-120, 5, -88), Vector3(-113, .5, -96)]]:
		p.global_position = Vector3(v[1].x + 3.0, 1, v[1].z); p.set("velocity", Vector3.ZERO)
		cam.global_position = v[1]; cam.look_at(v[2]); await tr.create_timer(2.5).timeout; await _snap(m, dir + "/%s.png" % v[0])
