# NATURE (8.3, builder 50_): the green things of Neo Antalya. See godot/CITY_KIT.md (+ TURKCE.md for the words).
#   nature_palm     date palms + fan palms: the z = 0 avenue, x = 0 and the coast road (x = 80), the promenade, the
#                   river's east bank, the capitol garden
#   nature_plane    big plane trees (çınar) in the squares (bazaar, arena), the park and the West Bank plots
#   nature_orange   orange trees (portakal ağacı, white-washed trunks like Antalya's streets): side streets, courtyards,
#                   the parks, the suburb gardens
#   nature_bush     bushes, oleander (pink / white) and hedges: the park edges, the capitol garden, the river bank
#   nature_bed      flower beds (tulips, roses, mixed) in the parks
#   nature_bougain  bougainvillea climbing a few side walls (never the shop fronts: the dressing builder's walls)
#   nature_grass    grass tufts in the parks (walk-through)
#   nature_wild     tufts, wildflowers and pebbles on the hills, the West Bank and the suburbs (walk-through)
#   nature_rock     rocks on the hills and at the river's edges (she bumps into the big ones)
# The things she meets teach their word now and then (Sehir "meet" spots: palmiye, portakal ağacı, çınar, çalı, çiçek,
# lale, gül, begonvil, çimen, papatya, kaya, taş). Helpers other nature files use: nature_lamp_near, nature_blob,
# nature_tube.
extends RefCounted

const AVE_Z := [0.0]                    # palm avenues running east-west (z of the street's centre line)
const AVE_X := [0.0, 80.0]              # ... and north-south (80 = the coast road)
const ORANGE_Z := [-120.0, 40.0, 120.0] # side streets lined with orange trees
const ORANGE_X := [-80.0]
const PARK := Vector2(20, -60)          # the park (29 x 29 m of grass)
const CAPITOL := Vector2(-60, 60)       # the capitol garden
const PLANES := [Vector2(31, -72), Vector2(9, -48),                                   # park
	Vector2(-150.5, 70.5), Vector2(-129.5, 49.5), Vector2(-129.5, 70.5),             # bazaar
	Vector2(-170.5, -29.5), Vector2(-170.5, -10.5),                                  # arena
	Vector2(-256, -140), Vector2(-256, -60), Vector2(-256, 20), Vector2(-256, 100)]   # West Bank plots
const LEAF := Color("4f8a34")

# 8.4: 41_'s house lots (Midtown's + the quiet ones elsewhere) and 42_'s brick sites + patios: no courtyard tree in them
static func _built(p: Vector2) -> bool:
	for l in load("res://scripts/kinds/41_victorian.gd")._all():
		if (l["rect"] as Rect2).grow(1.5).has_point(p): return true
	for s in load("res://scripts/kinds/42_brick.gd").sites():
		if (s["foot"] as Rect2).merge(s["patio"]).grow(1.5).has_point(p): return true
	return false

static var _lamps := {}                 # Vector2i (10 m) -> Array of lamp posts (Vector2); plain data, kept across reloads

static func register() -> void:
	Props.register("nature_palm", {
		"build": _palm_meshes, "place": _palm_spots,
		"r": .6, "free_r": .3, "free_h": 3.0, "wall": 1.9, "dist": 90.0, "density": [1.0, .85, .65],
		"regions": ["downtown", "beach", "park", "riverside"],
		"collider": {"cyl": Vector2(.28, 3.0)}})
	Props.register("nature_plane", {
		"build": _plane_meshes, "place": _plane_spots,
		"r": 1.3, "free_r": .5, "free_h": 3.0, "dist": 90.0, "density": 1.0,
		"regions": ["downtown", "park", "westbank"],
		"collider": {"cyl": Vector2(.42, 3.0)}})
	Props.register("nature_orange", {
		"build": _orange_meshes, "place": _orange_spots,
		"r": .9, "free_r": .8, "free_h": 2.2, "wall": 1.1, "dist": 90.0, "density": [1.0, .8, .6],
		"regions": ["downtown", "park", "suburbs", "westbank"],
		"collider": {"cyl": Vector2(.14, 1.6)}})
	Props.register("nature_bush", {"solid": true,
		"build": _bush_meshes, "place": _bush_spots,
		"r": .7, "free_r": .45, "free_h": 1.0, "dist": 90.0, "density": [1.0, .8, .6],
		"regions": ["park", "riverside"]})
	Props.register("nature_bed", {"solid": true,
		"build": _bed_meshes, "place": _bed_spots,
		"r": 1.3, "free_r": .8, "free_h": .8, "dist": 90.0, "density": 1.0, "regions": ["park"]})
	Props.register("nature_bougain", {
		"build": _bougain_meshes, "place": _bougain_spots,
		"r": .8, "free_off": .5, "free_r": .55, "free_h": 2.6, "dist": 90.0, "density": [1.0, .8, .6],
		"regions": ["downtown", "suburbs", "westbank"]})
	Props.register("nature_grass", {
		"build": _grass_meshes, "place": _grass_spots,
		"r": .25, "free": false, "overlap": false, "dist": 50.0, "density": [1.0, .75, .5], "regions": ["park"]})
	Props.register("nature_wild", {
		"build": _wild_meshes, "place": _wild_spots,
		"r": .25, "free": false, "overlap": false, "dist": 50.0, "density": [1.0, .7, .45],
		"regions": ["hill", "westbank", "suburbs"]})
	Props.register("nature_rock", {
		"build": _rock_meshes, "place": _rock_spots,
		"r": .7, "free_r": .5, "free_h": 1.0, "dist": 90.0, "density": 1.0,
		"regions": ["hill", "riverside"],
		"collider": {"cyl": Vector2(.55, .7)}})

# ================================================================ helpers (the other nature files use these too)
# a lamp post within d metres of p? (trees stay out of the lamp light)
static func nature_lamp_near(p: Vector2, d: float) -> bool:
	if _lamps.is_empty():
		CityMap.ensure()
		for lp in CityMap.lamp_posts:
			var k := Vector2i(floori(lp.x / 10.0), floori(lp.y / 10.0))
			if not _lamps.has(k): _lamps[k] = []
			(_lamps[k] as Array).append(lp)
		if _lamps.is_empty(): _lamps[Vector2i(999999, 999999)] = []
	var c := Vector2i(floori(p.x / 10.0), floori(p.y / 10.0)); var n := int(ceil(d / 10.0))
	for gx in range(c.x - n, c.x + n + 1):
		for gz in range(c.y - n, c.y + n + 1):
			for lp in _lamps.get(Vector2i(gx, gz), []):
				if (lp as Vector2).distance_squared_to(p) < d * d: return true
	return false

# a placement she "meets" now and then (share of the spots, stable): it teaches `id` when she walks by (TURKCE.md)
static func nature_meet(a: Dictionary, id: String, share := .3) -> Dictionary:
	var p = a["pos"]
	var x: float = p.x; var z: float = p.z if p is Vector3 else p.y
	if CityMap.roll(x, z, "meet_" + id) < share: a["read"] = [id, "", "meet"]
	return a

# a tube through points (rings stay level: fine for trunks that lean a little); skin's tile repeats once per segment
static func nature_tube(m: Kit.Mesher, pts: Array, radii: Array, sides: int, skin) -> void:
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]; var b: Vector3 = pts[i + 1]; var ra: float = radii[i]; var rb: float = radii[i + 1]
		for k in sides:
			var a0 := TAU * k / sides; var a1 := TAU * (k + 1) / sides
			var d0 := Vector3(sin(a0), 0, cos(a0)); var d1 := Vector3(sin(a1), 0, cos(a1))
			m.quad(a + d0 * ra, a + d1 * ra, b + d1 * rb, b + d0 * rb, skin, Rect2(k / float(sides), 0, 1.0 / sides, 1))

# a round low-poly canopy / bush: a flared skirt, a belly and a cone cap (closed underneath)
static func nature_blob(m: Kit.Mesher, c: Vector3, r: float, h: float, sides: int, skin) -> void:
	m.cyl(c, r * .62, h * .32, sides, {"side": skin, "top": null, "bottom": skin}, r, true)
	m.cyl(c + Vector3(0, h * .32, 0), r, h * .33, sides, {"side": skin, "top": null}, r * .8)
	m.cone(c + Vector3(0, h * .65, 0), r * .8, h * .35, sides, skin)

static func _w(i: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < i.get_width() and y < i.get_height(): i.set_pixel(x, y, c)

# ================================================================ tiles (clean flat pixels, mid tones)
static func _tiles() -> void:
	Kit.tile("nature_palm_bark", 8, 16, func(i: Image): _p_bark(i))
	Kit.tile("nature_frond", 32, 8, func(i: Image): _p_frond(i))
	Kit.tile("nature_fan", 16, 16, func(i: Image): _p_fan(i))
	Kit.tile("nature_skirt", 8, 16, func(i: Image): _p_skirt(i))
	Kit.tile("nature_leaf", 16, 16, func(i: Image): _p_leaf(i, Color("4f8a34"), Color("68a443"), Color("3f7330")))
	Kit.tile("nature_orange_leaf", 16, 16, func(i: Image): _p_orange_leaf(i))
	Kit.tile("nature_plane_leaf", 16, 16, func(i: Image): _p_leaf(i, Color("5c9a3c"), Color("7cb54e"), Color("487f31")))
	Kit.tile("nature_plane_bark", 16, 16, func(i: Image): _p_plane_bark(i))
	Kit.tile("nature_trunk_white", 8, 16, func(i: Image): _p_trunk_white(i))
	Kit.tile("nature_oleander", 16, 16, func(i: Image): _p_oleander(i))
	Kit.tile("nature_bougain", 16, 16, func(i: Image): _p_bougain(i))
	Kit.tile("nature_tuft", 16, 8, func(i: Image): _p_tuft(i, false))
	Kit.tile("nature_tuft_flower", 16, 8, func(i: Image): _p_tuft(i, true))
	Kit.tile("nature_flowers", 16, 8, func(i: Image): _p_flowers(i))
	Kit.tile("nature_rock", 16, 16, func(i: Image): _p_rock(i))

static func _p_bark(i: Image) -> void:
	i.fill(Color("9c7b55"))
	for y in range(1, 16, 3): Kit.p_rect(i, 0, y, 8, 1, Color("84664a"))
	for y in range(0, 16, 6):
		Kit.p_rect(i, 1, y + 2, 2, 1, Color("b8996f")); Kit.p_rect(i, 5, y + 5, 2, 1, Color("b8996f"))

# a frond lying along x (base at x 0, tip at x 31), the rib on rows 3-4, saw-toothed leaflets out to both edges
static func _p_frond(i: Image) -> void:
	var dk := Color("467f30"); var md := Color("5f9a3b"); var lt := Color("80b851")
	for x in 32:
		var t := x / 31.0
		var reach := int(round(3.4 - t * 2.2)) - (x % 2)          # leaflets shorten towards the tip; every other one shorter
		Kit.p_rect(i, x, 3, 1, 2, Color("7a6338") if x < 5 else Color("8fae55"))
		if x < 3: continue
		for k in maxi(reach, 0):
			_w(i, x, 2 - k, dk if k < reach - 1 else md)
			_w(i, x, 5 + k, md if k < reach - 1 else lt)

# a fan leaf: half a disc of radiating segments, its stalk at the bottom middle, ragged tips
static func _p_fan(i: Image) -> void:
	var dk := Color("4d8a36"); var md := Color("66a444"); var st := Color("7a6338")
	for y in 16:
		for x in 16:
			var dx := x + .5 - 8.0; var dy := 15.5 - (y + .5)
			if dy < 0.0: continue
			var d := Vector2(dx, dy).length(); var a := atan2(dy, dx)
			var seg := int(a / (PI / 9.0)); var fine := int(a / (PI / 18.0))
			var edge := 7.8 - (1.6 if fine % 2 == 1 else 0.0)
			if d > edge: continue
			i.set_pixel(x, y, st if d < 1.8 else (dk if seg % 2 == 0 else md))

static func _p_skirt(i: Image) -> void:
	i.fill(Color("a58c5c"))
	for x in range(0, 8, 2): Kit.p_rect(i, x, 0, 1, 16, Color("8e7749"))
	for x in range(1, 8, 3): Kit.p_rect(i, x, 13 + (x % 2), 1, 3, Color("7d6a44"))

static func _p_leaf(i: Image, base: Color, light: Color, dark: Color) -> void:
	i.fill(base)
	for k in 6:                                                     # a few leaf shapes, always the same
		var x := (k * 5 + 2) % 14; var y := (k * 7 + 1) % 13
		Kit.p_rect(i, x, y, 2, 1, light); Kit.p_rect(i, x + 1, y + 1, 2, 1, light)
	for k in 4:
		var x := (k * 9 + 6) % 14; var y := (k * 5 + 8) % 14
		Kit.p_rect(i, x, y, 2, 1, dark)

static func _p_orange_leaf(i: Image) -> void:
	_p_leaf(i, Color("3f7d36"), Color("5a9a42"), Color("356b2e"))
	for p in [Vector2i(2, 3), Vector2i(9, 1), Vector2i(12, 8), Vector2i(5, 10), Vector2i(10, 13), Vector2i(1, 13)]:
		Kit.p_rect(i, p.x, p.y, 2, 2, Color("f08c1e")); _w(i, p.x, p.y, Color("ffb24a"))

static func _p_plane_bark(i: Image) -> void:
	i.fill(Color("a9a079"))
	for r in [Rect2i(1, 1, 5, 4), Rect2i(9, 3, 5, 5), Rect2i(3, 9, 6, 4), Rect2i(11, 11, 4, 4)]: Kit.p_rect(i, r.position.x, r.position.y, r.size.x, r.size.y, Color("d6cfa9"))
	for r in [Rect2i(7, 0, 2, 3), Rect2i(0, 6, 3, 2), Rect2i(13, 8, 3, 2), Rect2i(6, 13, 3, 3)]: Kit.p_rect(i, r.position.x, r.position.y, r.size.x, r.size.y, Color("8b8a62"))

static func _p_trunk_white(i: Image) -> void:
	i.fill(Color("8a6e55"))
	for y in range(1, 9, 3): Kit.p_rect(i, 0, y, 8, 1, Color("765d47"))
	Kit.p_rect(i, 0, 9, 8, 7, Color("ebe7dc")); Kit.p_rect(i, 0, 9, 8, 1, Color("d9d3c4"))

static func _p_oleander(i: Image) -> void:
	_p_leaf(i, Color("4a8536"), Color("62a046"), Color("3b6e2e"))
	for p in [Vector2i(2, 2), Vector2i(10, 3), Vector2i(6, 7), Vector2i(13, 10), Vector2i(3, 12), Vector2i(9, 13)]:
		Kit.p_rect(i, p.x, p.y, 2, 2, Color("ffffff")); _w(i, p.x + 1, p.y + 1, Color("e8e2e6"))    # white: the vertex colour tints

static func _p_bougain(i: Image) -> void:
	for p in [Vector2i(7, 4), Vector2i(12, 5), Vector2i(3, 8), Vector2i(9, 10), Vector2i(14, 13), Vector2i(5, 14), Vector2i(1, 2)]:
		Kit.p_circle(i, p.x, p.y, 2.2, Color("4f8a34"))
	for p in [Vector2i(3, 3), Vector2i(10, 2), Vector2i(6, 8), Vector2i(13, 9), Vector2i(2, 13), Vector2i(9, 14), Vector2i(14, 1)]:
		Kit.p_circle(i, p.x, p.y, 2.6, Color("d23a8c")); _w(i, p.x, p.y - 1, Color("ee6aae")); _w(i, p.x - 1, p.y, Color("ee6aae"))

static func _p_tuft(i: Image, flowers: bool) -> void:
	var hs := [5, 7, 4, 8, 6, 3, 7, 5, 8, 4, 6, 7, 3, 6, 8, 5]
	for x in 16:
		var h: int = hs[x]
		Kit.p_rect(i, x, 8 - h, 1, h, Color("4f8a34") if x % 2 == 0 else Color("6aa443"))
		_w(i, x, 8 - h, Color("8cc25a"))
	if flowers:
		for k in [[1, Color("d8402e")], [6, Color("f2c94c")], [9, Color("f4f1e6")], [14, Color("d8402e")], [11, Color("b98ae0")]]:
			var x: int = k[0]; var y: int = 8 - int(hs[x]) - 1
			Kit.p_rect(i, x - 1, maxi(y, 0), 2, 2, k[1])

# a row of tulips / roses: stems and leaves, heads on top (white heads: the vertex colour picks red, yellow, pink)
static func _p_flowers(i: Image) -> void:
	for x in 16:
		var h: int = 5 + (x * 7) % 3
		Kit.p_rect(i, x, 8 - h + 2, 1, h - 2, Color("4f8a34"))
	for x: int in [1, 4, 7, 10, 13]:
		var h: int = 5 + (x * 7) % 3
		Kit.p_rect(i, x - 1, 8 - h, 3, 2, Color("ffffff")); _w(i, x, 8 - h, Color("f0e6e6"))

static func _p_rock(i: Image) -> void:
	i.fill(Color("9d978b"))
	Kit.p_rect(i, 0, 0, 16, 3, Color("b5afa2")); Kit.p_rect(i, 3, 3, 6, 2, Color("aaa497"))
	Kit.p_rect(i, 9, 7, 5, 1, Color("838074")); Kit.p_rect(i, 2, 11, 6, 1, Color("838074")); Kit.p_rect(i, 12, 12, 1, 3, Color("838074"))

# ================================================================ palms
static func _palm_meshes() -> Array:
	_tiles()
	return [_date_palm(6.6, Vector2(.5, .1), 11, true), _date_palm(4.8, Vector2(.25, -.2), 9, true),
		_fan_palm(10.0, Vector2(.15, .1)), _date_palm(6.0, Vector2(1.3, .3), 10, false)]

# fronds round a crown point: long ones arching out and drooping, a few short ones standing up
static func _fronds(m: Kit.Mesher, top: Vector3, n: int, length: float, seed_: int) -> void:
	var was := m.layer; m.layer = "cut"
	for k in n:
		var a := TAU * k / n + (seed_ % 7) * .37 + (.2 if k % 2 == 0 else -.1)
		var dir := Vector3(sin(a), 0, cos(a)); var side := Vector3(dir.z, 0, -dir.x)
		var up := Vector3.UP
		var lift := .55 if k % 3 == 0 else (.25 if k % 3 == 1 else .05)       # some rise, some lie flat, some droop at once
		var L := length * (.85 if k % 2 == 1 else 1.0)
		var p1 := top + dir * L * .5 + up * (lift * L * .45 + .15)
		var p2 := p1 + dir * L * .5 - up * (L * .45 - lift * L * .2)
		var w0 := .12; var w1 := .42; var w2 := .06
		m.quad(top - side * w0, p1 - side * w1, p1 + side * w1, top + side * w0, "nature_frond", Rect2(0, 0, .5, 1))
		m.quad(p1 - side * w1, p2 - side * w2, p2 + side * w2, p1 + side * w1, "nature_frond", Rect2(.5, 0, .5, 1))
	for k in 3:                                                            # the young fronds in the middle, standing up
		var a := TAU * k / 3.0 + .5
		var dir := Vector3(sin(a), 0, cos(a)); var side := Vector3(dir.z, 0, -dir.x)
		var tip := top + dir * length * .3 + Vector3.UP * length * .45
		m.quad(top - side * .08, tip - side * .05, tip + side * .05, top + side * .08, "nature_frond")
	m.layer = was

static func _date_palm(h: float, lean: Vector2, n: int, dates: bool) -> ArrayMesh:
	var m := Kit.mesher()
	var pts := []; var radii := []
	for s in 5:
		var t := s / 4.0
		pts.append(Vector3(lean.x * t * t, h * t, lean.y * t * t)); radii.append(lerpf(.3, .21, t))
	nature_tube(m, pts, radii, 5, "nature_palm_bark")
	var top: Vector3 = pts[-1]
	m.cyl(top - Vector3(0, .35, 0), .26, .5, 5, Color("7f7a3c"), .17)            # the crown's knob of old leaf bases
	_fronds(m, top + Vector3(0, .1, 0), n, 3.4 if h > 5.5 else 2.8, int(h * 10))
	if dates:
		for k in 3:
			var a := TAU * k / 3.0 + .9
			m.box(top + Vector3(sin(a) * .32, -.42, cos(a) * .32), Vector3(.22, .34, .22), Color("d98a2c"))
	return m.commit()

static func _fan_palm(h: float, lean: Vector2) -> ArrayMesh:
	var m := Kit.mesher()
	var pts := []; var radii := []
	for s in 4:
		var t := s / 3.0
		pts.append(Vector3(lean.x * t * t, h * t, lean.y * t * t)); radii.append(lerpf(.24, .16, t))
	nature_tube(m, pts, radii, 5, ["nature_palm_bark", Color("d9d2c6")])
	var top: Vector3 = pts[-1]
	m.cyl(top - Vector3(0, 2.0, 0), .5, 1.9, 6, "nature_skirt", .34)          # the skirt of dry old leaves
	m.layer = "cut"
	for k in 9:
		var a := TAU * k / 9.0 + .3
		var dir := Vector3(sin(a), 0, cos(a)); var side := Vector3(dir.z, 0, -dir.x)
		var droop := k % 3 == 0
		var u := (dir * (.95 if droop else .55) + Vector3.UP * (-.25 if droop else .85)).normalized()
		var b := top + dir * .35 + Vector3.UP * (.05 if droop else .25)
		m.quad(b - side * .8, b + side * .8, b + side * .8 + u * 1.5, b - side * .8 + u * 1.5, "nature_fan")
	m.layer = "solid"
	return m.commit()

static func _brick_near(p: Vector2) -> bool:
	return load("res://scripts/kinds/42_brick.gd").sites().any(func(s): return (s["foot"] as Rect2).grow(3.6).has_point(p))

static func _palm_spots(rect: Rect2, rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	# the avenues: every 11 m along the kerb, never in a lamp's light or at a corner
	for s in CityMap.curb_slots(rect, 11.0, 1.1, 6.0):
		var o: Vector2 = s["out"]; var p: Vector2 = s["pos"]
		var c := p + o * 5.6                     # the street's centre line
		var on := false
		if absf(o.x) > .5:
			for L in AVE_X: on = on or absf(c.x - L) < .6
		else:
			for L in AVE_Z: on = on or absf(c.y - L) < .6
		if not on or nature_lamp_near(p, 4.5) or Midtown.in_lot(p.x - o.x * 3.0, p.y - o.y * 3.0, 1.5) \
			or (Midtown.has(p.x, p.y) and _brick_near(p)): continue
		var v := 2 if CityMap.roll(p.x, p.y, "nature_fan") < .3 else 0
		out.append(nature_meet(Props.at(p, rng.randf() * TAU, v, rng.randf_range(.9, 1.12)), "palmiye", .25))
	# the promenade: a line of palms along the sea side, every 11 m
	var z := ceilf(rect.position.y / 11.0) * 11.0
	while z < rect.end.y:
		var p := Vector2(97.4, z)
		if rect.has_point(p) and CityMap.surface(p.x, p.y) == CityMap.APRON and z > CityMap.BEACH_Z0 + 4.0 and z < CityMap.BEACH_Z1 - 4.0:
			var v := 2 if CityMap.roll(p.x, p.y, "nature_fan") < .4 else (3 if CityMap.roll(p.x, p.y, "nature_lean") < .25 else 0)
			out.append(nature_meet(Props.at(p, rng.randf() * TAU, v, rng.randf_range(.92, 1.15)), "palmiye", .25))
		z += 11.0
	# the river's east bank: a row of palms, short ones and tall ones
	z = ceilf(rect.position.y / 13.0) * 13.0
	while z < rect.end.y:
		var p := Vector2(-196.6, z)
		if rect.has_point(p) and absf(z) > 16.0 and CityMap.surface(p.x, p.y) == CityMap.BANK and CityMap.roll(p.x, p.y, "nature_rp") < .7:
			out.append(nature_meet(Props.at(p, rng.randf() * TAU, 1 if CityMap.roll(p.x, p.y, "nature_rv") < .5 else 0, rng.randf_range(.9, 1.1)), "palmiye", .25))
		z += 13.0
	# the capitol garden: fan palms at the four corners of the building
	for d in [Vector2(-11, -5.5), Vector2(11, -5.5), Vector2(-11, 7.5), Vector2(11, 7.5)]:
		var p: Vector2 = CAPITOL + d
		if rect.has_point(p): out.append(Props.at(p, rng.randf() * TAU, 2, rng.randf_range(.85, 1.0)))
	return out

# ================================================================ plane trees (çınar)
static func _plane_meshes() -> Array:
	_tiles()
	var out := []
	for v in 2:
		var m := Kit.mesher()
		var s := 1.0 if v == 0 else .82
		nature_tube(m, [Vector3.ZERO, Vector3(.1, 1.6, 0) * s, Vector3(.2, 3.3, .1) * s], [.42 * s, .34 * s, .27 * s], 6, "nature_plane_bark")
		nature_tube(m, [Vector3(.2, 2.9, .1) * s, Vector3(1.4, 4.4, .4) * s], [.16 * s, .09 * s], 4, "nature_plane_bark")
		nature_tube(m, [Vector3(.1, 3.0, 0) * s, Vector3(-1.1, 4.3, -.7) * s], [.15 * s, .08 * s], 4, "nature_plane_bark")
		nature_blob(m, Vector3(.1, 3.9, 0) * s, 2.7 * s, 3.0 * s, 7, "nature_plane_leaf")
		nature_blob(m, Vector3(1.6, 3.6, .7) * s, 1.7 * s, 2.0 * s, 6, "nature_plane_leaf")
		nature_blob(m, Vector3(-1.3, 4.4, -.9) * s, 1.8 * s, 2.2 * s, 6, "nature_plane_leaf")
		out.append(m.commit())
	return out

static func _plane_spots(rect: Rect2, rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for p in PLANES:
		if rect.has_point(p) and not nature_lamp_near(p, 4.0):
			out.append(nature_meet(Props.at(p, rng.randf() * TAU, rng.randi() % 2), "cinar", .6))
	return out

# ================================================================ orange trees
static func _orange_meshes() -> Array:
	_tiles()
	var out := []
	for v in 2:
		var s := 1.0 if v == 0 else 1.22
		var m := Kit.mesher()
		m.cyl(Vector3.ZERO, .11 * s, 1.05 * s, 5, "nature_trunk_white", .09 * s)
		nature_blob(m, Vector3(0, .95 * s, 0), 1.0 * s, 1.55 * s, 6, "nature_orange_leaf")
		for k in 3:                                             # oranges that stick out of the leaves
			var a := TAU * k / 3.0 + .6 + v
			var y := (1.3 + .25 * k) * s
			m.box(Vector3(sin(a) * .98 * s, y, cos(a) * .98 * s), Vector3(.14, .14, .14), Color("f28a1c"))
		out.append(m.commit())
	return out

static func _orange_spots(rect: Rect2, rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	# side streets: every 8 m along the kerb
	for s in CityMap.curb_slots(rect, 8.0, 1.3, 5.0):
		var o: Vector2 = s["out"]; var p: Vector2 = s["pos"]
		var c := p + o * 5.8
		var on := false
		if absf(o.x) > .5:
			for L in ORANGE_X: on = on or absf(c.x - L) < .6
		else:
			for L in ORANGE_Z: on = on or absf(c.y - L) < .6
		if not on or CityMap.roll(p.x, p.y, "nature_os") > .75 or nature_lamp_near(p, 3.5): continue
		if Midtown.canopy_street(p, o): continue                     # 8.4: Midtown's tree tunnels (52_) line that street
		out.append(nature_meet(Props.at(p, rng.randf() * TAU, 0, rng.randf_range(.9, 1.1)), "portakal", .2))
	# courtyards: open pavement inside a block, away from the walls and the kerb walkway
	for b in CityMap.blocks_in(rect):
		if str(b["special"]) != "": continue
		var br: Rect2 = (b["rect"] as Rect2).grow(-5.0)
		for _i in 4:
			var p := Vector2(rng.randf_range(br.position.x, br.end.x), rng.randf_range(br.position.y, br.end.y))
			if not rect.has_point(p) or CityMap.surface(p.x, p.y) != CityMap.SIDEWALK: continue
			if Midtown.in_lot(p.x, p.y, 1.5): continue                   # 8.4: a Midtown house lot (left for the houses)
			if _built(p): continue                                       # 8.4: a Victorian lot off Midtown / a brick café (41_, 42_)
			var wall := CityMap.nearest_wall(p.x, p.y, 4.0)
			if not wall.is_empty() and float(wall["dist"]) < 2.6: continue
			if CityMap.roll(p.x, p.y, "nature_oc") > .55 or nature_lamp_near(p, 3.5): continue
			out.append(nature_meet(Props.at(p, rng.randf() * TAU, rng.randi() % 2, rng.randf_range(.9, 1.1)), "portakal_agaci", .3))
	# the park: a ring round the fountain square
	for k in 12:
		var a := TAU * k / 12.0 + .26
		var p := PARK + Vector2(sin(a), cos(a)) * 10.6
		if p.x > 21.0 and p.y > -58.0: continue      # the playground's corner (50_nature_park)
		if rect.has_point(p): out.append(nature_meet(Props.at(p, rng.randf() * TAU, 1 if k % 3 == 0 else 0), "portakal_agaci", .3))
	# the capitol garden: a row north and a row south of the building
	for zz in [-9.6, 11.2]:
		for k in 5:
			var p: Vector2 = CAPITOL + Vector2(-11.0 + k * 5.5, zz)
			if rect.has_point(p): out.append(nature_meet(Props.at(p, rng.randf() * TAU, 1), "portakal_agaci", .3))
	# the suburbs: a tree in many front gardens
	for b in CityMap.buildings_in(rect):
		if not b["house"]: continue
		var side := 1.0 if CityMap.roll(b["x"], b["z"], "nature_og") < .5 else -1.0
		var p := Vector2(float(b["x"]) + side * (float(b["hw"]) + 2.4), float(b["z"]) + float(b["hd"]) - .8)
		if rect.has_point(p) and CityMap.roll(p.x, p.y, "nature_oh") < .7: out.append(nature_meet(Props.at(p, rng.randf() * TAU, rng.randi() % 2), "portakal_agaci", .3))
	return out

# ================================================================ bushes, oleander, hedges
static func _bush_meshes() -> Array:
	_tiles()
	var a := Kit.mesher(); nature_blob(a, Vector3.ZERO, .62, .95, 6, "nature_leaf")
	nature_blob(a, Vector3(.45, 0, .2), .42, .7, 5, "nature_leaf")
	var b := Kit.mesher(); nature_blob(b, Vector3.ZERO, .7, 1.25, 6, ["nature_oleander", Color("ffffff")])
	b.box(Vector3(.0, 1.12, .0), Vector3(.2, .1, .2), Color("f07ab0"))
	var b2 := Kit.mesher(); nature_blob(b2, Vector3.ZERO, .7, 1.25, 6, "nature_oleander")       # white flowers
	var pink := Kit.mesher(); nature_blob(pink, Vector3.ZERO, .7, 1.25, 6, ["nature_oleander", Color("ffb0d0")])
	pink.box(Vector3(.3, 1.0, .2), Vector3(.18, .1, .18), Color("f05a9a"))
	var h := Kit.mesher(); h.box(Vector3(0, .38, 0), Vector3(2.0, .76, .7), "nature_leaf")    # a hedge, long along x
	return [a.commit(), pink.commit(), b2.commit(), h.commit()]

static func _edge_line(out: Array, rect: Rect2, rng: RandomNumberGenerator, c: Vector2, half: float, inset: float, step: float, gap: float) -> void:
	var e := half - inset
	var t := -e + step * .5
	while t < e:
		if absf(t) > gap:
			for q in [Vector2(t, -e), Vector2(t, e), Vector2(-e, t), Vector2(e, t)]:
				var p: Vector2 = c + q
				if not rect.has_point(p) or nature_lamp_near(p, 2.5): continue
				var k := CityMap.roll(p.x, p.y, "nature_bv")
				var v := 0 if k < .45 else (1 if k < .8 else 2)
				out.append(nature_meet(Props.at(p, rng.randf() * TAU, v, rng.randf_range(.85, 1.15)), "cali", .15))
		t += step

static func _bush_spots(rect: Rect2, rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	_edge_line(out, rect, rng, PARK, 14.5, 1.3, 3.2, 3.5)          # round the park, gaps for the paths in
	_edge_line(out, rect, rng, CAPITOL, 14.5, 1.3, 3.6, 4.0)
	# a hedge round the capitol building
	var cap := CityMap.building_at(CAPITOL.x, CAPITOL.y + 2.0)
	if cap >= 0:
		for s in CityMap.wall_slots(rect, 2.3, 1.0, 1.4):
			if int(s["b"]) != cap or bool(s["front"]): continue          # leave its front (the door) open
			out.append(Props.at(s["pos"], s["yaw"] + PI * .5, 3))
	# the river's east bank: now and then a bush between the palms
	var z := ceilf(rect.position.y / 6.5) * 6.5
	while z < rect.end.y:
		var p := Vector2(-194.6, z)
		if rect.has_point(p) and absf(z) > 16.0 and CityMap.surface(p.x, p.y) == CityMap.BANK and CityMap.roll(p.x, p.y, "nature_rb") < .3:
			out.append(nature_meet(Props.at(p, rng.randf() * TAU, rng.randi() % 3, rng.randf_range(.8, 1.1)), "cali", .15))
		z += 6.5
	return out

# ================================================================ flower beds
static func _bed_meshes() -> Array:
	_tiles()
	var out := []
	var heads := [[Color("e0402e"), Color("f2c94c")], [Color("d8304a"), Color("f08aa8")], [Color("f2c94c"), Color("b98ae0")]]
	for v in 3:                                        # tulips, roses, mixed: a long bed
		var m := Kit.mesher()
		var kerb := Color("e4dfd3")
		m.box(Vector3(0, .14, -.6), Vector3(2.8, .28, .14), kerb); m.box(Vector3(0, .14, .6), Vector3(2.8, .28, .14), kerb)
		m.box(Vector3(-1.33, .14, 0), Vector3(.14, .28, 1.06), kerb); m.box(Vector3(1.33, .14, 0), Vector3(.14, .28, 1.06), kerb)
		m.box(Vector3(0, .11, 0), Vector3(2.52, .22, 1.06), {"top": Color("7d5d40"), "side": null})
		m.layer = "cut"
		for row in 3:
			var z := -.32 + row * .32
			for seg in 3:
				var x0 := -1.2 + seg * .8
				var col: Color = heads[v][(row + seg) % 2]
				m.quad(Vector3(x0, .2, z), Vector3(x0 + .8, .2, z), Vector3(x0 + .8, .62, z), Vector3(x0, .62, z), ["nature_flowers", col])
		for seg in 4:                                   # across, so it's full from the side too
			var x := -.95 + seg * .63
			m.quad(Vector3(x, .2, .48), Vector3(x, .2, -.48), Vector3(x, .6, -.48), Vector3(x, .6, .48), ["nature_flowers", heads[v][seg % 2]])
		m.layer = "solid"
		out.append(m.commit())
	var r := Kit.mesher()                              # a round bed (an octagon) with mixed flowers
	var pts := PackedVector2Array()
	for k in 8: pts.append(Vector2(sin(TAU * k / 8.0), cos(TAU * k / 8.0)) * 1.15)
	pts.reverse()
	r.prism(pts, 0.0, .26, {"side": Color("e4dfd3"), "top": Color("7d5d40")})
	r.layer = "cut"
	for k in 4:
		var a := PI * k / 4.0
		var d := Vector3(sin(a), 0, cos(a)) * .95
		r.quad(Vector3(0, .24, 0) - d, Vector3(0, .24, 0) + d, Vector3(0, .66, 0) + d, Vector3(0, .66, 0) - d, ["nature_flowers", heads[k % 3][k % 2]])
	out.append(r.commit())
	return out

static func _bed_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	var beds := [[PARK + Vector2(-9.2, 0), PI * .5], [PARK + Vector2(9.2, 0), PI * .5], [PARK + Vector2(0, 8.6), 0.0], [PARK + Vector2(0, -8.6), 0.0],
		[PARK + Vector2(-7, 7), 0.0], [PARK + Vector2(7, -7), 0.0],
		[CAPITOL + Vector2(-6.5, -6.2), 0.0], [CAPITOL + Vector2(6.5, -6.2), 0.0], [CAPITOL + Vector2(-6.5, 8.2), 0.0], [CAPITOL + Vector2(6.5, 8.2), 0.0]]
	for b in beds:
		var p: Vector2 = b[0]
		if not rect.has_point(p): continue
		var k := CityMap.roll(p.x, p.y, "nature_bed")
		var v := 3 if k > .82 else int(k * 3.66) % 3
		var a := Props.at(p, float(b[1]), v)
		out.append(nature_meet(a, ["lale", "gul", "cicek", "cicek"][v], .6))
	return out

# ================================================================ bougainvillea on side walls
static func _bougain_meshes() -> Array:
	_tiles()
	var out := []
	for v in 2:
		var m := Kit.mesher()
		var w := 1.7 if v == 0 else 1.2; var top := 2.9 if v == 0 else 2.4
		m.box(Vector3(.1, .55, .1), Vector3(.08, 1.1, .08), Color("7d6045"))          # the woody stem
		m.layer = "cut"
		m.quad(Vector3(-w * .5, .7, .07), Vector3(w * .5, .7, .07), Vector3(w * .5, top, .07), Vector3(-w * .5, top, .07), "nature_bougain")
		m.quad(Vector3(-w * .35, 1.2, .3), Vector3(w * .4, 1.3, .3), Vector3(w * .45, top - .4, .12), Vector3(-w * .3, top - .3, .12), "nature_bougain")
		m.quad(Vector3(-w * .55, top - .2, .1), Vector3(w * .55, top - .2, .1), Vector3(w * .5, top + .25, .45), Vector3(-w * .5, top + .25, .45), "nature_bougain")
		m.layer = "solid"
		out.append(m.commit())
	return out

static func _bougain_spots(rect: Rect2, rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in CityMap.wall_slots(rect, 3.0, .04, 1.6):
		if bool(s["front"]) or float(s["w"]) < 3.5: continue        # side and back walls only: shop fronts are the dressing builder's
		var p: Vector2 = s["pos"]
		if CityMap.roll(p.x, p.y, "nature_bg") > .05: continue
		out.append(nature_meet(Props.at(p, s["yaw"], rng.randi() % 2), "begonvil", .5))
	return out

# ================================================================ grass tufts, wildflowers, pebbles
static func _tuft(m: Kit.Mesher, at: Vector3, w: float, h: float, skin) -> void:
	var was := m.layer; m.layer = "cut"
	for k in 3:
		var a := PI * k / 3.0 + .2
		var d := Vector3(sin(a), 0, cos(a)) * w * .5
		m.quad(at - d, at + d, at + d + Vector3(0, h, 0), at - d + Vector3(0, h, 0), skin)
	m.layer = was

static func _grass_meshes() -> Array:
	_tiles()
	var a := Kit.mesher(); _tuft(a, Vector3.ZERO, .55, .3, "nature_tuft")
	var b := Kit.mesher(); _tuft(b, Vector3.ZERO, .5, .34, "nature_tuft_flower")
	var c := Kit.mesher(); _tuft(c, Vector3(-.2, 0, 0), .45, .26, "nature_tuft"); _tuft(c, Vector3(.25, 0, .1), .4, .3, ["nature_tuft", Color("e6f0c8")])
	return [a.commit(), b.commit(), c.commit()]

static func _grass_spots(rect: Rect2, rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for p in CityMap.scatter(rect, rng, 70, [CityMap.PARK]):
		var v := rng.randi() % 3
		var a := Props.at(p, rng.randf() * TAU, v, rng.randf_range(.8, 1.3))
		out.append(nature_meet(a, "cimen", .05))
	return out

static func _wild_meshes() -> Array:
	_tiles()
	var a := Kit.mesher(); _tuft(a, Vector3.ZERO, .6, .36, ["nature_tuft", Color("e8eccc")])         # dry hill grass
	var b := Kit.mesher(); _tuft(b, Vector3.ZERO, .55, .38, "nature_tuft_flower"); _tuft(b, Vector3(.3, 0, .2), .4, .3, "nature_tuft_flower")
	var c := Kit.mesher(); _tuft(c, Vector3.ZERO, .8, .55, ["nature_tuft", Color("dfe8c0")])
	var d := Kit.mesher()                                                                           # pebbles
	for k in 3:
		var p := Vector3(cos(k * 2.1) * .3, 0, sin(k * 2.1) * .25)
		d.cyl(p, .14 - k * .03, .1, 5, "nature_rock", .08)
	return [a.commit(), b.commit(), c.commit(), d.commit()]

static func _wild_spots(rect: Rect2, rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for p in CityMap.scatter(rect, rng, 34, [CityMap.GRASS]):
		var k := rng.randf()
		var v := 1 if k < .3 else (0 if k < .7 else (2 if k < .9 else 3))
		var a := Props.at(p, rng.randf() * TAU, v, rng.randf_range(.8, 1.35))
		if v == 1: nature_meet(a, "papatya", .08)
		elif v == 3: nature_meet(a, "tas", .06)
		out.append(a)
	return out

# ================================================================ rocks
static func _rock_meshes() -> Array:
	_tiles()
	var out := []
	var shapes := [[[Vector3.ZERO, .55, .5]], [[Vector3.ZERO, .75, .7], [Vector3(.6, 0, .35), .4, .38]], [[Vector3.ZERO, 1.0, .9], [Vector3(-.75, 0, .4), .5, .45], [Vector3(.5, 0, -.6), .38, .3]]]
	for sh in shapes:
		var m := Kit.mesher()
		for r in sh:
			var c: Vector3 = r[0]; var rad: float = r[1]; var h: float = r[2]
			m.cyl(c, rad, h * .7, 6, "nature_rock", rad * .78)
			m.cyl(c + Vector3(.05, h * .7, -.04), rad * .78, h * .3, 6, "nature_rock", rad * .35)
		out.append(m.commit())
	return out

static func _rock_spots(rect: Rect2, rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for p in CityMap.scatter(rect, rng, 3, [CityMap.GRASS]):
		if CityMap.region_of(p.x, p.y) != "hill" or rng.randf() > .6: continue
		var v := rng.randi() % 3
		out.append(nature_meet(Props.at(p, rng.randf() * TAU, v, rng.randf_range(.8, 1.3)), "kaya", .2))
	# the river's edges: stones where the bank meets the water
	var z := ceilf(rect.position.y / 9.0) * 9.0
	while z < rect.end.y:
		for x in [CityMap.RIVER_X0 - .4, CityMap.RIVER_X1 + .4]:
			var p := Vector2(x, z)
			if rect.has_point(p) and absf(z) > 14.0 and CityMap.surface(p.x, p.y) == CityMap.BANK and CityMap.roll(p.x, p.y, "nature_rr") < .22:
				out.append(nature_meet(Props.at(p, rng.randf() * TAU, rng.randi() % 2, rng.randf_range(.7, 1.0)), "kaya", .2))
		z += 9.0
	return out
