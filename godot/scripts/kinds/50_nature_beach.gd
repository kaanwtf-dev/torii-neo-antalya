# NATURE · THE BEACH (8.3, builder 50_). See godot/CITY_KIT.md (+ TURKCE.md for the words).
#   nature_umbrella   beach clubs: rows of a striped umbrella (şemsiye) + two sun loungers (şezlong) + a towel,
#                     one colour per club, clubs every 40 m between the beach paths, some stretches left free
#   nature_lifeguard  a lifeguard tower (CANKURTARAN, from Sehir) every 120 m, looking at the sea
#   nature_bufe       a beach kiosk (PLAJ BÜFE ..., Sehir's büfe names) behind some clubs, menu board, ice-cream chest
#   nature_volley     beach volleyball: two posts, a net, rope court lines, a ball (on the beach paths' lines)
#   nature_beachboat  wooden boats (kayık) pulled up on the sand near the water
#   nature_beachbits  sandcastles with a bucket, cool boxes, a beach ball (walk-through)
#   nature_sandmark   flat: footprints walking to the sea, shells, towels (decals)
extends RefCounted

const T := preload("res://scripts/kinds/50_nature_trees.gd")
const R := preload("res://scripts/kinds/50_nature_river.gd")
const CLUB := 40.0                         # club centres at z = 40k + 20 (the beach paths run at z = 40k)
const ROWS_X := [106.6, 111.2, 115.8]
const TOWER_X := 121.6
const BOAT_X := 125.8
const COLS := [Color("e0483c"), Color("2f7fd0"), Color("f2b632"), Color("3aa36a")]   # red, blue, yellow, green clubs

static func register() -> void:
	Props.register("nature_umbrella", {
		"build": _umb_meshes, "place": _umb_spots,
		"r": 1.3, "free_r": 1.0, "free_h": 2.4, "dist": 90.0, "density": [1.0, .85, .65], "regions": ["beach"],
		"collider": {"cyl": Vector2(.1, 2.3)}})
	Props.register("nature_lifeguard", {
		"build": _tower_mesh, "place": _tower_spots,
		"r": 1.6, "free_r": 1.0, "free_h": 3.2, "dist": 90.0, "density": 1.0, "regions": ["beach"],
		"collider": {"box": Vector3(1.8, 3.4, 1.8)}})
	Props.register("nature_bufe", {
		"build": _bufe_meshes, "place": _bufe_spots,
		"r": 1.8, "free_r": 1.3, "free_h": 2.4, "dist": 90.0, "density": 1.0, "regions": ["beach"],
		"collider": {"box": Vector3(2.4, 2.4, 2.0)}})
	Props.register("nature_volley", {
		"build": _volley_mesh, "place": _volley_spots,
		"r": 4.4, "free_r": .5, "free_h": 2.4, "dist": 90.0, "density": 1.0, "regions": ["beach"]})
	Props.register("nature_beachboat", {
		"build": _boat_meshes, "place": _boat_spots,
		"r": 2.0, "free_r": .7, "free_h": .9, "dist": 90.0, "density": [1.0, .8, .6], "regions": ["beach"],
		"collider": {"box": Vector3(1.4, .62, 4.2)}})
	Props.register("nature_beachbits", {
		"build": _bits_meshes, "place": _bits_spots,
		"r": .95, "free_r": .3, "free_h": .6, "dist": 50.0, "density": [1.0, .75, .5], "regions": ["beach"]})
	Props.register("nature_sandmark", {
		"build": _mark_meshes, "place": _mark_spots,
		"decal": true, "r": .8, "dist": 50.0, "density": [1.0, .75, .5], "regions": ["beach"]})

# ================================================================ tiles
static func _tiles() -> void:
	T._tiles(); R._tiles()
	Kit.tile("nature_cloth", 8, 16, func(i: Image):
		i.fill(Color("ffffff")); for y in range(0, 16, 4): Kit.p_rect(i, 0, y, 8, 2, Color("d8d8d8")))
	Kit.tile("nature_towel", 16, 8, func(i: Image):
		i.fill(Color("ffffff")); Kit.p_rect(i, 3, 0, 2, 8, Color("c8c8c8")); Kit.p_rect(i, 11, 0, 2, 8, Color("c8c8c8"))
		Kit.p_rect(i, 0, 0, 1, 8, Color("e8e8e8")); Kit.p_rect(i, 15, 0, 1, 8, Color("e8e8e8")))
	Kit.tile("nature_foot", 8, 8, func(i: Image):                       # two soft prints, left and right
		var c := Color("c4a468")
		Kit.p_rect(i, 1, 2, 2, 4, c); Kit.p_rect(i, 1, 1, 1, 1, c); Kit.p_rect(i, 5, 3, 2, 4, c); Kit.p_rect(i, 6, 2, 1, 1, c))
	Kit.tile("nature_shell", 8, 8, func(i: Image):
		Kit.p_circle(i, 2.5, 2.5, 1.9, Color("f4e6d2")); Kit.p_rect(i, 2, 1, 1, 3, Color("e3b9a0"))
		Kit.p_circle(i, 5.8, 5.6, 1.6, Color("f6c7b8")); T._w(i, 1, 6, Color("fff4e2")))
	Kit.tile("nature_net", 16, 8, func(i: Image):
		for x in range(0, 16, 3): Kit.p_rect(i, x, 0, 1, 8, Color("2b2f38"))
		for y in range(1, 8, 3): Kit.p_rect(i, 0, y, 16, 1, Color("2b2f38"))
		Kit.p_rect(i, 0, 0, 16, 1, Color("f4f4f0")))
	Kit.tile("nature_buoy", 8, 8, func(i: Image):
		Kit.p_ring(i, 3.5, 3.5, 3.6, 1.6, Color("e8452f"))
		for p in [Vector2i(0, 3), Vector2i(7, 3), Vector2i(3, 0), Vector2i(3, 7)]: Kit.p_rect(i, p.x, p.y, 1, 2, Color("ffffff")))

# a sign quad facing +z (back = true: facing -z, still readable from that side); h <= 0: from the text's own shape
static func _sign_quad(m: Kit.Mesher, c: Vector3, w: float, h: float, tile: String, back := false) -> void:
	if h <= 0.0:
		var u := Kit.uv(tile); h = w * u.size.y / maxf(u.size.x, .0001)
	var x0 := c.x - w * .5; var x1 := c.x + w * .5; var y0 := c.y - h * .5; var y1 := c.y + h * .5
	if back: m.quad(Vector3(x1, y0, c.z), Vector3(x0, y0, c.z), Vector3(x0, y1, c.z), Vector3(x1, y1, c.z), tile)
	else: m.quad(Vector3(x0, y0, c.z), Vector3(x1, y0, c.z), Vector3(x1, y1, c.z), Vector3(x0, y1, c.z), tile)

# ================================================================ umbrella + two loungers (+z = towards the sea)
static func _lounger(m: Kit.Mesher, x: float, col: Color) -> void:
	var frame := Color("e9e4d8")
	for p in [Vector3(x - .26, 0, -.75), Vector3(x + .26, 0, -.75), Vector3(x - .26, 0, .8), Vector3(x + .26, 0, .8)]:
		m.box(p + Vector3(0, .13, 0), Vector3(.05, .26, .05), frame)
	m.box(Vector3(x, .29, .18), Vector3(.6, .06, 1.3), {"top": ["nature_cloth", col], "side": frame})
	var was := m.layer; m.layer = "cut"                                  # the back rest, raised at the land end
	m.quad(Vector3(x - .3, .32, -.47), Vector3(x + .3, .32, -.47), Vector3(x + .3, .82, -.9), Vector3(x - .3, .82, -.9), ["nature_cloth", col])
	m.layer = was
	m.box(Vector3(x, .55, -.86), Vector3(.62, .05, .08), frame)

static func _umb_meshes() -> Array:
	_tiles()
	var out := []
	for v in COLS.size():
		var col: Color = COLS[v]
		var m := Kit.mesher()
		m.cyl(Vector3.ZERO, .045, 2.25, 5, Color("eeeae0"))
		m.layer = "cut"                                                   # the canopy: 8 panels, colour and white
		var top := Vector3(0, 2.45, 0); var n := 8; var r := 1.35; var y := 1.95
		for k in n:
			var a0 := TAU * k / n; var a1 := TAU * (k + 1) / n
			var p0 := Vector3(sin(a0) * r, y, cos(a0) * r); var p1 := Vector3(sin(a1) * r, y, cos(a1) * r)
			var c := col if k % 2 == 0 else Color("f6f4ee")
			m.tri(p0, p1, top, c)                                       # normal up: lit like the sky sees it
			m.quad(p1, p0, p0 + Vector3(0, -.14, 0), p1 + Vector3(0, -.14, 0), c)    # the little skirt
		m.layer = "solid"
		m.box(Vector3(0, 2.5, 0), Vector3(.08, .1, .08), col)
		_lounger(m, -.82, col); _lounger(m, .82, col)
		m.shade = false
		m.decal(Vector3(.1, .03, 1.75), .7, 1.4, ["nature_towel", COLS[(v + 1) % COLS.size()]])   # a towel in front
		m.shade = true
		out.append(m.commit())
	return out

static func _clubs(rect: Rect2) -> Array:
	var out := []
	var c := floorf(rect.position.y / CLUB) * CLUB + CLUB * .5
	for cc in [c - CLUB, c, c + CLUB]:
		if cc < CityMap.BEACH_Z0 + 14.0 or cc > CityMap.BEACH_Z1 - 14.0: continue
		if CityMap.roll(110.0, cc, "nature_club") < .2: continue              # some stretches stay free
		out.append(cc)
	return out

static func _umb_spots(rect: Rect2, rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	var east := CityMap.yaw_of(Vector2(1, 0))
	for c: float in _clubs(rect):
		var n := 3 + int(CityMap.roll(111.0, c, "nature_cn") * 2.99)         # 3 to 5 sets a row
		var col := int(CityMap.roll(112.0, c, "nature_cc") * 3.99)
		var rows := 2 if CityMap.roll(113.0, c, "nature_cr") < .4 else 3
		for r in rows:
			for k in n:
				var p := Vector2(ROWS_X[r], c + (k - (n - 1) * .5) * 4.0)
				if not rect.has_point(p) or CityMap.surface(p.x, p.y) != CityMap.SAND: continue
				var a := Props.at(p, east + rng.randf_range(-.08, .08), col)
				out.append(T.nature_meet(a, "sezlong" if (k + r) % 2 == 0 else "semsiye", .15))
	return out

# ================================================================ lifeguard tower (CANKURTARAN), +z = the sea
static func _tower_mesh() -> ArrayMesh:
	_tiles()
	var word := Kit.text_tile(Sehir.sign("cankurtaran"), {"px": 12, "fg": Color("d8342c"), "bg": Color("fbf8f0")})
	var m := Kit.mesher()
	var wh := Color("f3f0e8"); var red := Color("d8463a")
	for p in [Vector2(-.7, -.7), Vector2(.7, -.7), Vector2(-.7, .7), Vector2(.7, .7)]:
		m.box(Vector3(p.x, 1.0, p.y), Vector3(.12, 2.0, .12), wh)
	m.box(Vector3(0, .9, -.7), Vector3(1.4, .06, .06), wh); m.box(Vector3(0, .9, .7), Vector3(1.4, .06, .06), wh)   # braces
	m.box(Vector3(0, 2.06, 0), Vector3(1.8, .12, 1.8), {"top": "nature_wood", "side": wh})
	m.box(Vector3(0, 2.45, .86), Vector3(1.8, .08, .08), red); m.box(Vector3(-.86, 2.45, 0), Vector3(.08, .08, 1.8), red)
	m.box(Vector3(.86, 2.45, 0), Vector3(.08, .08, 1.8), red)
	for x in [-.86, .86]:
		for z in [-.86, .86]: m.box(Vector3(x, 2.75, z), Vector3(.06, 1.3, .06), wh)
	m.box(Vector3(0, 3.42, 0), Vector3(2.1, .1, 2.1), {"top": red, "side": red})                          # the roof
	m.box(Vector3(0, 2.62, -.86), Vector3(1.8, .55, .06), wh)                                               # back board
	_sign_quad(m, Vector3(0, 2.62, -.9), 1.66, 0.0, word, true)                                              # read from the land
	m.box(Vector3(0, 2.38, .3), Vector3(.5, .06, .4), Color("2f7fd0"))                                       # the chair
	m.box(Vector3(0, 2.62, .1), Vector3(.5, .45, .06), Color("2f7fd0"))
	for x in [-.32, .32]: m.box(Vector3(x, 1.0, -1.45), Vector3(.07, 2.25, .07), wh)                       # the ladder (land side)
	for k in 6: m.box(Vector3(0, .25 + k * .34, -1.45), Vector3(.64, .05, .06), wh)
	m.layer = "cut"
	m.board(Vector3(.6, 2.25, .9), .55, .55, "nature_buoy", true)                                           # a lifebuoy on the rail
	m.layer = "solid"
	return m.commit()

static func _tower_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for c: float in _clubs(rect):
		if posmod(int(round((c - 20.0) / CLUB)), 3) != 0: continue
		var p := Vector2(TOWER_X, c)
		if rect.has_point(p) and CityMap.surface(p.x, p.y) == CityMap.SAND:
			var a := Props.at(p, CityMap.yaw_of(Vector2(1, 0)))
			a["read"] = ["cankurtaran", Sehir.sign("cankurtaran")]
			out.append(a)
	return out

# ================================================================ the beach kiosk (büfe), +z = the beach
static func _bufe_names() -> Array:
	var names: Array = Sehir.shop_names("bufe")
	if names.is_empty(): names = [Sehir.sign("bufe")]
	var plaj := names.filter(func(s): return str(s).begins_with("PLAJ"))   # the beach one first
	return plaj + names.filter(func(s): return not str(s).begins_with("PLAJ"))

static func _bufe_meshes() -> Array:
	_tiles()
	var out := []
	var menu := ""
	var extra: Array = (Sehir.shop_name(0, "bufe") as Dictionary).get("extra", [])
	if not extra.is_empty(): menu = Kit.text_tile(str(extra[0]), {"px": 12, "fg": Color("2b2f38"), "bg": Color("f6f2e6")})
	for nm in _bufe_names():
		var word := Kit.text_tile(str(nm), {"px": 12, "fg": Color("ffffff"), "bg": Color("2f6fb8")})
		var m := Kit.mesher()
		var wall := Color("f4f1e8"); var blue := Color("2f6fb8")
		m.box(Vector3(0, .5, 0), Vector3(2.4, 1.0, 2.0), wall)                                   # under the counter
		m.box(Vector3(0, 2.1, -.2), Vector3(2.4, .6, 1.6), wall)                                 # over the window
		for x in [-1.15, 1.15]: m.box(Vector3(x, 1.4, -.2), Vector3(.1, .8, 1.6), wall)
		m.box(Vector3(0, 1.4, -.95), Vector3(2.3, .8, .1), Color("8a7a66"))                      # the back inside
		m.box(Vector3(0, 1.04, .1), Vector3(2.5, .08, .5), blue)                                 # the counter
		m.box(Vector3(0, 2.45, 0), Vector3(2.6, .1, 2.2), {"top": Color("d9d3c4"), "side": blue})
		m.layer = "cut"                                                                         # a striped awning
		m.quad(Vector3(-1.3, 2.05, .62), Vector3(1.3, 2.05, .62), Vector3(1.3, 1.78, 1.25), Vector3(-1.3, 1.78, 1.25), ["nature_cloth", Color("8fc0f0")])
		m.layer = "solid"
		_sign_quad(m, Vector3(0, 2.75, .615), 2.2, .42, word)
		_sign_quad(m, Vector3(0, 2.75, .565), 2.2, .42, word, true)
		m.box(Vector3(0, 2.75, .59), Vector3(2.3, .5, .02), blue)
		if menu != "":                                                                       # the menu on its side wall
			var u := Kit.uv(menu); var mh := 1.5 * u.size.y / maxf(u.size.x, .0001)
			m.quad(Vector3(1.205, .5 - mh * .5, .75), Vector3(1.205, .5 - mh * .5, -.75), Vector3(1.205, .5 + mh * .5, -.75), Vector3(1.205, .5 + mh * .5, .75), menu)
		m.box(Vector3(-1.75, .4, .2), Vector3(.8, .8, .6), {"top": Color("dfe8f0"), "side": Color("f2f2f2")})   # the ice-cream chest
		m.box(Vector3(-1.75, .55, .51), Vector3(.6, .3, .02), Color("e0483c"))
		for x in [-.7, .7]: m.cyl(Vector3(x, 0, 1.3), .2, .55, 6, Color("e0483c"), .2)          # two stools
		out.append(m.commit())
	return out

static func _bufe_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	var names := _bufe_names()
	for c: float in _clubs(rect):
		if posmod(int(round((c - 20.0) / CLUB)), 2) != 1: continue
		var p := Vector2(103.4, c + 2.0)
		if not rect.has_point(p) or CityMap.surface(p.x, p.y) != CityMap.SAND: continue
		var v := int(CityMap.roll(p.x, p.y, "nature_bufe") * 99.0) % names.size()
		if CityMap.roll(p.x, p.y, "nature_bp") < .5: v = 0                                    # mostly PLAJ BÜFE
		var a := Props.at(p, CityMap.yaw_of(Vector2(1, 0)), v)
		a["read"] = ["bufe", str(names[v])]
		out.append(a)
	return out

# ================================================================ beach volleyball (the net runs across the beach, along x)
static func _volley_mesh() -> ArrayMesh:
	_tiles()
	var m := Kit.mesher()
	for x in [-4.2, 4.2]:
		m.cyl(Vector3(x, 0, 0), .07, 2.55, 6, Color("e9e4d8"))
		m.cyl(Vector3(x, 2.5, 0), .09, .08, 6, Color("d8463a"))
	m.layer = "cut"
	for k in 4:
		var x0 := -4.1 + k * 2.05
		m.quad(Vector3(x0, 1.55, 0), Vector3(x0 + 2.05, 1.55, 0), Vector3(x0 + 2.05, 2.43, 0), Vector3(x0, 2.43, 0), "nature_net")
	m.layer = "solid"
	m.shade = false
	var rope := Color("3a7fd0")
	m.decal(Vector3(0, .03, -7.0), 8.0, .08, rope); m.decal(Vector3(0, .03, 7.0), 8.0, .08, rope)
	m.decal(Vector3(-4.0, .03, 0), .08, 14.0, rope); m.decal(Vector3(4.0, .03, 0), .08, 14.0, rope)
	m.shade = true
	m.cyl(Vector3(1.6, 0, 3.1), .12, .24, 7, Color("f6d23c"))                                  # the ball
	m.box(Vector3(1.6, .12, 3.1), Vector3(.2, .17, .2), Color("2f7fd0"))
	return m.commit()

static func _volley_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	var z := ceilf(rect.position.y / CLUB) * CLUB
	while z < rect.end.y:
		if posmod(int(round(z / CLUB)), 3) == 1 and z > CityMap.BEACH_Z0 + 20.0 and z < CityMap.BEACH_Z1 - 20.0:
			var p := Vector2(112.6, z)
			if CityMap.surface(p.x, p.y) == CityMap.SAND: out.append(T.nature_meet(Props.at(p, 0.0), "voleybol", .6))
		z += CLUB
	return out

# ================================================================ boats pulled up on the sand (bow to the sea)
static func _boat_meshes() -> Array:
	_tiles()
	return [R.nature_boat(Color("2f6fb8"), Color("f3f0e8"), true), R.nature_boat(Color("d8463a"), Color("f3f0e8"), true),
		R.nature_boat(Color("3aa36a"), Color("f6e7b0"), true)]

static func _boat_spots(rect: Rect2, rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	var z := ceilf(rect.position.y / 23.0) * 23.0
	while z < rect.end.y:
		var p := Vector2(BOAT_X + rng.randf_range(-.8, .8), z + rng.randf_range(-3.0, 3.0))
		if CityMap.roll(p.x, z, "nature_bb") < .45 and rect.has_point(p) and CityMap.surface(p.x, p.y) == CityMap.SAND \
				and z > CityMap.BEACH_Z0 + 8.0 and z < CityMap.BEACH_Z1 - 8.0:
			var a := Props.at(p, CityMap.yaw_of(Vector2(1, 0)) + rng.randf_range(-.6, .6), rng.randi() % 3, rng.randf_range(1.1, 1.3))
			out.append(T.nature_meet(a, "kayik", .3))
		z += 23.0
	return out

# ================================================================ sandcastles, cool boxes, a beach ball
static func _bits_meshes() -> Array:
	_tiles()
	var sand := Color("e6c98a"); var sand2 := Color("d9b874")
	var a := Kit.mesher()                                                                      # a sandcastle + bucket + spade
	a.box(Vector3(0, .12, 0), Vector3(.7, .24, .7), {"top": sand, "side": sand2})
	for p in [Vector2(-.3, -.3), Vector2(.3, -.3), Vector2(-.3, .3), Vector2(.3, .3)]: a.cyl(Vector3(p.x, .2, p.y), .1, .2, 6, sand2, .08)
	a.cyl(Vector3(0, .24, 0), .16, .26, 6, sand, .1)
	a.box(Vector3(0, .58, 0), Vector3(.02, .12, .02), Color("8a7a66")); a.box(Vector3(.05, .61, 0), Vector3(.1, .06, .01), Color("e0483c"))
	a.cyl(Vector3(.65, 0, .25), .12, .2, 6, Color("2f7fd0"), .15)
	a.box(Vector3(.6, .04, -.35), Vector3(.1, .03, .35), Color("f2b632"))
	var b := Kit.mesher()                                                                      # a cool box
	b.box(Vector3(0, .2, 0), Vector3(.6, .4, .4), {"top": Color("f4f1e8"), "side": Color("2f7fd0")})
	b.box(Vector3(0, .43, 0), Vector3(.3, .05, .05), Color("f4f1e8"))
	var c := Kit.mesher()                                                                      # a beach ball + flip-flops
	c.cyl(Vector3.ZERO, .17, .3, 7, Color("f6f4ee"), .17)
	c.box(Vector3(0, .15, 0), Vector3(.36, .12, .12), Color("e0483c")); c.box(Vector3(0, .15, 0), Vector3(.12, .12, .36), Color("f2b632"))
	c.box(Vector3(.45, .015, .2), Vector3(.12, .03, .28), Color("3aa36a")); c.box(Vector3(.6, .015, .25), Vector3(.12, .03, .28), Color("3aa36a"))
	return [a.commit(), b.commit(), c.commit()]

static func _bits_spots(rect: Rect2, rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for p in CityMap.scatter(rect, rng, 4, [CityMap.SAND]):
		if p.x < 104.0 or p.x > 127.0 or rng.randf() < .3: continue
		var v := 0 if p.x > 117.0 else (1 + rng.randi() % 2)                                   # castles near the water
		out.append(Props.at(p, rng.randf() * TAU, v))
	return out

# ================================================================ footprints, shells, towels (flat)
static func _mark_meshes() -> Array:
	_tiles()
	var a := Kit.mesher()                                                                      # footprints walking to the sea (+z)
	a.layer = "cut"
	for k in 8: a.decal(Vector3(sin(k * .7) * .25, 0, -3.0 + k * .8), .32, .32, "nature_foot")
	var b := Kit.mesher(); b.layer = "cut"                                                     # shells
	for k in 4: b.decal(Vector3(cos(k * 2.3) * .5, 0, sin(k * 1.7) * .45), .22, .22, "nature_shell")
	var c := Kit.mesher()                                                                      # a towel on the sand
	c.decal(Vector3.ZERO, .8, 1.6, ["nature_towel", Color("f2b632")])
	var d := Kit.mesher()
	d.decal(Vector3.ZERO, .8, 1.6, ["nature_towel", Color("e86aa0")])
	d.layer = "cut"; d.decal(Vector3(.6, .01, -.5), .22, .22, "nature_shell")
	return [a.commit(), b.commit(), c.commit(), d.commit()]

static func _mark_spots(rect: Rect2, rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	var east := CityMap.yaw_of(Vector2(1, 0))
	for p in CityMap.scatter(rect, rng, 16, [CityMap.SAND]):
		var k := rng.randf()
		if p.x > 123.0:
			out.append(T.nature_meet(Props.at(p, rng.randf() * TAU, 1), "deniz_kabugu" if CityMap.roll(p.x, p.y, "nature_dk") < .6 else "deniz", .15))
		elif k < .45:
			out.append(T.nature_meet(Props.at(p, east + rng.randf_range(-.7, .7), 0), "ayak_izi", .1))
		elif k < .7:
			out.append(T.nature_meet(Props.at(p, rng.randf() * TAU, 2 + rng.randi() % 2), "havlu", .1))
		elif k < .8:
			out.append(T.nature_meet(Props.at(p, 0.0, 1), "kum", .2))
	return out
