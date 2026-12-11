# 42_brick (8.4 "soul"): Midtown's old brick. Two / three floor brick buildings on Midtown's commercial streets (the
# edges that face x = -40 / 0 / 40 / 80 and z = 40, wherever there is free plaza and no house lot), each with a café /
# meyhane / kahvehane / çay bahçesi on the ground floor, its name in a neon sign, a big painted MURAL on a blank side
# wall and, on tall ones, a faded ghost-sign ad (LOKUM, SABUN, KOLONYA) on the other side. Out front: a sidewalk patio.
#   brick_bldg    the building (box collider), lit shop windows + some upper windows after dark
#   brick_front   the neon name sign over the shop window (glows at night; 📖 E · OKU the name)
#   brick_mural   8 murals painted in code: tulip, cat, sunset over the sea, neon wave, çay glass, Bandit, a girl with
#                 braids, nazar (meet: duvar resmi / lale / sokak kedisi / gün batımı / dalga)
#   brick_ghost   the faded painted ad high on the other side wall
#   brick_patio   3 tables x 2 chairs, umbrellas (kafe / çay bahçesi) or string lights that glow at night (meyhane /
#                 kahvehane), planter boxes along the front, a terracotta floor (meet: masa)
#   brick_menu    the chalkboard A-frame by the door: GÜNÜN MENÜSÜ
# For the people builder: BR.patio_seats() (const BR := preload("res://scripts/kinds/42_brick.gd")) = every patio
# chair: {pos: Vector2, y: seat height over the ground, yaw: the way a sitter faces (towards the table), site, table}.
# Sites: BR.sites() (cached, the same every launch; a site whose spot fails the real-city test is never built:
# BR.site_ok(s)). Murals go only on these buildings, never on city.glb walls (40_walls paints those).
extends RefCounted

const D := preload("res://scripts/kinds/40_dressing.gd")

# two sizes: 0 = 9 m front x 10 m deep (3 patio tables), 1 = 6.6 x 8 (2 tables) to fit round mission spots
const SW := [9.0, 6.6]      # front width
const SDP := [10.0, 8.0]    # depth
const SDOOR := [3.2, 2.0]   # the door's local x
const STABLES := [[-3.3, -1.15, 1.0], [-2.2, 0.0]]
const SSHOP := [[[-2.85, 2.7], [.15, 2.7]], [[-1.15, 3.5]]]     # shop windows [x, width]
const SUP := [[-2.8, 0.0, 2.8], [-2.1, 0.0, 2.1]]               # upper windows
const SET := 4.5            # front wall this far in from the kerb (the patio is the 2.4 m in front of it)
const PD := 2.4             # patio depth
const GF := 4.0             # the ground floor's top
const FH := 3.0             # an upper floor
const CHAIR := .62
const TZ := 1.0             # tables this far out from the wall
# brick tint, cornice / trim, shopfront frame
const COLS := [["d47a5a", "efe2c8", "3f7a64"], ["d9a272", "f4ead6", "8a3a44"], ["c4705e", "e6dcc6", "3a5a8a"]]
const SHOPS := ["kafe", "meyhane", "kahvehane", "cay_bahcesi"]
# neon plate, letters (per shop kind)
const NEON := [["2d5a8a", "8af4ff"], ["6a2a52", "ff8ac4"], ["3d5a3a", "ffe27a"], ["2d6a5a", "b0ff8a"]]
const GHOSTS := [["lokum", "efd4d8", "b0606e"], ["sabun", "dfe6ea", "5a78a0"], ["kolonya", "e2ead2", "6a8a4a"]]
const MURAL_WORD := ["lale", "sokak_kedisi", "gun_batimi", "dalga", "duvar_resmi", "duvar_resmi", "duvar_resmi", "duvar_resmi"]
const MW := 6.0             # mural size (square)

static var _sites: Array = []
static var _done := false
static var _ok := {}
static var _names: Array = []

static func register() -> void:
	_sites = []; _done = false; _ok = {}; _names = []
	var R := ["downtown"]
	Props.register("brick_bldg", {"build": func(): return _bldg_meshes(0), "place": func(r, g, c): return _bldg_spots(r, g, c, 0),
		"r": 5.0, "free": false, "overlap": false, "clear": false, "dist": 150.0, "density": [1.0, 1.0, 1.0], "regions": R,
		"collider": {"box": Vector3(SW[0], 7.6, SDP[0]), "layer": 96}})
	Props.register("brick_bldg_s", {"build": func(): return _bldg_meshes(1), "place": func(r, g, c): return _bldg_spots(r, g, c, 1),
		"r": 4.0, "free": false, "overlap": false, "clear": false, "dist": 150.0, "density": [1.0, 1.0, 1.0], "regions": R,
		"collider": {"box": Vector3(SW[1], 7.6, SDP[1]), "layer": 96}})
	# what glows at night (shop windows, lit windows, bulbs) is split off into kinds drawn within 90 m: it then joins the
	# night surface the shops of 40_ already have in those cells instead of adding a draw call per cell at 150 m
	Props.register("brick_lit", {"build": _lit_meshes, "place": _lit_spots, "r": .3, "free": false, "overlap": false,
		"clear": false, "dist": 90.0, "density": [1.0, 1.0, 1.0], "regions": R})
	Props.register("brick_bulbs", {"build": _bulb_meshes, "place": _bulb_spots, "r": .3, "free": false, "overlap": false,
		"clear": false, "dist": 90.0, "density": [1.0, 1.0, 1.0], "regions": R})
	Props.register("brick_patio", {"build": _patio_meshes, "place": _patio_spots, "r": 3.0, "free": false, "clear": false,
		"free_h": 2.6, "dist": 150.0, "density": [1.0, 1.0, 1.0], "regions": R})
	Props.register("brick_mural", {"build": _mural_meshes, "place": _mural_spots, "r": .3, "free": false, "overlap": false,
		"clear": false, "dist": 150.0, "density": [1.0, 1.0, 1.0], "regions": R})
	Props.register("brick_ghost", {"build": _ghost_meshes, "place": _ghost_spots, "r": .3, "free": false, "overlap": false,
		"clear": false, "dist": 150.0, "density": [1.0, 1.0, 1.0], "regions": R})
	Props.register("brick_front", {"build": _front_meshes, "place": _front_spots, "r": .3, "free": false, "overlap": false,
		"clear": false, "dist": 90.0, "density": [1.0, 1.0, 1.0], "regions": R})
	Props.register("brick_menu", {"build": _menu_mesh, "place": _menu_spots, "r": .3, "free": false, "overlap": false,
		"clear": false, "dist": 50.0, "density": [1.0, 1.0, 1.0], "regions": R})

# ================================================================ where
static func _right(yaw: float) -> Vector2: return Vector2(cos(yaw), -sin(yaw))

# local (x, z) of a site (z = 0 the front wall, +z out to the street) -> world (x, z)
static func _w(s: Dictionary, lx: float, lz: float) -> Vector2:
	return (s["front"] as Vector2) + (s["right"] as Vector2) * lx + (s["out"] as Vector2) * lz

static func _foot(ctr: Vector2, o: Vector2, w: float, d: float) -> Rect2:
	if absf(o.x) > .5: return Rect2(ctr - Vector2(d, w) * .5, Vector2(d, w))
	return Rect2(ctr - Vector2(w, d) * .5, Vector2(w, d))

static func sites() -> Array:
	if _done: return _sites
	_done = true
	CityMap.ensure()
	var taken: Array = []
	for b in Midtown.blocks():
		var r: Rect2 = b["rect"]; var c: Vector2 = b["c"]
		for o: Vector2 in [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]:
			var kerb := c + Vector2(o.x * r.size.x, o.y * r.size.y) * .5
			var st := kerb + o * CityMap.ROAD_HW
			if not CityMap.is_road(st.x, st.y): continue
			var al_dir := Vector2(-o.y, o.x)
			var got := 0
			for cand: Vector2 in [Vector2(-7, 0), Vector2(7, 0), Vector2(0, 0), Vector2(-8, 1), Vector2(8, 1), Vector2(-3, 1), Vector2(3, 1)]:
				var al := cand.x; var sz := int(cand.y)
				if al == 0.0 and got > 0: continue
				var front := kerb - o * SET + al_dir * al
				var ctr: Vector2 = front - o * float(SDP[sz]) * .5
				var foot := _foot(ctr, o, float(SW[sz]), float(SDP[sz]))
				var patio := _foot(front + o * PD * .5, o, float(SW[sz]), PD)
				if not _fits(r, foot, patio, taken): continue
				taken.append(foot.merge(patio)); got += 1
				var yaw := CityMap.yaw_of(o)
				var k := CityMap.roll(ctr.x, ctr.y, "brick_kind")
				_sites.append({"id": _sites.size(), "sz": sz, "c": ctr, "front": front, "out": o, "yaw": yaw, "right": _right(yaw),
					"foot": foot, "patio": patio, "shop": int(k * SHOPS.size()) % SHOPS.size(),
					"name": int(CityMap.roll(ctr.x, ctr.y, "brick_name") * 2.0) % 2,
					"col": int(CityMap.roll(ctr.y, ctr.x, "brick_col") * COLS.size()) % COLS.size(),
					"tall": CityMap.roll(ctr.x, ctr.y, "brick_tall") < .55})
	# the side walls: the open one gets the mural, a tall building's other open side the ghost sign
	for s in _sites:
		var sc := []
		for sg in [-1.0, 1.0]:
			var n := 0
			for d in [1.5, 3.5, 5.5]:
				var p: Vector2 = (s["c"] as Vector2) + (s["right"] as Vector2) * sg * (SW[s["sz"]] * .5 + d)
				if _open(p, taken): n += 1
			sc.append(n)
		var ms := 1.0 if sc[1] >= sc[0] else -1.0
		s["mural"] = ms if maxi(sc[0], sc[1]) >= 2 else 0.0
		s["ghost"] = -ms if s["tall"] and mini(sc[0], sc[1]) >= 2 else 0.0
		s["seats"] = []
		for tx: float in STABLES[s["sz"]]:
			for sg in [-1.0, 1.0]:
				(s["seats"] as Array).append({"pos": _w(s, tx + sg * CHAIR, TZ), "y": .45, "site": s["id"],
					"yaw": CityMap.yaw_of((s["right"] as Vector2) * -sg), "table": _w(s, tx, TZ)})
	return _sites

static func _fits(blk: Rect2, foot: Rect2, patio: Rect2, taken: Array) -> bool:
	var all := foot.merge(patio)
	if not blk.encloses(all): return false
	for bi in CityMap.buildings_in(all.grow(3.0)):
		var bd: Dictionary = CityMap.buildings[bi] if bi is int else bi
		if (bd["rect"] as Rect2).grow(1.0).intersects(all): return false
	for l in Midtown.lots():
		if (l["rect"] as Rect2).grow(1.0).intersects(all): return false
	for t: Rect2 in taken:
		if t.grow(1.0).intersects(all): return false
	var x := all.position.x + .8
	while x < all.end.x:
		var z := all.position.y + .8
		while z < all.end.y:
			if not CityMap.is_clear(x, z, 1.0) or CityMap.surface(x, z) != CityMap.SIDEWALK or CityMap.in_the_way(x, z, .6): return false
			z += 2.0
		x += 2.0
	return true

static func _open(p: Vector2, taken: Array) -> bool:
	if CityMap.surface(p.x, p.y) == CityMap.BUILDING or CityMap.building_at(p.x, p.y) >= 0: return false
	for t: Rect2 in taken:
		if t.has_point(p): return false
	return not Midtown.in_lot(p.x, p.y, .5)

# the real-city test, once per site per load (baked benches, palms, kiosks in the footprint or the patio)
static func site_ok(s: Dictionary) -> bool:
	var id: int = s["id"]
	if not _ok.has(id):
		var c: Vector2 = s["c"]
		var hw: float = SW[s["sz"]] * .5
		var ok := CityMap.is_free(c.x, c.y, hw - .4, 4.0)
		for lx in [-hw + 1.5, 0.0, hw - 1.5]:
			var p := _w(s, lx, PD * .5)
			ok = ok and CityMap.is_free(p.x, p.y, 1.1, 2.2)
		_ok[id] = ok
	return _ok[id]

# every piece of a site is planned in its building's cell: one cell (one baked mesh) per site, fewer draw calls
static func _in(rect: Rect2, p: Vector2) -> bool: return rect.has_point(p)

static func patio_seats() -> Array:
	var out := []
	for s in sites():
		if site_ok(s): out.append_array(s["seats"])
	return out

# ================================================================ spots
static func _bldg_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i, sz: int) -> Array:
	var out := []
	for s in sites():
		if s["sz"] == sz and _in(rect, s["c"]) and site_ok(s):
			out.append(Props.at(s["c"], s["yaw"], int(s["col"]) * 2 + (1 if s["tall"] else 0)))
	return out

static func _patio_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in sites():
		var p := _w(s, 0.0, PD * .5)
		if _in(rect, s["c"]) and site_ok(s):
			var a := Props.at(p, s["yaw"], int(s["shop"]) * 2 + int(s["sz"]))
			a["read"] = ["masa", "", "meet"]
			out.append(a)
	return out

static func _lit_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in sites():
		if _in(rect, s["c"]) and site_ok(s):
			out.append(Props.at(s["c"], s["yaw"], int(s["sz"]) * 6 + int(s["col"]) * 2 + (1 if s["tall"] else 0)))
	return out

static func _bulb_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in sites():
		var k: int = s["shop"]
		if (k == 1 or k == 2) and _in(rect, s["c"]) and site_ok(s):
			out.append(Props.at(_w(s, 0.0, PD * .5), s["yaw"], (k - 1) * 2 + int(s["sz"])))
	return out

static func _mural_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in sites():
		var sg: float = s["mural"]
		if sg == 0.0: continue
		var p: Vector2 = (s["c"] as Vector2) + (s["right"] as Vector2) * sg * (SW[s["sz"]] * .5 + .03)
		if _in(rect, s["c"]) and site_ok(s):
			var v: int = int(s["id"]) % 8
			var a := Props.at(p, CityMap.yaw_of((s["right"] as Vector2) * sg), v * 2 + (1 if s["tall"] else 0))
			a["read"] = [MURAL_WORD[v], "", "meet"]
			out.append(a)
	return out

static func _ghost_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in sites():
		var sg: float = s["ghost"]
		if sg == 0.0: continue
		var p: Vector2 = (s["c"] as Vector2) + (s["right"] as Vector2) * sg * (SW[s["sz"]] * .5 + .03)
		if _in(rect, s["c"]) and site_ok(s):
			var g: int = int(s["id"]) % GHOSTS.size()
			var a := Props.at(p, CityMap.yaw_of((s["right"] as Vector2) * sg), g * 2 + int(s["sz"]))
			a["read"] = [GHOSTS[g][0], Sehir.sign(GHOSTS[g][0])]
			out.append(a)
	return out

static func _front_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	var names := _shop_names()
	for s in sites():
		var p := _w(s, 0.0, .04)
		if _in(rect, s["c"]) and site_ok(s):
			var v: int = int(s["shop"]) * 2 + int(s["name"])
			var a := Props.at(p, s["yaw"], v * 2 + int(s["sz"]))
			a["read"] = [SHOPS[s["shop"]], names[v]]
			out.append(a)
	return out

static func _menu_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in sites():
		var p := _w(s, SDOOR[s["sz"]] + 1.05, .45)
		if _in(rect, s["c"]) and site_ok(s):
			var a := Props.at(p, float(s["yaw"]) - .25, s["shop"])
			a["read"] = ["gunun_menusu", Sehir.sign("gunun_menusu")]
			out.append(a)
	return out

static func _shop_names() -> Array:
	if _names.is_empty():
		for k in SHOPS:
			var n := Sehir.shop_names(k)
			for j in 2: _names.append(str(n[j % maxi(1, n.size())]) if n.size() else Sehir.sign(k))
	return _names

# ================================================================ tiles
static func _tiles() -> void:
	Kit.tile("brick_wall", 16, 16, func(i: Image):
		Kit.p_bricks(i, Color("d2d2d2"), Color("ffffff"), 4, 2)
		for k in 5: Kit.p_rect(i, (k * 7 + 1) % 13, [2, 8, 12, 4, 10][k], 3, 1, Color("c2c2c2")))
	Kit.tile("brick_win", 8, 16, func(i: Image):
		i.fill(Color("8aa4b8")); Kit.p_frame(i, Color("ece6da"))
		Kit.p_rect(i, 0, 7, 8, 1, Color("ece6da")); Kit.p_rect(i, 2, 2, 1, 4, Color("b4c8d6")))
	Kit.tile("brick_winl", 8, 16, func(i: Image):
		i.fill(Color("f6d48a")); Kit.p_frame(i, Color("ece6da"))
		Kit.p_rect(i, 0, 7, 8, 1, Color("ece6da")); Kit.p_rect(i, 2, 9, 4, 5, Color("f0c070")))
	Kit.tile("brick_shop", 16, 16, func(i: Image):         # the big shop window, lit at night
		i.fill(Color("f2cf86")); Kit.p_frame(i, Color("f8ecd0"))
		Kit.p_rect(i, 0, 4, 16, 1, Color("f8ecd0"))
		Kit.p_rect(i, 3, 9, 3, 7, Color("e0a860")); Kit.p_rect(i, 9, 10, 4, 6, Color("d89a58"))   # people / plants inside
		Kit.p_circle(i, 4.5, 8, 1.6, Color("e0a860")); Kit.p_circle(i, 11, 8.5, 2.2, Color("8aaa5a")))
	Kit.tile("brick_floor", 16, 8, func(i: Image):
		i.fill(Color("d08a62"))
		for y in 2:
			for x in 4:
				if (x + y) % 2 == 0: Kit.p_rect(i, x * 4, y * 4, 4, 4, Color("c27c56")))
	Kit.tile("brick_shrub", 16, 8, func(i: Image):
		i.fill(Color("5ea24c"))
		for k in 6: Kit.p_rect(i, (k * 5 + 2) % 15, (k * 3 + 1) % 7, 1, 1, [Color("f27aa0"), Color("ffe27a"), Color("78b860")][k % 3]))
	Kit.tile("brick_cloth0", 8, 8, func(i: Image):
		i.fill(Color("f4f1e8"))
		for y in 4:
			for x in 4:
				if (x + y) % 2 == 0: Kit.p_rect(i, x * 2, y * 2, 2, 2, Color("6a9ad0")))
	Kit.tile("brick_cloth1", 8, 8, func(i: Image):
		i.fill(Color("f4f1e8"))
		for y in 4:
			for x in 4:
				if (x + y) % 2 == 0: Kit.p_rect(i, x * 2, y * 2, 2, 2, Color("d0505a")))
	Kit.tile("brick_tavla", 8, 8, func(i: Image):
		i.fill(Color("c89a5a")); Kit.p_frame(i, Color("8a5a30")); Kit.p_rect(i, 4, 1, 1, 6, Color("8a5a30"))
		for k in 3: Kit.p_rect(i, 1 + k, 1, 1, 2, Color("f4efe4")); Kit.p_rect(i, 5 + k % 2, 5, 1, 2, Color("b03a3a")))
	for k in 4:
		var cols: Array = [["e85a5a", "f4efe4"], ["3a9ac0", "f4efe4"], ["5aa85a", "f4efe4"], ["f2b83a", "f4efe4"]][k]
		Kit.tile("brick_umb%d" % k, 24, 8, func(i: Image):
			for s in 6: Kit.p_rect(i, s * 4, 0, 4, 8, Color(cols[s % 2])))
	Kit.tile("brick_menu", 48, 64, func(i: Image):
		i.fill(Color("3f564c")); Kit.p_frame(i, Color("b08a5a"), 2)
		var a := Kit.text_image("GÜNÜN", {"px": 12, "fg": Color("f4f1e8"), "pad": 0})
		var b := Kit.text_image("MENÜSÜ", {"px": 12, "fg": Color("f4f1e8"), "pad": 0})
		i.blend_rect(a, Rect2i(Vector2i.ZERO, a.get_size()), Vector2i(maxi(2, (48 - a.get_width()) / 2), 4))
		i.blend_rect(b, Rect2i(Vector2i.ZERO, b.get_size()), Vector2i(maxi(2, (48 - b.get_width()) / 2), 4 + a.get_height()))
		for k in 4:                                         # chalk lines: today's dishes
			var y := 36 + k * 6
			Kit.p_rect(i, 7, y, 22 - (k % 2) * 6, 2, [Color("f4a0b8"), Color("f4f1e8"), Color("ffe08a"), Color("a8e0f0")][k])
			Kit.p_rect(i, 36, y, 6, 2, Color("ffe08a")))
	for v in 8: Kit.tile("brick_mural%d" % v, 32, 32, func(i: Image): _paint_mural(i, v))

# ---------------------------------------------------------------- the murals (32 x 32, flat bold shapes)
static func _tri(i: Image, a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	var x0 := maxi(0, int(floor(minf(a.x, minf(b.x, c.x))))); var x1 := mini(i.get_width() - 1, int(ceil(maxf(a.x, maxf(b.x, c.x)))))
	var y0 := maxi(0, int(floor(minf(a.y, minf(b.y, c.y))))); var y1 := mini(i.get_height() - 1, int(ceil(maxf(a.y, maxf(b.y, c.y)))))
	var area := (b - a).cross(c - a)
	if absf(area) < .001: return
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var p := Vector2(x + .5, y + .5)
			var w0 := (b - a).cross(p - a) / area; var w1 := (c - b).cross(p - b) / area; var w2 := (a - c).cross(p - c) / area
			if w0 >= 0 and w1 >= 0 and w2 >= 0: i.set_pixel(x, y, col)

static func _ell(i: Image, cx: float, cy: float, rx: float, ry: float, col: Color, ymax := 99.0) -> void:
	for y in i.get_height():
		if y + .5 > ymax: break
		for x in i.get_width():
			var dx := (x + .5 - cx) / rx; var dy := (y + .5 - cy) / ry
			if dx * dx + dy * dy <= 1.0: i.set_pixel(x, y, col)

static func _paint_mural(i: Image, v: int) -> void:
	match v:
		0:  # a giant Turkish tulip
			i.fill(Color("8fd0e8")); Kit.p_rect(i, 0, 28, 32, 4, Color("68b45a"))
			Kit.p_rect(i, 15, 13, 2, 16, Color("3f8f4a"))
			_tri(i, Vector2(16, 29), Vector2(6, 15), Vector2(15, 21), Color("4fa65a"))
			_tri(i, Vector2(16, 27), Vector2(26, 14), Vector2(17, 20), Color("4fa65a"))
			_ell(i, 16, 11, 6.5, 5.5, Color("d8343c"))
			_tri(i, Vector2(9.5, 11), Vector2(10.5, 1.5), Vector2(14.5, 9), Color("d8343c"))
			_tri(i, Vector2(13, 9), Vector2(16, 0.5), Vector2(19, 9), Color("e84a50"))
			_tri(i, Vector2(17.5, 9), Vector2(21.5, 1.5), Vector2(22.5, 11), Color("d8343c"))
			_ell(i, 16, 12, 2.5, 3, Color("f06a72"))
		1:  # a ginger cat
			i.fill(Color("3aa89a"))
			_tri(i, Vector2(6, 15), Vector2(8, 3), Vector2(15, 11), Color("e89a3c"))
			_tri(i, Vector2(26, 15), Vector2(24, 3), Vector2(17, 11), Color("e89a3c"))
			_tri(i, Vector2(8.5, 12), Vector2(9, 6), Vector2(12.5, 10.5), Color("f4a0a8"))
			_tri(i, Vector2(23.5, 12), Vector2(23, 6), Vector2(19.5, 10.5), Color("f4a0a8"))
			_ell(i, 16, 18, 10.5, 8.5, Color("e89a3c"))
			for x in [13, 16, 19]: Kit.p_rect(i, x, 10 + (0 if x == 16 else 1), 1, 3, Color("c27428"))
			_ell(i, 16, 23, 4.5, 2.6, Color("f8f0e0"))
			_ell(i, 11.5, 17, 2.4, 2.4, Color("c8e05a")); _ell(i, 20.5, 17, 2.4, 2.4, Color("c8e05a"))
			Kit.p_rect(i, 11, 15, 1, 4, Color("3a3a44")); Kit.p_rect(i, 20, 15, 1, 4, Color("3a3a44"))
			_tri(i, Vector2(14.5, 20.5), Vector2(17.5, 20.5), Vector2(16, 22.5), Color("e86a8a"))
			for y in [21, 23]:
				Kit.p_rect(i, 3, y, 6, 1, Color("f8f0e0")); Kit.p_rect(i, 23, y, 6, 1, Color("f8f0e0"))
		2:  # sunset over the sea
			Kit.p_bands(i, Color("ffc070"), Color("e0688a"), 4)
			_ell(i, 16, 19, 8, 8, Color("ffe27a"), 19.0)
			Kit.p_rect(i, 0, 19, 32, 13, Color("3a6ab0"))
			for y in [21, 24, 27, 30]: Kit.p_rect(i, (y * 5) % 9, y, 32, 1, Color("5a8ad0"))
			for k in 5: Kit.p_rect(i, 11 + k, 20 + k * 2, 10 - k * 2, 1, Color("ffe27a"))
			for p in [Vector2i(6, 6), Vector2i(8, 5), Vector2i(10, 6), Vector2i(23, 9), Vector2i(25, 8), Vector2i(27, 9)]: i.set_pixel(p.x, p.y, Color("fff4e0"))
		3:  # an abstract neon wave
			i.fill(Color("4a3a8a"))
			var cols := [Color("ff5aa8"), Color("5ae0f0"), Color("f0e05a")]
			for x in 32:
				for k in 3:
					var y := int(round(8.0 + k * 8.0 + 3.5 * sin(x * .38 + k * 1.9)))
					Kit.p_rect(i, x, y, 1, 3, cols[k])
			for p in [Vector2i(4, 3), Vector2i(20, 2), Vector2i(28, 5), Vector2i(12, 29)]: i.set_pixel(p.x, p.y, Color("f4f1ff"))
		4:  # a çay glass on its saucer
			i.fill(Color("f2c94c"))
			_ell(i, 16, 27, 11, 2.6, Color("c8382f")); _ell(i, 16, 26.6, 8, 1.4, Color("e05a4a"))
			for y in range(8, 26):
				var t := (y - 8) / 17.0
				var rx := 6.5 - 2.6 * sin(t * PI * .9) + (1.2 * t if t > .6 else 0.0)
				Kit.p_rect(i, int(round(16 - rx)), y, int(round(rx * 2)), 1, Color("c25a2a") if y > 10 else Color("eef4f6"))
			Kit.p_rect(i, 12, 12, 1, 9, Color("e8925a"))
			for k in 3: Kit.p_rect(i, 14 + (k % 2) * 2, 2 + k * 2, 2, 2, Color("fff8e8"))
			Kit.p_rect(i, 26, 21, 3, 3, Color("fffaf0"))
		5:  # Bandit, the black dog, with his red collar
			i.fill(Color("ee94b0"))
			_ell(i, 8, 16, 3.2, 6.5, Color("2e333e")); _ell(i, 24, 16, 3.2, 6.5, Color("2e333e"))
			_ell(i, 16, 16, 8, 8.5, Color("3a404c"))
			_ell(i, 16, 22, 4.6, 3.4, Color("4c5260"))
			_ell(i, 16, 19.8, 2.2, 1.3, Color("23262e"))
			_ell(i, 12.5, 14.5, 1.7, 1.7, Color("f4efe4")); _ell(i, 19.5, 14.5, 1.7, 1.7, Color("f4efe4"))
			i.set_pixel(12, 14, Color("6a4a2a")); i.set_pixel(13, 15, Color("6a4a2a")); i.set_pixel(19, 14, Color("6a4a2a")); i.set_pixel(20, 15, Color("6a4a2a"))
			Kit.p_rect(i, 15, 24, 3, 2, Color("e86a8a"))
			Kit.p_rect(i, 9, 26, 15, 2, Color("d8343c")); _ell(i, 16, 29.5, 1.6, 1.6, Color("f2c94c"))
		6:  # a girl with braids in profile, in front of a big sun
			i.fill(Color("f4b88a")); _ell(i, 19, 12, 10, 10, Color("ffe08a"))
			var ink := Color("2d4a7a")
			_ell(i, 14, 13, 6, 7, ink); Kit.p_rect(i, 12, 19, 5, 5, ink); _ell(i, 14, 31, 11, 6, ink)
			i.set_pixel(20, 13, ink); i.set_pixel(20, 14, ink); i.set_pixel(21, 15, ink); i.set_pixel(20, 16, ink); i.set_pixel(19, 18, ink)
			for k in 4: _ell(i, 8.5 - (1 if k == 2 else 0), 17.5 + k * 2.6, 1.7, 1.5, ink)
			_ell(i, 8, 28, 1.4, 1.1, Color("e86a8a"))
			for p in [Vector2i(26, 24), Vector2i(28, 26), Vector2i(24, 27)]: i.set_pixel(p.x, p.y, Color("fff4e0"))
		7:  # nazar, the blue eye
			i.fill(Color("e86a50"))
			_ell(i, 16, 16, 13, 13, Color("2a5ab8")); _ell(i, 16, 16, 10, 10, Color("f4f1e8"))
			_ell(i, 16, 16, 7, 7, Color("7ec8f0")); _ell(i, 16, 16, 4, 4, Color("23305a"))
			_ell(i, 14, 14, 1.3, 1.3, Color("ffffff"))
			for k in 8: i.set_pixel(int(16 + 15 * cos(k * TAU / 8.0)), int(16 + 15 * sin(k * TAU / 8.0)), Color("ffe27a"))

# ================================================================ meshes
# a wall of brick panels (2 m tiles): origin o = its bottom-left seen from outside, u = right, n faces out
static func _wall(m: Kit.Mesher, o: Vector3, u: Vector3, w: float, h: float, tint: Color) -> void:
	var nx := maxi(1, int(round(w / 2.0))); var ny := maxi(1, int(round(h / 2.0)))
	var pw := w / nx; var ph := h / ny
	for j in ny:
		for k in nx:
			var a := o + u * (k * pw) + Vector3.UP * (j * ph)
			m.quad(a, a + u * pw, a + u * pw + Vector3.UP * ph, a + Vector3.UP * ph, ["brick_wall", tint])

static func _win(m: Kit.Mesher, c: Vector3, w: float, h: float, lit: bool, trim: Color) -> void:
	var was := m.layer
	if lit: m.layer = "night"
	m.board(c, w, h, "brick_winl" if lit else "brick_win")
	m.layer = was
	m.box(Vector3(c.x, c.y + h * .5 + .1, c.z + .03), Vector3(w + .24, .2, .1), trim)      # stone lintel
	m.box(Vector3(c.x, c.y - h * .5 - .05, c.z + .05), Vector3(w + .16, .1, .14), trim)    # sill

static func _bldg_meshes(sz: int) -> Array:
	_tiles()
	var out := []
	for ci in COLS.size():
		for tall in [false, true]: out.append(_split(_bldg(ci, tall, sz), false))
	return out

static func _lit_meshes() -> Array:
	_tiles()
	var out := []
	for sz in 2:
		for ci in COLS.size():
			for tall in [false, true]: out.append(_split(_bldg(ci, tall, sz), true))
	return out

static func _bulb_meshes() -> Array:
	_tiles()
	var out := []
	for k in [1, 2]:
		for sz in 2: out.append(_split(_patio(k, sz), true))
	return out

# the solid part of a mesh, or its night (glowing) part
static func _split(mesh: ArrayMesh, night: bool) -> ArrayMesh:
	var nm := Kit.mat("night"); var out := ArrayMesh.new()
	for i in mesh.get_surface_count():
		var mt := mesh.surface_get_material(i)
		if (mt == nm) != night: continue
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(i))
		out.surface_set_material(out.get_surface_count() - 1, mt)
	return out

static func _bldg(ci: int, tall: bool, sz: int) -> ArrayMesh:
	var BW: float = SW[sz]; var BD: float = SDP[sz]; var DOOR: float = SDOOR[sz]
	var C: Array = COLS[ci]
	var tint := Color(C[0]); var trim := Color(C[1]); var frame := Color(C[2])
	var m := Kit.mesher()
	var floors := 2 if tall else 1
	var top := GF + floors * FH
	var hx := BW * .5; var hz := BD * .5
	_wall(m, Vector3(-hx, 0, hz), Vector3.RIGHT, BW, top, tint)              # front
	_wall(m, Vector3(hx, 0, -hz), Vector3.LEFT, BW, top, tint)               # back
	_wall(m, Vector3(hx, 0, hz), Vector3.FORWARD, BD, top, tint)             # right (+x)
	_wall(m, Vector3(-hx, 0, -hz), Vector3.BACK, BD, top, tint)              # left (-x)
	m.box(Vector3(0, top - .05, 0), Vector3(BW - .02, .1, BD - .02), {"top": Color("a8a296"), "side": null})
	m.box(Vector3(0, top + .25, 0), Vector3(BW + .3, .5, BD + .3), {"side": trim, "top": Color("bdb6a8")})    # cornice
	m.box(Vector3(0, GF - .1, hz + .08), Vector3(BW + .1, .2, .16), trim)                                     # floor band
	m.box(Vector3(-1.5, top + .9, -1.5), Vector3(1.4, .8, 1.2), Color("c8ccd0"))                             # rooftop box
	m.box(Vector3(1.8, top + .5, 2.0), Vector3(.5, .5, .5), Color("b8bcc0"))
	# the shopfront: frame, two big windows, a glass door, the band the neon sign sits on
	var fz := hz + .02
	m.board(Vector3(0, 1.45, fz), BW - .4, 2.9, frame)
	var was := m.layer
	m.layer = "night"
	for W: Array in SSHOP[sz]: m.board(Vector3(W[0], 1.6, fz + .01), W[1], 2.1, "brick_shop")
	m.board(Vector3(DOOR, 1.15, fz + .01), .95, 2.3, "brick_winl")
	m.layer = was
	m.box(Vector3(0, .2, fz + .05), Vector3(BW - .4, .4, .08), frame.darkened(.15))                          # kick plate
	m.box(Vector3(0, 3.35, fz + .02), Vector3(BW - .2, .9, .04), trim)                                       # sign band
	# upper floors: three tall windows on the front, three plain ones at the back
	for f in floors:
		var y := GF + f * FH + 1.5
		for k in 3:
			var x: float = SUP[sz][k]; var ww := 1.0 if sz == 0 else .9
			_win(m, Vector3(x, y, hz + .02), ww, 1.6, (f + k + ci) % 3 == 1, trim)
			m.move(Vector3.ZERO, PI)
			_win(m, Vector3(x, y, hz + .02), ww, 1.6, (f + k + ci) % 4 == 2, trim)
			m.reset()
	return m.commit()

static func _front_meshes() -> Array:
	_tiles()
	var out := []
	var names := _shop_names()
	for v in names.size():
		var k: int = v / 2
		var tn := D.dressing_text("brick_neon%d" % v, names[v], Color(NEON[k][0]), Color(NEON[k][1]), 16, Color(0, 0, 0, 0), Color(NEON[k][1]))
		for sz in 2:
			var h := .66
			var w := D.dressing_aspect(tn) * h
			if w > SW[sz] - .6: h *= (SW[sz] - .6) / w; w = SW[sz] - .6
			var m := Kit.mesher()
			m.box(Vector3(0, 3.35, -.01), Vector3(w + .16, h + .16, .06), Color("4a4e58"))
			m.layer = "night"
			m.board(Vector3(0, 3.35, .03), w, h, tn)
			out.append(m.commit())
	return out

static func _mural_meshes() -> Array:
	_tiles()
	var out := []
	for v in 8:
		for tall in [false, true]:
			var m := Kit.mesher(); m.shade = false
			var y := .8 if not tall else 1.6
			m.board(Vector3(0, y + MW * .5, 0), MW, MW, "brick_mural%d" % v)
			out.append(m.commit())
	return out

static func _ghost_meshes() -> Array:
	_tiles()
	var out := []
	for G in GHOSTS:
		var bg := Color(G[1]); var fg := Color(G[2]).lerp(bg, .3)
		var tn := D.dressing_text("brick_ghost_" + str(G[0]), Sehir.sign(str(G[0])), bg, fg, 16, Color(0, 0, 0, 0), fg.lerp(bg, .4))
		for sz in 2:
			var h := 1.6
			var w := D.dressing_aspect(tn) * h
			if w > SDP[sz] - 1.6: h *= (SDP[sz] - 1.6) / w; w = SDP[sz] - 1.6
			var m := Kit.mesher(); m.shade = false
			m.board(Vector3(0, GF + FH + 1.75, 0), w, h, tn)       # high on a tall (3 floor) wall, over any neighbour
			out.append(m.commit())
	return out

static func _menu_mesh() -> Array:
	_tiles()
	var out := []
	for k in SHOPS.size():
		var m := Kit.mesher()
		var wood := Color("a8763e")
		# an A-frame: two boards leaning together
		var hw := .3; var t := .2
		m.quad(Vector3(-hw, 0, t), Vector3(hw, 0, t), Vector3(hw, .9, .02), Vector3(-hw, .9, .02), "brick_menu")
		m.quad(Vector3(hw, 0, -t), Vector3(-hw, 0, -t), Vector3(-hw, .9, -.02), Vector3(hw, .9, -.02), wood)
		m.box(Vector3(0, .92, 0), Vector3(hw * 2 + .06, .05, .08), wood)
		m.box(Vector3(0, .9, 0), Vector3(.2, .06, .04), Color(NEON[k][1]).darkened(.2))
		out.append(m.commit())
	return out

# ---------------------------------------------------------------- the patio (origin = its middle, the wall at z = -PD/2)
static func _chair(m: Kit.Mesher, x: float, z: float, face: float, col: Color, stool: bool) -> void:
	m.box(Vector3(x, .45, z), Vector3(.42, .05, .42), col)
	for dz in [-.17, .17]: m.box(Vector3(x, .21, z + dz), Vector3(.36, .42, .04), {"side": col.darkened(.2), "top": null})
	if not stool: m.box(Vector3(x - face * .19, .72, z), Vector3(.04, .5, .4), col)

static func _patio_meshes() -> Array:
	_tiles()
	var out := []
	for k in SHOPS.size():
		for sz in 2: out.append(_split(_patio(k, sz), false))
	return out

static func _patio(k: int, sz: int) -> ArrayMesh:
	var BW: float = SW[sz]; var DOOR: float = SDOOR[sz]; var TABLES: Array = STABLES[sz]
	var m := Kit.mesher()
	var z0 := -PD * .5                         # the wall
	var lights := k == 1 or k == 2             # meyhane / kahvehane: string lights; kafe / çay bahçesi: umbrellas
	var chair_col: Color = [Color("3a9aa8"), Color("a8763e"), Color("b88a52"), Color("4f9a58")][k]
	var top = [Color("f4f1e8"), "brick_cloth0", "brick_cloth1", Color("e8e2d2")][k]
	# terracotta floor + planter boxes with shrubs along the front (gap at the door)
	m.layer = "solid"; m.shade = false
	m.quad(Vector3(-BW * .5 + .2, .03, z0 + PD - .05), Vector3(DOOR - .7, .03, z0 + PD - .05), Vector3(DOOR - .7, .03, z0), Vector3(-BW * .5 + .2, .03, z0), "brick_floor")
	m.shade = true
	for px: float in TABLES:
		m.box(Vector3(px, .22, z0 + 2.05), Vector3(2.0, .44, .42), {"side": Color("9a7650"), "top": Color("6a5236")})
		m.box(Vector3(px, .58, z0 + 2.05), Vector3(1.9, .3, .36), "brick_shrub")
	for tx: float in TABLES:
		var tz := z0 + TZ
		m.cyl(Vector3(tx, .72, tz), .4, .04, 6, {"side": Color("d8d2c6"), "top": top})
		m.box(Vector3(tx, .36, tz), Vector3(.06, .72, .06), Color("6a6e78"))
		m.box(Vector3(tx, .02, tz), Vector3(.4, .04, .4), Color("6a6e78"))
		for sg in [-1.0, 1.0]: _chair(m, tx + sg * CHAIR, tz, -sg, chair_col, k == 2)
		if k == 2: m.box(Vector3(tx, .77, tz), Vector3(.34, .04, .26), "brick_tavla")          # a tavla board
		elif k == 1: m.cyl(Vector3(tx + .1, .76, tz - .05), .05, .14, 5, Color("e8f0f4"))      # a glass
		else: m.cyl(Vector3(tx - .08, .76, tz + .06), .04, .09, 5, Color("c25a2a"))            # a çay
		if not lights:
			m.box(Vector3(tx, 1.45, tz), Vector3(.05, 1.45, .05), Color("e8e2d2"))
			m.cyl(Vector3(tx, 2.1, tz), 1.0, .42, 6, {"side": "brick_umb%d" % ((k * 2 + int(tx + 4.0)) % 4), "top": null}, .06)
			for j in 6:                                        # its underside (seen when she walks under it)
				var d0 := Vector3(sin(TAU * j / 6.0), 0, cos(TAU * j / 6.0)); var d1 := Vector3(sin(TAU * (j + 1) / 6.0), 0, cos(TAU * (j + 1) / 6.0))
				var bs := Vector3(tx, 2.1, tz); var tp := Vector3(tx, 2.52, tz)
				m.quad(bs + d1, bs + d0, tp + d0 * .06, tp + d1 * .06, Color("e8e2d2"))
	if lights:
		var pe: float = TABLES[TABLES.size() - 1] + 1.15
		var poles := [Vector3(-BW * .5 + .3, 0, z0 + 2.05), Vector3(pe, 0, z0 + 2.05)]
		for p: Vector3 in poles: m.box(p + Vector3(0, 1.35, 0), Vector3(.07, 2.7, .07), Color("5a5e66"))
		var strands := [[Vector3(-BW * .5 + .3, 2.65, z0 + 2.05), Vector3(pe, 2.65, z0 + 2.05)],
			[Vector3(-1.2, 3.0, z0 + .05), Vector3(-BW * .5 + .3, 2.65, z0 + 2.05)],
			[Vector3(-1.2, 3.0, z0 + .05), Vector3(pe, 2.65, z0 + 2.05)],
			[Vector3(-BW * .5 + .4, 3.0, z0 + .05), Vector3(-BW * .5 + .3, 2.65, z0 + 2.05)],
			[Vector3(pe - .05, 3.0, z0 + .05), Vector3(pe, 2.65, z0 + 2.05)]]
		var bulb := Kit.tile_color(Color("ffd88a"))
		for S in strands:
			var a: Vector3 = S[0]; var b: Vector3 = S[1]
			var mid := (a + b) * .5 - Vector3(0, .25, 0)            # it sags
			for seg in [[a, mid], [mid, b]]:
				var p0: Vector3 = seg[0]; var p1: Vector3 = seg[1]
				m.quad(p0, p1, p1 + Vector3(0, .025, 0), p0 + Vector3(0, .025, 0), Color("4a4e56"))
				m.quad(p1, p0, p0 + Vector3(0, .025, 0), p1 + Vector3(0, .025, 0), Color("4a4e56"))
			var n := maxi(2, int(a.distance_to(b) / .8))
			m.layer = "night"
			for j in range(1, n):
				var t := j / float(n)
				var p := a.lerp(b, t) - Vector3(0, .25 * (1.0 - absf(t * 2.0 - 1.0)) + .06, 0)
				m.box(p, Vector3(.07, .09, .07), {"side": bulb, "top": null})
			m.layer = "solid"
	return m.commit()
