# NPC LIST — every named person in TORİİ: NEO ANTALYA (Godot, 10.5.1)

Made for Kaan, to send new names and lore. **Reply with the number** and what you want, e.g.
`12: name SİBEL, she's Torii's aunt, always late, loves cats` — I keep everything already built (quests, lessons, ids,
saves); only the name/lines/personality change. Places: region from `CityMap.region_of` + the nearest landmark + x/z.
Ids in `backticks` are what the code/saves use — those stay the same even if the name changes.

## Story characters (the main cast)

1. **TORİİ** — everywhere (you play her) · the hero · torii model / torii_pose.gd
    - now: Learning Turkish in Neo Antalya with her dog; braids, PS1-crunched face from her photo.
2. **BANDIT 🐶** — follows Torii · her black dog, fights with her · bandit.gd
    - now: Torii's real black dog; bites monsters, has a 'Bandit Strike' skill.
3. **KAAN ❤** — balcony at HOME; phone calls; tavla table · story + mission caller + tavla rival + monster service · missions.json (KAAN 📱), hotspots.gd, tavla.json `kaan`
    - now: Her fiancé. Calls her for every mission, cheats at tavla (3 free re-rolls), plays the same four chords.
4. **LORY** — Hellspace / boss fights · dark mirror of Torii, villain · missions.json enemies, buildGirl
    - now: Torii's evil twin from the Hellspace.
5. **JOSH 🛸** — Stockton (x -53.5, z -164.9) · conspiracy guy, summons allies · interactables.gd JOSH_LINES, ally.gd
    - now: Rants about the moon landing and time travelers (costs a little HP), sometimes appears and summons a fighter for her.
6. **SAİME TEYZE 💌** (10.8, was Nermin Hanım) — Kaptan Rıza's story, outside Five Sips (x 26, z 16) · side-quest character · quests.json `riza` chat, quests.gd `_spawn_nermin`
    - now: Burak's mum (Burak = Kaan's best friend). Kaptan Rıza's 40-year-late letter goes to her; they have çay every evening now. Model: an older Turkish auntie, headscarf, long skirt, glasses, handbag.
7. **HOCA 🧙 (the goblin teacher)** — pops up after a wrong answer · grammar teacher · hoca.gd
    - now: A little goblin in a round hat who offers a mini-lesson after a miss; says 'Aferin!'.
8. **HIRSIZ GOBLİN 💰 (thief goblins)** — street events · lira thieves you chase · loot_goblin.gd, encounters.gd
    - now: Tiptoe up behind her, steal lira and run; catch them for a bonus.
9. **YAZI · God of Heads 🪙** — Epilogue · trickster god · story72.json gods
    - now: One of the trickster gods of fate.
10. **TURA · God of Tails 🎲** — Epilogue · trickster god · story72.json gods
    - now: The other coin-flip god.
11. **KADER · Mother of Fate 🔮** — Epilogue · goddess · story72.json gods
    - now: Mother of the trickster gods.

## Mission people (one scene each, in MISSIONS)

12. **KASİYER 🛒** — mission spot · mission step (MISSION 1 · THE AVOCADO RUN) · missions.json `avo`
    - now: Only a role name so far (no own personality).
13. **SİMİTÇİ 🥯** — mission spot · mission step (MISSION 2 · THE SIMIT HUNT) · missions.json `simit`
    - now: Only a role name so far (no own personality).
14. **DÖNERCİ 🥙** — mission spot · mission step (MISSION 3 · DÖNER DIPLOMACY) · missions.json `doner`
    - now: Only a role name so far (no own personality).
15. **MELODİ MÜZİK 🎸** — mission spot · mission step (MISSION 4 · PICK UP THE PICKS) · missions.json `pena`
    - now: Only a role name so far (no own personality).
16. **PARKTAKİ ÇOCUK 👦** — mission spot · mission step (MISSION 5 · WALK THE GOOD BOY) · missions.json `park`
    - now: Only a role name so far (no own personality).
17. **BARMEN MÜŞREFA 🍹** (10.8, was Barmen Deniz) — mission spot · mission step (MISSION 7 · BEACH DAY) · missions.json `plaj`
    - now: the beach bartender (a woman); takes the lemonade order and plans the umbrella puzzle. Name only, no model of her own.
18. **GÜVENLİK 🧍** — mission spot · mission step (MISSION 8 · DAWN OF THE TOTES) · missions.json `totes`
    - now: Only a role name so far (no own personality).
19. **ANNE 👩** — mission spot · mission step (MISSION 9 · STOCKTON: MOM'S HOUSE) · missions.json `anne`
    - now: Only a role name so far (no own personality).
20. **KALABALIK 🕺** — mission spot · mission step (MISSION 18 · HEADLINE SET AT CLUB HOLO) · missions.json `djset`
    - now: Only a role name so far (no own personality).
21. **🎂 KART** — mission spot · mission step (MISSION 19 · KAAN'S BIRTHDAY) · missions.json `bday`
    - now: Only a role name so far (no own personality).

## Old Soul café terrace: the 16 unit tutors (one per textbook unit)

22. **AUNT REMY** (10.8, was Ayşe Teyze) — downtown, by Old Soul café terrace (x -31, z -55.5) · unit 1 tutor (lesson + practice quiz) · tutors.json SOUL `ayse`
    - now: Torii's aunt. warm, generous, does things her own way (her çay comes with cinnamon... and pepper. Trust her.) Kept kind and subtle.
23. **JOANNA** — downtown, by Old Soul café terrace (x -26.6, z -55.5) · unit 2 tutor (lesson + practice quiz) · tutors.json SOUL `joanna`
    - now: Torii's best friend — knows every one of her secrets
24. **BARISTA SAM** — downtown, by Old Soul café terrace (x -22.2, z -55.5) · unit 3 tutor (lesson + practice quiz) · tutors.json SOUL `sam`
    - now: perpetually stressed, speaks in latte foam metaphors
25. **HUMANOID BANDIT** — downtown, by Old Soul café terrace (x -17.8, z -55.5) · unit 4 tutor (lesson + practice quiz) · tutors.json SOUL `banditman`
    - now: still a dog. just upright today. nobody at the café discusses it.
26. **KAAN 🎸** — downtown, by Old Soul café terrace (x -13.4, z -55.5) · unit 5 tutor (lesson + practice quiz) · tutors.json SOUL `kaanguitar`
    - now: her fiancé, playing the same four chords forever
27. **GAVIN** — downtown, by Old Soul café terrace (x -9, z -55.5) · unit 6 tutor (lesson + practice quiz) · tutors.json SOUL `gavin`
    - now: Torii's brother — makes beats, ignores deadlines
28. **THE OLD NEIGHBOUR** — downtown, by Old Soul café terrace (x -31, z -50.9) · unit 7 tutor (lesson + practice quiz) · tutors.json SOUL `komsu`
    - now: long hair, long beard, one bicycle, infinite stories
29. **THE FAT CAT** — downtown, by Old Soul café terrace (x -26.6, z -50.9) · unit 8 tutor (lesson + practice quiz) · tutors.json SOUL `fatcat`
    - now: enormous. fluffy. from the old neighbourhood. a legend.
30. **MERT** — downtown, by Old Soul café terrace (x -22.2, z -50.9) · unit 9 tutor (lesson + practice quiz) · tutors.json SOUL `mert`
    - now: chain-smoking, moustachioed, furious, patriotic about a country he has never visited
31. **THE GODS OF TRICKERY** — downtown, by Old Soul café terrace (x -17.8, z -50.9) · unit 10 tutor (lesson + practice quiz) · tutors.json SOUL `trick`
    - now: they speak in the plural. they are one guy.
32. **CLEO** — downtown, by Old Soul café terrace (x -13.4, z -50.9) · unit 11 tutor (lesson + practice quiz) · tutors.json SOUL `cleo`
    - now: Josh's cat. she has seen things in that garage.
33. **DRIVER ANDERSON ☕** (10.8, was Şahin the Driver) — downtown, by Old Soul café terrace (x -9, z -50.9) · unit 12 tutor (lesson + practice quiz) · tutors.json SOUL `sahin`
    - now: sharp navy suit, smooth talker, charms everyone who asks for directions, never without his takeaway coffee (plain white cup, brown sleeve, no logo; mert.gd `Mert.coffee`).
34. **THE LITTLE COUSINS** — downtown, by Old Soul café terrace (x -31, z -46.3) · unit 13 tutor (lesson + practice quiz) · tutors.json SOUL `cousins2`
    - now: small, extremely loud, know everything about everyone. (10.8: the word 'blonde' is gone; every cousin model is blonde via the COUSIN look hint.)
35. **NOEL BABA** — downtown, by Old Soul café terrace (x -26.6, z -46.3) · unit 14 tutor (lesson + practice quiz) · tutors.json SOUL `noel`
    - now: yes, that one. he summers in Antalya. he is from here, actually.
36. **DR. AHMED KAAN** (10.8, was Dr. Ece) — downtown, by Old Soul café terrace (x -22.2, z -46.3) · unit 15 tutor (lesson + practice quiz) · tutors.json SOUL `ece`
    - now: linguist. will explain a suffix until the sun goes down. Model: a man in a white doctor's coat, blue shirt, glasses, moustache.
37. **KUŞUM 🐦** — downtown, by Old Soul café terrace (x -17.8, z -46.3) · unit 16 tutor (lesson + practice quiz) · tutors.json SOUL `kusum`
    - now: a green budgie on a brass perch. has listened to this family for sixteen years.

## Grammar tutors around the city (💬 lesson + task)

38. **DISKOTEK KING 👑** — downtown, by Club row (Diskotek) (x 86, z -26) · grammar tutor (iyor) · tutors.json NPCS `diskoking`
    - now: Merhaba dansçı kız! 💃 (Hello dancer girl!) I am the Diskotek King.
39. **DJ COOL CAT 🐱** — beach, by the beach (x 101, z -28) · grammar tutor (mi) · tutors.json NPCS `djcat`
    - now: Miyav. 🐱 I am DJ Cool Cat. I ask the important questions...
40. **BANDIT'S FRIEND 🦴** — park, ~50 m from Old Soul café terrace (x 24, z -66) · grammar tutor (poss) · tutors.json NPCS `banditfriend`
    - now: Hav hav! 🐶 (Woof woof — but you knew that.)
41. **LITTLE COUSINS 👧👦** (10.8, was Little Blonde Cousins) — downtown, by HOME (Kaan's balcony) (x -16, z -4) · grammar tutor (plural) · tutors.json NPCS `cousins`
    - now: Torii abla! Torii abla! 👋 (Big sis Torii!)
42. **DİNOZOR EFENDİ 🦖** — downtown, ~40 m from HOME (Kaan's balcony) (x -67, z -26) · grammar tutor (vowel) · tutors.json NPCS `dino`
    - now: *adjusts fez* Merhaba. Evet, I am a dinosaur in Turkish clothes. 🦖🧿
43. **FIVE SIPS OWNER ☕** — downtown, by Five Sips café (x 20, z 16) · grammar tutor (loc) · tutors.json NPCS `fivesips`
    - now: Hoş geldin kızım. ☕ (Welcome, my girl.) Five sips — that's all a proper Turkish coffee needs.
44. **BAHÇIVAN DIZZO 🌱** (10.8, was Bahçıvan Nuri) — suburbs, ~50 m from the airfield (x -96, z 214) · grammar tutor (ecek) · tutors.json NPCS `bahci`
    - now: Kolay gelsin! 🌱 (May it come easy — what you say to someone working.)
45. **KATIE 🪁** (10.8, was Defne (7)) — suburbs, ~40 m from the north hill houses (x 15.6, z 302) · grammar tutor (mi) · tutors.json NPCS `cocuk`
    - now: Torii's friend from college, lives in San Francisco, visiting. An adult woman now (pink top, long brown hair, shoulder bag). Her kite is stuck in a tree; teaches the question word mi.
46. **BAKKAL HÜSEYİN 🥖** — downtown, ~40 m from the airfield (x -52, z 203) · grammar tutor (di) · tutors.json NPCS `bakkal`
    - now: Hoş geldin komşu! 🥖 (Welcome, neighbour!) I have run this shop for thirty years.
47. **MERAKLI TEYZE 👀** — suburbs, ~90 m from the north hill houses (x 86, z 296) · grammar tutor (meli) · tutors.json NPCS `komsu`
    - now: Kızım, sen kimin kızısın? 👀 (Girl, whose daughter are you? — the classic teyze opener.)
48. **KÖPEKÇİ SELİM 🐕** — suburbs, ~120 m from the airfield (x -128, z 280) · grammar tutor (se) · tutors.json NPCS `kopekci`
    - now: Ooo, senin köpeğin de var! 🐕 (Oh, you have a dog too!) Bandit, değil mi?

## Side-quest givers (gold ! over their heads)

49. **FATMA TEYZE 🐱** — suburbs, ~20 m from the north hill houses (x -24, z 253) · quest: PAMUK NEREDE? · WHERE IS PAMUK? `kedi` · quests.json QGIVERS `fatma`
    - now: Pamuk says hello. She doesn't. But she thinks it. 🐱
50. **HALICI AHMET 🧶** — downtown, by the bazaar (Çarşı) (x -156, z 58.5) · quest: ÇARŞI HİKAYESİ · THE BAZAAR `carsi` · quests.json QGIVERS `ahmet`
    - now: Nothing for sale today — for YOU, everything is free! ...No. But a good price.
51. **KAPTAN RIZA ⚓** — downtown, ~50 m from the bazaar (Çarşı) (x -186, z 90) · quest: KAPTAN RIZA · THE OLD CAPTAIN `kaptan` · quests.json QGIVERS `riza`
    - now: Nermin and I have çay every evening now. ⚓💌
52. **MERT 📓** — downtown, by Old Soul café terrace (x -6, z -50) · quest: MERT'İN DEFTERİ · MERT'S NOTEBOOK `defter` · quests.json QGIVERS `mert`
    - now: I quit smoking, abla. For real this time. 😤 (the notebook quest; same name as the replay Mert)
53. **HIZLI HAKAN 🚲** — westbank, ~160 m from the riverside (x -242, z -218) · quest: DAĞIN KRALI · KING OF THE MOUNTAIN `dag` · quests.json QGIVERS `hakan`
    - now: Queen of the mountain. I say it with only a little pain. 🚲
54. **SİMİTÇİ NEŞE 🥯** — riverside, by Old Sac / Tower Bridge (x -198.4, z -23.5) · quest: KAAN'IN MOLASI · KAAN'S BREAK `mola` · quests.json QGIVERS `nese`
    - now: Taze simit! Fresh simit! 🥯 Kaan already ate two today.
55. **HAYALET MADENCİ 👻** — downtown, by the riverside (x -186, z -79.5) · quest: HAYALETİN TAVASI · THE GHOST'S PAN `altin` · quests.json QGIVERS `madenci`
    - now: Tavam burada. My pan is here. I am a happy ghost now. 👻
56. **KAPTAN DENİZ 🚢** — riverside, by the riverside (x -197.6, z -51.5) · quest: GEMİDE PARTİ · PARTY ON THE SHIP `parti` · quests.json QGIVERS `deniz`
    - now: Gemiye hoş geldin! Welcome aboard! 🚢
57. **BAHÇIVAN GÜL 🌹** — downtown, ~60 m from HOME (Kaan's balcony) (x -73, z 9.8) · quest: PARKTAKİ SİNCAPLAR · SQUIRRELS IN THE PARK `sincap` · quests.json QGIVERS `gul`
    - now: Sincaplar seni seviyor. The squirrels love you. 🐿
58. **DEREN 📘** — westbank, ~60 m from the riverside (x -238, z -100) · quest: TÜRKÇE ÖDEVİ · TURKISH HOMEWORK `odev` · quests.json QGIVERS `deren`
    - now: Ödevim bitti! My homework is finished! 📘
59. **BİLETÇİ EMRE 🎫** — downtown, ~100 m from Stockton (x -147.6, z -203) · quest: İLK TRAMVAY · THE FIRST TRAM `tramvay` · quests.json QGIVERS `emre`
    - now: İyi yolculuklar! Have a good trip! 🚋
60. **PAZARCI AYŞE 🍅** — downtown, by the market / Pazar (x 25.4, z -211) · quest: PAZAR ALIŞVERİŞİ · MARKET SHOPPING `pazar` · quests.json QGIVERS `ayse`
    - now: Domatesler bugün çok taze! The tomatoes are very fresh today! 🍅
61. **TURİST MİA 🗺** — downtown, ~40 m from Stockton (x -51.6, z -206.2) · quest: KAYIP TURİST · THE LOST TOURIST `yol` · quests.json QGIVERS `mia`
    - now: Artık kaybolmuyorum! I don't get lost any more! 🗺
62. **FIRINCI HASAN 🍞** — downtown, by the bazaar (Çarşı) (x -146, z 46) · quest: FIRINDA EKMEK YOK · NO BREAD AT THE BAKERY `u01_hasan` · quests.json QGIVERS `hasan`
    - now: Taze ekmek var! There is fresh bread! 🍞
63. **PASAPORT MEMURU ELİF 🛂** — downtown, by the airfield (x -88, z 158) · quest: YOLCULAR · THE PASSENGERS `u02_elif` · quests.json QGIVERS `elif`
    - now: Pasaportunuz, lütfen. Your passport, please. 🛂
64. **ÇAYCI OSMAN 🫖** — downtown, ~90 m from Five Sips café (x 26, z 108) · quest: KAYIP BARDAKLAR · THE LOST GLASSES `u03_osman` · quests.json QGIVERS `osman`
    - now: Çay ister misin? Would you like tea? 🫖
65. **LAMBACI KEMAL 💡** — downtown, ~70 m from HOME (Kaan's balcony) (x -69.8, z 30.5) · quest: PARKIN IŞIKLARI · THE PARK LIGHTS `u04_kemal` · quests.json QGIVERS `kemal`
    - now: Işık güzel, değil mi? The light is nice, isn't it? 💡
66. **BİSİKLETÇİ BARIŞ 🚲** — downtown, ~40 m from Stockton (x -72, z -200) · quest: ÇALINAN ZİNCİRLER · THE STOLEN CHAINS `u05_baris` · quests.json QGIVERS `baris`
    - now: Bisikletin nasıl? How is your bike? 🚲
67. **UYKUCU SELİN 😴** — suburbs, by the north hill houses (x 14, z 262) · quest: KAYIP ÇALAR SAAT · THE LOST ALARM CLOCK `u06_selin` · quests.json QGIVERS `selin`
    - now: Yarın erken kalkacağım... I'll get up early tomorrow... maybe. 😴
68. **RIFAT AMCA 👴** — downtown, ~90 m from Old Soul café terrace (x 45.2, z -110.9) · quest: AĞIR ÇANTALAR · HEAVY BAGS `u07_rifat` · quests.json QGIVERS `rifat`
    - now: Gençler çok yardımsever. Young people are so helpful. 👴
69. **EFE 🧭** — downtown, ~60 m from Stockton (x -108, z -130) · quest: ŞEHİR TURU · THE CITY TOUR `u08_efe` · quests.json QGIVERS `efe`
    - now: Nereye gidelim? Where shall we go? 🧭
70. **KULÜP BAŞKANI DERYA 🎨** — downtown, by Club row (Diskotek) (x 70, z -30) · quest: HOBİ KULÜBÜ · THE HOBBY CLUB `u09_derya` · quests.json QGIVERS `derya`
    - now: Neler yapmayı seviyorsun? What do you like doing? 🎨
71. **ECZACI NUR 💊** — downtown, ~70 m from HOME (Kaan's balcony) (x -92, z -6) · quest: ŞİFALI OTLAR · HEALING HERBS `u10_nur` · quests.json QGIVERS `nur`
    - now: Geçmiş olsun! Get well soon! 💊
72. **GAZETECİ CAN 📰** — suburbs, by the north hill houses (x -6, z 258) · quest: MAHALLE HABERLERİ · NEIGHBOURHOOD NEWS `u11_can` · quests.json QGIVERS `can`
    - now: Haberler! News! 📰
73. **TELEFONCU BURAK 📞** — downtown, ~120 m from the north hill houses (x 40, z 150) · quest: YANLIŞ NUMARA · WRONG NUMBER `u12_burak` · quests.json QGIVERS `burak`
    - now: Alo? Alo? 📞
74. **POLİS AYLA 👮** — downtown, ~50 m from the riverside (x -176, z -98.5) · quest: KAZA · THE ACCIDENT `u13_ayla` · quests.json QGIVERS `ayla`
    - now: Her şey yolunda mı? Is everything all right? 👮
75. **PALYAÇO PİT 🤡** — beach, ~80 m from Club row (Diskotek) (x 100.5, z 48) · quest: KIRMIZI BURUNLAR · RED NOSES `u14_pit` · quests.json QGIVERS `pit`
    - now: Güldürme beni! Don't make me laugh! 🤡
76. **TARİHÇİ ORHAN HOCA 🏛** — hill, ~60 m from Old Sac / Tower Bridge (x -254, z -14) · quest: ŞEHRİN YAŞI · HOW OLD IS THE CITY? `u15_orhan` · quests.json QGIVERS `orhan`
    - now: Tarih her yerde! History is everywhere! 🏛
77. **ŞEF MURAT 👨‍🍳** — downtown, ~50 m from the bazaar (Çarşı) (x -170, z 104) · quest: PAHALI BALIK · THE EXPENSIVE FISH `u16_murat` · quests.json QGIVERS `murat`
    - now: Afiyet olsun! 👨‍🍳
78. **MERT 🔁** — downtown, a short walk from HOME (x -8.4, z -17, about 18 m; moved in 10.8, sits on a white plastic café chair with a table and a tulip glass of çay) · 🔁 replays (Mert) · quests.json QGIVERS `tekrar`
    - now: NEW in 10.5.1 (was Öğretmen Yıldız): moustache, cigarette, soft pack, lighter, movie nut (Tarantino / 'tarantula'), farts and laughs 'Buhah'. NOTE: the story already has a Mert (unit 9 tutor, chain-smoking + moustache) and MERT 📓 below — same guy or not? Your call.
79. **MİNİK ELA 👧** — downtown, ~90 m from the airfield (x -36, z 92) · quest: BU NE? · WHAT IS THIS? `u01_ela` · quests.json QGIVERS `ela`
    - now: Bu ne? Bu ne? Bu ne? What's this? 👧
80. **RADYOCU TUNA 📻** — park, ~50 m from Old Soul café terrace (x 30, z -60) · quest: CANLI YAYIN · LIVE ON AIR `u02_tuna` · quests.json QGIVERS `tuna`
    - now: Canlı yayındayız! We're live! 📻
81. **MANAV HÜSEYİN 🍎** — downtown, ~30 m from the market / Pazar (x 4, z -186) · quest: KAÇ TANE? · HOW MANY? `u03_huseyin` · quests.json QGIVERS `huseyin`
    - now: Taze meyve, ucuz meyve! Fresh fruit, cheap fruit! 🍎
82. **SEDEF ABLA 🙈** — downtown, ~40 m from the airfield (x -40, z 150) · quest: SAKLAMBAÇ · HIDE AND SEEK `u04_sedef` · quests.json QGIVERS `sedef`
    - now: Saklambaç oynuyoruz! We're playing hide and seek! 🙈
83. **FOTOĞRAFÇI İPEK 📷** — downtown, ~70 m from the riverside (x -125.5, z -60) · quest: KAYIP FOTOĞRAFLAR · THE LOST PHOTOS `u05_ipek` · quests.json QGIVERS `ipek`
    - now: Gülümse! Smile! 📷
84. **SÖRFÇÜ ALP 🏄** — beach, by the beach (x 112, z -30) · quest: YARIN PLAJDA · TOMORROW AT THE BEACH `u06_alp` · quests.json QGIVERS `alp`
    - now: Dalgalar harika! The waves are amazing! 🏄
85. **POSTACI CEMİL 📮** — suburbs, ~50 m from the north hill houses (x 36, z 229) · quest: KAYIP MEKTUPLAR · LOST LETTERS `u07_cemil` · quests.json QGIVERS `cemil`
    - now: Postanız var! You've got mail! 📮
86. **OTOGARCI KADİR 🚌** — downtown, ~100 m from Stockton (x -149.6, z -164.6) · quest: OTOGAR · THE BUS STATION `u08_kadir` · quests.json QGIVERS `kadir`
    - now: Otobüs kalkıyor! The bus is leaving! 🚌
87. **SUNUCU LALE 💘** — downtown, ~130 m from Five Sips café (x 85, z 130) · quest: AŞK ŞOVU · THE LOVE SHOW `u09_lale` · quests.json QGIVERS `lale`
    - now: Aşk havada! Love is in the air! 💘
88. **TRAFİK POLİSİ SİNAN 🚦** — downtown, ~60 m from Stockton (x -10, z -125) · quest: BOZUK IŞIKLAR · BROKEN LIGHTS `u10_sinan` · quests.json QGIVERS `sinan`
    - now: Dikkat! Careful! 🚦
89. **KAPICI FİKRET 🧹** — downtown, ~100 m from the bazaar (Çarşı) (x -180, z 150) · quest: DEDİKODU · THE GOSSIP `u11_fikret` · quests.json QGIVERS `fikret`
    - now: Duydun mu? Did you hear? 🧹
90. **KURYE BORA 📦** — suburbs, ~60 m from the airfield (x -74, z 222.5) · quest: YANLIŞ ADRES · WRONG ADDRESS `u12_bora` · quests.json QGIVERS `bora`
    - now: Paket geldi! Package! 📦
91. **DİLEK HANIM 🐕** — downtown, ~40 m from the bazaar (Çarşı) (x -110, z 85) · quest: KAYIP KÖPEK · THE LOST DOG `u13_dilek` · quests.json QGIVERS `dilek`
    - now: Boncuk! Boncuk! 🐕
92. **BERBER SALİH ✂** — downtown, ~70 m from the market / Pazar (x 60, z -150) · quest: BERBERDE · AT THE BARBER `u14_salih` · quests.json QGIVERS `salih`
    - now: Sıradaki! Next! ✂
93. **MÜZE BEKÇİSİ NAZIM 🗿** — westbank, ~90 m from Old Sac / Tower Bridge (x -240, z 60) · quest: KIRIK HEYKEL · THE BROKEN STATUE `u15_nazim` · quests.json QGIVERS `nazim`
    - now: Müze kapalı! The museum is closed! 🗿
94. **FALCI GÜLSÜM ☕** — downtown, ~80 m from the north hill houses (x 5, z 185) · quest: DİLEK FENERLERİ · WISH LANTERNS `u16_gulsum` · quests.json QGIVERS `gulsum`
    - now: Fincanında bir yol görüyorum... I see a road in your cup... ☕

## Tavla players (backgammon tables)

95. **ÇAYLAK CİN** — downtown, ~40 m from Five Sips café (x -16, z 30) · tavla opponent (imp monster) · tavla.json TVNPC `cin`
    - now: "the rookie" — but he cheats
96. **KAHVECİ ZOMBİ** — downtown, by Club row (Diskotek) (x 67.3, z -14) · tavla opponent (zombie monster) · tavla.json TVNPC `kahveci`
    - now: plays on his lunch break. forever.
97. **KİBAR KIZ** — downtown, ~40 m from Old Soul café terrace (x -58, z -57.1) · tavla opponent (thot monster) · tavla.json TVNPC `kibar`
    - now: smiles the entire time she destroys you
98. **CADI NİNE** — downtown, by the bazaar (Çarşı) (x -138, z 57.6) · tavla opponent (witch monster) · tavla.json TVNPC `nine`
    - now: seventy years at the same table
99. **EMEKTAR MUMYA** — downtown, by Old Sac / Tower Bridge (x -178, z -14) · tavla opponent (mummy monster) · tavla.json TVNPC `mumya`
    - now: undefeated since 1340 BC
100. **TAVLA ŞEYTANI** — downtown, ~90 m from Stockton (x -104, z -92) · tavla opponent (karen monster) · tavla.json TVNPC `seytan`
    - now: the Devil of Tavla · never once misplayed

## Shops and services

101. **KUYUMCU ZEYNEP 💍** — downtown, by the bazaar (Çarşı) (x -125, z 58.5) · jeweller: gear + weapons (her cousin's) · shop.json VENDORS `jewel`, shops.gd
    - now: The bazaar jeweller; new stock every few minutes.
102. **☕ BARISTA ELİF (Ağaç Ev Kafe)** — Sacramento, the Tree House Cafe · café: order in Turkish · sacramento.gd
    - now: Takes your order only in Turkish: 'Bir kahve, lütfen.'
103. **GATE AGENT ✈️** — downtown, by the airfield (x -78, z 167.5) · airport travel menu · airfield.gd, hotspots.gd
    - now: Sells the flights to the other zones.

## Street people without a fixed spot

104. **TURİST** — random street event · asks 'X nerede?' · encounters.gd tourist
    - now: A lost tourist; answer in Turkish where the place is.
105. **TEYZE (lost cat) / AMCA (simit for his son) / NİNE (shopping bags)** — random passers-by with a gold ! · mini quests · encounters.gd MINI QUESTS
    - now: Only role names for now.
106. **Walkers** — everywhere · crowd (greet you, flinch if hit) · npc.gd, world_life.gd, people.json
    - now: No names; random looks. Tell me if you want some of them named.

Total: 106 entries.
