# 7.2's side quests (QGIVERS / QUESTS / questStart / questNext / questPartDone / questInteract / questPanel):
# five people with three-part stories each (assets/side/quests.json). A gold "!" over a giver = something for
# her; "⏳" = come back at a higher level. One quest part at a time, alongside the main story. The active part
# gets a green marker, an arrow over her head and a gold line under the mission text; J's quest log lists every
# chain (main.gd / the inventory decide where J goes: log_bbcode() or toggle_log()).
# Step kinds (7.2's STEP.* + quest-only ones): race (rings, bike, rival), chase, escort, deliver (pick-up, stops,
# clock), photo (T), choice (answer in Turkish), talk (go back to the giver), goto, kill, collect, boss (phases).
# Save like 7.2: q = {chain: parts done}, qa = {id, part} — a part in progress restarts from its first step.
class_name Quests
extends Node

static var me: Quests
var D := {}
var torii: Node3D
var hud: Hud
var world: Node3D
var qa := {}                    # {id, part, step, left, cnt}; empty = no quest running
var r := {}                     # the running step's own state (rings, runner, escort...)
var boss: Node3D
var givers: Array = []          # {G, mark, low}
var marker: Node3D
var nav: Node3D
var line: RichTextLabel
var _layer: CanvasLayer
var _log: PanelContainer
var _t := 0.0
var _hud_t := 0.0
var nermin: Node3D

const TIPS := {
	"quests": ["📜 SIDE QUESTS · YAN GÖREVLER", ["People around the map have their own stories for you now. Look for a gold [b]![/b] over someone's head.",
		"Every story has [b]3 parts[/b]. Talk with [b]E[/b]; each part shows its recommended level.",
		"Your active quest gets a [color=#3dff9e]green marker[/color] and its own gold line under your mission. [b]J[/b] opens the quest log.",
		"They run alongside the main story. Rewards include lira, XP and [b]named gear you can't get anywhere else[/b]."]],
	"race": ["🏁 RACES · YARIŞ", ["Ride through the glowing [b]rings[/b] in order. The [b]first ring starts the clock[/b].",
		"The arrow always points at the next ring. Some races need the bike — hop on with [b]E[/b].", "Some races have a [b]rival[/b]. Beat them to the last ring. [i]yarış[/i] = race."]],
	"chase": ["🏃 CHASES · KOVALAMACA", ["Someone is running away — [b]catch them[/b] by getting right up close (running or on the bike).",
		"Let them get too far away for too long and they escape — then you start again."]],
	"escort": ["🛡 ESCORTS · KORUMA", ["Someone needs you to get them somewhere safely. They only walk while you stay [b]close[/b].",
		"Monsters will come for them. Their health is on the quest line. If it runs out, you start over."]],
	"deliver": ["📦 DELIVERIES · KURYE", ["Pick the package up, then get it to the marked place [b]before the timer runs out[/b].",
		"The bike is your friend. [i]Acele et![/i] = hurry up!"]],
	"photo": ["📸 PHOTO HUNTS · FOTOĞRAF", ["Find what you are asked to photograph (a 📸 floats above it).", "Get it on screen, reasonably close, and press [b]T[/b]."]],
	"drop": ["🎒 DROPS · GANİMET", ["Some quests want things that monsters carry. Beat the right monsters and pick up what they drop.",
		"Not every monster drops one, but [b]never more than two in a row[/b] come up empty. The count is on the gold quest line."]],
	"pick": ["🧩 PUZZLES · BULMACA", ["Read the [b]Turkish clue[/b] on the gold quest line, then walk up to the right lamp, sign or box and press [b]E[/b].",
		"Lamps go in the order the clue says. A wrong one is fine: you just try again, and after two misses the English is shown too."]],
	"word": ["✍ WORD TILES · KELİME", ["Glowing [b]word tiles[/b]! Touch them with [b]E[/b] in [b]Turkish word order[/b] and the sentence builds up on the gold quest line.",
		"Turkish likes the [b]verb at the end[/b], and question words like [i]mı / mi / mu / mü[/i] come [b]last[/b]. A wrong word just says try again."]],
	"door": ["🚪 DOORS · KAPILAR", ["Little front doors with [b]house numbers[/b]. Read the Turkish number on the gold quest line and knock with [b]E[/b] on the right door.",
		"[i]bir 1 · iki 2 · üç 3 · dört 4 · beş 5 · altı 6 · yedi 7 · sekiz 8 · dokuz 9 · on 10 · yirmi 20 · otuz 30 · kırk 40 · elli 50[/i]. A wrong door gets a grumpy neighbour, nothing worse."]],
	"choice": ["💬 TURKISH CHOICES", ["Some people ask you to [b]answer in Turkish[/b]. Pick the right sentence with [b]1–4[/b].",
		"A wrong answer never ends the quest — they react, and you try again. The English is always shown."]],
}

var mert: Mert                    # 10.5.1: the replay guy by HOME (mert.gd)

func setup(w: Node3D, p: Node3D, h: Hud) -> void:
	me = self; world = w; torii = p; hud = h
	D = JSON.parse_string(FileAccess.get_file_as_string("res://assets/side/quests.json"))
	_layer = CanvasLayer.new(); _layer.layer = 3; add_child(_layer)
	line = Shops.rich("", 15, Color("ffd66b"), 450); Shops.pin_right(line, Vector2(500, 96), 450)
	line.add_theme_color_override("font_outline_color", Color(0, 0, 0, .85)); line.add_theme_constant_override("outline_size", 6)
	_layer.add_child(line)
	for G in D["QGIVERS"]:
		var y := float(G["y"]) if G.has("y") else Shops.ground_y(G["x"], G["z"])      # 9.4: the Sacramento places are built after this
		if not G.has("y"): G["y"] = y          # 10.3: the body stands on it too (Selin / Can were 4 m inside Yeşiltepe's hill at y 0.05)
		if G.has("npc"): _body(G)
		var m := Shops.sign3d("🔁" if G.get("replay", false) else "!", Color("8ff2ff") if G.get("replay", false) else Color("ffd66b"), 110 if G.get("replay", false) else 150, 6.0); m.position = Vector3(G["x"], y + 3.3, G["z"]); world.add_child(m)
		var lo := Shops.sign3d("⏳", Color("9a88c0"), 90, 6.0); lo.position = Vector3(G["x"], y + 3.2, G["z"]); lo.visible = false; world.add_child(lo)
		var nm := Shops.sign3d(G["name"], Color("8ff2ff"), 34, 6.0); nm.position = Vector3(G["x"], y + 2.55, G["z"]); world.add_child(nm)
		givers.append({"G": G, "mark": m, "low": lo, "y": y})
	# the green quest marker and the arrow over her head (7.2's QSTATE.marker / nav)
	marker = Node3D.new(); world.add_child(marker); marker.visible = false
	var g := Color(.24, 1, .62, .85)
	var oct := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = .5; sm.height = 1.0; sm.radial_segments = 4; sm.rings = 2
	oct.mesh = sm; oct.material_override = _glow(g); oct.position.y = 3; oct.name = "oct"; marker.add_child(oct)
	var ring := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = 1.7; tm.outer_radius = 1.9; tm.rings = 20; tm.ring_segments = 6
	ring.mesh = tm; ring.material_override = _glow(Color(g, .5)); ring.position.y = .1; marker.add_child(ring)
	nav = Node3D.new(); world.add_child(nav); nav.visible = false
	var cone := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0; cm.bottom_radius = .2; cm.height = .55; cm.radial_segments = 5
	cone.mesh = cm; cone.material_override = _glow(g); cone.rotation.x = -PI / 2; nav.add_child(cone)
	Shops.on_kill(_on_kill)
	Bus.on("pickup", _on_bus_pickup)
	# questLoad(): a part in progress picks up again a few seconds after loading
	if not (SaveBridge.data.get("q") is Dictionary): SaveBridge.data["q"] = {}
	var sq = SaveBridge.data.get("qa")
	if sq is Dictionary and _chain(str(sq.get("id", ""))) and _done(str(sq["id"])) == int(sq.get("part", -1)):
		await get_tree().create_timer(4.0).timeout
		if qa.is_empty():
			start(str(sq["id"])); hud.toast("📜 Your side quest picks up where it started.", 4.5)

# 9.4: a giver with an "npc" brings their own body ({kind, img, ry, look}; ghost = see-through). The older five stand in people.json.
func _body(G: Dictionary) -> void:
	var d: Dictionary = G["npc"]
	var n := Npc.new(); world.add_child(n)
	n.setup(str(d["kind"]), "res://assets/npc/%s_%d.png" % [d["kind"], int(d["img"])], 1.0, torii, int(d.get("look", -1)), str(d.get("hint", "")))
	n.position = Vector3(G["x"], G["y"], G["z"]); n.rotation.y = float(d.get("ry", 0)); n.base_y = float(G["y"]); n.npc_name = G["name"]
	if d.has("cart"):                                  # her cart, at her left hand
		var c := Node3D.new(); c.position = n.position + Vector3(.15, 0, 1.25); c.rotation.y = n.rotation.y; world.add_child(c)
		var mi := MeshInstance3D.new(); mi.mesh = load("res://scripts/life/life_look.gd").cart_mesh(d["cart"], Sehir.sign("simitci")); mi.visibility_range_end = 90.0; c.add_child(mi)
		var sb := StaticBody3D.new(); var cs := CollisionShape3D.new(); var cy := CylinderShape3D.new(); cy.radius = .55; cy.height = 1.0; cs.shape = cy; cs.position.y = .5; sb.add_child(cs); c.add_child(sb)
	if d.get("mert", false):
		mert = Mert.dress(n)          # 10.5.1: moustache, cigarette, pack, lighter, his habits
		if mert.tip != null: mert.sit_cafe()          # 10.8: on his plastic chair with a çay
	if d.get("ghost", false):
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			var m = (mi as MeshInstance3D).material_override
			if m is StandardMaterial3D:
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS; m.albedo_color = Color(.72, .95, 1.0, .62)
				m.emission_enabled = true; m.emission = Color(.2, .42, .5); (mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var hat := Node3D.new(); n._model.add_child(hat); hat.scale = Vector3.ONE / n.scale.x
		var sk := n.find_children("*", "Skeleton3D", true, false)
		if sk.size():                                  # a felt miner's hat that follows his head
			var at := BoneAttachment3D.new(); sk[0].add_child(at); at.bone_name = "head"
			hat.reparent(at, false); hat.global_position = n.global_position; hat.global_rotation = n.global_rotation
			hat.global_position.y = n.global_position.y + float(Npc.PERSON_H) * .955
		MobModels.cyl(hat, .3, .3, .035, Vector3.ZERO, Color("8fd0d8")); MobModels.cyl(hat, .13, .17, .17, Vector3(0, .09, 0), Color("8fd0d8"))

func _on_bus_pickup(d: Dictionary) -> void:
	if not d.get("side", false): _on_item(Quests.pickup_kind(d))

# items.gd sends {id: "cocktail", kind: "item"}; side drops send {id, kind} both = the item
static func pickup_kind(d: Dictionary) -> String:
	var k := str(d.get("kind", ""))
	if k == "" or k == "item" or k == "gear" or k == "weapon": k = str(d.get("id", k))
	return k

static func _glow(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = c
	if c.a < 1: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

func _chain(id: String) -> Dictionary:
	for Q in D["QUESTS"]: if Q["id"] == id: return Q
	return {}

func _giver(id: String) -> Dictionary:
	for G in D["QGIVERS"]: if G["id"] == id: return G
	return {}

func _done(id: String) -> int: return int((SaveBridge.data["q"] as Dictionary).get(id, 0))

func cur_step() -> Dictionary:
	if qa.is_empty(): return {}
	var P: Dictionary = _chain(qa["id"])["parts"][qa["part"]]
	return P["steps"][qa["step"]] if qa["step"] >= 0 and qa["step"] < P["steps"].size() else {}

# questAvail(): done / active / busy / low / ok
func avail(G: Dictionary) -> String:
	var Q := {}
	for x in D["QUESTS"]: if x["giver"] == G["id"]: Q = x
	if Q.is_empty(): return ""
	var pi := _done(Q["id"])
	if pi >= Q["parts"].size(): return "done"
	if not qa.is_empty(): return "active" if qa["id"] == Q["id"] else "busy"
	return "low" if SaveBridge.get_i("lvl", 1) < int(Q["parts"][pi]["rl"]) else "ok"

func _bb(s) -> String: return Rich.to_bb(str(s))
func _bbs(a: Array) -> Array: return a.map(func(x): return Rich.to_bb(str(x)))

# ---------------------------------------------------------------- flow
func start(id: String) -> void:
	var Q := _chain(id)
	if Q.is_empty(): return
	qa = {"id": id, "part": _done(id), "step": -1, "left": 0, "cnt": 0}
	SaveBridge.data["qa"] = {"id": id, "part": qa["part"]}
	Shops.tip("quests", TIPS["quests"][0], TIPS["quests"][1])
	hud.banner("📜 %s\n[font_size=18]%s[/font_size]" % [Q["t"], Q["parts"][qa["part"]]["n"]]); Shops.sfx("divine")
	next_step()

func next_step() -> void:
	if qa.is_empty(): return
	var prev := cur_step()
	if not prev.is_empty(): _end(prev)
	qa["step"] += 1; qa["cnt"] = 0
	var st := cur_step()
	if st.is_empty(): _part_done(); return
	if st.get("nermin", false): _spawn_nermin()
	_begin(st)
	hud.toast("📜 " + _bb(st.get("lab", "")), 5.0)
	_hud_line(); SaveBridge.write()

func _part_done() -> void:
	var id: String = qa["id"]; var Q := _chain(id); var P: Dictionary = Q["parts"][qa["part"]]
	qa = {}; r = {}; SaveBridge.data["qa"] = null; _hud_line()
	var G := _giver(Q["giver"])
	var fin := func():
		(SaveBridge.data["q"] as Dictionary)[id] = _done(id) + 1
		_reward(P.get("reward", {}))
		Shops.xp(int(P.get("xp", 120)))
		hud.banner("📜 GÖREV TAMAM · QUEST DONE\n[font_size=18]%s[/font_size]" % P["n"]); Shops.sfx("fanfare")
		if torii.get("dance_t") != null: torii.dance_t = 2.0
		if _done(id) >= Q["parts"].size(): hud.toast("🏆 [b]%s[/b] — you finished their whole story!" % Q["t"], 8.0)
		else: hud.toast("📜 [b]%s[/b] will have more for you soon — watch for the [color=#ffd66b]![/color]" % G.get("name", "They"), 6.0)
		SaveBridge.write()
	if P.has("outro"): _when_free(func(): hud.say(P.get("who", G.get("name", Q["t"])), _bbs(P["outro"]), func(): fin.call(); _kaan_off()))
	else: fin.call(); _kaan_off()

func _reward(R: Dictionary) -> void:
	if R.has("lira"): Shops.add_lira(int(R["lira"]))
	if R.has("int"):
		SaveBridge.data["int"] = SaveBridge.get_i("int") + int(R["int"])
		hud.toast("🧠 +%d INT — every point is +8%% XP" % int(R["int"]), 5.0)
	for k in (R.get("bag", {}) as Dictionary):
		var b := Shops.bag(); b[k] = mini(10, int(b.get(k, 0)) + int(R["bag"][k]))
	if R.has("gear"):
		var g: Dictionary = R["gear"]
		var rr: int = mini(int(g.get("rmax", 4)), Shops.rar_cap() + 1) if str(g["r"]) == "cap+1" else int(g["r"])
		Shops.gain_gear(Shops.make_gear({"b": g["b"], "r": rr, "lv": SaveBridge.get_i("lvl", 1) + int(g.get("lv", 0)), "n": g["n"]}))
	for w in R.get("teach", []):
		if w is Array:
			if Lessons.me: Lessons.me.teach(str(w[0]), {"tr": w[0], "en": w[1], "e": w[2] if w.size() > 2 else "📘"})      # 10.0: a word the book list doesn't have
		else: Shops.teach(w)

# questAbandon(): ⏸ put on hold
func abandon() -> void:
	if qa.is_empty(): return
	var st := cur_step()
	if not st.is_empty(): _end(st)
	if is_instance_valid(boss): boss.queue_free()
	boss = null; qa = {}; r = {}; SaveBridge.data["qa"] = null; _hud_line(); _kaan_off()
	hud.toast("📜 Quest put on hold — talk to them again whenever you like.", 4.5); SaveBridge.write()

func _when_free(cb: Callable) -> void:
	var n := 0
	while Overlay.any() and n < 240:
		n += 1; await get_tree().create_timer(.25).timeout
	cb.call()

func _on_kill(e) -> void:
	var st := cur_step()
	if st.get("t") == "drop": _drop_roll(st, e); return
	if st.get("t") != "kill": return
	if st.get("mob") != null and str(st["mob"]) != Shops.kind_of(e): return
	qa["left"] -= 1; _hud_line()
	if qa["left"] <= 0: next_step()

func _on_item(kind: String) -> void:
	var st := cur_step()
	if not (st.get("t") in ["collect", "drop"]) or st.get("item") != kind: return
	qa["cnt"] += 1; qa["left"] -= 1; Shops.sfx("ding")
	if st.has("pages"):
		var pg: Array = st["pages"][(int(qa["cnt"]) - 1) % st["pages"].size()]
		hud.toast("📄 [b]Page %d/%d[/b]\n[color=#8ff2ff]%s[/color] — [i]%s[/i]" % [qa["cnt"], int(st["n"]), pg[0], pg[1]], 8.5)
	elif st.has("word"): hud.toast("%s [b]%d/%d[/b] · [color=#8ff2ff]%s[/color] = %s" % [st.get("emo", "✨"), qa["cnt"], int(st["n"]), st["word"][0], st["word"][1]], 3.0)
	_hud_line()
	if qa["left"] <= 0: next_step()

# ---------------------------------------------------------------- E (questPrompt / questInteract)
func _near() -> Dictionary:
	for g in givers:
		if Shops.flat2(torii, g["G"]["x"], g["G"]["z"]) < 10: return g["G"]
	return {}

func prompt(_p: Node3D) -> String:
	var k := _spot_near()
	if k >= 0:
		return pick_prompt(cur_step(), k)
	var G := _near()
	if G.is_empty(): return ""
	if G.get("replay", false): return "E: %s — 🔁 do a mission again (Tekrar)" % G["name"]
	var a := avail(G)
	var Q := {}
	for x in D["QUESTS"]: if x["giver"] == G["id"]: Q = x
	var pi := _done(Q["id"])
	match a:
		"ok": return "E: %s — ❗ new quest: %s" % [G["name"], Q["parts"][pi]["n"]]
		"active": return "E: %s — 📜%s" % [G["name"], " report back" if cur_step().get("t") == "talk" else ""]
		"low": return "E: %s — ⏳ come back at level %d" % [G["name"], int(Q["parts"][pi]["rl"])]
	return "E: talk to " + G["name"]

func try_interact(_p: Node3D) -> bool:
	var k := _spot_near()
	if k >= 0: _pick_spot(k); return true
	var G := _near()
	if G.is_empty(): return false
	var n := Npc.find_near(Vector3(G["x"], 0, G["z"]), 2.0)
	if n: n.face(torii.global_position)
	if G.get("replay", false):                         # 10.0: the replay NPC (10.5.1: Mert) offers the replays (Missions.replay_menu)
		if Missions.me: hud.say(G["name"], [_bb((G["chat"] as Array).pick_random())], func(): Missions.me.replay_menu(0, G["name"], _bb(str(G.get("offer", "")))))
		return true
	var a := avail(G)
	var Q := {}
	for x in D["QUESTS"]: if x["giver"] == G["id"]: Q = x
	var pi := _done(Q["id"])
	var P: Dictionary = Q["parts"][mini(pi, Q["parts"].size() - 1)]
	match a:
		"active":
			var st := cur_step()
			if st.get("t") == "talk": next_step()
			else: hud.say(G["name"], ["Hadi, you've got this! 💪 — " + _bb(st.get("lab", ""))])
		"busy":
			hud.say(G["name"], ["You look busy, canım — finish what you're doing first, then come back to me. 😉", "[i](one side quest at a time · the quest log is on [b]J[/b])[/i]"])
		"low":
			hud.say(G["name"], [_bb(P["intro"][0]), "This one needs someone a little tougher. Come back at [b]level %d[/b]. 💪" % int(P["rl"])])
		"ok":
			hud.say(G["name"], _bbs(P["intro"]), func():
				hud.choose(G["name"], "[b]%s[/b] · part %d/%d · recommended level %d" % [P["n"], pi + 1, Q["parts"].size(), int(P["rl"])],
					["Yardım ederim! (I'll help!)", "Sonra (later)"], _accept.bind(Q["id"])))
		_:
			hud.say(G["name"], [_bb((G["chat"] as Array).pick_random())])
	return true

func _accept(i: int, id: String) -> void:
	if i == 0: start(id)

# ---------------------------------------------------------------- the quest log (questPanel)
func log_bbcode() -> String:
	var h := ""
	if not qa.is_empty():
		var Q := _chain(qa["id"])
		h += "▶ ACTIVE · [b][color=#3dff9e]%s[/color][/b] — %s\n\n" % [Q["parts"][qa["part"]]["n"], _bb(cur_step().get("lab", ""))]
	for Q in D["QUESTS"]:
		var G := _giver(Q["giver"]); var done := _done(Q["id"])
		h += "%s[b][color=#ffd66b]%s[/color][/b]  [color=#bfb0e0]%s[/color]\n" % [("[color=#8ff2ff]📖 Unit %d (%s)[/color] · " % [int(Q["u"]), Teach.topic(int(Q["u"]))]) if Q.has("u") else "", Q["t"], G["name"]]
		for i in Q["parts"].size():
			var P: Dictionary = Q["parts"][i]
			var s := "✅" if i < done else ("▶" if (not qa.is_empty() and qa["id"] == Q["id"] and qa["part"] == i) else \
				(("❗" if SaveBridge.get_i("lvl", 1) >= int(P["rl"]) else "⏳ Lv %d" % int(P["rl"])) if i == done else "🔒"))
			h += "   %s %s\n" % [s, P["n"]]
		h += "\n"
	h += "[color=#8a7aae]Look for a gold [b]![/b] over their heads. Mert (🔁, by HOME, the guy with the moustache and the cigarette) lets you do a finished mission again.[/color]"
	return h

func toggle_log() -> void:
	if _log: _close_log(); return
	if Overlay.any(): return
	_log = PanelContainer.new(); Shops.center(_log, Vector2(150, 70), Vector2(660, 580))
	_log.add_theme_stylebox_override("panel", Shops.panel_box(Color("ffd66b"))); _layer.add_child(_log)
	var v := VBoxContainer.new(); _log.add_child(v)
	v.add_child(Shops.rich("[b]📜 YAN GÖREVLER · SIDE QUESTS[/b]", 20, Color("ffd66b"), 620))
	var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(630, 460); v.add_child(sc)
	sc.add_child(Shops.rich(log_bbcode(), 15, Color.WHITE, 600))
	var hb := HBoxContainer.new(); v.add_child(hb)
	if not qa.is_empty():
		var b := Shops.button("⏸ put on hold", Color("ff5fa2"), 14)
		b.pressed.connect(func(): abandon(); _close_log()); hb.add_child(b)
	if Missions.me and not Missions.me.replayable().is_empty():
		var rb := Shops.button("🔁 Tekrar · replay a mission", Color("8ff2ff"), 14)
		rb.pressed.connect(func(): _close_log(); Missions.me.replay_menu()); hb.add_child(rb)
	var c := Shops.button("✕ close  [J / ESC]", Color("7bf7ff"), 14); c.pressed.connect(_close_log); hb.add_child(c)
	Overlay.open("qlog")

func _close_log() -> void:
	if _log: _log.queue_free(); _log = null
	Overlay.close("qlog")

func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo): return
	if _log and (e.keycode == KEY_ESCAPE or e.keycode == KEY_J):
		_close_log(); get_viewport().set_input_as_handled(); return
	# T: a quest photo hunt (the mission's own photo step goes first, in missions.gd)
	if e.keycode == KEY_T and not Overlay.any() and cur_step().get("t") == "photo" and not r.is_empty():
		if Missions.me and Missions.me._st().get("t") == "photo": return
		_snap(); get_viewport().set_input_as_handled()

# ---------------------------------------------------------------- steps
func _begin(st: Dictionary) -> void:
	r = {}
	if st.has("kaan"): _kaan_on(st["kaan"])
	if st["t"] == "tram" and Carsi.me: Carsi.me.last_off = ""
	match st["t"]:
		"kill":
			qa["left"] = int(st["n"])
			if st.has("spawn"):
				var sp: Dictionary = st["spawn"]
				for k in int(sp["n"]):
					var e := Enemy.spawn(world, sp["mob"], Vector3(sp["x"] + randf_range(-sp["r"], sp["r"]), 0, sp["z"] + randf_range(-sp["r"], sp["r"])), torii)
					r[e] = true
			Shops.sfx("groan")
		"collect":
			qa["left"] = int(st["n"])
			for s in st.get("pickups", []):
				if s.size() < 3 and str(qa["id"]).begins_with("u"): s = [s[0], s[1], Shops.ground_y(s[0], s[1], CityMap.terrain_y(s[0], s[1]) + 3.0)]      # 10.0 unit quests: on the ground under a roof or tree, not on top
				Shops.me.drop_item(st["item"], Vector3(s[0], float(s[2]) if s.size() > 2 else 0.0, s[1]), _on_item, s.size() > 2)
		"boss":
			boss = Enemy.spawn(world, st["boss"], Vector3(st["x"], 0, st["z"]), torii)
			if boss.has_method("set_phases"): boss.set_phases(st.get("phases", []))
			boss.died.connect(_boss_died.bind(st))
			hud.banner("%s\n[font_size=18]%s[/font_size]" % [st.get("bn", "⚔️ BOSS!"), _bb(st["lab"])]); Shops.sfx("rev")
		"race": _race_start(st)
		"chase": _chase_start(st)
		"escort": _escort_start(st)
		"deliver": _deliver_start(st)
		"photo": _photo_start(st)
		"drill": r = {"asked": false, "cool": 0.0, "n": 0}
		"dance": _dance_start(st)
		"choice": r = {"asked": false, "cool": 0.0}; Shops.tip("choice", TIPS["choice"][0], TIPS["choice"][1])
		"drop": _drop_start(st)
		"pick": _pick_start(st)
	if st.has("npc"): r["who"] = _guest(Vector3(st["npc"][0], 0, st["npc"][1]), st["npc"][2], st["npc"][3], int(st["npc"][4]))      # 9.7: somebody who is only there for this step

func _guest(at: Vector3, yaw: float, kind: String, img: int) -> Npc:
	var n := Npc.new(); world.add_child(n); n.setup(kind, "res://assets/npc/%s_%d.png" % [kind, img], 1.0, torii, 505)
	Npc.all.erase(n); n.mode = "puppet"; n.position = Vector3(at.x, Shops.ground_y(at.x, at.z), at.z); n.rotation.y = yaw; return n

func _boss_died(_e, st: Dictionary) -> void:
	if cur_step() == st: next_step()

func _end(st: Dictionary) -> void:
	for k in ["rings", "nodes"]:
		for n in r.get(k, []): if is_instance_valid(n): n.queue_free()
	for o in r.get("marks", []): if is_instance_valid(o): o.queue_free()
	for k in ["runner", "riv", "who"]:
		if is_instance_valid(r.get(k)): r[k].queue_free()
	if st.get("t") in ["collect", "drop"]: Shops.me.clear_items(_on_item)
	for n in r.get("spots", []): if is_instance_valid(n): n.queue_free()
	r = {}

func _tick(st: Dictionary, dt: float) -> void:
	match st["t"]:
		"goto":
			if Shops.flat2(torii, st["x"], st["z"]) < 36: next_step()
		"race": _race(st, dt)
		"chase": _chase(st, dt)
		"escort": _escort(st, dt)
		"deliver": _deliver(st, dt)
		"photo": _photo(st, dt)
		"choice": _choice(st, dt)
		"drill": _drill(st, dt)
		"dance": _dance(st, dt)
		"drop": _drop_tick(st, dt)
		"tram":
			if Carsi.me and Carsi.me.last_off == st["stop"]: next_step()
			elif Carsi.me and Carsi.me.last_off != "": Carsi.me.last_off = ""; hud.toast("🚋 [b]Yanlış durak![/b] (Wrong stop!) Get on again.", 3.5)

func target() -> Variant:
	var st := cur_step()
	if st.is_empty(): return null
	match st["t"]:
		"talk":
			var G := _giver(_chain(qa["id"])["giver"]); return Vector3(G["x"], 0, G["z"])
		"race":
			if r.has("pts"):
				var p: Array = r["pts"][mini(r["i"], r["pts"].size() - 1)]
				return Vector3(p[0], 0, p[1])
		"chase":
			if is_instance_valid(r.get("runner")): return r["runner"].global_position
		"escort":
			if r.has("path"):
				var q: Array = r["path"][r["i"]]
				return Vector3(q[0], 0, q[1])
		"deliver":
			if r.get("ph") == "pick": return Vector3(st["from"][0], 0, st["from"][1])
			if r.has("stops"):
				var s: Array = r["stops"][mini(r["i"], r["stops"].size() - 1)]
				return Vector3(s[0], 0, s[1])
		"collect":
			var best = null; var bd := INF
			for it in Shops.me.items:
				if it["kind"] == st["item"] and is_instance_valid(it["node"]):
					var d: float = it["node"].global_position.distance_squared_to(torii.global_position)
					if d < bd: bd = d; best = it["node"].global_position
			return best
		"boss":
			if is_instance_valid(boss): return boss.global_position
		"drop":
			var best = null; var bd := INF
			for it in Shops.me.items:
				if it["kind"] == st["item"] and is_instance_valid(it["node"]):
					var d: float = it["node"].global_position.distance_squared_to(torii.global_position)
					if d < bd: bd = d; best = it["node"].global_position
			if best != null: return best
			for e in r.get("mobs", []):
				if is_instance_valid(e) and e.is_alive():
					var d: float = e.global_position.distance_squared_to(torii.global_position)
					if d < bd: bd = d; best = e.global_position
			if best != null: return best
		"pick":
			if st.get("look") == "hidden" and int(r.get("miss", 0)) < 2 and Shops.flat2(torii, st["x"], st["z"]) < 400: return null      # close enough: the clue does the rest
		"photo":
			for o in r.get("tg", []):
				if is_instance_valid(o) and not r["shot"].has(o): return o.global_position
	if st.has("x"): return Vector3(st["x"], float(st.get("y", 0.0)), st["z"])
	return null

func _hud_line() -> void:
	if qa.is_empty(): line.text = ""; return
	var Q := _chain(qa["id"]); var st := cur_step()
	if st.is_empty(): return
	var h := "[right]📜 [b]%s[/b] [color=#c8b8a0](%d/%d)[/color]\n%s" % [Q["parts"][qa["part"]]["n"], int(qa["part"]) + 1, Q["parts"].size(), _bb(st["lab"])]
	var extra := _step_hud(st)
	if extra == "":
		var tg = target()
		if tg is Vector3: extra = "📍 %dm" % roundi(Vector2(tg.x - torii.global_position.x, tg.z - torii.global_position.z).length())
	if extra != "": h += " · " + extra
	line.text = h + "[/right]"

func _step_hud(st: Dictionary) -> String:
	match st["t"]:
		"kill": return "%d left" % maxi(0, int(qa["left"]))
		"collect": return "%d/%d" % [int(qa["cnt"]), int(st["n"])]
		"race":
			if r.get("wait", false): return "🚲 get on your bike (E) to start"
			if not r.get("run", false): return "🏁 ride through the first ring to start · %ds" % int(st["time"])
			return "🏁 ring %d/%d · ⏱ %.1fs%s" % [r["i"], r["pts"].size(), maxf(0.0, float(st["time"]) - r["t"]),
				(" · rival %d/%d" % [mini(r["ri"], r["pts"].size()), r["pts"].size()]) if r.has("riv") else ""]
		"chase":
			if is_instance_valid(r.get("runner")):
				return "🏃 %dm away%s" % [roundi(r["runner"].global_position.distance_to(torii.global_position)), " · [color=#ff5a6e]losing them![/color]" if r["lost"] > 0 else ""]
		"escort": return "🛡 %s %d/%d ❤" % [st.get("name", "them"), maxi(0, ceili(r.get("hp", 0.0))), int(r.get("max", 100))]
		"deliver":
			if r.get("ph") == "pick": return "📦 pick it up"
			return "📦 %s⏱ %.1fs" % [("%d/%d · " % [r["i"] + 1, r["stops"].size()]) if r["stops"].size() > 1 else "", maxf(0.0, r["time"] - r["t"])]
		"photo": return "📸 %d/%d · press T when it's on screen" % [r.get("n", 0), int(st["n"])]
		"drill": return "📘 %d/%d" % [r.get("n", 0), int(st["n"])]
		"tram": return "🚋 " + Carsi.me.hint() if Carsi.me else ""
		"dance": return "💃 %d / %ds" % [int(r.get("t", 0.0)), int(st["secs"])] if r.get("t", 0.0) > 0.0 else ""
		"choice": return "💬 answer %s in Turkish" % st.get("whoShort", st.get("who", ""))
		"drop": return "%s %d/%d" % [st.get("emo", "🎒"), int(qa["cnt"]), int(st["n"])]
		"pick": return pick_line(st, r)
	return ""

# ---- race (STEP.race + raceRing / paintRings / makeRival) ----
func _ring(x: float, z: float, last: bool) -> Node3D:
	var g := Node3D.new(); world.add_child(g)
	var col := Color("ffd66b") if last else Color("7bf7ff")
	var m := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = 3.2; tm.outer_radius = 3.6; tm.rings = 28; tm.ring_segments = 8
	m.mesh = tm; m.material_override = _glow(Color(col, .9)); m.rotation.x = PI / 2; m.position.y = 3.4; m.name = "ring"; g.add_child(m)
	g.position = Vector3(x, Shops.ground_y(x, z), z)
	return g

func _paint() -> void:
	for j in r["rings"].size():
		var g: Node3D = r["rings"][j]
		g.visible = j >= r["i"]
		g.scale = Vector3.ONE * (1.0 if j == r["i"] else .8)
		var m: StandardMaterial3D = g.get_node("ring").material_override; m.albedo_color.a = .95 if j == r["i"] else .28

func _race_start(st: Dictionary) -> void:
	r = {"i": 0, "t": 0.0, "run": false, "over": false, "rings": [], "pts": st["pts"], "wait": false}
	var pts: Array = st["pts"]
	for j in pts.size():
		var g := _ring(pts[j][0], pts[j][1], j == pts.size() - 1)
		var nx: Array = pts[mini(j + 1, pts.size() - 1)]; var pv: Array = pts[maxi(j - 1, 0)]
		g.rotation.y = atan2(float(nx[0]) - float(pv[0]), float(nx[1]) - float(pv[1])); r["rings"].append(g)
	_paint()
	if st.has("rival"):
		var R := Node3D.new(); world.add_child(R)
		if ResourceLoader.exists("res://assets/bike/bike.glb"):
			var b: Node3D = load("res://assets/bike/bike.glb").instantiate(); Tint.apply(b); BikeLook.fix_bars(b); R.add_child(b)
		var n := Npc.new(); R.add_child(n); n.setup("male", "res://assets/npc/male_2.png", 1.0, torii); n.mode = "sit"; n.position.y = .1
		var s := Shops.sign3d(st["rival"].get("name", "RAKİP"), Color("ff5fa2"), 50); s.position.y = 3.2; R.add_child(s)
		R.position = Vector3(float(pts[0][0]) + 2.5, Shops.ground_y(pts[0][0], pts[0][1]), pts[0][1])
		r["riv"] = R; r["ri"] = 1; r["rgo"] = false; r["rdone"] = false; r["rsp"] = float(st["rival"].get("sp", 16))
	hud.banner("🏁 %s\n[font_size=18]%s[/font_size]" % [st.get("bn", "YARIŞ · RACE"), _bb(st["lab"])])
	Shops.teach("yarış"); Shops.tip("race", TIPS["race"][0], TIPS["race"][1])

func _race(st: Dictionary, dt: float) -> void:
	if r.get("over", true): return
	(r["rings"][mini(r["i"], r["rings"].size() - 1)] as Node3D).rotate_y(dt * 1.5)
	if st.get("bike", false) and not torii.on_bike and not r["run"]: r["wait"] = true; return
	r["wait"] = false
	if r["run"]: r["t"] += dt
	var p: Array = r["pts"][r["i"]]
	if Shops.flat2(torii, p[0], p[1]) < (30.0 if torii.on_bike else 16.0) and absf(torii.global_position.y - Shops.ground_y(p[0], p[1])) < 5:
		if not r["run"]:
			r["run"] = true; r["t"] = 0.0; Shops.sfx("boost"); r["rgo"] = true
			hud.banner("GİT! · GO!\n[font_size=18]⏱ %ds%s[/font_size]" % [int(st["time"]), (" · beat " + st["rival"].get("name", "the rival")) if r.has("riv") else ""])
		r["i"] += 1; Shops.sfx("ding")
		if r["i"] >= r["pts"].size():
			r["over"] = true
			if r.has("riv") and r["rdone"]: _race_lose(st, "🏁 [b]%s got there first.[/b]" % st["rival"].get("name", "The rival")); return
			if r["t"] <= float(st["time"]):
				hud.banner("🏁 KAZANDIN! · YOU WON!\n[font_size=18]%.1fs[/font_size]" % r["t"]); Shops.sfx("fanfare"); Shops.teach("kazandın!")
				next_step()
			else: _race_lose(st, "⏱ [b]Too slow[/b] — %.1fs, you needed %ds." % [r["t"], int(st["time"])])
			return
		_paint()
	if r.has("riv") and r["rgo"] and not r["rdone"]:
		var R: Node3D = r["riv"]; var q: Array = r["pts"][mini(r["ri"], r["pts"].size() - 1)]
		var to := Vector3(q[0], 0, q[1]) - Vector3(R.global_position.x, 0, R.global_position.z)
		var lead: int = r["ri"] - r["i"]
		var sp: float = r["rsp"] * (.82 if lead > 1 else (1.18 if lead < -1 else 1.0))     # rubber band
		if to.length() < 2.5:
			r["ri"] += 1
			if r["ri"] >= r["pts"].size(): r["rdone"] = true
		else:
			R.global_position += to.normalized() * sp * dt; R.rotation.y = atan2(to.x, to.z)
		R.global_position.y = Shops.ground_y(R.global_position.x, R.global_position.z)
	if r["run"] and r["t"] > float(st["time"]): _race_lose(st, "⏱ [b]Time's up![/b]")

func _race_lose(st: Dictionary, why: String) -> void:
	hud.toast(why + " [b]Tekrar dene![/b] Ride back through the first ring to go again.", 6.5, true); Shops.sfx("no")
	r["i"] = 0; r["t"] = 0.0; r["run"] = false; r["over"] = false
	if r.has("riv"):
		r["ri"] = 1; r["rgo"] = false; r["rdone"] = false
		var p: Array = r["pts"][0]; r["riv"].global_position = Vector3(float(p[0]) + 2.5, Shops.ground_y(p[0], p[1]), p[1])
	_paint()

# ---- chase (STEP.chase) ----
func _chase_start(st: Dictionary) -> void:
	var path: Array = st["path"]
	var g: Node3D
	if st.get("mk") == "imp" and ResourceLoader.exists("res://assets/imp/imp.glb"):
		g = Node3D.new(); var m: Node3D = load("res://assets/imp/imp.glb").instantiate(); Tint.apply(m); g.add_child(m); world.add_child(g)
	elif st.get("mk") == "goblin": g = LootGoblin.new(); world.add_child(g); g.set("mode", "run")
	else:
		var n := Npc.new(); world.add_child(n); n.setup("male", "res://assets/npc/male_4.png", 1.0, torii); n.mode = "puppet"; g = n
	var s := Shops.sign3d(st.get("tag", "💰 HIRSIZ"), Color("ff3b3b"), 46); s.position.y = 1.9 if g is LootGoblin else 2.9; g.add_child(s)
	g.global_position = Vector3(path[0][0], Shops.ground_y(path[0][0], path[0][1]), path[0][1])
	r = {"i": 1, "lost": 0.0, "runner": g, "path": path, "t": 0.0}
	hud.banner("🏃 %s\n[font_size=18]%s[/font_size]" % [st.get("bn", "KOVALAMACA · CHASE"), _bb(st["lab"])])
	Shops.teach("hırsız"); Shops.tip("chase", TIPS["chase"][0], TIPS["chase"][1]); Shops.sfx("honk")

func _chase(st: Dictionary, dt: float) -> void:
	var g: Node3D = r.get("runner")
	if not is_instance_valid(g): return
	r["t"] += dt
	var q: Array = r["path"][r["i"]]
	var to := Vector3(q[0], 0, q[1]) - Vector3(g.global_position.x, 0, g.global_position.z)
	var pd := Vector2(torii.global_position.x - g.global_position.x, torii.global_position.z - g.global_position.z).length()
	var sp := float(st.get("sp", 9.4)) * (1.12 if pd < 9 else (.65 if pd > 40 else 1.0))
	if to.length() < 1.6: r["i"] = (r["i"] + 1) % r["path"].size()
	else: g.global_position += to.normalized() * sp * dt; g.rotation.y = atan2(to.x, to.z)
	if g is Npc: (g as Npc).puppet_speed = sp
	g.global_position.y = Shops.ground_y(g.global_position.x, g.global_position.z) + absf(sin(r["t"] * 11)) * .08
	if pd < 2.3 or (g is LootGoblin and (g as LootGoblin).hit):
		Shops.sfx("thud")
		if Fx.me: Fx.me.shake(.3); Fx.me.puff(g.global_position + Vector3(0, 1.2, 0), [Color("ffd66b"), Color("ff5fa2")], 16, 2, 2, .8)
		hud.banner("🤚 YAKALADIN! · GOT THEM!\n[font_size=18]%s[/font_size]" % st.get("caught", "")); Shops.sfx("fanfare")
		next_step(); return
	if pd > float(st.get("lose", 75)):
		r["lost"] += dt
		if r["lost"] > 3.5:
			r["lost"] = 0.0; r["i"] = 1
			g.global_position = Vector3(r["path"][0][0], 0, r["path"][0][1])
			hud.toast("💨 [b]Kaçtı![/b] [i](They got away!)[/i] They've doubled back to where it started — go again.", 6.0, true); Shops.sfx("no")
	else: r["lost"] = 0.0

# ---- escort (STEP.escort) ----
func _escort_start(st: Dictionary) -> void:
	var g: Node3D = _guest(Vector3(st["from"][0], 0, st["from"][1]), 0.0, "male", 0) if st.get("mk") == "leo" else (Npc.critter("cat") if st.get("mk") == "cat" else Node3D.new())
	if not g.is_inside_tree(): world.add_child(g)
	g.global_position = Vector3(st["from"][0], Shops.ground_y(st["from"][0], st["from"][1]), st["from"][1])
	r = {"i": 0, "hp": float(st.get("hp", 100)), "max": float(st.get("hp", 100)), "wave": 0, "wt": 5.0, "who": g, "path": st.get("path", [st.get("to")]), "t": 0.0, "say": 0.0}
	hud.banner("🛡 %s\n[font_size=18]%s[/font_size]" % [st.get("bn", "KORUMA · ESCORT"), _bb(st["lab"])])
	Shops.tip("escort", TIPS["escort"][0], TIPS["escort"][1])

func _escort(st: Dictionary, dt: float) -> void:
	var g: Node3D = r.get("who")
	if not is_instance_valid(g): return
	r["t"] += dt
	var q: Array = r["path"][r["i"]]
	var to := Vector3(q[0], 0, q[1]) - Vector3(g.global_position.x, 0, g.global_position.z)
	var pd := Vector2(torii.global_position.x - g.global_position.x, torii.global_position.z - g.global_position.z).length()
	var moving := pd < 14 and to.length() > .8
	if moving:
		g.global_position += to.normalized() * float(st.get("sp", 3.4)) * dt; g.rotation.y = atan2(to.x, to.z)
	if g is Npc: g.puppet_speed = float(st.get("sp", 3.4)) if moving else 0.0
	else: Npc.critter_anim(g, r["t"], moving)
	g.global_position.y = Shops.ground_y(g.global_position.x, g.global_position.z) + (absf(sin(r["t"] * 8)) * .05 if moving and not g is Npc else 0.0)
	r["say"] -= dt
	if not moving and pd >= 14 and r["say"] <= 0 and Fx.me:
		r["say"] = 4.0; Fx.me.label(g.global_position + Vector3(0, 1.4, 0), st.get("wait", "⏳ …"), Color("ffe9fb"), 1.6, true)
	if to.length() < 1.3:
		if r["i"] < r["path"].size() - 1: r["i"] += 1
		else:
			hud.banner("🛡 GÜVENDE! · SAFE!\n[font_size=18]%s[/font_size]" % st.get("safe", "")); Shops.sfx("fanfare"); next_step(); return
	r["wt"] -= dt
	if r["wave"] < int(st.get("waves", 3)) and r["wt"] <= 0:
		r["wt"] = float(st.get("every", 10)); r["wave"] += 1
		for k in int(st.get("per", 2)):
			var a := randf() * TAU
			Enemy.spawn(world, st.get("mob", ["imp", "zombie"].pick_random()), g.global_position + Vector3(cos(a) * 16, 0, sin(a) * 16), torii)
		hud.toast("⚠️ [b]Here they come![/b] Protect them!", 2.6, true); Shops.sfx("groan")
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.global_position.distance_squared_to(g.global_position) < 4:
			r["hp"] -= float(e.get("dmg") if e.get("dmg") != null else 6) * dt * .55
			if Fx.me and randf() < dt * 3: Fx.me.puff(g.global_position + Vector3(0, .5, 0), Color("ff3b3b"), 2, .5, .8, .3)
	if r["hp"] <= 0:
		r["hp"] = r["max"]; r["i"] = 0; r["wave"] = 0; r["wt"] = 5.0
		g.global_position = Vector3(st["from"][0], 0, st["from"][1])
		hud.toast("💔 [b]They didn't make it.[/b] They've run back to the start — stay closer this time.", 6.5, true); Shops.sfx("no")

# ---- deliver (STEP.deliver) ----
func _deliver_start(st: Dictionary) -> void:
	r = {"ph": "pick" if st.has("from") else "run", "t": 0.0, "i": 0, "time": float(st.get("time", 60)), "stops": st.get("stops", [st.get("to")])}
	if r["ph"] == "run": _deliver_go()
	hud.banner("📦 %s\n[font_size=18]%s[/font_size]" % [st.get("bn", "KURYE · DELIVERY"), _bb(st["lab"])])
	Shops.teach("kurye"); Shops.tip("deliver", TIPS["deliver"][0], TIPS["deliver"][1])

func _deliver_go() -> void:
	r["ph"] = "run"; r["t"] = 0.0; r["i"] = 0
	hud.toast("⏱ [b]%d seconds.[/b] [i]Acele et![/i] (hurry!)" % int(r["time"]), 4.2); Shops.teach("acele et!")

func _deliver(st: Dictionary, dt: float) -> void:
	if r["ph"] == "pick":
		if Shops.flat2(torii, st["from"][0], st["from"][1]) < 12: Shops.sfx("ding"); _deliver_go()
		return
	r["t"] += dt
	var s: Array = r["stops"][r["i"]]
	if Shops.flat2(torii, s[0], s[1]) < 14:
		r["i"] += 1; Shops.sfx("ding")
		if s.size() > 2: hud.toast("✅ " + _bb(s[2]), 3.0)
		if r["i"] >= r["stops"].size():
			hud.banner("📦 TESLİM! · DELIVERED!\n[font_size=18]%.1fs[/font_size]" % r["t"]); Shops.sfx("fanfare"); next_step(); return
	if r["t"] > r["time"]:
		hud.toast("⏱ [b]Olmadı![/b] [i](That didn't work!)[/i] " + ("Go back to the start and pick it up again." if st.has("from") else "The clock starts again."), 6.5, true)
		Shops.sfx("no")
		if st.has("from"): r["ph"] = "pick"; r["t"] = 0.0; r["i"] = 0
		else: _deliver_go()

# ---- photo (STEP.photo): Pamuk's hiding spots, or the harbour ghosts ----
func _photo_start(st: Dictionary) -> void:
	r = {"n": 0, "shot": [], "tg": [], "nodes": [], "t": 0.0}
	for c in st.get("cats", []):
		var g := Npc.critter("cat"); world.add_child(g)
		g.global_position = Vector3(c[0], Shops.ground_y(c[0], c[1]), c[1]); g.rotation.y = randf() * TAU
		g.set_meta("name", "🐱 Pamuk"); r["tg"].append(g); r["nodes"].append(g)
		var ic := Shops.sign3d("📸", Color("ffd66b"), 70); ic.position.y = 1.4; g.add_child(ic)
	if st.get("squirrels", false) and Kongre.me:          # 9.4: the park's own squirrels (they run up their trees when she comes too close)
		r["marks"] = []
		for q: Dictionary in Kongre.me._sq:
			var n: Node3D = q["n"]; n.set_meta("name", "🐿 Sincap!"); r["tg"].append(n)
			var ic := Shops.sign3d("📸", Color("ffd66b"), 60); ic.position.y = 1.0; n.add_child(ic); r["marks"].append(ic)
		r["tg"].sort_custom(func(a, b): return Shops.flat2(a, -60, 30) < Shops.flat2(b, -60, 30))
	hud.banner("📸 %s\n[font_size=18]%s · press T[/font_size]" % [st.get("bn", "FOTOĞRAF AVI · PHOTO HUNT"), _bb(st["lab"])])
	Shops.teach("fotoğraf çekmek"); Shops.tip("photo", TIPS["photo"][0], TIPS["photo"][1])

func _photo(st: Dictionary, dt: float) -> void:
	r["t"] += dt
	if not st.has("mob"): return
	# mob photo hunts: keep enough of them around (and they don't bite while she's photographing)
	r["tg"] = (r["tg"] as Array).filter(func(o): return is_instance_valid(o))
	var alive: Array = r["tg"].filter(func(o): return not r["shot"].has(o))
	if alive.size() < int(st["n"]) - int(r["n"]) and randf() < dt * .6:
		var a := randf() * TAU
		var e := Enemy.spawn(world, st["mob"], Vector3(float(st.get("x", torii.global_position.x)) + cos(a) * 18, 0, float(st.get("z", torii.global_position.z)) + sin(a) * 18), torii)
		e.set_meta("name", "👻"); r["tg"].append(e)

func _snap() -> void:
	var st := cur_step()
	Shops.sfx("clack")
	if Fx.me: Fx.me.flash("heal")
	var cam: Camera3D = torii.get("cam")
	var got := 0
	for o in r["tg"]:
		if not is_instance_valid(o) or r["shot"].has(o): continue
		var p: Vector3 = o.global_position + Vector3(0, .5, 0)
		if cam == null or cam.global_position.distance_to(p) > float(st.get("range", 45)) or cam.is_position_behind(p): continue
		var sz := cam.get_viewport().get_visible_rect().size
		var sp := cam.unproject_position(p)
		if absf(sp.x / sz.x - .5) > .425 or absf(sp.y / sz.y - .5) > .425: continue
		r["shot"].append(o); r["n"] += 1; got += 1
		hud.toast("📸 [b]Çek![/b] %s (%d/%d)" % [o.get_meta("name", "📸"), mini(r["n"], int(st["n"])), int(st["n"])], 3.2)
		for c in o.get_children(): if c is Label3D: c.visible = false
		if r["n"] >= int(st["n"]): break
	if got == 0: hud.toast("📸 Nothing in the shot — get it on screen and a bit closer, then press [b]T[/b].", 3.2)
	if r["n"] >= int(st["n"]):
		hud.banner("📸 TAMAM!"); Shops.sfx("fanfare")
		if st.has("mob"):
			for o in r["tg"]: if is_instance_valid(o) and r["shot"].has(o): o.queue_free()
		next_step()

# ---- choice (STEP.choice): answer in Turkish, wrong answers just get a reaction ----
func _choice(st: Dictionary, dt: float) -> void:
	r["cool"] -= dt
	if r["asked"] or Overlay.any() or r["cool"] > 0: return
	if st.has("x") and Shops.flat2(torii, st["x"], st["z"]) > 40: return
	r["asked"] = true
	var order := range(st["opts"].size()); order.shuffle()
	var labels := []
	for i in order:
		var o: Dictionary = st["opts"][i]
		labels.append(str(o["t"]) + ((" (%s)" % o["en"]) if o.has("en") else ""))
	hud.choose(st["who"], _bb(st["q"]) + (("\n[i][color=#bfb0e0]%s[/color][/i]" % st["hint"]) if st.has("hint") else ""), labels, _answered.bind(st, order))

func _answered(k: int, st: Dictionary, order: Array) -> void:
	if cur_step() != st: return
	if k < 0:
		r["asked"] = false; r["cool"] = 4.0; return
	var o: Dictionary = st["opts"][order[k]]
	if o.get("ok", false):
		Shops.sfx("yes")
		hud.say(st["who"], [_bb(o.get("r", "Aferin! 👏 [i](Well done!)[/i]"))], _choice_right.bind(st))
	else:
		Shops.sfx("no")
		hud.say(st["who"], [_bb(o.get("r", "Hmm... olmadı. [i](That's not it.)[/i]")) + " [i]— try again.[/i]"], _choice_wrong.bind(st))

func _choice_right(st: Dictionary) -> void:
	Shops.xp(20)
	if cur_step() == st: next_step()

func _choice_wrong(st: Dictionary) -> void:
	if cur_step() == st: r["asked"] = false

# ---- drill (9.4): word endings at her unit, made by Teach (a wrong answer explains itself and brings another word) ----
func _drill(st: Dictionary, dt: float) -> void:
	r["cool"] -= dt
	if r["asked"] or Overlay.any() or r["cool"] > 0: return
	if st.has("x") and Shops.flat2(torii, st["x"], st["z"]) > 40: return
	r["asked"] = true
	var q := Teach.drill(Sehir.her_unit()); var order := range(q["opts"].size()); order.shuffle()
	hud.choose(st["who"], "[i]Which ending is right?[/i] (%d/%d)\n%s" % [int(r["n"]) + 1, int(st["n"]), _bb(q["text"])], order.map(func(i): return q["opts"][i]), _drilled.bind(st, order, q))

func _drilled(k: int, st: Dictionary, order: Array, q: Dictionary) -> void:
	if cur_step() != st: return
	if k < 0: r["asked"] = false; r["cool"] = 4.0; return
	var ok: bool = order[k] == int(q["a"])
	Teach.mark(int(q["u"]), ok); Shops.sfx("yes" if ok else "no")
	hud.say(st["who"], [("Evet! Çok teşekkürler! ✍️ [i](Yes! Thank you!)[/i]\n" if ok else "Hmm, bence olmadı. [i](I don't think so.)[/i] My book says:\n") + str(q["expl"])], func():
		if cur_step() != st: return
		if ok: Shops.xp(15); Tts.say(str(q["say_after"])); r["n"] += 1
		r["asked"] = false
		if r["n"] >= int(st["n"]): next_step())

# ---- dance (9.4): be on that spot for a while, she dances with the guests ----
func _dance_start(st: Dictionary) -> void:
	r = {"t": 0.0, "fx": 0.0, "marks": [], "pals": []}
	for p in st.get("party", []):
		var n := Npc.new(); world.add_child(n); n.setup(str(p[3]), "res://assets/npc/%s_%d.png" % [p[3], int(p[4])], 1.0, torii, int(p[4]) * 31 + 4)
		Npc.all.erase(n); n.mode = "still"; n.position = Vector3(p[0], st["y"], p[1]); n.rotation.y = p[2]
		r["marks"].append(n); r["pals"].append(n)
	for i in 3:
		var l := OmniLight3D.new(); world.add_child(l); l.position = Vector3(float(st["x"]) - 1.4 + i * 1.2, float(st["y"]) + 2.6, float(st["z"]) - 1.0 + (i % 2) * 1.4)
		l.light_color = [Color("ff5fa2"), Color("ffd66b"), Color("7bf7ff")][i]; l.light_energy = 1.6; l.omni_range = 5.0; r["marks"].append(l)

func _dance(st: Dictionary, dt: float) -> void:
	for n in r["pals"]: if n.pose: n.pose.dance(n.t + n.ph)
	if Shops.flat2(torii, st["x"], st["z"]) > pow(float(st["r"]), 2) or absf(torii.global_position.y - float(st["y"])) > 1.5 or torii.get("dead"): return
	if r["t"] == 0.0: Shops.sfx("dance"); hud.banner("💃 HADİ, DANS! · LET'S DANCE!")
	r["t"] += dt; r["fx"] -= dt
	torii.set("dance_t", maxf(float(torii.get("dance_t")), .5))
	if r["fx"] <= 0.0:
		r["fx"] = 1.4
		if Fx.me: Fx.me.puff(torii.global_position + Vector3(0, 2.4, 0), Fx.CONF, 14, 1.8, 2.2, 1.0)
	if r["t"] >= float(st["secs"]): next_step()

# 9.4: Kaan comes down to his office door while his quest runs ([x, z, yaw]); the phone line there rests meanwhile
var kaan_out: Npc
func _kaan_on(a: Array) -> void:
	if is_instance_valid(kaan_out): return
	kaan_out = Npc.from_people(world, {"x": a[0], "y": .05, "z": a[1], "ry": a[2], "kind": "kaan", "name": ""}, 0, torii)
	kaan_out.mode = "idle"; kaan_out.position.y = Shops.ground_y(a[0], a[1], 3.0)
	var s := Shops.sign3d("KAAN ❤", Color("ff9ecf"), 40, 4.0); s.position.y = 2.6; kaan_out.add_child(s)

func _kaan_off() -> void:
	if not is_instance_valid(kaan_out): return
	if Fx.me: Fx.me.puff(kaan_out.global_position + Vector3(0, 1.6, 0), [Color("ff5fa2"), Color("ff9ecf")], 12, 1.0, 1.2, .8)
	kaan_out.queue_free(); kaan_out = null

# ---- drop (10.0): beat monsters, they SOMETIMES drop the thing. Chance p, and a pity counter: after `pity` empty
# kills in a row the next one always drops (so it never drags). Monsters come in waves round (x, z) until it's done.
func _drop_start(st: Dictionary) -> void:
	qa["left"] = int(st["n"]); qa["pity"] = 0
	r = {"mobs": [], "wait": 0.0}
	_drop_wave(st)
	Shops.tip("drop", TIPS["drop"][0], TIPS["drop"][1]); Shops.sfx("groan")

func _drop_wave(st: Dictionary) -> void:
	var sp: Dictionary = st["spawn"]
	for k in int(sp["n"]):
		var at := CityMap.free_spot(sp["x"] + randf_range(-sp["r"], sp["r"]), sp["z"] + randf_range(-sp["r"], sp["r"]))      # never inside a building (or up on it)
		var e := Enemy.spawn(world, (sp["mob"] as Array).pick_random() if sp["mob"] is Array else str(sp["mob"]), Vector3(at.x, Shops.ground_y(at.x, at.y, CityMap.terrain_y(at.x, at.y) + 2.0), at.y), torii)
		r["mobs"].append(e)

func _drop_roll(st: Dictionary, e) -> void:
	if st.get("mob") != null and str(st["mob"]) != Shops.kind_of(e) and not r.get("mobs", []).has(e): return
	var on_ground := 0
	for it in Shops.me.items: if it["kind"] == st["item"]: on_ground += 1
	if int(qa["cnt"]) + on_ground >= int(st["n"]): return
	if randf() < float(st.get("p", .4)) or int(qa["pity"]) >= int(st.get("pity", 2)):
		qa["pity"] = 0
		var at: Vector3 = (e as Node3D).global_position if is_instance_valid(e) else torii.global_position
		# 10.3: the floor under the monster, never a monster's head (the ray used to land on the dying one or a
		# neighbour, and the glass then hung in the air out of her reach, so the quest could not finish)
		# 10.6: and never inside a prop (a bench, a planter) the monster stood in: nudged to the nearest floor she can reach
		var n := Shops.me.drop_item(str(st["item"]), Shops.reach_spot(Vector3(at.x, Shops.ground_y(at.x, at.z, at.y + 2.0, Props.NOT_PROPS & ~Enemy.LAYER), at.z)), _on_item, true)
		for c in n.get_children(): if c is Label3D: (c as Label3D).text = str(st.get("emo", "✨"))
		hud.toast("%s It dropped a [b]%s[/b]! Pick it up." % [st.get("emo", "✨"), st["word"][0] if st.has("word") else st["item"]], 2.5)
	else:
		qa["pity"] = int(qa["pity"]) + 1
		hud.toast("💨 Nothing this time... [i](Bir dahakine!)[/i] (Next time!)", 2.0)
	_hud_line()

func _drop_tick(st: Dictionary, dt: float) -> void:
	r["mobs"] = (r["mobs"] as Array).filter(func(x): return is_instance_valid(x) and x.is_alive())
	if r["mobs"].is_empty():
		r["wait"] += dt
		if r["wait"] > 3.0: r["wait"] = 0.0; _drop_wave(st)

# ---- pick (10.0): a small puzzle. spots = [[x, z, label], ...]; order = which spots, in which order, from the Turkish clue
# (clue: one line for all, or clues: one per pick). look: lamp (lights up), sign, box, hidden (no marker once close: read the
# directions). A wrong pick never ends it; lamps go dark again, and after two misses the English shows.
# 10.4: two more looks. word = floating word tiles: touch them in Turkish word order and the sentence builds up on the
# quest line. door = little front doors with house numbers: knock on the one the Turkish says. The helpers are static
# so the main missions (missions.gd "pick" steps) run the very same puzzle with their own state dictionary.
static func pick_clue(st: Dictionary, s: Dictionary) -> String:
	var c := ""
	if st.has("clues"): c = str(st["clues"][mini(int(s.get("i", 0)), st["clues"].size() - 1)])
	else: c = str(st.get("clue", ""))
	if st.get("look") == "word": c += "  ✍ " + built(st, s)
	return c

static func pick_en(st: Dictionary, s: Dictionary) -> String:
	if st.has("ens"): return str(st["ens"][mini(int(s.get("i", 0)), st["ens"].size() - 1)])
	return str(st.get("en", ""))

# the words touched so far, then a blank for each one still missing: "Bu simit ___ ___"
static func built(st: Dictionary, s: Dictionary) -> String:
	var o: Array = st["order"]; var w := []
	for i in o.size(): w.append(str(st["spots"][int(o[i])][2]) if i < int(s.get("i", 0)) else "___")
	return " ".join(w)

static func pick_line(st: Dictionary, s: Dictionary) -> String:
	return "🧩 %d/%d · [color=#8ff2ff]%s[/color]%s" % [int(s.get("i", 0)), (st["order"] as Array).size(), Rich.to_bb(pick_clue(st, s)), (" [i](%s)[/i]" % Rich.to_bb(pick_en(st, s))) if int(s.get("miss", 0)) >= 2 else ""]

static func make_spots(w: Node3D, st: Dictionary) -> Array:
	var out := []
	var lk := str(st.get("look", "sign"))
	var cols := [Color("ff4d6d"), Color("ffd66b"), Color("4da6ff"), Color("3dff9e"), Color("c08bff"), Color("ff9e4d")]
	for j in st["spots"].size():
		var sp: Array = st["spots"][j]
		var g := Node3D.new(); w.add_child(g)
		g.position = Vector3(sp[0], Shops.ground_y(sp[0], sp[1], CityMap.terrain_y(sp[0], sp[1]) + 3.0), sp[1])      # (from 3 m: under a tree, not on it; 10.3: 3 m over the HILL, the boxes by Selin were 5 m inside Yeşiltepe's hill)
		var c: Color = Color(str(sp[3])) if sp.size() > 3 else cols[j % cols.size()]
		var ly := 1.2
		match lk:
			"lamp":
				MobModels.cyl(g, .08, .1, 2.4, Vector3(0, 1.2, 0), Color("3a3550"))
				var b := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = .32; sm.height = .64; b.mesh = sm; b.position.y = 2.6
				var m := StandardMaterial3D.new(); m.albedo_color = c.darkened(.55); m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = .15
				b.material_override = m; b.name = "bulb"; g.add_child(b); ly = 3.25
			"box", "hidden":
				var mi := Npc._box(g, Vector3(.7, .55, .7) if lk == "box" else Vector3(.32, .22, .32), Vector3(0, .28 if lk == "box" else .11, 0), c if lk == "box" else Color("c8a060"))
				if lk == "hidden": (mi.material_override as StandardMaterial3D).emission_enabled = true; (mi.material_override as StandardMaterial3D).emission = Color("ffd66b"); (mi.material_override as StandardMaterial3D).emission_energy_multiplier = .25
			"word":                                                   # a glowing tile on a short post, the word on it
				MobModels.cyl(g, .05, .05, 1.0, Vector3(0, .5, 0), Color("5a5070"))
				var t := Npc._box(g, Vector3(1.1, .5, .12), Vector3(0, 1.3, 0), Color("2a2340"))
				var tm := t.material_override as StandardMaterial3D; tm.emission_enabled = true; tm.emission = c; tm.emission_energy_multiplier = .35
				t.name = "tile"; ly = 1.3
			"door":                                                   # a front door in its frame, the house number over it
				Npc._box(g, Vector3(1.3, 2.3, .25), Vector3(0, 1.15, 0), Color("e9dcc4"))      # the same from both sides: she may come from either
				for zs in [1.0, -1.0]:
					Npc._box(g, Vector3(.95, 2.0, .06), Vector3(0, 1.0, .15 * zs), c.darkened(.35))
					Npc._box(g, Vector3(.08, .08, .08), Vector3(.32, 1.0, .2 * zs), Color("ffd66b"))
				ly = 2.55
			_:
				MobModels.cyl(g, .06, .06, 1.6, Vector3(0, .8, 0), Color("5a5070"))
				Npc._box(g, Vector3(1.3, .8, .08), Vector3(0, 1.9, 0), Color("f2e8d8"))
				ly = 1.95
		if lk != "hidden":
			var l := Shops.sign3d(str(sp[2]), Color.WHITE if lk != "lamp" else c.lightened(.3), 64 if lk in ["sign", "word", "door"] else 44)
			l.position.y = ly; l.position.z = .1 if lk in ["word", "door"] else 0.0; g.add_child(l)
			if lk in ["sign", "word", "door"]: l.no_depth_test = true; l.render_priority = 2; l.visibility_range_end = 45.0      # on its board, never cut by it
		if sp.size() > 4: g.rotation.y = float(sp[4])
		out.append(g)
	return out

static func spot_near(st: Dictionary, s: Dictionary, who: Node3D) -> int:
	if st.get("t") != "pick" or s.get("spots") == null or Overlay.any(): return -1
	var best := -1; var bd := 2.6 if st.get("look") != "hidden" else 2.2
	for j in s["spots"].size():
		var g = s["spots"][j]
		if not is_instance_valid(g) or g.get_meta("done", false): continue
		var d := Vector2(g.global_position.x - who.global_position.x, g.global_position.z - who.global_position.z).length()
		if d < bd and absf(g.global_position.y - who.global_position.y) < 2.5: bd = d; best = j
	return best

static func pick_prompt(st: Dictionary, k: int) -> String:
	var lk := str(st.get("look", "sign"))
	return "E: %s%s" % [{"lamp": "💡 light the lamp", "sign": "🪧 choose this sign", "box": "📦 look in the box", "hidden": "🔎 look here", "word": "✍ take this word", "door": "🚪 knock on this door"}.get(lk, "🧩 choose"), (" · " + str(st["spots"][k][2])) if lk != "hidden" else ""]

# one E at spot k: true when the puzzle is solved (the caller moves its story on)
static func pick_apply(st: Dictionary, s: Dictionary, k: int, h: Hud) -> bool:
	var order: Array = st["order"]
	var g: Node3D = s["spots"][k]
	if k == int(order[int(s["i"])]):
		Shops.sfx("yes"); g.set_meta("done", true); s["i"] = int(s["i"]) + 1
		if g.has_node("bulb"): ((g.get_node("bulb") as MeshInstance3D).material_override as StandardMaterial3D).emission_energy_multiplier = 2.6
		if g.has_node("tile"): ((g.get_node("tile") as MeshInstance3D).material_override as StandardMaterial3D).emission_energy_multiplier = 2.2
		if Fx.me: Fx.me.puff(g.global_position + Vector3(0, 2.0, 0), [Color("ffd66b"), Color("3dff9e")], 10, 1.0, 1.0, .6)
		if st.has("say_ok"): Tts.say(str(st["say_ok"][mini(int(s["i"]) - 1, st["say_ok"].size() - 1)]))
		if int(s["i"]) >= order.size():
			match str(st.get("look")):
				"hidden", "box": h.toast("🔎 [b]Buldun![/b] (You found it!) " + Rich.to_bb(str(st.get("found", ""))), 4.0)
				"word":
					h.toast("✍ [b]%s[/b]%s" % [Rich.to_bb(built(st, s)), (" = " + Rich.to_bb(str(st["mean"]))) if st.has("mean") else ""], 5.0)
					Tts.say(built(st, s))
				"door": h.toast("🚪 [b]Tık tık![/b] (Knock knock!) " + Rich.to_bb(str(st.get("found", ""))), 4.0)
			Shops.xp(25); return true
		h.toast("✅ [b]Doğru![/b] (Right!) Next: [color=#8ff2ff]%s[/color]" % Rich.to_bb(pick_clue(st, s)), 3.0)
	else:
		Shops.sfx("no"); s["miss"] = int(s["miss"]) + 1
		if st.get("look") == "lamp" and int(s["i"]) > 0:                    # lamps: the whole order again
			for j in s["spots"].size():
				var q: Node3D = s["spots"][j]; q.set_meta("done", false)
				if q.has_node("bulb"): ((q.get_node("bulb") as MeshInstance3D).material_override as StandardMaterial3D).emission_energy_multiplier = .15
			s["i"] = 0
		var txt := "Hayır, o değil. [i](No, not that one.)[/i] Read it again: [color=#8ff2ff]%s[/color]" % Rich.to_bb(pick_clue(st, s))
		if st.get("look") == "word": txt = "Hmm, not that word yet. [i](Turkish word order!)[/i] [color=#8ff2ff]%s[/color]" % Rich.to_bb(pick_clue(st, s))
		if int(s["miss"]) >= 2: txt += "\n[color=#bfb0e0]= %s[/color]" % Rich.to_bb(pick_en(st, s))
		if st.get("look") == "hidden": txt = "🔎 Nothing here. " + txt
		if st.get("look") == "door": txt = "🚪 A sleepy neighbour opens: [i]\"Yanlış kapı!\"[/i] (Wrong door!) " + txt
		h.toast(txt, 5.0)
	return false

func _pick_clue(st: Dictionary) -> String: return pick_clue(st, r)
func _pick_en(st: Dictionary) -> String: return pick_en(st, r)

func _pick_start(st: Dictionary) -> void:
	r = {"i": 0, "miss": 0, "spots": make_spots(world, st)}
	Shops.tip("pick", TIPS["pick"][0], TIPS["pick"][1])
	if st.get("look") in ["word", "door"]: Shops.tip(str(st["look"]), TIPS[str(st["look"])][0], TIPS[str(st["look"])][1])
	if st.has("say"): _when_free(func(): if cur_step() == st: hud.say(st.get("who", "🧩"), _bbs(st["say"])))

func _spot_near() -> int: return spot_near(cur_step(), r, torii)

func _pick_spot(k: int) -> void:
	var st := cur_step()
	if pick_apply(st, r, k, hud): next_step(); return
	_hud_line()

# Saime teyze (10.8, was Nermin Hanım): Burak's mum, waiting outside Five Sips for a letter forty years late
func _spawn_nermin() -> void:
	if is_instance_valid(nermin): return
	var n := Npc.new(); world.add_child(n); n.setup("female", "res://assets/npc/female_3.png", 1.0, torii, 1014, "SAİME TEYZE")
	n.global_position = Vector3(26, Shops.ground_y(26, 16), 16); n.rotation.y = PI; n.npc_name = "SAİME TEYZE 💌"
	var s := Shops.sign3d("SAİME TEYZE 💌", Color("ff9ecf"), 40); s.position.y = 2.9; n.add_child(s)
	nermin = n

func _process(dt: float) -> void:
	_t -= dt
	if _t <= 0:
		_t = .8
		for g in givers:
			var a := avail(g["G"])
			g["mark"].visible = a == "ok" or (g["G"].get("replay", false) and Missions.me != null and not Missions.me.replayable().is_empty())
			g["low"].visible = a == "low"
			if a == "ok" and Shops.flat2(torii, g["G"]["x"], g["G"]["z"]) < 900: Shops.tip("quests", TIPS["quests"][0], TIPS["quests"][1])
	var tt := Time.get_ticks_msec() / 1000.0
	for g in givers: if g["mark"].visible: g["mark"].position.y = g["y"] + 3.3 + sin(tt * 3) * .18
	if qa.is_empty():
		marker.visible = false; nav.visible = false; return
	var st := cur_step()
	if not st.is_empty() and not Overlay.any(): _tick(st, dt)
	if qa.is_empty(): marker.visible = false; nav.visible = false; return
	var tg = target()
	if tg is Vector3:
		marker.visible = true; marker.global_position = Vector3(tg.x, Shops.ground_y(tg.x, tg.z, tg.y + (1.0 if st.get("y3", false) or st.has("y") else 20.0)), tg.z); marker.rotate_y(.03)
		marker.get_node("oct").position.y = 3 + sin(tt * 3) * .3
		nav.visible = true; nav.global_position = torii.global_position + Vector3(0, 4.1 + sin(tt * 4) * .12, 0)
		nav.rotation.y = atan2(tg.x - torii.global_position.x, tg.z - torii.global_position.z) + PI
	else: marker.visible = false; nav.visible = false
	_hud_t -= dt
	if _hud_t <= 0: _hud_t = .15; _hud_line()
