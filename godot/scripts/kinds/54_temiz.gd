# TEMİZ (10.3, builder 54_): the bare spots from the 10.2 tour, dressed. Clean flat colours, no dark noise.
#   tz_lawn     the big asphalt lot between downtown and Yeşiltepe (x -60..96, z 156..206) is now a little park:
#               mown lawns (soft two-green stripes, a pale stone edge) with paved paths between them
#   tz_tree     round greens, cypresses and orange trees on those lawns (53_yesiltepe's tree meshes)
#   tz_bench    wooden benches along the park paths
#   tz_lamp     slim park lamps on the path corners, the globe lit after dark
#   tz_bay      white parking-bay lines along the lot's north edge, next to the city
#   tz_planter  the wide grey downtown plazas (HOME, the riverside blocks, ...): stone planters with a shrub and
#               flowers, half of them with a wooden bench on one side
#   tz_inlay    a cream and terracotta paving medallion where a plaza has 3 m of open ground
#   tz_walk     the suburb streets get a kerb and a pale sidewalk on both sides (short flat pieces that follow the slope)
# The lot keeps a 16 m lane free at x = 6 (the road into Yeşiltepe starts there) and keeps off the airfield fence.
extends RefCounted

const YT := preload("res://scripts/kinds/53_yesiltepe.gd")
const LOT := Rect2(-60.0, 157.0, 156.0, 49.0)        # x -60..96, z 157..206
const LANE := Vector2(-2.0, 14.0)                    # x range kept clear (the road through)
const LAWN_W := 9.0
const LAWN_D := 7.5
const STEP_X := 11.5                                  # lawn + a 2.5 m path
const STEP_Z := 9.5                                   # lawn + a 2 m path
const ROWS_Z := [171.0, 180.5, 190.0, 199.5]          # lawn row centres (the parking bays are north of the first)
const WALK_W := 2.0

static func register() -> void:
	if "--temiz=off" in OS.get_cmdline_user_args(): return          # dev: the "before" city for shots / perftour A/B
	Props.register("tz_lawn", {
		"build": _lawn_mesh, "place": _lawn_spots,
		"r": 5.0, "decal": true, "lift": .025, "dist": 150.0, "density": [1.0, 1.0, 1.0], "regions": ["downtown"]})
	Props.register("tz_tree", {
		"build": YT._tree_meshes, "place": _tree_spots,
		"r": .9, "free_r": 1.2, "free_h": 3.6, "wall": 2.5, "dist": 150.0, "density": [1.0, .85, .7], "regions": ["downtown"],
		"collider": {"cyl": Vector2(.2, 2.6)}})
	Props.register("tz_bench", {
		"build": _bench_mesh, "place": _bench_spots,
		"r": .9, "free_r": .6, "free_h": .9, "wall": 1.2, "dist": 70.0, "density": [1.0, 1.0, 1.0], "regions": ["downtown"],
		"collider": {"box": Vector3(1.8, .5, .5)}})
	Props.register("tz_lamp", {
		"build": _lamp_mesh, "place": _lamp_spots,
		"r": .4, "free_r": .3, "free_h": 3.0, "wall": 1.2, "dist": 150.0, "density": [1.0, 1.0, 1.0], "regions": ["downtown"],
		"collider": {"cyl": Vector2(.1, 3.2)}})
	Props.register("tz_bay", {
		"build": _bay_mesh, "place": _bay_spots,
		"r": .3, "decal": true, "dist": 70.0, "density": [1.0, 1.0, 1.0], "regions": ["downtown"]})
	Props.register("tz_planter", {
		"build": _planter_meshes, "place": _planter_spots,
		"r": 1.6, "free_r": 1.6, "free_h": 1.6, "wall": 2.2, "dist": 110.0, "density": [1.0, .9, .75], "regions": ["downtown"],
		"collider": {"box": Vector3(2.6, .55, 2.6)}})
	Props.register("tz_inlay", {
		"build": _inlay_mesh, "place": _inlay_spots,
		"r": 3.0, "decal": true, "free": true, "free_r": 3.0, "free_h": .9, "lift": .028, "dist": 110.0,
		"density": [1.0, 1.0, 1.0], "regions": ["downtown"]})
	Props.register("tz_walk", {
		"build": _walk_mesh, "place": _walk_spots,
		"r": 1.0, "decal": true, "lift": .03, "dist": 90.0, "density": [1.0, 1.0, 1.0], "regions": ["suburbs"]})

static func _in_lane(x: float, pad: float) -> bool: return x > LANE.x - pad and x < LANE.y + pad

# ================================================================ the lot park
static func _lawn_mesh() -> Array:          # one park cell: the lawn plus half the paved path round it, so cells tile
	Kit.tile("tz_lawn", 48, 40, func(i: Image):
		i.fill(Color("d8d2c4"))                                                      # pale paving
		for x in range(0, 48, 8): Kit.p_rect(i, x, 0, 1, 40, Color("cfc8b8"))         # soft joints
		for y in range(0, 40, 8): Kit.p_rect(i, 0, y, 48, 1, Color("cfc8b8"))
		Kit.p_rect(i, 5, 4, 38, 32, Color("ece6d6"))                                  # the stone edge
		Kit.p_rect(i, 6, 5, 36, 30, Color("89bf68"))                                  # the lawn
		for k in 6: if k % 2 == 1: Kit.p_rect(i, 6 + k * 6, 5, 6, 30, Color("93c772")))    # mown stripes, soft
	var m := Kit.mesher()
	m.decal(Vector3.ZERO, STEP_X, STEP_Z, "tz_lawn")
	return [m.commit()]

static func _lawns() -> Array:          # lawn centres
	var out := []
	for z in ROWS_Z:
		var x := LOT.position.x + STEP_X * .5
		while x + STEP_X * .5 <= LOT.end.x:
			if not _in_lane(x, STEP_X * .5): out.append(Vector2(x, z))
			x += STEP_X
	return out

static func _lawn_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for p: Vector2 in _lawns(): if rect.has_point(p): out.append(Props.at(p, 0.0))
	return out

static func _tree_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for c: Vector2 in _lawns():
		for o: Vector2 in [Vector2(-2.6, -1.4), Vector2(2.4, 1.6)]:
			var p: Vector2 = c + o
			if not rect.has_point(p) or CityMap.roll(p.x, p.y, "tz_t") > .75: continue
			out.append(Props.at(p, CityMap.roll(p.x, p.y, "tz_ty") * TAU, int(CityMap.roll(p.x, p.y, "tz_tv") * 3.0)))
	return out

static func _bench_mesh() -> Array:
	var m := Kit.mesher()
	for sx in [-.7, .7]: m.box(Vector3(sx, .2, 0), Vector3(.1, .4, .42), Color("6f7478"))       # legs
	m.box(Vector3(0, .43, 0), Vector3(1.8, .07, .44), Color("c08a52"))                        # seat
	m.box(Vector3(0, .72, -.2), Vector3(1.8, .3, .06), Color("b88049"))                       # back
	return [m.commit()]

static func _bench_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for c: Vector2 in _lawns():
		var p := c + Vector2(0, LAWN_D * .5 + .45)          # on the path south of the lawn, looking north at it
		if rect.has_point(p) and CityMap.roll(p.x, p.y, "tz_b") < .5: out.append(Props.at(p, PI))
	return out

static func _lamp_mesh() -> Array:            # a slim park lamp; its globe glows after dark (Kit's night layer)
	var m := Kit.mesher()
	m.cyl(Vector3.ZERO, .16, .3, 6, Color("4a5560"))
	m.cyl(Vector3(0, .3, 0), .06, 2.9, 6, Color("5a6672"))
	m.box(Vector3(0, 3.22, 0), Vector3(.26, .06, .26), Color("4a5560"))
	m.layer = "night"; m.shade = false
	m.box(Vector3(0, 3.42, 0), Vector3(.34, .34, .34), Kit.tile_color(Color("ffe2a0")))
	return [m.commit()]

static func _lamp_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for c: Vector2 in _lawns():                       # on the path corner, every cell
		var p: Vector2 = c + Vector2(-STEP_X * .5, -STEP_Z * .5)
		if rect.has_point(p) and not _in_lane(p.x, 1.0): out.append(Props.at(p, 0.0))
	return out

static func _bay_mesh() -> Array:
	var m := Kit.mesher()
	m.decal(Vector3.ZERO, .14, 5.0, Color("f4f2ea"))
	return [m.commit()]

static func _bay_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	var x := LOT.position.x + 1.0
	while x <= LOT.end.x - 1.0:
		var p := Vector2(x, 162.5)
		if rect.has_point(p) and not _in_lane(x, 1.0): out.append(Props.at(p, 0.0))
		x += 2.7
	return out

# ================================================================ the downtown plazas
static func _planter_meshes() -> Array:
	var out := []
	for v in 4:
		var m := Kit.mesher()
		m.box(Vector3(0, .25, 0), Vector3(2.6, .5, 2.6), Color("e6dcc8"))                     # stone rim
		m.box(Vector3(0, .51, 0), Vector3(2.4, .04, 2.4), Color("7a5a3e"))                    # soil
		m.box(Vector3(0, .53, 0), Vector3(2.3, .04, 2.3), Color("6aa24a"))                    # grass
		var leaf: Color = [Color("5f9642"), Color("6aa24a"), Color("4f8a46"), Color("74ae52")][v]
		m.cyl(Vector3(0, .5, 0), .7, .9, 7, leaf, .45)                                         # the shrub
		m.cone(Vector3(0, 1.4, 0), .45, .4, 7, leaf.lightened(.08))
		var fl := [Color("f07ab0"), Color("f2d04a"), Color("ffffff"), Color("b07ae0")]
		for k in 8:
			var a := TAU * k / 8.0
			m.box(Vector3(cos(a) * .95, .6, sin(a) * .95), Vector3(.16, .12, .16), fl[(k + v) % 4])
		if v % 2 == 1:                                                                          # a bench on one side
			m.box(Vector3(0, .43, 1.55), Vector3(2.0, .07, .5), Color("c08a52"))
			for sx in [-.85, .85]: m.box(Vector3(sx, .2, 1.55), Vector3(.1, .4, .44), Color("6f7478"))
		out.append(m.commit())
	return out

static func _plots_in(rect: Rect2) -> Array:
	var out := []
	for x: float in CityMap.PX:
		for z: float in CityMap.PZ:
			if rect.grow(CityMap.PLOT_HW).has_point(Vector2(x, z)): out.append(Vector2(x, z))
	return out

static func _planter_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for c: Vector2 in _plots_in(rect):
		if CityMap.region_of(c.x, c.y) != "downtown" or Midtown.has(c.x, c.y): continue
		for o in [Vector2(-8.5, -8.5), Vector2(8.5, -8.5), Vector2(-8.5, 8.5), Vector2(8.5, 8.5), Vector2(0, -10.0), Vector2(0, 10.0)]:
			var p: Vector2 = c + o
			if not rect.has_point(p) or CityMap.roll(p.x, p.y, "tz_pl") > .55: continue
			out.append(Props.at(p, 0.0, int(CityMap.roll(p.x, p.y, "tz_pv") * 4.0)))
	return out

static func _inlay_mesh() -> Array:
	Kit.tile("tz_inlay", 48, 48, func(i: Image):
		i.fill(Color("ebe3cf"))
		Kit.p_rect(i, 2, 2, 44, 3, Color("cf8f66")); Kit.p_rect(i, 2, 43, 44, 3, Color("cf8f66"))
		Kit.p_rect(i, 2, 2, 3, 44, Color("cf8f66")); Kit.p_rect(i, 43, 2, 3, 44, Color("cf8f66"))
		for y in 48:                                                     # a soft diamond in the middle
			var w := 16 - absi(y - 24)
			if w > 0: Kit.p_rect(i, 24 - w, y, w * 2, 1, Color("e0c39c"))
		Kit.p_rect(i, 21, 21, 6, 6, Color("cf8f66")))
	var m := Kit.mesher()
	m.decal(Vector3.ZERO, 6.0, 6.0, "tz_inlay")
	return [m.commit()]

static func _inlay_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for c: Vector2 in _plots_in(rect):
		if CityMap.region_of(c.x, c.y) != "downtown" or Midtown.has(c.x, c.y): continue
		for o in [Vector2.ZERO, Vector2(0, 7.0), Vector2(0, -7.0)]:      # the middle, else a bit north or south of it
			var p: Vector2 = c + o
			if rect.has_point(p) and CityMap.is_free(p.x, p.y, 3.0, 1.0): out.append(Props.at(p, 0.0)); break
	return out

# ================================================================ the suburb kerbs + sidewalks
static func _walk_mesh() -> Array:
	Kit.tile("tz_slab", 16, 16, func(i: Image):
		i.fill(Color("d9d4c8"))
		Kit.p_rect(i, 0, 15, 16, 1, Color("cbc5b8")); Kit.p_rect(i, 15, 0, 1, 16, Color("cbc5b8")))     # soft joints
	var m := Kit.mesher()
	m.decal(Vector3(0, 0, 0), 3.0, WALK_W, "tz_slab")
	m.decal(Vector3(0, .004, -WALK_W * .5 - .1), 3.0, .22, Color("f1efe8"))     # the kerb's bright edge on the road side
	return [m.commit()]

# a piece of sidewalk: centre p, along = the road's direction, out = away from the road. Tilted to the slope.
static func _piece(p: Vector2, along: Vector2, out: Vector2) -> Dictionary:
	var a := Props.at(p, atan2(out.x, out.y))
	var hx := CityMap.terrain_y(p.x + along.x * 1.5, p.y + along.y * 1.5) - CityMap.terrain_y(p.x - along.x * 1.5, p.y - along.y * 1.5)
	var hz := CityMap.terrain_y(p.x + out.x, p.y + out.y) - CityMap.terrain_y(p.x - out.x, p.y - out.y)
	var t1 := Vector3(along.x * 3.0, hx, along.y * 3.0); var t2 := Vector3(out.x * 2.0, hz, out.y * 2.0)
	var n := t1.cross(t2).normalized()
	if n.y < 0: n = -n
	a["n"] = n
	return a

static func _walk_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for rz: float in YT.ROADS_Z:                                # east-west streets, 13 m wide
		for side in [-1.0, 1.0]:
			var x := -138.5
			while x <= 124.5:
				var p := Vector2(x, rz + side * (6.5 + WALK_W * .5 + .1))
				if rect.has_point(p) and absf(x - YT._ns_x(rz)) > 7.5 + 1.6: out.append(_piece(p, Vector2(1, 0), Vector2(0, side)))
				x += 3.0
	var z := 211.5                                              # the road through, 15 m wide
	while z <= 334.5:
		var near := false
		for rz: float in YT.ROADS_Z: near = near or absf(z - rz) < 6.5 + 1.6
		if not near:
			var dx := (YT._ns_x(z + .5) - YT._ns_x(z - .5))
			var al := Vector2(dx, 1.0).normalized()
			for side in [-1.0, 1.0]:
				var o: Vector2 = Vector2(al.y, -al.x) * side
				var p: Vector2 = Vector2(YT._ns_x(z), z) + o * (7.5 + WALK_W * .5 + .1)
				if rect.has_point(p): out.append(_piece(p, al, o))
		z += 3.0
	return out
