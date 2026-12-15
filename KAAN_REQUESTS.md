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
- [ ] Puzzle steps in more main missions (5 of 20 have one). (10.7)

### Standing rules from this day
- Near the usage limit: pause the run and restart it automatically after the reset.
- He may add more tasks at any time. Never drop or shorten earlier ones. Queue by difficulty and time, easy first.
