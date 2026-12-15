# 8.4 "everyone looks different": mix-and-match looks for the street people built from the two NPC bases (Npc).
# Seeded per person (same seed = same look when she comes back). No new textures: the outfit atlas is recoloured
# by one shared shader (cloth / hair / skin become clean flat palette colours per body part, through a per-kind
# vertex-colour mask: r legs, g torso, b arms, a head, none = skin: face, hands, neck), and the extra pieces (hair styles, hats,
# glasses, beards, bags, skirts) are box meshes with vertex colours on ONE shared material, merged into at most one
# mesh on the head bone and one on the body bone, cached by look so people who match share the mesh.
# Kaan, Torii, Bandit and anyone in a "_base" outfit never come through here.
class_name NpcLook

static var _shader: Shader
static var _piece_mat: StandardMaterial3D
static var _kinds := {}          # kind -> {mesh, head: AABB, torso: AABB, hips, knee, head_rest, body_rest}
static var _meshes := {}         # look key -> ArrayMesh

const SKIN := ["f0d4bc", "e6c4a6", "dcb48e", "cc9e76", "b88660", "a06e4a", "86583a", "6c462e"]
const HAIR := ["24201e", "3a2a20", "4e3424", "6b4a30", "8a6440", "b08850", "d4b06a", "7a3020"]
const GREY := ["9a9894", "bdbbb6", "dcdad4", "6e6c68"]
const TOPS := ["2c3e64", "56663a", "7a2c34", "c0963c", "e8e0cc", "2f6e6a", "8a8c90", "a8502e", "f2f0ea", "3a3a40", "4f6e94", "8aa088", "d87a6a", "5e4a78"]
const YOUNG_TOPS := ["e85a5a", "f0c040", "48a8d8", "70c070", "f08ab0", "ffffff", "8a68d0"]
const BOTTOMS := ["3c5a86", "2a2c34", "4a4c52", "b8a27a", "5c4630", "24304a", "7c7e84", "d8ccb0"]
const JACKETS := ["2a2626", "6a4a30", "26324a", "4e5636", "5a5c62", "8a3a2a", "c8b89a"]
const ACC := ["c03030", "2a2a30", "e8e0cc", "3a5a90", "c8a040", "3c6a3c", "7a2c34"]
const SCARF := ["7a2c34", "2c3e64", "c0963c", "56663a", "e8e0cc", "8a5a8a", "3a3a40", "c87850"]

# a look: everything the person wears, from the seed. kind "male"/"female"; sc < .8 = a kid; hint from a name.
# 10.5.1 MERT (mert.gd): his own clothes; the moustache, cigarette, pack and lighter come from mert.gd
const MERT := {"age": "adult", "build": 2, "h": 1.02, "skin": "dcb48e", "hair": "short", "hair_c": "24201e", "hat": "", "glasses": "",
	"beard": "", "bag": "", "coat": "", "body_c": "7a2c34", "arms_c": "7a2c34", "legs_c": "24304a", "skirt": "", "stoop": 0.0, "slow": 1.0}

static func roll(kind: String, look: int, sc: float, hint := "") -> Dictionary:
	var r := RandomNumberGenerator.new(); r.seed = hash(look * 7919 + (1 if kind == "female" else 0))
	var man := kind == "male"
	var kid := sc < .8
	var age := "kid" if kid else ("old" if r.randf() < .2 else ("young" if r.randf() < .35 else "adult"))
	if hint.contains("TEYZE") or hint.contains("AMCA") or hint.contains("DEDE") or hint.contains("NİNE") or hint.contains("KAPTAN"): age = "old"
	var L := {"age": age, "man": man}
	L.build = r.randi() % 3 if not kid else 1                                   # 0 slim, 1 average, 2 broad
	L.h = r.randf_range(.92, 1.08) if not kid else r.randf_range(.95, 1.05)
	var skin := r.randi() % SKIN.size()
	L.skin = SKIN[skin]
	var hair_c: String = HAIR[r.randi() % HAIR.size()]
	if age == "old": hair_c = GREY[r.randi() % GREY.size()]
	elif age == "adult" and r.randf() < .12: hair_c = GREY[r.randi() % 2]
	if hint.contains("BLONDE") or hint.contains("COUSIN"): hair_c = "e0c478"          # 10.8: every cousin is blonde (the word is gone from their names)
	# hair: short long bun ponytail curly bald scarf
	var hs := "short"
	if man:
		var x := r.randf()
		var bald_p := .35 if age == "old" else (.0 if kid else .1)
		hs = "bald" if x < bald_p else ("curly" if x < bald_p + .14 else ("long" if x < bald_p + .2 and age != "old" else "short"))
	else:
		var x := r.randf()
		var scarf_p := .4 if age == "old" else (.0 if kid else .14)
		hs = "scarf" if x < scarf_p else ["long", "bun", "ponytail", "curly", "short", "long", "ponytail"][r.randi() % 7]
	L.hair = hs; L.hair_c = hair_c
	if hs == "scarf": L.scarf_c = SCARF[r.randi() % SCARF.size()]
	# clothes: top, sleeves (vest = arms show the shirt), trousers or a skirt
	var tops: Array = TOPS + (YOUNG_TOPS if age == "young" or kid else [])
	var top: String = tops[r.randi() % tops.size()]
	var under: String = TOPS[r.randi() % TOPS.size()]
	var wear := r.randf()
	L.coat = "jacket" if wear < .22 and not kid else ("vest" if wear < .34 and not kid else "")
	if L.coat == "jacket": L.body_c = JACKETS[r.randi() % JACKETS.size()]; L.arms_c = L.body_c; L.shirt = top
	elif L.coat == "vest": L.body_c = JACKETS[r.randi() % JACKETS.size()]; L.arms_c = under
	else: L.body_c = top; L.arms_c = top
	L.legs_c = BOTTOMS[r.randi() % BOTTOMS.size()]
	L.skirt = ""
	if not man and r.randf() < (.6 if age == "old" else .38):
		L.skirt = (TOPS + BOTTOMS)[r.randi() % (TOPS.size() + BOTTOMS.size())]
		L.long = age == "old" or r.randf() < .3
		L.legs_c = ["2a2c34", "4a3c38"][r.randi() % 2] if r.randf() < .4 else "skin"
	# pieces
	var hat_p := .1 if kid else (.24 if man else .1)
	L.hat = "" if hs == "scarf" or r.randf() > hat_p else (["cap", "flat", "beanie"][r.randi() % 3] if man else ["sun", "beanie", "cap"][r.randi() % 3])
	if age == "old" and man and L.hat != "" and r.randf() < .6: L.hat = "flat"
	L.hat_c = ACC[r.randi() % ACC.size()] if L.hat != "flat" else ["4a4c52", "5c4630", "3a3a40"][r.randi() % 3]
	var g := r.randf()
	L.glasses = "glasses" if g < (.4 if age == "old" else (.04 if kid else .14)) else ("sun" if g < (.5 if age == "old" else (.08 if kid else .27)) else "")
	L.beard = ""
	if man and not kid and age != "young":
		var b := r.randf()
		L.beard = "beard" if b < .24 else ("stache" if b < .5 else "")
	elif man and age == "young" and r.randf() < .2: L.beard = "beard"
	var bg := r.randf()
	L.bag = "backpack" if bg < (.35 if age == "young" or kid else .1) else ("bag" if bg < (.42 if age == "young" else .3) and not kid else "")
	L.bag_c = ([JACKETS, ACC][r.randi() % 2] as Array)[r.randi() % 7]
	L.stoop = r.randf_range(.18, .3) if age == "old" else 0.0
	L.slow = r.randf_range(.72, .85) if age == "old" else (1.08 if age == "young" else 1.0)
	if hint == "MERT": L.merge(MERT, true)
	for k in LOOKS: if hint.contains(k): L.merge(LOOKS[k], true)        # 10.8: batch G people whose name says who they are
	return L

# 10.8 (Kaan's batch G): ANDERSON a sharp navy suit (his coffee cup: Npc.from_people), DR. AHMED KAAN a man in a
# white doctor's coat with glasses, SAİME TEYZE an older Turkish auntie in a headscarf and a long skirt, KATIE an adult
# woman (Torii's college friend), long hair, a shoulder bag
const LOOKS := {
	"ANDERSON": {"age": "adult", "build": 1, "coat": "jacket", "body_c": "26324a", "arms_c": "26324a", "shirt": "e8e0cc", "legs_c": "26324a",
		"hair": "short", "hair_c": "3a2a1e", "hat": "", "glasses": "", "beard": "", "bag": "", "skirt": "", "stoop": 0.0, "slow": 1.0},
	"AHMED KAAN": {"age": "adult", "coat": "jacket", "body_c": "f2f2ee", "arms_c": "f2f2ee", "shirt": "8fb3d8", "legs_c": "2a2c34",
		"hair": "short", "hair_c": "2a221c", "hat": "", "glasses": "glasses", "beard": "stache", "bag": "", "skirt": ""},
	"SAİME": {"age": "old", "hair": "scarf", "scarf_c": "8a5a8a", "hat": "", "coat": "", "body_c": "5c4630", "arms_c": "5c4630",
		"skirt": "7c7e84", "long": true, "glasses": "glasses", "bag": "bag", "bag_c": "2a2a30"},
	"KATIE": {"age": "young", "hair": "long", "hair_c": "8a5a34", "hat": "", "coat": "", "body_c": "e88aa8", "arms_c": "e88aa8",
		"legs_c": "3c5a86", "skirt": "", "glasses": "sun", "bag": "bag", "bag_c": "c8a040", "stoop": 0.0, "slow": 1.0},
}


# apply a look to a freshly built person. model = the base's instance, tex = its outfit texture.
static func dress(n: Node3D, model: Node3D, sk: Skeleton3D, kind: String, tex: Texture2D, L: Dictionary) -> ShaderMaterial:
	var K := _kind(kind, model, sk)
	if K.is_empty(): return null
	if not _shader: _shader = load("res://scripts/npc_look.gdshader")
	var m := ShaderMaterial.new(); m.shader = _shader
	m.set_shader_parameter("tex", tex)
	var skin := Color(L.skin)
	m.set_shader_parameter("skin", skin)
	m.set_shader_parameter("c_legs", skin.darkened(.05) if L.legs_c == "skin" else Color(L.legs_c))
	m.set_shader_parameter("c_body", Color(L.body_c))
	m.set_shader_parameter("c_arms", Color(L.arms_c))
	var hc := skin.darkened(.08) if L.hair == "bald" else (Color(L.scarf_c) if L.hair == "scarf" else Color(L.hair_c))
	m.set_shader_parameter("c_hair", hc)
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).mesh = K.mesh
		(mi as MeshInstance3D).material_override = m
	# build + height (sit_at / bustle read scale.y after this, so seats still line up)
	var bw: float = [.9, 1.0, 1.12][int(L.build)]
	n.scale = Vector3(n.scale.x * bw, n.scale.y * float(L.h), n.scale.z * (bw + 1.0) * .5)
	_attach(sk, "head", K.head_rest, _piece_mesh("h", kind, L, K))
	_attach(sk, "body", K.body_rest, _piece_mesh("b", kind, L, K))
	return m

static func _attach(sk: Skeleton3D, bone: String, rest: Transform3D, mesh: Mesh) -> void:
	if not mesh: return
	var ba := BoneAttachment3D.new(); ba.bone_name = bone
	sk.add_child(ba)
	var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.material_override = _mat()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.transform = rest.affine_inverse()          # the mesh is built in skeleton rest space
	ba.add_child(mi)

static func _mat() -> StandardMaterial3D:
	if not _piece_mat:
		_piece_mat = StandardMaterial3D.new()
		_piece_mat.vertex_color_use_as_albedo = true; _piece_mat.vertex_color_is_srgb = true
		_piece_mat.roughness = 1.0; _piece_mat.metallic_specular = .2
	return _piece_mat

# ---- per kind, once: the base mesh with a body-part mask in COLOR, and where the head / torso are
static func _kind(kind: String, model: Node3D, sk: Skeleton3D) -> Dictionary:
	if _kinds.has(kind): return _kinds[kind]
	var mi: MeshInstance3D
	for c in model.find_children("*", "MeshInstance3D", true, false): mi = c; break
	if not mi or not sk or not mi.mesh or not mi.skin: _kinds[kind] = {}; return {}
	var arr: Array = mi.mesh.surface_get_arrays(0)
	var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var B = arr[Mesh.ARRAY_BONES]; var W = arr[Mesh.ARRAY_WEIGHTS]
	var per := int(B.size() / max(1, V.size()))
	var names := []
	for i in mi.skin.get_bind_count():
		var bn := mi.skin.get_bind_name(i)
		if bn == "" and mi.skin.get_bind_bone(i) >= 0: bn = sk.get_bone_name(mi.skin.get_bind_bone(i))
		names.append(String(bn))
	var xf := sk.global_transform.affine_inverse() * mi.global_transform
	var C := PackedColorArray(); C.resize(V.size())
	var head := AABB(); var torso := AABB(); var hn := 0; var tn := 0
	var hips := sk.get_bone_global_rest(sk.find_bone("leg_p")).origin.y
	for v in V.size():
		var best := 0; var bw := -1.0
		for k in per:
			if W[v * per + k] > bw: bw = W[v * per + k]; best = B[v * per + k]
		var nm: String = names[best] if best < names.size() else ""
		var p: Vector3 = xf * V[v]
		if nm.begins_with("leg") or nm.begins_with("kn") or nm.begins_with("ft"): C[v] = Color(1, 0, 0, 0)
		elif nm.begins_with("arm") or nm.begins_with("elb"): C[v] = Color(0, 0, 1, 0)
		elif nm == "head":
			C[v] = Color(0, 0, 0, 1)
			head = AABB(p, Vector3.ZERO) if hn == 0 else head.expand(p); hn += 1
		else:
			C[v] = Color(0, 1, 0, 0)
			if p.y > hips: torso = AABB(p, Vector3.ZERO) if tn == 0 else torso.expand(p); tn += 1
	# second pass: skin by place, not by colour (the atlases' faces are noisy): the face (front of the head below
	# the hairline), the hands (the far end of each arm) and the neck -> mask all zero = skin
	var top := head.end.y; var hy := head.size.y; var hz := head.get_center().z
	var shy := sk.get_bone_global_rest(sk.find_bone("arm_p")).origin.y
	var reach := {}
	for v in V.size():
		if C[v].b > .5:
			var p: Vector3 = xf * V[v]; var sd := signf(p.x)
			var sh := sk.get_bone_global_rest(sk.find_bone("arm_p" if sd > 0 else "arm_m")).origin
			reach[sd] = maxf(reach.get(sd, 0.0), p.distance_to(sh))
	var tcx := torso.get_center().x
	for v in V.size():
		var p: Vector3 = xf * V[v]
		if C[v].a > .5 and p.z > hz - head.size.z * .05 and p.y < top - hy * .3: C[v] = Color(0, 0, 0, 0)
		elif C[v].b > .5:
			var sd := signf(p.x)
			var sh := sk.get_bone_global_rest(sk.find_bone("arm_p" if sd > 0 else "arm_m")).origin
			if p.distance_to(sh) > float(reach.get(sd, 9.0)) * .86: C[v] = Color(0, 0, 0, 0)
		elif C[v].g > .5 and p.y > shy + .03 and absf(p.x - tcx) < torso.size.x * .2: C[v] = Color(0, 0, 0, 0)
	arr[Mesh.ARRAY_COLOR] = C
	# 9.7.1: where the face's surface is (front-most head point near a spot), so the painted-on features sit on it
	var HP := PackedVector3Array()
	for v in V.size():
		if C[v] != Color(0, 0, 0, 0): continue
		var p: Vector3 = xf * V[v]
		if p.y > shy + .05 and absf(p.x - head.get_center().x) < head.size.x * .45: HP.append(p)
	var surf := func(x: float, y: float, r: float) -> float:
		var z := -INF
		for q in HP: if absf(q.x - x) < r and absf(q.y - y) < r * 1.2: z = maxf(z, q.z)
		return z if z > -INF else head.end.z - head.size.z * .12
	# through ImporterMesh so the copy gets distance LODs again (the imported base had them; a plain copy doesn't)
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, null, "", Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0)
	im.generate_lods(25.0, 60.0, [])
	var mesh: ArrayMesh = im.get_mesh()
	var K := {"mesh": mesh, "head": head, "torso": torso, "hips": hips,
		"knee": sk.get_bone_global_rest(sk.find_bone("kn_p")).origin.y,
		"head_rest": sk.get_bone_global_rest(sk.find_bone("head")), "body_rest": sk.get_bone_global_rest(sk.find_bone("body"))}
	var fx := head.get_center().x; var fr := head.size.x * .09
	K.z_mouth = surf.call(fx, top - hy * .7, fr)
	_kinds[kind] = K
	return K

# ---- the pieces, merged per bone and cached by what they are
static func _piece_mesh(part: String, kind: String, L: Dictionary, K: Dictionary) -> Mesh:
	var key := part + kind
	if part == "h": key += "|%s|%s|%s|%s|%s|%s|%s|%s" % [L.skin, L.hair, L.hair_c, L.get("scarf_c", ""), L.hat, L.hat_c, L.glasses, L.beard]
	else: key += "|%s|%s|%s|%s|%s|%s" % [L.bag, L.bag_c, L.skirt, L.get("long", false), L.coat, L.get("shirt", "")]
	if _meshes.has(key): return _meshes[key]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := _head(st, L, K) if part == "h" else _body(st, L, K)
	var mesh: Mesh = st.commit() if n > 0 else null
	_meshes[key] = mesh
	return mesh

static func _box(st: SurfaceTool, c: Vector3, s: Vector3, col: Color, b := Basis()) -> void:
	var h := s * .5
	var F := [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.FORWARD],
		[Vector3.UP, Vector3.BACK, Vector3.RIGHT], [Vector3.DOWN, Vector3.FORWARD, Vector3.RIGHT],
		[Vector3.BACK, Vector3.UP, Vector3.LEFT], [Vector3.FORWARD, Vector3.UP, Vector3.RIGHT]]
	st.set_color(col)
	for f in F:
		var nn: Vector3 = f[0]; var u: Vector3 = f[1]; var w: Vector3 = f[2]
		var o := nn * h; var du := u * h; var dw := w * h
		var q := [o - du - dw, o - du + dw, o + du + dw, o + du - dw]
		st.set_normal(b * nn)
		for i in [0, 2, 1, 0, 3, 2]: st.add_vertex(c + b * q[i])

static func _head(st: SurfaceTool, L: Dictionary, K: Dictionary) -> int:
	var H: AABB = K.head
	var hs := H.size; var top := H.end.y; var cx := H.get_center().x; var cz := H.get_center().z
	var front := H.end.z; var back := H.position.z
	var hy := hs.y                               # head height (crown to chin)
	var hc := Color(L.hair_c); var n := 0
	match L.hair:
		"long":
			_box(st, Vector3(cx, top - hy * .62, back + hs.z * .1), Vector3(hs.x * .92, hy * .8, hs.z * .22), hc); n += 1
		"bun":
			_box(st, Vector3(cx, top + hy * .04, back + hs.z * .2), Vector3(hs.x * .42, hy * .3, hs.z * .36), hc); n += 1
		"ponytail":
			_box(st, Vector3(cx, top - hy * .2, back - hs.z * .02), Vector3(hs.x * .3, hy * .22, hs.z * .2), hc)
			_box(st, Vector3(cx, top - hy * .62, back - hs.z * .08), Vector3(hs.x * .2, hy * .66, hs.z * .14), hc, Basis(Vector3.RIGHT, -.25)); n += 2
		"curly":
			for i in 7:
				var a := TAU * i / 7.0
				_box(st, Vector3(cx + sin(a) * hs.x * .4, top - hy * .1 + (cos(a * 2) * .03), cz - hs.z * .08 + cos(a) * hs.z * .36), Vector3.ONE * hs.x * .38, hc, Basis(Vector3.UP, a)); n += 1
			_box(st, Vector3(cx, top - hy * .02, cz - hs.z * .1), Vector3(hs.x * .7, hy * .2, hs.z * .7), hc); n += 1
		"scarf":
			var sc := Color(L.get("scarf_c", "7a2c34"))
			_box(st, Vector3(cx, top - hy * .06, cz - hs.z * .04), Vector3(hs.x * 1.12, hy * .2, hs.z * 1.1), sc)
			_box(st, Vector3(cx, top - hy * .5, back + hs.z * .12), Vector3(hs.x * 1.12, hy * .95, hs.z * .3), sc)
			for s in [-1, 1]: _box(st, Vector3(cx + s * hs.x * .52, top - hy * .42, cz - hs.z * .1), Vector3(hs.x * .1, hy * .8, hs.z * .8), sc)
			_box(st, Vector3(cx, top - hy * 1.02, back + hs.z * .2), Vector3(hs.x * .9, hy * .3, hs.z * .36), sc.darkened(.1)); n += 5
	var hat := Color(L.hat_c)
	match L.hat:
		"cap":
			_box(st, Vector3(cx, top + hy * .02, cz - hs.z * .04), Vector3(hs.x * 1.1, hy * .22, hs.z * 1.08), hat)
			_box(st, Vector3(cx, top - hy * .07, front + hs.z * .18), Vector3(hs.x * .86, hy * .04, hs.z * .4), hat.darkened(.15)); n += 2
		"flat":
			_box(st, Vector3(cx, top - hy * .01, cz), Vector3(hs.x * 1.14, hy * .14, hs.z * 1.16), hat, Basis(Vector3.RIGHT, .12))
			_box(st, Vector3(cx, top - hy * .07, front + hs.z * .08), Vector3(hs.x * .9, hy * .04, hs.z * .2), hat.darkened(.12)); n += 2
		"beanie":
			_box(st, Vector3(cx, top - hy * .02, cz - hs.z * .04), Vector3(hs.x * 1.1, hy * .32, hs.z * 1.08), hat)
			_box(st, Vector3(cx, top - hy * .17, cz - hs.z * .04), Vector3(hs.x * 1.14, hy * .08, hs.z * 1.12), hat.darkened(.15)); n += 2
		"sun":
			_box(st, Vector3(cx, top + hy * .04, cz - hs.z * .04), Vector3(hs.x * 1.02, hy * .24, hs.z * 1.0), hat)
			_box(st, Vector3(cx, top - hy * .07, cz - hs.z * .02), Vector3(hs.x * 1.9, hy * .035, hs.z * 1.9), hat.lightened(.1)); n += 2
	var ey := top - hy * .42
	# 9.7.1: the mouth line, flat on the front only (eyes and brows come from the atlas: npc_look.gdshader keeps its dark marks)
	var mz: float = K.get("z_mouth", front - hs.z * .1)
	var skc := Color(L.skin); var dark := skc.v < .45
	if L.beard != "beard":
		_box(st, Vector3(cx, top - hy * .7, mz + .002), Vector3(hs.x * .26, hy * .03, .008), skc.darkened(.5).lerp(Color("7a2a26"), .4 if not dark else .15)); n += 1
	match L.glasses:
		"glasses", "sun":
			var fc := Color("1c1c20") if L.glasses == "sun" else Color("2a2422")
			for s in [-1, 1]:
				if L.glasses == "sun": _box(st, Vector3(cx + s * hs.x * .17, ey, front + .006), Vector3(hs.x * .24, hy * .07, .015), fc)
				else:
					_box(st, Vector3(cx + s * hs.x * .17, ey + hy * .04, front + .006), Vector3(hs.x * .24, hy * .015, .015), fc)
					_box(st, Vector3(cx + s * hs.x * .17, ey - hy * .04, front + .006), Vector3(hs.x * .24, hy * .015, .015), fc)
					for e in [-1, 1]: _box(st, Vector3(cx + s * hs.x * .17 + e * hs.x * .12, ey, front + .006), Vector3(hs.x * .02, hy * .08, .015), fc)
			_box(st, Vector3(cx, ey + hy * .03, front + .006), Vector3(hs.x * .12, hy * .02, .02), fc); n += 3
	var bc := Color(L.hair_c).darkened(.05)
	match L.beard:
		"beard":
			_box(st, Vector3(cx, top - hy * .8, front - hs.z * .3), Vector3(hs.x * .74, hy * .24, hs.z * .34), bc)
			_box(st, Vector3(cx, top - hy * .64, front - hs.z * .1), Vector3(hs.x * .46, hy * .05, hs.z * .08), bc); n += 2
		"stache":
			_box(st, Vector3(cx, top - hy * .64, front - hs.z * .08), Vector3(hs.x * .44, hy * .06, hs.z * .08), bc); n += 1
	return n

static func _body(st: SurfaceTool, L: Dictionary, K: Dictionary) -> int:
	var T: AABB = K.torso
	var waist: float = K.hips + .04; var sh := T.end.y; var tl := sh - waist
	var cx := T.get_center().x; var n := 0
	if L.skirt != "":
		var c := Color(L.skirt); var knee: float = K.knee
		var bot: float = knee - (.25 if L.get("long", false) else -.02)
		var y0: float = waist + .06
		var r0 := T.size.x * .5; var r1 := r0 * (1.25 if L.get("long", false) else 1.3)
		var d0 := T.size.z * .5 + .01; var d1 := d0 * 1.3
		st.set_color(c)
		var seg := 8
		for i in seg:
			var a0 := TAU * i / seg; var a1 := TAU * (i + 1) / seg
			var p := [Vector3(cx + sin(a0) * r0, y0, T.get_center().z + cos(a0) * d0), Vector3(cx + sin(a1) * r0, y0, T.get_center().z + cos(a1) * d0),
				Vector3(cx + sin(a1) * r1, bot, T.get_center().z + cos(a1) * d1), Vector3(cx + sin(a0) * r1, bot, T.get_center().z + cos(a0) * d1)]
			var nn := Vector3(sin((a0 + a1) * .5), .2, cos((a0 + a1) * .5)).normalized()
			st.set_normal(nn)
			for k in [0, 1, 2, 0, 2, 3]: st.add_vertex(p[k])
		n += 1
	var bag := Color(L.bag_c)
	match L.bag:
		"backpack":
			_box(st, Vector3(cx, waist + tl * .55, T.position.z - .07), Vector3(T.size.x * .62, tl * .55, .15), bag)
			_box(st, Vector3(cx, waist + tl * .46, T.position.z - .15), Vector3(T.size.x * .48, tl * .22, .05), bag.darkened(.15))
			for s in [-1, 1]: _box(st, Vector3(cx + s * T.size.x * .2, waist + tl * .72, T.end.z - .01), Vector3(.035, tl * .5, .02), bag.darkened(.25))
			n += 3
		"bag":
			var side := T.position.x - .045
			_box(st, Vector3(side, waist - .02, T.get_center().z), Vector3(.08, .2, .26), bag)
			var lean := Basis(Vector3.BACK, .62)
			_box(st, Vector3(cx, waist + tl * .5, T.end.z + .005), Vector3(.035, tl * 1.25, .015), bag.darkened(.25), lean)
			_box(st, Vector3(cx, waist + tl * .5, T.position.z - .005), Vector3(.035, tl * 1.25, .015), bag.darkened(.25), lean); n += 3
	if L.coat == "jacket" and L.get("shirt", "") != "":
		_box(st, Vector3(cx, waist + tl * .55, T.end.z - .005), Vector3(T.size.x * .24, tl * .72, .02), Color(L.shirt)); n += 1
	return n
