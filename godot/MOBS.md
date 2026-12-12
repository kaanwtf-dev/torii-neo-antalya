# MOBS: who lives where (ALPHA 9.5)

For Kaan. Torii never sees this list: she finds out by walking around and from gossip (E next to a passer-by).
Everything below is data in `godot/assets/mobs/regions.json`. Change a number there, save, start the game.

## All the monsters

"Home" = the 70%. "Also seen" = the 25% wanderers. On top of that about 5% are rare guests from anywhere odd.

| Monster | Home | Also seen | When | How common | From her level |
|---|---|---|---|---|---|
| Imp | The airport; Midtown; The shrine quarter (north-east); The hills and the mountain; Capitol Park and the city park (day) | Grand Bazaar; Old Sacramento; Capitol Mall and the offices; The back streets (north-west); The beach; Riverside and the marina; The west bank (Ziggurat, CalSTRS); Yeşiltepe, the suburbs; Downtown nightlife (the clubs) | day + night | common | 1 |
| Zombie (office workers) | Capitol Mall and the offices; The west bank (Ziggurat, CalSTRS) | Capitol Park and the city park; Old Sacramento; The airport; Midtown; The back streets (north-west); The shrine quarter (north-east); The beach; Yeşiltepe, the suburbs; Downtown nightlife (the clubs) | day + night | normal | 2 |
| Sokak Kedisi (stray cats) | Grand Bazaar; Midtown; The beach; Riverside and the marina; Yeşiltepe, the suburbs; Downtown nightlife (the clubs); Old Sacramento (day) | Capitol Park and the city park; Capitol Mall and the offices; The airport; The back streets (north-west); The shrine quarter (north-east); The west bank (Ziggurat, CalSTRS); The hills and the mountain | day + night | common | 2 |
| Keko | The back streets (north-west) | Grand Bazaar; Old Sacramento; Midtown; Riverside and the marina; Yeşiltepe, the suburbs; Downtown nightlife (the clubs) | day + night | normal | 2 |
| Evil Thot | The beach; Downtown nightlife (the clubs) | Grand Bazaar; Capitol Mall and the offices; Midtown | day + night | normal | 3 |
| Scooter Thug | Grand Bazaar; The back streets (north-west) | Riverside and the marina | day + night | normal | 4 |
| Ghost | Old Sacramento; Riverside and the marina; Capitol Park and the city park (night); Capitol Mall and the offices (night); The hills and the mountain (night) | The airport; The back streets (north-west); The shrine quarter (north-east); The beach; The west bank (Ziggurat, CalSTRS); Yeşiltepe, the suburbs | day + night | normal | 4 (2 at night) |
| Skeleton Archer | Old Sacramento; Capitol Park and the city park (night) | Capitol Mall and the offices; Riverside and the marina; The hills and the mountain | day + night | normal | 4 (2 at night) |
| Scorpion | Arizona; The beach; The hills and the mountain (day) | - | day + night | normal | 4 |
| Long-Nose Witch | Capitol Park and the city park; The shrine quarter (north-east); The hills and the mountain | - | day + night | normal | 5 |
| Öküz | The airport; Yeşiltepe, the suburbs | Capitol Park and the city park; Midtown; The hills and the mountain | day + night | normal | 5 |
| Neon Cin | Grand Bazaar (night); The shrine quarter (north-east) (night) | - | night | normal | 5 |
| Mummy | The west bank (Ziggurat, CalSTRS) | - | day + night | normal | 6 |
| Terrible Driver | The airport; Midtown | - | day + night | normal | 7 |
| LORY (miniboss) | no home: a rare guest in The beach; Downtown nightlife (the clubs) | - | day + night | rare | 6 |
| Vergi Memuru (miniboss) | no home: a rare guest in Capitol Mall and the offices; The west bank (Ziggurat, CalSTRS) | - | day + night | rare | 6 |
| Kapıcı (miniboss) | no home: a rare guest in Midtown | - | day + night | rare | 6 |
| Mask Spirit | Cameroon | - | day + night | normal | 1 |
| Memory Wisp | Liverpool | - | day + night | normal | 1 |

Bosses (CEO Karen, the Filthy Cruze, Kara Çarşı Ağası) only come in their missions. Minibosses have no packs.
Now and then a pack has a leader: bigger, gold, 3x the health, better loot, with a name of his own (Reis Keko, Müdür Zombi,
Kedi Paşa...). Chance: 5% + 1% per level (15% at most), +5% at night.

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
| `share` | home / wanderer / rare in % |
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

and look for `REGIONCHECK done bad=0` (it also checks that the gossip in `scripts/review.gd` `HINTS` is still true).
