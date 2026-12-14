# 10.0 TEKRAR: the 16 textbook-unit side quests (one per unit of Teach Yourself Turkish), added to
# godot/assets/side/quests.json (QGIVERS + QUESTS, ids start with "u"). Run again = replaced, not doubled.
# Points are written relative to each giver; snap.json (from the game's --cfplay=spots check) can move any point
# onto open ground: {"<quest>/<path>": [x, z]}.
import json, os, sys
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
QJ = os.path.join(ROOT, "godot/assets/side/quests.json")
SNAP = sys.argv[1] if len(sys.argv) > 1 else None

def ch(dx, dz, who, short, lab, q, opts, npc=None, hint=None):
    st = {"t": "choice", "x": dx, "z": dz, "who": who, "whoShort": short, "lab": lab, "q": q,
          "opts": [dict({"t": o[0], "en": o[1], "r": o[2]}, **({"ok": True} if len(o) > 3 and o[3] else {})) for o in opts]}
    if npc: st["npc"] = [dx, dz, npc[2], npc[0], npc[1]]      # quests.gd _guest: [x, z, yaw, kind, img]
    if hint: st["hint"] = hint
    return st

def drop(item, emo, word, n, mob, dx, dz, lab, p=.4, pity=2, waves=3):
    return {"t": "drop", "item": item, "emo": emo, "word": word, "n": n, "p": p, "pity": pity,
            "spawn": {"mob": mob, "n": waves, "x": dx, "z": dz, "r": 6}, "x": dx, "z": dz, "lab": lab}

def pick(look, spots, order, lab, dx, dz, clue=None, en=None, clues=None, ens=None, say=None, who=None, found=None):
    st = {"t": "pick", "look": look, "spots": spots, "order": order, "lab": lab, "x": dx, "z": dz}
    for k, v in (("clue", clue), ("en", en), ("clues", clues), ("ens", ens), ("say", say), ("who", who), ("found", found)):
        if v is not None: st[k] = v
    return st

def coll(item, pts, lab): return {"t": "collect", "item": item, "n": len(pts), "pickups": pts, "lab": lab}

Q = []  # (giver, quest)
def add(u, gid, name, x, z, kind, img, look, chat, title, part, intro, steps, outro, teach, lira, xp=None):
    G = {"id": gid, "name": name, "x": x, "z": z, "y": 0.05, "npc": {"kind": kind, "img": img, "ry": 0.0, "look": look}, "chat": chat}
    P = {"n": part, "rl": max(1, u // 2), "xp": xp or 150 + u * 15, "who": name, "intro": intro, "steps": [], "outro": outro,
         "reward": {"lira": lira, "teach": teach}}
    for st in steps:                                       # relative to the giver -> absolute
        st = json.loads(json.dumps(st))
        if "x" in st: st["x"] = round(x + st["x"], 1); st["z"] = round(z + st["z"], 1)
        if "npc" in st: st["npc"][0] = st["x"]; st["npc"][1] = st["z"]
        for k in ("spots", "pickups"):
            for s in st.get(k, []): s[0] = round(x + s[0], 1); s[1] = round(z + s[1], 1)
        if "spawn" in st: st["spawn"]["x"] = round(x + st["spawn"]["x"], 1); st["spawn"]["z"] = round(z + st["spawn"]["z"], 1)
        P["steps"].append(st)
    Q.append((G, {"id": "u%02d_%s" % (u, gid), "giver": gid, "u": u, "t": title, "parts": [P]}))

TALK = {"t": "talk", "lab": "Go back and tell them 💬"}

# ---------------------------------------------------------------- Unit 1 · ekmek var mı? (talk + deliver)
H = "FIRINCI HASAN 🍞"
add(1, "hasan", H, -146, 46, "male", 2, 611, ["<i>Taze ekmek var!</i> There is fresh bread! 🍞", "<i>Ekmek var mı?</i> = Is there any bread?"],
    "FIRINDA EKMEK YOK · NO BREAD AT THE BAKERY", "Un var mı? · Is there any flour?",
    ["<i>Merhaba!</i> I am Hasan, the baker. 🍞 Big problem today: <b>un yok</b>. There is no flour!",
     "In Turkish, <b>var</b> = there is, <b>yok</b> = there isn't. <i>Ekmek var mı?</i> = Is there any bread?"],
    [ch(0, 0, H, "Hasan", "Help Hasan with a customer 🍞", "A customer asks: \"<b>Ekmek var mı?</b>\" <i>(Is there any bread?)</i> The shelves are empty. What does Hasan say?",
        [("Maalesef, ekmek yok.", "Sorry, there is no bread.", "Evet! Doğru. <i>Ekmek yok</i> = there's no bread. 😔", 1),
         ("Evet, çok ekmek var!", "Yes, there is lots of bread!", "Where? Show me! 😅"),
         ("Ekmek mi? Ben ekmeğim.", "Bread? I am bread.", "You are not bread, canım. 😂"),
         ("Su var mı?", "Is there any water?", "That's a question, not an answer!")]),
     ch(24, -18, "BAKKAL SEDA 🛒", "Seda", "Ask the grocer for flour 🛒", "Seda the grocer smiles. \"<b>Buyurun?</b>\" <i>(Yes, please?)</i> Ask her if she has flour (<b>un</b>).",
        [("Un var mı?", "Is there any flour?", "<i>Var, var!</i> Here, a big bag. 🛍", 1), ("Un yok mu?", "Isn't there flour?", "Hmm, that sounds sad. Ask it plainly!"),
         ("Unum var.", "I have flour.", "Then why are you here? 😄"), ("Ekmek var.", "There is bread.", "Good for you! But you need flour.")],
        npc=["female", 3, 3.1]),
     coll("un", [[26, -20]], "Pick up the bag of flour (un) 🛍"),
     dict(TALK, lab="Take the flour to Hasan 🍞")],
    ["<i>Un var! Ekmek var!</i> Thank you! 🍞 Tomorrow you get the first loaf.", "<i>var</i> = there is · <i>yok</i> = there isn't · <i>un</i> = flour · <i>... var mı?</i> = is there any ...?"],
    ["ekmek", ["un", "flour", "🌾"], ["var", "there is", "✅"], ["yok", "there isn't", "❌"]], 140)

# ---------------------------------------------------------------- Unit 2 · İngiliz misiniz? (sign puzzle)
E = "PASAPORT MEMURU ELİF 🛂"
add(2, "elif", E, -88, 158, "female", 4, 233, ["<i>Pasaportunuz, lütfen.</i> Your passport, please. 🛂", "<i>Nerelisiniz?</i> = Where are you from?"],
    "YOLCULAR · THE PASSENGERS", "Hangi kapı? · Which gate?",
    ["<i>İyi günler!</i> I'm Elif, passport control. 🛂 Four passengers are lost and only speak Turkish to me!",
     "Each passenger tells me where they are from. You take them to the right gate: <b>Amerikalı</b> = American, <b>İngiliz</b> = English, <b>Alman</b> = German, <b>Türk</b> = Turkish."],
    [pick("sign", [[-6, -4, "🗽 NEW YORK"], [-2, -7, "💂 LONDON"], [2, -7, "🥨 BERLIN"], [6, -4, "🕌 İSTANBUL"]], [0, 3, 1, 2],
          "Match each passenger to a gate 🪧", 0, -6,
          clues=["\"Ben Amerikalıyım.\"", "\"Ben Türküm.\"", "\"Ben İngilizim.\"", "\"Ben Almanım.\""],
          ens=["I am American.", "I am Turkish.", "I am English.", "I am German."], who=E,
          say=["Here is the first one. Read what they say on your quest line, then press <b>E</b> at the right gate sign."]),
     ch(0, 0, E, "Elif", "Answer Elif 🛂", "Elif winks: \"Last one. <b>Siz İngiliz misiniz?</b>\" <i>(Are you English?)</i> You are American.",
        [("Hayır, İngiliz değilim. Amerikalıyım.", "No, I'm not English. I'm American.", "<i>Hoş geldiniz!</i> Welcome! 🛂", 1),
         ("Evet, İngiliz değilim.", "Yes, I'm not English.", "Yes or no? 😵"), ("Hayır, Amerika değilim.", "No, I am not America.", "Nobody is a whole country, canım."),
         ("İngiliz misiniz?", "Are you English?", "I asked you first! 😄")])],
    ["<i>Harikasınız!</i> (You are great!) Four happy passengers. ✈️", "<i>-(y)ım</i> = I am: <i>Amerikalıyım, Türküm</i> · <i>değilim</i> = I am not · <i>misiniz?</i> = are you?"],
    [["yolcu", "passenger", "🧳"], ["Amerikalı", "American", "🗽"], ["İngiliz", "English", "💂"], ["değilim", "I am not", "🙅"]], 160)

# ---------------------------------------------------------------- Unit 3 · daha koymayın, lütfen! (drops)
O = "ÇAYCI OSMAN 🫖"
add(3, "osman", O, 26, 108, "male", 1, 145, ["<i>Çay ister misin?</i> Would you like tea? 🫖", "<i>Daha koymayın, lütfen!</i> = No more, please!"],
    "KAYIP BARDAKLAR · THE LOST GLASSES", "Çay bardakları · Tea glasses",
    ["<i>Eyvah!</i> (Oh no!) 🫖 Little imps ran off with my <b>bardaklar</b>, my tea glasses!",
     "Every imp you beat <i>might</i> drop one. Bring me <b>5 bardak</b> and the first glass of tea is yours."],
    [drop("bardak", "🍵", ["bardak", "glass"], 5, "imp", 10, 8, "Get the tea glasses back from the imps 🍵"),
     ch(0, 0, O, "Osman", "Drink tea with Osman 🫖", "Osman fills your glass a fourth time. \"<b>Bir bardak daha?</b>\" <i>(One more glass?)</i> You are full!",
        [("Daha koymayın, lütfen!", "No more, please!", "Peki, peki! <i>(OK, OK!)</i> 😄 Polite AND full.", 1),
         ("Daha koyun, lütfen!", "More, please!", "A fifth one! You are a real çay person. But you said you were full..."),
         ("Bardak yok.", "There is no glass.", "There are five! You brought them! 😂"), ("Şeker koymayın.", "Don't put sugar.", "I asked about MORE tea, not sugar.")])],
    ["<i>Afiyet olsun!</i> 🫖 Now the whole street drinks tea again.", "<i>bardak</i> = glass · <i>daha</i> = more · <i>koymayın</i> = don't put · <i>-lar/-ler</i> = more than one: <i>bardaklar</i>"],
    ["çay", ["bardak", "glass", "🍵"], ["daha", "more", "➕"]], 170)

# ---------------------------------------------------------------- Unit 4 · şaka yapıyorsunuz! (lamp puzzle)
K = "LAMBACI KEMAL 💡"
add(4, "kemal", K, -70, 30, "male", 3, 377, ["<i>Işık güzel, değil mi?</i> The light is nice, isn't it? 💡", "<i>Şaka yapıyorsunuz!</i> = You're joking!"],
    "PARKIN IŞIKLARI · THE PARK LIGHTS", "Renkli lambalar · Coloured lamps",
    ["<i>Selam!</i> I'm Kemal. I look after the park lamps. 💡 Tonight they must light up in the right order of colours.",
     "<b>kırmızı</b> = red · <b>sarı</b> = yellow · <b>mavi</b> = blue · <b>yeşil</b> = green."],
    [pick("lamp", [[-6, 6, "💡", "ff4d6d"], [-2, 9, "💡", "ffd66b"], [2, 9, "💡", "4da6ff"], [6, 6, "💡", "3dff9e"]], [1, 0, 3, 2],
          "Light the lamps in the right order 💡", 0, 7,
          clue="Önce SARI, sonra KIRMIZI, sonra YEŞİL, en son MAVİ.", en="First yellow, then red, then green, last blue.",
          say=["Light them like this: <b>Önce sarı, sonra kırmızı, sonra yeşil, en son mavi.</b> Press <b>E</b> at each lamp."], who=K),
     ch(0, 0, K, "Kemal", "Talk to Kemal 💡", "Kemal says with a straight face: \"Bravo! Now do it again, a hundred times.\" You think he is joking. <b>What do you say?</b>",
        [("Şaka yapıyorsunuz!", "You're joking!", "Hahaha! <i>Evet, şaka.</i> (Yes, a joke.) 😄", 1), ("Şaka yapıyorum!", "I'm joking!", "No, I'M joking! 😄"),
         ("Lamba yapıyorsunuz!", "You're making lamps!", "I only light them..."), ("Saat kaç?", "What time is it?", "Time to stop joking? 😂")])],
    ["<i>Çok güzel!</i> Look at the park now! 💡", "<i>önce</i> = first · <i>sonra</i> = then · <i>en son</i> = last · <i>-iyor</i> = is ...ing: <i>yapıyorsunuz</i>"],
    ["mavi", ["kırmızı", "red", "🔴"], ["sarı", "yellow", "🟡"], ["yeşil", "green", "🟢"], ["şaka", "joke", "😜"]], 180)

# ---------------------------------------------------------------- Unit 5 · çok beklediniz mi? (drops, kekos)
B = "BİSİKLETÇİ BARIŞ 🚲"
add(5, "baris", B, -72, -200, "male", 0, 512, ["<i>Bisikletin nasıl?</i> How is your bike? 🚲", "<i>Çok beklediniz mi?</i> = Have you been waiting long?"],
    "ÇALINAN ZİNCİRLER · THE STOLEN CHAINS", "Zincirler · The chains",
    ["<i>Ah, geldiniz! Çok beklediniz mi?</i> (Oh, you came! Have you been waiting long?) 🚲",
     "Last night some <b>kekos</b> took my bike chains. <i>Zincirleri çaldılar!</i> (They stole the chains!) Not every keko carries one. Bring back <b>6 zincir</b>."],
    [drop("zincir", "⛓", ["zincir", "chain"], 6, "keko", -10, -6, "Get the 6 bike chains back from the kekos ⛓", p=.35, pity=2),
     ch(0, 0, B, "Barış", "Bring Barış his chains 🚲", "Barış was out. He comes back running: \"<b>Çok beklediniz mi?</b>\" You only waited a minute.",
        [("Hayır, çok beklemedim.", "No, I didn't wait long.", "<i>Oh, iyi!</i> (Oh, good!) 🚲", 1), ("Evet, çok beklemedim.", "Yes, I didn't wait long.", "Evet or hayır, pick one! 😄"),
         ("Hayır, çok bekledik.", "No, we waited a lot.", "That's a long 'no'..."), ("Zincirleri çaldım.", "I stole the chains.", "WHAT?! 😱 ...oh, you mean you got them back. Say it again!")])],
    ["<i>Sağ ol!</i> Every bike in K Caddesi rolls again. 🚲", "<i>-di</i> = past: <i>çaldılar</i> = they stole · <i>bekledin</i> = you waited · <i>beklemedim</i> = I didn't wait"],
    ["bisiklet", ["zincir", "chain", "⛓"], ["beklemek", "to wait", "⏳"]], 190)

# ---------------------------------------------------------------- Unit 6 · yarın erken kalkacağım (hidden things from directions)
S = "UYKUCU SELİN 😴"
add(6, "selin", S, 14, 262, "female", 2, 802, ["<i>Yarın erken kalkacağım...</i> I'll get up early tomorrow... maybe. 😴", "<i>Çalar saat</i> = alarm clock"],
    "KAYIP ÇALAR SAAT · THE LOST ALARM CLOCK", "Anahtar ve saat · The key and the clock",
    ["<i>Günaydın...</i> 😴 I'm Selin. Tomorrow I <b>will</b> get up early. <i>Yarın erken kalkacağım!</i>",
     "But I lost my key and my alarm clock in the garden. I remember where... in Turkish. Look at the pictures on the boxes."],
    [pick("box", [[-7, 5, "🌳"], [-2, 9, "🚗"], [4, 9, "🏠"], [8, 4, "🚲"]], [1, 2], "Find the key, then the clock 🔎", 0, 7,
          clues=["Anahtarım ARABANIN yanındaki kutuda.", "Saatim EVİN yanındaki kutuda."],
          ens=["My key is in the box next to the CAR.", "My clock is in the box next to the HOUSE."], who=S, found="🗝 ⏰",
          say=["The key first: <b>Anahtarım arabanın yanındaki kutuda.</b> Then the clock. Press <b>E</b> at a box to look in it."]),
     ch(0, 0, S, "Selin", "Give Selin her clock ⏰", "\"<b>Yarın kaçta kalkacaksın?</b>\" <i>(What time will you get up tomorrow?)</i> Selin wants to copy you.",
        [("Yarın erken kalkacağım, saat yedide.", "I'll get up early tomorrow, at seven.", "<i>Ben de!</i> (Me too!) ...maybe. 😴⏰", 1),
         ("Dün erken kalktım.", "I got up early yesterday.", "That was yesterday! I asked about tomorrow."),
         ("Yarın erken kalkıyorsun.", "You're getting up early tomorrow.", "Me? I asked about YOU. 😄"), ("Saat yok.", "There's no clock.", "There is! You found it!")])],
    ["<i>Teşekkürler!</i> Tomorrow at seven... <i>inşallah</i>. 😴", "<i>-ecek/-acak</i> = will: <i>kalkacağım</i> = I will get up · <i>yanında</i> = next to · <i>kutu</i> = box"],
    ["yarın", "erken", "anahtar", "araba", "ev", ["kutu", "box", "📦"]], 200)

# ---------------------------------------------------------------- Unit 7 · yardım eder misiniz? (talk + deliver)
R = "RIFAT AMCA 👴"
add(7, "rifat", R, 48, -112, "male", 5, 77, ["<i>Gençler çok yardımsever.</i> Young people are so helpful. 👴", "<i>Yardım eder misiniz?</i> = Would you help me?"],
    "AĞIR ÇANTALAR · HEAVY BAGS", "Kızıma götür · Take it to my daughter",
    ["<i>Kızım, bakar mısın?</i> (Excuse me, dear?) 👴 My back hurts and my bags are heavy.", "My daughter Gül lives down the road. <i>Yardım eder misiniz?</i> (Would you help me?)"],
    [ch(0, 0, R, "Rıfat Amca", "Answer Rıfat Amca 👴", "\"<b>Yardım eder misiniz?</b>\" <i>(Would you help me?)</i>",
        [("Tabii, yardım ederim!", "Of course, I'll help!", "<i>Allah razı olsun!</i> (Bless you!) 👴", 1), ("Hayır, yardım etmem.", "No, I won't help.", "Oh... 😢 Please think again."),
         ("Yardım eder misiniz?", "Would you help me?", "I asked YOU, kızım! 😄"), ("Çantam yok.", "I don't have a bag.", "I have two. That's the problem.")]),
     coll("canta", [[2, 3], [-2, 3]], "Pick up his two bags 👜"),
     ch(30, 14, "GÜL ABLA 👩", "Gül", "Take the bags to his daughter 👩", "His daughter opens the door. \"<b>Bunlar kimin?</b>\" <i>(Whose are these?)</i>",
        [("Babanızın. Rıfat Amca'nın.", "Your father's. Rıfat Amca's.", "<i>Babamın! Çok teşekkürler!</i> 💐", 1), ("Benim.", "Mine.", "Yours? Then why bring them? 🤔"),
         ("Kızınızın.", "Your daughter's.", "I don't have a daughter yet! 😄"), ("Kimin?", "Whose?", "That's my question!")], npc=["female", 5, 2.4]),
     dict(TALK, lab="Tell Rıfat Amca the bags arrived 👴")],
    ["<i>Sağ ol kızım!</i> Here, buy yourself something nice. 👴", "<i>yardım etmek</i> = to help · <i>-ır mısınız?</i> = would you...? · <i>-ın/-in</i> = 's: <i>babanızın</i> = your father's"],
    ["çanta", ["yardım", "help", "🤝"], ["kimin", "whose", "❓"]], 210)

# ---------------------------------------------------------------- Unit 8 · nereye gidelim? (sign puzzle)
F = "EFE 🧭"
add(8, "efe", F, -108, -130, "male", 4, 919, ["<i>Nereye gidelim?</i> Where shall we go? 🧭", "<i>-e/-a</i> = to: <i>müzeye</i> = to the museum"],
    "ŞEHİR TURU · THE CITY TOUR", "Nereye? · Where to?",
    ["<i>Selam! Ben Efe.</i> 🧭 I am showing my cousin the city, but I can't decide!", "<b>Nereye gidelim?</b> (Where shall we go?) Follow my list in Turkish and touch each sign in order."],
    [ch(0, 0, F, "Efe", "Plan the tour with Efe 🧭", "\"<b>Nereye gidelim?</b>\" <i>(Where shall we go?)</i> You want to go to the museum.",
        [("Müzeye gidelim!", "Let's go to the museum!", "<i>Süper fikir!</i> (Super idea!) 🏛", 1), ("Müze gidelim!", "Let's go museum!", "To the museum: müze<b>ye</b>! ☝️"),
         ("Müzede gidelim!", "Let's go in the museum!", "<i>-de</i> = in/at. For 'to', it's <i>-ye</i>!"), ("Nereye gidiyorsun?", "Where are you going?", "I asked first! 😄")]),
     pick("sign", [[-6, 6, "🏛 MÜZE"], [-1, 9, "💊 ECZANE"], [4, 9, "📮 POSTANE"], [8, 5, "🍽 LOKANTA"]], [1, 2, 0, 3], "Take the tour in the right order 🪧", 0, 7,
          clues=["Önce eczaneye gidelim.", "Sonra postaneye gidelim.", "Sonra müzeye gidelim.", "En son lokantaya gidelim!"],
          ens=["First let's go to the pharmacy.", "Then let's go to the post office.", "Then let's go to the museum.", "Last, let's go to the restaurant!"], who=F)],
    ["<i>Harika bir tur!</i> My cousin loves you now. 🧭", "<i>-e/-a</i> = to: <i>eczaneye, postaneye, lokantaya</i> · <i>gidelim</i> = let's go"],
    [["müze", "museum", "🏛"], ["eczane", "pharmacy", "💊"], ["postane", "post office", "📮"], ["lokanta", "restaurant", "🍽"]], 220)

# ---------------------------------------------------------------- Unit 9 · neler yapmayı seviyorsunuz? (sign puzzle)
D = "KULÜP BAŞKANI DERYA 🎨"
add(9, "derya", D, 70, -30, "female", 0, 4011, ["<i>Neler yapmayı seviyorsun?</i> What do you like doing? 🎨", "<i>-mayı/-meyi seviyorum</i> = I like ...ing"],
    "HOBİ KULÜBÜ · THE HOBBY CLUB", "Kim neyi seviyor? · Who likes what?",
    ["<i>Hoş geldin!</i> I'm Derya and I run the hobby club. 🎨 Four new members wrote what they like doing.",
     "Put each name on the right board: touch the board in order."],
    [pick("sign", [[-6, 6, "⚽"], [-2, 9, "🎸"], [2, 9, "📚"], [6, 6, "🍳"]], [1, 3, 0, 2], "Put each member on the right board 🪧", 0, 7,
          clues=["Ece GİTAR ÇALMAYI seviyor.", "Su YEMEK YAPMAYI seviyor.", "Ali FUTBOL OYNAMAYI seviyor.", "Can KİTAP OKUMAYI seviyor."],
          ens=["Ece likes playing the guitar.", "Su likes cooking.", "Ali likes playing football.", "Can likes reading books."], who=D),
     ch(0, 0, D, "Derya", "Join the club 🎨", "\"<b>Sen neler yapmayı seviyorsun?</b>\" <i>(What do you like doing?)</i> You love dancing.",
        [("Dans etmeyi seviyorum!", "I like dancing!", "<i>Harika!</i> Our first dancer! 💃", 1), ("Dans seviyorum etmeyi.", "Dancing like I.", "The verb goes at the end! 😄"),
         ("Dans etmeyi seviyor.", "He/she likes dancing.", "Who? I asked about YOU."), ("Dans etmek sevmiyorum.", "I don't like to dance.", "Then why are you smiling? 😏")])],
    ["<i>Kulübe hoş geldin!</i> 🎨", "<i>-mayı/-meyi seviyorum</i> = I like ...ing: <i>okumayı, oynamayı, çalmayı</i>"],
    ["gitar", "yemek", ["kitap", "book", "📚"], ["sevmek", "to like / love", "❤️"]], 230)

# ---------------------------------------------------------------- Unit 10 · eğer geçmezse, ilaç veririm (drops)
N = "ECZACI NUR 💊"
add(10, "nur", N, -92, -6, "female", 1, 1777, ["<i>Geçmiş olsun!</i> Get well soon! 💊", "<i>Eğer geçmezse...</i> = If it doesn't get better..."],
    "ŞİFALI OTLAR · HEALING HERBS", "Ot topla · Gather herbs",
    ["<i>Merhaba!</i> I'm Nur, the pharmacist. 💊 Half the office has a headache: <i>başım ağrıyor</i>.",
     "The zombies in the park dug up my <b>şifalı otlar</b> (healing herbs). Some of them drop one. Bring me <b>5</b>."],
    [drop("ot", "🌿", ["ot", "herb"], 5, "zombie", 14, 28, "Get the healing herbs back from the zombies 🌿"),
     ch(0, 0, N, "Nur", "Help Nur at the counter 💊", "A man says: \"<b>Başım ağrıyor.</b>\" Nur gives him herb tea and says: \"<b>Eğer geçmezse...</b>\" How does she finish?",
        [("...ilaç veririm.", "...I'll give you medicine.", "<i>Aynen!</i> (Exactly!) First tea, then medicine. 💊", 1), ("...geçer.", "...it passes.", "If it doesn't pass, it passes? 🤔"),
         ("...başım ağrıyor.", "...my head hurts.", "No, HIS head hurts!"), ("...çay yok.", "...there's no tea.", "But I just gave him tea!")])],
    ["<i>Geçmiş olsun herkese!</i> Get well, everyone! 🌿", "<i>eğer ... -se/-sa</i> = if: <i>geçmezse</i> = if it doesn't pass · <i>ağrıyor</i> = it hurts · <i>ilaç</i> = medicine"],
    [["ilaç", "medicine", "💊"], ["ot", "herb", "🌿"], ["ağrımak", "to hurt", "🤕"]], 240)

# ---------------------------------------------------------------- Unit 11 · çok sakin bir yermiş! (talk chain, -miş)
C = "GAZETECİ CAN 📰"
add(11, "can", C, -6, 258, "male", 1, 3131, ["<i>Haberler!</i> News! 📰", "<i>-miş</i> = they say / apparently"],
    "MAHALLE HABERLERİ · NEIGHBOURHOOD NEWS", "Ne diyorlar? · What do they say?",
    ["<i>Selam!</i> I'm Can, I write for the Yeşiltepe paper. 📰 They say this place is very quiet. <i>Çok sakin bir yermiş!</i>",
     "Ask two neighbours. Then tell me what they said, with <b>-miş</b>: that's how Turkish says 'apparently / I heard'."],
    [ch(20, 8, "KOMŞU AYTEN 👵", "Ayten", "Ask neighbour Ayten 👵", "Ayten sighs: \"<b>Gece çok gürültülü!</b>\" What does she mean?",
        [("It's very noisy at night!", "", "<i>Evet!</i> The kekos sing at night. 😩", 1), ("It's very quiet at night!", "", "Quiet? Ha! Listen tonight."),
         ("The night is very long!", "", "Long AND noisy, yes."), ("I'm very sleepy!", "", "That too. But no.")], npc=["female", 2, 4.0]),
     ch(-16, 14, "KOMŞU TAMER 👨", "Tamer", "Ask neighbour Tamer 👨", "Tamer says: \"<b>Sokakta canavarlar var!</b>\" What does he mean?",
        [("There are monsters in the street!", "", "<i>Aynen!</i> And no one tells the paper! 👹", 1), ("There are cats in the street!", "", "Cats would be nice..."),
         ("The street is clean!", "", "Clean of monsters? No!"), ("I have a car!", "", "That's not news. 😄")], npc=["male", 3, 2.0]),
     ch(0, 0, C, "Can", "Report to Can 📰", "\"<b>Ne diyorlar?</b>\" <i>(What do they say?)</i> Tell him what you heard, with <b>-miş</b>.",
        [("Gece çok gürültülüymüş, sokakta canavarlar varmış!", "Apparently it's very noisy at night and there are monsters in the street!", "<i>Vay!</i> That's my headline! 📰", 1),
         ("Çok sakin bir yermiş!", "Apparently it's a very quiet place!", "That's what I THOUGHT. They said something else!"),
         ("Gece çok gürültülü oldum.", "I was very noisy at night.", "YOU were? 😂"), ("Canavar benim.", "I'm the monster.", "Please don't eat me. 📰")])],
    ["<i>Sağ ol!</i> Tomorrow's paper: <b>Yeşiltepe hiç sakin değilmiş!</b> (Apparently Yeşiltepe isn't quiet at all!) 📰",
     "<i>-miş</i> = I heard / apparently: <i>gürültülüymüş, varmış</i> · <i>sakin</i> = quiet · <i>gürültülü</i> = noisy"],
    [["sakin", "quiet, calm", "🌙"], ["gürültülü", "noisy", "📢"], ["komşu", "neighbour", "🏡"]], 250)

# ---------------------------------------------------------------- Unit 12 · aradığınız numara yanlıştır (lamp puzzle: dial)
P = "TELEFONCU BURAK 📞"
add(12, "burak", P, 40, 150, "male", 2, 6262, ["<i>Alo? Alo?</i> 📞", "<i>Aradığınız numara yanlıştır.</i> = The number you called is incorrect."],
    "YANLIŞ NUMARA · WRONG NUMBER", "Numarayı çevir · Dial the number",
    ["<i>Merhaba!</i> I'm Burak, I fix phones. 📞 My giant test phone outside needs a call to the right number.",
     "Press the buttons in the order I read them. Numbers in Turkish: <b>sıfır</b> 0 · <b>iki</b> 2 · <b>üç</b> 3 · <b>beş</b> 5 · <b>yedi</b> 7 · <b>dokuz</b> 9."],
    [pick("lamp", [[-7, -6, "0", "8ff2ff"], [-4, -9, "2", "8ff2ff"], [-1, -10, "3", "8ff2ff"], [2, -10, "5", "8ff2ff"], [5, -9, "7", "8ff2ff"], [8, -6, "9", "8ff2ff"]],
          [3, 0, 4, 2], "Dial the number 📞", 0, -8, clue="Numara: BEŞ, SIFIR, YEDİ, ÜÇ.", en="The number: five, zero, seven, three.", who=P,
          say=["Dial: <b>beş, sıfır, yedi, üç</b>. Press <b>E</b> at each button. A wrong one = start again!"]),
     ch(0, 0, P, "Burak", "Listen to the phone 📞", "The phone speaks: \"<b>Aradığınız numara yanlıştır.</b>\" What does it say?",
        [("The number you called is incorrect.", "", "Hahaha! I gave you the wrong number on purpose. Test passed! 📞", 1), ("The number is busy.", "", "Busy = meşgul. Not this one."),
         ("Please call again later.", "", "That's another message."), ("Hello, who is this?", "", "Phones aren't that polite.")])],
    ["<i>Tebrikler!</i> The phone works. 📞", "<i>aramak</i> = to call · <i>aradığınız</i> = (the one) you called · <i>yanlış</i> = wrong · <i>doğru</i> = right"],
    [["numara", "number", "🔢"], ["yanlış", "wrong", "❌"], ["aramak", "to call", "📞"]], 260)

# ---------------------------------------------------------------- Unit 13 · ne olduğunu anlatır mısınız? (talk chain)
A = "POLİS AYLA 👮"
add(13, "ayla", A, -176, -96, "female", 3, 1313, ["<i>Her şey yolunda mı?</i> Is everything all right? 👮", "<i>Ne olduğunu anlatır mısınız?</i> = Could you tell me what happened?"],
    "KAZA · THE ACCIDENT", "Tanıklar · The witnesses",
    ["<i>İyi günler.</i> Officer Ayla. 👮 A scooter hit a fruit stand on Front Street. Two people saw it.",
     "Ask them: <b>Ne olduğunu anlatır mısınız?</b> (Could you tell me what happened?) Then report back."],
    [ch(-12, 14, "TANIK MELEK 👩", "Melek", "Ask witness Melek 👩", "You ask Melek. Which is the polite question?",
        [("Ne olduğunu anlatır mısınız?", "Could you tell me what happened?", "\"<i>Tabii!</i> A goblin on a scooter! <b>Çok hızlı gidiyordu.</b>\" (He was going very fast.)", 1),
         ("Ne oldu, anlat!", "What happened, tell!", "Rude! 😠 Ask nicely."), ("Ne olduğunu anlatıyorum.", "I'm telling what happened.", "But you didn't see it!"), ("Kaza nerede?", "Where's the accident?", "Right there. 👉")],
        npc=["female", 4, 0.6]),
     ch(10, 18, "TANIK HAKKI 👨", "Hakkı", "Ask witness Hakkı 👨", "Hakkı says: \"<b>Goblin elmaları aldı ve kaçtı!</b>\" What happened?",
        [("The goblin took the apples and ran away!", "", "<i>Evet!</i> With MY apples. 🍎", 1), ("The goblin ate the apples and slept!", "", "No, he ran!"),
         ("The apples ran away!", "", "Apples don't run. 😄"), ("I took the apples!", "", "YOU did?! 👮")], npc=["male", 0, 4.4]),
     ch(0, 0, A, "Ayla", "Report to Officer Ayla 👮", "\"<b>Ne olmuş?</b>\" <i>(So what happened?)</i>",
        [("Goblin çok hızlı gidiyordu, elmaları aldı ve kaçtı.", "The goblin was going very fast, took the apples and ran.", "<i>Mükemmel rapor!</i> (Perfect report!) 👮", 1),
         ("Elmalar goblini aldı.", "The apples took the goblin.", "That's... a strange report."), ("Ben çok hızlı gidiyordum.", "I was going very fast.", "Then I write YOU a ticket! 😄"),
         ("Hiçbir şey olmadı.", "Nothing happened.", "Then what is that mess? 🍎")])],
    ["<i>Teşekkürler!</i> We'll find that goblin. 👮", "<i>anlatmak</i> = to tell · <i>ne olduğunu</i> = what happened · <i>-iyordu</i> = was ...ing: <i>gidiyordu</i>"],
    [["kaza", "accident", "💥"], ["tanık", "witness", "👀"], ["anlatmak", "to tell", "🗣"]], 270)

# ---------------------------------------------------------------- Unit 14 · güldürme beni! (drops)
L = "PALYAÇO PİT 🤡"
add(14, "pit", L, 100, 48, "male", 4, 1414, ["<i>Güldürme beni!</i> Don't make me laugh! 🤡", "<i>güldürmek</i> = to make (someone) laugh"],
    "KIRMIZI BURUNLAR · RED NOSES", "Burunlar nerede? · Where are the noses?",
    ["<i>Merhaba!</i> 🤡 I'm Pit. My show starts soon, but the beach thots took my <b>kırmızı burunlar</b> (red noses)!",
     "Some drop one when you beat them. I need <b>5</b> noses."],
    [drop("burun", "🔴", ["burun", "nose"], 5, "thot", 12, 6, "Get the red noses back 🔴"),
     ch(0, 0, L, "Pit", "Watch Pit's show 🤡", "Pit puts on all five noses at once. You laugh so hard it hurts. <b>What do you say?</b>",
        [("Güldürme beni!", "Don't make me laugh!", "Hahaha! That's my job! 🤡", 1), ("Gülme beni!", "Don't laugh me!", "<i>gülmek</i> = to laugh, <i>güldürmek</i> = to MAKE laugh!"),
         ("Ağlatma beni!", "Don't make me cry!", "Crying? It's a comedy show! 😢"), ("Güldürüyorum seni!", "I'm making you laugh!", "No, I'm making YOU laugh!")])],
    ["<i>Gösteri başlasın!</i> Let the show begin! 🤡", "<i>-dir/-t</i> = make someone do it: <i>gül</i> → <i>güldür</i> · <i>-me/-ma</i> = don't: <i>güldürme!</i>"],
    [["burun", "nose", "👃"], ["gülmek", "to laugh", "😂"], ["güldürmek", "to make laugh", "🤡"]], 280)

# ---------------------------------------------------------------- Unit 15 · burası ne zaman inşa edilmiş? (sign puzzle: years)
T = "TARİHÇİ ORHAN HOCA 🏛"
add(15, "orhan", T, -254, -14, "male", 5, 1515, ["<i>Tarih her yerde!</i> History is everywhere! 🏛", "<i>inşa edilmiş</i> = it was built"],
    "ŞEHRİN YAŞI · HOW OLD IS THE CITY?", "Yıllar · The years",
    ["<i>Merhaba evladım!</i> I'm Orhan Hoca. 🏛 I made three history signs, but I mixed up the order.",
     "Touch them from the <b>oldest</b> to the <b>newest</b>. I'll read each one in Turkish numbers."],
    [pick("sign", [[-6, 6, "1924"], [0, 9, "1849"], [6, 6, "1869"]], [1, 2, 0], "Put the history signs in order 🏛", 0, 7,
          clues=["Bu şehir BİN SEKİZ YÜZ KIRK DOKUZDA kurulmuş.", "Demiryolu BİN SEKİZ YÜZ ALTMIŞ DOKUZDA bitirilmiş.", "Köprü BİN DOKUZ YÜZ YİRMİ DÖRTTE inşa edilmiş."],
          ens=["This city was founded in 1849.", "The railway was finished in 1869.", "The bridge was built in 1924."], who=T),
     ch(0, 0, T, "Orhan Hoca", "Answer Orhan Hoca 🏛", "\"<b>Burası ne zaman inşa edilmiş?</b>\" <i>(When was this built?)</i> He points at the 1924 sign.",
        [("Bin dokuz yüz yirmi dörtte inşa edilmiş.", "It was built in 1924.", "<i>Aferin!</i> A real historian! 🏛", 1),
         ("Bin dokuz yüz yirmi dörtte inşa ettim.", "I built it in 1924.", "You don't look that old! 😄"),
         ("Bin sekiz yüz kırk dokuzda inşa edilmiş.", "It was built in 1849.", "That's the city, not the bridge."), ("Yarın inşa edilecek.", "It will be built tomorrow.", "It's already here! 😂")])],
    ["<i>Tarih sever misin?</i> Do you like history? You should! 🏛", "<i>-il/-ın</i> = passive: <i>inşa edilmiş</i> = was built · <i>kurulmuş</i> = was founded · <i>bin</i> 1000 · <i>yüz</i> 100"],
    [["tarih", "history / date", "🏛"], ["inşa etmek", "to build", "🏗"], ["köprü", "bridge", "🌉"]], 300)

# ---------------------------------------------------------------- Unit 16 · fiyatları bilseydim... (bargain + deliver)
M = "ŞEF MURAT 👨‍🍳"
add(16, "murat", M, -170, 104, "male", 3, 1616, ["<i>Afiyet olsun!</i> 👨‍🍳", "<i>Bilseydim...</i> = If I had known..."],
    "PAHALI BALIK · THE EXPENSIVE FISH", "Pazarlık · Bargaining",
    ["<i>Merhaba!</i> I'm Murat, chef at the marina. 👨‍🍳 Last week I ate at the new place there. Two hundred lira for one fish!",
     "<i>Fiyatları bilseydim, orada yemezdim!</i> (If I had known the prices, I wouldn't have eaten there!) Today, buy my fish from the fisherman, and bargain!"],
    [ch(-22, 10, "BALIKÇI DURSUN 🎣", "Dursun", "Bargain with the fisherman 🎣", "\"<b>Balık yüz lira.</b>\" <i>(The fish is a hundred lira.)</i> Too much! What do you say?",
        [("Çok pahalı! Biraz indirim yapar mısınız?", "Too expensive! Could you give a little discount?", "Hmm... <i>Peki, yetmiş olsun.</i> (OK, seventy.) 🐟", 1),
         ("Çok ucuz! İki yüz vereyim.", "Very cheap! Let me give two hundred.", "Ha! I'll take it! ...no, wait, Murat will kill you."),
         ("Balık yüz mü?", "Is the fish a hundred?", "Yes. That's what I said. 😐"), ("Ben balığım.", "I am a fish.", "Then you are free. 🐟")], npc=["male", 1, 1.2]),
     coll("balik", [[-20, 12]], "Pick up the fish 🐟"),
     ch(0, 0, M, "Murat", "Bring Murat the fish 👨‍🍳", "Murat: \"<b>Kaça aldın?</b>\" <i>(How much did you pay?)</i> \"Seventy.\" He says: \"Last week I paid two hundred... <b>Fiyatları bilseydim...</b>\" How does it end?",
        [("...orada yemezdim.", "...I wouldn't have eaten there.", "<i>Aynen!</i> Never again! 👨‍🍳", 1), ("...orada yerim.", "...I eat there.", "No, never again!"),
         ("...balık bilirdim.", "...I would know fish.", "I know fish very well, thank you."), ("...fiyatlar pahalı.", "...prices are expensive.", "True, but finish MY sentence!")])],
    ["<i>Ellerine sağlık!</i> (Bless your hands!) Tonight's dinner is on me. 👨‍🍳", "<i>-seydi</i> = if had: <i>bilseydim</i> = if I had known · <i>-mezdim</i> = I wouldn't have: <i>yemezdim</i> · <i>indirim</i> = discount"],
    [["balık", "fish", "🐟"], ["pahalı", "expensive", "💸"], ["indirim", "discount", "🏷"]], 320)

# ---------------------------------------------------------------- write
snap = json.load(open(SNAP)) if SNAP and os.path.exists(SNAP) else {}
def place(qid, path, pt):
    k = "%s/%s" % (qid, path)
    if k in snap: pt[0], pt[1] = snap[k][0], snap[k][1]
for G, QQ in Q:
    qid = QQ["id"]
    g = [G["x"], G["z"]]; place(qid, "giver", g); dx, dz = 0.0, 0.0; G["x"], G["z"] = g
    for i, st in enumerate(QQ["parts"][0]["steps"]):
        if "x" in st:
            if st["t"] == "choice" and "npc" not in st: st["x"], st["z"] = G["x"], G["z"]
            else:
                pt = [st["x"] + dx, st["z"] + dz]; place(qid, "s%d" % i, pt); st["x"], st["z"] = round(pt[0], 1), round(pt[1], 1)
                if "npc" in st: st["npc"][0], st["npc"][1] = st["x"], st["z"]
        for k in ("spots", "pickups"):
            for j, s in enumerate(st.get(k, [])):
                pt = [s[0] + dx, s[1] + dz]; place(qid, "s%d/%s%d" % (i, k, j), pt); s[0], s[1] = round(pt[0], 1), round(pt[1], 1)
        if "spawn" in st:
            sp = st["spawn"]; pt = [sp["x"] + dx, sp["z"] + dz]; place(qid, "s%d/spawn" % i, pt); sp["x"], sp["z"] = round(pt[0], 1), round(pt[1], 1)
d = json.load(open(QJ))
ids = {G["id"] for G, _ in Q}
# Öğretmen Yıldız by HOME: no quest of her own, she offers the mission replays (missions.gd replay_menu)
Y = {"id": "tekrar", "name": "ÖĞRETMEN YILDIZ 🔁", "x": -17.0, "z": -13.0, "y": 0.05, "replay": True,
     "npc": {"kind": "female", "img": 5, "ry": 3.6, "look": 1010},
     "chat": ["<i>Tekrar, tekrar, tekrar!</i> Again, again, again! That's how a language sticks. 🔁",
              "<i>Tekrar yapmak ister misin?</i> Do you want to do one again? It's harder the second time. 😏",
              "<i>Tekrar</i> = again / repetition. <i>Unutma!</i> Don't forget!"]}
pt = [Y["x"], Y["z"]]; place("tekrar", "giver", pt); Y["x"], Y["z"] = pt
ids.add("tekrar")
d["QGIVERS"] = [g for g in d["QGIVERS"] if g["id"] not in ids] + [G for G, _ in Q] + [Y]
qids = {QQ["id"] for _, QQ in Q}                       # (10.4: only its own 16; unit_quests2.py writes the second set)
d["QUESTS"] = [q for q in d["QUESTS"] if q["id"] not in qids] + [QQ for _, QQ in Q]
json.dump(d, open(QJ, "w"), ensure_ascii=False, indent=1)
print("wrote %d unit quests" % len(Q))
