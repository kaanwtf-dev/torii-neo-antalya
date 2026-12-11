# NATURE · THE RIVER (8.3, builder 50_). See godot/CITY_KIT.md (+ TURKCE.md for the words).
#   nature_reed     reeds (kamış) along both banks: clumps standing in the water and on the bank's edge
#   nature_boat     rowing boats (kayık) moored along the banks, a rope to a post on the bank
#   nature_fishing  fishing spots: a small wooden jetty (iskele), a bench, a rod (olta), a bucket
# Helpers the other nature files use: nature_water_y (the river's surface), nature_boat (the boat mesh).
extends RefCounted

const T := preload("res://scripts/kinds/50_nature_trees.gd")
const EAST_WATER := -201.0                 # CityMap.RIVER_X1: the east bank starts here
const WEST_WATER := -227.0                 # CityMap.RIVER_X0
const BRIDGE_GAP := 24.0                   # nothing within this of Tower Bridge (z 0)
# fishing spots: [x, z, yaw] (yaw 0 = the water is to the west, -x; PI = the water is to the east)
const FISH := [[-198.8, -52.0, 0.0], [-198.8, 118.0, 0.0], [-229.2, 66.0, PI]]

static var _wy := INF                      # the river's surface y (a float: nothing to clear on reload)

static func register() -> void:
	Props.register("nature_reed", {
		"build": _reed_meshes, "place": _reed_spots,
		"r": .4, "free": false, "dist": 90.0, "density": [1.0, .8, .6], "regions": ["riverside"]})
	Props.register("nature_boat", {
		"build": _boat_meshes, "place": _boat_spots,
		"r": 1.6, "free_r": .5, "free_h": .8, "dist": 90.0, "density": 1.0, "regions": ["riverside"],
		"collider": {"box": Vector3(1.2, .55, 3.4)}})
	Props.register("nature_fishing", {
		"build": _fish_mesh, "place": _fish_spots,
		"r": 1.2, "free_r": .5, "free_h": 1.0, "dist": 90.0, "density": 1.0, "regions": ["riverside"]})

# ================================================================ helpers
# the river's surface (main.water_rects, read once the world is up; -.35 until then)
static func nature_water_y() -> float:
	if _wy != INF: return _wy
	var main: Node = Props.me.get_parent() if Props.me and is_instance_valid(Props.me) else null
	var rects = main.get("water_rects") if main else null
	if rects is Array:
		for r in rects:
			if -214.0 >= float(r[0]) and -214.0 <= float(r[1]) and -60.0 >= float(r[2]) and -60.0 <= float(r[3]):
				_wy = float(r[4]); return _wy
	return -.35

# a wooden rowing boat, bow to +z, keel at y 0: hull colour, gunwale colour
static func nature_boat(hull: Color, rim: Color, beached := false) -> ArrayMesh:
	var m := Kit.mesher()
	var o := [Vector2(0, 1.75), Vector2(.45, 1.2), Vector2(.62, .3), Vector2(.58, -.9), Vector2(.46, -1.45),
		Vector2(-.46, -1.45), Vector2(-.58, -.9), Vector2(-.62, .3), Vector2(-.45, 1.2)]
	var rings := [[0.0, .62], [.34, .93], [.5, 1.0]]                      # [y, outline scale]
	m.layer = "cut"                                                        # both sides drawn: the inside shows
	for k in 2:
		var y0: float = rings[k][0]; var y1: float = rings[k + 1][0]; var s0: float = rings[k][1]; var s1: float = rings[k + 1][1]
		var col := hull if k == 0 else rim
		for i in o.size():
			var p: Vector2 = o[i]; var q: Vector2 = o[(i + 1) % o.size()]
			m.quad(Vector3(p.x * s0, y0, p.y * s0 + (.08 if k == 0 else 0.0)), Vector3(q.x * s0, y0, q.y * s0 + (.08 if k == 0 else 0.0)),
				Vector3(q.x * s1, y1, q.y * s1), Vector3(p.x * s1, y1, p.y * s1), col)
	m.layer = "solid"
	var fl := PackedVector2Array()
	for i in range(o.size() - 1, -1, -1): fl.append((o[i] as Vector2) * .7)
	m.prism(fl, .0, .1, {"side": null, "top": "nature_wood"})            # the floor boards
	m.box(Vector3(0, .34, .45), Vector3(1.05, .05, .26), "nature_wood")  # two seats
	m.box(Vector3(0, .34, -.75), Vector3(1.0, .05, .26), "nature_wood")
	m.box(Vector3(.22, .13, -.1), Vector3(.07, .05, 2.1), Color("b08a58")) # the oars, lying inside
	m.box(Vector3(-.2, .13, .0), Vector3(.07, .05, 2.1), Color("b08a58"))
	m.box(Vector3(0, .45, 1.62), Vector3(.12, .1, .12), rim)
	if beached: m.box(Vector3(0, .02, 0), Vector3(.5, .04, 2.6), Color("d9b874"))   # sand heaped along the keel
	return m.commit()

static func _tiles() -> void:
	T._tiles()
	Kit.tile("nature_wood", 16, 8, func(i: Image):
		i.fill(Color("b58b5a"))
		for y in [2, 5]: Kit.p_rect(i, 0, y, 16, 1, Color("9c7449"))
		Kit.p_rect(i, 5, 0, 1, 2, Color("9c7449")); Kit.p_rect(i, 11, 3, 1, 2, Color("9c7449")); Kit.p_rect(i, 3, 6, 1, 2, Color("9c7449")))
	Kit.tile("nature_reed", 16, 16, func(i: Image):
		var hs := [11, 14, 9, 15, 12, 8, 13, 16, 10, 14, 7, 12, 15, 9, 13, 11]
		for x in 16:
			var h: int = hs[x]
			Kit.p_rect(i, x, 16 - h, 1, h, Color("5f9440") if x % 2 == 0 else Color("7aa84e"))
			T._w(i, x, 16 - h, Color("a6c56a"))
		for x: int in [3, 7, 12]:                                            # cattails
			var y: int = 16 - int(hs[x])
			Kit.p_rect(i, x, y, 1, 3, Color("8a5a32")); T._w(i, x, maxi(y - 1, 0), Color("6a8a3a")))

# ================================================================ reeds
static func _reed_meshes() -> Array:
	_tiles()
	var out := []
	for v in 3:
		var m := Kit.mesher(); m.layer = "cut"
		var h: float = [1.3, 1.6, 1.05][v]; var w: float = [1.0, 1.2, .8][v]
		for k in 3:
			var a := PI * k / 3.0 + .3 * v
			var d := Vector3(sin(a), 0, cos(a)) * w * .5
			var off := Vector3(cos(a * 2.0) * .12, 0, sin(a * 3.0) * .12)
			m.quad(off - d, off + d, off + d + Vector3(0, h, 0), off - d + Vector3(0, h, 0), "nature_reed")
		out.append(m.commit())
	return out

static func _near_spot(z: float, east: bool, d: float) -> bool:
	for f in FISH:
		if (float(f[0]) > -214.0) == east and absf(float(f[1]) - z) < d: return true
	for b in _boat_list(z - 20.0, z + 20.0):
		if (b.x > -214.0) == east and absf(b.y - z) < d: return true
	return false

static func _reed_spots(rect: Rect2, rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	var wy := nature_water_y()
	var z := ceilf(rect.position.y / 2.6) * 2.6
	while z < rect.end.y:
		for east in [true, false]:
			var wet := CityMap.roll(-214.0 + (1.0 if east else -1.0), z, "nature_rw") < .5
			var x: float = (EAST_WATER - .55 if east else WEST_WATER + .55) if wet else (EAST_WATER + .45 if east else WEST_WATER - .45)
			var p := Vector2(x, z + rng.randf_range(-.6, .6))
			if not rect.has_point(p) or absf(z) < BRIDGE_GAP or CityMap.roll(x, z, "nature_rr") > .55: continue
			if _near_spot(z, east, 3.4): continue
			var at = Vector3(p.x, wy - .2, p.y) if wet else p
			out.append(T.nature_meet(Props.at(at, rng.randf() * TAU, rng.randi() % 3, rng.randf_range(.85, 1.15)), "kamis" if CityMap.roll(p.x, p.y, "nature_nh") < .6 else "nehir", .12))
		z += 2.6
	return out

# ================================================================ moored rowing boats
static func _boat_meshes() -> Array:
	_tiles()
	var out := []
	for c in [[Color("2f6fb8"), Color("f3f0e8")], [Color("f3f0e8"), Color("2f6fb8")], [Color("d8463a"), Color("f3f0e8")]]:
		out.append(Kit.merge([nature_boat(c[0], c[1]), _mooring()]))
	return out

# the rope from the bow to a post on the bank (+x side, 2 m out); the post reaches well down into the bank
static func _mooring() -> ArrayMesh:
	var m := Kit.mesher()
	m.cyl(Vector3(2.0, -1.4, 1.0), .09, 2.6, 5, "nature_wood")
	m.cyl(Vector3(2.0, 1.2, 1.0), .11, .06, 5, Color("8a6a44"))
	T.nature_tube(m, [Vector3(0, .5, 1.65), Vector3(1.0, .55, 1.4), Vector3(1.96, 1.05, 1.02)], [.025, .025, .025], 3, Color("d9cfa8"))
	return m.commit()

# every moored boat between z0 and z1 (Vector2(x, z)); fixed: the reeds keep away from them
static func _boat_list(z0: float, z1: float) -> Array:
	var out := []
	var z := ceilf(z0 / 17.0) * 17.0
	while z < z1:
		if absf(z) >= BRIDGE_GAP:
			for east in [true, false]:
				var x := EAST_WATER - 1.7 if east else WEST_WATER + 1.7
				if CityMap.roll(x, z, "nature_mb") < .35:
					var near := false
					for f in FISH: near = near or ((float(f[0]) > -214.0) == east and absf(float(f[1]) - z) < 6.0)
					if not near: out.append(Vector2(x, z))
		z += 17.0
	return out

static func _boat_spots(rect: Rect2, rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	var wy := nature_water_y()
	for b: Vector2 in _boat_list(rect.position.y, rect.end.y):
		if not rect.has_point(b): continue
		var east := b.x > -214.0
		var a := Props.at(Vector3(b.x, wy - .14, b.y), (0.0 if east else PI) + rng.randf_range(-.06, .06), rng.randi() % 3)
		out.append(T.nature_meet(a, "kayik", .35))
	return out

# ================================================================ fishing spots (+x = the land, -x = the water)
static func _fish_mesh() -> ArrayMesh:
	_tiles()
	var m := Kit.mesher()
	m.box(Vector3(-3.5, .06, 0), Vector3(3.9, .1, 1.5), {"top": "nature_wood", "side": Color("9c7449")})   # the jetty
	for x in [-2.2, -5.2]:
		for z in [-.66, .66]: m.cyl(Vector3(x, -1.6, z), .08, 1.72, 5, Color("8a6a44"))
	m.box(Vector3(-4.7, .42, 0), Vector3(.4, .06, 1.3), "nature_wood")                    # the bench, facing the water
	m.box(Vector3(-4.48, .68, 0), Vector3(.05, .34, 1.3), "nature_wood")
	for z in [-.55, .55]: m.box(Vector3(-4.7, .25, z), Vector3(.36, .34, .06), Color("6f6a60"))
	T.nature_tube(m, [Vector3(-4.85, .45, .5), Vector3(-6.2, 1.5, .9), Vector3(-7.4, 2.1, 1.2)], [.025, .02, .012], 3, Color("3a3d44"))   # the rod
	m.box(Vector3(-7.4, .6, 1.2), Vector3(.012, 3.0, .012), Color("e8e8e8"))           # the line down to the water
	m.cyl(Vector3(-3.9, .11, -.45), .17, .3, 6, Color("2f7fd0"), .2)                     # a bucket
	m.box(Vector3(-3.4, .2, .45), Vector3(.4, .2, .26), {"top": Color("3aa36a"), "side": Color("2f8a58")})  # a tackle box
	return m.commit()

static func _fish_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for f in FISH:
		var p := Vector2(float(f[0]), float(f[1]))
		if rect.has_point(p): out.append(T.nature_meet(Props.at(p, float(f[2])), "olta", .8))
	return out
