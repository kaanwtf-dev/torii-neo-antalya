# Torii's poses, ported from poseTorii() in the HTML game (ALPHA 7.2) — same numbers, same feel.
#
# The HTML rig had joint groups whose rest pose was arms DOWN; this model's rest pose is a T-pose.
# So every arm gets ARMS_DOWN first, then the old rotation on top; elbows get the old rotation
# expressed in the turned-down arm's frame (conjugated). Legs, body and head rest exactly as before.
# Rotations are three.js Euler 'XYZ' (R = Rx * Ry * Rz) — same axes in Godot (y up, +z = her front).
# Signs: arm/leg x < 0 = forward/up, knee > 0 and elbow < 0 fold, body x > 0 leans forward, body y < 0
# turns her weapon side (+x arm) through. 7.2's walk/idle/ride/dance/swing are untouched; the Godot moveset
# adds the 3 combo swings and the heavy wind-up/release (+ kick versions), slam, roll tuck, block, ledge hang/climb,
# hurt flinch, cast, eat, bike tumble/lie/get-up/wobble and the mouse-pitch lean. Those are drawn ON TOP of
# update() with a blend weight (w), so they ease in and out.
class_name ToriiPose
extends RefCounted

const ARMS_DOWN := 1.28            # radians from T-pose to hanging beside the hips

var sk: Skeleton3D
var b := {}                        # bone name -> index
var ph := 0.0                      # stride phase
var _down := {}                    # side -> Quaternion turning that arm down
var body_rest := Vector3.ZERO

# down: radians from the model's rest pose to arms hanging straight (Torii: T-pose -> 1.28; the NPC
# bases rest in an A-pose, so they pass their own, measured from the rig)
func _init(skeleton: Skeleton3D, down: float = ARMS_DOWN) -> void:
	sk = skeleton
	for n in ["body", "head", "arm_m", "arm_p", "elb_m", "elb_p", "leg_m", "leg_p", "kn_m", "kn_p"]:
		b[n] = sk.find_bone(n)
	_down[-1] = Quaternion(Vector3(0, 0, 1), down)         # the right arm (-x) swings down
	_down[1] = Quaternion(Vector3(0, 0, 1), -down)         # the left arm (+x)
	body_rest = sk.get_bone_rest(b["body"]).origin
	for n in ["pel", "ft_m", "ft_p"]: b[n] = sk.find_bone(n)          # 9.0: waist + feet (-1 on a rig without them)
	_lrest = {-1: sk.get_bone_rest(b["leg_m"]).origin, 1: sk.get_bone_rest(b["leg_p"]).origin}
	_rig = AnimLib.rig(sk)
	if _rig != "":
		for n in AnimLib.BONES: _bi.append(sk.find_bone(n))

static func eul(x: float, y: float = 0.0, z: float = 0.0) -> Quaternion:
	return Quaternion(Vector3.RIGHT, x) * Quaternion(Vector3.UP, y) * Quaternion(Vector3.BACK, z)

func _side(s: int) -> String:
	return "p" if s > 0 else "m"

# ---- the same little helpers poseTorii used ----
# w < 1 blends the new pose over whatever update() already put on that bone this frame, so the action
# poses (swings, block, cast...) ease in and out of the walk/idle instead of popping
var w := 1.0
func _rq(i: int, q: Quaternion) -> void:
	if w >= .999: sk.set_bone_pose_rotation(i, q)
	elif w > .001: sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i).slerp(q, w))
func leg(s: int, x: float, z: float = 0.0) -> void:
	var i: int = b["leg_" + _side(s)]
	_rq(i, eul(x, 0, z))
	if _rig != "": _rp(i, _lrest[s])
func knee(s: int, v: float) -> void:            # knees only fold backwards
	_rq(b["kn_" + _side(s)], eul(max(0.0, v)))
	if _rig != "": _rq(b["ft_" + _side(s)], Quaternion.IDENTITY)
func arm(s: int, x: float, y: float = 0.0, z: float = 0.0) -> void:
	_rq(b["arm_" + _side(s)], eul(x, y, z) * _down[s])
func elbow(s: int, v: float) -> void:           # elbows only fold forwards
	var d: Quaternion = _down[s]
	_rq(b["elb_" + _side(s)], d.inverse() * eul(min(0.0, v)) * d)
func body(x: float, y: float, z: float, lift: float = 0.0) -> void:
	_rq(b["body"], eul(x, y, z))
	if _rig != "": _rq(b["pel"], Quaternion.IDENTITY)
	var to := body_rest + Vector3(0, lift, 0)
	sk.set_bone_pose_position(b["body"], to if w >= .999 else sk.get_bone_pose_position(b["body"]).lerp(to, maxf(0.0, w)))
func head(x: float, y: float = 0.0, z: float = 0.0) -> void:
	_rq(b["head"], eul(x, y, z))

# ======== motion clips (9.0) ========
# clip(): one pose of an AnimLib clip, over whatever is on the bones (blend = w). base(): the looping body layer
# (idle / walk / run...) with a short cross-fade when the clip changes. Poses are never interpolated: 15 a second,
# and the fades move in the same steps. Everything above still works on top of them: arm(), head(), body()...
const FPS := 15.0
var _rig := ""                     # AnimLib's handle; "" = no clips for this rig, the coded poses play
var _bi: Array[int] = []           # AnimLib.BONES -> bone index
var _lrest := {}
var hand_q := Quaternion.IDENTITY  # how the weapon hand turns on its forearm (the player gives it to the weapon)
var _cur := ""
var _sq: Array[Quaternion] = []    # the pose we're fading away from
var _sp := PackedVector3Array()
var _ft := 1.0
var _fl := .14

var hand_w := 0.0                  # 0: the weapon hangs along her forearm (carried), 1: gripped, as the strike clips hold it
var lazy := false                  # crowds: skip the bone writes while the pose hasn't changed (15 a second is enough)
var _last := ""
var move_dir := 0.0                # which way she moves, seen from where she faces (the player sets it): + = to her left
var fidget_ok := false
var _tw := 0.0
var _still := 0.0
var _fid := -1
var _fid_t := 0.0
var _air := 0.0
var _land := 9.0
var _hard := .5                    # how deep the knees give when she lands
var _dip := 0.0                    # 9.9: landing on the move: the hips dip this much longer
var _gait := "jog"

static func grip() -> Quaternion: return Quaternion(Vector3.DOWN, Vector3(.42, 0, .9).normalized())
# the weapon holder's turn on the forearm this frame
func weapon_q() -> Quaternion:
	var carry := Quaternion(Vector3(0, 0, 1), ARMS_DOWN)
	return carry if hand_w <= .01 else carry.slerp(hand_q * grip(), minf(1.0, hand_w))

func has_clips() -> bool: return _rig != ""
func clip_len(name: String) -> float: return AnimLib.clip(_rig, name).d
func clip_speed(name: String) -> float: return AnimLib.clip(_rig, name).sp

func _rp(i: int, to: Vector3) -> void:
	if w >= .999: sk.set_bone_pose_position(i, to)
	elif w > .001: sk.set_bone_pose_position(i, sk.get_bone_pose_position(i).lerp(to, w))

# sec: seconds into the clip (loops wrap, one-shots hold their last pose). upper = only chest, arms and head
# (legs keep doing what they were doing)
func clip(name: String, sec: float, upper := false) -> void:
	var c := AnimLib.clip(_rig, name)
	var f: int
	if c.loop: f = posmod(int(floor(sec / c.d * c.n)), c.n)
	else: f = clampi(int(floor(sec * FPS + .001)), 0, c.n - 1)
	var o := f * AnimLib.N
	if upper:
		_chest(c.q[o])
		for k in range(2, 7): _rq(_bi[k], c.q[o + k])
	else:
		for k in 13: _rq(_bi[k], c.q[o + k])
		_rp(_bi[0], c.pb[f]); _rp(_bi[7], c.pl[f * 2]); _rp(_bi[8], c.pl[f * 2 + 1])
	hand_q = c.q[o + 13]

# false = nothing to draw (lazy)
func base(name: String, sec: float, dt: float, fade := .14) -> bool:
	w = 1.0; hand_w = 0.0
	if lazy and name == _cur and _ft >= _fl:
		var c := AnimLib.clip(_rig, name)
		var key := name + str(posmod(int(floor(sec / c.d * c.n)), c.n))
		if key == _last: return false
		_last = key
	if name != _cur:
		if _cur != "" and fade > 0.0:
			_sq.clear(); _sp.clear()
			for i in _bi: _sq.append(sk.get_bone_pose_rotation(i))
			for k in [0, 7, 8]: _sp.append(sk.get_bone_pose_position(_bi[k]))
			_ft = 0.0; _fl = fade
		else: _ft = 1.0; _fl = .1
		_cur = name
	clip(name, sec)
	if _ft < _fl:
		_ft += dt
		var k := 1.0 - clampf(ceilf(_ft * 30.0) / 30.0 / _fl, 0.0, 1.0)
		if k > 0.0:
			for i in 13: sk.set_bone_pose_rotation(_bi[i], sk.get_bone_pose_rotation(_bi[i]).slerp(_sq[i], k))
			var j := 0
			for i in [0, 7, 8]: sk.set_bone_pose_position(_bi[i], sk.get_bone_pose_position(_bi[i]).lerp(_sp[j], k)); j += 1
	return true

# p 0..1 of a move -> seconds into its clip, through a few [p, sec] keys: the strike lands when the hit window opens
static func _map(p: float, keys: Array) -> float:
	for i in range(1, keys.size()):
		if p <= keys[i][0]: return remap(p, keys[i - 1][0], keys[i][0], keys[i - 1][1], keys[i][1])
	return keys[-1][1]

# her walk / run / stand / air, from the clips (update() comes here when the rig can wear them)
func _move(dt: float, t: float, moving: bool, spd: float, air: bool, vy: float) -> void:
	if air:
		_air += dt; _still = 0.0; _fid = -1
		if vy > .5: base("jump", lerpf(.72, .3, clampf(vy / 7.4, 0.0, 1.0)), dt, .07)
		else: base("fall", t, dt, .16)
		_air_arms(vy, t)
		return
	# 9.9: a landing gives at the knees: a little for a hop, deep after a real drop; on the move only a dip
	if _air > .25: _land = 0.0; _hard = .95 if _air > 1.05 else (.6 if _air > .7 else .38); _dip = .16 if _air > .7 else .1
	_air = 0.0
	if _dip > 0.0:
		_dip -= dt
	if moving:
		_land = 9.0; _still = 0.0; _fid = -1
		if _gait == "jog" and spd > 8.6: _gait = "sprint"
		elif _gait == "sprint" and spd < 7.9: _gait = "jog"
		elif _gait != "walk" and spd < 1.9: _gait = "walk"
		elif _gait == "walk" and spd > 2.5: _gait = "jog"
		var d := move_dir                                        # sideways: hips and legs turn that way; backwards: the steps run in reverse
		var back := absf(d) > 1.9
		if back: d -= signf(d) * PI
		_tw = lerpf(_tw, clampf(d, -1.3, 1.3) * .8, minf(1.0, dt * 12.0))
		var c := AnimLib.clip(_rig, _gait)
		ph += TAU * clampf(spd / c.sp, .55, 1.65) / c.d * dt * (-1.0 if back else 1.0)
		base(_gait, ph / TAU * c.d, dt)
		_twist_legs(_tw)
		if _dip > 0.0: _body_y(-_dip * .55)
		return
	_tw = 0.0
	if _land < .5:
		_land += dt
		base("idle", t, dt, .05)
		var ln := .22 + _hard * .3                                # a hop is over fast, a drop stays down a moment
		w = _hard * (1.0 - smoothstep(ln * .35, ln, _land)); clip("land", .25 + _land * 1.6); w = 1.0
		return
	_still += dt
	base("idle", t, dt, .2)
	_breathe(t)
	if not calm: _wx_pend = ""                                             # 11.0.2: a fight started: the waiting gesture is dropped
	if not fidget_ok: _still = 0.0; _fid = -1; return
	_wx_pend_t -= dt
	if _wx_pend != "" and _wx_pend_t > 0.0 and _still >= .5 and _fid < 4:     # 11.0.1: a weather gesture that waited
		_fid = 4 if _wx_pend == "cold" else 5; _fid_t = 0.0; _wx_pend = ""
	if _fid < 0 and _still > 7.0: _fid = randi() % 4; _fid_t = 0.0
	if _fid >= 0: _fidget(dt, t)

# 9.9: standing still she breathes (chest and shoulders rise), shifts her weight and looks about a little
func _breathe(t: float) -> void:
	var br := sin(t * 1.7)
	var sh := sin(t * .45)
	var q0 := sk.get_bone_pose_rotation(_bi[0])
	w = 1.0; _chest(eul(-.025 * br, sh * .05, sh * .02) * q0)
	_body_y(br * .006 - absf(sh) * .012)
	for s in [-1, 1]:
		var ai: int = _bi[3 if s < 0 else 4]
		sk.set_bone_pose_rotation(ai, eul(0, 0, s * (br * .03 + .02)) * sk.get_bone_pose_rotation(ai))
	var hl := sin(t * .31) * .22 + sin(t * .83) * .06
	sk.set_bone_pose_rotation(_bi[2], eul(br * .02 - .02, hl, 0) * sk.get_bone_pose_rotation(_bi[2]))

func _body_y(d: float) -> void:
	sk.set_bone_pose_position(_bi[0], sk.get_bone_pose_position(_bi[0]) + Vector3(0, d, 0))

# 9.9: in the air the clips held her arms straight out like a T: they come in, up and loose instead
# (rising: up and back for the push; falling: out a little for balance, reaching down as she comes in)
func _air_arms(vy: float, t: float) -> void:
	var rise := clampf(vy / 7.4, -1.0, 1.0)
	w = .85
	var fl := sin(t * 9.0) * .06 * maxf(0.0, -rise)
	arm(-1, -.55 - rise * .5 + fl, 0, -.38 + rise * .12); arm(1, -.55 - rise * .5 - fl, 0, .38 - rise * .12)
	elbow(-1, -.75 - rise * .2); elbow(1, -.75 - rise * .2)
	w = 1.0

# ======== 9.9 the cheer: a victory ========
# a = seconds since it started, rest = seconds of it left; moving: the legs keep walking and only the arms cheer.
# A little crouch, a hop with both arms flung up, a soft landing, then two "YES!" fist pumps and a happy bounce.
const CHEER_T := 1.55
func cheer(a: float, rest: float, moving: bool, dt: float, t: float) -> void:
	if _rig == "": dance(t); return
	var out := smoothstep(0.0, .28, rest) * smoothstep(0.0, .3, CHEER_T + .25 - a)
	if not moving:
		base("idle", t, dt, .08)
		var cr := 0.0
		if a < .12: cr = a / .12
		elif a < .2: cr = 1.0 - (a - .12) / .08
		elif a > .46 and a < .66: cr = .75 * sin((a - .46) / .2 * PI)
		elif a > .7: cr = .3 * absf(sin((a - .7) * PI * 2.6))
		if cr > 0.0: w = cr * .45 * out; clip("land", .4); w = 1.0
		if a >= .2 and a < .48:
			var u := (a - .2) / .28
			_body_y(4.0 * u * (1.0 - u) * .26)
			w = sin(u * PI) * .9
			knee(-1, .75); knee(1, .5); leg(-1, -.35); leg(1, -.15)
			w = 1.0
	var up := 0.0                                  # 0 arms down .. 1 both flung up in a V
	if a < .12: up = -a / .12 * .4
	elif a < .62: up = smoothstep(.12, .24, a)
	else: up = 1.0 - smoothstep(.62, .78, a)
	w = absf(up) * out
	if up < 0.0:
		arm(-1, .45, 0, .1); arm(1, .45, 0, -.1); elbow(-1, -.7); elbow(1, -.7)
	elif up > 0.0:
		arm(-1, -2.7, 0, -.5); arm(1, -2.7, 0, .5); elbow(-1, -.25); elbow(1, -.25)
		head(-.22, 0, 0)
	if a >= .62:                                   # the fist pumps: her free (right) arm pulls down hard, twice
		var u := clampf((a - .62) / .7, 0.0, 1.0)
		var pump := absf(sin(u * PI * 2.0))
		w = smoothstep(.62, .74, a) * out
		arm(-1, -1.25 + pump * 1.05, 0, -.35 + pump * .15); elbow(-1, -1.95 - pump * .35)
		arm(1, -2.95 + pump * .15, 0, .15); elbow(1, -.1)
		head(.12 * pump - .1, .15, .06)
		_chest(eul(.08 * pump, -.12, 0) * sk.get_bone_pose_rotation(_bi[0]))
	w = 1.0

# standing around: folds her arms, has a look round, stretches, or a little dance to herself
func _fidget(dt: float, t: float) -> void:
	_fid_t += dt
	var ln: float = [5.0, 4.0, 2.4, 4.0, 3.2, 3.0][_fid]
	var u := _fid_t / ln
	if u >= 1.0: _fid = -1; _still = randf_range(-4.0, 1.0); return
	w = ceilf(env(u, .12, .15) * 6.0) / 6.0
	match _fid:
		0: clip("fold", t)
		1:
			var a := sin(u * TAU)
			_chest(eul(0, a * .3) * sk.get_bone_pose_rotation(_bi[0])); head(-.05, a * .75)
		2:
			_chest(eul(-.16)); head(-.35)
			arm(-1, -2.95, 0, .28); arm(1, -2.95, 0, -.28); elbow(-1, -.5); elbow(1, -.5)
		3: clip("dance", t)
		4:                                           # 11.0 cold: hugs herself, rubs her arms, a little shiver
			clip("fold", t)
			var k := w
			w = k * .45
			for sd in [-1, 1]: elbow(sd, -2.1 + sin(t * 9.0 + (0.0 if sd < 0 else PI)) * .3)
			w = k
			_chest(eul(.06, sin(t * 31.0) * .025) * sk.get_bone_pose_rotation(_bi[0])); head(.12, 0, sin(t * 29.0) * .03)
		5:                                           # 11.0 hot: fans her face with her hand, head tipped back
			var f := sin(t * 15.0)                   # 11.0.1: her free (left) hand; the weapon hand is put away meanwhile
			arm(-1, -1.95, 0, -.45 - f * .16); elbow(-1, -2.0 + f * .22)
			head(-.14, -.12)
	w = 1.0

# 11.0.1: while she hugs herself or fans her face her weapon is put away (the player hides the grip)
func weather_busy() -> bool: return fidget_ok and (_fid == 4 or _fid == 5)

# 11.0: Sacramento's real weather (RealWeather): "cold" or "hot" — only when she's standing about anyway
var _wx_pend := ""                 # 11.0.1: her line came while she was busy: the gesture waits up to 6 s for her to stand still
var _wx_pend_t := 0.0
var calm := true                   # 11.0.2: the player says no mob is near and no hit came or went in the last 8 s
func weather_gesture(kind: String) -> void:
	if kind == "": return
	if not calm: _wx_pend = ""; return                                   # 11.0.2: never in a fight, and not saved for later
	if not fidget_ok or _fid >= 0 or _still < .5: _wx_pend = kind; _wx_pend_t = 6.0; return
	_fid = 4 if kind == "cold" else 5; _fid_t = 0.0

# turn the chest to `to` (skeleton space) round the waist while the hips and legs stay where they are
# 11.0.2: attack / click / skill / roll / guard / lock-on: whatever she was doing with her hands stops this frame
func gesturing() -> bool: return _fid >= 0
func cancel_gesture() -> void:
	_fid = -1; _fid_t = 0.0; _still = 0.0; _wx_pend = ""; _wx_pend_t = 0.0
	if _cur != "": _fl = minf(_fl, .06)                                   # a quick blend out, no slow fade

func _chest(to: Quaternion) -> void:
	var q0 := sk.get_bone_pose_rotation(_bi[0])
	var q1 := q0.slerp(to, clampf(w, 0.0, 1.0))
	var W := sk.get_bone_rest(_bi[1]).origin
	var p0 := sk.get_bone_pose_position(_bi[0])
	var p1 := p0 + q0 * W - q1 * W
	var d := q1.inverse() * q0
	sk.set_bone_pose_rotation(_bi[0], q1); sk.set_bone_pose_position(_bi[0], p1)
	sk.set_bone_pose_rotation(_bi[1], d * sk.get_bone_pose_rotation(_bi[1]))
	for i in [7, 8]:
		sk.set_bone_pose_rotation(_bi[i], d * sk.get_bone_pose_rotation(_bi[i]))
		sk.set_bone_pose_position(_bi[i], q1.inverse() * (p0 + q0 * sk.get_bone_pose_position(_bi[i]) - p1))

# the hips and legs point `a` radians to the side (strafing), the chest only a little
func _twist_legs(a: float) -> void:
	if absf(a) < .02: return
	var q0 := sk.get_bone_pose_rotation(_bi[0])
	var all := eul(0, a)
	sk.set_bone_pose_rotation(_bi[0], all * q0); sk.set_bone_pose_position(_bi[0], all * sk.get_bone_pose_position(_bi[0]))
	w = 1.0; _chest(eul(0, a * .25) * q0)
	_rq(_bi[2], (eul(0, a * .25) * q0).inverse() * q0 * sk.get_bone_pose_rotation(_bi[2]))

func get_dt() -> float: return sk.get_process_delta_time() if sk.is_inside_tree() else .016

# undo what only the clips touch (the bike pose sets the old bones itself)
func _plain() -> void:
	_cur = ""; hand_w = 0.0
	if _rig == "": return
	for n in ["pel", "ft_m", "ft_p"]: sk.set_bone_pose_rotation(b[n], Quaternion.IDENTITY)
	for s in [-1, 1]: sk.set_bone_pose_position(b["leg_" + _side(s)], _lrest[s])

# ======== on the bike (8.5) ========
# Her hips sit on the saddle, her hands hold the grips and her feet stay on the pedals: the points come from the
# bike model itself (bike.glb faces +z, metres, origin on the ground), are turned into skeleton space through the
# bike's live transform (so lean, drift slide and bumps carry over), and each arm and leg is solved as a 2-bone
# chain (shoulder-elbow-hand, hip-knee-ankle). The torso leans forward just as far as her arms need to reach.
# crank_a = the bike's crank angle (its pedals turn with it); push 0..1 = how hard she is pedalling (bob + sway).
const BK_GRIP := BikeLook.GRIP      # the +x grip (her left hand); the right one is mirrored
const BK_SEAT := Vector3(0, 1.21, -.21)       # where the middle of her hip joints sits: the front half of the saddle
const BK_CRANK := Vector3(0, .5, .05)         # crank axle
const BK_PEDAL := Vector3(.135, .16, 0)        # pedal: out from the frame, crank arm length
const ARM_REACH := .9                          # shoulder-to-grip as a share of the full arm: elbows a little soft
var bike: Node3D                               # set by player.set_bike()
var _ikr := {}                                 # rest data, worked out once

func _ik_rest() -> void:
	var hip_l := sk.get_bone_rest(b["leg_p"]).origin
	_ikr["hip"] = Vector3(0, hip_l.y, hip_l.z)                  # midpoint of the hip joints, body space
	for s in [-1, 1]:
		var sd := _side(s)
		# the palm (centre of the grip) and the ankle in the lower bone's own frame (her model: hand tip x .895)
		_ikr["hand" + sd] = sk.get_bone_global_rest(b["elb_" + sd]).affine_inverse() * Vector3(s * .80, 1.71, -.01)
		_ikr["ank" + sd] = sk.get_bone_global_rest(b["kn_" + sd]).affine_inverse() * Vector3(s * .165, .085, -.07)
	var sh := sk.get_bone_rest(b["arm_p"]).origin
	_ikr["sh"] = sh
	_ikr["arm"] = sk.get_bone_rest(b["elb_p"]).origin.length() + (_ikr["handp"] as Vector3).length()

# a 2-bone chain: up (shoulder/hip) and lo (elbow/knee) turn so lo's tip lands on target; the joint bends toward pole.
# pg = up's parent in skeleton space (the body). Everything here is in skeleton space.
func _chain(up: int, lo: int, tip: Vector3, pg: Transform3D, target: Vector3, pole: Vector3) -> void:
	var ur := sk.get_bone_rest(up); var lr := sk.get_bone_rest(lo)
	var a := pg * ur.origin
	var l1 := lr.origin.length(); var l2 := tip.length()
	var d := target - a
	var dist := clampf(d.length(), absf(l1 - l2) + .01, l1 + l2 - .002)
	var dir := d.normalized()
	var c1 := clampf((l1 * l1 + dist * dist - l2 * l2) / (2.0 * l1 * dist), -1.0, 1.0)
	var bend := (pole - dir * pole.dot(dir)).normalized()
	var e := a + dir * (l1 * c1) + bend * (l1 * sqrt(1.0 - c1 * c1))
	var b0 := pg.basis * ur.basis
	var b1 := Basis(Quaternion((b0 * lr.origin).normalized(), (e - a).normalized())) * b0
	sk.set_bone_pose_rotation(up, (pg.basis.inverse() * b1).get_rotation_quaternion())
	var c0 := b1 * lr.basis
	var c2 := Basis(Quaternion((c0 * tip).normalized(), (a + dir * dist - e).normalized())) * c0
	sk.set_bone_pose_rotation(lo, (b1.inverse() * c2).get_rotation_quaternion())

func ride(t: float, bike_speed: float, lean: float, crank_a: float = 0.0, push: float = 0.0) -> void:
	w = 1.0; _plain()
	if bike == null or not is_instance_valid(bike) or not bike.is_inside_tree() or not sk.is_inside_tree():
		_ride_flat(t, bike_speed, lean); return
	if _ikr.is_empty(): _ik_rest()
	var to_sk := sk.global_transform.affine_inverse() * bike.global_transform    # bike space -> skeleton space
	var bb := to_sk.basis.orthonormalized()
	# bob: the hips rise a touch twice per crank turn while she pushes
	var seat := to_sk * (BK_SEAT + Vector3(0, absf(sin(crank_a)) * .018 * push, 0))
	var hip: Vector3 = _ikr["hip"]; var sh: Vector3 = _ikr["sh"]
	var g := [to_sk * Vector3(-BK_GRIP.x, BK_GRIP.y, BK_GRIP.z), to_sk * BK_GRIP]
	var want: float = _ikr["arm"] * ARM_REACH
	var bank := Quaternion(Vector3.BACK, lean * .18 + sin(crank_a) * .03 * push)   # into the turn, plus a little pedal sway
	var bq := bb.get_rotation_quaternion()
	# lean forward until both shoulders are close enough to their grips (bisection, 8 steps)
	var lo := .1; var hi := 1.15
	for _i in 8:
		var m := (lo + hi) * .5
		var q: Quaternion = bq * bank * eul(m)
		var p: Vector3 = seat - q * hip
		var far := maxf(((p + q * Vector3(-sh.x, sh.y, sh.z)) - g[0]).length(), ((p + q * sh) - g[1]).length())
		if far > want: lo = m
		else: hi = m
	var qb: Quaternion = bq * bank * eul(hi + minf(.06, absf(bike_speed) * .003))
	var pb: Vector3 = seat - qb * hip
	sk.set_bone_pose_rotation(b["body"], qb)
	sk.set_bone_pose_position(b["body"], pb)
	var bg := Transform3D(Basis(qb), pb)
	var cr := Vector3(0, BK_PEDAL.y, 0).rotated(Vector3.RIGHT, crank_a)
	for i in 2:
		var s := -1 if i == 0 else 1
		var sd := _side(s)
		_chain(b["arm_" + sd], b["elb_" + sd], _ikr["hand" + sd], bg, g[i], bb * Vector3(s * .75, -.6, -.3))
		var pedal: Vector3 = BK_CRANK + Vector3(s * BK_PEDAL.x, 0, 0) + (cr if s > 0 else -cr)
		_chain(b["leg_" + sd], b["kn_" + sd], _ikr["ank" + sd], bg, to_sk * (pedal + Vector3(0, .075, -.05)), bb * Vector3(s * .12, .25, 1.0))
	# her head comes back up to look down the road, and turns into the corner
	head(-hi * .78, lean * .7, -lean * .45)

# 7.2's onBike pose, kept as the fallback when there is no bike to hold on to
func _ride_flat(t: float, bike_speed: float, lean: float) -> void:
	var p := t * maxf(3.0, absf(bike_speed) * .9)
	leg(-1, -1.25 + sin(p) * .35); leg(1, -1.25 - sin(p) * .35)
	knee(-1, 1.5 - sin(p) * .5); knee(1, 1.5 + sin(p) * .5)
	arm(-1, -.85, 0, -.12); elbow(-1, -.35)
	arm(1, -.85, 0, .12); elbow(1, -.35)
	body(.34, -lean * .5, lean * 1.25, .42 + absf(sin(p)) * .02)
	head(0, lean * .7, -lean * .45)

# dancing (7.2's dancing branch): arms up, hips swaying, braids flying
func dance(t: float) -> void:
	var d := t * 11.0
	if _rig != "":                          # the clip's steps and hips; every other bar the hands go up
		base("dance", t * 1.15, get_dt())
		if fmod(t, 5.2) > 2.6:
			arm(-1, -2.75 + sin(d) * .3, 0, -.3); arm(1, -2.75 + cos(d) * .3, 0, .3); elbow(-1, -.9 + sin(d) * .4); elbow(1, -.9 + cos(d) * .4)
		return
	arm(-1, -2.7 + sin(d) * .5, 0, -.4 + sin(d * .5) * .3); arm(1, -2.7 + cos(d) * .5, 0, .4 - sin(d * .5) * .3)
	leg(-1, sin(d) * .25, sin(d) * .1); leg(1, -sin(d) * .25, -sin(d) * .1)
	elbow(-1, -1.5 + sin(d) * .5); elbow(1, -1.5 + cos(d) * .5)
	knee(-1, .35 + sin(d) * .3); knee(1, .35 - sin(d) * .3)
	body(0, sin(d * .5) * .4, sin(d) * .09, absf(sin(d)) * .14)
	head(0, -sin(d * .5) * .3, sin(d * .5) * .18)

# a weapon swing, on top of whatever she's doing (7.2's attack branch, non-kick): p = 0..1 through it
func swing(p: float) -> void:
	var ease := (p / .35) if p < .35 else (1.0 - (p - .35) / .65)
	arm(1, -2.6 + p * 2.4, 0, -.28)
	elbow(1, -1.35 * (1.0 - p) - .1)            # cocked back, then extends
	arm(-1, .5 * ease); elbow(-1, -.5 - .5 * ease)  # the other arm counterbalances
	knee(-1, .1 + .2 * ease); knee(1, .1 + .12 * ease)
	body(.10 * ease, -.34 * ease, 0)            # the whole torso swings through
	head(0, .2 * ease)

# moving: walking/running; spd: ground speed (m/s); air: not on the ground; vy: vertical speed
func update(dt: float, t: float, moving: bool, spd: float, air: bool, vy: float) -> void:
	w = 1.0
	if _rig != "": _move(dt, t, moving, spd, air, vy); return
	spd = min(9.0, spd)
	ph += (spd * 1.15 if moving else 0.0) * dt
	var w := ph
	var run := clampf(spd / 7.3, 0.0, 1.0)
	if moving:
		var amp := .42 + run * .34
		var armamp := .34 + run * .42
		var sw := sin(w)
		leg(-1, sw * amp, .03); leg(1, -sw * amp, -.03)
		# the knee folds on the back-swing and straightens as the foot reaches forward
		knee(-1, (.16 + run * .5) * max(0.0, -sin(w - .9)) + .06)
		knee(1, (.16 + run * .5) * max(0.0, -sin(w + PI - .9)) + .06)
		arm(-1, -sw * armamp, 0, .06 + run * .1)
		elbow(-1, -.25 - run * .55 - max(0.0, sw) * (.2 + run * .5))
		arm(1, sw * armamp, 0, -.06 - run * .1)
		elbow(1, -.25 - run * .55 - max(0.0, -sw) * (.2 + run * .5))
		body(run * .13, -sw * (.10 + run * .06), sw * (.02 + run * .03), absf(sw) * (.045 + run * .05))
		head(-run * .10, sw * (.10 + run * .06))
	else:
		var br2 := sin(t * 1.5)                 # breathing
		var sh := sin(t * .42)                  # slow weight shift
		leg(-1, 0, .02 + sh * .02); leg(1, 0, -.02 + sh * .02)
		knee(-1, .05 + max(0.0, sh) * .12); knee(1, .05 + max(0.0, -sh) * .12)
		arm(-1, br2 * .045, 0, .1 + sh * .05); elbow(-1, -.16 + br2 * .05)
		arm(1, sin(t * 1.5 + 1) * .045, 0, -.1 + sh * .05); elbow(1, -.16 + sin(t * 1.5 + 1) * .05)
		body(0, sh * .07, sh * .035, br2 * .014)
		head(0, -sh * .16, sh * .05)
	# airborne — legs tuck on the way up, reach for the ground on the way down
	if air:
		var rise := clampf(vy / 7.4, -1.0, 1.0)
		leg(-1, -.55 + rise * .3); leg(1, .4 - rise * .25)
		knee(-1, .95 - rise * .25); knee(1, .3)
		arm(-1, -1.15 - rise * .55, 0, .34); elbow(-1, -.55)
		arm(1, -1.15 - rise * .55, 0, -.34); elbow(1, -.55)
		body(-rise * .14, 0, 0, 0)

# ======== the Godot moveset (new; same rig, same helpers) ========
var spin := 0.0                    # extra turn of her whole model (spin kick) — the player applies it
var braid_max := .75               # how far the braids may swing out behind her (GearLook lowers it under a backpack)

# blend envelope: in over `fin`, out over the last `fout` of p (0..1)
static func env(p: float, fin := .1, fout := .3) -> float:
	return smoothstep(0.0, fin, p) * (1.0 - smoothstep(1.0 - fout, 1.0, p))

# the light combo: step 0 forehand slash, 1 rising backhand, 2 two-handed overhead finisher.
# p = 0..1 through the move; the strike itself is the fast middle part
# on = she's on the move: only the upper body swings, the legs keep running
const K_SA := [[0.0, 0.0], [.28, .14], [.55, .34], [1.0, .5]]
const K_SB := [[0.0, .04], [.28, .16], [.55, .34], [1.0, .55]]
const K_SC := [[0.0, .2], [.38, .62], [.6, .95], [1.0, 1.25]]
const K_DASH := [[0.0, .1], [.12, .25], [.6, .52], [1.0, .9]]
func combo(step: int, p: float, kick := false, on := false) -> void:
	if _rig != "" and not kick:
		spin = 0.0; w = env(p, .08, .3); hand_w = w
		match step:
			0: clip("sa", _map(p, K_SA), on)
			1: clip("sb", _map(p, K_SB), on)
			2: clip("sc", _map(p, K_SC), on)
			_: clip("sdash", _map(p, K_DASH), on)
		w = 1.0; return
	step = mini(step, 2) if step < 3 else 0
	w = env(p, .1, .32); spin = 0.0
	var s := smoothstep(.26, .48, p)
	if kick: _kick(step, p, s); w = 1.0; return
	match step:
		0:
			arm(1, lerpf(-1.1, -1.45, s), 0, lerpf(-1.3, .6, s)); elbow(1, lerpf(-1.1, -.15, s))
			arm(-1, lerpf(-.3, .5, s), 0, .3); elbow(-1, -.9)
			body(lerpf(.05, .14, s), lerpf(.55, -.6, s), -.05 * s, -.04 * s); head(0, lerpf(-.2, .25, s))
			leg(-1, -.38 * s); leg(1, .3 * s); knee(-1, .35 * s); knee(1, .2)
		1:
			arm(1, lerpf(-.35, -2.5, s), 0, lerpf(.75, -.95, s)); elbow(1, lerpf(-1.4, -.2, s))
			arm(-1, lerpf(.4, -.4, s), 0, .35); elbow(-1, -1.0)
			body(lerpf(.16, -.06, s), lerpf(-.5, .5, s), .06 * s, -.03); head(0, lerpf(.2, -.2, s))
			leg(1, -.3 * s); leg(-1, .26 * s); knee(1, .3 * s); knee(-1, .22)
		_:
			arm(1, lerpf(-2.95, -.35, s), 0, lerpf(-.15, -.1, s)); elbow(1, lerpf(-1.3, -.1, s))
			arm(-1, lerpf(-2.6, -.5, s), 0, lerpf(.2, .1, s)); elbow(-1, lerpf(-1.2, -.4, s))
			body(lerpf(-.18, .5, s), lerpf(.15, -.15, s), 0, lerpf(.06, -.12, s)); head(.25 * s)
			leg(-1, -.7 * s); knee(-1, .6 * s); leg(1, .45 * s); knee(1, .5 * s)
	w = 1.0

# bare hands: front snap kick, roundhouse with the other leg, spinning finisher (7.2's kick: chamber + snap)
func _kick(step: int, p: float, s: float) -> void:
	var ch := smoothstep(0.0, .28, p)              # the knee comes up first
	arm(-1, -1.2, 0, -.3); elbow(-1, -1.8); arm(1, -1.0, 0, .3); elbow(1, -1.8)   # guard up
	match step:
		0:
			leg(1, lerpf(-.2, -1.5, ch)); knee(1, lerpf(1.7, .1, s) * ch + .05); knee(-1, .18)
			body(-.15 * ch, 0, 0); head(.1)
		1:
			leg(-1, lerpf(-.2, -1.25, ch), .6 * s); knee(-1, lerpf(1.6, .15, s) * ch + .05); knee(1, .2)
			body(-.05, .45 * s, -.28 * ch); head(0, -.2 * s)
		_:
			leg(1, lerpf(-.3, -1.4, ch), .3); knee(1, lerpf(1.5, .1, s) * ch + .05); knee(-1, .22)
			body(-.12, 0, .2 * ch); spin = s * TAU

# heavy attack. Wind-up (held: charge 0..1 makes her tremble), then the release p 0..1
func heavy_wind(t: float, a: float, charge: float, kick := false) -> void:
	w = smoothstep(0.0, 1.0, a)
	var tr := sin(t * 60.0) * .03 * charge
	if _rig != "" and not kick:
		hand_w = w; clip("heavy", .2 + .14 * a)
		_chest(eul(-.12 * charge, .25 * charge, tr) * sk.get_bone_pose_rotation(_bi[0])); w = 1.0; return
	if kick:                                       # bare hands: guard up, kicking knee chambered high, torso wound back
		arm(-1, -1.2, 0, -.3); elbow(-1, -1.8); arm(1, -1.0, 0, .3); elbow(1, -1.8)
		leg(1, -1.15, .35); knee(1, 1.9); leg(-1, -.08); knee(-1, .3 + charge * .2)
		body(-.2, .5, tr, -.04 - charge * .05); head(.1, -.3)
		w = 1.0; return
	arm(1, -2.9, 0, -.55); elbow(1, -1.5); arm(-1, -2.7, 0, .5); elbow(-1, -1.4)
	body(-.22, .65, tr, -.06 - charge * .07); head(-.1, -.3)
	leg(-1, -.35); leg(1, .35); knee(-1, .45 + charge * .2); knee(1, .4 + charge * .2)
	w = 1.0
func heavy_go(p: float, kick := false) -> void:
	w = 1.0 - smoothstep(.62, 1.0, p)
	if _rig != "" and not kick:
		hand_w = w; clip("heavy", _map(p, [[0.0, .36], [.15, .47], [.37, .68], [1.0, .95]])); w = 1.0; return
	var s := smoothstep(0.0, .3, p)
	if kick:                                       # the snap: a roundhouse, the leg sweeps round from her side
		arm(-1, -1.2, 0, -.3); elbow(-1, -1.8); arm(1, lerpf(-1.0, .4, s), 0, .3); elbow(1, -1.4)
		leg(1, lerpf(-1.15, -1.45, s), lerpf(.35, .05, s)); knee(1, lerpf(1.9, .1, smoothstep(0.0, .22, p)) + .05)
		leg(-1, -.05); knee(-1, .25)
		body(lerpf(-.2, -.3, s), lerpf(.5, -.55, s), -.12 * s, -.06); head(0, lerpf(-.3, .3, s))
		w = 1.0; return
	arm(1, lerpf(-2.9, -.25, s), 0, lerpf(-.55, .15, s)); elbow(1, lerpf(-1.5, -.05, s))
	arm(-1, lerpf(-2.7, -.45, s), 0, .2); elbow(-1, -.3)
	body(lerpf(-.22, .55, s), lerpf(.65, -.55, s), 0, lerpf(-.06, -.16, s)); head(.2 * s)
	leg(-1, -.8 * s); knee(-1, .8 * s); leg(1, .55 * s); knee(1, .6 * s)
	w = 1.0

# jump attack: weapon overhead and knees tucked on the way down, then a deep crouch on impact (p 0..1)
func slam_air() -> void:
	arm(1, -3.0, 0, -.2); elbow(1, -.4); arm(-1, -2.8, 0, .2); elbow(-1, -.5)
	leg(-1, -1.0); leg(1, -.6); knee(-1, 1.6); knee(1, 1.3); body(-.1, 0, 0); head(.2)
func slam_land(p: float) -> void:
	w = 1.0 - smoothstep(.45, 1.0, p)
	arm(1, -.55, 0, -.1); elbow(1, -.1); arm(-1, -.4, 0, .5); elbow(-1, -.3)
	leg(-1, -1.0); leg(1, .3); knee(-1, 1.4); knee(1, 1.5); body(.6, 0, 0, -.35); head(.3)
	w = 1.0

# dodge roll: a tight tuck — the player flips the whole model round her hips
func roll(p := -1.0) -> void:
	if _rig != "" and p >= 0.0: base("roll", .16 + p * .94, get_dt(), .06); return      # the clip turns her over itself
	leg(-1, -1.7); leg(1, -1.6); knee(-1, 2.2); knee(1, 2.1)
	arm(-1, -1.4, 0, -.2); arm(1, -1.4, 0, .2); elbow(-1, -1.9); elbow(1, -1.9)
	body(.6, 0, 0, -.2); head(.6)

# guard up (hold Z): weapon arm across the front, the other arm covering, knees soft. k = blend 0..1
func block(k: float, on := false) -> void:
	w = k
	if _rig != "": hand_w = k; clip("guard", .55, on); arm(1, -1.5, 0, .75); elbow(1, -1.0); arm(-1, -1.1, 0, -.5); elbow(-1, -1.6); head(.05); w = 1.0; return
	arm(1, -1.55, 0, .95); elbow(1, -1.25); arm(-1, -1.25, 0, -.7); elbow(-1, -1.7)
	body(.12, -.15, 0, -.05); head(.1); leg(-1, -.2); leg(1, .15); knee(-1, .3); knee(1, .3)
	w = 1.0

# hanging off a ledge by both hands, then pulling herself up and over (p 0..1)
func ledge_hang(t: float) -> void:
	arm(-1, -3.0, 0, -.15); arm(1, -3.0, 0, .15); elbow(-1, -.25); elbow(1, -.25)
	leg(-1, .05 + sin(t * 3.0) * .1); leg(1, -.05 - sin(t * 3.0) * .1); knee(-1, .25); knee(1, .3)
	body(-.05, 0, 0); head(-.25)
func ledge_climb(p: float) -> void:
	var up := smoothstep(0.0, .55, p)
	var over := smoothstep(.5, 1.0, p)
	arm(-1, lerpf(-3.0, -.6, up), 0, -.2); arm(1, lerpf(-3.0, -.6, up), 0, .2)
	elbow(-1, lerpf(-.3, -1.6, up) * (1.0 - over) - .1); elbow(1, lerpf(-.3, -1.6, up) * (1.0 - over) - .1)
	leg(1, lerpf(0.0, -1.4, up) * (1.0 - over)); knee(1, lerpf(.3, 1.9, up) * (1.0 - over))
	leg(-1, .2 * up * (1.0 - over)); knee(-1, .3 + .6 * up * (1.0 - over))
	body(.35 * up * (1.0 - over * .8), 0, 0, -.1 * up * (1.0 - over)); head(.2 * up * (1.0 - over))

# a hit she didn't block: rocks back (p 0..1 through the flinch)
func flinch(p: float) -> void:
	w = 1.0 - smoothstep(.3, 1.0, p)
	if _rig != "": clip("hit", p * .3, true); w = 1.0; return
	body(-.32, .15, .08); head(-.35, 0, .1)
	arm(-1, -.5, 0, .5); arm(1, -.5, 0, -.5); elbow(-1, -.6); elbow(1, -.6)
	w = 1.0

# casting a skill: both hands pushed out, a little pulse (skills set the player's cast_t)
func cast(t: float, k := 1.0) -> void:
	w = k
	if _rig != "":
		clip("cast", .07 + fmod(t, .2), true); arm(-1, -1.55, 0, -.2); elbow(-1, -.2); w = 1.0; return
	arm(-1, -1.75, 0, -.25); arm(1, -1.75, 0, .25); elbow(-1, -.15); elbow(1, -.15)
	body(-.08, 0, 0, .04 + sin(t * 14.0) * .02); head(-.15)
	w = 1.0

# eating: hand to mouth, chewing nods
func eat(t: float, k := 1.0) -> void:
	w = k
	arm(1, -1.9, 0, .55); elbow(1, -2.3 + sin(t * 12.0) * .15)
	head(.12 + sin(t * 12.0) * .06); body(.05, 0, 0)
	w = 1.0

# off the bike (7.2's wipe): curled up flying, flat on her front, pushing herself back up (p 0..1)
func tumble(t: float) -> void:
	roll()
	arm(-1, -2.2 + sin(t * 26.0) * .6, 0, -.9); arm(1, -2.2 + cos(t * 26.0) * .6, 0, .9)
func lie() -> void:
	leg(-1, 0, .05); leg(1, 0, -.05); knee(-1, .1); knee(1, .15)
	arm(-1, -2.9, 0, -.25); arm(1, -2.9, 0, .25); elbow(-1, -.2); elbow(1, -.2)
	body(0, 0, 0); head(-.4)
func getup(p: float) -> void:
	var q := smoothstep(.25, 1.0, p)
	leg(-1, lerpf(-1.4, 0, q)); knee(-1, lerpf(1.9, .05, q)); leg(1, lerpf(.2, 0, q)); knee(1, lerpf(2.2, .05, q))
	arm(-1, lerpf(-1.2, 0, q), 0, .1); arm(1, lerpf(-1.2, 0, q), 0, -.1); elbow(-1, lerpf(-.4, -.16, q)); elbow(1, lerpf(-.4, -.16, q))
	body(lerpf(.7, 0, q), 0, 0, lerpf(-.3, 0, q)); head(lerpf(-.3, 0, q))
# 'zor tuttun!' — arms flailing while she fights to keep the bike up (k fades it out)
func wobble(t: float, k: float) -> void:
	w = clampf(k, 0.0, 1.0)
	arm(-1, -2.2 + sin(t * 30.0) * .6, 0, -.9); arm(1, -2.2 + cos(t * 30.0) * .6, 0, .9)
	elbow(-1, -.4); elbow(1, -.4)
	w = 1.0

# 7.2: her upper body leans with the mouse pitch so aiming reads on screen (added on top of the body bone)
func aim(pitch: float) -> void:
	var i: int = b["body"]
	if _rig != "": w = 1.0; _chest(eul(clampf(pitch * .3, -.18, .3)) * sk.get_bone_pose_rotation(i)); return
	sk.set_bone_pose_rotation(i, eul(clampf(pitch * .3, -.18, .3)) * sk.get_bone_pose_rotation(i))

# ======== braid swing (7.2's tor.braids) ========
# Her model is one mesh, but the braids down her back are their own island of it, skinned 100% to the head.
# braid_rig() gives that island one extra bone, "braid" (a child of the head, pivot at the top of the braids;
# the weights fade from the head at the top to the braid bone at the tips), on a COPY of her mesh and skin
# (Lory is built from the same glb and keeps the originals). At rest the bone does nothing, so she looks
# exactly the same. braids() swings it on a spring from how fast the braid tips move in her head's frame:
# running trails them back, side steps / turns / bike leans swing them sideways, falling lifts them,
# stops and landings bounce. They only swing away from her back, never into it. If anything about the mesh
# isn't what we expect, there's no braid bone and nothing changes.
var _br := -1                      # the braid bone (-1: no braid swing)
var _br_tip := Vector3.ZERO        # a point near the braid tips, in the head bone's space
var _br_prev := Vector3.ZERO
var _br_has := false
var _br_a := Vector2.ZERO          # x: swing back (+ = out behind her), y: sideways (+ = towards her +x)
var _br_v := Vector2.ZERO

func braid_rig(mi: MeshInstance3D) -> bool:
	var mesh := mi.mesh as ArrayMesh
	var skin := mi.skin
	if mesh == null or skin == null or mesh.get_surface_count() != 1 or sk.find_bone("braid") >= 0: return false
	var head_b := -1
	var named := false
	for i in skin.get_bind_count():
		if skin.get_bind_name(i) == &"head": head_b = i; named = true
		elif String(skin.get_bind_name(i)) == "" and skin.get_bind_bone(i) == b["head"]: head_b = i
	if head_b < 0: return false
	var arr := mesh.surface_get_arrays(0)
	var pos: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var wts: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var n := pos.size()
	if n == 0 or idx.is_empty() or bones.size() != wts.size() or bones.size() % n != 0: return false
	var per := bones.size() / n
	# islands of the mesh: joined by triangles and by vertices that sit on the same spot (UV seams)
	var par := []; par.resize(n)
	for i in n: par[i] = i
	for k in range(0, idx.size() - 2, 3):
		_join(par, idx[k], idx[k + 1]); _join(par, idx[k + 1], idx[k + 2])
	var spot := {}
	for i in n:
		var key := Vector3i((pos[i] * 10000.0).round())
		if spot.has(key): _join(par, i, spot[key])
		else: spot[key] = i
	# the braids = the one island that is all head (by its strongest weight) and hangs well below the head
	var head_y := skin.get_bind_pose(head_b).affine_inverse().origin.y
	var isl := {}
	for i in n:
		var r := _root(par, i)
		if not isl.has(r): isl[r] = {"v": [], "head": true, "lo": INF, "hi": -INF}
		var d: Dictionary = isl[r]
		d["v"].append(i); d["lo"] = minf(d["lo"], pos[i].y); d["hi"] = maxf(d["hi"], pos[i].y)
		var best := 0
		for j in per:
			if wts[i * per + j] > wts[i * per + best]: best = j
		if bones[i * per + best] != head_b: d["head"] = false
	var found := []
	for r in isl:
		if isl[r]["head"] and isl[r]["lo"] < head_y - .2: found.append(isl[r])
	if found.size() != 1: return false
	var br: Dictionary = found[0]
	var vs: Array = br["v"]
	var top: float = br["hi"]
	var ln: float = top - br["lo"]
	if vs.size() < 40 or vs.size() > 400 or ln < .25: return false
	var zs := 0.0; var zn := 0
	for i in vs:
		if pos[i].y > top - .06:
			zs += pos[i].z; zn += 1
	var piv := Vector3(0, top, zs / maxf(1, zn))     # mesh space: the top of the braids, centred
	# the bone (rest = the pivot in the head's frame) and its bind, on copies of the skin and mesh
	var hb := skin.get_bind_pose(head_b)
	var rest := Transform3D(Basis(), hb * piv)
	var nskin: Skin = skin.duplicate()
	var bind_i := nskin.get_bind_count()
	_br = sk.add_bone("braid")
	sk.set_bone_parent(_br, b["head"]); sk.set_bone_rest(_br, rest); sk.reset_bone_pose(_br)
	if named: nskin.add_named_bind("braid", rest.affine_inverse() * hb)
	else: nskin.add_bind(_br, rest.affine_inverse() * hb)
	for i in vs:
		var f := clampf((top - pos[i].y) / ln, 0.0, 1.0)    # 0 at the top (stays on her head) .. 1 at the tips
		for j in per:
			bones[i * per + j] = 0; wts[i * per + j] = 0.0
		bones[i * per] = head_b; wts[i * per] = 1.0 - f
		bones[i * per + 1] = bind_i; wts[i * per + 1] = f
	arr[Mesh.ARRAY_BONES] = bones; arr[Mesh.ARRAY_WEIGHTS] = wts
	var nm := ArrayMesh.new()
	nm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0)
	nm.surface_set_material(0, mesh.surface_get_material(0)); nm.surface_set_name(0, mesh.surface_get_name(0))
	mi.skin = nskin; mi.mesh = nm
	_br_tip = rest.origin + Vector3(0, -ln * .8, 0)
	print_verbose("ToriiPose: braid bone on %d vertices, %.2f long" % [vs.size(), ln])
	return true

func _root(par: Array, x: int) -> int:
	while par[x] != x:
		par[x] = par[par[x]]; x = par[x]
	return x
func _join(par: Array, a: int, c: int) -> void:
	par[_root(par, a)] = _root(par, c)

# every frame, after the body pose and the model's transform are set (the player calls it from _model_xf)
# after a teleport: forget where the tips were, so the jump doesn't fling them
func braid_reset() -> void:
	_br_has = false

# bike: on the bike they hang outward in corners and flutter in the wind (7.2's bike branch)
func braids(dt: float, t: float, bike := false) -> void:
	if _br < 0 or dt <= 0.0: return
	var hg := sk.global_transform * sk.get_bone_global_pose(b["head"])
	var tip := hg * _br_tip
	var d := tip - _br_prev if _br_has else Vector3.ZERO
	_br_prev = tip; _br_has = true
	if d.length() > 3.0: d = Vector3.ZERO               # a teleport (respawn, door, flight), not a ride: 3 m in one tick
	var v := (d / dt).limit_length(20.0)
	var hb := hg.basis.orthonormalized().inverse()
	var lv := hb * v                                    # in her head's frame: +z = where she faces, +x = her +x side
	var want := Vector2(clampf(lv.z * .075 - lv.y * .05, 0.0, .58) + sin(t * 1.3) * .03, clampf(-lv.x * .06, -.3, .3))
	if bike:
		var dn := hb * Vector3.DOWN                     # which way is down from her (leaning) head
		var fw := clampf(lv.z / 12.0, 0.0, 1.0)
		want.x += sin(t * 7.0) * .18 * fw               # wind flutter
		want.y = clampf(want.y + atan2(dn.x, -dn.y) * 2.0, -.33, .33)   # hang out of the corner, past straight down
	var left := minf(dt, .1)
	while left > 0.0:                                   # a bouncy spring (small steps keep it stable)
		var h := minf(left, 1.0 / 120.0); left -= h
		_br_v += ((want - _br_a) * 110.0 - _br_v * 10.0) * h
		_br_a += _br_v * h
	if _br_a.x < -.02: _br_a.x = -.02; _br_v.x = maxf(0.0, _br_v.x) * .3     # her back stops them
	if _br_a.x > braid_max: _br_a.x = braid_max; _br_v.x = minf(0.0, _br_v.x)
	if absf(_br_a.y) > .35: _br_a.y = signf(_br_a.y) * .35; _br_v.y = 0.0
	sk.set_bone_pose_rotation(_br, eul(_br_a.x, 0, _br_a.y))
