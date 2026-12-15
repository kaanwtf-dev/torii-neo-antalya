# 10.4 GÖREV: a real puzzle step (missions.gd "pick", the side quests' lamps/signs/boxes/word tiles/doors) inside the
# thin main missions, each in that mission's unit's Turkish. Writes godot/assets/missions/missions.json in place.
# Run again = replaced, not doubled (the steps carry "pz": true). Mission ORDER never changes; only `mid` is saved,
# so a save made mid-mission starts that mission from its first step, as before.
# Points are relative to the step's centre; snap.json (the game's --cfplay=spots SNAP line) can move any of them:
# {"m_<mission>/s<i>[/spots<j>]": [x, z]}.
import json, os, sys
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
MJ = os.path.join(ROOT, "godot/assets/missions/missions.json")
SNAP = sys.argv[1] if len(sys.argv) > 1 else None

def pz(cx, cz, look, spots, order, lab, who, say, **kw):
    st = {"t": "pick", "pz": True, "x": cx, "z": cz, "look": look, "lab": lab, "who": who, "say": say,
          "spots": [[round(cx + s[0], 1), round(cz + s[1], 1)] + list(s[2:]) for s in spots], "order": order}
    st.update(kw)
    return st

# (mission id, insert before the step with this index in the ORIGINAL list, the step)
P = [
 ("simit", 1, pz(-100, 31, "word", [[-4.5, 0, "taze"], [-1.5, 1.6, "Bu"], [1.5, 1.6, "mi?"], [4.5, 0, "simit"]], [1, 3, 0, 2],
    "Ask the simit man, Turkish style ✍", "SİMİTÇİ 🥯",
    ["<i>Acıktın mı?</i> (Hungry?) 🥯 I only sell to people who ask nicely, in Turkish!",
     "Ask me: <b>Is this simit fresh?</b> The word tiles are all mixed up. Touch them in Turkish order with <b>E</b>. Little tip: the question word <i>mi?</i> always comes LAST."],
    clue="Is this simit fresh?", en="Bu simit taze mi? (this · simit · fresh · ?)", mean="Is this simit fresh? 🥯 <i>Taze mi? Tabii taze!</i> (Fresh? Of course!)")),
 ("doner", 1, pz(60, 57, "sign", [[-4.5, 0, "🥙 DÖNER"], [-1.5, 1.6, "🥛 AYRAN"], [1.5, 1.6, "🍟 PATATES"], [4.5, 0, "🥗 SALATA"]], [0, 2, 1],
    "Order at the menu boards 🥙", "DÖNERCİ 🥙",
    ["<i>Hoş geldiniz!</i> 🥙 Order at the boards. And say it in Turkish or no sauce for you. 😤"],
    clues=["Bir döner, lütfen.", "Patates de istiyorum.", "Bir de ayran! Salata istemiyorum."],
    ens=["One döner, please.", "I want fries too.", "And an ayran! I don't want a salad."])),
 ("totes", 2, pz(-100, 32, "word", [[-4.5, 0, "açar"], [-1.5, 1.6, "lütfen?"], [1.5, 1.6, "Kapıyı"], [4.5, 0, "mısınız,"]], [2, 0, 3, 1],
    "Ask them to open the door ✍", "GÜVENLİK 🧍",
    ["5 AM. The door is still shut. 😴 The guard only opens for a polite question.",
     "Ask him: <b>Would you open the door, please?</b> Turkish puts the verb near the end, and <i>-ar mısınız?</i> = would you...?"],
    clue="Would you open the door, please?", en="Kapıyı açar mısınız, lütfen? (the door · open · would you · please)",
    mean="Would you open the door, please? 🚪 <i>Tabii, buyurun!</i> (Of course, go ahead!)")),
 ("anne", 2, pz(-46, -156, "door", [[-6, -2, "12"], [-2, -3.5, "24"], [2, -3.5, "42"], [6, -2, "48"]], [0, 2],
    "Find the right doors 🚪", "ANNE 👩",
    ["Mom texts you: <i>\"Önce komşudan tepsimi al, sonra bize gel!\"</i> (First get my tray from the neighbour, then come to us!) 📱",
     "<i>-den</i> = from · <i>-e / -ye</i> = to. The house numbers are in Turkish. Knock with <b>E</b>."],
    clues=["Önce komşuya: ON İKİ numaraya git.", "Sonra eve: KIRK İKİ numaraya gel!"],
    ens=["First to the neighbour: go to number twelve.", "Then home: come to number forty-two!"],
    found="Mom opens: <i>\"Hoş geldin kızım! Tepsi de geldi!\"</i> (Welcome, my girl! The tray came too!) 👩")),
 ("bday", 7, pz(-20, 67, "word", [[-4.5, 0, "kutlu"], [-1.5, 1.6, "Doğum"], [1.5, 1.6, "olsun!"], [4.5, 0, "günün"]], [1, 3, 0, 2],
    "Write his birthday card ✍🎂", "🎂 KART",
    ["The card is empty! 😱 Write <b>Happy birthday!</b> on it in Turkish. Touch the word tiles in order with <b>E</b>.",
     "Word for word Turkish says: <i>birth · your day · happy · may it be!</i>"],
    clue="Happy birthday!", en="Doğum günün kutlu olsun! (birth · your day · happy · may it be)",
    mean="Happy birthday! 🎂 He's going to cry. Happy tears.")),
 # ---- 10.7 BULMACA: ten more (skipped: the flights cam/az/liv/kismet and the gods)
 ("avo", 2, pz(60, -57, "word", [[-4.5, 0, "mı?"], [-1.5, 1.6, "Avokado"], [1.5, 1.6, "yok"], [4.5, 0, "var"]], [1, 3, 0],
    "Ask for avocados, Turkish style ✍🥑", "REYON GÖREVLİSİ 🛒",
    ["The avocado shelf is EMPTY. 😱 Ask the clerk: <b>Is there any avocado?</b> Touch the word tiles in Turkish order with <b>E</b>.",
     "Unit 1 magic: <i>var</i> = there is, <i>yok</i> = there isn't, and <i>mı?</i> makes it a question. It always goes LAST. One tile is a trap!"],
    clue="Is there any avocado?", en="Avokado var mı? (avocado · there is · ?)", mean="Is there any avocado? 🥑 <i>Var, var! Üç tane kaldı.</i> (Yes there is! Three left.)")),
 ("pena", 2, pz(20, 62, "box", [[-4.5, 0, "🎸 GİTAR"], [-1.5, 1.6, "🥁 DAVUL"], [1.5, 1.6, "🎹 PİYANO"], [4.5, 0, "🎻 KEMAN"]], [3, 2],
    "Find the pick in the right box 📦🎸", "MELODİ MÜZİK 🎸",
    ["The roadies threw EVERYTHING into the boxes! 📦 Read what the owner says and look in the right box with <b>E</b>.",
     "<i>-iyor</i> = is ...ing: <i>duruyor</i> (is sitting), <i>bekliyor</i> (is waiting). <i>-da / -de</i> = in."],
    clues=["Sahibi: \"Teller keman kutusunda duruyor.\" 🎻", "\"Pena da piyano kutusunda bekliyor!\" 🎹"],
    ens=["The owner: \"The strings are sitting in the violin box.\"", "\"And the pick is waiting in the piano box!\""],
    found="<i>Pena burada!</i> (The pick is here!) 🎸")),
 ("park", 1, pz(20, -64, "sign", [[-4.5, 0, "⛲ ÇEŞME"], [-1.5, 1.6, "🌳 AĞAÇ"], [1.5, 1.6, "🪑 BANK"], [4.5, 0, "🌸 ÇİÇEKLER"]], [0, 2],
    "Follow Bandit around the park 🐶", "BANDİT 🐶",
    ["Bandit took off! 🐶💨 Read where he's going and choose the right sign with <b>E</b>.",
     "<i>-e / -ye</i> = to (<i>çeşme<b>ye</b></i>), <i>altında</i> = under. <i>-iyor</i> = is ...ing."],
    clues=["Bandit çeşmeye koşuyor! 🐶", "Şimdi topu bankın altında arıyor. 🎾"],
    ens=["Bandit is running to the fountain!", "Now he's looking for the ball under the bench."])),
 ("cruze", 1, pz(-31, 15, "lamp", [[-4.5, 0, "💧 SU"], [-1.5, 1.6, "🫧 KÖPÜK"], [1.5, 1.6, "🧹 FIRÇA"], [4.5, 0, "🌬 HAVA"]], [0, 1, 2],
    "Start the car wash machine 🚿", "OTO YIKAMA 🚗",
    ["The car wash has four buttons, and Kaan texts you how to use them. 📱 Light them in the right order with <b>E</b>.",
     "<i>-dı / -di</i> = past: <i>yaptım</i> = I did. One wrong button and the machine starts over!"],
    clue="Kaan: \"Geçen sefer yanlış yaptım! Önce SU, sonra KÖPÜK, en son FIRÇA.\"",
    en="Kaan: \"Last time I did it wrong! First WATER, then FOAM, last the BRUSH.\"")),
 ("plaj", 2, pz(120, 11, "sign", [[-4.5, 0, "🔴 KIRMIZI"], [-1.5, 1.6, "🔵 MAVİ"], [1.5, 1.6, "🟡 SARI"], [4.5, 0, "🟢 YEŞİL"]], [2, 1],
    "Pick the right umbrellas ⛱", "BARMEN DENİZ 🍹",
    ["Deniz has a plan for your beach day. ☀ Read it and choose the right umbrellas with <b>E</b>.",
     "<i>-ecek / -acak</i> = will: <i>koyacaksın</i> = you'll put, <i>içeceksin</i> = you'll drink."],
    clues=["Önce havlunu sarı şemsiyenin altına koyacaksın. 🏖", "Sonra mavi şemsiyenin altında kokteylini içeceksin! 🍹"],
    ens=["First you'll put your towel under the yellow umbrella.", "Then you'll drink your cocktail under the blue umbrella!"])),
 ("karen", 1, pz(-100, -96, "sign", [[-4.5, 0, "🛗 3"], [-1.5, 1.6, "🛗 12"], [1.5, 1.6, "🛗 13"], [4.5, 0, "🛗 30"]], [0, 2],
    "Take the elevator to the right floors 🛗", "RESEPSİYON 🏢",
    ["Hellspace Wealth. The elevator has four buttons and the receptionist is smiling WAY too much. 😬 Choose the floors with <b>E</b>.",
     "Unit 12: <i>aradığınız kişi</i> = the person you are looking for. <i>-üncü / -ıncı</i> makes ordinals: <i>üç</i> → <i>üçüncü</i> (third)."],
    clues=["Resepsiyon: \"Önce kartınızı ÜÇÜNCÜ katta alın.\"", "\"Aradığınız kişi ON ÜÇÜNCÜ katta. İyi şanslar...\" 😈"],
    ens=["Reception: \"First get your badge on the THIRD floor.\"", "\"The person you're looking for is on the THIRTEENTH floor. Good luck...\""])),
 ("bazaar", 2, pz(-140, 52, "sign", [[-4.5, 0, "🧶 HALILAR"], [-1.5, 1.6, "🌶 BAHARATLAR"], [1.5, 1.6, "🫖 ÇAYLAR"], [4.5, 0, "🧿 BONCUKLAR"]], [1, 0],
    "Kaan's shopping list 📱🧿", "📱 KAAN",
    ["Kaan texts you a shopping list. 📱 Find the right stalls with <b>E</b>.",
     "Unit 13: <i>istediği</i> = (that) he wants, <i>sattığı</i> = (that) he sells. The person comes first with <i>-ın</i>: <i>Kaan'ın istediği</i>."],
    clues=["Kaan'ın istediği baharatları bul. 🌶", "Sonra Ahmet'in sattığı halılara bak. 🧶"],
    ens=["Find the spices Kaan wants.", "Then look at the carpets Ahmet sells."])),
 ("marina", 2, pz(-182, 94, "sign", [[-4.5, 0, "⚓ 4"], [-1.5, 1.6, "⚓ 14"], [1.5, 1.6, "⚓ 40"], [4.5, 0, "⚓ 44"]], [1, 2],
    "Find Kaan's boat ⛵", "KAPTAN ⚓",
    ["Kaan booked you a sunset boat! ⛵ But this marina is huge. Find the right piers with <b>E</b>.",
     "<i>söylediği</i> = (that) he said, <i>ayırttığı</i> = (that) he booked. <i>on dört</i> = 14, <i>kırk</i> = 40."],
    clues=["Önce kaptanın söylediği iskele: ON DÖRT. ⚓", "Sonra Kaan'ın ayırttığı tekne: KIRK numarada! ⛵"],
    ens=["First the pier the captain told you: FOURTEEN.", "Then the boat Kaan booked: at number FORTY!"])),
 ("arena", 1, pz(-180, -20, "word", [[-4.5, 0, "bekletiyor!"], [-1.5, 1.6, "Hakem"], [1.5, 1.6, "bekliyor"], [4.5, 0, "beni"]], [1, 3, 0],
    "Yell at the announcer ✍📢", "SUNUCU 🎤",
    ["The tournament should have started ages ago and the crowd is booing. 😤 Yell: <b>The referee is making me wait!</b> Touch the word tiles in Turkish order with <b>E</b>.",
     "Unit 14: <i>-t / -dır</i> turns a verb into 'make someone do it': <i>bekle</i> (wait) → <i>beklet</i> (make wait). One tile is a trap!"],
    clue="The referee is making me wait!", en="Hakem beni bekletiyor! (the referee · me · is making wait)",
    mean="The referee is making me wait! 😤 <i>bekle</i> = wait → <i>beklet</i> = make someone wait.")),
 ("djset", 1, pz(101, -20, "lamp", [[-4.5, 0, "🔊 BAS"], [-1.5, 1.6, "💡 IŞIKLAR"], [1.5, 1.6, "🌫 DUMAN"], [4.5, 0, "🎤 MİKROFON"]], [0, 1, 2],
    "Switch the club on 🎛", "SES TEKNİSYENİ 🎛",
    ["The decks are dead and the sound tech is panicking! 🎛 Switch the machines on in the right order with <b>E</b>.",
     "Unit 14: <i>çalış</i> = work → <i>çalıştır</i> = make it work, switch it on. One wrong switch and they all go dark!"],
    clue="Teknisyen: \"Önce bası, sonra ışıkları, en son dumanı çalıştır!\"",
    en="The tech: \"Switch on the bass first, then the lights, the smoke last!\"")),
]

snap = json.load(open(SNAP)) if SNAP and os.path.exists(SNAP) else {}
d = json.load(open(MJ))
byid = {m["id"]: m for m in d["missions"]}
for mm in d["missions"]: mm["steps"] = [s for s in mm["steps"] if not s.get("pz")]
for mid, at, st in sorted(P, key=lambda p: -p[1]):
    st = json.loads(json.dumps(st)); mm = byid[mid]
    i = at
    k = "m_%s/s%d" % (mid, i)
    if k in snap: st["x"], st["z"] = snap[k]
    for j, s in enumerate(st["spots"]):
        if "%s/spots%d" % (k, j) in snap: s[0], s[1] = snap["%s/spots%d" % (k, j)]
    mm["steps"].insert(i, st)
json.dump(d, open(MJ, "w"), ensure_ascii=False, indent=1)
print("wrote %d mission puzzles" % len(P))
