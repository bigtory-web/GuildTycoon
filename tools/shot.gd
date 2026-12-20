

# ---------- screenshot harness: a mid-game state, one PNG per panel tab named in CS_TABS ----------
var _s_f := 0
var _s_tabs: PackedStringArray = OS.get_environment("CS_TABS").split(",")
var _s_out: String = OS.get_environment("CS_OUT")
var _s_start := maxi(40, int(OS.get_environment("CS_START"))) # frames to play (at 8x speed) before the first shot


func _physics_process(_d: float) -> void:
	_s_f += 1
	Engine.time_scale = 8.0 if _s_f > 2 and _s_f < _s_start - 20 else 1.0
	if _s_f == 2:
		wallet = 900.0
		reputation = int(OS.get_environment("CS_REP")) if OS.get_environment("CS_REP") != "" else 35 # 115 = B rank (the A gauges)
		audit["gold"] = 12345 # 매출액 toward the next rank
		upgrades["supplier"]["level"] = 4

		quest = -1
		if mercs.is_empty(): # a new guild has nobody (12-20)
			_recruit(MERC_ROSTER[0])
			applicants = applicants.filter(func(a): return a["name"] != mercs[0]["name"])
		for k in ["fridge", "workshop", "pub"]:
			upgrades[k]["level"] = 1
		learned_recipes = ["salve", "sandwich", "scroll2"]
		if OS.get_environment("CS_FOREST") != "":
			unlocked_regions.append("forest")

		_sync_displays()
		for k in PRODUCTS:
			backroom[k] += 5
		for k in MATERIALS:
			materials[k] = 6
		place_block("shelf0", "scroll", Vector2i(1, 0))
		place_block("shelf0", "torch", Vector2i(0, 1))
		place_block("shelf0", "rope", Vector2i(2, 1))
		place_block("shelf0", "bread", Vector2i(1, 2))
		place_block("shelf0", "tent", Vector2i(4, 0))
		place_block("shelf0", "sandwich", Vector2i(2, 3), 1)
		if OS.get_environment("CS_LINES") != "": # line goods, straight and turned
			place_block("shelf0", "rope2", Vector2i(0, 4))
			place_block("shelf0", "torch2", Vector2i(0, 5), 1)
			place_block("shelf0", "jelly_jerky", Vector2i(3, 3), 1)
			place_block("shelf0", "lantern", Vector2i(4, 3))
		if OS.get_environment("CS_GROUP") != "": # 불빛 4 + 음식 2, packed from the top left
			displays["shelf0"]["blocks"].clear()
			for gk in ["bread", "sandwich", "torch", "torch2", "iron_lantern", "frost_lamp"]:
				var done := false
				for gy in 6:
					for gx in 6:
						if not done and fits(displays["shelf0"]["blocks"], GRID["shelf"], gk, Vector2i(gx, gy)):
							displays["shelf0"]["blocks"].append({"key": gk, "x": gx, "y": gy, "r": 0, "units": 0, "discount": 0})
							done = true
		displays["shelf0"]["blocks"][0]["units"] = 3
		displays["shelf0"]["blocks"][1]["discount"] = 20
		displays["shelf0"]["blocks"][2]["units"] = 4
		_recount()
		game_time = DAY_LENGTH * (1.0 + float(OS.get_environment("CS_HOUR")) / 24.0)
		if OS.get_environment("CS_DAY") != "": # e.g. 15 / 29 / 43 for summer / autumn / winter
			game_time += DAY_LENGTH * (int(OS.get_environment("CS_DAY")) - 1)
			today["day"] = day_of(game_time)
		for i in 3:
			_new_job_offer()
		if job_offers.size() > 0:
			for m in mercs.slice(0, 2): # a party on the first hunt: it leaves at once
				assign_party(job_offers[0]["id"], m["id"])
			set_go(job_offers[0]["id"], true)
		if not panel.visible and _s_tabs[0] != "":
			toggle_panel()
	if _s_f == _s_start - 60 and OS.get_environment("CS_MENU") != "": # pub open, a few recipes on the 메뉴판 and this 데코 ("" = none)
		upgrades["pub"]["level"] = 1
		upgrades["workshop"]["level"] = 1
		for k in materials: materials[k] = 20
		for r in ["r_beer", "r_pudding", "r_mead", "r_jelly_snack"]:
			research_lv[r] = 1
			_menu_auto(RESEARCH[r]["dish"])
		menu_place(10, OS.get_environment("CS_MENU"))
		panel.show_left("메뉴판")

	if _s_f == _s_start - 5 and OS.get_environment("CS_PLUS") != "": # the meadow two steps past S, 40 % into the next
		region_progress["meadow"] = {"grade": 4, "pct": 100.0}
	if _s_f == _s_start - 1 and OS.get_environment("CS_JOB") != "": # the posted hunts as "taken" or "returning"
		for j in jobs:
			j["state"] = OS.get_environment("CS_JOB")
			j["t0"] = 100.0
			j["t"] = 60.0
			if OS.get_environment("CS_GOMIX") != "" and not mercs.is_empty(): # every other request: a party and 자동 출동 on
				j["party"] = [mercs[0]["id"]]
				j["go"] = jobs.find(j) % 2 == 0
				if OS.get_environment("CS_GOMIX") == "rest" and jobs.find(j) % 2 == 1: # the other rows: home, their party resting
					j.erase("state")
					mercs[0]["state"] = "rest"
					mercs[0]["rest_t"] = 30.0
		if OS.get_environment("CS_GOMIX") == "rest" and not mercs.is_empty(): # unposted requests: home, the first member resting
			mercs[0]["state"] = "rest"
			mercs[0]["rest_t"] = 30.0
			for o in job_offers:
				o["party"] = [mercs[0]["id"]]
		jobs_version += 1
	if _s_f == _s_start - 4 and OS.get_environment("CS_HUNT") != "" and not job_offers.is_empty(): # the last hunt offer picked on the 의뢰 tab
		var ho: Dictionary = job_offers[-1]
		if OS.get_environment("CS_HUNT") in ["3", "4"]: # the boss hunt of the meadow (4: the red dragon)
			ho = {"id": 970, "monster": "slime_king" if OS.get_environment("CS_HUNT") == "3" else "dragon", "count": 1, "reward": 100}
			job_offers.append(ho)
			jobs_version += 1
		panel.selected_region = job_region(ho)
		panel.map_fold[job_region(ho)] = true
		panel.offer_sel = ho["id"]
		panel.map_offer_mode = true
		if OS.get_environment("CS_HUNT") == "2": # two in the party, the second resting; wallet 5 so the 출동비 shows red
			wallet = 5
			jobs.clear()
			for pm in mercs.slice(0, 2):
				pm["state"] = "idle"
				assign_party(ho["id"], pm["id"])
			mercs[-1]["state"] = "rest"
			mercs[-1]["rest_t"] = 30.0
			if OS.get_environment("CS_WEAR") != "": # the first of them in a head and a body piece
				gear_bag = {"head_meadow@12": 1, "body_meadow@12": 1}
				for mk4 in gear_bag.keys():
					equip(mercs[0]["id"], PRODUCTS[gear_base(mk4)]["gear"], mk4)
		panel.refresh()
	if _s_f == _s_start + 5 and OS.get_environment("CS_HUNT") == "2":
		print("RESTCHK ", mercs.map(func(m): return [m["state"], m.get("rest_t", 0)]), " zz=", panel.side["zzs"].map(func(z): return z[1].visible))
	if _s_f == _s_start - 4 and OS.get_environment("CS_TRADE") != "": # a meadow trade picked on the 의뢰 tab
		var tkeys := ["tr_meadow_bed"]
		for i in 1:
			job_offers.append({"id": 960 + i, "monster": tkeys[i], "count": 1, "reward": trade_worth(tkeys[i])})
		jobs_version += 1
		panel.selected_region = "meadow"
		panel.map_fold["meadow"] = true
		panel.offer_sel = 960
		panel.map_offer_mode = true
		panel.refresh()
	if _s_f == _s_start - 4 and OS.get_environment("CS_TROPHY") != "": # some trophies and a relic won, others part way
		records = {"sold": 2400, "pub": 374, "dish": 12, "craft": 0, "inn": 25}
		trophies = ["shop_1", "shop_2", "inn_1", "rank_1"]
		relics = ["slime"]
		hunts = {"slime": 15, "horn_rabbit": 7}
	if _s_f == _s_start + 1 and OS.get_environment("CS_HAND") != "": # 진열: this good in hand, turned once, ghost at (4,2) (crosses the plank: red)
		panel.refresh()
		panel.palette_key = OS.get_environment("CS_HAND") # after refresh: a good not unlocked here would be dropped
		panel.hold_r = 1
		panel.turn_btn.visible = true
		panel._set_hover(panel.palette_key, Vector2i(4, 2))
	if _s_f == _s_start - 2 and OS.get_environment("CS_SEL") != "": # 창고 [트로피] with this entry picked, scrolled to it
		panel._store_go("길드원", "trophy")
		panel.order_sel = OS.get_environment("CS_SEL")
		panel.refresh()
	if _s_f == _s_start - 1 and OS.get_environment("CS_SEL").begins_with("relic:"):
		panel.order_pane["grid"].get_parent().scroll_vertical = 9999
	if _s_f == _s_start - 4 and OS.get_environment("CS_PUB") != "": # no pub yet: its upgrade picked (it costs 0)
		upgrades["pub"]["level"] = 0
		upgrades["fridge"]["level"] = 0
		panel.upg_group = 0
		panel.upg_pick = "u:pub:1"
	if _s_f == _s_start - 4 and OS.get_environment("CS_UPG") != "": # 연구 row to pick ("u:supplier:2", "g:pub_tables:1", "r:r_stew")
		panel.upg_group = int(OS.get_environment("CS_UGRP")) # which group button
		panel.upg_pick = OS.get_environment("CS_UPG")
		if OS.get_environment("CS_UPG").begins_with("p:"): # a recipe still unlearned, to see its lock / price
			learned_recipes.erase(OS.get_environment("CS_UPG").substr(2))
		panel.refresh()
	if _s_f == _s_start + 20 and OS.get_environment("CS_TIP") != "": # a hover tip opened at x,y (screen coordinates of the window)
		var tp := OS.get_environment("CS_TIP").split(",")
		panel._tip_open(Vector2(float(tp[0]), float(tp[1])), true)
	if _s_f >= _s_start and OS.get_environment("CS_PALSCROLL") != "": # scroll the 진열 goods list
		panel.palette_box.get_parent().scroll_vertical = int(OS.get_environment("CS_PALSCROLL"))
	if _s_f >= _s_start and OS.get_environment("CS_INNSCROLL") != "": # scroll the 여관 piece list
		panel.inn_pane["grid"].get_parent().scroll_vertical = int(OS.get_environment("CS_INNSCROLL"))
	if _s_f >= _s_start and OS.get_environment("CS_SCROLL") != "": # scroll the 영수증 detail column
		panel.today_box.get_parent().get_parent().scroll_vertical = int(OS.get_environment("CS_SCROLL"))
	if _s_f == _s_start - 4 and OS.get_environment("CS_BIG") != "": # long numbers on the 요리 cards
		for k in DISHES:
			dishes[k]["sold"] = 12345
			dishes[k]["set_sold"] = 12345
	if _s_f == _s_start - 4 and OS.get_environment("CS_LOCK") != "": # forest can be bought, mine not yet
		unlocked_regions.assign(["meadow"])
		region_progress["meadow"]["grade"] = REGIONS["forest"]["need"]
		wallet = REGIONS["forest"]["unlock"] + 20
	if _s_f == _s_start - 4 and OS.get_environment("CS_SOME") != "": # some potions in, some none
		for pk in POTION_TIERS + STAMINA_TIERS + HAZARD.values():
			backroom[pk] = 0
		backroom[POTION_TIERS[0]] = 8
		backroom[POTION_TIERS[1]] = 8
		backroom[STAMINA_TIERS[0]] = 3
	if _s_f == _s_start - 6 and OS.get_environment("CS_OPENALL") != "": # every supplier tier and region open, the first goods half-kept
		upgrades["supplier"]["level"] = 9
		for r in REGIONS:
			if not r in unlocked_regions:
				unlocked_regions.append(r)
		backroom["jelly_candy"] = 4
		backroom["jelly_jerky"] = 10
	if _s_f == _s_start - 5 and OS.get_environment("CS_CRAFT") != "": # this good picked in 제작, its kind's tab open
		panel.craft_sel = OS.get_environment("CS_CRAFT")
		panel.craft_cat = panel._craft_kind(panel.craft_sel)
		panel.refresh()
	if _s_f == _s_start - 5 and OS.get_environment("CS_ALCHEMY") != "": # 약제학 at this level, the 체력 물약 picked in 제작
		panel.craft_sel = "potion"
		panel.refresh()
	if _s_f == _s_start - 5 and OS.get_environment("CS_REST") != "" and not mercs.is_empty(): # the first member resting
		mercs[0]["state"] = "rest"
		mercs[0]["rest_t"] = MERC_REST
		mercs[0]["revealed"] = true
		panel.refresh()
	if _s_f == _s_start - 5 and OS.get_environment("CS_HURT") != "" and mercs.size() > 1: # a few 보고서 (✓ and ✗); nobody is hurt any more
		mercs[0]["revealed"] = true
		var mons: Array = MONSTERS.keys()
		for i in 5:
			var good := i % 2 == 0
			_report({"monster": mons[i % mons.size()], "supply": "potion", "supply_n": 2}, good, {"wildherb": 2, "ore": 1} if good else {}, mercs.slice(0, 2), null, "head_meadow" if i == 0 else "")
		gear_bag = {"head_meadow": 2, "wpn_meadow": 1, "wpn_meadow_a": 1, "body_meadow": 1}
		if OS.get_environment("CS_HURT") == "2": # the weapon list open on the first member
			panel.merc_sel = mercs[0]["id"]
			panel.merc_gear = "weapon"
		if OS.get_environment("CS_HURT") == "3": # the first member (resting) selected in 관리, the second out on a request
			panel.merc_sel = mercs[int(OS.get_environment("CS_MSEL")) if OS.get_environment("CS_MSEL") != "" else 0]["id"]
			mercs[1]["state"] = "job"
			mercs[1]["revealed"] = true
		if OS.get_environment("CS_HURT") == "4" and not job_offers.is_empty(): # the party list open on a request while the second member is out on another
			mercs[1]["state"] = "job"
			var po: Dictionary = job_offers[-1]
			panel.selected_region = job_region(po)
			panel.map_fold[job_region(po)] = true
			panel.offer_sel = po["id"]
			panel.map_offer_mode = true
			panel.map_pick = "party"
		if not job_offers.is_empty():
			assign_party(job_offers[-1]["id"], mercs[2]["id"])
			assign_party(job_offers[-1]["id"], mercs[3]["id"])
		for o in job_offers:
			o["won"] = 3
			o["lost"] = 1
		jobs_version += 1
		panel.refresh()
	if _s_f == _s_start - 3 and OS.get_environment("CS_MPAGE") != "": # 길드원 tab page: merc / hire / gear; CS_NOMERC, CS_NOAPP empty a list
		panel.merc_page = OS.get_environment("CS_MPAGE")
		if OS.get_environment("CS_NOMERC") != "":
			mercs.clear()
		if OS.get_environment("CS_NOAPP") != "":
			applicants.clear()
		panel.merc_seen = ""
		panel.refresh()
	if _s_f == _s_start - 6 and OS.get_environment("CS_WINS") != "" and not mercs.is_empty(): # big record numbers
		mercs[0]["wins"] = 123
		mercs[0]["fails"] = 456
	if _s_f == _s_start - 5 and OS.get_environment("CS_GMAKE") != "": # gear pieces: 3 = 진열, 4 = worn (관리), 8 = 장비 보관함, 9 = 관리 with applicants
		upgrades["workshop"]["level"] = 1
		wallet = 900
		for mk in materials:
			materials[mk] = 20
		if OS.get_environment("CS_GMAKE") == "12": # a member out on a request, dressed by real clicks
			gear_bag = {"head_meadow@12": 1, "body_meadow@12": 1}
			mercs[0]["exp"] = 45
			mercs[0]["lv"] = 29
			panel.merc_sel = mercs[0]["id"]
			panel.merc_seen = ""
			panel.refresh()
			return
		if OS.get_environment("CS_GMAKE") == "11": # boxes only: the HUD chip is clicked for real
			wallet = 5000
			boxes = {"meadow@0": 2, "meadow@2": 1}
			return
		if OS.get_environment("CS_GMAKE") == "10": # 상자: real clicks on the list / [열기]
			wallet = 5000
			boxes = {"meadow@0": 2, "meadow@2": 1, "forest@1": 1}
			panel.gear_view = "box"
			panel.merc_page = "gear"
			panel.refresh()
			return
		if OS.get_environment("CS_GMAKE") in ["8", "9"]: # 8 = 장비 보관함 with stars (click [강화]), 9 = 관리 with applicants (click [고용] / [내보내기])
			wallet = 5000
			if OS.get_environment("CS_GMAKE") == "8":
				gear_bag = {"wpn_meadow_m@2": 1, "head_meadow@12": 1, "body_meadow@12": 1, "wpn_meadow_a@0": 2}
				panel.gear_view = "bag"
				panel.merc_page = "gear"
				panel.gear_pick = "body_meadow@12" if OS.get_environment("CS_PICKF") != "" else "head_meadow@12"
			else:
				_roll_applicants(true)
				mercs[0]["hp"] = 1260 # four digits next to the 자동 mark
				for e2 in MERC_ROSTER:
					if mercs.size() < 3 and sprites.has(e2[0]) and not (e2[1] in mercs.map(func(m): return m["name"])) and not (e2[1] in applicants.map(func(ap): return ap["name"])):
						_recruit(e2)
				mercs[1]["state"] = "rest"
				mercs[1]["rest_t"] = 40.0
				panel.merc_sel = mercs[0]["id"]
				panel.merc_seen = ""
			panel.refresh()
			return
		gear_bag = {"wpn_meadow_m@2": 1, "head_meadow@12": 1, "body_meadow@12": 1, "wpn_meadow_a@0": 2} # no crafting any more: the pieces come from 상자
		var g: String = OS.get_environment("CS_GMAKE")
		if g == "3":
			for mk2 in gear_bag.keys().slice(0, 2):
				shelve_gear(mk2, true)
			panel.gear_view = "shop"
		if g == "4" and mercs.size() > 1:
			for mk3 in gear_bag.keys():
				var pt: String = PRODUCTS[gear_base(mk3)]["gear"]
				if pt != "weapon":
					equip(mercs[0]["id"], pt, mk3)
			panel.merc_sel = mercs[0]["id"]
		panel.refresh()
	if _s_f == _s_start + 3 and OS.get_environment("CS_GMAKE") == "11":
		print("CHIPS ", chip_box.get_children().map(func(c): return [c.text, c.get_global_rect()]), " win=", get_window().size, " vp=", get_viewport().get_visible_rect())
	if OS.get_environment("CS_GMAKE") == "11" and _s_f == _s_start + 1: # the HUD chip: its own press signal (a tap on it does not arrive in this harness)
		chip_box.get_child(chip_box.get_child_count() - 1).pressed.emit()
	if OS.get_environment("CS_GMAKE") == "11" and _s_f in [_s_start + 8, _s_start + 40]:
		print("HUDCLICK f=", _s_f - _s_start, " chip=", chip_box.get_child(chip_box.get_child_count() - 1).text.length(), " page=", panel.merc_page, " view=", panel.gear_view, " vis=", panel.visible, " tab=", panel.tabs.current_tab, " worn=", mercs[0].get("gear_slots"), " st=", mercs[0]["state"], " boxes=", boxes, " bag=", gear_bag, " got=", panel.box_got)
	if _s_f == _s_start + 9 and OS.get_environment("CS_GMAKE") in ["8", "9", "10", "11", "12"]:
		print("GEARCLICK bag=", gear_bag, " shop=", gear_shop, " wallet=", wallet, " mercs=", mercs.size(), " apps=", applicants.map(func(a): return a["name"]), " boxes=", boxes, " got=", panel.box_got, " pick=", panel.gear_pick, " app=", panel.merc_app)
	if _s_f == _s_start - 5 and OS.get_environment("CS_POT") != "": # every potion in the warehouse
		for pk in POTION_TIERS + STAMINA_TIERS + HAZARD.values():
			backroom[pk] = 5
	if _s_f == _s_start - 1 and OS.get_environment("CS_SLEEP") != "" and not customers.is_empty(): # one guest asleep behind the inn door
		customers[0]["state"] = "sleep"
		customers[0]["bed"] = 0
	if _s_f == _s_start - 4 and OS.get_environment("CS_FEST") != "": # poster parts made, some on the spring poster; "2" = one picked
		upgrades["workshop"]["level"] = 1
		upgrades["fridge"]["level"] = 1
		for k in FEST_PARTS:
			furniture[k] = 3
		for p in [["fband_1", null], ["fad_flower_sprite", 0], ["fad_flowertea", 1], ["fdeco_wreath", 0], ["fdeco_ribbon", 1], ["fdeco_wreath", 3]]:
			poster_place(0, p[0], p[1])
		panel._show_page("행사")
		if OS.get_environment("CS_FEST") == "3": # a poster part picked on 제작
			panel.craft_sel = "fad_flower_sprite"
		if OS.get_environment("CS_FEST") == "2":
			panel.fest_sel = "d0"
		if OS.get_environment("CS_FEST") == "4": # the spring festival running, the map open on the meadow
			game_time += DAY_LENGTH * (fest_next_day(0) - day_of(game_time))
			_sync_fest_hunts()
			print("season hunts posted: ", jobs.filter(func(j): return MONSTERS[j["monster"]].has("season")).size() if not jobs.is_empty() else 0)
			panel.selected_region = "meadow"
			panel.map_fold["meadow"] = true
		panel.refresh()
	if _s_f == _s_start - 5 and OS.get_environment("CS_INN") != "": # the attic built with three rooms, a few pieces made and placed; "2" = one piece picked
		upgrades["inn"]["level"] = 1
		upgrades["inn_rooms"]["level"] = 2
		furniture = {"bed_straw": 2, "deco_plant": 3, "deco_candle": 1}
		inn_place(0, "bed_straw", Vector2i(0, 0))
		inn_place(0, "deco_plant", Vector2i(1, 0))
		if OS.get_environment("CS_INN") == "4": # every piece in the pile, to see the whole list
			for fk in FURNITURE:
				furniture[fk] = furniture.get(fk, 0) + 2
		if OS.get_environment("CS_INN") == "2":
			panel.inn_sel = 0
	if _s_f == _s_start - 6 and OS.get_environment("CS_BATTLE") != "": # a hunt with its party out: the list row / the face opens the 전투 화면 (CS_BATTLE=1 selected, 2 not selected)
		var bo = null
		for o in job_offers + jobs:
			if not is_trade(o) and o.get("state", "") == "taken" and bo == null:
				bo = o
		if bo != null:
			panel.selected_region = job_region(bo)
			panel.map_fold[job_region(bo)] = true
			if OS.get_environment("CS_BATTLE") == "1":
				panel.offer_sel = bo["id"]
				panel.map_offer_mode = true
			panel.refresh()
	if (_s_f == _s_start + 9 or _s_f == _s_start + 45) and OS.get_environment("CS_BATTLE") != "":
		var bj = find_request(panel.offer_sel)
		print("BATTLE f=", _s_f - _s_start, " go=", jobs.map(func(o): return o.get("go")), " out=", bj != null and bj.get("state", "") == "taken", " open=", panel.battle_id, " vis=", panel.battle_view.visible, " go=", bj.get("go") if bj != null else "-")
	if _s_f == _s_start - 4 and OS.get_environment("CS_NEWF") != "": # the 12-19 quarter-view pieces: the sofa (ㄴ) in hand, put down by real clicks
		upgrades["inn"]["level"] = 1
		inn_rooms[0]["blocks"] = []
		furniture = {"bed_straw": 2, "deco_sofa": 1, "deco_weaponrack": 1, "deco_bigrug": 1, "deco_plant": 1}
		inn_place(0, "bed_straw", Vector2i(0, 0))
		inn_place(0, "deco_plant", Vector2i(3, 3))
		panel.inn_key = OS.get_environment("CS_NEWF")
		panel.refresh()
	if _s_f == _s_start - 4 and OS.get_environment("CS_TOPVIEW") != "": # the inn: "empty", "full", "paint" (a painting in hand), "bed" picked
		var mode := OS.get_environment("CS_TOPVIEW")
		upgrades["inn"]["level"] = 1
		inn_rooms[0]["blocks"] = []
		furniture = {"bed_straw": 3, "bed_wood": 2, "deco_plant": 4, "deco_candle": 4}
		var put := []
		if mode == "full":
			for m in 6:
				var o := Vector2i(m % 2 * 3, m / 2 * 2)
				var wall := 0 if o.x == 0 else 5 # the bed against the outer wall, the floor pieces inside
				var inner := 1 if o.x == 0 else 4
				put.append_array([["bed_straw" if m % 2 else "bed_wood", wall, o.y], ["deco_plant", inner, o.y], ["deco_candle", inner, o.y + 1]])
		elif mode != "empty":
			put = [["bed_straw", 0, 0], ["bed_wood", 5, 0], ["deco_plant", 1, 0]]
		for p in put:
			if p[0] != "":
				inn_place(0, p[0], Vector2i(p[1], p[2]))
		if mode in ["shapes", "held", "taps", "straight"]: # the multi-cell pieces: placed, one in hand, or put down and moved by taps
			for k in ["deco_table", "deco_wardrobe"]:
				furniture[k] = 2
			if mode == "straight":
				inn_place(0, "deco_table", Vector2i(1, 1))
				inn_place(0, "deco_wardrobe", Vector2i(2, 2))
			elif mode == "shapes":
				for p2 in [["deco_table", 1, 0], ["deco_plant", 1, 1], ["deco_wardrobe", 1, 2], ["deco_candle", 2, 2]]:
					inn_place(0, p2[0], Vector2i(p2[1], p2[2]))
				panel.inn_sel = 2
			else:
				var tap_at := func(c: Vector2):
					var t2 := InputEventMouseButton.new()
					t2.button_index = MOUSE_BUTTON_LEFT
					t2.pressed = true
					t2.position = panel.FRAME_IN + (c + Vector2(0.5, 0.5)) * panel._icell()
					panel._inn_input(t2)
				panel.inn_key = "deco_table"
				tap_at.call(Vector2(2, 0)) # its right half: lands on (1,0)
				panel.inn_key = "deco_wardrobe"
				tap_at.call(Vector2(1, 3)) # its lower half: lands on (1,2)
				tap_at.call(Vector2(1, 2)) # pick the 옷장
				tap_at.call(Vector2(2, 2)) # move it right
				tap_at.call(Vector2(1, 0)) # pick... nothing held: the 탁자
				tap_at.call(Vector2(1, 1)) # move it down a row
				print("taps: ", inn_rooms[0]["blocks"], " furniture: ", furniture)
				panel.inn_sel = inn_rooms[0]["blocks"].size() - 1 # the 옷장: the X button takes it off
				panel.inn_pane["trash"].pressed.emit()
				print("removed: ", inn_rooms[0]["blocks"].size(), " pieces, 옷장 ", furniture["deco_wardrobe"])
				if mode == "held":
					panel.inn_sel = -1
					panel.inn_key = "deco_table"
		if mode == "paint": # a piece in hand: where it can't go is dimmed
			panel.inn_key = "deco_plant"
		if mode == "bed":
			var tap := InputEventMouseButton.new()
			tap.button_index = MOUSE_BUTTON_LEFT
			tap.pressed = true
			tap.position = panel.FRAME_IN + Vector2(0.5, 0.5) * panel.BCELL
			panel._inn_input(tap)
	if _s_f == _s_start - 5 and OS.get_environment("CS_RECEIPT") != "": # a busy day so far: goods, pub, costs
		today["sold"] = {"herb": [12, 24], "bread": [8, 24], "torch": [3, 12], "rope": [2, 8]}
		today["extra"] = {"요리 매출": 460, "의뢰비": -76, "고용비": -100}
		today["in"] = 540.0
		today["out"] = 176.0
		stats["visits"] = 23
		panel.receipt_sel = "live"
	if _s_f == _s_start - 5 and OS.get_environment("CS_AUTO") != "": # two recipes on auto: the mark on their cards
		craft_settings["potion"]["auto"] = true
		craft_settings["potion2"]["auto"] = true
	if _s_f == _s_start - 5 and OS.get_environment("CS_GEAR") != "": # blueprints on the 대장간 page, the first member wearing the set
		unlocked_regions.assign(["meadow", "forest"])
		for r in ROLES.size():
			for part in ["head", "body", "weapon"]:
				forge_blueprints[0][r][part] = part_key(part, 3, r)
		gems = {"spd_1": 2, "hit_2": 1, "crit_3": 4, "atk_1": 1}
		forge_blueprints[0][0]["gems"] = {"weapon": "crit_3", "head": "hit_2"}
		if not mercs.is_empty():
			mercs[0]["gear_slots"] = {"head": "head_forest", "body": "body_forest", "weapon": role_weapon("wpn_forest", role_of(mercs[0]["sprite"]))}
			mercs[0]["uses"] = {"head": 7, "body": 10, "weapon": 2}
			mercs[0]["plus"] = {"weapon": 2}
			mercs[0]["revealed"] = true
	if _s_f == _s_start - 5 and OS.get_environment("CS_COLD") != "": # 얼음 매대 bought (snow open), 화염 매대 locked behind the dragon nest
		unlocked_regions.assign(["meadow", "forest", "mine", "snow"])
		_sync_displays()
	var taps := OS.get_environment("CS_CLICK").split(";", false) # "x,y" or "x,y;x,y": taps in turn before the first shot
	for n in taps.size():
		if _s_f == _s_start + 2 + n * 6 or _s_f == _s_start + 5 + n * 6:
			var cxy := taps[n].split(",")
			var cev := InputEventMouseButton.new()
			cev.button_index = MOUSE_BUTTON_LEFT
			cev.pressed = _s_f == _s_start + 2 + n * 6
			cev.position = Vector2(float(cxy[0]), float(cxy[1]))
			cev.global_position = cev.position
			Input.parse_input_event(cev)
	if OS.get_environment("CS_HOVER") != "" and _s_f == _s_start + 2 + 6 * OS.get_environment("CS_CLICK").split(";", false).size(): # "x,y": the mouse comes to rest there, after the taps
		var h := OS.get_environment("CS_HOVER").split(",")
		var mv := InputEventMouseMotion.new()
		mv.position = Vector2(float(h[0]), float(h[1]))
		mv.global_position = mv.position
		Input.warp_mouse(mv.position)
		Input.parse_input_event(mv)
	if OS.get_environment("CS_HOVER") != "" and _s_f == _s_start + 4 + 6 * OS.get_environment("CS_CLICK").split(";", false).size(): # nudge it: a pointer already resting there sends no motion
		var h2 := OS.get_environment("CS_HOVER").split(",")
		for off in [Vector2(6, 0), Vector2.ZERO]:
			var nudge := InputEventMouseMotion.new()
			nudge.position = Vector2(float(h2[0]), float(h2[1])) + off
			nudge.global_position = nudge.position
			Input.parse_input_event(nudge)
	if OS.get_environment("CS_TIP") != "" and _s_f == _s_start + 12 + 6 * OS.get_environment("CS_CLICK").split(";", false).size(): # "x,y": open the tip there at once (a resting pointer after a button tap is flaky)
		var t := OS.get_environment("CS_TIP").split(",")
		panel._tip_open(Vector2(float(t[0]), float(t[1])), false)
	if OS.get_environment("CS_HOLD") != "" and (_s_f == _s_start + 2 or _s_f == _s_start + 118): # "x,y": press there, let go 116 frames later (4th shot = held, 5th = after)
		var xy := OS.get_environment("CS_HOLD").split(",")
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = _s_f == _s_start + 2
		ev.position = Vector2(float(xy[0]), float(xy[1]))
		ev.global_position = ev.position
		Input.parse_input_event(ev)
	var i := (_s_f - _s_start) / 30
	if _s_f >= _s_start and i < _s_tabs.size():
		var step := (_s_f - _s_start) % 30
		if step == 0 and _s_tabs[0] != "":
			var want := _s_tabs[i].split(":")
			var found := want[0] in ["여관", "대장간", "메뉴판", "행사"]
			for t in panel.tabs.get_tab_count():
				if panel.tabs.get_tab_title(t) == want[0]:
					panel.tabs.current_tab = t
					found = true
			if not found: # or the shot shows another tab without a word
				printerr("ERROR: no tab named ", want[0])
			if want[0] in ["여관", "대장간", "메뉴판", "행사"]:
				panel.tabs.current_tab = panel.tabs.get_tab_idx_from_control(panel.display_tab)
				panel._show_page(want[0])
			if OS.get_environment("CS_SLOT") != "": # this display board on 진열 (e.g. cold0, hot0)
				panel.selected_slot = OS.get_environment("CS_SLOT")
			panel.selected_block = int(want[1]) if want.size() > 1 else -1
			panel.palette_key = want[2] if want.size() > 2 else ""
			if want.size() > 2 and want[2] != "": # the same key picks the list item on 제작 / 창고
				panel.craft_sel = want[2]
				panel.order_sel = want[2]
				if want[0] in ["길드원", "제작"] and (MATERIALS.has(want[2]) or PRODUCTS.has(want[2]) and not PRODUCTS[want[2]].get("craft", false)): # the 창고 group that holds the key
					var sc: String = "mat" if MATERIALS.has(want[2]) else "pub" if PRODUCTS[want[2]]["storage"] == "pub" else "goods" # bought shelf goods: 제작 [상품]
					panel._store_go("제작" if sc == "goods" else panel.STORE_HOST[sc], sc)
		if step == 12 and _s_tabs[i].split(":").size() > 3 and panel.tabs.get_current_tab_control() is ScrollContainer:
			panel.tabs.get_current_tab_control().scroll_vertical = int(_s_tabs[i].split(":")[3])
		if step == 12 and OS.get_environment("CS_TREE") != "": # the bottom of the 연구 list
			panel.upgrade_pane["grid"].get_parent().scroll_vertical = int(OS.get_environment("CS_TREE")) if OS.get_environment("CS_TREE").length() > 1 else 9999
		if step == 12 and OS.get_environment("CS_TREE") != "": # and of the 제작 list
			panel.craft_pane["grid"].get_parent().scroll_vertical = 9999
		if step == 6 and OS.get_environment("CS_INN") == "3" and _s_tabs[i] == "여관": # tap-tap: place, move, remove
			var tap := func(x: int, y: int):
				var ev := InputEventMouseButton.new()
				ev.button_index = MOUSE_BUTTON_LEFT
				ev.pressed = true
				ev.position = panel.FRAME_IN + (Vector2(x, y) + Vector2(0.5, 0.5)) * panel.BCELL
				panel._inn_input(ev)
			panel.inn_key = "deco_candle"
			tap.call(3, 2)
			print("INN place ", inn_rooms[0]["blocks"], " left ", furniture["deco_candle"])
			panel.inn_key = "bed_straw"
			tap.call(3, 1) # last column: the bed slides left
			print("INN bed ", inn_rooms[0]["blocks"])
			tap.call(0, 0) # pick the first bed, move it onto the plant
			tap.call(2, 0)
			print("INN move ", inn_rooms[0]["blocks"], " plants ", furniture["deco_plant"])
			tap.call(2, 0) # pick it again, X
			panel.inn_pane["trash"].pressed.emit()
			print("INN remove ", inn_rooms[0]["blocks"], " beds ", furniture["bed_straw"], " price ", room_price(0), " income ", inn_income())
		if step == 25:
			get_viewport().get_texture().get_image().save_png("%s/shot_%d.png" % [_s_out, i])
	elif i >= _s_tabs.size():
		set_physics_process(false)
		get_tree().quit()
