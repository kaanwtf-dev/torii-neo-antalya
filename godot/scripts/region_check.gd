# Dev: godot --headless --fixed-fps 10 --path godot -- --regioncheck --savedir=DIR [--rcsec=200] [--rclv=2,6,15] [--rcnight=0,1]
# The monsters of every region (assets/mobs/regions.json): she stands in it, then rides through it, by day and by night,
# at levels 2, 6 and 15 (rcsec s each: 200 x 6 = 20 min a region), hits one of her attackers every 5 s, and the real
# Spawner / Enemy / surge code runs (10 steps a second, as fast as the Mac can). Prints one REGION line each, the
# attackers by day / night, the surges per 10 min, and "REGIONCHECK done bad=N". bad = more attackers than the budget,
# more alive than the cap, a home share outside 55-85% (6000 rolls each), a monster without a home, a spawn too close / in view.
extends RefCounted

const ANGRY := ["notice", "block", "chase", "windup", "strike", "recover", "flinch", "stagger", "stun", "cwind", "crun", "daze"]

static func arg(n: String, d: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--%s=" % n): return a.substr(n.length() + 3)
	return d

static func run(main: Node, p: CharacterBody3D, hud: Hud) -> void:
	var tree := main.get_tree()
	for i in 60: await tree.physics_frame
	Engine.physics_ticks_per_second = 10
	if Cutscene.busy(): Cutscene.me.end(true)
	var S: Spawner = Spawner.me; var E: Encounters = Encounters.me
	for c in main.get_children():
		if not (c in [S, E, Enemy._hud()]) and not c.is_ancestor_of(p): c.process_mode = Node.PROCESS_MODE_DISABLED
	for c in p.get_parent().get_children(): if c != p and c != S and not (c is CollisionObject3D): c.set_process(false); c.set_physics_process(false)
	p.set_physics_process(false); p.set_process(false)
	E.auto = true; E._cd = {}
	for id in E.EV: if not (id in ["portal", "nightboss"]): E._cd[id] = 1e12
	var isnew: bool = "R" in S
	var J: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/mobs/regions.json"))
	var secs := float(arg("rcsec", "200")); var bad := 0
	var lvs := Array(arg("rclv", "2,6,15").split(",")).map(func(x): return int(x))
	var nights := Array(arg("rcnight", "0,1").split(",")).map(func(x): return x == "1")
	var cnt := {"surge": 0, "t": 0.0}
	var gangs := {}; var mk_t := 0.0                    # 11.0.1: Mishka gangs met, time spent where they live
	Bus.on("surge", func(_d): cnt["surge"] += 1)
	var was := ""; var tot := {}; var rep := {}
	if isnew: S._make_camps(); bad += S.check_rolls()
	if not isnew: S._start_ms = Time.get_ticks_msec() - 600000        # ten minutes into a session
	for R in J["regions"]:
		rep[R["id"]] = {"home": 0, "n": 0, "sum": 0.0, "k": 0, "max": 0, "att": 0, "kinds": {}}
	for L in lvs:
		for nt in nights:
			var key := "lv%d %s" % [L, "night" if nt else "day"]
			tot[key] = {"sum": 0.0, "k": 0, "max": 0, "near": 0.0, "nmax": 0, "over": 0}
			if SkyCycle.me: SkyCycle.me._pin_h = 23.0 if nt else 13.0; SkyCycle.me.hour = 23.0 if nt else 13.0
			S._night_bus = true; S.night = nt
			for R in J["regions"]:
				var at := Vector2(R["at"][0], R["at"][1])
				for e in tree.get_nodes_in_group("enemies"): e.free()
				if isnew: S.reset_camps()
				var tb: Dictionary = R.get("night" if nt else "day", {})
				var mk := false
				for band in tb: if (tb[band] as Array).has("mishka") and band == "normal": mk = true
				var seen := {}; var T := 0.0; var hit_t := 5.0; var D: Dictionary = rep[R["id"]]; var K: Dictionary = tot[key]
				p.global_position = _ground(p, at)
				for i in 2: await tree.physics_frame
				while T < secs:
					await tree.physics_frame
					Engine.time_scale = 1.0                    # (Fx sleeps: nobody else ends a hit's slow motion)
					T += .1; cnt["t"] += .1
					if mk: mk_t += .1
					SaveBridge.data["lvl"] = L; SaveBridge.data["xp"] = 0; SaveBridge.data["gate"] = null
					p.set("hp", p.get("max_hp")); p.set("dead", false)
					for o in Overlay._open.keys(): Overlay.close(o)
					var ride := T > secs * .5
					p.set("on_bike", ride)
					if ride:                                   # a 9 m/s loop through it
						var a := (T - secs * .5) * 9.0 / 34.0
						p.global_position = _ground(p, at + Vector2(sin(a), 1.0 - cos(a)) * 34.0 * (1.0 if at.x < 90 else .25))
					var near := 0; var att := 0; var who: Enemy = null
					for e in tree.get_nodes_in_group("enemies"):
						if not (e is Enemy) or not e.is_alive(): continue
						if not seen.has(e.get_instance_id()):
							seen[e.get_instance_id()] = true
							D["kinds"][e.type] = int(D["kinds"].get(e.type, 0)) + 1
							if e.type == "mishka" and e.has_meta("crew"): gangs[e.get_meta("crew")] = true     # 11.0.1: how often a gang turns up
							if e.has_meta("reg") and e.get_meta("reg") == R["id"]:
								D["n"] += 1
								if e.get_meta("band") in ["home", "normal", "elite"]: D["home"] += 1
							if isnew and e.has_meta("camp") and Vector2(e.global_position.x - p.global_position.x, e.global_position.z - p.global_position.z).length() < 23.0: bad += 1; print("REGION bad: spawned close ", e.type, " ", R["id"])
						var far: float = e.global_position.distance_to(p.global_position)
						if far < 40.0: near += 1
						if isnew and e.camp and e.state == "chase" and far > 60.0 and T > 2.0: bad += 1; print("REGION bad: never goes home ", e.type, " far ", snappedf(far, .1), " in ", R["id"], " T ", snappedf(T, .1))
						if e.state in ANGRY and e.noticed: att += 1; who = e
					if isnew and att > S.budget(): K["over"] += 1
					D["sum"] += near; D["k"] += 1; D["max"] = maxi(D["max"], near); D["att"] = maxi(D["att"], att)
					K["sum"] += att; K["k"] += 1; K["max"] = maxi(K["max"], att); K["near"] += near; K["nmax"] = maxi(K["nmax"], near)
					if isnew and tree.get_nodes_in_group("enemies").size() > S.cap() + int(S.N["surge_max"]): bad += 1; print("REGION bad: alive ", tree.get_nodes_in_group("enemies").size())
					hit_t -= .1
					if hit_t <= 0.0 and who: hit_t = 5.0; who.hit(9999.0, Vector3.FORWARD)
					var id := str(E.ev.get("id", ""))
					if id != was and id in ["portal", "nightboss"] and not isnew: cnt["surge"] += 1
					was = id
	var all := {}
	for R in J["regions"]:
		var D: Dictionary = rep[R["id"]]
		for k in D["kinds"]: all[k] = int(all.get(k, 0)) + int(D["kinds"][k])
		print("REGION %-8s home %3d%% of %3d · within 40 m avg %.1f max %d · attackers max %d · %s" % [R["id"], roundi(100.0 * D["home"] / maxi(1, D["n"])), D["n"], D["sum"] / maxi(1, D["k"]), D["max"], D["att"], D["kinds"]])
	for k in tot:
		var K: Dictionary = tot[k]
		if K["over"] > 0: bad += 1
		print("REGION %-11s attackers avg %.2f max %d · within 40 m avg %.1f max %d · steps over the budget %d" % [k, K["sum"] / K["k"], K["max"], K["near"] / K["k"], K["nmax"], K["over"]])
	if isnew and cnt["surge"] < int(cnt["t"] / 60.0 / 20.0): bad += 1; print("REGION bad: the surges got stuck")
	print("REGION mishka gangs %d in %.0f game min in their home regions = one every %.1f min (in every region: %d gangs in %.0f min)" % [gangs.size(), mk_t / 60.0, mk_t / 60.0 / maxf(1, gangs.size()), gangs.size(), cnt["t"] / 60.0])
	print("REGION surges %d in %.0f game min = %.2f per 10 min · met: %s" % [cnt["surge"], cnt["t"] / 60.0, cnt["surge"] * 600.0 / cnt["t"], all])
	if isnew:                                              # a job that counts öküz, where none live: they must turn up
		for e in tree.get_nodes_in_group("enemies"): e.free()
		S.reset_camps(); p.global_position = _ground(p, Vector2(20, 100)); p.set("on_bike", false)
		Tutors.me.side = {"kind": "kill", "mob": "okuz", "ready": false, "left": 3, "n": 3}
		var got := 0.0
		for i in 600:
			await tree.physics_frame
			Engine.time_scale = 1.0; p.set("hp", p.get("max_hp")); SaveBridge.data["lvl"] = 2
			for o in Overlay._open.keys(): Overlay.close(o)
			if tree.get_nodes_in_group("enemies").any(func(e): return e is Enemy and e.type == "okuz" and e.global_position.distance_to(p.global_position) < 60.0): got = i / 10.0; break
		Tutors.me.side = {}
		print("REGION wanted öküz turned up after %.1f s" % got)
		if got <= 0.0: bad += 1
	print("REGIONCHECK done bad=%d" % bad)
	tree.root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)

static func _ground(p: CharacterBody3D, at: Vector2) -> Vector3:
	return Vector3(at.x, CityMap.ground_y(at.x, at.y) + .05, at.y)
