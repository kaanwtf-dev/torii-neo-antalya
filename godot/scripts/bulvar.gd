# BULVAR (9.6): Capitol Mall, straight from Tower Bridge to the Capitol. Layout: godot/CITY_KIT.md "Sacramento".
# The street z 0 between the bridge and x -80 is two roadways now (6 m each, |z| 3.6..9.6) with green lawns between them and
# big trees on both kerbs; the State Capitol stands across its end (Kongre, x -75.5..-44.5). Towers flank it, set back to
# |z| 14.7, so the dome always shows down the middle.
# This file owns: the numbers (CityMap, CityFix, SignsKit and WorldLife ask the statics), the cuts in city.glb, the new
# paving, lawns, paint and trees, and the towers (TOWERS: one merged mesh each, box colliders, lit windows at night).
class_name Bulvar
extends Node

const LAWN := 3.6                                            # half the green middle
const HW := 9.6                                              # half of the whole street, kerb to kerb
const EXT := HW - 4.5                                        # how much wider than any other street, each side
const SEG := [[-155.5, -124.5], [-115.5, -84.5]]             # the two blocks the mall runs through (x)
const TX0 := -179.0; const TX1 := -164.5                     # from the bridge's foot it opens up (5.5 m -> 7.9 m)
const CAP := Rect2(-75.5, -35.5, 31, 71)                     # the Capitol's ground: two old blocks and the street between
const TREE_Z := 11.9
# id, footprint, height (the highest part), what stands there: [Sehir word, sign text]
const TOWERS := [
	["belediye", Rect2(-153.5, -33, 12.5, 18), 25.0, "belediye", "BELEDİYE · CITY HALL"],
	["sigorta", Rect2(-139, -33, 13.5, 18), 34.0, "sigorta", "SİGORTA · INSURANCE"],
	["banka", Rect2(-101, -33.5, 15.5, 18.8), 74.0, "banka", "BANKA · BANK"],
	["adliye", Rect2(-153, -72, 11.5, 24), 17.0, "adliye", "ADLİYE · COURTHOUSE"],
	["universite", Rect2(-139.5, -72, 12.5, 24), 56.0, "universite", "ÜNİVERSİTE · UNIVERSITY"],
	["otopark", Rect2(-113, -72, 12, 24), 48.0, "otopark", "OTOPARK · CAR PARK"],
	["kutuphane", Rect2(-99, -72, 12, 24), 22.0, "kutuphane", "KÜTÜPHANE · LIBRARY"],
	["hastane", Rect2(-153, 14.8, 14, 18.7), 73.0, "hastane", "HASTANE · HOSPITAL"],
	["otel", Rect2(-137, 14.8, 11.5, 18.2), 42.0, "otel", "OTEL · HOTEL"],
	["gokdelen", Rect2(-109, 14.7, 18, 7.1), 62.0, "gokdelen", ""],
	["krem1", Rect2(-114.9, 14.7, 5.6, 7.1), 11.0, "", ""], ["krem2", Rect2(-90.7, 14.7, 5.6, 7.1), 11.0, "", ""]]
# Trader Joe's (7.2 building (-100, 16)) keeps its front, z 22; its back is cut short. 9.8.1: it sits a little INSIDE
# GÖKDELEN's walls (x -108.8..-91.2, back z 15.0) — on the same planes the brick flickered through the tower's glass
const TJ_OLD := Vector2(-100, 16)
const TJ := Rect2(-108.8, 15.0, 17.6, 7.0)
# cut: three blocks where the Capitol stands, and one behind the little shop at (-46, -170), which moves off the street
const GONE := [[-68.0, -12.0], [-52.0, -28.0], [-52.0, -12.0], [-52.0, -172.0]]
const SHOP_OLD := Vector2(-46, -170); const SHOP_DX := -4.0
# 7.2 lamp posts that would stand on the wider street or in the Capitol: [old x, y, z, new x, y, z]
const LAMPS := [[-154, 0, 6, -154, 0, 11], [-130, 0, 6, -131, 0, 11], [-114, 0, 6, -114, 0, 11], [-100, 0, 6, -97, 0, 11], [-126, 0, -6, -126, 0, -11],
	[-115, 0, -6, -109, 0, -11], [-86, 0, -6, -86, 0, -11], [-85, 0, -6, -91, 0, -11], [-166, 0, -6, -165.6, 0, -9.4], [-74, 0, 6, -74.6, 0, 16.2],
	[-70, 0, 6, -74.6, 0, -16.2], [-55, 0, -6, -45.4, 0, 8],
	[-154, 0, -34, -154, 0, -34], [-126, 0, 34, -126, 0, 34], [-114, 0, -34, -114, 0, -34], [-74, 0, -34, -74, 0, -34], [-46, 0, -6, -46, 0, -6],
	[-154, 0, 126, -154, 0, 125.3], [34, 0, -166, 35, 0, -165.4]]   # (these stay; lifted so the cuts miss them) + two in house corners
# the simit cart on the bank's plot rolls to the kerb: cut box, moved by
const CART := Vector3(-13.0, 0, 5.2)

static var me: Bulvar
func _init() -> void: me = self
func _exit_tree() -> void: me = null

# ---------------------------------------------------------------- the numbers
static func seg_of(x: float) -> int:
	for i in SEG.size(): if x >= SEG[i][0] and x <= SEG[i][1]: return i
	return -1

# half the width of the asphalt along z 0, between the bridge's foot and the Capitol (0 = not the mall)
static func hw_at(x: float) -> float:
	if x >= TX0 and x < TX1: return lerpf(5.5, 7.9, (x - TX0) / (TX1 - TX0))
	return HW if seg_of(x) >= 0 else 0.0

# the lawns in the middle: four long ones + the tapered one at the bridge
static func lawns() -> Array:
	var o := []
	for s: Array in SEG:
		var m := (float(s[0]) + float(s[1])) * .5
		o.append(Rect2(s[0] + 4.8, -LAWN, m - 1.2 - s[0] - 4.8, LAWN * 2.0)); o.append(Rect2(m + 1.2, -LAWN, s[1] - 4.8 - m - 1.2, LAWN * 2.0))
	return o
const TAPER := [-172.2, 1.0, -169.2, 2.3]                     # x, half width, x, half width

static func inside(x: float, z: float) -> bool:
	if x < -154.0 or x > -85.0 or z < -73.0 or z > 34.0: return false
	for t: Array in TOWERS: if (t[1] as Rect2).has_point(Vector2(x, z)): return true
	return false

# CityMap.surface asks first: what is here, -1 = not ours
static func surf(x: float, z: float) -> int:
	if x <= TX0 or x > CAP.end.x or z < -73.0 or z > 36.0: return -1
	if inside(x, z): return CityMap.BUILDING
	if x >= CAP.position.x: return -1 if absf(z) > 35.5 else (CityMap.PARK if Kongre.in_park(x, z) else CityMap.SIDEWALK)
	var w := hw_at(x); var a := absf(z)
	if w <= 0.0 or a > 35.5: return -1
	if a <= w:
		if x < TX1:
			if x > TAPER[0] and x < TAPER[2] and a < lerpf(TAPER[1], TAPER[3], (x - TAPER[0]) / (TAPER[2] - TAPER[0])): return CityMap.PARK
		elif a <= LAWN: for r: Rect2 in lawns(): if r.has_point(Vector2(x, z)): return CityMap.PARK
		return CityMap.ROAD
	if x < TX1: return -1 if a > 9.0 else CityMap.SIDEWALK
	return CityMap.SIDEWALK

# a block of the grid that has another shape now (Rect2() = as ever)
static func block_rect(cx: float, cz: float) -> Rect2:
	if absf(cz) != 20.0: return Rect2()
	if cx == -140.0 or cx == -100.0: return Rect2(cx - 15.5, -35.5 if cz < 0.0 else HW, 31, 35.5 - HW)
	if cx == -60.0: return CAP if cz < 0.0 else Rect2(9000, 9000, .1, .1)
	return Rect2()

# signs, lights and zebras at the mall's crossings: how much further right / further back an approach `t` into crossing `c` is
static func wide(c: Vector2, t: Vector2) -> float:
	if c.y != 0.0 or t.x == 0.0: return 0.0
	return maxf(0.0, hw_at(c.x - t.x * 12.0) - 4.5)
static func back(c: Vector2, t: Vector2) -> float:
	return EXT if c.y == 0.0 and t.y != 0.0 and c.x <= -80.0 else 0.0

static func is_gone(x: float, z: float) -> bool:
	for g in GONE: if absf(x - g[0]) < .1 and absf(z - g[1]) < .1: return true
	return false

# city_map.json's buildings that changed: the new [x, z, hw, hd], or [] = as it was
static func moved(x: float, z: float) -> Array:
	if absf(x - TJ_OLD.x) < .1 and absf(z - TJ_OLD.y) < .1: return [TJ.get_center().x, TJ.get_center().y, TJ.size.x * .5, TJ.size.y * .5]
	if absf(x - SHOP_OLD.x) < .1 and absf(z - SHOP_OLD.y) < .1: return [x + SHOP_DX, z, 4.5, 3.5]
	return []

static func blocks() -> Array:                               # the minimap
	return TOWERS.map(func(t): var r: Rect2 = t[1]; return [r.get_center().x, r.get_center().y, r.size.x * .5, r.size.y * .5])

# three right-hand loops for cars round the mall and the start (WorldLife): the corners, clockwise
const LOOPS := [[[-117.8, 6.6], [-82.2, 6.6], [-82.2, 37.8], [-117.8, 37.8]], [[-82.2, -6.6], [-117.8, -6.6], [-117.8, -37.8], [-82.2, -37.8]],
	[[-37.8, 2.2], [37.8, 2.2], [37.8, 37.8], [-37.8, 37.8]]]

# ---------------------------------------------------------------- the cuts in city.glb
static var _j := {}
static func jobs(fix: CityFix) -> void:
	_j.clear()
	var all := func(x0: float, z0: float, x1: float, z1: float, y1 := 60.0) -> AABB: return AABB(Vector3(x0, -.1, z0), Vector3(x1 - x0, y1 + .1, z1 - z0))
	_j["cart"] = fix._job(all.call(-98.0, -21.4, -94.0, -18.2, 4.0), [], null, true)
	_j["tj"] = fix._job(all.call(-109.1, 9.9, -90.9, 22.1, 6.1), ["Material_147", "Material_680", "Material_681"], null, true)
	_j["shop"] = fix._job(all.call(-50.6, -173.6, -41.4, -166.1, 7.0), ["Material_814", "Material_149", "Material_819"], null, true)
	fix._job(all.call(-57.0, -178.3, -47.1, -165.7), ["Material_138", "Material_139", "Material_140", "Material_147", "Material_148", "Material_149", "Material_150", "Material_151"])
	# everything on the rebuilt blocks, paving and all; Kader's shrine stays, and Trader Joe's front (z > 21.9)
	fix._job(all.call(-156.0, -36.0, -124.0, -4.2), [])
	fix._job(all.call(-156.0, 4.2, -124.0, 36.0), [])
	fix._job(all.call(-116.0, -36.0, -84.0, -4.2), [], func(_n, a, b, c): var m: Vector3 = (a + b + c) / 3.0; return a.distance_to(b) > 25.0 or absf(m.x + 108.0) > 3.2 or absf(m.z + 26.0) > 3.2)
	fix._job(all.call(-116.0, 4.2, -84.0, 36.0), [], func(_n, a, b, c): return a.distance_to(b) > 25.0 or maxf(a.z, maxf(b.z, c.z)) < 21.9)
	fix._job(all.call(-76.0, -36.0, -44.0, -4.2), [])
	fix._job(all.call(-76.0, 4.2, -44.0, 36.0), [], func(_n, a, b, c):
		var m: Vector3 = (a + b + c) / 3.0
		return a.distance_to(b) > 25.0 or (m.z < 17.0 and m.x > -74.0) or (m.x > -56.0 and m.x < -47.5))
	for q: float in [-20.0, 20.0]: fix._job(AABB(Vector3(-196, -.05, q - 16), Vector3(32, .2, 32)), ["Material_141"])
	fix._job(AABB(Vector3(-178, -.05, -.5), Vector3(133, .2, 1.0)), ["Material_807"])
	for x: float in [-160.0, -120.0, -80.0]: fix._job(AABB(Vector3(x - .5, -.05, -11.0), Vector3(1, .2, 22)), ["Material_807"])
	# 7.2's loose wires: they hung in the air over these streets, tied to nothing
	fix._job(AABB(Vector3(-165, 5, -86), Vector3(127, 8, 172)), ["Material_2412"])
	# the second row's plots: the clutter only, their paving stays
	for x: float in [-155.0, -115.0]: fix._job(all.call(x + 1.9, -72.6, x + 28.3, -47.6), [], func(n, a, b, _c): return a.distance_to(b) < 25.0 and not (n in ["Material_663", "Material_10", "Material_665", "Material_666"]))

static func done(fix: CityFix) -> void:
	var solid := func(r: Rect2, h: float, nm: String) -> void:
		var body := StaticBody3D.new(); body.name = nm; var cs := CollisionShape3D.new(); var bx := BoxShape3D.new()
		bx.size = Vector3(r.size.x, h, r.size.y); cs.shape = bx; cs.position = Vector3(r.get_center().x, h * .5, r.get_center().y); body.add_child(cs); fix._world.add_child(body)
	for q in [["cart", Vector3.ZERO, CART], ["tj", Vector3(-100, 0, 22), Vector3(-100, 0, 22)], ["shop", Vector3.ZERO, Vector3(SHOP_DX, 0, 0)]]:
		if int(_j[q[0]]["n"]) == 0: print("Bulvar: nothing to move for ", q[0]); continue
		var n := fix._lifted([[_j[q[0]], q[1], q[2], 0.0, 1.0]]); n.name = "Moved_" + str(q[0])
		if q[0] == "tj":
			var sx := TJ.size.x / 18.0; var sz := TJ.size.y / 12.0
			n.transform = Transform3D(Basis.from_scale(Vector3(sx, 1, sz)), Vector3(-100.0 * (1.0 - sx), 0, 22.0 - 22.0 * sz))
	# Tower Bridge's two ramps ended in a 34 cm step (7.2's kerb box at x -177.6): at speed the bike crashed into it. A smooth way up:
	# a short wedge of road before the box, then one clean slope over the baked ramp
	var rb := StaticBody3D.new(); rb.name = "BridgeRamps"; var lp := LowPoly.new(); var rm: Material = fix._mats.get("Material_1023")
	for sg: float in [-1.0, 1.0]:
		for w in [[[41.5, 0.0], [36.35, .36], [36.35, -.3]], [[36.4, .36], [22.0, 3.56], [20.0, 3.551], [20.0, 0.0], [36.4, -.3]]]:
			var pts := PackedVector3Array()
			for q in w: for z: float in [-5.5, 5.5]: pts.append(Vector3(-214.0 + sg * float(q[0]), q[1], z))
			var rs := ConvexPolygonShape3D.new(); rs.points = pts; var rc := CollisionShape3D.new(); rc.shape = rs; rb.add_child(rc)
		var x0 := -214.0 + sg * 41.5; var x1 := -214.0 + sg * 36.35
		lp.quad(rm, Vector3(x0, .0, -5.5), Vector3(x0, .0, 5.5), Vector3(x1, .36, 5.5), Vector3(x1, .36, -5.5), Vector3.UP, Color.WHITE, Rect2(0, 0, 3, 1.4))
		for z: float in [-5.5, 5.5]: lp.tri(rm, Vector3(x0, 0, z), Vector3(x1, 0, z), Vector3(x1, .36, z), Vector3(0, 0, signf(z)), Color(.8, .8, .8))
	lp.commit(fix._world, "BridgeRampFoot")
	fix._world.add_child(rb)
	_j.clear()
	solid.call(TJ, 6.0, "TraderJoes"); solid.call(Rect2(SHOP_OLD.x + SHOP_DX - 4.5, SHOP_OLD.y - 3.5, 9, 7), 5.0, "LittleShop")
	solid.call(Rect2(-97.3 + CART.x, -20.8 + CART.z, 2.6, 1.6), 1.5, "SimitCart")
	_paving(fix)

# the new plots, in the city's own paving (Material_141: 6 tiles on 31 m)
static func _paving(fix: CityFix) -> void:
	var m: Material = fix._mats.get("Material_141"); var b := LowPoly.new(); var up := Vector3.UP
	var poly := func(pts: Array) -> void:
		for i in range(1, pts.size() - 1):
			var t := [pts[0], pts[i], pts[i + 1]]; var v := t.map(func(p): return Vector3(p.x, .03, p.y)); var u := t.map(func(p): return Vector2(p.x, p.y) / 31.0)
			b.tri(m, v[0], v[1], v[2], up, Color.WHITE, u[0], u[1], u[2])
	var rect := func(r: Rect2) -> void: poly.call([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	for x: float in [-140.0, -100.0]: for z: float in [-20.0, 20.0]: rect.call(block_rect(x, z))
	rect.call(CAP)
	for s: float in [-1.0, 1.0]: poly.call([Vector2(-195.5, 35.5 * s), Vector2(-195.5, 4.5 * s), Vector2(-192.0, 4.5 * s), Vector2(-192.0, 5.5 * s), Vector2(TX0, 5.5 * s), Vector2(TX1, 7.9 * s), Vector2(TX1, 35.5 * s)])
	var mi := b.commit(fix._world, "BulvarPaving"); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# her feet stand on it, and on the lawns: flat sheets, like the city's own pavement
	var fc := mi.mesh.get_faces(); var lw := lawns(); lw.append(Rect2(-171.6, -1.2, 2.4, 2.4))
	for r: Rect2 in lw: var A := Vector3(r.position.x, .05, r.position.y); var B := Vector3(r.end.x, .05, r.position.y); var C := Vector3(r.end.x, .05, r.end.y); var D := Vector3(r.position.x, .05, r.end.y); fc.append_array([A, B, C, A, C, D])
	var sh := ConcavePolygonShape3D.new(); sh.backface_collision = true; sh.set_faces(fc)
	var body := StaticBody3D.new(); body.name = "BulvarGround"; var cs := CollisionShape3D.new(); cs.shape = sh; body.add_child(cs); fix._world.add_child(body)

# ---------------------------------------------------------------- build (called by Kongre.setup: it lends its trees and materials)
var s: Sacramento; var k: Kongre; var world: Node3D
var _rng := RandomNumberGenerator.new()
var trees: Array = []                                        # Vector3(x, trunk radius, z)
func setup(w: Node3D, sac: Sacramento, kon: Kongre) -> void:
	world = w; s = sac; k = kon; _rng.seed = 96
	if "--nokon" in OS.get_cmdline_user_args(): return
	_mall(); _towers()

static func tree_spots() -> Array:
	var o := []
	for g: Array in SEG:
		var m := (float(g[0]) + float(g[1])) * .5
		for dx: float in [-11.6, -5.8, 0.0, 5.8, 11.6]: for z: float in [-TREE_Z, TREE_Z]: o.append(Vector2(m + dx, z))
	return o

func _mall() -> void:
	var b := LowPoly.new(); var kerb := Color("cfcabf"); var white := Color("ece9dd"); var f := s.m_flat
	var tul := [Color("ffd35a"), Color("ff6a7a"), Color("ffffff")]
	for r: Rect2 in lawns():
		s._top(b, r, .05, kerb); s._top(b, r.grow(-.3), .075, Kongre.LAWN.lightened(.06), k.m_leaf, 3.0)
		for e: float in [r.position.x + 1.1, r.end.x - 1.1]:              # a low flower bed at both ends
			for q in 9: b.box(f, Vector3(e + _rng.randf_range(-.35, .35), .12, -2.6 + q * .65), Vector3(.22, .14, .22), tul[q % 3], q)
	var T := TAPER; var tp := [Vector2(T[0], -T[1]), Vector2(T[2], -T[3]), Vector2(T[2], T[3]), Vector2(T[0], T[1])]
	for lv in [[0.0, .05, kerb, f], [.25, .075, Kongre.LAWN.lightened(.06), k.m_leaf]]:
		var p: Array = tp.map(func(q): return Vector3(q.x + (lv[0] * 2.0 if q.x < -171.0 else -lv[0]), lv[1], signf(q.y) * maxf(.05, absf(q.y) - lv[0])))
		b.quad(lv[3], p[3], p[2], p[1], p[0], Vector3.UP, lv[2], Rect2(0, 0, 3, 1))
	# paint: a dashed line down each roadway, zebras + stop lines at the crossings
	for g: Array in SEG:
		var x: float = g[0] + 7.0
		while x < g[1] - 7.0:
			for z: float in [-6.6, 6.6]: s._top(b, Rect2(x, z - .08, 2.2, .16), .04, white)
			x += 4.6
		for e: float in [g[0] + 2.0, g[1] - 2.0]:
			for q in 24:
				var z := -HW + .5 + q * .8
				if z < HW - .3: s._top(b, Rect2(e - 1.2, z, 2.4, .42), .04, white)
		s._top(b, Rect2(g[0] + 3.9, -HW + .3, .35, HW - LAWN - .5), .04, white); s._top(b, Rect2(g[1] - 4.25, LAWN + .2, .35, HW - LAWN - .5), .04, white)
	for q in 18:
		var z := -7.1 + q * .8
		s._top(b, Rect2(-168.0, z, 2.4, .42), .04, white)
	b.commit(world, "MallGround").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cols := [Color("5f8f45"), Color("6f9648"), Color("8a9a48"), Color("a8843c"), Color("557f42")]
	for t: Vector2 in tree_spots():
		var c: Color = cols[_rng.randi() % cols.size()]; var h := _rng.randf_range(8.2, 9.6); var o := Vector3(t.x, 0, t.y)
		b.box(f, o + Vector3(0, .07, 0), Vector3(1.5, .1, 1.5), Color("7a5f48"))
		b.cyl(f, o, .34, .26, h * .5, 7, Color("7c6650"), false, false)
		var cs := CylinderShape3D.new(); cs.radius = .3; cs.height = 3.4; b._shapes.append([cs, Transform3D(Basis(), o + Vector3.UP * 1.7)]); trees.append(Vector3(t.x, .3, t.y))
		var a := _rng.randf() * TAU
		for q in 3:
			var d := Vector3(cos(a + q * TAU / 3.0), 0, sin(a + q * TAU / 3.0)) * 1.25
			k._puff(b, o + d + Vector3.UP * (h * .36 + q * .35), 2.0, h * .4, c.lightened(_rng.randf_range(-.03, .05)), 7)
		k._puff(b, o + Vector3.UP * h * .52, 2.1, h * .46, c.lightened(.04), 7)
	b.commit(world, "MallTrees")

# ---------------------------------------------------------------- the towers
# a 128 x 128 wall of 8 x 8 bays: every cell 16 px, the window `w` (px rect in the cell), a frame; `lit` = share of lit windows
func _facade(bg: Color, glass: Color, w: Rect2i, lit: float, seam := Color(0, 0, 0, 0), sill := Color(0, 0, 0, 0)) -> StandardMaterial3D:
	var i := Sacramento._img(128, 128, bg); var e := Sacramento._img(128, 128, Color.BLACK)
	for y in 8:
		for x in 8:
			var o := Vector2i(x * 16, y * 16); var g := glass.lightened(.1) if (x * 3 + y * 5) % 7 < 2 else glass
			if seam.a > 0.0: i.fill_rect(Rect2i(o.x, o.y, 1, 16), seam); i.fill_rect(Rect2i(o.x, o.y, 16, 1), seam)
			i.fill_rect(Rect2i(o + w.position, w.size), g); i.fill_rect(Rect2i(o + w.position, Vector2i(w.size.x, maxi(1, w.size.y / 3))), g.darkened(.16))
			if sill.a > 0.0: i.fill_rect(Rect2i(o.x + w.position.x - 1, o.y + w.end.y, w.size.x + 2, 1), sill)
			if _rng.randf() < lit: e.fill_rect(Rect2i(o + w.position, w.size), [Color("ffd890"), Color("ffcf7a"), Color("d8ecff")][_rng.randi() % 3].darkened(_rng.randf_range(.05, .35)))
	var m := s._mat(i, e, 1.0); m.disable_receive_shadows = true          # so much wall on the screen: flat and cheap
	return m

# a shaft with a sloping top: hN at its north edge, hS at its south edge
func _slant(b: LowPoly, m: Material, r: Rect2, y0: float, hn: float, hs: float, col: Color, tile: Vector2, cap: Color) -> void:
	var a := Vector3(r.position.x, 0, r.position.y); var c := Vector3(r.end.x, 0, r.end.y); var ne := Vector3(c.x, 0, a.z); var sw := Vector3(a.x, 0, c.z); var U := Vector3.UP
	for q in [[sw, c, hs, hs, Vector3(0, 0, 1), 1.0], [ne, a, hn, hn, Vector3(0, 0, -1), .86], [c, ne, hs, hn, Vector3(1, 0, 0), .93], [a, sw, hn, hs, Vector3(-1, 0, 0), .93]]:
		var p: Vector3 = q[0]; var o: Vector3 = q[1]; var l := p.distance_to(o) / tile.x; var cc := col * Color(q[5], q[5], q[5])
		var v0 := -y0 / tile.y; var vp := -float(q[2]) / tile.y; var vo := -float(q[3]) / tile.y
		b.tri(m, p + U * y0, o + U * y0, o + U * float(q[3]), q[4], cc, Vector2(0, v0), Vector2(l, v0), Vector2(l, vo))
		b.tri(m, p + U * y0, o + U * float(q[3]), p + U * float(q[2]), q[4], cc, Vector2(0, v0), Vector2(l, vo), Vector2(0, vp))
	b.quad(s.m_flat, sw + U * hs, c + U * hs, ne + U * hn, a + U * hn, Vector3(0, r.size.y, hs - hn).normalized(), cap)

func _shaft(b: LowPoly, m: Material, r: Rect2, y0: float, y1: float, col: Color, tile := Vector2(24, 27.2), roof := Color("a9a8a4"), rim := true) -> void:
	_slant(b, m, r, y0, y1, y1, col, tile, roof)
	if rim:
		var c := r.get_center(); var e := col.darkened(.08)
		for sg: float in [-1.0, 1.0]:
			b.box(s.m_flat, Vector3(c.x, y1 + .35, c.y + sg * (r.size.y * .5 - .15)), Vector3(r.size.x + .1, .7, .4), e, 0.0, false, 0.0, 0)
			b.box(s.m_flat, Vector3(c.x + sg * (r.size.x * .5 - .15), y1 + .35, c.y), Vector3(.4, .7, r.size.y + .1), e, 0.0, false, 0.0, 0)

# a lobby in the wall at p (on the ground, `yaw` = the way it faces): lit glass doors, a canopy, the name over it, a word to read
func _lobby(b: LowPoly, p: Vector3, yaw: float, w: float, t: Array, col: Color, sign_bg := Color("26323c")) -> void:
	var d := Vector3(sin(yaw), 0, cos(yaw)); var r := Vector3(d.z, 0, -d.x)
	b.box(s.m_lit, p + d * .02 + Vector3.UP * 1.4, Vector3(w, 2.8, .16), Color("9db8bc"), yaw)
	for q in int(w / 1.5) + 1: b.box(s.m_flat, p + d * .1 + r * (-w * .5 + q * w / int(w / 1.5)) + Vector3.UP * 1.4, Vector3(.14, 2.8, .12), Color("4a4f55"), yaw)
	b.box(s.m_flat, p + d * .9 + Vector3.UP * 3.05, Vector3(w + 1.0, .3, 2.0), col, yaw, false, 0.0, 0)
	if str(t[4]) != "": s._sign(t[4], p + d * .25 + Vector3.UP * 3.5, yaw, minf(w + .6, 7.4), {"px": 24, "bold": true, "fg": Color("fff6e0"), "bg": sign_bg, "thick": .1, "night": true})
	if str(t[3]) != "" and Sehir.me: Sehir.spot(p + d * 1.8 + Vector3.UP, t[3], str(t[4]).get_slice(" · ", 0))

func _towers() -> void:
	var T := {}; for t: Array in TOWERS: T[t[0]] = t
	var flat := s.m_flat; var rect := func(id: String) -> Rect2: return T[id][1]
	var N := 0.0; var S := PI                                       # a lobby's yaw: faces south / faces north
	var b := LowPoly.new()
	var fin := func(id: String, extra: Array = []) -> void:
		var r: Rect2 = rect.call(id); if extra.is_empty(): s._solid(b, r, 0, T[id][2]); 
		for q in extra: s._solid(b, q[0], q[1], q[2])
		b.commit(world, "Bulvar_" + id)
	# --- BELEDİYE: grey concrete, a deep grid of windows, open ground floor
	var r: Rect2 = rect.call("belediye"); var c := r.get_center()
	var conc := _facade(Color("e0d2b4"), Color("4a5158"), Rect2i(3, 2, 10, 12), .4, Color("c8b998"))
	_shaft(b, conc, r, 4.2, 25, Color.WHITE, Vector2(18, 24)); s._walls(b, s.m_win, r.grow(-.9), 0, 4.2, Color("8d9a9c"), 16.0)
	for x in 5: for zz: float in [r.position.y + .5, r.end.y - .5]: b.box(flat, Vector3(r.position.x + .5 + x * (r.size.x - 1.0) / 4.0, 2.1, zz), Vector3(.8, 4.2, .8), Color("e0d2b4"))
	b.box(flat, Vector3(c.x, 4.1, c.y), Vector3(r.size.x, .3, r.size.y), Color("c8b998"), 0.0, false, 0.0, 16); b.box(flat, Vector3(c.x + 2, 26.4, c.y - 2), Vector3(6, 2.6, 7), Color("ece2cc"))
	_lobby(b, Vector3(c.x, 0, r.end.y - .9), N, 5.0, T["belediye"], Color("8f897e")); fin.call("belediye")
	# --- SİGORTA: two dark brown slabs, thin bright ribs
	r = rect.call("sigorta"); c = r.get_center(); var brown := _facade(Color("6b4c3a"), Color("33282a"), Rect2i(2, 1, 12, 13), .3, Color("8a6650"))
	var r1 := Rect2(r.position.x, r.position.y, r.size.x, 9.4); var r2 := Rect2(r.position.x + 1.6, r.position.y + 9.4, r.size.x - 3.2, r.size.y - 9.4)
	_shaft(b, brown, r1, 0, 34, Color.WHITE); _shaft(b, brown, r2, 0, 26, Color("f4ece6")); b.box(flat, Vector3(c.x, 35.4, r1.get_center().y), Vector3(6, 2.6, 4), Color("6b5a4e"))
	_lobby(b, Vector3(c.x, 0, r.end.y), N, 4.6, T["sigorta"], Color("6b5a4e"), Color("3a2c24")); fin.call("sigorta", [[r1, 0, 34], [r2, 0, 26]])
	# --- BANKA: the blue glass blade, its top climbing towards the mall, a pale edge on it
	r = rect.call("banka"); c = r.get_center(); var blue := _facade(Color("4f9cc4"), Color("2f7cae"), Rect2i(1, 2, 15, 13), .3, Color("79bcd8"))
	_slant(b, blue, r, 0, 54, 74, Color.WHITE, Vector2(20, 26), Color("3a6f90"))
	for x: float in [r.position.x - .1, r.end.x + .1]: b.beam(flat, Vector3(x, 54, r.position.y), Vector3(x, 74, r.end.y), .5, .7, Color("a9d4e2")); b.box(flat, Vector3(x, 37, r.end.y + .05), Vector3(.5, 74, .5), Color("a9d4e2"))
	_lobby(b, Vector3(c.x, 0, r.end.y), N, 6.0, T["banka"], Color("2c5a76"), Color("1f4660"))
	var hull := ConvexPolygonShape3D.new(); var hp := PackedVector3Array()
	for x: float in [r.position.x, r.end.x]: hp.append_array([Vector3(x, 0, r.position.y), Vector3(x, 0, r.end.y), Vector3(x, 54, r.position.y), Vector3(x, 74, r.end.y)])
	hull.points = hp; b._shapes.append([hull, Transform3D()]); fin.call("banka", [[Rect2(c, Vector2(.1, .1)), 0, 1]])
	# --- ADLİYE: low cream courthouse, six columns on the street side, a pediment
	r = rect.call("adliye"); c = r.get_center(); var cream := _facade(Color("efe4cc"), Color("5f6d76"), Rect2i(5, 3, 6, 10), .35, Color(0, 0, 0, 0), Color("cfc3a8"))
	var a1 := r.grow_individual(0, 0, 0, -2.6)
	_shaft(b, cream, a1, 0, 13, Color.WHITE, Vector2(22, 30)); s._top(b, Rect2(r.position.x, r.end.y - 2.6, r.size.x, 2.6), .3, Color("d8cdb6"))
	for q in 6: b.cyl(flat, Vector3(r.position.x + .8 + q * (r.size.x - 1.6) / 5.0, .3, r.end.y - .8), .45, .38, 9.7, 8, Color("f7efdc"), false, false)
	b.box(flat, Vector3(c.x, 10.7, r.end.y - 1.3), Vector3(r.size.x, 1.4, 2.7), Color("f7efdc"), 0.0, false, 0.0, 0)
	b.prism(flat, PackedVector2Array([Vector2(-r.size.x * .5 - .3, 0), Vector2(r.size.x * .5 + .3, 0), Vector2(0, 3.0)]), Vector3(c.x, 11.4, r.end.y - 2.7), Vector3.RIGHT, Vector3.UP, Vector3.BACK, 2.8, Color("f3e9d2"))
	b.box(flat, Vector3(c.x, 15, c.y - 3), Vector3(7, 4, 9), Color("e4d8be")); _lobby(b, Vector3(c.x, .3, r.end.y - 2.6), N, 3.4, T["adliye"], Color("cfc3a8"), Color("5a3d22"))
	fin.call("adliye", [[a1, 0, 13], [Rect2(r.position.x, r.end.y - 2.6, r.size.x, 2.6), 0, 14]])
	# --- ÜNİVERSİTE: the tall beige grid, a window in every square
	r = rect.call("universite"); c = r.get_center(); var beige := _facade(Color("e6dac2"), Color("46606e"), Rect2i(4, 3, 8, 9), .4, Color("d3c6ac"))
	_shaft(b, beige, r, 4, 56, Color.WHITE, Vector2(20, 27)); s._walls(b, s.m_win, r.grow(-.3), 0, 4, Color("c0b498"), 16.0)
	b.box(flat, Vector3(c.x, 58, c.y), Vector3(8, 4, 14), Color("cdbfa4")); _lobby(b, Vector3(c.x, 0, r.end.y - .3), N, 5.0, T["universite"], Color("b7a98c"), Color("6b2f2a")); fin.call("universite")
	# --- OTOPARK: three open parking decks, a dark blue glass tower on top
	r = rect.call("otopark"); c = r.get_center(); var navy := _facade(Color("2d4d74"), Color("1f3a60"), Rect2i(1, 2, 15, 13), .35, Color("47709a"))
	for q in 3:
		_shaft(b, flat, r, 1.2 + q * 3.6, 3.6 + q * 3.6, Color("d5d0c6"), Vector2(10, 10), Color("8d8b88"), false); s._walls(b, flat, r.grow(-.5), q * 3.6, 1.3 + q * 3.6, Color("3a3d44"), 8.0)
	var rt := r.grow_individual(-1.2, -2.0, -1.2, -4.0); _shaft(b, navy, rt, 10.8, 48, Color.WHITE, Vector2(20, 27), Color("6b7886"))
	b.box(flat, Vector3(c.x - 3.2, 1.35, r.end.y + .02), Vector3(3.4, 2.7, .12), Color("23262c")); b.box(flat, Vector3(c.x - 3.2, 2.85, r.end.y + .06), Vector3(3.6, .3, .16), Color("ffc21e"))
	_lobby(b, Vector3(c.x + 2.6, 0, r.end.y), N, 3.0, ["", r, 0, "otopark", "OTOPARK · CAR PARK"], Color("47709a"), Color("1d4f9c")); fin.call("otopark", [[r, 0, 10.8], [rt, 10.8, 48]])
	# --- KÜTÜPHANE: cream stone with round-topped windows and a green copper roof
	r = rect.call("kutuphane"); c = r.get_center(); _shaft(b, cream, r, 0, 16, Color("fff6e4"), Vector2(20, 34), Color("8aa79c"), false)
	b.box(flat, Vector3(c.x, 16.3, c.y), Vector3(r.size.x + .8, .7, r.size.y + .8), Color("f7efdc"), 0.0, false, 0.0, 0)
	for sg: float in [-1.0, 1.0]: b.quad(flat, Vector3(c.x + sg * (r.size.x * .5 + .2), 16.6, r.end.y + .2), Vector3(c.x + sg * (r.size.x * .5 + .2), 16.6, r.position.y - .2), Vector3(c.x + sg * 3.4, 21, r.position.y + 2), Vector3(c.x + sg * 3.4, 21, r.end.y - 2), Vector3(sg, .6, 0).normalized(), Color("5f9a8c"))
	for zz in [[r.end.y + .2, r.end.y - 2, 1.0], [r.position.y - .2, r.position.y + 2, -1.0]]: b.quad(flat, Vector3(r.position.x - .2, 16.6, zz[0]), Vector3(r.end.x + .2, 16.6, zz[0]), Vector3(c.x + 3.4, 21, zz[1]), Vector3(c.x - 3.4, 21, zz[1]), Vector3(0, .4, zz[2]).normalized(), Color("6aa697"))
	s._top(b, Rect2(c.x - 3.4, r.position.y + 2, 6.8, r.size.y - 4), 21, Color("86b5a8")); b.cyl(flat, Vector3(c.x, 21, c.y), .9, .9, 1.0, 8, Color("f7efdc"))
	_lobby(b, Vector3(c.x, 0, r.end.y), N, 4.6, T["kutuphane"], Color("5f9a8c"), Color("2f5a50")); fin.call("kutuphane")
	# --- HASTANE: the tall grey stepped tower, shoulders at three heights, a ribbed crown
	r = rect.call("hastane"); c = r.get_center(); var grey := _facade(Color("d2c4b4"), Color("4b5f78"), Rect2i(3, 4, 10, 7), .42, Color("bdae9d"))
	var parts := [[r, 4.0, 22.0], [Rect2(r.position.x + 1.2, r.position.y + 1.4, r.size.x - 1.2, r.size.y - 2.4), 22.0, 42.0], [Rect2(r.position.x + 1.2, r.position.y + 3.6, r.size.x - 3.6, r.size.y - 4.6), 42.0, 57.0], [Rect2(r.position.x + 2.6, r.position.y + 5.4, r.size.x - 6.0, r.size.y - 7.6), 57.0, 69.0]]
	for q in parts: _shaft(b, grey, q[0], q[1], q[2], Color.WHITE, Vector2(22, 27.2), Color("9a9692"))
	s._walls(b, s.m_win, r.grow(-.5), 0, 4.0, Color("a8a39f"), 16.0); var cr: Rect2 = parts[3][0]
	for q in 7: b.box(flat, Vector3(cr.position.x + .5 + q * (cr.size.x - 1.0) / 6.0, 71, cr.get_center().y), Vector3(.5, 4, cr.size.y - .6), Color("cfccc8"), 0.0, false, 0.0, 0)
	b.box(flat, Vector3(cr.get_center().x, 70.6, cr.get_center().y), Vector3(cr.size.x - .8, 3, cr.size.y - 1.2), Color("8f8c8a"))
	_lobby(b, Vector3(c.x, 0, r.position.y + .5), S, 5.4, T["hastane"], Color("e8e6e2"), Color("b5292f")); var sol := [[r, 0, 22]]; for q in parts.slice(1): sol.append(q)
	fin.call("hastane", sol)
	# --- OTEL: green glass with a cut corner crown
	r = rect.call("otel"); c = r.get_center(); var green := _facade(Color("5fa898"), Color("3a8478"), Rect2i(1, 3, 15, 12), .5, Color("8cc8b8"))
	_shaft(b, green, r, 0, 36, Color.WHITE, Vector2(18, 24), Color("6f9a90")); _slant(b, green, r.grow_individual(-1.2, -1.2, -1.2, -3.0), 36, 42, 38, Color("e8f4f0"), Vector2(18, 24), Color("4f8a7e"))
	_lobby(b, Vector3(c.x, 0, r.position.y), S, 4.4, T["otel"], Color("2f6a5e"), Color("24564c")); fin.call("otel", [[r, 0, 36], [r.grow_individual(-1.2, -1.2, -1.2, -3.0), 36, 40]])
	# --- GÖKDELEN: the dark blue wedge over Trader Joe's, highest on the mall side; cream wings beside it
	r = rect.call("gokdelen"); c = r.get_center()
	_slant(b, navy, r, 0, 62, 49, Color("e9f0ff"), Vector2(20, 27), Color("5f7a96"))
	for x: float in [r.position.x - .05, r.end.x + .05]: b.beam(flat, Vector3(x, 62, r.position.y), Vector3(x, 49, r.end.y), .4, .6, Color("8fb4d4"))
	_lobby(b, Vector3(c.x, 0, r.position.y), S, 5.0, ["", r, 0, "gokdelen", "GÖKDELEN · SKYSCRAPER"], Color("47709a"), Color("1f3a60")); fin.call("gokdelen", [[r, 0, 50], [Rect2(r.position, Vector2(r.size.x, 3)), 50, 58]])
	for id: String in ["krem1", "krem2"]:
		r = rect.call(id); c = r.get_center(); _shaft(b, cream, r, 0, 11, Color("fff6e4"), Vector2(16, 30)); b.box(flat, Vector3(c.x, 8.1, c.y), Vector3(r.size.x + .3, .4, r.size.y + .3), Color("d8cdb6"), 0.0, false, 0.0, 0); fin.call(id)

# ---------------------------------------------------------------- dev: --cfbul=DIR [--bulviews=photo,street] (start with --at=-100,0,-1.57)
func dev_shots(dir: String) -> void:
	await get_tree().create_timer(6.0).timeout
	var views := [["photo", Vector3(-262, 64, 0), Vector3(-90, 9, 0), 13.0, 35.0], ["deck", Vector3(-206, 6.2, 0), Vector3(-60, 14, 0), 13.0, 50.0], ["street", Vector3(-150, 2.4, 6.6), Vector3(-60, 13, 0), 14.0, 60.0], ["front", Vector3(-96, 3, 0), Vector3(-58, 16, 0), 15.0, 65.0],
		["up", Vector3(-122, 2.2, -3), Vector3(-104, 24, -26), 14.0, 75.0], ["tj", Vector3(-118, 5, 42), Vector3(-100, 10, 18), 12.0, 75.0], ["north", Vector3(-122, 3, -38), Vector3(-104, 14, -62), 14.0, 75.0], ["ngarden", Vector3(-80, 9, -38), Vector3(-58, 2, -14), 13.0, 70.0], ["sgarden", Vector3(-80, 9, 38), Vector3(-58, 2, 14), 13.0, 70.0],
		["foot", Vector3(-163, 5, 12), Vector3(-176, 0, 0), 13.0, 70.0], ["back", Vector3(-30, 8, 12), Vector3(-58, 14, 0), 10.0, 70.0], ["book", Vector3(-76, 11, 42), Vector3(-60, 1, 62), 13.0, 65.0], ["aerial", Vector3(-110, 150, 60), Vector3(-108, 0, -4), 13.0, 70.0], ["night", Vector3(-262, 64, 0), Vector3(-90, 9, 0), 22.0, 35.0], ["night2", Vector3(-150, 2.4, 6.6), Vector3(-60, 13, 0), 22.0, 60.0], ["shop", Vector3(-38, 5, -156), Vector3(-50, 2, -171), 13.0, 65.0],
		["gok", Vector3(-116, 2.6, 5), Vector3(-100, 7, 16), 19.5, 70.0], ["gok2", Vector3(-84, 4, 30), Vector3(-100, 8, 18), 19.5, 70.0], ["gok3", Vector3(-96, 3, -8), Vector3(-104, 5, 14.7), 19.5, 40.0], ["gok4", Vector3(-88.4, 4, 13.5), Vector3(-90.8, 3, 21), 19.5, 70.0]]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bulviews="): var keep := a.substr(11).split(","); views = views.filter(func(v): return v[0] in keep)
	var cam := Camera3D.new(); cam.far = 600.0; world.add_child(cam); var p := world.get_node("Torii") as CharacterBody3D
	for v in views:
		if SkyCycle.me and SkyCycle.me._pin_h != float(v[3]): SkyCycle.me._pin_h = float(v[3]); await get_tree().create_timer(1.0).timeout
		var at: Vector3 = v[1]; p.global_position = Vector3(clampf(at.x, -190, -30), 1.0 if at.x > -178 else 4.0, clampf(at.z, -38, 38) + 1.0)
		cam.fov = v[4]; cam.global_position = at; cam.look_at(v[2]); cam.make_current(); await get_tree().create_timer(1.6).timeout
		for n in get_tree().root.find_children("*", "CanvasLayer", true, false): (n as CanvasLayer).visible = false
		cam.make_current(); for _i in 4: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(dir.path_join("bul_%s.png" % v[0]))
	print("BULSHOTS done")
	get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
