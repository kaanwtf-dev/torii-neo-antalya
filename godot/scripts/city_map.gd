# CityMap (8.3, part of the CITY KIT, see godot/CITY_KIT.md): what is where in Neo Antalya, so nobody guesses.
# city.glb is the frozen 7.2 world; this is the same layout as numbers (7.2's buildWorld / buildRiver / buildSuburb /
# terrain functions) plus city_data.json (building footprints, lamp posts) and the game's own data files.
# Everything is static: CityMap.is_road(x, z), no instance. x / z are world metres; a Vector2 is always (x, z).
#
#   what's under a point    surface(x,z) -> ROAD / SIDEWALK / APRON / BUILDING / PARK / PLAZA / SAND / WATER / GRASS / BANK / DECK / OTHER
#                           is_road, is_sidewalk, is_water, is_walkable, region_of (downtown / riverside / westbank / beach /
#                           park / hill / suburbs / sea / other = the far zones), has_traffic (7.2's cars drive there)
#   heights                 terrain_y (the 7.2 height function, no physics), ground_y (a real ray onto the city), roof_y(b)
#   blocks + buildings      blocks, block_at, blocks_in(rect); buildings, building_at, buildings_in(rect), nearest_wall
#   deterministic helpers   rng(cx, cz, salt), roll(...), and slots: curb_slots / corner_slots / wall_slots / roof_slots /
#                           road_slots / parking_slots / intersections / scatter, all for a Rect2 (a Props cell)
#   KEEP-CLEAR              keep_clear(x, z, r, tag), keep_rect(rect, tag), is_clear(x, z, r): every gameplay spot is in
#                           it (spawn, checkpoints, mission steps, quest givers, tutors, shops, tavla tables, hotspots,
#                           interactables, chests, nazars, weapon spots, gods, lamp posts, the bike), so no prop blocks one
#   free of the real city   is_free(x, z, r, h): a physics box against city.glb itself (baked palms, benches, kiosks, walls)
#
# Dev: --aerial=DIR,cx,cz,size --citymap draws all of it over the tile (see dev_overlay).
class_name CityMap
extends RefCounted

# ---------------------------------------------------------------- surfaces
const ROAD := 0          # a carriageway with lane marks (downtown streets, the suburb streets, the mountain road)
const SIDEWALK := 1      # the paved 31 x 31 m plots between the streets (and the West Bank plots)
const APRON := 2         # plain asphalt that is not a street: the north / south edges, the beach promenade, the runway
const BUILDING := 3      # inside a building footprint
const PARK := 4          # grass inside the city (the two parks)
const PLAZA := 5         # special paved / dirt squares (bazaar, arena, Old Soul's terrace)
const SAND := 6          # the beach
const WATER := 7         # the river and the sea
const GRASS := 8         # the terrain outside the old city (hills, suburbs)
const BANK := 9          # the two raised river banks
const DECK := 10         # Tower Bridge: deck and ramps
const OTHER := 11        # far-away zones, nothing
const SURF_NAME := ["road", "sidewalk", "apron", "building", "park", "plaza", "sand", "water", "grass", "bank", "deck", "other"]

# ---------------------------------------------------------------- the layout (7.2 buildWorld)
const ROAD_HW := 4.5                 # half a street: asphalt runs 4.5 m either side of the centre line
const PLOT_HW := 15.5                # half a block (31 x 31 m of sidewalk)
const PX := [-180.0, -140.0, -100.0, -60.0, -20.0, 20.0, 60.0]                       # block centres, x
const PZ := [-220.0, -180.0, -140.0, -100.0, -60.0, -20.0, 20.0, 60.0, 100.0, 140.0]         # block centres, z
const ROAD_X := [-160.0, -120.0, -80.0, -40.0, 0.0, 40.0, 80.0]                      # streets running north-south (x = const)
const ROAD_Z := [-240.0, -160.0, -120.0, -80.0, -40.0, 0.0, 40.0, 80.0, 120.0]               # streets running east-west (z = const). 9.7: z -200 is K Caddesi, no cars (Carsi)
const GRID_X0 := -193.0              # the streets' extent (west: the river bank; east: the boardwalk rail)
const GRID_X1 := 99.0
const GRID_Z0 := -244.5               # (9.7: the new quarter; it was -195.5)
const GRID_Z1 := 155.5
const CITY_X0 := -250.0              # the old city's ground plane (dead flat, y = 0)
const CITY_X1 := 170.0
const CITY_Z0 := -250.0
const CITY_Z1 := 210.0
const RIVER_X0 := -227.0             # water between the banks
const RIVER_X1 := -201.0
const BANK_W := 8.0                  # each bank: 8 m of raised sand (y .16) outside the water
const BEACH_X0 := 100.0
const SEA_X := 130.0
const BEACH_Z0 := -230.0
const BEACH_Z1 := 190.0
const WEST_X := -256.0               # the West Bank: four 30 x 31 plots along x = -256
const WEST_PZ := [-140.0, -60.0, 20.0, 100.0]
# the island: everything outside this rectangle (and short of the far zones) is open sea (seen on --aerial tiles)
const LAND_X0 := -520.0
const LAND_X1 := 152.0
const LAND_Z0 := -424.0
const LAND_Z1 := 332.0
const BRIDGE := {"x0": -236.0, "x1": -192.0, "ramp": 13.0, "hw": 5.5, "top": 3.55}
const CAR_LINES := [-120.0, -80.0, -40.0, 0.0, 40.0]      # 7.2's cars drive these streets (both directions, both axes)
const PED_LOOP := 17.0               # walkers circle their square 17 m from its centre (downtown: 1.5 m out in the gutter)
# special ground inside the grid: [cx, cz, w, d, surface, name]
const SPECIAL := [
	[20.0, -60.0, 29.0, 29.0, PARK, "park"], [-60.0, 60.0, 29.0, 29.0, PARK, "kitap"],
	[-140.0, 60.0, 30.0, 30.0, PLAZA, "bazaar"], [-180.0, -20.0, 24.0, 24.0, PLAZA, "arena"],
	[-20.0, -51.0, 26.0, 14.0, PLAZA, "oldsoul"]]
# (7.2's "runway" strip on the z=120 street is gone since 8.3: CityFix deleted it, it's a normal street again)
# suburb + mountain roads painted into the terrain (7.2 TROADS): width, polyline
const TROADS := [
	[15.0, [Vector2(6, 206), Vector2(6, 250), Vector2(4, 300), Vector2(6, 336)]],
	[13.0, [Vector2(-140, 251), Vector2(126, 251)]], [13.0, [Vector2(-140, 289), Vector2(126, 289)]],
	[13.0, [Vector2(-140, 327), Vector2(126, 327)]],
	[13.0, [Vector2(-206, -196), Vector2(-250, -232), Vector2(-252, -268), Vector2(-262, -300)]]]
# 7.2 LAND: [peak?, x, z, r, h]
const LAND := [[true, -382.0, -300.0, 127.0, 58.0], [false, -292.0, -256.0, 58.0, 14.0], [false, -172.0, -312.0, 54.0, 9.0],
	[false, -30.0, 272.0, 112.0, 8.0], [false, 88.0, 300.0, 82.0, 10.0], [false, -132.0, 286.0, 82.0, 7.0], [false, 40.0, 248.0, 72.0, 5.0]]
const FEATHER := 70.0

# ---------------------------------------------------------------- data
static var blocks: Array = []        # {id, rect: Rect2, c: Vector2, col, row, west: bool, special: String}
static var buildings: Array = []     # {id, x, z, hw, hd, h (roof height), rect: Rect2 (the walls), block: id / -1, house: bool}
static var lamp_posts: PackedVector2Array = []
static var ped_loops: Array = []     # Vector4: centre + half sizes of every rectangle a walker circles (people.json "ped": cx, cz, hx / hz = PED_LOOP)
static var spawn := Vector2(-24, -8)
static var keep_list: Array = []     # every keep-clear circle: [x, z, r, tag]
static var keep_rects: Array = []    # [Rect2, tag]
static var _loaded := false
static var _bgrid := {}              # Vector2i (20 m) -> Array of building ids
static var _keep := {}               # Vector2i (8 m) -> Array of Vector3(x, z, r)
static var _pads: Array = []         # the suburb houses' level pads: Vector3(x, z, y)
static var _world: Node3D
static var _probe: BoxShape3D
const BG := 20.0
const KG := 8.0

# call once the 3D world exists (Props.setup does): heights and is_free need its physics space
static func setup(world: Node3D) -> void:
	_world = world
	ensure()

static func ensure() -> void:
	if not _loaded: _load()

# main._drop_statics: nothing here holds a GPU resource but the probe shape; the world reference must go on a reload,
# and the data is read again on the next look (so keep_clear calls made by a system at runtime never pile up)
static func drop() -> void:
	_world = null; _probe = null; _loaded = false

static func _load() -> void:
	_loaded = true
	blocks.clear(); buildings.clear(); lamp_posts.clear(); keep_list.clear(); keep_rects.clear(); _bgrid.clear(); _keep.clear(); _pads.clear()
	ped_loops.clear()
	var P = _json("res://assets/npc/people.json")
	if P is Array:
		for d in P:
			if d is Dictionary and d.get("ped") is Dictionary:
				var c := Vector4(float(d["ped"].get("cx", 0)), float(d["ped"].get("cz", 0)), float(d["ped"].get("hx", PED_LOOP)), float(d["ped"].get("hz", PED_LOOP)))
				if not ped_loops.has(c): ped_loops.append(c)
	for i in PX.size():
		for j in PZ.size():
			var c := Vector2(PX[i], PZ[j])
			var r := Rect2(c.x - PLOT_HW, c.y - PLOT_HW, PLOT_HW * 2, PLOT_HW * 2)
			var nr := Bulvar.block_rect(c.x, c.y)                  # 9.6: the blocks on Capitol Mall, the Capitol's
			if nr.size.x > 0.0: r = nr
			if r.position.x < GRID_X0: r = Rect2(GRID_X0, r.position.y, r.end.x - GRID_X0, r.size.y)     # the west column ends at the river bank
			blocks.append({"id": blocks.size(), "rect": r, "c": r.get_center(), "col": i, "row": j, "west": false, "special": ""})
	for pz in WEST_PZ:
		blocks.append({"id": blocks.size(), "rect": Rect2(WEST_X - 15.0, pz - PLOT_HW, 30.0, PLOT_HW * 2), "c": Vector2(WEST_X, pz), "col": -1, "row": -1, "west": true, "special": ""})
	for s in SPECIAL:
		var b := block_at(s[0], s[1])
		if b >= 0 and s[4] != APRON: blocks[b]["special"] = s[5]
	# 7.2's suburb pads (planSuburb): a house every 38 m on three rows, none on the road through
	for row in 3:
		for i in 8:
			var hx := -140.0 + i * 38.0
			if absf(hx - 6.0) < 15.0: continue
			_pads.append(Vector3(hx, 232.0 + row * 38.0, _raw_land(hx, 232.0 + row * 38.0)))
	# the real footprints and roof heights, baked from city.glb (tools/city/bake_city_map.py). city_data.json's
	# "colliders" are NOT used: they came from a different run of 7.2's random city and half of them are wrong.
	var baked = _json("res://assets/city/city_map.json")
	if baked is Dictionary:
		for c in baked.get("buildings", []):
			var x := float(c[0]); var z := float(c[1]); var hw := float(c[2]); var hd := float(c[3])
			var id := buildings.size()
			var mv := Bulvar.moved(x, z)
			if not mv.is_empty(): x = mv[0]; z = mv[1]; hw = mv[2]; hd = mv[3]      # 9.6: Trader Joe's, the little shop
			if Sacramento.is_gone(x, z) or Bulvar.is_gone(x, z) or Kongre.is_gone(x, z) or CityFix.is_gone(x, z): x = 9000.0; z = 9000.0; hw = .1; hd = .1      # 9.1: cut for the Ziggurat (the ids stay). 9.4.3: the old airport terminal too: its shops floated on the street
			var roof := float(c[4])
			if Kongre.is_old(x, z): var kb := Kongre.BODY; x = kb.get_center().x; z = kb.get_center().y; hw = kb.size.x * .5; hd = kb.size.y * .5; roof = Kongre.ROOF      # 9.2: the new Capitol
			buildings.append({"id": id, "x": x, "z": z, "hw": hw, "hd": hd, "h": roof, "rect": Rect2(x - hw, z - hd, hw * 2, hd * 2),
				"block": block_at(x, z), "house": z > 215.0 and x < 400.0 and _is_pad(x, z), "noroof": (not mv.is_empty() and x < -90.0) or roof == Kongre.ROOF})
			for gx in range(int(floor((x - hw) / BG)), int(floor((x + hw) / BG)) + 1):
				for gz in range(int(floor((z - hd) / BG)), int(floor((z + hd) / BG)) + 1):
					var k := Vector2i(gx, gz)
					if not _bgrid.has(k): _bgrid[k] = []
					(_bgrid[k] as Array).append(id)
	for c in Carsi.baked():                                     # 9.7: the new quarter's houses (the arena and the cathedral: Carsi.inside)
		var id := buildings.size(); var x: float = c[0]; var z: float = c[1]
		buildings.append({"id": id, "x": x, "z": z, "hw": c[2], "hd": c[3], "h": c[4], "rect": Rect2(x - c[2], z - c[3], c[2] * 2, c[3] * 2), "block": block_at(x, z), "house": false, "noroof": false})
		for gx in range(int(floor((x - c[2]) / BG)), int(floor((x + c[2]) / BG)) + 1):
			for gz in range(int(floor((z - c[3]) / BG)), int(floor((z + c[3]) / BG)) + 1):
				var k := Vector2i(gx, gz)
				if not _bgrid.has(k): _bgrid[k] = []
				(_bgrid[k] as Array).append(id)
	var data = _json("res://assets/city/city_data.json")
	if data is Dictionary:
		for lp in CityFix.lamp_posts(data.get("lampPosts", [])): lamp_posts.append(Vector2(lp[0], lp[2]))   # 8.3: 6 gone, 30 moved
		var sp = data.get("spawn")
		if sp is Array and sp.size() >= 3: spawn = Vector2(sp[0], sp[2])
	_fill_keep_clear()

static func _is_pad(x: float, z: float) -> bool:
	for p in _pads:
		if absf(p.x - x) < 1.0 and absf(p.y - z) < 1.0: return true
	return false

# ---------------------------------------------------------------- what's under a point
static func surface(x: float, z: float) -> int:
	ensure()
	if x > 400.0 or z > 470.0: return OTHER
	if building_at(x, z) >= 0 or Sacramento.inside(x, z) or EskiSehir.inside(x, z) or Kongre.PORT.has_point(Vector2(x, z)): return BUILDING
	if absf(z) <= BRIDGE["hw"] and x > BRIDGE["x0"] - BRIDGE["ramp"] and x < BRIDGE["x1"] + BRIDGE["ramp"]: return DECK
	var bv := Bulvar.surf(x, z)                                # 9.6: Capitol Mall and its towers
	if bv < 0: bv = Carsi.surf(x, z)                           # 9.7: K Caddesi and the new quarter
	if bv >= 0: return bv
	if x > RIVER_X0 and x < RIVER_X1: return WATER
	if (x >= RIVER_X0 - BANK_W and x <= RIVER_X0) or (x >= RIVER_X1 and x <= RIVER_X1 + BANK_W): return BANK
	if x >= SEA_X: return WATER
	if x < LAND_X0 or z < LAND_Z0 or z > LAND_Z1: return WATER     # the sea round the island
	if x < RIVER_X0 - BANK_W:                                  # across the river
		if x >= -282.0 and z >= -240.0 and z <= 200.0:
			for pz in WEST_PZ:
				if absf(x - WEST_X) <= 15.0 and absf(z - pz) <= PLOT_HW: return SIDEWALK
			if x >= CITY_X0: return APRON
		return ROAD if road_dist(x, z) < 0.0 else GRASS
	if z < CITY_Z0 or z > CITY_Z1:                             # the hills north of the city, the suburb south of it
		if x > 152.0: return OTHER
		return ROAD if road_dist(x, z) < 0.0 else GRASS
	if x >= BEACH_X0: return SAND if z >= BEACH_Z0 and z <= BEACH_Z1 else APRON
	for s in SPECIAL:
		if absf(x - s[0]) <= s[2] * .5 and absf(z - s[1]) <= s[3] * .5: return s[4]
	if Kongre.in_park(x, z): return PARK                       # 9.2: the green + the rose garden
	if _in_plot(x, z): return SIDEWALK
	return ROAD if _on_street(x, z) else APRON

static func _in_plot(x: float, z: float) -> bool:
	var i := int(floor((x + 200.0) / 40.0)); var j := int(floor((z + 240.0) / 40.0))
	if i < 0 or i >= PX.size() or j < 0 or j >= PZ.size(): return false
	return absf(x - PX[i]) <= PLOT_HW and absf(z - PZ[j]) <= PLOT_HW

static func _on_street(x: float, z: float) -> bool:
	var bv := Bulvar.surf(x, z)
	if bv < 0: bv = Carsi.surf(x, z)
	if bv >= 0: return bv == ROAD
	var lx := roundf(x / 40.0) * 40.0; var lz := roundf(z / 40.0) * 40.0
	if absf(x - lx) <= ROAD_HW and lx >= ROAD_X[0] and lx <= ROAD_X[-1] and z >= GRID_Z0 and z <= GRID_Z1: return true
	return absf(z - lz) <= ROAD_HW and lz >= ROAD_Z[0] and lz <= ROAD_Z[-1] and x >= GRID_X0 and x <= GRID_X1

# the streets' centre lines, the new quarter's too (9.7), and where a north-south street begins
static func road_xs() -> Array: return ROAD_X.duplicate()
static func road_zs() -> Array: return ROAD_Z.duplicate()
static func grid_z0(_x: float) -> float: return GRID_Z0

static func is_road(x: float, z: float) -> bool: return surface(x, z) == ROAD
static func is_sidewalk(x: float, z: float) -> bool: return surface(x, z) == SIDEWALK
static func is_water(x: float, z: float) -> bool: return surface(x, z) == WATER
# somewhere she can stand (not a building, not water)
static func is_walkable(x: float, z: float) -> bool:
	var s := surface(x, z)
	return s != BUILDING and s != WATER and s != OTHER

# 7.2's six cars drive the middle five streets (CAR_LINES), 2.2 m either side of the centre line: nothing solid there
static func has_traffic(x: float, z: float) -> bool:
	if not _on_street(x, z) or z < -196.0: return false          # (9.7: no car turns into the new quarter)
	if Bulvar.surf(x, z) == ROAD: return true
	for l in CAR_LINES:
		if absf(x - l) <= ROAD_HW or absf(z - l) <= ROAD_HW: return true
	return false

# Is a thing of radius r here in somebody's way: a car lane (has_traffic) or the square a walker circles (PED_LOOP m
# from one of the real walkers' centres in people.json, downtown and in the suburbs)? Cars and walkers ignore prop
# colliders (their ground rays skip Props.PROP_LAYER), so they would walk / drive straight through a solid prop there.
# Props refuses colliders on such spots by itself.
static func in_the_way(x: float, z: float, r := .5) -> bool:
	ensure()
	if has_traffic(x, z): return true
	var m := r + .45
	for c: Vector4 in ped_loops:
		var dx := absf(x - c.x) - c.z; var dz := absf(z - c.y) - c.w
		if dx > m or dz > m: continue
		if absf(maxf(dx, dz)) <= m: return true
	return false

# the nearest spot she can stand on: (x, z) itself unless it lies in a building or in the water (9.6: a save from before
# something was built there puts her beside it)
static func free_spot(x: float, z: float) -> Vector2:
	if is_walkable(x, z) or x > 400.0: return Vector2(x, z)
	for r in range(1, 40):
		for a in 16:
			var q := Vector2(x, z) + Vector2.from_angle(TAU * a / 16.0) * float(r)
			if is_walkable(q.x, q.y) and is_walkable(q.x + .8, q.y) and is_walkable(q.x - .8, q.y) and is_walkable(q.x, q.y + .8) and is_walkable(q.x, q.y - .8) and is_free(q.x, q.y, .5): return q
	return Vector2(x, z)

static func region_of(x: float, z: float) -> String:
	if x > 400.0 or z > 470.0: return "other"
	if x < LAND_X0 or z < LAND_Z0 or z > LAND_Z1 or x >= SEA_X: return "sea"
	if x < CITY_X0 or z < CITY_Z0: return "hill"
	if z > CITY_Z1: return "suburbs"
	if x >= BEACH_X0: return "beach"
	if x < RIVER_X0 - BANK_W: return "westbank"
	if x <= RIVER_X1 + BANK_W: return "riverside"
	if Carsi.GREEN.has_point(Vector2(x, z)): return "park"
	for s in SPECIAL:
		if s[4] == PARK and absf(x - s[0]) <= s[2] * .5 and absf(z - s[1]) <= s[3] * .5: return "park"
	return "downtown"

# metres to the nearest suburb / mountain road's edge (negative = on it)
static func road_dist(x: float, z: float) -> float:
	var best := 1e9; var p := Vector2(x, z)
	for r in TROADS:
		var pts: Array = r[1]
		for i in pts.size() - 1:
			var q := Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1])
			best = minf(best, p.distance_to(q) - float(r[0]) * .5)
	return best

# ---------------------------------------------------------------- heights
static func _smooth(u: float) -> float: return u * u * (3.0 - 2.0 * u)

static func _city_mask(x: float, z: float) -> float:
	var ox := maxf(maxf(CITY_X0 - x, x - CITY_X1), 0.0); var oz := maxf(maxf(CITY_Z0 - z, z - CITY_Z1), 0.0)
	return clampf(maxf(ox, oz) / FEATHER, 0.0, 1.0)

static func _raw_land(x: float, z: float) -> float:
	var cm := _city_mask(x, z)
	if cm <= 0.0: return 0.0
	var y := 0.0
	for L in LAND:
		var d := Vector2(x - L[1], z - L[2]).length()
		if d >= L[3]: continue
		var u: float = 1.0 - d / L[3]
		var h: float = L[4] * _smooth(u)
		if L[0]: h -= sin(d * .075) * 1.1 * (1.0 - u * u)
		var near_city: bool = L[1] - L[3] < CITY_X1 and L[1] + L[3] > CITY_X0 and L[2] - L[3] < CITY_Z1 and L[2] + L[3] > CITY_Z0
		if near_city: h *= cm
		y = maxf(y, h)
	return y

# 7.2's groundY(): the hills, the suburb's level house plots, the bridge; 0 in the flat old city. No physics needed,
# so it works before the world exists. It does NOT know about kerbs, steps or the balcony: ground_y does.
static func terrain_y(x: float, z: float) -> float:
	ensure()
	if absf(z) <= BRIDGE["hw"]:
		if x >= BRIDGE["x0"] and x <= BRIDGE["x1"]: return BRIDGE["top"]
		var out: float = (x - BRIDGE["x1"]) if x > BRIDGE["x1"] else (BRIDGE["x0"] - x)
		if out >= 0.0 and out <= BRIDGE["ramp"]: return BRIDGE["top"] * (1.0 - out / BRIDGE["ramp"])
	var base := _raw_land(x, z)
	if z < 200.0: return base
	var wsum := 0.0; var ysum := 0.0
	for p in _pads:
		var d := maxf(absf(x - p.x), absf(z - p.y)); var R := 8.0 * 2.3
		if d >= R: continue
		var w := 1.0 if d <= 8.0 else 1.0 - _smooth(clampf((d - 8.0) / (R - 8.0), 0.0, 1.0))
		ysum += p.z * w; wsum += w
	if wsum <= 0.0: return base
	return lerpf(base, ysum / wsum, minf(1.0, wsum))

# the real ground under a point: a ray onto city.glb from 3 m above the terrain (under roofs, awnings and palm
# crowns), ignoring her, the mobs and other props. Falls back to terrain_y when the world's physics isn't up yet.
static func ground_y(x: float, z: float) -> float:
	var ty := terrain_y(x, z)
	if not is_instance_valid(_world) or not _world.is_inside_tree(): return ty
	var space := _world.get_world_3d().direct_space_state
	if space == null: return ty
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, ty + 3.0, z), Vector3(x, ty - 4.0, z))
	q.collision_mask = Props.NOT_PROPS
	var ex: Array[RID] = []
	for _i in 6:
		q.exclude = ex
		var h := space.intersect_ray(q)
		if h.is_empty(): return ty
		if _is_city(h["collider"]): return h["position"].y
		ex.append(h["rid"])
	return ty

# the height of a building's roof (baked from city.glb; for a house: its eave). -1 = no such building.
static func roof_y(b: int) -> float:
	ensure()
	return float(buildings[b]["h"]) if b >= 0 and b < buildings.size() else -1.0

# the real city (any static body) but no prop: Props' own bodies sit on PROP_LAYER (masked off), and anything a kind
# spawns carries the "kit_prop" meta on itself or a parent (a spawned node's own StaticBody / AnimatableBody)
static func _is_city(o: Object) -> bool:
	if not (o is StaticBody3D): return false
	var n := o as Node
	while n != null:
		if n.has_meta("kit_prop"): return false
		n = n.get_parent()
	return true

# is this spot free of the REAL city: nothing of city.glb (or any other static thing: tavla tables, stalls) inside
# a box of half-width r between `lo` (.25) and h metres over the ground? Catches the baked palms, benches, carts,
# kiosks, fountains, lamp posts and walls that no list knows about. Other props, her and the mobs don't count.
static func is_free(x: float, z: float, r := .5, h := 1.6, y := INF, lo := .25) -> bool:
	if not is_instance_valid(_world) or not _world.is_inside_tree(): return true
	var space := _world.get_world_3d().direct_space_state
	if space == null: return true
	if _probe == null: _probe = BoxShape3D.new()
	if y == INF: y = ground_y(x, z)
	_probe.size = Vector3(r * 2.0, maxf(.1, h - lo), r * 2.0)
	var q := PhysicsShapeQueryParameters3D.new()
	q.collision_mask = Props.NOT_PROPS
	q.shape = _probe; q.transform = Transform3D(Basis(), Vector3(x, y + lo + maxf(.1, h - lo) * .5, z))
	for hit in space.intersect_shape(q, 12):
		if _is_city(hit["collider"]): return false
	return true

# ---------------------------------------------------------------- blocks and buildings
static func block_at(x: float, z: float) -> int:
	if Bulvar.CAP.has_point(Vector2(x, z)): z = -20.0; x = -60.0          # 9.6: two blocks in one
	if x < RIVER_X0 - BANK_W:
		for k in WEST_PZ.size():
			if absf(x - WEST_X) <= 15.0 and absf(z - WEST_PZ[k]) <= PLOT_HW: return PX.size() * PZ.size() + k
		return -1
	if not _in_plot(x, z): return -1
	return int(floor((x + 200.0) / 40.0)) * PZ.size() + int(floor((z + 240.0) / 40.0))

static func blocks_in(rect: Rect2) -> Array:
	ensure()
	return blocks.filter(func(b): return (b["rect"] as Rect2).intersects(rect))

static func building_at(x: float, z: float) -> int:
	ensure()
	var ids = _bgrid.get(Vector2i(int(floor(x / BG)), int(floor(z / BG))))
	if ids == null: return -1
	for id in ids:
		var b: Dictionary = buildings[id]
		if absf(x - b["x"]) <= b["hw"] and absf(z - b["z"]) <= b["hd"]: return id
	return -1

static func buildings_in(rect: Rect2) -> Array:
	ensure()
	var out := []; var seen := {}
	for gx in range(int(floor(rect.position.x / BG)), int(floor(rect.end.x / BG)) + 1):
		for gz in range(int(floor(rect.position.y / BG)), int(floor(rect.end.y / BG)) + 1):
			var ids = _bgrid.get(Vector2i(gx, gz))
			if ids == null: continue
			for id in ids:
				if not seen.has(id) and (buildings[id]["rect"] as Rect2).intersects(rect): seen[id] = true; out.append(buildings[id])
	out.sort_custom(func(a, b): return a["id"] < b["id"])
	return out

# the closest wall to a point: {b: building id, pos: Vector2 on the wall, out: Vector2 (its outward normal), dist}
# (dist < 0 = the point is inside that building). {} when no building is within `reach` metres.
static func nearest_wall(x: float, z: float, reach := 30.0) -> Dictionary:
	var best := {}; var bd := reach
	for b in buildings_in(Rect2(x - reach, z - reach, reach * 2, reach * 2)):
		var dx: float = x - b["x"]; var dz: float = z - b["z"]
		var ox: float = absf(dx) - b["hw"]; var oz: float = absf(dz) - b["hd"]
		var d: float
		var out: Vector2; var pos: Vector2
		if ox <= 0.0 and oz <= 0.0:                # inside: the nearest face
			if ox > oz: d = ox; out = Vector2(signf(dx), 0); pos = Vector2(b["x"] + signf(dx) * b["hw"], z)
			else: d = oz; out = Vector2(0, signf(dz)); pos = Vector2(x, b["z"] + signf(dz) * b["hd"])
		else:
			pos = Vector2(clampf(x, b["x"] - b["hw"], b["x"] + b["hw"]), clampf(z, b["z"] - b["hd"], b["z"] + b["hd"]))
			d = Vector2(x, z).distance_to(pos)
			out = Vector2(signf(dx), 0) if ox > oz else Vector2(0, signf(dz))
		if d < bd: bd = d; best = {"b": b["id"], "pos": pos, "out": out, "dist": d}
	return best

# ---------------------------------------------------------------- deterministic helpers
# the same numbers every launch for a cell (or anything with two ints) and a salt (a kind's id)
static func seed_of(a: int, b: int, salt := "") -> int:
	var h := (a * 73856093) ^ (b * 19349663) ^ (salt.hash() * 83492791)
	h = (h ^ (h >> 13)) * 1274126177
	return (h ^ (h >> 16)) & 0x7fffffff

static func rng(a: int, b: int, salt := "") -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new(); r.seed = seed_of(a, b, salt); r.state = seed_of(b, a, salt) + 1
	return r

# one stable number in [0, 1) for a spot (rounded to 10 cm) and a salt: "does this slot get one?" without an rng
static func roll(x: float, z: float, salt := "") -> float:
	return float(seed_of(int(roundf(x * 10.0)), int(roundf(z * 10.0)), salt) % 100000) / 100000.0

# the yaw that turns a model's +z towards a direction (x, z)
static func yaw_of(dir: Vector2) -> float: return atan2(dir.x, dir.y)

# Kerb-side spots: along every block edge inside `rect`, `inset` m in from the kerb, `spacing` m apart, keeping
# `corner` m free at both ends. Each: {pos: Vector2, out: Vector2 (towards the street), yaw (faces the street),
# along: Vector2, block, side (0 north, 1 east, 2 south, 3 west), i, surf}. Only spots on SIDEWALK (the west column's
# river edge and park / plaza edges drop out unless any_surface).
static func curb_slots(rect: Rect2, spacing := 4.0, inset := 1.0, corner := 3.5, any_surface := false) -> Array:
	var out := []
	for b in blocks_in(rect):
		var r: Rect2 = b["rect"]
		for side in 4:
			var o: Vector2 = [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)][side]
			var al := Vector2(-o.y, o.x)
			var mid := r.get_center() + o * (r.size * .5 - Vector2(inset, inset))
			var half: float = (r.size.x if side % 2 == 0 else r.size.y) * .5 - corner
			var n := int(floor(half * 2.0 / spacing)) + 1
			for i in n:
				var t := (i - (n - 1) * .5) * spacing
				var p := mid + al * t
				if not rect.has_point(p): continue
				var s := surface(p.x, p.y)
				if s != SIDEWALK and not any_surface: continue
				out.append({"pos": p, "out": o, "yaw": yaw_of(o), "along": al, "block": b["id"], "side": side, "i": i, "surf": s})
	return out

# The four corners of every block inside `rect`, `inset` m in from both kerbs: {pos, out (diagonal, towards the
# crossing), yaw, block, corner (0 NW, 1 NE, 2 SE, 3 SW), lamp: a lamp post stands within 2 m, surf}
static func corner_slots(rect: Rect2, inset := 1.5) -> Array:
	var out := []
	for b in blocks_in(rect):
		var r: Rect2 = b["rect"]
		for k in 4:
			var o: Vector2 = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)][k]
			var p := r.get_center() + o * (r.size * .5 - Vector2(inset, inset))
			if not rect.has_point(p): continue
			var lamp := false
			for lp in lamp_posts:
				if lp.distance_squared_to(p) < 4.0: lamp = true; break
			out.append({"pos": p, "out": o.normalized(), "yaw": yaw_of(o), "block": b["id"], "corner": k, "lamp": lamp, "surf": surface(p.x, p.y)})
	return out

# Spots along building walls inside `rect`: `off` m out from the wall, `spacing` m apart, `corner` m free at the
# ends. Each: {pos, out (away from the wall), yaw (faces away from the wall), along, b (building id), face (0 north,
# 1 east, 2 south, 3 west), i, w (the wall's length), front (this wall looks at the nearest street), surf}.
# A wall whose outside is another building, water or off the map gives nothing.
static func wall_slots(rect: Rect2, spacing := 3.0, off := .35, corner := 1.0) -> Array:
	var out := []
	for b in buildings_in(rect.grow(off + .1)):
		var c := Vector2(b["x"], b["z"]); var hs := Vector2(b["hw"], b["hd"])
		var front := _front_face(b)
		for face in 4:
			var o: Vector2 = [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)][face]
			var al := Vector2(-o.y, o.x)
			var w: float = (hs.x if face % 2 == 0 else hs.y) * 2.0
			var mid := c + o * (hs + Vector2(off, off))
			var half := w * .5 - corner
			if half < 0.0: continue
			var n := int(floor(half * 2.0 / spacing)) + 1
			for i in n:
				var p := mid + al * ((i - (n - 1) * .5) * spacing)
				if not rect.has_point(p): continue
				var s := surface(p.x, p.y)
				if s == BUILDING or s == WATER or s == OTHER: continue
				var q := p + o * 1.2                    # room in front of it?
				if building_at(q.x, q.y) >= 0: continue
				out.append({"pos": p, "out": o, "yaw": yaw_of(o), "along": al, "b": b["id"], "face": face, "i": i, "w": w, "front": face == front, "surf": s})
	return out

# which wall looks at the nearest street: on a block, the face closest to the block's edge; off the grid (the beach
# row at x 84-100, the north / south edges), the face with a ROAD nearest straight out of it (-1: none within 25 m)
static func _front_face(b: Dictionary) -> int:
	var blk: int = b["block"]
	if blk < 0:
		if b["house"]: return 2
		if b.has("_front"): return b["_front"]
		var best := -1; var bd := 26.0
		var c := Vector2(b["x"], b["z"]); var hs := Vector2(b["hw"], b["hd"])
		for face in 4:
			var o: Vector2 = [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)][face]
			for k in range(1, 26):
				if float(k) >= bd: break
				var q := c + o * (hs + Vector2(k, k))
				var s := surface(q.x, q.y)
				if s == BUILDING or s == WATER: break
				if s == ROAD: bd = k; best = face; break
		b["_front"] = best
		return best
	var r: Rect2 = blocks[blk]["rect"]
	var d := [(b["z"] - b["hd"]) - r.position.y, r.end.x - (b["x"] + b["hw"]), r.end.y - (b["z"] + b["hd"]), (b["x"] - b["hw"]) - r.position.x]
	var best := 0
	for i in 4:
		if d[i] < d[best]: best = i
	return best

# A grid of spots on the flat roofs inside `rect`, `inset` m in from the walls: {pos, y (roof height), b, edge: on
# the outer ring of the grid}. Houses have pitched roofs and give none.
static func roof_slots(rect: Rect2, spacing := 4.0, inset := 1.2) -> Array:
	var out := []
	for b in buildings_in(rect):
		if b["house"] or b["noroof"]: continue     # pitched roofs; a tower stands on it
		var hw: float = b["hw"] - inset; var hd: float = b["hd"] - inset
		if hw < 0.0 or hd < 0.0: continue
		var nx := int(floor(hw * 2.0 / spacing)) + 1; var nz := int(floor(hd * 2.0 / spacing)) + 1
		var y := roof_y(b["id"])
		for i in nx:
			for j in nz:
				var p := Vector2(b["x"] + (i - (nx - 1) * .5) * spacing, b["z"] + (j - (nz - 1) * .5) * spacing)
				if rect.has_point(p): out.append({"pos": p, "y": y, "b": b["id"], "edge": i == 0 or j == 0 or i == nx - 1 or j == nz - 1})
	return out

# Spots down the middle of every downtown street inside `rect`, `spacing` m apart (always at the same places:
# multiples of `spacing` along the street). Each: {pos, dir: Vector2 along the street, yaw, ns: bool (a north-south
# street), line (the street's x or z), cross: inside a crossing, traffic: 7.2's cars drive here}.
# Shift sideways yourself: pos + Vector2(-dir.y, dir.x) * 2.2 is the middle of a lane.
static func road_slots(rect: Rect2, spacing := 8.0) -> Array:
	var out := []
	for lx in ROAD_X:
		if lx < rect.position.x or lx >= rect.end.x: continue
		var z := ceilf(maxf(rect.position.y, GRID_Z0) / spacing) * spacing
		while z < minf(rect.end.y, GRID_Z1):
			out.append({"pos": Vector2(lx, z), "dir": Vector2(0, 1), "yaw": 0.0, "ns": true, "line": lx,
				"cross": _crossing(lx, z), "traffic": CAR_LINES.has(lx)})
			z += spacing
	for lz in ROAD_Z:
		if lz < rect.position.y or lz >= rect.end.y: continue
		var x := ceilf(maxf(rect.position.x, GRID_X0) / spacing) * spacing
		while x < minf(rect.end.x, GRID_X1):
			if lz == 0.0 and x > -192.0 and x < Bulvar.CAP.end.x: x += spacing; continue      # 9.6: the mall paints its own lanes
			if not _crossing(x, lz) or not ROAD_X.has(roundf(x / 40.0) * 40.0):       # crossings belong to the north-south street
				out.append({"pos": Vector2(x, lz), "dir": Vector2(1, 0), "yaw": PI * .5, "ns": false, "line": lz,
					"cross": _crossing(x, lz), "traffic": CAR_LINES.has(lz)})
			x += spacing
	return out

# Parking spots for cars: the kerb lane (`off` m from the centre line, both sides) of every downtown street WITHOUT
# traffic (the 5 traffic streets are full width: 7.2's cars use both lanes), `spacing` m apart, none in or within
# `gap` m of a crossing. Each: {pos, dir (along the street), yaw (a car's +z points along its side's driving direction),
# out (from the centre line to the kerb), ns, line, side (+1 / -1)}. Props still refuses a solid car on a walker's
# square (in_the_way): the kerb lanes next to a block that walkers circle stay empty.
static func parking_slots(rect: Rect2, spacing := 6.5, off := 3.1, gap := 3.0) -> Array:
	var out := []
	for s in road_slots(rect, spacing):
		if s["traffic"] or s["cross"]: continue
		var p: Vector2 = s["pos"]; var dir: Vector2 = s["dir"]
		var along: float = p.y if s["ns"] else p.x
		if not s["ns"] and (along > GRID_X1 - 5.0 or along < GRID_X0 + 4.0): continue      # 9.7: their noses stood in the boardwalk's rail
		var nearest := roundf(along / 40.0) * 40.0
		if s["ns"] and s["line"] <= -80.0 and absf(along) < ROAD_HW + gap + Bulvar.EXT + 3.0: continue      # 9.6: the mall is wider, and a bus is long
		if absf(along - nearest) < ROAD_HW + gap and (ROAD_Z if s["ns"] else ROAD_X).has(nearest): continue
		for side: int in [1, -1]:
			var o: Vector2 = Vector2(-dir.y, dir.x) * side
			var q: Vector2 = p + o * off
			if surface(q.x, q.y) != ROAD: continue
			out.append({"pos": q, "dir": dir, "yaw": yaw_of(dir * side), "out": o, "ns": s["ns"], "line": s["line"], "side": side})
	return out

static func _crossing(x: float, z: float) -> bool:
	var lx := roundf(x / 40.0) * 40.0; var lz := roundf(z / 40.0) * 40.0
	return absf(x - lx) <= ROAD_HW and absf(z - lz) <= ROAD_HW and ROAD_X.has(lx) and ROAD_Z.has(lz)

# the middle of every street crossing inside `rect`
static func intersections(rect: Rect2) -> Array:
	var out := []
	for lx in ROAD_X:
		for lz in ROAD_Z:
			if rect.has_point(Vector2(lx, lz)): out.append(Vector2(lx, lz))
	return out

# `n` tries at random spots inside `rect` that land on one of `surfaces` (e.g. [CityMap.SAND]): Array of Vector2
static func scatter(rect: Rect2, r: RandomNumberGenerator, n: int, surfaces: Array) -> Array:
	var out := []
	for _i in n:
		var p := Vector2(r.randf_range(rect.position.x, rect.end.x), r.randf_range(rect.position.y, rect.end.y))
		if surfaces.has(surface(p.x, p.y)): out.append(p)
	return out

# ---------------------------------------------------------------- KEEP-CLEAR
static func keep_clear(x: float, z: float, r: float, tag := "") -> void:
	ensure()
	keep_list.append([x, z, r, tag])
	for gx in range(int(floor((x - r) / KG)), int(floor((x + r) / KG)) + 1):
		for gz in range(int(floor((z - r) / KG)), int(floor((z + r) / KG)) + 1):
			var k := Vector2i(gx, gz)
			if not _keep.has(k): _keep[k] = []
			(_keep[k] as Array).append(Vector3(x, z, r))

static func keep_rect(rect: Rect2, tag := "") -> void:
	ensure()
	keep_rects.append([rect, tag])

# true when a thing of radius r at (x, z) touches no keep-clear spot
static func is_clear(x: float, z: float, r := .5) -> bool:
	ensure()
	for kr in keep_rects:
		if (kr[0] as Rect2).grow(r).has_point(Vector2(x, z)): return false
	for gx in range(int(floor((x - r) / KG)), int(floor((x + r) / KG)) + 1):
		for gz in range(int(floor((z - r) / KG)), int(floor((z + r) / KG)) + 1):
			var cell = _keep.get(Vector2i(gx, gz))
			if cell == null: continue
			for c in cell:
				var rr: float = c.z + r
				if (c.x - x) * (c.x - x) + (c.y - z) * (c.y - z) < rr * rr: return false
	return true

# every gameplay spot, from the game's own data (so a new mission or quest is covered without touching this)
static func _fill_keep_clear() -> void:
	keep_clear(spawn.x, spawn.y, 4.0, "spawn")
	keep_clear(-20, -11, 2.5, "bike"); keep_clear(-25.5, -7, 1.5, "bandit")
	# her bike is parked facing south: W rides straight to the road (8.3 tour: a phone box stood in that lane)
	keep_rect(Rect2(-21.5, -11.0, 3.0, 7.0), "bike")
	for lp in lamp_posts: keep_clear(lp.x, lp.y, 1.0, "lamp")
	var mainc: Dictionary = (load("res://scripts/main.gd") as GDScript).get_script_constant_map()
	for cp in mainc.get("CHECKPOINTS", []): keep_clear(cp[0], cp[1], 3.0, "checkpoint")
	# missions: every step target, delivery goal, pickup and mob spawn point
	var M = _json("res://assets/missions/missions.json")
	if M is Dictionary:
		for ms in M.get("missions", []):
			for st in ms.get("steps", []):
				if st.has("x") and st.has("z"):
					var r := 3.0
					match str(st.get("t")):
						"zone": r = minf(float(st.get("r", 6.0)), 6.0)
						"boss": r = 7.0
						"god", "choice", "travel": r = 4.0
						"kill", "photo": r = 2.5
					keep_clear(float(st["x"]), float(st["z"]), r, "mission")
				if st.get("to") is Array: keep_clear(float(st["to"][0]), float(st["to"][1]), 3.0, "mission")
				for sp in st.get("spots", []): if sp is Array and sp.size() >= 2: keep_clear(float(sp[0]), float(sp[1]), 1.8, "mission")      # 10.4 puzzle steps
				for mb in st.get("mobs", []):                        # kill steps: where the mobs spawn
					if mb is Dictionary and mb.get("x") is Array and mb.get("z") is Array: keep_clear(float(mb["x"][0]), float(mb["z"][0]), 3.0, "mission")
			# a pickup lands at random in [x0 + a, x0 + b] x [z0 + c, z0 + d]: keep that whole spread clear
			for pk in ms.get("pickups", []):
				if pk.get("x") is Array and pk.get("z") is Array:
					var sp := 0.0
					for k in [1, 2]:
						if (pk["x"] as Array).size() > k: sp = maxf(sp, absf(float(pk["x"][k])))
						if (pk["z"] as Array).size() > k: sp = maxf(sp, absf(float(pk["z"][k])))
					keep_clear(float(pk["x"][0]), float(pk["z"][0]), 1.5 + sp, "pickup")
		for zk in M.get("zspawn", {}): keep_clear(float(M["zspawn"][zk]["x"]), float(M["zspawn"][zk]["z"]), 4.0, "travel")
	var Q = _json("res://assets/side/quests.json")
	if Q is Dictionary:
		for g in Q.get("QGIVERS", []): keep_clear(float(g["x"]), float(g["z"]), 3.0, "quest")
		for qd in Q.get("QUESTS", []):
			for part in qd.get("parts", []):
				for st in part.get("steps", []):
					if st.has("x") and st.has("z"): keep_clear(float(st["x"]), float(st["z"]), 2.5, "quest")
					for k in ["to", "from"]:
						if st.get(k) is Array: keep_clear(float(st[k][0]), float(st[k][1]), 2.5, "quest")
					if st.get("spawn") is Dictionary: keep_clear(float(st["spawn"]["x"]), float(st["spawn"]["z"]), 2.5, "quest")
					# every point list: race rings (pts, wider), chase / escort paths, pages to collect, delivery stops, cats
					for k in ["pts", "path", "pickups", "stops", "cats", "spots"]:      # (10.4: + puzzle spots)
						if not (st.get(k) is Array): continue
						for pt in st[k]:
							if pt is Array and pt.size() >= 2: keep_clear(float(pt[0]), float(pt[1]), 4.0 if k == "pts" else (1.8 if k == "spots" else 2.5), "quest")
	for tp in Tarih.data(): keep_clear(float(tp["x"]), float(tp["z"]), 1.6, "plaque")       # 9.4
	var T = _json("res://assets/side/tutors.json")
	if T is Dictionary:
		for n in T.get("NPCS", []): keep_clear(float(n["x"]), float(n["z"]), 3.0, "tutor")
		for n in T.get("SOUL", []): keep_clear(float(n["x"]), float(n["z"]), 2.0, "tutor")
		var sp = T.get("SOUL_POS")
		if sp is Array: keep_clear(float(sp[0]), float(sp[1]) + 6.0, 4.0, "tutor")       # Old Soul's door, south of its wall
	var V = _json("res://assets/side/tavla.json")
	if V is Dictionary:
		for n in V.get("TVNPC", []): keep_clear(float(n["x"]), float(n["z"]), 3.5, "tavla")
	var S = _json("res://assets/side/shop.json")
	if S is Dictionary:
		for n in S.get("VENDORS", []): keep_clear(float(n["x"]), float(n["z"]), 3.5, "shop")
	var H = _json("res://assets/side/hotspots.json")
	if H is Dictionary:
		for n in H.get("HOTSPOTS", []): keep_clear(float(n["x"]), float(n["z"]), 3.0, "hotspot")
	var I = _json("res://assets/items/items.json")
	if I is Dictionary:
		for s in I.get("NZ_SPOTS", []): keep_clear(float(s[0]), float(s[1]), 1.5, "nazar")
		for s in I.get("CHEST_SPOTS", []): keep_clear(float(s[0]), float(s[1]), 2.5, "chest")
		for s in I.get("WSPOTS", []): keep_clear(float(s[0]), float(s[1]), 2.0, "weapon")
	var Y = _json("res://assets/story/story72.json")
	if Y is Dictionary:
		for g in Y.get("gods", []): keep_clear(float(g["x"]), float(g["z"]), 4.5, "god")
	# everyone who stands or sits somewhere (shopkeepers, café regulars, named people); walkers have no spot
	var P = _json("res://assets/npc/people.json")
	if P is Array:
		for d in P:
			if d is Dictionary and d.get("kind") != "ped": keep_clear(float(d.get("x", 0)), float(d.get("z", 0)), 1.5, "npc")
	# the E things that live in scripts
	for f in Interactables.FOUNTAINS: keep_clear(f[0], f[1], 4.0, "fountain")
	for f in Interactables.SIMIT:
		keep_clear(f[0], f[1], 3.0, "simit")
		keep_rect(Rect2(f[0] - 1.3, f[1] - 3.3, 2.6, 2.6), "simit")            # the baked cart itself (2 m behind the trigger)
	# the bazaar's ten baked stalls (7.2: 4.4 x 3.4 canopies at x -150..-130, z 52 / 65): nobody gets planted inside one
	for i in 5:
		for j in 2: keep_rect(Rect2(-150.0 + i * 5.0 - 2.4, 52.0 + j * 13.0 - 1.9, 4.8, 3.8), "bazaar")
	keep_clear(Interactables.DJB.x, Interactables.DJB.y, 4.0, "dj")
	keep_clear(Interactables.JOSH_AT.x, Interactables.JOSH_AT.z, 3.0, "josh")
	keep_clear(Hotspots.DOORXZ.x, Hotspots.DOORXZ.y, 3.0, "door"); keep_clear(Hotspots.DOORUP.x, Hotspots.DOORUP.y, 2.0, "door")
	keep_clear(Hotspots.AIRPORT.x, Hotspots.AIRPORT.y, 5.0, "airport")
	for k in Hotspots.ZAIR: keep_clear(Hotspots.ZAIR[k].x, Hotspots.ZAIR[k].y, 5.0, "airport")
	for k in Hotspots.ZSPAWN: keep_clear(Hotspots.ZSPAWN[k].x, Hotspots.ZSPAWN[k].y, 4.0, "airport")
	for s in Spawner.STINK_SPOTS: keep_clear(s[0], s[1], 4.0, "cruze")        # where the stinky Cruze parks
	# whole areas: the airfield (fence box + the street into its gate), Tower Bridge with its ramps and gatehouses
	# (the marina pier stands in the river: no prop goes there)
	keep_rect(Rect2(Airfield.X0 - 1.0, Airfield.Z0 - 1.0, Airfield.X1 - Airfield.X0 + 2.0, Airfield.Z1 - Airfield.Z0 + 2.0), "airfield")
	keep_rect(Rect2(Airfield.GATE_X - 8.0, Airfield.Z0 - 12.0, 16.0, 12.0), "airfield")
	keep_rect(Rect2(-251, -10.5, 74, 21), "bridge")
	keep_rect(Sacramento.SITE, "sacramento"); keep_rect(Sacramento.ROAD, "sacramento")
	for r in EskiSehir.KEEP: keep_rect(r, "eskisehir")
	for t: Vector2 in Bulvar.tree_spots(): keep_clear(t.x, t.y, .9, "mall")
	for t: Array in Bulvar.TOWERS: keep_rect((t[1] as Rect2).grow(.6), "bulvar"); if str(t[3]) != "": keep_clear((t[1] as Rect2).get_center().x, (t[1] as Rect2).end.y + 1.6 if (t[1] as Rect2).position.y < 0.0 else (t[1] as Rect2).position.y - 1.4, 3.0, "bulvar")
	for r in Bulvar.lawns(): keep_rect(r, "bulvar")
	keep_rect(Rect2(-75.5, -15.4, 31, 30.8), "kongre")           # the Capitol, its steps, the paving before them
	for g in [Rect2(-61.5, -36, 3, 3), Rect2(-61.5, 33, 3, 3), Rect2(-76, 18.5, 3, 3), Rect2(-76, -21.5, 3, 3), Rect2(-47, 18.5, 3, 3), Rect2(-47, -21.5, 3, 3),      # the ways into the gardens
		Rect2(-61.5, 44, 3, 3), Rect2(-61.5, 73, 3, 3), Rect2(-76, 58.5, 3, 3), Rect2(-47, 58.5, 3, 3)]: keep_rect(g, "kongre")
	for r in Kongre.lawns(): keep_rect(r, "kongre")
	keep_rect(Kongre.VIEW, "kongre")                          # 9.4.1: the lawn by the bridge stays low

static func _json(path: String):
	if not FileAccess.file_exists(path): return null
	return JSON.parse_string(FileAccess.get_file_as_string(path))

# ---------------------------------------------------------------- dev overlay (--aerial ... --citymap)
# Draws the map over an aerial tile, 70 m up so it covers the roofs: the surface under every half metre as a
# see-through colour (road blue, sidewalk nothing, apron grey-blue, building red, park green, plaza orange, sand
# yellow, water cyan, bank brown, deck violet, grass dark green), block outlines white, footprints red, lamp posts
# magenta, curb slots yellow, corner slots orange (white = has a lamp), wall slots pink with a tick pointing out
# (front walls brighter), roof slots white, road slots cyan, crossings blue, keep-clear circles red rings.
const _SURF_COL := [Color(.1, .35, 1, .42), Color(0, 0, 0, 0), Color(.35, .45, .7, .4), Color(1, .1, .1, .3), Color(.1, 1, .2, .4),
	Color(1, .55, 0, .4), Color(1, .95, .2, .35), Color(0, 1, 1, .35), Color(0, .35, .1, .35), Color(.6, .35, .1, .45), Color(.7, .2, 1, .45), Color(0, 0, 0, .5)]
static func dev_overlay(world: Node3D, cx: float, cz: float, size: float) -> void:
	ensure()
	var old := world.get_node_or_null("CityMapOverlay")
	if old: world.remove_child(old); old.free()
	var root := Node3D.new(); root.name = "CityMapOverlay"; world.add_child(root)
	var rect := Rect2(cx - size * .5, cz - size * .5, size, size)
	var px := int(clampf(size * 2.0, 64, 1024))
	var img := Image.create(px, px, false, Image.FORMAT_RGBA8)
	for j in px:
		for i in px:
			img.set_pixel(i, j, _SURF_COL[surface(rect.position.x + (i + .5) * size / px, rect.position.y + (j + .5) * size / px)])
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_texture = ImageTexture.create_from_image(img)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST; m.disable_fog = true
	var q := PlaneMesh.new(); q.size = Vector2(size, size)
	var mi := MeshInstance3D.new(); mi.mesh = q; mi.material_override = m; mi.position = Vector3(cx, 70, cz); root.add_child(mi)
	var im := ImmediateMesh.new()
	var lm := StandardMaterial3D.new(); lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; lm.vertex_color_use_as_albedo = true
	lm.disable_fog = true; lm.cull_mode = BaseMaterial3D.CULL_DISABLED
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES, lm)
	var t := size / 500.0                       # line half-width
	for b in blocks_in(rect): _o_rect(im, b["rect"], Color(1, 1, 1), t)
	for b in buildings_in(rect): _o_rect(im, b["rect"], Color(1, .15, .15) if not b["house"] else Color(1, .6, .2), t)
	for k in keep_list:
		if rect.grow(k[2]).has_point(Vector2(k[0], k[1])): _o_ring(im, Vector2(k[0], k[1]), k[2], Color(1, 0, 0) if k[3] != "lamp" else Color(1, 0, 1), t)
	for kr in keep_rects: _o_rect(im, kr[0], Color(1, 0, 0), t * 1.5)
	for s in curb_slots(rect): _o_dot(im, s["pos"], Color(1, 1, 0), t * 2.2, s["out"])
	for s in corner_slots(rect): _o_dot(im, s["pos"], Color(1, 1, 1) if s["lamp"] else Color(1, .5, 0), t * 3.0, s["out"])
	for s in wall_slots(rect): _o_dot(im, s["pos"], Color(1, .3, .8) if s["front"] else Color(.6, .2, .5), t * 2.0, s["out"])
	for s in roof_slots(rect): _o_dot(im, s["pos"], Color(1, 1, 1), t * 1.6, Vector2.ZERO)
	for s in road_slots(rect): _o_dot(im, s["pos"], Color(0, 1, 1) if not s["cross"] else Color(0, .4, 1), t * 2.2, s["dir"])
	for p in intersections(rect): _o_ring(im, p, 2.0, Color(0, .4, 1), t)
	im.surface_end()
	var li := MeshInstance3D.new(); li.mesh = im; li.position.y = 71; root.add_child(li)

static func _o_quad(im: ImmediateMesh, a: Vector2, b: Vector2, c: Vector2, d: Vector2, col: Color) -> void:
	for p in [a, b, c, a, c, d]:
		im.surface_set_color(col); im.surface_add_vertex(Vector3(p.x, 0, p.y))

static func _o_line(im: ImmediateMesh, a: Vector2, b: Vector2, col: Color, t: float) -> void:
	var n := (b - a).normalized().orthogonal() * t
	_o_quad(im, a - n, a + n, b + n, b - n, col)

static func _o_rect(im: ImmediateMesh, r: Rect2, col: Color, t: float) -> void:
	var a := r.position; var c := r.end; var b := Vector2(c.x, a.y); var d := Vector2(a.x, c.y)
	_o_line(im, a, b, col, t); _o_line(im, b, c, col, t); _o_line(im, c, d, col, t); _o_line(im, d, a, col, t)

static func _o_ring(im: ImmediateMesh, c: Vector2, r: float, col: Color, t: float) -> void:
	for i in 20:
		_o_line(im, c + Vector2.from_angle(i * TAU / 20.0) * r, c + Vector2.from_angle((i + 1) * TAU / 20.0) * r, col, t)

static func _o_dot(im: ImmediateMesh, p: Vector2, col: Color, r: float, dir: Vector2) -> void:
	_o_quad(im, p + Vector2(-r, -r), p + Vector2(r, -r), p + Vector2(r, r), p + Vector2(-r, r), col)
	if dir != Vector2.ZERO: _o_line(im, p, p + dir.normalized() * r * 4.0, col, r * .4)
