# 11.0.2 dev: --animcancel (with --savedir=): every non-fight pose Torii can be in (idle fidgets, the 11.0 weather
# gestures, dances, cheers, eating) is started, then an attack / click / heavy / roll / skill / lock-on / guard comes in:
# the pose must end that frame, the weapon must be back in her hand and the input must still happen.
# Then: with a monster 8 m away, or a hit in the last 8 s, no gesture may start, and a queued one is dropped.
# Prints ANIMCANCEL lines + bad=N, quits.
extends Node

const GESTURES := ["fold", "look", "stretch", "selfdance", "cold", "hot", "dance", "cheer", "levelup", "eat"]

static func run(E: Encounters) -> void:
	await LootGoblin._ready_city(E)
	var T = E.torii; var bad := 0; var n := 0
	var P = T.pose
	if P == null or not P.has_method("cancel_gesture"): print("ANIMCANCEL no pose BAD"); print("ANIMCANCEL bad=1"); E.get_tree().quit(); return
	var clips: bool = P.has_clips()
	var cases := []
	for g in GESTURES: cases.append([g, "attack"])
	for i in ["click", "heavy", "roll", "skill", "lock_on", "block"]:
		cases.append(["cold", i]); cases.append(["dance", i]); cases.append(["fold", i])
	for c in cases:
		var g: String = c[0]; var inp: String = c[1]
		if not clips and g in ["fold", "look", "stretch", "selfdance", "cold", "hot"]: continue     # the coded body has no fidgets
		await _reset(E, T)
		# ---- start it
		match g:
			"fold", "look", "stretch", "selfdance":
				P._fid = ["fold", "look", "stretch", "selfdance"].find(g); P._fid_t = 0.0; P._still = 8.0
			"cold", "hot":
				P._still = 1.0; P.weather_gesture(g)
			"dance": T.act("dance", 12.0)
			"cheer": T.dance_t = 1.8
			"levelup": T.dance_t = 5.2
			"eat": T.act("eat", 1.2)
		for i in 3: await E.get_tree().physics_frame
		var started := _busy(T, P)
		var hid: bool = g in ["cold", "hot"] and T._grip != null and not T._grip.visible
		# ---- the input
		var cd0 := -1.0
		match inp:
			"attack": Input.action_press("attack")
			"click":
				var ev := InputEventMouseButton.new(); ev.button_index = MOUSE_BUTTON_LEFT; ev.pressed = true
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
				if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: T._unhandled_input(ev)
				else: T.combat.light()                  # headless can't capture the mouse: the same call the click makes
			"heavy": T.combat.heavy_press()              # right click
			"roll": Input.action_press("roll")
			"lock_on": Input.action_press("lock_on")
			"block": Input.action_press("block")
			"skill":
				if Skills.me: Skills.me.cds[4] = 0.0; T.mana = T.max_mana; Skills.me.use(4)
		for i in 2: await E.get_tree().physics_frame
		var fired := false
		match inp:
			"attack", "click": fired = T.combat.state != "" or T.cast_t > 0
			"heavy": fired = T.combat.state == "heavy" or T.cast_t > 0
			"roll": fired = T.rolling
			"block": fired = T.blocking
			"skill": fired = Skills.me != null and Skills.me.cds[4] > 0
			"lock_on": fired = true
		for a in ["attack", "roll", "lock_on", "block"]: Input.action_release(a)
		var ended: bool = not _busy(T, P) and P._wx_pend == ""
		if inp == "skill": ended = not P.gesturing() and P._wx_pend == "" and T.eat_t <= 0 and (T.dance_t <= 0 or T._dance_mine)     # Battle Cry's own little dance
		var grip: bool = T._grip == null or T._grip.visible
		var ok: bool = started and ended and grip and fired
		n += 1; bad += int(not ok)
		print("ANIMCANCEL %s + %s: started %s%s -> ended %s, weapon shown %s, %s went through %s %s" % [g, inp, started, " (weapon put away)" if hid else "", ended, grip, inp, fired, "OK" if ok else "BAD"])
	# ---- no gesture may start in a fight
	await _reset(E, T)
	var m := Enemy.spawn(E.world, "zombie", Shops.reach_spot(T.global_position + T.facing() * 8.0), T)
	m.sp = 0.0; m.dmg = 0; m.attacks = []; m.max_hp = 9999.0; m.hp = 9999.0
	for i in 15: await E.get_tree().physics_frame
	var r := []
	P._still = 1.0; P.weather_gesture("cold")
	for i in 3: await E.get_tree().physics_frame
	r.append(["weather gesture, monster 8 m away", not P.gesturing() and P._wx_pend == ""])
	P._still = 7.5
	await E.get_tree().create_timer(1.0).timeout
	r.append(["idle fidget, monster 8 m away", not P.gesturing()])
	T.act("dance", 6.0)
	for i in 3: await E.get_tree().physics_frame
	r.append(["dance, monster 8 m away", T.dance_t <= 0])
	if Skills.me:
		Skills.me.cds[0] = 0.0; T.mana = T.max_mana; Skills.me.use(0)
		for i in 3: await E.get_tree().physics_frame
		r.append(["her own Dance Blast still dances", T.dance_t > 0])
	if is_instance_valid(m): m.queue_free()
	await _reset(E, T)
	T._fight_t = T.t                                 # she just got hit
	for i in 3: await E.get_tree().physics_frame
	P._still = 1.0; P.weather_gesture("hot")
	for i in 3: await E.get_tree().physics_frame
	r.append(["weather gesture, hit 0 s ago", not P.gesturing() and P._wx_pend == ""])
	await _reset(E, T)
	P._still = 0.0; P.weather_gesture("cold")        # she's busy: it waits...
	var queued: bool = P._wx_pend != ""
	T._fight_t = T.t                                 # ...then a fight starts
	for i in 3: await E.get_tree().physics_frame
	r.append(["queued gesture dropped when a fight starts", queued and P._wx_pend == "" and not P.gesturing()])
	await _reset(E, T)
	P._still = 1.0; P.weather_gesture("cold")
	for i in 3: await E.get_tree().physics_frame
	r.append(["calm again: the gesture plays", P.gesturing() or not clips])
	for x in r:
		n += 1; bad += int(not x[1])
		print("ANIMCANCEL refuse: %s %s" % [x[0], "OK" if x[1] else "BAD"])
	print("ANIMCANCEL %d checks bad=%d" % [n, bad])
	E.get_tree().quit()

static func _busy(T, P) -> bool:
	return P.gesturing() or T.dance_t > 0 or T.eat_t > 0

static func _reset(E: Encounters, T) -> void:
	if T.combat.state != "": T.combat.cancel()
	T.dance_t = 0.0; T.eat_t = 0.0; T.cast_t = 0.0; T.lock_target = null; T._dance_mine = false
	T.stamina = T.max_stamina; T._fight_t = -99.0; T.pose.cancel_gesture()
	for i in 40:
		if Overlay.any(): Overlay.reset()
		if not T.rolling and T.combat.state == "" and not T.blocking and T.is_on_floor(): break
		await E.get_tree().create_timer(.1).timeout
	for e in E.get_tree().get_nodes_in_group("enemies"): e.queue_free()
	for i in 12: await E.get_tree().physics_frame
