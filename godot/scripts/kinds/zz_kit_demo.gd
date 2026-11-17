# CITY KIT demo (dev only: --kitdemo). Registers nothing in the real game. A line-up on the sidewalk south of HOME
# (around x -30..-8, z 14) that proves the rest of the kit: pack models (two Kenney GLBs, one Quaternius FBX), a sign
# with Turkish letters, a "night" surface, a thing with a collider and a thing with an E prompt.
#   godot --path godot -- --kitdemo --shot=DIR/demo.png --kitcam=-20,2.2,6.5,-20,.9,14 --at=-19,24,0 --clear --hour=13 --savedir=DIR
# (the row faces north, so the free camera stands north of it at z 6.5 and looks south; --hour=22 for the night glow)
extends RefCounted

const Z := 14.0

static func register() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kitstress="): _stress(int(a.substr(12)))
	if not ("--kitdemo" in OS.get_cmdline_user_args()): return
	var free := {"clear": false, "free": false, "overlap": false, "ground": "ray"}
	Props.register("demo_cone", _with(free, {                  # Kenney car kit: cone.glb
		"build": func(): return Kit.model_mesh("kenney_car/cone", {"h": .62}),
		"place": func(rect, _r, _c): return _row(rect, [Vector2(-30, Z), Vector2(-28.8, Z + .6), Vector2(-27.6, Z)])}))
	Props.register("demo_dumpster", _with(free, {              # Kenney city kit (roads): dumpster.glb, solid
		"build": func(): return Kit.model_mesh("kenney_roads/dumpster", {"h": 1.35}),
		"place": func(rect, _r, _c): return _row(rect, [Vector2(-24.5, Z + .4)]),
		"collider": {"box": Vector3(2.1, 1.3, 1.1)}}))
	Props.register("demo_stop", _with(free, {                  # Quaternius street pack: Sign_Stop.fbx
		"build": func(): return Kit.model_mesh("quaternius_street/Sign_Stop", {"h": 2.6, "yaw": -PI * .5}),    # yaw: the file's face looks down -x
		"place": func(rect, _r, _c): return _row(rect, [Vector2(-21.2, Z)])}))
	Props.register("demo_sign", _with(free, {                  # letters: İ Ş Ğ Ü Ö Ç, lit after dark
		"build": _sign_mesh,
		"place": func(rect, _r, _c): return _row(rect, [Vector2(-17.6, Z)])}))
	Props.register("demo_lamp", _with(free, {                  # the "night" layer: glows after dark
		"build": _lamp_mesh,
		"place": func(rect, _r, _c): return _row(rect, [Vector2(-14.2, Z), Vector2(-13.2, Z)])}))
	Props.register("demo_crate", _with(free, {                 # interactive: a node each, E does something
		"spawn": _crate_node, "place": func(rect, _r, _c): return _row(rect, [Vector2(-10.8, Z)]),
		"collider": {"box": Vector3(.8, .8, .8)}, "prompt": "E · SANDIK", "prompt_y": 1.4, "use_r": 2.2,
		"use": func(n: Node3D, _p):
			n.rotate_y(PI * .25)
			Bus.emit_ev("sfx", {"name": "step"})}))

static func _with(a: Dictionary, b: Dictionary) -> Dictionary:
	var d := a.duplicate(); d.merge(b, true); return d

static func _row(rect: Rect2, pts: Array) -> Array:
	return pts.filter(func(p): return rect.has_point(p)).map(func(p): return Props.at(p, PI))     # facing north, towards HOME

static func _sign_mesh() -> Mesh:
	var m := Kit.mesher()
	m.cyl(Vector3(-1.3, 0, 0), .05, 2.1, 5, Color("6b7080")); m.cyl(Vector3(1.3, 0, 0), .05, 2.1, 5, Color("6b7080"))
	var plate := Kit.sign("ÇÖP ŞİŞE İĞNE ÜZÜM ÖĞLE", 3.0, 0.0, {"px": 16, "fg": Color("ffe9a0"), "bg": Color("1d2f6f"), "night": true, "y": 1.5, "pad": 4})
	return Kit.merge([m.commit(), plate])

static func _lamp_mesh() -> Mesh:
	var m := Kit.mesher()
	m.cyl(Vector3.ZERO, .07, .9, 5, Color("3e4352"))
	m.layer = "night"; m.shade = false
	m.box(Vector3(0, 1.05, 0), Vector3(.3, .3, .3), Kit.tile_color(Color("ffcf6a")))
	return m.commit()

static func _crate_node(_p: Dictionary) -> Node3D:
	Kit.tile("crate", 16, 16, func(i: Image):
		i.fill(Color("a8763e"))
		Kit.p_frame(i, Color("6f4a24"), 2)
		for k in 16: i.set_pixel(k, k, Color("6f4a24")); i.set_pixel(mini(15, k + 1), k, Color("6f4a24")))
	var m := Kit.mesher(); m.box(Vector3(0, .4, 0), Vector3(.8, .8, .8), "crate")
	var mi := MeshInstance3D.new(); mi.mesh = m.commit()
	return mi

# --kitstress=N (dev, for the performance budget in CITY_KIT.md): N more static kinds, each scattering about 6 small
# code-built props (the hydrant / trash meshes) over every downtown sidewalk cell, as if N builders had each added one
static func _stress(n: int) -> void:
	for k in n:
		var meshes := func(): return [load("res://scripts/kinds/00_kit_examples.gd")._hydrant_mesh()] + load("res://scripts/kinds/00_kit_examples.gd")._trash_meshes()
		Props.register("stress_%d" % k, {"build": meshes, "r": .4, "dist": 90.0, "regions": ["downtown"],
			"place": func(rect, rng, _c):
				var out := []
				for p in CityMap.scatter(rect, rng, 10, [CityMap.SIDEWALK]): out.append(Props.at(p, rng.randf() * TAU, rng.randi() % 4))
				return out})
