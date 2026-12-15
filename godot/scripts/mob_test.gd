# 11.0.1 dev: --mobtest (with --savedir=): two short headless checks, prints MOBTEST lines + bad=N, quits.
#   okto  Dr. Oktagonaopus chases her across a building for 20 s at 3x speed (3 buildings): how often he is inside a
#         building / prop (Enemy.okto_inside), and that he keeps moving (never stuck). --mobtest=old: the 11.0 body
#         (no walls) for the before number.
#   sniff 4 monsters 7.5 m round her, Sniff: the pull brings them in, the huff sends them back out.
#   lure  the Mishka lure encounter: refused in a mission, 2-3 hops while she walks after it, then puf, no lira taken.
extends Node

static func run(E: Encounters, old := false) -> void:
	await LootGoblin._ready_city(E)
	var T: Node3D = E.torii; var bad := 0
	Engine.time_scale = 3.0
	# ---- okto
	var home := T.global_position
	var found := 0; var tries := 0
	var rng := RandomNumberGenerator.new(); rng.seed = 1101
	while found < 3 and tries < 400:
		tries += 1
		var b := Vector2(home.x + rng.randf_range(-90, 90), home.z + rng.randf_range(-90, 90))
		if CityMap.surface(b.x, b.y) != CityMap.BUILDING: continue
		var L := _edge(b, -1.0); var R := _edge(b, 1.0)
		if L == Vector2.INF or R == Vector2.INF or R.x - L.x > 40.0: continue
		found += 1
		var at := Vector3(L.x - 2.0, Shops.ground_y(L.x - 2.0, L.y), L.y)
		var her := Vector3(R.x + 2.0, Shops.ground_y(R.x + 2.0, R.y), R.y)
		T.global_position = her + Vector3(0, .1, 0); await E.get_tree().physics_frame
		var e := Enemy.spawn(E.world, "okto", at, T as CharacterBody3D)
		e.dmg = 0; e.attacks = []
		if old: e.collision_mask = 0; e.set_meta("old", true)
		var inside := 0; var n := 0; var still := 0; var last := e.global_position; var t0 := Time.get_ticks_msec()
		var close := 99.0
		while Time.get_ticks_msec() - t0 < 35000.0 / Engine.time_scale and is_instance_valid(e):
			T.global_position = her + Vector3(0, .1, 0)
			if Overlay.any(): Overlay.reset()
			await E.get_tree().create_timer(.25).timeout
			if not is_instance_valid(e): break
			n += 1
			if Enemy.okto_inside(e.global_position):
				inside += 1
				if OS.get_cmdline_user_args().has("--mobdbg"): print("OKTO inside at ", e.global_position.snapped(Vector3.ONE * .1), " surf ", CityMap.surface(e.global_position.x, e.global_position.z), " free ", Shops.body_free(e.global_position.x, e.global_position.y, e.global_position.z))
			if e.global_position.distance_to(last) < .05: still += 1
			last = e.global_position; close = minf(close, Vector2(e.global_position.x - her.x, e.global_position.z - her.z).length())
		var ok := n > 0 and inside == 0 and still < n / 2 and close < 14.0
		if old: ok = true
		print("MOBTEST okto building %d (x %.0f..%.0f z %.0f): inside %d/%d samples, still %d, came within %.1f m %s" % [found, L.x, R.x, L.y, inside, n, still, close, "OK" if ok else "BAD"])
		bad += int(not ok)
		if is_instance_valid(e): e.queue_free()
		await E.get_tree().process_frame
	if found < 3: print("MOBTEST okto only found %d buildings BAD" % found); bad += 1
	# ---- sniff
	T.global_position = home; await E.get_tree().physics_frame
	var c := T.global_position; var mobs := []
	for i in 4:
		var a := TAU * i / 4.0 + .4
		var p := Shops.reach_spot(c + Vector3(sin(a), 0, cos(a)) * 7.5)
		var m := Enemy.spawn(E.world, "zombie", p, T as CharacterBody3D)
		m.sp = 0.0; m.dmg = 0; m.max_hp = 9999.0; m.hp = 9999.0; mobs.append(m)
	await E.get_tree().create_timer(.3).timeout
	if Overlay.any(): Overlay.reset()
	var d0 := _avg(mobs, c)
	Skills.me._s_cocktail()
	if Overlay.any(): Overlay.reset()
	var dmin := d0; var t1 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t1 < 650.0 / Engine.time_scale:
		await E.get_tree().physics_frame; dmin = minf(dmin, _avg(mobs, c))
	var dmax := dmin; var t2 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t2 < 1200.0 / Engine.time_scale:
		await E.get_tree().physics_frame; dmax = maxf(dmax, _avg(mobs, c))
	var sok := dmin < d0 - 2.0 and dmax > dmin + 2.0
	print("MOBTEST sniff start %.1f m -> pulled to %.1f m -> pushed out to %.1f m %s" % [d0, dmin, dmax, "OK" if sok else "BAD"])
	bad += int(not sok)
	for m in mobs: if is_instance_valid(m): m.queue_free()
	# ---- the Mishka lure (encounters.gd mishkalure): refuses in a mission, leads her 2-3 hops, poofs, takes nothing
	Engine.time_scale = 1.0
	T.global_position = Vector3(-60, 1, -20); for k in 10: await E.get_tree().physics_frame
	var ms: int = Missions.me.step if Missions.me else -1
	if Missions.me: Missions.me.step = 0
	var refused := not E.start("mishkalure")
	if not E.ev.is_empty(): E._end()
	if Missions.me: Missions.me.step = -1
	var qa = Quests.me.qa.duplicate() if Quests.me else {}
	if Quests.me: Quests.me.qa.clear()
	var lira := Shops.lira(); var started := false
	for tr in 6:
		E._cd.erase("mishkalure"); started = E.start("mishkalure")
		if started: break
		T.global_position += Vector3(7, 0, 3); for k in 5: await E.get_tree().physics_frame
	var hops := 0; var t3 := Time.get_ticks_msec(); var max_hop := 0.0
	while started and not E.ev.is_empty() and Time.get_ticks_msec() - t3 < 60000:
		if Overlay.any(): Overlay.reset()
		var g: Node3D = E.ev.get("g")
		if int(E.ev.get("ph", 0)) == 0 and is_instance_valid(g):             # she walks up to it
			var f: Vector3 = g.global_position - T.global_position; f.y = 0
			if f.length() > 4.0: T.global_position += f.normalized() * minf(f.length() - 3.5, 6.0 * .1)
		hops = maxi(hops, int(E.ev.get("hop", 0)))
		if OS.get_cmdline_user_args().has("--mobdbg") and is_instance_valid(g) and randf() < .05: print("LURE ph=", E.ev.get("ph"), " hop=", E.ev.get("hop"), "/", E.ev.get("hops"), " d=", snappedf(Vector2(g.global_position.x - T.global_position.x, g.global_position.z - T.global_position.z).length(), .1), " g=", g.global_position.snapped(Vector3.ONE * .1), " to=", E.ev.get("to"))
		await E.get_tree().create_timer(.1).timeout
	var secs := (Time.get_ticks_msec() - t3) / 1000.0
	var lok := refused and started and hops >= 2 and E.ev.is_empty() and Shops.lira() == lira and secs < 60.0
	print("MOBTEST mishka lure: refused in a mission %s, started %s, %d hops, gone after %.0f s, lira %d -> %d %s" % [refused, started, hops, secs, lira, Shops.lira(), "OK" if lok else "BAD"])
	bad += int(not lok)
	if Missions.me: Missions.me.step = ms
	if Quests.me: Quests.me.qa = qa
	print("MOBTEST bad=%d" % bad)
	E.get_tree().quit()

static func _avg(mobs: Array, c: Vector3) -> float:
	var s := 0.0; var k := 0
	for m in mobs:
		if is_instance_valid(m): s += Vector2(m.global_position.x - c.x, m.global_position.z - c.z).length(); k += 1
	return s / maxf(1.0, k)

# walking out of a building along x: the first street point (walkable, free) past its wall
static func _edge(b: Vector2, dir: float) -> Vector2:
	for i in 60:
		var q := b + Vector2(dir * i * .5, 0)
		if CityMap.surface(q.x, q.y) == CityMap.BUILDING: continue
		var g := Shops.ground_y(q.x + dir, q.y)
		if CityMap.is_walkable(q.x + dir, q.y) and Shops.body_free(q.x + dir, g, q.y) and absf(g) < 3.0: return q + Vector2(dir, 0)
		return Vector2.INF
	return Vector2.INF
