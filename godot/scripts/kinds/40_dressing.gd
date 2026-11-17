# BUILDING DRESSING (8.3, the living city), part 1 of 4: shared bits + the dev camera.
# The 40_ files make Neo Antalya's buildings look lived in (see godot/CITY_KIT.md):
#   40_dressing.gd   shared helpers (floors, colours) + --dressshots (dev: many close-ups in one run)
#   40_shops.gd      shopfronts on the street walls: a lit sign with a real Turkish shop word (E · OKU), a striped
#                    awning, a shop window that glows after dark, a door; goods outside some (manav, çiçekçi, fırın)
#   40_upper.gd      the floors above: balconies (laundry, plants), AC units, satellite dishes, flower boxes, shutters,
#                    Turkish flags, wall lamps
#   40_roofs.gd      flat roofs: Antalya's solar water heaters, water tanks, antennas, a few roof gardens
#   40_walls.gd      posters, a faded painted ad, graffiti from Sehir.graffiti, on side and back walls
# Everything is batched Kit atlas (solid / cut / night layers), so the 40_ kinds add no material of their own.
# Tile and helper names start with "dressing_".
extends RefCounted

const STOREY := 3.05         # city.glb's towers: a band of windows every ~3 m (B58: 9 m = 3 floors, B66: 21.7 m = 7)
const REGIONS := ["downtown", "beach", "westbank", "riverside", "park"]

static func register() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dressshots=") or a.begins_with("--dressprobe="):
			var n := DevShots.new(); n.spec = a.substr(13); n.probe = a.begins_with("--dressprobe=")
			n.process_mode = Node.PROCESS_MODE_ALWAYS
			Props.me.add_child.call_deferred(n)

# ---------------------------------------------------------------- buildings
# the floor bases ABOVE the ground floor (y over the street), from the building's real height
static func dressing_floors(b: Dictionary) -> Array:
	var h := float(b["h"])
	var n := maxi(1, roundi(h / STOREY))
	var out := []
	for k in range(1, n): out.append(h * k / n)
	return out

# buildings the dressing leaves alone: the special blocks' own buildings (Old Soul's café, the capitol, the bazaar,
# the arena) and the suburb houses (pitched roofs, no shops)
static func dressing_skip(b: Dictionary) -> bool:
	if b["house"]: return true
	var blk: int = b["block"]
	return blk >= 0 and str(CityMap.blocks[blk]["special"]) != ""

# a placement's local +x on the ground (Props: yaw turns the model's +z towards `out`)
static func dressing_side(yaw: float) -> Vector2: return Vector2(cos(yaw), -sin(yaw))

# ---------------------------------------------------------------- text into the atlas
static var _tw := {}         # tile name -> [ink width px, tile width px] (plain ints, survives a reload harmlessly)

# a word on a plate: `bg` fill (see-through if a = 0), the letters centred on their INK (Turkish dots and cedillas
# included), optional 1 px outline (graffiti) and frame. Height h px (16 holds px 12 capitals with İ / Ç).
static func dressing_text(name: String, text: String, bg: Color, fg: Color, h := 16, outline := Color(0, 0, 0, 0), frame := Color(0, 0, 0, 0)) -> String:
	if Kit.has_tile(name): return name
	var src := Kit.text_image(text, {"px": 12, "fg": fg, "pad": 0})
	var y0 := src.get_height(); var y1 := -1; var x1 := 0
	for y in src.get_height():
		for x in src.get_width():
			if src.get_pixel(x, y).a > .5: y0 = mini(y0, y); y1 = maxi(y1, y); x1 = maxi(x1, x)
	if y1 < 0: y0 = 0; y1 = 0
	var ink := Rect2i(0, y0, x1 + 1, y1 - y0 + 1)
	var pad := 4 if outline.a > 0 else 3
	var w := ink.size.x + pad * 2
	_tw[name] = [ink.size.x + 2, int(ceil(w / 8.0)) * 8]
	return Kit.tile(name, w, h, func(i: Image):
		i.fill(bg)
		if frame.a > 0: Kit.p_frame(i, frame)
		var at := Vector2i((i.get_width() - ink.size.x) / 2, (h - ink.size.y) / 2) - ink.position
		if outline.a > 0:
			var o := Kit.text_image(text, {"px": 12, "fg": outline, "pad": 0})
			for d in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1), Vector2i(1, 1)]: i.blend_rect(o, Rect2i(Vector2i.ZERO, o.get_size()), at + d)
		i.blend_rect(src, Rect2i(Vector2i.ZERO, src.get_size()), at))

# the width / height of a dressing_text tile's useful part (for sizing the quad that shows it) and its UV share
static func dressing_aspect(name: String) -> float:
	var t = _tw.get(name, [16, 16])
	return float(t[1]) / 16.0

# ---------------------------------------------------------------- planners (shared by several kinds, cached per cell)
# One deterministic plan per cell for each family; every kind of the family takes its own type out of it, so two kinds
# never put things on the same spot of a wall (their own "overlap" is off: Props' overlap test only knows one height band).
static var _plans := {}
static func dressing_plan(family: String, rect: Rect2, maker: Callable) -> Array:
	var key := "%s|%d|%d" % [family, int(rect.position.x), int(rect.position.y)]
	if _plans.has(key): return _plans[key]
	if _plans.size() > 400: _plans.clear()
	var out: Array = maker.call(rect)
	_plans[key] = out
	return out

# placements of one type out of a family plan
static func dressing_take(plan: Array, type: String) -> Array:
	return plan.filter(func(p): return p["type"] == type)

# --dressshots=DIR;name,hour,camx,camy,camz,tx,ty,tz;name2,...  (dev, windowed, with --savedir=): a free camera
# close-up per entry at that hour (she is moved under the look-at point so the cells there get built), no HUD.
# Many shots in ONE run (builders share Kaan's screen), then the orderly quit.
class DevShots extends Node:
	var spec := ""
	var probe := false
	func _ready() -> void:
		if probe: _probe()
		else: _run()
	# --dressprobe=x,z,dx,dz[,top]: how far a wall is at every 10 cm of height (rays along dx,dz from 3 m before x,z):
	# the facade's ledges and window recesses, so wall props sit ON the wall, not in it (headless is fine)
	func _probe() -> void:
		for _i in 4: await get_tree().physics_frame
		var v := spec.split_floats(",")
		var d := Vector3(v[2], 0, v[3]).normalized(); var top := v[4] if v.size() > 4 else 10.0
		var space := Props.me.world.get_world_3d().direct_space_state
		var line := ""
		var y := 0.0
		while y <= top:
			var a := Vector3(v[0], y, v[1]) - d * 3.0
			var q := PhysicsRayQueryParameters3D.create(a, a + d * 6.0); q.collision_mask = Props.NOT_PROPS
			var h := space.intersect_ray(q)
			line += " %.1f:%s" % [y, ("%.2f" % (a.distance_to(h["position"]) - 3.0)) if h else "-"]
			y += .1
		print("DRESSPROBE", line)
		get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
	func _run() -> void:
		var parts := spec.split(";"); var dir := parts[0]
		await get_tree().create_timer(.6).timeout
		var main := get_tree().current_scene
		var hs := get_tree().root.find_children("*", "Hud", true, false)
		if hs.size() and main and main.has_method("_dev_clear"): await main._dev_clear(hs[0])
		var cam := Camera3D.new(); cam.fov = 60.0; cam.far = 400.0
		Props.me.world.add_child(cam)
		for i in range(1, parts.size()):
			var v := parts[i].split(",")
			if v.size() < 8: continue
			var t := Vector3(float(v[5]), float(v[6]), float(v[7]))
			var torii: Node3D = Props.me.torii
			if SkyCycle.me: SkyCycle.me._pin_h = float(v[1]); SkyCycle.me._tick(true)
			var tw := 0.0
			while tw < 6.0:
				torii.global_position = Vector3(t.x, CityMap.terrain_y(t.x, t.z) + .2, t.z)
				await get_tree().process_frame
				tw += get_process_delta_time()
				if tw > 1.5 and Props.me._todo.is_empty(): break
			cam.global_position = Vector3(float(v[2]), float(v[3]), float(v[4])); cam.look_at(t)
			cam.make_current()
			for n in get_tree().root.find_children("*", "CanvasLayer", true, false): (n as CanvasLayer).visible = false
			for _k in 4: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var path := "%s/%s.png" % [dir, v[0]]
			get_tree().root.get_texture().get_image().save_png(path)
			print("DRESSSHOT ", path, " ", Props.me.info().substr(0, 220))
		get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
