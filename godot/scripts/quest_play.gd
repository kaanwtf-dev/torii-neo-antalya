# Dev (9.7.1): --cfplay[=id,id..] (headless: --headless --fixed-fps 60 before --). Plays side quests and the thief goblin
# with her real keys: W + Shift held, the camera turned towards the next point of a path found on a 1 m grid over what she
# can stand on (rays + her body's box, so stairs, decks and the bridge count), E / T / F pressed as key events. No teleports
# after the start. Prints one PLAY line per step (time taken, time allowed if it has a clock, metres walked, where she got
# stuck) and "CFPLAY done bad=N". ids: mola altin parti sincap odev tramvay pazar yol gob_foot gob_bike (default: all).
extends RefCounted

const ALL := ["mola", "altin", "parti", "sincap", "odev", "tramvay", "pazar", "yol", "gob_foot", "gob_bike"]
static func UNITS() -> Array:                           # 10.0: the 16 textbook-unit side quests + a replay
	var out := []
	for Q in Quests.me.D["QUESTS"]: if str(Q["id"]).begins_with("u"): out.append(Q["id"])
	return out + ["replay"] + MPUZ()
static func MPUZ() -> Array:                            # 10.4: every main mission with a puzzle step, played as a replay: m_<id>
	var out := []
	for mm in Missions.me.M:
		for st in mm["steps"]: if st.get("t") == "pick": out.append("m_" + str(mm["id"])); break
	return out
const JOG := 7.3                          # player.gd WALK: her running speed without Shift
static var m: Node; static var p: CharacterBody3D; static var hud: Hud; static var tr: SceneTree
static var space: PhysicsDirectSpaceState3D
static var _box: PhysicsShapeQueryParameters3D
static var dist := 0.0; static var clock := 0.0; static var stuck: Array = []; static var bad := 0
static var _cache := {}
static var _blocked := {}
static var _dbg_t := -99.0
static var _kl := -1                                  # 10.7: kills_left last seen, and when it last changed
static var _kl_t := 0.0

static func run(main: Node, pl: CharacterBody3D, h: Hud, arg: String) -> void:
	m = main; p = pl; hud = h; tr = m.get_tree()
	for i in 120: await tr.physics_frame
	await m.call("_dev_clear", hud)
	load("res://scripts/street_walk.gd").calm(m)
	if Carsi.me: Carsi.me.process_mode = Node.PROCESS_MODE_INHERIT; Carsi.me.tram.position = Vector3(Carsi.STOPS[0][1], Carsi.me.tram.position.y if Carsi.me.tram.position.y > -10 else 0.0, Carsi.me.tram.position.z if Carsi.me.tram.position.y > -10 else -200.0)
	space = p.get_world_3d().direct_space_state
	_box = PhysicsShapeQueryParameters3D.new(); var sh := BoxShape3D.new(); sh.size = Vector3(.7, 1.3, .7); _box.shape = sh
	_box.collision_mask = p.collision_mask; _box.exclude = [p.get_rid()]
	if arg == "shots": await _shots(); tr.root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST); return
	if arg == "mshots": await _mshots(); tr.root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST); return
	if arg == "mert": await _mert_shots(); tr.root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST); return
	if arg == "spots": _spots(); print("CFPLAY done bad=%d" % bad); tr.root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST); return
	var ids: Array = (ALL + UNITS()) if arg == "" else (UNITS() if arg == "units" else Array(arg.split(",")))
	for id in ids:
		dist = 0.0; clock = 0.0; stuck.clear(); _blocked.clear()
		if id.begins_with("gob"): await _goblin(id == "gob_bike")
		elif id == "replay": await _replay()
		elif id.begins_with("m_"): await _replay(id.substr(2))
		else: await _quest(id)
	print("CFPLAY done bad=%d" % bad)
	tr.root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)

# --cfplay=spots: every point of the unit quests on open ground she can stand on? prints SNAP lines (tools/quests/unit_quests.py reads them)
static func _ok_at(x: float, z: float) -> bool:
	var g := ground(x, z, 1.0)
	return not is_nan(g) and g < 1.5 and open_at(x, g, z) and CityMap.is_walkable(x, z)

static func _spots() -> void:
	var snap := {}
	for Q in Quests.me.D["QUESTS"] + [{"id": "tekrar", "giver": "tekrar", "parts": [{"steps": []}]}]:
		if not str(Q["id"]).begins_with("u") and Q["id"] != "tekrar": continue
		var G: Dictionary = Quests.me._giver(Q["giver"])
		var pts := [["giver", G["x"], G["z"]]]
		var steps: Array = Q["parts"][0]["steps"]
		for i in steps.size():
			var st: Dictionary = steps[i]
			if st.has("x") and (st["t"] != "choice" or st.has("npc")): pts.append(["s%d" % i, st["x"], st["z"]])
			for k in ["spots", "pickups"]:
				var a: Array = st.get(k, [])
				for j in a.size(): pts.append(["s%d/%s%d" % [i, k, j], a[j][0], a[j][1]])
			if st.has("spawn"): pts.append(["s%d/spawn" % i, st["spawn"]["x"], st["spawn"]["z"]])
		_snap_pts(Q["id"], pts, snap)
	for mm in Missions.me.M:                              # 10.4: the main missions' puzzle steps (tools/quests/mission_puzzles.py)
		var pts := []
		for i in mm["steps"].size():
			var st: Dictionary = mm["steps"][i]
			if st.get("t") != "pick": continue
			pts.append(["s%d" % i, st["x"], st["z"]])
			for j in st["spots"].size(): pts.append(["s%d/spots%d" % [i, j], st["spots"][j][0], st["spots"][j][1]])
		for j in (mm.get("pickups", []) as Array).size():       # (and where the mission's own pickups lie: one in a wall can't be taken)
			var pk: Dictionary = mm["pickups"][j]
			if float(pk["x"][0]) < 400.0: pts.append(["pk%d" % j, pk["x"][0], pk["z"][0]])      # (not the trips abroad)
		_snap_pts("m_" + str(mm["id"]), pts, snap)
	print("SNAP " + JSON.stringify(snap))

static func _snap_pts(qid: String, pts: Array, snap: Dictionary) -> void:
	for pt in pts:
		var x: float = pt[1]; var z: float = pt[2]
		if _ok_at(x, z) and _ok_at(x + .8, z) and _ok_at(x - .8, z) and _ok_at(x, z + .8) and _ok_at(x, z - .8): continue
		var got := false
		for r in range(1, 30):
			for a in 16:
				var q := Vector2(x, z) + Vector2.from_angle(TAU * a / 16.0) * float(r) * .5
				if _ok_at(q.x, q.y) and _ok_at(q.x + .8, q.y) and _ok_at(q.x - .8, q.y) and _ok_at(q.x, q.y + .8) and _ok_at(q.x, q.y - .8):
					snap["%s/%s" % [qid, pt[0]]] = [snappedf(q.x, .1), snappedf(q.y, .1)]; got = true; break
			if got: break
		if not got: bad += 1; _say("SPOT %s/%s (%.1f, %.1f) nothing open within 15 m" % [qid, pt[0], x, z])

# --cfplay=shots --shotdir=DIR (windowed): the lamp puzzle, the sign puzzle, a drop, Mert's replay list, the quest log
static func _snapshot(name: String) -> void:
	var dir := "user://"
	for a in OS.get_cmdline_user_args(): if a.begins_with("--shotdir="): dir = a.substr(10)
	for i in 40: await tr.process_frame
	tr.root.get_texture().get_image().save_png(dir.path_join(name + ".png")); _say("shot " + name)

static func _stand(at: Vector3, look: Vector3) -> void:
	p.global_position = Vector3(at.x, ground(at.x, at.z, 1.0) + .05, at.z); p.velocity = Vector3.ZERO
	var d := look - at; p.set("yaw", atan2(-d.x, -d.z)); p.set("pitch", .12)
	if p.has_method("snap_camera"): p.call("snap_camera")

static func _to_step(id: String, t: String) -> Dictionary:
	var Q := Quests.me
	SaveBridge.data["q"].erase(id); Q.abandon(); Q.start(id)
	for i in 8:
		if Q.cur_step().get("t") == t: break
		Q.next_step()
	for i in 10: await tr.physics_frame
	quiet(); hud.skip_say(); Overlay.reset()
	return Q.cur_step()

static func _shots() -> void:
	var Q := Quests.me
	SaveBridge.data["lvl"] = maxi(9, SaveBridge.get_i("lvl", 1))
	var st := await _to_step("u04_kemal", "pick")
	var c := Vector3(st["x"], 0, st["z"])
	_stand(c + Vector3(0, 0, -7.5), c)
	Q._pick_spot(int(st["order"][0])); Q._pick_spot(int(st["order"][1]))
	quiet(); await _snapshot("lamps")
	st = await _to_step("u02_elif", "pick")
	c = Vector3(st["x"], 0, st["z"]); _stand(c + Vector3(0, 0, 7.5), c); await _snapshot("signs")
	st = await _to_step("u06_selin", "pick")
	c = Vector3(st["x"], 0, st["z"]); _stand(c + Vector3(0, 0, -7.5), c); await _snapshot("boxes")
	st = await _to_step("u14_salih", "pick")                 # 10.4: word tiles, two already touched
	c = Vector3(st["x"], 0, st["z"]); _stand(c + Vector3(0, 0, -7.0), c)
	Q._pick_spot(int(st["order"][0])); Q._pick_spot(int(st["order"][1])); quiet(); await _snapshot("words")
	st = await _to_step("u07_cemil", "pick")                 # 10.4: doors
	c = Vector3(st["x"], 0, st["z"]); _stand(c + Vector3(0, 0, -7.5), c); await _snapshot("doors")
	st = await _to_step("u03_osman", "drop")
	for i in 30: await tr.physics_frame
	var mobs: Array = Q.r.get("mobs", [])
	for e in mobs: e.sp = 0.0; e.dmg = 0
	if mobs.size():
		Q.qa["pity"] = 99; Q._drop_roll(st, mobs[0]); mobs[0].queue_free()
		var it: Vector3 = Shops.me.items[-1]["node"].global_position
		_stand(it + Vector3(3.5, 0, 3.5), it)
	quiet(); await _snapshot("drop")
	Q.abandon()
	var G := Q._giver("tekrar"); var gp := Vector3(G["x"], 0, G["z"])
	_stand(gp + Vector3(1.5, 0, 2.5), gp); await _snapshot("mert")
	Missions.me.replay_menu(); await _snapshot("replay_menu")
	hud._pick_choice(-1); Overlay.reset()
	Q.toggle_log(); await _snapshot("questlog")

# --cfplay=mshots --shotdir=DIR (windowed, 10.7): the main missions' new puzzle steps (scratch save only: it jumps the story)
static func _mshots() -> void:
	var M := Missions.me
	SaveBridge.data["lvl"] = maxi(9, SaveBridge.get_i("lvl", 1))
	if not M.began:                                          # (as _replay: her story's opening scene would hold the camera)
		M.begin()
		for i in 900:
			if Cutscene.busy() and Cutscene.me: Cutscene.me.end(true)
			if Overlay.any(): hud.skip_say()
			await tr.physics_frame
			if M.step >= 0 and not Cutscene.busy() and not Overlay.any(): break
	for id in ["avo", "pena", "cruze", "plaj", "bazaar", "arena", "djset"]:
		for i in M.M.size():
			if str(M.M[i]["id"]) != id: continue
			M._end_step(); M.idx = i; M.m = (M.M[i] as Dictionary).duplicate(true)
			var k := 0
			for j in M.m["steps"].size(): if M.m["steps"][j].get("pz"): k = j
			M.step = k - 1; M._advance()
		for i in 20: await tr.physics_frame
		quiet(); hud.skip_say(); Overlay.reset()
		var st := M._st(); var c := Vector3(st["x"], 0, st["z"])
		var at := c + Vector3(0, 0, -7.5)
		for d in [Vector3(0, 0, -7.5), Vector3(0, 0, 7.5), Vector3(7.5, 0, 0), Vector3(-7.5, 0, 0)]:
			if _ok_at(c.x + d.x, c.z + d.z) and _ok_at(c.x + d.x * 1.4, c.z + d.z * 1.4): at = c + d; break
		_stand(at, c)
		for i in 30:
			await tr.physics_frame
			quiet(); hud.skip_say(); Overlay.reset()
		if st["look"] in ["word", "lamp", "sign"]: M._mpick(int(st["order"][0]))
		quiet(); await _snapshot("m_" + id)

# --cfplay=mert --shotdir=DIR (windowed, 10.5.1): Mert up close (moustache, cigarette, pack), mid-fart, at game
# distance, and his replay menu
static func _mert_shots() -> void:
	var Q := Quests.me; var M: Mert = Q.mert
	if M == null: _say("no Mert"); bad += 1; return
	var n := M.n; var fwd := n.global_transform.basis.z.normalized(); var side := fwd.cross(Vector3.UP).normalized()
	_stand(n.global_position + fwd * 4.0 + side * 1.5, n.global_position)
	quiet(); Overlay.reset()
	var cam := Camera3D.new(); cam.fov = 40.0; cam.near = .05; p.get_parent().add_child(cam)
	var head := n.global_position + Vector3(0, 1.93, 0)
	cam.global_position = head + fwd * 1.3 + side * .35 + Vector3(0, .02, 0); cam.look_at(head - Vector3(0, .2, 0)); cam.current = true
	M._drag = 99.0; M._zip = 99.0; M._fart = 99.0
	await _snapshot("mert_face")
	cam.global_position = n.global_position + fwd * 2.3 + side * .5 + Vector3(0, 1.5, 0); cam.look_at(n.global_position + Vector3(0, 1.3, 0))
	M.flip(); for i in 8: await tr.process_frame
	await _snapshot("mert_body_zippo")
	cam.global_position = n.global_position + fwd * 1.0 + side * 4.2 + Vector3(0, 1.6, 0); cam.look_at(n.global_position + Vector3(0, 1.3, 0))
	M.fart(); for i in 20: await tr.physics_frame
	await _snapshot("mert_fart")
	cam.current = false; cam.queue_free()
	if p.has_method("snap_camera"): p.call("snap_camera")
	M.drag(); for i in 90: await tr.physics_frame
	await _snapshot("mert_game_distance")
	Missions.me.replay_menu(0, Q._giver("tekrar")["name"], Q._bb(str(Q._giver("tekrar").get("offer", "")))); await _snapshot("mert_replay_menu")
	if LevelUp.me: LevelUp.me.close_tip()
	hud._detail_show(Teach.unit_detail(2, 1)); await _snapshot("mert_replay_hover")          # 10.8: pointing at a row
	hud._pick_choice(-1); Overlay.reset()
	# 10.8: his café corner from the side, then the batch G people
	var cam2 := Camera3D.new(); cam2.fov = 50.0; cam2.near = .05; p.get_parent().add_child(cam2)
	cam2.global_position = n.global_position + fwd * 2.6 + side * 2.2 + Vector3(0, 1.7, 0); cam2.look_at(n.global_position + Vector3(0, .8, 0)); cam2.current = true
	if LevelUp.me: LevelUp.me.close_tip()
	await _snapshot("mert_cafe")
	Q._spawn_nermin()
	for nm in ["DRIVER ANDERSON", "KATIE", "DR. AHMED KAAN", "AUNT REMY", "LITTLE COUSINS", "THE LITTLE COUSINS", "SAİME TEYZE"]:
		for x in Npc.all:
			if not (is_instance_valid(x) and str(x.npc_name).begins_with(nm)): continue
			var f2: Vector3 = x.global_transform.basis.z.normalized()
			_stand(x.global_position + f2 * 5.0, x.global_position)
			cam2.global_position = x.global_position + f2 * 3.2 + Vector3(0, 2.3, 0); cam2.look_at(x.global_position + Vector3(0, 1.1, 0))
			for i in 30: await tr.physics_frame
			if LevelUp.me: LevelUp.me.close_tip()
			await _snapshot("npc_" + nm.replace(" ", "_").replace(".", ""))
			cam2.global_position = x.global_position - f2 * 3.2 + Vector3(0, 2.3, 0); cam2.look_at(x.global_position + Vector3(0, 1.1, 0))
			await _snapshot("npc_" + nm.replace(" ", "_").replace(".", "") + "_b"); break
	cam2.current = false; cam2.queue_free()
	if p.has_method("snap_camera"): p.call("snap_camera")
	var qz: QuizUI = Lessons.me.quiz                          # 10.5.1: a typed answer's feedback stays up until she moves on
	var ty: Dictionary = (Teach.drill(1, 0)["hard"] as Dictionary).duplicate()
	qz.run([ty, Teach.drill(1, 1)], func(_s): pass, "📖 LEARN TEST")
	if qz._gate: qz._t_open = 0; qz._gate_go()
	for i in 50: await tr.physics_frame
	qz.fill.text = "xyz"; qz._submit_fill(); await _snapshot("quiz_nudge")
	qz.fill.text = "xyz"; qz._submit_fill()
	await tr.create_timer(9.0).timeout
	await _snapshot("quiz_feedback_still_up_after_9s")
	_say("quiz after 9 s: open %s lock %s answered %d" % [QuizUI.open, qz.lock, qz.score.size()])
	qz.skip_all(); qz.queue = []; qz._go_on()

static func _say(t: String) -> void: print("PLAY " + t)
static func flat(a: Vector3, b: Vector3) -> float: return Vector2(a.x - b.x, a.z - b.z).length()

# ---------------------------------------------------------------- the ground she can stand on
static var _gcache := {}
static func ground(x: float, z: float, y0: float) -> float:
	var ck := Vector3i(roundi(x * 2.0), roundi(y0 * 2.0), roundi(z * 2.0))
	if _gcache.has(ck): return _gcache[ck]
	var g := _ground(x, z, y0); _gcache[ck] = g
	return g

static func _ground(x: float, z: float, y0: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, y0 + 1.3, z), Vector3(x, y0 - 2.6, z)); q.collision_mask = p.collision_mask; q.exclude = [p.get_rid()]
	var hit := space.intersect_ray(q)
	if hit.is_empty() or hit["normal"].y < .55: return NAN
	var gy: float = hit["position"].y
	if CityMap.surface(x, z) == CityMap.WATER and gy < .5: return NAN
	for r in p.water: if x > r[0] - .4 and x < r[1] + .4 and z > r[2] - .4 and z < r[3] + .4 and gy < float(r[4]) + 1.0: return NAN      # (player.gd _stay_on_land stops her there)
	return gy

static func open_at(x: float, gy: float, z: float) -> bool:
	var k := Vector3i(roundi(x * 4.0), roundi(gy * 4.0), roundi(z * 4.0))
	if _cache.has(k): return _cache[k]
	_box.transform = Transform3D(Basis(), Vector3(x, gy + .33 + .65, z))
	var ok := space.intersect_shape(_box, 1).is_empty(); _cache[k] = ok
	return ok

# A* on a 1 m grid from her feet to within `reach` of `to` (and level with it if `ty` is set)
static func plan(to: Vector3, reach := 1.4, ty := NAN, cap := 30000) -> PackedVector3Array:
	var a := p.global_position; var sx := roundi(a.x); var sz := roundi(a.z)
	var sy := ground(sx, sz, a.y); if is_nan(sy): sy = a.y
	var key := func(x: int, z: int, y: float) -> Vector3i: return Vector3i(x, z, roundi(y / 1.7))
	var k0: Vector3i = key.call(sx, sz, sy)
	var node := {k0: [Vector3(sx, sy, sz), 0.0, null]}; var heap := [[0.0, k0]]; var closed := {}
	var best = null; var n := 0
	while not heap.is_empty() and n < cap:
		var top: Array = _pop(heap); var k: Vector3i = top[1]
		if closed.has(k): continue
		closed[k] = true; n += 1
		var c: Vector3 = node[k][0]
		if Vector2(c.x - to.x, c.z - to.z).length() < reach and (is_nan(ty) or absf(c.y - ty) < 1.3): best = k; break
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
			var nx := roundi(c.x) + d.x; var nz := roundi(c.z) + d.y
			var gy := ground(nx, nz, c.y)
			if is_nan(gy) or not open_at(nx, gy, nz): continue
			if absf(gy - c.y) > .34:                          # stairs: fine if it climbs in small steps (half a cell at a time)
				var my := ground((c.x + nx) * .5, (c.z + nz) * .5, maxf(c.y, gy))
				if absf(gy - c.y) > .9 or is_nan(my) or absf(my - c.y) > .5 or absf(gy - my) > .5: continue
			if d.x != 0 and d.y != 0:
				var g1 := ground(nx, roundi(c.z), c.y); var g2 := ground(roundi(c.x), nz, c.y)
				if is_nan(g1) or is_nan(g2) or not open_at(nx, g1, roundi(c.z)) or not open_at(roundi(c.x), g2, nz): continue
			var nk: Vector3i = key.call(nx, nz, gy)
			if closed.has(nk) or _blocked.has(Vector2i(nx, nz)): continue
			if not _pass(c, Vector3(nx, gy, nz)): continue
			var g: float = node[k][1] + (1.414 if d.x != 0 and d.y != 0 else 1.0) + absf(gy - c.y)
			if node.has(nk) and node[nk][1] <= g: continue
			node[nk] = [Vector3(nx, gy, nz), g, k]
			var hh := Vector2(nx - to.x, nz - to.z).length() + (0.0 if is_nan(ty) else absf(gy - ty) * 2.0)
			_push(heap, [g + hh * 1.15, nk])
	var out := PackedVector3Array()
	if best == null: return out
	var k = best
	while k != null: out.insert(0, node[k][0]); k = node[k][2]
	return out

static func _push(h: Array, e: Array) -> void:
	h.append(e); var i := h.size() - 1
	while i > 0:
		var j := (i - 1) / 2
		if h[j][0] <= h[i][0]: break
		var t = h[i]; h[i] = h[j]; h[j] = t; i = j
static func _pop(h: Array) -> Array:
	var top: Array = h[0]; var last = h.pop_back()
	if h.is_empty(): return top
	h[0] = last; var i := 0
	while true:
		var l := i * 2 + 1; var r := l + 1; var s := i
		if l < h.size() and h[l][0] < h[s][0]: s = l
		if r < h.size() and h[r][0] < h[s][0]: s = r
		if s == i: break
		var t = h[i]; h[i] = h[s]; h[s] = t; i = s
	return top

static func _pass(a: Vector3, b: Vector3) -> bool:          # thin things between two cells: rails, fences, posts
	for h: float in [.45, 1.1]:
		for o: float in ([-.3, .3] if h < 1.0 else [0.0]):
			var side := Vector3(-(b.z - a.z), 0, b.x - a.x).normalized() * o
			var q := PhysicsRayQueryParameters3D.create(a + side + Vector3(0, h, 0), b + side + Vector3(0, h + (b.y - a.y), 0)); q.collision_mask = p.collision_mask; q.exclude = [p.get_rid()]
			if not space.intersect_ray(q).is_empty(): return false
	return true

static func path_len(P: PackedVector3Array) -> float:
	var l := 0.0
	for i in P.size() - 1: l += Vector2(P[i].x - P[i + 1].x, P[i].z - P[i + 1].z).length()
	return l

# ---------------------------------------------------------------- her keys
static func quiet() -> void:
	Lessons.me.quiz_pend = false; Lessons.me.pend = false        # (the bot plays quests, not lessons: no lesson starts every 5 kills)
	if QuizUI.open and Lessons.me.quiz and not Lessons.me.active and not Lessons.me.quiz.lesson_cb.is_valid():                     # 10.0: a vocab quiz that opened after a quest ends cleanly (closing only its overlay left it eating E)
		Lessons.me.quiz.queue = []; Lessons.me.quiz._next()
	if LevelUp.me: LevelUp.me.close_tip(); LevelUp.me._perk.visible = false
	for k in Overlay._open.keys(): if not k in ["say", "choice"]: Overlay.close(k)
	if hud.box.visible and not hud._choice: hud.skip_say()
	p.set("hp", p.get("max_hp"))

static func key(k: Key) -> void:
	for on in [true, false]:
		var ev := InputEventKey.new(); ev.keycode = k; ev.physical_keycode = k; ev.pressed = on; Input.parse_input_event(ev)
		for i in 3: await tr.physics_frame
	clock += 6.0 / 60.0

static func face(at: Vector3) -> void:
	var d := at - p.global_position
	if Vector2(d.x, d.z).length() < .05: return
	if p.get("on_bike"): p.set("heading", atan2(-d.x, -d.z))
	else: p.set("yaw", atan2(-d.x, -d.z))

static func step(go: bool, run := true) -> void:          # one physics frame with W (+ Shift) held or let go
	if go: Input.action_press("move_forward")
	else: Input.action_release("move_forward")
	if go and run and not p.get("on_bike"): Input.action_press("sprint")
	else: Input.action_release("sprint")
	var a := p.global_position
	await tr.physics_frame
	clock += tr.root.get_physics_process_delta_time() if false else 1.0 / Engine.physics_ticks_per_second
	dist += flat(a, p.global_position)
	quiet()

static func stop() -> void: Input.action_release("move_forward"); Input.action_release("sprint")

# the riverboat's decks: the front stairs one behind the other (eski_sehir.gd _ship), [foot, top] from deck k to k + 1
const DECKS := [1.4, 5.0, 8.4, 11.6]
const SHIP_STAIRS := [[Vector3(-211.2, 1.4, -93.0), Vector3(-211.2, 5.0, -85.0)], [Vector3(-211.2, 5.0, -84.6), Vector3(-211.2, 8.4, -77.0)], [Vector3(-211.2, 8.4, -77.0), Vector3(-211.2, 11.6, -69.8)]]
static func _deck(y: float) -> int:
	var k := 0
	for i in DECKS.size(): if absf(y - DECKS[i]) < absf(y - DECKS[k]): k = i
	return k

static func straight(to: Vector3, secs := 8.0) -> void:
	var t0 := clock
	while flat(p.global_position, to) > .7 and clock - t0 < secs: face(to); await step(true, false)
	stop()

# up or down the ship's stairs to the deck of `ty` first, then the planner on that deck
static func go_ship(to: Vector3, reach: float, ty: float) -> bool:
	var a := _deck(p.global_position.y); var b := _deck(ty)
	if p.global_position.y < 1.0: await go_to(Vector3(-205.6, 1.4, -62.8), 1.5, 1.4, 40.0); a = 0
	while a != b:
		var S: Array = SHIP_STAIRS[a if b > a else a - 1]
		var start: Vector3 = S[0] if b > a else S[1]; var end: Vector3 = S[1] if b > a else S[0]
		await go_to(start, 1.2, start.y, 40.0); await straight(start, 3.0); await straight(end, 8.0)
		a = _deck(p.global_position.y)
		if a == _deck(start.y): stuck.append("ship stairs %s" % _v(p.global_position)); break
	return await go_to(to, reach, ty, 60.0)

# 10.0: still up on the riverboat (the party's bulbs) and the next place is ashore: down the stairs to the main deck and off by the gangway first
static func off_ship() -> void:
	var a := p.global_position
	if a.x < -199.0 and a.y > 2.5 and a.z > -100.0 and a.z < -55.0: await go_ship(Vector3(-205.6, 1.4, -62.8), 1.5, 1.4)

# walk (or ride) to a spot by a planned path; re-plans when she stops; false if she never gets there
# 10.3: cap = how many cells the path search may open. A monster up on something she can't reach made every short
# go_to of the drop fight open 4 x 30000 cells (minutes of CPU, no frame, no output: the "hang"); a failed search is
# not repeated inside one go_to, and the fights use a small cap.
static func go_to(to: Vector3, reach := 1.6, ty := NAN, secs := 150.0, until := Callable(), cap := 30000) -> bool:
	var t0 := clock; var failed := false
	for attempt in 4:
		var P := PackedVector3Array() if failed else plan(to, maxf(reach - .4, 1.0), ty, cap)
		if P.is_empty():
			if not failed: _say("  no way from %s to %s" % [_v(p.global_position), _v(to)])
			failed = true; P = PackedVector3Array([to])
		var i := 0; var still := 0.0; var last := p.global_position
		while clock - t0 < secs:
			if until.is_valid() and until.call(): stop(); return true
			var at := p.global_position
			if flat(at, to) < reach and (is_nan(ty) or absf(at.y - ty) < 1.5): stop(); return true
			while i < P.size() - 1 and flat(at, P[i]) < (2.2 if p.get("on_bike") else 1.3): i += 1
			face(P[mini(i + (3 if p.get("on_bike") else 1), P.size() - 1)])
			if Overlay.any() and (hud._choice or Overlay._open.has("say")): stop(); return true
			await step(true)
			if flat(p.global_position, last) < .025: still += 1.0 / 60.0      # 10.3: flat (a jump's hop used to reset it, so she never re-planned)
			else: still = 0.0
			last = p.global_position
			if still > 1.5:
				stuck.append(_v(p.global_position)); Input.action_press("jump"); await step(true); Input.action_release("jump")
				if "--cfplaydbg" in OS.get_cmdline_user_args():
					var tch := []
					for c in p.get_slide_collision_count(): tch.append("%s %s %s" % [(p.get_slide_collision(c).get_collider() as Node).get_path(), _v(p.get_slide_collision(c).get_position()), _v(p.get_slide_collision(c).get_normal())])
					_say("  dbg at %s yaw %.2f aim %s path %d/%d %s touches %s" % [_v(p.global_position), p.get("yaw"), _v(P[mini(i + 1, P.size() - 1)]), i, P.size(), str(Array(P.slice(0, 6)).map(_v)), tch])
				if still > 3.0:
					# 10.3: the cell she keeps walking into is shut for this quest (a fence panel on a slope leaves a gap under
					# its low end that the planner's rays slip through, but her body doesn't)
					var aim: Vector3 = P[mini(i + 1, P.size() - 1)]; var at2 := p.global_position
					var dv := Vector2(aim.x - at2.x, aim.z - at2.z).normalized()
					for k in [1.0, 2.0]: _blocked[Vector2i(roundi(at2.x + dv.x * k), roundi(at2.z + dv.y * k))] = true
					_blocked[Vector2i(roundi(aim.x), roundi(aim.z))] = true
					_cache.clear(); _gcache.clear(); break
		stop()
		if clock - t0 >= secs: break
	return flat(p.global_position, to) < reach

static func _v(v: Vector3) -> String: return "(%.1f, %.1f, %.1f)" % [v.x, v.y, v.z]

static func _report(id: String, what: String, t: float, allowed: float, extra := "") -> void:
	_say("%-8s %-22s %5.1f s%s · %4.0f m%s%s" % [id, what, t, (" of %.0f s" % allowed) if allowed > 0.0 else "", dist, (" · stuck at " + ", ".join(stuck.slice(0, 4))) if stuck.size() else "", extra])

# ---------------------------------------------------------------- a side quest, start to end
static func _quest(id: String) -> void:
	var Q := Quests.me; var C := Q._chain(id)
	if C.is_empty(): _say("%s: no such quest" % id); bad += 1; return
	var G := Q._giver(C["giver"])
	SaveBridge.data["lvl"] = maxi(maxi(5, int(C["parts"][0]["rl"])), SaveBridge.get_i("lvl", 1)); SaveBridge.data["q"].erase(id); SaveBridge.data["lira"] = maxi(400, SaveBridge.get_i("lira"))
	Q.abandon()
	if p.get("on_bike"): p.call("_get_off")
	var gp := Vector3(G["x"], float(G.get("y", 0.0)), G["z"])
	var near: Vector2 = CityMap.free_spot(gp.x + 4.0, gp.z + 3.0)
	p.global_position = Vector3(near.x, ground(near.x, near.y, gp.y + 1.0) + .1 if not is_nan(ground(near.x, near.y, gp.y + 1.0)) else gp.y + .3, near.y); p.velocity = Vector3.ZERO
	for i in 20: await tr.physics_frame
	await go_to(gp, 2.2, NAN, 40.0)
	var tries := 0
	while Q.qa.is_empty() and tries < 12:      # 10.3: 6 was sometimes too few (a passer-by or a card took an E)
		tries += 1
		if tries % 4 == 0 and flat(p.global_position, gp) > 2.0: await go_to(gp, 1.8, NAN, 10.0)
		face(gp); await key(KEY_E)
		for i in 20:
			await tr.physics_frame
			if hud._choice: hud._pick_choice(0)
			elif Overlay.any(): quiet(); hud.skip_say()      # 10.3: a kill quiz left open from the quest before ate the E
			if not Q.qa.is_empty(): break
	if Q.qa.is_empty(): _say("%s: could not start it at the giver %s (she %s, overlay %s, prompt '%s')" % [id, _v(gp), _v(p.global_position), str(Overlay._open), Q.prompt(p)]); bad += 1; return
	var cur := -1; var t_step := 0.0; dist = 0.0; stuck.clear(); var guard := 0
	var q0 := clock
	while Q._done(id) == 0 and guard < 60 * 60 * 12:
		guard += 1
		if clock - q0 > 900.0: _say("%-8s gave up after 15 game minutes" % id); break      # 10.3: never hang the whole run
		if Q.qa.is_empty():
			if hud._choice: hud._pick_choice(0)
			elif Overlay.any(): hud.skip_say()
			await step(false); continue
		var st := Q.cur_step()
		var si: int = Q.qa.get("step", 0)
		if si != cur:
			if cur >= 0: _report(id, "step %d done" % cur, clock - t_step, 0.0)
			cur = si; t_step = clock; dist = 0.0; stuck.clear()
			_say("%-8s step %d: %s" % [id, si, st.get("t", "?")])
		if st.is_empty(): await step(false); continue
		if hud._choice:
			if st["t"] == "choice": _pick_right(st)
			else: hud._pick_choice(guard % 3)
			await step(false); continue
		if Overlay.any():
			if clock - _dbg_t > 10.0: _dbg_t = clock; _say("  %s: waiting on %s" % [st["t"], str(Overlay._open)])
			hud.skip_say(); await step(false); continue
		match str(st["t"]):
			"photo": await _photo(id, st)
			"tram": await _tram(id, st)
			"escort": await _escort(id, st)
			"chase": await _chase_runner(id, st)
			"deliver": await _deliver(id, st)
			"drop": await _drop(id, st)
			"pick": await _pick(id, st)
			"dance": await go_ship(Vector3(st["x"], st["y"], st["z"]), float(st["r"]) - 1.0, float(st["y"])); await step(false)
			_:
				var tg = Q.target()
				if clock - _dbg_t > 10.0: _dbg_t = clock; _say("  %s %.0f s: target %s · she %s" % [st["t"], clock - t_step, _v(tg) if tg is Vector3 else str(tg), _v(p.global_position)])
				if tg is Vector3:
					var ty := NAN
					if (st.has("y3") or float((tg as Vector3).y) > 1.0) and st["t"] == "collect": ty = (tg as Vector3).y
					var ship: bool = (tg as Vector3).x < -201.5 and (tg as Vector3).y > 1.0
					# 10.3: a pickup is taken by walking onto it (shops.gd, ~1.7 m), so stand on it; E only does talk/choice steps
					var close := 1.2 if st["t"] == "collect" else 2.0
					if flat(p.global_position, tg) > close or (not is_nan(ty) and absf(p.global_position.y - ty) > 1.4):
						if ship: await go_ship(tg, 1.6, (tg as Vector3).y - .7)
						else:
							await off_ship()
							await go_to(tg, 1.2 if st["t"] == "collect" else 2.2, ty, 90.0)
					else:
						await key(KEY_E)
						for i in 30: await step(false)
				else: await step(false)
		await step(false)
	_report(id, "step %d done" % cur, clock - t_step, 0.0)
	_say("  end guard %d done %d qa %s" % [guard, Q._done(id), Q.qa])
	var ok := Q._done(id) == 1
	if not ok: bad += 1
	_say("%-8s %s" % [id, "DONE" if ok else "NOT DONE at %s" % str(Q.qa)])

# 10.0 drops: fight what's there, pick up what falls (the nearest drop first, else the nearest of its monsters)
static func _drop(id: String, st: Dictionary) -> void:
	var Q := Quests.me; var t0 := clock; var i0: int = Q.qa.get("step", 0); var d0 := dist
	var seen := {}
	while Q.qa.get("step", 0) == i0 and Q._done(id) == 0 and clock - t0 < 300.0:
		if Overlay.any():
			if clock - _dbg_t > 10.0: _dbg_t = clock; _say("  drop: waiting on %s choice %s" % [str(Overlay._open), hud._choice != null])
			if hud._choice: hud._pick_choice(0)
			else: hud.skip_say()
			await step(false); continue
		var foe: Node3D = null; var fd := 99.0
		for e in Q.r.get("mobs", []):
			if is_instance_valid(e) and e.is_alive():
				seen[e.get_instance_id()] = true
				var d := flat(p.global_position, e.global_position)
				if d < fd: fd = d; foe = e
		var item = null; var idd := 99.0
		for it in Shops.me.items:
			if it["kind"] == st["item"] and is_instance_valid(it["node"]):
				var d := flat(p.global_position, it["node"].global_position)
				if d < idd: idd = d; item = it["node"].global_position
		if clock - _dbg_t > (2.0 if "--dropdbg" in OS.get_cmdline_user_args() else 20.0):
			_dbg_t = clock; _say("  drop %.0f s: cnt %d pity %d · mobs %d · nearest foe %.1f m %s · item %.1f m · she %s" % [clock - t0, int(Q.qa.get("cnt", 0)), int(Q.qa.get("pity", 0)), (Q.r.get("mobs", []) as Array).size(), fd, _v(foe.global_position) if foe else "", idd, _v(p.global_position)])
		# 10.3: go_to returns at once when she already stands there; a glass she could not take (it hung on a monster's
		# head, out of reach) then spun this loop forever without a frame. Always let a frame pass.
		if item != null and (foe == null or idd < fd + 4.0): await go_to(item, 1.2, NAN, 8.0, Callable(), 3000); await step(false); continue
		if foe == null: await step(false); continue
		if fd < 2.2: face(foe.global_position); Input.action_press("attack"); await step(false); Input.action_release("attack"); await step(false); await step(false)
		elif _clear(foe.global_position): face(foe.global_position); await step(true)
		else:
			var c0 := clock
			await go_to(foe.global_position, 2.0, NAN, 2.0, Callable(), 3000)
			if clock == c0 and clock - _dbg_t > 5.0: _dbg_t = clock; _say("  drop: go_to came back without a frame (foe %.1f m at %s, she %s, overlay %s, choice %s)" % [fd, _v(foe.global_position), _v(p.global_position), str(Overlay._open), hud._choice != null])
			await step(false)      # 10.3: the frozen runs spun here (go_to can return without a frame)
	stop()
	var kills := 0
	# 10.3: keyed by instance id. With the monsters themselves as keys, walking the dictionary after they were freed hung
	# the engine (100% CPU inside this loop, seen with SIGSEGV's GDScript backtrace): the "hang at a drop step"
	for k in seen:
		var o = instance_from_id(k)
		if o == null or not o.is_alive(): kills += 1
	_say("%-8s DROP %s in %.1f s · about %d monsters beaten for %d · %.0f m" % [id, "all got" if Q.qa.get("step", 0) != i0 or Q._done(id) == 1 else "NOT got", clock - t0, kills, int(st["n"]), dist - d0])

# 10.0 puzzles: the bot knows the answer (order); it walks to each spot and presses E
static func _pick(id: String, st: Dictionary) -> void:
	var Q := Quests.me; var t0 := clock; var i0: int = Q.qa.get("step", 0); var presses := 0
	while Q.qa.get("step", 0) == i0 and Q._done(id) == 0 and clock - t0 < 200.0:
		if Overlay.any(): hud.skip_say(); await step(false); continue
		if not Q.r.has("spots"): await step(false); continue
		var k: int = int(st["order"][int(Q.r.get("i", 0))])
		var g: Node3D = Q.r["spots"][k]
		if flat(p.global_position, g.global_position) > 1.6: await go_to(g.global_position, 1.6, NAN, 40.0)
		face(g.global_position); for i in 4: await step(false)
		var i1: int = Q.r.get("i", 0)
		presses += 1; await key(KEY_E)
		for i in 10: await step(false)
		if Q.qa.get("step", 0) == i0 and int(Q.r.get("i", 0)) == i1: _say("  E at spot %d did nothing (%.1f m away, prompt '%s', overlay %s, dy %.1f, quiz %s '%s', choice %s, hoca %s)" % [k, flat(p.global_position, g.global_position), Q.prompt(p), str(Overlay._open), g.global_position.y - p.global_position.y, QuizUI.open, Lessons.me.quiz.tag.text if Lessons.me else "", hud._choice != null, HocaGoblin.me.state if HocaGoblin.me else "-"])
	_say("%-8s PUZZLE %s in %.1f s · %d presses of E (%d needed) · %.0f m" % [id, "solved" if Q.qa.get("step", 0) != i0 or Q._done(id) == 1 else "NOT solved", clock - t0, presses, (st["order"] as Array).size(), dist])

# 10.0 a replay: ask the replay NPC (Mert since 10.5.1), take the first mission on her list, play it to the end (goto, kill, collect, return),
# then check the story is back on the same mission, no story field moved, and the unit quiz came up
static func _replay(want := "") -> void:
	var M := Missions.me; var Q := Quests.me
	if not M.began:                                          # her story runs, like in a real game: its mission waits during the replay
		M.begin()
		for i in 900:
			if Cutscene.busy() and Cutscene.me: Cutscene.me.end(true)
			if Overlay.any(): hud.skip_say()
			await tr.physics_frame
			if M.step >= 0 and not Cutscene.busy() and not Overlay.any(): break
	var G := Q._giver("tekrar")
	var before := {"next": SaveBridge.data.get("next"), "mid": SaveBridge.data.get("mid"), "unit": SaveBridge.data.get("unit")}
	var story_id := str(M.m.get("id", "")) if not M.m.is_empty() else ""
	var gp := Vector3(G["x"], 0, G["z"]); var near: Vector2 = CityMap.free_spot(gp.x + 4.0, gp.z + 3.0)
	p.global_position = Vector3(near.x, ground(near.x, near.y, 1.0) + .1, near.y); p.velocity = Vector3.ZERO
	for i in 20: await tr.physics_frame
	await go_to(gp, 2.2, NAN, 40.0)
	var tries := 0
	if want != "":                                           # 10.4: a chosen mission (m_<id>), started like Yıldız's menu does
		for i in M.M.size(): if str(M.M[i]["id"]) == want: M.start_replay(i)
		if M.rp.is_empty(): _say("replay %s: would not start (block: '%s')" % [want, M.replay_block()]); bad += 1; return
	while M.rp.is_empty() and tries < 6:
		tries += 1; await key(KEY_E)
		for i in 30:
			await tr.physics_frame
			if hud._choice: hud._pick_choice(0)
			elif Overlay.any(): hud.skip_say()
			if not M.rp.is_empty(): break
	if M.rp.is_empty(): _say("replay: Mert never started one (block: '%s', list %s)" % [M.replay_block(), str(M.replayable())]); bad += 1; return
	var rid := str(M.m["id"]); var t0 := clock; dist = 0.0; var cur := -1; var tstep := clock
	_say("replay  %s started (story was %s)" % [rid, story_id])
	while not M.rp.is_empty() and clock - t0 < 1200.0:      # (10.7: the arena is 2 fights + a boss)
		if hud._choice and M._st().get("t") == "choice": _pick_right(M._st()); await step(false); continue
		if Overlay.any(): quiet(); hud.skip_say(); await step(false); continue
		var st := M._st()
		if M.step != cur:
			if cur >= 0: _say("replay  step %d done %.1f s" % [cur, clock - tstep])
			cur = M.step; tstep = clock; _say("replay  step %d: %s%s" % [cur, st.get("t", "?"), (" ×%d" % int(st["n"])) if st.has("n") else ""])
		match str(st.get("t", "")):
			"kill", "boss":                                 # 10.7: bosses too (cruze, karen, arena): the boss, or whatever it called in when closer
				var foe: Node3D = null; var fd := 999.0
				for e in M.mobs + ([M.boss] if st["t"] == "boss" and is_instance_valid(M.boss) else []):
					if is_instance_valid(e) and e.is_alive():
						var d := flat(p.global_position, e.global_position)
						if d < fd: fd = d; foe = e
				if clock - _dbg_t > 20.0: _dbg_t = clock; _say("  fight: %d left, %d up, nearest %s %.1f m (dy %.1f), she at %s" % [M.kills_left, M.mobs.filter(func(e): return is_instance_valid(e) and e.is_alive()).size(), foe.name if foe else "-", fd, (foe.global_position.y - p.global_position.y) if foe else 0.0, _v(p.global_position)])
				if foe == null: await step(false); continue
				if M.kills_left != _kl: _kl = M.kills_left; _kl_t = clock
				elif clock - _kl_t > 12.0 and st["t"] == "kill":      # (11.0.1: 12 s, was 20: a faster arena replay) 10.7: an archer behind the arena rail she can't path to: the bot helps (the step's flow is what's tested)
					_say("  assist: no kill for 12 s, %s at %.1f m goes down" % [foe.name, fd]); foe.hit(9999); _kl_t = clock; await step(false); continue
				if fd < 2.2: face(foe.global_position); Input.action_press("attack"); await step(false); Input.action_release("attack"); await step(false); await step(false)
				elif _clear(foe.global_position) and fd < 12.0: face(foe.global_position); await step(true)
				else: await go_to(foe.global_position, 2.0, NAN, 3.0, Callable(), 3000)
			"pick":                                         # 10.4: the puzzle steps; the bot knows the order
				if not M.pz.has("spots"): await step(false); continue
				var k: int = int(st["order"][int(M.pz.get("i", 0))])
				var g: Node3D = M.pz["spots"][k]
				if flat(p.global_position, g.global_position) > 1.6: await go_to(g.global_position, 1.6, NAN, 40.0)
				face(g.global_position); for i in 4: await step(false)
				var i1: int = M.pz.get("i", 0); var s1 := M.step
				await key(KEY_E)
				for i in 10: await step(false)
				if M.step == s1 and int(M.pz.get("i", 0)) == i1: _say("  E at mission spot %d did nothing (%.1f m, prompt '%s', dy %.1f)" % [k, flat(p.global_position, g.global_position), M.prompt(p), g.global_position.y - p.global_position.y])
			"photo":                                        # 10.7: get a ghost on screen from ~10 m, look at it, press the shutter (T)
				var tg = M._target()
				if not (tg is Vector3): await step(false); continue
				if flat(p.global_position, tg) > 12.0: await go_to(tg, 10.0, NAN, 20.0); continue
				face(tg); p.set("pitch", .05)
				if p.has_method("snap_camera"): p.call("snap_camera")
				for i in 6: await step(false)
				M._shutter(); M._snap()
				for i in 20: await step(false)
			"collect":
				var best = null; var bd := 999.0
				for pk in M.pickups:
					if is_instance_valid(pk["node"]) and pk["item"] == st["item"]:
						var d := flat(p.global_position, pk["node"].global_position)
						if d < bd: bd = d; best = pk["node"].global_position
				if best == null: await step(false); continue
				await go_to(best, 1.2, NAN, 30.0)
			_:
				var tg = M._target()
				if tg is Vector3:
					var ok := await go_to(tg, 3.0, NAN, 60.0)
					if not ok and st.get("t") == "goto" and flat(p.global_position, tg) > 30.0:      # 10.7: the planner can't cross to the far west (arena): hop there, she rides it in the game
						var fs: Vector2 = CityMap.free_spot(tg.x + 2.0, tg.z + 2.0)
						_say("  hop: no way to %s, put her at %s" % [_v(tg), str(fs)])
						p.global_position = Vector3(fs.x, ground(fs.x, fs.y, 1.0) + .1, fs.y); p.velocity = Vector3.ZERO
				else: await step(false)
		await step(false)                                   # 10.3: go_to can return without a frame (already there)
	stop()
	for i in 600:                                           # the unit quiz comes 2.5 s after it ends (after a phone line)
		if QuizUI.open: break
		if Overlay._open.has("say"): hud.skip_say()
		await tr.physics_frame
	var quiz := QuizUI.open; var qn := Lessons.me.quiz.total if quiz else 0
	if quiz: Lessons.me.quiz.queue = []; Lessons.me.quiz._next()
	var after := {"next": SaveBridge.data.get("next"), "mid": SaveBridge.data.get("mid"), "unit": SaveBridge.data.get("unit")}
	var back := str(M.m.get("id", "")) if not M.m.is_empty() else ""
	var ok := M.rp.is_empty() and before == after and back == story_id and quiz and int((SaveBridge.data.get("rp", {}) as Dictionary).get(rid, 0)) >= 1
	if not ok: bad += 1
	_say("replay  %s %s in %.1f s · %.0f m · story %s -> %s · save %s -> %s · unit quiz %s (%d questions) · rp %s" % [rid, "DONE" if ok else "NOT DONE", clock - t0, dist, story_id, back, before, after, quiz, qn, str(SaveBridge.data.get("rp"))])

static func _pick_right(st: Dictionary) -> void:
	var want := ""
	for o in st["opts"]: if o.get("ok", false): want = str(o["t"])
	var i := 0
	for b in hud._choice.find_children("*", "Button", true, false):
		if str(b.text).contains(want): hud._pick_choice(i); return
		i += 1
	hud._pick_choice(0)

# Neşe's run (and any deliver): from the pick-up to the door, against the clock; the direct way at a jog for comparison
static func _deliver(id: String, st: Dictionary) -> void:
	var Q := Quests.me
	if Q.r.get("ph") == "pick": await go_to(Vector3(st["from"][0], 0, st["from"][1]), 2.8, NAN, 60.0); await step(false); return      # (Shops.flat2 is squared: 12 = 3.5 m)
	var to: Array = (Q.r["stops"] as Array)[mini(int(Q.r["i"]), Q.r["stops"].size() - 1)]
	var P := plan(Vector3(to[0], 0, to[1]), 3.2)
	var l := path_len(P); var t0 := clock; var d0 := dist
	var i0: int = Q.qa.get("step", 0)
	await go_to(Vector3(to[0], 0, to[1]), 3.3, NAN, float(st.get("time", 60)) + 30.0, func(): return Q.qa.get("step", 0) != i0 or Q._done(id) == 1)
	var took: float = Q.r.get("t", clock - t0) if Q.qa.get("step", 0) == i0 else clock - t0
	_say("%-8s DELIVER %.1f s of %d s allowed · her way %.0f m · shortest way %.0f m = %.1f s at a jog (%.1f s with Shift) · allowed / jog = %.2f" % [id, took, int(st.get("time", 60)), dist - d0, l, l / JOG, l / (JOG * 1.62), float(st.get("time", 60)) / maxf(1.0, l / JOG)])
	for i in 30: await step(false)

# the chase step (the ghost miner's goblin): run at him, F when he's close
static func _chase_runner(id: String, st: Dictionary) -> void:
	var Q := Quests.me; var t0 := clock; var d0 := dist; var i0: int = Q.qa.get("step", 0); var close := 99.0
	while Q.qa.get("step", 0) == i0 and Q._done(id) == 0 and clock - t0 < 120.0:
		var g: Node3D = Q.r.get("runner")
		if not is_instance_valid(g): await step(false); continue
		var d := flat(p.global_position, g.global_position); close = minf(close, d)
		if d < 2.6: face(g.global_position); Input.action_press("attack"); await step(true); Input.action_release("attack"); continue
		if _clear(g.global_position): face(g.global_position); await step(true)
		else: await go_to(g.global_position, 3.0, NAN, 1.0); await step(false)
	stop()
	_say("%-8s CHASE %s after %.1f s · %.0f m · closest %.1f m%s" % [id, "caught" if Q.qa.get("step", 0) != i0 or Q._done(id) == 1 else "NOT caught", clock - t0, dist - d0, close, (" · stuck at " + ", ".join(stuck.slice(0, 4))) if stuck.size() else ""])

static func _clear(to: Vector3) -> bool:
	var a := p.global_position + Vector3(0, .9, 0); var b := Vector3(to.x, a.y, to.z)
	var q := PhysicsRayQueryParameters3D.create(a, b); q.collision_mask = p.collision_mask; q.exclude = [p.get_rid()]
	return space.intersect_ray(q).is_empty()

# Gül's squirrels: walk till one is on screen and not too far, turn to it, T
static func _photo(id: String, st: Dictionary) -> void:
	var Q := Quests.me; var t0 := clock; var presses := 0; var i0: int = Q.qa.get("step", 0)
	while Q.qa.get("step", 0) == i0 and clock - t0 < 240.0:
		var tg = Q.target()
		if not (tg is Vector3): await step(false); continue
		var want := 14.0
		for tries in 3:
			if flat(p.global_position, tg) > want: await go_to(tg, want, NAN, 40.0)
			face(tg); for i in 12: await step(false)
			var n0: int = Q.r.get("n", 0)
			presses += 1; await key(KEY_T)
			if int(Q.r.get("n", 0)) > n0 or Q.qa.get("step", 0) != i0: break
			want -= 4.0
	_say("%-8s PHOTO %d of %d squirrels in %.1f s · %d presses of T · %.0f m" % [id, int(Q.r.get("n", 0)) if Q.qa.get("step", 0) == i0 else int(st["n"]), int(st["n"]), clock - t0, presses, dist])

# a tram leg: to the platform where it stands, E at the door, E again at the right stop
static func _tram(id: String, st: Dictionary) -> void:
	var Q := Quests.me; var C := Carsi.me; var t0 := clock; var i0: int = Q.qa.get("step", 0); var rides := 0; var waits := 0.0
	var want := -1
	for k in Carsi.STOPS.size(): if Carsi.STOPS[k][0] == st["stop"]: want = k
	while Q.qa.get("step", 0) == i0 and clock - t0 < 240.0:
		if C.riding:
			if C.at_stop == want and C._open_here(): await key(KEY_E)
			else: await step(false)
			continue
		if C._open_here():
			var door := Vector3(C.tram.position.x, 0, -202.4)
			if flat(p.global_position, door) > 1.4: await go_to(door, 1.4, NAN, 25.0, func(): return not C._open_here())
			if C._open_here() and C._by_door(): await key(KEY_E); rides += 1
		else:
			waits += 1.0 / 60.0; await step(false)
	_say("%-8s TRAM to %s in %.1f s · got on %d times · waited %.0f s · %.0f m" % [id, st["stop"], clock - t0, rides, waits, dist])

# Leo: stay by him, hit what comes for him
static func _escort(id: String, st: Dictionary) -> void:
	var Q := Quests.me; var t0 := clock; var i0: int = Q.qa.get("step", 0); var hits := 0
	while Q.qa.get("step", 0) == i0 and clock - t0 < 200.0:
		var g: Node3D = Q.r.get("who")
		if not is_instance_valid(g): await step(false); continue
		if Overlay.any():                     # 10.3: the escort only moves with nothing open (quests.gd _process); a card left open froze Leo
			if clock - _dbg_t > 10.0: _dbg_t = clock; _say("  escort: waiting on %s choice %s quiz %s" % [str(Overlay._open), hud._choice != null, QuizUI.open])
			quiet()
			if hud._choice: hud._pick_choice(0)
			else: hud.skip_say()
			await step(false); continue
		var foe: Node3D = null
		for e in tr.get_nodes_in_group("enemies"): if e.is_alive() and flat(e.global_position, g.global_position) < 14.0: foe = e
		if foe:
			if flat(p.global_position, foe.global_position) < 2.2: face(foe.global_position); Input.action_press("attack"); await step(false); Input.action_release("attack"); hits += 1
			else: face(foe.global_position); await step(true)
		elif flat(p.global_position, g.global_position) > 3.5: face(g.global_position); await step(true, false)
		else: await step(false)
	_say("%-8s ESCORT Leo safe in %.1f s · %d swings · Leo hp %.0f of %.0f · %.0f m" % [id, clock - t0, hits, float(Q.r.get("hp", 0)), float(Q.r.get("max", 0)), dist])

# ---------------------------------------------------------------- the thief goblin (encounters.gd), on foot or on the bike
static func _goblin(bike: bool) -> void:
	var E := Encounters.me
	E.process_mode = Node.PROCESS_MODE_INHERIT; E.auto = false
	for id in E.EV: E._cd[id] = 1e12
	if p.get("on_bike"): p.call("_get_off")
	var spots := [Vector3(-20, 0, -40), Vector3(60, 0, 100), Vector3(-100, 0, -120), Vector3(-40, 0, -24), Vector3(0, 0, 120), Vector3(-120, 0, -100)]
	var lab := "gob_bike" if bike else "gob_foot"; var times := []; var got := 0
	for s: Vector3 in spots:
		dist = 0.0; stuck.clear()
		var at := CityMap.free_spot(s.x, s.z); p.global_position = Vector3(at.x, ground(at.x, at.y, 1.0) + .1, at.y); p.velocity = Vector3.ZERO; p.set("stamina", p.get("max_stamina"))
		for i in 30: await tr.physics_frame
		SaveBridge.data["lira"] = 500; SaveBridge.data["goblin_owed"] = 0; E.gob_n = 1; Overlay.reset()
		if not E.ev.is_empty(): E._end()
		if not E.start("goblin"): _say("%s goblin would not start at %s" % [lab, _v(p.global_position)]); continue
		var w := 0.0
		while not E.ev.is_empty() and int(E.ev.get("ph", 0)) == 0 and w < 30.0:
			if Overlay.any(): Overlay.reset()
			await step(false); w += 1.0 / 60.0
		if E.ev.is_empty() and w < 1.0: _say("  (the goblin was gone at once: overlay %s)" % str(Overlay._open))
		if E.ev.is_empty() or int(E.ev.get("ph", 0)) != 1: _say("%s he never stole" % lab); continue
		var g: LootGoblin = E.ev["g"][0]
		for i in 72: await step(false)                          # 1.2 s: she reads "Hırsız goblin!" and turns round
		if bike:                                                # her bike stands right there: E, and after him
			var bk: Node3D = p.get("bike"); bk.global_position = p.global_position + p.call("facing") * -1.0 * 0.0 + Vector3(1.2, 0, 0); bk.rotation = Vector3(0, p.get("yaw") + PI, 0)
			await key(KEY_E)
		var t0 := clock; var close := 99.0; var d0 := dist
		while not E.ev.is_empty() and is_instance_valid(g) and not g.out and clock - t0 < 45.0:
			if Overlay.any(): Overlay.reset()
			var d := flat(p.global_position, g.global_position); close = minf(close, d)
			if d < 1.9 and not bike: face(g.global_position); Input.action_press("attack"); await step(true); Input.action_release("attack"); continue
			if _clear(g.global_position) or d < 6.0: face(g.global_position); await step(true)
			else: await go_to(g.global_position, 4.0, NAN, .5); await step(false)
		stop()
		for i in 20: await tr.physics_frame
		var caught: bool = int(SaveBridge.data.get("goblin_owed", 0)) == 0
		if caught: got += 1; times.append(clock - t0)
		_say("%-8s %s %s after %.1f s · %.0f m · closest %.1f m · bike %s%s" % [lab, _v(s), "CAUGHT" if caught else "got away", clock - t0, dist - d0, close, p.get("on_bike"), (" · stuck at " + ", ".join(stuck.slice(0, 3))) if stuck.size() else ""])
		if p.get("on_bike"): p.call("_get_off")
		if not E.ev.is_empty(): E._end()
	_say("%-8s caught %d of %d, %s s" % [lab, got, spots.size(), ", ".join(times.map(func(x): return "%.1f" % x))])
	E.process_mode = Node.PROCESS_MODE_DISABLED
