# 8.3 road signs and street plates, all from Sehir (TURKCE.md), all readable with E · OKU:
#   signs_street  a post with the two blue street plates (white frame, white letters) on every downtown corner:
#                 the north-south street (CAD.) on a plate along it, the east-west one (SK.) across; Sehir.street_at
#   signs_road    DUR where a quiet street meets a busy one, YAVAŞ, YAYA GEÇİDİ, speed limits 30 / 50, P OTOPARK
#                 on the parking streets, PARK YAPILMAZ on the traffic streets, OKUL round the park, the one-way
#                 street x = 80 (TEK YÖN arrows north, GİRİLMEZ for anyone turning in southwards)
#   signs_dir     big blue direction signs at eight crossings: PLAJ, HAVALİMANI, ÇARŞI, MERKEZ, KÖPRÜ, with the
#                 arrow pointing the real way and the real distance
extends RefCounted

const BLUE := Color("2f5fb3")
const RED := Color("d23a33")
const WHITE := Color("f2f2ee")
const INK := Color("2c3140")
const GREY := Color("8d939e")
const ONE_WAY_X := 80.0                 # this street is one-way, northbound
const PARK := Vector2(20, -60)          # the park block: the school zone (OKUL, YAVAŞ)

# road sign variants: [word id, face tile, plate word id or ""]
const ROAD := [["dur", "dur"], ["yavas", "yavas"], ["girilmez", "girilmez"], ["okul", "okul"], ["yaya_gecidi", "yaya"],
	["hiz_siniri", "h30"], ["hiz_siniri", "h50"], ["otopark", "p"], ["park_yapilmaz", "nopark"], ["tek_yon", "tek_r"], ["tek_yon", "tek_l"]]
enum { DUR, YAVAS, GIRILMEZ, OKUL, YAYA, H30, H50, P, NOPARK, TEK_R, TEK_L }

# direction signs: crossing, the approach (travel direction) and the places shown
const DIR_SPOTS := [[Vector2(-40, 40), Vector2(1, 0)], [Vector2(0, -40), Vector2(0, 1)], [Vector2(-80, 40), Vector2(-1, 0)],
	[Vector2(-120, 0), Vector2(-1, 0)], [Vector2(40, 40), Vector2(1, 0)], [Vector2(-80, 120), Vector2(0, 1)],
	[Vector2(0, 80), Vector2(0, -1)], [Vector2(-120, -80), Vector2(0, 1)]]

static var _dir_plates: Array = []      # per DIR_SPOTS entry: [[word id, text, arrow], ...] (plain data, no resources)

static func register() -> void:
	Props.register("signs_street", {
		"build": _street_meshes, "place": _street_spots,
		"r": .25, "free_r": .15, "free_h": 2.0, "wall": .55, "dist": 85.0, "density": [1.0, 1.0, 1.0], "regions": ["downtown", "park"],
		"collider": {"cyl": Vector2(.06, 2.6)}, "block": true})
	Props.register("signs_road", {
		"build": _road_meshes, "place": _road_spots,
		"r": .3, "free_r": .15, "free_h": 2.0, "dist": 85.0, "density": [1.0, 1.0, .85], "regions": ["downtown", "park"],
		"collider": {"cyl": Vector2(.05, 2.5)}, "block": true})
	Props.register("signs_dir", {
		"build": _dir_meshes, "place": _dir_spots,
		"r": .35, "free_r": .15, "free_h": 2.2, "dist": 85.0, "density": [1.0, 1.0, 1.0], "regions": ["downtown"],
		"collider": {"cyl": Vector2(.07, 3.2)}, "block": true})

# ---------------------------------------------------------------- street plates
static func _plate_tile(text: String) -> String:
	var name := "signs_st:" + text
	if SignsKit.has_tile(name): return name
	var w := SignsKit.text_w(text) + 10
	return SignsKit.tile(name, w, 20, func(i: Image):
		i.fill(BLUE); Kit.p_frame(i, WHITE, 1, Rect2i(1, 1, w - 2, 18)); Kit.p_frame(i, BLUE)
		SignsKit.text_at(i, text, w / 2, 3, WHITE), .45)

static func _street_meshes() -> Array:
	var out := []
	for lx in CityMap.ROAD_X:
		var ns: String = Sehir.street_at(lx, 10.0)["sign"]                       # the north-south street at x = lx
		for lz in CityMap.ROAD_Z:
			var ew: String = Sehir.street_at(lx + 10.0, lz)["sign"]              # the east-west street at z = lz
			out.append(_street_post(ns, ew))
	SignsKit.flush.call_deferred()
	return out

static func _street_post(ns: String, ew: String) -> Mesh:
	var a := _plate_tile(ns); var b := _plate_tile(ew)
	var wa := SignsKit.uv(a).size.x * SignsKit.SHEET * .0095; var wb := SignsKit.uv(b).size.x * SignsKit.SHEET * .0095
	var m := SignsKit.mesher()
	m.cyl(Vector3.ZERO, .045, 2.62, 6, {"side": GREY})
	m.box(Vector3(0, 2.52, 0), Vector3(.022, .19, wa), {"left": a, "right": a, "side": BLUE})     # along the NS street
	m.box(Vector3(0, 2.28, 0), Vector3(wb, .19, .022), {"front": b, "back": b, "side": BLUE})     # along the EW street
	return m.commit()

static func _street_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in CityMap.corner_slots(rect, 1.2):
		var o: Vector2 = s["out"]
		var sg := Vector2(signf(o.x), signf(o.y))                               # from the block towards the crossing
		var k: Vector2 = s["pos"] + sg * 1.2                                    # the kerb corner
		var c := k + sg * CityMap.ROAD_HW                                       # the crossing
		if absf(absf(c.y) - Bulvar.EXT) < .01: c.y = 0.0                         # 9.6: a corner of the wide mall
		var ix := CityMap.ROAD_X.find(c.x); var iz := CityMap.ROAD_Z.find(c.y)
		if ix < 0 or iz < 0 or s["surf"] != CityMap.SIDEWALK: continue
		var p := _free_corner(c, k, sg)
		if p == Vector2.INF: continue
		var a := Props.at(p, 0.0, ix * CityMap.ROAD_Z.size() + iz)
		var st: Dictionary = Sehir.street_at(c.x, c.y + 10.0) if int(s["corner"]) % 2 == 0 else Sehir.street_at(c.x + 10.0, c.y)
		a["read"] = ["cadde" if st["kind"] == "cadde" else "sokak", st["sign"]]
		out.append(a)
	return out

# a spot near the kerb corner k (sg points out to the crossing c) clear of lamp posts and of the four approach posts
static func _free_corner(c: Vector2, k: Vector2, sg: Vector2) -> Vector2:
	var posts := []
	for t in SignsKit.TRAVEL: posts.append(SignsKit.approach_pos(c, t))
	for off in [Vector2(1.2, 1.2), Vector2(3.0, .8), Vector2(.8, 3.0)]:
		var p: Vector2 = k - sg * off
		if not CityMap.is_clear(p.x, p.y, .3): continue
		var near := false
		for q in posts: if (q as Vector2).distance_to(p) < 1.4: near = true
		if not near: return p
	return Vector2.INF

# ---------------------------------------------------------------- road signs
static func _face(id: String) -> String:
	var name := "signs_f:" + id
	if SignsKit.has_tile(name): return name
	var tek := id.begins_with("tek")
	return SignsKit.tile(name, 56 if tek else 40, 24 if tek else 40, _paint_face.bind(id), .5)

static func _paint_face(i: Image, id: String) -> void:
	match id:
		"dur":
			_octagon(i, 20.0, WHITE); _octagon(i, 18.0, RED)
			SignsKit.text_at(i, Sehir.sign("dur"), 20, 12, WHITE, 14)
		"yavas":
			_triangle(i, WHITE, RED)
			SignsKit.text_at(i, "!", 20, 15, INK, 14)
		"girilmez":
			Kit.p_circle(i, 20, 20, 20.0, WHITE); Kit.p_circle(i, 20, 20, 18.5, RED); Kit.p_rect(i, 8, 17, 24, 6, WHITE)
		"okul":
			_triangle(i, WHITE, RED)
			_kid(i, 14, 21); _kid(i, 21, 19)
		"yaya":
			i.fill(BLUE); Kit.p_frame(i, WHITE, 1, Rect2i(1, 1, 38, 38))
			for j in 24:                                                           # the white triangle
				var hw := j * 15 / 24
				Kit.p_rect(i, 20 - hw, 6 + j, hw * 2 + 1, 1, WHITE)
			_kid(i, 18, 15)
			for z in 4: Kit.p_rect(i, 9 + z * 6, 29, 3, 2, INK)
		"h30", "h50":
			Kit.p_circle(i, 20, 20, 20.0, RED); Kit.p_circle(i, 20, 20, 15.5, WHITE)
			SignsKit.text_at(i, id.substr(1), 20, 11, INK, 16)
		"p":
			i.fill(BLUE); Kit.p_frame(i, WHITE, 1, Rect2i(1, 1, 38, 38))
			SignsKit.text_at(i, "P", 20, 6, WHITE, 26)
		"nopark":
			Kit.p_circle(i, 20, 20, 20.0, RED); Kit.p_circle(i, 20, 20, 15.5, BLUE)
			for d in range(-11, 12):
				for w in 3: i.set_pixel(clampi(20 + d + w - 1, 0, 39), clampi(20 + d, 0, 39), RED)
		"tek_r", "tek_l":
			i.fill(BLUE); Kit.p_frame(i, WHITE, 1, Rect2i(1, 1, 54, 22))
			Kit.p_rect(i, 10, 10, 36, 4, WHITE)
			SignsKit.arrow(i, 38 if id == "tek_r" else 2, 4, 16, "right" if id == "tek_r" else "left", WHITE)

# the sign's grey back, the same shape as its face
static func _back(id: String) -> String:
	var shape := "sq"
	if id == "dur": shape = "oct"
	elif id in ["yavas", "okul"]: shape = "tri"
	elif id in ["girilmez", "h30", "h50", "nopark"]: shape = "ring"
	elif id.begins_with("tek"): return "white"
	return SignsKit.tile("signs_b:" + shape, 40, 40, _paint_back.bind(shape))

static func _paint_back(i: Image, shape: String) -> void:
	var g := Color("b9bec8")
	match shape:
		"oct": _octagon(i, 20.0, g)
		"tri": _triangle(i, g, g)
		"ring": Kit.p_circle(i, 20, 20, 20.0, g)
		_: i.fill(g)

# a small white text plate under a sign (black letters, thin black frame)
static func _sub_tile(text: String) -> String:
	var name := "signs_sub:" + text
	if SignsKit.has_tile(name): return name
	var w := SignsKit.text_w(text) + 8
	return SignsKit.tile(name, w, 18, func(i: Image):
		i.fill(WHITE); Kit.p_frame(i, INK)
		SignsKit.text_at(i, text, w / 2, 2, INK), .45)

static func _octagon(i: Image, r: float, col: Color) -> void:
	var c := 19.5; var cut := r * .4142
	for y in 40:
		for x in 40:
			var dx := absf(x - c); var dy := absf(y - c)
			if dx <= r and dy <= r and dx + dy <= r + cut: i.set_pixel(x, y, col)

static func _triangle(i: Image, fill: Color, rim: Color) -> void:
	for j in 36:
		var hw := int(j * 19.0 / 35.0)
		Kit.p_rect(i, 20 - hw, 2 + j, hw * 2 + 1, 1, rim)
		if j > 7 and j < 32:
			var iw := int((j - 7) * 12.0 / 24.0)
			Kit.p_rect(i, 20 - iw, 2 + j, iw * 2 + 1, 1, fill)

static func _kid(i: Image, x: int, y: int) -> void:
	Kit.p_rect(i, x + 1, y, 3, 3, INK); Kit.p_rect(i, x, y + 3, 5, 5, INK)
	Kit.p_rect(i, x, y + 8, 2, 4, INK); Kit.p_rect(i, x + 3, y + 8, 2, 4, INK)

static func _road_meshes() -> Array:
	var out := []
	for v in ROAD.size():
		var id: String = ROAD[v][1]
		var face := _face(id); var back := _back(id)
		var m := SignsKit.mesher()
		m.cyl(Vector3.ZERO, .04, 2.6, 6, {"side": GREY})
		if id.begins_with("tek"):                                               # one-way: an oblong plate
			m.box(Vector3(0, 2.38, .05), Vector3(.9, .39, .025), {"front": face, "back": face, "side": BLUE})
		else:
			m.board(Vector3(0, 2.28, .06), .64, .64, face)
			m.board(Vector3(0, 2.28, .05), .64, .64, back)                     # its back (cull off: one quad does both,
			var sub := ""                                                      # the face 1 cm in front of it)
			match id:
				"yavas", "okul", "girilmez", "yaya", "nopark": sub = Sehir.sign(str(ROAD[v][0]))
				"p": sub = Sehir.sign("otopark")
			if sub != "":
				var st := _sub_tile(sub)
				var w := SignsKit.uv(st).size.x * SignsKit.SHEET * .0105
				m.box(Vector3(0, 1.82, .055), Vector3(w, .19, .02), {"front": st, "back": Color("b9bec8"), "side": WHITE})
		out.append(m.commit())
	SignsKit.flush.call_deferred()
	return out

static func _sign(p: Vector2, facing: Vector2, v: int, out: Array, yaw := INF) -> void:
	if CityMap.surface(p.x, p.y) != CityMap.SIDEWALK: return
	var a := Props.at(p, CityMap.yaw_of(facing) if yaw == INF else yaw, v)
	var id: String = ROAD[v][0]
	var text: String = Sehir.sign(id)
	if v == H30: text = "30"
	a["read"] = [id, text]
	out.append(a)

static func _road_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	# at the crossings without lights
	for c: Vector2 in CityMap.intersections(rect):
		if SignsKit.is_lit(c): continue
		for t: Vector2 in SignsKit.TRAVEL:
			if c.x == ONE_WAY_X and t == Vector2(0, 1):                         # the one-way street: no way in southwards
				var to := c + t * 14.0
				if CityMap.surface(to.x, to.y) == CityMap.ROAD: _sign(c + Vector2(-SignsKit.POLE_IN, SignsKit.POLE_BACK), -t, GIRILMEZ, out)
				continue
			var from := c - t * 14.0                                            # is there a street to come from?
			if CityMap.surface(from.x, from.y) != CityMap.ROAD: continue
			var p := SignsKit.approach_pos(c, t)
			var along_busy := CityMap.CAR_LINES.has(c.x if t.x == 0.0 else c.y)
			var across_busy := CityMap.CAR_LINES.has(c.y if t.x == 0.0 else c.x)
			if not along_busy and across_busy: _sign(p, -t, DUR, out)
			elif along_busy: _sign(p, -t, YAYA, out)
			elif t.x == 0.0 and CityMap.roll(c.x, c.y, "signs_yavas") < .6: _sign(p, -t, YAVAS, out)
	# along the kerbs: speed limits, parking, the one-way street, the school
	var B := {}
	for b in CityMap.blocks_in(rect.grow(2.0)): B[b["id"]] = b
	for s in CityMap.curb_slots(rect, 8.0, .6, 7.0):
		var pos: Vector2 = s["pos"]; var o: Vector2 = s["out"]
		var road := pos + o * 3.0
		if CityMap.surface(road.x, road.y) != CityMap.ROAD: continue
		var t := Vector2(-o.y, o.x)                                            # the traffic on this kerb's side (kerb on its right)
		var busy := CityMap.has_traffic(road.x, road.y)
		var ns := absf(o.x) > .5                                               # the street runs north-south
		var line := road.x if ns else road.y
		if ns and absf(line - ONE_WAY_X) < 5.0:
			if CityMap.roll(pos.x, pos.y, "signs_tek") < .35:
				var f := -o                                                    # she reads it from the road
				var rgt := SignsKit.right_of(f)
				_sign(pos, o, TEK_R if rgt.dot(Vector2(0, -1)) > 0.0 else TEK_L, out)
			continue
		var blk: Dictionary = B.get(s["block"], {})
		if str(blk.get("special", "")) == "park" and blk.get("c") == PARK:
			if CityMap.roll(pos.x, pos.y, "signs_okul") < .3: _sign(pos, -t, OKUL, out)
			continue
		var k := CityMap.roll(pos.x, pos.y, "signs_road")
		if k < .07: _sign(pos, -t, H50 if busy else H30, out)
		elif k < .12: _sign(pos, -t, NOPARK if busy else P, out)
	return out

# ---------------------------------------------------------------- direction signs
static func _targets() -> Array:
	return [["plaj", Vector2(112, INF)], ["havalimani", Vector2(-80, 165)], ["carsi", Vector2(-140, 60)],
		["merkez", Vector2(-60, 0)], ["kopru", Vector2(-214, 0)]]

static func _plan_dirs() -> void:
	_dir_plates.clear()
	for d in DIR_SPOTS:
		var c: Vector2 = d[0]; var t: Vector2 = d[1]; var r := SignsKit.right_of(t)
		var list := []
		for tg in _targets():
			var at: Vector2 = tg[1]
			if at.y == INF: at.y = clampf(c.y, -190, 180)
			var v := at - c
			var ahead := v.dot(t); var side := v.dot(r)
			if v.length() < 70.0: continue
			var arrow := "up"
			if absf(side) > absf(ahead) * .6: arrow = "right" if side > 0.0 else "left"
			elif ahead < 0.0: continue                                           # behind her: not on this sign
			var m := absf(v.x) + absf(v.y)                                       # by the streets, not as the crow flies
			var dist := ("%d m" % (int(roundf(m / 50.0)) * 50)) if m < 1000.0 else ("%.1f km" % (m / 1000.0)).replace(".", ",")
			list.append([tg[0], Sehir.sign(tg[0]), arrow, dist, m])
		list.sort_custom(func(a, b): return a[4] < b[4])
		_dir_plates.append(list.slice(0, 3))

static func _dir_tile(word: String, arrow: String, dist: String) -> String:
	var name := "signs_d:%s|%s|%s" % [word, arrow, dist]
	if SignsKit.has_tile(name): return name
	var w := 26 + SignsKit.text_w(word) + 12 + SignsKit.text_w(dist) + 6
	return SignsKit.tile(name, w, 22, func(i: Image):
		i.fill(BLUE); Kit.p_frame(i, WHITE, 1, Rect2i(1, 1, w - 2, 20))
		var ax := w - 20 if arrow == "right" else 5
		SignsKit.arrow(i, ax, 3, 15, arrow, WHITE)
		var x0 := 24 if arrow != "right" else 8
		Kit.p_text(i, x0, 4, word, WHITE, 12)
		var dw := SignsKit.text_w(dist)
		Kit.p_text(i, (w - 24 - dw) if arrow == "right" else (w - 6 - dw), 4, dist, WHITE, 12), .45)

static func _dir_meshes() -> Array:
	_plan_dirs()
	var out := []
	for list in _dir_plates:
		var m := SignsKit.mesher()
		m.cyl(Vector3.ZERO, .06, 3.2, 6, {"side": GREY})
		var y := 3.0
		for p in list:
			var tl := _dir_tile(p[1], p[2], p[3])
			var w := SignsKit.uv(tl).size.x * SignsKit.SHEET * .0112
			m.box(Vector3(0, y, .05), Vector3(w, .25, .03), {"front": tl, "back": Color("b9bec8"), "side": BLUE})
			y -= .29
		out.append(m.commit())
	SignsKit.flush.call_deferred()
	return out

static func _dir_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for i in DIR_SPOTS.size():
		var c: Vector2 = DIR_SPOTS[i][0]; var t: Vector2 = DIR_SPOTS[i][1]
		var p := SignsKit.approach_pos(c, t, 13.5)
		if not rect.has_point(p) or i >= _dir_plates.size() or (_dir_plates[i] as Array).is_empty(): continue
		var a := Props.at(p, CityMap.yaw_of(-t), i)
		a["read"] = [_dir_plates[i][0][0], _dir_plates[i][0][1]]
		out.append(a)
	return out
