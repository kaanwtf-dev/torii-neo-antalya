# 10.1 DENGE: every level curve in one place, so monsters, her skills, XP and lira grow together.
# Before 10.1 monster HP / damage grew in a straight line (+11% / +8% a level) while her hits grew with
# level x perks x gear x better weapons, so past ~level 25 everything died in one swing and could barely
# scratch her. Now a small squared term (capped at monster level 41) keeps a monster at her level a
# 2-3 hit fight, about the same number of its hits to drop her (9 early, ~15 late), and kill XP grows so
# minutes per level stop running away. Levels 1-10 are within ~10% of before, so old saves feel the same.
# --balcheck prints the before/after table (time-to-kill, hits-to-die, dance blast, kills and minutes per
# level) at several levels and regions, plus replays and elites, then quits.
class_name Balance
extends RefCounted

const SQ_CAP := 40                     # the squared term stops growing at monster level 41

static func _sq(M: int) -> float: return float(mini(maxi(0, M - 1), SQ_CAP)) ** 2

static func mob_hpm(M: int) -> float: return 1.0 + .11 * (M - 1) + .0025 * _sq(M)
static func mob_dmm(M: int) -> float: return 1.0 + .08 * (M - 1) + .002 * _sq(M)
static func mob_xpm(M: int) -> float: return 1.0 + .04 * (maxi(1, M) - 1)        # kill XP keeps up with xp_for
static func lira_m(M: int) -> float: return 1.0 + .02 * (maxi(1, M) - 1)          # purses too
static func skill_m(L: int) -> float: return 1.0 + .025 * (maxi(1, L) - 1)        # flat skills (dance, bite, splash, bass)

# ---------------------------------------------------------------- --balcheck
# a typical Torii at level L: the weapon tier she'd have by then, perks spread over the fighting ones,
# one roll each of damage / armour / HP on her gear (Items._stat_roll), the same stat math as Stats
static func _build(L: int) -> Dictionary:
	var WT := [[1, 26.0, .45], [10, 34.0, .4], [18, 52.0, .5], [26, 66.0, .45], [34, 80.0, .5]]   # katana .. terlik/sunblade
	var w: Array = WT[0]
	for t in WT: if L >= int(t[0]): w = t
	var kes := mini(5, L / 8); var kri := mini(4, L / 10); var day := mini(5, L / 8); var zir := mini(4, L / 10)
	var r := 0 if L < 5 else (1 if L < 20 else (2 if L < 30 else 3))
	var gd := (.03 + .016 * r + .0018 * L) if L >= 3 else 0.0
	var ga := (.02 + .012 * r + .0008 * L) if L >= 6 else 0.0
	var gh := (12 + 10 * r + 2.2 * L) if L >= 6 else 0.0
	var post30 := maxi(0, int(floor((L - 30) / 5.0)))
	var dm := (1.0 + Stats.DMG_PER_LV * (L - 1) + post30 * .05) * (1.0 + .12 * kes) * (1.0 + gd)
	return {"wd": w[1], "cd": w[2], "dm": dm, "crit": .03 + .06 * kri, "hp": 100.0 + 12 * (L - 1) + 40 * day + gh,
		"def": (1.0 - minf(.6, .07 * zir)) * (1.0 - minf(.6, ga))}

static func _row(L: int, z: int, new: bool, base: Dictionary, rep := false, elite := false) -> Dictionary:
	var M := L + z
	var b := _build(L)
	var hpm := mob_hpm(M) if new else 1.0 + .11 * (M - 1)
	var dmm := mob_dmm(M) if new else 1.0 + .08 * (M - 1)
	var mhp: float = base["hp"] * hpm * (3.0 if elite else 1.0) * (1.5 if rep else 1.0)
	var md: float = base["dmg"] * dmm * (1.7 if elite else 1.0) * (1.25 if rep else 1.0) * b["def"]
	var hit: float = b["wd"] * b["dm"] * (1.0 + b["crit"] * .8)
	var hits := ceili(mhp / hit)
	var ttk: float = hits * b["cd"] * 1.15
	var xpk: float = base["xp"] * (mob_xpm(M) if new else 1.0) * (4.0 if elite else 1.0) * clampf(1.0 + .12 * (M - L), .5, 2.0) * (1.0 + .1 * (L - 1))
	var need := float(SaveBridge.xp_for(L))
	var kpm := 60.0 / (ttk + 5.0)                       # a swing-fight plus ~5 s finding the next one
	var skill: float = 36.0 * b["dm"] * (skill_m(L) if new else 1.0) / mhp
	return {"hp": mhp, "hits": hits, "ttk": ttk, "htd": ceili(b["hp"] / maxf(1.0, md)), "dance": skill, "kpl": need / xpk,
		"mpl": need / xpk / kpm, "xpm": xpk * kpm}

static func check() -> void:
	var E: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/missions/missions.json"))["enemies"]
	var n := 0; var base := {"hp": 0.0, "dmg": 0.0, "xp": 0.0}
	for k in E:
		var s: Dictionary = E[k]
		if s.get("boss", false) or s.get("mini", false): continue
		n += 1
		for f in base: base[f] += float(s.get(f, 0))
	for f in base: base[f] /= maxf(1, n)
	print("BALCHECK avg street monster: %d HP, %d dmg, %d XP (%d kinds)" % [base["hp"], base["dmg"], base["xp"], n])
	print("BALCHECK  lv zone | BEFORE: mobHP hits ttk  toDie dance%% kills/lv min/lv XP/min | AFTER: mobHP hits ttk  toDie dance%% kills/lv min/lv XP/min")
	var bad := 0
	var cases := []
	for L in [1, 5, 10, 15, 20, 25, 30, 35, 39, 45]:
		for z in [0, 1, 3]: cases.append([L, z, "", false, false])
	for L in [10, 20, 39]:
		cases.append([L, 0, "replay", true, false]); cases.append([L, 0, "elite", false, true])
	for c in cases:
		var o := _row(c[0], c[1], false, base, c[3], c[4]); var w := _row(c[0], c[1], true, base, c[3], c[4])
		print("BALCHECK %3d  z%d %-6s| %6.0f %3d %4.1fs %4d %5.0f %7.0f %6.1f %6.0f | %6.0f %3d %4.1fs %4d %5.0f %7.0f %6.1f %6.0f" % [c[0], c[1], c[2],
			o["hp"], o["hits"], o["ttk"], o["htd"], o["dance"] * 100, o["kpl"], o["mpl"], o["xpm"],
			w["hp"], w["hits"], w["ttk"], w["htd"], w["dance"] * 100, w["kpl"], w["mpl"], w["xpm"]])
		# fair at every level: a plain monster at her level is a 2-4 hit fight she survives 8+ of its hits in
		if c[2] == "" and c[1] == 0 and (w["hits"] < 2 or w["hits"] > 4 or w["htd"] < 8 or w["htd"] > 20 or w["dance"] < .3): bad += 1
	# 10.9: the two new ones (Dr. Oktagonaopus is a miniboss: a long fight; Mishka Mushka die fast but come in 3-4s)
	# and Sniff, which took Cocktail Splash's slot with the same 25 x skill_m damage (+ the pull and push)
	for k in ["okto", "mishka"]:
		var st: Dictionary = Enemy.NEW_STATS[k]
		for L in [5, 10, 20, 39]:
			var w := _row(L, 0, true, st)
			var sn: float = 25.0 * _build(L)["dm"] * skill_m(L) / w["hp"]
			print("BALCHECK new %-6s lv%2d | HP %6.0f hits %3d ttk %5.1fs toDie %3d | sniff %3.0f%% of its HP" % [k, L, w["hp"], w["hits"], w["ttk"], w["htd"], sn * 100])
			if k == "mishka" and (w["hits"] > 3 or w["htd"] < 15): bad += 1
			if k == "okto" and (w["hits"] < 8 or w["hits"] > 30 or w["htd"] < 6): bad += 1
	print("BALCHECK bad=%d" % bad)
