# GRIT (8.12 · SANAT): lived-in street corners, PS1 style. Clean flat mid-tone shapes, never dark noise.
#   grit_ground   on the sidewalk corners and kerbs: dried puddle rings, old stains, crack webs, gum spots,
#                 cigarette butts (most of them where the benches stand), worn yellow kerb paint
#   grit_wall     on side / back walls and shop-less street walls: half torn posters (paper scraps + glue marks),
#                 small marker tags (Sehir.graffiti words, readable with E · OKU) and sticker clusters
#   grit_pole     stickers on the lamp posts, at hand height
# Denser downtown and round Old Soul, lighter in Midtown (Midtown.has), none on the grass. Decals and flush boards:
# no colliders, nothing she can trip on.
extends RefCounted

const D := preload("res://scripts/kinds/40_dressing.gd")
const OLD_SOUL := Vector2(-20, -51)
const TAGS := [["umut", "4a6fb0"], ["hayat", "b0445e"], ["gulumse", "3f8a5a"]]
const STICK := ["e8c84a", "e46a8a", "6ab8d8", "f2f0e8", "8ad070"]

static func register() -> void:
	Props.register("grit_ground", {
		"build": _ground_meshes, "place": _ground_spots,
		"decal": true, "lift": .046, "free": true, "free_r": .2, "free_h": .7,
		"dist": 50.0, "density": [1.0, .8, .6], "regions": ["downtown", "park", "beach", "westbank"]})
	Props.register("grit_wall", {
		"build": _wall_meshes, "place": _wall_spots,
		"r": .4, "dist": 50.0, "density": [1.0, .85, .7], "regions": D.REGIONS,
		"overlap": false, "free_off": .25, "free_r": .2, "free_h": 1.5})
	Props.register("grit_pole", {
		"build": _pole_meshes, "place": _pole_spots,
		"r": .2, "dist": 50.0, "density": [1.0, .9, .8], "regions": ["downtown", "park", "beach", "westbank"],
		"free": false, "clear": false, "overlap": false})

# how gritty this spot is: 1 downtown, 1.5 round Old Soul, .4 in leafy Midtown
static func weight(p: Vector2) -> float:
	if p.distance_to(OLD_SOUL) < 45.0: return 1.5
	if Midtown.has(p.x, p.y): return .4
	return 1.0

# ---------------------------------------------------------------- tiles (clean pixels, mid tones)
static func _tiles() -> void:
	if Kit.has_tile("grit_stain"): return
	var clear := Color(0, 0, 0, 0)
	Kit.tile("grit_stain", 16, 16, func(i: Image):               # an old spill: two soft-edged flat tones
		i.fill(clear)
		Kit.p_circle(i, 7, 8, 5.5, Color("9c968c")); Kit.p_circle(i, 10, 6, 3.5, Color("9c968c"))
		Kit.p_circle(i, 7.5, 8.5, 3.2, Color("918b82")))
	Kit.tile("grit_ring", 16, 16, func(i: Image):                # a dried puddle: a pale ring, the middle clean
		i.fill(clear)
		Kit.p_circle(i, 8, 8, 7, Color("a8a298")); Kit.p_circle(i, 8, 8, 5.6, clear)
		Kit.p_circle(i, 4, 9, 1.4, Color("a8a298")))
	Kit.tile("grit_web", 16, 16, func(i: Image):                 # a crack web round a sunken paver
		i.fill(clear)
		var c := Color("7f8188")
		for p in [[8, 8], [9, 7], [10, 6], [11, 5], [13, 4], [7, 9], [6, 10], [5, 10], [3, 11], [1, 12], [8, 9], [8, 10],
				[9, 11], [9, 12], [10, 14], [7, 7], [6, 6], [6, 5], [5, 3], [9, 8], [10, 9], [12, 9], [14, 10]]:
			i.set_pixel(p[0], p[1], c))
	Kit.tile("grit_torn", 16, 16, func(i: Image):                # a torn paper scrap: jagged bottom edge
		i.fill(Color(1, 1, 1))
		for x in 16:
			var cut := 10 + int(abs(sin(x * 1.7)) * 5.0)
			for y in range(cut, 16): i.set_pixel(x, y, clear)
		Kit.p_rect(i, 2, 3, 10, 1, Color(.82, .82, .82)); Kit.p_rect(i, 2, 6, 7, 1, Color(.82, .82, .82)))
	Kit.tile("grit_glue", 16, 8, func(i: Image):                 # pale glue marks where a poster was ripped off
		i.fill(clear)
		for k in 5: Kit.p_rect(i, 1 + k * 3, 1 + (k % 2) * 3, 2, 3, Color(1, 1, 1)))
	for T in TAGS: Kit.text_tile(Sehir.sign(T[0]), {"px": 12, "fg": Color(T[1]), "pad": 1})

# ---------------------------------------------------------------- ground
enum { STAIN, RING, WEB, GUM, BUTTS, KERB }

static func _ground_meshes() -> Array:
	_tiles()
	var out := []
	var y := 0.0
	var m := Kit.mesher(); m.layer = "cut"; m.decal(Vector3(0, y, 0), 1.1, 1.0, "grit_stain"); out.append(m.commit())
	m = Kit.mesher(); m.layer = "cut"; m.decal(Vector3(0, y, 0), 1.3, 1.3, "grit_ring"); out.append(m.commit())
	m = Kit.mesher(); m.layer = "cut"; m.decal(Vector3(0, y, 0), 1.0, 1.0, "grit_web"); out.append(m.commit())
	m = Kit.mesher()                                                  # gum: pale flat dots, a few centimetres each
	for g in [[0, 0], [.3, .1], [-.25, .2], [.1, -.35], [-.4, -.2], [.45, -.3], [-.05, .45]]:
		m.decal(Vector3(g[0], y, g[1]), .055, .055, Color("b4afa6"))
	out.append(m.commit())
	m = Kit.mesher()                                                  # butts: cream filters + white paper, flicked about
	for b in [[0, 0, 0], [.18, .12, 1], [-.14, .2, 0], [.3, -.1, 1], [-.22, -.15, 1], [.05, .32, 0]]:
		var mm := Kit.mesher()
		mm.decal(Vector3(-.025, 0, 0), .035, .024, Color("d8a860"))
		mm.decal(Vector3(.018, 0, 0), .05, .022, Color("eeebe2"))
		mm.move(Vector3(b[0], y, b[1]), float(b[2]) * .9 + b[0] * 3.0)
		m.add(mm)
	out.append(m.commit())
	m = Kit.mesher()                                                  # worn yellow kerb paint: chips with gaps
	for k in 7:
		var w := .18 + .12 * float((k * 5) % 3)
		m.decal(Vector3(-1.2 + k * .4, y, 0), w, .16, Color("cdb46a"))
	out.append(m.commit())
	return out

static func _ground_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in CityMap.corner_slots(rect, 2.2):
		var p: Vector2 = s["pos"]
		if s["surf"] == CityMap.GRASS: continue
		var w := weight(p); var r := CityMap.roll(p.x, p.y, "grit_corner")
		if r > .55 * w: continue
		var k := int(CityMap.roll(p.y, p.x, "grit_ck") * 5.0)         # STAIN..BUTTS
		var q := p + Vector2(CityMap.roll(p.x, 1.0, "grit_jx") - .5, CityMap.roll(1.0, p.y, "grit_jz") - .5) * 1.2
		out.append(Props.at(q, CityMap.roll(p.x, p.y, "grit_yaw") * TAU, k))
	for s in CityMap.curb_slots(rect, 6.0, 1.5, 6.0, true):            # the benches' row: butts, gum, a stain
		var p: Vector2 = s["pos"]
		if s["surf"] != CityMap.SIDEWALK and s["surf"] != CityMap.PLAZA: continue
		var w := weight(p); var r := CityMap.roll(p.x, p.y, "grit_row")
		if r > .22 * w: continue
		var k: int = [BUTTS, BUTTS, GUM, STAIN, WEB][int(CityMap.roll(p.y, p.x, "grit_rk") * 5.0)]
		out.append(Props.at(p - (s["out"] as Vector2) * .8, CityMap.roll(p.x, p.y, "grit_ry") * TAU, k))
	for s in CityMap.curb_slots(rect, 9.0, .3, 4.0):                   # worn paint right on the kerb edge
		var p: Vector2 = s["pos"]
		if s["surf"] != CityMap.SIDEWALK or not CityMap.has_traffic(p.x + s["out"].x * 3.0, p.y + s["out"].y * 3.0): continue
		if CityMap.roll(p.x, p.y, "grit_kerb") > .3 * weight(p): continue
		out.append(Props.at(p, s["yaw"], KERB))
	return out

# ---------------------------------------------------------------- walls
enum { TORN, TORN2, TAG0, TAG1, TAG2, STICKERS }

static func _wall_meshes() -> Array:
	_tiles()
	var out := []
	out.append(_torn(0).commit()); out.append(_torn(1).commit())
	for T in TAGS:
		var m := Kit.mesher(); m.shade = false; m.layer = "cut"
		var t := Kit.text_tile(Sehir.sign(T[0]), {"px": 12, "fg": Color(T[1]), "pad": 1})
		var px := Kit.text_image(Sehir.sign(T[0]), {"px": 12, "fg": Color(T[1]), "pad": 1}).get_size()
		px = Vector2i(ceili(px.x / float(Kit.CELL)), ceili(px.y / float(Kit.CELL))) * Kit.CELL   # the tile's real size: letters keep their shape
		var h := .46; var w := h * px.x / px.y
		m.board(Vector3(0, .5, .01), w, h, t)                              # low on the wall, under the window sills
		m.layer = "solid"
		m.board(Vector3(w * .5 - .12, .27, .009), .34, .03, Color(T[1]))   # the marker's flick under it
		out.append(m.commit())
	var s := Kit.mesher(); s.shade = false
	for k in 6:
		var c := Color(STICK[k % STICK.size()])
		var sz := .07 + .03 * float(k % 3)
		s.board(Vector3(-.15 + (k % 3) * .14, 1.35 + (k / 3) * .16 + (k % 2) * .03, .008 + k * .001), sz, sz * .8, c)
	out.append(s.commit())
	return out

# what's left of a poster someone ripped down: two scraps (faded colours), the glue marks of a third
static func _torn(v: int) -> Kit.Mesher:
	var m := Kit.mesher(); m.shade = false; m.layer = "cut"
	var a := Color("e8d8b8") if v == 0 else Color("d8e4ec")
	var b := Color("e8b0a8") if v == 0 else Color("efe08a")
	m.board(Vector3(-.12, 1.62, .008), .42, .42, ["grit_torn", a])
	m.board(Vector3(.2, 1.4, .011), .3, .3, ["grit_torn", b])
	m.board(Vector3(.0, 1.12, .009), .4, .2, ["grit_glue", Color("cfc9bb")])
	return m

static func _wall_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in CityMap.wall_slots(rect, 3.2, .015, 1.2):
		if s["surf"] == CityMap.GRASS: continue
		var b: Dictionary = CityMap.buildings[s["b"]]
		if b["house"] or float(b["h"]) < 3.5: continue
		var p: Vector2 = s["pos"]; var o: Vector2 = s["out"]
		if D.dressing_streetside(s) and (D.dressing_is_shop_slot(s) or D.dressing_shop_near(b, s["face"], p, 2.4)): continue
		var r := CityMap.roll(p.x, p.y, "grit_wall")
		if r > .16 * weight(p): continue
		var k := int(CityMap.roll(p.y, p.x, "grit_wk") * 6.0)
		var g := CityMap.terrain_y(p.x, p.y)
		var w := D.dressing_wall_at(p, o, g + 1.3, .3)
		if w == Vector2.INF: continue
		var q := w + o * .015
		var a := Props.at(Vector3(q.x, g, q.y), s["yaw"], k)
		if k >= TAG0 and k <= TAG2:
			var id: String = TAGS[k - TAG0][0]
			a["read"] = [id, Sehir.sign(id)]
		out.append(a)
	return out

# ---------------------------------------------------------------- lamp posts (7.2's pole: 5 sides, r ~.11 at hand height)
static func _pole_meshes() -> Array:
	var out := []
	for v in 3:
		var m := Kit.mesher(); m.shade = false
		for k in 2 + v:
			var face := float((k * 2 + v) % 5)
			var th := deg_to_rad(36.0 + 72.0 * face)
			var dir := Vector3(sin(th), 0, cos(th))
			var c := Color(STICK[(k + v * 2) % STICK.size()])
			var mm := Kit.mesher(); mm.shade = false
			mm.board(Vector3(0, 0, 0), .075, .06 + .02 * (k % 2), c)
			mm.move(dir * .098 + Vector3(0, 1.25 + .17 * k, 0), th)
			m.add(mm)
		out.append(m.commit())
	return out

static func _pole_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for lp: Vector2 in CityMap.lamp_posts:
		if not rect.has_point(lp): continue
		if CityMap.roll(lp.x, lp.y, "grit_pole") > .5 * weight(lp): continue
		out.append(Props.at(lp, 0.0, int(CityMap.roll(lp.y, lp.x, "grit_pv") * 3.0)))
	return out
