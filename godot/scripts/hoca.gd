# 8.11 HOCA: the goblin teacher. When Torii gets any quiz / review / lesson answer wrong, a little goblin in round
# glasses and a tweed jacket (smoking, a plain red-and-white pack beside him) pops into the bottom-right corner once
# things are calm and asks "Bunu biraz daha öğrenmek ister misin?" — EVET [Y] / HAYIR [N] (or click).
#   EVET: a mini lesson on exactly what she missed (suffix drill → the rule + other words with it, read aloud; a word →
#         its meaning + lines from the unit scenes that use it; anything else → the answer + why), then a 3-4 item mini
#         quiz on that point; a miss comes back until she gets it. Ends with "Aferin!", a smoke puff, +XP.
#   HAYIR: he shrugs, takes a drag, vanishes. Two no's in a row → he stays away for a while (BACKOFF s).
# Never in a fight: the miss waits until it's calm (and is dropped quietly after WAIT_MAX s — a whole lesson can run first)).
# Dev: --hocashots=DIR (prompt, rule, lesson, quiz, aferin).
class_name HocaGoblin
extends CanvasLayer

static var me: HocaGoblin
const BACKOFF := 300.0
const WAIT_MAX := 600.0
const GAP := 25.0                 # at least this long between two offers
const XP := 40
const Q_TR := "Bunu biraz daha öğrenmek ister misin?"
const Q_EN := "Want to learn more about this?"

var torii: Node3D
var hud: Hud
var quiz: QuizUI
var state := "idle"               # idle · prompt · lesson · bye
var pend := {}
var _pend_t := 0.0
var _calm_t := 0.0
var _t := 0.0
var _last_offer := -1e9
var _quiet_until := 0.0
var _declines := 0
var _left := 0.0                  # prompt timer
var _extra := 0                   # repeats added in the mini quiz
var _mouse := Input.MOUSE_MODE_VISIBLE
var panel: PanelContainer
var face: GobFace
var msg: RichTextLabel
var btns: HBoxContainer

func setup(p: Node3D, h: Hud, q: QuizUI) -> void:
	me = self; torii = p; hud = h; quiz = q; name = "Hoca"; layer = 6
	panel = PanelContainer.new(); panel.visible = false
	var sb := StyleBoxFlat.new(); sb.bg_color = Color(.06, .09, .05, .96); sb.border_color = Color("9be36b")
	sb.set_border_width_all(2); sb.set_corner_radius_all(12); sb.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", sb); add_child(panel)
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 10); panel.add_child(hb)
	face = GobFace.new(); face.custom_minimum_size = Vector2(130, 130); face.clip_contents = true; hb.add_child(face)
	var v := VBoxContainer.new(); v.custom_minimum_size = Vector2(250, 0); v.alignment = BoxContainer.ALIGNMENT_CENTER; hb.add_child(v)
	var who := Label.new(); who.text = "🧙 HOCA · the goblin teacher"; who.add_theme_font_size_override("font_size", 13)
	who.add_theme_color_override("font_color", Color("9be36b")); v.add_child(who)
	msg = RichTextLabel.new(); msg.bbcode_enabled = true; msg.fit_content = true; msg.scroll_active = false
	msg.custom_minimum_size = Vector2(250, 0); msg.add_theme_font_size_override("normal_font_size", 17)
	msg.add_theme_font_size_override("bold_font_size", 17); msg.add_theme_font_size_override("italics_font_size", 15)
	v.add_child(msg)
	btns = HBoxContainer.new(); btns.add_theme_constant_override("separation", 10); v.add_child(btns)
	for b in [["EVET ✔  [Y]", Color("3dff9e"), _yes], ["HAYIR ✖  [N]", Color("ff9e9e"), _no]]:
		var bt := Button.new(); bt.text = b[0]; bt.focus_mode = Control.FOCUS_NONE; bt.custom_minimum_size = Vector2(115, 38)
		bt.add_theme_font_size_override("font_size", 16); bt.add_theme_color_override("font_color", b[1])
		bt.pressed.connect(b[2]); btns.add_child(bt)
	quiz.answered.connect(_on_answer)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--hocashots="): _dev_test.call_deferred(a.substr(12))

# ---------------------------------------------------------------- when to come
func _on_answer(ok: bool, q: Dictionary) -> void:
	if q.get("gob", false):                       # his own mini quiz: a miss comes back until she gets it
		if not ok and state == "lesson" and _extra < 4:
			var again: Dictionary = q.duplicate(true); quiz.queue.append(again); quiz.total += 1; _extra += 1
		return
	if ok or state != "idle": return
	pend = q.duplicate(true); _pend_t = _t

func _calm() -> bool:
	if torii == null or not is_instance_valid(torii) or Sehir.me == null or Lessons.me == null: return false
	if QuizUI.open or Overlay.any(): return false
	return Sehir.me._calm() and not Sehir.me._fight()

func _process(dt: float) -> void:
	_t += dt
	face.queue_redraw()
	if state == "prompt":
		_left -= dt
		if _left <= 0.0: _no(true)
		return
	if state != "idle" or pend.is_empty(): return
	if _t - _pend_t > WAIT_MAX: pend = {}; return              # too long in a fight: skip quietly
	if _t < _quiet_until or _t - _last_offer < GAP: pend = {}; return
	_calm_t = _calm_t + dt if _calm() else 0.0
	if _calm_t >= 1.0: _offer()

func _place() -> void:
	panel.reset_size()
	panel.position = Vector2(Screen.w() - panel.size.x - 16, Screen.h() - panel.size.y - 96)

func _offer() -> void:
	state = "prompt"; _last_offer = _t; _left = 20.0; _calm_t = 0.0
	msg.text = "[b]%s[/b]\n[i][color=#b8c8a8](%s)[/color][/i]" % [Q_TR, Q_EN]
	btns.visible = true; face.mood = "idle"; panel.modulate.a = 1.0; panel.visible = true
	UiScale.apply(panel); _place(); _place.call_deferred()
	Overlay.open("hoca"); _mouse = Input.mouse_mode; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Reading.note("%s (%s)" % [Q_TR, Q_EN], "🧙 Hoca")
	Tts.say(Q_TR)
	Bus.emit_ev("sfx", {"name": "chuckle"})

func _close_prompt() -> void:
	Overlay.close("hoca")
	if _mouse == Input.MOUSE_MODE_CAPTURED: Input.mouse_mode = _mouse

func _unhandled_input(e: InputEvent) -> void:
	if state != "prompt" or not (e is InputEventKey) or not e.pressed or e.echo: return
	if e.keycode == KEY_Y: _yes(); get_viewport().set_input_as_handled()
	elif e.keycode == KEY_N: _no(); get_viewport().set_input_as_handled()

func _no(timeout := false) -> void:
	if state != "prompt": return
	_close_prompt(); _declines += 1; pend = {}
	if _declines >= 2: _quiet_until = _t + BACKOFF
	state = "bye"; btns.visible = false
	msg.text = "[i]%s[/i]" % ("Peki. [color=#b8c8a8](Okay.)[/color]" if not timeout else "…")
	face.mood = "shrug"; face.drag()
	await get_tree().create_timer(2.2).timeout
	await _fade()

func _fade() -> void:
	var tw := create_tween(); tw.tween_property(panel, "modulate:a", 0.0, .6)
	await tw.finished
	panel.visible = false; state = "idle"; face.mood = "idle"

func _yes() -> void:
	if state != "prompt": return
	_close_prompt(); _declines = 0; state = "lesson"; _extra = 0; panel.visible = false
	var plan := plan_for(pend)
	(plan["quiz"] as Array).append_array(Pekistir.hoca_extra(pend, Lessons.me.unit() if Lessons.me else 1))     # 10.6: contrast items
	pend = {}
	quiz.show_lesson("🧙 HOCA'NIN DERSİ · THE GOBLIN'S LESSON", plan["rule"], func():
		quiz.show_dialogue({"s": "🧙", "t": "örnekler · examples", "l": plan["ex"]}, func():
			quiz.run(plan["quiz"], _done, "🧙 HOCA'NIN QUİZİ · MINI QUIZ"))
		quiz.tag.text = "🧙 ÖRNEKLER · EXAMPLES — listen, click a line for its English")

func _done(_score: Array) -> void:
	state = "bye"; btns.visible = false
	msg.text = "[font_size=30][b][color=#ffd66b]Aferin![/color][/b][/font_size]\n[i][color=#b8c8a8](Well done!)  +%d XP[/color][/i]" % XP
	face.mood = "proud"; face.puff_big(); panel.modulate.a = 1.0; panel.visible = true
	UiScale.apply(panel); _place(); _place.call_deferred()
	Tts.say("Aferin!")
	Bus.emit_ev("sfx", {"name": "yes"})
	if Lessons.me: Lessons.me.xp(XP)
	Reading.note("Aferin! (Well done!) +%d XP" % XP, "🧙 Hoca")
	SaveBridge.write()
	await get_tree().create_timer(3.8).timeout
	await _fade()

# ---------------------------------------------------------------- what to teach
static func answer_of(q: Dictionary) -> String:
	match q.get("kind", "mc"):
		"fill": return " / ".join(Teach.answers(q)) if Teach.answers(q).size() else ""      # 10.8: every right answer
		"order": return " ".join(q.get("words", []))
		_:
			var o: Array = q.get("opts", [])
			var a := int(q.get("a", 0))
			return str(o[a]) if a >= 0 and a < o.size() else ""

static func _mark(q: Dictionary) -> Dictionary:
	var c := q.duplicate(true); c["gob"] = true; c["review"] = true
	if c.get("hard") is Dictionary: (c["hard"] as Dictionary)["gob"] = true; (c["hard"] as Dictionary)["review"] = true
	return c

func _word(tr: String) -> Dictionary:
	if Lessons.me == null: return {}
	for w in (Lessons.me.data.get("WORDS", []) as Array):
		if str(w["tr"]) == tr: return w
	return {}

# {rule: lesson pages, ex: [[emoji, label, Turkish, English]] read aloud, quiz: 3-4 items}
func plan_for(q: Dictionary) -> Dictionary:
	var u := int(q.get("u", 1)) if q.get("u") is int else 1
	var pat := str(q.get("pat", ""))
	var d := Teach.drill_entry(u, pat) if pat != "" else []
	if d.size():                                          # a suffix
		var stem := str(q.get("stem", ""))
		var sh := Teach.shapes(pat).map(func(x): return Teach._show(x))
		var rule := ["🧙 [b]Hoca[/b]: Gel bakalım — let's look at it again!",
			"The ending [b]%s[/b] means [i]%s[/i].\nIt has %d shapes: [b]%s[/b]. Which one? The word's last vowel decides." % [sh[0], d[0], sh.size(), " · ".join(sh)],
			"The one you missed:\n%s" % str(q.get("expl", ""))]
		if Mnemo.for_pat(pat) != "": rule.append("🤪 [b]Hoca's trick[/b]: %s" % Mnemo.for_pat(pat))      # 10.5
		var ex := []; var used := {stem: true}
		var stems: Array = (d[2] as Array).duplicate(); stems.shuffle()
		for s in stems:
			var se := str(s).split(":")
			if used.has(se[0]) or ex.size() >= 3: continue
			used[se[0]] = true
			var x := Teach.suffix(se[0], pat)
			ex.append(["🧩", "%s (%s) + %s" % [se[0], se[1], Teach._show(x)], se[0] + x, "%s + %s — last vowel %s" % [se[0], Teach._show(x), Teach._last_vowel(Sehir.lower(se[0]))]])
		var qs := []; var seen := {stem: true}
		for i in 12:
			if qs.size() >= 3: break
			var it := Teach.drill_of(u, d, stem)
			if seen.has(it.get("stem", "")): continue
			seen[it.get("stem", "")] = true; qs.append(_mark(it))
		if q.get("hard") is Dictionary: qs.append(_mark(q["hard"]))
		elif q.get("kind", "") != "fill": qs.append(_mark(Teach.drill_of(u, d)))
		return {"rule": rule, "ex": ex, "quiz": qs}
	var e := _word(str(q.get("srs", ""))) if q.get("srs") is String else {}
	if not e.is_empty() and Review.me:                    # a word
		var tr := str(e["tr"]); var en := str(e["en"])
		var rule := ["🧙 [b]Hoca[/b]: Gel bakalım — this word again!",
			"%s  [b]%s[/b] = [i]%s[/i]\nSay it with me — then hear it in real sentences." % [str(e.get("e", "📖")), tr, en]]
		if Mnemo.for_word(tr) != "": rule.append("🤪 [b]Hoca's trick[/b]: %s" % Mnemo.for_word(tr))      # 10.5
		var ex := [[str(e.get("e", "📖")), en, tr, en]]
		var low := Sehir.lower(tr)
		for uu in range(1, 17):
			for ln in (Teach.dialogue(uu).get("l", []) as Array):
				if ex.size() >= 3: break
				var t := " " + Sehir.lower(str(ln[2])) + " "
				if low.length() >= 2 and (t.contains(" " + low) or t.contains(low + " ")): ex.append(ln)
		if ex.size() < 2: ex.append(["🧙", "again, slowly", tr, en])
		var qs := [_mark(Review.me.question(e, "mean")), _mark(Review.me.question(e, "listen" if Review.me.can_listen() else "say")),
			_mark(Review.me.question(e, "say")), _mark(Teach.recall_q(e))]
		return {"rule": rule, "ex": ex, "quiz": qs}
	var ans := answer_of(q)                               # anything else: the answer, why, and the same item again
	var rule := ["🧙 [b]Hoca[/b]: Gel bakalım — let's look at it again!",
		"%s\n\nThe answer: [b]%s[/b]%s%s" % [str(q.get("text", "")), ans,
			("  [i](%s)[/i]" % Teach.tr_en(q)[1]) if str(Teach.tr_en(q)[1]) != "" and not Teach.same(str(Teach.tr_en(q)[1]), ans) else "",
			("\n" + Teach.why_of(q)) if Teach.why_of(q) != "" else ""]]
	# 9.8: the example line is the Turkish and its REAL English (it used to show the Turkish twice)
	var te := Teach.tr_en(q)
	var say := str(q.get("say_after", q.get("say", te[0])))
	var en := str(te[1])
	if en == "" or Teach.same(en, say): en = Teach._strip(Teach.why_of(q))
	if en == "" or Teach.same(en, say): en = "(listen once more, then say it with me)"
	var ex := [[str(q.get("pic", "🧙")) if str(q.get("pic", "")) != "" else "🧙", "the answer", say, en]]
	if Mnemo.for_q(q) != "": rule.append("🤪 [b]Hoca's trick[/b]: %s" % Mnemo.for_q(q))      # 10.5
	# 10.5: no more asking the same thing twice in a row seconds after showing it (that only tests the last 10 seconds).
	# Two other questions from the same unit first, then hers again at the end, in the harder shape when it has one.
	var qs := []
	var u2 := int(q.get("u", 0)) if q.get("u") is int else 0
	if u2 > 0 and Lessons.me:
		var pool: Array = (Lessons.me.data["POOLS"].get(str(u2), []) as Array).duplicate(); pool.shuffle()
		for p in pool:
			if qs.size() >= 2: break
			var c := Lessons.convert_q(p, "🧙")
			if c.is_empty() or Lessons.qkey(c) == Lessons.qkey(q): continue
			c["u"] = u2; qs.append(_mark(c))
	qs.append(_mark(q["hard"]) if q.get("hard") is Dictionary else _mark(q))
	return {"rule": rule, "ex": ex, "quiz": qs}

# ---------------------------------------------------------------- dev
func _dev_test(dir: String) -> void:
	var tree := get_tree()
	DirAccess.make_dir_recursive_absolute(dir)
	var shot := func(n: String):
		await tree.create_timer(.6).timeout
		if DisplayServer.get_name() == "headless": return
		await RenderingServer.frame_post_draw
		tree.root.get_viewport().get_texture().get_image().save_png(dir + "/" + n + ".png")
		print("HOCATEST shot ", n)
	await tree.create_timer(2.0).timeout
	if Intro.me and is_instance_valid(Intro.me): Intro.me._to_menu(); await tree.create_timer(1.5).timeout
	if Menus.me and Menus.me.title_up: Menus.me._continue()
	SaveBridge.data["gPatch"] = Menus.me.GAME_VER
	for i in 120:
		if Cutscene.busy(): Cutscene.me.end(true)
		if Menus.me: Menus.me.close_patch()
		hud.skip_say()
		if LevelUp.me: LevelUp.me.close_tip()
		await tree.process_frame
	if Lessons.me: Lessons.me.new_words = -999; Lessons.me.quiz_pend = false; Lessons.me.pend = false
	if Review.me: Review.me._last = 1e9
	torii.global_position = Vector3(-26, 1, 2); torii.set("velocity", Vector3.ZERO)
	for f in 10: await tree.physics_frame
	var answer := func(right: bool):
		var c: Dictionary = quiz.cur
		if c.get("kind", "mc") == "fill":
			quiz.fill.text = answer_of(c) if right else "xyz"; quiz._submit_fill()
		elif c.get("kind", "mc") == "order":
			quiz.picked = (c["words"] as Array).duplicate() if right else []; quiz._submit_order()
		else: quiz._pick(int(c["a"]) if right else (int(c["a"]) + 1) % (c["opts"] as Array).size())
	quiz.run([Teach.drill(4)], func(_s): pass, "TEST")
	await tree.create_timer(.5).timeout
	answer.call(false)
	await tree.create_timer(.5).timeout; quiz._go_on()        # 10.5.1: the feedback waits for her now
	for i in 80:
		if state == "prompt": break
		await tree.create_timer(.1).timeout
	print("HOCATEST prompt ", state, " pend ", not pend.is_empty(), " quiz ", QuizUI.open, " ov ", Overlay._open, " sehir ", Sehir.me._calm(), " fight ", Sehir.me._fight())
	await shot.call("hoca_prompt")
	_yes()
	await shot.call("hoca_rule")
	for i in 3: quiz._next_page(); await tree.create_timer(.2).timeout
	await shot.call("hoca_lesson")
	while quiz._dlg.size() or quiz.lesson_cb.is_valid():
		quiz._next_page(); await tree.create_timer(.2).timeout
	await shot.call("hoca_quiz")
	print("HOCATEST quiz ", quiz.total, " ", Rich.plain(str(quiz.cur.get("text", ""))).left(60))
	answer.call(false)
	print("HOCATEST repeat ", quiz.total, " extra ", _extra)
	await tree.create_timer(4.5).timeout; quiz._go_on()
	for i in 12:
		if not QuizUI.open: break
		answer.call(true); await tree.create_timer(3.0).timeout; quiz._go_on()
	await shot.call("hoca_aferin")
	print("HOCATEST aferin ", state, " ", Rich.plain(msg.text))
	await tree.create_timer(5.0).timeout
	# two no's → he backs off
	for k in 2:
		pend = {"kind": "mc", "opts": ["a", "b"], "a": 0, "text": "x"}; _pend_t = _t; _last_offer = -1e9
		for i in 40:
			if state == "prompt": break
			await tree.create_timer(.1).timeout
		_no(); await tree.create_timer(3.5).timeout
	pend = {"kind": "mc", "opts": ["a", "b"], "a": 0, "text": "x"}; _pend_t = _t; _last_offer = -1e9
	await tree.create_timer(2.0).timeout
	print("HOCATEST backoff ", state, " quiet ", _quiet_until > _t)
	tree.quit()

# ---------------------------------------------------------------- the portrait (drawn in code, like tavla's TvFace)
class GobFace extends Control:
	var mood := "idle"            # idle · shrug · proud
	var puffs: Array = []         # [pos, vel, age, life, radius]
	var t := 0.0
	var glow := 0.0
	var _sp := 0.0
	var _last := -1
	func drag() -> void:
		glow = 1.0
		get_tree().create_timer(.7).timeout.connect(func(): puff_big())
	func puff_big() -> void:
		var tip := _tip()
		for i in 7: puffs.append([tip + Vector2(randf_range(-4, 4), randf_range(-3, 3)), Vector2(randf_range(-14, 10), randf_range(-26, -12)), 0.0, randf_range(1.6, 2.4), randf_range(5, 9)])
	func _tip() -> Vector2: return size / 2.0 + Vector2(48, 26) + Vector2(0, -2 if mood == "shrug" else 0)
	func _ell(c: Vector2, rx: float, ry: float, col: Color) -> void:
		var pts := PackedVector2Array()
		for i in 24: var a := TAU * i / 24.0; pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
		draw_colored_polygon(pts, col)
	func _process(dt: float) -> void:
		t += dt; glow = maxf(0.0, glow - dt * .8); _sp -= dt
		if _sp <= 0.0 and is_visible_in_tree():
			_sp = .45; puffs.append([_tip(), Vector2(randf_range(-4, 4), -16), 0.0, 1.8, 3.0])
		for p in puffs:
			p[1] = (p[1] as Vector2) + Vector2(sin(t * 2.0 + float(p[4]) * 3.0) * dt * 6.0, 0.0)
			p[0] = (p[0] as Vector2) + (p[1] as Vector2) * dt; p[2] = float(p[2]) + dt
		puffs = puffs.filter(func(p): return p[2] < p[3])
	func _draw() -> void:
		var o := size / 2.0 + Vector2(-6, -4)
		var sh := 7.0 if mood == "shrug" else 0.0
		var g := Color("7cb84e"); var gd := Color("5a8f36")
		draw_rect(Rect2(Vector2.ZERO, size), Color("1c2a1a"))
		# tweed jacket (flat brown, a faint check), lapels, shirt + little tie
		var tw := Color("8a6a46"); var tl := Color("6b4f32")
		draw_colored_polygon(PackedVector2Array([o + Vector2(-58, 80), o + Vector2(-46, 40 - sh), o + Vector2(-18, 30 - sh), o + Vector2(18, 30 - sh), o + Vector2(46, 40 - sh), o + Vector2(58, 80)]), tw)
		for x in [-34, 30]: draw_line(o + Vector2(x, 44 - sh), o + Vector2(x, 80), Color(tl, .45), 1.0)
		draw_line(o + Vector2(-52, 60), o + Vector2(52, 60), Color(tl, .45), 1.0)
		draw_colored_polygon(PackedVector2Array([o + Vector2(-14, 32 - sh), o + Vector2(14, 32 - sh), o + Vector2(0, 62)]), Color("efeadf"))
		draw_colored_polygon(PackedVector2Array([o + Vector2(-3, 38 - sh), o + Vector2(3, 38 - sh), o + Vector2(4, 56), o + Vector2(0, 60), o + Vector2(-4, 56)]), Color("8e2b2b"))
		for s in [-1.0, 1.0]:
			draw_colored_polygon(PackedVector2Array([o + Vector2(s * 14, 31 - sh), o + Vector2(s * 22, 33 - sh), o + Vector2(s * 4, 64), o + Vector2(s * 1, 62)]), tl)
		# ears, head, a few grey wisps
		for s in [-1.0, 1.0]:
			draw_colored_polygon(PackedVector2Array([o + Vector2(s * 26, -14), o + Vector2(s * 60, -30 - (sh * .5)), o + Vector2(s * 30, 6)]), g)
			draw_colored_polygon(PackedVector2Array([o + Vector2(s * 30, -10), o + Vector2(s * 50, -24 - (sh * .5)), o + Vector2(s * 31, 1)]), gd)
		_ell(o + Vector2(0, -6), 30, 33, g)
		for i in 3: draw_line(o + Vector2(-8 + i * 7, -37), o + Vector2(-12 + i * 9, -46 + (i % 2) * 3), Color("cfcfc8"), 2.0)
		# eyes behind round glasses, brows (up on a shrug, proud = happy arcs)
		for s in [-1.0, 1.0]:
			var ec := o + Vector2(s * 12, -10)
			draw_circle(ec, 9.5, Color(1, 1, 1, .22))
			if mood == "proud": draw_arc(ec + Vector2(0, 2), 4.0, PI, TAU, 8, Color("1a1a12"), 2.0)
			else:
				draw_circle(ec, 4.0, Color("fff8d8")); draw_circle(ec + Vector2(s * -1, 1), 2.2, Color("1a1a12"))
			draw_arc(ec, 9.5, 0, TAU, 20, Color("2a2a22"), 2.5)
			draw_line(ec + Vector2(-7, -14 - sh * .6), ec + Vector2(7, -15 - sh * .4 - (2.0 if s > 0 else 0.0)), Color("3a4a22"), 2.5)
		draw_line(o + Vector2(-3, -11), o + Vector2(3, -11), Color("2a2a22"), 2.0)
		for s in [-1.0, 1.0]: draw_line(o + Vector2(s * 21.5, -12), o + Vector2(s * 28, -15), Color("2a2a22"), 2.0)
		# long nose, mouth (smirk / grin) and the cigarette in its corner
		draw_colored_polygon(PackedVector2Array([o + Vector2(-3, -6), o + Vector2(4, -6), o + Vector2(9, 10), o + Vector2(-1, 9)]), gd)
		if mood == "proud": draw_arc(o + Vector2(2, 14), 9.0, .2, PI - .2, 10, Color("2c3a1c"), 2.5)
		else: draw_line(o + Vector2(-8, 17), o + Vector2(12, 15), Color("2c3a1c"), 2.5)
		var tip := _tip()
		draw_line(o + Vector2(12, 16), tip, Color("f4f1e8"), 4.0)
		draw_line(o + Vector2(12, 16), o + Vector2(18, 17.5), Color("d9a24a"), 4.0)
		draw_circle(tip, 2.6, Color("ff6a2a").lerp(Color("ffd36a"), glow))
		# the pack: plain red and white, no name on it
		var pk := Vector2(size.x - 30, size.y - 44)
		draw_rect(Rect2(pk, Vector2(24, 36)), Color("d8262e"))
		draw_rect(Rect2(pk, Vector2(24, 11)), Color("f4f1e8"))
		draw_rect(Rect2(pk + Vector2(5, 18), Vector2(14, 9)), Color("f4f1e8"))
		draw_line(pk + Vector2(0, 11), pk + Vector2(24, 11), Color("e8c050"), 1.5)
		draw_line(pk + Vector2(8, 0), pk + Vector2(8, -7), Color("f4f1e8"), 3.0)
		draw_line(pk + Vector2(8, 0), pk + Vector2(8, -3), Color("d9a24a"), 3.0)
		# smoke
		for p in puffs:
			var a: float = 1.0 - p[2] / p[3]
			draw_circle(p[0], float(p[4]) + float(p[2]) * 4.0, Color(.88, .9, .92, .5 * a))
