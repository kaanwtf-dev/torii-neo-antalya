# CITY KIT (8.3 "the living city")

The shared toolbox for everyone who puts small things into Neo Antalya: street furniture, signs and road marks,
building dressing, nature / beach / park, vehicles, animals and street people, weather, physics props.
Use it instead of inventing your own placement: it keeps every prop off the gameplay spots, puts the same things in the
same places every launch, and keeps the frame rate where it is.

Three static classes, all in `godot/scripts/`:

| file | class | what it does |
|---|---|---|
| `city_map.gd` | `CityMap` | what is where: roads, sidewalks, water, regions, blocks, buildings, walls, roofs, ground height, slots, KEEP-CLEAR |
| `kit.gd` | `Kit` | building PS1 props cheaply: one shared pixel atlas, shared materials, a mesh builder, text / signs, pack models |
| `props.gd` | `Props` | the streaming manager: cells around Torii, a generator per KIND, batching, colliders, interactive props, night |

Examples to copy: `scripts/kinds/00_kit_examples.gd` (manhole covers + storm drains, fire hydrants, trash piles: live
in the game, all over downtown) and `scripts/kinds/zz_kit_demo.gd` (dev only, `--kitdemo`: pack models, a Turkish
sign, a night glow, a collider, an E prompt; `--kitstress=N`: a load test).

**Turkish on everything.** Every sign, shop name, street plate, bus stop, vendor cry and street line comes from
`Sehir` (`scripts/sehir.gd`, words in `assets/lessons/sehir.json`), never hard-coded: `Sehir.shop_name(rng, "firin")`,
`Sehir.shop_names("firin")`, `Sehir.sign("dur")`, `Sehir.street_at(x, z)`, `Sehir.line("simitci", rng)`. Draw the
text with `Kit.sign` / `Kit.text_tile` (one mesh per name, picked by the placement's `v`), and make it readable
(📖 E · OKU) with `"read": [id, text]` on the placement, or `[id, "", "meet"]` for a thing she meets; never call
`Sehir.spot` inside `place`. Rules, the word list by area and the Turkish capitals (İ / I): [TURKCE.md](TURKCE.md).

---------------------------------------------------------------------------------------------------------------------

## 1. Add your kind (one file per builder)

Make **one new file** `godot/scripts/kinds/<NN>_<yours>.gd` and add **one line** with its name to `Props.KINDS` at the
top of `props.gd` (`"20_benches",`; keep the list sorted). Props loads exactly the files in that list and calls their
`static func register()`. Nobody touches main.gd. (Why a list and not "every file in the folder": the in-game updater
lays its pack OVER the app's files and never deletes one, so a renamed or removed kinds file would come back as a ghost.
A file that's in the folder but not in the list is ignored, with a warning in dev runs.)
Who gets a spot first: kinds that draw **further** are planned first (a cell is only planned as far as the kinds that
reach it, so far kinds must come first), then the file order: **earlier files get first pick of a spot** (a kind can't
land on another kind's spot). Suggested prefixes, so big things claim space before small things:

| prefix | builder |
|---|---|
| `10_` | vehicles (parked cars, scooters) |
| `20_` | street furniture (benches, bins, bus stops, bollards, kiosks) |
| `30_` | signs + road markings |
| `40_` | building dressing (awnings, ACs, shop signs, roof stuff) |
| `50_` | nature / beach / park |
| `60_` | animals + street people |
| `70_` | atmosphere / weather |
| `80_` | physics props |

```gdscript
# scripts/kinds/20_benches.gd
extends RefCounted

static func register() -> void:
	Props.register("bench", {
		"build": _bench_mesh,          # -> Mesh, or Array of Meshes (variants)
		"place": _bench_spots,         # (rect: Rect2, rng, cell: Vector2i) -> Array of placements
		"r": .9,                       # footprint radius in metres
		"dist": 90.0,                  # drawn within this many metres (rounded up to a band: 50 / 90 / 150)
		"density": [1.0, .75, .5],     # share kept at VIEW FAR / MID / NEAR
		"regions": ["downtown", "park"],
		"collider": {"box": Vector3(1.6, .45, .5)}})

static func _bench_mesh() -> Mesh:
	Kit.tile("bench_wood", 16, 8, func(i: Image):
		i.fill(Color("a8763e")); Kit.p_stripes(i, Color("8a5d2e"), 4))
	var m := Kit.mesher()
	m.box(Vector3(0, .42, 0), Vector3(1.6, .08, .45), "bench_wood")              # seat
	m.box(Vector3(0, .75, -.2), Vector3(1.6, .35, .06), "bench_wood")            # back
	for x in [-.7, .7]: m.box(Vector3(x, .2, 0), Vector3(.08, .4, .4), Color("3e4352"))
	return m.commit()

static func _bench_spots(rect: Rect2, rng: RandomNumberGenerator, _cell: Vector2i) -> Array:
	var out := []
	for s in CityMap.curb_slots(rect, 6.0, 1.6, 6.0):        # 1.6 m in from the kerb, facing the street
		if rng.randf() < .12: out.append(Props.at(s["pos"], s["yaw"] + PI))   # sit facing the shops: back to the road
	return out
```

That's all (this exact file was tested in the game: 70 benches downtown, facing the shops). Run the boot check
(section 9), then look at it (section 7).

Rules for `place`:
- Use `rect` (the 40 x 40 m cell) and the `CityMap` slot helpers called **with that rect**: every slot belongs to
  exactly one cell, so nothing is placed twice. A placement may be shifted up to 20 m outside the cell, no further.
- Use only the `rng` you are given, or `CityMap.roll(x, z, "salt")`. Never `randf()`: the city must look the same every
  launch.
- Return `Props.at(pos, yaw, variant, scale)` dictionaries, or the slot dictionaries themselves (they carry `pos` + `yaw`).
  `pos` is a `Vector2(x, z)` (y found for you) or a `Vector3` (y given, e.g. a roof slot: `Vector3(p.x, s["y"], p.y)`).
- yaw 0 = the model's +z looks south (+z). `CityMap.yaw_of(dir)` turns +z towards a direction.
- Don't test keep-clear / overlaps yourself: Props does it after you (see the register keys below).

A thing flush on a wall, high up (shop signs, AC units, awnings): slots 4 cm off the wall, lifted, and the real-city
test moved out in front of the wall (tested: 39 signs downtown, flush, none over a door or another sign):
```gdscript
Props.register("shop_sign", {
	"build": func(): return Kit.sign("BAKKAL ŞİŞLİ", 1.6, .5),
	"place": func(rect, _rng, _cell):
		return CityMap.wall_slots(rect, 3.0, .04).filter(func(s): return s["front"] and CityMap.roll(s["pos"].x, s["pos"].y, "shop_sign") < .3),
	"r": .3, "lift": 2.6,                       # 2.6 m up the wall
	"free_off": .3, "free_r": .2, "free_h": .6, # test 2.6-3.2 m, 14-54 cm out from the wall
	"dist": 90.0, "regions": ["downtown", "beach"]})
```

---------------------------------------------------------------------------------------------------------------------

## 2. Props.register: every key

```
Props.register(id, {
  "build":    Callable -> Mesh | Array of Meshes      variants; a placement's "v" picks one (wraps)
  "place":    Callable(rect, rng, cell) -> Array      the generator (section 1)
  "r":        0.4       footprint radius (m) for keep-clear, overlaps and the real-city test
  "dist":     90.0      draw distance; batched kinds round UP to a band (50 / 90 / 150); scaled by VIEW and GRAFİK.
                        Over 150 the kind is unbatched automatically (its own MultiMesh per variant, a draw call each)
  "density":  1.0 | [FAR, MID, NEAR]   share kept (a number is multiplied by [1, .75, .5] by VIEW); x Props.detail
  "regions":  ["downtown", ...]        cells touching none of these are skipped fast (CityMap.region_of names)
  "collider": {"box": Vector3(w, h, d)} | {"cyl": Vector2(radius, height)}, optional "y" (lift)
              ONE StaticBody per kind and cell on physics layer 6 (Props.PROP_LAYER = 32). Who sees it:
              - Torii bumps into it on foot. On the bike it's a curb: she slows down, never spills (only real walls
                and monsters throw her off). Her blob shadow lands on it, and the ledge climb works on it: anything
                0.55-2.5 m tall with a flat top is CLIMBABLE (a bus shelter roof, a kiosk, a car). Keep a collider
                under 0.45 m (she steps over it) or a cylinder if she shouldn't stand on it.
              - NOT seen (their rays use the mask Props.NOT_PROPS or 1): the camera (it never jumps in front of a
                prop), her respawn ground, the cars, the walkers, monsters, mission / spawner rays, item / ammo /
                weapon drops, shops' ground. So cars and walkers would drive / walk straight THROUGH a solid prop:
                that's why kinds with a collider are refused in car lanes and on the walkers' squares
                (CityMap.in_the_way) unless "block": true. Use Props.NOT_PROPS on any new ground ray of yours.
  "spawn":    Callable(placement) -> Node3D   INTERACTIVE: a real node per placement instead of a batched mesh
  "use":      Callable(node, torii)           E on the nearest one within "use_r" (default 2 m); main._interact asks last
  "prompt":   "E · OTUR"   "prompt_y": 1.6   one floating word over the nearest usable one
  "night":    "" | "only" | "off"   shown only after dark / only by day (makes the kind unbatched); while hidden its
                                     colliders are switched off too (collision_layer 0), so no invisible walls
  "batch":    true      false = its own MultiMesh per variant (only if you must; costs a draw call per cell)
  "clear":    true      respect CityMap.is_clear (keep-clear spots)
  "free":     true      respect the real city (CityMap.is_free: a physics box against city.glb)
  "overlap":  true      don't land on a spot an earlier kind took in this cell. Two things only clash when their height
                        bands meet too (lift .. lift + free_h): a sign high on a wall can sit over a trash pile
  "decal":    false     true = flat ground mark: clear / free / overlap off, "lift" = Props.DECAL_Y (3.5 cm)
  "free_r":   r         the real-city test box's half width (smaller for things leaning on a wall; at least .15,
                        or .02 when "free_off" is set)
  "free_h":   1.4       ... its top over the ground (the box starts at .25 m, over the kerb). With a "lift" the box
                        starts AT the lift and is free_h tall: a sign 2.6 m up is tested at 2.6-3.6 m, not at the ground
  "free_off": 0.0       move that box this far out along the prop's front (+z after yaw): a flush wall prop tests the
                        space in front of the wall instead of the wall itself (see the wall sign below)
  "solid":    has a collider   true = never with a corner on a street / the bridge deck or in a sign's post (9.4.3)
  "front":    Vector2(half w, half d)   the footprint of a solid thing flush on a wall (shopfronts)
  "road":     false     true = may stand on a street (parked vehicles)
  "ground":   "ray" | "terrain" | number   where y comes from (ray onto the city = kerbs and steps right)
  "lift":     0.0       added to y
})
```

Placements: `Props.at(pos, yaw := 0.0, v := 0, scale = 1.0)` (scale a float or a Vector3).

Other Props calls:
- `Props.me` — the live node (null between scenes). `Props.me.refresh()` re-plans every cell. A kind registered
  late (after the game started) works: register() rebuilds every cell by itself.
- `Props.set_detail(k)` — **the detail-density hook** (0..1, multiplies every kind's density). Plans are always made
  at full density and the density is applied when a cell is shown (a stable roll per spot), so a density change
  (this hook, VIEW, the Quality governor) never re-plans: each cell is re-shown nearest first and the old props stay
  on screen until their replacement is there.
  Nothing sets it yet; GRAFİK / the Quality governor may. Distances already follow VIEW (FAR 1 / MID .85 / NEAR .7) and
  GRAFİK (PS1 1 / SHARP 1.2 / SMOOTH 1.4), density follows VIEW, so a slow Mac sheds props by itself.
- `Props.CELL` = 40 m (`Props.cell_of(x, z)`, `Props.cell_rect(cell)`).

How streaming works: every .25 s Props lists the cells within reach, then plans (one kind of one cell per step, only
the kinds that reach that cell) and shows them nearest first, inside a 1.5 ms per-frame budget (12 ms while the screen
is covered: a menu, a cutscene, a dark fade; 4 ms for .6 s after she jumps far with the screen showing). A band is
baked in small steps (placements checked one by one, one material committed per step, colliders a kind per step), so
no single step runs long. Every **static** kind of a cell is baked into ONE mesh per distance band (a surface per
material), so 40 kinds cost a cell 1-3 draw calls, not 40. Meshes are built once, at load, never mid-walk. Cells she
leaves are freed. A NEW GAME / loaded save reloads the scene: `Props.drop()` / `Kit.drop()` / `CityMap.drop()` run from
`main._drop_statics()` and everything registers again; nothing is left behind (checked with `--quittest=reload`).

---------------------------------------------------------------------------------------------------------------------

## 3. CityMap: what is where

All static, x / z in world metres (north = -z, east = +x), a `Vector2` is always (x, z).

**Surfaces.** `CityMap.surface(x, z)` → `ROAD`, `SIDEWALK`, `APRON` (asphalt that isn't a street: the north / south
edges, the beach promenade, the runway), `BUILDING`, `PARK`, `PLAZA` (bazaar, arena, Old Soul's terrace), `SAND`,
`WATER`, `GRASS` (hills, suburbs), `BANK` (the raised river banks), `DECK` (Tower Bridge), `OTHER` (far zones).
Shortcuts: `is_road`, `is_sidewalk`, `is_water`, `is_walkable`, `has_traffic` (7.2's cars drive there: x or z = -120,
-80, -40, 0, 40, the full 9 m width), `in_the_way(x, z, r)` (a car lane, or the square a walker circles: 17 m round each
real walker centre in people.json (`hx` / `hz` there = another size), `CityMap.ped_loops`: 9 downtown blocks + 5 in the suburbs).

**Regions.** `region_of(x, z)` → `"downtown"` (the street grid), `"park"` (the two parks), `"riverside"` (river + banks,
x ≈ -235..-193), `"westbank"` (across the river), `"beach"` (x ≥ 100), `"hill"` (north / west of the old city:
the haunted house hill, the mountain), `"suburbs"` (z > 210), `"sea"` (round the island), `"other"` (far zones such
as Livermore at x 614).

**The layout** (checked against `--aerial` tiles): street centre lines at multiples of 40 (x -160..80, z -160..120),
asphalt 4.5 m either side (`ROAD_HW`), 31 x 31 m sidewalk blocks between them (centres at x -180..60, z -180..140);
river water x -227..-201 with 8 m banks, Tower Bridge at z 0 (x -236..-192 + 13 m ramps); beach sand x 100..130, sea
beyond; suburb streets at z 251 / 289 / 327 and x 6, sea south of z 332.

**Heights.** `terrain_y(x, z)` (7.2's height function, no physics: hills, house pads, the bridge, 0 in the flat city),
`ground_y(x, z)` (a real ray onto city.glb: kerbs, steps; falls back to terrain_y before physics is up),
`roof_y(building_id)`.

**The east strip.** Between street x = 80 and the beach (x 84.5..100) there are no blocks: it's APRON with a row of
buildings, so `curb_slots` / `corner_slots` give nothing there; use `wall_slots` (their street-side wall is `front`).

**Blocks and buildings.** `blocks` (Array of `{id, rect: Rect2, c, col, row, west, special}`; special = "park",
"capitol", "bazaar", "arena", "oldsoul" or ""), `block_at(x, z)`, `blocks_in(rect)`.
`buildings` (`{id, x, z, hw, hd, h, rect, block, house}`, 102 of them, baked from city.glb by
`tools/city/bake_city_map.py` into `assets/city/city_map.json`), `building_at(x, z)`, `buildings_in(rect)`,
`nearest_wall(x, z, reach)` → `{b, pos, out (outward normal), dist}`.
**Don't use city_data.json "colliders"**: they come from a different run of 7.2's random city; half are wrong.

**Slots** (all take the cell's `rect`; each slot belongs to one cell; all deterministic):

| helper | gives | each slot |
|---|---|---|
| `curb_slots(rect, spacing=4, inset=1, corner=3.5)` | along every block edge, `inset` m in from the kerb | `pos, out (to the street), yaw (faces the street), along, block, side, i, surf` |
| `corner_slots(rect, inset=1.5)` | the 4 corners of each block | `pos, out (diagonal), yaw, block, corner, lamp (a lamp post within 2 m), surf` |
| `wall_slots(rect, spacing=3, off=.35, corner=1)` | along building walls, `off` m out | `pos, out, yaw (away from the wall), along, b, face, i, w, front (looks at the nearest street; off the grid: the wall with a road nearest straight out of it), surf` |
| `roof_slots(rect, spacing=4, inset=1.2)` | a grid on flat roofs (houses have none) | `pos, y (roof height), b, edge` |
| `road_slots(rect, spacing=8)` | down the middle of every downtown street | `pos, dir, yaw, ns, line, cross (in a crossing), traffic` — a lane's middle is `pos + Vector2(-dir.y, dir.x) * 2.2` |
| `parking_slots(rect, spacing=6.5, off=3.1, gap=3)` | the kerb lanes of streets WITHOUT traffic, none near a crossing | `pos, dir, yaw (along its side's driving direction), out, ns, line, side` |
| `intersections(rect)` | crossing centres | `Vector2` |
| `scatter(rect, rng, n, [CityMap.SAND, ...])` | n random tries landing on those surfaces | `Vector2` |

**Parking.** The 5 traffic streets (x or z = -120..40) have no room for parked cars: 7.2's cars use the full width.
Park on the others (x = -160 / 80, z = -160 / 80 / 120) with `parking_slots`; Props still drops a car with a collider
on a walker's square (the kerb lane beside a block that walkers circle), so some stretches stay empty. Tested: a 4.2 m
box car with a collider got 274 spots downtown.

**Randomness.** `rng(a, b, salt)` (a seeded generator), `roll(x, z, salt)` (one stable number in [0, 1) for a spot),
`seed_of(a, b, salt)`.

**KEEP-CLEAR.** `keep_clear(x, z, r, tag)`, `keep_rect(rect, tag)`, `is_clear(x, z, r)`. Filled automatically from the
game's own data, so a new mission or quest is covered without touching the kit: the spawn, the bike (-20, -11),
Bandit, checkpoints, every mission step / delivery / mob spawn / travel spawn (missions.json), mission pickups (with
their whole random spread), quest givers + quest steps (targets, to / from, spawns, Kaptan's race rings (4 m), chase and
escort paths, pages to collect, delivery stops, the cats to photograph),
tutors and Old Soul's door, tavla tables, shops, hotspots (Kaan's door, the airport gate + airstrips), people who
stand or sit (people.json), chests / nazar beads / weapon spots (items.json), god shrines, fountains, simit carts, the
DJ booth, Josh, the Cruze's parking spots, every lamp post, the runway and Tower Bridge.
**If your system adds a gameplay spot at runtime** (a new NPC, a new E thing), call `CityMap.keep_clear(...)` in its
setup — main creates Props after the other systems and planning starts two physics frames later, so it's in time.

`is_free(x, z, r, h, y, lo=.25)` = no part of the real city (or another static body) inside that box; Props uses it so nothing
grows out of a baked palm, bench, kiosk or wall.

---------------------------------------------------------------------------------------------------------------------

## 4. Kit: making props

**One atlas.** A 256 x 256 px sheet shared by every code-built prop, drawn in code. Tiles are found by **name**, so each
builder adds their own without touching anyone else's (prefix your names: `bench_wood`, `sign_bus`...):
- `Kit.tile(name, w, h, painter)` — w / h in pixels (rounded up to 8), `painter.call(img)` fills an empty w x h image.
  Calling it again with the same name just returns the name, so build functions can call it every time.
- `Kit.tile_png(name, "tiles/x.png")` — a small PNG from `godot/assets/props/tiles/` (keep it ≤ 64 px).
- `Kit.tile_color(Color)` — a flat 8 x 8 tile (needed for the "night" layer: it glows with the TILE's colour).
- `Kit.text_tile("BAKKAL")` — a short word painted into the atlas (free to draw: same material as everything else).
- Painters (clean flat pixels): `p_fill, p_rect, p_frame, p_stripes, p_hazard, p_bands, p_speckle (keep n small!),
  p_circle, p_ring, p_bricks, p_text`.
- Budget: the 3 examples use 2%. A builder should stay under ~10% (≈ 6500 px², e.g. 25 tiles of 16 x 16). The atlas
  warns `Kit: the atlas is full` and shows white if it runs out. If we ever need more, ATLAS goes to 512 in one line.

**Materials.** `Kit.mat("solid" | "cut" | "night" | "glow")`: atlas x vertex colour, nearest pixels with mipmaps,
per-vertex light, no shine (the same look as Tint.apply gives city.glb). `cut` = see-through pixels dropped, both sides
drawn (grates, leaves, fences); `night` = normal by day, glows after dark (Bus "night", SkyCycle); `glow` = always unlit.

**The mesh builder.** Everything in metres, y up, +z = the prop's front. A skin is a tile name, a `Color` (flat), or
`["tile", Color]` (a light tile tinted).
```gdscript
var m := Kit.mesher()
m.box(centre, size, skin_or_{side, top, bottom, front, back, left, right})
m.cyl(base, r, h, sides := 6, skin, r_top := -1)     # PS1: 5 to 8 sides; r_top 0 = a cone
m.cone(base, r, h, sides, skin)
m.quad(a, b, c, d, skin)        m.tri(a, b, c, skin)
m.board(centre, w, h, skin, two_sided)               # an upright flat panel facing +z
m.decal(centre, w, d, skin)                          # flat on the ground (put it in layer "cut" for round shapes)
m.prism(outline_xz, y0, y1, skin)                    # a convex outline pulled up
m.extrude(profile_xy, z0, z1, skin)                  # a profile pulled along z (kerbs, awnings, ramps)
m.layer = "night"; m.shade = false; m.move(pos, yaw, scale); m.add(other_mesher)
var mesh := m.commit()                               # ONE ArrayMesh, a surface per layer used
```
`Kit.merge([mesh, [mesh2, Transform3D], ...])` glues meshes (a sign, a pack model, code pieces) into one.

**Text.** Real letters incl. **İ Ş Ğ Ü Ö Ç**, crisp (every pixel on or off), cached per string:
`Kit.text_image(text, {px, fg, bg, pad, bold})`, `Kit.text_tex`, `Kit.text_mat(text, {..., night: true | glow: true})`,
`Kit.sign(text, w, h, {px, fg, bg, plate, y, thick, back, night})` → a board mesh with the text on it.
Use px ≥ 12 (under 10 the dots of İ Ö Ü glue together). Every different string is one more material (one more draw
call per cell): reuse a small set of strings, or use `text_tile` for short words.

---------------------------------------------------------------------------------------------------------------------

## 5. Pack models (Kenney / Quaternius, CC0)

The packs are unpacked in `assets/models/packs/` (see `assets/models/PACKS.md`; that folder is **not** in git and the
game never loads from it). **Copy** what you use into `godot/assets/props/<pack>/`:

| pack | copy from | copy to |
|---|---|---|
| Kenney (car kit, city kits) | `assets/models/packs/kenney_car-kit/Models/GLB format/cone.glb` **and** `.../GLB format/Textures/colormap.png` | `godot/assets/props/kenney_car/cone.glb` + `godot/assets/props/kenney_car/Textures/colormap.png` |
| Kenney city roads | `assets/models/packs/kenney_city-roads/Models/GLB format/dumpster.glb` + its `Textures/colormap.png` | `godot/assets/props/kenney_roads/` (same layout) |
| Quaternius (street, animals, furniture...) | `assets/models/packs/quaternius_street/Street Pack by @Quaternius/FBX/Sign_Stop.fbx` | `godot/assets/props/quaternius_street/Sign_Stop.fbx` |

- Kenney GLBs point at `Textures/colormap.png` next to them: keep that layout (one colormap per pack folder; packs have
  different colormaps, so don't mix `kenney_car` and `kenney_roads` models in one folder). Leave the colormap's import
  at **no mipmaps** (it's a palette: mipmaps would bleed the colour swatches into each other).
- Quaternius FBX files carry plain material colours, no textures. Animated ones (animals, monsters) keep their
  AnimationPlayer: use `Kit.model()` for those, not `model_mesh`.
- Then run `godot --headless --path godot --import` once (it writes the `.import` files; commit them with the model).
- Use it:
  - `Kit.model_mesh("kenney_car/cone", {"h": .62})` → the whole model as ONE mesh, standing on y 0, centred, scaled to
    0.62 m tall (or `"size"`: longest side, `"scale"`), `"yaw"` to turn its front to +z. This is what a static kind's
    `build` returns: it batches like a code prop.
  - `Kit.model("quaternius_animals/Cat")` → a fresh instance (node tree, animations), for interactive / animated kinds.
  - Both apply the PS1 treatment once per model: nearest pixels, per-vertex light, no shine, vertex colours on.
- Proven in `zz_kit_demo.gd` (`--kitdemo`): Kenney `cone` and `dumpster`, Quaternius `Sign_Stop`.
- Credit **Kenney** and **Quaternius** in the patch notes and the end credits.
- Size: keep each model small (these are 16-24 KB); PS2-ish poly counts.

---------------------------------------------------------------------------------------------------------------------

## 6. Performance budget

Measured on Kaan's MacBook Air at the spawn (−24, −8), VIEW FAR, GRAFİK SMOOTH, `--fps` (4 s average) + `--propsinfo`:

| | FPS | draw calls | primitives | props |
|---|---|---|---|---|
| no props (`--props=off`) | ~212 | 963 | 112.6 k | 0 |
| the 3 example kinds | ~209-212 | 978 (+15) | 118.7 k | 273 in 43 cells |
| + 8 stress kinds (`--kitstress=8`, ≈ 8 builders) | ~206 | 985 (+22) | 159.8 k | 1337 |
| re-measured after the review fixes (11-17): off / 3 kinds / +8 stress | 213 / 213-224 / 217 | 973 / 967-977 / 988 | 113.1 / 118.1-118.9 / 159.4 k | 0 / 273 / 1336 |

(The first run after a different one is often ~140 FPS while the Mac warms up; run twice.) Showing a cell: average
0.1 ms, slowest 0.4 ms (1.0 ms with the stress kinds); planning one kind of a cell ≤ 0.3 ms; all meshes built at load
in 2 ms (7 ms stressed). The per-frame budget is 1.5 ms.

Your share, per builder:
- **≤ 4 extra draw calls** at the spawn (batching makes this easy: only unbatched kinds cost calls).
- **≤ 8 k extra triangles** in view at the spawn (a prop: 20-300 triangles; a hydrant is 112).
- Plan functions: **≤ 0.5 ms** per cell (no physics queries of your own in loops; the slot helpers are cheap).
- Interactive (`spawn`) kinds: a few per cell at most; each is a real node.
- Check before / after with:
  `godot --path godot -- --fps --propsinfo --savedir=DIR` (and `--props=off` for the baseline,
  `--props=bench,hydrant` to see only some kinds).

---------------------------------------------------------------------------------------------------------------------

## 7. Looking at your work (dev flags)

Always pass `--savedir=<scratch dir>` (a copy of a save) or the game writes Kaan's real save. Keep windowed runs
short (`perl -e 'alarm 50; exec @ARGV' godot ...`).

- Map tiles: `godot --path godot --resolution 960x960 -- "--aerial=DIR,cx,cz,size[;cx,cz,size...]" --savedir=DIR`
  (top-down, no fog; every cell under the tiles is built at once). Add `--citymap` to draw CityMap over it: roads blue,
  apron grey-blue, buildings red, parks green, plazas orange, sand yellow, water cyan, banks brown, bridge violet;
  block outlines white, footprints red (houses orange), curb slots yellow, corner slots orange (white = lamp), wall
  slots pink (bright = front walls), roof slots white, road slots cyan, crossings blue rings, keep-clear red rings
  (lamp posts magenta).
- Ground shot: `--shot=PATH.png --at=x,z,yaw --clear --hour=13` (or `--hour=22` for night).
- Close-up with a free camera (no HUD): `--shot=PATH.png --kitcam=camx,camy,camz,tx,ty,tz --at=x,z,0` (`--at` puts her
  near so the cells get built).
- `--roadcheck` (headless): the whole city swept for things on a road, shopfronts without a wall, overlaps: `ROADCHECK n= bad=`. Run it after adding any solid kind; keep bad=0.
- `--propsinfo`: one PROPS line after 5.5 s (cells, instances, draw calls, timings, the nearest of each kind — handy
  for --kitcam). `--props=off`, `--props=id,id`. `--near=x,z,r` lists every 3D thing around a spot.
- Many spots in one run: `--shot=PATH --clear --perftour="x,z,yaw;x,z,yaw" [--tourhours=13,22] [--weather=rain|fog]`
  (saves PATH_<x>_<z>_<hour>.png, prints TOUR fps / draws). yaw 0 = north, 1.57 = west, -1.57 = east, 3.14 = south.
- `--sehirreal=DIR,x,z`: E · OKU on the nearest real shop sign. `--bike --bikeride=SECS [--at=x,z,yaw]`: a ride + hitch log. `--shot=PATH --clear --bike --close`: ride close-ups (side, front, back, feet, chase; standing, riding, turning) + BIKECLOSE hand-to-grip distances.

---------------------------------------------------------------------------------------------------------------------

## 8. The PS1 look (Kaan's rules)

- Low-poly: cylinders 5-8 sides, boxes, no bevels. Small pixel tiles (8-32 px), nearest filtering.
- **Clean flat colours.** Kaan rejected dark, noisy textures ("too black random stuff"): flat fills, a frame, a stripe,
  at most a few speckle pixels. Mid-tones, not near-black.
- Use the Kit materials (per-vertex light, no shine): props then sit in the same light as city.glb by day and night.
- Things that glow at night: the "night" layer or `"night": "only"`; never a real light per prop (lamp() light is
  expensive; the 192 lamp posts already use a small pool).
- No prop in the road unless it belongs there (manholes, markings, cones round road works). Nothing floating, nothing
  inside a wall: let Props test `free` and `clear`.

---------------------------------------------------------------------------------------------------------------------

## 9. Checklist before you hand in

- [ ] One file `scripts/kinds/NN_name.gd`, `extends RefCounted`, `static func register()`; tile names prefixed.
- [ ] Its name added to `Props.KINDS` (props.gd), or it never loads.
- [ ] A collider only if she should bump into it; ≤ 0.45 m tall or a cylinder if she shouldn't climb onto it.
- [ ] No `randf()` / `randi()` outside the given rng; same city every launch.
- [ ] `regions` set; `dist` and `density` sensible; collider only where she should bump into it.
- [ ] Pack models copied into `godot/assets/props/<pack>/` (+ colormap for Kenney), imported, `.import` files committed.
- [ ] Boot check prints only the QUITTEST line:
      `perl -e 'alarm 90; exec @ARGV' godot --headless --verbose --path godot -- --quittest=close --savedir=DIR 2>&1 | grep -iE "SCRIPT ERROR|Parse Error|ERROR:|leaked|QUITTEST"`
      (and `--quittest=reload`, the NEW GAME / load path). New class_name or asset: `godot --headless --path godot --import` first.
- [ ] `--fps --propsinfo` before / after at the spawn: within your budget (section 6). Say the numbers.
- [ ] An aerial tile with `--citymap` of where your kind lives, and ground shots by day and night. Look at them.
- [ ] No prop on a mission marker, NPC, shop, door, chest, nazar, checkpoint or the bike (keep-clear does it; check).
- [ ] No change to existing controls, project.godot, boot.gd / boot.tscn, the save key.

---------------------------------------------------------------------------------------------------------------------

## 10. Known gaps / notes

- Roof heights and footprints come from `assets/city/city_map.json`. If city.glb is re-exported (or a later fix
  removes / adds a building in code), re-run `python3 tools/city/bake_city_map.py` or CityMap will be out of date.
- Lamp posts come from `city_data.json` "lampPosts" (keep-clear + corner_slots' `lamp`). The 8.3 city fix moves some
  lamp posts: once it is merged, CityMap should read the fixed positions (one line in `CityMap._load`).
- One downtown block (around x 60, z -180) renders as a near-black ground plate in aerial tiles; it's city.glb, not
  the kit.
- Batched kinds have no night mode; a kind with `"night"` becomes unbatched (a draw call per variant per cell).
- Any new ground ray (a new NPC, a new vehicle, a new drop) should set `q.collision_mask = Props.NOT_PROPS` (or 1),
  or it lands on top of props.

---------------------------------------------------------------------------------------------------------------------

## 11. Midtown (8.4 "soul")

Neo Antalya's leafy district, after Midtown Sacramento: tree tunnels, Victorian houses with porches and front yards
between apartment blocks, old brick with murals, patios. Where it is lives in `scripts/midtown.gd` (class `Midtown`,
all static): **x -44.5..84.5, z 35.5..155.5**, the 9 blocks south-east of the spawn (block centres x -20 / 20 / 60,
z 60 / 100 / 140), between the capitol garden (west) and the coast road (x = 80, east). Midtown gets the most of
every 8.4 builder's stuff; more outside is welcome too.

- `Midtown.has(x, z)`, `Midtown.RECT`, `Midtown.blocks()` (CityMap block dicts inside).
- `Midtown.streets()`: `{line, ns, a, b, canopy, traffic}`. Tree tunnels (`canopy`): **z = 80** and **z = 120**
  (east-west, quiet, parked cars) and **x = 40** (north-south, traffic). The others (x = -40, x = 0, z = 40) are
  Midtown's edges / the palm avenue; z = 40 keeps 50_'s orange trees.
- `Midtown.canopy_street(pos, out)`: is this curb slot on a tunnel street? (50_ skips its orange trees there.)
- **House lots** for the Victorian builder: `Midtown.lots()` = `{id, block, rect, yard, house, out, yaw, gate, door}`,
  7.6 m wide, facing z = 80 / z = 120 (3 per block edge where no city.glb building or keep-clear spot is; about 14 lots).
  `yard` = 3.2..6.4 m in from the kerb: 52_ puts a lawn + a paved path (`gate` → `door`) and two low hedges with a gap
  at the path there. `house` = 6.4..14.4 m in: **nothing of 52_ stands in it** — build the house there, front door at
  `door`, facing `out` (`yaw`). `Midtown.in_lot(x, z, grow)` / `Midtown.gate_near(p, d)` to keep your own things off.
- 52_midtown_trees (`canopy_*`): `canopy_tree` (tunnel trees every ~9 m at 1.2 m from the kerb, collider = trunk only,
  leaves from ~5 m up: buses, the bike and the camera pass under), `canopy_shade` (leaf-shadow decals, own material,
  fade out at night via Bus "night"), `canopy_light` (lighter trees on z = 80 west, z = -160, x = -160),
  `canopy_lawn`, `canopy_hedge`, `canopy_ivy` (side / back walls; front walls stay for shop dressing).
  Words: ağaç, gölge, bahçe, çit, sarmaşık.
- 41_victorian (`vic_*`): on every free `Midtown.lots()` lot (+ up to 8 quiet lots off Midtown, made the same way in
  `41_victorian._extras()`: lawn + front picket fence of its own there). `vic_house` (7 paint schemes x gable / turret,
  box collider W 5.6 x D 5.2, body 0.9 m to one side so the door sits on 52_'s path), `vic_porch` (deck .42 m collider,
  swing / bike / cat / pots), `vic_apt` (3-4 floors, fire escape, every 4th lot), `vic_stoop`, `vic_fence` (side
  pickets between yards), `vic_yard` (mailbox, SATILIK / KİRALIK sign), `vic_plate` (blue house number), `vic_lawn`.
  The whole house part of a lot is now taken: put nothing of yours in `lot.house`; the yard has a mailbox + pots + signs.
- 42_brick (`brick_*`): old brick café buildings on Midtown's commercial edges (sites from `BR.sites()`, found once per
  load on the edges facing x = -40 / 0 / 40 / 80 and z = 40 / 160, wherever no lot, city.glb building, keep-clear spot
  or walker square is; ~12 sites: 9 x 10 m or 6.6 x 8 m, 2-3 floors, box collider 7.6 m). Each: a kafe / meyhane /
  kahvehane / çay bahçesi with a neon name (`brick_front`, Sehir.shop_names, 📖 OKU), a painted mural on the open side
  wall (`brick_mural`, 8 designs in code), a ghost ad high on the other side of tall ones (`brick_ghost`: LOKUM /
  SABUN / KOLONYA), a patio 2.4 m deep in front (`brick_patio`: tables, chairs, umbrellas or string lights, planters;
  `brick_bulbs` = the glowing bulbs), a chalkboard by the door (`brick_menu`: GÜNÜN MENÜSÜ). Lit windows are
  `brick_lit` (90 m, night only glows). Everything of a site is planned in its building's cell.
  **Seats for people**: `const BR := preload("res://scripts/kinds/42_brick.gd")`, `BR.patio_seats()` =
  `[{pos: Vector2, y: .45 (seat over the ground), yaw (faces the table), site, table: Vector2}]`, only sites that passed
  the real-city test (call it once the world is up, e.g. from your own `place`). Keep your things off `s["foot"]` /
  `s["patio"]` (Rect2s in `BR.sites()`). Words: duvar resmi, masa, meyhane, günün menüsü, lokum, sabun, kolonya.
- 62_bustle (`bustle_*`, nodes in `scripts/life/bustle.gd`, all NPC bases, no colliders, built through the LifeHub a
  group per frame): `bustle_walk` (one per block: groups go round it on the sidewalk 1.9 m in from the kerb, the way
  measured once with physics boxes against city.glb + prop colliders, stepping aside round benches / bins / stops,
  else back and forth on the longest clear stretch; two lanes by direction, slower ones followed, joggers pass;
  solo / couple holding hands / dog on a leash / jogger / scooter kid; Midtown 4 groups per block, elsewhere 40% of
  blocks x 1; x0.6 and no kids / joggers after 21:30), `bustle_patio` (sitters on `BR.patio_seats()`, sipping /
  talking, lines.kafe), `bustle_bike` (4 cyclists on z = 80 / 120 between x -33..33 and 7..73, right-hand side, U-turns
  inside the block, wait for `WorldLife.me.cars` at the x = 0 / 40 crossings, brake for her), `bustle_wait` (a
  person at ~30% of Midtown corners, 7% elsewhere). Counts follow VIEW / governor / `Props.detail` (`dens()`); people
  past 22 m are posed every 3rd frame, past 42 m hidden. Words: lines.yuruyen / kopekci / kafe / bisikletci.
  Dev: `--bustleinfo`, `--bustleshots=DIR` (with `--perftour`: a close-up of each group kind near her).
- NPC looks (`scripts/npc_look.gd` + `npc_look.gdshader`): `Npc.setup(kind, outfit, sc, who, look_seed, name_hint)`
  with a seed >= 0 gives that person a seeded mix-and-match look (build, height, skin, hair style + colour, clothes from
  palettes, jacket / vest / skirt, hat, glasses, bag / backpack, beard / moustache; old = grey, stoop, slower). The
  outfit atlas is recoloured by a per-kind vertex mask (no new textures); pieces = one cached vertex-colour mesh per
  head / body bone on one shared material. Seed -1 or a `_base` outfit (Kaan, tavla Kaan) = the plain fixed look.

---------------------------------------------------------------------------------------------------------------------

## 12. The coast (8.5, `kinds/55_coast.gd`)

Kaan: "fix this edge of map blend with something". The island's outline (x -520..130, the suburbs to 152, z -424..332)
gets, once at load (a `Coast` node built from `register()`): a sand / pebble band + a wavy slope under the water + a
foam line and a far wave on the wild coast, boulders on the edge; promenade paving + coping + seawall + railing +
tetrapods on the town coast (the aprons, the suburbs' south side); wet sand + foam on the east beach. Ground / walls are
one mesh per 240 m, rocks / railings / tetrapods per 120 m with `visibility_range_end` 190 m. The river mouth is left
alone. The invisible walls stay player.gd's (BOUNDS + the east sea's water check): they sit on that line.
Offshore: 11 fishing boats + buoys (one mesh). Horizon: a mountain ring (Beydağları W, Taurus N, a headland E, islets S)
round the drawing camera, inside the sky dome, coloured from the dome's `fogc` / `hor` every frame (sky.gd now follows
whichever camera is drawing, so cutscenes and dev shots get the sky round them too).
Streamed kinds on the plains off the grid: `coast_patch` (dirt / dry grass / gravel / green decals, some stretched into
worn paths), `coast_scrub` (walk-through), `coast_tree` (olives + stone pines, thin trunk collider, mostly < 110 m from
the sea). Words: dalga, dalgakıran, kaya, çalı, zeytin ağacı, çam ağacı. Dev: `--nocoast` = the game without it.

---------------------------------------------------------------------------------------------------------------------

## 13. Sacramento (9.1+, `scripts/sacramento.gd`)

Kaan's real city, placed like the real map. **Game north = -z = real north, east = +x = real east.** The river is the
Sacramento River, Tower Bridge crosses it along z 0 (towers x -228 / -200).

| place | real life | in the game |
|---|---|---|
| Capitol Mall | EAST bank, straight on from the bridge | DONE 9.6 (`scripts/bulvar.gd`): z 0, x -179..-80; two roadways (3.6..9.6 m from z 0), lawns between, trees at z +-11.9, towers from z +-14.7 |
| State Capitol + Capitol Park | the mall's east end, park around and behind it | MOVED 9.6 (`scripts/kongre.gd`): building x -65..-47, z -14..14, dome (-56, 0), front looks WEST at the bridge. Ground `Bulvar.CAP` (x -75.5..-44.5, z -35.5..35.5); gardens north (bear) + south (fountain, YAZI); book garden (-60, 60), rose garden (-100, 60) |
| Old Sacramento + the Delta King | east bank, immediately NORTH of the bridge, on the riverfront | DONE 9.3 (`scripts/eski_sehir.gd`): Front Street x -193..-184, z -75..-44; storefronts x -181..-167; museum z -97..-86; promenade x -201..-197.6, z -101..-12; the ship x -218..-204, z -100..-21. The arena square (-180, -20) stays |
| the Ziggurat | WEST bank, on the river just north of the bridge (RIGHT when crossing from downtown) | DONE 9.1: x -306..-248, z -92..-40 |
| CalSTRS | west bank, by the river, north of the Ziggurat | DONE 9.1: tower x -279..-245, z -122..-98, garage x -304..-279 |

The west bank site is `Sacramento.SITE` (x -337..-235, z -124..-9, keep-clear) + `ROAD` (z 0, x -320..-249, then north on
x -316 to z -124). Entrance square z -38..-6 (pool at (-277, -24), the old BATI YAKASI neon on posts at z -20), riverside walk
x -241..-235. Two 7.2 blocks at (-264, -68) / (-248, -52) are cut (`Sacramento.jobs`, `GONE`; CityMap keeps their ids, parked at
9000, so nothing else in town reshuffles). Nazar 44 moved from (-256, -60) to (-239, -70).
- **Kaan's office**: `KDOOR` (-245.6, -50), river side of the Ziggurat; E = `try_interact` (LINES by day, NIGHT_LINES after dark).
- **Quest giver spot**: `Sacramento.QUEST_SPOT` (-265, -28), open paving in front of the entrance, nothing within 3 m; on
  foot from the bridge: (-252, -7) -> (-265, -28). A second good one: the walk by CalSTRS (-238, -100).
- **Ağaç Ev Kafe / Tree House Cafe (9.8.1)**: the lawn south of the car park, x -337..-320.5, z -30..-9. Tree (-330.5, -20.5),
  deck x -335.5..-325.5, z -25.5..-15.5 at y 3.6, stairs x -325.5..-323.5 from z -10 up to z -17 (landing to z -19), kiosk
  x -326.2..-323.4, z -29.8..-26 facing the street, counter spot `CAFE_SPOT` (-322.4, -27.9). The lawn north of the car park
  (z -124..-92) is still free.
- GÖKDELEN (Bulvar): Trader Joe's lifted block sits INSIDE the tower (`Bulvar.TJ` x -108.8..-91.2, z 15..22) — never let two
  buildings share a wall plane, it flickers.
- Colliders are on layer 1 like city.glb (camera, spawner and ground rays see them). `Sacramento.inside(x, z)` feeds
  `CityMap.surface` (BUILDING): add new landmarks' footprints there, to `BLOCKS` (minimap) and to the keep-clear rects.
- Windows follow Kit's night material (`_glow_tick`). All meshes are whole (no LOD): ~50 draw calls, ~20 k triangles.
- Dev: `--cfsac=DIR --at=-246,-20,0` (13 views + E at the door), `--nosac` (fps baseline).

**Capitol (9.2, moved 9.6, class `Kongre`)**: column x -60 was picked because column -20 holds the spawn, Kaan's balcony, the bike and missions 1-20's way home.
It is built in 9.2's own numbers (`BODY0`, `PORT0`...) and set down by `_place()` (a quarter turn, `K` 1.12 times as big); `BODY` / `PORT` / `ROOF` are world numbers.
- `Kongre.lawns()` = planted parts (keep-clear, PARK). `VIEW` = the low lawn at the bridge (nothing tall). Quest giver: Gül at `QUEST_SPOT` (-73, 9.8).
- Tree helpers: `Kongre.me._cedar / _oak / _magnolia / _palm / _orange / _cone / _elm / _puff(b, x, z, ...)`, `_label()`. Dev: `--nokon` (fps baseline).

**Capitol Mall (9.6, class `Bulvar`)**: z 0 is closed between x -75.5 and -44.5 (T crossings at x -80 and x -40). `CityMap` asks `Bulvar.surf / block_rect / moved / is_gone`
first; `Bulvar.wide / back` push signs, lights and zebras out at the mall's crossings; `lawns()`, `hw_at(x)`. Blocks (-140 / -100, +-20) are 31 x 25.9 m now, (-60, +-20) is ONE block.
| lot | what stands there (height) |
|---|---|
| (-140, -20) | BELEDİYE 25 m, SİGORTA 34 |
| (-100, -20) | KADER's shrine (west half, simit cart at (-109, -15)), BANKA the blue blade 74 |
| (-140, -60) | ADLİYE 17, ÜNİVERSİTE 56 |
| (-100, -60) | OTOPARK + navy tower 48, KÜTÜPHANE 22 |
| (-140, 20) | HASTANE stepped 73, OTEL 42 |
| (-100, 20) | Trader Joe's (front still z 22, back cut to z 14.7), GÖKDELEN wedge over it 62, two cream wings 11 |
| (-60, 60) | KİTAP BAHÇESİ, the book garden |
- **Free lots for the next part**: the whole block (-60, -100); most of (-140, -100), (-140, -140), (-100, -140) (one 7.2 block in a corner each); (-60, -60) but for its little shop at (-60, -64);
  (-184, 28) beside the old block by the bridge; (-20, 20) west half (the filthy Cruze parks at (-32, 16), mission 6 there). Look first: `--aerial --citymap`.
- **Spots for quest givers / plaques** (free, 2 m round): (-133, -13.4) before SİGORTA, (-93, -12.9) before BANKA, (-147, -46.2) ADLİYE steps, (-93, -46.2) KÜTÜPHANE, (-146, 13.4) HASTANE, (-57, 47) book garden gate,
  (-66, 64) by the shelves, (-56.5, -23.5) the bear. Lore hooks: the bear, the 1874 stone, the courthouse, the library, the book garden.
- New tower: a row in `TOWERS` (footprint = collider, keep-clear, surface, minimap) + a piece in `_towers()` (`_facade`, `_shaft`, `_slant`, `_lobby`).
- 7.2 things standing on a rebuilt plot: add a box to `Bulvar.jobs`; lamp posts in it go into `LAMPS` (also the ones that stay, else half of them is cut).
- Cars on the mall are three loop cars (`LOOPS`, right turns only); 7.2's cars no longer take z 0.
- `--roadcheck`: STREET / OVER / TREE / LAMP / IN = big things in each other; REACH = a mission / quest / hotspot spot she can't walk to. Want bad=0.
- Dev: `--cfbul=DIR [--bulviews=photo,deck,street,front,up,foot,tj,north,ngarden,sgarden,back,book,aerial,night,night2,shop]` (start with `--at=-100,0,-1.57`).

**Çarşı (9.7, class `Carsi`)**: new ground x -193..99, z -244.5..-195.5 (nothing of city.glb there). Blocks on z -220 (31 x 31), street z -240 (parking, no traffic), K Caddesi z -204.5..-195.5:
PLAZA to `CityMap`, ROAD only where the x streets cross it. The rails are on z -200 (x -154..32); keep z -202.4..-197.6 free.
| block | what stands there |
|---|---|
| (-180) | the river garden (`GREEN`, PARK) |
| (-140) | ARENA, centre (-140, -220.5), r 12.2, doors south |
| (-100) / (-20) / (60) | `BLD` rows: shops on K Caddesi, houses behind, the cinema (-33.4..-20.8), murals on blank walls; free yards: (-12, -229), (-100, -220.5) |
| (-60) | KATEDRAL `DOM` (-69.5..-50.5, -231.5..-208.5) |
| (20) | PAZAR YERİ `HALL` (9..31, -228..-214), eight stalls |
- `BLD` rows go into `CityMap.buildings` (the kit dresses them); round things into `Carsi.inside`; lamps `LAMP_X`; trees `TREES`. Every mesh has a `visibility_range_end`.
- Tram: `STOPS`, `try_interact` / `prompt` (door, ticket machine), `_carry` holds her while riding, Bus `tram_on` / `tram_off {stop}`. It brakes for her and rolls a parked bike off the rails.
- Dev: `--cfcar=DIR [--carviews=k,arena,dom,pazar,sinema,mural,back,nehir,tram,night,aerial]` (start with `--at=-60,-197,0`), `--tramcheck`, `--nocarsi` (fps baseline).
- New `Props` keys: `"wall": m` = keeps that far from any building; `"claim": r` = untested itself, later things keep off it. Plaques: `"set"` (1 = the first 13, 2 = these six).
- `--streetwalk`: `STOP / LIFT / FALL` (on foot), `BIKE`, `CROSS` (triangles through each other), `FLOAT / SUNK / HANGS`, `WALKER`; reasons for what may touch: `ALLOW` in street_walk.gd.

**Old Sacramento (9.3, class `EskiSehir`)**: front to front it is one row of four shops (candy / hats, general store / books, saloon / barber,
photo studio / post office: west / east side) with an alley at z -62.9 that lines up with the ship's gangway (`GANG_Z` -62.8).
- **Spots for people / E things** (`EskiSehir.SPOTS`, feet height included, 1.5-2 m free round each; `QUEST_SPOT` (-189, -55) = Front Street):
  street, alley, museum (door), engine, promenade, gangway (foot of it), bow, terrace (2nd deck), deck3, pilothouse (top deck).
  Deck heights `D1` 1.4, `D2` 5.0, `D3` 8.4, `D4` 11.6; stairs at the front, one behind the other. A quest marker on the ship needs its y.
- Ship name: **TORİİ SULTAN**. Engine: TORİİ EKSPRES 1869. Wall paint: OLD SACRAMENTO 1849. East sign: PONY EXPRESS 1860. Good lore hooks.
- The river stops her at x -194 everywhere else; here `_shore()` splits `main.water_rects` so the bank is walkable to x -201.25 (z -101..-11.5).
  Over the side of the ship = put back at the gangway with a toast (`_process`).
- Signs: `_plate(text, at, yaw, w, opts)` while building; `_signs()` paints all on one sheet (one mesh). Shop fronts share one sheet too.
- Own people: `_walkers` (paths with heights), `PERSON` roles placed in `_people()`. 41_victorian skips `on_lot` (counted, not built).
- Dev: `--cfold=DIR [--oldviews=street,ship] [--oldfps]`, `--cfoldwalk[=DIR]` (she walks promenade -> top deck -> alley -> overboard), `--noold`.

**History + quests (9.4, class `Tarih`, quests.gd)**: 13 plaques in `assets/side/tarih.json` (id, x, z, ry = reading side, y = floor, where, word, tr, en);
save field `tarih` = ids read. Facts were looked up (Wikipedia, NPS, parks.ca.gov, capitolmuseum.ca.gov): look new ones up too, don't write from memory.
- Givers with an `npc` ({kind, img, ry, look, ghost, cart}) in `assets/side/quests.json` bring their own body and need `y` (they're made before these places are built).
  Neşe (-198.4, -23.5), ghost miner (-186, -79.5), Kaptan Deniz (-197.6, -51.5), Gül (-56.5, 47.6), Deren (-238, -100). One part each is fine (the log counts).
- New step kinds: `drill` (n word endings from Teach at her unit), `dance` (spot + `party` people), photo with `squirrels`, chase `mk: "goblin"`, collect points with
  a height ([x, z, y] + `y3`), `kaan: [x, z, yaw]` (he stands at his office door while that quest runs).
- Dev: `--tarihcheck` (headless, 15 s: every spot free and reachable, plays the five quests and all plaques; want `done bad=0`), `--tarihshots=DIR [--tarihviews=p_kopru,g_nese,ui]`.

**Monster regions (9.5)**: `assets/mobs/regions.json` says who lives where (rects, `block` = a 40 m square round a centre, `of` = `CityMap.region_of`; first
match wins). Moved or rebuilt a part of town? Move that region's `shapes` and `at`, then `--regioncheck` (MOBS.md). Camp spots are picked from
`CityMap.surface` (never a road, a building or a `Spawner.SAFE` circle), so they follow the map by themselves.

## 14. Yeşiltepe (10.2, `kinds/53_yesiltepe.gd`)

The suburb's gardens. `_lots()` = 7.2's houses (`CityMap.buildings` with `house`) + cottages at `COT_X` on the three `ROWS`
(only where `is_clear` and no walker loop, so a refused cottage never leaves an empty fenced lot). Fence half sizes come from
`_fence_half` (an odd number of 3 m panels, the middle front one is the gate); row z = 232 has no back fence. The kind sits
early in `Props.KINDS` so the cottages claim their gardens before bushes and tufts. Kinds: yt_cottage (block, free off: the
footing reaches 1.1 m down the slope), yt_fence, yt_mailbox, yt_tree (3 variants: round, cypress, orange), yt_dash (decal),
yt_flowers. Windows are on Kit's "night" layer (warm glow after dark).

## 15. The bare spots (10.3, `kinds/54_temiz.gd`)

Listed after 52_midtown_trees in `Props.KINDS` (it only fills gaps). The asphalt lot between downtown and Yeşiltepe
(`LOT` x -60..96, z 157..206, the road lane x -2..14 kept clear) is a park: tz_lawn (one decal per 11.5 x 9.5 m cell =
lawn + half the paved path, so cells tile), tz_tree (53_yesiltepe's tree meshes), tz_bench, tz_lamp (globe on Kit's night
layer), tz_bay (parking lines along z 162.5). Downtown blocks (`CityMap.PX` x `PZ`, not Midtown): tz_planter (6 candidate spots
a block, roll .55, "wall" 2.2 keeps it off building faces) and tz_inlay (a 6 m paving medallion where `is_free` r 3).
Suburb streets: tz_walk = 3 m kerb + sidewalk pieces both sides, tilted to the slope with the new placement key
`"n"` (a Vector3 up-normal, read by `Props._xform`; any kind can use it). Dev: `--temiz=off` = the "before" city.

