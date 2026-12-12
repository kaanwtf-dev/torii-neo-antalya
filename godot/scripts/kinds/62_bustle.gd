# 62_bustle (8.4 "soul"): busy sidewalks, Midtown most of all. Everyone is one of the two NPC bases (scripts/npc.gd),
# built by scripts/life/bustle.gd only while Torii is near (through the LifeHub, a few per frame) and freed when she
# walks away. No colliders: nobody can knock her over; they stop (and say something) when she's in their way.
#   bustle_walk   people going round a block on the sidewalk: walkers, couples holding hands, dog walkers (a dog on a
#                 leash), joggers, kids on scooters (by day). Their path is measured once when built (it weaves round
#                 benches, bins, trunks, bus stops; where it can't, they walk back and forth on the clear stretch).
#                 Midtown: every block, 3-4 groups; the rest of downtown: some blocks, one group.
#   bustle_patio  people sitting at 42_brick's patio tables (BR.patio_seats): sipping çay, chatting (lines.kafe)
#   bustle_bike   cyclists on Midtown's quiet tree-tunnel streets (z = 80 / 120), right-hand side, a U-turn at the
#                 ends; they wait for the cars at the traffic crossings and brake for her (lines.bisikletci)
#   bustle_wait   someone waiting at a street corner to cross, looking both ways, now and then at their phone
# Counts follow VIEW / the Quality governor / Props.detail (Bustle.dens()). Words: lines.yuruyen / kopekci / kafe /
# bisikletci (+ kopek, genc).
extends RefCounted

const HUB := preload("res://scripts/life/life_hub.gd")
const BR := preload("res://scripts/kinds/42_brick.gd")
const NODE := preload("res://scripts/life/bustle.gd")

const BIKE_RUNS := [[80.0, -33.0, 33.0, 0.0], [80.0, 7.0, 73.0, 40.0], [120.0, -33.0, 33.0, 0.0], [120.0, 7.0, 73.0, 40.0]]   # z, x0, x1, anchor x

static func register() -> void:
	HUB.get_hub()
	var base := {"r": .4, "clear": false, "free": false, "overlap": false, "dist": 90.0, "density": [1.0, 1.0, 1.0],
		"regions": ["downtown"], "ground": "terrain"}
	Props.register("bustle_walk", base.merged({"place": _walk_spots, "spawn": _spawn}))
	Props.register("bustle_patio", base.merged({"place": _patio_spots, "spawn": _spawn}))
	Props.register("bustle_bike", base.merged({"place": _bike_spots, "spawn": _spawn}))
	Props.register("bustle_wait", {"solid": true, "place": _wait_spots, "spawn": _spawn, "r": .45, "free_r": .35, "free_h": 1.8,
		"dist": 90.0, "density": [1.0, .8, .6], "regions": ["downtown"]})

static func _walk_spots(rect: Rect2, _rng, _cell) -> Array:
	var out := []
	for b in CityMap.blocks_in(rect):
		var r: Rect2 = b["rect"]; var c: Vector2 = r.get_center()
		if not rect.has_point(c) or b["west"] or str(b["special"]) != "": continue
		var mid := Midtown.has(c.x, c.y)
		if not mid and CityMap.roll(c.x, c.y, "bustle_blk") > .4: continue
		var a := Props.at(c, 0.0)
		a["job"] = "walk"; a["blk"] = r; a["mid"] = mid
		out.append(a)
	return out

static func _patio_spots(rect: Rect2, _rng, _cell) -> Array:
	var out := []
	for s in BR.sites():
		var c: Vector2 = s["c"]
		if not rect.has_point(c) or not BR.site_ok(s): continue
		var a := Props.at(s["front"], 0.0)
		a["job"] = "patio"; a["seats"] = s["seats"]
		out.append(a)
	return out

static func _bike_spots(rect: Rect2, _rng, _cell) -> Array:
	var out := []
	for i in BIKE_RUNS.size():
		var R: Array = BIKE_RUNS[i]
		var p := Vector2(R[3], R[0])
		if not rect.has_point(p): continue
		var a := Props.at(p, 0.0)
		a["job"] = "bike"; a["run"] = R; a["k"] = i
		out.append(a)
	return out

static func _wait_spots(rect: Rect2, _rng, _cell) -> Array:
	var out := []
	var plain := {}
	for b in CityMap.blocks_in(rect): plain[b["id"]] = not b["west"] and str(b["special"]) == ""
	for s in CityMap.corner_slots(rect, 1.3):
		var p: Vector2 = s["pos"]
		if s["lamp"] or CityMap.surface(p.x, p.y) != CityMap.SIDEWALK: continue
		if not plain.get(s["block"], false): continue
		if CityMap.roll(p.x, p.y, "bustle_wait") > (.3 if Midtown.has(p.x, p.y) else .07): continue
		var o: Vector2 = s["out"]
		var face := Vector2(signf(o.x), 0) if CityMap.roll(p.x, p.y, "bustle_wf") < .5 else Vector2(0, signf(o.y))
		var a := Props.at(p, CityMap.yaw_of(face))
		a["job"] = "wait"
		out.append(a)
	return out

static func _spawn(p: Dictionary):
	var n = NODE.new()
	var at: Vector3 = p["at"]
	n.setup(p, CityMap.seed_of(int(at.x * 10.0), int(at.z * 10.0), "bustle_" + str(p.get("job", ""))))
	return n
