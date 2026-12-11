# COAST (8.5, builder 55_): where the island meets the sea. See godot/CITY_KIT.md section 12.
# Kaan (8.5): "fix this edge of map blend with something" — the land stopped in a dead-straight line over flat water.
# Built ONCE when Props registers the kinds (a "Coast" node in the world, gone with the scene):
#   - the shore all the way round the island (x -520..130 / 152, z -424..332), in 120 m chunks:
#     wild coast = a sand / pebble band, a wavy beach slope into the water, a foam line + a far wave, boulders;
#     town coast (the north / south aprons, the suburbs' south side) = promenade paving, a concrete seawall with a
#     railing on top and tetrapods (the Antalya breakwater) piled in the water; the east beach = wet sand + foam.
#     The invisible walls are player.gd's (the city BOUNDS and the east sea's water check): they sit right on that
#     line, so she stops at the railing / the rocks instead of in the air.
#   - fishing boats and swim-zone buoys offshore (one mesh)
#   - mountains on the horizon (Beydağları west, the Taurus north, a low headland east, small islands south), a
#     ring inside the sky dome coloured from the sky's own horizon / fog colours every frame: day haze, dusk, night.
# Streamed kinds (cells), for the empty plains between the city and the sea:
#   coast_patch   dirt / dry grass / gravel patches + worn paths on the grass and the bare aprons (flat decals)
#   coast_scrub   maquis bushes (walk-through)
#   coast_tree    olive trees and stone pines (zeytin ağacı, çam ağacı), mostly near the coast (a thin trunk collider)
# Words she meets here (Sehir "meet"): dalga (the foam line), dalgakıran (the tetrapods), kaya, zeytin ağacı, çam ağacı.
extends RefCounted

const X0 := -520.0           # the island (player.gd BOUNDS "city" + CityMap.LAND_*)
const XE := 130.0            # the east sea's water plane starts here (main.water_rects)
const XS := 152.0            # ... but the suburbs' hill runs on to here
const ZS := 235.0            # the suburbs start (south of the south apron)
const Z0 := -424.0
const Z1 := 332.0
const RIVER := [-243.0, -185.0]            # the river mouth (+ banks) on the north / south coast: left alone
const STEP := 4.0
const CHUNK := 120.0
const DETAIL_FAR := 190.0                  # rocks, railings, tetrapods drawn this far

const SAND := Color("dccb9f"); const SAND_WET := Color("bba77e"); const PEBBLE := Color("c9c0ae")
const ROCK := Color("8e877b"); const ROCK2 := Color("a39b8c"); const ROCK_DARK := Color("6f6a61")
const FOAM := Color("eef5f2"); const FOAM2 := Color("a6dedb")
const PAVE := Color("d9d2c3"); const PAVE_EDGE := Color("b7b0a2"); const COPING := Color("e8e4da")
const WALL := Color("bdb6a8"); const WALL_WET := Color("7e8b85")
const RAIL := Color("f4f4ef"); const RAIL_TOP := Color("2e6db3"); const TETRA := Color("cdc8bc")

static func register() -> void:
	_tiles()
	if "--nocoast" in OS.get_cmdline_user_args(): return          # dev: the game without this builder (perf baseline)
	if Props.me and is_instance_valid(Props.me.world):
		var c := CoastNode.new(); c.name = "Coast"; Props.me.world.add_child(c); c.build()
	Props.register("coast_patch", {
		"build": _patch_meshes, "place": _patch_spots, "decal": true,
		"r": 1.5, "dist": 90.0, "density": [1.0, .8, .6],
		"regions": ["downtown", "hill", "westbank", "suburbs", "beach"]})
	Props.register("coast_scrub", {
		"build": _scrub_meshes, "place": _scrub_spots,
		"r": .6, "free_r": .45, "free_h": .8, "overlap": true, "dist": 90.0, "density": [1.0, .75, .5],
		"regions": ["downtown", "hill", "westbank", "suburbs", "beach"]})
	Props.register("coast_tree", {
		"build": _tree_meshes, "place": _tree_spots,
		"r": .9, "free_r": .5, "free_h": 2.5, "dist": 150.0, "density": [1.0, .8, .6],
		"regions": ["hill", "westbank", "suburbs"],
		"collider": {"cyl": Vector2(.28, 2.4)}})

# ================================================================ shared helpers
static func sea_y(x: float) -> float: return .05 if x > XE else -.55

# distance to the nearest coast (the island's outline)
static func coast_dist(p: Vector2) -> float:
	var e := XS if p.y > ZS else XE
	return minf(minf(p.x - X0, e - p.x), minf(p.y - Z0, Z1 - p.y))

# off the street grid: the plains round the city (the hills, the West Bank, the suburbs, the bare aprons)
static func _plain(p: Vector2) -> bool:
	return p.y < -200.0 or p.y > 160.0 or p.x < -190.0

static func _wig(t: float, s: float) -> float:
	return sin(t * .11 + s) * .5 + sin(t * .37 + s * 2.3) * .3 + sin(t * .83 + s * 4.1) * .2

static func _vary(c: Color, x: float, z: float, salt: String, k := .05) -> Color:
	var f := 1.0 + (CityMap.roll(x, z, salt) - .5) * 2.0 * k
	return Color(c.r * f, c.g * f, c.b * f, c.a)

# a quad whose face points along `want` (the order of the corners doesn't matter: it's flipped if needed)
static func _face(m: Kit.Mesher, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, want: Vector3) -> void:
	if (b - a).cross(d - a).dot(want) < 0.0: m.quad(b, a, d, c, col)
	else: m.quad(a, b, c, d, col)

static func _flat(m: Kit.Mesher, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	_face(m, a, b, c, d, col, Vector3.UP)

# a box from 8 explicit numbers: centre, size (axis-aligned)
static func _box(m: Kit.Mesher, c: Vector3, s: Vector3, col: Color) -> void:
	m.box(c, s, col)

# a tapered leg from `a` along `d` (len), 5 sides, capped at the tip
static func _leg(m: Kit.Mesher, a: Vector3, d: Vector3, r0: float, r1: float, ln: float, col: Color) -> void:
	var u := d.cross(Vector3.UP if absf(d.y) < .9 else Vector3.RIGHT).normalized(); var v := d.cross(u).normalized()
	var b := a + d * ln
	for k in 5:
		var a0 := TAU * k / 5.0; var a1 := TAU * (k + 1) / 5.0
		var o0 := u * cos(a0) + v * sin(a0); var o1 := u * cos(a1) + v * sin(a1)
		_face(m, a + o0 * r0, a + o1 * r0, b + o1 * r1, b + o0 * r1, col, (o0 + o1) * .5)
		_face(m, b + o0 * r1, b + o1 * r1, b, b, col, d)

# the tetrapod: four legs out of one centre (a tetrahedron's corners), turned by `bas`
static func _tetrapod(m: Kit.Mesher, c: Vector3, s: float, bas: Basis, col: Color) -> void:
	var dirs := [Vector3(0, 1, 0)]
	for k in 3:
		var a := TAU * k / 3.0
		dirs.append(Vector3(cos(a) * .9428, -.3333, sin(a) * .9428))
	for d in dirs: _leg(m, c, (bas * (d as Vector3)).normalized(), .3 * s, .17 * s, .95 * s, col)

static func _rock(m: Kit.Mesher, c: Vector3, r: float, yaw: float, col: Color) -> void:
	m.move(c, yaw, 1.0)
	m.cyl(Vector3.ZERO, r, r * .6, 6, col, r * .78)
	m.cyl(Vector3(.05 * r, r * .6, -.04 * r), r * .78, r * .3, 6, col.lightened(.06), r * .32)
	m.xf = Transform3D()

# ================================================================ the static coast (built once)
class CoastNode extends Node3D:
	var ring: MeshInstance3D
	var ring_mat: ShaderMaterial
	var aerial := false

	func build() -> void:
		CityMap.ensure()
		for a in OS.get_cmdline_user_args(): if a.begins_with("--aerial="): aerial = true
		var S = load("res://scripts/kinds/55_coast.gd")
		var edges := [   # a, b, the way out to sea
			[Vector2(S.X0, S.Z0), Vector2(S.XE, S.Z0), Vector2(0, -1)],
			[Vector2(S.XE, S.Z0), Vector2(S.XE, S.ZS), Vector2(1, 0)],
			[Vector2(S.XS, S.ZS), Vector2(S.XS, S.Z1), Vector2(1, 0)],
			[Vector2(S.XS, S.Z1), Vector2(S.X0, S.Z1), Vector2(0, 1)],
			[Vector2(S.X0, S.Z1), Vector2(S.X0, S.Z0), Vector2(-1, 0)]]
		var ei := 0
		for e in edges:
			var a: Vector2 = e[0]; var b: Vector2 = e[1]; var out: Vector2 = e[2]
			var L := a.distance_to(b); var dir := (b - a) / L
			var t := 0.0
			var base := Kit.mesher(); var nb := 0          # the ground / walls: one mesh per 2 chunks (fewer draw calls)
			while t < L - .01:
				var t1 := minf(t + float(S.CHUNK), L)
				var det := Kit.mesher()
				var s := t
				while s < t1 - .01:
					var s1 := minf(s + float(S.STEP), t1)
					S._segment(base, det, a + dir * s, a + dir * s1, out, s, s1, float(ei))
					s = s1
				_add(det.commit(), float(S.DETAIL_FAR))
				nb += 1
				if nb % 2 == 0: _add(base.commit(), 0.0); base = Kit.mesher()
				t = t1
			_add(base.commit(), 0.0)
			S._corner(det_corner(), a, out)
			ei += 1
		_add(_corners.commit(), float(S.DETAIL_FAR))
		_add(S._boats(), 0.0)

	var _corners := Kit.mesher()
	func det_corner() -> Kit.Mesher: return _corners

	func _add(mesh: ArrayMesh, far: float) -> void:
		if mesh == null or mesh.get_surface_count() == 0: return
		var mi := MeshInstance3D.new(); mi.mesh = mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if far > 0.0: mi.visibility_range_end = far; mi.visibility_range_end_margin = 10.0
		add_child(mi)

	# the ring sits round whichever camera is drawing (hers, a cutscene's, a dev shot's), sized like the sky dome
	func _process(_dt: float) -> void:
		if aerial: return
		var sky = SkyCycle.me
		if sky == null or not is_instance_valid(sky): return
		var cam := get_viewport().get_camera_3d()
		if cam == null: return
		if ring == null:
			ring_mat = ShaderMaterial.new(); ring_mat.shader = load("res://scripts/kinds/55_coast.gd")._ring_shader()
			ring_mat.render_priority = -99
			ring = MeshInstance3D.new(); ring.name = "Horizon"; ring.mesh = load("res://scripts/kinds/55_coast.gd")._ring_mesh()
			ring.material_override = ring_mat; ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ring.extra_cull_margin = 16384.0
			add_child(ring)
		var cp := cam.global_position
		ring.global_position = Vector3(cp.x, 0, cp.z)
		ring.scale = Vector3.ONE * maxf(.25, cam.far * .92 / 420.0)
		var dm = sky.get("_dome_mat")
		if dm is ShaderMaterial:
			ring_mat.set_shader_parameter("fogc", (dm as ShaderMaterial).get_shader_parameter("fogc"))
			ring_mat.set_shader_parameter("hor", (dm as ShaderMaterial).get_shader_parameter("hor"))

# one STEP of coast: p0 -> p1 on the land's edge, `out` = towards the sea
static func _segment(base: Kit.Mesher, det: Kit.Mesher, p0: Vector2, p1: Vector2, out: Vector2, s0: float, s1: float, seed_: float) -> void:
	var mid := (p0 + p1) * .5
	var ns := absf(out.y) > .5                        # the north / south coast
	if ns and mid.x > RIVER[0] and mid.x < RIVER[1]: return
	var o3 := Vector3(out.x, 0, out.y)
	var q := mid - out * 4.0
	var surf := CityMap.surface(q.x, q.y)
	var kind := "wild"
	if surf == CityMap.SAND: kind = "beach"
	elif surf in [CityMap.APRON, CityMap.ROAD, CityMap.SIDEWALK, CityMap.PLAZA]: kind = "town"
	elif CityMap.region_of(q.x, q.y) == "suburbs" and mid.x > -190.0: kind = "town"
	var sy := sea_y(mid.x + out.x * 2.0)
	var h0 := CityMap.terrain_y(p0.x - out.x * .3, p0.y - out.y * .3)
	var h1 := CityMap.terrain_y(p1.x - out.x * .3, p1.y - out.y * .3)
	var w0 := _wig(s0, seed_); var w1 := _wig(s1, seed_)
	var E0 := Vector3(p0.x, h0, p0.y); var E1 := Vector3(p1.x, h1, p1.y)
	var tone := CityMap.roll(mid.x, mid.y, "coast_tone")
	if kind == "town":
		# promenade paving (narrower where a street runs along the coast), the coping, the seawall, the railing
		var pw := 3.5
		for k in [3.5, 2.5, 1.5]:
			if CityMap.road_dist(mid.x - out.x * k, mid.y - out.y * k) < .3: pw = k - 1.0
		pw = maxf(pw, .6)
		var top0 := h0 + .12; var top1 := h1 + .12
		var I0 := Vector3(p0.x - out.x * pw, CityMap.terrain_y(p0.x - out.x * pw, p0.y - out.y * pw) + .04, p0.y - out.y * pw)
		var I1 := Vector3(p1.x - out.x * pw, CityMap.terrain_y(p1.x - out.x * pw, p1.y - out.y * pw) + .04, p1.y - out.y * pw)
		_flat(base, I0, I1, Vector3(E1.x, top1, E1.z), Vector3(E0.x, top0, E0.z), _vary(PAVE, mid.x, mid.y, "coast_pv", .03))
		_flat(base, I0 + o3 * .3 + Vector3(0, .015, 0), I1 + o3 * .3 + Vector3(0, .015, 0), I1 - o3 * .05 + Vector3(0, .015, 0), I0 - o3 * .05 + Vector3(0, .015, 0), PAVE_EDGE)   # a kerb line inland
		var c0 := Vector3(E0.x, top0 + .2, E0.z); var c1 := Vector3(E1.x, top1 + .2, E1.z)
		_flat(base, c0 - o3 * .2, c1 - o3 * .2, c1 + o3 * .35, c0 + o3 * .35, COPING)
		_face(base, Vector3(E0.x, top0, E0.z) - o3 * .2, Vector3(E1.x, top1, E1.z) - o3 * .2, c1 - o3 * .2, c0 - o3 * .2, COPING, -o3)
		var bot := minf(sy - .5, minf(h0, h1) - .4)
		var wl := sy + .25
		var f0 := c0 + o3 * .35; var f1 := c1 + o3 * .35
		_face(base, Vector3(f0.x, wl, f0.z), Vector3(f1.x, wl, f1.z), f1, f0, WALL, o3)
		_face(base, Vector3(f0.x, bot, f0.z), Vector3(f1.x, bot, f1.z), Vector3(f1.x, wl, f1.z), Vector3(f0.x, wl, f0.z), WALL_WET, o3)
		# foam slapping the wall
		var fy := sy + .025
		_flat(base, Vector3(f0.x, fy, f0.z), Vector3(f1.x, fy, f1.z), Vector3(f1.x, fy, f1.z) + o3 * (.7 + .3 * w1), Vector3(f0.x, fy, f0.z) + o3 * (.7 + .3 * w0), FOAM)
		# railing: a post every 2 m, a mid rail and a blue top rail (1 m)
		var r0 := c0 - o3 * .02; var r1 := c1 - o3 * .02
		var along := (r1 - r0); var ln := Vector2(along.x, along.z).length()
		var n := maxi(1, int(round(ln / 2.0)))
		for i in n:
			var pp := r0.lerp(r1, float(i) / n)
			_box(det, pp + Vector3(0, .5, 0), Vector3(.07, 1.0, .07), RAIL)
		var rc := (r0 + r1) * .5; var sz := Vector3(absf(along.x) + .07, .06, absf(along.z) + .07)
		_box(det, rc + Vector3(0, .5, 0), Vector3(maxf(sz.x, .04), .04, maxf(sz.z, .04)), RAIL)
		_box(det, rc + Vector3(0, 1.0, 0), Vector3(maxf(sz.x, .09), .08, maxf(sz.z, .09)), RAIL_TOP)
		# tetrapods piled in the water in front of the wall
		var rng := CityMap.rng(int(mid.x), int(mid.y), "coast_tetra")
		for i in 2 + rng.randi() % 2:
			var along_t := rng.randf()
			var pt := Vector3(lerpf(p0.x, p1.x, along_t), 0, lerpf(p0.y, p1.y, along_t)) + o3 * rng.randf_range(1.4, 4.2)
			pt.y = sy - .1 + rng.randf_range(0, .35) + (.25 if sy > 0 else 0.0)
			var bas := Basis.from_euler(Vector3(rng.randf_range(-.6, .6), rng.randf() * TAU, rng.randf_range(-.6, .6)))
			_tetrapod(det, pt, rng.randf_range(.9, 1.15), bas, _vary(TETRA, pt.x, pt.z, "coast_tc", .06))
		if CityMap.roll(mid.x, mid.y, "coast_dk") < .07: Sehir.spot(c0.lerp(c1, .5), "dalgakiran", "", "meet")
		return
	if kind == "beach":
		# the east beach: a wet band on the sand, foam on the water, a wave further out
		var a0 := 1.6 + .8 * w0; var a1 := 1.6 + .8 * w1
		_flat(base, E0 - o3 * a0 + Vector3(0, .03, 0), E1 - o3 * a1 + Vector3(0, .03, 0), E1 + Vector3(0, .03, 0), E0 + Vector3(0, .03, 0), SAND_WET)
		_foam(base, E0, E1, o3, sy, w0, w1, -.5)
		if CityMap.roll(mid.x, mid.y, "coast_dl") < .06: Sehir.spot(Vector3(mid.x, 0, mid.y), "dalga", "", "meet")
		return
	# wild coast: a sand / pebble band inland (wavy inner edge), a slope down under the water, foam, boulders
	var b0 := 4.0 + 3.0 * w0; var b1 := 4.0 + 3.0 * w1
	var col := PEBBLE if tone < .45 else SAND
	var I0 := Vector3(p0.x - out.x * b0, 0, p0.y - out.y * b0); I0.y = CityMap.terrain_y(I0.x, I0.z) + .03
	var I1 := Vector3(p1.x - out.x * b1, 0, p1.y - out.y * b1); I1.y = CityMap.terrain_y(I1.x, I1.z) + .03
	var e0 := E0 + Vector3(0, .03, 0); var e1 := E1 + Vector3(0, .03, 0)
	_flat(base, I0, I1, e1, e0, _vary(col, mid.x, mid.y, "coast_sv", .03))
	var cliff := minf(h0, h1) > .6
	if sy < minf(h0, h1) - .2:
		var bot := sy - .3
		var d0 := 4.5 + 2.5 * _wig(s0 + 40.0, seed_); var d1 := 4.5 + 2.5 * _wig(s1 + 40.0, seed_)
		if cliff: d0 = 1.2 + .5 * w0; d1 = 1.2 + .5 * w1
		var O0 := Vector3(p0.x + out.x * d0, bot, p0.y + out.y * d0); var O1 := Vector3(p1.x + out.x * d1, bot, p1.y + out.y * d1)
		_face(base, e0, e1, O1, O0, (ROCK if cliff else SAND_WET), Vector3.UP + o3 * .2)
		# where that slope meets the water: the foam line
		var k0 := (h0 - sy) / (h0 - bot); var k1 := (h1 - sy) / (h1 - bot)
		var W0 := Vector3(p0.x, h0, p0.y).lerp(O0, k0); var W1 := Vector3(p1.x, h1, p1.y).lerp(O1, k1)
		_foam(base, Vector3(W0.x, sy, W0.z), Vector3(W1.x, sy, W1.z), o3, sy, w0, w1, -.15)
	else:
		_foam(base, E0, E1, o3, sy, w0, w1, -.4)
	# boulders on the edge (half in the water) and a few inland
	var rng := CityMap.rng(int(mid.x), int(mid.y), "coast_rock")
	if rng.randf() < .55:
		var pt := Vector3(lerpf(p0.x, p1.x, rng.randf()), 0, lerpf(p0.y, p1.y, rng.randf())) + o3 * rng.randf_range(-.3, 2.2)
		pt.y = maxf(sy, minf(h0, h1)) - .25
		var big := rng.randf_range(.7, 1.6)
		_rock(det, pt, big, rng.randf() * TAU, [ROCK, ROCK2, ROCK_DARK][rng.randi() % 3])
		if rng.randf() < .5: _rock(det, pt + o3 * big * .9 + Vector3(rng.randf_range(-.8, .8), -.1, 0), big * .55, rng.randf() * TAU, ROCK2)
		if CityMap.roll(pt.x, pt.z, "coast_ky") < .12: Sehir.spot(pt, "kaya", "", "meet")
	if rng.randf() < .25:
		var pt := Vector3(lerpf(p0.x, p1.x, rng.randf()), 0, lerpf(p0.y, p1.y, rng.randf())) - o3 * rng.randf_range(1.5, 3.5)
		pt.y = CityMap.terrain_y(pt.x, pt.z) - .05
		_rock(det, pt, rng.randf_range(.3, .6), rng.randf() * TAU, ROCK2)
	if CityMap.roll(mid.x, mid.y, "coast_dl") < .04: Sehir.spot(Vector3(mid.x, 0, mid.y), "dalga", "", "meet")

# the foam: a white band from the waterline out, and a pale wave further out (both lie on the water)
static func _foam(m: Kit.Mesher, W0: Vector3, W1: Vector3, o3: Vector3, sy: float, w0: float, w1: float, back: float) -> void:
	var y := sy + .025
	var a0 := Vector3(W0.x, y, W0.z) + o3 * back; var a1 := Vector3(W1.x, y, W1.z) + o3 * back
	var f0 := .9 + .45 * w0; var f1 := .9 + .45 * w1
	_flat(m, a0, a1, a1 + o3 * (f1 - back), a0 + o3 * (f0 - back), FOAM)
	var g0 := Vector3(W0.x, y - .005, W0.z) + o3 * (2.6 + .9 * w1); var g1 := Vector3(W1.x, y - .005, W1.z) + o3 * (2.6 + .9 * w0)
	_flat(m, g0, g1, g1 + o3 * (.45 + .2 * w0), g0 + o3 * (.45 + .2 * w1), FOAM2)

# the four corners: a heap of rocks so the two coasts meet in something
static func _corner(m: Kit.Mesher, a: Vector2, out: Vector2) -> void:
	var rng := CityMap.rng(int(a.x), int(a.y), "coast_corner")
	for i in 5:
		var p := Vector3(a.x + out.x * rng.randf_range(-1, 3) + rng.randf_range(-2.5, 2.5), 0, a.y + out.y * rng.randf_range(-1, 3) + rng.randf_range(-2.5, 2.5))
		p.y = sea_y(p.x) - .2
		_rock(m, p, rng.randf_range(.6, 1.5), rng.randf() * TAU, [ROCK, ROCK2, ROCK_DARK][i % 3])

# ---------------------------------------------------------------- boats + buoys offshore (one mesh)
const BOATS := [[-585.0, -110.0, .4], [-610.0, 150.0, 2.1], [-300.0, -485.0, 1.2], [40.0, -470.0, 2.8], [-360.0, 385.0, .3],
	[70.0, 395.0, 1.9], [185.0, -150.0, .9], [205.0, 70.0, 2.4], [178.0, 300.0, 1.4], [240.0, -330.0, .2], [-560.0, -330.0, 1.7]]
static func _boats() -> ArrayMesh:
	var m := Kit.mesher()
	var hulls := [Color("f3f1ea"), Color("f3f1ea"), Color("e9d9b4"), Color("dfe9f0")]
	var stripes := [Color("2a63b0"), Color("c8402e"), Color("2f8f6a"), Color("2a63b0")]
	var i := 0
	for b in BOATS:
		var y := sea_y(b[0]) - .12
		var s := 1.0 + (i % 3) * .25
		m.move(Vector3(b[0], y, b[1]), b[2], s)
		var hc: Color = hulls[i % 4]; var sc: Color = stripes[i % 4]
		m.box(Vector3(0, .3, -.4), Vector3(1.8, .6, 3.4), {"side": hc, "top": Color("a47a4c")})
		m.box(Vector3(0, .5, -.4), Vector3(1.84, .1, 3.44), {"side": sc, "top": null})
		# the bow: two slanted sides to a point
		var l := Vector3(-.9, 0, 1.3); var r := Vector3(.9, 0, 1.3); var tip := Vector3(0, 0, 2.6)
		var up := Vector3(0, .6, 0); var tipu := Vector3(0, .85, 0)
		_face(m, l, tip, tip + tipu, l + up, hc, Vector3(-1, 0, .6))
		_face(m, tip, r, r + up, tip + tipu, hc, Vector3(1, 0, .6))
		m.tri(l + up, r + up, tip + tipu, Color("a47a4c"))
		m.box(Vector3(0, .95, -.9), Vector3(1.1, .7, 1.3), Color("e9e2d0"))
		m.box(Vector3(0, 1.32, -.9), Vector3(1.25, .06, 1.45), sc)
		if i % 2 == 0: m.cyl(Vector3(0, .6, .6), .05, 2.4, 4, Color("d9d4c8"))
		i += 1
	m.xf = Transform3D()
	# yellow buoys off the east beach (the swimming line) + a few red ones
	var z := -200.0
	while z <= 180.0:
		m.cyl(Vector3(150, -.1, z), .35, .55, 6, Color("f2c230"), .2)
		z += 38.0
	for p in [Vector2(-560, 40), Vector2(-200, -455), Vector2(-120, 360), Vector2(-450, 360)]:
		m.cyl(Vector3(p.x, sea_y(p.x) - .1, p.y), .35, .6, 6, Color("e4572e"), .2)
	return m.commit()

# ---------------------------------------------------------------- the horizon: mountains in the sky dome
# [bearing (deg, 0 = north, 90 = east), half width (deg), height (sky units: the dome is 420 across the middle)]
const FAR_RANGE := [[250.0, 45.0, 70.0], [212.0, 18.0, 48.0], [330.0, 32.0, 62.0], [20.0, 36.0, 76.0], [352.0, 18.0, 52.0],
	[66.0, 18.0, 30.0], [96.0, 12.0, 13.0], [141.0, 4.0, 9.0], [168.0, 3.0, 6.0], [191.0, 5.0, 10.0]]
const NEAR_RANGE := [[236.0, 28.0, 30.0], [298.0, 24.0, 24.0], [8.0, 24.0, 27.0], [48.0, 14.0, 17.0], [126.0, 3.0, 5.0]]

static func _profile(ranges: Array, deg: float, jag: float) -> float:
	var h := 0.0
	for r in ranges:
		var d := absf(wrapf(deg - float(r[0]), -180.0, 180.0)) / float(r[1])
		if d >= 1.0: continue
		var s := 1.0 - d; s = s * s * (3.0 - 2.0 * s)
		h = maxf(h, float(r[2]) * s * jag)
	return h

static func _ring_mesh() -> ArrayMesh:
	var vs := PackedVector3Array(); var cs := PackedColorArray(); var ix := PackedInt32Array()
	for layer in 2:
		var ranges: Array = FAR_RANGE if layer == 0 else NEAR_RANGE
		var R := 404.0 if layer == 0 else 392.0
		var k := .55 if layer == 0 else .9
		var n := 180
		var tops := []
		for i in n + 1:
			var deg := 360.0 * i / n
			var jag := .86 + .08 * sin(deg_to_rad(deg) * 7.0 + layer * 1.7) + .04 * sin(deg_to_rad(deg) * 19.0 + layer) + .03 * CityMap.roll(float(i % n), float(layer), "coast_jag")
			tops.append(_profile(ranges, deg, jag))
		for i in n:
			var h0: float = tops[i]; var h1: float = tops[i + 1]
			if h0 < .5 and h1 < .5: continue
			var a0 := deg_to_rad(360.0 * i / n); var a1 := deg_to_rad(360.0 * (i + 1) / n)
			var d0 := Vector3(sin(a0), 0, -cos(a0)) * R; var d1 := Vector3(sin(a1), 0, -cos(a1)) * R
			var i0 := vs.size()
			vs.append_array(PackedVector3Array([d0 + Vector3(0, -12, 0), d1 + Vector3(0, -12, 0), d1 + Vector3(0, h1, 0), d0 + Vector3(0, h0, 0)]))
			var sn0 := clampf((h0 - 50.0) / 16.0, 0.0, 1.0); var sn1 := clampf((h1 - 50.0) / 16.0, 0.0, 1.0)
			var fac := .94 + .06 * float(i % 2)      # PS1 facets: every other column a touch lighter
			cs.append_array(PackedColorArray([Color(k * .15, 0, 0), Color(k * .15, 0, 0), Color(k * fac, sn1, 0), Color(k * fac, sn0, 0)]))
			ix.append_array(PackedInt32Array([i0, i0 + 1, i0 + 2, i0, i0 + 2, i0 + 3]))
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs; arr[Mesh.ARRAY_COLOR] = cs; arr[Mesh.ARRAY_INDEX] = ix
	var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh

static var _shader: Shader
static func _ring_shader() -> Shader:
	if _shader: return _shader
	_shader = Shader.new()
	_shader.code = """shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;
uniform vec3 fogc = vec3(0.6, 0.7, 0.8);
uniform vec3 hor = vec3(0.7, 0.8, 0.9);
void fragment() {
	vec3 haze = mix(fogc, hor, 0.35);
	vec3 rock = haze * vec3(0.62, 0.69, 0.80);
	vec3 c = mix(haze, rock, COLOR.r);
	c = mix(c, min(haze * 1.12 + vec3(0.07), vec3(1.0)), COLOR.g * 0.9);
	ALBEDO = c;
}
"""
	return _shader

# ================================================================ streamed kinds (the plains)
static func _tiles() -> void:
	Kit.tile("coast_blob", 32, 32, func(i: Image): _p_blob(i))
	Kit.tile("coast_olive", 16, 16, func(i: Image): _p_leaf(i, Color("7d9469"), Color("98ad83"), Color("677d57")))
	Kit.tile("coast_pine", 16, 16, func(i: Image): _p_leaf(i, Color("3f6b3a"), Color("55834a"), Color("335a30")))
	Kit.tile("coast_scrub", 16, 16, func(i: Image): _p_leaf(i, Color("5f7f45"), Color("7a9a57"), Color("4e6c3a")))
	Kit.tile("coast_bark", 8, 16, func(i: Image): _p_bark(i))

# a round patch with stepped pixel edges (white: the vertex colour tints it)
static func _p_blob(i: Image) -> void:
	for y in 32:
		for x in 32:
			var d := Vector2(x - 15.5, y - 15.5).length() + sin(x * .9) * 1.2 + cos(y * .7) * 1.2
			if d < 14.0: i.set_pixel(x, y, Color.WHITE if d < 11.0 else Color(.93, .93, .93))

static func _p_leaf(i: Image, base: Color, light: Color, dark: Color) -> void:
	i.fill(base)
	for k in 14:
		var x := (k * 7) % 16; var y := (k * 5 + k / 3) % 16
		Kit.p_rect(i, x, y, 2, 1, light if k % 2 == 0 else dark)

static func _p_bark(i: Image) -> void:
	i.fill(Color("7a6650"))
	for y in [2, 6, 9, 13]: Kit.p_rect(i, 0, y, 8, 1, Color("66543f"))
	Kit.p_rect(i, 3, 0, 1, 16, Color("8b7660"))

static func _patch_meshes() -> Array:
	_tiles()
	var out := []
	var cols := [Color("8f7c5c"), Color("8c8d5a"), Color("8a897c"), Color("5f7a3f")]    # dirt, dry grass, gravel, green (soft: no stickers)
	for k in cols.size():
		var m := Kit.mesher(); m.layer = "cut"
		m.decal(Vector3(0, k * .004, 0), 4.0, 4.0, ["coast_blob", cols[k]])
		out.append(m.commit())
	return out

static func _patch_spots(rect: Rect2, rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for p in CityMap.scatter(rect, rng, 7, [CityMap.GRASS, CityMap.APRON]):
		if not _plain(p) or CityMap.road_dist(p.x, p.y) < 3.0 or not CityMap.is_clear(p.x, p.y, 2.5): continue
		var on_grass := CityMap.surface(p.x, p.y) == CityMap.GRASS
		var v: int = (rng.randi() % 3) if on_grass else int([0, 1, 3][rng.randi() % 3])
		var sc := rng.randf_range(.7, 1.6)
		var stretch := rng.randf_range(1.0, 3.2) if rng.randf() < .3 else 1.0       # now and then a worn path
		out.append(Props.at(p, rng.randf() * TAU, v, Vector3(sc, 1.0, sc * stretch)))
	return out

static func _scrub_meshes() -> Array:
	_tiles()
	var NT = load("res://scripts/kinds/50_nature_trees.gd")
	var out := []
	for k in 3:
		var m := Kit.mesher()
		NT.nature_blob(m, Vector3.ZERO, .55 + k * .2, .5 + k * .18, 6, "coast_scrub")
		if k == 2: NT.nature_blob(m, Vector3(.6, 0, .3), .4, .4, 5, ["coast_scrub", Color("e8eedd")])
		out.append(m.commit())
	return out

static func _scrub_spots(rect: Rect2, rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for p in CityMap.scatter(rect, rng, 6, [CityMap.GRASS, CityMap.APRON]):
		if not _plain(p) or CityMap.road_dist(p.x, p.y) < 2.5: continue
		if CityMap.surface(p.x, p.y) == CityMap.APRON and rng.randf() < .5: continue
		var a := Props.at(p, rng.randf() * TAU, rng.randi() % 3, rng.randf_range(.8, 1.3))
		if CityMap.roll(p.x, p.y, "meet_cali") < .04: a["read"] = ["cali", "", "meet"]
		out.append(a)
	return out

static func _tree_meshes() -> Array:
	_tiles()
	var NT = load("res://scripts/kinds/50_nature_trees.gd")
	var out := []
	# olives: a short twisted trunk, a few grey-green clumps
	for k in 2:
		var m := Kit.mesher()
		var lean := Vector3(.35 if k == 0 else -.3, 0, .2)
		NT.nature_tube(m, [Vector3.ZERO, Vector3(.15, .9, 0) + lean * .4, Vector3(0, 1.7, 0) + lean], [.26, .2, .14], 5, "coast_bark")
		var top := Vector3(0, 1.6, 0) + lean
		NT.nature_blob(m, top + Vector3(-.5, 0, .1), 1.2, 1.3, 6, "coast_olive")
		NT.nature_blob(m, top + Vector3(.6, .2, -.3), 1.0, 1.1, 6, ["coast_olive", Color("e9efe2")])
		if k == 1: NT.nature_blob(m, top + Vector3(0, .5, .6), .8, .9, 5, "coast_olive")
		out.append(m.commit())
	# stone pines (fıstık çamı): a tall bare trunk and a flat umbrella crown
	for k in 2:
		var m := Kit.mesher()
		var h := 5.2 + k * 1.3; var lean := Vector3(.5 if k == 0 else -.4, 0, .3 if k == 0 else -.2)
		NT.nature_tube(m, [Vector3.ZERO, Vector3(0, h * .5, 0) + lean * .4, Vector3(0, h, 0) + lean], [.24, .19, .13], 5, "coast_bark")
		var c := Vector3(0, h - .2, 0) + lean
		m.cyl(c, 1.6, .5, 8, {"side": "coast_pine", "bottom": ["coast_pine", Color("c8d2c0")], "top": null}, 2.7, true)
		m.cyl(c + Vector3(0, .5, 0), 2.7, .55, 8, {"side": "coast_pine", "top": null}, 2.0)
		m.cone(c + Vector3(0, 1.05, 0), 2.0, .45, 8, "coast_pine")
		out.append(m.commit())
	return out

static func _tree_spots(rect: Rect2, rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	var c := rect.get_center()
	var n := 3 if coast_dist(c) < 110.0 else 1
	for p in CityMap.scatter(rect, rng, n, [CityMap.GRASS]):
		if not _plain(p) or CityMap.road_dist(p.x, p.y) < 4.0 or coast_dist(p) < 9.0: continue
		if coast_dist(p) >= 110.0 and rng.randf() < .4: continue
		var olive := CityMap.roll(p.x, p.y, "coast_kind") < (.6 if p.y > 0 else .4)
		var v := (rng.randi() % 2) + (0 if olive else 2)
		var a := Props.at(p, rng.randf() * TAU, v, rng.randf_range(.85, 1.2))
		if CityMap.roll(p.x, p.y, "meet_tree") < .3: a["read"] = ["zeytin_agaci" if olive else "cam_agaci", "", "meet"]
		out.append(a)
	return out
