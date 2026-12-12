# 💬 TEXT speed (8.6, reworked 9.4.3): Torii reads Turkish slower than the old timers assumed. One setting (save key
# gRead: 1 SLOW = the default, 2 NORMAL, 3 MANUAL). 8.6-9.4.2 defaulted to MANUAL (no key) and wrote 0 for it; neither
# says she wanted it, so both count as SLOW now.
#   SLOW   - the reading cards on the left go away by themselves after card_secs(); E (or Enter, a click) = next one.
#            Speech bubbles: 6 s + 0.12 s a letter, twice that when the line has Turkish in it. Tavla taunts and the
#            story dialogue wait until she closes them.
#   NORMAL - the old quick timers, everywhere but the story dialogue
#   MANUAL - her own choice: the cards wait for her too
# Pure status pings (+XP, ammo, "saved") stay timed in every mode. The last 30 lines land in the 📜 message log
# (PAUSE → 📜 LOG), also the ones that never got their turn on screen.
class_name Reading
extends RefCounted

const MODES := ["MANUAL", "SLOW", "NORMAL"]
const LOG_MAX := 30
static var lines: Array = []          # [{who, t}] oldest first, BBCode kept
static var _re: RegEx

static func mode() -> int:              # index into MODES
	var v := SaveBridge.get_i("gRead", 1)
	return 0 if v == 3 else (2 if v == 2 else 1)
static func manual() -> bool: return mode() == 0
static func normal() -> bool: return mode() == 2
static func label() -> String: return "💬 TEXT: %s" % MODES[mode()]
static func cycle() -> void: SaveBridge.data["gRead"] = [1, 2, 3][mode()]      # MANUAL → SLOW → NORMAL → MANUAL

# how long a reading card stays up by itself: 4 s + .08 s a letter, 6 to 15 s
static func card_secs(t: String) -> float: return clampf(4.0 + .08 * plain(t).length(), 6.0, 15.0)

static func plain(t: String) -> String:
	if _re == null: _re = RegEx.new(); _re.compile("\\[[^\\]]*\\]")
	return _re.sub(t, "", true).strip_edges()

# a line with Turkish in it: Turkish letters, or the game's "Türkçe (English)" shape
static func turkish(t: String) -> bool:
	for c in ["ç", "ğ", "ı", "İ", "ö", "ş", "ü", "Ç", "Ğ", "Ö", "Ş", "Ü"]: if t.contains(c): return true
	return t.contains(" (") and t.ends_with(")")

static func slow_secs(t: String) -> float:
	var p := plain(t)
	var s := 6.0 + .12 * p.length()
	return s * 2.0 if turkish(p) else s

# how long a readable line stays up when it isn't held open: SLOW's formula, or the old time in NORMAL
static func secs(t: String, normal_secs: float) -> float:
	return normal_secs if normal() else maxf(normal_secs, slow_secs(t))

# something she reads (not a "+12 XP" ping): long-ish and meant to be on screen a while
static func readable(t: String, dur: float) -> bool:
	return dur >= 4.5 and plain(t).length() >= 40

# into the 📜 log (the same line twice in a row counts once; tiny reactions like "😊" or "Miyav!" are left out)
static func note(t: String, who := "") -> void:
	var p := plain(t)
	if p.length() < 8: return
	if not lines.is_empty() and str(lines[-1]["t"]) == t: return
	lines.append({"who": who, "t": t})
	while lines.size() > LOG_MAX: lines.pop_front()

# dev: --readdemo=DIR → shots of the reading box with a queue, crowded bubbles, the pause row, the log, a tavla taunt queue
static func demo(main: Node, hud: Hud, dir: String) -> void:
	var tr := main.get_tree()
	await tr.create_timer(3.0, true).timeout
	if Menus.me: Menus.me.close_patch()
	await main.call("_dev_clear", hud)
	await tr.create_timer(1.0, true).timeout
	if Menus.me: Menus.me.close_patch()
	hud.toast("🤝 [b]SIDE QUEST:[/b] Ayşe teyze lost her cat near the fountain. [i]Kedi nerede?[/i] (Where is the cat?)", 8.0)
	hud.toast("📞 Kaan: [b]Bebeğim[/b], the imps are back at the fountain — go check it out for me, Bandit knows the way.", 7.0)
	hud.toast("🎓 [b]FİNAL SINAVI · UNIT 3[/b] — 8 questions, you need 6. No skipping. İyi şanslar!", 7.0)
	hud.toast("💰 +30₺ · [b]+12 XP[/b]", 3.0)
	var p: Node3D = hud.player
	if Fx.me and p:
		for i in 5: Fx.me.label(p.global_position + Vector3(1.5, 2.3, 0), ["Merhaba! Nasılsın? (Hi! How are you?)", "Simit! Taze simit! (Fresh simit!)", "Affedersiniz! 🙏 (Excuse me!)", "Çok güzel! (Very nice!)", "Görüşürüz! 👋 (see you!)"][i], Color("ffe9fb"), 2.6, true)
	await _shot(main, dir, "queue")
	hud.read_close(); await _shot(main, dir, "queue2")
	if Menus.me:
		Menus.me.open_pause(); await _shot(main, dir, "pause")
		Menus.me.open_log(); await _shot(main, dir, "log")
		Menus.me.close_log(); Menus.me.close_pause()
	if Tavla.me:
		var N: Dictionary = (Tavla.me.D["TVNPC"] as Array)[0]
		Tavla.me.ui.begin(N, 3, 0)
		await tr.create_timer(.6, true).timeout
		if QuizUI.open and Lessons.me: Lessons.me.quiz.skip_all()
		await tr.create_timer(.6, true).timeout
		Tavla.me.ui.say_taunt("theyHit"); Tavla.me.ui.say_taunt("theirDouble")
		await _shot(main, dir, "tavla")
		var t0: Dictionary = Tavla.me.ui.taunt
		await tr.create_timer(7.0, true).timeout
		print("READDEMO taunt still up after 7s: ", not Tavla.me.ui.taunt.is_empty() and is_same(t0, Tavla.me.ui.taunt), " queued: ", Tavla.me.ui._tq.size())
		Tavla.me.ui.close_taunt(); await _shot(main, dir, "tavla2")
	print("READDEMO done, log lines: ", lines.size())
	main.get_tree().quit()

static func _shot(main: Node, dir: String, n: String) -> void:
	await main.get_tree().create_timer(.6, true).timeout
	await RenderingServer.frame_post_draw
	main.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, n])
	print("READDEMO ", n)
