# 10.5 ÖĞRET: memory tricks (docs/TEACHING_RESEARCH.md, section c). Keyword method: an English sound-alike plus a
# silly picture, with Torii, Bandit and Kaan in it (things about yourself and the people you love stick better).
# They are a FIRST hook only: the word toast, the hint ladder (🤪 rung), after a miss, the goblin's lesson.
# Once a word has 3+ stars the trick stops showing in reviews, so the bare word has to be remembered.
# FREE = words English already gave her (🎁), TRAP = false friends (🪤).
class_name Mnemo
extends RefCounted

const WORD := {
	"ekmek": "ACHE-mek: Bandit's jaw aches from stealing the whole loaf of bread.",
	"su": "SUE spilled water all over Bandit. He loved it.",
	"var": "VAR-oom! There IS a car. var = there is.",
	"yok": "YOLK? YOK: no eggs, no yolk, nothing. yok = there isn't.",
	"evet": "EVE: yes, it's New Year's Eve! evet = yes.",
	"hayır": "HIGH-ur? No way. hayır = no.",
	"merhaba": "MARE-ha-ba: a polite horse neighs hello.",
	"güle güle": "GOO-lay GOO-lay: wave Bandit's paw at whoever is leaving.",
	"hoşça kal": "HOSH-cha KAHL: \"hush, y'all stay\", you stay, I'm off.",
	"teşekkürler": "TEA, SUGAR, CURE, LAIR: thanks for the tea with sugar.",
	"köpek": "co-PECK: Bandit pecks Torii's face with kisses. köpek = dog.",
	"kedi": "a KEDDY cat: a teddy cat Bandit really wants to chase.",
	"çay": "it's just CHAI. You already knew this one.",
	"deniz": "DENNY'S by the sea: pancakes with a view. deniz = sea.",
	"hesap": "\"Hey, SAP, it's your turn to pay the bill.\" (Kaan, every time.)",
	"yarın": "YARN tomorrow: Torii will knit tomorrow. Promise. yarın = tomorrow.",
	"dün": "DONE: that's done, it was yesterday. dün = yesterday.",
	"bugün": "BOO! GÜN: today jumps out at you. bugün = today.",
	"güzel": "GOOSE-ELLE: a beautiful goose named Elle. güzel = beautiful.",
	"çok": "CHOKE: it's VERY good, I'm choking on baklava. çok = very / a lot.",
	"büyük": "BOO-yook is BIG and scary. büyük = big.",
	"küçük": "coo-CHOOK: a tiny little chick. küçük = small.",
	"sıcak": "suh-JAK: Jack is HOT. sıcak = hot.",
	"soğuk": "SO-OOK: so cold, ook! soğuk = cold.",
	"kirli": "KEER-lee: Bandit's curly, dirty fur. kirli = dirty.",
	"temiz": "the TEAM is clean. temiz = clean.",
	"pahalı": "pa-HOLLY: Hollywood prices. pahalı = expensive.",
	"ucuz": "oo-JOOZ: cheap juice. ucuz = cheap.",
	"yorgun": "YOR-goon: you're a goon when you're tired. yorgun = tired.",
	"aç": "OUCH: hunger hurts. Bandit is always aç (hungry).",
	"mutlu": "MUTT-loo: a happy mutt. That's Bandit. mutlu = happy.",
	"kızgın": "KIZZ-gun: so angry she's fizzing. kızgın = angry.",
	"gitmek": "GIT! Go, git! (Bandit, off the couch.) gitmek = to go.",
	"gelmek": "GEL: come here, I'll fix your hair with gel. gelmek = to come.",
	"bakmak": "BOCK: look, a chicken going bock-bock! bakmak = to look.",
	"yemek": "YUM-ek. yemek = to eat, and food.",
	"içmek": "ITCH-mek: drink something for that itchy throat. içmek = to drink.",
	"uyumak": "OO-yoo-mak: Bandit snoring \"ooyoo\". uyumak = to sleep.",
	"konuşmak": "CON-oosh: a con man who talks and talks. konuşmak = to talk.",
	"anlamak": "\"AHN! Now I understand, Mac!\" anlamak = to understand.",
	"bilmek": "BILL knows everything. Bilmiyorum = I don't know, ask Bill.",
	"sevmek": "SAVE-mek: love saves. Seni seviyorum = I love you.",
	"özlemek": "OZ-lemek: missing Kaan like Dorothy missed Kansas. Seni özledim.",
	"istemek": "I STEAM: I want a steam room, right now. istemek = to want.",
	"lazım": "LAZY-'m: I'm lazy, a nap is lazım (needed).",
	"hızlı": "HISS-luh: a hissing fast snake. hızlı = fast.",
	"yavaş": "ya-VASH: you wash the dishes sloooowly. yavaş = slow.",
	"uzak": "OO-zak: far away, like the Land of Oz. uzak = far.",
	"yakın": "YA-kun: Kaan is near. yakın = near.",
	"kolay": "CO-lie: an easy-going collie. kolay = easy.",
	"zor": "ZOR = SORE: hard work makes you sore. zor = hard.",
	"keşke": "CASH-kay: if only I had cash! keşke = if only.",
	"birlikte": "BEER-lick-teh: sharing a drink together. birlikte = together.",
	"hediye": "HEADY-YEAH! You got me a gift! hediye = gift.",
	"şaka": "SHOCK-a: a shocking joke. Şaka yapıyorsun! = you're joking!",
	"kahvaltı": "kahve-altı = \"under the coffee\": breakfast is what happens under the coffee.",
	"pasta": "🪤 trap! pasta = CAKE. Torii orders pasta, gets a birthday cake. Best mistake ever.",
}

# words English already gave her
const FREE := ["otel", "taksi", "doktor", "park", "müzik", "kuzen", "kokteyl", "müze", "telefon", "televizyon", "radyo",
	"banka", "polis", "pizza", "film", "futbol", "kafe", "restoran", "tren", "otobüs", "plaj", "turist", "sinema", "bisiklet"]

# suffix patterns (Teach.DRILLS) → the trick
const SUFFIX := {
	"lAr": "-lar / -ler = LARge numbers. Bandit sees one cat, then kedi·ler: a LARge pack of cats. He's out.",
	" mI": "mi = a floating \"Me?\" with a raised eyebrow: Bandit, çorabımı sen [b]mi[/b] yedin? (did YOU eat my sock?)",
	"(y)Im": "-(y)ım sounds like \"I'm\", just at the end: yorgun·um = tired, I'm. Yoda speaks Turkish.",
	"DAn": "-dan / -den: DAN came FROM Sacramento: Sacramento'·dan.",
	"(y)In": "-in on a verb = the polite \"please\" version: gel·in = please come. Grandma-approved.",
	"Iyor": "-iyor = YO, I'm doing it RIGHT NOW: gel·iyor·um = I'm coming, yo!",
	"DI": "-dı / -di = DID: gel·di = he DID come.",
	"(y)AcAk": "-acak / -ecek = A JACK: I'll get a jack and fix the tire LATER. al·acağ·ım = I'll take it.",
	"(y)AlIm": "-alım / -elim = let's ALL EAT 'em: yi·yelim = let's eat! gid·elim = let's go!",
	"mAk": "-mak / -mek = MAKE it a verb: yap·mak = to make, sev·mek = to love.",
	"(y)Abilir": "-abil / -ebil sounds like ABLE: gel·ebil·ir·im = I'm able to come.",
	"mAlI": "-malı / -meli: you MUST go to the MALL-y. git·meli·yim = I must go. (Kaan, about sneakers.)",
	"sA": "-sa / -se = SAY you come…: gelir·se·n = if you come.",
	"mIş": "-mış / -miş = MISH-mash gossip mode: I MISSed seeing it. Bandit çorabı ye·miş! = apparently Bandit ate the sock (Kaan told me).",
	"(y)An": "-an / -en = AN action label stuck BEFORE the noun: dans ed·en kız = the dancin' girl (Torii).",
	"Iyordu": "-iyordu = -iyor (yo, now) + -du (did) = \"was doing, yo\": the background music of a story.",
	"DIr": "-dır / -dir = the DIRECTOR makes people do things: gül·dür = make laugh. Güldürme beni! (Kaan, every time.)",
	"CI": "-cı / -ci = the GEE (guy): simit·çi = simit guy, balık·çı = fish guy. Kaan = şaka·cı, the joke guy.",
	"lIk": "-lık / -lik = \"-like stuff\": göz·lük = eye stuff (glasses), güzel·lik = beautiful-ness.",
	"sAydIm": "-saydım = \"SAY, I'd…\": bil·seydi·m = if only I'd known. keşke (CASH-kay) = if only I had cash.",
	"R": "the -r form (gelir, yapar, okur) = what you do ALWAYS: Bandit her gün çorap yer. (Bandit eats a sock every day.) Learn which ending each verb takes, like irregular English verbs.",
}

# a meaning from Teach.SUFFIX_MEANING → the pattern whose trick explains it
const BY_MEANING := {"now": "Iyor", "past": "DI", "so they say": "mIş", "will": "(y)AcAk", "must": "mAlI", "can": "(y)Abilir",
	"if": "sA", "if only": "sAydIm", "let's": "(y)AlIm", "to (verb)": "mAk", "from / than": "DAn", "person who": "CI",
	"-ness / -ship": "lIk", "they / plural": "lAr", "make do": "DIr", "who does": "(y)An", "I am": "(y)Im", "habit": "R"}

# vowel harmony, the two rules as pictures
const HARMONY2 := "Front vowels [color=#ffd66b]e i ö ü[/color] are Torii's, lips forward for a kiss. Back vowels [color=#ffd66b]a ı o u[/color] are Bandit's, deep like a woof. An ending sits with its own team: ev·[color=#ffd66b]ler[/color], kız·[color=#ffd66b]lar[/color]."
const HARMONY4 := "4-way endings copy the last vowel's outfit: e i → [color=#ffd66b]i[/color] · a ı → [color=#ffd66b]ı[/color] · Kaan in a round hat (o u) → [color=#ffd66b]u[/color] · Torii in round sunglasses (ö ü) → [color=#ffd66b]ü[/color]."
const HARD := "Shahap the pistachio seller ([color=#ffd66b]fıstıkçı şahap[/color] = p ç t k f h s ş): after his HARD letters a soft d turns into t: iç·[color=#ffd66b]ti[/color], yap·[color=#ffd66b]tı[/color]. Pistachio shells are hard."

static func for_word(tr: String) -> String:
	var low := Sehir.lower(tr)
	if WORD.has(low): return str(WORD[low])
	if low in FREE: return "🎁 a free word: you already know it from English."
	return ""

static func for_pat(pat: String) -> String:
	return str(SUFFIX.get(pat, ""))

# the trick for any quiz item ("" = none): its word, its suffix, an ending in its split, a word in its Turkish
static func for_q(q: Dictionary) -> String:
	if q.get("srs") is String:
		var t := for_word(str(q["srs"]))
		if t != "": return t
	if q.get("pat") is String and for_pat(str(q["pat"])) != "": return for_pat(str(q["pat"]))
	for c in Teach.split_of(q).replace(" ", "·").split("·").slice(1):
		var p: String = BY_MEANING.get(Teach.chunk_meaning(c), "")
		if p != "" and SUFFIX.has(p): return str(SUFFIX[p])
	var te := Teach.tr_en(q)
	for w in str(te[0]).split(" ", false):
		var x := w
		for p in [".", ",", "!", "?"]: x = x.replace(p, "")
		if WORD.has(Sehir.lower(x)): return str(WORD[Sehir.lower(x)])
	return ""

# show it now? First contact and the hint ladder: yes. A word she knows well (3+ stars): no, she should recall it bare.
static func fresh(q: Dictionary) -> bool:
	if q.get("srs") is String: return Review.box(str(q["srs"])) < 3
	if q.get("pat") is String: return Review.box("§" + str(q["pat"])) < 3
	return true
