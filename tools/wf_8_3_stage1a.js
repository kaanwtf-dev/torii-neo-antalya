export const meta = {
  name: 'torii-8-3-foundation-3',
  description: 'Stage 1a resumed on Opus: finish the shared city kit, the city fixes + airfield, and the Turkish-teaching layer from their saved WIP commits; review and fix each',
  phases: [
    { title: 'Build', detail: 'city kit on build/8.3 + city fixes on wf83/cityfix' },
    { title: 'Review', detail: 'two reviewers on the kit, one on the fixes' },
    { title: 'Fix', detail: 'apply confirmed findings' },
  ],
}

const MAIN = '/Users/kaan/Claude/Video Game Torii'
const SP = '/private/tmp/claude-501/-Users-kaan-Claude-Video-Game-Torii/3b00bd97-e476-4606-809a-115c831e8d41/scratchpad'
const REALSAVE = '$HOME/Library/Application Support/Godot/app_userdata/TORİİ- NEO ANTALYA'

const COMMON = `You're working on TORİİ: NEO ANTALYA, Kaan's gift game for his girlfriend Torii. CLAUDE.md = project rules; AI_HANDOFF.md "Current state" = how the Godot project is wired (read it first). The live game is the Godot 4.7.2 project in godot/ (GDScript, GL Compatibility, macOS app, 3D drawn at 1/3 resolution with a PS1 dither pass). ALPHA 8.2 is shipped. We are building 8.3, "the living city", on branch build/8.3.

What Kaan asked for (his words, 2026-11-12): "variety of objects map items and Physics and gameplay elements to make the game more engaging, like more assets more 3d models to make the city more realistic i mean alive ... fixing how the city looks like no more random street lights in middle of the road, no more random airplanes, there is a huge block that we can walk through that needs to be gone ... add small details that would make the game look and feel better overall, i do not care about HD graphics, it should feel like a PS1 universe." His reference screenshots are assets/screenshots/"Pasted 2026-10-26 at ….png" (look at 4-5 of them: gritty PS1 street corners with hydrants, trash bags, signs and shopfronts; foggy night streets with road signs and markings; textured facades; Fighting Force-style crates). His top priority: "variety of small detail objects and textures". Free CC0 model packs are unpacked in assets/models/packs/ (see assets/models/PACKS.md: Kenney car kit + city kits as GLB, Quaternius street/animals/monsters/furniture as FBX); anything the game uses must be COPIED into godot/assets/props/ (the game never loads from assets/models).

Facts about the city (found with the --aerial dev flag): city.glb is the frozen 7.2 world in 60 m chunks; main._solidify gives every opaque mesh trimesh collision. The downtown is a street grid: road centre lines at multiples of 40 m (x and z), asphalt about 4.5 m either side, sidewalk blocks between them, building footprints in godot/assets/city/city_data.json "colliders" (x, z, hw, hd), lamp posts in "lampPosts". River + Tower Bridge to the west (x about -200..-230), beach to the east (x > 100), a hill with a haunted house north-west, suburbs to the south, other regions far away (e.g. Livermore at x 614). Verify all of this yourself with aerial tiles before relying on it.

Hard rules:
- Godot runs: wrap every run: perl -e 'alarm 60; exec @ARGV' godot ... and ALWAYS pass -- --savedir=<scratch dir> (make it first: mkdir -p DIR && cp ${SP}/base/torii_save*.json DIR/; if ${SP}/base is empty, copy from "${REALSAVE}" into it first, read-only). Without --savedir the game writes Kaan's REAL save.
- Boot check: perl -e 'alarm 90; exec @ARGV' godot --headless --verbose --path godot -- --quittest=close --savedir=DIR 2>&1 | grep -iE "SCRIPT ERROR|Parse Error|ERROR:|leaked|QUITTEST" must print only the QUITTEST line. New class_name or new asset → godot --headless --path godot --import once first.
- Looking at your work: --aerial=DIR,cx,cz,size[,marks][;cx,cz,size...] with --resolution 960x960 saves top-down map tiles (3D only, no fog); --shot=PATH.png --at=x,z,yaw[,pitch] --clear --hour=13 (or --hour=22 for night) is a ground-level screenshot; --fps prints frame rates; --near=x,z,r lists the 3D things around a spot. Read main.gd _ready/_dev() for all dev flags; add your own if you need one (dev flags must never change normal play). Windowed runs pop up on Kaan's screen: keep each short (alarm <= 50). Read every screenshot you take.
- Controls: never change what an existing key does. Save key torii_save; new fields need defaults; old saves must load. Pausing screens go through Overlay. Never call get_tree().quit() in game code. A static var holding a Resource must be cleared in main._drop_statics(). UI must follow the widescreen rules (Screen helper, Bus "screen").
- The in-game updater ships the whole game as one pack: do NOT change godot/project.godot, scripts/boot.gd or scenes/boot.tscn (those need a new app).
- Look: PS1 low-poly, small pixel textures, clean flat colours (Kaan rejected dark, noisy textures). Never touch assets/screenshots/"torii face.jpg". Never add .claude/worktrees/ or assets/models/packs/ to git.
- Git: never push, never commit on main. COMMIT OFTEN on your branch (after every working milestone), so nothing is lost if you are cut off. Messages end with a blank line, then: Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`

const TURKCE_SPEC = `You're working on TORİİ: NEO ANTALYA, Kaan's gift game for his girlfriend Torii: it teaches her Turkish from the book "Teach Yourself Turkish" (16 units) inside a PS1-style neon city. CLAUDE.md = project rules; AI_HANDOFF.md "Current state" = how the Godot project is wired (read it first). The live game is the Godot 4.7.2 project in godot/. ALPHA 8.2 is shipped; we are building 8.3 "the living city" on branch build/8.3: the city gets hundreds of new things (street furniture, working traffic lights and road signs, shop signs and awnings, nature / beach / park details, parked cars and buses, cats, pigeons, vendors and musicians, weather), then in later stages physics props (crates, barrels, vending machines), small activities (arcade, fishing, football, claw machine, photo spots, races), secrets (rooftops, alleys, graffiti to collect, a few rooms), evolving skills, more levels and perks, new monsters and bosses. Other builders make those; a shared city kit (scripts/city_map.gd, kit.gd, props.gd, godot/CITY_KIT.md) is being written on build/8.3 right now and may not be finished when you read it.

Kaan (2026-11-15): "i want you to have an agent just focusing on teaching turkish elements". That is you: Turkish is the point of the game, and every new thing in the city should teach her something.

Work only in your worktree (see RESUME below); never edit files under ${MAIN} directly. Its branch started before the latest kit commits: run \`git merge build/8.3\` there first so you see the newest kit files.

First learn how the game teaches today: godot/assets/lessons/turkish.json (the 16 units, their words and quizzes), scripts/lessons.gd (Lessons.teach(word), word cards, the missed-question list, revision quizzes, zone words, INT), quiz_ui.gd, tutors.gd, the speech (Audio.speak / Tts), the HUD "WORDS n" counter, and how 7.2 did it (torii-neo-antalya-ALPHA-7.2.html: teach(), WORDS, zone words). Note which unit she is on in a typical save and what she already knows.

Then build, all in NEW files of your own plus the smallest possible hooks:
1. The city word list: godot/assets/lessons/sehir.json ("şehir" = city). For every kind of thing the other builders will add (go through the list in the intro above: street furniture, traffic and road signs, shop types and shop names, building details, nature / park / beach / river, vehicles, animals, street people and what they say, weather and time of day, then physics props, activities, secrets, skills / monsters / bosses), give the real Turkish: the word, English, a pronunciation hint only where English speakers trip, which book unit it fits (or "extra"), where it appears (sign text as a real Turkish sign would say it, name on a touch card, something a vendor shouts, a graffiti word), and one short example sentence at her level. Include: real-looking shop names (FIRIN, ECZANE, BAKKAL, KASAP, KUAFÖR, ÇİÇEKÇİ, KIRTASİYE, LOKANTA, ÇAY BAHÇESİ ...), street names (Lale Sokak, Atatürk Caddesi ...), road sign texts (DUR, YAVAŞ, GİRİLMEZ, OKUL, YAYA GEÇİDİ ...), bus stop and route names, vendor cries (Simit! Taze simit!), 30+ lines of things people say in the street with translations, cat and bird words, weather words. Prefer words and grammar from the units she has done or is doing, and mark each entry's unit so the game can favour what she is ready for.
2. The helper the builders call: scripts/sehir.gd (class Sehir, static): Sehir.w(id) -> {tr, en, ...}, Sehir.sign(kind / id) -> the text for a sign, Sehir.shop_name(rng), Sehir.street_name(...), Sehir.line(who, rng) -> [tr, en], and Sehir.teach(id, at := null): shows the word the first time she meets a thing (through the game's own Lessons.teach / word card so it counts in WORDS and can come back in quizzes), with a calm pace: never more than one new city word every so often, never during fights, calls or quizzes, nothing she already knows, and words above her unit only now and then. Words learned in the city must be able to come back in the game's revision quizzes (find how the quiz session is built and feed them in, small and safe).
3. Reading practice that fits the world: decide and build ONE small, clear mechanic that makes the signs and shop names worth reading (for example: E on a sign she hasn't read gives the word card and its sound once; or a 📖 ŞEHİR SÖZLÜĞÜ · city dictionary page in the J panel that fills up, grouped by place, with a count). Keep it small; no new keys; it must not nag.
4. godot/TURKCE.md: the page the other builders read: how to name things, how to call Sehir, the dos and don'ts of Turkish text in the game (capital İ vs I, the dotless ı, sign conventions, when to add English), and a table of which words belong to which builder's area. Add one short paragraph + link to godot/CITY_KIT.md if that file exists by the time you finish (else say so in your result).
Prove it in the game: a dev flag that walks through a few Sehir.teach calls and the reading mechanic, with a screenshot you looked at; the boot check; and a headless check that every entry in sehir.json loads and has tr + en.

Return: branch, worktree (absolute path), summary (what Torii will notice + what builders get), files, how you verified, what you skipped and why, notes for the other builders / the integrator, and what a reviewer should look at hardest.`

const KIT_SPEC = `Build the shared CITY KIT that eight parallel builders will use next (street furniture, signs + road markings, building dressing, nature/beach/park, vehicles, animals + street people, atmosphere/weather, and later physics props). Without it each of them would invent their own placement and the frame rate would die. Three pieces, all new files in godot/scripts/, plus a doc:

1. city_map.gd (class CityMap, static): what is where. Load city_data.json and the game's own data files; expose: is_road(x,z), is_sidewalk(x,z), is_water(x,z), region_of(x,z) (downtown grid / riverside / beach / park / hill / suburbs / other), the downtown blocks (rect per block), building footprints + building_at / nearest wall + its outward normal, roof height of a building (raycast once, cached), ground_y(x,z); deterministic helpers: rng for a cell (same props every launch), curb-side slots along each block edge (evenly spaced, with the side's outward direction), wall slots along building fronts, corner slots at intersections, roof slots; and a KEEP-CLEAR registry: keep_clear(x,z,r) + is_clear(x,z,r). Fill it automatically with every gameplay spot so no prop ever blocks one: the spawn, checkpoints, mission step targets (assets/missions/missions.json), quest givers, tutors, shops, tavla tables, hotspots (door, airport), interactables, chest / nazar / weapon spots (assets/items/items.json), god shrines, the lamp posts, the bike's parking spot. Verify the map against the REAL city: add a dev overlay (e.g. --citymap with --aerial) that draws roads, sidewalks, blocks, footprints, slots and keep-clear circles in colour, render tiles of downtown, the riverside, the beach and the suburbs, and fix every mismatch you see.

2. kit.gd (class Kit, static): building PS1 props cheaply. One shared material set and ONE shared pixel atlas for code-built props (64-256 px, nearest filtering, mipmaps as the rest of the game does; drawn in code or a PNG in godot/assets/props/; leave room for builders to add tiles: document how); mesh helpers (box, cylinder, cone, quad, sign board, simple extrusions) that take atlas tiles / flat colours and return ArrayMesh pieces that MERGE into one mesh per prop; a text-to-texture helper for signs (Turkish letters İ Ş Ğ Ü Ö Ç must render) cached per string; Kit.model(name): loads a model copied from the CC0 packs into godot/assets/props/ (Kenney GLB with its colormap texture, Quaternius FBX), applies the PS1 treatment (nearest filter, unshaded or the game's usual lighting: match how city.glb / Tint.apply look) and caches it; document the copy step exactly (which files, where) and prove it with 2 Kenney models and 1 Quaternius model.

3. props.gd (class Props, Node, static var me): the streaming manager. The world is cut into cells; every registered KIND has a deterministic generator (cell, rng) -> placements (position, yaw, scale, variant). Props builds the cells near Torii and frees far ones (radius tied to the Quality VIEW setting and GRAFİK), a few per frame, never a hitch. Static details of one kind in one cell draw as ONE MultiMesh; kinds may ask for a simple collider (box / cylinder StaticBody only for props big enough to matter), for "interactive" (a real node per placement, e.g. something with an E prompt or an animation) and for night behaviour (emissive on at night via SkyCycle / Bus "night"). API sketch: Props.register(id, {build: Callable -> Mesh or Node3D, place: Callable(cell, rng, map) -> Array, collider, interactive, density by quality, max distance}). Respect CityMap.is_clear. Include a detail-density setting hook (GRAFİK / Quality may lower density) and make sure NEW GAME / loading a save (scene reload) and quitting leave nothing behind. Wire it into main.gd with the smallest possible edit.

Also: godot/CITY_KIT.md: the guide the eight builders will read: the API with short examples, how to add a kind in its OWN new file (one file per builder, registered from one line in main.gd or a kinds list), how to add atlas tiles and pack models, the performance budget (measure with --fps at spawn before and after: say the numbers), the PS1 look rules, and a checklist. Ship 3 small real example kinds so the kit is proven in the game (e.g. a fire hydrant, a trash bag pile, a manhole cover decal) placed all over downtown, with aerial + ground screenshots (day and night) that you looked at.

Work in the main checkout ${MAIN} on branch build/8.3 (already checked out; commit there, often). Do not touch the bridge, the planes or the lamp posts: another builder is fixing those in parallel in its own worktree (branch wf83/cityfix).`

const FIX_SPEC = `Fix the city's three named problems and build the airfield. Work only in your worktree (see RESUME below), commit often. Another builder is writing a shared city kit (city_map.gd, kit.gd, props.gd) on build/8.3 at the same time: don't depend on it; put your work in your own new file(s) (e.g. scripts/city_fix.gd) with the smallest possible edits to main.gd / world_life.gd / hotspots.gd, and report every spot the kit must keep clear.

The frozen city can't be re-exported: follow the pattern world_life.gd and ambient.gd use (edit a COPY of the touched chunk meshes before main._solidify makes colliders: cut the triangles inside a small box, or lift them into their own node).
1. Lamp posts standing on road centre lines: city_data.json lampPosts (-40,6), (80,6), (6,-40), (6,80), (-3,180). Remove the post meshes (and their haze cones / light pools) and their lights. Check the whole lampPosts list against the roads for any other post that stands on asphalt and fix those too; say which.
2. Stray airplanes: a white plane sits on the ground at about (0,0) on the main intersection, another at about (8,122) on a widened street that 7.2 used as its "airport" (hotspots.gd AIRPORT (-10,94), the ✈️ GATE AGENT sign and the HOME · EVE DÖN return spots). Remove both ground planes from the city. Kaan chose: "build a small proper airfield at the edge of town (runway, hangar, fence, windsock) with one plane on it, and keep the tiny one in the sky". Find a free flat area at the edge of downtown (render aerial tiles; the wide empty asphalt south of the grid is a candidate), build the airfield there in the PS1 style in code (runway with markings and edge lights that glow at night, a hangar, a small terminal hut, chain-link fence with a gate, windsock that moves, a parked plane: you may lift and reuse the 7.2 plane mesh), move the travel spot (GATE AGENT + everything that points at AIRPORT, the minimap marker, any mission / quest text that says where the airport is) there, and turn the old "airport" street back into a normal street. Flying away and coming home must still work (test the flow the hotspots code offers).
3. The huge walk-through block: Tower Bridge's two tower bases are flat slabs right across the deck (7.2: BoxGeometry 5 x 7 x deckW+4 at x -200 / -228; main.gd WALK_THROUGH keeps them walk-through so the bridge isn't walled off). Replace each slab with a real tower she passes UNDER: two solid legs either side of the deck, an arch / lintel over the road high enough for her on the bike, the upper tower above it, matching the bridge's existing stone look and its lit top; solid where it looks solid (the legs must collide), open where it looks open; then drop those boxes from WALK_THROUGH. Walk and ride across both ways to prove it (dev flags --at / --bike help).
Look at everything from the ground (day and night) and from above, before and after. Kaan's reference look: assets/screenshots/"Pasted 2026-10-26 at 7.39.47 PM.png" (night street) and "... 8.06.09 PM.png" (foggy street with signs).`

const BUILD_SCHEMA = { type: 'object', properties: {
  branch: { type: 'string' }, worktree: { type: 'string' }, summary: { type: 'string' },
  files: { type: 'array', items: { type: 'string' } }, verified: { type: 'string' },
  skipped: { type: 'array', items: { type: 'string' } }, notes_for_others: { type: 'array', items: { type: 'string' } }, review_focus: { type: 'string' } },
  required: ['branch', 'worktree', 'summary', 'files', 'verified', 'skipped', 'notes_for_others', 'review_focus'] }
const FIND_SCHEMA = { type: 'object', properties: { findings: { type: 'array', items: { type: 'object', properties: {
  severity: { type: 'string', enum: ['high', 'medium', 'low'] }, file: { type: 'string' }, line: { type: 'integer' },
  problem: { type: 'string' }, evidence: { type: 'string' }, fix: { type: 'string' } },
  required: ['severity', 'file', 'problem', 'evidence', 'fix'] } } }, required: ['findings'] }
const FIX_SCHEMA = { type: 'object', properties: {
  fixed: { type: 'array', items: { type: 'string' } }, refuted: { type: 'array', items: { type: 'string' } },
  commit: { type: 'string' }, still_open: { type: 'array', items: { type: 'string' } } },
  required: ['fixed', 'refuted', 'commit', 'still_open'] }

const PARTS = [
  { key: 'kit', title: 'The shared city kit', spec: KIT_SPEC, where: `the main checkout ${MAIN} (branch build/8.3)`, base: 'f409b68', resume: `the main checkout ${MAIN} (branch build/8.3; WIP commits 416f1cb..279c2b1 hold city_map.gd (690 lines), kit.gd (623), props.gd (467), scripts/kinds/00_kit_examples.gd + zz_kit_demo.gd, Props wired into main; godot/CITY_KIT.md does NOT exist yet; reviews never ran)`, scratch: 'kit and kit2', isolation: undefined,
    lenses: [
      ['usable', `You are one of the eight builders who must use this kit tomorrow. Read godot/CITY_KIT.md only, then try to add a new kind (a bench, a wall sign with Turkish text, a parked Kenney car) in a COPY of the checkout under ${SP}/wf83/review-kit-usable/ following the doc exactly. Report everything that was missing, wrong, confusing or impossible: API gaps (wall slots, roof slots, corners, night glow, colliders, interactive nodes), doc errors, CityMap being wrong about the real city (render --aerial tiles with the overlay for downtown, riverside, beach, suburbs and compare), props placed on roads, inside buildings, on gameplay spots or floating, Turkish letters not rendering, pack models looking wrong next to the city.`],
      ['solid', `Performance and robustness. Measure --fps at spawn and while moving fast (bike, --bike) with the kit on and off; look for hitches when cells build, per-frame allocations, MultiMesh misuse, colliders created for tiny props, memory growing as she crosses the city, things left behind after a scene reload (NEW GAME / loading a save), statics holding Resources not cleared in main._drop_statics, leaks at quit (--verbose boot check), behaviour during Overlay screens / the title / cutscenes, the Quality VIEW and GRAFİK tie-in, determinism (same props every launch), and anything that would break the in-game updater (project.godot / boot files untouched).`],
    ] },
  { key: 'cityfix', title: 'City fixes + the airfield', spec: FIX_SPEC, where: 'its own worktree (branch wf83/cityfix)', base: 'build/8.3', resume: `the worktree ${MAIN}/.claude/worktrees/wf_4a756f92-e6e-2 (branch wf83/cityfix, import cache already there; WIP commits up to 65b7d76 hold city_fix.gd (360 lines: lamp move table incl. 27 suburb + 3 mountain posts), airfield.gd (434, unfinished), lowpoly.gd (150), dev dumps --cfparts/--cfunder; never edit files in ${MAIN}/godot directly)`, scratch: 'cityfix and cf', isolation: undefined,
    lenses: [
      ['play', `Play-check it like Kaan would. Ground-level and aerial screenshots, day and night: are the five road lamps really gone (posts, cones, pools AND lights), any other lamp still on asphalt, both ground planes gone with no hole or floating leftovers, the old airport street normal again, the airfield at the edge good-looking and PS1-style (not floating, not blocking roads, fence + gate passable where it should be, lights at night), the travel flow (fly away, come home) still working and every pointer to the airport updated, the bridge towers real (legs solid, arch open, she walks AND rides through both ways, nothing invisible blocking, no z-fighting, looks like one bridge with the old parts). Also real code bugs: chunk mesh copies, colliders, scene reload, statics, quit leaks.`],
    ] },
  { key: 'turkce', title: 'The Turkish-teaching layer', spec: TURKCE_SPEC, where: 'its own worktree (branch wf83/turkce)', base: 'build/8.3', resume: `the worktree ${MAIN}/.claude/worktrees/wf_a2fcbeb3-d87-1 (branch wf83/turkce, import cache already there; the cut-off builder only READ the game and saved NOTHING, so you start the work itself from scratch; never edit files in ${MAIN}/godot directly)`, scratch: 'wf83 (any turkce notes)', isolation: undefined,
    lenses: [
  ['dil', `You are a careful native-level Turkish reader. Check EVERY Turkish string the branch adds (sehir.json, sehir.gd, TURKCE.md, any text in the code): spelling, İ/I and ı/i, ş ğ ü ö ç, vowel harmony, suffixes and cases, natural wording, sign conventions (what a real sign, shopfront, bus stop or street plate in Turkey says), the English given for each, and pronunciation hints. Also flag words that are rude, odd for a gift game, or not what people actually say. For each problem give the exact entry, why it is wrong, and the corrected text.`],
  ['ogretim', `You judge it as a teacher and as a programmer. Teaching: does the vocabulary follow "Teach Yourself Turkish" (compare with godot/assets/lessons/turkish.json unit by unit), are unit tags right, does Sehir.teach pace words sensibly (no flood, nothing she knows, not in fights / calls / quizzes), do city words really come back in revision quizzes, is the reading mechanic small, clear and worth doing, does anything nag. Code: her learned words can never be lost or duplicated (save fields, old saves, the 7.2 word format), no existing key changed, Overlay / widescreen rules kept, scene reload and quit clean, no per-frame work, the helper API is something eight other builders can actually use from TURKCE.md alone (try it in a COPY of the worktree under ${SP}/wf83/review-turkce/).`],
    ] },
]

const results = await pipeline(PARTS,
  (_, f) => agent(`${COMMON}

YOUR PART: ${f.title}
${f.spec}

RESUME: earlier builders started this part and were cut off by usage limits TWICE. Its unfinished, unreviewed work is saved as a WIP commit in ${f.resume} (and its scratch files may still be under ${SP}/${f.scratch}). Work THERE (cd into it), on the branch that is checked out: do not start over and do not make a new worktree or branch. First read what exists (git log -3, git show --stat HEAD, the files) and check it against the spec; keep what is good, fix or redo what is not, then finish the rest. Make your first commit within your first few edits and commit again after every working milestone (at least every 20 minutes of work): the limit can cut you off too.

Return: branch, worktree (absolute path you worked in), summary (what exists now, plainly), files, how you verified (commands + what you saw in which screenshots), what you skipped and why, notes for the other builders / the integrator, and what a reviewer should look at hardest.`,
    { label: `build:${f.key}`, phase: 'Build', schema: BUILD_SCHEMA, isolation: f.isolation, effort: 'high' }),

  (b, f) => {
    if (!b) throw new Error(`builder for ${f.key} returned nothing`)
    return parallel(f.lenses.map(([lk, lt]) => () => agent(`${COMMON}

You are a skeptical reviewer (read-only on the real work: never edit ${b.worktree}; test runs and experiments go in a COPY under ${SP}/wf83/review-${f.key}-${lk}/ with their own --savedir). Part: ${f.title}, built in ${b.worktree} on branch ${b.branch}.
Spec it was built from:
${f.spec}

Builder's summary: ${b.summary}
Verified: ${b.verified}
Skipped: ${(b.skipped || []).join('; ') || 'nothing'}
Look hardest at: ${b.review_focus}
Diff: \`git -C "${MAIN}" diff ${f.base}...${b.branch}\`
LENS: ${lt}
Report only real problems you can point to (file + line + why + a concrete fix). No style nits. Empty list if it's clean.`,
      { label: `review:${f.key}:${lk}`, phase: 'Review', schema: FIND_SCHEMA, effort: 'high' })))
      .then(rs => ({ b, findings: rs.filter(Boolean).flatMap(r => r.findings || []), lost: rs.filter(x => !x).length }))
  },

  (r, f) => {
    if (r.lost) log(`review:${f.key}: ${r.lost} reviewer(s) returned nothing`)
    if (!r.findings.length) return { f: f.key, b: r.b, findings: 0, fix: { fixed: [], refuted: [], commit: 'unchanged', still_open: [] } }
    return agent(`${COMMON}

You fix review findings for "${f.title}". Work in ${r.b.worktree} on branch ${r.b.branch} (cd there; check git status first: uncommitted changes mean someone was cut off, look at them before anything else). ${f.key === 'kit' ? 'This is the main checkout: stay on build/8.3.' : `Never edit files under ${MAIN} directly.`}
Spec:
${f.spec}

Findings (may be wrong or overlap):
${JSON.stringify(r.findings, null, 1)}
Check each against the code and the game, fix the real ones, skip the wrong ones with the reason. Boot-check, re-take the affected screenshots and Read them, commit. Return fixed, refuted (with reasons), the final commit hash, and anything still open.`,
      { label: `fix:${f.key}`, phase: 'Fix', schema: FIX_SCHEMA, effort: 'high' }).then(fix => ({ f: f.key, b: r.b, findings: r.findings.length, fix }))
  })

return { parts: results.map((x, i) => x ? { key: x.f, branch: x.b.branch, worktree: x.b.worktree, summary: x.b.summary, skipped: x.b.skipped, notes: x.b.notes_for_others, findings: x.findings, fixed: x.fix.fixed, refuted: x.fix.refuted, still_open: x.fix.still_open, commit: x.fix.commit } : { key: PARTS[i].key, failed: true }) }
