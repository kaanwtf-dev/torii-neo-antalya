# SURFACES (8.3, builder 45_): the ground's small details and the buildings' texture variety.
#   surfaces_walk     on the sidewalks: cracks, a re-laid paving patch (red / cream and grey interlock), gum dots,
#                     litter (a can, paper, butts), drain grates; never over the kerb, never under a bench
#   surfaces_road     in the lanes: oil stains, asphalt patches, square and round utility covers (painted variety)
#   surfaces_tactile  yellow tactile paving at every block corner, where she crosses
#   surfaces_puddle   puddles in the gutters and on the pavement: wet blue by day, the neon in them at night
#   surfaces_leaves   fallen leaves and the odd orange under the park trees
#   surfaces_sand     sand blown onto the beach promenade
# The facades (a different clean PS1 facade + Antalya paint per building, lit windows per building at night) are
# installed from here too: scripts/surfaces_facades.gd. Dev: --surfaces=off (no facades: the "before" city),
# --surfaces=nofacades (same). All decals: flat, no colliders, nothing she can trip on.
extends RefCounted

const FACADES := "res://scripts/surfaces_facades.gd"

static func register() -> void:
	var fac := true
	for a in OS.get_cmdline_user_args():
		if a == "--surfaces=off" or a == "--surfaces=nofacades": fac = false
	if fac and Props.me and Props.me.world:
		load(FACADES).install(Props.me.world)
	# sidewalk decals: Props tests the real city above them (no decal under a bench, a kiosk, a palm)
	var walk := {"decal": true, "free": true, "free_r": .25, "free_h": .75, "dist": 50.0}
	Props.register("surfaces_walk", walk.merged({"build": _walk_meshes, "place": _walk_spots, "lift": .04,
		"density": [1.0, .8, .6], "regions": ["downtown", "park", "beach", "westbank"]}))
	Props.register("surfaces_road", {"build": _road_meshes, "place": _road_spots, "decal": true, "lift": .038,
		"free": true, "free_r": .3, "free_h": .75,
		"dist": 50.0, "density": [1.0, .8, .6], "regions": ["downtown", "park", "beach"]})
	Props.register("surfaces_tactile", walk.merged({"build": _tactile_meshes, "place": _tactile_spots, "lift": .036,
		"free_r": .2, "dist": 50.0, "density": 1.0, "regions": ["downtown", "park", "beach"]}))
	Props.register("surfaces_puddle", {"build": _puddle_meshes, "place": _puddle_spots, "decal": true, "lift": .042,
		"free": true, "free_r": .4, "free_h": .75,
		"dist": 50.0, "density": [1.0, .85, .7], "regions": ["downtown", "park", "beach"]})
	Props.register("surfaces_leaves", walk.merged({"build": _leaf_meshes, "place": _leaf_spots, "lift": .045,
		"dist": 50.0, "density": [1.0, .8, .6], "regions": ["park", "downtown"]}))
	Props.register("surfaces_sand", {"build": _sand_meshes, "place": _sand_spots, "decal": true, "lift": .037,
		"free": true, "free_r": .5, "free_h": .75,
		"dist": 90.0, "density": [1.0, .85, .7], "regions": ["beach", "downtown"]})

# ---------------------------------------------------------------- tiles (clean pixels, mid tones)
static func _tiles() -> void:
	if Kit.has_tile("surfaces_crack1"): return
	var crack := Color("7d7f86"); var crack_d := Color("6a6d75"); var clear := Color(0, 0, 0, 0)
	Kit.tile("surfaces_crack1", 16, 16, func(i: Image):
		i.fill(clear)
		var pts := [[0, 9], [2, 9], [3, 8], [5, 8], [6, 7], [8, 7], [9, 8], [11, 8], [12, 9], [14, 9], [15, 10]]
		for p in pts: i.set_pixel(p[0], p[1], crack); i.set_pixel(p[0] + (1 if p[0] < 15 else 0), p[1], crack)
		for p in [[8, 6], [9, 5], [9, 4], [10, 3], [11, 8], [11, 9], [12, 10], [12, 11]]: i.set_pixel(p[0], p[1], crack_d))
	Kit.tile("surfaces_crack2", 16, 16, func(i: Image):
		i.fill(clear)
		for p in [[1, 2], [2, 3], [3, 4], [4, 4], [5, 5], [6, 6], [7, 7], [7, 8], [8, 9], [9, 10], [10, 10], [11, 11], [12, 12], [13, 13], [14, 14]]:
			i.set_pixel(p[0], p[1], crack)
		for p in [[7, 8], [6, 9], [5, 10], [5, 11], [10, 10], [11, 9], [12, 9]]: i.set_pixel(p[0], p[1], crack_d))
	# a re-laid patch of red / cream pavers (kilitli parke), and grey interlock
	Kit.tile("surfaces_pave_red", 16, 16, func(i: Image):
		i.fill(Color("c98d72"))
		for y in 16:
			for x in 16:
				if x % 4 == 3 or y % 4 == 3: i.set_pixel(x, y, Color("b07a62"))
				elif ((x / 4) + (y / 4)) % 2 == 0: i.set_pixel(x, y, Color("e2d2b6"))
		Kit.p_frame(i, Color("a9a7a2")))
	Kit.tile("surfaces_pave_grey", 16, 16, func(i: Image):
		i.fill(Color("b4b5b8"))
		for y in 16:
			var row := y / 4
			for x in 16:
				if y % 4 == 3 or (x + (4 if row % 2 == 1 else 0)) % 8 == 7: i.set_pixel(x, y, Color("9c9ea3"))
		Kit.p_frame(i, Color("9a9a96")))
	Kit.tile("surfaces_gum", 8, 8, func(i: Image):
		i.fill(clear)
		for p in [[1, 1], [5, 2], [2, 5], [6, 6]]: i.set_pixel(p[0], p[1], Color("9d9a96"))
		i.set_pixel(4, 4, Color("b3aeb0")))
	Kit.tile("surfaces_litter", 16, 16, func(i: Image):
		i.fill(clear)
		Kit.p_rect(i, 2, 3, 5, 3, Color("c8403c")); Kit.p_rect(i, 2, 4, 5, 1, Color("e2e2e6"))        # a crushed can
		Kit.p_rect(i, 9, 8, 5, 4, Color("efece4")); Kit.p_rect(i, 10, 9, 3, 1, Color("c9c4b8"))      # a paper
		for p in [[4, 11], [5, 11], [3, 13], [4, 13]]: i.set_pixel(p[0], p[1], Color("e9d9b6"))    # butts
		i.set_pixel(6, 11, Color("d9884a")); i.set_pixel(5, 13, Color("d9884a")))
	Kit.tile("surfaces_wrap", 16, 16, func(i: Image):
		i.fill(clear)
		Kit.p_rect(i, 3, 4, 7, 4, Color("f1e6c8")); Kit.p_rect(i, 3, 5, 7, 1, Color("d58a3c"))       # a simit bag
		Kit.p_rect(i, 11, 10, 2, 3, Color("f3f1ea")); i.set_pixel(11, 10, Color("c43c3c"))         # a çay sugar wrap
		Kit.p_rect(i, 5, 11, 3, 2, Color("9fc7d9")))                                                   # a bottle cap
	Kit.tile("surfaces_grate", 16, 16, func(i: Image):
		i.fill(Color("6e727c"))
		Kit.p_frame(i, Color("8c909a"))
		for x in range(2, 14, 2): Kit.p_rect(i, x, 2, 1, 12, Color("50545e")))
	# road: patch, oil, covers
	Kit.tile("surfaces_patch", 16, 16, func(i: Image):
		i.fill(Color("4b4e57"))
		Kit.p_frame(i, Color("575a63"))
		for p in [[4, 5], [10, 3], [12, 11], [6, 12]]: i.set_pixel(p[0], p[1], Color("555861")))
	Kit.tile("surfaces_oil", 16, 16, func(i: Image):
		i.fill(clear)
		Kit.p_circle(i, 7.5, 8.0, 6.0, Color("4e515c"))
		Kit.p_circle(i, 11.0, 10.5, 3.0, Color("4e515c"))
		Kit.p_circle(i, 7.0, 7.5, 3.5, Color("454855"))
		i.set_pixel(6, 6, Color("6a5f86")); i.set_pixel(8, 9, Color("4f7a7c")))
	Kit.tile("surfaces_cover_sq", 16, 16, func(i: Image):
		i.fill(Color("727680"))
		Kit.p_frame(i, Color("8d919b"))
		for y in range(2, 14):
			for x in range(2, 14):
				if (x + y) % 4 == 0 or (x - y + 16) % 4 == 0: i.set_pixel(x, y, Color("62666f")))
	Kit.tile("surfaces_cover_rd", 16, 16, func(i: Image):         # the water board's: a blue ring, a sun in the middle
		i.fill(clear)
		Kit.p_circle(i, 8, 8, 8.0, Color("6b6f7a"))
		Kit.p_ring(i, 8, 8, 6.5, 1.2, Color("4f7fae"))
		Kit.p_circle(i, 8, 8, 3.0, Color("858a95"))
		for k in 8:
			var a := k * PI / 4.0
			i.set_pixel(int(8 + cos(a) * 4.2), int(8 + sin(a) * 4.2), Color("858a95")))
	Kit.tile("surfaces_tactile", 16, 16, func(i: Image):
		i.fill(Color("e8c64a"))
		for y in range(1, 16, 4):
			for x in range(1, 16, 4): Kit.p_rect(i, x, y, 2, 2, Color("f6dc78"))
		Kit.p_frame(i, Color("d0ad3c")))
	Kit.tile("surfaces_puddle", 24, 16, func(i: Image):          # wet and calm by day: the neon is in its own picture
		i.fill(clear)
		for c in [[9.0, 8.0, 7.0], [16.0, 9.0, 6.0]]: Kit.p_circle(i, c[0], c[1], c[2], Color("98a2b2"))
		for c in [[9.0, 8.0, 6.0], [16.0, 9.0, 5.0]]: Kit.p_circle(i, c[0], c[1], c[2], Color("6c788e"))
		Kit.p_rect(i, 7, 5, 4, 1, Color("8692a6")))
	Kit.tile("surfaces_leaves", 16, 16, func(i: Image):
		i.fill(clear)
		var cs := [Color("d38a3a"), Color("c9a640"), Color("6f9a4a"), Color("b8643a")]
		var pts := [[2, 3], [6, 1], [11, 4], [14, 2], [3, 9], [8, 7], [12, 10], [5, 13], [10, 14], [14, 13], [1, 14], [7, 11]]
		for k in pts.size():
			var p: Array = pts[k]
			Kit.p_rect(i, p[0], p[1], 2, 1, cs[k % 4])
			i.set_pixel(mini(p[0] + 1, 15), mini(p[1] + 1, 15), cs[(k + 1) % 4]))
	Kit.tile("surfaces_orange", 8, 8, func(i: Image):
		i.fill(clear)
		Kit.p_circle(i, 4, 4, 3.2, Color("f08a24")); i.set_pixel(3, 3, Color("f8b560")); i.set_pixel(4, 1, Color("5f8f3f")))
	Kit.tile("surfaces_sand", 32, 16, func(i: Image):
		i.fill(clear)
		for x in 32:
			var top := 3 + int(2.5 * sin(x * .45) + 1.5 * sin(x * 1.3))
			var bot := 12 + int(2.0 * sin(x * .7 + 1.0))
			for y in range(clampi(top, 0, 15), clampi(bot, 0, 16)): i.set_pixel(x, y, Color("bca172"))
		for p in [[4, 7], [11, 6], [19, 9], [26, 8], [15, 11]]: i.set_pixel(p[0], p[1], Color("cbb286")))

# ---------------------------------------------------------------- meshes
static func _d(tile: String, w: float, d: float, layer := "cut", tint := Color.WHITE) -> Mesh:
	var m := Kit.mesher(); m.layer = layer
	m.decal(Vector3.ZERO, w, d, tile if tint == Color.WHITE else [tile, tint])
	return m.commit()

static func _walk_meshes() -> Array:
	_tiles()
	return [_d("surfaces_crack1", 1.1, 1.1), _d("surfaces_crack2", .9, .9),                 # 0 1
		_d("surfaces_pave_red", 1.2, 1.2, "solid"), _d("surfaces_pave_grey", 1.6, 1.0, "solid"),   # 2 3
		_d("surfaces_gum", .45, .45), _d("surfaces_litter", .7, .7), _d("surfaces_wrap", .7, .7),  # 4 5 6
		_d("surfaces_grate", .55, .55, "solid")]                                                    # 7

static func _road_meshes() -> Array:
	_tiles()
	return [_d("surfaces_oil", 1.3, 1.0), _d("surfaces_oil", .8, .7),                           # 0 1
		_d("surfaces_patch", 2.2, 1.4, "solid"), _d("surfaces_patch", 1.2, 1.2, "solid"),         # 2 3
		_d("surfaces_cover_sq", .8, .8, "solid"), _d("surfaces_cover_rd", .9, .9),                # 4 5
		_d("surfaces_crack2", 1.6, 1.6)]                                                           # 6

static func _tactile_meshes() -> Array:
	_tiles()
	return [_d("surfaces_tactile", 1.6, .6, "solid")]

static func _leaf_meshes() -> Array:
	_tiles()
	var a := Kit.mesher(); a.layer = "cut"
	a.decal(Vector3.ZERO, 1.2, 1.2, "surfaces_leaves")
	var b := Kit.mesher(); b.layer = "cut"
	b.decal(Vector3.ZERO, 1.0, 1.0, "surfaces_leaves"); b.decal(Vector3(.3, .01, .2), .22, .22, "surfaces_orange")
	return [a.commit(), b.commit()]

static func _sand_meshes() -> Array:
	_tiles()
	return [_d("surfaces_sand", 3.2, 1.6), _d("surfaces_sand", 2.2, 1.1)]

# the puddle: the cut-out atlas by day; after dark its own glow picture (the atlas' size, black except the neon
# streaks over the puddle tile) lights the streaks: the neon signs in the water
static func _puddle_meshes() -> Array:
	_tiles()
	var mat: StandardMaterial3D = Kit.mat("cut").duplicate()
	mat.resource_name = "surfaces_puddle"
	var r := Kit.uv("surfaces_puddle")
	var x0 := int(round(r.position.x * Kit.ATLAS)); var y0 := int(round(r.position.y * Kit.ATLAS))
	var glow := Image.create(Kit.ATLAS, Kit.ATLAS, false, Image.FORMAT_RGBA8)
	glow.fill(Color.BLACK)
	for st in [[5, 5, 10, Color("ff5fc0")], [10, 9, 9, Color("52e6ff")], [15, 6, 3, Color("ffd060")], [6, 11, 4, Color("ff5fc0")]]:
		glow.fill_rect(Rect2i(x0 + st[0], y0 + st[1], st[2], 2), st[3])
	for c in [[9, 8], [16, 9]]: glow.set_pixel(x0 + c[0], y0 + c[1], Color("3a4a78"))
	glow.generate_mipmaps()
	mat.emission_enabled = true; mat.emission = Color.WHITE; mat.emission_texture = ImageTexture.create_from_image(glow)
	# unshaded: a puddle shows what it mirrors, not the lamp's light on it (per-vertex light turned them white blobs)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var on := func(n: bool):
		mat.emission_energy_multiplier = 1.6 if n else 0.0
		mat.albedo_color = Color(.3, .33, .46) if n else Color(.86, .88, .92)
	on.call(Kit.night)
	Bus.on("night", func(d): on.call(bool(d.get("on", false))))
	var out := []
	for s in [Vector2(1.5, 1.0), Vector2(2.2, 1.3), Vector2(1.0, .7)]:
		var m := Kit.mesher(); m.layer = "cut"
		m.decal(Vector3.ZERO, s.x, s.y, "surfaces_puddle")
		var mesh := m.commit()
		for k in mesh.get_surface_count(): mesh.surface_set_material(k, mat)
		out.append(mesh)
	return out

# ---------------------------------------------------------------- placement helpers
static func _is(p: Vector2, surf: int, r: float) -> bool:
	for o in [Vector2.ZERO, Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)]:
		if CityMap.surface(p.x + o.x, p.y + o.y) != surf: return false
	return true

# decals don't join Props' overlap test (they'd steal other builders' spots), so a kind keeps its own apart
static func _apart(out: Array, p: Vector2, d: float) -> bool:
	for o in out:
		var q = o["pos"]
		if (q as Vector2).distance_squared_to(p) < d * d: return false
	return true

static func _grid(rng: RandomNumberGenerator) -> float:
	return float(rng.randi_range(0, 3)) * PI * .5

# ---------------------------------------------------------------- placement
static func _walk_spots(rect: Rect2, rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in CityMap.curb_slots(rect, 4.5, 1.0, 4.0):
		var k := rng.randf()
		if k > .55: continue
		var out_d: Vector2 = s["out"]; var along := Vector2(-out_d.y, out_d.x)
		var p: Vector2 = s["pos"] - out_d * rng.randf_range(.9, 3.0) + along * rng.randf_range(-1.5, 1.5)
		var v := 0; var yaw := rng.randf() * TAU; var sc = 1.0
		if k < .12: v = rng.randi_range(0, 1); sc = rng.randf_range(.8, 1.3)                # a crack
		elif k < .19: v = 2 + rng.randi_range(0, 1); yaw = s["yaw"] + _grid(rng)            # a re-laid patch
		elif k < .33: v = 4                                                                   # gum
		elif k < .45: v = 5 + rng.randi_range(0, 1)                                           # litter
		elif k < .5: v = 7; p = s["pos"] + out_d * .35; yaw = s["yaw"]                         # a grate at the kerb
		else: v = 4
		if not _is(p, CityMap.SIDEWALK, .9 if v != 7 else .4) or not _apart(out, p, 1.4): continue
		out.append(Props.at(p, yaw, v, sc))
	return out

static func _road_spots(rect: Rect2, rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in CityMap.road_slots(rect, 8.0):
		if s["cross"]: continue
		var k := rng.randf()
		if k > .5: continue
		var p: Vector2 = s["pos"]; var dir: Vector2 = s["dir"]; var side := Vector2(-dir.y, dir.x)
		var lane := 2.2 if rng.randf() < .5 else -2.2
		var q := p + side * lane + dir * rng.randf_range(-3.0, 3.0)
		var v := 0; var yaw: float = s["yaw"]
		if k < .2: v = rng.randi_range(0, 1); yaw += rng.randf_range(-.4, .4); q += side * rng.randf_range(-.3, .3)   # oil under parked / idling cars
		elif k < .3: v = 2 + rng.randi_range(0, 1)                                             # an asphalt patch
		elif k < .37: v = 4; q = p + side * signf(lane) * 1.0                                   # a square cover between the lanes
		elif k < .43: v = 5                                                                    # a painted round cover
		else: v = 6; yaw = rng.randf() * TAU                                                    # a crack in the tarmac
		if not _is(q, CityMap.ROAD, 1.2) or not _apart(out, q, 2.4): continue
		out.append(Props.at(q, yaw, v))
	return out

# at every block corner: a yellow tactile strip on both kerbs, where she steps down to cross
static func _tactile_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in CityMap.corner_slots(rect, 1.5):
		var p: Vector2 = s["pos"]; var d: Vector2 = s["out"]
		var sx := signf(d.x); var sz := signf(d.y)
		if sx == 0.0 or sz == 0.0: continue
		var corner := p + Vector2(sx, sz) * 1.5                       # the kerb corner itself
		var a := corner + Vector2(-sx * 3.2, -sz * .45)               # on the kerb along x (faces the street to z)
		var b := corner + Vector2(-sx * .45, -sz * 3.2)               # on the kerb along z
		if _is(a, CityMap.SIDEWALK, .3) and CityMap.is_road(a.x, a.y + sz * 1.0): out.append(Props.at(a, 0.0))
		if _is(b, CityMap.SIDEWALK, .3) and CityMap.is_road(b.x + sx * 1.0, b.y): out.append(Props.at(b, PI * .5))
	return out

static func _puddle_spots(rect: Rect2, rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in CityMap.road_slots(rect, 8.0):                          # in the gutters
		if s["cross"] or rng.randf() > .16: continue
		var dir: Vector2 = s["dir"]; var side := Vector2(-dir.y, dir.x)
		var q: Vector2 = s["pos"] + side * (3.3 if rng.randf() < .5 else -3.3) + dir * rng.randf_range(-3.0, 3.0)
		if _is(q, CityMap.ROAD, .8): out.append(Props.at(q, s["yaw"] + rng.randf_range(-.2, .2), rng.randi_range(0, 1)))
	for s in CityMap.curb_slots(rect, 9.0, 2.5, 4.0):                # on the pavement, a dip in the slabs
		if rng.randf() > .1: continue
		var p: Vector2 = s["pos"]
		if _is(p, CityMap.SIDEWALK, 1.0): out.append(Props.at(p, rng.randf() * TAU, 2))
	return out

static func _leaf_spots(rect: Rect2, rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for p in CityMap.scatter(rect, rng, 14, [CityMap.PARK]):
		out.append(Props.at(p, rng.randf() * TAU, 1 if rng.randf() < .3 else 0, rng.randf_range(.8, 1.4)))
	for s in CityMap.curb_slots(rect, 6.0, 2.0, 4.0):              # blown along the park's edge onto the pavement
		var p: Vector2 = s["pos"]
		if rng.randf() > .5 or CityMap.region_of(p.x, p.y) != "park" and CityMap.surface(p.x - s["out"].x * 4.0, p.y - s["out"].y * 4.0) != CityMap.PARK: continue
		if _is(p, CityMap.SIDEWALK, .7): out.append(Props.at(p, rng.randf() * TAU, 0, rng.randf_range(.7, 1.1)))
	return out

# sand blown off the beach onto the promenade's asphalt, thinning out away from the sand
static func _sand_spots(rect: Rect2, rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	if rect.end.x < CityMap.BEACH_X0 - 14.0 or rect.position.x > CityMap.BEACH_X0 + 4.0: return out
	var z := rect.position.y + rng.randf_range(0.0, 2.5)
	while z < rect.end.y:
		var x := CityMap.BEACH_X0 - rng.randf_range(.8, 1.8)
		for n in 3:
			if not rect.has_point(Vector2(x, z)) or CityMap.surface(x, z) != CityMap.APRON: break
			if n == 0 and CityMap.surface(x + 2.5, z) != CityMap.SAND: break
			out.append(Props.at(Vector2(x, z), PI * .5 + rng.randf_range(-.25, .25), 0 if n == 0 else 1, rng.randf_range(.8, 1.2)))
			x -= rng.randf_range(2.0, 3.5)
			if rng.randf() < .4: break
		z += rng.randf_range(3.5, 7.0)
	return out
