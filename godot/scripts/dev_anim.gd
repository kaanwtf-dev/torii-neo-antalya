# dev only (9.0): --animshots=DIR = film strips of the real game: she stands, runs, sprints, strafes, jumps, rolls,
# swings; Bandit; a few townspeople; monsters hitting. One PNG per move, 10 pictures 1/15 s apart, side camera.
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
	if hs.size(): hud = hs[0]
	if hs.size(): await get_parent().call("_dev_clear", hs[0])
	if SkyCycle.me: SkyCycle.me._pin_h = 13.0
	for e in get_tree().get_nodes_in_group("enemies"): e.queue_free()
	var sp := get_tree().root.find_children("*", "Spawner", true, false)
	if sp.size(): sp[0].enabled = false
	cam = Camera3D.new(); cam.fov = 36; p.get_parent().add_child(cam)
	home = p.global_position + Vector3(0, .1, 0); yaw0 = p.yaw - .22
	hud_layers = get_tree().root.find_children("*", "CanvasLayer", true, false)
	await strip("idle", p, [], 0.0, 4)
	await strip("run", p, ["move_forward"], .8, 1)
	await strip("sprint", p, ["move_forward", "sprint"], .8, 1)
	await strip("strafe", p, ["move_left"], .6, 1, 0.0)
	await strip("back", p, ["move_back"], .6, 1)
	await strip("jump", p, ["jump"], .0, 1)
	await strip("roll", p, ["move_forward", "roll"], .0, 1)
	for i in 3:
		var w := ["combo1", "combo2", "combo3"][i] as String
		await strip(w, p, ["attack"] , 0.0, 1, 1.0, i == 2)
	var b := Bandit.me
	if b:
		await strip("bandit_trot", b, ["move_forward"], .8, 1)
		await get_tree().create_timer(4.5).timeout
		await strip("bandit_sit", b, [], 0.0, 4)
	var k := 0
	for n in Npc.all:
		if is_instance_valid(n) and n.pose and n.mode in ["walk", "idle", "sit"] and n.global_position.distance_to(p.global_position) < 80.0:
			var key := "npc_%s" % n.mode
			if FileAccess.file_exists(dir.path_join(key + ".png")): continue
			await strip(key, n, [], 0.0, 2); k += 1
	for kind in ["keko", "zombie", "karen", "mummy"]:
		var fw := Vector3(-sin(p.yaw), 0, -cos(p.yaw))
		var e := Enemy.spawn(p.get_parent(), kind, p.global_position + fw * 7.0, p); e.dmg = 0; e.max_hp = 999; e.hp = 999
		await get_tree().create_timer(.8).timeout
		p.global_position = home; p.yaw = yaw0
		await strip("mob_" + kind, e, [], 0.0, 4, -1.0)
		e.queue_free()
	print("ANIMSHOTS done ", k); get_tree().quit()

func strip(nm: String, who: Node3D, keys: Array, wait: float, gap: int, side := 1.0, let_go := true) -> void:
	for _i in 6:                                   # tip cards / calls freeze the world: close them first
		if not Overlay.any(): break
		if hud: await get_parent().call("_dev_clear", hud)
		await get_tree().create_timer(.3).timeout
	if Overlay.any(): print("ANIMSHOT ", nm, " still frozen")
	if who == p and not nm.begins_with("combo"): p.global_position = home; p.yaw = yaw0; p.velocity = Vector3.ZERO
	if nm == "combo1": await get_tree().create_timer(.6).timeout
	for a in keys: Input.action_press(a)
	if wait > 0.0: await get_tree().create_timer(wait).timeout
	var out := Image.create(1600, 220, false, Image.FORMAT_RGB8)
	for i in 2:                                    # the camera swings round first
		_aim(who, side); await get_tree().process_frame
	for i in 10:
		_aim(who, side)
		for n in hud_layers: if is_instance_valid(n): (n as CanvasLayer).visible = false
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8)
		var h := im.get_height(); var w := int(h * 160.0 / 220.0)
		im = im.get_region(Rect2i((im.get_width() - w) / 2, 0, w, h)); im.resize(160, 220, Image.INTERPOLATE_NEAREST)
		out.blit_rect(im, Rect2i(0, 0, 160, 220), Vector2i(i * 160, 0))
		if i == 1 and (nm in ["jump", "roll"] or nm.begins_with("combo")): for a in keys: Input.action_release(a)
		await get_tree().create_timer(gap / 15.0).timeout
	out.save_png(dir.path_join(nm + ".png"))
	if let_go:
		for a in keys: Input.action_release(a)
		await get_tree().create_timer(.5).timeout

func _aim(who: Node3D, side: float) -> void:
	var f: Vector3 = who.global_transform.basis.z * (-1.0 if who == p else 1.0)
	var r := Vector3(f.z, 0, -f.x).normalized()
	cam.global_position = who.global_position + (r * side + f.normalized() * (.45 if side > 0 else 1.0)).normalized() * 5.2 + Vector3(0, 1.5, 0)
	cam.look_at(who.global_position + Vector3(0, 1.0, 0)); cam.make_current()
