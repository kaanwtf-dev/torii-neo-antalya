# STREET FURNITURE, the big things (8.3, see godot/CITY_KIT.md). Planned before 20_furniture_small (file order), so
# they get first pick of the sidewalk.
#   furniture_shelter  bus stop shelters on the traffic streets: the stop's name on the roof (Sehir.stop), a DURAK
#                      post with the route numbers; the roof light and the ad poster glow at night
#   furniture_kiosk    BÜFE / GAZETE / MİLLİ PİYANGO kiosks at the corners and in the parks; the window glows at night
#   furniture_phone    old yellow phone boxes (TELEFON; she meets "telefon kulübesi")
#   furniture_clock    street clocks on an iron post at the squares and the parks (she meets "saat")
#   furniture_cesme    an Ottoman marble çeşme (public fountain) in the old squares and the old west of town
# All code-built on the Kit atlas (batched; the glowing bits use the Kit "night" layer: one more surface per cell).
extends RefCounted

const SMALL := preload("res://scripts/kinds/20_furniture_small.gd")
const STOPS := [2, 11, 10, 1, 0, 12]          # Sehir stops used downtown (Cumhuriyet Meydanı, Çarşı, Belediye, ...)
const IRON := Color("4f7a62")
const MARBLE := Color("e6e0d0")

static func register() -> void:
	Props.register("furniture_shelter", {
		"build": _shelter_meshes, "place": _shelter_spots,
		"r": 1.5, "free_r": 1.2, "free_h": 2.2, "dist": 150.0, "density": [1.0, 1.0, .8], "regions": ["downtown"],
		"collider": {"box": Vector3(2.7, 2.45, 1.5)}})            # a flat roof she can climb onto
	Props.register("furniture_kiosk", {
		"build": _kiosk_meshes, "place": _kiosk_spots,
		"r": 1.3, "free_r": 1.0, "free_h": 2.2, "dist": 150.0, "density": [1.0, .9, .7], "regions": ["downtown", "park"],
		"collider": {"box": Vector3(1.7, 2.35, 1.5)}})
	Props.register("furniture_phone", {
		"build": _phone_mesh, "place": _phone_spots,
		"r": .6, "free_r": .45, "free_h": 2.1, "dist": 90.0, "density": [1.0, .9, .7], "regions": ["downtown", "park"],
		"collider": {"box": Vector3(.9, 2.25, .9)}})
	Props.register("furniture_clock", {
		"build": _clock_mesh, "place": _clock_spots,
		"r": .4, "free_r": .2, "free_h": 2.6, "dist": 150.0, "regions": ["downtown", "park"],
		"collider": {"cyl": Vector2(.12, 3.3)}})
	Props.register("furniture_cesme", {
		"build": _cesme_mesh, "place": _cesme_spots,
		"r": 1.6, "free_r": 1.1, "free_h": 2.4, "dist": 150.0, "regions": ["downtown", "park"],
		"collider": {"box": Vector3(2.2, 2.7, 1.5)}})

static func _tiles() -> void:
	Kit.tile("furniture_poster", 16, 24, func(i: Image):       # a bright ad: sea, sun, a stripe of text
		i.fill(Color("f3ede0"))
		Kit.p_rect(i, 1, 1, 14, 13, Color("5fb3d6")); Kit.p_rect(i, 1, 10, 14, 4, Color("3b86b8"))
		Kit.p_circle(i, 10, 5, 2.5, Color("f6c344"))
		Kit.p_rect(i, 2, 16, 12, 2, Color("d8473b")); Kit.p_rect(i, 2, 19, 8, 1, Color("6b7280")); Kit.p_rect(i, 2, 21, 10, 1, Color("6b7280")))
	Kit.tile("furniture_papers", 16, 8, func(i: Image):         # newspapers and magazines in a rack
		i.fill(Color("ece9e0"))
		var c := [Color("d8473b"), Color("3b6fb6"), Color("f2efe6"), Color("e2b43a"), Color("5a9a52"), Color("f2efe6"), Color("c85a9a"), Color("3b6fb6")]
		for k in 8: Kit.p_rect(i, k * 2, 0, 2, 8, c[k]); Kit.p_rect(i, k * 2, 2, 2, 1, Color("6b7280")))
	Kit.tile("furniture_clockface", 16, 16, func(i: Image):
		i.fill(IRON)
		Kit.p_circle(i, 8, 8, 7.0, Color("f4f1e6"))
		Kit.p_ring(i, 8, 8, 7.0, 1.0, Color("c9a640"))
		for p in [Vector2i(8, 2), Vector2i(14, 8), Vector2i(8, 14), Vector2i(2, 8)]: Kit.p_rect(i, p.x, p.y, 1, 1, Color("4c5260"))
		Kit.p_rect(i, 8, 4, 1, 4, Color("3d4350")); Kit.p_rect(i, 8, 8, 4, 1, Color("3d4350")))     # ten past three-ish
	Kit.tile("furniture_cesme", 16, 8, func(i: Image):          # the carved band over the niche: a gold-on-green frieze
		i.fill(Color("4f7a62")); Kit.p_frame(i, Color("c9a640"))
		for k in 3: Kit.p_rect(i, 2 + k * 5, 3, 3, 2, Color("e0c870")))

# a text plate from the atlas: a board w high-proportional, centred on c, facing +z; returns its width
static func _plate(m: Kit.Mesher, c: Vector3, h: float, text: String, fg: Color, bg: Color) -> float:
	var opts := {"px": 12, "fg": fg, "bg": bg, "pad": 2}
	var sz := Kit.text_image(text, opts).get_size()
	var w := h * sz.x / float(sz.y)
	m.board(c, w, h, Kit.text_tile(text, opts))
	return w

# ---------------------------------------------------------------- bus stop shelter (+z = the street)
static func _shelter(stop: Dictionary) -> Mesh:
	var frame := Color("8e959f"); var glass := Color("a9cbd8")
	var m := Kit.mesher()
	for x in [-1.25, 1.25]:
		for z in [-.62, .55]: m.box(Vector3(x, 1.15, z), Vector3(.07, 2.3, .07), frame)
	m.box(Vector3(0, 1.2, -.64), Vector3(2.5, 1.7, .03), glass)                          # back glass
	m.box(Vector3(0, .32, -.64), Vector3(2.5, .06, .05), frame)
	m.box(Vector3(1.25, 1.2, -.05), Vector3(.03, 1.7, 1.1), glass)                        # one glass side
	m.box(Vector3(0, 2.36, -.03), Vector3(2.75, .12, 1.5), {"side": Color("dfe3e6"), "top": Color("c9ced3")})   # roof
	m.box(Vector3(0, 2.26, .7), Vector3(2.75, .3, .06), Color("2f5fa8"))                  # the blue fascia
	_plate(m, Vector3(0, 2.26, .735), .2, str(stop.get("sign", "")), Color("f2efe6"), Color("2f5fa8"))
	m.box(Vector3(0, .46, -.42), Vector3(2.2, .05, .34), "furniture_wood")                # bench
	for x in [-.9, .9]: m.box(Vector3(x, .22, -.42), Vector3(.06, .44, .3), frame)
	m.box(Vector3(-1.27, 1.15, -.05), Vector3(.1, 1.8, 1.0), frame)                        # the ad case
	m.layer = "night"; m.shade = false
	m.board(Vector3(-1.33, 1.15, -.05), .95, 1.4, "furniture_poster")                     # poster on the outside
	m.move(Vector3(-1.33, 1.15, -.05), -PI * .5); m.board(Vector3.ZERO, .95, 1.4, "furniture_poster"); m.xf = Transform3D()
	m.quad(Vector3(-1.1, 2.29, .5), Vector3(1.1, 2.29, .5), Vector3(1.1, 2.29, -.5), Vector3(-1.1, 2.29, -.5), Kit.tile_color(Color("fff1c4")))   # roof light, facing down
	m.layer = "solid"; m.shade = true
	# the DURAK post at the kerb end, with the route numbers
	var px := 1.75
	m.cyl(Vector3(px, 0, .45), .045, 2.5, 5, Color("8e959f"))
	m.move(Vector3(px, 2.25, .47), 0.0)
	SMALL.label(m, Vector3(0, 0, 0), .5, .28, Sehir.sign("otobus_duragi"))
	m.xf = Transform3D()
	var nos := []
	for r in stop.get("routes", []): nos.append(str(r).split(" ")[0])
	if nos.size() > 2: nos.resize(2)
	if nos.size(): _plate(m, Vector3(px, 1.95, .47), .16, " ".join(nos), Color("27345e"), Color("e8c22e"))
	return m.commit()

static func _shelter_meshes() -> Array:
	SMALL._tiles(); _tiles()
	var out := []
	for k in STOPS: out.append(_shelter(Sehir.stop(k)))
	return out

static func _shelter_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in CityMap.curb_slots(rect, 6.0, 1.45, 6.0):
		if int(s["i"]) != 1: continue                                                    # one spot per block side
		var q: Vector2 = s["pos"] + s["out"] * 4.0
		if not CityMap.has_traffic(q.x, q.y) or CityMap.surface(q.x, q.y) != CityMap.ROAD: continue
		var p: Vector2 = s["pos"]
		if CityMap.roll(p.x, p.y, "shelter") > .3 or not SMALL.room(p, -s["out"], 3.6): continue
		var v := int(CityMap.roll(p.x, p.y, "shelter_v") * STOPS.size())
		var a := Props.at(p, s["yaw"], v)
		a["read"] = ["otobus_duragi", Sehir.stop(STOPS[v])["sign"]]
		out.append(a)
	return out

# ---------------------------------------------------------------- kiosks: BÜFE / GAZETE / MİLLİ PİYANGO
static func _kiosk(name: String, body: Color, sign_fg: Color, sign_bg: Color) -> Mesh:
	var m := Kit.mesher()
	m.box(Vector3(0, .05, 0), Vector3(1.7, .1, 1.5), Color("a8a296"))                     # plinth
	m.box(Vector3(0, .6, 0), Vector3(1.6, 1.0, 1.4), {"side": body, "top": body.darkened(.1)})
	m.box(Vector3(0, 1.85, -.25), Vector3(1.6, .5, .9), body)                             # above the window, at the back
	for x in [-.78, .78]: m.box(Vector3(x, 1.55, .3), Vector3(.06, .9, .8), body)        # window frame
	m.box(Vector3(0, 1.13, .78), Vector3(1.7, .06, .25), Color("cfc8b6"))                 # counter
	m.box(Vector3(0, 2.18, .05), Vector3(1.95, .1, 1.75), {"side": Color("dad5c8"), "top": Color("c4bfb2")})  # roof
	m.box(Vector3(0, 2.4, .5), Vector3(1.8, .34, .08), sign_bg)
	m.move(Vector3(0, 2.4, .545)); var w := _plate(m, Vector3.ZERO, .24, name, sign_fg, sign_bg); m.xf = Transform3D()
	if w > 1.75: push_warning("furniture: kiosk sign '%s' is wider than the roof" % name)
	m.box(Vector3(0, .72, .71), Vector3(1.2, .5, .02), "furniture_papers")                # papers on the front
	m.layer = "night"; m.shade = false
	m.board(Vector3(0, 1.55, -.1), 1.5, .85, Kit.tile_color(Color("ffe6a8")))             # the lit inside
	m.board(Vector3(0, 1.85, .2), 1.5, .48, Kit.tile_color(Color("f7d98e")))
	return m.commit()

static func _kiosk_names() -> Array:
	var out := []
	for n in Sehir.shop_names("bufe"): out.append([str(n), Color("2f5fa8")])
	out.append([Sehir.sign("gazete"), Color("4a8a5e")])
	out.append([Sehir.sign("milli_piyango"), Color("c8453a")])
	return out

static func _kiosk_meshes() -> Array:
	SMALL._tiles(); _tiles()
	var out := []
	for e in _kiosk_names():
		var red: bool = e[1] == Color("c8453a")
		out.append(_kiosk(e[0], Color("e9e4d6") if not red else Color("f0e6c8"), Color("f6d44a") if red else Color("f2efe6"), e[1]))
	return out

static func _kiosk_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	var names := _kiosk_names()
	for s in CityMap.corner_slots(rect, 2.6):
		var p: Vector2 = s["pos"]
		var want := .14 if s["surf"] == CityMap.SIDEWALK else (.3 if s["surf"] == CityMap.PARK or s["surf"] == CityMap.PLAZA else 0.0)
		if CityMap.roll(p.x, p.y, "kiosk") > want or s["lamp"]: continue
		if s["surf"] == CityMap.SIDEWALK and not SMALL.room(p, -s["out"], 4.0): continue
		var o: Vector2 = s["out"]
		var face := Vector2(signf(o.x), 0) if CityMap.roll(p.x, p.y, "kiosk_f") < .5 else Vector2(0, signf(o.y))
		var v := int(CityMap.roll(p.x, p.y, "kiosk_v") * names.size())
		var a := Props.at(p, CityMap.yaw_of(face), v)
		var id := "bufe" if v < names.size() - 2 else ("gazete" if v == names.size() - 2 else "milli_piyango")
		a["read"] = [id, names[v][0]]
		out.append(a)
	return out

# ---------------------------------------------------------------- the old phone box
static func _phone_mesh() -> Mesh:
	SMALL._tiles(); _tiles()
	var y := Color("e3b53a"); var glass := Color("b7d3dc")
	var m := Kit.mesher()
	m.box(Vector3(0, .04, 0), Vector3(.9, .08, .9), Color("a8a296"))
	for x in [-.4, .4]:
		for z in [-.4, .4]: m.box(Vector3(x, 1.1, z), Vector3(.08, 2.05, .08), y)
	m.box(Vector3(0, 1.15, -.42), Vector3(.75, 1.9, .03), y)                             # back wall (the phone hangs here)
	for x in [-.42, .42]: m.box(Vector3(x, 1.25, 0), Vector3(.03, 1.5, .75), glass)
	m.box(Vector3(0, .45, -.42), Vector3(.75, .5, .04), y)
	m.box(Vector3(0, 1.3, -.37), Vector3(.24, .34, .08), Color("6f7885"))                 # the phone
	m.box(Vector3(.06, 1.42, -.31), Vector3(.05, .2, .05), Color("3f4652"))
	m.box(Vector3(0, 2.18, 0), Vector3(.95, .14, .95), Color("c9a320"))                   # roof
	m.layer = "night"; m.shade = false
	m.move(Vector3(0, 2.0, .432))
	_plate(m, Vector3.ZERO, .14, Sehir.sign("telefon"), Color("27345e"), Color("f6e7b0"))
	m.xf = Transform3D(); m.layer = "solid"; m.shade = true
	return m.commit()

static func _phone_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in CityMap.curb_slots(rect, 8.0, .75, 6.0, true):
		if s["surf"] != CityMap.SIDEWALK and s["surf"] != CityMap.PARK: continue
		var p: Vector2 = s["pos"]
		if CityMap.roll(p.x, p.y, "phone") > .045 or not SMALL.room(p, -s["out"], 2.6): continue
		var a := Props.at(p, s["yaw"] + PI)                                               # the door looks at the shops
		a["read"] = ["telefon_kulubesi", "", "meet"]
		out.append(a)
	return out

# ---------------------------------------------------------------- street clock
static func _clock_mesh() -> Mesh:
	_tiles()
	var m := Kit.mesher()
	m.cyl(Vector3.ZERO, .2, .25, 6, IRON)
	m.cyl(Vector3(0, .25, 0), .1, .15, 6, IRON, .07)
	m.cyl(Vector3(0, .4, 0), .07, 2.4, 6, IRON)
	m.box(Vector3(0, 3.0, 0), Vector3(.62, .62, .22), IRON)
	m.cyl(Vector3(0, 3.31, 0), .2, .18, 6, IRON, 0.0)
	m.cyl(Vector3(0, 3.49, 0), .03, .1, 5, Color("c9a640"))
	m.layer = "night"; m.shade = false
	m.board(Vector3(0, 3.0, .115), .54, .54, "furniture_clockface")
	m.move(Vector3(0, 3.0, -.115), PI); m.board(Vector3.ZERO, .54, .54, "furniture_clockface")
	return m.commit()

static func _clock_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in CityMap.curb_slots(rect, 8.0, 1.6, 6.0, true):
		var p: Vector2 = s["pos"]
		var want := .3 if s["surf"] == CityMap.PLAZA else (.12 if s["surf"] == CityMap.PARK else 0.0)
		if int(s["i"]) == 1 and CityMap.roll(p.x, p.y, "clock") < want:
			var a := Props.at(p, s["yaw"])
			a["read"] = ["saat", "", "meet"]
			out.append(a)
	for s in CityMap.corner_slots(rect, 1.0):                                            # now and then on a busy corner
		var p: Vector2 = s["pos"]
		if s["surf"] == CityMap.SIDEWALK and not s["lamp"] and CityMap.roll(p.x, p.y, "clock") < .035:
			var a := Props.at(p, s["yaw"])
			a["read"] = ["saat", "", "meet"]
			out.append(a)
	return out

# ---------------------------------------------------------------- the Ottoman çeşme
static func _cesme_mesh() -> Mesh:
	_tiles()
	var m := Kit.mesher()
	m.box(Vector3(0, .1, -.05), Vector3(2.1, .2, .9), Color("d4ccb8"))                     # step
	m.box(Vector3(0, 1.3, -.2), Vector3(2.0, 2.2, .6), {"side": MARBLE, "top": Color("d8d1bf")})
	for x in [-.85, .85]: m.box(Vector3(x, 1.3, .14), Vector3(.24, 2.2, .1), Color("efeadc"))   # side pilasters
	m.box(Vector3(0, 1.05, .1), Vector3(1.2, 1.3, .02), Color("cbc2ab"))                  # the niche
	m.extrude(PackedVector2Array([Vector2(-.6, 1.7), Vector2(.6, 1.7), Vector2(0, 2.15)]), .09, .11, Color("cbc2ab"))   # its pointed arch
	m.box(Vector3(0, 2.25, .12), Vector3(1.5, .22, .02), "furniture_cesme")               # carved band
	m.box(Vector3(0, 2.48, -.1), Vector3(2.5, .1, 1.05), Color("c9c0aa"))                  # the eave
	m.extrude(PackedVector2Array([Vector2(-1.2, 2.53), Vector2(1.2, 2.53), Vector2(0, 2.8)]), -.6, .4, Color("b9765a"))    # tiled roof
	m.box(Vector3(0, 1.0, .19), Vector3(.08, .08, .16), Color("c9a640"))                  # the brass tap
	m.box(Vector3(0, .35, .45), Vector3(1.4, .3, .55), {"side": MARBLE, "top": Color("d8d1bf")})   # the basin
	m.box(Vector3(0, .51, .45), Vector3(1.2, .02, .4), Color("7fb8d0"))                   # water
	return m.commit()

static func _cesme_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in CityMap.curb_slots(rect, 8.0, 2.2, 6.0, true):
		var p: Vector2 = s["pos"]
		var want := 0.0
		if s["surf"] == CityMap.PLAZA: want = .3                                         # the old squares (bazaar, Old Soul's)
		elif s["surf"] == CityMap.PARK: want = .06
		elif s["surf"] == CityMap.SIDEWALK and p.x < -100.0: want = .025                 # the old west of town
		if int(s["i"]) != 1 or CityMap.roll(p.x, p.y, "cesme") > want: continue
		if s["surf"] == CityMap.SIDEWALK and not SMALL.room(p, -s["out"], 4.0): continue
		var a := Props.at(p, s["yaw"])                                                   # it faces the street / the square's edge
		a["read"] = ["cesme", "", "meet"]
		out.append(a)
	return out
