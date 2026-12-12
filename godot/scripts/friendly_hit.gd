# 8.6: hitting someone who isn't a monster. People (every Npc: walkers, bustle, patio sitters, vendors, quest
# givers, story people), Bandit and the little animals are in the group "friendly". A swing or a shot that
# reaches one does NO damage (they have no HP and nothing counts: no lira, no XP, no wear on the weapon):
# they flinch, yelp (pitched up) and say a Sehir "ouch" line with the English; walkers sometimes hurry off
# a few steps grumbling. Each one has a short cooldown so a combo doesn't spam it.
class_name FriendlyHit
extends RefCounted

const CD_MS := 700          # between flinches of the same person
const SAY_MS := 2600        # between their bubbles

static func _ok(n) -> bool:
	if not (is_instance_valid(n) and n is Node3D and (n as Node3D).is_visible_in_tree()): return false
	return not (n is Bandit and (n as Bandit).busy())

# melee: everyone in the arc that this move hasn't touched yet (hits = the move's own already-hit set)
static func strike_arc(p: Node3D, rng: float, arc: float, hits: Dictionary, ring := false) -> int:
	var n := 0
	var f: Vector3 = p.facing() if p.has_method("facing") else -p.global_basis.z
	var c := p.global_position
	for e in p.get_tree().get_nodes_in_group("friendly"):
		if not _ok(e): continue
		var id: int = e.get_instance_id()
		if hits.has(id): continue
		var to: Vector3 = e.global_position - c
		if absf(to.y) > 2.4: continue
		to.y = 0
		var d := to.length()
		if d > rng + .3: continue
		if not ring and d > .45 and absf(f.signed_angle_to(to / d, Vector3.UP)) > arc: continue
		hits[id] = true
		react(e, to / d if d > .01 else f)
		n += 1
	return n

# shots: the first friendly the segment from -> to passes through (null = none)
static func on_path(tree: SceneTree, from: Vector3, to: Vector3) -> Node3D:
	var seg := to - from
	for e in tree.get_nodes_in_group("friendly"):
		if not _ok(e): continue
		var dog: bool = e is Bandit or e.has_meta("critter")
		var c: Vector3 = e.global_position + Vector3(0, .5 if dog else 1.1, 0)
		var k := clampf((c - from).dot(seg) / maxf(seg.length_squared(), 1e-6), 0.0, 1.0)
		var near := from + seg * k
		if Vector2(near.x - c.x, near.z - c.z).length() > (.6 if dog else .55) or absf(near.y - c.y) > (.6 if dog else 1.1): continue
		return e
	return null

static func react(e: Node3D, dir: Vector3) -> void:
	if e is LootGoblin: (e as LootGoblin).thief_hit(dir); return          # 8.12: one hit and he drops the sack
	var now := Time.get_ticks_msec()
	if now - int(e.get_meta("bonk_ms", -100000)) < CD_MS: return
	e.set_meta("bonk_ms", now)
	var head := e.global_position + Vector3(0, 2.3, 0)
	if e is Bandit:
		(e as Bandit).yelp()                                   # "KAİ!" and his yelp, he shakes it off
		return
	var animal := e.has_meta("critter")
	if e.has_method("bonk"): e.bonk(dir)
	else: _wobble(e)
	if animal:
		head = e.global_position + Vector3(0, 1.2, 0)
		Audio.sfx("yelp", e.global_position, .7, randf_range(1.3, 1.6))
	else:
		Audio.sfx("hurt", e.global_position, .6, randf_range(1.55, 1.85))
	if now - int(e.get_meta("bonk_say_ms", -100000)) < SAY_MS: return
	e.set_meta("bonk_say_ms", now)
	var ln := Sehir.line("ouch")
	if Fx.me and ln[0] != "": Fx.me.label(head, "%s (%s)" % [ln[0], ln[1]], Color("ffe9fb"), 2.2, true)
	# walkers sometimes hurry off, grumbling
	if e is Npc and (e as Npc).mode == "walk" and randf() < .5:
		(e as Npc).hurry_t = 3.0
		var gl := Sehir.line("ouch_grumble")
		var tree := e.get_tree()
		if tree and gl[0] != "":
			tree.create_timer(.9).timeout.connect(func():
				if is_instance_valid(e) and Fx.me: Fx.me.label(e.global_position + Vector3(0, 2.3, 0), "%s (%s)" % [gl[0], gl[1]], Color("ffe9fb"), 2.2, true))

# a little shake for things with no bonk() of their own (the animals)
static func _wobble(e: Node3D) -> void:
	var tw := e.create_tween()
	var r0 := e.rotation.z
	tw.tween_property(e, "rotation:z", r0 + .35, .06)
	tw.tween_property(e, "rotation:z", r0 - .25, .08)
	tw.tween_property(e, "rotation:z", r0, .1)

# dev: --bonktest (headless) — swings at air / a cat / an imp and prints BONK lines: durability only drops on the
# imp, the cat flinches with a bubble and takes nothing, the imp squeaks once and then waits for its cooldown
static func dev_test(p) -> void:
	var tree: SceneTree = p.get_tree()
	await tree.create_timer(1.5).timeout
	var A = Arsenal.me
	var wid := ""
	for id in A.W:
		if A.W[id].get("dur") != null and not A.weapon_info(id)["ranged"] and not A.weapon_info(id)["shock"]: wid = id; break
	A.give_weapon(wid, true); A.equip_id(p, wid)
	var dur = func(): return int(A._durs().get(wid, -1))
	var f: Vector3 = p.facing()
	var d0: int = dur.call()
	p.combat._hits = {}; p.combat._connected = false
	p.combat._strike(2.4, 1.1, 1.0, {})
	print("BONK air: dur %d -> %d" % [d0, dur.call()])
	var cat := Npc.critter("cat"); p.get_parent().add_child(cat); cat.global_position = p.global_position + f * 1.5
	var ppl := 0
	for n in tree.get_nodes_in_group("friendly"): if n is Npc: ppl += 1
	d0 = dur.call()
	p.combat._hits = {}; p.combat._connected = false
	var n := strike_arc(p, 2.4, 1.1, {})
	print("BONK cat: friendlies hit=%d bonked=%s dur %d -> %d (people in group: %d)" % [n, cat.has_meta("bonk_say_ms"), d0, dur.call(), ppl])
	var shot := ""
	for a in OS.get_cmdline_user_args(): if a.begins_with("--bonkshot="): shot = a.substr(11)
	if shot == "": cat.global_position = p.global_position + f * 40.0
	else: cat.global_position += p.facing().cross(Vector3.UP) * 1.2
	var imp: Enemy = Enemy.spawn(p.get_parent(), "imp", p.global_position + f * 1.6, p)
	await tree.process_frame
	d0 = dur.call()
	p.combat._hits = {}; p.combat._connected = false
	p.combat._strike(2.4, 1.1, .01, {})
	p.combat._strike(2.4, 1.1, .01, {})                 # same move again: no second wear
	print("BONK imp: dur %d -> %d (one move)" % [d0, dur.call()])
	imp.imp_cd = 0.0; imp._imp_quip(1.0); var c1 := imp.imp_cd
	imp._imp_quip(1.0)
	print("BONK imp squeak: cd after=%.1f (10-20) line=%s" % [c1, Sehir.line("imp")])
	if shot != "":
		cat.set_meta("bonk_ms", -100000); cat.set_meta("bonk_say_ms", -100000); react(cat, f)
		await tree.create_timer(.35).timeout
		await RenderingServer.frame_post_draw
		var img: Image = tree.root.get_texture().get_image()    # the whole window: the bubbles are drawn over the 3D view
		img.save_png(shot); print("BONK shot ", shot)
	tree.root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
