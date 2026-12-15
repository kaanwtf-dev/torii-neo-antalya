# 10.6 PEKİŞTİR (to reinforce): the research leftovers (docs/TEACHING_RESEARCH.md) in one place.
# - refresh_missed(save): her saved mistakes carry a copy of the question; when the data was fixed (10.5: oturardım,
#   yürüken, merhaba/selam…) the copy kept the old answers. On every load the copy is refreshed from turkish.json.
# - contrast mini-drills: -di vs -miş (saw it / heard it) and -de / -den / -e (at / from / to), with Torii, Bandit and
#   Kaan. Each kind has its own review box ("§di|miş", "§de|den|e") so they come back with her due reviews.
# - ı/i and ü/u pairs: LISTENING when the computer has a Turkish voice (Tts / Review.can_listen), else READING
#   (spot the dots). Box "§ı|i ü|u".
# - the diary (GÜNLÜK): after a unit's last lesson or its revision she builds one Turkish line about her day with the
#   unit's grammar (tiles, model answer, Bandit / Kaan react); saved in diary {unit: {tr, d, ok}} and read in the
#   word book (I → 📚 → 📔 GÜNLÜK). Save fields: diary {} (default), rvot 0 (reviews done on time).
class_name Pekistir
extends RefCounted

const ON_TIME_XP := 3

# ---------------------------------------------------------------- A: old mistakes get the fixed answers
# 10.5 changed some question texts too: old text → new text (plain, no markup)
const ALIAS := {
	"Hello (informal) = ___": "Hello = ___",
	"\"I intend to come\" =": "\"I want to come\" =",
	"\"She said she was coming\" =": "\"She said she had come\" =",
	"I am going to Cameroon = Kamerun ___ gidiyorum": "I am going to Cameroon = Kamerun'___ gidiyorum",
	"müzik + -ci =": "kitap + -çı =",
	"what happened = ne ___": "Could you tell me what happened? = Ne ___ anlatır mısınız?",       # 10.8: context
}
const FIELDS := ["kind", "opts", "a", "expl", "answer", "words", "tr", "en", "why", "pic", "split"]
static var _idx := {}

static func _index() -> Dictionary:
	if not _idx.is_empty(): return _idx
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://assets/lessons/turkish.json"))
	if not (d is Dictionary): return _idx
	var add := func(q: Dictionary, u: int):
		var c := Lessons.convert_q(q, "📖")
		if c.is_empty(): return
		var k := Rich.plain(str(c["text"]))
		if not _idx.has(k): c["u"] = u; _idx[k] = c
	for U in d.get("UNITS", []):
		for L in U.get("ls", []):
			for q in L.get("qs", []): add.call(q, int(U["n"]))
	for k in d.get("POOLS", {}):
		for q in d["POOLS"][k]: add.call(q, int(k))
	for g in d.get("GQ", []):
		var c := Lessons.gq_of(g, "📖"); var k := Rich.plain(str(c["text"]))
		if not _idx.has(k): _idx[k] = c
	return _idx

# returns how many saved mistakes were refreshed; anything it can't match (city words, drills) is left as it was
static func refresh_missed(save: Dictionary) -> int:
	if not (save.get("missed") is Array): return 0
	var idx := _index(); var n := 0
	for m in save["missed"]:
		if not (m is Dictionary) or not (m.get("q") is Dictionary): continue
		var q: Dictionary = m["q"]
		var t := Rich.plain(str(q.get("text", "")))
		t = str(ALIAS.get(t, t))
		if not idx.has(t): continue
		var cur: Dictionary = idx[t]
		var before := JSON.stringify(q)
		for f in FIELDS:
			if cur.has(f): q[f] = Rich.to_html(cur[f]) if f == "expl" and cur[f] is String else cur[f]
			elif f != "kind": q.erase(f)
		q["text"] = Rich.to_html(str(cur["text"]))
		if not q.has("u") and cur.has("u"): q["u"] = cur["u"]
		m["k"] = str(q["text"]) + "|" + " ".join(q.get("words", []) if q.get("words") is Array else [])
		if JSON.stringify(q) != before: n += 1
	return n

# ---------------------------------------------------------------- C: contrast mini-drills
# [the situation, the sentence, right, wrong, the English, why, verb]
const DIMIS := [
	["👀 Torii watched it happen.", "Bandit simidi ___.", "yedi", "yemiş", "Bandit ate the simit (I saw it).", "She saw it herself → [b]-di[/b]: ye·di.", "ye- = eat"],
	["🍽️ Kaan only finds an empty plate and a guilty dog.", "Bandit simidi ___!", "yemiş", "yedi", "Bandit ate the simit, apparently!", "Nobody saw it; the empty plate says so → [b]-miş[/b]: ye·miş.", "ye- = eat"],
	["📱 A neighbour texts Torii about last night.", "Kaan balkonda dans ___!", "etmiş", "etti", "Kaan danced on the balcony, they say!", "She only heard about it → [b]-miş[/b]: et·miş.", "dans et- = dance"],
	["👀 Torii was right there, laughing.", "Kaan balkonda dans ___.", "etti", "etmiş", "Kaan danced on the balcony (I saw it).", "She saw it → [b]-di[/b]: et·ti (after t the d turns t).", "dans et- = dance"],
	["👟 Torii wakes up. Her shoe is in pieces.", "Bandit ayakkabımı ___!", "çiğnemiş", "çiğnedi", "Bandit chewed up my shoe (I just found it)!", "She didn't see it happen, she found what was left → [b]-miş[/b].", "çiğne- = chew"],
	["🌊 Torii writes about her own morning.", "Bu sabah denize ___.", "girdim", "girmişim", "I went into the sea this morning.", "It's her own morning, she knows it → [b]-di[/b]: gir·di·m.", "denize gir- = go into the sea"],
	["☎️ Kaan's mum tells Torii a story on the phone.", "Kaan çocukken çok ___.", "yaramazmış", "yaramazdı", "Kaan was very naughty as a kid, apparently.", "Torii wasn't there; his mum told her → [b]-mış[/b]: yaramaz·mış.", "yaramaz = naughty"],
	["👀 Torii saw the whole chase.", "Bandit kediyi ___.", "kovaladı", "kovalamış", "Bandit chased the cat (I saw it).", "She saw it → [b]-di[/b]: kovala·dı.", "kovala- = chase"],
]
# [the English (it says at / from / to), the sentence, right, wrong, wrong, why]
const CASES := [
	["Bandit is running in the park.", "Bandit park___ koşuyor.", "parkta", "parktan", "parka", "IN / AT = [b]-de / -da[/b]; after k it turns hard: park·ta."],
	["Torii left the house.", "Torii ev___ çıktı.", "evden", "evde", "eve", "OUT OF / FROM = [b]-den / -dan[/b]: ev·den. (çıkmak = to go out of somewhere.)"],
	["Kaan is waving from the balcony.", "Kaan balkon___ el sallıyor.", "balkondan", "balkonda", "balkona", "FROM = [b]-dan[/b]: balkon·dan. (balkonda = on the balcony.)"],
	["Torii is going to the sea.", "Torii deniz___ gidiyor.", "denize", "denizde", "denizden", "TO = [b]-e / -a[/b]: deniz·e."],
	["Bandit is sleeping on the sofa.", "Bandit kanepe___ uyuyor.", "kanepede", "kanepeden", "kanepeye", "ON / IN = [b]-de[/b]: kanepe·de. (To the sofa = kanepe·ye: a y slips in between two vowels.)"],
	["Kaan gave flowers to Torii.", "Kaan Torii'___ çiçek verdi.", "Torii'ye", "Torii'de", "Torii'den", "TO someone = [b]-e[/b]; Torii ends in a vowel, so a y slips in: Torii'·ye. Names keep the apostrophe."],
	["Bandit stole a sausage from the kitchen.", "Bandit mutfak___ sosis çaldı.", "mutfaktan", "mutfakta", "mutfağa", "FROM = [b]-dan[/b], hard after k: mutfak·tan. (To the kitchen = mutfa·ğa: the k goes soft before a vowel.)"],
	["Torii lives in Antalya.", "Torii Antalya'___ yaşıyor.", "Antalya'da", "Antalya'dan", "Antalya'ya", "IN = [b]-da[/b]: Antalya'·da."],
	["Kaan got a message from Torii.", "Kaan Torii'___ bir mesaj aldı.", "Torii'den", "Torii'de", "Torii'ye", "FROM someone = [b]-den[/b]: Torii'·den."],
	["Bandit ran to the door.", "Bandit kapı___ koştu.", "kapıya", "kapıda", "kapıdan", "TO = [b]-a[/b], with a y after the vowel: kapı·ya."],
]
# [a, its English, b, its English] — the only difference is ı/i or u/ü
const PAIRS := [
	["dış", "outside", "diş", "tooth"], ["kır", "countryside", "kir", "dirt"], ["kıl", "a hair", "kil", "clay"],
	["sınır", "border", "sinir", "nerve"], ["uç", "tip", "üç", "three"], ["un", "flour", "ün", "fame"],
	["duş", "shower", "düş", "dream"], ["kul", "servant", "kül", "ash"], ["tur", "tour", "tür", "kind (type)"],
]
const KINDS := {
	"dimis": {"pat": "di|miş", "u": 11, "t": "🔍 -Dİ / -MİŞ · SAW IT OR HEARD IT?", "b": "🔍 -di / -miş"},
	"case": {"pat": "de|den|e", "u": 2, "t": "📍 -DE / -DEN / -E · AT, FROM, TO", "b": "📍 -de / -den / -e"},
	"pairs": {"pat": "ı|i ü|u", "u": 1, "t": "👂 ı·i  ü·u · DOTS MATTER", "b": "👂 ı/i · ü/u"},
}

static func listening() -> bool: return Review.me != null and Review.me.can_listen()

static func contrast_q(kind: String, i := -1) -> Dictionary:
	var K: Dictionary = KINDS[kind]
	var q := {"kind": "mc", "a": 0, "pat": K["pat"], "u": K["u"], "pk": kind, "drill": true}     # drill: its own box, not the mistakes list
	match kind:
		"dimis":
			var e: Array = DIMIS[i if i >= 0 else randi() % DIMIS.size()]
			q.merge({"vis": "🔍", "text": "%s\n[b]%s[/b]  [color=#9a94a8](%s)[/color]\nSaw it (-di) or heard it / found it (-miş)?" % [e[0], e[1].replace("___", "[color=#7bf7ff]___[/color]"), e[6]],
				"opts": [e[2], e[3]], "tr": e[1].replace("___", e[2]), "en": e[4], "why": e[5], "expl": e[5]})
		"case":
			var e: Array = CASES[i if i >= 0 else randi() % CASES.size()]
			q.merge({"vis": "📍", "text": "\"%s\"\n[b]%s[/b]" % [e[0], e[1].replace("___", "[color=#7bf7ff]___[/color]")],
				"opts": [e[2], e[3], e[4]], "tr": fill_case(e), "en": e[0], "why": e[5], "expl": e[5]})
		_:
			var e: Array = PAIRS[i if i >= 0 else randi() % PAIRS.size()]
			var pick := randi() % 2 if i < 0 else 0
			var w: String = e[pick * 2]; var en: String = e[pick * 2 + 1]
			var o := ["%s (%s)" % [e[0], e[1]], "%s (%s)" % [e[2], e[3]]]
			q["a"] = pick
			var why := "[b]%s[/b] = %s, [b]%s[/b] = %s. %s" % [e[0], e[1], e[2], e[3],
				"ı (no dot) is said with relaxed lips, like the a in 'sofa'; i (dot) is 'ee'." if (e[0] as String).contains("ı") else "u is 'oo'; ü is 'ee' said with round lips, like French 'tu'."]
			q.merge({"vis": "👂", "tr": w, "en": en, "why": why, "expl": why, "opts": o})
			if listening():
				q.merge({"say": w, "listen": true, "text": "🔊 [b]Listen![/b] Which word did you hear?\n[font_size=14][color=#9a94a8](🔊 AGAIN plays it again)[/color][/font_size]"})
			else:
				q["opts"] = [e[0], e[2]]
				q["text"] = "Which one means [b]%s[/b]? Look at the dots!" % en.to_upper()
	return q

# the sentence with its blank filled (case items keep the stem before the blank)
static func fill_case(e: Array) -> String:
	var parts: PackedStringArray = (e[1] as String).split("___")
	var head := parts[0]; var stem := head.get_slice(" ", head.get_slice_count(" ") - 1)
	return head.substr(0, head.length() - stem.length()) + str(e[2]) + parts[1]

# a short set (4-5 items, different ones)
static func drill_set(kind: String, n := 5) -> Array:
	var size: int = {"dimis": DIMIS.size(), "case": CASES.size()}.get(kind, PAIRS.size())
	var ids := range(size); ids.shuffle()
	return ids.slice(0, mini(n, size)).map(func(i): return contrast_q(kind, i))

static func open_kinds(u: int) -> Array: return KINDS.keys().filter(func(k): return u >= int(KINDS[k]["u"]))

# one item for her due reviews / a revision: the contrast whose box is due (weakest first), only from reached units
static func due_q(u: int, now: int) -> Dictionary:
	var ks := open_kinds(u).filter(func(k): return Review.due("§" + str(KINDS[k]["pat"])) <= now)
	if ks.is_empty(): return {}
	ks.sort_custom(func(a, b): return Review.box("§" + str(KINDS[a]["pat"])) < Review.box("§" + str(KINDS[b]["pat"])))
	return contrast_q(ks[0])

# the goblin teacher: a miss about -di / -miş or the case endings gets two contrast items in his mini quiz
static func hoca_extra(q: Dictionary, u: int) -> Array:
	var pat := str(q.get("pat", "")); var txt := Rich.plain(str(q.get("tr", "")) + " " + str(q.get("text", "")))
	var kind := ""
	if pat in ["DI", "mIş", "di|miş"] or str(q.get("pk", "")) == "dimis": kind = "dimis"
	elif pat in ["DAn", "de|den|e"] or str(q.get("pk", "")) == "case": kind = "case"
	elif str(q.get("pk", "")) == "pairs": kind = "pairs"
	if kind == "" or u < int(KINDS[kind]["u"]): return []
	return drill_set(kind, 2)

# run a set from the word book (or a test)
static func run(kind: String, quiz: QuizUI, hud: Hud) -> void:
	if quiz == null or QuizUI.open: return
	var K: Dictionary = KINDS[kind]
	quiz.run(drill_set(kind, 5), func(score: Array):
		var r := score.count(true)
		if Lessons.me: Lessons.me.xp(4 * r)
		SaveBridge.write()
		if hud: hud.toast("%s — %d/%d right · +%d XP%s" % [K["b"], r, score.size(), 4 * r, "  Aferin! 👏" if r == score.size() else ""], 6.0),
		K["t"], true)
	Shops.tip("contrast", "🥊 KARŞILAŞTIR · CONTRAST DRILLS", ["Short drills that put two look-alike endings side by side: [b]-di[/b] (you saw it) vs [b]-miş[/b] (you heard it or found it), and [b]-de / -den / -e[/b] (at / from / to).",
		"The [b]ı/i ü/u[/b] drill is about the dots: %s" % ("you HEAR one word and pick it." if listening() else "this computer has no Turkish voice, so you READ it and pick the right meaning."),
		"They also come back now and then with your reviews. Open them any time: bag [b]I[/b] → 📚 → the drill buttons."])

# ---------------------------------------------------------------- C: on-time reviews
# called by lessons.gd after Review.mark said the item was answered inside its window
static func on_time(hud: Hud) -> void:
	SaveBridge.data["rvot"] = SaveBridge.get_i("rvot") + 1
	if Lessons.me: Lessons.me.xp(ON_TIME_XP)
	if hud and SaveBridge.get_i("rvot") % 5 == 1: hud.toast("⏰ Right on time! +%d XP for every review you answer while it's due (%d so far). Late is fine too, just no bonus." % [ON_TIME_XP, SaveBridge.get_i("rvot")], 5.0)

# ---------------------------------------------------------------- C: the diary
# per unit: [Turkish, English, why, who reacts, their Turkish, its English]
const DIARY := [
	["Bugün Bandit çok mutlu.", "Today Bandit is very happy.", "No word for 'is': [b]Bandit mutlu[/b] = Bandit is happy.", "🐶 Bandit", "Hav hav!", "Woof woof! (yes, very)"],
	["Bugün çok yorgunum.", "I'm very tired today.", "I am = [b]-(y)ım / -im / -um / -üm[/b]: yorgun·um.", "💗 Kaan", "Hadi uyu, canım.", "Go to sleep, my love."],
	["Bandit, lütfen otur ve bekle!", "Bandit, please sit and wait!", "A command is the bare verb: [b]otur![/b] [b]bekle![/b]", "🐶 Bandit", "Hav?", "Woof? (he does not sit)"],
	["Şimdi sahilde yürüyorum.", "I'm walking on the beach right now.", "Right now = [b]-iyor[/b]; yürü ends in a vowel: yürü·yor·um.", "💗 Kaan", "Ben de geliyorum!", "I'm coming too!"],
	["Bugün Kaan'la simit yedik.", "Today Kaan and I ate simit.", "Did it = [b]-di[/b]; we = -k: ye·di·k.", "🐶 Bandit", "Hav! Bana yok mu?", "Woof! None for me?"],
	["Yarın Bandit'le denize gideceğim.", "Tomorrow I'll go to the sea with Bandit.", "Will = [b]-ecek[/b]; git → gid before a vowel and k → ğ: gid·eceğ·im.", "🐶 Bandit", "Hav hav hav!", "Beach!!! (the one word he knows)"],
	["Her sabah çay içerim.", "I drink tea every morning.", "Every time = the [b]-r form[/b]: iç·er·im.", "💗 Kaan", "Ben kahve içerim.", "I drink coffee."],
	["Artık biraz Türkçe konuşabilirim.", "Now I can speak a little Turkish.", "Can = [b]-ebil / -abil[/b]: konuş·abil·ir·im.", "💗 Kaan", "Biraz mı? Çok iyi konuşuyorsun!", "A little? You speak really well!"],
	["Bandit'i yıkamalıyım.", "I have to wash Bandit.", "Must = [b]-meli / -malı[/b]: yıka·malı·yım. Bandit'i = Bandit as the object.", "🐶 Bandit", "Hav?!", "Woof?! (he's hiding under the sofa)"],
	["Yağmur yağarsa evde kalırım.", "If it rains, I stay home.", "If = [b]-se / -sa[/b] on the -r form: yağ·ar·sa.", "💗 Kaan", "Ben de gelirim.", "Then I'll come over."],
	["Bandit dün gece sosis çalmış!", "Bandit stole a sausage last night, apparently!", "Apparently / I found out = [b]-miş[/b]: çal·mış.", "🐶 Bandit", "Ben mi? Hav...", "Me? Woof... (he did it)"],
	["Kaan'ın yaptığı kahve çok güzel.", "The coffee Kaan made is really good.", "The coffee that Kaan made = [b]Kaan'ın yap·tığ·ı kahve[/b].", "💗 Kaan", "Teşekkürler, aşkım!", "Thanks, my love!"],
	["Dün akşam kitap okuyordum.", "Yesterday evening I was reading a book.", "Was doing = [b]-iyordu[/b]: oku·yor·du·m.", "🐶 Bandit", "Hav! Top!", "Woof! Ball! (he wanted to play)"],
	["Bandit beni çok güldürdü.", "Bandit made me laugh a lot.", "Make someone do it = [b]-dir[/b]: gül·dür·dü.", "🐶 Bandit", "Hav!", "Woof! (very proud)"],
	["Balıkçıdan taze balık aldım.", "I bought fresh fish from the fishmonger.", "The person who sells it = [b]-ci[/b]: balık·çı; from him = -dan.", "🐶 Bandit", "Hav! Balık!", "Woof! Fish!"],
	["Keşke Kaan şimdi burada olsaydı.", "I wish Kaan were here right now.", "If only = [b]keşke … -saydı[/b]: ol·sa·ydı.", "💗 Kaan", "Çok yakında geliyorum.", "I'm coming very soon."],
]

static func diary() -> Dictionary:
	if not (SaveBridge.data.get("diary") is Dictionary): SaveBridge.data["diary"] = {}
	return SaveBridge.data["diary"]

static func diary_q(u: int) -> Dictionary:
	var e: Array = DIARY[clampi(u, 1, 16) - 1]
	return {"kind": "order", "vis": "📔", "text": "📔 [b]Dear diary…[/b] Build today's line in Turkish:\n[b]\"%s\"[/b]" % e[1],
		"words": Array((e[0] as String).split(" ", false)), "tr": e[0], "en": e[1], "why": e[2], "expl": e[2], "u": u, "drill": true}

# 10.6: after a unit's last lesson or its revision the diary line is the LAST question of that same quiz (no popup in
# the middle of a quest); diary_done() saves it and shows the reaction when the quiz closes
static func diary_add(qs: Array, u: int) -> bool:
	if u < 1 or u > 16 or diary().has(str(u)): return false
	qs.append(diary_q(u))
	Shops.tip("diary", "📔 GÜNLÜK · TORII'S DIARY", ["After a unit's last lesson (or its revision) the quiz ends with one line for your diary: a Turkish sentence about your day, with that unit's grammar.",
		"Put the word tiles in order. Wrong is fine: the right sentence still goes in the diary.", "Read it again any time: bag [b]I[/b] → 📚 → 📔 GÜNLÜK. Click a line to hear it."])
	return true

static func diary_done(u: int, score: Array, hud: Hud) -> void:
	if score.is_empty() or diary().has(str(u)): return
	var e: Array = DIARY[clampi(u, 1, 16) - 1]
	var ok: bool = score[score.size() - 1] == true
	diary()[str(u)] = {"tr": e[0], "d": Time.get_date_string_from_system(), "ok": ok}
	if Lessons.me: Lessons.me.xp(15 if ok else 8)
	SaveBridge.write()
	if hud: hud.toast("📔 [b]%s[/b]\n%s: [b]%s[/b] [i](%s)[/i]\n[font_size=14][color=#9a94a8]Saved in your diary: I → 📚 → 📔 GÜNLÜK · +%d XP[/color][/font_size]" % [e[0], e[3], e[4], e[5], 15 if ok else 8], 9.0)

static func diary_write(u: int, quiz: QuizUI, hud: Hud) -> void:
	var qs := []
	if diary_add(qs, u): quiz.run(qs, func(score: Array): diary_done(u, score, hud), "📔 GÜNLÜK · DIARY · UNIT %d" % u)

# the diary page in the word book
static func page(ui: InventoryUI, body: Node) -> void:
	var D := diary()
	ui._rich(body, "[b]📔 GÜNLÜK · Torii's diary[/b]: [color=#ffd66b]%d[/color] of 16 days written. One line per unit, after its last lesson or revision. Click a line to hear it." % D.size(), 14, 840)
	for u in range(1, 17):
		var e: Array = DIARY[u - 1]
		if D.has(str(u)):
			var r: Dictionary = D[str(u)] if D[str(u)] is Dictionary else {}
			var b := ui._btn("U%d · %s   %s\n%s   %s: %s (%s)" % [u, str(r.get("d", "")), e[0], e[1], e[3], e[4], e[5]], func(): Tts.say(e[0]), Color("ffd66b"), 13)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.custom_minimum_size = Vector2(840, 0); body.add_child(b)
		else:
			ui._rich(body, "[color=#9a94a8]❔ Unit %d — not written yet.[/color]" % u, 13, 840)

# the drill buttons in the word book
static func buttons(ui: InventoryUI, body: Node) -> void:
	var u := Lessons.me.unit() if Lessons.me else maxi(1, SaveBridge.get_i("unit", 1))
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 8); body.add_child(hb)
	for k in KINDS:
		var K: Dictionary = KINDS[k]
		if u < int(K["u"]):
			var l := ui._rich(hb, "[color=#9a94a8]🔒 %s after Unit %d[/color]" % [K["b"], int(K["u"])], 13, 220); l.custom_minimum_size.x = 220
			continue
		var kk: String = k
		var b := ui._btn("🥊 %s" % K["b"], func():
			ui.close()
			if Lessons.me: run(kk, Lessons.me.quiz, Lessons.me.hud), Color("7bf7ff"), 13)
		hb.add_child(b)

static func guide() -> Dictionary:
	return {"id": "pekistir", "ic": "🥊", "n": "Drills and diary", "t": "PEKİŞTİR · DRILLS & DIARY", "l": [
		"[b]Contrast drills[/b] put two look-alike endings side by side: [b]-di[/b] (you saw it happen) vs [b]-miş[/b] (you heard it, or found what was left), and [b]-de[/b] (at) / [b]-den[/b] (from) / [b]-e[/b] (to). Open them in your bag: [b]I[/b] → 📚 → 🥊.",
		"[b]ı/i and ü/u[/b]: the dots change the word (dış = outside, diş = tooth). With a Turkish voice on the computer you hear a word and pick it; without one you read it.",
		"They come back with your reviews when they're due. Answering a review while it's due gives a small [b]⏰ on-time bonus[/b]; late never costs anything.",
		"[b]📔 Diary[/b]: after a unit's last lesson or its revision, build one Turkish line about your day with the word tiles. Bandit or Kaan answers. Read them all in the bag: 📚 → 📔 GÜNLÜK."],
		"x": ["Diary: [b]%d[/b] of 16 days written." % diary().size()]}

# ---------------------------------------------------------------- --teachcheck
static func check(L: Lessons) -> int:
	var bad := 0
	# A: an old saved miss with the pre-10.5 answers gets the fixed ones
	var fake := {"missed": [
		{"k": "I used to live here = Burada otur___|", "ok": 0, "q": {"kind": "fill", "vis": "✍️", "text": "I used to live here = Burada otur<b>___</b>", "answer": ["ardım", "urdum"], "expl": "-ardı"}},
		{"k": "Hello (informal) = ___|", "ok": 1, "q": {"kind": "fill", "text": "Hello (informal) = ___", "answer": ["merhaba"]}},
		{"k": "city|", "ok": 0, "q": {"kind": "mc", "text": "a city word nobody knows", "opts": ["a", "b"], "a": 0}}]}
	var n := refresh_missed(fake)
	var a0: Array = fake["missed"][0]["q"]["answer"]; var a1: Array = fake["missed"][1]["q"]["answer"]
	if n != 2 or a0.has("ardım") or not a0.has("urdum") or not a1.has("selam") or fake["missed"][2]["q"]["text"] != "a city word nobody knows" or int(fake["missed"][1]["ok"]) != 1:
		bad += 1; print("TEACHCHECK BAD refresh_missed ", n, " ", a0, " ", a1)
	print("TEACHCHECK migrate old misses: %d refreshed, otur___ now accepts %s" % [n, a0])
	for m in (SaveBridge.data.get("missed", []) as Array):          # a real save with an old miss in it: what did loading do?
		if m is Dictionary and m.get("q") is Dictionary and Rich.plain(str(m["q"].get("text", ""))).contains("otur___"):
			print("TEACHCHECK loaded save's old otur___ miss now accepts ", m["q"].get("answer"))
			if (m["q"].get("answer", []) as Array).has("ardım"): bad += 1; print("TEACHCHECK BAD loaded save still accepts oturardım")
	var real := SaveBridge.data.duplicate(true)
	print("TEACHCHECK base save misses refreshed again: %d (0 = already fresh on load)" % refresh_missed(real))
	# contrast drills: two options, the right one first, a real English and a why; the filled sentence is real
	for kind in KINDS:
		var size: int = {"dimis": DIMIS.size(), "case": CASES.size()}.get(kind, PAIRS.size())
		for i in size:
			var q := contrast_q(kind, i)
			var o: Array = q["opts"]
			if o.size() < 2 or o.count(o[int(q["a"])]) != 1 or str(q.get("en", "")) == "" or str(q.get("why", "")) == "" or Teach.same(str(q["tr"]), str(q["en"])):
				bad += 1; print("TEACHCHECK BAD contrast ", kind, " ", i, " ", q)
		print("TEACHCHECK contrast %s: %d items, e.g. %s → %s" % [kind, size, Rich.plain(str(contrast_q(kind, 0)["text"])).replace("\n", " / "), contrast_q(kind, 0)["opts"][0]])
	for e in CASES:
		var f := fill_case(e)
		if not f.contains(str(e[2])) or f.contains("___"): bad += 1; print("TEACHCHECK BAD case fill ", f)
	for e in DIMIS:
		if not str(e[1]).contains("___") or str(e[2]) == str(e[3]): bad += 1; print("TEACHCHECK BAD dimis ", e)
	for p in PAIRS:
		var a := Sehir.lower(str(p[0])); var b := Sehir.lower(str(p[2]))
		var diff := 0
		for i in a.length():
			if i < b.length() and a[i] != b[i]:
				diff += 1
				if not (a[i] + b[i]) in ["ıi", "iı", "uü", "üu"]: diff += 99
		if a.length() != b.length() or diff < 1 or diff > 2: bad += 1; print("TEACHCHECK BAD pair ", p)
	print("TEACHCHECK pairs: %s (Turkish voice here: %s)" % ["listening" if listening() else "reading", listening()])
	# gates: -di/-miş only once -miş is taught; due_q gives something for a unit-2 save
	if open_kinds(5).has("dimis") or not open_kinds(11).has("dimis") or not open_kinds(2).has("case"): bad += 1; print("TEACHCHECK BAD contrast gates ", open_kinds(5))
	if due_q(2, int(Time.get_unix_time_from_system()) + 99999999).is_empty(): bad += 1; print("TEACHCHECK BAD due_q gave nothing")
	if hoca_extra({"pat": "DAn"}, 2).size() != 2 or hoca_extra({"pat": "mIş"}, 5).size() != 0: bad += 1; print("TEACHCHECK BAD hoca_extra")
	# diary: 16 lines, tiles rebuild the sentence, English differs, each unit's grammar shows
	if DIARY.size() != 16: bad += 1; print("TEACHCHECK BAD diary size")
	for u in range(1, 17):
		var q := diary_q(u)
		if " ".join(q["words"]) != str(DIARY[u - 1][0]) or Teach.same(str(DIARY[u - 1][0]), str(DIARY[u - 1][1])) or str(DIARY[u - 1][2]) == "": bad += 1; print("TEACHCHECK BAD diary ", u)
	var LATER := [["(iyor|ıyor|uyor|üyor)", 4], ["(malı|meli)", 9], ["(acak|ecek|acağ|eceğ)", 6], ["(mış|miş|muş|müş)\\b", 11]]
	for u in range(1, 17):
		for pr in LATER:
			if u < int(pr[1]) and RegEx.create_from_string(str(pr[0])).search(Sehir.lower(str(DIARY[u - 1][0]))): bad += 1; print("TEACHCHECK BAD diary u", u, " uses later grammar")
	# on-time reviews: due now → bonus; not due yet → none; a late one (weeks) → none, and never a loss
	var tk := "§pekistir_test"; var srs := Review._srs(); var now := int(Time.get_unix_time_from_system())
	srs[tk] = [2, now - 60]; var t1 := Review.mark(tk, true)
	srs[tk] = [2, now + 9999]; var t2 := Review.mark(tk, true)
	srs[tk] = [2, now - 86400 * 30]; var t3 := Review.mark(tk, true)
	srs[tk] = [2, now - 60]; var t4 := Review.mark(tk, true, false)
	srs.erase(tk)
	if not t1 or t2 or t3 or t4: bad += 1; print("TEACHCHECK BAD on-time ", [t1, t2, t3, t4])
	print("TEACHCHECK on-time review: due %s, early %s, a month late %s, hinted %s" % [t1, t2, t3, t4])
	# personal sentences: every unit pool has Torii, Bandit or Kaan in it now
	var per := 0
	for k in L.data["POOLS"]:
		var mine := 0
		for q in L.data["POOLS"][k]:
			var t := str(q.get("tr", "")) + " " + str(q.get("q", "")) + " " + str(q.get("f", ""))
			if t.contains("Torii") or t.contains("Bandit") or t.contains("Kaan"): mine += 1
		per += mine
		if mine < 1: bad += 1; print("TEACHCHECK BAD no personal sentence in unit pool ", k)
	print("TEACHCHECK personal pool sentences (Torii / Bandit / Kaan): %d" % per)
	return bad

# ---------------------------------------------------------------- dev: --pekshots=DIR (windowed)
static func shots(L: Lessons, dir: String) -> void:
	var tree := L.get_tree(); var quiz := L.quiz; var hud := L.hud
	DirAccess.make_dir_recursive_absolute(dir)
	var shot := func(n: String):
		await tree.create_timer(.8).timeout
		await RenderingServer.frame_post_draw
		tree.root.get_viewport().get_texture().get_image().save_png(dir + "/" + n + ".png")
		print("PEKSHOT ", n)
	await tree.create_timer(2.0).timeout
	if Menus.me and Menus.me.title_up: Menus.me._continue()
	SaveBridge.data["gPatch"] = Menus.me.GAME_VER
	for i in 120:
		if Cutscene.busy(): Cutscene.me.end(true)
		if Menus.me: Menus.me.close_patch()
		hud.skip_say()
		if LevelUp.me: LevelUp.me.close_tip()
		await tree.process_frame
	L.new_words = -999; L.quiz_pend = false; L.pend = false
	var tp: Dictionary = SaveBridge.data["tips"] if SaveBridge.data.get("tips") is Dictionary else {}
	for t in ["hints", "learn", "contrast", "diary"]: tp[t] = 1
	SaveBridge.data["tips"] = tp
	if HocaGoblin.me: HocaGoblin.me.pend = {}; HocaGoblin.me.state = "busy"
	SaveBridge.data["unit"] = 11
	quiz.run([contrast_q("dimis", 4), contrast_q("case", 6), contrast_q("pairs", 1)], func(_s): pass, KINDS["dimis"]["t"], true)
	await tree.create_timer(.4).timeout
	await shot.call("p1_dimis")
	quiz._pick(0); await shot.call("p2_dimis_answered")
	await tree.create_timer(.5).timeout; quiz._go_on(); await tree.create_timer(.3).timeout
	await shot.call("p3_case")
	quiz._pick((int(quiz.cur["a"]) + 1) % 3); await shot.call("p4_case_wrong")
	quiz._go_on(); await tree.create_timer(.3).timeout
	await shot.call("p5_pairs")
	quiz._pick(0); await tree.create_timer(.6).timeout; quiz._go_on(); await tree.create_timer(.5).timeout
	diary_write(5, quiz, hud)
	await tree.create_timer(.4).timeout
	await shot.call("p6_diary_tiles")
	quiz.picked = (quiz.cur["words"] as Array).duplicate(); quiz.pool = []; quiz._draw_order(); quiz._submit_order()
	await shot.call("p7_diary_done")
	await tree.create_timer(.6).timeout; quiz._go_on(); await tree.create_timer(.6).timeout
	await shot.call("p8_diary_reaction")
	diary()["2"] = {"tr": DIARY[1][0], "d": "2026-12-12", "ok": true}
	var tk := "§de|den|e"; Review._srs()[tk] = [2, int(Time.get_unix_time_from_system()) - 30]
	if Review.mark(tk, true): on_time(hud)
	await shot.call("p9_on_time")
	InventoryUI.me.open("words"); InventoryUI.me._diary = false; InventoryUI.me.render()
	await shot.call("p10_book_buttons")
	InventoryUI.me._diary = true; InventoryUI.me.render()
	await shot.call("p11_diary_page")
	InventoryUI.me.close()
	tree.quit()
