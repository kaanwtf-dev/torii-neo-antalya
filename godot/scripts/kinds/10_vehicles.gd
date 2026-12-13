# VEHICLES (8.3, builder 10_, see godot/CITY_KIT.md): the cars, vans, buses and scooters that make the streets lived in.
#   vehicles_bus     a city bus waiting at a stop on a quiet street, its route on the LED board (Sehir routes)
#   vehicles_dolmus  the shared minibus at a stop: DOLMUŞ on the roof, where it goes on the dashboard
#   vehicles_durak   the DURAK pole on the kerb beside each of them (E · OKU)
#   vehicles_truck   a delivery truck, a lorry (kamyon) or the bin lorry (çöp kamyonu) in the kerb lane
#   vehicles_car     parked cars in the kerb lanes: Kenney sedan / hatchback / SUV / van in PS1-crunched colours, a
#                    yellow TAKSİ now and then and a POLİS car near a corner. Box colliders: she (and the bike) bump
#                    into them, and she can climb onto a car's roof
#   vehicles_moto    Vespa-style scooters and a courier's motorbike on the sidewalk edge
#   vehicles_bikes   bicycles at a rack
# Kerb lanes = CityMap.parking_slots (only the streets WITHOUT 7.2's traffic). What stands on a slot is one stable roll
# per spot (_what), so neighbouring cells agree and a 10 m bus never shares its slot's neighbours with a car.
# Kenney models become Kit meshes (_ken): palette colours baked into vertex colours, the paint swatch recoloured, every
# colour crunched to the PS1's 15 bits, 8-sided wheels instead of Kenney's round ones. So every parked vehicle shares
# the Kit atlas material and costs no draw call of its own. Parked vehicles stay dark at night.
# Moving traffic (_traffic): a taxi, a dolmuş, a bus and a delivery van take over four of 7.2's six cars and drive
# exactly like them (WorldLife._cars); one mesh each, head and tail lights on Kit's "night" layer + 7.2's halos.
# Words (Sehir): araba, taksi, polis arabası, otobüs, durak, dolmuş, kamyon, çöp kamyonu, motosiklet, bisiklet.
extends RefCounted

const KC := "kenney_car/"
const PAL := "res://assets/props/kenney_car/Textures/colormap.png"
const SP := 6.5                  # kerb-lane slot spacing (CityMap.parking_slots default) ...
const OFF := 3.1                 # ... and the slots' distance from the centre line (the kerb is at 4.5)
const GRID := .11                 # the PS1 crunch of the Kenney bodies (_ken): corners closer than this become one

# the Kenney paint swatch of each model: its palette column (Kenney's colormap = 8 columns of 64 px, the car paints in
# rows 4-7), so a variant can repaint it
const PAINT := {"sedan": 6, "hatchback-sports": 3, "suv": 3, "van": 7, "delivery": 3, "truck": 3, "garbage-truck": 3,
	"taxi": 4, "police": -1, "suv-luxury": 4}
# real size in the game (W, H, L), Kenney's toys are short and fat. 7.2's cars are 2 x 4.3 m; Torii is 2.2 tall
const FIT := {"sedan": Vector3(1.95, 1.55, 4.4), "hatchback-sports": Vector3(1.9, 1.5, 4.0), "suv": Vector3(2.05, 1.85, 4.5),
	"van": Vector3(2.0, 1.95, 4.6), "delivery": Vector3(2.25, 2.75, 6.0), "truck": Vector3(2.2, 2.35, 5.6),
	"garbage-truck": Vector3(2.3, 2.75, 6.6), "taxi": Vector3(1.95, 1.75, 4.5), "police": Vector3(1.95, 1.6, 4.6)}
# parked cars: [model, paint]; white and silver most often, like a real Turkish street
const CARS := [["sedan", "efefea"], ["sedan", "c8493f"], ["sedan", "efefea"], ["sedan", "6f9fd6"], ["sedan", "d9c7a0"],
	["hatchback-sports", "efefea"], ["hatchback-sports", "e0703a"], ["hatchback-sports", "7cc6a0"],
	["suv", "a9aeb8"], ["suv", "4f6390"], ["suv", "efefea"], ["van", "efefea"], ["van", "d8c49a"], ["sedan", "a9aeb8"],
	["hatchback-sports", "d6544c"], ["van", "8fb7d9"]]
const V_TAXI := 16               # variant index of the taxi and the police car (after CARS)
const V_POLICE := 17
const TRUCKS := [["delivery", "efefea"], ["delivery", "f0a040"], ["truck", "5c87c9"], ["garbage-truck", "efefea"], ["truck", "d6544c"]]
const SCOOT := ["8fd3b6", "efe3c2", "d4524b", "7fb6e0", "f0c24a"]
const BIKE := ["c8493f", "2f9e9a", "f0c24a", "efefea", "6f8fd6"]

static func register() -> void:
	var cache := {}                               # Kenney bodies read once per model while the meshes are built
	Props.register("vehicles_bus", {"road": true,
		"build": func(): return _bus_variants(cache), "place": _bus_spots,
		"r": 1.6, "free_r": 1.0, "dist": 150.0, "density": 1.0, "regions": ["downtown"],
		"collider": {"box": Vector3(2.55, 2.85, 10.4)}})
	Props.register("vehicles_dolmus", {"road": true,
		"build": func(): return _dolmus_variants(), "place": _dolmus_spots,
		"r": 1.6, "free_r": 1.0, "dist": 150.0, "density": 1.0, "regions": ["downtown"],
		"collider": {"box": Vector3(2.1, 2.5, 6.0)}})
	Props.register("vehicles_truck", {"road": true,
		"build": func(): return _truck_variants(cache), "place": _truck_spots,
		"r": 1.6, "free_r": 1.0, "dist": 90.0, "density": [1.0, .85, .7], "regions": ["downtown"],
		"collider": {"box": Vector3(2.2, 2.45, 6.0)}})
	Props.register("vehicles_car", {"road": true,
		"build": func(): return _car_variants(cache), "place": _car_spots,
		"r": 1.6, "free_r": .9, "dist": 90.0, "density": [1.0, .8, .6], "regions": ["downtown"],
		"collider": {"box": Vector3(1.9, 1.45, 4.3)}})
	Props.register("vehicles_durak", {
		"build": _durak_mesh, "place": _durak_spots,
		"r": .3, "dist": 90.0, "density": 1.0, "regions": ["downtown"],
		"collider": {"cyl": Vector2(.08, 2.6)}})
	Props.register("vehicles_moto", {"road": true,
		"build": _moto_variants, "place": _moto_spots,
		"r": .9, "free_r": .5, "wall": 1.15, "dist": 50.0, "density": [1.0, .75, .5], "regions": ["downtown", "beach"]})
	Props.register("vehicles_bikes", {"solid": true,
		"build": _bike_variants, "place": _bike_spots,
		"r": 1.5, "free_r": 1.05, "wall": 1.0, "dist": 50.0, "density": [1.0, .75, .5], "regions": ["downtown", "park", "beach"]})
	_traffic(cache)

# ================================================================ placement: the kerb lanes
# one stable roll per kerb-lane slot (rounded to 10 cm, the same in every cell): what parks there
static func _slot(q: Vector2) -> String:
	var k := CityMap.roll(q.x, q.y, "vehicles_slot")
	if k < .035: return "bus"
	if k < .07: return "dolmus"
	if k < .12: return "truck"
	if k < .68: return "car"
	return ""

# a bus takes 10.4 m: two in a row = only the first; the slots either side of a bus stay empty
static func _bus_at(q: Vector2, dir: Vector2) -> bool:
	return _slot(q) == "bus" and _slot(q - dir * SP) != "bus"

static func _what(q: Vector2, dir: Vector2) -> String:
	if _bus_at(q, dir): return "bus"
	if _bus_at(q - dir * SP, dir) or _bus_at(q + dir * SP, dir): return ""
	var s := _slot(q)
	return "" if s == "bus" else s

# keep-clear and the walkers' squares along the whole length (Props tests the middle only, with the kind's r)
static func _room(q: Vector2, dir: Vector2, half: float) -> bool:
	for k in [-1.0, 1.0]:
		var e: Vector2 = q + dir * (half - .9) * k
		if not CityMap.is_clear(e.x, e.y, 1.0) or CityMap.in_the_way(e.x, e.y, 1.0): return false
	return true

static func _kerb(rect: Rect2, what: String, half: float) -> Array:
	var out := []
	for s in CityMap.parking_slots(rect, SP, OFF):
		var q: Vector2 = s["pos"]
		if _what(q, s["dir"]) == what and _room(q, s["dir"], half): out.append(s)
	return out

# a parked car is never perfectly straight
static func _park(s: Dictionary, v: int, salt: String) -> Dictionary:
	var q: Vector2 = s["pos"]
	var k := CityMap.roll(q.x, q.y, salt + "_j")
	var a := Props.at(q + (s["out"] as Vector2) * (k - .5) * .3, float(s["yaw"]) + (k - .5) * .07, v)
	return a

static func _bus_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	var n := _route_boards().size()
	for s in _kerb(rect, "bus", 5.2):
		var q: Vector2 = s["pos"]
		var a := Props.at(q, s["yaw"], int(CityMap.roll(q.x, q.y, "vehicles_route") * n))
		a["read"] = ["otobus", "", "meet"]
		out.append(a)
	return out

static func _dolmus_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	var n := _dolmus_cards().size()
	for s in _kerb(rect, "dolmus", 3.0):
		var a := _park(s, int(CityMap.roll(s["pos"].x, s["pos"].y, "vehicles_dest") * n), "dolmus")
		a["read"] = ["dolmus", Sehir.sign("dolmus")]
		out.append(a)
	return out

static func _truck_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in _kerb(rect, "truck", 3.0):
		var q: Vector2 = s["pos"]
		var v := int(CityMap.roll(q.x, q.y, "vehicles_truckv") * TRUCKS.size())
		var a := _park(s, v, "truck")
		a["read"] = ["cop_kamyonu" if TRUCKS[v][0] == "garbage-truck" else "kamyon", "", "meet"]
		out.append(a)
	return out

static func _car_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in _kerb(rect, "car", 2.2):
		var q: Vector2 = s["pos"]
		var k := CityMap.roll(q.x, q.y, "vehicles_carv")
		var along: float = q.y if s["ns"] else q.x
		var corner := absf(along - roundf(along / 40.0) * 40.0) < 14.0      # the first slot after a crossing
		var v: int
		if corner and k < .22: v = V_POLICE
		elif k < .32: v = V_TAXI
		else: v = int(CityMap.roll(q.x, q.y, "vehicles_carc") * CARS.size())
		var a := _park(s, v, "car")
		if v == V_TAXI: a["read"] = ["taksi", Sehir.sign("taksi")]
		elif v == V_POLICE: a["read"] = ["polis_arabasi", Sehir.sign("polis_arabasi")]
		elif CityMap.roll(q.x, q.y, "vehicles_araba") < .35: a["read"] = ["araba", "", "meet"]
		out.append(a)
	return out

# the DURAK pole: on the sidewalk, 0.7 m in from the kerb, level with the bus's front door / the dolmuş's door
static func _durak_spots(rect: Rect2, _rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in CityMap.parking_slots(rect, SP, OFF):
		var q: Vector2 = s["pos"]; var dir: Vector2 = s["dir"]
		var w := _what(q, dir)
		if w != "bus" and w != "dolmus": continue
		var fwd: Vector2 = Vector2(sin(float(s["yaw"])), cos(float(s["yaw"])))
		var p: Vector2 = q + (s["out"] as Vector2) * (CityMap.ROAD_HW - OFF + .7) + fwd * (3.2 if w == "bus" else 1.0)
		if CityMap.surface(p.x, p.y) != CityMap.SIDEWALK: continue
		var a := Props.at(p, CityMap.yaw_of(-(s["out"] as Vector2)))       # its face looks at the street
		a["read"] = ["durak", Sehir.sign("durak")]
		out.append(a)
	return out

# ================================================================ placement: the sidewalk edge
static func _moto_spots(rect: Rect2, rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in CityMap.curb_slots(rect, 5.0, 1.15, 4.0):
		var q: Vector2 = s["pos"]
		if CityMap.roll(q.x, q.y, "vehicles_moto") > .085: continue
		var a := Props.at(q, float(s["yaw"]) + rng.randf_range(-.12, .12), rng.randi() % 5)
		if rng.randf() < .4: a["read"] = ["motosiklet", "", "meet"]
		out.append(a)
	return out

# 9.7.1 (life/bustle.gd): every scooter group and bike rack that may stand on this block's kerb: [centre, out (from the
# kerb inwards or outwards, either way: a line across the kerb), half length along the kerb]. The same rolls as below.
static func kerb_things(blk: Rect2) -> Array:
	var out := []
	var r := blk.grow(.1)
	for s in CityMap.curb_slots(r, 5.0, 1.15, 4.0):
		var q: Vector2 = s["pos"]
		if CityMap.roll(q.x, q.y, "vehicles_moto") <= .085: out.append([q, (s["out"] as Vector2).normalized(), 1.3])
	for s in CityMap.curb_slots(r, 6.0, 1.2, 5.0):
		var q: Vector2 = s["pos"]
		var near_park := CityMap.region_of(q.x + (s["out"] as Vector2).x * 10.0, q.y + (s["out"] as Vector2).y * 10.0) == "park"
		if CityMap.roll(q.x, q.y, "vehicles_bike") <= (.2 if near_park else .08): out.append([q, (s["out"] as Vector2).normalized(), 1.75])
	return out

static func _bike_spots(rect: Rect2, rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in CityMap.curb_slots(rect, 6.0, 1.2, 5.0):
		var q: Vector2 = s["pos"]
		var near_park := CityMap.region_of(q.x + (s["out"] as Vector2).x * 10.0, q.y + (s["out"] as Vector2).y * 10.0) == "park"
		if CityMap.roll(q.x, q.y, "vehicles_bike") > (.2 if near_park else .08): continue
		var a := Props.at(q, float(s["yaw"]), rng.randi() % 3)
		if rng.randf() < .5: a["read"] = ["bisiklet", "", "meet"]
		out.append(a)
	return out

# ================================================================ tiles
static func _crunch(c: Color) -> Color:          # the PS1's 15-bit colour
	return Color(roundf(c.r * 31.0) / 31.0, roundf(c.g * 31.0) / 31.0, roundf(c.b * 31.0) / 31.0, 1.0)

static func _tiles() -> void:
	Kit.tile("vehicles_glass", 16, 16, func(i: Image):
		i.fill(Color("5a6d8f"))
		Kit.p_rect(i, 0, 0, 16, 3, Color("8ea3c2"))                        # the sky in the top of the glass
		for k in 5: Kit.p_rect(i, 9 + k, 4 + k, 2, 1, Color("7489ab"))     # a glint
		Kit.p_frame(i, Color("47536b")))
	Kit.tile("vehicles_door", 16, 32, func(i: Image):                   # a bus door: two glass leaves
		i.fill(Color("5a6d8f"))
		Kit.p_rect(i, 0, 0, 16, 4, Color("8ea3c2"))
		Kit.p_rect(i, 7, 0, 2, 32, Color("47536b")); Kit.p_frame(i, Color("47536b"))
		Kit.p_rect(i, 2, 18, 4, 1, Color("c9ced8")); Kit.p_rect(i, 10, 18, 4, 1, Color("c9ced8")))
	Kit.tile("vehicles_plate", 16, 8, func(i: Image):                   # a Turkish plate: white, the blue TR strip
		i.fill(Color("f2f2ee"))
		Kit.p_rect(i, 0, 0, 3, 8, Color("2d5fae"))
		for x in [5, 7, 9, 11, 13]: Kit.p_rect(i, x, 3, 1, 3, Color("4a4d58"))
		Kit.p_frame(i, Color("4a4d58")))
	Kit.tile("vehicles_spoke", 16, 16, func(i: Image):                  # a bicycle wheel (cut layer: the middle is see-through)
		Kit.p_ring(i, 8, 8, 7.6, 1.6, Color("3d404b"))
		Kit.p_rect(i, 7, 2, 1, 12, Color("a9aeb8")); Kit.p_rect(i, 2, 7, 12, 1, Color("a9aeb8"))
		Kit.p_rect(i, 7, 7, 2, 2, Color("6b7080")))
	Kit.tile("vehicles_kurye", 16, 16, func(i: Image):                  # the courier's box
		i.fill(Color("d9483e"))
		Kit.p_rect(i, 0, 0, 16, 3, Color("e9685d"))
		Kit.p_rect(i, 4, 6, 8, 6, Color("f2f2ee")); Kit.p_rect(i, 6, 8, 4, 2, Color("d9483e")))
	Kit.tile("vehicles_led", 8, 8, func(i: Image): i.fill(Color("3a3640")))

static func _taxi_tile() -> String:
	return Kit.text_tile(Sehir.sign("taksi"), {"px": 12, "fg": Color("2b2b33"), "bg": Color("ffd23c")})

static func _polis_tile() -> String:
	return Kit.text_tile(Sehir.sign("polis_arabasi"), {"px": 12, "fg": Color("2d5fae"), "bg": Color("f4f4f2")})

static func _dolmus_tile() -> String:
	return Kit.text_tile(Sehir.sign("dolmus"), {"px": 12, "fg": Color("2b2b33"), "bg": Color("ffd23c")})

# ================================================================ Kenney bodies
# a Kenney car read once: its body (no wheels) as raw arrays, the wheels' boxes, the body's box
static func _src(name: String, cache: Dictionary) -> Dictionary:
	if cache.has(name): return cache[name]
	var root := Kit.model(KC + name)
	var V := PackedVector3Array(); var N := PackedVector3Array(); var U := PackedVector2Array(); var I := PackedInt32Array()
	var wheels := []; var box := AABB(); var first := true
	for mi in Kit._mesh_nodes(root):
		var x := Kit._to_root(mi, root)
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		if str(mi.name).begins_with("wheel"):
			wheels.append(x * mesh.get_aabb()); continue
		for s in mesh.get_surface_count():
			if mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES: continue
			var a := mesh.surface_get_arrays(s)
			var sv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var sn = a[Mesh.ARRAY_NORMAL]; var su = a[Mesh.ARRAY_TEX_UV]; var si = a[Mesh.ARRAY_INDEX]
			var i0 := V.size()
			for k in sv.size():
				V.append(x * sv[k])
				N.append((x.basis * (sn[k] as Vector3)).normalized() if sn != null else Vector3.UP)
				U.append(su[k] if su != null else Vector2.ZERO)
			if si == null or (si as PackedInt32Array).is_empty():
				for k in sv.size(): I.append(i0 + k)
			else:
				for k in si: I.append(i0 + int(k))
		var bb: AABB = x * mesh.get_aabb()
		box = bb if first else box.merge(bb); first = false
	root.free()
	if not cache.has("_pal"):
		var t = load(PAL) if ResourceLoader.exists(PAL) else null
		var img: Image = (t as Texture2D).get_image() if t is Texture2D else Image.create(8, 8, false, Image.FORMAT_RGBA8)
		if img.is_compressed(): img.decompress()
		cache["_pal"] = img
	var d := {"v": V, "n": N, "uv": U, "i": I, "wheels": wheels, "box": box, "name": name}
	cache[name] = d
	return d

# the palette colour under a uv; the paint swatch (column `col`, rows 4-7) repainted with `paint`, its shading kept
static func _pal(img: Image, uv: Vector2, col: int, paint: Color) -> Color:
	var w := img.get_width(); var h := img.get_height()
	var px := clampi(int(uv.x * w), 0, w - 1); var py := clampi(int(uv.y * h), 0, h - 1)
	var c := img.get_pixel(px, py)
	if col >= 0 and px * 8 / w == col and py * 16 / h >= 4 and py * 16 / h < 8:
		var base := img.get_pixel(col * w / 8 + 4, py)        # the flat left half of the swatch
		var k := clampf(c.get_luminance() / maxf(base.get_luminance(), .01), .4, 1.2)
		c = Color(minf(1.0, paint.r * k), minf(1.0, paint.g * k), minf(1.0, paint.b * k))
	return _crunch(c)

# Pour a Kenney body into the mesher at its real size (fit = W, H, L; standing on y 0, centred on z), with 8-sided
# PS1 wheels. Returns the body's box in the vehicle's own space (for lights, plates, signs).
static func _ken(m: Kit.Mesher, src: Dictionary, paint: Color) -> AABB:
	var box: AABB = src["box"]; var fit: Vector3 = FIT[src["name"]]
	var k := Vector3(fit.x / box.size.x, fit.y / box.end.y, fit.z / box.size.z)
	var cz := box.get_center().z
	var img: Image = src.get("_img") if src.has("_img") else null
	var col: int = PAINT.get(src["name"], -1)
	var V: PackedVector3Array = src["v"]; var N: PackedVector3Array = src["n"]; var U: PackedVector2Array = src["uv"]
	m.layer = "solid"
	var B: Array = m._buf()
	var white := Kit.uv("white").get_center()
	var pal: Image = img
	# PS1 crunch by vertex clustering: every corner snaps to the first corner seen in its GRID cell, corners of the same
	# colour in a cell become one, and triangles that collapse are dropped. Kenney's bevels and little chamfers go,
	# the silhouette and the colour areas stay (~900 -> ~300 triangles a car), and no cracks (a cell has one position).
	var rep := {}; var seen := {}; var remap := PackedInt32Array(); remap.resize(V.size())
	for j in V.size():
		var p := Vector3(V[j].x * k.x, V[j].y * k.y, (V[j].z - cz) * k.z)
		var q := Vector3i((p / GRID).round())
		if rep.has(q): p = rep[q]
		else: rep[q] = p
		var n := Vector3(N[j].x / k.x, N[j].y / k.y, N[j].z / k.z).normalized()
		var c := _pal(pal, U[j], col, paint)
		var l := m._lit((m.xf.basis * n).normalized())
		var lc := Color(c.r * l, c.g * l, c.b * l)
		var key := [q, lc.to_rgba32()]
		if seen.has(key): remap[j] = seen[key]; continue
		var at: int = (B[0] as PackedVector3Array).size()
		seen[key] = at; remap[j] = at
		B[0].append(m.xf * p); B[1].append((m.xf.basis * n).normalized()); B[2].append(white); B[3].append(lc)
	var I: PackedInt32Array = src["i"]
	for t in range(0, I.size() - 2, 3):
		var a := remap[I[t]]; var b := remap[I[t + 1]]; var c := remap[I[t + 2]]
		var pa: Vector3 = B[0][a]; var pb: Vector3 = B[0][b]; var pc: Vector3 = B[0][c]
		if pa.is_equal_approx(pb) or pb.is_equal_approx(pc) or pa.is_equal_approx(pc): continue
		B[4].append(a); B[4].append(b); B[4].append(c)
	for wb: AABB in src["wheels"]:
		var c := wb.get_center()
		_wheel(m, Vector3(c.x * k.x, c.y * k.y, (c.z - cz) * k.z), wb.size.y * .5 * k.y, wb.size.x * k.x * .9)
	return AABB(Vector3(box.position.x * k.x, 0, -fit.z * .5), Vector3(fit.x, fit.y, fit.z))

# the box around the body's vertices above `y0` (original Kenney units), in the vehicle's space: a taxi's roof sign
static func _top(src: Dictionary, y0: float) -> AABB:
	var box: AABB = src["box"]; var fit: Vector3 = FIT[src["name"]]
	var k := Vector3(fit.x / box.size.x, fit.y / box.end.y, fit.z / box.size.z)
	var cz := box.get_center().z
	var out := AABB(); var first := true
	for p: Vector3 in (src["v"] as PackedVector3Array):
		if p.y < y0: continue
		var q := Vector3(p.x * k.x, p.y * k.y, (p.z - cz) * k.z)
		if first: out = AABB(q, Vector3.ZERO); first = false
		else: out = out.expand(q)
	return out

# an 8-sided wheel on an axle along x (outer face capped), a 6-sided hubcap
static func _wheel(m: Kit.Mesher, c: Vector3, r: float, w: float, hub := Color("b9bdc8")) -> void:
	var was := m.xf
	var s := 1.0 if c.x >= 0.0 else -1.0
	m.xf = was * Transform3D(Basis(Vector3(0, 0, 1), -PI * .5 * s), c - Vector3(w * .5 * s, 0, 0))
	m.cyl(Vector3.ZERO, r, w, 8, {"side": Color("3d4049"), "top": Color("464953")})
	m.cyl(Vector3(0, w + .012, 0), r * .55, 0.0, 6, {"side": null, "top": hub})
	m.xf = was

static func _plates(m: Kit.Mesher, b: AABB, y: float) -> void:
	for z in [b.end.z, b.position.z]:
		m.box(Vector3(0, y, z), Vector3(.5, .13, .04), {"front": "vehicles_plate", "back": "vehicles_plate", "side": Color("4a4d58")})

# head and tail lights: boxes just proud of the nose and the tail (night = Kit's glowing layer, for moving vehicles)
static func _lights(m: Kit.Mesher, b: AABB, y: float, dx: float, night: bool, ty := -1.0) -> void:
	var was := m.layer
	if night: m.layer = "night"
	var head = Kit.tile_color(Color("fff2b0")) if night else Color("eae6d2")
	var tail = Kit.tile_color(Color("ff3a3a")) if night else Color("b8423f")
	for s in [-1.0, 1.0]:
		m.box(Vector3(dx * s, y, b.end.z + .01), Vector3(.34, .16, .06), head)
		m.box(Vector3(dx * s, ty if ty > 0.0 else y + .05, b.position.z - .01), Vector3(.3, .14, .06), tail)
	m.layer = was

# one parked / moving Kenney vehicle
static func _ken_mesh(name: String, paint: String, cache: Dictionary, night := false) -> ArrayMesh:
	_tiles()
	var src := _src(name, cache); src["_img"] = cache["_pal"]
	var m := Kit.mesher()
	var b := _ken(m, src, Color(paint) if paint != "" else Color.WHITE)
	_plates(m, b, b.size.y * .24)
	if night: _lights(m, b, b.size.y * .36, b.size.x * .33, true)
	match name:
		"taxi":                                                      # TAKSİ on both faces of the roof sign
			var t := _top(src, src["box"].end.y - .17)
			for z in [t.end.z + .01, t.position.z - .01]:
				var face := 0.0 if z > 0.0 else PI
				_face(m, Vector3(0, t.get_center().y, z), t.size.x * .92, maxf(t.size.y, .14) * .95, _taxi_tile(), face)
		"police":                                                    # POLİS on the doors, a blue stripe, the light bar
			for s in [-1.0, 1.0]:
				_face(m, Vector3((b.size.x * .5 + .015) * s, b.size.y * .42, -.1), 1.3, .3, _polis_tile(), PI * .5 * s)
				m.box(Vector3((b.size.x * .5 + .005) * s, b.size.y * .29, 0), Vector3(.02, .12, b.size.z * .86), Color("2d5fae"))
			var top := b.size.y + .02
			m.box(Vector3(-.3, top + .07, -.15), Vector3(.5, .14, .26), Color("d64040"))
			m.box(Vector3(.3, top + .07, -.15), Vector3(.5, .14, .26), Color("3a6fd8"))
	return m.commit()

static func _face(m: Kit.Mesher, c: Vector3, w: float, h: float, skin, yaw := 0.0) -> void:
	var was := m.xf
	m.xf = was * Transform3D(Basis(Vector3.UP, yaw), c)
	m.board(Vector3.ZERO, w, h, skin)
	m.xf = was

static func _car_variants(cache: Dictionary) -> Array:
	var out := []
	for c in CARS: out.append(_ken_mesh(c[0], c[1], cache))
	out.append(_ken_mesh("taxi", "ffc21e", cache))                    # V_TAXI: Antalya's taxi yellow
	out.append(_ken_mesh("police", "", cache))                        # V_POLICE
	return out

static func _truck_variants(cache: Dictionary) -> Array:
	var out := []
	for c in TRUCKS: out.append(_ken_mesh(c[0], c[1], cache))
	return out

# ================================================================ code-built: the bus and the dolmuş
# Routes from Sehir: the LED board shows the number and where it goes ("AT01 ÜNİVERSİTE")
static func _route_boards() -> Array:
	var out := []
	for r in Sehir.data().get("routes", []):
		var to := Sehir.upper(str(r["to"]))
		if to.length() <= 12: out.append("%s %s" % [r["no"], to])
	if out.is_empty(): out = [Sehir.sign("otobus")]
	return out.slice(0, 4)

static func _dolmus_cards() -> Array:
	var out := []
	for r in Sehir.data().get("routes", []):
		for k in ["to", "from"]:
			var n := Sehir.upper(str(r[k]))
			if n.length() <= 9 and not out.has(n): out.append(n)
	if out.is_empty(): out = [Sehir.sign("dolmus")]
	return out.slice(0, 3)

# a boxy city bus, 10.4 m: white with a teal band, a glass band of bays, two doors on the kerb side (-x), the LED board
static func _bus_body(m: Kit.Mesher, night: bool) -> AABB:
	_tiles()
	var L := 10.4; var W := 2.5; var H := 2.95
	var white := Color("e9ecef"); var teal := Color("2aa39d"); var grey := Color("8d93a1")
	var hl := L * .5
	m.box(Vector3(0, .62, 0), Vector3(W, .62, L), white)                                   # the low sides (y .31 - .93)
	m.box(Vector3(0, 1.08, 0), Vector3(W, .3, L), teal)                                    # the band
	m.box(Vector3(0, 2.66, 0), Vector3(W, .58, L), {"side": white, "top": Color("dfe3e8")})   # the roof
	m.box(Vector3(0, 3.04, -.6), Vector3(W * .62, .2, 2.4), Color("c3c8d0"))               # the roof AC unit
	# the glass band: bays down both sides, the windscreen, the rear window
	var bays := 7; var bw := (L - .3) / bays
	for i in bays:
		var z0 := -hl + .15 + i * bw
		for s in [-1.0, 1.0]:
			_face(m, Vector3(W * .5 * s, 1.80, z0 + bw * .5), bw, 1.14, "vehicles_glass", PI * .5 * s)
	m.box(Vector3(0, 1.8, 0), Vector3(W - .04, 1.14, L - .04), {"top": null, "side": Color("4b5a77")})   # inside (seen past an edge)
	_face(m, Vector3(0, 1.72, hl + .005), W - .1, 1.3, "vehicles_glass")                   # windscreen
	_face(m, Vector3(0, 1.85, -hl - .005), W - .3, .9, "vehicles_glass", PI)                # rear window
	for z in [hl - 1.0, -.6]:                                                               # the doors (kerb side)
		_face(m, Vector3(-W * .5 - .012, 1.25, z), 1.15, 1.9, "vehicles_door", -PI * .5)
	for z in [hl + .05, -hl - .05]:
		m.box(Vector3(0, .42, z), Vector3(W + .04, .22, .14), grey)                        # bumpers
	m.box(Vector3(0, 2.55, hl + .03), Vector3(W * .82, .26, .06), "vehicles_led")         # the LED board's frame
	for s in [-1.0, 1.0]:                                                                   # the "rabbit ear" mirrors
		m.box(Vector3(s * (W * .5 + .12), 2.35, hl + .25), Vector3(.05, .05, .5), grey)
		m.box(Vector3(s * (W * .5 + .14), 2.05, hl + .48), Vector3(.08, .5, .06), Color("4b5a77"))
	for z in [hl - 2.4, -hl + 2.9]:
		for s in [-1.0, 1.0]: _wheel(m, Vector3(s * (W * .5 - .2), .5, z), .5, .36)
	var b := AABB(Vector3(-W * .5, 0, -hl), Vector3(W, H, L))
	_lights(m, b, .65, W * .36, night, .8)
	_plates(m, b, .62)
	return b

static func _bus_mesh(board: String, night: bool) -> ArrayMesh:
	var m := Kit.mesher()
	_bus_body(m, night)
	var led := Kit.sign(board, 2.0, .2, {"px": 12, "fg": Color("ffb43a"), "bg": Color("3a3640"), "night": true, "thick": .02})
	return Kit.merge([m.commit(), [led, Transform3D(Basis(), Vector3(0, 2.45, 5.2 + .065))]])

static func _bus_variants(_cache: Dictionary) -> Array:
	return _route_boards().map(func(t): return _bus_mesh(t, false))

# the dolmuş: a Sprinter-style minibus, 6 m, cream with a yellow band, DOLMUŞ on the roof, a sloped nose
static func _dolmus_body(m: Kit.Mesher, night: bool) -> AABB:
	_tiles()
	var L := 6.0; var W := 2.05; var H := 2.62
	var cream := Color("efebe0"); var band := Color("f0b429"); var grey := Color("8d93a1")
	var hl := L * .5; var nose := hl - 1.0                          # the cab's glass starts here
	m.box(Vector3(0, .7, 0), Vector3(W, .78, L), cream)                                    # y .31 - 1.09
	m.box(Vector3(0, 1.16, 0), Vector3(W, .14, L), band)
	m.box(Vector3(0, 2.44, -.55), Vector3(W, .36, L - 1.1), {"side": cream, "top": Color("e4e0d4")})   # roof, back of the cab
	var bays := 4; var z0 := -hl + .1; var bw := (nose - .5 - z0) / bays
	for i in bays:
		for s in [-1.0, 1.0]:
			_face(m, Vector3(W * .5 * s, 1.74, z0 + bw * (i + .5)), bw, .98, "vehicles_glass", PI * .5 * s)
	m.box(Vector3(0, 1.74, -.55), Vector3(W - .04, .98, L - 1.14), {"top": null, "side": Color("4b5a77")})
	_face(m, Vector3(0, 1.74, -hl - .005), W - .3, .8, "vehicles_glass", PI)
	_face(m, Vector3(-W * .5 - .012, 1.4, nose - 1.25), .95, 1.6, "vehicles_door", -PI * .5)   # the sliding door
	# the cab: the glass leans back from the bonnet to the roof; side windows are triangles + a quad
	var gx := W * .5 - .02
	m.quad(Vector3(-gx, 1.23, nose + .5), Vector3(gx, 1.23, nose + .5), Vector3(gx, 2.26, nose - .45), Vector3(-gx, 2.26, nose - .45), "vehicles_glass")
	for s in [-1.0, 1.0]:
		var x: float = W * .5 * s
		var a := Vector3(x, 1.23, nose - .5); var b := Vector3(x, 1.23, nose + .5); var c := Vector3(x, 2.26, nose - .45); var d := Vector3(x, 2.26, nose - .5)
		if s > 0: m.quad(b, a, d, c, "vehicles_glass")
		else: m.quad(a, b, c, d, "vehicles_glass")
	m.box(Vector3(0, 2.44, nose - .47), Vector3(W, .36, .06), cream)                       # the roof's front edge
	_face(m, Vector3(0, 2.75, nose - .4), 1.0, .28, _dolmus_tile())                         # DOLMUŞ on the roof
	m.box(Vector3(0, 2.75, nose - .44), Vector3(1.04, .3, .06), Color("ffd23c"))
	for z in [hl + .03, -hl - .03]: m.box(Vector3(0, .42, z), Vector3(W + .04, .2, .12), grey)
	for z in [hl - 1.1, -hl + 1.2]:
		for s in [-1.0, 1.0]: _wheel(m, Vector3(s * (W * .5 - .18), .38, z), .38, .3)
	var b := AABB(Vector3(-W * .5, 0, -hl), Vector3(W, H, L))
	_lights(m, b, .82, W * .34, night, 1.0)
	_plates(m, b, .55)
	return b

static func _dolmus_mesh(card: String, night: bool) -> ArrayMesh:
	var m := Kit.mesher()
	_dolmus_body(m, night)
	var sign := Kit.sign(card, .78, .2, {"px": 12, "fg": Color("2b2b33"), "bg": Color("f4f4f2"), "thick": .02})
	var x := Transform3D(Basis(Vector3(1, 0, 0), -.75), Vector3(.35, 1.32, 1.95))          # on the dashboard, behind the glass
	return Kit.merge([m.commit(), [sign, x]])

static func _dolmus_variants() -> Array:
	return _dolmus_cards().map(func(t): return _dolmus_mesh(t, false))

# ================================================================ the DURAK pole
static func _durak_mesh() -> Mesh:
	var m := Kit.mesher()
	var tile := Kit.text_tile(Sehir.sign("durak"), {"px": 12, "fg": Color("f4f4f2"), "bg": Color("2d5fae")})
	m.cyl(Vector3.ZERO, .05, 2.75, 6, Color("9aa0ab"))
	m.box(Vector3(0, 2.42, 0), Vector3(.66, .36, .05), {"front": tile, "back": tile, "side": Color("2d5fae")})
	m.box(Vector3(0, 2.15, 0), Vector3(.5, .12, .045), Color("f0c24a"))                   # the yellow route strip
	m.box(Vector3(0, 1.35, .06), Vector3(.34, .46, .08), {"front": Color("f2f2ee"), "side": Color("9aa0ab")})   # the timetable
	return m.commit()

# ================================================================ scooters and the courier's motorbike
static func _scooter(m: Kit.Mesher, at: Vector3, yaw: float, paint: Color) -> void:
	var was := m.xf
	m.xf = was * Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3(0, 0, 1), .07), at)       # leaning on its stand
	var dark := Color("4b4652"); var grey := Color("a3a8b4")
	m.box(Vector3(0, .5, -.38), Vector3(.5, .4, .78), paint)                  # the round back (a box, PS1)
	m.box(Vector3(0, .76, -.32), Vector3(.32, .1, .62), dark)                 # the seat
	m.box(Vector3(0, .3, .12), Vector3(.34, .07, .5), grey)                   # the floorboard
	m.box(Vector3(0, .62, .42), Vector3(.44, .62, .07), paint)                # the leg shield
	m.box(Vector3(0, .98, .5), Vector3(.1, .38, .1), paint)                   # the steering column
	m.box(Vector3(0, 1.17, .5), Vector3(.6, .06, .08), grey)                  # handlebar
	m.box(Vector3(0, 1.12, .56), Vector3(.15, .12, .05), Color("eae6d2"))     # the headlight
	m.box(Vector3(0, .36, .6), Vector3(.2, .12, .34), paint)                  # the mudguard
	_wheel(m, Vector3(0, .2, .6), .2, .1, grey)
	_wheel(m, Vector3(0, .2, -.58), .2, .12, grey)
	m.xf = was

static func _courier(m: Kit.Mesher, at: Vector3, yaw: float) -> void:
	var was := m.xf
	m.xf = was * Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3(0, 0, 1), .08), at)
	var body := Color("5d7fb8"); var dark := Color("4b4652"); var grey := Color("a3a8b4")
	m.box(Vector3(0, .62, .12), Vector3(.3, .26, .5), body)                   # the tank
	m.box(Vector3(0, .7, -.3), Vector3(.26, .1, .5), dark)                    # the seat
	m.box(Vector3(0, .45, -.05), Vector3(.24, .3, .6), grey)                  # the engine
	m.box(Vector3(0, .95, .42), Vector3(.08, .5, .08), grey)                  # forks
	m.box(Vector3(0, 1.15, .45), Vector3(.66, .05, .07), grey)
	m.box(Vector3(0, 1.05, .52), Vector3(.16, .14, .07), Color("eae6d2"))
	m.box(Vector3(0, 1.02, -.52), Vector3(.48, .44, .44), {"side": "vehicles_kurye", "top": Color("e9685d")})   # the box
	_wheel(m, Vector3(0, .27, .62), .27, .1, grey)
	_wheel(m, Vector3(0, .27, -.58), .27, .12, grey)
	m.xf = was

# 0, 1: one scooter, 2: two, 3: two and the courier, 4: the courier alone (the group lines up along the kerb, local x)
static func _moto_variants() -> Array:
	_tiles()
	var out := []
	var sets := [[0], [1], [2, 3], [1, 0, -1], [-1]]
	for k in sets.size():
		var m := Kit.mesher()
		var n: int = sets[k].size()
		for i in n:
			var x := (i - (n - 1) * .5) * .85
			var c: int = sets[k][i]
			if c < 0: _courier(m, Vector3(x, 0, 0), .05)
			else: _scooter(m, Vector3(x, 0, 0), -.06 + i * .05, Color(SCOOT[(c + k) % SCOOT.size()]))
		out.append(m.commit())
	return out

# ================================================================ bicycles at a rack
static func _bicycle(m: Kit.Mesher, at: Vector3, frame: Color) -> void:
	var was := m.xf
	m.xf = was * Transform3D(Basis(), at)
	var grey := Color("6b7080")
	# the wheels: see-through ring boards, the frame: thin bars
	m.layer = "cut"
	for z in [.52, -.52]: _face(m, Vector3(0, .34, z), .68, .68, "vehicles_spoke", PI * .5)
	for z in [.52, -.52]: _face(m, Vector3(0, .34, z), .68, .68, "vehicles_spoke", -PI * .5)
	m.layer = "solid"
	_bar(m, Vector3(0, .34, -.52), Vector3(0, .62, -.05), frame)      # chain stay + seat stay
	_bar(m, Vector3(0, .34, -.52), Vector3(0, .34, -.05), frame)
	_bar(m, Vector3(0, .34, -.05), Vector3(0, .8, -.12), frame)       # seat tube
	_bar(m, Vector3(0, .34, -.05), Vector3(0, .8, .38), frame)        # down tube
	_bar(m, Vector3(0, .78, -.1), Vector3(0, .8, .38), frame)         # top tube
	_bar(m, Vector3(0, .34, .52), Vector3(0, .95, .4), grey)          # fork
	m.box(Vector3(0, .95, .4), Vector3(.5, .04, .05), grey)           # handlebar
	m.box(Vector3(0, .86, -.13), Vector3(.12, .05, .24), Color("4b4652"))   # saddle
	m.xf = was

static func _bar(m: Kit.Mesher, a: Vector3, b: Vector3, col: Color) -> void:
	var d := b - a
	var was := m.xf
	var up := d.normalized()
	var side := Vector3(1, 0, 0)
	var fwd := side.cross(up).normalized()
	m.xf = was * Transform3D(Basis(side, up, fwd), (a + b) * .5)
	m.box(Vector3.ZERO, Vector3(.045, d.length(), .045), col)
	m.xf = was

# a Sheffield rack of three hoops along the kerb (local x), bikes standing across it (their length along z)
static func _bike_variants() -> Array:
	_tiles()
	var out := []
	var who := [[0], [1, 2], [0, 2, 3]]
	for k in who.size():
		var m := Kit.mesher()
		var steel := Color("a9aeb8")
		for i in 3:
			var x := (i - 1) * .9
			m.box(Vector3(x, .4, -.3), Vector3(.05, .8, .05), steel); m.box(Vector3(x, .4, .3), Vector3(.05, .8, .05), steel)
			m.box(Vector3(x, .8, 0), Vector3(.05, .05, .65), steel)
		var spots := [-1.35, -.45, .45, 1.35]
		for j in (who[k] as Array).size():
			var slot: int = who[k][j]
			_bicycle(m, Vector3(spots[slot] * .98, 0, .05 * (j % 2)), Color(BIKE[(slot + k * 2) % BIKE.size()]))
		out.append(m.commit())
	return out

# ================================================================ moving traffic
# a taxi, a dolmuş, a city bus and a delivery van take over four of 7.2's six cars in WorldLife: the same lines, lanes, bounces,
# honks and hits (WorldLife._cars); "reach" stretches the hit along a long body. One mesh each (Kit's solid + night
# layers) plus 7.2's two light halos and a blob shadow. Registered with the kinds, so --props=off leaves them out too.
const TRAFFIC := [["taxi", 11.0, 14.0], ["dolmus", 10.0, 13.0], ["bus", 8.5, 10.5], ["delivery", 9.0, 12.0]]

static func _traffic(cache: Dictionary) -> void:
	var L := WorldLife.me
	if L == null or not is_instance_valid(L) or L.world == null or L.has_meta("vehicles_traffic"): return
	for a in OS.get_cmdline_user_args():          # --props=id,id without "vehicles_traffic": leave them out (perf baselines)
		if a.begins_with("--props=") and a != "--props=off" and not a.substr(8).split(",").has("vehicles_traffic"): return
	L.set_meta("vehicles_traffic", true)
	# the same number of cars as 7.2 (same frame cost): four of 7.2's six step aside for the taxi, dolmuş, bus and van
	var drop := mini(TRAFFIC.size(), maxi(0, L.cars.size() - 2))
	for k in drop:
		var old: Dictionary = L.cars.pop_front()
		if is_instance_valid(old["g"]): (old["g"] as Node).queue_free()
	for i in TRAFFIC.size():
		var t: Array = TRAFFIC[i]
		var mesh: ArrayMesh; var b: AABB
		match str(t[0]):
			"bus":
				var m := Kit.mesher(); b = _bus_body(m, true)
				var boards := _route_boards()
				var led := Kit.sign(boards[i % boards.size()], 2.0, .2, {"px": 12, "fg": Color("ffb43a"), "bg": Color("3a3640"), "night": true, "thick": .02})
				mesh = Kit.merge([m.commit(), [led, Transform3D(Basis(), Vector3(0, 2.45, 5.2 + .065))]])
			"dolmus":
				var m := Kit.mesher(); b = _dolmus_body(m, true)
				mesh = m.commit()
			_:
				var paint := "ffc21e" if t[0] == "taxi" else "efefea"
				mesh = _ken_mesh(str(t[0]), paint, cache, true)
				var fit: Vector3 = FIT[str(t[0])]
				b = AABB(Vector3(-fit.x * .5, 0, -fit.z * .5), fit)
		var g := Node3D.new(); g.name = "Traffic_" + str(t[0]); L.world.add_child(g)
		var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.add_child(mi)
		var halos := [L._halo(g, Vector3(0, b.size.y * .3, b.end.z + .2), Color("fff0b0"), 3.4), L._halo(g, Vector3(0, b.size.y * .3, b.position.z - .15), Color("ff2d3a"), 2.2)]
		var sq := QuadMesh.new(); sq.size = Vector2(b.size.x + .6, b.size.z + .7); sq.orientation = PlaneMesh.FACE_Y
		var sm := StandardMaterial3D.new(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; sm.albedo_color = Color(0, 0, 0, .4)
		sm.albedo_texture = SkyCycle.glow_tex(false, 16); sm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		var sh := MeshInstance3D.new(); sh.mesh = sq; sh.material_override = sm; sh.position.y = .04
		sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.add_child(sh)
		var lane: float = [-2.2, 2.2].pick_random()
		L.cars.append({"g": g, "ax": "x" if i % 2 == 1 else "z", "line": float(WorldLife.LINES.pick_random()), "lane": lane,
			"u": randf_range(-150, 80), "dir": 1.0 if lane > 0 else -1.0, "sp": randf_range(float(t[1]), float(t[2])),
			"halos": halos, "honk": 0.0, "gy": 0.0, "gt": 0.0, "reach": maxf(0.0, b.size.z * .5 - 2.2)})
