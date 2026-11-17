# A tiny flat-shaded mesh builder for things made in code (8.3: the airfield, Tower Bridge's gatehouses).
# Everything added through one Material ends up in ONE surface, so a whole set piece is a handful of draw calls.
# Colours are vertex colours (the materials use vertex_color_use_as_albedo, like the city's own after Tint).
# solid = true also records a collision shape; commit() makes the MeshInstance3D + one StaticBody3D.
class_name LowPoly
extends RefCounted

var _tools := {}                 # Material -> SurfaceTool
var _shapes: Array = []          # [Shape3D, Transform3D]

func _st(m: Material) -> SurfaceTool:
	if not _tools.has(m):
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); _tools[m] = st
	return _tools[m]

# one triangle facing n (the winding is fixed here, so callers never think about it)
func tri(m: Material, a: Vector3, b: Vector3, c: Vector3, n: Vector3, col: Color, ua := Vector2.ZERO, ub := Vector2.ZERO, uc := Vector2.ZERO) -> void:
	var st := _st(m)
	if (b - a).cross(c - a).dot(n) > 0.0:
		var t := b; b = c; c = t
		var tu := ub; ub = uc; uc = tu
	st.set_normal(n); st.set_color(col); st.set_uv(ua); st.add_vertex(a)
	st.set_normal(n); st.set_color(col); st.set_uv(ub); st.add_vertex(b)
	st.set_normal(n); st.set_color(col); st.set_uv(uc); st.add_vertex(c)

# a, b = the bottom edge, c, d = the top edge (a-b-c-d goes round the face); uv covers it left-to-right, top-down
func quad(m: Material, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color, uv := Rect2(0, 0, 1, 1)) -> void:
	var u0 := uv.position.x; var u1 := uv.end.x; var v0 := uv.position.y; var v1 := uv.end.y
	tri(m, a, b, c, n, col, Vector2(u0, v1), Vector2(u1, v1), Vector2(u1, v0))
	tri(m, a, c, d, n, col, Vector2(u0, v1), Vector2(u1, v0), Vector2(u0, v0))

const _FACES := [[Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)], [Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)],
	[Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)], [Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)],
	[Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)], [Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)]]
const NO_BOTTOM := 32
const NO_TOP := 16
const SIDES_ONLY := 48

# a box: centre c, size s, turned by yaw. tile > 0 = the texture repeats every 1/tile metres (else once per face).
# skip = bit mask of faces left out (+x 1, -x 2, +z 4, -z 8, top 16, bottom 32)
func box(m: Material, c: Vector3, s: Vector3, col: Color, yaw := 0.0, solid := false, tile := 0.0, skip := NO_BOTTOM) -> void:
	var bs := Basis(Vector3.UP, yaw); var h := s * .5
	for i in 6:
		if skip & (1 << i): continue
		var n: Vector3 = _FACES[i][0]; var u: Vector3 = _FACES[i][1]; var v: Vector3 = _FACES[i][2]
		var hn := absf(n.dot(h)); var hu := absf(u.dot(h)); var hv := absf(v.dot(h))
		var o := c + bs * (n * hn); var uu := bs * (u * hu); var vv := bs * (v * hv)
		var uv := Rect2(0, 0, 1, 1) if tile <= 0.0 else Rect2(0, 0, hu * 2.0 * tile, hv * 2.0 * tile)
		quad(m, o - uu - vv, o + uu - vv, o + uu + vv, o - uu + vv, bs * n, col, uv)
	if solid: shape_box(c, s, yaw)

func shape_box(c: Vector3, s: Vector3, yaw := 0.0) -> void:
	var b := BoxShape3D.new(); b.size = s
	_shapes.append([b, Transform3D(Basis(Vector3.UP, yaw), c)])

# an upright n-sided post / drum / cone: base centre c, radius r0 at the bottom and r1 at the top, height h
func cyl(m: Material, c: Vector3, r0: float, r1: float, h: float, sides: int, col: Color, solid := false, cap := true, col_top := Color(-1, 0, 0)) -> void:
	var ct := col if col_top.r < 0.0 else col_top
	for i in sides:
		var a0 := TAU * i / sides; var a1 := TAU * (i + 1) / sides
		var d0 := Vector3(cos(a0), 0, sin(a0)); var d1 := Vector3(cos(a1), 0, sin(a1))
		var n := (d0 + d1).normalized()
		if absf(r0 - r1) > .001: n = (n + Vector3.UP * ((r0 - r1) / h)).normalized()
		var k := .86 + .14 * absf(n.x)                       # a little baked shading, so a drum reads as round in flat light
		var cc := Color(col.r * k, col.g * k, col.b * k, col.a)
		if r1 > .001: quad(m, c + d0 * r0, c + d1 * r0, c + d1 * r1 + Vector3.UP * h, c + d0 * r1 + Vector3.UP * h, n, cc)
		else: tri(m, c + d0 * r0, c + d1 * r0, c + Vector3.UP * h, n, cc)
		if cap and r1 > .001: tri(m, c + Vector3.UP * h, c + d0 * r1 + Vector3.UP * h, c + d1 * r1 + Vector3.UP * h, Vector3.UP, ct)
	if solid:
		var s := CylinderShape3D.new(); s.radius = maxf(r0, r1); s.height = h
		_shapes.append([s, Transform3D(Basis(), c + Vector3.UP * h * .5)])

# a convex outline (2D points in the plane o + u*x + v*y) pushed `depth` along w: both ends + the sides.
# skip_edges = indices of outline edges (i -> i+1) that get no side face (they touch a neighbour)
func prism(m: Material, pts: PackedVector2Array, o: Vector3, u: Vector3, v: Vector3, w: Vector3, depth: float, col: Color, solid := false, skip_edges: Array = [], ends := true) -> void:
	var p0: Array = []; var p1: Array = []
	var mid := Vector2.ZERO
	for p in pts:
		mid += p / pts.size()
		p0.append(o + u * p.x + v * p.y); p1.append(o + u * p.x + v * p.y + w * depth)
	if ends:
		for i in range(1, pts.size() - 1):
			tri(m, p0[0], p0[i], p0[i + 1], -w, col)
			tri(m, p1[0], p1[i], p1[i + 1], w, col)
	for i in pts.size():
		if i in skip_edges: continue
		var j := (i + 1) % pts.size()
		var e := pts[j] - pts[i]
		var n2 := Vector2(e.y, -e.x).normalized()
		if n2.dot((pts[i] + pts[j]) * .5 - mid) < 0.0: n2 = -n2
		quad(m, p0[i], p0[j], p1[j], p1[i], (u * n2.x + v * n2.y).normalized(), col)
	if solid:
		var s := ConvexPolygonShape3D.new(); var all := PackedVector3Array()
		for q in p0: all.append(q)
		for q in p1: all.append(q)
		s.points = all
		_shapes.append([s, Transform3D()])

# a straight bar from a to b with a tu x tv cross-section (any direction: poles, struts, a raised boom)
func beam(m: Material, a: Vector3, b: Vector3, tu: float, tv: float, col: Color, solid := false) -> void:
	var w := (b - a).normalized()
	var ref := Vector3.UP if absf(w.y) < .95 else Vector3.RIGHT
	var u := w.cross(ref).normalized(); var v := u.cross(w).normalized()
	prism(m, PackedVector2Array([Vector2(-tu, -tv) * .5, Vector2(tu, -tv) * .5, Vector2(tu, tv) * .5, Vector2(-tu, tv) * .5]), a, u, v, w, a.distance_to(b), col, solid)

# a flat mark on the ground (paint, a slab): centre c (its y = the height), size sx by sz, turned by yaw
func decal(m: Material, c: Vector3, sx: float, sz: float, col: Color, yaw := 0.0, tile := 0.0) -> void:
	var bs := Basis(Vector3.UP, yaw)
	var ux := bs * Vector3(sx * .5, 0, 0); var uz := bs * Vector3(0, 0, sz * .5)
	var uv := Rect2(0, 0, 1, 1) if tile <= 0.0 else Rect2(0, 0, sx * tile, sz * tile)
	quad(m, c - ux + uz, c + ux + uz, c + ux - uz, c - ux - uz, Vector3.UP, col, uv)

func is_empty() -> bool: return _tools.is_empty()

func commit(parent: Node, nm: String) -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	for m in _tools:
		(_tools[m] as SurfaceTool).commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, m)
	var mi := MeshInstance3D.new(); mi.name = nm; mi.mesh = mesh
	parent.add_child(mi)
	if not _shapes.is_empty():
		var body := StaticBody3D.new(); body.name = nm + "Solid"
		for s in _shapes:
			var cs := CollisionShape3D.new(); cs.shape = s[0]; cs.transform = s[1]; body.add_child(cs)
		parent.add_child(body)
	_tools.clear(); _shapes.clear()
	return mi

# ---------------------------------------------------------------- materials + tiny pixel textures
static func flat_mat(unlit := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.roughness = 1.0
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	if unlit: m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

# rows = strings of the same length, one character a pixel; pal = {character: Color}
static func pixel_tex(rows: Array, pal: Dictionary) -> ImageTexture:
	var img := Image.create(str(rows[0]).length(), rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		var r := str(rows[y])
		for x in r.length(): img.set_pixel(x, y, pal.get(r[x], Color(0, 0, 0, 0)))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func tex_mat(t: Texture2D, alpha := false, two_sided := false) -> StandardMaterial3D:
	var m := flat_mat(); m.albedo_texture = t
	if alpha: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if two_sided: m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m
