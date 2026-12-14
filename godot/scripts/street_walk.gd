# Dev: --streetwalk[=foot,bike,overlap] (headless: add --fixed-fps 60). Monsters, street events and traffic off, every
# Props cell built, then:
#   foot     her real body walks the centre and both sides of every street between two crossings, round every block on its
#            pavement, over the bridge, Old Sac, the west bank, the parks, the airfield road, the suburbs, the new quarter
#            STOP = she can't go on (on a pavement: can't get round it either), LIFT = she's carried up, FALL, OFF = the walk ends elsewhere
#   bike     every street both ways
#   overlap  every prop, person, plaque, sign, stall, parked car against each other and against the whole visible city
#            (triangles, not boxes): CROSS = they go through each other, FLOAT / SUNK = bottom over / under the ground
# prints one line per find and "STREETWALK ... bad=N". ALLOW = fine by design, with the reason.
extends RefCounted

# (allowed: the bridge's own side wall, and the end of the Old Sacramento promenade at (-192, -101))
const SUB := 14                        # her physics steps per frame
static var bad := 0
static var _m: Node; static var P: Props; static var p: CharacterBody3D; static var hud: Hud
static var _seen := {}

static func calm(m: Node) -> void:             # --nospawn does the same in a normal run
	if Spawner.me: Spawner.me.enabled = false
	if Encounters.me: Encounters.me.process_mode = Node.PROCESS_MODE_DISABLED
	for n in m.get_tree().root.find_children("*", "LootGoblin", true, false): n.process_mode = Node.PROCESS_MODE_DISABLED
	for e in m.get_tree().get_nodes_in_group("enemies"): e.queue_free()
	if Carsi.me and Carsi.me.tram: Carsi.me.process_mode = Node.PROCESS_MODE_DISABLED; Carsi.me.tram.position = Vector3(-164, -40, -200)      # (put away: it moves)
	if WorldLife.me:
		for c in WorldLife.me.cars:
			if c is Dictionary and c.get("g") is Node3D: c["g"].visible = false
		WorldLife.me.cars.clear()

static func run(m: Node, props: Props, pl: CharacterBody3D, h: Hud, what: String) -> void:
	_m = m; P = props; p = pl; hud = h; bad = 0; _seen.clear()
	var tr := m.get_tree()
	for i in 240: await tr.physics_frame
	await m.call("_dev_clear", hud)
	calm(m)
	var all: Array = load("res://scripts/road_check.gd").build_all(P)
	await tr.physics_frame; await tr.physics_frame
	if what == "" or "overlap" in what: await _overlap(all)
	p.set_physics_process(false); p.set_process(false); Overlay.reset()
	if what == "" or "foot" in what: await _foot()
	if what == "" or "bike" in what: await _bike()
	print("STREETWALK bad=%d" % bad)
	tr.quit()

static func _say(k: String, t: String) -> void:
	if _seen.has(k): return
	_seen[k] = 1; bad += 1; print("STREETWALK ", t)

# ---------------------------------------------------------------- the routes: [name, "road" / "pave" / "path", points]
static func routes() -> Array:
	var o := []
	var X := CityMap.road_xs(); var Z := CityMap.road_zs()
	for x: float in X:
		var zs := [CityMap.grid_z0(x) + 1.0] + Z + [CityMap.GRID_Z1 - 1.0]
		for i in zs.size() - 1: for s: float in [0.0, -1.0, 1.0]:
			var side := s * (3.2 if CityMap.CAR_LINES.has(x) and zs[i] > -200.0 else 1.4)
			if zs[i + 1] - zs[i] > 3.0: o.append(["x%d" % x, "road", [Vector2(x + side, zs[i]), Vector2(x + side, zs[i + 1])]])
	for z: float in Z:
		var xs := [CityMap.GRID_X0 + 1.0] + X + [CityMap.GRID_X1 - 1.0]
		for i in xs.size() - 1: for s: float in [0.0, -1.0, 1.0]:
			var side := s * (3.2 if CityMap.CAR_LINES.has(z) else 1.4)
			if z == 0.0 and xs[i] < -40.0: side = 6.6 * s if s != 0.0 else 8.6      # the mall: its two roadways
			if z == 0.0 and (xs[i] < -190.0 or xs[i] == -80.0): continue                 # the bridge / the Capitol: below
			o.append(["z%d" % z, "road", [Vector2(xs[i], z + side), Vector2(xs[i + 1], z + side)]])
	for z: float in [-197.6, -202.5]: for i in X.size() + 1: var a: float = (CityMap.GRID_X0 + 1.0 if i == 0 else X[i - 1]); var e: float = (CityMap.GRID_X1 - 1.0 if i == X.size() else X[i]); o.append(["k caddesi", "pave", [Vector2(a, z), Vector2(e, z)]])
	o.append(["rails", "road", [Vector2(-190, -200), Vector2(97, -200)]])
	for b in CityMap.blocks:
		var r: Rect2 = (b["rect"] as Rect2).grow(-1.05)
		if r.size.x < 5.0 or b["west"] and r.has_point(Vector2(-256, -60)) or r.has_point(Vector2(-180, -60)): continue            # Old Sacramento (its own route) and the Ziggurat stand there
		o.append(["block %d" % b["id"], "pave", [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]])
	for s: float in [0.0, -3.2, 3.2]: o.append(["bridge", "path", [Vector2(-174, s), Vector2(-254, s)]])
	o.append(["old sac", "path", [Vector2(-188.5, -42), Vector2(-188.5, -78), Vector2(-199, -62.8), Vector2(-199, -100), Vector2(-199, -13), Vector2(-189, -10)]])
	o.append(["west bank", "path", [Vector2(-252, -3), Vector2(-252, -7), Vector2(-265, -28), Vector2(-252, -8), Vector2(-238, -12), Vector2(-238, -122)]])
	o.append(["west road", "path", [Vector2(-252, 0), Vector2(-316, 0), Vector2(-316, -122)]])
	o.append(["capitol walk", "path", [Vector2(-80, 12), Vector2(-60, 35), Vector2(-40, 12)]])
	o.append(["airfield road", "path", [Vector2(0, 150), Vector2(6, 206), Vector2(6, 250), Vector2(6, 289), Vector2(6, 326)]])
	o.append(["airfield", "path", [Vector2(-100, 158), Vector2(-60, 158), Vector2(-30, 175)]])
	for z: float in [251.0, 289.0, 327.0]: for s: float in [0.0, -3.5, 3.5]: o.append(["suburb %d" % z, "path", [Vector2(-136, z + s), Vector2(122, z + s)]])
	o.append(["beach", "path", [Vector2(101, -190), Vector2(101, 150)]])
	return o

static func _name(c: Object) -> String:
	if c == null: return "?"
	var n := c as Node
	while n and not n.has_meta("kit_prop"): n = n.get_parent()
	return str(n.get_meta("kit_prop")) if n else str((c as Node).get_path()).get_slice("World/", 1)

static func _ground(x: float, z: float) -> float: return CityMap.ground_y(x, z)

static func _put(a: Vector2) -> void:
	p.global_position = Vector3(a.x, (_ground(a.x, a.y) if absf(a.y) > 6.0 or a.x > -174.0 or a.x < -260.0 else maxf(0.0, CityMap.terrain_y(a.x, a.y))) + .15, a.y); p.velocity = Vector3.ZERO
	p.reset_physics_interpolation()

static var _step := 0
static func _tick() -> void:
	_step += 1
	p.set("stamina", 100.0); (p.get("status") as Dictionary).clear(); p.set("hp", p.get("max_hp"))
	if _step % SUB == 0:
		for o in Overlay._open.keys(): Overlay.close(o)
		if hud.box.visible: hud.skip_say()
		if Cutscene.busy(): Cutscene.me.end(true)
		await _m.get_tree().physics_frame
		Input.action_press("move_forward")

static func _foot() -> void:
	Input.action_press("move_forward"); Input.action_press("sprint")
	var n := 0; var len := 0.0; var b0 := bad; var soft := 0
	for R in routes():
		var pts: Array = R[2]; n += 1
		_put(pts[0])
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]; var b: Vector2 = pts[i + 1]; var d := (b - a).normalized(); var L := a.distance_to(b); var side := Vector2(-d.y, d.x)
			len += L
			var off := 0.0; var best := 0.0; var still := 0; var tries := 0; var guard := 0
			while guard < 14000:
				guard += 1
				var g := Vector2(p.global_position.x, p.global_position.z); var s := (g - a).dot(d)
				if s >= L - .7: break
				var aim := a + d * (s + 1.6) + side * off - g
				p.set("yaw", atan2(-aim.x, -aim.y))
				var y0 := p.global_position.y
				p.call("_move", 1.0 / 60.0, true); await _tick()
				var y := p.global_position.y; var gx := p.global_position.x; var gz := p.global_position.z
				if p.is_on_floor() and absf(y - y0) > .01 or guard % 12 == 0:
					var ty := CityMap.terrain_y(gx, gz); var sf := CityMap.surface(gx, gz)
					if absf(gz) > 6.5 or gx > -172.0 or gx < -256.0:
						if p.is_on_floor() and y - ty > (.42 if R[1] == "road" else 1.5) and not sf in [CityMap.BANK, CityMap.DECK, CityMap.OTHER, CityMap.GRASS]:
							var on := "?"
							for k in p.get_slide_collision_count(): if p.get_slide_collision(k).get_normal().y > .6: on = _name(p.get_slide_collision(k).get_collider())
							_say("lift %s %d %d" % [on, gx / 3.0, gz / 3.0], "LIFT %s: %.2f m up at (%.1f, %.1f) on %s" % [R[0], y - ty, gx, gz, on])
						if y < ty - .7: _say("fall %d %d" % [gx / 4.0, gz / 4.0], "FALL %s at (%.1f, %.1f) y %.2f" % [R[0], gx, gz, y])
				if s > best + .12: best = s; still = 0; 
				else: still += 1
				if best > 0.0 and off != 0.0 and still == 0 and tries > 0 and s > _mark + 2.6: off = 0.0; tries = 0; soft += 1
				if still > (26 if tries == 0 else 70):
					still = 0
					var what := []
					for k in p.get_slide_collision_count():
						var c := p.get_slide_collision(k)
						if c.get_normal().y < .7 and not what.has(_name(c.get_collider())): what.append(_name(c.get_collider()))
					if what.is_empty(): what = _around()
					if tries == 0: _what = what; _at = Vector2(gx, gz); _mark = s
					var par: bool = not _what.is_empty() and _what.all(func(w): return P.kinds.has(w) and P.kinds[w].get("road", false))
					tries += 1
					var opts: Array = [-.8, .9, 1.6, -1.5, 2.6, -2.6] if R[1] != "road" or par else []
					if tries <= opts.size():
						off = opts[tries - 1]; var bk := a + d * maxf(0.0, _mark - 1.1) + side * off      # a step back, then past it on one side
						if CityMap.is_free(bk.x, bk.y, .4) and CityMap.surface(bk.x, bk.y) != CityMap.BUILDING: _put(bk); best = _mark - 1.1
						continue
					if not (_what.size() == 1 and _what[0] == "TowerBridgeSolid") and _at.distance_to(Vector2(-192, -101.3)) > 2.0: _say("stop %s %d %d" % [_what, _at.x / 2.0, _at.y / 2.0], "STOP %s (%s) at (%.1f, %.1f): %s" % [R[0], R[1], _at.x, _at.y, ", ".join(_what)])
					var t := _mark + 2.0
					while t < L and not CityMap.is_free(a.x + d.x * t, a.y + d.y * t, .45): t += .7
					off = 0.0; tries = 0; best = t
					if t >= L - .7: break
					_put(a + d * t)
			if guard >= 14000: _say("off %s %d" % [R[0], i], "OFF %s leg %d ended at (%.1f, %.1f)" % [R[0], i, p.global_position.x, p.global_position.z])
			if Vector2(p.global_position.x, p.global_position.z).distance_to(b) > 4.0: _put(b)
	Input.action_release("move_forward"); Input.action_release("sprint")
	print("STREETWALK foot: %d routes, %.1f km, went round %d small things, bad=%d" % [n, len / 1000.0, soft, bad - b0])
static func _around() -> Array:
	var q := PhysicsShapeQueryParameters3D.new(); var b := BoxShape3D.new(); b.size = Vector3(1.1, 1.5, 1.1); q.shape = b; q.transform = Transform3D(Basis(), p.global_position + Vector3(0, 1.15, 0)); q.exclude = [p.get_rid()]
	var o := ["near (y %.2f) v %s yaw %.1f st %s %s fl %s" % [p.global_position.y, p.velocity, p.get("yaw"), p.get("status"), p.get("combat").state, p.is_on_floor()]]
	for h in P.world.get_world_3d().direct_space_state.intersect_shape(q, 8): if not o.has(_name(h["collider"])): o.append(_name(h["collider"]))
	return o
static var _mark := 0.0; static var _at := Vector2.ZERO; static var _what: Array = []

static func _bike() -> void:
	var b0 := bad; var bk: Node3D = p.get("bike"); var n := 0
	var runs := []
	for x: float in CityMap.road_xs(): for s: float in [-1.0, 1.0]:
		var a := Vector2(x - s * 1.5, CityMap.grid_z0(x) + 2.0); var b := Vector2(x - s * 1.5, CityMap.GRID_Z1 - 2.0); runs.append([a, b] if s > 0 else [b, a])
	for z: float in CityMap.road_zs():
		for s: float in [-1.0, 1.0]:
			var off := 6.6 if z == 0.0 else 1.5; var x1 := -84.0 if z == 0.0 else CityMap.GRID_X1 - 2.0; var x0 := -166.0 if z == 0.0 else CityMap.GRID_X0 + 2.0
			var a := Vector2(x0, z + s * off); var b := Vector2(x1, z + s * off); runs.append([a, b] if s > 0 else [b, a])
	runs.append([Vector2(-36, 1.5), Vector2(97, 1.5)]); runs.append([Vector2(97, -1.5), Vector2(-36, -1.5)])
	runs.append([Vector2(-166, -2.8), Vector2(-256, -2.8)]); runs.append([Vector2(-256, 2.8), Vector2(-166, 2.8)])
	for z: float in [251.0, 289.0, 327.0]: runs.append([Vector2(-134, z), Vector2(120, z)])
	runs.append([Vector2(6, 200), Vector2(6, 325)])
	Input.action_press("move_forward")
	for R in runs:
		n += 1
		var a: Vector2 = R[0]; var b: Vector2 = R[1]; var d := (b - a).normalized(); var L := a.distance_to(b)
		if p.get("on_bike"): p.call("_get_off")
		_put(a); bk.global_position = p.global_position; p.call("_get_on"); p.set("bspeed", 0.0)
		var still := 0; var best := 0.0; var guard := 0
		while guard < 4000:
			guard += 1
			var g := Vector2(p.global_position.x, p.global_position.z); var s := (g - a).dot(d)
			if s > L - 3.0: break
			var aim := a + d * (s + 6.0) - g; p.set("heading", atan2(-aim.x, -aim.y))
			p.set("bspeed", minf(float(p.get("bspeed")), 15.0)); var v0 := float(p.get("bspeed"))
			p.call("_ride", 1.0 / 60.0, true); await _tick()
			var hit: bool = float(p.get("bspeed")) < v0 * .7 and v0 > 4.0 or str(p.get("wipe")) != ""
			if s > best + .05: best = s; still = 0
			else: still += 1
			if hit or still > 40:
				var what := []
				for k in p.get_slide_collision_count():
					var c := p.get_slide_collision(k)
					if c.get_normal().y < .7 and not what.has(_name(c.get_collider())): what.append(_name(c.get_collider()))
				_say("bike %s %d %d" % [what, g.x / 3.0, g.y / 3.0], "BIKE stops at (%.1f, %.1f) y %.2f: %s" % [g.x, g.y, p.global_position.y, ", ".join(what)])
				p.set("wipe", ""); still = 0; best += 5.0; _put(a + d * best); p.set("bspeed", 4.0)
	if p.get("on_bike"): p.call("_get_off")
	Input.action_release("move_forward")
	print("STREETWALK bike: %d runs, bad=%d" % [n, bad - b0])

# ---------------------------------------------------------------- things in each other
# [a, b]: either side may be a prefix; these touch on purpose
const ALLOW := [["canopy_tree", "canopy_tree"], ["brick_", "brick_"], ["vic_", "vic_"],                # crowns that meet; a house and its own parts
	["[📜]", "Old"], ["AirfieldSock", "AirfieldSockPole"], ["KaanDoor", "Zig"], ["KonFlag", "Capitol"], ["Nav", ""], ["MissionMarker", ""],      # on their wall / pole; markers
	["seated", ""], ["bead", ""], ["Bulvar_", "MallTrees"], ["city/", "city/"],
	["nature_", "city/chunk_0_1 Material_44"], ["nature_rock", ""], ["nature_fishing", "city/"], ["dressing_upper", "canopy_tree"],       # leaves in leaves, rocks in a hill, a line over the water
	["nature_umbrella", "city/chunk_1_3 Material_44"], ["Swings", "city/"], ["node", "Capitol"], ["node", "RoseGarden"], ["node", "MallTrees"], ["node", "Bulvar_belediye"], ["walker", ""], ["pickup", "signs_"], ["pickup", "nature_"], ["pickup", "furniture_"], ["pickup", "vehicles_"],      # pickups land somewhere else every launch and float; props never move for them
	 ["yt_fence", "yt_fence"], ["yt_", "city/chunk_-1_-5 Material_1894"],       # 10.2 Yeşiltepe: fence corners meet; posts / the cottage footing sink into the slope
	 ["fatcat", "city/"], ["cleo", "city/"], ["terrace", ""], ["label", ""],                # people on their chairs; nazars float; leaves over the low wings
	 ["pickup", "pickup"]]          # 10.3: two loot drops that landed side by side (they float, spin and go on touch)
const AIR := ["Mural", "node(1 meshes, ArrayMesh, ffffff)", "pickup", "Material_10", "Cylinder", "bead", "AirfieldSock", "kusum", "terrace", "KonStone", "[📜]", "kit_solid"]      # float by design / stand on their own sunk foot (lettering: checked on the shots)
const VEH := ["vehicles_car", "vehicles_truck", "vehicles_bus", "vehicles_dolmus", "vehicles_moto", "vehicles_bikes"]
const SKIP := ["surfaces_", "grit_", "life_", "nature_grass", "nature_wild", "nature_reed", "coast_", "bustle_walk", "bustle_bike", "air_"]
static var _tri: PackedVector3Array; static var _own: PackedInt32Array; static var _grid := {}
static var owners: Array = []
const GC := 3.0

static func _soup_add(mesh: Mesh, xf: Transform3D, nm: String) -> void:
	var f := mesh.get_faces(); var o := owners.size(); var left := 0; var sf := -1; var glass := false
	for i in range(0, f.size(), 3):
		while left <= 0 and mesh is ArrayMesh and sf < mesh.get_surface_count() - 1:       # which surface: its material's name goes with it
			sf += 1; var am := mesh as ArrayMesh; left = maxi(am.surface_get_array_index_len(sf), 0); left = (left if left > 0 else am.surface_get_array_len(sf)) / 3
			var mt := am.surface_get_material(sf); glass = mt is BaseMaterial3D and (mt as BaseMaterial3D).transparency in [1, 4]; owners.append(nm + (" " + mt.resource_name if mt and mt.resource_name != "" else "")); o = owners.size() - 1
		left -= 1
		if o >= owners.size(): owners.append(nm)
		if glass: continue                                   # light cones, halos, glows
		var a := xf * f[i]; var b := xf * f[i + 1]; var c := xf * f[i + 2]
		var lo := a.min(b).min(c); var hi := a.max(b).max(c)
		if lo.y > 45.0 or hi.y < -3.0 or lo.x > 400.0 or (hi.x - lo.x > 60.0 and hi.z - lo.z > 60.0) or (hi.y < .12 and hi.y > -1.0 and absf(hi.y - lo.y) < .02): continue
		var id := _own.size(); _tri.append(a); _tri.append(b); _tri.append(c); _own.append(o)
		if (hi.x - lo.x) * (hi.z - lo.z) > 2500.0: continue
		for gx in range(int(floor(lo.x / GC)), int(floor(hi.x / GC)) + 1): for gz in range(int(floor(lo.z / GC)), int(floor(hi.z / GC)) + 1):
			var k := Vector2i(gx, gz)
			if not _grid.has(k): _grid[k] = PackedInt32Array()
			_grid[k].append(id)

static func _cross(A: PackedVector3Array, B: PackedVector3Array) -> Vector3:     # an edge of A through a face of B?
	for i in range(0, A.size(), 3):
		var t := [A[i], A[i + 1], A[i + 2]]; var lo: Vector3 = t[0].min(t[1]).min(t[2]); var hi: Vector3 = t[0].max(t[1]).max(t[2])
		for j in range(0, B.size(), 3):
			var l2 := B[j].min(B[j + 1]).min(B[j + 2]); var h2 := B[j].max(B[j + 1]).max(B[j + 2])
			if lo.x > h2.x or hi.x < l2.x or lo.y > h2.y or hi.y < l2.y or lo.z > h2.z or hi.z < l2.z: continue
			for e in 3:
				var r = Geometry3D.segment_intersects_triangle(t[e], t[(e + 1) % 3], B[j], B[j + 1], B[j + 2])
				if r != null: return r
				r = Geometry3D.segment_intersects_triangle(B[j + e], B[j + (e + 1) % 3], t[0], t[1], t[2])
				if r != null: return r
	return Vector3.INF

static func _faces(it: Dictionary) -> PackedVector3Array:       # an item's triangles, shrunk a little towards its middle
	if it.has("f"): return it["f"]
	var out := PackedVector3Array(); var box: AABB = it["box"]; var c := box.get_center(); var s := box.size
	var k := Vector3(maxf(.5, 1.0 - .16 / maxf(s.x, .2)), maxf(.5, 1.0 - .2 / maxf(s.y, .2)), maxf(.5, 1.0 - .16 / maxf(s.z, .2)))
	for q in it["m"]:
		for v in (q[0] as Mesh).get_faces(): out.append(q[1] * v)
	for i in out.size(): out[i] = c + (out[i] - c) * k
	it["f"] = out; return out

static func _collect(all: Array) -> Array:
	var items := []
	for e in all:
		var K: Dictionary = e[0]; var pl: Dictionary = e[1]; var id: String = K["id"]
		if SKIP.any(func(s): return id.begins_with(s)): continue
		var ms := P._meshes_of(K)
		if ms.is_empty(): continue
		var me: Mesh = ms[posmod(int(pl.get("v", 0)), ms.size())]; var xf := Props._xform(pl, Vector3.ZERO)
		items.append({"n": id, "m": [[me, xf]], "box": xf * me.get_aabb(), "wall": float(K.get("lift", 0.0)) > .5 or K.has("front") or K.has("free_off") or (pl["at"] as Vector3).y > 1.5, "at": pl["at"], "prop": true})
	# everything else that hangs in the world: small = a thing, large = part of the city
	for root in P.world.get_children():
		if not root is Node3D or root == p or root == P._root or (str(root.name) in ["Bandit", "MissionMarker", "NavArrow"] or str(root.name).begins_with("Traffic")): continue
		var stack: Array = [root]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			if n.has_meta("kit_prop") or n is Enemy: continue
			var meshes := []
			var box := AABB(); var first := true
			if n is Node3D:
				for q in ([n] if n is MeshInstance3D else []) + n.find_children("*", "MeshInstance3D", true, false):
					var mi := q as MeshInstance3D
					if mi.mesh == null or not mi.is_visible_in_tree() and not n is Npc or _ghost(mi): continue      # 10.3: hidden parents too (pooled things wait unseen at 0,0,0)
					var b := mi.global_transform * mi.get_aabb()
					box = b if first else box.merge(b); first = false; meshes.append([mi.mesh, mi.global_transform])
			if meshes.is_empty(): continue
			if box.size.x < 9.0 and box.size.z < 9.0 and box.size.y < 12.0:
				if box.position.x < 400.0 and box.position.y < 12.0: items.append({"n": ("terrace " if n is Npc and Rect2(-34, -60, 28, 16).has_point(Vector2((n as Node3D).global_position.x, (n as Node3D).global_position.z)) else "walker " if n is Npc and n.get("ped_c") != null else "pickup " if Items.me and Items.me.pickups.any(func(q): return q["node"] == n) else "bead " if n.get_node_or_null("bead") else "") + _nice(n, meshes), "m": meshes, "box": box, "wall": false, "at": (n as Node3D).global_position, "prop": false, "npc": n is Npc, "node": n})
			else:
				if n is MeshInstance3D and (n as MeshInstance3D).mesh: _soup_add((n as MeshInstance3D).mesh, (n as Node3D).global_transform, str(n.get_path()).get_slice("World/", 1))
				for c in n.get_children(): stack.append(c)
	return items

static func _ghost(mi: MeshInstance3D) -> bool:               # a glow, a beam, a marker: nothing to bump into
	if mi.mesh.get_surface_count() == 0: return true
	var m: Material = mi.material_override if mi.material_override else mi.get_active_material(0)
	return m is BaseMaterial3D and (m as BaseMaterial3D).transparency in [1, 4]

static func _nice(n: Node, meshes: Array) -> String:
	var t := str(n.get_path()).get_slice("World/", 1)
	if not "@" in t: return t
	for l in n.find_children("*", "Label3D", true, false): if (l as Label3D).text != "": return "[%s]" % (l as Label3D).text.replace("\n", " ").left(28)
	var m: Mesh = meshes[0][0]; var mt := m.surface_get_material(0)
	var up := n.get_parent(); var src := ""                 # 10.3: say whose it is (the nearest named parent, the model file)
	while up and "@" in str(up.name): up = up.get_parent()
	for q in [n] + n.find_children("*", "", true, false):
		if q.scene_file_path != "": src = q.scene_file_path.get_file(); break
	return "node(%d meshes, %s, %s in %s%s)" % [meshes.size(), m.get_class(), mt.resource_name if mt and mt.resource_name != "" else (mt as BaseMaterial3D).albedo_color.to_html(false) if mt is BaseMaterial3D else "?", up.name if up else "?", (" " + src) if src != "" else ""]

static func _ok(a: String, b: String) -> bool:
	for w in ALLOW: if (a.begins_with(w[0]) and b.begins_with(w[1])) or (b.begins_with(w[0]) and a.begins_with(w[1])): return true
	return false

static func _overlap(all: Array) -> void:
	var b0 := bad; _tri.clear(); _own.clear(); _grid.clear(); owners.clear()
	var items := _collect(all); var t0 := Time.get_ticks_msec()
	var g := {}
	for i in items.size():
		var it: Dictionary = items[i]; var box: AABB = it["box"]
		if i % 400 == 0: await _m.get_tree().process_frame
		# against the city
		if not it["wall"] and not it["n"].begins_with("vic_") and not it["n"].begins_with("brick_") and not it["n"].begins_with("dressing_"):
			var tris := {}; var s := PackedVector3Array(); var b2 := box.grow(-.06)
			for gx in range(int(floor(b2.position.x / GC)), int(floor(b2.end.x / GC)) + 1): for gz in range(int(floor(b2.position.z / GC)), int(floor(b2.end.z / GC)) + 1):
				for t in _grid.get(Vector2i(gx, gz), []):
					if tris.has(t): continue
					var A := _tri[t * 3]; var B := _tri[t * 3 + 1]; var C := _tri[t * 3 + 2]; var hi := A.max(B).max(C); var lo := A.min(B).min(C)
					if hi.y < box.position.y + .22 or lo.y > b2.end.y or hi.x < b2.position.x or lo.x > b2.end.x or hi.z < b2.position.z or lo.z > b2.end.z: continue
					tris[t] = 1; s.append(A); s.append(B); s.append(C)
			if not s.is_empty():
				var h := _cross(_faces(it), s)
				if h != Vector3.INF:
					var who := ""
					for t in tris: 
						if AABB(h, Vector3.ZERO).grow(.05).intersects(AABB(_tri[t * 3], Vector3.ZERO).expand(_tri[t * 3 + 1]).expand(_tri[t * 3 + 2]).grow(.02)): who = "%s %s" % [owners[_own[t]], _v(AABB(_tri[t * 3], Vector3.ZERO).expand(_tri[t * 3 + 1]).expand(_tri[t * 3 + 2]).size)]; break
					if not _ok(it["n"], who): _say("c %d" % i, "CROSS %s at %s through %s at %s" % [it["n"], _v(it["at"]), who, _v(h)])
			var ty := CityMap.terrain_y(box.get_center().x, box.get_center().z)       # 10.3: buried in a hill (the floor ray starts under it)
			if CityMap.region_of(box.get_center().x, box.get_center().z) in ["suburbs", "hill"] and ty - box.end.y > .3 and not it["n"].begins_with("nature_"):
				_say("u %d" % i, "SUNK %s at %s: all of it %.2f under the hill (terrain %.2f)" % [it["n"], _v(it["at"]), ty - box.position.y, ty])
			var gy := _floor(box.get_center(), it)
			if gy > -50.0 and not it["n"].begins_with("nature_") and not AIR.any(func(a): return a in it["n"]):
				if box.position.y - gy > .36: _say("f %d" % i, "FLOAT %s at %s: %.2f over the ground (%.2f) size %s" % [it["n"], _v(it["at"]), box.position.y - gy, gy, _v(box.size)])
				# 10.3: a "floor" at or over its top is its own collider's lid (a mesh and its box added side by side) or it is
				# all buried, so nothing shows either way: not SUNK
				elif gy - box.position.y > .35 and gy - box.position.y > box.size.y * .25 and gy < box.end.y - .02: _say("u %d" % i, "SUNK %s at %s: %.2f of %.2f under (ground %.2f, box %s)" % [it["n"], _v(it["at"]), gy - box.position.y, box.size.y, gy, _v(box.size)])
		# against each other
		for gx in range(int(floor(box.position.x / 6.0)), int(floor(box.end.x / 6.0)) + 1): for gz in range(int(floor(box.position.z / 6.0)), int(floor(box.end.z / 6.0)) + 1):
			var k := Vector2i(gx, gz)
			for j in g.get(k, []):
				var ot: Dictionary = items[j]
				if not _shrunk(ot["box"]).intersects(_shrunk(box)) or _seen.has("p %d %d" % [j, i]) or _ok(it["n"], ot["n"]): continue
				# 10.3: the same mesh twice in the very same place shows as one thing: noted, not a CROSS
				if (ot["box"] as AABB).is_equal_approx(box) and ot["m"].size() == it["m"].size() and ot["m"][0][0] == it["m"][0][0]:
					_seen["p %d %d" % [j, i]] = true; print("STREETWALK note: the same mesh twice at %s (%s)" % [_v(it["at"]), it["n"]]); continue
				var h := _cross(_faces(it), _faces(ot))
				if h != Vector3.INF: _say("p %d %d" % [j, i], "CROSS %s at %s / %s at %s" % [it["n"], _v(it["at"]), ot["n"], _v(ot["at"])])
			if not g.has(k): g[k] = []
			g[k].append(i)
	for c: Vector4 in CityMap.ped_loops:                        # where people stroll: nothing in their way
		for t in 160:
			var u := t / 40.0; var f := (u - floorf(u)) * 2.0 - 1.0
			var q: Vector2 = [Vector2(f, -1), Vector2(1, f), Vector2(-f, 1), Vector2(-1, -f)][int(u)]; var at := Vector2(c.x + q.x * c.z, c.y + q.y * c.w)
			if not CityMap.is_free(at.x, at.y, .25, 1.5, INF, .5): _say("w %d %d" % [at.x / 3.0, at.y / 3.0], "WALKER walks through something at (%.1f, %.1f)" % [at.x, at.y])
	# 9.7.1: parked vehicles against every line a walker follows (ped loops, Old Sac strollers): PARKED = a passer-by brushes it
	var lines := []
	for c: Vector4 in CityMap.ped_loops:
		var k := [Vector2(c.x - c.z, c.y - c.w), Vector2(c.x + c.z, c.y - c.w), Vector2(c.x + c.z, c.y + c.w), Vector2(c.x - c.z, c.y + c.w)]
		for e in 4: lines.append([k[e], k[(e + 1) % 4], "ped loop (%.0f, %.0f)" % [c.x, c.y]])
	if EskiSehir.me: for w: Dictionary in EskiSehir.me._walkers:
		var W: Array = w["p"]
		for e in W.size() - 1: lines.append([Vector2(W[e].x, W[e].z), Vector2(W[e + 1].x, W[e + 1].z), "stroller"])
	var BU = load("res://scripts/life/bustle.gd")
	var nb := 0
	for nd in BU._nodes:                                         # Midtown / downtown sidewalk groups: the way they measure, the lane nearest the road
		if not is_instance_valid(nd) or nd.job != "walk" or not (nd.P.get("blk") is Rect2): continue
		var gd := 0
		while not nd._measured and gd < 400: gd += 1; nd._meas_frame = -1; nd._measure()
		if not nd._measured or nd._pts.is_empty(): continue
		nb += 1
		var c: Vector2 = (nd.P["blk"] as Rect2).get_center(); var n: int = nd._pts.size()
		var s0: float = 0.0 if nd._loop else nd._a; var s1: float = float(n) if nd._loop else nd._b
		var sv := s0
		while sv < s1:
			var A: Vector3 = nd._way(sv, 0.0); var B: Vector3 = nd._way(minf(sv + .5, s1), 0.0)
			lines.append([Vector2(A.x, A.z), Vector2(B.x, B.z), "sidewalk group (%.0f, %.0f)" % [c.x, c.y]]); sv += .5
	print("STREETWALK sidewalk groups measured: %d" % nb)
	var nv := 0
	for it in items:
		var nm: String = it["n"]
		if not (VEH.any(func(v): return nm.begins_with(v)) or "SacCars" in nm or "kenney_car" in nm): continue
		var bx: AABB = it["box"]; nv += 1
		var r := Rect2(bx.position.x, bx.position.z, bx.size.x, bx.size.z).grow(.45)
		for L in lines:
			var A: Vector2 = L[0]; var B: Vector2 = L[1]; var n := maxi(1, ceili(A.distance_to(B) / .25))
			for q in n + 1:
				if r.has_point(A.lerp(B, float(q) / n)): _say("v %s %s" % [_v(it["at"]), L[2]], "PARKED %s at %s size %s in the way of a %s" % [nm, _v(it["at"]), _v(bx.size), L[2]]); break
	print("STREETWALK parked vehicles %d against %d walker lines" % [nv, lines.size()])
	print("STREETWALK overlap: %d things, %d city triangles, %.1f s, bad=%d" % [items.size(), _own.size(), (Time.get_ticks_msec() - t0) / 1000.0, bad - b0])
	await _islands()

static func _shrunk(b: AABB) -> AABB:        # 10.3: grow(-.05) turned tiny boxes inside out (1109 engine errors per run)
	var k := Vector3(minf(.05, b.size.x * .5), minf(.05, b.size.y * .5), minf(.05, b.size.z * .5))
	return AABB(b.position + k, b.size - k * 2.0)

static func _v(v: Vector3) -> String: return "(%.1f, %.1f, %.1f)" % [v.x, v.y, v.z]

static func _floor(c: Vector3, it: Dictionary) -> float:
	var y: float = (it["box"] as AABB).position.y
	var q := PhysicsRayQueryParameters3D.create(Vector3(c.x, y + .9, c.z), Vector3(c.x, y - 6.0, c.z)); q.collision_mask = Props.NOT_PROPS
	var ex: Array[RID] = []; var w := P.world.get_world_3d().direct_space_state
	for _i in 5:
		q.exclude = ex; var h := w.intersect_ray(q)
		if h.is_empty(): return -99.0
		if h["collider"] is StaticBody3D and not (it.get("node") is Node and ((it["node"] as Node).is_ancestor_of(h["collider"]) or it["node"] == h["collider"])): return h["position"].y
		ex.append(h["rid"])
	return -99.0

# pieces of the city that hang in the air: every connected piece must touch the ground or another piece
static func _islands() -> void:
	var b0 := bad; var par := PackedInt32Array(); par.resize(_own.size()); var at := {}
	for i in _own.size(): par[i] = i
	var find := func(i: int) -> int:
		while par[i] != i: par[i] = par[par[i]]; i = par[i]
		return i
	for i in _own.size():
		for e in 3:
			var k := Vector3i((_tri[i * 3 + e] * 40.0).round())
			if at.has(k): par[find.call(i)] = find.call(at[k])
			else: at[k] = i
	var box := {}
	for i in _own.size():
		var r: int = find.call(i); var b := AABB(_tri[i * 3], Vector3.ZERO).expand(_tri[i * 3 + 1]).expand(_tri[i * 3 + 2])
		box[r] = b if not box.has(r) else (box[r] as AABB).merge(b)
	await _m.get_tree().process_frame
	var n := 0
	for r in box:
		var b: AABB = box[r]
		if b.position.y < .3 or b.position.y > 25.0 or b.size.length() > 30.0 or b.position.x < -330.0 or b.position.x > 100.0 or b.position.z < -246.0: continue
		n += 1
		var c := b.get_center()
		if CityMap.surface(c.x, c.z) in [CityMap.GRASS, CityMap.BANK, CityMap.DECK, CityMap.WATER]:
			if b.position.y - CityMap.terrain_y(c.x, c.z) < .3 or CityMap.surface(c.x, c.z) != CityMap.GRASS: continue
		var big := b.grow(.14); var held := false
		for gx in range(int(floor(big.position.x / GC)), int(floor(big.end.x / GC)) + 1):
			for gz in range(int(floor(big.position.z / GC)), int(floor(big.end.z / GC)) + 1):
				for t in _grid.get(Vector2i(gx, gz), []):
					if find.call(t) == r: continue
					if big.intersects(AABB(_tri[t * 3], Vector3.ZERO).expand(_tri[t * 3 + 1]).expand(_tri[t * 3 + 2])): held = true; break
				if held: break
			if held: break
		if not held and not "Gardens" in owners[_own[r]] and not "RoseGarden" in owners[_own[r]] and not "Material_1401" in owners[_own[r]]: _say("i %s" % r, "HANGS %s: %s size %s" % [owners[_own[r]].right(40), _v(c), _v(b.size)])
	print("STREETWALK pieces: %d off the ground, bad=%d" % [n, bad - b0])
