# Rule checks that need a running game (2026-12-16 bug review). Appended to main.gd by run.ps1. Ends with RULES_OK or RULES_FAIL.
# Run from the project folder:  & .\tools\run.ps1 -Harness tools\rules.gd
var _rf := 0
var _rbad := []


func _rc(ok: bool, what: String) -> void:
	if not ok:
		_rbad.append(what)


func _roffer(mon: String) -> Array:
	return job_offers.filter(func(o): return o["monster"] == mon)


func _physics_process(_d: float) -> void:
	_rf += 1
	if _rf == 5:
		_rules()


func _rules() -> void:
	quest = -1
	reputation = REP_NEED[4]
	honor = 100000
	wallet = 100000.0
	_auto_open()
	for k in MATERIALS:
		materials[k] = 200
	_new_job_offer()
	# a hunt ad opens its hunt at once; moving it keeps the party; taking it off closes the hunt
	game_time = DAY_LENGTH * 0.5
	fest_known["fad_flower_sprite"] = true
	poster_place(0, "fad_flower_sprite", 0)
	await get_tree().process_frame
	_rc(_roffer("flower_sprite").size() == 1, "ad opens the hunt")
	mercs[8]["state"] = "rest" # or the party leaves at once
	mercs[8]["rest_t"] = 1000.0
	_rc(assign_party(_roffer("flower_sprite")[0]["id"], mercs[8]["id"]), "assign to the season hunt")
	poster_remove(0, "ads", 0)
	poster_place(0, "fad_flower_sprite", 1)
	await get_tree().process_frame
	_rc(_roffer("flower_sprite").size() == 1 and merc_job(mercs[8]["id"]) != null, "moving the ad keeps the party")
	poster_remove(0, "ads", 1)
	await get_tree().process_frame
	_rc(_roffer("flower_sprite").is_empty(), "no ad, no hunt")
	# a trade leaves only when the gold covers every good and the bounty together
	for k in PRODUCTS:
		backroom[k] = 0
	for id in displays:
		for b in displays[id]["blocks"]:
			b["units"] = 0
	_recount()
	var tj := {"id": 9001, "monster": "tr_meadow_bed", "count": 1, "reward": trade_worth("tr_meadow_bed"), "party": [mercs[0]["id"]], "bounty_pref": 5}
	job_offers.append(tj)
	var full := 5 + 8 * buy_cost("herb") + 6 * buy_cost("bread")
	wallet = full - 1.0
	_dispatch_party(tj)
	_rc(tj in job_offers and wallet == full - 1.0, "a trade it can't pay for stays")
	wallet = float(full)
	_dispatch_party(tj)
	_rc(not tj in job_offers and wallet == 0.0, "a trade pays for everything")
	jobs.clear()
	mercs[0]["state"] = "idle"
	wallet = 3.0
	_rc(not dish_ready("pudding"), "a dish needs gold for all it buys")
	wallet = 100000.0
	# 강화 counts when comparing gear
	var m: Dictionary = mercs[1]
	m["rank"] = 4
	_rank_stats(m)
	m["gear_slots"] = {"body": forge_fill("body", "pelt")}
	m["uses"] = {"body": 10}
	m["plus"] = {"body": 9}
	forge_blueprints[0]["body"] = forge_fill("body", "ore")
	_merc_buy_gear(m)
	_rc(part_plus(m, "body") == 9, "+9 is not swapped for a weaker new piece")
	m["plus"] = {"body": 0}
	_merc_buy_gear(m)
	_rc(m["gear_slots"]["body"][0] == "ore", "a better piece is still bought")
	# revived members go back to their party, unless the place was filled
	var sl: Dictionary = _roffer("slime")[0]
	var v: Dictionary = mercs[2]
	v["auto_revive"] = true
	assign_party(sl["id"], v["id"])
	_merc_dies_member(v, sl)
	_rc(v["id"] in job_party(sl), "자동 부활 returns to the party")
	v["auto_revive"] = false
	_merc_dies_member(v, sl)
	assign_party(sl["id"], mercs[3]["id"])
	assign_party(sl["id"], mercs[4]["id"])
	revive(fallen.size() - 1, true)
	_rc(job_party(sl).size() == party_cap(sl) and not v["id"] in job_party(sl), "a filled place stays filled")
	# 의뢰마다 장비 세트: 위험 · 대비 칸 · 갈아입기 (2026-12-16)
	upgrades["forge_size"]["level"] = 1
	_sync_forge_blueprints()
	for kind in GEAR_PARTS:
		forge_blueprints[0][kind] = forge_fill(kind, "ore")
		forge_blueprints[1][kind] = forge_fill(kind, "mushroom")
	for k in MATERIALS:
		materials[k] = 200
	var w: Dictionary = mercs[5]
	w["rank"] = 4
	_rank_stats(w)
	var cs := {"id": 9100, "monster": "cave_spider", "count": 4, "reward": 50, "party": [w["id"]]}
	job_offers.append(cs)
	_merc_buy_gear(w)
	_rc(party_guard([w], cs) == 0.0, "an ore set guards nothing against 독")
	var bad := job_survival_avg(cs)
	w["plus"]["body"] = 2
	var mush: int = materials["mushroom"]
	set_job_set(9100, 1)
	var good := job_survival_avg(cs, "", dressed_party(cs))
	print("cave_spider: ore set ", snappedf(bad, 0.01), " mushroom set ", snappedf(good, 0.01))
	_rc(good > bad + 0.3, "the card shows the picked set's 생존률")
	_rc(materials["mushroom"] == mush and w["gear_slots"]["body"][0] == "ore", "the preview changes nothing")
	_merc_buy_gear(w)
	_rc(party_guard([w], cs) == 3.0 and materials["mushroom"] == mush - 14, "the party wears the hunt's set")
	_merc_buy_gear(w)
	_rc(materials["mushroom"] == mush - 14, "a worn set is not bought twice")
	var ore: int = materials["ore"]
	set_job_set(9100, 0)
	_merc_buy_gear(w)
	_rc(materials["ore"] == ore and w["plus"]["body"] == 2, "back to the old set: from the bag, 강화 kept")
	materials["mushroom"] = 0
	w["bag"] = {}
	set_job_set(9100, 1)
	_merc_buy_gear(w)
	_rc(w["gear_slots"]["body"][0] == "ore", "no materials: leaves in what they wear")
	_rc(hazard_item(cs) == "elixir_meadow" and party_guard([w], {"monster": "cave_spider", "guard": true}) == 1.0, "the 엘릭서 answers the hazard: one 칸")
	w["bag"] = {"body": [{"cells": forge_fill("body", "mushroom"), "uses": 4, "plus": 1}]}
	save_game()
	var back: Dictionary = _read_save(SAVE_PATH)
	_rc(int(back["job_offers"].filter(func(o): return int(o["id"]) == 9100)[0]["set"]) == 1, "the set is saved")
	_rc(_load_bag(back["mercs"].filter(func(x): return int(x["id"]) == int(w["id"]))[0]["bag"])["body"][0] == {"cells": forge_fill("body", "mushroom"), "uses": 4, "plus": 1}, "the bag is saved")
	var gifts := []
	for p in REP_NEED.size():
		reputation = REP_NEED[p]
		gifts.append(gift_level("forge_size"))
	_rc(gifts == [0, 0, 1, 2, 3, 3], "세트 2·3·4 at D·C·B급")
	reputation = REP_NEED[4]
	job_offers.erase(cs)
	# a broken save falls back to the one before it, and never replaces it
	wallet = 777.0
	save_game()
	save_game()
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	f.store_string("{")
	f.close()
	wallet = 0.0
	load_game()
	_rc(wallet == 777.0 and not save_good, "broken save: the backup loads")
	save_game()
	_rc(_read_save(SAVE_PATH) is Dictionary and _read_save(SAVE_BAK) is Dictionary, "both files whole after the next save")
	print("RULES_OK" if _rbad.is_empty() else "RULES_FAIL " + str(_rbad))
	game_over = true
	get_tree().quit()
