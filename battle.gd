extends Control
# 전투 화면 (12-19 사용자 28-2 "의뢰 눌러 크게 보기", 29-2 "1:1구조", "얼굴아이콘으로만 대결하는 구조 텍스트 전투느낌"):
# a party that is out against one big monster (12-20), faces only, the blows written below one line each.
# Watch only. Everything is worked out from the job's elapsed time, so it can be opened and closed at any moment,
# and the fight always ends the way the job does (main.roll_win, rolled with the same 성공률 when the party leaves).
# The numbers are the game's own: a hit is the member's 공격, the monster has monster_stats() 생명력 · 공격.

signal closed

const HIT_SHOW := 0.8    # seconds a number floats
const SWING := 0.25      # seconds a face leans in before its blow, and back after
const LINE := 18.0       # height of a log line
const LOG_LINES := 4     # 12-20 사용자: "텍스트 로그는 4칸까지 정도만 해도 충분"
const FACE := Rect2(19, 16, 26, 26) # a member's face in frame 0 (as on the 길드원 list)
const FIGHT := 0.2       # the last part of a trip that is the fight, the rest is the way there (12-20 사용자: 10시간이면 8시간은 가고 승부는 짧게)
const ROAD := 14.0       # px the land slides by per second on the way (12-21 사용자: "화면이 멈춰보여")
const STEP_TIME := 0.5   # seconds between the steps a walking face takes
const MIN_HIT := 0.3     # no more than about three hits a second; a hopeless party's blows are bundled

var main: Node
var job_id := -1
var plan := {}     # what _plan worked out for the run being watched
var ended := false # that run is over: the result stays up until the party leaves again
var end_t := 0.0


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP


func watch(id: int) -> void:
	job_id = id
	plan = {}
	ended = false


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		closed.emit()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or job_id < 0:
		return
	var j = main.find_request(job_id)
	var out: bool = j != null and j.get("state", "") == "taken"
	if not plan.is_empty() and not ended and (not out or _run_key(j) != plan["key"]):
		ended = true
		end_t = 0.0
	if ended:
		end_t += delta
	if out and (plan.is_empty() or (ended and end_t > 2.5)): # the same request sets off again by itself
		plan = _plan(j)
		ended = false
	if not plan.is_empty() and not ended:
		plan["e"] = clampf(plan["T"] - float(j["t"]), 0.0, plan["T"])
	queue_redraw()


static func _run_key(j: Dictionary) -> String:
	return "%d|%d" % [int(j["id"]), int(j.get("runs", 0))]


func _plan(j: Dictionary) -> Dictionary:
	var S = main.get_script()
	var ms: Array = j.get("crew", []).map(func(id): return main.merc_by_id(int(id))).filter(func(m): return m != null)
	var heroes := ms.map(func(m):
		var st: Vector2i = S.merc_eff(m)
		return {"name": m["name"], "tex": main.sprites[m["sprite"]], "hp": st.x, "atk": maxi(st.y, 1),
			"skill": S.SKILLS.get(m.get("skill", ""), {}).get("name", ""), "dmg": S.skill_dmg(m)})
	var md: Dictionary = S.MONSTERS[j["monster"]]
	var st: Vector2i = S.monster_stats(j["monster"])
	var won: bool = main.roll_win(j) # first: it also sets hp0 and fall
	var p := plan_fight(heroes, maxi(1, roundi(st.x * float(j.get("hp0", 1.0)))), 1, float(j.get("t0", S.job_time(j))), won,
		st.y, hash(_run_key(j)), S.SKILL_EVERY, float(j.get("fall", 0.0)))
	p["mfull"] = st.x
	var face := "res://art/monsters/face_%s.png" % j["monster"]
	p.merge({"key": _run_key(j), "e": 0.0, "heroes": heroes, "name": md["name"],
		"mon": load(face if ResourceLoader.exists(face) else "res://art/monsters/%s.png" % j["monster"])})
	return p


# How one run goes: n monsters of mhp each, evenly over T seconds. A losing party falls somewhere along the row.
static func plan_fight(heroes: Array, mhp: int, n: int, T: float, win: bool, matk: int, seed_: int, every := 4, fall := 0.0) -> Dictionary: # fall: the share of a 문지기 a losing party takes off (0 = by luck)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var units := float(n) if win else fall if fall > 0.0 else n * rng.randf_range(0.35, 0.85)
	var before := ceilf(units) - 1.0 # beaten whole
	var d := T / (before + 1.0 - FIGHT * (1.0 - (units - before))) # seconds per monster; a losing party falls within its last fight, not on the way
	var raw := {"hits": 1, "every": every, "atks": heroes.map(func(h): return float(h["atk"])), "dmgs": heroes.map(func(h): return float(h.get("dmg", 0)))}
	var hits := 0
	var left := mhp
	while left > 0: # blow by blow: the 스킬 ones count more
		left -= mon_damage(raw, 0, hits)
		hits += 1
	var fight := d * FIGHT
	var shown := clampi(hits, 1, maxi(1, int(fight / MIN_HIT)))
	var up := 1.0 # fewer blows shown than needed: each shows bigger
	if shown < hits:
		up = maxf(1.0, mhp / range(shown).reduce(func(t, k): return t + mon_damage(raw, 0, k), 0.0))
	var full: float = heroes.reduce(func(t, h): return t + h["hp"], 0.0)
	var loss := minf(full * 0.9, matk * hits * n) if win else full # a blow for each of our hits; a lucky win ends with 10% left
	var blows := clampi(ceili(loss / maxf(matk, 1.0) / units), 1, maxi(1, shown - 1)) # each takes its 공격, so they are as many as that needs (12-20)
	var p := {"T": T, "n": n, "win": win, "units": units, "d": d, "fight": fight, "walk": d - fight, "hits": shown, "mhp": mhp, "full": full,
		"atks": heroes.map(func(h): return h["atk"] * up), "every": every,
		"dmgs": heroes.map(func(h): return h.get("dmg", 0) * up), "blows": blows, "loss": loss}
	p["all_blows"] = maxi(1, _blows_by(p, T))
	return p


static func hit_at(p: Dictionary, k: int) -> float: # when our k-th hit on a monster lands, from the start of its turn
	return p["walk"] + (k + 0.5) / p["hits"] * p["fight"]


static func blow_at(p: Dictionary, k: int) -> float: # and the monster's k-th
	return p["walk"] + (0.25 if p["hits"] == 1 else (k + 1.0) / (p["blows"] + 1.0)) * p["fight"]


static func _blows_by(p: Dictionary, e: float) -> int: # blows the party has taken after e seconds
	var i := int(e / p["d"])
	var u: float = e - i * p["d"]
	var now := 0
	while now < p["blows"] and blow_at(p, now) <= u:
		now += 1
	return i * int(p["blows"]) + now


static func party_hp(p: Dictionary, blows: int) -> int:
	return int(round(p["full"] - p["loss"] * minf(1.0, blows / float(p["all_blows"]))))


static func is_skill(p: Dictionary, i: int, k: int) -> bool: # the 2nd, 6th, 10th … blow of each member carries their 스킬
	var t: int = i * int(p["hits"]) + k
	var n: int = p["atks"].size()
	return (t / n) % int(p["every"]) == 1 and p["dmgs"][t % n] > 0


static func mon_damage(p: Dictionary, i: int, k: int) -> int: # our k-th hit on the i-th monster: the members take turns
	var h: int = (i * int(p["hits"]) + k) % p["atks"].size()
	return maxi(1, int(round(p["atks"][h] + (p["dmgs"][h] if is_skill(p, i, k) else 0.0))))


static func mon_hp(p: Dictionary, i: int, landed: int) -> int:
	if landed >= p["hits"]:
		return 0
	var hp: int = p["mhp"]
	for k in landed:
		hp -= mon_damage(p, i, k)
	return maxi(hp, 1)


# The newest `most` things that have happened by then, newest first: [kind, i-th monster, k-th blow].
static func events(p: Dictionary, i: int, u: float, most: int) -> Array:
	var out := []
	for m in range(i, maxi(i - most, 0) - 1, -1):
		var now := u if m == i else INF
		var turn := []
		for k in p["hits"]:
			turn.append([hit_at(p, k), "hit", m, k])
		for k in p["blows"]:
			turn.append([blow_at(p, k), "blow", m, k])
		turn.append([hit_at(p, p["hits"] - 1) + 0.01, "down", m, 0])
		turn = turn.filter(func(t): return t[0] <= now)
		turn.sort_custom(func(x, y): return x[0] > y[0])
		for t in turn:
			if out.size() >= most:
				return out
			out.append(t.slice(1))
	return out


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.13, 0.09, 0.07))
	if plan.is_empty():
		return
	var p := plan
	var log_h := LOG_LINES * LINE + 8.0
	var top := minf(size.y - 10.0 - log_h, 188.0) # the painting keeps its own 180 px: a taller box is all log
	var box := Rect2(10, top, size.x - 20, size.y - 10.0 - top)
	var floor_y := box.position.y - 14.0 # the faces stand here
	var e: float = p["T"] if ended else p["e"]
	var i := mini(int(e / p["d"]), int(p["n"]) - 1)
	var u: float = e - i * p["d"]
	var there: bool = ended or u >= p["walk"] - 0.4 # until then only the party is on the screen
	_backdrop(Rect2(0, 0, size.x, box.position.y - 8.0), minf(u, p["walk"] - 0.4) * ROAD)
	var hs: Array = p["heroes"]
	var hits: int = p["hits"]
	var blows: int = p["blows"]
	var landed := 0
	while landed < hits and hit_at(p, landed) <= u:
		landed += 1
	var won: bool = ended and p["win"]
	var fallen: bool = ended and not p["win"]
	var dead: bool = landed >= hits or won
	var gold := Color(0.95, 0.78, 0.4)
	var red := Color(0.9, 0.4, 0.33)

	# bars: ours left, the monster's right
	var half := size.x / 2.0 - 18.0
	var hp := party_hp(p, int(p["all_blows"]) if ended else _blows_by(p, e))
	_bar(Rect2(10, 10, half, 16), hp / maxf(p["full"], 1.0), str(hp), Color(0.35, 0.78, 0.35), false)
	var mh := 0 if dead else mon_hp(p, i, landed)
	if there:
		_bar(Rect2(size.x - 10 - half, 10, half, 16), mh / float(p["mfull"]), str(mh), Color(0.85, 0.3, 0.25), true)

	# the faces: each leans in as it strikes, shakes and flashes as it is struck
	var lean := []
	lean.resize(hs.size())
	lean.fill(0.0)
	var mon_lean := 0.0
	var mon_hurt := 9.0
	var hurt := []
	hurt.resize(hs.size())
	hurt.fill(9.0)
	if not ended:
		for k in hits:
			var dt: float = u - hit_at(p, k)
			var h := (i * hits + k) % hs.size()
			lean[h] = maxf(lean[h], 1.0 - absf(dt) / SWING)
			if dt >= 0.0:
				mon_hurt = minf(mon_hurt, dt)
		for k in blows:
			var dt: float = u - blow_at(p, k)
			var h := (i * blows + k) % hs.size()
			mon_lean = maxf(mon_lean, 1.0 - absf(dt) / SWING)
			if dt >= 0.0:
				hurt[h] = minf(hurt[h], dt)
	var px := 54.0 if size.x >= 360.0 else 42.0 # the 의뢰 tab gives it about 285 px
	var mpx := px * 1.5
	for h in hs.size(): # 기사 nearest the monster
		var x: float = 10.0 + (hs.size() - 1 - h) * (px + 4.0) + lean[h] * 10.0
		var step := 0.0 if there else roundf(5.0 * absf(sin(PI * (Time.get_ticks_msec() / 1000.0 / STEP_TIME + h * 0.4)))) # one after another, not all at once
		_face(Rect2(x, floor_y - px - step, px, px), hs[h]["tex"], FACE, gold, hurt[h], fallen)
	var mx := size.x - 10.0 - mpx - mon_lean * 10.0
	var vs := get_theme_default_font().get_string_size("VS", HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	if there:
		_text(Vector2((10.0 + main.PARTY_MAX * (px + 4.0) + size.x - 10.0 - mpx - vs) / 2.0, floor_y - px / 2.0 + 8.0), "VS", Color(1.0, 0.85, 0.4), 1.0, 22)
	var coming := clampf((u - p["walk"]) / 0.4 + 1.0, 0.0, 1.0) if not ended else 1.0
	if there and not (dead and (won or mon_hurt > 0.5)):
		_face(Rect2(mx + (1.0 - coming) * 100.0, floor_y - mpx, mpx, mpx), p["mon"], Rect2(Vector2.ZERO, p["mon"].get_size()), red, mon_hurt, dead)
	if p["n"] > 1:
		_text(Vector2(size.x / 2.0 + 8.0, 42), "%d/%d" % [int(p["n"]) if won else i + int(dead), p["n"]], Color(0.8, 0.72, 0.6), 1.0, 12)

	# the numbers on the faces
	if not ended:
		for k in range(maxi(landed - 3, 0), landed):
			var dt: float = u - hit_at(p, k)
			if dt < HIT_SHOW:
				_text(Vector2(mx - 26.0, floor_y - px - 2.0 - dt * 24.0), str(mon_damage(p, i, k)), Color(0.55, 0.9, 1.0) if is_skill(p, i, k) else Color(1.0, 0.93, 0.5), 1.0 - dt / HIT_SHOW, 30 if is_skill(p, i, k) else 22)

	# the log: newest at the bottom
	draw_rect(box, Color(0.07, 0.05, 0.04))
	draw_rect(box, Color(0.4, 0.28, 0.16), false, 1.0)
	var y := box.end.y - 7.0
	if ended:
		_row(y, [[str(hp), Color(0.6, 0.95, 0.6)], ["✓" if won else "✗", Color(0.5, 0.95, 0.45) if won else Color(1.0, 0.4, 0.35)]])
		y -= LINE
	if not there:
		draw_string(get_theme_default_font(), Vector2(18, y), "목적지를 향해 걷는 중" + ".".repeat(1 + int(Time.get_ticks_msec() / 500) % 3), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.85, 0.78, 0.68))
	for ev in events(p, i, u, mini(int((y - box.position.y) / LINE), LOG_LINES)):
		match ev[0]:
			"hit":
				var h: int = (ev[1] * hits + ev[2]) % hs.size()
				var sk := is_skill(p, ev[1], ev[2])
				_row(y, [[hs[h]["name"], gold], ["★ " + hs[h]["skill"], Color(0.55, 0.9, 1.0)] if sk else ["→ " + p["name"], Color(0.85, 0.78, 0.68)],
					[str(mon_damage(p, ev[1], ev[2])), Color(0.55, 0.9, 1.0) if sk else Color(1.0, 0.93, 0.5)]])
			"blow":
				var h: int = (ev[1] * blows + ev[2]) % hs.size()
				var nth: int = ev[1] * blows + ev[2]
				_row(y, [[p["name"], red], ["→ " + hs[h]["name"], Color(0.85, 0.78, 0.68)], [str(party_hp(p, nth) - party_hp(p, nth + 1)), Color(1.0, 0.55, 0.5)]])
			"down":
				_row(y, [[p["name"], Color(0.6, 0.52, 0.45)], ["✗", red]])
		y -= LINE


func _backdrop(r: Rect2, gone: float) -> void: # the hunt's region, the same painting the street uses: its bottom part, uncut pixels
	var j = main.find_request(job_id)
	var tex: Texture2D = main.building.get("backdrop_" + main.job_region(j)) if j != null else null
	if tex == null:
		return
	draw_rect(r, Color(0.33, 0.45, 0.55))
	var ts := tex.get_size()
	var from := roundf((ts.x - r.size.x) / 2.0 + gone)
	var n := int(from / ts.x)
	while n * ts.x < from + r.size.x: # one painting after another, every second one mirrored so the edges meet
		var at := Rect2(r.position.x + n * ts.x - from, r.position.y, ts.x, r.size.y)
		draw_set_transform(Vector2(at.position.x + (ts.x if n % 2 else 0.0), at.position.y), 0.0, Vector2(-1.0 if n % 2 else 1.0, 1.0))
		var h := minf(r.size.y, ts.y) # a taller box keeps the plain sky above; a taller source would repeat the painting
		draw_texture_rect_region(tex, Rect2(0, r.size.y - h, ts.x, h), Rect2(0, ts.y - h, ts.x, h), Color(0.75, 0.75, 0.75)) # dimmed: the faces and bars stand out
		n += 1
	draw_set_transform(Vector2.ZERO)


func _face(r: Rect2, tex: Texture2D, src: Rect2, edge: Color, hurt: float, out: bool) -> void:
	if hurt < 0.2:
		r.position.x += 4.0 * sin(hurt * 60.0)
	draw_rect(r, Color(0.24, 0.17, 0.12))
	draw_texture_rect_region(tex, r.grow(-3), src, Color(0.35, 0.33, 0.33) if out else Color(1.0, 0.5, 0.5) if hurt < 0.15 else Color.WHITE)
	draw_rect(r.grow(-1), edge.darkened(0.5) if out else edge, false, 2.0)


func _row(y: float, parts: Array) -> void: # one log line: pieces side by side, the last one at the right end
	var f := get_theme_default_font()
	var x := 18.0
	for n in parts.size():
		if n == parts.size() - 1:
			x = size.x - 18.0 - f.get_string_size(parts[n][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		draw_string(f, Vector2(x, y), parts[n][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, parts[n][1])
		x += f.get_string_size(parts[n][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 6.0


func _text(at: Vector2, text: String, col: Color, a: float, px: int) -> void:
	var f := get_theme_default_font()
	draw_string_outline(f, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 6, Color(0.1, 0.06, 0.04, a))
	draw_string(f, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(col, a))


func _bar(r: Rect2, share: float, text: String, col: Color, right: bool) -> void:
	draw_rect(r.grow(2), Color(0.1, 0.06, 0.04))
	draw_rect(r, Color(0.25, 0.18, 0.14))
	var w := r.size.x * clampf(share, 0.0, 1.0)
	draw_rect(Rect2(r.position.x + (r.size.x - w if right else 0.0), r.position.y, w, r.size.y), col)
	_text(r.position + Vector2(6, 13), text, Color.WHITE, 1.0, 12)
