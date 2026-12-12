# TÜRKÇE · the city's Turkish (8.3)

Turkish is the point of this game: Kaan made it so Torii learns Turkish (*Teach Yourself Turkish*, 16 units) while
she plays. Everything new in the living city should speak real Turkish and, where it fits, teach it. This page is
for everyone who adds things to the city. The words live in `godot/assets/lessons/sehir.json`; the code that serves
them is `godot/scripts/sehir.gd` (class `Sehir`, all static).

## What she sees

- **Signs, shops and streets are real Turkish.** Shop signs (FIRIN, ECZANE, BAKKAL…) and their full names
  (DENİZ FIRINI, LALE ECZANESİ…), street plates (LALE SK., ATATÜRK CAD.), road signs (DUR, YAVAŞ, GİRİLMEZ…),
  bus stops, vendor cries, the things people say, graffiti.
- **📖 E · OKU** ("oku" = read!): when she stands at a sign whose word she doesn't know yet, a cyan prompt floats
  over it. E gives the word card (the course's own card: WORDS +1, spoken, 3 XP), how to say it, and an example
  sentence. Once she knows the word, no sign with that word ever prompts again. Nothing to collect, nothing nags.
- **The city hands her a word now and then** when she meets a thing (a gull, a cat, fog): at most one every 75 s,
  none in the first 40 s, never in a fight (a monster within 20 m), a call, a cutscene, a lesson or a quiz, never one
  she knows, and words above her book unit only now and then.
- **City words come back in quizzes**: the vocab quiz every 4 new words, tavla's warm-up, and every unit revision now
  starts with one city word she learned (`Sehir.mix`). Wrong answers go on her missed list like any other.
- PAUSE → 📘 GUIDE has a "Reading the city" section with her count.

Nothing new is saved: a word she learned goes into her existing `words` list (the same as every other word).

## How to call it

```gdscript
Sehir.w("firin")                 # {id, tr, en, e, u, a, say?, sign?, where, ex: [tr, en]}   ({} + one warning if unknown)
Sehir.sign("dur")                # "DUR": the word's sign text, or a shop kind's sign word, else the word in capitals
Sehir.shop_name(rng, "eczane")   # {kind, id, sign: "ECZANE", name: "LALE ECZANESİ", en, extra: ["NÖBETÇİ ECZANE"]}
Sehir.shop_name(rng)             # any shop kind
Sehir.shop_names("firin")        # ["DENİZ FIRINI", "ÖZ ANTALYA FIRINI", ...]: every full name, fixed order (for variants)
Sehir.street_name(7, "sokak")    # "Limon Sokak"   kinds: sokak, cadde, bulvar, mahalle   (same key = same name)
Sehir.street_at(x, z)            # {name, sign: "ATATÜRK CAD.", kind, line}: the downtown grid street nearest (x, z)
Sehir.street_sign("Lale Sokak")  # "LALE SK."
Sehir.stop(rng)                  # {name: "Saat Kulesi", en, sign: "SAAT KULESİ", routes: ["AT01  Saat Kulesi – Üniversite"]}
Sehir.line("simitci", rng)       # ["Simit! Taze simit!", "Simit! Fresh simit!"]  (favours lines at her unit)
Sehir.graffiti(rng)              # a graffiti word entry (its "sign" is the wall text)
Sehir.teach("marti", at)         # true if she got the card now. at = Vector3 or Node3D (optional; > 14 m away = no)
Sehir.spot(at, "firin", "DENİZ FIRINI")    # a readable sign: 📖 E · OKU when she is within 3 m
Sehir.spot(at, "marti", "", "meet")        # teaches its word (paced) when she walks within 7 m
Sehir.knows("firin") / Sehir.fits("firin") # she knows the word / its unit is at or below hers
Sehir.upper("lale eczanesi")     # "LALE ECZANESİ"
```

`rng` can be the kit's cell `RandomNumberGenerator` (same answer every launch), an int (a fixed pick), or nothing
(random).

**A kit kind with readable signs.** Never call `Sehir.spot()` inside `place`: Props still drops placements after
`place` returns (density, keep-clear, overlap, walls), and a spot for a dropped sign floats 📖 over empty pavement.
Put `"read": [id, text]` on the placement instead; Props registers it only for placements it keeps, and forgets it
when the cell unloads. And a kind's `build` runs once, with no rng: make one mesh per name and let the placement's
variant `v` pick both the mesh and the text, so the sign she sees is the sign she reads.

```gdscript
var NAMES := Sehir.shop_names("firin")                       # fixed order: variant v = NAMES[v]
Props.register("firin_sign", {
	"build": func(): return NAMES.map(func(n): return Kit.sign(n, 1.6)),   # crisp text with real İ Ş Ğ Ü Ö Ç
	"place": func(rect, rng, cell):
		var out := []
		# ... pos, yaw from the CityMap slots ...
		var v: int = rng.randi() % NAMES.size()
		var a := Props.at(pos, yaw, v)
		a["read"] = ["firin", NAMES[v]]                         # [id, text] or [id, "", "meet"]
		out.append(a)
		return out,
})
```

A road sign is the same with one text: `Kit.sign(Sehir.sign("dur"))` and `"read": ["dur", Sehir.sign("dur")]`.
`Kit.text_tile(Sehir.sign("dur"))` puts a short word into the atlas.

Outside the kit, call `Sehir.spot(at, id, text)` yourself. `spot` with a Node3D uses its live position: register it
after it is in the tree (a kind's `spawn` node is a good `at`); a spot whose node is freed drops out by itself. Spots
are cleared on a reload. Sehir is set up before Props in `main.gd`, so kinds can call it from `register` / `spawn`.
`teach()` checks the cheap things first (known, the pace clocks, distance), so calling it now and then from a thing's
own timer is fine; for "teach when she walks past" use a `"meet"` spot rather than calling it every frame. Don't
build your own word toasts: call `Sehir.teach` so it counts in WORDS, gets spoken and comes back in quizzes.

Inside `sehir.gd` itself, write `Sehir.sign(...)`: a bare `sign()` there is GDScript's number sign.

## Adding words

Edit `sehir.json` (one word per line). A word:

```json
{"id": "firin", "tr": "fırın", "en": "bakery (also: oven)", "e": "🍞", "u": 1, "a": "shop", "say": "fuh-RUN",
 "sign": "FIRIN", "where": "sign", "ex": ["Fırında ekmek var mı?", "Is there bread at the bakery?"]}
```

- `id`: lowercase ASCII with `_` (ç→c, ğ→g, ı→i, ö→o, ş→s, ü→u): `cop_kutusu`, `yaya_gecidi`. Never rename one.
- `tr`: the word as it is written in a sentence (small letters, real Turkish letters). `en`: short plain English.
- `e`: one emoji for the card. `u`: the book unit it fits (1-16), or `"extra"` when the book doesn't teach it.
  Plain nouns go early (they need no grammar); a form goes where the book teaches it (imperative DUR = 3,
  -iyor = 4, -di = 5, -ecek / -elim = 6, -ebil = 8, -meli = 9, formal -iniz notices = 12, passive GİRİLMEZ /
  İÇİLMEZ and the -ci / -lik shop words = 15). Torii is around unit 2 (a typical save: unit 2, ~20 words).
- `a`: the area (table below). `where`: `sign` (written on something), `card` (a thing she meets),
  `shout` (a vendor), `talk` (people say it), `graffiti`. A `sign` or `graffiti` needs `sign`.
- `say`: only where English speakers trip (c = j, ç = ch, ş = sh, ğ silent, ı = "uh", ö ≈ "ur", ü ≈ "ew",
  i = "ee", u = "oo": a bare "I" reads as "eye", "tut" as "tuht"). CAPITALS = the stressed syllable, usually the
  last one, but never on these: the negative -ma/-me/-maz/-mez (gi-RIL-mez, ya-PUL-maz, BAS-ma-yuh-nuz), -dır
  (ya-SAK-tur), the formal ending -iniz / -siniz (CHE-kee-neez, af-fe-DER-see-neez, BOO-yoo-roon), -(y)ım (BOO-ra-da-yum).
  Burada / nerede / sonra stress the first syllable.
- `not`: optional ids of words that would also be a right answer in a quiz (restoran / lokanta, durak / otobüs
  durağı): they are never each other's wrong option.
- `ex`: one short sentence at HER level: `X var.` / `X var mı?` / `X yok.` / `Bu X çok güzel.` / `X nerede?`.
- Shops: `shops.<kind>` = `names` (full sign names) + `extra` (window signs). Lines: `lines.<who>` =
  `[tr, en, unit]`. Streets, stops, routes and graffiti have their own lists.
- After editing: `godot --headless --path godot -- --sehircheck --savedir=<scratch>` must print `bad=0`.

## Turkish text: dos and don'ts

- **Capitals: i → İ, ı → I.** `ECZANESİ`, `KIRTASİYE`, `ÇIKIŞ`, `GİRİŞ`. Never `String.to_upper()` /
  `to_lower()` on Turkish (it writes ECZANESI); use `Sehir.upper()` / `Sehir.lower()`, or write the capitals.
- **The dotless ı is its own letter**: kapı, kapalı, ışık, balıkçı. Never "fix" it to i; never drop ç ş ğ ö ü.
- **Signs are capitals, short, no full stop**: DUR, YAVAŞ, TEK YÖN, PARK YAPILMAZ, ÇİMENLERE BASMAYINIZ.
  Notices use the formal -iniz form (İTİNİZ, ÇEKİNİZ). Street plates abbreviate (SK., CAD., BLV., MAH.).
- **Shop names are compounds**: name + kind + -(s)i: LALE ECZANESİ, DENİZ FIRINI, KARDEŞLER KASABI (p → b),
  EGE LOKANTASI. Loanwords often go bare: YILDIZ KUAFÖR, MERKEZ BAKKAL. Copy from `shops` rather than build.
- **Money**: 5 TL / 5₺ / "beş lira"; a noun after a number stays singular: iki simit (not iki simitler).
- **When to add English**: never on the sign itself (it's Neo Antalya, not a tourist trap). The English comes on the
  card, in a toast, or in brackets after a line people say: `"Simit! Taze simit! [i](Fresh simit!)[/i]"`.
- **Speech**: `Tts.say(tr)` speaks Turkish; `Sehir.teach` already does it. Don't speak English through it.
- Use what she knows: many words in the book list (`turkish.json` WORDS) already exist; a sign with a word she knows
  (GÜNEŞ SOKAK: güneş) is good reading practice by itself.
- A book word keeps its book entry; `book_fixes` repairs two whose English was a tavla term (kapı, kırık).

## Whose words (by area)

| area | words | ids |
|---|---|---|
| 🛣 Street furniture | 25 | `bank` bank, `cop_kutusu` çöp kutusu, `sokak_lambasi` sokak lambası, `yangin_muslugu` yangın musluğu, `rogar` rögar kapağı, `posta_kutusu` posta kutusu, `telefon_kulubesi` telefon kulübesi, `otobus_duragi` otobüs durağı, `tabela` tabela, `kaldirim` kaldırım, `korkuluk` korkuluk, `saksi` saksı, `heykel` heykel, `saat_kulesi` saat kulesi, `bayrak` bayrak, `afis` afiş, `ilan` ilan, `bankamatik` bankamatik, `bufe` büfe, `gazete` gazete, `simit_arabasi` simit arabası, `pazar` pazar, `tezgah` tezgâh, `pano` ilan panosu, `cesme` çeşme |
| 🚦 Traffic and road signs | 30 | `dur` dur, `yavas` yavaş, `girilmez` girilmez, `tasit_giremez` taşıt giremez, `okul_gecidi` okul geçidi, `yaya_gecidi` yaya geçidi, `yaya` yaya, `park_yapilmaz` park yapılmaz, `tek_yon` tek yön, `dikkat` dikkat, `kaygan_yol` kaygan yol, `yol_calismasi` yol çalışması, `cikmaz_sokak` çıkmaz sokak, `kavsak` kavşak, `hiz_siniri` hız sınırı, `saga_donulmez` sağa dönülmez, `sola_donulmez` sola dönülmez, `kose` köşe, `karsi` karşı, `otopark` otopark, `trafik` trafik, `trafik_lambasi` trafik lambası, `kirmizi` kırmızı, `sari` sarı, `yesil` yeşil, `sehir` şehir, `sehir_merkezi` şehir merkezi, `hastane` hastane, `yasak` yasak, `polis` polis |
| 🏪 Shops | 41 | `firin` fırın, `eczane` eczane, `nobetci_eczane` nöbetçi eczane, `bakkal` bakkal, `kasap` kasap, `kuafor` kuaför, `berber` berber, `cicekci` çiçekçi, `kirtasiye` kırtasiye, `lokanta` lokanta, `restoran` restoran, `cay_bahcesi` çay bahçesi, `kahvehane` kahvehane, `pastane` pastane, `manav` manav, `balikci` balıkçı, `kitapci` kitapçı, `kuyumcu` kuyumcu, `terzi` terzi, `ayakkabici` ayakkabıcı, `gozlukcu` gözlükçü, `donerci` dönerci, `dondurma` dondurma, `kafe` kafe, `otel` otel, `pansiyon` pansiyon, `hamam` hamam, `halici` halıcı, `tamirci` tamirci, `atari_salonu` atari salonu, `acik` açık, `kapali` kapalı, `indirim` indirim, `taze` taze, `hos_geldiniz` hoş geldiniz, `yine_bekleriz` yine bekleriz, `buyurun` buyurun, `fiyat` fiyat, `lira` lira, `kasa` kasa, `dukkan` dükkân |
| 🏢 Buildings | 34 | `kapi` kapı, `pencere` pencere, `balkon` balkon, `cati` çatı, `duvar` duvar, `merdiven` merdiven, `asansor` asansör, `giris` giriş, `cikis` çıkış, `acil_cikis` acil çıkış, `itiniz` itiniz, `cekiniz` çekiniz, `tuvalet` tuvalet, `bay` bay, `bayan` bayan, `kiralik` kiralık, `satilik` satılık, `dikkat_kopek` dikkat köpek var, `zil` zil, `apartman` apartman, `cami` cami, `okul` okul, `banka` banka, `postane` postane, `belediye` belediye, `karakol` karakol, `muze` müze, `klima` klima, `canak_anten` çanak anten, `camasir` çamaşır, `tente` tente, `vitrin` vitrin, `kepenk` kepenk, `meydan` meydan |
| 🌳 Park, beach and river | 27 | `agac` ağaç, `cimen` çimen, `cimenlere_basmayiniz` çimenlere basmayınız, `gul` gül, `lale` lale, `papatya` papatya, `begonvil` begonvil, `portakal_agaci` portakal ağacı, `yaprak` yaprak, `orman` orman, `kum` kum, `dalga` dalga, `sahil` sahil, `sezlong` şezlong, `havlu` havlu, `iskele` iskele, `nehir` nehir, `tas` taş, `kaya` kaya, `havuz` havuz, `oyun_parki` oyun parkı, `salincak` salıncak, `kaydirak` kaydırak, `yuzmek_yasak` yüzmek yasaktır, `yuzmek` yüzmek, `manzara` manzara, `bahce` bahçe |
| 🚌 Vehicles | 20 | `otobus` otobüs, `taksi` taksi, `dolmus` dolmuş, `tramvay` tramvay, `kamyon` kamyon, `motosiklet` motosiklet, `ambulans` ambulans, `itfaiye` itfaiye, `polis_arabasi` polis arabası, `cop_kamyonu` çöp kamyonu, `tekne` tekne, `liman` liman, `vapur` vapur, `durak` durak, `bilet` bilet, `yolcu` yolcu, `otogar` otogar, `benzin` benzin, `lastik` lastik, `sofor` şoför |
| 🐈 Animals | 22 | `yavru_kedi` yavru kedi, `sokak_kedisi` sokak kedisi, `tekir` tekir, `sarman` sarman, `miyav` miyav, `pisi_pisi` pisi pisi, `mama` mama, `guvercin` güvercin, `marti` martı, `serce` serçe, `karga` karga, `yuva` yuva, `tuy` tüy, `ucmak` uçmak, `balik` balık, `kaplumbaga` kaplumbağa, `hav_hav` hav hav, `sokak_kopegi` sokak köpeği, `ari` arı, `kelebek` kelebek, `kirpi` kirpi, `tavuk` tavuk |
| 🧑 Street people | 15 | `amca` amca, `teyze` teyze, `abla` abla, `abi` abi, `cocuk` çocuk, `satici` satıcı, `simitci` simitçi, `garson` garson, `muzisyen` müzisyen, `turist` turist, `esnaf` esnaf, `kestaneci` kestaneci, `insan` insan, `kolay_gelsin` kolay gelsin, `affedersiniz` affedersiniz |
| 🌤 Weather and time of day | 21 | `hava` hava, `gunesli` güneşli, `bulutlu` bulutlu, `yagmurlu` yağmurlu, `ruzgarli` rüzgârlı, `sis` sis, `sisli` sisli, `simsek` şimşek, `gok_gurultusu` gök gürültüsü, `firtina` fırtına, `kar` kar, `gokkusagi` gökkuşağı, `semsiye` şemsiye, `serin` serin, `nemli` nemli, `islak` ıslak, `gun_batimi` gün batımı, `ogleden_sonra` öğleden sonra, `gece_yarisi` gece yarısı, `iyi_aksamlar` iyi akşamlar, `dakika` dakika |
| 📦 Things to push and break | 16 | `varil` varil, `otomat` otomat, `kutu` kutu, `koli` koli, `sise` şişe, `kova` kova, `tahta` tahta, `cam` cam, `kirmak` kırmak, `itmek` itmek, `atmak` atmak, `agir` ağır, `hafif` hafif, `bos` boş, `dolu` dolu, `bozuk` bozuk |
| 🎮 Activities | 19 | `oyun` oyun, `jeton` jeton, `puan` puan, `rekor` rekor, `balik_tutmak` balık tutmak, `balik_tutmak_yasak` balık tutmak yasaktır, `olta` olta, `yem` yem, `futbol` futbol, `top` top, `gol` gol, `tekme` tekme, `oyuncak` oyuncak, `hazir` hazır, `basla` başla, `baslangic` başlangıç, `bitis` bitiş, `birinci` birinci, `fotograf_yeri` fotoğraf noktası |
| 🤫 Secrets, alleys and graffiti | 16 | `gizli` gizli, `sir` sır, `oda` oda, `ara_sokak` ara sokak, `bodrum` bodrum, `grafiti` duvar yazısı, `harita` harita, `ipucu` ipucu, `kayip` kayıp, `karanlik` karanlık, `ozgurluk` özgürlük, `umut` umut, `hayat` hayat, `gulumse` gülümse, `buradayim` buradayım, `gece_bizim` gece bizim |
| ⚔️ Skills, monsters and bosses | 22 | `canavar` canavar, `dusman` düşman, `guc` güç, `guclu` güçlü, `buyu` büyü, `kalkan` kalkan, `can` can, `saldiri` saldırı, `vurmak` vurmak, `kacmak` kaçmak, `kahraman` kahraman, `ejderha` ejderha, `vampir` vampir, `kurt_adam` kurt adam, `orumcek` örümcek, `yarasa` yarasa, `iksir` iksir, `ates` ateş, `buz` buz, `zehir` zehir, `yetenek` yetenek, `yaratik` yaratık |

Builders: street furniture → 🛣 · traffic lights, road signs → 🚦 · shop signs, awnings → 🏪 + 🏢 · facades, doors,
balconies, roofs → 🏢 · park / beach / river → 🌳 · parked cars, buses → 🚌 · cats, pigeons, gulls → 🐈 · vendors,
musicians, walkers → 🧑 + `lines` · weather, day and night → 🌤 + `lines.hava` · crates, barrels, vending machines → 📦 ·
arcade, fishing, football, claw machine, photo spots, races → 🎮 · rooftops, alleys, graffiti, rooms → 🤫 + `graffiti` ·
skills, monsters, bosses → ⚔️. Missing a word? Add it (rules above) rather than hard-coding Turkish in your file.

## Teaching methods (8.5)

**What already teaches** (audit): unit lessons every 5 kills (`lessons.gd`, 16 units x 3 parts, K tests out),
the vocab quiz every 4 new words, the missed list coming back in tavla warm-ups and revisions, the grammar tutors
(`tutors.gd`), 📖 E · OKU signs and "meet" words (`sehir.gd`), vendor cries / speech bubbles with English underneath,
`Tts.say` on every new word, WORDS on the HUD, INT (+8 % XP each). What was missing: words she met were never
**come back to** on a schedule, nothing tested **listening**, a known word was invisible on the street, and people
in the street never **talked back**.

**The plan** (`scripts/review.gd`, class `Review`; best value for an action game, nothing modal for long, never nags):

1. **Spaced repetition (Leitner).** Every met word has a box 1-5 in the save (`srs`: `{tr: [box, due_unix]}`,
   default `{}` = box 1, due now). Due waits: box 1 now, 2 = 10 min, 3 = 20 h, 4 = 3 days, 5 = 8 days. Right =
   one box up; wrong = one box down (never back to 1 in one go), no HP lost. Every vocab answer anywhere in the game
   (lesson quizzes, the vocab quiz, tavla warm-up) moves the box too (`q.srs`).
2. **A light review now and then**: one 3-choice question, only when it's calm (the same test as Sehir's city
   words: no fight, no call, no quiz, not racing the bike), at most every 5 min (SOME, the default) or 2.5 min
   (MORE); a passer-by nearby "asks" it (`Bu ne demek?`). Three kinds, mixed: meaning (TR → EN), saying (EN → TR)
   and **listening** (🔊 the word is spoken, she picks the meaning, 🔊 AGAIN replays it; only when the Mac has a
   voice). Right = +15 XP like every quiz answer; every 10 words that reach box 5 = **+1 INT**.
   PAUSE → **🔁 WORD REVIEW: OFF / SOME / MORE** (`rvset`, default 1 = SOME).
3. **Context labels**: standing at a sign whose word she already knows shows it softly (`fırın · bakery`, gold,
   no E): reading practice without a prompt.
4. **Word of the day** on the title screen: one of her weakest met words (or a unit-1 word for a new game), the
   same all day, with the current unit's grammar tip underneath.
5. **Small talk**: E at an ordinary passer-by. They say a line (English in grey under it), she answers with one of
   3 Turkish replies. The polite / right one: +8 XP, a smile, now and then a little gift (₺ or a simit). The wrong
   one: they laugh kindly and show the right reply. Lines are tied to the units she has reached.
6. **Unit tips** (vowel harmony, suffixes) for the unit she's on: in the word book, under the word of the day, and
   after every third right review answer.
7. **📚 SÖZLÜK** (word book): a new tab in the bag (I, then ← →): every met word with its strength (●●●○○),
   click one to hear it, weakest first.

No new key. Old saves: `srs` / `rvset` / `srsi` / `wotd` have defaults; nothing else changed.
Dev: `--reviewtest=DIR` (shots of each thing, then quits).

## In CITY_KIT.md

`godot/CITY_KIT.md` carries this paragraph (keep the two in step):

> **Turkish on everything.** Every sign, shop name, street plate, bus stop, vendor cry and street line comes from
> `Sehir` (`scripts/sehir.gd`, words in `assets/lessons/sehir.json`), never hard-coded: `Sehir.shop_name(rng, "firin")`,
> `Sehir.shop_names("firin")`, `Sehir.sign("dur")`, `Sehir.street_at(x, z)`, `Sehir.line("simitci", rng)`. Draw the
> text with `Kit.sign` / `Kit.text_tile` (one mesh per name, picked by the placement's `v`), and make it readable
> (📖 E · OKU) with `"read": [id, text]` on the placement, or `[id, "", "meet"]` for a thing she meets; never call
> `Sehir.spot` inside `place`. Rules, the word list by area and the Turkish capitals (İ / I): [TURKCE.md](TURKCE.md).
