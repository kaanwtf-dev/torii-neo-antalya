# 8.3 "the living city": the city's animals (builder 60_, tiles life_*).
#   - street cats everywhere: loafing by the shop walls, curled up asleep, sitting by the cat corners (bowls, a kedi
#     evi, a cardboard box), in the parks, by the tea tables and the fish stalls. E · SEV pets one: it purrs, says
#     "Miyav!", and she learns "kedi" (then tekir / sarman / sokak kedisi)
#   - sleepy street dogs with the council's yellow ear tag, lying by the walls and in the parks (E · SEV: "köpek")
#   - pigeons on the corners, parks and the bazaar: they scatter and flap up when she runs, rolls or rides through
#   - gulls on the beach and the river banks, a few crows in the parks after dark
# The cats and dogs are batched meshes (free to draw); the thing she presses E on is an empty marker at the same spot
# (a "spawn" kind registered first; the batched animal takes exactly the spots it kept: LifeHub.paired).
# Placement uses only CityMap.roll (no rng), so 60_life_people can ask where the cat corners are.
extends RefCounted

const LOOK := preload("res://scripts/life/life_look.gd")
const HUB := preload("res://scripts/life/life_hub.gd")
const FLOCK := preload("res://scripts/life/life_flock.gd")
const PEOPLE := preload("res://scripts/kinds/60_life_people.gd")

const CAT_REG := ["downtown", "park", "beach", "westbank", "riverside"]
const DOG_REG := ["downtown", "park", "beach", "westbank", "suburbs"]
const ALL := [1.0, 1.0, 1.0]           # the marker and the animal must keep the same spots at every VIEW

static func register() -> void:
	HUB.get_hub()
	# cats: E marker first (claims the spot), the batched cat second (lands on the marker's spot)
	var pet := {"r": .35, "free_r": .3, "free_h": .45, "dist": 50.0, "density": ALL, "regions": CAT_REG}
	Props.register("life_cat_pet", pet.merged({"place": _cat_spots, "spawn": _marker.bind("cat"), "use": _pet,
		"use_r": 1.7, "prompt": "E · " + Sehir.sign("sev"), "prompt_y": .9}))
	Props.register("life_cat", pet.merged({"place": func(_r, _g, cell): return HUB.paired("life_cat_pet", cell),
		"build": Callable(LOOK, "cat_meshes"), "clear": false, "free": false, "overlap": false, "ground": "ray"}))
	var dpet := {"r": .55, "free_r": .45, "free_h": .45, "dist": 50.0, "density": ALL, "regions": DOG_REG}
	Props.register("life_dog_pet", dpet.merged({"place": _dog_spots, "spawn": _marker.bind("dog"), "use": _pet,
		"use_r": 1.9, "prompt": "E · " + Sehir.sign("sev"), "prompt_y": .9}))
	Props.register("life_dog", dpet.merged({"place": func(_r, _g, cell): return HUB.paired("life_dog_pet", cell),
		"build": Callable(LOOK, "dog_meshes"), "clear": false, "free": false, "overlap": false}))
	# the cat corners: two bowls, a wooden kedi evi, a cardboard box with an old towel
	Props.register("life_catspot", {"place": _catspot_spots, "build": Callable(LOOK, "catspot_meshes"), "r": .35, "free_r": .3,
		"free_h": .5, "dist": 50.0, "density": [1.0, 1.0, .7], "regions": ["downtown", "beach", "westbank"]})
	# birds: a flock is one node (one draw call while they peck)
	Props.register("life_pigeons", {"place": _pigeon_spots, "spawn": _flock.bind("pigeon"), "r": 1.2, "free_r": .9,
		"free_h": .35, "dist": 50.0, "density": [1.0, .8, .6], "night": "off", "regions": ["downtown", "park", "beach"]})
	Props.register("life_gulls", {"place": _gull_spots, "spawn": _flock.bind("gull"), "r": 1.6, "free_r": 1.0,
		"free_h": .4, "dist": 90.0, "density": [1.0, .8, .6], "night": "off", "regions": ["beach", "riverside", "sea"]})
	Props.register("life_crows", {"place": _crow_spots, "spawn": _flock.bind("crow"), "r": 1.0, "free_r": .8,
		"free_h": .4, "dist": 50.0, "density": [1.0, .8, .6], "night": "only", "regions": ["downtown", "park"]})

static func _roll(p: Vector2, salt: String) -> float: return CityMap.roll(p.x, p.y, salt)

# ---------------------------------------------------------------- where the cats are
static func _catspot_list(rect: Rect2) -> Array:
	var out := []
	for s in CityMap.wall_slots(rect, 6.0, .32, 1.5):
		if s["front"] and _roll(s["pos"], "life_cs") < .07 and CityMap.region_of(s["pos"].x, s["pos"].y) != "park":
			out.append(s)
	return out

static func _catspot_spots(rect: Rect2, _rng, _cell) -> Array:
	var out := []
	for s in _catspot_list(rect):
		var a := Props.at(s["pos"], s["yaw"] + (_roll(s["pos"], "life_cy") - .5) * .4, int(_roll(s["pos"], "life_cv") * 3.0))
		out.append(a)
	return out

static func _cat(pos: Vector2, yaw: float, salt: String, pose := -1) -> Dictionary:
	var coat := int(_roll(pos, salt + "c") * LOOK.CATS.size())
	var p := pose if pose >= 0 else int(_roll(pos, salt + "p") * LOOK.CAT_POSES.size())
	var a := Props.at(pos, yaw, coat * LOOK.CAT_POSES.size() + p)
	a["coat"] = coat
	return a

static func _cat_spots(rect: Rect2, _rng, _cell) -> Array:
	var out := []
	# by the shop walls, in the sun
	for s in CityMap.wall_slots(rect, 4.5, .5, 1.2):
		if _roll(s["pos"], "life_cat") > (.16 if s["front"] else .12): continue
		var yaw: float = s["yaw"] + (_roll(s["pos"], "life_cy") - .5) * 2.2
		out.append(_cat(s["pos"], yaw, "life_k"))
	# one beside each cat corner (it's their place)
	for s in _catspot_list(rect):
		var along := Vector2(-s["out"].y, s["out"].x)
		var p: Vector2 = s["pos"] + along * .75 + s["out"] * .15
		out.append(_cat(p, s["yaw"] + .6, "life_kc"))
	# by the old men's tea tables and the fish stalls
	for v in PEOPLE.spots(rect):
		if v["role"] != "cafe" and v["role"] != "balik": continue
		if _roll(v["pos"], "life_kt") > .7: continue
		var f := Vector2(sin(v["yaw"]), cos(v["yaw"]))
		var side := Vector2(f.y, -f.x)
		var p: Vector2 = v["pos"] + side * (1.35 if v["role"] == "cafe" else 1.15) + f * .5
		out.append(_cat(p, v["yaw"] - .8, "life_kf", 1))
	# in the parks and on the beach promenade
	var area := CityMap.region_of(rect.get_center().x, rect.get_center().y)
	if area == "park" or area == "beach":
		for k in 6:
			var p := rect.position + Vector2(_roll(rect.position, "life_kx%d" % k), _roll(rect.position, "life_kz%d" % k)) * rect.size
			var sf := CityMap.surface(p.x, p.y)
			if sf == CityMap.PARK or sf == CityMap.APRON or sf == CityMap.SIDEWALK:
				if _roll(p, "life_kp") < .4: out.append(_cat(p, _roll(p, "life_ky") * TAU, "life_kp"))
	# a few of them she "meets" (sokak kedisi, tekir, sarman: a word now and then as she walks by)
	for a in out:
		if _roll(a["pos"], "life_km") < .3:
			var c: int = a["coat"]
			a["read"] = ["tekir" if c == 0 else ("sarman" if c == 1 else "sokak_kedisi"), "", "meet"]
	return out

# ---------------------------------------------------------------- dogs
static func _dog_spots(rect: Rect2, _rng, _cell) -> Array:
	var out := []
	for s in CityMap.wall_slots(rect, 6.0, .7, 2.0):
		if not s["front"] or _roll(s["pos"], "life_dog") > .03: continue
		var along := Vector2(-s["out"].y, s["out"].x)          # lying along the wall, out of the way
		var yaw := CityMap.yaw_of(along if _roll(s["pos"], "life_dd") < .5 else -along)
		out.append(Props.at(s["pos"], yaw, int(_roll(s["pos"], "life_dv") * LOOK.DOGS.size())))
	var area := CityMap.region_of(rect.get_center().x, rect.get_center().y)
	if area == "park" or area == "beach" or area == "suburbs":
		for k in 3:
			var p := rect.position + Vector2(_roll(rect.position, "life_gx%d" % k), _roll(rect.position, "life_gz%d" % k)) * rect.size
			var sf := CityMap.surface(p.x, p.y)
			if (sf == CityMap.PARK or sf == CityMap.SAND or sf == CityMap.GRASS) and _roll(p, "life_gp") < .3:
				out.append(Props.at(p, _roll(p, "life_gy") * TAU, int(_roll(p, "life_gv") * LOOK.DOGS.size())))
	for a in out:
		if _roll(a["pos"], "life_dm") < .4: a["read"] = ["sokak_kopegi", "", "meet"]
	return out

# ---------------------------------------------------------------- birds
static func _scatter(rect: Rect2, n: int, salt: String, surfs: Array) -> Array:
	var out := []
	for k in n:
		var p := rect.position + Vector2(_roll(rect.position, salt + "x%d" % k), _roll(rect.position, salt + "z%d" % k)) * rect.size
		if surfs.has(CityMap.surface(p.x, p.y)): out.append(p)
	return out

static func _pigeon_spots(rect: Rect2, _rng, _cell) -> Array:
	var out := []
	for s in CityMap.corner_slots(rect, 3.2):
		if _roll(s["pos"], "life_pg") < .11: out.append(Props.at(s["pos"], 0.0, 0))
	for p in _scatter(rect, 3, "life_pp", [CityMap.PARK, CityMap.PLAZA]):
		if _roll(p, "life_pq") < .45: out.append(Props.at(p, 0.0, 0))
	for p in _scatter(rect, 2, "life_pb", [CityMap.APRON]):
		if CityMap.region_of(p.x, p.y) == "beach" and _roll(p, "life_pr") < .4: out.append(Props.at(p, 0.0, 0))
	for a in out:
		if _roll(a["pos"], "life_pm") < .5: a["read"] = ["guvercin", "", "meet"]
	return out

static func _gull_spots(rect: Rect2, _rng, _cell) -> Array:
	var out := []
	for p in _scatter(rect, 4, "life_gl", [CityMap.SAND, CityMap.BANK]):
		if _roll(p, "life_gk") < .45:
			var a := Props.at(p, 0.0, 0); a["read"] = ["marti", "", "meet"]; out.append(a)
	return out

static func _crow_spots(rect: Rect2, _rng, _cell) -> Array:
	var out := []
	for p in _scatter(rect, 3, "life_cr", [CityMap.PARK]):
		if _roll(p, "life_ck") < .5: out.append(Props.at(p, 0.0, 0))
	for s in CityMap.corner_slots(rect, 3.2):
		if _roll(s["pos"], "life_cc") < .04: out.append(Props.at(s["pos"], 0.0, 0))
	for a in out: a["read"] = ["karga", "", "meet"]
	return out

# ---------------------------------------------------------------- nodes
static func _marker(p: Dictionary, what: String) -> Node3D:
	var n := Node3D.new(); n.name = "life_" + what
	n.set_meta("life", what); n.set_meta("coat", int(p.get("v", 0)))
	return n

static func _flock(p: Dictionary, sp: String):
	var n = FLOCK.new()
	var at: Vector3 = p["at"]
	var r := CityMap.roll(at.x, at.z, "life_fn")
	match sp:
		"pigeon": n.setup(sp, 4 + int(r * 5.0), 1.5, CityMap.seed_of(int(at.x * 10), int(at.z * 10), sp))
		"gull": n.setup(sp, 2 + int(r * 3.0), 1.9, CityMap.seed_of(int(at.x * 10), int(at.z * 10), sp))
		_: n.setup(sp, 2 + int(r * 2.0), 1.2, CityMap.seed_of(int(at.x * 10), int(at.z * 10), sp))
	return n

# E · SEV: a purr (or a sleepy wuff), a little heart, a line, and the word
static func _pet(n: Node3D, _torii: Node3D) -> void:
	if float(n.get_meta("pet_t", -99.0)) > Time.get_ticks_msec() / 1000.0 - 2.5: return
	n.set_meta("pet_t", Time.get_ticks_msec() / 1000.0)
	var cat: bool = n.get_meta("life", "cat") == "cat"
	var at := n.global_position
	HUB.sound("purr" if cat else "wuff", at + Vector3(0, .3, 0), -6.0 if cat else -9.0)
	if Fx.me: Fx.me.label(at + Vector3(0, .7, 0), "♥", Color("ff9ecf"), 1.4)
	HUB.talk(at + Vector3(0, .9, 0), "kedi" if cat else "kopek", Color("ffe9fb"), 0.0)
	if Lessons.me:
		var word := "kedi" if cat else "köpek"
		if not (SaveBridge.data.get("words", []) as Array).has(word): Lessons.me.teach(word)
		elif cat:
			var coat := int(n.get_meta("coat", 0)) / LOOK.CAT_POSES.size()
			Sehir.teach("tekir" if coat == 0 else ("sarman" if coat == 1 else "sokak_kedisi"), at)
		else: Sehir.teach("sokak_kopegi", at)
