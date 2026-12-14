# Dev (9.8): godot --headless --path godot -- --weaponcheck --savedir=DIR
# How many weapons does she come across? For every city region (assets/mobs/regions.json "at"), 20 minutes of the
# street director by the OLD rules (the 2018 city box, 30 m+ away, never fading, 7 at most) and the NEW ones
# (30-90 m from her, wherever she is, old far ones fade), counting the drops that land within 100 m of her; plus
# 600 kills worth of monster drops (old: mini-bosses only). Prints WEAPONCHECK lines and "WEAPONCHECK done bad=N"
# (bad = a region where the new rules give her fewer than 6 weapons in 20 min, or no spot can be found).
extends RefCounted

static func run(main: Node, p: CharacterBody3D) -> void:
	var tree := main.get_tree()
	for i in 90: await tree.physics_frame
	if Cutscene.busy(): Cutscene.me.end(true)
	var A: Arsenal = Arsenal.me
	A.director = false
	var J: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/mobs/regions.json"))
	var bad := 0; var tot_old := 0; var tot_new := 0
	for R in J["regions"]:
		var at: Array = R.get("at", [0, 0])
		if float(at[0]) > 400: continue
		var y := Shops.ground_y(float(at[0]), float(at[1]))
		var pp := Vector3(float(at[0]), y, float(at[1]))
		p.global_position = pp + Vector3(0, .1, 0)
		for f in 4: await tree.physics_frame
		# OLD: every 26-46 s, a spot in the box 30 m+ from her; drops stay forever; 7 at most
		var old_near := 0; var lying := []; var t := 0.0
		while t < 1200.0:
			t += randf_range(26, 46)
			if lying.size() >= 7: continue
			for _i in 20:
				var x := randf_range(-192, 146); var z := randf_range(-192, 168)
				if Vector2(x - pp.x, z - pp.z).length() < 30: continue
				lying.append(Vector3(x, 0, z))
				if Vector2(x - pp.x, z - pp.z).length() < 100: old_near += 1
				break
		# NEW: 40-70 s, 30-90 m from her (real raycasts), old far ones fade
		var new_near := 0; var fails := 0; t = 0.0
		while t < 1200.0:
			t += randf_range(A.WD_EVERY.x, A.WD_EVERY.y)
			var s := A.find_drop_spot(pp)
			if s == Vector3.INF: fails += 1; continue
			if Vector2(s.x - pp.x, s.z - pp.z).length() < 100: new_near += 1
		tot_old += old_near; tot_new += new_near
		var ok := new_near >= 6
		if not ok: bad += 1
		print("WEAPONCHECK %-8s old %2d  new %2d  (no spot %d)%s" % [R["id"], old_near, new_near, fails, "" if ok else "  BAD"])
	# kill drops: 600 kills, 1 in 20 elite, 1 in 40 mini, 1 in 300 boss (luck 1)
	var ko := 0; var kn := 0
	for i in 600:
		var mini := i % 40 == 0; var boss := i % 300 == 7; var elite := not mini and not boss and i % 20 == 3
		if mini: ko += 1; kn += 1
		elif randf() < Items.weapon_drop_chance(boss, elite): kn += 1
	print("WEAPONCHECK kills: 600 monsters -> old %d weapons, new %d" % [ko, kn])
	print("WEAPONCHECK street drops within 100 m, 20 min per region: old %d, new %d" % [tot_old, tot_new])
	print("WEAPONCHECK shop: %s" % [Shops.roll_wstock()])
	print("WEAPONCHECK done bad=", bad)
	tree.quit()
