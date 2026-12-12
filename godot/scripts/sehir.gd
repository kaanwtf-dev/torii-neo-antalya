# ŞEHİR (8.3, "şehir" = city): the city's Turkish. Every sign, shop name, street name, bus stop, vendor cry and
# street line the living city shows comes from res://assets/lessons/sehir.json through this class, so the whole city
# speaks real Turkish and teaches it. Builders: read godot/TURKCE.md first.
#
#   Sehir.w("firin")                  -> {id, tr, en, e, u, a, say?, sign?, where, ex: [tr, en]}   ({} if unknown)
#   Sehir.sign("dur")                 -> "DUR"   (a word's sign text, a shop kind's sign word, else the word in capitals)
#   Sehir.shop_name(rng, "eczane")    -> {kind, id, sign, name, en, extra: [...]}   (kind "" = any shop)
#   Sehir.street_name(key, "sokak")   -> "Lale Sokak"   (key = any int / Vector2i / String: the same key, the same name)
#   Sehir.street_at(x, z)             -> {name, sign, kind, line} of the grid street nearest (x, z)
#   Sehir.stop(rng)                   -> {name, en, sign, routes: ["KL08  Konyaaltı – Lara", ...]}
#   Sehir.line("simitci", rng)        -> ["Simit! Taze simit!", "Simit! Fresh simit!"]   (favours her unit)
#   Sehir.teach("marti", at)          -> true if she got the word card just now (paced, see below)
#   Sehir.spot(at, "firin", "DENİZ FIRINI")    a sign she can read: "📖 E · OKU" shows when she stands at it
#   Sehir.spot(at, "marti", "", "meet")        a thing that teaches its word when she walks past it (paced)
#   Sehir.shop_names("firin")         -> ["DENİZ FIRINI", ...]   (variant v of a kit sign kind = shop_names(k)[v])
#   Kit kinds: a placement with "read": [id, text] (or [id, text, "meet"]) becomes a spot when Props keeps it (props.gd)
#   Sehir.upper("lale eczanesi")      -> "LALE ECZANESİ"   (Turkish capitals: i -> İ, ı -> I; never String.to_upper())
#
# teach() goes through the course's own Lessons.teach(): the word joins her "words" (the HUD's WORDS counter), is
# spoken, gives 3 XP, counts towards the vocab quiz every 4 new words, and comes back in quizzes (city words are added
# to the course's WORDS with t = 0 at setup, so their wrong answers are other city words; mix() puts one into every
# unit revision). The pace: nothing in the first FIRST s, then at most one new city word every GAP s, never while a
# box / call / cutscene / lesson / quiz is up or a monster is within CALM_R m, never a word she already knows, and
# words above her unit only now and then (GAP_HARD, HARD_P). Reading a sign with E is her own choice: no GAP wait.
# Nothing new is saved: what she learned is her "words" list, which signs she read is just "does she know it".
# Dev: --sehircheck (headless data check, prints SEHIRCHECK), --sehirtest=DIR (windowed walk-through + screenshots).
class_name Sehir
extends Node

const PATH := "res://assets/lessons/sehir.json"
const GAP := 75.0              # s between two city words she didn't ask for
const GAP_HARD := 240.0        # ... and between two that are above her unit
const HARD_P := .35            # a word above her unit, when it may come at all, comes this often
const FIRST := 40.0            # a quiet start after loading
const READ_R := 3.0            # she reads a sign from this close (metres, on the ground)
const MEET_R := 7.0            # a "meet" spot teaches within this
const FAR_R := 14.0            # teach(id, at) with `at` further than this from her does nothing
const CALM_R := 20.0           # no new words with a monster this close
const CELL := 10.0             # spot grid
const WHERE := ["sign", "card", "shout", "talk", "graffiti"]

static var me: Sehir
static var D := {}             # sehir.json
static var _ids := {}          # id -> word entry
static var _spots := {}        # Vector2i -> Array of {p, n, id, text, how, k}
static var _keys := {}         # spot key -> true (registering twice is fine)
static var _owned := {}        # owner (a Props cell key) -> [[grid cell, spot], ...]: dropped together with the cell
static var _warned := {}
static var dev := false

var torii: Node3D
var hud: Hud
var _t := 0.0                  # seconds since setup
var _last := -1e9              # _t of the last city word
var _last_hard := -1e9         # _t of the last one above her unit
var _tick := 0.0
var _prompt: Label3D
var _cur := {}                 # the spot the 📖 prompt stands on
var _done := {}                # spot keys that are finished this session (read, met, or she knew the word)
var dev_log: Array = []        # [id, "" = taught | why not]

# ---------------------------------------------------------------- the data
static func data() -> Dictionary:
	if D.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if not (d is Dictionary):
			push_error("Sehir: %s did not parse" % PATH)
			d = {"words": [], "shops": {}, "streets": {}, "lines": {}, "broken": true}
		D = d
		_ids.clear()
		for e in D.get("words", []):
			if e is Dictionary and str(e.get("id", "")) != "" and str(e.get("tr", "")) != "" and str(e.get("en", "")) != "":
				_ids[str(e["id"])] = e
	return D

static func _warn(what: String) -> void:
	if _warned.has(what): return
	_warned[what] = true; push_warning("Sehir: " + what)

static func w(id: String) -> Dictionary:
	data()
	if _ids.has(id): return _ids[id]
	_warn("no word '%s' in sehir.json" % id)
	return {}

# 8.9: the entry whose Turkish is tr (the save stores the Turkish, not the id); {} if none
static func by_tr(tr: String) -> Dictionary:
	data()
	for e in _ids.values(): if str((e as Dictionary).get("tr", "")) == tr: return e
	return {}

static func has(id: String) -> bool:
	data(); return _ids.has(id)

# Turkish capitals and small letters (Godot's to_upper() makes i -> I, which is wrong in Turkish)
static func upper(s: String) -> String: return s.replace("i", "İ").replace("ı", "I").to_upper()
static func lower(s: String) -> String: return s.replace("I", "ı").replace("İ", "i").to_lower()

# (inside this file call it Sehir.sign(): a bare sign() is GDScript's number sign)
static func sign(id: String) -> String:
	data()
	var e: Dictionary = _ids.get(id, {})
	if str(e.get("sign", "")) != "": return str(e["sign"])
	var s: Dictionary = (D.get("shops", {}) as Dictionary).get(id, {})
	if str(s.get("sign", "")) != "": return str(s["sign"])
	if not e.is_empty(): return upper(str(e["tr"]))
	_warn("no sign for '%s'" % id)
	return upper(id)

# r: a RandomNumberGenerator (the kit's cell rng), an int (a fixed pick), anything else (hashed), or null (random)
static func _ri(r, n: int) -> int:
	if n <= 0: return 0
	if r is RandomNumberGenerator: return (r as RandomNumberGenerator).randi() % n
	if r is int: return posmod(r, n)
	if r == null: return randi() % n
	return posmod(hash(r), n)

static func _rf(r) -> float:
	if r is RandomNumberGenerator: return (r as RandomNumberGenerator).randf()
	if r == null: return randf()
	return 0.0

static func shop_name(r = null, kind := "") -> Dictionary:
	var shops: Dictionary = data().get("shops", {})
	if shops.is_empty(): return {}
	var k := kind
	if not shops.has(k):
		if k != "": _warn("no shop kind '%s'" % k)
		var ks := shops.keys(); ks.sort(); k = str(ks[_ri(r, ks.size())])
	var s: Dictionary = shops[k]
	var names: Array = s.get("names", [])
	var id := str(s.get("id", ""))
	return {"kind": k, "id": id, "sign": str(s.get("sign", "")), "name": str(names[_ri(r, names.size())]) if names.size() else str(s.get("sign", "")),
		"en": str((_ids.get(id, {}) as Dictionary).get("en", "")), "extra": s.get("extra", [])}

# every full name of one shop kind, in a fixed order: a kit sign kind builds variant v from shop_names(k)[v] and its
# placement reads the same entry, so the sign she sees and the word card always match
static func shop_names(kind: String) -> Array:
	var s: Dictionary = (data().get("shops", {}) as Dictionary).get(kind, {})
	if s.is_empty(): _warn("no shop kind '%s'" % kind); return []
	var names: Array = s.get("names", [])
	return names.duplicate() if names.size() else [str(s.get("sign", ""))]

static func street_name(key = null, kind := "sokak") -> String:
	var S: Dictionary = data().get("streets", {})
	var list: Array = S.get(kind, [])
	if list.is_empty():
		_warn("no street kind '%s'" % kind); list = S.get("sokak", [])
	if list.is_empty(): return ""
	var base := str(list[_ri(key, list.size())])
	match kind:
		"cadde": return base + " Caddesi"
		"bulvar": return base + " Bulvarı"
		"mahalle": return base + " Mahallesi"
		_: return base + " Sokak"

# how the blue street plates write it: LALE SK. · ATATÜRK CAD. · AKDENİZ BLV. · KALEİÇİ MAH.
static func street_sign(name: String) -> String:
	return upper(name.replace(" Sokak", " Sk.").replace(" Caddesi", " Cad.").replace(" Bulvarı", " Blv.").replace(" Mahallesi", " Mah."))

# the downtown grid: road centre lines every 40 m. North-south lines are caddeler, east-west ones sokaklar
static func street_at(x: float, z: float) -> Dictionary:
	var ix := roundi(x / 40.0); var iz := roundi(z / 40.0)
	var kind := "cadde" if absf(x - ix * 40.0) <= absf(z - iz * 40.0) else "sokak"
	var line := ix if kind == "cadde" else iz
	var n := street_name(line, kind)
	return {"name": n, "sign": street_sign(n), "kind": kind, "line": line}

static func stop(r = null) -> Dictionary:
	var st: Array = data().get("stops", [])
	if st.is_empty(): return {}
	var s: Array = st[_ri(r, st.size())]
	var all: Array = D.get("routes", [])
	var rs := all.filter(func(R): return R["from"] == s[0] or R["to"] == s[0])
	if rs.is_empty() and all.size(): rs = [all[_ri(r, all.size())]]
	return {"name": str(s[0]), "en": str(s[1]), "sign": upper(str(s[0])), "routes": rs.map(func(R): return "%s  %s – %s" % [R["no"], R["from"], R["to"]])}

static func line(who: String, r = null) -> Array:
	var L: Array = (data().get("lines", {}) as Dictionary).get(who, [])
	if L.is_empty():
		_warn("no lines for '%s'" % who); return ["", ""]
	var u := her_unit()
	var ok := L.filter(func(x): return _unit_v(x[2] if x.size() > 2 else "extra") <= u + 1)
	var pool := ok if ok.size() > 0 and _rf(r) < .8 else L
	var x: Array = pool[_ri(r, pool.size())]
	return [str(x[0]), str(x[1])]

static func graffiti(r = null) -> Dictionary:
	var g: Array = data().get("graffiti", [])
	return w(str(g[_ri(r, g.size())])) if g.size() else {}

# ---------------------------------------------------------------- her level
static func her_unit() -> int: return Lessons.me.unit() if Lessons.me else maxi(1, SaveBridge.get_i("unit", 1))
static func _unit_v(u) -> int: return int(u) if (u is int or u is float) else 0     # "extra" = fits any level
static func unit_of(id: String) -> int: return _unit_v(w(id).get("u"))
static func fits(id: String) -> bool: return unit_of(id) <= her_unit()
static func _words() -> Array: return SaveBridge.data["words"] if SaveBridge.data.get("words") is Array else []
static func knows(id: String) -> bool:
	var e := w(id); return not e.is_empty() and _words().has(str(e["tr"]))

# ---------------------------------------------------------------- spots
static func _key(at, id: String) -> String:
	if at is Node3D: return "n%d|%s" % [(at as Node3D).get_instance_id(), id]
	var p: Vector3 = at if at is Vector3 else Vector3(at.x, 0, at.y)
	return "%d,%d,%d|%s" % [roundi(p.x * 2), roundi(p.y * 2), roundi(p.z * 2), id]

# at = a Vector3 (or Vector2 x, z), or a Node3D that is already in the tree (its live position is used)
# owner: anything (Props uses its cell key); drop_owner(owner) forgets every spot it registered
static func spot(at, id: String, text := "", how := "read", owner = null) -> void:
	if not (at is Vector3 or at is Vector2 or at is Node3D): return
	var k := _key(at, id)
	if _keys.has(k): return
	_keys[k] = true
	var p: Vector3
	if at is Node3D: p = (at as Node3D).global_position if (at as Node3D).is_inside_tree() else (at as Node3D).position
	else: p = at if at is Vector3 else Vector3(at.x, 0, at.y)
	var c := Vector2i(floori(p.x / CELL), floori(p.z / CELL))
	if not _spots.has(c): _spots[c] = []
	var s := {"p": p, "n": (at as Node3D).get_instance_id() if at is Node3D else 0, "id": id, "text": text, "how": how, "k": k}
	_spots[c].append(s)
	if owner != null:
		if not _owned.has(owner): _owned[owner] = []
		_owned[owner].append([c, s])

# Props._free_cell: the cell's things are gone (or re-planned), so are their spots
static func drop_owner(owner) -> void:
	for cs in _owned.get(owner, []):
		if _spots.has(cs[0]): (_spots[cs[0]] as Array).erase(cs[1])
		_keys.erase(cs[1]["k"])
	_owned.erase(owner)

static func _spot_pos(s: Dictionary):
	if int(s["n"]) != 0:
		var o := instance_from_id(int(s["n"]))
		if not (o is Node3D) or not (o as Node3D).is_inside_tree(): return null
		return (o as Node3D).global_position
	return s["p"]

static func _pos(at):
	if at is Node3D: return (at as Node3D).global_position if is_instance_valid(at) and (at as Node3D).is_inside_tree() else null
	if at is Vector3: return at
	if at is Vector2: return Vector3(at.x, 0, at.y)
	return null

# ---------------------------------------------------------------- teaching
static func teach(id: String, at = null) -> bool:
	return me != null and is_instance_valid(me) and me._teach(id, at, false)

func setup(p: Node3D, h: Hud) -> void:
	me = self; torii = p; hud = h; name = "Sehir"
	_spots.clear(); _keys.clear(); _owned.clear()
	data()
	if Lessons.me: _merge_words()
	for a in OS.get_cmdline_user_args():
		if a == "--sehircheck": _dev_check.call_deferred()
		elif a.begins_with("--sehirtest"):
			dev = true; _dev_test.call_deferred(a.substr(12) if a.length() > 12 else "")
		elif a.begins_with("--sehirreal="):
			dev = true; _dev_real.call_deferred(a.substr(12))

func _exit_tree() -> void:
	if me == self: me = null
	_spots.clear(); _keys.clear(); _owned.clear()

# the city words join the course's WORDS (t = 0: the vocab quiz takes its wrong answers from other city words, the
# battle quiz's t >= 2 pool and the new-player t = 1 pool never see them). Book words keep their entry.
func _merge_words() -> void:
	var W: Array = Lessons.me.data.get("WORDS", [])
	var have := {}
	for x in W: have[str(x["tr"])] = x
	var fixes: Dictionary = D.get("book_fixes", {})
	for tr in fixes:
		if have.has(tr): have[tr]["en"] = str(fixes[tr])
	for e in D.get("words", []):
		if not _ids.has(str(e.get("id", ""))) or have.has(str(e["tr"])): continue
		var x := {"tr": str(e["tr"]), "en": str(e["en"]), "e": str(e.get("e", "🏙")), "t": 0, "city": str(e["id"])}
		if e.get("not") is Array:           # words that would also be a right answer: never each other's wrong option
			x["not"] = (e["not"] as Array).filter(func(i): return _ids.has(str(i))).map(func(i): return str(_ids[str(i)]["tr"]))
		W.append(x); have[x["tr"]] = x

func _hard(e: Dictionary) -> bool: return _unit_v(e.get("u")) > her_unit()

func _calm() -> bool:
	if torii == null or not is_instance_valid(torii) or Lessons.me == null: return false
	if Overlay.any() or Cutscene.busy() or QuizUI.open: return false
	if Menus.me and Menus.me.title_up: return false
	if torii.get("dead") == true or int(torii.get("hp")) <= 0: return false
	var L := Lessons.me
	if L.active or L.pend or L.quiz_pend or L.skipping: return false
	if torii.get("on_bike") == true and float(torii.get("bspeed")) > 8.0: return false
	return true

func _fight() -> bool:
	var tp := torii.global_position
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Node3D and (e as Node3D).global_position.distance_squared_to(tp) < CALM_R * CALM_R: return true
	return false

# "" = she may have it now, else why not (dev_log shows these)
# Cheap checks first (known, the pace clocks, distance): most calls stop there, before the enemy scan in _fight().
func _why_not(e: Dictionary, at, read: bool) -> String:
	if _words().has(str(e["tr"])): return "known"
	if not read:
		if _t < FIRST: return "early"
		if _t - _last < GAP: return "pace"
		if _hard(e) and _t - _last_hard < GAP_HARD: return "hard"
	if torii == null or not is_instance_valid(torii): return "busy"
	var p = _pos(at)
	if p != null and Vector2(p.x - torii.global_position.x, p.z - torii.global_position.z).length() > FAR_R: return "far"
	if not _calm(): return "busy"
	if _fight(): return "fight"
	if not read and _hard(e) and randf() > HARD_P: return "hard"
	return ""

func _teach(id: String, at, read: bool, text := "") -> bool:
	var e := w(id)
	if e.is_empty(): return false
	var why := _why_not(e, at, read)
	if dev: dev_log.append([id, why]); print("SEHIRTEST teach %s%s -> %s" % [id, " (read)" if read else "", why if why != "" else "TAUGHT"])
	if why != "": return false
	_give(e, at, read, text)
	return true

func _give(e: Dictionary, at, read: bool, text := "") -> void:
	Lessons.me.teach(str(e["tr"]), {"tr": e["tr"], "en": e["en"], "e": e.get("e", "🏙")})     # card, WORDS, voice, XP, quiz count
	_last = _t
	if _hard(e): _last_hard = _t
	var p = _pos(at)
	if p != null and Fx.me: Fx.me.label(p + Vector3(0, .5, 0), "%s = %s" % [e["tr"], e["en"]], Color("ffd66b"), 3.5, true)
	if not read: return
	# she chose to read it: the whole sign, how to say the word, and a sentence (the word card above has the meaning)
	var t := "📖 [b]%s[/b]" % (text if text != "" else str(e.get("sign", upper(str(e["tr"])))))
	if str(e.get("say", "")) != "": t += "  ·  🗣 [i]%s[/i] = %s" % [e["tr"], e["say"]]
	var ex = e.get("ex")
	if ex is Array and ex.size() == 2: t += "\n💬 [i]%s[/i] — %s" % [ex[0], ex[1]]
	if hud: hud.toast(t, 9.0)

# ---------------------------------------------------------------- the reading prompt + meet spots
func _process(dt: float) -> void:
	_t += dt
	_tick -= dt
	if _tick > 0.0 or torii == null or not is_instance_valid(torii): return
	_tick = .2
	var tp := torii.global_position
	var c0 := Vector2i(floori(tp.x / CELL), floori(tp.z / CELL))
	var best := {}; var bd := READ_R
	var known := {}; var kd := READ_R          # 8.5: the nearest sign whose word she knows (shown softly, no E)
	var gone := []                  # spots whose node was freed (a kit cell unloaded): dropped, so they don't pile up
	for cx in range(c0.x - 1, c0.x + 2):
		for cz in range(c0.y - 1, c0.y + 2):
			for s in _spots.get(Vector2i(cx, cz), []):
				var is_sign: bool = s["how"] != "meet"
				if _done.has(s["k"]) and not is_sign: continue
				var p = _spot_pos(s)
				if p == null: gone.append([Vector2i(cx, cz), s]); continue
				var d := Vector2(p.x - tp.x, p.z - tp.z).length()
				if d > MEET_R: continue
				var e := w(str(s["id"]))
				if e.is_empty(): _done[s["k"]] = true; continue
				if _words().has(str(e["tr"])):
					_done[s["k"]] = true
					if is_sign and d < kd: known = s; kd = d
					continue
				if _done.has(s["k"]): continue
				if s["how"] == "meet":
					if _teach(str(s["id"]), p, false, str(s["text"])): _done[s["k"]] = true
				elif d < bd: best = s; bd = d
	for g in gone:
		(_spots[g[0]] as Array).erase(g[1]); _keys.erase(g[1]["k"])
	_cur = best
	var show: bool = not _cur.is_empty() and torii.get("on_bike") != true and not _e_taken() and _calm() and not _fight()
	_show_known(known if not show and torii.get("on_bike") != true and _calm() else {})
	if not show:
		if _prompt: _prompt.visible = false
		return
	if _prompt == null:
		_prompt = Shops.sign3d("📖 E · OKU", Color("7bf7ff"), 40); _prompt.no_depth_test = true
		torii.get_parent().add_child(_prompt)
	var q: Vector3 = _spot_pos(_cur)
	_prompt.global_position = Vector3(q.x, maxf(q.y + .7, tp.y + 2.3), q.z)
	_prompt.visible = true

# 8.5 context labels: standing at a sign she can already read, its word floats softly over it ("fırın · bakery")
var _known_lbl: Label3D
func _show_known(s: Dictionary) -> void:
	if s.is_empty():
		if _known_lbl: _known_lbl.visible = false
		return
	var e := w(str(s["id"]))
	if _known_lbl == null:
		_known_lbl = Shops.sign3d("", Color("ffd66b"), 30); _known_lbl.no_depth_test = true; _known_lbl.modulate.a = .85
		torii.get_parent().add_child(_known_lbl)
	_known_lbl.text = "%s · %s" % [e["tr"], e["en"]]
	var q: Vector3 = _spot_pos(s)
	_known_lbl.global_position = Vector3(q.x, maxf(q.y + .6, torii.global_position.y + 2.1), q.z)
	_known_lbl.visible = true

# E would do something else here: main._unhandled_input mounts the parked bike within 2.6 m (the same test), and a
# kit prop with its own E prompt wins in main._interact. Then no 📖 prompt, so two E prompts never compete.
func _e_taken() -> bool:
	var bk = torii.get("bike")
	if bk is Node3D and is_instance_valid(bk) and (bk as Node3D).global_position.distance_to(torii.global_position) < 2.6 and torii.global_position.x < 400: return true
	if Tarih.me and not Tarih.me.near.is_empty(): return true
	return Props.me != null and is_instance_valid(Props.me) and Props.me._nearest_usable(torii) != null

# main._interact asks last: E at a sign she can't read yet
func try_read(_p: Node3D) -> bool:
	if _cur.is_empty() or _prompt == null or not _prompt.visible: return false
	var s := _cur; _cur = {}; _prompt.visible = false
	_done[s["k"]] = true
	return _teach(str(s["id"]), _spot_pos(s), true, str(s["text"]))

# ---------------------------------------------------------------- quizzes: one city word in every unit revision
static func city_known() -> Array:
	if Lessons.me == null: return []
	var ws := _words()
	return (Lessons.me.data.get("WORDS", []) as Array).filter(func(x): return x.has("city") and ws.has(x["tr"]))

static func mix(qs: Array) -> Array:
	var known := city_known()
	if known.size() < 3 or qs.is_empty(): return qs
	var q: Dictionary = Lessons.me.vocab_q(known)
	q["text"] = "🏙 " + str(q["text"])
	var out := qs.duplicate()
	out[0] = q                                  # a city word to warm up with, then the unit
	return out

# PAUSE → 📘 GUIDE
static func guide() -> Dictionary:
	return {"id": "sehir", "ic": "📖", "n": "Reading the city", "t": "ŞEHRİ OKU · READING THE CITY", "l": [
		"Every sign, shop and street name in the city is real Turkish. When you stand at one you can't read yet, [b]📖 E · OKU[/b] floats over it: press [b]E[/b] to read it (\"oku\" = read!).",
		"You get the word, how to say it and a little sentence. It joins your [b]📚 WORDS[/b] and comes back in your quizzes.",
		"Walking around, the city also hands you a new word now and then: a cat, a gull, the weather. Never in a fight."],
		"x": ["City words you know: [b]%d[/b] of %d." % [_ids.keys().filter(func(i): return knows(str(i))).size(), _ids.size()]]}

# ---------------------------------------------------------------- dev
func _dev_clear() -> void:
	for i in 40:
		if Cutscene.busy(): Cutscene.me.end(true)
		if hud: hud.skip_say()
		if LevelUp.me: LevelUp.me.close_tip()
		await get_tree().process_frame
		if not Overlay.any(): return

# dev only: --sehirreal=DIR,x,z : she walks up to the nearest REAL shop sign the kit made near x,z (a "read" spot whose
# word is a shop kind), DIR/sehirreal_prompt.png with the 📖 E · OKU prompt, then E through main._interact, then
# DIR/sehirreal_read.png. Prints SEHIRREAL lines, then quits.
func _dev_real(arg: String) -> void:
	var v := arg.split(","); var dir := v[0]
	var at := Vector2(float(v[1]), float(v[2])) if v.size() > 2 else Vector2(0, -20)
	var tree := get_tree()
	var p := torii
	p.global_position = Vector3(at.x, 1, at.y)
	if p.has_method("snap_camera"): p.snap_camera()
	await tree.create_timer(1.0).timeout
	await _dev_clear()
	p.global_position = Vector3(at.x, 1, at.y); p.set("velocity", Vector3.ZERO)
	if p.has_method("snap_camera"): p.snap_camera()
	await tree.create_timer(2.5).timeout
	var shops: Dictionary = D.get("shops", {})
	var best := {}; var bd := INF
	for c in _spots:
		for s in _spots[c]:
			if s["how"] != "read" or not shops.has(str(s["id"])) or _words().has(str(w(str(s["id"])).get("tr", ""))): continue
			var q = _spot_pos(s)
			if q == null: continue
			var d := Vector2(q.x - at.x, q.z - at.y).length()
			if d < bd: bd = d; best = s
	if best.is_empty(): print("SEHIRREAL no shop sign near ", at); tree.root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST); return
	var sp: Vector3 = _spot_pos(best)
	var ss := p.get_world_3d().direct_space_state
	var stand := Vector3.INF
	for k in 8:                                      # the street side: open ground 2 m from the sign
		var o := Vector3(cos(k * PI / 4.0), 0, sin(k * PI / 4.0)) * 2.0
		var q := PhysicsRayQueryParameters3D.create(Vector3(sp.x + o.x, 30, sp.z + o.z), Vector3(sp.x + o.x, -5, sp.z + o.z)); q.collision_mask = 1
		var h := ss.intersect_ray(q)
		if h and h["position"].y < .6: stand = h["position"]; break
	if stand == Vector3.INF: print("SEHIRREAL no ground beside ", best["id"], " at ", sp); tree.root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST); return
	p.global_position = stand + Vector3(0, .05, 0); p.set("velocity", Vector3.ZERO)
	p.set("yaw", atan2(-(sp.x - stand.x), -(sp.z - stand.z)) + PI)
	if p.has_method("snap_camera"): p.snap_camera()
	for f in 6: await tree.physics_frame
	await tree.create_timer(.6).timeout
	print("SEHIRREAL sign %s \"%s\" at %s, she at %s, prompt=%s over=%s" % [best["id"], best["text"], sp, p.global_position, _prompt != null and _prompt.visible, _cur.get("id", "")])
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir + "/sehirreal_prompt.png")
	for pressed in [true, false]:
		var ev := InputEventKey.new(); ev.keycode = KEY_E; ev.physical_keycode = KEY_E; ev.pressed = pressed
		Input.parse_input_event(ev)
		await tree.process_frame
	await tree.create_timer(.7).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir + "/sehirreal_read.png")
	print("SEHIRREAL after E: knows %s=%s, on bike=%s" % [best["id"], knows(str(best["id"])), p.get("on_bike")])
	tree.root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)

# --sehircheck: every entry loads and has what it needs; the helpers answer. Prints SEHIRCHECK lines, then quits.
func _dev_check() -> void:
	var d := data()
	var bad := []; var ids := {}; var n := 0
	var areas: Dictionary = d.get("areas", {})
	for e in d.get("words", []):
		n += 1
		if not (e is Dictionary): bad.append("entry %d is not an object" % n); continue
		var id := str(e.get("id", ""))
		if id == "": bad.append("entry %d has no id" % n)
		if ids.has(id): bad.append("duplicate id " + id)
		ids[id] = true
		for f in ["tr", "en", "e"]:
			if str(e.get(f, "")).strip_edges() == "": bad.append("%s: no %s" % [id, f])
		var u = e.get("u")
		if not (((u is int or u is float) and int(u) >= 1 and int(u) <= 16) or u == "extra"): bad.append("%s: u must be 1-16 or \"extra\"" % id)
		if not areas.has(str(e.get("a", ""))): bad.append("%s: unknown area %s" % [id, e.get("a")])
		if not WHERE.has(str(e.get("where", ""))): bad.append("%s: where must be one of %s" % [id, WHERE])
		var ex = e.get("ex")
		if not (ex is Array and ex.size() == 2 and str(ex[0]) != "" and str(ex[1]) != ""): bad.append("%s: ex must be [tr, en]" % id)
		if e.has("not") and not (e["not"] is Array): bad.append("%s: not must be a list of ids" % id)
		var sg := str(e.get("sign", ""))
		if sg != "" and sg != upper(sg): bad.append("%s: sign not in Turkish capitals: %s" % [id, sg])
		if str(e.get("where", "")) in ["sign", "graffiti"] and sg == "": bad.append("%s: a %s needs its sign text" % [id, e.get("where")])
	for e in d.get("words", []):
		if e is Dictionary and e.get("not") is Array:
			for i in e["not"]:
				if not _ids.has(str(i)): bad.append("%s: not-id %s is no word" % [e.get("id"), i])
	for k in d.get("shops", {}):
		var s: Dictionary = d["shops"][k]
		if str(s.get("id", "")) != "" and not ids.has(str(s["id"])): bad.append("shop %s: no word %s" % [k, s["id"]])
		if str(s.get("sign", "")) == "": bad.append("shop %s: no sign" % k)
		if (s.get("names", []) as Array).is_empty(): bad.append("shop %s: no names" % k)
		for nm in s.get("names", []) + s.get("extra", []):
			if str(nm) != upper(str(nm)): bad.append("shop %s: not in Turkish capitals: %s" % [k, nm])
	var nl := 0
	for who in d.get("lines", {}):
		for x in d["lines"][who]:
			nl += 1
			if not (x is Array and x.size() >= 2 and str(x[0]) != "" and str(x[1]) != ""): bad.append("line %s: %s" % [who, x])
	for g in d.get("graffiti", []):
		if not ids.has(str(g)): bad.append("graffiti: no word " + str(g))
	for k in ["sokak", "cadde", "bulvar", "mahalle"]:
		if (d.get("streets", {}).get(k, []) as Array).is_empty(): bad.append("streets: no " + k)
	if upper("çiçekçi ılık şöğü") != "ÇİÇEKÇİ ILIK ŞÖĞÜ": bad.append("upper() is wrong: " + upper("çiçekçi ılık şöğü"))
	if lower("IŞIK İNDİRİM") != "ışık indirim": bad.append("lower() is wrong: " + lower("IŞIK İNDİRİM"))
	var merged := (Lessons.me.data.get("WORDS", []) as Array).filter(func(x): return x.has("city")).size() if Lessons.me else -1
	if Lessons.me:                      # a "not" pair is never a wrong option of the other (40 quiz questions each)
		for x in (Lessons.me.data["WORDS"] as Array).filter(func(x): return x.has("not")):
			for i in 40:
				var q: Dictionary = Lessons.me.vocab_q([x])
				var en: bool = str(q["text"]).begins_with("How")
				for o in q["opts"]:
					for y in Lessons.me.data["WORDS"]:
						if y != x and (x["not"] as Array).has(y["tr"]) and str(o) == str(y["tr"] if en else y["en"]):
							bad.append("quiz: %s offers %s as a wrong answer" % [x["tr"], o])
	print("SEHIRCHECK words=%d ok=%d bad=%d shops=%d lines=%d who=%d stops=%d merged_into_WORDS=%d" % [n, _ids.size(), bad.size(),
		(d.get("shops", {}) as Dictionary).size(), nl, (d.get("lines", {}) as Dictionary).size(), (d.get("stops", []) as Array).size(), merged])
	print("SEHIRCHECK sample: sign(dur)=%s · sign(firin)=%s · shop(7,eczane)=%s · street_at(41,13)=%s · street_at(2,-78)=%s · stop(3)=%s · line(simitci,0)=%s · kapı=%s" % [
		Sehir.sign("dur"), Sehir.sign("firin"), shop_name(7, "eczane")["name"], street_at(41, 13)["sign"], street_at(2, -78)["sign"], stop(3)["sign"],
		line("simitci", 0)[0], (Lessons.me.data["WORDS"] as Array).filter(func(x): return x["tr"] == "kapı").map(func(x): return x["en"]) if Lessons.me else ""])
	for b in bad: print("SEHIRCHECK BAD ", b)
	get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)

# --sehirtest=DIR: a few teach() calls (taught / pace / known / busy / fight / above her unit), then a real sign read
# with E (screenshots DIR/sehir_prompt.png, DIR/sehir_read.png), then a unit revision with its city question
# (DIR/sehir_quiz.png). Windowed (screenshots need a window). Uses a scratch --savedir.
func _dev_test(dir: String) -> void:
	var tree := get_tree()
	await tree.create_timer(1.0).timeout
	await _dev_clear()
	var p := torii
	var w0 := _words().size()
	p.global_position = Vector3(-26, 1, 2); p.set("yaw", 0.0)
	if p.has_method("snap_camera"): p.snap_camera()
	for f in 10: await tree.physics_frame
	var tp := p.global_position
	_t = FIRST + 1.0; _last = -1e9
	teach("marti", tp + Vector3(1.5, 1.5, -3))         # TAUGHT
	teach("guvercin")                                   # pace
	teach("marti")                                      # known
	_last = -1e9
	Overlay.open("sehirtest"); teach("tekir"); Overlay.close("sehirtest")      # busy
	var imp := Enemy.spawn(p.get_parent(), "imp", tp + Vector3(0, 0, -9), p); imp.sp = 0.0; imp.dmg = 0
	await tree.physics_frame
	teach("tekir")                                      # fight
	imp.queue_free(); await tree.physics_frame; await tree.physics_frame
	for i in 3: _last = -1e9; _last_hard = -1e9; teach("girilmez")          # above her unit: "hard" ~2 of 3 times
	await tree.create_timer(4.0).timeout
	# (the imp or a passing car may have nudged her: back to the spot, standing still)
	p.global_position = Vector3(-26, tp.y + .05, 2); p.set("velocity", Vector3.ZERO)
	for f in 6: await tree.physics_frame
	tp = p.global_position
	# two signs in front of her, as a builder would make them: a shop sign and a road sign
	var shop := shop_name(3, "firin")
	var signs := [[tp + Vector3(-1.2, 1.6, -2.2), "firin", shop["name"], Color("ffd66b")], [tp + Vector3(2.4, 1.4, -4.0), "dur", Sehir.sign("dur"), Color("ff5a5a")]]
	for s in signs:
		var l := Shops.sign3d(s[2], s[3], 44); p.get_parent().add_child(l); l.global_position = s[0]
		spot(l, s[1], s[2])
	_last = -1e9
	for f in 20: await tree.process_frame
	await tree.create_timer(.5).timeout
	print("SEHIRTEST prompt visible=%s over=%s" % [_prompt != null and _prompt.visible, _cur.get("text", "")])
	if _prompt == null or not _prompt.visible:
		var L := Lessons.me
		print("SEHIRTEST why no prompt: overlay=%s cut=%s quiz=%s lesson=%s/%s/%s/%s fight=%s bike=%s spots=%d her=%s" % [Overlay.any(), Cutscene.busy(), QuizUI.open,
			L.active, L.pend, L.quiz_pend, L.skipping, _fight(), torii.get("on_bike"), _spots.size(), torii.global_position])
	await RenderingServer.frame_post_draw
	if dir != "": get_viewport().get_texture().get_image().save_png(dir + "/sehir_prompt.png")
	for pressed in [true, false]:                       # E through the real input path (main._interact -> try_read)
		var ev := InputEventKey.new(); ev.keycode = KEY_E; ev.physical_keycode = KEY_E; ev.pressed = pressed
		Input.parse_input_event(ev)
		await tree.process_frame
	await tree.create_timer(.7).timeout
	await RenderingServer.frame_post_draw
	if dir != "": get_viewport().get_texture().get_image().save_png(dir + "/sehir_read.png")
	print("SEHIRTEST after E: prompt visible=%s knows firin=%s" % [_prompt != null and _prompt.visible, knows("firin")])
	# her parked bike right beside a sign: E would mount the bike, so no 📖 prompt; bike away again, the prompt is back
	var bk = p.get("bike")
	if bk is Node3D:
		var bk0: Vector3 = (bk as Node3D).global_position
		var l2 := Shops.sign3d(Sehir.sign("tek_yon"), Color("7bf7ff"), 44); p.get_parent().add_child(l2); l2.global_position = tp + Vector3(.8, 1.4, 1.6)
		spot(l2, "tek_yon", Sehir.sign("tek_yon"))
		(bk as Node3D).global_position = tp + Vector3(1.6, 0, .4)
		await tree.create_timer(.5).timeout
		var with_bike: bool = _prompt != null and _prompt.visible
		(bk as Node3D).global_position = bk0
		await tree.create_timer(.5).timeout
		print("SEHIRTEST bike beside the sign: prompt=%s · bike gone: prompt=%s over=%s" % [with_bike, _prompt != null and _prompt.visible, _cur.get("text", "")])
	# a third known city word, then a unit revision: its first question is a city word
	_give(w("dur"), null, false)
	await tree.create_timer(.3).timeout
	await _dev_clear()
	SaveBridge.data["ul"] = 3
	Lessons.me.next_lesson()
	await tree.create_timer(.6).timeout
	await RenderingServer.frame_post_draw
	if dir != "": get_viewport().get_texture().get_image().save_png(dir + "/sehir_quiz.png")
	var qz: QuizUI = Lessons.me.quiz
	print("SEHIRTEST revision first question: %s | %s" % [Rich.plain(str(qz.cur.get("text", ""))), qz.cur.get("opts", [])])
	print("SEHIRTEST words %d -> %d, city words known %d, log %s" % [w0, _words().size(), city_known().size(), dev_log])
	tree.root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
