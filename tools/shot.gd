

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
		for k in ["fridge", "workshop", "freezer", "rack", "ad", "pub", "cleaner", "pub_bard", "guard", "forge"]:
			upgrades[k]["level"] = 1
		upgrades["craftsman"]["level"] = 1
		learned_recipes = ["salve", "sandwich", "scroll2"]
		premium["salve"] = [2, 1]
		_sync_supplier()
		_sync_displays()
		for k in PRODUCTS:
			backroom[k] += 5
		for k in MATERIALS:
			materials[k] = 6
		place_block("shelf0", "scroll", Vector2i(1, 0))
		place_block("shelf0", "torch", Vector2i(0, 1))
		place_block("shelf0", "rope", Vector2i(2, 1))
		place_block("shelf0", "bread", Vector2i(0, 2))
		displays["shelf0"]["blocks"][0]["units"] = 3
		displays["shelf0"]["blocks"][1]["discount"] = 20
		displays["shelf0"]["blocks"][2]["night"] = true
		displays["shelf0"]["blocks"][2]["units"] = 4
		_recount()
		game_time = DAY_LENGTH * (1.0 + float(OS.get_environment("CS_HOUR")) / 24.0)
		for i in 3:
			_new_job_offer()
		if job_offers.size() > 0:
			set_job_auto(job_offers[0]["id"], true)
			place_job(job_offers[0]["id"], free_board_slot(job_size(job_offers[0])))
		if not panel.visible and _s_tabs[0] != "":
			toggle_panel()
	if _s_f == _s_start - 5 and OS.get_environment("CS_NIGHT") != "" and not receipts.is_empty(): # sample overnight events on the newest receipt
		receipts[-1]["night"] = [{"icon": "mat_wildherb", "text": "×5 -5G"}, {"icon": "ui_campfire", "text": "×3 +5%"}, {"icon": "item_herb", "text": "-2"}, {"icon": "ui_ghost", "text": "✗"}]
		var older: Dictionary = receipts[-1].duplicate(true) # a second, older day (the list rebuilds when its size changes)
		older.erase("night")
		older["day"] = int(older["day"]) - 1
		receipts.insert(0, older)
	if _s_f == _s_start + 28 and OS.get_environment("CS_COOK") != "": # after the first shot: learn a dish (the 요리 tab should appear)
		dishes[DISHES.keys()[0]]["level"] = 1
	if _s_f == 3 and OS.get_environment("CS_DISH") != "": # every dish and drink learned; the first dish with a garnish and a set
		for k in DISHES:
			dishes[k]["level"] = 1
		var first: String = DISHES.keys()[0]
		for k in DISHES:
			if DISHES[k].get("drink", false):
				set_dish_set(first, k)
				break
		set_dish_deco(first, "deco_leaf")
		if OS.get_environment("CS_DOLL") != "":
			set_dish_doll(first, "doll_slime")
			backroom["doll_slime"] = 2
		backroom["deco_leaf"] = 0 if OS.get_environment("CS_DISH") == "3" else 3
	if _s_f == 4 and OS.get_environment("CS_TWO") != "": # a second set
		upgrades["pub_sets"]["level"] = 1
		for k in DISHES:
			if DISHES[k].get("drink", false):
				set_dish_set(DISHES.keys()[1], k)
				break
	if _s_f == _s_start - 5 and OS.get_environment("CS_DISH") in ["2", "3", "4", "5"]: # 2 세트, 3 세트 stopped, 4 데코, 5 a 데코 in hand
		upgrades["pub_sets"]["level"] = 1
		panel.dish_group = 3
		if OS.get_environment("CS_DISH") == "4":
			panel.dish_group = 2
		if OS.get_environment("CS_DISH") == "5":
			panel._to_set("deco_leaf")
	if _s_f == _s_start - 5 and OS.get_environment("CS_GARR") != "": # the meadow at the top grade, its garrison row picked
		region_progress["meadow"]["grade"] = GRADES.size() - 1
		panel.selected_region = "meadow"
		panel.map_side = "meadow"
	if _s_f == _s_start - 5 and OS.get_environment("CS_BRANCH") != "": # a meadow branch with its chief; "view" = on its screen, "map" = the 지도 row, "pick" = chief picked
		region_progress["meadow"]["grade"] = GRADES.size() - 1
		for m in mercs:
			m["rank"] = MERC_RANKS.size() - 1
			m["state"] = "idle"
		if not mercs.is_empty():
			send_garrison(mercs[0]["id"], "meadow")
		var sb: Dictionary = _branch("meadow")
		sb["sold"] = 12
		sb["hunts"] = 2
		sb["stock"] = {"bread": 4, "potion": 2}
		sb["day"] = {"gold": 86, "honor": 12, "loot": {"jelly": 3}}
		if OS.get_environment("CS_BRANCH") == "map":
			panel.selected_region = "meadow"
			panel.map_side = "meadow"
		else:
			cycle_view()
		if OS.get_environment("CS_BRANCH") == "pick":
			panel.branch_pick = "meadow:0"
	if _s_f == _s_start - 5 and OS.get_environment("CS_PLUS") != "": # the meadow two steps past S, 40 % into the next
		region_progress["meadow"] = {"grade": 4, "pct": 100.0}
	if _s_f == _s_start - 1 and OS.get_environment("CS_JOB") != "": # the posted hunts as "taken" or "returning"
		for j in jobs:
			j["state"] = OS.get_environment("CS_JOB")
			j["t0"] = 100.0
			j["t"] = 60.0
		jobs_version += 1
	if _s_f == _s_start - 4 and OS.get_environment("CS_WAIT") != "": # every other request has [자동 게시] on, none placed
		for o in job_offers:
			o["auto"] = true
		jobs_version += 1
	if _s_f == _s_start - 4 and OS.get_environment("CS_TROPHY") != "": # some trophies and a relic won, others part way
		records = {"sold": 2400, "pub": 374, "dish": 12, "craft": 0, "inn": 25}
		trophies = ["shop_1", "shop_2", "inn_1", "rank_1"]
		relics = ["slime"]
		hunts = {"slime": 15, "rat": 7}
	if _s_f == _s_start - 2 and OS.get_environment("CS_SEL") != "": # 창고 [트로피] with this entry picked, scrolled to it
		panel.store_cat = "trophy"
		panel.order_sel = OS.get_environment("CS_SEL")
		panel.refresh()
	if _s_f == _s_start - 1 and OS.get_environment("CS_SEL").begins_with("relic:"):
		panel.order_pane["grid"].get_parent().scroll_vertical = 9999
	if _s_f == _s_start - 4 and OS.get_environment("CS_SIZES") != "": # one poster of each size on the board (1x1, 2x2, 2x3); "wait" = the big one in the list instead
		jobs.clear()
		var at := {"slime": 0, "golem": 2, "dragon": BOARD_COLS}
		if OS.get_environment("CS_SIZES") == "wait":
			at.erase("dragon")
			job_offers = [{"id": 950, "monster": "dragon", "count": 3, "reward": 100, "auto": true}]
		var n := 900
		for m in at:
			jobs.append({"id": n, "monster": m, "count": 3, "reward": 100, "bounty": 20, "state": "posted", "t": 0.0, "sprite": "", "merc": -1, "min_rank": 0, "supply": "", "supply_n": 0, "slot": at[m], "urgent": m == "golem"})
			n += 1
		jobs_version += 1
	if _s_f == _s_start - 4 and OS.get_environment("CS_PUB") != "": # no pub yet: its upgrade picked (it costs 0)
		upgrades["pub"]["level"] = 0
		upgrades["fridge"]["level"] = 0
		panel._upg_page(0)
		panel.selected_upgrade = "pub"
	if _s_f == _s_start - 4 and OS.get_environment("CS_EVENT") != "": # today's event, last night's fire, some counts
		weather = "wind"
		event = {"kind": "caravan", "region": "meadow", "end_time": game_time + 200.0, "sales0": 0}
		night_show = [{"kind": "campfire", "icon": "ui_campfire"}]
		night_day = today["day"]
		event_seen = {"caravan": 3, "flower": 2, "night_campfire": 4, "night_trader": 1}
		panel.event_sel = OS.get_environment("CS_EVENT")
	if _s_f >= _s_start and OS.get_environment("CS_SCROLL") != "": # scroll the 영수증 detail column
		panel.today_box.get_parent().get_parent().scroll_vertical = int(OS.get_environment("CS_SCROLL"))
	if _s_f == _s_start - 4 and OS.get_environment("CS_BIG") != "": # long numbers on the 요리 cards
		for k in DISHES:
			dishes[k]["sold"] = 12345
			dishes[k]["set_sold"] = 12345
	if _s_f == _s_start - 4 and OS.get_environment("CS_LOCK") != "": # forest can be bought, mine not yet
		unlocked_regions.assign(["meadow"])
		region_progress["meadow"]["grade"] = REGIONS["forest"]["need"]
		honor = REGIONS["forest"]["unlock"] + 20
	if _s_f == _s_start - 4 and OS.get_environment("CS_SOME") != "": # some potions in, some none
		for pk in POTION_TIERS + STAMINA_TIERS + HAZARD.values():
			backroom[pk] = 0
		backroom[POTION_TIERS[0]] = 8
		backroom[POTION_TIERS[1]] = 8
		backroom[STAMINA_TIERS[0]] = 3
	if _s_f == _s_start - 5 and OS.get_environment("CS_POT") != "": # every potion in the warehouse
		for pk in POTION_TIERS + STAMINA_TIERS + HAZARD.values():
			backroom[pk] = 5
	if _s_f == _s_start - 5 and OS.get_environment("CS_BOARD") != "": # two boards; the first poster, as a 3×3 golem, on board 2
		upgrades["board_size"]["level"] = 1
		if jobs.size() > 0:
			for extra in [[9001, "golem", BOARD_PAGE], [9002, "dragon", 1]]: # 2×1 on board 2, 2×2 beside the 1×1 on board 1
				var ej: Dictionary = jobs[0].duplicate()
				ej["id"] = extra[0]
				ej["monster"] = extra[1]
				ej["slot"] = extra[2]
				jobs.append(ej)
			jobs_version += 1
		panel.board_page = int(OS.get_environment("CS_BOARD"))
	if _s_f == _s_start - 1 and OS.get_environment("CS_SLEEP") != "" and not customers.is_empty(): # one guest asleep behind the inn door
		customers[0]["state"] = "sleep"
		customers[0]["bed"] = 0
	if _s_f == _s_start - 5 and OS.get_environment("CS_INN") != "": # the attic built with three rooms, a few pieces made and placed; "2" = one piece picked
		upgrades["inn"]["level"] = 1
		upgrades["inn_rooms"]["level"] = 2
		furniture = {"bed_straw": 2, "deco_plant": 3, "deco_candle": 1}
		inn_place(0, "bed_straw", Vector2i(0, 0))
		inn_place(0, "deco_plant", Vector2i(2, 0))
		if OS.get_environment("CS_INN") == "2":
			panel.inn_sel = 0
	if _s_f == _s_start - 4 and OS.get_environment("CS_TOPVIEW") != "": # two beds, wall pieces both sides, a plant on a rug; "pick" = a painting in hand
		upgrades["inn"]["level"] = 1
		inn_rooms[0]["blocks"] = []
		furniture = {"bed_straw": 1, "bed_wood": 1, "deco_painting": 2, "deco_trophy": 1, "deco_rug": 2, "deco_plant": 1}
		for p in [["bed_straw", 1, 0], ["bed_wood", 2, 0], ["deco_painting", 0, 1], ["deco_trophy", 3, 1], ["deco_rug", 1, 2], ["deco_plant", 1, 2], ["deco_rug", 2, 3]]:
			inn_place(0, p[0], Vector2i(p[1], p[2]))
		if OS.get_environment("CS_TOPVIEW") == "pick":
			panel.inn_key = "deco_painting"
	if _s_f == _s_start - 5 and OS.get_environment("CS_RECEIPT") != "": # a busy day so far: goods, pub, costs, a night event
		today["sold"] = {"herb": [12, 24], "bread": [8, 24], "torch": [3, 12], "rope": [2, 8]}
		today["extra"] = {"호프 매출": 320, "요리 매출": 140, "팁": 12, "의뢰비": -76, "고용비": -100}
		today["night"] = [{"icon": "ui_ghost", "text": "-2"}]
		today["in"] = 540.0
		today["out"] = 176.0
		today["hon"] = 25
		panel.receipt_sel = "live"
	if _s_f == _s_start - 5 and OS.get_environment("CS_AUTO") != "": # two recipes on auto: the mark on their cards
		craft_settings["potion"]["auto"] = true
		craft_settings["potion2"]["auto"] = true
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
	if OS.get_environment("CS_HOVER") != "" and _s_f == _s_start + 2: # "x,y": the mouse comes to rest there
		var h := OS.get_environment("CS_HOVER").split(",")
		var mv := InputEventMouseMotion.new()
		mv.position = Vector2(float(h[0]), float(h[1]))
		mv.global_position = mv.position
		Input.warp_mouse(mv.position)
		Input.parse_input_event(mv)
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
			for t in panel.tabs.get_tab_count():
				if panel.tabs.get_tab_title(t) == want[0]:
					panel.tabs.current_tab = t
			if want[0] == "여관":
				panel.tabs.current_tab = panel.tabs.get_tab_idx_from_control(panel.display_tab)
				panel._show_page("여관")
			panel.selected_block = int(want[1]) if want.size() > 1 else -1
			panel.palette_key = want[2] if want.size() > 2 else ""
			if want.size() > 2 and want[2] != "": # the same key picks the list item on 제작 / 창고
				panel.craft_sel = want[2]
				panel.order_sel = want[2]
				if want[0] == "창고": # open the sub-tab that holds the key
					panel.store_cat = "mat" if MATERIALS.has(want[2]) else "pub" if PRODUCTS[want[2]]["storage"] == "pub" else "shelf"
		if step == 12 and _s_tabs[i].split(":").size() > 3 and panel.tabs.get_current_tab_control() is ScrollContainer:
			panel.tabs.get_current_tab_control().scroll_vertical = int(_s_tabs[i].split(":")[3])
		if step == 24 and OS.get_environment("CS_MEASURE") != "":
			var cur: Control = panel.tabs.get_current_tab_control()
			var lf: Control = panel.grid_area if cur.name == "진열" else panel.board_area if cur.name == "게시" else null
			if lf:
				var col: Control = lf.get_parent()
				print("MEASURE ", cur.name, " pic=", lf.get_global_rect(), " column=", col.get_global_rect(), " panel=", panel.get_global_rect(), " ", col.get_class(), " col_min=", col.custom_minimum_size, " pic_min=", lf.custom_minimum_size)
		if step == 12 and OS.get_environment("CS_TREE") != "" and panel.upgrade_area.get_parent() != null: # the bottom of the upgrade tree
			var up: Node = panel.upgrade_area; while up and not up is ScrollContainer: up = up.get_parent()
			if up: up.scroll_vertical = 9999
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
