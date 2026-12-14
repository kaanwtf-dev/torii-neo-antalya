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
