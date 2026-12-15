# ATMOSPHERE FX (8.3, builder 70_): everything you see move in the air round her camera. A child of Atmosphere.
# One MultiMesh (= one draw call) per effect, and the GPU does the moving: each instance carries 4 random numbers
# (INSTANCE_CUSTOM) and its shader wraps it inside a box round the camera / Torii, so there is no per-particle CPU work.
# An effect with nothing to show is hidden (no draw call). How many instances show follows VIEW and GRAFİK.
#   rain     PS1 streaks round the camera, slanted by the wind           (Atmosphere.rain)
#   splash   little rings popping on the ground round her                (rain)
#   puddle   flat shiny puddles on streets and pavements near her; they stay a while after the rain (Atmosphere.wet)
#   steam    puffs out of the sidewalk grates (70_atmosphere) and some manhole covers; more at night and in the rain
#   spray    sea spray along the shore when she's at the beach, stronger in the gusts
#   moths    circling the lamp heads round her after dark (not in the rain)
#   motes    dust in the sunlight on clear days
#   litter   leaves (orange-tree orange, green, brown, yellow) skittering along the ground in the wind
extends Node

const PI2 := 6.2831853

# --------------------------------------------------------------------------------- shaders
const HEAD := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, skip_vertex_transform;
uniform vec3 cam;
uniform vec3 box = vec3(30.0, 16.0, 30.0);
uniform float amt = 0.0;
uniform vec2 drift = vec2(0.0);
uniform vec2 wind = vec2(1.0, 0.0);
uniform float gust = 0.5;
uniform float gy = 0.0;
uniform float tm = 0.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform sampler2D tex : source_color, filter_nearest;
uniform vec4 em[8];
varying float vis;
varying vec4 vcol;
vec3 wrap_box(vec3 p) { vec3 b = cam - box * 0.5; return b + mod(p - b, box); }
float h11(float n) { return fract(sin(n * 127.1) * 43758.5453); }
vec3 bill(vec3 p, vec2 v, float s, mat4 iv) { return p + (iv[0].xyz * v.x + iv[1].xyz * v.y) * s; }
"""
const FRAG := """
void fragment() {
	vec4 t = texture(tex, UV);
	ALBEDO = t.rgb * vcol.rgb * tint.rgb;
	ALPHA = t.a * vcol.a * vis * tint.a;
	if (ALPHA < 0.03) discard;
}
"""
const V_RAIN := """
void vertex() {
	vec4 r = INSTANCE_CUSTOM;
	vis = step(r.w, amt);
	float sp = 12.0 + 5.0 * r.x;
	vec3 v = vec3(wind.x * 1.3, -sp, wind.y * 1.3);
	vec3 p = wrap_box(r.xyz * box + vec3(drift.x * 1.3, -sp * tm, drift.y * 1.3));
	vec3 cp = INV_VIEW_MATRIX[3].xyz;
	vec3 d = normalize(v);
	vec3 side = normalize(cross(d, p - cp));
	float dist = length(p - cp);
	vec3 w = p + d * VERTEX.y * 0.7 + side * VERTEX.x * (0.02 + 0.005 * dist);
	vis *= smoothstep(2.5, 4.5, dist) * (1.0 - smoothstep(11.0, 15.0, dist));
	vcol = vec4(0.8, 0.86, 0.96, 0.4);
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}
"""
const V_SPLASH := """
void vertex() {
	vec4 r = INSTANCE_CUSTOM;
	vis = step(r.w, amt);
	float ph = tm * (1.4 + r.z) + r.w * 13.0;
	float cyc = floor(ph); float f = fract(ph);
	vec2 q = vec2(h11(r.x * 91.0 + cyc), h11(r.y * 57.0 + cyc * 1.7)) - 0.5;
	vec3 p = vec3(cam.x + q.x * 24.0, gy + 0.05, cam.z + q.y * 24.0);
	float s = 0.1 + f * 0.32;
	vec3 w = p + vec3(VERTEX.x, 0.0, VERTEX.y) * s;
	vis *= (1.0 - f) * (1.0 - smoothstep(8.0, 12.0, length(q * 24.0)));
	vcol = vec4(0.86, 0.9, 1.0, 0.7);
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}
"""
# em[i] = (x, y, z, strength); r.w picks the emitter
const V_PUFF := """
uniform float rise = 2.6;
uniform float rate = 0.28;
uniform float size0 = 0.35;
uniform float grow = 1.1;
uniform float spread = 0.4;
void vertex() {
	vec4 r = INSTANCE_CUSTOM;
	vec4 e = em[int(r.w * 7.999)];
	float f = fract(tm * rate * (0.8 + 0.4 * r.z) + r.x);
	vec3 p = e.xyz + vec3((r.y - 0.5) * spread + wind.x * f * 0.7, f * rise, (r.z - 0.5) * spread + wind.y * f * 0.7);
	vis = amt * e.w * sin(f * 3.14159);
	vcol = vec4(1.0, 1.0, 1.0, 0.42);
	vec3 w = bill(p, VERTEX.xy, size0 + f * grow, INV_VIEW_MATRIX);
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}
"""
const V_MOTH := """
void vertex() {
	vec4 r = INSTANCE_CUSTOM;
	vec4 e = em[int(r.w * 5.999)];
	float a = tm * (2.0 + r.x * 3.0) * sign(r.y - 0.5) + r.y * 6.28;
	float rad = 0.3 + 0.55 * r.z + 0.12 * sin(tm * 7.0 + r.x * 20.0);
	vec3 p = e.xyz + vec3(cos(a) * rad, 0.25 * sin(tm * 3.1 + r.z * 9.0) - 0.35, sin(a) * rad);
	vis = amt * e.w;
	float flap = 0.6 + 0.4 * abs(sin(tm * 26.0 + r.x * 40.0));
	vcol = vec4(1.0, 0.96, 0.82, 0.95);
	vec3 w = bill(p, VERTEX.xy * vec2(flap, 1.0), 0.09, INV_VIEW_MATRIX);
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}
"""
const V_MOTE := """
void vertex() {
	vec4 r = INSTANCE_CUSTOM;
	vis = step(r.w, amt);
	vec3 wob = vec3(sin(tm * 0.7 + r.x * 30.0), sin(tm * 0.45 + r.y * 21.0) * 0.6, cos(tm * 0.6 + r.z * 17.0)) * 0.35;
	vec3 p = wrap_box(r.xyz * box + vec3(drift.x * 0.25, tm * 0.05, drift.y * 0.25)) + wob;
	vec3 cp = INV_VIEW_MATRIX[3].xyz;
	float dist = length(p - cp);
	vis *= smoothstep(0.8, 1.6, dist) * (1.0 - smoothstep(5.0, 7.5, dist)) * (0.55 + 0.45 * sin(tm * 2.0 + r.x * 50.0));
	vcol = vec4(1.0, 0.86, 0.55, 0.5);
	vec3 w = bill(p, VERTEX.xy, 0.04, INV_VIEW_MATRIX);
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}
"""
# leaves and paper: 4 pictures side by side in tex; they hop and tumble with the gusts
const V_LITTER := """
void vertex() {
	vec4 r = INSTANCE_CUSTOM;
	vis = step(r.w, amt);
	vec3 p = wrap_box(vec3(r.x * box.x * 3.1 + drift.x * (0.6 + r.z), cam.y, r.y * box.z * 2.7 + drift.y * (0.6 + r.z)));
	float hop = max(0.0, sin(tm * (2.2 + r.z * 2.0) + r.x * 20.0)) * (0.15 + 0.5 * gust) * r.z;
	p.y = gy + 0.05 + hop;
	float a = tm * (1.5 + r.y * 3.0) * (0.3 + gust);
	float s = 0.2 + 0.1 * r.z;
	vec3 l = vec3(VERTEX.x, 0.0, VERTEX.y) * s;
	float ca = cos(a); float sa = sin(a) * min(1.0, hop * 3.0 + 0.15);
	l = vec3(l.x, l.y * ca - l.z * sa, l.y * sa + l.z * ca);
	float b = r.x * 6.28; l = vec3(l.x * cos(b) - l.z * sin(b), l.y, l.x * sin(b) + l.z * cos(b));
	vec3 w = p + l;
	float dist = length(p.xz - cam.xz);
	vis *= 1.0 - smoothstep(11.0, 15.0, dist);
	vcol = vec4(1.0);
	UV = vec2((UV.x + floor(h11(r.z * 33.0 + r.y) * 3.999)) * 0.25, UV.y);
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}
"""
# puddles: real transforms (CPU placed on streets), flat, shiny; amt = how wet
const PUDDLE := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
uniform float amt = 0.0;
uniform vec4 sky : source_color = vec4(0.6, 0.66, 0.75, 1.0);
uniform float neon = 0.0;
uniform sampler2D tex : source_color, filter_nearest;
varying vec4 vc;
void vertex() { vc = COLOR; }
void fragment() {
	vec4 t = texture(tex, UV);
	ALBEDO = mix(sky.rgb, vc.rgb, vc.a * neon) * t.rgb;   // 11.0.1: neon colours only at night (by day pink puddles looked like odd ovals)
	ALPHA = t.a * amt * 0.62;
	if (ALPHA < 0.03) discard;
}
"""

# --------------------------------------------------------------------------------- state
var A: Atmosphere
var fields := {}                # id -> {mi, mat, n}
var puddle: MultiMeshInstance3D
var _pmat: ShaderMaterial
var _tm := 0.0
var _drift := Vector2.ZERO
var _gy := 0.0
var _slow_t := 0.0
var _cells := {}                # Vector2i -> {"steam": [Vector4], "puddle": [Vector3]} (cached spots)
var _here := Vector2(INF, INF)
var _k := -1.0                  # the instance share by VIEW / GRAFİK
var _steam_n := 0
var _moth_n := 0
var _puddle_n := 0

func _ready() -> void:
	A = get_parent()
	var white := _img(2, 2, func(i: Image): i.fill(Color.WHITE))
	var puff := _img(8, 8, func(i: Image):
		for y in 8: for x in 8:
			var d := Vector2(x - 3.5, y - 3.5).length()
			i.set_pixel(x, y, Color(1, 1, 1, 1.0 if d < 2.2 else (.55 if d < 3.3 else (.2 if d < 4.0 else 0.0)))))
	var ring := _img(8, 8, func(i: Image):
		for y in 8: for x in 8:
			var d := Vector2(x - 3.5, y - 3.5).length()
			i.set_pixel(x, y, Color(1, 1, 1, 1.0 if d > 2.4 and d < 3.7 else 0.0)))
	var moth := _img(4, 4, func(i: Image):
		i.fill(Color(1, 1, 1, 0)); i.fill_rect(Rect2i(0, 1, 4, 2), Color(1, 1, 1)); i.set_pixel(1, 3, Color(1, 1, 1)); i.set_pixel(2, 3, Color(1, 1, 1)))
	# litter: an orange leaf, a green leaf, a brown leaf, a yellow leaf (8 x 8 each, clean flat colours)
	var litter := _img(32, 8, func(i: Image):
		i.fill(Color(0, 0, 0, 0))
		var cols := [Color("e8892f"), Color("6f9b3c"), Color("9c6b3a"), Color("d9b23a")]   # 8.9: a yellow leaf, no paper square
		for k in 4:
			for y in 8: for x in 8:
				var u := (x - 3.5) / 3.6; var v := (y - 3.5) / 2.2
				if u * u + v * v < 1.0: i.set_pixel(k * 8 + x, y, cols[k] if x != 4 else (cols[k] as Color).darkened(.2))
		)
	var pud := _img(16, 16, func(i: Image):
		i.fill(Color(0, 0, 0, 0))
		for y in 16: for x in 16:
			var u := (x - 7.5) / 7.5; var v := (y - 7.5) / 5.0
			var w := sin(x * 1.7) * .12 + cos(y * 2.3) * .1
			if u * u + v * v < .85 + w: i.set_pixel(x, y, Color(1, 1, 1))
		for p in [Vector2i(5, 6), Vector2i(6, 6), Vector2i(7, 6), Vector2i(9, 9), Vector2i(10, 9)]: i.set_pixel(p.x, p.y, Color(1, 1, 1)))
	_field("rain", 900, V_RAIN, white, Vector3(30, 16, 30))
	_field("splash", 70, V_SPLASH, ring, Vector3.ONE)
	_field("steam", 64, V_PUFF, puff, Vector3.ONE)
	_field("spray", 72, V_PUFF, puff, Vector3.ONE)
	_field("moths", 36, V_MOTH, moth, Vector3.ONE)
	_field("motes", 40, V_MOTE, puff, Vector3(12, 6, 12))   # 8.9: round warm specks, not white squares
	_field("litter", 44, V_LITTER, litter, Vector3(30, 4, 30))
	var sp: ShaderMaterial = fields["spray"]["mat"]
	sp.set_shader_parameter("rise", 1.7); sp.set_shader_parameter("rate", .55); sp.set_shader_parameter("size0", .3)
	sp.set_shader_parameter("grow", 1.4); sp.set_shader_parameter("spread", 2.4)
	# puddles
	_pmat = ShaderMaterial.new(); _pmat.shader = _shader(PUDDLE); _pmat.set_shader_parameter("tex", pud)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true
	var q := QuadMesh.new(); q.orientation = PlaneMesh.FACE_Y; q.size = Vector2(1, 1); mm.mesh = q
	mm.instance_count = 48; mm.visible_instance_count = 0
	puddle = MultiMeshInstance3D.new(); puddle.name = "atmosphere_puddle"; puddle.multimesh = mm
	puddle.material_override = _pmat; puddle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	puddle.visible = false; add_child(puddle)

static func _img(w: int, h: int, paint: Callable) -> ImageTexture:
	var i := Image.create(w, h, false, Image.FORMAT_RGBAF); paint.call(i)
	i.convert(Image.FORMAT_RGBA8)
	return ImageTexture.create_from_image(i)

var _shaders := {}
func _shader(code: String) -> Shader:
	if not _shaders.has(code):
		var s := Shader.new(); s.code = code; _shaders[code] = s
	return _shaders[code]

func _field(id: String, n: int, vcode: String, tex: Texture2D, box: Vector3) -> void:
	var mat := ShaderMaterial.new(); mat.shader = _shader(HEAD + vcode + FRAG)
	mat.set_shader_parameter("tex", tex); mat.set_shader_parameter("box", box)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true
	var q := QuadMesh.new(); q.size = Vector2(1, 1); mm.mesh = q
	mm.instance_count = n
	var rng := RandomNumberGenerator.new(); rng.seed = hash("atmosphere_" + id)
	for i in n:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		# w: the order they switch on in (amt), or which emitter they belong to (steam / spray / moths: spread evenly)
		var w := rng.randf() if id in ["rain", "splash", "motes", "litter"] else (float(i % 8) + .5) / 8.0
		if id == "moths": w = (float(i % 6) + .5) / 6.0
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), w))
	var mi := MultiMeshInstance3D.new(); mi.name = "atmosphere_" + id; mi.multimesh = mm; mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-5000, -500, -5000), Vector3(10000, 1000, 10000))   # the shader moves them: never cull
	mi.visible = false
	add_child(mi)
	fields[id] = {"mi": mi, "mat": mat, "n": n}

# --------------------------------------------------------------------------------- per frame
func _process(dt: float) -> void:
	var t: Node3D = A.torii
	if t == null or not is_instance_valid(t): return
	dt = minf(dt, .1)
	var cam := _cam()
	if cam == null: return
	var cp := cam.global_position
	var tp := t.global_position
	var paused := Overlay.any()
	if not paused: _tm += dt
	_tm = fmod(_tm, 3000.0)
	var w: Vector2 = A.wind
	if not paused: _drift += w * (.5 + float(A.gust)) * dt
	_drift = Vector2(fmod(_drift.x, 600.0), fmod(_drift.y, 600.0))
	_slow_t -= dt
	if _slow_t <= 0.0:
		_slow_t = .5; _slow(tp, cp)
	var S := SkyCycle.me
	var neon := S.neon if S else 0.0
	var night := S != null and S.night
	var held: bool = A._held() and A._pin == ""
	var rain: float = A.rain; var fog: float = A.fog; var cloud: float = A.cloud
	# how much of each shows (0..1)
	var amt := {
		"rain": rain, "splash": rain,
		"steam": 0.0 if _steam_n == 0 else clampf(.3 + .5 * neon + .5 * rain + .3 * fog, 0.0, 1.0),
		"spray": clampf((tp.x - (CityMap.SEA_X - 40.0)) / 20.0, 0.0, 1.0) * (.45 + .55 * float(A.gust)),
		"moths": (1.0 if night and _moth_n > 0 else 0.0) * (1.0 - rain),
		"motes": (1.0 - neon) * (1.0 - cloud) * (1.0 - fog) * (0.0 if CityMap.region_of(tp.x, tp.z) == "sea" else 1.0),
		"litter": clampf(.35 + .4 * float(A.gust), 0.0, 1.0) * (1.0 - fog * .5) * (1.0 - rain),
	}
	if held: for k in amt: amt[k] = 0.0
	var day_tint := Color(1, 1, 1).lerp(Color(.5, .55, .7), neon)
	var tints := {"rain": day_tint.lightened(.15), "splash": day_tint, "steam": Color(.88, .9, .94).lerp(Color(.5, .55, .68), neon),
		"spray": Color(1, 1, 1).lerp(Color(.55, .62, .78), neon), "moths": Color(1, 1, 1), "motes": Color(1, 1, 1, .9),
		"litter": Color(1, 1, 1).lerp(Color(.42, .46, .62), neon)}
	for id in fields:
		var f: Dictionary = fields[id]
		var a: float = amt[id]
		var mi: MultiMeshInstance3D = f["mi"]
		mi.visible = a > .01
		if not mi.visible: continue
		var m: ShaderMaterial = f["mat"]
		m.set_shader_parameter("amt", a)
		m.set_shader_parameter("tm", _tm)
		m.set_shader_parameter("drift", _drift)
		m.set_shader_parameter("wind", w)
		m.set_shader_parameter("gust", A.gust)
		m.set_shader_parameter("gy", _gy)
		m.set_shader_parameter("tint", tints[id])
		m.set_shader_parameter("cam", tp if id in ["splash", "litter"] else cp)
	# puddles
	var wet: float = 0.0 if held else A.wet
	puddle.visible = wet > .02 and _puddle_n > 0
	if puddle.visible:
		_pmat.set_shader_parameter("amt", wet)
		var sky := Color(.66, .72, .8).lerp(Color(.2, .24, .4), neon)
		if S and S.env: sky = S.env.fog_light_color.lightened(.25)
		_pmat.set_shader_parameter("sky", sky)
		_pmat.set_shader_parameter("neon", neon)

# her camera (the 3D is drawn in main's SubViewport; Props is not inside it)
func _cam() -> Camera3D:
	var c = A.torii.get("cam") if A.torii else null
	if c is Camera3D and is_instance_valid(c): return c
	return A.torii.get_viewport().get_camera_3d() if A.torii and A.torii.is_inside_tree() else null

# twice a second: the quality share, the ground under her, the emitters near her
func _slow(tp: Vector3, cp: Vector3) -> void:
	var k: float = [1.0, .7, .45][clampi(SaveBridge.get_i("gView"), 0, 2)] * (.75 if SaveBridge.get_i("gGfx") == 0 else 1.0) * Props.detail
	if absf(k - _k) > .01:
		_k = k
		for id in fields:
			var f: Dictionary = fields[id]
			var mm: MultiMesh = (f["mi"] as MultiMeshInstance3D).multimesh
			# emitter fields keep a multiple of their emitters so every grate / lamp keeps its share
			var per := 8 if id in ["steam", "spray"] else (6 if id == "moths" else 1)
			mm.visible_instance_count = maxi(per, int(f["n"] * k) / per * per)
	_gy = CityMap.ground_y(tp.x, tp.z)
	var here := Vector2(tp.x, tp.z)
	var moved := here.distance_to(_here) > 4.0
	if moved: _here = here
	# steam: the 8 nearest grates / manholes
	var near := []
	var c0 := Props.cell_of(tp.x, tp.z)
	for dx in [-1, 0, 1]: for dz in [-1, 0, 1]:
		var c := Vector2i(c0.x + dx, c0.y + dz)
		var spots: Dictionary = _spots_of(c)
		for e in spots["steam"]:
			var d := Vector2(e.x, e.z).distance_to(here)
			if d < 38.0: near.append([d, e])
	near.sort_custom(func(a, b): return a[0] < b[0])
	var em := PackedVector4Array(); em.resize(8)
	_steam_n = mini(8, near.size())
	for i in 8: em[i] = near[i % _steam_n][1] if _steam_n > 0 else Vector4(0, -100, 0, 0)
	(fields["steam"]["mat"] as ShaderMaterial).set_shader_parameter("em", em)
	# spray: 8 spots along the shore round her z
	var sx := CityMap.SEA_X + .5
	var se := PackedVector4Array(); se.resize(8)
	for i in 8:
		var z := snappedf(tp.z, 4.0) + (i - 3.5) * 6.0 + sin(i * 1.7) * 2.0
		se[i] = Vector4(sx + float(i % 3) * .8, .05, z, .7 + .3 * float(i % 2))
	(fields["spray"]["mat"] as ShaderMaterial).set_shader_parameter("em", se)
	# moths: the 6 nearest lamp heads
	var lamps := []
	for lp in CityMap.lamp_posts:
		var d: float = lp.distance_to(here)
		if d < 40.0: lamps.append([d, lp])
	lamps.sort_custom(func(a, b): return a[0] < b[0])
	_moth_n = mini(6, lamps.size())
	var lm := PackedVector4Array(); lm.resize(8)
	for i in 8:
		if _moth_n == 0 or i >= 6: lm[i] = Vector4(0, -100, 0, 0); continue
		var lp: Vector2 = lamps[i % _moth_n][1]
		lm[i] = Vector4(lp.x, CityMap.terrain_y(lp.x, lp.y) + 4.1, lp.y, 1.0 if i < _moth_n else 0.0)
	(fields["moths"]["mat"] as ShaderMaterial).set_shader_parameter("em", lm)
	# puddles: the nearest spots
	if moved:
		var pl := []
		for dx in [-1, 0, 1]: for dz in [-1, 0, 1]:
			for p in _spots_of(Vector2i(c0.x + dx, c0.y + dz))["puddle"]:
				var d := Vector2(p.x, p.z).distance_to(here)
				if d < 34.0: pl.append([d, p])
		pl.sort_custom(func(a, b): return a[0] < b[0])
		var mm := puddle.multimesh
		_puddle_n = mini(mm.instance_count, pl.size())
		for i in _puddle_n:
			var p: Vector3 = pl[i][1]
			var r := CityMap.roll(p.x, p.z, "atmosphere_puddle_s")
			var s := 1.1 + r * 1.9
			var b := Basis(Vector3.UP, r * 9.0).scaled(Vector3(s, 1.0, s * (.6 + .4 * fposmod(r * 7.0, 1.0))))
			mm.set_instance_transform(i, Transform3D(b, p))
			var neonish := [Color(.3, .35, .55, .25), Color(.85, .35, .7, .35), Color(.3, .75, .85, .35)]
			mm.set_instance_color(i, neonish[int(r * 31.0) % 3])
		mm.visible_instance_count = _puddle_n

# a cell's steam vents and puddle spots, once (the same every launch: CityMap.roll)
func _spots_of(c: Vector2i) -> Dictionary:
	if _cells.has(c): return _cells[c]
	var rect := Props.cell_rect(c)
	var steam := []
	for g in preload("res://scripts/kinds/70_atmosphere.gd").grate_spots(rect):
		var p: Vector2 = Vector2(g["pos"].x, g["pos"].z) if g["pos"] is Vector3 else g["pos"]
		steam.append(Vector4(p.x, CityMap.ground_y(p.x, p.y) + .05, p.y, .7 + .3 * CityMap.roll(p.x, p.y, "atmosphere_steam_k")))
	if Props.kinds.has("manhole"):
		for g in (Props.kinds["manhole"]["place"] as Callable).call(rect, null, c):
			if int(g.get("v", 0)) != 0: continue
			var p: Vector2 = Vector2(g["pos"].x, g["pos"].z) if g["pos"] is Vector3 else g["pos"]
			if CityMap.roll(p.x, p.y, "atmosphere_manhole_steam") < .5 and CityMap.region_of(p.x, p.y) in ["downtown", "park"]:
				steam.append(Vector4(p.x, CityMap.ground_y(p.x, p.y) + .03, p.y, .5 + .3 * CityMap.roll(p.x, p.y, "atmosphere_steam_k")))
	var pud := []
	var x := rect.position.x + 1.5
	while x < rect.end.x:
		var z := rect.position.y + 1.5
		while z < rect.end.y:
			if CityMap.roll(x, z, "atmosphere_puddle") < .05:
				var s := CityMap.surface(x, z)
				if s in [CityMap.ROAD, CityMap.SIDEWALK, CityMap.APRON, CityMap.PLAZA, CityMap.PARK]:
					pud.append(Vector3(x, CityMap.ground_y(x, z) + .03, z))
			z += 3.0
		x += 3.0
	_cells[c] = {"steam": steam, "puddle": pud}
	if _cells.size() > 60: _cells.erase(_cells.keys()[0])
	return _cells[c]

func info() -> String:
	var on := []
	for id in fields:
		if (fields[id]["mi"] as MultiMeshInstance3D).visible: on.append("%s:%d" % [id, (fields[id]["mi"] as MultiMeshInstance3D).multimesh.visible_instance_count])
	if puddle.visible: on.append("puddle:%d" % _puddle_n)
	return "FX " + (",".join(on) if not on.is_empty() else "-") + " steam_src %d moth_lamps %d cam %s" % [_steam_n, _moth_n, _cam() != null]
