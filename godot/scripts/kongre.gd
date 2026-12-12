# KONGRE (9.2, moved in 9.6): California's State Capitol and Capitol Park. Layout: godot/CITY_KIT.md "Sacramento".
# 9.6: it stands across the end of Capitol Mall now (z 0), dome dead centre, facing WEST down the mall at Tower Bridge.
#   the building   built in its old 9.2 numbers (front to the north at (-60, 60)), then turned, scaled by K and set down by
#                  _place(): grey granite ground floor with arches, white floors with pilasters, the portico, drum, dome
#   the park       wraps round it: SG (south: the 7.2 fountain + YAZI's shrine, where they always were), NG (north: the
#                  bronze bear), and across z 40 the BOOK GARDEN (C, the old Capitol block) + the rose garden (P)
# Squirrels live in the trees. One node, meshes merged per place; borrows materials + helpers from Sacramento.
class_name Kongre
extends Node

static var me: Kongre

const C := Vector2(-60, 60)                                  # the book garden (the Capitol's block until 9.6)
const F := Vector2(-60, 20)                                  # the fountain in the south garden
const G := Vector2(-60, -20)                                 # the bear in the north garden
const P := Vector2(-100, 60)                                 # the rose garden
const SG := Rect2(-73.5, 15.4, 27, 18.1)
const NG := Rect2(-73.5, -33.5, 27, 18.1)
const BODY := Rect2(-64.8, -14, 17.7, 28)                    # the walls, in the world (CityMap's building 42 gets this rect)
const PORT := Rect2(-68.61, -6.39, 4.71, 12.78)              # the portico
const ROOF := 13.4
const DRUM := Vector3(-56.06, 0, 0)
const QUEST_SPOT := Vector2(-73.0, 9.8)                      # open paving beside the steps (kept clear)
# the building's own plan (9.2's): turned a quarter, K times as big, its (-60, 60) set down at (OX, 0)
const K := 1.12
const OX := -59.2
const BODY0 := Rect2(-72.5, 55.0, 25.0, 15.8)
const PORT0 := Rect2(-65.7, 51.6, 11.4, 4.2)
const ROOF0 := 12.0
const DRUM0 := Vector3(-60, 0, 62.8)

const Y1 := 4.0                                              # top of the granite floor
const Y2 := 10.0                                             # top of the columns
const LAWN := Color("5f9048"); const PAVE := Color("ded6c6"); const WHITE := Color("f7f3e8"); const GRAN := Color("b9b8b6")

var s: Sacramento
var world: Node3D
var _rng := RandomNumberGenerator.new()
var _sq: Array = []
var _homes: Array = []                                       # Vector3(x, trunk radius, z): trees a squirrel can climb
var m_stone: StandardMaterial3D; var m_dim: StandardMaterial3D; var m_bay: StandardMaterial3D; var m_base: StandardMaterial3D
var m_port: StandardMaterial3D; var m_drum: StandardMaterial3D; var m_dome: StandardMaterial3D; var m_gold: StandardMaterial3D
var m_leaf: StandardMaterial3D; var m_frond: StandardMaterial3D

func _init() -> void: me = self

# ---------------------------------------------------------------- what other systems ask
# CityFix: cut the old Capitol, its sign, its two palms, the bench on the green (the fountain and the shrine stay)
static func jobs(fix: CityFix) -> void:
	fix._job(AABB(Vector3(-194.5, -.05, 5.55), Vector3(28.6, 26, 13.6)), ["Material_49", "Material_138", "Material_139", "Material_140"])
	fix._job(AABB(Vector3(-68.2, -.1, 55.6), Vector3(16.4, 24, 11.4)), ["Material_893", "Material_895", "Material_896", "Material_901"])
	fix._job(AABB(Vector3(-75, -.1, 45), Vector3(30, 14, 30)), ["Material_44", "Material_886", "Material_2198"])
	fix._job(AABB(Vector3(-72.2, .2, 8.4), Vector3(2.6, 1.4, 1.5)), ["Material_804"])
	fix._job(AABB(Vector3(-55.2, -.1, 13.2), Vector3(1.2, .3, 1.2)), ["Material_2236"])
	fix._job(AABB(Vector3(-63, 8.4, 39.5), Vector3(14.5, .8, 1)), ["Material_2412"])              # a loose wire hanging across the view of the dome
	fix._job(AABB(Vector3(-113.95, -.1, 47.4), Vector3(27, 1.2, 25)), ["Material_886", "Material_879", "Material_722", "Material_2262"])
	Bulvar.jobs(fix)                                          # 9.6: the mall, the Capitol's new ground, the towers' plots

# 9.4.1: two 7.2 blocks at the foot of Tower Bridge hid the dome from the deck (a 22 m tower and the one behind it):
# cut, a low lawn instead (VIEW; nothing tall may go there). CityMap parks their ids, like Sacramento's
const GONE := [[-188.0, 12.0], [-172.0, 12.0]]
const VIEW := Rect2(-192.5, 8.0, 26.0, 10.0)
static func is_gone(x: float, z: float) -> bool:
	for g in GONE:
		if absf(x - g[0]) < .1 and absf(z - g[1]) < .1: return true
	return false

static func is_old(x: float, z: float) -> bool: return absf(x + 60.0) < .1 and absf(z - 62.0) < .1

# the planted parts of the park (the 2 m of pavement round them stay the city's)
static func lawns() -> Array: return [Rect2(C, Vector2.ZERO).grow(13.5), SG, NG, Rect2(P, Vector2.ZERO).grow(13.5)]
static func in_park(x: float, z: float) -> bool:
	if VIEW.has_point(Vector2(x, z)): return true
	for r: Rect2 in lawns():
		if r.has_point(Vector2(x, z)): return true
	return false

# ---------------------------------------------------------------- build
func setup(w: Node3D, sac: Sacramento) -> void:
	world = w; s = sac; _rng.seed = 92
	if "--nokon" in OS.get_cmdline_user_args(): return           # dev: without all this (fps baseline)
	if s.m_flat == null: s._materials()
	_materials(); _capitol(); _forecourt(); _gardens(); _books(); _view_lawn(); _roses()
	var bul := Bulvar.new(); bul.name = "Bulvar"; add_child(bul); bul.setup(world, s, self); _squirrels()
	if Sehir.me:
		Sehir.spot(Vector3(-73.5, 1, -4), "kongre", "", "meet"); Sehir.spot(Vector3(-74, 1, 3), "kubbe", "", "meet")
		Sehir.spot(Vector3(-70.6, 1, 1), "sutun", "", "meet"); Sehir.spot(Vector3(-100, 1, 53.4), "gul", "", "meet")
		Sehir.spot(Vector3(-91.5, 1, 60), "sincap", "", "meet"); Sehir.spot(Vector3(-60, 1, 30), "bahce", "", "meet")
		Sehir.spot(Vector3(-140, 1, 2), "cimen", "", "meet"); Sehir.spot(Vector3(-60, 1, 51), "kitap", "", "meet")
	s._glow = -1.0; s._glow_tick()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cfkon="): _dev_shots(a.substr(8))     # dev: views -> DIR/kon_*.png (start with --at=-60,40,0)
		if a.begins_with("--cfbul="): bul.dev_shots(a.substr(8))

func _materials() -> void:
	var i := Sacramento._img(32, 32, Color.WHITE)
	for k in 4: i.fill_rect(Rect2i(0, k * 8 + 7, 32, 1), Color("ebe7dd"))
	var lit := Color("ffe9c4")
	m_stone = s._mat(i, Sacramento._img(8, 8, lit), .62)
	m_dim = s._mat(i, Sacramento._img(8, 8, lit), .34)
	# one bay of the white floors, four variants side by side: an arched window, a string course, a square one with a hood
	i = Sacramento._img(128, 96, Color("f7f3e8")); var e := Sacramento._img(128, 96, lit.darkened(.5))
	var sh := Color("d6cfbf"); var gl := Color("5b6670"); var gl2 := Color("76838c")
	for k in 4:
		var x := k * 32
		for yy: int in [0, 1]: i.fill_rect(Rect2i(x, 47 + yy, 32, 1), [sh, Color("c8c0ae")][yy])
		i.fill_rect(Rect2i(x, 0, 2, 96), Color("e7e1d3")); i.fill_rect(Rect2i(x + 30, 0, 2, 96), Color("e7e1d3"))
		# upper: frame, hood, sash
		i.fill_rect(Rect2i(x + 9, 14, 14, 25), sh); i.fill_rect(Rect2i(x + 7, 11, 18, 3), Color("cfc7b5")); i.fill_rect(Rect2i(x + 8, 39, 16, 2), Color("cfc7b5"))
		_pane(i, e, x + 11, 16, 10, 23, gl, gl2, false)
		# lower: the arched one
		_arch(i, x + 8, 57, 16, 34, sh); i.fill_rect(Rect2i(x + 7, 90, 18, 2), Color("cfc7b5"))
		_pane(i, e, x + 10, 59, 12, 31, gl, gl2, true)
	m_bay = s._mat(i, e, 1.0)
	# one bay of the granite floor: rusticated blocks, a dark arched window
	i = Sacramento._img(128, 64, Color("bcbbb9")); e = Sacramento._img(128, 64, lit.darkened(.68))
	for y in 8:
		i.fill_rect(Rect2i(0, y * 8 + 7, 128, 1), Color("a3a2a1"))
		for x in 8: i.fill_rect(Rect2i(x * 16 + (8 if y % 2 else 0), y * 8, 1, 7), Color("a9a8a7"))
	for k in 4:
		_arch(i, k * 32 + 8, 18, 16, 34, Color("8f8e8e")); _pane(i, e, k * 32 + 10, 20, 12, 31, gl.darkened(.15), gl, true)
	m_base = s._mat(i, e, 1.0)
	# the portico's ground floor, all five arches: window, door, the big door, door, window
	i = Sacramento._img(200, 64, Color("c9c8c5")); e = Sacramento._img(200, 64, lit.darkened(.6))
	for y in 8: i.fill_rect(Rect2i(0, y * 8 + 7, 200, 1), Color("b2b1ae"))
	for k in 5:
		var x := k * 40
		_arch(i, x + 6, 14, 28, 50, Color("6f6a68")); i.fill_rect(Rect2i(x + 3, 24, 4, 40), Color("dddcd8")); i.fill_rect(Rect2i(x + 33, 24, 4, 40), Color("dddcd8"))
		if k == 0 or k == 4: _pane(i, e, x + 12, 22, 16, 32, gl.darkened(.15), gl, true)
		else:
			var dw := 20 if k == 2 else 14
			_arch(i, x + 20 - dw / 2, 18, dw, 46, Color("6b3322"))
			for q: int in [0, 1]:
				var px := x + 20 - dw / 2 + 2 + q * (dw / 2 - 1)
				i.fill_rect(Rect2i(px, 26, dw / 2 - 3, 24), Color("a9b0a6")); e.fill_rect(Rect2i(px, 26, dw / 2 - 3, 24), Color("ffcf80"))
			i.fill_rect(Rect2i(x + 20 - dw / 2, 60, dw, 4), Color("c79a3c"))
	m_port = s._mat(i, e, 1.0)
	# the drum: a tall arched window between two flat pilasters
	i = Sacramento._img(32, 64, Color("f1ecdf")); e = Sacramento._img(32, 64, lit.darkened(.45))
	i.fill_rect(Rect2i(0, 0, 4, 64), Color("fbf8ef")); i.fill_rect(Rect2i(4, 0, 1, 64), sh)
	_arch(i, 10, 10, 16, 44, sh); _pane(i, e, 12, 12, 12, 42, gl, gl2, true)
	m_drum = s._mat(i, e, 1.0)
	i = Sacramento._img(16, 32, Color.WHITE); i.fill_rect(Rect2i(0, 0, 2, 32), Color("b9b0a6")); i.fill_rect(Rect2i(2, 0, 1, 32), Color("ffffff"))
	for k in 4: i.fill_rect(Rect2i(3, k * 8, 13, 1), Color("d2cac0"))
	m_dome = s._mat(i, Sacramento._img(8, 8, Color("6a5a48")), .5)
	m_gold = s._mat(Sacramento._img(8, 8, Color.WHITE), Sacramento._img(8, 8, Color("e0a030")), 1.1)
	# leaves: clean, two steps of light in small clumps (the vertex colour makes the species)
	i = Sacramento._img(32, 32, Color("e4e4e4"))
	for k in 34:
		var x := _rng.randi() % 30; var y := _rng.randi() % 30
		i.fill_rect(Rect2i(x, y, 3, 2), Color.WHITE if k % 2 else Color("c2c6c2"))
	m_leaf = s._mat(i)
	m_frond = LowPoly.tex_mat(ImageTexture.create_from_image(Sacramento._img(4, 4, Color.WHITE)), false, true)
	m_frond.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX; m_frond.metallic_specular = 0.0

static func _arch(i: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	var r := w * .5
	for yy in h:
		var hw := r if yy >= r else sqrt(maxf(0.0, r * r - (r - yy - .5) * (r - yy - .5)))
		i.fill_rect(Rect2i(int(round(x + r - hw)), y + yy, int(round(hw * 2.0)), 1), c)

func _pane(i: Image, e: Image, x: int, y: int, w: int, h: int, c: Color, c2: Color, arch: bool) -> void:
	var on := _rng.randf() < .62
	for img: Image in [i, e]:
		if img == e and not on: continue
		var col := c if img == i else Color("ffc978")
		if arch: _arch(img, x, y, w, h, col)
		else: img.fill_rect(Rect2i(x, y, w, h), col)
	i.fill_rect(Rect2i(x + 1, y + h / 2 + 2, w - 2, h / 2 - 3), c2)
	i.fill_rect(Rect2i(x, y + h / 2, w, 1), Color("efe9da")); i.fill_rect(Rect2i(x + w / 2, y + (5 if arch else 0), 1, h - (5 if arch else 0)), Color("efe9da"))

# a wall from p to q (left to right seen from outside) with n bays of a four-bay texture
func _face(b: LowPoly, m: Material, p: Vector2, q: Vector2, y0: float, y1: float, n: float, per := 4.0, col := Color.WHITE) -> void:
	var d := (q - p).normalized(); var nn := Vector3(-d.y, 0, d.x)
	if d.x > .5 or d.x < -.5: pass
	else: col = col * Color(.92, .92, .95)
	b.quad(m, Vector3(p.x, y0, p.y), Vector3(q.x, y0, q.y), Vector3(q.x, y1, q.y), Vector3(p.x, y1, p.y), -nn if nn.dot(Vector3((p.x + q.x) * .5 - C.x, 0, (p.y + q.y) * .5 - 63.0)) < 0.0 else nn, col, Rect2(0, 0, n / per, 1))

# a textured ring (n sides, reps windows round it)
func _ring(b: LowPoly, m: Material, c: Vector3, r0: float, r1: float, h: float, n: int, reps: float, col: Color) -> void:
	for k in n:
		var a0 := TAU * k / n; var a1 := TAU * (k + 1) / n
		var d0 := Vector3(cos(a0), 0, sin(a0)); var d1 := Vector3(cos(a1), 0, sin(a1)); var nn := (d0 + d1).normalized()
		nn = (nn + Vector3.UP * ((r0 - r1) / h)).normalized()
		var kk := .88 + .12 * absf(nn.x); var cc := Color(col.r * kk, col.g * kk, col.b * kk)
		b.quad(m, c + d1 * r0, c + d0 * r0, c + d0 * r1 + Vector3.UP * h, c + d1 * r1 + Vector3.UP * h, nn, cc, Rect2(reps * k / n, 0, reps / n, 1))

func _rbox(b: LowPoly, m: Material, r: Rect2, y0: float, y1: float, col: Color, solid := false, skip := 32) -> void:
	var c := r.get_center(); b.box(m, Vector3(c.x, (y0 + y1) * .5, c.y), Vector3(r.size.x, y1 - y0, r.size.y), col, 0.0, solid, .25, skip)

func _column(b: LowPoly, p: Vector3, r: float, h: float, sides := 8, caps := true) -> void:
	if caps:
		b.box(m_stone, p + Vector3(0, .12, 0), Vector3(r * 2.7, .24, r * 2.7), WHITE)
		b.cyl(m_stone, p + Vector3(0, h - .62, 0), r * .9, r * 1.35, .46, sides, Color("e9e1cc"), false, false)
		b.box(m_stone, p + Vector3(0, h - .08, 0), Vector3(r * 2.9, .16, r * 2.9), WHITE, 0.0, false, 0.0, 0)
	b.cyl(m_stone, p, r, r * .86, h, sides, WHITE, false, false)

# the finished mesh + its colliders, from the old plan to where it stands now
func _place(b: LowPoly, nm: String) -> void:
	var R := Basis(Vector3.UP, PI * .5); var T := Transform3D(R.scaled(Vector3.ONE * K), Vector3(OX, 0, 0)) * Transform3D(Basis(), Vector3(60, 0, -60))
	var sh := b._shapes.duplicate(); b._shapes.clear()
	var mi := b.commit(world, nm); mi.transform = T
	var body := StaticBody3D.new(); body.name = nm + "Solid"
	for q in sh:
		var x: Transform3D = q[1]; var g: Shape3D = q[0]
		if g is BoxShape3D: g.size *= K
		elif g is CylinderShape3D: g.radius *= K; g.height *= K
		elif g is ConvexPolygonShape3D: g.points = PackedVector3Array(Array(g.points).map(func(p: Vector3): return p * K))
		var cs := CollisionShape3D.new(); cs.shape = g; cs.transform = Transform3D(R * x.basis, T * x.origin); body.add_child(cs)
	world.add_child(body)

func _capitol() -> void:
	var b := LowPoly.new(); var B := BODY0; var x0 := B.position.x; var x1 := B.end.x; var zf := B.position.y; var zb := B.end.y
	var bay := B.size.x / 11.0; var zr := zf + .8                # zr: the front wall between the pavilions and the portico
	var xa := x0 + bay * 2.0; var xb := x1 - bay * 2.0
	for lv in [[m_base, 0.0, Y1], [m_bay, Y1, Y2]]:
		var m: Material = lv[0]; var y0: float = lv[1]; var y1: float = lv[2]
		_face(b, m, Vector2(xa, zf), Vector2(x0, zf), y0, y1, 2); _face(b, m, Vector2(x1, zf), Vector2(xb, zf), y0, y1, 2)          # pavilions
		_face(b, m, Vector2(xb, zr), Vector2(xa, zr), y0, y1, 7)
		_face(b, m, Vector2(x0, zf), Vector2(x0, zb), y0, y1, 7); _face(b, m, Vector2(x1, zb), Vector2(x1, zf), y0, y1, 7)
		_face(b, m, Vector2(x0, zb), Vector2(x1, zb), y0, y1, 11)
		for x: float in [xa, xb]: b.box(m_dim if y0 > 0.0 else s.m_conc, Vector3(x, (y0 + y1) * .5, zf + .4), Vector3(.04, y1 - y0, .8), WHITE if y0 > 0.0 else GRAN)
	# a ledge between granite and white, pilasters, the entablature, the cornice, the parapet with the roof inside
	var ring := func(g: float, a: float, c: float, col: Color, m: Material) -> void:
		_rbox(b, m, Rect2(x0 - g, zf - g, bay * 2.0 + g * 2.0, 2.0 + g), a, c, col, false, 0); _rbox(b, m, Rect2(xb - g, zf - g, bay * 2.0 + g * 2.0, 2.0 + g), a, c, col, false, 0)
		_rbox(b, m, Rect2(x0 - g, zr - g, B.size.x + g * 2.0, zb - zr + g * 2.0), a, c, col, false, 0)
	ring.call(.16, Y1 - .22, Y1 + .1, Color("d9d6cd"), m_stone)
	ring.call(.12, Y2, Y2 + .95, WHITE, m_stone)
	ring.call(.3, Y2 + .95, Y2 + 1.12, Color("cfc6b2"), m_dim); ring.call(.55, Y2 + 1.12, Y2 + 1.34, WHITE, m_stone)
	ring.call(-.2, Y2 + 1.34, ROOF0, Color("eee8d9"), m_dim)
	_rbox(b, s.m_flat, B.grow_individual(-.7, -1.6, -.7, -.7), ROOF0 - .1, ROOF0 + .02, Color("b9bab8"))
	for k in 12:
		var x := x0 + bay * k
		if x < PORT0.position.x - .1 or x > PORT0.end.x + .1:
			var z := zf if (x < xa + .1 or x > xb - .1) else zr
			b.box(m_stone, Vector3(clampf(x, x0 + .22, x1 - .22), (Y1 + Y2) * .5, z - .08), Vector3(.46, Y2 - Y1, .3), WHITE)
			b.box(m_stone, Vector3(clampf(x, x0 + .22, x1 - .22), Y2 - .25, z - .12), Vector3(.62, .34, .4), Color("e9e1cc"))
		b.box(m_stone, Vector3(clampf(x, x0 + .22, x1 - .22), (Y1 + Y2) * .5, zb + .08), Vector3(.46, Y2 - Y1, .3), WHITE)
	for k in 8:
		for x: float in [x0 - .08, x1 + .08]: b.box(m_stone, Vector3(x, (Y1 + Y2) * .5, clampf(zf + B.size.y / 7.0 * k, zf + .22, zb - .22)), Vector3(.3, Y2 - Y1, .46), WHITE)
	s._solid(b, B.grow_individual(0, -.8, 0, 0), 0, ROOF0); s._solid(b, Rect2(x0, zf, bay * 2.0, 1), 0, ROOF0); s._solid(b, Rect2(xb, zf, bay * 2.0, 1), 0, ROOF0)

	# ---- the portico: granite arches, eight columns (paired at the ends), the pediment
	var R := PORT0; var pz := R.position.y; var cx := C.x
	_rbox(b, s.m_conc, R, 0, Y1 - .25, Color("c9c8c5"), true, 32 + 8)
	b.quad(m_port, Vector3(R.end.x, .9, pz), Vector3(R.position.x, .9, pz), Vector3(R.position.x, Y1 - .25, pz), Vector3(R.end.x, Y1 - .25, pz), Vector3(0, 0, -1), Color.WHITE, Rect2(0, .012, 1, .985))
	_rbox(b, m_stone, R.grow_individual(.2, .2, .2, 0), Y1 - .25, Y1 + .1, Color("e3e0d6"), false, 0)
	for o: float in [-5.25, -4.4, -2.72, -.92, .92, 2.72, 4.4, 5.25]:
		_column(b, Vector3(cx + o, Y1 + .1, pz + .62), .37, Y2 - Y1 - .1)
		var cs := CylinderShape3D.new(); cs.radius = .37; cs.height = Y2 - Y1; b._shapes.append([cs, Transform3D(Basis(), Vector3(cx + o, (Y1 + Y2) * .5, pz + .62))])
	for o: float in [-5.25, 5.25]: _column(b, Vector3(cx + o, Y1 + .1, pz + 2.6), .37, Y2 - Y1 - .1)
	for g in [[-4.4, -2.72], [-2.72, -.92], [-.92, .92], [.92, 2.72], [2.72, 4.4]]:                             # the balustrade
		var gw: float = g[1] - g[0] - .7; var gx: float = cx + (g[0] + g[1]) * .5
		b.box(m_stone, Vector3(gx, Y1 + .86, pz + .55), Vector3(gw, .14, .3), WHITE, 0.0, false, 0.0, 0); b.box(m_stone, Vector3(gx, Y1 + .2, pz + .55), Vector3(gw, .2, .3), WHITE)
		for k in 4: b.box(m_dim, Vector3(gx - gw * .5 + gw * (k + .5) / 4.0, Y1 + .5, pz + .55), Vector3(.12, .6, .12), Color("e6dfce"))
	# the great door above, its little pediment and the golden seal
	b.box(s.m_flat, Vector3(cx, Y1 + 1.5, zr - .05), Vector3(1.7, 2.9, .2), Color("7a3a26")); b.box(s.m_lit, Vector3(cx, Y1 + 1.6, zr - .16), Vector3(1.0, 2.0, .06), Color("a9b0a6"))
	b.box(s.m_flat, Vector3(cx, Y1 + 1.6, zr - .2), Vector3(.14, 2.1, .06), Color("7a3a26"))
	b.prism(m_stone, PackedVector2Array([Vector2(-1.4, 0), Vector2(1.4, 0), Vector2(0, .6)]), Vector3(cx, Y1 + 3.7, zr - .3), Vector3.RIGHT, Vector3.UP, Vector3.BACK, .3, WHITE)
	b.cyl(m_gold, Vector3(cx, Y1 + 3.12, zr - .22), .3, .3, .46, 8, Color("e8b63c"))
	# entablature + pediment; the gable runs back into the attic
	_rbox(b, m_stone, R.grow_individual(.1, .1, .1, 0), Y2, Y2 + .95, WHITE, true, 0)
	_rbox(b, m_dim, R.grow_individual(.3, .3, .3, 0), Y2 + .95, Y2 + 1.12, Color("cfc6b2"), false, 0)
	_rbox(b, m_stone, R.grow_individual(.6, .6, .6, 0), Y2 + 1.12, Y2 + 1.34, WHITE, false, 0)
	var hw := R.size.x * .5 + .6; var py := Y2 + 1.34; var ph := 2.35
	b.prism(m_dim, PackedVector2Array([Vector2(-hw + .5, 0), Vector2(hw - .5, 0), Vector2(0, ph - .22)]), Vector3(cx, py, pz - .05), Vector3.RIGHT, Vector3.UP, Vector3.BACK, 6.0, Color("efe8d8"), true)
	for sg: float in [-1.0, 1.0]:
		b.prism(m_stone, PackedVector2Array([Vector2(sg * hw, 0), Vector2(sg * (hw - .9), 0), Vector2(0, ph - .34), Vector2(0, ph)]), Vector3(cx, py, pz - .6), Vector3.RIGHT, Vector3.UP, Vector3.BACK, .62, WHITE)
		b.quad(s.m_flat, Vector3(cx + sg * hw, py + .02, pz - .6), Vector3(cx + sg * hw, py + .02, pz + 6), Vector3(cx, py + ph + .02, pz + 6), Vector3(cx, py + ph + .02, pz - .6), Vector3(sg * .4, 1, 0).normalized(), Color("c3c2bd"))
	# the sculpture: Minerva in the middle, two seated figures a side, getting smaller
	for f in [[0.0, 1.62], [-1.15, 1.15], [1.15, 1.15], [-2.2, .86], [2.2, .86], [-3.25, .5], [3.25, .5]]:
		var fx: float = cx + f[0]; var fh: float = f[1]
		b.cyl(m_stone, Vector3(fx, py, pz - .22), .34 * minf(1.0, fh), .17, fh * .74, 5, Color("fffbf0"), false, true)
		b.box(m_stone, Vector3(fx, py + fh * .84, pz - .22), Vector3(.24, .26, .24), Color("fffbf0"), 0.0, false, 0.0, 0)
		if fh > .8: b.box(m_stone, Vector3(fx + (.3 if f[0] >= 0.0 else -.3), py + fh * .42, pz - .24), Vector3(.5, .16, .2), Color("fffbf0"), 0.0, false, 0.0, 0)
	# the steps: five treads, one solid ramp under them, granite cheeks
	for k in 5: _rbox(b, s.m_conc, Rect2(cx - 6.6, 48.9 + k * .42, 13.2, 51.65 - 48.9 - k * .42), .18 * k, .18 * (k + 1), Color("d6d3cb") if k % 2 else Color("c6c3bb"))
	for sg: float in [-1.0, 1.0]: _rbox(b, s.m_conc, Rect2(cx + sg * 6.85 - .25, 49.5, .5, 2.1), 0, 1.25, Color("b9b8b6"), true)
	var ramp := ConvexPolygonShape3D.new(); var rp := PackedVector3Array()
	for x: float in [cx - 6.6, cx + 6.6]: rp.append_array([Vector3(x, 0, 48.6), Vector3(x, .9, 50.7), Vector3(x, .9, 51.7), Vector3(x, 0, 51.7)])
	ramp.points = rp; b._shapes.append([ramp, Transform3D()])
	b.box(s.m_conc, Vector3(cx, .12, 60.2), Vector3(26.0, .24, 21.4), Color("cfcabf"))                  # a plinth round the walls
	_place(b, "Capitol")

	# ---- the attic, the statues on it, the drum, the dome
	var d := DRUM0; var at := Rect2(cx - 6.7, 56.3, 13.4, 13.2)
	_rbox(b, m_stone, at, ROOF0 - .2, ROOF0 + 1.1, Color("f0eadb"), true, 32); _rbox(b, m_stone, at.grow(.2), ROOF0 + 1.1, ROOF0 + 1.32, WHITE, false, 0)
	for sx: float in [-1.0, 1.0]:                                # riders on rearing horses
		var h := Vector3(cx + sx * 6.0, ROOF0 + 1.32, 57.0); var sc := Color("fffaf0")
		b.box(m_stone, h + Vector3(0, .15, 0), Vector3(1.5, .3, .9), WHITE)
		b.beam(m_stone, h + Vector3(sx * -.5, .75, 0), h + Vector3(sx * .4, 1.2, 0), .42, .42, sc); b.beam(m_stone, h + Vector3(sx * .35, 1.15, 0), h + Vector3(sx * .62, 1.75, 0), .26, .28, sc)
		b.beam(m_stone, h + Vector3(sx * .6, 1.72, 0), h + Vector3(sx * .92, 1.58, 0), .2, .2, sc)
		for q: float in [-.14, .14]:
			b.beam(m_stone, h + Vector3(sx * -.5, .3, q), h + Vector3(sx * -.42, .8, q), .14, .14, sc); b.beam(m_stone, h + Vector3(sx * .4, 1.05, q), h + Vector3(sx * .85, .95, q), .12, .12, sc)
		b.beam(m_stone, h + Vector3(sx * -.1, 1.1, 0), h + Vector3(sx * -.16, 1.8, 0), .3, .34, sc); b.box(m_stone, h + Vector3(sx * -.17, 1.95, 0), Vector3(.22, .24, .22), sc)
		b.beam(m_stone, h + Vector3(sx * -.1, 1.65, 0), h + Vector3(sx * .55, 1.95, .1), .1, .1, sc)
	var y := ROOF0 + 1.32
	_ring(b, m_stone, d + Vector3.UP * y, 5.25, 5.05, 2.2, 24, 8, Color("f4efe2")); y += 2.2
	b.cyl(m_stone, d + Vector3.UP * y, 5.3, 5.3, .28, 24, WHITE); y += .28
	_ring(b, m_drum, d + Vector3.UP * y, 3.75, 3.75, 3.7, 20, 20, Color("e4dfd2"))
	for k in 20:
		var a := TAU * (k + .5) / 20.0; _column(b, d + Vector3(cos(a) * 4.72, y, sin(a) * 4.72), .2, 3.7, 5, false)
		b.box(m_stone, d + Vector3(cos(a) * 4.72, y + 3.52, sin(a) * 4.72), Vector3(.52, .36, .52), Color("e9e1cc"), -a)
	y += 3.7
	_under_ring(b, d + Vector3.UP * y, 3.7, 5.15, Color("cbc3b2"))
	b.cyl(m_stone, d + Vector3.UP * y, 5.05, 5.1, .65, 24, WHITE, false, false); y += .65
	b.cyl(m_stone, d + Vector3.UP * y, 5.4, 5.4, .2, 24, WHITE); _under_ring(b, d + Vector3.UP * y, 5.05, 5.4, Color("b9b09d")); y += .2
	for k in 24:                                                  # the gallery's balustrade
		var a := TAU * (k + .5) / 24.0; b.box(m_dim, d + Vector3(cos(a) * 5.1, y + .3, sin(a) * 5.1), Vector3(.18, .6, .3), Color("e6dfce"), -a)
	_ring(b, m_stone, d + Vector3.UP * (y + .58), 5.2, 5.2, .14, 24, 8, WHITE); _ring(b, m_dim, d + Vector3.UP * y, 5.0, 5.0, .6, 24, 8, Color("d8d1c0"))
	_ring(b, m_drum, d + Vector3.UP * y, 4.0, 3.95, 3.5, 20, 20, Color("fbf7ec")); y += 3.5
	b.cyl(m_stone, d + Vector3.UP * y, 4.15, 4.35, .4, 20, WHITE); _under_ring(b, d + Vector3.UP * y, 3.9, 4.16, Color("b9b09d")); y += .4
	b.cyl(m_stone, d + Vector3.UP * y, 3.95, 3.85, .75, 20, Color("f0eadb")); y += .75
	var rr := 3.72; var dh := 4.5; var n := 6
	for k in n:
		var t0 := PI * .5 * k / n; var t1 := PI * .5 * (k + 1) / n
		_ring(b, m_dome, d + Vector3.UP * (y + sin(t0) * dh), rr * cos(t0), maxf(.02, rr * cos(t1)), dh * (sin(t1) - sin(t0)), 20, 20, Color("6b5f57").lightened(.03 * k))
	y += dh - .25
	b.cyl(m_stone, d + Vector3.UP * y, 1.25, 1.1, .5, 10, WHITE); y += .5
	b.cyl(s.m_lit, d + Vector3.UP * y, .42, .42, 1.8, 8, Color("8f9aa0"), false, false)
	for k in 8:
		var a := TAU * (k + .5) / 8.0; b.cyl(m_stone, d + Vector3(cos(a) * .82, y, sin(a) * .82), .12, .1, 1.8, 5, WHITE, false, false)
	y += 1.8
	_under_ring(b, d + Vector3.UP * y, .1, 1.02, Color("b9b09d")); b.cyl(m_stone, d + Vector3.UP * y, 1.02, 1.1, .28, 10, WHITE); y += .28
	for q in [[.92, .84, .35], [.84, .58, .4], [.58, .2, .35], [.14, .12, .3], [.2, .4, .16], [.4, .4, .2], [.4, .12, .24]]:      # the gold cap and the ball
		b.cyl(m_gold, d + Vector3.UP * y, q[0], q[1], q[2], 10, Color("c99a35") if y < 31.0 else Color("f2c445")); y += q[2]
	for c in [[5.3, ROOF0 + 1.3, ROOF0 + 7.5], [4.1, ROOF0 + 7.5, ROOF0 + 14.0], [2.6, ROOF0 + 14.0, ROOF0 + 17.5]]:
		var cs := CylinderShape3D.new(); cs.radius = c[0]; cs.height = c[2] - c[1]; b._shapes.append([cs, Transform3D(Basis(), d + Vector3.UP * (c[1] + c[2]) * .5)])
	_place(b, "CapitolDome")


# the paving before the steps: the name stone, two flags, evergreens, benches, lamps; everything looks down the mall
func _forecourt() -> void:
	var b := LowPoly.new(); var W := -PI * .5
	s._top(b, Rect2(-75.4, -14.6, 10.8, 29.2), .085, PAVE, s.m_pave, 3.6)
	for z: float in [-12.3, 12.3]: _cone(b, -67.2, z, 6.4, Color("3f6b41"))
	for z: float in [-9.0, 9.0]: s._bench(b, -67.4, z, W); s._lamp(b, -70.2, z * .9 + signf(z) * 2.2)
	b.commit(world, "CapitolFront")
	_flag(Vector3(-70.4, 0, -13.4), true, W); _flag(Vector3(-70.4, 0, 13.4), false, W)
	_stone(Vector3(-73.6, 0, -9.9), "KONGRE BİNASI · 1874", 3.6, W)

func _under_ring(b: LowPoly, c: Vector3, r0: float, r1: float, col: Color) -> void:
	for k in 20:
		var d0 := Vector3.RIGHT.rotated(Vector3.UP, TAU * k / 20.0); var d1 := Vector3.RIGHT.rotated(Vector3.UP, TAU * (k + 1) / 20.0)
		b.quad(m_dim, c + d0 * r0, c + d1 * r0, c + d1 * r1, c + d0 * r1, Vector3.DOWN, col)

# a low name stone facing the mall
func _stone(p: Vector3, text: String, w: float, yaw := PI) -> void:
	var b := LowPoly.new(); b.box(s.m_conc, p + Vector3(0, .4, 0), Vector3(w + .4, .8, .5), Color("cfcabf"), yaw, true, .25); b.commit(world, "KonStone")
	s._sign(text, p + Vector3(sin(yaw) * .27, .18, cos(yaw) * .27), yaw, w, {"px": 16, "bold": true, "fg": Color("4a3b2a"), "bg": Color("e9e2d2"), "thick": .05, "night": true})

# 9.4.3: the city of Antalya's own flag (our own little emblem, not the municipality's logo): the fluted minaret (Yivli
# Minare) between the sun and the Taurus mountains, over the sea, on white. text = with ANTALYA on the sea
static func antalya_img(text := true) -> Image:
	var i := Sacramento._img(96, 64, Color("fbfaf5"))
	var sea := Color("12a5b5"); var brick := Color("b5573a"); var dark := Color("8c3f2a")
	Kit.p_circle(i, 27, 22, 10.5, Color("f5a623")); Kit.p_circle(i, 27, 22, 8.0, Color("ffc94a"))
	for k: Array in [[62, 15], [74, 22], [86, 13]]:                # the mountains behind the bay
		for y in range(43 - int(k[1]), 43):
			var w: int = y - (43 - int(k[1])); i.fill_rect(Rect2i(int(k[0]) - w, y, w * 2 + 1, 1).intersection(Rect2i(0, 0, 96, 64)), Color("9cc9d6") if k[1] != 22 else Color("7fb6c8"))
	i.fill_rect(Rect2i(0, 43, 96, 21), sea)
	for x in 96:                                                  # two lines of waves
		i.fill_rect(Rect2i(x, 42 + int(roundf(1.4 * sin(x * .52))), 1, 4), sea); i.fill_rect(Rect2i(x, 47 + int(roundf(1.2 * sin(x * .52 + 1.6))), 1, 1), Color("bfeaf0"))
	i.fill_rect(Rect2i(41, 34, 14, 10), brick); i.fill_rect(Rect2i(41, 34, 14, 1), dark)      # the square base
	i.fill_rect(Rect2i(43, 13, 10, 21), brick); for x: int in [45, 48, 51]: i.fill_rect(Rect2i(x - 1, 13, 1, 21), dark)      # the flutes
	i.fill_rect(Rect2i(41, 11, 14, 2), dark); i.fill_rect(Rect2i(45, 7, 6, 4), brick)         # the balcony, the top
	for k in 5: i.fill_rect(Rect2i(45 + k / 2, 6 - k, 6 - (k / 2) * 2, 1), Color("3c6470"))
	if text:
		var t := Kit.text_image("ANTALYA", {"px": 16, "bold": true, "fg": Color.WHITE, "pad": 0}); t = t.get_region(t.get_used_rect())
		i.blend_rect(t, Rect2i(Vector2i.ZERO, t.get_size()), Vector2i(48 - t.get_width() / 2, 56 - t.get_height() / 2))
	return i

func _flag(p: Vector3, city: bool, yaw := PI) -> void:
	var b := LowPoly.new()
	b.cyl(s.m_flat, p, .07, .045, 9.0, 6, Color("e6e6e6"), true); b.cyl(m_gold, p + Vector3.UP * 9.0, .1, .04, .2, 6, Color("f2c445"))
	var i := Sacramento._img(48, 32, Color("f6f3ea"))
	if city: i = antalya_img()
	else:                                                        # California: star, bear, red stripe
		i.fill_rect(Rect2i(0, 27, 48, 5), Color("b5292f")); i.fill_rect(Rect2i(8, 4, 2, 6), Color("b5292f")); i.fill_rect(Rect2i(6, 6, 6, 2), Color("b5292f"))
		var br := Color("7a4a2c")
		i.fill_rect(Rect2i(14, 12, 18, 7), br); i.fill_rect(Rect2i(30, 10, 7, 6), br); i.fill_rect(Rect2i(36, 12, 3, 3), br); i.fill_rect(Rect2i(31, 9, 2, 2), br)
		for xx: int in [14, 19, 26, 30]: i.fill_rect(Rect2i(xx, 18, 3, 5), br)
		i.fill_rect(Rect2i(10, 23, 28, 2), Color("5c8a48"))
	i.generate_mipmaps()
	var m := LowPoly.tex_mat(ImageTexture.create_from_image(i), false, true); m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX; m.metallic_specular = 0.0
	for k in 3:
		var za := sin(k * 1.5) * .16; var zb := sin((k + 1) * 1.5) * .16; var xa := .06 + k * .85; var xb := xa + .85
		var R := Basis(Vector3.UP, yaw); b.quad(m, p + R * Vector3(xa, 7.1, -za), p + R * Vector3(xb, 7.1, -zb), p + R * Vector3(xb, 8.8, -zb), p + R * Vector3(xa, 8.8, -za), R * Vector3(0, 0, 1), Color.WHITE, Rect2(k / 3.0, 0, 1.0 / 3.0, 1))
	var mi := b.commit(world, "KonFlag"); mi.visibility_range_end = 200.0
	if Sehir.me and city: Sehir.spot(p + Vector3.UP, "bayrak", "", "meet")

# ---------------------------------------------------------------- trees (trunk colliders only)
func _trunk(b: LowPoly, x: float, z: float, r: float, h: float, col: Color, top := .55) -> void:
	b.cyl(s.m_flat, Vector3(x, 0, z), r * 1.35, r, h * .12, 7, col, false, false); b.cyl(s.m_flat, Vector3(x, h * .12, z), r, r * top, h * .88, 7, col, false, false)
	var c := CylinderShape3D.new(); c.radius = r; c.height = 3.4; b._shapes.append([c, Transform3D(Basis(), Vector3(x, 1.7, z))])
	_homes.append(Vector3(x, r, z))

# a ring of leaves whose faces all lean to the sky, so the shade side stays green
func _lf(b: LowPoly, c: Vector3, r0: float, r1: float, h: float, n: int, col: Color, top := false, ct := Color.WHITE) -> void:
	for i in n:
		var d0 := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / n); var d1 := Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 1) / n)
		var g := (d0 + d1).normalized(); var nn := (g + Vector3.UP * ((r0 - r1) / h)).normalized(); var k := .88 + .12 * absf(g.x)
		var v := [c + d0 * r0, c + d1 * r0, c + d1 * r1 + Vector3.UP * h, c + d0 * r1 + Vector3.UP * h]; var lit := (g * .75 + Vector3.UP).normalized()
		var st := b._st(m_leaf); var uv := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]; var flip: bool = (v[1] - v[0]).cross(v[2] - v[0]).dot(nn) > 0.0
		for q: int in ([0, 2, 1, 0, 3, 2] if flip else [0, 1, 2, 0, 2, 3]):
			st.set_normal(lit); st.set_color(Color(col.r * k, col.g * k, col.b * k)); st.set_uv(uv[q]); st.add_vertex(v[q])
		if top: b.tri(m_leaf, c + Vector3.UP * h, v[3], v[2], Vector3.UP, ct)

# one clump of leaves: a dark belly and a lighter crown
func _puff(b: LowPoly, p: Vector3, r: float, h: float, col: Color, n := 7) -> void:
	_lf(b, p, r * .45, r, h * .34, n, col.darkened(.22))
	_lf(b, p + Vector3.UP * h * .34, r, r * .82, h * .3, n, col)
	_lf(b, p + Vector3.UP * h * .64, r * .82, r * .3, h * .36, n, col.lightened(.07), true, col.lightened(.12))

func _cedar(b: LowPoly, x: float, z: float, h: float) -> void:            # the giants before the Capitol: flat dark shelves
	_trunk(b, x, z, .5, h * .94, Color("7b5440"), .3)
	for t in 7:
		var f := t / 6.0; var y := h * (.3 + .66 * f); var R := h * (.3 - .24 * f); var k := 4 if t < 5 else (3 if t == 5 else 1)
		for q in k:
			var a := t * 1.1 + TAU * q / k + _rng.randf_range(-.2, .2); var rr := R * .56 if k > 1 else 0.0
			var p := Vector3(x + cos(a) * rr, y + _rng.randf_range(-.35, .35), z + sin(a) * rr)
			var c: Color = [Color("4a7a55"), Color("42704f"), Color("568a58")][_rng.randi() % 3]; var pr := R * .62 + .25
			_lf(b, p, pr * .4, pr, .3, 6, c.darkened(.25)); _lf(b, p + Vector3.UP * .3, pr, pr * .25, .75, 6, c, true, c.lightened(.06))
			if k > 1 and q % 2 == 0: b.beam(s.m_flat, Vector3(x, y - .9, z), p + Vector3(0, .1, 0), .16, .16, Color("7b5440"))

func _oak(b: LowPoly, x: float, z: float, h: float, col: Color) -> void:
	_trunk(b, x, z, .42, h * .5, Color("74593f"), .7)
	for q in 4:
		var a := TAU * q / 4.0 + .5; var p := Vector3(x + cos(a) * h * .2, h * _rng.randf_range(.38, .48), z + sin(a) * h * .2)
		b.beam(s.m_flat, Vector3(x, h * .3, z), p + Vector3.UP * h * .06, .2, .2, Color("74593f")); _puff(b, p, h * .24, h * .34, col.lightened(_rng.randf_range(-.04, .06)))
	_puff(b, Vector3(x, h * .58, z), h * .27, h * .42, col.lightened(.04), 8)

func _magnolia(b: LowPoly, x: float, z: float, h: float) -> void:
	_trunk(b, x, z, .3, h * .3, Color("8a8377"), .8)
	var c := Color("3f7048"); _puff(b, Vector3(x, h * .2, z), h * .31, h * .55, c, 8); _puff(b, Vector3(x, h * .34, z), h * .27, h * .66, c.lightened(.04), 7)
	for k in 16:
		var a := k * 2.4; var t := k / 16.0; var r := h * lerpf(.3, .17, t)
		b.box(s.m_flat, Vector3(x + cos(a) * r, h * (.34 + .42 * t), z + sin(a) * r), Vector3(.3, .2, .3), Color("fff6ea"), a, false, 0.0, 0)

func _orange(b: LowPoly, x: float, z: float) -> void:
	_trunk(b, x, z, .13, 1.6, Color("7a5a40"), .8); _puff(b, Vector3(x, 1.2, z), 1.15, 2.1, Color("4f8a45"))
	for k in 9:
		var a := k * 2.4; b.box(s.m_flat, Vector3(x + cos(a) * 1.04, 1.8 + (k % 4) * .28, z + sin(a) * 1.04), Vector3(.2, .2, .2), Color("ff9a2e"), a, false, 0.0, 0)

func _cone(b: LowPoly, x: float, z: float, h: float, col: Color) -> void:
	_trunk(b, x, z, .16, h * .3, Color("74593f")); _lf(b, Vector3(x, .35, z), h * .13, h * .2, h * .16, 7, col.darkened(.15))
	_lf(b, Vector3(x, .35 + h * .16, z), h * .2, h * .13, h * .36, 7, col); _lf(b, Vector3(x, .35 + h * .52, z), h * .13, 0.0, h * .44, 7, col.lightened(.06))

func _palm(b: LowPoly, x: float, z: float, h: float) -> void:             # Washington fan palms: tall, thin, a dry skirt
	var lean := Vector3(_rng.randf_range(-.35, .35), 0, _rng.randf_range(-.35, .35)); var o := Vector3(x, 0, z)
	b.cyl(s.m_flat, o, .24, .17, h * .5, 6, Color("9a8468"), false, false); b.beam(s.m_flat, o + Vector3.UP * h * .48, o + lean + Vector3.UP * h, .26, .26, Color("8f7a60"))
	var c := CylinderShape3D.new(); c.radius = .24; c.height = 3.4; b._shapes.append([c, Transform3D(Basis(), o + Vector3.UP * 1.7)])
	var t := o + lean + Vector3.UP * h
	b.cyl(s.m_flat, t - Vector3.UP * 1.5, .34, .5, 1.3, 6, Color("a98e62"), false, false)
	for k in 12:
		var up := k % 3; var a := TAU * k / 12.0 + lean.x; var d := Vector3(cos(a), 0, sin(a)); var sd := Vector3(-d.z, 0, d.x)
		var g: Color = [Color("6a9a4c"), Color("5c8c48"), Color("79a855")][up]
		var m1: Vector3 = t + d * 1.0 + Vector3.UP * [.95, .3, -.25][up]; var e: Vector3 = t + d * [1.5, 2.05, 1.7][up] + Vector3.UP * [1.2, -.15, -1.1][up]
		b.quad(m_frond, t - sd * .1, t + sd * .1, m1 + sd * .5, m1 - sd * .5, (Vector3.UP + d * .3).normalized(), g); b.tri(m_frond, m1 - sd * .5, m1 + sd * .5, e, (Vector3.UP + d * .6).normalized(), g.darkened(.08))

func _elm(b: LowPoly, x: float, z: float) -> void:
	_trunk(b, x, z, .17, 4.2, Color("7c6650"), .8); var g: Color = [Color("6f9f4c"), Color("84a850"), Color("c79a3e")][_rng.randi() % 3]
	_puff(b, Vector3(x, 3.7, z), 1.75, 3.3, g, 7)

# a tree's name on a little post (Capitol Park really labels its trees); yaw = the way it faces
func _label(x: float, z: float, yaw: float, id: String, tr: String, en: String) -> void:
	var b := LowPoly.new(); b.beam(s.m_flat, Vector3(x, 0, z), Vector3(x, .75, z), .08, .08, Color("5c5348")); var mi := b.commit(world, "KonLabel"); mi.visibility_range_end = 40.0
	s._sign("%s · %s" % [tr, en], Vector3(x, .62, z) + Vector3(sin(yaw), 0, cos(yaw)) * .05, yaw, 1.15 + .05 * (tr.length() + en.length() - 8), {"px": 16, "fg": Color("fff4dc"), "bg": Color("2f5a40"), "thick": .05})
	if Sehir.me: Sehir.spot(Vector3(x, 1, z) + Vector3(sin(yaw), 0, cos(yaw)) * .9, id, tr)

# ---------------------------------------------------------------- paths + beds
func _ribbon(b: LowPoly, pts: PackedVector2Array, w: float, y := .08) -> void:
	for i in pts.size() - 1:
		var p := pts[i]; var q := pts[i + 1]; var t0 := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized().orthogonal() * w * .5
		var t1 := (pts[mini(i + 2, pts.size() - 1)] - p).normalized().orthogonal() * w * .5
		b.quad(s.m_pave, Vector3(p.x + t0.x, y, p.y + t0.y), Vector3(q.x + t1.x, y, q.y + t1.y), Vector3(q.x - t1.x, y, q.y - t1.y), Vector3(p.x - t0.x, y, p.y - t0.y), Vector3.UP, PAVE, Rect2(0, 0, p.distance_to(q) / 3.0, w / 3.0))

func _curve(a: Vector2, m: Vector2, c: Vector2, n := 8) -> PackedVector2Array:
	var o := PackedVector2Array()
	for k in n + 1:
		var t := float(k) / n; o.append(a.lerp(m, t).lerp(m.lerp(c, t), t))
	return o

func _disc(b: LowPoly, c: Vector2, r: float, y: float, col: Color, m: Material = null) -> void:
	for k in 20:
		var d0 := Vector2.from_angle(TAU * k / 20.0); var d1 := Vector2.from_angle(TAU * (k + 1) / 20.0)
		b.tri(m if m else s.m_pave, Vector3(c.x, y, c.y), Vector3(c.x + d0.x * r, y, c.y + d0.y * r), Vector3(c.x + d1.x * r, y, c.y + d1.y * r), Vector3.UP, col, Vector2.ZERO, d0 * r / 3.0, d1 * r / 3.0)

func _bed(b: LowPoly, r: Rect2, cols: Array, n: int) -> void:
	_rbox(b, m_leaf, r, 0, .3, Color("4d7a3f"))
	for k in n:
		var p := r.position + Vector2(_rng.randf_range(.12, .88), _rng.randf_range(.12, .88)) * r.size
		b.box(s.m_flat, Vector3(p.x, .36, p.y), Vector3(.2, .18, .2), cols[k % cols.size()], _rng.randf() * PI)

# the lawn at the foot of the bridge: grass, a path, flower beds, two benches, all low (the dome shows over it)
func _view_lawn() -> void:
	var b := LowPoly.new(); var c := VIEW.get_center()
	s._top(b, VIEW, .06, LAWN, m_leaf, 3.0)
	s._top(b, Rect2(VIEW.position.x, c.y - 1.0, VIEW.size.x, 2.0), .08, PAVE, s.m_pave, 2.4)
	s._top(b, Rect2(c.x - 1.0, VIEW.position.y, 2.0, VIEW.size.y), .085, PAVE, s.m_pave, 2.4)
	var tul := [Color("ff5a6a"), Color("ffd35a"), Color("ffffff"), Color("ff8ac0")]
	for sx: float in [-1.0, 1.0]: _bed(b, Rect2(c.x + sx * 4.4 - 2.2, VIEW.end.y - 1.9, 4.4, 1.2), tul, 14); s._bench(b, c.x + sx * 4.4, c.y + 1.7, PI)
	b.commit(world, "BridgeLawn")

# the gardens on both sides of the building, the same plan mirrored: a walk in from the mall's kerb, a round square, a walk out
func _gardens() -> void:
	var b := LowPoly.new(); var tul := [Color("ff5a6a"), Color("ffd35a"), Color("ffffff"), Color("ff8ac0")]
	for o: Vector2 in [F, G]:
		var sg := signf(o.y); var r := SG if sg > 0.0 else NG
		s._top(b, r, .06, LAWN, m_leaf, 3.0)
		s._top(b, Rect2(-75.5, o.y - 1.3, 31, 2.6), .08, PAVE, s.m_pave, 2.6); s._top(b, Rect2(o.x - 1.3, minf(o.y, sg * 35.5), 2.6, 15.5), .085, PAVE, s.m_pave, 2.6)
		_disc(b, o, 4.6, .1, PAVE)
		for sx: float in [-1.0, 1.0]:
			_bed(b, Rect2(o.x + sx * 2.2 - .5, o.y + sg * 9.6 - 2.5, 1.0, 5.0), tul, 14)
			for dz: float in [-2.3, 2.3]: _palm(b, o.x + sx * 12.2, o.y + dz, 11.0 + _rng.randf_range(-.6, .9))
			s._lamp(b, o.x + sx * 8.0, o.y + sg * 2.0)
		for a: float in [PI * .25, PI * .75, -PI * .25, -PI * .75]:         # benches round the middle, looking at it
			if sg > 0.0 and absf(a) > 1.6 or sg < 0.0 and absf(a) < 1.6: continue
			var p := o + Vector2(sin(a), cos(a)) * 5.4; s._bench(b, p.x, p.y, a + PI)
	_disc(b, Vector2(-70, 28), 3.6, .09, PAVE)
	_cedar(b, -49.4, 30.6, 13.2); _oak(b, -50.2, 16.6, 7.6, Color("cf9a3a")); _magnolia(b, -54.6, 27.2, 6.2); _orange(b, -65.2, 32.2); _orange(b, -71.6, 22.8 + .6)
	_cedar(b, -49.8, -30.6, 14.0); _magnolia(b, -71.2, -31.2, 6.2); s._redwood(b, -64.6, -31.6, 13.0); _homes.append(Vector3(-64.6, .35, -31.6)); _oak(b, -50.2, -16.6, 7.6, Color("5f8f45")); _orange(b, -71.6, -23.6); _orange(b, -54.4, -27.0)
	# the bear: California's, in bronze, on a granite block
	var B := Vector3(G.x, 0, G.y); var br := Color("7a5230"); var f := s.m_flat
	b.box(s.m_conc, B + Vector3(0, .5, 0), Vector3(3.4, 1.0, 1.7), Color("b9b8b6"), 0.0, true, .25, 0)
	b.box(f, B + Vector3(.1, 1.95, 0), Vector3(1.9, .85, .85), br, 0.0, true, 0.0, 0); b.box(f, B + Vector3(-.45, 2.32, 0), Vector3(.8, .4, .74), br.lightened(.06), 0.0, false, 0.0, 0)
	b.box(f, B + Vector3(-1.15, 2.2, 0), Vector3(.7, .62, .6), br.lightened(.04), 0.0, false, 0.0, 0); b.box(f, B + Vector3(-1.6, 2.08, 0), Vector3(.36, .3, .32), br.lightened(.14), 0.0, false, 0.0, 0)
	for z: float in [-.24, .24]: b.box(f, B + Vector3(-1.0, 2.58, z), Vector3(.14, .2, .18), br, 0.0, false, 0.0, 0)
	for q in [[-.62, .27], [-.5, -.27], [.8, .27], [.95, -.27]]: b.box(f, B + Vector3(q[0], 1.28, q[1]), Vector3(.34, .62, .3), br.darkened(.1), 0.0, false, 0.0, 0)
	b.commit(world, "CapitolGardens")
	_label(-52.2, 29.4, -PI * .25, "sedir", "SEDİR", "cedar"); _label(-57.2, 29.0, -PI * .5, "manolya", "MANOLYA", "magnolia")
	_label(-70.6, 18.6, -PI * .5, "palmiye", "PALMİYE", "palm"); _label(-60.0, -22.6, PI, "ayi", "AYI", "bear")

# C: the book garden, where the Capitol stood until 9.6: an open-air reading room. A big stone book in the middle, shelves in
# a ring round it, tables to read at, a little tea stall, old trees in the corners
func _books() -> void:
	var b := LowPoly.new(); var o := C; var f := s.m_flat; var wood := Color("a8713f"); var woodd := Color("7c5230")
	s._top(b, Rect2(o, Vector2.ZERO).grow(13.5), .06, LAWN, m_leaf, 3.0); _disc(b, o, 8.6, .09, PAVE)
	for d: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]: _ribbon(b, PackedVector2Array([o + d * 8.2, o + d * 15.4]), 2.6, .085)
	# the open book
	b.box(s.m_conc, Vector3(o.x, .45, o.y), Vector3(3.6, .9, 2.4), Color("cfcabf"), 0.0, true, .25, 0)
	for sg: float in [-1.0, 1.0]:
		var u := Vector3(sg * .95, .3, 0); var c := Vector3(o.x, 1.12, o.y) + u * .85; var nn := Vector3(-sg * .3, .95, 0).normalized()
		b.beam(f, Vector3(o.x, 1.0, o.y), Vector3(o.x, 1.0, o.y) + u * 1.75, 2.0, .12, Color("b5292f")) ; b.beam(f, Vector3(o.x, 1.14, o.y), Vector3(o.x, 1.14, o.y) + u * 1.65, 1.8, .16, Color("fbf6e6"))
		for q in 6:
			var m := c + Vector3(0, .115, -.62 + q * .25); var h := u * (.6 if q % 3 != 2 else .4)
			b.quad(f, m - h + Vector3(0, 0, .04), m + h + Vector3(0, 0, .04), m + h - Vector3(0, 0, .04), m - h - Vector3(0, 0, .04), nn, Color("6b6560"))
	# eight shelves of books, open to the middle
	var books := [Color("d8503c"), Color("3c6ea8"), Color("e8a23c"), Color("4f8a5c"), Color("8a5aa0"), Color("f0e6d0"), Color("2f8f9a")]
	for q in 8:
		var a := PI * .125 + q * PI * .25; var d := Vector3(sin(a), 0, cos(a)); var r := Vector3(d.z, 0, -d.x); var at := Vector3(o.x, .08, o.y) + d * 7.4; var yaw := a
		b.box(f, at + d * .2 + Vector3.UP * .95, Vector3(2.2, 1.9, .06), woodd, yaw, false, 0.0, 0)
		for sg: float in [-1.0, 1.0]: b.box(f, at + r * sg * 1.1 + Vector3.UP * .95, Vector3(.08, 1.9, .46), wood, yaw)
		for y: float in [.12, .72, 1.32, 1.94]: b.box(f, at + Vector3.UP * y, Vector3(2.28, .07, .5), wood, yaw, false, 0.0, 0)
		for y: float in [.16, .76, 1.36]:
			var x := -.98
			while x < .95:
				var w := _rng.randf_range(.09, .17); var h := _rng.randf_range(.32, .46)
				if _rng.randf() > .12: b.box(f, at + r * (x + w * .5) + Vector3.UP * (y + h * .5), Vector3(w - .015, h, .3), books[_rng.randi() % books.size()], yaw)
				x += w
		b.box(f, at + Vector3.UP * 2.05, Vector3(2.5, .1, .8), Color("5f9a8c"), yaw, false, 0.0, 0); b.shape_box(at + Vector3.UP * 1.0, Vector3(2.3, 2.0, .5), yaw)
	# reading tables with four stools, under the shelves' ring
	for a: float in [0.0, PI * .5, PI, PI * 1.5]:
		var p := o + Vector2(sin(a + PI * .25), cos(a + PI * .25)) * 4.2; var P3 := Vector3(p.x, .09, p.y)
		b.cyl(f, P3, .1, .08, .74, 6, Color("3d4148"), false, false); b.cyl(f, P3 + Vector3.UP * .72, .62, .62, .07, 10, wood, false); b.box(f, P3 + Vector3(.12, .82, 0), Vector3(.34, .05, .24), books[int(a)], a + .4)
		var cs := CylinderShape3D.new(); cs.radius = .55; cs.height = .8; b._shapes.append([cs, Transform3D(Basis(), P3 + Vector3.UP * .4)])
		for q in 3: var d2 := Vector3(cos(a + q * TAU / 3.0), 0, sin(a + q * TAU / 3.0)) * 1.0; b.cyl(f, P3 + d2, .2, .22, .44, 7, Color("d8a05a"))
	# the corners: trees, lamps, benches; the tea stall on the street side
	_oak(b, o.x - 11.0, o.y + 11.0, 9.5, Color("5f8f45")); _oak(b, o.x + 11.0, o.y + 11.0, 9.0, Color("d8a33c")); _magnolia(b, o.x + 11.2, o.y - 10.6, 6.0); _cedar(b, o.x - 11.2, o.y - 10.8, 11.5)
	for sg: float in [-1.0, 1.0]: s._lamp(b, o.x + sg * 2.2, o.y - 11.6); s._lamp(b, o.x + sg * 2.2, o.y + 11.6); s._bench(b, o.x + sg * 11.6, o.y + 4.4, -sg * PI * .5); s._bench(b, o.x + sg * 11.6, o.y - 4.4, -sg * PI * .5)
	var t := Vector3(o.x + 5.6, .06, o.y - 11.2)
	b.box(f, t + Vector3.UP * .5, Vector3(2.6, 1.0, 1.0), Color("b5292f"), 0.0, true); b.box(f, t + Vector3.UP * 1.03, Vector3(2.8, .08, 1.2), Color("f3e9d2"), 0.0, false, 0.0, 0)
	for x: float in [-1.25, 1.25]: b.box(f, t + Vector3(x, 1.2, .5), Vector3(.08, 2.4, .08), woodd)
	for q in 6: b.beam(f, t + Vector3(-1.25 + q * .5, 2.5, .6), t + Vector3(-1.25 + q * .5, 2.2, -.9), .5, .05, Color("b5292f") if q % 2 else Color("fbf6e6"))
	for x: float in [-.7, -.4, -.1]: b.cyl(f, t + Vector3(x, 1.07, -.1), .07, .09, .16, 6, Color("a8321e"))
	b.cyl(f, t + Vector3(.7, 1.07, 0), .2, .14, .5, 8, Color("d9b25a"))                                          # the samovar
	b.commit(world, "BookGarden")
	_stone(Vector3(o.x - 5.4, 0, o.y - 12.4), "KİTAP BAHÇESİ · BOOK GARDEN", 5.0)
	s._sign("ÇAY", t + Vector3(0, .25, -.56), PI, 1.1, {"px": 16, "bold": true, "fg": Color("fff6e0"), "bg": Color("b5292f"), "thick": .04, "night": true})

# P: the rose garden
func _roses() -> void:
	var b := LowPoly.new(); var o := P
	s._top(b, Rect2(o, Vector2.ZERO).grow(13.5), .06, LAWN, m_leaf, 3.0)
	_disc(b, o, 7.0, .09, PAVE)
	var loop := PackedVector2Array()
	for k in 25: loop.append(o + Vector2.from_angle(TAU * k / 24.0) * 11.3)
	_ribbon(b, loop, 1.7)
	for d: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]: _ribbon(b, PackedVector2Array([o + d * 6.6, o + d * 15.4]), 2.4, .085)
	# eight beds in a ring, a colour each, and a round one in the middle with a rose trellis
	var cols := [Color("e0283c"), Color("ff8ab8"), Color("fff3ea"), Color("ffcf4a"), Color("e0283c"), Color("ff9a6a"), Color("fff3ea"), Color("d84a9a")]
	for k in 8:
		var a0 := TAU * k / 8.0 + .2; var a1 := TAU * (k + 1) / 8.0 - .2
		if k % 2 == 0: a0 += .12
		else: a1 -= .12
		for q in 3:
			var t0 := lerpf(a0, a1, q / 3.0); var t1 := lerpf(a0, a1, (q + 1) / 3.0); var pts := PackedVector2Array()
			for v in [[t0, 3.4], [t0, 5.6], [t1, 5.6], [t1, 3.4]]: pts.append(o + Vector2.from_angle(v[0]) * float(v[1]))
			b.prism(m_leaf, pts, Vector3.ZERO, Vector3.RIGHT, Vector3.BACK, Vector3.UP, .42, Color("477a3e"), false, [] if q == 1 else [])
		for q in 13:
			var p := o + Vector2.from_angle(lerpf(a0, a1, _rng.randf_range(.06, .94))) * _rng.randf_range(3.6, 5.4)
			var rc: Color = cols[k]; b.box(s.m_flat, Vector3(p.x, .52, p.y), Vector3(.24, .22, .24), rc if q % 3 else rc.darkened(.12), _rng.randf() * PI)
	b.cyl(s.m_conc, Vector3(o.x, 0, o.y), 1.5, 1.5, .5, 10, Color("d8d0c0"), true); b.cyl(m_leaf, Vector3(o.x, .5, o.y), 1.25, .9, .35, 8, Color("477a3e"))
	b.cyl(m_leaf, Vector3(o.x, .8, o.y), .55, .12, 2.6, 6, Color("4f8a45"))
	for k in 22: b.box(s.m_flat, Vector3(o.x + cos(k * 2.4) * lerpf(.56, .16, k / 22.0), .95 + k * .11, o.y + sin(k * 2.4) * lerpf(.56, .16, k / 22.0)), Vector3(.2, .18, .2), [Color("e0283c"), Color("ff8ab8")][k % 2], k, false, 0.0, 0)
	# white arches with roses over the four ways in
	for d: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		var sd := d.orthogonal(); var c := o + d * 8.0; var w := Color("fbf8ef"); var yaw := atan2(d.x, d.y)
		for sg: float in [-1.45, 1.45]:
			var q := c + sd * sg; b.box(s.m_flat, Vector3(q.x, 1.25, q.y), Vector3(.14, 2.5, .6), w, yaw, true)
		for k in 5:
			var a0 := PI * k / 5.0; var a1 := PI * (k + 1) / 5.0
			var u0 := c + sd * -cos(a0) * 1.45; var u1 := c + sd * -cos(a1) * 1.45
			b.beam(s.m_flat, Vector3(u0.x, 2.5 + sin(a0) * .9, u0.y), Vector3(u1.x, 2.5 + sin(a1) * .9, u1.y), .6 if absf(d.x) > .5 else .6, .14, w)
			b.box(m_leaf, Vector3(u0.x, 2.66 + sin(a0) * .9, u0.y), Vector3(.7, .34, .7), Color("4f8a45"), a0); b.box(s.m_flat, Vector3(u0.x, 2.86 + sin(a0) * .9, u0.y), Vector3(.26, .2, .26), cols[k], a0)
	# the old trees in the corners and the small ones between the beds and the ring path
	s._redwood(b, o.x - 11.6, o.y - 11.2, 16.0); _homes.append(Vector3(o.x - 11.6, .35, o.y - 11.2)); _oak(b, o.x + 11.2, o.y - 11.2, 10.5, Color("d8a33c"))
	_oak(b, o.x - 11.2, o.y + 11.2, 9.5, Color("5f8f45")); _cedar(b, o.x + 11.4, o.y + 11.2, 12.6); _cone(b, o.x - 12.4, o.y + 4.4, 5.6, Color("4a7a4a"))
	_oak(b, o.x + 6.5, o.y + 6.5, 6.0, Color("c8542e")); _magnolia(b, o.x - 6.5, o.y + 6.5, 5.6); _orange(b, o.x - 6.4, o.y - 6.4); _orange(b, o.x + 6.4, o.y - 6.4)
	for d: Vector2 in [Vector2.LEFT, Vector2.DOWN]:
		for sg: float in [-2.2, 2.2]: var q := o + d * 13.0 + d.orthogonal() * sg; _palm(b, q.x, q.y, 11.5)
	for k in 4:
		var a := PI * .25 + k * PI * .5 + .42; var p := o + Vector2(sin(a), cos(a)) * 9.7; s._bench(b, p.x, p.y, a)
		a -= .84; p = o + Vector2(sin(a), cos(a)) * 9.7; s._lamp(b, p.x, p.y)
	b.commit(world, "RoseGarden")
	_label(o.x - 9.4, o.y - 9.0, PI * .25, "sekoya", "SEKOYA", "redwood"); _label(o.x + 8.2, o.y + 5.0, PI * .5, "akcaagac", "AKÇAAĞAÇ", "maple")
	_label(o.x + 1.9, o.y - 9.0, PI, "gul", "GÜL BAHÇESİ", "rose garden")

# ---------------------------------------------------------------- squirrels: hop about under their tree, run up it when she comes
func _squirrels() -> void:
	var b := LowPoly.new(); var f := s.m_flat; var c := Color("a0622f"); var hold := Node3D.new(); world.add_child(hold)
	b.box(f, Vector3(0, .13, 0), Vector3(.15, .16, .3), c, 0.0, false, 0.0, 0); b.box(f, Vector3(0, .25, .18), Vector3(.13, .13, .15), c, 0.0, false, 0.0, 0)
	b.box(f, Vector3(0, .1, .05), Vector3(.11, .12, .22), Color("f0dcc0"), 0.0, false, 0.0, 0); b.box(f, Vector3(0, .23, .27), Vector3(.05, .05, .04), Color("2a1c14"), 0.0, false, 0.0, 0)
	for x: float in [-.045, .045]: b.box(f, Vector3(x, .34, .14), Vector3(.035, .07, .03), c, 0.0, false, 0.0, 0)
	b.beam(f, Vector3(0, .14, -.14), Vector3(0, .34, -.26), .12, .12, Color("b87840")); b.beam(f, Vector3(0, .32, -.25), Vector3(0, .48, -.16), .15, .13, Color("c88a50"))
	var mi := b.commit(hold, "Squirrel"); var mesh := mi.mesh; hold.queue_free()
	for n in 8:
		var h: Vector3 = _homes[(n * 5 + 3) % _homes.size()] if n > 3 else _homes[[1, 3, 2, 4][n] % _homes.size()]
		var q := MeshInstance3D.new(); q.mesh = mesh; q.visibility_range_end = 45.0; q.scale = Vector3.ONE * 1.35; world.add_child(q)
		var g := Vector2(h.x + 1.5, h.z + .5); q.position = Vector3(g.x, .07, g.y)
		_sq.append({"n": q, "h": h, "p": g, "to": g, "t": _rng.randf_range(.5, 3.0), "y": 0.0, "up": false})

var _acc := 0.0
func _process(dt: float) -> void:
	_acc += dt
	if _acc < 1.0 / 15.0 or _sq.is_empty(): return
	var d := _acc; _acc = 0.0
	var t := world.get_node_or_null("Torii") as Node3D
	if t == null: return
	var her := Vector2(t.global_position.x, t.global_position.z)
	if her.distance_to(Vector2(-76, 26)) > 92.0: return
	for q: Dictionary in _sq:
		var h: Vector3 = q["h"]; var tree := Vector2(h.x, h.z); var p: Vector2 = q["p"]; var n: MeshInstance3D = q["n"]
		var near := her.distance_to(tree) < 5.0 or her.distance_to(p) < 4.0
		if near: q["up"] = true
		elif q["up"] and her.distance_to(tree) > 8.5 and q["y"] > 0.0: q["up"] = false; q["t"] = _rng.randf_range(1.0, 3.0)
		if q["up"] or q["y"] > 0.0:
			var dir := (p - tree).normalized() if p.distance_to(tree) > .05 else Vector2.RIGHT; var foot := tree + dir * (h.y + .12)
			if p.distance_to(foot) > .15 and q["y"] <= 0.0: _hop(q, foot, 5.0, d)
			else:
				q["p"] = foot; q["y"] = clampf(q["y"] + (4.0 if q["up"] else -2.4) * d, 0.0, 3.1); q["to"] = foot
				n.position = Vector3(foot.x, .07 + q["y"], foot.y)
				n.basis = (Basis(Vector3.UP, atan2(-dir.x, -dir.y)) * Basis(Vector3.RIGHT, -PI * .5 if q["up"] else PI * .5) if q["y"] > 0.0 else Basis(Vector3.UP, atan2(dir.x, dir.y))).scaled(Vector3.ONE * 1.35)
			continue
		if p.distance_to(q["to"]) > .1: _hop(q, q["to"], 2.2, d); continue
		q["t"] -= d; n.rotation.x = -.35 if fmod(q["t"], 1.6) > .7 else 0.0                                   # sits up, nibbles
		if q["t"] <= 0.0:
			q["t"] = _rng.randf_range(.8, 3.5); q["to"] = tree + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(.9, 2.3)

func _hop(q: Dictionary, to: Vector2, v: float, d: float) -> void:
	var p: Vector2 = q["p"]; var dir := (to - p).normalized(); p = p.move_toward(to, v * d); q["p"] = p
	var n: MeshInstance3D = q["n"]; n.position = Vector3(p.x, .07 + absf(sin(p.distance_to(to) * 5.0)) * .14, p.y)
	n.basis = Basis(Vector3.UP, atan2(dir.x, dir.y)).scaled(Vector3.ONE * 1.35)

func _exit_tree() -> void: me = null

# ---------------------------------------------------------------- dev: [name, camera, target, hour]
func _dev_shots(dir: String) -> void:
	await get_tree().create_timer(6.0).timeout
	var views := [["front", Vector3(-60, 2.2, 33), Vector3(-60, 14, 60), 13.0], ["photo", Vector3(-60, 3, 4), Vector3(-60, 13, 60), 13.0], ["mall", Vector3(-80, 2.4, 1.5), Vector3(-56, 9, 34), 16.0],
		["aerial", Vector3(-104, 52, -4), Vector3(-72, 2, 46), 13.0], ["roses", Vector3(-100, 4.2, 43), Vector3(-100, 1.5, 62), 13.0], ["roses2", Vector3(-112, 7, 50), Vector3(-72, 8, 63), 15.0],
		["back", Vector3(-34, 12, 92), Vector3(-60, 13, 62), 13.0], ["steps", Vector3(-53.6, 2.2, 45.2), Vector3(-61, 6.5, 53), 13.0], ["bridge", Vector3(-186, 5.2, 2), Vector3(-90, 8, 24), 13.0],
		["deck", Vector3(-206, 6.0, 1), Vector3(-90, 9, 46), 13.0], ["lawn", Vector3(-196, 7, 1), Vector3(-178, 0, 14), 13.0], ["mall2", Vector3(-160, 3, 2.6), Vector3(-100, 5, 6), 13.0], ["night", Vector3(-60, 2.2, 14), Vector3(-60, 13, 60), 22.0], ["night2", Vector3(-112, 7, 50), Vector3(-72, 9, 63), 22.0], ["dome", Vector3(-72, 24, 40), Vector3(-60, 21, 62), 13.0]]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--konviews="): var keep := a.substr(11).split(","); views = views.filter(func(v): return v[0] in keep)
	var cam := Camera3D.new(); cam.fov = 60.0; cam.far = 600.0; world.add_child(cam)
	for v in views:
		if SkyCycle.me and SkyCycle.me._pin_h != float(v[3]): SkyCycle.me._pin_h = float(v[3]); await get_tree().create_timer(1.0).timeout
		cam.global_position = v[1]; cam.look_at(v[2]); cam.make_current()
		for n in get_tree().root.find_children("*", "CanvasLayer", true, false): (n as CanvasLayer).visible = false
		for _i in 40: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(dir.path_join("kon_%s.png" % v[0]))
	print("KONSHOTS done")
	get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
