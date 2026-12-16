# The Turkish lesson + quiz screen, ported from 7.2 (say() lesson box, runQuiz/nextQ/finishQ):
# the lesson one line per page (E / Enter / Space, like 7.2's dialogue box), multiple choice (click or
# 1-4), type-the-answer (10.5: the dots count), tap-the-words-in-order (Enter checks), progress dots,
# ✅/❌ feedback with the explanation, and QUİZİ GEÇ (K) on the quizzes 7.2 lets her skip.
# 9.8 DERS: 💡 İPUCU (H or click) is a free ladder, as many times as she likes: 1) the rule with the answer
# hidden, 2) "Want a picture hint?" — an emoji picture (H = yes, or skip it), 3) the word cut into root·ending·
# ending in colours with what each ending means, 4) one more letter each time (typed / tiles) or one wrong answer
# gone (multiple choice). Each hint lowers that question's XP a little (xp_for, never below 6). After every answer
# the Turkish line's English and the rule (why) show; E / Enter / Space moves on sooner.
# 10.5 ÖĞRET (docs/TEACHING_RESEARCH.md): typed answers are graded with the dots (ı/i, ü/u, ö/o, ş, ç, ğ): a match only
# without them is "Almost!" (counted right, half XP, no star, the mistake stays on the list) and the Turkish letter
# buttons under the box type them. A first wrong typed answer gets one more try with a nudge before the answer shows.
# The hint ladder has a 🤪 memory-trick rung (Mnemo) after the rule, and a miss shows the trick. The production ladder:
# an item she knows a bit (its word / suffix box 2+) comes as tiles to build, then (box 4+) typed. Answers that leaned
# on the split / letters / elimination rungs, the retry or "almost" carry gave = true: seen, not learned (lessons.gd).
# It's an overlay: the fight stops while it's open. Every quiz of 3+ questions ends with the score toast
# (Lessons.summary, 7.2's nextQ); answers make 7.2's sounds (fx.yes / fx.chuckle / fx.no) and a wrong one
# flashes the screen red (vig('hurt')).
# 9.8.1 HAZIR MISIN: every quiz (kill, revision, mission, hoca, tutor) opens on a "Ready?" card — E / Enter / Space
# or the READY button — and every answer key/click is ignored for GUARD_MS after a quiz card or a question appears,
# so a fight click can't answer by accident. Dev runs (any user arg but --savedir / --quizgate) skip the card.
class_name QuizUI
extends CanvasLayer

signal answered(ok: bool, q: Dictionary)

static var open := false
var _say_tr := ""
var panel: PanelContainer
var tag: Label
var vis: Label
var text: RichTextLabel
var prog: HBoxContainer
var opts: GridContainer
var fill: LineEdit
var trk: HBoxContainer          # 10.5: ı ğ ş ç ö ü buttons under the typing box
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
var hrich: RichTextLabel      # 9.8: what the hints showed so far
var hskip: Button             # 9.8: "no picture, next hint"
var _plan: Array = []         # this question's hint steps: rule, pic, split, letters / elim
var _hstep := 0
var _hn := 0                  # letters shown / wrong answers taken away
var _hsec := {}               # step -> its text in hrich
var _used := 0                # hints used on this question (lowers its XP)
static func xp_for(hints: int) -> int: return maxi(6, 15 - 2 * hints)
var _run := 0                 # bumps every quiz, so a stale feedback timer can't touch the next one
# 8.7: adapts inside a quiz — 3 right in a row and an item with a "hard" twin (typed recall) swaps in;
# 2 misses in a row = the next question comes with a free hint. A scene (show_dialogue) reads line by line.
var _streak := 0
var _misses := 0
var _dlg: Array = []
var _dn := 0
var _den := {}
const GUARD_MS := 600
var body: VBoxContainer
var rbox: VBoxContainer       # 9.8.1: the "Hazır mısın?" card
var rbtn: Button
var _gate := false
var _t_open := 0
var _was: Array = []
# 10.5.1: the answer never moves on by itself — the feedback stays until she presses E / Enter / Space or clicks NEXT.
# FB_GUARD_MS: the Enter that sent a typed answer can't also skip the feedback (a NEW press, after this long).
const FB_GUARD_MS := 400
var nextb: Button
var _t_fb := 0

func _ready() -> void:
	layer = 5
	open = false
	panel = PanelContainer.new(); panel.position = Vector2(110, 120); panel.size = Vector2(740, 480); panel.visible = false
	var sb := StyleBoxFlat.new(); sb.bg_color = Color(.07, .04, .13, 1.0); sb.border_color = Color("ff5fa2")
	sb.set_border_width_all(2); sb.set_corner_radius_all(12); sb.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", sb); add_child(panel)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); panel.add_child(v); body = v
	tag = _lab(v, 14, Color("ffd66b")); tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rbox = VBoxContainer.new(); rbox.add_theme_constant_override("separation", 14); rbox.visible = false; v.add_child(rbox)
	var rl := RichTextLabel.new(); rl.bbcode_enabled = true; rl.fit_content = true; rl.custom_minimum_size = Vector2(700, 0)
	rl.add_theme_font_size_override("normal_font_size", 26); rl.add_theme_font_size_override("italics_font_size", 18)
	rl.add_theme_color_override("default_color", Color.WHITE)
	rl.text = "[center]🧠\n[b]Hazır mısın?[/b]\n[i][color=#bfb0e0]Ready for the quiz? Take a breath first.[/color][/i][/center]"
	rbox.add_child(rl)
	rbtn = Button.new(); rbtn.text = "✅ HAZIRIM · READY  [E]"; rbtn.focus_mode = Control.FOCUS_NONE
	rbtn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; rbtn.custom_minimum_size = Vector2(300, 52)
	rbtn.add_theme_font_size_override("font_size", 20); rbtn.add_theme_color_override("font_color", Color("3dff9e"))
	rbtn.pressed.connect(_gate_go); rbox.add_child(rbtn)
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
	fill.text_submitted.connect(func(_t): if not _guard(): _submit_fill()); v.add_child(fill)
	trk = HBoxContainer.new(); trk.alignment = BoxContainer.ALIGNMENT_CENTER; trk.add_theme_constant_override("separation", 6); v.add_child(trk)
	var tl := Label.new(); tl.text = "Turkish letters:"; tl.add_theme_font_size_override("font_size", 13); tl.add_theme_color_override("font_color", Color("8a7aae")); trk.add_child(tl)
	for ch in ["ı", "ğ", "ş", "ç", "ö", "ü", "İ"]:
		var tb := Button.new(); tb.text = ch; tb.focus_mode = Control.FOCUS_NONE; tb.custom_minimum_size = Vector2(38, 34)
		tb.add_theme_font_size_override("font_size", 18); tb.pressed.connect(func(): _type_letter(ch)); trk.add_child(tb)
	order_box = VBoxContainer.new(); v.add_child(order_box)
	slot = HFlowContainer.new(); order_box.add_child(slot)
	bank = HFlowContainer.new(); order_box.add_child(bank)
	var ok_btn := Button.new(); ok_btn.text = "CHECK ✓"; ok_btn.pressed.connect(func(): if not _guard(): _submit_order()); order_box.add_child(ok_btn)
	hbtn = Button.new(); hbtn.focus_mode = Control.FOCUS_NONE; hbtn.visible = false
	hbtn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	hbtn.add_theme_font_size_override("font_size", 14); hbtn.add_theme_color_override("font_color", Color("ffd66b"))
	hbtn.pressed.connect(use_hint)
	hrich = RichTextLabel.new(); hrich.bbcode_enabled = true; hrich.fit_content = true; hrich.custom_minimum_size = Vector2(700, 0)
	hrich.add_theme_font_size_override("normal_font_size", 17); hrich.add_theme_font_size_override("bold_font_size", 18)
	hrich.add_theme_color_override("default_color", Color("ffe9a8")); v.add_child(hrich)
	var hrow := HBoxContainer.new(); hrow.alignment = BoxContainer.ALIGNMENT_CENTER; hrow.add_theme_constant_override("separation", 12)
	v.add_child(hrow); hrow.add_child(hbtn)
	hskip = Button.new(); hskip.focus_mode = Control.FOCUS_NONE; hskip.visible = false; hskip.text = "no picture — next hint ▶"
	hskip.add_theme_font_size_override("font_size", 13); hskip.add_theme_color_override("font_color", Color("bfb0e0"))
	hskip.pressed.connect(_skip_pic); hrow.add_child(hskip)
	again = Button.new(); again.focus_mode = Control.FOCUS_NONE; again.visible = false; again.text = "🔊 TEKRAR · AGAIN"
	again.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	again.add_theme_font_size_override("font_size", 15); again.add_theme_color_override("font_color", Color("7bf7ff"))
	again.pressed.connect(func(): if cur.has("say"): Tts.say(str(cur["say"])))
	v.add_child(again); v.move_child(again, hrow.get_index())
	feed = RichTextLabel.new(); feed.bbcode_enabled = true; feed.fit_content = true; feed.custom_minimum_size = Vector2(700, 0)
	feed.meta_underlined = false
	feed.meta_clicked.connect(func(m): if str(m) == "say" and _say_tr != "": Tts.say(_say_tr))
	feed.add_theme_font_size_override("normal_font_size", 17); feed.add_theme_font_size_override("bold_font_size", 17); v.add_child(feed)
	# 10.5: the default bold squashed the dot of a bold i (içti read "Içtl"), and the dots are what she's learning:
	# a lighter bold keeps them
	var bf := FontVariation.new(); bf.base_font = ThemeDB.fallback_font; bf.variation_embolden = .45
	for r in [text, feed, hrich, rl]: r.add_theme_font_override("bold_font", bf)
	cont = _lab(v, 13, Color("7bf7ff")); cont.text = "[E] continue"; cont.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	nextb = Button.new(); nextb.text = "NEXT ▶  (E)"; nextb.focus_mode = Control.FOCUS_NONE; nextb.visible = false
	nextb.size_flags_horizontal = Control.SIZE_SHRINK_END; nextb.custom_minimum_size = Vector2(190, 44)
	nextb.add_theme_font_size_override("font_size", 18); nextb.add_theme_color_override("font_color", Color("7bf7ff"))
	nextb.pressed.connect(func(): if fb_ready(): _go_on())
	v.add_child(nextb)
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
	else: _gate_end(); Overlay.close("quiz"); qskip.visible = false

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
	tag.text = tag_text; _place_quiz(); _show(true); qskip.visible = skippable
	_gate = _gate_wanted(); _next()
	if _gate: _gate_up()
	Tips.tip("hints")                         # 9.8: the first quiz explains the hint ladder (the card waits for the quiz to end)

# 7.2's quizSkipAll(): drop the rest of the quiz and move on
func skip_all() -> void:
	if not open or not qskip.visible: return
	_run += 1; _gate_end()
	queue = []; lock = true; total = 0; _show(false)
	if Lessons.me: Lessons.me.hud.toast("⏭ Quiz atlandı. [i](Quiz skipped — no re-rolls this game.)[/i]", 5.0)
	var cb := done_cb; done_cb = Callable()
	if cb.is_valid(): cb.call(score)

func _reset() -> void:
	for c in opts.get_children(): opts.remove_child(c); c.queue_free()      # gone at once: a free hint counts the new ones
	for c in prog.get_children(): c.queue_free()
	opts.visible = false; fill.visible = false; order_box.visible = false; cont.visible = false
	if nextb: nextb.visible = false
	if trk: trk.visible = false
	feed.text = ""; _say_tr = ""; hint.text = ""; hbtn.visible = false
	if hrich: hrich.text = ""; hrich.visible = false; hskip.visible = false
	_hsec = {}; _plan = []; _hstep = 0; _hn = 0; _used = 0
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
		_gate_end(); _show(false)
		if total > 2 and Lessons.me: Lessons.me.summary(score)
		var cb := done_cb; done_cb = Callable()
		if cb.is_valid(): cb.call(score)
		return
	cur = (queue.pop_front() as Dictionary).duplicate(); lock = false; _t_open = Time.get_ticks_msec()
	var harder := false; var lv := ladder(cur); var up := ""
	if (_streak >= 3 or lv >= 2) and cur.get("hard") is Dictionary: up = "hard"           # desirable difficulty: recall instead of recognition
	elif lv >= 1 and cur.get("tiles") is Dictionary: up = "tiles"                          # 10.5: the middle rung, build it from pieces
	if up != "":
		var h: Dictionary = (cur[up] as Dictionary).duplicate()
		for k in ["u", "srs", "pat", "stem", "gob", "review"]: if cur.has(k) and not h.has(k): h[k] = cur[k]
		cur = h; harder = _streak >= 3
	vis.text = cur.get("vis", "✍️"); text.text = cur.get("text", "")
	if harder: text.text = "[color=#ff9e3d]🔥 %d in a row — a harder one![/color]\n" % _streak + text.text
	elif up != "": text.text = "[color=#9dff9e]⬆ You know this one a bit — now %s![/color]\n" % ("type it yourself" if up == "hard" else "build it from the pieces") + text.text
	_dots()
	match cur.get("kind", "mc"):
		"fill":
			hint.text = "TYPE YOUR ANSWER — the dots count: ı ğ ş ç ö ü are on the buttons"
			fill.visible = true; fill.text = ""; fill.editable = true; trk.visible = true; _focus_fill.call_deferred()
		"order":
			hint.text = "TAP THE WORDS IN THE RIGHT ORDER — remember: the verb goes LAST"
			if cur.has("extra"): hint.text = "TAP THE WORDS TO BUILD IT — one or two tiles don't belong"
			if cur.get("glue", false): hint.text = "TAP THE PIECES TO BUILD THE WORD — root first, then the endings (some pieces don't belong)"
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
				b.add_theme_font_size_override("font_size", 18); b.pressed.connect(func(): if not _guard(): _pick(i)); opts.add_child(b)
				UiScale.apply(b)
				if UiScale.k() > 1.0:                # bigger text: two answers per row still, long ones wrap
					b.custom_minimum_size = Vector2((_w() - 46) / 2, 44 * UiScale.k()); b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_plan = ["rule"]
	if Mnemo.for_q(cur) != "" and Mnemo.fresh(cur): _plan.append("trick")
	if Teach.pic_of(cur) != "": _plan.append("pic")
	if Teach.split_of(cur).contains("·"): _plan.append("split")
	_plan.append("elim" if cur.get("kind", "mc") == "mc" else "letters")
	hbtn.visible = true; hbtn.disabled = false; _hlabel()
	if cur.has("say") and not _gate: Tts.say(cur["say"])
	again.visible = cur.get("listen", false) == true
	if _misses >= 2 and not cur.get("listen", false): _apply_hint(true)   # after misses: easier, a free hint

func _draw_order() -> void:
	for c in slot.get_children(): c.queue_free()
	for c in bank.get_children(): c.queue_free()
	for i in picked.size():
		var b := Button.new(); b.text = picked[i]; b.pressed.connect(func():
			if lock or _guard(): return
			pool.append(picked[i]); picked.remove_at(i); _draw_order()); slot.add_child(b)
	for i in pool.size():
		var b := Button.new(); b.text = pool[i]; b.pressed.connect(func():
			if lock or _guard(): return
			picked.append(pool[i]); pool.remove_at(i); _draw_order()); bank.add_child(b)
	UiScale.apply(order_box)

# 10.5: 2 = right with every dot, 1 = right only without the dots (Almost!), 0 = wrong
static func grade(typed: String, acc: Array) -> int:
	var best := 0
	for a in acc:
		if exact(str(a)) == exact(typed): return 2
		if norm(str(a)) == norm(typed): best = 1
	return best

static func exact(s: String) -> String:
	s = Sehir.lower(s)
	for p in [".", ",", "!", "?", ";", ":", "'", "’", "\""]: s = s.replace(p, "")
	return " ".join(s.split(" ", false)).strip_edges()

# the letters she typed without their dots: "i → ı"
static func dots_diff(typed: String, ans: String) -> String:
	var t := exact(typed); var a := exact(ans)
	if t.length() != a.length(): return ""
	var out := []
	for i in a.length():
		if t[i] != a[i]: out.append("%s → %s" % [Teach.vowel_name(t[i]), Teach.vowel_name(a[i])])
	return ", ".join(out)

func _type_letter(ch: String) -> void:
	if lock or not fill.visible or not fill.editable: return
	fill.insert_text_at_caret(ch); fill.grab_focus()

# 10.5: where she is on the production ladder for this item: 0 pick it, 1 build it, 2 type it (its word / suffix box)
static func ladder(q: Dictionary) -> int:
	var k := ""
	if q.get("srs") is String: k = str(q["srs"])
	elif q.get("pat") is String: k = "§" + str(q["pat"])
	if k == "" or q.get("review", false): return 0
	var b := Review.box(k)
	return 2 if b >= 4 else (1 if b >= 2 else 0)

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
	var acc: Array = Teach.accepted(cur)           # 10.8: every right answer, also typed out with the words round the blank
	var g := grade(fill.text, acc)
	if g == 0 and not cur.get("_try", false):              # 10.5: a nudge and one more try before the answer shows
		cur["_try"] = true; _used += 1
		feed.text = "[color=#ffd66b]🤔 Not yet — one more try![/color] %s" % Teach.retry_nudge(cur, fill.text)
		fill.text = ""; Bus.emit_ev("sfx", {"name": "no"}); _focus_fill.call_deferred(); return
	if g == 1:
		cur["almost"] = true
		var best: String = acc[0]
		for a in acc: if norm(str(a)) == norm(fill.text): best = str(a); break
		cur["_typed"] = fill.text; cur["_best"] = best
	var al := Teach.answers(cur)
	_finish(g > 0, str(al[0]) + ((" (also right: %s)" % ", ".join(al.slice(1))) if al.size() > 1 and g == 0 else "")); fill.editable = false

func _submit_order() -> void:
	if lock: return
	if picked.size() < cur["words"].size(): feed.text = "Use all the words first!" if not cur.has("extra") else "Not finished yet — tap more words!"; return
	if cur.get("glue", false):                               # 10.5: morpheme tiles make one word
		_finish(exact("".join(picked)) == exact("".join(cur["words"])), "·".join(cur["words"])); return
	_finish(norm(" ".join(picked)) == norm(" ".join(cur["words"])), " ".join(cur["words"]))

func _finish(ok: bool, correct: String) -> void:
	lock = true; score.append(ok); _dots(); hbtn.visible = false; hskip.visible = false
	if hrich.visible: _hshow()
	fill.release_focus()
	if ok: _streak += 1; _misses = 0
	else: _streak = 0; _misses += 1
	cur["hints"] = _used
	cur["gave"] = cur.get("almost", false) or cur.get("_try", false) or _hsec.has("split") or _hsec.has("letters") or _hsec.has("elim")
	if cur.has("say_after"): Tts.say(str(cur["say_after"]))
	# 9.8: every answer shows what the Turkish means and WHY (the rule), right or wrong
	var te := Teach.tr_en(cur)
	var mean := ""
	if str(te[1]) != "" and not Teach.same(str(te[0]), str(te[1])):
		_say_tr = str(te[0])   # 11.0.3 (Torii's ask): click the yellow Turkish to hear it again
		mean = "\n🇹🇷 [url=say][b][color=#ffd66b]%s 🔊[/color][/b][/url] = [i]%s[/i]" % [te[0], te[1]]
	var why := Teach.why_of(cur)
	var trick := Mnemo.for_q(cur)
	if ok and cur.get("almost", false):
		var dd := dots_diff(str(cur.get("_typed", "")), str(cur.get("_best", correct)))
		feed.text = "[color=#9dff9e]ALMOST! ✅ Counted — but watch the dots: it's [b]%s[/b]%s.[/color] [color=#9a94a8](+%d XP; type the dots with the letter buttons for full marks)[/color]" % [cur.get("_best", correct), (" (" + dd + ")") if dd != "" else "", xp_for(_used) / 2]
		if dd != "": feed.text += "\n[color=#c8a8ff]🧠 %s[/color]" % Mnemo.HARMONY4
		Bus.emit_ev("sfx", {"name": "yes"})
		Tips.tip("learn")
	elif ok:
		feed.text = "[color=#3dff9e]DOĞRU! ✅ Correct! +%d XP +10 mana[/color]%s" % [xp_for(_used), (" [color=#9a94a8](%d hint%s)[/color]" % [_used, "" if _used == 1 else "s"]) if _used else ""]
		Bus.emit_ev("sfx", {"name": "yes"})
		if randf() < .35: Bus.emit_ev("sfx", {"name": "chuckle"})
	else:
		Bus.emit_ev("sfx", {"name": "no"})
		# 8.7: learning is never punished — no red flash, no damage; it says why
		feed.text = "[color=#ffb86b]Not quite[/color] — it's [b]%s[/b]  [color=#9a94a8](no harm done)[/color]" % correct
	feed.text += mean
	# 10.8: the same line never twice (a why that only repeats "Turkish = English")
	if why != "" and mean != "" and _plainline(why) == _plainline("%s = %s" % [te[0], te[1]]): why = ""
	if why != "": feed.text += "\n[color=#8ff2ff]💡 %s[/color]" % why
	if not ok and trick != "" and not _hsec.has("trick"): feed.text += "\n[color=#ffb3e6]🤪 To remember it: %s[/color]" % trick
	cont.visible = false; nextb.text = "NEXT ▶  (E)" if not queue.is_empty() else "DONE ▶  (E)"; nextb.visible = true
	UiScale.apply(nextb)
	_t_fb = Time.get_ticks_msec()
	answered.emit(ok, cur)
	# 10.5.1: no timer here any more: she reads the feedback, then E / Enter / Space / NEXT moves on

static func _plainline(s: String) -> String:
	return exact(Teach._strip(s)).replace("(as object)", "").replace(" ", "")

func fb_ready() -> bool: return open and lock and Time.get_ticks_msec() - _t_fb >= FB_GUARD_MS

# 9.8: E / Enter / Space after an answer = the next question now (the feedback waits for her otherwise)
func _go_on() -> bool:
	if not open or not lock or lesson_cb.is_valid(): return false
	_run += 1; _next(); return true

func _unhandled_input(e: InputEvent) -> void:
	if not open: return
	if e is InputEventKey and e.pressed and not e.echo:
		var enter: bool = e.keycode == KEY_ENTER or e.keycode == KEY_KP_ENTER
		if _gate:                                   # 9.8.1: only READY (or K skip) works on the "Hazır mısın?" card
			if enter or e.keycode == KEY_E or e.keycode == KEY_SPACE: _gate_go()
			elif e.keycode == KEY_K and qskip.visible: skip_all()
			get_viewport().set_input_as_handled(); return
		if not lesson_cb.is_valid() and _guard():   # a key held from the fight lands nowhere for GUARD_MS
			get_viewport().set_input_as_handled(); return
		if lesson_cb.is_valid() and (enter or e.keycode == KEY_E or e.keycode == KEY_SPACE):
			_next_page()
			get_viewport().set_input_as_handled()
		elif e.keycode == KEY_K and qskip.visible:
			skip_all()
			get_viewport().set_input_as_handled()
		elif lock and (enter or e.keycode == KEY_E or e.keycode == KEY_SPACE):
			if fb_ready(): _go_on()                  # (inside the guard the key does nothing: she reads first)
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

# 💡 İPUCU (9.8): the next rung of this question's hint ladder. Free; each one lowers the XP a little.
func use_hint() -> void:
	if not open or lock or not hbtn.visible or hbtn.disabled or lesson_cb.is_valid(): return
	_apply_hint(false)

func _skip_pic() -> void:
	if lock or _hstep >= _plan.size() or _plan[_hstep] != "pic": return
	_hstep += 1; _apply_hint(false)

func _hlabel() -> void:
	hskip.visible = false
	if _hstep >= _plan.size(): hbtn.disabled = true; hbtn.text = "💡 that's every hint — you've got this!"; return
	match str(_plan[_hstep]):
		"rule": hbtn.text = "💡 İPUCU · HINT — the rule  [H]"
		"trick": hbtn.text = "🤪 HINT — a silly memory trick  [H]"
		"pic": hbtn.text = "🖼 EVET · YES, show me a picture  [H]"; hskip.visible = true
		"split": hbtn.text = "✂️ HINT — cut the word into pieces  [H]"
		"letters": hbtn.text = "🔤 HINT — show %s letter  [H]" % ("the first" if _hn == 0 else "one more")
		"elim": hbtn.text = "❌ HINT — take away a wrong answer  [H]"
	hbtn.tooltip_text = "Each hint: −2 XP for this question (never below 6). It never stops you."

func _hshow() -> void:
	var t := []
	for k in ["rule", "trick", "pic", "split", "letters", "elim"]:
		if _hsec.has(k): t.append(_hsec[k])
	if not lock and _hstep < _plan.size() and _plan[_hstep] == "pic" and _hsec.has("rule"): t.append("[color=#c8a8ff]🖼 Want a picture hint?[/color]")
	hrich.text = "\n".join(t); hrich.visible = t.size() > 0

# one rung; free = after two misses in a row (8.7) the first rung comes by itself and costs nothing
func _apply_hint(free: bool) -> void:
	if _hstep >= _plan.size(): return
	var step: String = _plan[_hstep]
	if not free: _used += 1
	Bus.emit_ev("sfx", {"name": "chuckle" if step == "pic" else "coin"})
	var ans := Teach.answer_text(cur)
	match step:
		"rule":
			_hsec["rule"] = "💡 %s%s" % [Teach.nudge(cur), "  [color=#9a94a8](a free hint)[/color]" if free else ""]
			_hstep += 1
		"trick":
			_hsec["trick"] = "[color=#ffb3e6]🤪 %s[/color]" % Teach._mask(Mnemo.for_q(cur), [ans] + Array(ans.split(" ", false)))
			_hstep += 1
			Tips.tip("learn")
		"pic":
			var p := Teach.pic_of(cur); var key := Teach.pic_key(p)
			_hsec["pic"] = "[font_size=44]%s[/font_size]%s" % [p, ("\n[font_size=14][color=#c8c0e0]%s[/color][/font_size]" % key) if key != "" else ""]
			_hstep += 1
		"split":
			_hsec["split"] = "✂️ " + Teach.colour_split(Teach.split_of(cur), true)
			_hstep += 1
		"letters":
			_hn += 1
			_hsec["letters"] = "🔤 [b]%s[/b]" % Teach.letters(ans, _hn)
			if cur.get("kind", "") == "fill" and Teach.answers(cur).size() > 1:      # 10.8: every right answer's letters
				_hsec["letters"] = "🔤 " + "   [color=#9a94a8]or[/color]   ".join(Teach.answers(cur).map(func(x): return "[b]%s[/b]" % Teach.letters(str(x), _hn)))
			if _hn >= Teach.letter_count(ans) - 1: _hstep += 1
		"elim":
			var a := int(cur["a"])
			var left := []
			for i in opts.get_child_count():
				if i != a and not (opts.get_child(i) as Button).disabled: left.append(i)
			if left.size():
				var b := opts.get_child(left.pick_random()) as Button; b.disabled = true; b.modulate = Color(1, 1, 1, .22)
			var gone := opts.get_child_count() - left.size()
			_hsec["elim"] = "❌ %d wrong answer%s gone." % [gone, "" if gone == 1 else "s"]
			if left.size() <= 2: _hstep += 1
	_hshow(); _hlabel()

# ---------------------------------------------------------------- 9.8.1 HAZIR MISIN · the ready card + input guard
func _guard() -> bool: return _gate or Time.get_ticks_msec() - _t_open < GUARD_MS

func _gate_wanted() -> bool:
	if "--quizgate" in OS.get_cmdline_user_args(): return true       # dev: shots of the card
	for a in OS.get_cmdline_user_args():
		if not (a.begins_with("--savedir=") or a == "--quizgate"): return false
	return true

func _focus_fill() -> void:
	if not _gate and fill.visible and fill.is_visible_in_tree(): fill.grab_focus()

# hide the question (remember what was showing), show the card
func _gate_up() -> void:
	_was = []
	for c in body.get_children():
		if c == tag or c == rbox: continue
		if (c as Control).visible: _was.append(c); (c as Control).visible = false
	if qskip in _was: qskip.visible = true; _was.erase(qskip)
	rbox.visible = true; UiScale.apply(rbox)
	_t_open = Time.get_ticks_msec()

func _gate_go() -> void:
	if not _gate or Time.get_ticks_msec() - _t_open < GUARD_MS: return
	_gate_end(); _t_open = Time.get_ticks_msec()
	Bus.emit_ev("sfx", {"name": "ding"})
	if cur.has("say"): Tts.say(cur["say"])
	if fill.visible: _focus_fill.call_deferred()

func _gate_end() -> void:
	if not _gate: return
	_gate = false; rbox.visible = false
	for c in _was: if is_instance_valid(c): (c as Control).visible = true
	_was = []
