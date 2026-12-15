# 10.5.1 MERT: the 🔁 replay guy by HOME (quests.json QGIVERS "tekrar", "mert": true). Kaan: "he smokes cigarettes and
# farts. sometimes and laughs 'Buhah', flips his zippo, talks about cinema tarantino and tarantula etc".
# Built on the normal man base (NpcLook.roll hint "MERT" = his clothes); this adds what's his, on his bones:
# a thick moustache, a lit cigarette in the corner of his mouth (glowing tip, a thin smoke trail), a soft tan
# cigarette pack in his shirt pocket (plain colours, no brand), and a lighter in his right hand that flips open.
# 10.8: he sits on a white plastic café chair with a little table and a tulip glass of çay (sit_cafe), a bit away from HOME.
# Idle life (only while she's around): a drag now and then (the tip flares, then he blows smoke), the lighter
# click-click, and every so often a fart: a green puff behind him, a silly sound, and a "Buhah!" bubble.
class_name Mert
extends Node3D

var n: Npc
var tip: MeshInstance3D
var tip_mat: StandardMaterial3D
var lid: Node3D
var flame: MeshInstance3D
var mouth: Node3D
var butt: Node3D                  # behind his hips: where the fart comes out
var _smoke: Array = []            # own little pool: {m, v, life, max}
var _t := 0.0
var _wisp := 0.0
var _drag := 9.0
var _zip := 5.0
var _fart := 22.0
var _flare := 0.0
var _open := 0.0
var _blow := 0.0

static func dress(npc: Npc) -> Mert:
	var m := Mert.new(); m.name = "Mert"; npc.add_child(m); m.n = npc; m._build(); return m

# 10.8: a plain takeaway coffee in a man's right hand (Driver Anderson): white cup, a brown card sleeve, a white lid
static func coffee(npc: Npc) -> void:
	var sks := npc.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty(): return
	var sk: Skeleton3D = sks[0]
	if sk.find_bone("elb_m") < 0: return
	var ba := BoneAttachment3D.new(); ba.bone_name = "elb_m"; sk.add_child(ba)
	var h := Node3D.new(); h.transform = sk.get_bone_global_rest(sk.find_bone("elb_m")).affine_inverse(); ba.add_child(h)
	var cup := Node3D.new(); h.add_child(cup); cup.position = Vector3(-.47, 1.0, .07); cup.rotation = Vector3(0, 0, -.43)
	var mk := func(r0: float, r1: float, hh: float, y: float, c: Color):
		var mi := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = r1; cm.bottom_radius = r0; cm.height = hh; cm.radial_segments = 10
		mi.mesh = cm; mi.position.y = y; var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = 1.0; mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; cup.add_child(mi)
	mk.call(.032, .04, .13, 0.0, Color("f4f1ea"))           # the cup
	mk.call(.035, .04, .05, .0, Color("a8743e"))             # the card sleeve
	mk.call(.042, .042, .018, .072, Color("f8f8f4"))         # the lid

func _mat(c: Color, glow := 0.0, metal := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = .35 if metal else 1.0
	if metal: m.metallic = .8; m.metallic_specular = .8
	if glow > 0.0: m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = glow
	return m

func _box(parent: Node3D, size: Vector3, at: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = size; mi.mesh = b; mi.material_override = m
	mi.position = at; mi.rotation = rot; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi); return mi

# a node that follows a bone, with its children in the skeleton's rest space (like NpcLook._attach)
func _on_bone(sk: Skeleton3D, bone: String) -> Node3D:
	var ba := BoneAttachment3D.new(); ba.bone_name = bone; sk.add_child(ba)
	var h := Node3D.new(); h.transform = sk.get_bone_global_rest(sk.find_bone(bone)).affine_inverse(); ba.add_child(h)
	return h

func _build() -> void:
	var sks := n.find_children("*", "Skeleton3D", true, false)
	var K: Dictionary = NpcLook._kinds.get("male", {})
	if sks.is_empty() or K.is_empty(): return
	var sk: Skeleton3D = sks[0]
	var H: AABB = K.head; var T: AABB = K.torso
	var hs := H.size; var top := H.end.y; var hy := hs.y; var cx := H.get_center().x
	var mz: float = K.get("z_mouth", H.end.z - hs.z * .1)
	# --- the head: moustache + cigarette
	var hd := _on_bone(sk, "head")
	var hair := _mat(Color("2e2016"))
	# a thick Turkish moustache: a wide middle over the upper lip, the ends hanging down past the mouth corners
	_box(hd, Vector3(hs.x * .44, hy * .075, .045), Vector3(cx, top - hy * .665, mz + .016), hair)
	_box(hd, Vector3(hs.x * .2, hy * .05, .03), Vector3(cx, top - hy * .625, mz + .022), hair)
	for s in [-1, 1]:
		_box(hd, Vector3(hs.x * .1, hy * .14, .04), Vector3(cx + s * hs.x * .22, top - hy * .72, mz + .01), hair, Vector3(0, 0, s * .18))
	_box(hd, Vector3(hs.x * .22, hy * .025, .02), Vector3(cx, top - hy * .745, mz + .006), _mat(Color("7a3a30")))   # lower lip under it
	var cig := Node3D.new(); hd.add_child(cig)
	cig.position = Vector3(cx - hs.x * .1, top - hy * .75, mz + .014)
	cig.rotation = Vector3(.3, -.28, 0)               # out of the right corner, a bit down, a bit sideways
	_box(cig, Vector3(.022, .022, .032), Vector3(0, 0, .016), _mat(Color("d99a4e")))        # filter
	_box(cig, Vector3(.021, .021, .075), Vector3(0, 0, .069), _mat(Color("f4f1ea"), .25))   # paper
	tip_mat = _mat(Color("ff6a1a"), 2.2)
	tip = _box(cig, Vector3(.023, .023, .014), Vector3(0, 0, .112), tip_mat)
	_box(cig, Vector3(.018, .018, .006), Vector3(0, 0, .121), _mat(Color("8a8680")))       # a bit of ash
	mouth = Node3D.new(); hd.add_child(mouth); mouth.position = Vector3(cx, top - hy * .7, mz + .06)
	# --- the chest: a soft tan pack in his shirt pocket (his left, +x), two cigarettes peeking out
	var bd := _on_bone(sk, "body")
	var waist: float = K.hips + .04; var tl := T.end.y - waist
	var px := T.get_center().x + T.size.x * .21; var py := waist + tl * .7; var pz := T.end.z + .006
	var pk := Node3D.new(); bd.add_child(pk); pk.position = Vector3(px, py, pz); pk.rotation.z = -.06
	_box(pk, Vector3(.115, .14, .04), Vector3.ZERO, _mat(Color("e2b452")))                   # the soft pack, camel tan
	_box(pk, Vector3(.117, .03, .042), Vector3(0, .045, 0), _mat(Color("f2e6c8")))           # the cream top band
	_box(pk, Vector3(.117, .018, .042), Vector3(0, -.022, 0), _mat(Color("8a5a2a")))         # a brown stripe
	_box(pk, Vector3(.07, .03, .006), Vector3(-.012, .008, .022), _mat(Color("b07a32")))     # a plain label patch, no text
	for k in 2: _box(pk, Vector3(.02, .045, .02), Vector3(-.02 + k * .026, .085 + k * .008, 0), _mat(Color("f4f1ea")))
	var shirt := Color(NpcLook.MERT["body_c"]).darkened(.12)
	_box(pk, Vector3(.13, .065, .012), Vector3(0, -.045, .025), _mat(shirt))                 # the pocket in front of it
	# --- the right hand (-x): the lighter, held up along the forearm (the man base: elbow -.34/1.34, fingertips -.5/.98)
	var hn := _on_bone(sk, "elb_m")
	var zp := Node3D.new(); hn.add_child(zp)
	zp.position = Vector3(-.455, 1.05, .07); zp.rotation = Vector3(0, 0, -.43)
	var chrome := _mat(Color("c9ced6"), 0.0, true)
	_box(zp, Vector3(.05, .065, .028), Vector3.ZERO, chrome)
	lid = Node3D.new(); zp.add_child(lid); lid.position = Vector3(0, .033, -.014)        # the hinge at the back edge
	_box(lid, Vector3(.05, .028, .028), Vector3(0, .014, .014), chrome)
	flame = _box(zp, Vector3(.016, .04, .016), Vector3(0, .055, .004), _mat(Color("ffb22e"), 4.0))
	flame.visible = false
	butt = Node3D.new(); n.add_child(butt); butt.position = Vector3(0, 1.0, -.45)
	# a little smoke pool of his own (the shared Fx puffs scatter 30 cm: too much for one cigarette)
	var tex := GradientTexture2D.new(); tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(.5, .5); tex.fill_to = Vector2(1, .5); tex.width = 32; tex.height = 32
	var g := Gradient.new(); g.set_color(0, Color(1, 1, 1, 1)); g.set_color(1, Color(1, 1, 1, 0)); tex.gradient = g
	for i in 14:
		var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_texture = tex; m.albedo_color = Color(.86, .86, .9, 0)
		var q := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(.16, .16); q.mesh = qm
		q.material_override = m; q.visible = false; q.top_level = true; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(q); _smoke.append({"m": q, "v": Vector3.ZERO, "life": 0.0, "max": 1.0})
	_t = randf() * 3.0

# 10.8: Kaan: "make him sit on a plastic chair with turkish tea". A white plastic café chair, a small round
# plastic table in front of him, and a tulip glass of çay on a red-rimmed saucer. Built once beside him in the world.
const SEAT := .46
var cay: Node3D
func sit_cafe() -> void:
	var g := n.base_y
	n.mode = "sit"
	n.position.y = g + SEAT + .07 - float(Npc._hips.get(n.scene_kind, 1.0)) * n.scale.y
	butt.position = Vector3(0, float(Npc._hips.get(n.scene_kind, 1.0)) * .95, -.3)
	var f := Node3D.new(); f.name = "MertCafe"; n.get_parent().add_child(f)
	f.position = Vector3(n.position.x, g, n.position.z); f.rotation.y = n.rotation.y
	var white := _mat(Color("f2f0ea")); var leg := _mat(Color("e4e1d8"))
	# the chair: seat, four splayed legs, a slatted back behind him (-z)
	var c := Node3D.new(); f.add_child(c); c.position = Vector3(0, 0, -.05)
	_box(c, Vector3(.46, .045, .44), Vector3(0, SEAT - .02, 0), white)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			_box(c, Vector3(.04, SEAT, .04), Vector3(sx * .2, SEAT * .5 - .02, sz * .19), leg, Vector3(sz * -.08, 0, sx * .08))
	for k in 3: _box(c, Vector3(.44, .07, .03), Vector3(0, SEAT + .14 + k * .13, -.23 - k * .012), white, Vector3(-.12, 0, 0))
	for sx in [-1, 1]: _box(c, Vector3(.04, .42, .035), Vector3(sx * .21, SEAT + .2, -.235), white, Vector3(-.12, 0, 0))
	for sx in [-1, 1]: _box(c, Vector3(.04, .04, .36), Vector3(sx * .23, SEAT + .2, -.04), white)          # the armrests
	# the little table in front of him, at his right hand
	var t := Node3D.new(); f.add_child(t); t.position = Vector3(-.3, 0, .62)
	var top := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = .3; cm.bottom_radius = .29; cm.height = .035; cm.radial_segments = 16
	top.mesh = cm; top.material_override = white; top.position.y = .7; t.add_child(top)
	_box(t, Vector3(.05, .7, .05), Vector3(0, .35, 0), leg)
	for k in 4: _box(t, Vector3(.42, .03, .05), Vector3(0, .015, 0), leg, Vector3(0, k * PI / 4.0, 0))
	# çay: a saucer, the tulip glass (narrow waist), tea the colour of rabbit's blood, a sugar cube and a spoon
	cay = Node3D.new(); t.add_child(cay); cay.position = Vector3(.05, .72, 0)
	var cyl := func(r0: float, r1: float, h: float, y: float, m: Material) -> MeshInstance3D:
		var mi := MeshInstance3D.new(); var q := CylinderMesh.new(); q.top_radius = r1; q.bottom_radius = r0; q.height = h; q.radial_segments = 12
		mi.mesh = q; mi.material_override = m; mi.position.y = y; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; cay.add_child(mi); return mi
	cyl.call(.07, .075, .012, .006, _mat(Color("f6f4ee")))                  # the saucer
	cyl.call(.074, .076, .004, .013, _mat(Color("c0392b")))                 # its red rim
	var glass := StandardMaterial3D.new(); glass.albedo_color = Color(.95, .97, 1.0, .35); glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = .1; glass.metallic_specular = .9
	var tea := _mat(Color("a8361a")); tea.emission_enabled = true; tea.emission = Color("6a1a08"); tea.emission_energy_multiplier = .25
	cyl.call(.026, .02, .045, .036, tea)                                    # the tea, lower bulb
	cyl.call(.02, .027, .035, .075, tea)                                    # up to the waist and out again
	cyl.call(.03, .022, .05, .037, glass)                                   # the glass round it
	cyl.call(.022, .032, .055, .089, glass)
	_box(cay, Vector3(.014, .014, .014), Vector3(.05, .02, .02), white)                    # a sugar cube
	_box(cay, Vector3(.006, .004, .09), Vector3(-.045, .016, .0), _mat(Color("c9ced6"), 0.0, true), Vector3(0, .5, 0))   # the spoon
	# bump into them, don't walk through
	var sb := StaticBody3D.new(); f.add_child(sb)
	for b in [[Vector3(.5, .9, .5), Vector3(0, .45, -.05)], [Vector3(.6, .72, .6), Vector3(-.3, .36, .62)]]:
		var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = b[0]; cs.shape = bx; cs.position = b[1]; sb.add_child(cs)

func _puff(at: Vector3, v: Vector3, life: float, sz := 1.0) -> void:
	for p in _smoke:
		if p["life"] > 0: continue
		var q: MeshInstance3D = p["m"]; q.global_position = at; q.scale = Vector3.ONE * sz; q.visible = true
		p["v"] = v; p["life"] = life; p["max"] = life; return

func _near() -> bool:
	return is_instance_valid(n.torii) and n.global_position.distance_squared_to(n.torii.global_position) < 40.0 * 40.0

func _process(dt: float) -> void:
	if tip == null: return
	for p in _smoke:
		if p["life"] <= 0: continue
		p["life"] -= dt
		var q: MeshInstance3D = p["m"]
		if p["life"] <= 0: q.visible = false; continue
		q.global_position += p["v"] * dt; p["v"] *= 1.0 - .6 * dt
		q.scale += Vector3.ONE * .5 * dt
		q.material_override.albedo_color.a = .55 * p["life"] / p["max"]
	if not _near(): return
	_t += dt
	# the tip breathes; a drag makes it flare
	_flare = maxf(0.0, _flare - dt)
	tip_mat.emission_energy_multiplier = 1.8 + sin(_t * 3.1) * .4 + (5.0 * _flare)
	_wisp -= dt
	if _wisp <= 0.0:
		_wisp = .55
		_puff(tip.global_position + Vector3(0, .02, 0), Vector3(randf_range(-.04, .04), .32, randf_range(-.04, .04)), 1.8, .6)
	if _blow > 0.0:                                     # breathing out after a drag
		_blow -= dt
		if fmod(_blow, .12) < dt:
			var fwd := n.global_transform.basis.z.normalized()
			_puff(mouth.global_position, fwd * .7 + Vector3(randf_range(-.1, .1), .18, randf_range(-.1, .1)), 2.0, 1.2)
	_drag -= dt
	if _drag <= 0.0: drag()
	if _open > 0.0:
		_open -= dt
		lid.rotation.x = lerpf(lid.rotation.x, -1.9, minf(1.0, dt * 18.0))
		if _open <= 0.0: flame.visible = false; Audio.sfx("zippo", lid.global_position, .8, .9)
	else: lid.rotation.x = lerpf(lid.rotation.x, 0.0, minf(1.0, dt * 18.0))
	_zip -= dt
	if _zip <= 0.0: flip()
	_fart -= dt
	if _fart <= 0.0 and n.global_position.distance_to(n.torii.global_position) < 18.0: fart()

func drag() -> void:
	_drag = randf_range(8.0, 13.0); _flare = 1.1
	get_tree().create_timer(1.3).timeout.connect(func(): if is_instance_valid(self): _blow = .9)

func flip() -> void:
	_zip = randf_range(9.0, 16.0); _open = 1.1; flame.visible = true
	Audio.sfx("zippo", lid.global_position, .8)

func fart() -> void:
	_fart = randf_range(30.0, 55.0)
	if Fx.me: Fx.me.puff(butt.global_position, [Color("9be04a"), Color("b8f060"), Color("7cc83a")], 14, .7, .6, 2.0, .6)
	Audio.sfx("fart", butt.global_position)
	get_tree().create_timer(.45).timeout.connect(func():
		if not is_instance_valid(self): return
		Audio.sfx("buhah", n.global_position + Vector3(0, 1.8, 0))
		if Fx.me: Fx.me.label(n.global_position + Vector3(0, 2.75, 0), "Buhah! 😂", Color("c8ff8a"), 2.6, true))
