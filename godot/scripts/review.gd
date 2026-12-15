# 8.5 · how the game teaches Turkish between lessons (godot/TURKCE.md, "Teaching methods"):
#   spaced repetition (Leitner boxes in the save: srs = {tr: [box 1-5, due unix time]}), a light one-question
#   review at calm moments (meaning / saying / LISTENING), small talk with passers-by (E), the word of the day,
#   unit tips, and the 📚 SÖZLÜK tab (inventory_ui.gd draws it from book_rows()).
# Save fields (all optional, old saves load as they are): srs {}, srsi 0 (INT paid for mastered words / 10),
#   rvset 1 (review prompts: 0 OFF, 1 SOME, 2 MORE), wotd "" (the day the word of the day was last spoken).
class_name Review
extends Node

static var me: Review
# 10.5: boxes 6 and 7 (3 weeks, 2 months): months of memory need gaps of weeks (Cepeda 2008). ★★★★★ is still box 5+.
const WAIT := [0, 600, 72000, 259200, 691200, 1814400, 5184000]     # seconds until due again after landing in box 1..7
const TOP := 7
const GAPS := [0.0, 300.0, 150.0]                   # rvset OFF / SOME / MORE: seconds between two reviews
const FIRST := 120.0                                # a quiet start after loading
const TAG := "🔁 HATIRLIYOR MUSUN? · REMEMBER THIS ONE?"

# one short tip per unit of the book (vowel harmony and the unit's suffix), all real Turkish
const TIPS := [
	"Question word [b]mi[/b] follows the vowel before it: var [b]mı[/b]? · iyi [b]mi[/b]? · yok [b]mu[/b]? · süt [b]mü[/b]?",
	"Personal endings follow vowel harmony too: Ben İngiliz[b]im[/b]. · Sen Türk [b]müsün[/b]? · Biz hazır[b]ız[/b].",
	"Commands: the bare stem says \"do it!\": [b]gel![/b] (come) · [b]bak![/b] (look). Polite: gel[b]in[/b], bak[b]ın[/b], lütfen.",
	"[b]-iyor[/b] = happening now, in 4 shapes: bak[b]ıyor[/b] · gel[b]iyor[/b] · oku[b]yor[/b] · gör[b]üyor[/b]. git → gid[b]iyor[/b].",
	"Past [b]-di[/b]: gel[b]dim[/b] (I came). After p ç t k f h s ş it turns hard: yap[b]tım[/b], iç[b]tim[/b].",
	"Future [b]-ecek / -acak[/b]: gel[b]eceğim[/b] (I'll come) · yap[b]acağız[/b]. The k turns soft (ğ) before a vowel.",
	"Polite asking: [b]Yardım eder misiniz?[/b] (would you help?) · [b]Bakar mısınız?[/b] (excuse me!)",
	"[b]-ebil[/b] = can: gel[b]ebilirim[/b] (I can come). Can't = [b]-eme[/b]: gel[b]emem[/b] (I can't come).",
	"[b]-meli[/b] = must: git[b]meliyim[/b] (I must go). sevmek takes -i: Deniz[b]i[/b] seviyorum (I love the sea).",
	"[b]-se / -sa[/b] = if: gelir[b]sen[/b] (if you come) · yağmur yağar[b]sa[/b] (if it rains).",
	"[b]-miş[/b] = so I hear: sakin[b]miş[/b] (it's quiet, apparently) · gel[b]miş[/b] (he's come, they say).",
	"[b]-en / -dik[/b] make \"who / that\": gel[b]en[/b] adam (the man who comes) · ara[b]dığınız[/b] numara (the number you called).",
	"[b]-iyordu[/b] = was doing: gel[b]iyordum[/b] (I was coming) · yağmur yağ[b]ıyordu[/b] (it was raining).",
	"[b]-dir[/b] = make someone do it: gül → gül[b]dür[/b] (make laugh) · yap → yap[b]tır[/b] (have it done).",
	"[b]-ci[/b] = the person: simit[b]çi[/b], balık[b]çı[/b]. [b]-lik[/b] = the thing: kitap[b]lık[/b] (bookcase), göz[b]lük[/b] (glasses).",
	"[b]-seydi[/b] = if only: bil[b]seydim[/b] (if I had known) · keşke gel[b]seydin[/b] (I wish you had come).",
]

# small talk with passers-by: {u: the unit it needs, tr/en: what they say, ok: [tr, en], bad: [[tr, en], [tr, en]]}
const TALK := [
	{"u": 1, "tr": "Merhaba! Nasılsın?", "en": "Hi! How are you?", "ok": ["İyiyim, teşekkürler. Sen nasılsın?", "I'm fine, thanks. How are you?"],
		"bad": [["Hoşça kal!", "Goodbye!"], ["Ekmek yok.", "There's no bread."]]},
	{"u": 1, "tr": "İyi günler!", "en": "Have a nice day!", "ok": ["Size de, teşekkürler!", "You too, thanks!"],
		"bad": [["Evet, var.", "Yes, there is."], ["Afiyet olsun!", "Enjoy your meal!"]]},
	{"u": 1, "tr": "Köpeğin çok tatlı!", "en": "Your dog is so cute!", "ok": ["Teşekkürler! Adı Bandit.", "Thanks! His name is Bandit."],
		"bad": [["Çok pahalı!", "Too expensive!"], ["Hayır, yok.", "No, there isn't."]]},
	{"u": 2, "tr": "Türk müsün?", "en": "Are you Turkish?", "ok": ["Hayır, ama Türkçe öğreniyorum!", "No, but I'm learning Turkish!"],
		"bad": [["Evet, saat üç.", "Yes, it's three o'clock."], ["Afiyet olsun!", "Enjoy your meal!"]]},
	{"u": 2, "tr": "Adın ne?", "en": "What's your name?", "ok": ["Benim adım Torii.", "My name is Torii."],
		"bad": [["Ben iyiyim.", "I'm fine."], ["Burası Antalya.", "This is Antalya."]]},
	{"u": 3, "tr": "Çay ister misin?", "en": "Would you like some tea?", "ok": ["Evet, lütfen! Teşekkür ederim.", "Yes, please! Thank you."],
		"bad": [["İyi geceler!", "Good night!"], ["Ben Türk değilim.", "I'm not Turkish."]]},
	{"u": 3, "tr": "Kolay gelsin!", "en": "May it be easy! (said to someone busy)", "ok": ["Sağ ol!", "Thanks!"],
		"bad": [["Ne kadar?", "How much?"], ["Hesap, lütfen.", "The bill, please."]]},
	{"u": 4, "tr": "Nereye gidiyorsun?", "en": "Where are you going?", "ok": ["Sahile gidiyorum.", "I'm going to the beach."],
		"bad": [["Dün gittim.", "I went yesterday."], ["Evet, gidiyor.", "Yes, he's going."]]},
	{"u": 5, "tr": "Saat kaç?", "en": "What time is it?", "ok": ["Saat üç.", "It's three o'clock."],
		"bad": [["Üç lira.", "Three lira."], ["Dün geldim.", "I came yesterday."]]},
	{"u": 6, "tr": "Yarın ne yapacaksın?", "en": "What will you do tomorrow?", "ok": ["Yarın denize gireceğim.", "Tomorrow I'll swim in the sea."],
		"bad": [["Dün denize girdim.", "Yesterday I swam in the sea."], ["Şu an denizdeyim.", "I'm in the sea right now."]]},
	{"u": 8, "tr": "Bisiklete binebilir misin?", "en": "Can you ride a bike?", "ok": ["Tabii, binebilirim!", "Sure, I can!"],
		"bad": [["Bisiklet kırmızı.", "The bike is red."], ["Dün bindim.", "I rode yesterday."]]},
	{"u": 9, "tr": "Antalya'yı seviyor musun?", "en": "Do you like Antalya?", "ok": ["Evet, çok seviyorum!", "Yes, I love it!"],
		"bad": [["Antalya'ya gideceğim.", "I'll go to Antalya."], ["Size de!", "You too!"]]},
]

# 9.5: what people say about the monsters: [tr, en, region id, kind] (assets/mobs/regions.json; --regioncheck keeps them
# true). Gossip, never a list: one line now and then instead of the question, or when she asks the same person again.
const HINTS := [
	["Ofislerin orada dikkat et, herkes zombi gibi.", "Careful by the offices, everyone is like a zombie.", "ofis", "zombie"],
	["Arka sokaklarda kekolar var. Çay içiyorlar, bela arıyorlar.", "There are kekos in the back streets. They drink tea and look for trouble.", "arka", "keko"],
	["Kulübe mi gidiyorsun? Oradaki kızlar çok kötü!", "Are you going to the club? The girls there are so mean!", "merkez", "thot"],
	["Gece parka gitme. Hayaletler var!", "Don't go to the park at night. There are ghosts!", "park", "ghost"],
	["Eski şehirde bir iskelet gördüm. Ok atıyor!", "I saw a skeleton in the old town. It shoots arrows!", "eski", "skeleton"],
	["Pazarda cüzdanına dikkat et. Scooter'lı adamlar var.", "Watch your wallet at the bazaar. There are men on scooters.", "carsi", "thug"],
	["Gece pazarda bir cin var. Dilek tutma!", "There is a jinn at the bazaar at night. Don't make a wish!", "carsi", "jinn"],
	["Köprünün karşısında mumyalar var. Emekli maaşı bekliyorlar.", "There are mummies across the bridge. They are waiting for their pension.", "bati", "mummy"],
	["Plajda ayakkabı giy. Akrep var!", "Wear shoes on the beach. There are scorpions!", "plaj", "scorpion"],
	["Havalimanında kimse sıra beklemiyor. Hepsi öküz!", "Nobody waits in line at the airport. They are all oxen!", "hava", "okuz"],
	["Yeşiltepe'de bahçem vardı. Öküzler geldi, bahçe bitti.", "I had a garden in Yeşiltepe. The oxen came, no more garden.", "mahalle", "okuz"],
	["Tepede yaşlı bir cadı yaşıyor. Burnu çok uzun!", "An old witch lives on the hill. Her nose is very long!", "tepe", "witch"],
	["Nehrin yanında çok kedi var. Balık istiyorlar.", "There are many cats by the river. They want fish.", "nehir", "cat"],
	["Geceleri limandan sesler geliyor. Kim var orada?", "At night there are sounds from the marina. Who is there?", "nehir", "ghost"],
	["Midtown'da kötü şoförler var. Yolda dikkat et!", "There are bad drivers in Midtown. Be careful on the road!", "orta", "driver"],
	["Yeni pazarda kediler balık çalıyor. Dikkat et!", "At the new market the cats are stealing fish. Be careful!", "kcad", "cat"],
	["Gece sinemada kimse yok ama film var. Hayaletler izliyor!", "At night nobody is in the cinema, but there is a film. The ghosts are watching!", "kcad", "ghost"],
	["Tapınakların orada cadılar var. Çay içme!", "There are witches by the shrines. Don't drink the tea!", "tapinak", "witch"],
]
var _hinted := {}           # passer-by instance id -> true: one piece of gossip each
var _last_hint := -1

var torii: CharacterBody3D
var hud: Hud
var quiz: QuizUI
var _t := 0.0
var _last := -1e9
var _tick := 0.0
var _right := 0
var _talk_cd := 0.0
var _talked := {}           # passer-by instance id -> true: one chat each per session
var _last_talk := -1
var _listen := -1           # -1 = not checked yet, 0 / 1
var force_kind := ""        # dev: always this kind

func setup(p: CharacterBody3D, h: Hud, q: QuizUI) -> void:
	me = self; torii = p; hud = h; quiz = q; name = "Review"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--reviewtest="): _dev_test.call_deferred(a.substr(13))

func _exit_tree() -> void:
	if me == self: me = null

# ---------------------------------------------------------------- the boxes
static func _srs() -> Dictionary:
	if not (SaveBridge.data.get("srs") is Dictionary): SaveBridge.data["srs"] = {}
	return SaveBridge.data["srs"]
static func _now() -> int: return int(Time.get_unix_time_from_system())
static func box(tr: String) -> int:
	var e = _srs().get(tr)
	return clampi(int(e[0]), 1, TOP) if e is Array and e.size() >= 1 and (e[0] is int or e[0] is float) else 1
static func due(tr: String) -> int:
	var e = _srs().get(tr)
	return int(e[1]) if e is Array and e.size() >= 2 and (e[1] is int or e[1] is float) else 0

# a word she just met: box 1, first review in a couple of minutes (not straight away)
static func met(tr: String) -> void:
	if not _srs().has(tr): _srs()[tr] = [1, _now() + 120]

# a quiz answer about this word, from anywhere (lessons.gd _on_answer reads q.srs). 10.5: credit = false when the answer
# leaned on a big hint (the split, letters, a wrong answer taken away) or only matched without the dots: it counts as
# "seen", the box stays and it comes back in 10 minutes. Keys starting with § are suffix patterns (§lAr), not words.
# 10.6: returns true when a right, unhinted answer came while the item was due and not long overdue (its window: the
# box's own wait, at least a day). lessons.gd pays a small on-time bonus for it; late or early never costs anything.
static func mark(tr: String, ok: bool, credit := true) -> bool:
	var b := box(tr)
	var d := due(tr); var now := _now()
	var on_time := ok and credit and _srs().has(tr) and d <= now and now - d <= maxi(86400, int(WAIT[b - 1]))
	if ok and not credit:
		_srs()[tr] = [b, _now() + 600]; return false
	b = mini(TOP, b + 1) if ok else maxi(1, b - 1)
	_srs()[tr] = [b, _now() + (WAIT[b - 1] if ok else 300)]
	if not ok: return false
	var mastered := 0
	for k in _srs(): if not str(k).begins_with("§") and box(str(k)) >= 5: mastered += 1
	var paid := SaveBridge.get_i("srsi")
	if mastered / 10 > paid:
		SaveBridge.data["srsi"] = paid + 1
		SaveBridge.data["int"] = SaveBridge.get_i("int") + 1
		if me and me.hud: me.hud.toast("🧠 +1 INT — %d words fully learned (★★★★★)! Every INT point is +8%% XP." % mastered, 7.0)
	return on_time

static func level() -> int: return clampi(SaveBridge.get_i("rvset", 1), 0, 2)
static func level_label() -> String: return "🔁 WORD REVIEW: %s" % ["OFF", "SOME", "MORE"][level()]
static func cycle_level() -> void: SaveBridge.data["rvset"] = (level() + 1) % 3

# every word she has met that the course can quiz (book words + the city words Sehir merged in)
static func met_words(every := false) -> Array:   # every: + words outside WORDS (the book only)
	if Lessons.me == null: return []
	var ws = SaveBridge.data.get("words", [])
	if not (ws is Array): return []
	var have := {}
	for w in ws: have[str(w)] = true
	# one entry per Turkish word (WORDS has a few twice, e.g. ev = house / home): the first, with any other meaning added
	var out := []; var at := {}
	for x in (Lessons.me.data.get("WORDS", []) as Array):
		var tr := str(x["tr"])
		if not have.has(tr): continue
		if not at.has(tr): at[tr] = out.size(); out.append(x); continue
		var f: Dictionary = out[at[tr]]; var en := str(x.get("en", ""))
		if en != "" and not (en.to_lower() in str(f.get("en", "")).to_lower()):
			f = f.duplicate(); f["en"] = "%s / %s" % [f.get("en", ""), en]; out[at[tr]] = f
	# 8.9: words she learnt from the city (Sehir cards) or a story line aren't in WORDS: list them too, so the
	# book shows every word the save (and the HUD's WORDS count) has
	for tr in (have.keys() if every else []):
		if at.has(tr): continue
		var e := Sehir.by_tr(tr)
		at[tr] = out.size()
		out.append({"tr": tr, "en": str(e.get("en", "…")), "e": str(e.get("e", "💬"))})
	return out

static func unit_tip(u := -1) -> String:
	if u < 1: u = Lessons.me.unit() if Lessons.me else maxi(1, SaveBridge.get_i("unit", 1))
	return "💡 [b]Unit %d[/b] · %s" % [u, TIPS[clampi(u, 1, 16) - 1]]

# ---------------------------------------------------------------- word of the day (the title screen)
static func wotd() -> Dictionary:
	if Lessons.me == null: return {}
	var day := Time.get_date_string_from_system()
	var pool := met_words()
	if pool.size() >= 5:
		pool.sort_custom(func(a, b): return box(a["tr"]) < box(b["tr"]) or (box(a["tr"]) == box(b["tr"]) and str(a["tr"]) < str(b["tr"])))
		pool = pool.slice(0, 12)
	else:
		pool = (Lessons.me.data.get("WORDS", []) as Array).filter(func(w): return int(w["t"]) == 1)
	if pool.is_empty(): return {}
	return pool[absi(day.hash()) % pool.size()]

static func wotd_line() -> String:
	var w := wotd()
	if w.is_empty(): return ""
	return "[center]☀️ [b]GÜNÜN KELİMESİ[/b] · word of the day:  %s [b][color=#ffd66b]%s[/color][/b] = %s\n[font_size=13][color=#b9b0d8]%s[/color][/font_size][/center]" % [
		w.get("e", ""), w["tr"], w["en"], unit_tip()]

# said out loud once a day, when the title screen comes up (the day is saved with her next save; the title never
# writes the save itself, so a brand-new player still gets a clean NEW GAME)
static func wotd_save_say() -> void:
	if Menus.me == null or not Menus.me.title_up: return
	wotd_say()
static func wotd_say() -> void:
	var day := Time.get_date_string_from_system()
	if str(SaveBridge.data.get("wotd", "")) == day: return
	var w := wotd()
	if w.is_empty(): return
	SaveBridge.data["wotd"] = day
	Tts.say(str(w["tr"]))

# ---------------------------------------------------------------- the light review
func _process(dt: float) -> void:
	_t += dt; _talk_cd -= dt; _tick -= dt
	if _tick > 0.0: return
	_tick = 1.0
	var g: float = GAPS[level()]
	if g <= 0.0 or _t < FIRST or _t - _last < g: return
	if not _calm(): return
	var e := pick()
	if e.is_empty(): _last = _t - g * .5; return       # nothing due: look again in a while
	ask(e)

func _calm() -> bool:
	if torii == null or not is_instance_valid(torii) or quiz == null: return false
	if Sehir.me == null or not Sehir.me._calm() or Sehir.me._fight(): return false
	if torii.get("on_bike") == true and float(torii.get("bspeed")) > 2.0: return false
	if Encounters.me and not Encounters.me.ev.is_empty(): return false      # no word quiz on top of a street event
	return torii.global_position.x < 400                 # abroad (Stockton) is English
# the weakest due word (box, then how long overdue); one of the first three, so it isn't always the same
func pick() -> Dictionary:
	var now := _now()
	var due_w := met_words().filter(func(w): return due(str(w["tr"])) <= now)
	if due_w.size() < 1 or met_words().size() < 4: return {}
	due_w.sort_custom(func(a, b): return box(a["tr"]) < box(b["tr"]) or (box(a["tr"]) == box(b["tr"]) and due(a["tr"]) < due(b["tr"])))
	return due_w.slice(0, 3).pick_random()

func can_listen() -> bool:
	if _listen < 0:
		_listen = 1 if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH) and DisplayServer.tts_get_voices().size() > 0 else 0
	return _listen == 1

# one 3-choice question about word entry e. kind: mean (TR → EN), say (EN → TR), listen (🔊 → EN)
func question(e: Dictionary, kind := "") -> Dictionary:
	if kind == "": kind = force_kind
	if kind == "":
		var r := randf()
		kind = "listen" if r < .35 and can_listen() else ("mean" if r < .7 else "say")
	var W: Array = Lessons.me.data.get("WORDS", [])
	var nots: Array = e.get("not", [])
	var same: Array = W.filter(func(w): return w["t"] == e["t"] and w["tr"] != e["tr"] and w["en"] != e["en"] \
		and not nots.has(w["tr"]) and not (w.get("not", []) as Array).has(e["tr"]))
	same.shuffle()
	var o := [e]
	for w in same:                                       # two wrong options that don't repeat each other (WORDS has twins)
		if o.size() >= 3: break
		if o.any(func(x): return x["tr"] == w["tr"] or x["en"] == w["en"]): continue
		o.append(w)
	var q := {"kind": "mc", "a": 0, "srs": str(e["tr"]), "review": true, "vis": str(e.get("e", "📖"))}
	match kind:
		"say":
			q["text"] = "How do you say \"[b]%s[/b]\" in Turkish?" % e["en"]
			q["opts"] = o.map(func(x): return x["tr"])
		"listen":
			q["vis"] = "🔊"; q["say"] = str(e["tr"]); q["listen"] = true
			q["text"] = "🔊 [b]Listen![/b] What does it mean?\n[font_size=14][color=#9a94a8](🔊 AGAIN plays it again)[/color][/font_size]"
			q["opts"] = o.map(func(x): return x["en"])
			q["expl"] = "🔊 %s = %s" % [e["tr"], e["en"]]
		_:
			q["say"] = str(e["tr"])
			q["text"] = "What does \"[b]%s[/b]\" mean?" % e["tr"]
			q["opts"] = o.map(func(x): return x["en"])
	return q

func ask(e: Dictionary, kind := "") -> void:
	_last = _t
	var n := Npc.find_near(torii.global_position, 9.0)
	if n and Fx.me and n.mode != "kaan":
		n.face(torii.global_position)
		Fx.me.label(n.global_position + Vector3(0, 2.3, 0), "Bu ne demek? 🤔", Color("ffd66b"), 2.5, true)
	quiz.run([question(e, kind)], _after, TAG)

func _after(score: Array) -> void:
	if not score.is_empty() and score[0] == true:
		_right += 1
		if _right % 3 == 0: hud.toast(unit_tip(), 9.0)
	SaveBridge.write()
	Shops.tip("review", "🔁 HATIRLA · REVIEW", ["Words you've met come back now and then, one question at a time — the ones you find hard come back sooner.",
		"Every 10 words you know by heart (★★★★★) give you [b]+1 INT[/b]. See them all in the bag: [b]I[/b] → [b]📚 SÖZLÜK[/b].",
		"Too many? PAUSE → [b]🔁 WORD REVIEW[/b]: OFF / SOME / MORE."])

# ---------------------------------------------------------------- small talk (main._interact asks last)
func try_talk(p: Node3D) -> bool:
	if _talk_cd > 0.0 or p.global_position.x > 400 or hud == null: return false
	var n := Npc.find_near(p.global_position, 2.2)
	if n == null or n.mode in ["kaan", "puppet"] or not n.has_meta("ambient"): return false   # 8.9: passers-by only
	_talk_cd = 1.0
	n.face(p.global_position)
	var id := n.get_instance_id()
	if not _hinted.has(id) and (_talked.has(id) or randf() < .3): _hinted[id] = true; _talked[id] = true; _hint(n); return true
	if _talked.has(id):
		if Fx.me: Fx.me.label(n.global_position + Vector3(0, 2.3, 0), "Görüşürüz! 👋 (see you!)", Color.WHITE, 2.5, true)
		return true
	var u := Lessons.me.unit() if Lessons.me else 1
	var pool := []
	for i in TALK.size(): if int(TALK[i]["u"]) <= u and i != _last_talk: pool.append(i)
	if pool.is_empty(): return false
	var i: int = pool.pick_random()
	_last_talk = i; _talked[id] = true
	var L: Dictionary = TALK[i]
	var opts: Array = [L["ok"]] + L["bad"]
	opts.shuffle()
	var who := "🙂 " + (n.npc_name if n.npc_name != "" else "Komşu (a neighbour)")
	Tts.say(L["tr"])
	hud.choose(who, "[b]%s[/b]\n[font_size=15][color=#9a94a8][i]%s[/i] · answer in Turkish:[/color][/font_size]" % [L["tr"], L["en"]],
		opts.map(func(o): return o[0]), func(k: int):
			if k < 0 or k >= opts.size(): return
			var ok: bool = opts[k] == L["ok"]
			Tts.say(opts[k][0])
			if ok:
				var gift := ""
				match randi() % 5:
					0: Shops.add_lira(10); gift = " · they slip you 10₺ 💰"
					1: if Shops.add_food("simit"): gift = " · they give you a simit 🥯"
				if Fx.me and is_instance_valid(n): Fx.me.label(n.global_position + Vector3(0, 2.3, 0), "😊", Color.WHITE, 2.0, true)
				hud.toast("✅ [b]%s[/b] = %s — they smile! +8 XP%s" % [L["ok"][0], L["ok"][1], gift], 7.0)
				if Lessons.me: Lessons.me.xp(8)
			else:
				if Fx.me and is_instance_valid(n): Fx.me.label(n.global_position + Vector3(0, 2.3, 0), "😄", Color.WHITE, 2.0, true)
				hud.toast("😅 \"%s\" (%s) — they laugh, kindly. Better: [b]%s[/b] (%s)" % [opts[k][0], opts[k][1], L["ok"][0], L["ok"][1]], 9.0)
			SaveBridge.write())
	return true

func _hint(n: Npc) -> void:
	var i := randi() % HINTS.size()
	if i == _last_hint: i = (i + 1) % HINTS.size()
	_last_hint = i
	Tts.say(HINTS[i][0])
	if Fx.me: Fx.me.label(n.global_position + Vector3(0, 2.3, 0), "%s\n(%s)" % [HINTS[i][0], HINTS[i][1]], Color("ffe9fb"), 5.0, true)

# ---------------------------------------------------------------- the word book (inventory_ui.gd's 📚 SÖZLÜK tab)
# rows weakest first: [tr, en, emoji, box]
static func book_rows() -> Array:
	var rows := met_words(true).map(func(w): return [str(w["tr"]), str(w["en"]), str(w.get("e", "")), box(str(w["tr"]))])
	rows.sort_custom(func(a, b): return a[3] < b[3] or (a[3] == b[3] and a[0] < b[0]))
	return rows

static func stars(b: int) -> String: return "★".repeat(mini(b, 5)) + "☆".repeat(maxi(0, 5 - b)) + "✦".repeat(maxi(0, b - 5))     # ✦ = the long boxes (3 weeks, 2 months)

# PAUSE → 📘 GUIDE
static func guide() -> Dictionary:
	var rows := book_rows()
	var m := rows.filter(func(r): return r[3] >= 5).size()
	return {"id": "review", "ic": "🔁", "n": "Remembering words", "t": "HATIRLA · REMEMBERING WORDS", "l": [
		"Words you've met come back now and then as [b]one quick question[/b] — only when it's calm. Hard ones come back sooner, easy ones days later. Some are 🔊 [b]listening[/b]: you hear the word and pick its meaning.",
		"Every right answer moves the word up a star (☆ → ★★★★★). Wrong just moves it down one — no damage.",
		"Every [b]10 words with five stars[/b] = [b]+1 INT[/b] (+8% XP each).",
		"Signs with a word you already know show it softly in gold when you stand by them.",
		"Press [b]E[/b] next to an ordinary passer-by for a little chat: answer in Turkish. Nice answers get a smile, XP and sometimes a gift.",
		"The [b]📚 SÖZLÜK[/b] tab in the bag ([b]I[/b]) lists every word you've met with its stars — click one to hear it. PAUSE → [b]🔁 WORD REVIEW[/b] sets how often: OFF / SOME / MORE."],
		"x": ["Words met: [b]%d[/b] · five stars: [b]%d[/b] · %s" % [rows.size(), m, level_label()]]}

# ---------------------------------------------------------------- dev: --reviewtest=DIR (shots, then quits)
func _dev_test(dir: String) -> void:
	var tree := get_tree()
	DirAccess.make_dir_recursive_absolute(dir)
	var shot := func(n: String):
		await tree.create_timer(.5).timeout
		if DisplayServer.get_name() == "headless": return          # no pictures without a window
		await RenderingServer.frame_post_draw
		tree.root.get_viewport().get_texture().get_image().save_png(dir + "/" + n + ".png")
		print("REVIEWTEST shot ", n)
	await tree.create_timer(2.0).timeout
	if Menus.me and Menus.me.title_up:
		print("REVIEWTEST wotd ", wotd().get("tr", "?"))
		await shot.call("rv_title")
		Menus.me._continue()
	SaveBridge.data["gPatch"] = Menus.me.GAME_VER          # no patch notes over the shots
	for i in 120:
		if Cutscene.busy(): Cutscene.me.end(true)
		if Menus.me: Menus.me.close_patch()
		hud.skip_say()
		if LevelUp.me: LevelUp.me.close_tip()
		await tree.process_frame
	if Lessons.me: Lessons.me.new_words = -999; Lessons.me.quiz_pend = false; Lessons.me.pend = false
	var ws: Array = SaveBridge.data.get("words", []) if SaveBridge.data.get("words") is Array else []
	for tr in ["güneş", "deniz", "kedi", "köpek", "ekmek", "su", "çay", "fırın"]:
		if not ws.has(tr): ws.append(tr)
	SaveBridge.data["words"] = ws
	print("REVIEWTEST met ", met_words().size(), " due ", met_words().filter(func(w): return due(str(w["tr"])) <= _now()).size(), " listen ", can_listen())
	torii.global_position = Vector3(-26, 1, 2); torii.set("velocity", Vector3.ZERO)
	for f in 10: await tree.physics_frame
	# 1-3: a review of each kind (answered right, then wrong for the last)
	for k in ["listen", "mean", "say"]:
		var e := pick()
		var b0 := box(str(e["tr"]))
		ask(e, k)
		await shot.call("rv_" + k)
		quiz._pick(int(quiz.cur["a"]) if k != "say" else (int(quiz.cur["a"]) + 1) % 3)
		await tree.create_timer(.4).timeout
		await shot.call("rv_" + k + "_fb")
		print("REVIEWTEST ", k, " ", e["tr"], " box ", b0, " -> ", box(str(e["tr"])), " hp ", torii.hp)
		while QuizUI.open: quiz._go_on(); await tree.process_frame
		for i in 30:
			hud.skip_say(); Menus.me.close_patch()
			if LevelUp.me: LevelUp.me.close_tip()
			await tree.process_frame
	# 4: small talk with a passer-by
	var n: Npc = null
	for x in Npc.all: if is_instance_valid(x) and x.mode not in ["kaan", "puppet"] and x.global_position.x < 400: n = x; break
	if n:
		torii.global_position = n.global_position + Vector3(1.4, .2, 0); torii.set("velocity", Vector3.ZERO)
		for f in 6: await tree.physics_frame
		_talk_cd = 0.0
		print("REVIEWTEST talk ", try_talk(torii))
		await shot.call("rv_talk")
		hud._pick_choice(0)
		await shot.call("rv_talk_done")
	# 5: a known sign shows its word softly
	for i in 60:
		hud.skip_say(); Menus.me.close_patch()
		if LevelUp.me: LevelUp.me.close_tip()
		await tree.process_frame
	torii.global_position = Vector3(-26, 1, 2)
	for f in 6: await tree.physics_frame
	var tp := torii.global_position
	Sehir.spot(tp + Vector3(1.2, 1.4, -1.5), "firin", "FIRIN")
	for i in 6:                     # a real sign she can't read yet would take the spot (📖 E · OKU wins): learn those
		await tree.create_timer(.3).timeout
		var c: Dictionary = Sehir.me.get("_cur")
		if c.is_empty(): break
		ws.append(str(Sehir.w(str(c["id"]))["tr"]))
	await tree.create_timer(.5).timeout
	await shot.call("rv_label")
	var kl = Sehir.me.get("_known_lbl")
	print("REVIEWTEST label ", kl != null and kl.visible, " ", kl.text if kl else "-", " cur=", Sehir.me.get("_cur").get("id", "-"))
	# 6: the word book
	if InventoryUI.me:
		InventoryUI.me.open("words")
		await shot.call("rv_book")
		InventoryUI.me.close()
	print("REVIEWTEST guide ", guide()["x"][0])
	print("REVIEWTEST done srs=", _srs().size(), " int=", SaveBridge.get_i("int"))
	tree.quit()
