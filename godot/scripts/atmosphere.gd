# ATMOSPHERE (8.3, builder 70_): the air of Neo Antalya. Made by scripts/kinds/70_atmosphere.gd as a child of Props.
#   - WEATHER that comes and goes on its own: clear most of the time, now and then rain (clouds roll in first, the
#     sky goes grey and a bit darker, then PS1 rain streaks, splashes, shiny puddles that dry slowly, walkers hurry),
#     now and then thick fog rolling in (Silent Hill), and on some clear nights a sky full of stars. Never on the
#     intro / title / the dawn mission (it snaps back to clear there). Nothing is saved: every session starts clear.
#   - the sky through SkyCycle's weather hook (wx_fog / wx_grey / wx_dim / wx_stars in sky.gd): fog density stays
#     SkyCycle's (its day / night grading and Quality's VIEW floor stay as they are), the weather only adds to it.
#   - NEON FLICKER: now and then one glowing thing stutters for a second after dark: the beach clubs' signs (on top of
#     Ambient's pulse, after it, never instead of it), the kit's lit text signs (Kit "night" text materials), a block of
#     lit windows, and anything another builder hands to Atmosphere.neon(material).
#   - WORDS: the weather teaches its Turkish through Sehir (yağmur, bulut, sis, güneş, yıldız, gece, ıslak, rüzgâr,
#     buhar, gece kelebeği, yaprak, dalga), paced by Sehir, plus one short line on the HUD when the weather turns.
#   - Bus "weather" {state, rain, fog, wet, stars} whenever it turns (cats / people of other builders can shelter);
#     static helpers Atmosphere.raining(), Atmosphere.foggy(), Atmosphere.wetness().
# Children: atmosphere_fx.gd (everything you see move in the air), atmosphere_sound.gd (the ambient beds).
# Dev: --weather=rain|fog|stars|clear pins the weather at full strength from the first frame; --atmosinfo prints
# ATMOS lines (after 6 s: what's shown, costs).
class_name Atmosphere
extends Node

const FX := preload("res://scripts/atmosphere_fx.gd")
const SND := preload("res://scripts/atmosphere_sound.gd")
const RW := preload("res://scripts/real_weather.gd")

static var me: Atmosphere

var torii: Node3D
var world: Node3D
var fx: Node
var snd: Node
var state := "clear"           # clear | rain | fog
var stars := false             # this clear night is a starry one (rare)
var rain := 0.0                # 0..1 drops falling now
var fog := 0.0                 # 0..1 the fog
var cloud := 0.0               # 0..1 overcast: the sky greyer and darker
var wet := 0.0                 # 0..1 the streets (puddles); dries slowly after the rain
var star_k := 0.0              # 0..1 the starry night
var wind := Vector2(1.2, .4)   # the breeze, m/s (leaves, paper, rain slant, steam)
var gust := 0.0                # 0..1 right now
var storm := false             # 11.0: thunder and lightning (real thunderstorms, or --weather=storm)
var real := false              # 11.0: Sacramento's real weather is steering this right now (RealWeather.live())
var _flash: ColorRect          # the lightning flash over the picture
var _flash_k := 0.0
var _bolt_t := 6.0
var _thunder_t := -1.0
var since := 0.0               # seconds in this state
var _left := 0.0               # seconds of this state left
var _pin := ""
var _info := false
var _info_t := 6.0
var _wa := .3                  # wind angle
var _t := 0.0
var _sky_sent := [-1.0, -1.0, -1.0, -1.0]
var _sky_t := 0.0
var _night_was := false
var _held_was := true
var max_us := 0                # dev: the slowest frame of this node (+ fx + sound)
var _words_t := 3.0
var _want: Array = []          # [[id, id_if_known, until _t], ...]
var _said := {}                # once-per-turn flags
var _toast_t := -999.0
var _ev_sent := ""
var _shelter_t := 0.0
var _neon_extra: Array = []    # materials other builders asked to flicker
var _flick := {}               # the one thing flickering now: {kind, ref, t, dur, base}
var _flick_wait := 8.0
var _rng := RandomNumberGenerator.new()   # its own dice: the game's global ones stay as they were

static func raining() -> bool: return me != null and is_instance_valid(me) and me.rain > .35
static func foggy() -> bool: return me != null and is_instance_valid(me) and me.fog > .4
static func wetness() -> float: return me.wet if me != null and is_instance_valid(me) else 0.0
# another builder's glowing material (StandardMaterial3D with emission, or an unlit see-through one) joins the flicker
static func neon(m: Material) -> void:
	if me != null and is_instance_valid(me) and m is BaseMaterial3D and not me._neon_extra.has(m): me._neon_extra.append(m)

func _ready() -> void:
	me = self; name = "Atmosphere"
	_rng.randomize()
	process_priority = 50                        # after Ambient: the club-sign flicker dims what Ambient just set
	torii = Props.me.torii if Props.me else null
	world = Props.me.world if Props.me else null
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--weather="): _pin = a.substr(10)
		elif a == "--atmosinfo": _info = true
	_left = _rng.randf_range(240.0, 420.0)            # a calm start: the normal city first
	if _pin != "": _set_wx(_pin, true)
	fx = FX.new(); fx.name = "AtmosphereFx"; add_child(fx)
	snd = SND.new(); snd.name = "AtmosphereSound"; add_child(snd)
	add_child(RW.new())

func _exit_tree() -> void:
	_end_flicker()
	if SkyCycle.me:                               # a reload builds a fresh sky; this keeps a quitting one honest
		for k in ["wx_fog", "wx_grey", "wx_dim", "wx_stars"]: SkyCycle.me.set(k, 0.0)
	_neon_extra.clear()
	if me == self: me = null

# ---------------------------------------------------------------- the weather
func _set_wx(s: String, snap := false) -> void:
	if s == "storm": state = "rain"; storm = true
	elif s == "stars": state = "clear"; stars = true
	else: state = s if s in ["clear", "rain", "fog"] else "clear"
	since = 0.0; _said.clear()
	match state:
		"rain": _left = _rng.randf_range(150.0, 330.0)
		"fog": _left = _rng.randf_range(180.0, 360.0)
		_: _left = _rng.randf_range(420.0, 900.0)
	if snap:
		rain = 1.0 if state == "rain" else 0.0; cloud = 1.0 if state == "rain" else (.35 if state == "fog" else 0.0)
		fog = 1.0 if state == "fog" else (.15 if state == "rain" else 0.0); wet = 1.0 if state == "rain" else 0.0
		star_k = 1.0 if stars else 0.0

# what comes next: mostly clear; fog likes the night and the dawn hours
func _next() -> void:
	if state != "clear": _set_wx("clear"); _roll_stars(); return
	var h := SkyCycle.me.hour if SkyCycle.me else 12.0
	var nightish := h < 7.5 or h > 20.0
	var r := _rng.randf()
	if r < .34: _set_wx("rain")
	elif r < .34 + (.4 if nightish else .26): _set_wx("fog")
	else: _set_wx("clear"); _roll_stars()

func _roll_stars() -> void: stars = _rng.randf() < .3

# the intro, the title, the dawn mission: always clear, at once
func _held() -> bool:
	if is_instance_valid(Intro.me): return true
	if Menus.me and Menus.me.title_up: return true
	return SkyCycle.me != null and SkyCycle.me.dawn_target > 0.0

func _process(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	_t += dt
	if torii == null or not is_instance_valid(torii):
		torii = Props.me.torii if Props.me else null
		world = Props.me.world if Props.me else null
		if torii == null or not is_instance_valid(torii): return
	dt = minf(dt, .1)
	var held := _held() and _pin == ""
	var was_real := real
	real = _pin == "" and not held and RealWeather.live()
	var R: Dictionary = RealWeather.me.cur if real else {}
	if real:
		if state != str(R["state"]): _set_wx(str(R["state"]))
		storm = bool(R["storm"]); _left = 999.0
		if not was_real and _t < 4.0:                   # the game just started: it already IS raining / foggy, no slow roll-in
			cloud = float(R["cloud"]); rain = float(R["rain"]); fog = float(R["fog"]); wet = 1.0 if rain > .3 else 0.0
	elif was_real: storm = false; _left = _rng.randf_range(240.0, 420.0)     # switched off / went stale: the made-up weather again
	if held:
		if not _held_was: _set_wx("clear", true); stars = false
		rain = 0.0; fog = 0.0; cloud = 0.0; wet = 0.0; star_k = 0.0
		_left = maxf(_left, _rng.randf_range(240.0, 420.0))
	elif not (Overlay.any() or Cutscene.busy()):
		since += dt
		if _pin == "":
			_left -= dt
			if _left <= 0.0: _next()
	_held_was = held
	var night := SkyCycle.me != null and SkyCycle.me.night
	if night and not _night_was and state == "clear" and _pin == "": _roll_stars()
	_night_was = night
	# targets: rain comes behind its clouds; fog rolls in slowly
	var cloud_t := 1.0 if state == "rain" else (.35 if state == "fog" else 0.0)
	var rain_t := 1.0 if state == "rain" and cloud > .7 else 0.0
	var fog_t := 1.0 if state == "fog" else (.15 if state == "rain" else 0.0)
	if real:                                            # 11.0: the real sky's strengths (a clear sky still greys a bit with its clouds)
		cloud_t = float(R["cloud"]) if state != "clear" else float(R["cloud"]) * .55
		rain_t = float(R["rain"]) if cloud > .7 else 0.0
		fog_t = float(R["fog"])
	var star_t := 1.0 if stars and night and state == "clear" and cloud < (.12 if real else .05) else 0.0
	if not held and _pin == "":
		cloud = move_toward(cloud, cloud_t, dt / 30.0)
		rain = move_toward(rain, rain_t, dt / (22.0 if rain_t > rain else 14.0))
		fog = move_toward(fog, fog_t, dt / 45.0)
		star_k = move_toward(star_k, star_t, dt / 20.0)
		wet = clampf(wet + (dt / 25.0 if rain > .3 else -dt / 110.0), 0.0, 1.0)
	elif _pin == "stars": star_k = 1.0 if night else 0.0
	# the breeze: a slowly turning direction, gusts now and then; stronger in the rain and by the sea
	_wa += dt * .02 * sin(_t * .05)
	gust = clampf(.45 + .55 * sin(_t * .37) * sin(_t * .13 + 1.0) + .25 * sin(_t * 1.7) * sin(_t * .9), 0.0, 1.0)
	var strength := 1.1 + 1.6 * rain - .8 * fog
	if real: strength = clampf(.5 + float(R["wind"]) / 3.6 * .45 + rain - .5 * fog, .3, 5.0)       # her km/h, softened
	if torii.global_position.x > 88.0: strength += 1.4
	wind = Vector2(cos(_wa), sin(_wa)) * strength
	_push_sky(dt)
	_lightning(dt, held)
	_flicker(dt, night)
	_shelter(dt)
	_words(dt, night)
	_event()
	if _info:
		_info_t -= dt
		if _info_t <= 0.0: _info_t = 1e9; print(info())
	max_us = maxi(max_us, Time.get_ticks_usec() - t0)

# ---------------------------------------------------------------- the sky hook (sky.gd: wx_*; SkyCycle does the rest)
func _push_sky(dt: float) -> void:
	var S := SkyCycle.me
	if S == null: return
	var k := S.neon
	var f := fog * lerpf(.034, .028, k) + cloud * .006 + rain * .006 - star_k * .008
	var v := [f, maxf(fog * .9, cloud * .7), cloud * .5 + fog * .2, star_k]
	_sky_t -= dt
	var moved := false
	for i in 4: moved = moved or absf(float(v[i]) - float(_sky_sent[i])) > (.0004 if i == 0 else .01)
	if not moved or (_sky_t > 0.0 and _sky_sent[0] >= 0.0): return
	_sky_t = .25; _sky_sent = v
	S.set("wx_fog", v[0]); S.set("wx_grey", v[1]); S.set("wx_dim", v[2]); S.set("wx_stars", v[3])
	S._tick(true)

# ---------------------------------------------------------------- neon flicker
func _flicker(dt: float, night: bool) -> void:
	if not _flick.is_empty():
		_flick["t"] = float(_flick["t"]) + dt
		var t: float = _flick["t"]
		if t >= float(_flick["dur"]) or not night: _end_flicker(); return
		# a broken tube: on / off in a stutter, mostly off in the middle
		var step := floori(t * 17.0)
		var on := fposmod(sin(float(step) * 12.9898 + float(_flick["seed"])) * 43758.5453, 1.0) > (.55 if t > .2 and t < float(_flick["dur"]) - .2 else .3)
		_apply_flick(.12 if not on else 1.0)
		return
	if not night: return
	_flick_wait -= dt
	if _flick_wait > 0.0: return
	_flick_wait = _rng.randf_range(5.0, 13.0)
	var pool := []
	if Ambient.me and is_instance_valid(Ambient.me):
		for i in Ambient.me._signs.size():
			var at: Vector3 = Ambient.CLUBS[i] if i < Ambient.CLUBS.size() else Vector3.ZERO
			if at.distance_to(torii.global_position) < 90.0: pool.append(["club", Ambient.me._signs[i]])
	for key in Kit._text_mats:
		var m = Kit._text_mats[key]
		if m is BaseMaterial3D and (m as BaseMaterial3D).has_meta("night"): pool.append(["kit", m])
	for m in _neon_extra:
		if is_instance_valid(m): pool.append(["extra", m])
	if SkyCycle.me and not SkyCycle.me._win_mats.is_empty() and _rng.randf() < .25:
		var wm = SkyCycle.me._win_mats[_rng.randi() % SkyCycle.me._win_mats.size()]
		if not (wm as Object).has_meta("facade_replaced"): pool.append(["win", wm])   # Surfaces swapped it out: not drawn
	if pool.is_empty(): return
	var p: Array = pool[_rng.randi() % pool.size()]
	var m: BaseMaterial3D = p[1]
	var base := m.emission_energy_multiplier if m.emission_enabled else m.albedo_color.a
	_flick = {"kind": p[0], "ref": m, "t": 0.0, "dur": _rng.randf_range(.5, 1.4), "base": base, "seed": _rng.randf() * 100.0}

func _apply_flick(f: float) -> void:
	var m = _flick.get("ref")
	if not (m is BaseMaterial3D) or not is_instance_valid(m): _flick.clear(); return
	var b := m as BaseMaterial3D
	match str(_flick["kind"]):
		"club": b.albedo_color.a *= f                                  # Ambient just set its pulse this frame: dim it
		"kit": b.emission_energy_multiplier = (Kit.NIGHT_GLOW if Kit.night else 0.0) * f
		"win": b.emission_energy_multiplier = (SkyCycle.me.neon if SkyCycle.me else 1.0) * f
		_:
			if b.emission_enabled: b.emission_energy_multiplier = float(_flick["base"]) * f
			else: b.albedo_color.a = float(_flick["base"]) * f

func _end_flicker() -> void:
	if _flick.is_empty(): return
	var m = _flick.get("ref")
	if m is BaseMaterial3D and is_instance_valid(m):
		var b := m as BaseMaterial3D
		match str(_flick["kind"]):
			"club": pass                                               # Ambient writes it again next frame
			"kit": b.emission_energy_multiplier = Kit.NIGHT_GLOW if Kit.night else 0.0
			"win": b.emission_energy_multiplier = SkyCycle.me.neon if SkyCycle.me else 1.0
			_:
				if b.emission_enabled: b.emission_energy_multiplier = float(_flick["base"])
				else: b.albedo_color.a = float(_flick["base"])
	_flick.clear()

# ---------------------------------------------------------------- 11.0 thunderstorms: a white flash, then the rumble
func _lightning(dt: float, held: bool) -> void:
	if _flash_k > 0.0 or (storm and not held and rain > .6):
		if _flash == null:
			var cl := CanvasLayer.new(); cl.layer = 1; add_child(cl)
			_flash = ColorRect.new(); _flash.color = Color(.93, .96, 1.0, 0.0); _flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_flash.set_anchors_preset(Control.PRESET_FULL_RECT); cl.add_child(_flash)
	if storm and not held and rain > .6 and not (Overlay.any() or Cutscene.busy()):
		_bolt_t -= dt
		if _bolt_t <= 0.0:
			_bolt_t = _rng.randf_range(9.0, 26.0); _flash_k = 1.0; _thunder_t = _rng.randf_range(.6, 2.6)
	if _thunder_t > 0.0:
		_thunder_t -= dt
		if _thunder_t <= 0.0: Audio.sfx("thunder", null, .9, _rng.randf_range(.8, 1.1))
	if _flash:
		_flash_k = maxf(0.0, _flash_k - dt * 3.2)
		var a := _flash_k * (.58 if fmod(_flash_k, .34) > .12 else .2)        # a double flicker as it fades (11.0.1: brighter, it read as haze)
		_flash.color.a = a; _flash.visible = a > .005

# 11.0.1: a bolt right now (dev shots: --stormflash), thunder after
func flash_now() -> void:
	_flash_k = 1.0; _thunder_t = .8; _bolt_t = _rng.randf_range(9.0, 26.0)
	_lightning(0.0, true)

# ---------------------------------------------------------------- people hurry in the rain
func _shelter(dt: float) -> void:
	_shelter_t -= dt
	if _shelter_t > 0.0: return
	_shelter_t = 1.0
	var k := 1.0 + .85 * rain
	for n in Npc.all:
		if not is_instance_valid(n) or str(n.mode) != "walk" or not (n.walk is Dictionary) or not n.walk.has("sp"): continue
		if not n.has_meta("atmo_sp"): n.set_meta("atmo_sp", float(n.walk["sp"]))
		n.walk["sp"] = float(n.get_meta("atmo_sp")) * k

# ---------------------------------------------------------------- Bus "weather" for other builders
func _event() -> void:
	var tag := "%s|%d|%d|%d|%d" % [state, int(rain > .35), int(fog > .4), int(wet > .3), int(star_k > .5)]
	if tag == _ev_sent: return
	_ev_sent = tag
	Bus.emit_ev("weather", {"state": state, "rain": rain, "fog": fog, "wet": wet, "stars": star_k > .5})

# ---------------------------------------------------------------- the city's weather words (Sehir paces them)
func want(id: String, alt := "", sec := 180.0) -> void:
	for w in _want: if w[0] == id: return
	_want.append([id, alt, _t + sec])

func _once(key: String) -> bool:
	if _said.has(key): return false
	_said[key] = true; return true

func _words(dt: float, night: bool) -> void:
	# the turns of the weather, once each
	if state == "rain" and cloud > .55 and rain < .1 and _once("clouds"): _line("hava_bulut"); want("bulut", "bulutlu")
	if rain > .5 and _once("rain"): _line("hava_yagmur"); want("yagmur", "yagmurlu")
	if fog > .5 and _once("fog"): _line("hava_sis"); want("sis", "sisli")
	if star_k > .6 and _once("stars"): _line("hava_yildiz"); want("yildiz", "gece")
	if state == "clear" and wet > .5 and rain < .05 and _once("after"):
		if not night: _line("hava_acik"); want("gunes", "gunesli")
		want("islak", "", 240.0)
	if wind.length() > 2.3 and torii.global_position.x > 95.0 and _once("wind"): want("ruzgar", "ruzgarli")
	_words_t -= dt
	if _words_t > 0.0 or _want.is_empty() or Sehir.me == null: return
	_words_t = 4.0
	var w: Array = _want[0]
	if _t > float(w[2]): _want.pop_front(); return
	var id: String = w[0]
	if Sehir.knows(id) or not Sehir.has(id):
		if str(w[1]) != "" and Sehir.has(str(w[1])) and not Sehir.knows(str(w[1])): w[0] = w[1]; w[1] = ""
		else: _want.pop_front()
		return
	if Sehir.teach(id, torii): _want.pop_front()

# one short line on the HUD (sehir.json lines.<who>), at most one a minute, never in a fight / menu / lesson
func _line(who: String) -> void:
	if _pin != "" or _t - _toast_t < 60.0 or Sehir.me == null or not Sehir.me._calm() or Sehir.me._fight(): return
	var l: Array = Sehir.line(who)
	if l.size() < 2 or Lessons.me == null or Lessons.me.hud == null: return
	_toast_t = _t
	var e := {"hava_yagmur": "🌧", "hava_bulut": "☁️", "hava_sis": "🌫", "hava_yildiz": "✨", "hava_acik": "☀️"}
	Lessons.me.hud.toast("%s [b]%s[/b] [i](%s)[/i]" % [e.get(who, "🌤"), l[0], l[1]], 6.0)

# ---------------------------------------------------------------- dev
func info() -> String:
	var s := "ATMOS state %s stars %s storm %s real %s rain %.2f fog %.2f cloud %.2f wet %.2f wind %.1f slowest %.2f ms" % [state, stars, storm, real, rain, fog, cloud, wet, wind.length(), max_us / 1000.0]
	if fx and fx.has_method("info"): s += " | " + fx.info()
	if snd and snd.has_method("info"): s += " | " + snd.info()
	return s
