# 41_victorian (8.4 "soul"): Midtown's painted ladies. Colourful two-floor Victorian houses (gable or turret, a porch
# with posts and steps, a bay window, white trim) in 7 paint schemes, mixed with small 3-4 floor apartment blocks with a
# fire escape. They stand on Midtown's house lots (Midtown.lots(): 52_ already put the lawn, the path and the hedge in
# the yard) and on a few quiet lots elsewhere downtown (picket fence + lawn of our own there).
#   vic_porch   deck + steps + railing (collider .42 m: she just steps up), a porch swing / a bike / a ginger cat / pots
#   vic_house   the house body (solid box collider); porch roof + posts; lit windows and a porch lamp after dark
#   vic_apt     the apartment block (solid box collider), fire escape on the front, lit windows after dark
#   vic_stoop   the apartment's front steps (collider .3 m)
#   vic_fence   white picket fences between the yards (side) and, off Midtown, across the front with a gate gap
#   vic_yard    mailbox, SATILIK / KİRALIK sign, flower pots; vic_plate: the blue enamel house number by the door
#   vic_lawn    the lawn + path on the lots outside Midtown (inside, 52_'s canopy_lawn does it)
extends RefCounted

const D := 5.2              # house body depth
const W := 5.6              # house body width
const SH := .9              # the body sits this far to one side of the lot (door on the path, bay / turret beside)
const AD := 7.0             # apartment depth
const AW := 6.8
const SCHEMES := [          # body, trim, door / accent, roof
	["9fd8c0", "fbf6ea", "c0505a", "6c7a8c"],    # mint
	["b9a3d6", "fff4e6", "4f8a6a", "6a5f80"],    # lilac
	["dcb24c", "f6f1e4", "2f6f8a", "8a5a48"],    # mustard
	["8fc0e4", "fffaf0", "d8784a", "5f6f86"],    # sky blue
	["eb9a84", "f8f3e8", "3f7a8c", "6c5850"],    # salmon
	["efe2c0", "3f8a7c", "a84848", "7a4c44"],    # cream with green trim
	["6fb8b0", "f4e8d4", "e0a03c", "5a6070"]]    # teal
const APTS := [["d98c5f", "f2e8d8"], ["c9b48a", "fbf4e6"], ["8fa8a0", "f4efe2"], ["c46e56", "efe4d0"]]   # plaster / brick, trim
const NUMS := ["3", "7", "12", "24", "9"]

static var _ok := {}        # lot id -> passed the real-city test (once per load)
static var _extra: Array = []
static var _extra_done := false

static func register() -> void:
	_ok = {}; _extra = []; _extra_done = false
	# porch first: it and the house both record their spot, so later kinds keep off the deck and out of the walls
	Props.register("vic_porch", {"build": _porch_meshes, "place": _porch_spots, "r": 1.2, "free": false,
		"free_h": 1.0, "dist": 150.0, "density": [1.0, 1.0, 1.0], "regions": ["downtown"],
		"collider": {"box": Vector3(3.6, .42, 2.0)}})
	Props.register("vic_house", {"build": _house_meshes, "place": _house_spots, "r": 2.4, "free": false,
		"free_h": 6.0, "dist": 150.0, "density": [1.0, 1.0, 1.0], "regions": ["downtown"],
		"collider": {"box": Vector3(W, 6.0, D), "layer": 96}})
	Props.register("vic_apt", {"build": _apt_meshes, "place": _apt_spots, "r": 3.2, "free": false,
		"free_h": 8.0, "dist": 150.0, "density": [1.0, 1.0, 1.0], "regions": ["downtown"],
		"collider": {"box": Vector3(AW, 8.6, AD), "layer": 96}})
	Props.register("vic_stoop", {"build": _stoop_mesh, "place": _stoop_spots, "r": .7, "free": false, "overlap": false,
		"dist": 150.0, "density": [1.0, 1.0, 1.0], "regions": ["downtown"], "collider": {"box": Vector3(1.8, .3, 1.0)}})
	Props.register("vic_fence", {"build": _fence_meshes, "place": _fence_spots, "r": .4, "free": false, "overlap": false, "claim": .8,
		"dist": 150.0, "density": [1.0, 1.0, 1.0], "regions": ["downtown"]})
	Props.register("vic_yard", {"build": _yard_meshes, "place": _yard_spots, "r": .3, "free": false, "overlap": false,
		"dist": 50.0, "density": [1.0, 1.0, 1.0], "regions": ["downtown"]})
	Props.register("vic_plate", {"build": _plate_meshes, "place": _plate_spots, "r": .2, "free": false, "overlap": false,
		"lift": 2.25, "dist": 50.0, "density": [1.0, 1.0, 1.0], "regions": ["downtown"]})
	Props.register("vic_lawn", {"build": _lawn_mesh, "place": _lawn_spots, "r": 1.0, "decal": true,
		"dist": 90.0, "density": [1.0, 1.0, 1.0], "regions": ["downtown"]})

# ================================================================ lots
static func _apt(l: Dictionary) -> bool: return int(l["id"]) % 4 == 2 or (l.get("extra", false) and int(l["id"]) % 3 == 0)
static func _side(l: Dictionary) -> float:
	return 1.0 if CityMap.roll((l["door"] as Vector2).x, (l["door"] as Vector2).y, "vic_side") < .5 else -1.0
static func _right(l: Dictionary) -> Vector2:
	var y := float(l["yaw"]); return Vector2(cos(y), -sin(y))

# Midtown's lots + a few quiet lots elsewhere downtown (the same shape, made here the way Midtown makes its own)
static func _all() -> Array:
	return Midtown.lots() + _extras()

static func _extras() -> Array:
	if _extra_done: return _extra
	_extra_done = true
	CityMap.ensure()
	var n := 1000
	for b in CityMap.blocks:
		if b["west"] or str(b["special"]) != "": continue
		var r: Rect2 = b["rect"]; var c: Vector2 = b["c"]
		if Midtown.RECT.intersects(r.grow(4.0)) or CityMap.region_of(c.x, c.y) != "downtown": continue
		for o: Vector2 in [Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)]:
			var ns := absf(o.x) > .5
			var kerb: float = (r.position.x if o.x < 0 else r.end.x) if ns else (r.position.y if o.y < 0 else r.end.y)
			var sc := c + o * (absf(kerb - (c.x if ns else c.y)) + CityMap.ROAD_HW)
			if CityMap.has_traffic(sc.x, sc.y) or CityMap.surface(sc.x, sc.y) != CityMap.ROAD: continue
			var al := Vector2(-o.y, o.x)
			for k: float in [-9.0, 9.0]:
				var mid := (c + al * k)
				var kp := Vector2(kerb, mid.y) if ns else Vector2(mid.x, kerb)
				var p0 := kp - o * Midtown.HOUSE1; var p1 := kp - o * Midtown.YARD0
				var half := al.abs() * Midtown.LOT_W * .5
				var lot := Rect2(p0.min(p1) - half, (p1 - p0).abs() + half * 2.0)
				if not EskiSehir.on_lot(mid) and Midtown._blocked(lot): continue
				var y0 := kp - o * Midtown.YARD0; var y1 := kp - o * Midtown.YARD1; var h1 := kp - o * Midtown.HOUSE1
				_extra.append({"id": n, "extra": true, "rect": lot, "yard": Rect2(y0.min(y1) - half, (y1 - y0).abs() + half * 2.0),
					"house": Rect2(y1.min(h1) - half, (h1 - y1).abs() + half * 2.0), "out": o, "yaw": CityMap.yaw_of(o),
					"gate": y0, "door": y1})
				n += 1
	# a few, spread out: keep every other one, at most 8
	var keep := []
	for i in _extra.size():
		if i % 2 == 0 and keep.size() < 8: keep.append(_extra[i])
	_extra = keep.filter(func(l): return not EskiSehir.on_lot((l["rect"] as Rect2).get_center()))      # 9.3: Old Sacramento stands there
	return _extra

# the body's centre (houses: beside the porch side; apartments: centred)
static func _body(l: Dictionary) -> Vector2:
	var o: Vector2 = l["out"]; var d: Vector2 = l["door"]
	if _apt(l): return d - o * (AD * .5 + 1.0)
	return d - o * (D + .0) + _right(l) * (SH * _side(l))

# lots whose middle is in this cell and whose house fits the real city (tested once per lot)
static func _lots_in(rect: Rect2) -> Array:
	var out := []
	for l in _all():
		var b := _body(l)
		if not rect.has_point(b): continue
		var id := int(l["id"])
		if not _ok.has(id):
			var ap := _apt(l)
			_ok[id] = CityMap.is_free(b.x, b.y, (AW if ap else W) * .5 - .3, 4.0) \
				and CityMap.is_free((l["door"] as Vector2).x - (l["out"] as Vector2).x * 1.3, (l["door"] as Vector2).y - (l["out"] as Vector2).y * 1.3, 1.0, 2.0)
		if _ok[id]: out.append(l)
	return out

static func _scheme(l: Dictionary) -> int:
	return int(CityMap.roll((l["door"] as Vector2).x, (l["door"] as Vector2).y, "vic_scheme") * SCHEMES.size()) % SCHEMES.size()

# ================================================================ tiles (flat, clean, mid tones)
static func _tiles() -> void:
	Kit.tile("vic_siding", 8, 32, func(i: Image):
		i.fill(Color("ffffff"))
		for y in range(3, 32, 4): Kit.p_rect(i, 0, y, 8, 1, Color("d6d6d6")))
	Kit.tile("vic_shingle", 16, 16, func(i: Image):
		i.fill(Color("ffffff"))
		for y in range(0, 16, 4):
			for x in range(0, 16, 4):
				var ox := 2 if (y / 4) % 2 == 1 else 0
				Kit.p_rect(i, (x + ox) % 16, y + 3, 3, 1, Color("d2d2d2"))
				_w(i, (x + ox + 3) % 16, y + 2, Color("d2d2d2")))
	Kit.tile("vic_roof", 16, 16, func(i: Image):
		i.fill(Color("ffffff"))
		for y in range(3, 16, 4): Kit.p_rect(i, 0, y, 16, 1, Color("cfcfcf"))
		for y in range(0, 16, 4):
			for x in range(1 + (y / 4 % 2) * 3, 16, 6): _w(i, x, y + 1, Color("e4e4e4")))
	Kit.tile("vic_win", 8, 16, func(i: Image):
		i.fill(Color("7fa2c4")); Kit.p_frame(i, Color("f6f3ea"))
		Kit.p_rect(i, 0, 7, 8, 1, Color("f6f3ea")); Kit.p_rect(i, 1, 1, 2, 2, Color("a8c4de")))
	Kit.tile("vic_winl", 8, 16, func(i: Image):
		i.fill(Color("fff0c0")); Kit.p_frame(i, Color("e0c898"))
		Kit.p_rect(i, 0, 7, 8, 1, Color("e0c898")); Kit.p_rect(i, 3, 1, 2, 6, Color("fff8e0")))
	Kit.tile("vic_door", 8, 16, func(i: Image):
		i.fill(Color("ffffff")); Kit.p_frame(i, Color("e8e8e8"))
		Kit.p_rect(i, 2, 2, 4, 4, Color("c8dceb")); Kit.p_rect(i, 2, 9, 4, 5, Color("dcdcdc")); _w(i, 6, 8, Color("e0c060")))
	Kit.tile("vic_rail", 16, 8, func(i: Image):
		Kit.p_rect(i, 0, 0, 16, 1, Color("ffffff")); Kit.p_rect(i, 0, 7, 16, 1, Color("ffffff"))
		for x in range(1, 16, 3): Kit.p_rect(i, x, 1, 1, 6, Color("f2f2f2")))
	Kit.tile("vic_picket", 16, 8, func(i: Image):
		for x in range(0, 16, 4):
			Kit.p_rect(i, x + 1, 1, 2, 7, Color("f7f5ee")); _w(i, x + 1, 0, Color("f7f5ee")); _w(i, x + 2, 0, Color("f7f5ee"))
		Kit.p_rect(i, 0, 2, 16, 1, Color("e6e2d8")); Kit.p_rect(i, 0, 6, 16, 1, Color("e6e2d8")))
	Kit.tile("vic_escape", 16, 8, func(i: Image):
		Kit.p_rect(i, 0, 0, 16, 1, Color("ffffff")); Kit.p_rect(i, 0, 7, 16, 1, Color("ffffff"))
		for x in range(0, 16, 4): Kit.p_rect(i, x, 1, 1, 6, Color("ffffff")))
	Kit.tile("vic_brick", 16, 16, func(i: Image): Kit.p_bricks(i, Color("ffffff"), Color("e2dcd6"), 8, 4))
	Kit.tile("vic_lawn", 16, 16, func(i: Image):
		i.fill(Color("74b050"))
		for k in 7: Kit.p_rect(i, (k * 5 + 1) % 15, (k * 7 + 3) % 15, 1, 2, Color("86c25e")))
	Kit.tile("vic_path", 8, 8, func(i: Image):
		i.fill(Color("cdbd9f")); Kit.p_rect(i, 0, 3, 8, 1, Color("b9a98a")); Kit.p_rect(i, 3, 0, 1, 3, Color("b9a98a")))

static func _w(i: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < i.get_width() and y < i.get_height(): i.set_pixel(x, y, c)

static func _lamp() -> String: return Kit.tile_color(Color("ffd98a"))

# a window: board + white sill; lit ones go in the night layer (warm by night, a pane by day)
static func _win(m: Kit.Mesher, c: Vector3, w: float, h: float, lit: bool, sill := true, face := 0) -> void:
	var was := m.layer
	if lit: m.layer = "night"
	var skin = ["vic_winl", Color("86a6cc")] if lit else "vic_win"
	if face == 0: m.board(c, w, h, skin)
	else:                                   # on a side wall: face = +1 (east, +x) / -1 (west)
		var z0 := c.z - w * .5; var z1 := c.z + w * .5; var y0 := c.y - h * .5; var y1 := c.y + h * .5
		if face > 0: m.quad(Vector3(c.x, y0, z1), Vector3(c.x, y0, z0), Vector3(c.x, y1, z0), Vector3(c.x, y1, z1), skin)
		else: m.quad(Vector3(c.x, y0, z0), Vector3(c.x, y0, z1), Vector3(c.x, y1, z1), Vector3(c.x, y1, z0), skin)
	m.layer = was
	if sill and face == 0: m.box(Vector3(c.x, c.y - h * .5 - .04, c.z + .05), Vector3(w + .16, .08, .12), Color("f4f0e6"))

# ================================================================ the house
static func _house_meshes() -> Array:
	_tiles()
	var out := []
	for s in SCHEMES.size():
		for t in 4:                          # 0/1 gable front (bay right / left), 2/3 turret (right / left)
			out.append(_house(s, t >= 2, 1.0 if t % 2 == 0 else -1.0, s + t))
	return out

# body centred on the origin, front = +z; sg = the side of the bay / turret (+x or -x); the door is at x = -SH * sg
static func _house(si: int, turret: bool, sg: float, lk := 0) -> ArrayMesh:
	var S: Array = SCHEMES[si]
	var body := Color(S[0]); var trim := Color(S[1]); var acc := Color(S[2]); var roof := Color(S[3])
	var shing := body.lerp(acc, .35)
	var m := Kit.mesher()
	var fz := D * .5; var dx := -SH * sg
	m.box(Vector3(0, .21, 0), Vector3(W + .1, .42, D + .1), Color("b8b0a2"))                        # stone foundation
	m.box(Vector3(0, 3.11, 0), Vector3(W, 5.38, D), {"side": ["vic_siding", body], "top": roof})    # walls .42..5.8
	m.box(Vector3(0, 3.1, 0), Vector3(W + .08, .14, D + .08), trim)                                 # floor band
	m.box(Vector3(0, 5.84, 0), Vector3(W + .22, .16, D + .22), trim)                                # eaves
	for x in [-W * .5, W * .5]: m.box(Vector3(x, 3.1, fz), Vector3(.16, 5.4, .1), trim)              # corner boards
	# roof
	if not turret:                          # a big gable facing the street, shingles in the triangle
		m.extrude(PackedVector2Array([Vector2(-W * .5 - .35, 5.8), Vector2(W * .5 + .35, 5.8), Vector2(0, 8.4)]), -fz - .35, fz + .4, ["vic_roof", roof], false)
		m.tri(Vector3(-W * .5, 5.9, fz + .02), Vector3(W * .5, 5.9, fz + .02), Vector3(0, 8.2, fz + .02), ["vic_shingle", shing])
		m.tri(Vector3(W * .5, 5.9, -fz - .02), Vector3(-W * .5, 5.9, -fz - .02), Vector3(0, 8.2, -fz - .02), ["vic_siding", body])
		m.box(Vector3(0, 6.15, fz + .06), Vector3(W - .6, .1, .08), trim)                             # gable tie + king post
		m.box(Vector3(0, 7.1, fz + .06), Vector3(.1, 1.9, .08), trim)
		_win(m, Vector3(0, 6.85, fz + .07), .55, .75, false, false)
		m.box(Vector3(0, 8.42, fz + .3), Vector3(.12, .4, .12), trim)                                 # finial
	else:                                   # side gables + a cross gable over the door, a round turret on the corner
		m.move(Vector3.ZERO, PI * .5)
		m.extrude(PackedVector2Array([Vector2(-fz - .35, 5.8), Vector2(fz + .35, 5.8), Vector2(0, 7.9)]), -W * .5 - .3, W * .5 + .3, ["vic_roof", roof], false)
		m.reset()
		for x in [-W * .5 - .01, W * .5 + .01]:
			var e := 1.0 if x > 0 else -1.0
			m.tri(Vector3(x, 5.9, fz * e), Vector3(x, 5.9, -fz * e), Vector3(x, 7.8, 0), ["vic_shingle", shing])
		m.extrude(PackedVector2Array([Vector2(dx - 1.5, 5.8), Vector2(dx + 1.5, 5.8), Vector2(dx, 7.6)]), 0.0, fz + .35, ["vic_roof", roof], false)
		m.tri(Vector3(dx - 1.3, 5.9, fz + .02), Vector3(dx + 1.3, 5.9, fz + .02), Vector3(dx, 7.45, fz + .02), ["vic_shingle", shing])
		_win(m, Vector3(dx, 6.55, fz + .05), .5, .7, false, false)
		var tc := Vector3(1.75 * sg, .42, fz + .05)
		m.cyl(tc, 1.0, 5.5, 8, {"side": ["vic_siding", body], "top": trim})
		m.cyl(tc + Vector3(0, 2.68, 0), 1.06, .14, 8, trim)
		m.cyl(tc + Vector3(0, 5.5, 0), 1.18, .16, 8, trim)
		m.cone(tc + Vector3(0, 5.66, 0), 1.2, 2.8, 8, ["vic_roof", roof])
		m.cyl(tc + Vector3(0, 8.4, 0), .06, .5, 4, trim)
		for y in [1.75, 4.4]:
			_win(m, tc + Vector3(0, y - .42, .99), .6, 1.2, y > 3.0 and si % 2 == 0, false)
	# porch roof + posts + frieze (the deck, steps and railing are vic_porch)
	var pz := fz + 1.0
	m.box(Vector3(dx, 3.02, pz), Vector3(3.9, .14, 2.25), {"side": trim, "top": ["vic_roof", roof]})
	m.box(Vector3(dx, 2.86, fz + 2.0), Vector3(3.7, .18, .08), acc)                                 # spindle frieze
	for x in [dx - 1.72, dx + 1.72, dx - .78, dx + .78]:
		m.box(Vector3(x, 1.69, fz + 1.95), Vector3(.12, 2.54, .12), trim)
	for x in [dx - 1.58, dx + 1.58]:
		m.box(Vector3(x, 2.68, fz + 1.95), Vector3(.2, .2, .08), trim)                                 # brackets
	# front: door (accent), window beside it, upper windows; the bay on the turret-less side
	m.board(Vector3(dx, .42 + 1.08, fz + .02), 1.0, 2.16, ["vic_door", acc])
	m.box(Vector3(dx, 2.66, fz + .05), Vector3(1.24, .12, .1), trim)
	_win(m, Vector3(dx - 1.3 * sg, 1.75, fz + .02), .75, 1.4, lk % 2 == 0)
	_win(m, Vector3(dx, 4.45, fz + .02), .8, 1.45, lk % 3 != 0)
	if not turret:
		var bx := 1.75 * sg
		m.box(Vector3(bx, 1.71, fz + .3), Vector3(1.7, 2.58, .6), {"side": ["vic_siding", body], "top": trim})
		m.box(Vector3(bx, 3.06, fz + .32), Vector3(1.9, .12, .72), ["vic_roof", roof])
		_win(m, Vector3(bx, 1.8, fz + .61), 1.0, 1.5, si % 2 == 1)
		_win(m, Vector3(bx, 4.45, fz + .02), .8, 1.45, false)
	# porch lamp beside the door (warm after dark)
	m.box(Vector3(dx + .72 * -sg, 2.2, fz + .06), Vector3(.14, .12, .1), Color("5f6676"))
	m.layer = "night"
	m.box(Vector3(dx + .72 * -sg, 2.04, fz + .1), Vector3(.16, .22, .16), _lamp())
	m.layer = "solid"
	# side windows (one lit on each house, so streets glow a little at night)
	for e in [-1.0, 1.0]:
		var x: float = W * .5 * e + .02 * e
		for z in [-1.2, 1.1]:
			_win(m, Vector3(x, 1.75, z), .8, 1.3, false, false, int(e))
			_win(m, Vector3(x, 4.4, z), .8, 1.3, e > 0 and z < 0.0, false, int(e))
	m.box(Vector3(-1.5 * sg, 6.9 if not turret else 7.2, -1.0), Vector3(.5, 1.6, .5), Color("b56a52"))   # chimney
	return m.commit()

static func _house_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for l in _lots_in(rect):
		if _apt(l): continue
		var turret := CityMap.roll((l["door"] as Vector2).x, (l["door"] as Vector2).y, "vic_turret") < .45
		var v := _scheme(l) * 4 + (2 if turret else 0) + (0 if _side(l) > 0 else 1)
		var a := Props.at(_body(l), l["yaw"], v)
		var id := int(l["id"])
		if id % 5 == 1: a["read"] = ["pencere", "", "meet"]
		elif id % 5 == 3: a["read"] = ["kapi", "", "meet"]
		elif turret and id % 5 == 4: a["read"] = ["cati", "", "meet"]
		out.append(a)
	return out

# ================================================================ the porch (deck, steps, railing, furniture)
static func _porch_meshes() -> Array:
	_tiles()
	var out := []
	for v in 4: out.append(_porch(v))
	return out

# origin = the deck's centre on the ground; deck x +-1.8, z +-1.0, .42 high; steps in front (z 1.0..1.6)
static func _porch(v: int) -> ArrayMesh:
	var m := Kit.mesher()
	var deck := Color("b9b2a6")
	m.box(Vector3(0, .21, 0), Vector3(3.6, .42, 2.0), {"side": Color("e8e2d6"), "top": deck})
	m.box(Vector3(0, .21, 1.15), Vector3(1.4, .42, .3), {"side": Color("ece6da"), "top": deck})
	m.box(Vector3(0, .105, 1.45), Vector3(1.4, .21, .3), {"side": Color("ece6da"), "top": deck})
	# railing: front either side of the steps + the two sides (see-through balusters)
	m.layer = "cut"
	for e in [-1.0, 1.0]:
		m.move(Vector3(1.25 * e, .42, .97)); m.board(Vector3(0, .4, 0), 1.1, .8, "vic_rail", true)
		m.move(Vector3(1.77 * e, .42, 0), PI * .5); m.board(Vector3(0, .4, 0), 1.9, .8, "vic_rail", true)
	m.reset()
	for e in [-1.0, 1.0]: m.box(Vector3(1.25 * e, 1.24, .97), Vector3(1.1, .06, .08), Color("f6f3ea"))
	match v:
		0:                                  # a porch swing on chains + a pot
			var sx := -1.0
			m.box(Vector3(sx, .9, -.5), Vector3(1.3, .08, .45), Color("a8763e"))
			m.box(Vector3(sx, 1.15, -.72), Vector3(1.3, .45, .06), Color("a8763e"))
			for e in [-.6, .6]: m.box(Vector3(sx + e, 1.92, -.55), Vector3(.03, 2.0, .03), Color("8a8f98"))
			_pot(m, Vector3(1.3, .42, -.55), Color("d06a4a"), Color("e86a8a"))
		1:                                  # a bike leaning by the door + a pot
			_bike(m, Vector3(-.9, .42, -.55), Color("3f8fcf"))
			_pot(m, Vector3(1.35, .42, -.6), Color("c88a4a"), Color("f0d050"))
		2:                                  # a ginger cat on the steps, two chairs
			_cat(m, Vector3(.35, .42, 1.12))
			for e in [-1.0, 1.0]: _chair(m, Vector3(1.2 * e, .42, -.45))
		3:                                  # flower pots
			_pot(m, Vector3(-1.35, .42, -.6), Color("d06a4a"), Color("f07a9a"))
			_pot(m, Vector3(-1.0, .42, -.7), Color("4f8fb0"), Color("f4f0f2"))
			_pot(m, Vector3(1.35, .42, -.6), Color("c88a4a"), Color("b07ad0"))
	return m.commit()

static func _pot(m: Kit.Mesher, b: Vector3, pot: Color, fl: Color) -> void:
	m.cyl(b, .17, .3, 6, pot, .22)
	m.cyl(b + Vector3(0, .3, 0), .24, .26, 6, Color("5e9e46"), .12)
	m.box(b + Vector3(0, .5, 0), Vector3(.16, .1, .16), fl)

static func _chair(m: Kit.Mesher, b: Vector3) -> void:
	var c := Color("f2eee4")
	m.box(b + Vector3(0, .42, 0), Vector3(.5, .06, .5), c)
	m.box(b + Vector3(0, .7, -.23), Vector3(.5, .5, .05), c)
	for x in [-.21, .21]: m.box(b + Vector3(x, .2, 0), Vector3(.05, .4, .45), c)

static func _wheel(m: Kit.Mesher, c: Vector3) -> void:
	var pts := PackedVector2Array()
	for i in 8: pts.append(Vector2(c.x + cos(i * TAU / 8) * .3, c.y + sin(i * TAU / 8) * .3))
	m.extrude(pts, c.z - .03, c.z + .03, Color("4f5560"))

static func _bike(m: Kit.Mesher, b: Vector3, col: Color) -> void:
	_wheel(m, b + Vector3(-.5, .3, 0)); _wheel(m, b + Vector3(.5, .3, 0))
	m.box(b + Vector3(0, .62, 0), Vector3(.9, .05, .05), col)
	m.box(b + Vector3(-.2, .5, 0), Vector3(.05, .45, .05), col)
	m.box(b + Vector3(.42, .65, 0), Vector3(.05, .6, .05), col)
	m.box(b + Vector3(-.2, .76, 0), Vector3(.22, .05, .1), Color("4a4040"))
	m.box(b + Vector3(.42, .96, 0), Vector3(.06, .04, .45), Color("8a8f98"))

static func _cat(m: Kit.Mesher, b: Vector3) -> void:
	var c := Color("e3974c"); var l := Color("f3c08a")
	m.box(b + Vector3(0, .13, 0), Vector3(.2, .26, .28), c)            # sitting body
	m.box(b + Vector3(0, .32, .08), Vector3(.17, .15, .15), c)         # head
	m.box(b + Vector3(0, .29, .16), Vector3(.09, .06, .02), l)         # muzzle
	for x in [-.055, .055]: m.tri(b + Vector3(x - .035, .39, .08), b + Vector3(x + .035, .39, .08), b + Vector3(x, .45, .08), c)
	m.box(b + Vector3(.1, .03, -.12), Vector3(.18, .05, .05), c)       # tail curled round

static func _porch_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for l in _lots_in(rect):
		if _apt(l): continue
		var id := int(l["id"]); var v := id % 4
		var a := Props.at(l["door"] - l["out"] * 1.6, l["yaw"], v)
		if v == 0 and id % 3 == 0: a["read"] = ["salincak", "", "meet"]
		elif v == 1: a["read"] = ["bisiklet", "", "meet"]
		elif v == 2: a["read"] = ["sarman", "", "meet"]
		out.append(a)
	return out

# ================================================================ the apartment block
static func _apt_meshes() -> Array:
	_tiles()
	var out := []
	for c in APTS.size():
		for fl in [3, 4]:
			for sg in [1.0, -1.0]: out.append(_apartment(c, fl, sg))
	return out

static func _apartment(ci: int, floors: int, sg: float) -> ArrayMesh:
	var A: Array = APTS[ci]
	var wall := Color(A[0]); var trim := Color(A[1]); var esc := Color("66727e")
	var skin = ["vic_brick", wall] if ci == 3 else wall
	var m := Kit.mesher()
	var fz := AD * .5; var FH := 2.9; var top := .3 + floors * FH
	m.box(Vector3(0, .15, 0), Vector3(AW + .1, .3, AD + .1), Color("b0a898"))
	m.box(Vector3(0, .3 + (top - .3) * .5, 0), Vector3(AW, top - .3, AD), {"side": skin, "top": Color("a8a49c")})
	m.box(Vector3(0, top + .2, 0), Vector3(AW + .3, .4, AD + .3), trim)                            # cornice
	m.box(Vector3(0, 3.2, 0), Vector3(AW + .1, .16, AD + .1), trim)                                 # ground-floor band
	m.box(Vector3(-1.5 * sg, top + .75, -1.2), Vector3(1.0, .7, 1.0), Color("c8ccd0"))              # rooftop box
	# door + a little canopy + windows
	m.board(Vector3(0, .3 + 1.1, fz + .02), 1.1, 2.2, ["vic_door", Color("6d8fa8")])
	m.box(Vector3(0, 2.75, fz + .4), Vector3(1.6, .1, .8), trim)
	for f: int in floors:
		var y: float = .3 + f * FH + 1.55
		for x in [-2.3, 0.0, 2.3]:
			if f == 0 and absf(x) < .1: continue
			_win(m, Vector3(x, y, fz + .02), .9, 1.5, (f + int(x) + ci) % 4 == 1)
		for e in [-1.0, 1.0]:
			for z in [-1.8, 1.6]:
				_win(m, Vector3(AW * .5 * e + .02 * e, y, z), .9, 1.5, e > 0 and f == 1 and z < 0.0, false, int(e))
	# fire escape on the front, on the side away from the door canopy
	var ex := 1.85 * sg
	for f: int in range(1, floors):
		var y: float = .3 + f * FH
		m.box(Vector3(ex, y, fz + .45), Vector3(2.6, .06, .9), esc)
		m.layer = "cut"
		m.board(Vector3(ex, y + .45, fz + .9), 2.6, .9, ["vic_escape", esc], true)
		m.move(Vector3(ex + 1.3, y, fz + .45), PI * .5); m.board(Vector3(0, .45, 0), .9, .9, ["vic_escape", esc], true)
		m.move(Vector3(ex - 1.3, y, fz + .45), PI * .5); m.board(Vector3(0, .45, 0), .9, .9, ["vic_escape", esc], true)
		m.reset()
		if f < floors - 1:                  # stairs up to the next landing
			var x0 := ex - 1.0 * sg; var x1 := ex + 1.0 * sg
			var a := Vector3(x0, y + .06, fz + .15); var b := Vector3(x1, y + FH, fz + .15)
			m.quad(a, Vector3(a.x, a.y, fz + .6), Vector3(b.x, b.y, fz + .6), b, esc)
			m.quad(b, Vector3(b.x, b.y, fz + .6), Vector3(a.x, a.y, fz + .6), a, esc)
	m.box(Vector3(ex + 1.1 * sg, .3 + FH - 1.0, fz + .85), Vector3(.06, 2.0, .06), esc)            # drop ladder (up)
	return m.commit()

static func _apt_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for l in _lots_in(rect):
		if not _apt(l): continue
		var d: Vector2 = l["door"]
		var c := int(CityMap.roll(d.x, d.y, "vic_aptc") * APTS.size()) % APTS.size()
		var fl := 1 if CityMap.roll(d.x, d.y, "vic_aptf") < .5 else 0
		var a := Props.at(_body(l), l["yaw"], c * 4 + fl * 2 + (0 if _side(l) > 0 else 1))
		a["read"] = ["apartman", "", "meet"]
		out.append(a)
	return out

static func _stoop_mesh() -> Mesh:
	var m := Kit.mesher()
	m.box(Vector3(0, .15, -.25), Vector3(1.8, .3, .5), {"side": Color("d8d2c6"), "top": Color("bdb6aa")})
	m.box(Vector3(0, .075, .25), Vector3(1.8, .15, .5), {"side": Color("d8d2c6"), "top": Color("bdb6aa")})
	return m.commit()

static func _stoop_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for l in _lots_in(rect):
		if _apt(l): out.append(Props.at(l["door"] - l["out"] * .5, l["yaw"]))
	return out

# ================================================================ fences, yard things, number plates, lawns
static func _fence_meshes() -> Array:
	_tiles()
	var out := []
	for L in [2.7, 3.0]:                     # 0: a side fence between yards; 1: a front half (off Midtown)
		var m := Kit.mesher()
		m.layer = "cut"; m.board(Vector3(0, .4, 0), L, .8, "vic_picket", true); m.layer = "solid"
		for x in [-L * .5, L * .5]: m.box(Vector3(x, .45, 0), Vector3(.1, .9, .1), Color("f7f5ee"))
		out.append(m.commit())
	return out

static func _fence_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for l in _lots_in(rect):
		var o: Vector2 = l["out"]; var r := _right(l)
		var yc := (l["yard"] as Rect2).get_center()
		for e in [-1.0, 1.0]:
			out.append(Props.at(yc - o * .1 + r * e * (Midtown.LOT_W * .5 - .1), float(l["yaw"]) + PI * .5, 0))
			if l.get("extra", false):
				out.append(Props.at(l["gate"] - o * .1 + r * e * (.7 + 1.5), l["yaw"], 1))
	return out

static func _yard_meshes() -> Array:
	_tiles()
	var out := []
	var m := Kit.mesher()                    # 0: a mailbox on a post
	m.box(Vector3(0, .5, 0), Vector3(.08, 1.0, .08), Color("f4f0e6"))
	m.box(Vector3(0, 1.08, 0), Vector3(.26, .22, .42), Color("3f7fb8"))
	m.box(Vector3(.14, 1.18, -.1), Vector3(.02, .18, .04), Color("d84a3a"))
	out.append(m.commit())
	for t in [[Sehir.sign("satilik"), Color("d0483c")], [Sehir.sign("kiralik"), Color("2f6fb0")]]:   # 1, 2: yard signs (Sehir words)
		m = Kit.mesher()
		var tt := Kit.text_tile(t[0], {"px": 12, "fg": Color.WHITE, "bg": t[1], "pad": 2})
		m.box(Vector3(0, .5, 0), Vector3(.06, 1.0, .06), Color("e8e2d6"))
		m.box(Vector3(0, .82, .05), Vector3(.84, .36, .03), t[1])
		m.board(Vector3(0, .82, .07), .8, .3, tt, true)
		out.append(m.commit())
	m = Kit.mesher()                         # 3: two pots either side of the path, by the steps
	for e in [-1.0, 1.0]: _pot(m, Vector3(.95 * e, 0, 0), Color("c86a4a") if e < 0 else Color("4f8fb0"), Color("f07a9a") if e < 0 else Color("f4e070"))
	out.append(m.commit())
	return out

static func _yard_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for l in _lots_in(rect):
		var o: Vector2 = l["out"]; var r := _right(l); var g: Vector2 = l["gate"]; var id := int(l["id"])
		var s := _side(l)
		var mb := Props.at(g - o * .9 + r * s * -1.05, float(l["yaw"]) + PI * .5 * s, 0)
		if id % 3 == 0: mb["read"] = ["posta_kutusu", "", "meet"]
		out.append(mb)
		if id % 5 == 2 or id % 7 == 4:
			var k := 1 if id % 2 == 0 else 2
			var sg := Props.at(g - o * 1.9 + r * s * 2.3, l["yaw"], k)
			sg["read"] = ["satilik" if k == 1 else "kiralik", Sehir.sign("satilik" if k == 1 else "kiralik")]
			out.append(sg)
		if not _apt(l) and id % 2 == 1: out.append(Props.at(l["door"] + o * .35, l["yaw"], 3))
	return out

static func _plate_meshes() -> Array:
	var out := []
	for n in NUMS:
		var m := Kit.mesher()
		var tt := Kit.text_tile(n, {"px": 12, "fg": Color.WHITE, "bg": Color("2a5aa8"), "pad": 2})
		m.box(Vector3(0, 0, -.01), Vector3(.36, .26, .02), Color("f4f0e6"))
		m.board(Vector3(0, 0, .002), .3, .2, tt)
		out.append(m.commit())
	return out

# the blue plate on the wall beside the door (houses: on the porch, apartments: by the door frame)
static func _plate_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for l in _lots_in(rect):
		var o: Vector2 = l["out"]; var r := _right(l); var id := int(l["id"])
		var at: Vector2
		if _apt(l): at = l["door"] - o * (1.0 - .03) + r * .8
		else: at = l["door"] - o * (2.6 - .03) + r * (.75 * _side(l))
		var a := Props.at(at, l["yaw"], id % NUMS.size())
		if not _apt(l): a["pos"] = Vector3(at.x, .42 + CityMap.terrain_y(at.x, at.y), at.y)    # the porch floor
		out.append(a)
	return out

static func _lawn_mesh() -> Mesh:
	_tiles()
	var m := Kit.mesher()
	var w := Midtown.LOT_W; var d := Midtown.YARD1 - Midtown.YARD0; var side := (w - 1.2) * .5
	m.decal(Vector3(-(.6 + side * .5), 0, 0), side, d, "vic_lawn")
	m.decal(Vector3(.6 + side * .5, 0, 0), side, d, "vic_lawn")
	m.decal(Vector3(0, 0, 0), 1.2, d, "vic_path")
	return m.commit()

static func _lawn_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for l in _lots_in(rect):
		if l.get("extra", false): out.append(Props.at((l["yard"] as Rect2).get_center(), l["yaw"]))
	return out
