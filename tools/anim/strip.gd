# film strips of the clips on our rigs (no game, no save): godot --path godot -s ../tools/anim/strip.gd -- OUT.png glb clip[:from:to[:poses]] ...
extends SceneTree
func _initialize() -> void: _go()
func _go() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	var rows := a.slice(2); var cols := 10
	var vp := SubViewport.new(); vp.size = Vector2i(cols * 150, rows.size() * 200); vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := WorldEnvironment.new(); env.environment = Environment.new(); env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("6a7080"); env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE; env.environment.ambient_light_energy = .8; vp.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-.8, .5, 0); vp.add_child(sun)
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = rows.size() * 2.9; cam.position = Vector3(0, 0, 60); cam.far = 200; vp.add_child(cam)
	var sc: PackedScene = load(a[1])
	for r in rows.size():
		var p: PackedStringArray = rows[r].split(":")
		for k in cols:
			var g := Node3D.new(); vp.add_child(g)
			g.position = Vector3((k - cols / 2.0 + .5) * 2.17, (rows.size() / 2.0 - r - 1) * 2.9 + .35, 0); g.rotation.y = .9
			var m := sc.instantiate(); g.add_child(m)
			var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
			var P := ToriiPose.new(sk, 1.28 if a[1].contains("torii") else atan2(.185, .416))
			var d := 1.0 if p[0].begins_with("@") else P.clip_len(p[0]); var f := float(p[1]) if p.size() > 1 else 0.0; var t := float(p[2]) if p.size() > 2 else d
			_strip(P, p[0], k) if p[0].begins_with("@") else P.clip(p[0], f + (t - f) * k / (cols if p.size() < 2 else cols - 1))
			var box := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(1.2, .01, 1.2); box.mesh = bm; g.add_child(box)
			var ba := BoneAttachment3D.new(); ba.bone_name = "elb_p"; sk.add_child(ba)
			if a[1].contains("torii") and p[0] in ["sa", "sar", "sb", "sbr", "sc", "heavy", "sdash", "guard", "jab", "cast"] or p[0].begins_with("@"):
				var h := Node3D.new(); h.position = Vector3(.3 * sin(1.28), -.3 * cos(1.28), 0); ba.add_child(h)
				h.basis = Basis(P.weapon_q() if p[0].begins_with("@") else P.hand_q * ToriiPose.grip())
				h.add_child(load("res://assets/weapons/katana.glb").instantiate())
	for i in 4: await process_frame
	vp.get_texture().get_image().save_png(a[0]); print("STRIP ", a[0]); quit()
# "@combo0" ...: a whole move as the game plays it, over the idle
func _strip(P: ToriiPose, n: String, k: int) -> void:
	var u := k / 9.0
	P.w = 1.0; P.base("jog" if n.ends_with("r") else "idle", k / 15.0, .016)
	if n.begins_with("@combo"): P.combo(int(n[6]), u, false, n.ends_with("r"))
	match n:
		"@heavy": 
			if k < 4: P.heavy_wind(0.0, k / 3.0, k / 3.0)
			else: P.heavy_go((k - 4) / 5.0)
		"@block": P.block(minf(1.0, k / 3.0))
		"@cast": P.cast(u)
		"@strafe": P.ph = u * TAU; P.move_dir = 1.57; P._tw = 1.2; P.update(0.0, 0.0, true, 6.2, false, 0.0)
		"@stretch", "@look": P.fidget_ok = true; P._fid = 2 if n == "@stretch" else 1; P._fid_t = u * 2.3; P.update(0.0, 0.0, false, 0, false, 0.0)
		"@wave": P.arm(-1, -.2, 0, -2.45 + sin(k * .8) * .22); P.elbow(-1, -.35); P.head(0, -.15)
