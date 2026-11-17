# 8.3: NEO ANTALYA INT, the small airfield in the south-west corner of the big asphalt lot south of downtown
# (7.2's "airport" was a widened street with a plane parked on it). Built in code by CityFix.setup(): a fenced
# field (gate at the end of the x = -80 street), a runway with paint and edge lights that glow at night, an apron,
# a hangar she can walk into, the ticket hut where the GATE AGENT is (Hotspots.AIRPORT = GATE), a windsock, and
# the pieces lifted out of the frozen city: the plane, the control tower, the neon sign and the gate ring.
# Everything here is PS1-plain: flat colours, a few 8x8 pixel textures, a handful of draw calls.
class_name Airfield
extends Node

static var me: Airfield

const GATE := Vector2(-78.0, 167.5)          # E here = the GATE AGENT (in front of the ticket window)
const ARRIVE := Vector2(-80.0, 173.0)        # where she is put down when she flies home
const APRON := Vector2(-120.0, 180.0)        # Kaan's contract spot "The Airport" (hotspots.json)
const X0 := -186.0                           # the fence: x X0..X1, z Z0..Z1
const X1 := -66.0
const Z0 := 162.0
const Z1 := 208.0
const GATE_X := -80.0                        # the gate in the north fence (4 m either side)
const GATE_HW := 4.0
const RWY_Z := 198.5                         # runway centre line; it runs east-west
const RWY_HW := 5.5
const RWY_X0 := -183.0
const RWY_X1 := -69.0
const HANGAR := [-182.0, -160.0, 166.0, 184.0]      # x0, x1, z0, z1 (its door is the east side)
const HUT := [-75.0, -67.0, 164.5, 170.5]
const TOWER := Vector3(-70.5, 0, 176.5)
const PLANE := Vector3(-140.0, 0, 178.0)
const PLANE_YAW := 1.22                      # nose east-south-east
const PLANE_S := 1.5
const SOCK := Vector3(-125.0, 0, 190.6)
const Y := -.02                              # the lot's asphalt
const FENCE_H := 2.5
# what the minimap draws as buildings here: [x, z, hw, hd]
const BLOCKS := [[-171.0, 175.0, 11.0, 9.0], [-71.0, 167.5, 4.0, 3.0], [-70.5, 176.5, 1.3, 1.3]]

var _w: Node3D
var _fix: Node
var m: StandardMaterial3D            # flat, lit
var g: StandardMaterial3D            # flat, unlit (lamp caps, strip lights)
var m_corr: StandardMaterial3D       # corrugated sheet
var m_conc: StandardMaterial3D       # concrete slabs
var m_rwy: StandardMaterial3D        # runway asphalt
var m_crate: StandardMaterial3D
var m_fence: StandardMaterial3D
var m_cloth: StandardMaterial3D      # the windsock (seen from inside too)
var m_win: StandardMaterial3D        # windows: glass by day, lit at night
var _glow: StandardMaterial3D        # the lights' halos (additive, fade in at dusk)
var _beacon: MeshInstance3D
var _sock: Node3D
var _sock_segs: Array[Node3D] = []
var _t := 0.0
var _tick := 0.0
var _lights: Array = []              # [Vector3, Color, size]

func _init() -> void: me = self

static func hex(h: String) -> Color: return Color(h)

func build(w: Node3D, fix: Node, lifted: Dictionary) -> void:
	_w = w; _fix = fix
	m = LowPoly.flat_mat(); g = LowPoly.flat_mat(true)
	m_corr = LowPoly.tex_mat(LowPoly.pixel_tex(["abcbabcb"], {"a": hex("ffffff"), "b": hex("e2e2e2"), "c": hex("c4c4c4")}))
	var conc := []
	for y in 16: conc.append("cccccccccccccccd" if y < 15 else "dddddddddddddddd")
	m_conc = LowPoly.tex_mat(LowPoly.pixel_tex(conc, {"c": hex("b4b7be"), "d": hex("8f929c")}))
	m_crate = LowPoly.tex_mat(LowPoly.pixel_tex(["BBBBBBBB", "BWwwwwDB", "BwWwwDwB", "BwwWDwwB", "BwwDWwwB", "BwDwwWwB", "BDwwwwWB", "BBBBBBBB"],
		{"B": hex("6b4a2a"), "w": hex("c59a5e"), "W": hex("dbb376"), "D": hex("a67c46")}))
	m_fence = LowPoly.tex_mat(LowPoly.pixel_tex(["X......X", ".X....X.", "..X..X..", "...XX...", "...XX...", "..X..X..", ".X....X.", "X......X"],
		{"X": hex("c9ced6")}), true, true)
	m_cloth = LowPoly.flat_mat(); m_cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	m_win = LowPoly.flat_mat(true); m_win.vertex_color_use_as_albedo = false; m_win.albedo_color = hex("56728c")
	var road = fix.get("_mats").get("Material_935") if fix else null        # the city's own road asphalt
	if road is BaseMaterial3D:
		m_rwy = (road as BaseMaterial3D).duplicate() as StandardMaterial3D
		m_rwy.vertex_color_use_as_albedo = true; m_rwy.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	else: m_rwy = m
	_ground(); _fence(); _hangar(); _hut(); _props(); _lamps(); _windsock()
	_from_city(lifted)

# ---------------------------------------------------------------- ground: runway, apron, paint
func _ground() -> void:
	var b := LowPoly.new()
	var white := hex("e6e8ee"); var yel := hex("f2c230")
	var cx := (RWY_X0 + RWY_X1) * .5; var len := RWY_X1 - RWY_X0
	b.decal(m_rwy, Vector3(cx, Y + .04, RWY_Z), len, RWY_HW * 2.0, Color(.6, .6, .64), 0.0, .25)
	# apron in front of the hangar + the walk from the gate to the ticket hut
	b.decal(m_conc, Vector3(-124.5, Y + .04, 178.0), 69.0, 28.0, Color.WHITE, 0.0, .25)
	b.decal(m_conc, Vector3(-78.0, Y + .04, 170.0), 24.0, 16.0, Color.WHITE, 0.0, .25)
	var py := Y + .07
	for s: float in [-1.0, 1.0]: b.decal(m, Vector3(cx, py, RWY_Z + s * (RWY_HW - .45)), len - 1.0, .25, white)
	var x := RWY_X0 + 20.0
	while x < RWY_X1 - 19.0:
		b.decal(m, Vector3(x, py, RWY_Z), 4.0, .35, white); x += 9.5
	for e in 2:                                    # the "piano keys" + the runway number at each end
		var dir := 1.0 if e == 0 else -1.0
		var x0 := RWY_X0 if e == 0 else RWY_X1
		for k in 6: b.decal(m, Vector3(x0 + dir * 4.2, py, RWY_Z + (k - 2.5) * 1.6), 5.0, .75, white)
		_digits(b, "09" if e == 0 else "27", Vector3(x0 + dir * 13.5, py, RWY_Z), dir, white)
	# the yellow taxi line: out of the hangar, across the apron, down to the runway
	var path := [Vector3(-159.5, py, 175.0), Vector3(-146.0, py, 175.0), Vector3(-139.0, py, 177.6), Vector3(-134.0, py, 183.0), Vector3(-132.0, py, 189.0), Vector3(-132.0, py, RWY_Z - RWY_HW)]
	for i in path.size() - 1: _line(b, path[i], path[i + 1], .22, yel)
	_line(b, Vector3(-137.0, py, RWY_Z - RWY_HW - 1.2), Vector3(-127.0, py, RWY_Z - RWY_HW - 1.2), .3, yel)      # hold short
	for i in 5: _line(b, Vector3(-136.6 + i * 2.2, py, RWY_Z - RWY_HW - 1.8), Vector3(-135.4 + i * 2.2, py, RWY_Z - RWY_HW - 1.8), .3, yel)
	# two more parking stands, a yellow T each
	for sx in [-112.0, -98.0]:
		_line(b, Vector3(sx, py, 170.0), Vector3(sx, py, 179.0), .22, yel)
		_line(b, Vector3(sx - 2.5, py, 170.0), Vector3(sx + 2.5, py, 170.0), .22, yel)
	# the walkway to the hut: a zebra at the gate
	for i in 5: b.decal(m, Vector3(GATE_X - 3.0 + i * 1.5, py, Z0 + 2.4), .7, 2.6, white)
	b.commit(_w, "AirfieldGround")

func _line(b: LowPoly, p0: Vector3, p1: Vector3, wd: float, col: Color) -> void:
	var d := p1 - p0
	b.decal(m, (p0 + p1) * .5, d.length() + wd * .5, wd, col, atan2(-d.z, d.x))

const DIGITS := {"0": ["111", "101", "101", "101", "111"], "9": ["111", "101", "111", "001", "111"], "2": ["111", "001", "111", "100", "111"], "7": ["111", "001", "001", "001", "001"]}
# painted numbers, read by a pilot rolling along `dir` (+1 = east): "up" on the glyph = along dir, "right" = to his right
func _digits(b: LowPoly, txt: String, at: Vector3, dir: float, col: Color) -> void:
	var px := .8; var py := 1.2
	for k in txt.length():
		var rows: Array = DIGITS[txt[k]]
		var off := (k - (txt.length() - 1) * .5) * (3 * px + .9)
		for r in 5:
			for c in 3:
				if str(rows[r])[c] != "1": continue
				var right := off + (c - 1) * px; var up := (2 - r) * py
				b.decal(m, at + Vector3(dir * up, 0, dir * right), py, px, col)

# ---------------------------------------------------------------- fence, gate, the sign gantry
func _fence() -> void:
	var b := LowPoly.new()
	var gx0 := GATE_X - GATE_HW; var gx1 := GATE_X + GATE_HW
	for seg in [[X0, Z0, gx0, Z0], [gx1, Z0, X1, Z0], [X1, Z0, X1, Z1], [X1, Z1, X0, Z1], [X0, Z1, X0, Z0]]:
		_fence_run(b, Vector3(seg[0], Y, seg[1]), Vector3(seg[2], Y, seg[3]))
	var steel := hex("4b5262"); var haz := hex("f2c230")
	for x in [gx0, gx1]:                             # gate posts, hazard yellow with a dark foot
		b.box(m, Vector3(x, Y + .25, Z0), Vector3(.5, .5, .5), steel, 0.0, true)
		b.box(m, Vector3(x, Y + 1.75, Z0), Vector3(.34, 2.5, .34), haz, 0.0, true)
	# the sliding gate, pushed open behind the fence to the west
	var lx := gx0 - 4.3
	b.box(m, Vector3(lx, Y + .22, Z0 + .4), Vector3(8.0, .12, .1), steel)
	b.box(m, Vector3(lx, Y + 2.3, Z0 + .4), Vector3(8.0, .12, .1), steel)
	for i in 5: b.box(m, Vector3(lx - 4.0 + i * 2.0, Y + 1.26, Z0 + .4), Vector3(.1, 2.1, .1), steel)
	b.quad(m_fence, Vector3(lx - 4.0, Y + .25, Z0 + .4), Vector3(lx + 4.0, Y + .25, Z0 + .4), Vector3(lx + 4.0, Y + 2.3, Z0 + .4), Vector3(lx - 4.0, Y + 2.3, Z0 + .4), Vector3(0, 0, 1), Color.WHITE, Rect2(0, 0, 16, 4))
	b.shape_box(Vector3(lx, Y + 1.25, Z0 + .4), Vector3(8.0, 2.5, .2))
	b.decal(m, Vector3(GATE_X - 4.0, Y + .05, Z0 + .4), 16.4, .12, steel)                  # its rail in the ground
	# the barrier: a striped boom, up
	var bp := Vector3(gx1 - .1, Y, Z0 - .7)
	b.box(m, bp + Vector3(0, .55, 0), Vector3(.4, 1.1, .4), hex("d8dbe2"), 0.0, true)
	var dirv := Vector3(-.3, .954, 0)
	for i in 6: b.beam(m, bp + Vector3(0, 1.0, 0) + dirv * (i * 1.0), bp + Vector3(0, 1.0, 0) + dirv * (i * 1.0 + 1.0), .14, .14, hex("d83a34") if i % 2 == 0 else hex("f0f0f0"))
	# the gantry that carries the neon sign over the gate
	for x in [GATE_X - 6.6, GATE_X + 6.6]: b.box(m, Vector3(x, Y + 3.9, Z0 - .5), Vector3(.4, 7.8, .4), steel, 0.0, true)
	for y in [5.1, 7.55]: b.box(m, Vector3(GATE_X, Y + y, Z0 - .5), Vector3(13.6, .3, .3), steel)
	for i in 6: b.beam(m, Vector3(GATE_X - 6.0 + i * 2.4, Y + 5.2, Z0 - .5), Vector3(GATE_X - 6.0 + i * 2.4 + (1.2 if i % 2 == 0 else -1.2), Y + 7.45, Z0 - .5), .1, .1, steel)
	b.commit(_w, "AirfieldFence")

# chain link between two points: posts, a top rail, the mesh, and one thin collider
func _fence_run(b: LowPoly, p0: Vector3, p1: Vector3) -> void:
	var d := p1 - p0; var len := d.length(); var dir := d / len
	var yaw := atan2(-d.z, d.x)
	var post := hex("8d93a0")
	var n := maxi(1, roundi(len / 4.0))
	for i in n + 1: b.box(m, p0 + dir * (len * i / n) + Vector3(0, FENCE_H * .5, 0), Vector3(.12, FENCE_H, .12), post)
	b.box(m, (p0 + p1) * .5 + Vector3(0, FENCE_H - .05, 0), Vector3(len, .07, .07), post, yaw)
	var nrm := Vector3(-dir.z, 0, dir.x)
	b.quad(m_fence, p0 + Vector3(0, .05, 0), p1 + Vector3(0, .05, 0), p1 + Vector3(0, FENCE_H - .08, 0), p0 + Vector3(0, FENCE_H - .08, 0), nrm, Color.WHITE, Rect2(0, 0, len * 2.0, FENCE_H * 2.0))
	b.shape_box((p0 + p1) * .5 + Vector3(0, FENCE_H * .5, 0), Vector3(len, FENCE_H, .2), yaw)

# ---------------------------------------------------------------- the hangar
func _sheet(b: LowPoly, c: Vector3, s: Vector3, solid := true) -> void:        # a wall of sheet metal: cream, a blue band
	var y0 := c.y - s.y * .5
	var bands := [[0.0, .5, hex("7f8794")], [.5, 4.3, hex("dcd6c4")], [4.3, 5.0, hex("2f7fb8")], [5.0, s.y, hex("dcd6c4")]]
	for bd in bands:
		if bd[0] >= s.y: continue
		var top := minf(bd[1], s.y)
		b.box(m_corr, Vector3(c.x, y0 + (bd[0] + top) * .5, c.z), Vector3(s.x, top - bd[0], s.z), bd[2], 0.0, false, 1.0, LowPoly.SIDES_ONLY)
	if solid: b.shape_box(c, s)

func _hangar() -> void:
	var b := LowPoly.new()
	var x0: float = HANGAR[0]; var x1: float = HANGAR[1]; var z0: float = HANGAR[2]; var z1: float = HANGAR[3]
	var cx := (x0 + x1) * .5; var cz := (z0 + z1) * .5; var wh := 6.5; var ridge := 9.3
	b.decal(m_conc, Vector3(cx, Y + .05, cz), x1 - x0 - .4, z1 - z0 - .4, Color(.86, .86, .88), 0.0, .25)
	_sheet(b, Vector3(x0 + .15, Y + wh * .5, cz), Vector3(.3, wh, z1 - z0))
	_sheet(b, Vector3(cx, Y + wh * .5, z0 + .15), Vector3(x1 - x0, wh, .3))
	_sheet(b, Vector3(cx, Y + wh * .5, z1 - .15), Vector3(x1 - x0, wh, .3))
	for z in [z0 + 1.0, z1 - 1.0]: _sheet(b, Vector3(x1 - .15, Y + wh * .5, z), Vector3(.3, wh, 2.0))
	b.box(m_corr, Vector3(x1 - .15, Y + 6.0, cz), Vector3(.3, 1.0, z1 - z0 - 4.0), hex("dcd6c4"), 0.0, true, 1.0)       # over the door
	# the gables + the pitched roof (red oxide outside, dark inside)
	var gable := PackedVector2Array([Vector2(z0, Y + wh), Vector2(z1, Y + wh), Vector2(cz, Y + ridge)])
	for x in [x0, x1 - .3]: b.prism(m, gable, Vector3(x, 0, 0), Vector3(0, 0, 1), Vector3.UP, Vector3(1, 0, 0), .3, hex("dcd6c4"), false, [0])
	var roof := hex("b0503c"); var under := hex("5c6470")
	for s: float in [-1.0, 1.0]:
		var ze := cz + s * ((z1 - z0) * .5 + .5); var ye := Y + wh - .16
		var a := Vector3(x0 - .5, ye, ze); var a2 := Vector3(x1 + .5, ye, ze)
		var r := Vector3(x0 - .5, Y + ridge + .14, cz); var r2 := Vector3(x1 + .5, Y + ridge + .14, cz)
		var n := Vector3(0, (z1 - z0) * .5 + .5, s * (ridge + .3 - wh)).normalized()
		b.quad(m_corr, a, a2, r2, r, n, roof, Rect2(0, 0, x1 - x0 + 1.0, 4))
		b.quad(m, a - n * .08, a2 - n * .08, r2 - n * .08, r - n * .08, -n, under)
	b.box(m, Vector3(cx, Y + ridge + .2, cz), Vector3(x1 - x0 + 1.2, .18, .5), hex("8a3d2e"))                   # ridge cap
	# the sliding doors, pushed open either side, on a track
	b.box(m, Vector3(x1 + .12, Y + 5.6, cz), Vector3(.14, .2, z1 - z0 + 5.0), hex("4b5262"))
	for s: float in [-1.0, 1.0]: b.box(m_corr, Vector3(x1 + .12, Y + 2.75, cz + s * ((z1 - z0) * .5 - .2)), Vector3(.12, 5.5, 4.4), hex("8fa3b8"), 0.0, true, 1.0)
	# strip lights along the ridge + over the door
	for i in 3: b.box(g, Vector3(x0 + 4.0 + i * 7.0, Y + 8.5, cz), Vector3(2.2, .1, .3), hex("fff3c4"), 0.0, false, 0.0, 0)
	b.box(g, Vector3(x1 + .25, Y + 6.3, cz), Vector3(.12, .16, 3.0), hex("fff3c4"), 0.0, false, 0.0, 0)
	_lights.append([Vector3(x1 + .5, Y + 6.3, cz), Color(1, .9, .6), 4.5])
	# inside: a workbench, a red tool chest, drums, tyres, crates, a ladder
	var wood := hex("9a744a")
	b.box(m, Vector3(x0 + 5.0, Y + .92, z0 + .9), Vector3(5.0, .1, 1.0), wood)
	for x in [x0 + 2.7, x0 + 7.3]: b.box(m, Vector3(x, Y + .44, z0 + .9), Vector3(.12, .88, .9), hex("5a6070"))
	b.shape_box(Vector3(x0 + 5.0, Y + .5, z0 + .9), Vector3(5.0, 1.0, 1.0))
	b.box(m, Vector3(x0 + 4.2, Y + 1.12, z0 + .8), Vector3(.7, .3, .4), hex("d83a34"))
	b.box(m, Vector3(x0 + 6.4, Y + 1.07, z0 + .9), Vector3(.5, .2, .5), hex("3b7dd8"))
	b.box(m, Vector3(x0 + 9.6, Y + .6, z0 + .9), Vector3(1.1, 1.2, .8), hex("c9342c"), 0.0, true)
	for i in 3: b.box(m, Vector3(x0 + 9.6, Y + .3 + i * .36, z0 + 1.31), Vector3(.9, .04, .02), hex("e9e9ee"))
	for p in [[x0 + 1.2, z1 - 1.2, "2f7fb8"], [x0 + 2.0, z1 - 1.0, "2f7fb8"], [x0 + 1.4, z1 - 2.0, "d8a23a"]]: _barrel(b, Vector3(p[0], Y, p[1]), hex(p[2]))
	_tyres(b, Vector3(x0 + 1.2, Y, z0 + 3.2), 4); _tyres(b, Vector3(x0 + 1.3, Y, z0 + 4.3), 2)
	_crate(b, Vector3(x0 + 6.0, Y, z1 - 1.3), 1.2, .1); _crate(b, Vector3(x0 + 7.4, Y, z1 - 1.2), 1.0, -.2); _crate(b, Vector3(x0 + 6.3, Y + 1.2, z1 - 1.3), .8, .4)
	b.beam(m, Vector3(x0 + 13.0, Y, z1 - 1.3), Vector3(x0 + 13.0, Y + 3.6, z1 - .4), .08, .08, hex("c9ced6"))
	b.beam(m, Vector3(x0 + 13.6, Y, z1 - 1.3), Vector3(x0 + 13.6, Y + 3.6, z1 - .4), .08, .08, hex("c9ced6"))
	for i in 7: b.beam(m, Vector3(x0 + 13.0, Y + .45 + i * .45, z1 - 1.3 + (.45 + i * .45) * .25), Vector3(x0 + 13.6, Y + .45 + i * .45, z1 - 1.3 + (.45 + i * .45) * .25), .05, .05, hex("c9ced6"))
	b.commit(_w, "AirfieldHangar")
	_label("HANGAR 1", Vector3(x1 + .2, Y + 7.5, cz), PI / 2, 150, hex("f4f4f8"))

# ---------------------------------------------------------------- the ticket hut (the GATE AGENT)
func _hut() -> void:
	var b := LowPoly.new()
	var x0: float = HUT[0]; var x1: float = HUT[1]; var z0: float = HUT[2]; var z1: float = HUT[3]
	var cx := (x0 + x1) * .5; var cz := (z0 + z1) * .5
	b.box(m, Vector3(cx, Y + .3, cz), Vector3(x1 - x0, .6, z1 - z0), hex("2f7fb8"), 0.0, false, 0.0, LowPoly.SIDES_ONLY)
	b.box(m, Vector3(cx, Y + 1.8, cz), Vector3(x1 - x0, 2.4, z1 - z0), hex("ece8dc"), 0.0, false, 0.0, LowPoly.SIDES_ONLY)
	b.shape_box(Vector3(cx, Y + 1.6, cz), Vector3(x1 - x0, 3.2, z1 - z0))
	b.box(m, Vector3(cx, Y + 3.12, cz), Vector3(x1 - x0 + 1.0, .24, z1 - z0 + 1.0), hex("b0503c"), 0.0, false, 0.0, 0)
	b.box(m, Vector3(cx + 1.5, Y + 3.5, cz), Vector3(1.2, .55, 1.2), hex("9aa0ac"))                      # the a/c box on the roof
	# west side: the ticket window, its shelf and a striped awning
	var wx := x0 - .02
	b.quad(m_win, Vector3(wx, Y + 1.15, GATE.y + 1.1), Vector3(wx, Y + 1.15, GATE.y - 1.1), Vector3(wx, Y + 2.25, GATE.y - 1.1), Vector3(wx, Y + 2.25, GATE.y + 1.1), Vector3(-1, 0, 0), Color.WHITE)
	b.box(m, Vector3(x0 - .04, Y + 1.7, GATE.y), Vector3(.06, 1.24, .08), hex("4b5262"))
	b.box(m, Vector3(x0 - .25, Y + 1.08, GATE.y), Vector3(.5, .08, 2.5), hex("9a744a"))
	for i in 6: b.box(m, Vector3(x0 - .7, Y + 2.62 - .0, GATE.y - 1.5 + i * .6), Vector3(1.4, .07, .6), hex("f0f0f0") if i % 2 == 0 else hex("d83a34"), 0.0, false, 0.0, 0)
	for z in [GATE.y - 1.75, GATE.y + 1.75]: b.beam(m, Vector3(x0 - 1.35, Y + 2.6, z), Vector3(x0, Y + 2.05, z), .05, .05, hex("4b5262"))
	# south side: the door + a window; a bench against the wall
	var sz := z1 + .02
	b.quad(m, Vector3(cx - 2.9, Y + .05, sz), Vector3(cx - 1.9, Y + .05, sz), Vector3(cx - 1.9, Y + 2.15, sz), Vector3(cx - 2.9, Y + 2.15, sz), Vector3(0, 0, 1), hex("3a4a5c"))
	b.box(m, Vector3(cx - 2.05, Y + 1.1, sz + .03), Vector3(.08, .08, .06), hex("f2c230"))
	b.quad(m_win, Vector3(cx - .6, Y + 1.2, sz), Vector3(cx + 2.4, Y + 1.2, sz), Vector3(cx + 2.4, Y + 2.3, sz), Vector3(cx - .6, Y + 2.3, sz), Vector3(0, 0, 1), Color.WHITE)
	b.box(m, Vector3(cx + .9, Y + 1.75, sz + .01), Vector3(.07, 1.1, .04), hex("4b5262"))
	b.box(m, Vector3(cx + .9, Y + .48, z1 + .45), Vector3(2.4, .08, .5), hex("9a744a"), 0.0, true)
	for x in [cx - .1, cx + 1.9]: b.box(m, Vector3(x, Y + .22, z1 + .45), Vector3(.08, .44, .45), hex("4b5262"))
	# north side: a window too, so the gate sees a lit room at night
	var nz := z0 - .02
	b.quad(m_win, Vector3(cx + 1.5, Y + 1.2, nz), Vector3(cx - 1.5, Y + 1.2, nz), Vector3(cx - 1.5, Y + 2.3, nz), Vector3(cx + 1.5, Y + 2.3, nz), Vector3(0, 0, -1), Color.WHITE)
	b.commit(_w, "AirfieldHut")
	_label("BİLET ✈ TICKETS", Vector3(x0 - 1.42, Y + 2.95, GATE.y), -PI / 2, 56, hex("ffe9a0"))
	_lights.append([Vector3(x0 - .9, Y + 2.3, GATE.y), Color(1, .85, .55), 3.2])

# ---------------------------------------------------------------- small things lying around
func _barrel(b: LowPoly, at: Vector3, col: Color) -> void:
	b.cyl(m, at, .3, .3, .9, 8, col, true, true, col.darkened(.25))
	b.cyl(m, at + Vector3(0, .28, 0), .315, .315, .07, 8, col.lightened(.35), false, false)
	b.cyl(m, at + Vector3(0, .6, 0), .315, .315, .07, 8, col.lightened(.35), false, false)

func _tyres(b: LowPoly, at: Vector3, n: int) -> void:
	for i in n: b.cyl(m, at + Vector3(sin(i * 2.1) * .04, i * .24, cos(i * 1.3) * .04), .42, .42, .22, 8, hex("2c2e36"), false, true, hex("3d404a"))
	b.shape_box(at + Vector3(0, n * .12, 0), Vector3(.8, n * .24, .8))

func _crate(b: LowPoly, at: Vector3, s: float, yaw: float) -> void:
	b.box(m_crate, at + Vector3(0, s * .5, 0), Vector3(s, s, s), Color.WHITE, yaw, true, 0.0, 0)

func _cone(b: LowPoly, at: Vector3) -> void:
	b.box(m, at + Vector3(0, .03, 0), Vector3(.42, .06, .42), hex("ff7a1a"), .3)
	b.cyl(m, at + Vector3(0, .06, 0), .16, .11, .2, 6, hex("ff7a1a"), false, false)
	b.cyl(m, at + Vector3(0, .26, 0), .11, .07, .14, 6, hex("f4f4f4"), false, false)
	b.cyl(m, at + Vector3(0, .4, 0), .07, .0, .22, 6, hex("ff7a1a"), false, false)

func _props() -> void:
	var b := LowPoly.new()
	# cones round the parked plane, chocks come with it (see _from_city)
	for p in [[-134.5, 174.0], [-133.6, 180.8], [-146.2, 182.3], [-145.0, 172.2]]: _cone(b, Vector3(p[0], Y, p[1]))
	# the fuel point by the hangar: a white tank on a slab, a pump, drums
	var f := Vector3(-151.0, Y, 166.3)
	b.box(m_conc, f + Vector3(0, .1, 0), Vector3(6.0, .2, 3.4), Color(.9, .9, .92), 0.0, false, .25, LowPoly.NO_BOTTOM)
	b.cyl(m, f + Vector3(-1.2, .2, 0), 1.2, 1.2, 2.6, 10, hex("eeeef2"), true, true, hex("d4d4dc"))
	b.cyl(m, f + Vector3(-1.2, 1.3, 0), 1.22, 1.22, .45, 10, hex("d83a34"), false, false)
	b.cyl(m, f + Vector3(-1.2, 2.8, 0), .25, .25, .2, 6, hex("8d93a0"))
	b.box(m, f + Vector3(1.4, .95, .3), Vector3(.7, 1.5, .5), hex("d83a34"), 0.0, true)
	b.box(g, f + Vector3(1.4, 1.35, .56), Vector3(.45, .3, .02), hex("bfe8ff"), 0.0, false, 0.0, 0)
	b.beam(m, f + Vector3(1.75, 1.2, .3), f + Vector3(2.3, .3, .9), .06, .06, hex("2c2e36"))
	_barrel(b, f + Vector3(2.5, .2, -1.0), hex("d83a34")); _barrel(b, f + Vector3(1.8, .2, -1.2), hex("2f7fb8"))
	# a baggage train parked by the hut: a little yellow tug + a cart with cases
	var t := Vector3(-82.5, Y, 176.5)
	b.box(m, t + Vector3(0, .5, 0), Vector3(1.9, .55, 1.1), hex("f2c230"), 0.0, true)
	b.box(m, t + Vector3(-.35, .95, 0), Vector3(.9, .5, 1.0), hex("f2c230"))
	b.box(m, t + Vector3(.5, .95, 0), Vector3(.08, .5, .9), hex("2c2e36"))
	for wx in [-.6, .6]:
		for wz in [-.56, .56]: b.box(m, t + Vector3(wx, .22, wz), Vector3(.44, .44, .14), hex("2c2e36"))
	var c := t + Vector3(-2.9, 0, 0)
	b.box(m, c + Vector3(0, .42, 0), Vector3(2.6, .1, 1.3), hex("8d93a0"), 0.0, true)
	b.beam(m, c + Vector3(1.3, .42, 0), t + Vector3(-.95, .4, 0), .06, .06, hex("4b5262"))
	for wx in [-1.0, 1.0]:
		for wz in [-.62, .62]: b.box(m, c + Vector3(wx, .19, wz), Vector3(.38, .38, .12), hex("2c2e36"))
	var cases := [[-.8, .47, -.2, .9, .5, .6, "c9342c"], [.1, .47, .2, .7, .6, .5, "2f7fb8"], [.85, .47, -.15, .6, .4, .7, "3f9b5a"], [-.3, .97, .0, .7, .35, .5, "d8a23a"], [.4, 1.07, .2, .5, .3, .4, "8a55c8"]]
	for k in cases: b.box(m, c + Vector3(k[0], k[1] + k[4] * .5, k[2]), Vector3(k[3], k[4], k[5]), hex(k[6]), k[0] * .3)
	# crates + a pallet by the south fence, tyres by the hangar door, extinguishers
	_crate(b, Vector3(-150.5, Y, 187.5), 1.3, .2); _crate(b, Vector3(-149.0, Y, 187.9), 1.0, -.3); _crate(b, Vector3(-150.3, Y + 1.3, 187.6), .9, .5)
	_crate(b, Vector3(-88.0, Y, 188.0), 1.2, .0); _crate(b, Vector3(-86.6, Y, 188.3), 1.2, .15)
	_tyres(b, Vector3(-158.6, Y, 186.0), 3)
	_barrel(b, Vector3(-158.8, Y, 164.8), hex("d8a23a")); _barrel(b, Vector3(-158.0, Y, 164.4), hex("2f7fb8"))
	for z in [167.2, 182.8]:
		b.cyl(m, Vector3(-159.5, Y, z), .13, .13, .5, 6, hex("d83a34")); b.cyl(m, Vector3(-159.5, Y + .5, z), .05, .05, .14, 6, hex("2c2e36"))
	# little signs on posts: PİST (runway) at the hold line, YAKIT (fuel)
	for sg in [[Vector3(-126.0, Y, 191.2), "f2c230"], [Vector3(-147.4, Y, 164.2), "d83a34"]]:
		var at: Vector3 = sg[0]
		b.box(m, at + Vector3(0, .6, 0), Vector3(.08, 1.2, .08), hex("8d93a0"))
		b.box(m, at + Vector3(0, 1.45, 0), Vector3(1.5, .55, .06), hex(sg[1]), 0.0, false, 0.0, 0)
	b.commit(_w, "AirfieldProps")
	_label("PİST · RUNWAY", Vector3(-126.0, Y + 1.45, 191.16), PI, 22, hex("20222a"), false)
	_label("YAKIT · FUEL", Vector3(-147.4, Y + 1.45, 164.24), 0.0, 22, hex("ffffff"), false)

# ---------------------------------------------------------------- lights: runway edge, thresholds, taxi, beacon
func _lamps() -> void:
	var b := LowPoly.new()
	var x := RWY_X0
	while x <= RWY_X1 + .1:
		for s: float in [-1.0, 1.0]: _lamp(b, Vector3(x, Y, RWY_Z + s * (RWY_HW + .6)), Color(1, .93, .7))
		x += 9.5
	for k in 4:
		_lamp(b, Vector3(RWY_X0 - .7, Y, RWY_Z + (k - 1.5) * 3.0), Color(.3, 1, .45))
		_lamp(b, Vector3(RWY_X1 + .7, Y, RWY_Z + (k - 1.5) * 3.0), Color(1, .25, .2))
	for p in [[-152.0, 176.0], [-145.0, 174.0], [-137.4, 178.6], [-133.0, 184.6], [-131.0, 190.5]]: _lamp(b, Vector3(p[0], Y, p[1]), Color(.35, .6, 1))
	b.commit(_w, "AirfieldLamps")
	# every lamp's halo in ONE multimesh; it fades in at dusk with the city's neon
	_glow = StandardMaterial3D.new(); _glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; _glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_glow.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED; _glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_glow.vertex_color_use_as_albedo = true; _glow.albedo_texture = SkyCycle.glow_tex(false, 16); _glow.disable_fog = true
	_glow.albedo_color = Color(1, 1, 1, 0)
	var q := QuadMesh.new(); q.size = Vector2(1, 1)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = q
	mm.instance_count = _lights.size()
	for i in _lights.size():
		var l: Array = _lights[i]
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * float(l[2])), l[0]))
		mm.set_instance_color(i, l[1])
	var mi := MultiMeshInstance3D.new(); mi.name = "AirfieldGlow"; mi.multimesh = mm; mi.material_override = _glow
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _w.add_child(mi)
	# the tower's red beacon blinks on its own
	_beacon = MeshInstance3D.new(); _beacon.name = "AirfieldBeacon"; _beacon.mesh = q
	var bm := _glow.duplicate() as StandardMaterial3D; bm.vertex_color_use_as_albedo = false; bm.albedo_color = Color(1, .2, .15, 1)
	_beacon.material_override = bm; _beacon.scale = Vector3.ONE * 3.0; _beacon.position = TOWER + Vector3(0, Y + 15.6, 0)
	_beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _w.add_child(_beacon)

func _lamp(b: LowPoly, at: Vector3, col: Color) -> void:
	b.box(m, at + Vector3(0, .13, 0), Vector3(.1, .26, .1), hex("4b5262"))
	b.box(g, at + Vector3(0, .32, 0), Vector3(.2, .14, .2), col, 0.0, false, 0.0, 0)
	_lights.append([at + Vector3(0, .34, 0), col, 1.5])

# ---------------------------------------------------------------- the windsock
func _windsock() -> void:
	var b := LowPoly.new()
	b.box(m_conc, SOCK + Vector3(0, Y + .1, 0), Vector3(.9, .2, .9), Color(.9, .9, .92))
	for i in 6: b.cyl(m, SOCK + Vector3(0, Y + .2 + i * 1.05, 0), .07, .07, 1.05, 6, hex("f0f0f0") if i % 2 == 0 else hex("d83a34"), false, false)
	b.shape_box(SOCK + Vector3(0, 3.2, 0), Vector3(.3, 6.4, .3))
	b.commit(_w, "AirfieldSockPole")
	_sock = Node3D.new(); _sock.name = "AirfieldSock"; _sock.position = SOCK + Vector3(0, Y + 6.5, 0); _w.add_child(_sock)
	var rb := LowPoly.new()
	rb.cyl(m, Vector3(0, -.06, 0), .48, .48, .08, 8, hex("8d93a0"), false, false)
	var ring := rb.commit(_sock, "Ring"); ring.rotation.x = PI / 2
	var parent: Node3D = _sock
	var r := [.46, .38, .3, .22, .15]
	for i in 4:
		var seg := Node3D.new(); parent.add_child(seg)
		seg.position = Vector3(0, 0, 0) if i == 0 else Vector3(0, .85, 0)
		var sb := LowPoly.new()
		sb.cyl(m_cloth, Vector3.ZERO, r[i], r[i + 1], .85, 8, hex("ff7a1a") if i % 2 == 0 else hex("f4f4f4"), false, false)
		sb.commit(seg, "Cloth")
		_sock_segs.append(seg); parent = seg

# ---------------------------------------------------------------- what came out of the city
# lifted = CityFix jobs: plane, tower, sign, ring, beam (see CityFix._airport_jobs)
func _from_city(lifted: Dictionary) -> void:
	if _fix == null: return
	var items := []
	var b := LowPoly.new()
	var bs := Basis(Vector3.UP, PLANE_YAW)
	var pl := PLANE + Vector3(0, Y + .12, 0)
	if lifted.has("plane") and lifted["plane"]["n"] > 0:
		items.append([lifted["plane"], Vector3(0, 0, 0), pl, PLANE_YAW, PLANE_S])
		# it sat on its belly in 7.2: give it wheels, chocks and a tie-down ring
		var dark := hex("2c2e36"); var leg := hex("c9ced6")
		for w in [Vector3(-1.05, 0, .35), Vector3(1.05, 0, .35), Vector3(0, 0, 2.35)]:
			var foot := PLANE + bs * (Vector3(w.x * 1.15, 0, w.z) * PLANE_S) + Vector3(0, Y + .3, 0)
			var hip := PLANE + bs * (Vector3(w.x * .55, .85, w.z) * PLANE_S) + Vector3(0, Y + .12, 0)
			b.beam(m, foot, hip, .1, .1, leg)
			b.box(m, foot, Vector3(.16, .6, .6), dark, PLANE_YAW)
			if w.x != 0.0:
				for dz in [-.45, .45]: b.box(m, foot + bs * Vector3(0, -.2, dz), Vector3(.5, .2, .22), hex("f2c230"), PLANE_YAW)
		b.shape_box(PLANE + Vector3(0, Y + 2.0, 0) + bs * Vector3(0, 0, .3 * PLANE_S), Vector3(1.5 * PLANE_S, 2.6, 6.4 * PLANE_S), PLANE_YAW)
	if lifted.has("tower") and lifted["tower"]["n"] > 0:
		items.append([lifted["tower"], Vector3(12.0, 0, 102.07), TOWER + Vector3(0, Y, 0), 0.0, 1.0])
		b.shape_box(TOWER + Vector3(0, 6.5, 0), Vector3(2.6, 13.0, 2.6))
		b.box(m_conc, TOWER + Vector3(0, Y + .12, 0), Vector3(4.0, .24, 4.0), Color(.9, .9, .92))
	if lifted.has("sign") and lifted["sign"]["n"] > 0:
		items.append([lifted["sign"], Vector3(-10.0, 10.5, 107.59), Vector3(GATE_X, Y + 6.33, Z0 - .72), PI, .78])
	for k in ["ring", "beam"]:                        # 7.2's gate ring + its haze column: in front of the ticket window
		if lifted.has(k) and lifted[k]["n"] > 0:
			items.append([lifted[k], Vector3(-10.0, 0, 94.0), Vector3(GATE.x, Y + .04, GATE.y), 0.0, 1.0])
	if not b.is_empty(): b.commit(_w, "AirfieldPlaneGear")
	var n: MeshInstance3D = _fix.call("_lifted", items)
	if n: n.name = "AirfieldFromCity"

# a flat sign with real letters (3D text, like the shop signs): yaw 0 faces +z
func _label(text: String, at: Vector3, yaw: float, size: int, col: Color, outline := true) -> void:
	var l := Label3D.new(); l.text = text; l.font_size = size; l.pixel_size = .01; l.modulate = col
	l.outline_size = 8 if outline else 0; l.outline_modulate = Color(0, 0, 0, .8)
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST; l.shaded = false; l.double_sided = false
	l.position = at; l.rotation.y = yaw; _w.add_child(l)

func _process(dt: float) -> void:
	_t += dt
	if _sock:                                         # the wind swings round slowly; the sock flaps
		_sock.rotation.y = .9 + sin(_t * .23) * .55 + sin(_t * .71) * .14
		for i in _sock_segs.size():
			_sock_segs[i].rotation.x = (PI / 2 + .1 if i == 0 else .1) + sin(_t * 4.6 - i * 1.2) * (.04 + i * .035)
			_sock_segs[i].rotation.z = sin(_t * 3.1 - i * .9) * (.02 + i * .03)
	_tick -= dt
	if _tick > 0.0: return
	_tick = .2
	var night := clampf(((SkyCycle.me.neon if SkyCycle.me else 0.0) - .3) * 2.2, 0.0, 1.0)
	if _glow: _glow.albedo_color = Color(1, 1, 1, night)
	if m_win: m_win.albedo_color = hex("56728c").lerp(hex("ffd98a"), night)
	if _beacon: _beacon.visible = night > .05 and fmod(_t, 1.6) < .5
