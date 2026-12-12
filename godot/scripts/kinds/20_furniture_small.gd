# STREET FURNITURE, the small things (8.3, see godot/CITY_KIT.md): what makes a sidewalk read as a street.
#   furniture_bench      benches: green iron + wood (city), stone + plank (parks), white + blue (the sea front)
#   furniture_bin        ÇÖP bins: a grey bin on a post, a green standing bin (📖 ÇÖP = çöp kutusu)
#   furniture_container  big green wheelie containers and the blue / yellow / green recycling trio (geri dönüşüm)
#   furniture_bollard    post pairs at the corners and round the old squares: steel, stone, red-white
#   furniture_ptt        yellow PTT post boxes (📖 PTT = posta kutusu)
#   furniture_meter      parking meters along the streets cars park on
#   furniture_rack       bike racks
#   furniture_planter    concrete planters: a shrub, flowers, a little olive tree
#   furniture_saksi      terracotta pots by the shop fronts (she meets saksı)
#   furniture_ebox       grey electric cabinets with a yellow ⚡ sticker
#   furniture_atm        cash machines in shop walls (📖 ATM = bankamatik)
# All code-built on the Kit atlas (one material: batched into the cells' existing surface, no extra draw calls).
# Big things (bus stops, kiosks, phone boxes, clocks, the çeşme) live in 20_furniture.gd, which plans first.
extends RefCounted

const WOOD := Color("a8763e")
const IRON := Color("4f7a62")        # municipal green, a mid-tone (Kaan: no near-black)
const STEEL := Color("8e959f")
const CONCRETE := Color("c2bcae")

static func register() -> void:
	Props.register("furniture_bench", {
		"build": _bench_meshes, "place": _bench_spots,
		"r": .9, "free_h": .9, "dist": 90.0, "density": [1.0, .8, .6], "regions": ["downtown", "park"],
		"collider": {"box": Vector3(1.75, .44, .5)}})              # under .45 m: she steps up onto the seat, never climbs it
	Props.register("furniture_bin", {
		"build": _bin_meshes, "place": _bin_spots,
		"r": .32, "dist": 90.0, "density": [1.0, .85, .7], "regions": ["downtown", "park"],
		"collider": {"cyl": Vector2(.24, .95)}})
	Props.register("furniture_container", {
		"build": _container_meshes, "place": _container_spots,
		"r": .85, "free_r": .6, "free_off": .45, "dist": 90.0, "density": [1.0, .75, .5], "regions": ["downtown"],
		"collider": {"box": Vector3(1.5, 1.1, .85)}})              # its lid is a step up (she can climb it)
	Props.register("furniture_bollard", {
		"build": _bollard_meshes, "place": _bollard_spots,
		"r": .55, "free_r": .5, "free_h": .9, "wall": .6, "dist": 90.0, "density": [1.0, .8, .6], "regions": ["downtown", "park"]})
	Props.register("furniture_ptt", {
		"build": _ptt_mesh, "place": _ptt_spots,
		"r": .3, "dist": 90.0, "density": [1.0, 1.0, .8], "regions": ["downtown"],
		"collider": {"cyl": Vector2(.2, 1.3)}})
	Props.register("furniture_meter", {"solid": true,
		"build": _meter_mesh, "place": _meter_spots,
		"r": .2, "free_r": .15, "dist": 90.0, "density": [1.0, .75, .5], "regions": ["downtown"]})
	Props.register("furniture_rack", {"solid": true,
		"build": _rack_mesh, "place": _rack_spots,
		"r": .8, "free_r": .5, "free_h": .8, "dist": 90.0, "density": [1.0, .75, .5], "regions": ["downtown", "park"]})
	Props.register("furniture_planter", {
		"build": _planter_meshes, "place": _planter_spots,
		"r": .62, "dist": 90.0, "density": [1.0, .8, .6], "regions": ["downtown", "park"],
		"collider": {"box": Vector3(1.1, .44, 1.1)}})
	Props.register("furniture_saksi", {"solid": true,
		"build": _saksi_meshes, "place": _saksi_spots,
		"r": .45, "free_r": .25, "free_off": .3, "free_h": .8, "dist": 90.0, "density": [1.0, .8, .6], "regions": ["downtown"]})
	Props.register("furniture_ebox", {
		"build": _ebox_mesh, "place": _ebox_spots,
		"r": .5, "free_r": .25, "free_off": .4, "dist": 90.0, "density": [1.0, .75, .5], "regions": ["downtown", "park"],
		"collider": {"box": Vector3(.9, 1.25, .42)}})
	Props.register("furniture_atm", {"solid": true,
		"build": _atm_mesh, "place": _atm_spots,
		"r": .4, "free_r": .2, "free_off": .45, "free_h": 1.5, "dist": 90.0, "density": [1.0, 1.0, .8], "regions": ["downtown"]})

# ---------------------------------------------------------------- shared bits
# Every word on the furniture (both 20_ files), packed into ONE atlas tile (labels cost no extra material and little
# atlas): each word on its own coloured plate; label() shows one of them. Every word comes from Sehir.
const STOP_IDS := [11, 12, 0]        # the Sehir stops on the shelters: Çarşı, Müze, Kaleiçi (short names: atlas room)
const TW := 128                      # the words tile's width (px)
const RH := 17                       # one row of px-12 capitals
const BLUE := Color("2f5fa8")
const CREAM := Color("f2efe6")
static var _word_uv := {}            # sign text -> Rect2 (0..1 inside the tile)
static var _word_ar := {}            # sign text -> width / height of its plate

static func word_list() -> Array:
	var out := [[Sehir.sign("cop_kutusu"), Color("3f7d55"), CREAM],                  # ÇÖP
		[Sehir.sign("posta_kutusu"), Color("e8c22e"), Color("27345e")],             # PTT
		[Sehir.sign("bankamatik"), BLUE, CREAM],                                    # ATM
		[Sehir.sign("otobus_duragi"), BLUE, CREAM],                                 # DURAK
		["P", BLUE, CREAM],                                                         # the parking P (a symbol)
		[Sehir.sign("bufe"), BLUE, CREAM],                                          # BÜFE
		[Sehir.sign("gazete"), Color("4a8a5e"), CREAM],                             # GAZETE
		[Sehir.sign("milli_piyango"), Color("c8453a"), Color("f6d44a")],            # MİLLİ PİYANGO
		[Sehir.sign("telefon"), Color("f6e7b0"), Color("27345e")]]                  # TELEFON
	for k in STOP_IDS: out.append([str(Sehir.stop(k).get("sign", "")), BLUE, CREAM])
	return out

static func words() -> String:
	if not _word_uv.is_empty() and Kit.has_tile("furniture_words"): return "furniture_words"
	var list := word_list()
	var ws := []
	for e in list:
		var w: int = Kit.text_image(str(e[0]), {"px": 12, "pad": 0}).get_width() + 2
		ws.append(w); _word_ar[str(e[0])] = w / float(RH)
	var order := range(list.size())
	order.sort_custom(func(a, b): return ws[a] > ws[b])             # longest first, each into the first row it fits
	var fill := []; var regs := []; regs.resize(list.size())
	for i in order:
		var row := -1
		for r in fill.size():
			if fill[r] + ws[i] <= TW: row = r; break
		if row < 0: row = fill.size(); fill.append(0)
		regs[i] = Vector2i(fill[row], row * RH); fill[row] += ws[i]
	var th := int(ceil(fill.size() * RH / 8.0)) * 8
	_word_uv.clear()
	for i in list.size():
		var w := float(_word_ar[str(list[i][0])]) * RH
		_word_uv[str(list[i][0])] = Rect2(regs[i].x / float(TW), regs[i].y / float(th), w / TW, RH / float(th))
	return Kit.tile("furniture_words", TW, th, func(img: Image):
		for i in list.size():
			var w := int(round(float(_word_ar[str(list[i][0])]) * RH))
			Kit.p_rect(img, regs[i].x, regs[i].y, w, RH, list[i][1])
			Kit.p_text(img, regs[i].x + 1, regs[i].y, str(list[i][0]), list[i][2], 12))

# a word plate facing +z (w x h metres, centred on c); w <= 0: as wide as the word needs for that h
static func label(m: Kit.Mesher, c: Vector3, w: float, h: float, word: String) -> float:
	var t := words()
	if not _word_uv.has(word): push_warning("furniture: '%s' is not in word_list()" % word)
	var r: Rect2 = _word_uv.get(word, Rect2(0, 0, 1, 1))
	if w <= 0.0: w = h * float(_word_ar.get(word, 1.0))
	m.quad(Vector3(c.x - w * .5, c.y - h * .5, c.z), Vector3(c.x + w * .5, c.y - h * .5, c.z), Vector3(c.x + w * .5, c.y + h * .5, c.z), Vector3(c.x - w * .5, c.y + h * .5, c.z), t, r)
	return w

# no building between the slot and `need` m behind it (towards the block): room to walk round the thing
static func room(p: Vector2, back: Vector2, need: float) -> bool:
	var side := Vector2(-back.y, back.x)
	for k in [.5, need * .5, need]:
		var q: Vector2 = p + back * float(k)
		if CityMap.building_at(q.x, q.y) >= 0: return false
	var q2 := p + back * need * .5
	for s in [-1.0, 1.0]:
		var q3: Vector2 = q2 + side * float(s)
		if CityMap.building_at(q3.x, q3.y) >= 0: return false
	return true

# a wall slot that isn't in front of the door (city.glb's doors sit in the middle of the street-side wall)
static func by_door(s: Dictionary, spacing: float, corner: float, keep := 2.2) -> bool:
	if not s["front"]: return false
	var n := int(floor((float(s["w"]) - corner * 2.0) / spacing)) + 1
	return absf(int(s["i"]) - (n - 1) * .5) * spacing < keep

# the slot's street is a downtown street (not the beach row, not a park path)
static func street_out(s: Dictionary, k := 6.0) -> int:
	var q: Vector2 = s["pos"] + s["out"] * k
	return CityMap.surface(q.x, q.y)

static func _tiles() -> void:
	Kit.tile("furniture_wood", 16, 8, func(i: Image):
		i.fill(WOOD); Kit.p_stripes(i, Color("8f6233"), 4); Kit.p_rect(i, 0, 0, 16, 1, Color("c08c50")))
	Kit.tile("furniture_wood_blue", 16, 8, func(i: Image):
		i.fill(Color("4f86c6")); Kit.p_stripes(i, Color("3f6ea6"), 4); Kit.p_rect(i, 0, 0, 16, 1, Color("78a6dc")))
	Kit.tile("furniture_bw", 8, 16, func(i: Image):
		i.fill(Color("e9e6dc")); Kit.p_rect(i, 0, 4, 8, 3, Color("4c5260")); Kit.p_rect(i, 0, 10, 8, 3, Color("4c5260")))
	Kit.tile("furniture_rw", 8, 16, func(i: Image):
		i.fill(Color("ece8dd")); Kit.p_rect(i, 0, 0, 8, 4, Color("c8453a")); Kit.p_rect(i, 0, 8, 8, 4, Color("c8453a")))
	Kit.tile("furniture_flowers", 16, 16, func(i: Image):
		i.fill(Color("4f8a3c"))
		Kit.p_speckle(i, Color("6aa64e"), 14, 3)
		Kit.p_speckle(i, Color("e0569a"), 9, 7)              # begonvil pink
		Kit.p_speckle(i, Color("e3473a"), 5, 11))            # geranium red
	Kit.tile("furniture_recycle", 16, 16, func(i: Image):
		i.fill(Color("eef0ea"))
		Kit.p_ring(i, 8, 8, 6.0, 2.0, Color("3f8f4a"))       # the ♻ ring, three gaps = three arrows
		Kit.p_rect(i, 7, 1, 2, 3, Color("eef0ea")); Kit.p_rect(i, 2, 10, 3, 2, Color("eef0ea")); Kit.p_rect(i, 11, 10, 3, 2, Color("eef0ea")))
	Kit.tile("furniture_ebox", 16, 24, func(i: Image):
		i.fill(Color("c9c3af"))
		Kit.p_frame(i, Color("a8a290"))
		Kit.p_rect(i, 7, 1, 1, 22, Color("a8a290"))          # two doors
		Kit.p_rect(i, 5, 11, 1, 3, Color("7d786a")); Kit.p_rect(i, 10, 11, 1, 3, Color("7d786a"))      # handles
		for y in 6:                                           # the yellow warning triangle with a bolt
			Kit.p_rect(i, 8 - y, 3 + y, 2 * y + 1, 1, Color("efc22c"))
		Kit.p_rect(i, 8, 4, 1, 2, Color("5a4e2c")); Kit.p_rect(i, 7, 6, 1, 1, Color("5a4e2c")); Kit.p_rect(i, 8, 7, 1, 1, Color("5a4e2c")))
	Kit.tile("furniture_atm", 16, 24, func(i: Image):
		i.fill(Color("a9b1bc"))
		Kit.p_rect(i, 2, 2, 12, 8, Color("3f5f6e")); Kit.p_rect(i, 3, 3, 10, 6, Color("6fc0c8"))     # the screen
		Kit.p_rect(i, 4, 4, 6, 1, Color("e8fbff")); Kit.p_rect(i, 4, 6, 4, 1, Color("e8fbff"))
		for r in 3:
			for c in 3: Kit.p_rect(i, 4 + c * 3, 12 + r * 2, 2, 1, Color("5d6672"))                # keypad
		Kit.p_rect(i, 3, 20, 10, 1, Color("4a525e")))                                                 # card slot

# ---------------------------------------------------------------- benches
static func _bench(frame: Color, slat, back: bool) -> Mesh:
	var m := Kit.mesher()
	for x in [-.78, .78]:
		m.box(Vector3(x, .2, 0), Vector3(.07, .4, .44), frame)                     # cast side plate
		if back: m.box(Vector3(x, .63, -.2), Vector3(.07, .46, .06), frame)        # back upright
		m.box(Vector3(x, .5, .02), Vector3(.07, .04, .5), frame)                   # armrest
	for z in [-.15, 0.0, .15]: m.box(Vector3(0, .43, z), Vector3(1.8, .04, .13), slat)
	if back:
		m.box(Vector3(0, .62, -.235), Vector3(1.8, .11, .035), slat)
		m.box(Vector3(0, .78, -.25), Vector3(1.8, .11, .035), slat)
	return m.commit()

static func _bench_meshes() -> Array:
	_tiles()
	var stone := Kit.mesher()                                                      # park: two stone blocks and a plank
	for x in [-.68, .68]: stone.box(Vector3(x, .2, 0), Vector3(.26, .4, .44), CONCRETE)
	stone.box(Vector3(0, .435, 0), Vector3(1.8, .07, .46), "furniture_wood")
	return [_bench(IRON, "furniture_wood", true), stone.commit(), _bench(Color("e6e4dc"), "furniture_wood_blue", true)]

static func _bench_spots(rect: Rect2, rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in CityMap.curb_slots(rect, 6.0, 1.5, 6.0, true):
		var p: Vector2 = s["pos"]; var o: Vector2 = s["out"]
		if s["surf"] == CityMap.SIDEWALK:
			# city benches: back to the road, looking at the shops, with room to walk behind (not where a building is close)
			if rng.randf() < .11 and room(p, -o, 3.2): out.append(Props.at(p, s["yaw"] + PI, 0))
		elif s["surf"] == CityMap.PARK:
			var q := p - o * .9                                                     # a bit into the park, looking into it
			if rng.randf() < .4: out.append(Props.at(q, s["yaw"] + PI, 1))
		elif s["surf"] == CityMap.PLAZA:
			if rng.randf() < .2: out.append(Props.at(p - o * .6, s["yaw"] + PI, 1))
	# the sea front: white benches along the boardwalk rail, looking out to sea
	if rect.end.x > 90.0 and rect.position.x < 99.0:
		var z := ceilf(rect.position.y / 9.0) * 9.0
		while z < rect.end.y:
			var p := Vector2(97.2, z)
			if CityMap.surface(p.x, p.y) == CityMap.APRON and CityMap.roll(p.x, p.y, "seabench") < .55: out.append(Props.at(p, PI * .5, 2))
			z += 9.0
	return out

# ---------------------------------------------------------------- ÇÖP bins
static func _bin_meshes() -> Array:
	_tiles()
	var cop := Sehir.sign("cop_kutusu")
	var a := Kit.mesher()                                                          # a grey bin hung on a post
	a.cyl(Vector3(0, 0, -.2), .04, 1.0, 5, STEEL)
	a.cyl(Vector3(0, .38, 0), .2, .48, 7, {"side": Color("9aa1ab"), "top": Color("5d636e")})
	a.cyl(Vector3(0, .8, 0), .21, .06, 7, Color("3f7d55"))                         # the green rim
	label(a, Vector3(0, .62, .205), .26, .15, cop)
	var b := Kit.mesher()                                                          # a green standing bin with a flap
	b.box(Vector3(0, .43, 0), Vector3(.5, .86, .46), {"side": Color("4a8a5e"), "top": Color("3a6e4b")})
	b.box(Vector3(0, .9, 0), Vector3(.54, .08, .5), Color("3a6e4b"))
	b.box(Vector3(0, .7, .235), Vector3(.3, .1, .01), Color("2f4a3b"))             # the slot
	label(b, Vector3(0, .47, .232), .3, .17, cop)
	return [a.commit(), b.commit()]

static func _bin_spots(rect: Rect2, rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in CityMap.curb_slots(rect, 4.0, .55, 3.0, true):
		if s["surf"] != CityMap.SIDEWALK and s["surf"] != CityMap.PARK and s["surf"] != CityMap.PLAZA: continue
		var n := int(floor((PLOT_SIDE - 6.0) / 4.0)) + 1
		var end: bool = s["i"] == 0 or s["i"] == n - 1                            # by the corners, where people cross
		if rng.randf() < (.42 if end else .05):
			var p := Props.at(s["pos"], s["yaw"], 0 if rng.randf() < .7 else 1)
			p["read"] = ["cop_kutusu", Sehir.sign("cop_kutusu")]
			out.append(p)
	return out
const PLOT_SIDE := 31.0

# ---------------------------------------------------------------- containers + recycling
static func _container_meshes() -> Array:
	_tiles()
	var a := Kit.mesher()
	a.box(Vector3(0, .55, 0), Vector3(1.4, .9, .8), {"side": Color("4a7a58"), "top": Color("3e6a4c")})
	a.box(Vector3(0, 1.04, -.02), Vector3(1.46, .08, .86), Color("3e6a4c"))       # lid
	a.box(Vector3(0, .9, .43), Vector3(1.3, .04, .06), STEEL)                      # handle bar
	for x in [-.55, .55]:
		for z in [-.3, .3]: a.box(Vector3(x, .06, z), Vector3(.1, .12, .1), Color("555a66"))     # wheels
	label(a, Vector3(0, .62, .402), .4, .23, Sehir.sign("cop_kutusu"))
	var b := Kit.mesher()                                                          # recycling: paper, plastic, glass
	var cols := [Color("3d6fb6"), Color("e3b53a"), Color("4e9a52")]
	for k in 3:
		var x := (k - 1) * .54
		b.box(Vector3(x, .47, 0), Vector3(.5, .94, .6), cols[k])
		b.box(Vector3(x, .97, 0), Vector3(.52, .07, .62), (cols[k] as Color).darkened(.15))
		b.board(Vector3(x, .62, .302), .3, .3, "furniture_recycle")
		b.box(Vector3(x, .86, .302), Vector3(.24, .05, .01), Color("394050"))      # the slot
	return [a.commit(), b.commit()]

static func _container_spots(rect: Rect2, rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in CityMap.wall_slots(rect, 4.0, .9, 1.5):                              # round the back of buildings
		if not s["front"] and rng.randf() < .07: out.append(Props.at(s["pos"], s["yaw"], 0))
	for s in CityMap.curb_slots(rect, 5.0, .8, 4.0):                              # at the kerb of the quiet streets
		var q: Vector2 = s["pos"] + s["out"] * 6.0
		if CityMap.has_traffic(q.x, q.y) or CityMap.surface(q.x, q.y) != CityMap.ROAD: continue
		if rng.randf() < .045 and room(s["pos"], -s["out"], 2.4): out.append(Props.at(s["pos"], s["yaw"], 0 if rng.randf() < .55 else 1))
	return out

# ---------------------------------------------------------------- bollards (a pair)
static func _bollard_meshes() -> Array:
	_tiles()
	var a := Kit.mesher(); var b := Kit.mesher(); var c := Kit.mesher()
	for x in [-.55, .55]:
		a.cyl(Vector3(x, 0, 0), .065, .85, 6, {"side": "furniture_bw", "top": Color("4c5260")})
		b.cyl(Vector3(x, 0, 0), .15, .12, 6, Color("cfc6b2"))                      # old stone posts with a round head
		b.cyl(Vector3(x, .12, 0), .12, .42, 6, Color("ddd5c2"), .1)
		b.cyl(Vector3(x, .54, 0), .11, .08, 6, Color("cfc6b2"), .06)
		c.cyl(Vector3(x, 0, 0), .08, .8, 6, {"side": "furniture_rw", "top": Color("c8453a")})
	return [a.commit(), b.commit(), c.commit()]

static func _bollard_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in CityMap.corner_slots(rect, .45):
		if s["surf"] != CityMap.SIDEWALK: continue
		var p: Vector2 = s["pos"]
		if CityMap.roll(p.x, p.y, "bollard") > .55: continue
		var o: Vector2 = s["out"]
		var nx := Vector2(signf(o.x), 0); var nz := Vector2(0, signf(o.y))
		var v := 0 if p.x > -100.0 else 1                                          # stone posts in the old west of town
		if CityMap.roll(p.x, p.y, "bollard_rw") < .25: v = 2
		out.append(Props.at(p - nz * 1.9, CityMap.yaw_of(nx), v))                 # along both kerbs, back from the corner
		out.append(Props.at(p - nx * 1.9, CityMap.yaw_of(nz), v))
	for s in CityMap.curb_slots(rect, 3.2, .45, 2.0, true):                       # stone posts round the old squares
		if s["surf"] == CityMap.PLAZA and int(s["i"]) % 2 == 0: out.append(Props.at(s["pos"], s["yaw"], 1))
	return out

# ---------------------------------------------------------------- PTT post box
static func _ptt_mesh() -> Mesh:
	_tiles()
	var y := Color("e8c22e"); var yd := Color("c9a320")
	var m := Kit.mesher()
	m.box(Vector3(0, .06, 0), Vector3(.3, .12, .3), STEEL)                         # foot
	m.box(Vector3(0, .38, 0), Vector3(.09, .62, .09), STEEL)                       # post
	m.box(Vector3(0, .98, 0), Vector3(.44, .6, .32), {"side": y, "top": yd})       # the box
	m.extrude(PackedVector2Array([Vector2(-.25, 1.28), Vector2(.25, 1.28), Vector2(0, 1.4)]), -.19, .19, yd)    # pitched lid
	m.box(Vector3(0, 1.16, .162), Vector3(.24, .025, .01), Color("4b4f5a"))        # the letter slot
	label(m, Vector3(0, .97, .162), .3, .16, Sehir.sign("posta_kutusu"))
	return m.commit()

static func _ptt_spots(rect: Rect2, rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in CityMap.curb_slots(rect, 4.0, .6, 9.0):                              # the middle of a block side
		if rng.randf() < .045:
			var p := Props.at(s["pos"], s["yaw"])
			p["read"] = ["posta_kutusu", Sehir.sign("posta_kutusu")]
			out.append(p)
	return out

# ---------------------------------------------------------------- parking meter
static func _meter_mesh() -> Mesh:
	_tiles()
	var m := Kit.mesher()
	m.cyl(Vector3.ZERO, .045, 1.0, 5, STEEL)
	m.box(Vector3(0, 1.12, 0), Vector3(.2, .28, .14), {"side": Color("6f7885"), "top": Color("59616d")})
	m.box(Vector3(0, 1.17, .071), Vector3(.13, .07, .01), Color("8fd0b0"))         # the little display
	label(m, Vector3(0, 1.06, .072), .09, .1, "P")
	return m.commit()

static func _meter_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in CityMap.curb_slots(rect, 6.5, .4, 5.0):
		var q: Vector2 = s["pos"] + s["out"] * 3.0                                  # the kerb lane: cars park here
		if CityMap.surface(q.x, q.y) != CityMap.ROAD or CityMap.has_traffic(q.x, q.y): continue
		if CityMap.roll(s["pos"].x, s["pos"].y, "meter") < .4: out.append(s)
	return out

# ---------------------------------------------------------------- bike rack
static func _rack_mesh() -> Mesh:
	var g := Color("a3aab4")
	var m := Kit.mesher()
	for x in [-.6, 0.0, .6]:
		for z in [-.3, .3]: m.box(Vector3(x, .38, z), Vector3(.05, .76, .05), g)
		m.box(Vector3(x, .76, 0), Vector3(.05, .05, .65), g)
	return m.commit()

static func _rack_spots(rect: Rect2, rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in CityMap.curb_slots(rect, 6.0, 1.1, 5.0, true):
		var want := .05 if s["surf"] == CityMap.SIDEWALK else (.12 if s["surf"] == CityMap.PARK else 0.0)
		if rng.randf() < want and room(s["pos"], -s["out"], 2.5): out.append(s)
	return out

# ---------------------------------------------------------------- planters
static func _planter_meshes() -> Array:
	_tiles()
	var out := []
	for k in 3:
		var m := Kit.mesher()
		m.box(Vector3(0, .25, 0), Vector3(1.1, .5, 1.1), {"side": CONCRETE, "top": Color("d2ccbe")})
		m.box(Vector3(0, .505, 0), Vector3(.92, .02, .92), Color("7a5a3c"))         # soil
		match k:
			0:                                                                       # a round shrub in flower
				m.cyl(Vector3(0, .5, 0), .38, .42, 7, {"side": "furniture_flowers", "top": "furniture_flowers"}, .3)
				m.cone(Vector3(0, .92, 0), .3, .18, 7, "furniture_flowers")
			1:                                                                       # a flower bed
				m.box(Vector3(0, .6, 0), Vector3(.9, .2, .9), {"side": "furniture_flowers", "top": "furniture_flowers"})
			2:                                                                       # a little olive tree
				m.cyl(Vector3(0, .5, 0), .05, .75, 5, Color("7d6248"))
				m.cyl(Vector3(0, 1.15, 0), .42, .45, 7, {"side": Color("7f9a55"), "top": Color("93ad66")}, .28)
				m.cone(Vector3(0, 1.6, 0), .28, .18, 7, Color("93ad66"))
		out.append(m.commit())
	return out

static func _planter_spots(rect: Rect2, rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in CityMap.curb_slots(rect, 5.0, 1.2, 4.0, true):
		var want := 0.0
		if s["surf"] == CityMap.SIDEWALK: want = .06 if room(s["pos"], -s["out"], 3.0) else 0.0
		elif s["surf"] == CityMap.PLAZA: want = .3
		if rng.randf() < want: out.append(Props.at(s["pos"], s["yaw"], rng.randi() % 3))
	return out

# ---------------------------------------------------------------- terracotta pots (saksı) by the shop fronts
static func _pot(m: Kit.Mesher, at: Vector3, r: float, plant: int) -> void:
	m.cyl(at, r * .78, r * 1.5, 6, {"side": Color("c0683f"), "top": Color("6e4e36")}, r)
	m.cyl(at + Vector3(0, r * 1.5, 0), r * 1.06, r * .2, 6, Color("b05d38"))        # the rim
	var top := at + Vector3(0, r * 1.7, 0)
	if plant == 0: m.cyl(top, r * .9, r * 1.4, 6, {"side": "furniture_flowers", "top": "furniture_flowers"}, r * .5)
	else:
		m.cone(top, r * .7, r * 3.0, 5, Color("5d9a48"))                          # a spiky green
		m.cone(top + Vector3(r * .3, 0, 0), r * .5, r * 2.2, 5, Color("6aa64e"))

static func _saksi_meshes() -> Array:
	var a := Kit.mesher()
	_pot(a, Vector3(-.22, 0, 0), .2, 0); _pot(a, Vector3(.2, 0, .05), .15, 1)
	var b := Kit.mesher()
	_pot(b, Vector3(-.3, 0, 0), .16, 1); _pot(b, Vector3(.05, 0, .08), .22, 0); _pot(b, Vector3(.38, 0, -.02), .13, 0)
	return [a.commit(), b.commit()]

static func _saksi_spots(rect: Rect2, rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in CityMap.wall_slots(rect, 2.5, .35, .6):
		if s["front"] and not by_door(s, 2.5, .6) and rng.randf() < .07:
			var p := Props.at(s["pos"], s["yaw"], rng.randi() % 2)
			if rng.randf() < .3: p["read"] = ["saksi", "", "meet"]
			out.append(p)
	return out

# ---------------------------------------------------------------- electric cabinet
static func _ebox_mesh() -> Mesh:
	_tiles()
	var m := Kit.mesher()
	m.box(Vector3(0, .03, 0), Vector3(.98, .06, .5), Color("a8a296"))              # plinth
	m.box(Vector3(0, .64, 0), Vector3(.9, 1.16, .42), {"side": Color("c9c3af"), "front": "furniture_ebox", "top": Color("b3ad9a")})
	m.box(Vector3(0, 1.245, 0), Vector3(.98, .05, .5), Color("b3ad9a"))            # the little roof
	return m.commit()

static func _ebox_spots(rect: Rect2, rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in CityMap.wall_slots(rect, 4.0, .3, 1.5):
		if not by_door(s, 4.0, 1.5) and rng.randf() < (.015 if s["front"] else .07): out.append(s)
	for s in CityMap.curb_slots(rect, 8.0, .45, 6.0):
		if rng.randf() < .025 and room(s["pos"], -s["out"], 2.2): out.append(Props.at(s["pos"], s["yaw"] + PI))   # back to the road
	return out

# ---------------------------------------------------------------- ATM (bankamatik) in a wall
static func _atm_mesh() -> Mesh:
	_tiles()
	var m := Kit.mesher()
	m.box(Vector3(0, .88, 0), Vector3(.72, 1.76, .24), {"side": Color("8d96a3"), "front": "furniture_atm", "top": Color("7b8491")})
	m.box(Vector3(0, 1.36, .17), Vector3(.62, .06, .14), Color("6f7885"))          # hood over the screen
	m.box(Vector3(0, .98, .15), Vector3(.55, .05, .1), Color("6f7885"))           # the keypad shelf
	label(m, Vector3(0, 1.62, .122), .36, .2, Sehir.sign("bankamatik"))
	return m.commit()

static func _atm_spots(rect: Rect2, rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in CityMap.wall_slots(rect, 3.0, .12, 1.2):
		if not s["front"] or by_door(s, 3.0, 1.2): continue                         # never the middle of the front: the door
		if rng.randf() < .07:
			var p := Props.at(s["pos"], s["yaw"])
			p["read"] = ["bankamatik", Sehir.sign("bankamatik")]
			out.append(p)
	return out
