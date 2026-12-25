

# ---------- test harness: a bot that plays like a player who checks in often ----------
var H_DAYS := int(OS.get_environment("CS_DAYS")) if OS.get_environment("CS_DAYS") != "" else 28 # days to play (CS_DAYS)
const H_BUY := [
	["pub", 1], ["supplier", 2], ["workshop", 1], ["fridge", 1], ["stamina_lab", 1],
	["inn", 1], ["supplier", 4], ["elixir_lab", 1], ["trade", 1],
	["auto_shelf", 1],
]
var _h_day := 0
var _h_bought: Array = []
var _h_wallet_lo := 1e9
var _h_every := float(OS.get_environment("CS_EVERY")) # game seconds between the bot's check-ins (0 = always there)
var _h_next := 0.0
# play style (CS_STYLE): spender = spends everything / saver = keeps the next wage + 100 back /
# jobs = board and potions first, no ads / lazy = like spender but only checks in every CS_EVERY seconds
var _h_style := OS.get_environment("CS_STYLE") if OS.get_environment("CS_STYLE") != "" else "spender"
var _h_seed := int(OS.get_environment("CS_SEED")) if OS.get_environment("CS_SEED") != "" else 0
var _h_min_succ := float(OS.get_environment("CS_MIN_SUCC")) if OS.get_environment("CS_MIN_SUCC") != "" else 0.35
var _h_started := false
var _h_prev_t := -1.0
var _h_open_t := 0.0
var _h_empty_t := 0.0
var _h_vis_t := 0.0
var _h_act := {"shop": 0.0, "pub": 0.0, "board": 0.0, "sell": 0.0, "leave": 0.0}
var _h_last_fallen := 0
var _h_deaths_day := 0


func _physics_process(_d: float) -> void:
	if not _h_started:
		_h_started = true
		if _h_seed > 0:
			seed(_h_seed)
		Engine.time_scale = 20.0
		_h_prev_t = game_time
		_h_last_fallen = fallen.size()
		print("STYLE ", _h_style)
		print("COND days=%d every=%.0f style=%s seed=%d min_succ=%.2f" % [H_DAYS, _h_every, _h_style, _h_seed, _h_min_succ])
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
		var ranks := mercs.map(func(m): return "%d," % m["lv"])
		print("D%02d sales=%d/%d in=%d out=%d clean=%d rep=%d(%s) wallet=%d lo=%d served=%d missed=%d stolen=%d | shop %d, %s | %s | mercs %s | buy %s" % [
			r["day"], r["sales"], r["goal"], r.get("income", 0), r.get("spend", 0), 0, reputation, rank_name(), wallet, _h_wallet_lo, r["served"], r["missed"], r["stolen"], shop, ", ".join(ex),
			" ".join(reg), "".join(ranks), " ".join(_h_bought)])
		var empty_pct := int(round(_h_empty_t / _h_open_t * 100.0)) if _h_open_t > 0.0 else 0
		var avg_vis := _h_vis_t / _h_open_t if _h_open_t > 0.0 else 0.0
		var visits := int(r.get("visits", 0))
		var stay_avg := _h_vis_t / float(visits) if visits > 0 else 0.0
		var act_tot := maxf(0.001, _h_vis_t)
		print("ALIVE empty=%d avg=%.2f stay=%.1f visits=%d missed=%d deaths=%d jobs=%d shop=%d pub=%d board=%d sell=%d leave=%d" % [
			empty_pct, avg_vis, stay_avg, visits, int(r.get("missed", 0)), _h_deaths_day, int(r.get("jobs", 0)),
			int(round(_h_act["shop"] / act_tot * 100.0)), int(round(_h_act["pub"] / act_tot * 100.0)),
			int(round(_h_act["board"] / act_tot * 100.0)), int(round(_h_act["sell"] / act_tot * 100.0)),
			int(round(_h_act["leave"] / act_tot * 100.0))])
		_h_open_t = 0.0
		_h_empty_t = 0.0
		_h_vis_t = 0.0
		_h_deaths_day = 0
		for ak in _h_act:
			_h_act[ak] = 0.0
		var jb := {}
		for j in jobs:
			jb[job_region(j).left(3)+"/"+str(j["state"]).left(4)] = jb.get(job_region(j).left(3)+"/"+str(j["state"]).left(4), 0) + 1
		var ofr := {}
		for o in job_offers:
			ofr[job_region(o).left(3)] = ofr.get(job_region(o).left(3), 0) + 1
		print("JOBS ", jb, " OFFERS ", ofr)
		print("AUDIT ", audit, " lv=", rep_level(), " last=", last_audit.get("passed", "-"))
		var pr := []
		var ap := audit_progress()
		for pk in ap:
			pr.append("%s=%d" % [pk, int(round(ap[pk] * 100.0))])
		print("PROMO ", " ".join(pr))
		print("REC ", records, " TROPHY ", trophies)
		print("RELIC ", relics, " research=", research_lv)
		_h_bought = []
		_h_wallet_lo = 1e9
	if game_over or day_of(game_time) > H_DAYS:
		print("END day=%d over=%s wallet=%d cleared=%s rep=%d" % [day_of(game_time), game_over, wallet, game_cleared, reputation])
		var lv_s := []
		for k in upgrades:
			if lv(k) > 0:
				lv_s.append("%s%d" % [k, lv(k)])
		print("UPG ", " ".join(lv_s))
		for m in mercs:
			print("MERC %s lv=%d hp=%d atk=%d pw=%.0f wins=%d fails=%d spent=%d set=%s+%s uses=%s %s" % [m["name"], m["lv"], m["hp"], m["atk"],
				merc_power(m), m.get("wins", 0), m.get("fails", 0), m.get("spent", 0), [part_tier(m, "weapon"), part_tier(m, "head"), part_tier(m, "body")], m.get("plus", {}), m.get("uses", {}), m["trait"]])
		var sold := []
		for k in sold_all:
			sold.append("%s:%d/%dG" % [k, sold_all[k][0], sold_all[k][1]])
		print("SOLD ", " ".join(sold))
		print("MATS ", materials)
		print("LEARNED ", learned_recipes, " dishes ", dishes)
		set_physics_process(false)
		get_tree().quit()
		return
	var dt := maxf(0.0, game_time - _h_prev_t)
	_h_prev_t = game_time
	if fallen.size() > _h_last_fallen:
		_h_deaths_day += fallen.size() - _h_last_fallen
	_h_last_fallen = fallen.size()
	var hr := hour_of(game_time)
	if dt > 0.0 and quest != 0 and hr >= 6.0 and hr < LAST_ENTRY:
		_h_open_t += dt
		var vis := 0
		for c in customers:
			if c.get("type", "") == "returner" or c.get("state", "") == "sleep":
				continue
			vis += 1
			var st: String = c.get("state", "")
			if st in ["browse", "linger", "queue", "sad"]:
				_h_act["shop"] += dt
			elif st in ["to_pub", "pub", "pub_eat", "pub_exit", "to_inn"]:
				_h_act["pub"] += dt
			elif st in ["board", "inspect"]:
				_h_act["board"] += dt
			elif st in ["to_sell", "sell"]:
				_h_act["sell"] += dt
			else:
				_h_act["leave"] += dt
		if vis == 0:
			_h_empty_t += dt
		_h_vis_t += vis * dt
	_h_wallet_lo = minf(_h_wallet_lo, wallet)
	if game_time >= _h_next:
		_h_next = game_time + _h_every
		for i in 12 if _h_every > 0.0 else 1: # a check-in does everything it can afford
			_bot()


func _h_best_success(j: Dictionary) -> float:
	var best := 0.0
	for m in mercs:
		if m["state"] != "post":
			best = maxf(best, job_success(m, j))
	return best


func _bot() -> void:
	quest_saw["mat"] = true # bots do not open panel tabs; avoid stalling at quest 8
	var reserve := float(daily_wages()) # today's wages kept back
	if _h_style == "saver":
		reserve = daily_wages() * 7 + 100.0
	# --- hire: nobody joins free (12-20); the dearest applicant the purse covers, new ones when none is in reach ---
	if mercs.size() < MEMBER_CAP[rep_level()]:
		var can := applicants.filter(func(a): return wallet >= hire_cost(a) + reserve)
		can.sort_custom(func(a, b): return hire_cost(a) > hire_cost(b))
		if not can.is_empty() and hire_merc(str(can[0]["name"])):
			_h_bought.append("HIRE")
		elif applicants.is_empty() and wallet >= REROLL_FEE + reserve and reroll_applicants():
			_h_bought.append("REROLL")
	# --- jobs (party assignment) ---
	var reqs := (job_offers + jobs).filter(func(q): return not is_trade(q) or trade_ready(q))
	reqs.sort_custom(func(a, b):
		var as_s: bool = region_grade(job_region(a)) >= GRADES.size() - 1
		var bs_s: bool = region_grade(job_region(b)) >= GRADES.size() - 1
		if as_s != bs_s:
			return not as_s
		return int(a["reward"]) > int(b["reward"]))
	for o in reqs:
		if _h_best_success(o) < _h_min_succ:
			for mid in job_party(o):
				unassign_party(o["id"], mid)
			continue
		var sup := ""
		for s in POTION_TIERS:
			if have_unit(s) >= supply_count(o):
				sup = s
		if hazard_item(o) != "" and have_unit(hazard_item(o)) >= supply_count(o):
			sup = hazard_item(o)
		if _h_style == "saver" and wallet < reserve and job_party(o).is_empty():
			continue
		edit_job(o["id"], sup, true, "stamina3")
		var cap := PARTY_MAX
		var cur := job_party(o)
		if cur.size() < cap:
			var cands := mercs.filter(func(m):
				if m["id"] in cur:
					return false
				var mj = merc_job(m["id"])
				return mj == null or (region_grade(job_region(o)) < GRADES.size() - 1 and region_grade(job_region(mj)) >= GRADES.size() - 1))
			cands.sort_custom(func(a, b): return merc_power(a) > merc_power(b))
			for m in cands:
				if job_party(o).size() >= cap:
					break
				assign_party(o["id"], m["id"])
		if not job_party(o).is_empty() and not o.get("go", false):
			set_go(o["id"], true)
	# --- revive: a real player brings back the fallen when short-handed or with spare gold (cheapest first) ---
	if fallen.size() > 0:
		var best := -1
		for i in fallen.size():
			if fallen[i].has("merc") and (best < 0 or revive_cost(fallen[i]) < revive_cost(fallen[best])):
				best = i
		if best >= 0 and (mercs.size() < 8 or wallet >= reserve + revive_cost(fallen[best]) + 150.0) and revive(best):
			_h_last_fallen = fallen.size()
			_h_bought.append("REVIVE")
	# --- regions ---
	for k in REGIONS:
		if not region_open(k) and region_ready(k) and wallet >= REGIONS[k]["unlock"]:
			unlock_region(k)
			_h_bought.append("REGION:" + k)
	var saving := 1e9 # gold is the currency of regions, upgrades and research: only small buys while a region waits
	for k in REGIONS:
		if not region_open(k) and region_ready(k):
			saving = minf(saving, REGIONS[k]["unlock"] * 0.15)
	# --- upgrades: first affordable one in priority order; small buys only while saving for a region ---
	var order: Array = H_BUY
	if _h_style == "jobs": # workshop/potions/trade first
		order = [["workshop", 1], ["fridge", 1], ["stamina_lab", 1], ["elixir_lab", 1], ["trade", 1]] + H_BUY
	for e in order:
		var uk: String = e[0]
		if not upgrades.has(uk) or uk in RANK_GIFTS:
			continue
		var u: Dictionary = upgrades[uk]
		if u["level"] < mini(e[1], u["max"]) and upgrade_open(uk) and wallet >= cost(u) and cost(u) <= saving \
				and not (uk in UPGRADE_PARENT and lv(UPGRADE_PARENT[uk]) == 0):
			var before := lv(uk)
			buy(uk)
			if lv(uk) > before:
				_h_bought.append("%s%d" % [uk, lv(uk)])
				break
	# --- research (recipes first) ---
	for k in UPGRADED:
		if not k in learned_recipes and region_open(UPGRADED[k]["region"]) and wallet >= recipe_gold_cost(k) + 200:
			if learn_recipe(k):
				_h_bought.append("rec:" + k)
				break
	var rk := RESEARCH.keys()
	rk.sort_custom(func(p, q): return p.begins_with("r_") and not q.begins_with("r_"))
	for k in (rk if saving > 1e8 else []):
		if start_research(k):
			_h_bought.append("res:" + k)
			break
	# --- dishes, crafting, forge ---
	if lv("workshop") > 0:
		for k in craft_keys().filter(func(x): return made_on_sale(x)): # goods made as they sell (not furniture, not bought goods)
			if unlocked(k):
				craft_settings[k]["auto"] = true
				craft_settings[k]["prio"] = 4 if SUPPLY_BONUS.has(k) else 3
		_h_forge()

	_h_inn()
	# --- displays: every unlocked good gets a block; leftover cells get more blocks, round robin ---
	for id in slot_ids():
		var kind := slot_kind(id)
		var g: Vector2i = GRID[kind]
		var blocks: Array = displays[id]["blocks"]
		var choices := slot_choices(id)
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
		if missing.is_empty() and not choices.is_empty():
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


func _h_forge() -> void:
	_sync_forge_blueprints()
	if forge_blueprints.is_empty():
		return
	for r in ROLES.size():
		for part in GEAR_PARTS:
			for t in range(FORGE_REGION_ORDER.size(), 0, -1):
				var k := part_key(part, t, r)
				if unlocked(k):
					if forge_blueprints[0][r][part] != k:
						forge_put(0, r, k)
					break
	for g in ["atk_1", "atk_2", "atk_3"]:
		while gem_can_make(g):
			gem_make(g)
	for r in ROLES.size():
		for part in GEAR_PARTS:
			for g in ["atk_3", "atk_2", "atk_1"]:
				if str(forge_blueprints[0][r]["gems"].get(part, "")) < g and forge_gem(0, r, part, g):
					break


func _h_place(id: String, k: String, g: Vector2i) -> bool:
	var at := find_spot(displays[id]["blocks"], g, k) # one search, not place_block per cell (each re-checks slot_choices)
	return not at.is_empty() and place_block(id, k, at[0], at[1])


# Attic inn (5×5): 4 corner beds + 4 floor decorations; a better piece replaces a worse one.
const H_INN_SPOTS := [[Vector2i(0, 0), true], [Vector2i(4, 0), true], [Vector2i(0, 3), true], [Vector2i(4, 3), true],
	[Vector2i(1, 0), false], [Vector2i(2, 0), false], [Vector2i(1, 2), false], [Vector2i(2, 2), false]]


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
