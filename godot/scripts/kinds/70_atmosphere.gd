# ATMOSPHERE (8.3, builder 70_): the air of the city. One static kind here, the steam grates in the pavement; the rest
# is not a prop that stands somewhere but things that move round her camera, so it lives in res://scripts/atmosphere.gd
# (class Atmosphere: the weather, the sky hook, neon flicker, city words) + atmosphere_fx.gd (rain, splashes, puddles,
# steam, moths, dust motes, leaves and paper, sea spray) + atmosphere_sound.gd (the ambient sound beds).
# register() makes that node (a child of Props, so it goes with the scene like every kit thing; nobody touches main.gd).
#   atmosphere_grate   a steel vent grate in the sidewalk near the kerb, downtown; steam puffs out of it (atmosphere_fx)
extends RefCounted

static func register() -> void:
	if "--atmos=off" in OS.get_cmdline_user_args(): return          # dev: the city without the atmosphere (fps baseline)
	Props.register("atmosphere_grate", {
		"build": _grate_mesh, "place": grate_spots,
		"decal": true, "dist": 70.0, "density": 1.0, "regions": ["downtown"]})
	if Props.me and not is_instance_valid(Atmosphere.me):
		Props.me.add_child(Atmosphere.new())

static func _grate_mesh() -> Mesh:
	Kit.tile("atmosphere_grate", 16, 8, func(i: Image):
		i.fill(Color("6b707e"))
		Kit.p_frame(i, Color("8d92a0"))
		for x in range(2, 15, 2): Kit.p_rect(i, x, 1, 1, 6, Color("3a3e4a"))
		Kit.p_rect(i, 1, 4, 14, 1, Color("575c69")))
	var m := Kit.mesher(); m.decal(Vector3.ZERO, 1.0, .55, "atmosphere_grate")
	return m.commit()

# sidewalk vent grates: 2.2 m in from the kerb, now and then (the same spots every launch; atmosphere_fx asks this too,
# so the steam comes out of the very grates Props drew: decals skip every check, so every spot is kept)
static func grate_spots(rect: Rect2, _rng = null, _cell = null) -> Array:
	var out := []
	for s in CityMap.curb_slots(rect, 6.0, 2.2, 6.0):
		var p: Vector2 = s["pos"]
		if CityMap.roll(p.x, p.y, "atmosphere_grate") < .055 and CityMap.surface(p.x, p.y) == CityMap.SIDEWALK \
				and CityMap.region_of(p.x, p.y) == "downtown":
			out.append(Props.at(p, s["yaw"]))
	return out
