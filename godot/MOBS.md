# MOBS: who lives where (ALPHA 10.9)

For Kaan. Everything below is data in `godot/assets/mobs/regions.json`. Change a number there, save, start the game.
Torii sees the same table in PAUSE → 📘 GUIDE → 👹 Monsters.

## How a pack is picked (10.9)

Every pack throws the tier dice first (`numbers.tiers`): **normal 86%** · **elite 10%** · **super 3%** · **rare 1%**.

- **normal**: one of the area's normal monsters. Every normal monster of an area has the SAME chance.
- **elite**: the same pick, but the pack's leader is big, gold, 3x HP, better loot, with a name (Reis Keko, Müdür Zombi, Kedi Paşa...). (A gate still owing elites gives 28%.)
- **super**: the area's miniboss (Lory, Vergi Memuru, Kapıcı, Dr. Oktagonaopus). Only one miniboss at a time; while one is out, this share goes to normal.
- **rare**: a monster that doesn't belong there (each of the area's rare ones the same chance).
- A tier with nobody she's ready for (level) gives its share to normal. `--spawncheck` throws 4000 a region by day and by night and checks all of this.

Before 10.9 (her save at level 5): Mummy, Terrible Driver, Lory, Vergi and Kapıcı NEVER came (level gates 6-7 + a 5% "rare guest" band), Neon Cin was 2.8% of all packs, the minibosses 0.15-0.22% even at level 15. Now at level 5 all 21 kinds turn up.

## Every area

| Area | Normal (day) | Normal (night 🌙) | 💀 Super | 💎 Rare |
|---|---|---|---|---|
| Cameroon | Mask Spirit | same | - | - |
| Arizona | Scorpion | same | - | - |
| Liverpool | Memory Wisp | same | - | - |
| Capitol Park and the city park | Imp, Long-Nose Witch, Sokak Kedisi, Öküz, Mishka Mushka | Ghost, Skeleton Archer, Long-Nose Witch, Mishka Mushka | Dr. Oktagonaopus | Ghost, Skeleton Archer, Neon Cin, Mummy |
| Grand Bazaar | Sokak Kedisi, Scooter Thug, Evil Thot, Imp | Neon Cin, Sokak Kedisi, Scooter Thug, Keko | Dr. Oktagonaopus | Mummy, Öküz, Ghost |
| Old Sacramento | Skeleton Archer, Ghost, Sokak Kedisi, Imp | Ghost, Skeleton Archer, Keko, Mishka Mushka | Dr. Oktagonaopus | Mummy, Terrible Driver, Neon Cin |
| K Caddesi, the new quarter | Sokak Kedisi, Evil Thot, Keko, Imp | Sokak Kedisi, Evil Thot, Ghost, Keko | Kapıcı | Terrible Driver, Mummy, Neon Cin, Skeleton Archer |
| Capitol Mall and the offices | Zombie, Evil Thot, Imp | Zombie, Ghost, Skeleton Archer | Vergi Memuru | Mummy, Terrible Driver, Mishka Mushka |
| The airport | Öküz, Terrible Driver, Zombie, Imp | Öküz, Terrible Driver, Ghost, Zombie | Dr. Oktagonaopus | Mummy, Sokak Kedisi, Neon Cin |
| Midtown | Terrible Driver, Sokak Kedisi, Evil Thot, Imp | Terrible Driver, Keko, Evil Thot, Sokak Kedisi | Kapıcı | Scooter Thug, Öküz, Ghost |
| The back streets (north-west) | Keko, Scooter Thug, Sokak Kedisi | Keko, Scooter Thug, Ghost | Kapıcı | Terrible Driver, Öküz, Neon Cin |
| The shrine quarter (north-east) | Long-Nose Witch, Imp, Sokak Kedisi, Mishka Mushka | Long-Nose Witch, Neon Cin, Ghost, Mishka Mushka | Dr. Oktagonaopus | Mummy, Ghost, Skeleton Archer |
| The beach | Scorpion, Evil Thot, Sokak Kedisi, Imp | Scorpion, Evil Thot, Ghost, Sokak Kedisi | LORY | Terrible Driver, Zombie, Neon Cin |
| Riverside and the marina | Sokak Kedisi, Ghost, Scooter Thug, Imp | Ghost, Sokak Kedisi, Skeleton Archer, Keko | Dr. Oktagonaopus | Skeleton Archer, Öküz, Long-Nose Witch, Neon Cin |
| The west bank (Ziggurat, CalSTRS) | Mummy, Zombie, Imp | Mummy, Zombie, Ghost | Vergi Memuru, Dr. Oktagonaopus | Neon Cin, Sokak Kedisi, Skeleton Archer |
| Yeşiltepe, the suburbs | Öküz, Sokak Kedisi, Imp, Mishka Mushka | Öküz, Ghost, Keko, Mishka Mushka | Dr. Oktagonaopus | Terrible Driver, Long-Nose Witch, Skeleton Archer |
| The hills and the mountain | Long-Nose Witch, Scorpion, Öküz, Imp | Long-Nose Witch, Ghost, Skeleton Archer, Scorpion | Dr. Oktagonaopus | Mummy, Mishka Mushka, Neon Cin |
| Downtown nightlife (the clubs) | Evil Thot, Zombie, Sokak Kedisi | Evil Thot, Keko, Zombie, Mishka Mushka | LORY | Terrible Driver, Scooter Thug, Neon Cin |

## Every monster

| Monster | Normal in | Super / rare in | From her level |
|---|---|---|---|
| Imp | Capitol Park and the city park, Grand Bazaar, Old Sacramento, K Caddesi, the new quarter, Capitol Mall and the offices, The airport, Midtown, The shrine quarter, The beach, Riverside and the marina, The west bank, Yeşiltepe, the suburbs, The hills and the mountain | - | 1 |
| Zombie (office workers) | Capitol Mall and the offices, Capitol Mall and the offices 🌙, The airport, The airport 🌙, The west bank, The west bank 🌙, Downtown nightlife, Downtown nightlife 🌙 | The beach, The beach 🌙 | 2 |
| Sokak Kedisi (stray cats) | Capitol Park and the city park, Grand Bazaar, Grand Bazaar 🌙, Old Sacramento, K Caddesi, the new quarter, K Caddesi, the new quarter 🌙, Midtown, Midtown 🌙, The back streets, The shrine quarter, The beach, The beach 🌙, Riverside and the marina, Riverside and the marina 🌙, Yeşiltepe, the suburbs, Downtown nightlife | The airport, The west bank | 2 |
| Keko | Grand Bazaar 🌙, Old Sacramento 🌙, K Caddesi, the new quarter, K Caddesi, the new quarter 🌙, Midtown 🌙, The back streets, The back streets 🌙, Riverside and the marina 🌙, Yeşiltepe, the suburbs 🌙, Downtown nightlife 🌙 | - | 2 |
| Evil Thot | Grand Bazaar, K Caddesi, the new quarter, K Caddesi, the new quarter 🌙, Capitol Mall and the offices, Midtown, Midtown 🌙, The beach, The beach 🌙, Downtown nightlife, Downtown nightlife 🌙 | - | 3 |
| Scooter Thug | Grand Bazaar, Grand Bazaar 🌙, The back streets, The back streets 🌙, Riverside and the marina | Midtown, Midtown 🌙, Downtown nightlife | 4 |
| Ghost | Capitol Park and the city park 🌙, Old Sacramento, Old Sacramento 🌙, K Caddesi, the new quarter 🌙, Capitol Mall and the offices 🌙, The airport 🌙, The back streets 🌙, The shrine quarter 🌙, The beach 🌙, Riverside and the marina, Riverside and the marina 🌙, The west bank 🌙, Yeşiltepe, the suburbs 🌙, The hills and the mountain 🌙 | Capitol Park and the city park, Grand Bazaar 🌙, Midtown 🌙, The shrine quarter | 4 (2 at night) |
| Skeleton Archer | Capitol Park and the city park 🌙, Old Sacramento, Old Sacramento 🌙, Capitol Mall and the offices 🌙, Riverside and the marina 🌙, The hills and the mountain 🌙 | Capitol Park and the city park, K Caddesi, the new quarter 🌙, The shrine quarter 🌙, Riverside and the marina, The west bank 🌙, Yeşiltepe, the suburbs 🌙 | 4 (2 at night) |
| Scorpion | Arizona, The beach, The beach 🌙, The hills and the mountain, The hills and the mountain 🌙 | - | 4 |
| Long-Nose Witch | Capitol Park and the city park, Capitol Park and the city park 🌙, The shrine quarter, The shrine quarter 🌙, The hills and the mountain, The hills and the mountain 🌙 | Riverside and the marina 🌙, Yeşiltepe, the suburbs, Yeşiltepe, the suburbs 🌙 | 5 |
| Öküz | Capitol Park and the city park, The airport, The airport 🌙, Yeşiltepe, the suburbs, Yeşiltepe, the suburbs 🌙, The hills and the mountain | Grand Bazaar, Midtown, The back streets, Riverside and the marina | 5 |
| Neon Cin | Grand Bazaar 🌙, The shrine quarter 🌙 | Capitol Park and the city park 🌙, Old Sacramento 🌙, K Caddesi, the new quarter 🌙, The airport 🌙, The back streets 🌙, The beach 🌙, Riverside and the marina 🌙, The west bank, The west bank 🌙, The hills and the mountain 🌙, Downtown nightlife 🌙 | 5 |
| Mummy | The west bank, The west bank 🌙 | Capitol Park and the city park 🌙, Grand Bazaar, Grand Bazaar 🌙, Old Sacramento, Old Sacramento 🌙, K Caddesi, the new quarter, Capitol Mall and the offices, Capitol Mall and the offices 🌙, The airport, The airport 🌙, The shrine quarter, The shrine quarter 🌙, The hills and the mountain, The hills and the mountain 🌙 | 4 |
| Terrible Driver | The airport, The airport 🌙, Midtown, Midtown 🌙 | Old Sacramento, K Caddesi, the new quarter, Capitol Mall and the offices, The back streets, The back streets 🌙, The beach, Yeşiltepe, the suburbs, Downtown nightlife, Downtown nightlife 🌙 | 5 |
| LORY (miniboss) | - | The beach, The beach 🌙, Downtown nightlife, Downtown nightlife 🌙 | 5 |
| Vergi Memuru (miniboss) | - | Capitol Mall and the offices, Capitol Mall and the offices 🌙, The west bank, The west bank 🌙 | 5 |
| Kapıcı (miniboss) | - | K Caddesi, the new quarter, K Caddesi, the new quarter 🌙, Midtown, Midtown 🌙, The back streets, The back streets 🌙 | 5 |
| Dr. Oktagonaopus (miniboss, NEW 10.9) | - | Capitol Park and the city park, Capitol Park and the city park 🌙, Grand Bazaar, Grand Bazaar 🌙, Old Sacramento, Old Sacramento 🌙, The airport, The airport 🌙, The shrine quarter, The shrine quarter 🌙, Riverside and the marina, Riverside and the marina 🌙, The west bank, The west bank 🌙, Yeşiltepe, the suburbs, Yeşiltepe, the suburbs 🌙, The hills and the mountain, The hills and the mountain 🌙 | 5 |
| Mishka Mushka (NEW 10.9) | Capitol Park and the city park, Capitol Park and the city park 🌙, Old Sacramento 🌙, The shrine quarter, The shrine quarter 🌙, Yeşiltepe, the suburbs, Yeşiltepe, the suburbs 🌙, Downtown nightlife 🌙 | Capitol Mall and the offices 🌙, The hills and the mountain | 2 |
| Mask Spirit | Cameroon | - | 1 |
| Memory Wisp | Liverpool | - | 1 |

Bosses (CEO Karen, the Filthy Cruze, Kara Çarşı Ağası) only come in their missions. The loot goblin has its own timer (loot_goblin.gd).

## The two new ones (10.9)

- **Dr. Oktagonaopus** (`okto`, enemy.gd + mob_models.gd `okto()`): an original mad scientist (lab coat, rubber gloves, wild white hair, big green goggles) floating on a brass belt pod with TEN jointed teal tentacle arms. Never flies straight (`_okto_jitter`), wide tentacle sweeps (`tent`), a telegraphed `!` grab that flings her (`grab`), throws lab junk (`junk`). Miniboss: 330 HP base, scaled by Balance like the others. Drops: the miniboss weapon + lira + gear, PLUS an extra better gear piece and a nazar (items.gd). Super in the park, bazaar, Old Sac, airport, shrines, riverside, west bank, suburbs and hills.
- **Mishka Mushka** (`mishka`): knee-high pastel tricksters, too-big heads, mismatched glowing eyes, stitched grins. Gangs of 3-4; one sits in the street disguised as a pink present, the rest hide unseen; walk within 2.6 m of the present (or hit it) and they all pop out. A hit can steal 3-8₺ and it runs off for ~3 s (kill it: twice the lira back). 30% of hits land on a puff of smoke and it reappears behind her (7 s cooldown). 30 HP base, 4 dmg. Drops lokum 30%. Normal in the park, shrines, suburbs, Old Sac at night, nightlife at night.

## The rules

- **Packs**: 1-3 monsters live at a camp spot, wander about and leave her alone until she is 13 m away (17 m for shooters, +3 m at night). On the bike only 7 m, so she can ride past.
- One starts a fight, only its own pack helps. When she gets 32 m away they give up, go home and heal.
- Beaten packs come back after 3-5 minutes (maybe as somebody else), never within 25 m of her and never while she looks (past 80 m they may, that is a few pixels).
- **How many fight her at once**: 3 by day, 4 at night, +1 for every 8 levels, 6 at most. The others wait at home. One she hits herself always fights back.
- **Surges**: the only ambush left. Every 6-12 minutes of free play: "Bir şey geliyor..." 5 seconds before, then a portal with 3-6 of that area's monsters, two at a time. At night from level 6 it is a miniboss 15% of the time. She can ride away (60 m) or wait 100 s and it closes.
- After a surge 3 to 4.3 minutes of calm: no surge, no street event, monsters half as nosy. No surge during a quest, a mission fight, a street event, a quiz or a cutscene, nor right after one (90 s after a street event).
- Mission, quest and hunt monsters are as before and are never held back (so a hunt or mission fight can go over the limit). A job that counts street monsters gets that kind sent near her.
- Monster talk: 2 bubbles at once.
- Fewer monsters die now, so each street one pays more: x1.4 XP and lira, x1.6 out of a portal.

## The numbers to play with (`"numbers"`)

| Number | Does |
|---|---|
| `tiers` | normal / elite / super / rare in % (10.9) |
| `share` | (unused since 10.9: the old home / wanderer / rare split) |
| `pack`, `pack_max` | how big packs are (size, weight), the biggest pack per monster |
| `cap`, `cap_night` | most monsters loaded round her, extra at night |
| `attack_day`, `attack_night`, `attack_per_levels`, `attack_max` | how many fight at once |
| `see`, `see_shooter`, `see_night`, `see_bike` | metres until they notice her |
| `leash`, `leash_home` | metres until they give up |
| `respawn` | seconds until a pack is back |
| `surge_gap`, `surge_first`, `surge_max`, `surge_wave`, `surge_time`, `boss_surge` | the surges (seconds) |
| `calm_after_surge`, `calm_after_event` | the quiet after (seconds) |
| `xp`, `lira`, `surge_xp`, `surge_lira` | pay |
| `camps` (in a region) | how many of its spots are lived in, [day, night]; `per` = spots in a 40 m square |

**Moving a region** (the mall rebuild): change its `shapes` and `at`. The first region in the list that holds a spot wins. Then run

    godot --headless --fixed-fps 10 --path godot -- --regioncheck --rcsec=60 --savedir=/some/dir

and look for `REGIONCHECK done bad=0` (it also checks that the gossip in `scripts/review.gd` `HINTS` is still true). After changing who lives where or the tiers also run `--spawncheck` (headless, a few seconds) and look for `SPAWNCHECK done bad=0`.
