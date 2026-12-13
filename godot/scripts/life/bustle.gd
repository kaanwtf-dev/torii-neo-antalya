# 8.4 "soul": one spot of 62_bustle's sidewalk life (see scripts/kinds/62_bustle.gd). A job per node:
#   walk   the groups going round one block on the sidewalk (walkers, couples, dog walkers, joggers, scooter kids)
#   patio  the people at one brick café's patio tables
#   bike   one cyclist on a quiet Midtown street
#   wait   someone at a corner waiting to cross
# People are the NPC bases (Npc), built a few per frame through the LifeHub when Torii comes near and freed when she
# leaves; they are top_level and moved in world space. Npc.all never lists them (quests / cutscenes never pick them).
extends Node3D

const HUB := preload("res://scripts/life/life_hub.gd")
const BUILD_R := {"walk": 24.0, "patio": 34.0, "wait": 32.0, "bike": 46.0}   # walk: from the block's edge
const FREE_R := {"walk": 36.0, "patio": 46.0, "wait": 44.0, "bike": 64.0}
const FAR := 22.0                    # past this, poses are updated every 3rd frame only (skinning is the cost)
const HIDE := 42.0                   # ... and past this nobody is drawn
static var live := 0                 # people built right now (--bustleinfo)
static var _info := -1
static var _shots_on := false
static var _nodes: Array = []

func _enter_tree() -> void: _nodes.append(self)
func _exit_tree() -> void: _nodes.erase(self)

# dev only (--bustleshots=DIR, with --perftour to keep her somewhere): a close-up of each kind of group near her,
# every 5 s, one per kind and hour: DIR/<job>_<kind>_<hour>.png
func _dev_shots(dir: String) -> void:
	var tree := get_tree()
	var cam := Camera3D.new(); cam.fov = 50.0; Props.me.world.add_child(cam)
	var done := {}
	for r in 5:
		await tree.create_timer(3.0 if r == 0 else 5.0).timeout
		var hr := int(_hour())
		print("BUSTLE live %d at %s hour %d" % [live, str(HUB.me.her.round()) if HUB.me else "?", hr])
		for nd in _nodes.duplicate():
			if not is_instance_valid(nd) or nd._state != 3: continue
			for g in nd.groups:
				var key := "%s_%s_%d" % [nd.job, str(g.get("kind", "")), hr]
				if done.has(key) or (g["men"] as Array).is_empty(): continue
				var m: Node3D = g["men"][0]
				if not is_instance_valid(m) or HUB.me == null or m.global_position.distance_to(HUB.me.her) > 30.0: continue
				done[key] = true
				var yaw := m.global_rotation.y
				var prev := cam.get_viewport().get_camera_3d()
				cam.global_position = m.global_position + Basis(Vector3.UP, yaw) * Vector3(2.2, 1.7, 3.6)
				cam.look_at(m.global_position + Vector3(0, .9, 0))
				cam.make_current()
				for c in tree.root.find_children("*", "CanvasLayer", true, false): (c as CanvasLayer).visible = false
				for _i in 3: await tree.process_frame; cam.make_current()
				await RenderingServer.frame_post_draw
				tree.root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, key])
				print("BUSTLESHOT ", key)
				if prev and prev != cam: prev.make_current()
				for c in tree.root.find_children("*", "CanvasLayer", true, false): (c as CanvasLayer).visible = true
const STEP := 1.5                    # walk path: a sample every 1.5 m
const INSET := 1.9                   # ... this far in from the kerb (canopy trunks stand at 1.2, patios start at 2.1)
const SIDE := [0.0, .5, -.4, 1.0]    # sideways tries (+ = away from the road) round a bench, a bin, a bus stop
const CARS_LINES := [-40.0, 0.0, 40.0]

var job := "walk"
var P := {}
var seed := 1
var rr := RandomNumberGenerator.new()
var _state := 0                      # 0 nothing, 1 measuring the path, 2 queued, 3 built
var _chk := 0.0
var _t := 0.0
var _talk_cd := 4.0
var groups: Array = []               # Dictionaries, one per moving / sitting group
var _pts: Array = []                 # walk: [Vector2 base point, Vector2 inward normal, ground y] per sample
var _side: PackedFloat32Array = []   # walk: the chosen sideways offset per sample (NAN = blocked)
var _measured := false
var _meas := 0                       # walk: samples measured so far
var _loop := true                    # walk: round the whole block, or back and forth on [_a, _b]
var _a := 0.0
var _b := 0.0
var _space: PhysicsDirectSpaceState3D
var _probe: BoxShape3D
var _patios: Array = []
var _kerbed: Array = []               # 9.7.1: scooters and bike racks on this block's kerb (they stick out 2 m): walk round them

func setup(p: Dictionary, sd: int) -> void:
	P = p; job = str(p.get("job", "walk")); seed = sd; rr.seed = sd
	_talk_cd = 3.0 + float(sd % 9)

func _centre() -> Vector3:
	if job == "bike" and not groups.is_empty(): return groups[0]["pos"]
	return global_position

func _her_d(h) -> float:
	if job == "walk":
		var r: Rect2 = P["blk"]
		var q := Vector2(clampf(h.her.x, r.position.x, r.end.x), clampf(h.her.z, r.position.y, r.end.y))
		return q.distance_to(Vector2(h.her.x, h.her.z))
	var c := _centre()
	return Vector2(h.her.x - c.x, h.her.z - c.z).length()

func _process(dt: float) -> void:
	var h = HUB.me
	if h == null or h.torii == null: return
	_t += dt
	var d := _her_d(h)
	_chk -= dt
	if _chk <= 0.0:
		_chk = .5
		if _state == 0 and d < BUILD_R[job]:
			if job == "walk" and not _measured: _state = 1      # the way is measured once (the city doesn't move)
			else: _state = 2; HUB.later(_build)
		elif _state == 3 and d > FREE_R[job]:
			_unbuild()
		if _info < 0: _info = 1 if OS.get_cmdline_user_args().has("--bustleinfo") else 0
		if _info == 1 and job == "walk" and Engine.get_process_frames() % 600 < 30 and _state == 3 and seed % 7 == 0:
			print("BUSTLE live %d  fps %.0f" % [live, Engine.get_frames_per_second()])
	if _state == 1:
		_measure()
		return
	if _state != 3: return
	match job:
		"walk": _walk(dt, h)
		"patio": _patio(h, d)
		"bike": _bike(dt, h)
		"wait": _wait(h, d)

# ================================================================ building
func _person(kind: String, sc := 1.0, k := 0) -> Npc:
	var n := Npc.new()
	add_child(n)
	n.setup(kind, "res://assets/npc/%s_%d.png" % [kind, posmod(seed + k * 5, 6)], sc, HUB.me.torii if HUB.me else null, posmod(seed * 31 + k * 977, 1 << 30))
	Npc.all.erase(n)
	live += 1
	n.tree_exiting.connect(func(): live -= 1)
	n.top_level = true
	n.mode = "still"
	return n

func _mi(mesh: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.top_level = true
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

static func _cached(key: String, make: Callable) -> Mesh:
	var h = HUB.me
	if h == null: return make.call()
	if not h.cache.has(key): h.cache[key] = make.call()
	return h.cache[key]

func _hour() -> float: return SkyCycle.me.hour if SkyCycle.me else 13.0
func _night() -> bool:
	var hr := _hour()
	return hr < 6.5 or hr >= 21.5

func dens() -> float:
	return Props.me.density_of({"density": [1.0, .7, .45]}) if Props.me else 1.0

func _build() -> void:
	if not is_inside_tree() or _state != 2: return
	if not _shots_on:
		_shots_on = true
		for x in OS.get_cmdline_user_args():
			if x.begins_with("--bustleshots="): _dev_shots(x.substr(14))
	rr.seed = seed                       # the same people every time she comes back
	_state = 3
	match job:
		"walk": _build_walk()
		"patio": _build_patio()
		"bike": _build_bike()
		"wait": _build_wait()

func _unbuild() -> void:
	for g in groups:
		for k in ["men", "things"]:
			for n in g.get(k, []):
				if is_instance_valid(n): (n as Node).queue_free()
	groups.clear()
	_gen += 1
	_state = 0

# ================================================================ walk: measuring the way round the block
static var _meas_frame := -1
func _measure() -> void:
	if _meas_frame == Engine.get_process_frames(): return       # one block measures per frame
	_meas_frame = Engine.get_process_frames()
	if _space == null:
		_space = get_world_3d().direct_space_state
		_probe = BoxShape3D.new(); _probe.size = Vector3(1.25, 1.2, 1.25)
		var r: Rect2 = P["blk"]
		var q := r.grow(-INSET)
		var cs := [q.position, Vector2(q.end.x, q.position.y), q.end, Vector2(q.position.x, q.end.y)]
		var ins := [Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1), Vector2(1, 0)]
		for e in 4:
			var a: Vector2 = cs[e]; var b: Vector2 = cs[(e + 1) % 4]
			var n := int(round(a.distance_to(b) / STEP))
			for i in n:
				var nrm: Vector2 = ins[e]
				if i == 0: nrm = (ins[e] + ins[(e + 3) % 4]).normalized()
				_pts.append([a.lerp(b, float(i) / n), nrm, 0.0])
		_side.resize(_pts.size())
		_patios = BR_patios()
		_kerbed = load("res://scripts/kinds/10_vehicles.gd").kerb_things(r)
	var ex := []
	if HUB.me and HUB.me.torii is CollisionObject3D: ex.append((HUB.me.torii as CollisionObject3D).get_rid())
	var stop := mini(_meas + 12, _pts.size())            # 12 samples a frame (~25 queries)
	while _meas < stop:
		var s: Array = _pts[_meas]
		var p: Vector2 = s[0]
		var rq := PhysicsRayQueryParameters3D.create(Vector3(p.x, 3.0, p.y), Vector3(p.x, -3.0, p.y)); rq.collision_mask = Props.NOT_PROPS
		var hit := _space.intersect_ray(rq)
		s[2] = hit.position.y if hit else 0.0
		_side[_meas] = NAN
		for o in SIDE:
			var c: Vector2 = p + (s[1] as Vector2) * (o + .33)
			if CityMap.surface(c.x, c.y) != CityMap.SIDEWALK and CityMap.surface(c.x, c.y) != CityMap.PLAZA: continue
			if _in_patio(c) or _by_kerbed(p + (s[1] as Vector2) * o): continue
			var sq := PhysicsShapeQueryParameters3D.new()
			sq.shape = _probe; sq.collision_mask = 1 | Props.PROP_LAYER; sq.exclude = ex
			sq.transform = Transform3D(Basis(), Vector3(c.x, float(s[2]) + .25 + .6, c.y))
			if _space.intersect_shape(sq, 1).is_empty():
				_side[_meas] = o; break
		_meas += 1
	if _meas < _pts.size(): return
	_measured = true
	# round the block if every sample is clear, else back and forth on the longest clear stretch
	var n := _pts.size()
	var first_bad := -1
	for i in n:
		if is_nan(_side[i]): first_bad = i; break
	_loop = first_bad < 0
	if not _loop:
		var best := 0; var run := 0; var best_end := 0
		for k in range(1, n + 1):
			var i := (first_bad + k) % n
			if is_nan(_side[i]): run = 0
			else:
				run += 1
				if run > best: best = run; best_end = first_bad + k
		if best < 6: _state = 3; return               # nowhere to walk: nobody here
		_b = float(best_end); _a = float(best_end - best + 1)
	_state = 2
	HUB.later(_build)

func BR_patios() -> Array:
	var out := []
	for s in load("res://scripts/kinds/42_brick.gd").sites():
		out.append((s["patio"] as Rect2).grow(.35)); out.append((s["foot"] as Rect2).grow(.2))
	return out

func _by_kerbed(c: Vector2) -> bool:
	for k: Array in _kerbed:
		var d: Vector2 = c - k[0]
		if absf(d.dot(k[1])) < .95 + .5 and absf(d.dot(Vector2(-k[1].y, k[1].x))) < float(k[2]) + .5 + STEP: return true
	return false

func _in_patio(c: Vector2) -> bool:
	for r in _patios: if (r as Rect2).has_point(c): return true
	return false

# where the way is at sample position s (any float; wraps round the block), and its ground height
func _way(s: float, lat: float) -> Vector3:
	var n := _pts.size()
	var i0 := posmod(int(floor(s)), n); var i1 := (i0 + 1) % n
	var f: float = s - floor(s)
	var A: Array = _pts[i0]; var B: Array = _pts[i1]
	var oa: float = _side[i0] if not is_nan(_side[i0]) else 0.0
	var ob: float = _side[i1] if not is_nan(_side[i1]) else oa
	var pa: Vector2 = A[0] + (A[1] as Vector2) * (oa + lat)
	var pb: Vector2 = B[0] + (B[1] as Vector2) * (ob + lat)
	var p := pa.lerp(pb, f)
	return Vector3(p.x, lerpf(A[2], B[2], f), p.y)

func _build_walk() -> void:
	if _pts.is_empty() or (not _loop and _b - _a < 5.0): return
	var mid: bool = P.get("mid", false)
	var night := _night()
	var k := dens()
	var n := maxi(1, int(round((4.0 if mid else 1.3) * k * (.6 if night else 1.0))))
	var span := float(_pts.size()) if _loop else _b - _a
	for i in n:
		var r := rr.randf()
		var kind := "solo"
		if r < .2: kind = "couple"
		elif r < .42: kind = "dog"
		elif r < .54: kind = "jog"
		elif r < .7: kind = "scoot"
		if night and (kind == "scoot" or kind == "jog"): kind = "solo"
		var sp: float = {"solo": rr.randf_range(1.1, 1.45), "couple": rr.randf_range(.95, 1.2), "dog": rr.randf_range(1.0, 1.25),
			"jog": rr.randf_range(2.6, 3.2), "scoot": rr.randf_range(1.8, 2.3)}[kind]
		var g := {"kind": kind, "men": [], "things": [], "dir": 1.0 if (i % 2 == 0) else -1.0, "sp": sp,
			"s": (_a if not _loop else 0.0) + span * (float(i) + rr.randf() * .6) / n, "yaw": 0.0, "ph": rr.randf() * TAU,
			"woman": rr.randf() < .5, "sc": rr.randf_range(.95, 1.03), "col": rr.randi() % 4, "i": i}
		_later(_make_walk.bind(g))

# one group's people (a LifeHub job each, so a block never builds 8 people in one frame)
func _make_walk(g: Dictionary) -> void:
	var i: int = g["i"]; var woman: bool = g["woman"]
	match str(g["kind"]):
		"solo":
			g["men"].append(_person("female" if woman else "male", g["sc"], i))
			g["sp"] = float(g["sp"]) * minf(1.0, (g["men"][0] as Npc).slow)      # old people stroll
		"couple":
			g["men"].append(_person("male", 1.0, i)); g["men"].append(_person("female", .97, i + 1))
		"dog":
			g["men"].append(_person("female" if woman else "male", 1.0, i))
			var col: int = g["col"]
			g["dogm"] = [_cached("bustle_dog%d_0" % col, _dog_mesh.bind(col, 0)), _cached("bustle_dog%d_1" % col, _dog_mesh.bind(col, 1)),
				_cached("bustle_dog%d_2" % col, _dog_mesh.bind(col, 2))]
			g["things"].append(_mi(g["dogm"][0]))
			g["things"].append(_mi(_cached("bustle_leash", _leash_mesh)))
		"jog":
			g["men"].append(_person("female" if woman else "male", 1.0, i))
		"scoot":
			g["men"].append(_person("female" if woman else "male", .66, i))
			g["things"].append(_mi(_cached("bustle_scooter", _scooter_mesh)))
	groups.append(g)

# a build job that is dropped if the spot was freed (or freed and built again) before its turn
var _gen := 0
func _later(f: Callable) -> void:
	var gen := _gen
	HUB.later(func():
		if is_inside_tree() and _state == 3 and gen == _gen: f.call())

# ================================================================ walk: moving
func _walk(dt: float, h) -> void:
	var her: Vector3 = h.her
	var talked := false
	for g in groups:
		# keep to your lane (the two ways pass side by side); a slower one ahead the same way: follow it, or (joggers) pass
		var lane := 0.0 if g["dir"] > 0 else .65
		var cap := float(g["sp"])
		for o in groups:
			if o == g or o["dir"] != g["dir"]: continue
			var gap := (float(o["s"]) - float(g["s"])) * float(g["dir"])
			if _loop: gap = fposmod(gap, float(_pts.size()))
			if gap > 0.0 and gap < 1.2 and float(o["sp"]) < cap:
				if g["kind"] == "jog": lane = .65 - lane
				else: cap = float(o["sp"])
		g["lat"] = move_toward(float(g.get("lat", 0.0)), lane, dt * 1.2)
		var lat: float = g["lat"]
		var here := _way(g["s"], lat)
		var ahead := _way(g["s"] + g["dir"] * .7, lat)
		var fw := Vector2(ahead.x - here.x, ahead.z - here.z)
		if fw.length_squared() > 1e-6: fw = fw.normalized()
		# she's in the way: stop and wait (and maybe say something)
		var to := Vector2(her.x - here.x, her.z - here.z)
		var blocked := to.length() < 1.6 and to.dot(fw) > 0.0 and absf(to.cross(fw)) < .9
		var sp: float = 0.0 if blocked else cap
		if blocked and not talked and _talk_cd <= 0.0 and h.calm():
			var who := "kopekci" if g["kind"] == "dog" and rr.randf() < .6 else ("bisikletci" if g["kind"] == "scoot" else "yuruyen")
			if HUB.talk(here + Vector3(0, 2.35, 0), who): _talk_cd = rr.randf_range(14.0, 26.0); talked = true
		g["s"] = float(g["s"]) + g["dir"] * sp * dt / STEP
		if _loop: g["s"] = fposmod(g["s"], float(_pts.size()))
		elif g["s"] >= _b: g["s"] = _b; g["dir"] = -1.0
		elif g["s"] <= _a: g["s"] = _a; g["dir"] = 1.0
		var want := atan2(fw.x, fw.y)
		g["yaw"] = lerp_angle(float(g["yaw"]), want, minf(1.0, dt * 6.0))
		# far: still moved every frame, posed every 3rd; very far: hidden
		var dh := Vector2(her.x - here.x, her.z - here.z).length()
		var show := dh < HIDE
		for n in g["men"]: (n as Node3D).visible = show
		for t in g["things"]: (t as Node3D).visible = show
		if dh > FAR and (Engine.get_process_frames() + int(g["ph"] * 10.0)) % 3 != 0:
			_place_only(g, here, sp, dt)
		elif show: _pose_group(g, here, sp, dt)
		else: _place_only(g, here, sp, dt)
	_talk_cd -= dt

# move without touching the bones (far away): the group keeps its place in the line
func _place_only(g: Dictionary, at: Vector3, sp: float, dt: float) -> void:
	g["ph"] = float(g["ph"]) + dt * (6.4 + sp * 1.6 if g["kind"] != "jog" else 10.5)
	var b := Basis(Vector3.UP, float(g["yaw"]))
	var men: Array = g["men"]
	for j in men.size():
		var n: Node3D = men[j]
		n.position = at + (b * Vector3(-.3 * (1.0 if j == 0 else -1.0), 0, 0) if men.size() > 1 else Vector3.ZERO) + (Vector3(0, .1, 0) if g["kind"] == "scoot" else Vector3.ZERO)
		n.rotation.y = g["yaw"]
	if g["kind"] == "scoot": (g["things"][0] as Node3D).global_transform = Transform3D(b, at)
	elif g["kind"] == "dog":
		var dog := g["things"][0] as Node3D
		var to := at + b * Vector3(-.15, 0, 1.25) + Vector3(0, .02, 0)
		var leash := g["things"][1] as Node3D
		leash.global_position += to - dog.global_position          # the leash rides along until the next pose
		dog.global_transform = Transform3D(b, to)

func _pose_group(g: Dictionary, at: Vector3, sp: float, dt: float) -> void:
	var yaw: float = g["yaw"]
	var b := Basis(Vector3.UP, yaw)
	var right := b * Vector3(-1, 0, 0)               # +z is forward, so -x is her right
	var men: Array = g["men"]
	g["ph"] = float(g["ph"]) + dt * (6.4 + sp * 1.6 if g["kind"] != "jog" else 10.5)
	var ph: float = g["ph"]
	match str(g["kind"]):
		"couple":
			for j in 2:
				var n: Npc = men[j]
				var sd := 1.0 if j == 0 else -1.0          # 0 on the right, 1 on the left
				n.position = at + right * .3 * sd + Vector3(0, absf(sin(ph + j)) * .04 if sp > .1 else 0.0, 0); n.rotation.y = yaw
				if sp > .1: n._gait(ph + j * .3, .45)
				else: n._idle()
				# the inner hands meet between them
				var inner := 1 if j == 0 else -1
				n.pose.arm(inner, -.15, 0, .42 * inner); n.pose.elbow(inner, -.2)
		"dog":
			var n: Npc = men[0]
			n.position = at + Vector3(0, absf(sin(ph)) * .04 if sp > .1 else 0.0, 0); n.rotation.y = yaw
			if sp > .1: n._gait(ph, .48)
			else: n._idle()
			n.pose.arm(-1, -.55, 0, .05); n.pose.elbow(-1, -.5)          # the leash hand forward
			var dog: MeshInstance3D = g["things"][0]
			var dp := at + b * Vector3(-.15, 0, 1.25) + Vector3(0, .02, 0)
			var dm: Array = g["dogm"]
			dog.mesh = dm[0] if sp < .1 else dm[1 + int(ph * .5) % 2]
			dog.global_transform = Transform3D(Basis(Vector3.UP, yaw + (sin(_t * .7 + ph * .1) * .25 if sp < .1 else 0.0)), dp)
			var hand := _hand(n, -1)
			var collar := dp + b * Vector3(0, .5, .33)
			var lv := collar - hand
			if lv.length() > .05:
				var lb := Basis.looking_at(lv.normalized(), Vector3.UP if absf(lv.normalized().y) < .98 else Vector3.FORWARD)
				(g["things"][1] as MeshInstance3D).global_transform = Transform3D(lb * Basis.from_scale(Vector3(1, 1, lv.length())), hand)
		"jog":
			var n: Npc = men[0]
			n.position = at + Vector3(0, absf(sin(ph)) * .09 if sp > .1 else 0.0, 0); n.rotation.y = yaw
			if sp > .1:
				n._gait(ph, .8)
				n.pose.elbow(-1, -1.3); n.pose.elbow(1, -1.3)
				n.pose.body(.12, 0, 0)
			else: n._idle()
		"scoot":
			var n: Npc = men[0]
			var sc: MeshInstance3D = g["things"][0]
			sc.global_transform = Transform3D(b, at)
			n.position = at + Vector3(0, .1, 0) + b * Vector3(.05, 0, -.05); n.rotation.y = yaw
			n._idle()
			n.pose.arm(-1, -1.05, 0, .1); n.pose.elbow(-1, -.25); n.pose.arm(1, -1.05, 0, -.1); n.pose.elbow(1, -.25)
			var kick := fmod(ph * .25, TAU)
			if sp > .1 and kick < 2.2:                     # a push now and then with the back foot
				n.pose.leg(1, sin(kick * 1.4) * .7); n.pose.knee(1, .25)
		_:
			var n: Npc = men[0]
			n.position = at + Vector3(0, absf(sin(ph)) * .05 if sp > .1 else 0.0, 0); n.rotation.y = yaw
			if sp > .1: n._gait(ph, .5)
			else: n._idle()

# a hand's position right now (the elbow's pose carried on by one more forearm), in global space (as life_person)
func _hand(n: Npc, side: int) -> Vector3:
	var sk: Skeleton3D = n.pose.sk
	var s := "p" if side > 0 else "m"
	var bs: int = n.pose.b["arm_" + s]; var be: int = n.pose.b["elb_" + s]
	var sh_r := sk.get_bone_global_rest(bs).origin; var el_r := sk.get_bone_global_rest(be)
	var fore := el_r.basis.inverse() * (el_r.origin - sh_r)
	var E := sk.get_bone_global_pose(be)
	return sk.global_transform * (E.origin + E.basis * fore)

# ================================================================ patio
func _build_patio() -> void:
	var seats: Array = P.get("seats", [])
	var night := _night()
	var k := dens()
	var i := 0
	for st in seats:
		var p: Vector2 = st["pos"]
		if CityMap.roll(p.x, p.y, "bustle_sit%d" % int(_hour() / 6.0)) > (.62 if not night else .45) * (.6 + .4 * k): continue
		_later(_make_sitter.bind(st, i))
		i += 1

func _make_sitter(st: Dictionary, i: int) -> void:
	var p: Vector2 = st["pos"]
	var woman := CityMap.roll(p.y, p.x, "bustle_sw") < .5
	var n := _person("female" if woman else "male", 1.0, i)
	var gy := CityMap.ground_y(p.x, p.y)
	var hips: float = Npc._hips.get(n.scene_kind, 1.0)
	n.position = Vector3(p.x, gy + float(st.get("y", .45)) + .07 - hips * n.scale.y, p.y)
	n.rotation.y = float(st["yaw"])
	groups.append({"men": [n], "things": [], "ph": CityMap.roll(p.x, p.y, "bustle_sp") * 20.0, "table": st["table"]})

func _patio(h, d: float) -> void:
	if d > 45.0: return
	if d > FAR and Engine.get_process_frames() % 3 != seed % 3: return
	for g in groups:
		var n: Npc = g["men"][0]
		if n.pose == null: continue
		n._sit()
		var P2: ToriiPose = n.pose
		var c := fmod(_t + float(g["ph"]), 14.0)
		if c < 1.8:
			P2.arm(-1, -1.15, 0, .15); P2.elbow(-1, -1.35); P2.head(.12, 0)      # a sip of çay
		elif c > 8.0 and c < 11.0:
			P2.arm(1, -.75 + sin(_t * 5.0) * .15, 0, -.2); P2.elbow(1, -.9)      # talking with a hand
			P2.head(0, sin(_t * 1.7) * .25)
		else:
			P2.arm(-1, -.7, 0, .1); P2.elbow(-1, -.9); P2.arm(1, -.7, 0, -.1); P2.elbow(1, -.9)   # hands on the table
	_talk_cd -= get_process_delta_time()
	if _talk_cd <= 0.0 and d < 7.5 and not groups.is_empty():
		var g: Dictionary = groups[rr.randi() % groups.size()]
		var n: Npc = g["men"][0]
		if HUB.talk(n.global_position + Vector3(0, 2.0, 0), "kafe"): _talk_cd = rr.randf_range(16.0, 30.0)
		else: _talk_cd = 2.0

# ================================================================ cyclist
func _build_bike() -> void:
	var R: Array = P["run"]
	var woman := rr.randf() < .45
	var n := _person("female" if woman else "male", 1.0, int(P.get("k", 0)))
	var g := {"men": [n], "things": [_mi(_cached("bustle_bike%d" % (seed % 3), _bike_mesh.bind(seed % 3)))],
		"u": rr.randf() * 100.0, "sp": rr.randf_range(4.2, 5.4), "v": 0.0, "pos": Vector3(R[3], 0, R[0]), "yaw": 0.0}
	groups.append(g)

const LANE := 1.6
# the stadium-shaped loop: east along z + LANE... (right-hand side), a U-turn, west along z - LANE, a U-turn
func _bike_at(u: float) -> Array:
	var R: Array = P["run"]
	var z0: float = R[0]; var x0: float = R[1]; var x1: float = R[2]
	var L := x1 - x0; var arc := PI * LANE
	var tot := 2.0 * L + 2.0 * arc
	u = fposmod(u, tot)
	if u < L: return [Vector2(x0 + u, z0 + LANE), PI * .5]
	u -= L
	if u < arc:
		var a := u / LANE                          # 0..PI round (x1, z0)
		return [Vector2(x1 + sin(a) * LANE, z0 + cos(a) * LANE), PI * .5 + a]
	u -= arc
	if u < L: return [Vector2(x1 - u, z0 - LANE), -PI * .5]
	u -= L
	var a2 := u / LANE
	return [Vector2(x0 - sin(a2) * LANE, z0 - cos(a2) * LANE), -PI * .5 + a2]

func _bike(dt: float, h) -> void:
	var g: Dictionary = groups[0] if not groups.is_empty() else {}
	if g.is_empty(): return
	var n: Npc = g["men"][0]
	var cur := _bike_at(g["u"])
	var p: Vector2 = cur[0]; var yaw: float = cur[1]
	var fw := Vector2(sin(yaw), cos(yaw))
	var want: float = g["sp"]
	# she's ahead in the lane: brake (and ring out)
	var to := Vector2(h.her.x - p.x, h.her.z - p.y)
	if to.length() < 4.5 and to.dot(fw) > 0.0 and absf(to.cross(fw)) < 1.4:
		want = 0.0
		if _talk_cd <= 0.0 and HUB.talk(Vector3(p.x, 2.6, p.y), "bisikletci"): _talk_cd = rr.randf_range(12.0, 20.0)
	# a traffic crossing ahead with a car near it: wait before the crossing
	if WorldLife.me:
		for X in CARS_LINES:
			var dx: float = (X - p.x) * fw.x
			if absf(fw.x) > .7 and dx > 4.6 and dx < 8.0:
				for c in WorldLife.me.cars:
					var cg: Node3D = c.get("g")
					if is_instance_valid(cg) and Vector2(cg.global_position.x - X, cg.global_position.z - p.y).length() < 16.0:
						want = 0.0; break
	_talk_cd -= dt
	g["v"] = move_toward(float(g["v"]), want, dt * (6.0 if want < float(g["v"]) else 1.6))
	g["u"] = float(g["u"]) + float(g["v"]) * dt
	var gy := CityMap.terrain_y(p.x, p.y)
	g["pos"] = Vector3(p.x, gy, p.y)
	var show := _her_d(h) < HIDE + 8.0
	n.visible = show; (g["things"][0] as Node3D).visible = show
	if not show: return
	var b := Basis(Vector3.UP, yaw)
	(g["things"][0] as MeshInstance3D).global_transform = Transform3D(b, g["pos"])
	var hips: float = Npc._hips.get(n.scene_kind, 1.0)
	n.position = g["pos"] + b * Vector3(0, 0, -.15) + Vector3(0, 1.08 - hips * n.scale.y, 0)
	n.rotation.y = yaw
	if n.pose == null: return
	if float(g["v"]) > .2:
		n.pose.ride(_t, float(g["v"]) * 2.0, 0.0)
	else:
		n._idle(); n.pose.arm(-1, -.85, 0, -.12); n.pose.arm(1, -.85, 0, .12)
		n.pose.leg(1, -.2, -.15); n.pose.leg(-1, -1.0); n.pose.knee(-1, 1.2)          # a foot down
	n.pose.body(.3, 0, 0)

# ================================================================ waiting at the corner
func _build_wait() -> void:
	var woman := rr.randf() < .5
	var n := _person("female" if woman else "male", rr.randf_range(.95, 1.02), 0)
	n.position = global_position; n.rotation.y = global_rotation.y
	groups.append({"men": [n], "things": [], "ph": rr.randf() * 30.0})

func _wait(_h, d: float) -> void:
	if d > 45.0 or groups.is_empty(): return
	if d > FAR and Engine.get_process_frames() % 3 != seed % 3: return
	var g: Dictionary = groups[0]
	var n: Npc = g["men"][0]
	if n.pose == null: return
	n._idle()
	var c := fmod(_t + float(g["ph"]), 20.0)
	if c < 5.0: n.pose.head(0, sin(c * 1.3) * .8)                         # left, right, left
	elif c > 11.0 and c < 16.0:
		n.pose.arm(-1, -1.0, 0, .3); n.pose.elbow(-1, -1.6); n.pose.head(.35, 0)      # a look at the phone

# ================================================================ meshes (Kit atlas, flat colours)
const DOG_COLS := [Color("d8a650"), Color("f2efe8"), Color("8a5a38"), Color("8c8f98")]

static func _dog_mesh(col: int, step: int) -> Mesh:
	var c: Color = DOG_COLS[col]
	var m := Kit.mesher()
	m.box(Vector3(0, .38, 0), Vector3(.26, .24, .62), c)                       # body
	m.box(Vector3(0, .55, .38), Vector3(.22, .22, .24), c)                     # head
	m.box(Vector3(0, .5, .53), Vector3(.12, .1, .12), c.lightened(.2))         # muzzle
	m.box(Vector3(0, .53, .6), Vector3(.05, .04, .03), Color("2a2a30"))        # nose
	for s in [-1, 1]:
		m.box(Vector3(.08 * s, .69, .34), Vector3(.06, .1, .05), c.darkened(.2))   # ears
	m.box(Vector3(0, .5, .26), Vector3(.24, .05, .06), Color("d03a5a"))        # collar
	m.box(Vector3(0, .5, -.38), Vector3(.05, .05, .2), c)                      # tail
	var sw: float = [0.0, .09, -.09][step]
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			var o: float = sw * float(sx * sz)
			m.box(Vector3(.08 * sx, .14, .22 * sz + o), Vector3(.07, .28, .07), c)
	return m.commit()

static func _leash_mesh() -> Mesh:
	var m := Kit.mesher()
	m.box(Vector3(0, 0, -.5), Vector3(.025, .025, 1.0), Color("c83a4a"))
	return m.commit()

static func _scooter_mesh() -> Mesh:
	var m := Kit.mesher()
	m.box(Vector3(0, .07, 0), Vector3(.14, .04, .62), Color("3fb6c8"))             # deck
	for z in [-.3, .3]: m.box(Vector3(0, .045, z), Vector3(.05, .09, .09), Color("30323a"))   # wheels
	m.box(Vector3(0, .5, .3), Vector3(.04, .86, .04), Color("c8ccd4"))             # stem
	m.box(Vector3(0, .92, .3), Vector3(.4, .04, .04), Color("30323a"))             # bar
	return m.commit()

const BIKE_COLS := [Color("e0503c"), Color("3c8ce0"), Color("5ab45a")]
static func _bike_mesh(col: int) -> Mesh:
	var c: Color = BIKE_COLS[col]
	var m := Kit.mesher()
	m.move(Vector3.ZERO, -PI * .5)                 # built with +x forward; this turns it to +z
	m.layer = "cut"
	var wheel := PackedVector2Array()
	for i in 8: wheel.append(Vector2(cos(i * TAU / 8.0), sin(i * TAU / 8.0)) * .38)
	for x in [-.55, .55]:
		var w := PackedVector2Array()
		for q in wheel: w.append(q + Vector2(x, .38))
		m.extrude(w, -.025, .025, Color("2c2e36"))
	var tube := func(a: Vector2, b: Vector2, wd: float, k: Color):
		var nn := (b - a).orthogonal().normalized() * wd
		m.extrude(PackedVector2Array([a + nn, b + nn, b - nn, a - nn]), -.03, .03, k)
	tube.call(Vector2(-.55, .38), Vector2(-.1, .4), .03, c)       # chain stay
	tube.call(Vector2(-.1, .4), Vector2(-.18, .98), .035, c)      # seat tube
	tube.call(Vector2(-.18, .9), Vector2(.42, .92), .035, c)      # top tube
	tube.call(Vector2(-.1, .4), Vector2(.42, .92), .035, c)       # down tube
	tube.call(Vector2(-.55, .38), Vector2(-.18, .9), .025, c)     # seat stay
	tube.call(Vector2(.55, .38), Vector2(.44, 1.05), .03, Color("c8ccd4"))   # fork + stem
	m.layer = "solid"
	m.box(Vector3(-.2, 1.02, 0), Vector3(.26, .06, .12), Color("30323a"))   # saddle
	m.box(Vector3(.44, 1.07, 0), Vector3(.05, .05, .56), Color("30323a"))   # handlebar
	m.box(Vector3(.62, .95, 0), Vector3(.2, .14, .3), Color("8a6a40"))      # a basket
	return m.commit()
