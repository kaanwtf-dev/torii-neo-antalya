# The Turkish course, ported from 7.2: all 16 units of Teach Yourself Turkish, 3 lesson parts each.
# Every 5 kills a lesson is ready; it starts as soon as it's safe (no monster close, not racing on the
# bike). K tests out of it with 3 questions (3/3 = skipped, +20 XP). After a unit's 3 parts, lessons
# become revision. Words she meets are taught (toast + spoken) and every 4 new words there's a vocab
# quiz; from level 4 a grammar question can join it. Right answers +15 XP, wrong ones (8.7: no HP lost any more) go on
# the "missed" list (7.2's tavla replays it later). Progress lives in torii_save exactly like 7.2:
# lesson, lk, unit, ul, words, missed. A level-up saves at once; SKIP THIS LESSON (or K) tests out.
# Batch side: every quiz of 3+ questions ends with 7.2's score toast (perfect = +40 XP + full mana, nextQ),
# the missed list comes back as real questions (missed_qs: tavla's pre-game quiz, Old Soul's final test,
# rememberMiss/clearMiss), tavla_quiz_set() = tvQuizSet, and walking onto the beach / club / music spot teaches
# its words (zoneTeach). Answer sounds + red flash live in quiz_ui.gd; +10 mana per right answer in skills.gd.
class_name Lessons
extends Node

static var me: Lessons
var data := {}
var course: Array = []          # flattened UNITS: {u, ut, part, t, v, lines, qs}
var torii: CharacterBody3D
var hud: Hud
var quiz: QuizUI
var pend := false               # a lesson is ready
var active := false
var cur_lesson := {}
var skipping := false
var quiz_pend := false
var new_words := 0

func setup(p: CharacterBody3D, h: Hud, q: QuizUI) -> void:
	me = self; torii = p; hud = h; quiz = q
	data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/lessons/turkish.json"))
	for u in data["UNITS"]:
		var part := 0
		for l in u["ls"]:
			part += 1
			var L: Dictionary = l.duplicate(); L["u"] = int(u["n"]); L["ut"] = u["tt"]; L["part"] = part
			course.append(L)
	quiz.answered.connect(_on_answer)
	hud.skip_btn.pressed.connect(_skip_clicked)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--teachtest="): _teach_test.call_deferred(a.substr(12))
		if a == "--teachcheck": _teach_check.call_deferred()
		if a.begins_with("--hintshots="): _hint_shots.call_deferred(a.substr(12))
		if a.begins_with("--learnshots="): _learn_shots.call_deferred(a.substr(13))
		if a.begins_with("--pekshots="): Pekistir.shots.call_deferred(self, a.substr(11))

func _skip_clicked() -> void:
	if (active or pend) and not skipping and not _boxed(): try_skip()

# a call, a choice or the save screen is up: K waits (in 7.2 those take the keyboard too)
func _boxed() -> bool:
	return Overlay.is_open("say") or Overlay.is_open("choice") or Overlay.is_open("save")

# ---- save fields (same names as 7.2) ----
func _gi(k: String, d := 0) -> int: return SaveBridge.get_i(k, d)
func _words() -> Array: return SaveBridge.data.get("words", [])
func unit() -> int: return max(1, _gi("unit", 1))
func unit_lessons(u: int) -> Array: return course.filter(func(L): return L["u"] == u)

func xp(n: int) -> void:
	var up := Stats.gain_xp(n)                  # INT, gear and focus bonuses like 7.2's gainXP; LevelUp shows it
	if up and LevelUp.me == null:
		hud.banner("LEVEL %d ✨" % SaveBridge.get_i("lvl", 1))
		torii.max_hp = SaveBridge.get_i("mh", 100); torii.heal_full()
		SaveBridge.write()                  # 7.2's levelUpShow() saves: a level earned from kills is never lost

# ---- every 5 kills (lessonTick) ----
func lesson_tick() -> void:
	SaveBridge.data["lk"] = _gi("lk") + 1
	if _gi("lk") >= kills_needed():
		SaveBridge.data["lk"] = 0; pend = true
		hud.toast("📖 New Turkish lesson ready — or press [K] to test out of it with 3 questions", 6.0)

# 10.8: 5 kills while she still has new lessons in her unit; once all three are done the revisions come every 11
const REV_KILLS := 11
func kills_needed() -> int:
	return REV_KILLS if _gi("ul") >= unit_lessons(unit()).size() and unit_lessons(unit()).size() > 0 else 5

# 10.8: a unit's scene replays at most once a day (save scd {unit: date}, default {})
static func scene_today(u: int) -> bool:
	var d = SaveBridge.data.get("scd")
	return d is Dictionary and str((d as Dictionary).get(str(u), "")) == Time.get_date_string_from_system()
static func scene_seen(u: int) -> void:
	if not (SaveBridge.data.get("scd") is Dictionary): SaveBridge.data["scd"] = {}
	SaveBridge.data["scd"][str(u)] = Time.get_date_string_from_system()

func safe() -> bool:
	if Overlay.any() or torii.hp <= 0: return false
	if torii.on_bike and torii.bspeed > 4: return false
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.global_position.distance_squared_to(torii.global_position) < 150: return false
	return true

var _zone_t := 0.0
func _process(dt: float) -> void:
	_zone_t -= dt
	if _zone_t <= 0: _zone_t = .5; _zone_teach()
	hud.skip_btn.visible = (active or pend) and not skipping       # 7.2's updateSkipBtn()
	if pend and not skipping and safe():
		pend = false; next_lesson()
	elif quiz_pend and safe():
		quiz_pend = false; new_words = 0; _vocab_quiz()

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_K and (active or pend) and not skipping and not quiz.qskip.visible and not _boxed():
		try_skip(); get_viewport().set_input_as_handled()

# ---- a lesson (nextLesson / startLessonBody) ----
func next_lesson() -> void:
	var ls := unit_lessons(unit())
	if ls.is_empty(): return
	var ul := _gi("ul")
	if ul >= ls.size():
		var L2: Dictionary = ls.pick_random()
		hud.toast("📖 Unit %d pratiği (%s) — you've had all three lessons, so this is revision." % [unit(), Teach.topic(unit())], 6.0)
		var rev := func():
			var rq: Array = Sehir.mix(build_session(L2).slice(0, 6))      # Sehir.mix: a city word she learned leads it
			var cq := Pekistir.due_q(unit(), int(Time.get_unix_time_from_system()))     # 10.6: + a contrast drill when one is due
			if not cq.is_empty(): rq.append(cq)
			var du := unit(); var dy := Pekistir.diary_add(rq, du)           # 10.6: + the unit's diary line, once
			quiz.run(rq, func(_s):
				if dy: Pekistir.diary_done(du, _s, hud)
				xp(20); SaveBridge.write()
				hud.toast("✍️ Revision done — +20 XP · Unit %d %s %d%%. Finish Kaan's mission to reach Unit %d." % [unit(), Teach.bar(Teach.mastery(unit())), Teach.mastery(unit()), unit() + 1], 7.0),
				"✍️ UNIT %d REVISION" % unit(), true)
		var dl := Teach.dialogue(unit())
		if dl.is_empty() or scene_today(unit()): rev.call()          # 10.8: the scene replays once a day per unit (was: half the revisions)
		else: scene_seen(unit()); quiz.show_dialogue(dl, rev)
		return
	var L: Dictionary = ls[ul]
	SaveBridge.data["ul"] = ul + 1
	SaveBridge.data["lesson"] = max(_gi("lesson"), course.find(L) + 1)
	cur_lesson = L; active = true
	hud.banner("📖 UNIT %d · part %d/3\n[font_size=18]\"%s\" — %d/3 of this unit[/font_size]\n[font_size=14]%s[/font_size]" % [L["u"], L["part"], L["t"], L["part"], Teach.topic(int(L["u"]))])
	Bus.emit_ev("sfx", {"name": "ding"})
	_lesson_body(L)

func _lesson_body(L: Dictionary) -> void:
	var lines: Array = ["[b]%s %s[/b]" % [L["v"], L["t"]]]
	lines.append_array(L["lines"])
	var go := func():
		var qs := build_session(L)
		var dy := int(L["part"]) >= unit_lessons(int(L["u"])).size() and Pekistir.diary_add(qs, int(L["u"]))     # 10.6: the last lesson ends with the diary line
		quiz.run(qs, func(score):
			if dy: Pekistir.diary_done(int(L["u"]), score, hud)
			xp(25); var rw := _reward(); _finish_lesson()
			hud.toast("🎓 Unit %d, part %d complete! +25 XP · %s · mastery %s %d%%" % [L["u"], L["part"], rw, Teach.bar(Teach.mastery(L["u"])), Teach.mastery(L["u"])], 7.5),
			"📖 UNIT %d · PART %d/3" % [L["u"], L["part"]])
	var dl := Teach.dialogue(L["u"])
	quiz.show_lesson("📖 UNIT %d (%d/3) — %s" % [L["u"], L["part"], L["ut"]], lines, func():
		if L["part"] == 1 and not dl.is_empty(): scene_seen(int(L["u"])); quiz.show_dialogue(dl, go)     # 8.7: the unit's scene, then the quiz
		else: go.call())

func _finish_lesson() -> void:
	active = false; cur_lesson = {}; SaveBridge.write()

func _reward() -> String:
	match randi() % 4:
		0:
			torii.hp = min(torii.max_hp, torii.hp + 30); torii.hp_changed.emit(torii.hp, torii.max_hp)
			if Fx.me: Fx.me.flash("heal")
			return "+30 HP ❤"
		1: SaveBridge.data["lira"] = _gi("lira") + 45; Bus.emit_ev("lira", {"delta": 45}); Bus.emit_ev("sfx", {"name": "coin"}); return "+45₺ 💰"
		2: SaveBridge.data["ammo"] = _gi("ammo") + 2; Bus.emit_ev("sfx", {"name": "cash"}); return "+2 nazar beads 🧿"
		_:
			if torii.has_method("add_mana"): torii.add_mana(float(torii.max_mana))
			return "mana fully restored 🔮"

# nextQ's end of queue: every quiz with more than 2 questions (quiz_ui.gd calls it; skipped quizzes don't)
func summary(score: Array) -> void:
	if score.size() <= 2: return
	var right := score.count(true)
	hud.toast("📊 Quiz done: %d/%d correct%s" % [right, score.size(),
		" — MÜKEMMEL! Perfect! 🌟" if right == score.size() else (" — Aferin! 👏" if right >= score.size() * .7 else " — keep going, you'll get it 💪")], 7.0)
	if right == score.size():
		xp(40)
		if torii.has_method("add_mana"): torii.add_mana(float(torii.max_mana))
		Bus.emit_ev("sfx", {"name": "fanfare"})

# ---- K: prove you already know it with 3 questions (trySkipLesson) ----
func try_skip() -> void:
	var started := active
	var L: Dictionary = cur_lesson
	if not started:
		var ls := unit_lessons(unit())
		if _gi("ul") >= ls.size(): return
		L = ls[_gi("ul")]
	skipping = true; pend = false
	var qs: Array = build_session(L); qs.shuffle()
	quiz.run(qs.slice(0, 3), func(score):
		skipping = false
		if score.count(true) >= 3:
			if not started:
				SaveBridge.data["ul"] = _gi("ul") + 1; SaveBridge.data["lesson"] = _gi("lesson") + 1
			xp(20); hud.banner("⏭ LESSON SKIPPED")
			hud.toast("⏭ Skipped Unit %d part %d — 3/3 correct. +20 XP. Aferin! 👏" % [L["u"], L["part"]], 7.5)
			_finish_lesson()
		else:
			hud.toast("📖 Got %d/3 — close, but let's go through this one properly." % score.count(true), 6.5)
			if started: _lesson_body(L)
			else: pend = true,
		"⏭ SKIP TEST · 3 QUESTIONS")

# ---- buildSession: the lesson's own questions, then the unit pool; 10, shuffled, no repeats ----
func build_session(L: Dictionary) -> Array:
	var out := []; var seen := {}
	var push := func(q: Dictionary):
		var key: String = str(q.get("q", q.get("f", " ".join(q.get("w", [])))))
		if key == "" or seen.has(key): return
		seen[key] = true
		var c := convert_q(q, L["v"])
		if not c.is_empty(): out.append(c)
	for q in L.get("qs", []): push.call(q)
	var pool: Array = data["POOLS"].get(str(L["u"]), []).duplicate(); pool.shuffle()
	for q in pool: push.call(q)
	out.shuffle()
	var u: int = L["u"]
	for q in out: q["u"] = u
	# 8.7 (TURKCE.md "Teaching methods (8.7)"): 5 of the lesson's own, 2 suffix drills for this unit's grammar,
	# the scene's line built from tiles, and 2 interleaved: words due for review (typed recall once they're known
	# a bit), else a question from an earlier unit. Shuffled together.
	var own := out.slice(0, 5); var rest := out.slice(5)
	var mix := []
	for k in 2: mix.append(Teach.drill(u, k))
	var bq := Teach.build_q(u)
	if not bq.is_empty(): mix.append(bq)
	var now := int(Time.get_unix_time_from_system())
	var due := Review.met_words().filter(func(w): return Review.due(str(w["tr"])) <= now)
	due.sort_custom(func(a, b): return Review.box(a["tr"]) < Review.box(b["tr"]))
	for w in due.slice(0, 2):
		if Review.box(str(w["tr"])) >= 2: mix.append(Teach.recall_q(w))
		elif Review.me: mix.append(Review.me.question(w, "say"))
	var guard := 0
	while mix.size() < 5 and u > 1 and guard < 6:
		guard += 1
		var pu := randi_range(1, u - 1)
		var pp: Array = data["POOLS"].get(str(pu), [])
		if pp.is_empty(): continue
		var before := out.size(); push.call(pp.pick_random())
		if out.size() == before: continue
		var q2: Dictionary = out.pop_back()
		q2["u"] = pu; q2["vis"] = "🔁"; mix.append(q2)
	own.append_array(mix)
	if own.size() < 10: own.append_array(rest.slice(0, 10 - own.size()))
	own.shuffle()
	return own.slice(0, 10)

# a turkish.json question as a quiz item. 9.8: tr / en (the Turkish line and its English), y (why: the rule),
# p (a picture hint), s (the answer split root·suffix) ride along; word order now shows the English to build.
static func convert_q(q: Dictionary, v: String) -> Dictionary:
	var out := {}
	if q.has("o"): out = {"kind": "mc", "vis": v, "text": q["q"], "opts": q["o"], "a": int(q.get("a", 0)), "expl": q.get("x", "")}
	elif q.has("f"): out = {"kind": "fill", "vis": "✍️", "text": q["f"].replace("___", "[b][color=#7bf7ff]___[/color][/b]"), "answer": q["a"], "expl": q.get("x", "")}
	elif q.has("w"):
		var t := "Put the sentence in the correct Turkish order:"
		if str(q.get("en", "")) != "": t = "Build it in Turkish: [b]\"%s\"[/b]" % q["en"]
		out = {"kind": "order", "vis": "🔤", "text": t, "words": q["w"], "expl": q.get("x", "")}
	else: return {}
	for k in [["tr", "tr"], ["en", "en"], ["y", "why"], ["p", "pic"], ["s", "split"]]:
		if str(q.get(k[0], "")) != "": out[k[1]] = q[k[0]]
	return out

# ---- every answer (finishQ) ----
# The missed list keeps 7.2's own format (rememberMiss): HTML text, key = text + "|" + the words. Keys are
# compared with the markup stripped, so 7.2 and Godot clear each other's entries.
func _on_answer(ok: bool, q: Dictionary) -> void:
	var entry := {}
	for f in ["kind", "vis", "text", "opts", "a", "expl", "answer", "words", "tr", "en", "why", "pic", "split", "u"]:      # 10.0: + u, so a replay knows the unit
		if q.get(f) != null: entry[f] = Rich.to_html(q[f]) if (f == "text" or f == "expl") and q[f] is String else q[f]
	var key: String = str(entry.get("text", "")) + "|" + " ".join(q.get("words", []))
	var plain := Rich.plain(key)
	var missed: Array = SaveBridge.data["missed"] if SaveBridge.data.get("missed") is Array else []
	# 10.5: an answer that leaned on a big hint, the retry or matched only without the dots = seen, not learned
	var credit: bool = not q.get("gave", false)
	var on_time := false                                                 # 10.6: a due review answered in its window
	if q.get("srs") is String: on_time = Review.mark(q["srs"], ok, credit) or on_time        # 8.5: the word's Leitner box
	if q.get("pat") is String: on_time = Review.mark("§" + str(q["pat"]), ok, credit) or on_time    # 10.5: the suffix pattern has its own box
	if on_time: Pekistir.on_time(hud)
	if q.get("u") is int: Teach.mark(q["u"], ok)               # 8.7: the unit's mastery %
	var day := Time.get_date_string_from_system()
	if ok:
		var x := QuizUI.xp_for(int(q.get("hints", 0)))           # 9.8: hints lower the reward a little, never below 6
		xp(x / 2 if q.get("almost", false) else x)
		# 10.5: a mistake leaves the list after TWO right answers on different days (one right answer seconds after
		# the goblin showed it isn't learning yet). Old entries without the fields start at 0.
		if credit:
			for m in missed:
				if m is Dictionary and Rich.plain(str(m.get("k", ""))) == plain and str(m.get("d", "")) != day:
					m["ok"] = int(m.get("ok", 0)) + 1; m["d"] = day
			missed = missed.filter(func(m): return not (m is Dictionary and Rich.plain(str(m.get("k", ""))) == plain and int(m.get("ok", 0)) >= 2))
	elif not q.get("review", false) and not q.get("drill", false):   # 8.7: no HP lost, ever; drills are endless, not "missed"
		var had := false
		for m in missed:
			if m is Dictionary and Rich.plain(str(m.get("k", ""))) == plain: m["ok"] = 0; had = true
		if not had:
			missed.append({"k": key, "q": entry, "ok": 0, "d": day})
			if missed.size() > 40:           # 10.5: full: drop the one closest to learned, not simply the oldest
				var best := 0; var top := -1
				for i in missed.size():
					var k := int((missed[i] as Dictionary).get("ok", 0)) if missed[i] is Dictionary else 99
					if k > top: top = k; best = i
				missed.remove_at(best)
	SaveBridge.data["missed"] = missed

# ---- words (teach) and the vocab quiz every 4 new ones (maybeQuiz) ----
# card = {tr, en, e} to show instead of the WORDS entry (Sehir: the city's meaning of a word the book also has)
func teach(tr: String, card := {}) -> void:
	var words := _words()
	if words.has(tr): return
	var w = card if not card.is_empty() else null
	if w == null:
		for x in data["WORDS"]:
			if x["tr"] == tr: w = x; break
	if w == null: return
	words.append(tr); SaveBridge.data["words"] = words
	Review.met(tr)
	var trick := Mnemo.for_word(tr)               # 10.5: a memory trick on first contact, when there is one
	hud.toast("%s  %s = %s 🇹🇷%s" % [w["e"], String(w["en"]).to_upper(), w["tr"], ("\n[font_size=15][color=#ffb3e6]🤪 %s[/color][/font_size]" % trick) if trick != "" else ""], 9.0 if trick != "" else 7.5)
	Tts.say(w["tr"]); xp(3)
	new_words += 1
	if new_words >= 4: quiz_pend = true

func _vocab_q(pool: Array) -> Dictionary:
	var target: Dictionary = pool.pick_random()
	var same: Array = data["WORDS"].filter(func(w): return w["t"] == target["t"] and w != target)
	if target.has("not"): same = same.filter(func(w): return not (target["not"] as Array).has(w["tr"]) and not (w.get("not", []) as Array).has(target["tr"]))     # 8.3 city words: no second right answer
	# 10.3: three DIFFERENT wrong answers. The old "pick at random until there are 3" never ended when the pool had 3+
	# entries but fewer than 3 different ones (two equal word entries): the game froze mid-fight when that quiz came up.
	var dis := []; var seen := {str(target["tr"]): true, str(target["en"]): true}
	same.shuffle()
	for c in same:
		if dis.size() >= 3: break
		if seen.has(str(c["tr"])) or seen.has(str(c["en"])): continue
		seen[str(c["tr"])] = true; seen[str(c["en"])] = true; dis.append(c)
	var en := randf() < .5
	var o := [target] + dis
	var q := {"kind": "mc", "vis": target["e"], "a": 0, "srs": str(target["tr"]),
		"text": ("How do you say \"[b]%s[/b]\" in Turkish?" % target["en"]) if en else ("What does \"[b]%s[/b]\" mean?" % target["tr"]),
		"opts": o.map(func(x): return x["tr"] if en else x["en"])}
	if not en: q["say"] = target["tr"]          # 8.5: "how do you say X?" no longer reads the answer out
	else: q["hard"] = Teach.recall_q(target)    # 8.7: on a streak she types it instead
	return q

func _vocab_quiz() -> void:
	var learned: Array = data["WORDS"].filter(func(w): return _words().has(w["tr"]))
	var pool: Array = learned if learned.size() >= 5 else data["WORDS"].filter(func(w): return w["t"] == 1)
	var qs := [_vocab_q(pool)]
	if _gi("lvl", 1) >= 4 and randf() < .45:
		qs.append(practice_q())          # 10.5: her own due grammar from units she has reached (it was a random GQ from any unit)
	quiz.run(qs, func(_s): SaveBridge.write())

# 10.5 (research rec 6): one question for a fight / a quick quiz, from what is due for HER, only from units she has
# reached: a mistake from her list, a suffix pattern whose box is due, a word she met that is due, else a question
# from a reached unit's pool. Spaced retrieval at low-stakes moments, mixed across units (interleaving).
func practice_q() -> Dictionary:
	var u := unit(); var now := int(Time.get_unix_time_from_system())
	var picks := []
	var ms := missed_qs(4).filter(func(q): return int(q.get("u", 1)) <= u if q.get("u") is int else true)
	if ms.size(): picks.append(ms.pick_random())
	var pats := []
	for k in range(1, u + 1):
		for d in (Teach.DRILLS.get(k, []) as Array):
			if Review.due("§" + str(d[1])) <= now: pats.append([k, d])
	pats.sort_custom(func(a, b): return Review.box("§" + str(a[1][1])) < Review.box("§" + str(b[1][1])))
	if pats.size():
		var pk: Array = pats.slice(0, 3).pick_random()
		picks.append(Teach.drill_of(pk[0], pk[1]))
	var due := Review.met_words().filter(func(w): return Review.due(str(w["tr"])) <= now)
	if due.size(): picks.append(_vocab_q([due.pick_random()]))
	var cq := Pekistir.due_q(u, now)                       # 10.6: a contrast drill (-di/-miş, -de/-den/-e, ı/i ü/u) when its box is due
	if not cq.is_empty(): picks.append(cq)
	if picks.is_empty():
		var pp: Array = data["POOLS"].get(str(randi_range(1, u)), [])
		if pp.size():
			var c := convert_q(pp.pick_random(), "✍️")
			if not c.is_empty(): picks.append(c)
	if picks.is_empty(): return _vocab_q(data["WORDS"].filter(func(w): return w["t"] == 1))
	return picks.pick_random()

# ---- the missed list as questions again (TRK-10). 7.2 stored HTML; the quiz box shows BBCode ----
func missed_qs(n := 99) -> Array:
	var out := []
	var missed: Array = SaveBridge.data["missed"] if SaveBridge.data.get("missed") is Array else []
	for m in missed:
		if not (m is Dictionary) or not (m.get("q") is Dictionary): continue
		var q: Dictionary = (m["q"] as Dictionary).duplicate(true)
		for f in ["text", "expl"]:
			if q.get(f) is String: q[f] = Rich.to_bb(q[f])
		if q.get("kind", "mc") == "mc" and not (q.get("opts") is Array): continue
		if q.get("kind") == "order" and not (q.get("words") is Array): continue
		if q.get("kind") == "fill" and q.get("answer") == null: continue
		out.append(q)
	out.shuffle()
	return out.slice(0, n)

static func qkey(q: Dictionary) -> String:
	return Rich.plain(str(q.get("text", ""))) + "|" + "".join(q.get("words", []) if q.get("words") is Array else [])

func vocab_q(pool: Array) -> Dictionary: return _vocab_q(pool)

func grammar_q() -> Dictionary:
	return gq_of(data["GQ"].pick_random(), "✍️")

# GQ[i] as a quiz question (the NPC grammar tutors' lesson quizzes, 7.2's runLesson)
func gq(i: int) -> Dictionary:
	return gq_of(data["GQ"][clampi(i, 0, data["GQ"].size() - 1)], "📖")

static func gq_of(g: Dictionary, v: String) -> Dictionary:
	var out := {"kind": "mc", "vis": v, "text": g["q"], "opts": g["opts"], "a": int(g["a"]), "expl": g.get("expl", "")}
	for k in [["tr", "tr"], ["en", "en"], ["y", "why"], ["p", "pic"], ["s", "split"]]:
		if str(g.get(k[0], "")) != "": out[k[1]] = g[k[0]]
	return out

# tvQuizSet(): 5 questions before every tavla game — her mistakes first, then lessons she has had, then words
func tavla_quiz_set() -> Array:
	var out := []; var used := {}
	var add := func(q: Dictionary):
		var k := qkey(q)
		if k == "|" or used.has(k) or out.size() >= 5: return
		used[k] = true; out.append(q)
	for q in missed_qs(): add.call(q)
	var seen: Array = course.slice(0, maxi(1, _gi("lesson")))
	seen.shuffle()
	for L in seen:
		if out.size() >= 5: break
		for q in build_session(L): add.call(q)
	var learned: Array = data["WORDS"].filter(func(w): return _words().has(w["tr"]))
	var pool: Array = learned if learned.size() >= 5 else data["WORDS"].filter(func(w): return w["t"] == 1)
	var guard := 0
	while out.size() < 5 and guard < 40:
		guard += 1; add.call(_vocab_q(pool))
	return out.slice(0, 5)

# zoneTeach(): the beach, the club strip and the music spot teach their words when she walks in
func _zone_teach() -> void:
	if torii == null or Overlay.any(): return
	var x := torii.global_position.x; var z := torii.global_position.z
	if x > 400: return                       # abroad
	if x > 102: teach("plaj"); teach("deniz"); teach("palmiye")
	if x > 84 and x < 100 and z > -26 and z < 22: teach("gece kulübü")
	var mx := x - 20; var mz := z - 62
	if mx * mx + mz * mz < 180: teach("müzik")

# ---------------------------------------------------------------- dev (8.7)
# --teachcheck: every unit's drills worked out, the known answers checked, every scene loads. Prints TEACHCHECK, quits.
func _teach_check() -> void:
	var bad := 0
	for c in [["ev", "lAr", "ler"], ["kız", "lAr", "lar"], ["park", "DAn", "tan"], ["ev", "DAn", "den"], ["hasta", "(y)Im", "yım"],
			["Türk", "(y)Im", "üm"], ["oku", "Iyor", "yor"], ["gör", "Iyor", "üyor"], ["yap", "DI", "tı"], ["gel", "DI", "di"],
			["oku", "(y)AcAk", "yacak"], ["simit", "CI", "çi"], ["yol", "CI", "cu"], ["göz", "lIk", "lük"], ["yap", "DIr", "tır"],
			["gül", "DIr", "dür"], ["oku", "sAydIm", "saydım"], ["gel", "sAydIm", "seydim"], ["süt", " mI", " mü"], ["oku", "Iyordu", "yordu"],
			["gel", "R", "ir"], ["yap", "R", "ar"], ["oku", "R", "r"], ["al", "R", "ır"], ["otur", "R", "ur"]]:
		var got := Teach.suffix(c[0], c[1])
		if got != c[2]: bad += 1; print("TEACHCHECK BAD ", c, " got ", got)
	for u in range(1, 17):
		for k in (Teach.DRILLS.get(u, [[]]) as Array).size():
			var q := Teach.drill(u, k)
			if (q["opts"] as Array).size() < 2 or (q["opts"] as Array).count(q["opts"][0]) != 1: bad += 1; print("TEACHCHECK BAD opts ", u, q["opts"])
		var d := Teach.dialogue(u); var b := Teach.build_q(u)
		if d.is_empty() or b.is_empty() or (d["l"] as Array).size() < 4: bad += 1; print("TEACHCHECK BAD dialogue ", u)
		print("TEACHCHECK u%d %s | %s | build %s" % [u, Rich.plain(str(Teach.drill(u, 0)["hard"]["answer"][0])), " / ".join(Teach.drill(u, 0)["opts"]), " ".join(b.get("words", []))])
	var s0 := build_session(course[3])
	print("TEACHCHECK session kinds ", s0.map(func(q): return str(q.get("kind")) + ("*" if q.get("drill", false) else "")), " u ", s0.map(func(q): return q.get("u", "-")))
	bad += Teach.sweep(data)                       # 9.8: every question has its English and a why
	var hp := 0; var hs := 0; var all := 0
	for u in range(1, 17):
		for q in (data["POOLS"].get(str(u), []) as Array):
			var c := convert_q(q, "📖"); all += 1
			if Teach.pic_of(c) != "": hp += 1
			if Teach.split_of(c).contains("·"): hs += 1
	print("TEACHCHECK hints: %d questions, %d with a picture, %d with a split" % [all, hp, hs])
	for k in [["1", 1], ["4", 0], ["13", 16]]:
		var c := convert_q(data["POOLS"][k[0]][k[1]], "📖")
		print("TEACHCHECK ladder %s | rule: %s | pic: %s | split: %s | letters: %s" % [Rich.plain(str(c["text"])), Rich.plain(Teach.nudge(c)), Teach.pic_of(c), Rich.plain(Teach.colour_split(Teach.split_of(c), true)).replace("\n", " "), Teach.letters(Teach.answer_text(c), 2)])
	var h := plan_check()
	if h != "": bad += 1; print("TEACHCHECK BAD hoca ", h)
	bad += data_check()
	bad += await noadv_check()
	bad += Pekistir.check(self)                    # 10.6: old misses, contrast drills, pairs, diary, on-time, personal lines
	print("TEACHCHECK bad=", bad)
	get_tree().quit()

# 10.5.1: no quiz answer moves on by itself. Answers a real quiz every way (wrong, the typed nudge, a typed miss,
# a typed right, a tile build), waits longer than the old auto-advance timers (8 s), checks the same question is
# still up; a key pressed inside the guard does nothing; E / Enter / Space / the NEXT button move on.
func noadv_check() -> int:
	var tree := get_tree(); var bad := 0
	var key := func(k: Key):
		var ev := InputEventKey.new(); ev.keycode = k; ev.pressed = true; quiz._unhandled_input(ev)
	var still := func(what: String, n: int, wait: float) -> int:
		await tree.create_timer(wait).timeout
		if not (QuizUI.open and quiz.lock and quiz.score.size() == n):
			print("TEACHCHECK BAD auto-advance after ", what, " open=", QuizUI.open, " lock=", quiz.lock, " answered=", quiz.score.size()); return 1
		return 0
	var mc := Teach.drill(1, 0); mc.erase("hard"); mc.erase("tiles")
	var ty: Dictionary = (Teach.drill(1, 0)["hard"] as Dictionary).duplicate(); var ty2 := ty.duplicate()
	var bq := Teach.build_q(1)
	_streak_off()
	quiz.run([mc, ty, ty2, bq], func(_s): pass, "NOADV CHECK")
	await tree.create_timer(.8).timeout
	quiz._pick((int(quiz.cur["a"]) + 1) % (quiz.cur["opts"] as Array).size())     # wrong
	key.call(KEY_E)                                                                  # inside the guard: nothing
	bad += await still.call("a wrong pick (+E inside the guard)", 1, 8.6)
	key.call(KEY_E)
	if quiz.lock or quiz.score.size() != 1: bad += 1; print("TEACHCHECK BAD E did not move on")
	await tree.create_timer(.8).timeout
	quiz.fill.text = "xyz"; quiz._submit_fill()                                      # the nudge: same question, no answer yet
	await tree.create_timer(1.0).timeout
	if quiz.lock or quiz.score.size() != 1 or not quiz.fill.visible: bad += 1; print("TEACHCHECK BAD the nudge moved on")
	quiz.fill.text = "xyz"; quiz._submit_fill(); key.call(KEY_ENTER)                 # a typed miss + the same Enter
	bad += await still.call("a typed miss (+Enter)", 2, 8.6)
	quiz.nextb.pressed.emit()
	if quiz.lock or quiz.score.size() != 2: bad += 1; print("TEACHCHECK BAD NEXT button did not move on")
	await tree.create_timer(.8).timeout
	var acc: Array = quiz.cur["answer"] if quiz.cur["answer"] is Array else [quiz.cur["answer"]]
	quiz.fill.text = str(acc[0]); quiz._submit_fill()                                 # typed right
	bad += await still.call("a typed answer", 3, 5.0)
	key.call(KEY_SPACE)
	await tree.create_timer(.8).timeout
	if quiz.cur.get("kind") == "order":
		quiz.picked = (quiz.cur["words"] as Array).duplicate(); quiz.pool = []; quiz._submit_order()
		bad += await still.call("a tile build", 4, 5.0)
		key.call(KEY_E)
	else: bad += 1; print("TEACHCHECK BAD expected the tile question, got ", quiz.cur.get("kind"))
	if QuizUI.open: bad += 1; print("TEACHCHECK BAD the last E did not close the quiz")
	print("TEACHCHECK no auto-advance: %s" % ("ok" if bad == 0 else "BAD"))
	return bad

func _streak_off() -> void: quiz._streak = 0; quiz._misses = 0

# 10.5: the kinds of data bug the research found (docs/TEACHING_RESEARCH.md, section d), so they can't come back:
# twin WORDS, a typed answer that builds a non-word, a blank that hides an apostrophe, a hint word "(niyet)" the
# answer doesn't contain, an earlier unit using a later unit's grammar, and the grading / ladder / tricks working.
const BAD_FORMS := ["oturardım", "yürüken", "gelerdim", "yapırdım", "alardım", "gelken", "yapken"]
const LATER := [["(iyor|ıyor|uyor|üyor)", 4], ["(malı|meli)", 9], ["(acak|ecek|acağ|eceğ)", 6], ["(mış|miş|muş|müş)\\b", 11]]
func data_check() -> int:
	var bad := 0
	var seen := {}
	var raw = JSON.parse_string(FileAccess.get_file_as_string("res://assets/lessons/turkish.json"))     # the book's own list (the city merges its words in at runtime)
	for w in raw["WORDS"]:
		var k := Sehir.lower(str(w["tr"]))
		if seen.has(k): bad += 1; print("TEACHCHECK BAD twin word ", w["tr"])
		seen[k] = true
	var items := []
	for U in data["UNITS"]:
		for L in U["ls"]:
			for q in L.get("qs", []): items.append([int(U["n"]), q])
	for k in data["POOLS"]:
		for q in data["POOLS"][k]: items.append([int(k), q])
	var res := []
	for pr in LATER: res.append([RegEx.create_from_string(str(pr[0])), int(pr[1])])
	for it in items:
		var u: int = it[0]; var q: Dictionary = it[1]
		var tr := Sehir.lower(str(q.get("tr", "")))
		if q.has("f"):
			var f := str(q["f"])
			var m := RegEx.create_from_string("(\\S+)___").search(f)
			for a in (q["a"] if q["a"] is Array else [q["a"]]):
				if m and Sehir.lower(m.get_string(1) + str(a)) in BAD_FORMS: bad += 1; print("TEACHCHECK BAD wrong form accepted u", u, " ", m.get_string(1) + str(a))
			# 10.8: a blank whose answer only works inside a longer sentence (ne olduğunu, gideceğini) must show that sentence
			var tside := f.substr(f.find(" = ") + 3) if f.contains(" = ") else f
			for a in (q["a"] if q["a"] is Array else [q["a"]]):
				if tside.split(" ", false).size() < 3 and RegEx.create_from_string("(d|t)[ıiuü]ğ|[ae]c[ae]ğ[ıiuü](n|$)").search(Sehir.lower(str(a))):
					bad += 1; print("TEACHCHECK BAD cut-out answer without its sentence u", u, " ", f)
			var sp := RegEx.create_from_string("(\\S+) ___").search(f)
			if sp and tr.contains(Sehir.lower(sp.get_string(1)) + "'"): bad += 1; print("TEACHCHECK BAD blank hides an apostrophe u", u, " ", f)
		if q.has("o"):
			var pm := RegEx.create_from_string("\" \\(([a-zçğıöşü]+)\\) =").search(str(q["q"]))
			if pm and (pm.get_string(1).ends_with("mak") or pm.get_string(1).ends_with("mek")): pm = null     # "(almak)" names the verb, fine
			if pm and not Sehir.lower(str(q["o"][int(q.get("a", 0))]) + " " + tr).contains(pm.get_string(1)):
				bad += 1; print("TEACHCHECK BAD hint word not in the answer u", u, " ", q["q"])
		for r in res:
			if u < int(r[1]) and (r[0] as RegEx).search(tr): bad += 1; print("TEACHCHECK BAD unit %d uses unit %d grammar: %s" % [u, r[1], q.get("tr")])
	for c in [["yim", ["yım"], 1], ["yım", ["yım"], 2], ["yam", ["yım"], 0], ["Allahim", ["Allahım"], 1], ["  Gunaydin!", ["günaydın"], 1], ["GÜNAYDIN", ["günaydın"], 2]]:
		if QuizUI.grade(c[0], c[1]) != c[2]: bad += 1; print("TEACHCHECK BAD grade ", c)
	# 10.8: the "ne oldu" item takes every right answer, typed alone or with the words round the blank
	var nq := {"kind": "fill", "text": "Could you tell me what happened? = Ne ___ anlatır mısınız?", "answer": ["olduğunu", "oldu"]}
	for c in [["oldu", 2], ["olduğunu", 2], ["ne oldu", 2], ["Ne olduğunu anlatır mısınız?", 2], ["olduk", 0]]:
		if QuizUI.grade(c[0], Teach.accepted(nq)) != c[1]: bad += 1; print("TEACHCHECK BAD accepted ", c)
	if not Teach.retry_nudge(nq, "x").contains("4 letters") or not Teach.retry_nudge(nq, "x").contains("8 letters"): bad += 1; print("TEACHCHECK BAD nudge keeps one answer: ", Teach.retry_nudge(nq, "x"))
	print("TEACHCHECK ne oldu: accepted %s | nudge %s" % [Teach.accepted(nq), Rich.plain(Teach.retry_nudge(nq, "x"))])
	if Review.WAIT.size() != Review.TOP or Review.stars(7) != "★★★★★✦✦": bad += 1; print("TEACHCHECK BAD long boxes")
	var tq := Teach.drill(1, 0)
	if not (tq.get("tiles") is Dictionary) or "".join(tq["tiles"]["words"]) != str(tq["hard"]["answer"][0]): bad += 1; print("TEACHCHECK BAD tiles ", tq.get("tiles"))
	var nm := 0; var nw := 0
	for k in Mnemo.WORD: if not seen.has(k): nm += 1
	for w in data["WORDS"]: if Mnemo.for_word(str(w["tr"])) != "": nw += 1
	for d in Teach.DRILLS.values():
		for e in d: if Mnemo.for_pat(str(e[1])) == "": bad += 1; print("TEACHCHECK BAD no trick for ", e[1])
	print("TEACHCHECK data: %d items, %d words with a trick (%d tricks for words not in WORDS), tiles %s, trick u1: %s" % [items.size(), nw, nm, " ".join(tq["tiles"]["words"]) + " +" + " ".join(tq["tiles"]["extra"]), Mnemo.for_q(tq)])
	return bad

# --teachtest=DIR: windowed shots of the new screens (scene, drill + feedback, tile build, harder item, word book), then quits
func _teach_test(dir: String) -> void:
	var tree := get_tree()
	DirAccess.make_dir_recursive_absolute(dir)
	var shot := func(n: String):
		await tree.create_timer(.6).timeout
		await RenderingServer.frame_post_draw
		tree.root.get_viewport().get_texture().get_image().save_png(dir + "/" + n + ".png")
		print("TEACHTEST shot ", n)
	await tree.create_timer(2.0).timeout
	if Menus.me and Menus.me.title_up: Menus.me._continue()
	SaveBridge.data["gPatch"] = Menus.me.GAME_VER
	for i in 120:
		if Cutscene.busy(): Cutscene.me.end(true)
		if Menus.me: Menus.me.close_patch()
		hud.skip_say()
		if LevelUp.me: LevelUp.me.close_tip()
		await tree.process_frame
	new_words = -999; quiz_pend = false; pend = false
	var hp0: int = int(torii.hp)
	quiz.show_dialogue(Teach.dialogue(unit()), func(): pass)
	for i in 3: quiz._next_page(); await tree.process_frame
	quiz._dlg_click(1)
	await shot.call("t_scene")
	while QuizUI.open: quiz._next_page(); await tree.process_frame
	var dq := Teach.drill(unit(), 0)
	quiz.run([dq, Teach.drill(4, 0), Teach.build_q(unit()), Teach.drill(1, 0), Teach.drill(1, 1), Teach.drill(5, 0), Teach.drill(15, 0)], func(_s): pass, "📖 UNIT TEST")
	await shot.call("t_drill")
	quiz._pick((int(quiz.cur["a"]) + 1) % (quiz.cur["opts"] as Array).size())       # wrong on purpose: the why
	await shot.call("t_drill_wrong")
	while quiz.cur.get("kind") != "mc" or quiz.lock: quiz._go_on(); await tree.process_frame
	quiz._pick((int(quiz.cur["a"]) + 1) % (quiz.cur["opts"] as Array).size())       # 2nd miss → free hint next
	while quiz.lock: quiz._go_on(); await tree.process_frame
	await shot.call("t_build_freehint")
	quiz.picked = (quiz.cur["words"] as Array).duplicate(); quiz.pool = []; quiz._submit_order()
	while quiz.lock: quiz._go_on(); await tree.process_frame
	for n in 2:
		quiz._pick(int(quiz.cur["a"]))
		while quiz.lock: quiz._go_on(); await tree.process_frame
	await shot.call("t_harder")
	print("TEACHTEST streak item kind=", quiz.cur.get("kind"), " hp ", hp0, " -> ", torii.hp, " um=", SaveBridge.data.get("um"))
	quiz.queue = []; quiz._next()
	await tree.create_timer(.3).timeout
	if InventoryUI.me:
		InventoryUI.me.open("words")
		await shot.call("t_book")
		InventoryUI.me.close()
	tree.quit()

# 9.8: the goblin's ÖRNEKLER line for the bargaining order item must show its English, not the Turkish twice
func plan_check() -> String:
	var hoca = HocaGoblin.me
	for q in (data["POOLS"]["13"] as Array):
		if q.has("w") and (q["w"] as Array).has("indirim"):
			var c := convert_q(q, "📖")
			if hoca == null: return "" if Teach.tr_en(c)[1] != "" else "no english"
			var ex: Array = hoca.plan_for(c)["ex"]
			print("TEACHCHECK hoca example: %s = %s" % [ex[0][2], ex[0][3]])
			if Teach.same(str(ex[0][2]), str(ex[0][3])): return "example English is Turkish"
	return ""

# --hintshots=DIR (9.8): the hint ladder step by step, the why after an answer, the goblin's examples, Zeynep's weapons
func _hint_shots(dir: String) -> void:
	var tree := get_tree()
	DirAccess.make_dir_recursive_absolute(dir)
	var shot := func(n: String):
		await tree.create_timer(.7).timeout
		await RenderingServer.frame_post_draw
		tree.root.get_viewport().get_texture().get_image().save_png(dir + "/" + n + ".png")
		print("HINTSHOT ", n)
	await tree.create_timer(2.0).timeout
	if Menus.me and Menus.me.title_up: Menus.me._continue()
	SaveBridge.data["gPatch"] = Menus.me.GAME_VER
	for i in 120:
		if Cutscene.busy(): Cutscene.me.end(true)
		if Menus.me: Menus.me.close_patch()
		hud.skip_say()
		if LevelUp.me: LevelUp.me.close_tip()
		await tree.process_frame
	new_words = -999; quiz_pend = false; pend = false
	var tp: Dictionary = SaveBridge.data["tips"] if SaveBridge.data.get("tips") is Dictionary else {}
	tp["hints"] = 1; SaveBridge.data["tips"] = tp
	if HocaGoblin.me: HocaGoblin.me.pend = {}; HocaGoblin.me.state = "busy"
	var P: Dictionary = data["POOLS"]
	var bq: Dictionary = {}
	for q in P["13"]: if q.has("w") and (q["w"] as Array).has("indirim"): bq = convert_q(q, "📖")
	quiz.run([convert_q(P["4"][0], "📖"), bq, convert_q(P["5"][8], "📖")], func(_s): pass, "📖 HINT TEST")
	await tree.create_timer(.4).timeout
	quiz.use_hint(); await shot.call("h1_rule")
	quiz.use_hint(); await shot.call("h2_picture")
	quiz.use_hint(); await shot.call("h3_split")
	quiz.use_hint(); quiz.use_hint(); await shot.call("h4_letters")
	quiz.fill.text = "iyorum"; quiz._submit_fill(); await shot.call("h5_right_why")
	quiz._go_on(); await tree.create_timer(.3).timeout
	quiz.use_hint(); await shot.call("h6_order_offer")
	quiz.picked = []; quiz._submit_order(); quiz.picked = ["Biraz"]; quiz.pool = []; quiz.picked = (quiz.cur["words"] as Array).duplicate(); quiz.picked.reverse(); quiz._submit_order()
	await shot.call("h7_wrong_why")
	quiz.queue = []; quiz._go_on(); await tree.create_timer(.3).timeout
	if HocaGoblin.me:
		var plan: Dictionary = HocaGoblin.me.plan_for(bq)
		quiz.show_dialogue({"s": "🧙", "t": "örnekler · examples", "l": plan["ex"]}, func(): pass)
		quiz._dlg_click(0)
		quiz.tag.text = "🧙 ÖRNEKLER · EXAMPLES — listen, click a line for its English"
		await shot.call("h8_goblin_examples")
		while QuizUI.open: quiz._next_page(); await tree.process_frame
	var sh = Shops.me
	if sh: sh.open("jewel"); await shot.call("h9_zeynep_weapons"); sh.close()
	tree.quit()

# --learnshots=DIR (10.5 ÖĞRET): the new teaching bits, windowed: the memory-trick hint, a typed answer's retry nudge and
# "Almost!" (dots), the morpheme tiles, the word toast with its trick, the goblin's trick, the guide card. Then quits.
func _learn_shots(dir: String) -> void:
	var tree := get_tree()
	DirAccess.make_dir_recursive_absolute(dir)
	var shot := func(n: String):
		await tree.create_timer(.7).timeout
		await RenderingServer.frame_post_draw
		tree.root.get_viewport().get_texture().get_image().save_png(dir + "/" + n + ".png")
		print("LEARNSHOT ", n)
	await tree.create_timer(2.0).timeout
	if Menus.me and Menus.me.title_up: Menus.me._continue()
	SaveBridge.data["gPatch"] = Menus.me.GAME_VER
	for i in 120:
		if Cutscene.busy(): Cutscene.me.end(true)
		if Menus.me: Menus.me.close_patch()
		hud.skip_say()
		if LevelUp.me: LevelUp.me.close_tip()
		await tree.process_frame
	new_words = -999; quiz_pend = false; pend = false
	var tp: Dictionary = SaveBridge.data["tips"] if SaveBridge.data.get("tips") is Dictionary else {}
	tp["hints"] = 1; tp["learn"] = 1; SaveBridge.data["tips"] = tp
	if HocaGoblin.me: HocaGoblin.me.pend = {}; HocaGoblin.me.state = "busy"
	Review.met("ekmek"); Review._srs()["ekmek"] = [1, 0]
	var ek: Dictionary = {}
	for w in data["WORDS"]: if w["tr"] == "ekmek": ek = w
	var typed := {"kind": "fill", "vis": "✍️", "text": "I am a student = Öğrenci___", "answer": ["yim"], "tr": "Öğrenciyim", "en": "I am a student", "u": 2}
	var ag := {"kind": "fill", "vis": "✍️", "text": "I'm tired = Yorgun___", "answer": ["um"], "tr": "Yorgunum", "en": "I'm tired", "u": 2}
	var sb := {"kind": "fill", "vis": "✍️", "text": "Are you American? = Amerikalı mı___?", "answer": ["sın"], "tr": "Amerikalı mısın?", "en": "Are you American?", "u": 2}
	Review._srs()["§DI"] = [2, 0]
	var dq := Teach.drill(5, 0)
	quiz.run([_vocab_q([ek]), typed, ag, sb, dq], func(_s): pass, "🧠 LEARN TEST")
	await tree.create_timer(.4).timeout
	quiz.use_hint(); quiz.use_hint(); await shot.call("l1_trick_hint")
	quiz._pick((int(quiz.cur["a"]) + 1) % (quiz.cur["opts"] as Array).size()); await shot.call("l2_miss_trick")
	quiz._go_on(); await tree.create_timer(.3).timeout
	quiz.fill.text = "yum"; quiz._submit_fill(); await shot.call("l3_retry_nudge")
	quiz.fill.text = "yim"; quiz._submit_fill(); await shot.call("l4_right_after_retry")
	quiz._go_on(); await tree.create_timer(.3).timeout
	quiz.fill.text = "um"; quiz._submit_fill(); quiz._go_on(); await tree.create_timer(.3).timeout
	quiz.fill.text = "sin"; quiz._submit_fill(); await shot.call("l5_almost_dots")
	quiz._streak = 0; quiz._go_on(); await tree.create_timer(.3).timeout
	await shot.call("l6_tiles")
	quiz.picked = (quiz.cur["words"] as Array).duplicate(); quiz.pool = (quiz.cur.get("extra", []) as Array).duplicate(); quiz._draw_order(); quiz._submit_order()
	await shot.call("l7_tiles_done")
	quiz.queue = []; quiz._go_on(); await tree.create_timer(.5).timeout
	var ws := _words(); ws.erase("köpek"); SaveBridge.data["words"] = ws
	teach("köpek"); print("LEARNSHOT toast trick: ", Mnemo.for_word("köpek")); await shot.call("l8_word_toast")
	if HocaGoblin.me:
		var plan: Dictionary = HocaGoblin.me.plan_for(Teach.drill(11, 0))
		print("LEARNSHOT goblin rule: ", Rich.plain(str(plan["rule"][-1])), " | quiz ", plan["quiz"].size())
		var gp: Dictionary = HocaGoblin.me.plan_for(convert_q(data["POOLS"]["14"][0], "📖").merged({"u": 14}))
		print("LEARNSHOT goblin generic quiz: ", gp["quiz"].map(func(x): return Rich.plain(str(x.get("text", ""))).left(40)))
		quiz.show_lesson("🧙 HOCA'NIN DERSİ · THE GOBLIN'S LESSON", plan["rule"], func(): pass)
		for i in (plan["rule"] as Array).size() - 1: quiz._next_page(); await tree.process_frame
		await shot.call("l9_goblin_trick")
		while QuizUI.open: quiz._next_page(); await tree.process_frame
	SaveBridge.data["tips"].erase("learn"); Tips.tip("learn")
	await shot.call("l10_learn_card")
	tree.quit()
