# ENCOUNTERS (8.5, soul update stage 2): little things that happen around her so the city feels alive.
# An EncounterDirector (this node) looks every few seconds: what hour it is, where she is (Midtown and downtown get
# more), what ran lately (a cooldown per event plus a gap after every event), and that she's free (no dialog, no
# cutscene, no fight, no side quest for the quest-like ones). Then maybe ONE event starts near her. Nothing is saved:
# an event is a moment, it ends on its own (time out, she walks away, done) and cleans up after itself.
#   street:  pickpocket (chase + tackle him for lira), oranges (a manav's cart spills, collect them), wedding (a
#            honking convoy with a flag), musician (a small crowd, tip him with E), tourist (answer "X nerede?")
#            goblin (8.12: 1-3 loot goblins sneak up, steal a little lira and run; catch them: all back + a bonus)
#   mini quests (a passer-by with a gold !, E): cat (find my cat), simit (take a simit to my son), bags (carry them)
#   ambush:  portal (the region's monsters in twos, 6 at most), nightboss (a night-only roaming miniboss): 9.5: never
#            picked here, the Spawner's surge clock starts them (rare, warned, calm after). Nothing starts while it says hush()
#   oddities: ufo (3 am, over the sea), dancer (an old man dancing; stand by him and she joins in), ghostbus
#            (midnight), catparl (a cat parliament on a roof)
# Turkish: lines are written here with the English in brackets; words go through Sehir.teach / Shops.teach (paced).
# Dev: --encounter=ID starts one at once (with --hour=H for night ones); --encshot=PATH [--encwait=S] [--at=x,z,yaw]
# saves a picture S s later and quits; --enctest runs every event for a few seconds headless and prints ENC lines.
class_name Encounters
extends Node

static var me: Encounters
const VEH := preload("res://scripts/kinds/10_vehicles.gd")
const MIDTOWN := Rect2(-44.5, 35.5, 129.0, 120.0)

# k = kind, w = weight, cd = own cooldown (s), h = [from, to) hours (wraps past midnight), lv = her level, town = streets only
const EV := {
	"pickpocket": {"k": "street", "w": 1.0, "cd": 300, "h": [8, 24], "town": true},
	"goblin": {"k": "street", "w": .9, "cd": 540, "h": [0, 24]},                    # x2 from dusk on (loot_goblin.gd)
	"oranges": {"k": "street", "w": 1.0, "cd": 360, "h": [8, 20]},
	"mishkalure": {"k": "street", "w": .3, "cd": 1500, "h": [0, 24], "lv": 2},        # 11.0.1: a Mishka leads her the wrong way
	"wedding": {"k": "street", "w": .8, "cd": 480, "h": [11, 22], "town": true},
	"musician": {"k": "street", "w": 1.0, "cd": 420, "h": [10, 23]},
	"tourist": {"k": "street", "w": 1.0, "cd": 360, "h": [8, 21]},
	"cat": {"k": "quest", "w": .8, "cd": 600, "h": [7, 22]},
	"simit": {"k": "quest", "w": .8, "cd": 600, "h": [6, 20]},
	"bags": {"k": "quest", "w": .8, "cd": 600, "h": [8, 20]},
	"portal": {"k": "ambush", "w": 0.0, "cd": 720, "h": [0, 24], "lv": 2},
	"nightboss": {"k": "ambush", "w": 0.0, "cd": 1500, "h": [21, 4.5], "lv": 6},
	"ufo": {"k": "odd", "w": 4.0, "cd": 3000, "h": [2.5, 3.6]},
	"dancer": {"k": "odd", "w": .45, "cd": 1200, "h": [9, 21]},
	"ghostbus": {"k": "odd", "w": 4.0, "cd": 3000, "h": [23.6, .7]},
	"catparl": {"k": "odd", "w": .5, "cd": 1200, "h": [19, 5]},
}
const GAP := 80.0                     # seconds between events in a normal area (Midtown x .55, downtown x .7)
const PLACES := [["eczane", "Eczane", "pharmacy"], ["plaj", "Plaj", "beach"], ["otobus_duragi", "Otobüs durağı", "bus stop"],
	["firin", "Fırın", "bakery"], ["hastane", "Hastane", "hospital"], ["banka", "Banka", "bank"], ["postane", "Postane", "post office"],
	["cami", "Cami", "mosque"]]
const GOLD := Color("ffd66b")

var world: Node3D
var torii: Node3D
var hud: Hud
var ev := {}                          # the running event: {id, t, ...}; empty = none
var nodes: Array = []                 # everything the running event built (freed when it ends)
var _cd := {}                         # id -> clock time it may run again
var _next := 40.0                     # the director's first look comes after a calm start
var _look := 0.0
var _now := 0.0
var auto := true                      # dev runs keep the city quiet (unless --encounter)
var _mats := {}
var gob_n := 0                        # dev: how many goblins (0 = roll it)
var dev_dir := 0.0                    # dev shots: the convoy / ghost bus always comes the same way

func setup(w: Node3D, p: Node3D, h: Hud) -> void:
	me = self; world = w; torii = p; hud = h
	var par := get_parent()
	if par and par.has_method("_dev") and par._dev(): auto = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--encounter="): _dev_force.call_deferred(a.substr(12))
		elif a == "--enctest": _dev_test.call_deferred()
		elif a == "--goblintest": LootGoblin.dev_test.call_deferred(self)
		elif a == "--animcancel": (func(): await load("res://scripts/anim_cancel_test.gd").run(self)).call_deferred()     # 11.0.2
		elif a.begins_with("--mobtest"): (func(): await load("res://scripts/mob_test.gd").run(self, a == "--mobtest=old")).call_deferred()     # 11.0.1
		elif a.begins_with("--gobshots="): LootGoblin.dev_shots.call_deferred(self, a.substr(11))

func _exit_tree() -> void:
	_clear()
	if me == self: me = null

# ---------------------------------------------------------------- the director
func area() -> String:
	var p := torii.global_position
	if MIDTOWN.has_point(Vector2(p.x, p.z)): return "midtown"
	return CityMap.region_of(p.x, p.z)

static func _in_hours(h: float, r: Array) -> bool:
	var a := float(r[0]); var b := float(r[1])
	return (h >= a and h < b) if a <= b else (h >= a or h < b)

func _hour() -> float: return SkyCycle.me.hour if SkyCycle.me else 12.0

func _free() -> bool:
	if not is_instance_valid(torii) or torii.get("dead") == true: return false
	if Overlay.any() or Cutscene.busy() or QuizUI.open: return false
	if Menus.me and Menus.me.title_up: return false
	return torii.global_position.x < 400.0             # not in the far zones (Cam, Arizona, Liverpool)

func _fighting() -> bool:
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Enemy and e.is_alive() and (e.noticed or not e.camp) and (e as Node3D).global_position.distance_to(torii.global_position) < 22.0: return true
	return false

func _process(dt: float) -> void:
	_now += dt
	if not ev.is_empty():
		ev["t"] = float(ev["t"]) + dt
		if not is_instance_valid(torii): _end(); return
		call("_t_" + str(ev["id"]), dt)
		return
	if not auto: return
	_look -= dt
	if _look > 0.0 or _now < _next: return
	_look = 6.0
	if not _free() or (Spawner.me and Spawner.me.hush()) or randf() > .45: return
	var id := _pick()
	if id != "": start(id)

func _pick() -> String:
	var ar := area()
	if ar in ["sea", "other"]: return ""
	var town := ar in ["downtown", "midtown"]
	var h := _hour(); var L := SaveBridge.get_i("lvl", 1)
	var questing: bool = Quests.me != null and not Quests.me.qa.is_empty()
	var busy := _fighting()
	if Missions.me and Missions.me.step >= 0 and str(Missions.me._st().get("t", "")) in ["boss", "kill", "zone", "deliver", "choice", "pick"]: busy = true   # 8.9: + kill steps
	var pool := []; var tot := 0.0
	for id in EV:
		var E: Dictionary = EV[id]
		if float(E["w"]) <= 0.0 or _now < float(_cd.get(id, 0.0)) or not _in_hours(h, E["h"]) or L < int(E.get("lv", 0)): continue
		if E.get("town", false) and not town: continue
		var k: String = E["k"]
		if busy and k != "odd": continue
		if questing and k in ["quest", "street"] and id != "wedding" and id != "musician": continue
		if ar == "hill" and k != "odd" and k != "ambush": continue
		if id == "goblin" and not _gob_ok(): continue
		var w := float(E["w"]) * (1.5 if town and k in ["street", "quest"] else 1.0)
		if id == "goblin" and (h >= 18.5 or h < 5.0): w *= 2.0
		pool.append([id, w]); tot += w
	if pool.is_empty(): return ""
	var r := randf() * tot
	for x in pool:
		r -= float(x[1])
		if r <= 0.0: return x[0]
	return pool[-1][0]

func start(id: String) -> bool:
	if not ev.is_empty(): _end()
	ev = {"id": id, "t": 0.0}
	var ok: bool = call("_s_" + id)
	if not ok:
		_clear(); ev = {}; _cd[id] = _now + 30.0; return false
	return true

func _end() -> void:
	if ev.is_empty(): return
	var id: String = ev["id"]
	_cd[id] = _now + float(EV[id]["cd"])
	var ar := area() if is_instance_valid(torii) else ""
	_next = _now + GAP * (.55 if ar == "midtown" else (.7 if ar == "downtown" else 1.0)) * randf_range(.8, 1.3)
	if Spawner.me:
		if Spawner.me.surging and id in ["portal", "nightboss"]: Spawner.me.surge_over()
		else: Spawner.me.after_event()
	_clear(); ev = {}

func _clear() -> void:
	if is_instance_valid(torii):
		for c in torii.get_children(): if c.has_meta("enc"): c.queue_free()
	for n in nodes:
		if is_instance_valid(n): (n as Node).queue_free()
	nodes.clear()

# ---------------------------------------------------------------- helpers
func _p() -> Vector3: return torii.global_position

func _fwd() -> Vector3:
	var c: Camera3D = torii.get("cam")
	var f := -c.global_transform.basis.z if c else Vector3(0, 0, -1)
	f.y = 0.0
	return f.normalized() if f.length() > .01 else Vector3(0, 0, -1)

func _ray(a: Vector3, b: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b); q.collision_mask = 1
	if torii is CollisionObject3D: q.exclude = [(torii as CollisionObject3D).get_rid()]
	return world.get_world_3d().direct_space_state.intersect_ray(q)

# open, walkable ground on her level, dmin..dmax away, ahead of the camera when ahead = true
func _spot(dmin: float, dmax: float, ahead := true, from := Vector3.INF) -> Vector3:
	var p := _p() if from == Vector3.INF else from
	var f := _fwd()
	for i in 16:
		var a := randf_range(-.9, .9) if ahead and i < 10 else randf() * TAU
		var d := Vector3(f.x * cos(a) - f.z * sin(a), 0, f.x * sin(a) + f.z * cos(a)) if (ahead and i < 10) else Vector3(sin(a), 0, cos(a))
		var at := p + d * randf_range(dmin, dmax)
		if i < 14 and (CityMap.is_road(at.x, at.z) or CityMap.is_road(at.x + 1.2, at.z) or CityMap.is_road(at.x - 1.2, at.z) or CityMap.is_road(at.x, at.z + 1.2) or CityMap.is_road(at.x, at.z - 1.2)): continue
		var h := _ray(Vector3(at.x, p.y + 30.0, at.z), Vector3(at.x, p.y - 8.0, at.z))
		if h.is_empty(): continue
		var y: float = h["position"].y
		if y > p.y + 1.6 or y < p.y - 4.0 or (h["normal"] as Vector3).y < .85: continue
		var w = torii.get("water")
		if w is Array and Spawner.me and Spawner.me._in_water(w, at.x, at.z): continue
		var g := Vector3(at.x, y, at.z)
		if not _ray(g + Vector3(0, 1.0, 0), p + Vector3(0, 1.0, 0)).is_empty() and i < 12: continue      # behind a wall
		return g
	return Vector3.INF

# the ground under x,z near height y (never a roof above her)
func _gy(x: float, z: float, y: float) -> float:
	var h := _ray(Vector3(x, y + 2.2, z), Vector3(x, y - 6.0, z))
	return float(h["position"].y) if not h.is_empty() else y

func _keep(n: Node) -> Node:
	if n.get_parent() == null: world.add_child(n)
	nodes.append(n); return n

func _person(kind: String, at: Vector3, hint := "", sc := 1.0) -> Npc:
	var n := Npc.new(); world.add_child(n)
	var s := randi() % 9000 + 77
	n.setup(kind, "res://assets/npc/%s_%d.png" % [kind, s % 6], sc, torii, s, hint)
	n.global_position = at; n.base_y = at.y; n.mode = "idle"
	n.face(_p())
	nodes.append(n); return n

func _sign(on: Node3D, text: String, col: Color, y: float, size := 64) -> Label3D:
	var s := Shops.sign3d(text, col, size); s.position.y = y; on.add_child(s); return s

func _mat(c: Color, glow := false, alpha := 1.0) -> StandardMaterial3D:
	var k := str(c) + str(glow) + str(alpha)
	if _mats.has(k): return _mats[k]
	var m := StandardMaterial3D.new(); m.albedo_color = Color(c, alpha); m.roughness = 1.0
	if glow: m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if alpha < 1.0: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mats[k] = m; return m

func _box(parent: Node3D, size: Vector3, at: Vector3, c: Color, glow := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = size; mi.mesh = bm
	mi.material_override = _mat(c, glow); mi.position = at; parent.add_child(mi); return mi

func _ball(parent: Node3D, r: float, at: Vector3, c: Color, glow := false, alpha := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = r; sm.height = r * 2.0
	sm.radial_segments = 8; sm.rings = 4; mi.mesh = sm; mi.material_override = _mat(c, glow, alpha)
	mi.position = at; parent.add_child(mi); return mi

# a person walks/runs to a point on her level; true = there
func _go(n: Node3D, to: Vector3, sp: float, dt: float) -> bool:
	var d := Vector3(to.x - n.global_position.x, 0, to.z - n.global_position.z)
	if n is Npc: (n as Npc).puppet_speed = sp if d.length() > .3 else 0.0
	if d.length() < .3: return true
	var st := minf(d.length(), sp * dt)
	var at := n.global_position + d.normalized() * st
	at.y = _gy(at.x, at.z, n.global_position.y)
	n.global_position = at; n.rotation.y = atan2(d.x, d.z)
	return false

func _bubble(n: Node3D, t: String, col := Color("ffe9fb"), life := 2.8, h := 2.35) -> void:
	if Fx.me and is_instance_valid(n): Fx.me.label(n.global_position + Vector3(0, h, 0), t, col, life, true)

func _far(n: Node3D, r := 70.0) -> bool:
	return not is_instance_valid(n) or n.global_position.distance_to(_p()) > r

func _near(n: Node3D, r: float) -> bool:
	if not is_instance_valid(n): return false
	var a := n.global_position; var b := _p()
	return Vector2(a.x - b.x, a.z - b.z).length() < r and absf(a.y - b.y) < 3.0

func _done_banner(t: String, sub: String) -> void:
	hud.banner("%s\n[font_size=18]%s[/font_size]" % [t, sub]); Shops.sfx("fanfare")

# the nearest downtown street to her: [a, b] (lane ends, 2.2 m right of the centre line) or [] if she's not by one
func _street(half: float) -> Array:
	var p := _p()
	if CityMap.region_of(p.x, p.z) != "downtown": return []
	var X := clampf(roundf(p.x / 40.0) * 40.0, -160.0, 80.0); var Z := clampf(roundf(p.z / 40.0) * 40.0, -160.0, 120.0)
	var dx := absf(p.x - X); var dz := absf(p.z - Z)
	if minf(dx, dz) > 14.0: return []
	var s := dev_dir if dev_dir != 0.0 else (1.0 if randf() < .5 else -1.0)
	if dx < dz:              # runs north-south along x = X
		var z0 := clampf(p.z - half * s, -175.0, 135.0); var z1 := clampf(p.z + half * s, -175.0, 135.0)
		var lane := -2.2 * signf(z1 - z0)
		return [Vector3(X + lane, 0, z0), Vector3(X + lane, 0, z1)]
	var x0 := clampf(p.x - half * s, -175.0, 95.0); var x1 := clampf(p.x + half * s, -175.0, 95.0)
	var ln := 2.2 * signf(x1 - x0)
	return [Vector3(x0, 0, Z + ln), Vector3(x1, 0, Z + ln)]

# ================================================================ STREET EVENTS
# ---- pickpocket: "Hırsız! Hırsız!" — he runs past her; catch him (on foot or the bike) for lira
func _s_pickpocket() -> bool:
	var at := _spot(12, 18)
	if at == Vector3.INF: return false
	var vat := _spot(5, 9, false)
	if vat == Vector3.INF: return false
	var v := _person("female", vat, "TEYZE")
	var r := _person("male", at); r.mode = "puppet"
	_sign(r, "💰 HIRSIZ", Color("ff3b3b"), 2.75, 46)
	ev.merge({"r": r, "v": v, "ph": 0, "lost": 0.0, "dir": Vector3.ZERO, "probe": 0.0})
	_bubble(v, "Hırsız! Hırsız! 😱 (Thief! Thief!)", Color("ff9a9a"), 3.5)
	hud.toast("💰 [b]Hırsız![/b] A pickpocket grabbed a lady's purse — [b]catch him[/b] (run or ride right into him)!", 6.0)
	Shops.sfx("no"); Shops.teach("hırsız")
	return true

func _t_pickpocket(dt: float) -> void:
	var r: Npc = ev["r"]
	if not is_instance_valid(r): _end(); return
	if int(ev["ph"]) == 2:
		if float(ev["t"]) > float(ev["t1"]) + 3.0: _end()
		return
	var p := _p(); var rp := r.global_position
	var pd := Vector2(p.x - rp.x, p.z - rp.z).length()
	if int(ev["ph"]) == 0:                      # run past her, 2.5 m to her side
		var side := Vector3(-_fwd().z, 0, _fwd().x) * 2.5
		if _go(r, p + side, 8.5, dt) or pd < 4.0: ev["ph"] = 1; ev["dir"] = Vector3(rp.x - p.x, 0, rp.z - p.z).normalized()
		if pd < 1.6: _caught(); return
	else:
		ev["probe"] = float(ev["probe"]) - dt
		var away := Vector3(rp.x - p.x, 0, rp.z - p.z).normalized()
		if float(ev["probe"]) <= 0.0:                # pick a free way roughly away from her
			ev["probe"] = .35
			var best: Vector3 = ev["dir"]
			for k in [0.0, .5, -.5, 1.0, -1.0, 1.6, -1.6, 2.4]:
				var base: Vector3 = ((ev["dir"] as Vector3) * 1.4 + away).normalized()
				var d := base.rotated(Vector3.UP, k)
				var o := rp + Vector3(0, 1.0, 0)
				if _ray(o, o + d * 3.0).is_empty():
					var gy := _gy(rp.x + d.x * 3.0, rp.z + d.z * 3.0, rp.y)
					if absf(gy - rp.y) < 1.0: best = d; break
			ev["dir"] = best
		var sp := 8.6 * (1.1 if pd < 8.0 else (.62 if pd > 30.0 else 1.0))
		if torii.get("on_bike") == true: sp *= 1.15
		_go(r, rp + (ev["dir"] as Vector3) * 2.0, sp, dt)
		if pd < 2.3: _caught(); return
		ev["lost"] = float(ev["lost"]) + dt if pd > 50.0 else 0.0
		if float(ev["lost"]) > 4.0 or float(ev["t"]) > 75.0:
			hud.toast("💨 [b]Kaçtı![/b] [i](He got away!)[/i] Next time, maybe.", 5.0, true); Shops.sfx("no"); _end()

func _caught() -> void:
	var r: Npc = ev["r"]
	Shops.sfx("thud")
	if Fx.me: Fx.me.shake(.3); Fx.me.puff(r.global_position + Vector3(0, 1.2, 0), [GOLD, Color("ff5fa2")], 16, 2, 2, .8)
	var n := 20 + SaveBridge.get_i("lvl", 1) * 3
	Shops.add_lira(n); Shops.xp(60)
	_bubble(r, "Tamam, tamam! Özür dilerim! (OK, OK! Sorry!)", Color("ffe9fb"), 3.0)
	_done_banner("🤚 YAKALADIN! · GOT HIM!", "The lady gives you %d TL as thanks · hırsız = thief" % n)
	r.mode = "idle"; r.puppet_speed = 0.0; r.face(_p())
	ev["ph"] = 2; ev["t1"] = ev["t"]

# ---- goblin (8.12): HIRSIZ GOBLİN, 1-3 of them. ph 0 = tiptoe up behind her, 1 = they have the money and run.
# What they took waits in the save as "goblin_owed" until she catches one, so an escape (or a quit) never really costs her
const GOB_MAX := 60
func _gob_ok() -> bool:                        # nothing to steal, riding, or a mission step that is itself a chase: not now
	if Shops.lira() < 20 or torii.get("on_bike") == true: return false
	return not (Missions.me and Missions.me.step >= 0 and str(Missions.me._st().get("t", "")) in ["race", "chase", "escort", "photo"])

# 11.0.1 MISHKA LURE: one Mishka Mushka waves and giggles a little way off, holding a shiny "pickup". Walk up and it
# skips off a short way and waits again; after 2-3 hops it goes puf! and the shiny thing was fake (şaka = joke). Fair:
# it takes nothing, sometimes leaves a lokum to say sorry. Never in missions or side quests, gives up if she ignores it.
func _lure_story() -> bool:                       # a mission or side quest running (dev shots with --encounter=mishkalure don't care)
	if "--encounter=mishkalure" in OS.get_cmdline_user_args(): return false
	return (Missions.me != null and Missions.me.step >= 0) or (Quests.me != null and not Quests.me.qa.is_empty())

func _s_mishkalure() -> bool:
	if _lure_story(): return false
	var at := _spot(11, 16)
	if at == Vector3.INF: return false
	var g := MobModels.mishka(); _keep(g); g.global_position = at; g.scale = Vector3.ONE * 1.05
	if g.has_meta("lure"): (g.get_meta("lure") as Node3D).visible = false
	var item := Node3D.new(); g.add_child(item); item.position = Vector3(.32, .78, .18)    # the fake "pickup" in its paw
	var o := MeshInstance3D.new(); o.mesh = Items.me._octa(.17) if Items.me else SphereMesh.new()
	o.material_override = _mat(Color("ffd66b"), true); item.add_child(o)
	_ball(item, .32, Vector3.ZERO, Color("fff3b0"), true, .18)                              # its come-hither glow
	ev.merge({"g": g, "item": item, "ph": 0, "hop": 0, "hops": randi_range(2, 3), "to": at, "wait": 0.0, "say": .4, "ign": 0.0})
	return true

func _t_mishkalure(dt: float) -> void:
	var g: Node3D = ev["g"]
	if not is_instance_valid(g) or torii.get("dead") == true: _end(); return
	if Overlay.any() or Cutscene.busy() or QuizUI.open: return
	if _lure_story() or _fighting(): _mishka_lure_poof(false); return   # a mission or a fight starts: it's gone
	var item: Node3D = ev["item"]; var T := float(ev["t"])
	item.rotation.y += dt * 3.0; item.position.y = .78 + sin(T * 4.0) * .06
	var arm := g.find_child("arm_1", true, false) as Node3D
	var p := _p(); var d := Vector2(g.global_position.x - p.x, g.global_position.z - p.z).length()
	ev["say"] = float(ev["say"]) - dt
	match int(ev["ph"]):
		0:                                        # waiting: faces her, bobs, waves the other paw
			var f := p - g.global_position; g.rotation.y = atan2(f.x, f.z)
			g.position.y = _gy(g.global_position.x, g.global_position.z, g.global_position.y) + absf(sin(T * 5.0)) * .12
			if arm: arm.rotation.z = 2.4 + sin(T * 9.0) * .5
			if float(ev["say"]) <= 0.0:
				ev["say"] = randf_range(4.0, 6.0); Shops.sfx("giggle")
				_bubble(g, ["\"Gel gel!\" (Come, come!)", "\"Hihihi! Bak, parlıyor!\" (Look, it shines!)", "\"Bu taraftan!\" (This way!)"].pick_random(), Color("e8d0ff"), 2.4, 1.9)
			if d < 6.0:
				if int(ev["hop"]) >= int(ev["hops"]): _mishka_lure_poof(true); return
				var to := Vector3.INF
				for i in 6:                       # a spot further away from her, in sight of where it stands
					var q := _spot(9, 15, false, g.global_position)
					if q == Vector3.INF: continue
					if Vector2(q.x - p.x, q.z - p.z).length() > d + 4.0: to = q; break
				if to == Vector3.INF: _mishka_lure_poof(true); return
				ev["to"] = to; ev["ph"] = 1; ev["hop"] = int(ev["hop"]) + 1; Shops.sfx("giggle")
				_bubble(g, "\"Hihi! Yakala beni!\" (Catch me!)", Color("e8d0ff"), 1.8, 1.9)
			elif d > 32.0:                        # she isn't following: after a while it gives up
				ev["ign"] = float(ev["ign"]) + dt
				if float(ev["ign"]) > 12.0: _mishka_lure_poof(false); return
			if T > 100.0: _mishka_lure_poof(false); return
		1:                                        # skipping off to the next spot
			if arm: arm.rotation.z = .3
			ev["run"] = float(ev.get("run", 0.0)) + dt
			if float(ev["run"]) > 4.0: g.global_position = ev["to"]          # (never stuck on the way)
			if _go(g, ev["to"], 7.0, dt): ev["ph"] = 0; ev["ign"] = 0.0; ev["run"] = 0.0
			else: g.global_position.y += absf(sin(T * 14.0)) * .1

func _mishka_lure_poof(caught: bool) -> void:     # puf! the shiny thing was never real
	var g: Node3D = ev.get("g")
	if is_instance_valid(g):
		if Fx.me:
			Fx.me.puff(g.global_position + Vector3(0, .7, 0), [Color("c9a8ff"), Color("ffd6f0"), Color("fff3b0")], 16, 2.0, 2.0, .7)
			Fx.me.label(g.global_position + Vector3(0, 1.6, 0), "puf! 💨" if not caught else "\"Şaka! Hihihi!\" (Just kidding!) 💨", Color("e8d0ff"), 2.6, true)
		Shops.sfx("giggle")
		if caught:
			hud.toast("🎁 It was a [b]Mishka Mushka[/b] trick: the shiny thing was fake! [i]şaka[/i] = joke, prank", 5.0)
			if Lessons.me: Lessons.me.teach("şaka")
			if Items.me and randf() < .35: Items.me.spawn_pickup("lokum", Items.me._street(g.global_position.x, g.global_position.z, .3), 0.0)   # a sorry-sweet
	_end()

func _s_goblin() -> bool:
	if Shops.lira() < 20: return false
	var at := Vector3.INF
	for i in 8:                                  # behind her if there's room
		var q := _spot(9, 14, false)
		if q == Vector3.INF: continue
		at = q
		if (q - _p()).dot(_fwd()) < -2.0: break
	if at == Vector3.INF: return false
	var r := randf(); var n := gob_n if gob_n > 0 else (1 if r < .6 else (2 if r < .87 else 3))
	var G := []
	for i in n:
		var g := LootGoblin.new(); _keep(g)
		var p := at + Vector3(randf_range(-1.4, 1.4), 0, randf_range(-1.4, 1.4)) * (0.0 if i == 0 else 1.0)
		p.y = _gy(p.x, p.z, at.y); g.global_position = p; g.say_t = 1.2 + i * 1.7
		G.append(g)
	ev.merge({"g": G, "ph": 0, "took": 0, "back": 0, "won": 0, "pp": _p(), "v": 0.0, "coins": []})
	return true

func _t_goblin(dt: float) -> void:
	var G: Array = ev["g"]; var p := _p()
	if torii.get("dead") == true: _end(); return
	if Overlay.any() or Cutscene.busy() or QuizUI.open:              # a lesson, a shop, a scene: he waits; a sneaking one gives up
		ev["t"] = float(ev["t"]) - dt
		if int(ev["ph"]) == 0: _end()
		return
	ev["v"] = lerpf(float(ev["v"]), (p - (ev["pp"] as Vector3)).length() / maxf(dt, .001), minf(1.0, dt * 4.0)); ev["pp"] = p
	_gob_coins(dt)
	var left := 0
	for i in G.size():
		if not is_instance_valid(G[i]): continue
		var g: LootGoblin = G[i]
		if g.out: continue
		left += 1
		var gp := g.global_position; var flat := Vector2(gp.x - p.x, gp.z - p.z).length()
		if g.hit: _gob_caught(g); continue
		g.say_t -= dt
		if int(ev["ph"]) == 0:                                        # tiptoe to just behind her shoulder
			if g.say_t <= 0.0: g.say_t = randf_range(3.5, 5.0); g.say("goblin_sneak", "giggle", Color("a8cf8c"), 1.6)
			var to := p - _fwd() * .9 if i == 0 else p + (gp - p).normalized() * 1.6
			_go(g, to, clampf(float(ev["v"]) * 1.2, 3.0, 7.5) * (1.0 if flat < 12.0 else 1.25), dt)
			if flat > .5: g.rotation.y = atan2(p.x - gp.x, p.z - gp.z)
			if i == 0 and flat < 1.5 and absf(gp.y - p.y) < 2.0: _gob_steal(); return
			if float(ev["t"]) > 24.0 or flat > 45.0:
				g.poof(); _end(); return                                  # she was too quick: he'll try another day
		else: _gob_run(g, dt, flat)
	if left == 0:
		if not ev.has("t1"): ev["t1"] = ev["t"]
		elif float(ev["t"]) > float(ev["t1"]) + 3.0: _end()

func _gob_steal() -> void:
	var G: Array = ev["g"]; var have := Shops.lira()
	var n := clampi(roundi(have * randf_range(.05, .08)), 1, GOB_MAX) if have >= 20 else 0
	ev["ph"] = 1; ev["took"] = n; ev["t"] = 0.0
	if n > 0: Shops.add_lira(-n)
	SaveBridge.data["goblin_owed"] = SaveBridge.get_i("goblin_owed") + n
	for i in G.size():
		var g: LootGoblin = G[i]
		g.share = n / G.size() + (n % G.size() if i == 0 else 0); g.mode = "grab"; g.laugh_t = 0.0; g.look_t = randf_range(3.0, 4.5); g.say_t = 3.0 + i * 1.5
		var away := g.global_position - _p(); away.y = 0.0
		g.dir = (away.normalized() if away.length() > .1 else -_fwd()).rotated(Vector3.UP, (i - (G.size() - 1) * .5) * .9)
		g.on_map()
	var g0: LootGoblin = G[0]
	for k in 9 if n > 0 else 0:                                     # her coins hop into his sack
		var c := LootGoblin.coin(world, _p() + Vector3(0, 1.0, 0)); nodes.append(c)
		var a := c.global_position; var off := Vector3(randf_range(-.6, .6), randf_range(.5, 1.1), randf_range(-.6, .6))
		var tw := c.create_tween(); tw.tween_interval(k * .045)
		tw.tween_method(func(u: float):
			if is_instance_valid(g0) and is_instance_valid(c): c.global_position = a.lerp(g0.global_position + Vector3(0, .8, 0), u) + off * sin(u * PI), 0.0, 1.0, .35)
		tw.tween_callback(c.queue_free)
	if Fx.me: Fx.me.label(_p() + Vector3(0, 2.3, 0), "-%d TL" % n, Color("ff8a7a"), 1.6); Fx.me.shake(.15)
	Shops.sfx("coin", g0.global_position); g0.say("goblin_steal", "cackle", Color("c9ff9a"), 2.6)
	hud.toast("💰 [b]Hırsız goblin![/b] %s stole [b]%d TL[/b]! Chase the coins and [b]hit or grab[/b] the thief to get it all back, with a bonus." % ["A goblin" if G.size() == 1 else "Goblins", n], 6.0)
	Sehir.teach("altin")

func _gob_run(g: LootGoblin, dt: float, flat: float) -> void:
	g.st += dt
	if g.st < .45: return                                            # the grab
	if g.st > 1.3 and flat < (2.3 if torii.get("on_bike") == true else 1.45) and _near(g, 3.0): _gob_caught(g); return
	var gp := g.global_position; var p := _p()
	if g.say_t <= 0.0:
		g.say_t = randf_range(5.0, 7.5)
		if flat < 30.0: g.say("goblin_run", "giggle")
	if g.laugh_t > 0.0:                                             # he stops, looks back, points and laughs: her chance
		g.laugh_t -= dt; g.mode = "laugh"; g.rotation.y = lerp_angle(g.rotation.y, atan2(p.x - gp.x, p.z - gp.z), minf(1.0, dt * 14.0))
		if flat < 4.5: g.laugh_t = 0.0
		return
	g.mode = "run"; g.look_t -= dt
	if g.look_t <= 0.0 and flat > 8.0 and flat < 32.0:
		g.look_t = randf_range(4.5, 6.5); g.laugh_t = 1.1
		if Audio.me: Audio.me.goblin("", gp, "cackle")
		return
	g.probe -= dt
	if g.probe <= 0.0:
		g.probe = .3
		var away := Vector3(gp.x - p.x, 0, gp.z - p.z).normalized(); var base := (g.dir * 1.5 + away).normalized()
		for k in [0.0, .45, -.45, .9, -.9, 1.4, -1.4, 2.1, -2.1, PI]:
			var d := base.rotated(Vector3.UP, k)
			if _gob_free(gp, d, 3.6): g.dir = d; break
	var zig := g.dir.rotated(Vector3.UP, sin(g.st * 5.2 + g.phase) * .62)
	if not _ray(gp + Vector3(0, .6, 0), gp + Vector3(0, .6, 0) + zig * 1.1).is_empty(): zig = g.dir
	if _ray(gp + Vector3(0, .6, 0), gp + Vector3(0, .6, 0) + zig * .8).is_empty():
		var sp := 8.4 * (1.12 if flat < 7.0 else (.4 if flat > 38.0 else (.72 if flat > 24.0 else 1.0)))
		if torii.get("on_bike") == true: sp *= 1.15
		_go(g, gp + zig * 2.0, sp, dt)
	else: g.probe = 0.0
	g.coin_t -= dt
	if g.coin_t <= 0.0 and (ev["coins"] as Array).size() < 40:
		g.coin_t = .42; var c := LootGoblin.coin(world, gp); nodes.append(c); ev["coins"].append([c, 0.0])
	if (g.st > 25.0 and flat > 9.0) or g.st > 38.0 or flat > 60.0:          # round the corner and gone
		g.out = true; g.say("goblin_run", "cackle"); g.poof(); g.queue_free()
		hud.toast("💨 [b]Kaçtı![/b] [i](He got away!)[/i] He still has your [b]%d TL[/b]: the next goblin you catch pays it back." % g.share, 6.0, true)
		Shops.teach("hırsız")

func _gob_free(a: Vector3, d: Vector3, n: float) -> bool:
	var o := a + Vector3(0, .6, 0); var b := a + d * n
	if not _ray(o, o + d * n).is_empty() or absf(_gy(b.x, b.z, a.y) - a.y) > .5: return false      # 9.7.1: no ledges she can't run over (was 1.1)
	var w = torii.get("water")
	return not (w is Array and Spawner.me and Spawner.me._in_water(w, b.x, b.z))

# the trail: coins that spin on the street for a few seconds so she can follow him (they pop when she runs over them)
func _gob_coins(dt: float) -> void:
	var C: Array = ev["coins"]
	for x in C.duplicate():
		x[1] = float(x[1]) + dt
		var c = x[0]
		if not is_instance_valid(c): C.erase(x); continue
		(c as Node3D).rotation.y += dt * 4.0
		if float(x[1]) > 9.0 or _near(c, .9):
			if float(x[1]) <= 9.0:
				Shops.add_lira(1); Shops.sfx("coin", (c as Node3D).global_position)
			C.erase(x); nodes.erase(c); (c as Node).queue_free()

func _gob_caught(g: LootGoblin) -> void:
	g.out = true; g.mode = "caught"; g.face_her(_p())
	var owed := SaveBridge.get_i("goblin_owed"); var others := 0
	for o in ev["g"]: if is_instance_valid(o) and not o.out: others += o.share
	var back := maxi(0, owed - others)                                  # his share + whatever older goblins got away with
	var bonus := 12 + SaveBridge.get_i("lvl", 1) * 2
	SaveBridge.data["goblin_owed"] = owed - back
	Shops.add_lira(back + bonus); Shops.xp(40)
	nodes.append(g.drop_sack(world))
	Shops.sfx("thud"); Shops.sfx("cash"); g.say("goblin_caught", "squeal", Color("ffe9a0"), 2.6)
	if Fx.me: Fx.me.shake(.25)
	_done_banner("💰 YAKALADIN! · GOT HIM!", ("%d TL back + %d TL bonus" % [back, bonus] if back > 0 else "+%d TL bonus, and he never touched your money" % bonus) + " · çuval = sack")
	Sehir.teach("cuval")
	var tw := g.create_tween(); tw.tween_interval(1.3); tw.tween_callback(g.poof); tw.tween_callback(g.queue_free)

# ---- oranges: a manav's cart tips over; pick the oranges up (walk over them)
func _s_oranges() -> bool:
	var at := _spot(9, 14)
	if at == Vector3.INF: return false
	var cart := Node3D.new(); _keep(cart); cart.global_position = at
	cart.rotation.y = randf() * TAU
	_box(cart, Vector3(1.6, .1, .9), Vector3(0, .55, 0), Color("b07a45"))
	for s in [-1.0, 1.0]:
		_box(cart, Vector3(1.6, .28, .06), Vector3(0, .72, .45 * s), Color("c98d52"))
		var wh := _ball(cart, .26, Vector3(.35, .26, .5 * s), Color("3a3640")); wh.scale = Vector3(1, 1, .3)
	_box(cart, Vector3(.08, .5, .08), Vector3(-.85, .3, 0), Color("8a5a30"))
	cart.rotation.z = .35                                        # tipped over
	cart.position.y = at.y + .1
	var m := _person("male", at + Vector3(1.6, 0, .4), "AMCA")
	var o := []
	for i in 9:
		var a := randf() * TAU; var d := randf_range(1.5, 6.0)
		var q := Vector3(at.x + sin(a) * d, 0, at.z + cos(a) * d)
		q.y = _gy(q.x, q.z, at.y)
		var b := Node3D.new(); _keep(b); b.global_position = q
		_ball(b, .14, Vector3(0, .14, 0), Color("ff8a1e"))
		_box(b, Vector3(.05, .05, .05), Vector3(0, .3, 0), Color("3c8a3a"))
		o.append(b)
	ev.merge({"m": m, "o": o, "got": 0})
	_bubble(m, "Eyvah! Portakallarım! 🍊 (Oh no! My oranges!)", Color("ffc98a"), 3.5)
	hud.toast("🍊 A manav's cart tipped over! [b]Pick the oranges up[/b] — just walk over them.", 5.5)
	Shops.sfx("thud"); Sehir.teach("portakal", at)
	return true

func _t_oranges(dt: float) -> void:
	if ev.has("t1"):
		if float(ev["t"]) > float(ev["t1"]) + 3.5: _end()
		return
	var o: Array = ev["o"]
	for b in o.duplicate():
		if not is_instance_valid(b): o.erase(b); continue
		(b as Node3D).rotation.y += dt * 2.0
		if _near(b, 1.3):
			o.erase(b); ev["got"] = int(ev["got"]) + 1; Shops.sfx("ding")
			if Fx.me: Fx.me.puff((b as Node3D).global_position + Vector3(0, .3, 0), [Color("ff8a1e"), GOLD], 6, .5, 1, .4)
			if Fx.me: Fx.me.label(_p() + Vector3(0, 2.2, 0), "🍊 %d/9" % int(ev["got"]), Color("ffc98a"), 1.0)
			(b as Node).queue_free()
	var m: Npc = ev["m"]
	if o.is_empty():
		var n := 18 + int(ev["got"])
		Shops.add_lira(n); Shops.xp(45)
		if is_instance_valid(m): m.face(_p()); _bubble(m, "Çok teşekkürler, kızım! 🧡 (Thank you so much, dear!)", Color("ffc98a"), 3.5)
		_done_banner("🍊 HEPSİ TAMAM · ALL OF THEM!", "+%d TL from the manav · portakal = orange" % n)
		ev["t1"] = ev["t"]                                     # stay a moment, then go
		return
	if float(ev["t"]) > 70.0 or _far(m, 80.0):
		if int(ev["got"]) > 0: Shops.add_lira(int(ev["got"]) * 2)
		_end()

# ---- wedding: a convoy honks past (Turkish weddings: everyone honks for luck), a flag out of the first car
func _s_wedding() -> bool:
	var L := _street(75.0)
	if L.is_empty(): return false
	var a: Vector3 = L[0]; var b: Vector3 = L[1]
	var dir := (b - a).normalized()
	var cars := []
	var models := ["kenney_car/sedan", "kenney_car/suv-luxury", "kenney_car/hatchback-sports"]
	for i in 3:
		var c := Node3D.new(); _keep(c)
		var mi := MeshInstance3D.new(); mi.mesh = Kit.model_mesh(models[i], {"size": 4.4}); c.add_child(mi)
		if i == 0:
			for s in [-1.0, 1.0]: _ball(c, .22, Vector3(.55 * s, 1.05, 1.5), Color("fff4f8"))      # ribbon bows on the bonnet
			_box(c, Vector3(.06, .06, 3.6), Vector3(0, 1.0, .2), Color("ff3b6b"))                    # a red ribbon down the middle
		if i == 1:                                              # the flag out of the window
			var pole := _box(c, Vector3(.05, 1.8, .05), Vector3(1.1, 1.7, 0), Color("dcdce0"))
			var fl := Node3D.new(); fl.name = "flag"; fl.position = Vector3(1.1, 2.3, 0); c.add_child(fl)
			_box(fl, Vector3(.03, .7, 1.05), Vector3(0, 0, -.55), Color("e30a17"))
			_ball(fl, .19, Vector3(0, 0, -.38), Color.WHITE).scale = Vector3(.25, 1, 1)                 # the crescent: white moon,
			_ball(fl, .16, Vector3(0, 0, -.32), Color("e30a17")).scale = Vector3(.3, 1, 1)              # a red bite out of it
			_box(fl, Vector3(.06, .1, .1), Vector3(0, 0, -.62), Color.WHITE).rotation.x = PI / 4        # and the star
			pole.name = "pole"
		var at := a - dir * (i * 9.0)
		c.global_position = Vector3(at.x, _gy(at.x, at.z, _p().y), at.z); c.rotation.y = atan2(dir.x, dir.z)
		cars.append(c)
	ev.merge({"cars": cars, "a": a, "b": b, "dir": dir, "honk": .5, "waved": false})
	hud.toast("💍 [b]Düğün konvoyu![/b] A wedding convoy — in Turkey everyone honks all the way for luck! [i]düğün = wedding[/i]", 6.0)
	Sehir.teach("dugun")
	return true

func _t_wedding(dt: float) -> void:
	var cars: Array = ev["cars"]; var dir: Vector3 = ev["dir"]; var b: Vector3 = ev["b"]
	var p := _p()
	var lead: Node3D = cars[0]
	var blocked := false
	var rel := Vector3(p.x - lead.global_position.x, 0, p.z - lead.global_position.z)
	if rel.dot(dir) > 0.0 and rel.dot(dir) < 6.5 and absf(rel.cross(dir).y) < 1.6: blocked = true       # she's in the road: wait
	var sp := 0.0 if blocked else 9.0
	for c in cars:
		var n := c as Node3D
		var at := n.global_position + dir * sp * dt
		at.y = lerpf(n.global_position.y, _gy(at.x, at.z, n.global_position.y), .3)
		n.global_position = at
		var fl := n.get_node_or_null("flag")
		if fl: fl.rotation.y = sin(float(ev["t"]) * 9.0) * .35; fl.rotation.x = sin(float(ev["t"]) * 5.0) * .15
	ev["honk"] = float(ev["honk"]) - dt
	if float(ev["honk"]) <= 0.0:
		ev["honk"] = randf_range(.35, 1.1) if not blocked else 1.4
		var c: Node3D = cars[randi() % cars.size()]
		Shops.sfx("honk", c.global_position)
		if randf() < .35 and Fx.me: Fx.me.label(c.global_position + Vector3(0, 2.4, 0), ["Düt düt! 🎉", "Allah mesut etsin! (Bless them!)", "Gelin geliyor! (Here comes the bride!)"].pick_random(), Color("ffd6e8"), 2.0, true)
	if not bool(ev["waved"]) and lead.global_position.distance_to(p) < 10.0:
		ev["waved"] = true; Shops.xp(20)
		if Fx.me: Fx.me.puff(lead.global_position + Vector3(0, 2.2, 0), [Color("ff5fa2"), GOLD, Color.WHITE], 22, 2.5, 2, 1.2)
	var last: Node3D = cars[-1]
	if (b - last.global_position).dot(dir) < -2.0 or float(ev["t"]) > 45.0: _end()

# ---- musician: a bağlama player, a little crowd, a hat (E: drop 5 TL)
func _s_musician() -> bool:
	var at := _spot(8, 13)
	if at == Vector3.INF: return false
	var m := _person("male", at, "", 1.0); m.mode = "still"
	var bg := Node3D.new(); m.add_child(bg); bg.position = Vector3(.05, 1.15, .32); bg.rotation = Vector3(0, 0, .9)
	_ball(bg, .17, Vector3.ZERO, Color("a0683a")).scale = Vector3(1, 1.25, .5)
	_box(bg, Vector3(.05, .75, .04), Vector3(0, .5, 0), Color("6b4424"))
	var hat := Node3D.new(); _keep(hat)
	var hp := at + (_p() - at).normalized() * 1.0; hat.global_position = Vector3(hp.x, _gy(hp.x, hp.z, at.y), hp.z)
	_ball(hat, .22, Vector3(0, .05, 0), Color("2a2438")).scale = Vector3(1, .35, 1)
	var crowd := []
	for i in randi_range(3, 4):
		var a := PI * (.15 + .7 * i / 3.0) + atan2(_p().x - at.x, _p().z - at.z) + PI * .5
		var q := at + Vector3(sin(a), 0, cos(a)) * randf_range(2.6, 3.4)
		q.y = _gy(q.x, q.z, at.y)
		var c := _person("female" if randf() < .5 else "male", q, "", 1.0 if randf() < .8 else .68)
		c.face(at); crowd.append(c)
	ev.merge({"m": m, "c": crowd, "hat": hat, "note": 0.0, "line": 2.0, "tip": false, "near": 0.0})
	hud.toast("🎶 A street [b]müzisyen[/b] is playing the bağlama — a little crowd is listening.", 5.0)
	Sehir.teach("muzisyen", at)
	return true

func _t_musician(dt: float) -> void:
	var m: Npc = ev["m"]
	if not is_instance_valid(m): _end(); return
	var t := float(ev["t"])
	if m.pose:                                     # strumming
		m.pose.arm(-1, -.7, 0, .35); m.pose.elbow(-1, -1.3)
		m.pose.arm(1, -.5 + sin(t * 14.0) * .12, 0, -.2); m.pose.elbow(1, -1.1)
		m.pose.head(.1 + sin(t * 2.0) * .06, sin(t * .7) * .2); m.pose.body(0, 0, 0, absf(sin(t * 4.0)) * .02)
		m.pose.knee(-1, absf(sin(t * 4.0)) * .15)
	ev["note"] = float(ev["note"]) - dt
	if float(ev["note"]) <= 0.0:
		ev["note"] = 1.1
		if Fx.me: Fx.me.label(m.global_position + Vector3(randf_range(-.4, .4), 2.1, 0), ["♪", "♫", "♬"].pick_random(), Color("8ff2ff"), 1.6)
	ev["line"] = float(ev["line"]) - dt
	if float(ev["line"]) <= 0.0 and _near(m, 18.0):
		ev["line"] = 9.0
		var L := Sehir.line("muzisyen")
		if L[0] != "": _bubble(m, "%s (%s)" % [L[0], L[1]], Color("ffe9fb"), 3.4)
		for c in ev["c"]: if is_instance_valid(c) and randf() < .4: _bubble(c, ["Bravo! 👏", "Çok güzel! (Very nice!)", "Bir daha! (Once more!)"].pick_random(), Color("ffd6e8"), 2.2)
	if _near(m, 5.0):
		ev["near"] = float(ev["near"]) + dt
		if float(ev["near"]) > 3.0: torii.set("dance_t", maxf(float(torii.get("dance_t")), .5))
	if t > 75.0 or _far(m, 75.0): _end()

func _tip() -> void:
	if Shops.lira() < 5: hud.toast("👛 You don't have 5 TL on you.", 3.5, true); return
	Shops.add_lira(-5); Shops.xp(30); ev["tip"] = true; Shops.sfx("ding")
	_bubble(ev["m"], "Sağ ol! Bu şarkı senin için! 🎶 (Thanks! This song is for you!)", GOLD, 3.5)

# ---- tourist: "Affedersiniz! X nerede?" — pick the right answer (1-3), wrong ones just get a puzzled look
func _s_tourist() -> bool:
	var at := _spot(6, 10)
	if at == Vector3.INF: return false
	var t := _person("female" if randf() < .5 else "male", at, "BLONDE")
	var mp := _box(t, Vector3(.55, .4, .02), Vector3(0, 1.25, .35), Color("f2e6a8")); mp.rotation.x = -.5
	_box(t, Vector3(.5, .02, .015), Vector3(0, 1.3, .36), Color("6fb3e8")).rotation.x = -.5
	_sign(t, "?", Color("8ff2ff"), 2.85, 110)
	var P: Array = PLACES.pick_random()
	ev.merge({"tour": t, "P": P, "asked": 0.0, "ok": false})
	_bubble(t, "Affedersiniz! 🙏 (Excuse me!)", Color("ffe9fb"), 3.0)
	return true

func _t_tourist(dt: float) -> void:
	var t: Npc = ev["tour"]
	if not is_instance_valid(t): _end(); return
	if bool(ev["ok"]):
		t.mode = "puppet"
		var away := t.global_position + (t.global_position - _p()).normalized() * 3.0
		_go(t, away, 1.6, dt)
		if float(ev["t"]) > float(ev["asked"]) + 6.0: _end()
		return
	if not Overlay.any() and _near(t, 9.0): t.face(_p())
	if float(ev["t"]) > 90.0 or _far(t, 60.0): _end()

func _ask_tourist() -> void:
	var t: Npc = ev["tour"]; var P: Array = ev["P"]
	t.face(_p())
	hud.say("TURİST", ["Affedersiniz! 🙏 [i](Excuse me!)[/i]", "[b]%s nerede?[/b] [i](Where is the %s?)[/i]" % [P[1], P[2]]], func(): _tourist_choice())

func _tourist_choice() -> void:
	if ev.get("id") != "tourist" or bool(ev.get("ok", true)): return
	var P: Array = ev["P"]
	var opts := []; var others := PLACES.filter(func(x): return x[0] != P[0]); others.shuffle()
	opts.append([P, true]); opts.append([others[0], false]); opts.append([others[1], false]); opts.shuffle()
	ev["opts"] = opts
	Sehir.teach("nerede")
	hud.choose("TURİST", "[b]%s nerede?[/b] — answer in Turkish:" % P[1],
		opts.map(func(o): return "%s orada! (The %s is over there!)" % [o[0][1], o[0][2]]), _answered)

func _answered(i: int) -> void:
	if ev.get("id") != "tourist" or i < 0: return
	var o: Array = ev["opts"][i]; var P: Array = ev["P"]
	if o[1]:
		ev["ok"] = true; ev["asked"] = ev["t"]
		Shops.add_lira(10); Shops.xp(40); Shops.sfx("yes")
		_bubble(ev["tour"], "Çok teşekkürler! 😊 (Thank you very much!)", GOLD, 3.0)
		_done_banner("🗺 DOĞRU! · RIGHT!", "%s nerede? = Where is the %s?" % [P[1], P[2]])
		Sehir.teach(P[0])
	else:
		Shops.sfx("no")
		hud.say("TURİST", ["Hmm? %s değil... [b]%s[/b]! 🤔 [i](Not the %s... the %s!)[/i]" % [o[0][1], P[1], o[0][2], P[2]]], func(): _tourist_choice())

# ================================================================ MINI QUESTS (a gold ! over a passer-by, E)
const MQ := {
	"cat": ["TEYZE", "female", ["Kedim kayıp! 😿 [i](My cat is lost!)[/i]", "Adı Pamuk. Beyaz bir kedi. [i](Her name is Pamuk. A white cat.)[/i] Can you find her?"], "Find Pamuk the cat"],
	"simit": ["AMCA", "male", ["Oğluma bir simit götürür müsün? 🥯 [i](Will you take a simit to my son?)[/i]", "He's waiting just down the street. Quick, while it's warm!"], "Take the simit to his son"],
	"bags": ["NİNE", "female", ["Ah, çantalar çok ağır! 🛍 [i](Oh, the bags are so heavy!)[/i]", "My door is just over there, kızım. Would you carry them?"], "Carry her shopping home"],
}
func _s_cat() -> bool: return _giver("cat")
func _s_simit() -> bool: return _giver("simit")
func _s_bags() -> bool: return _giver("bags")
func _t_cat(dt: float) -> void: _t_quest(dt)
func _t_simit(dt: float) -> void: _t_quest(dt)
func _t_bags(dt: float) -> void: _t_quest(dt)

func _giver(id: String) -> bool:
	var at := _spot(8, 13)
	if at == Vector3.INF: return false
	var Q: Array = MQ[id]
	var g := _person(Q[1], at, Q[0])
	var mk := _sign(g, "!", GOLD, 3.0, 130)
	_sign(g, Q[0], Color("8ff2ff"), 2.45, 34)
	ev.merge({"g": g, "mk": mk, "st": "wait", "Q": Q})
	if Fx.me: _bubble(g, "Yardım! 🙏 (Help!)", GOLD, 2.6)
	return true

func _ask_quest() -> void:
	var Q: Array = ev["Q"]
	(ev["g"] as Npc).face(_p())
	hud.say(Q[0], Q[2], func():
		if str(ev.get("st", "")) == "wait": hud.choose(Q[0], "[b]%s[/b] · a small favour · XP + lira" % Q[3], ["Yardım ederim! (I'll help!)", "Sonra (later)"], _quest_yes))

func _quest_yes(i: int) -> void:
	if ev.is_empty() or str(ev.get("st", "")) != "wait": return
	if i != 0:
		_bubble(ev["g"], "Tamam... (OK...)", Color("ffe9fb"), 2.0); ev["t"] = maxf(float(ev["t"]), 80.0); return
	var id: String = ev["id"]; var g: Npc = ev["g"]
	(ev["mk"] as Node).queue_free(); ev["st"] = "go"; ev["t0"] = ev["t"]
	hud.banner("🧡 MİNİ GÖREV · MINI QUEST\n[font_size=18]%s[/font_size]" % (ev["Q"] as Array)[3]); Shops.sfx("divine")
	match id:
		"cat":
			var at := _spot(22, 40, false, g.global_position)
			if at == Vector3.INF: at = _spot(15, 30, false)
			if at == Vector3.INF: _end(); return
			var c := Npc.critter("cat"); _keep(c); c.global_position = at
			_sign(c, "🐱", Color.WHITE, 1.3, 60)
			ev["cat"] = c; ev["meow"] = 1.0
			hud.toast("🐱 Look around for a [b]white cat[/b] — listen for the [i]miyav[/i]. Walk up to her and she'll follow you back.", 6.0)
		"simit":
			var at := _spot(30, 55, false, g.global_position)
			if at == Vector3.INF: at = _spot(20, 35, false)
			if at == Vector3.INF: _end(); return
			var k := _person("male", at, "ÇOCUK", .66)
			_sign(k, "🥯", Color.WHITE, 2.0, 70)
			ev["kid"] = k; ev["clock"] = 80.0
			var s := _ball(torii, .1, Vector3(.32, .95, .15), Color("c98a3e")); s.scale = Vector3(1.4, .45, 1.4); s.set_meta("enc", true)
			hud.toast("🥯 Take the simit to the boy with the 🥯 — [b]80 seconds[/b] before it goes cold!", 6.0)
			Shops.teach("simit")
		"bags":
			var at := _spot(25, 40, false, g.global_position)
			if at == Vector3.INF: at = _spot(18, 30, false)
			if at == Vector3.INF: _end(); return
			var d := Node3D.new(); _keep(d); d.global_position = at
			_sign(d, "🏠", Color.WHITE, 2.2, 90)
			var ring := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = 1.5; tm.outer_radius = 1.7; tm.rings = 16; tm.ring_segments = 4
			ring.mesh = tm; ring.material_override = _mat(GOLD, true, .7); ring.position.y = .08; d.add_child(ring)
			ev["door"] = d; g.mode = "puppet"
			for s in [-1.0, 1.0]:
				var bag := _box(torii, Vector3(.28, .34, .14), Vector3(.42 * s, .72, .05), Color("f4f2ee") if s < 0 else Color("ff8fb8")); bag.set_meta("enc", true)
			hud.toast("🛍 Walk her home to the 🏠 — she follows you (not too fast!). [i]ağır = heavy[/i]", 6.0)
			Sehir.teach("agir")

func _t_quest(dt: float) -> void:
	var g: Npc = ev["g"]
	if not is_instance_valid(g): _end(); return
	var t := float(ev["t"])
	if str(ev["st"]) == "wait":
		if not Overlay.any() and _near(g, 10.0): g.face(_p())
		if t > 100.0 or _far(g, 70.0): _end()
		return
	if str(ev["st"]) == "thanks":
		if t > float(ev["t1"]) + 4.0: _end()
		return
	var el := t - float(ev["t0"])
	match str(ev["id"]):
		"cat":
			var c: Node3D = ev["cat"]
			if not is_instance_valid(c): _end(); return
			if ev.get("follow", false):
				var to := _p() - _fwd() * 1.4
				var d := Vector3(to.x - c.global_position.x, 0, to.z - c.global_position.z)
				var moving := d.length() > .6
				if moving:
					c.global_position += d.normalized() * minf(d.length(), 6.5 * dt)
					c.global_position.y = _gy(c.global_position.x, c.global_position.z, c.global_position.y)
					c.rotation.y = atan2(d.x, d.z)
				Npc.critter_anim(c, t, moving)
				if _near(g, 4.0): _quest_done(30, 90, "Pamuk! Canım benim! 😻 (Pamuk! My darling!)", "kedi = cat · kayıp = lost")
			else:
				Npc.critter_anim(c, t, false)
				ev["meow"] = float(ev["meow"]) - dt
				if float(ev["meow"]) <= 0.0 and _near(c, 25.0): ev["meow"] = 4.0; _bubble(c, "Miyav!", Color("ffe9fb"), 2.0, .9); Shops.sfx("meow", c.global_position)
				if _near(c, 2.0):
					ev["follow"] = true; Shops.teach("kedi"); Shops.sfx("meow")
					hud.toast("🐱 Pamuk found! She's following you — take her back to the [b]TEYZE[/b].", 5.0)
			if el > 180.0: _quest_fail("Pamuk ran off again... 😿")
		"simit":
			var k: Npc = ev["kid"]
			ev["clock"] = float(ev["clock"]) - dt
			if is_instance_valid(k) and not Overlay.any() and _near(k, 12.0): k.face(_p())
			if _near(k, 2.6):
				for ch in torii.get_children(): if ch.has_meta("enc"): ch.queue_free()
				_bubble(k, "Teşekkürler abla! 😋 (Thanks, sis!)", GOLD, 3.0)
				_quest_done(20, 70, "", "simit = sesame bread ring")
			elif float(ev["clock"]) <= 0.0: _quest_fail("The simit went cold... 🥶")
		"bags":
			var d: Node3D = ev["door"]
			var to := _p() - _fwd() * 1.8
			if g.global_position.distance_to(_p()) > 2.2: _go(g, to, 3.6 if g.global_position.distance_to(_p()) < 9.0 else 1.2, dt)
			else: g.puppet_speed = 0.0; g.face(_p())
			if _near(d, 3.0) and g.global_position.distance_to(d.global_position) < 7.0:
				for ch in torii.get_children(): if ch.has_meta("enc"): ch.queue_free()
				g.puppet_speed = 0.0
				_quest_done(20, 80, "Allah razı olsun, kızım! 🧡 (Bless you, dear!)", "ağır = heavy · çanta = bag")
			elif el > 180.0: _quest_fail("She'll manage... slowly. 👵")

func _quest_done(lira: int, xp: int, line: String, sub: String) -> void:
	var n := lira + SaveBridge.get_i("lvl", 1) * 2
	Shops.add_lira(n); Shops.xp(xp)
	if line != "": _bubble(ev["g"], line, GOLD, 3.5)
	_done_banner("🧡 MİNİ GÖREV TAMAM · DONE!", "+%d TL · %s" % [n, sub])
	if torii.get("dance_t") != null: torii.dance_t = 1.6
	ev["st"] = "thanks"; ev["t1"] = ev["t"]

func _quest_fail(t: String) -> void:
	hud.toast("🧡 " + t + " Never mind.", 4.5, true); Shops.sfx("no"); _end()

# ---- E + the prompt line (Menus.PROMPTERS)
func prompt(_p_: Node3D) -> String:
	if ev.is_empty(): return ""
	match str(ev["id"]):
		"tourist":
			if not bool(ev["ok"]) and _near(ev["tour"], 3.2): return "E: help the lost tourist 🗺"
		"musician":
			if not bool(ev["tip"]) and _near(ev["hat"], 3.0): return "E: drop 5 TL in the hat 🎶"
		"cat", "simit", "bags":
			if str(ev["st"]) == "wait" and _near(ev["g"], 3.2): return "E: %s — ❗ %s" % [(ev["Q"] as Array)[0], (ev["Q"] as Array)[3]]
	return ""

func try_interact(p_: Node3D) -> bool:
	if prompt(p_) == "": return false
	match str(ev["id"]):
		"tourist": _ask_tourist()
		"musician": _tip()
		_: _ask_quest()
	return true

# ================================================================ MONSTER AMBUSHES
func _pool() -> Array:                         # 9.5: whoever lives round here (no minibosses, no cars out of a portal)
	var p := _p(); var reg := Spawner.region_at(p.x, p.z)
	return [Spawner.roll(reg, SaveBridge.get_i("lvl", 1), Spawner.me != null and Spawner.me.night, ["lory", "vergi", "kapici", "driver"])[0] if reg >= 0 else "imp"]

func _s_portal() -> bool:
	var at := _spot(14, 22)
	if at == Vector3.INF: return false
	var g := Node3D.new(); _keep(g); g.global_position = at + Vector3(0, 1.7, 0)
	g.look_at(Vector3(_p().x, g.global_position.y, _p().z) + Vector3(0, 0, .001), Vector3.UP)
	var ring := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = 1.35; tm.outer_radius = 1.6; tm.rings = 20; tm.ring_segments = 6
	ring.mesh = tm; ring.material_override = _mat(Color("c45cff"), true); ring.rotation.x = PI / 2; g.add_child(ring)
	var disc := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 1.38; cm.bottom_radius = 1.38; cm.height = .04; cm.radial_segments = 16
	disc.mesh = cm; disc.material_override = _mat(Color("2a0a46"), true, .8); disc.rotation.x = PI / 2; g.add_child(disc)
	g.scale = Vector3.ONE * .05
	var L := SaveBridge.get_i("lvl", 1)
	Spawner.data()
	var n := mini(int(Spawner.N["surge_max"]), 3 + (1 if L >= 5 else 0) + (1 if L >= 10 else 0) + (1 if Spawner.me and Spawner.me.night else 0))
	ev.merge({"g": g, "at": at, "left": n, "next": 1.2, "mobs": []})
	hud.banner("🌀 PORTAL!\n[font_size=18]Canavarlar geliyor! (Monsters are coming!)[/font_size]", 3.0)
	Shops.sfx("woosh2"); Sehir.teach("canavar", at)
	if Fx.me: Fx.me.shake(.25)
	return true

func _t_portal(dt: float) -> void:
	var g = ev["g"]                                # (it closes before the last of them are down: may be freed)
	var t := float(ev["t"])
	if is_instance_valid(g):
		var sh := float(ev.get("shut", 1e9))
		var k := clampf(t / .8, .05, 1.0) if t < sh else maxf(.01, 1.0 - (t - sh) * 1.5)
		g.scale = Vector3.ONE * k; g.rotation.z += dt * 2.0
	if int(ev["left"]) > 0:
		ev["next"] = float(ev["next"]) - dt
		if float(ev["next"]) <= 0.0:                       # 9.5: in twos, the next two when these are (nearly) down or after a while
			ev["left"] = int(ev["left"]) - 1; ev["out"] = int(ev.get("out", 0)) + 1
			ev["next"] = .8 if int(ev["out"]) % int(Spawner.N["surge_wave"]) != 0 else 14.0
			var at: Vector3 = ev["at"]
			var o := Vector3(randf_range(-1.2, 1.2), 0, randf_range(-1.2, 1.2))
			var e := Enemy.spawn(world, _pool().pick_random(), at + o + Vector3(0, .1, 0), torii, false, {"roam": true, "aggro": 60.0, "night": Spawner.me != null and Spawner.me.night, "xpm": Spawner.N["surge_xp"], "liram": Spawner.N["surge_lira"]})
			(ev["mobs"] as Array).append(e)
			if Fx.me: Fx.me.puff(at + Vector3(0, 1.6, 0), [Color("c45cff"), Color("2a0a46")], 14, 1.2, 1.5, .7)
			Shops.sfx("woosh2", at)
			if int(ev["left"]) == 0: ev["shut"] = t + 7.0
	elif t > float(ev.get("shut", 1e9)) + .8 and is_instance_valid(g): g.queue_free()
	var alive := 0
	for e in ev["mobs"]: if is_instance_valid(e) and e.is_alive(): alive += 1
	if int(ev["left"]) > 0 and alive == 0 and int(ev.get("out", 0)) > 0: ev["next"] = minf(float(ev["next"]), 1.5)
	if int(ev["left"]) == 0 and alive == 0:
		var n := 12 * (ev["mobs"] as Array).size()
		Shops.add_lira(n); _done_banner("🌀 PORTAL KAPANDI · PORTAL CLOSED", "+%d TL · canavar = monster" % n); _end(); return
	var gone: bool = t > 10.0 and Vector2(_p().x - ev["at"].x, _p().z - ev["at"].z).length() > 60.0
	if t > float(Spawner.N["surge_time"]) or gone:              # she had enough or rode off: they go back where they came from
		for e in ev["mobs"]:
			if not is_instance_valid(e) or not e.is_alive(): continue
			if Fx.me: Fx.me.puff(e.global_position + Vector3(0, 1, 0), [Color("c45cff"), Color("2a0a46")], 8, 1.2, 1.4, .5)
			e._release(); e.queue_free()
		_end()

func _s_nightboss() -> bool:
	if Spawner.me == null or Spawner.me._mini_alive(): return false
	var at := _spot(32, 48, false)
	if at == Vector3.INF: return false
	var kind := Spawner.me._mini_for(_p(), true)
	var e := Enemy.spawn(world, kind, at + Vector3(0, .1, 0), torii, false, {"roam": true, "night": true})
	ev["e"] = e
	Enemy._load_data()
	hud.banner("🌙 GECE CANAVARI · NIGHT PROWLER\n[font_size=18]%s is roaming the streets tonight...[/font_size]" % str((Enemy.DATA.get(kind, {}) as Dictionary).get("name", kind)), 3.5)
	Shops.sfx("divine"); Sehir.teach("gece")
	return true

func _t_nightboss(_dt: float) -> void:
	var e = ev["e"]
	if not is_instance_valid(e) or not e.is_alive():
		if float(ev["t"]) < 300.0 and is_instance_valid(e):
			Shops.add_lira(60); _done_banner("🌙 SABAH OLDU · SAFE TILL MORNING", "+60 TL for the night prowler")
		_end(); return
	if float(ev["t"]) > 240.0: _end()

# ================================================================ PS1 ODDITIES
func _s_ufo() -> bool:
	var p := _p()
	var x := maxf(CityMap.SEA_X + 45.0, p.x + 60.0)
	if x - p.x > 260.0: return false
	var u := Node3D.new(); _keep(u); u.global_position = Vector3(x, 30.0, p.z + randf_range(-30, 30))
	_ball(u, 4.0, Vector3.ZERO, Color("9aa0b4")).scale = Vector3(1, .22, 1)
	_ball(u, 1.5, Vector3(0, .6, 0), Color("7bf7ff"), true, .75).scale = Vector3(1, .7, 1)
	var lights := []
	for i in 8:
		var a := TAU * i / 8.0
		lights.append(_ball(u, .28, Vector3(sin(a) * 3.6, -.1, cos(a) * 3.6), Color("ff5fa2"), true))
	var beam := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = .8; cm.bottom_radius = 5.5; cm.height = 30.0; cm.radial_segments = 10
	beam.mesh = cm; beam.material_override = _mat(Color("c8ffd8"), true, .22); beam.position.y = -15.0; u.add_child(beam)
	ev.merge({"u": u, "L": lights, "y0": u.global_position.y, "seen": false})
	hud.toast("👽 Saat üç... [b]Denizin üstünde bir UFO?![/b] [i](Three o'clock... a UFO over the sea?!)[/i]", 6.5)
	Shops.sfx("woosh2"); Sehir.teach("uzayli")
	return true

func _t_ufo(dt: float) -> void:
	var u: Node3D = ev["u"]; var t := float(ev["t"])
	if not is_instance_valid(u): _end(); return
	u.rotation.y += dt * 1.4; u.rotation.z = sin(t * 1.3) * .08
	var L: Array = ev["L"]
	for i in L.size(): (L[i] as Node3D).visible = int(t * 6.0 + i) % 3 != 0
	if t < 24.0: u.global_position.y = float(ev["y0"]) + sin(t * .9) * 1.5
	else:
		u.global_position += Vector3(30, 60, -20).normalized() * (t - 23.0) * 40.0 * dt
		u.get_child(u.get_child_count() - 1).visible = false
	if not bool(ev["seen"]) and t > 4.0: ev["seen"] = true; Shops.xp(30)
	if t > 27.0: _end()

func _s_dancer() -> bool:
	var at := _spot(7, 11)
	if at == Vector3.INF: return false
	var d := _person("male", at, "DEDE"); d.mode = "still"
	ev.merge({"d": d, "line": 1.0, "joined": false})
	hud.toast("🕺 An old man is dancing all by himself — [b]stand next to him[/b] and join in!", 5.0)
	Sehir.teach("amca", at)
	return true

func _t_dancer(dt: float) -> void:
	var d: Npc = ev["d"]
	if not is_instance_valid(d): _end(); return
	var t := float(ev["t"])
	if d.pose:                                   # a slow zeybek: arms up and out, deep knee dips, turning
		var s := sin(t * 2.2)
		d.pose.arm(-1, -2.4 + s * .2, 0, .5); d.pose.arm(1, -2.4 - s * .2, 0, -.5)
		d.pose.elbow(-1, -.5); d.pose.elbow(1, -.5)
		d.pose.leg(-1, -.35 * maxf(0.0, s)); d.pose.leg(1, -.35 * maxf(0.0, -s))
		d.pose.knee(-1, .2 + .5 * maxf(0.0, s)); d.pose.knee(1, .2 + .5 * maxf(0.0, -s))
		d.pose.body(.08, 0, s * .1, -absf(s) * .08); d.pose.head(-.15, 0, -s * .1)
		d.rotation.y += dt * .6
	ev["line"] = float(ev["line"]) - dt
	if float(ev["line"]) <= 0.0 and _near(d, 20.0):
		ev["line"] = 5.0
		_bubble(d, ["Hadi, oyna! 💃 (Come on, dance!)", "Oley! 🎉 (Yay!)", "Gençler, bakın! (Look, young ones!)", "Hop hop! 🕺"].pick_random(), Color("ffe9fb"), 2.8)
	if _near(d, 4.0):
		torii.set("dance_t", maxf(float(torii.get("dance_t")), .5))
		if not bool(ev["joined"]):
			ev["joined"] = true; Shops.xp(25); Shops.teach("dans")
			_bubble(d, "Aferin kızım! 👏 (Well done, girl!)", GOLD, 3.0)
	if t > 50.0 or _far(d, 70.0): _end()

func _s_ghostbus() -> bool:
	var L := _street(70.0)
	var a: Vector3; var b: Vector3
	if L.is_empty():                             # not by a street: it drifts straight through whatever is there
		var f := _fwd(); var side := Vector3(-f.z, 0, f.x)
		a = _p() + side * 7.0 + f * 55.0; b = _p() + side * 7.0 - f * 55.0
	else: a = L[0]; b = L[1]
	var bus := MeshInstance3D.new(); bus.mesh = VEH._bus_mesh("SON DURAK", true); _keep(bus)
	var mats := []
	for i in bus.mesh.get_surface_count():
		var m0 = bus.mesh.surface_get_material(i)
		var m: StandardMaterial3D = (m0 as StandardMaterial3D).duplicate() if m0 is StandardMaterial3D else StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(.55, 1.0, .75, .45); bus.set_surface_override_material(i, m); mats.append(m)
	var dir := (b - a).normalized()
	bus.global_position = Vector3(a.x, _p().y + .15, a.z); bus.rotation.y = atan2(dir.x, dir.z)
	ev.merge({"bus": bus, "b": b, "dir": dir, "m": mats, "said": false})
	hud.toast("🚌👻 [b]Gece yarısı...[/b] [i](Midnight...)[/i] a bus with no driver glides by. [b]SON DURAK[/b] = last stop.", 6.5)
	Sehir.teach("gece_yarisi")
	return true

func _t_ghostbus(dt: float) -> void:
	var bus: Node3D = ev["bus"]; var dir: Vector3 = ev["dir"]; var t := float(ev["t"])
	if not is_instance_valid(bus): _end(); return
	bus.global_position += dir * 6.5 * dt
	bus.global_position.y = _p().y + .15 + sin(t * 1.7) * .12
	var al := .28 + .2 * absf(sin(t * 3.1)) * (1.0 if randf() > .04 else 0.0)
	for m in ev["m"]: (m as StandardMaterial3D).albedo_color.a = al
	if not bool(ev["said"]) and bus.global_position.distance_to(_p()) < 9.0:
		ev["said"] = true; Shops.xp(30)
		if Fx.me: Fx.me.label(bus.global_position + Vector3(0, 3.4, 0), "...son durak... 👻", Color("b8ffd0"), 3.0, true)
	if ((ev["b"] as Vector3) - bus.global_position).dot(dir) < 0.0 or t > 30.0: _end()

func _s_catparl() -> bool:
	var p := _p(); var roof := Vector3.INF
	var fa := atan2(_fwd().x, _fwd().z)
	for i in 30:
		var a := fa + randf_range(-.8, .8) if i < 18 else randf() * TAU; var d := randf_range(10.0, 26.0)
		var x := p.x + sin(a) * d; var z := p.z + cos(a) * d
		var h := _ray(Vector3(x, p.y + 70.0, z), Vector3(x, p.y - 2.0, z))
		if h.is_empty() or (h["normal"] as Vector3).y < .95: continue
		var y: float = h["position"].y
		if y < p.y + 3.0 or y > p.y + 40.0: continue
		var flat := true
		for k in 6:
			var b := TAU * k / 6.0
			var h2 := _ray(Vector3(x + sin(b) * 2.3, y + 3.0, z + cos(b) * 2.3), Vector3(x + sin(b) * 2.3, y - 1.0, z + cos(b) * 2.3))
			if h2.is_empty() or absf(float(h2["position"].y) - y) > .15: flat = false; break
		if flat: roof = Vector3(x, y, z); break
	if roof == Vector3.INF: return false
	var cats := []
	var chair := Npc.critter("fatcat"); _keep(chair); chair.global_position = roof; cats.append(chair)
	for k in 7:
		var b := TAU * k / 7.0
		var c := Npc.critter(["cat", "cleo", "cat"][k % 3]); _keep(c)
		c.global_position = roof + Vector3(sin(b) * 1.8, 0, cos(b) * 1.8); c.rotation.y = b + PI
		cats.append(c)
	ev.merge({"cats": cats, "roof": roof, "line": .5, "seen": false})
	hud.toast("🐈 Up on the roof: [b]a cat parliament[/b]! They're voting on something very important. [i]miyav = meow[/i]", 6.0)
	Sehir.teach("miyav")
	return true

func _t_catparl(dt: float) -> void:
	var cats: Array = ev["cats"]; var t := float(ev["t"])
	for i in cats.size():
		var c = cats[i]
		if is_instance_valid(c):
			Npc.critter_anim(c, t + i, false)
			var hd := (c as Node).find_child("head", true, false)
			if hd: hd.rotation.y = sin(t * .8 + i) * .3
	ev["line"] = float(ev["line"]) - dt
	if float(ev["line"]) <= 0.0:
		ev["line"] = 2.2
		var c = cats[randi() % cats.size()]
		if is_instance_valid(c): _bubble(c, ["Miyav!", "MİYAV! (Order, order!)", "Mırr...", "Miyav? 🗳", "Hıhı. (Agreed.)"].pick_random() if c != cats[0] else "MİYAV! 🔔 (Order!)", Color("ffe9fb"), 2.0, .9)
	if not bool(ev["seen"]) and (ev["roof"] as Vector3).distance_to(_p()) < 30.0 and t > 3.0: ev["seen"] = true; Shops.xp(20)
	if t > 55.0 or (ev["roof"] as Vector3).distance_to(_p()) > 90.0: _end()

# ================================================================ dev
func _dev_force(id: String) -> void:
	await get_tree().create_timer(1.2).timeout
	for i in 30:                                   # close the opening call / tips like main's --clear
		if Cutscene.busy(): Cutscene.me.end(true)
		hud.skip_say()
		if LevelUp.me: LevelUp.me.close_tip()
		await get_tree().process_frame
		if not Overlay.any(): break
	var shot := ""; var wait := 2.5
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--encshot="): shot = a.substr(10)
		elif a.begins_with("--encwait="): wait = float(a.substr(10))
		elif a.begins_with("--at="):
			var v := a.substr(5).split(",")
			torii.global_position = Vector3(float(v[0]), 1.0, float(v[1])); torii.set("yaw", float(v[2]))
			if v.size() > 3: torii.set("pitch", float(v[3]))
			if torii.has_method("snap_camera"): torii.snap_camera()
			for k in 20: await get_tree().physics_frame
	var ids := id.split(",")
	var home := _p(); var yaw0 = torii.get("yaw")
	for one in ids:                                # --encounter=a,b,c: one after another (a picture each with --encshot)
		for e in get_tree().get_nodes_in_group("enemies"): (e as Node).queue_free()
		torii.global_position = home; torii.set("yaw", yaw0)
		if torii.has_method("snap_camera"): torii.snap_camera()
		for k in 5: await get_tree().physics_frame
		dev_dir = 1.0
		var ok := start(one)
		print("ENC force %s ok=%s at=%s area=%s hour=%.1f" % [one, ok, _p(), area(), _hour()])
		if shot == "": return
		if ok and one == "mishkalure" and ev.get("g") is Node3D:    # 11.0.1: face the waving Mishka for the picture
			var mg: Vector3 = (ev["g"] as Node3D).global_position
			torii.global_position = mg + (_p() - mg).normalized() * 8.0; torii.global_position.y = _gy(torii.global_position.x, torii.global_position.z, mg.y) + .1
			var dv := mg - _p(); torii.set("yaw", atan2(-dv.x, -dv.z))
			if torii.has_method("snap_camera"): torii.snap_camera()
		await get_tree().create_timer(wait).timeout
		if "--encask" in OS.get_cmdline_user_args() and ok and one in ["tourist", "cat", "simit", "bags"]:
			var who: Node3D = ev.get("tour", ev.get("g"))
			torii.global_position = who.global_position + (_p() - who.global_position).normalized() * 2.2
			await get_tree().create_timer(.3).timeout
			if prompt(torii) != "": try_interact(torii)
			await get_tree().create_timer(.6).timeout
		await RenderingServer.frame_post_draw
		var f := shot if ids.size() == 1 else "%s_%s.png" % [shot.get_basename(), one]
		get_viewport().get_texture().get_image().save_png(f)
		print("ENC shot ", f, " her=", _p(), " nodes=", nodes.filter(func(n): return is_instance_valid(n)).map(func(n): return Vector3i((n as Node3D).global_position)))
		hud.skip_say(); hud._pick_choice(-1)
		_end()
	get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)

func _dev_test() -> void:
	await get_tree().create_timer(1.0).timeout
	for i in 30:
		if Cutscene.busy(): Cutscene.me.end(true)
		hud.skip_say(); await get_tree().process_frame
	var spots := {"default": Vector3(-60, 1, -20), "wedding": Vector3(-80, 1, -38), "ghostbus": Vector3(-80, 1, -38)}
	for id in EV:
		var at: Vector3 = spots.get(id, spots["default"])
		torii.global_position = at
		for k in 10: await get_tree().physics_frame
		var ok := start(id)
		var n0 := nodes.size()
		if ok and prompt(torii) == "" and id in ["tourist", "cat", "simit", "bags"]:
			torii.global_position = (ev.get("tour", ev.get("g")) as Node3D).global_position + Vector3(1.5, 0, 0)
			for k in 3: await get_tree().physics_frame
		var pr := prompt(torii) if ok else ""
		if ok and id in ["cat", "simit", "bags"]: _quest_yes(0)
		await get_tree().create_timer(2.0).timeout
		print("ENC %s ok=%s nodes=%d running=%s prompt='%s'" % [id, ok, n0, not ev.is_empty(), pr])
		hud.skip_say(); if hud.has_method("close_choice"): hud.call("close_choice")
		_end()
		await get_tree().process_frame
	for e in get_tree().get_nodes_in_group("enemies"): (e as Node).queue_free()
	print("ENC test done")
	get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
