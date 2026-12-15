# Who lives where, and when they bother her (9.5 "BÖLGE"; before that 7.2's spawnDirector dropped one every 6 s round her).
#   REGIONS   assets/mobs/regions.json: named parts of the map, each with a home / wander / rare table by day and night,
#             and every number used here ("numbers"). Kaan's plain version: godot/MOBS.md. Move a region = edit its shapes.
#   CAMPS     one spot per 40 m square (more in the small regions). A lived-in camp holds a pack of 1-3 that stays home,
#             wanders and only minds her when she comes close (Enemy._see). Killed = back after 3-5 min; never within 25 m
#             of her or in view. Packs help each other, she can always walk away (leash). Streamed: far camps are empty.
#   BUDGET    at most budget() monsters fight her at once (3 by day, 4 at night, +1 per 8 levels); the others stay home.
#             Mission, quest and hunt monsters are never held back, but they count, so the street waits its turn.
#   SURGES    the only ambush: a portal (or at night a rare miniboss) every 6-12 min, warned first, 6 monsters at most in
#             twos, then minutes of calm. Encounters runs it (_s_portal), this clock decides; hush() is the gate both obey.
#   WANTED    a quest / tutor job that counts street monsters gets that kind near her, so it can always be finished.
# Also here: the stinky Cruze (initStinkCar / moveStinkCar / updateStink, STINK_SPOTS).
# Pauses while a menu is open (Overlay.any()), while paused = true (missions/cutscenes), and for a moment after she
# faints. clear_near(pos, r) sweeps the roaming ones away. Check: --regioncheck (scripts/region_check.gd).
class_name Spawner
extends Node

static var me: Spawner

# 7.2 ZB: [x0, x1, z0, z1] per zone
const ZB := {"city": [-520, 152, -424, 332], "cam": [562, 638, -38, 38], "az": [562, 638, 262, 338], "liv": [562, 638, -338, -262]}
const HOME := Vector2(-24, -8)                   # Kaan's place (7.2: no spawns within 20 m)
const SAFE := [[-24, -8, 22.0], [-16, -8, 14.0], [116, 2, 14.0], [60, -52, 14.0], [60, 50, 14.0], [-40, -132, 14.0]]
const STINK_SPOTS := [[-32, 16], [44, -30], [-88, 34], [16, -96], [-157.6, -58], [72, 28], [-30, 110], [-186, 29], [100, -110], [-70, -128]]
const DATA_FILE := "res://assets/mobs/regions.json"
const FIGHT := ["notice", "block", "chase", "windup", "strike", "recover", "flinch", "stagger", "stun", "cwind", "crun", "daze"]
const BUSY_STEPS := ["boss", "kill", "zone", "deliver", "choice", "chase", "escort", "race", "photo", "pick"]

var world: Node3D
var torii: CharacterBody3D
var paused := false
var night := false
var _night_bus := false                          # true once anyone sends Bus "night" (then the clock is ignored)
var enabled := true
var _t := 1.0
var _calm := 0.0                                 # after she faints: nothing new at all
var _desp_t := 1.0
var _clock_t := 0.0
static var J := {}                               # regions.json
static var N := {}                               # its "numbers"
static var R: Array = []                         # its "regions"
var camps: Array = []                            # {p: Vector2, reg: int, rank: 0..1, next: clock, live: bool, mobs: []}
var _now := 0.0
var surge_t := 400.0                             # seconds of free play until the next surge
var warn := -1.0                                 # >= 0: a surge is announced, it opens when this runs out
var surging := false
var calm := 0.0                                  # the quiet after a surge (hush)
var _ev_quiet := 0.0                             # a surge never follows right after something else
var _want_t := 0.0
var safe: Array = []                             # [x, z, r] extra safe spots others add (add_safe)
# the stinky Cruze
var stink: Node3D
var _stink_move := 25.0
var _stink_cd := 0.0
var _stink_told := false

func setup(w: Node3D, p: CharacterBody3D) -> void:
	me = self; world = w; torii = p
	data(); surge_t = randf_range(N["surge_first"][0], N["surge_first"][1])
	safe = SAFE.duplicate(true)
	Bus.on("night", func(d: Dictionary):
		_night_bus = true; _set_night(bool(d.get("on", false))))
	Bus.on("faint", func(_d): _calm = 12.0)
	Bus.on("respawn", func(_d): _calm = maxf(_calm, 8.0))
	_clock_night()
	_init_stink()
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--mobshots="): _dev_g109.call_deferred(x.substr(11))     # dev (10.9): Dr. Oktagonaopus, Mishka Mushka, Sniff -> DIR/*.png
		if x.begins_with("--kekoshots="): _dev_keko.call_deferred(x.substr(12))   # dev (8.10): keko crew shots -> DIR/keko_*.png

func add_safe(at: Vector3, r: float) -> void: safe.append([at.x, at.z, r])

# sweep the roaming ones (and, with every_one, anything that isn't a boss / chest keeper) out of an area
func clear_near(pos: Vector3, r: float, every_one := false) -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		if not (e is Enemy) or e.is_boss() or e.guard: continue
		if not every_one and not e.has_meta("roam"): continue
		var d: Vector3 = e.global_position - pos; d.y = 0
		if d.length() < r:
			if Fx.me: Fx.me.puff(e.global_position + Vector3(0, 1, 0), [Color("b06bff"), Color("8ff2ff")], 6, 1.2, 1.4, .5)
			e.queue_free()

func zone_of(p: Vector3) -> String:
	for z in ZB:
		var B: Array = ZB[z]
		if p.x > B[0] and p.x < B[1] and p.z > B[2] and p.z < B[3]: return z
	return "city"

func _lvl() -> int: return maxi(1, SaveBridge.get_i("lvl", 1))

func _set_night(on: bool) -> void:
	if on == night: return
	night = on
	var hud := Enemy._hud()
	if on and hud: hud.toast("🌙 [b]Gece oldu.[/b] Other monsters come out now, and they are a bit meaner. [i]gece[/i] = night", 6.0)

# nobody owns the day/night Bus event yet: use the computer clock like 7.2's partOfDay (gece < 5:12, ≥ 20:24)
func _clock_night() -> void:
	if _night_bus: return
	var tm := Time.get_datetime_dict_from_system()
	var h: float = float(tm["hour"]) + float(tm["minute"]) / 60.0
	_set_night(h < 5.2 or h >= 20.4)

func _process(dt: float) -> void:
	if not enabled or not is_instance_valid(torii) or Overlay.any(): return
	_clock_t -= dt; _mk_cd -= dt
	if _clock_t <= 0: _clock_t = 30.0; _clock_night()
	_stink_tick(dt)
	_desp_t -= dt
	if _desp_t <= 0: _desp_t = 1.0; _despawn()
	if paused or bool(torii.get("dead")): return
	if _calm > 0: _calm -= dt; return
	_now += dt
	_surge_tick(dt)
	_t -= dt
	if _t > 0: return
	_t = .5
	_camp_tick()
	_want_t -= .5
	if _want_t <= 0: _want_t = 5.0; _want_tick()

# anything far from her goes (bosses and chest keepers stay; mission monsters too — they're not roamers)
func _despawn() -> void:
	var p := torii.global_position
	for e in get_tree().get_nodes_in_group("enemies"):
		if not (e is Enemy) or not e.has_meta("roam") or e.is_boss() or e.guard: continue
		var d: Vector3 = e.global_position - p; d.y = 0
		if d.length() > float(N["gone"]): e.queue_free()

# ---------------------------------------------------------------- regions
static func data() -> void:
	if not J.is_empty(): return
	J = JSON.parse_string(FileAccess.get_file_as_string(DATA_FILE)); N = J["numbers"]; R = J["regions"]

static func _in_shape(s: Array, x: float, z: float) -> bool:
	match str(s[0]):
		"rect": return x >= s[1] and z >= s[2] and x < s[3] and z < s[4]
		"circle": return Vector2(x - s[1], z - s[2]).length() < s[3]
		"block": return absf(x - s[1]) <= 20.0 and absf(z - s[2]) <= 20.0
		"of": return CityMap.region_of(x, z) == s[1]
	return false

# the index of the region at x, z (-1 = nobody's: the sea)
static func region_at(x: float, z: float) -> int:
	data()
	for i in R.size():
		for s in R[i]["shapes"]: if _in_shape(s, x, z): return i
	return -1

static func from_level(kind: String, nt: bool) -> int:
	data()
	var f := int(J["from_level"].get(kind, 1))
	return mini(f, int(J["from_level_night"].get(kind, f))) if nt else f

static func _table(reg: int, nt: bool) -> Dictionary:
	var D: Dictionary = R[reg]
	return D["night"] if nt and D.has("night") else D["day"]

# 10.9 one throw of the dice: [kind, tier]. The tier first (numbers.tiers: normal / elite / super / rare), then a kind
# of that tier she is ready for, every one the same chance. A tier with nobody ready gives its share to normal.
const TIERS := ["normal", "elite", "super", "rare"]
static func _ready_in(T: Dictionary, b: String, L: int, nt: bool, no: Array) -> Array:
	return (T.get(b, []) as Array).filter(func(k): return L >= from_level(k, nt) and not (k in no))

# the shares this region really gives at level L ({tier: %}), and who is in each
static func shares(reg: int, L: int, nt: bool, no := []) -> Dictionary:
	data()
	var T := _table(reg, nt); var tw: Dictionary = N["tiers"]
	var ls := {"normal": _ready_in(T, "normal", L, nt, no), "super": _ready_in(T, "super", L, nt, no), "rare": _ready_in(T, "rare", L, nt, no)}
	ls["elite"] = ls["normal"]
	var w := {}; var lost := 0.0
	for b in TIERS:
		if (ls[b] as Array).is_empty(): w[b] = 0.0; lost += float(tw[b])
		else: w[b] = float(tw[b])
	if not (ls["normal"] as Array).is_empty(): w["normal"] += lost
	return {"w": w, "ls": ls}

static func roll(reg: int, L: int, nt: bool, no := []) -> Array:
	var S := shares(reg, L, nt, no); var w: Dictionary = S["w"]
	var tot := 0.0
	for b in TIERS: tot += float(w[b])
	if tot <= 0.0: return ["imp", "normal"]
	var r := randf() * tot
	for b in TIERS:
		r -= float(w[b])
		if r <= 0.0 and not (S["ls"][b] as Array).is_empty(): return [(S["ls"][b] as Array).pick_random(), b]
	for b in TIERS: if not (S["ls"][b] as Array).is_empty(): return [(S["ls"][b] as Array).pick_random(), b]
	return ["imp", "normal"]

static func minis() -> Array:
	Enemy._load_data()
	return Enemy.DATA.keys().filter(func(k): return bool((Enemy.DATA[k] as Dictionary).get("mini", false)))

# ---------------------------------------------------------------- camps
func _make_camps() -> void:
	const OK := [CityMap.SIDEWALK, CityMap.PARK, CityMap.PLAZA, CityMap.SAND, CityMap.APRON, CityMap.GRASS, CityMap.BANK, CityMap.OTHER]
	var w = torii.get("water")
	for zn in ZB:
		var B: Array = ZB[zn]
		for cx in range(int(floor(B[0] / 40.0)), int(ceil(B[1] / 40.0))):
			for cz in range(int(floor(B[2] / 40.0)), int(ceil(B[3] / 40.0))):
				var rng := CityMap.rng(cx, cz, "camp"); var n := 0
				for k in 24:
					var x := (cx + .5) * 40.0 + rng.randf_range(-17, 17); var z := (cz + .5) * 40.0 + rng.randf_range(-17, 17)
					if x < B[0] + 4 or x > B[1] - 4 or z < B[2] + 4 or z > B[3] - 4: continue
					if not (CityMap.surface(x, z) in OK) or (w is Array and _in_water(w, x, z)) or _is_safe(x, z): continue
					var reg := region_at(x, z)
					if reg < 0: continue
					camps.append({"p": Vector2(x, z), "reg": reg, "rank": rng.randf(), "next": 0.0, "live": false, "mobs": []})
					n += 1
					if n >= int(R[reg].get("per", 1)): break

func reset_camps() -> void:                      # dev check
	for c in camps: c["live"] = false; c["next"] = 0.0; c["mobs"] = []

func _is_safe(x: float, z: float) -> bool:
	if Vector2(x, z).distance_to(HOME) < 20.0: return true
	for s in safe: if Vector2(x - float(s[0]), z - float(s[1])).length() < float(s[2]): return true
	return false

func cap() -> int: return int(N["cap"]) + (int(N["cap_night"]) if night else 0)

func _camp_tick() -> void:
	if camps.is_empty(): _make_camps()
	var p := Vector2(torii.global_position.x, torii.global_position.z)
	var todo := []
	for c in camps:
		var d: float = p.distance_to(c["p"])
		if c["live"]:
			c["mobs"] = (c["mobs"] as Array).filter(func(e): return is_instance_valid(e) and e.is_alive() and not e.is_queued_for_deletion())
			if not (c["mobs"] as Array).is_empty(): continue
			c["live"] = false                                  # killed = minutes; she only went away = they're home again soon
			c["next"] = _now + (20.0 if d > float(N["gone"]) - 25.0 else randf_range(N["respawn"][0], N["respawn"][1]))
		elif d < float(N["spawn_max"]) and d > (60.0 if calm > 0 else float(N["spawn_min"])) and _now >= float(c["next"]) \
			and float(c["rank"]) < float(R[c["reg"]]["camps"][1 if night else 0]): todo.append([d, c])
	if todo.is_empty(): return
	todo.sort_custom(func(a, b): return a[0] < b[0])
	var alive := get_tree().get_nodes_in_group("enemies").size()
	for q in todo:
		if alive >= cap(): return
		var c: Dictionary = q[1]
		var at := _ground_at(c["p"].x, c["p"].y)
		if at == Vector3.INF: c["next"] = _now + 60.0; continue
		if _in_view(at): continue
		var mobs := _pack(int(c["reg"]), at, cap() - alive)
		for e in mobs: e.set_meta("camp", true)
		c["mobs"] = mobs; c["live"] = true
		alive += mobs.size()

const MISHKA_GAP := 240.0
var _mk_cd := 0.0
# a pack of the region's own (or of one kind) at a spot
func _pack(reg: int, at: Vector3, room: int, only := "") -> Array:
	var L := _lvl()
	var story := (Missions.me != null and Missions.me.step >= 0) or (Quests.me != null and not Quests.me.qa.is_empty())
	var no: Array = minis() if _mini_alive() or story else []
	var k := [only, "wanted"] if only != "" else roll(reg, L, night, no)   # 10.9: no miniboss camps in the middle of a mission or quest
	if only == "" and k[0] == "mishka":            # 11.0.1: one Mishka gang every MISHKA_GAP s at most (they were in every other street)
		if _mk_cd > 0.0: k = roll(reg, L, night, no + ["mishka"])
		else: _mk_cd = MISHKA_GAP
	var kind: String = k[0]
	var tot := 0.0; for x in N["pack"]: tot += float(x[1])
	var r := randf() * tot; var n := 1
	for x in N["pack"]:
		r -= float(x[1])
		if r <= 0.0: n = int(x[0]); break
	if kind in ["keko", "cat"]: n = maxi(2, n)
	if kind == "mishka": n = randi_range(3, 4)                  # 10.9: they come in a gang, one of them dressed up as a present
	n = clampi(mini(n, int(J["pack_max"].get(kind, 3))), 1, maxi(1, room))
	var gate = SaveBridge.data.get("gate")
	var owed := gate is Dictionary and int(gate.get("eleft", 0)) > 0
	var elite_ch := .28 if owed else 0.0                     # 10.9: otherwise the tier throw decides (elite = a gold named leader)
	if k[1] == "elite": elite_ch = 1.0
	if _is_mini(kind): elite_ch = 0.0
	_crew_n += 1
	var out := []; var a0 := randf() * TAU
	for i in n:
		var a := a0 + TAU * i / float(n)
		var boss := i == 0 and randf() < elite_ch             # the pack's leader now and then: big, gold, a name, better loot
		var o := {"roam": true, "night": night, "camp": true, "squat": kind == "keko", "xpm": N["xp"], "liram": N["lira"]}
		if boss: o["name"] = J["named"].get(kind, "")
		var e := Enemy.spawn(world, kind, at + (Vector3(sin(a), 0, cos(a)) * (1.15 if kind == "keko" else 1.6) if n > 1 else Vector3.ZERO), torii, boss, o)
		e.set_meta("crew", _crew_n); e.set_meta("reg", R[reg]["id"] if reg >= 0 else ""); e.set_meta("band", k[1])
		e.rotation.y = a + PI
		if kind == "mishka": e.mishka_hide(i == 0)            # 10.9: hidden round a fake present
		out.append(e)
	return out

func _ground_at(x: float, z: float) -> Vector3:
	var y0 := CityMap.terrain_y(x, z)
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, y0 + 30.0, z), Vector3(x, y0 - 10.0, z)); q.collision_mask = 1
	var h := world.get_world_3d().direct_space_state.intersect_ray(q)
	if h.is_empty() or h["position"].y > y0 + 2.0 or (h["normal"] as Vector3).y < .7: return Vector3.INF      # a roof, a wall top
	return h["position"] + Vector3(0, .1, 0)

# could she see something pop up there? (past 80 m it's a few pixels in the haze)
func _in_view(at: Vector3) -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null: return false
	var h := at + Vector3(0, 1.2, 0)
	if cam.global_position.distance_to(h) > 80.0 or not cam.is_position_in_frustum(h): return false
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, h); q.collision_mask = 1
	return world.get_world_3d().direct_space_state.intersect_ray(q).is_empty()

# ---------------------------------------------------------------- the budget: how many may fight her at once
func budget() -> int:
	return mini(int(N["attack_max"]), int(N["attack_night" if night else "attack_day"]) + int(_lvl() / float(N["attack_per_levels"])))

func engaged() -> int:
	var n := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Enemy and e.noticed and e.state in FIGHT: n += 1
	return n

# may one more street monster start on her? (mission / quest / hunt monsters never ask)
static func slot() -> bool: return me == null or not is_instance_valid(me) or me.engaged() < me.budget()

# ---------------------------------------------------------------- surges, and the calm everybody shares
# Encounters (and any ambush) start nothing while this is true
func hush() -> bool: return enabled and (calm > 0 or warn >= 0.0 or surging)

func after_event() -> void: _ev_quiet = maxf(_ev_quiet, float(N["calm_after_event"]))

# something else has her attention
func _busy() -> bool:
	if Cutscene.busy() or QuizUI.open or torii.global_position.x > 400.0: return true
	if Encounters.me == null or not Encounters.me.ev.is_empty(): return true
	if Quests.me and not Quests.me.qa.is_empty(): return true
	if Missions.me and Missions.me.step >= 0 and str(Missions.me._st().get("t", "")) in BUSY_STEPS: return true
	return false

func _surge_tick(dt: float) -> void:
	if surging: return
	if calm > 0: calm -= dt
	surge_t -= dt; _ev_quiet -= dt
	if _busy():
		_ev_quiet = maxf(_ev_quiet, 45.0)
		if warn >= 0.0: warn = -1.0; surge_t = 60.0          # a call came in: not now
		return
	if warn >= 0.0:
		warn -= dt
		if warn < 0.0: _surge_open()
		return
	if surge_t > 0 or calm > 0 or _ev_quiet > 0 or engaged() > 0: return
	warn = float(N["surge_warn"])
	var hud := Enemy._hud()
	if hud: hud.banner("🌀 Bir şey geliyor...\n[font_size=18]Something is coming. Get ready! (Hazır ol!)[/font_size]", 3.5)
	Enemy.sfx("rev", torii.global_position)

func _surge_open() -> void:
	surging = true
	var id := "portal"
	if night and _lvl() >= from_level("lory", true) and randf() < float(N["boss_surge"]): id = "nightboss"
	if not Encounters.me.start(id) and (id == "portal" or not Encounters.me.start("portal")):
		surging = false; surge_t = 30.0; return               # no open spot here: try a bit later
	Bus.emit_ev("surge", {"id": Encounters.me.ev.get("id", "")})

# Encounters tells us the portal / prowler is over
func surge_over() -> void:
	surging = false
	calm = randf_range(N["calm_after_surge"][0], N["calm_after_surge"][1])
	surge_t = randf_range(N["surge_gap"][0], N["surge_gap"][1])

# ---------------------------------------------------------------- a job that counts street monsters
# the kind a quest step / a tutor's job is counting now: "" = any, null = none
func _wanted():
	if Quests.me and not Quests.me.qa.is_empty():
		var st: Dictionary = Quests.me.cur_step()
		if st.get("t") == "kill": return str(st["mob"]) if st.get("mob") != null else ""
	if Tutors.me and not Tutors.me.side.is_empty() and Tutors.me.side.get("kind") == "kill" and not Tutors.me.side.get("ready", false):
		return str(Tutors.me.side["mob"]) if Tutors.me.side.get("mob") != null else ""
	return null

func _want_tick() -> void:
	var w = _wanted()
	if w == null or engaged() >= budget(): return
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Enemy and (w == "" or e.type == w) and e.global_position.distance_to(torii.global_position) < 60.0: return
	var zn := zone_of(torii.global_position)
	for i in 6:
		var at := _spot(zn)
		if at == Vector3.INF or _in_view(at): continue
		_pack(maxi(0, region_at(at.x, at.z)), at, 2, w); return

static var _crew_n := 0
func keko_crew(at: Vector3, n: int, elite_ch := 0.0) -> Array:
	_crew_n += 1
	var out := []
	var a0 := randf() * TAU
	for i in n:
		var a := a0 + TAU * i / float(n)
		var p := at + Vector3(sin(a) * 1.15, 0, cos(a) * 1.15)
		var e := Enemy.spawn(world, "keko", p, torii, randf() < elite_ch * .5, {"roam": true, "night": night, "squat": true, "camp": true})
		e.set_meta("crew", _crew_n); e.rotation.y = a + PI         # facing the middle
		out.append(e)
	return out

func _is_mini(kind: String) -> bool:
	Enemy._load_data()
	return bool((Enemy.DATA.get(kind, {}) as Dictionary).get("mini", false))

func _mini_alive() -> bool:
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Enemy and e.flags.has("mini"): return true
	return false

# 7.2: each rare one lives in its part of the city. force = pick the nearest fit when she's elsewhere
func _mini_for(p: Vector3, force := false) -> String:
	if p.x > 84: return "lory"
	if p.x < -70 and p.z < -40: return "vergi"
	if p.x > -45 and p.x < 10 and p.z > -40 and p.z < 25: return "kapici"
	if not force: return ""
	return ["lory", "vergi", "kapici"].pick_random()

# a spot 30-55 m out, inside the zone, not at home / a checkpoint, on open ground (not a roof, not water)
func _spot(zone: String) -> Vector3:
	var B: Array = ZB[zone]
	var p := torii.global_position
	for tries in 4:
		var a := randf() * TAU; var dd := randf_range(30.0, 55.0)
		var x := clampf(p.x + sin(a) * dd, B[0] + 4, B[1] - 4)
		var z := clampf(p.z + cos(a) * dd, B[2] + 4, B[3] - 4)
		if zone == "city":
			if Vector2(x, z).distance_to(HOME) < 20.0: continue
			if x > 100 and randf() < .55: continue                    # 7.2: the beach is quieter
		var bad := false
		for s in safe:
			if Vector2(x - float(s[0]), z - float(s[1])).length() < float(s[2]): bad = true; break
		if bad: continue
		var q := PhysicsRayQueryParameters3D.create(Vector3(x, p.y + 30.0, z), Vector3(x, p.y - 30.0, z)); q.collision_mask = 1
		var h := world.get_world_3d().direct_space_state.intersect_ray(q)
		if h.is_empty(): continue
		var y: float = h["position"].y
		if y > p.y + 4.5 or y < p.y - 8.0: continue                   # roofs and drops
		if (h["normal"] as Vector3).y < .7: continue
		var w = torii.get("water")
		if w is Array and _in_water(w, x, z): continue
		return Vector3(x, y + .1, z)
	return Vector3.INF

func _in_water(rects: Array, x: float, z: float) -> bool:
	for r in rects:
		if r is Array and r.size() >= 4 and x > float(r[0]) and x < float(r[1]) and z > float(r[2]) and z < float(r[3]): return true
	return false

# dev check (--regioncheck): every kind turns up, every region's tiers come out right, the gossip is true
func check_rolls() -> int:
	var bad := spawncheck()
	for H in Review.HINTS:
		var ok := false
		for D in R:
			if D["id"] != H[2]: continue
			for nt in ["day", "night"]: for b in ["normal", "super", "rare"]: if D.has(nt) and (D[nt][b] as Array).has(H[3]): ok = true
		if not ok: bad += 1; print("REGION bad: a hint that isn't true: ", H)
	return bad

# 10.9 --spawncheck: 4000 throws a region by day and 4000 by night, at level 20 (everybody unlocked) and at
# level 5. Prints the count per monster and per tier. bad = a kind that never turns up, or a tier off its share
static func spawncheck() -> int:
	data()
	var bad := 0; var all := {}; var tw: Dictionary = N["tiers"]
	print("SPAWNCHECK tiers: normal %d%% · elite %d%% · super %d%% · rare %d%%" % [tw["normal"], tw["elite"], tw["super"], tw["rare"]])
	for L in [20, 5]:
		var seen := {}
		for i in R.size():
			for nt in [false, true]:
				if nt and not R[i].has("night"): continue
				var S := shares(i, L, nt); var w: Dictionary = S["w"]; var tot := 0.0
				for b in TIERS: tot += float(w[b])
				var kc := {}; var tc := {"normal": 0, "elite": 0, "super": 0, "rare": 0}
				for n in 4000:
					var x := roll(i, L, nt); kc[x[0]] = int(kc.get(x[0], 0)) + 1; tc[x[1]] += 1; seen[x[0]] = true
				var parts := []
				for b in TIERS:
					var want := 100.0 * float(w[b]) / tot; var got: float = float(tc[b]) / 40.0
					parts.append("%s %.1f%% (want %.1f)" % [b, got, want])
					if absf(got - want) > maxf(1.5, want * .25): bad += 1; print("SPAWNCHECK bad: %s %s lv%d %s %.1f%% want %.1f%%" % [R[i]["id"], "night" if nt else "day", L, b, got, want])
				var ks := kc.keys(); ks.sort_custom(func(a, b): return kc[a] > kc[b])
				print("SPAWNCHECK lv%-2d %-8s %-5s | %s | %s" % [L, R[i]["id"], "night" if nt else "day", " · ".join(parts), " ".join(ks.map(func(k): return "%s:%d" % [k, kc[k]]))])
				# normal kinds share the same chance (within a few %)
				var nl: Array = S["ls"]["normal"]
				for k in nl:
					var c := int(kc.get(k, 0))
					if L == 20 and c < 4000 * (float(w["normal"]) + float(w["elite"])) / tot / nl.size() * .8: bad += 1; print("SPAWNCHECK bad: %s normal %s only %d" % [R[i]["id"], k, c])
		var missing := []
		for k in J["from_level"]: if not seen.has(k): missing.append(k)
		for k in seen: all[k] = true
		print("SPAWNCHECK lv%d: %d kinds turn up%s" % [L, seen.size(), (" · not yet at this level: " + ", ".join(missing)) if missing else " · every kind"])
		if L == 20 and missing: bad += missing.size()
	var G := guide(); print("SPAWNCHECK guide page: %d lines · %s" % [(G["l"] as Array).size(), (G["l"] as Array)[5]])
	print("SPAWNCHECK done bad=%d" % bad)
	return bad

# 10.9 the guide's 👹 MONSTERS page: region -> who lives there, tier %
static func guide() -> Dictionary:
	data(); Enemy._load_data()
	var tw: Dictionary = N["tiers"]
	var nm := func(k): return str((Enemy.DATA.get(k, {}) as Dictionary).get("name", k))
	var l := ["Every monster has a home. When a pack shows up, the dice pick a tier first: [b]normal %d%%[/b] (one of that area's normal monsters, all with the same chance) · [b]👑 elite %d%%[/b] (the same, but led by a big gold one with a name) · [b]💀 super %d%%[/b] (that area's miniboss) · [b]💎 rare %d%%[/b] (a monster that doesn't belong there)." % [tw["normal"], tw["elite"], tw["super"], tw["rare"]],
		"Some only come out once you're strong enough, and some only at night 🌙."]
	for D in R:
		var row := "[b]📍 %s[/b]: " % D["name"]
		var day: Dictionary = D["day"]
		row += " · ".join((day["normal"] as Array).map(nm))
		if D.has("night"): row += " · 🌙 " + " · ".join((D["night"]["normal"] as Array).map(nm))
		var sp := {}; var rr := {}
		for nt in ["day", "night"]:
			if not D.has(nt): continue
			for k in D[nt]["super"]: sp[k] = true
			for k in D[nt]["rare"]: rr[k] = true
		if sp: row += " · 💀 " + " · ".join(sp.keys().map(nm))
		if rr: row += " · 💎 " + " · ".join(rr.keys().map(nm))
		l.append(row)
	return {"id": "mobs", "ic": "👹", "n": "Monsters", "t": "CANAVARLAR · WHERE MONSTERS LIVE", "l": l}

# ---------------------------------------------------------------- HAZ-01: the stinky Cruze
func _init_stink() -> void:
	var path := "res://assets/mobs/cruze.glb"
	if not ResourceLoader.exists(path): return
	stink = (load(path) as PackedScene).instantiate(); Tint.apply(stink)
	stink.name = "StinkCruze"; world.add_child(stink)
	stink.position = Vector3(-32, 0, 16); _stink_move = .5     # placed for real once the world has physics

func _place_stink(s: Array) -> void:
	var x := float(s[0]); var z := float(s[1])
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, 60, z), Vector3(x, -30, z)); q.collision_mask = 1
	var h := world.get_world_3d().direct_space_state.intersect_ray(q)
	stink.position = Vector3(x, h["position"].y if h else 0.0, z); stink.rotation.y = randf() * TAU

func _stink_tick(dt: float) -> void:
	if not stink or not is_instance_valid(stink): return
	var city := zone_of(torii.global_position) == "city"
	stink.visible = city
	if not city: return
	_stink_move -= dt
	if _stink_move <= 0:
		_stink_move = randf_range(45, 80); _place_stink(STINK_SPOTS.pick_random())
	if Fx.me and randf() < dt * 3:
		Fx.me.puff(stink.global_position + Vector3(randf_range(-1.5, 1.5), 1, randf_range(-2, 2)), [Color("7a8a3a"), Color("9aa84e")], 1, .5, 1.1, 2.2, .6)
	_stink_cd -= dt
	var d := stink.global_position - torii.global_position; d.y = 0
	if d.length() < 8.0 and _stink_cd <= 0 and not bool(torii.get("dead")):
		_stink_cd = 2.0
		var shield: bool = torii.has_method("has_status") and bool(torii.call("has_status", "shield"))
		if shield:                                    # 7.2: the shield only takes the edge off (2 instead of 6)
			torii.set("hp", maxi(1, int(torii.get("hp")) - 2)); torii.emit_signal("hp_changed", torii.get("hp"), torii.get("max_hp"))
		else: torii.call("take_hit", 6, stink.global_position, "stink")
		Enemy.sfx("stink", torii.global_position)
		if Fx.me: Fx.me.flash_screen(Color("9aa84e"), .3, .6)
		var hud := Enemy._hud()
		if hud and not _stink_told:
			_stink_told = true
			hud.toast("🤢 [b]THAT SMELL![/b] Your car has not been washed since 2017 · Turkish: [i]koku[/i] = smell", 6.0, true)
		if Lessons.me: Lessons.me.teach("koku")

# ---------------------------------------------------------------- dev (8.10): --kekoshots=DIR [--at=x,z,yaw]
# a crew squatting at dusk (free camera), a close-up, one talking trash (game camera), a fight (a whip wind-up)
func _dev_keko(dir: String) -> void:
	enabled = false
	await get_tree().create_timer(4.0).timeout
	var hs := get_tree().root.find_children("*", "Hud", true, false)
	if hs.size(): await get_parent().call("_dev_clear", hs[0])
	for e in get_tree().get_nodes_in_group("enemies"): e.queue_free()
	if SkyCycle.me: SkyCycle.me._pin_h = 19.2
	var p := torii.global_position; var yaw: float = torii.get("yaw")
	var fw := Vector3(-sin(yaw), 0, -cos(yaw))
	var at := p + fw * 30.0
	torii.global_position = p - fw * 6.0                      # far enough that they stay squatting
	var crew := keko_crew(at, 3)
	for e in crew: e.dmg = 0
	var cam := Camera3D.new(); cam.fov = 55.0; world.add_child(cam)
	var side := Vector3(fw.z, 0, -fw.x)
	var layers := get_tree().root.find_children("*", "CanvasLayer", true, false)
	var shots := [["squat", at - fw * 5.5 + side * 2.0 + Vector3(0, 1.9, 0), at + Vector3(0, .6, 0), 19.2],
		["close", crew[0].global_position + Vector3(sin(crew[0].rotation.y), 0, cos(crew[0].rotation.y)) * 2.0 + Vector3(0, 1.0, 0), crew[0].global_position + Vector3(0, .7, 0), 13.0]]
	for v in shots:
		if SkyCycle.me: SkyCycle.me._pin_h = float(v[3])
		cam.global_position = v[1]; cam.look_at(v[2]); cam.make_current()
		for n in layers: (n as CanvasLayer).visible = false
		for _i in 50: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(dir.path_join("keko_%s.png" % v[0]))
		print("KEKOSHOT ", v[0], " states ", crew.map(func(e): return e.state))
	# standing close-up (day) of one in his fighting pose
	crew[1].state = "recover"; crew[1].st_t = 99.0; crew[1].st_len = 99.0; crew[1].global_position += Vector3(sin(crew[1].rotation.y), 0, cos(crew[1].rotation.y)) * -1.2
	cam.global_position = crew[1].global_position + Vector3(sin(crew[1].rotation.y + .5), 0, cos(crew[1].rotation.y + .5)) * -2.4 + Vector3(0, 1.5, 0)
	cam.look_at(crew[1].global_position + Vector3(0, 1.1, 0))
	for _i in 30: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(dir.path_join("keko_stand.png"))
	print("KEKOSHOT stand")
	cam.queue_free()
	for n in layers: (n as CanvasLayer).visible = true
	if SkyCycle.me: SkyCycle.me._pin_h = 19.2
	crew[1].state = "squat"
	# walk her up: they wake, block and talk (the game's own camera)
	torii.global_position = at - fw * 7.0; torii.set("yaw", yaw); torii.call("snap_camera")
	for _i in 100: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(dir.path_join("keko_talk.png"))
	print("KEKOSHOT talk states ", crew.map(func(e): return e.state), " called ", crew[0]._called)
	# the fight: she hits one (the crew joins), one winds up the tespih whip
	crew[0].hit(1.0, fw)
	for _i in 40: await get_tree().process_frame
	crew[1]._start_attack("whip")
	for _i in 18: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(dir.path_join("keko_fight.png"))
	print("KEKOSHOT fight states ", crew.map(func(e): return e.state), " kekos ", get_tree().get_nodes_in_group("enemies").filter(func(e): return e.type == "keko").size())
	get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)

# ---------------------------------------------------------------- dev (10.9): --mobshots=DIR
func _snap(dir: String, n: String, frames := 40) -> void:
	for _i in frames:
		await get_tree().process_frame
		for o in Overlay._open.keys(): Overlay.close(o)
	get_viewport().get_texture().get_image().save_png(dir.path_join(n + ".png")); print("MOBSHOT ", n)

func _dev_g109(dir: String) -> void:
	enabled = false
	await get_tree().create_timer(4.0).timeout
	var hs := get_tree().root.find_children("*", "Hud", true, false)
	if hs.size(): await get_parent().call("_dev_clear", hs[0])
	for e in get_tree().get_nodes_in_group("enemies"): e.queue_free()
	if SkyCycle.me: SkyCycle.me._pin_h = 13.0
	var tp = SaveBridge.data.get("tips"); if not (tp is Dictionary): tp = {}
	for k in ["mishka", "okto", "sniff", "tiers"]: tp[k] = true
	SaveBridge.data["tips"] = tp
	var gd := _ground_at(-62.0, 4.0)
	if gd != Vector3.INF: torii.global_position = gd + Vector3.UP * .1
	var p := torii.global_position; var yaw: float = torii.get("yaw")
	var fw := Vector3(-sin(yaw), 0, -cos(yaw)); var side := Vector3(fw.z, 0, -fw.x)
	var layers := get_tree().root.find_children("*", "CanvasLayer", true, false)
	var cam := Camera3D.new(); cam.fov = 55.0; world.add_child(cam)
	# 1. the doctor, close, mid tentacle sweep
	var at := p + fw * 10.0
	var o := Enemy.spawn(world, "okto", at, torii, false, {"lv": 8}); o.dmg = 0; o.camp = false
	o.rotation.y = atan2(-fw.x, -fw.z)
	for n in layers: (n as CanvasLayer).visible = false
	cam.global_position = at - fw * 7.5 + side * 1.0 + Vector3(0, 2.4, 0); cam.look_at(at + Vector3(0, 2.0, 0)); cam.make_current()
	o.state = "recover"; o.st_t = 99.0; o.st_len = 99.0
	await _snap(dir, "okto_idle")
	o._start_attack("tent"); o.st_t = 99.0; o.st_len = 99.0
	await _snap(dir, "okto_windup", 12)
	o.queue_free()
	# 2. the mishka gang: the fake present, then the surprise
	var crew := _pack(region_at(at.x, at.z), at, 4, "mishka")
	for e in crew: e.dmg = 0
	cam.global_position = at - fw * 4.0 + side * 1.2 + Vector3(0, 1.4, 0); cam.look_at(at + Vector3(0, .4, 0))
	await _snap(dir, "mishka_lure")
	crew[0]._mishka_pop()
	for e in crew: e.state = "recover"; e.st_t = 99.0; e.st_len = 99.0; e.rotation.y = atan2(-fw.x, -fw.z)
	await _snap(dir, "mishka_pop", 25)
	for e in crew: e.queue_free()
	cam.queue_free()
	for n in layers: (n as CanvasLayer).visible = true
	# 3. Sniff, mid-pull, with the game's own camera
	var ring := []
	for i in 6:
		var a := TAU * i / 6.0
		var e := Enemy.spawn(world, ["imp", "zombie", "mishka"][i % 3], p + Vector3(sin(a), 0, cos(a)) * 8.5, torii, false, {"lv": 3})
		e.dmg = 0; e.hp = 9999; e.max_hp = 9999; ring.append(e)
	torii.set("mana", 999.0); torii.call("snap_camera")
	for _i in 20: await get_tree().process_frame
	for o2 in Overlay._open.keys(): Overlay.close(o2)
	Skills.me.cds[2] = 0.0; Skills.me.use(2)
	print("MOBSHOT sniff overlay ", Overlay.any(), " cd ", Skills.me.cds[2])
	await _snap(dir, "sniff_pull", 22)
	await _snap(dir, "sniff_push", 26)
	await get_tree().create_timer(1.2).timeout
	print("MOBSHOT sniff dists after the push ", ring.map(func(e): return snappedf(e.global_position.distance_to(torii.global_position), .1)))
	get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
