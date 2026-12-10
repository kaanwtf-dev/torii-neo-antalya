# 8.3 traffic lights: every crossing of the five traffic streets (x and z = -120..40) gets four poles, one per
# approach, on the kerb to the drivers' right just behind the zebra: a car head (red / amber / green) facing the
# oncoming cars, a walk light (standing red man / walking green man) facing across the zebra beside it, and a
# yellow push button. All crossings run one cycle (SignsKit): the two directions never both show green. The lenses
# glow by day and brighter at night (SignsKit.tick repaints them). Walking up to one teaches trafik lambası and
# the three colours (kırmızı, sarı, yeşil). See SignsKit for the cycle and the cars that stop at red.
extends RefCounted

const MEET := ["trafik_lambasi", "kirmizi", "yesil", "sari"]      # by approach N, E, S, W

static func register() -> void:
	Props.register("signs_tlight", {
		"build": _meshes, "place": _spots,
		"r": .3, "free_r": .15, "free_h": 2.0, "dist": 85.0, "density": [1.0, 1.0, 1.0],
		"regions": ["downtown"], "block": true,
		"collider": {"cyl": Vector2(.09, 3.3)}})
	if Props.me and not Props.me.has_node("signs_tick"):         # the light cycle (freed with the scene)
		var t := Timer.new(); t.name = "signs_tick"; t.wait_time = .1; t.autostart = true
		t.timeout.connect(SignsKit.tick)
		Props.me.add_child(t)

# variant 0: the pole of a north-south approach (car head = NS lights, walk light = people crossing the NS street,
# who walk while EW has green); variant 1: the same for an east-west approach
static func _meshes() -> Array:
	var out := [_pole(true), _pole(false)]
	SignsKit.flush.call_deferred()
	return out

static func _pole(ns: bool) -> Mesh:
	SignsKit.tile("signs_pole", 8, 16, func(i: Image):
		i.fill(Color("9aa1ad")); Kit.p_rect(i, 2, 0, 1, 16, Color("b4bac4")))
	var grey := Color("8d939e"); var house := Color("525a6a"); var plate := Color("e4e6ea"); var yellow := Color("e8c34f")
	var m := SignsKit.mesher()
	m.cyl(Vector3.ZERO, .13, .14, 6, grey)                                   # foot
	m.cyl(Vector3(0, .14, 0), .07, 3.16, 6, {"side": "signs_pole", "top": grey})

	# the car head, facing +z (the oncoming cars), on a white back plate
	m.box(Vector3(0, 2.86, .075), Vector3(.5, 1.06, .03), plate)
	m.box(Vector3(0, 2.86, .2), Vector3(.32, .9, .22), house)
	var ys := [3.14, 2.86, 2.58]; var w := ["r", "y", "g"]
	for k in 3:
		var y: float = ys[k]
		m.quad(Vector3(-.1, y - .1, .312), Vector3(.1, y - .1, .312), Vector3(.1, y + .1, .312), Vector3(-.1, y + .1, .312), SignsKit.lens(ns, w[k]))
		m.quad(Vector3(-.12, y + .12, .44), Vector3(.12, y + .12, .44), Vector3(.12, y + .12, .31), Vector3(-.12, y + .12, .31), house)  # the visor
	# the walk light facing -x (across the zebra), for the people crossing this approach's street
	m.box(Vector3(-.17, 2.0, 0), Vector3(.2, .56, .28), house)
	var x := -.272
	m.quad(Vector3(x, 2.03, -.09), Vector3(x, 2.03, .09), Vector3(x, 2.27, .09), Vector3(x, 2.27, -.09), SignsKit.lens(not ns, "ps"))
	m.quad(Vector3(x, 1.75, -.09), Vector3(x, 1.75, .09), Vector3(x, 1.99, .09), Vector3(x, 1.99, -.09), SignsKit.lens(not ns, "pw"))
	m.box(Vector3(-.1, 1.05, 0), Vector3(.08, .16, .12), yellow)             # the push button
	return m.commit()

static func _spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for c: Vector2 in CityMap.intersections(rect):
		if not SignsKit.is_lit(c): continue
		for k in 4:
			var t: Vector2 = SignsKit.TRAVEL[k]
			var p := SignsKit.approach_pos(c, t)
			if CityMap.surface(p.x, p.y) != CityMap.SIDEWALK: continue
			var a := Props.at(p, CityMap.yaw_of(-t), 0 if t.x == 0.0 else 1)
			a["read"] = [MEET[k], "", "meet"]
			out.append(a)
	return out
