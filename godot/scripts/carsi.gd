# ÇARŞI (9.7): downtown grows north. New ground between the old city's last row (z -180) and the hills: six blocks on z -220,
# a green corner by the river, the street z -240 behind them and K CADDESİ in front (z -200): no cars, trees, and a tram.
#   (-140,-220) ARENA, the round glass hall + its square      (-60,-220) KATEDRAL, two towers and a dome
#   (-100,-220) / (-20,-220) / (60,-220) shops, the cinema, murals, gardens      (20,-220) PAZAR YERİ, the market hall
# This file owns the numbers (CityMap, main and the checks ask the statics), the buildings, the tram and its three stops.
class_name Carsi
extends Node

const Z0 := -204.5; const Z1 := -195.5                       # K Caddesi, wall to wall of the pavements
const RAIL_Z := -200.0
const ARENA := Vector2(-140, -220.5); const ARENA_R := 12.2
const DOM := Rect2(-69.5, -231.5, 19, 23)                    # the cathedral, its steps not counted
const HALL := Rect2(9, -228, 22, 14)                         # the market's roof
const GREEN := Rect2(-191, -234, 25, 28)                     # the river garden
# id, footprint, height, wall, windows, word, sign. A row of shops on K Caddesi (their fronts z -206.9), houses on the street behind
const BLD := [
	["c1", Rect2(-113.4, -218.4, 8.6, 11.5), 10.2, "b5674c", "3c4a58"], ["c2", Rect2(-104.6, -218.4, 8.2, 11.5), 13.4, "e8d9b4", "4d6472"], ["c3", Rect2(-96.2, -218.4, 9.6, 11.5), 10.2, "4f9a94", "2f4f5c"],
	["c4", Rect2(-113.4, -233.1, 12.4, 9.6), 16.6, "d8c3a0", "4a5560"], ["c5", Rect2(-98.6, -233.1, 12.0, 9.6), 10.2, "8d7aa8", "3a3e55"],
	["sinema", Rect2(-33.4, -221.4, 12.6, 14.5), 12.0, "c94f5c", ""], ["d2", Rect2(-20.6, -218.4, 7.0, 11.5), 10.2, "e9e2d0", "50687a"], ["d3", Rect2(-13.4, -218.4, 6.8, 11.5), 13.4, "d98b4a", "45505c"],
	["d4", Rect2(-33.4, -233.1, 16.4, 7.4), 10.2, "c8bda6", "4a5864"],
	["e1", Rect2(46.6, -218.4, 9.2, 11.5), 13.4, "5f88b0", "2f4058"], ["e2", Rect2(56.0, -218.4, 8.2, 11.5), 10.2, "f0dfb0", "52645a"], ["e3", Rect2(64.4, -218.4, 9.0, 11.5), 16.6, "a8503f", "3f3a40"],
	["e4", Rect2(46.6, -233.1, 13.0, 9.6), 10.2, "d6cdbb", "4a6070"], ["e5", Rect2(61.4, -233.1, 12.0, 9.6), 13.4, "7fa36a", "34453c"]]
# the tram's stops, west to east: id, x, sign, English
const STOPS := [["arena", -140.0, "ARENA", "the arena"], ["katedral", -60.0, "KATEDRAL", "the cathedral"], ["pazar", 20.0, "PAZAR YERİ", "the market"]]
const TREES := [-150.5, -129.5, -112.0, -105.5, -94.5, -88.0, -72.5, -47.5, -32.0, -25.5, -14.5, -8.0, 8.0, 32.0, 48.0, 54.5, 65.5, 72.0]
const LAMP_X := [-154.2, -125.8, -114.2, -85.8, -74.2, -45.8, -34.2, -5.8, 5.8, 34.2, 45.8, 74.2]

static var me: Carsi
func _init() -> void: me = self
func _exit_tree() -> void: if me == self: me = null

# ---------------------------------------------------------------- the numbers
# CityMap.surface: what is here, -1 = not ours
static func surf(x: float, z: float) -> int:
	if z >= Z1 or z < -244.5 or x < CityMap.GRID_X0 or x > CityMap.GRID_X1: return -1
	if inside(x, z): return CityMap.BUILDING
	if z > Z0: return -1 if absf(x - roundf(x / 40.0) * 40.0) <= CityMap.ROAD_HW and x > -165.0 and x < 85.0 else CityMap.PLAZA
	if GREEN.has_point(Vector2(x, z)): return CityMap.PARK
	if Rect2(4.5, -235.5, 31, 31).has_point(Vector2(x, z)) or Rect2(-155.5, -235.5, 31, 31).has_point(Vector2(x, z)): return CityMap.PLAZA if z < Z0 - 3.0 and z > -232.5 and absf(x - 20.0) < 12.5 or Vector2(x, z).distance_to(ARENA) < ARENA_R + 1.5 else CityMap.SIDEWALK
	return -1
static func inside(x: float, z: float) -> bool:
	return z < Z0 and z > -236.0 and (DOM.has_point(Vector2(x, z)) or Vector2(x, z).distance_to(ARENA) <= ARENA_R)
# the buildings the CITY KIT may dress (shopfronts, awnings, signs): [x, z, hw, hd, h]
static func baked() -> Array:
	return BLD.map(func(t): var r: Rect2 = t[1]; return [r.get_center().x, r.get_center().y, r.size.x * .5, r.size.y * .5, t[2]])
static func blocks() -> Array:                               # the minimap
	var o := baked().map(func(b): return b.slice(0, 4)); var d := DOM.get_center()
	return o + [[d.x, d.y, DOM.size.x * .5, DOM.size.y * .5], [ARENA.x, ARENA.y, ARENA_R * .75, ARENA_R * .75]]
static func lamps() -> Array:
	var o := []
	for i in LAMP_X.size(): o.append([LAMP_X[i], 0.0, -206.0]); o.append([LAMP_X[i], 0.0, -234.4])
	return o
static func solids() -> Array:                               # for the checks: [name, Rect2]
	return [["katedral", DOM], ["arena", Rect2(ARENA, Vector2.ZERO).grow(ARENA_R * .7)]]

# ---------------------------------------------------------------- build
var s: Sacramento; var k: Kongre; var world: Node3D; var hud: Hud; var p: CharacterBody3D
var trees: Array = []                                        # Vector3(x, trunk radius, z)
var _rng := RandomNumberGenerator.new()
func setup(w: Node3D, pl: CharacterBody3D, h: Hud) -> void:
	world = w; p = pl; hud = h; s = Sacramento.me; k = Kongre.me; _rng.seed = 97
	if "--nocarsi" in OS.get_cmdline_user_args() or k == null or Bulvar.me == null: return          # dev: the fps baseline
	_ground(); _shops(); _cinema(); _arena(); _cathedral(); _market(); _street(); _murals(); _tram_build()
	for q in [[-140, -207, "arena"], [-60, -206.5, "katedral"], [20, -212, "pazar"], [-28, -205.6, "sinema"], [-60, -203.4, "tramvay"], [-178, -219, "nehir"]]: if Sehir.me: Sehir.spot(Vector3(q[0], 1, q[1]), q[2], "", "meet")
	for r: Rect2 in [DOM.grow(1.5), HALL.grow(1.0), GREEN.grow(.5), Rect2(-193, RAIL_Z - 2.4, 292, 4.8)]: CityMap.keep_rect(r, "carsi")
	for q in STOPS: CityMap.keep_rect(Rect2(q[1] - 6.0, -206.4, 12.0, 4.4), "carsi")
	CityMap.keep_clear(ARENA.x, ARENA.y, ARENA_R + 2.4, "carsi"); CityMap.keep_rect(Rect2(-149, -208.5, 18, 5), "carsi")
	for t: Vector3 in trees: CityMap.keep_clear(t.x, t.z, 1.0, "carsi")
	s._glow = -1.0; s._glow_tick()
	if "--tramcheck" in OS.get_cmdline_user_args(): _dev_tram()
	for a in OS.get_cmdline_user_args(): if a.begins_with("--cfcar="): _dev_shots(a.substr(8))      # dev: views -> DIR/car_*.png (start with --at=-60,-203,0)

# a sign that is only drawn from `far` metres on (Sacramento's: 160)
func _sg(text: String, at: Vector3, yaw: float, w: float, opts: Dictionary, far := 90.0) -> void:
	var n := MeshInstance3D.new(); n.mesh = Kit.sign(text, w, 0.0, opts); n.position = at; n.rotation.y = yaw; n.visibility_range_end = far; world.add_child(n)

func _ground() -> void:
	var m: Material = CityFix.me._mats.get("Material_141"); var b := LowPoly.new(); var f := s.m_flat; var white := Color("ece9dd"); var fc := PackedVector3Array()
	var pave := func(r: Rect2, col := Color.WHITE) -> void:
		var a := Vector3(r.position.x, .03, r.position.y); var c := Vector3(r.end.x, .03, r.end.y); var ne := Vector3(c.x, .03, a.z); var sw := Vector3(a.x, .03, c.z)
		b.tri(m, a, ne, c, Vector3.UP, col, r.position / 31.0, Vector2(c.x, a.z) / 31.0, r.end / 31.0); b.tri(m, a, c, sw, Vector3.UP, col, r.position / 31.0, r.end / 31.0, Vector2(a.x, c.z) / 31.0); fc.append_array([a, ne, c, a, c, sw])
	for x: float in CityMap.PX: pave.call(Rect2(maxf(x - 15.5, CityMap.GRID_X0), -235.5, minf(31.0, x + 15.5 - CityMap.GRID_X0), 31))
	# K Caddesi: warm stone, a darker band along both edges, the rails in the middle
	var x0 := CityMap.GRID_X0
	for lx: float in CityMap.ROAD_X + [CityMap.GRID_X1 + 4.5]:
		pave.call(Rect2(x0, Z0, lx - 4.5 - x0, Z1 - Z0), Color("f2dfc4"))
		for z: float in [Z0 + .25, Z1 - .75]: s._top(b, Rect2(x0, z, lx - 4.5 - x0, .5), .034, Color("b98a66"))
		x0 = lx + 4.5
	for z: float in [RAIL_Z - .72, RAIL_Z + .72]:
		s._top(b, Rect2(-154, z - .16, 186, .32), .036, Color("6a655f")); s._top(b, Rect2(-154, z - .05, 186, .1), .05, Color("c8ccd0"))
	# the streets behind: dashes, and a zebra over each street where K Caddesi crosses it
	for lx: float in CityMap.ROAD_X:
		var z := -236.0
		while z < -207.0: s._top(b, Rect2(lx - .08, z, .16, 2.2), .03, white); z += 4.6
		for q in 9: for e: float in [-203.2, -198.2]: s._top(b, Rect2(lx - 3.9 + q * .9, e, .45, 1.5), .03, white)
	var x := -190.0
	while x < 97.0:
		if absf(x + 1.1 - roundf(x / 40.0) * 40.0) > 8.0: s._top(b, Rect2(x, -240.08, 2.2, .16), .03, white)
		x += 4.6
	# the river garden
	s._top(b, GREEN, .05, Color("cfcabf")); s._top(b, GREEN.grow(-.3), .075, Kongre.LAWN.lightened(.06), k.m_leaf, 3.0)
	var mid := GREEN.get_center(); k._disc(b, mid, 4.0, .085, Color("d8cdb6")); s._top(b, Rect2(mid.x - 1.1, mid.y, 2.2, 14.2), .084, Color("d8cdb6"), s.m_pave)
	k._bed(b, Rect2(mid.x - 1.2, mid.y - 1.2, 2.4, 2.4), [Color("ffd35a"), Color("ff6a7a"), Color("ffffff")], 14); b.shape_box(Vector3(mid.x, .3, mid.y), Vector3(2.4, .6, 2.4))
	for q in [[-8.5, -9.0, 0], [8.0, -10.0, 1], [-9.0, 5.0, 2], [9.0, 4.5, 0], [0.0, -10.5, 1]]: _tree(b, mid.x + q[0], mid.y + q[1], 7.5 + q[2] * .7, [Color("5f8f45"), Color("6f9648"), Color("c88a3c")][q[2]])
	for q in [[-3.2, 0.0, PI * .5], [3.2, 0.0, -PI * .5]]: s._bench(b, mid.x + q[0], mid.y + q[1], q[2])
	fc.append_array([Vector3(GREEN.position.x, .05, GREEN.position.y), Vector3(GREEN.end.x, .05, GREEN.position.y), Vector3(GREEN.end.x, .05, GREEN.end.y), Vector3(GREEN.position.x, .05, GREEN.position.y), Vector3(GREEN.end.x, .05, GREEN.end.y), Vector3(GREEN.position.x, .05, GREEN.end.y)])
	var gm := b.commit(world, "CarsiGround"); gm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; gm.visibility_range_end = 260.0
	var sh := ConcavePolygonShape3D.new(); sh.backface_collision = true; sh.set_faces(fc)
	var body := StaticBody3D.new(); body.name = "CarsiGroundSolid"; var cs := CollisionShape3D.new(); cs.shape = sh; body.add_child(cs); world.add_child(body)

func _tree(b: LowPoly, x: float, z: float, h: float, c: Color) -> void:
	var o := Vector3(x, 0, z); var f := s.m_flat
	b.cyl(f, o, .26, .18, h * .5, 6, Color("7c6650"), false, false); trees.append(Vector3(x, .26, z))
	var cs := CylinderShape3D.new(); cs.radius = .26; cs.height = 3.4; b._shapes.append([cs, Transform3D(Basis(), o + Vector3.UP * 1.7)])
	k._puff(b, o + Vector3.UP * h * .42, h * .2, h * .36, c, 7); k._puff(b, o + Vector3(.3, h * .62, .2), h * .15, h * .34, c.lightened(.07), 6)

# plain town houses: a stone ground floor (the kit hangs the shops on it), windows above, a flat roof with a rim
func _shops() -> void:
	for t: Array in BLD:
		if t[0] == "sinema": continue
		var r: Rect2 = t[1]; var h: float = t[2]; var c := r.get_center(); var b := LowPoly.new(); var col := Color(t[3])
		var m := Bulvar.me._facade(col, Color(t[4]), Rect2i(4, 3, 8, 9), .45, Color(0, 0, 0, 0), col.lightened(.3))
		Bulvar.me._shaft(b, m, r, 3.8, h, Color.WHITE, Vector2(16, 25.6), Color("8f8c88"))
		s._walls(b, s.m_flat, r, 0, 3.8, col.lerp(Color("d8d0c4"), .55), 8.0)
		b.box(s.m_flat, Vector3(c.x, 3.85, c.y), Vector3(r.size.x + .1, .22, r.size.y + .1), col.lightened(.3), 0.0, false, 0.0, 0)
		s._solid(b, r, 0, h); var mi := b.commit(world, "Carsi_" + str(t[0])); mi.visibility_range_end = 185.0

func _cinema() -> void:
	var r: Rect2 = BLD[5][1]; var c := r.get_center(); var b := LowPoly.new(); var f := s.m_flat; var red := Color("c94f5c"); var gold := Color("f2c14e"); var z := r.end.y
	Bulvar.me._shaft(b, f, r, 0, 12, red, Vector2(8, 8), Color("8a5058"))
	for q in 5: b.box(f, Vector3(r.position.x + 1.4 + q * 2.45, 8.2, z + .06), Vector3(1.1, 6.4, .14), Color("f4e3c4")); b.box(f, Vector3(r.position.x + 1.4 + q * 2.45, 8.2, z + .14), Vector3(.35, 6.0, .06), gold)
	b.box(f, Vector3(c.x, 4.3, z + 1.1), Vector3(10.5, 1.3, 2.2), Color("33283c"), 0.0, false, 0.0, 0)                        # the marquee, its bulbs
	for q in 14: b.box(s.m_lit, Vector3(c.x - 4.9 + q * .754, 3.78, z + 2.16), Vector3(.2, .2, .12), Color("ffe9a8"))
	b.box(f, Vector3(c.x, 10.6, z + .7), Vector3(1.5, 5.4, 1.2), Color("33283c"), 0.0, false, 0.0, 0); b.box(s.m_lit, Vector3(c.x, 13.6, z + .7), Vector3(.9, .9, .9), Color("ffe08a"), PI * .25, false, 0.0, 0)
	b.box(s.m_lit, Vector3(c.x, 1.45, z + .04), Vector3(5.2, 2.9, .14), Color("d9b98c")); for q in 5: b.box(f, Vector3(c.x - 2.6 + q * 1.3, 1.45, z + .12), Vector3(.14, 2.9, .1), Color("5a3038"))
	for q: float in [-4.6, 4.6]: b.box(f, Vector3(c.x + q, 1.7, z + .08), Vector3(1.7, 2.3, .12), gold); b.box(f, Vector3(c.x + q, 1.7, z + .15), Vector3(1.45, 2.05, .06), [Color("4f86b8"), Color("7a5aa8")][int(q > 0.0)]); b.box(f, Vector3(c.x + q, 1.4, z + .19), Vector3(.7, .9, .04), Color("ffd9a0"))
	_sg("YILDIZ SİNEMASI", Vector3(c.x, 4.35, z + 2.24), 0.0, 9.4, {"px": 24, "bold": true, "fg": Color("33283c"), "bg": Color("fff3d8"), "night": true})
	for q in 6: _sg("SİNEMA"[q], Vector3(c.x, 12.7 - q * .84, z + 1.34), 0.0, .62, {"px": 16, "bold": true, "fg": Color("ffe08a"), "bg": Color("33283c"), "night": true})
	if Sehir.me: Sehir.spot(Vector3(c.x, 1, z + 1.6), "sinema", "SİNEMA")
	s._solid(b, r, 0, 12); b.commit(world, "Carsi_sinema").visibility_range_end = 185.0

# a round glass hall: a ring of tall panes between white fins, a wide flat roof that leans out
func _arena() -> void:
	var b := LowPoly.new(); var f := s.m_flat; var o := Vector3(ARENA.x, 0, ARENA.y); var n := 24; var R := ARENA_R
	var glass := Bulvar.me._facade(Color("cfe3ea"), Color("6fa7bf"), Rect2i(1, 1, 14, 14), .55, Color("f2f6f6"))
	k._ring(b, glass, o + Vector3.UP * .3, R - .9, R - .2, 10.2, n, 6.0, Color.WHITE)
	b.cyl(f, o, R + .1, R + .1, .34, n, Color("b9b4aa")); b.cyl(f, o + Vector3.UP * 10.4, R - .2, R + .7, 1.3, n, Color("f4f2ec")); b.cyl(f, o + Vector3.UP * 11.7, R - 2.4, R - 5.0, 1.5, n, Color("d5d8d8"))
	k._ring(b, f, o + Vector3.UP * 11.69, R + .7, R - 2.4, .05, n, 1.0, Color("c3c6c6"))
	for q in n:
		var a := TAU * (q + .5) / n; var d := Vector3(cos(a), 0, sin(a))
		if absf(a - PI * .5) < .5: continue                                                                             # the doors look south (+z)
		b.beam(f, o + d * (R - .5) + Vector3.UP * .3, o + d * (R + .45) + Vector3.UP * 10.8, .34, .5, Color("f7f5ef"))
	var z := ARENA.y + R - .9
	b.box(f, Vector3(o.x, 2.2, z + .3), Vector3(8.6, 3.8, 1.7), Color("33414f"), 0.0, false, 0.0, 0); b.box(s.m_lit, Vector3(o.x, 1.75, z + 1.18), Vector3(7.4, 2.9, .12), Color("a9d0da"))
	for q in 7: b.box(f, Vector3(o.x - 3.7 + q * 1.233, 1.75, z + 1.26), Vector3(.14, 2.9, .1), Color("33414f"))
	_sg("ARENA", Vector3(o.x, 3.62, z + 1.2), 0.0, 5.4, {"px": 24, "bold": true, "fg": Color("ffffff"), "bg": Color("33414f"), "night": true}); if Sehir.me: Sehir.spot(Vector3(o.x, 1, z + 3.0), "arena", "ARENA")
	# the square: four big balls to sit against, flags
	for q in [[-12.6, -207.6, "ff8a3c"], [12.6, -207.6, "4fb0d8"], [-13.0, -233.0, "ffd35a"], [13.0, -233.0, "e0627a"]]: var bo := Vector3(o.x + q[0], 0, q[1]); _ball(b, bo, .95, Color(q[2])); b.shape_box(bo + Vector3.UP * .9, Vector3(1.4, 1.8, 1.4))
	var cy := CylinderShape3D.new(); cy.radius = R; cy.height = 12.0; b._shapes.append([cy, Transform3D(Basis(), o + Vector3.UP * 6.0)])
	b.commit(world, "Carsi_arena").visibility_range_end = 230.0

func _ball(b: LowPoly, o: Vector3, r: float, c: Color) -> void:
	for q in 4:
		var a0 := PI * q / 4.0; var a1 := PI * (q + 1) / 4.0
		k._ring(b, s.m_flat, o + Vector3.UP * (r - cos(a0) * r), maxf(.02, sin(a0) * r), maxf(.02, sin(a1) * r), (cos(a0) - cos(a1)) * r, 10, 1.0, c if q % 2 == 0 else c.darkened(.12))

# cream stone, two towers with pointed caps on the street side, a long roof and a big dome behind
func _cathedral() -> void:
	var b := LowPoly.new(); var f := s.m_flat; var st := Color("f0e3c6"); var tr := Color("fff6e0"); var cop := Color("7fae9c"); var dk := Color("4a4450"); var c := DOM.get_center(); var z := DOM.end.y
	var stone := Bulvar.me._facade(st, Color("566a7c"), Rect2i(6, 3, 5, 11), .5, Color(0, 0, 0, 0), Color("d8c9a8"))
	var nave := Rect2(c.x - 6.0, DOM.position.y, 12.0, DOM.size.y - 1.0); var cross := Rect2(DOM.position.x, DOM.position.y + 4.0, DOM.size.x, 9.0)
	s._walls(b, stone, nave, 0, 13, Color.WHITE, 20.0, 26.0); s._walls(b, stone, cross, 0, 12, Color("fff8ec"), 20.0, 26.0)
	b.prism(f, PackedVector2Array([Vector2(-6.4, 0), Vector2(6.4, 0), Vector2(0, 5.2)]), Vector3(c.x, 13, nave.position.y), Vector3.RIGHT, Vector3.UP, Vector3.BACK, nave.size.y + .1, Color("8a6a5c"))
	b.prism(f, PackedVector2Array([Vector2(-4.9, 0), Vector2(4.9, 0), Vector2(0, 4.2)]), Vector3(cross.position.x - .1, 12, cross.get_center().y), Vector3.BACK, Vector3.UP, Vector3.RIGHT, cross.size.x + .2, Color("8a6a5c"))
	# the dome: a drum with windows, eight sides of copper, a lantern and a cross
	var d := Vector3(c.x, 0, cross.get_center().y)
	b.cyl(f, d + Vector3.UP * 14.0, 4.9, 4.9, 1.2, 12, tr); k._ring(b, stone, d + Vector3.UP * 15.2, 4.4, 4.4, 4.0, 12, 3.0, Color.WHITE); b.cyl(f, d + Vector3.UP * 19.2, 4.9, 4.7, .5, 12, tr)
	var rr := [4.6, 4.3, 3.4, 1.9, .7]; var hh := [19.7, 21.6, 23.5, 25.0, 25.7]
	for q in 4: k._ring(b, f, d + Vector3.UP * hh[q], rr[q], rr[q + 1], hh[q + 1] - hh[q], 12, 1.0, cop.lightened(.05 * q))
	b.cyl(f, d + Vector3.UP * 25.6, .7, .7, 1.8, 8, tr); b.cyl(f, d + Vector3.UP * 27.4, .9, .05, 1.2, 8, cop); _cross(b, d + Vector3.UP * 28.5, 1.0)
	# the two towers and the front between them
	for sg: float in [-1.0, 1.0]:
		var t := Vector3(c.x + sg * 6.9, 0, z - 2.4); var tw := Rect2(t.x - 2.4, t.z - 2.4, 4.8, 4.8)
		s._walls(b, stone, tw, 0, 18, Color.WHITE, 9.6, 26.0); b.box(f, t + Vector3.UP * 18.2, Vector3(5.2, .5, 5.2), tr, 0.0, false, 0.0, 0)
		b.box(f, t + Vector3.UP * 20.4, Vector3(3.8, 4.0, 3.8), st)
		for q in 4: var v := Vector3(sin(q * PI * .5), 0, cos(q * PI * .5)); b.box(f, t + v * 1.88 + Vector3.UP * 20.3, Vector3(1.3, 2.8, .12), dk, q * PI * .5)
		b.box(f, t + Vector3.UP * 22.5, Vector3(4.3, .4, 4.3), tr, 0.0, false, 0.0, 0); b.cyl(f, t + Vector3.UP * 22.7, 2.5, .1, 5.2, 8, cop); _cross(b, t + Vector3.UP * 27.8, .8)
		s._solid(b, tw, 0, 22)
	var front := Rect2(c.x - 4.5, z - 1.4, 9.0, 1.2); s._walls(b, f, front, 0, 14, st, 8.0)
	b.prism(f, PackedVector2Array([Vector2(-4.5, 0), Vector2(4.5, 0), Vector2(0, 4.6)]), Vector3(c.x, 14, z - 1.4), Vector3.RIGHT, Vector3.UP, Vector3.BACK, 1.2, tr)
	for q: float in [-2.9, 0.0, 2.9]: var big := 1.0 if q == 0.0 else .8; b.box(f, Vector3(c.x + q, 1.9 * big + .3, z - .16), Vector3(2.0 * big, 3.8 * big, .12), tr); b.box(f, Vector3(c.x + q, 1.7 * big + .3, z - .1), Vector3(1.4 * big, 3.4 * big, .1), Color("7a4a34"))
	_disc_z(b, Vector3(c.x, 9.4, z - .14), 2.0, tr); _disc_z(b, Vector3(c.x, 9.4, z - .1), 1.65, Color("3f6f9c"))
	for q in 8: var a := TAU * q / 8.0; _disc_z(b, Vector3(c.x + cos(a) * 1.05, 9.4 + sin(a) * 1.05, z - .06), .42, [Color("e8b04a"), Color("d8606a")][q % 2])
	_disc_z(b, Vector3(c.x, 9.4, z - .06), .45, Color("ffe9a8"))
	for q in 2: b.box(f, Vector3(c.x, .1 + q * .16, z + .7 - q * .5), Vector3(9.0, .2, 2.0 - q * .5), Color("d8cdb6"), 0.0, false, 0.0, 0)          # two low steps
	b.prism(f, PackedVector2Array([Vector2(0, 0), Vector2(2.2, 0), Vector2(0, .36)]), Vector3(c.x - 4.5, 0.01, z - .2), Vector3.BACK, Vector3.UP, Vector3.RIGHT, 9.0, Color("d8cdb6"), true)
	s._solid(b, nave, 0, 15); s._solid(b, cross, 0, 13); s._solid(b, Rect2(c.x - 4.6, cross.position.y, 9.2, 9.0), 13, 22); b.commit(world, "Carsi_katedral").visibility_range_end = 280.0

func _cross(b: LowPoly, at: Vector3, h: float) -> void:
	b.box(s.m_flat, at + Vector3.UP * h * .5, Vector3(.14, h, .14), Color("f2c14e")); b.box(s.m_flat, at + Vector3.UP * h * .65, Vector3(h * .6, .14, .14), Color("f2c14e"))
func _disc_z(b: LowPoly, c: Vector3, r: float, col: Color) -> void:
	for q in 12: var a := TAU * q / 12.0; var e := TAU * (q + 1) / 12.0; b.tri(s.m_flat, c, c + Vector3(cos(a), sin(a), 0) * r, c + Vector3(cos(e), sin(e), 0) * r, Vector3.BACK, col)

# the market: a long roof on ten posts, eight stalls back to back, crates of fruit and vegetables
const STALLS := [["DOMATES", "e0442e", 25], ["LİMON", "f7dc3c", 20], ["ELMA", "c8d84a", 30], ["PATLICAN", "5a3468", 35], ["PORTAKAL", "f58a24", 25], ["BİBER", "4e9a3a", 40], ["ÜZÜM", "8a4a9a", 45], ["KAVUN", "e9c86a", 50]]
func _market() -> void:
	var b := LowPoly.new(); var f := s.m_flat; var c := HALL.get_center(); var green := Color("3f7a5c")
	for x: float in [10.2, 15.1, 20.0, 24.9, 29.8]: for z: float in [HALL.position.y + .9, HALL.end.y - .9]: b.box(f, Vector3(x, 2.3, z), Vector3(.28, 4.6, .28), green); b.shape_box(Vector3(x, 2.3, z), Vector3(.28, 4.6, .28))
	b.prism(f, PackedVector2Array([Vector2(-7.0, 0), Vector2(7.0, 0), Vector2(7.0, .25), Vector2(0, 2.9), Vector2(-7.0, .25)]), Vector3(HALL.position.x, 4.6, c.y), Vector3.BACK, Vector3.UP, Vector3.RIGHT, HALL.size.x, Color("d98b4a"))
	for q in 5: for sg: float in [-1.0, 1.0]: var a := Vector3(HALL.position.x + 2.2 + q * 4.4, 4.88, c.y + sg * 7.0); b.quad(f, a + Vector3(-1.1, .02, 0), a + Vector3(1.1, .02, 0), Vector3(a.x + 1.1, 7.54, c.y), Vector3(a.x - 1.1, 7.54, c.y), Vector3(0, 7, sg * 2.65).normalized(), Color("fff3dc"))
	_sg("PAZAR YERİ · FARMERS' MARKET", Vector3(c.x, 5.25, HALL.end.y + .06), 0.0, 11.0, {"px": 24, "bold": true, "fg": Color("fff6e0"), "bg": Color("3f7a5c"), "thick": .1, "night": true}); if Sehir.me: Sehir.spot(Vector3(c.x, 1, HALL.end.y + 1.4), "pazar", "PAZAR YERİ")
	for i in STALLS.size():
		var q: Array = STALLS[i]; var south := i < 4; var yaw := 0.0 if south else PI; var sg := 1.0 if south else -1.0
		var o := Vector3(12.7 + (i % 4) * 4.87, 0, c.y + sg * 2.9); var col := Color(q[1])
		b.box(f, o + Vector3(0, .42, 0), Vector3(3.4, .84, 1.2), Color("a8784a"), 0.0, true, 0.0, 0)
		for e in 3:                                                                                                     # three crates on the counter, leaning to the customer
			var x := o.x - 1.1 + e * 1.1; b.box(f, Vector3(x, .95, o.z), Vector3(.98, .22, 1.05), Color("c99a5e"), 0.0, false, 0.0, 0)
			for g in 6: b.box(f, Vector3(x - .3 + (g % 3) * .3, 1.12, o.z - .25 + (g / 3) * .5), Vector3(.25, .2, .25), [col, col.lightened(.12), col.darkened(.1)][(g + e) % 3], g * .5)
		b.box(f, o + Vector3(-1.62, 1.3, -sg * .55), Vector3(.08, 2.6, .08), green); b.box(f, o + Vector3(1.62, 1.3, -sg * .55), Vector3(.08, 2.6, .08), green)
		for e in 6: b.box(f, Vector3(o.x - 1.42 + e * .567, 2.58, o.z - sg * .1), Vector3(.567, .07, 1.5), col if e % 2 == 0 else Color("fff6e4"), 0.0, false, 0.0, 0)
		_sg("%s  %d₺" % [q[0], q[2]], o + Vector3(0, .5, sg * .64), yaw, 1.9, {"px": 16, "bold": true, "fg": Color("3a2a1a"), "bg": Color("fff3c8")}, 40.0)
	b.commit(world, "Carsi_pazar").visibility_range_end = 150.0
	for q in [[12.7, 1.2, 0.0, "female", 3, 51], [22.4, 1.2, 0.0, "male", 1, 83], [17.6, -1.2, PI, "male", 4, 19], [27.3, -1.2, PI, "female", 0, 64]]:        # four sellers behind their counters
		var n := Npc.new(); world.add_child(n); n.setup(q[3], "res://assets/npc/%s_%d.png" % [q[3], q[4]], 1.0, p, q[5]); n.position = Vector3(q[0], .03, c.y + q[1]); n.base_y = .03; n.rotation.y = q[2]

# ---------------------------------------------------------------- K Caddesi: trees, benches, lamps, the wire, the stops
func _street() -> void:
	var b := LowPoly.new(); var f := s.m_flat; var cols := [Color("5f8f45"), Color("c88a3c"), Color("6f9648"), Color("d0a040")]
	for i in TREES.size(): for z: float in [Z0 + .6, Z1 - .6]:
		if z < RAIL_Z and (STOPS.any(func(q): return absf(q[1] - TREES[i]) < 6.5) or absf(TREES[i] + 27.0) < 6.0): continue      # (nothing before the cinema's front)
		b.box(f, Vector3(TREES[i], .05, z), Vector3(1.1, .06, 1.1), Color("7a5f48")); _tree(b, TREES[i], z, 6.4 + (i % 3) * .5, cols[(i + int(z)) % 4 if z < RAIL_Z else i % 3])
	for q: Array in lamps(): s._lamp(b, q[0], q[2])
	for x: float in [-110.0, -90.0, -30.0, -10.0, 50.0, 70.0]: s._bench(b, x, Z1 - .75, PI)
	# the wire over the rails: one line on arms
	b.beam(f, Vector3(-154, 5.3, RAIL_Z), Vector3(32, 5.3, RAIL_Z), .04, .04, Color("3a3d44"))
	for x: float in [-153.0, -126.4, -98.0, -75.4, -46.0, -20.0, -11.2, 5.4, 31.0]: b.cyl(f, Vector3(x, 0, Z1 - .9), .1, .08, 5.9, 6, Color("2f5a50"), true); b.beam(f, Vector3(x, 5.6, Z1 - .9), Vector3(x, 5.6, RAIL_Z), .08, .08, Color("2f5a50")); b.beam(f, Vector3(x, 5.6, RAIL_Z), Vector3(x, 5.3, RAIL_Z), .05, .05, Color("2f5a50"))
	for q: Array in STOPS:
		var x: float = q[1]
		b.box(f, Vector3(x, .09, -202.7), Vector3(10.0, .18, 2.0), Color("cfc8ba"), 0.0, true, 0.0, 0); b.box(f, Vector3(x, .185, -201.85), Vector3(10.0, .02, .25), Color("ffd35a"))
		b.box(f, Vector3(x - 2.2, 1.3, -203.55), Vector3(3.6, 2.2, .08), Color("9fc4cc")); b.shape_box(Vector3(x - 2.2, 1.3, -203.55), Vector3(3.6, 2.2, .1))         # the shelter: a glass back, a roof, a bench
		for e: float in [-1.8, 1.8]: b.box(f, Vector3(x - 2.2 + e, 1.35, -203.5), Vector3(.1, 2.5, .1), Color("2f5a50"))
		b.box(f, Vector3(x - 2.2, 2.66, -203.0), Vector3(4.2, .12, 1.5), Color("2f5a50"), 0.0, false, 0.0, 0); b.box(f, Vector3(x - 2.2, .62, -203.25), Vector3(2.4, .08, .4), Color("a8713f"), 0.0, false, 0.0, 0)
		b.box(f, Vector3(x + 3.6, 1.0, -203.4), Vector3(.75, 1.64, .5), Color("c8452f"), 0.0, true); b.box(s.m_lit, Vector3(x + 3.6, 1.4, -203.13), Vector3(.5, .36, .04), Color("d8f0ff"))      # the ticket machine
		_sg("BİLET", Vector3(x + 3.6, 1.72, -203.1), 0.0, .7, {"px": 16, "bold": true, "fg": Color("ffffff"), "bg": Color("c8452f")})
		_sg(q[2], Vector3(x - 2.2, 1.62, -203.48), 0.0, 1.5 if q[0] == "arena" else 2.6, {"px": 16, "bold": true, "fg": Color("ffffff"), "bg": Color("1f4f8a"), "night": true})
		if Sehir.me: Sehir.spot(Vector3(x - 2.2, 1.2, -202.6), "durak", "TRAMVAY DURAĞI")
	b.commit(world, "CarsiStreet").visibility_range_end = 190.0

# four big paintings on blank walls: [at, yaw, w, h, which]
func _murals() -> void:
	for q in [[Vector3(-86.54, 5.2, -228.3), PI * .5, 8.8, 7.0, 0], [Vector3(-16.94, 5.2, -229.4), PI * .5, 7.0, 7.0, 1], [Vector3(46.54, 6.4, -212.6), -PI * .5, 10.4, 8.6, 2], [Vector3(73.46, 6.6, -228.3), PI * .5, 8.8, 8.6, 3]]:
		var m := StandardMaterial3D.new(); m.albedo_texture = ImageTexture.create_from_image(_paint(q[4])); m.roughness = 1.0; m.metallic_specular = 0.0; m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		var b := LowPoly.new(); var bs := Basis(Vector3.UP, q[1]); var c: Vector3 = q[0]; var u := bs * Vector3(q[2] * .5, 0, 0); var v := Vector3.UP * float(q[3]) * .5
		b.quad(m, c - u - v, c + u - v, c + u + v, c - u + v, bs * Vector3.BACK, Color.WHITE); var mi := b.commit(world, "Mural%d" % q[4]); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visibility_range_end = 130.0
		var kr := Rect2(c.x, c.z, 0, 0).grow(.9); kr = kr.grow_individual(absf(u.x), absf(u.z), absf(u.x), absf(u.z)); CityMap.keep_rect(kr, "carsi")        # no balcony or sign on it
		if Sehir.me: Sehir.spot(c + bs * Vector3(0, 0, 2.0) - Vector3.UP * (c.y - 1.0), "duvar_resmi", "", "meet")

static func _dot(i: Image, x: float, y: float, r: float, c: Color, ry := -1.0) -> void:
	var e := r if ry < 0.0 else ry
	for py in range(int(y - e), int(y + e) + 1): for px in range(int(x - r), int(x + r) + 1):
		if px >= 0 and py >= 0 and px < i.get_width() and py < i.get_height() and pow((px - x) / r, 2) + pow((py - y) / e, 2) <= 1.0: i.set_pixel(px, py, c)
static func _paint(n: int) -> Image:
	var i := Image.create(96, 80, false, Image.FORMAT_RGBA8)
	match n:
		0:                                                       # a giant tomato over the fields (Sacramento's old nickname: tomato city)
			i.fill(Color("8fd0dc")); i.fill_rect(Rect2i(0, 56, 96, 24), Color("6f9c4a")); for x in 8: i.fill_rect(Rect2i(x * 12 + 2, 58, 4, 22), Color("557f3c"))
			_dot(i, 48, 40, 25, Color("e0442e"), 21); _dot(i, 40, 33, 8, Color("f07a5c"), 6); for a in 5: _dot(i, 48 + cos(a * TAU / 5.0) * 8, 20 + sin(a * TAU / 5.0) * 4, 5, Color("3f7a3a"), 2.5)
			i.fill_rect(Rect2i(46, 10, 4, 9), Color("3f7a3a"))
		1:                                                       # a white crane in front of a low red sun
			i.fill(Color("f2a65a")); i.fill_rect(Rect2i(0, 60, 96, 20), Color("3f7f9c")); _dot(i, 64, 34, 19, Color("e0523c")); for q in 4: i.fill_rect(Rect2i(48 + q * 3, 64 + q * 4, 34 - q * 6, 2), Color("f2a65a"))
			_dot(i, 34, 46, 12, Color("ffffff"), 7); _dot(i, 24, 48, 8, Color("3a3d44"), 4); for q in 16: i.fill_rect(Rect2i(43 + int(sin(q * .3) * 3), 24 + q, 3, 1), Color("ffffff")); _dot(i, 45, 23, 4, Color("ffffff"), 3); i.fill_rect(Rect2i(49, 23, 8, 1), Color("3a3d44")); _dot(i, 45, 20, 3, Color("d8342e"), 1.2)
			for x in [31, 37]: i.fill_rect(Rect2i(x, 52, 1, 18), Color("3a3d44"))
		2:                                                       # two rivers meet under the golden bridge
			i.fill(Color("f7d9a0")); i.fill_rect(Rect2i(0, 46, 96, 34), Color("4f9a94")); for y in 34: i.fill_rect(Rect2i(0, 46 + y, 20 + int(sin(y * .18) * 8), 1), Color("2f6f9c"))
			for x in [26, 64]: i.fill_rect(Rect2i(x, 10, 7, 46), Color("f2b632")); i.fill_rect(Rect2i(x - 2, 8, 11, 4), Color("d8922a"))
			i.fill_rect(Rect2i(6, 42, 84, 5), Color("d8922a")); i.fill_rect(Rect2i(26, 16, 44, 4), Color("f2b632")); for q in 6: i.fill_rect(Rect2i(6 + q * 16, 47, 2, 2), Color("8a5a20"))
		3:                                                       # sunflowers on a night-blue wall
			i.fill(Color("2f4a7c")); for q in 12: i.set_pixel((q * 37) % 96, (q * 13) % 30, Color("fff3c8"))
			for q in [[20, 34, 13], [50, 26, 16], [78, 38, 12]]:
				i.fill_rect(Rect2i(q[0] - 1, q[1], 3, 80 - q[1]), Color("4e9a3a")); _dot(i, q[0] + 8, q[1] + 26, 7, Color("5fae48"), 3)
				for a in 10: _dot(i, q[0] + cos(a * TAU / 10.0) * q[2] * .72, q[1] + sin(a * TAU / 10.0) * q[2] * .72, q[2] * .33, [Color("ffc93c"), Color("f5a623")][a % 2])
				_dot(i, q[0], q[1], q[2] * .5, Color("6b4226")); _dot(i, q[0], q[1], q[2] * .28, Color("8a5a34"))
	i.generate_mipmaps(); return i

# ---------------------------------------------------------------- the tram: Arena - Katedral - Pazar yeri and back
const LEN := 13.0; const SPEED := 9.0; const WAIT := 11.0; const FARE := 5
var tram: AnimatableBody3D; var tv := 0.0; var tdir := 1; var at_stop := 0; var twait := WAIT; var riding := false; var rode_from := -1; var last_off := ""
var _bell := 0.0; var _far := 0.0
func _tram_build() -> void:
	tram = AnimatableBody3D.new(); tram.name = "Tramvay"; tram.sync_to_physics = false; tram.collision_layer = Props.PROP_LAYER; tram.collision_mask = 0; world.add_child(tram)
	var b := LowPoly.new(); var f := s.m_flat; var red := Color("d8452f"); var cream := Color("fff1d6"); var dk := Color("33363c"); var L := LEN
	b.box(f, Vector3(0, .42, 0), Vector3(L - .8, .36, 2.1), dk, 0.0, false, 0.0, 0)
	b.box(f, Vector3(0, .66, 0), Vector3(L, .12, 2.4), Color("8a8078"), 0.0, false, 0.0, 0)                                     # the floor
	for sg: float in [-1.0, 1.0]:
		for q in [[-L * .5, -1.0], [1.0, L * .5]] if sg < 0.0 else [[-L * .5, L * .5]]:                                       # low walls, a door gap on the platform side
			b.box(f, Vector3((q[0] + q[1]) * .5, 1.12, sg * 1.2), Vector3(q[1] - q[0], .85, .1), red, 0.0, false, 0.0, 0); b.box(f, Vector3((q[0] + q[1]) * .5, 1.58, sg * 1.2), Vector3(q[1] - q[0], .1, .14), cream, 0.0, false, 0.0, 0)
		for x in 7:
			var px := -L * .5 + .1 + x * (L - .2) / 6.0
			if sg > 0.0 or absf(px) > .5: b.box(f, Vector3(px, 2.2, sg * 1.2), Vector3(.14, 1.2, .12), cream)
		for x: float in [-4.6, -2.9, 2.9, 4.6]: b.box(f, Vector3(x, 1.05, sg * .78), Vector3(.5, .1, .62), Color("a8713f"), 0.0, false, 0.0, 0); b.box(f, Vector3(x - .22, 1.4, sg * .78), Vector3(.08, .65, .62), Color("a8713f"))
		b.box(f, Vector3(sg * L * .5, 1.12, 0), Vector3(.12, .85, 2.4), red, 0.0, false, 0.0, 0); b.box(f, Vector3(sg * (L * .5 + .02), 1.0, 0), Vector3(.14, .3, .9), cream)
		for e: float in [-.75, .75]: b.box(s.m_lit, Vector3(sg * (L * .5 + .06), .95, e), Vector3(.1, .22, .22), Color("fff0b8"))
	b.box(f, Vector3(0, 2.86, 0), Vector3(L + .3, .16, 2.6), red, 0.0, false, 0.0, 0); b.box(f, Vector3(0, 3.02, 0), Vector3(L - 2.0, .2, 1.5), cream)
	b.beam(f, Vector3(0, 3.1, 0), Vector3(.7, 4.2, 0), .06, .06, dk); b.beam(f, Vector3(.7, 4.2, 0), Vector3(0, 5.26, 0), .06, .06, dk)
	for x: float in [-4.2, 4.2]: for e: float in [-.45, .45]: b.box(f, Vector3(x + e, .24, 0), Vector3(.5, .42, 1.6), Color("23262c"))
	b.commit(tram, "TramBody").visibility_range_end = 150.0
	for sg: float in [-1.0, 1.0]: var n := MeshInstance3D.new(); n.mesh = Kit.sign("K CADDESİ TRAMVAYI", 4.6, 0.0, {"px": 16, "bold": true, "fg": Color("fff6e0"), "bg": Color("33363c"), "night": true}); n.position = Vector3(3.4 * sg, 2.52, sg * 1.27); n.rotation.y = 0.0 if sg > 0.0 else PI; tram.add_child(n)
	var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(L, 2.9, 2.5); cs.shape = bx; cs.position.y = 1.5; tram.add_child(cs)
	tram.position = Vector3(STOPS[0][1], 0, RAIL_Z)

func _next() -> int: return at_stop + tdir if at_stop + tdir >= 0 and at_stop + tdir < STOPS.size() else at_stop - tdir
func _say(tr: String, en: String) -> void:
	if riding:
		hud.toast("🚋 [b]%s[/b] [i](%s)[/i]" % [tr, en], 4.5)
		if Audio.me: Audio.me.say(tr)
	elif p.global_position.distance_to(tram.global_position) < 22.0 and Fx.me: Fx.me.label(tram.global_position + Vector3(0, 4.0, 0), tr, Color("ffe08a"), 3.0)

func _physics_process(dt: float) -> void:
	if tram == null or Overlay.any(): return
	var far := absf(p.global_position.z - RAIL_Z) > 190.0 or p.global_position.x > 300.0
	_far += dt; if far and _far < .5: return                                                                  # nobody near: it crawls along twice a second
	if far: dt = _far
	_far = 0.0; _bell -= dt
	if twait > 0.0:
		twait -= dt; tv = 0.0
		if twait <= 0.0:
			var n := _next(); tdir = signi(n - at_stop); _ding(); _say("Sıradaki durak: %s." % Sehir_name(n), "Next stop: %s" % STOPS[n][3])
	else:
		var n := _next(); var left: float = (float(STOPS[n][1]) - tram.position.x) * tdir; var want := minf(SPEED, sqrt(maxf(0.0, left) * 2.4) + .15)
		if _blocked(): want = 0.0
		tv = move_toward(tv, want, dt * (9.0 if want < tv else 2.2)); tram.position.x += tdir * minf(tv * dt, maxf(left, 0.0))
		if left < .03: at_stop = n; tram.position.x = STOPS[n][1]; twait = WAIT; tv = 0.0; _say("%s durağı. Kapılar açılıyor." % Sehir_name(n), "%s stop. The doors are opening." % str(STOPS[n][3]).capitalize())
	if riding: _carry(dt)

static func Sehir_name(i: int) -> String: return ["Arena", "Katedral", "Pazar yeri"][i]
func _ding() -> void: Bus.emit_ev("sfx", {"name": "ding", "pos": tram.global_position})

# she stands on the rails in front of it (or left her bike there): it stops and rings; a parked bike is rolled to the kerb
func _blocked() -> bool:
	for n: Node3D in [p, p.get("bike")]:
		if n == null or (n == p and riding): continue
		var d := (n.global_position.x - tram.position.x) * tdir
		if absf(n.global_position.z - RAIL_Z) > 1.9 or d < LEN * .4 or d > LEN * .5 + 5.5: continue
		if n != p and not p.get("on_bike"): n.global_position.z = RAIL_Z + 3.0; continue
		if _bell <= 0.0:
			_bell = 2.5; _ding()
			if Fx.me: Fx.me.label(tram.global_position + Vector3(tdir * 5.0, 3.6, 0), "Ding ding! Dikkat, tramvay!", Color("ffe08a"), 2.2)
		return true
	return false

func _carry(dt: float) -> void:
	var seat := tram.global_position + Vector3(0, .74, .25)
	if p.get("dead") or p.global_position.distance_to(seat) > 9.0: _free(); return                       # (fainted, or a story moved her)
	p.global_position = seat; p.velocity = Vector3.ZERO; p.set("immune_t", .5); p.set("t", float(p.get("t")) + dt); p.rotation.y = p.get("yaw")
	var po = p.get("pose"); if po: po.update(dt, p.get("t"), false, 0.0, false, 0.0)
	p.call("_model_xf", dt); p.call("_camera", dt); p.call("_shadow")
func _free() -> void: riding = false; p.set_physics_process(true)

func _open_here() -> bool: return tram != null and twait > 0.6
func prompt(_p: Node3D) -> String:
	if tram == null: return ""
	if riding: return "E: in · get off at %s" % Sehir_name(at_stop) if _open_here() else ""
	if _open_here() and _by_door(): return "E: bin · get on the tram (%d₺) → %s" % [FARE, Sehir_name(_next())]
	for q: Array in STOPS: if p.global_position.distance_to(Vector3(q[1] + 3.6, 0, -202.6)) < 1.5: return "E: bilet makinesi · ticket machine"
	return ""
# for the quest line: where it is now
func hint() -> String:
	if tram == null: return ""
	return "%s: %s" % ["durakta · at the stop" if twait > 0.0 else "yolda · on its way to", Sehir_name(at_stop if twait > 0.0 else _next())]
func _by_door() -> bool: return absf(p.global_position.x - tram.position.x) < 3.4 and p.global_position.z < RAIL_Z - 1.0 and p.global_position.z > -204.4
func try_interact(_p: Node3D) -> bool:
	if tram == null: return false
	if riding:
		if not _open_here(): hud.toast("🚋 The tram is moving. Wait for the stop! [i]Durağı bekle![/i]", 2.5, true); return true
		_free(); p.global_position = Vector3(tram.position.x, .25, -202.4); p.velocity = Vector3.ZERO; last_off = STOPS[at_stop][0]; Bus.emit_ev("tram_off", {"stop": last_off}); Sehir.teach("inmek"); return true
	if _open_here() and _by_door():
		var l := SaveBridge.get_i("lira")
		if l >= FARE: SaveBridge.data["lira"] = l - FARE; Bus.emit_ev("lira", {"delta": -FARE})
		riding = true; rode_from = at_stop; twait = maxf(twait, 1.6); p.set_physics_process(false); p.call("_end_moves"); p.velocity = Vector3.ZERO; p.global_position = tram.global_position + Vector3(0, .74, .25); p.call("snap_camera")
		hud.toast("🚋 [b]%s[/b] E at a stop = get off ([i]inmek[/i])." % ("Biletiniz lütfen! Teşekkürler." if l >= FARE else "Paran yok mu? Bugün bedava! (No money? It's free today!)"), 4.0); Sehir.teach("binmek"); Bus.emit_ev("tram_on", {"stop": STOPS[at_stop][0]}); return true
	for q: Array in STOPS:
		if p.global_position.distance_to(Vector3(q[1] + 3.6, 0, -202.6)) < 1.5:
			hud.toast("🎫 [b]Bir bilet beş lira.[/b] (One ticket is five lira.) You pay on the tram: [b]Arena ↔ Katedral ↔ Pazar yeri[/b].", 5.0); Sehir.teach("bilet"); return true
	return false

# dev: --tramcheck: she walks up, rides every leg with the E key's own calls and gets off; she must end on the platform, free to walk
func _dev_tram() -> void:
	await get_tree().create_timer(3.0).timeout
	await get_parent().call("_dev_clear", hud)
	var bad := 0; Engine.time_scale = 4.0
	var quiet := func() -> void:
		for k in Overlay._open.keys(): Overlay.close(k)
		if hud.box.visible: hud.skip_say()
	for leg in 4:
		while not _open_here(): await get_tree().physics_frame; quiet.call()
		var from := at_stop; p.global_position = Vector3(tram.position.x, .3, -202.4); p.velocity = Vector3.ZERO
		for i in 4: await get_tree().physics_frame
		if not prompt(p).begins_with("E: bin") or not get_parent().call("_interact", p) or not riding: bad += 1; print("TRAMCHECK BAD get on at ", STOPS[from][0], " ", p.global_position)
		while twait > 0.0: await get_tree().physics_frame; quiet.call()
		var moved := false
		while twait <= 0.0:
			await get_tree().physics_frame
			quiet.call()
			moved = moved or p.global_position.distance_to(tram.global_position) < 1.5
		get_parent().call("_interact", p)
		for i in 30: await get_tree().physics_frame
		var ok: bool = not riding and moved and at_stop != from and p.is_physics_processing() and absf(p.global_position.z + 202.4) < .6 and p.global_position.y > .05 and p.global_position.y < .5 and not p.test_move(p.global_transform.translated(Vector3(0, .1, 0)), Vector3(.5, 0, 0))
		if not ok: bad += 1
		print("TRAMCHECK %s %s -> %s, she stands at %s" % ["ok " if ok else "BAD", STOPS[from][0], STOPS[at_stop][0], p.global_position])
	print("TRAMCHECK done bad=%d" % bad); Engine.time_scale = 1.0; get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)

# ---------------------------------------------------------------- dev: --cfcar=DIR [--carviews=k,arena]
func _dev_shots(dir: String) -> void:
	await get_tree().create_timer(6.0).timeout
	var V := [["aerial", Vector3(-40, 150, -130), Vector3(-40, 0, -205), 13.0, 70.0], ["k", Vector3(-84, 2.6, -198), Vector3(-40, 4.5, -201), 14.0, 65.0], ["arena", Vector3(-121, 4, -194), Vector3(-140, 5, -215), 13.0, 70.0], ["dom", Vector3(-52, 3, -192), Vector3(-60, 12, -216), 14.0, 75.0],
		["pazar", Vector3(8, 3.4, -207), Vector3(22, 2, -222), 13.0, 70.0], ["sinema", Vector3(-20, 3, -196), Vector3(-29, 6, -210), 19.8, 70.0], ["mural", Vector3(34, 3.4, -210), Vector3(48, 6, -214), 13.0, 70.0], ["back", Vector3(-78, 3, -240), Vector3(-100, 5, -230), 13.0, 70.0], ["nehir", Vector3(-163, 5, -202), Vector3(-180, 1, -220), 13.0, 70.0], ["tram", Vector3(-128, 2.4, -195.8), Vector3(-138, 1.8, -201), 21.5, 65.0], ["night", Vector3(-90, 5, -197), Vector3(-50, 7, -206), 22.0, 70.0]]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--carviews="): var keep := a.substr(11).split(","); V = V.filter(func(v): return v[0] in keep)
	var cam := Camera3D.new(); cam.far = 600.0; world.add_child(cam)
	for v in V:
		if SkyCycle.me and SkyCycle.me._pin_h != float(v[3]): SkyCycle.me._pin_h = float(v[3]); await get_tree().create_timer(1.0).timeout
		var at: Vector3 = v[1]; p.global_position = Vector3(v[2].x + 3.0, .3, -197.0); cam.fov = v[4]; cam.global_position = at; cam.look_at(v[2]); cam.make_current()
		if v[0] == "tram" or v[0] == "k": at_stop = 0 if v[0] == "tram" else 1; tram.position.x = STOPS[at_stop][1]; twait = 30.0
		await get_tree().create_timer(2.2).timeout
		for n in get_tree().root.find_children("*", "CanvasLayer", true, false): (n as CanvasLayer).visible = false
		cam.make_current(); for _i in 4: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(dir.path_join("car_%s.png" % v[0]))
	print("CARSHOTS done"); get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
