# 8.3 signs, road marks and traffic lights: the shared bits of scripts/kinds/30_signs_*.gd.
#   - the SIGN SHEET: one 512 px picture (text plates, sign faces, painted words, lenses) and ONE material, so every
#     sign of a cell costs one draw call. Kit's atlas is too small for street names; this keeps them off it.
#     The material and both pictures live in Kit._mats (cleared by Kit.drop(): no static Resource of our own).
#   - the TRAFFIC LIGHT CYCLE (every crossing of the 5 traffic streets, all in step): north-south green 13 s,
#     amber 3 s, all red 2 s, then the same east-west. Lenses light up by repainting their small tiles in the
#     emission picture (6 times a cycle), so the batched meshes never change. Walk lights: the first 10 s of green.
#   - gap_to_red(): how far one of 7.2's cars may still drive before a red stop line (world_life.gd).
class_name SignsKit
extends RefCounted

const SHEET := 512
const CYCLE := 36.0
const GREEN := 13.0
const AMBER := 3.0
const WALK := 10.0
const STOP_AT := 11.0                  # a car's centre stops this far before the middle of a crossing (the stop line is at 8.9)
const POLE_IN := 5.2                   # an approach's pole: this far right of the street's centre line ...
const POLE_BACK := 8.0                 # ... and this far back from the crossing (behind the zebra)
const LENS := {                        # tile -> [on colour, off colour]
	"r": [Color("ff4638"), Color("7a4646")], "y": [Color("ffc640"), Color("7a6a44")], "g": [Color("46ff8c"), Color("3d6a55")],
	"ps": [Color("ff4638"), Color("6a4a4a")], "pw": [Color("5cff9a"), Color("456a58")]}
const NIGHT_GLOW := 1.6

static var _rects := {}                # tile name -> Rect2i (pixels)
static var _pen := Vector3i(0, 0, 0)   # shelf packer: x, y, row height
static var _dirty := false
static var _shown := -1                # the lens state last painted (-1 = none)
static var _night := false

# ---------------------------------------------------------------- the sheet
static func _ok() -> bool: return Kit._mats.has("signs_mat")

static func _ensure() -> void:
	if _ok(): return
	_rects.clear(); _pen = Vector3i(0, 0, 0); _shown = -1; _dirty = true
	var img := Image.create(SHEET, SHEET, false, Image.FORMAT_RGBA8)
	var emit := Image.create(SHEET, SHEET, false, Image.FORMAT_RGBA8); emit.fill(Color.BLACK)
	var glow := Image.create(SHEET, SHEET, false, Image.FORMAT_RGBA8); glow.fill(Color.BLACK)
	var boot := img.duplicate() as Image; boot.generate_mipmaps()
	var tex := ImageTexture.create_from_image(boot)
	var etex := ImageTexture.create_from_image(emit)
	var m := StandardMaterial3D.new(); m.resource_name = "signs_sheet"
	m.albedo_texture = tex; m.vertex_color_use_as_albedo = true
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.roughness = 1.0; m.metallic_specular = 0.0
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.alpha_scissor_threshold = .5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.emission_enabled = true; m.emission = Color.WHITE; m.emission_texture = etex
	m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY; m.emission_energy_multiplier = 1.0
	Kit._mats["signs_mat"] = m; Kit._mats["signs_img"] = img; Kit._mats["signs_emit"] = emit
	Kit._mats["signs_glow"] = glow; Kit._mats["signs_tex"] = tex; Kit._mats["signs_etex"] = etex
	tile("white", 8, 8, func(i: Image): i.fill(Color.WHITE))

static func mat() -> StandardMaterial3D:
	_ensure(); return Kit._mats["signs_mat"]

# a tile painted by painter.call(img) (w x h px); glow: how much of it shines after dark (sign faces: they catch the
# headlights), 0 = none. Calling it again with the same name just returns the name.
static func tile(name: String, w: int, h: int, painter: Callable, glow := 0.0) -> String:
	_ensure()
	if _rects.has(name): return name
	var src := Image.create(w, h, false, Image.FORMAT_RGBA8); src.fill(Color(0, 0, 0, 0))
	painter.call(src)
	var pw := w + 4; var ph := h + 4                              # 2 px of the tile's own edge round it (mipmaps)
	if _pen.x + pw > SHEET: _pen = Vector3i(0, _pen.y + _pen.z, 0)
	if _pen.y + ph > SHEET:
		push_warning("SignsKit: the sign sheet is full (%s)" % name); return "white"
	var at := Vector2i(_pen.x + 2, _pen.y + 2)
	var img: Image = Kit._mats["signs_img"]
	img.blit_rect(src, Rect2i(0, 0, w, h), at)
	for k in [1, 2]:                                              # pad with the tile's own edge pixels
		img.blit_rect(src, Rect2i(0, 0, w, 1), at + Vector2i(0, -k)); img.blit_rect(src, Rect2i(0, h - 1, w, 1), at + Vector2i(0, h - 1 + k))
		img.blit_rect(src, Rect2i(0, 0, 1, h), at + Vector2i(-k, 0)); img.blit_rect(src, Rect2i(w - 1, 0, 1, h), at + Vector2i(w - 1 + k, 0))
	if glow > 0.0:
		var g := src.duplicate() as Image; g.adjust_bcs(glow, 1.0, 1.0)
		(Kit._mats["signs_glow"] as Image).blend_rect(g, Rect2i(0, 0, w, h), at)
	_rects[name] = Rect2i(at, Vector2i(w, h))
	_pen.x += pw; _pen.z = maxi(_pen.z, ph)
	_dirty = true
	return name

static func has_tile(name: String) -> bool: return _ok() and _rects.has(name)

static func uv(name: String) -> Rect2:
	_ensure()
	var r: Rect2i = _rects.get(name, _rects.get("white", Rect2i(0, 0, 1, 1)))
	return Rect2(Vector2(r.position) / SHEET, Vector2(r.size) / SHEET)

static func used() -> float: return float(_pen.y + _pen.z) / SHEET

# upload what was painted (the build functions call it once at their end; the light tick calls it too)
static func flush() -> void:
	if not _ok() or not _dirty: return
	_dirty = false
	var img := (Kit._mats["signs_img"] as Image).duplicate() as Image; img.generate_mipmaps()
	(Kit._mats["signs_tex"] as ImageTexture).update(img)
	_shown = -1                                                   # repaint the lenses over the new glow picture

# text helpers on a tile image
static var _tw := {}                   # text|px -> width (plain ints)
static func text_w(text: String, px := 12) -> int:
	var k := "%s|%d" % [text, px]
	if not _tw.has(k): _tw[k] = Kit.text_image(text, {"px": px, "pad": 0}).get_width()
	return _tw[k]

static func text_at(img: Image, text: String, cx: int, y: int, col: Color, px := 12) -> void:
	Kit.p_text(img, cx - text_w(text, px) / 2, y, text, col, px)

# a pixel arrow (pointing up, right, left or down) w x w px with its top-left at x, y
static func arrow(img: Image, x: int, y: int, w: int, dir: String, col: Color) -> void:
	var h := w / 2
	for j in w:
		for i in w:
			var u := i; var v := j                                # draw it pointing up in (u, v), then turn
			match dir:
				"right": u = w - 1 - j; v = i
				"left": u = j; v = i
				"down": u = i; v = w - 1 - j
			var head := v < h and absi(u - h) <= v
			var shaft := v >= h and absi(u - h) <= maxi(1, w / 6)
			if head or shaft: img.set_pixel(x + i, y + j, col)

# A Kit mesher whose skins come from the sign sheet, committed as ONE surface with the sheet material
class SMesher extends Kit.Mesher:
	func _skin(skin) -> Array:
		if skin is String: return [SignsKit.uv(skin), Color.WHITE]
		if skin is Color: return [SignsKit.uv("white"), skin]
		if skin is Array and skin.size() >= 2: return [SignsKit.uv(str(skin[0])), skin[1] as Color]
		return [SignsKit.uv("white"), Color.WHITE]

	func commit() -> ArrayMesh:
		var mesh := ArrayMesh.new()
		var B := [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedColorArray(), PackedInt32Array()]
		for k in _l:
			var O: Array = _l[k]; var i0: int = (B[0] as PackedVector3Array).size()
			B[0].append_array(O[0]); B[1].append_array(O[1]); B[2].append_array(O[2]); B[3].append_array(O[3])
			for ix in (O[4] as PackedInt32Array): B[4].append(ix + i0)
		if (B[0] as PackedVector3Array).is_empty(): return mesh
		var arr := []; arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = B[0]; arr[Mesh.ARRAY_NORMAL] = B[1]; arr[Mesh.ARRAY_TEX_UV] = B[2]
		arr[Mesh.ARRAY_COLOR] = B[3]; arr[Mesh.ARRAY_INDEX] = B[4]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mesh.surface_set_material(0, SignsKit.mat())
		return mesh

static func mesher() -> SMesher: return SMesher.new()

# ---------------------------------------------------------------- the street grid (right-hand traffic)
const TRAVEL := [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]    # N, E, S, W

static func right_of(t: Vector2) -> Vector2: return Vector2(-t.y, t.x)

# where the post for traffic travelling `t` into the crossing `c` stands (on the kerb to its right, before the crossing)
static func approach_pos(c: Vector2, t: Vector2, back := POLE_BACK) -> Vector2:
	return c + right_of(t) * (POLE_IN + Bulvar.wide(c, t)) - t * (back + Bulvar.back(c, t))      # 9.6: the mall is wider

static func is_lit(c: Vector2) -> bool:
	return CityMap.CAR_LINES.has(c.x) and CityMap.CAR_LINES.has(c.y)

# ---------------------------------------------------------------- the light cycle
static func t_now() -> float: return fmod(Time.get_ticks_msec() * .001, CYCLE)

# 0 red, 1 amber, 2 green for the north-south (ns) or east-west axis
static func state(ns: bool, t := -1.0) -> int:
	if t < 0.0: t = t_now()
	if not ns: t = fmod(t + CYCLE * .5, CYCLE)
	if t < GREEN: return 2
	if t < GREEN + AMBER: return 1
	return 0

# people may cross the street that runs along the other axis: walk while `ns` traffic has its first 10 s of green
static func walk(ns: bool, t := -1.0) -> bool:
	if t < 0.0: t = t_now()
	if not ns: t = fmod(t + CYCLE * .5, CYCLE)
	return t < WALK

# A car on the axis `ns` at `along` (its x or z) driving `dir` (+1 / -1): metres it may still go before the stop
# line of a crossing ahead that is not green (INF = drive on). Amber when it's too close to stop: drive on.
static func gap_to_red(ns: bool, along: float, dir: float, line := INF) -> float:
	if not _ok(): return INF                          # no lights in this game (props off)
	var s := state(ns)
	if s == 2: return INF
	var best := INF
	for c in CityMap.CAR_LINES:
		var g: float = (float(c) - dir * (STOP_AT + (Bulvar.back(Vector2(line, c), Vector2(0, dir)) if ns and line < INF else 0.0)) - along) * dir
		if g >= -.3 and g < best: best = g
	if best == INF or best > 45.0: return INF
	if s == 1 and best < 4.0: return INF
	return maxf(best, 0.0)

# lens tile names: "l_<n|e>_<r|y|g|ps|pw>"
static func lens(ns: bool, which: String) -> String:
	var name := "l_%s_%s" % ["n" if ns else "e", which]
	if has_tile(name): return name
	var cols: Array = LENS[which]
	if which.begins_with("p"):
		return tile(name, 12, 16, func(i: Image): _ped(i, which == "pw", cols[1]))
	return tile(name, 12, 12, func(i: Image):
		Kit.p_circle(i, 6, 6, 6.0, cols[1]); Kit.p_circle(i, 5, 5, 2.0, (cols[1] as Color).lightened(.25)))

# a standing (red) or walking (green) little man on a dark face
static func _ped(i: Image, walking: bool, col: Color) -> void:
	i.fill(Color("4a5060"))
	var stand := ["....##....", "....##....", "..######..", ".#.####.#.", ".#.####.#.", "...####...", "...#..#...", "...#..#...", "...#..#...", "..##..##.."]
	var walk_ := ["....##....", "....##....", "...####...", "..#.###.#.", ".#..###..#", "....###...", "...#..#...", "..#....#..", ".#......#.", "#.......##"]
	var art: Array = walk_ if walking else stand
	for j in art.size():
		for k in (art[j] as String).length():
			if (art[j] as String)[k] == "#": i.set_pixel(1 + k, 3 + j, col)

# called every .1 s by the signs_tick Timer (30_signs_lights.gd): paint the lit lenses when the state changes
static func tick() -> void:
	if not _ok(): return
	flush()
	var t := t_now()
	var key := state(true, t) * 16 + state(false, t) * 4 + (2 if walk(true, t) else 0) + (1 if walk(false, t) else 0)
	var night := Kit.night
	if key == _shown and night == _night: return
	_shown = key; _night = night
	var emit: Image = Kit._mats["signs_emit"]
	if night: emit.copy_from(Kit._mats["signs_glow"])
	else: emit.fill(Color.BLACK)
	for ns in [true, false]:
		var s := state(ns, t)
		_lens_on(emit, ns, "r", s == 0); _lens_on(emit, ns, "y", s == 1); _lens_on(emit, ns, "g", s == 2)
		_lens_on(emit, ns, "pw", walk(ns, t)); _lens_on(emit, ns, "ps", not walk(ns, t))
	(Kit._mats["signs_etex"] as ImageTexture).update(emit)
	(Kit._mats["signs_mat"] as StandardMaterial3D).emission_energy_multiplier = NIGHT_GLOW if night else 1.0

static func _lens_on(emit: Image, ns: bool, which: String, on: bool) -> void:
	var name := "l_%s_%s" % ["n" if ns else "e", which]
	if not on or not _rects.has(name): return
	var r: Rect2i = _rects[name]
	var col: Color = LENS[which][0]
	var img: Image = Kit._mats["signs_img"]
	for j in r.size.y:
		for i in r.size.x:
			var src := img.get_pixel(r.position.x + i, r.position.y + j)
			if src.a < .5: continue
			if which.begins_with("p"):                            # the figure only, not its dark face
				var off: Color = LENS[which][1]
				if absf(src.r - off.r) + absf(src.g - off.g) + absf(src.b - off.b) > .04: continue
			emit.set_pixel(r.position.x + i, r.position.y + j, col)
