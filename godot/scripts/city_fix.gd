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
	[94, 7.354, 327, 94, 9.456, 319], [128, 3.686, 327, 128, 5.175, 319], [-259, 0.313, -295.6, -268.6, 1.072, -295.6], [-259, 0.976, -286, -265.6, 1.654, -286], [-259, 1.353, -276.4, -262.6, 1.722, -276.4]]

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
			_job(AABB(Vector3(float(n["x"]) - 2.6, .02, float(n["z"]) - 2.6), Vector3(5.2, 4.0, 5.2)), [])
	_run()
	_lamps_done(lamps_cut)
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
	return out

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
static func map_blocks(list: Array) -> Array:
	if "--cfoff" in OS.get_cmdline_user_args(): return list
	var out := list.filter(func(b):
		for g in MAP_GONE:
			if absf(float(b[0]) - g[0]) < .1 and absf(float(b[1]) - g[1]) < .1: return false
		return true)
	for b in Airfield.BLOCKS: out.append(b.duplicate())
	return out

# ---------------------------------------------------------------- 3. Tower Bridge
# 7.2 put a 5 x 7 x 15 stone block (y 0..7) right across the deck at each tower pair; it was walk-through. The
# two shafts beside the deck (|z| 4.9..9.3, from the deck up to the blue roofs) stay: they are the legs. The block
# goes; under the deck a pier takes its place, over the road a gatehouse with an arch joins the shafts.
const BRIDGE_X := [-200.0, -228.0]
const DECK_Y := 3.55                # the bridge's road (its dashes lie at 3.57)
const ARCH_SPRING := 8.8            # where the arch leaves the shafts (5.2 m over the road)
const ARCH_CROWN := 10.6
const GATE_TOP := 14.2
func _bridge_jobs() -> Array:
	var out := []
	for x: float in BRIDGE_X: out.append(_job(AABB(Vector3(x - 2.6, -.1, -7.6), Vector3(5.2, 7.2, 15.2)), ["Material_1033"]))
	return out

func _bridge_done(cut: Array) -> void:
	var ns := []
	for j in cut: ns.append(str(j["n"]))
	_info.append("bridge slabs cut: " + ", ".join(ns))
	var stone: Material = _mats.get("Material_1033"); var gold: Material = _mats.get("Material_1032"); var lit: Material = _mats.get("Material_10")
	if stone == null or gold == null or lit == null: return
	var b := LowPoly.new()
	var white := Color.WHITE; var shade := Color(.86, .86, .88); var deep := Color(.7, .7, .74)
	for x: float in BRIDGE_X:
		var hx := 2.2; var hz := 4.9
		# the pier under the deck, as wide as the shafts outside it (solid: no walking under the bridge through it)
		b.box(stone, Vector3(x, (-1.0 + 3.0) * .5, 0), Vector3(5.0, 4.0, 18.6), shade, 0.0, true, 0.0, LowPoly.NO_TOP | LowPoly.NO_BOTTOM)
		b.box(gold, Vector3(x, 2.95, 0), Vector3(5.2, .3, 18.8), white, 0.0, false, 0.0, LowPoly.NO_BOTTOM)
		# the gatehouse over the road: a stone block whose underside is a segmental arch (8 slices)
		var n := 8
		for i in n:
			var z0 := -hz + 2.0 * hz * i / n; var z1 := -hz + 2.0 * hz * (i + 1) / n
			var y0 := _arch_y(z0, hz); var y1 := _arch_y(z1, hz)
			for s: float in [-1.0, 1.0]:              # east and west faces
				var fx := x + s * hx
				b.quad(stone, Vector3(fx, y0, z0), Vector3(fx, y1, z1), Vector3(fx, GATE_TOP, z1), Vector3(fx, GATE_TOP, z0), Vector3(s, 0, 0), white)
			# the soffit (seen from the road), a shade darker
			var nrm := Vector3(0, -(z1 - z0), (y1 - y0)).normalized()
			if nrm.y > 0.0: nrm = -nrm
			b.quad(stone, Vector3(x - hx, y0, z0), Vector3(x + hx, y0, z0), Vector3(x + hx, y1, z1), Vector3(x - hx, y1, z1), nrm, deep)
			# gold voussoir trim round the arch on both faces
			for s: float in [-1.0, 1.0]:
				var fx := x + s * (hx + .06)
				b.quad(gold, Vector3(fx, y0, z0), Vector3(fx, y1, z1), Vector3(fx, y1 + .35, z1), Vector3(fx, y0 + .35, z0), Vector3(s, 0, 0), white)
		b.decal(stone, Vector3(x, GATE_TOP, 0), 2.0 * hx, 2.0 * hz, shade)
		# gold bands: a parapet along the top and one at the spring line, the keystone
		for s: float in [-1.0, 1.0]:
			b.box(gold, Vector3(x + s * (hx - .05), GATE_TOP + .2, 0), Vector3(.3, .4, 2.0 * hz), white)
			for t: float in [-1.0, 1.0]:      # impost bands on the shafts where the arch springs
				b.box(gold, Vector3(x + s * (hx + .08), ARCH_SPRING - .12, t * 7.1), Vector3(.16, .24, 4.6), white)
			b.box(gold, Vector3(x + s * (hx + .1), ARCH_CROWN + .45, 0), Vector3(.2, .9, .7), white)
			# three lit windows over the arch (the bridge's own window material, like the shafts' slits)
			for wz in [-2.6, 0.0, 2.6]:
				var fx := x + s * (hx + .03)
				b.quad(lit, Vector3(fx, 12.0, wz - .45), Vector3(fx, 12.0, wz + .45), Vector3(fx, 13.5, wz + .45), Vector3(fx, 13.5, wz - .45), Vector3(s, 0, 0), white)
		# solid where it looks solid: above the crown, and the two haunches beside it
		b.shape_box(Vector3(x, (ARCH_CROWN + GATE_TOP) * .5, 0), Vector3(2.0 * hx, GATE_TOP - ARCH_CROWN, 2.0 * hz))
		for s: float in [-1.0, 1.0]: b.shape_box(Vector3(x, (ARCH_SPRING + .9 + GATE_TOP) * .5, s * (hz - 1.0)), Vector3(2.0 * hx, GATE_TOP - ARCH_SPRING - .9, 2.0))
	var mi := b.commit(_world, "BridgeGates")
	Tint.apply(mi)

# the arch's underside at z (|z| <= hz): ARCH_SPRING at the shafts, ARCH_CROWN in the middle (a circle segment)
static func _arch_y(z: float, hz: float) -> float:
	var rise := ARCH_CROWN - ARCH_SPRING
	var r := (hz * hz + rise * rise) / (2.0 * rise)
	return ARCH_CROWN - r + sqrt(maxf(0.0, r * r - z * z))

# ---------------------------------------------------------------- dev
func _dev() -> void:
	for a in OS.get_cmdline_user_args():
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

func _dev_walk(runs: PackedStringArray) -> void:
	for _i in 60: await get_tree().physics_frame
	var hs := get_tree().root.find_children("*", "Hud", true, false)
	if hs.size(): await get_parent().call("_dev_clear", hs[0])
	var p := _world.get_node_or_null("Torii") as CharacterBody3D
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
		while t < 30.0:
			await get_tree().physics_frame; t += get_physics_process_delta_time()
			if bike: p.set("heading", yaw)
			else: p.set("yaw", yaw)
			var q := p.global_position
			lo = minf(lo, q.y); hi = maxf(hi, q.y)
			if Vector2(q.x - to.x, q.z - to.z).length() < 2.5: ok = true; break
			if q.distance_to(last) < .02: stuck += get_physics_process_delta_time()
			else: stuck = 0.0
			last = q
			if stuck > 2.0: break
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
