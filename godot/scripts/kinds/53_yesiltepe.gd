# YEŞİLTEPE (10.2 "şehir"): the suburb south of the city was three dark streets with one lonely house every 38 m.
# Now it looks lived in:
#   yt_cottage   a small pastel cottage half way between two of 7.2's houses (stone footing for the slope, tiled roof,
#                a door, warm windows that light up after dark, a chimney)
#   yt_fence     a white picket fence round every garden (houses + cottages), the gate open on the street side
#   yt_mailbox   a mailbox by every gate
#   yt_tree      street trees along both kerbs of the suburb streets: round greens, Antalya cypresses, orange trees
#   yt_dash      white centre dashes on the suburb streets (decals)
#   yt_flowers   low flower beds inside the front fence (walk-through)
# Cottages are "block": no traffic-light approach can fall in a suburb garden (stands_ok's imaginary crossings did).
# Placement only reads CityMap (houses, lamp posts, the TROADS polylines); keep-clear / overlaps are Props' job.
extends RefCounted

const ROWS := [232.0, 270.0, 308.0]                  # 7.2's house rows (CityMap._pads)
const ROADS_Z := [251.0, 289.0, 327.0]               # the three east-west suburb streets (CityMap.TROADS)
const NS_ROAD := [Vector2(6, 206), Vector2(6, 250), Vector2(4, 300), Vector2(6, 336)]
const COT_X := [-121.0, -83.0, -45.0, 69.0, 107.0]   # half way between two houses (x = 12 is the road through)
const COT_HW := 3.6
const COT_HD := 3.1
const SEG := 3.0                                     # one fence panel
const WALLS := [Color("f3e6c8"), Color("f6d2b8"), Color("d8e8e0"), Color("f4efe6"), Color("e8d8ee")]
const DOORS := [Color("2f6f8f"), Color("8a4a2e"), Color("3d7a4a"), Color("b0453a"), Color("5a5f8c")]

static var _lots_cache: Array = []

static func register() -> void:
	_lots_cache = []
	Props.register("yt_cottage", {
		"build": _cottage_meshes, "place": _cottage_spots,
		"r": 4.2, "free": false, "block": true, "dist": 150.0, "density": [1.0, 1.0, 1.0],
		"regions": ["suburbs"], "collider": {"box": Vector3(COT_HW * 2, 4.4, COT_HD * 2)}})
	Props.register("yt_fence", {
		"build": _fence_meshes, "place": _fence_spots,
		"r": .3, "free_r": .2, "free_h": 1.0, "dist": 90.0, "density": [1.0, 1.0, 1.0],
		"regions": ["suburbs"], "collider": {"box": Vector3(SEG, .95, .12)}})
	Props.register("yt_mailbox", {
		"build": _mailbox_mesh, "place": _mailbox_spots,
		"r": .3, "free_r": .2, "dist": 50.0, "density": [1.0, 1.0, 1.0],
		"regions": ["suburbs"], "collider": {"cyl": Vector2(.12, 1.2)}})
	Props.register("yt_tree", {
		"build": _tree_meshes, "place": _tree_spots,
		"r": .9, "free_r": .3, "free_h": 2.4, "dist": 150.0, "density": [1.0, .85, .7],
		"regions": ["suburbs"], "collider": {"cyl": Vector2(.2, 2.6)}})
	Props.register("yt_dash", {
		"build": _dash_mesh, "place": _dash_spots,
		"r": .5, "decal": true, "dist": 90.0, "density": [1.0, 1.0, 1.0], "regions": ["suburbs"]})
	Props.register("yt_flowers", {
		"build": _flower_meshes, "place": _flower_spots,
		"r": .6, "free_r": .4, "free_h": .4, "dist": 50.0, "density": [1.0, 1.0, 1.0], "regions": ["suburbs"]})

# ================================================================ the gardens: [x, z, hw, hd, cottage?]
static func _lots() -> Array:
	if not _lots_cache.is_empty(): return _lots_cache
	for b in CityMap.buildings:
		if b["house"]: _lots_cache.append([float(b["x"]), float(b["z"]), float(b["hw"]), float(b["hd"]), false])
	for z in ROWS:
		for x in COT_X:       # only where a cottage will stand (keep-clear spots, walkers' loops), so no empty fenced lot
			if CityMap.is_clear(x, z, 4.2) and not CityMap.in_the_way(x, z, 4.2): _lots_cache.append([x, z, COT_HW, COT_HD, true])
	return _lots_cache

# fence half sizes: an odd number of panels a side, so the gate (the middle panel) sits on the house's middle
static func _fence_half(h: float, extra: float) -> float:
	var n := 2 * int(ceil((h + extra - SEG * .5) / SEG)) + 1
	return n * SEG * .5

static func _lamp_near(p: Vector2, d: float) -> bool:
	for lp in CityMap.lamp_posts:
		if absf(lp.x - p.x) < d and absf(lp.y - p.y) < d: return true
	return false

# ================================================================ cottage
static func _cottage_meshes() -> Array:
	var out := []
	for v in WALLS.size():
		var m := Kit.mesher()
		var w := COT_HW * 2; var d := COT_HD * 2
		m.box(Vector3(0, -.45, 0), Vector3(w + .3, 1.3, d + .3), Color("c9bfa8"))          # stone footing (hides the slope)
		m.box(Vector3(0, 1.5, 0), Vector3(w, 2.8, d), WALLS[v])
		m.box(Vector3(0, 2.96, 0), Vector3(w + .1, .14, d + .1), Color("ffffff"))           # eave trim
		var roof := Color("c8603f") if v % 2 == 0 else Color("a9503a")
		m.extrude(PackedVector2Array([Vector2(-COT_HW - .45, 2.95), Vector2(COT_HW + .45, 2.95), Vector2(0, 4.75)]), -COT_HD - .4, COT_HD + .4, roof)
		m.box(Vector3(COT_HW * .45, 4.5, -COT_HD * .3), Vector3(.55, 1.3, .55), Color("b9a58a"))   # chimney
		m.box(Vector3(0, .1, COT_HD + .55), Vector3(1.8, .2, 1.1), Color("d8d0c0"))          # front step
		m.board(Vector3(0, 1.15, COT_HD + .02), 1.0, 2.0, DOORS[v])
		m.box(Vector3(.3, 1.1, COT_HD + .06), Vector3(.08, .08, .06), Color("e8c060"))       # knob
		for sx in [-1.0, 1.0]:                                                              # front + side window frames
			m.box(Vector3(sx * 2.2, 1.75, COT_HD + .03), Vector3(1.25, 1.15, .04), Color("ffffff"))
			m.box(Vector3(sx * (COT_HW + .03), 1.75, 0), Vector3(.04, 1.15, 1.25), Color("ffffff"))
			m.box(Vector3(sx * 2.2, 1.12, COT_HD + .12), Vector3(1.3, .08, .22), Color("ffffff"))   # sill
			m.box(Vector3(sx * 2.2, 1.24, COT_HD + .2), Vector3(1.1, .18, .22), Color("6aa24a"))   # window box
			m.box(Vector3(sx * 2.2 - .3, 1.38, COT_HD + .22), Vector3(.18, .1, .12), Color("f07ab0"))
			m.box(Vector3(sx * 2.2 + .25, 1.38, COT_HD + .2), Vector3(.18, .1, .12), Color("f2d04a"))
		m.layer = "night"; m.shade = false                                                  # the panes glow after dark
		var lit := Kit.tile_color(Color("ffdf9a"))
		for sx in [-1.0, 1.0]:
			m.board(Vector3(sx * 2.2, 1.75, COT_HD + .06), 1.0, .9, lit)
			m.move(Vector3(sx * (COT_HW + .06), 0, 0), sx * PI * .5)
			m.board(Vector3(0, 1.75, 0), 1.0, .9, lit)
			m.reset(); m.layer = "night"; m.shade = false
		out.append(m.commit())
	return out

static func _cottage_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for L in _lots():
		if not L[4]: continue
		var p := Vector2(L[0], L[1])
		if rect.has_point(p): out.append(Props.at(p, 0.0, int(CityMap.roll(p.x, p.y, "yt_cot") * WALLS.size())))
	return out

# ================================================================ fence
static func _fence_meshes() -> Array:
	Kit.tile("yt_picket", 32, 16, func(i: Image):
		i.fill(Color(0, 0, 0, 0))
		for k in 8:
			var x0 := k * 4
			Kit.p_rect(i, x0, 2, 3, 14, Color("fbfaf4"))
			Kit.p_rect(i, x0 + 1, 0, 1, 2, Color("fbfaf4"))
			Kit.p_rect(i, x0 + 2, 3, 1, 13, Color("e4e1d6")))         # a soft shadow side, no dark lines
	var m := Kit.mesher()
	m.box(Vector3(0, .28, 0), Vector3(SEG, .07, .05), Color("f4f2ea"))        # rails
	m.box(Vector3(0, .68, 0), Vector3(SEG, .07, .05), Color("f4f2ea"))
	m.box(Vector3(-SEG * .5, .3, 0), Vector3(.12, 1.25, .12), Color("ffffff"))  # post (deep: hides the slope)
	m.layer = "cut"
	m.board(Vector3(0, .37, .035), SEG, 1.1, "yt_picket", true)
	return [m.commit()]

static func _fence_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for L in _lots():
		var x: float = L[0]; var z: float = L[1]
		var fw := _fence_half(L[2], 2.0 if L[4] else 4.0); var fd := _fence_half(L[3], 2.5)
		var open_back := z < 240.0          # the first row's gardens open onto the airfield lot (the coast's horizon wall stands there)
		if not rect.grow(fw + fd).has_point(Vector2(x, z)): continue
		var nx := int(round(fw * 2.0 / SEG)); var nz := int(round(fd * 2.0 / SEG))
		for k in nx:
			var t := -fw + SEG * (k + .5)
			var back := Vector2(x + t, z - fd); var front := Vector2(x + t, z + fd)
			if rect.has_point(back) and not open_back: out.append(Props.at(back, 0.0))
			if rect.has_point(front) and k != int(nx / 2.0): out.append(Props.at(front, 0.0))   # the middle panel is the gate
		for k in nz:
			var t := -fd + SEG * (k + .5)
			if open_back and k == 0: continue
			for sx in [-1.0, 1.0]:
				var p := Vector2(x + sx * fw, z + t)
				if rect.has_point(p): out.append(Props.at(p, PI * .5))
	return out

# ================================================================ mailbox
static func _mailbox_mesh() -> Array:
	var out := []
	for c in [Color("d8453a"), Color("3a6fb0"), Color("3d8a4f")]:
		var m := Kit.mesher()
		m.box(Vector3(0, .45, 0), Vector3(.1, 1.1, .1), Color("8a6a48"))
		m.box(Vector3(0, 1.08, 0), Vector3(.34, .3, .5), c)
		m.box(Vector3(.19, 1.16, -.12), Vector3(.03, .2, .06), Color("f2d04a"))           # the flag
		out.append(m.commit())
	return out

static func _mailbox_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for L in _lots():
		var p := Vector2(L[0] + 2.1, L[1] + _fence_half(L[3], 2.5) + .45)
		if rect.has_point(p): out.append(Props.at(p, 0.0, int(CityMap.roll(p.x, p.y, "yt_mb") * 3.0)))
	return out

# ================================================================ street trees
static func _tree_meshes() -> Array:
	var rnd := Kit.mesher()                                         # a round green
	rnd.cyl(Vector3.ZERO, .17, 2.0, 5, Color("9a8a6a"), .13)
	rnd.cyl(Vector3(0, 1.8, 0), .75, .6, 7, Color("5f9642"), 1.3)
	rnd.cyl(Vector3(0, 2.4, 0), 1.3, .7, 7, Color("6aa24a"), 1.1)
	rnd.cyl(Vector3(0, 3.1, 0), 1.1, .5, 7, Color("74ae52"), .7)
	rnd.cone(Vector3(0, 3.6, 0), .7, .45, 7, Color("7cb456"))
	var cyp := Kit.mesher()                                           # an Antalya cypress
	cyp.cyl(Vector3.ZERO, .14, .7, 5, Color("9a8a6a"))
	cyp.cyl(Vector3(0, .5, 0), .75, 2.6, 6, Color("4f8a46"), .55)
	cyp.cone(Vector3(0, 3.1, 0), .55, 2.3, 6, Color("5a9650"))
	var org := Kit.mesher()                                           # a little orange tree
	org.cyl(Vector3.ZERO, .13, 1.4, 5, Color("9a8a6a"), .1)
	org.cyl(Vector3(0, 1.3, 0), .6, .5, 7, Color("62a24a"), 1.0)
	org.cyl(Vector3(0, 1.8, 0), 1.0, .6, 7, Color("6fae52"), .8)
	org.cone(Vector3(0, 2.4, 0), .8, .5, 7, Color("7ab85a"))
	for o in [Vector3(.9, 1.9, .3), Vector3(-.5, 2.3, .9), Vector3(.2, 1.7, -.92), Vector3(-.92, 1.8, -.2), Vector3(.55, 2.4, .5)]:
		org.box(o, Vector3(.18, .18, .18), Color("f39a2c"))
	return [rnd.commit(), cyp.commit(), org.commit()]

static func _tree_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for rz in ROADS_Z:
		for side in [-9.2, 9.2]:
			var x := -146.0
			while x <= 132.0:
				var p := Vector2(x, rz + side)
				if rect.has_point(p) and absf(x - 6.0) > 11.0 and not _lamp_near(p, 3.0):
					out.append(Props.at(p, CityMap.roll(p.x, p.y, "yt_ty") * TAU, int(CityMap.roll(p.x, p.y, "yt_tv") * 3.0)))
				x += 12.0
	var z := 214.0                                                    # the road through, both sides
	while z <= 334.0:
		var near := false
		for rz in ROADS_Z: near = near or absf(z - rz) < 10.0
		if not near:
			for sx in [-10.0, 10.0]:
				var p := Vector2(_ns_x(z) + sx, z)
				if rect.has_point(p) and not _lamp_near(p, 3.0): out.append(Props.at(p, 0.0, 1))    # cypress avenue
		z += 12.0
	return out

static func _ns_x(z: float) -> float:
	for i in NS_ROAD.size() - 1:
		var a: Vector2 = NS_ROAD[i]; var b: Vector2 = NS_ROAD[i + 1]
		if z >= a.y and z <= b.y: return lerpf(a.x, b.x, (z - a.y) / (b.y - a.y))
	return 6.0

# ================================================================ centre dashes
static func _dash_mesh() -> Array:
	var m := Kit.mesher()
	m.decal(Vector3.ZERO, 2.4, .2, Color("f2f0e6"))
	return [m.commit()]

static func _dash_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for rz in ROADS_Z:
		var x := -137.0
		while x <= 123.0:
			var p := Vector2(x, rz)
			if rect.has_point(p) and absf(x - 6.0) > 10.0: out.append(Props.at(p, 0.0))
			x += 6.0
	var z := 209.0
	while z <= 334.0:
		var near := false
		for rz in ROADS_Z: near = near or absf(z - rz) < 9.0
		var p := Vector2(_ns_x(z), z)
		if not near and rect.has_point(p): out.append(Props.at(p, PI * .5))
		z += 6.0
	return out

# ================================================================ flower beds
static func _flower_meshes() -> Array:
	var out := []
	for cols in [[Color("f07ab0"), Color("f2d04a")], [Color("e85a4a"), Color("ffffff")], [Color("b07ae0"), Color("f2a04a")]]:
		var m := Kit.mesher()
		m.box(Vector3(0, .08, 0), Vector3(2.2, .16, .7), Color("b8a888"))
		m.box(Vector3(0, .2, 0), Vector3(2.0, .12, .55), Color("5f9642"))
		for k in 6:
			m.box(Vector3(-.85 + k * .34, .32, -.12 + (k % 2) * .24), Vector3(.16, .12, .16), cols[k % 2])
		out.append(m.commit())
	return out

static func _flower_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for L in _lots():
		var fd := _fence_half(L[3], 2.5)
		for sx in [-1.0, 1.0]:
			var p := Vector2(L[0] + sx * (SEG * .5 + 1.6), L[1] + fd - .7)
			if rect.has_point(p): out.append(Props.at(p, 0.0, int(CityMap.roll(p.x, p.y, "yt_fl") * 3.0)))
	return out
