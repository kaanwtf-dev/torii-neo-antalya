# 10.4 GÖREV: a SECOND side quest for every textbook unit (16 more people round the map), next to unit_quests.py's
# first set. Same helpers (read from unit_quests.py), same snap.json from --cfplay=spots ({"<quest>/<path>": [x, z]}).
# New puzzle looks: word (word tiles in Turkish order), door (knock on the house number the Turkish says).
# Run: python3 tools/quests/unit_quests2.py tools/quests/snap2.json (the snaps the game found, kept in the repo).
# Run again = these 16 are replaced, never doubled; nothing else in quests.json is touched.
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(HERE, "unit_quests.py")).read()
exec(src[:src.index("# ---------------------------------------------------------------- Unit 1")])
QJ = os.path.join(ROOT, "godot/assets/side/quests.json")
SNAP = sys.argv[1] if len(sys.argv) > 1 else None

def word(words, order, lab, dx, dz, clue, en, mean, who, say):
    sp = [[dx - 4.5 + 3 * (i % 4), dz + (1.6 if i % 3 else 0), w] for i, w in enumerate(words)]
    return dict(pick("word", sp, order, lab, dx, dz, clue=clue, en=en, who=who, say=say), mean=mean)

def doors(nums, order, lab, dx, dz, clues, ens, found, who, say):
    sp = [[dx - 6 + 4 * i, dz + (0 if i in (0, len(nums) - 1) else 1.5), str(n)] for i, n in enumerate(nums)]
    return pick("door", sp, order, lab, dx, dz, clues=clues, ens=ens, found=found, who=who, say=say)

# ---------------------------------------------------------------- Unit 1 · Bu ne? (picture signs)
N = "MİNİK ELA 👧"
add(1, "ela", N, -36, 92, "female", 0, 1101, ["<i>Bu ne? Bu ne? Bu ne?</i> What's this? 👧", "<i>Bu bir kedi!</i> = This is a cat!"],
    "BU NE? · WHAT IS THIS?", "Resimler · The pictures",
    ["<i>Merhaba abla!</i> I'm Ela, I'm five. 👧 My teacher gave me homework: find the right pictures!",
     "But I can't read yet. 😭 You read the Turkish, I point. <b>Bu ne?</b> = What is this?"],
    [pick("sign", [[-6, 6, "🐱"], [-2, 9, "🍎"], [2, 9, "🚗"], [6, 6, "🌳"]], [1, 3, 0], "Find Ela's pictures 🪧", 0, 7,
          clues=["Bu bir ELMA.", "Bu bir AĞAÇ.", "Bu bir KEDİ."], ens=["This is an apple.", "This is a tree.", "This is a cat."], who=N,
          say=["Read the Turkish on your quest line and press <b>E</b> at the right picture. <i>bir</i> = a / one."]),
     ch(0, 0, N, "Ela", "Check Ela's homework 👧", "Ela holds up a picture of a 🚗 and asks: \"<b>Bu ne?</b>\"",
        [("Bu bir araba.", "This is a car.", "<i>Araba! Vın vın!</i> 🚗 Ten out of ten!", 1), ("Bu bir kedi.", "This is a cat.", "A cat with WHEELS? 😂"),
         ("Araba var mı?", "Is there a car?", "Yes, right here! But what IS it?"), ("Bu ne?", "What's this?", "That's MY question, abla! 😤")])],
    ["<i>Teşekkürler abla!</i> My teacher will give me a star! ⭐", "<i>Bu ne?</i> = what is this? · <i>bu bir ...</i> = this is a ... · <i>bir</i> = a / one"],
    [["elma", "apple", "🍎"], ["ağaç", "tree", "🌳"], ["kedi", "cat", "🐱"], ["bu ne?", "what is this?", "❓"]], 140)

# ---------------------------------------------------------------- Unit 2 · Siz Türk müsünüz? (word tiles + the right question)
N = "RADYOCU TUNA 📻"
add(2, "tuna", N, 30, -60, "male", 3, 2202, ["<i>Canlı yayındayız!</i> We're live! 📻", "<i>müsünüz?</i> = are you?"],
    "CANLI YAYIN · LIVE ON AIR", "Röportaj · The interview",
    ["<i>Merhaba, merhaba!</i> 📻 I'm Tuna, and this is my street radio show. Today's guest is... YOU!",
     "But the guest asks the questions today. 😎 Build your first question from my word tiles, live on air!"],
    [word(["Türk", "Siz", "müsünüz?"], [1, 0, 2], "Build the question on the tiles ✍", 0, 7,
          "Are you Turkish?", "Siz Türk müsünüz? (you · Turkish · are you?)", "Are you Turkish? 📻", N,
          ["Ask me: <b>Are you Turkish?</b> Touch the tiles in Turkish order. <i>müsünüz?</i> = are you? It goes LAST."]),
     ch(0, 0, N, "Tuna", "Ask Tuna where he is from 📻", "Tuna: \"<b>Evet, Türk'üm!</b>\" Now he only answers if you ask the next question right. You want to know where he's from.",
        [("Nerelisiniz?", "Where are you from?", "<i>İzmirliyim!</i> I'm from İzmir. Best city in the world, sorry. 😎", 1),
         ("Nereye gidiyorsunuz?", "Where are you going?", "*static noise* ...wrong question, no answer! 📻"),
         ("Türk müyüm?", "Am I Turkish?", "I don't know, are you? 😂"), ("Neredesiniz?", "Where are you?", "I'm right HERE. On the radio. 🙄")]),
     ch(0, 0, N, "Tuna", "Answer the last question 📻", "Tuna turns the mic to you: \"<b>Siz Amerikalı mısınız?</b>\" <i>(Are you American?)</i>",
        [("Evet, Amerikalıyım.", "Yes, I'm American.", "<i>Hoş geldiniz!</i> And that's the show, folks! 📻", 1), ("Hayır, Amerikalıyım.", "No, I'm American.", "No... yes? My listeners are confused! 😵"),
         ("Evet, Amerikalı mısınız?", "Yes, are you American?", "I asked YOU! 😄"), ("Ben radyoyum.", "I'm the radio.", "Then I'm talking to myself... 📻")])],
    ["<i>Harika bir program!</i> Great show! You're famous now. 📻⭐", "<i>-mi / -mı / -mu / -mü</i> = question, always at the END · <i>Nerelisiniz?</i> = where are you from?"],
    [["radyo", "radio", "📻"], ["Nerelisiniz?", "where are you from?", "🗺"], ["müsünüz?", "are you?", "❓"]], 160)

# ---------------------------------------------------------------- Unit 3 · Kaç tane? (count the fruit in the boxes)
N = "MANAV HÜSEYİN 🍎"
add(3, "huseyin", N, 4, -186, "male", 5, 3303, ["<i>Taze meyve, ucuz meyve!</i> Fresh fruit, cheap fruit! 🍎", "<i>Kaç tane?</i> = How many?"],
    "KAÇ TANE? · HOW MANY?", "Siparişler · The orders",
    ["<i>Hoş geldin!</i> 🍎 I'm Hüseyin, the greengrocer. Three customers ordered by phone, and my helper went home!",
     "Find the box with the right number of fruit. <b>bir</b> 1 · <b>iki</b> 2 · <b>üç</b> 3 · <b>dört</b> 4 · <b>beş</b> 5. And after a number, Turkish says <i>elma</i>, never <i>elmalar</i>!"],
    [pick("box", [[-6, 6, "🍎🍎"], [-2, 9, "🍋🍋🍋🍋"], [2, 9, "🍎🍎🍎"], [6, 6, "🍊🍊🍊🍊🍊"]], [2, 3, 1], "Find each order's box 📦", 0, 7,
          clues=["Ayten Hanım: ÜÇ elma, lütfen.", "Bay Kaya: BEŞ portakal istiyorum.", "Selin: DÖRT limon, lütfen."],
          ens=["Mrs Ayten: three apples, please.", "Mr Kaya: I want five oranges.", "Selin: four lemons, please."], who=N, found="🍎🍊🍋",
          say=["Read the order on your quest line, count the fruit, press <b>E</b> at the right box."]),
     ch(0, 0, N, "Hüseyin", "Sell some fruit 🍎", "A man asks: \"<b>Elma kaç lira?</b>\" <i>(How much are the apples?)</i> The sign says 🍎 = 10 ₺. He wants two.",
        [("İki elma yirmi lira.", "Two apples, twenty lira.", "<i>Buyurun!</i> Correct AND polite. You're hired! 🍎", 1), ("İki elmalar yirmi lira.", "Two apples (plural) twenty lira.", "No -lar after a number! <i>iki elma</i>."),
         ("İki elma on lira.", "Two apples, ten lira.", "Hey! I'm not a charity! 😱"), ("Elma yok.", "No apples.", "There are a hundred apples behind you! 😂")])],
    ["<i>Eline sağlık!</i> Great work! Take an apple. Or three. 🍎", "<i>Kaç tane?</i> = how many? · <i>Kaç lira?</i> = how much? · number + singular: <i>üç elma</i>"],
    [["portakal", "orange", "🍊"], ["limon", "lemon", "🍋"], ["kaç tane?", "how many?", "🔢"], ["manav", "greengrocer", "🥬"]], 170)

# ---------------------------------------------------------------- Unit 4 · Nerede saklanıyor? (hide and seek: hidden spots)
N = "SEDEF ABLA 🙈"
add(4, "sedef", N, -40, 150, "female", 4, 4404, ["<i>Saklambaç oynuyoruz!</i> We're playing hide and seek! 🙈", "<i>saklanıyor</i> = is hiding"],
    "SAKLAMBAÇ · HIDE AND SEEK", "Kim nerede? · Who is where?",
    ["<i>Selam!</i> 🙈 I'm Sedef, I'm babysitting. The kids are hiding and I've been looking for an hour. 😩",
     "The little one keeps telling me where they are, but in Turkish, and I'm too tired. Find them! <b>-iyor</b> = is ...ing."],
    [pick("hidden", [[-7, 4], [-3, 9], [3, 9], [7, 4], [0, 12]], [3, 1, 4], "Find the hiding kids 🔎", 0, 7,
          clues=["Ali SAĞDAKİ bankın arkasında saklanıyor.", "Su SOLDAKİ ağacın yanında saklanıyor... gülüyor!", "Can EN ARKADA, uzakta saklanıyor."],
          ens=["Ali is hiding behind the bench on the RIGHT.", "Su is hiding next to the tree on the LEFT... she's giggling!", "Can is hiding at the very BACK, far away."],
          who=N, found="🙈 Ali, Su ve Can!",
          say=["<b>sağ</b> = right · <b>sol</b> = left · <b>arka</b> = back. Walk round and press <b>E</b> where you think they are. The spots glow a little when you're close."]),
     ch(0, 0, N, "Sedef", "Tell Sedef 🙈", "Sedef: \"<b>Çocuklar ne yapıyor?</b>\" <i>(What are the kids doing?)</i> They're running to the ice cream truck.",
        [("Dondurmacıya koşuyorlar!", "They're running to the ice cream man!", "<i>Yine mi?!</i> Again?! 🍦😩 OK, one each.", 1), ("Dondurma yiyorum!", "I'm eating ice cream!", "YOU are? Where's mine? 😤"),
         ("Saklanıyorlar.", "They're hiding.", "Not anymore, you found them!"), ("Uyuyorlar.", "They're sleeping.", "I WISH. 😴")])],
    ["<i>Sağ ol canım!</i> Now I can sit down. For one minute. 🙈", "<i>-iyor</i> = is ...ing: <i>saklanıyor, gülüyor, koşuyorlar</i> · <i>sağ</i> right · <i>sol</i> left · <i>arka</i> back"],
    [["saklanmak", "to hide", "🙈"], ["sağ", "right", "👉"], ["sol", "left", "👈"], ["arka", "back", "🔙"]], 180)

# ---------------------------------------------------------------- Unit 5 · Dün gece ne oldu? (drops from ghosts, past tense)
N = "FOTOĞRAFÇI İPEK 📷"
add(5, "ipek", N, -130, -60, "female", 2, 5505, ["<i>Gülümse!</i> Smile! 📷", "<i>Dün gece</i> = last night"],
    "KAYIP FOTOĞRAFLAR · THE LOST PHOTOS", "Hayaletler · The ghosts",
    ["<i>Ah, nihayet biri geldi!</i> (Oh, finally someone came!) 📷 I'm İpek, I take photos.",
     "<i>Dün gece</i> ghosts came into my studio. They <b>took</b> my photos: <i>fotoğraflarımı aldılar!</i> Some ghosts drop one. Bring back <b>5</b>."],
    [drop("foto", "🖼", ["fotoğraf", "photo"], 5, "ghost", 12, -8, "Get İpek's photos back from the ghosts 🖼"),
     ch(0, 0, N, "İpek", "Tell İpek what happened 📷", "İpek: \"<b>Dün gece ne yaptın?</b>\" <i>(What did you do last night?)</i> You fought ghosts, obviously.",
        [("Hayaletlerle savaştım!", "I fought with ghosts!", "<i>Vay be!</i> Wow! Can I take your photo? 📷", 1), ("Hayaletlerle savaşıyorum!", "I'm fighting ghosts!", "Right NOW? Behind me?! 😱 (past tense: <i>-dım</i>)"),
         ("Hayaletlerle savaşacağım!", "I will fight ghosts!", "You already did! Past tense, canım."), ("Uyudum.", "I slept.", "Then who brought my photos? A ghost? 👻")])],
    ["<i>Teşekkürler!</i> 📷 Say <i>peynir!</i> (cheese!) *click*", "<i>-di / -dı / -du / -dü</i> = past: <i>aldılar</i> they took · <i>savaştım</i> I fought · <i>dün gece</i> last night"],
    [["fotoğraf", "photo", "📷"], ["dün", "yesterday", "📅"], ["hayalet", "ghost", "👻"]], 190)

# ---------------------------------------------------------------- Unit 6 · Yarın ne yapacaksın? (word tiles, future)
N = "SÖRFÇÜ ALP 🏄"
add(6, "alp", N, 112, -30, "male", 1, 6606, ["<i>Dalgalar harika!</i> The waves are amazing! 🏄", "<i>-ecek / -acak</i> = will"],
    "YARIN PLAJDA · TOMORROW AT THE BEACH", "Planlar · Plans",
    ["<i>Selam dostum!</i> 🏄 I'm Alp. Tomorrow is the big surf day! Everyone writes their plan on the beach board.",
     "Yours is still empty. The word tiles fell in the sand, all mixed up. Put them in order!"],
    [word(["gideceğim.", "Yarın", "plaja"], [1, 2, 0], "Write your plan on the tiles ✍", 0, 7,
          "Tomorrow I will go to the beach.", "Yarın plaja gideceğim. (tomorrow · to the beach · I will go)", "Tomorrow I will go to the beach. 🏖", N,
          ["Write: <b>Tomorrow I will go to the beach.</b> Time first, place second, verb LAST. That's Turkish!"]),
     ch(0, 0, N, "Alp", "Make plans with Alp 🏄", "Alp: \"<b>Yarın sörf yapacak mısın?</b>\" <i>(Will you surf tomorrow?)</i> You can't swim very well...",
        [("Hayır, yüzeceğim ve dondurma yiyeceğim!", "No, I'll swim and eat ice cream!", "<i>Akıllı kız!</i> Smart girl! 🍦 I'll surf for both of us.", 1),
         ("Hayır, dün sörf yaptım.", "No, I surfed yesterday.", "Yesterday? It rained yesterday! 😂"), ("Evet, sörf yapıyorum.", "Yes, I'm surfing.", "Right now? On the sand? 🏄"),
         ("Sörf ne?", "What is surf?", "...this. This is surf. 🏄 *points at board*")])],
    ["<i>Yarın görüşürüz!</i> See you tomorrow! 🏄", "<i>-ecek / -acak</i> = will: <i>gideceğim</i> I will go · <i>yiyeceğim</i> I will eat · <i>yarın</i> = tomorrow"],
    [["plaj", "beach", "🏖"], ["dalga", "wave", "🌊"], ["yüzmek", "to swim", "🏊"]], 200)

# ---------------------------------------------------------------- Unit 7 · Götürür müsünüz? (doors + deliver)
N = "POSTACI CEMİL 📮"
add(7, "cemil", N, 40, 232, "male", 4, 7707, ["<i>Postanız var!</i> You've got mail! 📮", "<i>götürür müsünüz?</i> = would you take it?"],
    "KAYIP MEKTUPLAR · LOST LETTERS", "Kapı kapı · Door to door",
    ["<i>Merhaba!</i> 📮 I'm Cemil, the postman. My knee hurts today. <i>Bu mektupları götürür müsünüz?</i> (Would you take these letters?)",
     "The house numbers are in Turkish on the envelopes. <b>on</b> 10 · <b>yirmi</b> 20 · <b>otuz</b> 30 · <b>kırk</b> 40 · <b>elli</b> 50."],
    [ch(0, 0, N, "Cemil", "Answer Cemil 📮", "\"<b>Bu mektupları götürür müsünüz?</b>\" <i>(Would you take these letters?)</i>",
        [("Tabii, götürürüm!", "Of course, I'll take them!", "<i>Çok yaşa!</i> (Long live you!) 📮", 1), ("Hayır, götürmem.", "No, I won't take them.", "My knee... 😢 Please?"),
         ("Götürür müsünüz?", "Would you take them?", "I'm asking YOU! 😄"), ("Mektup ne?", "What's a letter?", "...kids these days. 📮")]),
     doors([15, 23, 37, 51], [1, 3, 0], "Knock on the right doors 🚪", 0, 8,
          ["Mektup 1: YİRMİ ÜÇ numara.", "Mektup 2: ELLİ BİR numara.", "Mektup 3: ON BEŞ numara."],
          ["Letter 1: number twenty-three.", "Letter 2: number fifty-one.", "Letter 3: number fifteen."], "📮📮📮 All delivered!", N,
          ["Knock with <b>E</b> on each door in the order of the letters."]),
     dict(TALK, lab="Tell Cemil the letters arrived 📮")],
    ["<i>Ellerine sağlık!</i> 📮 My knee says thank you too.", "<i>-ir / -ar</i> = aorist: <i>götürür müsünüz?</i> = would you take? · <i>götürürüm</i> = I'll take · numbers: <i>yirmi üç</i> 23"],
    [["mektup", "letter", "✉️"], ["postacı", "postman", "📮"], ["götürmek", "to take (somewhere)", "📦"]], 210)

# ---------------------------------------------------------------- Unit 8 · Nereden nereye? (signs, -den / -e)
N = "OTOGARCI KADİR 🚌"
add(8, "kadir", N, -150, -165, "male", 0, 8808, ["<i>Otobüs kalkıyor!</i> The bus is leaving! 🚌", "<i>-den</i> = from · <i>-e</i> = to"],
    "OTOGAR · THE BUS STATION", "Hangi peron? · Which platform?",
    ["<i>İyi günler!</i> 🚌 I'm Kadir. The arrivals board broke and three travellers are lost.",
     "They tell you where they're coming <b>from</b> and going <b>to</b>. Take them to the right platform sign! <b>-den/-dan</b> = from · <b>-e/-a</b> = to."],
    [pick("sign", [[-6, 6, "🚌 ANKARA"], [-2, 9, "🚌 İZMİR"], [2, 9, "🚌 BURSA"], [6, 6, "🚌 KONYA"]], [2, 0, 3], "Send each traveller to the right bus 🪧", 0, 7,
          clues=["\"İzmir'DEN geldim, Bursa'YA gidiyorum.\"", "\"Konya'DAN geldim, Ankara'YA gidiyorum.\"", "\"Bursa'DAN geldim, Konya'YA gidiyorum.\""],
          ens=["\"I came FROM İzmir, I'm going TO Bursa.\"", "\"I came FROM Konya, I'm going TO Ankara.\"", "\"I came FROM Bursa, I'm going TO Konya.\""], who=N,
          say=["Look for where they are going <b>TO</b> (<i>-e / -a</i>). Press <b>E</b> at that platform sign."]),
     ch(0, 0, N, "Kadir", "Buy a ticket from Kadir 🎫", "Kadir: \"<b>Nereye gidiyorsunuz?</b>\" <i>(Where are you going?)</i> You want to go to the sea, to Antalya.",
        [("Antalya'ya gidiyorum.", "I'm going to Antalya.", "<i>Güzel seçim!</i> Sea, sun, simit! 🌊", 1), ("Antalya'dan gidiyorum.", "I'm going from Antalya.", "FROM? But you're here! 🤔 To = <i>-ya</i>."),
         ("Antalya'da gidiyorum.", "I'm going in Antalya.", "<i>-da</i> = in/at. To = <i>-ya</i>!"), ("Antalya nerede?", "Where is Antalya?", "South! By the sea! Buy a ticket and see! 😄")])],
    ["<i>İyi yolculuklar!</i> Have a good trip! 🚌", "<i>-den/-dan</i> = from: <i>İzmir'den</i> · <i>-e/-a</i> = to: <i>Bursa'ya</i> · <i>-de/-da</i> = in/at"],
    [["otobüs", "bus", "🚌"], ["otogar", "bus station", "🚏"], ["bilet", "ticket", "🎫"]], 220)

# ---------------------------------------------------------------- Unit 9 · Neyi seviyorsun? (dating show: talk chain + word tiles)
N = "SUNUCU LALE 💘"
add(9, "lale", N, 85, 130, "female", 3, 9909, ["<i>Aşk havada!</i> Love is in the air! 💘", "<i>-meyi seviyorum</i> = I like ...ing"],
    "AŞK ŞOVU · THE LOVE SHOW", "Kim kimi sever? · Who likes whom?",
    ["<i>Hoş geldin!</i> 💘 I'm Lale, I host the street love show! Two singles need a match and YOU are the matchmaker.",
     "Ask each one what they like doing. Then tell me who fits with whom!"],
    [ch(-10, 8, "BEKAR BURAK 🕺", "Burak", "Ask single Burak 🕺", "Burak flexes: \"<b>Yemek yapmayı ve dans etmeyi seviyorum!</b>\" What does he like?",
        [("Cooking and dancing!", "", "<i>Evet!</i> And mirrors. He also likes mirrors. 🪞", 1), ("Eating and sleeping!", "", "That's everyone, canım. 😂"),
         ("Singing and running!", "", "Not even close! 🎤"), ("Cats and dogs!", "", "He's scared of cats, actually.")], npc=["male", 2, 1.0]),
     ch(10, 8, "BEKAR ZERRİN 💃", "Zerrin", "Ask single Zerrin 💃", "You ask her. Which is the right question?",
        [("Neler yapmayı seviyorsun?", "What do you like doing?", "\"<b>Dans etmeyi seviyorum! Ve yemeği... yemeyi.</b>\" 😋", 1), ("Neyi yapıyorsun?", "What are you doing?", "Standing here? 🤨"),
         ("Seviyor musun beni?", "Do you love me?", "We JUST met! 😳"), ("Dans ediyor musun?", "Are you dancing?", "Not yet! Ask what she LIKES.")], npc=["female", 1, 5.2]),
     word(["seviyorlar!", "Dans", "etmeyi", "ikisi de"], [3, 1, 2, 0], "Tell the audience on the tiles ✍", 0, 7,
          "They both like dancing!", "İkisi de dans etmeyi seviyorlar! (both · dance · -ing · they like)", "They both like dancing! 💃🕺 It's a match!", N,
          ["Now tell the audience: <b>They both like dancing!</b> Touch the tiles in order. <i>ikisi de</i> = both of them."])],
    ["<i>Bir çift doğdu!</i> A couple is born! 💘 You're a natural.", "<i>-meyi / -mayı seviyorum</i> = I like ...ing · <i>yapmayı, etmeyi</i> · <i>ikisi de</i> = both"],
    [["aşk", "love", "💘"], ["dans etmek", "to dance", "💃"], ["ikisi de", "both of them", "👫"]], 230)

# ---------------------------------------------------------------- Unit 10 · Kırmızı yanarsa... (traffic lamps, if)
N = "TRAFİK POLİSİ SİNAN 🚦"
add(10, "sinan", N, -10, -125, "male", 2, 1010, ["<i>Dikkat!</i> Careful! 🚦", "<i>Kırmızı yanarsa dur!</i> = If the red is on, stop!"],
    "BOZUK IŞIKLAR · BROKEN LIGHTS", "Trafik ışığı · The traffic light",
    ["<i>Merhaba!</i> 🚦 I'm Sinan, traffic police. A goblin kicked my traffic light and now it does whatever it wants!",
     "Help me test it. Turn the lamps on in the order I say. <b>-se/-sa</b> = if."],
    [pick("lamp", [[-4.5, 7, "🔴", "ff4d6d"], [-1.5, 8, "🟡", "ffd66b"], [1.5, 8, "🟢", "3dff9e"], [4.5, 7, "🚶", "ffffff"]], [0, 3, 1, 2], "Test the traffic light 🚦", 0, 7,
          clues=["Önce KIRMIZI yansın.", "Kırmızı yanarsa, yayalar geçer: şimdi YAYA ışığı!", "Sonra SARI yansın.", "En son YEŞİL. Yeşil yanarsa, arabalar geçer!"],
          ens=["First let the RED light up.", "If the red is on, people on foot cross: now the WALKING light!", "Then let the YELLOW light up.", "Last the GREEN. If the green is on, the cars go!"], who=N,
          say=["Press <b>E</b> under each lamp in the order on your quest line. A wrong one and they all go dark!"]),
     ch(0, 0, N, "Sinan", "Answer Sinan's quiz 🚦", "Sinan: \"<b>Kırmızı yanarsa ne yaparsın?</b>\" <i>(If the red is on, what do you do?)</i>",
        [("Kırmızı yanarsa dururum.", "If the red is on, I stop.", "<i>Aferin!</i> Here's your honorary badge. 🚔", 1), ("Kırmızı yanarsa koşarım.", "If the red is on, I run.", "ARE YOU CRAZY?! 😱"),
         ("Yeşil yanarsa dururum.", "If the green is on, I stop.", "Then everyone behind you honks. 📯😂"), ("Kırmızı yanıyor.", "The red is on.", "Yes, and THEN what do you do?")])],
    ["<i>Teşekkürler!</i> The street is safe again. 🚦", "<i>-se / -sa</i> = if: <i>yanarsa</i> = if it lights up · <i>dururum</i> = I stop · <i>yansın</i> = let it light up"],
    [["dur!", "stop!", "🛑"], ["ışık", "light", "🚦"], ["dikkat", "careful!", "⚠️"]], 240)

# ---------------------------------------------------------------- Unit 11 · Duydun mu? (drops from kekos, -miş)
N = "KAPICI FİKRET 🧹"
add(11, "fikret", N, -180, 150, "male", 5, 1111, ["<i>Duydun mu?</i> Did you hear? 🧹", "<i>-miş</i> = I heard that..."],
    "DEDİKODU · THE GOSSIP", "Kayıp dergi · The lost magazine",
    ["<i>Psst! Gel, gel!</i> 🧹 I'm Fikret, I sweep this street and I know EVERYTHING.",
     "But the kekos tore up my gossip magazine! <i>Dergimi yırtmışlar!</i> (I heard they tore my magazine!) Some drop a page. I need <b>5</b> pages."],
    [drop("sayfa", "📰", ["sayfa", "page"], 5, "keko", -10, 8, "Get the magazine pages back from the kekos 📰"),
     ch(0, 0, N, "Fikret", "Gossip with Fikret 🧹", "Fikret reads a page: \"Five Sips'in sahibi evleniyormuş!\" He whispers: \"<b>Ne diyor?</b>\" <i>(What does it say?)</i>",
        [("Apparently the owner of Five Sips is getting married!", "", "<i>Vay vay vay!</i> I must tell the whole street! 🧹💨", 1), ("The owner of Five Sips is getting divorced!", "", "Shh! Don't start rumours! 😱"),
         ("Five Sips is closing!", "", "NO! Where will I drink coffee?! ☕😭"), ("I'm getting married!", "", "YOU?! To who?! Tell me everything! 👀")])],
    ["<i>Sağ ol!</i> 🧹 And remember: you didn't hear it from me.", "<i>-miş / -mış</i> = I heard / apparently: <i>yırtmışlar</i> they tore (I heard) · <i>evleniyormuş</i> is getting married (they say)"],
    [["dedikodu", "gossip", "🗣"], ["dergi", "magazine", "📰"], ["evlenmek", "to get married", "💍"]], 250)

# ---------------------------------------------------------------- Unit 12 · Aradığınız kişi (doors, -dığı)
N = "KURYE BORA 📦"
add(12, "bora", N, -70, 225, "male", 1, 1212, ["<i>Paket geldi!</i> Package! 📦", "<i>aradığınız kişi</i> = the person you're looking for"],
    "YANLIŞ ADRES · WRONG ADDRESS", "Kimin kapısı? · Whose door?",
    ["<i>Alo, alo!</i> 📦 I'm Bora, courier. My phone app says one thing, the neighbours say another!",
     "Listen to the neighbours, then knock on the right door. <b>otuz</b> 30 · <b>kırk</b> 40 · <b>altmış</b> 60 · <b>yetmiş</b> 70 · <b>seksen</b> 80."],
    [doors([36, 44, 68, 87], [2, 0], "Find the right doors 🚪", 0, 8,
          ["Komşu: \"Aradığınız kişi ALTMIŞ SEKİZ numarada oturuyor.\"", "Komşu: \"Hayır, taşındı! Şimdi OTUZ ALTI numarada oturuyor.\""],
          ["Neighbour: \"The person you're looking for lives at number sixty-eight.\"", "Neighbour: \"No, she moved! Now she lives at number thirty-six.\""],
          "📦 Finally! <i>\"Paketim! Teşekkürler!\"</i>", N,
          ["Knock with <b>E</b>. <i>Aradığınız kişi</i> = the person (whom) you are looking for."]),
     ch(0, 0, N, "Bora", "Tell Bora 📦", "Bora: \"<b>Aradığım kişiyi buldun mu?</b>\" <i>(Did you find the person I was looking for?)</i>",
        [("Evet, aradığın kişiyi buldum!", "Yes, I found the person you were looking for!", "<i>Süpersin!</i> Five stars for you! ⭐📦", 1), ("Evet, aradığım kişiyi buldun.", "Yes, you found the person I was looking for.", "Did I? I'm confused now. 😵"),
         ("Hayır, kişi yok.", "No, there's no person.", "But you're holding the receipt! 🧾"), ("Kimi arıyorsun?", "Who are you looking for?", "The person! With the package! 😩")])],
    ["<i>Eyvallah!</i> 📦 Next time I'll ask the neighbours first.", "<i>-dığı / -dığım / -dığın</i> = (the one) that ...: <i>aradığınız kişi</i> = the person you're looking for · <i>oturmak</i> = to live (at)"],
    [["kişi", "person", "🧍"], ["paket", "package", "📦"], ["taşınmak", "to move house", "🚚"]], 260)

# ---------------------------------------------------------------- Unit 13 · Köpeğim kayboldu (hidden spots + talk, -iyordu)
N = "DİLEK HANIM 🐕"
add(13, "dilek", N, -110, 85, "female", 5, 1313, ["<i>Boncuk! Boncuk!</i> 🐕", "<i>koşuyordu</i> = was running"],
    "KAYIP KÖPEK · THE LOST DOG", "Boncuk nerede? · Where is Boncuk?",
    ["<i>Yardım edin!</i> Help! 🐕 My little white dog Boncuk ran away!",
     "A boy saw her. He told me what she <b>was doing</b>: <i>-iyordu</i>. Follow her trail!"],
    [ch(12, 10, "ÇOCUK MERT 👦", "Mert", "Ask the boy who saw her 👦", "Mert says: \"<b>Köpek parkta koşuyordu, sonra bir kediyi kovalıyordu!</b>\" What was she doing?",
        [("She was running in the park, then chasing a cat!", "", "<i>Evet!</i> The cat was FAST. 🐈💨", 1), ("She was sleeping in the park!", "", "Sleeping? With a cat chasing? No!"),
         ("She was eating a cat!", "", "EW. No! 😱"), ("She is running now!", "", "That's now. I asked what she WAS doing.")], npc=["male", 4, 3.6]),
     pick("hidden", [[-7, 5], [-2, 10], [4, 10], [8, 4]], [2, 0], "Follow Boncuk's trail 🔎", 0, 7,
          clues=["İz: \"Kedi BÜYÜK AĞACA tırmanıyordu...\" Ağacın yanına bak!", "İz: \"...Boncuk da SOLDAKİ çalının arkasında bekliyordu!\""],
          ens=["Trail: \"The cat was climbing the BIG TREE...\" Look by the tree!", "Trail: \"...and Boncuk was waiting behind the bush on the LEFT!\""],
          who=N, found="🐕 Boncuk! Hav hav!",
          say=["Walk round, press <b>E</b> where the trail says. <i>-iyordu</i> = was ...ing."]),
     dict(TALK, lab="Bring Boncuk home to Dilek Hanım 🐕")],
    ["<i>Boncuk'um! Canım benim!</i> 🐕💕 Thank you, thank you!", "<i>-iyordu</i> = was ...ing: <i>koşuyordu, kovalıyordu, bekliyordu</i> · <i>kaybolmak</i> = to get lost"],
    [["köpek", "dog", "🐕"], ["kaybolmak", "to get lost", "❓"], ["kovalamak", "to chase", "💨"]], 270)

# ---------------------------------------------------------------- Unit 14 · Saçımı kestirdim (barber: word tiles, causative)
N = "BERBER SALİH ✂"
add(14, "salih", N, 60, -150, "male", 3, 1414, ["<i>Sıradaki!</i> Next! ✂", "<i>kestirmek</i> = to have (hair) cut"],
    "BERBERDE · AT THE BARBER", "Yeni saç · New hair",
    ["<i>Hoş geldin!</i> ✂ I'm Salih. Your hair? <i>Güzel!</i> But my customer, he looks like a monster. 😬",
     "He wants to tell his wife about his new haircut, but he's too shy. Help him write the text message!"],
    [word(["kestirdim!", "Bugün", "berberde", "saçımı"], [1, 2, 3, 0], "Write his text message ✍", 0, 7,
          "Today I had my hair cut at the barber's!", "Bugün berberde saçımı kestirdim! (today · at the barber's · my hair · I had cut)",
          "Today I had my hair cut at the barber's! 💈", N,
          ["Write: <b>Today I had my hair cut at the barber's!</b> <i>kestirdim</i> = I HAD it cut (someone else cut it). Verb last!"]),
     ch(0, 0, N, "Salih", "Answer Salih ✂", "Salih looks at YOUR hair: \"<b>Saçını kestireyim mi?</b>\" <i>(Shall I give you a haircut?)</i> You love your braids!",
        [("Hayır, teşekkürler! Saçımı kestirmeyeceğim.", "No thanks! I won't have my hair cut.", "<i>Haklısın!</i> Those braids are art. 🎨", 1),
         ("Evet, saçını kes!", "Yes, cut your hair!", "MY hair? I'm already bald! 😂"), ("Saçımı kestim.", "I cut my hair (myself).", "With scissors? Alone? 😱"),
         ("Berber güldürdü.", "The barber made me laugh.", "Well, I AM funny. ✂😄")])],
    ["<i>Sıhhatler olsun!</i> (said after a haircut!) ✂", "<i>-dir / -t</i> = have it done: <i>kes</i> cut → <i>kestir</i> have it cut · <i>saç</i> = hair · <i>berber</i> = barber"],
    [["saç", "hair", "💇"], ["berber", "barber", "💈"], ["kestirmek", "to have (hair) cut", "✂"]], 280)

# ---------------------------------------------------------------- Unit 15 · Heykel çalındı! (drops from zombies, passive)
N = "MÜZE BEKÇİSİ NAZIM 🗿"
add(15, "nazim", N, -240, 60, "male", 4, 1515, ["<i>Müze kapalı!</i> The museum is closed! 🗿", "<i>çalındı</i> = it was stolen"],
    "KIRIK HEYKEL · THE BROKEN STATUE", "Parçalar · The pieces",
    ["<i>Felaket!</i> Disaster! 🗿 I'm Nazım, the museum guard. Our old statue <b>was broken</b>: <i>heykel kırıldı!</i>",
     "Zombies broke in and the pieces <b>were taken</b>: <i>parçalar alındı!</i> Some zombies carry a piece. Bring me <b>5</b>."],
    [drop("parca", "🧩", ["parça", "piece"], 5, "zombie", 10, -10, "Get the statue pieces back from the zombies 🧩"),
     ch(0, 0, N, "Nazım", "Write the museum's news sign 🗿", "Nazım: \"Tomorrow's sign must say: <i>The statue was found and repaired.</i>\" Which one?",
        [("Heykel bulundu ve tamir edildi.", "The statue was found and repaired.", "<i>Mükemmel!</i> Passive voice master! 🏛", 1), ("Heykel buldu ve tamir etti.", "The statue found and repaired.", "The statue did it ITSELF? 😂"),
         ("Heykeli buldum.", "I found the statue.", "True, but the sign should say it was found."), ("Heykel kırıldı.", "The statue was broken.", "That was YESTERDAY's news!")])],
    ["<i>Teşekkürler!</i> Our statue is a little glued, but it's back. 🗿", "<i>-il / -ın / -n</i> = passive: <i>kırıldı</i> was broken · <i>alındı</i> was taken · <i>bulundu</i> was found · <i>tamir edildi</i> was repaired"],
    [["heykel", "statue", "🗿"], ["parça", "piece", "🧩"], ["tamir etmek", "to repair", "🔧"]], 300)

# ---------------------------------------------------------------- Unit 16 · Keşke... (wish lanterns, -seydi)
N = "FALCI GÜLSÜM ☕"
add(16, "gulsum", N, 5, 185, "female", 2, 1616, ["<i>Fincanında bir yol görüyorum...</i> I see a road in your cup... ☕", "<i>keşke</i> = I wish / if only"],
    "DİLEK FENERLERİ · WISH LANTERNS", "Fal · The fortune",
    ["<i>Gel kızım, otur!</i> ☕ I'm Gülsüm, I read coffee cups. Your cup says... you have three wishes tonight!",
     "Light the wish lanterns in the order the cup says. <b>mor</b> = purple · <b>turuncu</b> = orange · <b>pembe</b> = pink · <b>beyaz</b> = white."],
    [pick("lamp", [[-6, 6, "🏮", "c08bff"], [-2, 9, "🏮", "ff9e4d"], [2, 9, "🏮", "ff7ad9"], [6, 6, "🏮", "ffffff"]], [2, 0, 1], "Light the wish lanterns 🏮", 0, 7,
          clue="Önce PEMBE, sonra MOR, en son TURUNCU fener.", en="First the pink, then the purple, last the orange lantern.", who=N,
          say=["<b>Önce pembe, sonra mor, en son turuncu.</b> Press <b>E</b> under each lantern. A wrong one and all wishes go dark!"]),
     ch(0, 0, N, "Gülsüm", "Make your wish ☕", "Gülsüm: \"Now say your wish, with <b>keşke</b>.\" You wish you had learned Turkish earlier!",
        [("Keşke Türkçeyi daha önce öğrenseydim!", "If only I had learned Turkish earlier!", "<i>Ama şimdi öğreniyorsun!</i> But you're learning now! ✨ The cup is happy.", 1),
         ("Keşke Türkçe öğreniyorum!", "I wish I'm learning Turkish!", "Grammar spirits are crying. 👻 <i>-seydim</i>!"), ("Türkçeyi öğrendim.", "I learned Turkish.", "Already? Then why the wish? 😏"),
         ("Keşke kahve içseydim.", "If only I had drunk coffee.", "You're holding a coffee RIGHT NOW. ☕😂")])],
    ["<i>Dileğin kabul olsun!</i> May your wish come true! ✨☕", "<i>keşke ... -seydim</i> = if only I had ...: <i>öğrenseydim</i> · <i>fal</i> = fortune · <i>dilek</i> = wish"],
    [["dilek", "wish", "🌠"], ["keşke", "if only / I wish", "🙏"], ["fal", "fortune", "☕"], ["mor", "purple", "🟣"]], 320)

# ---------------------------------------------------------------- write (same snap rules as unit_quests.py)
snap = json.load(open(SNAP)) if SNAP and os.path.exists(SNAP) else {}
def place(qid, path, pt):
    k = "%s/%s" % (qid, path)
    if k in snap: pt[0], pt[1] = snap[k][0], snap[k][1]
for G, QQ in Q:
    qid = QQ["id"]
    g = [G["x"], G["z"]]; place(qid, "giver", g); G["x"], G["z"] = g
    for i, st in enumerate(QQ["parts"][0]["steps"]):
        if "x" in st:
            if st["t"] == "choice" and "npc" not in st: st["x"], st["z"] = G["x"], G["z"]
            else:
                pt = [st["x"], st["z"]]; place(qid, "s%d" % i, pt); st["x"], st["z"] = round(pt[0], 1), round(pt[1], 1)
                if "npc" in st: st["npc"][0], st["npc"][1] = st["x"], st["z"]
        for k in ("spots", "pickups"):
            for j, s in enumerate(st.get(k, [])):
                pt = [s[0], s[1]]; place(qid, "s%d/%s%d" % (i, k, j), pt); s[0], s[1] = round(pt[0], 1), round(pt[1], 1)
        if "spawn" in st:
            sp = st["spawn"]; pt = [sp["x"], sp["z"]]; place(qid, "s%d/spawn" % i, pt); sp["x"], sp["z"] = round(pt[0], 1), round(pt[1], 1)
for G, _ in Q: G.pop("y", None)          # stand on the real ground (quests.gd: Shops.ground_y), the suburb streets are lower than 0.05
d = json.load(open(QJ))
gids = {G["id"] for G, _ in Q}; qids = {QQ["id"] for _, QQ in Q}
old = {g["id"] for g in d["QGIVERS"]} - gids
assert not (old & gids), old & gids
oq = [q["id"] for q in d["QUESTS"] if q["id"] not in qids]
assert not (set(oq) & qids)
d["QGIVERS"] = [g for g in d["QGIVERS"] if g["id"] not in gids] + [G for G, _ in Q]
d["QUESTS"] = [q for q in d["QUESTS"] if q["id"] not in qids] + [QQ for _, QQ in Q]
json.dump(d, open(QJ, "w"), ensure_ascii=False, indent=1)
print("wrote %d second unit quests: %s" % (len(Q), " ".join(sorted(qids))))
