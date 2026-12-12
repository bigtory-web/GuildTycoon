

# ---------- test harness: a bot that plays like a player who checks in often ----------
var H_DAYS := int(OS.get_environment("CS_DAYS")) if OS.get_environment("CS_DAYS") != "" else 28 # days to play (CS_DAYS)
const H_BUY := [["pub", 1], ["supplier", 4], ["ad", 3], ["fridge", 1], ["workshop", 1], ["appraiser", 1], ["board_size", 3], ["board_appeal", 3], ["pub_tap", 1],
	["pub_tables", 1], ["pub_chairs", 1], ["pub_snack", 1], ["inn", 1], ["sets", 1], ["showcase", 1], 
	["craftsman", 1], ["signature", 1], ["forge", 1], ["inn_rooms", 2], ["pub_bard", 1], ["toilet", 1], ["candle", 1], ["cleaner", 2], ["ad", 10],
	["pub_tap", 3], ["pub_tables", 3], ["pub_chairs", 3], ["appraiser", 3], ["craftsman", 3], ["cleaner", 3], ["forge", 3],
	]
var _h_day := 0
var _h_bought: Array = []
var _h_wallet_lo := 1e9
var _h_every := float(OS.get_environment("CS_EVERY")) # game seconds between the bot's check-ins (0 = always there)
var _h_next := 0.0
# play style (CS_STYLE): spender = spends everything, high bounties / saver = keeps the next wage + 100 back, low bounties /
# jobs = board and potions first, no ads / lazy = like spender but only checks in every CS_EVERY seconds
var _h_style := OS.get_environment("CS_STYLE") if OS.get_environment("CS_STYLE") != "" else "spender"
const H_BOUNTY := {"spender": 2, "saver": 0, "jobs": 1, "lazy": 1}


func _physics_process(_d: float) -> void:
	if Engine.time_scale != 20.0:
		Engine.time_scale = 20.0
		print("STYLE ", _h_style)
	if game_over or day_of(game_time) > H_DAYS:
		print("END day=%d over=%s wallet=%d cleared=%s rep=%d" % [day_of(game_time), game_over, wallet, game_cleared, reputation])
		var lv_s := []
		for k in upgrades:
			if lv(k) > 0:
				lv_s.append("%s%d" % [k, lv(k)])
		print("UPG ", " ".join(lv_s))
		for m in mercs:
			print("MERC %s rank=%s hp=%d atk=%d pw=%.0f wins=%d fails=%d spent=%d set=%s+%s uses=%s %s" % [m["name"], MERC_RANKS[m["rank"]], m["hp"], m["atk"],
				merc_power(m), m.get("wins", 0), m.get("fails", 0), m.get("spent", 0), m.get("gear", {}), m.get("set_plus", 0), m.get("set_uses", 0), m["trait"]])
		var sold := []
		for k in sold_all:
			sold.append("%s:%d/%dG" % [k, sold_all[k][0], sold_all[k][1]])
		print("SOLD ", " ".join(sold))
		print("MATS ", materials)
		print("LEARNED ", learned_recipes, " frags ", recipe_frags, " dishes ", dishes)
		set_physics_process(false)
		get_tree().quit()
		return
	_h_wallet_lo = minf(_h_wallet_lo, wallet)
	if game_time >= _h_next:
		_h_next = game_time + _h_every
		for i in 12 if _h_every > 0.0 else 1: # a check-in does everything it can afford
			_bot()
	if not receipts.is_empty() and receipts[-1]["day"] != _h_day:
		var r: Dictionary = receipts[-1]
		_h_day = r["day"]
		var shop := 0
		for k in r["sold"]:
			shop += r["sold"][k][1]
		var ex := []
		for k in r["extra"]:
			ex.append("%s %d" % [k, r["extra"][k]])
		var reg := []
		for k in unlocked_regions:
			reg.append("%s:%s%d" % [k.left(3), GRADES[region_grade(k)], int(region_progress[k]["pct"])])
		var ranks := mercs.map(func(m): return MERC_RANKS[m["rank"]])
		print("D%02d sales=%d/%d in=%d clean=%d rep=%d(%s) wallet=%d lo=%d served=%d missed=%d stolen=%d | shop %d, %s | %s | mercs %s | buy %s" % [
			r["day"], r["sales"], r["goal"], r.get("income", 0), cleanliness(), reputation, rank_name(), wallet, _h_wallet_lo, r["served"], r["missed"], r["stolen"], shop, ", ".join(ex),
			" ".join(reg), "".join(ranks), " ".join(_h_bought)])
		if r.has("exam"):
			print("EXAM D%d %s medal=%d score=%d need=%d" % [r["day"], r["exam"]["kind"], r["exam"]["medal"], r["exam"]["score"], r["exam"]["need"]])
		var jb := {}
		for j in jobs:
			jb[job_region(j).left(3)+"/"+str(j["state"]).left(4)] = jb.get(job_region(j).left(3)+"/"+str(j["state"]).left(4), 0) + 1
		var ofr := {}
		for o in job_offers:
			ofr[job_region(o).left(3)] = ofr.get(job_region(o).left(3), 0) + 1
		print("JOBS ", jb, " OFFERS ", ofr)
		print("AUDIT ", audit, " lv=", rep_level(), " last=", last_audit.get("passed", "-"))
		print("REC ", records, " TROPHY ", trophies)
		print("RELIC ", relics, " garrison=", garrison, " honor=", honor, " research=", research_lv)
		_h_bought = []
		_h_wallet_lo = 1e9


func _h_best_success(j: Dictionary) -> float:
	var best := 0.0
	for m in mercs:
		if m["state"] != "post":
			best = maxf(best, job_success(m, j))
	return best


func _bot() -> void:
	var reserve := next_payment() * (1.0 if days_until_due() <= 3 else 0.0) + bounty_owed() # the whole wage kept back in its last three days
	if _h_style == "saver":
		reserve = next_payment() + 100.0 + bounty_owed()
	# --- jobs ---
	for o in job_offers.duplicate(): # hunts stay on the map: the bot turns [자동 게시] on for the winnable ones and places them
		if _h_best_success(o) < 0.35:
			if o.get("auto", false):
				set_job_auto(o["id"], false)
			continue
		var sup := ""
		for s in POTION_TIERS:
			if backroom[s] >= supply_count(o):
				sup = s
		if int(backroom.get(hazard_item(o), 0)) >= supply_count(o): # the region's elixir beats a plain potion
			sup = hazard_item(o)
		if _h_style == "saver" and wallet < reserve and not o.get("auto", false): # no new bounties while the wage is not safe
			continue
		edit_job(o["id"], bounty_presets(o["reward"])[H_BOUNTY.get(_h_style, 1)], sup, true, "stamina3")
		set_job_auto(o["id"], true)
		if not place_job(o["id"], free_board_slot(job_size(o))): # the board is full: a poster of a region already at S makes room
			var old := jobs.filter(func(q): return q["state"] == "posted" and region_grade(job_region(q)) >= GRADES.size() - 1)
			if region_grade(job_region(o)) < GRADES.size() - 1 and not old.is_empty():
				cancel_job(old[0]["id"], false)
				place_job(o["id"], free_board_slot(job_size(o)))
	# --- revive: a real player brings back the fallen before anything else (cheapest first) ---
	if fallen.size() > 0 and mercs.size() < 3:
		var best := -1
		for i in fallen.size():
			if fallen[i].has("merc") and (best < 0 or int(fallen[i]["rank"]) < int(fallen[best]["rank"])):
				best = i
		if best >= 0 and revive(best):
			_h_bought.append("REVIVE")
	# --- regions ---
	for k in REGIONS:
		if not region_open(k) and region_ready(k) and honor >= REGIONS[k]["unlock"]:
			unlock_region(k)
			_h_bought.append("REGION:" + k)
	var saving := 1e9 # honor is the currency of regions, upgrades and research: only small buys while a region waits
	for k in REGIONS:
		if not region_open(k) and region_ready(k):
			saving = minf(saving, REGIONS[k]["unlock"] * 0.15)
	for k in (unlocked_regions if saving > 1e8 else []):
		for n in ["visit", "fee", "loot", "cheap"]:
			if buy_region_node(k, n):
				_h_bought.append("%s.%s" % [k.left(3), n])
	# --- upgrades: first affordable one in priority order; small buys only while saving for a region ---
	var order: Array = H_BUY + [["ad", 99]]
	if _h_style == "jobs": # the board first, no ads
		order = [["board_size", 3], ["board_appeal", 3], ["fridge", 1], ["workshop", 1]] + H_BUY.filter(func(e): return e[0] != "ad")
	for e in order:
		var u: Dictionary = upgrades[e[0]]
		if u["level"] < mini(e[1], u["max"]) and upgrade_open(e[0]) and honor >= cost(u) and cost(u) <= saving \
				and not (e[0] in UPGRADE_PARENT and lv(UPGRADE_PARENT[e[0]]) == 0):
			buy(e[0])
			_h_bought.append("%s%d" % [e[0], lv(e[0])])
			break
	# --- garrisons: one spare A/S member per region, then the 개척 nodes ---
	# before 용의 둥지 S: only the BRANCH_GOAL branches, one member each, so A/S members stay for the dragon jobs
	var dragon_done: bool = region_progress["dragon"]["grade"] >= GRADES.size() - 1
	var staffed := GARRISON.keys().filter(func(k): return not garrison_members(k).is_empty()).size()
	for r in GARRISON:
		var room: bool = garrison_members(r).size() < branch_cap(r) if dragon_done else garrison_members(r).is_empty() and staffed < BRANCH_GOAL
		if garrison_open(r) and room:
			for mm in mercs.filter(func(x): return x["state"] == "idle" and x["rank"] >= GARRISON_MIN_RANK):
				if send_garrison(mm["id"], r):
					_h_bought.append("gar:" + r)
					staffed += 1
					break
		for n in (["dev_cart", "dev_visit", "dev_loot", "dev_fee", "dev_relic"] if saving > 1e8 else []):
			if buy_region_node(r, n):
				_h_bought.append("dev:%s:%s" % [r, n])
	# --- research (recipes first) ---
	var rk := RESEARCH.keys()
	rk.sort_custom(func(p, q): return p.begins_with("r_") and not q.begins_with("r_"))
	for k in (rk if saving > 1e8 else []):
		if start_research(k):
			_h_bought.append("res:" + k)
			break
	# --- dishes, crafting ---
	if lv("workshop") > 0:
		for k in craft_keys():
			if unlocked(k):
				var gear: bool = PRODUCTS[k].has("gear")
				var wanted: bool = not gear or mercs.any(func(m): return gear_fits(k, m["rank"], part_tier(m, PRODUCTS[k].get("gear", ""))))
				craft_settings[k]["auto"] = wanted
				craft_settings[k]["prio"] = 4 if SUPPLY_BONUS.has(k) else 2 if gear else 3
		if lv("signature") > 0 and signature == "" and not learned_recipes.is_empty():
			set_signature(learned_recipes[-1])
	_h_inn()
	# --- displays: every unlocked good gets a block; leftover cells get more blocks, round robin ---
	for id in slot_ids():
		var kind := slot_kind(id)
		var g: Vector2i = GRID[kind]
		var blocks: Array = displays[id]["blocks"]
		var choices := slot_choices(id)
		if kind == "rack":
			choices = choices.filter(func(k): return mercs.any(func(m): return gear_fits(k, m["rank"], part_tier(m, PRODUCTS[k].get("gear", "")))))
			for i in range(blocks.size() - 1, -1, -1):
				if not blocks[i]["key"] in choices and blocks[i]["units"] == 0:
					remove_block(id, i)
		var missing := choices.filter(func(k): return not displayed(k))
		for k in missing:
			if not _h_place(id, k, g):
				# no room: take out a duplicate block to make space
				var counts := {}
				for b in blocks:
					counts[b["key"]] = counts.get(b["key"], 0) + 1
				for i in range(blocks.size() - 1, -1, -1):
					if counts[blocks[i]["key"]] > 1:
						remove_block(id, i)
						break
				_h_place(id, k, g)
		if kind != "rack" and missing.is_empty() and not choices.is_empty():
			var counts := {}
			for k in choices:
				counts[k] = 0
			for sid in slot_ids():
				for b in displays[sid]["blocks"]:
					if counts.has(b["key"]):
						counts[b["key"]] += 1
			var order_k := choices.duplicate()
			order_k.sort_custom(func(a, b): return counts[a] < counts[b])
			for k in order_k:
				if _h_place(id, k, g):
					break
		var c := style_cost(id)
		if c > 0 and _h_style in ["spender", "lazy"] and wallet - c >= reserve + 400 and c <= saving:
			upgrade_style(id)
			_h_bought.append("style")


func _h_place(id: String, k: String, g: Vector2i) -> bool:
	for y in g.y:
		for x in g.x:
			if place_block(id, k, Vector2i(x, y)):
				return true
	return false


# Attic inn: 4 beds standing over the back two rows (top-down, 2026-12-11), 4 decorations in front; a better piece replaces a worse one, made when the smith is free.
const H_INN_SPOTS := [[Vector2i(0, 0), true], [Vector2i(1, 0), true], [Vector2i(2, 0), true], [Vector2i(3, 0), true],
	[Vector2i(0, 2), false], [Vector2i(1, 2), false], [Vector2i(2, 2), false], [Vector2i(3, 2), false]]


func _h_inn() -> void:
	for r in inn_room_count():
		for s in H_INN_SPOTS:
			var cur := -1
			for b in inn_rooms[r]["blocks"]:
				if Vector2i(b["x"], b["y"]) == s[0]:
					cur = FURNITURE[b["key"]]["appeal"]
			var made := _h_inn_best(s[1], true, s[0])
			if made != "" and FURNITURE[made]["appeal"] > cur:
				inn_place(r, made, s[0])
			elif crafting["product"] == "":
				var want := _h_inn_best(s[1], false, s[0])
				if want != "" and FURNITURE[want]["appeal"] > cur and craft_one(want):
					_h_bought.append("furn:" + want)


func _h_inn_best(bed: bool, made: bool, at: Vector2i) -> String:
	var best := ""
	for k in FURNITURE:
		if FURNITURE[k]["bed"] == bed and furn_cell_ok(k, at) and (int(furniture.get(k, 0)) > 0 if made else furniture_open(k)) \
				and (best == "" or FURNITURE[k]["appeal"] > FURNITURE[best]["appeal"]):
			best = k
	return best
