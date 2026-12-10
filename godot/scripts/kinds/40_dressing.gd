# BUILDING DRESSING (8.3, the living city), part 1 of 4: shared bits + the dev camera.
# The 40_ files make Neo Antalya's buildings look lived in (see godot/CITY_KIT.md):
#   40_dressing.gd   shared helpers (floors, colours) + --dressshots (dev: many close-ups in one run)
#   40_shops.gd      shopfronts on the street walls: a lit sign with a real Turkish shop word (E · OKU), a striped
#                    awning, a shop window that glows after dark, a door; goods outside some (manav, çiçekçi, fırın)
#   40_upper.gd      the floors above: balconies (laundry, plants), AC units, satellite dishes, flower boxes, shutters,
#                    Turkish flags, wall lamps
#   40_roofs.gd      flat roofs: Antalya's solar water heaters, water tanks, antennas, a few roof gardens
#   40_walls.gd      posters, a faded painted ad, graffiti from Sehir.graffiti, on side and back walls
# Everything is batched Kit atlas (solid / cut / night layers), so the 40_ kinds add no material of their own.
# Tile and helper names start with "dressing_".
extends RefCounted

const STOREY := 3.05         # city.glb's towers: a band of windows every ~3 m (B58: 9 m = 3 floors, B66: 21.7 m = 7)
const REGIONS := ["downtown", "beach", "westbank", "riverside", "park"]

static func register() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dressshots=") or a.begins_with("--dressprobe="):
			var n := DevShots.new(); n.spec = a.substr(13); n.probe = a.begins_with("--dressprobe=")
			n.process_mode = Node.PROCESS_MODE_ALWAYS
			Props.me.add_child.call_deferred(n)

# dev: --dresstris prints every variant's triangle count (the budget is per builder, CITY_KIT.md section 6)
static func dressing_tris(id: String, meshes: Array) -> Array:
	if "--dresstris" in OS.get_cmdline_user_args():
		print("DRESSTRIS %s %s" % [id, str(meshes.map(func(m): return (m as ArrayMesh).get_faces().size() / 3))])
	return meshes

# ---------------------------------------------------------------- shared shapes (solid only: a "cut" surface costs
# every cell a draw call)
# a flat round dish (n-gon), both sides: centre c, half axes ax / ay
static func dressing_disc(m: Kit.Mesher, c: Vector3, ax: Vector3, ay: Vector3, col: Color, n := 8) -> void:
	for k in n:
		var a := TAU * k / n; var b := TAU * (k + 1) / n
		var p := c + ax * cos(a) + ay * sin(a); var q := c + ax * cos(b) + ay * sin(b)
		m.tri(c, p, q, col); m.tri(c, q, p, col)

# washing on a line: a row of shirts, towels and trousers (flat pieces, both sides), hanging under the line at y
static func dressing_washing(m: Kit.Mesher, x0: float, x1: float, y: float, z: float) -> void:
	var cols := [Color("f4f4f0"), Color("4a7ac8"), Color("e8a23a"), Color("d24a5a"), Color("7cc0a0"), Color("f0d4e0")]
	var x := x0 + .05; var k := 0
	while x < x1 - .2:
		var w: float = [.36, .26, .3, .18, .4, .24][k % 6]; var h: float = [.5, .62, .4, .26, .56, .36][k % 6]
		w = minf(w, x1 - x)
		m.board(Vector3(x + w * .5, y - h * .5, z), w, h, cols[k % cols.size()], true)
		x += w + .08; k += 1

# ---------------------------------------------------------------- buildings
# the floor bases ABOVE the ground floor (y over the street), from the building's real height
static func dressing_floors(b: Dictionary) -> Array:
	var h := float(b["h"])
	var n := maxi(1, roundi(h / STOREY))
	var out := []
	for k in range(1, n): out.append(h * k / n)
	return out

# buildings the dressing leaves alone: the special blocks' own buildings (Old Soul's café, the capitol, the bazaar,
# the arena) and the suburb houses (pitched roofs, no shops)
static func dressing_skip(b: Dictionary) -> bool:
	if b["house"]: return true
	var blk: int = b["block"]
	return blk >= 0 and str(CityMap.blocks[blk]["special"]) != ""

# a placement's local +x on the ground (Props: yaw turns the model's +z towards `out`)
static func dressing_side(yaw: float) -> Vector2: return Vector2(cos(yaw), -sin(yaw))

# ---------------------------------------------------------------- shops (shared: upper floors and posters keep off them)
const SHOP_SPACING := 4.2
const SHOP_OFF := .02
const SHOP_CORNER := 1.5
const SHOP_SHARE := .7

# does this face of a building look onto a street? (wall_slots' "front" is only the face towards the NEAREST street;
# a corner building faces two.) Straight out from the face's middle: a road before another building / water / 20 m.
static var _faces := {}          # building id * 4 + face -> bool (plain values: harmless across a reload)
static func dressing_street_face(bi: int, face: int) -> bool:
	var key := bi * 4 + face
	if _faces.has(key): return _faces[key]
	var b: Dictionary = CityMap.buildings[bi]
	var o: Vector2 = [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)][face]
	var mid := Vector2(b["x"], b["z"]) + o * Vector2(b["hw"], b["hd"])
	var yes := false
	for d in [1.5, 4.0, 7.0, 10.0, 13.0, 16.0, 20.0]:
		var sf := CityMap.surface(mid.x + o.x * d, mid.y + o.y * d)
		if sf == CityMap.ROAD: yes = true; break
		if sf == CityMap.BUILDING or sf == CityMap.WATER or sf == CityMap.OTHER: break
	_faces[key] = yes
	return yes

static func dressing_streetside(s: Dictionary) -> bool:
	return s["front"] or dressing_street_face(s["b"], s["face"])

# would this wall slot hold a shopfront? (40_shops' own rule; Props may still drop one later, so this is the safe side)
static func dressing_is_shop_slot(s: Dictionary) -> bool:
	if s["surf"] == CityMap.GRASS or not dressing_streetside(s): return false
	var b: Dictionary = CityMap.buildings[s["b"]]
	if dressing_skip(b) or float(b["h"]) < 4.5: return false
	var p: Vector2 = s["pos"]
	return CityMap.roll(p.x, p.y, "dressing_shop") <= SHOP_SHARE

# (callers ask only for street-side faces: dressing_streetside)
# is there a shop candidate on this building's face within `reach` m of p (along the wall)? Same slot maths as
# CityMap.wall_slots, so it works across cell borders.
static var _shopq := {}          # building id * 4 + face -> [along-wall axis, shop centres] (plain values)
static func dressing_shop_near(b: Dictionary, face: int, p: Vector2, reach: float) -> bool:
	if dressing_skip(b) or float(b["h"]) < 4.5: return false
	var key := int(b["id"]) * 4 + face
	if not _shopq.has(key):
		var c := Vector2(b["x"], b["z"]); var hs := Vector2(b["hw"], b["hd"])
		var o: Vector2 = [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)][face]
		var al := Vector2(-o.y, o.x)
		var w: float = (hs.x if face % 2 == 0 else hs.y) * 2.0
		var mid := c + o * (hs + Vector2(SHOP_OFF, SHOP_OFF))
		var half := w * .5 - SHOP_CORNER
		var qs := PackedVector2Array()
		if half >= 0.0:
			var n := int(floor(half * 2.0 / SHOP_SPACING)) + 1
			for i in n:
				var q := mid + al * ((i - (n - 1) * .5) * SHOP_SPACING)
				if CityMap.roll(q.x, q.y, "dressing_shop") <= SHOP_SHARE: qs.append(q)
		_shopq[key] = [al, qs]
	var e: Array = _shopq[key]
	for q in (e[1] as PackedVector2Array):
		if absf((q - p).dot(e[0])) < reach: return true
	return false

# ---------------------------------------------------------------- the real facade (city.glb), one ray each
# Footprints are boxes; real facades have ledges, recesses and setbacks. Where is the wall behind a wall slot at
# height y? Returns the point on the wall (x, z) or Vector2.INF (no wall there: a setback, an arcade, a passage).
static func dressing_wall_at(p: Vector2, out: Vector2, y: float, tol := .45) -> Vector2:
	if Props.me == null or not is_instance_valid(Props.me.world): return p
	var space := Props.me.world.get_world_3d().direct_space_state
	if space == null: return p
	var a := Vector3(p.x + out.x * 1.2, y, p.y + out.y * 1.2)
	var q := PhysicsRayQueryParameters3D.create(a, a - Vector3(out.x, 0, out.y) * (1.2 + tol + .05)); q.collision_mask = Props.NOT_PROPS
	var h := space.intersect_ray(q)
	if h.is_empty() or not CityMap._is_city(h["collider"]): return Vector2.INF
	var w := Vector2(h["position"].x, h["position"].z)
	if (w - p).dot(out) > tol: return Vector2.INF            # something sticks out far in front of the footprint
	return w

# the real roof under (x, z) near the baked roof height h: its y, or INF (no flat roof there: a step, a dome, a hole)
static func dressing_roof_at(x: float, z: float, h: float) -> float:
	if Props.me == null or not is_instance_valid(Props.me.world): return h
	var space := Props.me.world.get_world_3d().direct_space_state
	if space == null: return h
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, h + 1.5, z), Vector3(x, h - 1.0, z)); q.collision_mask = Props.NOT_PROPS
	var r := space.intersect_ray(q)
	if r.is_empty() or not CityMap._is_city(r["collider"]) or (r["normal"] as Vector3).y < .9: return INF
	if absf(r["position"].y - h) > .4: return INF
	return r["position"].y

# ---------------------------------------------------------------- text into the atlas
static var _tw := {}         # tile name -> [ink width px, tile width px] (plain ints, survives a reload harmlessly)

# a word on a plate: `bg` fill (see-through if a = 0), the letters centred on their INK (Turkish dots and cedillas
# included), optional 1 px outline (graffiti) and frame. Height h px (16 holds px 12 capitals with İ / Ç).
static func dressing_text(name: String, text: String, bg: Color, fg: Color, h := 16, outline := Color(0, 0, 0, 0), frame := Color(0, 0, 0, 0)) -> String:
	if Kit.has_tile(name): return name
	var src := Kit.text_image(text, {"px": 12, "fg": fg, "pad": 0})
	var y0 := src.get_height(); var y1 := -1; var x1 := 0
	for y in src.get_height():
		for x in src.get_width():
			if src.get_pixel(x, y).a > .5: y0 = mini(y0, y); y1 = maxi(y1, y); x1 = maxi(x1, x)
	if y1 < 0: y0 = 0; y1 = 0
	var ink := Rect2i(0, y0, x1 + 1, y1 - y0 + 1)
	var pad := 4 if outline.a > 0 else 3
	var w := ink.size.x + pad * 2
	_tw[name] = [ink.size.x + 2, int(ceil(w / 8.0)) * 8]
	return Kit.tile(name, w, h, func(i: Image):
		i.fill(bg)
		if frame.a > 0: Kit.p_frame(i, frame)
		var at := Vector2i((i.get_width() - ink.size.x) / 2, (h - ink.size.y) / 2) - ink.position
		if outline.a > 0:
			var o := Kit.text_image(text, {"px": 12, "fg": outline, "pad": 0})
			for d in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1), Vector2i(1, 1)]: i.blend_rect(o, Rect2i(Vector2i.ZERO, o.get_size()), at + d)
		i.blend_rect(src, Rect2i(Vector2i.ZERO, src.get_size()), at))

# the width / height of a dressing_text tile's useful part (for sizing the quad that shows it) and its UV share
static func dressing_aspect(name: String) -> float:
	var t = _tw.get(name, [16, 16])
	return float(t[1]) / 16.0

# ---------------------------------------------------------------- planners (shared by several kinds, cached per cell)
# One deterministic plan per cell for each family; every kind of the family takes its own type out of it, so two kinds
# never put things on the same spot of a wall (their own "overlap" is off: Props' overlap test only knows one height band).
static var _plans := {}
static func dressing_plan(family: String, rect: Rect2, maker: Callable) -> Array:
	var key := "%s|%d|%d" % [family, int(rect.position.x), int(rect.position.y)]
	if _plans.has(key): return _plans[key]
	if _plans.size() > 400: _plans.clear()
	var out: Array = maker.call(rect)
	_plans[key] = out
	return out

# placements of one type out of a family plan
static func dressing_take(plan: Array, type: String) -> Array:
	return plan.filter(func(p): return p["type"] == type)

# --dressshots=DIR;name,hour,camx,camy,camz,tx,ty,tz;name2,...  (dev, windowed, with --savedir=): a free camera
# close-up per entry at that hour (she is moved under the look-at point so the cells there get built), no HUD.
# Many shots in ONE run (builders share Kaan's screen), then the orderly quit.
class DevShots extends Node:
	var spec := ""
	var probe := false
	func _ready() -> void:
		if probe: _probe()
		else: _run()
	# --dressprobe=x,z,dx,dz[,top]: how far a wall is at every 10 cm of height (rays along dx,dz from 3 m before x,z):
	# the facade's ledges and window recesses, so wall props sit ON the wall, not in it (headless is fine)
	func _probe() -> void:
		for _i in 4: await get_tree().physics_frame
		var v := spec.split_floats(",")
		var d := Vector3(v[2], 0, v[3]).normalized(); var top := v[4] if v.size() > 4 else 10.0
		var space := Props.me.world.get_world_3d().direct_space_state
		var line := ""
		var y := 0.0
		while y <= top:
			var a := Vector3(v[0], y, v[1]) - d * 3.0
			var q := PhysicsRayQueryParameters3D.create(a, a + d * 6.0); q.collision_mask = Props.NOT_PROPS
			var h := space.intersect_ray(q)
			line += " %.1f:%s" % [y, ("%.2f" % (a.distance_to(h["position"]) - 3.0)) if h else "-"]
			y += .1
		print("DRESSPROBE", line)
		get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
	func _run() -> void:
		var parts := spec.split(";"); var dir := parts[0]
		await get_tree().create_timer(.6).timeout
		var main := get_tree().current_scene
		var hs := get_tree().root.find_children("*", "Hud", true, false)
		if hs.size() and main and main.has_method("_dev_clear"): await main._dev_clear(hs[0])
		var cam := Camera3D.new(); cam.fov = 60.0; cam.far = 400.0
		Props.me.world.add_child(cam)
		var jobs := []
		for i in range(1, parts.size()):
			var v := parts[i].split(",")
			if v[0].begins_with("@"): jobs.append_array(await _auto(v))
			else: jobs.append(v)
		for v in jobs:
			if v.size() < 8: continue
			var t := Vector3(float(v[5]), float(v[6]), float(v[7]))
			var torii: Node3D = Props.me.torii
			if SkyCycle.me: SkyCycle.me._pin_h = float(v[1]); SkyCycle.me._tick(true)
			var tw := 0.0
			while tw < 6.0:
				torii.global_position = Vector3(t.x, CityMap.terrain_y(t.x, t.z) + .2, t.z)
				await get_tree().process_frame
				tw += get_process_delta_time()
				if tw > 1.5 and Props.me._todo.is_empty(): break
			cam.global_position = Vector3(float(v[2]), float(v[3]), float(v[4])); cam.look_at(t)
			cam.make_current()
			for n in get_tree().root.find_children("*", "CanvasLayer", true, false): (n as CanvasLayer).visible = false
			for _k in 4: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var path := "%s/%s.png" % [dir, v[0]]
			get_tree().root.get_texture().get_image().save_png(path)
			print("DRESSSHOT ", path, " ", Props.me.info().substr(0, 220))
		get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
	# @kind,hour,n,x,z,camdist,camh,lookh[,side]: shots of the n placements of a kind nearest (x, z), each with a
	# different variant first, the camera camdist m out in front of it (and `side` m along the wall), camh m up
	func _auto(v: PackedStringArray) -> Array:
		var id := v[0].substr(1); var n := int(v[2]); var c := Vector2(float(v[3]), float(v[4]))
		var torii: Node3D = Props.me.torii
		var tw := 0.0
		while tw < 8.0:
			torii.global_position = Vector3(c.x, CityMap.terrain_y(c.x, c.y) + .2, c.y)
			await get_tree().process_frame
			tw += get_process_delta_time()
			if tw > 1.5 and Props.me._todo.is_empty(): break
		var k := Props.order.find(id)
		var all := []
		for key in Props.me._cells:
			var C: Dictionary = Props.me._cells[key]
			if k >= 0 and k < (C["plans"] as Array).size(): all.append_array(C["plans"][k])
		all.sort_custom(func(a, b): return Vector2(a["at"].x, a["at"].z).distance_to(c) < Vector2(b["at"].x, b["at"].z).distance_to(c))
		var pick := []; var seen := {}
		for p in all:
			if pick.size() < n and not seen.has(p.get("v", 0)): seen[p.get("v", 0)] = true; pick.append(p)
		for p in all:
			if pick.size() < n and not pick.has(p): pick.append(p)
		var out := []
		var sd := float(v[8]) if v.size() > 8 else 0.0
		for p in pick:
			var at: Vector3 = p["at"]; var yaw := float(p["yaw"])
			var f := Vector3(sin(yaw), 0, cos(yaw)); var s := Vector3(cos(yaw), 0, -sin(yaw))
			var cam := at + f * float(v[5]) + s * sd + Vector3(0, float(v[6]), 0); var t := at + Vector3(0, float(v[7]), 0)
			out.append(PackedStringArray(["%s_%s_%d_v%d" % [id, v[1], out.size(), int(p.get("v", 0))], v[1], str(cam.x), str(cam.y), str(cam.z), str(t.x), str(t.y), str(t.z)]))
		return out
