# ---------- 실험: 턴제 판정 · 스킬 효과 · 보스 누적 · 연속 토벌 ----------
static var TBM := OS.get_environment("PL_MODE") # base shop turn skill raid chain combo
static var tb_left := {}   # 보스 → 남은 체력 비율 (raid)
static var tb_cache := {}
static func tb_on() -> bool: return TBM in ["turn", "skill", "raid", "chain", "combo", "gate"]
static func tb_skill() -> bool: return TBM in ["skill", "raid", "chain", "combo", "gate"]
static func tb_raid() -> bool: return TBM in ["raid", "combo", "gate"]
static func tb_chain() -> bool: return TBM in ["chain", "combo"]
const TB_SWIFT := "swift"
const TB_HARD := "tough"
const TB_HEAVY := "swarm"
static var TB_HP := float(OS.get_environment("PL_HP")) if OS.get_environment("PL_HP") != "" else 0.45
const TB_CHAIN_HP := 0.6  # 연속 토벌: 한 마리는 더 약하고 최대 3마리
const TB_ROUNDS := 60
const TB_SIGMA := 0.22

static func tb_rate(ms: Array, key: String) -> float:
	var h := hash([key, tb_left.get(key, 1.0), ms.map(func(m): return [merc_eff(m), merc_mag(m), m.get("skill", "")])])
	if not tb_cache.has(h):
		if tb_cache.size() > 4000: tb_cache.clear()
		var w := 0
		for i in 24:
			if tb_run(ms, key)["kills"] > 0: w += 1
		tb_cache[h] = clampf(w / 24.0, 0.02, 0.98)
	return tb_cache[h]

static func tb_run(ms: Array, key: String) -> Dictionary: # {kills, left}: 연속 토벌이면 남은 체력으로 다음 마리까지
	var hs := []
	for m in ms:
		var e := merc_eff(m)
		hs.append({"hp": float(e.x), "max": float(e.x), "atk": float(e.y), "mag": float(merc_mag(m)), "sk": str(m.get("skill", "")), "role": role_of(str(m.get("sprite", "shield"))), "dmg": float(skill_dmg(m))})
	hs.sort_custom(func(a, b): return a["role"] < b["role"]) # 기사가 앞
	var kills := 0
	var left := 1.0
	for i in 3 if tb_chain() else 1:
		left = tb_fight(hs, key, float(tb_left.get(key, 1.0)) if i == 0 else 1.0)
		if left > 0.0: break
		kills += 1
	return {"kills": kills, "left": left}

static func tb_fight(hs: Array, key: String, start: float) -> float: # 남은 몬스터 체력 비율 (0 = 잡음)
	var st := monster_stats(key)
	var luck := exp(randfn(0.0, TB_SIGMA)) # 판마다 몬스터가 조금 세거나 약함: 0/100으로 갈리지 않게
	var full := st.x * TB_HP * (TB_CHAIN_HP if tb_chain() else 1.0) * luck
	var hp := full * start
	var trait_: String = MON_TRAIT.get(key, "")
	var sk := tb_skill()
	var weak := 0
	var guard := 0.0 # 파티 보호막
	for t in range(1, TB_ROUNDS):
		var stun := false
		var cover := -1
		var dodge := sk and trait_ == TB_SWIFT # 재빠름: 턴마다 첫 공격을 피함
		for i in hs.size():
			var h: Dictionary = hs[i]
			if h["hp"] <= 0.0: continue
			var pow_ := randf_range(0.6, 1.4) * (2.0 if randf() < 0.1 else 1.0)
			var armor := 0.6 if sk and trait_ == TB_HARD else 1.0 # 단단함: 보통 공격이 덜 들어감
			var hit: float = h["atk"] * pow_
			if not sk:
				hp -= hit + (h["dmg"] if t % SKILL_EVERY == 0 else 0.0)
				continue
			if t % 3 != 0:
				if dodge: dodge = false
				else: hp -= hit * armor
				continue
			match h["sk"]: # 3턴마다 스킬
				"k_hp": stun = true; hp -= hit * armor
				"k_atk": hp -= hit * 3.0 if not dodge else 0.0; dodge = false
				"k_mag": weak = 3; hp -= hit * armor
				"a_hp": cover = i; hp -= hit * armor
				"a_atk": hp -= hit * armor * (2.0 if dodge else 3.0); dodge = false
				"a_mag": hp -= hit + h["mag"] * 1.6
				"m_hp": guard += h["max"] * 0.3; hp -= hit * armor
				"m_atk": stun = true; hp -= hit * 0.6 * armor
				"m_mag": hp -= hit + h["mag"] * 1.6 if not dodge else 0.0; dodge = false
				_: hp -= hit * armor
		if hp <= 0.0: return 0.0
		var alive := range(hs.size()).filter(func(i): return hs[i]["hp"] > 0.0)
		if stun: # 큰 공격 턴도 끊음
			weak = maxi(0, weak - 1)
			continue
		var n := alive.size()
		var blow := st.y * luck
		if sk and trait_ == TB_HEAVY: # 묵직함: 3턴마다 몰아치기
			blow *= 2.4 if t % 3 == 0 else 0.3
		if weak > 0: blow *= 0.6
		weak = maxi(0, weak - 1)
		for _b in n:
			alive = alive.filter(func(i): return hs[i]["hp"] > 0.0)
			if alive.is_empty(): break
			var to: int = cover if cover in alive else alive[0] if randf() < 0.6 else alive.pick_random()
			var d := blow * randf_range(0.6, 1.4) * (0.5 if to == cover else 1.0)
			var g := minf(guard, d)
			guard -= g
			hs[to]["hp"] -= d - g
		if hs.all(func(h): return h["hp"] <= 0.0): break
	return clampf(hp / full, 0.01, 1.0)

# 스킬 조합 27가지가 성공률을 얼마나 바꾸나 (장비 '중' 한 벌, 그 지역 레벨)
static func tb_matrix() -> void:
	for key in MONSTERS:
		if MONSTERS[key].has("season"): continue
		var reg: String = MONSTERS[key]["region"]
		var res := []
		if not key in ["slime", "horn_rabbit", "slime_king", "skeleton", "cave_spider", "dragon"]: continue
		for g in [false, true]:
			var out := []
			for a in ["k_hp", "k_atk", "k_mag"]:
				for b in ["a_hp", "a_atk", "a_mag"]:
					for c in ["m_hp", "m_atk", "m_mag"]:
						var ms := []
						for sk in [a, b, c]:
							var ro: int = SKILLS[sk]["role"]
							var v := merc_stats(int(REGION_LV[reg]))
							var m := {"hp": int(v.x * ROLE_STATS[ro][0]), "atk": int(v.y * ROLE_STATS[ro][1]), "mag": int(v.y * ROLE_STATS[ro][2]), "skill": sk, "sprite": ["shield", "ranger", "candle"][ro], "gear_slots": {}}
							if g:
								for p in GEAR_PARTS: m["gear_slots"][p] = part_key(p, FORGE_REGION_ORDER.find(reg) + 1, ro)
							ms.append(m)
						var j := {"monster": key, "count": job_count(key)}
						var w := 0.0
						if tb_on():
							for i in 40: w += 1.0 if tb_run(ms, key)["kills"] > 0 else 0.0
							w /= 40.0
						else: w = party_success(ms, j)
						out.append([w, "%s %s %s" % [a, b, c]])
			out.sort_custom(func(x, y): return x[0] < y[0])
			res.append("%d~%d (mid %d) best=%s worst=%s" % [int(out[0][0] * 100), int(out[-1][0] * 100), int(out[13][0] * 100), out[-1][1], out[0][1]])
		print("MX ", TBM, " ", key, " ", MON_TRAIT.get(key, "-"), " bare ", res[0], " | gear ", res[1])

# 문지기: C→B 중간 몬스터 1번, B→A 보스 1번, A→S 보스 3번을 잡아야 등급이 오름
func tb_gate_need(key: String) -> bool:
	if TBM != "gate": return false
	var p: Dictionary = region_progress[MONSTERS[key]["region"]]
	var g: int = p["grade"]
	if g < 1 or g > 3 or int(p.get("gk%d" % g, 0)) >= [0, 1, 1, 3][g]: return false
	return MONSTERS[key].get("mid" if g == 1 else "deep", false)

func tb_gate(key: String) -> void: # 이긴 뒤 _add_progress 다음에
	if TBM != "gate": return
	var p: Dictionary = region_progress[MONSTERS[key]["region"]]
	var g: int = p["grade"]
	if g < 1 or g > 3: return
	if tb_gate_need(key): p["gk%d" % g] = int(p.get("gk%d" % g, 0)) + 1
	if int(p.get("gk%d" % g, 0)) < [0, 1, 1, 3][g]: p["pct"] = minf(p["pct"], 99.0)
