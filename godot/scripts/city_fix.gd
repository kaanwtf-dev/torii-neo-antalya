# 8.3 city fixes. city.glb is the frozen 7.2 world, so (like Ambient and WorldLife) setup() runs BEFORE
# main._solidify and edits COPIES of the touched chunk meshes: it cuts triangles out (or lifts them into nodes of
# their own) and then builds the new things in code.
#  1. Street lamps that stood ON a road: the four on downtown road centre lines and the two loose ones in the
#     south lot are gone; the 27 in the middle of the three suburb streets and the 3 on the mountain road moved
#     to the kerb. lamp_posts() gives main the corrected list (lights + halos follow it).
#  2. The two planes on the ground (the main crossroads, the old "airport" street) are gone, and that street is a
#     normal street again. Its plane (the crossroads one), control tower, neon sign and gate ring moved to a real
#     AIRFIELD at the south-west corner of the big lot south of downtown (airfield.gd): fence + gate, hangar, ticket
#     hut, apron, runway lights that glow at night, windsock. Hotspots, missions.json (goto / zone / travel steps +
#     zspawn.city), hotspots.json's "The Airport" and the minimap point at Airfield.GATE / ARRIVE / APRON now.
#  3. Tower Bridge: the two stone slabs across the deck are gone; each tower pair now stands on two solid piers
#     and carries a gatehouse with an arch she walks and rides under.
class_name CityFix
extends Node

static var me: CityFix

# ---------------------------------------------------------------- 1. lamps
# posts that stood on asphalt and have a neighbour on the kerb already: removed
const LAMP_OFF := [[-40, 6], [80, 6], [6, -40], [6, 80], [-3, 180], [15, 180]]
# posts in the middle of a street with nothing beside them: [old x, y, z, new x, y, z] (1.5 m off the road edge)
const LAMP_MOVE := [
	[-144, 2.349, 251, -144, 0.768, 243], [-110, 2.024, 251, -110, 3.591, 259], [-76, 2.683, 251, -76, 1.574, 243], [-42, 4.125, 251, -42, 5.451, 259], [-8, 3.837, 251, -8, 2.79, 243],
	[26, 2.627, 251, 26, 2.961, 259], [60, 2.365, 251, 60, 1.439, 243], [94, 3.491, 251, 94, 6.527, 259], [128, 1.329, 251, 128, 0.199, 243], [-144, 6.57, 289, -144, 5.533, 281],
	[-110, 5.738, 289, -110, 4.318, 297], [-76, 4.742, 289, -76, 5.186, 281], [-42, 7.274, 289, -42, 6.662, 297], [-8, 6.766, 289, -8, 7.056, 281], [26, 3.73, 289, 26, 3.43, 297],
	[60, 6.95, 289, 60, 4.218, 281], [94, 9.371, 289, 94, 9.745, 297], [128, 4.911, 289, 128, 3.829, 281], [-144, 3.28, 327, -144, 5.303, 319], [-110, 2.796, 327, -110, 3.906, 319],
	[-76, 2.362, 327, -76, 4.076, 319], [-42, 3.969, 327, -42, 4.969, 319], [-8, 3.654, 327, -8, 4.497, 319], [26, 1.72, 327, 26, 2.223, 319], [60, 5.384, 327, 60, 5.56, 319],
	[94, 7.354, 327, 94, 9.456, 319], [128, 3.686, 327, 128, 5.175, 319], [-259, 0.313, -295.6, -268.6, 1.072, -295.6], [-259, 0.976, -286, -265.6, 1.654, -286], [-259, 1.353, -276.4, -262.6, 1.722, -276.4]] + Bulvar.LAMPS     # 9.6: the mall is wider

var _world: Node3D
var _chunks: Array[MeshInstance3D] = []
var _mats := {}                      # the city's materials by name (Material_1033 = the bridge stone, ...)
var _jobs: Array = []
var _info := []

func _init() -> void: me = self

func setup(w: Node3D, city: Node3D) -> void:
	_world = w
	var stack: Array = [city]
	while not stack.is_empty():
		var x: Node = stack.pop_back()
		for c in x.get_children(): stack.append(c)
		if x is MeshInstance3D and (x as MeshInstance3D).mesh is ArrayMesh:
			_chunks.append(x)
			var am := (x as MeshInstance3D).mesh as ArrayMesh
			for s in am.get_surface_count():
				var m := am.surface_get_material(s)
				if m and not _mats.has(m.resource_name): _mats[m.resource_name] = m
	for a in OS.get_cmdline_user_args():          # dev: --cfdump=x0,x1,z0,z1[,y0,y1] lists what the city has in a box
		if a.begins_with("--cfdump="):
			for part in a.substr(9).split(";"):
				var v := part.split(",")
				var y0 := float(v[4]) if v.size() > 4 else -50.0; var y1 := float(v[5]) if v.size() > 5 else 200.0
				_dump(AABB(Vector3(float(v[0]), y0, float(v[2])), Vector3(float(v[1]) - float(v[0]), y1 - y0, float(v[3]) - float(v[2]))))
		if a.begins_with("--cfparts="):           # dev: --cfparts=x0,x1,z0,z1,y0,y1,Mat|Mat = the connected pieces of those materials in a box
			var v := a.substr(10).split(",")
			_parts_dump(AABB(Vector3(float(v[0]), float(v[4]), float(v[2])), Vector3(float(v[1]) - float(v[0]), float(v[5]) - float(v[4]), float(v[3]) - float(v[2]))), v[6].split("|"))
		if a.begins_with("--cfunder="):          # dev: --cfunder=x,z;x,z = every city triangle above/below that spot
			for part in a.substr(10).split(";"):
				var v := part.split(","); _under(float(v[0]), float(v[1]))
	if "--cfoff" in OS.get_cmdline_user_args(): _dev(); return   # dev: the city as 7.2 left it (before shots)
	var lamps_cut := _lamp_jobs()
	var air := _airport_jobs()
	var br := _bridge_jobs()
	# 8.5: the 7.2 treeline billboards on the far shores (a row of jagged grey teeth over the sea) go; 55_coast's
	# horizon mountains stand there now. Only outside the island, and only when the coast is built.
	if not "--nocoast" in OS.get_cmdline_user_args():
		_job(AABB(Vector3(-2000, -20, -2000), Vector3(4000, 220, 4000)), ["Material_2445"],
			func(_n, a, _b, _c): return a.x < -560.0 or a.z > 400.0 or a.z < -460.0)
	# 8.5: city.glb still has the 7.2 tavla tables (table, board, stools, opponent, glowing signs) baked in at every
	# TVNPC spot, and Tavla builds its own there -> two tables + doubled signs. Cut the baked ones.
	var tv = JSON.parse_string(FileAccess.get_file_as_string("res://assets/side/tavla.json"))
	if tv is Dictionary:
		for n in tv.get("TVNPC", []):
			_job(AABB(Vector3(float(n.get("ox", n["x"])) - 2.6, -.01, float(n.get("oz", n["z"])) - 2.6), Vector3(5.2, 4.0, 5.2)), [])
	# 9.7 (--streetwalk): 7.2's wires that hung in the air over the streets, tied to nothing; bulbs in the air at z 55; three
	# steam columns with a white ball on top; the swings and two trees in the middle of the suburb's road (the swings move to the kerb)
	_job(AABB(Vector3(-200, 5, -200), Vector3(320, 12, 362)), ["Material_2412"])
	_job(AABB(Vector3(-28, 2.6, 54.5), Vector3(16, 2, 1)), ["Material_10"])
	for q: Vector2 in [Vector2(-66.4, 90.1), Vector2(-176.9, -27.6), Vector2(53.7, 27.0)]: _job(AABB(Vector3(q.x - .7, -.01, q.y - .7), Vector3(1.4, 5, 1.4)), ["Material_2373", "Material_2374"])
	_job(AABB(Vector3(3.5, 3.0, 302.5), Vector3(6.0, 10, 9.5)), [], func(_n, a, b, _c): return a.distance_to(b) < 3.0)
	var swing := _job(AABB(Vector3(-.4, 5.2, 299.5), Vector3(5, 4, 1)), [], null, true)
	if not "--noold" in OS.get_cmdline_user_args(): EskiSehir.jobs(self)      # 9.3: the palms on Old Sacramento's bank
	Kongre.jobs(self)                                         # 9.2: the old Capitol
	Sacramento.jobs(self)                                     # 9.1: the plot the Ziggurat stands on
	_run()
	_lamps_done(lamps_cut)
	Bulvar.done(self)
	if int(swing["n"]) > 0: _lifted([[swing, Vector3(2, 5.42, 300), Vector3(18.6, 3.95, 300), 0.0, 1.0]]).name = "Swings"
	_airport_done(air)
	_bridge_done(br)
	if "--cfinfo" in OS.get_cmdline_user_args():
		for l in _info: print("CITYFIX ", l)
	_dev()

# ---------------------------------------------------------------- the cutting engine
# A job = every triangle that lies wholly inside `box`, on a surface whose material is named in `mats` (empty =
# any), and passes `test(name, a, b, c)` (world space) if there is one. lift = keep them (-> _lifted) instead of
# dropping them. All jobs run in ONE pass, so each touched chunk mesh is copied and rebuilt once.
func _job(box: AABB, mats: Array, test: Variant = null, lift := false) -> Dictionary:
	var j := {"box": box, "mats": mats, "test": test, "parts": [] if lift else null, "n": 0}
	_jobs.append(j)
	return j

func _run() -> void:
	for mi in _chunks:
		var cb := mi.global_transform * mi.get_aabb()
		var near := _jobs.filter(func(j): return (j["box"] as AABB).intersects(cb))
		if near.is_empty(): continue
		var src := mi.mesh as ArrayMesh
		var xf := mi.global_transform
		var plan := {}
		for s in src.get_surface_count():
			var mat := src.surface_get_material(s)
			var nm: String = mat.resource_name if mat else ""
			var js := near.filter(func(j): return (j["mats"] as Array).is_empty() or nm in (j["mats"] as Array))
			if js.is_empty(): continue
			var arr := src.surface_get_arrays(s)
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			if idx.is_empty(): continue
			var keep := PackedInt32Array(); var takes := {}
			for i in range(0, idx.size(), 3):
				var a := xf * v[idx[i]]; var b := xf * v[idx[i + 1]]; var c := xf * v[idx[i + 2]]
				var hk := -1
				for k in js.size():
					var j: Dictionary = js[k]
					var bx: AABB = j["box"]
					if bx.has_point(a) and bx.has_point(b) and bx.has_point(c) and (j["test"] == null or (j["test"] as Callable).call(nm, a, b, c)):
						hk = k; break
				if hk < 0:
					keep.append(idx[i]); keep.append(idx[i + 1]); keep.append(idx[i + 2])
				else:
					if not takes.has(hk): takes[hk] = []
					(takes[hk] as Array).append_array([idx[i], idx[i + 1], idx[i + 2]])
			if not takes.is_empty(): plan[s] = [arr, keep, takes, js]
		if plan.is_empty(): continue
		# edit a copy (keeps every other surface's LODs); highest surface first so the lower indices hold
		var m2 := src.duplicate() as ArrayMesh
		m2.shadow_mesh = null
		var ss := plan.keys(); ss.sort(); ss.reverse()
		for s in ss:
			var arr: Array = plan[s][0]
			var keep: PackedInt32Array = plan[s][1]
			var mat := src.surface_get_material(s)
			m2.surface_remove(s)
			if not keep.is_empty():
				var ka := arr.duplicate(); ka[Mesh.ARRAY_INDEX] = keep
				m2.add_surface_from_arrays(src.surface_get_primitive_type(s), ka)
				m2.surface_set_material(m2.get_surface_count() - 1, mat)
			var takes: Dictionary = plan[s][2]
			for k in takes:
				var j: Dictionary = plan[s][3][k]
				j["n"] += (takes[k] as Array).size() / 3
				if j["parts"] != null: (j["parts"] as Array).append([arr, PackedInt32Array(takes[k] as Array), mat, xf])
		mi.mesh = m2
	_jobs.clear()

# what the jobs lifted, as ONE mesh (a surface per material): items = [[job, pivot, to, yaw, scale], ...]; each
# job's triangles are moved so that `pivot` lands on `to`, turned by yaw and scaled about it
func _lifted(items: Array) -> MeshInstance3D:
	var by_mat := {}                # material -> [arrays, ...] (a second entry only if the vertex formats differ)
	for it in items:
		var xf2 := Transform3D(Basis(Vector3.UP, float(it[3])).scaled(Vector3.ONE * float(it[4])), it[2])
		for p in (it[0]["parts"] as Array):
			var a: Array = Ambient._compact(p[0], p[1], p[3], it[1])
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			for i in v.size(): v[i] = xf2 * v[i]
			a[Mesh.ARRAY_VERTEX] = v
			if a[Mesh.ARRAY_NORMAL] != null:
				var nr: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
				for i in nr.size(): nr[i] = (xf2.basis * nr[i]).normalized()
				a[Mesh.ARRAY_NORMAL] = nr
			if not by_mat.has(p[2]): by_mat[p[2]] = []
			var joined := false
			for base in (by_mat[p[2]] as Array):
				if _join(base, a): joined = true; break
			if not joined: (by_mat[p[2]] as Array).append(a)
	if by_mat.is_empty(): return null
	var out := ArrayMesh.new()
	for m in by_mat:
		for a in (by_mat[m] as Array):
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			out.surface_set_material(out.get_surface_count() - 1, m)
	var n := MeshInstance3D.new(); n.mesh = out
	Tint.apply(n)
	_world.add_child(n)
	return n

# appends surface arrays b to a when they hold the same kinds of data
static func _join(a: Array, b: Array) -> bool:
	for k in Mesh.ARRAY_MAX:
		if (a[k] == null) != (b[k] == null): return false
	var base: int = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	for k in Mesh.ARRAY_MAX:
		if a[k] == null: continue
		if k == Mesh.ARRAY_INDEX:
			var ia: PackedInt32Array = a[k]
			for i in (b[k] as PackedInt32Array): ia.append(i + base)
			a[k] = ia
		else:
			var pa = a[k]; pa.append_array(b[k]); a[k] = pa
	return true

# ---------------------------------------------------------------- 1. lamps
# main's lamp list (lights + halos): city_data.json lampPosts without the removed posts, the moved ones at
# their new spot. The city kit should read lamp posts through this too.
static func lamp_posts(list: Array) -> Array:
	if "--cfoff" in OS.get_cmdline_user_args(): return list
	var out := []
	for lp in list:
		var x := float(lp[0]); var z := float(lp[2])
		var skip := false
		for o in LAMP_OFF:
			if absf(x - o[0]) < .1 and absf(z - o[1]) < .1: skip = true
		if skip: continue
		var moved := false
		for m in LAMP_MOVE:
			if absf(x - m[0]) < .1 and absf(z - m[2]) < .1: out.append([m[3], m[4], m[5]]); moved = true; break
		if not moved: out.append(lp)
	return out + Carsi.lamps()                                 # 9.7

static func _hd(p: Vector3, x: float, z: float) -> float: return Vector2(p.x - x, p.z - z).length()

# one 7.2 lamp() at post (x, y, z): the post + arm (Material_663), the bulb (Material_10), the haze cone
# (Material_666: every triangle touches the tip, .82 m from the post) and the light pool on the ground
# (Material_665: a square whose middle is under the bulb). Its head points a random way, so these tests
# go by distance from the post, never by a box alone (the next lamp can be 6 m away).
func _lamp_job(x: float, y: float, z: float, lift: bool) -> Dictionary:
	return _job(AABB(Vector3(x - 9, y - 1, z - 9), Vector3(18, 7.5, 18)), ["Material_663", "Material_10", "Material_666", "Material_665"],
		func(nm: String, a: Vector3, b: Vector3, c: Vector3) -> bool:
			match nm:
				"Material_663": return _hd(a, x, z) < 1.0 and _hd(b, x, z) < 1.0 and _hd(c, x, z) < 1.0
				"Material_10": return a.y > y + 4.3 and _hd(a, x, z) < 1.3 and _hd(b, x, z) < 1.3 and _hd(c, x, z) < 1.3
				"Material_666": return (a.y > y + 4.6 and _hd(a, x, z) < .95) or (b.y > y + 4.6 and _hd(b, x, z) < .95) or (c.y > y + 4.6 and _hd(c, x, z) < .95)
				"Material_665":
					var ab := a.distance_squared_to(b); var bc := b.distance_squared_to(c); var ca := c.distance_squared_to(a)
					var mid := (a + b) * .5 if ab >= bc and ab >= ca else ((b + c) * .5 if bc >= ca else (c + a) * .5)
					return _hd(mid, x, z) < .95
			return false, lift)

func _lamp_jobs() -> Array:
	var cut := []
	for o in LAMP_OFF: cut.append(_lamp_job(o[0], 0.0, o[1], false))
	for m in LAMP_MOVE: cut.append(_lamp_job(m[0], m[1], m[2], true))
	return cut

func _lamps_done(cut: Array) -> void:
	var items := []; var n_off := 0; var n_move := 0; var short := []
	var body := StaticBody3D.new(); body.name = "MovedLampPosts"; _world.add_child(body)
	for i in cut.size():
		var j: Dictionary = cut[i]
		if j["n"] < 60: short.append(i)             # a whole lamp is ~130 triangles
		if j["parts"] == null: n_off += 1; continue
		var m: Array = LAMP_MOVE[i - LAMP_OFF.size()]
		n_move += 1
		items.append([j, Vector3(m[0], m[1], m[2]), Vector3(m[3], m[4], m[5]), 0.0, 1.0])
		var cs := CollisionShape3D.new(); var cy := CylinderShape3D.new(); cy.radius = .14; cy.height = 5.0
		cs.shape = cy; cs.position = Vector3(m[3], m[4] + 2.5, m[5]); body.add_child(cs)
	var n := _lifted(items)
	if n: n.name = "MovedLamps"
	_info.append("lamps: %d removed, %d moved to the kerb%s" % [n_off, n_move, "" if short.is_empty() else "  (!) incomplete: %s" % str(short)])
	if not short.is_empty(): print("CityFix: lamp jobs that found too little: ", short)

# ---------------------------------------------------------------- 2. the old airport street -> the airfield
# 7.2's "airport": a widened street (z 116.5..131.5, a second dashed "runway" line at z 124) with a plane parked
# on it at (8, 122), a control tower on the corner block (12, 102), the NEO ANTALYA INT neon on the building
# north of it and the gate ring (+ its haze) at (-10, 94). And a second plane on the main crossroads at (0, 0).
# The crossroads plane (it lies square to the axes, nose +z) is the one the airfield gets; the street one goes.
const PLANE_MATS := ["Material_951", "Material_953", "Material_1"]      # body, wings + tail, the pink fin
func _airport_jobs() -> Dictionary:
	return {
		"plane": _job(AABB(Vector3(-5, 0, -4.5), Vector3(10, 4, 9)), PLANE_MATS, null, true),
		"plane2": _job(AABB(Vector3(2, 0, 116), Vector3(13, 4, 12)), PLANE_MATS),
		"tower": _job(AABB(Vector3(8.5, -1, 98.5), Vector3(7, 17, 7)), ["Material_663", "Material_950"], null, true),
		# the terminal hall (x -23..3, z 97.5..106.5, 9 m): its east end stood across the whole x=0 street
		"terminal": _job(AABB(Vector3(-23.3, -.1, 97.2), Vector3(26.6, 9.3, 9.6)), ["Material_675", "Material_700", "Material_947"]),
		"sign": _job(AABB(Vector3(-19, 9, 107.2), Vector3(18, 3.5, .8)), ["Material_948"], null, true),
		"ring": _job(AABB(Vector3(-11.5, -.2, 92.5), Vector3(3, .6, 3)), ["Material_10"], null, true),
		"beam": _job(AABB(Vector3(-11.1, -.2, 92.9), Vector3(2.2, 4.8, 2.2)), ["Material_666"], null, true),
		"strip": _job(AABB(Vector3(-62.5, -.5, 116), Vector3(95, 1, 16)), ["Material_935"]),      # the widened asphalt
		"dashes": _job(AABB(Vector3(-59, -.5, 123.5), Vector3(86, 1, 1)), ["Material_839"]),      # its runway line
	}

func _airport_done(j: Dictionary) -> void:
	var ns := []
	for k in j: ns.append("%s %d" % [k, j[k]["n"]])
	_info.append("airport: " + ", ".join(ns))
	var af := Airfield.new(); af.name = "Airfield"; add_child(af)
	af.build(_world, self, j)

# what the minimap draws as buildings: city_data.json colliders without the old control tower and terminal,
# + the airfield's
const MAP_GONE := [[12.0, 102.0], [-10.0, 102.0]]
static func is_gone(x: float, z: float) -> bool:
	for g in MAP_GONE:
		if absf(x - g[0]) < .1 and absf(z - g[1]) < .1: return true
	return false

static func map_blocks(list: Array) -> Array:
	if "--cfoff" in OS.get_cmdline_user_args(): return list
	var out := list.filter(func(b):
		if is_gone(float(b[0]), float(b[1])): return false
		return not Sacramento.is_gone(float(b[0]), float(b[1])) and not Kongre.is_gone(float(b[0]), float(b[1])) and not Kongre.is_old(float(b[0]), float(b[1])) and not Bulvar.is_gone(float(b[0]), float(b[1])) and Bulvar.moved(float(b[0]), float(b[1])).is_empty())
	for b in Airfield.BLOCKS + Sacramento.BLOCKS + EskiSehir.BLOCKS + Bulvar.blocks() + Carsi.blocks() + [[-50.0, -170.0, 4.5, 3.5]]: out.append(b.duplicate())
	var kb := Kongre.BODY.get_center(); out.append([kb.x, kb.y, Kongre.BODY.size.x * .5, Kongre.BODY.size.y * .5])
	return out

# ---------------------------------------------------------------- 3. Tower Bridge (8.8: Sacramento's)
# 8.8 "KÖPRÜ": the bridge is Sacramento's Tower Bridge now (1935, a vertical-lift bridge painted metallic gold). Every
# 7.2 part above the road goes (gold trusses + railings, stone shafts, blue roofs, windows, the name boards) and is
# rebuilt in code: two steel lattice towers (legs of see-through X panels from the Kit atlas, a portal truss over the
# road, a machinery house with a stepped top and lit slit windows), the lift span between them (a through truss hanging
# on cables, counterweights inside the legs), low lattice railings along the deck and both ramps (solid), sidewalks,
# lamp posts. The road (Material_1023 + its dashes) and its height are untouched: CityMap.BRIDGE, rides and missions
# work as before. Night: the lamps, the windows and a row of bulbs along the lift span glow warm (Kit "night").
const BRIDGE_X := [-228.0, -200.0]  # the two towers
const DECK_Y := 3.55                # the bridge's road (its dashes lie at 3.57)
const BR_X0 := -236.0; const BR_X1 := -192.0; const BR_RAMP := 13.0
const RAIL_Z := 5.62                # the railings, just outside the road (|z| 5.5)
const LEG_Z := 7.0; const LEG_HZ := 1.1; const LEG_HX := 1.3
const LEG_TOP := 26.0               # the machinery house starts here
const SPAN_TOP := 9.6               # the lift span's top chord
const GOLD := Color(1.0, .74, .2); const GOLD_D := Color(.86, .58, .16)

func _bridge_jobs() -> Array:
	var out := []
	out.append(_job(AABB(Vector3(-251, -.2, -10.2), Vector3(74, 34, 20.4)), ["Material_1032", "Material_1033", "Material_1034", "Material_1054", "Material_1055"]))
	out.append(_job(AABB(Vector3(-232, 6.0, -8.0), Vector3(36, 16, 16)), ["Material_10"]))
	return out

# the road height along the bridge (CityMap.ground_y's bridge part)
static func _deck_y(x: float) -> float:
	if x >= BR_X0 and x <= BR_X1: return DECK_Y
	var out: float = (x - BR_X1) if x > BR_X1 else (BR_X0 - x)
	return DECK_Y * clampf(1.0 - out / BR_RAMP, 0.0, 1.0)

static func _lattice(img: Image, w: int, h: int, c: Color, hi: Color, t := 2) -> void:
	img.fill(Color(0, 0, 0, 0))
	img.fill_rect(Rect2i(0, 0, w, t), hi); img.fill_rect(Rect2i(0, h - t, w, t), c)
	img.fill_rect(Rect2i(0, 0, t, h), c); img.fill_rect(Rect2i(w - t, 0, t, h), c)
	for i in w:
		var y := int(float(i) / w * h)
		img.fill_rect(Rect2i(i, y, 1, t), c); img.fill_rect(Rect2i(i, h - 1 - y - (t - 1), 1, t), c)

func _bridge_done(cut: Array) -> void:
	var ns := []
	for j in cut: ns.append(str(j["n"]))
	_info.append("bridge 7.2 parts cut: " + ", ".join(ns))
	var stone: Material = _mats.get("Material_1033")
	var gx := Color(1.0, .84, .38); var gc := Color(.98, .7, .18)
	var t_x := Kit.tile("br_x", 32, 32, func(i: Image): _lattice(i, 32, 32, gc, gx))
	var t_rail := Kit.tile("br_rail", 32, 16, func(i: Image): _lattice(i, 32, 16, gc, gx))
	var t_gold := Kit.tile_color(GOLD); var t_goldd := Kit.tile_color(GOLD_D)
	var t_grey := Kit.tile_color(Color(.62, .6, .58)); var t_walk := Kit.tile_color(Color(.74, .72, .68))
	var t_cable := Kit.tile_color(Color(.36, .34, .34)); var t_win := Kit.tile_color(Color(1.0, .78, .42))
	var t_bulb := Kit.tile_color(Color(1.0, .9, .62))
	var night := Kit.mat("night"); var plain := Kit.mat("solid")
	# the gold (solid + see-through lattice): Kit's materials + a soft warm glow after dark, as if floodlit
	var solid := Kit.mat("solid").duplicate() as StandardMaterial3D; var cutm := Kit.mat("cut").duplicate() as StandardMaterial3D
	var rod := LowPoly.flat_mat(); rod.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX   # bars (no texture)
	var cable := LowPoly.flat_mat(); cable.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	for m: StandardMaterial3D in [solid, cutm, rod]:
		m.emission_enabled = true; m.emission = Color(1.0, .78, .45) if m != rod else Color(1.0, .7, .25)
		if m != rod: m.emission_texture = Kit.atlas(); m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		m.emission_energy_multiplier = 0.0
	var flood := func(d):
		var on := bool(d.get("on", false))
		for m: StandardMaterial3D in [solid, cutm, rod]: m.emission_energy_multiplier = .22 if on else 0.0
	flood.call({"on": SkyCycle.me != null and SkyCycle.me.night})
	Bus.on("night", flood)
	var U := func(n: String) -> Rect2: return Kit.uv(n)
	var b := LowPoly.new()
	var W := Color.WHITE; var SH := Color(.86, .86, .86)
	var kb := func(m: Material, tile: String, c: Vector3, s: Vector3, col: Color, skip: int):    # a box on one Kit tile
		var uv: Rect2 = U.call(tile)
		var bs := Vector3(s.x * .5, s.y * .5, s.z * .5)
		for f in [[Vector3(1, 0, 0), 1], [Vector3(-1, 0, 0), 2], [Vector3(0, 0, 1), 4], [Vector3(0, 0, -1), 8], [Vector3(0, 1, 0), 16], [Vector3(0, -1, 0), 32]]:
			if skip & int(f[1]): continue
			var n: Vector3 = f[0]
			var u := Vector3(n.z, 0, -n.x) if absf(n.y) < .5 else Vector3(1, 0, 0)
			var v := Vector3.UP if absf(n.y) < .5 else Vector3(0, 0, -n.y)
			var o := c + n * absf(n.dot(bs)); var uu := u * absf(u.dot(bs)); var vv := v * absf(v.dot(bs))
			var k := 1.0 if n.y > .5 else (.92 if absf(n.x) > .5 else .84)
			if n.y < -.5: k = .7
			b.quad(m, o - uu - vv, o + uu - vv, o + uu + vv, o - uu + vv, n, Color(col.r * k, col.g * k, col.b * k), uv)
	var gb := func(c: Vector3, s: Vector3, col: Color, skip: int): kb.call(solid, t_gold, c, s, col, skip)    # a gold box
	# a lattice panel: an upright rectangle in the plane x = const (along z) or z = const (along x)
	var panel := func(p0: Vector3, p1: Vector3, h: float, tile: String, n: Vector3, y1: float):
		var top0 := p0 + Vector3.UP * h; var top1 := p1 + Vector3.UP * h
		if y1 >= 0.0: top1 = p1 + Vector3.UP * (y1 - p1.y)
		b.quad(cutm, p0, p1, top1, top0, n, W, U.call(tile))
	for x: float in BRIDGE_X:
		var inner := signf(-214.0 - x)      # towards the lift span
		# the pier in the river under each tower (solid: no walking under the bridge through it)
		if stone: b.box(stone, Vector3(x, 1.0, 0), Vector3(5.0, 4.0, 18.6), Color(.86, .86, .88), 0.0, true, 0.0, LowPoly.NO_TOP | LowPoly.NO_BOTTOM)
		gb.call(Vector3(x, 2.95, 0), Vector3(5.2, .3, 18.8), W, 32)
		for s: float in [-1.0, 1.0]:
			var zc := s * LEG_Z
			# corner posts
			for cx: float in [-1.0, 1.0]:
				for cz: float in [-1.0, 1.0]:
					gb.call(Vector3(x + cx * LEG_HX, (3.1 + LEG_TOP) * .5, zc + cz * LEG_HZ), Vector3(.42, LEG_TOP - 3.1, .42), W, 32)
			# the lattice faces, panel by panel, with a gold band every second panel
			var n_p := 9; var ph := (LEG_TOP - 3.1) / n_p
			for i in n_p:
				var y := 3.1 + ph * i
				for cx: float in [-1.0, 1.0]:
					panel.call(Vector3(x + cx * LEG_HX, y, zc - LEG_HZ), Vector3(x + cx * LEG_HX, y, zc + LEG_HZ), ph, t_x, Vector3(cx, 0, 0), -1.0)
				for cz: float in [-1.0, 1.0]:
					panel.call(Vector3(x - LEG_HX, y, zc + cz * LEG_HZ), Vector3(x + LEG_HX, y, zc + cz * LEG_HZ), ph, t_x, Vector3(0, 0, cz), -1.0)
				if i % 2 == 0 and i > 0: gb.call(Vector3(x, y, zc), Vector3(2 * LEG_HX + .1, .3, 2 * LEG_HZ + .1), W, 0)
			# the counterweight hanging inside the leg, and the leg's footing on the pier
			kb.call(plain, t_grey, Vector3(x, 17.5, zc), Vector3(1.7, 3.2, 1.5), Color.WHITE, 0)
			gb.call(Vector3(x, 3.4, zc), Vector3(2 * LEG_HX + .4, .6, 2 * LEG_HZ + .4), W, 32)
			# the lift cables: from the sheaves under the house down to the lift span's corner
			for dz: float in [-.18, .18]:
				var cx := x + inner * (LEG_HX - .35)
				b.beam(cable, Vector3(cx, SPAN_TOP + .2, s * 5.85 + dz), Vector3(cx, LEG_TOP, s * 5.85 + dz), .07, .07, Color(.4, .38, .38))
			# the stepped top over each leg: two shrinking blocks, slit windows on the outside
			gb.call(Vector3(x, 30.0, zc), Vector3(2 * LEG_HX + .2, 1.6, 2 * LEG_HZ + .6), W, 32)
			gb.call(Vector3(x, 31.2, zc), Vector3(2 * LEG_HX - .6, .8, 2 * LEG_HZ - .2), W, 32)
			gb.call(Vector3(x, 31.85, zc), Vector3(1.0, .5, 1.0), W, 32)
		# the portal truss over the road (between the legs' tops) and the machinery house on it
		for cx: float in [-1.0, 1.0]:
			var n4 := 4; var pw := 2.0 * (LEG_Z - LEG_HZ) / n4
			for i in n4:
				var z0 := -(LEG_Z - LEG_HZ) + pw * i
				panel.call(Vector3(x + cx * LEG_HX, 21.6, z0), Vector3(x + cx * LEG_HX, 21.6, z0 + pw), LEG_TOP - 21.6, t_x, Vector3(cx, 0, 0), -1.0)
		gb.call(Vector3(x, 21.6, 0), Vector3(2 * LEG_HX + .3, .5, 2 * (LEG_Z - LEG_HZ)), W, 0)
		gb.call(Vector3(x, (LEG_TOP + 29.2) * .5, 0), Vector3(2 * LEG_HX + .5, 29.2 - LEG_TOP, 2 * (LEG_Z + LEG_HZ) + .5), W, 0)
		gb.call(Vector3(x, 29.35, 0), Vector3(2 * LEG_HX + .8, .3, 2 * (LEG_Z + LEG_HZ) + .8), Color(.92, .9, .9), 0)   # cornice
		for cx: float in [-1.0, 1.0]:
			var fx := x + cx * (LEG_HX + .26)
			for wz: float in [-7.6, -6.4, -1.8, -.6, .6, 1.8, 6.4, 7.6]:
				b.quad(night, Vector3(fx, 26.7, wz - .32), Vector3(fx, 26.7, wz + .32), Vector3(fx, 28.6, wz + .32), Vector3(fx, 28.6, wz - .32), Vector3(cx, 0, 0), W, U.call(t_win))
	# the lift span: a through truss on both sides of the road between the towers, braced over the top
	var sx0: float = BRIDGE_X[0] + LEG_HX + .2; var sx1: float = BRIDGE_X[1] - LEG_HX - .2
	for s: float in [-1.0, 1.0]:
		var z := s * 5.95
		var n8 := 8; var pw := (sx1 - sx0) / n8
		for i in n8:
			panel.call(Vector3(sx0 + pw * i, DECK_Y, z), Vector3(sx0 + pw * (i + 1), DECK_Y, z), SPAN_TOP - DECK_Y, t_x, Vector3(0, 0, s), -1.0)
		gb.call(Vector3((sx0 + sx1) * .5, SPAN_TOP, z), Vector3(sx1 - sx0 + .4, .45, .5), W, 0)
		gb.call(Vector3((sx0 + sx1) * .5, DECK_Y + .25, z), Vector3(sx1 - sx0, .5, .5), W, 32)
		for ex: float in [sx0, sx1]: gb.call(Vector3(ex, (DECK_Y + SPAN_TOP) * .5, z), Vector3(.5, SPAN_TOP - DECK_Y, .5), W, 32)
		for i in 15:                       # bulbs along the top chord (glow at night)
			var bx := sx0 + 1.0 + (sx1 - sx0 - 2.0) * i / 14.0
			kb.call(night, t_bulb, Vector3(bx, SPAN_TOP + .3, z), Vector3(.18, .16, .18), W, 0)
	for i in 5:
		var bx := sx0 + (sx1 - sx0) * i / 4.0
		gb.call(Vector3(bx, SPAN_TOP, 0), Vector3(.35, .35, 11.9), W, 0)
	# the deck's gold edge girders + underside on the main spans
	for s: float in [-1.0, 1.0]:
		b.quad(solid, Vector3(BR_X0, 2.5, s * 5.52), Vector3(BR_X1, 2.5, s * 5.52), Vector3(BR_X1, DECK_Y, s * 5.52), Vector3(BR_X0, DECK_Y, s * 5.52), Vector3(0, 0, s), Color(.9, .9, .9), U.call(t_goldd))
	b.quad(solid, Vector3(BR_X0, 2.5, 5.52), Vector3(BR_X1, 2.5, 5.52), Vector3(BR_X1, 2.5, -5.52), Vector3(BR_X0, 2.5, -5.52), Vector3.DOWN, Color(.7, .7, .7), U.call(t_goldd))
	# railings (low lattice, solid) + sidewalks along the deck and both ramps, 2 m pieces
	var rx0 := BR_X0 - BR_RAMP; var rx1 := BR_X1 + BR_RAMP
	var segs := int(ceil((rx1 - rx0) / 2.0))
	for i in segs:
		var xa := rx0 + (rx1 - rx0) * i / segs; var xb := rx0 + (rx1 - rx0) * (i + 1) / segs
		var ya := _deck_y(xa); var yb := _deck_y(xb)
		for s: float in [-1.0, 1.0]:
			var z := s * RAIL_Z
			panel.call(Vector3(xa, ya, z), Vector3(xb, yb, z), 1.15, t_rail, Vector3(0, 0, s), yb + 1.15)
			b.beam(rod, Vector3(xa, ya + 1.18, z), Vector3(xb, yb + 1.18, z), .14, .1, GOLD)
			b.shape_box(Vector3((xa + xb) * .5, (ya + yb) * .5 + .7, z), Vector3(xb - xa, absf(yb - ya) + 1.4, .25))
			# sidewalk: a pale strip with a kerb line on the inside
			var lo := .012
			b.quad(plain, Vector3(xa, ya + lo, s * 4.3), Vector3(xb, yb + lo, s * 4.3), Vector3(xb, yb + lo, s * 5.5), Vector3(xa, ya + lo, s * 5.5), Vector3.UP, W, U.call(t_walk))
			b.quad(plain, Vector3(xa, ya + lo + .004, s * 4.22), Vector3(xb, yb + lo + .004, s * 4.22), Vector3(xb, yb + lo + .004, s * 4.36), Vector3(xa, ya + lo + .004, s * 4.36), Vector3.UP, W, U.call(t_grey))
		if i == 0 or i == segs - 1:        # end posts
			for s: float in [-1.0, 1.0]: gb.call(Vector3(xa if i == 0 else xb, (ya if i == 0 else yb) + .7, s * RAIL_Z), Vector3(.35, 1.4, .35), W, 32)
	# lamp posts (gold, a warm lamp head that glows at night) on both railings
	for lx: float in [-244.0, -233.0, -214.0, -195.0, -184.0]:
		var ly := _deck_y(lx)
		for s: float in [-1.0, 1.0]:
			var z := s * (RAIL_Z + .12)
			gb.call(Vector3(lx, ly + .2, z), Vector3(.36, .4, .36), W, 32)
			b.beam(rod, Vector3(lx, ly + .4, z), Vector3(lx, ly + 4.4, z), .14, .14, GOLD)
			b.beam(rod, Vector3(lx, ly + 4.3, z), Vector3(lx, ly + 4.3, z - s * .7), .1, .1, GOLD)
			kb.call(night, t_bulb, Vector3(lx, ly + 4.12, z - s * .7), Vector3(.34, .3, .34), W, 0)
			gb.call(Vector3(lx, ly + 4.38, z - s * .7), Vector3(.44, .1, .44), W, 0)
	var mi := b.commit(_world, "TowerBridge")
	Kit.flush()

# ---------------------------------------------------------------- dev
func _dev() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--cfwater": _dev_water()
		if a.begins_with("--cfbridge="): _dev_bridge_shots(a.substr(11))   # dev (8.8): Tower Bridge views -> DIR/br_*.png
		if a.begins_with("--cfground="):            # dev: --cfground=x,z;x,z... prints the ground height at each spot
			for _i in 20: await get_tree().physics_frame
			var out := []
			for part in a.substr(11).split(";"):
				var v := part.split(",")
				out.append("[%s, %.3f, %s]" % [v[0], _ground(float(v[0]), float(v[1])), v[1]])
			print("CFGROUND ", ", ".join(out))
			get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
		if a.begins_with("--cfshots="):             # dev: --cfshots=DIR;name,x,y,z,tx,ty,tz[,hour[,fov]];... = 3D-only shots from a free camera
			_dev_shots(a.substr(10).split(";"))     #      (she stands at the look-at point so the lamps near it are on; --cfsharp = full window pixels)
		if a.begins_with("--cfwalk="):              # dev: --cfwalk=x0,z0,x1,z1[,bike];... walks (or rides) her straight from one spot to
			_dev_walk(a.substr(9).split(";"))       #      the other and prints how far she got and the highest / lowest ground on the way
		if a.begins_with("--cfray="):               # dev: --cfray=x0,y0,z0,x1,y1,z1;... prints what each ray hits first
			for _i in 20: await get_tree().physics_frame
			for part in a.substr(8).split(";"):
				var v := part.split(",")
				var q := PhysicsRayQueryParameters3D.create(Vector3(float(v[0]), float(v[1]), float(v[2])), Vector3(float(v[3]), float(v[4]), float(v[5])))
				var hit := _world.get_world_3d().direct_space_state.intersect_ray(q)
				print("CFRAY %s: %s" % [part, ("hit %s at %s" % [(hit["collider"] as Node).name, hit["position"]]) if hit else "nothing"])
			get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
		if a.begins_with("--cftravel="):            # dev: --cftravel=zone = E at the gate agent, fly there, E at the airstrip, fly home
			_dev_travel(a.substr(11))

# the game's own camera first (start with --at near the bridge, --bike for the ride view), then free cameras
func _dev_bridge_shots(dir: String) -> void:
	await get_tree().create_timer(5.0).timeout
	var views := [["game", null, null, 13.0], ["bank_day", Vector3(-188, 3.0, 40), Vector3(-214, 13, 0), 13.0],
		["aerial", Vector3(-160, 62, 58), Vector3(-214, 6, 0), 13.0], ["bank_dusk", Vector3(-188, 3.0, 40), Vector3(-214, 13, 0), 19.4],
		["deck", Vector3(-208, 5.4, 2.5), Vector3(-230, 16, -2), 20.5], ["bank_night", Vector3(-240, 3.0, -38), Vector3(-214, 13, 0), 22.5]]
	var cam := Camera3D.new(); cam.fov = 60.0; cam.far = 600.0; _world.add_child(cam)
	for v in views:
		if SkyCycle.me: SkyCycle.me._pin_h = float(v[3])
		if v[1] != null:
			cam.global_position = v[1]; cam.look_at(v[2]); cam.make_current()
			for n in get_tree().root.find_children("*", "CanvasLayer", true, false): (n as CanvasLayer).visible = false
		for _i in 45: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(dir.path_join("br_%s.png" % v[0]))
		print("BRIDGESHOT ", v[0])
	get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)

# dev: --cfwater = drop her in all over the river and the sea (and hop off the bridge / the bank): she must get out and walk
func _dev_water() -> void:
	for _i in 60: await get_tree().physics_frame
	var hs := get_tree().root.find_children("*", "Hud", true, false)
	if hs.size(): await get_parent().call("_dev_clear", hs[0])
	var p := _world.get_node_or_null("Torii") as CharacterBody3D; var W: Array = p.get("water"); var bad := 0; var n := 0
	for r in W: print("WATER rect ", r)
	var spots := []                          # [stand here first or null, then here in the air, bike]
	for bike in [false, true]:
		spots.append([Vector3(-214, 3.7, 4), Vector3(-214, 7, 9), bike]); spots.append([Vector3(-206, 3.7, -4), Vector3(-202.6, 6, -12), bike])
		for z: float in [-380.0, -250.0, -130.0, -60.0, -12.0, 12.0, 60.0, 150.0, 260.0]: spots.append([null, Vector3(-230, 4, z), bike])
		for r in W:
			for u in 3:
				for v in 3: spots.append([null, Vector3(lerpf(maxf(r[0], -519), minf(r[1], 151), .1 + .4 * u), r[4] + 4.0, lerpf(maxf(r[2], -423), minf(r[3], 331), .1 + .4 * v)), bike])
	for q in spots:
		if Overlay.any() or p.get("dead"):
			print("WATERTEST (closing %s dead=%s)" % [Overlay._open.keys(), p.get("dead")])
			if hs.size(): await get_parent().call("_dev_clear", hs[0])
			Overlay.reset()
			while p.get("dead"): await get_tree().physics_frame
		p.set("hp", p.get("max_hp"))
		if p.get("on_bike"): p.call("_get_off")
		p.velocity = Vector3.ZERO; p.set("_safe", Vector3.INF)
		if q[0] != null:
			p.global_position = q[0]
			for _i in 40: await get_tree().physics_frame
		if q[2]: (p.get("bike") as Node3D).global_position = p.global_position; p.call("_get_on")
		p.global_position = q[1]; p.velocity = Vector3.ZERO; p.set("_dry_solid", false)
		for _i in 150: await get_tree().physics_frame
		var a := p.global_position; var best := 0.0
		for k in ["move_forward", "move_back"]:
			Input.action_press(k)
			for _i in 50: await get_tree().physics_frame; best = maxf(best, Vector2(p.global_position.x - a.x, p.global_position.z - a.z).length())
			Input.action_release(k)
		var w: Array = p.call("_water_at", a.x, a.z); var ok: bool = best > .8 and (w.is_empty() or a.y > w[4] + .9)
		n += 1; if not ok: bad += 1
		if not ok or q[0] != null: print("WATERTEST %s %s from %s -> %s moved %.1f" % ["ok" if ok else "BAD", "bike" if q[2] else "foot", q[1], a, best])
	print("WATERTEST done n=%d bad=%d" % [n, bad])
	get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)

func _dev_walk(runs: PackedStringArray) -> void:
	for _i in 60: await get_tree().physics_frame
	var hs := get_tree().root.find_children("*", "Hud", true, false)
	if hs.size(): await get_parent().call("_dev_clear", hs[0])
	var p := _world.get_node_or_null("Torii") as CharacterBody3D
	if WorldLife.me: WorldLife.me.cars.clear()                    # (nobody runs her over: this looks for walls)
	for run in runs:
		var v := run.split(",")
		var a := Vector3(float(v[0]), 0, float(v[1])); var to := Vector3(float(v[2]), 0, float(v[3]))
		var d := to - a; var yaw := atan2(-d.x, -d.z)
		var bike := v.size() > 4 and v[4] == "bike"
		a.y = _ground(a.x, a.z, 8.0) + .1          # (from 8 m down: not onto the bridge's high walkways)
		if p.get("on_bike"): p.call("_get_off")
		p.global_position = a; p.velocity = Vector3.ZERO; p.set("yaw", yaw); p.call("snap_camera")
		if bike:
			var bk: Node3D = p.get("bike"); bk.global_position = a; bk.rotation = Vector3(0, yaw + PI, 0); p.call("_get_on")
		Input.action_press("move_forward")
		if not bike: Input.action_press("sprint")
		var t := 0.0; var lo := INF; var hi := -INF; var stuck := 0.0; var last := p.global_position; var ok := false
		while t < 45.0:
			await get_tree().physics_frame; t += get_physics_process_delta_time()
			for o in Overlay._open.keys(): Overlay.close(o)                  # (9.6: a card or a call popping up is not a wall)
			if hs.size() and hs[0].box.visible: hs[0].skip_say()
			if Cutscene.busy(): Cutscene.me.end(true)
			p.set("hp", p.get("max_hp")); Input.action_press("move_forward")
			if bike: p.set("heading", yaw)
			else: p.set("yaw", yaw)
			var q := p.global_position
			lo = minf(lo, q.y); hi = maxf(hi, q.y)
			if Vector2(q.x - to.x, q.z - to.z).length() < 2.5: ok = true; break
			if q.distance_to(last) < .02: stuck += get_physics_process_delta_time()
			else: stuck = 0.0
			last = q
			if stuck > 2.0:                                        # what is in the way?
				for i in p.get_slide_collision_count(): var h := p.get_slide_collision(i); print("CFWALK touches %s at %s" % [(h.get_collider() as Node).get_path(), h.get_position()])
				break
		Input.action_release("move_forward"); Input.action_release("sprint")
		var q := p.global_position
		print("CFWALK %s %s -> %s: %s at (%.1f, %.2f, %.1f) after %.1fs, y %.2f..%.2f" % ["bike" if bike else "foot", str(Vector2(a.x, a.z)), str(Vector2(to.x, to.z)),
			"ARRIVED" if ok else "STOPPED", q.x, q.y, q.z, t, lo, hi])
	get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)

func _dev_travel(zone: String) -> void:
	for _i in 60: await get_tree().physics_frame
	var hs := get_tree().root.find_children("*", "Hud", true, false)
	if hs.size(): await get_parent().call("_dev_clear", hs[0])
	var p := _world.get_node_or_null("Torii") as CharacterBody3D
	var hot: Node = Hotspots.me
	p.global_position = Vector3(Airfield.GATE.x - 2.0, _ground(Airfield.GATE.x - 2.0, Airfield.GATE.y) + .1, Airfield.GATE.y)
	await get_tree().physics_frame
	print("CFTRAVEL at gate: prompt='%s'" % hot.call("prompt", p))
	hot.call("travel", zone)                    # what picking the destination in the GATE AGENT menu does
	await get_tree().create_timer(2.0).timeout
	print("CFTRAVEL abroad at %s" % p.global_position)
	var air: Vector2 = Hotspots.ZAIR[zone]           # she walks up to the airstrip sign
	p.global_position = Vector3(air.x + 1.0, _ground(air.x + 1.0, air.y, 8.0) + .1, air.y)
	await get_tree().physics_frame
	print("CFTRAVEL at the airstrip, prompt='%s'" % hot.call("prompt", p))
	print("CFTRAVEL E -> %s" % hot.call("try_travel", p))
	await get_tree().create_timer(2.0).timeout
	var q := p.global_position
	print("CFTRAVEL home at (%.1f, %.2f, %.1f), ground %.2f, prompt='%s'" % [q.x, q.y, q.z, _ground(q.x, q.z), hot.call("prompt", p)])
	get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)

func _dev_shots(parts: PackedStringArray) -> void:
	for _i in 60: await get_tree().process_frame
	var hs := get_tree().root.find_children("*", "Hud", true, false)
	if hs.size(): await get_parent().call("_dev_clear", hs[0])
	var box := _world.get_viewport().get_parent() as SubViewportContainer
	if box and "--cfsharp" in OS.get_cmdline_user_args(): box.stretch_shrink = 1
	var her := _world.get_node_or_null("Torii") as Node3D
	var c := Camera3D.new(); c.far = 420.0; _world.add_child(c)
	for i in range(1, parts.size()):
		var v := parts[i].split(",")
		if v.size() < 7: continue
		var at := Vector3(float(v[1]), float(v[2]), float(v[3])); var to := Vector3(float(v[4]), float(v[5]), float(v[6]))
		if v.size() > 7 and SkyCycle.me: SkyCycle.me._pin_h = float(v[7]); SkyCycle.me._tick(true)
		c.fov = float(v[8]) if v.size() > 8 else 60.0
		if her and not "--cfnoher" in OS.get_cmdline_user_args():
			her.global_position = Vector3(to.x, _ground(to.x, to.z) + .1, to.z)
			if her is CharacterBody3D: (her as CharacterBody3D).velocity = Vector3.ZERO
		c.global_position = at; c.look_at(to); c.make_current()
		for _i in 45: await get_tree().process_frame; c.make_current()
		await RenderingServer.frame_post_draw
		var img := _world.get_viewport().get_texture().get_image()
		img.save_png("%s/%s.png" % [parts[0], v[0]]); print("CFSHOT ", v[0], " ", img.get_size())
	get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)

func _ground(x: float, z: float, top := 80.0) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, top, z), Vector3(x, -30, z))
	var hit := _world.get_world_3d().direct_space_state.intersect_ray(q)
	return hit["position"].y if hit else 0.0

func _dump(box: AABB) -> void:
	print("CFDUMP box ", box)
	for mi in _chunks:
		if not (mi.global_transform * mi.get_aabb()).intersects(box): continue
		var src := mi.mesh as ArrayMesh
		var xf := mi.global_transform
		for s in src.get_surface_count():
			var b := src.surface_get_material(s) as BaseMaterial3D
			var arr := src.surface_get_arrays(s)
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var n := 0; var lo := Vector3.INF; var hi := -Vector3.INF
			for i in range(0, idx.size(), 3):
				var a := xf * v[idx[i]]; var bb := xf * v[idx[i + 1]]; var c := xf * v[idx[i + 2]]
				if box.has_point(a) and box.has_point(bb) and box.has_point(c):
					n += 1; lo = lo.min(a).min(bb).min(c); hi = hi.max(a).max(bb).max(c)
			if n == 0: continue
			print("CFDUMP %s s%d %s col=%s tr=%d unlit=%s tex=%s tris=%d lo=(%.2f,%.2f,%.2f) hi=(%.2f,%.2f,%.2f)" % [mi.name, s, b.resource_name if b else "?",
				b.albedo_color.to_html() if b else "", b.transparency if b else -1, b.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED if b else false,
				b.albedo_texture != null if b else false, n, lo.x, lo.y, lo.z, hi.x, hi.y, hi.z])

func _parts_dump(box: AABB, mats: PackedStringArray) -> void:
	for mi in _chunks:
		if not (mi.global_transform * mi.get_aabb()).intersects(box): continue
		var src := mi.mesh as ArrayMesh
		var xf := mi.global_transform
		for s in src.get_surface_count():
			var b := src.surface_get_material(s)
			if b == null or not (b.resource_name in mats): continue
			var arr := src.surface_get_arrays(s)
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var col = arr[Mesh.ARRAY_COLOR]
			var parent := {}; var key_of := {}
			var find := func(k):
				while parent[k] != k: k = parent[k]
				return k
			var tris := []
			for i in range(0, idx.size(), 3):
				var p := [xf * v[idx[i]], xf * v[idx[i + 1]], xf * v[idx[i + 2]]]
				if not (box.has_point(p[0]) and box.has_point(p[1]) and box.has_point(p[2])): continue
				var ks := []
				for q in p:
					var k := "%d_%d_%d" % [roundi(q.x * 50), roundi(q.y * 50), roundi(q.z * 50)]
					if not parent.has(k): parent[k] = k
					ks.append(k)
				var r0 = find.call(ks[0])
				for k in [ks[1], ks[2]]:
					var r = find.call(k)
					if r != r0: parent[r] = r0
				tris.append([ks[0], p, col[idx[i]] if col != null else Color.WHITE])
			var comp := {}
			for t in tris:
				var r = find.call(t[0])
				if not comp.has(r): comp[r] = [0, Vector3.INF, -Vector3.INF, t[2]]
				comp[r][0] += 1
				for q in t[1]: comp[r][1] = (comp[r][1] as Vector3).min(q); comp[r][2] = (comp[r][2] as Vector3).max(q)
			for r in comp:
				var c: Array = comp[r]
				print("CFPART %s %s tris=%d lo=(%.2f,%.2f,%.2f) hi=(%.2f,%.2f,%.2f) vc=%s" % [mi.name, b.resource_name, c[0], c[1].x, c[1].y, c[1].z, c[2].x, c[2].y, c[2].z, (c[3] as Color).to_html(false)])

func _under(x: float, z: float) -> void:
	var p := Vector2(x, z)
	for mi in _chunks:
		var cb := mi.global_transform * mi.get_aabb()
		if x < cb.position.x or x > cb.end.x or z < cb.position.z or z > cb.end.z: continue
		var src := mi.mesh as ArrayMesh
		var xf := mi.global_transform
		for s in src.get_surface_count():
			var b := src.surface_get_material(s) as BaseMaterial3D
			var arr := src.surface_get_arrays(s)
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			for i in range(0, idx.size(), 3):
				var a := xf * v[idx[i]]; var bb := xf * v[idx[i + 1]]; var c := xf * v[idx[i + 2]]
				if Geometry2D.point_is_inside_triangle(p, Vector2(a.x, a.z), Vector2(bb.x, bb.z), Vector2(c.x, c.z)):
					var lo := a.min(bb).min(c); var hi := a.max(bb).max(c)
					print("CFUNDER (%s,%s) %s s%d %s col=%s tex=%s lo=(%.2f,%.2f,%.2f) hi=(%.2f,%.2f,%.2f)" % [x, z, mi.name, s, b.resource_name if b else "?", b.albedo_color.to_html() if b else "",
						b.albedo_texture.resource_path.get_file() if b and b.albedo_texture else "-", lo.x, lo.y, lo.z, hi.x, hi.y, hi.z])
