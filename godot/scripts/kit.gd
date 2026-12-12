# Kit (8.3, part of the CITY KIT, see godot/CITY_KIT.md): building PS1 props cheaply.
# Everything is static: Kit.mesher(), Kit.tile(...), Kit.model_mesh(...). Four pieces:
#
#   ONE atlas      a 256 x 256 pixel sheet every code-built prop shares, drawn in code. Kit.tile(name, w, h, painter)
#                  adds a tile (w / h = pixels, multiples of 8), Kit.tile_png(name, path) blits a small PNG from
#                  res://assets/props/tiles/, Kit.tile_color(col) a flat 8 x 8 one. Tiles are found by NAME, so every
#                  builder adds its own without touching anyone else's. Painters: Kit.p_* (clean flat pixels).
#   materials      Kit.mat("solid" | "cut" | "night" | "glow"): the atlas x vertex colour, nearest pixels with mipmaps,
#                  per-vertex light (as the code-built monsters). cut = see-through pixels dropped, both sides;
#                  night = solid by day, glows by night (Bus "night"); glow = always unlit.
#   meshes         var m := Kit.mesher(); m.box(...); m.cyl(...); m.quad(...); m.board(...); m.decal(...); m.prism(...)
#                  -> m.commit() = ONE ArrayMesh (one surface per layer used). A skin is a tile name, a Color (flat),
#                  or [tile, Color] (a tinted tile).
#   text           Kit.text_image / text_tex / text_mat / sign(text, ...) : real letters (İ Ş Ğ Ü Ö Ç too), crisp
#                  pixels, cached per string. Kit.text_tile(text) puts a short word INTO the atlas instead.
#   pack models    Kit.model("kenney_car/cone") = a fresh PS1-treated instance of res://assets/props/kenney_car/cone.glb;
#                  Kit.model_mesh(name, {h = 0.7}) = the whole model merged into ONE mesh (for a MultiMesh), standing
#                  on y = 0, centred, scaled to a height.
#
# Statics that hold resources are dropped in Kit.drop() (main._drop_statics calls it).
class_name Kit
extends RefCounted

const ATLAS := 512                    # pixels, square (8.3: 512, eight builders' tiles + shop / graffiti words)
const CELL := 8                       # tiles are allocated on an 8 px grid
const PROPS_DIR := "res://assets/props/"

static var _img: Image                # the atlas being painted (no mipmaps)
static var _tex: ImageTexture
static var _dirty := false
static var _tiles := {}               # name -> Rect2i (pixels)
static var _used := PackedByteArray()
static var _mats := {}
static var _texts := {}               # key -> ImageTexture
static var _text_mats := {}
static var _scenes := {}              # model name -> PackedScene (PS1-treated)
static var _meshes := {}              # model name + opts -> ArrayMesh
static var night := false
const NIGHT_GLOW := 1.25

# ---------------------------------------------------------------- setup / teardown
# Props.setup calls this on every (re)load of the game scene: Bus subscriptions were just reset
static func setup() -> void:
	night = SkyCycle.me != null and SkyCycle.me.night
	Bus.on("night", func(d): _set_night(bool(d.get("on", false))))
	_set_night(night)

static func _set_night(on: bool) -> void:
	night = on
	var m = _mats.get("night")
	if m is StandardMaterial3D: (m as StandardMaterial3D).emission_energy_multiplier = NIGHT_GLOW if on else 0.0
	for k in _text_mats:
		var tm: StandardMaterial3D = _text_mats[k]
		if tm.has_meta("night"): tm.emission_energy_multiplier = NIGHT_GLOW if on else 0.0

# 8.12 SANAT: the neon signs wake up a little before night (SkyCycle at dusk). Only the glow, not Kit.night.
static func dusk_glow(k: float) -> void:
	if night: return
	var e := NIGHT_GLOW * clampf(k, 0.0, 1.0)
	var m = _mats.get("night")
	if m is StandardMaterial3D: (m as StandardMaterial3D).emission_energy_multiplier = e
	for t in _text_mats:
		var tm: StandardMaterial3D = _text_mats[t]
		if tm.has_meta("night"): tm.emission_energy_multiplier = e

static func drop() -> void:
	_img = null; _tex = null; _dirty = false; _tiles.clear(); _used = PackedByteArray()
	_mats.clear(); _texts.clear(); _text_mats.clear(); _scenes.clear(); _meshes.clear()

# ---------------------------------------------------------------- the atlas
static func _ensure() -> void:
	if _img != null: return
	_img = Image.create(ATLAS, ATLAS, false, Image.FORMAT_RGBA8)
	_used = PackedByteArray(); _used.resize((ATLAS / CELL) * (ATLAS / CELL))
	_tiles.clear()
	var boot := _img.duplicate() as Image; boot.generate_mipmaps()
	_tex = ImageTexture.create_from_image(boot)
	tile("white", 8, 8, func(i: Image): i.fill(Color.WHITE))

# the shared texture (flushes tiles painted since the last look)
static func atlas() -> ImageTexture:
	_ensure(); flush()
	return _tex

# push newly painted tiles to the GPU (Props does this once a frame; meshes built before stay valid: a tile never moves)
static func flush() -> void:
	if not _dirty or _img == null: return
	_dirty = false
	var up := _img.duplicate() as Image; up.generate_mipmaps()
	_tex.update(up)

static func has_tile(name: String) -> bool:
	_ensure()
	return _tiles.has(name)

# Add a tile drawn in code. w / h in pixels (rounded up to 8). painter.call(img) gets an empty see-through w x h image
# to fill. Asking for a name that exists just returns it, so a kind can call this every time it builds.
static func tile(name: String, w: int, h: int, painter: Callable) -> String:
	_ensure()
	if _tiles.has(name): return name
	var cw := int(ceil(w / float(CELL))); var ch := int(ceil(h / float(CELL)))
	var at := _alloc(cw, ch)
	if at.x < 0:
		push_warning("Kit: the atlas is full, tile '%s' (%dx%d) shows white" % [name, w, h])
		_tiles[name] = _tiles["white"]; return name
	var img := Image.create(cw * CELL, ch * CELL, false, Image.FORMAT_RGBA8)
	if painter.is_valid(): painter.call(img)
	_img.blit_rect(img, Rect2i(0, 0, cw * CELL, ch * CELL), at * CELL)
	_tiles[name] = Rect2i(at * CELL, Vector2i(cw * CELL, ch * CELL)); _dirty = true
	return name

# a small PNG as a tile: "res://assets/props/tiles/brick.png" or just "tiles/brick.png" (sizes round up to 8 px)
static func tile_png(name: String, path: String) -> String:
	_ensure()
	if _tiles.has(name): return name
	if not path.begins_with("res://"): path = PROPS_DIR + path
	var t = load(path) if ResourceLoader.exists(path) else null
	if not (t is Texture2D):
		push_warning("Kit: no tile picture " + path); _tiles[name] = _tiles["white"]; return name
	var src := (t as Texture2D).get_image()
	if src.is_compressed(): src.decompress()
	src.convert(Image.FORMAT_RGBA8)
	return tile(name, src.get_width(), src.get_height(), func(i: Image): i.blit_rect(src, Rect2i(Vector2i.ZERO, src.get_size()), Vector2i.ZERO))

# a flat 8 x 8 tile of one colour (the "night" layer glows with the TILE's colour, not the vertex colour)
static func tile_color(c: Color) -> String:
	var name := "#" + c.to_html()
	return tile(name, 8, 8, func(i: Image): i.fill(c))

# a short word painted into the atlas (shared material = free to draw). Long or many texts: use Kit.sign / text_mat.
static func text_tile(text: String, opts := {}) -> String:
	var name := "t:" + _text_key(text, opts)
	if has_tile(name): return name
	var src := text_image(text, opts)
	return tile(name, src.get_width(), src.get_height(), func(i: Image):
		i.fill(opts.get("bg", Color(0, 0, 0, 0)))
		i.blit_rect(src, Rect2i(Vector2i.ZERO, src.get_size()), (i.get_size() - src.get_size()) / 2))

static func _alloc(cw: int, ch: int) -> Vector2i:
	var n := ATLAS / CELL
	for y in range(0, n - ch + 1):
		for x in range(0, n - cw + 1):
			var ok := true
			for j in ch:
				for i in cw:
					if _used[(y + j) * n + x + i] != 0: ok = false; break
				if not ok: break
			if ok:
				for j in ch:
					for i in cw: _used[(y + j) * n + x + i] = 1
				return Vector2i(x, y)
	return Vector2i(-1, -1)

# a tile's place in the atlas as UVs, pulled in a little so the neighbours never bleed in
static func uv(name: String) -> Rect2:
	_ensure()
	var r: Rect2i = _tiles.get(name, _tiles["white"])
	if not _tiles.has(name): push_warning("Kit: no tile '%s' (add it with Kit.tile first)" % name)
	var inset := .35
	return Rect2((r.position.x + inset) / ATLAS, (r.position.y + inset) / ATLAS, (r.size.x - inset * 2) / ATLAS, (r.size.y - inset * 2) / ATLAS)

# how much of the atlas is taken (0..1): the dev print in Props shows it
static func atlas_used() -> float:
	_ensure()
	var c := 0
	for b in _used: c += b
	return c / float(_used.size())

# ---------------------------------------------------------------- painters (clean, flat pixels; x / y / w / h in pixels)
static func p_fill(img: Image, c: Color) -> void: img.fill(c)

static func p_rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	img.fill_rect(Rect2i(x, y, w, h).intersection(Rect2i(Vector2i.ZERO, img.get_size())), c)

# a 1 px (or t px) frame around the whole tile, or around a rect
static func p_frame(img: Image, c: Color, t := 1, r := Rect2i()) -> void:
	if r.size == Vector2i.ZERO: r = Rect2i(Vector2i.ZERO, img.get_size())
	p_rect(img, r.position.x, r.position.y, r.size.x, t, c); p_rect(img, r.position.x, r.end.y - t, r.size.x, t, c)
	p_rect(img, r.position.x, r.position.y, t, r.size.y, c); p_rect(img, r.end.x - t, r.position.y, t, r.size.y, c)

# stripes every `step` px, `t` px thick; across = horizontal lines
static func p_stripes(img: Image, c: Color, step: int, t := 1, across := true, off := 0) -> void:
	var n := img.get_height() if across else img.get_width()
	var i := off
	while i < n:
		if across: p_rect(img, 0, i, img.get_width(), t, c)
		else: p_rect(img, i, 0, t, img.get_height(), c)
		i += step

# diagonal warning stripes
static func p_hazard(img: Image, a: Color, b: Color, w := 4) -> void:
	for y in img.get_height():
		for x in img.get_width(): img.set_pixel(x, y, a if ((x + y) / w) % 2 == 0 else b)

# top-to-bottom bands from one colour to another (no dither, `steps` flat bands)
static func p_bands(img: Image, top: Color, bottom: Color, steps := 4) -> void:
	var h := img.get_height()
	for y in h:
		var k := floorf(y * steps / float(h)) / maxf(1.0, steps - 1.0)
		p_rect(img, 0, y, img.get_width(), 1, top.lerp(bottom, k))

# a few single pixels of another shade, always the same ones (seed). Keep n small: Kaan wants CLEAN textures.
static func p_speckle(img: Image, c: Color, n: int, seed := 1) -> void:
	var r := RandomNumberGenerator.new(); r.seed = seed
	for _i in n: img.set_pixel(r.randi_range(0, img.get_width() - 1), r.randi_range(0, img.get_height() - 1), c)

static func p_circle(img: Image, cx: float, cy: float, rad: float, c: Color) -> void:
	for y in img.get_height():
		for x in img.get_width():
			if Vector2(x + .5 - cx, y + .5 - cy).length() <= rad: img.set_pixel(x, y, c)

static func p_ring(img: Image, cx: float, cy: float, rad: float, t: float, c: Color) -> void:
	for y in img.get_height():
		for x in img.get_width():
			var d := Vector2(x + .5 - cx, y + .5 - cy).length()
			if d <= rad and d > rad - t: img.set_pixel(x, y, c)

# bricks / tiles: `bw` x `bh` px each, mortar lines in `line`, every other row shifted
static func p_bricks(img: Image, base: Color, line: Color, bw := 8, bh := 4) -> void:
	img.fill(base)
	for y in img.get_height():
		var row := y / bh
		for x in img.get_width():
			if y % bh == bh - 1 or (x + (bw / 2 if row % 2 == 1 else 0)) % bw == bw - 1: img.set_pixel(x, y, line)

# letters painted straight into a tile (x, y = top-left)
static func p_text(img: Image, x: int, y: int, text: String, c: Color, px := 8) -> void:
	var src := text_image(text, {"px": px, "fg": c, "pad": 0})
	for j in src.get_height():
		for i in src.get_width():
			var q := src.get_pixel(i, j)
			if q.a > .5 and x + i >= 0 and y + j >= 0 and x + i < img.get_width() and y + j < img.get_height(): img.set_pixel(x + i, y + j, q)

# ---------------------------------------------------------------- materials
static func mat(layer := "solid") -> StandardMaterial3D:
	if _mats.has(layer): return _mats[layer]
	var m := StandardMaterial3D.new()
	m.albedo_texture = atlas(); m.vertex_color_use_as_albedo = true
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.roughness = 1.0; m.metallic_specular = 0.0
	match layer:
		"cut":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.alpha_scissor_threshold = .5
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"night":
			m.emission_enabled = true; m.emission = Color.WHITE; m.emission_texture = _tex
			m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			m.emission_energy_multiplier = NIGHT_GLOW if night else 0.0
		"glow":
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.resource_name = "kit_" + layer
	_mats[layer] = m
	return m

# ---------------------------------------------------------------- text
static func _text_key(text: String, o: Dictionary) -> String:
	return "%s|%d|%s|%s|%d|%s" % [text, int(o.get("px", 12)), (o.get("fg", Color.WHITE) as Color).to_html(), (o.get("bg", Color(0, 0, 0, 0)) as Color).to_html(), int(o.get("pad", 2)), str(o.get("bold", ""))]

# Text as pixels. opts: px (letter size, default 12; under 10 Turkish dots and tails get lost), fg, bg (default
# see-through), pad (px around), bold (one pixel fatter; default on from 20 px up), font (a Font; default the game's
# own). No smoothing: every pixel is on or off, so it stays crisp at 1/3 res.
static func text_image(text: String, opts := {}) -> Image:
	var px := int(opts.get("px", 12)); var pad := int(opts.get("pad", 2))
	var fg: Color = opts.get("fg", Color.WHITE); var bg: Color = opts.get("bg", Color(0, 0, 0, 0))
	var font: Font = opts.get("font", ThemeDB.fallback_font)
	var ts := TextServerManager.get_primary_interface()
	var sh := ts.create_shaped_text()
	ts.shaped_text_add_string(sh, text, font.get_rids(), px)
	ts.shaped_text_shape(sh)
	var size := ts.shaped_text_get_size(sh); var asc := ts.shaped_text_get_ascent(sh)
	var bold := 1 if opts.get("bold", px >= 20) else 0          # smearing small letters glues the dots of Ö Ü İ together
	var w := maxi(1, int(ceil(size.x)) + pad * 2 + bold); var h := maxi(1, int(ceil(size.y)) + pad * 2)
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8); img.fill(bg)
	var pen := float(pad)
	for g in ts.shaped_text_get_glyphs(sh):
		var frid: RID = g["font_rid"]; var idx: int = g["index"]
		if frid.is_valid() and idx != 0:
			var fsz := Vector2i(int(g["font_size"]), 0)
			var ti := ts.font_get_glyph_texture_idx(frid, fsz, idx)
			if ti >= 0:
				var gimg := ts.font_get_texture_image(frid, fsz, ti)
				var r := ts.font_get_glyph_uv_rect(frid, fsz, idx); var off := ts.font_get_glyph_offset(frid, fsz, idx)
				if gimg != null and r.size.x > 0:
					var ox := int(roundf(pen + off.x + (g["offset"] as Vector2).x)); var oy := int(roundf(pad + asc + off.y + (g["offset"] as Vector2).y))
					for j in int(r.size.y):
						for i in int(r.size.x):
							var q := gimg.get_pixel(int(r.position.x) + i, int(r.position.y) + j)
							if q.a < .42: continue
							for b in bold + 1:
								var x := ox + i + b; var y := oy + j
								if x >= 0 and y >= 0 and x < w and y < h: img.set_pixel(x, y, fg)
		pen += float(g["advance"])
	ts.free_rid(sh)
	return img

static func text_tex(text: String, opts := {}) -> ImageTexture:
	var k := _text_key(text, opts)
	if _texts.has(k): return _texts[k]
	var img := text_image(text, opts); img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	_texts[k] = t
	return t

# a material showing that text (one per string: every different string is one more draw call, so reuse strings).
# opts as text_image, plus glow (always lit) or night (lit after dark, e.g. a shop sign)
static func text_mat(text: String, opts := {}) -> StandardMaterial3D:
	var k := _text_key(text, opts) + ("|g" if opts.get("glow", false) else "") + ("|n" if opts.get("night", false) else "")
	if _text_mats.has(k): return _text_mats[k]
	var m := StandardMaterial3D.new()
	m.albedo_texture = text_tex(text, opts); m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if opts.get("glow", false) else BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.roughness = 1.0; m.metallic_specular = 0.0
	if (opts.get("bg", Color(0, 0, 0, 0)) as Color).a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.alpha_scissor_threshold = .5
	if opts.get("night", false):
		m.emission_enabled = true; m.emission_texture = m.albedo_texture; m.emission = Color.WHITE
		m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		m.emission_energy_multiplier = NIGHT_GLOW if night else 0.0; m.set_meta("night", true)
	_text_mats[k] = m
	return m

# A sign board as ONE mesh, standing on y = 0 at the origin, facing +z: a `w` m wide plate (height follows the
# text's shape unless h is given) with the text on its front. opts as text_mat, plus plate (Color, default the bg or
# dark grey), y (the plate's bottom edge, default 0), thick (default .06), back (text on the back too, default false).
static func sign(text: String, w := 1.2, h := 0.0, opts := {}) -> ArrayMesh:
	var o := opts.duplicate()
	if not o.has("bg"): o["bg"] = o.get("plate", Color(.12, .13, .16))
	var tex := text_tex(text, o)
	if h <= 0.0: h = w * tex.get_height() / float(tex.get_width())
	var y0 := float(o.get("y", 0.0)); var th := float(o.get("thick", .06))
	var m := mesher()
	m.box(Vector3(0, y0 + h * .5, 0), Vector3(w, h, th), o.get("plate", o["bg"]))
	var mesh := m.commit()
	var faces := [1.0, -1.0] if o.get("back", false) else [1.0]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in faces:
		var z: float = s * (th * .5 + .004)
		var p := [Vector3(-w * .5 * s, y0, z), Vector3(w * .5 * s, y0, z), Vector3(w * .5 * s, y0 + h, z), Vector3(-w * .5 * s, y0 + h, z)]
		var uvs := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		for i in [0, 2, 1, 0, 3, 2]:
			st.set_normal(Vector3(0, 0, s)); st.set_uv(uvs[i]); st.set_color(Color.WHITE); st.add_vertex(p[i])
	st.commit(mesh)
	mesh.surface_set_material(mesh.get_surface_count() - 1, text_mat(text, o))
	return mesh

# ---------------------------------------------------------------- pack models
# The PS1 treatment for anything loaded from a file: nearest pixels with mipmaps, per-vertex light, no shine,
# vertex colours on (the same things Tint.apply does for the 7.2 exports, plus the matte look of the code props).
static func ps1(n: Node) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		var mesh := (n as MeshInstance3D).mesh
		for i in mesh.get_surface_count():
			var m = mesh.surface_get_material(i)
			if m is BaseMaterial3D: _ps1_mat(m)
	for c in n.get_children(): ps1(c)

static func _ps1_mat(m: BaseMaterial3D) -> void:
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.vertex_color_use_as_albedo = true
	if m.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED: m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.roughness = 1.0; m.metallic = 0.0; m.metallic_specular = 0.0

static func _scene(name: String) -> PackedScene:
	if _scenes.has(name): return _scenes[name]
	var ps: PackedScene = null
	for ext in ["", ".glb", ".fbx", ".gltf", ".tscn"]:
		var p: String = PROPS_DIR + name + str(ext)
		if ext == "" and name.get_extension() == "": continue
		if ResourceLoader.exists(p): ps = load(p) as PackedScene; break
	if ps == null: push_warning("Kit: no model '%s' under %s (copy it there first, see CITY_KIT.md)" % [name, PROPS_DIR])
	else:
		var probe := ps.instantiate(); ps1(probe); probe.free()       # the materials are shared sub-resources: treat them once
	_scenes[name] = ps
	return ps

# a fresh instance of a pack model, PS1-treated (name = its path under res://assets/props/ without the extension).
# For one-off or animated things; anything placed many times wants model_mesh + Props instead.
static func model(name: String) -> Node3D:
	var ps := _scene(name)
	return ps.instantiate() as Node3D if ps else Node3D.new()

# The whole model merged into ONE ArrayMesh (one surface per material), ready for a MultiMesh. opts:
#   h = make it this many metres tall | size = make its longest side this long | scale = plain factor (default 1)
#   yaw = turn it (radians) so its front looks down +z; ground (default true) = lowest point on y 0;
#   center (default true) = centred on x / z.   Cached per name + opts.
static func model_mesh(name: String, opts := {}) -> ArrayMesh:
	var key := name + str(opts)
	if _meshes.has(key): return _meshes[key]
	var mesh := ArrayMesh.new()
	var ps := _scene(name)
	if ps == null: _meshes[key] = mesh; return mesh
	var root := ps.instantiate() as Node3D
	var parts := []                      # [Mesh, surface, Transform3D, Material]
	var box := AABB(); var first := true
	for mi in _mesh_nodes(root):
		var x := _to_root(mi, root)
		for s in (mi.mesh as Mesh).get_surface_count():
			if mi.mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES: continue
			var mat_ = mi.get_surface_override_material(s)
			if mat_ == null: mat_ = mi.mesh.surface_get_material(s)
			parts.append([mi.mesh, s, x, mat_])
		var bb: AABB = x * mi.mesh.get_aabb()
		box = bb if first else box.merge(bb); first = false
	root.free()
	if parts.is_empty(): _meshes[key] = mesh; return mesh
	var k := float(opts.get("scale", 1.0))
	if opts.has("h") and box.size.y > 0.0: k = float(opts["h"]) / box.size.y
	elif opts.has("size"): k = float(opts["size"]) / maxf(maxf(box.size.x, box.size.y), maxf(box.size.z, .0001))
	var c := box.get_center()
	var shift := Vector3(-c.x if opts.get("center", true) else 0.0, -box.position.y if opts.get("ground", true) else 0.0, -c.z if opts.get("center", true) else 0.0)
	var fix := Transform3D(Basis(Vector3.UP, float(opts.get("yaw", 0.0))).scaled(Vector3(k, k, k)), Vector3.ZERO) * Transform3D(Basis(), shift)
	var by_mat := {}                     # Material -> SurfaceTool
	var order := []
	for p in parts:
		if not by_mat.has(p[3]):
			var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); by_mat[p[3]] = st; order.append(p[3])
		(by_mat[p[3]] as SurfaceTool).append_from(p[0], p[1], fix * (p[2] as Transform3D))
	for m in order:
		(by_mat[m] as SurfaceTool).commit(mesh)
		if m is BaseMaterial3D: _ps1_mat(m)
		mesh.surface_set_material(mesh.get_surface_count() - 1, m)
	_meshes[key] = mesh
	return mesh

# Several meshes (or [Mesh, Transform3D] pairs) as ONE ArrayMesh: surfaces that share a material become one surface.
# For gluing a Kit.sign or a pack model onto code-built pieces, so the prop is still one mesh in its MultiMesh.
static func merge(pieces: Array) -> ArrayMesh:
	var by_mat := {}; var order := []
	for p in pieces:
		var mesh: Mesh = p[0] if p is Array else p
		var x: Transform3D = p[1] if p is Array and p.size() > 1 else Transform3D()
		if mesh == null: continue
		for s in mesh.get_surface_count():
			if mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES: continue
			var m = mesh.surface_get_material(s)
			if not by_mat.has(m):
				var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); by_mat[m] = st; order.append(m)
			(by_mat[m] as SurfaceTool).append_from(mesh, s, x)
	var out := ArrayMesh.new()
	for m in order:
		(by_mat[m] as SurfaceTool).commit(out)
		out.surface_set_material(out.get_surface_count() - 1, m)
	return out

static func _mesh_nodes(n: Node, out: Array = []) -> Array:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh and (n as MeshInstance3D).visible: out.append(n)
	for ch in n.get_children(): _mesh_nodes(ch, out)
	return out

static func _to_root(n: Node3D, root: Node3D) -> Transform3D:
	var x := Transform3D(); var cur: Node = n
	while cur != null and cur != root:
		if cur is Node3D: x = (cur as Node3D).transform * x
		cur = cur.get_parent()
	return (root.transform * x) if cur == root else x

# ---------------------------------------------------------------- the mesh builder
static func mesher() -> Mesher: return Mesher.new()

# Collects boxes, cylinders, quads... and commits them as ONE ArrayMesh. Everything is in metres, y up, +z = the
# prop's front. `skin` = "tile name" | Color | ["tile name", Color].
#   m.layer = "solid" (default) | "cut" | "night" | "glow"   pieces added after go to that layer's surface
#   m.xf = Transform3D     pieces added after are moved by it (m.move(pos, yaw) sets it; m.reset())
#   m.shade = false        switch off the baked face shading (top bright, sides darker) for flat things
class Mesher:
	var layer := "solid"
	var xf := Transform3D()
	var shade := true
	var _l := {}

	func move(pos: Vector3, yaw := 0.0, scale := 1.0) -> Mesher:
		xf = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(scale, scale, scale)), pos); return self

	func reset() -> Mesher:
		xf = Transform3D(); layer = "solid"; return self

	func _buf() -> Array:
		if not _l.has(layer): _l[layer] = [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedColorArray(), PackedInt32Array()]
		return _l[layer]

	func _skin(skin) -> Array:
		if skin is String: return [Kit.uv(skin), Color.WHITE]
		if skin is Color: return [Kit.uv("white"), skin]
		if skin is Array and skin.size() >= 2: return [Kit.uv(str(skin[0])), skin[1] as Color]
		return [Kit.uv("white"), Color.WHITE]

	func _lit(n: Vector3) -> float:
		if not shade: return 1.0
		return clampf(.8 + .2 * n.y + .07 * (absf(n.z) - absf(n.x)), 0.0, 1.0)

	# One flat face. Corners counter-clockwise seen from its front: a bottom-left, b bottom-right, c top-right, d
	# top-left (the tile's bottom edge runs a -> b). uvr picks a part of the tile (0..1).
	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, skin, uvr := Rect2(0, 0, 1, 1)) -> Mesher:
		var B := _buf(); var s := _skin(skin); var r: Rect2 = s[0]
		a = xf * a; b = xf * b; c = xf * c; d = xf * d
		var n := (b - a).cross(d - a).normalized()
		if n == Vector3.ZERO: n = (c - b).cross(a - b).normalized()
		var col: Color = s[1] * Color(_lit(n), _lit(n), _lit(n), 1.0)
		var u0 := r.position.x + r.size.x * uvr.position.x; var u1 := r.position.x + r.size.x * uvr.end.x
		var v0 := r.position.y + r.size.y * uvr.position.y; var v1 := r.position.y + r.size.y * uvr.end.y
		var i0: int = (B[0] as PackedVector3Array).size()
		B[0].append_array(PackedVector3Array([a, b, c, d]))
		B[1].append_array(PackedVector3Array([n, n, n, n]))
		B[2].append_array(PackedVector2Array([Vector2(u0, v1), Vector2(u1, v1), Vector2(u1, v0), Vector2(u0, v0)]))
		B[3].append_array(PackedColorArray([col, col, col, col]))
		B[4].append_array(PackedInt32Array([i0, i0 + 2, i0 + 1, i0, i0 + 3, i0 + 2]))
		return self

	func tri(a: Vector3, b: Vector3, c: Vector3, skin) -> Mesher:
		var B := _buf(); var s := _skin(skin); var r: Rect2 = s[0]
		a = xf * a; b = xf * b; c = xf * c
		var n := (b - a).cross(c - a).normalized()
		var col: Color = s[1] * Color(_lit(n), _lit(n), _lit(n), 1.0)
		var i0: int = (B[0] as PackedVector3Array).size()
		B[0].append_array(PackedVector3Array([a, b, c])); B[1].append_array(PackedVector3Array([n, n, n]))
		B[2].append_array(PackedVector2Array([Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.end.y), Vector2(r.position.x + r.size.x * .5, r.position.y)]))
		B[3].append_array(PackedColorArray([col, col, col])); B[4].append_array(PackedInt32Array([i0, i0 + 2, i0 + 1]))
		return self

	# A box around `c`, `s` metres big. skin = one skin for all faces, or a Dictionary with any of: all, side, top,
	# bottom, front (+z), back (-z), left (-x), right (+x). A face whose skin is null is left out (e.g. bottom = null).
	func box(c: Vector3, s: Vector3, skin, bottom := false) -> Mesher:
		var h := s * .5
		var f := {"front": skin, "back": skin, "left": skin, "right": skin, "top": skin, "bottom": skin if bottom else null}
		if skin is Dictionary:
			var all = skin.get("all"); var side = skin.get("side", all)
			f = {"front": skin.get("front", side), "back": skin.get("back", side), "left": skin.get("left", side), "right": skin.get("right", side),
				"top": skin.get("top", all), "bottom": skin.get("bottom", all if bottom else null)}
		var x0 := c.x - h.x; var x1 := c.x + h.x; var y0 := c.y - h.y; var y1 := c.y + h.y; var z0 := c.z - h.z; var z1 := c.z + h.z
		if f["front"] != null: quad(Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1), f["front"])
		if f["back"] != null: quad(Vector3(x1, y0, z0), Vector3(x0, y0, z0), Vector3(x0, y1, z0), Vector3(x1, y1, z0), f["back"])
		if f["right"] != null: quad(Vector3(x1, y0, z1), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), f["right"])
		if f["left"] != null: quad(Vector3(x0, y0, z0), Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x0, y1, z0), f["left"])
		if f["top"] != null: quad(Vector3(x0, y1, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), Vector3(x0, y1, z0), f["top"])
		if f["bottom"] != null: quad(Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), f["bottom"])
		return self

	# An upright cylinder standing on `base`: radius r, height h, `sides` flat sides (PS1: 5 to 8). r_top < 0 = the
	# same radius; 0 = a cone. skin as box: one skin or {side, top, bottom}. The side tile wraps once around.
	func cyl(base: Vector3, r: float, h: float, sides := 6, skin = Color.WHITE, r_top := -1.0, bottom := false) -> Mesher:
		if r_top < 0.0: r_top = r
		var side = skin; var top = skin; var bot = skin if bottom else null
		if skin is Dictionary:
			side = skin.get("side", skin.get("all")); top = skin.get("top", skin.get("all")); bot = skin.get("bottom", skin.get("all") if bottom else null)
		var y1 := base.y + h
		for i in sides:
			var a0 := TAU * i / sides; var a1 := TAU * (i + 1) / sides
			var d0 := Vector3(sin(a0), 0, cos(a0)); var d1 := Vector3(sin(a1), 0, cos(a1))
			var uvr := Rect2(i / float(sides), 0, 1.0 / sides, 1)
			if side != null:
				if r_top > 0.0: quad(base + d0 * r, base + d1 * r, Vector3(base.x, y1, base.z) + d1 * r_top, Vector3(base.x, y1, base.z) + d0 * r_top, side, uvr)
				else: tri(base + d0 * r, base + d1 * r, Vector3(base.x, y1, base.z), side)
			if top != null and r_top > 0.0: tri(Vector3(base.x, y1, base.z) + d0 * r_top, Vector3(base.x, y1, base.z) + d1 * r_top, Vector3(base.x, y1, base.z), top)
			if bot != null: tri(base + d1 * r, base + d0 * r, base, bot)
		return self

	func cone(base: Vector3, r: float, h: float, sides := 6, skin = Color.WHITE) -> Mesher:
		return cyl(base, r, h, sides, skin, 0.0)

	# An upright flat board (a sign face, a poster, a fence panel) centred on `c`, w x h metres, facing +z
	# (turn it with m.move). two_sided draws the back too (mirrored).
	func board(c: Vector3, w: float, h: float, skin, two_sided := false) -> Mesher:
		var x0 := c.x - w * .5; var x1 := c.x + w * .5; var y0 := c.y - h * .5; var y1 := c.y + h * .5
		quad(Vector3(x0, y0, c.z), Vector3(x1, y0, c.z), Vector3(x1, y1, c.z), Vector3(x0, y1, c.z), skin)
		if two_sided: quad(Vector3(x1, y0, c.z), Vector3(x0, y0, c.z), Vector3(x0, y1, c.z), Vector3(x1, y1, c.z), skin)
		return self

	# A flat patch lying on the ground (a manhole, a stain, a road marking): w (x) by d (z) metres around `c`. Lift
	# c.y a few cm over the surface (Props.DECAL_Y) so it never flickers against the road.
	func decal(c: Vector3, w: float, d: float, skin) -> Mesher:
		var was := shade; shade = false
		quad(Vector3(c.x - w * .5, c.y, c.z + d * .5), Vector3(c.x + w * .5, c.y, c.z + d * .5), Vector3(c.x + w * .5, c.y, c.z - d * .5), Vector3(c.x - w * .5, c.y, c.z - d * .5), skin)
		shade = was
		return self

	# A simple extrusion: the outline `pts` (x, z; counter-clockwise seen from above) pulled up from y0 to y1, with a
	# flat top (convex outlines only). skin = one skin or {side, top}.
	func prism(pts: PackedVector2Array, y0: float, y1: float, skin, cap := true) -> Mesher:
		var side = skin; var top = skin
		if skin is Dictionary: side = skin.get("side", skin.get("all")); top = skin.get("top", skin.get("all"))
		var n := pts.size()
		var mid := Vector2.ZERO
		for p in pts: mid += p / float(n)
		for i in n:
			var p := pts[i]; var q := pts[(i + 1) % n]
			if side != null: quad(Vector3(q.x, y0, q.y), Vector3(p.x, y0, p.y), Vector3(p.x, y1, p.y), Vector3(q.x, y1, q.y), side)
			if cap and top != null: tri(Vector3(q.x, y1, q.y), Vector3(p.x, y1, p.y), Vector3(mid.x, y1, mid.y), top)
		return self

	# The same outline as a profile in x / y pulled along z (a kerb, a bench seat, an awning, a ramp): pts are
	# (x, y), counter-clockwise seen from the front (+z); z0..z1 is its length. Ends are capped (convex outlines).
	func extrude(pts: PackedVector2Array, z0: float, z1: float, skin, caps := true) -> Mesher:
		var n := pts.size()
		var mid := Vector2.ZERO
		for p in pts: mid += p / float(n)
		for i in n:
			var p := pts[i]; var q := pts[(i + 1) % n]
			quad(Vector3(p.x, p.y, z1), Vector3(p.x, p.y, z0), Vector3(q.x, q.y, z0), Vector3(q.x, q.y, z1), skin)
			if caps:
				tri(Vector3(p.x, p.y, z1), Vector3(q.x, q.y, z1), Vector3(mid.x, mid.y, z1), skin)
				tri(Vector3(q.x, q.y, z0), Vector3(p.x, p.y, z0), Vector3(mid.x, mid.y, z0), skin)
		return self

	# pour another mesher's pieces into this one (moved by this one's xf)
	func add(other: Mesher) -> Mesher:
		for k in other._l:
			var was := layer; layer = k
			var B := _buf(); var O: Array = other._l[k]
			var i0: int = (B[0] as PackedVector3Array).size()
			for v in (O[0] as PackedVector3Array): B[0].append(xf * v)
			for nn in (O[1] as PackedVector3Array): B[1].append((xf.basis * nn).normalized())
			B[2].append_array(O[2]); B[3].append_array(O[3])
			for ix in (O[4] as PackedInt32Array): B[4].append(ix + i0)
			layer = was
		return self

	func tris() -> int:
		var t := 0
		for k in _l: t += (_l[k][4] as PackedInt32Array).size() / 3
		return t

	# ONE ArrayMesh: a surface per layer used, each with the shared Kit material
	func commit() -> ArrayMesh:
		var mesh := ArrayMesh.new()
		for k in ["solid", "cut", "night", "glow"]:
			if not _l.has(k) or (_l[k][0] as PackedVector3Array).is_empty(): continue
			var arr := []; arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = _l[k][0]; arr[Mesh.ARRAY_NORMAL] = _l[k][1]; arr[Mesh.ARRAY_TEX_UV] = _l[k][2]
			arr[Mesh.ARRAY_COLOR] = _l[k][3]; arr[Mesh.ARRAY_INDEX] = _l[k][4]
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			mesh.surface_set_material(mesh.get_surface_count() - 1, Kit.mat(k))
		return mesh
