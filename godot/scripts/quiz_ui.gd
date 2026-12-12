# The Turkish lesson + quiz screen, ported from 7.2 (say() lesson box, runQuiz/nextQ/finishQ):
# the lesson one line per page (E / Enter / Space, like 7.2's dialogue box), multiple choice (click or
# 1-4), type-the-answer (accents optional), tap-the-words-in-order (Enter checks), progress dots,
# ✅/❌ feedback with the explanation, and QUİZİ GEÇ (K) on the quizzes 7.2 lets her skip.
# New in 8.0: 💡 İPUCU (H or click) — one hint per question for HINT_COST lira: two wrong answers vanish,
# the first letters of a typed answer appear, or the first word of a sentence drops into place.
# It's an overlay: the fight stops while it's open. Every quiz of 3+ questions ends with the score toast
# (Lessons.summary, 7.2's nextQ); answers make 7.2's sounds (fx.yes / fx.chuckle / fx.no) and a wrong one
# flashes the screen red (vig('hurt')).
class_name QuizUI
extends CanvasLayer

signal answered(ok: bool, q: Dictionary)

static var open := false
var panel: PanelContainer
var tag: Label
var vis: Label
var text: RichTextLabel
var prog: HBoxContainer
var opts: GridContainer
var fill: LineEdit
var order_box: VBoxContainer
var slot: HFlowContainer
var bank: HFlowContainer
var feed: RichTextLabel
var hint: Label
var cont: Label
var queue: Array = []
var cur := {}
var score: Array[bool] = []
var total := 0
var lock := false
var done_cb: Callable
var lesson_cb: Callable
var picked: Array = []
var pool: Array = []
var pages: Array = []
var qskip: Button
var hbtn: Button
var again: Button              # 8.5: 🔊 AGAIN on a listening question (Review)
var _hinted := false
const HINT_COST := 15         # lira per hint (food is 25-80₺, the coin toss stakes 40₺)
var _run := 0                 # bumps every quiz, so a stale feedback timer can't touch the next one
# 8.7: adapts inside a quiz — 3 right in a row and an item with a "hard" twin (typed recall) swaps in;
# 2 misses in a row = the next question comes with a free hint. A scene (show_dialogue) reads line by line.
var _streak := 0
var _misses := 0
var _dlg: Array = []
var _dn := 0
var _den := {}

func _ready() -> void:
	layer = 5
	open = false
	panel = PanelContainer.new(); panel.position = Vector2(110, 120); panel.size = Vector2(740, 480); panel.visible = false
	var sb := StyleBoxFlat.new(); sb.bg_color = Color(.07, .04, .13, 1.0); sb.border_color = Color("ff5fa2")
	sb.set_border_width_all(2); sb.set_corner_radius_all(12); sb.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", sb); add_child(panel)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); panel.add_child(v)
	tag = _lab(v, 14, Color("ffd66b")); tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prog = HBoxContainer.new(); prog.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(prog)
	vis = _lab(v, 40, Color.WHITE); vis.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vis.set_meta("fs_skip", true)             # the big emoji picture keeps its size; TEXT SIZE scales the words
	text = RichTextLabel.new(); text.bbcode_enabled = true; text.fit_content = true; text.custom_minimum_size = Vector2(700, 0)
	text.add_theme_font_size_override("normal_font_size", 20); text.add_theme_font_size_override("bold_font_size", 20)
	text.add_theme_font_size_override("italics_font_size", 20); text.add_theme_color_override("default_color", Color.WHITE)
	v.add_child(text)
	text.meta_clicked.connect(_dlg_click)
	hint = _lab(v, 12, Color("8a7aae")); hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	opts = GridContainer.new(); opts.columns = 2; opts.add_theme_constant_override("h_separation", 10)
	opts.add_theme_constant_override("v_separation", 10); v.add_child(opts)
	fill = LineEdit.new(); fill.placeholder_text = "type here, press ENTER"; fill.add_theme_font_size_override("font_size", 20)
	fill.text_submitted.connect(func(_t): _submit_fill()); v.add_child(fill)
	order_box = VBoxContainer.new(); v.add_child(order_box)
	slot = HFlowContainer.new(); order_box.add_child(slot)
	bank = HFlowContainer.new(); order_box.add_child(bank)
	var ok_btn := Button.new(); ok_btn.text = "CHECK ✓"; ok_btn.pressed.connect(_submit_order); order_box.add_child(ok_btn)
	hbtn = Button.new(); hbtn.focus_mode = Control.FOCUS_NONE; hbtn.visible = false
	hbtn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	hbtn.add_theme_font_size_override("font_size", 14); hbtn.add_theme_color_override("font_color", Color("ffd66b"))
	hbtn.pressed.connect(use_hint); v.add_child(hbtn)
	again = Button.new(); again.focus_mode = Control.FOCUS_NONE; again.visible = false; again.text = "🔊 TEKRAR · AGAIN"
	again.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	again.add_theme_font_size_override("font_size", 15); again.add_theme_color_override("font_color", Color("7bf7ff"))
	again.pressed.connect(func(): if cur.has("say"): Tts.say(str(cur["say"])))
	v.add_child(again); v.move_child(again, hbtn.get_index())
	feed = RichTextLabel.new(); feed.bbcode_enabled = true; feed.fit_content = true; feed.custom_minimum_size = Vector2(700, 0)
	feed.add_theme_font_size_override("normal_font_size", 17); feed.add_theme_font_size_override("bold_font_size", 17); v.add_child(feed)
	cont = _lab(v, 13, Color("7bf7ff")); cont.text = "[E] continue"; cont.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	qskip = Button.new(); qskip.text = "⏭ QUİZİ GEÇ · SKIP (no re-roll bonus)  [K]"; qskip.focus_mode = Control.FOCUS_NONE
	qskip.add_theme_font_size_override("font_size", 13); qskip.add_theme_color_override("font_color", Color("d8ffe8"))
	qskip.visible = false; qskip.pressed.connect(skip_all); v.add_child(qskip)
	Bus.on("screen", _on_screen)

# widescreen (8.2): the window changed shape — the lesson box / quiz panel re-centres on the real screen
func _on_screen(_d: Dictionary) -> void:
	if not panel.visible: return
	if lesson_cb.is_valid(): _place_lesson()
	else: panel.position = Vector2((Screen.w() - panel.size.x) / 2, 120 + Screen.dy())

func _lab(parent: Node, size: int, col: Color) -> Label:
	var l := Label.new(); l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD; parent.add_child(l); return l

func _show(on: bool) -> void:
	panel.visible = on; open = on
	if on: _fs()
	if on: Overlay.open("quiz")
	else: Overlay.close("quiz"); qskip.visible = false

# 🔠 TEXT SIZE (UiScale): every word on the panel scales; the panel gets wider (and moves up) to keep it on screen
func _w() -> float: return UiScale.wide(740, 940)
func _fs() -> void:
	UiScale.apply(panel)
	text.custom_minimum_size.x = _w() - 40; feed.custom_minimum_size.x = _w() - 40

func _process(_dt: float) -> void:
	if panel.visible and not lesson_cb.is_valid() and panel.position.y + panel.size.y > Screen.bottom(712.0):
		panel.position.y = maxf(6.0, Screen.bottom(712.0) - panel.size.y)

# the lesson's explanation first, one line per page like 7.2's say() box, then whatever comes next
func show_lesson(title: String, lines: Array, then: Callable) -> void:
	_reset(); _show(true); lesson_cb = then; pages = lines.duplicate(); _dlg = []
	tag.text = title; vis.text = "📖"
	if pages.size() > 1:                    # the lesson's own title goes on top of its first line, not on a page alone
		pages[1] = "%s\n\n%s" % [pages[0], pages[1]]; pages.pop_front()
	_page()

func _page() -> void:
	text.text = str(pages[0]) if pages.size() else ""
	cont.text = "[E] continue"
	cont.visible = true
	_place_lesson()

# a lesson reads like 7.2's dialogue box: a box low on the screen that fits the page (quizzes get the big panel)
func _place_lesson() -> void:
	panel.size = Vector2(_w(), 0)
	await get_tree().process_frame
	if not lesson_cb.is_valid(): return
	panel.reset_size(); panel.size.x = _w()
	panel.position = Vector2((Screen.w() - _w()) / 2, maxf(6.0, Screen.h() - panel.size.y - 70))

func _place_quiz() -> void:
	panel.position = Vector2((Screen.w() - _w()) / 2, 120 + Screen.dy()); panel.size = Vector2(_w(), 480)

func _next_page() -> void:
	if _dlg.size():
		if _dn < _dlg.size():
			_dn += 1; _dpage(); Tts.say(str(_dlg[_dn - 1][2])); return
		_dlg = []
	pages.pop_front()
	if pages.size(): _page(); return
	var cb := lesson_cb; lesson_cb = Callable(); _show(false); cb.call()

# 8.7: the unit's little scene. Lines appear one at a time (E / Enter / Space), each one read out; click a line =
# its English + hear it again. Then whatever comes next (the quiz).
func show_dialogue(d: Dictionary, then: Callable) -> void:
	_reset(); _show(true); lesson_cb = then; pages = ["-"]
	_dlg = d.get("l", []); _dn = 1; _den = {}
	tag.text = "💬 SAHNE · A LITTLE SCENE — %s" % d.get("t", ""); vis.text = str(d.get("s", "💬"))
	var nw: Array = d.get("new", [])
	hint.text = "🔊 listen · CLICK A LINE for its English" + ("   ✨ new: %s" % ", ".join(nw) if nw.size() else "")
	_dpage()
	if _dlg.size(): Tts.say(str(_dlg[0][2]))

func _dpage() -> void:
	var t := ""
	for i in _dn:
		var ln: Array = _dlg[i]
		t += "%s[url=%d]%s [color=#ffd66b]%s:[/color] %s[/url]" % ["\n" if i else "", i, ln[0], ln[1], ln[2]]
		if _den.has(i): t += "\n      [color=#9a94a8][i]%s[/i][/color]" % ln[3]
	text.text = t
	cont.text = "[E] next line ▼" if _dn < _dlg.size() else "[E] to the quiz ▶"
	cont.visible = true
	_place_lesson()

func _dlg_click(m) -> void:
	if _dlg.is_empty(): return
	var i := int(str(m))
	if i < 0 or i >= _dn: return
	if _den.has(i): _den.erase(i)
	else: _den[i] = true
	Tts.say(str(_dlg[i][2])); _dpage()

# skippable = 7.2's runQuiz(..., skippable): revision and practice quizzes show QUİZİ GEÇ
func run(qs: Array, on_done: Callable, tag_text := "TURKISH QUIZ 🇹🇷", skippable := false) -> void:
	_run += 1; _dlg = []; _streak = 0; _misses = 0
	queue = qs.duplicate(); done_cb = on_done; score = []; total = qs.size(); lesson_cb = Callable(); pages = []
	tag.text = tag_text; _place_quiz(); _show(true); qskip.visible = skippable; _next()

# 7.2's quizSkipAll(): drop the rest of the quiz and move on
func skip_all() -> void:
	if not open or not qskip.visible: return
	_run += 1
	queue = []; lock = true; total = 0; _show(false)
	if Lessons.me: Lessons.me.hud.toast("⏭ Quiz atlandı. [i](Quiz skipped — no re-rolls this game.)[/i]", 5.0)
	var cb := done_cb; done_cb = Callable()
	if cb.is_valid(): cb.call(score)

func _reset() -> void:
	for c in opts.get_children(): opts.remove_child(c); c.queue_free()      # gone at once: a free hint counts the new ones
	for c in prog.get_children(): c.queue_free()
	opts.visible = false; fill.visible = false; order_box.visible = false; cont.visible = false
	feed.text = ""; hint.text = ""; hbtn.visible = false
	if again: again.visible = false

func _dots() -> void:
	for c in prog.get_children(): c.queue_free()
	for i in total:
		var d := ColorRect.new(); d.custom_minimum_size = Vector2(16, 6)
		d.color = (Color("3dff9e") if score[i] else Color("ff4d6d")) if i < score.size() else (Color("ffd66b") if i == score.size() else Color(1, 1, 1, .2))
		prog.add_child(d)

func _next() -> void:
	_reset()
	if queue.is_empty():
		_show(false)
		if total > 2 and Lessons.me: Lessons.me.summary(score)
		var cb := done_cb; done_cb = Callable()
		if cb.is_valid(): cb.call(score)
		return
	cur = queue.pop_front(); lock = false
	var harder := false
	if _streak >= 3 and cur.get("hard") is Dictionary:           # desirable difficulty: recall instead of recognition
		var h: Dictionary = (cur["hard"] as Dictionary).duplicate()
		for k in ["u", "srs"]: if cur.has(k) and not h.has(k): h[k] = cur[k]
		cur = h; harder = true
	vis.text = cur.get("vis", "✍️"); text.text = cur.get("text", "")
	if harder: text.text = "[color=#ff9e3d]🔥 %d in a row — a harder one![/color]\n" % _streak + text.text
	_dots()
	match cur.get("kind", "mc"):
		"fill":
			hint.text = "TYPE YOUR ANSWER — accents optional"
			fill.visible = true; fill.text = ""; fill.editable = true; fill.grab_focus.call_deferred()
		"order":
			hint.text = "TAP THE WORDS IN THE RIGHT ORDER — remember: the verb goes LAST"
			if cur.has("extra"): hint.text = "TAP THE WORDS TO BUILD IT — one or two tiles don't belong"
			order_box.visible = true; picked = []; pool = cur["words"].duplicate(); pool.append_array(cur.get("extra", [])); pool.shuffle(); _draw_order()
		_:
			# options are shuffled every single time
			var pairs := []
			for i in cur["opts"].size(): pairs.append([cur["opts"][i], i == int(cur.get("a", 0))])
			pairs.shuffle()
			cur = cur.duplicate(); cur["opts"] = pairs.map(func(p): return p[0])
			cur["a"] = pairs.find(pairs.filter(func(p): return p[1])[0])
			opts.visible = true
			for i in cur["opts"].size():
				var b := Button.new(); b.text = "%d. %s" % [i + 1, cur["opts"][i]]; b.custom_minimum_size = Vector2(340, 44)
				b.add_theme_font_size_override("font_size", 18); b.pressed.connect(_pick.bind(i)); opts.add_child(b)
				UiScale.apply(b)
				if UiScale.k() > 1.0:                # bigger text: two answers per row still, long ones wrap
					b.custom_minimum_size = Vector2((_w() - 46) / 2, 44 * UiScale.k()); b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hinted = false; hbtn.visible = true; hbtn.disabled = false
	hbtn.text = "💡 İPUCU · HINT — %d₺  (you have %d₺)   [H]" % [HINT_COST, SaveBridge.get_i("lira")]
	if cur.has("say"): Tts.say(cur["say"])
	again.visible = cur.get("listen", false) == true
	if _misses >= 2 and not cur.get("listen", false): _apply_hint(true)   # after misses: easier, a free hint

func _draw_order() -> void:
	for c in slot.get_children(): c.queue_free()
	for c in bank.get_children(): c.queue_free()
	for i in picked.size():
		var b := Button.new(); b.text = picked[i]; b.pressed.connect(func():
			if lock: return
			pool.append(picked[i]); picked.remove_at(i); _draw_order()); slot.add_child(b)
	for i in pool.size():
		var b := Button.new(); b.text = pool[i]; b.pressed.connect(func():
			if lock: return
			picked.append(pool[i]); pool.remove_at(i); _draw_order()); bank.add_child(b)
	UiScale.apply(order_box)

static func norm(s: String) -> String:
	s = s.to_lower()
	for pair in [["ı", "i"], ["i̇", "i"], ["ş", "s"], ["ğ", "g"], ["ü", "u"], ["ö", "o"], ["ç", "c"]]: s = s.replace(pair[0], pair[1])
	for p in [".", ",", "!", "?", ";", ":", "'", "\""]: s = s.replace(p, "")
	return " ".join(s.split(" ", false)).strip_edges()

func _pick(i: int) -> void:
	if lock or (opts.get_child(i) as Button).disabled: return
	var a := int(cur["a"])
	opts.get_child(i).modulate = Color("3dff9e") if i == a else Color("ff4d6d")
	if i != a: opts.get_child(a).modulate = Color("3dff9e")
	_finish(i == a, cur["opts"][a])

func _submit_fill() -> void:
	if lock or not fill.visible: return
	if fill.text.strip_edges() == "": feed.text = "Type something first!"; return
	var acc: Array = cur["answer"] if cur["answer"] is Array else [cur["answer"]]
	_finish(acc.any(func(a): return norm(a) == norm(fill.text)), acc[0]); fill.editable = false

func _submit_order() -> void:
	if lock: return
	if picked.size() < cur["words"].size(): feed.text = "Use all the words first!" if not cur.has("extra") else "Not finished yet — tap more words!"; return
	_finish(norm(" ".join(picked)) == norm(" ".join(cur["words"])), " ".join(cur["words"]))

func _finish(ok: bool, correct: String) -> void:
	lock = true; score.append(ok); _dots(); hbtn.visible = false
	if ok: _streak += 1; _misses = 0
	else: _streak = 0; _misses += 1
	if cur.has("say_after"): Tts.say(str(cur["say_after"]))
	if ok:
		feed.text = "[color=#3dff9e]DOĞRU! ✅ Correct! +15 XP +10 mana[/color]"
		if cur.get("drill", false) and cur.get("expl", "") != "": feed.text += "\n[color=#8ff2ff]%s[/color]" % cur["expl"]
		Bus.emit_ev("sfx", {"name": "yes"})
		if randf() < .35: Bus.emit_ev("sfx", {"name": "chuckle"})
	else:
		Bus.emit_ev("sfx", {"name": "no"})
		# 8.7: learning is never punished — no red flash, no damage; it says why
		feed.text = "[color=#ffb86b]Not quite[/color] — it's [b]%s[/b]  [color=#9a94a8](no harm done)[/color]" % correct
		if cur.get("expl", "") != "": feed.text += "\n[color=#8ff2ff]%s[/color]" % cur["expl"]
	answered.emit(ok, cur)
	var run_id := _run
	await get_tree().create_timer((2.6 if cur.get("drill", false) else 1.4) if ok else 4.2).timeout
	if run_id == _run and open: _next()

func _unhandled_input(e: InputEvent) -> void:
	if not open: return
	if e is InputEventKey and e.pressed and not e.echo:
		var enter: bool = e.keycode == KEY_ENTER or e.keycode == KEY_KP_ENTER
		if lesson_cb.is_valid() and (enter or e.keycode == KEY_E or e.keycode == KEY_SPACE):
			_next_page()
			get_viewport().set_input_as_handled()
		elif e.keycode == KEY_K and qskip.visible:
			skip_all()
			get_viewport().set_input_as_handled()
		elif e.keycode == KEY_H and hbtn.visible:
			use_hint()
			get_viewport().set_input_as_handled()
		elif order_box.visible and enter:
			_submit_order()
			get_viewport().set_input_as_handled()
		elif opts.visible and e.keycode >= KEY_1 and e.keycode <= KEY_4:
			var i: int = e.keycode - KEY_1
			if i < opts.get_child_count() and i < (cur.get("opts", []) as Array).size(): _pick(i)
			get_viewport().set_input_as_handled()

# 💡 İPUCU: one paid hint per question. Multiple choice: all but one wrong answer fade out (with only two
# answers, the first letter shows instead). Typed: the first third of the answer is typed in for her, the rest
# shown as blanks. Word order: the first word (two, in a long sentence) drops into place.
func use_hint() -> void:
	if not open or lock or _hinted or not hbtn.visible or lesson_cb.is_valid(): return
	var have := SaveBridge.get_i("lira")
	if have < HINT_COST:
		Bus.emit_ev("sfx", {"name": "no"})
		feed.text = "[color=#ff4d6d]Not enough lira for a hint — it costs %d₺, you have %d₺.[/color] [i]Monsters and missions pay.[/i]" % [HINT_COST, have]
		return
	Stats.add_lira(-HINT_COST)
	_apply_hint(false)

# the hint itself; free = after two misses in a row (8.7), shown before she answers
func _apply_hint(free: bool) -> void:
	_hinted = true; hbtn.disabled = true
	hbtn.text = "💡 a free hint this time" if free else "💡 İPUCU used  (−%d₺)" % HINT_COST
	if not free: Bus.emit_ev("sfx", {"name": "coin"})
	match cur.get("kind", "mc"):
		"fill":
			var acc: Array = cur["answer"] if cur["answer"] is Array else [cur["answer"]]
			var ans := str(acc[0])
			var n := clampi(ceili(ans.length() / 3.0), 1, maxi(1, ans.length() - 1))
			var mask := ans.substr(0, n)
			for i in range(n, ans.length()): mask += " " if ans[i] == " " else "_"
			hint.text = "💡 %s" % mask
			fill.text = ans.substr(0, n); fill.caret_column = n; fill.grab_focus.call_deferred()
		"order":
			var words: Array = cur["words"]
			pool.append_array(picked); picked = []
			for i in (2 if words.size() >= 5 else 1):
				var at := pool.find(words[i])
				if at == -1: break
				picked.append(pool[at]); pool.remove_at(at)
			hint.text = "💡 The first word is in place — now the rest!" if picked.size() == 1 else "💡 The first %d words are in place — now the rest!" % picked.size()
			_draw_order()
		_:
			var a := int(cur["a"])
			var wrong := []
			for i in opts.get_child_count(): if i != a: wrong.append(i)
			if wrong.size() < 2:
				hint.text = "💡 It starts with “%s…”" % str(cur["opts"][a]).substr(0, 1)
			else:
				wrong.shuffle()
				for i in wrong.slice(0, wrong.size() - 1):
					var b := opts.get_child(i) as Button; b.disabled = true; b.modulate = Color(1, 1, 1, .22)
				hint.text = "💡 Two answers left — one of them is right."
