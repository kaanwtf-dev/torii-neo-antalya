# MIDTOWN CANOPY (8.4 "soul", builder 52_): the tree tunnels of Midtown (scripts/midtown.gd) + lighter street trees
# elsewhere. See godot/CITY_KIT.md ("Midtown") and TURKCE.md.
#   canopy_tree   big plane / elm street trees in sidewalk pits on both sides of Midtown's tunnel streets (z = 80, z = 120,
#                 x = 40): 4 m of bare trunk, then layered leaf clumps leaning over the road so both rows meet over the
#                 middle (lowest leaves ~5 m: cars, the bus, the bike and the camera pass under). Some gold (autumn).
#   canopy_shade  dappled leaf shade on the pavement + the road under each tunnel tree: see-through decals with their
#                 own material, fading out at dusk and back in at dawn (Bus "night")
#   canopy_light  lighter street trees on the quiet streets outside Midtown (z = 80 west, z = -160, x = -160)
#   canopy_lawn   front-yard lawns with a paved path on Midtown's house lots (Midtown.lots(): the house part stays free
#   canopy_hedge  low hedges along the lots' fronts, a gap at the path          for the Victorian builder)
#   canopy_ivy    ivy on Midtown's side / back walls (a few elsewhere downtown)
# Words she meets: ağaç, gölge, çit, sarmaşık, bahçe. Colliders on trunks only.
extends RefCounted

const LIGHT_Z := [80.0, -160.0]          # quiet streets with light trees (z = 80 only west of Midtown)
const LIGHT_X := [-160.0]
const TRUNK_H := 4.0
const SHADE_IN := 3.2                    # the shade strip: this far in over the pavement from the kerb ...
const SHADE_OUT := 4.2                   # ... and this far out over the road
const SHADE_W := 7.4

static var _shade_mat: StandardMaterial3D
static var _tw: Tween

static func register() -> void:
	Props.register("canopy_tree", {
		"build": _tree_meshes, "place": _tree_spots,
		"r": 1.0, "free_r": .35, "free_h": 3.0, "wall": 2.75, "dist": 150.0, "density": [1.0, 1.0, 1.0],
		"regions": ["downtown"], "collider": {"cyl": Vector2(.26, 3.0)}})
	Props.register("canopy_shade", {
		"build": _shade_meshes, "place": _shade_spots,
		"r": .5, "decal": true, "dist": 50.0, "density": [1.0, 1.0, 1.0], "regions": ["downtown"]})
	Props.register("canopy_light", {
		"build": _light_meshes, "place": _light_spots,
		"r": .8, "free_r": .3, "free_h": 2.4, "dist": 90.0, "density": [1.0, .8, .6],
		"regions": ["downtown"], "collider": {"cyl": Vector2(.17, 2.2)}})
	Props.register("canopy_lawn", {
		"build": _lawn_meshes, "place": _lawn_spots,
		"r": 1.0, "decal": true, "dist": 90.0, "density": [1.0, 1.0, 1.0], "regions": ["downtown"]})
	Props.register("canopy_hedge", {
		"build": _hedge_meshes, "place": _hedge_spots,
		"r": .6, "free_r": .3, "free_h": .5, "dist": 90.0, "density": [1.0, 1.0, 1.0], "regions": ["downtown"]})
	Props.register("canopy_ivy", {
		"build": _ivy_meshes, "place": _ivy_spots,
		"r": .8, "free_off": .5, "free_r": .5, "free_h": 2.6, "dist": 90.0, "density": [1.0, .8, .6],
		"regions": ["downtown"]})
	# the shade fades with the light (Bus subscriptions are reset on every reload; register runs again then)
	Bus.on("night", func(d): canopy_fade(not bool(d.get("on", false))))

# ================================================================ helpers
static func canopy_fade(day: bool) -> void:
	if _shade_mat == null: return
	if _tw != null and _tw.is_valid(): _tw.kill()
	var a := .5 if day else 0.0
	if Props.me == null or not Props.me.is_inside_tree(): _shade_mat.albedo_color.a = a; return
	_tw = Props.me.create_tween()
	_tw.tween_property(_shade_mat, "albedo_color:a", a, 4.0)

static func _lamp_near(p: Vector2, d: float) -> bool:
	for lp in CityMap.lamp_posts:
		if absf(lp.x - p.x) < d and absf(lp.y - p.y) < d and lp.distance_to(p) < d: return true
	return false

static func _vic_lot_near(p: Vector2, d: float) -> bool:      # the Victorian builder's lots outside Midtown (41_victorian.gd)
	for l in load("res://scripts/kinds/41_victorian.gd")._extras(): if (l["rect"] as Rect2).grow(d).has_point(p): return true
	return false

static func _wall_close(p: Vector2, d: float) -> bool:
	var w := CityMap.nearest_wall(p.x, p.y, d + 1.0)
	return not w.is_empty() and float(w["dist"]) < d

# the tunnel trees' kerb spots (trees and their shade both use this, so they match)
static func _tunnel_slots(rect: Rect2) -> Array:
	var out := []
	if not Midtown.RECT.intersects(rect.grow(10.0)): return out
	for s in CityMap.curb_slots(rect, 9.0, 1.2, 5.5):
		var p: Vector2 = s["pos"]; var o: Vector2 = s["out"]
		if not Midtown.canopy_street(p, o): continue
		if Midtown.gate_near(p, 2.6):                                  # a house path starts here: step between two lots
			var al := Vector2(-o.y, o.x) * Midtown.LOT_W * .5
			p = p + al if not Midtown.gate_near(p + al, 2.6) else p - al
			if Midtown.gate_near(p, 2.6) or not rect.has_point(p): continue
			s = s.duplicate(); s["pos"] = p
		if _lamp_near(p, 3.0) or not CityMap.is_clear(p.x, p.y, .9) or _wall_close(p, 2.2): continue
		out.append(s)
	return out

# a low-poly leaf clump: an upside-down cone, a belt, a cap (closed all round, ~24 triangles)
static func _clump(m: Kit.Mesher, c: Vector3, r: float, h: float, skin, sides := 6, ph := 0.0) -> void:
	var lo := c - Vector3(0, h * .38, 0); var top := c + Vector3(0, h * .62, 0)
	var mid := c + Vector3(0, h * .26, 0)
	var A := []; var B := []
	for k in sides:
		var a := TAU * k / sides + ph
		var j := 1.0 + .12 * sin(a * 3.0 + ph * 5.0)                         # a little lumpy
		A.append(c + Vector3(sin(a), 0, cos(a)) * r * j)
		B.append(mid + Vector3(sin(a + PI / sides), 0, cos(a + PI / sides)) * r * .72 * j)
	for k in sides:
		var n := (k + 1) % sides
		m.tri(A[n], A[k], lo, skin)
		m.quad(A[k], A[n], B[n], B[k], skin)
		m.tri(B[k], B[n], top, skin)

static func _tube(m: Kit.Mesher, a: Vector3, b: Vector3, ra: float, rb: float, sides: int, skin) -> void:
	var up := (b - a).normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.z) < .9 else Vector3.RIGHT).normalized()
	var fwd := side.cross(up).normalized()
	for k in sides:
		var a0 := TAU * k / sides; var a1 := TAU * (k + 1) / sides
		var d0 := side * sin(a0) + fwd * cos(a0); var d1 := side * sin(a1) + fwd * cos(a1)
		m.quad(a + d0 * ra, a + d1 * ra, b + d1 * rb, b + d0 * rb, skin, Rect2(k / float(sides), 0, 1.0 / sides, 1))

static func _w(i: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < i.get_width() and y < i.get_height(): i.set_pixel(x, y, c)

# ================================================================ tiles (clean flat pixels, mid tones)
static func _tiles() -> void:
	Kit.tile("canopy_leaf", 16, 16, func(i: Image): _p_leaf(i, Color("6aa24a"), Color("8cc061"), Color("558c3c")))
	Kit.tile("canopy_gold", 16, 16, func(i: Image): _p_leaf(i, Color("d9a63e"), Color("f0c75a"), Color("b9842f")))
	Kit.tile("canopy_bark", 8, 16, func(i: Image):
		i.fill(Color("a39a7a"))
		for r in [Rect2i(0, 1, 4, 4), Rect2i(4, 6, 4, 5), Rect2i(1, 11, 4, 4)]: Kit.p_rect(i, r.position.x, r.position.y, r.size.x, r.size.y, Color("cfc8a6"))
		for r in [Rect2i(5, 1, 2, 3), Rect2i(0, 7, 2, 2), Rect2i(6, 13, 2, 3)]: Kit.p_rect(i, r.position.x, r.position.y, r.size.x, r.size.y, Color("857d5f")))
	Kit.tile("canopy_pit", 16, 16, func(i: Image):
		i.fill(Color("7a6650"))                                                         # soil
		Kit.p_frame(i, Color("8d939a"))                                   # steel grate
		for k in [3, 6, 9, 12]: Kit.p_rect(i, k, 1, 1, 14, Color("8d939a"))
		Kit.p_rect(i, 5, 5, 6, 6, Color("7a6650")))
	Kit.tile("canopy_lawn", 16, 16, func(i: Image):
		i.fill(Color("6fae4c"))
		for k in 7: Kit.p_rect(i, (k * 5 + 1) % 15, (k * 7 + 3) % 15, 1, 2, Color("84c05c"))
		for k in 3: _w(i, (k * 6 + 4) % 16, (k * 5 + 10) % 16, Color("f2eecf")))                 # a few daisies
	Kit.tile("canopy_path", 16, 16, func(i: Image):
		Kit.p_bricks(i, Color("c9b89a"), Color("b3a184"), 8, 4))
	Kit.tile("canopy_hedge", 16, 8, func(i: Image):
		i.fill(Color("4f8f3a"))
		for k in 8: Kit.p_rect(i, (k * 5 + 2) % 15, (k * 3 + 1) % 7, 2, 1, Color("67a64a")))
	Kit.tile("canopy_hedge_fl", 16, 8, func(i: Image):
		i.fill(Color("4f8f3a"))
		for k in 8: Kit.p_rect(i, (k * 5 + 2) % 15, (k * 3 + 1) % 7, 2, 1, Color("67a64a"))
		for k in 5: Kit.p_rect(i, (k * 7 + 1) % 15, (k * 5 + 2) % 7, 1, 1, Color("f4f0f2")))
	Kit.tile("canopy_ivy", 16, 32, func(i: Image): _p_ivy(i))

static func _p_leaf(i: Image, base: Color, light: Color, dark: Color) -> void:
	i.fill(base)
	for k in 7:
		var x := (k * 5 + 2) % 14; var y := (k * 7 + 1) % 14
		Kit.p_rect(i, x, y, 2, 1, light); Kit.p_rect(i, x + 1, y + 1, 1, 1, light)
	for k in 4:
		Kit.p_rect(i, (k * 9 + 6) % 14, (k * 5 + 8) % 14, 2, 1, dark)

# ivy: a dense green foot that thins out upwards (row 0 = the top); see-through gaps
static func _p_ivy(i: Image) -> void:
	var g := [Color("4e8c38"), Color("62a246"), Color("3f7a30")]
	for y in 32:
		var fill := clampf((y - 2) / 22.0, 0.0, 1.0)                 # 0 at the top, 1 from row 24 down
		for x in 16:
			var h := (x * 37 + y * 11 + (x * y) % 7) % 100
			var strand := (x == 3 or x == 8 or x == 13) and y > 1 + (x % 5)
			if h < int(fill * 92.0) or (strand and h % 3 != 0):
				i.set_pixel(x, y, g[(x + y * 3) % 3])

# ================================================================ canopy_tree
static func _tree_meshes() -> Array:
	_tiles()
	var out := []
	for v in 3:
		var m := Kit.mesher()
		m.decal(Vector3(0, .03, 0), 1.3, 1.3, "canopy_pit")
		var lean := .45 + .15 * v
		var t0 := Vector3(0, 0, 0); var t1 := Vector3(0, 2.0, lean * .3); var t2 := Vector3(.05 * (v - 1), TRUNK_H, lean)
		_tube(m, t0, t1, .24, .2, 6, "canopy_bark")
		_tube(m, t1, t2, .2, .15, 6, "canopy_bark")
		# limbs: out over the road, sideways, up
		var L := [Vector3(-1.4, 5.5, 1.4 + .3 * v), Vector3(1.5, 5.8, 2.6), Vector3(0, 6.4, -.2)]
		for e in L: _tube(m, t2, e, .12, .06, 5, "canopy_bark")
		var g0 := ["canopy_leaf", Color.WHITE]; var g1 := ["canopy_leaf", Color("d4ead0")]; var g2 := ["canopy_leaf", Color("b9dcae")]; var g3 := ["canopy_leaf", Color("a9cf9c")]
		var gold := ["canopy_gold", Color.WHITE]
		var C := [                                                    # [centre, radius, height, skin]
			[Vector3(-1.7, 6.0, 1.3), 1.9, 2.3, g0],
			[Vector3(1.6, 6.2, 2.5), 2.0, 2.4, g1],
			[Vector3(.2, 6.1, 4.5), 1.9, 2.0, g0],                     # over the road: meets the other row's
			[Vector3(0, 7.3, 1.4), 2.2, 2.6, g2],
			[Vector3(-.4, 6.6, -1.0), 1.6, 2.0, g1],
			[Vector3(-1.2, 6.9, 3.4), 1.8, 2.0, g3],                   # fillers: close the gaps between the clumps
			[Vector3(1.3, 7.6, .2), 1.7, 2.0, g3],
			[Vector3(.9, 5.6, 3.6), 1.4, 1.6, g2]]
		if v == 1: C[4][0] = Vector3(.9, 6.8, -.6); C[2][0] = Vector3(-.6, 6.3, 4.3)
		if v == 2: C[1][3] = gold; C[4][3] = gold; C[6][3] = ["canopy_gold", Color("f2dcae")]                     # autumn: two gold clumps
		for k in C.size(): _clump(m, C[k][0], C[k][1], C[k][2], C[k][3], 6, .4 * k + .9 * v)
		out.append(m.commit())
	return out

static func _tree_spots(rect: Rect2, rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in _tunnel_slots(rect):
		var p: Vector2 = s["pos"]
		var v := 2 if CityMap.roll(p.x, p.y, "canopy_gold") < .22 else rng.randi() % 2
		var a := Props.at(p, s["yaw"] + rng.randf_range(-.12, .12), v, rng.randf_range(.94, 1.08))
		var r := CityMap.roll(p.x, p.y, "canopy_meet")
		if r < .12: a["read"] = ["agac", "", "meet"]
		elif r < .24: a["read"] = ["golge", "", "meet"]           # the shade under it (the decal itself never glows)
		out.append(a)
	return out

# ================================================================ canopy_shade (own see-through material)
static func _shade_tex() -> ImageTexture:
	var S := 32
	var img := Image.create(S, S, true, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var blobs := [Vector3(8, 9, 7), Vector3(19, 7, 7), Vector3(25, 15, 6), Vector3(14, 17, 8), Vector3(7, 22, 6), Vector3(21, 25, 6), Vector3(13, 27, 4)]
	for y in S:
		for x in S:
			var inside := false
			for b in blobs:
				if Vector2(x + .5 - b.x, y + .5 - b.y).length() < b.z: inside = true; break
			var fleck := ((x * 7 + y * 13) % 11 == 0)   # sun flecks through the leaves
			if inside and not fleck: img.set_pixel(x, y, Color(1, 1, 1, 1))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func _shade_meshes() -> Array:
	if _shade_mat == null:
		var m := StandardMaterial3D.new()
		m.albedo_texture = _shade_tex()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		m.albedo_color = Color(.07, .12, .10, .5)
		m.resource_name = "canopy_shade"
		_shade_mat = m
	var day := SkyCycle.me == null or not SkyCycle.me.night
	_shade_mat.albedo_color.a = .5 if day else 0.0
	var total := SHADE_IN + SHADE_OUT
	# v0: the pavement part (centre SHADE_IN / 2 in from the kerb), v1: the road part
	return [_shade_piece(-SHADE_IN * .5, SHADE_IN * .5, total), _shade_piece(SHADE_OUT * .5, SHADE_OUT * .5, total)]

static func _shade_piece(cz: float, hd: float, total: float) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var P := [Vector3(-SHADE_W * .5, 0, hd), Vector3(SHADE_W * .5, 0, hd), Vector3(SHADE_W * .5, 0, -hd), Vector3(-SHADE_W * .5, 0, -hd)]
	for k in [0, 2, 1, 0, 3, 2]:
		var q: Vector3 = P[k]
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2((q.x + SHADE_W * .5) / SHADE_W, (SHADE_OUT - (cz + q.z)) / total))
		st.add_vertex(q)
	var am := st.commit()
	am.surface_set_material(0, _shade_mat)
	return am

static func _shade_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in _tunnel_slots(rect):
		var p: Vector2 = s["pos"]; var o: Vector2 = s["out"]
		var kerb := p + o * 1.2
		var a := Props.at(kerb - o * SHADE_IN * .5, s["yaw"], 0)
		out.append(a)
		out.append(Props.at(kerb + o * SHADE_OUT * .5, s["yaw"], 1))
	return out

# ================================================================ canopy_light (the quiet streets)
static func _light_meshes() -> Array:
	_tiles()
	var out := []
	for v in 2:
		var m := Kit.mesher()
		m.decal(Vector3(0, .03, 0), 1.0, 1.0, "canopy_pit")
		_tube(m, Vector3.ZERO, Vector3(0, 2.6, .2), .15, .1, 5, "canopy_bark")
		var g := ["canopy_leaf", Color("dcefd2") if v == 0 else Color.WHITE]
		_clump(m, Vector3(0, 3.4, .3), 1.5, 1.9, g, 6, .3)
		_clump(m, Vector3(.5 - v, 4.3, .5), 1.1, 1.5, ["canopy_leaf", Color("c6e2b8")], 5, 1.1)
		if v == 1: _clump(m, Vector3(.8, 3.6, -.4), .9, 1.2, ["canopy_gold", Color.WHITE], 5, 2.0)
		out.append(m.commit())
	return out

static func _light_spots(rect: Rect2, rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in CityMap.curb_slots(rect, 10.0, 1.2, 5.5):
		var p: Vector2 = s["pos"]; var o: Vector2 = s["out"]
		if Midtown.has(p.x, p.y): continue
		var b: int = s["block"]
		if b >= 0 and b < CityMap.blocks.size() and str(CityMap.blocks[b]["special"]) != "": continue
		var c := p + o * 5.7; var on := false
		if absf(o.x) > .5:
			for L in LIGHT_X: on = on or absf(c.x - L) < 1.5
		else:
			for L in LIGHT_Z: on = on or absf(c.y - L) < 1.5
		if not on or CityMap.roll(p.x, p.y, "canopy_ls") > .7 or _lamp_near(p, 3.0) or _wall_close(p, 1.8): continue
		if _vic_lot_near(p, 2.6): continue        # 10.3: a crown poked into the Victorian apartment at (-170, 135)
		var a := Props.at(p, s["yaw"], rng.randi() % 2, rng.randf_range(.9, 1.1))
		if CityMap.roll(p.x, p.y, "canopy_meet") < .1: a["read"] = ["agac", "", "meet"]
		out.append(a)
	return out

# ================================================================ lawns + hedges on the house lots
static func _lots_in(rect: Rect2) -> Array:
	if not Midtown.RECT.intersects(rect): return []
	return Midtown.lots().filter(func(l): return rect.has_point((l["yard"] as Rect2).get_center()))

static func _lawn_meshes() -> Array:
	_tiles()
	var m := Kit.mesher()
	var w := Midtown.LOT_W; var d := Midtown.YARD1 - Midtown.YARD0
	var side := (w - 1.2) * .5
	m.decal(Vector3(-(.6 + side * .5), 0, 0), side, d, "canopy_lawn")
	m.decal(Vector3(.6 + side * .5, 0, 0), side, d, "canopy_lawn")
	m.decal(Vector3(0, 0, 0), 1.2, d, "canopy_path")
	return [m.commit()]

static func _lawn_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for l in _lots_in(rect):
		var a := Props.at((l["yard"] as Rect2).get_center(), l["yaw"], 0)
		if int(l["id"]) % 4 == 1: a["read"] = ["bahce", "", "meet"]
		out.append(a)
	return out

static func _hedge_meshes() -> Array:
	_tiles()
	var out := []
	var L := (Midtown.LOT_W - 1.4) * .5 - .2
	for t in ["canopy_hedge", "canopy_hedge_fl"]:
		var m := Kit.mesher()
		m.box(Vector3(0, .32, 0), Vector3(L, .64, .5), {"side": t, "top": ["canopy_hedge", Color("e4f2d8")]})
		out.append(m.commit())
	return out

static func _hedge_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	var L := (Midtown.LOT_W - 1.4) * .5 - .2
	for l in _lots_in(rect):
		var o: Vector2 = l["out"]; var al := Vector2(-o.y, o.x)
		var g: Vector2 = l["gate"] - o * .35
		var v := 1 if CityMap.roll(g.x, g.y, "canopy_hfl") < .35 else 0
		for sgn in [-1.0, 1.0]:
			var a := Props.at(g + al * sgn * (.7 + .1 + L * .5), l["yaw"], v)
			if sgn > 0 and int(l["id"]) % 3 == 0: a["read"] = ["cit", "", "meet"]
			out.append(a)
	return out

# ================================================================ ivy on side / back walls
static func _ivy_meshes() -> Array:
	_tiles()
	var out := []
	for h in [3.4, 4.8]:
		var m := Kit.mesher(); m.layer = "cut"
		m.board(Vector3(0, h * .5, .02), 2.4, h, "canopy_ivy")
		m.board(Vector3(.9, h * .32, .05), 1.2, h * .64, ["canopy_ivy", Color("dcefd2")])
		out.append(m.commit())
	return out

static func _ivy_spots(rect: Rect2, rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in CityMap.wall_slots(rect, 3.0, .04, 1.6):
		if bool(s["front"]) or float(s["w"]) < 3.5: continue
		var p: Vector2 = s["pos"]
		var share := .22 if Midtown.has(p.x, p.y) else .03
		if CityMap.roll(p.x, p.y, "canopy_ivy") > share: continue
		var a := Props.at(p, s["yaw"], rng.randi() % 2)
		if CityMap.roll(p.x, p.y, "canopy_im") < .4: a["read"] = ["sarmasik", "", "meet"]
		out.append(a)
	return out
