# 8.3 "the living city": street people (builder 60_, tiles life_*). Everyone is one of the game's two NPC bases
# (scripts/npc.gd, Kaan's NPC sheet), built by scripts/life/life_person.gd only while Torii is near.
#   - vendors at the street corners: a roast chestnut cart (kestane), a corn cart (mısır), a flower stand, a balloon
#     seller, the çaycı with his hanging tray of tea glasses
#   - old men at a low tea table with a tavla board (amca), shopkeepers standing at their walls (esnaf)
#   - in the parks and the bazaar: a saz (bağlama) busker playing a quiet Hicaz tune, kids kicking a ball, balloons
#   - on the beach promenade: corn, balloons, a fish stall; fish stalls on the river banks
# They say a Sehir line in a speech bubble (with the English) now and then when she walks past.
# Two kinds share one placement list: "life_people" (the nodes; registered first, so it claims the spot) and
# "life_stalls" (the carts / stands / tables, batched, with a collider) takes exactly the spots it kept (LifeHub.paired).
extends RefCounted

const LOOK := preload("res://scripts/life/life_look.gd")
const HUB := preload("res://scripts/life/life_hub.gd")
const PERSON := preload("res://scripts/life/life_person.gd")

const REG := ["downtown", "park", "beach", "riverside", "westbank"]
const ROLES := ["kestane", "misir", "cicek", "balik", "cafe", "saz", "cayci", "balon", "cocuk", "esnaf"]
const STALL := {"kestane": 0, "misir": 1, "cicek": 2, "balik": 3, "cafe": 4, "saz": 5}
# the people words she can "meet" (a card now and then as she walks by)
const MEET := {"kestane": "kestaneci", "misir": "satici", "cicek": "satici", "balik": "satici", "cafe": "amca",
	"saz": "muzisyen", "cayci": "satici", "balon": "balon", "cocuk": "cocuk", "esnaf": "esnaf"}

static func register() -> void:
	HUB.get_hub()
	var base := {"solid": true, "place": _people_spots, "r": 1.45, "free_r": .7, "free_h": 1.6, "dist": 90.0, "density": [1.0, 1.0, 1.0],
		"regions": REG}
	Props.register("life_people", base.merged({"spawn": _spawn}))
	Props.register("life_stalls", base.merged({"place": _stall_spots, "build": _stall_meshes, "clear": false, "free": false, "overlap": false,
		"collider": {"cyl": Vector2(.55, 1.0)}}, true))      # true: our "place", not the people's own (9.4.3: stalls stood where no seller was)

static func _roll(p: Vector2, salt: String) -> float: return CityMap.roll(p.x, p.y, salt)

# Every street-people spot of a cell: [{pos: Vector2, yaw, role}]. Rolls only (no rng), so 60_life_animals can ask
# where the tea tables and fish stalls are (a cat sits by them).
static func spots(rect: Rect2) -> Array:
	var out := []
	var c := rect.get_center()
	var area := CityMap.region_of(c.x, c.y)
	if area == "downtown" or area == "westbank":
		for s in CityMap.corner_slots(rect, 2.6):
			if s.get("lamp", false): continue
			var r := _roll(s["pos"], "life_vc")
			var role := ""
			if r < .07: role = "kestane" if _roll(s["pos"], "life_vk") < .5 else "misir"
			elif r < .11: role = "cayci"
			elif r < .14: role = "cicek"
			elif r < .155: role = "balon"
			if role != "": _add(out, s["pos"], s["yaw"], role)
		for s in CityMap.wall_slots(rect, 7.0, 1.8, 2.0):
			if s["front"] and _roll(s["pos"], "life_vw") < .05: _add(out, s["pos"], s["yaw"], "cafe")
		for s in CityMap.wall_slots(rect, 7.0, 1.0, 2.0):
			if s["front"] and _roll(s["pos"], "life_ve") < .05: _add(out, s["pos"], s["yaw"], "esnaf")
	var special := "bazaar" if absf(c.x + 140.0) < 16.0 and absf(c.y - 60.0) < 16.0 else ""     # CityMap.SPECIAL's bazaar
	if area == "park" or special == "bazaar":
		# the two parks and the bazaar: a fixed little cast each (the busker in two of them)
		var picks: Array = ["saz", "cocuk", "balon"]
		if special == "bazaar": picks = ["saz", "cicek", "cafe"]
		elif c.x < 0.0: picks = ["cocuk", "cafe", "cayci"]          # the Capitol's park
		var n := 0
		for k in 14:
			if n >= picks.size(): break
			var p := rect.position + Vector2(_roll(rect.position, "life_px%d" % k), _roll(rect.position, "life_pz%d" % k)) * rect.size
			var sf := CityMap.surface(p.x, p.y)
			if sf != CityMap.PARK and sf != CityMap.PLAZA: continue
			var role: String = picks[n]
			var yaw := _roll(p, "life_py") * TAU
			if role == "cocuk" and not _room_for_kids(p, yaw): continue
			if _add(out, p, yaw, role): n += 1
	elif area == "beach":
		var n := 0
		for k in 6:
			if n >= 2: break
			var p := rect.position + Vector2(_roll(rect.position, "life_bx%d" % k), _roll(rect.position, "life_bz%d" % k)) * rect.size
			var sf := CityMap.surface(p.x, p.y)
			if sf != CityMap.APRON and sf != CityMap.SAND: continue
			if _roll(p, "life_bq") > .5: continue
			var picks := ["misir", "balon", "balik", "cayci"]
			# face the sea (east) on the sand, the promenade's middle on the asphalt
			if _add(out, p, PI * .5 + (_roll(p, "life_by") - .5), picks[int(_roll(p, "life_br") * picks.size())]): n += 1
	elif area == "riverside":
		for k in 3:
			var p := rect.position + Vector2(_roll(rect.position, "life_rx%d" % k), _roll(rect.position, "life_rz%d" % k)) * rect.size
			if CityMap.surface(p.x, p.y) == CityMap.BANK and _roll(p, "life_rq") < .25:
				_add(out, p, _roll(p, "life_ry") * TAU, "balik"); break
	return out

static func _add(out: Array, p: Vector2, yaw: float, role: String) -> bool:
	if CityMap.building_at(p.x, p.y) >= 0: return false         # 9.4.3: a corner a building reaches over
	if CityMap.in_the_way(p.x, p.y, 1.2): return false          # never in a car lane or on the walkers' squares
	if not CityMap.is_clear(p.x, p.y, 1.4): return false
	if PERSON.BACK.has(role):                                    # the seller behind the stall needs room too (no wall, kiosk, bench)
		var v := p - Vector2(sin(yaw), cos(yaw)) * float(PERSON.BACK[role])
		if not CityMap.is_free(v.x, v.y, .3, 1.7): return false
	out.append({"pos": p, "yaw": yaw, "role": role})
	return true

# the kids need 5 m of open grass
static func _room_for_kids(p: Vector2, yaw: float) -> bool:
	var ax := Vector2(cos(yaw), -sin(yaw)) * 2.4
	for q in [p + ax, p - ax]:
		if CityMap.surface(q.x, q.y) != CityMap.PARK or not CityMap.is_clear(q.x, q.y, 1.0) or not CityMap.is_free(q.x, q.y, .6, 1.2):
			return false
	return true

static func _people_spots(rect: Rect2, _rng, _cell) -> Array:
	var out := []
	for s in spots(rect):
		var a := Props.at(s["pos"], s["yaw"], ROLES.find(s["role"]))
		a["role"] = s["role"]
		if _roll(s["pos"], "life_pm") < .5: a["read"] = [MEET[s["role"]], "", "meet"]
		out.append(a)
	return out

static func _stall_spots(_rect: Rect2, _rng, cell) -> Array:
	var out := []
	for a in HUB.paired("life_people", cell):
		if STALL.has(a.get("role", "")): a["v"] = STALL[a["role"]]; out.append(a)
	return out

static func _stall_meshes() -> Array:
	LOOK.tiles()
	return [LOOK.cart_mesh("kestane", Sehir.sign("kestaneci")), LOOK.cart_mesh("misir", Sehir.sign("misir")),
		LOOK.flower_mesh(Sehir.sign("cicekci")), LOOK.fish_mesh(Sehir.sign("balikci")), LOOK.cafe_mesh(), LOOK.busker_mesh()]

static func _spawn(p: Dictionary):
	var n = PERSON.new()
	var at: Vector3 = p["at"]
	n.setup(str(p.get("role", "esnaf")), CityMap.seed_of(int(at.x * 10.0), int(at.z * 10.0), "life_person"))
	return n
