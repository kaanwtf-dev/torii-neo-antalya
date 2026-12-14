# dev only (9.9 DANS): --dansshots=DIR = film strips of Torii's own moves, two rows per PNG: from the FRONT (top)
# and from the SIDE (bottom). cheer (a victory), levelup, idle, jump, fall (a drop from 5 m), start/stop, run-jump,
# dance; Bandit next to her for the cheer. 12 pictures per row; the camera stays put so hops and drops show.
extends Node

var dir := ""
var p: Node3D
var cam: Camera3D
var hud_layers: Array = []
var hud: Node
var home := Vector3.ZERO
var yaw0 := 0.0

func _ready() -> void:
	await get_tree().create_timer(4.0).timeout
	var hs := get_tree().root.find_children("*", "Hud", true, false)
	if hs.size(): hud = hs[0]; await get_parent().call("_dev_clear", hs[0])
	if SkyCycle.me: SkyCycle.me._pin_h = 13.0
	for e in get_tree().get_nodes_in_group("enemies"): e.queue_free()
	var sp := get_tree().root.find_children("*", "Spawner", true, false)
	if sp.size(): sp[0].enabled = false
	cam = Camera3D.new(); cam.fov = 34; p.get_parent().add_child(cam)
	home = p.global_position + Vector3(0, .1, 0); yaw0 = p.yaw
	hud_layers = get_tree().root.find_children("*", "CanvasLayer", true, false)
	var only := ""
	for a in OS.get_cmdline_user_args(): if a.begins_with("--dansonly="): only = a.substr(11)
	for m in ["cheer", "levelup", "idle", "jump", "fall", "startstop", "runjump", "dance"]:
		if only != "" and not (m in only.split(",")): continue
		for row in 2: await take(m, row)
		_stitch(m)
	print("DANSSHOTS done"); get_tree().quit()

var _rows := {}

# one row: front (0) or side (1)
func take(m: String, row: int) -> void:
	for _i in 6:
		if not Overlay.any(): break
		if hud: await get_parent().call("_dev_clear", hud)
		await get_tree().create_timer(.3).timeout
	p.global_position = home; p.yaw = yaw0; p.velocity = Vector3.ZERO; p.dance_t = 0.0
	await get_tree().create_timer(1.2).timeout
	var gap := 1.0 / 15.0
	var keys: Array = []
	var rel := 99
	match m:
		"cheer": p.dance_t = 1.8; gap = .15
		"levelup": p.dance_t = 5.2; gap = .4
		"idle": gap = .35
		"jump": keys = ["jump"]; gap = .1; rel = 4
		"fall": p.global_position = home + Vector3(0, 5, 0); gap = .08
		"startstop": keys = ["move_forward"]; gap = .1; rel = 5
		"runjump": keys = ["move_forward"]; gap = .1
		"dance": p.dance_t = 12.0; gap = .2
	var fixed := p.global_position
	if m == "fall": fixed = home
	for a in keys: Input.action_press(a)
	var out := Image.create(1440, 200, false, Image.FORMAT_RGB8)
	for i in 12:
		if m == "runjump" and i == 3: Input.action_press("jump")
		if m == "runjump" and i == 6: Input.action_release("jump")
		if m == "startstop" or m == "runjump": fixed = p.global_position
		_aim(fixed, row)
		for n in hud_layers: if is_instance_valid(n): (n as CanvasLayer).visible = false
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8)
		var h := im.get_height(); var w := int(h * 120.0 / 200.0)
		im = im.get_region(Rect2i((im.get_width() - w) / 2, 0, w, h)); im.resize(120, 200, Image.INTERPOLATE_BILINEAR)
		out.blit_rect(im, Rect2i(0, 0, 120, 200), Vector2i(i * 120, 0))
		if i == rel: for a in keys: Input.action_release(a)
		await get_tree().create_timer(gap).timeout
	for a in keys + ["jump"]: Input.action_release(a)
	_rows[row] = out

func _stitch(m: String) -> void:
	var img := Image.create(1440, 400, false, Image.FORMAT_RGB8)
	img.blit_rect(_rows[0], Rect2i(0, 0, 1440, 200), Vector2i.ZERO)
	img.blit_rect(_rows[1], Rect2i(0, 0, 1440, 200), Vector2i(0, 200))
	img.save_png(dir.path_join(m + ".png"))

func _aim(at: Vector3, row: int) -> void:
	var f: Vector3 = Vector3(-sin(yaw0), 0, -cos(yaw0))
	var r := Vector3(f.z, 0, -f.x)
	var d := (f if row == 0 else r)
	cam.global_position = at + d * 5.6 + Vector3(0, 1.3, 0)
	cam.look_at(at + Vector3(0, 1.05, 0)); cam.make_current()
