# ESKİ ŞEHİR (9.3): Old Sacramento + the riverboat TORİİ SULTAN. Layout: godot/CITY_KIT.md "Sacramento".
# Real spot: the east bank, immediately north of Tower Bridge. Front Street (cobbles, x -193..-184) runs north between a
# row of 1850s storefronts (x -181..-167, fronts on both sides, covered wooden boardwalks) and the river: rails with a
# little steam engine, the railroad museum + water tower on the next block, a plank promenade on the bank, and a white
# sternwheeler like the Delta King moored at it: gangway at z -62.8, four decks, every one reached by the front stairs.
# One node, meshes merged per place; materials + helpers borrowed from Sacramento / Kongre. Matte, windows glow at night.
class_name EskiSehir
extends Node

const HUB := preload("res://scripts/life/life_hub.gd")
const LOOK := preload("res://scripts/life/life_look.gd")
const PERSON := preload("res://scripts/life/life_person.gd")

static var me: EskiSehir

const ROW := Rect2(-181.4, -75.0, 13.8, 27.4)                # the storefronts (x, z); the alley is cut out of it
const ALLEY := Rect2(-184.2, -64.2, 19.3, 2.6)
const SHED := Rect2(-192.2, -97.4, 18.6, 11.8)               # the railroad museum
const X := -211.2                                            # the ship's middle line
const HULL := Rect2(X - 6.9, -100.4, 13.8, 79.4)             # hull + paddle wheel
const D1 := 1.4; const D2 := 5.0; const D3 := 8.4; const D4 := 11.6      # the decks' heights
const GANG_Z := -62.8                                        # the gangway (and the alley) lie on this line
# for the next builders (9.x): people / E things can stand here, nothing within 1.5-2 m
const QUEST_SPOT := Vector2(-189.0, -55.0)                   # Front Street, in the open
const SPOTS := {                                             # Vector3 = where the feet are
	"street": Vector3(-189.0, .05, -55.0), "alley": Vector3(-174.5, .05, -62.9), "museum": Vector3(-182.9, .03, -83.6),
	"engine": Vector3(-192.0, .05, -92.0), "promenade": Vector3(-199.2, .22, -44.0), "gangway": Vector3(-193.8, .16, -62.8),
	"bow": Vector3(X, D1, -94.0), "terrace": Vector3(X + 3.6, D2, -79.5), "deck3": Vector3(X - 3.2, D3, -73.5), "pilothouse": Vector3(X, D4, -68.4)}
# keep-clear (CityMap), minimap blocks [x, z, half w, half d]
const KEEP := [Rect2(-193.2, -75.8, 28.9, 31.5), Rect2(-193.2, -98.6, 28.9, 14.2), Rect2(-202.5, -104, 9.6, 93), Rect2(-221, -104, 20, 85)]
const BLOCKS := [[-174.5, -54.6, 6.9, 7.0], [-174.5, -69.6, 6.9, 5.4], [-182.9, -91.5, 9.3, 5.9], [X, -62.0, 6.4, 37.0]]

const BRICK := Color("b2573f"); const CREAM := Color("f0e2b4"); const WOOD := Color("9a6b43"); const PLANK := Color("b98d5f")
const WHITE := Color("f8f4ea"); const RED := Color("b8322c"); const IRON := Color("2b2d33"); const GREEN := Color("2f6b58")

var s: Sacramento
var world: Node3D
var hud: Hud
var _rng := RandomNumberGenerator.new()
var _wheel: MeshInstance3D
var _lights: Array[OmniLight3D] = []
var _horses: Array = []                                      # [head node, tail node, phase]
var _walkers: Array = []
var _t := 0.0
var _dip := 0.0
var _plates: Array = []
var _mine: Array = []                                        # (dev: fps with and without)
var m_brick: StandardMaterial3D; var m_side: StandardMaterial3D; var m_plank: StandardMaterial3D; var m_cob: StandardMaterial3D
var m_rail: StandardMaterial3D; var m_cab: StandardMaterial3D; var m_shed: StandardMaterial3D; var m_bulb: StandardMaterial3D
var m: StandardMaterial3D                                    # flat vertex colour

func _init() -> void: me = self
func _exit_tree() -> void: me = null

# ---------------------------------------------------------------- what other systems ask
# CityFix: the four baked palms on this stretch of the bank go (the rails and the trees of the street stand there)
static func jobs(fix: CityFix) -> void:
	fix._job(AABB(Vector3(-202, -.1, -84), Vector3(14, 20, 40)), [], func(_n, a, b, c): return maxf(a.y, maxf(b.y, c.y)) > .22)
static func inside(x: float, z: float) -> bool:
	var p := Vector2(x, z)
	return (ROW.has_point(p) and not ALLEY.has_point(p)) or SHED.has_point(p)
# 41_victorian's quiet lots on our two blocks: still counted (so no other house in town moves), never built
static func on_lot(p: Vector2) -> bool: return p.x < -164.0 and p.x > -193.0 and p.y < -44.5 and p.y > -95.5

# ---------------------------------------------------------------- build
func setup(w: Node3D, sac: Sacramento, h: Hud) -> void:
	world = w; s = sac; hud = h; _rng.seed = 93
	if "--noold" in OS.get_cmdline_user_args(): return        # dev: without all this (fps baseline)
	if s.m_flat == null: s._materials()
	m = s.m_flat
	var n0 := world.get_child_count()
	_shore(); _materials(); _ground(); _row(); _museum(); _engine(); _street(); _ship(); _signs(); _people()
	for k in range(n0, world.get_child_count()): _mine.append(world.get_child(k))
	if Sehir.me:
		for q in [[Vector3(-183, 1, -50.9), "sekerci"], [Vector3(-183, 1, -57.9), "bakkal"], [Vector3(-183, 1, -67), "meyhane"], [Vector3(-183, 1, -72.4), "fotografci"],
				[Vector3(-193, 1, -88), "tren"], [Vector3(-188, 1, -47.2), "at"], [Vector3(-184.8, 1, -61.2), "fici"], [Vector3(-183, 1, -84.8), "muze"],
				[Vector3(-197, 1, -60.6), "gemi"], [Vector3(-199.5, 1, -30), "iskele"], [Vector3(X, D1 + 1, -94), "guverte"], [Vector3(X, D4 + 1, -69), "kaptan"]]:
			Sehir.spot(q[0], q[1], "", "meet")
	s._glow = -1.0; s._glow_tick()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cfold="): _dev_shots(a.substr(8))     # dev: views -> DIR/old_*.png
		if a.begins_with("--cfoldwalk"): _dev_walk(a.substr(12) if a.length() > 12 else "")

# 7.2's river stops her at x -194, in front of the bank; along Old Sacramento it now starts at the promenade's edge
func _shore() -> void:
	var W: Array = get_parent().get("water_rects")
	for k in W.size():
		var r: Array = W[k]
		if r[0] < X and r[1] > -201.0 and r[1] < -190.0 and r[2] < -104.0 and r[3] > -11.0:
			W[k] = [r[0], -201.25, -101.0, -11.5, r[4]]; W.append([r[0], r[1], r[2], -101.0, r[4]]); W.append([r[0], r[1], -11.5, r[3], r[4]]); return

func _materials() -> void:
	var i := Sacramento._img(32, 32, Color.WHITE)            # bricks (tinted by the vertex colour), 2 m a side
	for y in 8:
		i.fill_rect(Rect2i(0, y * 4 + 3, 32, 1), Color("cfc6c0"))
		for x in 4: i.fill_rect(Rect2i(x * 8 + (4 if y % 2 else 0), y * 4, 1, 3), Color("d6cec8"))
	m_brick = s._mat(i)
	i = Sacramento._img(16, 16, Color.WHITE)                  # clapboard
	for y in 4: i.fill_rect(Rect2i(0, y * 4 + 3, 16, 1), Color("cdc8bf"))
	m_side = s._mat(i)
	i = Sacramento._img(32, 32, Color.WHITE)                  # planks: 8 boards over 1.6 m, joints here and there
	for x in 8:
		i.fill_rect(Rect2i(x * 4, 0, 4, 32), [Color.WHITE, Color("f1ece6"), Color("e8e1d8")][(x * 5) % 3]); i.fill_rect(Rect2i(x * 4, 0, 1, 32), Color("b9aea2"))
		i.fill_rect(Rect2i(x * 4, (x * 13) % 32, 4, 1), Color("b9aea2"))
	m_plank = s._mat(i)
	i = Sacramento._img(32, 32, Color("8d8a88"))              # cobbles
	for y in 8:
		for x in 5:
			var xx := x * 7 + (3 if y % 2 else 0)
			var c: Color = [Color("b3aca6"), Color("a69f9b"), Color("bdb4aa"), Color("ada29b")][(x * 3 + y * 5) % 4]
			i.fill_rect(Rect2i(xx % 32, y * 4, 5, 3), c); if xx % 32 > 27: i.fill_rect(Rect2i(0, y * 4, xx % 32 - 27, 3), c)
	m_cob = s._mat(i)
	i = Sacramento._img(32, 32, Color(1, 1, 1, 0))            # a turned white balustrade, see-through between
	i.fill_rect(Rect2i(0, 0, 32, 4), Color.WHITE); i.fill_rect(Rect2i(0, 27, 32, 3), Color("e6e0d2"))
	for k in 4:
		i.fill_rect(Rect2i(k * 8 + 2, 4, 3, 23), Color("f1ecdf")); i.fill_rect(Rect2i(k * 8 + 1, 12, 5, 7), Color("fbf8ef"))
	m_rail = LowPoly.tex_mat(ImageTexture.create_from_image(i), true, true)
	m_rail.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m_rail.alpha_scissor_threshold = .4
	m_rail.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX; m_rail.metallic_specular = 0.0
	# the ship's cabins: white boards, window, window, red door, window (10 m)
	i = Sacramento._img(128, 44, Color("fbf8f0")); var e := Sacramento._img(128, 44, Color("5a4c3c"))
	for y in 11: i.fill_rect(Rect2i(0, y * 4 + 3, 128, 1), Color("e9e4d8"))
	for k in 4:
		var x := k * 32
		if k == 2:
			i.fill_rect(Rect2i(x + 8, 10, 16, 34), Color("d9d2c2")); i.fill_rect(Rect2i(x + 10, 12, 12, 32), Color("9c3a2e"))
			i.fill_rect(Rect2i(x + 12, 15, 8, 10), Color("6f8794")); e.fill_rect(Rect2i(x + 12, 15, 8, 10), Color("ffc766"))
		else:
			i.fill_rect(Rect2i(x + 7, 12, 18, 18), Color("cfc7b5")); s_pane(i, e, x + 9, 14, 14, 14, Color("ffc766"))
	m_cab = s._mat(i, e, 1.0)
	# the railroad museum: brick bays with tall arched windows (4 m a bay)
	i = Sacramento._img(64, 88, BRICK); _bricks(i, BRICK, 0, 88); e = Sacramento._img(64, 88, Color.BLACK)
	Kongre._arch(i, 14, 18, 36, 70, Color("e3d3bb")); Kongre._arch(i, 18, 22, 28, 60, Color("5f7480"))
	for y: int in [34, 48, 62]: i.fill_rect(Rect2i(18, y, 28, 2), Color("f0e6d2"))
	for x: int in [26, 36]: i.fill_rect(Rect2i(x, 26, 2, 56), Color("f0e6d2"))
	Kongre._arch(e, 18, 22, 28, 60, Color("d89a4a"))
	i.fill_rect(Rect2i(0, 0, 64, 3), Color("e3d3bb")); i.fill_rect(Rect2i(0, 0, 4, 88), BRICK.darkened(.16))
	m_shed = s._mat(i, e, .8)
	i = Sacramento._img(8, 8, Color.WHITE); e = Sacramento._img(8, 8, Color("ffc25e"))
	m_bulb = s._mat(i, e, 1.5)

func s_pane(i: Image, e: Image, x: int, y: int, w: int, h: int, lit: Color) -> void:
	i.fill_rect(Rect2i(x, y, w, h), Color("6f8794")); i.fill_rect(Rect2i(x, y, w, h / 3), Color("566c79"))
	e.fill_rect(Rect2i(x, y, w, h), lit)
	i.fill_rect(Rect2i(x + w / 2, y, 1, h), Color("f4efe2")); i.fill_rect(Rect2i(x, y + h / 2, w, 1), Color("f4efe2"))

func _bricks(i: Image, c: Color, y0: int, y1: int) -> void:
	for y in range(y0, y1, 4):
		i.fill_rect(Rect2i(0, y + 3, i.get_width(), 1), c.lightened(.16))
		for x in range(4 if (y / 4) % 2 else 0, i.get_width(), 8): i.fill_rect(Rect2i(x, y, 1, 3), c.lightened(.12))

# one storefront, painted: 4 bays wide, the shop floor (64 px) with 0-2 floors over it (56 px each)
func _front(d: Dictionary) -> Array:
	var up := int(d["up"]); var H := 64 + 56 * up; var c: Color = d["col"]; var tr: Color = d["trim"]; var fr: Color = d["frame"]
	var i := Sacramento._img(128, H, c); var e := Sacramento._img(128, H, c.darkened(.8))      # (a faint wash, so the fronts still read at night)
	if d["brick"]: _bricks(i, c, 0, H)
	else:
		for y in range(3, H, 4): i.fill_rect(Rect2i(0, y, 128, 1), c.darkened(.09))
	for f in up:
		var y := f * 56
		i.fill_rect(Rect2i(0, y + 53, 128, 3), tr)
		for k in 4:
			var x := k * 32 + 9
			if d["arch"]:
				Kongre._arch(i, x - 2, y + 5, 18, 42, tr); Kongre._arch(i, x, y + 8, 14, 37, fr); Kongre._arch(i, x + 2, y + 10, 10, 34, Color("6f8794"))
				if _rng.randf() < .7: Kongre._arch(e, x + 2, y + 10, 10, 34, Color("ffc766").darkened(_rng.randf() * .25))
				i.fill_rect(Rect2i(x + 2, y + 27, 10, 2), fr); i.fill_rect(Rect2i(x - 3, y + 45, 20, 3), tr)
			else:
				i.fill_rect(Rect2i(x - 3, y + 6, 20, 4), tr); i.fill_rect(Rect2i(x - 2, y + 10, 18, 36), fr)
				var gl := Image.create(1, 1, false, Image.FORMAT_RGBA8) if _rng.randf() > .7 else e
				if gl != e: gl = Sacramento._img(128, H, Color.BLACK)
				s_pane(i, gl, x, y + 12, 14, 32, Color("ffc766").darkened(_rng.randf() * .25))
				if d.get("shutter"):
					for q: int in [x - 7, x + 16]: i.fill_rect(Rect2i(q, y + 10, 5, 36), d["shutter"])
				i.fill_rect(Rect2i(x - 4, y + 45, 22, 3), tr)
	# the shop floor: a panelled front in the frame colour, big display windows, a double door in bay 1
	var y0 := H - 64
	i.fill_rect(Rect2i(0, y0, 128, 64), fr.darkened(.12)); i.fill_rect(Rect2i(0, y0, 128, 4), tr)
	for k in 5: i.fill_rect(Rect2i(clampi(k * 32 - 2, 0, 124), y0 + 4, 4, 60), tr)
	for k in 4:
		var x := k * 32 + 4
		i.fill_rect(Rect2i(x, y0 + 8, 24, 10), Color("7d949c")); e.fill_rect(Rect2i(x, y0 + 8, 24, 10), Color("ffb85a")); i.fill_rect(Rect2i(x + 11, y0 + 8, 2, 10), fr)
		if k == int(d.get("door", 1)):
			i.fill_rect(Rect2i(x + 1, y0 + 20, 22, 44), tr)
			for q: int in [0, 11]:
				i.fill_rect(Rect2i(x + 2 + q, y0 + 21, 10, 43), d["door_col"]); i.fill_rect(Rect2i(x + 4 + q, y0 + 25, 6, 20), Color("7d949c")); e.fill_rect(Rect2i(x + 4 + q, y0 + 25, 6, 20), Color("ffc766"))
		else:
			i.fill_rect(Rect2i(x, y0 + 20, 24, 30), Color("4d5d66")); e.fill_rect(Rect2i(x, y0 + 20, 24, 30), Color("f0b058").darkened(.25))
			_goods(i, e, x, y0 + 20, str(d["kind"]))
			i.fill_rect(Rect2i(x + 2, y0 + 54, 20, 7), fr.lightened(.08))
	return [i, e]

# what stands in the display window (24 x 30 px)
func _goods(i: Image, e: Image, x: int, y: int, kind: String) -> void:
	var put := func(r: Rect2i, c: Color) -> void: i.fill_rect(r, c); e.fill_rect(r, c.darkened(.25))
	var sweets := [Color("ff6fa8"), Color("ffd34d"), Color("6fd08a"), Color("6fb7ff"), Color("ff8a4d")]
	match kind:
		"candy":
			for sh in 2:
				put.call(Rect2i(x, y + 13 + sh * 15, 24, 1), Color("e8dcc0"))
				for k in 4: put.call(Rect2i(x + 1 + k * 6, y + 5 + sh * 15, 4, 8), sweets[(k + sh * 2) % 5]); put.call(Rect2i(x + 1 + k * 6, y + 4 + sh * 15, 4, 1), Color.WHITE)
		"photo":
			for k in 2:
				for sh in 2: put.call(Rect2i(x + 2 + k * 12, y + 2 + sh * 14, 9, 12), Color("c79a3c")); put.call(Rect2i(x + 3 + k * 12, y + 3 + sh * 14, 7, 10), Color("d9c7a2")); put.call(Rect2i(x + 5 + k * 12, y + 5 + sh * 14, 3, 7), Color("6b4a32"))
		"bar":
			for k in 6: put.call(Rect2i(x + 1 + k * 4, y + 6 + k % 2, 2, 8), [Color("4f8a4a"), Color("a8642c"), Color("d8c07a")][k % 3])
			put.call(Rect2i(x, y + 14, 24, 2), Color("7a4a2c")); put.call(Rect2i(x, y + 24, 24, 6), Color("8f3a30"))
		"hat":
			for k in 2: put.call(Rect2i(x + 2 + k * 11, y + 12, 9, 2), [Color("7a4a2c"), Color("33343a")][k]); put.call(Rect2i(x + 4 + k * 11, y + 7, 5, 5), [Color("8f5a36"), Color("44454c")][k]); put.call(Rect2i(x + 6 + k * 11, y + 14, 1, 16), Color("c9a56a"))
		"book":
			for sh in 3:
				for k in 7: put.call(Rect2i(x + 1 + k * 3, y + 2 + sh * 10, 2, 7), [RED, GREEN, Color("2f4d7a"), Color("c79a3c")][(k + sh) % 4])
		_:
			for k in 3: put.call(Rect2i(x + 1 + k * 8, y + 18, 6, 12), [Color("e0cfa6"), Color("caa56a"), Color("d8c8a8")][k])
			for k in 5: put.call(Rect2i(x + 1 + k * 5, y + 6, 4, 6), [RED, Color("e0b23c"), GREEN, Color("3c6ea8"), RED][k])
			put.call(Rect2i(x, y + 12, 24, 1), Color("e8dcc0"))

# ---------------------------------------------------------------- helpers
# a railing from p to q (its foot line): balustrade texture + cap, a thin solid wall
func _rail(b: LowPoly, p: Vector3, q: Vector3, h := 1.0, solid := true) -> void:
	var d := q - p; var l := d.length(); var n := Vector3(d.z, 0, -d.x).normalized()
	b.quad(m_rail, p, q, q + Vector3.UP * h, p + Vector3.UP * h, n, Color.WHITE, Rect2(0, 0, maxf(1.0, roundf(l / 1.2)), 1))
	if solid:
		var c := (p + q) * .5 + Vector3.UP * h * .5
		b.shape_box(c, Vector3(.12, absf(d.y) + h, l), atan2(d.x, d.z))

# a drum between two points (boilers, wheels, barrels on their side)
func _drum(b: LowPoly, a: Vector3, c: Vector3, r0: float, r1: float, n: int, col: Color, caps := Color(-1, 0, 0), mt: Material = null) -> void:
	var w := (c - a).normalized(); var ref := Vector3.UP if absf(w.y) < .9 else Vector3.RIGHT
	var u := w.cross(ref).normalized(); var v := u.cross(w); var M: Material = mt if mt else m
	for k in n:
		var d0 := u * cos(TAU * k / n) + v * sin(TAU * k / n); var d1 := u * cos(TAU * (k + 1) / n) + v * sin(TAU * (k + 1) / n)
		var nn := (d0 + d1).normalized(); var cc := col * (.86 + .14 * absf(nn.y)); cc.a = 1.0
		b.quad(M, a + d0 * r0, a + d1 * r0, c + d1 * r1, c + d0 * r1, nn, cc)
		if caps.r >= 0.0: b.tri(M, c, c + d0 * r1, c + d1 * r1, w, caps); b.tri(M, a, a + d0 * r0, a + d1 * r0, -w, caps)

# stairs climbing along z from the foot to the top: treads, strings, banisters, one solid ramp
func _stairs(b: LowPoly, f: Vector3, t: Vector3, w: float, n: int, col: Color) -> void:
	for k in n:
		var u := (k + 1.0) / n; var z := lerpf(f.z, t.z, (k + .5) / n)
		b.box(m, Vector3(f.x, lerpf(f.y, t.y, u) - .06, z), Vector3(w, .12, absf(t.z - f.z) / n + .05), col, 0.0, false, 0.0, 0)
	var hull := ConvexPolygonShape3D.new(); var P := PackedVector3Array()
	for x: float in [-w * .5, w * .5]:
		var o := Vector3(x, 0, 0)
		b.beam(m, f + o + Vector3(0, .05, 0), t + o - Vector3(0, .1, 0), .08, .34, WHITE)
		_rail(b, f + o, t + o, .95)
		P.append_array([f + o, t + o, t + o + Vector3(0, -.2, 0), f + o + Vector3(0, -.2, 0)])
	hull.points = P; b._shapes.append([hull, Transform3D()])

# signs: collected while building, then all painted on one sheet = one mesh, two draw calls for the whole quarter
func _plate(text: String, at: Vector3, yaw: float, w: float, o: Dictionary) -> void:
	_plates.append({"img": Kit.text_image(text, o), "at": at, "yaw": yaw, "w": w, "o": o})

func _signs() -> void:
	var W := 8; var H := 0
	for p: Dictionary in _plates: W = maxi(W, (p["img"] as Image).get_width()); H += (p["img"] as Image).get_height()
	var i := Sacramento._img(W, H, Color.BLACK); var y := 0; var b := LowPoly.new()
	for p: Dictionary in _plates: var g: Image = p["img"]; i.blit_rect(g, Rect2i(Vector2i.ZERO, g.get_size()), Vector2i(0, y)); p["y"] = y; y += g.get_height()
	var mt := s._mat(i, i.duplicate(), .75)
	for p: Dictionary in _plates:
		var g: Image = p["img"]; var bs := Basis(Vector3.UP, p["yaw"]); var w: float = p["w"]; var h := w * g.get_height() / g.get_width(); var th := float(p["o"].get("thick", .06))
		var c: Vector3 = p["at"] + Vector3.UP * h * .5; var uv := Rect2(.5 / W, (float(p["y"]) + .5) / H, (g.get_width() - 1.0) / W, (g.get_height() - 1.0) / H)
		b.box(m, c, Vector3(w, h, th), p["o"]["bg"], p["yaw"], false, 0.0, 4 if not p["o"].get("back") else 12)
		for sd: float in ([1.0, -1.0] if p["o"].get("back") else [1.0]):
			var u := bs * Vector3(w * .5 * sd, 0, 0); var v := Vector3.UP * h * .5; var n := bs * Vector3(0, 0, sd); var o := c + n * (th * .5 + .004)
			b.quad(mt, o - u - v, o + u - v, o + u + v, o - u + v, n, Color.WHITE, uv)
	b.commit(world, "OldSigns"); _plates.clear()

# commit into its own placed node (things built round 0,0,0)
func _put(b: LowPoly, nm: String, at: Vector3, yaw := 0.0, far := 130.0) -> Node3D:
	var g := Node3D.new(); g.name = nm; g.position = at; g.rotation.y = yaw; world.add_child(g)
	var mi := b.commit(g, nm + "Mesh"); mi.visibility_range_end = far
	return g

func _barrel(b: LowPoly, p: Vector3, h := .95, solid := true) -> void:
	b.cyl(m, p, .28, .36, h * .5, 8, WOOD, false, false); b.cyl(m, p + Vector3.UP * h * .5, .36, .28, h * .5, 8, WOOD, false, true, WOOD.darkened(.2))
	for y: float in [.16, .74]: b.cyl(m, p + Vector3.UP * h * y, .345, .345, .07, 8, IRON, false, false)
	if solid: b.shape_box(p + Vector3.UP * h * .5, Vector3(.6, h, .6))

func _crate(b: LowPoly, p: Vector3, sz: float, yaw: float, top := Color(-1, 0, 0)) -> void:
	b.box(m_side, p + Vector3.UP * sz * .4, Vector3(sz, sz * .8, sz), Color("c79a64"), yaw, true, 1.0)
	if top.r >= 0.0: b.box(m, p + Vector3.UP * sz * .8, Vector3(sz * .8, .12, sz * .8), top, yaw)

func _seat(b: LowPoly, p: Vector3, yaw: float) -> void:       # a bench; its seat faces +z turned by yaw
	var bs := Basis(Vector3.UP, yaw)
	b.box(m, p + Vector3(0, .45, 0), Vector3(1.8, .08, .48), WOOD, yaw, false, 0.0, 0); b.box(m, p + bs * Vector3(0, .8, -.25), Vector3(1.8, .38, .06), WOOD, yaw, false, 0.0, 0)
	for x: float in [-.75, .75]: b.box(m, p + bs * Vector3(x, .22, 0), Vector3(.08, .44, .44), IRON, yaw)
	b.shape_box(p + Vector3(0, .3, 0), Vector3(1.8, .6, .55), yaw)

# a gas lamp: fluted iron post, crossbar, a glass lantern with a little hat
func _gas(b: LowPoly, p: Vector3) -> void:
	b.cyl(m, p, .2, .13, .5, 6, IRON, true); b.cyl(m, p + Vector3.UP * .5, .075, .055, 2.6, 6, IRON, false, false); b.box(m, p + Vector3.UP * 2.8, Vector3(.7, .05, .05), IRON)
	b.cyl(m_bulb, p + Vector3.UP * 3.1, .13, .22, .46, 6, Color("fff0cc"), false, false); b.cyl(m, p + Vector3.UP * 3.56, .28, .05, .24, 6, IRON)
	b.shape_box(p + Vector3.UP * 1.6, Vector3(.2, 3.2, .2))

func _light(p: Vector3, r: float, e: float) -> void:
	var l := OmniLight3D.new(); l.position = p; l.omni_range = r; l.light_color = Color(1, .74, .42); l.light_energy = 0.0; l.set_meta("e", e)
	l.distance_fade_enabled = true; l.distance_fade_begin = 60.0; l.distance_fade_length = 20.0; l.visible = false; world.add_child(l); _lights.append(l)

# ---------------------------------------------------------------- street, rails, promenade
func _ground() -> void:
	var b := LowPoly.new()
	s._top(b, Rect2(-193.2, -75.5, 9.0, 31.0), .055, Color.WHITE, m_cob, 2.4)                    # Front Street
	s._top(b, Rect2(-181.4, -64.2, 13.8, 2.6), .055, Color("d8cfc6"), m_cob, 2.4)                # the alley
	s._top(b, Rect2(-193.2, -98.0, 28.7, 13.4), .05, Color("cfc4b4"), m_cob, 2.4)                # the station yard
	s._top(b, Rect2(-197.6, -101.0, 4.6, 57.0), .185, Color("a89c8e"), m_cob, 1.6)               # the rails' gravel
	s._top(b, Rect2(-201.2, -101.0, 3.6, 89.0), .22, PLANK, m_plank, 1.6)                        # the promenade
	b.shape_box(Vector3(-199.4, .11, -56.5), Vector3(3.6, .22, 89.0))
	b.quad(m, Vector3(-201.2, -.5, -12), Vector3(-201.2, -.5, -101), Vector3(-201.2, .22, -101), Vector3(-201.2, .22, -12), Vector3.LEFT, WOOD.darkened(.2))
	for k in 37: b.box(m, Vector3(-195.3, .2, -45.6 - k * 1.5), Vector3(2.3, .07, .26), Color("6f5138"))
	for x: float in [-196.02, -194.58]: b.box(m, Vector3(x, .27, -72.8), Vector3(.09, .1, 56.0), Color("8d8f94"))
	b.box(m, Vector3(-195.3, .7, -44.6), Vector3(2.4, .35, .3), RED, 0.0, true); for x: float in [-196.1, -194.5]: b.box(m, Vector3(x, .45, -44.5), Vector3(.25, .9, .3), WOOD)
	# the promenade's edge: posts and a rope, open at the gangway's ramp
	var z := -12.4
	while z > -101.0:
		if absf(z - GANG_Z) > 2.0:
			b.box(m, Vector3(-201.0, .65, z), Vector3(.18, .9, .18), WOOD.darkened(.15)); b.box(m, Vector3(-201.0, 1.14, z), Vector3(.24, .08, .24), WHITE)
			if z - 3.2 > -101.0 and absf(z - 3.2 - GANG_Z) > 2.0: b.beam(m, Vector3(-201.0, .95, z), Vector3(-201.0, .82, z - 1.6), .05, .05, Color("d8c08a")); b.beam(m, Vector3(-201.0, .82, z - 1.6), Vector3(-201.0, .95, z - 3.2), .05, .05, Color("d8c08a"))
		z -= 3.2
	for zz: float in [-36.0, -90.0]: b.cyl(m, Vector3(-200.5, .2, zz), .2, .28, .6, 8, IRON, true)      # mooring bollards
	for zz: float in [-20.0, -32.0, -52.5, -74.0, -87.0]: _seat(b, Vector3(-198.2, .22, zz), -PI * .5)
	for zz: float in [-14.0, -26.0, -40.0, -56.5, -69.5, -82.0, -96.0]: _gas(b, Vector3(-197.5, .2, zz))
	for x: float in [-201.0, -199.0, -197.0, -195.0, -193.2]: b.box(m, Vector3(x, .65, -100.6), Vector3(.18, .95, .18), WOOD.darkened(.15))      # the north end
	for y: float in [.6, 1.0]: b.box(m, Vector3(-197.1, y, -100.6), Vector3(7.8, .12, .08), WOOD, 0.0, false, 0.0, 0)
	b.shape_box(Vector3(-197.1, .8, -100.6), Vector3(7.8, 1.4, .2))
	# the gate over the promenade, by the bridge
	for x: float in [-201.0, -197.4]: b.box(m, Vector3(x, 1.9, -12.8), Vector3(.26, 3.6, .26), WOOD, 0.0, true)
	b.box(m, Vector3(-199.2, 3.75, -12.8), Vector3(4.6, .2, .4), WOOD, 0.0, false, 0.0, 0)
	Kongre.me._elm(b, -193.5, -73.4); Kongre.me._elm(b, -193.5, -50.2)
	b.commit(world, "OldGround")
	_plate("ESKİ ŞEHİR · OLD SACRAMENTO", Vector3(-199.2, 2.95, -12.6), 0.0, 3.5, {"px": 16, "bold": true, "fg": Color("fff0cc"), "bg": Color("6b2f24"), "thick": .1, "back": true, "night": true, "h": .7})

# ---------------------------------------------------------------- the storefronts
func _row() -> void:
	var L := [
		{"z0": -54.2, "z1": -47.6, "up": 1, "brick": true, "arch": true, "col": BRICK, "trim": Color("efe6d2"), "frame": Color("f3ead8"), "door_col": Color("3f7f86"), "kind": "candy", "roof": "bal",
			"west": [Sehir.shop_names("sekerci")[0], "CANDY SHOP", Color("c2487a")], "east": [Sehir.shop_names("sapkaci")[0], "HATS", Color("2f4d7a")], "ek": "hat"},
		{"z0": -61.6, "z1": -54.2, "up": 1, "brick": false, "arch": true, "col": CREAM, "trim": Color("fffaea"), "frame": Color("2f8a80"), "door_col": Color("2f6f68"), "kind": "goods", "roof": "bal",
			"west": [Sehir.shop_names("bakkal")[3], "GENERAL STORE", GREEN], "east": [Sehir.shop_names("kitapci")[0], "BOOKS", GREEN], "ek": "book"},
		{"z0": -69.8, "z1": -64.2, "up": 1, "brick": false, "arch": false, "col": Color("d99a86"), "trim": Color("f6e9d6"), "frame": Color("7a4030"), "door_col": Color("a8642c"), "shutter": Color("4f6f5a"), "kind": "bar", "roof": "shed",
			"west": [Sehir.shop_names("meyhane")[2], "SALOON", Color("7a2f24")], "east": [Sehir.shop_names("berber")[2], "BARBER", Color("7a2f24")], "ek": "bar"},
		{"z0": -75.0, "z1": -69.8, "up": 2, "brick": true, "arch": false, "col": Color("8c5f58"), "trim": Color("e6ddcc"), "frame": Color("eadfc8"), "door_col": Color("5a3f7a"), "kind": "photo", "roof": "bal",
			"west": [Sehir.shop_names("fotografci")[0], "PHOTO STUDIO", Color("4a3568")], "east": [Sehir.sign("postane"), "PONY EXPRESS 1860", Color("c98a1e")], "ek": "goods"}]
	var b := LowPoly.new(); var x0 := ROW.position.x; var x1 := ROW.end.x
	# all eight fronts on one sheet (1024 x 176)
	var sheet := Sacramento._img(1024, 176, Color.BLACK); var glow := Sacramento._img(1024, 176, Color.BLACK); var uvs := []
	for k in 8:
		var d: Dictionary = L[k / 2]
		if k % 2: d = d.duplicate(); d["kind"] = d["ek"]; d["door"] = 2
		var q := _front(d); var sz: Vector2i = (q[0] as Image).get_size()
		sheet.blit_rect(q[0], Rect2i(Vector2i.ZERO, sz), Vector2i(k * 128, 0)); glow.blit_rect(q[1], Rect2i(Vector2i.ZERO, sz), Vector2i(k * 128, 0))
		uvs.append(Rect2((k * 128 + .5) / 1024.0, .003, 127.0 / 1024.0, (sz.y - 1.0) / 176.0))
	var M := s._mat(sheet, glow, 1.0); var kk := -2
	for d: Dictionary in L:
		kk += 2
		var z0: float = d["z0"]; var z1: float = d["z1"]; var zm := (z0 + z1) * .5; var w := z1 - z0; var h := 4.3 + 3.6 * int(d["up"]); var c: Color = d["col"]; var tr: Color = d["trim"]
		b.quad(M, Vector3(x0, 0, z0), Vector3(x0, 0, z1), Vector3(x0, h, z1), Vector3(x0, h, z0), Vector3.LEFT, Color.WHITE, uvs[kk])
		b.quad(M, Vector3(x1, 0, z1), Vector3(x1, 0, z0), Vector3(x1, h, z0), Vector3(x1, h, z1), Vector3.RIGHT, Color(.95, .95, .97), uvs[kk + 1])
		var r := Rect2(x0, z0, x1 - x0, w); var sm := m_brick if d["brick"] else m_side
		s._walls(b, sm, r, 0, h + .9, c, 2.0 if d["brick"] else 1.0, 2.0 if d["brick"] else 1.0, 3)      # the side walls
		s._top(b, r, h + .25, Color("8b8078")); s._solid(b, r, 0, h + .9)
		# cornice + parapet, both fronts
		for sd: float in [-1.0, 1.0]:
			var x := x0 if sd < 0 else x1
			b.box(sm, Vector3(x - sd * .12, h + .6, zm), Vector3(.3, .95, w), c, 0.0, false, .5); b.box(m, Vector3(x + sd * .22, h + .1, zm), Vector3(.6, .26, w + .1), tr, 0.0, false, 0.0, 0)
			b.box(m, Vector3(x + sd * .1, h + 1.12, zm), Vector3(.62, .18, w + .12), tr, 0.0, false, 0.0, 0)
			for k in int(w / .9): b.box(m, Vector3(x + sd * .2, h - .16, z0 + .45 + k * .9), Vector3(.36, .28, .16), tr)
		_cover(b, d, x0, -1.0, z0, z1); _cover(b, d, x1, 1.0, z0, z1)
	# the candy shop's chimneys, the store's round gable with its year, the saloon's false front, the studio's skylight
	for p: Vector2 in [Vector2(-180.2, -48.1), Vector2(-168.8, -48.1), Vector2(-174, -48.1), Vector2(-180.2, -53.7)]:
		b.box(m_brick, Vector3(p.x, 9.6, p.y), Vector3(.8, 2.0, .7), BRICK, 0.0, false, .5); b.box(m, Vector3(p.x, 10.6, p.y), Vector3(1.0, .2, .9), BRICK.darkened(.25))
	var arc := PackedVector2Array([Vector2(-2.5, 0), Vector2(2.5, 0)])
	for k in 7: arc.append(Vector2(2.5 * cos(PI * k / 6.0), .5 + 1.35 * sin(PI * k / 6.0)))
	for sd: float in [-1.0, 1.0]:
		b.prism(m, arc, Vector3(x0 if sd < 0 else x1, 9.1, -57.9), Vector3.BACK, Vector3.UP, Vector3(sd, 0, 0), .3, CREAM.lightened(.2))
		b.prism(m_side, PackedVector2Array([Vector2(-2.8, 0), Vector2(2.8, 0), Vector2(2.2, 1.3), Vector2(-2.2, 1.3)]), Vector3(x0 if sd < 0 else x1, 9.0, -67.0), Vector3.BACK, Vector3.UP, Vector3(sd, 0, 0), .2, Color("d99a86"))
		b.box(m, Vector3((x0 if sd < 0 else x1) + sd * .12, 10.35, -67.0), Vector3(.5, .16, 4.7), Color("f6e9d6"), 0.0, false, 0.0, 0)
	b.prism(m, PackedVector2Array([Vector2(-1.6, 0), Vector2(1.6, 0), Vector2(1.6, .4), Vector2(-1.6, 1.8)]), Vector3(-176.5, 11.7, -74.2), Vector3.RIGHT, Vector3.UP, Vector3.BACK, 3.4, Color("9fb8bf"))
	b.beam(m, Vector3(-174.5, 8, -57.9), Vector3(-174.5, 15.5, -57.9), .09, .09, WHITE)                  # a flagpole
	b.commit(world, "OldRow")
	var o := {"px": 16, "bold": true, "fg": Color("fff0cc"), "thick": .08, "night": true}
	for d: Dictionary in L:
		var zm := (float(d["z0"]) + float(d["z1"])) * .5; var w := float(d["z1"]) - float(d["z0"])
		for q in [["west", -184.42, -PI * .5], ["east", -164.58, PI * .5]]:
			var t: Array = d[q[0]]; var oo := o.duplicate(); oo["bg"] = t[2]
			_plate(t[0], Vector3(q[1], 3.62, zm), q[2], minf(w - .6, .3 * str(t[0]).length() + .5), oo)
			var n := maxi(2, int(round(w / 2.4))); oo["px"] = 12; _plate(t[1], Vector3(float(q[1]) + (.3 if q[0] == "west" else -.3), 2.95, zm + (0.0 if n % 2 else w / n * .5)), q[2], minf(w / n - .35, .17 * str(t[1]).length() + .4), oo)
	_plate("1849", Vector3(-181.78, 9.5, -57.9), -PI * .5, 1.7, {"px": 16, "bold": true, "fg": GREEN, "bg": CREAM.lightened(.2), "thick": .04})
	# the big old paint on the south wall: what she sees coming from the bridge
	var ghost := {"px": 24, "bold": true, "fg": Color("f3e6cc"), "bg": BRICK.darkened(.12), "thick": .05, "night": true}
	_plate("ESKİ ŞEHİR", Vector3(-174.5, 5.0, -47.57), 0.0, 10.0, ghost); ghost["px"] = 16; _plate("OLD SACRAMENTO · 1849", Vector3(-174.5, 3.5, -47.57), 0.0, 8.6, ghost)

# the covered wooden boardwalk before one front: floor, posts, and a balcony with railings or a shed roof
func _cover(b: LowPoly, d: Dictionary, x: float, sd: float, z0: float, z1: float) -> void:
	var D := 2.7; var w := z1 - z0; var zm := (z0 + z1) * .5; var xo := x + sd * D; var xm := x + sd * D * .5
	s._top(b, Rect2(minf(x, xo), z0, D, w), .34, PLANK, m_plank, 1.6); b.box(m, Vector3(xo, .17, zm), Vector3(.08, .34, w), WOOD.darkened(.2)); b.shape_box(Vector3(xm, .17, zm), Vector3(D, .34, w))
	for q: float in [z0, z1]: b.box(m, Vector3(xm, .17, q), Vector3(D, .33, .06), WOOD.darkened(.2))
	var n := maxi(2, int(round(w / 2.4))); var pc: Color = d["trim"]; var bal := str(d["roof"]) == "bal"; var ph := 3.95 if bal else 3.4
	for k in n + 1:
		var z := lerpf(z0 + .15, z1 - .15, float(k) / n)
		b.box(m, Vector3(xo - sd * .18, .34 + (ph - .34) * .5, z), Vector3(.15, ph - .34, .15), pc if bal else WOOD); b.shape_box(Vector3(xo - sd * .18, 1.8, z), Vector3(.16, 3.0, .16))
		if bal: b.box(m, Vector3(xo - sd * .18, ph - .25, z), Vector3(.3, .18, .3), pc)
	if bal:
		b.box(m, Vector3(xm, 4.1, zm), Vector3(D, .3, w), pc, 0.0, true, 0.0, 0)
		s._top(b, Rect2(minf(x, xo), z0, D, w), 4.26, PLANK, m_plank, 1.6)
		_rail(b, Vector3(xo - sd * .1, 4.25, z0 + .05), Vector3(xo - sd * .1, 4.25, z1 - .05)); for q: float in [z0 + .05, z1 - .05]: _rail(b, Vector3(x, 4.25, q), Vector3(xo - sd * .1, 4.25, q))
		for k in int(w / .9): b.box(m_bulb, Vector3(xo + sd * .05, 4.36, z0 + .45 + k * .9), Vector3(.1, .12, .1), Color("ffe9b0"), 0.0, false, 0.0, 0)
	else:
		b.quad(m_side, Vector3(xo + sd * .3, 3.35, z0), Vector3(xo + sd * .3, 3.35, z1), Vector3(x, 4.25, z1), Vector3(x, 4.25, z0), Vector3(sd * .3, 1, 0).normalized(), Color("8a5f45"), Rect2(0, 0, w, 3))
		b.quad(m, Vector3(xo + sd * .3, 3.3, z0), Vector3(xo + sd * .3, 3.3, z1), Vector3(x, 4.2, z1), Vector3(x, 4.2, z0), Vector3(0, -1, 0), WOOD.darkened(.25))
		b.box(m, Vector3(xo - sd * .1, 3.3, zm), Vector3(.18, .3, w), WOOD)
		b.shape_box(Vector3(xm, 3.9, zm), Vector3(D, .3, w))

# ---------------------------------------------------------------- the museum, the water tower, the engine
func _museum() -> void:
	var b := LowPoly.new(); var r := SHED; var h := 5.5
	for f in [[Vector3(r.position.x, 0, r.end.y), Vector3(r.end.x, 0, r.end.y), Vector3.BACK, 4.0], [Vector3(r.end.x, 0, r.position.y), Vector3(r.position.x, 0, r.position.y), Vector3.FORWARD, 4.0], [Vector3(r.end.x, 0, r.end.y), Vector3(r.end.x, 0, r.position.y), Vector3.RIGHT, 2.0], [Vector3(r.position.x, 0, r.position.y), Vector3(r.position.x, 0, r.end.y), Vector3.LEFT, 2.0]]:
		b.quad(m_shed, f[0], f[1], f[1] + Vector3.UP * h, f[0] + Vector3.UP * h, f[2], Color.WHITE, Rect2(0, 0, f[3], 1))
	s._solid(b, r, 0, h)
	var zc := r.get_center().y; var hd := r.size.y * .5
	b.prism(m_brick, PackedVector2Array([Vector2(-hd, 0), Vector2(hd, 0), Vector2(0, 3.2)]), Vector3(r.position.x, h, zc), Vector3.BACK, Vector3.UP, Vector3.RIGHT, r.size.x, BRICK, true, [0, 1, 2])
	for sd: float in [-1.0, 1.0]:
		b.quad(m_side, Vector3(r.position.x - .5, h - .25, zc + sd * (hd + .5)), Vector3(r.end.x + .5, h - .25, zc + sd * (hd + .5)), Vector3(r.end.x + .5, h + 3.3, zc), Vector3(r.position.x - .5, h + 3.3, zc), Vector3(0, 1, sd * .5).normalized(), Color("5f6b70"), Rect2(0, 0, 8, 7))
		for x: float in [r.position.x - .45, r.end.x + .45]: b.beam(m, Vector3(x, h - .3, zc + sd * (hd + .5)), Vector3(x, h + 3.25, zc), .16, .34, Color("efe6d2"))
	# the smoke lantern along the ridge
	b.box(m, Vector3(r.get_center().x, h + 3.5, zc), Vector3(13, 1.1, 2.2), Color("efe6d2")); b.box(m_bulb, Vector3(r.get_center().x, h + 3.6, zc), Vector3(12.4, .5, 2.26), Color("8aa0a8"))
	b.box(m, Vector3(r.get_center().x, h + 4.15, zc), Vector3(13.6, .16, 3.0), Color("5f6b70"), 0.0, false, 0.0, 0)
	# two engine doors to the rails, a visitors' door to the street
	for z: float in [zc - 3.0, zc + 3.0]:
		b.box(m, Vector3(r.position.x - .06, 2.2, z), Vector3(.2, 4.4, 4.2), Color("efe6d2")); b.box(m_side, Vector3(r.position.x - .12, 2.05, z), Vector3(.2, 4.1, 3.7), GREEN, 0.0, false, 1.0)
		b.box(m, Vector3(r.position.x - .24, 2.05, z), Vector3(.04, 4.1, .08), GREEN.darkened(.4)); for q: float in [-.95, .95]: b.box(m_bulb, Vector3(r.position.x - .2, 3.1, z + q), Vector3(.1, 1.0, 1.2), Color("9fb4b8"))
	var dx := r.get_center().x
	b.box(m, Vector3(dx, 1.6, r.end.y + .1), Vector3(3.4, 3.2, .4), Color("efe6d2")); b.box(m_bulb, Vector3(dx, 1.35, r.end.y + .26), Vector3(2.5, 2.7, .16), Color("8aa0a8")); b.box(m, Vector3(dx, 1.35, r.end.y + .36), Vector3(.12, 2.7, .06), GREEN)
	b.box(m, Vector3(dx, 3.3, r.end.y + .7), Vector3(4.4, .16, 1.6), GREEN, 0.0, false, 0.0, 0)
	_seat(b, Vector3(dx - 4.2, .05, r.end.y + .5), 0.0); _seat(b, Vector3(dx + 4.2, .05, r.end.y + .5), 0.0)
	# the water tower (for the engines)
	var t := Vector3(-168.6, 0, -91.5)
	for k in 4:
		var o := Vector3(1 if k % 2 else -1, 0, 1 if k > 1 else -1)
		b.beam(m, t + o * 1.8, t + o * 1.35 + Vector3.UP * 6.0, .28, .28, WOOD, true)
		for q in [[0, 0.0]]: var o2 := Vector3(-o.z, 0, o.x); b.beam(m, t + o * 1.7 + Vector3.UP * 1.2, t + o2 * 1.45 + Vector3.UP * 4.8, .12, .12, WOOD.darkened(.15))
	b.box(m, t + Vector3.UP * 6.1, Vector3(4.4, .3, 4.4), WOOD.darkened(.2), 0.0, false, 0.0, 0)
	b.cyl(m_side, t + Vector3.UP * 6.2, 2.1, 2.0, 3.6, 12, Color("a8714a")); for y: float in [6.6, 8.0, 9.4]: b.cyl(m, t + Vector3.UP * y, 2.13, 2.13, .12, 12, IRON, false, false)
	b.cyl(m, t + Vector3.UP * 9.8, 2.35, .1, 1.3, 12, Color("5f6b70")); b.beam(m, t + Vector3(-2, 6.7, 0), t + Vector3(-3.6, 4.9, 0), .24, .24, IRON)
	b.commit(world, "OldMuseum")
	_plate("DEMİRYOLU MÜZESİ · RAILROAD MUSEUM", Vector3(dx, 4.45, r.end.y + .06), 0.0, 9.4, {"px": 16, "bold": true, "fg": Color("fff0cc"), "bg": GREEN, "thick": .12, "night": true})
	_plate("ESKİ ŞEHİR", t + Vector3(0, 7.2, 2.14), 0.0, 2.7, {"px": 16, "bold": true, "fg": Color("fff0cc"), "bg": Color("6b2f24"), "thick": .05})

# a 4-4-0 like the ones that left here for the other ocean in 1869 (nose to the south), with its tender
func _engine() -> void:
	var b := LowPoly.new(); var gold := Color("e3b23c"); var blue := Color("2f4d7a"); var y := .32
	_drum(b, Vector3(0, y + 1.75, 3.4), Vector3(0, y + 1.75, -1.6), .72, .78, 12, Color("3b4048"), Color("2b2d33"))
	for z: float in [3.35, 1.9, .4, -1.2]: _drum(b, Vector3(0, y + 1.75, z), Vector3(0, y + 1.75, z - .12), .81, .81, 12, gold, gold)
	_drum(b, Vector3(0, y + 1.75, 3.42), Vector3(0, y + 1.75, 3.5), .5, .5, 10, RED, RED)
	b.box(m, Vector3(0, y + .85, .6), Vector3(1.3, .25, 6.2), RED, 0.0, false, 0.0, 0)
	b.cyl(m, Vector3(0, y + 2.3, 2.75), .2, .26, .7, 8, IRON, false, false); b.cyl(m, Vector3(0, y + 3.0, 2.75), .26, .62, .65, 8, IRON, false, false); b.cyl(m, Vector3(0, y + 3.65, 2.75), .62, .4, .3, 8, IRON, false, true, Color("15161a"))
	for z: float in [1.2, -.6]: b.cyl(m, Vector3(0, y + 2.4, z), .34, .3, .5, 8, gold, false, false); b.cyl(m, Vector3(0, y + 2.9, z), .3, .08, .22, 8, gold)
	b.box(m, Vector3(0, y + 2.75, .35), Vector3(.5, .5, .08), IRON); b.cyl(m, Vector3(0, y + 2.6, .35), .18, .1, .3, 7, gold)
	b.box(m, Vector3(0, y + 2.85, 3.5), Vector3(.5, .55, .45), RED); _drum(b, Vector3(0, y + 2.85, 3.72), Vector3(0, y + 2.85, 3.8), .2, .2, 8, gold, Color("fff0cc"), m_bulb)
	# the cab
	b.box(m, Vector3(0, y + 1.6, -2.6), Vector3(2.3, 1.2, 1.9), RED); for x: float in [-1.08, 1.08]:
		for z: float in [-1.72, -3.48]: b.box(m, Vector3(x, y + 2.7, z), Vector3(.13, 1.1, .13), RED)
		b.box(m, Vector3(x, y + 1.6, -2.6), Vector3(.2, .7, 1.4), RED.lightened(.12)); b.box(m, Vector3(x * 1.05, y + 2.14, -2.6), Vector3(.18, .1, 1.95), gold)
	b.box(m, Vector3(0, y + 3.35, -2.6), Vector3(2.7, .18, 2.5), blue, 0.0, false, 0.0, 0)
	# wheels: two big red drivers a side, four little ones, rods
	for sd: float in [-1.0, 1.0]:
		for q in [[-2.7, .72], [-.9, .72], [1.5, .42], [2.7, .42]]:
			var c := Vector3(sd * .68, y + float(q[1]), float(q[0])); _drum(b, c, c + Vector3(sd * .16, 0, 0), q[1], q[1], 12, IRON, RED); _drum(b, c + Vector3(sd * .17, 0, 0), c + Vector3(sd * .2, 0, 0), .16, .16, 6, gold, gold)
		b.beam(m, Vector3(sd * .92, y + .6, -2.7), Vector3(sd * .92, y + .6, -.9), .07, .14, Color("c9ccd2")); b.beam(m, Vector3(sd * .92, y + .6, -.9), Vector3(sd * .92, y + .75, 2.0), .06, .1, Color("c9ccd2"))
		b.box(m, Vector3(sd * .9, y + .8, 2.2), Vector3(.4, .45, 1.0), gold)
	# the cowcatcher
	for k in 7:
		var x := (k - 3) * .33; b.beam(m, Vector3(x * .55, y + .95, 3.7), Vector3(x, y + .05, 4.9 - absf(x) * .7), .1, .1, RED)
	b.beam(m, Vector3(-1, y + .08, 4.2), Vector3(0, y + .08, 4.92), .1, .12, RED); b.beam(m, Vector3(1, y + .08, 4.2), Vector3(0, y + .08, 4.92), .1, .12, RED)
	# the tender, full of wood
	b.box(m, Vector3(0, y + 1.45, -5.9), Vector3(2.2, 1.3, 3.8), blue); b.box(m, Vector3(0, y + 2.1, -5.9), Vector3(2.3, .1, 3.9), gold, 0.0, false, 0.0, 0)
	for k in 12: _drum(b, Vector3(-.75 + (k % 4) * .5, y + 2.25 + (k / 4) * .22, -4.3), Vector3(-.75 + (k % 4) * .5, y + 2.25 + (k / 4) * .22, -7.3), .16, .16, 5, WOOD, Color("e0bd8a"))
	for sd: float in [-1.0, 1.0]:
		for z: float in [-4.8, -5.7, -6.7]: _drum(b, Vector3(sd * .68, y + .42, z), Vector3(sd * .84, y + .42, z), .42, .42, 10, IRON, RED)
	b.shape_box(Vector3(0, y + 1.5, .2), Vector3(1.9, 3.0, 7.6)); b.shape_box(Vector3(0, y + 1.3, -5.0), Vector3(2.3, 2.8, 5.8))
	_put(b, "OldEngine", Vector3(-195.3, 0, -90.2), 0.0, 220.0)
	for sd: float in [-1.0, 1.0]: _plate("TORİİ EKSPRES · 1869", Vector3(-195.3 + sd * 1.12, y + 1.3, -96.1), sd * PI * .5, 2.9, {"px": 16, "bold": true, "fg": gold, "bg": blue, "thick": .03})
	# a little handcar further down the line
	b.box(m, Vector3(0, .75, 0), Vector3(1.7, .12, 2.2), WOOD, 0.0, false, 0.0, 0); b.beam(m, Vector3(0, .8, 0), Vector3(0, 1.7, 0), .16, .3, IRON); b.beam(m, Vector3(0, 1.85, -.9), Vector3(0, 1.55, .9), .1, .1, RED)
	for z: float in [-.9, .9]: b.beam(m, Vector3(-.5, 1.7 - z * .16, z), Vector3(.5, 1.7 - z * .16, z), .07, .07, WOOD)
	for sd: float in [-1.0, 1.0]:
		for z: float in [-.7, .7]: _drum(b, Vector3(sd * .66, .58, z), Vector3(sd * .78, .58, z), .27, .27, 8, IRON, IRON.lightened(.15))
	b.shape_box(Vector3(0, .9, 0), Vector3(1.7, 1.4, 2.2))
	_put(b, "OldHandcar", Vector3(-195.3, 0, -48.6))

# ---------------------------------------------------------------- what stands on Front Street
func _street() -> void:
	var b := LowPoly.new()
	for z: float in [-47.4, -54.2, -64.6, -69.8, -75.2]: _gas(b, Vector3(-184.75, .05, z))
	for z: float in [-54.2, -69.8]: _gas(b, Vector3(-164.4, .03, z))
	# barrels, crates, benches and tables on the boardwalk (2.7 m deep: things stand at the wall, x -180.9, and at the posts)
	for p: Vector3 in [Vector3(-181.85, .34, -54.75), Vector3(-181.85, .34, -55.5), Vector3(-184.9, .05, -60.5), Vector3(-184.9, .05, -61.3), Vector3(-185.6, .05, -60.9), Vector3(-181.85, .34, -65.0), Vector3(-176.2, .05, -63.8), Vector3(-178.6, .05, -62.0)]: _barrel(b, p)
	_crate(b, Vector3(-181.85, .34, -60.9), .7, 0.0, Color("d8503c")); _crate(b, Vector3(-181.85, .34, -60.1), .7, 0.0, Color("e8a23c")); _crate(b, Vector3(-170.0, .05, -63.8), .9, .2); _crate(b, Vector3(-170.1, .77, -63.8), .6, .5)
	_seat(b, Vector3(-181.75, .34, -48.6), -PI * .5); _seat(b, Vector3(-181.75, .34, -74.0), -PI * .5); _seat(b, Vector3(-167.25, .34, -58.0), PI * .5); _seat(b, Vector3(-167.25, .34, -50.0), PI * .5)
	# hitching posts + the trough
	for z0: float in [-52.6, -70.0]:
		for q: float in [0.0, 2.6]: b.box(m, Vector3(-186.0, .55, z0 + q), Vector3(.16, 1.1, .16), WOOD)
		b.box(m, Vector3(-186.0, 1.0, z0 + 1.3), Vector3(.12, .12, 3.0), WOOD); b.shape_box(Vector3(-186.0, .6, z0 + 1.3), Vector3(.16, 1.2, 2.8))
	b.box(m_side, Vector3(-186.2, .35, -73.6), Vector3(.9, .6, 2.0), WOOD, 0.0, true, 1.0); b.box(m, Vector3(-186.2, .6, -73.6), Vector3(.7, .12, 1.8), Color("4fa3b8"))
	# the barber's pole on the east side
	b.cyl(m, Vector3(-164.4, .03, -64.9), .16, .16, .5, 8, IRON, true); for k in 6: b.cyl(m, Vector3(-164.4, .53 + k * .25, -64.9), .12, .12, .25, 8, [RED, WHITE, Color("3c6ea8")][k % 3], false, false)
	b.cyl(m_bulb, Vector3(-164.4, 2.03, -64.9), .18, .12, .25, 8, WHITE)
	var mi := b.commit(world, "OldStreet"); mi.visibility_range_end = 170.0
	# a covered wagon with its horse, another horse at the post
	var cv := Color("f2ead6")
	b.box(m_side, Vector3(0, 1.05, 0), Vector3(1.6, .6, 3.4), Color("3c7a78"), 0.0, false, 1.0, 0)
	for k in 5:
		var a0 := PI * k / 5.0; var a1 := PI * (k + 1) / 5.0
		var p0 := Vector3(.95 * cos(a0), 1.35 + 1.35 * sin(a0), 0); var p1 := Vector3(.95 * cos(a1), 1.35 + 1.35 * sin(a1), 0); var n := Vector3(cos((a0 + a1) * .5), sin((a0 + a1) * .5), 0)
		for z: float in [-1.75, -.6, .6]: b.quad(m, p0 + Vector3(0, 0, z), p1 + Vector3(0, 0, z), p1 + Vector3(0, 0, z + 1.13), p0 + Vector3(0, 0, z + 1.13), n, cv.darkened(.05 if z == -.6 else 0.0)); b.quad(m, p0 * .96 + Vector3(0, 0, z), p1 * .96 + Vector3(0, 0, z), p1 * .96 + Vector3(0, 0, z + 1.17), p0 * .96 + Vector3(0, 0, z + 1.17), -n, cv.darkened(.3))
	for sd: float in [-1.0, 1.0]:
		for q in [[-1.15, .62], [1.15, .5]]:
			var c := Vector3(sd * .9, q[1], q[0])
			for k in 12:
				var d0 := Vector3(0, sin(TAU * k / 12), cos(TAU * k / 12)) * float(q[1]); var d1 := Vector3(0, sin(TAU * (k + 1) / 12), cos(TAU * (k + 1) / 12)) * float(q[1])
				b.beam(m, c + d0 * .94, c + d1 * .94, .08, .09, Color("8a3a2a")); if k % 2 == 0: b.beam(m, c, c + d0 * .9, .05, .06, Color("c79a3c"))
		b.beam(m, Vector3(sd * .45, .85, 1.6), Vector3(sd * .45, 1.0, 4.4), .08, .08, WOOD)
	b.box(m, Vector3(0, 1.45, 1.95), Vector3(1.4, .1, .5), WOOD); b.shape_box(Vector3(0, 1.3, 0), Vector3(1.9, 2.6, 3.6))
	_put(b, "OldWagon", Vector3(-190.9, .05, -68.4))
	_horse(Vector3(-190.9, .05, -64.6), 0.0, Color("8a5636"), Color("3a2418")); _horse(Vector3(-187.6, .05, -51.6), PI * .5, Color("d9cfc0"), Color("8d8378"))
	_light(Vector3(-186.5, 4.5, -51), 15, 1.5); _light(Vector3(-187, 4.5, -69), 15, 1.5); _light(Vector3(-190, 5, -83.5), 15, 1.4); _light(Vector3(-199, 4.5, -58), 15, 1.3); _light(Vector3(X, D2 + 3.0, -84), 17, 1.4)

# a low-poly horse looking along +z; the head dips and the tail swishes
func _horse(at: Vector3, yaw: float, c: Color, mane: Color) -> void:
	var b := LowPoly.new(); var hoof := Color("2b2320")
	_drum(b, Vector3(0, 1.32, -.8), Vector3(0, 1.32, .1), .36, .4, 8, c, c); _drum(b, Vector3(0, 1.32, .1), Vector3(0, 1.4, .78), .4, .33, 8, c, c)
	for q in [[-.2, -.68], [.2, -.68], [-.19, .6], [.19, .6]]:
		var p := Vector3(q[0], 0, q[1]); b.beam(m, p + Vector3(0, 1.2, 0), p + Vector3(0, .62, .03), .22, .26, c); b.beam(m, p + Vector3(0, .66, .03), p + Vector3(0, .12, 0), .13, .14, c.darkened(.12)); b.box(m, p + Vector3(0, .07, .02), Vector3(.17, .14, .2), hoof)
	b.box(m, Vector3(0, 1.75, -.1), Vector3(.5, .1, .6), Color("7a2f24"), 0.0, false, 0.0, 0); b.box(m, Vector3(0, 1.55, -.1), Vector3(.84, .4, .5), Color("7a2f24"))
	b.shape_box(Vector3(0, 1.0, 0), Vector3(.8, 2.0, 2.0))
	var g := _put(b, "OldHorse", at, yaw, 110.0)
	var head := Node3D.new(); head.position = Vector3(0, 1.55, .72); g.add_child(head)
	_drum(b, Vector3(0, -.1, -.1), Vector3(0, .72, .45), .27, .17, 7, c, c); b.beam(m, Vector3(0, .78, .36), Vector3(0, .42, .98), .24, .28, c); b.box(m, Vector3(0, .4, .98), Vector3(.2, .22, .16), c.darkened(.25), 0.0, false, 0.0, 0)
	b.beam(m, Vector3(0, .05, -.26), Vector3(0, .95, .24), .08, .16, mane)
	for sd: float in [-1.0, 1.0]: b.beam(m, Vector3(sd * .08, .85, .32), Vector3(sd * .1, 1.05, .34), .07, .06, c); b.box(m, Vector3(sd * .125, .72, .52), Vector3(.03, .07, .08), Color("17130f"))
	b.box(m, Vector3(0, .6, .7), Vector3(.28, .05, .05), Color("7a2f24"))
	b.commit(head, "Head").visibility_range_end = 110.0
	var tail := Node3D.new(); tail.position = Vector3(0, 1.5, -.82); g.add_child(tail); b.beam(m, Vector3.ZERO, Vector3(0, -.2, -.2), .12, .12, mane); b.beam(m, Vector3(0, -.15, -.2), Vector3(0, -.95, -.28), .16, .14, mane); b.commit(tail, "Tail").visibility_range_end = 110.0
	_horses.append([head, tail, _rng.randf() * 9.0])

# ---------------------------------------------------------------- the TORİİ SULTAN
# a deck from [z, half width] pairs going north: planks on top, white edge, one solid slab
func _deck(b: LowPoly, P: Array, y: float, th: float, edge: Color) -> void:
	var hull := ConvexPolygonShape3D.new(); var H := PackedVector3Array()
	for p in P:
		for sd: float in [-1.0, 1.0]: H.append(Vector3(X + sd * p[1], y, p[0])); H.append(Vector3(X + sd * p[1], y - th, p[0]))
	hull.points = H; b._shapes.append([hull, Transform3D()])
	for k in P.size() - 1:
		var za: float = P[k][0]; var zb: float = P[k + 1][0]; var ha: float = P[k][1]; var hb: float = P[k + 1][1]
		var a := Vector3(X - ha, y, za); var c := Vector3(X + ha, y, za); var d := Vector3(X + hb, y, zb); var e := Vector3(X - hb, y, zb); var dn := Vector3.DOWN * th
		var t := func(v: Vector3) -> Vector2: return Vector2((v.x - X) / 1.6, v.z / 1.6)
		b.tri(m_plank, a, c, d, Vector3.UP, Color("d9b88c"), t.call(a), t.call(c), t.call(d)); b.tri(m_plank, a, d, e, Vector3.UP, Color("d9b88c"), t.call(a), t.call(d), t.call(e))
		b.quad(m, a + dn, c + dn, d + dn, e + dn, Vector3.DOWN, Color("dcd6c8"))
		for q in [[a, e, -1.0], [c, d, 1.0]]: b.quad(m, q[0] + dn, q[1] + dn, q[1], q[0], (Vector3(q[2], 0, 0) + Vector3(0, 0, -(ha - hb) / maxf(.1, za - zb))).normalized(), edge)
	for q in [[P[0], Vector3.BACK], [P[-1], Vector3.FORWARD]]: b.quad(m, Vector3(X - q[0][1], y - th, q[0][0]), Vector3(X + q[0][1], y - th, q[0][0]), Vector3(X + q[0][1], y, q[0][0]), Vector3(X - q[0][1], y, q[0][0]), q[1], edge)

# railings round a deck (both sides), open where gap = [side, z0, z1]; a bulb every 2 m under the deck's edge
func _edge(b: LowPoly, P: Array, y: float, gap: Array = [], bulbs := true) -> void:
	for k in P.size() - 1:
		for sd: float in [-1.0, 1.0]:
			var a := Vector3(X + sd * (P[k][1] - .1), y, P[k][0]); var c := Vector3(X + sd * (P[k + 1][1] - .1), y, P[k + 1][0])
			if gap.size() and gap[0] == sd and a.z > gap[2] and c.z < gap[1]: _rail(b, a, a.lerp(c, (a.z - gap[2]) / (a.z - c.z))); _rail(b, a.lerp(c, (a.z - gap[1]) / (a.z - c.z)), c)
			else: _rail(b, a, c)
			if bulbs:
				var n := maxi(1, int(a.distance_to(c) / 2.0))
				for j in n: b.box(m_bulb, a.lerp(c, (j + .5) / n) + Vector3(sd * .16, -.42, 0), Vector3(.13, .15, .13), Color("ffe9b0"), 0.0, false, 0.0, 0)

func _across(b: LowPoly, y: float, z: float, hw: float, gap := 0.0) -> void:                      # a railing across the ship
	if gap <= 0.0: _rail(b, Vector3(X - hw, y, z), Vector3(X + hw, y, z)); return
	_rail(b, Vector3(X - hw, y, z), Vector3(X - gap, y, z)); _rail(b, Vector3(X + gap, y, z), Vector3(X + hw, y, z))

func _posts(b: LowPoly, y0: float, y1: float, z0: float, z1: float, hw: float) -> void:
	var n := int(round((z0 - z1) / 3.8))
	for k in n + 1:
		for sd: float in [-1.0, 1.0]:
			var p := Vector3(X + sd * hw, 0, lerpf(z0, z1, float(k) / n)); b.box(m, p + Vector3.UP * (y0 + y1) * .5, Vector3(.14, y1 - y0, .14), WHITE); b.box(m, p + Vector3.UP * (y1 - .16), Vector3(.2, .3, .7), WHITE)
			b.shape_box(p + Vector3.UP * (y0 + y1) * .5, Vector3(.14, y1 - y0, .14))

func _cabin(b: LowPoly, r: Rect2, y0: float, y1: float) -> void:
	s._walls(b, m_cab, r, y0, y1, Color.WHITE, 10.0); s._solid(b, r, y0, y1)

func _garland(b: LowPoly, p: Vector3, q: Vector3, sag: float, n: int) -> void:
	var last := p
	for k in range(1, n + 1):
		var u := float(k) / n; var c := p.lerp(q, u) - Vector3.UP * sag * 4.0 * u * (1.0 - u)
		b.beam(m, last, c, .03, .03, IRON); if k < n: b.box(m_bulb, c - Vector3.UP * .1, Vector3(.17, .2, .17), [Color("ffe9b0"), Color("ffd0c0"), Color("fff6e0")][k % 3], 0.0, false, 0.0, 0)
		last = c

func _ship() -> void:
	var b := LowPoly.new(); var gold := Color("e3b23c")
	var H := [[-31.0, 5.8], [-34.0, 6.3], [-84.0, 6.3], [-92.0, 5.1], [-97.0, 3.0], [-100.0, .35]]
	# the hull: a dark foot, a red line, white above
	for q in [[-.6, .45, Color("3a3230"), 0.0], [.45, .62, RED, .02], [.62, D1 - .2, WHITE, 0.0]]:
		for k in H.size() - 1:
			for sd: float in [-1.0, 1.0]:
				var a := Vector3(X + sd * (H[k][1] + q[3]), 0, H[k][0]); var c := Vector3(X + sd * (H[k + 1][1] + q[3]), 0, H[k + 1][0]); var n := Vector3(sd * absf(c.z - a.z), 0, -absf(H[k][1] - H[k + 1][1]) * (1.0 if k > 0 else -1.0)).normalized()
				b.quad(m, a + Vector3.UP * q[0], c + Vector3.UP * q[0], c + Vector3.UP * q[1], a + Vector3.UP * q[1], n, q[2])
		b.quad(m, Vector3(X - 5.8, q[0], -31), Vector3(X + 5.8, q[0], -31), Vector3(X + 5.8, q[1], -31), Vector3(X - 5.8, q[1], -31), Vector3.BACK, q[2])
	var hl := ConvexPolygonShape3D.new(); var hp := PackedVector3Array()
	for p in H:
		for sd: float in [-1.0, 1.0]: hp.append(Vector3(X + sd * p[1], -.6, p[0])); hp.append(Vector3(X + sd * p[1], D1 - .15, p[0]))
	hl.points = hp; b._shapes.append([hl, Transform3D()])
	# four decks, each a bit shorter than the one below
	var A := [[-31.0, 6.4], [-34.0, 6.9], [-84.0, 6.9], [-92.0, 5.7], [-97.0, 3.6], [-100.4, .9]]; var B := [[-33.0, 6.7], [-82.0, 6.7], [-86.0, 6.2]]; var C := [[-34.5, 6.3], [-78.0, 6.3]]; var T := [[-38.0, 5.7], [-70.8, 5.7]]
	_deck(b, A, D1, .25, WHITE); _deck(b, B, D2, .28, WHITE); _deck(b, C, D3, .28, WHITE); _deck(b, T, D4, .28, WHITE)
	_edge(b, A, D1, [1.0, GANG_Z - 1.4, GANG_Z + 1.4], false); _edge(b, B, D2); _edge(b, C, D3); _edge(b, T, D4)
	_across(b, D1, -31.1, 6.3); _across(b, D2, -33.1, 6.6); _across(b, D2, -85.9, 6.1, 1.35); _across(b, D3, -34.6, 6.2); _across(b, D3, -77.9, 6.2, 1.15); _across(b, D4, -38.1, 5.6); _across(b, D4, -70.7, 5.6, 1.05); _across(b, D1, -100.3, .8)
	_posts(b, D1, D2 - .28, -33.6, -84.6, 6.45); _posts(b, D2, D3 - .28, -35.2, -77.4, 6.05); _posts(b, D3, D4 - .28, -38.6, -70.2, 5.45)
	_cabin(b, Rect2(X - 4.3, -80.0, 8.6, 46.0), D1, D2 - .28); _cabin(b, Rect2(X - 4.3, -74.5, 8.6, 38.5), D2, D3 - .28); _cabin(b, Rect2(X - 3.7, -67.5, 7.4, 27.5), D3, D4 - .28)
	var tx := Rect2(X - 2.7, -62.0, 5.4, 18.0); _cabin(b, tx, D4, D4 + 2.9); b.box(m, Vector3(X, D4 + 3.0, -53), Vector3(6.2, .22, 18.8), Color("c9c2b2"), 0.0, true, 0.0, 0)
	# the stairs, one behind the other
	_stairs(b, Vector3(X, D1, -91.4), Vector3(X, D2, -86.0), 2.6, 12, PLANK); _stairs(b, Vector3(X, D2, -83.0), Vector3(X, D3, -78.0), 2.2, 11, PLANK); _stairs(b, Vector3(X, D3, -75.4), Vector3(X, D4, -70.8), 2.0, 10, PLANK)
	# the pilothouse: glass all round, a gold-tipped roof
	var ph := Vector3(X, D4 + 3.1, -59.5)
	b.box(m_side, ph + Vector3.UP * .5, Vector3(3.8, 1.0, 3.8), WHITE, 0.0, false, 1.0); b.box(m_bulb, ph + Vector3.UP * 1.55, Vector3(3.6, 1.1, 3.6), Color("8fb0bc"))
	for k in 12: var a := [Vector3(-1.85, 0, -1.85), Vector3(1.85, 0, -1.85), Vector3(1.85, 0, 1.85), Vector3(-1.85, 0, 1.85)]; b.box(m, ph + (a[k / 3] as Vector3).lerp(a[(k / 3 + 1) % 4], (k % 3) / 3.0) + Vector3.UP * 1.55, Vector3(.13, 1.1, .13), WHITE)
	b.cyl(m, ph + Vector3.UP * 2.1, 3.1, 1.5, .5, 8, RED, false, false); b.cyl(m, ph + Vector3.UP * 2.6, 1.5, .2, .7, 8, RED); b.cyl(m, ph + Vector3.UP * 3.2, .12, .04, 1.0, 6, gold); b.shape_box(ph + Vector3.UP * 1.1, Vector3(3.8, 2.2, 3.8))
	b.cyl(m, Vector3(X, D4 + 3.1, -55.4), .3, .16, .5, 8, gold)                                       # the bell
	# twin stacks with iron crowns
	for sd: float in [-1.0, 1.0]:
		var p := Vector3(X + sd * 4.1, D4, -64.5)
		b.cyl(m, p, .85, .85, .5, 10, RED, false); b.cyl(m, p, .68, .62, 10.5, 10, IRON, true, false); b.cyl(m, p + Vector3.UP * 8.6, .7, .7, .25, 10, gold, false, false); b.cyl(m, p + Vector3.UP * 10.4, .62, 1.25, .9, 10, IRON, false, true, Color("15161a")); b.cyl(m, p + Vector3.UP * 11.2, 1.3, 1.3, .16, 10, gold, false, true, Color("15161a"))
	b.beam(m, Vector3(X - 4.1, D4 + 7.6, -64.5), Vector3(X + 4.1, D4 + 7.6, -64.5), .12, .12, gold); b.beam(m, Vector3(X - 4.1, D4 + 6.4, -64.5), Vector3(X + 4.1, D4 + 6.4, -64.5), .1, .1, gold)
	for k in 3: b.beam(m, Vector3(X + [0.0, -1.0, 1.0][k] * .85, D4 + 7.0 + [.85, -.5, -.5][k], -64.5), Vector3(X + [-1.0, 1.0, 0.0][k] * .85, D4 + 7.0 + [-.5, -.5, .85][k], -64.5), .12, .12, gold)
	# strings of lights: bow, stacks, stern
	b.beam(m, Vector3(X, D1, -98.2), Vector3(X, D1 + 8.5, -98.8), .14, .14, WHITE, true)
	for sd: float in [-1.0, 1.0]: _garland(b, Vector3(X + sd * 4.1, D4 + 10.3, -65), Vector3(X, D1 + 8.4, -98.7), 2.6, 18); _garland(b, Vector3(X + sd * 4.1, D4 + 10.3, -64), Vector3(X, D4 + 8.6, -39.2), 2.2, 13)
	# the wheel's beams, box of collision, mooring ropes, life belts, benches, the gangway
	for sd: float in [-1.0, 1.0]:
		b.beam(m, Vector3(X + sd * 5.1, D1 + 1.6, -30.8), Vector3(X + sd * 5.1, D1 + 1.6, -24.4), .5, .55, WHITE); b.beam(m, Vector3(X + sd * 5.1, D2 + 2.4, -33), Vector3(X + sd * 5.1, D1 + 1.9, -25.2), .22, .22, WHITE); b.box(m, Vector3(X + sd * 5.1, D1 + 1.6, -25.6), Vector3(.7, 1.0, 1.0), RED, 0.0, false, 0.0, 0)
		for z: float in [-42.0, -54.0, -70.0]: _drum(b, Vector3(X + sd * 6.72, D2 + .55, z), Vector3(X + sd * 6.8, D2 + .55, z), .36, .36, 10, Color("e8703a"), Color("e8703a")); _drum(b, Vector3(X + sd * 6.8, D2 + .55, z), Vector3(X + sd * 6.83, D2 + .55, z), .17, .17, 8, WHITE, WHITE)
		_seat(b, Vector3(X + sd * 4.7, D3, -73.2), -sd * PI * .5); _seat(b, Vector3(X + sd * 4.5, D4, -46.0), sd * PI * .5); _seat(b, Vector3(X + sd * 4.5, D4, -52.0), sd * PI * .5); _seat(b, Vector3(X + sd * 2.4, D1, -80.6), PI); _seat(b, Vector3(X + sd * 2.2, D2, -75.1), PI)
	b.shape_box(Vector3(X, 3.2, -25.6), Vector3(10.6, 9.0, 8.4))
	b.beam(m, Vector3(-200.5, .7, -36.0), Vector3(X + 6.4, D1 + .1, -33.5), .09, .09, Color("d8c08a")); b.beam(m, Vector3(-200.5, .7, -90.0), Vector3(X + 4.6, D1 + .1, -95.0), .09, .09, Color("d8c08a"))
	for p in [Vector3(X - 3.0, D1, -87.5), Vector3(X - 3.7, D1, -87.9), Vector3(X + 3.3, D1, -88.4)]: _barrel(b, p)
	b.cyl(m, Vector3(X, D1, -95.6), .3, .22, .5, 8, IRON, true); _drum(b, Vector3(X - .7, D1 + .62, -95.6), Vector3(X + .7, D1 + .62, -95.6), .2, .2, 8, RED, RED)      # the capstan
	var gx := X + 6.8; var g0 := Vector3(-196.7, .17, GANG_Z); var g1 := Vector3(-200.6, D1, GANG_Z)
	b.quad(m_plank, g0 + Vector3(0, 0, 1.25), g0 - Vector3(0, 0, 1.25), g1 - Vector3(0, 0, 1.25), g1 + Vector3(0, 0, 1.25), Vector3(.3, 1, 0).normalized(), Color("d9b88c"), Rect2(0, 0, 1.5, 2.5))
	s._top(b, Rect2(gx - .1, GANG_Z - 1.25, g1.x - gx + .1, 2.5), D1, Color("d9b88c"), m_plank, 1.6); b.quad(m, Vector3(gx, D1 - .14, GANG_Z + 1.25), Vector3(g1.x, D1 - .14, GANG_Z + 1.25), Vector3(g1.x, D1 - .14, GANG_Z - 1.25), Vector3(gx, D1 - .14, GANG_Z - 1.25), Vector3.DOWN, WOOD)
	var rp := ConvexPolygonShape3D.new(); var P := PackedVector3Array()
	for q: float in [-1.25, 1.25]:
		var o := Vector3(0, 0, q); P.append_array([g0 + o, g1 + o, Vector3(g1.x, .1, GANG_Z + q), Vector3(g0.x, .1, GANG_Z + q)])
		b.tri(m, g0 + o, g1 + o, Vector3(g1.x, .17, GANG_Z + q), Vector3(0, 0, signf(q)), WOOD); b.box(m, Vector3((gx + g1.x) * .5, D1 - .07, GANG_Z + q), Vector3(g1.x - gx, .16, .08), WOOD)
		_rail(b, g0 + o, g1 + o, .95); _rail(b, Vector3(gx, D1, GANG_Z + q), Vector3(g1.x, D1, GANG_Z + q), .95)
		b.box(m, g0 + o + Vector3(0, .65, 0), Vector3(.2, 1.3, .2), WHITE); b.box(m_bulb, g0 + o + Vector3(0, 1.45, 0), Vector3(.3, .34, .3), Color("ffe9b0"), 0.0, false, 0.0, 0)
	rp.points = P; b._shapes.append([rp, Transform3D()]); b.shape_box(Vector3((gx + g1.x) * .5, D1 - .1, GANG_Z), Vector3(g1.x - gx + .4, .2, 2.5))
	b.commit(world, "ToriiSultan")
	if Kongre.me: Kongre.me._flag(Vector3(X, D4, -39.2), true)
	# café tables on the open terrace of the second deck
	for p: Vector3 in [Vector3(X + 4.6, D2, -84.0), Vector3(X - 4.6, D2, -84.0), Vector3(X - 4.4, D2, -79.4)]:
		b.cyl(m, p, .06, .06, .74, 5, IRON); b.cyl(m, p + Vector3.UP * .74, .5, .5, .05, 10, WHITE); b.cyl(m, p + Vector3.UP * .79, .07, .09, .14, 6, Color("c8452f")); b.shape_box(p + Vector3.UP * .4, Vector3(.7, .8, .7))
		for sd: float in [-1.0, 1.0]: b.cyl(m, p + Vector3(0, 0, sd * .85), .22, .24, .46, 7, RED, true)
	b.commit(world, "SultanTables").visibility_range_end = 90.0
	# her name: both sides, the stern, the paddle box
	var o := {"px": 24, "bold": true, "fg": Color("a3241f"), "bg": Color("fdf8ea"), "thick": .1, "night": true}
	_plate("TORİİ SULTAN", Vector3(X + 6.4, D3 - .12, -56), PI * .5, 9.0, o); _plate("TORİİ SULTAN", Vector3(X - 6.4, D3 - .12, -56), -PI * .5, 9.0, o)
	_plate("TORİİ SULTAN", Vector3(X, D4 - .1, -37.9), 0.0, 8.0, o)
	_plate("TORİİ SULTAN · NEHİR VAPURU · RIVERBOAT", Vector3(-196.9, .95, GANG_Z + 2.6), PI * .5, 3.4, {"px": 12, "fg": Color("fff0cc"), "bg": Color("6b2f24"), "thick": .07})
	# the wheel itself turns, lazily
	var R := 4.2; var red := Color("c4372f")
	for x: float in [-4.2, 0.0, 4.2]:
		for k in 12:
			var d0 := Vector3(0, cos(TAU * k / 12), sin(TAU * k / 12)); var d1 := Vector3(0, cos(TAU * (k + 1) / 12), sin(TAU * (k + 1) / 12)); var o3 := Vector3(x, 0, 0)
			b.beam(m, o3, o3 + d0 * R, .16, .16, red); b.beam(m, o3 + d0 * (R - .5), o3 + d1 * (R - .5), .14, .16, red.darkened(.12)); b.beam(m, o3 + d0 * 2.2, o3 + d1 * 2.2, .12, .14, red.darkened(.12))
	for k in 12:
		var d := Vector3(0, cos(TAU * k / 12), sin(TAU * k / 12)); var n := Vector3(0, -d.z, d.y); var c := d * (R - .35); var u := Vector3(4.6, 0, 0); var v := d * .5
		for sg: float in [-1.0, 1.0]: b.quad(m_side, c - u - v + n * sg * .05, c + u - v + n * sg * .05, c + u + v + n * sg * .05, c - u + v + n * sg * .05, n * sg, red.lightened(.08), Rect2(0, 0, 4, 1))
	_drum(b, Vector3(-5.2, 0, 0), Vector3(5.2, 0, 0), .28, .28, 8, IRON, gold)
	_wheel = b.commit(world, "SultanWheel"); _wheel.position = Vector3(X, 3.2, -25.6)

# ---------------------------------------------------------------- people
func _people() -> void:
	HUB.get_hub()
	# [role, at, yaw (+z towards the passers-by)]: the saz player, two old men at their tea, a shopkeeper, kids, chestnuts
	for q in [["saz", Vector3(-187.4, .055, -58.6), -PI * .5, 5], ["cafe", Vector3(-182.6, .34, -67.0), -PI * .5, 4], ["esnaf", Vector3(-181.95, .34, -51.6), -PI * .5, -1], ["cocuk", Vector3(-169.0, .05, -86.2), 0.0, -1],
			["kestane", Vector3(-198.3, .22, -47.6), -PI * .5, 0], ["esnaf", Vector3(X + 5.5, D1, -60.4), PI * .5, -1], ["cafe", Vector3(X + 2.9, D2, -80.6), PI, 4]]:
		var n = PERSON.new(); n.name = "Old_" + str(q[0]); n.position = q[1]; n.rotation.y = q[2]; n.setup(q[0], int(absf(q[1].z * 13.0)) + 7); world.add_child(n)
		if int(q[3]) >= 0:
			var mi := MeshInstance3D.new(); mi.mesh = load("res://scripts/kinds/60_life_people.gd")._stall_meshes()[int(q[3])]; mi.position = q[1]; mi.rotation.y = q[2]; mi.visibility_range_end = 90.0; world.add_child(mi)
			var sb := StaticBody3D.new(); var cs := CollisionShape3D.new(); var cy := CylinderShape3D.new(); cy.radius = .55; cy.height = 1.0; cs.shape = cy; sb.position = q[1] + Vector3.UP * .5; sb.add_child(cs); world.add_child(sb)
	# strollers: there and back along their own line
	for P in [[Vector3(-183.0, .34, -48.4), Vector3(-183.0, .34, -61.2), Vector3(-183.2, .06, -62.9), Vector3(-183.0, .34, -64.6), Vector3(-183.6, .34, -74.6)],
			[Vector3(-199.6, .22, -15), Vector3(-199.6, .22, -57), Vector3(-195.3, .2, -60.4), Vector3(-195.3, .2, -65.4), Vector3(-199.6, .22, -69), Vector3(-199.6, .22, -98)],
			[Vector3(-189.2, .06, -46.0), Vector3(-189.4, .06, -60), Vector3(-188.2, .06, -75)], [Vector3(-174.5, .06, -62.9), Vector3(-187, .06, -62.9), Vector3(-191.8, .06, -76)],
			[Vector3(X + 5.6, D1, -36), Vector3(X + 5.6, D1, -58.8), Vector3(X + 5.4, D1, -84), Vector3(X + 3.2, D1, -90)], [Vector3(X - 5.4, D2, -36), Vector3(X - 5.4, D2, -77), Vector3(X - 2.6, D2, -82)]]:
		_walkers.append({"p": P, "at": P[0], "k": 1, "dir": 1, "n": null, "v": _rng.randf_range(1.0, 1.35), "wait": 0.0, "talk": _rng.randf_range(3, 20), "q": false, "seed": _walkers.size() * 17 + 5})

func _make(w: Dictionary) -> void:
	w["q"] = false
	if not is_inside_tree() or w["n"] != null: return
	var n := Npc.new(); world.add_child(n); var kind := "female" if int(w["seed"]) % 2 else "male"
	n.setup(kind, "res://assets/npc/%s_%d.png" % [kind, int(w["seed"]) % 6], 1.0, HUB.me.torii if HUB.me else null, int(w["seed"]) * 91 + 13)
	Npc.all.erase(n); n.mode = "puppet"; n.position = w["at"]; w["n"] = n

func _stroll(dt: float, her: Vector3) -> void:
	for w: Dictionary in _walkers:
		var at: Vector3 = w["at"]; var d := her.distance_to(at)
		if w["n"] == null:
			if d < 34.0 and not w["q"]: w["q"] = true; HUB.later(_make.bind(w))
			continue
		var n: Npc = w["n"]
		if d > 46.0: n.queue_free(); w["n"] = null; continue
		n.set_process(d < 26.0 or (Engine.get_process_frames() + int(w["seed"])) % 3 == 0)
		w["wait"] -= dt; w["talk"] -= dt
		var P: Array = w["p"]; var to: Vector3 = P[w["k"]]; var dir := (to - at); dir.y = 0.0
		if w["wait"] > 0.0: n.puppet_speed = 0.0; continue
		if dir.length() < .15:
			if w["k"] + w["dir"] < 0 or w["k"] + w["dir"] >= P.size(): w["dir"] = -w["dir"]; w["wait"] = 2.5
			w["k"] += w["dir"]; continue
		dir = dir.normalized(); var h := her - at; h.y = 0.0
		if d < 1.5 and h.normalized().dot(dir) > .2:                  # she's in the way: wait, say hello
			n.puppet_speed = 0.0
			if w["talk"] <= 0.0 and HUB.talk(at + Vector3.UP * 2.35, "yuruyen"): w["talk"] = 25.0; n.wave_t = 1.4
			continue
		n.puppet_speed = w["v"]; at += dir * float(w["v"]) * dt
		# the height: from the two ends of this stretch (a step up or down near the end)
		var from: Vector3 = P[w["k"] - w["dir"]]; var l := Vector2(to.x - from.x, to.z - from.z).length(); var done := l - Vector2(to.x - at.x, to.z - at.z).length()
		at.y = lerpf(from.y, to.y, smoothstep(l - .9, l - .2, done) if from.y < to.y else smoothstep(0.2, .9, done))
		w["at"] = at; n.position = at; n.rotation.y = lerp_angle(n.rotation.y, atan2(dir.x, dir.z), minf(1.0, dt * 6.0))

func _process(dt: float) -> void:
	if _wheel == null: return
	var t := world.get_node_or_null("Torii") as CharacterBody3D
	if t == null: return
	var p := t.global_position; var d := Vector2(p.x, p.z).distance_to(Vector2(-195, -58))
	_t += dt
	if d < 190.0: _wheel.rotation.x = fmod(_t * .12, TAU)
	var lit := clampf(s._glow, 0.0, 1.0)
	for l in _lights: l.visible = lit > .02 and d < 130.0; l.light_energy = lit * float(l.get_meta("e"))
	if d > 130.0: return
	for h in _horses:
		var a := fmod(_t + float(h[2]), 11.0); var dip := smoothstep(0.0, 1.0, a) * (1.0 - smoothstep(3.0, 4.2, a))
		(h[0] as Node3D).rotation.x = dip * .5 + sin(_t * .9 + float(h[2])) * .05; (h[1] as Node3D).rotation.z = sin(_t * 1.7 + float(h[2])) * .22 * (1.0 + sin(_t * .37))
	_stroll(dt, p)
	# over the side: back on the bank by the gangway, a bit wet
	if p.x < -201.3 and p.x > -226.0 and p.z < -19.0 and p.z > -104.0 and p.y < D1 - .35 and _t > _dip:
		_dip = _t + 1.0
		t.global_position = Vector3(-195.4, .35, GANG_Z); t.velocity = Vector3.ZERO; t.call("snap_camera")
		if hud: hud.toast("💦 Cup! Nehre düştün. (Splash! You fell in the river.)", 5.0)

# ---------------------------------------------------------------- dev: [name, camera, target, hour]
func _dev_shots(dir: String) -> void:
	await get_tree().create_timer(6.0).timeout
	var views := [["street", Vector3(-190.5, 2.3, -43.5), Vector3(-182, 4.0, -62), 14.0], ["street2", Vector3(-190.5, 2.3, -79), Vector3(-181.5, 4.2, -58), 14.0], ["bridge", Vector3(-197, 5.6, -2), Vector3(-205, 7, -50), 14.0], ["deckview", Vector3(-214, 6, -3), Vector3(-200, 6, -60), 14.0],
		["ship", Vector3(-198.5, 2.2, -99.5), Vector3(-211, 8, -62), 15.0], ["ship_w", Vector3(-233, 5, -100), Vector3(-208, 8, -58), 15.0], ["wheel", Vector3(-201, 3, -14), Vector3(-210, 5.5, -30), 15.0], ["museum", Vector3(-186, 2.6, -77), Vector3(-190, 3.2, -92), 14.0], ["engine", Vector3(-190.4, 2.2, -82.5), Vector3(-195.4, 1.8, -90), 14.0],
		["horse", Vector3(-193.2, 2.0, -59.6), Vector3(-189.5, 1.2, -66.5), 14.0], ["east", Vector3(-158, 2.4, -48), Vector3(-167, 4, -62), 11.0], ["aerial", Vector3(-160, 48, -22), Vector3(-198, 0, -62), 14.0], ["top", Vector3(X + .5, D4 + 2.0, -69.5), Vector3(-240, 12, -62), 17.0], ["deck2", Vector3(X + 2.5, D2 + 1.9, -85), Vector3(X - 1, D2 + 2, -74), 14.0],
		["night_street", Vector3(-190.5, 2.3, -43.5), Vector3(-182, 4.0, -62), 22.0], ["night_ship", Vector3(-198, 3.4, -18), Vector3(-209, 7, -50), 22.0], ["night_bridge", Vector3(-197, 5.6, -2), Vector3(-205, 7, -50), 22.0]]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--oldviews="): var keep := a.substr(11).split(","); views = views.filter(func(v): return v[0] in keep)
	if hud: await get_parent().call("_dev_clear", hud)
	var tp := world.get_node("Torii") as CharacterBody3D
	var cam := Camera3D.new(); cam.fov = 62.0; cam.far = 600.0; world.add_child(cam)
	for v in views:
		if SkyCycle.me and SkyCycle.me._pin_h != float(v[3]): SkyCycle.me._pin_h = float(v[3]); await get_tree().create_timer(1.0).timeout
		tp.global_position = Vector3(X + 1.5, D2 + .1, -84.6) if v[0] == "deck2" else (Vector3(X - 2, D4 + .1, -69.4) if v[0] == "top" else Vector3(-188.4, .2, -60.6)); tp.velocity = Vector3.ZERO
		if v == views[0]: await get_tree().create_timer(3.0).timeout
		cam.global_position = v[1]; cam.look_at(v[2]); cam.make_current()
		for n in get_tree().root.find_children("*", "CanvasLayer", true, false): (n as CanvasLayer).visible = false
		for _i in 40: await get_tree().process_frame
		RenderingServer.force_draw()                              # (a covered window draws nothing by itself)
		get_viewport().get_texture().get_image().save_png(dir.path_join("old_%s.png" % v[0]))
	if not "--oldfps" in OS.get_cmdline_user_args(): views = []
	# the cost: the same two views with and without everything built here
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0
	for v in [] if views.is_empty() else [["street", Vector3(-190.5, 2.3, -43.5), Vector3(-190, 4.0, -70)], ["far", Vector3(-186, 5.2, 1), Vector3(-205, 8, -60)]]:
		cam.global_position = v[1]; cam.look_at(v[2])
		for k in 10:
			for n in _mine: if is_instance_valid(n) and n is Node3D: (n as Node3D).visible = k % 2 == 0
			for w in _walkers: if w["n"]: (w["n"] as Npc).visible = k % 2 == 0
			for _i in 20: await get_tree().process_frame
			var t0 := Time.get_ticks_usec(); var fr := 0
			while Time.get_ticks_usec() - t0 < 1500000: await get_tree().process_frame; fr += 1
			print("OLDFPS %s %s %.2f ms draws %d" % [v[0], "with" if k % 2 == 0 else "without", 1500.0 / fr, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	print("OLDSHOTS done")
	get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)

# --cfoldwalk[=DIR]: she walks from the bridge end of the promenade up to the top deck, round the decks, through the alley, over
# the side (and is fetched out); prints where each leg ended, saves the game's own view there
func _dev_walk(dir: String) -> void:
	await get_tree().create_timer(4.0).timeout
	if hud: await get_parent().call("_dev_clear", hud)
	var t := world.get_node("Torii") as CharacterBody3D
	print("OLDWALK water ", t.water)
	var legs := [["promenade", Vector3(-199.2, .3, -14)], ["", Vector3(-199.2, .2, -56)], ["", Vector3(-194.2, .2, -62.8)], ["gangway", Vector3(-203.0, D1, -62.8)], ["side", Vector3(X + 5.5, D1, -63)], ["", Vector3(X + 5.5, D1, -84)], ["bow", Vector3(X + .2, D1, -93.8)],
		["deck2", Vector3(X, D2, -85.0)], ["", Vector3(X + 2.6, D2, -84.4)], ["", Vector3(X, D2, -84.1)], ["deck3", Vector3(X, D3, -77.2)], ["top", Vector3(X, D4, -69.6)], ["topside", Vector3(X + 4.4, D4, -56)],
		["@alley", Vector3(-188, .3, -62.9)], ["", Vector3(-166, .05, -62.9)], ["@street", Vector3(-190, .3, -46.5)], ["", Vector3(-190, .05, -61)], ["boardwalk", Vector3(-183.0, .34, -57.5)], ["museum", Vector3(-188.6, .05, -84.2)], ["@overboard", Vector3(X + 8.4, 3.0, -50)]]
	t.global_position = legs[0][1]; t.velocity = Vector3.ZERO
	for L in legs:
		var to: Vector3 = L[1]; var tele := str(L[0]).begins_with("@"); var el := 0.0
		if tele: t.global_position = to; t.velocity = Vector3.ZERO; t.call("snap_camera"); for _i in 90: await get_tree().physics_frame
		Input.action_press("move_forward")
		while el < 22.0 and not tele:
			var q := to - t.global_position; q.y = 0.0
			if q.length() < .5: break
			t.set("yaw", atan2(-q.x, -q.z)); await get_tree().physics_frame; el += get_physics_process_delta_time()
		Input.action_release("move_forward")
		for _i in 15: await get_tree().physics_frame
		var g := t.global_position; var off := Vector2(g.x - to.x, g.z - to.z).length()
		print("OLDWALK %s %s at (%.1f, %.2f, %.1f) want y %.2f %.1fs" % [L[0], "ok" if off < 1.3 and absf(g.y - to.y) < .3 else "OFF", g.x, g.y, g.z, to.y, el])
		if dir != "" and str(L[0]) != "" and DisplayServer.get_name() != "headless":
			for _i in 20: await get_tree().process_frame
			RenderingServer.force_draw()
			get_viewport().get_texture().get_image().save_png(dir.path_join("walk_%s.png" % str(L[0]).trim_prefix("@")))
	get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
