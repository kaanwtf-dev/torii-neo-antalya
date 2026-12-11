# The city's life (8.3, kinds 60_life_*): the one small node every animal and street person leans on.
#   - her: where Torii is and how fast she moves (pigeons scatter when she runs or rides through)
#   - talk: speech bubbles (Fx.label) paced for the whole city: one every few seconds at most, never in a fight
#   - later: people are built a few per frame (instancing an NPC base is the slow part), so a cell never hitches
#   - sounds: the busker's saz loop, a purr, pigeon coos, wing claps, a gull cry and a crow's caw, synthesized once
#     with the game's own synth (Audio.Syn) on a worker thread and played on the SFX bus (her SFX volume)
# It is added under Props by the first life kind that registers and goes with the scene (nothing static outlives it:
# `me` is cleared in _exit_tree, the sounds live on the node).
extends Node

static var me: Node

var torii: Node3D
var her := Vector3.ZERO          # her position (updated every physics frame)
var speed := 0.0                 # ground speed, m/s (on foot or on the bike)
var _prev := Vector3.INF
var _talk_t := 0.0               # seconds since the last bubble anywhere
var _jobs: Array = []            # Callables waiting to build (a few per frame)
var _snd := {}                   # name -> AudioStreamWAV
var _task := -1
var _rendered := {}              # filled by the worker thread
var _p3: Array = []              # one-shot players
var _r3 := 0
var t := 0.0
var cache := {}                  # meshes built at run time (bird poses, held things): they go with the hub

const BUILD_US := 1200           # build budget per frame

# the hub, made on first use (from a kind's register(): Props.me exists then)
static func get_hub() -> Node:
	if me != null and is_instance_valid(me): return me
	if Props.me == null: return null
	var h = load("res://scripts/life/life_hub.gd").new()
	h.name = "LifeHub"
	me = h
	Props.me.add_child.call_deferred(h)
	return h

func _ready() -> void:
	if OS.get_environment("LIFEDBG") != "": get_tree().create_timer(4.0).timeout.connect(_dbg_dump)
	torii = Props.me.torii if Props.me else null
	for i in 4:
		var p := AudioStreamPlayer3D.new(); p.bus = "SFX"
		p.unit_size = 4.0; p.max_distance = 30.0; p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
		add_child(p); _p3.append(p)
	_task = WorkerThreadPool.add_task(_render_all, false, "life sounds")

func _exit_tree() -> void:
	if _task >= 0: WorkerThreadPool.wait_for_task_completion(_task); _task = -1
	if me == self: me = null
	_jobs.clear(); _snd.clear(); _rendered.clear(); cache.clear()

func _physics_process(dt: float) -> void:
	t += dt
	_talk_t += dt
	if torii == null or not is_instance_valid(torii):
		torii = Props.me.torii if Props.me else null
		return
	var p := torii.global_position
	if _prev != Vector3.INF and dt > 0.0:
		var v := Vector2(p.x - _prev.x, p.z - _prev.z).length() / dt
		speed = v if v < 60.0 else speed          # a teleport (checkpoint, travel) is not speed
	_prev = p; her = p

func _process(_dt: float) -> void:
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task); _task = -1
		_snd = _rendered.duplicate()
	if _jobs.is_empty(): return
	var t0 := Time.get_ticks_usec()
	while not _jobs.is_empty() and Time.get_ticks_usec() - t0 < BUILD_US:
		var c: Callable = _jobs.pop_front()
		if c.is_valid(): c.call()

# build this a little later (people: one per job)
static func later(c: Callable) -> void:
	var h = get_hub()
	if h: h._jobs.append(c)

# is she busy (a fight close by, a menu, a cutscene, dead): then the city keeps quiet
func calm() -> bool:
	if torii == null or Overlay.any() or Cutscene.busy(): return false
	if torii.get("dead") == true: return false
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Node3D and (e as Node3D).global_position.distance_squared_to(her) < 400.0: return false
	return true

# she's moving fast enough to scare birds (running, rolling, the bike)
func rushing() -> bool:
	return speed > 4.2 or torii.get("rolling") == true

# A speech bubble with a Sehir line ("Simit! Taze simit!\n(Simit! Fresh simit!)") over `at`. Paced for the whole
# city: at most one every `gap` seconds. Returns true if it was said.
static func talk(at: Vector3, who: String, col := Color("ffe9fb"), gap := 5.0) -> bool:
	var h = get_hub()
	if h == null or Fx.me == null or h._talk_t < gap or not h.calm(): return false
	var L := Sehir.line(who)
	if str(L[0]) == "": return false
	h._talk_t = 0.0
	Fx.me.label(at, "%s\n(%s)" % [L[0], L[1]], col, 3.4, true)
	return true

# a one-shot city sound at a spot (quiet; the SFX bus = her SFX volume)
static func sound(name: String, at: Vector3, vol_db := -6.0, pitch := 1.0) -> void:
	var h = get_hub()
	if h == null or not h._snd.has(name): return
	if h.her.distance_to(at) > 30.0: return
	var p: AudioStreamPlayer3D = h._p3[h._r3 % h._p3.size()]; h._r3 += 1
	p.stream = h._snd[name]; p.global_position = at; p.volume_db = vol_db; p.pitch_scale = pitch * randf_range(.94, 1.06); p.play()

static func wav(name: String) -> AudioStreamWAV:
	var h = get_hub()
	return h._snd.get(name) if h else null

# ---------------------------------------------------------------- the sounds (worker thread)
func _render_all() -> void:
	var out := {}
	out["saz"] = _saz()
	var s := Audio.Syn.new()
	# purr: a low buzz breathing in and out
	s.begin(1.3)
	for k in 26:
		var a := .05 + .04 * sin(k / 26.0 * TAU * 2.0)
		s.tone(27.0, .05, "sawtooth", a, k * .05)
		s.nz(.045, a * .5, 180.0, k * .05, 1)
	out["purr"] = s.to_wav(2.2)
	# a pigeon's coo: two soft rising-falling hoots
	s.begin(.75)
	s.tone(330, .22, "sine", .14, 0, 410); s.tone(410, .3, "sine", .12, .24, 300); s.tone(660, .2, "triangle", .02, .26, 600)
	out["coo"] = s.to_wav()
	# wings clapping on take-off
	s.begin(.5)
	for k in 6: s.nz(.05, .2 - k * .025, 900.0 + k * 60.0, k * .07, 0, .7)
	out["flap"] = s.to_wav()
	# a gull: "kyaaa-ka"
	s.begin(.8)
	s.tone(1250, .3, "sawtooth", .06, 0, 820); s.tone(1500, .26, "triangle", .07, 0, 980)
	s.tone(1150, .16, "sawtooth", .05, .38, 900); s.tone(1380, .14, "triangle", .06, .38, 1000)
	out["gull"] = s.to_wav()
	# a hooded crow's caw
	s.begin(.5)
	s.tone(420, .24, "sawtooth", .09, 0, 330); s.nz(.24, .06, 900.0, 0, 0, 1.5); s.tone(400, .18, "square", .03, .02, 320)
	out["caw"] = s.to_wav()
	# a dog's sleepy "wuff"
	s.begin(.4)
	s.nz(.12, .14, 600.0, 0, 0, 1.2); s.tone(190, .12, "square", .1, 0, 120)
	out["wuff"] = s.to_wav()
	_rendered = out

# A saz (bağlama) tune, 6.4 s loop: Hicaz on A (A Bb C# D E F G), a plucked saw through a closing lowpass with the
# drone string under it. Quiet and a little wobbly, like a man on a stool by the fountain.
func _saz() -> AudioStreamWAV:
	var s := Audio.Syn.new()
	var bar := 1.6
	s.begin(bar * 4, true)
	var A := 220.0
	var deg := {0: 1.0, 1: 16.0 / 15.0, 2: 5.0 / 4.0, 3: 4.0 / 3.0, 4: 3.0 / 2.0, 5: 8.0 / 5.0, 6: 16.0 / 9.0, 7: 2.0}
	# [step (eighth notes from the start), scale degree, octave]
	var tune := [[0, 4, 1], [1, 3, 1], [2, 2, 1], [3, 3, 1], [4, 4, 1], [6, 5, 1], [7, 4, 1],
		[8, 3, 1], [9, 2, 1], [10, 1, 1], [11, 2, 1], [12, 0, 1], [14, 0, 1],
		[16, 2, 1], [17, 3, 1], [18, 4, 1], [19, 5, 1], [20, 4, 1], [21, 3, 1], [22, 4, 1],
		[24, 3, 1], [25, 2, 1], [26, 1, 1], [27, 2, 1], [28, 0, 1], [30, 1, 1], [31, 0, 1]]
	var e := bar / 8.0
	for n in tune:
		var f: float = A * deg[n[1]] * float(n[2])
		var t0: float = n[0] * e
		s.pluck(t0, f, "sawtooth", .16, e * 2.4, 3400.0, 500.0, 1.4)
		s.pluck(t0, f * 2.0, "square", .03, e * 1.2, 2600.0, 700.0)
	for b in 8:                                   # the drone: low A on every half bar, softly
		s.pluck(b * bar * .5, A * .5, "sawtooth", .07, bar * .5, 900.0, 300.0)
	return s.to_wav(1.0, 0, s.n)

# The placements another kind KEPT in this cell (after keep-clear, the real-city test and overlaps). A batched look-alike
# kind (the cat you see) returns exactly these, so it lands under its interactive twin (the spot you press E on):
# the twin is registered first with the same reach, so its plan is always made before the look-alike's.
static func paired(kind: String, cell: Vector2i) -> Array:
	if Props.me == null: return []
	var C = Props.me._cells.get(cell)
	var i := Props.order.find(kind)
	if C == null or i < 0 or i >= (C["plans"] as Array).size(): return []
	var out := []
	for q in C["plans"][i]:
		var a: Dictionary = (q as Dictionary).duplicate()
		a.erase("read"); a["pos"] = a["at"]
		out.append(a)
	return out

func _dbg_dump() -> void:
	print("LIFEPOS dump ", get_tree().root.find_children("*", "", true, false).size())
	for n in get_tree().root.find_children("*", "", true, false):
		if n.has_meta("kit_prop") and str(n.get_meta("kit_prop")).begins_with("life_"):
			var p: Vector3 = n.global_position
			print("LIFEPOS %s %s %.1f %.1f" % [n.get_meta("kit_prop"), n.get("role") if n.get("role") != null else "", p.x, p.z])
