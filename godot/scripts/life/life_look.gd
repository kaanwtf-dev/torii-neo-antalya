# The city's life (8.3, kinds 60_life_*): every mesh the animals and street people use, built with the CITY KIT
# (Kit.mesher, one shared atlas, tiles prefixed life_). PS1 low-poly: boxes, 5-8 sided cylinders, clean flat colours
# (mid-tones; Kaan rejected dark noisy textures). +z = the thing's front, y = up, metres, standing on y 0.
extends RefCounted

# ---------------------------------------------------------------- coats
# street cats: tekir (tabby), sarman (ginger), white, black-and-white, calico, grey
const CATS := [
	{"id": "tekir", "base": Color("9b8f7e"), "stripe": true, "eye": Color("9ad35e")},
	{"id": "sarman", "base": Color("e0974a"), "stripe": true, "eye": Color("ead04e")},
	{"id": "ak", "base": Color("eeeae2"), "eye": Color("7fbcec")},
	{"id": "tux", "base": Color("55525e"), "white": Color("eeeae2"), "eye": Color("ead04e")},
	{"id": "calico", "base": Color("eeeae2"), "calico": true, "eye": Color("9ad35e")},
	{"id": "gri", "base": Color("8c919e"), "eye": Color("ead04e")}]
const CAT_POSES := ["loaf", "sit", "curl", "side"]
# street dogs: sandy kangal mix, cream, brown with a white chest, grey
const DOGS := [
	{"base": Color("d2b071"), "muzzle": Color("8f7350")},
	{"base": Color("e4d8bf"), "muzzle": Color("c9b996")},
	{"base": Color("b07d4f"), "muzzle": Color("eee6d6"), "white": true},
	{"base": Color("9a948e"), "muzzle": Color("6f6a66")}]
const TAG := Color("f2c230")                  # the municipality's ear tag: vaccinated, neutered, looked after
# birds: [body, head, wing, tail, beak, legs, neck]
const BIRDS := {
	"pigeon": {"k": 1.0, "body": Color("9ca2b4"), "head": Color("848a9e"), "wing": Color("9ca2b4"), "tip": Color("6f7488"),
		"tail": Color("727789"), "beak": Color("e0d4c4"), "legs": Color("d9707a"), "neck": Color("6aa58e"), "bars": true},
	"gull": {"k": 1.55, "body": Color("f2f2ee"), "head": Color("f2f2ee"), "wing": Color("aab2c0"), "tip": Color("50535e"),
		"tail": Color("ecece8"), "beak": Color("f0c33c"), "legs": Color("e8b24a"), "neck": Color("f2f2ee")},
	"crow": {"k": 1.35, "body": Color("8f939c"), "head": Color("4a4c57"), "wing": Color("4a4c57"), "tip": Color("42444e"),
		"tail": Color("4a4c57"), "beak": Color("5a5c66"), "legs": Color("4a4c57"), "neck": Color("8f939c")}}

# ---------------------------------------------------------------- tiles (about 5 % of the atlas)
static func tiles() -> void:
	Kit.tile("life_stripes", 8, 8, func(i: Image):
		i.fill(Color.WHITE)
		for x in [1, 4, 6]: Kit.p_rect(i, x, 0, 1, 8, Color(.74, .72, .7)))
	Kit.tile("life_calico", 8, 8, func(i: Image):
		i.fill(Color("eeeae2"))
		Kit.p_rect(i, 1, 1, 3, 2, Color("e0974a")); Kit.p_rect(i, 5, 4, 2, 3, Color("6a6672")); Kit.p_rect(i, 0, 5, 2, 2, Color("e0974a")))
	Kit.tile("life_wing", 8, 8, func(i: Image):
		i.fill(Color.WHITE)
		Kit.p_rect(i, 3, 0, 1, 8, Color(.62, .62, .66)); Kit.p_rect(i, 5, 0, 1, 8, Color(.62, .62, .66)))
	for ci in CATS.size():
		for shut in [false, true]: _cat_face(ci, shut)
	for di in DOGS.size(): _dog_face(di)
	Kit.tile("life_awning", 16, 8, func(i: Image):
		for x in 16: Kit.p_rect(i, x, 0, 1, 8, Color("c8323a") if (x / 4) % 2 == 0 else Color("f2ede2"))
		Kit.p_rect(i, 0, 7, 16, 1, Color("a52830")))
	Kit.tile("life_awning_b", 16, 8, func(i: Image):
		for x in 16: Kit.p_rect(i, x, 0, 1, 8, Color("2f74b8") if (x / 4) % 2 == 0 else Color("f2ede2"))
		Kit.p_rect(i, 0, 7, 16, 1, Color("245d96")))
	Kit.tile("life_fish", 8, 8, func(i: Image):
		i.fill(Color("c3ccd4")); Kit.p_rect(i, 0, 0, 8, 2, Color("7f93a6")); Kit.p_rect(i, 0, 6, 8, 2, Color("e2e8ec"))
		i.set_pixel(6, 3, Color("2e3038")); Kit.p_rect(i, 0, 2, 1, 4, Color("9aa8b6")))
	Kit.tile("life_tavla", 16, 8, func(i: Image):
		i.fill(Color("caa06a")); Kit.p_frame(i, Color("7a5230"))
		Kit.p_rect(i, 7, 0, 2, 8, Color("7a5230"))
		for k in 6:
			var c := Color("b8323c") if k % 2 == 0 else Color("efe6d2")
			Kit.p_rect(i, 1 + k, 1, 1, 3, c); Kit.p_rect(i, 9 + (k % 6), 4, 1, 3, c))
	Kit.tile("life_straw", 8, 8, func(i: Image):
		i.fill(Color("d9b46a")); Kit.p_stripes(i, Color("b8924c"), 2, 1, true); Kit.p_stripes(i, Color("e6c886"), 4, 1, false, 1))
	Kit.tile("life_koli", 16, 8, func(i: Image):
		i.fill(Color("c8a26a")); Kit.p_rect(i, 7, 0, 2, 8, Color("e0c896")); Kit.p_rect(i, 0, 7, 16, 1, Color("a8844e")))
	Kit.tile("life_kedievi", 16, 16, func(i: Image):
		i.fill(Color("b88a54")); Kit.p_stripes(i, Color("9c7244"), 4, 1, true, 3)
		Kit.p_circle(i, 8, 9, 4.5, Color("4f3a2a")); Kit.p_frame(i, Color("8c6238")))
	Kit.tile("life_ball", 8, 8, func(i: Image):
		i.fill(Color("f2f0ea")); Kit.p_rect(i, 3, 3, 2, 2, Color("44464f")); i.set_pixel(0, 0, Color("44464f")); i.set_pixel(7, 6, Color("44464f")))

static func _cat_face(ci: int, shut: bool) -> String:
	var C: Dictionary = CATS[ci]
	return Kit.tile("life_cf%d%s" % [ci, "s" if shut else "o"], 8, 8, func(i: Image):
		var base: Color = C["base"]
		i.fill(base)
		if C.get("stripe", false): Kit.p_rect(i, 3, 0, 2, 2, base.darkened(.22)); i.set_pixel(1, 1, base.darkened(.22)); i.set_pixel(6, 1, base.darkened(.22))
		if C.has("white"): Kit.p_rect(i, 2, 5, 4, 3, C["white"])
		if C.get("calico", false): Kit.p_rect(i, 0, 0, 3, 3, Color("e0974a")); Kit.p_rect(i, 6, 0, 2, 2, Color("6a6672"))
		if shut:
			Kit.p_rect(i, 1, 4, 2, 1, Color("4a4650")); Kit.p_rect(i, 5, 4, 2, 1, Color("4a4650"))
		else:
			Kit.p_rect(i, 1, 3, 2, 2, C["eye"]); Kit.p_rect(i, 5, 3, 2, 2, C["eye"])
			i.set_pixel(2, 3, Color("3a3842")); i.set_pixel(5, 3, Color("3a3842"))
		Kit.p_rect(i, 3, 5, 2, 1, Color("e88aa0")))

static func _dog_face(di: int) -> String:
	var D: Dictionary = DOGS[di]
	return Kit.tile("life_df%d" % di, 8, 8, func(i: Image):
		i.fill(D["base"])
		Kit.p_rect(i, 1, 4, 2, 1, Color("4a4148")); Kit.p_rect(i, 5, 4, 2, 1, Color("4a4148"))
		Kit.p_rect(i, 2, 6, 4, 2, D["muzzle"]))

# ---------------------------------------------------------------- helpers
# a box turned by euler angles (radians) around its own centre
static func _rbox(m, c: Vector3, s: Vector3, rot: Vector3, skin) -> void:
	var keep: Transform3D = m.xf
	m.xf = keep * Transform3D(Basis.from_euler(rot), c)
	m.box(Vector3.ZERO, s, skin)
	m.xf = keep

# a thin box from a to b (strings, poles, handles)
static func _seg(m, a: Vector3, b: Vector3, w: float, skin) -> void:
	var d := b - a; var l := d.length()
	if l < .001: return
	var y := d / l
	var x := y.cross(Vector3.FORWARD if absf(y.z) < .9 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	var keep: Transform3D = m.xf
	m.xf = keep * Transform3D(Basis(x, y, z), (a + b) * .5)
	m.box(Vector3.ZERO, Vector3(w, l, w), skin)
	m.xf = keep

# a two-sided flat plate (a wing): root edge at `root`, tip edge at `tip`, `c` deep (z)
static func _plate(m, root: Vector3, tip: Vector3, c: float, skin) -> void:
	var a := root + Vector3(0, 0, -c * .5); var d := root + Vector3(0, 0, c * .5)
	var b := tip + Vector3(0, 0, -c * .3); var e := tip + Vector3(0, 0, c * .3)
	m.quad(a, b, e, d, skin); m.quad(b, a, d, e, skin)

static func _ears(m, x: float, y: float, z: float, w: float, h: float, col) -> void:
	for s in [-1.0, 1.0]:
		var a := Vector3(x * s - w * .5, y, z); var b := Vector3(x * s + w * .5, y, z); var c := Vector3(x * s, y + h, z)
		m.tri(a, b, c, col); m.tri(b, a, c, col)
		m.tri(Vector3(x * s - w * .5, y, z - .025), a, c, col); m.tri(b, Vector3(x * s + w * .5, y, z - .025), c, col)

# ---------------------------------------------------------------- cats
# variant v = coat * 4 + pose (loaf / sit / curl / side)
static func cat_meshes() -> Array:
	tiles()
	var out := []
	for ci in CATS.size():
		for pi in CAT_POSES.size(): out.append(cat_mesh(ci, CAT_POSES[pi]))
	return out

static func cat_mesh(ci: int, pose: String) -> ArrayMesh:
	var C: Dictionary = CATS[ci]
	var base: Color = C["base"]
	var fur = ["life_stripes", base] if C.get("stripe", false) else ("life_calico" if C.get("calico", false) else base)
	var white: Color = C.get("white", base)
	var shut := pose == "curl" or pose == "side"
	var face := "life_cf%d%s" % [ci, "s" if shut else "o"]
	var head := {"front": face, "all": fur}
	var m := Kit.mesher()
	match pose:
		"loaf":                                       # paws tucked in, sunning
			m.box(Vector3(0, .105, -.02), Vector3(.24, .21, .4), {"all": fur, "front": white if C.has("white") else fur})
			m.box(Vector3(0, .25, .19), Vector3(.19, .16, .15), head)
			_ears(m, .055, .33, .2, .06, .07, fur)
			m.box(Vector3(.13, .025, .02), Vector3(.04, .04, .36), fur)
			for s in [-1.0, 1.0]: m.box(Vector3(.05 * s, .02, .2), Vector3(.05, .04, .05), white)
		"sit":                                        # upright, tail round the paws
			m.box(Vector3(0, .1, -.06), Vector3(.26, .2, .26), fur)
			m.box(Vector3(0, .25, .04), Vector3(.2, .26, .16), {"all": fur, "front": white if C.has("white") else fur})
			for s in [-1.0, 1.0]: m.box(Vector3(.05 * s, .08, .1), Vector3(.05, .16, .05), white)
			m.box(Vector3(0, .45, .07), Vector3(.19, .16, .15), head)
			_ears(m, .055, .53, .08, .06, .07, fur)
			m.box(Vector3(.1, .02, .08), Vector3(.04, .04, .3), fur)
		"curl":                                       # asleep in a ring
			m.cyl(Vector3.ZERO, .2, .13, 7, {"side": fur, "top": fur})
			_rbox(m, Vector3(.07, .15, .1), Vector3(.16, .11, .13), Vector3(0, .6, 0), head)
			_ears(m, .045, .2, .12, .05, .05, fur)
			m.box(Vector3(-.03, .04, .2), Vector3(.28, .05, .05), fur)
		_:                                            # flat out on her side in the sun
			m.box(Vector3(0, .1, 0), Vector3(.2, .19, .46), fur)
			for z in [-.15, .14]: m.box(Vector3(.14, .035, z), Vector3(.14, .04, .045), white)
			m.box(Vector3(.0, .1, .3), Vector3(.17, .17, .15), head)
			_ears(m, .05, .185, .31, .05, .06, fur)
			m.box(Vector3(-.02, .03, -.38), Vector3(.04, .04, .3), fur)
	return m.commit()

# ---------------------------------------------------------------- street dogs (lying, head on the front paws)
static func dog_meshes() -> Array:
	tiles()
	var out := []
	for di in DOGS.size(): out.append(dog_mesh(di))
	return out

static func dog_mesh(di: int) -> ArrayMesh:
	var D: Dictionary = DOGS[di]
	var c: Color = D["base"]; var mz: Color = D["muzzle"]
	var m := Kit.mesher()
	m.box(Vector3(0, .16, -.06), Vector3(.36, .3, .72), {"all": c, "front": mz if D.get("white", false) else c})
	m.box(Vector3(0, .12, -.36), Vector3(.38, .24, .18), c)
	for s in [-1.0, 1.0]:
		m.box(Vector3(.1 * s, .04, .42), Vector3(.08, .08, .36), mz if D.get("white", false) else c)
		m.box(Vector3(.2 * s, .07, -.3), Vector3(.06, .12, .24), c)
	m.box(Vector3(0, .15, .48), Vector3(.24, .2, .22), {"all": c, "front": "life_df%d" % di})
	m.box(Vector3(0, .1, .64), Vector3(.13, .1, .13), mz)
	m.box(Vector3(0, .13, .71), Vector3(.05, .04, .02), Color("3e383c"))
	for s in [-1.0, 1.0]: _rbox(m, Vector3(.135 * s, .17, .46), Vector3(.04, .13, .1), Vector3(0, 0, .25 * s), c.darkened(.12))
	m.box(Vector3(.16, .15, .47), Vector3(.012, .05, .04), TAG)          # the yellow ear tag
	return m.commit()

static func dog_tail(di: int) -> ArrayMesh:
	var m := Kit.mesher()
	_rbox(m, Vector3(0, .06, -.18), Vector3(.06, .06, .36), Vector3(.35, 0, 0), DOGS[di]["base"])
	return m.commit()

# ---------------------------------------------------------------- cat corners: food + water, a cat house, a box
static func catspot_meshes() -> Array:
	tiles()
	var out := []
	var a := Kit.mesher()                             # two bowls: water and kibble
	a.cyl(Vector3(-.12, 0, 0), .1, .05, 7, Color("3f78c8"), .11); a.cyl(Vector3(-.12, .045, 0), .085, .006, 7, Color("9fd2ee"))
	a.cyl(Vector3(.13, 0, 0), .1, .05, 7, Color("c8443c"), .11); a.cyl(Vector3(.13, .045, 0), .085, .008, 7, Color("8f5c34"))
	out.append(a.commit())
	var b := Kit.mesher()                             # a wooden kedi evi (the council and neighbours put them out)
	b.box(Vector3(0, .2, 0), Vector3(.52, .4, .44), {"all": Color("b88a54"), "front": "life_kedievi"})
	var r := Color("8c5a3a")
	b.quad(Vector3(-.3, .4, .25), Vector3(.3, .4, .25), Vector3(.3, .58, 0), Vector3(-.3, .58, 0), r)
	b.quad(Vector3(.3, .4, -.25), Vector3(-.3, .4, -.25), Vector3(-.3, .58, 0), Vector3(.3, .58, 0), r)
	b.tri(Vector3(-.26, .4, .22), Vector3(-.26, .4, -.22), Vector3(-.26, .57, 0), Color("b88a54"))
	b.tri(Vector3(.26, .4, -.22), Vector3(.26, .4, .22), Vector3(.26, .57, 0), Color("b88a54"))
	b.cyl(Vector3(.36, 0, .1), .09, .045, 7, Color("3f78c8"), .1)
	out.append(b.commit())
	var c := Kit.mesher()                             # an open cardboard box (koli) with an old towel
	c.box(Vector3(0, .15, 0), Vector3(.46, .3, .36), "life_koli")
	c.box(Vector3(0, .26, 0), Vector3(.4, .02, .3), Color("8fb0c8"))
	_rbox(c, Vector3(0, .32, .22), Vector3(.46, .02, .14), Vector3(-1.0, 0, 0), "life_koli")
	_rbox(c, Vector3(.29, .3, 0), Vector3(.14, .02, .36), Vector3(0, 0, -.7), "life_koli")
	c.cyl(Vector3(-.36, 0, .12), .09, .045, 7, Color("c8443c"), .1)
	out.append(c.commit())
	return out

# ---------------------------------------------------------------- birds: [ground, wings up, wings down]
static func bird_meshes(sp: String) -> Array:
	tiles()
	var B: Dictionary = BIRDS[sp]
	var k: float = B["k"]
	var sk := Transform3D(Basis().scaled(Vector3(k, k, k)), Vector3.ZERO)
	var side = ["life_wing", B["wing"]] if B.get("bars", false) else B["wing"]
	var g := Kit.mesher(); g.xf = sk
	g.box(Vector3(0, .09, -.01), Vector3(.12, .1, .2), {"all": B["body"], "left": side, "right": side})
	g.box(Vector3(0, .14, .07), Vector3(.085, .065, .07), B["neck"])
	g.box(Vector3(0, .175, .1), Vector3(.075, .07, .08), B["head"])
	g.box(Vector3(0, .165, .155), Vector3(.022, .022, .04), B["beak"])
	g.box(Vector3(0, .085, -.15), Vector3(.085, .025, .1), B["tail"])
	for s in [-1.0, 1.0]:
		g.box(Vector3(.07 * s, .1, -.08), Vector3(.012, .06, .12), B["tip"])
		g.box(Vector3(.025 * s, .02, .0), Vector3(.016, .04, .016), B["legs"])
	var out := [g.commit()]
	for up in [true, false]:
		var a := Kit.mesher(); a.xf = sk
		a.box(Vector3(0, 0, 0), Vector3(.11, .09, .22), B["body"])
		a.box(Vector3(0, .03, .13), Vector3(.07, .07, .08), B["head"])
		a.box(Vector3(0, .025, .18), Vector3(.02, .02, .04), B["beak"])
		a.box(Vector3(0, 0, -.15), Vector3(.1, .02, .1), B["tail"])
		var dy := .15 if up else -.11
		for s in [-1.0, 1.0]:
			_plate(a, Vector3(.05 * s, .01, .01), Vector3(.25 * s, dy * .7, 0), .14, B["wing"])
			_plate(a, Vector3(.25 * s, dy * .7, 0), Vector3(.38 * s, dy, -.02), .1, B["tip"])
		out.append(a.commit())
	return out

# ---------------------------------------------------------------- street people's things
# a seller's cart: kind "kestane" (roast chestnuts) or "misir" (corn on the cob); `sign` = its Turkish sign text
static func cart_mesh(kind: String, sign: String) -> ArrayMesh:
	tiles()
	var body := Color("c84a3c") if kind == "kestane" else Color("3f78b8")
	var txt := Kit.text_tile(sign, {"px": 12, "fg": Color("b0302a") if kind == "kestane" else Color("245d96"), "bg": Color("f4ead2"), "pad": 2})
	var m := Kit.mesher()
	var dark := Color("4c4c56")
	for s in [-1.0, 1.0]:                            # two bicycle-ish wheels on the sides
		var keep: Transform3D = m.xf
		m.xf = Transform3D(Basis(Vector3(0, 0, 1), PI * .5), Vector3(.52 * s, .27, -.05))
		m.cyl(Vector3(0, -.035, 0), .27, .07, 8, dark); m.cyl(Vector3(0, -.04, 0), .07, .08, 6, Color("b8bcc6"))
		m.xf = keep
		m.box(Vector3(.38 * s, .17, .22), Vector3(.04, .34, .04), dark)
		m.box(Vector3(.33 * s, .74, -.48), Vector3(.03, .03, .32), Color("b8bcc6"))
	m.box(Vector3(0, .6, 0), Vector3(.95, .48, .6), {"all": body, "top": Color("d8d8de")})
	m.board(Vector3(0, .62, .302), .78, .24, txt)
	m.box(Vector3(0, .86, 0), Vector3(.82, .04, .5), Color("8a8a94"))
	if kind == "kestane":
		m.box(Vector3(0, .9, 0), Vector3(.72, .05, .42), Color("5a5a64"))
		m.layer = "night"; m.box(Vector3(0, .93, 0), Vector3(.64, .015, .36), Kit.tile_color(Color("e8743a"))); m.layer = "solid"
		var r := RandomNumberGenerator.new(); r.seed = 7
		for i in 14: m.box(Vector3(r.randf_range(-.3, .3), .955, r.randf_range(-.16, .16)), Vector3(.05, .04, .05), Color("7e4a2c"))
		m.cyl(Vector3(-.34, .9, -.16), .04, .45, 5, dark)                 # the little chimney
	elif kind == "simit":                              # 9.4: simit in stacks, a tea pot (the giver Neşe's cart)
		for k in 3:
			for j in 3 - k % 2:
				for i in 6: _rbox(m, Vector3(-.28 + k * .2 + cos(i * PI / 3) * .075, .91 + j * .045, sin(i * PI / 3) * .075), Vector3(.05, .045, .08), Vector3(0, -i * PI / 3, 0), Color("b9702e") if i % 2 else Color("cf8a3e"))
		m.cyl(Vector3(.32, .88, 0), .1, .18, 7, {"side": Color("c8ccd6"), "top": Color("8a8a94")}); m.cyl(Vector3(.32, 1.06, 0), .06, .1, 6, Color("c84a3c"))
	else:
		m.cyl(Vector3(-.18, .88, 0), .2, .26, 7, {"side": Color("b8bcc6"), "top": Color("e8dfa0")})
		for i in 5: _rbox(m, Vector3(-.18 + cos(i * 1.3) * .09, 1.17, sin(i * 1.3) * .09), Vector3(.06, .2, .06), Vector3(sin(i) * .3, 0, cos(i) * .3), Color("ecc63c"))
		for i in 3: _rbox(m, Vector3(.2 + i * .07, .91, 0), Vector3(.06, .06, .22), Vector3(.0, .0, 0), Color("ecc63c"))
	for x in [-.48, .48]:
		for z in [-.32, .32]: m.box(Vector3(x, 1.37, z), Vector3(.025, .92, .025), Color("d8d8de"))
	m.box(Vector3(0, 1.85, 0), Vector3(1.12, .05, .82), {"all": "life_awning" if kind == "kestane" else "life_awning_b", "bottom": Color("e8e0d0")}, true)
	m.layer = "night"; m.box(Vector3(.3, 1.72, .2), Vector3(.07, .09, .07), Kit.tile_color(Color("ffd27a")))
	return m.commit()

# a flower seller's stand: buckets of roses, sunflowers, daisies and carnations
static func flower_mesh(sign: String) -> ArrayMesh:
	tiles()
	var txt := Kit.text_tile(sign, {"px": 12, "fg": Color("b0306a"), "bg": Color("f4ead2"), "pad": 2})
	var m := Kit.mesher()
	m.box(Vector3(0, .32, 0), Vector3(1.2, .64, .55), {"all": Color("a8763e"), "top": Color("c49660")})
	m.board(Vector3(0, .36, .277), .9, .24, txt)
	var cols := [Color("d9343e"), Color("f0c83c"), Color("f2efe6"), Color("e87aa8")]
	for i in 4:
		var x := -.42 + i * .28
		m.cyl(Vector3(x, .64, 0), .12, .24, 7, Color("6f8fae"), .13)
		var r := RandomNumberGenerator.new(); r.seed = 11 + i
		for j in 6:
			var tip := Vector3(x + r.randf_range(-.09, .09), 1.08 + r.randf_range(-.06, .08), r.randf_range(-.09, .09))
			_seg(m, Vector3(x, .8, 0), tip, .014, Color("4f8f3e"))
			m.box(tip + Vector3(0, .03, 0), Vector3(.075, .06, .075), cols[i])
	return m.commit()

# a fish stall: three crates of fish on ice under a blue and white umbrella
static func fish_mesh(sign: String) -> ArrayMesh:
	tiles()
	var txt := Kit.text_tile(sign, {"px": 12, "fg": Color("245d96"), "bg": Color("f4f4ee"), "pad": 2})
	var m := Kit.mesher()
	m.box(Vector3(0, .38, 0), Vector3(1.4, .76, .7), {"all": Color("e8e8e2"), "top": Color("d0d6da")})
	m.board(Vector3(0, .45, .352), .9, .24, txt)
	for i in 3:
		var x := -.46 + i * .46
		m.box(Vector3(x, .84, 0), Vector3(.42, .14, .6), {"all": Color("4a9ad0"), "top": Color("eef4f6")})
		for j in 3: _rbox(m, Vector3(x + (j - 1) * .12, .925, (j - 1) * .05), Vector3(.08, .035, .36), Vector3(0, .25 * (j - 1), 0), {"all": Color("b8c4cc"), "top": "life_fish"})
	m.box(Vector3(.62, .12, .1), Vector3(.3, .24, .3), Color("4a9ad0"))               # a spare crate on the ground
	m.box(Vector3(0, 1.2, -.2), Vector3(.04, 2.0, .04), Color("d8d8de"))
	m.box(Vector3(0, 2.2, -.1), Vector3(1.7, .05, 1.2), {"all": "life_awning_b", "bottom": Color("e8e0d0")}, true)
	return m.commit()

# the çaycı's hanging tea tray (askılı tepsi): origin = the handle he holds; the tray hangs below it
static func tray_mesh() -> ArrayMesh:
	var m := Kit.mesher()
	var steel := Color("c4c8d0")
	m.box(Vector3(0, 0, 0), Vector3(.3, .014, .014), steel)
	for s in [-1.0, 1.0]: m.box(Vector3(.145 * s, -.13, 0), Vector3(.012, .26, .012), steel)
	m.cyl(Vector3(0, -.27, 0), .17, .016, 8, steel)
	for p in [Vector2(-.07, -.07), Vector2(.07, -.07), Vector2(-.07, .07), Vector2(.07, .07)]:
		m.cyl(Vector3(p.x, -.254, p.y), .035, .008, 6, Color("c8323a"))
		m.cyl(Vector3(p.x, -.246, p.y), .02, .07, 6, {"side": Color("b84a2c"), "top": Color("d86a3a")}, .026)
	return m.commit()

# a saz (bağlama): origin = the middle of the body, neck up +y, face +z
static func saz_mesh() -> ArrayMesh:
	var m := Kit.mesher()
	var pear := PackedVector2Array([Vector2(0, -.2), Vector2(.12, -.16), Vector2(.15, -.04), Vector2(.12, .1), Vector2(.05, .17), Vector2(-.05, .17), Vector2(-.12, .1), Vector2(-.15, -.04), Vector2(-.12, -.16)])
	m.extrude(pear, -.07, .04, Color("9a5e34"))
	m.board(Vector3(0, -.01, .042), .2, .26, Color("d8a868"))
	m.box(Vector3(0, .5, .02), Vector3(.035, .66, .025), Color("6b4026"))
	m.box(Vector3(0, .88, .01), Vector3(.05, .14, .035), Color("6b4026"))
	for y in [.84, .9, .95]: m.box(Vector3(0, y, .01), Vector3(.1, .015, .015), Color("e8dcc0"))
	m.box(Vector3(0, .4, .036), Vector3(.012, .86, .004), Color("e8e4dc"))
	return m.commit()

# the busker's spot: a straw stool and his open saz case with a few coins in it (+z = towards the passers-by)
static func busker_mesh() -> ArrayMesh:
	tiles()
	var m := Kit.mesher()
	_stool(m, Vector3.ZERO)
	m.box(Vector3(.05, .045, .75), Vector3(.28, .09, .9), Color("6b4a32"))
	m.decal(Vector3(.05, .092, .75), .23, .8, Color("b8323c"))
	var r := RandomNumberGenerator.new(); r.seed = 5
	for i in 6: m.cyl(Vector3(.05 + r.randf_range(-.08, .08), .095, .75 + r.randf_range(-.3, .3)), .018, .006, 6, Color("e8c84a"))
	return m.commit()

static func _stool(m, at: Vector3) -> void:
	m.box(at + Vector3(0, .36, 0), Vector3(.3, .05, .3), {"all": Color("8a6038"), "top": "life_straw"})
	for x in [-.12, .12]:
		for z in [-.12, .12]: m.box(at + Vector3(x, .17, z), Vector3(.03, .34, .03), Color("6b4a2c"))

# the old men's corner: a low table with tea glasses and a tavla board, three straw stools
static func cafe_mesh() -> ArrayMesh:
	tiles()
	var m := Kit.mesher()
	m.cyl(Vector3(0, 0, 0), .16, .02, 7, Color("6b6e78"))
	m.cyl(Vector3(0, .02, 0), .03, .52, 6, Color("6b6e78"))
	m.cyl(Vector3(0, .54, 0), .34, .03, 8, {"side": Color("c8a070"), "top": Color("e2c08c")})
	m.box(Vector3(0, .585, -.02), Vector3(.36, .03, .24), {"all": Color("7a5230"), "top": "life_tavla"})
	for p in [Vector2(-.22, .14), Vector2(.22, .14), Vector2(.2, -.18)]:
		m.cyl(Vector3(p.x, .57, p.y), .035, .008, 6, Color("c8323a"))
		m.cyl(Vector3(p.x, .578, p.y), .02, .07, 6, {"side": Color("b84a2c"), "top": Color("d86a3a")}, .026)
	for at in [Vector3(-.62, 0, 0), Vector3(.62, 0, 0), Vector3(0, 0, -.62)]: _stool(m, at)
	return m.commit()

# a bunch of balloons: origin = the hand holding the strings; balloons float about a metre above it
static func balloons_mesh() -> ArrayMesh:
	var m := Kit.mesher()
	var cols := [Color("e23b4a"), Color("f2c53a"), Color("3f8fe0"), Color("f07ab0"), Color("4fc06a"), Color("9b6be0"), Color("f2efe6")]
	var r := RandomNumberGenerator.new(); r.seed = 3
	for i in cols.size():
		var a := TAU * i / cols.size()
		var c := Vector3(cos(a) * .26 * (1.0 if i % 2 == 0 else .6), .95 + r.randf_range(0, .3), sin(a) * .22)
		_seg(m, Vector3.ZERO, c - Vector3(0, .13, 0), .008, Color("e8e4dc"))
		var keep: Transform3D = m.xf
		m.cyl(c - Vector3(0, .1, 0), .13, .12, 6, cols[i], .14)
		m.cyl(c + Vector3(0, .02, 0), .14, .1, 6, cols[i], 0.0)
		m.xf = keep * Transform3D(Basis(Vector3(1, 0, 0), PI), c - Vector3(0, .1, 0))
		m.cyl(Vector3.ZERO, .13, .05, 6, cols[i], 0.0)
		m.xf = keep
	return m.commit()

# the kids' football
static func ball_mesh() -> ArrayMesh:
	tiles()
	var m := Kit.mesher()
	m.cyl(Vector3(0, .11, 0), .11, .1, 6, "life_ball", 0.0)
	var keep: Transform3D = m.xf
	m.xf = Transform3D(Basis(Vector3(1, 0, 0), PI), Vector3(0, .11, 0))
	m.cyl(Vector3.ZERO, .11, .1, 6, "life_ball", 0.0)
	m.xf = keep
	return m.commit()
