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

Make **one new file** `godot/scripts/kinds/<NN>_<yours>.gd`. Props finds every `.gd` in `scripts/kinds/` by itself
(sorted by name) and calls its `static func register()`. Nobody edits a shared list, nobody touches main.gd.
The number prefix is the order: **earlier files get first pick of a spot** (a kind can't land on another kind's
spot). Suggested prefixes, so big things claim space before small things:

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

---------------------------------------------------------------------------------------------------------------------

## 2. Props.register: every key

```
Props.register(id, {
  "build":    Callable -> Mesh | Array of Meshes      variants; a placement's "v" picks one (wraps)
  "place":    Callable(rect, rng, cell) -> Array      the generator (section 1)
  "r":        0.4       footprint radius (m) for keep-clear, overlaps and the real-city test
  "dist":     90.0      draw distance; batched kinds round UP to a band (50 / 90 / 150); scaled by VIEW and GRAFİK
  "density":  1.0 | [FAR, MID, NEAR]   share kept (a number is multiplied by [1, .75, .5] by VIEW); x Props.detail
  "regions":  ["downtown", ...]        cells touching none of these are skipped fast (CityMap.region_of names)
  "collider": {"box": Vector3(w, h, d)} | {"cyl": Vector2(radius, height)}, optional "y" (lift)
              ONE StaticBody per kind and cell on physics layer 6 (Props.PROP_LAYER = 32): she bumps into it, ground
              rays, cars and monsters don't see it. Only for things big enough to matter. Kinds with a collider are
              refused in car lanes and on the walkers' loop (CityMap.in_the_way) unless "block": true.
  "spawn":    Callable(placement) -> Node3D   INTERACTIVE: a real node per placement instead of a batched mesh
  "use":      Callable(node, torii)           E on the nearest one within "use_r" (default 2 m); main._interact asks last
  "prompt":   "E · OTUR"   "prompt_y": 1.6   one floating word over the nearest usable one
  "night":    "" | "only" | "off"   shown only after dark / only by day (makes the kind unbatched)
  "batch":    true      false = its own MultiMesh per variant (only if you must; costs a draw call per cell)
  "clear":    true      respect CityMap.is_clear (keep-clear spots)
  "free":     true      respect the real city (CityMap.is_free: a physics box against city.glb)
  "overlap":  true      don't land on a spot an earlier kind took in this cell
  "decal":    false     true = flat ground mark: clear / free / overlap off, "lift" = Props.DECAL_Y (3.5 cm)
  "free_r":   r         the real-city test box's half width (smaller for things leaning on a wall)
  "free_h":   1.4       ... and its height
  "ground":   "ray" | "terrain" | number   where y comes from (ray onto the city = kerbs and steps right)
  "lift":     0.0       added to y
})
```

Placements: `Props.at(pos, yaw := 0.0, v := 0, scale = 1.0)` (scale a float or a Vector3).

Other Props calls:
- `Props.me` — the live node (null between scenes). `Props.me.refresh()` re-plans every cell.
- `Props.set_detail(k)` — **the detail-density hook** (0..1, multiplies every kind's density; re-plans on the next scan).
  Nothing sets it yet; GRAFİK / the Quality governor may. Distances already follow VIEW (FAR 1 / MID .85 / NEAR .7) and
  GRAFİK (PS1 1 / SHARP 1.2 / SMOOTH 1.4), density follows VIEW, so a slow Mac sheds props by itself.
- `Props.CELL` = 40 m (`Props.cell_of(x, z)`, `Props.cell_rect(cell)`).

How streaming works: every .25 s Props lists the cells within reach, then plans (one kind of one cell per step) and
shows them nearest first, inside a 1.5 ms per-frame budget (12 ms for the first .6 s after a load or a teleport, while
the screen is still settling). Every **static** kind of a cell is baked into ONE mesh per distance band (a surface per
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
-80, -40, 0, 40), `in_the_way(x, z, r)` (a car lane or the walkers' loop 17 m from a block centre).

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
| `wall_slots(rect, spacing=3, off=.35, corner=1)` | along building walls, `off` m out | `pos, out, yaw (away from the wall), along, b, face, i, w, front (looks at the nearest street), surf` |
| `roof_slots(rect, spacing=4, inset=1.2)` | a grid on flat roofs (houses have none) | `pos, y (roof height), b, edge` |
| `road_slots(rect, spacing=8)` | down the middle of every downtown street | `pos, dir, yaw, ns, line, cross (in a crossing), traffic` — a lane's middle is `pos + Vector2(-dir.y, dir.x) * 2.2` |
| `intersections(rect)` | crossing centres | `Vector2` |
| `scatter(rect, rng, n, [CityMap.SAND, ...])` | n random tries landing on those surfaces | `Vector2` |

**Randomness.** `rng(a, b, salt)` (a seeded generator), `roll(x, z, salt)` (one stable number in [0, 1) for a spot),
`seed_of(a, b, salt)`.

**KEEP-CLEAR.** `keep_clear(x, z, r, tag)`, `keep_rect(rect, tag)`, `is_clear(x, z, r)`. Filled automatically from the
game's own data, so a new mission or quest is covered without touching the kit: the spawn, the bike (-20, -11),
Bandit, checkpoints, every mission step / delivery / pickup / travel spawn (missions.json), quest givers + quest steps,
tutors and Old Soul's door, tavla tables, shops, hotspots (Kaan's door, the airport gate + airstrips), people who
stand or sit (people.json), chests / nazar beads / weapon spots (items.json), god shrines, fountains, simit carts, the
DJ booth, Josh, the Cruze's parking spots, every lamp post, the runway and Tower Bridge.
**If your system adds a gameplay spot at runtime** (a new NPC, a new E thing), call `CityMap.keep_clear(...)` in its
setup — main creates Props after the other systems and planning starts two physics frames later, so it's in time.

`is_free(x, z, r, h)` = no part of the real city (or another static body) inside that box; Props uses it so nothing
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
- `--propsinfo`: one PROPS line after 5.5 s (cells, instances, draw calls, timings, the nearest of each kind — handy
  for --kitcam). `--props=off`, `--props=id,id`. `--near=x,z,r` lists every 3D thing around a spot.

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
