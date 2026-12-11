# The city's life (8.3): a little flock of birds on the ground (pigeons, gulls, crows), ONE draw call while they peck.
# They scatter and flap up when Torii runs, rolls or rides through, circle while she's close, then glide back down.
# Spawned by the 60_life_animals kinds (Props "spawn"); the meshes come from LifeLook, cached on the LifeHub.
extends Node3D

const HUB := preload("res://scripts/life/life_hub.gd")
const LOOK := preload("res://scripts/life/life_look.gd")

var sp := "pigeon"
var count := 6
var spread := 1.6
var _b: Array = []              # per bird: {home, p, yaw, m (0 ground / 1 flying / 2 landing), t, v, ph}
var _mm_g: MultiMeshInstance3D
var _mm_f: MultiMeshInstance3D
var _tick := 0.0
var _t := 0.0
var _flap := 0
var _voice_cd := 4.0
var _flying := 0

# sp: "pigeon" / "gull" / "crow"; seed: from the placement (the same flock every launch)
func setup(species: String, n: int, rad: float, seed: int) -> void:
	sp = species; count = n; spread = rad
	var r := RandomNumberGenerator.new(); r.seed = seed
	for i in count:
		var a := r.randf() * TAU; var d := sqrt(r.randf()) * spread
		var h := Vector3(cos(a) * d, 0, sin(a) * d)
		_b.append({"home": h, "p": h, "yaw": r.randf() * TAU, "m": 0, "t": 0.0, "v": Vector3.ZERO, "ph": r.randf() * TAU, "c": 0.0})
	_voice_cd = r.randf_range(3.0, 9.0)

func _ready() -> void:
	var M: Array = _meshes()
	if M.is_empty(): return
	_mm_g = _mmi(M[0], count); _mm_f = _mmi(M[1], count)
	_mm_f.multimesh.visible_instance_count = 0; _mm_f.visible = false
	_draw_all()

func _meshes() -> Array:
	var h = HUB.get_hub()
	if h == null: return LOOK.bird_meshes(sp)
	if not h.cache.has("bird_" + sp): h.cache["bird_" + sp] = LOOK.bird_meshes(sp)
	return h.cache["bird_" + sp]

func _mmi(mesh: Mesh, n: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh; mm.instance_count = n
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

func _process(dt: float) -> void:
	if _mm_g == null: return
	var h = HUB.me
	if h == null or h.torii == null: return
	_t += dt
	var her: Vector3 = to_local(h.her)
	var d2 := Vector2(her.x, her.z).length()
	if d2 > 60.0 and _flying == 0: return                      # far away: they just sit there
	# scare: she runs / rolls / rides close, or a fight breaks out next to them
	var scare_r := 7.5 if h.speed > 9.0 else 5.0
	if d2 < scare_r and (h.rushing() or not h.calm()):
		_scatter(her)
	elif d2 < 1.6:
		_scatter(her)                                          # she walked right into them
	# voices: a coo / a gull's cry / a caw now and then when she's near
	_voice_cd -= dt
	if _voice_cd <= 0.0:
		_voice_cd = randf_range(6.0, 13.0)
		if d2 < 22.0:
			match sp:
				"pigeon": HUB.sound("coo", global_position, -14.0)
				"gull": HUB.sound("gull", global_position + Vector3(0, 1, 0), -12.0)
				"crow": HUB.sound("caw", global_position + Vector3(0, 1, 0), -13.0)
	_tick -= dt
	if _flying == 0 and _tick > 0.0: return
	_tick = .07 if d2 < 30.0 else .2                         # ~14 Hz close, 5 Hz further out
	var step: float = maxf(dt, .07 if _flying > 0 else _tick)
	_flying = 0
	var near := d2 < 10.0
	for b in _b:
		match int(b["m"]):
			0:                                                 # pecking about
				b["ph"] = float(b["ph"]) + step * (1.0 + randf() * 1.5)
				if randf() < .02:                              # a little hop and a turn
					b["yaw"] = float(b["yaw"]) + randf_range(-1.2, 1.2)
					var hp: Vector3 = b["p"] + Vector3(sin(b["yaw"]), 0, cos(b["yaw"])) * .12
					if Vector2(hp.x, hp.z).length() < spread + .4: b["p"] = hp
			1:                                                 # flying: out and up, then round in a wide circle
				_flying += 1
				b["t"] = float(b["t"]) + step
				var v: Vector3 = b["v"]
				if float(b["t"]) < 1.6:
					v.y = maxf(.8, v.y - 2.2 * step)
					b["p"] = b["p"] + v * step
				else:
					b["c"] = float(b["c"]) + step * .55
					var R := 6.5 + float(b["ph"]) * .3
					var tgt := Vector3(cos(b["c"]) * R, 5.5 + sin(float(b["ph"]) + _t) * .6 + (2.0 if sp == "gull" else 0.0), sin(b["c"]) * R)
					var to := tgt - (b["p"] as Vector3)
					b["p"] = b["p"] + to.limit_length(5.0 * step)
					b["yaw"] = atan2(-sin(b["c"]), cos(b["c"]))
					if float(b["t"]) > 5.0 and not near and h.calm(): b["m"] = 2; b["t"] = 0.0
			2:                                                 # gliding back to its spot
				_flying += 1
				b["t"] = float(b["t"]) + step
				var to: Vector3 = (b["home"] as Vector3) - (b["p"] as Vector3)
				if to.length() < .15:
					b["p"] = b["home"]; b["m"] = 0
				else:
					b["p"] = b["p"] + to.limit_length(maxf(1.2, to.length() * 1.2) * step)
					b["yaw"] = atan2(to.x, to.z)
				if near and h.rushing(): b["m"] = 1; b["t"] = 1.6
	_flap += 1
	_draw_all()

func _scatter(her: Vector3) -> void:
	var any := false
	for b in _b:
		if int(b["m"]) == 1: continue
		var away: Vector3 = (b["p"] as Vector3) - her; away.y = 0
		if away.length() < .01: away = Vector3(1, 0, 0)
		away = away.normalized().rotated(Vector3.UP, randf_range(-.6, .6))
		b["v"] = away * randf_range(2.5, 4.0) + Vector3(0, randf_range(3.0, 4.5), 0)
		b["yaw"] = atan2(away.x, away.z); b["m"] = 1; b["t"] = 0.0
		b["c"] = atan2((b["p"] as Vector3).z, (b["p"] as Vector3).x)
		any = true
	if any:
		HUB.sound("flap", global_position + Vector3(0, .5, 0), -8.0)
		if sp == "gull": HUB.sound("gull", global_position + Vector3(0, 1.5, 0), -10.0, 1.08)
		elif sp == "crow": HUB.sound("caw", global_position + Vector3(0, 1.5, 0), -10.0)
		_flying = count

func _draw_all() -> void:
	var g := 0; var f := 0
	var M: Array = _meshes()
	var up := (_flap / 2) % 2 == 0
	_mm_f.multimesh.mesh = M[1] if up else M[2]
	for b in _b:
		var p: Vector3 = b["p"]
		if int(b["m"]) == 0:
			var peck := maxf(0.0, sin(float(b["ph"]) * 3.0)) * .35
			var xf := Transform3D(Basis(Vector3.UP, float(b["yaw"])) * Basis(Vector3.RIGHT, peck), p)
			_mm_g.multimesh.set_instance_transform(g, xf); g += 1
		else:
			var bank := Basis(Vector3.BACK, .35 if int(b["m"]) == 1 and float(b["t"]) > 1.6 else 0.0)
			_mm_f.multimesh.set_instance_transform(f, Transform3D(Basis(Vector3.UP, float(b["yaw"])) * bank, p + Vector3(0, .12, 0))); f += 1
	_mm_g.multimesh.visible_instance_count = g; _mm_g.visible = g > 0
	_mm_f.multimesh.visible_instance_count = f; _mm_f.visible = f > 0
