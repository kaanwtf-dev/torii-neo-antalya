# SACRAMENTO (9.1 "ZİGGURAT"): the real city's landmarks round Tower Bridge. Layout: godot/CITY_KIT.md "Sacramento".
# Game north = -z = real north, so crossing the bridge from downtown (+x -> -x, real east -> west) puts the West Bank's
# river front on her RIGHT:
#   the ZIGGURAT   the stepped sand-coloured pyramid of offices on the river, 11 floors, each with its terrace
#   CALSTRS        the glass tower with the round blue front just north of it, a white slab and a low garage beside it
#   a street from the bridge's west end (z 0) and up behind both (x -316), a car park, the entrance square, lawns,
#   redwoods and a riverside walk with trees, benches and lamps
# KAAN WORKS HERE: the staff door is on the Ziggurat's river side (KDOOR), his bike and his coffee beside it; E = he
# picks up the phone with a short silly Turkish line. A quest giver can stand at QUEST_SPOT (kept clear).
# Two small 7.2 blocks + a palm stood on this plot: jobs() has CityFix cut them before the colliders are made, and
# CityMap / the minimap skip them (GONE). Built once, all in code, matte; windows and terraces glow after dark.
class_name Sacramento
extends Node

static var me: Sacramento

const SITE := Rect2(-337, -124, 102, 115)                    # everything here is ours (CityMap keep-clear)
const ROAD := Rect2(-320.5, -4.4, 71.5, 8.8)                 # the street on from the bridge
const ZIG := Rect2(-306, -92, 58, 52)
const CAL := Rect2(-279, -122, 34, 24)                       # slab + glass tower
const POD := Rect2(-304, -121, 25, 22)                       # the garage
const FLOORS := 11
const FH := 2.9                                              # floor height; the ground floor is GH
const GH := 3.6
const STEP := Vector2(2.2, 1.95)                             # every floor steps in this much on each side
const KDOOR := Vector2(-245.6, -50.0)                        # where E rings Kaan
const QUEST_SPOT := Vector2(-265.0, -28.0)                   # for a quest giver (9.x): open paving in front of the entrance
# 9.8.1 AĞAÇ EV KAFE: the Tree House Cafe on the lawn behind the Ziggurat (south of the car park, x -337..-320.5, z -30..-9):
# a big plane tree, a deck round it at DY (stairs on the street side), tables up and down, warm lights after dark,
# and a counter (KIOSK, faces the street) where E orders a coffee in Turkish (CAFE_SPOT) -> kahve in her backpack
const TREE := Vector2(-330.5, -20.5)
const DECK := Rect2(-335.5, -25.5, 10, 10)
const DY := 3.6
const STAIR := Rect2(-325.5, -17.0, 2.0, 7.0)                # x -325.5..-323.5, from z -10 (ground) up to z -17
const KIOSK := Rect2(-326.2, -29.8, 2.8, 3.8)
const CAFE_SPOT := Vector2(-322.4, -27.9)
const COFFEE_P := 40
const ORDERS := [["Bir kahve, lütfen.", "One coffee, please."], ["Bir kahve alabilir miyim?", "Can I have a coffee?"]]
const WRONG := [["Hesap, lütfen.", "The bill, please.", "Hesap = the bill. You pay at the end, canım, you haven't ordered yet! 😄"],
	["Bir su, lütfen.", "One water, please.", "Su = water. Nice try, but this is a coffee counter! ☕"],
	["Kahve nerede?", "Where is the coffee?", "Nerede = where. The coffee is right here, you just have to order it! 😄"],
	["Kahve sevmem.", "I don't like coffee.", "Sevmem = I don't like. Then why are you at a cafe? 😂"]]
# the 7.2 blocks that stood here (city_map.json / city_data.json centres)
const GONE := [[-264.0, -68.0], [-248.0, -52.0]]
# what the minimap draws instead: [x, z, half w, half d]
const BLOCKS := [[-277.0, -66.0, 29.0, 26.0], [-262.0, -110.0, 17.0, 12.0], [-291.5, -110.0, 12.5, 11.0]]

const SAND := Color("ffd3a0"); const SAND_D := Color("eaba86"); const LAWN := Color("5c8a48"); const PAVE := Color("d8d0c0")

const LINES := [
	["Toplantıdayım! 🤫 [i](I'm in a meeting!)[/i]", "Yalan. Kahve içiyorum. ☕ [i](That's a lie. I'm drinking coffee.)[/i]"],
	["Bu bina bir piramit, canım. [i](This building is a pyramid, my love.)[/i]", "Ben de mumyayım. Saat beşte uyanıyorum. [i](And I'm the mummy. I wake up at five.)[/i]"],
	["Ofisim on birinci katta. [i](My office is on the eleventh floor.)[/i]", "Asansör bozuk. Bacaklarım da bozuk. 🦵 [i](The lift is broken. So are my legs.)[/i]"],
	["Çok işim var... [i](I have so much work...)[/i]", "Bandit'in fotoğraflarına bakıyorum. 🐶 [i](I'm looking at Bandit's photos.)[/i]"],
	["Pencereden seni görüyorum! 👋 [i](I can see you from the window!)[/i]", "Patron da beni görüyor. Kapat, kapat! [i](And the boss can see me. Hang up, hang up!)[/i]"],
	["Öğle yemeği ne zaman? [i](When is lunch?)[/i]", "Saat daha dokuz. Tamam, bekliyorum. 🥙 [i](It's only nine. Okay, I'm waiting.)[/i]"]]
const NIGHT_LINES := [
	["Bu saatte ofiste kimse yok. [i](There's nobody at the office at this hour.)[/i]", "Evdeyim, balkondayım. Gel! ❤ [i](I'm at home, on the balcony. Come over!)[/i]"],
	["Işıklar açık, ama ben yokum. [i](The lights are on, but I'm not there.)[/i]", "Patron bilmiyor. Sus! 🤫 [i](The boss doesn't know. Shh!)[/i]"]]

var world: Node3D
var hud: Hud
var _night_mats: Array[StandardMaterial3D] = []
var _glow := -1.0
var _t := 0.0
var _line := -1; var _nline := -1
var _cafe_light: OmniLight3D
var _order := 0
var _right_i := -1                                           # (dev check: which answer was the right one)
var _rng := RandomNumberGenerator.new()
# materials
var m_conc: StandardMaterial3D; var m_win: StandardMaterial3D; var m_glass: StandardMaterial3D; var m_slab: StandardMaterial3D
var m_strip: StandardMaterial3D; var m_flat: StandardMaterial3D; var m_lit: StandardMaterial3D; var m_pave: StandardMaterial3D

func _init() -> void: me = self

# ---------------------------------------------------------------- what other systems ask
# CityFix: cut the two blocks, the plot's paving, its palm and the old centre dashes (before the colliders are made)
static func jobs(fix: CityFix) -> void:
	fix._job(AABB(Vector3(-272, -.05, -76), Vector3(32.2, 40, 33)), [], func(n, _a, _b, _c): return n != "Material_1892")     # (not the grass)
	fix._job(AABB(Vector3(-256.4, .01, -125), Vector3(.8, .2, 129)), ["Material_807"])

static func is_gone(x: float, z: float) -> bool:
	for g in GONE:
		if absf(x - g[0]) < .1 and absf(z - g[1]) < .1: return true
	return false

# inside one of the landmarks' walls (CityMap.surface -> BUILDING)
static func inside(x: float, z: float) -> bool:
	var p := Vector2(x, z)
	return ZIG.has_point(p) or CAL.has_point(p) or POD.has_point(p) or KIOSK.has_point(p) or p.distance_to(TREE) < 1.6

# ---------------------------------------------------------------- build
func setup(w: Node3D, h: Hud) -> void:
	world = w; hud = h; _rng.seed = 91
	if "--nosac" in OS.get_cmdline_user_args(): return            # dev: the bank without them (fps baseline)
	_materials(); _ground(); _ziggurat(); _calstrs(); _walk(); _kaan(); _treecafe()
	if Sehir.me:
		Sehir.spot(Vector3(CAFE_SPOT.x, 1, CAFE_SPOT.y), "kafe", "", "meet"); Sehir.spot(Vector3(TREE.x + 2, 1, TREE.y + 6), "agac", "", "meet")
		Sehir.spot(Vector3(-262, 1, -36), "bina", "", "meet")
		Sehir.spot(Vector3(-238, 1, -74), "nehir", "", "meet")
	_glow_tick()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cfsac="): _dev_shots(a.substr(8))     # dev: views of this bank -> DIR/sac_*.png (start with --at=-246,-20,0)

# [name, camera, target, hour]; null camera = the game's own view
func _dev_shots(dir: String) -> void:
	await get_tree().create_timer(5.0).timeout
	var views := [["bridge", Vector3(-196, 5.6, 2.5), Vector3(-255, 13, -58), 13.0], ["photo", Vector3(-196, 5, -8), Vector3(-262, 20, -80), 16.0],
		["square", Vector3(-262, 2.6, -8), Vector3(-279, 11, -60), 13.0], ["calstrs", Vector3(-216, 4, -62), Vector3(-266, 22, -110), 13.0],
		["walk", Vector3(-237.5, 2.2, -28), Vector3(-243, 4, -70), 17.0], ["door", Vector3(-239.5, 2.2, -47.5), Vector3(-248, 1.7, -50), 13.0],
		["back", Vector3(-350, 12, -20), Vector3(-285, 14, -80), 15.0], ["aerial", Vector3(-190, 80, 40), Vector3(-280, 0, -70), 13.0],
		["night_river", Vector3(-196, 5, -8), Vector3(-262, 20, -80), 22.0], ["night_square", Vector3(-262, 2.6, -8), Vector3(-279, 11, -60), 22.0],
		["night_far", Vector3(-150, 4, -42), Vector3(-262, 16, -80), 22.0], ["door2", Vector3(-243.2, 2.0, -53.6), Vector3(-247, 1.3, -48.5), 13.0], ["far", Vector3(-120, 3, 0), Vector3(-262, 16, -60), 13.0],
		["behind", Vector3(-300, 90, -10), Vector3(-330, 0, -70), 13.0], ["west", Vector3(-316, 2.2, -14), Vector3(-345, 1, -22), 13.0], ["west2", Vector3(-330, 30, 10), Vector3(-345, 0, -40), 13.0],
		["cafe", Vector3(-313, 3.5, -4), Vector3(-329, 4.5, -21), 13.0], ["cafe_night", Vector3(-313, 3.5, -4), Vector3(-329, 4.5, -21), 22.0],
		["cafe_deck", Vector3(-326.5, 5.4, -16.5), Vector3(-334, 4.2, -24), 18.0], ["cafe_counter", Vector3(-318.5, 2.2, -25.5), Vector3(-324.5, 1.6, -28.2), 13.0]]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sacviews="): var keep := a.substr(11).split(","); views = views.filter(func(v): return v[0] in keep)
	var cam := Camera3D.new(); cam.fov = 60.0; cam.far = 600.0; world.add_child(cam)
	for v in views:
		if SkyCycle.me and SkyCycle.me._pin_h != float(v[3]):
			SkyCycle.me._pin_h = float(v[3]); await get_tree().create_timer(1.0).timeout
		cam.global_position = v[1]; cam.look_at(v[2]); cam.make_current()
		for n in get_tree().root.find_children("*", "CanvasLayer", true, false): (n as CanvasLayer).visible = false
		for _i in 45: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(dir.path_join("sac_%s.png" % v[0]))
	# E at Kaan's door, with the real HUD
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false): (n as CanvasLayer).visible = true
	await get_parent().call("_dev_clear", hud)
	var p := world.get_node("Torii") as CharacterBody3D
	SkyCycle.me._pin_h = 13.0; cam.queue_free()
	p.global_position = Vector3(KDOOR.x + .6, .3, KDOOR.y); p.set("yaw", PI * .5); p.call("snap_camera");
	await get_tree().create_timer(1.5).timeout
	print("SAC prompt='", prompt(p), "' spot y=", p.global_position.y, " quest y=", CityMap.ground_y(QUEST_SPOT.x, QUEST_SPOT.y))
	print("SAC interact=", get_parent().call("_interact", p))
	await get_tree().create_timer(1.0).timeout
	get_viewport().get_texture().get_image().save_png(dir.path_join("sac_call.png"))
	await get_parent().call("_dev_clear", hud)                                    # 9.8.1: order a coffee at the Tree House Cafe
	p.global_position = Vector3(CAFE_SPOT.x, .3, CAFE_SPOT.y); p.set("yaw", -PI * .5); p.call("snap_camera"); Shops.add_lira(100)
	await get_tree().create_timer(1.5).timeout
	print("SAC cafe prompt='", prompt(p), "' lira=", Shops.lira())
	print("SAC cafe interact=", try_interact(p))
	await get_tree().create_timer(1.0).timeout
	get_viewport().get_texture().get_image().save_png(dir.path_join("sac_order.png"))
	hud.call("_pick_choice", _right_i); await get_tree().create_timer(1.0).timeout
	print("SAC cafe bought kahve=", int(Shops.bag().get("kahve", 0)), " lira=", Shops.lira())
	get_viewport().get_texture().get_image().save_png(dir.path_join("sac_bought.png"))
	print("SACSHOTS done")
	get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)

func _process(dt: float) -> void:
	_t -= dt
	if _t > 0.0: return
	_t = .4; _glow_tick()

# our windows follow Kit's night materials (dusk fade included)
func _glow_tick() -> void:
	var k := clampf(Kit.mat("night").emission_energy_multiplier / Kit.NIGHT_GLOW, 0.0, 1.0)
	if is_equal_approx(k, _glow): return
	_glow = k
	for m in _night_mats: m.emission_energy_multiplier = k * float(m.get_meta("e"))
	if is_instance_valid(_cafe_light): _cafe_light.visible = k > .05; _cafe_light.light_energy = 1.6 * k

func _mat(img: Image, emit: Image = null, e := 1.0) -> StandardMaterial3D:
	img.generate_mipmaps()
	var m := LowPoly.tex_mat(ImageTexture.create_from_image(img))
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX; m.metallic_specular = 0.0
	if emit:
		emit.generate_mipmaps()
		m.emission_enabled = true; m.emission = Color.BLACK; m.emission_texture = ImageTexture.create_from_image(emit)
		m.emission_operator = BaseMaterial3D.EMISSION_OP_ADD; m.emission_energy_multiplier = 0.0
		m.set_meta("e", e); _night_mats.append(m)
	return m

static func _img(w: int, h: int, c: Color) -> Image:
	var i := Image.create(w, h, false, Image.FORMAT_RGBA8); i.fill(c); return i

func _materials() -> void:
	# sandy concrete panels: a seam every 1.5 m, a faint streak under each
	var i := _img(32, 16, Color("ffffff"))
	for k in 4:
		i.fill_rect(Rect2i(k * 8, 0, 1, 16), Color("e2dcd2"))
	i.fill_rect(Rect2i(0, 15, 32, 1), Color("e2dcd2"))
	m_conc = _mat(i)
	# a band of office windows, 16 panes before it repeats (some stay lit late)
	i = _img(128, 16, Color("7f8f93")); var e := _img(128, 16, Color.BLACK)
	for k in 16:
		var c := Color("93a5a8") if k % 3 else Color("a5b4b3")
		i.fill_rect(Rect2i(k * 8 + 1, 1, 7, 14), c); i.fill_rect(Rect2i(k * 8 + 1, 1, 7, 4), c.darkened(.18))
		if _rng.randf() < .72: e.fill_rect(Rect2i(k * 8 + 1, 1, 7, 14), Color("ffcf7a").darkened(_rng.randf_range(0.0, .35)))
	m_win = _mat(i, e, 1.0)
	# CalSTRS: blue-green curtain wall, 8 x 8 panes
	i = _img(64, 64, Color("2f6676")); e = _img(64, 64, Color.BLACK)
	for y in 8:
		for x in 8:
			var c := Color("3f8294").lerp(Color("58a0ae"), .25 * ((x * 3 + y * 5) % 4))
			i.fill_rect(Rect2i(x * 8 + 1, y * 8 + 2, 7, 6), c); i.fill_rect(Rect2i(x * 8 + 1, y * 8 + 6, 7, 2), c.darkened(.16))
			if _rng.randf() < .4: e.fill_rect(Rect2i(x * 8 + 1, y * 8 + 2, 7, 6), [Color("ffd890"), Color("d8ecff"), Color("ffc670")][_rng.randi() % 3].darkened(.12))
		i.fill_rect(Rect2i(0, y * 8, 64, 1), Color("8fc0c8"))
	m_glass = _mat(i, e, 1.0)
	# its white slab: panels with a window band on every floor
	i = _img(64, 64, Color("f2f3f0")); e = _img(64, 64, Color.BLACK)
	for y in 4:
		for x in 4:
			i.fill_rect(Rect2i(x * 16 + 2, y * 16 + 4, 12, 8), Color("4c7c90")); i.fill_rect(Rect2i(x * 16 + 2, y * 16 + 4, 12, 3), Color("3c6678"))
			i.fill_rect(Rect2i(x * 16 + 8, y * 16 + 4, 1, 8), Color("cfd6d6"))
			if _rng.randf() < .5: e.fill_rect(Rect2i(x * 16 + 2, y * 16 + 4, 12, 8), Color("ffd890").darkened(.1))
		i.fill_rect(Rect2i(0, y * 16, 64, 1), Color("d3d6d4"))
	m_slab = _mat(i, e, 1.0)
	i = _img(8, 8, Color.WHITE); e = _img(8, 8, Color("ffb95a"))
	m_strip = _mat(i, e, 1.15)                               # the terraces' light line
	i = _img(8, 8, Color.WHITE); e = _img(8, 8, Color("ffe6b0"))
	m_lit = _mat(i, e, 1.1)                                  # lamps, doors
	i = _img(32, 32, Color.WHITE)
	i.fill_rect(Rect2i(0, 0, 32, 1), Color("d9d4ca")); i.fill_rect(Rect2i(0, 0, 1, 32), Color("d9d4ca"))
	i.fill_rect(Rect2i(0, 16, 32, 1), Color("e6e2da")); i.fill_rect(Rect2i(16, 0, 1, 32), Color("e6e2da"))
	m_pave = _mat(i)
	m_flat = LowPoly.flat_mat(); m_flat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX; m_flat.metallic_specular = 0.0

# the four walls of a rectangle, the texture repeating every `tw` metres along and once per `th` up (th 0 = once)
func _walls(b: LowPoly, m: Material, r: Rect2, y0: float, y1: float, col: Color, tw: float, th := 0.0, skip := 0) -> void:
	var c := r.get_center(); var h := r.size * .5
	var f := [[Vector3(1, 0, 0), h.x, h.y], [Vector3(-1, 0, 0), h.x, h.y], [Vector3(0, 0, 1), h.y, h.x], [Vector3(0, 0, -1), h.y, h.x]]
	for i in 4:
		if skip & (1 << i): continue
		var n: Vector3 = f[i][0]; var u := Vector3(n.z, 0, -n.x)
		var o := Vector3(c.x, 0, c.y) + n * float(f[i][1]); var uu := u * float(f[i][2])
		var v := 1.0 if th <= 0.0 else (y1 - y0) / th
		b.quad(m, o - uu + Vector3.UP * y0, o + uu + Vector3.UP * y0, o + uu + Vector3.UP * y1, o - uu + Vector3.UP * y1, n,
			col * Color(.93, .93, .95) if i == 1 or i == 3 else col, Rect2(0, 0, float(f[i][2]) * 2.0 / tw, v))

func _top(b: LowPoly, r: Rect2, y: float, col: Color, m: Material = null, tile := 4.0) -> void:
	var p := r.position; var e := r.end
	b.quad(m if m else m_flat, Vector3(p.x, y, e.y), Vector3(e.x, y, e.y), Vector3(e.x, y, p.y), Vector3(p.x, y, p.y), Vector3.UP, col,
		Rect2(0, 0, r.size.x / tile, r.size.y / tile))

func _solid(b: LowPoly, r: Rect2, y0: float, y1: float) -> void:
	var c := r.get_center(); b.shape_box(Vector3(c.x, (y0 + y1) * .5, c.y), Vector3(r.size.x, y1 - y0, r.size.y))

func _sign(text: String, at: Vector3, yaw: float, w: float, opts: Dictionary) -> void:
	var n := MeshInstance3D.new(); n.mesh = Kit.sign(text, w, 0.0, opts); n.position = at; n.rotation.y = yaw
	n.visibility_range_end = 160.0; world.add_child(n)

func _ground() -> void:
	var b := LowPoly.new(); var asph := Color("4b4c55"); var line := Color("e9e4d2")
	_top(b, SITE.grow_individual(0, 0, -15, 0), .02, LAWN)                                       # lawns all round (not the walk)
	_top(b, Rect2(-250, -124, 15, 115), .03, LAWN)
	# streets: on from the bridge, and north behind the buildings
	_top(b, ROAD, .05, asph); _top(b, Rect2(-320.5, -124, 8.8, 119.6), .05, asph)
	for k in 9:
		if k != 8: _top(b, Rect2(-256.0 - k * 7.0, -.12, 3.2, .24), .07, line)
	for k in 16: _top(b, Rect2(-316.2, -12.0 - k * 7.0, .24, 3.2), .07, line)
	_top(b, Rect2(-311.7, -124, 1.6, 119.6), .09, PAVE, m_pave, 3.2); _top(b, Rect2(-311.7, -6.2, 62.7, 1.8), .09, PAVE, m_pave, 3.2)   # pavements
	# car park behind the Ziggurat
	_top(b, Rect2(-336, -92, 15.5, 62), .05, asph)
	for k in 21: _top(b, Rect2(-335.4, -91.6 + k * 3.05, 5.0, .14), .07, line)
	# the entrance square + the path between the two buildings + Kaan's door path
	_top(b, Rect2(-296, -38.4, 50, 32.2), .07, PAVE, m_pave, 4.0)
	_top(b, Rect2(-311, -97, 70, 3.6), .07, PAVE, m_pave, 3.6)
	_top(b, Rect2(-248, -52.0, 7, 4.0), .07, PAVE, m_pave, 4.0)
	# the riverside walk
	_top(b, Rect2(-241.2, -124, 6.2, 115), .08, Color("cdbfa8"), m_pave, 3.1)
	_top(b, Rect2(-246, -30, 5, 12), .075, PAVE, m_pave, 4.0)
	b.commit(world, "SacGround")
	# parked cars (people at work)
	var cars := ["sedan", "suv", "hatchback-sports", "van", "sedan-sports", "suv-luxury", "sedan"]
	var lot := StaticBody3D.new(); lot.name = "SacCars"; world.add_child(lot)
	for k: int in [0, 1, 3, 6, 7, 11, 12, 16, 18]:
		var z := -91.6 + 3.05 * k + 1.55
		var mi := MeshInstance3D.new(); mi.mesh = Kit.model_mesh("kenney_car/" + cars[k % cars.size()], {"size": 4.1})
		mi.position = Vector3(-332.8, .05, z); mi.rotation.y = PI * .5 if k % 3 else -PI * .5; mi.visibility_range_end = 130.0; world.add_child(mi)
		var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(4.0, 1.4, 1.9); cs.shape = bx
		cs.position = Vector3(-332.8, .75, z); lot.add_child(cs)

func _ziggurat() -> void:
	var b := LowPoly.new(); var y := 0.0
	for i in FLOORS:
		var h := GH if i == 0 else FH
		var r := ZIG.grow_individual(-STEP.x * i, -STEP.y * i, -STEP.x * i, -STEP.y * i)
		var parts: Array = [r]
		# the real one's walls jog: half of the south and west fronts stands a bit further out on the middle floors
		if i >= 1 and i <= 7:
			parts.append(Rect2(r.position.x + r.size.x * .5, r.end.y - 2.0, r.size.x * .5 - 2.0, 3.2))
			parts.append(Rect2(r.position.x - 1.2, r.position.y + r.size.y * .46, 3.2, r.size.y * .54 - 2.0))
		var sill := y + (2.2 if i == 0 else 1.15)                # glass up to here, then the sandy band
		for q: Rect2 in parts:
			_walls(b, m_win, q.grow(-.4), y, sill, Color.WHITE, 16.0)
			_walls(b, m_conc, q, sill, y + h, SAND if i % 2 == 0 else Color("f8cd90"), 9.0)
			_walls(b, m_strip, q.grow(.03), sill, sill + .16, SAND_D, 8.0)
			_top(b, q, y + h, Color("f0cb92"))
			_solid(b, q, y, y + h)
		y += h
	# the plant room on top, a mast
	_walls(b, m_conc, Rect2(-281, -69, 8, 6), y, y + 2.2, SAND_D, 6.0); _top(b, Rect2(-281, -69, 8, 6), y + 2.2, Color("b9a27a")); _solid(b, Rect2(-281, -69, 8, 6), y, y + 2.2)
	b.cyl(m_flat, Vector3(-275, y + 2.2, -66), .12, .05, 5.0, 5, Color("9a9a9a"))
	# the entrance (south): a deep porch with lit glass doors
	for x: float in [-283.0, -271.0]: b.box(m_conc, Vector3(x, 1.6, -38.6), Vector3(1.0, 3.2, 2.8), SAND, 0.0, true, .17)
	b.box(m_conc, Vector3(-277, 3.45, -38.4), Vector3(14, .7, 3.6), SAND_D, 0.0, true, .17, 0)
	b.box(m_lit, Vector3(-277, 1.3, -40.1), Vector3(9.0, 2.6, .3), Color("8fb0b4"))
	for x in 4: b.box(m_flat, Vector3(-281.4 + x * 2.95, 1.3, -39.9), Vector3(.14, 2.6, .14), Color("5c5348"))
	# a shallow pool before it, and posts for the old BATI YAKASI neon (it floated on nothing)
	b.box(m_conc, Vector3(-277, .25, -24), Vector3(10, .5, 6), SAND_D, 0.0, true, .17)
	b.box(m_flat, Vector3(-277, .3, -24), Vector3(9.2, .44, 5.2), Color("4fa3b8"))
	for x: float in [-267.3, -244.7]: b.cyl(m_flat, Vector3(x, 0, -20), .2, .16, 13.6, 6, Color("4a5560"), true)
	b.box(m_flat, Vector3(-256, 13.5, -20), Vector3(22.8, .16, .16), Color("4a5560"), 0.0, false, 0.0, 0)
	# the name stone on the square
	b.box(m_conc, Vector3(-288, .9, -14), Vector3(8.4, 1.8, 1.0), SAND, 0.0, true, .17)
	b.commit(world, "Ziggurat")
	_sign("ZİGGURAT", Vector3(-288, .35, -13.44), 0.0, 6.6, {"px": 24, "bold": true, "fg": Color("5a3d1e"), "bg": SAND, "thick": .05, "night": true})
	_sign("ZİGGURAT", Vector3(-277, 3.16, -36.56), 0.0, 3.0, {"px": 24, "bold": true, "fg": Color("5a3d1e"), "bg": SAND_D, "thick": .05, "night": true})

func _calstrs() -> void:
	var b := LowPoly.new()
	# the glass front: a half ellipse towards the river, its top sloping down to the north like a sail
	var pts := PackedVector2Array(); var n := 12
	for k in n + 1:
		var a := -PI * .5 + PI * k / n
		pts.append(Vector2(-266.0 + 21.0 * cos(a), -110.0 + 12.0 * sin(a)))
	var top := func(p: Vector2) -> float: return 49.0 + (p.y + 110.0) * .22
	var u := 0.0; var mid := Vector3(-262, 0, -110)
	for k in n:
		var p: Vector2 = pts[k]; var q: Vector2 = pts[k + 1]; var l := p.distance_to(q)
		var nn := Vector2(q.y - p.y, -(q.x - p.x)).normalized(); var nv := Vector3(nn.x, 0, nn.y)
		if nv.dot(Vector3(p.x, 0, p.y) - mid) < 0.0: nv = -nv
		var tp: float = top.call(p); var tq: float = top.call(q); var sh := .8 + .24 * (float(k) / (n - 1))
		var a0 := Vector3(p.x, 0, p.y); var a1 := Vector3(q.x, 0, q.y)
		# left to right seen from outside = from the south end (q) to the north end (p)
		for part in [[a1, a0, tq, tp, u, u + l]]:
			var A: Vector3 = part[0]; var B: Vector3 = part[1]; var ta: float = part[2]; var tb: float = part[3]
			var c := Color(sh, sh, sh)
			b.tri(m_glass, A, B, B + Vector3.UP * tb, nv, c, Vector2(-u / 16.0, 0), Vector2(-(u + l) / 16.0, 0), Vector2(-(u + l) / 16.0, -tb / 20.8))
			b.tri(m_glass, A, B + Vector3.UP * tb, A + Vector3.UP * ta, nv, c, Vector2(-u / 16.0, 0), Vector2(-(u + l) / 16.0, -tb / 20.8), Vector2(-u / 16.0, -ta / 20.8))
			# the pale rim at the top
			b.quad(m_flat, A + Vector3.UP * (ta - .1) + nv * .1, B + Vector3.UP * (tb - .1) + nv * .1, B + Vector3.UP * (tb + .9) + nv * .1, A + Vector3.UP * (ta + .9) + nv * .1, nv, Color("a9cbd0"))
		u += l
		b.tri(m_flat, Vector3(-266, 49, -110), Vector3(p.x, tp, p.y), Vector3(q.x, tq, q.y), Vector3.UP, Color("7d8c90"))
	var hull := ConvexPolygonShape3D.new(); var hp := PackedVector3Array()
	for p in pts: hp.append(Vector3(p.x, 0, p.y)); hp.append(Vector3(p.x, top.call(p), p.y))
	hull.points = hp; b._shapes.append([hull, Transform3D()])
	# the flat back of the glass over the slab, and the white slab itself
	b.quad(m_glass, Vector3(-266, 0, -122), Vector3(-266, 0, -98), Vector3(-266, top.call(pts[n]), -98), Vector3(-266, top.call(pts[0]), -122), Vector3(-1, 0, 0), Color(.8, .8, .82), Rect2(0, 0, 1.5, 2.36))
	var slab := Rect2(-279, -120, 13, 19)
	_walls(b, m_slab, slab, 0, 44, Color.WHITE, 12.0, 10.4, 1); _top(b, slab, 44, Color("c9ccc9")); _solid(b, slab, 0, 44)
	b.box(m_flat, Vector3(-272.5, 45.0, -110), Vector3(6, 2, 9), Color("dfe1de"))
	# the garage: pale stone, a dark slit and a long blue window strip
	var stone := Color("ddd3c3")
	_walls(b, m_conc, POD, 0, 8.4, stone, 6.0, 4.2, 1); _top(b, POD, 8.4, Color("b5aea2")); _solid(b, POD, 0, 8.4)
	_walls(b, m_flat, POD.grow(.03), 6.2, 7.0, Color("4a4a50"), 4.0, 0.0, 1)
	_walls(b, m_win, POD.grow(.04), 2.4, 4.8, Color("7fb4cc"), 16.0, 0.0, 1)
	b.box(m_lit, Vector3(-272.5, 1.5, -100.9), Vector3(5, 3, .3), Color("8fb0b4"))              # the door
	b.box(m_flat, Vector3(-272.5, 3.2, -100.2), Vector3(6.4, .3, 2.2), Color("f2f3f0"))
	# the name stone
	b.box(m_flat, Vector3(-243.6, .8, -97.6), Vector3(4.6, 1.6, .7), Color("e9e6de"), PI * .25, true)
	b.commit(world, "CalSTRS")
	var d := Vector3(sin(PI * .25), 0, cos(PI * .25))
	_sign("CalSTRS", Vector3(-243.6, .35, -97.6) + d * .39, PI * .25, 3.4, {"px": 24, "bold": true, "fg": Color("23566a"), "bg": Color("e9e6de"), "thick": .05, "night": true})

func _redwood(b: LowPoly, x: float, z: float, h: float) -> void:
	var g: Color = [Color("2f5a3c"), Color("37653f"), Color("2a5038")][_rng.randi() % 3]
	b.cyl(m_flat, Vector3(x, 0, z), .26, .2, h * .2, 5, Color("6d4a35"), false, false)
	for k in 4:
		var r := h * (.21 - .045 * k)
		b.cyl(m_flat, Vector3(x, h * (.13 + .2 * k), z), r, 0.0 if k == 3 else r * .3, h * .28, 7, g.lightened(.05 * k), false, false)
	var s := CylinderShape3D.new(); s.radius = .35; s.height = 3.0
	b._shapes.append([s, Transform3D(Basis(), Vector3(x, 1.5, z))])

func _round_tree(b: LowPoly, x: float, z: float) -> void:
	b.cyl(m_flat, Vector3(x, 0, z), .2, .14, 2.4, 5, Color("7a5a40"), false, false)
	var g: Color = [Color("7fa650"), Color("c9913f"), Color("6d9a4a")][_rng.randi() % 3]          # some already in autumn gold
	b.cyl(m_flat, Vector3(x, 2.1, z), 1.0, 1.75, 1.3, 7, g.darkened(.12), false, false)
	b.cyl(m_flat, Vector3(x, 3.4, z), 1.75, .7, 1.5, 7, g, false, true, g.lightened(.08))
	var s := CylinderShape3D.new(); s.radius = .28; s.height = 2.6
	b._shapes.append([s, Transform3D(Basis(), Vector3(x, 1.3, z))])

func _bench(b: LowPoly, x: float, z: float, yaw: float) -> void:       # its seat faces +z turned by yaw
	var bs := Basis(Vector3.UP, yaw); var o := Vector3(x, .08, z); var wood := Color("a8713f"); var iron := Color("3d4148")
	b.box(m_flat, o + Vector3(0, .45, 0), Vector3(1.9, .09, .5), wood, yaw, false, 0.0, 0)
	b.box(m_flat, o + bs * Vector3(0, .8, -.27), Vector3(1.9, .4, .07), wood, yaw, false, 0.0, 0)
	for s: float in [-.75, .75]: b.box(m_flat, o + bs * Vector3(s, .22, 0), Vector3(.09, .44, .45), iron, yaw)
	b.shape_box(o + Vector3(0, .3, 0), Vector3(1.9, .6, .6), yaw)

func _lamp(b: LowPoly, x: float, z: float) -> void:
	b.cyl(m_flat, Vector3(x, 0, z), .09, .06, 4.0, 5, Color("2f3b3a"), true, false)
	b.box(m_lit, Vector3(x, 4.15, z), Vector3(.42, .5, .42), Color("efe6cf"), 0.0, false, 0.0, 0)
	b.cyl(m_flat, Vector3(x, 4.4, z), .36, .08, .22, 5, Color("2f3b3a"))

func _walk() -> void:
	var b := LowPoly.new()
	# redwoods: along the river front, the street and the back of the Ziggurat (its photo's row of trees)
	for z: float in [-88.0, -79.5, -71.0, -62.5, -41.5]: _redwood(b, -244.4 + _rng.randf_range(-.4, .4), z, _rng.randf_range(8.0, 11.0))
	for z: float in [-89.0, -79.0, -69.0, -59.0, -49.0, -39.0]: _redwood(b, -308.4, z, _rng.randf_range(8.0, 11.5))
	for x: float in [-303.0, -299.5]: _redwood(b, x, -36.5, _rng.randf_range(8.0, 10.5))
	for z: float in [-29.0, -20.0, -11.0]: _redwood(b, -302.0, z, _rng.randf_range(7.5, 10.0))
	for z: float in [-104.0, -113.0, -121.0]: _redwood(b, -308.4, z, _rng.randf_range(8.0, 10.0))
	# the riverside walk: trees on the land side, benches that look at the water, lamps
	for z: float in [-118.0, -111.0, -104.0, -34.0, -14.5]: _round_tree(b, -242.6, z)
	for z: float in [-114.5, -100.5, -84.0, -75.0, -66.5, -37.5, -20.0]: _bench(b, -240.6, z, PI * .5)
	for z: float in [-121.0, -107.5, -93.0, -79.5, -66.0 + 4.0, -45.0, -31.0, -13.0]: _lamp(b, -235.8, z)
	# the square: planters with round trees, benches, lamps (QUEST_SPOT and the way in stay open)
	for p: Vector2 in [Vector2(-292, -31), Vector2(-292, -22), Vector2(-249, -34), Vector2(-276, -11.5)]:
		b.box(m_conc, Vector3(p.x, .35, p.y), Vector3(2.6, .7, 2.6), SAND_D, 0.0, true, .17); _round_tree(b, p.x, p.y)
	for p: Vector2 in [Vector2(-288.5, -31), Vector2(-288.5, -22)]: _bench(b, p.x, p.y, PI * .5)
	for p: Vector2 in [Vector2(-286, -35), Vector2(-268, -35), Vector2(-295, -8.0), Vector2(-262, -8.0)]: _lamp(b, p.x, p.y)
	for z: float in [-32.0, -52.0, -72.0, -92.0]: _lamp(b, -321.2, z)
	var mi := b.commit(world, "SacWalk"); mi.visibility_range_end = 320.0

# the staff door, its sign, his bike and his coffee
func _kaan() -> void:
	var b := LowPoly.new()
	b.box(m_flat, Vector3(-248.05, 1.2, -50), Vector3(.5, 2.4, 1.9), Color("5c5348")); b.box(m_lit, Vector3(-247.85, 1.1, -50), Vector3(.2, 2.1, 1.3), Color("7f9ea4"))
	b.box(m_flat, Vector3(-247.7, 1.1, -49.5), Vector3(.12, .3, .06), Color("e8e0cc"))
	b.box(m_flat, Vector3(-247.2, 2.5, -50), Vector3(1.7, .12, 2.6), Color("c05a3c"), 0.0, false, 0.0, 0)
	b.shape_box(Vector3(-248.05, 1.2, -50), Vector3(.6, 2.4, 1.9))
	# a little café table with his cup (and the plate he forgot)
	b.cyl(m_flat, Vector3(-246.9, .07, -52.4), .05, .05, .8, 5, Color("3d4148")); b.cyl(m_flat, Vector3(-246.9, .87, -52.4), .42, .42, .05, 8, Color("e9e2d2"))
	b.cyl(m_flat, Vector3(-246.8, .92, -52.3), .15, .15, .02, 7, Color.WHITE); b.cyl(m_flat, Vector3(-246.8, .94, -52.3), .07, .09, .13, 7, Color("d8503c"), false, true, Color("4a2c1a"))
	b.cyl(m_flat, Vector3(-247.05, .92, -52.6), .13, .13, .02, 7, Color("bcd3dc"))
	b.shape_box(Vector3(-246.9, .5, -52.4), Vector3(.7, 1.0, .7))
	var mi := b.commit(world, "KaanDoor"); mi.visibility_range_end = 150.0
	_sign("KAAN'IN OFİSİ · KAAN'S OFFICE", Vector3(-247.93, 2.75, -50), PI * .5, 4.6, {"px": 16, "bold": true, "fg": Color("fff4dc"), "bg": Color("2d4f6b"), "thick": .08, "night": true})
	var bike: Node3D = load("res://assets/bike/bike.glb").instantiate(); bike.name = "KaanBike"
	Tint.apply(bike); BikeLook.fix_bars(bike); world.add_child(bike)
	for n in bike.find_children("*", "MeshInstance3D", true, false):           # hers is pink, his is blue
		for k in (n as MeshInstance3D).mesh.get_surface_count():
			var bm := (n as MeshInstance3D).get_active_material(k) as BaseMaterial3D
			if bm and bm.albedo_color.s > .25 and bm.albedo_color.v > .3 and (bm.albedo_color.h > .8 or bm.albedo_color.h < .04):
				var c := bm.duplicate() as BaseMaterial3D; c.albedo_color = Color("3b7fc4"); c.emission_enabled = false; (n as MeshInstance3D).set_surface_override_material(k, c)
	bike.position = Vector3(-246.6, .08, -46.4); bike.rotation = Vector3(0, .12, .09)
	for n in bike.find_children("*", "GeometryInstance3D", true, false): (n as GeometryInstance3D).visibility_range_end = 90.0
	var sb := StaticBody3D.new(); var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(.6, 1.2, 1.9); cs.shape = bx
	sb.position = Vector3(-246.6, .65, -46.4); sb.add_child(cs); world.add_child(sb)

# ---------------------------------------------------------------- 9.8.1 AĞAÇ EV KAFE · the Tree House Cafe
func _treecafe() -> void:
	var b := LowPoly.new(); var f := m_flat
	var bark := Color("7a5a40"); var wood := Color("b07a48"); var dark := Color("6e4a2e"); var plank := Color("c8935a")
	var T := Vector3(TREE.x, 0, TREE.y)
	# the tree: a fat trunk with roots, four big branches, a crown in three greens (high enough to stand under on the deck)
	b.cyl(f, T, 1.55, 1.05, 12.0, 9, bark, true, false)
	for k in 5:
		var a := TAU * k / 5.0 + .4; var d := Vector3(cos(a), 0, sin(a))
		b.beam(f, T + d * 1.1 + Vector3.UP * 1.0, T + d * 2.6 + Vector3.UP * .05, .5, .35, bark.darkened(.1))
	var crown := [[Vector3(0, 9.4, 0), 6.4, 3.2], [Vector3(-3.0, 10.6, -2.2), 4.0, 3.0], [Vector3(3.0, 10.4, 2.0), 4.2, 3.0], [Vector3(2.4, 11.2, -3.0), 3.6, 2.6], [Vector3(-2.6, 11.0, 2.8), 3.8, 2.6], [Vector3(0, 12.6, 0), 4.6, 3.4]]
	var greens := [Color("4f7f3a"), Color("5e8f42"), Color("6c9a48"), Color("57873e")]
	for i in crown.size():
		var q: Array = crown[i]; var g: Color = greens[i % greens.size()]; var o: Vector3 = T + q[0]; var r: float = q[1]; var h: float = q[2]
		if i < 5:
			var a := TAU * i / 5.0; b.beam(f, T + Vector3.UP * 7.0, o + Vector3(cos(a) * .5, -.4, sin(a) * .5), .45, .4, bark)
		b.cyl(f, o, r * .62, r, h * .45, 9, g.darkened(.12), false, false)
		b.cyl(f, o + Vector3.UP * h * .45, r, r * .45, h * .55, 9, g, false, true, g.lightened(.08))
	# the deck: planks on four posts and the trunk, a rail round it (open where the stairs come up)
	var dc := DECK.get_center()
	b.box(f, Vector3(dc.x, DY - .15, dc.y), Vector3(DECK.size.x, .3, DECK.size.y), plank, 0.0, true, 0.0, 0)
	for k in 5: b.box(f, Vector3(dc.x, DY - .32, DECK.position.y + 1.0 + k * 2.0), Vector3(DECK.size.x, .06, .06), dark)       # board lines underneath
	for k in 9: b.box(f, Vector3(DECK.position.x + 1.0 + k * 1.0, DY + .012, dc.y), Vector3(.05, .01, DECK.size.y - .1), plank.darkened(.25), 0.0, false, 0.0, 0)
	for p: Vector2 in [DECK.position + Vector2(.3, .3), Vector2(DECK.end.x - .3, DECK.position.y + .3), Vector2(DECK.position.x + .3, DECK.end.y - .3), DECK.end - Vector2(.3, .3)]:
		b.cyl(f, Vector3(p.x, 0, p.y), .2, .18, DY - .3, 6, dark, true, false)
		b.beam(f, Vector3(p.x, DY - 1.4, p.y), Vector3(lerpf(p.x, dc.x, .45), DY - .32, lerpf(p.y, dc.y, .45)), .14, .14, dark)
	var rails := [[Vector2(DECK.position.x, DECK.position.y), Vector2(DECK.end.x, DECK.position.y)], [Vector2(DECK.position.x, DECK.end.y), Vector2(DECK.end.x, DECK.end.y)],
		[Vector2(DECK.position.x, DECK.position.y), Vector2(DECK.position.x, DECK.end.y)], [Vector2(DECK.end.x, DECK.position.y), Vector2(DECK.end.x, STAIR.position.y - 2.0)]]
	for r in rails:
		var a: Vector2 = r[0]; var e: Vector2 = r[1]; var n := int(ceil(a.distance_to(e) / 1.25))
		b.beam(f, Vector3(a.x, DY + 1.0, a.y), Vector3(e.x, DY + 1.0, e.y), .12, .1, wood)
		b.beam(f, Vector3(a.x, DY + .5, a.y), Vector3(e.x, DY + .5, e.y), .07, .07, wood)
		for k in n + 1:
			var p := a.lerp(e, float(k) / n); b.box(f, Vector3(p.x, DY + .5, p.y), Vector3(.1, 1.0, .1), dark)
			if k < n:                                                                                                       # a string of warm bulbs on the rail
				var q := a.lerp(e, (k + .5) / n); b.box(m_lit, Vector3(q.x, DY + 1.12, q.y), Vector3(.13, .13, .13), Color("ffd27a"))
		var mid := (a + e) * .5
		b.shape_box(Vector3(mid.x, DY + .6, mid.y), Vector3(maxf(absf(e.x - a.x), .2), 1.2, maxf(absf(e.y - a.y), .2)))
	# the landing and the stairs down to the street side
	var land := Rect2(STAIR.position.x, STAIR.position.y - 2.0, STAIR.size.x, 2.0)
	b.box(f, Vector3(land.get_center().x, DY - .15, land.get_center().y), Vector3(land.size.x, .3, land.size.y), plank, 0.0, true, 0.0, 0)
	b.cyl(f, Vector3(land.end.x - .2, 0, land.position.y + .2), .16, .14, DY - .3, 6, dark, true, false)
	b.beam(f, Vector3(land.end.x, DY + 1.0, land.position.y), Vector3(land.end.x, DY + 1.0, land.end.y), .1, .1, wood)
	b.beam(f, Vector3(land.position.x, DY + 1.0, land.position.y), Vector3(land.end.x, DY + 1.0, land.position.y), .1, .1, wood)
	b.shape_box(Vector3(land.end.x, DY + .6, land.get_center().y), Vector3(.2, 1.2, land.size.y)); b.shape_box(Vector3(land.get_center().x, DY + .6, land.position.y), Vector3(land.size.x, 1.2, .2))
	var steps := 12
	for k in steps:
		var z0 := STAIR.end.y - STAIR.size.y * float(k) / steps; var y := DY * float(k + 1) / steps
		b.box(f, Vector3(STAIR.get_center().x, y - .09, z0 - STAIR.size.y / steps * .5), Vector3(STAIR.size.x, .18, STAIR.size.y / steps + .02), plank if k % 2 else plank.darkened(.06), 0.0, false, 0.0, 0)
	for x: float in [STAIR.position.x + .05, STAIR.end.x - .05]:
		b.beam(f, Vector3(x, 0, STAIR.end.y), Vector3(x, DY, STAIR.position.y), .12, .26, dark)
		b.beam(f, Vector3(x, 1.0, STAIR.end.y), Vector3(x, DY + 1.0, STAIR.position.y), .08, .08, wood)
		b.box(f, Vector3(x, .5, STAIR.end.y - .05), Vector3(.1, 1.0, .1), dark)
	var ramp := ConvexPolygonShape3D.new(); var rp := PackedVector3Array()
	for x: float in [STAIR.position.x, STAIR.end.x]: rp.append_array([Vector3(x, 0, STAIR.end.y + .3), Vector3(x, DY, STAIR.position.y), Vector3(x, 0, STAIR.position.y)])
	ramp.points = rp; b._shapes.append([ramp, Transform3D()])
	# seats: two tables up on the deck, two on the grass, stools round them
	for t: Vector2 in [Vector2(-333.6, -23.4), Vector2(-327.6, -23.6), Vector2(-333.6, -17.6), Vector2(-333.2, -12.2), Vector2(-328.6, -11.8)]:
		var y0 := DY if DECK.has_point(t) else .03
		b.cyl(f, Vector3(t.x, y0, t.y), .07, .07, .75, 5, Color("3d4148"), false, false)
		b.cyl(f, Vector3(t.x, y0 + .75, t.y), .55, .55, .06, 8, Color("efe6d2"))
		b.cyl(f, Vector3(t.x + .12, y0 + .81, t.y), .07, .09, .12, 7, Color("f4efe6"), false, true, Color("4a2c1a"))       # a cup
		b.shape_box(Vector3(t.x, y0 + .4, t.y), Vector3(.9, .8, .9))
		for k in 3:
			var a := TAU * k / 3.0 + .5; var sp := t + Vector2(cos(a), sin(a)) * 1.0
			b.cyl(f, Vector3(sp.x, y0, sp.y), .2, .2, .46, 6, wood, false, true, plank)
	# hanging lanterns under the crown, a lamp by the stairs
	for k in 6:
		var a := TAU * k / 6.0 + .3; var p := T + Vector3(cos(a), 0, sin(a)) * 4.2
		b.beam(f, p + Vector3.UP * 7.6, p + Vector3.UP * 6.5, .03, .03, Color("2f3b3a"))
		b.box(m_lit, p + Vector3.UP * 6.3, Vector3(.34, .42, .34), Color("ffc46a"))
	_lamp(b, -323.0, -9.6)
	# the counter: a little wooden hut facing the street, a striped awning, the coffee machine and a menu board
	var kc := KIOSK.get_center()
	b.box(f, Vector3(KIOSK.position.x + .75, 1.3, kc.y), Vector3(1.5, 2.6, KIOSK.size.y), wood, 0.0, true, 0.0, 0)                  # the back room; she stands between it and the counter
	for z: float in [KIOSK.position.y + .06, KIOSK.end.y - .06]: b.box(f, Vector3(kc.x, 1.3, z), Vector3(KIOSK.size.x, 2.6, .12), wood, 0.0, true, 0.0, 0)
	b.box(f, Vector3(kc.x, .02, kc.y), Vector3(KIOSK.size.x - .2, .04, KIOSK.size.y - .2), dark)
	b.box(f, Vector3(KIOSK.end.x - .15, .55, kc.y), Vector3(.3, 1.1, KIOSK.size.y), dark, 0.0, true, 0.0, 0)
	b.box(f, Vector3(KIOSK.end.x - .1, 1.13, kc.y), Vector3(.5, .07, KIOSK.size.y + .1), Color("efe6d2"))
	b.box(f, Vector3(kc.x, 2.68, kc.y), Vector3(KIOSK.size.x + .2, .16, KIOSK.size.y + .3), dark, 0.0, false, 0.0, 0)
	for k in 6:
		var z := KIOSK.position.y + (k + .5) * KIOSK.size.y / 6.0
		b.quad(f, Vector3(KIOSK.end.x - .5, 2.62, z - KIOSK.size.y / 12.0), Vector3(KIOSK.end.x - .5, 2.62, z + KIOSK.size.y / 12.0), Vector3(KIOSK.end.x + .9, 2.0, z + KIOSK.size.y / 12.0), Vector3(KIOSK.end.x + .9, 2.0, z - KIOSK.size.y / 12.0), Vector3(.4, 1, 0).normalized(), Color("2f8a5e") if k % 2 else Color("f4ead6"))
	b.box(f, Vector3(KIOSK.end.x - .25, 1.45, kc.y - .9), Vector3(.4, .55, .45), Color("3d4148")); b.box(m_lit, Vector3(KIOSK.end.x - .04, 1.5, kc.y - .9), Vector3(.04, .12, .2), Color("ff8a5c"))
	for k in 3: b.cyl(f, Vector3(KIOSK.end.x - .15, 1.17, kc.y + .3 + k * .28), .06, .08, .12, 7, Color("f4efe6"), false, true, Color("4a2c1a"))
	b.box(m_lit, Vector3(kc.x + .3, 2.57, kc.y), Vector3(.9, .05, KIOSK.size.y - .5), Color("ffe6b0"), 0.0, false, 0.0, 0)
	var mi := b.commit(world, "TreeCafe"); mi.visibility_range_end = 260.0
	_sign("AĞAÇ EV KAFE · TREE HOUSE CAFE", Vector3(KIOSK.end.x - .1, 2.95, kc.y), PI * .5, 3.8, {"px": 16, "bold": true, "fg": Color("fff4dc"), "bg": Color("2f6a3e"), "thick": .08, "night": true})
	_sign("KAHVE %d₺" % COFFEE_P, Vector3(KIOSK.end.x + .02, .45, kc.y), PI * .5, 1.3, {"px": 14, "bold": true, "fg": Color("3a2a1a"), "bg": Color("fff3c8")})
	_sign("AĞAÇ EV KAFE", Vector3(DECK.end.x + .06, DY + 1.45, DECK.get_center().y + 1.5), PI * .5, 3.0, {"px": 16, "bold": true, "fg": Color("ffe6b0"), "bg": Color("3a2a1a"), "thick": .06, "night": true})
	_cafe_light = OmniLight3D.new(); _cafe_light.position = Vector3(TREE.x, DY + 2.6, TREE.y); _cafe_light.omni_range = 11.0
	_cafe_light.light_color = Color("ffc27a"); _cafe_light.shadow_enabled = false; _cafe_light.visible = false; world.add_child(_cafe_light)
	var dot := Node3D.new(); dot.name = "TreeCafeDot"; dot.position = Vector3(TREE.x, 0, TREE.y); dot.add_to_group("minimap")
	dot.set_meta("mm_color", Color("c8935a")); dot.set_meta("mm_size", 5.0); world.add_child(dot)
	_barista.call_deferred()

func _barista() -> void:
	var p := world.get_node_or_null("Torii") as Node3D
	if p == null: return
	var n := Npc.new(); world.add_child(n); n.setup("female", "res://assets/npc/female_2.png", 1.0, p, 27)
	n.position = Vector3(KIOSK.end.x - .75, .05, KIOSK.get_center().y + .3); n.base_y = .05; n.rotation.y = PI * .5

func _near_cafe(p: Node3D) -> bool:
	return p != null and Vector2(p.global_position.x, p.global_position.z).distance_to(CAFE_SPOT) < 2.4 and absf(p.global_position.y) < 2.0

func _cafe_order(p: Node3D) -> void:
	var right: Array = ORDERS[_order % ORDERS.size()]; _order += 1
	var w := WRONG.duplicate(); w.shuffle(); var opts := [right, w[0], w[1]]; opts.shuffle()
	var labels := opts.map(func(o): return "%s  [i](%s)[/i]" % [o[0], o[1]]); _right_i = opts.find(right)
	hud.choose("☕ AĞAÇ EV KAFE · Barista Elif", "Hoş geldiniz! Ne alırsınız? [i](Welcome! What would you like?)[/i]\nOrder a coffee in Turkish (%d₺):" % COFFEE_P, labels, func(i: int):
		if i < 0 or i >= opts.size(): return
		var o: Array = opts[i]
		if o != right:
			Shops.sfx("no"); hud.say("☕ Barista Elif", [o[2], "Try again: [b]Bir kahve, lütfen.[/b] [i](One coffee, please.)[/i]"]); return
		if Shops.lira() < COFFEE_P:
			Shops.sfx("no"); hud.say("☕ Barista Elif", ["Kırk lira, lütfen... [i](Forty lira, please...)[/i]", "Paran yok mu? Sorun değil, sonra gel! [i](No money? No problem, come back later!)[/i] Monsters drop ₺ coins."]); return
		if not Shops.add_food("kahve", 1):
			Shops.sfx("no"); hud.toast("🎒 Your backpack is full — eat something first ([b]H[/b]).", 3.5, true); return
		Shops.add_lira(-COFFEE_P); Shops.sfx("coin")
		hud.say("☕ Barista Elif", ["Buyurun, bir kahve! Kırk lira. [i](Here you are, one coffee! Forty lira.)[/i]", "Teşekkür ederim! — Afiyet olsun! [i](Thank you! — Enjoy!)[/i]",
			"☕ Türk kahvesi is in your backpack: drink it from the bag ([b]I[/b]) or with [b]H[/b]. It heals a little and gives you a [b]caffeine rush[/b]: faster attacks for a while."],
			func(): Shops.teach("kahve"))
		SaveBridge.write())

# ---------------------------------------------------------------- E: ring Kaan at work
func _near(p: Node3D) -> bool:
	if Quests.me and is_instance_valid(Quests.me.kaan_out): return false       # 9.4: he is standing right here
	return p != null and Vector2(p.global_position.x, p.global_position.z).distance_to(KDOOR) < 2.2 and absf(p.global_position.y) < 2.0

func prompt(p: Node3D) -> String:
	if p == null or bool(p.get("dead")) or bool(p.get("on_bike")): return ""
	if _near_cafe(p): return "E: AĞAÇ EV KAFE ☕ — order a coffee (%d₺)" % COFFEE_P
	if not _near(p): return ""
	return "E: KAAN'IN OFİSİ 📞 — ring Kaan at work"

func try_interact(p: Node3D) -> bool:
	if _near_cafe(p) and not Overlay.any() and not bool(p.get("dead")) and not bool(p.get("on_bike")):
		Shops.tip("treecafe", "☕ AĞAÇ EV KAFE · TREE HOUSE CAFE", ["Order at the counter [b]in Turkish[/b]: pick the right sentence, like [b]Bir kahve, lütfen.[/b] (One coffee, please.) A wrong one just gets a funny answer, try again.",
			"A coffee costs %d₺ and goes in your backpack. Drink it with [b]H[/b] or from the bag ([b]I[/b]): a little healing and a ☕ caffeine rush." % COFFEE_P,
			"Climb the stairs: there are tables up on the deck in the tree, and it lights up at night. (They say the tree is older than the city. Elif's grandmother wouldn't let them cut it down, so she built her cafe round it.)"])
		_cafe_order(p); return true
	if not _near(p) or Overlay.any() or bool(p.get("dead")) or bool(p.get("on_bike")): return false
	var late := SkyCycle.me != null and SkyCycle.me.night
	var L: Array
	if late: _nline = (_nline + 1) % NIGHT_LINES.size(); L = NIGHT_LINES[_nline]
	else: _line = (_line + 1) % LINES.size(); L = LINES[_line]
	hud.say("📞 KAAN ❤ (%s)" % ("ev" if late else "ofis"), L, func():
		if Sehir.me and not Sehir.teach("ofis", Vector3(KDOOR.x, 1, KDOOR.y)): Sehir.teach("is", Vector3(KDOOR.x, 1, KDOOR.y)))
	return true

func _exit_tree() -> void: me = null
