# MIDTOWN (8.4 "soul"): Neo Antalya's leafy district, inspired by Midtown Sacramento (tree tunnels, Victorian houses
# with porches between apartment blocks, brick + murals, patios). Every 8.4 builder reads WHERE it is from here.
# See the "Midtown" section at the end of godot/CITY_KIT.md.
#
#   Midtown.RECT                 x -44.5..84.5, z 35.5..155.5: the 9 blocks south-east of the spawn (centres x -20 / 20
#                                / 60, z 60 / 100 / 140), between the capitol garden (west) and the coast road (east)
#   Midtown.has(x, z)            inside the district
#   Midtown.streets()            its streets: {line, ns, a, b, canopy, traffic}; canopy = a tree tunnel (52_ lines them)
#   Midtown.canopy_street(p, out)  a curb slot (pos, out) on a tree-tunnel street?
#   Midtown.blocks()             CityMap block dicts inside (none is special)
#   Midtown.lots()               house lots for the Victorian builder (see below), cached, the same every launch
#   Midtown.in_lot(x, z, grow)   / Midtown.gate_near(p, d)
#
# A lot: {id, block, rect (the whole lot), yard (front yard: lawn + hedge by 52_), house (the free footprint for a
# house: nothing of 52_ stands in it), out (Vector2 towards the street), yaw (+z faces the street), gate (Vector2: the
# yard's front middle, where the path starts), door (Vector2: the path's end at the house's front)}.
# Lots face the two tree-tunnel streets z = 80 and z = 120, three per block edge (7.6 m wide), wherever no building
# of city.glb stands and no keep-clear spot is: yard 3.2..6.4 m in from the kerb, house 6.4..14.4 m in.
class_name Midtown
extends RefCounted

const RECT := Rect2(-44.5, 35.5, 129.0, 120.0)
const CANOPY_Z := [80.0, 120.0]          # east-west tree tunnels (x -44.5..84.5): no traffic, parking lanes
const CANOPY_X := [40.0]                 # north-south tree tunnel (a traffic street)
const LOT_W := 7.6
const YARD0 := 3.2                       # the yard starts this far in from the kerb ...
const YARD1 := 6.4                       # ... and ends here, where the house part starts
const HOUSE1 := 14.4                     # the house part's back
const LOT_ALONG := [-9.0, 0.0, 9.0]      # lot centres along a block edge, from the block's centre

static var _lots: Array = []
static var _done := false

static func has(x: float, z: float) -> bool:
	return RECT.has_point(Vector2(x, z))

static func streets() -> Array:
	var out := []
	for z in CANOPY_Z: out.append({"line": z, "ns": false, "a": Vector2(RECT.position.x, z), "b": Vector2(RECT.end.x, z), "canopy": true, "traffic": false})
	for x in CANOPY_X: out.append({"line": x, "ns": true, "a": Vector2(x, RECT.position.y), "b": Vector2(x, RECT.end.y), "canopy": true, "traffic": true})
	# the edges and the palm avenue: Midtown's, but not tree tunnels (palms on x = 0 / 80, orange trees on z = 40)
	out.append({"line": -40.0, "ns": true, "a": Vector2(-40, RECT.position.y), "b": Vector2(-40, RECT.end.y), "canopy": false, "traffic": true})
	out.append({"line": 0.0, "ns": true, "a": Vector2(0, RECT.position.y), "b": Vector2(0, RECT.end.y), "canopy": false, "traffic": true})
	out.append({"line": 40.0, "ns": false, "a": Vector2(RECT.position.x, 40), "b": Vector2(RECT.end.x, 40), "canopy": false, "traffic": true})
	return out

# a curb slot's street (its centre line is ~inset + 4.5 m out) is a tree tunnel inside Midtown
static func canopy_street(p: Vector2, out: Vector2) -> bool:
	if not has(p.x, p.y): return false
	var c := p + out * 5.5
	if absf(out.x) > .5:
		for L in CANOPY_X:
			if absf(c.x - L) < 1.5: return true
	else:
		for L in CANOPY_Z:
			if absf(c.y - L) < 1.5: return true
	return false

static func blocks() -> Array:
	CityMap.ensure()
	return CityMap.blocks.filter(func(b): return not b["west"] and str(b["special"]) == "" and RECT.encloses(b["rect"]))

static func lots() -> Array:
	if _done: return _lots
	_done = true
	CityMap.ensure()
	for b in blocks():
		var r: Rect2 = b["rect"]; var c: Vector2 = b["c"]
		for o in [Vector2(0, -1), Vector2(0, 1)]:
			var kerb_z: float = r.position.y if o.y < 0 else r.end.y
			var street: float = kerb_z + o.y * CityMap.ROAD_HW
			if not CANOPY_Z.any(func(L): return absf(street - L) < 1.0): continue
			for al in LOT_ALONG:
				var x: float = c.x + al
				var zin := func(d: float) -> float: return kerb_z - o.y * d     # d metres in from the kerb
				var z0: float = zin.call(HOUSE1); var z1: float = zin.call(YARD0)
				var lot := Rect2(x - LOT_W * .5, minf(z0, z1), LOT_W, absf(z1 - z0))
				if _blocked(lot): continue
				var yz0: float = zin.call(YARD0); var yz1: float = zin.call(YARD1); var hz: float = zin.call(HOUSE1)
				_lots.append({"id": _lots.size(), "block": b["id"], "rect": lot,
					"yard": Rect2(x - LOT_W * .5, minf(yz0, yz1), LOT_W, YARD1 - YARD0),
					"house": Rect2(x - LOT_W * .5, minf(yz1, hz), LOT_W, HOUSE1 - YARD1),
					"out": o, "yaw": CityMap.yaw_of(o), "gate": Vector2(x, yz0), "door": Vector2(x, yz1)})
	return _lots

static func _blocked(lot: Rect2) -> bool:
	for bi in CityMap.buildings_in(lot.grow(1.0)):
		var bd: Dictionary = CityMap.buildings[bi] if bi is int else bi
		if (bd["rect"] as Rect2).grow(.6).intersects(lot): return true
	for lp in CityMap.lamp_posts:
		if lot.grow(.6).has_point(lp): return true
	var c := lot.get_center()
	for p in [c, lot.position + Vector2(1.5, 1.5), lot.end - Vector2(1.5, 1.5), Vector2(lot.position.x + 1.5, lot.end.y - 1.5), Vector2(lot.end.x - 1.5, lot.position.y + 1.5)]:
		if not CityMap.is_clear(p.x, p.y, 1.5): return true
		if CityMap.surface(p.x, p.y) != CityMap.SIDEWALK: return true
	return false

static func in_lot(x: float, z: float, grow := 0.0) -> bool:
	if not has(x, z): return false
	for l in lots():
		if (l["rect"] as Rect2).grow(grow).has_point(Vector2(x, z)): return true
	return false

static func gate_near(p: Vector2, d: float) -> bool:
	if not has(p.x, p.y): return false
	for l in lots():
		if (l["gate"] as Vector2).distance_to(p) < d: return true
	return false
