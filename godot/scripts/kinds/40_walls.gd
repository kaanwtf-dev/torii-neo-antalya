# BUILDING DRESSING (8.3), part 5 of 5: what's ON the walls (see 40_dressing.gd for the family).
# Paper posters pasted at eye height (KAYIP KEDİ with a cat drawing, İNDİRİM, SATILIK, İLAN), a big faded painted ad
# high on a blank side wall (DONDURMA, GAZETE, PANSİYON), and graffiti words from Sehir.graffiti in clean bubble
# letters (ÖZGÜRLÜK, UMUT, HAYAT GÜZEL ...). Every word is readable: 📖 E · OKU. Side and back walls, and the stretches
# of street wall with no shop.
extends RefCounted

const D := preload("res://scripts/kinds/40_dressing.gd")

# [sehir id, paper, ink, picture]
const POSTERS := [["kayip", "f4f1e6", "c8282a", "cat"], ["indirim", "f2d53c", "c8282a", "pct"], ["satilik", "f4f1e6", "2f5fb0", "house"], ["ilan", "eef4f8", "2b3a55", "lines"]]
const ADS := [["dondurma", "f1c3d0", "b0445e"], ["gazete", "e8e2d2", "4a5a78"], ["pansiyon", "cfe6e0", "3a7a6a"]]
const SPRAY := [["e04a8a", "ffffff"], ["3aa0d8", "ffffff"], ["f2c53d", "4a3a8a"], ["6ac06a", "ffffff"], ["e8803a", "ffffff"], ["b05ad0", "ffffff"]]

static func register() -> void:
	Props.register("dressing_wallart", {
		"build": _meshes, "place": _spots,
		"r": .5, "dist": 90.0, "density": [1.0, .85, .7], "regions": D.REGIONS,
		"overlap": false,                                   # flush paint and paper: under any bin or bench
		"free_off": .25, "free_r": .2, "free_h": 1.5})      # the wall itself must be there, nothing stuck in front

static func _gcount() -> int: return (Sehir.data().get("graffiti", []) as Array).size()

static func _spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	var ng := mini(_gcount(), SPRAY.size())
	for s in CityMap.wall_slots(rect, 2.8, .015, 1.0):
		if s["surf"] == CityMap.GRASS: continue
		var b: Dictionary = CityMap.buildings[s["b"]]
		if D.dressing_skip(b) or float(b["h"]) < 4.0: continue
		var p: Vector2 = s["pos"]; var o: Vector2 = s["out"]
		var street := D.dressing_streetside(s)
		if street and (D.dressing_is_shop_slot(s) or D.dressing_shop_near(b, s["face"], p, 2.6)): continue
		var g := CityMap.terrain_y(p.x, p.y)
		var r := CityMap.roll(p.x, p.y, "dressing_wall")
		var v := -1; var y := g; var rd := []
		if r < .1:
			var k := int(CityMap.roll(p.y, p.x, "dressing_post") * POSTERS.size())
			v = k; rd = [POSTERS[k][0], Sehir.sign(POSTERS[k][0])]
		elif r < .17 and ng > 0:
			var k := int(CityMap.roll(p.y, p.x, "dressing_graf") * ng)
			var gw := Sehir.graffiti(k)
			v = POSTERS.size() + k; rd = [str(gw.get("id", "")), Sehir.sign(str(gw.get("id", "")))]
		elif r < .2 and not street and float(b["h"]) >= 8.5 and float(s["w"]) >= 6.0:
			var k := int(CityMap.roll(p.y, p.x, "dressing_ad") * ADS.size())
			v = POSTERS.size() + SPRAY.size() + k; y = g + 4.2; rd = [ADS[k][0], Sehir.sign(ADS[k][0])]
		if v < 0: continue
		var w := D.dressing_wall_at(p, o, y + 1.0, .3)
		if w == Vector2.INF: continue
		var q := w + o * .015
		var a := Props.at(Vector3(q.x, y, q.y), s["yaw"], v)
		if rd.size() == 2 and rd[0] != "": a["read"] = rd
		out.append(a)
	return out

static func _tiles() -> void:
	Kit.tile("dressing_pic_cat", 16, 16, func(i: Image):                 # a black-and-white cat photo
		i.fill(Color("e8e4d8")); Kit.p_frame(i, Color("b8b4a8"))
		Kit.p_circle(i, 8, 10, 4.5, Color("5a5a62")); Kit.p_circle(i, 8, 6, 3.2, Color("5a5a62"))
		i.set_pixel(5, 3, Color("5a5a62")); i.set_pixel(11, 3, Color("5a5a62")); i.set_pixel(5, 2, Color("5a5a62")); i.set_pixel(11, 2, Color("5a5a62"))
		i.set_pixel(7, 6, Color("d8e070")); i.set_pixel(9, 6, Color("d8e070")))
	Kit.tile("dressing_pic_pct", 16, 16, func(i: Image):                 # a big % sign
		i.fill(Color("f2d53c"))
		Kit.p_circle(i, 4.5, 4.5, 2.5, Color("c8282a")); Kit.p_circle(i, 11.5, 11.5, 2.5, Color("c8282a"))
		for k in 12: Kit.p_rect(i, 2 + k, 13 - k, 2, 2, Color("c8282a")))
	Kit.tile("dressing_pic_house", 16, 16, func(i: Image):
		i.fill(Color("f4f1e6"))
		for k in 6: Kit.p_rect(i, 8 - k - 1, 2 + k, (k + 1) * 2, 1, Color("2f5fb0"))
		Kit.p_rect(i, 3, 8, 10, 6, Color("2f5fb0")); Kit.p_rect(i, 7, 10, 3, 4, Color("f4f1e6")))
	Kit.tile("dressing_pic_lines", 16, 16, func(i: Image):               # a notice: lines of small print, tear-off tabs
		i.fill(Color("eef4f8"))
		for k in 4: Kit.p_rect(i, 2, 2 + k * 3, 12 - (k % 2) * 3, 1, Color("8a98b0"))
		for k in 5: Kit.p_rect(i, 1 + k * 3, 14, 2, 2, Color("c8d2de")))
	for P in POSTERS: D.dressing_text("dressing_pw_" + P[0], Sehir.sign(P[0]), Color(P[1]), Color(P[2]))
	var gs: Array = Sehir.data().get("graffiti", [])
	for k in mini(gs.size(), SPRAY.size()):
		var gw := Sehir.graffiti(k)
		D.dressing_text("dressing_gr%d" % k, Sehir.sign(str(gw.get("id", ""))), Color(0, 0, 0, 0), Color(SPRAY[k][0]), 16, Color(SPRAY[k][1]))
	for A in ADS:
		var bg := Color(A[1]); var fg := Color(A[2]).lerp(bg, .3)                # faded: the paint has gone pale
		D.dressing_text("dressing_ad_" + A[0], Sehir.sign(A[0]), bg, fg, 16, Color(0, 0, 0, 0), fg.lerp(bg, .4))

static func _meshes() -> Array:
	_tiles()
	var out := []
	for P in POSTERS: out.append(_poster(P).commit())
	for k in SPRAY.size(): out.append(_graffiti(k).commit())
	for A in ADS: out.append(_ad(A).commit())
	return D.dressing_tris("wallart", out)

# a sheet of paper at eye height, a second one half torn behind it, the word over a picture
static func _poster(P: Array) -> Kit.Mesher:
	var m := Kit.mesher()
	m.shade = false
	var paper := Color(P[1])
	m.board(Vector3(-.12, 1.55, .006), .62, .8, paper.darkened(.12))                  # an older sheet under it
	m.board(Vector3(.05, 1.5, .012), .6, .84, paper)
	var t: String = "dressing_pw_" + P[0]
	var tw := .56; var th := tw / D.dressing_aspect(t)
	if th > .22: th = .22; tw = th * D.dressing_aspect(t)
	m.board(Vector3(.05, 1.8, .016), tw, th, t)
	m.board(Vector3(.05, 1.38, .016), .44, .44, "dressing_pic_" + P[3])
	return m

# bubble letters sprayed on the wall, about 1.3 m long, a drip or two under them
static func _graffiti(k: int) -> Kit.Mesher:
	var m := Kit.mesher()
	m.shade = false
	m.layer = "cut"
	var t := "dressing_gr%d" % k
	var asp := D.dressing_aspect(t)
	var h := clampf(2.4 / asp, .4, .62); var w := h * asp
	m.board(Vector3(0, 1.05, .01), w, h, t)
	m.layer = "solid"
	var c := Color(SPRAY[k][0])
	for x in [-.2, .25]: m.board(Vector3(x * w, 1.05 - h * .5 - .06, .009), .025, .14, c)
	return m

# an old painted advert, 3.4 m wide, high on a side wall: a faded panel with a border and the word
static func _ad(A: Array) -> Kit.Mesher:
	var m := Kit.mesher()
	m.shade = false
	var bg := Color(A[1])
	m.board(Vector3(0, 1.0, .006), 3.6, 1.7, bg.lerp(Color("d8d2c4"), .35))
	m.board(Vector3(0, 1.0, .01), 3.3, 1.45, bg)
	var t: String = "dressing_ad_" + A[0]
	var w := 3.0; var h := w / D.dressing_aspect(t)
	if h > .9: h = .9; w = h * D.dressing_aspect(t)
	m.board(Vector3(0, 1.08, .014), w, h, t)
	return m
