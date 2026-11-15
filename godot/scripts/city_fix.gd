# 8.3 city fixes. city.glb is the frozen 7.2 world, so (like Ambient and WorldLife) setup() runs BEFORE
# main._solidify and edits COPIES of the touched chunk meshes: it cuts triangles out (or lifts them into nodes of
# their own) and then builds the new things in code.
#  1. Street lamps that stood ON a road: the four on downtown road centre lines and the two loose ones in the
#     south lot are gone; the 27 in the middle of the three suburb streets and the 3 on the mountain road moved
#     to the kerb. lamp_posts() gives main the corrected list (lights + halos follow it).
#  2. The two planes on the ground (the main crossroads, the old "airport" street) are gone, and that street is a
#     normal street again. Its runway, plane, control tower and neon sign moved to a real AIRFIELD at the south-west
#     edge of town (AIR_*): fence + gate, hangar, terminal hut, apron, runway lights that glow at night, windsock.
#     Hotspots / missions.json / the minimap point at AIR_GATE now.
#  3. Tower Bridge: the two stone slabs across the deck are gone; each tower pair now stands on two solid piers
#     and carries a gatehouse with an arch she walks and rides under.
class_name CityFix
extends Node

static var me: CityFix

# ---------------------------------------------------------------- 1. lamps
# posts that stood on asphalt and have a neighbour on the kerb already: removed
const LAMP_OFF := [[-40, 6], [80, 6], [6, -40], [6, 80], [-3, 180], [15, 180]]
# posts in the middle of a street with nothing beside them: [old x, y, z, new x, y, z] (1.5 m off the road edge)
const LAMP_MOVE := []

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
	if "--cfoff" in OS.get_cmdline_user_args(): return          # dev: the city as 7.2 left it (before shots)
	var lamps_cut := _lamp_jobs()
	_run()
	_lamps_done(lamps_cut)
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
	var body := StaticBody3D.new(); body.name = "MovedLampPosts"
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
	if n: n.name = "MovedLamps"; _world.add_child(body)
	_info.append("lamps: %d removed, %d moved to the kerb%s" % [n_off, n_move, "" if short.is_empty() else "  (!) incomplete: %s" % str(short)])
	if not short.is_empty(): print("CityFix: lamp jobs that found too little: ", short)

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

func _ground(x: float, z: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, 80, z), Vector3(x, -30, z))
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
