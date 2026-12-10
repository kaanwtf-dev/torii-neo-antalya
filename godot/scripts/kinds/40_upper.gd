# BUILDING DRESSING (8.3), part 3 of 5: the floors above the shops (see 40_dressing.gd for the family).
# On every floor of the towers, flush on the real facade: balconies (laundry drying, pots and a chair), AC units
# (klima), satellite dishes (çanak anten), geranium boxes under a window, a window with open shutters, a laundry line
# on the side walls, a Turkish flag out of a top-floor window on a few buildings, and wall lamps by the ground floor
# that glow after dark. Some teach their word when she walks by (balkon, klima, çamaşır, bayrak, çanak anten).
# One kind, one placement per (wall slot, floor): the plan never puts two things on the same bit of wall.
extends RefCounted

const D := preload("res://scripts/kinds/40_dressing.gd")

enum { AC, AC2, DISH, FLOWERS, BAL_LAUNDRY, BAL_PLANTS, SHUTTER_G, SHUTTER_B, LINE, FLAG, LAMP }
# the word a variant teaches when she passes (Sehir "meet"), "" = none
const MEET := {AC: "klima", DISH: "canak_anten", BAL_LAUNDRY: "camasir", BAL_PLANTS: "balkon", FLAG: "bayrak"}

static func register() -> void:
	Props.register("dressing_upper", {
		"build": _meshes, "place": _spots,
		"r": .45, "dist": 90.0, "density": [1.0, .85, .6], "regions": D.REGIONS,
		"overlap": false,                                   # Vector3 spots high up: their own plan keeps them apart
		"free_off": .55, "free_r": .4, "free_h": 1.5})      # the air in front of the wall at that floor must be empty

# ---------------------------------------------------------------- where
static func _spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in CityMap.wall_slots(rect, 3.0, .02, 1.3):
		if s["surf"] == CityMap.GRASS: continue
		var b: Dictionary = CityMap.buildings[s["b"]]
		if D.dressing_skip(b) or float(b["h"]) < 5.5: continue
		var p: Vector2 = s["pos"]; var o: Vector2 = s["out"]; var front: bool = s["front"]
		var g := CityMap.terrain_y(p.x, p.y)
		var h := float(b["h"])
		var shop := front and D.dressing_shop_near(b, s["face"], p, 2.4)
		# the ground floor: a wall lamp where there's no shop
		if not shop and not D.dressing_is_shop_slot(s) and CityMap.roll(p.x, p.y, "dressing_lamp") < .13:
			_put(out, p, o, s["yaw"], g + 2.45, LAMP, .35)
		var floors := D.dressing_floors(b)
		for fi in floors.size():
			var f: float = floors[fi]
			if f + 2.0 > h - .2: continue                                     # no room under the roof line
			if shop and f < 3.8: continue                                     # the shop's sign band
			var r := CityMap.roll(p.x + f * 7.31, p.y - f * 3.7, "dressing_up")
			var v := -1
			if front:
				if fi == floors.size() - 1 and CityMap.roll(b["x"], b["z"], "dressing_flag") < .3 and CityMap.roll(p.x, p.y, "dressing_flag") < .35: v = FLAG
				elif r < .13: v = BAL_LAUNDRY if CityMap.roll(p.x, f, "dressing_bal") < .55 else BAL_PLANTS
				elif r < .23: v = FLOWERS
				elif r < .31: v = AC if r < .28 else AC2
				elif r < .37: v = SHUTTER_G if CityMap.roll(p.y, f, "dressing_sh") < .6 else SHUTTER_B
				elif r < .39: v = DISH
			else:
				if r < .17: v = AC if r < .12 else AC2
				elif r < .22: v = DISH
				elif r < .27: v = LINE
			if v >= 0: _put(out, p, o, s["yaw"], g + f, v, 1.0)
	return out

# one placement, moved onto the real facade at that height (ledges, recesses); dropped where there's no wall
static func _put(out: Array, p: Vector2, o: Vector2, yaw: float, y: float, v: int, probe: float) -> void:
	var w := D.dressing_wall_at(p, o, y + probe)
	if w == Vector2.INF: return
	var q := w + o * .02
	var a := Props.at(Vector3(q.x, y, q.y), yaw, v)
	if MEET.has(v): a["read"] = [MEET[v], "", "meet"]
	out.append(a)

# ---------------------------------------------------------------- tiles
static func _tiles() -> void:
	Kit.tile("dressing_ac", 16, 16, func(i: Image):                     # the outdoor unit: fan grille + vents
		i.fill(Color("e4e2dc")); Kit.p_frame(i, Color("c4c2bc"))
		Kit.p_circle(i, 6, 8, 5.2, Color("9aa0aa")); Kit.p_ring(i, 6, 8, 5.2, 1, Color("bcc0c8"))
		Kit.p_rect(i, 5, 7, 2, 2, Color("e4e2dc"))
		for y in 4: Kit.p_rect(i, 12, 3 + y * 3, 3, 1, Color("a8acb4")))
	Kit.tile("dressing_dish", 16, 16, func(i: Image):                   # a round dish, seen from its front
		i.fill(Color(0, 0, 0, 0))
		Kit.p_circle(i, 8, 8, 7.6, Color("d8d8d4")); Kit.p_ring(i, 8, 8, 7.6, 1, Color("b8b8b4"))
		Kit.p_circle(i, 8, 8, 1.6, Color("9a9ea8")))
	Kit.tile("dressing_geranium", 16, 8, func(i: Image):
		i.fill(Color("4f8a3c"))
		for k in 7: Kit.p_rect(i, 1 + k * 2 + (k % 2), (k * 3) % 5, 2, 2, [Color("e0303c"), Color("f06a8a"), Color("e0303c"), Color("ffffff")][k % 4]))
	Kit.tile("dressing_rail", 16, 16, func(i: Image):                   # a balcony railing (cut: see-through)
		i.fill(Color(0, 0, 0, 0))
		Kit.p_rect(i, 0, 0, 16, 2, Color("e8e6e0")); Kit.p_rect(i, 0, 14, 16, 2, Color("d0cec8"))
		for x in 4: Kit.p_rect(i, 1 + x * 4, 2, 1, 12, Color("d0cec8")))
	Kit.tile("dressing_clothes", 32, 16, func(i: Image):                # washing pegged on a line (cut)
		i.fill(Color(0, 0, 0, 0))
		var cols := [Color("f4f4f0"), Color("4a7ac8"), Color("e8a23a"), Color("d24a5a"), Color("7cc0a0"), Color("f4f4f0")]
		var x := 0
		for k in 6:
			var w: int = [6, 4, 5, 3, 6, 4][k]; var hh: int = [10, 13, 8, 5, 11, 7][k]
			Kit.p_rect(i, x, 0, w, hh, cols[k])
			if k == 1: Kit.p_rect(i, x, 6, 1, 7, Color(0, 0, 0, 0))    # trouser legs
			x += w + 1
			if x >= 31: break)
	Kit.tile("dressing_shut_g", 8, 16, func(i: Image):                  # louvred shutter
		i.fill(Color("5a9a6e")); Kit.p_frame(i, Color("4a8460")); Kit.p_stripes(i, Color("78b48a"), 2))
	Kit.tile("dressing_shut_b", 8, 16, func(i: Image):
		i.fill(Color("5a86b8")); Kit.p_frame(i, Color("4a72a0")); Kit.p_stripes(i, Color("7ea4cc"), 2))
	Kit.tile("dressing_glass", 16, 16, func(i: Image):                  # a window pane with its cross
		i.fill(Color("9ab8c8")); Kit.p_rect(i, 0, 0, 16, 5, Color("b4ccd8"))
		Kit.p_frame(i, Color("eeeae0")); Kit.p_rect(i, 7, 0, 2, 16, Color("eeeae0")); Kit.p_rect(i, 0, 7, 16, 1, Color("eeeae0")))
	Kit.tile("dressing_flag", 24, 16, func(i: Image):                   # al bayrak: white crescent + star on red
		i.fill(Color("d9262b"))
		Kit.p_circle(i, 9, 8, 4.6, Color.WHITE); Kit.p_circle(i, 10.4, 8, 3.7, Color("d9262b"))
		Kit.p_circle(i, 15.6, 8, 1.6, Color.WHITE)
		i.set_pixel(17, 8, Color.WHITE); i.set_pixel(14, 8, Color.WHITE); i.set_pixel(15, 6, Color.WHITE); i.set_pixel(15, 10, Color.WHITE))
	Kit.tile("dressing_pot", 8, 8, func(i: Image):
		i.fill(Color("c46a3a")); Kit.p_rect(i, 0, 0, 8, 2, Color("d88a5a")))
	Kit.tile("dressing_leaf", 8, 8, func(i: Image):
		i.fill(Color("4f8f40")); for k in 5: i.set_pixel((k * 3) % 8, (k * 5) % 8, Color("6aac56")))

# ---------------------------------------------------------------- meshes (origin: on the wall at the floor level)
static func _meshes() -> Array:
	_tiles()
	var out := []
	for v in LAMP + 1: out.append(_mesh(v).commit())
	return out

static func _mesh(v: int) -> Kit.Mesher:
	var m := Kit.mesher()
	var alu := Color("b4b9c2"); var white := Color("eeeae2")
	match v:
		AC, AC2:                                                         # on two brackets under a window
			var y := .45 if v == AC else 1.95
			var c := Color("e4e2dc") if v == AC else Color("d6d9de")
			m.box(Vector3(.1, y + .3, .19), Vector3(.82, .58, .34), {"side": c, "top": c.darkened(.05), "front": "dressing_ac"})
			for x in [-.18, .38]: m.box(Vector3(x, y - .02, .2), Vector3(.04, .04, .4), Color("8a909c"))
			m.box(Vector3(-.42, y + .2, .03), Vector3(.03, .03, .06), Color("8a909c"))   # the pipe into the wall
			m.box(Vector3(-.42, y - .4 + .05, .03), Vector3(.02, .9, .02), Color("9aa0aa"))   # the drip hose
		DISH:                                                            # a dish on an arm, looking up and sideways
			m.box(Vector3(0, 1.6, .2), Vector3(.05, .05, .4), Color("9aa0aa"))
			m.box(Vector3(0, 1.45, .02), Vector3(.12, .3, .04), Color("9aa0aa"))
			m.layer = "cut"
			var c := Vector3(0, 1.75, .45)
			var ax := Vector3(.3, 0, -.08); var ay := Vector3(0, .26, .14)
			m.quad(c - ax - ay, c + ax - ay, c + ax + ay, c - ax + ay, "dressing_dish")
			m.quad(c + ax - ay, c - ax - ay, c - ax + ay, c + ax + ay, "dressing_dish")
			m.layer = "solid"
			m.box(Vector3(0, 1.72, .62), Vector3(.04, .04, .3), Color("9aa0aa"))   # the LNB arm
		FLOWERS:                                                         # a window with a geranium box under it
			_window(m, .55)
			m.box(Vector3(0, .8, .14), Vector3(1.1, .2, .24), {"side": "dressing_pot", "top": "dressing_geranium"})
			m.box(Vector3(0, .98, .14), Vector3(1.04, .16, .2), {"side": "dressing_geranium", "top": "dressing_geranium"})
		BAL_LAUNDRY, BAL_PLANTS:
			_window(m, .3, true)
			m.box(Vector3(0, .06, .5), Vector3(2.4, .12, 1.0), {"side": Color("dcd6c8"), "top": Color("c9c2b2")})
			m.layer = "cut"
			m.board(Vector3(0, .58, 1.0), 2.4, .92, "dressing_rail", true)
			for x in [-1.2, 1.2]:
				m.quad(Vector3(x, .12, 1.0), Vector3(x, .12, 0.0), Vector3(x, 1.04, 0.0), Vector3(x, 1.04, 1.0), "dressing_rail")
				m.quad(Vector3(x, .12, 0.0), Vector3(x, .12, 1.0), Vector3(x, 1.04, 1.0), Vector3(x, 1.04, 0.0), "dressing_rail")
			if v == BAL_LAUNDRY:
				m.board(Vector3(.1, 1.62, .7), 2.0, .9, "dressing_clothes", true)
				m.layer = "solid"
				m.box(Vector3(.1, 2.06, .7), Vector3(2.3, .02, .02), Color("dedad0"))
				for x in [-1.05, 1.25]: m.box(Vector3(x, 1.6, .7), Vector3(.04, .9, .04), alu)
			else:
				m.layer = "solid"
				for k in 3:
					var pp := Vector3(-.85 + k * .42, .12, .78)
					m.cyl(pp, .12, .26, 6, "dressing_pot", .15)
					m.cyl(pp + Vector3(0, .26, 0), .2, .32, 6, {"side": "dressing_leaf", "top": "dressing_leaf"}, .06)
				m.box(Vector3(.7, .34, .55), Vector3(.42, .06, .42), Color("3b6ab0"))   # a plastic chair
				m.box(Vector3(.7, .6, .36), Vector3(.42, .5, .05), Color("3b6ab0"))
				for x in [.52, .88]:
					for z in [.38, .72]: m.box(Vector3(x, .23, z), Vector3(.04, .22, .04), Color("3b6ab0"))
		SHUTTER_G, SHUTTER_B:
			_window(m, .4)
			var t := "dressing_shut_g" if v == SHUTTER_G else "dressing_shut_b"
			for sx in [-1, 1]:
				m.box(Vector3(sx * .78, 1.2, .05), Vector3(.5, 1.5, .04), {"side": t, "front": t, "back": t})
		LINE:                                                            # a laundry line on two arms, side wall
			for x in [-1.1, 1.1]:
				m.box(Vector3(x, 1.9, .3), Vector3(.04, .04, .6), alu)
			m.box(Vector3(0, 1.9, .56), Vector3(2.2, .02, .02), Color("dedad0"))
			m.layer = "cut"
			m.board(Vector3(0, 1.5, .56), 1.9, .8, "dressing_clothes", true)
		FLAG:                                                            # out of a window on a slanting pole
			_window(m, .4)
			var a := Vector3(-.5, 1.0, .05); var b := Vector3(-.5, 2.2, 1.25)
			var mid := (a + b) * .5
			m.xf = Transform3D(Basis(Vector3.RIGHT, -PI * .25), mid)
			m.box(Vector3.ZERO, Vector3(.05, .05, a.distance_to(b)), Color("e0d8c0"))
			m.xf = Transform3D()
			# the flag hangs from the pole's upper half: a sheet in the pole's plane (x = -.5), both sides
			var p0 := a.lerp(b, .45); var p1 := b
			var dn := Vector3(0, -.8, .1)
			m.shade = false
			m.quad(p0 + dn, p1 + dn, p1, p0, "dressing_flag")
			m.quad(p1 + dn, p0 + dn, p0, p1, "dressing_flag")
			m.shade = true
		LAMP:                                                            # a wall lantern, lit after dark
			m.box(Vector3(0, .02, .02), Vector3(.14, .22, .04), Color("5f6676"))
			m.box(Vector3(0, .08, .14), Vector3(.04, .04, .24), Color("5f6676"))
			m.box(Vector3(0, -.08, .28), Vector3(.2, .04, .2), Color("5f6676"))
			m.box(Vector3(0, .1, .28), Vector3(.22, .06, .22), Color("5f6676"))
			m.layer = "night"
			m.box(Vector3(0, .01, .28), Vector3(.16, .14, .16), Kit.tile_color(Color("ffd98a")))
	return m

# a window of its own (the city's painted ones don't line up with the props): a pane, a frame, a sill
static func _window(m: Kit.Mesher, y0: float, door := false) -> void:
	var h := 1.5 if not door else 1.85
	var w := 1.0 if not door else .9
	m.board(Vector3(0, y0 + h * .5 + (.12 if door else 0.0), .03), w, h, "dressing_glass")
	m.box(Vector3(0, y0 + h + .16, .04), Vector3(w + .14, .08, .08), Color("eeeae2"))
	if not door: m.box(Vector3(0, y0 - .03, .07), Vector3(w + .14, .06, .14), Color("eeeae2"))
