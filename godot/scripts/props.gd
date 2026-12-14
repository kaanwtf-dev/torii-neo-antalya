# Props (8.3, part of the CITY KIT, see godot/CITY_KIT.md): the streaming manager for every small thing in the city.
# The world is cut into 40 m cells (one downtown block each). Every registered KIND has a generator that says, for one
# cell and always the same way, where its things go. Props plans the cells around Torii a little every frame (never a
# hitch), shows each kind inside its own draw distance as ONE MultiMesh per cell, and frees cells she left behind.
#
#   Props.register("hydrant", {
#       "build": func(): return mesh,                  # a Mesh, or an Array of Meshes (variants; placement "v" picks)
#       "place": func(rect, rng, cell): return [...],  # placements for the cell `rect` (Rect2, x / z); rng = the same
#                                                      # numbers every launch. A placement = Props.at(pos, yaw, v, scale)
#                                                      # or any CityMap slot (it has pos + yaw already). Every thing
#                                                      # must come from exactly ONE cell: ask the CityMap slot helpers
#                                                      # with `rect` (each slot belongs to one cell), then shift freely
#                                                      # p["read"] = [id, text]: readable once kept (TURKCE.md)
#       "r": .35,            # its footprint radius (m): keep-clear spots, the real city and other props are avoided
#       "dist": 90.0,        # drawn within this many metres (scaled by VIEW and GRAFİK)
#       "density": 1.0,      # 0..1 share that is kept, or [FAR, MID, NEAR] by the VIEW setting (default [1, .75, .5])
#       "collider": {"cyl": Vector2(.3, .9)} | {"box": Vector3(w, h, d)},   # only for things big enough to matter;
#                                                      # never placed in a car lane / on the walkers' line ("block": true = anyway)
#       "spawn": func(p): return Node3D,               # interactive: a real node per placement INSTEAD of a MultiMesh
#       "use": func(node, torii): ..., "use_r": 2.0,   # E on the nearest such node
#       "prompt": "E · ...",                           # a floating word over the nearest one she can use
#       "night": "" | "only" | "off",                  # shown only after dark / only by day (glow: Kit's "night" layer);
#                                                      # a hidden one's colliders are switched off too
#       "clear": true, "free": true, "overlap": true,  # switch a check off (decals: all three false via "decal": true)
#       "free_r": .3, "free_h": 1.4,                   # the box tested against the real city (default r wide, 1.4 m tall;
#                                                      # with a "lift" it starts at the lift and is free_h tall)
#       "free_off": .3,                                # move that box this far out along the prop's front (+z after yaw):
#                                                      # flush wall props test the space in front of the wall
#       "ground": "ray" | "terrain" | a number,        # where y comes from (default a ray onto the city)
#       "lift": 0.0,                                   # added to y (decals: Props.DECAL_Y)
#       "regions": ["downtown", "park"],               # only cells that touch one of these (skips the rest fast)
#   })
#
# Kinds live one file each in res://scripts/kinds/<name>.gd (a `static func register()` that calls Props.register),
# listed by name in KINDS below (one line per file: the update pack overlays the app's files and never deletes one, so
# a list that ships with each pack is the only way a removed file stays gone). Far kinds are planned first (a cell is
# planned only as far as the kinds that reach it), then by file order: earlier kinds get first pick of a spot.
# Dev flags: --props=off | --props=id,id (only these), --propsinfo (PROPS stats line), --kitdemo (kinds/zz_kit_demo),
# and with --aerial=... every cell under the tiles is built at once so the map shows them.
class_name Props
extends Node

static var me: Props
static var kinds := {}                 # id -> the dictionary given to register (+ private fields)
static var order: Array = []           # ids, first registered first
static var detail := 1.0               # the detail-density hook: every kind's density is multiplied by this (0..1)
const CELL := 40.0
const DECAL_Y := .035                  # how far a ground decal floats over the surface
const PROP_LAYER := 32                 # physics layer 6: prop colliders. She collides with it; monsters (mask 1) don't
# 8.4: whole-building props (41_ houses, 42_ brick) use "layer": 96 = 32 + 64 so the camera ray (NOT_PROPS) sees them
const NOT_PROPS := 0xFFFFFFFF ^ PROP_LAYER     # a ray mask that ignores prop colliders (cars', walkers', drops' ground rays)
const KINDS_DIR := "res://scripts/kinds"
# every kinds file, by name (no .gd), in file order. ADD YOUR LINE HERE (one per builder); a file not listed is ignored.
const KINDS := [
	"30_signs_lights",                    # 8.3 integration: first pick goes by this order, so the traffic lights, road
	"30_signs_road",                      # signs and shopfronts claim their spots before bins, bags and furniture
	"40_shops",
	"53_yesiltepe",                       # 10.2: the suburb cottages claim their gardens before the bushes do
	"00_kit_examples",
	"10_vehicles",
	"20_furniture",
	"20_furniture_small",
	"30_signs_marks",
	"40_dressing",
	"40_roofs",
	"40_upper",
	"40_walls",
	"41_victorian",
	"42_brick",
	"45_surfaces",
	"46_grit",
	"50_nature_beach",
	"50_nature_park",
	"50_nature_river",
	"50_nature_trees",
	"52_midtown_trees",
	"54_temiz",                           # 10.3: the bare lot, the grey plazas, the suburb sidewalks (after the rest: it only fills gaps)
	"55_coast",
	"60_life_animals",
	"60_life_people",
	"62_bustle",
	"70_atmosphere",
	"zz_kit_demo",
]
const BUDGET_US := 1500                # at most this long per frame on planning / building
const BURST_US := 12000                # ... while nobody is looking: the screen is covered (menu, cutscene, a fade)
const JUMP_US := 4000                  # ... for .6 s after she jumped far (checkpoint, travel) with the screen showing
const REACH := CELL * .5               # a placement may sit this far outside its cell (a slot shifted across a street's middle)
const VIEW_K := [1.0, .85, .7]         # draw distance by VIEW (FAR / MID / NEAR)
const GFX_K := [1.0, 1.2, 1.4]         # ... and by GRAFİK (PS1 / SHARP / SMOOTH: more pixels show small things further)
const DENSITY_K := [1.0, .75, .5]      # default density by VIEW (the governor steps VIEW down on a slow Mac)
# Static kinds are BATCHED: every placement of every static kind in a cell is baked into ONE mesh per distance band (one
# surface per material: the Kit atlas layers + each pack model's own), so 40 kinds cost a cell 1-4 draw calls, not 40+.
# A kind's "dist" is rounded UP to the nearest band. Kinds with "spawn", a "night" mode, "batch": false, or a "dist" over
# the last band (150 m) get their own MultiMesh per variant instead (and a draw call each).
const BANDS := [50.0, 90.0, 150.0]
const BAND_UNIT := 1000                # live / todo ids: 0.. = an unbatched kind's index in `order`, BAND_UNIT + b = band b

var world: Node3D
var torii: Node3D
var _root: Node3D
var _cells := {}                       # Vector2i -> {rect, node, plans: Array (one per planned kind), next: int, taken: Array,
                                       #   live: {unit: Array of nodes}, cnt: {unit: instances shown}, old: {unit: nodes kept
                                       #   on screen until the unit is shown again after a VIEW / detail change}}
var _todo: Array = []                  # [dist, cell key, unit or -1 (= plan the next kind), kinds needed (plan only)]
var _band_end: Array = []              # per band: 1 + the last index in `order` of a kind in it (a band shows once planned that far)
var _scan_t := 0.0
var _view := -1
var _gfx := -1
var _detail := -1.0
var _start_frame := 0
var _frozen := false                   # dev (--aerial): everything was built up front, no streaming
var _usable: Array = []                # live interactive nodes with a "use"
var _info_t := -1.0
var built_count := 0                   # stats: instances alive
var _shapes := {}
var _burst := 1.0                      # seconds of BURST_US left
var _last_here := Vector2(INF, INF)
var _prompt: Label3D
var max_show_us := 0                   # stats: the slowest single show step so far (the per-frame budget can't split one)
var _show_us := 0; var _show_n := 0
var max_commit_us := 0
var build_ms := 0.0                    # stats: building every kind's meshes at load
var max_plan_us := 0                   # stats: the slowest single kind-of-a-cell plan

# ---------------------------------------------------------------- registering
static var _reg_n := 0
static func register(id: String, def: Dictionary) -> void:
	if kinds.has(id): push_warning("Props: kind '%s' registered twice (the second one wins)" % id)
	else: order.append(id)
	var K := def.duplicate()
	K["id"] = id; K["_reg"] = _reg_n; _reg_n += 1
	if K.get("decal", false):
		for k in ["clear", "free", "overlap"]:
			if not K.has(k): K[k] = false
		if not K.has("lift"): K["lift"] = DECAL_Y
	K["_band"] = -1
	var dist := float(K.get("dist", 90.0))
	if not (K.get("spawn") is Callable) and str(K.get("night", "")) == "" and K.get("batch", true) and dist <= BANDS[-1]:
		for b in BANDS.size():
			if dist <= BANDS[b]: K["_band"] = b; break
	K["_reach"] = BANDS[K["_band"]] if K["_band"] >= 0 else dist
	kinds[id] = K
	_sort()
	if me and me._set_up: me._meshes_of(K); me.refresh()     # a late kind: every plan is stale (indices moved)

# far kinds first (a cell is planned only as far as the kinds that reach it), then by registration (= file) order.
# Always the same order, so every launch plans every cell the same way.
static func _sort() -> void:
	order.sort_custom(func(a, b):
		var ka: Dictionary = kinds[a]; var kb: Dictionary = kinds[b]
		if ka["_reach"] != kb["_reach"]: return ka["_reach"] > kb["_reach"]
		return ka["_reg"] < kb["_reg"])
	if me: me._index_bands()

func _index_bands() -> void:
	_band_end = []
	for b in BANDS.size(): _band_end.append(0)
	for i in order.size():
		var b := int(kinds[order[i]]["_band"])
		if b >= 0: _band_end[b] = i + 1

# a placement: pos = Vector2 (x, z) or Vector3 (y given), yaw (radians, 0 = the model's +z looks south), v = variant
static func at(pos, yaw := 0.0, v := 0, scale = 1.0) -> Dictionary:
	return {"pos": pos, "yaw": yaw, "v": v, "scale": scale}

# ---------------------------------------------------------------- setup / teardown
var _set_up := false
func setup(w: Node3D, p: Node3D) -> void:
	me = self; world = w; torii = p; name = "Props"
	kinds.clear(); order.clear(); _reg_n = 0
	Kit.setup(); CityMap.setup(w)
	_root = Node3D.new(); _root.name = "Props"; w.add_child(_root)
	if p is CollisionObject3D: (p as CollisionObject3D).collision_mask |= PROP_LAYER
	var only := PackedStringArray(); var off := false; var aerial := ""
	for a in OS.get_cmdline_user_args():
		if a == "--props=off": off = true
		elif a.begins_with("--props="): only = a.substr(8).split(",")
		elif a.begins_with("--aerial="): aerial = a.substr(9)
		elif a == "--propsinfo" or a == "--fps": _info_t = 5.5
		elif a.begins_with("--kitcam="): _dev_cam(a.substr(9))
	if not off: _load_kinds()
	if only.size() > 0:
		for id in order.duplicate():
			if not only.has(id): order.erase(id); kinds.erase(id)
	_index_bands()
	var t0 := Time.get_ticks_usec()
	for id in order: _meshes_of(kinds[id])            # build every kind's meshes now, while the game loads: never mid-walk
	build_ms = (Time.get_ticks_usec() - t0) / 1000.0
	Kit.flush()
	_start_frame = Engine.get_physics_frames() + 2       # the city's colliders exist in physics from the next step on
	_set_up = true
	if aerial != "": _dev_aerial(aerial)
	if "--roadcheck" in OS.get_cmdline_user_args(): load("res://scripts/road_check.gd").run(self)      # dev: things on the road, floating shops, overlaps

# the detail-density hook: 0..1, multiplies every kind's density (a future GRAFİK / DETAIL option, or the governor).
# Not saved by the kit. Everything re-plans on the next scan.
static func set_detail(k: float) -> void:
	detail = clampf(k, 0.0, 1.0)

func _load_kinds() -> void:
	if OS.has_feature("editor"):                     # a builder forgot their KINDS line (dev runs only: a shipped game
		for f in ResourceLoader.list_directory(KINDS_DIR):      # may still hold an old file from the app's own pack)
			if str(f).ends_with(".gd") and not KINDS.has(str(f).get_basename()):
				push_warning("Props: scripts/kinds/%s is not in Props.KINDS: it is ignored" % f)
	for f in KINDS:
		var path: String = KINDS_DIR + "/" + str(f) + ".gd"
		if not ResourceLoader.exists(path): push_warning("Props: %s is missing" % path); continue
		var s = load(path)
		var ok := false
		if s is GDScript:
			for m in (s as GDScript).get_script_method_list():
				if m["name"] == "register": ok = true; break
		if ok: s.register()
		else: push_warning("Props: %s has no `static func register()`" % path)

# statics that hold Callables / meshes go when the scene goes (NEW GAME, a loaded save, quitting)
func _exit_tree() -> void:
	if me == self: drop()
	_usable.clear(); _cells.clear(); _todo.clear(); _shapes.clear()

# main._drop_statics: every kind (its Callables and built meshes) goes; setup registers them all again
static func drop() -> void:
	me = null; kinds.clear(); order.clear(); _reg_n = 0

# ---------------------------------------------------------------- settings
func _read_settings() -> bool:
	var v := clampi(SaveBridge.get_i("gView"), 0, 2); var g := clampi(SaveBridge.get_i("gGfx"), 0, 2)
	if v == _view and g == _gfx and is_equal_approx(detail, _detail): return false
	var restyle := _view >= 0 and (v != _view or not is_equal_approx(detail, _detail))   # density changed
	_view = v; _gfx = g; _detail = detail
	return restyle

func dist_of(K: Dictionary) -> float:
	var far := 400.0
	var cam = torii.get("cam") if torii else null
	if cam is Camera3D: far = (cam as Camera3D).far
	var base: float = BANDS[K["_band"]] if int(K.get("_band", -1)) >= 0 else float(K.get("dist", 90.0))
	return minf(base * VIEW_K[_view] * GFX_K[_gfx], far * .9)

func band_dist(b: int) -> float:
	return dist_of({"_band": b})

func density_of(K: Dictionary) -> float:
	var d = K.get("density", 1.0)
	var k: float = float(d[_view]) if d is Array else float(d) * DENSITY_K[_view]
	return clampf(k * detail, 0.0, 1.0)

# Plans are made at FULL density; density is applied when a unit is shown, with a stable roll per spot (the same
# things go at the same VIEW every launch). So a VIEW / detail change never re-plans: see _restyle.
func _kept(K: Dictionary, plan: Array) -> Array:
	var dens := density_of(K)
	if dens >= 1.0: return plan
	if dens <= 0.0: return []
	var id: String = K["id"]
	return plan.filter(func(p): return CityMap.roll(p["at"].x, p["at"].z, id) < dens)

# rebuild everything from scratch (a kind was registered late: every plan's indices moved)
func refresh() -> void:
	for key in _cells.keys(): _free_cell(key)
	_todo.clear(); _scan_t = 0.0

# the density changed (VIEW, the governor, Props.detail): keep what's on screen until each unit is shown again with
# the new density (nearest first), so nothing blinks out on the Mac that is already struggling
func _restyle() -> void:
	for key in _cells:
		var C: Dictionary = _cells[key]
		for job in (C.get("jobs", {}) as Dictionary).values():        # half-built bands: their colliders are already in
			for n in job["nodes"]:
				if is_instance_valid(n): (n as Node).queue_free()
		C.erase("jobs")
		for u in (C["live"] as Dictionary).keys():
			if not (C["old"] as Dictionary).has(u): C["old"][u] = []
			(C["old"][u] as Array).append_array(C["live"][u])
			built_count -= int(C["cnt"].get(u, 0))
			(C["live"] as Dictionary).erase(u); (C["cnt"] as Dictionary).erase(u)
	_todo.clear(); _scan_t = 0.0

func _drop_old(C: Dictionary, u: int) -> void:
	var nodes = (C["old"] as Dictionary).get(u)
	if nodes == null: return
	for n in nodes:
		_usable.erase(n)
		if is_instance_valid(n): (n as Node).queue_free()
	(C["old"] as Dictionary).erase(u)

# ---------------------------------------------------------------- streaming
static func cell_of(x: float, z: float) -> Vector2i: return Vector2i(int(floor(x / CELL)), int(floor(z / CELL)))
static func cell_rect(c: Vector2i) -> Rect2: return Rect2(c.x * CELL, c.y * CELL, CELL, CELL)

static func _rect_dist(r: Rect2, p: Vector2) -> float:
	return Vector2(maxf(maxf(r.position.x - p.x, p.x - r.end.x), 0.0), maxf(maxf(r.position.y - p.y, p.y - r.end.y), 0.0)).length()

func _process(dt: float) -> void:
	if _info_t > 0.0:
		_info_t -= dt
		if _info_t <= 0.0: print(info())
	if _frozen or order.is_empty() or not is_instance_valid(torii): return
	if Engine.get_physics_frames() < _start_frame: return
	_scan_t -= dt
	if _scan_t <= 0.0:
		_scan_t = .25
		if _read_settings(): _restyle()
		_scan()
	_burst = maxf(0.0, _burst - dt)
	var budget := BUDGET_US
	if _covered(): budget = BURST_US
	elif _burst > 0.0: budget = JUMP_US
	var t0 := Time.get_ticks_usec(); var first := true
	while not _todo.is_empty():
		# a step can take up to ~BAKE_US: don't start one that would run far past the budget (one always runs)
		if not first and Time.get_ticks_usec() - t0 + BAKE_US / 2 >= budget: break
		first = false
		_step()
	Kit.flush()
	_prompt_tick()

# nobody is looking at the city: a menu / pause screen, a cutscene, or the screen faded dark (travel, fainting, a load)
func _covered() -> bool:
	if Overlay.any() or Cutscene.busy(): return true
	return Fx.me != null and is_instance_valid(Fx.me._dark) and Fx.me._dark.color.a > .6

func _scan() -> void:
	var here := Vector2(torii.global_position.x, torii.global_position.z)
	if _last_here.distance_to(here) > 30.0: _burst = maxf(_burst, .6)      # she jumped (a checkpoint, a plane, a dev --at): fill faster
	_last_here = here
	var dists := []; var reach := 0.0
	for id in order:
		var d := dist_of(kinds[id]); dists.append(d); reach = maxf(reach, d)
	# cells that got too far: free them
	for key in _cells.keys():
		if _rect_dist(_cells[key]["rect"], here) > reach + CELL * .75: _free_cell(key)
	_todo.clear()
	var c0 := cell_of(here.x - reach, here.y - reach); var c1 := cell_of(here.x + reach, here.y + reach)
	for cx in range(c0.x, c1.x + 1):
		for cz in range(c0.y, c1.y + 1):
			var key := Vector2i(cx, cz); var rect := cell_rect(key)
			var d := _rect_dist(rect, here)
			var C = _cells.get(key)
			if d > reach:
				if C != null: _drop_far(C, d, dists)
				continue
			if C == null: C = _new_cell(key)
			# plan only the kinds that reach this cell (order = farthest first): the rest wait until she comes closer
			var need := 0
			while need < order.size() and dists[need] >= d: need += 1
			if C["next"] < need: _todo.append([d, key, -1, need])
			for u in _units(C):
				var has: bool = (C["live"] as Dictionary).has(u)
				var ud: float = band_dist(u - BAND_UNIT) if u >= BAND_UNIT else dists[u]
				if not has and d <= ud: _todo.append([d + .01 * (u % BAND_UNIT), key, u])
				elif has and d > ud * 1.2 + 8.0: _hide(C, u)
			_drop_far(C, d, dists)
	_todo.sort_custom(func(a, b): return a[0] < b[0])
	_night_pass()

# old nodes (kept through a density change) of units that won't be shown again from here: gone
func _drop_far(C: Dictionary, d: float, dists: Array) -> void:
	for u in (C["old"] as Dictionary).keys():
		var ud: float = band_dist(u - BAND_UNIT) if u >= BAND_UNIT else (dists[u] if u < dists.size() else 0.0)
		if d > ud: _drop_old(C, u)

func _step() -> void:
	var t: Array = _todo[0]
	var C = _cells.get(t[1])
	if C == null: _todo.pop_front(); return
	if t[2] < 0:
		var t1 := Time.get_ticks_usec()
		if C["next"] < order.size(): _plan(C, t[1])
		max_plan_us = maxi(max_plan_us, Time.get_ticks_usec() - t1)
		if C["next"] >= t[3]: _todo.pop_front(); _scan_t = minf(_scan_t, .05)     # planned that far: the next scan shows it
	else:
		var t0 := Time.get_ticks_usec()
		if t[2] >= BAND_UNIT:
			if _show_band(C, t[2] - BAND_UNIT): _todo.pop_front()      # a band bakes over several steps
		else:
			_todo.pop_front(); _show(C, t[2])
		var us := Time.get_ticks_usec() - t0
		max_show_us = maxi(max_show_us, us); _show_us += us; _show_n += 1

# what a cell can show so far: every planned unbatched kind with something planned, and every band whose kinds are
# all planned and have something
func _units(C: Dictionary) -> Array:
	var out := []; var bands := {}
	var planned: int = mini(C["next"], (C["plans"] as Array).size())
	for i in planned:
		if (C["plans"][i] as Array).is_empty(): continue
		var b := int(kinds[order[i]]["_band"])
		if b < 0: out.append(i)
		elif planned >= int(_band_end[b]): bands[BAND_UNIT + b] = true
	out.append_array(bands.keys())
	return out

func _new_cell(key: Vector2i) -> Dictionary:
	var n := Node3D.new(); n.name = "c_%d_%d" % [key.x, key.y]; _root.add_child(n)
	var C := {"rect": cell_rect(key), "node": n, "plans": [], "next": 0, "taken": [], "live": {}, "cnt": {}, "old": {}}
	_cells[key] = C
	return C

func _free_cell(key: Vector2i) -> void:
	var C: Dictionary = _cells[key]
	for i in (C["live"] as Dictionary).keys(): _hide(C, i)
	for i in (C["old"] as Dictionary).keys(): _drop_old(C, i)
	if is_instance_valid(C["node"]): (C["node"] as Node).queue_free()
	_cells.erase(key)
	Sehir.drop_owner(key)                     # its readable signs go with it (a re-plan registers the kept ones again)

# does this kind live in this cell at all?
func _lives(K: Dictionary, rect: Rect2) -> bool:
	var regs = K.get("regions")
	if not (regs is Array) or (regs as Array).is_empty(): return true
	var c := rect.get_center()
	for p in [c, rect.position + Vector2(2, 2), rect.end - Vector2(2, 2), Vector2(rect.position.x + 2, rect.end.y - 2), Vector2(rect.end.x - 2, rect.position.y + 2)]:
		if (regs as Array).has(CityMap.region_of(p.x, p.y)): return true
	return false

# 9.4.3: the ground a solid kind covers, in its own frame: [half size, how far its middle sits out along +z]. A kind is
# solid with a collider or "solid": true ("front": Vector2(half width, half depth) = a thing flush on a wall)
static func is_solid(K: Dictionary) -> bool: return K.get("solid", K.get("collider") is Dictionary)
static func footprint(K: Dictionary) -> Array:
	if K.has("front"): return [K["front"], (K["front"] as Vector2).y]
	var col = K.get("collider")
	if col is Dictionary: return [Vector2(col["box"].x, col["box"].z) * .5 if col.has("box") else Vector2.ONE * (col["cyl"] as Vector2).x, 0.0]
	return [Vector2.ONE * minf(float(K.get("r", .4)), .28), 0.0]

# may a solid thing stand here? Never with a corner on a street or the bridge deck (parked vehicles say "road": true,
# signs on the kerb "block": true), never in a sign's or a traffic light's post (those belong to another cell's crossing)
static func stands_ok(K: Dictionary, x: float, z: float, yaw: float, sc := 1.0) -> bool:
	if K.get("block", false): return true
	var F := footprint(K); var h: Vector2 = F[0] * sc
	var ax := Vector2(cos(yaw), -sin(yaw)); var az := Vector2(sin(yaw), cos(yaw)); var c := Vector2(x, z) + az * float(F[1])
	if not K.get("road", false):
		for o: Vector2 in [Vector2.ZERO, Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			var q := c + ax * h.x * o.x + az * h.y * o.y
			if CityMap.surface(q.x, q.y) in [CityMap.ROAD, CityMap.DECK]: return false
	var cr := Vector2(roundf(c.x / 40.0), roundf(c.y / 40.0)) * 40.0
	for t: Vector2 in SignsKit.TRAVEL:
		var d := SignsKit.approach_pos(cr, t) - c
		if absf(d.dot(ax)) < h.x + .2 and absf(d.dot(az)) < h.y + .2: return false
	return true

# plan ONE kind of a cell: ask its generator, drop what's blocked, remember the rest (always the same result)
func _plan(C: Dictionary, key: Vector2i) -> void:
	var i: int = C["next"]; C["next"] = i + 1
	var K: Dictionary = kinds[order[i]]; var rect: Rect2 = C["rect"]
	var out := []
	C["plans"].append(out)
	var place = K.get("place")
	if not (place is Callable) or not (place as Callable).is_valid() or not _lives(K, rect): return
	var list = (place as Callable).call(rect, CityMap.rng(key.x, key.y, K["id"]), key)
	if not (list is Array): return
	var r := float(K.get("r", .4)); var lift := float(K.get("lift", 0.0)); var ground = K.get("ground", "ray")
	var clear: bool = K.get("clear", true); var free: bool = K.get("free", true); var overlap: bool = K.get("overlap", true)
	var polite: bool = K.get("collider") is Dictionary and not K.get("block", false)
	var free_off := float(K.get("free_off", 0.0)); var free_h := float(K.get("free_h", 1.4))
	# the height band this kind fills over the ground: a sign high on a wall doesn't clash with trash below it
	var band_lo := lift if lift > .1 else 0.0; var band_hi := band_lo + free_h
	var solid := is_solid(K); var wall := float(K.get("wall", 0.0))
	var near_by := []                              # the cells next door that are planned: two things never share a spot across the border
	if overlap:
		for gx in [-1, 0, 1]:
			for gz in [-1, 0, 1]:
				var N = _cells.get(key + Vector2i(gx, gz))
				if N != null and N != C and not (N["taken"] as Array).is_empty(): near_by.append(N["taken"])
	var taken: Array = C["taken"]                  # [x, z, r, lo, hi] (band over its ground) of everything placed so far
	for p in list:
		if not (p is Dictionary) or not p.has("pos"): continue
		var pos = p["pos"]
		var x: float = pos.x; var z: float = pos.z if pos is Vector3 else pos.y
		if not rect.grow(REACH).has_point(Vector2(x, z)): continue        # a generator that ignored its rect
		var rr := r * (float(p["scale"]) if p.get("scale") is float else 1.0)
		if clear and not CityMap.is_clear(x, z, rr): continue
		if polite and CityMap.in_the_way(x, z, rr): continue
		if wall > 0.0 and not CityMap.nearest_wall(x, z, wall).is_empty(): continue      # 9.7: "wall": metres it keeps from any building
		if solid and not stands_ok(K, x, z, float(p.get("yaw", 0.0)), rr / r): continue
		if overlap:
			var clash := false
			for t in taken:
				var m: float = t[2] + rr
				if (t[0] - x) * (t[0] - x) + (t[1] - z) * (t[1] - z) < m * m and band_lo < t[4] and t[3] < band_hi: clash = true; break
			if not clash and not rect.grow(-3.0).has_point(Vector2(x, z)):
				for T: Array in near_by:
					for t in T:
						var m: float = t[2] + rr
						if (t[0] - x) * (t[0] - x) + (t[1] - z) * (t[1] - z) < m * m and band_lo < t[4] and t[3] < band_hi: clash = true; break
					if clash: break
			if clash: continue
		var y: float
		if pos is Vector3: y = pos.y
		elif ground is float or ground is int: y = float(ground)
		elif ground is String and ground == "terrain": y = CityMap.terrain_y(x, z)
		else: y = CityMap.ground_y(x, z)
		if free:
			var fx := x; var fz := z
			var yaw := float(p.get("yaw", 0.0))
			if free_off != 0.0: fx += sin(yaw) * free_off; fz += cos(yaw) * free_off
			var fr := maxf(float(K.get("free_r", rr)), .02 if K.has("free_off") else .15)
			var lo := lift if lift > .1 else .25
			if not CityMap.is_free(fx, fz, fr, lo + free_h - (.25 if lift <= .1 else 0.0), y, lo): continue
		if overlap: taken.append([x, z, rr, band_lo, band_hi, K["id"]])
		elif K.has("claim"): taken.append([x, z, float(K["claim"]), band_lo, band_hi, K["id"]])      # 9.7: a fence: never tested itself, but later things keep off it
		var q: Dictionary = p.duplicate()
		q["at"] = Vector3(x, y + lift, z)
		out.append(q)
		var rd = q.get("read")                # [id, text(, "meet")]: a sign she can read, only once it is really placed (TURKCE.md)
		if rd is Array and rd.size() >= 2: Sehir.spot(q["at"], str(rd[0]), str(rd[1]), str(rd[2]) if rd.size() > 2 else "read", key)

static func _xform(p: Dictionary, origin: Vector3) -> Transform3D:
	var b := Basis(Vector3.UP, float(p.get("yaw", 0.0)))
	var s = p.get("scale", 1.0)
	b = b.scaled_local(s if s is Vector3 else Vector3(float(s), float(s), float(s)))
	if p.get("n") is Vector3: b = Basis(Quaternion(Vector3.UP, (p["n"] as Vector3).normalized())) * b      # 10.3: tilted to a slope (54_temiz's sidewalks)
	return Transform3D(b, (p["at"] as Vector3) - origin)

func _meshes_of(K: Dictionary) -> Array:
	if K.has("_meshes"): return K["_meshes"]
	var out := []
	var b = K.get("build")
	if b is Callable and (b as Callable).is_valid():
		var m = (b as Callable).call()
		if m is Mesh: out = [m]
		elif m is Array: out = (m as Array).filter(func(e): return e is Mesh)
	K["_meshes"] = out
	return out

# put one planned kind of a cell on screen: a MultiMesh per variant, colliders, or a node each for interactive kinds
func _show(C: Dictionary, i: int) -> void:
	var K: Dictionary = kinds[order[i]]; var plan: Array = _kept(K, C["plans"][i])
	var rect: Rect2 = C["rect"]; var origin := Vector3(rect.get_center().x, 0, rect.get_center().y)
	var nodes := []
	_drop_old(C, i)
	var spawn = K.get("spawn")
	if spawn is Callable and (spawn as Callable).is_valid():
		for p in plan:
			var n = (spawn as Callable).call(p)
			if not (n is Node3D): continue
			(C["node"] as Node3D).add_child(n)
			(n as Node3D).global_transform = _xform(p, Vector3.ZERO)
			(n as Node3D).set_meta("kit_prop", K["id"]); (n as Node3D).set_meta("placement", p)
			nodes.append(n)
			if K.get("use") is Callable: _usable.append(n)
	else:
		var meshes := _meshes_of(K)
		if not meshes.is_empty():
			var by_v := {}
			for p in plan:
				var v := posmod(int(p.get("v", 0)), meshes.size())
				if not by_v.has(v): by_v[v] = []
				(by_v[v] as Array).append(p)
			for v in by_v:
				var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = meshes[v]
				mm.instance_count = (by_v[v] as Array).size()
				for k in mm.instance_count: mm.set_instance_transform(k, _xform(by_v[v][k], origin))
				var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.position = origin
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.name = "%s_%d" % [K["id"], v]
				(C["node"] as Node3D).add_child(mi); nodes.append(mi)
	_collider(C, K, plan, nodes)
	built_count += plan.size()
	(C["live"] as Dictionary)[i] = nodes; (C["cnt"] as Dictionary)[i] = plan.size()
	_night_nodes(K, nodes)

# ONE StaticBody per kind and cell, a shape per placement (only kinds with a "collider")
func _collider(C: Dictionary, K: Dictionary, plan: Array, nodes: Array) -> void:
	var col = K.get("collider")
	if not (col is Dictionary) or plan.is_empty(): return
	var body := StaticBody3D.new(); body.name = str(K["id"]) + "_col"; body.set_meta("kit_prop", K["id"])
	body.collision_layer = int(col.get("layer", PROP_LAYER)); body.collision_mask = 0
	var shape := _shape(K["id"], col)
	var sy: float = (col["box"] as Vector3).y * .5 if col.has("box") else (col["cyl"] as Vector2).y * .5
	for p in plan:
		var cs := CollisionShape3D.new(); cs.shape = shape
		var x := _xform(p, Vector3.ZERO)
		cs.transform = Transform3D(x.basis.orthonormalized(), x.origin + Vector3(0, sy + float(col.get("y", 0.0)), 0))
		body.add_child(cs)
	(C["node"] as Node3D).add_child(body); nodes.append(body)

# Every batched kind of band b in this cell baked into ONE MeshInstance3D (a surface per material), plus their
# colliders. Works in small steps and returns false after BAKE_US (the next step goes on where it stopped): bake the
# placements (checked after each one), commit one material's surface per step, then the colliders a kind per step.
# Returns true when the band is on screen.
const BAKE_US := 700
func _show_band(C: Dictionary, b: int) -> bool:
	var rect: Rect2 = C["rect"]; var origin := Vector3(rect.get_center().x, 0, rect.get_center().y)
	if not C.has("jobs"): C["jobs"] = {}
	if not (C["jobs"] as Dictionary).has(b):
		C["jobs"][b] = {"phase": 0, "i": 0, "p": 0, "vis": {}, "n": 0, "by_mat": {}, "mats": [], "k": 0, "am": ArrayMesh.new(), "nodes": []}
	var job: Dictionary = C["jobs"][b]
	var by_mat: Dictionary = job["by_mat"]; var mats: Array = job["mats"]
	var end: int = mini(int(_band_end[b]), (C["plans"] as Array).size())
	var t0 := Time.get_ticks_usec()
	if job["phase"] == 0:                                   # bake
		while job["i"] < end:
			var i: int = job["i"]
			var K: Dictionary = kinds[order[i]]
			if int(K["_band"]) != b or (C["plans"][i] as Array).is_empty(): job["i"] = i + 1; job["p"] = 0; continue
			if not (job["vis"] as Dictionary).has(i):
				job["vis"][i] = _kept(K, C["plans"][i]); job["n"] += (job["vis"][i] as Array).size()
			var plan: Array = job["vis"][i]
			var meshes := _meshes_of(K)
			if meshes.is_empty(): job["i"] = i + 1; job["p"] = 0; continue
			while job["p"] < plan.size():
				var p: Dictionary = plan[job["p"]]; job["p"] += 1
				var mesh: Mesh = meshes[posmod(int(p.get("v", 0)), meshes.size())]
				var x := _xform(p, origin)
				for s in mesh.get_surface_count():
					if mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES: continue
					var m = mesh.surface_get_material(s)
					if not by_mat.has(m):
						var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); by_mat[m] = st; mats.append(m)
					(by_mat[m] as SurfaceTool).append_from(mesh, s, x)
				if Time.get_ticks_usec() - t0 > BAKE_US: return false
			job["i"] = i + 1; job["p"] = 0
		job["phase"] = 1; job["i"] = 0
	if job["phase"] == 1:                                   # commit: one material per step
		var am: ArrayMesh = job["am"]
		while job["k"] < mats.size():
			if job["k"] > 0 and Time.get_ticks_usec() - t0 > BAKE_US / 2: return false
			var tc := Time.get_ticks_usec()
			var m = mats[job["k"]]; job["k"] += 1
			(by_mat[m] as SurfaceTool).commit(am)
			am.surface_set_material(am.get_surface_count() - 1, m)
			by_mat.erase(m)
			max_commit_us = maxi(max_commit_us, Time.get_ticks_usec() - tc)
		job["phase"] = 2
	if job["phase"] == 2:                                   # colliders: a kind per step
		while job["i"] < end:
			var i: int = job["i"]; job["i"] = i + 1
			var K: Dictionary = kinds[order[i]]
			if int(K["_band"]) != b or not (K.get("collider") is Dictionary): continue
			_collider(C, K, (job["vis"] as Dictionary).get(i, []), job["nodes"])
			if Time.get_ticks_usec() - t0 > BAKE_US and job["i"] < end: return false
	(C["jobs"] as Dictionary).erase(b)
	var nodes: Array = job["nodes"]
	_drop_old(C, BAND_UNIT + b)
	if not mats.is_empty():
		var mi := MeshInstance3D.new(); mi.mesh = job["am"]; mi.position = origin; mi.name = "band_%d" % b
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(C["node"] as Node3D).add_child(mi); nodes.append(mi)
	built_count += int(job["n"])
	(C["live"] as Dictionary)[BAND_UNIT + b] = nodes; (C["cnt"] as Dictionary)[BAND_UNIT + b] = int(job["n"])
	return true

func _shape(id: String, col: Dictionary) -> Shape3D:
	if _shapes.has(id): return _shapes[id]
	var s: Shape3D
	if col.has("box"):
		s = BoxShape3D.new(); (s as BoxShape3D).size = col["box"]
	else:
		s = CylinderShape3D.new(); (s as CylinderShape3D).radius = (col["cyl"] as Vector2).x; (s as CylinderShape3D).height = (col["cyl"] as Vector2).y
	_shapes[id] = s
	return s

func _hide(C: Dictionary, i: int) -> void:
	var nodes = (C["live"] as Dictionary).get(i)
	if nodes == null: return
	for n in nodes:
		_usable.erase(n)
		if is_instance_valid(n): (n as Node).queue_free()
	built_count -= int((C["cnt"] as Dictionary).get(i, 0))
	(C["live"] as Dictionary).erase(i); (C["cnt"] as Dictionary).erase(i)

# ---------------------------------------------------------------- night
# shown / hidden by the time of day; a hidden one's colliders are off too (visible = false doesn't stop collisions)
func _night_nodes(K: Dictionary, nodes: Array) -> void:
	var mode := str(K.get("night", ""))
	if mode == "": return
	var on: bool = Kit.night if mode == "only" else not Kit.night
	for n in nodes:
		if not is_instance_valid(n) or not (n is Node3D): continue
		(n as Node3D).visible = on
		var bodies: Array = (n as Node).find_children("*", "CollisionObject3D", true, false)
		if n is CollisionObject3D: bodies.append(n)
		for co in bodies:
			if not co.has_meta("kit_layer"): co.set_meta("kit_layer", (co as CollisionObject3D).collision_layer)
			(co as CollisionObject3D).collision_layer = int(co.get_meta("kit_layer")) if on else 0

var _night_seen := -1
func _night_pass() -> void:
	var now := 1 if Kit.night else 0
	if now == _night_seen: return
	_night_seen = now
	for key in _cells:
		var C: Dictionary = _cells[key]
		for i in (C["live"] as Dictionary):
			if i < BAND_UNIT: _night_nodes(kinds[order[i]], C["live"][i])     # batched kinds have no night mode

# ---------------------------------------------------------------- E on an interactive prop
# main._interact asks last: the nearest live interactive node with a "use" within its "use_r" (default 2 m)
func try_interact(p: Node3D) -> bool:
	if p == null or _usable.is_empty(): return false
	var best := _nearest_usable(p)
	if best == null: return false
	var use: Callable = kinds[str(best.get_meta("kit_prop"))]["use"]
	if use.is_valid(): use.call(best, p)
	return true

# the nearest interactive node she could press E on, or null
func _nearest_usable(p: Node3D) -> Node3D:
	var best: Node3D = null; var bd := 1e9
	for n in _usable:
		if not is_instance_valid(n) or not (n as Node3D).is_visible_in_tree(): continue
		var K = kinds.get(str((n as Node3D).get_meta("kit_prop", "")))
		if K == null: continue
		var d := (n as Node3D).global_position.distance_to(p.global_position)
		if d <= float(K.get("use_r", 2.0)) and d < bd: bd = d; best = n
	return best

# kinds with a "prompt": ONE floating word, over the nearest thing she can use right now
func _prompt_tick() -> void:
	var n: Node3D = null
	if not _usable.is_empty() and is_instance_valid(torii) and not torii.get("on_bike") and not torii.get("dead") and not Overlay.any() and not Cutscene.busy():
		n = _nearest_usable(torii)
	var text := str(kinds[str(n.get_meta("kit_prop"))].get("prompt", "")) if n else ""
	if text == "":
		if _prompt: _prompt.visible = false
		return
	if _prompt == null:
		_prompt = Shops.sign3d(text, Color("ffd24a"), 40); _prompt.no_depth_test = true; _root.add_child(_prompt)
	_prompt.text = text; _prompt.visible = true
	_prompt.global_position = n.global_position + Vector3(0, float(kinds[str(n.get_meta("kit_prop"))].get("prompt_y", 1.6)), 0)

# ---------------------------------------------------------------- dev
func info() -> String:
	var per := {}; var mm := 0; var baked := 0; var bodies := 0; var planned := 0
	for key in _cells:
		var C: Dictionary = _cells[key]
		if C["next"] >= order.size(): planned += 1
		for u in (C["live"] as Dictionary):
			for i in (C["plans"] as Array).size():
				if i == u or (u >= BAND_UNIT and int(kinds[order[i]]["_band"]) == u - BAND_UNIT):
					per[order[i]] = int(per.get(order[i], 0)) + _kept(kinds[order[i]], C["plans"][i]).size()
			for n in C["live"][u]:
				if n is MultiMeshInstance3D: mm += 1
				elif n is MeshInstance3D: baked += 1
				elif n is StaticBody3D: bodies += 1
	var near := {}                       # the closest planned one of each kind to her (for --kitcam close-ups)
	if is_instance_valid(torii):
		var here := torii.global_position
		for key in _cells:
			var C: Dictionary = _cells[key]
			for i in (C["plans"] as Array).size():
				for p in C["plans"][i]:
					var d: float = (p["at"] as Vector3).distance_to(here)
					if not near.has(order[i]) or d < near[order[i]][0]: near[order[i]] = [d, p["at"]]
	var ns := ""
	for id in near: ns += " %s@(%.1f,%.2f,%.1f)" % [id, near[id][1].x, near[id][1].y, near[id][1].z]
	return "PROPS kinds %d cells %d (planned %d) instances %d baked %d multimeshes %d bodies %d todo %d show steps %d avg %.2f ms slowest %.1f ms, slowest plan %.1f ms, slowest commit %.1f ms meshes built at load in %.0f ms, atlas %.0f%% view %d gfx %d | frame: draws %d objects %d prims %d | %s nearest:%s" % [
		order.size(), _cells.size(), planned, built_count, baked, mm, bodies, _todo.size(), _show_n, _show_us / 1000.0 / maxf(1.0, _show_n), max_show_us / 1000.0, max_plan_us / 1000.0, max_commit_us / 1000.0, build_ms, Kit.atlas_used() * 100.0, _view, _gfx,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), str(per), ns]

# --kitcam=x,y,z,tx,ty,tz with --shot=PATH (and --at=x,z,yaw to put her near, so the cells there get built): the shot
# is taken by a free camera at x,y,z looking at tx,ty,tz, without the HUD. For close looks at props.
func _dev_cam(arg: String) -> void:
	var v := arg.split_floats(",")
	if v.size() < 6: return
	await get_tree().create_timer(.3).timeout
	var c := Camera3D.new(); c.fov = 55.0; c.far = 400.0; world.add_child(c)
	c.global_position = Vector3(v[0], v[1], v[2]); c.look_at(Vector3(v[3], v[4], v[5]))
	while is_inside_tree():
		c.make_current()
		for n in get_tree().root.find_children("*", "CanvasLayer", true, false): (n as CanvasLayer).visible = false
		await get_tree().process_frame

# --aerial=DIR,cx,cz,size;...: build every cell under the tiles at once (no streaming), so the map shows the props
func _dev_aerial(arg: String) -> void:
	_frozen = true
	await get_tree().physics_frame
	await get_tree().physics_frame
	_read_settings()
	var tiles := arg.split(";"); var first := tiles[0].split(",")
	tiles[0] = ",".join(first.slice(1))
	for t in tiles:
		var v := t.split(",")
		if v.size() < 3: continue
		var h := float(v[2]) * .5
		var c0 := cell_of(float(v[0]) - h, float(v[1]) - h); var c1 := cell_of(float(v[0]) + h, float(v[1]) + h)
		for cx in range(c0.x, c1.x + 1):
			for cz in range(c0.y, c1.y + 1):
				var key := Vector2i(cx, cz)
				if _cells.has(key): continue
				var C := _new_cell(key)
				while C["next"] < order.size(): _plan(C, key)
				for u in _units(C):
					if u >= BAND_UNIT: while not _show_band(C, u - BAND_UNIT): pass
					else: _show(C, u)
	Kit.flush()
	print(info())
