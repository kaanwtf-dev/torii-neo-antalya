# NATURE · THE PARK (8.3, builder 50_). See godot/CITY_KIT.md (+ TURKCE.md for the words).
#   nature_picnic   wooden picnic tables (piknik): the park's quiet corners and the river's West Bank
#   nature_swing    a swing set (salıncak)      \
#   nature_slide    a slide (kaydırak)           > the playground (oyun parkı) in the park's south-east corner
#   nature_seesaw   a seesaw (tahterevalli)     /
#   nature_playmat  the soft red ground under the playground (flat)
# The park's ring of orange trees (50_nature_trees) leaves that corner free. No pond: the park has no room left
# between the fountain's keep-clear, the paths and 7.2's own palms and trees.
extends RefCounted

const T := preload("res://scripts/kinds/50_nature_trees.gd")
const PLAY := Vector2(27.6, -52.4)          # the playground's middle (the park is x 5.5..34.5, z -74.5..-45.5)
const PICNIC := [Vector2(10.6, -54.8), Vector2(12.4, -71.2), Vector2(29.6, -67.6)]

static func register() -> void:
	Props.register("nature_swing", {
		"build": _swing_mesh, "place": func(rect, _rng, _cell): return _one(rect, PLAY + Vector2(-2.0, 2.2), 0.0, "salincak"),
		"r": 1.5, "free_r": 1.1, "free_h": 2.0, "dist": 90.0, "density": 1.0, "regions": ["park"],
		"collider": {"box": Vector3(2.9, 2.2, .3)}})
	Props.register("nature_slide", {
		"build": _slide_mesh, "place": func(rect, _rng, _cell): return _one(rect, PLAY + Vector2(2.9, -.8), CityMap.yaw_of(Vector2(-1, 0)), "kaydirak"),
		"r": 1.4, "free_r": .5, "free_h": 1.8, "dist": 90.0, "density": 1.0, "regions": ["park"],
		"collider": {"cyl": Vector2(.55, 1.6)}})
	Props.register("nature_seesaw", {
		"build": _seesaw_mesh, "place": func(rect, _rng, _cell): return _one(rect, PLAY + Vector2(-1.4, -2.5), PI * .5, "tahterevalli"),
		"r": 1.5, "free_r": .4, "free_h": .8, "dist": 90.0, "density": 1.0, "regions": ["park"]})
	Props.register("nature_playmat", {
		"build": _mat_mesh, "place": func(rect, _rng, _cell): return _one(rect, PLAY, 0.0, "oyun_parki"),
		"decal": true, "r": 3.0, "dist": 90.0, "density": 1.0, "regions": ["park"]})
	Props.register("nature_picnic", {
		"build": _picnic_mesh, "place": _picnic_spots,
		"r": 1.2, "free_r": .7, "free_h": 1.0, "dist": 90.0, "density": 1.0, "regions": ["park", "riverside"],
		"collider": {"box": Vector3(1.7, .76, 1.6)}})

static func _one(rect: Rect2, p: Vector2, yaw: float, word: String) -> Array:
	if not rect.has_point(p): return []
	return [T.nature_meet(Props.at(p, yaw), word, 1.0)]

# ================================================================ playground
static func _tiles() -> void:
	T._tiles()
	Kit.tile("nature_playmat", 16, 16, func(i: Image):
		i.fill(Color("c8624a")); Kit.p_frame(i, Color("b4553f"))
		Kit.p_rect(i, 7, 0, 2, 16, Color("bd5a44")); Kit.p_rect(i, 0, 7, 16, 2, Color("bd5a44")))

static func _swing_mesh() -> ArrayMesh:
	_tiles()
	var m := Kit.mesher()
	var frame := Color("3a8fd0"); var chain := Color("b9bcc4")
	for x in [-1.35, 1.35]:                                                 # the A-frame legs, splayed along z
		T.nature_tube(m, [Vector3(x, 0, -.75), Vector3(x, 2.1, 0)], [.05, .05], 5, frame)
		T.nature_tube(m, [Vector3(x, 0, .75), Vector3(x, 2.1, 0)], [.05, .05], 5, frame)
	m.box(Vector3(0, 2.12, 0), Vector3(2.8, .1, .1), frame)
	for x in [-.6, .6]:
		for dx in [-.2, .2]: m.box(Vector3(x + dx, 1.3, 0), Vector3(.02, 1.62, .02), chain)
		m.box(Vector3(x, .48, 0), Vector3(.5, .05, .2), Color("f2b632"))
	return m.commit()

static func _slide_mesh() -> ArrayMesh:
	_tiles()
	var m := Kit.mesher()
	var frame := Color("e0483c"); var chute := Color("f2b632")
	for x in [-.4, .4]:
		for z in [-.4, .4]: m.box(Vector3(x, .75, z), Vector3(.07, 1.5, .07), frame)
	m.box(Vector3(0, 1.5, 0), Vector3(.9, .08, .9), {"top": "nature_wood", "side": frame})       # the platform
	for x in [-.42, .42]: m.box(Vector3(x, 1.8, 0), Vector3(.05, .5, .85), frame)              # its side rails
	for x in [-.3, .3]: T.nature_tube(m, [Vector3(x, 0, -1.35), Vector3(x, 1.5, -.45)], [.035, .035], 4, frame)   # the ladder
	for k in 4: m.box(Vector3(0, .3 + k * .32, -1.25 + k * .24), Vector3(.6, .04, .05), Color("d9d3c4"))
	m.layer = "cut"                                                          # the chute, down to +z
	m.quad(Vector3(.3, 1.52, .45), Vector3(-.3, 1.52, .45), Vector3(-.3, .18, 2.6), Vector3(.3, .18, 2.6), chute)
	m.quad(Vector3(.3, .18, 2.6), Vector3(-.3, .18, 2.6), Vector3(-.3, .12, 3.0), Vector3(.3, .12, 3.0), chute)
	for x in [-.32, .32]: m.quad(Vector3(x, 1.52, .45), Vector3(x, .18, 2.6), Vector3(x, .38, 2.6), Vector3(x, 1.72, .45), chute)
	m.layer = "solid"
	m.box(Vector3(0, .06, 3.0), Vector3(.5, .12, .08), frame)
	return m.commit()

static func _seesaw_mesh() -> ArrayMesh:
	_tiles()
	var m := Kit.mesher()
	m.prism(PackedVector2Array([Vector2(.25, .2), Vector2(.25, -.2), Vector2(-.25, -.2), Vector2(-.25, .2)]), 0.0, .1, Color("3a8fd0"))
	m.box(Vector3(0, .25, 0), Vector3(.14, .5, .14), Color("3a8fd0"))
	# the plank, tilted: one end down on the ground, the other up
	var a := Vector3(0, .12, -1.5); var b := Vector3(0, .82, 1.5)
	m.quad(a + Vector3(.15, 0, 0), a + Vector3(-.15, 0, 0), b + Vector3(-.15, 0, 0), b + Vector3(.15, 0, 0), Color("3aa36a"))   # facing up
	m.quad(b + Vector3(.15, -.06, 0), b + Vector3(-.15, -.06, 0), a + Vector3(-.15, -.06, 0), a + Vector3(.15, -.06, 0), Color("2f8a58"))   # underneath
	for p in [a.lerp(b, .1), a.lerp(b, .9)]:                                 # the handles
		m.box(p + Vector3(0, .2, 0), Vector3(.36, .05, .05), Color("f2b632"))
		m.box(p + Vector3(0, .1, 0), Vector3(.05, .2, .05), Color("f2b632"))
	return m.commit()

static func _mat_mesh() -> ArrayMesh:
	_tiles()
	var m := Kit.mesher()
	for x in 3:
		for z in 3: m.decal(Vector3(-2.8 + x * 2.8, 0, -2.6 + z * 2.6), 2.8, 2.6, "nature_playmat")
	return m.commit()

# ================================================================ picnic tables
static func _picnic_mesh() -> ArrayMesh:
	_tiles()
	var m := Kit.mesher()
	var leg := Color("8a6a44")
	m.box(Vector3(0, .74, 0), Vector3(1.6, .06, .76), "nature_wood")           # the top
	for z in [-.62, .62]: m.box(Vector3(0, .44, z), Vector3(1.6, .05, .28), "nature_wood")   # the two benches
	for x in [-.62, .62]:
		m.box(Vector3(x, .37, 0), Vector3(.08, .74, .1), leg)
		m.box(Vector3(x, .22, 0), Vector3(.08, .06, 1.55), leg)
		for z in [-.62, .62]: m.box(Vector3(x, .21, z), Vector3(.08, .42, .08), leg)
	m.box(Vector3(.3, .82, .1), Vector3(.3, .1, .2), Color("e9e4d8"))          # a basket of ... simit
	m.cyl(Vector3(-.35, .77, -.1), .05, .1, 5, Color("c0392b"), .05)            # a tea glass
	return m.commit()

static func _picnic_spots(rect: Rect2, rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for p: Vector2 in PICNIC:
		if rect.has_point(p): out.append(T.nature_meet(Props.at(p, rng.randf_range(-.15, .15)), "piknik", .5))
	# the West Bank of the river: a table now and then, looking at the water
	var z := ceilf(rect.position.y / 29.0) * 29.0
	while z < rect.end.y:
		var p := Vector2(-231.4, z + 6.0)
		if rect.has_point(p) and absf(p.y) > 24.0 and CityMap.surface(p.x, p.y) == CityMap.BANK and CityMap.roll(p.x, p.y, "nature_pk") < .55:
			out.append(T.nature_meet(Props.at(p, PI * .5 + rng.randf_range(-.2, .2)), "piknik", .3))
		z += 29.0
	return out
