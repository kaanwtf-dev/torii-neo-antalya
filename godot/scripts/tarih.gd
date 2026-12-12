# 9.4 TARİH: bronze history plaques at the Sacramento places (Tower Bridge, the old town, the riverboat, the Ziggurat,
# CalSTRS, the Capitol and its park). E reads one: two easy Turkish sentences with the English under them, one word
# for her word book. All of them found = a reward. The texts live in assets/side/tarih.json; every fact in there was
# looked up (see CITY_KIT.md section 13) - look new ones up too, and keep the Turkish at unit 1-6 level.
# Found ids are saved in "tarih" (a list, default empty). The page itself: the I bag, 📚 words, 📜 TARİH (page()).
# Dev: --tarihcheck (headless: every plaque, quest giver and quest spot is reachable; plays the five 9.4 quests through);
#      --tarihshots=DIR (pictures of them, then quits).
class_name Tarih
extends Node

const R := 2.4
const REWARD := {"lira": 500, "int": 1, "gear": {"b": "zincir", "r": "cap+1", "rmax": 3, "lv": 0, "n": "1849 Altın Kolye"}, "teach": ["tarih"]}
const REWARD2 := {"lira": 250, "bag": {"cay": 2}, "teach": ["kule"]}        # 9.7: the six of the new quarter and the mall
const NEW_QUESTS := ["mola", "altin", "parti", "sincap", "odev", "tramvay", "pazar", "yol"]
static var me: Tarih
static var _data: Array = []

var world: Node3D
var torii: Node3D
var hud: Hud
var near := {}                        # the plaque she stands at
var _marks := {}                      # id -> the floating 📜
var _t := 0.0

static func data() -> Array:
	if _data.is_empty(): _data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/side/tarih.json"))
	return _data
static func found() -> Array:
	if not (SaveBridge.data.get("tarih") is Array): SaveBridge.data["tarih"] = []
	return SaveBridge.data["tarih"]

func _init() -> void: me = self
func _exit_tree() -> void: if me == self: me = null

func setup(w: Node3D, p: Node3D, h: Hud) -> void:
	world = w; torii = p; hud = h
	var mesh := _mesh()
	var shp := CylinderShape3D.new(); shp.radius = .3; shp.height = 1.2
	for d in data():
		var n := StaticBody3D.new(); n.position = Vector3(d["x"], d["y"], d["z"]); n.rotation.y = float(d["ry"]); world.add_child(n)
		var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.visibility_range_end = 70.0; n.add_child(mi)
		var cs := CollisionShape3D.new(); cs.shape = shp; cs.position.y = .6; n.add_child(cs)
		var s := Shops.sign3d("📜", Color("ffd66b"), 34, 1.2); s.position.y = 1.75; s.visibility_range_end = 30.0; n.add_child(s); _marks[d["id"]] = s
	_paint()
	for a in OS.get_cmdline_user_args():
		if a == "--tarihcheck": _dev_check.call_deferred()
		elif a == "--tarihfps": _dev_fps.call_deferred()
		elif a.begins_with("--tarihshots="): _dev_shots.call_deferred(a.substr(13))

# one stand for all: a stone foot, two bronze legs, a tilted plate with TARİH and some lines of "writing"
func _mesh() -> Mesh:
	var img := Image.create(48, 32, false, Image.FORMAT_RGBA8); img.fill(Color("5a3d22"))
	img.fill_rect(Rect2i(2, 2, 44, 28), Color("8a6234")); img.fill_rect(Rect2i(3, 3, 42, 26), Color("6b4828"))
	var tx := Kit.text_image("TARİH", {"px": 12, "fg": Color("f6d98a"), "pad": 0})
	img.blend_rect(tx, Rect2i(Vector2i.ZERO, tx.get_size()), Vector2i((48 - tx.get_width()) / 2, 3))
	for k in 4: img.fill_rect(Rect2i(7, 19 + k * 3, [34, 30, 34, 20][k], 1), Color("c9a05e"))
	img.generate_mipmaps()
	var face := StandardMaterial3D.new(); face.albedo_texture = ImageTexture.create_from_image(img); face.roughness = 1.0; face.metallic_specular = 0.0
	face.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	var b := LowPoly.new(); var f := LowPoly.flat_mat(); var br := Color("7a5430")
	b.box(f, Vector3(0, .06, 0), Vector3(.9, .12, .5), Color("b9b2a4"))
	for x: float in [-.32, .32]: b.box(f, Vector3(x, .5, 0), Vector3(.08, .8, .08), br)
	# the plate leans back 35°, its face looks up at whoever stands on its +z side
	var u := Vector3(0, sin(.96), -cos(.96)); var nrm := Vector3(0, cos(.96), sin(.96)); var c := Vector3(0, 1.0, 0); var hw := .52; var hh := .35
	b.beam(f, c - u * hh, c + u * hh, hw * 2.0, .06, br)
	var o := c + nrm * .04
	b.quad(face, o + Vector3(-hw, 0, 0) - u * hh, o + Vector3(hw, 0, 0) - u * hh, o + Vector3(hw, 0, 0) + u * hh, o + Vector3(-hw, 0, 0) + u * hh, nrm, Color.WHITE)
	var hold := Node3D.new(); add_child(hold); var mi := b.commit(hold, "Plaque"); var m := mi.mesh; hold.queue_free()
	return m

func _paint() -> void:
	for id in _marks: (_marks[id] as Label3D).modulate = Color(1, 1, 1, .35) if found().has(id) else Color("ffd66b")

func _process(dt: float) -> void:
	_t -= dt
	if _t > 0.0 or not is_instance_valid(torii): return
	_t = .15; near = {}
	var q := torii.global_position; var bd := R * R
	for d in data():
		var e := Shops.flat2(torii, d["x"], d["z"])
		if e < bd and absf(q.y - float(d["y"])) < 2.0: bd = e; near = d
	for id in _marks: (_marks[id] as Label3D).text = "📜 E · OKU" if near.get("id", "") == id else "📜"

func prompt(_p: Node3D) -> String:
	return "" if near.is_empty() else "E: 📜 OKU — read the history plaque"

func try_interact(_p: Node3D) -> bool:
	if near.is_empty(): return false
	read(near); return true

func read(d: Dictionary) -> void:
	var F := found(); var fresh := not F.has(d["id"])
	if fresh: F.append(d["id"]); SaveBridge.write(); _paint()
	Shops.sfx("ui_open")
	Tts.say(str(d["tr"]))
	hud.say("📜 " + str(d["t"]), ["[b]%s[/b]\n[i]%s[/i]" % [d["tr"], d["en"]]], func():
		if not fresh: return
		Shops.xp(15); Shops.teach(str(d["word"]))
		hud.toast("📜 TARİH %d / %d" % [F.size(), data().size()], 3.0)
		var st := int(d.get("set", 1))                                  # 9.7: two sets, a reward each; whoever had the first 13 keeps that one
		if data().all(func(q): return int(q.get("set", 1)) != st or F.has(q["id"])): _all(st)
		elif F.size() == 1: Shops.tip("tarih", "📜 HISTORY PLAQUES · TARİH", ["There are [b]%d[/b] of these bronze plaques around Tower Bridge, the old town, the Ziggurat and the Capitol. Each one is a true story about Sacramento, in Turkish and English." % data().size(),
			"Read them all for a reward. The ones you found are in your bag: [b]I[/b] → 📚 words → [b]📜 TARİH[/b]. It also tells you where the others are."]))

func _all(st := 1) -> void:
	hud.banner("📜 TARİHÇİ! · HISTORIAN!\n[font_size=18]%s[/font_size]" % ("You read every plaque of the old town and the river" if st == 1 else "You read every plaque of the new quarter")); Shops.sfx("fanfare")
	if Quests.me: Quests.me._reward(REWARD if st == 1 else REWARD2)
	Shops.xp(300); SaveBridge.write()
	if torii.get("dance_t") != null: torii.set("dance_t", 2.0)

# the TARİH page of the word book (inventory_ui's words tab)
static func page(ui: InventoryUI, body: Node) -> void:
	var F := found()
	ui._rich(body, "[b]📜 TARİH · the history of Sacramento[/b]: [color=#ffd66b]%d[/color] of %d plaques read.%s" % [F.size(), data().size(), " Aferin, tarihçi! 🏆" if F.size() >= data().size() else " Read them all for a reward."], 14, 840)
	for d in data():
		var ok := F.has(d["id"])
		var c: Control = ui._card(body, Color("ffd66b") if ok else Color("3a2f55"), 840)
		ui._rich(c, ("[color=#ffd66b][b]%s[/b][/color]\n%s\n[color=#bfb0e0][i]%s[/i][/color]" % [d["t"], d["tr"], d["en"]]) if ok else "[color=#9a94a8]❔ %s[/color]" % d["where"], 14, 810)

static func guide() -> Dictionary:
	return {"id": "tarih", "ic": "📜", "n": "History plaques", "t": "TARİH · HISTORY", "l": [
		"Bronze plaques at Tower Bridge, Capitol Mall, K Caddesi, the old town, the riverboat, the Ziggurat, CalSTRS and the Capitol tell the [b]true history of Sacramento[/b]: short Turkish, with English. Stand at one and press [b]E[/b].",
		"Find all of them for a reward. Your bag ([b]I[/b] → 📚 words → 📜 TARİH) keeps the ones you read and says where the others stand."],
		"x": ["Read: [b]%d[/b] of %d." % [found().size(), data().size()]]}

# ---------------------------------------------------------------- dev
func _say(t: String) -> void: print("TARIHCHECK ", t)

# free ground: how far from (x, z) the nearest solid thing is at body height, and the ground height there
func _free(x: float, z: float, y: float, r: float, skip := true) -> bool:
	var sh := CapsuleShape3D.new(); sh.radius = r; sh.height = maxf(1.6, r * 2.0)
	var q := PhysicsShapeQueryParameters3D.new(); q.shape = sh; q.transform.origin = Vector3(x, y + .25 + sh.height * .5, z); q.exclude = [(torii as CollisionObject3D).get_rid()]
	for h in world.get_world_3d().direct_space_state.intersect_shape(q, 8):
		if skip and h["collider"].get_parent() == world and h["collider"] is StaticBody3D and (h["collider"] as Node3D).position.distance_to(Vector3(x, y, z)) < .1: continue
		_hit = str((h["collider"] as Node).get_path()).right(60); return false
	return true
var _hit := ""

# taken = something stands there (a plaque, a person): the ground is measured beside it, where she'd stand
func _spot(nm: String, x: float, z: float, y: float, r := .6, taken := INF) -> bool:
	var g := Shops.ground_y(x, z, y + 1.5) if taken == INF else Shops.ground_y(x + sin(taken) * 1.2, z + cos(taken) * 1.2, y + 1.5)
	var ok := _free(x, z, g, r) if taken == INF else _free(x + sin(taken) * 1.2, z + cos(taken) * 1.2, g, .45, false)
	var dry := true
	for w in (torii.get("water") if torii.get("water") is Array else []): if y < 1.0 and x > float(w[0]) and x < float(w[1]) and z > float(w[2]) and z < float(w[3]): dry = false
	var open := 0
	for k in 8: if _free(x + sin(k * PI * .25) * 1.7, z + cos(k * PI * .25) * 1.7, Shops.ground_y(x + sin(k * PI * .25) * 1.7, z + cos(k * PI * .25) * 1.7, y + 1.5), .4, false): open += 1
	var good := ok and dry and open >= (2 if r < .5 else 4) and absf(g - y) < .35
	var hint := ""
	if not good:
		for ring in range(1, 8):
			for k in 12:
				var a := k * TAU / 12; var nx := x + sin(a) * ring; var nz := z + cos(a) * ring; var ny := Shops.ground_y(nx, nz, y + 1.5)
				if hint == "" and absf(ny - y) < .3 and _free(nx, nz, ny, 1.2): hint = " free: (%.1f, %.2f, %.1f)" % [nx, ny, nz]
	_say("%s %s (%.1f, %.1f) ground %.2f want %.2f open %d/8%s%s" % ["ok " if good else "BAD", nm, x, z, g, y, open, "" if dry else " WATER", "" if good else " hit %s%s" % [_hit, hint]])
	return good

func _dev_check() -> void:
	await get_tree().create_timer(4.0).timeout
	await get_parent().call("_dev_clear", hud)
	if Spawner.me: Spawner.me.enabled = false
	torii.set_physics_process(false)
	var Q := Quests.me; var bad := 0; var ids := {}
	for d in data():
		ids[d["id"]] = 1
		if not _spot("plaque " + d["id"], d["x"], d["z"], d["y"], .6, d["ry"]): bad += 1
		if Lessons.me.data["WORDS"].filter(func(w): return w["tr"] == d["word"]).is_empty(): bad += 1; _say("BAD no word " + d["word"])
	if ids.size() != data().size(): bad += 1; _say("BAD double ids")
	for id in NEW_QUESTS:
		var C := Q._chain(id); var G := Q._giver(C["giver"])
		if not _spot("giver " + G["id"], G["x"], G["z"], G["y"], .6, G["npc"]["ry"]): bad += 1
		for d in data(): if Vector2(d["x"], d["z"]).distance_to(Vector2(G["x"], G["z"])) < 5.6: bad += 1; _say("BAD %s too close to %s" % [d["id"], G["id"]])
		for P in C["parts"]:
			for w in P["reward"].get("teach", []): if Lessons.me.data["WORDS"].filter(func(x): return x["tr"] == w).is_empty(): bad += 1; _say("BAD no word " + w)
			for st in P["steps"]:
				for k in ["from", "to"]: if st.has(k) and not _spot(id + " " + k, st[k][0], st[k][1], .15, .6, 1.57): bad += 1
				for p in st.get("pickups", []): if not _spot(id + " item", p[0], p[1], p[2] if p.size() > 2 else .05, .4): bad += 1
				for p in st.get("path", []): if not _spot(id + " path", p[0], p[1], .05, .4): bad += 1
				if st["t"] == "dance" and not _spot(id + " dance", st["x"], st["z"], st["y"]): bad += 1
				if st["t"] == "choice" and st["opts"].filter(func(o): return o.get("ok", false)).size() != 1: bad += 1; _say("BAD choice")
	# play each one: talk, accept, and do what its steps ask, through the same calls her keys make
	Engine.time_scale = 4.0
	for id in NEW_QUESTS:
		SaveBridge.data["lvl"] = maxi(5, SaveBridge.get_i("lvl", 1)); SaveBridge.data["q"].erase(id)
		var lira := SaveBridge.get_i("lira"); var G := Q._giver(Q._chain(id)["giver"])
		Q.abandon(); _go(Vector3(G["x"] + 1.0, G["y"], G["z"])); Q.try_interact(torii)
		var log := ""; var n := 0
		while Q._done(id) == 0 and n < 4000:
			n += 1; await get_tree().process_frame
			if n % 400 == 0: _say("... %s frame %d, %d s, %s, boxes %s, at %s" % [id, n, Time.get_ticks_msec() / 1000, Q.qa, Overlay._open, torii.global_position])
			_quiet()
			if Q.qa.is_empty():
				if hud._choice: hud._pick_choice(0)
				elif Overlay.any(): hud.skip_say()
				continue
			var st := Q.cur_step()
			if st.is_empty(): continue
			if not log.ends_with(str(st["t"]) + str(Q.qa["step"])): log += " " + str(st["t"]) + str(Q.qa["step"])
			if hud._choice:
				if st["t"] == "choice": for k in st["opts"].size():
					if hud._choice and Q.r.get("asked", false): _pick_right(st)
				elif st["t"] == "drill": hud._pick_choice(n % 3)
				continue
			if Overlay.any(): hud.skip_say(); continue
			if st["t"] == "photo":
				for o in Q.r["tg"]: if not Q.r["shot"].has(o) and Q.r["n"] < int(st["n"]): Q.r["shot"].append(o); Q.r["n"] += 1
				Q.next_step(); continue
			if st["t"] == "tram": Carsi.me.last_off = st["stop"]; continue      # (the ride itself: --tramcheck)
			var tg = Q.target()
			if tg is Vector3: _go(Vector3(tg.x, tg.y, tg.z))
		var ok := Q._done(id) == 1 and SaveBridge.get_i("lira") > lira and not is_instance_valid(Q.kaan_out)
		if not ok: bad += 1; _say("stuck on %s at %s" % [Overlay._open, Q.qa])
		_say("%s quest %s:%s (%d frames, %d s) lira +%d" % ["ok " if ok else "BAD", id, log, n, Time.get_ticks_msec() / 1000, SaveBridge.get_i("lira") - lira])
	# every plaque through the real E path, then the reward and the save
	SaveBridge.data["tarih"] = []; var l0 := SaveBridge.get_i("lira")
	for d in data():
		_go(Vector3(d["x"] + sin(d["ry"]) * 1.2, d["y"], d["z"] + cos(d["ry"]) * 1.2))
		for i in 40:
			await get_tree().process_frame
			if Overlay.any(): hud.skip_say()
			_quiet()
		_t = 0.0; _process(.0)
		if near.get("id", "") != d["id"] or not get_parent().call("_interact", torii) or not found().has(d["id"]): bad += 1; _say("BAD E at plaque %s" % d["id"])
	for i in 60:
		await get_tree().process_frame
		if Overlay.any(): hud.skip_say()
	var sv = JSON.parse_string(SaveBridge._read(SaveBridge.KEY))
	var fin: bool = SaveBridge.get_i("lira") - l0 >= 750 and sv is Dictionary and sv.get("tarih", []).size() == data().size()
	if not fin: bad += 1
	_say("%s plaques %d/%d reward +%d lira, saved %s" % ["ok " if fin else "BAD", found().size(), data().size(), SaveBridge.get_i("lira") - l0, sv.get("tarih", []).size()])
	_say("done bad=%d" % bad); Engine.time_scale = 1.0
	get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)

# the XP and the words of the test itself bring perk cards and word quizzes: not now
func _quiet() -> void:
	Lessons.me.quiz_pend = false
	if LevelUp.me: LevelUp.me.close_tip(); LevelUp.me._perk.visible = false
	for k in Overlay._open.keys(): if not k in ["say", "choice"]: Overlay.close(k)

func _go(v: Vector3) -> void: torii.global_position = v; torii.set("velocity", Vector3.ZERO)

# the buttons are shuffled: find the right sentence on them
func _pick_right(st: Dictionary) -> void:
	var want := ""
	for o in st["opts"]: if o.get("ok", false): want = str(o["t"])
	var i := 0
	for b in hud._choice.find_children("*", "Button", true, false):
		if str(b.text).contains(want): hud._pick_choice(i); return
		i += 1

# --tarihfps: the same street view with and without the plaques and the five givers (windowed)
func _dev_fps() -> void:
	await get_tree().create_timer(7.0).timeout
	await get_parent().call("_dev_clear", hud)
	if Spawner.me: Spawner.me.enabled = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0
	var names := Quests.me.givers.filter(func(g): return g["G"].has("npc")).map(func(g): return g["G"]["name"])
	var mine: Array = _marks.values().map(func(l): return l.get_parent()) + Npc.all.filter(func(n): return is_instance_valid(n) and n.npc_name in names)
	_go(Vector3(-196.5, .3, -18)); torii.set("yaw", 0.0); torii.call("snap_camera")
	var sum := [0.0, 0.0]
	for k in 12:
		for n in mine: n.visible = k % 2 == 0; n.process_mode = Node.PROCESS_MODE_INHERIT if k % 2 == 0 else Node.PROCESS_MODE_DISABLED
		for _i in 20: await get_tree().process_frame
		var t0 := Time.get_ticks_usec(); var fr := 0
		while Time.get_ticks_usec() - t0 < 1500000: await get_tree().process_frame; fr += 1
		sum[k % 2] += 1500.0 / fr
	print("TARIHFPS with %.2f ms, without %.2f ms" % [sum[0] / 6.0, sum[1] / 6.0])
	get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)

func _dev_shots(dir: String) -> void:
	await get_tree().create_timer(6.0).timeout
	await get_parent().call("_dev_clear", hud)
	if Spawner.me: Spawner.me.enabled = false
	var only := ""
	for a in OS.get_cmdline_user_args(): if a.begins_with("--tarihviews="): only = a.substr(13)
	var cam := Camera3D.new(); cam.fov = 55.0; cam.far = 600.0; world.add_child(cam)
	var V := []
	for d in data(): V.append(["p_" + d["id"], Vector3(d["x"], d["y"], d["z"]), float(d["ry"]), 3.4])
	for id in NEW_QUESTS:
		var G := Quests.me._giver(Quests.me._chain(id)["giver"]); V.append(["g_" + G["id"], Vector3(G["x"], G["y"], G["z"]), float(G["npc"]["ry"]), 4.6])
	if SkyCycle.me: SkyCycle.me._pin_h = 14.0
	V.append(["a_bridge", Vector3(-184, 26, -8), 0.0, 14.0])
	for v in V:
		hud.skip_say()
		for n in get_tree().root.find_children("*", "CanvasLayer", true, false): (n as CanvasLayer).visible = str(v[0]).begins_with("ui")
		if only != "" and not (v[0] in only.split(",")): continue
		var f := Vector3(sin(v[2] + .5), 0, cos(v[2] + .5)); var s := Vector3(f.z, 0, -f.x)
		_go(v[1] + f * 1.4 + s * 1.5); cam.global_position = v[1] + f * float(v[3]) + Vector3(0, 2.1, 0); cam.look_at(v[1] + Vector3(0, 1.2, 0)); cam.make_current()
		for _i in 50: await get_tree().process_frame
		RenderingServer.force_draw(); get_viewport().get_texture().get_image().save_png(dir.path_join(v[0] + ".png"))
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false): (n as CanvasLayer).visible = true
	if only == "" or "ui" in only:
		torii.get("cam").make_current()
		SaveBridge.data["tarih"] = data().slice(0, 4).map(func(d): return d["id"])
		var d: Dictionary = data()[4]; _go(Vector3(d["x"] + 1.3, d["y"], d["z"])); torii.set("yaw", PI * .5); torii.call("snap_camera")
		for _i in 40: await get_tree().process_frame
		read(d)
		for _i in 90: await get_tree().process_frame
		await _snap(dir, "ui_read"); hud.skip_say()
		for _i in 30: await get_tree().process_frame
		hud.skip_say(); Overlay.reset()
		InventoryUI.me._tarih = true; InventoryUI.me.open("words")
		for _i in 30: await get_tree().process_frame
		await _snap(dir, "ui_page"); InventoryUI.me.close()
		Quests.me.start("mola"); Quests.me.next_step(); hud.skip_say(); _go(Vector3(-242.3, .1, -50.6)); torii.set("yaw", -PI * .35); torii.call("snap_camera")
		for _i in 60: await get_tree().process_frame
		hud.skip_say()
		for _i in 60: await get_tree().process_frame
		await _snap(dir, "ui_kaan"); hud._pick_choice(-1); Quests.me.abandon()
		Quests.me.start("parti"); Quests.me.next_step(); Quests.me.next_step(); Overlay.reset(); _go(Vector3(-207.6, 5.05, -78.6)); torii.set("yaw", 0.0); torii.call("snap_camera")
		for _i in 30: await get_tree().process_frame
		hud.skip_say()
		for _i in 90: await get_tree().process_frame
		await _snap(dir, "ui_dance")
		Quests.me.abandon(); Quests.me.start("altin"); _go(Vector3(-189, .1, -44)); torii.set("yaw", 0.0); torii.call("snap_camera")
		for _i in 25: await get_tree().process_frame
		hud.skip_say()
		for _i in 20: await get_tree().process_frame
		await _snap(dir, "ui_goblin")
	print("TARIHSHOTS done"); get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)

func _snap(dir: String, nm: String) -> void:
	RenderingServer.force_draw(); await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(dir.path_join(nm + ".png"))
