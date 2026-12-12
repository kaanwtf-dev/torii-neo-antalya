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
	7: [["to … (want to …)", "mAk", VERBS]],
	8: [["can …", "(y)Abilir", VERBS]],
	9: [["must …", "mAlI", VERBS]],
	10: [["if … (after the -ir/-ar form)", "sA", ["gelir:comes", "yapar:does", "okur:reads", "görür:sees", "alır:takes",
			"bakar:looks", "içer:drinks", "sever:loves", "konuşur:talks", "yazar:writes"]]],
	11: [["… apparently (so they say)", "mIş", VERBS]],
	12: [["who …s (the one who)", "(y)An", VERBS]],
	13: [["was …-ing", "Iyordu", VERBS], ["… apparently (so they say)", "mIş", VERBS]],
	14: [["make (someone) …", "DIr", ["gül:laugh", "yap:do", "bil:know", "yaz:write", "giy:wear", "kes:cut", "sil:wipe",
			"dön:turn"]]],
	15: [["the person who sells / does it", "CI", ["simit:simit", "balık:fish", "süt:milk", "kitap:book", "yol:road",
			"gazete:newspaper", "kahve:coffee", "taksi:taxi", "iş:work", "posta:post", "dondurma:ice cream", "göz:eye"]],
		["the thing for it (-lik)", "lIk", ["göz:eye", "kitap:book", "tuz:salt", "gün:day", "çocuk:child", "ay:month",
			"yaz:summer", "kış:winter"]]],
	16: [["if only I had …", "sAydIm", VERBS]],
}

static func _last_vowel(s: String) -> String:
	for i in range(s.length() - 1, -1, -1):
		if VOWELS.contains(s[i]): return s[i]
	return "e"

# the suffix a pattern takes after this stem (no hyphen): ev + lAr = "ler"
static func suffix(stem: String, pat: String) -> String:
	var low := Sehir.lower(stem)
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
	q["hard"] = {"kind": "fill", "vis": "🧩", "answer": [word], "expl": expl, "drill": true, "u": u, "say_after": word,
		"text": "Type the whole word: [b]%s[/b] (%s) + [i]%s[/i]" % [stem, en, d[0]]}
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
		"text": "Build it in Turkish (from the scene): [b]\"%s\"[/b]" % ln[3],
		"expl": "%s %s: [b]%s[/b]" % [ln[0], ln[1], ln[2]]}

# a word she has met, recalled: type the Turkish
static func recall_q(w: Dictionary) -> Dictionary:
	return {"kind": "fill", "vis": str(w.get("e", "✍️")), "answer": [str(w["tr"])], "srs": str(w["tr"]),
		"text": "Say it in Turkish (type it): [b]%s[/b]" % w["en"], "expl": "%s = %s" % [w["tr"], w["en"]]}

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
