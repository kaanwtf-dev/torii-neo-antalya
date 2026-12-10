# BUILDING DRESSING (8.3), part 4 of 5: flat roofs (see 40_dressing.gd for the family).
# What every Antalya roof has: güneş enerjili su ısıtıcısı (the solar water heater: a tilted blue panel with a white
# tank on top, all looking south), round water tanks, TV antennas, a satellite dish, and on a few buildings a roof
# garden (pots, a little lemon tree, a bench under a sun shade). Only on the real flat roof (a ray checks each spot).
extends RefCounted

const D := preload("res://scripts/kinds/40_dressing.gd")
const U := preload("res://scripts/kinds/40_upper.gd")     # shares its pot / leaf / geranium / dish tiles

enum { SOLAR, SOLAR2, TANK, ANTENNA, DISH, POTS, TREE, SHADE }

static func register() -> void:
	Props.register("dressing_roof", {
		"build": _meshes, "place": _spots,
		"r": 1.0, "dist": 150.0, "density": [1.0, .8, .6], "regions": D.REGIONS,
		"overlap": false, "clear": false,                    # up on a roof: nothing of the game's is there
		"free_r": .7, "free_h": 1.6})                        # no roof hut, parapet or sign in the way

static func _spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in CityMap.roof_slots(rect, 3.6, 1.6):
		var b: Dictionary = CityMap.buildings[s["b"]]
		if D.dressing_skip(b): continue
		var p: Vector2 = s["pos"]
		var garden := CityMap.roll(b["x"], b["z"], "dressing_garden") < .14
		var r := CityMap.roll(p.x, p.y, "dressing_roof")
		var v := -1
		if garden and not s["edge"]:
			v = [POTS, TREE, SHADE, POTS][int(r * 4.0)]
		elif r < .3: v = SOLAR if CityMap.roll(p.y, p.x, "dressing_sol") < .6 else SOLAR2
		elif r < .38: v = TANK
		elif r < .45 and s["edge"]: v = ANTENNA
		elif r < .5 and s["edge"]: v = DISH
		if v < 0: continue
		var y := D.dressing_roof_at(p.x, p.y, float(s["y"]))
		if y == INF: continue
		var yaw := 0.0 if v <= SOLAR2 else CityMap.roll(p.x, p.y, "dressing_ry") * TAU    # heaters face south
		out.append(Props.at(Vector3(p.x, y, p.y), yaw, v))
	return out

static func _tiles() -> void:
	Kit.tile("dressing_solar", 16, 16, func(i: Image):                  # the collector: blue glass in a frame
		i.fill(Color("3d6ea8")); Kit.p_frame(i, Color("c8ccd2"))
		for k in 3: Kit.p_rect(i, 1, 4 + k * 4, 14, 1, Color("5b8cc4"))
		Kit.p_rect(i, 2, 2, 5, 1, Color("8fb4dc")))
	Kit.tile("dressing_tank", 16, 8, func(i: Image):                    # the white boiler, a band and a label
		i.fill(Color("eceae4")); Kit.p_rect(i, 0, 0, 16, 1, Color("d4d2cc")); Kit.p_rect(i, 2, 3, 3, 2, Color("c03a32")))
	Kit.tile("dressing_tank2", 16, 8, func(i: Image):                   # a round plastic water tank
		i.fill(Color("8ab0c8")); Kit.p_stripes(i, Color("7a9eb6"), 3, 1, false))
	Kit.tile("dressing_soil", 8, 8, func(i: Image):
		i.fill(Color("8a6440")); i.set_pixel(2, 3, Color("6aa056")); i.set_pixel(6, 5, Color("6aa056")))
	Kit.tile("dressing_lemon", 8, 8, func(i: Image):
		i.fill(Color("4f8f40")); i.set_pixel(2, 2, Color("f2d23a")); i.set_pixel(5, 5, Color("f2d23a")); i.set_pixel(6, 1, Color("6aac56")))
	Kit.tile("dressing_canvas", 16, 8, func(i: Image):
		i.fill(Color("f2ece0")); for x in 4: Kit.p_rect(i, x * 4, 0, 2, 8, Color("e05a3a")))

static func _meshes() -> Array:
	U._tiles()
	_tiles()
	var out := []
	for v in SHADE + 1: out.append(_mesh(v).commit())
	return out

static func _mesh(v: int) -> Kit.Mesher:
	var m := Kit.mesher()
	var alu := Color("b4b9c2")
	match v:
		SOLAR, SOLAR2:                                                    # 1 or 2 panels, tank across the top
			var n := 1 if v == SOLAR else 2
			var w := 1.0 * n + .1 * (n - 1)
			for k in n:
				var x := (k - (n - 1) * .5) * 1.1
				# the panel slopes up towards the north (-z), facing the southern sun
				m.quad(Vector3(x - .5, .25, .7), Vector3(x + .5, .25, .7), Vector3(x + .5, 1.15, -.5), Vector3(x - .5, 1.15, -.5), "dressing_solar")
				m.quad(Vector3(x + .5, .22, .7), Vector3(x - .5, .22, .7), Vector3(x - .5, 1.12, -.5), Vector3(x + .5, 1.12, -.5), alu)
			m.xf = Transform3D(Basis(Vector3(0, 0, 1), -PI * .5), Vector3(-w * .5 - .05, 1.42, -.62))   # the tank lies along x
			m.cyl(Vector3.ZERO, .26, w + .1, 8, {"side": "dressing_tank", "top": Color("dedcd6")}, -1.0, true)
			m.xf = Transform3D()
			for x in [-w * .5 + .05, w * .5 - .05]:                         # the stand
				m.box(Vector3(x, .6, -.55), Vector3(.05, 1.2, .05), alu)
				m.box(Vector3(x, .15, .1), Vector3(.05, .3, 1.3), alu)
				m.box(Vector3(x, .7, -.55), Vector3(.05, .05, .05), alu)
		TANK:
			m.cyl(Vector3(0, 0, 0), .1, .22, 6, Color("9aa0aa"))
			m.box(Vector3(0, .12, 0), Vector3(1.1, .24, 1.1), Color("9aa0aa"))
			m.cyl(Vector3(0, .24, 0), .52, 1.0, 8, {"side": "dressing_tank2", "top": Color("7aa0b8")})
			m.cyl(Vector3(0, 1.24, 0), .2, .08, 6, Color("7aa0b8"))
		ANTENNA:
			m.box(Vector3(0, .04, 0), Vector3(.3, .08, .3), Color("8a909c"))
			m.box(Vector3(0, 1.0, 0), Vector3(.04, 2.0, .04), alu)
			for k in 4:
				var w := .9 - k * .14
				m.box(Vector3(0, 1.3 + k * .22, 0), Vector3(w, .025, .025), alu)
			m.box(Vector3(0, 2.0, .12), Vector3(.025, .025, .5), alu)
		DISH:
			m.box(Vector3(0, .04, 0), Vector3(.4, .08, .4), Color("8a909c"))
			m.box(Vector3(0, .45, 0), Vector3(.05, .8, .05), Color("9aa0aa"))
			m.layer = "cut"
			var c := Vector3(0, .9, .06); var ax := Vector3(.4, 0, 0); var ay := Vector3(0, .34, -.18)
			m.quad(c - ax - ay, c + ax - ay, c + ax + ay, c - ax + ay, "dressing_dish")
			m.quad(c + ax - ay, c - ax - ay, c - ax + ay, c + ax + ay, "dressing_dish")
			m.layer = "solid"
			m.box(Vector3(0, .85, .32), Vector3(.04, .04, .45), Color("9aa0aa"))
		POTS:                                                             # a row of planters with herbs and flowers
			for k in 3:
				var x := (k - 1) * .6
				m.box(Vector3(x, .2, 0), Vector3(.5, .4, .5), {"side": "dressing_pot", "top": "dressing_soil"})
				m.cyl(Vector3(x, .4, 0), .24, .34, 6, {"side": "dressing_leaf", "top": ("dressing_geranium" if k == 1 else "dressing_leaf")}, .1)
		TREE:                                                             # a lemon tree in a big pot
			m.cyl(Vector3.ZERO, .32, .5, 8, "dressing_pot", .38)
			m.cyl(Vector3(0, .5, 0), .05, .6, 5, Color("7a5a3a"))
			m.cyl(Vector3(0, .95, 0), .55, .5, 7, "dressing_lemon", .45)
			m.cyl(Vector3(0, 1.45, 0), .45, .35, 7, "dressing_lemon", .1)
		SHADE:                                                            # a bench under a striped sun shade
			m.box(Vector3(0, .42, 0), Vector3(1.4, .06, .45), Color("a8763e"))
			for x in [-.6, .6]: m.box(Vector3(x, .2, 0), Vector3(.06, .4, .4), Color("6e7686"))
			m.cyl(Vector3(.85, 0, -.3), .04, 2.2, 5, Color("e0d8c0"))
			m.cyl(Vector3(.85, 1.9, -.3), 1.1, .35, 8, "dressing_canvas", 0.0)
	return m
