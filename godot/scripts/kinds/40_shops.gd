# BUILDING DRESSING (8.3), part 2 of 4: shopfronts (see 40_dressing.gd for the family).
# On the street wall of a building, at the ground floor: a sign board with the shop's real Turkish word (Sehir.sign:
# FIRIN, ECZANE + the green E, BAKKAL, KASAP, KUAFÖR, ÇİÇEKÇİ ...; 📖 E · OKU), a striped awning, a shop window that
# is lit after dark, a glass door, the rolled-up kepenk (shutter) box, and goods outside some of them: crates of
# oranges at the manav, flower buckets at the çiçekçi, a simit stand at the fırın, water packs at the bakkal, a çay
# table at the kafe. Now and then a closed one: kepenk down, KİRALIK (for rent) on it.
# ONE placement = the whole shopfront (one mesh per variant), flush on the wall: nothing of it can go missing alone.
extends RefCounted

const D := preload("res://scripts/kinds/40_dressing.gd")

# [shop kind (sehir.json shops), sign plate, letters, awning (-1 none), window, goods]
const SHOPS := [
	["firin", "f3e3bc", "8a4a1c", 3, "food", "simit"],
	["eczane", "f7f7f2", "c92f2a", -1, "shelf", ""],
	["bakkal", "2f6db0", "ffffff", 2, "shelf", "bakkal"],
	["kasap", "b5302d", "ffffff", 0, "meat", ""],
	["kuafor", "d4639c", "ffffff", -1, "salon", ""],
	["cicekci", "3b8a4c", "ffffff", 1, "green", "cicek"],
	["lokanta", "7d2b2b", "f6d98a", 0, "food", "cay"],
	["cay_bahcesi", "2d7656", "ffffff", 1, "food", "cay"],
	["manav", "e3a524", "2d5a24", 1, "green", "manav"],
	["berber", "2b4f8e", "ffffff", 2, "salon", "pole"],
	["pastane", "f1c3d0", "8b2f52", 4, "food", ""],
	["kafe", "37808a", "ffffff", 3, "food", "cay"],
	["donerci", "e5671d", "ffffff", 0, "food", ""],
]
# awning stripes: [colour, white-ish]
const AWN := [["c8382f", "f4efe4"], ["3b8a4c", "f4efe4"], ["2f6db0", "f4efe4"], ["e58a2a", "f6e7c4"], ["d4639c", "f7eef2"]]
const W := 3.6               # a shopfront's width (wall slots 4.2 m apart)

static func register() -> void:
	Props.register("dressing_shop", {
		"build": _meshes, "place": _spots,
		"r": 1.8, "dist": 90.0, "density": [1.0, 1.0, .8], "regions": D.REGIONS,
		"free_off": .7, "free_r": .5, "free_h": 3.2})    # nothing of the real city (kiosks, benches, neon) in front of it

# ---------------------------------------------------------------- where
static func _spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in CityMap.wall_slots(rect, 4.2, .02, 1.5):
		if not D.dressing_is_shop_slot(s): continue
		var p: Vector2 = s["pos"]
		var k := CityMap.roll(p.x, p.y, "dressing_shop_kind")
		var a: Dictionary
		if k < .1:                                               # closed: kepenk down, KİRALIK on it
			a = Props.at(p, s["yaw"], SHOPS.size() * 2)
			a["read"] = ["kiralik", Sehir.sign("kiralik")]
		else:
			var i := int((k - .1) / .9 * SHOPS.size()) % SHOPS.size()
			var goods := str(SHOPS[i][5]) != "" and CityMap.roll(p.x, p.y, "dressing_goods") < .75
			a = Props.at(p, s["yaw"], i * 2 + (1 if goods else 0))
			a["read"] = [SHOPS[i][0], Sehir.sign(SHOPS[i][0])]
		out.append(a)
	return out

# ---------------------------------------------------------------- tiles
static func _tiles() -> void:
	for i in AWN.size():
		var a := Color(AWN[i][0]); var b := Color(AWN[i][1])
		Kit.tile("dressing_awn%d" % i, 32, 8, func(img: Image):
			for x in 8: Kit.p_rect(img, x * 4, 0, 4, 8, a if x % 2 == 0 else b))
		Kit.tile("dressing_val%d" % i, 32, 8, func(img: Image):          # the front flap: scalloped bottom (cut layer)
			for x in 8: Kit.p_rect(img, x * 4, 0, 4, 8, a if x % 2 == 0 else b)
			for x in 8:
				img.set_pixel(x * 4, 7, Color(0, 0, 0, 0)); img.set_pixel(x * 4 + 3, 7, Color(0, 0, 0, 0))
				img.set_pixel(x * 4, 6, Color(0, 0, 0, 0)))
	Kit.tile("dressing_kepenk", 16, 16, func(img: Image):
		img.fill(Color("aeb3bc")); Kit.p_stripes(img, Color("939aa6"), 2))
	Kit.tile("dressing_door", 16, 32, func(img: Image):
		img.fill(Color("f2ddb0"))
		Kit.p_rect(img, 0, 0, 16, 32, Color("aab0ba")); Kit.p_rect(img, 2, 2, 12, 28, Color("f4e2b8"))
		Kit.p_rect(img, 2, 2, 12, 5, Color("fbefd2"))                    # the light inside
		Kit.p_rect(img, 2, 16, 12, 1, Color("aab0ba"))
		Kit.p_rect(img, 11, 13, 2, 6, Color("5d6370")))
	Kit.tile("dressing_win_shelf", 32, 32, func(img: Image):
		img.fill(Color("f5e3b8")); Kit.p_rect(img, 0, 0, 32, 3, Color("fff3d2"))
		var cols := [Color("c94a3a"), Color("4a78b8"), Color("5aa060"), Color("e8c040"), Color("ffffff"), Color("d97a3a")]
		for r in 3:
			Kit.p_rect(img, 0, 10 + r * 8, 32, 2, Color("b08850"))
			for k in 6: Kit.p_rect(img, 2 + k * 5, 5 + r * 8, 3, 5, cols[(k + r * 2) % cols.size()]))
	Kit.tile("dressing_win_food", 32, 32, func(img: Image):
		img.fill(Color("f6e6c0")); Kit.p_rect(img, 0, 0, 32, 3, Color("fff3d2"))
		Kit.p_rect(img, 0, 20, 32, 12, Color("c99862")); Kit.p_rect(img, 0, 20, 32, 2, Color("e7c79a"))     # the counter
		for k in 4:
			Kit.p_circle(img, 5 + k * 7.3, 15, 3.2, Color("cf9450")); Kit.p_circle(img, 5 + k * 7.3, 15, 1.2, Color("f6e6c0"))   # simit / bread
		Kit.p_rect(img, 3, 6, 8, 5, Color("eaa2b4")); Kit.p_rect(img, 3, 6, 8, 1, Color("ffffff"))        # a cake
		Kit.p_rect(img, 21, 5, 8, 6, Color("e4b45a")))
	Kit.tile("dressing_win_meat", 32, 32, func(img: Image):            # the butcher's: a rail of hanging cuts, a cold counter
		img.fill(Color("f4ece0")); Kit.p_rect(img, 0, 0, 32, 3, Color("fff6e8"))
		Kit.p_rect(img, 0, 6, 32, 1, Color("a8acb4"))
		for k in 5:
			Kit.p_rect(img, 3 + k * 6, 7, 1, 2, Color("a8acb4"))
			Kit.p_rect(img, 1 + k * 6, 9, 5, 7 + (k % 2) * 2, Color("c8464a")); Kit.p_rect(img, 2 + k * 6, 10, 2, 3, Color("f2c8c0"))
		Kit.p_rect(img, 0, 21, 32, 11, Color("dfe8ee")); Kit.p_rect(img, 0, 21, 32, 2, Color("ffffff"))
		for k in 4: Kit.p_rect(img, 2 + k * 8, 24, 6, 3, Color("d0585a")))
	Kit.tile("dressing_win_green", 32, 32, func(img: Image):
		img.fill(Color("f1e8c8")); Kit.p_rect(img, 0, 0, 32, 3, Color("fff6dc"))
		for k in 5:
			Kit.p_rect(img, 1 + k * 6, 22, 5, 10, Color("8f98a8"))                       # buckets / crates
			Kit.p_circle(img, 3.5 + k * 6, 18, 3.6, Color("5a9a4a"))
			Kit.p_rect(img, 2 + k * 6, 16, 2, 2, [Color("e04a5a"), Color("f2c53d"), Color("f08ab0"), Color("ffffff"), Color("e8803a")][k])
		Kit.p_circle(img, 24, 8, 5, Color("6aa85a")))
	Kit.tile("dressing_win_salon", 32, 32, func(img: Image):
		img.fill(Color("f3e6cc")); Kit.p_rect(img, 0, 0, 32, 3, Color("fff4dc"))
		Kit.p_rect(img, 4, 5, 10, 12, Color("bfe0ec")); Kit.p_frame(img, Color("d8b56a"), 1, Rect2i(4, 5, 10, 12))   # mirror
		Kit.p_rect(img, 18, 5, 10, 12, Color("bfe0ec")); Kit.p_frame(img, Color("d8b56a"), 1, Rect2i(18, 5, 10, 12))
		Kit.p_rect(img, 6, 20, 6, 8, Color("9a3a44")); Kit.p_rect(img, 20, 20, 6, 8, Color("9a3a44"))         # chairs
		Kit.p_rect(img, 0, 28, 32, 4, Color("cdbb9c")))
	Kit.tile("dressing_ebadge", 16, 16, func(img: Image):                  # the pharmacy's green E
		img.fill(Color("2f9a4a")); Kit.p_frame(img, Color("ffffff"))
		Kit.p_rect(img, 5, 3, 2, 10, Color.WHITE); Kit.p_rect(img, 5, 3, 7, 2, Color.WHITE)
		Kit.p_rect(img, 5, 7, 6, 2, Color.WHITE); Kit.p_rect(img, 5, 11, 7, 2, Color.WHITE))
	Kit.tile("dressing_pole", 16, 16, func(img: Image):                    # the barber's pole
		for y in 16:
			for x in 16: img.set_pixel(x, y, [Color("d23a36"), Color("f4f4f4"), Color("2f5fb0"), Color("f4f4f4")][((x + y) / 4) % 4]))
	Kit.tile("dressing_fruit0", 16, 16, func(img: Image):                  # oranges
		img.fill(Color("d9822a"))
		for k in 9: Kit.p_circle(img, 2.7 + (k % 3) * 5.3, 2.7 + (k / 3) * 5.3, 2.6, Color("f29a2e"))
		for k in 9: img.set_pixel(2 + (k % 3) * 5, 1 + (k / 3) * 5, Color("ffd07a")))
	Kit.tile("dressing_fruit1", 16, 16, func(img: Image):                  # tomatoes
		img.fill(Color("a8302a"))
		for k in 9: Kit.p_circle(img, 2.7 + (k % 3) * 5.3, 2.7 + (k / 3) * 5.3, 2.6, Color("d9443a"))
		for k in 9: img.set_pixel(2 + (k % 3) * 5, 1 + (k / 3) * 5, Color("5a9a4a")))
	Kit.tile("dressing_fruit2", 16, 16, func(img: Image):                  # peppers / apples
		img.fill(Color("4f8a34"))
		for k in 9: Kit.p_circle(img, 2.7 + (k % 3) * 5.3, 2.7 + (k / 3) * 5.3, 2.6, Color("7cbd4a"))
		for k in 9: img.set_pixel(2 + (k % 3) * 5, 1 + (k / 3) * 5, Color("c8e88a")))
	Kit.tile("dressing_flowers", 16, 16, func(img: Image):
		img.fill(Color("4f8f40"))
		var cols := [Color("e04a5a"), Color("f2c53d"), Color("f08ab0"), Color("ffffff"), Color("e8803a"), Color("b05ad0")]
		for k in 14: Kit.p_rect(img, (k * 7) % 15, (k * 5 + k / 3) % 15, 2, 2, cols[k % cols.size()]))
	Kit.tile("dressing_simit", 16, 16, func(img: Image):                    # a simit seen from above, sesame dots
		img.fill(Color(0, 0, 0, 0))
		Kit.p_circle(img, 8, 8, 7.5, Color("c98a45")); Kit.p_circle(img, 8, 8, 2.6, Color(0, 0, 0, 0))
		for k in 10: img.set_pixel(int(8 + cos(k * .63) * 5.2), int(8 + sin(k * .63) * 5.2), Color("f3e2b0")))
	Kit.tile("dressing_crate", 16, 16, func(img: Image):
		img.fill(Color("c99a5c")); Kit.p_frame(img, Color("9c7240"))
		Kit.p_rect(img, 0, 7, 16, 2, Color("9c7240")))
	Kit.tile("dressing_water", 16, 16, func(img: Image):                    # a shrink-wrapped pack of water bottles
		img.fill(Color("bfe2f2"))
		for k in 4: Kit.p_rect(img, 1 + k * 4, 1, 2, 14, Color("e6f6fc"))
		Kit.p_rect(img, 0, 6, 16, 4, Color("3a7fc0")))
	D.dressing_text("dressing_kiralik", Sehir.sign("kiralik"), Color("f4d43a"), Color("c8282a"), 16, Color(0, 0, 0, 0), Color("c8282a"))
	for s in SHOPS: D.dressing_text("dressing_sign_" + str(s[0]), Sehir.sign(s[0]), Color(s[1]), Color(s[2]))

# ---------------------------------------------------------------- meshes
static func _meshes() -> Array:
	_tiles()
	var out := []
	for i in SHOPS.size():
		var m := _front(SHOPS[i], false)
		out.append(m.commit())
		if str(SHOPS[i][5]) != "": out.append(_front(SHOPS[i], true).commit())
		else: out.append(out[-1])
	out.append(_closed(true).commit())
	return out

static func _front(S: Array, goods: bool) -> Kit.Mesher:
	var m := Kit.mesher()
	var plate := Color(S[1]); var dark := plate.darkened(.25) if plate.get_luminance() > .5 else plate
	var stone := Color("cfc8b8"); var alu := Color("b4b9c2")
	# plinth, the pilasters each side, the panel under the window
	m.box(Vector3(0, .12, .06), Vector3(W, .24, .12), stone)
	for x in [-W * .5 + .06, W * .5 - .06]: m.box(Vector3(x, 1.2, .07), Vector3(.12, 2.4, .14), dark)
	m.box(Vector3(.52, .37, .05), Vector3(2.3, .26, .1), dark)
	# the shutter box over window and door
	m.box(Vector3(0, 2.33, .13), Vector3(W, .22, .26), {"side": "dressing_kepenk", "front": "dressing_kepenk", "top": alu})
	# window + door: lit after dark
	m.layer = "night"
	m.board(Vector3(.52, 1.36, .07), 2.3, 1.72, "dressing_win_" + str(S[4]))
	m.board(Vector3(-1.2, 1.12, .07), .92, 1.96, "dressing_door")
	m.layer = "solid"
	m.box(Vector3(.52, 2.2, .1), Vector3(2.36, .06, .08), alu)          # window frame
	m.box(Vector3(.52, .5, .12), Vector3(2.36, .06, .16), alu)          # sill
	m.box(Vector3(-.65, 1.25, .1), Vector3(.08, 1.92, .08), alu)
	m.box(Vector3(1.69, 1.36, .1), Vector3(.06, 1.72, .08), alu)
	m.box(Vector3(-1.2, 2.13, .1), Vector3(1.0, .06, .08), alu)         # door frame top
	# the awning (above her head: 2.32 m at its lowest)
	if int(S[3]) >= 0: _awning(m, int(S[3]))
	# the sign board on the band between the shop and the first floor; it glows after dark like a real lit sign
	var tile := "dressing_sign_" + str(S[0])
	var sw := W - .1; var sh := .62; var sz := .2
	m.layer = "night"
	m.box(Vector3(0, 2.98, sz), Vector3(sw, sh, .16), Kit.tile_color(plate))
	var tw := minf(sh * .82 * D.dressing_aspect(tile), sw - .25); var th := tw / D.dressing_aspect(tile)
	var tx := 0.0
	if S[0] == "eczane":
		m.box(Vector3(-sw * .5 + .45, 2.98, sz + .04), Vector3(.55, .55, .2), "dressing_ebadge")
		tx = .3
	m.board(Vector3(tx, 2.98, sz + .085), tw, th, tile)
	m.layer = "solid"
	m.box(Vector3(0, 2.66, sz), Vector3(sw + .06, .04, .18), alu)      # the board's metal edge
	m.box(Vector3(0, 3.3, sz), Vector3(sw + .06, .04, .18), alu)
	if S[5] == "pole": _pole(m, Vector3(-.65, 1.0, .2))
	if goods: _goods(m, str(S[5]))
	return m

# a striped awning from the wall (2.62 m) out to .95 m (2.44 m), two-sided, with a scalloped front flap
static func _awning(m: Kit.Mesher, i: int) -> void:
	var t := "dressing_awn%d" % i; var v := "dressing_val%d" % i
	var x0 := -W * .5 + .05; var x1 := W * .5 - .05; var hi := 2.62; var lo := 2.44; var dz := .95
	for k in 2:
		var a := lerpf(x0, x1, k * .5); var b := lerpf(x0, x1, k * .5 + .5)
		m.quad(Vector3(a, lo, dz), Vector3(b, lo, dz), Vector3(b, hi, .02), Vector3(a, hi, .02), t)      # top
		m.quad(Vector3(b, lo - .01, dz), Vector3(a, lo - .01, dz), Vector3(a, hi - .01, .02), Vector3(b, hi - .01, .02), t)   # underside
		m.layer = "cut"
		m.quad(Vector3(a, lo - .16, dz), Vector3(b, lo - .16, dz), Vector3(b, lo, dz), Vector3(a, lo, dz), v)
		m.quad(Vector3(b, lo - .16, dz), Vector3(a, lo - .16, dz), Vector3(a, lo, dz), Vector3(b, lo, dz), v)
		m.layer = "solid"
	for x in [x0, x1]:                                                  # the side cheeks
		m.tri(Vector3(x, lo, dz), Vector3(x, hi, .02), Vector3(x, lo, .02), Color(AWN[i][0]))
		m.tri(Vector3(x, lo, dz), Vector3(x, lo, .02), Vector3(x, hi, .02), Color(AWN[i][0]))

static func _pole(m: Kit.Mesher, at: Vector3) -> void:
	m.box(at + Vector3(0, .82, -.1), Vector3(.06, .06, .22), Color("b4b9c2"))
	m.cyl(at, .085, .78, 6, "dressing_pole")
	m.cyl(at + Vector3(0, .78, 0), .1, .07, 6, Color("e9e2d2"))
	m.cyl(at + Vector3(0, -.07, 0), .1, .07, 6, Color("e9e2d2"))

# goods outside, in front of the window (x .1 .. 1.6), at most .6 m out from the wall
static func _goods(m: Kit.Mesher, what: String) -> void:
	var wood := Color("a8763e")
	match what:
		"manav":                                                        # a tilted stand of fruit crates
			for k in 3:
				var x := .25 + k * .5
				m.box(Vector3(x, .38, .4), Vector3(.46, .1, .5), "dressing_crate")
				m.quad(Vector3(x - .21, .42, .62), Vector3(x + .21, .42, .62), Vector3(x + .21, .5, .2), Vector3(x - .21, .5, .2), "dressing_fruit%d" % k)
			m.box(Vector3(.75, .17, .4), Vector3(1.5, .34, .44), {"side": wood, "top": wood.darkened(.2)})
			m.box(Vector3(1.4, .2, .9), Vector3(.42, .4, .36), {"side": "dressing_crate", "top": "dressing_fruit0"})
		"cicek":                                                        # zinc buckets full of flowers
			for k in 4:
				var p := Vector3(.25 + k * .42, 0, .35 + (k % 2) * .28)
				m.cyl(p, .15, .36, 6, Color("9aa3b2"), .18)
				m.cyl(p + Vector3(0, .36, 0), .2, .22, 6, {"side": "dressing_flowers", "top": "dressing_flowers"}, .14)
		"simit":                                                        # a simit stand: a small glass box on legs
			for x in [.35, 1.25]:
				for z in [.3, .7]: m.box(Vector3(x, .4, z), Vector3(.05, .8, .05), Color("8b96a8"))
			m.box(Vector3(.8, .82, .5), Vector3(1.0, .05, .5), Color("b4b9c2"))
			for k in 7:
				var c := Vector3(.42 + (k % 4) * .24 + (.12 if k >= 4 else 0.0), .86 + (.05 if k >= 4 else 0.0), .5)
				m.cyl(c, .11, .045, 6, {"side": Color("c98a45"), "top": "dressing_simit"})
			m.layer = "cut"                                              # the glass hood's frame only
			m.box(Vector3(.8, 1.12, .3), Vector3(1.0, .5, .02), Color("b4b9c2"))
			m.layer = "solid"
		"bakkal":                                                       # water packs and plastic crates
			m.box(Vector3(.4, .17, .4), Vector3(.5, .34, .36), "dressing_water")
			m.box(Vector3(.42, .48, .4), Vector3(.46, .28, .34), "dressing_water")
			m.box(Vector3(1.05, .16, .36), Vector3(.55, .32, .38), {"side": Color("d8453a"), "top": Color("b0332a")})
			m.box(Vector3(1.08, .46, .36), Vector3(.55, .28, .38), {"side": Color("e8c040"), "top": "dressing_fruit2"})
		"cay":                                                          # a little çay table and two stools
			m.cyl(Vector3(.85, 0, .62), .05, .55, 5, Color("6e7686"))
			m.cyl(Vector3(.85, .55, .62), .3, .04, 6, Color("e9e2d2"))
			for k in 2:
				var g := Vector3(.75 + k * .2, .59, .58 + k * .08)
				m.cyl(g, .03, .09, 5, Color("c45a2a"), .04)            # tea glasses
			for x in [.3, 1.4]:
				m.cyl(Vector3(x, 0, .62), .16, .34, 6, Color("3b5aa0"), .17)

# a closed shop: kepenk down over window and door, KİRALIK on it
static func _closed(kiralik: bool) -> Kit.Mesher:
	var m := Kit.mesher()
	var stone := Color("cfc8b8")
	m.box(Vector3(0, .12, .06), Vector3(W, .24, .12), stone)
	for x in [-W * .5 + .06, W * .5 - .06]: m.box(Vector3(x, 1.2, .07), Vector3(.12, 2.4, .14), Color("8f96a4"))
	for k in 3:                                                         # the shutter, three tiles wide
		var a := -W * .5 + .12 + k * (W - .24) / 3.0; var b := a + (W - .24) / 3.0
		m.quad(Vector3(a, .24, .06), Vector3(b, .24, .06), Vector3(b, 2.3, .06), Vector3(a, 2.3, .06), "dressing_kepenk")
	m.box(Vector3(0, 2.4, .13), Vector3(W, .24, .26), {"side": "dressing_kepenk", "top": Color("b4b9c2")})
	m.box(Vector3(0, 2.98, .12), Vector3(W - .1, .6, .1), Color("c9ced6"))    # an empty sign board
	if kiralik:
		var asp := D.dressing_aspect("dressing_kiralik")
		m.board(Vector3(.3, 1.45, .08), .42 * asp, .42, "dressing_kiralik")
	return m
