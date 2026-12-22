# ---------- 의뢰 중심 플레이 봇 (2026-12-22): 고용·파티·상자·장비·상점·훈련장까지 쓰고 하루마다 기록 ----------
var B_DAYS := int(OS.get_environment("PL_DAYS"))
var B_STYLE := OS.get_environment("PL_STYLE") # all / nobox / nogym / bare / lazy
var B_EVERY := float(OS.get_environment("PL_EVERY"))
var b_on := false
var b_next := 0.0
var b_day := 0
var b_prev_t := 0.0
var b_seen_rep := 0
var b_runs := {}      # job key -> true, so 성공률 at the start is counted once
var b_d := {}         # today's counters
var b_mt := {"job": 0.0, "rest": 0.0, "idle": 0.0, "train": 0.0, "wait": 0.0}
var b_reach := {}
var b_relaunch := 0
var b_gym_fill := {}
var b_open_n := {"use": 0, "junk": 0}
var b_first := {}

func _b_zero() -> void:
	b_d = {"win": {}, "lose": {}, "psum": 0.0, "pn": 0, "boxhunt": 0, "boxbuy": 0, "boxG": 0, "use": 0, "junk": 0, "hire": 0, "gymG": 0, "clicks": 0, "solo": 0, "full": 0}

func _physics_process(_x: float) -> void:
	if not b_on:
		b_on = true
		if B_DAYS == 0:
			tb_matrix()
			set_physics_process(false)
			get_tree().quit()
			return
		seed(int(OS.get_environment("PL_SEED")))
		Engine.time_scale = 20.0
		panel.visible = false
		b_prev_t = game_time
		b_seen_rep = reports_unread
		_b_zero()
		print("COND ", TBM, " ", B_STYLE, " seed=", OS.get_environment("PL_SEED"), " every=", B_EVERY)
	var dt := maxf(0.0, game_time - b_prev_t)
	b_prev_t = game_time
	for m in mercs:
		var s: String = m["state"]
		if s == "visit": s = "idle"
		if s == "idle":
			var q = merc_job(m["id"])
			if q != null and q.get("go", false):
				s = "wait" # in a party that cannot leave: a partner rests/trains, or no money
		b_mt[s] = b_mt.get(s, 0.0) + dt
	_b_reports()
	for j in jobs:
		if is_trade(j): continue
		var rk := "%d|%d" % [j["id"], j.get("runs", 0)]
		if not b_runs.has(rk):
			b_runs[rk] = true
			var ms := party_members(j)
			b_d["psum"] += party_success(ms, j)
			b_d["pn"] += 1
			b_d["full" if ms.size() == 3 else "solo"] += 1
	if not receipts.is_empty() and receipts[-1]["day"] != b_day:
		_b_log(receipts[-1])
	if game_over or day_of(game_time) > B_DAYS:
		print("END ", JSON.stringify({"day": day_of(game_time), "over": game_over, "cleared": game_cleared, "wallet": int(wallet), "rank": rank_name(), "reach": b_reach, "style": B_STYLE, "mode": TBM, "stock": b_buys, "party": b_party, "share": _b_share(), "relaunch": b_relaunch, "gym": b_gym_fill, "open": b_open_n, "mats": materials, "bag": gear_bag, "boxes": boxes,
			"mercs": mercs.map(func(m): return {"n": m["name"], "role": role_of(str(m["sprite"])), "lv": m["lv"], "w": m.get("wins", 0), "f": m.get("fails", 0), "tr": [trained(m).x, trained(m).y], "gear": GEAR_PARTS.map(func(p): return worn(m, p)), "pw": int(merc_power(m)), "wage": merc_wage(m)})}))
		set_physics_process(false)
		get_tree().quit()
		return
	if game_time >= b_next:
		b_next = game_time + B_EVERY
		_b_play()

func _b_reports() -> void:
	var n := reports_unread - b_seen_rep
	b_seen_rep = reports_unread
	for r in reports.slice(maxi(0, reports.size() - n)) if n > 0 else []:
		if TRADES.has(r["monster"]): continue
		var md: Dictionary = MONSTERS[r["monster"]]
		var k := "%s%s" % [str(md["region"]).left(2), "B" if md.get("deep", false) else "M" if md.get("mid", false) else ""]
		var w: Dictionary = b_d["win" if r["ok"] else "lose"]
		w[k] = int(w.get(k, 0)) + 1
		if str(r.get("box", "")) != "": b_d["boxhunt"] += 1

func _b_log(r: Dictionary) -> void:
	b_day = r["day"]
	b_fee = absf(float(r["extra"].get("출동비", 0)))
	b_mt["poor"] = 0.0
	if b_day in [3, 8, 14]:
		print("DBG ", b_day, " q=", quest, " res=", research_lv, " aud=", audit, " prog=", audit_progress(), " sets=", menu_sets, " kinds=", _shelved_kinds(), " up=", UPGRADE_FAC.keys().map(func(k): return lv(k) if upgrades.has(k) else -1), " due=", days_until_due(), " disp=", displays.values().map(func(d): return d["blocks"].map(func(b): return b["key"])))
	for k in unlocked_regions:
		if not b_reach.has(k): b_reach[k] = {"open": b_day}
		var g: String = GRADES[region_grade(k)]
		if not b_reach[k].has(g): b_reach[k][g] = b_day
	if not b_reach.has("rank" + rank_name()): b_reach["rank" + rank_name()] = b_day
	var shop := 0
	for k in r["sold"]: shop += r["sold"][k][1]
	var tot := maxf(1.0, b_mt.values().reduce(func(a, v): return a + v, 0.0))
	var mt := {}
	for k in b_mt: mt[k] = int(round(b_mt[k] / tot * 100.0))
	var worn_n := 0
	var tier := 0
	for m in mercs:
		for p in GEAR_PARTS:
			if worn(m, p) != "":
				worn_n += 1
				tier += part_tier(m, p)
	print("DAY ", JSON.stringify({"d": b_day, "rank": rank_name(), "w": int(wallet), "inc": r["income"], "out": r["spend"], "shop": shop, "ex": r["extra"], "reg": unlocked_regions.map(func(k): return "%s%s" % [k.left(2), GRADES[region_grade(k)]]),
		"n": mercs.size(), "lv": mercs.map(func(m): return m["lv"]), "gear": worn_n, "tier": snappedf(tier / maxf(1.0, worn_n), 0.1), "mt": mt, "wage": daily_wages(), "tr": mercs.map(func(m): return trained(m).x + 10 * trained(m).y), "c": b_d}))
	for k in b_mt: b_mt[k] = 0.0
	_b_zero()

func _b_play() -> void:
	quest_saw["mat"] = true
	var ri := unlocked_regions.size()
	var reserve := float(daily_wages() * 2 + (weekly_fee() if days_until_due() <= 3 else 0))
	reserve += 2.0 * b_fee
	if b_poor and wallet > 400.0 + b_fee: b_poor = false
	elif not b_poor and wallet < 120.0: b_poor = true
	# 지역
	for k in REGIONS:
		if not region_open(k) and region_ready(k) and wallet >= REGIONS[k]["unlock"]: unlock_region(k)
	# 고용: 직업마다 같은 수, 파티 수 = 열린 지역 + 1 (최대 4)
	var want := mini(ri + 1, 4) if rep_level() >= 1 else 1
	var cnt := [0, 0, 0]
	for m in mercs: cnt[role_of(str(m["sprite"]))] += 1
	for a in applicants.duplicate():
		var ro := role_of(str(a["sprite"]))
		if cnt[ro] < want and wallet >= hire_cost(a) + (reserve if mercs.size() >= 2 else 0.0):
			if hire_merc(a["name"]):
				cnt[ro] += 1
				b_d["hire"] += 1
	if cnt.min() < want and wallet >= reserve + 500.0 and not applicants.any(func(a): return cnt[role_of(str(a["sprite"]))] < want):
		reroll_applicants()
	# 상점: 상자, 훈련장
	if shop_open():
		if B_STYLE in ["all", "nogym", "lazy"]:
			if TBM in ["shop", "combo", "gate"]: _b_stock(reserve - 2.0 * b_fee)
			else: _b_boxes(reserve - 2.0 * b_fee)
		if B_STYLE in ["all", "nobox", "lazy"]: _b_gym(reserve)
	while not boxes.is_empty():
		var got := open_box(boxes.keys()[0])
		if got == "": break
		_b_wear()
		var kept := int(gear_bag.get(got, 0)) == 0
		b_d["use" if kept else "junk"] += 1
		b_open_n["use" if kept else "junk"] += 1
	_b_wear()
	for k in gear_bag.keys():
		while int(gear_bag.get(k, 0)) > 0: shelve_gear(k)
	_b_jobs()
	_b_rest(reserve)

# 가장 세지는 길드원에게 입힘
func _b_wear() -> void:
	var moved := true
	while moved:
		moved = false
		var best := 0.01
		var at := []
		for k in gear_bag:
			if int(gear_bag[k]) <= 0: continue
			var part: String = PRODUCTS[gear_base(k)]["gear"]
			for m in mercs:
				if part == "weapon" and gear_role(k) >= 0 and gear_role(k) != role_of(str(m["sprite"])): continue
				var t := {"hp": m["hp"], "atk": m["atk"], "mag": m.get("mag", 0), "skill": m.get("skill", ""), "trained": m.get("trained", {}), "gear_slots": m["gear_slots"].duplicate()}
				t["gear_slots"][part] = k
				var up := merc_power(t) - merc_power(m)
				if up > best:
					best = up
					at = [m["id"], part, k]
		if not at.is_empty(): moved = equip(at[0], at[1], at[2])

func _b_boxes(reserve: float) -> void:
	# 빈 칸이나 낮은 지역 장비가 남아 있으면 가장 먼 지역 상자를 삼
	var reg: String = FORGE_REGION_ORDER.filter(func(k): return region_open(k))[-1]
	var tier := FORGE_REGION_ORDER.find(reg) + 1
	var need := mercs.any(func(m): return GEAR_PARTS.any(func(p): return part_tier(m, p) < tier or gear_stage(worn(m, p)) == 0))
	if not need: return
	for t in [2, 1, 0]:
		var it := "b:%s@%d" % [reg, t]
		if wallet >= shop_price(it) + reserve + 100.0 and (t < 2 or wallet > shop_price(it) * 2.0):
			var g := shop_price(it)
			if shop_buy(it):
				b_d["boxbuy"] += 1
				b_d["boxG"] += g
			return

func _b_gym(reserve: float) -> void:
	if not gym_open(): return
	for r in 3:
		if not mercs.any(func(m): return role_of(str(m["sprite"])) == r and not train_full(m)): continue
		var g := gym_gain(r)
		var key := "gym_bag" if g.x <= g.y * 6 else "gym_target"
		if g.x + g.y * 10 >= 120: continue
		if wallet < shop_price("g:" + key) + reserve + 300.0: continue
		for y in INN_GRID.y:
			for x in INN_GRID.x:
				if gym_fits(gym_rooms[r]["blocks"], key, Vector2i(x, y)):
					var p := shop_price("g:" + key)
					if shop_buy("g:" + key) and gym_place(r, key, Vector2i(x, y)):
						b_d["gymG"] += p
						b_gym_fill[key] = int(b_gym_fill.get(key, 0)) + 1
					return

func _b_jobs() -> void:
	b_plan = tb_skill() and game_time >= b_plan_t
	if tb_skill() and not b_plan:
		_b_go()
		return
	b_plan_t = game_time + 100.0
	# 직업마다 센 순서로 1조, 2조 … 를 짜고, 조마다 (지역 진행 + 재료 + 상자) 기대값이 가장 큰 토벌로
	var by := [[], [], []]
	for m in mercs: by[role_of(str(m["sprite"]))].append(m)
	for l in by: l.sort_custom(func(a, b): return merc_power(a) > merc_power(b))
	var used := {}
	var hunts := (job_offers + jobs).filter(func(q): return not is_trade(q))
	for t in maxi(maxi(by[0].size(), by[1].size()), by[2].size()):
		var team := []
		for l in by:
			if t < l.size(): team.append(l[t])
		var best = null
		var bs := -INF
		for h in hunts:
			if used.has(h["id"]): continue
			var ps := party_success(team, h)
			var md: Dictionary = MONSTERS[h["monster"]]
			var i := FORGE_REGION_ORDER.find(md["region"])
			var v := 0.0
			for mat in hunt_haul(h["monster"]): v += mat_haul(mat) * int(MATERIALS[mat]["price"])
			if md.get("deep", false): v += BOX_CHANCE * 830.0 * (i + 1)
			if region_grade(md["region"]) < GRADES.size() - 1: v += 120.0 * (i + 1)
			var sc := (ps * v - member_fee(h["monster"]) * team.size()) / (job_time(h) + REST_TIME)
			if tb_gate_need(h["monster"]): sc += (900.0 * (i + 1) * maxf(ps, 0.15)) / (job_time(h) + REST_TIME)
			elif ps < 0.25 and h["monster"] != "slime": sc -= 5.0
			if b_poor and member_fee(h["monster"]) > 0: sc -= 1000.0
			if sc > bs:
				bs = sc
				best = h
		if best == null or bs < -500.0: break
		used[best["id"]] = true
		if tb_skill() and b_plan: team = _b_pick(by, t, best, team)
		var ids := team.map(func(m): return m["id"])
		if job_party(best).size() != ids.size() or not ids.all(func(i): return i in job_party(best)):
			for old in job_party(best): unassign_party(best["id"], old)
			for i in ids: assign_party(best["id"], i)
			b_d["clicks"] += 1
			var pk := "%s:%s" % [best["monster"], " ".join(team.map(func(m): return m["skill"]))]
			b_party[pk] = int(b_party.get(pk, 0)) + 1
	_b_go()

func _b_go() -> void:
	for h in job_offers.duplicate():
		if is_trade(h):
			if not h.get("go", false): set_go(h["id"], true)
		elif b_poor and member_fee(h["monster"]) > 0:
			if h.get("go", false): set_go(h["id"], false)
		elif not job_party(h).is_empty() and not h.get("go", false):
			if int(h.get("go_n", 0)) >= GO_MAX: b_relaunch += 1
			set_go(h["id"], true)

func _b_rest(reserve: float) -> void:
	for uk in UPGRADE_FAC:
		if uk in RANK_GIFTS or not upgrades.has(uk): continue
		var u: Dictionary = upgrades[uk]
		if u["level"] < u["max"] and upgrade_open(uk) and wallet >= cost(u) + reserve: buy(uk)
	for k in UPGRADED:
		if not k in learned_recipes and region_open(UPGRADED[k]["region"]) and wallet >= recipe_gold_cost(k) + reserve + 200: learn_recipe(k)
	for k in RESEARCH:
		if wallet >= research_cost(k) + reserve: start_research(k)
	if lv("workshop") > 0:
		for k in craft_keys():
			if craft_settings.has(k) and PRODUCTS.has(k) and unlocked(k): craft_settings[k]["auto"] = true
	# 호프: 칸마다 비싼 요리부터
	if lv("pub") > 0:
		for s in menu_sets.size():
			menu_set_pick(s)
			var ds := DISHES.keys().filter(func(k): return dish_open(k) and in_season(k) and _b_can(DISHES[k]["needs"]))
			ds.sort_custom(func(a, b): return int(DISHES[a]["price"]) > int(DISHES[b]["price"]))
			for z in ["food", "side", "dessert", "drink"]:
				var c := menu_anchor(z)
				var opts := ds.filter(func(k): return menu_kind(k) == z)
				if not opts.is_empty():
					var k: String = opts[s % opts.size()]
					if menu_board[c] != k: menu_place(c, k)
			if not menu_sets[s]["on"]: menu_set_toggle(s)
	# 여관: 방마다 가장 좋은 침대 하나와 장식
	if shop_open():
		for r in inn_room_count():
			for bed in [true, false]:
				if bed and room_beds(r) > 0 or not bed and inn_rooms[r]["blocks"].size() >= 6: continue
				var fs := FURNITURE.keys().filter(func(k): return FURNITURE[k]["bed"] == bed and furniture_open(k) and wallet >= gold_cost(k) + reserve + 200)
				if fs.is_empty(): continue
				fs.sort_custom(func(a, b): return FURNITURE[a]["appeal"] > FURNITURE[b]["appeal"])
				var done := false
				for y in INN_GRID.y:
					for x in INN_GRID.x:
						if not done and inn_fits(inn_rooms[r]["blocks"], fs[0], Vector2i(x, y)):
							done = true
							if shop_buy("f:" + fs[0]): inn_place(r, fs[0], Vector2i(x, y))
	# 매대: 종류마다 하나씩, 비싼 것부터
	for id in slot_ids():
		var g: Vector2i = GRID[slot_kind(id)]
		var ch := slot_choices(id)
		ch.sort_custom(func(a, b): return int(PRODUCTS[a]["price"]) > int(PRODUCTS[b]["price"]))
		for k in ch:
			if not displayed(k):
				var at := find_spot(displays[id]["blocks"], g, k)
				if not at.is_empty(): place_block(id, k, at[0], at[1])
				elif int(PRODUCTS[k]["price"]) > 20: # 새 비싼 상품 자리: 가장 싼 것을 뺌
					var bl: Array = displays[id]["blocks"]
					var lo := 0
					for i in bl.size():
						if int(PRODUCTS[bl[i]["key"]]["price"]) < int(PRODUCTS[bl[lo]["key"]]["price"]): lo = i
					if not bl.is_empty() and int(PRODUCTS[bl[lo]["key"]]["price"]) * 2 < int(PRODUCTS[k]["price"]): remove_block(id, lo)

		for i in 12: # 남는 자리는 적게 놓인 것부터 한 번 더
			var some := ch.filter(func(k): return not find_spot(displays[id]["blocks"], g, k).is_empty())
			if some.is_empty(): break
			var cnt := {}
			for d in displays.values():
				for b in d["blocks"]: cnt[b["key"]] = int(cnt.get(b["key"], 0)) + 1
			some.sort_custom(func(a, b): return int(cnt.get(a, 0)) < int(cnt.get(b, 0)))
			var at := find_spot(displays[id]["blocks"], g, some[0])
			if not place_block(id, some[0], at[0], at[1]): break

func _b_can(needs: Dictionary) -> bool: # 열린 지역에서 나는 재료로 되는 요리만
	for x in needs:
		if MATERIALS.has(x) and not MONSTERS.keys().any(func(m): return MONSTERS[m]["loot"].has(x) and region_open(MONSTERS[m]["region"]) and not MONSTERS[m].has("season")): return false
	return true

var b_plan := false
var b_poor := false
var b_fee := 0.0
var b_plan_t := 0.0
var b_party := {}
var b_buys := {"n": 0, "G": 0, "roll": 0}
var b_stock := []

# t번째 조: 같은 자리의 사람과 바로 다음 사람을 바꿔 보며 성공률이 가장 높은 조합 (by를 바꿔 다음 조가 남은 사람을 씀)
func _b_pick(by: Array, t: int, job: Dictionary, team: Array) -> Array:
	var best := team
	var bp := party_success(team, job)
	var pools := by.map(func(l): return l.slice(t, t + 3))
	if pools.any(func(l): return l.is_empty()): return team
	for a in pools[0]:
		for b in pools[1]:
			for c in pools[2]:
				var p := party_success([a, b, c], job)
				if p > bp + 0.05:
					bp = p
					best = [a, b, c]
	for i in 3:
		var at: int = by[i].find(best[i])
		if at > t:
			by[i].remove_at(at)
			by[i].insert(t, best[i])
	return best

# 장비를 파는 상점: 여섯 점 진열, [새로 뽑기] 50G (지원자와 같은 방식). 값 = 하 150 · 중 300 · 상 700 × 지역 순번
func _b_new_stock() -> void:
	b_stock = []
	var open := FORGE_REGION_ORDER.filter(func(k): return region_open(k))
	for i in 6:
		var part: String = GEAR_PARTS.pick_random()
		var ri: int = open.size() if randf() < 0.7 else 1 + randi() % open.size()
		var k := gear_key(part_key(part, ri, randi() % 3), [0, 2].pick_random() if part == "weapon" else randi() % 3, _roll([45, 40, 15]))
		b_stock.append(k)

func _b_stock(reserve: float) -> void:
	if b_stock.is_empty(): _b_new_stock()
	var best := 0.0
	var at := ""
	for k in b_stock:
		var g: int = [150, 300, 700][gear_stage(k)] * (gear_grade(k) + 1)
		if wallet < g + reserve + 100.0: continue
		var part: String = PRODUCTS[gear_base(k)]["gear"]
		for m in mercs:
			if part == "weapon" and gear_role(k) != role_of(str(m["sprite"])): continue
			var t := {"hp": m["hp"], "atk": m["atk"], "mag": m.get("mag", 0), "skill": m.get("skill", ""), "trained": m.get("trained", {}), "gear_slots": m["gear_slots"].duplicate()}
			t["gear_slots"][part] = k
			var up := (merc_power(t) / merc_power(m) - 1.0) / g
			if up > best and merc_power(t) > merc_power(m) * 1.05:
				best = up
				at = k
	if at != "":
		var g: int = [150, 300, 700][gear_stage(at)] * (gear_grade(at) + 1)
		wallet -= g
		_add_extra("상점", -g)
		b_stock.erase(at)
		gear_bag[at] = int(gear_bag.get(at, 0)) + 1
		b_buys["n"] += 1
		b_buys["G"] += g
		b_d["boxbuy"] += 1
		b_d["boxG"] += g
		b_d["use"] += 1
	elif wallet > reserve + 1000.0 * unlocked_regions.size():
		wallet -= 50.0
		_add_extra("상점", -50)
		b_buys["roll"] += 1
		_b_new_stock()

# 전투력에서 레벨·장비·훈련이 맡는 몫(%)
func _b_share() -> Dictionary:
	var a := 0.0
	var b := 0.0
	var c := 0.0
	for m in mercs:
		var t := {"hp": m["hp"], "atk": m["atk"], "mag": m.get("mag", 0), "skill": m.get("skill", ""), "gear_slots": {}}
		a += merc_power(t)
		t["trained"] = m.get("trained", {})
		b += merc_power(t)
		c += merc_power(m)
	return {"level": int(a / maxf(c, 1) * 100), "train": int((b - a) / maxf(c, 1) * 100), "gear": int((c - b) / maxf(c, 1) * 100)}
