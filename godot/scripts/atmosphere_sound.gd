# ATMOSPHERE SOUND (8.3, builder 70_): the city's ambient beds, quiet, under the music. A child of Atmosphere.
# Synthesised like the rest of Audio (no sound files): a worker thread renders seven short seamless loops once,
#   waves  gulls  birds  traffic  chatter  rain  wind
# and each plays on its own looping player on the SFX bus (so her SFX volume slider covers them). Twice a second the
# mix follows where she is: waves + gulls at the beach, birds in the parks (by day), a soft traffic hum downtown,
# café chatter near the çay gardens / cafés / lokantas (40_shops' shopfronts), the bazaar and Old Soul's terrace,
# rain when it rains, a breeze by the sea and in the gusts. Silent on the intro / title / (and low in menus / cutscenes).
extends Node

const SR := 22050
const LOW := 11025
# loudest each bed gets (dB, on the SFX bus): the music sits around -22 dB, these stay under it
const TOP := {"waves": -23.0, "gulls": -28.0, "birds": -30.0, "traffic": -31.0, "chatter": -31.0, "rain": -24.0, "wind": -31.0}
const CAFES := ["cay_bahcesi", "kafe", "lokanta", "kahvehane"]
const PLACES := [Vector3(-140, 60, 26.0), Vector3(-20, -51, 18.0)]          # bazaar, Old Soul's terrace: x, z, reach

var A: Atmosphere
var _p := {}                     # bed -> AudioStreamPlayer
var _w := {}                     # bed -> 0..1 wanted
var _v := {}                     # bed -> 0..1 now
var _task := -1
var _out := {}                   # bed -> AudioStreamWAV (filled by the thread)
var _mx := Mutex.new()
var _t := 0.0
var _cafes := {}                 # cell -> [Vector2]

func _ready() -> void:
	A = get_parent()
	for k in TOP:
		var p := AudioStreamPlayer.new(); p.name = "atmosphere_" + k; p.bus = "SFX"; p.volume_db = -80.0
		add_child(p); _p[k] = p; _w[k] = 0.0; _v[k] = 0.0
	_task = WorkerThreadPool.add_task(_render, false, "atmosphere sound")

func _exit_tree() -> void:
	_hush()

# main._quit hushes Audio before the engine goes; a player still playing at teardown leaks its playback
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST: _hush()

func _hush() -> void:
	set_process(false)
	if _task >= 0: WorkerThreadPool.wait_for_task_completion(_task); _task = -1
	for k in _p:
		var p: AudioStreamPlayer = _p[k]
		if is_instance_valid(p): p.stop(); p.stream = null
	_mx.lock(); _out.clear(); _mx.unlock()

# ------------------------------------------------------------------ the mix
func _process(dt: float) -> void:
	dt = minf(dt, .1)
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task); _task = -1
		_mx.lock()
		for k in _out:
			_p[k].stream = _out[k]; _p[k].play()
		_out.clear()
		_mx.unlock()
	_t -= dt
	if _t <= 0.0:
		_t = .5; _aim()
	for k in _p:
		var p: AudioStreamPlayer = _p[k]
		_v[k] = move_toward(_v[k], _w[k], dt / 2.5)
		p.volume_db = linear_to_db(maxf(.0001, _v[k])) + float(TOP[k])
		p.stream_paused = _v[k] <= .002

func _aim() -> void:
	var t: Node3D = A.torii
	for k in _w: _w[k] = 0.0
	if t == null or not is_instance_valid(t) or Audio.me == null or Audio.me.mode != "world" or A._held(): return
	var x := t.global_position.x; var z := t.global_position.z
	var neon := SkyCycle.me.neon if SkyCycle.me else 0.0
	var rain: float = A.rain
	var reg := CityMap.region_of(x, z)
	var beach := clampf((x - 85.0) / 22.0, 0.0, 1.0)
	var park := 0.0
	for s in CityMap.SPECIAL:
		if s[4] == CityMap.PARK: park = maxf(park, clampf(1.0 - (Vector2(x - s[0], z - s[1]).length() - 12.0) / 20.0, 0.0, 1.0))
	var town := (1.0 if reg in ["downtown", "riverside", "westbank"] else (.4 if reg == "suburbs" else 0.0)) * (1.0 - beach) * (1.0 - park * .6)
	var cafe := 0.0
	for c in _cafes_near(x, z):
		cafe = maxf(cafe, clampf(1.0 - ((c as Vector2).distance_to(Vector2(x, z)) - 3.0) / 12.0, 0.0, 1.0))
	for pl in PLACES: cafe = maxf(cafe, clampf(1.0 - (Vector2(x - pl.x, z - pl.y).length() - 6.0) / pl.z, 0.0, 1.0))
	_w["waves"] = beach * (1.0 + .3 * float(A.gust)) * .85
	_w["gulls"] = beach * (1.0 - .75 * neon) * (1.0 - rain)
	_w["birds"] = park * (1.0 - neon) * (1.0 - rain * .8)
	_w["traffic"] = town * (1.0 - .45 * neon)
	_w["chatter"] = cafe * (1.0 - .5 * rain) * (1.0 - .55 * maxf(0.0, neon - .5) * 2.0)
	_w["rain"] = rain
	_w["wind"] = clampf(float(A.gust) * (beach * .8 + float(A.fog) * .4 + rain * .3), 0.0, 1.0)
	if Overlay.any() or Cutscene.busy():
		for k in _w: _w[k] *= .35

func _cafes_near(x: float, z: float) -> Array:
	var out := []
	if not Props.kinds.has("dressing_shop"): return out
	var c0 := Props.cell_of(x, z)
	for dx in [-1, 0, 1]: for dz in [-1, 0, 1]:
		var c := Vector2i(c0.x + dx, c0.y + dz)
		if not _cafes.has(c):
			var l := []
			for a in (Props.kinds["dressing_shop"]["place"] as Callable).call(Props.cell_rect(c), null, c):
				if a.has("read") and str(a["read"][0]) in CAFES:
					l.append(Vector2(a["pos"].x, a["pos"].z) if a["pos"] is Vector3 else a["pos"])
			_cafes[c] = l
			if _cafes.size() > 40: _cafes.erase(_cafes.keys()[0])
		out.append_array(_cafes[c])
	return out

func info() -> String:
	var s := []
	for k in _v: if _v[k] > .02 or _w[k] > .02: s.append("%s %.2f>%.2f" % [k, _v[k], _w[k]])
	return "SND " + (", ".join(s) if not s.is_empty() else "-") + (" (rendering)" if _task >= 0 else "")

# ------------------------------------------------------------------ the synth (worker thread)
func _render() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 7083
	var got := {
		"waves": _wav(_waves(rng), LOW), "rain": _wav(_rain(rng), LOW), "traffic": _wav(_traffic(rng), LOW),
		"wind": _wav(_wind(rng), LOW), "chatter": _wav(_chatter(rng), LOW),
		"gulls": _wav(_gulls(rng), SR), "birds": _wav(_birds(rng), SR)}
	_mx.lock(); _out = got; _mx.unlock()

static func _wav(f: PackedFloat32Array, rate: int) -> AudioStreamWAV:
	# seamless: the last .3 s fade into the first
	var n := f.size(); var x := int(rate * .3)
	for i in x:
		var k := float(i) / x
		f[i] = f[i] * k + f[n - x + i] * (1.0 - k)
	n -= x
	var peak := .0001
	for i in n: peak = maxf(peak, absf(f[i]))
	var g := .5 / peak
	var b := PackedByteArray(); b.resize(n * 2)
	for i in n: b.encode_s16(i * 2, int(clampf(f[i] * g, -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = rate; w.stereo = false
	w.data = b; w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_begin = 0; w.loop_end = n
	return w

static func _waves(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := LOW * 12; var f := PackedFloat32Array(); f.resize(n)
	var a := 0.0; var b := 0.0
	for i in n:
		var t := float(i) / LOW
		var e1 := pow(.5 + .5 * sin(TAU * t / 6.0 - 1.6), 3.0)            # a wave every 6 s
		var e2 := pow(.5 + .5 * sin(TAU * t / 4.0 + .7), 4.0) * .4         # a smaller one between
		var r := rng.randf() * 2.0 - 1.0
		a += (r - a) * .06; b += (r - b) * .35                           # low rumble + the wash hiss
		f[i] = a * (.35 + e1 * 1.4 + e2) + (b - a) * (e1 * .5 + e2 * .3)
	return f

static func _rain(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := LOW * 6; var f := PackedFloat32Array(); f.resize(n)
	var a := 0.0; var lo := 0.0; var drop := 0.0; var df := 0.0; var ph := 0.0
	for i in n:
		var r := rng.randf() * 2.0 - 1.0
		a += (r - a) * .5; lo += (a - lo) * .08
		if rng.randf() < .0025: drop = .5 + rng.randf() * .4; df = 1800.0 + rng.randf() * 1800.0
		drop *= .993; ph += df / LOW
		f[i] = (a - lo) * .55 + lo * .25 + sin(ph * TAU) * drop * .25
	return f

static func _traffic(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := LOW * 8; var f := PackedFloat32Array(); f.resize(n)
	var a := 0.0; var b := 0.0
	for i in n:
		var t := float(i) / LOW
		var r := rng.randf() * 2.0 - 1.0
		a += (r - a) * .02; b += (a - b) * .1                          # brown rumble
		var pass_ := pow(.5 + .5 * sin(TAU * t / 4.0), 6.0) + pow(.5 + .5 * sin(TAU * t / 8.0 + 2.0), 8.0) * .7
		var hum := sin(TAU * 55.0 * t) * .25 + sin(TAU * 82.5 * t + sin(t * TAU / 8.0)) * .15
		f[i] = b * 3.0 * (.6 + pass_) + hum * (.3 + .3 * pass_)
	return f

static func _wind(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := LOW * 8; var f := PackedFloat32Array(); f.resize(n)
	var a := 0.0; var b := 0.0
	for i in n:
		var t := float(i) / LOW
		var r := rng.randf() * 2.0 - 1.0
		var k := .03 + .05 * (.5 + .5 * sin(TAU * t / 8.0 * 2.0))     # the howl moves a little
		a += (r - a) * k; b += (a - b) * k
		f[i] = (a - b) * (.4 + .6 * pow(.5 + .5 * sin(TAU * t / 8.0 + 1.0), 2.0))
	return f

# voices: a soft pulse at a speaking pitch, cut into syllables, through a vowel-ish low-pass; plus tea glasses clinking
static func _chatter(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := LOW * 8; var f := PackedFloat32Array(); f.resize(n)
	for v in 4:
		var pitch := 120.0 + rng.randf() * 110.0
		var ph := 0.0; var lp := 0.0; var env := 0.0
		var syl := 0.0; var on := 0.0; var cut := .3
		var talk := rng.randf() < .5
		for i in n:
			syl -= 1.0 / LOW
			if syl <= 0.0:
				syl = .09 + rng.randf() * .16
				if rng.randf() < .04: talk = not talk
				on = (1.0 if talk and rng.randf() < .85 else 0.0); cut = .08 + rng.randf() * .25
			env += (on - env) * .004
			ph += pitch * (1.0 + .08 * sin(float(i) / LOW * 3.0 + v)) / LOW
			var s := 1.0 if fmod(ph, 1.0) < .3 else -.3
			lp += (s - lp) * cut
			f[i] += lp * env * .3
	for c in 5:                                                       # çay glasses and spoons
		var at := int(rng.randf() * (n - LOW)); var fr := 2600.0 + rng.randf() * 1500.0
		for j in int(LOW * .25):
			f[at + j] += sin(TAU * fr * j / LOW) * exp(-j / (LOW * .04)) * .18
	return f

static func _gulls(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := SR * 10; var f := PackedFloat32Array(); f.resize(n)
	for c in 3:
		var at := int((.5 + c * 3.1 + rng.randf()) * SR)
		var notes := 2 + rng.randi() % 3
		var base := 1100.0 + rng.randf() * 400.0
		for k in notes:
			var len_ := int(SR * (.22 + rng.randf() * .1)); var ph := 0.0
			for j in len_:
				var u := float(j) / len_
				var fr := base * (1.25 - .45 * u) * (1.0 + .02 * sin(j * .02))
				ph += fr / SR
				var e := sin(PI * u) * (1.0 - u * .4)
				var i := at + j
				if i < n: f[i] += (sin(TAU * ph) + .45 * sin(TAU * ph * 2.0) + .2 * sin(TAU * ph * 3.0)) * e * .3
			at += len_ + int(SR * (.06 + rng.randf() * .08))
	return f

static func _birds(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := SR * 8; var f := PackedFloat32Array(); f.resize(n)
	for c in 14:
		var at := int(rng.randf() * (n - SR))
		var reps := 1 + rng.randi() % 4
		var base := 2600.0 + rng.randf() * 1800.0
		var up := rng.randf() < .5
		var vol := .12 + rng.randf() * .14
		for k in reps:
			var len_ := int(SR * (.05 + rng.randf() * .07)); var ph := 0.0
			for j in len_:
				var u := float(j) / len_
				var fr := base * (1.0 + (.35 * u if up else .35 * (1.0 - u))) + 300.0 * sin(u * 40.0)
				ph += fr / SR
				var i := at + j
				if i < n: f[i] += sin(TAU * ph) * sin(PI * u) * vol
			at += len_ + int(SR * (.03 + rng.randf() * .05))
	return f
