# REAL WEATHER (11.0 HAVA): Sacramento's weather right now drives the city's sky.
#   - Open-Meteo (free, no key). The ONLY thing sent is the city's coordinates (38.58, -121.49). Fetched with
#     HTTPRequest on its own thread, so the game never waits; every 30 min again. Cached as torii_weather.json next
#     to the save (SaveBridge.file_dir): a fresh start uses the last answer straight away.
#   - Offline / failed / older than 3 h / switched off (save gRealWx false, PAUSE → OPTIONS) → live() is false and
#     Atmosphere's made-up weather carries on as before, silently.
#   - What it maps (map()): WMO weather_code → state clear | rain | fog + strengths (cloud, rain, fog), storm (thunder),
#     wind (km/h), temperature (°C, shown ALWAYS as "11°C / 52°F"), today's sunrise / sunset (sky_hour() bends her
#     clock so the sky's dawn and dusk land on the real ones; only when her computer is on Sacramento's time zone).
#   - Torii's reactions (_react): now and then, when it's cold / hot / raining / foggy, one short line over her head
#     (+ rubbing her arms or fanning herself when she stands still). First one after 3-5 min, then 8-14 min apart,
#     never in a fight, a quiz, a menu, a cutscene or on the title.
# Dev: --weathercheck=FILE feeds every canned case of FILE (assets/dev/weather_cases.json) through map() and the
#   reaction picker, prints WEATHERCHECK lines + bad=N, quits. --weatherfile=FILE#case plays as if that case were
#   live (no network). Headless runs never touch the network.
class_name RealWeather
extends Node

static var me: RealWeather

const URL := "https://api.open-meteo.com/v1/forecast?latitude=38.58&longitude=-121.49&current=temperature_2m,apparent_temperature,weather_code,cloud_cover,wind_speed_10m,precipitation,is_day&daily=sunrise,sunset&timezone=America%2FLos_Angeles&forecast_days=1"
const CACHE := "torii_weather.json"
const EVERY := 1800.0          # seconds between fetches
const STALE := 3 * 3600        # older than this: not real any more

var raw := {}                  # the last Open-Meteo answer
var got_at := 0                # unix time of it
var cur := {}                  # map(raw)
var _http: HTTPRequest
var _wait := 2.0               # first fetch 2 s after the city is up
var _busy := false
var _fixture := false
var _react_t := 0.0
var _react_wait := 0.0
var _last_kind := ""
var _tipped := false
var _rng := RandomNumberGenerator.new()

static func on() -> bool: return SaveBridge.data.get("gRealWx", true) != false
static func toggle() -> void:
	SaveBridge.data["gRealWx"] = not on(); SaveBridge.write()
	if me: me._wait = 0.5
static func label() -> String: return "🌦 REAL WEATHER: " + ("ON" if on() else "OFF")
# real weather is steering the sky right now
static func live() -> bool:
	return me != null and is_instance_valid(me) and on() and not me.cur.is_empty() and (me._fixture or int(Time.get_unix_time_from_system()) - me.got_at < STALE)

static func c_f(c: float) -> String: return "%d°C / %d°F" % [roundi(c), roundi(c * 9.0 / 5.0 + 32.0)]

func _ready() -> void:
	me = self; name = "RealWeather"
	_rng.randomize()
	_react_wait = _rng.randf_range(180.0, 300.0)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--weathercheck="): set_process(false); _check.call_deferred(a.substr(15)); return
		if a.begins_with("--weatherfile="): _load_fixture(a.substr(14))
		if a == "--wxreact": _react_wait = 1.0; _tipped = true          # dev: her reaction right away (shots)
	if not _fixture: _load_cache()
	_http = HTTPRequest.new(); _http.use_threads = true; _http.timeout = 12.0
	add_child(_http)
	_http.request_completed.connect(_done)

func _exit_tree() -> void:
	if me == self: me = null

func _net_ok() -> bool:
	if _fixture or not on() or DisplayServer.get_name() == "headless": return false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--weather=") or a.begins_with("--hour=") or a == "--nonet": return false
	return true

func _process(dt: float) -> void:
	_wait -= dt
	if _wait <= 0.0:
		_wait = EVERY
		if _net_ok() and not _busy and int(Time.get_unix_time_from_system()) - got_at > EVERY - 60:
			_busy = _http.request(URL) == OK
	_react(dt)

func _done(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	_busy = false
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_wait = 300.0; return                         # offline: try again in 5 min, the made-up weather carries on
	var d = JSON.parse_string(body.get_string_from_utf8())
	if not (d is Dictionary) or not (d.get("current") is Dictionary): _wait = 300.0; return
	raw = d; got_at = int(Time.get_unix_time_from_system()); cur = map(raw)
	var f := FileAccess.open(SaveBridge.file_dir.path_join(CACHE), FileAccess.WRITE)
	if f: f.store_string(JSON.stringify({"t": got_at, "raw": raw})); f.close()

func _load_cache() -> void:
	var p := SaveBridge.file_dir.path_join(CACHE)
	if not FileAccess.file_exists(p): return
	var d = JSON.parse_string(FileAccess.get_file_as_string(p))
	if d is Dictionary and d.get("raw") is Dictionary:
		raw = d["raw"]; got_at = int(d.get("t", 0)); cur = map(raw)

func _load_fixture(arg: String) -> void:
	var parts := arg.split("#")
	var all = JSON.parse_string(FileAccess.get_file_as_string(parts[0]))
	if not (all is Array): return
	for c in all:
		if parts.size() < 2 or str(c.get("name")) == parts[1]:
			raw = c["data"]; cur = map(raw); _fixture = true; got_at = int(Time.get_unix_time_from_system()); return

# ---------------------------------------------------------------- the mapping
static func _hm(s: String) -> float:                  # "2026-12-14T07:12" → 7.2
	var t := s.get_slice("T", 1)
	return float(t.get_slice(":", 0)) + float(t.get_slice(":", 1)) / 60.0

static func map(d: Dictionary) -> Dictionary:
	var c: Dictionary = d.get("current", {})
	var code := int(c.get("weather_code", 0))
	var temp := float(c.get("temperature_2m", 18.0))
	var feel := float(c.get("apparent_temperature", temp))
	var cc := float(c.get("cloud_cover", 0.0)) / 100.0
	var wind := float(c.get("wind_speed_10m", 8.0))           # km/h
	var day := int(c.get("is_day", 1)) == 1
	var m := {"code": code, "temp": temp, "feel": feel, "wind": wind, "day": day, "state": "clear", "cloud": cc,
		"rain": 0.0, "fog": 0.0, "storm": false}
	var tr := "açık"; var en := "clear"; var ic := "☀️" if day else "🌙"
	if code == 1: tr = "az bulutlu"; en = "a few clouds"; ic = "🌤" if day else "🌙"; m["cloud"] = maxf(cc, .2)
	elif code == 2: tr = "parçalı bulutlu"; en = "partly cloudy"; ic = "⛅"; m["cloud"] = maxf(cc, .45)
	elif code == 3: tr = "kapalı"; en = "overcast"; ic = "☁️"; m["cloud"] = maxf(cc, .8)
	elif code in [45, 48]: tr = "sisli"; en = "foggy"; ic = "🌫"; m["state"] = "fog"; m["fog"] = 1.0; m["cloud"] = maxf(cc, .35)
	elif code >= 51 and code <= 57: tr = "çiseliyor"; en = "drizzling"; ic = "🌦"; m["state"] = "rain"; m["rain"] = .45; m["cloud"] = 1.0; m["fog"] = .2
	elif code in [61, 63, 80, 81]: tr = "yağmurlu"; en = "rainy"; ic = "🌧"; m["state"] = "rain"; m["rain"] = .75 if code in [61, 80] else 1.0; m["cloud"] = 1.0; m["fog"] = .15
	elif code in [65, 82]: tr = "sağanak"; en = "pouring"; ic = "🌧"; m["state"] = "rain"; m["rain"] = 1.0; m["cloud"] = 1.0; m["fog"] = .25
	elif code in [66, 67]: tr = "dondurucu yağmur"; en = "freezing rain"; ic = "🌧"; m["state"] = "rain"; m["rain"] = .8; m["cloud"] = 1.0; m["fog"] = .2
	elif (code >= 71 and code <= 77) or code in [85, 86]: tr = "karlı"; en = "snowing"; ic = "🌨"; m["state"] = "rain"; m["rain"] = .5; m["cloud"] = 1.0; m["fog"] = .3
	elif code >= 95: tr = "gök gürültülü fırtına"; en = "thunderstorm"; ic = "⛈"; m["state"] = "rain"; m["rain"] = 1.0; m["cloud"] = 1.0; m["fog"] = .2; m["storm"] = true
	if wind >= 30.0: tr += ", rüzgârlı"; en += ", windy"; ic += "💨"
	m["tr"] = tr; m["en"] = en; m["ic"] = ic
	var dl: Dictionary = d.get("daily", {})
	if dl.get("sunrise") is Array and not (dl["sunrise"] as Array).is_empty() and dl.get("sunset") is Array and not (dl["sunset"] as Array).is_empty():
		m["date"] = str(dl["sunrise"][0]).get_slice("T", 0)
		m["rise"] = _hm(str(dl["sunrise"][0])); m["set"] = _hm(str(dl["sunset"][0]))
	m["utc_off"] = int(d.get("utc_offset_seconds", -28800))
	m["react"] = react_kind(m)
	return m

# what Torii may say about it ("" = nothing): by how it FEELS outside
static func react_kind(m: Dictionary) -> String:
	if m.is_empty(): return ""
	var f := float(m.get("feel", 18.0))
	if f <= 3.0: return "freezing"
	if f < 10.0: return "cold"
	if f >= 30.0: return "hot"
	if str(m.get("state")) == "rain": return "rain"
	if str(m.get("state")) == "fog": return "fog"
	return ""

# the HUD line (under the clock): "🌧 yağmurlu · rainy · 11°C / 52°F" (the temperature never breaks over two lines)
func hud_line() -> String:
	if not live() or not cur.has("ic"): return ""
	return "%s [color=#bfb0dd]%s · %s ·[/color] [b][color=#ffd66b]%s[/color][/b]" % [cur["ic"], cur["tr"], cur["en"], c_f(float(cur["temp"])).replace(" ", "\u00a0")]

# her clock → the hour the sky shows: the real sunrise lands on the sky's 6:00 sunrise, the real sunset on its 19:20
const SKY_RISE := 6.0
const SKY_SET := 19.3
func sky_hour(c: float) -> float:
	if not live() or not cur.has("rise"): return c
	var today := Time.get_date_string_from_system()
	if str(cur.get("date", "")) != today: return c
	var tz: Dictionary = Time.get_time_zone_from_system()
	if absi(int(tz.get("bias", 0)) * 60 - int(cur.get("utc_off", 0))) > 60: return c      # her computer isn't on Sacramento time
	var r := float(cur["rise"]); var s := float(cur["set"])
	if not (r > 3.0 and r < 9.5 and s > 15.5 and s < 21.5): return c
	if c < r: return c / r * SKY_RISE
	if c < s: return SKY_RISE + (c - r) / (s - r) * (SKY_SET - SKY_RISE)
	return SKY_SET + (c - s) / (24.0 - s) * (24.0 - SKY_SET)

# ---------------------------------------------------------------- Torii's little reactions
const LINES := {
	"freezing": [["Hava buz gibi!", "it's freezing out"], ["Brr… donuyorum.", "I'm freezing"]],
	"cold": [["Brr… hava soğuk.", "it's cold"], ["Üşüyorum…", "I'm cold"], ["Ellerim buz gibi.", "my hands are ice"]],
	"hot": [["Çok sıcak…", "so hot"], ["Of, terledim.", "ugh, I'm sweaty"], ["Bir dondurma olsa…", "I could use an ice cream"]],
	"rain": [["Islandım…", "I'm soaked"], ["Şemsiyem nerede?", "where's my umbrella?"]],
	"fog": [["Hiçbir şey görünmüyor.", "can't see a thing"], ["Ne kadar sisli…", "so foggy"]],
}

func _react(dt: float) -> void:
	var t: Node3D = Props.me.torii if Props.me else null
	if t == null or not is_instance_valid(t) or Sehir.me == null: return
	if not Sehir.me._calm(): return                    # menus, quizzes, lessons, cutscenes, title, fast bike: the clock waits
	if not _tipped and live() and not Sehir.me._fight():
		_tipped = true
		if not Tips.seen("realwx"): Tips.tip("realwx")
	_react_wait -= dt
	if _react_wait > 0.0: return
	var cb = t.get("combat")
	if Sehir.me._fight() or (cb != null and str(cb.get("state")) != ""): _react_wait = 20.0; return
	var k := react_kind(cur) if live() else ""
	if k == "" and Atmosphere.me:                     # the made-up weather can still get a word out of her
		if Atmosphere.raining(): k = "rain"
		elif Atmosphere.foggy(): k = "fog"
	if k == "": _react_wait = 60.0; return
	if k == _last_kind and _rng.randf() < .5: _react_wait = 120.0; return      # not the same moan twice in a row
	_last_kind = k
	_react_wait = _rng.randf_range(480.0, 840.0)
	var l: Array = LINES[k][_rng.randi() % (LINES[k] as Array).size()]
	if Fx.me: Fx.me.label(t.global_position + Vector3(0, 3.2, 0), "%s\n(%s)" % [l[0], l[1]], Color("cfe8ff") if k in ["cold", "freezing", "rain", "fog"] else Color("ffd6a0"), 3.2, true)
	var pose = t.get("pose")
	if pose and pose.has_method("weather_gesture"):
		pose.weather_gesture("cold" if k in ["cold", "freezing", "rain"] else ("hot" if k == "hot" else ""))

# ---------------------------------------------------------------- --weathercheck
func _check(file: String) -> void:
	var bad := 0
	var all = JSON.parse_string(FileAccess.get_file_as_string(file))
	if not (all is Array) or (all as Array).is_empty(): print("WEATHERCHECK BAD no cases in ", file); bad += 1; all = []
	for c in all:
		var m := map(c["data"])
		var ex: Dictionary = c.get("expect", {})
		var line := "WEATHERCHECK %-10s code %2d → %-5s rain %.2f fog %.2f cloud %.2f storm %s | %s %s · %s · %s | sun %s-%s | react %s" % [
			c["name"], m["code"], m["state"], m["rain"], m["fog"], m["cloud"], m["storm"], m["ic"], m["tr"], m["en"], c_f(float(m["temp"])),
			"%.2f" % float(m.get("rise", -1)), "%.2f" % float(m.get("set", -1)), m["react"]]
		print(line)
		for k in ex:
			if str(m.get(k)) != str(ex[k]): bad += 1; print("WEATHERCHECK BAD %s %s = %s, want %s" % [c["name"], k, m.get(k), ex[k]])
		if not c_f(float(m["temp"])).contains("°C / ") or not c_f(float(m["temp"])).ends_with("°F"): bad += 1; print("WEATHERCHECK BAD temp format")
		if m["tr"] == m["en"]: bad += 1; print("WEATHERCHECK BAD tr == en ", c["name"])
	# conversions + the sky clock with a made-up sunrise 7:00 / sunset 17:00
	for p in [[0.0, "32°F"], [11.0, "52°F"], [-4.0, "25°F"], [37.0, "99°F"]]:
		if not c_f(p[0]).ends_with(p[1]): bad += 1; print("WEATHERCHECK BAD c_f ", p, " got ", c_f(p[0]))
	_fixture = true; cur = {"rise": 7.0, "set": 17.0, "date": Time.get_date_string_from_system(), "state": "clear", "temp": 10.0, "feel": 10.0,
		"utc_off": int(Time.get_time_zone_from_system().get("bias", 0)) * 60}
	for p in [[7.0, SKY_RISE], [17.0, SKY_SET], [12.0, SKY_RISE + 5.0 / 10.0 * (SKY_SET - SKY_RISE)], [0.0, 0.0], [23.99, 23.99]]:
		var h := sky_hour(p[0])
		if absf(h - float(p[1])) > .02: bad += 1; print("WEATHERCHECK BAD sky_hour ", p, " got ", h)
	for k in LINES:
		for l in LINES[k]:
			if str(l[0]) == str(l[1]): bad += 1; print("WEATHERCHECK BAD line repeats ", l)
	print("WEATHERCHECK sky_hour 7→%.2f 12→%.2f 17→%.2f · lines %d kinds · bad=%d" % [sky_hour(7.0), sky_hour(12.0), sky_hour(17.0), LINES.size(), bad])
	_fixture = false; cur = {}
	get_tree().quit()
