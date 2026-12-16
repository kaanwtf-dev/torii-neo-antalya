# AI hand-off — Claude ⇄ ChatGPT

Kaan switches between Claude (Claude Code) and ChatGPT when one runs out of credits.
**Whoever works on this project: read this first, and update it before you stop.**
Project rules live in `CLAUDE.md` (they apply to both of us). Newest entry on top.

## Current state (2026-12-16)

- **ALPHA 11.0.3 · DİNLE is the newest release** (Torii's own ask: click the yellow Turkish sentence after answering to hear
  it again). quiz_ui.gd `_finish()` wraps the 🇹🇷 line in `[url=say]` with a 🔊; `feed.meta_clicked` → `Tts.say(_say_tr)`;
  `_say_tr` resets per question. DETAIL update (AI NPCs via free Hunyuan 3D web → godot/dev/detail_test/src/hybuild.py,
  dev-only, uncommitted; main.gd has an uncommitted --detailshots dev line) is queued for after the weekly reset (Sat Dec 20);
  see KAAN_REQUESTS.md Batch J (50+ NPC types list).

- **ALPHA 11.0.2 · İPTAL is the newest release** (Kaan: "attacking or clicking should cancel the animation").
  `Player.break_acts()` ends dance/cheer/level-up dance (dance_t), eating (eat_t), idle fidgets + 11.0 weather gestures
  (`ToriiPose.cancel_gesture()`: _fid=-1, queued _wx_pend dropped, fast blend) and shows the weapon grip at once. Called by
  `Combat.light()` / `heavy_press()` BEFORE the dance_t gate (so the click still swings), `Skills.use()` (before the skill's
  own pose), roll / block / lock_on just-pressed in `_physics_process`, and on guard start. Gestures need `pose.calm`
  (= `Player.calm()`: no live mob within 20 m (cache every 10 frames) and no hit dealt/taken in 8 s, `_fight_t`);
  not calm drops the queued weather gesture. A new non-skill dance with a mob within 15 m (`mob_near()`) is dropped;
  skills pass `act("dance", sec, true)` so Dance Blast / Battle Cry still dance. No sit/phone pose exists for Torii in Godot
  (calls are Overlays and freeze her). Dev: `--animcancel` (scripts/anim_cancel_test.gd): 28 gesture x input cases + 7
  refuse/drop checks, prints ANIMCANCEL lines + bad=N.
- ALPHA 11.0.1 · CİLA (batch I polish, KAAN_REQUESTS.md "Batch I").
  (1) Pink oval = `nazar.glb`'s flat pink disc (Mesh4, 1 m wide, .04 thick) under every hidden nazar bead: `Items._no_flat`
  hides flat discs in pickup glbs; the pickup disc is now a thin torus ring kept on the ground while the item bobs.
  Day puddles (atmosphere_fx PUDDLE shader `neon` uniform) only get neon tints at night. Dev: `--meshesnear=x,z,r[,px,py]`
  (with --shot) lists low meshes near a point / under a screen pixel (+ which surfaces of big merged meshes).
  (2) `ToriiPose.weather_busy()` (fidget 4/5) -> player hides `_grip` (the weapon); fan uses her free hand; a gesture
  that comes while she's busy waits up to 6 s (`_wx_pend`). `--wxreact` shots wait for the gesture.
  (3) Okto: `collision_mask = 1 | Props.PROP_LAYER`, `_okto_walls` (wall -> slide along it on his orbit side; every .5 s
  `Enemy.okto_inside` = not Shops.body_free or a building cell with a roof over him -> Shops.reach_spot + puff; one wall
  side per wall episode, no progress 5 s -> other side, 12 s -> puff-hop 9 m from her). Before (--mobtest=old): inside
  65/75, 71/76, 8/76 samples; after 0.
  (4) Spawner `MISHKA_GAP` 240 s between Mishka gangs (`_mk_cd`, reroll without mishka). regioncheck now prints
  "REGION mishka gangs": 126 -> 22 gangs in 108 game min (rcsec 60).
  (5) Encounter `mishkalure` (street, w .3, cd 1500, lv 2): a lone Mishka (MobModels.mishka + glowing octa) waves 11-16 m
  ahead, hops away 2-3 times when she comes within 6 m, then puf (toast + teach şaka, 35% a lokum); never in missions/
  quests (`_lure_story`), gives up after 12 s ignored / 100 s / a fight. Takes nothing. Tip `mishka` got a line.
  (6) Lightning flash brighter (peak .58, whiter); `Atmosphere.flash_now()`, `--stormflash` in --shot.
  (7) hud `_grad` uses draw_primitive (no triangulation). `--mobtest` (+ `=old`): okto vs 3 buildings (inside 0, keeps
  moving, gets round), Sniff pull/push, the lure (refused in a mission, hops, no lira lost). cfplay kill assist 20 -> 12 s.
  `--npcat=NAME` (with --shot) brings a named NPC in front of her (Anderson's cup shot).
- **ALPHA 11.0 · HAVA (previous release)** (batch H: real Sacramento weather + Torii's cold/hot reactions).
  (1) `scripts/real_weather.gd` (class RealWeather, child of Atmosphere): Open-Meteo, no key, only lat 38.58 / lon
  -121.49 sent; HTTPRequest use_threads, first fetch 2 s in, then every 30 min (5 min retry when offline); cache
  `torii_weather.json` in SaveBridge.file_dir (not the save). `live()` = on (save `gRealWx`, default true, PAUSE →
  OPTIONS 🌦 REAL WEATHER, kept on New Game) + data < 3 h old. `map()`: WMO code → state clear/rain/fog + cloud/rain/
  fog strengths, storm (95-99), wind km/h, tr/en/emoji, react kind; snow + freezing rain fall back to rain. Atmosphere:
  when live it pins `state`, uses the real strengths (snapped at start), real wind, `storm` → `_lightning` (white
  CanvasLayer flash + new synth sfx `thunder`); off/stale → `_left` re-rolled, the made-up weather resumes.
  `--weather=storm` pins a storm. SkyCycle.time_of_day → `RealWeather.sky_hour(c)`: real sunrise → sky 6:00, sunset →
  19:18 (piecewise linear), only when the date matches and her computer's TZ bias = utc_offset; clock_text shows her
  real clock. HUD stats line under the clock: `hud_line()` "🌧 yağmurlu · rainy · 11°C / 52°F" (c_f() everywhere).
  (2) Torii reactions in `_react`: by apparent temp (≤3 freezing, <10 cold, ≥30 hot) else rain/fog (also from the
  made-up weather); first 3-5 min, then 8-14 min; waits while !Sehir._calm(), skips in fights/combat; bubble TR +
  (EN); `TORII_POSE.weather_gesture`: fidget 4 (fold arms + rub + shiver) / 5 (fan face), only standing still.
  Tip `realwx` (first time live), guide 🌦 Real weather. Dev: `--weathercheck=FILE` (assets/dev/weather_cases.json,
  13 canned cases + c_f + sky_hour + line checks, bad=0, quits, no network); `--weatherfile=FILE#case` plays a case
  as live; `--wxreact` reaction after 1 s. Headless / --hour / --weather / --nonet never fetch.
- **ALPHA 10.9 · CANAVAR (previous release)** (batch G mobs + skill + the spawn table).
  (1) Spawn tiers: regions.json tables are now `{normal: [], super: [], rare: []}` per day/night; `numbers.tiers`
  normal 86 / elite 10 / super 3 / rare 1. Spawner.roll throws the tier, then an equal pick among the kinds she's ready
  for; an empty tier gives its share to normal (`Spawner.shares`). elite = normal pick + gold named leader (spawner
  `_pack`; gate eleft still 28%). super = the area's miniboss (lory plaj/merkez, vergi ofis/bati, kapici orta/arka/kcad,
  okto the rest); `minis()` excluded while one is alive and during a mission step or an active quest (an okto in Old Sac slowed the arena replay). from_level lowered: mummy 4, driver/lory/vergi/kapici/okto 5,
  mishka 2 (her save is lv 5: before, 5 kinds never came). `--spawncheck` (headless, seconds): 4000 throws a region by
  day/night at lv 20 and 5, counts per kind + tier, bad on a missing kind or a tier off its share or an unequal normal.
  check_rolls (regioncheck) calls it + the HINTS check. Guide 👹 Monsters = `Spawner.guide()`; tip `tiers` on the first
  elite/mini kill. MOBS.md regenerated. Before (python sim of the old roll, lv 5): driver/kapici/lory/mummy/vergi 0%,
  jinn 2.8%; lv 15 minis 0.15-0.22%. After: all 21 kinds at lv 5, normals ~equal (e.g. ofis day zombie 1318 / imp 1309 /
  thot 1215 of 4000).
  (2) `okto` Dr. Oktagonaopus (enemy.gd NEW_STATS mini, arch okto, atk tent/grab/junk, floater; `_okto_jitter`,
  `_okto_throw`, `_tentacles` waves model meta "tents"; mob_models `okto()`), tip `okto`, items.gd extra gear + nazar,
  teaches bilim. (3) `mishka` Mishka Mushka (gang 3-4, `mishka_hide(lure)` state "hide": one shows meta "lure" (present),
  others invisible + no collision; `_mishka_pop` at 2.6 m or on a hit; `_mishka_steal` 35% of hits 3-8₺ + state "flee";
  `stolen*2` back in the purse; `_mishka_poof` 30% teleport behind her, 7 s cd), tip `mishka`, lokum drop, teaches şaka.
  (4) Sniff: skills.gd SK[2] keeps id "cocktail" (saves/hotbar unchanged), n Sniff 👃; 6 pulls (kb toward her, bosses
  skip, minis half) then a 6 m push 25 x skill_m + kb 22 + 2.5 s slow; bubble "It sniffs in here" (keep as is); tip
  `sniff`; guide Skills lists every key. sfx giggle/clank/sniff (audio.gd synth). WORDS + şaka, bilim, koklamak.
  `--mobshots=DIR` (windowed) shoots okto_idle/windup, mishka_lure/pop, sniff_pull/push.
- **ALPHA 10.8 · DÜZEN** (batch G NPCs + the 10.8 items). (1) Plaza "rugs" gone: `tz_inlay` removed from kinds/54_temiz.gd (register + mesh + spots). (2) "ne oldu":
  the POOLS 13 fill item now carries its sentence (`Could you tell me what happened? = Ne ___ anlatır mısınız?`, tr/en/why/s);
  Pekistir.ALIAS maps the old text so saved misses refresh. `Teach.accepted(q)` = every answer + the answer written out with
  the words round the blank (quiz_ui `_submit_fill` grades against it: "ne oldu" counts); `Teach.answers(q)` feeds the retry
  nudge ("more than one right answer: o… (8 letters) or o… (4 letters)"), the letters hint (both masks) and the shown
  answer; hoca `answer_of` lists all; quiz_ui `_finish` drops a why that only repeats "Turkish = English". --teachcheck
  data_check: BAD for a fill whose Turkish side is < 3 words and whose answer is a -DIK/-(y)AcAK form (needs its sentence);
  plus a grade/nudge check of the item. Sweep found only this one. (3) lessons.gd: `kills_needed()` = 5 while there are new
  lessons, `REV_KILLS` 11 after all 3; the unit scene replays at most once a day per unit (save `scd {unit: date}`, default
  {}; `scene_today/scene_seen`, part-1 lessons mark it too). (4) Mert (QGIVERS `tekrar`) at (-8.4, -17), ry -1.05, 18 m from
  HOME on open walkable non-road ground (checked); `Mert.sit_cafe()` sits him (mode sit, seat .46) on a white plastic chair
  with a round table and a tulip çay glass on a saucer (+ static body). (5) `Teach.TOPIC` / `topic(u)` / `unit_detail(u,
  replays)`; `hud.choose(..., details)` shows a hover panel beside the box (slides the box left to make room);
  Missions.replay_menu rows say "Unit N: topic"; quest log + lesson banner + revision toast show the topic. Tip `replay`
  text updated (also the guide). (6) Batch G names: Saime teyze (quests.gd `_spawn_nermin`, ids unchanged), Barmen
  Müşrefa, Aunt Remy, Driver Anderson (`Mert.coffee` cup), Little Cousins (all blonde via npc_look COUSIN hint), Dr. Ahmed
  Kaan (identity 50 now male), Bahçıvan Dızzo, Katie (people.json sc 1, adult). npc_look `LOOKS` dict overrides by name.
  `--cfplay=mert` now also shoots mert_replay_hover, mert_cafe and the batch G people.
- **ALPHA 10.7 · BULMACA (previous release)** (batch F, last item). Ten more main missions got a puzzle step
  (`tools/quests/mission_puzzles.py tools/quests/snap2.json`, rerun-safe, steps carry `"pz": true`): avo (word: Avokado var mı?,
  trap tile yok), pena (boxes, -iyor + -da), park (signs, follow Bandit: çeşmeye / bankın altında), cruze (lamps = car wash
  buttons, Kaan's past-tense text), plaj (umbrella signs, -ecek), karen (elevator signs, aradığınız kişi + ordinals),
  bazaar (stall signs, -dığı: Kaan'ın istediği / Ahmet'in sattığı), marina (pier signs, söylediği / ayırttığı + numbers),
  arena (word: Hakem beni bekletiyor!, trap tile bekliyor; placed BEFORE round 1, inside the arena it was unreachable),
  djset (lamps, causative çalıştır). 15 of 20 missions have one; cam/az/liv/kismet/gods don't. Only `mid` is saved, so a
  save made mid-mission restarts that mission at step 0 (checked: --autoplay=1 from saves with mid park / plaj / djset).
  Fix: missions.gd `_mpick_start` ran the `say` lines through Rich.to_bb (raw <b>/<i> showed in the phone box since 10.4).
  quest_play.gd bot: fights bosses too, hops to the far west when the planner has no way (arena), helps a kill step that
  stalls 20 s (archers behind the arena rail), takes photos (marina), replay limit 900 s; `--cfplay=mshots --shotdir=DIR`
  (windowed, scratch save: it jumps the story) shoots 7 of the new puzzles. loot_goblin dev_test: a goblin freed by the
  swing counts as hit (the test crashed on the freed node). NOTE: run --teachcheck WITHOUT --fixed-fps (its no-auto-advance
  check uses real-time guards; with --fixed-fps 60 it fails even on 10.6).
- **ALPHA 10.6 · PEKİŞTİR (previous release)** (batch F). New `godot/scripts/pekistir.gd` (class Pekistir) holds it all.
  (a) Old saved misses: `Pekistir.refresh_missed(save)` runs at the end of `SaveBridge.migrate()` (every load / import):
  each `missed[].q` is matched by its plain text (plus `ALIAS` for the 5 texts 10.5 renamed) against turkish.json
  (UNITS qs, POOLS, GQ) and gets today's kind/opts/a/answer/expl/words/tr/en/why/pic/split; `k` is rebuilt; `ok`/`d` kept;
  unmatched entries (city, drills) untouched. Proven in --teachcheck on a fake list and on a REAL save with an injected
  pre-10.5 `otur___` miss (answer [ardım, urdum] → [urdum]). (b) Drops: `Shops.body_free(x,g,z)` (a .8x1.3 box at body
  height, every layer but monsters, walkers ignored: props count, since she collides with props and monsters don't) and
  `Shops.reach_spot(at)` (rings out to ~8 m: walkable cell, floor within 1 m of where it fell, body free; else her own
  feet). Quest drops (`quests.gd _drop_roll`) and every `Items._street` spot (loot, scatter) use them. (c) Research leftovers:
  contrast drills `DIMIS` (-di/-miş, opens at unit 11), `CASES` (-de/-den/-e, unit 2), `PAIRS` (ı/i ü/u: LISTEN when
  `Review.can_listen()`, else read); SRS boxes `§di|miş`, `§de|den|e`, `§ı|i ü|u`; `due_q` joins `Lessons.practice_q` and
  unit revisions; `hoca_extra` adds 2 to the goblin's mini quiz after a -di/-miş/-DAn miss; bag 📚 has 🥊 buttons
  (`Pekistir.buttons`, `run`). On-time reviews: `Review.mark` now returns true for a right unhinted answer while due and
  within max(1 day, the box wait) → `Pekistir.on_time` +3 XP, save `rvot`. Diary: `DIARY` (16 lines, one per unit, unit
  grammar, reaction by Bandit/Kaan); the unit's last lesson quiz and its revision END with the tile line (`diary_add` /
  `diary_done`; no popup: a hud.choose popup broke a --cfplay puzzle); save `diary {unit: {tr, d, ok}}`; page 📔 GÜNLÜK in
  the bag (`Pekistir.page`). 31 personal sentences APPENDED to POOLS 1-16 (`tools/quests/personal_106.py`, idempotent;
  indexes stable). Tip cards `contrast`, `diary`; guide entry `Pekistir.guide()`. --teachcheck runs `Pekistir.check()`.
  Shots: `--pekshots=DIR` (windowed). quest_play's "E did nothing" line now also prints quiz/choice/hoca state.
- ALPHA 10.5.1 · MERT (batch E). (a) Quizzes never auto-advance: quiz_ui.gd `_finish()` lost
  its timer; the feedback stays until E / Enter / Space or the `nextb` "NEXT ▶ (E)" button, and only after `FB_GUARD_MS`
  (400 ms, `fb_ready()`) so the Enter that sent a typed answer can't skip it. Dev code that used to wait for the timer now
  calls `quiz._go_on()` (lessons teachtest, hoca hocashots, review test, main lessontest/autoplay). `--teachcheck` runs
  `Lessons.noadv_check()` (wrong pick, nudge, typed miss, typed right, tile build; 8.6 s waits; guard; E/Enter/Space/NEXT).
  (b) MERT replaces Öğretmen Yıldız (quests.json QGIVERS `tekrar` keeps its id; `"npc": {"hint": "MERT", "mert": true}`):
  `NpcLook.MERT` = his clothes (roll hint), `scripts/mert.gd` (class Mert, `Quests.me.mert`) = moustache, cigarette with a
  glowing tip + own smoke pool, a plain tan soft pack in the shirt pocket, a lighter in the right hand (elb_m) that flips;
  idle drag / flip / fart (green Fx puff + "Buhah! 😂" bubble, only within 18 m). New sfx `fart`, `zippo`, `buhah` (audio.gd).
  12 cinema/Tarantino/tarantula lines + `"offer"` (shown on `Missions.replay_menu(page, who, offer)`, default
  `REPLAY_WHO`/`REPLAY_OFFER`). Tip `replay` + quest log text updated. Shots: `--cfplay=mert --shotdir=DIR` (windowed).
- ALPHA 10.5 · ÖĞRET (batch D, research-based teaching). The research is in
  **`docs/TEACHING_RESEARCH.md`** (findings + citations, 14 ranked recommendations, mnemonics, 23 bugs) — read it before
  touching the lessons. Done: (a) data bugs fixed by `tools/quests/teach_fix_105.py` (idempotent; twin WORDS merged, unit 14
  oturardım/yürüken no longer accepted, unit 7 niyet, unit 11 Geldiğini = "had come", Kamerun'___, merhaba/selam, Allahım,
  O doktor, kitap+çı, unit 10 bold; later-unit items moved to the unit that teaches them, the slot keeps its index with a new
  item). `--teachcheck` now runs `Lessons.data_check()` (twin words, BAD_FORMS, apostrophe blanks, "(hint)" word not in the
  answer, earlier unit using later grammar via LATER, grading, long boxes, tiles, a trick per drill) — it flags all 17 old bugs
  on the 10.4 JSON. (b) `scripts/mnemo.gd` (class Mnemo): WORD / SUFFIX / FREE tricks; shown on the word toast, as hint rung
  "trick" (after rule), after a miss, in Hoca's lesson, and in the word book (🤪, click). `Mnemo.fresh()` hides them at box 3+.
  (c) quiz_ui.gd: `grade()` exact vs folded → "ALMOST" (counted, half XP, gave=true), Turkish-letter buttons (`trk`), one
  retry with `Teach.retry_nudge` on a wrong typed answer, production ladder `ladder()` (box 2+ → `tiles` glue order item,
  box 4+ → `hard` typed), lighter bold font (bold i kept its dot). `gave` = almost / retry / split / letters / elim → no SRS
  promotion, miss not cleared. (d) review.gd: boxes 6–7 (21 d, 60 d), `mark(key, ok, credit)`, `§pat` keys = suffix pattern
  boxes (not counted for INT). (e) lessons.gd: missed entries carry ok/d — leave after 2 right answers on 2 different days;
  cap 40 drops the closest-to-learned; `practice_q()` (due miss / due pattern / due met word / reached-unit pool) feeds the
  battle quiz (skills.gd) and the vocab quiz's 2nd question (no more random GQ from any unit). (f) teach.gd: aorist drill "R"
  (unit 7, hand table AOR), unit 13's duplicate -miş drill removed, morpheme tiles on drills. (g) hoca.gd generic path no
  longer re-asks the same question twice in a row: 2 others from the unit, then hers (hard form if any); tricks in the rule.
  Tip card + guide: `learn` (🧠 How you learn). Dev: `--learnshots=DIR`. Not done from the research yet: diary sentence per
  unit, -di/-miş and -de/-den/-e contrast games, ı/i listening pairs, XP for on-time reviews, more Torii/Bandit/Kaan example
  sentences in the pools.
- ALPHA 10.4 · GÖREV (leftovers batch C, quests). (a) A SECOND side quest per textbook unit:
  `tools/quests/unit_quests2.py tools/quests/snap2.json` writes 16 more into quests.json (ids u01_ela u02_tuna u03_huseyin
  u04_sedef u05_ipek u06_alp u07_cemil u08_kadir u09_lale u10_sinan u11_fikret u12_bora u13_dilek u14_salih u15_nazim u16_gulsum,
  givers spread round the map, not on the first set). It reads unit_quests.py's helpers; unit_quests.py now only replaces ITS
  16 (it used to wipe every "u" quest). DON'T rerun unit_quests.py without its snaps: the live first set has in-game snapped points.
  (b) Two new pick looks (quests.gd): `word` (word tiles, touched in Turkish order; the quest line shows the sentence building:
  "Bugün berberde ___ ___"; optional `mean`) and `door` (two-sided front doors with house numbers; `found`). Tip cards "word"/"door"
  (Quests.TIPS, shown via Shops.tip), guide lines in menus.gd "Unit quests". The pick code is static now (make_spots, spot_near,
  pick_apply, pick_line, pick_prompt) so missions.gd runs the same puzzle: new mission step `{"t": "pick", "pz": true, ...}` with
  state `Missions.pz`, E handled in Missions._unhandled_input, prompt in Missions.prompt. (c) `tools/quests/mission_puzzles.py
  tools/quests/snap2.json` inserts one into simit (word: Bu simit taze mi?), doner (menu signs), totes (word: Kapıyı açar mısınız,
  lütfen?), anne (doors 12 then 42, -den/-e), bday (word: Doğum günün kutlu olsun!). Saves only keep `mid`, so a save made
  mid-mission restarts that mission at step 0 as always (checked with --autoplay=1 from saves with mid simit / anne / bday).
  "pick" is in spawner BUSY_STEPS + encounters' busy list, autoplay solves it, city_map keeps puzzle spots clear of props.
  (d) --cfplay plays `m_<id>` (that mission as a replay, the bot solves its puzzle) and all of them by default; --cfplay=spots also
  checks the missions' puzzle points and pickups. It found bday's Turkish coffee INSIDE the cafe wall (20,26): moved to (20,32);
  bday's flowers moved to -21.5,60.3 (one could land in a blocked spot). Dilek's dog is Boncuk (Fatma's cat is Pamuk).
- ALPHA 10.3 · TEMİZ (leftovers batch C) (leftovers batch C). (a) Fullscreen: `--wincheck=PATH` (menus.gd) runs a real window
  like her double-click and prints the mode / size / picture brightness, saves a shot and quits. On Kaan's Mac the mode said
  FULLSCREEN but the window stayed 1152x720 when launched in the background (the screen was locked, the app never got focus:
  macOS ignores the native full-screen switch then). menus.gd now brings the window forward first and, on the first
  APPLICATION_FOCUS_IN with a small "fullscreen" window, redoes the switch once. Not seen on an unlocked screen yet: check by hand.
  (b) --cfplay: bot bugs AND one game bug. Game: a drop step's item used a ground ray that hit monsters (the dying one / a
  neighbour), so the glass hung in the air out of reach and the quest could not finish -> the ray now skips `Enemy.LAYER`;
  pickups (shops.gd) are taken by flat reach + height window instead of a 3D sphere. Bot: collect steps stopped 2 m off and
  pressed E (pickups need walking onto) -> walks to 1.2 m; `_drop` spun forever without a frame when go_to returned at once
  (100% CPU, no output = the "hang") -> always a frame; the replay loop too; a 15 game-minute cap per quest. The real freeze
  (found with `kill -SEGV <pid>`: Godot's crash handler prints the GDScript backtrace of a frozen run - handy!) was the bot's
  end-of-drop count looping a Dictionary keyed by freed monsters -> keyed by instance id now. Also: the escort loop handles
  open cards (a kill quiz froze Leo: quests.gd only ticks with no overlay), the giver start loop calls quiet(), path search
  takes a `cap` (3000 in fights) and never repeats a failed search inside one go_to, a cell she keeps walking into is shut for
  the rest of that quest (`_blocked`: Yeşiltepe fence panels on the slope leave a gap the planner's rays slip under).
  Game side too: lessons.gd `_vocab_q` picked wrong answers "at random until 3 different" (could never end with too few
  different words) -> shuffled distinct list. Full run: see Log.
  (c) streetwalk overlap: the 190 "(0,0,0)" pairs were REAL: people.json puts all 20 ped walkers at (0,0,0) and they only move
  within 90 m of her -> npc.gd starts them on their loop (terrain height). The 2 FLOATs were really Selin / Can buried 4 m inside
  the Yeşiltepe hill (giver y 0.05; the floor ray started under the hill) -> y from the ground (quests.gd stores it for the body).
  u06_selin's puzzle boxes (and unit-quest pickups / drop-wave spawns) used `ground_y(x, z, 3.0)`: in Yeşiltepe the ray started
  INSIDE the hill and the boxes sat 5 m under it (quest unsolvable) -> rays now start 3 m over `CityMap.terrain_y`.
  canopy_light skips the Victorian extra lots. Checker: hidden parents skipped (`is_visible_in_tree`), tiny boxes no longer turn
  inside out (1109 engine errors a run), a "SUNK under the hill" test for suburbs/hills, a SUNK whose floor is at its own top is
  not reported, pickup/pickup allowed, the same mesh twice in one place is a note (one at (-47.9, 31.1), maker not found).
  (d) `kinds/54_temiz.gd` (CITY_KIT §15). Perftour now moves a spot that is inside something (1.6 m sphere, props too) and prints it.
- ALPHA 10.2 · ŞEHİR (Kaan's round 5: city visuals). Day + night tour of 14 districts; the worst-looking
  place by far was Yeşiltepe (the suburb, z > 210): three dark streets, one house every 38 m, nothing else. New kind
  `scripts/kinds/53_yesiltepe.gd` (listed right after 40_shops in `Props.KINDS`, so cottages get first pick): yt_cottage (15 pastel
  cottages half way between 7.2's houses, `block` because stands_ok's imaginary suburb crossings refused them, only where
  is_clear / not a walker loop), yt_fence (picket panels round every garden, gate = middle front panel, row z=232 open at the back:
  Coast/Horizon stands there), yt_mailbox, yt_tree (street trees + a cypress avenue on the road through), yt_dash (centre lines),
  yt_flowers. street_walk ALLOW: fence corners, posts/footing in the slope (chunk_-1_-5 Material_1894).
  Perf A/B same session (kind on vs off, day / night): suburb spots 85/86 vs 82/84, 84/84 vs 88/84, 96/94 vs 102/99 fps; draws +0..30,
  prims +8..25 k; downtown unchanged. roadcheck bad=0, boot close/reload clean. `--streetwalk=overlap` reports bad=194 with AND without
  the new kind (pre-existing: "node(2/3 meshes) at (0,0,0)" pairs, 2 FLOATs at (14,262) / (-6,258), canopy_light vs vic_apt) — not fixed yet.
- ALPHA 10.1 · DENGE (Kaan's round 4: scaling). All level curves live in `scripts/balance.gd` (class Balance):
  monster HP `mob_hpm(M) = 1 + .11(M-1) + .0025*min(M-1,40)^2`, damage `mob_dmm(M) = 1 + .08(M-1) + .002*min(M-1,40)^2` (enemy.gd setup uses them),
  kill XP x `mob_xpm = 1 + .04(M-1)`, lira purse x `lira_m = 1 + .02(M-1)`, flat skills (dance, Bandit bite, cocktail, bass) x `skill_m(L) = 1 + .025(L-1)`.
  Her own curves (Stats, +12 mh/level in SaveBridge.gain_xp, items _stat_roll) are unchanged, so saves need no migration. `--balcheck` prints
  BEFORE/AFTER rows (mob HP, hits to kill, ttk, hits to die, dance blast % of a mob, kills/level, minutes/level, XP/min) for levels 1-45 in
  zones 0/1/3 plus replay and elite rows, for a typical build per level (Balance._build), and `BALCHECK bad=N` (plain mob at her level must be
  2-4 hits, 8-20 hits to die, dance >= 30%). The moblv guide/tip text mentions it.
- ALPHA 10.0 · TEKRAR (Kaan's round 3: replays, unit side quests, mission quality).
  (1) **Replays** (missions.gd bottom: `rp`, `replay_menu`, `start_replay`, `_rp_back`, `_replay_done`, `replay_quiz`, `_tough`, `RP_SKIP`):
  Öğretmen Yıldız (quests.json QGIVERS `tekrar`, `"replay": true`, by HOME at about (-17, -13); Quests.try_interact/prompt special-case her) and
  a 🔁 button in the J log. Replays never touch next / mid / unit; the story's step restarts after (`rp` = {i, idx, step}); kill counts x1.5,
  monsters x1.5 HP x1.25 dmg, 30% elite, deliver clock x.75, deliver bonus effects skipped. Pays 40% XP + 30+8*unit lira, then a 6-question quiz
  (missed entries of that unit first: `_on_answer` now saves `u` in missed entries; a Teach drill; POOLS[u]). Save field `rp` = {mission id: count}
  (missing = {}). No flights / gods (cam az liv gods kismet).
  (2) **16 unit quests** (`tools/quests/unit_quests.py` writes quests.json ids `u01_hasan`..`u16_murat`, field `u`; `tools/quests/snap.json` moves
  points onto open ground, made from `--cfplay=spots`). New step kinds in quests.gd: `drop` (spawn waves round x/z, chance `p`, `pity` = empty kills
  in a row before a sure drop, `emo` / `word`), `pick` (look lamp / sign / box / hidden, `spots` [x,z,label,col], `order`, `clue`/`clues`, `en`/`ens`;
  E at a spot = `_pick_spot`; lamps reset on a miss; English after 2 misses). Reward `teach` takes [tr, en, emoji] for words not in WORDS.
  Tips `drop` / `pick` (Quests.TIPS) + `replay` (godot.json tips); guide sections `uquests`, `replay` (menus.gd).
  (3) `tools/quests/mission_twists.py`: a Turkish choice step (`"q10": true`) in avo, pena, park, plaj, djset (rerun it after convert_missions.py).
  (4) quest_play.gd: `--cfplay=units` (all 16 + `replay`), `--cfplay=spots`, `--cfplay=shots --shotdir=DIR` (windowed); fixes: a vocab quiz left
  open after a quest ate every E (quiet() now ends it), off_ship() before walking ashore from the party ship, attack presses get a release frame.
  Left for later: a second quest per unit; puzzle steps inside the main missions themselves.
- **ALPHA 9.9 · DANS is the newest release** (Kaan: "celebrating seems off, idle / jump etc. should be better"). Player tracks `_dance_len` /
  `_dance_age` (from the moment `dance_t` goes > 0); `cheering()` = a dance that started 1.2-6 s long (kills 1.6, quests/tarih 2.0, tavla 2.4, level-up
  5.2): `ToriiPose.cheer(age, rest, moving, dt, t)` plays instead of `dance()` (crouch, hop with V arms, soft land, two fist pumps; level-up goes on to
  the dance after `CHEER_T` + .25). Short cheers (<= 3 s) end on attack / jump / roll / block. `cheer_age()` drives `Bandit._cheer` (hops, tail).
  ToriiPose: `_air_arms` (the jump/fall clips held a T: arms in, up, loose), landing depth `_hard` .38 hop / .6 / .95 drop with a shorter hold, `_dip`
  = landing hip dip while moving, `_breathe` (chest, shoulders, weight shift, head look) on idle; `_body_y` helper. Dev: `--dansshots=DIR
  [--dansonly=cheer,jump,...]` (windowed, dev_dans.gd) = front + side strips of cheer, levelup, idle, jump, fall, startstop, runjump, dance.
  Not done: run start/stop transitions and the ledge/roll poses were left as they were (they looked fine in the strips).
- **ALPHA 9.8.1 · YAMA** (Kaan's batch B fixes, KAAN_REQUESTS.md). (1) GÖKDELEN: Trader Joe's lifted 7.2 block (`Bulvar.TJ`)
  shared the tower's walls (x -109/-91, z 14.7) and its brick flickered through the glass; TJ is now Rect2(-108.8, 15.0, 17.6, 7.0), scaled in x and z
  inside the tower, only its front (z 22) shows. Views `--cfbul=DIR --bulviews=gok,gok2,gok3,gok4`. (2) **Ağaç Ev Kafe** (`Sacramento._treecafe`, consts
  TREE / DECK / DY / STAIR / KIOSK / CAFE_SPOT / COFFEE_P): lawn south of the car park behind the Ziggurat (x -337..-320.5, z -30..-9): big tree, deck at
  3.6 m with rail colliders, stair ramp on the street side, tables, rail bulbs + lanterns (m_lit) + one OmniLight by `_glow_tick`, kiosk facing the street,
  barista Npc, minimap dot (group minimap). E at CAFE_SPOT = `hud.choose` with the right order (ORDERS rotate) + 2 of WRONG; right = 40₺ → `kahve` in the
  bag (FOOD kahve: heal .1 + caffeine). Tip `treecafe` (Shops.tip), guide entry "Tree House Cafe", Sehir spots kafe + agac. Views `--cfsac=DIR
  --sacviews=cafe,cafe_night,cafe_deck,cafe_counter` (the run ends by ordering a coffee: SAC cafe lines + sac_order/sac_bought.png). (3) QuizUI "Hazır mısın?"
  card on every `run()` (rbox/rbtn, `_gate`), E/Enter/Space/READY, answers ignored for GUARD_MS 600 after the card or a question opens; dev runs skip
  the card unless `--quizgate` (`--fsdemo=DIR --continue --quizgate` shoots quiz + quiz_ready). (4) Fullscreen key X → F11 (menus.gd); save field `gWin`
  (default 1): the game starts in borderless fullscreen (`Menus._apply_window`, not in headless or dev runs), F11 / the button saves the choice.
- **ALPHA 9.8 · DERS** (round 1 of Kaan's lessons + weapons request). Lessons: every turkish.json question (UNITS qs, POOLS, GQ)
  now carries `tr` / `en` (Turkish line + its English), `y` (why), `p` (emoji picture), `s` (split `gel·iyor·um`); `Lessons.convert_q` / `gq_of` map them
  to `tr / en / why / pic / split`. `Teach.tr_en(q)` works the English out for any quiz item (never returns the Turkish twice), `why_of`, `nudge` (rule with
  the answer masked), `pic_of`, `split_of` (auto for `stem___` blanks), `colour_split`, `letters`. Quiz UI: 💡 hint LADDER on H / the button (free,
  repeatable): rule → "Want a picture hint?" (yes = H, `hskip` = no picture) → coloured split with ending meanings → letters (fill/order) or wrong answers
  removed (mc); `QuizUI.xp_for(hints)` = 15 − 2 per hint, min 6 (passed as `q.hints` to Lessons). After every answer: English + why; E/Enter/Space = next.
  Tip `hints` (godot.json tips) + guide entry "Quiz hints". Bug fixed: hoca.gd `plan_for` fallback used the Turkish answer as the English (ÖRNEKLER showed
  "Biraz indirim yapar mısınız" twice). `--teachcheck` now sweeps 1175 items (lesson qs, GQ, scenes, WORDS, city examples) for missing / Turkish English
  and missing why (bad=0). `--hintshots=DIR` (windowed) = ladder, why, goblin examples, Zeynep's weapons.
  Weapons: `Arsenal._director` drops one 30-90 m from her anywhere in the city every 40-70 s (was: anywhere in the 2018 box, 30 m+, never despawned, so 7
  far drops blocked all new ones); drops 5 min old and 150 m+ away fade. Wear 0.4 per landing hit (was 1; `Arsenal.WEAR`, dur may be a float in the save).
  Kill drops `Items.weapon_drop_chance`: boss 100%, elite 12.5%, others 1.67% (was: mini-bosses only). Kuyumcu Zeynep sells 3 weapons (`Shops.wstock`,
  prices by rarity, owned = repair at 40%). `--weaponcheck`: within 100 m in 20 min per region old 0-3 (14 total) → new 20-24 (330 total); 600 kills old 15 → new ~29.
  Next rounds (Kaan's list): Torii's animations (celebrate, idle, jump), city visuals, mission quality, replay missions with harder difficulty tied to the
  book units, side missions with WoW-style puzzles / drop collection, scaling of monsters vs her skills.
- **ALPHA 9.7.1 · CİLA** (fixes only). Faces: `npc_look.gdshader` keeps the atlas's darkest skin texels (eyes, brows) as deep brown, so
  plain-colour NpcLook people show a face from the front; `NpcLook._head` adds a mouth line flat on the face (`K.z_mouth` = face surface from the head verts).
  Check: `--faceshots=DIR --facegrid [--carviews=k,night,pazar,tram]` (windowed: both bases x 8 looks, front / 3/4 / sides, then ship flag + K Caddesi shots).
  Regions: suburbs `per` 2 camps .3/.35, west bank `per` 2 camps .45/.55 (regioncheck within 40 m: suburbs 1.1-1.5, west bank 1.6-1.8, bad=0 twice).
  `Enemy`: falls 18 m under its last floor (gap in the hills) = back home. Bustle sidewalk groups walk round scooters / bike racks (`Vehicles.kerb_things`,
  bustle `_by_kerbed`); `--streetwalk` overlap now also checks every parked vehicle against walker lines (PARKED). Thief goblin: `_gob_free` takes no
  ledge over .5 m. **`--cfplay[=ids]`** (scripts/quest_play.gd, headless `--fixed-fps 60`): plays the 9.4 + 9.7 side quests and the thief goblin with
  pressed keys along an A* path (rays + her box; ship decks by their stairs), prints PLAY lines (time, allowed, metres, stuck spots).
- **ALPHA 9.7 · ÇARŞI** (on `build/next` = `main`): `scripts/carsi.gd` (class Carsi) = the new quarter north of the old grid (blocks on z -220,
  street z -240, the walking + tram street K Caddesi on z -200): arena, cathedral, market, cinema, murals, river garden, a tram with three stops she can ride.
  `CityMap` grew with it (`PZ`, `ROAD_Z`, `GRID_Z0` -244.5; block ids shifted by the new row). Region `kcad`. Plaques have sets (`"set": 2` = its own reward). Quest step `tram`,
  `npc` on a choice step, escort `mk: "leo"`. **`--streetwalk[=foot,bike,overlap]`** (headless, `--fixed-fps 60`, about 1 min) walks and rides the whole city and finds things in
  each other, floating or sunk: want bad=0, run it with `--roadcheck` after any city work. `--nospawn` = a calm city to walk in. Player: `_unjam` (pavement seams froze her).
  FPS in the new quarter was 0-16% lower than without it before the last draw-distance cuts; not re-measured since (`--perftour`, `--nocarsi` = baseline).
- **ALPHA 9.6 · BULVAR**: `scripts/bulvar.gd` (class Bulvar) = Capitol Mall as two roadways with
  lawns (|z| 9.6 kerb to kerb, x -164..-80), big trees, 10 towers (`TOWERS`), all cuts in city.glb for it (`jobs` / `done`), car loops (`LOOPS`). The Capitol stands on
  z 0 at the mall's end (x -75..-44, two old blocks in one), facing the bridge; its old block is the book garden. Layout table, free lots: CITY_KIT.md section 13.
  `--roadcheck` also checks buildings / landmarks / trees / lamps against each other and the streets, and floods the city from her spawn to see that every mission, quest and
  hotspot spot can be reached. `CityMap.free_spot` puts an old checkpoint on free ground. Dev: `--cfbul=DIR [--bulviews=photo,street]`. Next: more downtown, walk the whole city, lore.
- **ALPHA 9.5 · BÖLGE** (on `build/next` = `main`): monsters live in regions (`assets/mobs/regions.json`, Kaan's table:
  `godot/MOBS.md`). `spawner.gd` = camps (packs of 1-3, stay home, leash, respawn 3-5 min), the attack budget (`Spawner.slot()`; street ones ask,
  mission / hunt ones don't), and the surge clock (`hush()` / `surge_over()` / `after_event()`, shared with encounters.gd: its portal / nightboss have
  weight 0 and only start from there). Street jobs that count a kind: `_want_tick`. Gossip: `Review.HINTS`. Dev: `--regioncheck` (with `--fixed-fps 10`
  before `--`), want bad=0. Next: downtown round the mall gets rebuilt: move the regions' `shapes` / `at` with it.
- **ALPHA 9.4.3 · DÜZEN** (on `build/next` = `main`): reading cards are timed again and E reads them when no E prompt is up (rule in `hud.gd` at `read_push`; save key `gRead` 1 SLOW default / 2 NORMAL / 3 MANUAL, old 0 = SLOW), NPC heads repainted by place (`tools/npc_faces/clean_heads.py`), solid props never on a street (`Props.stands_ok`, `"solid"` / `"road"` keys), Antalya flag (`Kongre.antalya_img`). Tests: `--roadcheck` (headless, `ROADCHECK n= bad=`, must be bad=0), `--faceshots=DIR` (`=cards` headless).
- ALPHA 9.4.2 · CUP: falling into water no longer pins her there (`player.gd` `_stay_on_land` / `_splash_out`: back to where she last stood, else the nearest bank). Test: `--cfwater`.
- **ALPHA 9.4.1 · MANZARA** (on `build/next` = `main`): two 7.2 blocks by the bridge, (-188, 12) and (-172, 12), are cut (`Kongre.GONE`), a low lawn stands there (`Kongre.VIEW`), so the Capitol dome shows from Tower Bridge.
- **ALPHA 9.4 · TARİH is on `build/next` = `main`** (published as a release). Lore + quests for the Sacramento places: 13 history
  plaques (`scripts/tarih.gd`, `assets/side/tarih.json`, save field `tarih`, TARİH page inside the word book tab, reward for all)
  and five one-part side quests in `assets/side/quests.json` (Kaan's lunch, the ghost's gold pan, party on the ship, squirrel
  photos, Deren's homework). Details + step kinds: CITY_KIT.md section 13. The talk box now grows upwards when a line is long.
  Dev: `--tarihcheck`, `--tarihshots=DIR`. This was the last part of the Sacramento run.
- **ALPHA 9.3 · ESKİ ŞEHİR is on `build/next` = `main`** (published as a release). `scripts/eski_sehir.gd` (class EskiSehir): Old
  Sacramento on the downtown bank just north of Tower Bridge (four gold-rush shops with two fronts each, alley, steam engine, railroad
  museum, water tower, promenade, horses, saz player, strollers) and the riverboat TORİİ SULTAN, walkable up to the 4th deck.
  Spots for quests: `EskiSehir.SPOTS`, CITY_KIT.md section 13. Words şekerci / şapkacı / fotoğrafçı / gemi / güverte / kaptan / tren / at /
  fıçı. Dev: `--cfold=DIR`, `--cfoldwalk`, `--noold`. Next: lore + quests (Sacramento history, Kaan at the Ziggurat).
- **ALPHA 9.2 · KONGRE is on `build/next` = `main`** (published as a release). `scripts/kongre.gd` (class Kongre): the new State
  Capitol on the old one's spot (front north, over the green, to the mall), Capitol Park on three blocks (green, building,
  rose garden), named trees (OKU signs), 8 squirrels, Capitol Mall's median + trees. Layout + spots: CITY_KIT.md section 13.
  Words kongre / kubbe / sütun / sincap / sedir / manolya / sekoya / akçaağaç. Dev: `--cfkon=DIR`, `--nokon`. Next: Old Sacramento + ship, lore.
- **ALPHA 9.1 · ZİGGURAT is on `build/next` = `main`** (published as a release). First part of the Sacramento run (layout
  for the next parts: CITY_KIT.md section 13). `scripts/sacramento.gd`: Ziggurat + CalSTRS on the west bank north of the
  bridge, street, car park, square, river walk, Kaan's office door (E = silly phone line), words ofis / iş / bina. Two 7.2
  West Bank blocks cut, nazar 44 moved to (-239, -70). Dev: `--cfsac=DIR`, `--nosac`. Next: Capitol + park, Old Sacramento + ship.
- **ALPHA 9.0 · HAREKET is on `build/next` = `main`** (published as a release). Stage 4 animations. Motion clips =
  Quaternius Universal Animation Library 1 + 2 Standard (CC0; sources in `assets/models/packs/quaternius_ual/`, not in git,
  see PACKS.md) baked by `tools/anim/bake_ual.py` into `godot/assets/anim/ual.json` (41 clips, 15 poses/s, 167 KB, body-part
  turns away from a T-pose; right-handed strikes mirrored because her weapon arm is +x). `scripts/anim_lib.gd` (AnimLib)
  fits a clip to a rig once (torii / npc_male / npc_female; monsters on those bases too) and caches it. No AnimationTree:
  `ToriiPose` plays them: `base(name, sec, dt, fade)` = body layer with a stepped cross-fade, `clip(name, sec, upper)` = on
  top with `w`; all old helpers (arm, head, body...) still layer over it. update() -> `_move` (jog / sprint matched to ground
  speed, strafe twist, backwards, jump / fall / land, idle fidgets via `fidget_ok`), combo / heavy / block / flinch / cast /
  roll / dance have clip versions; kicks, ledge, bike IK, tumble stay coded. Weapon grip = `weapon_q()` on player `_grip`.
  Rigs got 3 bones (`pel`, `ft_m`, `ft_p`; `tools/anim/rig_extra.py`, run it again after re-exporting a glb, else the
  coded poses come back). NPCs (`Npc._steps/_clip_idle/_sit`) are `lazy`. Enemy `_clip_pose` + `ATK_CLIP`; all monsters
  step at 15/s. Bandit: trot, gallop, sit, sniff. Dev: `--animshots=DIR` (film strips in game), `--noclips` (coded poses),
  `tools/anim/strip.gd` (strips without the game). FPS at the spawn: 184-194 with clips, 150-168 without.
- **ALPHA 8.12.1 · HIRSIZ** (small update from main, merged into 9.0): thief goblins, `scripts/loot_goblin.gd` +
  encounters.gd (steal a little lira, run; catch = all back + bonus). Dev: `--encounter=goblin`, `--goblintest`, `--gobshots=DIR`.
- **ALPHA 8.12 · SANAT is on `build/next` = `main`** (published as a release). Mood + art. Grit: `kinds/46_grit.gd`
  (grit_ground corners/kerbs, grit_wall torn posters + readable Sehir tags + stickers, grit_pole; `weight()` = 1.5 Old
  Soul, 1 downtown, .4 Midtown). sky.gd: `dusk` 0..1 (17:18-20:18) = dome bands on the sun's side, warm sun, violet
  ambient, thinner fog; windows / halos / `Kit.dusk_glow` wake from 17:36 (Bus "night" timing unchanged). Painted clouds
  live in the dome shader (`cloud_n` tiling map from `_cloud_noise`, 3 tones tinted per hour, cover follows wx_grey);
  the old billboard puffs are gone. 📼 FILM in the PS1 pass (grain, vignette, 22-step banding; save `gFilm`, default on,
  PAUSE settings). FPS same as 8.11 at the spawn and Midtown.
- **ALPHA 8.11 · HOCA is on `build/next` = `main`** (published as a release). The goblin teacher: `scripts/hoca.gd`
  (HocaGoblin) — after any wrong quiz/review/lesson answer, once calm, a corner card (code-drawn goblin: glasses, tweed,
  cigarette + plain red/white pack, smoke) asks "Bunu biraz daha öğrenmek ister misin?" EVET [Y]/HAYIR [N]/click. EVET =
  mini lesson on the missed point + 3-4 item mini quiz (misses re-queued) → "Aferin!" +40 XP; HAYIR = shrug + drag; two
  no's → 300 s quiet. Never in a fight. Teach.drill_of / drill_entry, drill items carry pat/stem. TURKCE.md "The goblin
  teacher". Dev: `--hocashots=DIR`.
- **ALPHA 8.10 · KEKO is on `build/next` = `main`** (published as a release). New mob "keko" (enemy.gd NEW_STATS/KIND,
  arch skirm, atk jab + new "whip" (tespih backhand), gait "keko" swagger). Body: MobModels.keko() = npc male base,
  `keko_dress(model, seed)` runs after it's in the tree (NpcLook.dress flat colours: mid-tone navy/black suit, 3 white
  stripes per limb via `_stripes`, zip, white sneakers, stubble cap + shaved lines, unibrow, "tespih" node spun in
  Enemy._process, "cay" glass shown only while squatting). States: "squat" (crew of 2-3, meta "crew", Spawner.keko_crew;
  pool when L>=2 and night or SkyCycle hour >= 17.5; encounters at night) -> she comes within 17 m -> notice -> "block"
  (walks in front of her, Sehir lines.keko trash talk via Audio.mob_talk, gruff VOICE) -> chase. First hit: crew joins,
  45% a friend runs in (lines.keko_call). Kill teaches keko/tespih; 35% çay drop. 5 new sehir words (keko, tespih, kurus,
  hayirdir, oglum). Dev: `--kekoshots=DIR [--at=x,z,yaw]` (squat dusk, close, stand, talk, fight).
- **ALPHA 8.9 · TAMİR is on `build/next` = `main`** (published as a release). Small bug sweep: bike bar moved back/up
  (`BikeLook.GRIP` (.30, 1.46, .36), `BikeLook.fix_bars` called on every bike.glb instance in main + quests; adds head tube,
  stem, fork; `ToriiPose.BK_GRIP` reads it; BIKECLOSE now prints her lean: 20-24°, hands 0.000); atmosphere_fx motes are
  round warm specks (puff tex, .04) and the litter's white paper square is a yellow leaf; E small talk only with Npc that
  have meta "ambient" (unnamed spawner people, npc.gd); word book (Review.met_words(true)) lists every saved word, incl.
  ones outside WORDS (Sehir.by_tr or "…"), so it matches the HUD WORDS count; encounters busy in mission "kill" steps.
  NIGHT_FOG_D left at .016 (night shot: no far pop-in).
- **ALPHA 8.8 · KÖPRÜ is on `build/next` = `main`** (published as a release). Tower Bridge = Sacramento's (city_fix.gd
  sec. 3 `_bridge_jobs` / `_bridge_done`): every 7.2 part above the road is cut (Material_1032/1033/1034/1054/1055 in
  x -251..-177, Material_10 windows) and rebuilt in code with LowPoly + Kit tiles (`br_x`, `br_rail` alpha-cut lattice,
  Kit "cut"/"solid"/"night"): gold lattice towers at x -228 / -200 (legs z ±7, portal truss, machinery house + stepped
  tops, lit slits), lift span truss (y 3.55..9.6) on cables, counterweights, railings z ±5.62 with box colliders along
  deck + ramps, sidewalks, 10 lamp posts; gold copies of the Kit mats glow .22 at night (Bus "night"). Road deck,
  CityMap.BRIDGE and heights untouched. Dev: `--cfbridge=DIR` (game view, riverbank day/dusk/night, aerial, deck).
- **ALPHA 8.7 · ÖĞRETMEN is on `build/next` = `main`** (published as a release). Teaching overhaul (TURKCE.md "Teaching
  methods (8.7)"): new `scripts/teach.gd` (class Teach: suffix drills per unit with vowel harmony in code, why-feedback,
  unit scenes from `assets/lessons/dialogues.json`, tile build / typed recall items, per-unit mastery save `um`
  default {}); quiz_ui: `show_dialogue`, decoy tiles (`extra`), 3-in-a-row → `hard` twin, 2 misses → free hint,
  `say_after`, no red flash; lessons: no HP penalty ever, session = 5 own + 2 drills + build + 2 interleaved (due SRS
  words / earlier units); word book shows mastery. Dev: `--teachcheck`, `--totitle --teachtest=DIR`.
- **ALPHA 8.6 · GÖZLÜK is on `build/next` = `main`** (published as a release). Torii's G sunglasses default to black
  Ray-Ban Wayfarers (gear_look.gd `_wayfarer` / `_prism`; also for the aviator item; cat-eye / visor / round items
  unchanged; dev `--gearshots=DIR --gearshades` = four close-ups). Weapons wear ONLY on a landed monster hit
  (combat `_strike` first contact of a move, Arsenal `shot_landed` once per shot via cfg `wid`/`shot`, shock only if it
  zapped something). New `scripts/friendly_hit.gd` (class FriendlyHit): group "friendly" = every Npc, Npc.critter
  animals, Bandit (skipped while he fights, `Bandit.busy()`); melee/shots on them = no damage, flinch (`Npc.bonk`
  tilts the model), pitched yelp, Sehir `lines.ouch` bubble, walkers `hurry_t` + `lines.ouch_grumble`. Imps:
  `Enemy._imp_quip` (cd 10-20 s; on hit, dodged/blocked, whiff, rare in chase) -> `lines.imp` + `Audio.squeak`
  (chipmunk babble + high fast TTS). Dev: `--bonktest [--bonkshot=PNG]`. Also ships the 1aba5ed face-texture fix.
- **ALPHA 8.5 · RUH (the soul) is finished on `build/8.5`** (since merged into main and published). Version bumped (godot.json
  ver + patch notes, menus.gd fallback, export_presets 8.5). Four parts: coast/horizon (kinds/55_coast.gd, CITY_KIT sec. 12),
  bike riding IK (torii_pose.gd), encounters (encounters.gd), Turkish review/SRS (review.gd, TURKCE.md). CityFix now cuts the
  7.2 far-shore treeline billboards (Material_2445, outside the island; kept with `--nocoast`). Shots: tools/shots/85_*.png.
- **8.5 turkish (build/8.5):** `godot/scripts/review.gd` (class Review, child of main after Sehir): Leitner boxes in
  save `srs` {tr: [box, due]} (+ `srsi`, `rvset` 0/1/2 default 1, `wotd`; all defaulted), a one-question review at calm
  moments (meaning / saying / 🔊 listening with quiz_ui's AGAIN button), E small talk with ordinary passers-by
  (last in main._interact), word of the day on the title, unit tips, 📚 SÖZLÜK bag tab (items.json INVTABS "words"),
  soft gold labels on signs she can read (sehir.gd `_show_known`), PAUSE → 🔁 WORD REVIEW. Any vocab answer moves
  the box (`q.srs` in lessons._on_answer); a review never costs HP. Plan + rules: godot/TURKCE.md "Teaching
  methods". Dev: `--totitle --reviewtest=DIR`. No new key.
- **8.5 encounters (build/8.5):** `godot/scripts/encounters.gd` (class Encounters, child of main, E via main._interact,
  prompt via Menus.PROMPTERS). A director picks ONE event near her every so often (hours, area: Midtown/downtown more,
  per-event cooldowns, a gap after each; not in fights/dialogs/cutscenes or boss/zone/deliver/choice mission steps; no
  street/quest events while a side quest runs). 14 events: pickpocket, oranges, wedding, musician, tourist, mini quests
  cat/simit/bags (gold !, nothing saved), portal ambush, night prowler (Spawner minis), ufo (3 am), dancer, ghostbus
  (midnight), catparl. New sehir words: dugun, nerede, uzayli. Dev: `--encounter=id[,id..]` (+`--hour`, `--at`),
  `--encshot=PATH --encwait=S [--encask]`, `--enctest` (headless, every event). Shots: tools/shots/85_enc_*.png.
- **ALPHA 8.4 · MAHALLE stage 1 (Midtown) is on `build/8.4`** (since merged into main and published). Midtown =
  `godot/scripts/midtown.gd` (x -44.5..84.5, z 35.5..155.5; tunnels z=80 / z=120 / x=40; house lots) + CITY_KIT.md
  section 11. New kinds: 41_victorian, 42_brick, 52_midtown_trees, 62_bustle (life/bustle.gd). Version bumped (godot.json
  ver + patch notes, menus.gd fallback, export_presets 8.4). Shots: tools/shots/84_*.png.
- **ALPHA 8.3 · CANLI ŞEHİR (the living city) is integrated on `build/8.3`** (since merged into main and published). Everything from
  rounds 1 + 2 is merged: surfaces, furniture, signs, dressing, nature, vehicles, life, atmosphere.
- **City kit rules (read `godot/CITY_KIT.md` before touching props):** one file per builder in `scripts/kinds/NN_name.gd`
  plus ONE line in `Props.KINDS` (props.gd); the list order = who gets a spot first (far kinds are planned first anyway).
  Placement only through `CityMap` (slots, keep-clear of every gameplay spot, `CityMap.roll` = same city every launch,
  never randf). Meshes through `Kit` (one shared atlas, tile names prefixed per builder, PS1 mesh builder, text signs),
  pack models copied to `godot/assets/props/<pack>/` (never add `assets/models/packs/` to git). Static kinds are batched
  per cell/band; budget per builder at the spawn: +4 draw calls, +8 k triangles, plan <= 0.5 ms per cell. Read lamp
  posts through CityMap / CityFix.lamp_posts, never raw city_data.json. Dev: `--props=off|id,id`, `--propsinfo`,
  `--aerial`, `--citymap`, `--kitcam`, `--near`, and (8.3 integration) `--shot=P --clear --perftour=x,z,yaw;... --tourhours=13,22`
  (one windowed run: fps / draws / prims + a picture per spot and hour).
- **Turkish layer rules (read `godot/TURKCE.md`):** every Turkish string the city shows comes from `Sehir`
  (assets/lessons/sehir.json: shop_name, sign, street_at, stop, line, graffiti); `Sehir.upper()`, never to_upper on
  Turkish; readable signs register `Sehir.spot(...)` (E · OKU), things she meets use `Sehir.spot(..., "meet")` /
  `Sehir.teach`. New words follow TURKCE.md and `--sehircheck` must print bad=0.
- **Shared hooks added in 8.3:** `Atmosphere.raining() / foggy() / wetness() / neon(mat)`, Bus "weather"; sky.gd `wx_*`
  (all 0 without Atmosphere); `LifeHub.paired()` reads Props._cells plans (rename-sensitive); 10_vehicles takes 4 of
  WorldLife's 6 cars; facade windows follow `SkyCycle.neon`.

- **ONE version = the Godot 4 project in `godot/`** (Godot 4.7.2, GL Compatibility; run: `godot --path godot`).
  The HTML game is FROZEN at ALPHA 7.2 (`torii-neo-antalya-ALPHA-7.2.html`, still Torii's live link at
  https://kaanwtf-dev.github.io/torii-neo-antalya/). No HTML work. Web export is the last, optional step.
- **Kaan's goal (2026-11-06): "a game game"** — 7.2 is the concept; Godot ports all of it AND adds PS1-era depth
  (Medievil / Tenchu / Spyro / Ape Escape): light/heavy combos, dodge roll, lock-on, block + parry, stamina, jump
  with coyote time, ledge climb, roaming monsters (harder at night, minibosses), loot, skills, sound for everything.
- **ALPHA 8.2 · GENİŞ (2026-11-11, on `build/8.2`, not on main yet):** five branches merged (updater, story, side, menus,
  hud): widescreen, the in-game updater, the random slow-mo fix (only HER hits freeze time; `enemy_hit` / `enemy_died` carry
  `src` = "" Torii / "skill", "bandit", "ally", "dot"; Fx skips the hit-stop for the last three), the stuck victory dance.
- **Widescreen rules (8.2):** window 1152x720 (16:10), `stretch/aspect="expand"`: the canvas stays 720 high and gets wider
  (taller on narrow windows). Everything was laid out on 960x720, so: `Screen` (screen.gd: `size() w() h()`, `dx()/dy()` =
  the offset that centres a 960x720 block, `right(x)` / `bottom(y)` = a 4:3 x / y kept the same distance from the real
  right / bottom edge, `BASE`). Controls use anchors (PRESET_TOP_RIGHT, PRESET_CENTER, PRESET_FULL_RECT…); hand-placed or
  hand-drawn things use `Screen.*` and re-place on Bus `"screen"` {size} (main.gd emits it on resize) or every frame.
  Corner things go to the real corner, centred things to the real centre, dims/bars/flashes cover the whole screen, dialogs
  keep their 4:3 size. At 960x720 every screen must stay pixel-identical. Check at 960/1152/1280/1680 x 720 with
  `godot --path godot --resolution WxH -- ...`. Dev flags: `--storyshots=DIR` / `--resize` (cutscene.gd), `--sideshot=DIR` (shops.gd).
- **NEVER change `application/config/name` in project.godot:** it names her save folder
  (`app_userdata/TORİİ: NEO ANTALYA/`). A new name = a new empty folder = her progress looks gone.
- **Godot version was ALPHA 8.1 · SERİ** (`Menus.GAME_VER`, from `assets/story/godot.json` "ver"). 8.1 = eight
  parallel branches merged on `build/8.1`, smoke-tested in a window, then fast-forwarded onto main and pushed (2026-11-09):
  kill streaks, bike parts + underglow, braid swing + bare-hand heavy kick, visible gear, TEXT SIZE, ambient scenery, auto
  quality governor, INT check.
  Patch notes are now a list: godot.json `"patches"` (newest first; Menus shows the newest in full, older Godot notes dimmer,
  then 3 one-liners from 7.x). 8.0 (20cdbb2 + 6c5082f) is on main and pushed. Kaan's reports so far: quit crash (fixed 11-08),
  paid quiz hints (done 11-08).
- **Quitting goes through `main._quit()`** (`auto_accept_quit = false`): save, `Audio.shutdown()` (stops players + TTS,
  waits for the render thread / intro task / every babble task), unpause, wait, `_drop_statics()`, quit. Don't call
  `get_tree().quit()` from game code; send `NOTIFICATION_WM_CLOSE_REQUEST` instead. Test runs MUST pass
  `--savedir=<scratch dir>` or they write Kaan's real Godot save on quit.
- **How it's wired:** `scripts/main.gd` builds the world, Torii, Bandit, the bike, loads her save, then creates
  every system as a child Node with `static var me` (order matters, see the comments in `_ready`). 8.1 systems: `Streaks`
  (streaks.gd), `GearLook` (gear_look.gd, Bus `gear_eq` {slot, item} from items.gd), `BikeLook` (bike_look.gd), `Quality`
  (quality.gd), `Ambient` (ambient.gd, from `_build_world`); `UiScale` (ui_scale.gd) is a static helper, Bus `ui_scale` {k}. Systems talk
  over `scripts/bus.gd` (`Bus.on` / `Bus.emit_ev`, reset at the top of `_ready`). Every screen that pauses her
  goes through `Overlay`. One E dispatcher in main (`_interact`, 7.2's interact() order); the bike and the gods
  read E themselves first.
- **Keys:** all of 7.2's keys keep their meaning. NEW: RIGHT mouse = heavy attack (hold to charge; with a gun =
  volley), Left Ctrl = dodge roll, hold Z = block (just before a hit = parry), Tab = lock-on / next target,
  ledge climb is automatic, 0 / 8 / 9 = skills 10 / 8 / 9 (extensions of 1..N). Who reads which key: main.gd
  `_inputs()` comment.
- **Save:** still 7.2's `torii_save` via `SaveBridge` (keeps unknown keys). New Godot-only fields: `gPatch`,
  `gGfx`, `gGlow`, `gGrade`, `side`, `npc.allmastered`, `musicOn` (7.2 runtime var, now persisted); `musVol`,
  `sfxVol`, `voiceOn` moved from 7.2's `torii_opts` into `torii_save`. 8.1 adds `gFs` (text size, default 1.0), `gView`
  (view distance FAR/MID/NEAR) and `gManual` (she picked GRAFİK/VIEW herself: the governor stops). NEW GAME keeps all three.
- **Open gaps:** `godot/PORT_GAPS.md` §0 (batch 8.1 entry on top): only PRG-24 (outfit per level) and CRT-02 (the Mac .app
  export) are left, both wait for Kaan. Machine-readable rows: `godot/port_gaps.json`. Don't re-audit.
- **Mac app (CRT-02, 2026-11-09):** `bash tools/export_mac.sh` → `godot/build/TORİİ NEO ANTALYA.app` + `godot/build/TORII-NEO-ANTALYA-<ver>-mac.zip`
  (build/ is git-ignored). Preset `godot/export_presets.cfg` "macOS": universal (Intel + Apple Silicon), `*.json` included,
  icon `godot/icon.png` (a `--iconshot=PATH` render of her model, never her photo), boot splash = plain dark purple. The
  script renames the inner binary/.pck to `Torii` / `Torii.pck` and re-signs ad-hoc with Apple's codesign: Godot names them
  after the game, and the Turkish İ in those inner names breaks the signature check ("app is damaged"). Templates are in
  `~/Library/Application Support/Godot/export_templates/4.7.2.stable` (SHA-512 checked). `import_etc2_astc=true` is needed
  for arm64. Not notarized (no Apple developer account): first launch on her Mac = System Settings → Privacy & Security →
  Open Anyway (older macOS: right-click → Open). Her saves go to `~/Library/Application Support/Godot/app_userdata/TORİİ: NEO ANTALYA/`.
- **In-game updater (8.2, `scripts/updater.gd` + `scripts/boot.gd`):** after the 8.2 zip, Torii never installs a zip again
  unless the ENGINE or `project.godot` changes. Hosting = GitHub Releases of `kaanwtf-dev/torii-neo-antalya`: the app reads
  `releases/latest/download/version.json` once while the title shows; newer `ver` + same engine → UPDATE / LATER panel
  (Overlay "update"); UPDATE downloads `releases/download/v<ver>/<pck>` to `user://updates/<pck>.part`, checks size + sha256,
  writes `user://updates/current.json`, saves, and starts the app again (`Updater.relaunch`, spawned at the end of
  `main._quit()`). Different engine → one line "ask Kaan 💌". 404 / no internet / timeout → nothing.
  **How the pack gets used:** `run/main_scene` is now `scenes/boot.tscn` (`boot.gd`): BEFORE any game script loads it does
  `ProjectSettings.load_resource_pack(pck, true)` when current.json names a pack that is newer than the bundled game, same
  engine, right size and sha256, then `change_scene_to_file(main.tscn)`. (The first plan, a restart with `--main-pack`, is
  impossible: official release templates abort with "compiled without support for path overrides".) `boot.gd` must never
  name a game class, and the app's own copy of it always runs (changing it = new app). Anti-brick: `boot_try_<ver>` counts
  starts, `Updater._mark_ok` writes `boot_ok_<ver>` + clears the count at the title, after 5 s running, or on an orderly
  quit (`main._quit()` → `Updater.mark_ok_on_quit()`); 2 starts without it → update deleted → bundled game, + `bad_<ver>`
  (never offered again) only if that ver never had a `boot_ok_<ver>`. Damaged pack → deleted, offered again. Any drop of
  an update newer than the bundled game first copies the save to `torii_save_from_<ver>.json` (the older code is about to
  run on it), and `SaveBridge.migrate()` parks weapon ids it doesn't know in `weap_later` / `dur_later` instead of
  deleting them (they come back once a build knows them). The download runs WITHOUT threads (`use_threads=false`, 1 MB
  chunks a frame): threaded, a dead link froze the game when the 30 s watchdog / CANCEL / quit joined the HTTP thread.
  The pack the game is playing from is never deleted by an install; `boot.gd` deletes other packs before mounting. Log:
  `user://updates/updater.log`. Only the exported app updates (`OS.has_feature("template")`); dev runs need
  `--updateurl=http://127.0.0.1:PORT/`. With `--savedir=DIR` the update files live in `DIR/updates` (tests never touch the
  real folder). Dev flags: `--updateurl=`, `--updatepress`, `--updateshot=PATH` (also writes PATH_dl.png), `--updatequit=SEC`,
  `--totitle` (main: skip the VHS intro, stay on the title).
- **Publishing an update (Kaan confirms, it's public):** bump `"ver"` in `godot/assets/story/godot.json` (+ patch notes; the
  number must be higher than the last release), commit, then `bash tools/publish_update.sh [--notes "one line for Torii"]`
  → `godot/build/torii-<ver>.pck` + `godot/build/version.json` and the exact `gh release create v<ver> ... --latest` command
  (run it, or re-run the script with `--publish`). Notes default to godot.json `"update_note"`, else the newest patch title.
  An engine upgrade or a change to `project.godot` (window, rendering, autoloads), `scripts/boot.gd` or `scenes/boot.tscn`
  can't ship as a pack: `tools/export_mac.sh` and send her the zip. The script refuses those (`--force` skips): it compares
  with `tools/app_base.sha256` + `tools/app_base.engine`, which `export_mac.sh` writes — COMMIT them with the app build you
  send her (committed with the 8.2 app build, 84af963). Test before publishing: serve `godot/build/` with `python3 -m http.server 8765 --bind 127.0.0.1` and run
  the exported app with `-- --updateurl=http://127.0.0.1:8765/ --savedir=<scratch> --totitle`.
- **Not done yet:** PRG-24 (outfits per level: Kaan decides).
  Seen but not fixed: "NAZAR SHIELD 12s" shows twice (left HUD list + right buff chip, from before 8.1); the club neon
  pulse / ferry / windmill motion and the visor (G on) were never watched on screen; the bare-hand kick only happens when
  her weapon list is just ['kick'] (an empty list migrates back to the katana).
- **Fresh checkout / new class_name script:** run `godot --headless --path godot --import` once, or main.gd fails to parse
  ("Identifier X not declared") until Godot rebuilds its class cache (the editor does this on open).

## Things Kaan wants every time
- Before doing anything: recommend which model/effort settings to use, and ask him first.
- Casual tone ("bro"). Interview + plan summary before big changes. No unrequested features.
- Never put Torii's real photo (`assets/screenshots/torii face.jpg`) in git — it's ignored on purpose.

## Log

- 2026-12-15 Claude (11.0.2 builder): İPTAL — attack/click/skill/roll/guard/lock-on cancel any non-fight pose (see Current state). --animcancel 35 checks bad=0; --mobtest, --weathercheck, --goblintest, --balcheck, --cfplay=spots bad=0; boot close/reload clean.
- 2026-12-15 Claude (11.0.1 builder): CİLA — batch I polish (see Current state). teachcheck, goblintest, spawncheck, balcheck, weathercheck bad=0; regioncheck (rcsec 60) bad=0, Mishka gangs 126 -> 22 in 108 game min; --mobtest bad=0 (one unexplained bad=1 in ~6 runs, okto/sniff/lure all OK on the rerun); --cfplay=spots bad=0; --cfplay=m_arena DONE in 629 s (was 921). Boot close/reload clean. Shots looked at: nazar disc gone, fan without weapon, storm flash, Mishka lure, Anderson's cup (seated he holds it under the table: only seen with --npcat).
- 2026-12-14 Claude (10.9 builder): CANAVAR — spawn tiers + --spawncheck, Dr. Oktagonaopus, Mishka Mushka, Sniff (see Current state). spawncheck bad=0 (21 kinds at lv 5 and 20), regioncheck bad=0 (rcsec 60), balcheck bad=0 (+ okto/mishka/sniff rows), goblintest bad=0, teachcheck bad=0, full --cfplay: everything DONE except the arena replay (bot, 1257 s > 1200 limit, flaky before too: 10.7 had NOT DONE x5, 10.8 777 s); after keeping minibosses out of missions --cfplay=m_arena DONE in 921 s, bad=0. Boot close/reload clean. Shots --mobshots looked at.
- 2026-12-14 Claude (10.8 builder): DÜZEN — rugs removed, ne oldu fix + teachcheck rule, scene once a day + revisions every 11 kills, Mert on a café chair 18 m from HOME, unit topics + hover panel, batch G names/models. teachcheck bad=0, goblintest bad=0, --cfplay full, boot close/reload clean, mert shots looked at.
- 2026-12-14 Claude (10.7 builder): BULMACA — 10 more mission puzzle steps (15/20). --cfplay full + m_<id> for every changed mission, spots bad=0, teachcheck bad=0 (real time), goblintest, boot close/reload clean, mid-mission saves park/plaj/djset finish.

- 2026-12-14 Claude (10.6 builder): PEKİŞTİR — old misses migrate, reachable drops, contrast drills, ı/i ü/u pairs, on-time XP, diary, 31 personal sentences. teachcheck bad=0, goblintest bad=0, full --cfplay x2, boot close/reload clean.
- 2026-12-14 Claude (10.5.1 builder): MERT — quizzes wait for NEXT/E, Mert replaces Yıldız, NPC_LIST.md for Kaan's names/lore. teachcheck (incl. no auto-advance) bad=0, goblintest, --cfplay=units + full --cfplay, boot close/reload clean.
- 2026-12-14 Claude (10.5 builder): ÖĞRET — research-based teaching (see Current state). teachcheck bad=0 (and 17 on the old JSON), goblintest bad=0, --cfplay=units bad=0, boot close/reload clean, shots via --learnshots.
- 2026-12-14 Claude (10.4 builder): GÖREV — 16 more unit quests + 5 mission puzzle steps (see Current state). Full --cfplay: 8 old + 32 unit quests DONE,
  replays avo simit doner totes anne DONE; bday first failed (coffee in the cafe wall, then 1 of 3 flowers spawning in a blocked
  spot at -20,64: flowers now round -21.5,60.3) and then passed twice with m_bday. --cfplay=spots bad=0. roadcheck, streetwalk
  (overlap was bad=4 from cemil/bora standing 0.6 m over the suburb street at y 0.05: the 16 new givers have no "y" now, so
  quests.gd puts them on the ground; moved both a few m) bad=0, region/tarih/teach/tram/goblin/bal/weapon bad=0, boot close/reload clean.
  --autoplay=1 from saves with mid simit / anne / bday finishes each mission. Shots: --cfplay=shots now adds words.png + doors.png.
- 2026-12-14 Claude (10.3 builder): TEMİZ — leftovers batch C (see Current state). Full --cfplay bad=0 (8 old quests, 16 unit quests,
  replay avo DONE in ~50 s with the story untouched, goblins caught 2-3 s). streetwalk (foot/bike/overlap/pieces) bad=0, roadcheck bad=0,
  tarih/teach/tram/goblin/bal/weapon checks bad=0, boot close/reload clean. Perftour (13 h / 22 h) after: lot 20,168 98/108 fps
  2147/2021 draws; lot 60,190 109/127; HOME 138/175; riverside 134/158; Yeşiltepe 244/199. Draws vs `--temiz=off` +6..+37 per spot
  (the "before" fps were taken while a bot run used the CPU, so only the draw counts compare). Tour spot advice: midtown 20,80
  (20,100 is between houses), mall -100,-9. Fullscreen not seen on an unlocked screen (see Current state (a)).
- 2026-12-14 Claude (10.2 builder): ŞEHİR — city visuals round. Tour spots (`--perftour`, 13 h + 22 h): HOME -20,-10; downtown 80,-22;
  mall -100,-12; Old Sac -188,-82; K Caddesi -84,-212; airport -96,164; midtown 20,100; shrine 40,-120; beach 125,60; riverside
  -182,112; west bank -262,-24; Yeşiltepe 6,270; back streets -100,-138; bazaar -140,40 (-100,-12 and 20,100 stand her inside a
  building: pick other spots next time). Fixed the suburb (see Current state). Still open from the tour: the big asphalt lot between
  downtown and Yeşiltepe is plain, wide grey plazas (HOME, riverside) are flat, suburb roads have no kerbs / sidewalks.
- 2026-12-14 Claude (10.1 builder): DENGE — scaling (see Current state). Before: past L25 a mob at her level died in 1-2 hits and needed 20-26 of its
  hits to drop her, ~40 min/level from kills at L39. After: 2-3 hits at every level, 13-15 hits to die late (8-9 early), ~17 min/level at L39;
  L1-10 within ~10%. balcheck bad=0, goblintest bad=0, brawl 25 s at L39 (terlik) 10 kills / 17 hits, at L5 11 kills / 28 hits. Boot close/reload clean.
- 2026-12-14 Claude (10.0 builder): TEKRAR — replays, 16 unit quests, Turkish steps in 5 missions (see Current state). Boot close/reload clean, teachcheck bad=0.
  cfplay: all 16 unit quests DONE (puzzles 2-9 s, drops 24-57 s for 5-6 items at ~1.5 kills each), replay avo DONE in 55 s with the story
  untouched (next/mid/unit same, unit quiz 6 questions), the old 8 quests DONE incl. parti after mola+altin (bad=0). Bot note: in the park the bot
  used to hang when a lesson opened mid-fight (quiet() ended it badly); quiet() now stops lessons from starting and only ends plain quizzes.
- 2026-12-14 Claude (9.8.1 builder): YAMA — skyscraper flicker, Tree House Cafe, quiz ready card + input guard, F11 fullscreen + fullscreen start. Boot close/reload clean; roadcheck/streetwalk bad=0.
- 2026-12-13 Claude (9.8 builder): DERS — lessons, hints, weapons (see Current state). Boot close/reload clean; teachcheck bad=0, weaponcheck bad=0.
- 2026-12-13 Claude (9.7.1 builder): CİLA fixes (see Current state). cfplay: all 8 quests DONE; Neşe 20.5 s of 75 (shortest way 198 m = 27 s at a jog);
  squirrels 3 in 2 s / 2 T; tram legs 16-50 s; goblin on foot 6/6 in 2-4 s after a 1.2 s reaction (5/6 before the ledge fix), bike 6/6 in 2-5 s.
- 2026-12-12 Claude (9.4 builder): history plaques + five side quests (see Current state). Checked headless: all spots reachable, all five
  quests and the plaque reward play through, `tarih` is saved. Cost at the promenade: 4.28 ms a frame with, 4.15 without (`--tarihfps`).
- 2026-12-12 Claude (9.3 builder): Old Sacramento + the TORİİ SULTAN (see Current state). Walked headless: promenade to top deck, alley,
  overboard rescue. Frame cost on Front Street about 6-7 % (with / without, uncapped); the view from the bridge was not re-measured after the last savings.
- 2026-12-12 Claude (builder): **9.2 KONGRE shipped**: Capitol, Capitol Park, Capitol Mall; fps with / without it the same (120-150). Boot close/reload clean, steps walked and ridden.
- 2026-12-12 Claude (builder): **9.1 ZİGGURAT shipped**: Ziggurat, CalSTRS, river walk, Kaan's office. Boot close/reload
  clean, sehircheck bad=0, walks + bike rides from the bridge to everything, FPS -3% at the bridge (noise elsewhere).
- 2026-12-11 Claude (builder): **9.0 HAREKET shipped**: motion clips for Torii, NPCs, people-shaped monsters; Bandit's
  trot / sit. Boot close/reload clean, --animshots strips and --bike --close checked, headless --brawl clean.
- 2026-12-11 Claude (builder): **8.12 SANAT shipped**: grit, warm dusk, painted sky, FILM. Boot close/reload clean,
  noon / dusk / night shots checked, FPS compared with 8.11 in the same spots.
- 2026-12-11 Claude (builder): **8.11 HOCA shipped**: the goblin teacher (hoca.gd). Boot close/reload clean,
  --hocashots checked (prompt, lesson, quiz with a re-queued miss, Aferin, backoff after two no's).
- 2026-12-11 Claude (builder): **8.10 KEKO shipped**: keko street-tough crews (squat, block + trash talk, tespih whip,
  call friends), 14 lines + 5 words via Sehir. Boot close/reload clean, --sehircheck bad=0, --kekoshots checked.
- 2026-12-11 Claude (builder): **8.9 TAMİR shipped**: bike stem/upright pose, motes/litter, small talk passers-by only,
  word book count, no encounters in kill steps. Boot close/reload clean, --sehircheck bad=0, BIKECLOSE lean 20-24° hands 0.
- 2026-12-11 Claude (builder): **8.8 KÖPRÜ shipped**: Sacramento Tower Bridge (gold lattice towers, lift span, cables,
  railings + colliders, sidewalks, lamps, night glow). Boot close/reload clean; shots riverbank day/dusk/night, aerial, deck, bike.
- 2026-12-11 Claude (builder): **8.7 ÖĞRETMEN** (how the game teaches Turkish): teach.gd + dialogues.json, quiz_ui adaptivity /
  scenes / tiles, no HP on wrong answers, interleaved sessions, mastery % in the word book. --teachcheck bad=0, --sehircheck
  bad=0, boot close/reload clean, shots read (scratchpad shots87). Book not in assets/ (would help: real dialogues/exercises).
- 2026-12-11 Claude (builder): **8.6 GÖZLÜK shipped** (Wayfarers, wear only on monster hits, friendly hits harmless +
  Turkish ouch lines, imp squeaks). --bonktest: air/cat swings 34->34, imp 34->33 once per move; boot close/reload clean;
  --sehircheck bad=0. Shots: tools/shots/86_wayfarer.png, 86_bonk.png.
- 2026-12-11 Claude (finisher): **8.5 RUH finished on build/8.5.** Boot close/reload clean, --sehircheck bad=0. Cross-checks:
  encounters don't start while a quiz is open, word reviews don't fire during an encounter (both already skip cutscenes/
  overlays; encounters skip boss/zone/deliver/choice steps). Fixes: the jagged grey "teeth" over the sea were 7.2's treeline
  billboards (city.glb Material_2445) -> cut in CityFix; SÖZLÜK listed twin WORDS entries twice (ay, ev, gece) -> merged
  per Turkish word, review distractors no longer repeat. FPS (windowed, 15:00): spawn 98 / 1330 draws, Midtown (24,44) 118 /
  1133, SW coast (-470,290) 292 / 272, seawall (-60,327) 342. Open: bike not filmed riding along the coast; small talk
  on E next to any idle passer-by; lean on the bike is ~45 deg (bars far forward on the model).
- 2026-12-10 Claude (finisher): **8.4 stage 1 "Midtown" finished on build/8.4.** Four builders: 52_midtown_trees (tree
  tunnels, shade decals, lawns, hedges, ivy), 41_victorian (painted ladies, porches, fences, apartments + 8 quiet lots off
  Midtown), 42_brick (brick cafés, neon names, 8 murals, ghost ads, patios; BR.sites() / BR.patio_seats()), 62_bustle
  (walkers, couples, dog walkers, joggers, scooter kids, patio sitters, cyclists, corner waiters). Finisher fixes: 50_'s
  courtyard orange trees skip 41_ lots (incl. the extras) and 42_ sites/patios; house / apartment / brick colliders use
  "layer": 96 (32 + 64) so the camera ray (NOT_PROPS) stops at them instead of clipping inside. Version ALPHA 8.4 · MAHALLE.
  Perf (tour, 13:00, props on vs --props=off): spawn 108 vs 120 (first spot, warm-up), Midtown z=80 205 vs 187, downtown
  (0,-40) 205 vs 242, x=40 tunnel (40,100) 125 vs 147, brick corner (24,44) 154 vs 163: worst -15%, under the 25% line.
  Known, pre-existing (in 8.3 shots too): a small yellow bar ~20 m ahead of the camera on tour shots, glows at night.
- 2026-12-10 Claude: **ALPHA 8.3 · CANLI ŞEHİR shipped.** build/8.3 fast-forwarded onto main (0da632d) and pushed; update pack
  published as GitHub release v8.3 (torii-8.3.pck, 27 MB, through the in-game updater, no new app needed). Kaan played it:
  "looks not bad"; next he wants SOUL: better animations (her bike riding pose), character models and textures, more atmosphere
  and art like his reference screenshots in assets/screenshots/. Open from the 8.3 tour: sea-spray / dust-mote squares, yellow
  wedge 15 m ahead facing north (older), floating UNIT 15/16 marker near Old Soul, one bike hitch when a dolmuş hits her.
- 2026-12-10 Claude (8.3 city tour, `build/8.3`): walked HOME, downtown, Safeway lot, Old Soul / ÇAY BAHÇESİ row, park,
  beach, Tower Bridge, hill, Yeşiltepe, airfield, Trader Joe's, day + night, rain + fog. Fixes: a phone box stood 5 m in
  front of her parked bike (the bike faces south): `CityMap` keep_rect "bike" lane (-21.5..-18.5, -11..-4) to the road;
  walkers' greeting (npc.gd `_greet`) says Günaydın only 5-11 h and İyi geceler only after 20 h. New dev flags:
  `--sehirreal=DIR,x,z` (walks up to the nearest real kit shop sign, E · OKU via main._interact, 2 shots),
  `--bikeride=SECS` (with `--bike [--at=x,z,yaw]`: rides straight, RIDE lines with worst frame / hitches),
  `--perftour` now stands her on the ground (hills, bridge deck) and holds the vocab quiz off the shots.
  The "yellow wedge" builders reported is the mission NavArrow (missions.gd, 3.4 m over her head), not a bug.
  Shots: tools/shots/83_*.png.
- 2026-12-10 Claude (8.3 integration FINAL, `build/8.3`): merged wf83c/nature, vehicles, life, atmosphere (conflicts only
  in sehir.json words and the Props.KINDS lines: kept both). Cross-builder: no duplicate words, no atlas tile clashes; the
  neon flicker could land on the facade "probe" window material and blink every facade at once -> surfaces_facades reads
  `SkyCycle.neon`, Atmosphere skips replaced window mats. New dev `--perftour`. Perf (tour, on vs --props=off, day / night):
  spawn 112/112 vs 120/120, downtown 132/148 vs 143/144, beach 178/298 vs 190/194, park 286/296 vs 346/349, suburbs
  122/126 vs 121/126; standard `--fps` at the spawn 200.8 vs 213.3 (draws 1012 vs 969, prims 188 k vs 117 k). Version
  ALPHA 8.3 · CANLI ŞEHİR, patch notes + CC0 credits (Kenney, Quaternius).
- 2026-12-09 Claude (8.3 integration round 1, `build/8.3`): merged wf83c/surfaces (per-building facade styles + Antalya
  paint, `scripts/surfaces_facades.gd`; ground decals `kinds/45_surfaces.gd`, dev `--surfaces=off`), wf83c/furniture
  (`kinds/20_furniture*.gd`), wf83c/signs (`kinds/30_signs_*.gd`, `SignsKit` in signs_kit.gd, cars stop at red in
  world_life `_cars`) and wf83c/dressing (`kinds/40_*.gd`, Kit ATLAS 512). Only conflicts: the `Props.KINDS` lines. KINDS
  order is now first-pick order on purpose: 30_signs_lights, 30_signs_road, 40_shops, then 00_kit_examples and the rest
  (lights 93, street plates 137, shopfronts 140 instead of 85 / 84 / 74). Perf (windowed, all on vs --props=off, day/night):
  spawn 213/212 vs 231/227 FPS, downtown 218/222 vs 245/248, beach 265/263 vs 292/289, park 243/243 vs 240/243, suburbs
  222/221 vs 216/219; draws +84 downtown (1024 vs 940), prims +38k. Nature / vehicles / life / atmosphere come in round 2.
- 2026-11-17 Claude (8.3 city kit review fixes, `build/8.3`): kinds now load from the `Props.KINDS` list in props.gd
  (one line per builder: update packs never delete old files); walkers' squares come from people.json (`CityMap.ped_loops`)
  + new `CityMap.parking_slots`; prop colliders: off while a "night" kind is hidden, the camera / respawn / cars / walkers /
  drops / shops ground rays ignore them (`Props.NOT_PROPS`), the bike just clips them (no spill); wall props: lift-aware
  real-city test + `free_off`, overlaps by height band; keep-clear covers quest race rings, paths, pages, stops, cats,
  mob spawns, pickup spreads; density applied at show (VIEW change = re-show, no re-plan); far kinds planned first and
  only as far as they reach; band bakes split in small steps; 12 ms burst only while the screen is covered. CITY_KIT.md
  updated. Boot + reload quittests clean, FPS at spawn unchanged (~213-224).
- 2026-11-17 Claude (8.3 city kit, `build/8.3`): **CITY KIT done** (not reviewed by a second agent yet): `CityMap`
  (city_map.gd), `Kit` (kit.gd), `Props` (props.gd, wired in main `_ready` + `_interact` + `_drop_statics`), kinds in
  `scripts/kinds/` (auto-loaded by name; 3 live examples: manhole/drain, hydrant, trash), guide `godot/CITY_KIT.md`
  (read it before adding props). Checked: boot + reload quittests clean, --citymap aerials (downtown, riverside, beach,
  suburbs, runway, bridge ramp), day/night close-ups, --fps at spawn ~210 with and without props (+15 draw calls).
- 2026-11-16 Claude (Opus 5.5): **8.3 "living city" PAUSED by Kaan, mid stage 1a** (nothing merged, main = 8.2).
  Plan + Kaan's answers: memory `city-powerup-update` / this log. Stage 1a = 3 parallel builders, each resumed from WIP commits
  after usage limits cut them off (Fable weekly limit until Nov 22, then Opus): (1) city kit on `build/8.3` (city_map.gd,
  kit.gd, props.gd, scripts/kinds/, no CITY_KIT.md yet) at 279c2b1; (2) city fixes + airfield on `wf83/cityfix` in
  `.claude/worktrees/wf_4a756f92-e6e-2` at b5b71ef (city_fix.gd, airfield.gd, lowpoly.gd); (3) Turkish-teaching layer on
  `wf83/turkce` in `.claude/worktrees/wf_a2fcbeb3-d87-1`: nothing written yet. None reviewed. To resume: the workflow script
  `found3.js` (scratchpad, may be wiped) = same specs; agents must start from those commits. Packs: assets/models/PACKS.md.
- 2026-11-11 Claude (smoke test 8.2): windowed `--smoke82=DIR` tour (play HUD, weapon wheel, call letterbox, lesson, quiz,
  pause/options, bag, title) at 960/1152/1280/1680 x 720: 960 matches the pre-8.2 baselines, wide = corners in the real
  corners, panels centred, dims/bars full width. `--smokeresize=1280x720` (start 960, widen in game): everything re-places.
  `--brawl=25 --tslog --brawllvl` (headless + windowed 1280): no TSLOG, level-up dance 5.1-5.2 s real time. Updater end
  to end with the EXPORTED app + a 9.9 test pack on 127.0.0.1: panel, download + sha256, relaunch into 9.9, save intact
  (lvl 5, 18 words), next plain start runs 9.9. Then a clean 8.2 export (godot/build/, test pack removed, godot.json
  back to 8.2) and tools/app_base.* committed. Shots: tools/shots/82_*.png. (Since shipped.)
- 2026-11-11 Claude (integrator): **ALPHA 8.2 · GENİŞ merged on `build/8.2`** — wf82/updater, story, side, menus, hud, all
  clean merges (no conflicts; both sides had already done each other's cross-file asks: version line + SAVE & LOAD in the real
  bottom-right). Kaan's note "slow mo starts randomly, not during weapon selection": Bandit's bites, ally hits and burn/poison
  kills no longer freeze time (enemy.gd `last_src`, fx.gd `_hers`); a hit-stop that is running when the weapon wheel opens no
  longer resets the wheel's .2. Version + patch notes + export_presets 8.2. Checks: boot check clean, windowed --continue
  shots at 960x720 and 1280x720, --brawl=20 --tslog no TSLOG. (Since merged and shipped.) At the time the 8.2 app zip still has to be built
  (export_mac.sh, which writes tools/app_base.* to commit with it).
- 2026-11-11 Claude (wf82/updater): **in-game updater** (see Current state). Proven against the EXPORTED app with a 9.9 test
  pack on a local server: download + sha256 → restart → `GAME_VER ALPHA 9.9 · TEST`, same save (lvl 5, 18 words); the next
  plain start goes straight into 9.9 (world shot from the pack); same-size corruption / truncated pack / wrong-sha download /
  two killed starts / newer bundled app all fall back to the bundled game; engine mismatch = toast only; 404 + no server =
  silent; the real GitHub URL answers 404 today (no release yet) and HTTPRequest follows GitHub's asset redirect (tested on a
  public release). Nothing was published.
  Review fixes: no-thread download (a stalled server: watchdog fires at 30 s, quit mid-stall exits at once, 30 MB local
  download < 1 s), orderly quit = boot ok (3 windowed 2 s quits on the VHS intro stay at try 1), proven ver dropped
  without `bad_`, save copy on drop, `weap_later`, running pack kept, publish guard (tools/app_base.*).
- 2026-11-09 Claude (parent session): **Mac app built (CRT-02).** Kaan OK'd the export templates (1.28 GB, SHA-512 checked,
  installed for 4.7.2). Added `godot/export_presets.cfg`, `godot/icon.png` (+ `--iconshot=PATH` dev flag), ETC2/ASTC import,
  dark boot splash, `tools/export_mac.sh` (export → ASCII inner names → ad-hoc re-sign → verify → zip). Checked: signature
  valid after unzipping, the exported app boots headless with no errors and renders the same as the editor build.
- 2026-11-09 Claude (parent session): **8.1 checked and shipped to main.** After the merge: the checkpoint pillars fade when
  she or the camera is close (she spawns inside the HOME one, and the opening call is filmed there); quest-giver and tutor
  signs hide within 6 m of the camera (`Shops.sign3d(text, col, size, hide_near)`: opt-in, 6.0 only for quests.gd's !/⏳/
  name and tutors.gd's 💬/UNIT/🔒). A windowed smoke test passed every feature (screenshots `tools/shots/81_*.png`) and a
  merged-diff review found 4 low bugs, all fixed: a new streak tier shows as a toast when an epic/boss/level-up banner
  took the banner the same frame, `--fs=N` no longer writes the save, the plane and birds fade before the shorter VIEW
  far plane. `tests/godot_save.js` (real 7.2 save round trip) re-run on 8.1. Dev flags added today: `--near=x,z,r` /
  `--near=cam,0,r` (lists the 3D things around a spot), `--brawlshot=PATH`, `--hit --heavy`, `--fakefps=N`, `--fs=N`,
  `--fsdemo`, `--ambientinfo`, `--hour=H`, `--at=x,z`, `--clear`, `--close`. Workflow lesson: resuming a workflow after
  editing ANY early prompt re-runs everything after it, so after a usage-limit cut-off write a small continuation script
  that hard-codes the finished results instead.
- 2026-11-08 Claude (integrator): **ALPHA 8.1 · SERİ on `build/8.1`.** Merged wf/intel, quality, ambient, streaks, bike, pose,
  gearlook, uiscale (`--no-ff`, in that order). One textual conflict: `hud.gd banner()` (streaks added a `dur` argument,
  uiscale wrapped the text in `UiScale.bb`) → kept both. Integration edits: `torii_pose.gd braids()` now clamps at `braid_max`
  (gearlook sets .08 under the backpack), the streak chip scales with TEXT SIZE, the patch-notes reader takes a list. Each new
  `class_name` needs one `godot --headless --path godot --import` before a boot sees it. New dev flags: `--clear` (close the
  opening call before a shot), `--close` (pose close-ups), `--gearshots=DIR`, `--gearlow`, `--bikelook=a,b`, `--fs=1.75`,
  `--fsdemo=DIR`, `--fakefps=N` (governor test), `--ambientinfo`, `--ambient_t=SEC`. Changed from 7.2 on purpose: the streak's
  7 s clock waits while an Overlay is up.
- 2026-11-08 Claude: **quit crash, quiz hints, smoke-test bugs.** Kaan's quit aborted with `recursive_mutex lock failed`
  (never reproduced here). Fix = orderly quit (see Current state): headless `--verbose` exits had leaked 2 audio
  playbacks on the Music bus (late `_got_stem` deferred calls started music after stop); now 0 leaks, windowed
  `--quittest=tts|reload` clean. New dev flags: `--quittest=tts|reload|close`, `--continue` (skip intro, press
  CONTINUE), `--toastlog` (print every toast), `--lessontest --hint`. **💡 İPUCU** in `quiz_ui.gd`: H or click, 15₺,
  one per question (MC: all but one wrong answer fade; typed: first third typed in + blanks; word order: first word
  placed, two in 5+ word sentences); guide line added. Smoke bugs: pin says FREE PLAY after the last mission
  (`Missions._idle_text`), lessons are a compact box low on screen with the title merged into page 1, monster bubbles
  sit above their Lv plates (`Enemy.say` / `head_point`, `Fx.label(..., lift)`), bar text outlines fade with the bar
  (the "dark STAMINA text"), a third toast makes the oldest fade within 1.2 s.
- 2026-11-07 Claude (parent session): **finished the paused full-game build** (ALPHA 8.0 · GAME GAME). The model session's 12-agent build had stopped on the usage limit with 8 systems written but none wired in; this session resumed the 2 cut-off builders (story+menus, sky+world), then an integrator wired every system into main.gd and a smoke agent fixed what broke. Proof: headless boots clean, `--brawl=SEC` combat bot (combos/rolls/blocks/lock-on/skills/faint, prints a BRAWL line) runs with no script errors, 3-mission autoplay from a fresh save, `tests/godot_save.js` ALL CHECKS PASS. New dev flags: `--brawl=SEC`, `--inv` (open the bag before a `--shot=`). Screenshots: `tools/shots/`. Known small bugs (smoke report): "Kaan is waiting" pin after the last mission, a lesson's first page is only the title, mob speech bubbles overlap their Lv plates, STAMINA label hard to read, 3 toasts stack at startup. Not playtested by hand yet.
- 2026-11-07 Claude (integrator): **batch 2+ "game game" wired into `main.gd`.** Ten systems built in parallel,
  then one integrator wired them, fixed the API mismatches and got a clean parse. New files in `godot/scripts/`:
  `bus.gd` (Bus), `combat.gd` (Combat: light/heavy chains, slam, dash), `lockon.gd` (LockOn), `arsenal.gd` (Arsenal:
  guns, ammo, durability, hold-Q wheel, drops) + `weapon_wheel.gd` + `projectile.gd`, `skills.gd` (Skills: 10 skills,
  buffs, boss battle quiz), `hotbar.gd` + `minimap.gd` (HUD parts), `audio.gd` (Audio: 117 synthesised sounds, music
  stems, TTS) + `fx.gd` (Fx: sparks, slashes, rings, hit-stop), `items.gd` (Items: nazars, food, gear, chests, loot),
  `stats.gd` (Stats: 7.2 stat()), `levelup.gd` (LevelUp: level-up show, perks, tip cards), `inventory_ui.gd` (I/J bag),
  `spawner.gd` (Spawner: roaming/night mobs, minibosses, stinky Cruze), `ally.gd` (Josh squad), `mob_models.gd`
  (code-built monsters), `shops.gd`, `quests.gd`, `tutors.gd`, `tavla.gd` + `tavla_ui.gd`, `hotspots.gd` (Kaan's
  door, contracts, airport), `cutscene.gd` (calls, boss intros, Hellspace, opening, credits), `menus.gd` (title,
  pause/options, guide, patch notes, toggle bar, E prompt line), `tips.gd` (new first-time cards), `sky.gd`
  (SkyCycle: day/night sky, PS1 dither + NIGHT GRADE pass), `world_life.gd` (cars, birds, blimp, plane),
  `interactables.gd` (Josh, fountains, simit carts, DJ booth), `intro.gd` (VHS intro + cast cards). Data:
  `assets/items/items.json`, `assets/side/*.json`, `assets/story/godot.json` + `story72.json`.
  **Keys (new):** RIGHT mouse heavy, Left Ctrl roll, hold Z block/parry, Tab lock-on, ledge climb automatic, 0/8/9
  skills. **Bus events:** enemy_died, enemy_hit, player_hit, player_attack, pickup, level_up, sfx, skill_used, lira,
  xp, faint, respawn, mission_start, mission_done, night, plus new: boss_quiz, ammo, weapon_equip, weapon_new,
  weapon_broke, weapon_gained, gear_gained, bag_changed, duel, dj, gfx, voice, enemy_tell, enemy_notice,
  enemy_attack, mob_talk, quiz_answer (listened to by Audio/Fx; nobody emits it yet), quest_done (same).
  **Save fields:** 7.2 names for everything 7.2 has (ammo, weap, wi, dur, bassD, gear, eq, gu, bag, nz, perks, pp,
  msd, tips, mh, mm, ms, lira, int, cigs, npc, q, qa, mastered, bounty, gate, next, mid, done, shades, kills...);
  new Godot-only: gPatch, gGfx, gGlow, gGrade, side, npc.allmastered, musicOn (+ musVol/sfxVol/voiceOn moved in
  from torii_opts). **Integrator fixes:** Fx.hitstop <-> player.hitstop infinite recursion (Fx now owns
  time_scale alone); Menus called SkyCycle gfx/glow functions that sky.gd dropped (Menus owns GRAFİK gGfx + NEON
  GLOW gGlow again, SkyCycle owns NIGHT GRADE gGrade; both read gGlow as "on unless false"); NEW GAME keeps gGrade;
  HUD clock reads SkyCycle.clock_text(); Tts.say goes through Audio.speak; mission pickups now run Items.effect
  (7.2 collect(): word/XP/heal) and emit Bus pickup kind 'mission'; cutscene skyline set_pixel out of bounds;
  `--autoplay` closes tip cards and picks perks so it doesn't stall; player step-up onto kerbs/ramp lips never
  fired (it used the velocity move_and_slide had already zeroed) so she was stuck at the foot of Tower Bridge —
  fixed; `--fxtest` / `--lessontest` / `--godkey` first clear the story's opening call scene (`_dev_clear`), and
  `--godkey` now uses a real shrine (gods are positional in the new missions.gd). Checks run (scratch saves):
  every script loads, normal boot to the title, `--autoplay=3` (missions 1-3 + gates, lvl 11→12), `--fxtest`
  (river, bridge, checkpoint, hit, faint all OK), `--godkey` (coin toss stays open), `--savecheck` (no keys lost). Arsenal.roll_damage already used `rdmg` as a
  multiplier. Dev: `--apdebug` prints the autoplay state every 100 ticks; roaming monsters are off in
  --shot/--lessontest/--fxtest/--godkey/--savecheck/--fps/--probe runs. Note: headless runs end with a libc++
  "recursive_mutex lock failed" abort on quit (it happened before the wiring too; harmless, after the run).
- 2026-11-05 Claude: **batch 1 "Safety net + controls back"** in `godot/` (details: PORT_GAPS.md §0). New: `scripts/overlay.gd` (`Overlay.open/close/any/just_closed` — the one gate for "a box is up": enemies, shots, her controls and damage, mission clocks), `scripts/rich.gd` (HTML ⇄ BBCode, `plain()` for key compares), `scripts/save_ui.gd` (BRING YOUR SAVE / SAVE & LOAD, drag-drop via `files_dropped`, native file dialog, Downloads export, transfer code). `SaveBridge`: `migrate()` (7.2 applySave repairs), `save_text()`, `import_text()` (freezes writes until the scene reloads), `export_text()`, `code()`, `file_name()`. Hud: `say()/next_line()/skip_say()` replace `call_box`; `choose()` cb gets -1 when closed; `toast(t, dur=6, bad=false)` stack. Player: camera is a top-level Camera3D driven by `_camera()` (port of updateCam), `heading` = bike direction, `yaw` = camera/her facing, new actions `turn_left/turn_right` (arrows). Dev flags: `--import=FILE` (same as dropping a file), `--savecheck` (load+repair+resume, write, print), `--welcome` (show BRING YOUR SAVE in a shot), `--godkey` (E at a god shrine via the real input path). Note: `--lessontest` needs a window (frame_post_draw never fires headless). Test: `tests/godot_save.js` (~6 min, needs `godot` on PATH).
- 2026-11-05 Claude: **gap audit done** → `godot/PORT_GAPS.md` + `godot/port_gaps.json`. Workflow: 6 area mappers (combat, progression/save, story, Turkish, UI, world/sound), an adversarial verifier per area, a completeness critic, a writer (14 agents, all at High). 222 gaps kept, 1 refuted, 5 critic-only, 10 blind spots. Hand spot-check confirmed CRT-01, CMB-01, PLY-01, UI-01, WLD-V01. Biggest risks: a desktop build cannot see her browser save; kill level-ups are not saved until the next mission/lesson write; pre-7.0 saves would get `lvlv:2` without their migration. Index files for re-auditing live only in that session's scratchpad (rebuild from the 7.2 file if needed).
- 2026-10-27 Claude: **all 20 missions ported** (generic engine). `tools/missions/convert_missions.py` turns 7.2's
  MISSIONS (exported with function source) + GATES/ZSPAWN/ZNAME/WEAPONS into `godot/assets/missions/missions.json`
  (spawn patterns, deliver timers, boss phase ops, choice options, rewards parsed out of the JS). Models exported
  from 7.2: 12 monsters/bosses (`assets/mobs/`, person-based ones have leg_/arm_/head joints named), 32 weapons
  (`assets/weapons/`), 12 mission pickups (`assets/pickups/`). `scripts/enemy.gd` (`Enemy.spawn`) = every monster
  with 7.2 stats: melee, archers/casters shoot (`scripts/shot.gd`), ghosts float, chargers wind up/dash/daze, boss
  phases (caster/charger/enrage/summon), elites (gold, ×2). `scripts/missions.gd` (`Missions`) = step types goto,
  collect, kill (waves until done), return, zone (+dance), deliver (timer, fast/late, fragile), travel (teleport to
  ZSPAWN), boss, god (heads-or-tails best of 3, sets npc.god_<id>), choice (`Hud.choose`), photo (T); Kaan's call
  per mission (ENTER), rewards (weapons+dur, mh, mm, lira, teach), HUNT GATE between missions (spawns the gate's
  monsters near her, 3 at a time), proceedTo/advanceUnit (forces the unit's 3 lessons first). Player: Q = next
  weapon (7.2 has a hold-Q wheel — simplified), weapons wear per hit and break, `ToriiPose.dance()`.
  mission1.gd/imp.gd removed (imp is an Enemy now). Dev: `--autoplay=N --savedir=DIR` plays N missions alone.
  Proof: 4 missions from a fresh 7.2 save → level 7, unit 4, 6 weapons; real 7.2 loads it (mission "park" next).
  FULL RUN: all 20 missions + every hunt gate autoplayed (fresh 7.2 save → level 18, unit 16, 27 weapons,
  6341 lira); the real 7.2 loads the final save with no errors. Fixes from the run: hunt gate counts are clamped
  (extra kills drove `left` negative and hid the epics still owed → gate never finished); `_st()` returns {}
  when no mission runs (after the last one). Autoplay loop limit 60000 (`main.gd`). Not committed yet.
  Note: tests/harness.js needs `TORII_DIR="/Users/kaan/Claude/Video Game Torii"` (its default path is stale).
  Not ported: Hellspace cutscenes between missions, the dawn sky, SKILLS cooldown rewards, ranged weapons/ammo,
  the gods' original game rules (simplified to best-of-3 coin toss), Josh/Stockton extras, bounty contracts.
- 2026-10-27 Claude: **Turkish lessons ported.** `godot/assets/lessons/turkish.json` = 7.2's UNITS (16 units × 3 lessons),
  POOLS (288 extra questions), WORDS (259), GQ (26 grammar) exported from the running game, HTML → BBCode.
  `scripts/quiz_ui.gd` (`QuizUI`, static `open` pauses Torii): lesson page (ENTER), then 10-question sessions — mc
  (click / 1-4, options reshuffled), fill (accent-insensitive `norm()`), word order; dots, ✅/❌ + explanation.
  `scripts/lessons.gd` (`Lessons.me`): lessonTick every 5 kills (imp.gd calls it), starts when safe (no enemy within
  √150 m, not biking > 4), K = 3-question skip test, revision after a unit's 3 parts, +25 XP + random reward
  (HP/lira/beads), +15 XP per right answer, −6 HP + `missed` list per wrong one, perfect = +40 XP, teach() + vocab
  quiz every 4 new words (+ grammar from level 4). Walkers greeting her teach "merhaba"; mission 1 teaches
  "avokado". `scripts/tts.gd` speaks Turkish if the OS has a Turkish voice (project: audio/general/text_to_speech).
  Save fields like 7.2: lesson, lk, unit, ul, words, missed. Proof: `--lessontest --shots=DIR --savedir=DIR` on a
  real 7.2 save → 7.2 loads it as unit 1, ul 1, lesson 1, lvl 2, zero errors. Not yet: unit advancement (comes with
  missions 2-20), mana (no mana bar yet), Old Soul tutors/tavla replay of missed questions.
- 2026-10-27 Claude: **all NPCs replaced** (Kaan's rule: EVERY person = one of the two NPC bases + an outfit texture).
  `godot/assets/npc/people.json` = all 62 person() people from 7.2 (position, facing, scale, seated, walker loop
  cx/cz/t/sp, NPC name): 20 walkers, 28 standing, 13 seated, Kaan. City re-exported with every person hidden (the
  old export had ~22 baked-in people = 131k tris; city now 218k tris, 350 materials, 144 chunks, 25 MB).
  `scripts/npc.gd` (`Npc`): base + outfit texture (material_override), scaled to 7.2's ~2.06 m × its scale (kids .65);
  arms-down angle measured from the A-pose rig and fed to `ToriiPose` (now takes `down` as a parameter); ports of
  walkPerson / idlePerson / sitPerson / updatePeds (square loop, h 17) / updateKaan (waves within ~18 m); not animated
  beyond 90 m. `main.gd _people()`: unnamed people alternate male/female, named ones by name (TEYZE, DEFNE → female),
  outfit = (i·7+3) % 6; Kaan = male base in the sheet's base outfit on the balcony (-23, 5.85, -17.6). 120 FPS.
  Dev flags: `--at=x,z,yaw[,pitch]`, `--npcinfo`. Not yet: NPC dialogue/quests/greeting labels.
- 2026-10-27 Claude: **NPC bases built** from `assets/screenshots/PS1-Style NPC Base Model Reference Sheet.png`
  (Kaan: one male + one female base, outfits = texture swaps, no extra detail). `tools/npc_model/npc_base.py`
  (Blender/MCP): `build(kind)` reads each figure's outline row by row (front + side views; sensitive threshold
  because dark hair/black tops ≈ background) into low-poly rings: torso+head (10 sides; above the armpits the full
  span, below it everything between the arms), two legs (innermost run, so hanging hands aren't mistaken for legs),
  two A-pose arms following the arm outline; neck fixed at .86·height, shoulders .14 below; shoulder/sleeve verts
  partly weighted to the arm. Same joint names as Torii (body, head, arm/elb/leg/kn _m/_p), bones up, no roll,
  REST = A-POSE. `bake_base` projects front/back + side views (sides only on head and legs — on the torso they
  show the hanging arms) → 256px; `bake_variants` = each outfit's front picture wrapped round the body, head from
  the base. A colour-bled sheet was tried and made it worse (stripes) — reverted. Output in `godot/assets/npc/`:
  `npc_male.glb` (1,380 tris), `npc_female.glb` (1,632 tris), `male_base/0-5.png`, `female_base/0-5.png`.
  Previews: `tools/npc_model/compare_npc_bases.png`, `compare_npc_outfits.png`. Not in Godot yet (next step:
  spawn 7.2's peds + named NPCs on these bases; remove the baked tavla "statues" from the city).
- 2026-10-27 Claude: committed everything to `main` as 6f60d95 (pushed since). Kaan's decision: ONE version
  from now on = Godot; no HTML work; web export last and maybe never (desktop build may ship — then her
  browser save needs an import step).
- 2026-10-27 Claude: **mission 1 + her save in Godot.** `scripts/save_bridge.gd` (`SaveBridge`): reads `torii_save`
  → `_bak` → `_bak2` (web: browser localStorage via JavaScriptBridge = the SAME save as 7.2 on the same site;
  desktop: `user://torii_save.json`, override with `--savedir=`), keeps the WHOLE dict and only edits fields it
  owns, writes with 7.2's rolling backups, new saves carry `lvlv:2`. `gain_xp()` = port of 7.2 `gainXP`
  (lvlMul, INT; per level +12 mh, +3 mm, +2 ms, +1 pp; `need` = xpFor). `scripts/mission1.gd` = MISSIONS[0]
  'avo': Kaan's call (ENTER) → goto (60,-54) → 3 imps → 3 avocados → back to (-24,-12); writes `mid:'avo'` at
  start, then `next:1`, flail in `weap`+`dur`, kills, XP. Free roam if her save is already past mission 1.
  Combat: `player.gd` LMB (mouse captured) or F = 7.2 katana swing (26 dmg, .45 cd, 2.6 reach, 1.1 arc;
  `ToriiPose.swing()` = 7.2 attack pose), weapon on a BoneAttachment at `elb_p` (+ARMS_DOWN undo, −0.3 offset),
  HP + `take_hit`; down at 0 HP = back at Kaan's, full HP. `scripts/imp.gd` (7.2: 20 HP, 5.1 speed, 6 dmg).
  `scripts/hud.gd` (`Hud`): HP bar, objective, call box, banner, toast. `scripts/tint.gd` (`Tint.apply`).
  Assets exported from 7.2: imp, avocado, katana, avoflail. **Proof:** `--m1test --savedir=` auto-plays the
  mission on a copy of a real fresh 7.2 save; diff shows only dur/kills/next/weap/xp/lvl/need/mh/mm/ms/pp change,
  nothing lost, backups roll; that save loads in real 7.2 (jsdom) as level 2, 19/183 XP, both weapons, 321 lira,
  mission 2 next, zero errors. Not yet: kick/other weapons, imp death puffs, Turkish lesson bits, sounds.
- 2026-10-27 Claude: **Bandit + bike in Godot.** Both exported from the running 7.2 with three's GLTFExporter after
  naming their joints (bandit: head, tail, leg_0..3; bike: wheel_f, wheel_b, crank) and clearing userData
  → `godot/assets/bandit/bandit.glb`, `godot/assets/bike/bike.glb`. `scripts/bandit.gd` = port of
  `updateBandit` follow (behind-and-beside her, 10.5 m/s on foot / 30 on the bike, teleport if >24 m, raycast to
  the ground, tail wag, leg swing; no barking/fights yet). `player.gd`: E (new `interact` action, same key as 7.2)
  gets on/off the bike within 2.6 m; riding = 7.2 numbers (W +15/s, S brake 27 / reverse 9, drag 4.2+0.11v,
  clamp −5.5..27, steer tf = clamp(1.75−0.028v, .6, 1.75), Space boost +7.5 cd 1.15, lean −st·0.24); walls cut
  speed (no tumble yet). `ToriiPose.ride()` = the 7.2 onBike pose. `main.gd` `_tints()` turns on vertex-colour
  albedo for every 7.2 export (Bandit's black fur is a vertex tint). Dev flags: `--bike [--turn] [--side]`.
  Run Godot checks with a time limit (a script error leaves the window open forever):
  `perl -e 'alarm 60; exec @ARGV' godot --path godot -- --shot=...`.
- 2026-10-27 Claude: **signs + tiling + lamps fixed.** `merge_city.py` material key now includes every image
  in the node tree (unlit sign materials feed emission/background, not Base Color — that had merged all signs
  into one blank material) and the Mapping node values (the game's `map.repeat` → KHR_texture_transform; that
  had merged facades with different tiling: Midtown showed 6 window rows instead of 3). Now 364 materials,
  29.7 MB `city.glb`. The dark slab above Midtown's door is Kaan's balcony — it's dark in 7.2 too.
  Lamps: `main.gd` keeps all 192 OmniLights but only the nearest 12 within 40 m of Torii are on (re-checked
  every 0.5 s) → ~118-120 FPS on Kaan's Mac. Dev FPS probe: `godot --path godot -- --fps`.
  Still open: additive lamp cones/pools render as plain translucent (glTF has no additive), tavla NPCs baked
  in as statues, no sea/sky/day-night, web export not set up.
- 2026-10-27 Claude: **real city in Godot.** Exported the static 7.2 world from the running game in the
  browser with three r128 `GLTFExporter` (excluded player/bandit/kaan/bike/sky/marker + the arrays NPCS,
  peds, cars, pickups, nzObjs, parts, clouds, glowSprites, checkpoints + anything with userData.legs/baseY),
  stripped the exporter's huge `extras` (208 MB of userData JSON), then `tools/city/merge_city.py` in
  Blender: 2,702 → 193 materials, 4,812 meshes → 141 chunks of 60 m, 349k tris, 17 MB →
  `godot/assets/city/city.glb`. `city_data.json` = 264 collider boxes, 192 lamp posts, spawn (-24,0,-8).
  `main.gd` instances it, makes every chunk a trimesh collider, forces nearest filtering + vertex colours,
  adds a sodium OmniLight per lamp, spawns Torii at the 7.2 spawn. Known gaps: shop/neon signs come out
  as blank slabs (their text canvases/labels were skipped), some static NPCs (tavla players) are baked
  in, no water shader/sky, no day/night yet, 192 lights untested for web performance.
- 2026-10-27 Claude: **Godot slice step 1 runs** (`godot/`, Godot 4.7.2, GL Compatibility). `scenes/main.tscn`
  → `scripts/main.gd` builds everything in code: SubViewportContainer at 1/3 res + nearest = PS1 pixels,
  blue-hour night env/fog, test plaza (checker ground, 10 window blocks, 6 sodium lamps), input actions
  (WASD/arrows, Shift sprint, Space jump — same as 7.2), player. `scripts/player.gd` = CharacterBody3D,
  mouse-look third-person camera. `scripts/torii_pose.gd` (`ToriiPose`) = port of 7.2 `poseTorii` idle /
  walk / run / airborne onto the GLB's Skeleton3D (T-pose rest: arms get ARMS_DOWN=1.28 first, elbows are
  conjugated into the turned-down frame). Model: `godot/assets/torii/torii.glb` (= tools/torii_model/torii_sheet.glb).
  Dev screenshot: `godot --path godot -- --shot=/abs/out.png [--walk] [--front]`. Headless import/run clean.
  Not yet: Bandit, bike, mission 1, 7.1 city/PS1 textures, save bridge, web export (needs export templates).
- 2026-10-27 Claude: **Torii's sheet model is built** → `tools/torii_model/torii_sheet.glb` (1,500 tris,
  512px nearest-filtered texture packed in, 596 KB) + `torii_sheet_tex.png`; side-by-side in
  `tools/torii_model/compare_sheet_vs_model.png`. Pipeline (run in Blender via MCP, exec the file):
  `sheet_torii.py` build() → `bake_sheet.py` bake(obj, sheet_bleed.png) [projects the sheet's front/back/side
  views + the head close-ups, blended by normal, Cycles EMIT bake] → `sheet_torii.py` rig() → export GLB.
  `silhouette.py` renders ortho silhouettes at sheet scale (IoU vs sheet: front .81 / side .85 / back .81;
  the rest is the filled leg gap + floor shadow in the sheet mask).
  Rig: bones `body, head, arm_m/p, elb_m/p, leg_m/p, kn_m/p` (m = her right/-x, p = her left/+x), all
  pointing up with no roll ⇒ identity rest rotations; REST POSE IS T-POSE. Standing arms-down = rotate
  `arm_p` z −1.25…−1.32 and `arm_m` z +1.25…+1.32 in code. Game pose numbers (three.js Euler XYZ per
  joint, from `poseTorii`) apply directly on top. Known: side views baked a bit of arm/hand colour onto
  the torso/jacket sides (hidden when the arms are down).
  Next: Godot 4 vertical slice in `godot/` (import the GLB, port poseTorii to Skeleton3D, PS1 look).
- 2026-10-27 Claude: wrote `tools/torii_model/sheet_torii.py` (build(): T-pose low-poly Torii from the
  sheet measurements — torso, tied jacket + knot, wide jeans, sneakers, T-pose arms + thumbs, head, hair
  cap / back curtain / shoulder clumps; vertex groups = body, head, arm_*/elb_*, leg_*/kn_*). NOT run yet:
  Blender closed. Next: run build(), compare silhouette to the sheet, then project+bake the sheet
  (`sheet_bleed.png` = sheet with figure colours bled outward, made in the scratchpad — regenerate from
  the sheet if missing), rig with arms-down rest, export GLB.
- 2026-10-27 Claude: Godot installed; sheet measured (shoulders y≈1.71 at 2.2 height scale, arm
  thickness .116→.044, wide jeans legs splay to x≈±.2 at the ankle); `AI_HANDOFF.md` + `AGENTS.md` added.
- 2026-10-26 Claude: shipped ALPHA 7.2 (Torii as Vinrax's PSX model, rigged into the HTML game).
