# The city's life (8.3): one spot of street people (a vendor behind a cart, the çaycı with his tray, the balloon seller,
# the saz busker, two old men at a tea table, two kids with a ball, a shopkeeper in a door). The people are the game's
# own NPC bases (Npc, Kaan's NPC sheet), built only while Torii is near (a few per frame through the LifeHub) and freed
# when she walks away, so a far cell costs nothing. They say a Sehir line now and then when she passes (a speech
# bubble with the English). Their carts / stands / tables are batched props of the 60_life_people kinds; this node
# only holds the people and what they carry. +z = towards the passers-by.
extends Node3D

const HUB := preload("res://scripts/life/life_hub.gd")
const LOOK := preload("res://scripts/life/life_look.gd")
const BUILD_R := 40.0
const FREE_R := 58.0

var role := "cayci"
var seed := 1
var _men: Array = []            # [Npc, job]
var _held: Array = []           # [MeshInstance3D, Npc, side, offset]
var _ball: MeshInstance3D
var _music: AudioStreamPlayer3D
var _state := 0                 # 0 nothing, 1 queued, 2 built
var _chk := 0.0
var _talk_cd := 0.0
var _t := 0.0
var _kick := 0.0                # the kids' ball: 0..1 along its way, then back

# how far behind the middle of their stall a seller stands (8.4 fix: they stood inside the carts): the stall's back edge
# (the cart's push handles reach -.64, the flower stand -.28, the fish stall -.35) + half a body (.3) + some air
const BACK := {"kestane": 1.1, "misir": 1.1, "cicek": .85, "balik": .95}
const WHO := {"kestane": "kestaneci", "misir": "misirci", "cicek": "cicekci", "balik": "balikci", "cayci": "cayci",
	"balon": "balonci", "saz": "muzisyen", "cafe": "amca", "cocuk": "cocuk", "esnaf": "esnaf"}

func setup(r: String, sd: int) -> void:
	role = r; seed = sd
	_talk_cd = 3.0 + float(sd % 7)

func _process(dt: float) -> void:
	var h = HUB.me
	if h == null or h.torii == null: return
	_t += dt
	var d := Vector2(h.her.x - global_position.x, h.her.z - global_position.z).length()
	_chk -= dt
	if _chk <= 0.0:
		_chk = .5
		if _state == 0 and d < BUILD_R:
			_state = 1; HUB.later(_build)
		elif _state == 2 and d > FREE_R:
			_unbuild()
	if _state != 2 or d > 40.0: return
	_animate(dt, d, h)
	_talk_cd -= dt
	if _talk_cd <= 0.0 and d < 6.5:
		var top := global_position + Vector3(0, 2.35 if role != "cocuk" else 1.7, 0)
		if HUB.talk(top, WHO.get(role, "esnaf")): _talk_cd = randf_range(24.0, 40.0)
		else: _talk_cd = 2.0

# ---------------------------------------------------------------- building
func _person(kind: String, at: Vector3, yaw: float, sc := 1.0, k := 0) -> Npc:
	var h = HUB.me
	var n := Npc.new()
	add_child(n)
	n.setup(kind, "res://assets/npc/%s_%d.png" % [kind, posmod(seed + k * 5, 6)], sc, h.torii if h else null, posmod(seed * 37 + k * 977 + 11, 1 << 30))
	Npc.all.erase(n)                     # not one of the story's people: quests / tutors / cutscenes never pick them
	n.position = at; n.rotation.y = yaw
	n.mode = "still"
	return n

func _build() -> void:
	if not is_inside_tree() or _state != 1: return
	var rr := RandomNumberGenerator.new(); rr.seed = seed
	var woman := rr.randf() < .35
	match role:
		"kestane", "misir", "cicek", "balik":
			var n := _person("female" if woman and role != "kestane" else "male", Vector3(0, 0, -float(BACK[role])), 0.0)
			_men.append([n, "vendor"])
		"cayci":
			var n := _person("male", Vector3.ZERO, 0.0)
			_men.append([n, "tray"]); _hold(n, -1, Callable(LOOK, "tray_mesh"), "tray", Vector3(0, 0, 0))
		"balon":
			var n := _person("female" if woman else "male", Vector3.ZERO, 0.0)
			_men.append([n, "balloons"]); _hold(n, 1, Callable(LOOK, "balloons_mesh"), "balloons", Vector3(0, .05, 0))
		"saz":
			var n := _person("male", Vector3.ZERO, 0.0)
			_seat(n, .40)
			_men.append([n, "saz"]); _hold(n, -1, Callable(LOOK, "saz_mesh"), "saz", Vector3.ZERO)
			_music = AudioStreamPlayer3D.new(); _music.bus = "SFX"; _music.volume_db = -17.0
			_music.unit_size = 3.0; _music.max_distance = 24.0
			_music.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
			_music.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
			add_child(_music); _music.position = Vector3(0, 1.0, 0)
		"cafe":
			for s in [-1.0, 1.0]:
				var n := _person("male", Vector3(.62 * s, 0, 0), -PI * .5 * s, 1.0, 1 if s > 0 else 0)
				_seat(n, .40)
				_men.append([n, "sit"])
		"cocuk":
			for s in [-1.0, 1.0]:
				var n := _person("female" if (s > 0 and woman) else "male", Vector3(2.4 * s, 0, 0), -PI * .5 * s, .66, 2 if s > 0 else 0)
				_men.append([n, "kid"])
			_ball = MeshInstance3D.new(); _ball.mesh = _cached("ball", Callable(LOOK, "ball_mesh")); _ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(_ball)
		_:
			var n := _person("female" if woman else "male", Vector3.ZERO, 0.0)
			_men.append([n, "esnaf"])
	_state = 2

func _cached(key: String, make: Callable) -> Mesh:
	var h = HUB.me
	if h == null: return make.call()
	if not h.cache.has(key): h.cache[key] = make.call()
	return h.cache[key]

# sit this person on a stool `top` m high (the stool is part of the batched table / busker prop)
func _seat(n: Npc, top: float) -> void:
	var hips: float = Npc._hips.get(n.scene_kind, 1.0)
	n.position.y = top + .07 - hips * n.scale.y

func _hold(n: Npc, side: int, make: Callable, key: String, off: Vector3) -> void:
	var mi := MeshInstance3D.new(); mi.mesh = _cached(key, make)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_held.append([mi, n, side, off, key])

func _unbuild() -> void:
	for m in _men: if is_instance_valid(m[0]): (m[0] as Node).queue_free()
	for x in _held: if is_instance_valid(x[0]): (x[0] as Node).queue_free()
	if _ball: _ball.queue_free()
	if _music: _music.queue_free()
	_men.clear(); _held.clear(); _ball = null; _music = null
	_state = 0

# where a person's hand is right now (the elbow's pose carried on by one more forearm), in global space
func _hand(n: Npc, side: int) -> Vector3:
	var sk: Skeleton3D = n.pose.sk
	var s := "p" if side > 0 else "m"
	var bs: int = n.pose.b["arm_" + s]; var be: int = n.pose.b["elb_" + s]
	var sh_r := sk.get_bone_global_rest(bs).origin; var el_r := sk.get_bone_global_rest(be)
	var fore := el_r.basis.inverse() * (el_r.origin - sh_r)
	var E := sk.get_bone_global_pose(be)
	return sk.global_transform * (E.origin + E.basis * fore)

# ---------------------------------------------------------------- moving
func _animate(dt: float, d: float, h) -> void:
	var face_her: bool = d < 5.0 and h.calm()
	for m in _men:
		var n: Npc = m[0]
		if not is_instance_valid(n) or n.pose == null: continue
		var P: ToriiPose = n.pose
		match str(m[1]):
			"vendor":
				n._idle()
				P.arm(-1, -.75, 0, .05); P.elbow(-1, -.55)                    # a hand on the cart (it's a step in front of him)
				if fmod(_t + seed, 9.0) < 1.2: P.arm(1, -1.9, 0, -.3); P.elbow(1, -.3)   # waving the customers over
			"tray":
				n._idle()
				P.arm(-1, -.1, 0, .32); P.elbow(-1, -.2)
				if fmod(_t + seed, 11.0) < 1.0: P.arm(1, -.5, 0, 0); P.elbow(1, -1.4)
			"balloons":
				n._idle()
				P.arm(1, -1.5, 0, -.25); P.elbow(1, -.5)
			"saz":
				n._sit()
				P.arm(1, -.85, 0, -.55); P.elbow(1, -1.35)                     # fretting hand up the neck
				P.arm(-1, -.5 + sin(_t * 9.0) * .06, 0, .25); P.elbow(-1, -1.5)  # strumming
				P.head(.25, 0, .12)
			"sit":
				n._sit()
				if fmod(_t * .9 + float(seed % 5) + (2.0 if n.position.x > 0 else 0.0), 10.0) < 1.6:
					P.arm(-1, -1.0, 0, .1); P.elbow(-1, -1.2)                   # a sip of tea
			"kid":
				n._idle()
				P.arm(-1, .1, 0, .25); P.arm(1, .1, 0, -.25)
			_:
				n._idle()
				P.arm(-1, -.35, 0, .3); P.elbow(-1, -1.7); P.arm(1, -.35, 0, -.3); P.elbow(1, -1.7)   # arms folded
		if face_her and str(m[1]) != "kid":
			var to: Vector3 = n.to_local(h.her)
			P.head(0, clampf(atan2(to.x, to.z), -.9, .9))
	for x in _held:
		var mi: MeshInstance3D = x[0]; var n: Npc = x[1]
		if not is_instance_valid(n) or n.pose == null: continue
		var at := _hand(n, int(x[2]))
		var b := Basis(Vector3.UP, global_rotation.y)
		match str(x[4]):
			"saz": at = global_position + b * Vector3(.04, .95, .27); b = b * Basis(Vector3.BACK, .95) * Basis(Vector3.RIGHT, -.15)
			"balloons": b = b * Basis(Vector3.BACK, sin(_t * 1.3 + seed) * .06)
		mi.global_transform = Transform3D(b, at + x[3])
	if _music and _music.stream == null:
		var w = HUB.wav("saz")
		if w: _music.stream = w; _music.play()
	if _ball:
		_ball_kick(dt)

func _ball_kick(dt: float) -> void:
	_kick += dt * .55
	var leg := fposmod(_kick, 2.0)
	var u := leg if leg < 1.0 else 2.0 - leg               # 0 -> 1 -> 0: across and back
	var s := smoothstep(0.0, 1.0, u)
	_ball.position = Vector3(lerpf(-1.95, 1.95, s), absf(sin(u * PI)) * .35, sin(u * PI) * .3)
	_ball.rotation.z = -_kick * 8.0
	# the kid the ball is coming to kicks it back as it arrives
	for i in _men.size():
		var n: Npc = _men[i][0]
		if not is_instance_valid(n) or n.pose == null: continue
		var mine := u if i == 0 else 1.0 - u               # 0 = the ball is at my feet
		var k := clampf(1.0 - mine * 6.0, 0.0, 1.0)
		n.pose.leg(1, -k * .9); n.pose.knee(1, (1.0 - k) * .15 + k * .2)
