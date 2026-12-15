# 8.7 ÖĞRETMEN: how the lessons teach (all static; lessons.gd + quiz_ui.gd call it). See TURKCE.md "Teaching methods (8.7)".
# - suffix drills in book order (vowel harmony worked out in code, never typed by hand): drill(u)
# - a short scene per unit to read and hear (assets/lessons/dialogues.json): dialogue(u), build_q(u)
# - recall items (type / build the Turkish) and the hard variant each easy item carries ("hard")
# - per-unit mastery in the save (um: {"u": 0-100}, default {}), shown in the word book
class_name Teach
extends RefCounted

const FRONT := "eiöü"
const VOWELS := "aıoueiöü"
const HARD := "pçtkfhsş"          # "fıstıkçı şahap": after these d → t, c → ç

# per unit: [what it means, suffix pattern, stems "tr:en"]. Pattern: A = e/a, I = i/ı/u/ü, D = d/t, C = c/ç,
# (y) = a y after a vowel; "Iyor" drops its I after a vowel (oku → okuyor). Stems are picked so no other rule bites.
const VERBS := ["gel:come", "bak:look", "otur:sit", "gör:see", "konuş:talk", "al:take", "sev:love", "gül:laugh",
	"oku:read", "yap:do", "yaz:write", "uyu:sleep", "yürü:walk", "iç:drink"]
const DRILLS := {
	1: [["plural (more than one)", "lAr", ["ev:house", "kız:girl", "okul:school", "göz:eye", "deniz:sea", "araba:car",
			"kedi:cat", "masa:table", "gül:rose", "yol:road", "kapı:door", "köprü:bridge", "çiçek:flower", "balık:fish"]],
		["question word (is it…?)", " mI", ["güzel:nice", "büyük:big", "var:there is", "yok:there isn't", "iyi:good",
			"sıcak:hot", "soğuk:cold", "yorgun:tired", "mutlu:happy", "Türk:Turkish", "uzun:long", "küçük:small"]]],
	2: [["I am …", "(y)Im", ["yorgun:tired", "hasta:ill", "öğretmen:teacher", "mutlu:happy", "iyi:fine", "evli:married",
			"hazır:ready", "Türk:Turkish", "doktor:doctor", "öğrenci:student", "kötü:bad"]],
		["from …", "DAn", ["ev:home", "okul:school", "plaj:beach", "deniz:sea", "park:park", "otel:hotel", "müze:museum",
			"çarşı:market", "köy:village", "şehir:city", "sokak:street"]]],
	3: [["please … (polite command)", "(y)In", ["gel:come", "bak:look", "otur:sit", "gör:see", "oku:read", "al:take",
			"iç:drink", "yap:do", "dur:stop", "söyle:say", "yaz:write", "dinle:listen"]]],
	4: [["is …-ing (right now)", "Iyor", VERBS]],
	5: [["…-ed (did it)", "DI", VERBS]],
	6: [["will …", "(y)AcAk", VERBS], ["let's …", "(y)AlIm", VERBS]],
	7: [["to … (want to …)", "mAk", VERBS], ["does … (every time: the -r form)", "R", ["gel:come", "al:take", "bil:know", "kal:stay",
			"ol:be", "gör:see", "bul:find", "ver:give", "yap:do", "bak:look", "iç:drink", "sev:love", "yaz:write", "oku:read",
			"uyu:sleep", "konuş:talk", "otur:sit", "çalış:work", "söyle:say", "dur:stop"]]],
	8: [["can …", "(y)Abilir", VERBS]],
	9: [["must …", "mAlI", VERBS]],
	10: [["if … (after the -ir/-ar form)", "sA", ["gelir:comes", "yapar:does", "okur:reads", "görür:sees", "alır:takes",
			"bakar:looks", "içer:drinks", "sever:loves", "konuşur:talks", "yazar:writes"]]],
	11: [["… apparently (so they say)", "mIş", VERBS]],
	12: [["who …s (the one who)", "(y)An", VERBS]],
	13: [["was …-ing", "Iyordu", VERBS]],          # 10.5: its second drill was unit 11's -miş again
	14: [["make (someone) …", "DIr", ["gül:laugh", "yap:do", "bil:know", "yaz:write", "giy:wear", "kes:cut", "sil:wipe",
			"dön:turn"]]],
	15: [["the person who sells / does it", "CI", ["simit:simit", "balık:fish", "süt:milk", "kitap:book", "yol:road",
			"gazete:newspaper", "kahve:coffee", "taksi:taxi", "iş:work", "posta:post", "dondurma:ice cream", "göz:eye"]],
		["the thing for it (-lik)", "lIk", ["göz:eye", "kitap:book", "tuz:salt", "gün:day", "çocuk:child", "ay:month",
			"yaz:summer", "kış:winter"]]],
	16: [["if only I had …", "sAydIm", VERBS]],
}

# 10.5: the aorist (-r form) can't be worked out from the stem: one-syllable verbs take -ar / -er, except the ones that
# take -ir (gelir, alır, bilir, kalır, olur, görür, bulur, verir, durur…); longer stems take -ir, vowel stems just -r.
const AOR := {"gel": "gelir", "al": "alır", "bil": "bilir", "kal": "kalır", "ol": "olur", "gör": "görür", "bul": "bulur",
	"ver": "verir", "dur": "durur", "yap": "yapar", "bak": "bakar", "iç": "içer", "sev": "sever", "yaz": "yazar", "oku": "okur",
	"uyu": "uyur", "konuş": "konuşur", "otur": "oturur", "çalış": "çalışır", "söyle": "söyler", "gül": "güler", "yürü": "yürür"}

static func _last_vowel(s: String) -> String:
	for i in range(s.length() - 1, -1, -1):
		if VOWELS.contains(s[i]): return s[i]
	return "e"

# the suffix a pattern takes after this stem (no hyphen): ev + lAr = "ler"
static func suffix(stem: String, pat: String) -> String:
	var low := Sehir.lower(stem)
	if pat == "R": return str(AOR.get(low, low + "r")).substr(low.length())
	var ends_v := VOWELS.contains(low[low.length() - 1])
	if pat.begins_with("(y)"): pat = ("y" if ends_v else "") + pat.substr(3)
	elif pat.begins_with("Iyor") and ends_v: pat = pat.substr(1)
	var out := ""; var lv := _last_vowel(low); var prev := low[low.length() - 1]
	for c in pat:
		var ch: String = c
		match c:
			"A": ch = "e" if FRONT.contains(lv) else "a"
			"I": ch = {"e": "i", "i": "i", "a": "ı", "ı": "ı", "o": "u", "u": "u", "ö": "ü", "ü": "ü"}[lv]
			"D": ch = "t" if HARD.contains(prev) else "d"
			"C": ch = "ç" if HARD.contains(prev) else "c"
		if VOWELS.contains(ch): lv = ch
		if ch != " ": prev = ch
		out += ch
	return out

# every shape a pattern can take (for wrong options): the same pattern after e / a / o / ö, soft and hard
static func shapes(pat: String) -> Array:
	if pat == "R": return ["ir", "ar", "er", "ır", "ur", "ür", "r"]
	var out := []
	for s in ["ev", "kız", "yol", "göz", "et", "at", "ot", "üç"]:
		var x := suffix(s, pat.replace("(y)", ""))
		if not out.has(x): out.append(x)
	return out

static func _show(sfx: String) -> String: return sfx.strip_edges() if sfx.begins_with(" ") else "-" + sfx

# why: the vowel it follows, the rule, the consonant / buffer rules that applied, and a contrasting stem
static func why(stem: String, pat: String, sfx: String, other: Array) -> String:
	var low := Sehir.lower(stem); var lv := _last_vowel(low)
	var four := false
	for c in pat:
		if c == "A" or c == "I": four = c == "I"; break
	var t := "[b]%s[/b]: its last vowel is [b]%s[/b] → [b]%s[/b]." % [stem, lv, _show(sfx)]
	if pat == "R":
		return "[b]%s → %s%s[/b]. The -r form is the one ending you learn by heart: short verbs mostly take -ar / -er (yapar, bakar, sever), but gel, al, bil, kal, ol, gör, bul, ver, dur take -ir (gelir, alır…). Vowel stems just add -r (okur)." % [stem, stem, sfx]
	if pat.begins_with("Iyor") and VOWELS.contains(low[low.length() - 1]):
		t = "[b]%s[/b] ends in a vowel, so it just takes [b]-yor[/b]." % stem
	elif four:
		t += " 4-way rule: e i → i · a ı → ı · o u → u · ö ü → ü."
	else:
		t += " 2-way rule: e i ö ü → e · a ı o u → a."
	if pat.begins_with("(y)") and VOWELS.contains(low[low.length() - 1]): t += " It ends in a vowel, so a [b]y[/b] joins them."
	if (pat.contains("D") or pat.contains("C")) and HARD.contains(low[low.length() - 1]):
		t += " After p ç t k f h s ş, %s turns hard: [b]%s[/b]." % ["d → t" if pat.contains("D") else "c → ç", "t" if pat.contains("D") else "ç"]
	for o in other:
		var os := str(o).split(":")[0]
		var x := suffix(os, pat)
		if x != sfx: t += " Compare: %s → [b]%s%s[/b]." % [os, os, x]; break
	return t

static func _join(stem: String, sfx: String) -> String: return stem + sfx

# one suffix drill for unit u (its own grammar point; units without one reuse the last unit that has one)
static func drill(u: int, k := -1) -> Dictionary:
	var uu := clampi(u, 1, 16)
	while uu > 1 and not DRILLS.has(uu): uu -= 1
	var ds: Array = DRILLS[uu]
	var d: Array = ds[k % ds.size()] if k >= 0 else ds.pick_random()
	return drill_of(u, d)

# 8.11: one drill item for a given DRILLS entry d = [meaning, pattern, stems]; skip = a stem not to use (the goblin's
# mini quiz asks other words with the same suffix)
static func drill_of(u: int, d: Array, skip := "") -> Dictionary:
	var stems: Array = (d[2] as Array).duplicate(); stems.shuffle()
	if skip != "" and stems.size() > 1 and str(stems[0]).split(":")[0] == skip: stems.push_back(stems.pop_front())
	var se: PackedStringArray = str(stems[0]).split(":")
	var stem := se[0]; var en := se[1]; var pat: String = d[1]
	var sfx := suffix(stem, pat)
	var opts := [_show(sfx)]
	var alts := shapes(pat); alts.shuffle()
	for a in alts:
		if opts.size() >= 4: break
		if not opts.has(_show(a)): opts.append(_show(a))
	if opts.size() < 2: opts.append(_show(sfx.replace("y", "")) if sfx.begins_with("y") else _show("y" + sfx))
	var word := _join(stem, sfx)
	var expl := why(stem, pat, sfx, stems.slice(1)) + "  ✔ [b]%s[/b]" % word
	var q := {"kind": "mc", "vis": "🧩", "a": 0, "opts": opts, "expl": expl, "drill": true, "u": u, "say_after": word,
		"pat": pat, "stem": stem,
		"text": "[b]%s[/b] (%s) + [i]%s[/i]\n%s%s[color=#7bf7ff]___[/color] ?" % [stem, en, d[0], stem, " " if pat.begins_with(" ") else ""]}
	q["hard"] = {"kind": "fill", "vis": "🧩", "answer": [word], "expl": expl, "drill": true, "u": u, "say_after": word, "pat": pat, "stem": stem,
		"text": "Type the whole word: [b]%s[/b] (%s) + [i]%s[/i]" % [stem, en, d[0]]}
	if not pat.begins_with(" "):              # 10.5: morpheme tiles, the middle rung: root + ending pieces + look-alike decoys
		var pieces := [stem] + chunk_suffixes(sfx)
		var dec := []
		for a in alts:
			var c: String = str(chunk_suffixes(a)[0])
			if a != sfx and not pieces.has(c) and not dec.has(c): dec.append(c)
		q["tiles"] = {"kind": "order", "glue": true, "vis": "🧱", "words": pieces, "extra": dec.slice(0, 2), "expl": expl, "drill": true,
			"u": u, "say_after": word, "pat": pat, "stem": stem, "split": "·".join(pieces),
			"text": "Build the word: [b]%s[/b] (%s) + [i]%s[/i]" % [stem, en, d[0]]}
	return q

# 8.11: the DRILLS entry behind a drill item (by its pattern), [] if none
static func drill_entry(u: int, pat: String) -> Array:
	var uu := clampi(u, 1, 16)
	while uu > 1 and not DRILLS.has(uu): uu -= 1
	for d in (DRILLS.get(uu, []) as Array): if d[1] == pat: return d
	for k in DRILLS:
		for d in DRILLS[k]: if d[1] == pat: return d
	return []

# ---------------------------------------------------------------- the unit scenes
static var _dlg := {}
static func dialogue(u: int) -> Dictionary:
	if _dlg.is_empty():
		var j = JSON.parse_string(FileAccess.get_file_as_string("res://assets/lessons/dialogues.json"))
		_dlg = j.get("D", {}) if j is Dictionary else {}
	return _dlg.get(str(clampi(u, 1, 16)), {})

static func _tiles(tr: String) -> Array:
	var out := []
	for w in tr.split(" ", false):
		var c := w
		for p in [".", ",", "!", "?"]: c = c.replace(p, "")
		if c != "": out.append(c)
	return out

# build the scene's line from word tiles (English given): recall, not recognition. One or two decoy tiles.
static func build_q(u: int) -> Dictionary:
	var d := dialogue(u)
	if d.is_empty(): return {}
	var ln: Array = d["l"][clampi(int(d.get("b", 0)), 0, (d["l"] as Array).size() - 1)]
	var words := _tiles(str(ln[2]))
	var dec := []
	for other in d["l"]:
		for w in _tiles(str(other[2])):
			if not words.has(w) and not dec.has(w): dec.append(w)
	dec.shuffle()
	return {"kind": "order", "vis": str(d.get("s", "💬")), "words": words, "extra": dec.slice(0, 2), "u": u, "say_after": str(ln[2]),
		"tr": str(ln[2]), "en": str(ln[3]), "why": "Same order as in the scene: who / when / where first, the [b]verb last[/b], and a question word (mı / mi) after the verb.",
		"text": "Build it in Turkish (from the scene): [b]\"%s\"[/b]" % ln[3],
		"expl": "%s %s: [b]%s[/b]" % [ln[0], ln[1], ln[2]]}

# a word she has met, recalled: type the Turkish
static func recall_q(w: Dictionary) -> Dictionary:
	return {"kind": "fill", "vis": str(w.get("e", "✍️")), "answer": [str(w["tr"])], "srs": str(w["tr"]),
		"text": "Say it in Turkish (type it): [b]%s[/b]" % w["en"], "expl": "%s = %s" % [w["tr"], w["en"]]}

# ---------------------------------------------------------------- 10.8: what each unit is about
const TOPIC := ["", "hello, var / yok, mi?", "to be: -im / -sin, where from, 1–20", "ordering food, commands, directions",
	"-iyor: happening now, whose is it", "past -di, the time, introductions", "future -ecek, let's -elim, where things are",
	"polite requests, wanting, telling a story", "can -ebil, comparing, exclamations", "must -meli, likes, advice",
	"if -se, what you need, how long -dir", "complaints, they said, politeness", "which / that -dığı, -ip, announcements",
	"was doing -iyordu, hearsay -miş, the past", "used to -erdi, make someone do it, surprise", "passive -il, word building -ci / -lik",
	"unreal if -seydi, regrets, everything"]
static func topic(u: int) -> String: return TOPIC[u] if u > 0 and u < TOPIC.size() else ""

# the hover panel: the unit's title line, its grammar points, a few key words, her mastery, misses and replays
static func unit_detail(u: int, replays := -1) -> String:
	if Lessons.me == null: return ""
	var U := {}
	for x in (Lessons.me.data.get("UNITS", []) as Array): if int(x["n"]) == u: U = x
	if U.is_empty(): return ""
	var t := "[b][color=#ffd66b]📖 Unit %d · %s[/color][/b]\n[i]%s[/i]\n\n[color=#8ff2ff]Grammar:[/color]" % [u, topic(u), str(U.get("tt", ""))]
	var words := []
	for L in U["ls"]:
		t += "\n• [b]%s[/b]" % str(L["t"])
		for q in L.get("qs", []):
			var tr := str(q.get("tr", "")); var en := str(q.get("en", ""))
			var nt := tr.split(" ", false).size()
			if tr != "" and en != "" and nt <= 2 and en.split(" ", false).size() <= nt + 2 and words.size() < 5 and not tr.contains("___"): words.append("%s = %s" % [tr, en])
	if words.size(): t += "\n\n[color=#8ff2ff]Key words:[/color] " + " · ".join(words)
	var miss := 0
	if SaveBridge.data.get("missed") is Array:
		for m in SaveBridge.data["missed"]:
			if m is Dictionary and m.get("q") is Dictionary and int(m["q"].get("u", 0)) == u: miss += 1
	t += "\n\n[color=#9dff9e]Mastery %s %d%%[/color] · ❌ %d missed word%s to fix" % [bar(mastery(u)), mastery(u), miss, "" if miss == 1 else "s"]
	if replays >= 0: t += " · 🔁 replayed %d×" % replays
	return t

# ---------------------------------------------------------------- mastery per unit (save: um)
static func _um() -> Dictionary:
	if not (SaveBridge.data.get("um") is Dictionary): SaveBridge.data["um"] = {}
	return SaveBridge.data["um"]
static func mastery(u: int) -> int: return clampi(int(_um().get(str(u), 0)), 0, 100)
static func mark(u: int, ok: bool) -> void:
	var m := float(mastery(u))
	m = m + (100.0 - m) * .2 if ok else m * .85
	_um()[str(u)] = clampi(int(round(m)), 0, 100)
static func bar(p: int) -> String:
	var n := int(round(p / 20.0))
	return "▰".repeat(n) + "▱".repeat(5 - n)

# ---------------------------------------------------------------- 9.8 DERS: meaning, why, and the hint ladder
# Every lesson question carries (turkish.json): tr = the Turkish line, en = its English, y = why (the rule),
# p = a picture made of emoji, s = the answer split "gel·iyor·um". Questions made elsewhere get them worked out
# here (tr_en), so nothing ever shows Turkish where the English should be.
const SUFFIX_MEANING := [
	["iyor", "now"], ["ıyor", "now"], ["uyor", "now"], ["üyor", "now"], ["yor", "now"],
	["dı", "past"], ["di", "past"], ["du", "past"], ["dü", "past"], ["tı", "past"], ["ti", "past"], ["tu", "past"], ["tü", "past"],
	["miş", "so they say"], ["mış", "so they say"], ["muş", "so they say"], ["müş", "so they say"], ["ymış", "so they say"],
	["eceğ", "will"], ["acağ", "will"], ["ecek", "will"], ["acak", "will"], ["yeceğ", "will"], ["yacağ", "will"],
	["meli", "must"], ["malı", "must"], ["abil", "can"], ["ebil", "can"], ["eme", "can't"], ["ama", "can't"],
	["seydi", "if only"], ["saydı", "if only"], ["se", "if"], ["sa", "if"], ["mez", "doesn't"], ["maz", "doesn't"],
	["me", "not"], ["ma", "not"], ["mi", "not"], ["mı", "not"],
	["elim", "let's"], ["alım", "let's"], ["eyim", "shall I"],
	["ım", "I / my"], ["im", "I / my"], ["um", "I / my"], ["üm", "I / my"], ["yım", "I am"], ["yim", "I am"], ["m", "I / my"],
	["sın", "you"], ["sin", "you"], ["sun", "you"], ["sün", "you"], ["sınız", "you (polite)"], ["siniz", "you (polite)"], ["sunuz", "you (polite)"],
	["ız", "we"], ["iz", "we"], ["uz", "we"], ["üz", "we"], ["k", "we"], ["lar", "they / plural"], ["ler", "they / plural"],
	["ın", "polite / your"], ["in", "polite / your"], ["ün", "polite / your"], ["yın", "polite"], ["n", "your"], ["niz", "you"],
	["da", "at / in"], ["de", "at / in"], ["ta", "at / in"], ["te", "at / in"], ["dan", "from / than"], ["den", "from / than"],
	["a", "to"], ["e", "to"], ["ya", "to"], ["ye", "to"], ["ı", "the (object)"], ["i", "the (object)"], ["yı", "the (object)"], ["yi", "the (object)"],
	["lı", "from / with"], ["li", "from / with"], ["lü", "with"], ["ci", "person who"], ["çi", "person who"], ["çı", "person who"],
	["lık", "-ness / -ship"], ["lik", "-ness / -ship"], ["ıl", "passive"], ["il", "passive"], ["dır", "for / surely"], ["tır", "make do / surely"],
	["dür", "make do"], ["ken", "while"], ["ip", "and then"], ["ıp", "and then"], ["en", "who does"], ["an", "who does"],
	["ar", "habit"], ["er", "habit"], ["ir", "habit"], ["ur", "habit"], ["le", "with"], ["mak", "to (verb)"], ["mek", "to (verb)"],
]
const PIC_LEGEND := {"⏪": "past", "⏩": "future", "▶️": "right now", "🚫": "not", "❓": "a question", "👂": "so they say",
	"❗": "must", "✅": "can / have", "🙏": "polite", "➡️": "to", "📍": "at / in", "⬅️": "from / beside", "👥": "more than one",
	"🤷": "if", "💭": "wish / think"}

const MEANING_PIC := {"past": "⏪", "will": "⏩", "now": "▶️", "not": "🚫", "doesn't": "🚫", "can't": "🚫", "must": "❗",
	"can": "✅", "if": "🤷", "if only": "💭", "so they say": "👂", "to": "➡️", "at / in": "📍", "they / plural": "👥"}

static func _strip(s: String) -> String:
	var r := RegEx.create_from_string("\\[/?[a-z]+[^\\]]*\\]")
	return r.sub(s, "", true).strip_edges()

static func answer_text(q: Dictionary) -> String:
	match str(q.get("kind", "mc")):
		"fill":
			var a = q.get("answer", [""])
			return str(a[0]) if a is Array and a.size() else str(a)
		"order": return " ".join(q.get("words", []))
		_:
			var o: Array = q.get("opts", []); var a := int(q.get("a", 0))
			return str(o[a]) if a >= 0 and a < o.size() else ""

# [Turkish line, its English]; English is "" when it can't be worked out (never the Turkish again)
static func tr_en(q: Dictionary) -> Array:
	var ans := answer_text(q)
	var tr := str(q.get("tr", "")); var en := str(q.get("en", ""))
	if tr != "" and en != "": return [tr, en]
	var txt := _strip(str(q.get("text", "")))
	var raw := str(q.get("text", ""))
	match str(q.get("kind", "mc")):
		"fill":
			var i := txt.find(" = ")
			if i > 0: return [tr if tr != "" else txt.substr(i + 3).replace("___", ans), en if en != "" else txt.substr(0, i).replace("\"", "")]
		"order":
			return [tr if tr != "" else ans, en]
		_:
			var m := RegEx.create_from_string("^\"([^\"]+)\"(\\s*\\([^)]*\\))?\\s*=\\s*\\??$").search(txt)
			if m: return [ans, m.get_string(1)]
			m = RegEx.create_from_string("\\[[bi]\\]([^\\[]+)\\[/[bi]\\]\\s*(=|means:?)").search(raw)
			if m: return [m.get_string(1), ans]
			m = RegEx.create_from_string("^How do you say \"([^\"]+)\" in Turkish\\?").search(txt)
			if m: return [ans, m.get_string(1)]
			m = RegEx.create_from_string("^What does \"([^\"]+)\" mean\\?").search(txt)
			if m: return [m.get_string(1), ans]
	if en == "" and q.get("srs") is String and Lessons.me:
		for w in (Lessons.me.data.get("WORDS", []) as Array):
			if str(w["tr"]) == str(q["srs"]): return [str(w["tr"]), str(w["en"])]
	return [tr if tr != "" else ans, en]

static func same(a: String, b: String) -> bool:
	return QuizUI.norm(_strip(a)) == QuizUI.norm(_strip(b))

# the rule, shown after every answer (and, with the answer hidden, as the first hint)
static func why_of(q: Dictionary) -> String:
	for k in ["why", "expl"]:
		if str(q.get(k, "")) != "": return str(q[k])
	if q.get("srs") is String:                   # a word question: the word and its meaning
		var te := tr_en(q)
		if str(te[1]) != "" and not same(str(te[0]), str(te[1])): return "[b]%s[/b] = %s" % [te[0], te[1]]
	return ""

static func _mask(s: String, words: Array) -> String:
	for w in words:
		var x := str(w).strip_edges()
		for p in [".", ",", "!", "?", "…"]: x = x.replace(p, "")
		if x.length() < 2: continue
		s = s.replacen(x, "▢".repeat(mini(x.length(), 6)))
	return s

# hint 1: the rule with the answer hidden, or a nudge when there's no rule
static func nudge(q: Dictionary) -> String:
	var ans := answer_text(q)
	var hide := [ans] + Array(ans.split(" ", false)) + [str(q.get("tr", ""))]
	var s := split_of(q)
	if s != "":
		hide.append(s)
		for w in s.split(" ", false):
			var parts := w.split("·")
			for i in range(1, parts.size()):                  # the endings: "-um" always, "iyor" bare too
				hide.append("-" + parts[i])
				if parts[i].length() >= 3: hide.append(parts[i])
	var w := why_of(q)
	if w != "" and not q.get("drill", false):
		var m := _mask(w, hide)
		if m.count("▢") < m.length() / 2: return m
	match str(q.get("kind", "mc")):
		"order": return "In Turkish the [b]verb goes LAST[/b]. Time and place come first, question words (mı / mi) close the sentence."
		"fill":
			if str(q.get("text", "")).contains("___") and not str(q.get("text", "")).contains(" ___"):
				return "The blank is an [b]ending[/b]. Look at the last vowel of the word before it — the ending copies it (vowel harmony)."
			return "Think of the English and say it in Turkish. The dots count: the buttons type ı ğ ş ç ö ü."
	if q.get("drill", false):
		if str(q.get("pat", "")) == "R": return "The -r form: short verbs mostly take -ar / -er, but a famous few (gel, al, bil, kal, ol, gör, bul, ver, dur) take -ir. Long and vowel stems are easy: -ir or just -r."
		var four := str(q.get("pat", "")).contains("I")
		return "Find the last vowel of the word. " + (Mnemo.HARMONY4 if four else Mnemo.HARMONY2) + (" " + Mnemo.HARD if str(q.get("pat", "")).contains("D") or str(q.get("pat", "")).contains("C") else "")
	return "Read every answer out loud once. Which one sounds like the English meaning? The ending tells you who and when."

# a letter spelled out so the dots can't be missed in any font: "ı (no dot)"
static func vowel_name(c: String) -> String:
	var n: String = {"i": "with a dot", "ı": "no dot", "ü": "two dots", "ö": "two dots", "u": "no dots", "o": "no dots",
		"ş": "with a tail", "ç": "with a tail", "s": "no tail", "c": "no tail", "ğ": "soft g", "g": "plain g"}.get(c, "")
	return "[color=#ffd66b]%s[/color]%s" % [c, (" (" + n + ")") if n != "" else ""]

# 10.5: the nudge before a second try (a prompt, not the answer): the vowel that decides, or the first letter
static func retry_nudge(q: Dictionary, typed: String) -> String:
	var ans := answer_text(q)
	var txt := _strip(str(q.get("text", "")))
	var m := RegEx.create_from_string("(\\S+)___").search(txt)
	if m:
		var stem := m.get_string(1)
		return "The ending copies the last vowel of [b]%s[/b]: it's %s. Which ending fits?" % [stem, vowel_name(_last_vowel(Sehir.lower(stem)))]
	if q.get("drill", false) and q.get("stem") is String:
		return "Start with [b]%s[/b], then the ending: the last vowel is %s." % [q["stem"], vowel_name(_last_vowel(Sehir.lower(str(q["stem"]))))]
	var t := "It starts with [b]%s[/b] and has %d letters." % [ans.left(1), letter_count(ans)]
	var al := answers(q)
	if al.size() > 1 and str(q.get("kind", "")) == "fill":          # 10.8: more than one right answer: say so, never just the first one's length
		var parts := []
		for x in al: parts.append("[b]%s…[/b] (%d letters)" % [str(x).left(1), letter_count(str(x))])
		t = "There's more than one right answer: %s." % " or ".join(parts)
	var tr := Mnemo.for_q(q)
	if tr != "" and Mnemo.fresh(q): t += "\n[color=#ffb3e6]🤪 %s[/color]" % _mask(tr, [ans] + Array(ans.split(" ", false)))
	return t

static var _wem := {}
static func _word_emoji(w: String) -> String:
	if _wem.is_empty() and Lessons.me:
		for x in (Lessons.me.data.get("WORDS", []) as Array): _wem[Sehir.lower(str(x["tr"]))] = str(x.get("e", ""))
	var low := Sehir.lower(w)
	for p in [".", ",", "!", "?"]: low = low.replace(p, "")
	if _wem.has(low): return _wem[low]
	for n in range(low.length() - 1, 2, -1):           # a known word at the front: ekmek·ler
		if _wem.has(low.substr(0, n)): return _wem[low.substr(0, n)]
	return ""

# hint 2: a picture (emoji) of what it means, with a key for the grammar signs. "" = no picture for this one
static func pic_of(q: Dictionary) -> String:
	var p := str(q.get("pic", ""))
	if p == "":
		var te := tr_en(q)
		for w in str(te[0]).split(" ", false):
			var e := _word_emoji(w)
			if e != "" and not p.contains(e): p += e
		var sp := split_of(q)
		for c in sp.replace(" ", "·").split("·").slice(1):
			var e2: String = MEANING_PIC.get(chunk_meaning(c), "")
			if e2 != "" and not p.contains(e2): p += e2
	return p

static func pic_key(p: String) -> String:
	var out := []
	for k in PIC_LEGEND: if p.contains(k): out.append("%s = %s" % [k, PIC_LEGEND[k]])
	return "  ·  ".join(out)

static func chunk_meaning(c: String) -> String:
	var low := Sehir.lower(c.strip_edges())
	for m in SUFFIX_MEANING: if m[0] == low: return m[1]
	return ""

# hint 3: the answer cut into root · suffix · ending. Given ("s" in the data), or worked out for "stem___" blanks
static func split_of(q: Dictionary) -> String:
	var s := str(q.get("split", ""))
	if s != "": return s
	if str(q.get("kind", "")) == "fill":
		var txt := _strip(str(q.get("text", "")))
		var m := RegEx.create_from_string("(\\S+)___").search(txt)
		if m:
			var parts := [m.get_string(1)]
			parts.append_array(chunk_suffixes(answer_text(q)))
			return "·".join(parts)
	return ""

# a string of endings ("iyorum") cut into known pieces, longest first ("iyor", "um"); [] if it doesn't cut cleanly
static func chunk_suffixes(s: String) -> Array:
	var low := Sehir.lower(s); var out := []; var i := 0
	while i < low.length():
		var best := ""
		for m in SUFFIX_MEANING:
			var k: String = m[0]
			if k.length() > best.length() and low.substr(i, k.length()) == k: best = k
		if best == "": return [s]
		out.append(s.substr(i, best.length())); i += best.length()
	return out

const SPLIT_COL := ["#7bf7ff", "#ffd66b", "#ff9ed2", "#9dff9e", "#c8a8ff", "#ffb86b"]
# coloured: root in cyan, each ending its own colour; hide = endings shown as blanks, with what they mean under them
static func colour_split(s: String, hide := false) -> String:
	var out := []; var key := []
	var words := s.split(" ", false)
	for w in words:
		var parts := w.split("·"); var t := ""
		for i in parts.size():
			var c: String = SPLIT_COL[mini(i, SPLIT_COL.size() - 1)] if parts.size() > 1 else "#ffffff"
			var shown: String = parts[i] if (i == 0 or not hide) else " ".join(PackedStringArray(Array(parts[i].split("")).map(func(_c): return "_")))
			t += ("[color=#666]·[/color]" if i else "") + "[color=%s][b]%s[/b][/color]" % [c, shown]
			var mm := chunk_meaning(parts[i]) if i else ""
			if mm != "": key.append("[color=%s]%s[/color] = %s" % [c, "▬" if hide else "-" + parts[i], mm])
		out.append(t)
	return " ".join(out) + (("\n[font_size=14]" + "   ".join(key) + "[/font_size]") if key.size() else "")

# hint 4: n letters of the answer shown, the rest blanks: "B i _ _ _ _  i _ _ _ _ _ _"
static func letters(ans: String, n: int) -> String:
	var out := ""; var k := 0
	for ch in ans:
		if ch == " ": out += "   "; continue
		if ".,!?".contains(ch): out += ch; continue
		out += (ch if k < n else "_") + " "; k += 1
	return out.strip_edges()

# 10.8: every answer a typed item takes, plus the same answers written out with the words around the blank
# ("ne oldu", "Ne olduğunu anlatır mısınız") so typing the whole phrase counts too
static func accepted(q: Dictionary) -> Array:
	var a = q.get("answer", [])
	var acc: Array = (a as Array).duplicate() if a is Array else [a]
	var txt := _strip(str(q.get("text", "")))
	var i := txt.find(" = ")
	var tpl := txt.substr(i + 3) if i > 0 else ""
	if tpl.contains("___"):
		var pre := tpl.substr(0, tpl.find("___"))
		for x in acc.duplicate():
			for full in [tpl.replace("___", str(x)), pre + str(x)]:
				if str(full).strip_edges() != str(x) and not acc.has(str(full).strip_edges()): acc.append(str(full).strip_edges())
	return acc

# 10.8: the answers she could type, as hints see them (only the blank's own answers, first one first)
static func answers(q: Dictionary) -> Array:
	var a = q.get("answer", [])
	var out := []
	for x in (a if a is Array else [a]):
		if not out.has(str(x)): out.append(str(x))
	return out

static func letter_count(ans: String) -> int:
	var k := 0
	for ch in ans: if ch != " " and not ".,!?".contains(ch): k += 1
	return k

# --teachcheck sweep: no question in the game data shows Turkish where its English should be, none lacks a
# translation or a why. Returns the number of bad items (printed as TEACHCHECK BAD ...).
static func sweep(data: Dictionary) -> int:
	var bad := 0; var n := 0
	var chk := func(where: String, q: Dictionary):
		n += 1
		var te := tr_en(q)
		if str(te[1]) == "" or same(str(te[0]), str(te[1])):
			bad += 1; print("TEACHCHECK BAD english ", where, " | ", te[0], " | ", te[1])
		if why_of(q) == "": bad += 1; print("TEACHCHECK BAD no why ", where)
	if Lessons.me:
		for u in range(1, 17):
			for L in Lessons.me.unit_lessons(u):
				for q in Lessons.me.build_session(L):
					if not q.get("drill", false): chk.call("u%d %s" % [u, _strip(str(q.get("text", ""))).left(40)], q)
		for i in (data.get("GQ", []) as Array).size(): chk.call("GQ%d" % i, Lessons.me.gq(i))
	for U in data.get("UNITS", []):
		for L in U.get("ls", []):
			for q in L.get("qs", []): chk.call("L%d %s" % [int(U["n"]), str(q.get("q", q.get("f", "W")))], Lessons.convert_q(q, "📖"))
	for k in data.get("POOLS", {}):
		for q in data["POOLS"][k]: chk.call("P%s %s" % [k, str(q.get("q", q.get("f", " ".join(q.get("w", [])))))], Lessons.convert_q(q, "📖"))
	for w in data.get("WORDS", []):
		n += 1
		if str(w.get("en", "")) == "" or same(str(w["tr"]), str(w["en"])) and str(w["tr"]).length() > 4: bad += 1; print("TEACHCHECK BAD word ", w)
	for u in range(1, 17):
		for ln in (dialogue(u).get("l", []) as Array):
			n += 1
			if (ln as Array).size() < 4 or str(ln[3]) == "" or same(str(ln[2]), str(ln[3])): bad += 1; print("TEACHCHECK BAD scene line u", u, " ", ln)
		var b := build_q(u)
		if not b.is_empty() and (str(b["text"]).contains("\"\"")): bad += 1; print("TEACHCHECK BAD build ", u)
	var sj = JSON.parse_string(FileAccess.get_file_as_string("res://assets/lessons/sehir.json"))
	if sj is Dictionary:
		for k in sj:
			if not (sj[k] is Array): continue
			for w in sj[k]:
				if w is Dictionary and w.get("ex") is Array and (w["ex"] as Array).size() >= 2:
					n += 1
					if same(str(w["ex"][0]), str(w["ex"][1])): bad += 1; print("TEACHCHECK BAD city example ", w.get("id"))
	print("TEACHCHECK sweep %d items, bad %d" % [n, bad])
	return bad
