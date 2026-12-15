# Teaching Turkish to Torii: what the research says, and what to change in the game

Research agent report, 2026-12-14. Scope: an adult American English speaker learning from *Teach Yourself Turkish* (16 units) inside TORİİ: NEO ANTALYA (Godot). I read `godot/scripts/quiz_ui.gd`, `teach.gd`, `lessons.gd`, `hoca.gd`, `review.gd`, `skills.gd` (battle quiz), `missions.gd` (replays) and all 398 questions, 26 GQ items and 259 WORDS in `godot/assets/lessons/turkish.json`. I did not edit anything in the repo.

How strong the evidence is: **[STRONG]** = many experiments, a meta-analysis or a major review. **[MODERATE]** = a few good studies or one meta-analysis with caveats. **[WEAK]** = small studies, theory or teacher reports.

---

## (a) Findings, with sources

### 1. What is hard about Turkish for English speakers

- **Overall load.** The US Foreign Service Institute rates Turkish as a "hard" language for English speakers: about 44 weeks (~1,100 class hours) to working proficiency, against ~24 weeks for Spanish. Different summaries put it in different FSI categories, but none call it easy. [MODERATE; secondhand summaries of state.gov data] — https://en.wikibooks.org/wiki/Language_Learning_Difficulty_for_English_Speakers
- **Agglutination and suffix order.** One Turkish word can carry stem + voice + negation + tense + person (`gel·me·di·m` = I didn't come). English learners must split words into morphemes when they listen and stack them when they speak. The usual reference grammar is Göksel & Kerslake (2005), *Turkish: A Comprehensive Grammar* (Routledge). The good news is that the system is very regular, so rules plus practice pay off.
- **Vowel harmony.** Özçelik & Sprouse studied English-speaking learners of Turkish. Beginners lean on **spelling** to work out harmony, and more advanced learners lean on **sound**. So at Torii's level the written dots and umlauts (ı/i, u/ü, o/ö) carry the rule. [MODERATE; focused lab studies] — https://oozcelik.pages.iu.edu/papers/Decreasing%20dependence%20on%20orthography%20in%20phonological%20development%20-%20Turkish%20vowel%20harmony.pdf . The rounded front vowels /y/ (ü) and /ø/ (ö) are "new" categories for English ears. Flege's Speech Learning Model (1995) predicts that new sounds like these need contrast practice. [MODERATE]
- **Case suffixes** (-de at, -e to, -den from, accusative -i, genitive -in). Turkish error analyses of foreign learners keep finding the same trouble spots: vowel harmony, plural, case, possessive, person and tense endings. Learners who don't speak another Turkic language find case endings especially slow to master. [MODERATE; error-analysis studies, mostly not about English speakers] — e.g. https://ir.library.osaka-u.ac.jp/repo/ouka/all/94983/ffle_07_053.pdf , https://dergipark.org.tr/tr/download/article-file/636304
- **SOV word order, and modifiers that come first.** The verb goes last, and relative clauses go *before* the noun (`dans eden kız`). A syntax-error study of 30 A2 English-speaking learners at Indiana University found that word order and clause structure were the main problems. [MODERATE] — via the DergiPark search above
- **Evidential -miş.** English has no grammatical way to say "I didn't see it myself". Even Turkish children master -di versus -miş late (Aksu-Koç & Slobin 1986, in *Evidentiality*, Ablex). Learners need *contrast* (I saw it vs. I heard it), not just a definition. [MODERATE]
- **Easy wins:** no grammatical gender, no articles, regular spelling, and many French and English loanwords (otel, taksi, müze, doktor, kuzen, klavye, park). Concrete words and cognates are learned faster and forgotten less (de Groot & Keijzer 2000, *Language Learning* 50(1)). [MODERATE] **False friends** are a fun trap: *pasta* = cake, *sigara* = cigarette, not cigar.

### 2. Memory science (the strongest evidence in this report)

- **Retrieval practice beats re-studying.** Learners studied 40 Swahili–English word pairs. Testing a pair again after it was already known produced large gains a week later. Re-studying it produced none. Learners could not tell which method worked for them (Karpicke & Roediger 2008, *Science* 319). [STRONG] — https://pubmed.ncbi.nlm.nih.gov/18276894/ . A big review rates practice testing and spaced practice as the only two "high utility" study techniques (Dunlosky et al. 2013, *Psychological Science in the Public Interest* 14(1)). [STRONG] — https://www.aft.org/ae/fall2013/dunlosky
- **Spacing.** More than 1,350 people learned facts and were tested up to a year later. The best review gap was about 10–20% of how long you want to remember the material, and a gap that is too short hurts more than one that is too long (Cepeda et al. 2008, *Psychological Science* 19(11)). [STRONG] — https://pubmed.ncbi.nlm.nih.gov/19076480/ . Spacing about doubled L2 vocabulary gains a week later (Nakata 2015, SSLA). [MODERATE] For lasting memory, review gaps should grow to weeks and then months.
- **Interleaving.** Mixing grammar exercises, instead of blocking them by type, improved long-term retention for 115 L2 learners (Nakata & Suzuki 2019, *Modern Language Journal* 103(3)). [MODERATE] Interleaving helps most when the items are easy to confuse, like -di/-miş/-iyordu or -de/-den/-e.
- **Desirable difficulties.** Effort that slows practice down (generating an answer, spacing, mixing) improves long-term memory even though it feels worse (Bjork 1994). [STRONG as a principle] This is why a hint that gives away the answer should not count as full learning.
- **Feedback.** Multiple-choice can plant the wrong answers (Roediger & Marsh 2005), and feedback after each answer removes that effect (Butler & Roediger 2008, *Memory & Cognition* 36(3)). [STRONG] — https://pubmed.ncbi.nlm.nih.gov/18491500/ . The game already does this well. In L2 classrooms, **prompts** (making the learner fix the error herself) beat **recasts** (just showing the right form), especially for free production (Lyster & Saito 2010, SSLA 32, 15 studies). [MODERATE-STRONG] — https://discovery-pp.ucl.ac.uk/10066737/1/Saito%20AAM%20LIA-Lyster%20%26%20Saito-2010.pdf . Corrective feedback has a medium, lasting overall effect (Li 2010, *Language Learning* 60(2)). [STRONG]

### 3. Mnemonics, humour, pictures, personal content

- **Keyword method** (link the foreign word to an English sound-alike plus a vivid picture): 72% vs 46% recall for 120 Russian words (Atkinson & Raugh 1975, *JEP: Human Learning and Memory* 104(2)). [STRONG for short-term receptive recall] — https://escholarship.org/uc/item/5gb7g0zc . **Caveat:** Dunlosky et al. (2013) rate it "low utility" because the gains are mainly *receptive* (Turkish → English) and fade without later retrieval. Wang, Thomas & Ouellette (1992, *J. Educational Psychology*) found keyword learners forgot faster over a week. [MODERATE] **Conclusion:** use mnemonics as the *first hook* and the *first hint*, then always follow up with spaced retrieval.
- **Humour.** Funny sentences are remembered better than non-funny ones in both free and cued recall, and how funny each person finds them predicts recall (Schmidt 1994, *JEP:LMC* 20). [MODERATE-STRONG] The effect is strongest when funny items are *mixed* with plain ones, so not everything should be a joke. Bizarreness shows the same pattern (https://pubmed.ncbi.nlm.nih.gov/23737359/). In L2 classes, language play draws attention to form, and forms met in playful episodes were recalled better (Bell 2012, *Language Learning* 62(1); Bell 2009, *Language Teaching Research* 13(3)). [WEAK-MODERATE]
- **Pictures (dual coding).** Words stored as both a word and an image are recalled better (Paivio 1971; Clark & Paivio 1991). [STRONG for concrete words] The 9.8 emoji pictures are right. They help concrete words more than abstract suffixes.
- **Self-reference.** Information tied to yourself is remembered better (Rogers, Kuiper & Kirker 1977; meta-analysis of 129 studies, Symons & Johnson 1997, *Psychological Bulletin* 121). [STRONG, effect varies] Close others (a partner, a pet) give part of the same boost. Sentences about Torii, Bandit and Kaan are the cheapest memory booster the game has.

### 4. Teaching grammar and morphology

- **Explicit beats implicit.** In a meta-analysis of 49 samples, explicit instruction (stating the rule) was more effective than implicit exposure, and the effects lasted (Norris & Ortega 2000, *Language Learning* 50). [STRONG] — summary: https://journals.library.columbia.edu/index.php/SALT/article/download/1530/580/3829 . The game's "why" line and colour splits are on the right track.
- **Input processing.** Making learners *use* a form to understand meaning (e.g. "who did it, me or someone else? listen to the ending") works as well as production drills for comprehension (VanPatten's Processing Instruction; Shintani 2015, *Applied Linguistics* 36(3)). [MODERATE]
- **Production for production.** Comprehension-based and production-based teaching do equally well on *receptive* tests, but production practice wins on *productive* tests (Shintani, Li & Ellis 2013, *Language Learning* 63(2)). [MODERATE] — https://espace.curtin.edu.au/bitstream/20.500.11937/54469/2/253836.pdf . Webb (2005, 2009) found the same for vocabulary. This is "transfer-appropriate processing": you get good at what you practise. Torii wants to *say* things to Kaan, so she needs typing and building, not just picking.
- **Chunks.** Frequent suffix strings get stored as units (N. Ellis 2002, SSLA, frequency effects). Practising `-iyorum`, `-dım`, `-acağım`, `-mıyor musun` as chunks, together with a morpheme-by-morpheme gloss (`gel·me·di·m` = come·not·past·I), fits both explicit teaching and chunking. [MODERATE]

### 5. Games, input, tasks

- **Gamification** has a small-to-medium effect on learning (Sailer & Homner 2020, *Educational Psychology Review*, g ≈ 0.5 for cognitive outcomes; story framing and social elements helped). [MODERATE] — https://link.springer.com/article/10.1007/s10648-019-09498-w . For English learners in Korea, a meta-analysis found g = 0.52, strongest for vocabulary, but theses reported much bigger effects than journal articles, so it may be inflated. [MODERATE] What helps is game mechanics that *cause retrieval*. Points, badges and sound effects alone add little.
- **Comprehensible input** (Krashen 1982) is influential but hard to test. Reading and hearing short scenes slightly above her level is useful as a *supplement*. [WEAK-MODERATE]
- **Task-based learning** (finish a real job in the language: order, haggle, give directions) fits the game's missions well. [MODERATE]

---

## (b) Ranked recommendations for this game

Ranked by (learning gain × evidence) ÷ effort. S = under 2 hours, M = half a day to a day, L = several days.

1. **Fix the data bugs in section (d)** (duplicate WORDS, wrong accepted answers, wrong English). **S.** Wrong answers marked right, or right answers marked wrong, teach errors, and MC lures stick without good feedback (Roediger & Marsh 2005).

2. **Typed answers that catch vowel-harmony mistakes ("almost!").** `QuizUI.norm` folds ı→i, ü→u, ö→o, so a harmony error in a typed answer counts as correct. Grade in two passes: (1) exact match = DOĞRU; (2) match only after folding = **"Almost! ✅ watch the dots: you typed *yim*, it's *yım* (last vowel a → ı)"**. Give credit (keep "accents optional" for keyboards without Turkish letters) but show the fix and don't promote the SRS box. For suffix drills, where harmony *is* the point, count it as half credit. **S–M.** Evidence: beginners lean on spelling for harmony (Özçelik & Sprouse); feedback (Butler & Roediger 2008; Li 2010).

3. **Spacing for everything, not just words.** Today only WORDS have Leitner boxes (`Review.srs`). Grammar items, suffix drills and missed questions have none. Changes:
   (a) Put missed questions on the same box schedule, keyed by `Lessons.qkey`. They leave the list after **two correct answers on different days**, not one.
   (b) Give each suffix pattern (`Teach.DRILLS` entries) its own box, so drills come back when due.
   (c) Extend `Review.WAIT` past 8 days: add boxes 6 and 7 at ~21 and ~60 days (Cepeda: for months of retention, gaps need to grow to weeks).
   (d) Replace the FIFO 30-item cap with "weakest first". **M.** Evidence: Cepeda 2008, Karpicke & Roediger 2008, Dunlosky 2013.

4. **Hints lower the reward AND the learning credit.** A correct answer after the split or letters hint should count as "seen", not "known": no SRS promotion, and the miss stays on the list. The rule and picture hints can still count. **S.** Evidence: desirable difficulties (Bjork 1994); otherwise the SRS mistakes hinted answers for mastered ones.

5. **More production, in steps.** Right now 65% of items are multiple-choice (258 of 398), and most fills are suffix-only. Use a fixed ladder per item: **first time MC → next time tiles → then typed**. Today the "hard" twin only appears after 3 right in a row. Also add **morpheme tiles** (`gel` `me` `di` `m` plus decoys `dı` `ti` `mi`) so she *builds* the word and sees the gloss. **M.** Evidence: Shintani, Li & Ellis 2013; Webb 2005/2009; N. Ellis 2002 (chunks).

6. **Kill and battle quizzes should pull from her due reviews, only from taught units.** `skills.gd _battle_quiz` currently picks random WORDS with t ≥ 2, including words she has never met, and a random GQ item from all 26 (60% of the time), whatever unit she is on. Instead, take the most-overdue SRS item (word, suffix pattern or missed question) from units ≤ her current unit. Mix in an earlier unit's confusable (e.g. -di vs -miş). **S–M.** Evidence: interleaving (Nakata & Suzuki 2019); retrieval in low-stakes moments.

7. **Mnemonic and joke cards as the FIRST thing she sees for a new word or suffix, and in the hint ladder.** Add an optional `mn` field to WORDS, `DRILLS` and the questions, holding the lines from section (c). Show it on the word toast and the lesson page, and make it hint step 1.5 ("Want a memory trick?") before the picture. Only about 1 item in 3 should be a joke, since humour works best mixed with plain items. **M** (writing done below; code is S). Evidence: Atkinson & Raugh 1975; Schmidt 1994; Paivio; caveat from Dunlosky 2013, so always pair with recs 3 and 6.

8. **Make it about Torii, Bandit and Kaan.** Swap generic examples (`Josh uzaylı gördü`, `kız`, `adam`) for sentences about her: `Bandit masanın altında`, `Kaan'ı özledim`, `Bandit çorabımı yedi!`. Add a "Günlük / Diary" prompt at the end of a unit: she types one sentence about her day with that unit's ending (graded loosely: the ending is present and harmony is right). **S** for swapping examples, **M** for the diary. Evidence: self-reference (Symons & Johnson 1997); task-based learning.

9. **Hoca: prompt before telling, and re-ask later, not right away.** `hoca.gd plan_for` (the generic path) re-asks the *same* question twice right after showing the answer (`qs = [q, hard, q]`). That tests short-term memory and inflates "correct". Instead: (a) on a first wrong *typed* answer, give one retry with a nudge before revealing ("the last vowel is **a**, try again"). This is a prompt, which beats a recast (Lyster & Saito 2010). (b) Put the missed item back 3–5 questions later, or at the start of the next quiz, in a *different format*. **S–M.**

10. **Contrast scenes for confusable grammar.** Add mini-games built on minimal pairs: **-di vs -miş** ("Did you SEE Bandit eat the sock, or did Kaan TELL you?" → `yedi` / `yemiş`); **-de / -den / -e** (Bandit is *at* / *from* / *to* the park, shown with arrows); **-iyor vs -iyordu vs -di**. Make her pick by *meaning*, not form, as Processing Instruction does. **M.** Evidence: VanPatten / Shintani 2015; Aksu-Koç & Slobin.

11. **Listening pairs for ı/i and u/ü.** One quick review type: TTS says `kız`/`kiz`, `sür`/`sur`, `ölü`/`olu`, and she taps which one she heard. **S** (TTS and the AGAIN button exist). Evidence: Flege SLM; harmony needs reliable perception of these vowels.

12. **"Freebie" and "trap" word tags.** Mark cognates (otel, taksi, doktor, park, müzik, kuzen, kokteyl) as 🎁 free words to boost confidence early. Mark false friends (*pasta* = cake, *sigara*, *kahvaltı* = "under coffee" = breakfast) as 🪤 traps with a joke. **S.** Evidence: de Groot & Keijzer 2000; humour.

13. **Make XP follow learning.** Pay bonus XP for *spaced* reviews done on time and for typed answers. A streak should be "days with a review", not answers in a row. **S.** Evidence: Sailer & Homner 2020 (mechanics tied to the learning activity).

14. **A drill for the aorist (-r / -ar / -ir).** It is the most irregular core tense (gelir, yapar, görür, alır, kalır, bilir…). It has no drill but feeds units 7 (`-er misiniz?`), 10 (`-irse`) and 14 (`-erdi`). Add a hand-written stem list, since the rule can't be computed (single-syllable verbs vary). **S–M.**

---

## (c) Mnemonics for a playful American adult

Format: **Turkish (meaning)**, then the sound-alike, then a silly picture. They are meant as hooks; the game must still test them later. Pronunciation hints use American spelling: ı ≈ the "uh" in *roses*; ü ≈ "ee" said with rounded lips; ö ≈ "ur" without the r; ş = sh; ç = ch; c = j; ğ is silent and stretches the vowel before it.

### Core suffixes and rules

- **Vowel harmony, 2-way (e/a):** "Front vowels **e i ö ü** are *Torii's* vowels, made with the lips forward for a kiss. Back vowels **a ı o u** are *Bandit's*, deep in the throat like a woof. A suffix sits with its own team: ev·**ler**, kız·**lar**."
- **4-way (i/ı/u/ü):** "The suffix copies the last vowel's outfit: front or back, lips round or flat. Kaan in a round hat (o, u) → **u**. Torii in round sunglasses (ö, ü) → **ü**."
- **fıstıkçı şahap (p ç t k f h s ş):** "Shahap the pistachio seller." This is the real rhyme Turkish kids learn. "After Shahap's hard letters, a soft **d** turns into a hard **t**: iç·**ti**, yap·**tı**. Pistachio shells are HARD."
- **k → ğ between vowels:** "Köpek is so relaxed that between two vowels his **k** lies down and becomes a silent **ğ**: köpe**ğ**im. Bandit naps the same way."
- **-lar / -ler (plural):** "LARge numbers. Bandit sees one cat, then *kediler*: a LARge pack of cats. He's out."
- **mı / mi / mu / mü (question):** "A floating 'Me?' with a raised eyebrow. *Bandit, çorabımı sen mi yedin?* (Bandit, did YOU eat my sock?) The 'mi' points straight at the suspect."
- **-(y)ım / -im (I am):** "Sounds like **I'm**, just at the end: *yorgun·um* = tired, I'm. *Mutlu·yum* = happy, I'm. Yoda speaks Turkish."
- **-sın / -sin (you are):** "You're **sin**fully cute: *Tatlı·sın*. Kaan says this daily."
- **-da / -de (at, in):** "**THERE**: Bandit is *plaj·da*, AT the beach, rolling in something gross."
- **-a / -e (to):** "**AH!**, the sound you make heading somewhere fun: *plaj·a*! TO the beach, ahh!"
- **-dan / -den (from):** "**DAN** came FROM Sacramento: *Sacramento'·dan*."
- **-iyor (-ing, now):** "**YO**, I'm doing it RIGHT NOW, yo: *gel·iyor·um* = I'm coming, yo!"
- **-dı / -di (past, I saw it):** "**DID**: *gel·di* = he DID come. -di = did."
- **-acak / -ecek (future):** "**A JACK**: I'll get a jack and change the tire *later*: *al·acağ·ım* = I'll take it. (The k goes soft and lies down: ğ.)"
- **-alım / -elim (let's):** "**Let's ALL EAT 'em**: *yi·yelim* = let's eat! *Gid·elim* = let's go!"
- **-mak / -mek (to …):** "**MAKE** it a verb: *yap·mak* = to make, *sev·mek* = to love."
- **-abil / -ebil (can):** "Sounds like **ABLE**: *gel·ebil·ir·im* = I'm able to come."
- **-ama / -eme (can't):** "**Oh-MAMA**, I can't: *gid·emem* = I can't go. Pouty face."
- **-malı / -meli (must):** "You MUST go to the **MALL-y**: *git·meli·yim* = I must go. Kaan says this about sneakers."
- **-sa / -se (if):** "**SAY** you come… *gelir·se·n* = if you come."
- **-mış / -miş (apparently, I heard):** "**MISH-mash gossip mode**. I MISSed seeing it, so I'm just repeating it: *Bandit çorabı ye·miş!* = apparently Bandit ate the sock (Kaan told me)."
- **-ıyordu / -iyordu (was -ing):** "-iyor (yo, now) + **-du** (did) = 'was doing, yo': the background music of a story."
- **-an / -en (who / that does it):** "**AN** action label stuck BEFORE the noun: *dans ed·en kız* = the dancin' girl (Torii)."
- **-dır / -dir (make someone do it):** "The **DIRECTOR** makes people do things: *gül·dür* = make laugh. *Güldürme beni!* = Don't make me laugh! (Kaan, every time.)"
- **-cı / -ci (person who does or sells it):** "**The GEE (guy)**: *simit·çi* = simit guy, *balık·çı* = fish guy, *kahve·ci* = coffee guy. Kaan = *şaka·cı*, joke guy."
- **-lık / -lik (thing for it, -ness):** "**-like stuff**: *göz·lük* = eye-stuff (glasses), *güzel·lik* = beautiful-ness."
- **-sız / -siz (without) and -lı / -li (with, from):** "*şeker·siz* = sugar-**SEES**-nothing (no sugar). *süt·lü* = with milk, **lee**-ky milk. *Sacramento·lu* = from Sacramento."
- **-seydi (if only … had):** "**Say, I'd…** *Bil·seydi·m* = If only I'd known. *Keşke* (CASH-kay) = if only I had cash."
- **değil (not, for nouns and adjectives):** "**DAY-eel**: *Bandit kötü değil* = Bandit is not bad. He's just a sock enthusiast."

### ~45 high-value words (units 1–16)

1. **ekmek** (bread): "ACHE-mek: Bandit's jaw aches from stealing the whole loaf."
2. **su** (water): "**Sue** spilled water all over Bandit."
3. **var / yok** (there is / there isn't): "VAR-oom, there IS a car! / **YOLK?** YOK: no eggs, no yolk."
4. **evet / hayır** (yes / no): "**Eve**? Yes, it's New Year's Eve! / **HIGH-ur**? No, nobody's high."
5. **merhaba** (hello): "**MARE-ha-ba**: a horse neighs hello."
6. **güle güle** (bye, said to the one leaving): "**Goolay goolay**: wave Bandit's paw at whoever's leaving."
7. **hoşça kal** (bye, said by the one leaving): "**Hosh-cha KAHL**: 'Hush, ya'll stay' (you stay, I'm out)."
8. **teşekkürler** (thanks): "**Tea, sugar, cure, lair**: thanks for the tea with sugar."
9. **köpek** (dog): "**Co-PECK**: Bandit pecks Torii's face with kisses."
10. **kedi** (cat): "a **KEDDY** cat, a teddy cat Bandit wants to chase."
11. **çay** (tea): "it's just **chai**."
12. **deniz** (sea): "**Denny's** by the sea, pancakes with a view."
13. **hesap** (bill): "**Hey, SAP**, it's your turn to pay the bill (Kaan)."
14. **afiyet olsun** (enjoy your meal): "**A feet, all soon**: eat before Bandit gets your feet."
15. **yarın** (tomorrow): "**YAR-in**: yarn tomorrow. Torii will knit tomorrow, promise."
16. **dün** (yesterday): "**DONE**: that's done, yesterday."
17. **bugün** (today): "**BOO! GÜN**: today jumps out at you."
18. **güzel** (beautiful): "**GOOSE-ELLE**: a beautiful goose named Elle."
19. **çok** (very): "**CHOKE**: it's VERY good, I'm choking (on baklava)."
20. **büyük / küçük** (big / small): "**BOO-yook** is BIG and scary / **coo-CHOOK** is a little chick."
21. **sıcak / soğuk** (hot / cold): "**Suh-JAK**: Jack is hot / **So-OOK**: so cold, ook!"
22. **kirli / temiz** (dirty / clean): "**KEER-lee**: Bandit's curly, dirty fur / the **TEAM** is clean."
23. **pahalı / ucuz** (expensive / cheap): "**Pa-HOLLY**: Hollywood prices / **oo-JOOZ**: cheap juice."
24. **yorgun** (tired): "**YOR-goon**: you're a goon when you're tired."
25. **aç** (hungry): "**OUCH**: hunger hurts. (Bandit is always aç.)"
26. **mutlu** (happy): "**MUTT-loo**: a happy mutt. That's Bandit."
27. **kızgın** (angry): "**KIZZ-gin**: angry after a bad gin."
28. **gitmek** (to go): "**GIT!**: go, git! (Bandit, off the couch.)"
29. **gelmek** (to come): "**GEL**: come here, I'll fix your hair with gel."
30. **bakmak** (to look): "**BOCK**: look, a chicken going bock-bock!"
31. **yemek** (to eat / food): "**YUM-ek**."
32. **içmek** (to drink): "**ITCH-mek**: drink something for that itchy throat."
33. **uyumak** (to sleep): "**OO-yoo-mak**: Bandit snoring 'ooyoo'."
34. **konuşmak** (to speak): "**CON-oosh**: a con man who talks and talks."
35. **anlamak** (to understand): "**AHN-la-mak**: 'Ahh, now I understand, Mac!'"
36. **bilmek** (to know): "**BILL** knows everything. Bilmiyorum = I don't know, ask Bill."
37. **sevmek** (to love): "**SAVE-mek**: love saves. *Seni seviyorum* = I love you."
38. **özlemek** (to miss someone): "**OZ-lemek**: missing Kaan like Dorothy missed Kansas. *Seni özledim.*"
39. **istemek** (to want): "**I STEAM**: I want a steam room, now."
40. **lazım** (needed): "**LAZY-'m**: I'm lazy, a nap is *lazım*."
41. **hızlı / yavaş** (fast / slow): "**HISS-luh**: a hissing fast snake / **ya-VASH**: you wash the dishes sloooowly."
42. **uzak / yakın** (far / near): "**OO-zak**: far as the Land of Oz / **YA-kun**: Kaan is near, yakın."
43. **kolay / zor** (easy / hard): "**CO-lie**: an easy collie / **ZOR** = SORE: hard work makes you sore."
44. **hatırlamak / unutmak** (remember / forget): "**HAT-ır**: put on your thinking hat / **OO-NUT**: oops, nut brain forgot."
45. **keşke** (if only): "**CASH-kay**: if only I had cash."
46. **birlikte** (together): "**BEER-lick-teh**: sharing a beer together."
47. **hediye** (gift): "**HEADY-yeah!** you got me a gift!"
48. **şaka** (joke): "**SHOCK-a**: a shocking joke. *Şaka yapıyorsun!* = you're joking!"

Bonus false-friend joke cards: **pasta** = CAKE ("Torii orders pasta, gets a birthday cake. Best mistake ever."). **kahvaltı** = breakfast, literally "under coffee" ("breakfast is what happens under the coffee"). **sigara** = cigarette, not cigar. **otel / taksi / doktor** = free words, you already know them.

Usage notes: show the mnemonic on first contact and as an optional hint. Never show it on the review *after* she has gotten the item right twice, because the bare word must be retrieved. Keep the mix at about one joke card per three plain ones (Schmidt 1994: humour works best mixed in).

---

## (d) Bugs and weak spots

Severity: **H** = teaches something wrong or grades wrong, **M** = confusing or weak learning, **L** = cosmetic.

1. **H: duplicate WORDS entries** (`turkish.json` WORDS): `ay` (moon / month, and moon), `ev` (house, home), `gözlük` ×2, `sabah`, `akşam`, `gece`, `yıldız`, `koşmak`, `beklemek`, `almak` (to take / to buy, and to buy / take). `Lessons._vocab_q` excludes only the *same dict* (`w != target`), so a duplicate can be a distractor. Result: two identical Turkish options ("ay" / "ay"), or two correct English options ("moon / month" and "moon").
2. **H: typed answers ignore Turkish letters** (`QuizUI.norm`, used by `_submit_fill` and `_submit_order`). ı/i, ü/u, ö/o, ş/s, ğ/g, ç/c are folded, so harmony errors pass: `Öğrenci___` + "yım", `Antalya___` + "liyim", `Türk mü___` + "sun", `otur___` + "ürdüm" are all graded DOĞRU. Harmony is exactly what these items test. Fix: rec 2.
3. **H: wrong form accepted:** POOLS 14, fill "I used to live here = Burada otur___" accepts `ardım` → *oturardım* is not Turkish (otur takes -ur: *otururdum*).
4. **H: wrong form accepted:** POOLS 14, fill "while walking = yürü___" accepts `ken` → *yürüken* is wrong. Only `rken` (yürürken) is right.
5. **H: wrong translation:** POOLS 7, MC "I intend to come (niyet) = Gelmek istiyorum". That means "I want to come", and the hint word *niyet* isn't in any option. Fix: "I want to come" = Gelmek istiyorum, or teach *gelmeye niyetim var*.
6. **H: English doesn't match the Turkish:** UNITS 11 "Reporting What Others Said" and POOLS 11, MC "She said she was coming = Geldiğini söyledi". *Geldiğini söyledi* = she said she (had) came/come. The lesson's own line says *Geleceğini söyledi* = he said he would come. Fix the English to "She said she had come", or make the answer *Geleceğini söyledi*.
7. **M: wrong part highlighted:** UNITS 10, lesson line `[i]Gel[b]ir[/b]sen[/i]` bolds the aorist **-ir** in a lesson about **-se** = if. Should be `Gel·ir·[b]se[/b]·n`.
8. **M:** POOLS 1, fill "Hello (informal) = ___" accepts only `merhaba`. Merhaba is neutral; the informal word is *selam*, which is graded wrong. Drop "(informal)" or accept selam.
9. **M:** POOLS 9, fill "I am going to Cameroon = Kamerun ___ gidiyorum", answer `a`. The blank hides the apostrophe and shows a space, so the result looks like "Kamerun a". Use `Kamerun'___`.
10. **M:** UNITS 15, MC "müzik + -ci = musician", tr "müzisyen / müzikçi". The normal word is *müzisyen* (a loan, not -ci), so it's a confusing example of -ci. Swap for *kitap + -çı = bookseller*.
11. **M: units used before they're taught** (the book order says otherwise):
    - Unit 3 pool uses -iyor (`Koş___ uyorum`, `Çok hızlı koşuyorsun`), which is unit 4.
    - Unit 5 pool `Arabayı yıkamalıyım` uses -meli (unit 9) plus the accusative.
    - Unit 1 pool `Bu benim evim` uses the possessive (unit 4).
    - Unit 2 pool `Sokakta çok araba var` uses the locative.
    Move these items or swap them out.
12. **M: battle (kill) quiz ignores her progress** (`skills.gd _battle_quiz`). Vocab comes from *all* WORDS with t ≥ 2, including words she has never met. 60% of the time it's a random GQ item from all 26, so unit 1 Torii can get -meli or -le. Same in `Lessons._vocab_quiz` (random GQ at lvl ≥ 4). Fix: rec 6.
13. **M: GQ has only 26 items** and drives 60% of battle quizzes, so the same 26 repeat constantly.
14. **M: a missed question leaves the list after ONE correct answer** (`lessons.gd _on_answer`), even right after Hoca showed the answer or with every hint used. The `missed.size() > 30 → pop_front` cap silently drops the oldest misses that are still unlearned.
15. **M: hinted answers count as mastery.** `Review.mark(tr, ok)` promotes the box no matter how many hints were used. After the letter-by-letter hint she is "correct" with almost no recall. Fix: rec 4.
16. **M: Hoca re-asks immediately** (`hoca.gd plan_for`, generic path: `qs = [q, hard, q]`). The same question twice, seconds after showing the answer, is massed and recognition-only, and it inflates scores. The suffix path is better (fresh stems).
17. **M: too much recognition.** 258 of 398 lesson and pool items are MC (65%), 93 are fills (mostly the suffix only), 47 are word order. No item asks for a full sentence typed from English except `Teach.recall_q` for single words. The "hard" typed twin only shows after a 3-answer streak.
18. **M: the SRS tops out at 8 days** (`Review.WAIT = [0, 600, 72000, 259200, 691200]`). That is too short for months of retention (Cepeda 2008). Box 5 words come back every 8 days forever, which is a little too often once mastered and too soon for the long run. Add longer boxes.
19. **M: only words are spaced.** Suffix patterns (`Teach.DRILLS`), GQ items and missed questions have no due dates. They come back at random or not at all.
20. **M: duplicate drills, missing aorist.** `Teach.DRILLS` units 11 and 13 both drill -mIş. The aorist (-r/-ar/-ir), needed in units 7, 10 and 14, never gets a drill, and unit 10's drill gives the aorist stems ready-made (`gelir`, `yapar`).
21. **L:** POOLS 8, fill "Aman ___!" stores the answer as `allahım` (lower case), so the feedback shows "Aman allahım!". Should be *Allahım*.
22. **L:** POOLS 2, "She is a doctor = Doktor". This is correct, but a bare *Doktor* looks like a mistake to an English speaker. *O doktor* reads better as the answer, with "(o can be dropped)" in the why.
23. **L:** the WORDS entries `kapı = made point (blocked)` and `kırık = hit checker (on the bar)` are backgammon meanings. *Kapı* is also drilled as "door" (`Teach.DRILLS` unit 1), so a vocab question can ask her to pick "made point" for kapı. Mark tavla words with their own `t`, or keep them out of the general vocab pool.
24. **Checked, not a bug:** every MC in the JSON has `a: 0`, but `quiz_ui.gd` shuffles the options on every show, so the answer position is random in play.

Totals: **23 bugs and weak spots** (6 H, 14 M, 3 L), plus one check that came out OK.
