# Kaan's requests: running log

Everything Kaan asked for, written down so nothing gets lost or shortened between updates.
Tick an item `[x]` with the version that did it. Queue order: easy and quick first, then harder.

## 2026-12-13 (after 9.7.1)

### Batch A: the 5-round run, started 2026-12-13 19:05
- [x] Quiz EXAMPLES panel: "the answer: Biraz indirim yapar mısınız" showed the "English" line in Turkish too. Fix it and sweep every quiz and lesson for the same problem. (done in 9.8)
- [x] Improve the quizzes and lessons of all 16 units. Teach her better, with a "why" after each answer. (done in 9.8)
- [x] A hint she can ask for several times. Ask her whether she wants a visual hint, then give: an emoji picture, the word split by colour (root·suffix·ending), first letters revealed one by one. (done in 9.8)
- [x] Weapons: he barely sees them any more. Make sure they drop and can be bought. (done in 9.8)
- [x] Torii's animations: the celebrate looks off; idle, jump, landing and the rest should be better overall. (9.9) (done in 9.9)
- [x] Replay finished missions, harder, with the unit's missed words plus new words. Less XP and gold than the first clear. Offer the replays to her. (10.0) (done in 10.0)
- [x] Side missions tied to the textbook units, WoW-style: collect drops (they don't always drop), small puzzles, talk and deliver chains. (10.0) (done in 10.0: one per unit, 16; a second one per unit is still open)
- [x] Mission quality: not just killing monsters; add puzzle steps. (10.0) (done in 10.0: Turkish steps in 5 missions; more puzzle steps inside main missions still possible)
- [x] Scaling: monsters, skills and her attacks should scale well at every level. (10.1) (done in 10.1: Balance curves, --balcheck table)
- [x] Overall city visuals. (10.2) (done in 10.2: Yeşiltepe suburb dressed — cottages, fences, street trees, centre lines, warm windows; the plain lot south of downtown and flat plazas still open)

### Batch B: bug fixes sent during batch A (queued as a quick round right after 9.8)
- [x] GÖKDELEN · SKYSCRAPER: another building sits inside it, overlapping and flickering (seen while riding at dusk, Mission 2 THE SIMIT HUNT, near the entrance with the "GÖKDELEN · SKYSCRAPER" sign). (done in 9.8.1)
- [x] An empty, plain green area behind the Ziggurat. Add a **Tree House Cafe** there where she can buy coffee. (done in 9.8.1)
- [x] After she kills monsters, the quiz pops up with no delay and she accidentally clicks an answer. Add a short wait or a "Ready for the quiz?" step. (done in 9.8.1)
- [x] Move fullscreen off the X key (she hits it by accident). Ideally the game starts in fullscreen window mode on its own. Only if it's easy. (done in 9.8.1)

## 2026-12-14 (after 10.2)

### Batch C: leftovers from the 5-round run (Kaan: "Yes")
- [x] Make the --cfplay test bot finish reliably (it hung at quest-step starts: u03_osman drop, u07_rifat collect, the ship-party bulb). (10.3) (done in 10.3)
- [x] --streetwalk=overlap shows bad=194 (mostly meshes stacked at 0,0,0, 2 floating props near Yeşiltepe, canopy_light vs vic_apt). Fix the real ones. (10.3) (done in 10.3)
- [x] Bare city spots: the plain asphalt lot between downtown and Yeşiltepe, the flat grey plazas (HOME, riverside), no kerbs or sidewalks on the suburb roads. (10.3) (done in 10.3)
- [x] Check that the game really starts fullscreen on his Mac (only tested windowed so far). (10.3) (done in 10.3: checked with the screen locked, so the switch got a retry; still look once by hand) (Kaan confirmed in 10.5.1: "yeah fullscreen works bro")
- [x] A second side quest per textbook unit (about 2 per unit asked; 1 per unit exists). (10.4) (done in 10.4)
- [x] Real puzzle steps (lamps, signs, boxes etc.) inside the main missions, not just kill steps. (10.4) (done in 10.4: 5 missions, simit doner totes anne bday)

### Batch D: Turkish teaching research (asked 2026-12-14)
- [x] One agent dedicated to researching how to teach Turkish to American (English-speaking) learners, academic, based on real sources. (done in 10.5)
- [x] Use that research to improve the Turkish teaching methods: the quizzes and the lessons. (10.5) (done in 10.5)
- [x] Fix the bugs in the quizzes and lessons and improve them. (10.5) (done in 10.5)
- [x] Make them more engaging, with funny things that help her remember easily. (10.5) (done in 10.5)

### Batch E: sent during the 10.5 run (2026-12-14 evening)
- [x] Fullscreen on launch: Kaan confirmed it works on his Mac ("yeah fullscreen works bro") -> tick the batch C fullscreen item. (done in 10.5.1)
- [x] Replace Öğretmen Yıldız (the replay NPC by HOME) with **MERT**: a guy who smokes cigarettes, sometimes farts and laughs "Buhah", flips his zippo, talks about cinema, Tarantino and tarantulas, etc. Keep his replay job. (10.5.1) (done in 10.5.1)
- [x] MERT's look: a real model with a moustache and a cigarette ("camel soft" — a soft pack). (10.5.1) (done in 10.5.1: plain tan soft pack, no brand)
- [x] Quizzes: after a right or wrong answer it moves on to the next question by itself, so she can't read the feedback at the bottom (seen in the LEARN TEST typing quiz: "Not yet — one more try! The ending copies the last vowel..."). Never auto-advance: she moves on herself (E / Enter / a NEXT button), in every quiz kind. (10.5.1) (done in 10.5.1)
- [ ] After MERT: make Kaan a list of ALL NPCs (name, where, role, current lore). He'll send new names and lore; then rewrite each NPC's lore from what he says while keeping what's already built. (list made in 10.5.1: NPC_LIST.md, 106 numbered entries; waiting for Kaan's names/lore)

### Batch F: "do the other stuff for now" (2026-12-14 night; NPC list waits for Kaan)
- [x] Old saved misses from before 10.5 still keep wrong accepted answers (e.g. oturardım): migrate them to the fixed data. (10.6) (done in 10.6)
- [x] --cfplay flake: a u05_ipek drop landed at y 0.7 on something near (-111,-68) the bot couldn't reach. Make drop placement always reachable. (10.6) (done in 10.6)
- [x] Research leftovers: end-of-unit diary sentence, -di/-miş and -de/-den/-e contrast mini-games, ı/i + ü/u listening pairs, XP for reviews done on time, more example sentences about Torii, Bandit and Kaan. (10.6) (done in 10.6)
- [x] Puzzle steps in more main missions (5 of 20 have one). (10.7) (done in 10.7: 15 of 20 now)

### Batch G: NPC list answers + new mobs + a skill (2026-12-14 night) — Kaan's words kept as sent
Rule: "only change the ones i tell you and change the models if i tell you or based on their name or who they are". Keep everything built (ids, quests, lessons, saves).
- [x] #6 (now NERMİN HANIM 💌, Kaptan Rıza's story, quests.json riza) → **Saime teyze**: Burak's Mom, Burak is Kaan's bestie. (done in 10.8)
- [x] #17 (now BARMEN DENİZ 🍹, MISSION 7 BEACH DAY) → **Barmen Müşrefa**. (done in 10.8)
- [x] #22 (now AYŞE TEYZE, unit 1 tutor at Old Soul) → **Aunt Remy**: "(Subtly add that she does some stuff that is crazy)(dont make this obvious as she might get mad at me this is toriis actual aunt)". Keep it kind and subtle. (done in 10.8)
- [x] #33 (now ŞAHİN THE DRIVER, unit 12 tutor) → **Driver Anderson**: "He's spiffy, in a suit, very good with women, and orders starbucks coffee" (generic coffee-chain cup in the model/lines, no real logo). (done in 10.8)
- [x] #34 (THE LITTLE COUSINS, unit 13 tutor): "dont say blonde cousins anywhere just make all the cousins blonde lol" — remove the word blonde everywhere, make every cousin model blonde. (done in 10.8)
- [x] #36 (now DR. ECE, unit 15 tutor) → **Dr. Ahmed Kaan**. (done in 10.8)
- [x] #41 (LITTLE BLONDE COUSINS 👧👦, plural tutor by HOME) → rename to just **Little Cousins**. (done in 10.8)
- [x] #44 (now BAHÇIVAN NURİ 🌱, ecek tutor) → **Bahçıvan Dızzo**. (done in 10.8)
- [x] #45 (now DEFNE (7) 🪁, mi tutor) → **Katie**: Torii's friend from college, lives in SF (an adult now, model to match). (done in 10.8)
- [x] New mob **Dr. Oktagonaopus**: "very chaotic mob, that looks like dr. octopus from spiderman, but he is flying with so many octopus arms". Make an ORIGINAL mad-scientist look (lots of flying mechanical tentacle arms, chaotic), not a copy of the Marvel character. (done in 10.9)
- [x] New mob **Mishka Mushka**: "little mischevous creatures kinda creepy, they trick torii". (done in 10.9)
- [x] Change one of Torii's skills into **Sniff**: "She maybe drags all the mobs around her with a sniff and pushes them out. She should say 'It sniffs in here'" (wrong grammar on purpose, keep it). Same key as the skill it replaces. Kaan picked: **Sniff replaces Cocktail Splash**. (done in 10.9)
- [x] Mob spawning: "the mobs man, they should be arranged in a way that all of them spawns at some point, i only saw certain mobs, so make sure, there are regions with certain % chance of spawning in varied rarities and stuff, maybe make all mobs in their regions spawn at a same % but elite ones super ones and rare ones in different %". Every mob type has a home region and really spawns there; within a region the normal mobs share an equal chance; elite / super / rare variants each get their own (lower) %; prove with a spawn-count check that every mob appears. (10.9) (done in 10.9)
- [x] "why this window keeps popping up? is it a bug?" (photo: 💬 SAHNE · A LITTLE SCENE — Karakolda, the police-station scene). Cause: every 5 kills a lesson is due; once she has had all 3 lessons of her unit (until Kaan's next mission unlocks the next unit) each one is a revision, and lessons.gd next_lesson replays the SAME unit scene first on half of them (randf() < .5). Fix: the scene replays at most once a day per unit (or when it has something new), and revisions after the 3 lessons come less often (about every 10-12 kills instead of 5). (10.8) (done in 10.8)
- [x] "what happened means ne oldu why it says 8 letters and ne oldugunu" (2 photos, HOCA'NIN QUİZİ · MINI QUIZ, typed "what happened = ne ___"). The item (turkish.json, from the police scene "Ne olduğunu anlatır mısınız?") wants "olduğunu" but its prompt says just "what happened", which is "ne oldu". The data accepts both, yet one run graded "oldu" Correct and another said "Not yet — starts with o and has 8 letters": the typed/recall twin (hard / recall_q / hoca plan) keeps only the first answer. Fix: give such items their context ("Could you tell me what happened? = Ne ___ anlatır mısınız?"), carry ALL accepted answers into every twin (hard, tiles, hoca re-ask, SRS, missed list) and into hints/letter counts, and don't print the same line twice in the feedback. Add a --teachcheck rule: a prompt whose English is a full sentence on its own must accept its standalone Turkish, or show context. Sweep for the same kind of item. (10.8) (done in 10.8)
- [x] "move mert to a little further location from my home lol and make him sit on a plastic chair with turkish tea": move the replay MERT a bit further from HOME (still easy to find, minimap dot + quest log 🔁 still work), sitting on a plastic chair (the classic white/red plastic café chair) with a tulip glass of Turkish tea (çay) on a saucer, maybe a little table. Keep the cigarette, zippo, farts and "Buhah". (10.8) (done in 10.8)
- [x] "bro remove the freaking rugs they are inside stuff" (photo: a big pink/coral diamond "rug" on a plaza with a brown prop sticking through it). These are the 10.3 plaza tile medallions (kinds/54_temiz.gd). REMOVE them all (not just move). Do this FIRST in 10.8. (10.8) (done in 10.8)
- [x] "these units should say what the topic is maybe even detail when she hovers with mouse" (photo: MERT's replay list "1. M1 · THE AVOCADO RUN · Unit 1 ..."). Each row shows the unit's topic (e.g. "Unit 2 · to be: -im/-sin, I'm a student"), and hovering a row with the mouse shows a detail tooltip/panel: the unit's grammar points, a few key words, her mastery % and missed-word count, best/replay count. Do the same anywhere else units are listed (quest log, lesson banners) if it fits. (10.8) (done in 10.8)

### Batch H: real weather (2026-12-14 night, "after all that")
- [x] "add a function to have real weather forecast of sacramento based on real life, sunrise, sunset, rain, fog etc": the game's sky, sun times and weather follow Sacramento's real weather right now (free no-key forecast API, e.g. Open-Meteo, city coordinates only — no personal data; cache it; when offline fall back to the current made-up weather; never block the game while it loads). Real sunrise/sunset drive day/night; rain, fog, clouds, wind, maybe thunder, matching the real conditions. A small HUD/phone line showing the real weather in Turkish + English is a nice touch. (11.0) Kaan: "it should show Celcius and fahrenheit side by side" — every temperature shown as e.g. 11°C / 52°F. (done in 11.0)
- [x] "also reaction to cold and heat by torii, saying some stuff here and there subtly not too much very minor reaction": rare, short lines/gestures from Torii when it's cold (e.g. rubs arms, "Brr… hava soğuk") or hot ("Çok sıcak…", fans herself), rain/fog too maybe; long cooldowns, never spammy. (11.0) (done in 11.0)

### Batch I: polish leftovers (2026-12-15, Kaan: "Yes" to a polish round) (11.0.1)
- [x] Mishka Mushka "lead her the wrong way" trick (planned in 10.9, not built). (11.0.1) (done in 11.0.1)
- [x] Dr. Oktagonaopus floats through buildings: keep him out of walls/props. (11.0.1) (done in 11.0.1)
- [x] Mishka gangs may show up too often (290 met in --regioncheck): tone down if needed. (11.0.1) (done in 11.0.1)
- [x] Odd pink oval on the ground near Saime teyze: find what it is and fix/remove. (11.0.1) (done in 11.0.1)
- [x] Fan gesture (hot-weather reaction) holds her weapon by her face: hide/lower the weapon during it. (11.0.1) (done in 11.0.1)
- [x] Lightning flash never seen in a shot: check the storm look. Snow shows as light rain (fine for Sacramento, just check). (11.0.1) (done in 11.0.1)
- [x] Test-side leftovers: full --cfplay arena replay too slow, "Invalid polygon data" errors from hud.gd _grad, Sniff has no headless test, Driver Anderson's cup never seen in a shot. (11.0.1) (done in 11.0.1)

- [x] "Attacking or clicking should cancel the animation btw, it causes problems when she is in a fight": any non-combat animation/gesture on Torii (weather fan/shiver from 11.0, idle emotes, dance, sit, phone pose, etc.) is cancelled at once when she attacks, clicks, uses a skill or dodges; the weapon comes back instantly; gestures don't start with mobs close by. (11.0.2) (done in 11.0.2)

### Batch J: DETAIL update (2026-12-15, "Next big update") — interview first
- [ ] "Next big update, make sure all models and textures look like this level of detail, not too much but check the character models from these screenshots" (6 phone screenshots of "how Vancouver / Rome / California must feel like" PS2-era renders, saved in assets/screenshots/style_ref_1215/, never committed): PS2-era detail for ALL models and textures — characters with painted, readable faces (eyes, brows, mouths, wrinkles on old people, sunglasses, hair with shape), clothes with folds/seams/denim/knit textures, real proportions, hands; props and buildings with clean painted textures (stone, cobbles, stucco, fountains, café tables, cups, newspaper, fruit crates); warm lighting. "Not too much" — not photoreal, PS2 style. Plan + interview before building. Interview 2026-12-15: people first (Torii texture polish only, then Kaan, Bandit, NPCs), then props, then buildings. Test of 3 ways (shots11): Kaan: "just use these fam ai gen is the best result. blender and the other one looks like shit cco shit too." → METHOD = AI 3D generator (Higgsfield Rodin, ~3 credits/character, then 2k tris / 512px, auto-rigged to the 13 NPC bones). Higgsfield balance was 1.9 credits (free plan) on 2026-12-15, so Kaan has to top up before the rollout. UPDATE: no paying; free route = Tencent Hunyuan 3D web (hy3d.tencent.ai, ~4-5 free gens/day, driven via Claude in Chrome) → hybuild.py PS2 crunch (2000 tris, 512 atlas, rigged, walks) → code variants. Test shots in shots12. Kaan 2026-12-15: "Yes, roll it out" → ALPHA 11.1 · DETAY queued for after the weekly reset (Sat Dec 20 1 PM; weekly was 88%).

- [ ] "dont forget to add Sacramentans too, not everyone should be turks, add stereotypical sacramento, norcal and california people too to npcs": the new AI NPC bases must include Sacramento / NorCal / California types, not just Turks (e.g. state worker with a lanyard and coffee, Midtown hipster with a fixie bike, outdoorsy NorCal dad in a fleece vest and hiking boots, surfer / skater, Central Valley rancher in a cowboy hat, farmers-market hippie, yoga mom with a mat, tech bro in a vest, lycra road cyclist, purple-jersey basketball fan, generic, no real logos). Fond, funny stereotypes, never mean or ethnic. Mix them into the street crowds and some named NPCs. (DETAIL update)

- [ ] "have at least 50 different npc types": the DETAIL rollout needs 50+ clearly different NPC types (different body/outfit/role, not just recolours). Plan: ~30 Hunyuan bases (4-5 free/day, generated daily from the reset on) + ~20 strong variants of them (new hats/hair/props/outfit textures), recolours on top for crowds. Type list:
  TURKISH/ANTALYA (25): 1 old uncle w/ flat cap (done) 2 teyze in headscarf (done) 3 young man bomber jacket (done) 4 young woman denim (done) 5 simit seller w/ tray on head 6 çay waiter w/ tray 7 fisherman w/ rod + vest 8 barber in white coat 9 tavla-playing grandpa 10 kebab cook w/ apron 11 taxi driver (moustache, polo) 12 student w/ backpack 13 schoolgirl uniform 14 businessman suit 15 imam-style elder w/ prayer beads (respectful) 16 football fan w/ scarf (generic colours) 17 street musician w/ bağlama 18 bazaar fruit seller 19 grandma w/ shopping trolley 20 hipster barista 21 police officer 22 street sweeper (orange vest) 23 tourist w/ sunhat + camera 24 delivery moped courier 25 kid w/ balloon
  SACRAMENTO/NORCAL/CALIFORNIA (25): 26 state worker w/ lanyard (done) 27 Midtown hipster + fixie 28 fleece-vest hiker dad 29 surfer 30 skater kid 31 Central Valley rancher cowboy hat 32 farmers-market hippie 33 yoga mom w/ mat 34 tech bro vest 35 lycra road cyclist 36 purple-jersey hoops fan 37 lobbyist in a suit near the Capitol 38 legislative intern 39 river rafter / kayaker 40 food-truck cook 41 homeless veteran (dignified, kind) 42 jogger on the river trail 43 Gold Rush re-enactor in Old Sac 44 college student w/ hoodie 45 retiree in a visor + golf polo 46 dog walker w/ several leashes 47 craft-beer bearded guy in flannel 48 nurse in scrubs 49 firefighter 50 mail carrier
  Generic designs, no logos, fond stereotypes, never mean or ethnic. (DETAIL update, from the Dec 20 reset)

- [x] TORII's own request (2026-12-16, texted to Kaan with a photo of the HOCA'NIN QUİZİ "Bandit ayakkabımı çiğnemiş" feedback): "It would also be helpful if I could click that yellow sentence after I know the answer, just to hear the pronunciation, to make sure I'm saying it correctly." (done in 11.0.3)

### Standing rules from this day
- Near the usage limit: pause the run and restart it automatically after the reset.
- He may add more tasks at any time. Never drop or shorten earlier ones. Queue by difficulty and time, easy first.
