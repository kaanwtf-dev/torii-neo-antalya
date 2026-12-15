# 8.12 HIRSIZ GOBLİN: the loot goblin. Waist-high, flat green, bald, huge ears, smug half-shut eyes, a button nose, a
# grin as wide as his head and a lumpy sack of stolen coins. The Encounters director runs the event ("goblin"):
# 1-3 of them tiptoe up behind her (a thin giggle warns her), snatch a little lira, cackle and sprint off.
# Hit one or run into him and he drops the sack: everything comes back plus a bonus. This file is the body, the
# little poses, his voice lines and the dev runs; the rules (who steals what, the chase) are in encounters.gd.
# Dev: --encounter=goblin; --goblintest (headless, prints GOBLIN lines); --gobshots=DIR (pictures, then quits).
class_name LootGoblin
extends Node3D

const SKIN := Color("63a43c")          # the same family as HOCA (8.11), a little deeper
const SKIN_D := Color("47802c")
const INK := Color("1b2414")
const CLOTH := Color("7d5734")
const SACK := Color("b89465")
const GOLD := Color("ffd050")
static var _face: ImageTexture
static var _head: ArrayMesh
static var _hmat: StandardMaterial3D

var mode := "sneak"                    # sneak · grab · run · laugh · caught · idle
var t := randf() * 5.0
var share := 0                         # what's in his sack from her pocket
var st := 0.0                          # seconds since he stole
var lost := 0.0
var dir := Vector3.ZERO
var probe := 0.0
var look_t := 3.5                      # until the next stop to look back and laugh
var laugh_t := 0.0
var coin_t := 0.0
var say_t := 2.0
var hit := false                       # her weapon reached him (FriendlyHit -> thief_hit)
var out := false                       # caught or gone
var phase := randf() * TAU
var _b: Node3D
var _hd: Node3D
var _leg := []; var _kn := []; var _arm := []; var _el := []
var sack: Node3D

func _init() -> void:
	name = "LootGoblin"
	_build()

func _ready() -> void:
	add_to_group("friendly")           # her swings and shots reach him there; no HP, one hit is enough

func thief_hit(_d: Vector3) -> void: hit = true

func face_her(p: Vector3) -> void: rotation.y = atan2(p.x - global_position.x, p.z - global_position.z)

func on_map() -> void:
	set_meta("mm_color", Color("7dff5a")); set_meta("mm_size", 4.0); add_to_group("minimap")

# ---------------------------------------------------------------- the body (about 1.15 high, +z forward)
func _build() -> void:
	var M := MobModels
	_b = M.joint(self, "body", Vector3(0, .36, 0))
	M.ball(_b, .15, Vector3(0, .17, .01), SKIN).scale = Vector3(1.0, 1.15, .9)
	M.ball(_b, .155, Vector3(0, .05, 0), CLOTH).scale = Vector3(1.02, .72, .95)
	M.box(_b, Vector3(.08, .075, .012), Vector3(.06, .05, .146), Color("b5763a"), Vector3(0, .25, .12))      # the patch
	M.cyl(_b, .16, .16, .03, Vector3(0, .12, 0), Color("4a3320"), Vector3.ZERO, 8)                             # a rope belt
	for s in [-1, 1]:
		var lg := M.joint(_b, "leg", Vector3(.085 * s, .02, 0)); _leg.append(lg)
		M.cyl(lg, .075, .07, .15, Vector3(0, -.07, 0), CLOTH, Vector3.ZERO, 6)
		var kn := M.joint(lg, "kn", Vector3(0, -.17, 0)); _kn.append(kn)
		M.cyl(kn, .034, .028, .2, Vector3(0, -.07, 0), SKIN, Vector3.ZERO, 5)
		M.box(kn, Vector3(.09, .05, .19), Vector3(0, -.185, .05), SKIN)
		M.box(kn, Vector3(.1, .035, .05), Vector3(0, -.19, .155), SKIN_D)
		var ar := M.joint(_b, "arm", Vector3(.14 * s, .27, 0)); _arm.append(ar)
		M.cyl(ar, .032, .028, .2, Vector3(0, -.09, 0), SKIN, Vector3.ZERO, 5)
		var el := M.joint(ar, "el", Vector3(0, -.19, 0)); _el.append(el)
		M.cyl(el, .028, .026, .18, Vector3(0, -.08, 0), SKIN, Vector3.ZERO, 5)
		M.ball(el, .048, Vector3(0, -.19, 0), SKIN)
		for f in [-1, 0, 1]: M.box(el, Vector3(.018, .07, .018), Vector3(.027 * f, -.24, .01), SKIN_D)
	# the head: one low ball whose front half wears the face picture
	_hd = M.joint(_b, "head", Vector3(0, .33, .03))
	var hm := MeshInstance3D.new(); hm.mesh = _head_mesh(); hm.material_override = _hmat
	hm.position = Vector3(0, .2, 0); hm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _hd.add_child(hm)
	M.ball(_hd, .038, Vector3(0, .185, .235), SKIN_D)                                                          # a small button nose
	for s in [-1, 1]:
		var e := Node3D.new(); e.position = Vector3(.21 * s, .22, -.02); e.rotation = Vector3(0, .3 * s, -1.2 * s); _hd.add_child(e)
		var k := 1.18 if s > 0 else 1.0                                                                          # one ear is even bigger
		var o := M.cyl(e, .0, .13, .5 * k, Vector3(0, .2 * k, 0), SKIN, Vector3.ZERO, 6); o.scale.z = .3
		var i := M.cyl(e, .0, .08, .34 * k, Vector3(0, .17 * k, .028), SKIN_D, Vector3.ZERO, 6); i.scale.z = .2
	# the sack: lumpy, tied, coins peeking out of the top
	sack = M.joint(_b, "sack", Vector3(0, .24, -.25))
	M.ball(sack, .22, Vector3(0, 0, -.02), SACK).scale = Vector3(1.05, 1.1, .9)
	M.ball(sack, .13, Vector3(.14, -.08, -.06), SACK)
	M.ball(sack, .12, Vector3(-.13, .05, -.07), SACK)
	M.cyl(sack, .13, .07, .12, Vector3(0, .27, 0), SACK, Vector3.ZERO, 7)
	M.cyl(sack, .085, .085, .03, Vector3(0, .22, 0), Color("8a2f2a"), Vector3.ZERO, 7)
	M.box(sack, Vector3(.1, .1, .012), Vector3(.02, -.03, -.222), Color("8f6d44"), Vector3(0, 0, .2))
	for c in [[-.05, .34, .02, .5], [.05, .35, -.02, -.4], [0, .37, .03, .1], [.02, .33, -.07, .9]]:
		M.cyl(sack, .045, .045, .014, Vector3(c[0], c[1], c[2]), GOLD, Vector3(PI / 2, 0, c[3]), 8)

# face picture: 64x64 clean pixels, drawn once. Flat green, ink lines, lids, side-eye, the grin
static func _face_img() -> Image:
	var im := Image.create(64, 64, false, Image.FORMAT_RGB8); im.fill(SKIN)
	var white := Color("fbfaf0")
	for y in 64:
		for x in 64:
			var px := float(x); var py := float(y); var c := Color(0, 0, 0, 0)
			for i in 3:                                                          # forehead wrinkles
				var wy := 8.0 + i * 4.0 + sin((px - 32.0) * .33 + i) * 1.0
				if absf(px - 32.0) < 12.0 - i * 1.5 and absf(py - wy) < .7: c = SKIN_D
			for s: float in [-1.0, 1.0]:
				var ex := 32.0 + 11.5 * s; var ey := 27.5
				var dx := (px - ex) / 9.0; var dy := (py - ey) / 6.5; var q := dx * dx + dy * dy
				if q < 1.0:
					c = white
					var pu := Vector2(px - (ex + 2.4), py - (ey + 2.2))                # both look to the same side
					if pu.length() < 2.5: c = INK
					if py < ey - .2: c = SKIN_D                                         # heavy lids, half shut
					if absf(py - (ey + .2)) < 1.0: c = INK
					if q > .74: c = INK
				elif q < 1.5 and py > ey + 6.5 and absf(px - ex) < 6.0: c = SKIN_D     # a smug crease under the eye
				var by := 18.0 - (px - ex) * .1 * s + (1.5 if s < 0.0 else -1.0)          # brows, one up
				if absf(px - ex) < 8.0 and absf(py - by) < 1.1: c = INK
			var u := (px - 32.0) / 24.0                                            # the grin, a touch higher on one side
			if absf(u) <= 1.0:
				var top := 45.0 - 7.5 * u * u - 1.5 * u; var bot := 56.0 - 18.0 * u * u - 1.5 * u
				if py > top - 1.2 and py < bot + 1.2:
					c = INK
					if py > top + .6 and py < bot - .6 and absf(u) < .95:
						c = white
						if int(absf(px - 32.0)) % 7 == 3: c = Color("a9ad98")
			if Vector2(px - 8.5, (py - 35.0) * .8).length() < 4.0 and px < 9.0 or Vector2(px - 55.5, (py - 33.0) * .8).length() < 4.0 and px > 55.0: c = SKIN_D     # dimples
			if c.a > 0.0: im.set_pixel(x, y, c)
	return im

static func _head_mesh() -> ArrayMesh:
	if _head: return _head
	var im := _face_img(); im.generate_mipmaps(); _face = ImageTexture.create_from_image(im)
	_hmat = StandardMaterial3D.new(); _hmat.albedo_texture = _face; _hmat.roughness = 1.0
	_hmat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX; _hmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	var R := Vector3(.265, .23, .225)
	var at := func(a: float, b: float) -> Vector3: return Vector3(sin(a) * cos(b), sin(b), cos(a) * cos(b))
	var t_ := SurfaceTool.new(); t_.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 16; var m := 10
	for i in n:
		for j in m:
			var a0 := TAU * i / n; var a1 := TAU * (i + 1) / n
			var b0 := -PI / 2 + PI * j / m; var b1 := -PI / 2 + PI * (j + 1) / m
			var front := cos((a0 + a1) * .5) > 0.0
			for tri in [[at.call(a0, b0), at.call(a1, b1), at.call(a1, b0)], [at.call(a0, b0), at.call(a0, b1), at.call(a1, b1)]]:
				for p: Vector3 in tri:
					t_.set_normal((p / R).normalized())
					t_.set_uv(Vector2(.5 + p.x * .5, .5 - p.y * .5) if front else Vector2(.02, .02))
					t_.add_vertex(p * R)
	_head = t_.commit()
	return _head

# ---------------------------------------------------------------- the poses
func _process(dt: float) -> void:
	t += dt
	var L := [0.0, 0.0]; var K := [.15, .15]; var A := [0.0, 0.0]; var E := [-.4, -.4]; var Z := [.25, .25]
	var lean := 0.0; var hop := 0.0; var hy := 0.0; var hx := 0.0; var hz := 0.0; var sw := 0.0
	match mode:
		"sneak":                                  # on tiptoe: high slow knees, hunched, hands up like paws
			var s := sin(t * 5.0 + phase)
			for i in 2:
				var q := s if i == 0 else -s
				L[i] = -maxf(0.0, q) * 1.25 + minf(0.0, q) * -.3; K[i] = maxf(0.0, q) * 1.3 + .1
				A[i] = -1.25 + q * .15; E[i] = -1.5; Z[i] = .1
			lean = .38; hop = absf(s) * .04; hx = -.32; hy = sin(t * 1.7) * .25; sw = s * .06
		"grab":
			for i in 2: A[i] = -1.7; E[i] = -.15; Z[i] = .0
			lean = .5; hx = -.4; hop = .04
		"run", "laugh":
			if mode == "run":
				var s := sin(t * 19.0)
				for i in 2:
					var q := s if i == 0 else -s
					L[i] = -q * 1.15; K[i] = .35 + maxf(0.0, -q) * 1.2; A[i] = q * 1.1; E[i] = -1.2
				lean = .3; hop = absf(cos(t * 19.0)) * .07; sw = s * .16; hy = sin(t * 2.3) * .5
			else:                                 # he stops, points back at her and shakes with laughter
				var s := sin(t * 24.0)
				A = [-1.45, -.5]; E = [-.1, -1.9]; Z = [.05, .5]
				lean = -.14 + s * .04; hop = absf(s) * .035; hx = -.28 + s * .07; hz = sin(t * 5.0) * .14; sw = s * .05
		"caught":
			var s := sin(t * 30.0)
			for i in 2: A[i] = -2.9 + s * .12; E[i] = -.2; Z[i] = .35; L[i] = (s if i == 0 else -s) * .12
			lean = -.1; hz = s * .08
		_:
			Z = [.3, .3]; E = [-.5, -.5]; hop = sin(t * 2.5) * .006; hz = .06; hx = -.04
	var k := 1.0 - exp(-dt * 22.0)
	_b.position.y = .39 + hop; _b.rotation.x = lerpf(_b.rotation.x, lean, k)
	_hd.rotation = _hd.rotation.lerp(Vector3(hx, hy, hz), k)
	for i in 2:
		var sd := -1.0 if i == 0 else 1.0
		(_leg[i] as Node3D).rotation.x = lerpf(_leg[i].rotation.x, L[i] - lean, k); (_kn[i] as Node3D).rotation.x = lerpf(_kn[i].rotation.x, K[i], k)
		(_arm[i] as Node3D).rotation = (_arm[i] as Node3D).rotation.lerp(Vector3(A[i], 0, Z[i] * sd), k); (_el[i] as Node3D).rotation.x = lerpf(_el[i].rotation.x, E[i], k)
	if is_instance_valid(sack) and sack.get_parent() == _b: sack.rotation.z = sw; sack.scale.y = 1.0 + absf(sw) * .5

# who = a Sehir line list; noise = giggle / cackle / squeal (Audio.goblin); words = speak the line too
func say(who: String, noise := "", col := Color("c9ff9a"), life := 2.2) -> void:
	var ln := Sehir.line(who)
	if ln[0] != "" and Fx.me: Fx.me.label(global_position + Vector3(0, 1.75, 0), "\"%s\" (%s)" % [ln[0], ln[1]], col, life, true)
	if Audio.me: Audio.me.goblin(ln[0], global_position, noise)

func poof() -> void:
	if Fx.me: Fx.me.puff(global_position + Vector3(0, .6, 0), [Color("e8f0dc"), Color("b9d8a0"), Color("8f9a88")], 22, 1.6, 1.6, .9)
	Shops.sfx("woosh2", global_position)

# he lets go of the sack: it lands on the street with a burst of coins (returned so the event can tidy it up)
func drop_sack(to: Node3D) -> Node3D:
	var s := sack; var at := global_position - global_basis.z * .45 + Vector3(0, .2, 0)
	s.get_parent().remove_child(s); to.add_child(s); s.global_transform = Transform3D(Basis(Vector3.UP, rotation.y), at)
	if Fx.me: Fx.me.puff(at + Vector3(0, .4, 0), [GOLD, Color("fff0a8")], 18, 1.4, 2.6, .9)
	return s

static func coin(to: Node3D, at: Vector3) -> Node3D:
	var n := Node3D.new(); to.add_child(n); n.global_position = at
	MobModels.cyl(n, .13, .13, .035, Vector3(0, .16, 0), GOLD, Vector3(PI / 2, 0, 0), 8, true)
	return n

# ---------------------------------------------------------------- dev
static func _ready_city(E: Encounters) -> void:
	await E.get_tree().create_timer(3.0).timeout
	for i in 40:
		if Cutscene.busy(): Cutscene.me.end(true)
		E.hud.skip_say()
		if LevelUp.me: LevelUp.me.close_tip()
		await E.get_tree().process_frame
	if Spawner.me: Spawner.me.enabled = false
	for e in E.get_tree().get_nodes_in_group("enemies"): e.queue_free()

static func _go_on(E: Encounters, secs: float, until: Callable) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < secs * 1000.0:
		if until.call(): return true
		if Overlay.any() and E.ev.is_empty() == false:                         # a tip card from the test itself
			E.hud.skip_say()
			if LevelUp.me: LevelUp.me.close_tip()
			Overlay.reset()
		await E.get_tree().process_frame
	return until.call()

static func dev_test(E: Encounters) -> void:
	await _ready_city(E)
	var D := SaveBridge.data; var T := E.torii; var home := T.global_position; var bad := 0
	for c in [[10, 1], [20, 1], [100, 1], [5000, 1], [400, 3]]:                # lira she has, how many goblins
		T.global_position = home; await E.get_tree().physics_frame
		D["lira"] = c[0]; D["goblin_owed"] = 0; E.gob_n = c[1]; Overlay.reset()
		var ok := E.start("goblin")
		if c[0] < 20:
			print("GOBLIN lira=%d starts=%s (want false)" % [c[0], ok]); bad += int(ok); continue
		var took := func() -> bool: return not E.ev.is_empty() and int(E.ev.get("ph", 0)) == 1
		if not await _go_on(E, 25.0, took): print("GOBLIN lira=%d never stole" % c[0]); bad += 1; continue
		var stolen: int = E.ev["took"]; var low := Shops.lira()
		var right: bool = low == int(c[0]) - stolen and stolen >= 1 and stolen <= mini(60, ceili(int(c[0]) * .08)) and low >= 0 and int(D["goblin_owed"]) == stolen
		await E.get_tree().create_timer(.4).timeout
		for g in E.ev["g"]: (g as LootGoblin).hit = true
		await E.get_tree().create_timer(.3).timeout
		var won: int = Shops.lira() - low
		right = right and won > stolen and int(D["goblin_owed"]) == 0
		print("GOBLIN lira=%d n=%d stole=%d -> %d -> caught +%d (bonus %d) owed=%d %s" % [c[0], c[1], stolen, low, won, won - stolen, D["goblin_owed"], "OK" if right else "BAD"])
		bad += int(not right); E._end()
	# he gets away: the next one caught gives it back
	T.global_position = home; D["lira"] = 500; E.gob_n = 1; Overlay.reset(); E.start("goblin")
	await _go_on(E, 25.0, func() -> bool: return not E.ev.is_empty() and int(E.ev.get("ph", 0)) == 1)
	var first: int = E.ev.get("took", 0); var lo := 1 << 30; var t0 := Time.get_ticks_msec(); var far := 0.0
	while not E.ev.is_empty() and Time.get_ticks_msec() - t0 < 45000:
		if Overlay.any(): Overlay.reset()
		lo = mini(lo, Shops.lira())
		for g in E.ev["g"]: if is_instance_valid(g): far = maxf(far, (g as Node3D).global_position.distance_to(T.global_position))
		await E.get_tree().process_frame
	print("GOBLIN escaped after %.0f s, %.0f m away, owed=%d (stole %d) lowest=%d" % [(Time.get_ticks_msec() - t0) / 1000.0, far, D["goblin_owed"], first, lo])
	bad += int(int(D["goblin_owed"]) != first or first < 1 or not E.ev.is_empty())
	Overlay.reset(); E.start("goblin"); await E.get_tree().process_frame
	# and her real swing reaches him (before he steals anything)
	var g: LootGoblin = E.ev["g"][0]; g.global_position = T.global_position + T.facing() * 1.3
	T.combat._hits = {}; T.combat._connected = false; T.combat._strike(2.4, 1.1, 1.0, {})
	await E.get_tree().create_timer(.2).timeout
	var gout := (not is_instance_valid(g)) or g.out           # 10.7: a swing that knocks him out can free him inside the .2 s: that's a hit too
	print("GOBLIN next one hit by a swing: out=%s lira=%d owed=%d" % [gout, Shops.lira(), D["goblin_owed"]])
	bad += int(not gout or Shops.lira() <= 500 or int(D["goblin_owed"]) != 0)
	E._end(); print("GOBLIN bad=%d" % bad)
	E.get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)

static func dev_shots(E: Encounters, dir: String) -> void:
	await _ready_city(E)
	var T := E.torii; var tree := E.get_tree()
	SaveBridge.data["lira"] = 800; E.gob_n = 2
	if SkyCycle.me: SkyCycle.me._pin_h = 14.0
	for n in ["giggle", "cackle", "squeal"]:                                   # his voice, to listen to
		var y := Audio.Syn.new(); y.begin(4.0); y.goblin("Paralar benim!" if n == "cackle" else "Tamam, tamam, al!" if n == "squeal" else "", n); y.trim()
		y.to_wav().save_to_wav(dir.path_join("gob_voice_%s.wav" % n))
	for i in 60: await tree.process_frame
	var cam := Camera3D.new(); cam.fov = 50.0; E.world.add_child(cam)
	var layers := tree.root.find_children("*", "CanvasLayer", true, false)
	var snap := func(nm: String) -> void:
		await RenderingServer.frame_post_draw
		tree.root.get_texture().get_image().save_png(dir.path_join("gob_%s.png" % nm)); print("GOBSHOT ", nm)
	var at: Vector3 = T.global_position + T.facing() * 5.0; at.y = E._gy(at.x, at.z, at.y)
	var m := LootGoblin.new(); E.world.add_child(m); m.global_position = at; m.mode = "idle"
	m.rotation.y = atan2(-T.facing().x, -T.facing().z)
	var f := m.global_basis.z; var r := m.global_basis.x
	var shown := {}
	for l in layers: shown[l] = l.visible
	for v in [["face", f * 1.25 + r * .3 + Vector3(0, 1.0, 0), .9], ["body", f * 1.9 + r * 1.5 + Vector3(0, 1.1, 0), .62], ["back", f * -1.9 + r * 1.3 + Vector3(0, 1.3, 0), .62]]:
		cam.global_position = at + v[1]; cam.look_at(at + Vector3(0, v[2], 0)); cam.make_current()
		for l in layers: (l as CanvasLayer).visible = false
		for i in 20: await tree.process_frame
		await snap.call(v[0])
	m.queue_free()
	for l in layers: (l as CanvasLayer).visible = shown[l]
	E.start("goblin")
	# the sneak: seen from in front of her, so she and the two behind her are in the picture
	await _go_on(E, 15.0, func() -> bool: return E.ev.is_empty() or int(E.ev["ph"]) == 1 or (E.ev["g"][0] as Node3D).global_position.distance_to(T.global_position) < 3.2)
	if not E.ev.is_empty():
		var g: LootGoblin = E.ev["g"][0]; var d := (g.global_position - T.global_position).normalized()
		var sd := d.cross(Vector3.UP)
		cam.global_position = T.global_position + d * .5 + sd * 4.6 + Vector3(0, 1.5, 0); cam.look_at(T.global_position + d * 1.6 + Vector3(0, .8, 0)); cam.make_current()
		for i in 4: await tree.process_frame
		await snap.call("sneak")
		await _go_on(E, 15.0, func() -> bool: return int(E.ev["ph"]) == 1)
		await tree.create_timer(.35).timeout
		await snap.call("steal")
	# the escape, through the game's own camera
	(T.get("cam") as Camera3D).make_current()
	for k in 2:
		await tree.create_timer(1.2 if k == 0 else 1.6).timeout
		if E.ev.is_empty(): break
		var g: LootGoblin = E.ev["g"][0]; var d := g.global_position - T.global_position
		T.set("yaw", atan2(-d.x, -d.z)); T.set("pitch", -.12); T.snap_camera()
		for i in 3: await tree.process_frame
		await snap.call("escape%d" % k)
	if not E.ev.is_empty():
		var g: LootGoblin = E.ev["g"][0]; g.hit = true
		cam.global_position = g.global_position + g.global_basis.z * 2.6 + g.global_basis.x * 1.2 + Vector3(0, 1.4, 0); cam.look_at(g.global_position + Vector3(0, .7, 0)); cam.make_current()
		await tree.create_timer(.45).timeout
		await snap.call("caught")
	E._end(); cam.queue_free()
	tree.root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
