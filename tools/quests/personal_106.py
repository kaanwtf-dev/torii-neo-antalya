# 10.6 PEKİŞTİR: personal example sentences (Torii, Bandit, Kaan) APPENDED to each unit's pool, so every saved
# pool index stays where it was. Idempotent: an item whose "tr" is already in the pool is skipped.
# Run: python3 tools/quests/personal_106.py
import json, os
P = os.path.join(os.path.dirname(__file__), "../../godot/assets/lessons/turkish.json")
d = json.load(open(P))
POOLS = d["POOLS"]
ADD = {
 "1": [
  {"w": ["Bandit", "çok", "tatlı", "bir", "köpek"], "x": "no 'is' in Turkish", "tr": "Bandit çok tatlı bir köpek.", "en": "Bandit is a very sweet dog.",
   "y": "There is no word for [b]is[/b]: Bandit (Bandit) + çok tatlı (very sweet) + bir köpek (a dog).", "p": "🐶💗"},
  {"q": "\"Bandit is black.\" =", "o": ["Bandit siyah.", "Bandit siyahlar.", "Bandit siyah mı?", "Bandit beyaz."], "a": 0, "x": "no 'is'",
   "tr": "Bandit siyah.", "en": "Bandit is black.", "y": "[b]Bandit siyah[/b], nothing else needed. -lar would make it plural, [b]mı[/b] a question, and beyaz is white.", "p": "🐶🖤"}],
 "2": [
  {"f": "I am American = Ben Amerikalı___", "a": ["yım"], "x": "I am = -(y)ım", "tr": "Ben Amerikalıyım.", "en": "I am American.",
   "y": "I am = [b]-(y)ım[/b]. Amerikalı ends in a vowel, so a [b]y[/b] slips in: Amerikalı·yım.", "p": "🇺🇸🙋‍♀️", "s": "Amerikalı·yım"},
  {"q": "\"Kaan is from Antalya.\" =", "o": ["Kaan Antalya'dan.", "Kaan Antalya'da.", "Kaan Antalya'ya.", "Kaan Antalyalı mı?"], "a": 0, "x": "from = -dan",
   "tr": "Kaan Antalya'dan.", "en": "Kaan is from Antalya.", "y": "From = [b]-den / -dan[/b]: Antalya'·dan. (-da = in, -ya = to.)", "p": "🏖️➡️", "s": "Antalya'·dan"}],
 "3": [
  {"q": "Kaan to Bandit: \"Sit!\" =", "o": ["Otur!", "Oturun!", "Oturdu.", "Oturmak."], "a": 0, "x": "bare stem = a command",
   "tr": "Otur!", "en": "Sit!", "y": "To a dog or a friend the bare verb is the command: [b]otur![/b] Oturun is the polite one, for a stranger or many people.", "p": "🐶🪑"},
  {"w": ["Lütfen", "Bandit'e", "bakın"], "x": "polite command last", "tr": "Lütfen Bandit'e bakın.", "en": "Please look at Bandit.",
   "y": "Polite command [b]bak·ın[/b] goes last; look AT = [b]-e[/b]: Bandit'·e.", "p": "👀🐶", "s": "Lütfen Bandit'e bak·ın"}],
 "4": [
  {"f": "Bandit is sleeping = Bandit uyu___", "a": ["yor"], "x": "-yor after a vowel", "tr": "Bandit uyuyor.", "en": "Bandit is sleeping.",
   "y": "Right now = [b]-iyor[/b]; uyu already ends in a vowel, so only [b]-yor[/b]: uyu·yor.", "p": "🐶💤", "s": "Uyu·yor"},
  {"w": ["Kaan", "balkonda", "kahve", "içiyor"], "x": "verb last", "tr": "Kaan balkonda kahve içiyor.", "en": "Kaan is drinking coffee on the balcony.",
   "y": "Who, where, what, then the verb at the end: iç·iyor = is drinking.", "p": "☕🏙️", "s": "Kaan balkon·da kahve iç·iyor"}],
 "5": [
  {"f": "Torii laughed = Torii gül___", "a": ["dü"], "x": "-dü after ü", "tr": "Torii güldü.", "en": "Torii laughed.",
   "y": "Did it = [b]-di[/b], and it copies the last vowel: gül → gül·[b]dü[/b].", "p": "😂⏪", "s": "Gül·dü"},
  {"q": "\"Bandit ate my simit!\" (Torii saw it) =", "o": ["Bandit simidimi yedi!", "Bandit simidimi yiyor!", "Bandit simidim yedi!", "Bandit simit yemek!"], "a": 0, "x": "-di = it happened",
   "tr": "Bandit simidimi yedi!", "en": "Bandit ate my simit!", "y": "ye·[b]di[/b] = he ate. simit + im (my) + i (the object) = simid·im·i: the t goes soft before a vowel.", "p": "🐶🥯😱"}],
 "6": [
  {"f": "Let's go to the beach, Bandit! = Sahile gid___, Bandit!", "a": ["elim"], "x": "let's = -elim", "tr": "Sahile gidelim, Bandit!", "en": "Let's go to the beach, Bandit!",
   "y": "Let's = [b]-(y)elim / -alım[/b]. git turns into [b]gid[/b] before a vowel: gid·elim.", "p": "🏖️🐶", "s": "Sahile gid·elim"},
  {"w": ["Yarın", "Kaan", "pizza", "yapacak"], "x": "will = -acak", "tr": "Yarın Kaan pizza yapacak.", "en": "Tomorrow Kaan will make pizza.",
   "y": "Will = [b]-ecek / -acak[/b]: yap·acak = he will make. When (yarın) usually comes first.", "p": "🍕⏩", "s": "Yarın Kaan pizza yap·acak"}],
 "7": [
  {"q": "\"Kaan wants to dance.\" =", "o": ["Kaan dans etmek istiyor.", "Kaan dans ediyor.", "Kaan dans etti.", "Kaan dans eder mi?"], "a": 0, "x": "to … = -mek",
   "tr": "Kaan dans etmek istiyor.", "en": "Kaan wants to dance.", "y": "To dance = [b]dans et·mek[/b], then istiyor (he wants). The -mek form is the 'to …' of English.", "p": "🕺💭"},
  {"f": "Bandit eats everything = Bandit her şeyi ye___", "a": ["r"], "x": "the -r form", "tr": "Bandit her şeyi yer.", "en": "Bandit eats everything.",
   "y": "Every time, always = the [b]-r form[/b]. ye ends in a vowel, so only [b]-r[/b]: ye·r.", "p": "🐶🍽️", "s": "ye·r"}],
 "8": [
  {"f": "Torii can speak Turkish = Torii Türkçe konuş___", "a": ["abilir"], "x": "can = -abilir", "tr": "Torii Türkçe konuşabilir.", "en": "Torii can speak Turkish.",
   "y": "Can = [b]-ebilir / -abilir[/b]; the last vowel of konuş is u, so the a-shape: konuş·abilir.", "p": "🗣️🇹🇷", "s": "konuş·abilir"},
  {"q": "\"Can Bandit swim?\" =", "o": ["Bandit yüzebilir mi?", "Bandit yüzüyor mu?", "Bandit yüzdü mü?", "Bandit yüzebilir."], "a": 0, "x": "can + mi",
   "tr": "Bandit yüzebilir mi?", "en": "Can Bandit swim?", "y": "yüz·ebilir = can swim; the question word [b]mi[/b] goes after it.", "p": "🐶🌊❓"}],
 "9": [
  {"f": "I have to walk Bandit = Bandit'i gezdir___", "a": ["meliyim"], "x": "must = -meli", "tr": "Bandit'i gezdirmeliyim.", "en": "I have to walk Bandit.",
   "y": "Must = [b]-meli / -malı[/b], then I = -yim: gezdir·meli·yim. (gezdirmek = to take for a walk.)", "p": "🐶🦮", "s": "gezdir·meli·yim"},
  {"w": ["Kaan", "daha", "çok", "uyumalı"], "x": "must = -malı", "tr": "Kaan daha çok uyumalı.", "en": "Kaan should sleep more.",
   "y": "uyu·[b]malı[/b] = he should sleep. daha çok = more.", "p": "😴⏰", "s": "Kaan daha çok uyu·malı"}],
 "10": [
  {"f": "If Bandit comes, we'll play = Bandit gelir___ oynarız", "a": ["se"], "x": "if = -se", "tr": "Bandit gelirse oynarız.", "en": "If Bandit comes, we'll play.",
   "y": "If = [b]-se / -sa[/b] on the -r form: gel·ir·[b]se[/b].", "p": "🐶🎾", "s": "Bandit gelir·se oynarız"},
  {"q": "\"If it's sunny, we'll go to the beach.\" =", "o": ["Güneşli olursa sahile gideriz.", "Güneşli oldu, sahile gittik.", "Güneşli, sahile gidelim.", "Güneşli olsun."], "a": 0, "x": "if = -sa",
   "tr": "Güneşli olursa sahile gideriz.", "en": "If it's sunny, we'll go to the beach.", "y": "ol·ur·[b]sa[/b] = if it is; gid·er·iz = we (will) go.", "p": "☀️🏖️"}],
 "11": [
  {"f": "Bandit ate the cake, apparently = Bandit pastayı ye___", "a": ["miş"], "x": "apparently = -miş", "tr": "Bandit pastayı yemiş.", "en": "Bandit ate the cake, apparently.",
   "y": "Nobody saw it, but the plate is empty: [b]-miş[/b] = so it seems, so they say. ye·miş.", "p": "🐶🎂❓", "s": "ye·miş"},
  {"q": "\"Kaan was a naughty kid, apparently.\" (his mum told Torii) =", "o": ["Kaan yaramaz bir çocukmuş.", "Kaan yaramaz bir çocuktu.", "Kaan yaramaz bir çocuk.", "Kaan yaramaz bir çocuk olacak."], "a": 0, "x": "heard it = -muş",
   "tr": "Kaan yaramaz bir çocukmuş.", "en": "Kaan was a naughty kid, apparently.", "y": "Torii only heard it → [b]-muş[/b]: çocuk·muş. çocuk·tu would mean she knew it herself.", "p": "👶😈"}],
 "12": [
  {"q": "\"Bandit is a dog that loves sausages.\" =", "o": ["Bandit sosis seven bir köpek.", "Bandit sosis sevdi bir köpek.", "Bandit sosis seviyor bir köpek.", "Bandit sosis sevmek bir köpek."], "a": 0, "x": "who / that = -(y)en", "tr": "Bandit sosis seven bir köpek.", "en": "Bandit is a dog that loves sausages.", "y": "Who / that = [b]-(y)en / -(y)an[/b] on the verb, BEFORE the noun: sev·en köpek = a dog that loves.", "p": "🐶🌭💗"},
  {"f": "the man who sells simit = simit sat___ adam", "a": ["an"], "x": "who = -an", "tr": "simit satan adam", "en": "the man who sells simit",
   "y": "sat (sell) + [b]-an[/b] = who sells, and it stands before the noun: simit sat·an adam.", "p": "🥯🧔", "s": "simit sat·an adam"}],
 "13": [
  {"f": "Bandit was sleeping = Bandit uyu___", "a": ["yordu"], "x": "was …-ing = -yordu", "tr": "Bandit uyuyordu.", "en": "Bandit was sleeping.",
   "y": "Was doing = [b]-iyordu[/b]; after a vowel just -yordu: uyu·yor·du.", "p": "🐶💤⏪", "s": "uyu·yor·du"},
  {"w": ["Dün", "Kaan", "şarkı", "söylüyordu"], "x": "was …-ing", "tr": "Dün Kaan şarkı söylüyordu.", "en": "Yesterday Kaan was singing.",
   "y": "söyle + [b]-iyordu[/b]: the e drops before -iyor, so söyl·üyor·du = was singing.", "p": "🎤⏪", "s": "Dün Kaan şarkı söyl·üyor·du"}],
 "14": [
  {"f": "Kaan made Torii laugh = Kaan Torii'yi gül___", "a": ["dürdü"], "x": "make … = -dür", "tr": "Kaan Torii'yi güldürdü.", "en": "Kaan made Torii laugh.",
   "y": "Make someone do it = [b]-dir / -dür[/b], then -dü for the past: gül·dür·dü.", "p": "😂💗", "s": "gül·dür·dü"},
  {"q": "\"Torii had a cake made.\" =", "o": ["Torii pasta yaptırdı.", "Torii pasta yaptı.", "Torii pasta yapıyor.", "Torii pasta yapacak."], "a": 0, "x": "have it done = -tır",
   "tr": "Torii pasta yaptırdı.", "en": "Torii had a cake made.", "y": "yap = make; yap·[b]tır[/b] = have someone make it. yaptı = she made it herself.", "p": "🎂👩‍🍳"}],
 "15": [
  {"q": "Torii's dream job, the person who sells flowers =", "o": ["çiçekçi", "çiçeklik", "çiçekli", "çiçeksiz"], "a": 0, "x": "the person = -çi",
   "tr": "çiçekçi", "en": "florist", "y": "[b]-ci / -çi[/b] = the person who sells or does it. After k it turns hard: çiçek·[b]çi[/b].", "p": "💐🧑"},
  {"q": "The thing Kaan always forgets to put on the table (for salt) =", "o": ["tuzluk", "tuzcu", "tuzlu", "tuzsuz"], "a": 0, "x": "the thing for it = -luk",
   "tr": "tuzluk", "en": "salt shaker", "y": "[b]-lik / -luk[/b] = the thing for it: tuz (salt) + luk = tuzluk. tuzlu = salty, tuzsuz = without salt.", "p": "🧂"}],
 "16": [
  {"f": "I wish Kaan had come = Keşke Kaan gel___", "a": ["seydi"], "x": "if only = -seydi", "tr": "Keşke Kaan gelseydi.", "en": "I wish Kaan had come.",
   "y": "[b]Keşke[/b] … [b]-seydi[/b] = if only, I wish: gel·se·ydi.", "p": "💭💗", "s": "Keşke Kaan gel·se·ydi"},
  {"q": "\"I wish we were on the beach right now.\" =", "o": ["Keşke şimdi sahilde olsaydık.", "Şimdi sahildeyiz.", "Sahilde olacağız.", "Sahildeydik."], "a": 0, "x": "if only = -saydık",
   "tr": "Keşke şimdi sahilde olsaydık.", "en": "I wish we were on the beach right now.", "y": "ol·[b]sa·ydı[/b]·k = if only we were. Keşke at the front makes it a wish.", "p": "🏖️💭"}],
}
n = 0
for k, items in ADD.items():
    have = {q.get("tr") for q in POOLS[k]}
    for q in items:
        if q["tr"] in have: continue
        POOLS[k].append(q); n += 1
s = json.dumps(d, ensure_ascii=False, indent=0) + "\n"
if n: open(P, "w").write(s)
print("added", n)
