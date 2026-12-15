#!/usr/bin/env python3
"""ALPHA 10.5 ÖĞRET: the data bugs from docs/TEACHING_RESEARCH.md section (d), fixed in turkish.json.
Idempotent: run it again and nothing changes. Pool items keep their index (a moved item is replaced in place
by a new one for its own unit, and the old one goes to the END of the pool of the unit that teaches it)."""
import json, os, sys

P = os.path.join(os.path.dirname(__file__), "..", "..", "godot", "assets", "lessons", "turkish.json")
d = json.load(open(P))
W, POOLS = d["WORDS"], d["POOLS"]

# 1. duplicate WORDS: one entry per Turkish word, other meanings joined
out, at = [], {}
for w in W:
    if w["tr"] not in at:
        at[w["tr"]] = len(out); out.append(w); continue
    f = out[at[w["tr"]]]
    for m in [x.strip() for x in w["en"].split("/")]:
        if m and m.lower() not in f["en"].lower(): f["en"] += " / " + m
d["WORDS"] = W = out
for w in W:
    if w["tr"] == "kapı" and "door" not in w["en"]: w["en"] = "door (in tavla: a made point)"
    if w["tr"] == "kırık" and "broken" not in w["en"]: w["en"] = "broken (in tavla: a hit checker)"

def find(pool, key, val):
    for i, q in enumerate(POOLS[pool]):
        if q.get(key) == val: return i
    return -1

def move(src, key, val, new, dst):
    i = find(src, key, val)
    if i < 0: return
    old = POOLS[src][i]
    POOLS[src][i] = new
    if find(dst, key, val) < 0: POOLS[dst].append(old)

# 8. merhaba is neutral; selam is the informal one
for q in POOLS["1"]:
    if q.get("f") == "Hello (informal) = ___":
        q.update({"f": "Hello = ___", "a": ["merhaba", "selam"], "en": "Hello",
                  "y": "[b]Merhaba[/b] = hello, any time, with anyone. With friends: [b]selam[/b] (hi)."})
# 11. items that use grammar from a later unit go to that unit; a new item for this unit takes the slot
move("1", "w", ["Bu", "benim", "evim"], {"w": ["Bugün", "simit", "yok", "mu"], "x": "yok + mu", "tr": "Bugün simit yok mu?",
     "en": "Is there no simit today?", "y": "[b]yok[/b] = there isn't. The question word copies its vowel: yok [b]mu[/b]? It goes at the very end.",
     "p": "🥯🚫❓"}, "4")
move("2", "w", ["Sokakta", "çok", "araba", "var"], {"w": ["Kaan", "Türk", "ama", "ben", "Amerikalıyım"], "x": "no ending for he / she",
     "tr": "Kaan Türk ama ben Amerikalıyım.", "en": "Kaan is Turkish but I'm American.",
     "y": "He / she gets no ending ([b]Kaan Türk[/b]); I am = [b]-(y)ım[/b]: Amerikalı·yım.", "p": "🇹🇷❤️🇺🇸",
     "s": "Kaan Türk ama ben Amerikalı·yım"}, "3")
move("3", "f", "I am running = Koş___", {"f": "Please sit down = Otur___", "a": ["un"], "x": "polite command -un", "tr": "Oturun",
     "en": "Please sit down", "y": "Polite command = stem + [b]-in / -ın / -un / -ün[/b]. The last vowel of otur is u → [b]-un[/b].",
     "p": "🪑🙏", "s": "Otur·un"}, "4")
move("3", "w", ["Çok", "hızlı", "koşuyorsun"], {"w": ["Lütfen", "sağa", "dönün"], "x": "polite command last", "tr": "Lütfen sağa dönün.",
     "en": "Please turn right.", "y": "The polite command [b]dön·ün[/b] goes last; [b]sağ·a[/b] = to the right.", "p": "➡️🙏",
     "s": "Lütfen sağ·a dön·ün"}, "4")
move("5", "w", ["Arabayı", "yıkamalıyım"], {"w": ["Dün", "Bandit", "çok", "uyudu"], "x": "when first, verb last", "tr": "Dün Bandit çok uyudu.",
     "en": "Yesterday Bandit slept a lot.", "y": "When first ([b]dün[/b]), the verb last: [b]uyu·du[/b] = he slept (-du after u).",
     "p": "🐶💤⏪", "s": "Dün Bandit çok uyu·du"}, "9")

def each_q():
    for U in d["UNITS"]:
        for L in U["ls"]:
            for q in L.get("qs", []): yield U["n"], q
    for k, pool in POOLS.items():
        for q in pool: yield int(k), q

for u, q in each_q():
    # 22. a bare "Doktor" looks like a mistake to an English speaker
    if q.get("q") == "\"She is a doctor\" =" and "Doktor" in q.get("o", []):
        q["o"] = ["O doktor", "Doktorum", "Doktorsun", "Doktoruz"]; q["tr"] = "O doktor."
        q["y"] = "He / she gets NO ending: [b]O doktor[/b] = she is a doctor (and [b]o[/b] can even be dropped)."
    # 5. "I intend to come" was really "I want to come"
    if q.get("q", "").startswith("\"I intend to come\""):
        q["q"] = "\"I want to come\" ="; q["en"] = "I want to come"
        q["y"] = "[b]gelmek[/b] = to come + [b]istiyorum[/b] = I want. (\"I intend to come\" is [i]gelmeye niyetim var[/i].)"
    # 6. Geldiğini söyledi = she said she HAD come (geleceğini = that she would come)
    if q.get("tr", "").startswith("Geldiğini söyledi"):
        if q.get("q") == "\"She said she was coming\" =": q["q"] = "\"She said she had come\" ="
        q["en"] = "She said she had come" + ("." if q["tr"].endswith(".") else "")
    # 21. Allahım is a name: capital A
    if q.get("f") == "Oh my God! = Aman ___!":
        q["a"] = ["Allahım"]; q["tr"] = "Aman Allahım!"
    # 9. the blank hid the apostrophe
    if q.get("f") == "I am going to Cameroon = Kamerun ___ gidiyorum":
        q["f"] = "I am going to Cameroon = Kamerun'___ gidiyorum"
    # 3. oturardım isn't Turkish (otur takes -ur)
    if q.get("f") == "I used to live here = Burada otur___":
        q["a"] = ["urdum"]; q["x"] = "-urdu = used to"
        q["y"] = "Used to = the -r form + [b]-dı[/b] + person: otur·ur·du·m. (otur takes -ur, so never \"oturardım\".)"
    # 4. yürüken isn't Turkish: -ken goes on the -r form (yürür·ken)
    if q.get("f") == "while walking = yürü___":
        q["a"] = ["rken"]; q["y"] = "[b]-ken[/b] = while, and it sits on the -r form: yürü·r·ken. (Never \"yürüken\".)"
        q["s"] = "Yürü·r·ken"
    # 10. müzisyen is a loan word, not -ci: use kitap + çı
    if q.get("q") == "[i]müzik[/i] + -ci =":
        q.update({"q": "[i]kitap[/i] + -çı =", "o": ["bookseller", "bookcase", "bookish", "to read a book"], "tr": "kitapçı",
                  "en": "bookseller", "y": "[b]-cı / -çı[/b] = the person who sells or does it. After p the c turns hard: kitap[b]çı[/b].",
                  "p": "📚🧑", "s": "Kitap·çı"})

# 7. unit 10's lesson bolded the -ir instead of the -se
for U in d["UNITS"]:
    for L in U["ls"]:
        L["lines"] = [ln.replace("[i]Gel[b]ir[/b]sen[/i]", "[i]Gelir[b]sen[/b][/i]") for ln in L["lines"]]

s = json.dumps(d, ensure_ascii=False, indent=0) + "\n"
if s != open(P).read():
    open(P, "w").write(s); print("turkish.json fixed")
else: print("turkish.json already fixed")
