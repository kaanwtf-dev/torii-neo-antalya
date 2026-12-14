# 10.0 TEKRAR: Turkish "choice" steps added to the thin kill-and-fetch missions (avo, pena, park, plaj, djset).
# Edits godot/assets/missions/missions.json in place (step lists only; MISSIONS order and ids never change).
# Rerun-safe: a step with "q10": true is replaced, not doubled. If tools/missions/convert_missions.py is ever rerun, run this after it.
import json, os
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
MJ = os.path.join(ROOT, "godot/assets/missions/missions.json")
def ch(x, z, who, short, lab, q, opts, hint=None):
    st = {"t": "choice", "q10": True, "x": x, "z": z, "who": who, "whoShort": short, "lab": lab, "q": q,
          "opts": [dict({"t": o[0], "en": o[1], "r": o[2]}, **({"ok": True} if len(o) > 3 else {})) for o in opts]}
    if hint: st["hint"] = hint
    return st
ADD = {   # mission id: (insert before step index, step)
 "avo": (3, ch(60, -52, "KASİYER 🛒", "the cashier", "Pay at the checkout — in Turkish 🛒", "The cashier: \"[b]Poşet ister misiniz?[/b]\" [i](Would you like a bag?)[/i] Your hands are full of avocados.",
    [("Evet, bir poşet lütfen.", "Yes, a bag please.", "Buyurun! 🛍 [i](Here you go!)[/i]", 1), ("Hayır, avokado yok.", "No, there are no avocados.", "You are holding three! 🥑"),
     ("Poşet misiniz?", "Are you a bag?", "...I am a cashier. 😐"), ("Ekmek var mı?", "Is there bread?", "Aisle 4. But the bag?")])),
 "pena": (3, ch(20, 57, "MELODİ MÜZİK 🎸", "the shop", "Ask for the pena at the counter 🎸", "The shop owner: \"[b]Ne istiyorsunuz?[/b]\" [i](What would you like?)[/i] You need one guitar pick (pena).",
    [("Bir pena, lütfen. Ne kadar?", "One pick, please. How much?", "On lira! 🎸 [i](Ten lira!)[/i] Rock on.", 1), ("Bir gitar, lütfen.", "A guitar, please.", "A whole guitar? Kaan only needs a pick! 😄"),
     ("Pena var.", "There's a pick.", "Yes... that's why it's a music shop."), ("Şaka yapıyorsunuz!", "You're joking!", "I didn't say anything yet!")])),
 "park": (2, ch(20, -60, "PARKTAKİ ÇOCUK 👦", "the kid", "A kid wants to pet Bandit 🐶", "A kid runs up: \"[b]Köpeğinizin adı ne?[/b]\" [i](What's your dog's name?)[/i]",
    [("Onun adı Bandit.", "His name is Bandit.", "Bandit! Merhaba Bandit! 🐶 [i](he gets ALL the pets)[/i]", 1), ("Benim adım Bandit.", "My name is Bandit.", "YOU are Bandit? Then who is the dog? 😂"),
     ("Köpek yok.", "There's no dog.", "He's licking my hand right now!"), ("Adı ne?", "What's the name?", "That's what I asked!")])),
 "plaj": (1, ch(120, 6, "BARMEN DENİZ 🍹", "the barman", "Order at the beach bar 🍹", "The barman: \"[b]Ne içersiniz?[/b]\" [i](What will you drink?)[/i] You want a cold lemonade, no ice.",
    [("Bir soğuk limonata, buzsuz lütfen.", "A cold lemonade, without ice please.", "Hemen geliyor! 🍋 [i](Coming right up!)[/i]", 1), ("Bir sıcak limonata, buzlu.", "A hot lemonade, with ice.", "Hot AND ice? 🤯"),
     ("Limonata yok mu?", "Is there no lemonade?", "There is! Just order it. 😄"), ("Ben limonatayım.", "I am a lemonade.", "Then you're very refreshing. 🍋")])),
 "djset": (2, ch(101, -24, "KALABALIK 🕺", "the crowd", "The crowd shouts a request 🕺", "The crowd yells: \"[b]Bir şarkı daha![/b]\" What do they want?",
    [("One more song!", "", "Bir şarkı daha! 🎧 You drop the bass. The floor shakes.", 1), ("A quieter song!", "", "Quiet? At Club Holo? Never."),
     ("Stop the music!", "", "Nobody says that at Club Holo! 😄"), ("A drink, please!", "", "That's the bar, not the decks.")])),
}
d = json.load(open(MJ))
for m in d["missions"]:
    if m["id"] in ADD:
        m["steps"] = [s for s in m["steps"] if not s.get("q10")]
        i, st = ADD[m["id"]]; m["steps"].insert(i, st)
json.dump(d, open(MJ, "w"), ensure_ascii=False, indent=1)
print("ok", [(m["id"], [s["t"] for s in m["steps"]]) for m in d["missions"] if m["id"] in ADD])
