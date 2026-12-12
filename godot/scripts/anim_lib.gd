# 9.0 HAREKET: real motion clips. assets/anim/ual.json holds ~40 clips from Quaternius' Universal Animation
# Library 1 + 2 (CC0), baked by tools/anim/bake_ual.py: 15 poses a second (no in-betweens = the PS1 step), per
# pose the turn of 14 body parts away from a T-pose + the hip offset in leg lengths. A rig (Torii, the two NPC
# bases, people-shaped monsters; they all use the same bone names) "binds" a clip once: its own rest pose and
# leg length are folded in and the result is cached per rig, so playing it is just 13 bone writes.
# ToriiPose plays them (clip(), base()); this file only loads and fits them.
class_name AnimLib
extends RefCounted

const PATH := "res://assets/anim/ual.json"
const BONES := ["body", "pel", "head", "arm_m", "arm_p", "elb_m", "elb_p", "leg_m", "leg_p", "kn_m", "kn_p", "ft_m", "ft_p"]
const N := 14                       # 13 bones + how the weapon hand turns on its forearm
# loops where the lower foot belongs on the ground in every pose; the running ones are only levelled as a whole
const PLANTED := ["idle", "walk", "walkf", "talk", "phone", "fold", "no", "yes", "rail", "call", "stretch", "interact", "dance", "guard", "sa", "sar", "sb", "sbr",
	"sc", "heavy", "jab", "cross", "hook", "cast", "casti", "throw", "eat", "zidle", "zwalk", "zscratch", "carry", "hit", "hithead", "land"]
const STAND := ["idle", "talk", "fold", "no", "yes"]      # the library stands with its feet wide apart: bring them in
const SEATED := ["sit", "sittalk"]                        # hips stay at standing height, like the old sit pose (Npc.sit_at)
const LEVEL := ["jog", "sprint"]

class Clip:
	var n := 0                      # poses
	var d := 1.0                    # seconds
	var loop := false
	var sp := 0.0                   # ground speed (m/s) this loop was made for, on this rig
	var q: Array[Quaternion] = []   # n * N
	var pb := PackedVector3Array()  # body position per pose
	var pl := PackedVector3Array()  # leg_m, leg_p positions per pose (n * 2)

static var _raw := {}
static var _ok := false
static var _tried := false
static var _rigs := {}              # rig key -> {"rest": {...}, name: Clip}

static func ready() -> bool:
	if not _tried:
		_tried = true
		if "--noclips" in OS.get_cmdline_user_args(): return false        # dev: the coded poses, to compare
		var j = JSON.parse_string(FileAccess.get_file_as_string(PATH)) if FileAccess.file_exists(PATH) else null
		if j is Dictionary and j.has("clips"): _raw = j; _ok = true
		else: push_warning("AnimLib: no clips, the coded poses stay")
	return _ok

# a handle for this skeleton's proportions ("" = it can't wear the clips: the coded poses stay)
static func rig(sk: Skeleton3D) -> String:
	if not ready(): return ""
	var R := {}
	var key := ""
	for b in BONES:
		var i := sk.find_bone(b)
		if i < 0: return ""
		R[b] = sk.get_bone_global_rest(i).origin
		key += str((R[b] as Vector3).snappedf(.01))
	if not _rigs.has(key):
		var D: Dictionary = _raw["dirs"]
		var al := {}
		for s in ["m", "p"]:
			var mx := Vector3(-1 if s == "m" else 1, 1, 1)
			al["arm_" + s] = _turn(R["elb_" + s] - R["arm_" + s], _v(D["arm"]) * mx)
			al["elb_" + s] = _turn(R["elb_" + s] - R["arm_" + s], _v(D["elb"]) * mx)
			al["leg_" + s] = _turn(R["kn_" + s] - R["leg_" + s], _v(D["leg"]) * mx)
			al["kn_" + s] = _turn(R["ft_" + s] - R["kn_" + s], _v(D["kn"]) * mx)
		R["al"] = al
		_rigs[key] = {"rest": R}
	return key

static func _v(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
static func _turn(a: Vector3, b: Vector3) -> Quaternion: return Quaternion(a.normalized(), b.normalized())

static func clip(key: String, name: String) -> Clip:
	var c: Clip = _rigs[key].get(name)
	if c == null: c = _bind(_rigs[key]["rest"], name); _rigs[key][name] = c
	return c

static func _bind(R: Dictionary, name: String) -> Clip:
	var src: Dictionary = _raw["clips"][name]
	var raw := Marshalls.base64_to_raw(src["q"])
	var c := Clip.new()
	c.n = int(src["n"]); c.d = float(src["d"]); c.loop = int(src["l"]) == 1
	var al: Dictionary = R["al"]
	var hip: Vector3 = ((R["leg_m"] as Vector3) + (R["leg_p"] as Vector3)) * .5
	var W: Vector3 = R["pel"]
	var ll: float = hip.y - (R["ft_p"] as Vector3).y
	c.sp = float(src["sp"]) * ll
	c.q.resize(c.n * N); c.pb.resize(c.n); c.pl.resize(c.n * 2)
	var low := PackedFloat32Array(); low.resize(c.n)
	var o := 0
	for f in c.n:
		var G: Array[Quaternion] = []
		for k in N:
			G.append(Quaternion(raw.decode_s16(o), raw.decode_s16(o + 2), raw.decode_s16(o + 4), raw.decode_s16(o + 6)).normalized()); o += 8
		var ho := Vector3(raw.decode_s16(o), raw.decode_s16(o + 2), raw.decode_s16(o + 4)) / 8192.0 * ll; o += 6
		if name in STAND:
			G[1] = G[1].slerp(Quaternion.IDENTITY, .4); ho.x *= .5; ho.z *= .5
			for k in range(7, 11): G[k] = G[k].slerp(Quaternion.IDENTITY, .55)
			for k in range(11, 13): G[k] = G[k].slerp(Quaternion.IDENTITY, .35)
		if name in SEATED: ho = Vector3.ZERO
		var b := f * N
		var bi := G[0].inverse()
		var p0 := hip + ho - G[1] * hip                    # pelvis: x -> p0 + G1 * x
		var w2 := p0 + G[1] * W
		var pb := w2 - G[0] * W
		c.pb[f] = pb
		c.q[b] = G[0]; c.q[b + 1] = bi * G[1]; c.q[b + 2] = bi * G[2]
		low[f] = INF
		for i in 2:
			var s := "m" if i == 0 else "p"
			var au: Quaternion = G[3 + i] * al["arm_" + s]
			var el: Quaternion = G[5 + i] * al["elb_" + s]
			var lu: Quaternion = G[7 + i] * al["leg_" + s]
			var kn: Quaternion = G[9 + i] * al["kn_" + s]
			c.q[b + 3 + i] = bi * au; c.q[b + 5 + i] = au.inverse() * el
			c.q[b + 7 + i] = bi * lu; c.q[b + 9 + i] = lu.inverse() * kn; c.q[b + 11 + i] = kn.inverse() * G[11 + i]
			var hp: Vector3 = p0 + G[1] * (R["leg_" + s] as Vector3)
			c.pl[f * 2 + i] = bi * (hp - pb)
			var ank: Vector3 = hp + lu * ((R["kn_" + s] as Vector3) - (R["leg_" + s] as Vector3)) + kn * ((R["ft_" + s] as Vector3) - (R["kn_" + s] as Vector3))
			var ay: float = (R["ft_" + s] as Vector3).y
			for z in [-.06, .16]: low[f] = minf(low[f], (ank + G[11 + i] * Vector3(0, -ay, z)).y)
		c.q[b + 13] = (G[6] * (al["elb_p"] as Quaternion)).inverse() * G[13] * (al["elb_p"] as Quaternion)
	var lm := INF
	for f in c.n: lm = minf(lm, low[f])
	for f in c.n:
		if name in PLANTED: c.pb[f].y -= low[f]
		elif name in LEVEL: c.pb[f].y -= lm
	return c
