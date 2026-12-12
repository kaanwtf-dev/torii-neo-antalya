# 8.3 road markings (flat paint, no colliders, nothing to trip over):
#   signs_cross   at every crossing with lights: four zebras, a stop line in each approach lane and a lane arrow
#                 before it; at the quiet crossings a stop line on the DUR approaches and zebras over the busy street
#   signs_bay     parking bays (white end marks) on the parking streets' kerb lanes (CityMap.parking_slots)
#   signs_kerb    red-white painted kerbs round the corners, yellow no-parking kerbs along the traffic streets
#   signs_words   painted words from Sehir: OKUL and YAVAŞ round the park (the school zone), OTOBÜS in the bus lane
#                 of the main street (z = 0, with its yellow lane line); readable with E · OKU
# Lines and kerbs use Kit's atlas ("white" only: no tiles of our own); the words use the sign sheet (SignsKit).
extends RefCounted

const PAINT := Color("e6e6de")
const YELLOW := Color("e2bd3c")
const KRED := Color("cc3b35")
const BUS_Z := 0.0                       # the main street with the bus lane (both kerb lanes)
const PARK := Vector2(20, -60)           # the school zone round the park block
const WORDS := [["okul", "okul"], ["yavas", "yavas"], ["otobus", "otobus"]]

static func register() -> void:
	Props.register("signs_cross", {
		"build": _cross_meshes, "place": _cross_spots,
		"decal": true, "dist": 80.0, "density": [1.0, 1.0, 1.0], "regions": ["downtown"]})
	Props.register("signs_bay", {
		"build": _bay_mesh, "place": _bay_spots,
		"decal": true, "dist": 60.0, "density": [1.0, .9, .7], "regions": ["downtown"]})
	Props.register("signs_kerb", {
		"build": _kerb_meshes, "place": _kerb_spots,
		"decal": true, "dist": 70.0, "density": [1.0, 1.0, .8], "regions": ["downtown", "park"]})
	Props.register("signs_words", {
		"build": _word_meshes, "place": _word_spots,
		"decal": true, "dist": 85.0, "density": [1.0, 1.0, 1.0], "regions": ["downtown", "park"]})

# ---------------------------------------------------------------- crossings
enum { ZEBRA, STOP, A_UP, A_RIGHT, A_LEFT, STOP_FULL }

static func _cross_meshes() -> Array:
	var out := []
	var z := Kit.mesher()                                     # a zebra: 3 m deep (along the traffic), 9 m across
	for k in 9: z.decal(Vector3(-4.0 + k, 0, 0), .5, 3.0, PAINT)
	out.append(z.commit())
	out.append(Kit.mesher().decal(Vector3.ZERO, 4.1, .4, PAINT).commit())          # stop line, one lane (+z = back)
	for d in ["up", "right", "left"]: out.append(_arrow(d))
	out.append(Kit.mesher().decal(Vector3.ZERO, 8.6, .4, PAINT).commit())          # stop line over both lanes
	return out

# a lane arrow pointing -z (the way the cars go), 4.5 m long
static func _arrow(d: String) -> Mesh:
	var m := Kit.mesher(); m.shade = false
	var y := 0.0
	m.decal(Vector3(0, y, .6), .22, 2.8, PAINT)                                   # the shaft
	if d == "up":
		m.tri(Vector3(-.5, y, -.8), Vector3(.5, y, -.8), Vector3(0, y, -2.2), PAINT)
	else:
		var s := 1.0 if d == "right" else -1.0
		m.decal(Vector3(s * .45, y, -.7), .9, .22, PAINT)                        # the bend
		var a := Vector3(s * .85, y, -.2); var b := Vector3(s * .85, y, -1.2); var c := Vector3(s * 1.6, y, -.7)
		if s > 0.0: m.tri(b, a, c, PAINT)                                        # keep it facing up
		else: m.tri(a, b, c, PAINT)
	return m.commit()

static func _cross_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for c: Vector2 in CityMap.intersections(rect):
		var lit := SignsKit.is_lit(c)
		for t: Vector2 in SignsKit.TRAVEL:
			var from := c - t * 14.0
			if CityMap.surface(from.x, from.y) != CityMap.ROAD: continue
			var r := SignsKit.right_of(t); var yaw := CityMap.yaw_of(-t)          # local -z = the way the cars go
			if Bulvar.wide(c, t) > 0.0: continue                                # 9.6: the mall paints its own
			var bk := Bulvar.back(c, t)
			var along_busy := CityMap.CAR_LINES.has(c.x if t.x == 0.0 else c.y)
			var across_busy := CityMap.CAR_LINES.has(c.y if t.x == 0.0 else c.x)
			if lit or (along_busy and not across_busy):
				out.append(Props.at(c - t * (6.5 + bk), CityMap.yaw_of(t), ZEBRA))       # stripes along the traffic
			if lit:
				out.append(Props.at(c - t * (8.9 + bk) + r * 2.25, yaw, STOP))
				var k := CityMap.roll(c.x + t.x, c.y + t.y, "signs_arrow")
				out.append(Props.at(c - t * (15.0 + bk) + r * 2.25, yaw, A_UP if k < .5 else (A_RIGHT if k < .8 else A_LEFT)))
			elif not along_busy and across_busy and not (c.x == 80.0 and t.y > 0.0):
				out.append(Props.at(c - t * (5.4 + bk) + r * 2.25, yaw, STOP))          # the DUR line
	return out

# ---------------------------------------------------------------- parking bays
static func _bay_mesh() -> Mesh:
	var m := Kit.mesher()                                     # the bay's two end marks across the lane and its outer edge
	m.decal(Vector3(0, 0, -3.25), 2.1, .12, PAINT); m.decal(Vector3(0, 0, 3.25), 2.1, .12, PAINT)
	m.decal(Vector3(-1.05, 0, 0), .12, 6.5, PAINT)
	return m.commit()

static func _bay_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in CityMap.parking_slots(rect):
		var p: Vector2 = s["pos"]
		if CityMap.roll(p.x, p.y, "signs_bay") > .85: continue          # an odd one worn off
		# local +x towards the kerb: the outer line (-x) on the lane side
		var yaw := CityMap.yaw_of(Vector2(-s["out"].y, s["out"].x))
		out.append(Props.at(p, yaw))
	return out

# ---------------------------------------------------------------- painted kerbs
# a 4 m kerb piece: +z = towards the street; the paint covers the kerb's top edge and its face (down into the road)
const KERB_L := 4.0

static func _kerb_piece(skin) -> Mesh:
	var m := Kit.mesher(); m.shade = false
	var h := KERB_L * .5
	m.quad(Vector3(-h, 0, .13), Vector3(h, 0, .13), Vector3(h, 0, -.15), Vector3(-h, 0, -.15), skin)
	m.shade = true
	m.quad(Vector3(-h, -.32, .135), Vector3(h, -.32, .135), Vector3(h, 0, .135), Vector3(-h, 0, .135), skin)
	return m.commit()

static func _kerb_meshes() -> Array:
	Kit.tile("signs_kerb_rw", 16, 8, func(i: Image):                      # 4 red and 4 white blocks along 4 m
		i.fill(PAINT)
		for k in 4: Kit.p_rect(i, k * 4, 0, 2, 8, KRED))
	return [_kerb_piece("signs_kerb_rw"), _kerb_piece(YELLOW)]

static func _kerb_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	var B := {}
	for b in CityMap.blocks_in(rect.grow(2.0)): B[b["id"]] = b
	for s in CityMap.curb_slots(rect, KERB_L, .13, 2.0):
		var pos: Vector2 = s["pos"]; var o: Vector2 = s["out"]; var al: Vector2 = s["along"]
		var road := pos + o * 2.0
		if CityMap.surface(road.x, road.y) != CityMap.ROAD: continue
		if not B.has(s["block"]): continue
		var r: Rect2 = B[s["block"]]["rect"]
		var c := r.get_center()
		var t: float = (pos - c).dot(al)                                   # along this edge from its middle
		var half: float = absf((r.size * .5).dot(al))
		if half - absf(t) < KERB_L:                                        # the last piece: red-white, right to the corner
			var kp := pos + al * signf(t) * (half - absf(t) - KERB_L * .5 - .05)
			var in_road := false                                           # 9.6: the mall cuts the corner off two blocks by the bridge
			for q: float in [-1.8, 0.0, 1.8]: if CityMap.surface(kp.x + al.x * q - o.x * .4, kp.y + al.y * q - o.y * .4) == CityMap.ROAD: in_road = true
			if not in_road: out.append(Props.at(kp, s["yaw"], 0))
		elif CityMap.has_traffic(road.x, road.y) and half - absf(t) > 6.0:
			var e := CityMap.roll(roundf(c.x) + o.x * 3.0, roundf(c.y) + o.y * 7.0, "signs_yk")
			if e < .4: out.append(Props.at(pos, s["yaw"], 1))               # a yellow stretch: no parking
	return out

# ---------------------------------------------------------------- painted words
static func _word_tile(id: String) -> String:
	var text := Sehir.sign(id)
	var name := "signs_w:" + text
	if SignsKit.has_tile(name): return name
	var w := SignsKit.text_w(text, 14) + 2
	return SignsKit.tile(name, w, 18, func(i: Image): Kit.p_text(i, 1, 1, text, PAINT, 14))

static func _word_meshes() -> Array:
	var out := []
	for wd in WORDS:
		var tl := _word_tile(str(wd[0]))
		var m := SignsKit.mesher(); m.shade = false
		m.decal(Vector3.ZERO, 2.3, 3.6, tl)                                         # read by the cars coming from +z
		out.append(m.commit())
	var line := SignsKit.mesher(); line.shade = false                               # the bus lane's yellow line
	line.decal(Vector3.ZERO, .18, 8.0, YELLOW)
	out.append(line.commit())
	SignsKit.flush.call_deferred()
	return out

static func _word(p: Vector2, t: Vector2, v: int, out: Array) -> void:
	if CityMap.surface(p.x, p.y) != CityMap.ROAD: return
	var a := Props.at(p, CityMap.yaw_of(-t), v)
	var id: String = WORDS[v][0]
	a["read"] = [id, Sehir.sign(id)]
	out.append(a)

static func _word_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	# the school zone: on the four streets round the park, both ways, YAVAŞ then OKUL as the cars come up
	for k in 4:
		var mid: Vector2 = PARK + [Vector2(0, -20), Vector2(20, 0), Vector2(0, 20), Vector2(-20, 0)][k]
		if not rect.has_point(mid): continue
		var dir := Vector2(1, 0) if k % 2 == 0 else Vector2(0, 1)
		for s in [1.0, -1.0]:
			var t: Vector2 = dir * s; var r := SignsKit.right_of(t)
			_word(mid - t * 2.0 + r * 2.25, t, 0, out)
			_word(mid - t * 8.0 + r * 2.25, t, 1, out)
	# the bus lane on the main street: OTOBÜS in each kerb lane mid-block, a yellow line beside it
	if rect.position.y <= BUS_Z and rect.end.y > BUS_Z:
		var x := ceilf(rect.position.x / 40.0) * 40.0 + 20.0 - 40.0
		while x < rect.end.x:
			if x >= rect.position.x and x > -40.0 and x < 70.0:                  # (9.6: west of it is the mall)
				for s in [1.0, -1.0]:
					var t := Vector2(s, 0); var r := SignsKit.right_of(t)
					_word(Vector2(x, BUS_Z) + r * 3.3 - t * 6.0, t, 2, out)
					for j in [-8.0, 0.0, 8.0]:
						var q := Vector2(x + j, BUS_Z) + r * 2.15
						if CityMap.surface(q.x, q.y) == CityMap.ROAD: out.append(Props.at(q, CityMap.yaw_of(t), 3))
			x += 40.0
	return out
