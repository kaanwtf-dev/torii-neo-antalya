# CITY KIT examples (8.3): three small real kinds, all over downtown. Copy this file's shape for your own kinds:
# one file in scripts/kinds/, a `static func register()` that calls Props.register for each kind, tiles and meshes
# built in small static functions. See godot/CITY_KIT.md.
#   manhole   round covers in the lanes and storm drains along the kerbs (flat decals, no checks)
#   hydrant   red fire hydrants at the kerb (a small collider she bumps into)
#   trash     bin bags and cartons against the walls (three piles; she walks through them)
extends RefCounted

static func register() -> void:
	Props.register("manhole", {
		"build": _manhole_meshes, "place": _manhole_spots,
		"decal": true, "dist": 70.0, "density": [1.0, .8, .6], "regions": ["downtown", "park"]})
	Props.register("hydrant", {
		"build": _hydrant_mesh, "place": _hydrant_spots,
		"r": .3, "dist": 85.0, "density": [1.0, 1.0, .8], "regions": ["downtown", "park"],
		"collider": {"cyl": Vector2(.17, .5)}})                # under .55 m: nothing she can ledge-climb
	Props.register("trash", {"solid": true,
		"build": _trash_meshes, "place": _trash_spots,
		"r": .6, "free_r": .3, "dist": 75.0, "density": [1.0, .7, .45], "regions": ["downtown"]})   # free_r: it leans on a wall

# ---------------------------------------------------------------- manhole covers + storm drains
static func _manhole_meshes() -> Array:
	Kit.tile("manhole", 16, 16, func(i: Image):
		Kit.p_circle(i, 8, 8, 8.0, Color("3c3f4a"))
		Kit.p_circle(i, 8, 8, 6.6, Color("6a6e7c"))
		for k in [3, 6, 9, 12]:                                # the cast grid
			Kit.p_rect(i, k, 3, 1, 10, Color("4d515e")); Kit.p_rect(i, 3, k, 10, 1, Color("4d515e"))
		Kit.p_ring(i, 8, 8, 6.6, 1.0, Color("868b9a")))
	Kit.tile("drain", 16, 8, func(i: Image):
		i.fill(Color("5d616e"))
		Kit.p_frame(i, Color("868b9a"))
		for x in range(2, 14, 2): Kit.p_rect(i, x, 2, 1, 4, Color("1d1f27")))
	var a := Kit.mesher(); a.layer = "cut"; a.decal(Vector3.ZERO, .95, .95, "manhole")
	var b := Kit.mesher(); b.decal(Vector3.ZERO, .9, .45, "drain")
	return [a.commit(), b.commit()]

static func _manhole_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in CityMap.road_slots(rect, 8.0):
		if s["cross"]: continue
		var p: Vector2 = s["pos"]; var side := Vector2(-s["dir"].y, s["dir"].x)
		var k := CityMap.roll(p.x, p.y, "manhole")
		var q := Vector2.INF; var a := 0.0; var v := 0
		if k < .14: q = p + side * (2.2 if k < .07 else -2.2); a = s["yaw"]                         # mid-lane cover
		elif k < .32: q = p + side * (3.95 if k < .23 else -3.95); a = s["yaw"] + PI * .5; v = 1      # drain in the gutter
		# decals skip the keep-clear checks: stay on real street (not the bridge ramps, not the runway)
		if q != Vector2.INF and CityMap.surface(q.x, q.y) == CityMap.ROAD: out.append(Props.at(q, a, v))
	return out

# ---------------------------------------------------------------- fire hydrant
static func _hydrant_mesh() -> Mesh:
	Kit.tile("hydrant", 16, 16, func(i: Image):
		i.fill(Color("c93a30"))
		Kit.p_rect(i, 0, 0, 16, 2, Color("e4604f"))            # the light catches the shoulder
		Kit.p_rect(i, 0, 10, 16, 1, Color("962721"))
		Kit.p_rect(i, 0, 14, 16, 2, Color("962721")))
	var red := Color("c93a30"); var dark := Color("962721"); var cap := Color("e9e2d2")
	var m := Kit.mesher()
	m.cyl(Vector3.ZERO, .17, .05, 6, dark)                     # foot
	m.cyl(Vector3(0, .05, 0), .115, .43, 6, "hydrant")         # barrel
	m.cyl(Vector3(0, .48, 0), .15, .045, 6, dark)              # collar
	m.cyl(Vector3(0, .525, 0), .12, .11, 6, red, .055)         # dome
	m.box(Vector3(0, .665, 0), Vector3(.055, .06, .055), cap)  # the nut on top
	m.box(Vector3(.155, .34, 0), Vector3(.09, .1, .1), cap)    # side caps
	m.box(Vector3(-.155, .34, 0), Vector3(.09, .1, .1), cap)
	m.box(Vector3(0, .3, .15), Vector3(.14, .14, .09), cap)    # the big outlet, towards the street
	return m.commit()

static func _hydrant_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in CityMap.curb_slots(rect, 4.0, .7, 5.5):
		if CityMap.roll(s["pos"].x, s["pos"].y, "hydrant") < .075: out.append(s)     # a slot is a placement: pos + yaw (faces the street)
	return out

# ---------------------------------------------------------------- trash: bin bags and cartons
static func _bag(m: Kit.Mesher, at: Vector3, r: float, col: Color) -> void:
	var skin := ["bag", col]
	m.cyl(at, r * .72, r * .5, 5, skin, r)
	m.cyl(at + Vector3(0, r * .5, 0), r, r * .55, 5, skin, r * .62)
	m.cone(at + Vector3(0, r * 1.05, 0), r * .62, r * .42, 5, skin)
	m.box(at + Vector3(0, r * 1.5, 0), Vector3(.07, .1, .07), col.lightened(.25))    # the knot

static func _carton(m: Kit.Mesher, at: Vector3, s: Vector3, yaw: float) -> void:
	var was := m.xf
	m.xf = was * Transform3D(Basis(Vector3.UP, yaw), at)
	m.box(Vector3(0, s.y * .5, 0), s, {"side": "carton", "top": "carton_top"})
	m.xf = was

static func _trash_meshes() -> Array:
	Kit.tile("bag", 16, 16, func(i: Image):                     # light, so a vertex colour tints it: creases only
		i.fill(Color("d9dbe4"))
		for k in 4: Kit.p_rect(i, 1 + k * 4, 2 + (k % 2) * 3, 1, 9, Color("b4b8c8"))
		Kit.p_rect(i, 0, 13, 16, 3, Color("c3c6d3")))
	Kit.tile("carton", 16, 16, func(i: Image):
		i.fill(Color("c9a06a"))
		Kit.p_frame(i, Color("a57f4f"))
		Kit.p_rect(i, 4, 6, 8, 4, Color("e7dcc6")); Kit.p_rect(i, 5, 8, 6, 1, Color("8a8f9c")))      # a label
	Kit.tile("carton_top", 16, 16, func(i: Image):
		i.fill(Color("c9a06a"))
		Kit.p_frame(i, Color("a57f4f"))
		Kit.p_rect(i, 0, 7, 16, 2, Color("e3cfa4")))            # tape
	var slate := Color("3d4660"); var green := Color("3f7a57"); var grey := Color("5b6072")
	var a := Kit.mesher()                                       # two bags
	_bag(a, Vector3(-.2, 0, .05), .3, slate); _bag(a, Vector3(.26, 0, .12), .24, grey)
	var b := Kit.mesher()                                       # three bags and a carton
	_bag(b, Vector3(-.3, 0, .0), .3, slate); _bag(b, Vector3(.12, 0, .22), .26, green); _bag(b, Vector3(.1, 0, -.12), .22, grey)
	_carton(b, Vector3(.52, 0, -.02), Vector3(.42, .34, .36), .3)
	var c := Kit.mesher()                                       # a bag on a stack of cartons
	_carton(c, Vector3(-.1, 0, 0), Vector3(.5, .36, .44), -.15); _carton(c, Vector3(-.06, .36, .02), Vector3(.38, .26, .34), .35)
	_bag(c, Vector3(.42, 0, .1), .27, green)
	return [a.commit(), b.commit(), c.commit()]

static func _trash_spots(rect: Rect2, rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in CityMap.wall_slots(rect, 2.5, .6, 1.2):
		var want := .05 if s["front"] else .15                  # mostly round the back
		if rng.randf() < want: out.append(Props.at(s["pos"], s["yaw"] + rng.randf_range(-.35, .35), rng.randi() % 3, rng.randf_range(.9, 1.12)))
	return out
