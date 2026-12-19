# Rule checks that need a running game (2026-12-16 bug review). Appended to main.gd by run.ps1. Ends with RULES_OK or RULES_FAIL.
# Run from the project folder:  & .\tools\run.ps1 -Harness tools\rules.gd
var _rf := 0
var _rbad := []


func _rc(ok: bool, what: String) -> void:
	if not ok:
		_rbad.append(what)


func _roffer(mon: String) -> Array:
	return job_offers.filter(func(o): return o["monster"] == mon)


func _rm(nm: String) -> Dictionary: # a member by name
	return mercs.filter(func(x): return x["name"] == nm)[0]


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
	# a trade leaves only when the gold covers every good together
	for k in PRODUCTS:
		backroom[k] = 0
	for id in displays:
		for b in displays[id]["blocks"]:
			b["units"] = 0
	_recount()
	var tj := {"id": 9001, "monster": "tr_meadow_bed", "count": 1, "reward": trade_worth("tr_meadow_bed"), "party": [mercs[0]["id"]]}
	job_offers.append(tj)
	var full := 8 * buy_cost("herb") + 6 * buy_cost("bread")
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
	# making costs gold: 20% of the price, goods it is made from bought too; a hunt costs none (2026-12-16)
	for k in MATERIALS:
		materials[k] = 50
	wallet = craft_cost("jelly_candy") - 1.0
	_rc(makeable("jelly_candy") == 0, "no gold, nothing made")
	wallet = 10.0
	_spend_one("jelly_candy")
	_rc(wallet == 9.0 and materials["jelly"] == 48, "a 젤리 사탕 costs 1G and its jelly")
	var rec: Array = learned_recipes.duplicate()
	learned_recipes.append("salve")
	wallet = 4.0
	_rc(makeable("salve") == 1, "연고: 2G to make, 2G of 약초")
	_spend_one("salve")
	_rc(wallet == 0.0, "연고 costs 4G in all")
	learned_recipes.assign(rec)
	_rc(not gem_can_make("hit_1"), "보석 needs gold too")
	var free_j := {"id": 9002, "monster": "slime", "count": 2, "reward": 100, "party": [mercs[0]["id"]]}
	job_offers.append(free_j)
	_dispatch_party(free_j)
	_rc(not free_j in job_offers and wallet >= 0.0, "a hunt leaves with an empty purse")
	jobs.clear()
	mercs[0]["state"] = "idle"
	wallet = 100000.0
	# 강화 counts when comparing gear
	var m: Dictionary = mercs[1]
	m["lv"] = rank_to_lv(4)
	_lv_stats(m)
	m["gear_slots"] = {"body": "body_meadow"}
	m["uses"] = {"body": 10}
	m["plus"] = {"body": 9}
	unlocked_regions.assign(REGIONS.keys())
	_rc(forge_put(0, role_of(m["sprite"]), "body_forest") and not forge_put(0, 1, "wpn_meadow"), "a piece goes on the 마네킹, a weapon only on its 직업's")
	_merc_buy_gear(m)
	_rc(part_plus(m, "body") == 9, "+9 is not swapped for a weaker new piece")
	m["plus"] = {"body": 0}
	_merc_buy_gear(m)
	_rc(worn(m, "body") == "body_forest", "a better piece is still bought")
	# revived members go back to their party, unless the place was filled
	var sl: Dictionary = _roffer("slime")[0]
	var v: Dictionary = mercs[2]
	v["auto_revive"] = true
	assign_party(sl["id"], v["id"])
	_merc_dies_member(v, sl)
	_rc(v["id"] in job_party(sl), "자동 부활 returns to the party")
	v["auto_revive"] = false
	_merc_dies_member(v, sl)
	for nm in ["태오", "지아", "민수"]: # 힐러 · 마법사 · 기사
		assign_party(sl["id"], _rm(nm)["id"])
	_rc(not assign_party(sl["id"], _rm("레온")["id"]), "one 기사 a party")
	_rc(assign_party(sl["id"], _rm("하준")["id"]) and role_of(merc_by_id(job_party(sl)[0])["sprite"]) == 0, "four, in 직업 order")
	revive(fallen.size() - 1, true)
	_rc(job_party(sl).size() == PARTY_MAX and not v["id"] in job_party(sl), "a filled place stays filled")
	# a party waits for [출동], then repeats; a new party waits again (2026-12-16)
	var gj := {"id": 9050, "monster": "slime", "count": 4, "reward": 10, "party": []}
	job_offers.append(gj)
	wallet = 5000.0
	mercs[5]["state"] = "idle"
	_rc(assign_party(9050, mercs[5]["id"]), "a member joins")
	for i in 40:
		await get_tree().process_frame
	_rc(gj in job_offers and not gj["go"], "no [출동], no trip")
	mercs[5]["state"] = "idle" # may have gone shopping meanwhile
	set_go(9050, true)
	for i in 40:
		mercs[5]["state"] = "idle" if gj in job_offers else mercs[5]["state"]
		await get_tree().process_frame
	_rc(not gj in job_offers and find_request(9050) != null, "[출동] sends the party")
	var out_j: Dictionary = find_request(9050)
	_return_to_offer(out_j)
	_rc(find_request(9050)["go"], "back home, it goes again")
	unassign_party(9050, mercs[5]["id"])
	assign_party(9050, mercs[5]["id"])
	_rc(not find_request(9050)["go"], "a new party waits")
	job_offers.erase(find_request(9050))
	mercs[5]["state"] = "idle"
	# 의뢰마다 장비 세트: 위험 · 대비 칸 · 갈아입기 (2026-12-16)
	upgrades["forge_size"]["level"] = 1
	_sync_forge_blueprints()
	for part in GEAR_PARTS:
		for r in ROLES.size():
			forge_put(0, r, part_key(part, 3, r))
			forge_put(1, r, part_key(part, 1, r))
	for k in MATERIALS:
		materials[k] = 200
	var w: Dictionary = mercs[5]
	var wr := role_of(w["sprite"])
	w["lv"] = rank_to_lv(4)
	_lv_stats(w)
	var cs := {"id": 9100, "monster": "cave_spider", "count": 4, "reward": 50, "party": [w["id"]]}
	job_offers.append(cs)
	_merc_buy_gear(w)
	_rc(party_guard([w], cs) == 0.0, "a 광산 set guards nothing against 독")
	var bad := job_survival_avg(cs)
	w["plus"]["body"] = 2
	var fur: int = materials["fur"]
	set_job_set(9100, 1)
	var good := job_survival_avg(cs, "", dressed_party(cs))
	_rc(good > bad + 0.25, "the card shows the picked set's 생존률")
	_rc(materials["fur"] == fur and worn(w, "body") == "body_mine", "the preview changes nothing")
	# 보석: cut, merge, set, move
	materials["gem"] = 2
	_rc(not gem_make("hit_1"), "two 원석 cut nothing")
	materials["gem"] = 27
	for i in 9:
		gem_make("hit_1")
	_rc(gem_free("hit_1") == 9 and materials["gem"] == 0, "3 원석 each")
	_rc(forge_gem(1, wr, "head", "hit_1") and gem_free("hit_1") == 8, "a set 보석 is not free")
	_rc(gem_make("hit_2") and gem_make("hit_2") and not gem_make("hit_2") and gem_free("hit_1") == 2, "merging leaves the set one alone")
	_rc(forge_gem(1, wr, "head", "hit_2") and gem_free("hit_1") == 3 and gem_make("hit_2"), "swapped out, it can merge")
	for part in GEAR_PARTS:
		forge_gem(1, wr, part, "hit_2")
	_rc(gem_free("hit_2") == 0 and not forge_gem(0, wr, "head", "hit_2"), "one 보석, one place")
	var best := job_survival_avg(cs, "", dressed_party(cs))
	_merc_buy_gear(w)
	_rc(is_equal_approx(party_trait([w], cs), 1.0) and best > good + 0.15, "three matching 보석 answer the 특징")
	print("cave_spider: 광산 ", snappedf(bad, 0.01), " 초원 ", snappedf(good, 0.01), " +보석 ", snappedf(best, 0.01))
	_rc(party_guard([w], cs) == 3.0 and materials["fur"] == fur - 4, "the party wears the hunt's set")
	_merc_buy_gear(w)
	_rc(materials["fur"] == fur - 4, "a worn set is not bought twice")
	forge_gem(1, wr, "head", "")
	_merc_buy_gear(w)
	_rc(w["gems"]["head"] == "" and w["gems"]["body"] == "hit_2", "the 보석 follow the 마네킹")
	var ore: int = materials["ore"]
	set_job_set(9100, 0)
	_merc_buy_gear(w)
	_rc(materials["ore"] == ore and w["plus"]["body"] == 2 and w["gems"]["body"] == "", "back to the old set: from the bag, 강화 kept, its own sockets")
	materials["fur"] = 0
	w["bag"] = {}
	set_job_set(9100, 1)
	_merc_buy_gear(w)
	_rc(worn(w, "body") == "body_mine" and w["gems"]["body"] == "", "no materials: leaves in what they wear, without the 보석")
	_rc(hazard_item(cs) == "elixir_meadow" and party_guard([w], {"monster": "cave_spider", "guard": true}) == 1.0, "the 엘릭서 answers the hazard: one 칸")
	w["bag"] = {"body": [{"key": "body_meadow", "uses": 4, "plus": 1}]}
	save_game()
	var back: Dictionary = _read_save(SAVE_PATH)
	_rc(int(back["job_offers"].filter(func(o): return int(o["id"]) == 9100)[0]["set"]) == 1, "the set is saved")
	_rc(_load_bag(back["mercs"].filter(func(x): return int(x["id"]) == int(w["id"]))[0]["bag"])["body"][0] == {"key": "body_meadow", "uses": 4, "plus": 1}, "the bag is saved")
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
	# a 조합판 save (forge_v 2): cell lists become the piece of their main region; 보석 and sockets survive a save
	_rc(forge_blueprints[1][wr]["gems"].get("body", "") == "hit_2" and int(gems["hit_2"]) == 3 and forge_blueprints[1][wr]["head"] == "head_meadow", "마네킹 and 보석 load back")
	var old: Dictionary = _read_save(SAVE_PATH)
	old["forge_v"] = 2
	old.erase("gems")
	old["forge_blueprints"] = [{"weapon": ["ore", "gem", "fur"], "head": ["ice", "ice", "ice", "", "ice"], "body": ["scale", "scale", "scale", "scale", "ore", "ore"]}]
	old["mercs"] = [old["mercs"][0].duplicate(true)]
	old["mercs"][0].erase("gems")
	old["mercs"][0]["gear_slots"] = {"weapon": ["pelt", "silk", "ore"]}
	old["mercs"][0]["uses"] = {"weapon": 13}
	old["mercs"][0]["plus"] = {"weapon": 2}
	old["mercs"][0]["bag"] = {"head": [{"cells": ["bone", "bone", "bone", "ore", "ore"], "uses": 5, "plus": 1}]}
	f = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(old))
	f.close()
	mercs.clear()
	job_offers.clear()
	load_game()
	var om: Dictionary = mercs[0]
	_rc(worn(om, "weapon") == role_weapon("wpn_forest", role_of(om["sprite"])) and om["uses"]["weapon"] == 13 and om["plus"]["weapon"] == 2 and om["bag"]["head"][0] == {"key": "head_mine", "uses": 5, "plus": 1}, "old gear becomes 지역 장비")
	_rc(forge_blueprints[0][0] == {"weapon": "wpn_mine", "head": "", "body": "body_dragon", "gems": {}} and forge_blueprints[0][1]["weapon"] == "wpn_mine_a" \
		and forge_blueprints[0][3]["body"] == "body_dragon" and gems.is_empty(), "an old 마네킹 becomes a set: every 직업, its own weapon")
	print("RULES_OK" if _rbad.is_empty() else "RULES_FAIL " + str(_rbad))
	game_over = true
	get_tree().quit()
