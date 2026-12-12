# Surfaces (8.3, builder 45_): texture VARIETY on city.glb's buildings, without touching a single mesh.
#
# 7.2's city has only three facade pictures (cream with balconies, red brick, grey concrete: city_Image_6/15, 8/10,
# 12/17), repeated on all ~100 buildings. Every chunk surface that uses one of them gets a surface-override
# ShaderMaterial instead (one per original material, so NO extra draw calls and the chunk meshes, their colliders,
# Ambient's and CityFix's edits stay exactly as they are). The shader:
#   - finds WHICH building a wall belongs to (a small lookup picture of CityMap's footprints, read in the vertex
#     shader a little inside the wall), so every building gets its own look, the same every launch;
#   - picks a facade style for it from a Texture2DArray of clean PS1 facades painted in code below (stucco with
#     shutters, balconies, arches, terraces, red and buff brick, concrete panels, ceramic tiles, limestone), keeping
#     7.2's family (a brick building stays brick-ish, a grey block stays modern);
#   - paints the stucco in an Antalya colour (whites, creams, sand, peach, terracotta, pink, mint, pale blue...):
#     only the wall pixels take the paint (alpha 0.75 in the facade picture), shutters / frames / glass keep theirs;
#   - weathers it cleanly: a darker band along the ground, a darker parapet line under the roof, drips under some
#     sills (painted into the pictures, one shade darker, never noise);
#   - lights a different set of windows per building at night (warm, a few TV-blue), following the same night value
#     SkyCycle gives the old window materials (copied from the material it replaced).
# The facade pictures: 96 x 192 px, 3 windows across and 3 floors, like 7.2's (so the window grid per wall is unchanged).
# Pixel alpha: 1.0 = plain, 0.75 = wall (takes the building's paint), 0.5 = window glass (may light up at night).
# Installed from scripts/kinds/45_surfaces.gd (register). Dev: --surfaces=off (the city as before: before shots),
# --surfaces=nofacades (only the ground decals).
extends Node

const FACADE_TEX := {"city_Image_6.png": 0, "city_Image_15.png": 0, "city_Image_8.png": 1, "city_Image_10.png": 1,
	"city_Image_12.png": 2, "city_Image_17.png": 2}
const W := 96
const H := 192
const A_PLAIN := 1.0
const A_WALL := .75
const A_GLASS := .5

# style layers
enum { S_AEGEAN, S_BALCONY, S_ARCH, S_PASTEL, S_TERRACE, S_STONE, S_BRICK_RED, S_BRICK_BUFF, S_CONCRETE, S_TILE }
const N_STYLES := 10
# 7.2's family -> the styles a building of that family may get
const FAMILY := [
	[S_AEGEAN, S_BALCONY, S_ARCH, S_PASTEL, S_TERRACE, S_STONE, S_BALCONY, S_AEGEAN],        # cream balconies (homes)
	[S_BRICK_RED, S_BRICK_BUFF, S_BRICK_RED, S_STONE, S_ARCH, S_BALCONY, S_BRICK_BUFF, S_PASTEL],   # brick
	[S_CONCRETE, S_TILE, S_TERRACE, S_PASTEL, S_AEGEAN, S_CONCRETE, S_TERRACE, S_TILE]]      # grey blocks
# Antalya paint (light, clean): whites, creams, sand, peach, terracotta, pink, mint, pale blue, pale yellow, lilac
const PAINT := ["f4f1ea", "efe3c8", "eed6a4", "edbd98", "dc9a74", "f0c7c0", "cfe3d0", "c8dbe8", "f2e6a8", "e3d4e6",
	"f6efe2", "e8cfb0"]

var _src := {}                     # my ShaderMaterial -> the BaseMaterial3D it replaced (SkyCycle still drives that one)
var _probe: BaseMaterial3D         # any one replaced window material: its emission energy = the night value
var _night := -1.0
var count := 0                     # surfaces restyled (dev print)

static func install(world: Node3D) -> Node:
	if world == null: return null
	var city := _find_city(world)
	if city == null: push_warning("Surfaces: no city.glb under the world"); return null
	var me = load("res://scripts/surfaces_facades.gd").new()
	me.name = "SurfacesFacades"
	world.add_child(me)
	var t0 := Time.get_ticks_usec()
	me._apply(city)
	if OS.has_feature("editor"): print("SURFACES facades: %d surfaces in %d materials, %.1f ms" % [me.count, me._src.size(), (Time.get_ticks_usec() - t0) / 1000.0])
	return me

static func _find_city(world: Node3D) -> Node3D:
	for c in world.get_children():
		if not (c is Node3D): continue
		for k in c.get_children():
			if k is MeshInstance3D and str(k.name).begins_with("chunk_"): return c
	return null

# ---------------------------------------------------------------- the swap
func _apply(city: Node3D) -> void:
	var tex := _facades()
	var bm := _building_map()
	var mats := {}                                       # original material -> my ShaderMaterial
	var shader := Shader.new(); shader.code = SHADER
	var stack: Array = [city]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children(): stack.append(c)
		if not (n is MeshInstance3D): continue
		var mi := n as MeshInstance3D
		if mi.mesh == null: continue
		for s in mi.mesh.get_surface_count():
			if mi.get_surface_override_material(s) != null: continue
			var m = mi.mesh.surface_get_material(s)
			if not (m is BaseMaterial3D): continue
			var b := m as BaseMaterial3D
			if b.albedo_texture == null or b.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED: continue
			var fam = FACADE_TEX.get(b.albedo_texture.resource_path.get_file())
			if fam == null: continue
			if not mats.has(b):
				var sm := ShaderMaterial.new(); sm.shader = shader
				sm.resource_name = "surfaces_" + b.resource_name
				sm.set_shader_parameter("facades", tex)
				sm.set_shader_parameter("bmap", bm[0])
				sm.set_shader_parameter("bmap_rect", bm[1])
				sm.set_shader_parameter("uv_scale", Vector2(b.uv1_scale.x, b.uv1_scale.y))
				sm.set_shader_parameter("uv_offset", Vector2(b.uv1_offset.x, b.uv1_offset.y))
				sm.set_shader_parameter("styles", PackedInt32Array(FAMILY[int(fam)]))
				sm.set_shader_parameter("nstyles", FAMILY[int(fam)].size())
				sm.set_shader_parameter("paints", PackedColorArray(PAINT.map(func(h): return Color(h))))
				sm.set_shader_parameter("npaints", PAINT.size())
				sm.set_shader_parameter("fam", int(fam))
				sm.set_shader_parameter("night", 0.0)
				sm.set_shader_parameter("rough", b.roughness)            # the same (lack of) shine as the material it replaces
				sm.set_shader_parameter("spec", 0.0)                       # 8.5 matte: no sheen at all
				mats[b] = sm; _src[sm] = b
				b.set_meta("facade_replaced", true)                  # no longer drawn: Atmosphere's flicker skips it
				if b.emission_enabled and _probe == null: _probe = b
			mi.set_surface_override_material(s, mats[b]); count += 1
	_follow_night(true)

# the night value SkyCycle gives the old window materials (0 by day .. 1 at night): one float read a frame, the
# uniforms set only when it changed (dusk and dawn)
func _process(_dt: float) -> void:
	_follow_night(false)

func _follow_night(force: bool) -> void:
	# SkyCycle.neon is the value it gives the old window materials; read it, not the probe, so a neon flicker that
	# lands on the probe material (Atmosphere) can't make every facade in the city blink at once
	var k := 0.0
	if SkyCycle.me and SkyCycle.me.can_process(): k = SkyCycle.me.neon
	elif _probe: k = _probe.emission_energy_multiplier
	elif SkyCycle.me and SkyCycle.me.night: k = 1.0
	if not force and is_equal_approx(k, _night): return
	_night = k
	for sm in _src: (sm as ShaderMaterial).set_shader_parameter("night", k)

# ---------------------------------------------------------------- which building is where
# RGBA8, 1 px per `px` metres over every CityMap footprint: R = building id + 1, G = ground y ((y + 8) * 4),
# B = roof y ((y + 8) * 2). [ImageTexture, Vector4(x0, z0, px, 0)]
func _building_map() -> Array:
	CityMap.ensure()
	var lo := Vector2(INF, INF); var hi := Vector2(-INF, -INF)
	for b in CityMap.buildings:
		var r: Rect2 = b["rect"]
		lo = lo.min(r.position); hi = hi.max(r.end)
	if lo.x == INF: lo = Vector2.ZERO; hi = Vector2.ONE
	lo -= Vector2(4, 4); hi += Vector2(4, 4)
	var px := 1.0
	while (hi.x - lo.x) / px * (hi.y - lo.y) / px > 700000.0: px *= 2.0
	var w := int(ceil((hi.x - lo.x) / px)); var h := int(ceil((hi.y - lo.y) / px))
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for b in CityMap.buildings:
		var r: Rect2 = b["rect"]
		var c := r.get_center()
		var base := CityMap.terrain_y(c.x, c.y)
		var col := Color8(int(b["id"]) % 255 + 1, clampi(int(round((base + 8.0) * 4.0)), 0, 255), clampi(int(round((float(b["h"]) + 8.0) * 2.0)), 0, 255), 255)
		var g := r.grow(.5 * px)
		var x0 := int(floor((g.position.x - lo.x) / px)); var x1 := int(ceil((g.end.x - lo.x) / px))
		var z0 := int(floor((g.position.y - lo.y) / px)); var z1 := int(ceil((g.end.y - lo.y) / px))
		img.fill_rect(Rect2i(x0, z0, x1 - x0, z1 - z0).intersection(Rect2i(0, 0, w, h)), col)
	return [ImageTexture.create_from_image(img), Vector4(lo.x, lo.y, px, 0)]

# ---------------------------------------------------------------- the facade pictures
func _facades() -> Texture2DArray:
	var imgs: Array[Image] = []
	for s in N_STYLES:
		var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
		_paint(img, s)
		img.generate_mipmaps()
		imgs.append(img)
	var ta := Texture2DArray.new()
	ta.create_from_images(imgs)
	return ta

static func _c(hex: String, a := A_PLAIN) -> Color:
	var c := Color(hex); c.a = a; return c

static func _wall(v: float) -> Color: return Color(v, v, v, A_WALL)       # a paintable wall pixel (v = shade)

static func _r(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	img.fill_rect(Rect2i(x, y, w, h).intersection(Rect2i(0, 0, img.get_width(), img.get_height())), c)

# glass: mid blue with a lighter corner glint (never near-black)
static func _glass(img: Image, x: int, y: int, w: int, h: int, tone := "4f7194") -> void:
	_r(img, x, y, w, h, _c(tone, A_GLASS))
	var hi := Color(tone).lightened(.28); hi.a = A_GLASS
	for k in mini(w, h) / 3:
		if x + 1 + k < x + w and y + 1 + k * 2 < y + h: img.set_pixel(x + 1 + k, y + 1 + k * 2, hi)
	_r(img, x, y + h - 1, w, 1, _c(Color(tone).darkened(.15).to_html(), A_GLASS))

# a short clean drip under a sill: two pixels wide, one shade darker than the wall
static func _drip(img: Image, x: int, y: int, n: int, shade := .86) -> void:
	_r(img, x, y, 2, n, _wall(shade)); _r(img, x, y + n, 1, 2, _wall(shade + .04))

# deterministic "some windows": col 0..2, floor 0..2
static func _some(col: int, fl: int, salt: int) -> bool:
	return ((col * 7 + fl * 13 + salt * 5) % 5) < 2

static func _paint(img: Image, s: int) -> void:
	match s:
		S_AEGEAN: _p_aegean(img)
		S_BALCONY: _p_balcony(img)
		S_ARCH: _p_arch(img)
		S_PASTEL: _p_pastel(img)
		S_TERRACE: _p_terrace(img)
		S_STONE: _p_stone(img)
		S_BRICK_RED: _p_brick(img, "b45a43", "d2957e", "eadcc0", "f1ede4")
		S_BRICK_BUFF: _p_brick(img, "d0ad78", "e6d3aa", "b58f5c", "4f6a58")
		S_CONCRETE: _p_concrete(img)
		S_TILE: _p_tile(img)

# white-washed stucco, blue wooden shutters (Aegean)
static func _p_aegean(img: Image) -> void:
	img.fill(_wall(1.0))
	var sh := _c("3f6f9f"); var sl := _c("355f8a"); var fr := _c("f6f4ee")
	for fl in 3:
		var y0 := fl * 64
		for col in 3:
			var x0 := col * 32
			_r(img, x0 + 10, y0 + 16, 12, 30, fr)
			_glass(img, x0 + 11, y0 + 17, 10, 28)
			_r(img, x0 + 16, y0 + 17, 1, 28, fr)
			for side in [x0 + 4, x0 + 22]:
				_r(img, side, y0 + 16, 6, 30, sh)
				for k in range(y0 + 18, y0 + 45, 3): _r(img, side + 1, k, 4, 1, sl)
			_r(img, x0 + 8, y0 + 46, 16, 2, _c("e6e2d8"))                  # sill
			if _some(col, fl, 1): _drip(img, x0 + 13, y0 + 48, 5)
		_r(img, 0, y0 + 62, W, 2, _wall(.93))                               # floor line

# cream homes with iron balconies, green shutters and a flower pot or two
static func _p_balcony(img: Image) -> void:
	img.fill(_wall(1.0))
	var sh := _c("4f7f5c"); var sl := _c("44704f"); var iron := _c("5a5f6b"); var slab := _c("dcd7cc")
	for fl in 3:
		var y0 := fl * 64
		for col in 3:
			var x0 := col * 32
			_r(img, x0 + 10, y0 + 10, 12, 42, _c("eeeae2"))
			_glass(img, x0 + 11, y0 + 11, 10, 40, "557796")
			_r(img, x0 + 16, y0 + 11, 1, 40, _c("eeeae2"))
			for side in [x0 + 5, x0 + 22]:
				_r(img, side, y0 + 10, 5, 42, sh)
				for k in range(y0 + 12, y0 + 50, 3): _r(img, side + 1, k, 3, 1, sl)
			_r(img, x0 + 3, y0 + 52, 26, 3, slab)                           # balcony slab
			_r(img, x0 + 3, y0 + 55, 26, 1, _c("c2bdb2"))
			_r(img, x0 + 3, y0 + 40, 26, 1, iron)                           # rail
			for k in range(x0 + 3, x0 + 29, 3): _r(img, k, y0 + 41, 1, 11, iron)
			if _some(col, fl, 2):                                           # bougainvillea pot
				_r(img, x0 + 24, y0 + 47, 4, 4, _c("b8653f")); _r(img, x0 + 23, y0 + 43, 6, 4, _c("c9467c")); _r(img, x0 + 25, y0 + 42, 2, 2, _c("4f8f4f"))
			if _some(col, fl, 3): _drip(img, x0 + 8, y0 + 56, 4)

# arched windows with a stone surround and a little iron balconette
static func _p_arch(img: Image) -> void:
	img.fill(_wall(1.0))
	var stone := _c("e8dcc2"); var iron := _c("5d5a66")
	for fl in 3:
		var y0 := fl * 64
		for col in 3:
			var x0 := col * 32
			var cx := x0 + 16
			# surround: a rectangle with a round top
			_r(img, cx - 8, y0 + 20, 16, 28, stone)
			for yy in range(y0 + 12, y0 + 21):
				for xx in range(cx - 8, cx + 8):
					if Vector2(xx + .5 - cx, yy + .5 - (y0 + 20)).length() <= 8.0: img.set_pixel(xx, yy, stone)
			_glass(img, cx - 6, y0 + 21, 12, 26, "4c6d90")
			for yy in range(y0 + 14, y0 + 21):
				for xx in range(cx - 6, cx + 6):
					if Vector2(xx + .5 - cx, yy + .5 - (y0 + 21)).length() <= 6.0: img.set_pixel(xx, yy, _c("4c6d90", A_GLASS))
			_r(img, cx, y0 + 15, 1, 32, stone)
			_r(img, cx - 1, y0 + 11, 2, 2, _c("d6c8aa"))                    # keystone
			_r(img, cx - 9, y0 + 44, 18, 1, iron)                           # balconette
			for k in range(cx - 9, cx + 9, 2): _r(img, k, y0 + 45, 1, 4, iron)
			_r(img, cx - 9, y0 + 48, 18, 2, stone)
			if _some(col, fl, 4): _drip(img, cx + 3, y0 + 50, 6)
		_r(img, 0, y0 + 58, W, 3, _c("e2d6bc"))                               # string course

# plain pastel stucco, thick white frames, a cornice line per floor
static func _p_pastel(img: Image) -> void:
	img.fill(_wall(1.0))
	var fr := _c("f7f5f0"); var shade := _c("dedbd4")
	for fl in 3:
		var y0 := fl * 64
		for col in 3:
			var x0 := col * 32
			_r(img, x0 + 8, y0 + 15, 16, 32, fr)
			_glass(img, x0 + 10, y0 + 17, 12, 27, "5a7a9a")
			_r(img, x0 + 10, y0 + 29, 12, 1, fr)
			_r(img, x0 + 15, y0 + 17, 2, 27, fr)
			_r(img, x0 + 7, y0 + 13, 18, 2, shade)                          # lintel shadow
			_r(img, x0 + 7, y0 + 47, 18, 2, fr)
			if _some(col, fl, 5): _drip(img, x0 + 18, y0 + 49, 6)
		_r(img, 0, y0 + 60, W, 2, _c("f5f3ee")); _r(img, 0, y0 + 62, W, 2, _wall(.9))

# modern apartman: a balcony slab across each floor, glass rail, wide sliding windows
static func _p_terrace(img: Image) -> void:
	img.fill(_wall(1.0))
	var slab := _c("eeede8"); var alu := _c("bcc0c6"); var rail := _c("9fb6c2")
	for fl in 3:
		var y0 := fl * 64
		for col in 3:
			var x0 := col * 32
			_r(img, x0 + 3, y0 + 14, 26, 38, alu)
			_glass(img, x0 + 4, y0 + 15, 11, 36, "56789a")
			_glass(img, x0 + 17, y0 + 15, 11, 36, "56789a")
		_r(img, 0, y0 + 40, W, 12, rail)                                     # glass rail (opaque, light)
		_r(img, 0, y0 + 40, W, 1, _c("e8eef2"))
		for k in range(0, W, 16): _r(img, k, y0 + 40, 1, 12, _c("8aa1ad"))
		_r(img, 0, y0 + 52, W, 4, slab); _r(img, 0, y0 + 56, W, 1, _c("cfcdc6"))
		_r(img, 30, y0 + 57, 2, 5, _wall(.88))                                # a drip from a slab drain
		_r(img, 62, y0 + 57, 2, 3, _wall(.9))

# old-town limestone blocks with wooden shutters (Kaleiçi)
static func _p_stone(img: Image) -> void:
	img.fill(_c("dccfb3"))
	for y in H:
		for x in W:
			var row := y / 6
			if y % 6 == 5 or (x + (6 if row % 2 == 1 else 0)) % 12 == 11: img.set_pixel(x, y, _c("cbbd9e"))
	var wood := _c("8a5d3d"); var wl := _c("7a5034")
	for fl in 3:
		var y0 := fl * 64
		for col in 3:
			var x0 := col * 32
			_r(img, x0 + 8, y0 + 14, 16, 34, _c("eae1cc"))
			_glass(img, x0 + 10, y0 + 16, 12, 30, "52708c")
			for side in [x0 + 3, x0 + 23]:
				_r(img, side, y0 + 15, 6, 32, wood)
				for k in range(y0 + 17, y0 + 46, 3): _r(img, side + 1, k, 4, 1, wl)
			_r(img, x0 + 7, y0 + 48, 18, 2, _c("e8ddc4"))
			_r(img, x0 + 7, y0 + 12, 18, 2, _c("e8ddc4"))

# brick: clean bricks, light mortar, a lintel and a sill per window
static func _p_brick(img: Image, brick: String, mortar: String, trim: String, frame: String) -> void:
	img.fill(_c(brick))
	for y in H:
		for x in W:
			var row := y / 4
			if y % 4 == 3 or (x + (4 if row % 2 == 1 else 0)) % 8 == 7: img.set_pixel(x, y, _c(mortar))
	# a few bricks a shade off (clean, regular, not noise)
	var off := Color(brick).darkened(.08); off.a = 1.0
	for k in 18:
		var bx := ((k * 37) % 12) * 8 + (4 if ((k * 11) % 48) % 2 == 1 else 0); var by := ((k * 11) % 48) * 4
		_r(img, bx, by, 7, 3, off)
	for fl in 3:
		var y0 := fl * 64
		for col in 3:
			var x0 := col * 32
			_r(img, x0 + 8, y0 + 12, 16, 4, _c(trim))                       # lintel
			_r(img, x0 + 9, y0 + 16, 14, 30, _c(frame))
			_glass(img, x0 + 10, y0 + 17, 12, 28, "4d6e92")
			_r(img, x0 + 15, y0 + 17, 2, 28, _c(frame))
			_r(img, x0 + 10, y0 + 30, 12, 1, _c(frame))
			_r(img, x0 + 7, y0 + 46, 18, 3, _c(trim))                       # sill
			if _some(col, fl, 6):
				var d := Color(brick).darkened(.12); d.a = 1.0
				_r(img, x0 + 12, y0 + 49, 2, 5, d)

# concrete panels with aluminium windows
static func _p_concrete(img: Image) -> void:
	img.fill(_c("bfc2c5"))
	for fl in 3:
		var y0 := fl * 64
		_r(img, 0, y0 + 63, W, 1, _c("a9adb3"))
		_r(img, 0, y0 + 56, W, 1, _c("cdd0d3"))
		for col in 3:
			var x0 := col * 32
			_r(img, x0 + 31, y0, 1, 64, _c("acb0b6"))
			_r(img, x0 + 5, y0 + 14, 22, 32, _c("d7d9dc"))
			_glass(img, x0 + 6, y0 + 15, 20, 30, "567595")
			_r(img, x0 + 15, y0 + 15, 2, 30, _c("d7d9dc"))
			_r(img, x0 + 6, y0 + 25, 20, 1, _c("d7d9dc"))
			if _some(col, fl, 7): _r(img, x0 + 8, y0 + 46, 2, 6, _c("b2b5b9")); _r(img, x0 + 8, y0 + 52, 1, 2, _c("b8bbbf"))

# 70s apartman with small ceramic tile cladding (pale blue and white) and white frames
static func _p_tile(img: Image) -> void:
	img.fill(_c("e4ebee"))
	for y in H:
		for x in W:
			if y % 4 == 3 or x % 4 == 3: img.set_pixel(x, y, _c("cdd7dc"))
			elif ((x / 4) + (y / 4) * 3) % 7 == 0: img.set_pixel(x, y, _c("a9cadb"))
	for fl in 3:
		var y0 := fl * 64
		_r(img, 0, y0 + 50, W, 14, _c("8fb8cf"))                              # a blue tile band under the windows
		for k in range(0, W, 4): _r(img, k + 3, y0 + 50, 1, 14, _c("7ea9c1"))
		_r(img, 0, y0 + 50, W, 1, _c("f2f5f6"))
		for col in 3:
			var x0 := col * 32
			_r(img, x0 + 4, y0 + 14, 24, 34, _c("f4f4f2"))
			_glass(img, x0 + 6, y0 + 16, 20, 31, "567a9c")
			_r(img, x0 + 15, y0 + 16, 2, 31, _c("f4f4f2"))

# ---------------------------------------------------------------- the shader
const SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_disabled;   // 8.5 matte: PS1 had no shine

uniform sampler2DArray facades : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D bmap : filter_nearest, repeat_disable;
uniform vec4 bmap_rect;                 // x0, z0, metres per pixel
uniform vec2 uv_scale = vec2(1.0);
uniform vec2 uv_offset = vec2(0.0);
uniform int styles[8];
uniform int nstyles = 1;
uniform vec4 paints[12] : source_color;
uniform int npaints = 1;
uniform int fam = 0;
uniform float night = 0.0;
uniform float rough = 1.0;
uniform float spec = 0.5;

varying flat int v_layer;
varying flat vec3 v_paint;
varying flat uint v_seed;
varying float v_up;                     // metres over the building's ground
varying float v_down;                   // metres under its roof
varying flat float v_weather;

uint hsh(uint x) {
	x ^= x >> 16u; x *= 2146121005u; x ^= x >> 15u; x *= 2221713035u; x ^= x >> 16u;
	return x;
}

void vertex() {
	UV = UV * uv_scale + uv_offset;
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec2 q = wp.xz - wn.xz * (0.6 + bmap_rect.z * 0.5);
	ivec2 sz = textureSize(bmap, 0);
	ivec2 px = ivec2(floor((q - bmap_rect.xy) / bmap_rect.z));
	vec4 b = vec4(0.0);
	if (px.x >= 0 && px.y >= 0 && px.x < sz.x && px.y < sz.y) b = texelFetch(bmap, px, 0);
	uint id = uint(b.r * 255.0 + 0.5);
	float base = 0.0; float roof = 1000.0;
	if (id == 0u) {                      // not one of CityMap's footprints: one pick per street block (streets every
		ivec2 cell = ivec2(floor(q / 40.0));       // 40 m), so a wall never changes style halfway along
		id = uint(cell.x * 73 + cell.y * 151 + 100000);
	} else {
		base = b.g * 255.0 / 4.0 - 8.0;
		roof = b.b * 255.0 / 2.0 - 8.0;
	}
	uint h = hsh(id * 2654435761u + uint(fam) * 97u + 11u);
	v_seed = h;
	v_layer = styles[int(h % uint(max(nstyles, 1)))];
	v_paint = paints[int((h >> 8u) % uint(max(npaints, 1)))].rgb;
	v_weather = float((h >> 16u) % 3u);
	v_up = wp.y - base;
	v_down = roof - wp.y;
}

void fragment() {
	vec4 t = texture(facades, vec3(UV, float(v_layer)));
	float wall = clamp(1.0 - abs(t.a - 0.75) * 4.0, 0.0, 1.0);       // paintable stucco
	float glass = clamp((0.75 - t.a) * 4.0, 0.0, 1.0);               // window glass
	vec3 col = mix(t.rgb, t.rgb * v_paint, wall) * COLOR.rgb;
	// clean weathering: a darker band along the ground, a parapet line under the roof
	if (v_up < 0.55) col *= 0.8;
	else if (v_up < 0.65) col *= 0.9;
	if (v_down < 0.35) col *= 0.86 - v_weather * 0.02;
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = spec;
	// a different set of lit windows per building at night
	if (night > 0.001 && glass > 0.01) {
		ivec2 w = ivec2(floor(UV * 3.0));
		uint k = hsh(v_seed + uint(w.x) * 7919u + uint(w.y) * 104729u);
		float r = float(k % 1000u) / 1000.0;
		if (r < 0.42) {
			vec3 lit = vec3(1.0, 0.8, 0.5);
			if (r < 0.06) lit = vec3(0.55, 0.75, 1.0);
			else if (r < 0.1) lit = vec3(1.0, 0.62, 0.5);
			EMISSION = lit * glass * night * 0.95;
		}
	}
}
"""
