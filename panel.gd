extends PanelContainer
# Detail panel that opens above the guild strip: ordering, loot buying, workshop, map, upgrades, stats.
# Reads and calls into main.gd.

var main # main.gd instance
var S # main.gd script, for its constants and static funcs
var order_rows := {}      # product -> inventory slot
var order_sel := ""
var trophy_rows := {}        # 창고 [트로피]: trophy id or "relic:<monster>" -> its card
var order_pane := {}
var upgrade_pane := {}    # the 연구 tab pane (a _std_tab): left detail, right list; all three pages
var selected_upgrade := "fridge"
var stat := {}            # 정보 tab: name -> the number's Label
var audit_ui := {}        # 영수증 승급: "head" and one text per goal toward the next guild rank (all full = promoted at once)
const RARITY_FILL := Color(0.0, 0.0, 0.0, 0.38) # inside a rarity frame: a bit darker than around it
const AUDIT_ITEMS := [["fac_shop", "매대", "매대 등급"], ["fac_board", "게시판", "현상금 게시판 등급"], ["fac_forge", "대장간", "대장간 등급"], ["fac_pub", "호프", "호프 세트 등급"], ["fac_inn", "여관", "여관 등급"], ["gold", "최고 일매출", "최고 일매출 (승급 뒤 하루에 가장 많이 번 골드)"], ["clean", "청결", "청결 (지금 청결)"], ["dragon", "용의 둥지", "용의 둥지 지역 등급"]] # [key, short name, tip]
var top_cells: Array = [] # 영수증 많이 팔린 것: {cell, pic, n, frame}
var guild_label: Label
var guild_cards := []     # 영수증: the 승급 and 기록 cards, shown with today only
var mat_labels := {}      # material -> inventory slot
var store_cat := "shelf"     # 창고 sub-tab: "shelf" 진열, "mat" 매입, "pub" 생산
var mat_pane := {}
var craft_rows := {}      # product -> inventory slot
var craft_cat := ""       # 제작 sub-tab: "" 전체, "0".."2" = that grade
const CRAFT_CATS := [["", "전체"], ["0", "일반"], ["1", "고급"], ["2", "희귀"]] # by grade = the cards' edge colour (S.RARITY_NAMES)
const PART_NAMES := {"head": "머리", "body": "몸", "weapon": "무기"}
const CELL_MARK := Color(0.85, 0.75, 0.55) # the little squares on a card: shelf cells it takes
const ITEM_DESC := { # the hover / long-press tip of an item
	"herb": "상처에 바르는 흔한 풀", "bread": "오래 가는 딱딱한 빵", "scroll": "위험할 때 길드로 돌아오는 주문", "torch": "어두운 길을 밝혀요",
	"rope": "절벽과 갱도에서 필수", "antidote": "독을 풀어 줘요", "map": "던전의 길이 그려져 있어요", "tent": "먼 길에서 밤을 지내요",
	"potion": "의뢰에 함께 보내요", "potion2": "의뢰에 함께 보내요", "potion3": "의뢰에 함께 보내요",
	"stamina": "의뢰에 함께 보내요", "stamina2": "의뢰에 함께 보내요", "stamina3": "의뢰에 함께 보내요",
	"elixir_meadow": "의뢰에 함께 보내요", "elixir_forest": "의뢰에 함께 보내요", "elixir_mine": "의뢰에 함께 보내요",
	"elixir_snow": "의뢰에 함께 보내요", "elixir_dragon": "의뢰에 함께 보내요",
	"frost": "녹지 않는 얼음 결정", "icecandy": "차갑고 달콤한 얼음 사탕", "coldflask": "늘 차가운 냉기 물병", "skewer": "불에 구운 고기 꼬치", "emberstone": "식지 않는 불씨 돌", "lavabread": "뜨끈한 용암 빵", "head_meadow": "새내기의 가죽 두건", "body_meadow": "가볍고 질긴 가죽옷", "wpn_meadow": "허리춤에 차는 단검",
	"head_forest": "숲에 녹아드는 모자", "body_forest": "나뭇잎 빛깔 조끼", "wpn_forest": "멀리 쏘는 사냥 활",
	"head_mine": "갱도에서 머리를 지켜요", "body_mine": "묵직한 강철 가슴받이", "wpn_mine": "바위도 쪼개는 도끼",
	"head_snow": "귀까지 덮는 털모자", "body_snow": "눈보라를 견디는 털옷", "wpn_snow": "얼음을 벼린 창",
	"head_dragon": "불길을 막는 비늘 투구", "body_dragon": "용의 비늘로 엮은 갑옷", "wpn_dragon": "용도 베는 대검",
	"barley": "맥주의 재료", "honey": "달콤한 술의 재료", "water": "맑은 샘물", "hops": "쌉쌀한 향", "grape": "새콤한 한 송이", "milk": "갓 짠 우유",
	"salve": "약초를 졸인 연고", "sandwich": "고기를 넣은 든든한 끼니", "scroll2": "더 확실한 귀환 주문", "torch2": "밤새 꺼지지 않아요",
	"rope2": "가죽으로 꼬아 질겨요", "antidote2": "어떤 독이든 풀어요", "map2": "함정까지 보여 줘요", "tent2": "눈보라에도 따뜻해요",
	"wildherb": "들판에 자라는 약초", "pelt": "질긴 늑대 가죽", "ore": "장비를 벼리는 광석", "gem": "다듬지 않은 보석", "ice": "차가운 기운 덩어리",
	"scale": "불에도 타지 않는 비늘", "jelly": "말랑한 슬라임 조각", "meat": "누린내 나는 고기", "mushroom": "어둠에서 자란 버섯", "tail": "귀한 별미",
	"pudding": "말랑하고 달콤해요", "stew": "뜨끈한 고기 국물", "saute": "고소한 버섯 향", "shaved": "설산 얼음을 갈았어요", "steak": "호프 최고의 접시",
	"beer": "거품 가득한 한 잔", "mead": "꿀로 빚은 술", "icewine": "시원하게 얼린 술", "firebrew": "목이 타오르는 독주",
	"bed_straw": "푹신하진 않아요", "bed_wood": "튼튼한 침대", "bed_feather": "구름 같은 잠자리", "bed_dragon": "영웅이 꿈꾸는 침대",
	"deco_plant": "방에 생기를", "deco_candle": "은은한 불빛",
	"deco_lamp": "원석으로 빛나요",
	"deco_leaf": "싱싱한 잎을 깔아요", "deco_fur": "포근한 깔개", "deco_iron": "묵직한 접시", "deco_gem": "반짝이는 접시", "deco_ice": "끝까지 시원해요", "deco_dragon": "접시부터 전설",
}
const STAT_LINES := [["hp", "체력"], ["atk", "공격력"]]
var craft_sel := ""           # "" = nothing touched: the info pane stays empty
var craft_pane := {}
var craft_status: Label
var region_action: Button
var selected_region := "meadow"
var tabs: TabContainer
var receipt_tab: Control
var today_box: VBoxContainer
var today_seen := ""       # what today's live receipt was last built from
var receipts_box: VBoxContainer
var receipts_seen := -1   # main.receipts.size() + its newest day the list was last built for
var receipt_sel := "live" # the day shown on the right: "live" = today so far, else a closed day's number


func _ready() -> void:
	S = main.get_script()
	_fx_setup()
	var frame := StyleBoxFlat.new() # one solid frame round the whole detail window, so it never mixes with the sky below
	frame.bg_color = Color(0.11, 0.08, 0.06)
	frame.border_color = Color(0.45, 0.31, 0.17)
	frame.set_border_width_all(3)
	frame.border_width_bottom = 4
	frame.set_corner_radius_all(4)
	frame.set_content_margin_all(6)
	frame.shadow_color = Color(0, 0, 0, 0.6)
	frame.shadow_size = 6
	frame.shadow_offset = Vector2(0, 4)
	add_theme_stylebox_override("panel", frame)
	theme = Theme.new()
	theme.default_font_size = 12
	theme.set_stylebox("panel", "TooltipPanel", StyleBoxEmpty.new()) # the engine's own hover tip is unseen: _tip_open draws ours
	for tc in ["font_color", "font_shadow_color", "font_outline_color"]:
		theme.set_color(tc, "TooltipLabel", Color(0, 0, 0, 0))
	for type in ["Button", "OptionButton"]:
		theme.set_stylebox("normal", type, _button_box(Color(0.27, 0.22, 0.17), Color(0.62, 0.5, 0.32)))
		theme.set_stylebox("hover", type, _button_box(Color(0.35, 0.29, 0.21), Color(0.9, 0.74, 0.42)))
		theme.set_stylebox("pressed", type, _button_box(Color(0.6, 0.43, 0.12), Color(1.0, 0.88, 0.45)))
		theme.set_stylebox("hover_pressed", type, _button_box(Color(0.66, 0.48, 0.15), Color(1.0, 0.92, 0.55)))
		theme.set_stylebox("disabled", type, _button_box(Color(0.19, 0.18, 0.17), Color(0.32, 0.3, 0.27)))
		theme.set_stylebox("focus", type, StyleBoxEmpty.new())
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 2)
	add_child(outer)
	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(tabs)
	tabs.tab_changed.connect(func(_i): order_sel = "") # 창고 opens on its first card
	tabs.add_child(_shelf_and_board()) # 진열 first
	tabs.add_child(_order_tab())
	tabs.add_child(_craft_tab())
	tabs.add_child(_map_tab())
	var post_stub := Control.new() # no button of its own: main and the chips open the board by this title
	post_stub.name = "게시"
	tabs.add_child(post_stub)
	tabs.add_child(_merc_tab())
	tabs.add_child(_dish_tab())
	tabs.add_child(_upgrade_tab())
	receipt_tab = _receipt_tab()
	tabs.add_child(receipt_tab)
	tabs.add_child(_todo_tab())
	refresh()


# Tabs with nothing open yet stay out of the tab row (order kept, no gaps); a hidden current tab falls back to the first shown.
func _refresh_tab_shown() -> void:
	var hide := {"제작": main.lv("workshop") == 0, "요리": not main.can_cook(), "게시": true}
	for i in tabs.get_tab_count():
		var nm: String = tabs.get_tab_control(i).name
		var h: bool = hide.get(nm, false)
		if tabs.is_tab_hidden(i) != h:
			tabs.set_tab_hidden(i, h)
	if tabs.is_tab_hidden(tabs.current_tab):
		for i in tabs.get_tab_count():
			if not tabs.is_tab_hidden(i):
				tabs.current_tab = i
				break


# A raised, outlined box: the lip along the bottom makes it read as something to press.
func _button_box(bg: Color, edge: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = edge
	sb.set_border_width_all(1)
	sb.border_width_bottom = 2
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 7
	sb.content_margin_right = 7
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	return sb


# A material's (or product's) picture in the basic icon cell with "have/need" under it; _set_need fills the number, red while short.
func _need_chip(parent: Control, key: String, item_name: String) -> Label:
	return _cell_under(parent, _icon(key), _item_edge(key), item_name)


func _set_need(l: Label, have: int, need: int, ink := false) -> void: # ink: on the light pane
	l.text = "%d/%d" % [have, need]
	l.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4) if have < need else (PANE_INK if ink else Color(0.9, 0.9, 0.9)))


# A section: a bordered card (with a gold title when given) added to parent; put the section's rows in the box it returns.
func _card(parent: Control, title := "") -> VBoxContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.045)
	sb.border_color = Color(1.0, 0.85, 0.5, 0.28)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(6)
	pc.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	if title != "":
		v.add_child(_header(title))
	pc.add_child(v)
	parent.add_child(pc)
	return v


# A dim line that says what the little icons mean: [[icon, word], ...]
func _legend(pairs: Array) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.modulate = Color(1, 1, 1, 0.6)
	for p in pairs:
		_chip(h, p[0]).text = p[1]
	return h


func _order_tab() -> Control:
	var box := VBoxContainer.new()
	box.name = "창고" # goods to order and materials brought back, one list
	var inv := _std_tab(box)
	order_pane = inv
	mat_pane = inv
	for c in [["shelf", "진열"], ["mat", "매입"], ["pub", "생산"], ["trophy", "트로피"]]:
		var cat: String = c[0]
		var cb := _sub_button(c[1])
		cb.set_meta("cat", cat)
		cb.pressed.connect(func():
			store_cat = cat
			order_sel = "")
		inv["bar"].add_child(cb)
	for key in S.PRODUCTS:
		if S.PRODUCTS[key].get("craft", false):
			continue # made in the workshop, never ordered
		var k: String = key
		order_rows[k] = _card_button(inv["grid"], func(b): _draw_card(b, k), func(): order_sel = k) # same card as 진열
		order_rows[k].set_meta("tip", S.PRODUCTS[k]["name"])
	for key in S.MATERIALS: # after the goods
		var k: String = key
		mat_labels[k] = _card_button(inv["grid"], func(b): _draw_mat_card(b, k), func(): order_sel = k)
		mat_labels[k].set_meta("tip", S.MATERIALS[k]["name"])
	for key in S.trophy_ids() + S.RELICS.keys().map(func(m): return "relic:" + m): # trophies, then the relics
		var k: String = key
		trophy_rows[k] = _card_button(inv["grid"], func(b): _draw_trophy_card(b, k), func(): order_sel = k)
	var tbody := VBoxContainer.new() # a trophy's effect and how far it is, under the head's line
	tbody.add_theme_constant_override("separation", 3)
	inv["body"].add_child(tbody)
	inv["tbody"] = tbody
	inv["tfx"] = _chip(tbody, "star")
	inv["tprog"] = _chip(tbody, "bounty", "진행도")
	var mbody := VBoxContainer.new() # a material's info
	mbody.add_theme_constant_override("separation", 3)
	inv["body"].add_child(mbody)
	inv["mbody"] = mbody
	inv["mwhere"] = _pane_text(mbody)
	inv["uses_head"] = _pane_text(mbody)
	inv["uses_head"].text = "사용처"
	inv["uses"] = HFlowContainer.new()
	inv["uses"].add_theme_constant_override("h_separation", 4)
	mbody.add_child(inv["uses"])
	inv["uses_for"] = ""
	var body := VBoxContainer.new() # a good's info
	body.add_theme_constant_override("separation", 3)
	inv["body"].add_child(body)
	inv["obody"] = body
	inv["shelf"] = _chip(body, "shelf", "가진 수 (매대+창고)")
	inv["sold_day"] = _chip(body, "box", "오늘 판 수")
	inv["sold_all"] = _chip(body, "box", "지금까지 판 수")
	inv["where"] = _pane_text(body)
	inv["auto"] = _auto_toggle(inv["foot"], "자동 발주", func(v): main.order_settings[order_sel]["auto"] = v)
	inv["auto"].tooltip_text = "물건이 다 떨어지면 한 상자를 알아서 주문해요"
	return box


func _refresh_order() -> void:
	var p := order_pane
	var has := {} # sub-tab -> its cards: only what is on sale / known; the rest appears once unlocked
	for k in order_rows:
		if main.unlocked(k):
			has.get_or_add("pub" if S.PRODUCTS[k]["storage"] == "pub" else "shelf", []).append(k)
	for k in mat_labels:
		var mr := _mat_region(k)
		if main.materials.get(k, 0) > 0 or mr == "" or main.region_open(mr):
			has.get_or_add("mat", []).append(k)
	for ek in trophy_rows.keys().filter(func(x): return x.begins_with("exam:")): # a restart leaves fewer results
		if int(ek.substr(5)) >= main.exams.size() or int(main.exams[int(ek.substr(5))]["medal"]) == 0:
			trophy_rows[ek].queue_free()
			trophy_rows.erase(ek)
	for i in main.exams.size(): # each medal won is a card in [트로피]
		var ek := "exam:%d" % i
		if int(main.exams[i]["medal"]) > 0 and not trophy_rows.has(ek):
			trophy_rows[ek] = _card_button(p["grid"], func(b): _draw_trophy_card(b, ek), func(): order_sel = ek)
	has["trophy"] = trophy_rows.keys()
	if not has.has(store_cat) and not has.is_empty():
		store_cat = has.keys()[0]
	for cb in p["bar"].get_children(): # a group with nothing in it stays out
		var sc: String = cb.get_meta("cat", "")
		cb.visible = has.has(sc)
		cb.set_pressed_no_signal(sc == store_cat)
	for k in order_rows:
		order_rows[k].visible = k in has.get(store_cat, [])
	for k in mat_labels:
		mat_labels[k].visible = k in has.get(store_cat, [])
	for k in trophy_rows:
		trophy_rows[k].visible = k in has.get(store_cat, [])
	var shown: Array = order_rows.keys().filter(func(x): return order_rows[x].visible) + mat_labels.keys().filter(func(x): return mat_labels[x].visible) \
		+ trophy_rows.keys().filter(func(x): return trophy_rows[x].visible)
	if not order_sel in shown:
		order_sel = shown.front() if not shown.is_empty() else "" # never an empty card: the first one
	for k in order_rows:
		order_rows[k].set_pressed_no_signal(k == order_sel)
		order_rows[k].queue_redraw()
	for k in mat_labels:
		mat_labels[k].set_pressed_no_signal(k == order_sel)
		mat_labels[k].queue_redraw()
	for k in trophy_rows:
		trophy_rows[k].set_pressed_no_signal(k == order_sel)
		trophy_rows[k].queue_redraw()
	p["info"].get_child(0).visible = order_sel != ""
	p["tbody"].visible = trophy_rows.has(order_sel)
	if trophy_rows.has(order_sel):
		p["mbody"].visible = false
		p["obody"].visible = false
		p["foot"].visible = false
		_refresh_trophy_info(order_sel)
		return
	var is_mat: bool = mat_labels.has(order_sel)
	p["mbody"].visible = is_mat
	p["obody"].visible = not is_mat and order_sel != ""
	if is_mat:
		p["foot"].visible = false
		_refresh_mat_info(order_sel)
		return
	if order_sel == "":
		return
	var k := order_sel
	var ok: bool = main.unlocked(k)
	var pub: bool = S.PRODUCTS[k]["storage"] == "pub"
	p["shelf"].get_parent().get_child(0).texture = _ui("box" if pub else "shelf")
	p["shelf"].get_parent().tooltip_text = "창고에 있는 수 (호프에서 바로 써요)" if pub else "가진 수 (매대+창고)"
	_pane_head(p, _icon(k), S.PRODUCTS[k]["name"], "", not ok, S.RARITY_COLORS[S.product_rarity(k)])
	var base: int = main.base_price(k)
	p["price"].text = "%d" % base
	p["price"].get_parent().tooltip_text = "원래가"
	p["price"].get_parent().visible = ok
	p["shelf"].get_parent().visible = false # auto-order keeps the shelves: the count says little here
	p["sold_day"].get_parent().visible = ok
	p["sold_all"].get_parent().visible = ok
	p["sold_day"].text = "오늘 %d개" % int(main.today["sold"].get(k, [0, 0])[0])
	p["sold_all"].text = "누적 %d개" % int(main.sold_total.get(k, 0))
	p["shelf"].text = ("창고 %d" % main.backroom.get(k, 0)) if S.PRODUCTS[k]["storage"] == "pub" else "진열 %d" % main.have_unit(k)
	p["foot"].visible = ok
	var st: String = S.PRODUCTS[k]["storage"]
	if not ok:
		p["where"].text = ("%s 지역이 열리고 대장장이가 있어야 해요" % S.REGIONS[S.PRODUCTS[k]["region"]]["name"]) if st == "forge" else ("업그레이드에서 %s을(를) 사면 열려요" % S.STORAGE_NAMES[st]) if st != "shelf" and main.lv(st) == 0 else ("길드 %s급이 되거나 거래처를 넓히면 열려요" % S.GUILD_RANKS[S.PRODUCTS[k].get("tier", 0)])
	else:
		p["where"].text = ""
	p["auto"].set_pressed_no_signal(main.order_settings[k]["auto"])


# Where a material drops: the first region whose loot has it ("" = none).
func _mat_region(m: String) -> String:
	for r in S.REGIONS:
		if S.REGIONS[r]["loot"].has(m):
			return r
	for k in S.MONSTERS: # seasonal materials: the region of the monster that drops them
		if S.MONSTERS[k].get("loot", {}).has(m):
			return S.MONSTERS[k]["region"]
	return ""


func _refresh_mat_info(k: String) -> void:
	var appr: int = main.lv("appraiser")
	var p := mat_pane
	var n: int = main.materials.get(k, 0)
	var r := _mat_region(k)
	var known: bool = n > 0 or r == "" or main.region_open(r)
	_pane_head(p, _icon(k), S.MATERIALS[k]["name"], "", not known)
	p["price"].get_parent().visible = known
	p["price"].text = "매입 %dG" % int(round(S.MATERIALS[k]["price"] * (1.0 - 0.1 * appr)))
	p["price"].get_parent().tooltip_text = "길드원이 가져오면 이 값에 자동으로 매입해요" + (" (감정사 -%d%%)" % (10 * appr) if appr > 0 else "")
	p["uses_head"].visible = known
	p["uses"].visible = known
	p["mwhere"].visible = not known or r != ""
	var from: Array = S.REGIONS.keys().filter(func(x): return S.REGIONS[x]["loot"].has(k)).map(func(x): return S.REGIONS[x]["name"])
	from += S.MONSTERS.keys().filter(func(x): return S.MONSTERS[x].get("loot", {}).has(k)).map(func(x): return S.MONSTERS[x]["name"]) # seasonal monsters
	p["mwhere"].text = ("%s을(를) 열면 얻어요" % S.REGIONS[r]["name"]) if not known else "획득처 - %s" % ", ".join(from)
	if known and p["uses_for"] != k:
		p["uses_for"] = k
		for ch in p["uses"].get_children():
			ch.queue_free()
		for u in _mat_uses(k):
			var t := _icon(u[0])
			if t:
				_frame_cell(p["uses"], t, _item_edge(u[0]), u[1])
			else:
				var l := _pane_text(p["uses"])
				l.text = u[1]


# What a material goes into: [[icon key, name], ...] for workshop goods, upgraded goods, dishes and the forge.
func _mat_uses(m: String) -> Array:
	var out := []
	for k in S.RECIPES:
		if S.RECIPES[k].has(m):
			out.append([k, S.PRODUCTS[k]["name"]])
	for k in S.UPGRADED:
		if S.UPGRADED[k]["mats"].has(m):
			out.append([k, S.PRODUCTS[k]["name"] if S.PRODUCTS.has(k) else k])
	for k in S.DISHES:
		if S.DISHES[k]["needs"].has(m):
			out.append([k, S.DISHES[k]["name"]])
	if m == "ore":
		out.append(["", "대장간 강화"])
	return out


func _craft_tab() -> Control:
	var box := VBoxContainer.new()
	box.name = "제작"
	craft_status = Label.new()
	craft_status.clip_text = true
	box.add_child(craft_status)
	var inv := _std_tab(box)
	craft_pane = inv
	for key in S.RECIPES.keys() + S.UPGRADED.keys() + S.FURNITURE.keys() + S.FEST_PARTS.keys():
		var k: String = key
		craft_rows[k] = _card_button(inv["grid"], func(b): _draw_craft_card(b, k), func(): craft_sel = k)
		craft_rows[k].set_meta("tip", _by_hand(k)["name"] if not _by_hand(k).is_empty() else _thing_name(k))
	for cat in CRAFT_CATS: # like the 진열 shelf buttons
		var ck: String = cat[0]
		var cb := _sub_button(cat[1])
		cb.set_meta("cat", ck)
		cb.pressed.connect(func(): craft_cat = ck; craft_sel = "") # a new tab opens on its first item
		inv["bar"].add_child(cb)
	var body: VBoxContainer = inv["body"]
	var fxv := VBoxContainer.new() # a potion's effect (furniture: the night's price): a 창고-style row under a line
	fxv.add_theme_constant_override("separation", 3)
	body.add_child(fxv)
	var air := Control.new() # clear of the ingredient cells above
	air.custom_minimum_size = Vector2(0, 6)
	fxv.add_child(air)
	fxv.add_child(_pane_line())
	inv["fx"] = _chip(fxv, "hp")
	inv["needs_row"] = HFlowContainer.new()
	inv["needs_row"].add_theme_constant_override("h_separation", 6)
	body.add_child(inv["needs_row"])
	body.move_child(inv["needs_row"], fxv.get_index()) # what it takes first, then what it does
	inv["needs"] = {}
	inv["needs_for"] = ""
	inv["stars"] = _chip(body, "star", "장인의 손길로 만든 명품: ★2 / ★3 개수 (2배 값)")
	inv["sig"] = Button.new()
	inv["sig"].toggle_mode = true
	inv["sig"].focus_mode = Control.FOCUS_NONE
	inv["sig"].text = "길드 명물로 정하기"
	inv["sig"].tooltip_text = "명물은 가격 +30%, 찾는 손님이 와요 (하나만)"
	inv["sig"].toggled.connect(func(v): main.set_signature(craft_sel if v else ""))
	body.add_child(inv["sig"])
	inv["where"] = _pane_text(body)
	_auto_foot(inv, "자동 제작", func(v): main.craft_settings[craft_sel]["auto"] = v, func(n): main.set_craft_prio(craft_sel, n))
	inv["auto"].tooltip_text = "켜진 것 중 우선순위가 높은 것부터 알아서 만들어요 (재고 %d개까지)" % S.CRAFT_CAP
	inv["make"] = _foot_button(inv["foot"], "만들기") # furniture is made by hand, one at a time
	inv["make"].pressed.connect(func(): main.craft_one(craft_sel); refresh())
	return box


# Every [자동 …] toggle (발주, 제작, 요리, 게시): the same full-width button with the turning-arrow icon, last in its stack.
func _auto_toggle(parent: BoxContainer, text: String, on_toggle: Callable) -> Button:
	var b := _foot_button(parent, "", true) # a full-width foot button
	_button_face(b, "auto", text, true) # off = white, on = yellow
	b.tooltip_text = text
	b.toggled.connect(on_toggle)
	return b


# Icon and words as one group in the middle of a button (its own text stays empty): set_meta "label" + queue_redraw to
# change the words. toggle = an 자동 button: the mark stays at the left end, the words in the middle, white while off
# and yellow while on (the mark keeps its own colours).
func _button_face(b: Button, icon: String, label: String, toggle := false) -> void:
	b.set_meta("label", label)
	b.draw.connect(func():
		var tex := _ui(icon)
		var words: String = b.get_meta("label")
		var font := b.get_theme_font("font")
		var fs := b.get_theme_font_size("font_size")
		var tw := tex.get_width() + 4.0 if tex and not toggle else 0.0
		var x := roundf((b.size.x - tw - font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x) / 2.0)
		var on := b.button_pressed
		var col: Color = b.get_theme_color("font_pressed_color" if on else "font_color")
		if toggle:
			col = Color(1.0, 0.85, 0.3) if on else Color.WHITE
		if tex:
			var ix := b.get_theme_stylebox("normal").get_margin(SIDE_LEFT) if toggle else x
			b.draw_texture(tex, Vector2(ix, roundf((b.size.y - tex.get_height()) / 2.0)), Color.WHITE)
		b.draw_string(font, Vector2(x + tw, roundf((b.size.y + font.get_ascent(fs) - font.get_descent(fs)) / 2.0)), words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col))


# The foot the auto-making tabs share (제작, 요리): priority 1..5 over the [자동 …] toggle. Paint it with _prio_paint.
func _auto_foot(inv: Dictionary, text: String, on_auto: Callable, on_prio: Callable) -> void:
	inv["auto"] = _auto_toggle(inv["foot"], text, on_auto)
	var prow := HBoxContainer.new() # the picked one filled with its colour, over the [자동] button
	prow.add_theme_constant_override("separation", 2)
	inv["foot"].add_child(prow)
	inv["foot"].move_child(prow, inv["auto"].get_index())
	inv["prow"] = prow
	inv["prio"] = []
	for i in 5:
		var pb := Button.new()
		pb.text = "%d" % (i + 1)
		pb.focus_mode = Control.FOCUS_NONE
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pb.custom_minimum_size = Vector2(0, 24)
		pb.tooltip_text = "우선순위 %d (높은 것부터, 같으면 무작위)" % (i + 1)
		pb.pressed.connect(func(): on_prio.call(i + 1))
		prow.add_child(pb)
		inv["prio"].append(pb)
	inv["prio_seen"] = -1 # 0 = none lit


func _prio_paint(p: Dictionary, pri: int) -> void:
	if p["prio_seen"] == pri:
		return
	p["prio_seen"] = pri
	for i in 5:
		var col: Color = S.PRIO_COLORS[i]
		var on: bool = i + 1 == pri
		var sb := StyleBoxFlat.new()
		sb.bg_color = col if on else Color(0, 0, 0, 0.25)
		sb.border_color = col if on else Color(col, 0.45)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(3)
		var b: Button = p["prio"][i]
		for st in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			b.add_theme_stylebox_override(st, sb)
		var fc := Color(0.1, 0.08, 0.05) if on else Color(col, 0.7)
		for st in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
			b.add_theme_color_override(st, fc)


# A list card's auto marks: the priority number in the fixed right column (dim when off), the turning mark in the
# bottom-right corner (as on 발주 cards). No edge round the card: edges belong to the icon cell only.
func _draw_prio(b: Button, pri: int, on: bool) -> void:
	var font := get_theme_default_font()
	var pcol: Color = S.PRIO_COLORS[pri - 1] if on else Color(1, 1, 1, 0.3)
	var psb := StyleBoxFlat.new() # the same look as the pane's 1..5 buttons: dark cell, rounded edge in the priority colour
	psb.bg_color = Color(0, 0, 0, 0.35)
	psb.border_color = pcol
	psb.set_border_width_all(1)
	psb.set_corner_radius_all(3)
	b.draw_style_box(psb, Rect2(b.size.x - 21, 5, 15, 15))
	b.draw_string(font, Vector2(b.size.x - 21, 17), "%d" % pri, HORIZONTAL_ALIGNMENT_CENTER, 15, 11, pcol)
	if not on:
		return
	_draw_spin(b, Vector2(b.size.x - 11.0, b.size.y - 11.0))


# A 제작 card: icon in its rarity frame, name, stock and price; the auto mark turning; a bar while it is being made.
func _draw_craft_card(b: Button, k: String) -> void:
	var known: bool = _craft_known(k)
	var furn: bool = not _by_hand(k).is_empty()
	_card_icon(b, _furn_tex(k) if S.FURNITURE.has(k) else _icon(k), S.RARITY_COLORS[_craft_rarity(k)], known)
	if not known:
		return
	if furn:
		var fu := _by_hand(k)
		b.draw_string(get_theme_default_font(), Vector2(40, 16), fu["name"], HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 44, 12, Color.WHITE)
		var have: int = main.furniture.get(k, 0)
		_draw_segs(b, Vector2(40, 33), [["box", "%d" % have, Color.WHITE if have > 0 else EMPTY_COL], ["gold", "+%d" % fu["appeal"], GOLD_COL] if S.FURNITURE.has(k) else ["up", _part_short(k), GOLD_COL]])
		_draw_craft_bar(b, k)
		return
	var nm: String = S.PRODUCTS[k]["name"]
	b.draw_string(get_theme_default_font(), Vector2(40, 16), nm, HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 44, 12, Color.WHITE)
	var n: int = main.stock.get(k, 0) + main.backroom.get(k, 0)
	_draw_segs(b, Vector2(40, 33), [["box", "%d" % n, Color.WHITE if n > 0 else EMPTY_COL], ["gold", "%d" % main.base_price(k), GOLD_COL]])
	_draw_prio(b, int(main.craft_settings[k]["prio"]), main.craft_settings[k]["auto"])
	_draw_craft_bar(b, k)


# Furniture and poster parts: made by hand only, kept on main.furniture. {} for everything else.
func _by_hand(k: String) -> Dictionary:
	return S.FURNITURE.get(k, S.FEST_PARTS.get(k, {}))


func _part_short(k: String) -> String: # what a poster part adds, as short as a card needs
	var fp: Dictionary = S.FEST_PARTS[k]
	if fp["part"] == "band":
		return "D-%d" % fp["days"]
	if fp["part"] == "main" and S.MONSTERS.has(fp["target"]):
		return "열림" # a hunt's ad opens it and nothing else
	return "+%d%%" % int(round((S.FEST_AD if fp["part"] == "main" else S.FEST_DECO) * 100.0))


func _part_fx(k: String) -> String:
	var fp: Dictionary = S.FEST_PARTS[k]
	if fp["part"] == "band":
		return "행사 D-%d" % fp["days"]
	if fp["part"] == "main": # the season's own things open only while their ad is up
		var t: String = fp["target"]
		if S.MONSTERS.has(t):
			return "%s 토벌 열림" % S.MONSTERS[t]["name"]
		return "%s 열림 · 값 %s" % [S.PRODUCTS.get(t, S.DISHES.get(t, {}))["name"], _part_short(k)]
	return "%s %s" % [{"crowd": "손님", "pub": "호프 손님", "dish": "요리", "inn": "숙박비"}[fp["boost"]], _part_short(k)]


func _craft_known(k: String) -> bool:
	if S.FEST_PARTS.has(k):
		return main.fest_part_open(k)
	return main.furniture_open(k) if S.FURNITURE.has(k) else main.unlocked(k)


func _craft_rarity(k: String) -> int:
	if S.FEST_PARTS.has(k):
		return 0
	return S.FURNITURE[k]["grade"] if S.FURNITURE.has(k) else S.product_rarity(k)


func _draw_craft_bar(b: Button, k: String) -> void:
	var line: Dictionary = main.craft_line(k) # smith or alchemist: each runs on its own
	if line["product"] == k: # being made: a bar along the bottom
		var v := clampf(1.0 - line["t"] / S.CRAFT_TIME, 0.0, 1.0)
		b.draw_rect(Rect2(40, b.size.y - 5, (b.size.x - 46) * v, 3), Color(1.0, 0.85, 0.3))


func _craft_in_cat(k: String, cat: String = craft_cat) -> bool:
	if cat == "":
		return true
	return _craft_rarity(k) == int(cat)


# A recipe's needs: {key: [have, need, name]} (premium goods take basic goods from stock too).
func _craft_needs(k: String) -> Dictionary:
	var out := {}
	if S.RECIPES.has(k):
		for m in S.RECIPES[k]:
			out[m] = [main.materials.get(m, 0), S.RECIPES[k][m], S.MATERIALS[m]["name"]]
	else:
		var u: Dictionary = _by_hand(k) if not _by_hand(k).is_empty() else S.UPGRADED[k]
		for b in u.get("base", {}):
			out[b] = [main.backroom.get(b, 0), u["base"][b], S.PRODUCTS[b]["name"] + " (보유)"]
		for m in u["mats"]:
			out[m] = [main.materials.get(m, 0), u["mats"][m], S.MATERIALS[m]["name"]]
	return out


# A potion's one effect, the same everywhere: [icon, "생존률 +20%"] ([] = not a potion).
# 체력 물약 = 생존률 added (약제학 included), 스테미너 = job time saved, 엘릭서 = 생존률 against its region's hazard.
func _potion_fx(k: String) -> Array:
	if k in S.POTION_TIERS:
		return [_ui("hp"), "생존률 +%d%%" % int(round(S.potion_survive(k) * 100))]
	if S.STAMINA.has(k):
		return [_ui("clock"), "의뢰 시간 -%d%%" % int(round(S.STAMINA[k] * 100))]
	for r in S.HAZARD:
		if S.HAZARD[r] == k:
			return [_region_tex(r), "생존률 상승 (지역 위험 대비)"]
	return []


func _refresh_craft() -> void:
	var has_workshop: bool = main.lv("workshop") > 0
	craft_status.text = "공방이 없어요 (연구 탭 → 공방)"
	craft_status.visible = not has_workshop
	craft_pane["root"].visible = has_workshop
	if not has_workshop:
		return
	for cb in craft_pane["bar"].get_children(): # a group with nothing learned in it stays out; 전체 always shows
		var cc: String = cb.get_meta("cat", "")
		cb.visible = cc == "" or craft_rows.keys().any(func(x): return _craft_known(x) and _craft_in_cat(x, cc))
		if not cb.visible and cc == craft_cat:
			craft_cat = ""
	for cb in craft_pane["bar"].get_children():
		cb.button_pressed = cb.get_meta("cat", "") == craft_cat
	var first := ""
	for ck in craft_rows:
		var show: bool = _craft_in_cat(ck) and _craft_known(ck) # not learned yet: not shown (like 창고)
		craft_rows[ck].visible = show
		if show and first == "":
			first = ck
	if not craft_rows.has(craft_sel) or not craft_rows[craft_sel].visible:
		craft_sel = first if first != "" else craft_rows.keys()[0]
	for k in craft_rows:
		craft_rows[k].set_pressed_no_signal(k == craft_sel)
		craft_rows[k].queue_redraw()
	var k := craft_sel
	var p := craft_pane
	var furn: bool = not _by_hand(k).is_empty()
	p["make"].visible = furn
	p["auto"].visible = not furn
	p["prio"][0].get_parent().visible = not furn
	if furn:
		_refresh_craft_furn(p, k)
		return
	var known: bool = main.unlocked(k)
	var premium: bool = S.UPGRADED.has(k)
	var q: Array = main.premium.get(k, [0, 0])
	var quality := "★3" if q[1] > 0 else "★2" if q[0] > 0 else ""
	_pane_head(p, _icon(k), S.PRODUCTS[k]["name"], " ".join([quality, "명물" if k == main.signature else ""]).strip_edges(), not known, S.RARITY_COLORS[S.product_rarity(k)])
	p["price"].get_parent().visible = known
	p["price"].text = "%dG" % main.base_price(k)
	var fx := _potion_fx(k) if known else []
	p["fx"].get_parent().get_parent().visible = not fx.is_empty()
	if not fx.is_empty():
		p["fx"].get_parent().get_child(0).texture = fx[0]
		p["fx"].text = fx[1]
	p["needs_row"].visible = known
	p["stars"].get_parent().visible = known and premium and main.lv("craftsman") > 0
	p["stars"].text = "★2 %d · ★3 %d" % [q[0], q[1]]
	p["sig"].visible = known and premium and main.lv("signature") > 0
	p["sig"].set_pressed_no_signal(k == main.signature)
	p["where"].visible = not known
	if not known:
		p["where"].text = ("레시피 조각 %d/%d · %s 전리품에서 나와요" % [main.recipe_frags.get(k, 0), S.FRAGS_NEEDED, S.REGIONS[S.UPGRADED[k]["region"]]["name"]]) if premium else ("%s이(가) 필요해요" % S.STORAGE_NAMES[S.PRODUCTS[k]["storage"]])
	p["foot"].visible = known
	if not known:
		return
	_paint_needs(p, k)
	p["auto"].set_pressed_no_signal(main.craft_settings[k]["auto"])
	_prio_paint(p, int(main.craft_settings[k]["prio"]))


func _paint_needs(p: Dictionary, k: String) -> void:
	var needs := _craft_needs(k)
	if p["needs_for"] != k:
		p["needs_for"] = k
		for ch in p["needs_row"].get_children():
			ch.queue_free()
		p["needs"] = {}
		for m in needs:
			p["needs"][m] = _need_chip(p["needs_row"], m, needs[m][2])
	for m in needs:
		_set_need(p["needs"][m], needs[m][0], needs[m][1], true)


# The pane for a hand-made piece (furniture, poster part): what it takes, what it adds and [만들기].
func _refresh_craft_furn(p: Dictionary, k: String) -> void:
	var fu := _by_hand(k)
	var furn: bool = S.FURNITURE.has(k)
	var known: bool = _craft_known(k)
	_pane_head(p, _furn_tex(k) if furn else _icon(k), fu["name"], "", not known, S.RARITY_COLORS[_craft_rarity(k)])
	for key in ["sig", "where"]:
		p[key].visible = false
	p["price"].get_parent().visible = false
	p["stars"].get_parent().visible = false
	p["fx"].get_parent().get_parent().visible = known
	p["fx"].get_parent().get_child(0).texture = _ui("gold" if furn else "up")
	p["fx"].text = "숙박비 +%dG" % fu["appeal"] if furn else _part_fx(k)
	p["needs_row"].visible = known
	p["foot"].visible = known
	if not known:
		return
	_paint_needs(p, k)
	var needs := _craft_needs(k)
	p["make"].disabled = main.craft_line(k)["product"] != "" or needs.values().any(func(n): return n[0] < n[1])


# ---------- 지도: pixel-art world map (left) + region info (right) ----------

var region_icons: HFlowContainer
var region_icons_seen := "" # region the demand/loot icons were built for
var map_list: VBoxContainer       # 지도 tab: regions with their incoming requests indented under them
var mini_map: Control             # the wide picture map on top of the region details: a tap picks a region
var map_rows := {}                 # region -> {bar, badge} (live parts)
var map_fold := {}                 # region -> its sub rows are shown (remembered while the game runs)
var map_list_seen := ""
var map_offer_mode := false        # the right side shows the picked request (else the picked region)
var region_view: VBoxContainer
var region_title: Label
var region_grade: Label
var region_bar: ProgressBar
var upg_group := 0             # the 연구 list shows one of UPG_GROUPS
var upg_cur := 0              # the picked row's kind: 0 guild upgrade, 1 연금실 research
var upg_pick := "u:sets"  # the picked row: u:<upgrade> · r:<research>
var upg_list_key := ""        # what the 연구 list was last built from
var lab_sel := "r_pudding"
var region_badge: TextureRect
var region_pic: TextureRect   # the region's little icon, before its name
var region_people: HFlowContainer # the region's monsters, as framed pictures
var region_desc: Label          # the picked region's two lines
var region_surv: Label
var region_far: Label
const GRADE_COLORS := [Color(0.6, 0.6, 0.6), Color(0.8, 0.55, 0.35), Color(0.8, 0.86, 0.92), Color(0.55, 0.8, 1.0), Color(1.0, 0.82, 0.25)] # D C B A S


# A named row of picture cells in the region pane; returns the box the cells go into.
func _region_row(title: String, into: Control = null) -> HFlowContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	var l := Label.new()
	l.text = title
	l.custom_minimum_size = Vector2(40, 0)
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", PANE_DIM)
	h.add_child(l)
	var flow := HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", 3)
	flow.add_theme_constant_override("v_separation", 3)
	h.add_child(flow)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	(into if into else region_view).add_child(h)
	return flow


# How far a region is, in words (by its job-time factor).
func _far_word(x: float) -> String:
	for step in [[1.0, "가까움"], [1.1, "조금 멂"], [1.2, "멂"], [1.35, "아주 멂"]]:
		if x <= step[0] + 0.001:
			return step[1]
	return "끝자락"


func _map_tab() -> Control:
	var box := HBoxContainer.new()
	box.name = "의뢰"
	box.add_theme_constant_override("separation", 8)
	map_list = VBoxContainer.new()
	map_list.add_theme_constant_override("separation", 2)
	var lsc := ScrollContainer.new()
	lsc.custom_minimum_size = Vector2(216, 0)
	lsc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	map_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lsc.add_child(map_list)

	var side := VBoxContainer.new() # the picked region's details, or the picked request's choices
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.size_flags_vertical = Control.SIZE_EXPAND_FILL
	region_view = VBoxContainer.new()
	region_view.add_theme_constant_override("separation", 3)
	side.add_child(region_view)
	mini_map = Control.new()
	mini_map.custom_minimum_size = Vector2(MINI_SIZE.x, MINI_H) * MINI_SCALE
	mini_map.clip_contents = true
	mini_map.size_flags_horizontal = Control.SIZE_SHRINK_CENTER # the picture's own size: pixel art stays sharp
	mini_map.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mini_map.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mini_map.draw.connect(_draw_mini)
	mini_map.gui_input.connect(_mini_input)
	var mframe := _map_frame(region_view, 4) # the wide map framed too
	mframe.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mframe.add_child(mini_map)
	var rcol := VBoxContainer.new() # under the map: icon, name, grade, gauge on one line; locked: the unlock button on its right
	rcol.add_theme_constant_override("separation", 2)
	region_view.add_child(rcol)
	var grow := HBoxContainer.new()
	grow.add_theme_constant_override("separation", 6)
	rcol.add_child(grow)
	region_pic = _pic(null)
	region_pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	grow.add_child(region_pic)
	region_title = Label.new()
	region_title.add_theme_font_size_override("font_size", 14)
	region_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.5))
	grow.add_child(region_title)
	region_badge = _pic(null)
	_grade_size(region_badge)
	grow.add_child(region_badge)
	region_grade = Label.new() # the grade as a letter, only while its badge art is missing
	region_grade.add_theme_font_size_override("font_size", 11)
	grow.add_child(region_grade)
	region_bar = ProgressBar.new()
	region_bar.show_percentage = false
	region_bar.custom_minimum_size = Vector2(MAP_BAR_W, 10) # as short as the list's gauges
	region_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_gauge_skin(region_bar)
	grow.add_child(region_bar)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grow.add_child(gap)
	var grow2 := HBoxContainer.new() # 생존 · 거리 on their own line: the column is narrow
	grow2.add_theme_constant_override("separation", 6)
	rcol.add_child(grow2)
	region_surv = _chip(grow2, "skull", "생존률: 크게 다쳤을 때 살아 돌아올 확률 (체력 물약이 올려요)")
	region_surv.get_parent().get_child(0).texture = _skull_tex()
	region_far = _chip(grow2, "clock")
	region_action = _foot_button(grow, "") # unlock, at the right end of the name line: the same button as 연구's buy
	region_action.size_flags_horizontal = Control.SIZE_SHRINK_END
	region_action.custom_minimum_size = Vector2(72, 26)
	region_action.clip_text = false
	region_action.pressed.connect(func(): main.unlock_region(selected_region))
	var folk := VBoxContainer.new() # the region in two lines, what comes back from it, what lives there
	folk.add_theme_constant_override("separation", 2)
	region_view.add_child(folk)
	region_desc = _pane_text(folk)
	region_desc.add_theme_font_size_override("font_size", 12)
	region_icons = _region_row("전리품", folk)
	region_people = _region_row("몬스터", folk)
	map_offer_box = VBoxContainer.new()
	map_offer_box.size_flags_vertical = Control.SIZE_EXPAND_FILL # the request card takes the whole height
	side.add_child(map_offer_box)

	var sc := ScrollContainer.new()
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.add_child(side)
	var right := _map_frame(box)
	right.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN # the narrow detail column: just the map, the supply row and the numbers
	right.custom_minimum_size.x = MINI_SIZE.x * MINI_SCALE + 32
	right.add_child(sc)
	var lframe := _map_frame(box)
	lframe.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lframe.add_child(lsc) # details on the left, the region list on the right, as in the other tabs
	return box


# A 지도 tab frame: the same stitched box as the 진열 card bag.
func _map_frame(parent: Control, pad := 8) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", _art_box("inv_bg", INV_BG_MARGINS, pad,
		_flat(Color(0.13, 0.09, 0.07), Color(0.38, 0.26, 0.15), 3, 6)))
	parent.add_child(pc)
	return pc


const ROW_TINT := {"region": Color(0.14, 0.095, 0.045), "sub": Color(0.09, 0.08, 0.065), "job": Color(0.13, 0.075, 0.055)} # one tone per kind of row, all much darker than the gold edge
const TREE_STEP := 8.0 # the 지도 list indents this much per level, with an ㄴ line


# One row of the region list. With on_pick the whole row is a target (frame, brighter, lights up on hover);
# without it the row only shows something (no frame, dim). level 1, 2 = under a region, drawn as ㄴ, ㄴㄴ.
# The 지도 list only indents (no ㄴ lines there).
# off = can be picked but not in use yet (a locked region): dark, grey edge, dim contents.
func _list_row(level: int, kind: String, picked: bool, on_pick := Callable(), off := false, into: Control = null) -> HBoxContainer:
	var live := on_pick.is_valid()
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(0, 26)
	var tint: Color = ROW_TINT[kind]
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.22, 0.155, 0.05) if picked else Color(0.07, 0.062, 0.055) if off else tint if live else Color(tint.darkened(0.3), 0.6)
	sb.border_color = Color(1.0, 0.85, 0.3) if picked else Color(0.5, 0.5, 0.5, 0.25) if off else Color(1.0, 0.85, 0.5, 0.6)
	sb.set_border_width_all(2 if picked else 1 if live else 0)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	pc.add_theme_stylebox_override("panel", sb)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_child(h)
	if live:
		pc.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var hot := sb.duplicate() as StyleBoxFlat # hover: lighter, with a clear edge
		hot.bg_color = sb.bg_color.lightened(0.12)
		if not picked:
			hot.border_color = Color(1.0, 0.85, 0.5, 0.9)
		if off and not picked:
			h.modulate = Color(1, 1, 1, 0.7)
		pc.mouse_entered.connect(func(): pc.add_theme_stylebox_override("panel", hot))
		pc.mouse_exited.connect(func(): pc.add_theme_stylebox_override("panel", sb))
		pc.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				on_pick.call())
	else:
		h.modulate = Color(1, 1, 1, 0.5)
	if level > 0:
		var tree := Control.new() # ㄴ per level, thin lines
		tree.custom_minimum_size = Vector2(TREE_STEP * level + 2, 0)
		tree.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tree.draw.connect(func():
			if not into: # 지도: indent only
				return
			var col := Color(1.0, 0.85, 0.5, 0.45)
			for i in level:
				var x := 2.0 + i * TREE_STEP
				tree.draw_line(Vector2(x, 2), Vector2(x, tree.size.y / 2), col, 1.0)
				tree.draw_line(Vector2(x, tree.size.y / 2), Vector2(x + TREE_STEP - 2, tree.size.y / 2), col, 1.0))
		h.add_child(tree)
	(into if into else map_list).add_child(pc) # the 지도 list unless another list asks for the row
	return h


func _ignore(c: Control) -> Control:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


# Regions in order; under each open one, its incoming requests (monster, region, rank, ×N, ‼). Rebuilt when they change.
const MINI_SIZE := Vector2(340, 96) # art/ui/map_base.png; map_fog_<region>.png lies over it at the same origin
const MINI_SCALE := 0.8 # the wide map shrunk to the narrow detail column (nearest filter)
const MINI_H := 60.0  # how much of its height shows ...
const MINI_TOP := 16.0 # ... starting here (the markers sit between 22 and 50)
const MINI_SPOTS := {"meadow": Vector2(66, 46), "forest": Vector2(124, 38), "mine": Vector2(182, 50),
	"snow": Vector2(240, 36), "dragon": Vector2(300, 44)} # guild at the left edge, farther = more to the right


func _draw_mini() -> void:
	var c := mini_map
	var font := get_theme_default_font()
	var base := _ui("map_base")
	var art: bool = base != null and base.get_size() == MINI_SIZE # plain ground until the wide pictures exist
	c.draw_set_transform(Vector2(0, -MINI_TOP * MINI_SCALE), 0.0, Vector2.ONE * MINI_SCALE)
	if art:
		c.draw_texture(base, Vector2.ZERO)
	else:
		c.draw_style_box(_flat(Color(0.3, 0.36, 0.2), Color(0.55, 0.42, 0.28), 2, 4), Rect2(Vector2.ZERO, MINI_SIZE))
		c.draw_rect(Rect2(8, MINI_SPOTS["meadow"].y - 8, 16, 16), Color(0.7, 0.3, 0.2)) # the guild
	for k in MINI_SPOTS: # all the fog first, so no marker sits under a neighbour's cloud
		var fog := _ui("map_fog_" + k)
		if main.region_open(k):
			continue
		if art and fog:
			c.draw_texture(fog, Vector2.ZERO)
		elif not art:
			c.draw_circle(MINI_SPOTS[k], 24.0, Color(0.6, 0.62, 0.68, 0.85))
	for k in MINI_SPOTS:
		var at: Vector2 = MINI_SPOTS[k]
		var open: bool = main.region_open(k)
		if k == selected_region:
			c.draw_arc(at, 16.0, 0.0, TAU, 32, Color(0.1, 0.07, 0.03), 5.0, true)
			c.draw_arc(at, 16.0, 0.0, TAU, 32, Color(1.0, 0.85, 0.3), 3.0, true)
		if not open:
			var mark := _lock_tex()
			if mark:
				c.draw_texture_rect(mark, Rect2((at - mark.get_size()).round(), mark.get_size() * 2.0), false, _shine() if _can_unlock(k) else Color.WHITE)
		else:
			var g: int = main.region_progress[k]["grade"]
			var flag := _ui("grade_" + S.GRADES[g].to_lower())
			if flag:
				c.draw_texture_rect(flag, Rect2((at - flag.get_size()).round(), flag.get_size() * 2.0), false) # same size as the locks
			else:
				var letter: String = S.GRADES[g]
				var w := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x + 5
				c.draw_rect(Rect2(at - Vector2(w / 2.0, 6), Vector2(w, 12)), GRADE_COLORS[g])
				c.draw_string(font, at + Vector2(-w / 2.0 + 2, 4), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.12, 0.08, 0.04))


func _mini_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		return
	for k in MINI_SPOTS:
		if (e.position / MINI_SCALE + Vector2(0, MINI_TOP)).distance_to(MINI_SPOTS[k]) <= 28.0:
			selected_region = k
			map_offer_mode = false


# ---------- locked regions: the padlock marks them; they are unlocked with the button in the detail ----------
func _lock_tex() -> Texture2D:
	return _ui("lock") # the padlock, not the grade-badge shaped grade_lock


func _can_unlock(k: String) -> bool:
	return main.region_ready(k) and main.honor >= int(S.REGIONS[k]["unlock"])


func _shine() -> Color: # a lock that can be opened now glows on and on (nothing to catch)
	var t := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * 4.0)
	return Color(1.0, 0.95, 0.6).lerp(Color(2.2, 1.9, 0.8), t)


func _lock_button(k: String) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.icon = _lock_tex()
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.custom_minimum_size = Vector2(MAP_GRADE_W, 22) # no wider than the flag's cell: the same column
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for st in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, _flat(Color(0, 0, 0, 0.25) if st != "hover" else Color(1.0, 0.85, 0.4, 0.25), Color(1.0, 0.85, 0.5, 0.5), 1, 1))
	if _can_unlock(k):
		var tw := b.create_tween().set_loops()
		tw.tween_property(b, "self_modulate", Color(2.2, 1.9, 0.8), 0.6)
		tw.tween_property(b, "self_modulate", Color(1.0, 0.95, 0.6), 0.6)
	b.pressed.connect(func():
		selected_region = k
		map_offer_mode = false)
	return b


# Opens 지도 with the region of a waiting request unfolded. For main's 새 의뢰 chip.
func show_offers() -> void:
	var list: Array = main.job_offers
	if not list.is_empty():
		selected_region = main.job_region(list[0])
		map_fold[selected_region] = true
	map_offer_mode = false
	main._chip_pressed("의뢰")



# What 지도 lists: a posted one stays, to be changed on the same card. Season hunts come only from the poster.
func _map_offers() -> Array:
	return (main.job_offers + main.jobs).filter(func(o): return not _seasonal(o["monster"]))


func _seasonal(m: String) -> bool:
	return S.MONSTERS.get(m, {}).has("season")


# Left: the regions in order; under an unfolded one its requests (new and posted), then the hall of fame.
func _refresh_map_list() -> void:
	var offers: Array = _map_offers()
	var ids: Array = offers.map(func(o): return o["id"])
	if map_offer_mode and not offer_sel in ids:
		map_offer_mode = false
	var key := "%s|%s|%s|%s|%s|%s|%d" % [str(map_fold), ",".join(main.deep_regions), ",".join(main.unlocked_regions), ",".join(ids.map(func(i): return str(i))), selected_region, map_offer_mode, offer_sel]
	key += "|" + ",".join(S.REGIONS.keys().map(func(k): return str(main.region_ready(k))))
	key += "|%d" % main.jobs_version
	mini_map.queue_redraw() # grades, fog and counts are drawn live
	if key != map_list_seen:
		map_list_seen = key
		for ch in map_list.get_children():
			ch.queue_free()
		map_rows.clear()
		for k in S.REGIONS:
			var rk: String = k
			var open: bool = main.region_open(k)
			var h := _list_row(0, "region", not map_offer_mode and k == selected_region, func():
				if open:
					map_fold[rk] = not map_fold.get(rk, false) # tap again to fold
				selected_region = rk
				map_offer_mode = false, not open and not main.region_ready(k))
			h.get_parent().custom_minimum_size.y = 40 # a region is a two-line row: told apart from its hunts
			h.add_child(_ignore(_pic(_region_tex(k)))) # region | name, count | grade flag or lock | gauge (fixed columns on the right)
			var nm := Label.new()
			nm.text = S.REGIONS[k]["name"]
			nm.add_theme_color_override("font_color", Color(1, 0.95, 0.85) if open or main.region_ready(k) else Color(0.62, 0.6, 0.57))
			h.add_child(_ignore(nm))
			var here: Array = offers.filter(func(o): return main.job_region(o) == rk)
			here.sort_custom(func(a, b): return a["id"] < b["id"] if a.has("state") == b.has("state") else b.has("state")) # new ones first
			_count_badge(h, here.size()) # the region's requests, seen even while folded
			var gap := Control.new()
			gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(_ignore(gap))
			var bar := ProgressBar.new()
			bar.show_percentage = false
			bar.custom_minimum_size = Vector2(MAP_BAR_W, 10)
			_gauge_skin(bar)
			bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			bar.modulate.a = 1.0 if open else 0.0 # keeps its room so the columns stay put
			var gcell := CenterContainer.new() # conquest grade flag; a lock button while closed
			gcell.custom_minimum_size = Vector2(MAP_GRADE_W, GRADE_PX)
			var badge := Label.new()
			badge.custom_minimum_size = Vector2(16, 0)
			badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			badge.add_theme_color_override("font_color", Color(0.12, 0.08, 0.04))
			var bsb := StyleBoxFlat.new()
			bsb.set_corner_radius_all(2)
			badge.add_theme_stylebox_override("normal", bsb)
			var gpic := _pic(null)
			_grade_size(gpic)
			gcell.add_child(_ignore(badge))
			gcell.add_child(_ignore(gpic))
			if not open:
				badge.visible = false
				gpic.visible = false
				var lk := _lock_button(rk)
				gcell.add_child(lk)
			h.add_child(gcell if not open else _ignore(gcell))
			h.add_child(_ignore(bar))
			map_rows[k] = {"badge": badge, "gpic": gpic, "bar": bar, "open": open}
			if not open or not map_fold.get(k, false):
				continue
			_offer_rows(here, k) # the region's requests right under it (deep ones mixed in)
	for k in map_rows: # live: grade and conquest bar
		var r: Dictionary = map_rows[k]
		var g: int = main.region_progress[k]["grade"]
		if r["open"]:
			var art := _ui("grade_" + S.GRADES[g].to_lower()) # badge picture when there is one
			r["gpic"].texture = art
			r["badge"].visible = art == null
			r["badge"].text = S.GRADES[g]
			r["badge"].get_theme_stylebox("normal").bg_color = GRADE_COLORS[g]
		r["bar"].value = main.region_progress[k]["pct"]


const JOB_STATES := {"posted": "게시 중", "taken": "출동 중", "returning": "복귀"}
const JOB_ICONS := {"posted": "wanted_mini", "taken": "atk", "returning": "box"}
const MAP_BAR_W := 44.0   # 지도 list: the gauge column
const MAP_GRADE_W := 20.0 # 지도 list: the grade column ...
const GRADE_PX := 18.0    # ... and the grade mark's size in it and on the name line


# A small gold count on a list row (nothing when 0).
func _count_badge(h: HBoxContainer, n: int) -> void:
	if n <= 0:
		return
	var l := Label.new()
	l.text = str(n)
	l.add_theme_font_size_override("font_size", 10)
	l.add_theme_color_override("font_color", Color(0.12, 0.08, 0.04))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1.0, 0.8, 0.3)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	l.add_theme_stylebox_override("normal", sb)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(_ignore(l))


# The incoming requests under a sub area: monster, name, where a posted one stands.
func _offer_rows(list: Array, k: String) -> void:
	for o in list:
		var id: int = o["id"]
		var oh := _list_row(1, "job", map_offer_mode and id == offer_sel, func():
			offer_sel = id
			map_offer_mode = true
			main.seen_job(id))
		var face := _frame_cell(oh, _mon_tex(o["monster"]), S.RARITY_COLORS[TIER_EDGE[_orank(o)]], "", 22.0) # who is hunted (교역: what comes back), edged by tier
		face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_ignore(face)
		var cl := Label.new()
		cl.text = S.job_title(o)
		cl.clip_text = true
		cl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		oh.add_child(_ignore(cl))
		var st := HBoxContainer.new() # where a posted one stands, then ⟳ at the end while 자동 게시 is on
		st.custom_minimum_size = Vector2(MAP_BAR_W + MAP_GRADE_W + 8, 0)
		st.alignment = BoxContainer.ALIGNMENT_END
		if o.get("state", "") == "posted": # only the board mark; out and coming back show nothing here
			st.add_child(_ignore(_pic(_ui(JOB_ICONS["posted"]))))
		if main.job_auto(id):
			var spin := _pic(_ui("auto"))
			spin.self_modulate = Color(0.7, 1.0, 0.7)
			st.add_child(_ignore(spin))
		oh.add_child(_ignore(st))
		oh.get_parent().tooltip_text = "%s · %dG%s" % [S.job_title(o), o.get("bounty", o["reward"]), " · " + JOB_STATES["posted"] if o.get("state", "") == "posted" else ""]


# Right side: the picked request's choices (rebuilt when the pick changes), or the picked region's details.
func _refresh_map_offers() -> void:
	region_view.visible = not map_offer_mode
	var host: VBoxContainer = map_offer_box # bounty and supplies are set here only (the 게시 tab just posts)
	var on := map_offer_mode
	map_offer_box.visible = on # empty, it would still take the height and push the rest down
	var key := "%s|%d|%d" % [on, offer_sel, main.jobs_version]
	if key == map_offers_seen:
		return
	map_offers_seen = key
	for ch in map_offer_box.get_children():
		ch.queue_free()
	side.clear()
	if not on:
		return
	for o in _map_offers():
		if o["id"] == offer_sel:
			_offer_side(host, o)


# The one look of a gauge: a tan 1px outline round a near-black trough, a bright fill inside it.
func _gauge_skin(bar: ProgressBar) -> void:
	bar.add_theme_stylebox_override("background", _flat(Color(0.03, 0.02, 0.01), Color(0.78, 0.62, 0.38), 1, 0))
	var fill := _flat(Color(1.0, 0.82, 0.25), Color(1.0, 0.82, 0.25), 0, 0)
	fill.set_expand_margin_all(-1) # inside the outline
	bar.add_theme_stylebox_override("fill", fill)


# A grade mark drawn bigger than its 12 px art.
func _grade_size(r: TextureRect) -> void:
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.custom_minimum_size = Vector2(GRADE_PX, GRADE_PX)
	r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _has_job(region: String) -> bool:
	return main.jobs.any(func(j): return main.job_region(j) == region)


func _by_weight(weights: Dictionary) -> Array: # keys, heaviest first
	var keys := weights.keys()
	keys.sort_custom(func(a, b): return weights[a] > weights[b])
	return keys


func _refresh_map() -> void:
	_refresh_map_list()

	var k := selected_region
	var r: Dictionary = S.REGIONS[k]
	var open: bool = main.region_open(k)
	var p: Dictionary = main.region_progress[k]
	var g: int = p["grade"]
	region_title.text = r["name"]
	region_pic.texture = _region_tex(k)
	var art := _ui("grade_" + S.GRADES[g].to_lower())
	region_badge.texture = art
	region_badge.visible = open and art != null
	region_grade.visible = open and art == null # the letter while its badge art is missing
	region_grade.text = S.GRADES[g]
	region_grade.add_theme_color_override("font_color", GRADE_COLORS[g].lightened(0.2))
	region_bar.visible = open
	region_bar.value = p["pct"]
	region_surv.text = "생존 %d%%" % int(round(main.survival(k) * 100))
	var deep_open: bool = k in main.deep_regions
	region_far.text = _far_word(S.REGION_FAR[k])
	var times: Array = S.MONSTERS.keys().filter(func(m): return S.MONSTERS[m]["region"] == k and not _seasonal(m) and (deep_open or not S.MONSTERS[m].get("deep", false))) \
		.map(func(m): return int(round(S.job_time({"monster": m, "count": main.job_count_now(m)}))))
	region_far.get_parent().tooltip_text = "거리: 의뢰에 %d~%d시간 걸려요" % [S.game_hours(times.min()), S.game_hours(times.max())] if not times.is_empty() else ""
	region_desc.text = r["desc"]
	var sig := "%s|%s" % [k, deep_open]
	if region_icons_seen != sig: # pictures only; the names come up on a long press
		region_icons_seen = sig
		for box in [region_people, region_icons]:
			for ch in box.get_children():
				ch.queue_free()
		var brown := Color(0.55, 0.42, 0.28)
		for m in S.MONSTERS: # what is hunted here; the deep ones stay dark until the deep area opens
			if S.MONSTERS[m]["region"] != k or _seasonal(m):
				continue
			var seen: bool = deep_open or not S.MONSTERS[m].get("deep", false)
			_frame_cell(region_people, _mon_tex(m), Color(0.7, 0.36, 0.3) if seen else Color(0.35, 0.3, 0.27),
				S.MONSTERS[m]["name"] if seen else "%s급 정복 시 열림" % S.GRADES[S.DEEP_GRADE], 30.0, seen)
		for item in _by_weight(r["loot"]):
			_frame_cell(region_icons, _icon(item), brown, "전리품: %s" % S.MATERIALS[item]["name"], 30.0)
	region_surv.get_parent().visible = open
	region_far.get_parent().visible = open
	region_action.visible = not open
	if not open: # paid in 명예; what is missing shows only as a red number
		var off: bool = not _can_unlock(k) # set once per frame: flipping it cancels a click in progress
		region_action.text = "%d" % r["unlock"]
		region_action.icon = _ui("star")
		region_action.add_theme_color_override("font_disabled_color", Color(1.0, 0.45, 0.4) if main.region_ready(k) else Color(0.6, 0.6, 0.6)) # red = 명예 short, grey = a condition is missing
		region_action.tooltip_text = "" if main.region_ready(k) else " · ".join(r["req"].map(func(q): return "%s %s급 필요" % [S.REGIONS[q]["name"], S.GRADES[r["need"]]]))
		region_action.disabled = off
		region_action.self_modulate = Color.WHITE if off else _shine() # glows with its padlock while it can be bought


# Guild upgrades in list order: key -> parent ("" = root)
const UPGRADE_TREE := {
	"fridge": "", "sets": "",
	"workshop": "", "forge": "workshop", "forge_size": "forge", "cold": "", "hot": "",
	"craftsman": "workshop", "signature": "workshop",
	"cleaner": "", "candle": "cleaner",
	"pub": "", "pub_tables": "pub", "pub_chairs": "pub", "pub_tap": "pub", "pub_sets": "pub", "toilet": "pub",
	"pub_snack": "pub", "pub_bard": "pub_snack", "inn": "pub", "inn_rooms": "inn",
	"ad": "", "supplier": "", "appraiser": "", "showcase": "", "board_size": "", "board_appeal": "board_size",
	"design": "", # not in main.upgrades: each display's style, see _upg
}

# The 연구 list's groups (2026-12-12 사용자). The heads (main.AUTO_OPEN: 호프·공방·청소부 1) open by
# themselves and are not listed, nor are main.RANK_GIFTS (room grows with the guild rank). 레시피 is every r_* research.
const UPG_GROUPS := [
	["가게", ["sets", "ad", "board_appeal", "supplier", "appraiser", "cleaner", "candle", "design"]],
	["호프", ["pub_tap", "pub_sets", "pub_snack", "pub_bard", "toilet", "inn"]],
	["공방", ["forge", "craftsman", "signature", "fridge"]],
	["레시피", []],
]
const UPG_UNDER := ["pub_bard"] # one ㄴ deeper: it follows the row before it
const UPG_HEADS := ["", "pub", "workshop", ""] # the upgrade a group's head row stands for ("" = a name only)


# 연구: the 의뢰 list on the right, one group at a time (the bar's buttons), the picked entry on the left.
func _upgrade_tab() -> Control:
	var box := VBoxContainer.new()
	box.name = "연구"
	var inv := _std_tab(box)
	inv["sub"].visible = false
	var lvl: Label = inv["tag"] # "Lv n/max" on its own line over the name
	var head_col: Node = inv["title"].get_parent()
	inv["title"].remove_child(lvl)
	head_col.add_child(lvl)
	head_col.move_child(lvl, 0)
	lvl.add_theme_font_size_override("font_size", 11)
	var body: VBoxContainer = inv["body"]
	inv["desc"] = _pane_text(body)
	inv["mats"] = HBoxContainer.new() # 연금실: the 명예 it costs (red when short), then the time
	inv["mats"].add_theme_constant_override("separation", 8)
	body.add_child(inv["mats"])
	inv["reqs"] = HFlowContainer.new() # what has to come first, as icon cells
	body.add_child(inv["reqs"])
	inv["need"] = _pane_text(body)
	inv["need"].add_theme_color_override("font_color", Color(1.0, 0.55, 0.45))
	for l in [inv["desc"], inv["need"]]:
		l.add_theme_font_size_override("font_size", 12)
	inv["buy"] = _foot_button(inv["foot"], "")
	inv["buy"].pressed.connect(func():
		if upg_cur == 1:
			main.start_research(lab_sel)
		elif selected_upgrade == "design":
			main.upgrade_style(_upg("design")["slot"])
		else:
			main.buy(selected_upgrade))
	upgrade_pane = inv
	inv["grid"].columns = 1
	inv["grid"].add_theme_constant_override("v_separation", 2)
	for i in UPG_GROUPS.size():
		var gb := _sub_button(UPG_GROUPS[i][0])
		gb.pressed.connect(func():
			_upg_show(i)
			grid_scroll_top())
		inv["bar"].add_child(gb)
	return box


func _upg_show(i: int) -> void: # a group, with its first entry picked
	upg_group = i
	upg_pick = _upg_rows()[1]["id"] # the first entry under the head
	refresh()


func grid_scroll_top() -> void:
	upgrade_pane["grid"].get_parent().scroll_vertical = 0


# One row of the list: {id, level, name, tex, state (max/some/open/locked/busy), lv, max}.
func _upg_row(id: String, level: int, name: String, tex: Texture2D, state: String, lv := 0, top := 0) -> Dictionary:
	return {"id": id, "level": level, "name": name, "tex": tex, "state": state, "lv": lv, "max": top}


func _guild_row(key: String, level: int) -> Dictionary:
	var e := _upg(key)
	var rank_locked: bool = e["level"] == 0 and not _upg_open(key) # bought levels stay, so only unbought ones look locked
	var state := "max" if e["level"] >= e["max"] else "some" if e["level"] > 0 else "locked" if rank_locked or not _upgrade_parent_ok(key) else "open"
	return _upg_row("u:" + key, level, e["label"], _upg_icon(key), state, e["level"], e["max"])


# A 연금실 research row (nothing can be researched before the 연금실 is bought).
func _lab_row(k: String, level: int) -> Dictionary:
	var l: int = S.rlv(k)
	var top: int = S.research_max(k)
	var rank: int = S.RESEARCH[k].get("rank", 0)
	var low: bool = main.rep_level() < rank # the guild rank that opens it, as a badge on the row
	var locked: bool = main.lv("fridge") == 0 or low
	var state := "busy" if k == main.researching.get("key", "") else "max" if l >= top else "some" if l > 0 else "locked" if locked else "open"
	var row := _upg_row("r:" + k, level, S.RESEARCH[k]["name"].trim_prefix("레시피: "), _lab_icon(k), state, l, top)
	row["rank"] = rank if low else 0
	return row


func _upg_rows() -> Array:
	var rows := []
	var head: String = UPG_HEADS[upg_group]
	var rank: int = S.UPGRADE_REP.get(head, 0) # 가게 is open from the start (F)
	rows.append({"id": "u:" + head if head != "" else "", "level": 0, "name": UPG_GROUPS[upg_group][0], "head": true,
		"rank": rank if UPG_GROUPS[upg_group][0] != "레시피" else -1, "low": main.rep_level() < rank, "state": ""})
	for key in UPG_GROUPS[upg_group][1]:
		rows.append(_guild_row(key, 1 + int(key in UPG_UNDER)))
	if UPG_GROUPS[upg_group][0] == "레시피":
		for k in S.RESEARCH: # in data order: the ranks that open them
			if k.begins_with("r_"):
				rows.append(_lab_row(k, 1))
	return rows


func _upg_tap(e: Dictionary) -> void:
	upg_pick = e["id"]
	refresh()


func _upg_list() -> void:
	var rows := _upg_rows()
	var sig := "%s|%s" % [upg_pick, rows]
	if sig == upg_list_key:
		return
	upg_list_key = sig
	var grid: GridContainer = upgrade_pane["grid"]
	for ch in grid.get_children():
		grid.remove_child(ch)
		ch.queue_free()
	for x in rows:
		var e: Dictionary = x
		if e.has("head"):
			_upg_head(e, grid)
			continue
		var locked: bool = e["state"] == "locked"
		var h := _list_row(e["level"], "job", e["id"] == upg_pick, func(): _upg_tap(e), locked, grid)
		var row: Control = h.get_parent()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cell := _frame_cell(h, e["tex"], Color(0.55, 0.42, 0.28), "", 22.0)
		cell.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_ignore(cell)
		var nm := Label.new()
		nm.text = e["name"]
		nm.clip_text = true
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(_ignore(nm))
		if e.get("rank", 0) > 0:
			var badge := _pic(_ui("rank_" + S.GUILD_RANKS[e["rank"]]))
			badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(_ignore(badge))
		var num := Label.new()
		num.text = "%d/%d" % [e["lv"], e["max"]]
		num.custom_minimum_size = Vector2(28, 0)
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		num.add_theme_font_size_override("font_size", 11)
		if e["state"] == "max":
			num.add_theme_color_override("font_color", Color(0.7, 1.0, 0.65))
		h.add_child(_ignore(num))
		var mark := _pic(_lock_tex() if locked else _ui("ok") if e["state"] == "max" else _ui("clock") if e["state"] == "busy" else null)
		mark.custom_minimum_size = Vector2(12, 12)
		mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(_ignore(mark))


# A group's head, as the 의뢰 list's region rows: its name and the guild rank that opens it, dim until then.
func _upg_head(e: Dictionary, grid: Control) -> void:
	var tap: Callable = func(): _upg_tap(e)
	var h := _list_row(0, "region", e["id"] != "" and e["id"] == upg_pick, tap if e["id"] != "" else Callable(), false, grid)
	var row: Control = h.get_parent()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.custom_minimum_size.y = 40
	if e["id"] == "": # not tappable, so _list_row gave it no edge: the same one as the other rows, no lighter
		var edged := row.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
		edged.border_color = Color(1.0, 0.85, 0.5, 0.6)
		edged.set_border_width_all(1)
		row.add_theme_stylebox_override("panel", edged)
	h.modulate = Color(1, 1, 1, 0.5) if e["low"] else Color.WHITE
	var nm := Label.new()
	nm.text = e["name"]
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(_ignore(nm))
	if e["rank"] >= 0:
		var badge := _pic(_ui("rank_" + S.GUILD_RANKS[e["rank"]]))
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(_ignore(badge))
		var pad := Control.new() # in line with the lock column below
		pad.custom_minimum_size = Vector2(12, 0)
		h.add_child(_ignore(pad))


# [[picture, hover name]] the picked entry still waits for.
func _show_reqs(reqs: Array) -> void:
	var box: HFlowContainer = upgrade_pane["reqs"]
	box.visible = not reqs.is_empty()
	var sig := str(reqs)
	if box.get_meta("sig", "") == sig:
		return
	box.set_meta("sig", sig)
	for ch in box.get_children():
		ch.queue_free()
	for r in reqs:
		_frame_cell(box, r[0], Color(0.55, 0.42, 0.28), r[1])


func _upg_icon(key: String) -> Texture2D: # art/ui/upg_<key>.png (main.gd does not load them), else the tab's arrow
	if not icons.has("upg_" + key):
		var path := "res://art/ui/upg_%s.png" % key
		icons["upg_" + key] = load(path) if ResourceLoader.exists(path) else _ui("tab_upgrade")
	return icons["upg_" + key]


func _lab_icon(k: String) -> Texture2D:
	var r: Dictionary = S.RESEARCH[k]
	return _icon(r["dish"]) if r.has("dish") else _icon(r["mats"].keys()[0])


func _refresh_lab() -> void:
	var busy: String = main.researching.get("key", "")
	var r: Dictionary = S.RESEARCH[lab_sel]
	var lv: int = S.rlv(lab_sel)
	var top: int = S.research_max(lab_sel)
	var p := upgrade_pane
	_pane_head(p, _lab_icon(lab_sel), r["name"], "Lv %d/%d" % [lv, top], false)
	p["price"].get_parent().visible = false
	p["desc"].text = r["desc"]
	var cost: int = main.research_cost(lab_sel) # 명예
	if not p.has("honor"):
		p["honor"] = _chip(p["mats"], "star", "명예: 의뢰를 마치면 쌓여요")
		p["time"] = _chip(p["mats"], "clock", "걸리는 시간")
	p["mats"].visible = lv < top
	if lv < top:
		p["honor"].text = "%d" % cost
		p["honor"].add_theme_color_override("font_color", PANE_INK if main.honor >= cost else Color(1.0, 0.45, 0.4))
		p["time"].text = "%d시간" % S.game_hours(main.research_time(lab_sel))
	var why: String = main.research_block(lab_sel)
	var running: bool = busy == lab_sel
	if running:
		why = "연구 중 %d시간" % S.game_hours(main.researching["t"])
	var rank: int = r.get("rank", 0)
	var rank_name: String = S.GUILD_RANKS[rank]
	_show_reqs([[_ui("rank_" + rank_name), "길드 %s급" % rank_name]] if main.rep_level() < rank else [])
	p["need"].text = why if running or why == "연구 중" else ""
	p["need"].visible = p["need"].text != ""
	p["buy"].icon = _ui("ok") if why == "완료" else null if why == "" else _ui("lock") if not running else _ui("clock")
	p["buy"].text = "연구" if why == "" else ""
	p["buy"].tooltip_text = why
	var off := why != ""
	if p["buy"].disabled != off:
		p["buy"].disabled = off


# An upgrade's {label, desc, level, max}. "design" stands for the displays' style: its level is the plainest display's,
# and buying it dresses up that display (main.upgrade_style).
func _upg(key: String) -> Dictionary:
	if key != "design":
		return main.upgrades[key]
	var ids: Array = main.slot_ids()
	var low: String = ids[0]
	for id in ids:
		if main.displays[id]["style"] < main.displays[low]["style"]:
			low = id
	return {"label": "진열대 디자인", "level": main.displays[low]["style"], "max": S.STYLE_COSTS.size(), "slot": low,
		"cost": main.style_cost(low),
		"desc": "진열대마다 손님이 살 확률 ×%.2f씩. 가장 수수한 진열대(%s)부터 꾸며요" % [1.0 + S.STYLE_APPEAL, _slot_name(low)]}


func _upg_open(key: String) -> bool:
	return key == "design" or main.upgrade_open(key)


func _upgrade_parent_ok(key: String) -> bool:
	var p: String = UPGRADE_TREE[key]
	return p == "" or main.lv(p) > 0


func _refresh_upgrades() -> void:
	var bar: Node = upgrade_pane["grid"].get_parent().get_parent().get_child(0)
	var recipes := UPG_GROUPS.size() - 1
	bar.get_child(recipes).visible = main.lv("fridge") > 0
	if upg_group == recipes and main.lv("fridge") == 0: # a restart took the 연금실 away
		_upg_show(0)
		return
	for i in UPG_GROUPS.size():
		bar.get_child(i).button_pressed = i == upg_group
	_upg_list()
	upgrade_pane["mats"].visible = false # only 연금실 research shows them
	var pick := upg_pick.split(":")
	upg_cur = 1 if pick[0] == "r" else 0
	if upg_cur == 1:
		lab_sel = pick[1]
		_refresh_lab()
		return
	selected_upgrade = pick[1]

	var u := _upg(selected_upgrade)
	var pn := upgrade_pane
	var maxed: bool = u["level"] >= u["max"]
	var p: String = UPGRADE_TREE[selected_upgrade]
	var open: bool = _upg_open(selected_upgrade)
	var rank: String = S.GUILD_RANKS[S.UPGRADE_REP.get(selected_upgrade, 0)]
	_pane_head(pn, _upg_icon(selected_upgrade), u["label"], "Lv %d/%d" % [u["level"], u["max"]], false)
	pn["desc"].text = u["desc"]
	var c: int = u["cost"] if u.has("cost") else S.cost(u)
	pn["price"].get_parent().visible = false # the price is on the buy button
	pn["price"].text = "%dG" % c
	var have: int = main.honor # every guild upgrade (displays' style too) is paid in 명예
	var reg: String = S.UPGRADE_REGION.get(selected_upgrade, "")
	var reg_lock: bool = reg != "" and not main.region_open(reg)
	var reqs := [] # [[picture, hover name]] still missing: the region, the guild rank, the upgrade before it
	if not maxed and reg_lock:
		reqs.append([_region_tex(reg), "%s 열림" % S.REGIONS[reg]["name"]])
	elif not maxed and not open:
		reqs.append([_ui("rank_" + rank), "길드 %s급" % rank])
	if not maxed and not _upgrade_parent_ok(selected_upgrade):
		reqs.append([_upg_icon(p), main.upgrades[p]["label"]])
	_show_reqs(reqs)
	pn["need"].visible = false
	var why := " · ".join(reqs.map(func(r): return r[1]))
	var off := true # set disabled once per frame: flipping it cancels a click in progress
	if maxed:
		pn["buy"].text = "완료" if u["max"] == 1 else "MAX"
	elif why != "":
		pn["buy"].text = "조건 부족"
	else:
		pn["buy"].text = "%d" % c
		off = have < c
	pn["buy"].add_theme_color_override("font_disabled_color", Color(1.0, 0.45, 0.4) if why == "" and have < c else Color(0.6, 0.6, 0.6))
	pn["buy"].icon = _ui("star") if not maxed and why == "" else _ui("ok") if maxed else _ui("lock")
	pn["buy"].tooltip_text = "구매" if not maxed and why == "" else why
	if maxed:
		pn["buy"].text = ""
	elif why != "":
		pn["buy"].text = ""
	pn["buy"].disabled = off


# Left: one short row a day (today so far on top, then the closed days, newest first). Right: the picked day in full.
func _receipt_tab() -> Control:
	var box := HBoxContainer.new()
	box.name = "영수증"
	box.add_theme_constant_override("separation", 8)
	var lsc := ScrollContainer.new() # the same list column as the 지도 tab
	lsc.custom_minimum_size = Vector2(240, 0)
	lsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	receipts_box = VBoxContainer.new()
	receipts_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	receipts_box.add_theme_constant_override("separation", 2)
	lsc.add_child(receipts_box)
	box.add_child(lsc)
	var rsc := ScrollContainer.new()
	rsc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	rsc.add_child(col)
	var rank := _rank_card(col)
	today_box = VBoxContainer.new()
	col.add_child(today_box)
	guild_cards = [rank, _record_card(col)]
	box.add_child(rsc)
	return box


# 남은 작업: the dev notes in S.TODO ([group, text] ...), laid out like 영수증: the groups on the left, the picked one's lines on the right.
var todo_sel := ""
var todo_boxes := [] # [list, lines]


func _todo_tab() -> Control:
	var page := VBoxContainer.new()
	page.name = "남은 작업"
	var box := HBoxContainer.new()
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	page.add_child(box)
	for i in 2:
		var sc := ScrollContainer.new()
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		if i == 0:
			sc.custom_minimum_size = Vector2(240, 0)
		else:
			sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 2 if i == 0 else 6)
		sc.add_child(v)
		box.add_child(sc)
		todo_boxes.append(v)
	_rebuild_todo()
	page.add_child(_pane_line())
	page.add_child(_settings_row())
	return page


func _settings_row() -> Control:
	var bottom := HBoxContainer.new()
	var sound := CheckBox.new()
	sound.text = "효과음 (동전 소리·팡파르)"
	sound.focus_mode = Control.FOCUS_NONE
	sound.button_pressed = fx_sound_on
	sound.toggled.connect(_fx_set_sound)
	sound.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(sound)
	var reset := Button.new()
	reset.text = "게임 초기화"
	reset.pressed.connect(_on_reset.bind(reset))
	bottom.add_child(reset)
	return bottom


func _rebuild_todo() -> void:
	var groups := {} # group -> its lines, in S.TODO's order
	for t in S.TODO:
		if not groups.has(t[0]):
			groups[t[0]] = []
		groups[t[0]].append(t[1])
	if not groups.has(todo_sel) and not groups.is_empty():
		todo_sel = groups.keys()[0]
	for v in todo_boxes:
		for ch in v.get_children():
			ch.queue_free()
	for g in groups:
		var gk: String = g
		var h := _list_row(0, "region", todo_sel == gk, func(): todo_sel = gk; _rebuild_todo(), false, todo_boxes[0])
		var nm := Label.new()
		nm.text = gk
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(_ignore(nm))
		var n := Label.new()
		n.text = "%d" % groups[gk].size()
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		n.custom_minimum_size = Vector2(RECEIPT_GOLD_W, 0)
		h.add_child(_ignore(n))
	for line in groups.get(todo_sel, []):
		var l := Label.new()
		l.text = "· " + line
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(200, 0)
		_card(todo_boxes[1]).add_child(l)


const RECEIPT_GOLD_W := 40.0 # a count at the right end of a list row (남은 작업)
const RECEIPT_NUM_W := 44.0  # 영수증 list: the 수입 · 지출 · 명예 columns, an icon cell with the number under it
const IN_COL := Color(0.6, 0.9, 0.6)
const OUT_COL := Color(1.0, 0.55, 0.5)


# 수입 / 지출 pictures; the coin until they exist.
func _money_icon(key: String) -> String:
	return key if _ui(key) else "gold"


const RECEIPT_EDGE := Color(0.55, 0.42, 0.28) # the plain frame of a cell that is no item


# One day in the list: N일차 | 수입 | 지출 | 명예 (fixed columns from the right). Today so far has a clock.
func _receipt_row(key: String, r: Dictionary) -> void:
	var h := _list_row(0, "region", receipt_sel == key, func(): receipt_sel = key, false, receipts_box)
	if key == "live":
		h.add_child(_ignore(_pic(_ui("clock"))))
	var nm := Label.new()
	nm.text = "%d일차" % int(r["day"])
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(_ignore(nm))
	for it in [[_money_icon("income"), "+%d" % int(r.get("income", 0)), IN_COL],
			[_money_icon("expense"), "-%d" % int(r.get("spend", 0)), OUT_COL],
			["star", "+%d" % int(r.get("honor", 0)), GOLD_COL]]:
		var l := _cell_under(h, _ui(it[0]), RECEIPT_EDGE)
		l.text = it[1]
		l.add_theme_color_override("font_color", it[2])
		var column: Control = l.get_parent()
		column.custom_minimum_size = Vector2(RECEIPT_NUM_W, 0)
		_ignore(column) # the whole row takes the tap
		_ignore(column.get_child(0))
		column.get_child(0).size_flags_horizontal = Control.SIZE_SHRINK_CENTER


# A headed group of the receipt: the head on its own line, the cells under it.
func _receipt_group(v: Control, title: String) -> HFlowContainer:
	var head := _dim(title)
	head.add_theme_font_size_override("font_size", 11)
	v.add_child(head)
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 4)
	v.add_child(flow)
	return flow


# A headed block of "이름 숫자" texts in equal columns (2 where the names run long, else 3).
func _text_grid(v: Control, title: String, columns := 3) -> GridContainer:
	var head := _dim(title)
	head.add_theme_font_size_override("font_size", 11)
	head.custom_minimum_size = Vector2(0, 24) # air above each block
	head.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	v.add_child(head)
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	v.add_child(grid)
	return grid


func _text_cell(grid: GridContainer, text := "", color := Color.WHITE, tip := "") -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", color)
	l.custom_minimum_size = Vector2(100, 0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.clip_text = true # a long one never widens its column
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	l.tooltip_text = tip
	grid.add_child(l)
	return l


# r: a closed receipt from main.receipts, or a live view of main.today. Goods as pictures, the rest as "이름 숫자".
func _receipt_box(r: Dictionary, title: String) -> Control:
	var holder := VBoxContainer.new() # one day = one card
	var v := _card(holder)
	v.add_child(_header(title))
	var brown := RECEIPT_EDGE
	if not r["sold"].is_empty():
		var goods := _receipt_group(v, "판매 상품")
		for k in r["sold"]:
			var known: bool = S.PRODUCTS.has(k)
			var tip := "%s %d개" % [S.PRODUCTS[k]["name"] if known else k, r["sold"][k][0]]
			_cell_under(goods, _icon(k), S.RARITY_COLORS[S.product_rarity(k)] if known else brown, tip).text = "×%d\n%dG" % [r["sold"][k][0], r["sold"][k][1]]
	for part in [["수입", true, IN_COL], ["지출", false, OUT_COL]]: # pub, dishes, inn / hiring, bounties
		var labels: Array = r["extra"].keys().filter(func(label): return (int(r["extra"][label]) >= 0) == part[1])
		if labels.is_empty():
			continue
		var grid := _text_grid(v, part[0], 2)
		for label in labels:
			_text_cell(grid, "%s %d" % [label, absi(int(r["extra"][label]))], part[2])
	var start := int(r["wallet"])
	var end := int(r["end_wallet"])
	var sum := _text_grid(v, "정산")
	_text_cell(sum, "수입 %d" % int(r.get("income", 0)), IN_COL)
	_text_cell(sum, "지출 %d" % int(r.get("spend", 0)), OUT_COL, "발주·매입·고용·현상금·주급")
	_text_cell(sum, "명예 %d" % int(r.get("honor", 0)), GOLD_COL)
	_text_cell(sum, "소지금 %d" % end, Color.WHITE, "시작 %d → %s %d" % [start, "마감" if r.has("closed") else "지금", end])
	_text_cell(sum, "증감 %+d" % (end - start))
	if int(r.get("visits", 0)) > 0: # older receipts have none
		_text_cell(sum, "손님 %d" % r["visits"])
	_text_cell(sum, "빈손 %d" % r["missed"])
	if r.has("goal"): # older receipts have none
		if r.has("closed"):
			_text_cell(sum, "목표 %d" % int(r["goal"]), Color.WHITE, "그날의 목표 매출")
		else:
			_text_cell(sum, "매출 %d/%d" % [int(r.get("sales", 0)), int(r["goal"])], Color.WHITE, "오늘 매출 / 목표")
	if r.has("exam"): # 본부 시험: the medal (or none) with the score under it
		var ex: Dictionary = r["exam"]
		var md: int = ex["medal"]
		_cell_under(_receipt_group(v, "본부 시험"), _medal_tex(md), _medal_edge(md), "%s %s" % [S.EVENTS[ex["kind"]]["name"], ["메달 없음", "동메달", "은메달", "금메달"][md]]).text = "%d/%d" % [int(ex["score"]), int(ex["need"])]
	return holder


func _rebuild_receipts(live: Dictionary) -> void:
	for box in [receipts_box, today_box]:
		for ch in box.get_children():
			ch.queue_free()
	var exam_row := _list_row(0, "region", receipt_sel == "exam", func(): receipt_sel = "exam", false, receipts_box)
	exam_row.add_child(_ignore(_pic(_medal_tex(3))))
	var exam_nm := Label.new()
	exam_nm.text = "본부 시험"
	exam_row.add_child(_ignore(exam_nm))
	_receipt_row("live", live)
	var shown := live
	var list: Array = main.receipts.duplicate()
	list.reverse() # newest first
	for r in list:
		var key := str(int(r["day"]))
		_receipt_row(key, r)
		if key == receipt_sel:
			shown = r.duplicate()
			shown["closed"] = true
	if receipt_sel == "exam":
		_exam_page()
		return
	today_box.add_child(_receipt_box(shown, "%d일차%s" % [int(shown["day"]), "" if shown.has("closed") else " · 진행 중"]))


# The two 본부 시험: the medals and what each needs (× the best of the last 3 days); the one running today is gold-edged.
func _exam_page() -> void:
	var running: String = main.event["kind"] if main.event_running() else ""
	for kind in S.EVENTS:
		var v := _card(today_box)
		var head := Label.new()
		head.text = S.EVENTS[kind]["name"]
		head.add_theme_font_size_override("font_size", 12)
		if kind == running:
			head.add_theme_color_override("font_color", GOLD_COL)
		v.add_child(head)
		var meds := HBoxContainer.new()
		meds.add_theme_constant_override("separation", 4)
		for mi in 3:
			_cell_under(meds, _medal_tex(mi + 1), _medal_edge(mi + 1), ["동메달", "은메달", "금메달"][mi]).text = "×%.1f" % S.EXAM_STEPS[mi]
		v.add_child(meds)


# 승급: the next goal and what is left of it (the ? by the guild name opens here).
func _rank_card(parent: Control) -> Control:
	var v := _card(parent)
	guild_label = Label.new() # the next goal, the one line of guidance
	guild_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.5))
	guild_label.add_theme_font_size_override("font_size", 12)
	guild_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	guild_label.custom_minimum_size = Vector2(300, 0)
	v.add_child(guild_label)
	var grid := _text_grid(v, "승급", 2) # two columns: "최고 일매출 n/m" is too wide for three
	audit_ui["head"] = v.get_child(v.get_child_count() - 2)
	for it in AUDIT_ITEMS:
		var tip := "%s: 지금 / 다음 등급 목표" % it[2]
		if it[0].begins_with("fac_"):
			audit_ui[it[0]] = _chip(grid, "gold", tip)
			var pic: TextureRect = audit_ui[it[0]].get_parent().get_child(0)
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pic.custom_minimum_size = Vector2(12, 12)
			pic.texture = _fac_icon(it[0].substr(4))
			audit_ui[it[0]].add_theme_font_size_override("font_size", 12)
			audit_ui[it[0]].get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
			continue
		if it[0] == "gold": # the coin before it, as the other money lines
			audit_ui[it[0]] = _chip(grid, "gold", tip)
			audit_ui[it[0]].add_theme_font_size_override("font_size", 12)
			audit_ui[it[0]].get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
		else:
			audit_ui[it[0]] = _text_cell(grid, "", Color.WHITE, tip)
	return v.get_parent()


# 기록: the running totals, and the best sellers as pictures.
func _record_card(parent: Control) -> Control:
	var v := _card(parent)
	var grid := _text_grid(v, "기록")
	for it in [["wage", "다음 주급"], ["payday", "주급을 내는 날"], ["dleft", "주급까지 남은 날"], ["paid", "지금까지 낸 주급 횟수"],
			["total", "누적 매출"], ["visits", "길드에 들어온 손님"], ["missed", "빈손으로 돌아간 모험가"],
			["gps", "초당 매출 (최근 60초)"], ["gap", "모험가가 오는 간격"],
			["clean", "바닥 얼룩과 휴지를 누르면 치워요. 청소부가 알아서 치우기도 해요"], ["dirt", "바닥의 얼룩과 휴지"]]:
		stat[it[0]] = _text_cell(grid, "", Color.WHITE, it[1])
	var best := _receipt_group(v, "많이 팔린 것") # best sellers: picture, gold under it
	for i in 5:
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 0)
		cell.mouse_filter = Control.MOUSE_FILTER_PASS
		var fr := PanelContainer.new()
		fr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fr.custom_minimum_size = Vector2(36, 36)
		fr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var pic := _pic(null, 2)
		pic.custom_minimum_size = Vector2(24, 24)
		pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		fr.add_child(pic)
		cell.add_child(fr)
		var n := Label.new()
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.add_theme_font_size_override("font_size", 10)
		cell.add_child(n)
		best.add_child(cell)
		top_cells.append({"cell": cell, "pic": pic, "n": n, "frame": fr})
	return v.get_parent()


# First press arms the button, a second press within 3 seconds wipes the save.
func _on_reset(b: Button) -> void:
	if b.text != "게임 초기화":
		main.restart()
		return
	b.text = "정말 초기화? 한 번 더 누르기"
	# a method (not a lambda) so the connection simply drops if the panel is freed by a reset
	get_tree().create_timer(3.0).timeout.connect(_disarm.bind(b))


func _disarm(b: Button) -> void:
	b.text = "게임 초기화"


func refresh() -> void:
	_refresh_tab_shown()
	_refresh_order()
	if main.displays.has(main.slot_ids()[0]):
		_refresh_display()
	_refresh_craft()

	_refresh_map()
	_refresh_jobs()
	_refresh_inn()
	_refresh_fest_board()
	_refresh_fac()
	_refresh_mercs()
	_refresh_dishes()

	_refresh_upgrades()

	var live: Dictionary = main.today.duplicate()
	live["end_wallet"] = main.wallet
	for k in main.stats:
		live[k] = main.stats[k] - int(main.today["stats"].get(k, 0))
	live["income"] = int(main.today.get("in", 0))
	live["spend"] = int(main.today.get("out", 0))
	live["honor"] = int(main.today.get("hon", 0))
	var live_key := "%s|%s|%d|%d|%d|%d|%d|%d|%d" % [live["sold"], live["extra"], int(main.wallet), live["served"], live["missed"], live["visits"], live["income"], live["spend"], live["honor"]]
	var key: int = main.receipts.size() * 100000 + (int(main.receipts[-1]["day"]) if not main.receipts.is_empty() else 0)
	if key != receipts_seen and receipts_seen >= 0 and not main.receipts.is_empty():
		receipt_sel = str(int(main.receipts[-1]["day"])) # a day just closed: its receipt comes up
	if receipt_sel != "live" and receipt_sel != "exam" and not main.receipts.any(func(rc): return str(int(rc["day"])) == receipt_sel):
		receipt_sel = "live"
	receipts_seen = key
	var all_key := "%s|%d|%s|%s" % [live_key, key, receipt_sel, main.event.get("kind", "") if main.event_running() else ""]
	if all_key != today_seen: # rebuilt only when something on it changed
		today_seen = all_key
		_rebuild_receipts(live)
	if tabs.get_current_tab_control() == receipt_tab:
		main.receipts_unread = 0

	for card in guild_cards:
		card.visible = receipt_sel == "live"
	var clean: float = main.cleanliness()
	stat["clean"].text = "청결 %d%%" % clean
	stat["clean"].add_theme_color_override("font_color", Color(1.0, 0.45, 0.4) if clean < 50 else Color(0.6, 0.9, 0.6) if clean >= 80 else Color(1.0, 0.85, 0.5))
	stat["dirt"].text = "얼룩 %d" % main.dirt.size()
	stat["wage"].text = "주급 %dG" % main.next_payment()
	stat["payday"].text = "주급일 %d일차" % main.next_due_day
	stat["dleft"].text = "주급 D-%d" % main.days_until_due()
	stat["paid"].text = "낸 주급 %d" % main.missions_paid
	stat["total"].text = "누적 매출 %d" % main.stats["sales"]
	stat["visits"].text = "누적 손님 %d" % main.stats["visits"]
	stat["missed"].text = "누적 빈손 %d" % main.stats["missed"]
	stat["gps"].text = "초당 매출 %.1f" % main.gold_per_sec()
	stat["gap"].text = "손님 간격 %.1f초" % main.spawn_interval()
	var top: Array = main.sold_all.keys().filter(func(k): return S.PRODUCTS.has(k))
	top.sort_custom(func(a, b): return main.sold_all[a][1] > main.sold_all[b][1])
	var best: Control = top_cells[0]["cell"].get_parent()
	best.visible = not top.is_empty()
	best.get_parent().get_child(best.get_index() - 1).visible = not top.is_empty() # its head
	for i in top_cells.size():
		var c: Dictionary = top_cells[i]
		c["cell"].visible = i < top.size()
		if i < top.size():
			c["pic"].texture = _icon(top[i])
			c["frame"].add_theme_stylebox_override("panel", _edge_box(_item_edge(top[i])))
			c["n"].text = "%dG" % main.sold_all[top[i]][1]
			c["cell"].tooltip_text = "%s %d개 %dG" % [S.PRODUCTS[top[i]]["name"], main.sold_all[top[i]][0], main.sold_all[top[i]][1]]

	var lv: int = main.rep_level()
	guild_label.text = "다음 목표: " + main.next_goal()
	_refresh_audit(lv)


# The ? beside the guild name on the game screen: today's receipt, whose top says what the next rank takes.
func show_rank_info() -> void:
	receipt_sel = "live"
	today_box.get_parent().get_parent().scroll_vertical = 0
	main._chip_pressed("영수증")


func _refresh_audit(lv: int) -> void:
	var p: Dictionary = main.audit_progress()
	var top: bool = lv >= S.GUILD_RANKS.size() - 1 # the last rank: nothing more to fill (F -> E has no goals: it comes with the first close)
	audit_ui["head"].text = "길드 %s급 MAX" % main.rank_name() if top else "승급 %s → %s" % [main.rank_name(), S.GUILD_RANKS[mini(lv + 1, S.GUILD_RANKS.size() - 1)]]
	for it in AUDIT_ITEMS:
		var u: Label = audit_ui[it[0]]
		(u.get_parent() if it[0] == "gold" or it[0].begins_with("fac_") else u).visible = p.has(it[0])
		if not p.has(it[0]):
			continue
		if it[0].begins_with("fac_"): # the facility's grade now / the one the next rank asks
			u.text = "%s %s/%s" % [it[1], S.GUILD_RANKS[main.fac_grade(it[0].substr(4))], S.GUILD_RANKS[S.AUDIT_NEED[lv + 1]["fac"]]]
			u.add_theme_color_override("font_color", Color(0.6, 0.95, 0.6) if p[it[0]] >= 1.0 else Color(0.9, 0.9, 0.9))
			continue
		var need: int = S.AUDIT_NEED[lv + 1][it[0]]
		var have: int = int(main.audit_clean()) if it[0] == "clean" else main.region_grade("dragon") if it[0] == "dragon" else int(main.audit.get(it[0], 0))
		var full: bool = p[it[0]] >= 1.0
		var amount: String = ("%d%%/%d%%" if it[0] == "clean" else "%d/%d") % [have, need]
		if it[0] == "dragon": # region grades as letters; "-" while the region is closed
			amount = "%s/%s" % [S.GRADES[have] if main.region_open("dragon") else "-", S.GRADES[mini(need, S.GRADES.size() - 1)]]
		u.text = "%s %s" % [it[1], amount]
		u.add_theme_color_override("font_color", Color(0.6, 0.95, 0.6) if full else Color(0.9, 0.9, 0.9))


# ---------- 시설 등급: the badge on each placing board's head and on 요리 [세트] ----------

var fac_badges := [] # [box, Callable giving the facility shown now ("" = none)]


func _fac_icon(f: String) -> Texture2D:
	match f:
		"shop": return _ui("tab_display")
		"board": return _ui("tab_post")
	return _upg_icon({"forge": "forge", "pub": "sets", "inn": "inn"}[f])


func _fac_badge(of: Callable) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	var n := Label.new() # filled cells, shown only while under half (that is why it is F)
	n.add_theme_font_size_override("font_size", 10)
	n.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4))
	box.add_child(n)
	var pic := TextureRect.new()
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(pic)
	fac_badges.append([box, of])
	return box


func _refresh_fac() -> void:
	for b in fac_badges:
		var box: HBoxContainer = b[0]
		var f: String = b[1].call()
		box.visible = f != "" and main.fac_open(f)
		if not box.visible:
			continue
		var p: Array = main.fac_parts(f)
		var sum := 0.0
		for v in p[0]:
			sum += v
		box.tooltip_text = "평균 %.1f · %d/%d칸" % [sum / maxi(1, p[0].size()), p[1], p[2]]
		var n: Label = box.get_child(0)
		n.visible = float(p[1]) < S.FAC_FILL * p[2]
		n.text = "%d/%d" % [p[1], p[2]]
		(box.get_child(1) as TextureRect).texture = _ui("rank_" + S.GUILD_RANKS[main.fac_grade(f)])


# ---------- 진열: backpack-style display grids ----------

# One frame for the three placing boards (매대 · 현상금 · 여관): same size, same 4×4 square cells, only the border art differs.
const FRAME_SIZE := Vector2(216, 240)  # art/ui/frame_shelf.png, frame_board.png, frame_inn.png
const FRAME_IN := Vector2(12, 28)      # top-left of the cells: 12 left and right, 28 above, 20 below
const BCELL := Vector2(48, 48)         # 4 × 48 = the whole inside, no gap
const GOLD_COL := Color(1.0, 0.86, 0.45)   # a price
const EMPTY_COL := Color(1.0, 0.5, 0.45)   # nothing on the shelf

var display_tab: Control
var slot_bar: HFlowContainer
var slot_bar_seen := ""      # slot ids the bar was built for
var selected_slot := "shelf0"
var grid_area: Control
var palette_box: GridContainer
var palette_seen := ""       # slot + choices the palette was built for
var palette_rows := {}       # product -> Button
var palette_key := ""        # product picked in the palette for click-placing
var selected_block := -1     # block picked on the grid; its little buttons pop up beside it
var block_armed := false     # the pick came from a tap (only then does tapping a cell move it; the first block is shown unarmed)
var block_card := {}       # 진열 tab: the picked block's info card under the goods list
var block_take: Button
var hover := {}              # {key, cell, ok} ghost of what would be placed
var style_label: Label       # set bonus, shown only while there is one
var icons := {}


func _icon(key: String) -> Texture2D:
	var hunt: String = S.FEST_PARTS.get(key, {}).get("target", "")
	if S.MONSTERS.has(hunt) and not ResourceLoader.exists("res://art/items/%s.png" % key):
		return _mon_tex(hunt) # a hunt's ad with no art yet: the monster's face
	if not icons.has(key):
		var path := "res://art/items/%s.png" % key
		icons[key] = load(path) if ResourceLoader.exists(path) else null
		_tag_item(icons[key], key)
	return icons[key]


# The frame colour of an item: its rarity; materials and dishes have none.
func _item_edge(key: String) -> Color:
	if S.FURNITURE.has(key):
		return S.RARITY_COLORS[S.FURNITURE[key]["grade"]]
	return S.RARITY_COLORS[S.product_rarity(key)] if S.PRODUCTS.has(key) else Color(0.55, 0.42, 0.28)


func _tex_edge(tex: Texture2D) -> Color:
	return _item_edge(str(tex.get_meta("item", "")) if tex else "")


func _edge_box(edge: Color) -> StyleBoxFlat: # the dark cell with that frame, for pictures not drawn by _frame_cell
	return _flat(RARITY_FILL, edge, 2, 3)


# The picture remembers which item it is: any cell showing it can then tell its tip (_hold_text).
func _tag_item(tex: Texture2D, key: String) -> void:
	if tex and ITEM_DESC.has(key):
		tex.set_meta("item", key)


func _mark_item(c: Control, tex: Texture2D, known: bool) -> void:
	c.set_meta("key", str(tex.get_meta("item", "")) if tex and known else "")


func _ui(key: String) -> Texture2D: # 12x12 status icons: gold, hp, atk, power, up, star, shelf, box, cart, clock, moon, tag, member, lock, trust, bounty, ok, fail
	var k := "ui:" + key
	if not icons.has(k):
		var path := "res://art/ui/%s.png" % key
		icons[k] = load(path) if ResourceLoader.exists(path) else null
	return icons[k]


# A picture at a whole-number scale (pixel art stays crisp), as its own little control.
func _pic(tex: Texture2D, scale := 1) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = tex
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = (tex.get_size() if tex else Vector2(12, 12)) * scale
	tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


# An icon and a number, explained on hover. Adds itself to parent; returns the number's Label (its parent holds the tooltip).
# The coin fills all 12 px while ✓ ✗ and the other line marks fill about 10: in a line it is drawn 11×11, the face's size
# (a middle column and row taken out: the ring and its inner square stay).
func _line_coin() -> Texture2D:
	if not icons.has("line:gold"):
		var src := _ui("gold").get_image()
		src.convert(Image.FORMAT_RGBA8)
		var img := Image.create_empty(12, 12, false, Image.FORMAT_RGBA8)
		var keep := [0, 1, 2, 3, 4, 6, 7, 8, 9, 10, 11]
		for y in 11:
			for x in 11:
				img.set_pixel(x, y + 1, src.get_pixel(keep[x], keep[y]))
		icons["line:gold"] = ImageTexture.create_from_image(img)
	return icons["line:gold"]


func _chip(parent: Control, icon: String, tip := "", min_w := 0) -> Label:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	box.tooltip_text = tip
	var pic := _pic(_line_coin() if icon == "gold" else _ui(icon))
	pic.custom_minimum_size = pic.custom_minimum_size.min(Vector2(12, 12)) # bigger art (수입·지출) shrinks to the line's icon size
	box.add_child(pic)
	var l := Label.new()
	l.custom_minimum_size = Vector2(min_w, 0)
	box.add_child(l)
	parent.add_child(box)
	return l


var shelf_page: Control
var board_page_box: Control
var inn_page: Control
var fest_board: Control


# One tab, three screens: the shelf (진열), the wanted board (게시) and the attic inn (여관), switched over the left picture.
func _shelf_and_board() -> Control:
	var wrap := VBoxContainer.new()
	wrap.name = "진열"
	shelf_page = _display_tab()
	board_page_box = _jobs_tab()
	inn_page = _inn_tab()
	fest_board = _fest_board_tab()
	for page in [shelf_page, board_page_box, inn_page, fest_board]:
		page.size_flags_vertical = Control.SIZE_EXPAND_FILL
		wrap.add_child(page)
	display_tab = wrap
	_show_page("진열")
	tabs.tab_changed.connect(func(i):
		if tabs.get_tab_control(i).name == "게시": # opened by title: show the board, with 진열 lit in the tab row
			_show_page("게시")
			tabs.current_tab = tabs.get_tab_idx_from_control(display_tab))
	tabs.tab_clicked.connect(func(i):
		if tabs.get_tab_control(i) == display_tab:
			_show_page("진열"))
	return wrap


func _show_page(which: String) -> void:
	shelf_page.visible = which == "진열" or which == "대장간" # the same screen, showing another board
	if shelf_page.visible:
		grid_area.set_meta("page", which)
		grid_area.get_meta("upkeep").call()
	board_page_box.visible = which == "게시"
	inn_page.visible = which == "여관"
	fest_board.visible = which == "행사"


# "< 매대 >" over the left picture of 진열 / 게시 / 여관 / 행사: one head for all, the arrows step through them.
func _left_pages() -> Array: # the left boards in arrow order
	var pages := ["진열", "게시"]
	if main.inn_room_count() > 0:
		pages.append("여관") # the attic, once built
	if main.lv("workshop") > 0:
		pages.append("행사") # the festival posters (their parts are made in the workshop)
	if main.lv("workshop") > 0:
		pages.append("대장간")
	return pages


const FRAME_R := 4.0 # corner radius of a placing board, the one _flat boxes have
const FRAME_RIM := 4.0 # the shared edge above and below a board's own picture


func _draw_board_cells(c: Control) -> void: # the 4×4 empty cells, alike on every placing board
	for y in 4:
		for x in 4:
			var cr := Rect2(FRAME_IN + Vector2(x, y) * BCELL, BCELL).grow(-1)
			_draw_cell_line(c, cr)


func _draw_cell_line(c: Control, cr: Rect2) -> void: # one empty cell of a placing board
	c.draw_rect(cr, Color(0, 0, 0, 0.18))
	c.draw_rect(cr, Color(1.0, 0.92, 0.75, 0.24), false, 1.0)


# The frame of a placing board and its 4×4 empty cells, one outline for all four: the 매대's (frame_shelf) rounded
# edge and sides, the board's own picture (frame_<kind>: 토벌 roof, 여관 windows and door, 대장간 anvil) between them.
func _draw_frame(c: Control, kind: String) -> void:
	var full := Rect2(Vector2.ZERO, FRAME_SIZE)
	var shelf := _ui("frame_" + kind if kind.begins_with("poster") else "frame_shelf") # a season poster is its own rim too
	var pts := PackedVector2Array() # cut to round corners (the pictures themselves are square)
	var uvs := PackedVector2Array()
	for corner in 4: # top left, top right, bottom right, bottom left
		var mid := Vector2(FRAME_R if corner in [0, 3] else FRAME_SIZE.x - FRAME_R, FRAME_R if corner < 2 else FRAME_SIZE.y - FRAME_R)
		for i in 5:
			var p := mid + Vector2.from_angle(PI + (corner + i / 4.0) * PI / 2.0) * FRAME_R
			pts.append(p)
			uvs.append(p / FRAME_SIZE)
	c.draw_polygon(pts, PackedColorArray([Color.WHITE]), uvs, shelf)
	var art := _ui("frame_" + kind)
	if art and art != shelf:
		var side: float = FRAME_RIM if kind == "inn" else FRAME_IN.x # the 여관 keeps its wallpaper sides
		var own := full.grow_individual(-side, -FRAME_RIM, -side, -FRAME_RIM)
		c.draw_texture_rect_region(art, own, own)
	c.draw_style_box(_flat(Color(0, 0, 0, 0), Color(0.2, 0.12, 0.06), 2, 0), full)
	_draw_board_cells(c)


# The boards split into four 2×2 places (대장간 마네킹, 여관 손님 자리): a 1 px square line in the gap between the cells.
func _draw_zones(c: Control) -> void:
	for m in 4:
		c.draw_rect(Rect2(FRAME_IN + Vector2(m % 2, m / 2) * BCELL * 2.0, BCELL * 2).grow(-0.5), Color(1.0, 0.85, 0.5, 0.95), false, 1.0)


# The gold "< name >" head at the top of a left column. Returns [title, [[button, -1 / 1]...]].
func _switch_head(col: Control, on_step: Callable) -> Array:
	var head := PanelContainer.new()
	var sb := _flat(Color(1.0, 0.85, 0.5, 0.07), Color(0.85, 0.66, 0.34), 0, 2)
	sb.border_width_top = 2
	sb.content_margin_top = 4
	head.add_theme_stylebox_override("panel", sb)
	head.draw.connect(func(): # gold diamonds on the top edge: one in the middle, one at each end
		for d in [[head.size.x / 2.0, 4.0], [4.0, 3.0], [head.size.x - 4.0, 3.0]]:
			var c := Vector2(d[0], 1.0)
			var r: float = d[1]
			head.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), Color(1.0, 0.85, 0.5)))
	col.add_child(head)
	var row := HBoxContainer.new()
	head.add_child(row)
	var title := _header("")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_constant_override("outline_size", 1) # same colour outline = bold
	title.add_theme_color_override("font_outline_color", Color(1.0, 0.85, 0.5))
	row.add_child(title)
	var arrows := []
	for step in [-1, 1]: # < before the name, > after it; no wrapping round
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.text = "<" if step < 0 else ">"
		b.custom_minimum_size = Vector2(32, 0)
		b.pressed.connect(on_step.bind(step))
		row.add_child(b)
		arrows.append([b, step])
	row.move_child(arrows[0][0], 0)
	return [title, arrows]


func _switch_ends(arrows: Array, at: int, count: int) -> void: # an end arrow goes clear but keeps its room: the name never shifts
	for a in arrows:
		var to: int = at + a[1]
		var on: bool = to >= 0 and to < count
		a[0].disabled = not on
		a[0].modulate.a = 1.0 if on else 0.0


func _left_switch(pic: Control, here: String) -> void:
	var root := pic.get_parent()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.custom_minimum_size = Vector2(BOARD_SIDE_W, 0)
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(col)
	root.move_child(col, pic.get_index())
	root.remove_child(pic)
	var cur := func() -> String: return pic.get_meta("page", here) # the 진열 screen also serves as 대장간
	var made := _switch_head(col, func(step: int):
		var pages := _left_pages()
		var to: int = pages.find(cur.call()) + step
		if to >= 0 and to < pages.size():
			_show_page(pages[to]))
	var title: Label = made[0]
	var arrows: Array = made[1]
	title.text = {"진열": "매대", "게시": "토벌"}.get(here, here) # shown name; `here` stays the page key
	var badge := _fac_badge(func(): return {"진열": "shop", "게시": "board", "여관": "inn", "대장간": "forge"}.get(cur.call(), ""))
	title.add_child(badge) # at the name's right end; the name stays centred
	badge.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	badge.grow_vertical = Control.GROW_DIRECTION_BOTH
	var row: Control = title.get_parent()
	var upkeep := func(): # an end arrow goes clear but keeps its room: the name never shifts
		var pages := _left_pages()
		var at: String = cur.call()
		title.text = {"진열": "매대", "게시": "토벌"}.get(at, at)
		_switch_ends(arrows, pages.find(at), pages.size())
		_refresh_fac()
	row.visibility_changed.connect(upkeep) # the attic is built on another tab, so showing again is soon enough
	pic.set_meta("upkeep", upkeep)
	upkeep.call()
	pic.custom_minimum_size = FRAME_SIZE
	pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	col.add_child(pic)


func _display_tab() -> Control:
	var box := VBoxContainer.new()
	box.name = "진열"
	grid_area = Control.new()
	grid_area.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	grid_area.draw.connect(_draw_grid)
	grid_area.gui_input.connect(_grid_input)
	grid_area.mouse_exited.connect(func(): hover = {}; grid_area.queue_redraw())
	var inv := _std_tab(box, grid_area)
	_left_switch(grid_area, "진열")
	palette_box = inv["grid"]
	slot_bar = inv["bar"] # shelf picker, over the goods list
	style_label = _dim("")
	slot_bar.get_parent().add_child(style_label)
	slot_bar.get_parent().move_child(style_label, 1)
	_block_card(inv)
	return box


# ---------- 여관: the attic rooms, laid out like the 진열 shelf (room on the left, furniture to place on the right) ----------

var inn_area: Control
var inn_pane := {}
var inn_cards := {}          # furniture key -> its card
var inn_room_btns := []
var inn_room := 0
var inn_key := ""            # furniture picked from the list
var inn_sel := -1            # block picked in the room


func _inn_tab() -> Control:
	var box := VBoxContainer.new()
	box.name = "여관"
	inn_area = Control.new()
	inn_area.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	inn_area.draw.connect(_draw_inn)
	inn_area.gui_input.connect(_inn_input)
	var inv := _std_tab(box, inn_area)
	_left_switch(inn_area, "여관")
	inn_pane = inv
	for i in 3:
		var rb := _sub_button("4인실%d" % (i + 1))
		rb.pressed.connect(func(): inn_room = i; inn_sel = -1; refresh())
		inv["bar"].add_child(rb)
		inn_room_btns.append(rb)
	for key in S.FURNITURE:
		var k: String = key
		inn_cards[k] = _card_button(inv["grid"], func(b): _draw_furn_card(b, k),
			func(): inn_key = k; inn_sel = -1; refresh())
		inn_cards[k].set_meta("tip", S.FURNITURE[k]["name"])
	inv["trash"].tooltip_text = "빼기"
	inv["trash"].pressed.connect(func(): main.inn_remove(inn_room, inn_sel); inn_sel = -1; refresh())
	return box


# art/items/<key>.png, or a little drawn stand-in until it exists.
func _furn_tex(k: String) -> Texture2D:
	if _icon(k):
		return _icon(k)
	var key := "furn:" + k
	if not icons.has(key):
		var bed: bool = S.FURNITURE[k]["bed"]
		var img := Image.create(32 if bed else 16, 16, false, Image.FORMAT_RGBA8)
		var tint: Color = [Color(0.72, 0.55, 0.3), Color(0.35, 0.55, 0.85), Color(0.8, 0.3, 0.3)][S.FURNITURE[k]["grade"]]
		if bed:
			img.fill_rect(Rect2i(1, 3, 3, 12), Color(0.42, 0.27, 0.15))
			img.fill_rect(Rect2i(28, 7, 3, 8), Color(0.42, 0.27, 0.15))
			img.fill_rect(Rect2i(4, 8, 24, 5), tint)
			img.fill_rect(Rect2i(4, 6, 7, 3), Color(0.95, 0.93, 0.85))
		else:
			img.fill_rect(Rect2i(4, 3, 8, 8), tint)
			img.fill_rect(Rect2i(7, 11, 2, 3), Color(0.42, 0.27, 0.15))
			img.fill_rect(Rect2i(5, 13, 6, 2), Color(0.42, 0.27, 0.15))
		icons[key] = ImageTexture.create_from_image(img)
		_tag_item(icons[key], k)
	return icons[key]


# The piece seen from above (art/items/<key>_top.png), else its icon. Kept: a texture loaded inside draw is freed
# before it shows.
func _top_tex(k: String, icon: Texture2D) -> Texture2D:
	var key := "top:" + k
	if not icons.has(key):
		var path := "res://art/items/%s_top.png" % k
		icons[key] = load(path) if ResourceLoader.exists(path) else icon
	return icons[key]


# Cells a piece takes (wide, tall): a bed is one wide and two tall, head at the top.
func _furn_size(k: String) -> Vector2i:
	var size := Vector2i.ONE
	for o in S.furn_shape(k):
		size = size.max(o + Vector2i.ONE)
	return size


func _slot_rect(c: Vector2i) -> Rect2:
	return Rect2(FRAME_IN + Vector2(c) * BCELL, BCELL)


func _inn_rect(b: Dictionary) -> Rect2:
	return Rect2(_slot_rect(Vector2i(b["x"], b["y"])).position, Vector2(_furn_size(b["key"])) * BCELL)


# Where a tap on this cell puts the piece down, (-9, -9) if it can't go there: any cell the piece would cover will do
# (a bed from either cell of its column, a 탁자 from either of its two).
func _anchor(key: String, cell: Vector2i) -> Vector2i:
	for o in S.furn_shape(key):
		if S.furn_cell_ok(key, cell - o):
			return cell - o
	return Vector2i(-9, -9)


func _moving_key(blocks: Array) -> String: # what a tap on the room would put down
	return inn_key if inn_key != "" else (blocks[inn_sel]["key"] if inn_sel >= 0 else "")


func _draw_inn() -> void:
	_draw_frame(inn_area, "inn") # frame_inn holds the room: floor, spot walls, the faint bed and stand shapes
	var font := get_theme_default_font() # one bed's night, on the right of the board's top plank
	var fee := "%dG" % main.room_price(inn_room)
	var fee_at := Vector2(FRAME_SIZE.x - 14.0 - font.get_string_size(fee, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x, 19.0)
	inn_area.draw_string_outline(font, fee_at, fee, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 3, Color.BLACK)
	inn_area.draw_string(font, fee_at, fee, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, GOLD_COL)
	var coin := _ui("gold")
	inn_area.draw_texture(coin, Vector2(fee_at.x - coin.get_width() - 3.0, 14.0 - coin.get_height() / 2.0).round())
	_draw_zones(inn_area) # under the pieces: one reaching into two spots is not cut by the line
	var blocks: Array = main.inn_rooms[inn_room]["blocks"]
	for i in blocks.size():
		var k: String = blocks[i]["key"]
		match S.furn_spot(k):
			"bed":
				_draw_furn_flat(blocks[i])
				var rim := _flat(Color(0, 0, 0, 0), S.RARITY_COLORS[S.FURNITURE[k]["grade"]], 1, 0) # a bed keeps its grade's edge
				rim.set_corner_radius_all(3)
				inn_area.draw_style_box(rim, _inn_rect(blocks[i]).grow(-2))
			"floor":
				_draw_floor_piece(blocks[i], i == inn_sel)
	var moving := _moving_key(blocks)
	if moving != "": # dim where it can't go
		for y in S.INN_GRID.y:
			for x in S.INN_GRID.x:
				if _anchor(moving, Vector2i(x, y)).x == -9:
					inn_area.draw_rect(_slot_rect(Vector2i(x, y)), Color(0, 0, 0, 0.55))
	if inn_sel >= 0 and inn_sel < blocks.size() and S.furn_spot(blocks[inn_sel]["key"]) == "bed": # floor pieces: gold box
		inn_area.draw_style_box(_flat(Color(0, 0, 0, 0), Color(1.0, 0.85, 0.3), 2, 0), _inn_rect(blocks[inn_sel]).grow(-1))


# A floor piece (1칸, 가로 2 or 세로 2) in its box. Its _top art (16 px a cell) lies on the cells; else its icon.
func _draw_floor_piece(b: Dictionary, picked: bool) -> void:
	var k: String = b["key"]
	var at := _inn_rect(b)
	_draw_piece_box(inn_area, at.grow(-2), S.RARITY_COLORS[S.FURNITURE[k]["grade"]], picked)
	var tex := _top_tex(k, _furn_tex(k))
	if tex.get_size() != Vector2(_furn_size(k)) * 16.0: # no _top art: the icon keeps a margin
		at = at.grow(-5)
	var sc := maxi(1, floori(minf(at.size.x / tex.get_width(), at.size.y / tex.get_height())))
	inn_area.draw_texture_rect(tex, Rect2((at.get_center() - tex.get_size() * sc / 2.0).round(), tex.get_size() * sc), false)


# A bed seen from above straight on the boards: the picture at a whole-number scale, no fill.
func _draw_furn_flat(b: Dictionary) -> void:
	var art := _top_tex(b["key"], _furn_tex(b["key"]))
	var at := _inn_rect(b)
	var up := maxi(1, floori(minf(at.size.x / art.get_width(), at.size.y / art.get_height())))
	inn_area.draw_texture_rect(art, Rect2((at.get_center() - art.get_size() * up / 2.0).round(), art.get_size() * up), false)


# The box of a piece standing on a placing board (진열, 여관): rounded, its grade round it, gold while picked.
func _draw_piece_box(c: Control, r: Rect2, edge: Color, picked: bool) -> void:
	var box := _flat(Color(0.3, 0.23, 0.1, 0.95) if picked else Color(0.05, 0.035, 0.025, 0.95), Color(1.0, 0.85, 0.3) if picked else edge, 2 if picked else 1, 0)
	box.set_corner_radius_all(3)
	c.draw_style_box(box, r)


# Tap-tap, as on the shelf: a piece picked from the list goes onto the tapped cell (replacing); a tapped piece moves.
func _inn_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.pressed):
		return
	var p: Vector2 = ((e.position - FRAME_IN) / BCELL).floor()
	var cell := Vector2i(p)
	if cell.x < 0 or cell.y < 0 or cell.x >= S.INN_GRID.x or cell.y >= S.INN_GRID.y:
		return
	var blocks: Array = main.inn_rooms[inn_room]["blocks"]
	var at := -1
	for i in blocks.size():
		if cell in S.furn_cells(blocks[i]):
			at = i
	var moving := _moving_key(blocks)
	var to := _anchor(moving, cell) if moving != "" else Vector2i(-9, -9)
	var stays: bool = inn_sel >= 0 and inn_sel < blocks.size() and to == Vector2i(blocks[inn_sel]["x"], blocks[inn_sel]["y"])
	if e.button_index == MOUSE_BUTTON_RIGHT and at >= 0:
		main.inn_remove(inn_room, at)
		inn_sel = -1
	elif e.button_index != MOUSE_BUTTON_LEFT:
		return
	elif inn_key == "" and at >= 0 and (inn_sel < 0 or at == inn_sel or stays): # pick it
		inn_sel = at
	elif to.x != -9:
		if main.inn_place(inn_room, moving, to, -1 if inn_key != "" else inn_sel):
			inn_key = ""
			inn_sel = -1
	refresh()


# A furniture card: icon in its rarity frame, name, how many are waiting and what it adds to a night; beds are marked.
func _draw_furn_card(b: Button, k: String) -> void:
	var fu: Dictionary = S.FURNITURE[k]
	_card_icon(b, _furn_tex(k), S.RARITY_COLORS[fu["grade"]])
	var font := get_theme_default_font()
	var shape: Array = S.furn_shape(k)
	b.draw_string(font, Vector2(40, 16), fu["name"], HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 48 - _shape_width(shape) * 8, 12, Color.WHITE)
	_draw_shape_mark(b, shape)
	var n: int = main.furniture.get(k, 0)
	_draw_segs(b, Vector2(40, 33), [["box", "%d" % n, Color.WHITE if n > 0 else EMPTY_COL], ["gold", "+%d" % fu["appeal"], GOLD_COL]])


func _refresh_inn() -> void:
	var rooms: int = main.inn_room_count()
	if rooms == 0:
		if inn_page.visible:
			_show_page("진열")
		return
	inn_room = clampi(inn_room, 0, rooms - 1)
	for i in 3:
		inn_room_btns[i].visible = i < rooms
		inn_room_btns[i].set_pressed_no_signal(i == inn_room)
	if int(main.furniture.get(inn_key, 0)) <= 0:
		inn_key = ""
	for k in inn_cards:
		var n: int = main.furniture.get(k, 0)
		inn_cards[k].visible = n > 0 or main.furniture_open(k)
		inn_cards[k].disabled = n <= 0
		inn_cards[k].modulate.a = 1.0 if n > 0 else 0.5
		inn_cards[k].set_pressed_no_signal(k == inn_key)
		inn_cards[k].queue_redraw()
	if inn_sel >= main.inn_rooms[inn_room]["blocks"].size():
		inn_sel = -1
	inn_pane["trash"].visible = inn_sel >= 0
	inn_area.queue_redraw()


# ---------- 행사 판: each season's festival poster (ribbon on top, two ads in the middle, 4 decorations below) ----------

const PART_EDGE := Color(0.55, 0.42, 0.28) # poster parts have no grade
var fest_area: Control
var fest_pane := {}
var fest_cards := {}         # part key -> its card
var fest_season := -1        # the poster shown; -1 = today's season
var fest_key := ""           # part picked from the list
var fest_sel := ""           # piece picked on the poster: "band", "a0", "a1", "d0".."d3"
const FEST_ZONES := ["band", "a0", "a1", "d0", "d1", "d2", "d3"]


func _fest_board_tab() -> Control:
	var box := VBoxContainer.new()
	box.name = "포스터"
	fest_area = Control.new()
	fest_area.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fest_area.draw.connect(_draw_fest)
	fest_area.gui_input.connect(_fest_input)
	var inv := _std_tab(box, fest_area)
	_left_switch(fest_area, "행사")
	fest_pane = inv
	for i in 4:
		var sb := _sub_button(S.SEASON_NAMES[i])
		sb.pressed.connect(func():
			fest_season = i
			fest_key = ""
			fest_sel = ""
			refresh())
		inv["bar"].add_child(sb)
	for key in S.FEST_PARTS:
		var k: String = key
		fest_cards[k] = _card_button(inv["grid"], func(b): _draw_part_card(b, k),
			func():
				fest_key = k
				fest_sel = ""
				refresh())
		fest_cards[k].set_meta("tip", S.FEST_PARTS[k]["name"])
		fest_cards[k].tooltip_text = _part_fx(k)
	inv["trash"].tooltip_text = "빼기"
	inv["trash"].pressed.connect(func():
		main.poster_remove(fest_season, _fest_row(fest_sel), _fest_i(fest_sel))
		fest_sel = ""
		refresh())
	return box


func _fest_row(zone: String) -> String: # main.posters' key for a zone
	return "ads" if zone.begins_with("a") else "deco" if zone.begins_with("d") else "band"


func _fest_i(zone: String) -> int: # which ad or decoration
	return int(zone.substr(1)) if zone != "band" else 0


func _fest_zone(c: Vector2i) -> String:
	return "band" if c.y == 0 else "d%d" % c.x if c.y == 3 else "a%d" % (c.x / 2)


func _fest_rect(zone: String) -> Rect2:
	if zone == "band":
		return Rect2(FRAME_IN, Vector2(4, 1) * BCELL)
	if zone.begins_with("a"):
		return Rect2(_slot_rect(S.POSTER_AD_CELLS[_fest_i(zone)]).position, BCELL * 2.0)
	return _slot_rect(S.POSTER_DECO_CELLS[_fest_i(zone)])


func _fest_at(zone: String) -> String: # the part standing there ("" = empty)
	var p: Dictionary = main.posters[fest_season]
	return p["band"] if zone == "band" else p[_fest_row(zone)][_fest_i(zone)]


func _fest_fits(key: String, zone: String) -> bool:
	return {"band": "band", "main": "ads", "deco": "deco"}[S.FEST_PARTS[key]["part"]] == _fest_row(zone)


func _draw_fest() -> void:
	if fest_season < 0:
		return
	var art := "poster_%d" % fest_season
	_draw_frame(fest_area, art if _ui("frame_" + art) else "poster") # board, season rim and slot grooves in one picture
	var on: bool = main.fest_now() == fest_season
	var when := "진행 중" if on else "D-%d" % (main.fest_next_day(fest_season) - main.day_of(main.game_time))
	var font := get_theme_default_font() # on the right of the board's top plank, as the 여관's fee
	var at := Vector2(FRAME_SIZE.x - 14.0 - font.get_string_size(when, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x, 19.0)
	fest_area.draw_string_outline(font, at, when, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 3, Color.BLACK)
	fest_area.draw_string(font, at, when, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, GOLD_COL)
	for zone in FEST_ZONES:
		var r := _fest_rect(zone)
		var k := _fest_at(zone)
		if k != "": # an empty slot is just the groove in frame_poster
			_draw_piece_box(fest_area, r.grow(-2), PART_EDGE, zone == fest_sel)
			var tex := _icon(k)
			var wide := _ui("fband_wide_%d" % S.FEST_PARTS[k]["days"]) if zone == "band" else null # the ribbon says D-n itself
			if wide:
				tex = wide
			if tex:
				var room := r.size - Vector2(4, 4) if wide else Vector2.ONE * (minf(r.size.x, r.size.y) - 10.0)
				var up := maxi(1, floori(minf(room.x / tex.get_width(), room.y / tex.get_height())))
				var size := tex.get_size() * up
				fest_area.draw_texture_rect(tex, Rect2((r.get_center() - size / 2.0).round(), size), false)
		if fest_key != "" and not _fest_fits(fest_key, zone): # dim where it can't go
			fest_area.draw_rect(r, Color(0, 0, 0, 0.35))


# Tap-tap, as on the other boards: a part picked from the list goes onto its zone; a tapped ad or decoration moves.
func _fest_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.pressed) or main.fest_now() == fest_season:
		return
	var c := Vector2i(((e.position - FRAME_IN) / BCELL).floor())
	if c.x < 0 or c.y < 0 or c.x >= 4 or c.y >= 4:
		return
	var zone := _fest_zone(c)
	var here := _fest_at(zone)
	if e.button_index == MOUSE_BUTTON_RIGHT and here != "":
		main.poster_remove(fest_season, _fest_row(zone), _fest_i(zone))
		fest_sel = ""
	elif e.button_index != MOUSE_BUTTON_LEFT:
		return
	elif fest_key != "":
		if _fest_fits(fest_key, zone) and main.poster_place(fest_season, fest_key, _fest_i(zone)):
			fest_key = ""
	elif fest_sel != "" and _fest_row(fest_sel) == _fest_row(zone) and _fest_at(fest_sel) != here: # move; what was there goes back
		var k := _fest_at(fest_sel)
		main.poster_remove(fest_season, _fest_row(fest_sel), _fest_i(fest_sel))
		main.poster_place(fest_season, k, _fest_i(zone))
		fest_sel = zone
	elif here != "":
		fest_sel = zone
	refresh()


func _draw_part_card(b: Button, k: String) -> void:
	_card_icon(b, _icon(k), PART_EDGE)
	var font := get_theme_default_font()
	var nm: String = S.FEST_PARTS[k]["name"]
	# the poster cells it takes, as the little squares on a shelf card (2026-12-13 사용자): band a row of 4, ad 2×2, decoration 1
	var shape: Array = {"band": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)],
		"main": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)], "deco": [Vector2i(0, 0)]}[S.FEST_PARTS[k]["part"]]
	var wide := b.size.x - 48.0 - _shape_width(shape) * 8 # the longest hunt ad takes a step smaller
	b.draw_string(font, Vector2(40, 16), nm, HORIZONTAL_ALIGNMENT_LEFT, wide, 12 if font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x <= wide else 11, Color.WHITE)
	_draw_shape_mark(b, shape)
	var n: int = main.furniture.get(k, 0)
	_draw_segs(b, Vector2(40, 33), [["box", "%d" % n, Color.WHITE if n > 0 else EMPTY_COL], ["up", _part_short(k), GOLD_COL]])


func _refresh_fest_board() -> void:
	if main.lv("workshop") == 0: # a restart took the smith away
		if fest_board.visible:
			_show_page("진열")
		return
	if fest_season < 0:
		fest_season = S.season_of(main.day_of(main.game_time))
	for i in 4:
		fest_pane["bar"].get_child(i).set_pressed_no_signal(i == fest_season)
	var locked: bool = main.fest_now() == fest_season
	if locked or int(main.furniture.get(fest_key, 0)) <= 0:
		fest_key = ""
	if locked or (fest_sel != "" and _fest_at(fest_sel) == ""):
		fest_sel = ""
	for k in fest_cards:
		var fp: Dictionary = S.FEST_PARTS[k]
		var n: int = main.furniture.get(k, 0)
		fest_cards[k].visible = (fp["part"] == "band" or fp["season"] == fest_season) and (n > 0 or main.fest_part_open(k))
		fest_cards[k].disabled = n <= 0 or locked
		fest_cards[k].modulate.a = 1.0 if n > 0 and not locked else 0.5
		fest_cards[k].set_pressed_no_signal(k == fest_key)
		fest_cards[k].queue_redraw()
	fest_pane["trash"].visible = fest_sel != ""
	fest_area.queue_redraw()


# The picked block: picture, name, count, price, and its three buttons (same size, along the bottom).
func _block_card(d: Dictionary) -> void:
	var card: Control = d["info"]
	card.tooltip_text = "다른 칸을 누르면 그리로 옮겨요 (있던 물건은 창고로). 할인은 창고 탭에서"
	d["n"] = _chip(d["sub"], "shelf", "가진 수 (매대+창고)")
	d["price"].get_parent().tooltip_text = "지금 받는 값"
	d["body"].visible = false
	d["body"].get_parent().get_child(1).visible = false # no divider: nothing under it but the button
	d["card"] = card
	block_take = d["trash"] # throw the picked block off the shelf (its goods back to the warehouse)
	block_take.tooltip_text = "빼기 (창고로)"
	block_take.pressed.connect(func(): main.remove_block(selected_slot, selected_block); selected_block = -1; refresh())
	block_card = d


# Called by main when a display in the shop is clicked.
func show_slot(id: String) -> void:
	selected_slot = id
	palette_key = ""
	selected_block = -1
	tabs.current_tab = tabs.get_tab_idx_from_control(display_tab)
	_show_page("대장간" if S.slot_kind(id) == "forge" else "진열")
	refresh()


func _slot_name(id: String) -> String:
	return "%s %d" % [S.STORAGE_NAMES[S.slot_kind(id)], int(id.right(1)) + 1]


func _cell_rect(c: Vector2i) -> Rect2: # one square slot of the shelf
	return Rect2(FRAME_IN + Vector2(c) * BCELL, BCELL)


func _cell_at(pos: Vector2) -> Vector2i:
	var g: Vector2i = S.GRID[S.slot_kind(selected_slot)]
	for y in g.y:
		for x in g.x:
			if _cell_rect(Vector2i(x, y)).has_point(pos):
				return Vector2i(x, y)
	return Vector2i(-9, -9)


func _block_at(cell: Vector2i) -> int:
	var blocks: Array = main.displays[selected_slot]["blocks"]
	for i in blocks.size():
		if cell in S.block_cells(blocks[i]):
			return i
	return -1


func _block_rect(b: Dictionary) -> Rect2:
	var r := Rect2()
	for c in S.block_cells(b):
		var cr := _cell_rect(c)
		r = cr if r.size == Vector2.ZERO else r.merge(cr)
	return r


# Click to place (product picked below), click a block to get its buttons, right-click a block to take it off. No dragging.
func _grid_input(e: InputEvent) -> void:
	if not main.displays.has(selected_slot):
		return
	if e is InputEventMouseMotion and (palette_key != "" or (selected_block >= 0 and block_armed)):
		_set_hover(palette_key if palette_key != "" else main.displays[selected_slot]["blocks"][selected_block]["key"], _cell_at(e.position))
	if not (e is InputEventMouseButton and e.pressed):
		return
	var cell := _cell_at(e.position)
	var i := _block_at(cell)
	if e.button_index == MOUSE_BUTTON_RIGHT and i >= 0:
		main.remove_block(selected_slot, i)
		selected_block = -1
	elif e.button_index != MOUSE_BUTTON_LEFT:
		return
	elif palette_key != "": # a good from the list: onto this cell, replacing what is there
		var from: Array = main.block_of(palette_key) # already shown somewhere: that block moves here
		var at := _snap(palette_key, cell)
		var done: bool = main.place_replace(selected_slot, palette_key, at, from[0], from[1]) if not from.is_empty() \
			else main.place_replace(selected_slot, palette_key, at)
		if done:
			palette_key = ""
			selected_block = -1
	elif selected_block >= 0 and block_armed and i != selected_block: # the picked block moves to the tapped cell (replacing)
		var key: String = main.displays[selected_slot]["blocks"][selected_block]["key"]
		if main.place_replace(selected_slot, key, _snap(key, cell), selected_slot, selected_block) or i < 0:
			selected_block = -1
	elif i >= 0: # pick it
		selected_block = i
		block_armed = true
	hover = {}
	refresh()


# On the 대장간 board a part lands in its own place on the 마네킹 the tap is in (head, body, weapon).
func _snap(key: String, cell: Vector2i) -> Vector2i:
	if S.slot_kind(selected_slot) != "forge" or cell.x < 0 or cell.y < 0 or not S.PART_CELL.has(S.PRODUCTS[key].get("gear", "")):
		return cell
	return Vector2i(cell.x / 2 * 2, cell.y / 2 * 2) + S.PART_CELL[S.PRODUCTS[key]["gear"]]


func _draw_mannequins() -> void: # four 2×2 stands, each with the faint shapes of head, body and weapon
	var ink := Color(1.0, 0.92, 0.75, 0.16)
	for m in 4:
		var org := FRAME_IN + Vector2(m % 2, m / 2) * BCELL * 2.0
		grid_area.draw_style_box(_flat(Color(0, 0, 0, 0.3), Color(1.0, 0.85, 0.5, 0.5), 1, 0), Rect2(org, BCELL * 2).grow(-0.5))
		grid_area.draw_circle(org + BCELL * Vector2(0.5, 0.5), 8.0, ink)
		var b := org + BCELL * Vector2(0.5, 1.5)
		grid_area.draw_colored_polygon(PackedVector2Array([b + Vector2(-8, -12), b + Vector2(8, -12), b + Vector2(11, 12), b + Vector2(-11, 12)]), ink)
		var w := org + BCELL * Vector2(1.5, 1.0)
		grid_area.draw_rect(Rect2(w + Vector2(-2, -20), Vector2(4, 40)), ink)
		grid_area.draw_rect(Rect2(w + Vector2(-7, -6), Vector2(14, 3)), ink)


func _set_hover(key: String, cell: Vector2i) -> void:
	cell = _snap(key, cell)
	var g: Vector2i = S.GRID[S.slot_kind(selected_slot)] # replacing is allowed: only the edges can stop it
	var inside: bool = S.block_cells({"key": key, "x": cell.x, "y": cell.y}).all(func(c): return c.x >= 0 and c.y >= 0 and c.x < g.x and c.y < g.y)
	hover = {"key": key, "cell": cell, "ok": inside, "from": selected_block if palette_key == "" else -2}
	grid_area.queue_redraw()


func _draw_cells(cells: Array, fill: Color, edge: Color) -> void:
	for c in cells:
		var r := _cell_rect(c).grow(-1)
		grid_area.draw_rect(r, fill)
		grid_area.draw_rect(r, edge, false, 1.5)


func _draw_grid() -> void:
	if not main.displays.has(selected_slot):
		return
	var kind: String = S.slot_kind(selected_slot)
	var g: Vector2i = S.GRID[kind]
	var style: int = main.displays[selected_slot]["style"]
	var font := get_theme_default_font()
	var pic := Rect2(FRAME_IN, BCELL * 4)
	var fk: String = kind if kind in ["forge", "cold", "hot"] and _ui("frame_" + kind) != null else "shelf"
	_draw_frame(grid_area, fk)
	if kind == "forge" and _ui("frame_forge") == null: # the picture already shows the 마네킹
		_draw_mannequins()
	if style >= 1: # trim
		grid_area.draw_rect(pic.grow(2), Color(0.9, 0.8, 0.6, 0.8), false, 1.0)
	if style >= 2: # gold frame
		grid_area.draw_rect(pic.grow(4), Color(1.0, 0.8, 0.3), false, 3.0)
	if style >= 3: # gems on the corners
		for p in [pic.position, Vector2(pic.end.x, pic.position.y), pic.end, Vector2(pic.position.x, pic.end.y)]:
			grid_area.draw_circle(p, 5, Color(0.3, 0.9, 1.0))
			grid_area.draw_arc(p, 5, 0, TAU, 12, Color(1, 1, 1, 0.7), 1.0)

	var blocks: Array = main.displays[selected_slot]["blocks"]
	for i in blocks.size(): # one framed box per block over all its cells: count on top, picture in the middle, price tag at the bottom
		if not hover.is_empty() and hover.get("from", -2) == i:
			continue
		var b: Dictionary = blocks[i]
		var col: Color = S.PRODUCTS[b["key"]]["color"]
		var r := _block_rect(b).grow(-2)
		_draw_piece_box(grid_area, r, S.RARITY_COLORS[S.product_rarity(b["key"])], i == selected_block)
		var a := 1.0 if main.have_unit(b["key"]) > 0 else 0.35 # sold out (shelf and warehouse): faded
		var mid := r.grow(-3)
		var itex := _icon(b["key"])
		if itex: # whole-number scale, centred
			var ts: Vector2 = itex.get_size()
			var sc := maxi(1, floori(minf(mid.size.y / ts.y, mid.size.x / ts.x)))
			grid_area.draw_texture_rect(itex, Rect2((mid.get_center() - ts * sc / 2.0).round(), ts * sc), false, Color(1, 1, 1, a))
		else:
			grid_area.draw_rect(Rect2(mid.get_center() - Vector2(8, 8), Vector2(16, 16)), Color(col, a))

	if kind == "forge":
		_draw_zones(grid_area)
	var holding: String = palette_key if palette_key != "" else (blocks[selected_block]["key"] if selected_block >= 0 and block_armed else "")
	if kind == "forge" and holding != "": # dim what this part can't go on (its place on each 마네킹; a weapon takes two cells)
		var pc: Vector2i = S.PART_CELL.get(S.PRODUCTS[holding].get("gear", ""), Vector2i(-1, -1))
		for y in g.y:
			for x in g.x:
				var d := Vector2i(x % 2, y % 2) - pc
				if not (d == Vector2i.ZERO or (d == Vector2i(0, 1) and S.PRODUCTS[holding]["shape"].size() == 2)):
					grid_area.draw_rect(_cell_rect(Vector2i(x, y)).grow(-1), Color(0, 0, 0, 0.55))
	if not hover.is_empty(): # ghost: green = fits, red = doesn't
		var ghost: Array = S.block_cells({"key": hover["key"], "x": hover["cell"].x, "y": hover["cell"].y}) \
			.filter(func(c): return c.x >= 0 and c.y >= 0 and c.x < g.x and c.y < g.y)
		var gc := Color(0.3, 1.0, 0.4) if hover["ok"] else Color(1.0, 0.25, 0.2)
		_draw_cells(ghost, Color(gc, 0.3), gc)


# A paper price tag hanging from the plank under a block: art/ui/price_tag.png (nine-slice) or a drawn one.
func _draw_price_tag(font: Font, top_mid: Vector2, text: String, sale: bool, max_w := 999.0) -> void:
	var w := minf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x + 9, max_w)
	var r := Rect2(Vector2(roundf(top_mid.x - w / 2.0), top_mid.y), Vector2(w, 12))
	var t := _ui("price_tag")
	if t:
		if not icons.has("tag_box"): # nine-slice margins of the art: L4 R3 T2 B2
			var sb := StyleBoxTexture.new()
			sb.texture = t
			sb.texture_margin_left = 4
			sb.texture_margin_right = 3
			sb.texture_margin_top = 2
			sb.texture_margin_bottom = 2
			icons["tag_box"] = sb
		grid_area.draw_style_box(icons["tag_box"], r)
	else:
		grid_area.draw_rect(r, Color(0.95, 0.9, 0.78))
		grid_area.draw_rect(r, Color(0.45, 0.35, 0.22), false, 1.0)
		grid_area.draw_circle(r.position + Vector2(3, 3), 1.2, Color(0.45, 0.35, 0.22))
	grid_area.draw_string(font, r.position + Vector2(5, 10), text, HORIZONTAL_ALIGNMENT_LEFT, w - 6, 10,
		Color(0.75, 0.12, 0.08) if sale else Color(0.22, 0.14, 0.07))


# The one way goods are written on this tab: price (gold) · on display (white).
func _draw_stats(c: CanvasItem, at: Vector2, key: String, price_only := false) -> void: # price_only: 발주 (auto-order keeps the shelves)
	var font := get_theme_default_font()
	var pub: bool = S.PRODUCTS[key]["storage"] == "pub" # 호프 supplies: never shelved, used from the warehouse
	var held: int = main.backroom.get(key, 0)
	var blk_at: Array = main.block_of(key)
	var second := ["box", "%d" % held, Color.WHITE if held > 0 else EMPTY_COL] if pub else ["shelf", "%d" % main.have_unit(key), Color.WHITE if main.have_unit(key) > 0 or not main.displayed(key) else EMPTY_COL]
	for seg in [["gold", "%d" % main.base_price(key), GOLD_COL],
			second].slice(0, 1 if price_only else 2):
		var ic := _ui(seg[0])
		if ic:
			c.draw_texture(ic, at + Vector2(0, -10))
			at.x += 14
		c.draw_string(font, at, seg[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, seg[2])
		at.x += font.get_string_size(seg[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 9
	if price_only and not blk_at.is_empty(): # 창고: on a shelf = the shelf icon, else nothing
		var sh := _ui("shelf")
		if sh:
			c.draw_texture(sh, at + Vector2(0, -10))


# A palette card: icon, name, how many shelf cells it takes, and the same numbers as everywhere else.
# The left column of a list card: a framed icon (whole-number scale), dark when not known yet.
func _card_icon(b: Button, tex: Texture2D, edge: Color, known := true) -> void:
	_mark_item(b, tex, known)
	b.draw_style_box(_edge_box(edge), Rect2(3, 3, 34, b.size.y - 6)) # unknown ones too
	if tex:
		var ts: Vector2 = tex.get_size()
		var sc := maxi(1, floori(34.0 / maxf(ts.x, ts.y)))
		b.draw_texture_rect(tex, Rect2(Vector2((40.0 - ts.x * sc) / 2.0, (42.0 - ts.y * sc) / 2.0).round(), ts * sc), false,
			Color.WHITE if known else Color(0, 0, 0, 0.75))
	if not known:
		b.draw_string(get_theme_default_font(), Vector2(40, 26), "???", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.6, 0.6, 0.6))


# icon + text pieces along a card's second line
func _draw_segs(c: CanvasItem, at: Vector2, segs: Array, right := 0.0) -> void: # right > 0: the line stays left of it
	var font := get_theme_default_font()
	var fs := 11
	var gap := 9
	while right > 0.0 and fs > 8 and at.x + segs.reduce(func(w, sg): return w + (14 if _ui(sg[0]) else 0) + font.get_string_size(sg[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + gap, -gap) > right:
		if gap > 4:
			gap = 4
		else:
			fs -= 1
	for seg in segs:
		var ic := _ui(seg[0])
		if ic:
			c.draw_texture(ic, at + Vector2(0, -10))
			at.x += 14
		c.draw_string(font, at, seg[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, seg[2])
		at.x += font.get_string_size(seg[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + gap


# A 재료 card: icon, name, how many are held and what the guild pays for one.
# A trophy or relic as the list shows it: {name, effect, tex, edge, got, known, have, need, fx_icon}.
const MEDAL_EDGE := [Color(0.8, 0.5, 0.25), Color(0.8, 0.84, 0.9), Color(1.0, 0.85, 0.3)] # 동 은 금
func _medal_tex(md: int) -> Texture2D:
	return _ui("medal_%d" % md) if _ui("medal_%d" % md) else _ui("star")


func _medal_edge(md: int) -> Color:
	return MEDAL_EDGE[md - 1] if md > 0 else Color(0.4, 0.38, 0.36)


func _trophy(k: String) -> Dictionary:
	if k.begins_with("exam:"): # a 본부 시험 medal
		var ex: Dictionary = main.exams[int(k.substr(5))]
		var md: int = ex["medal"]
		return {"name": S.EVENTS[ex["kind"]]["name"], "effect": "%d일차 · 점수 %d / 금 기준 %d" % [int(ex["day"]), int(ex["score"]), int(ex["need"])], "tex": _medal_tex(md), "edge": _medal_edge(md),
			"got": true, "known": true, "have": 1, "need": 1, "fx_icon": "star", "day": int(ex["day"])}
	if k.begins_with("relic:"):
		var m := k.substr(6)
		var kind: String = S.RELICS[m]
		var got: bool = m in main.relics
		var known: bool = got or main.hunts.has(m)
		return {"name": S.MONSTERS[m]["name"] if known else "???", "effect": S.RELIC_KINDS[kind], "tex": _mon_tex(m), "edge": Color(0.55, 0.42, 0.28),
			"got": got, "known": known, "have": mini(int(main.hunts.get(m, 0)), S.RELIC_HUNTS), "need": S.RELIC_HUNTS,
			"fx_icon": {"visit": "member", "pub": "mug", "fee": "star", "loot": "gold"}[kind]}
	var what := k.get_slice("_", 0)
	var step := int(k.get_slice("_", 1))
	var tier: int = (step - 1) / 2 if what == "rank" else step - 1 # 동·은·금 = 일반·고급·희귀 (ranks: E·D, C·B, A)
	var art := _ui("trophy_" + what)
	var pg: Vector2i = main.trophy_progress(k)
	return {"name": S.trophy_name(k), "effect": S.trophy_desc(k), "tex": art if art else _ui("star"), "edge": S.RARITY_COLORS[clampi(tier, 0, 2)],
		"got": k in main.trophies, "known": true, "have": mini(pg.x, pg.y), "need": pg.y,
		"fx_icon": {"shop": "bounty", "pub": "mug", "dish": "tab_dish", "craft": "tab_craft", "inn": "emote_zzz", "rank": "star"}[what]}


func _draw_trophy_card(b: Button, k: String) -> void:
	var t := _trophy(k)
	b.modulate = Color.WHITE if t["got"] else Color(1, 1, 1, 0.5) # not won yet: faded
	b.set_meta("tip", "%s\n%s" % [t["name"], t["effect"]] if t["effect"] != "" and t["known"] else t["name"])
	_card_icon(b, t["tex"], t["edge"], t["known"])
	if not t["known"]:
		return
	b.draw_string(get_theme_default_font(), Vector2(40, 16), t["name"], HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 44, 12, Color.WHITE)
	_draw_segs(b, Vector2(40, 33), [["ok", "%d일차" % t["day"] if t.has("day") else "", Color.WHITE]] if t["got"] else [["bounty", "%d/%d" % [t["have"], t["need"]], Color.WHITE]])


func _refresh_trophy_info(k: String) -> void:
	var p := order_pane
	var t := _trophy(k)
	_pane_head(p, t["tex"], t["name"], "", not t["known"], t["edge"])
	p["price"].get_parent().visible = false
	var fx: Control = p["tfx"].get_parent()
	fx.visible = t["effect"] != "" and t["known"]
	fx.get_child(0).texture = _ui(t["fx_icon"])
	p["tfx"].text = t["effect"]
	p["tprog"].get_parent().get_child(0).texture = _ui("ok" if t["got"] else "bounty")
	p["tprog"].text = "획득" if t["got"] else "%d/%d" % [t["have"], t["need"]]


func _draw_mat_card(b: Button, k: String) -> void:
	var n: int = main.materials.get(k, 0)
	var r := _mat_region(k)
	var known: bool = n > 0 or r == "" or main.region_open(r)
	_card_icon(b, _icon(k), Color(0.55, 0.42, 0.28), known)
	if not known:
		return
	b.draw_string(get_theme_default_font(), Vector2(40, 16), S.MATERIALS[k]["name"], HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 44, 12, Color.WHITE)
	var appr: int = main.lv("appraiser")
	_draw_segs(b, Vector2(40, 33), [["box", "%d" % n, Color.WHITE if n > 0 else EMPTY_COL],
		["gold", "%d" % int(round(S.MATERIALS[k]["price"] * (1.0 - 0.1 * appr))), GOLD_COL]])


func _draw_card(b: Button, key: String) -> void:
	var p: Dictionary = S.PRODUCTS[key]
	var tex := _icon(key)
	_mark_item(b, tex, main.unlocked(key))
	if not main.unlocked(key): # not on sale yet: a dark silhouette
		_card_icon(b, tex, S.RARITY_COLORS[S.product_rarity(key)], false)
		return
	var ring := StyleBoxFlat.new()
	ring.bg_color = RARITY_FILL
	var none_left: bool = b.get_parent() != palette_box and not main.order_settings[key]["auto"] and int(main.stock[key]) <= 0 and int(main.backroom.get(key, 0)) <= 0
	ring.border_color = Color(0.9, 0.25, 0.2) if none_left else S.RARITY_COLORS[S.product_rarity(key)] # red: none left, nobody ordering
	ring.set_border_width_all(2)
	ring.set_corner_radius_all(3)
	b.draw_style_box(ring, Rect2(3, 3, 34, b.size.y - 6))
	if tex: # whole-number scale, centred in the 40px left column: 10x12 -> x2, 10x16 swords -> x2
		var ts: Vector2 = tex.get_size()
		var sc := maxi(1, floori(34.0 / maxf(ts.x, ts.y)))
		var r := Rect2(Vector2((40.0 - ts.x * sc) / 2.0, (42.0 - ts.y * sc) / 2.0).round(), ts * sc)
		b.draw_texture_rect(tex, r, false)
	else:
		b.draw_rect(Rect2(9, 9, 22, 22), p["color"])
	var cells := _shape_width(p["shape"])
	b.draw_string(get_theme_default_font(), Vector2(40, 16), p["name"], HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 48 - cells * 8, 12, Color.WHITE)
	var heat := _storage_mark(key)
	if heat: # cold / hot goods: a small mark after the name
		var nw := get_theme_default_font().get_string_size(p["name"], HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 60 - cells * 8, 12).x
		b.draw_texture_rect(heat, Rect2(Vector2(43 + nw, 6), Vector2(10, 10)), false)
	_draw_shape_mark(b, p["shape"])
	var order_card: bool = b.get_parent() != palette_box
	_draw_stats(b, Vector2(40, 33), key, order_card)
	if order_card: # 발주 keys: the shelf block's price tags after the price, the auto-order mark in the bottom-right corner
		if main.order_settings[key]["auto"]:
			_draw_spin(b, Vector2(b.size.x - 11.0, b.size.y - 11.0))
		return


func _shape_width(shape: Array) -> int: # in cells
	var w := 0
	for o in shape:
		w = maxi(w, o.x + 1)
	return w


# The little squares in a card's top-right corner: the cells the thing takes on its board.
func _draw_shape_mark(b: Control, shape: Array) -> void:
	var cells := _shape_width(shape)
	for o in shape:
		b.draw_rect(Rect2(Vector2(b.size.x - 7 - (cells - o.x) * 8, 7 + o.y * 8), Vector2(7, 7)), CELL_MARK)


# The auto-order mark: art/ui/auto turning slowly (a drawn arc arrow until the picture exists).
func _draw_spin(c: CanvasItem, at: Vector2, idle := false) -> void: # idle: on, but nothing to make it with — dim and still
	var a := 0.0 if idle else Time.get_ticks_msec() / 1000.0 * 1.6
	var shade := Color(1, 1, 1, 0.35) if idle else Color.WHITE
	var tex := _ui("auto")
	if tex:
		c.draw_set_transform(at, a)
		c.draw_texture(tex, -tex.get_size() / 2.0, Color(0.7, 1.0, 0.7) * shade)
		c.draw_set_transform(Vector2.ZERO)
		return
	var col := Color(0.6, 0.95, 0.6) * shade
	c.draw_arc(at, 4.5, a, a + 4.6, 12, col, 1.5)
	var tip := at + Vector2.from_angle(a + 4.6) * 4.5
	var dir := Vector2.from_angle(a + 4.6 + PI / 2)
	c.draw_colored_polygon(PackedVector2Array([tip + dir * 3, tip + dir.rotated(2.3) * 3, tip + dir.rotated(-2.3) * 3]), col)


func _rebuild_palette(choices: Array) -> void:
	for ch in palette_box.get_children():
		ch.queue_free()
	palette_rows.clear()
	if choices.is_empty():
		var l := Label.new()
		l.text = "놓을 수 있는 물건이 없어요."
		palette_box.add_child(l)
	for key in choices:
		var k: String = key
		var b := _card_button(palette_box, func(c): _draw_card(c, k), func(): palette_key = k; selected_block = -1) # same card as 발주
		b.set_meta("key", k)
		palette_rows[k] = b


# A sub-tab button over a list (진열 선반 1/2, 요리 요리/술): all the same shape.
func _sub_button(text: String) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.text = text
	return b


func _refresh_display() -> void:
	var forge: bool = grid_area.get_meta("page", "진열") == "대장간"
	if forge and main.lv("workshop") == 0: # a restart took the smith away
		_show_page("진열")
		forge = false
	var ids: Array = main.slot_ids().filter(func(id): return (S.slot_kind(id) == "forge") == forge)
	if not selected_slot in ids:
		selected_slot = ids[0]
		palette_key = ""
		selected_block = -1
		hover = {}
	if ",".join(ids) != slot_bar_seen:
		slot_bar_seen = ",".join(ids)
		for ch in slot_bar.get_children():
			ch.queue_free()
		for id in ids:
			var kind: String = S.slot_kind(id) # the buttons' short names; hover tips keep the stand's full name
			var b := _sub_button("%s %d" % [{"shelf": "일반", "cold": "얼음", "hot": "화염"}.get(kind, S.STORAGE_NAMES[kind]), int(id.right(1)) + 1])
			b.set_meta("slot", id)
			b.pressed.connect(func(): selected_slot = id; palette_key = ""; hover = {}; selected_block = -1)
			slot_bar.add_child(b)
	for b in slot_bar.get_children():
		b.button_pressed = b.get_meta("slot", "") == selected_slot

	var choices: Array = main.slot_choices(selected_slot)
	var seen := selected_slot + ":" + ",".join(choices)
	if seen != palette_seen:
		palette_seen = seen
		_rebuild_palette(choices)
	if not palette_key in choices:
		palette_key = ""
	if palette_key != "" and main.on_display(palette_key):
		palette_key = "" # one block per good
	for key in palette_rows:
		var shown: bool = main.on_display(key)
		if palette_rows[key].disabled != shown:
			palette_rows[key].disabled = shown
		palette_rows[key].modulate.a = 0.5 if shown else 1.0
		palette_rows[key].button_pressed = key == palette_key
		palette_rows[key].queue_redraw()

	var bonus: float = main.set_bonus(selected_slot)
	style_label.text = "세트 보너스 +%d%%" % int(round(bonus * 100)) if bonus > 0 else ""
	style_label.visible = bonus > 0
	var blocks: Array = main.displays[selected_slot]["blocks"]
	if selected_block >= blocks.size():
		selected_block = -1
	block_card["trash"].visible = selected_block >= 0 # nothing picked on its own: the trash shows only for a tapped block
	block_card["card"].visible = selected_block >= 0
	if selected_block >= 0:
		var b: Dictionary = blocks[selected_block]
		_pane_head(block_card, _icon(b["key"]), S.PRODUCTS[b["key"]]["name"], "", false, S.RARITY_COLORS[S.product_rarity(b["key"])])
		block_card["n"].text = "%d" % main.have_unit(b["key"])
		block_card["n"].add_theme_color_override("font_color", PANE_INK if main.have_unit(b["key"]) > 0 else EMPTY_COL)
		block_card["price"].text = "%dG" % main.block_price(b)
	grid_area.queue_redraw()


# ---------- 의뢰: client requests and the wanted board ----------

var jobs_seen := -1          # main.jobs_version the list was last built for
var offer_sel := -1          # offer shown in the side pane
var side := {}               # the side pane's live parts: id, info, fee, post, who, sup, n
func _bcell() -> float:
	return BCELL.x


func _borigin() -> Vector2: # top-left of the cells
	return FRAME_IN


var board_area: Control
var board_at := {}           # board cell -> the posted job covering it
var board_hover := {}        # placing preview: cell, size, ok
var post_sel := -1
var post_pane := {}
var map_offer_box: VBoxContainer # 지도 tab: the picked request's choices
var post_armed := false      # 게시: the pick came from a tap (only then does tapping an empty cell move it)
var post_on_board := false   # 게시: picked on the board itself (only then the X shows)
var post_job_rows := {}      # 현상금: waiting hunt id -> {o, b card}: [게시] on, not on the board yet
var board_page := 0          # 게시: the board shown ([게시1][게시2] …, like the 진열 shelves)
var board_pages_seen := 0
var post_offers_seen := ""
var map_offers_seen := ""
var offer_pick := {}         # offer id -> bounty preset picked: 0 적음 / 1 중간 / 2 많음 (kept across rebuilds)

var offer_supply := {}       # offer id -> potion sent along ("" = none)
var offer_stamina := {}      # offer id -> 스테미너 물약 sent along ("" = none)



# 게시: the posters on the wanted board as slots (they stay up and repeat), the picked one's details on the right.
func _jobs_tab() -> Control:
	var box := VBoxContainer.new()
	box.name = "게시"
	board_area = Control.new() # the board stand with its paper cells, drawn like the 진열 shelf grid
	board_area.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	board_area.draw.connect(_draw_board)
	board_area.gui_input.connect(_board_input)
	board_area.mouse_exited.connect(func(): board_hover = {}; board_area.queue_redraw())
	var inv := _std_tab(box, board_area) # the board stand is the left column, top to bottom
	_left_switch(board_area, "게시")
	inv["olist"] = inv["grid"]
	inv["trash"].tooltip_text = "내리기"
	inv["trash"].pressed.connect(func():
		main.cancel_job(post_sel)
		post_sel = -1
		refresh())
	inv["tab"] = box
	post_pane = inv
	return box


func _board_cell(at: Vector2) -> int:
	var c := Vector2i(((at - _borigin()) / _bcell()).floor())
	if c.x < 0 or c.y < 0 or c.x >= main.board_w() or c.y >= main.board_h():
		return -1
	return board_page * S.BOARD_PAGE + c.x + c.y * S.BOARD_COLS


func _board_rect(slot: int, sh := Vector2i.ONE) -> Rect2:
	var cell: int = slot % int(S.BOARD_PAGE) # slot = page × BOARD_PAGE + x + y × BOARD_COLS
	var at := Vector2(cell % int(S.BOARD_COLS), cell / int(S.BOARD_COLS)) * _bcell()
	return Rect2(_borigin() + at, Vector2(sh) * _bcell())


# A wanted paper filling r, drawn the same at every size: sheet, pin, WANTED band, the monster in what is left.
const POSTER_PAD := 3.0 # between a paper and the edge of its board cells
# "WANTED" as 3-5 px wide letters, 5 rows each, so it scales by whole steps with the paper
const WANTED := [["#...#", "#...#", "#.#.#", "##.##", "#...#"], [".#.", "#.#", "###", "#.#", "#.#"], ["#..#", "##.#", "#.##", "#..#", "#..#"],
	["###", ".#.", ".#.", ".#.", ".#."], ["###", "#..", "##.", "#..", "###"], ["##.", "#.#", "#.#", "#.#", "##."]]


func _mon_tex(m: String) -> Texture2D:
	if S.TRADES.has(m): # a trade shows its region's trade parcel (2026-12-13 사용자)
		return _ui("trade_" + S.TRADES[m]["region"])
	var k := "mon:" + m
	if not icons.has(k):
		var face := "res://art/monsters/face_%s.png" % m # the face only, on posters; the whole body until it is drawn
		var path := face if ResourceLoader.exists(face) else "res://art/monsters/%s.png" % m
		icons[k] = load(path) if ResourceLoader.exists(path) else null
	return icons[k]


# A paper in r; with a job, its monster's face under the band, as big as the space lets it (shape kept).
func _draw_poster(c: CanvasItem, r: Rect2, j = null) -> void:
	r = Rect2(r.position.round(), r.size.round())
	c.draw_rect(r, Color("d6bc86"))
	c.draw_rect(Rect2(r.position.x + 1, r.end.y - 4, r.size.x - 2, 3), Color("bca06a"))
	c.draw_rect(r.grow(-0.5), Color("3c0c06"), false, 1.0)
	var word := 28.0 # letters 5+3+4+3+3+3, one apart, at 1×
	var k := maxf(1.0, minf(floorf((r.size.x - 6) / word), floorf(r.size.y / 20.0)))
	var band := Rect2(r.position.x + 1, r.position.y + 5, r.size.x - 2, 5 * k + 4)
	c.draw_rect(band, Color("c83030"))
	c.draw_rect(Rect2(band.position.x, band.end.y - 1, band.size.x, 1), Color("a02424"))
	var at := Vector2(floorf(r.get_center().x - (21 + 5) * k / 2.0), band.position.y + 2)
	for letter in WANTED:
		for y in 5:
			for x in letter[y].length():
				if letter[y][x] == "#":
					c.draw_rect(Rect2(at + Vector2(x, y) * k, Vector2(k, k)), Color("f6e4bc"))
		at.x += (letter[0].length() + 1) * k
	c.draw_circle(Vector2(r.get_center().x, r.position.y + 3), 2.0, Color("3c0c06")) # pin
	c.draw_circle(Vector2(r.get_center().x, r.position.y + 3), 1.0, Color("e85a4a"))
	if j != null:
		var hole := Rect2(r.position.x + 4, band.end.y + 2, r.size.x - 8, r.end.y - band.end.y - 6)
		var mt := _mon_tex(j["monster"])
		if mt:
			if not icons.has("used:" + j["monster"]): # the face's opaque part: what gets centred
				icons["used:" + j["monster"]] = mt.get_image().get_used_rect()
			var src: Rect2 = Rect2(icons["used:" + j["monster"]])
			# never stretched: one picture pixel is one screen pixel, as the 용병 portraits (2026-12-12 사용자)
			var z := Vector2.ONE * (maxf(1.0, floorf(minf(hole.size.x / src.size.x, hole.size.y / src.size.y))) if S.is_trade(j) else 1.0) # a small furniture icon: whole steps up
			c.draw_texture_rect_region(mt, Rect2((hole.get_center() - src.size * z / 2.0).round(), src.size * z), src)
	if j != null: # the edge in the tier colour (no tier letter on papers)
		var e := StyleBoxFlat.new()
		e.draw_center = false
		e.border_color = S.RARITY_COLORS[TIER_EDGE[_orank(j)]]
		e.set_border_width_all(2)
		e.set_corner_radius_all(3)
		c.draw_style_box(e, r.grow(1))


func _job_by_id(id: int) -> Variant:
	for j in main.jobs:
		if j["id"] == id:
			return j
	return null


func _draw_board() -> void:
	var c := board_area
	_draw_frame(c, "board")
	if not board_hover.is_empty():
		c.draw_rect(_board_rect(board_hover["cell"], board_hover["size"]), Color(0.3, 0.9, 0.3, 0.45) if board_hover["ok"] else Color(1.0, 0.3, 0.3, 0.45))
	var font := get_theme_default_font()
	for j in main.jobs:
		if int(j.get("slot", -1)) < 0 or int(j["slot"]) / S.BOARD_PAGE != board_page: # only the picked board's papers
			continue
		var r := _board_rect(int(j["slot"]), main.job_size(j))
		_draw_poster(c, r.grow(-POSTER_PAD), j)
		if j["id"] == post_sel: # outside the tier edge
			c.draw_rect(r.grow(3), Color(1.0, 0.85, 0.3), false, 2.0)


# An incoming request card: its paper (by tier) in the frame with the tier mark, the name, the reward.
const TIER_EDGE := [0, 0, 1, 1, 2, 2, 2] # tier -> rarity colour of the card's icon frame (F·E / D·C / B up)


func _draw_offer_card(b: Button, o: Dictionary) -> void:
	var ring := StyleBoxFlat.new() # the monster's face in a frame coloured by tier (no tier letter)
	ring.bg_color = RARITY_FILL
	ring.border_color = S.RARITY_COLORS[TIER_EDGE[_orank(o)]]
	ring.set_border_width_all(2)
	ring.set_corner_radius_all(3)
	b.draw_style_box(ring, Rect2(3, 3, 34, b.size.y - 6))
	var tex := _mon_tex(o["monster"])
	if tex:
		var ts: Vector2 = tex.get_size()
		var sc := maxf(1.0, floorf(30.0 / maxf(ts.x, ts.y))) if maxf(ts.x, ts.y) <= 30.0 else 30.0 / maxf(ts.x, ts.y)
		b.draw_texture_rect(tex, Rect2(Vector2((40.0 - ts.x * sc) / 2.0, (b.size.y - ts.y * sc) / 2.0).round(), ts * sc), false)
	var font := get_theme_default_font()
	var sh: Vector2i = main.job_size(o) # paper size, like a good's block cells: fixed right column
	var cw := 5.0
	for y in sh.y:
		for x in sh.x:
			b.draw_rect(Rect2(Vector2(b.size.x - 6 - (sh.x - x) * (cw + 1), 5 + y * (cw + 1)), Vector2(cw, cw)), Color(0.93, 0.84, 0.64))
	var st: String = o.get("state", "")
	var title: String = S.job_title(o)
	var col := Color.WHITE
	if st == "taken" and o.has("t0"): # out: how far along, green
		title += " (%d%%)" % int(clampf(1.0 - o["t"] / maxf(o["t0"], 1.0), 0.0, 1.0) * 100)
		col = Color(0.55, 0.95, 0.55)
	elif st == "returning": # on the way back, sky blue
		title += " (100%)"
		col = Color(0.55, 0.85, 1.0)
	b.draw_string(font, Vector2(40, 16), title, HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 48 - sh.x * (cw + 1), 12, col)
	var pay := int(o.get("bounty_pref", o.get("bounty", S.bounty_presets(o["reward"])[1])))
	var segs := [["gold", "-%d" % pay, GOLD_COL]]
	segs.append(["star", "%d" % main.job_honor(o.merged({"bounty": pay}, true)), Color(1.0, 0.85, 0.4)])
	_draw_segs(b, Vector2(40, 33), segs)
	var si := _ui(JOB_ICONS[st]) if st != "" else null # on the board / out / coming back
	if si:
		b.draw_texture(si, Vector2(b.size.x - 8, b.size.y - 8) - si.get_size())


# A small tier badge drawn with its bottom-right corner at br (board papers).
func _draw_tier(c: CanvasItem, br: Vector2, rank: int, small := false) -> void: # small: on a board paper's corner
	var t: String = S.MERC_RANKS[rank]
	var font := get_theme_default_font()
	var fs := 8 if small else 10
	var h := 10.0 if small else 13.0
	var w: float = font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + (4 if small else 6)
	var box := Rect2(br - Vector2(w, h), Vector2(w, h))
	c.draw_rect(box, Color(0.12, 0.08, 0.05))
	c.draw_rect(box, RANK_COLORS[rank], false, 1.0)
	c.draw_string(font, Vector2(box.position.x + (2 if small else 3), box.end.y - (2 if small else 3)), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, RANK_COLORS[rank].lightened(0.15))


# A paper sh tapped past the board's right or bottom edge is pulled in to where it fits (as the inn's beds are).
func _board_pull(cell: int, sh: Vector2i) -> int:
	var local: int = cell % int(S.BOARD_PAGE)
	var x: int = mini(local % int(S.BOARD_COLS), int(S.BOARD_COLS) - sh.x)
	var y: int = mini(local / int(S.BOARD_COLS), int(S.BOARD_ROWS) - sh.y)
	return cell - local + y * int(S.BOARD_COLS) + x


# Tap a poster = pick it; with a request or a poster picked, tap an empty cell = put it there (if it fits).
func _drop_post() -> void:
	post_sel = -1
	post_armed = false
	post_on_board = false


func _board_input(e: InputEvent) -> void:
	var cell := _board_cell(e.position) if e is InputEventMouse else -1
	if e is InputEventMouseMotion:
		var n := Vector2i.ZERO
		var ign := -1
		var held = _job_by_id(post_sel)
		if held == null and post_job_rows.has(post_sel):
			held = post_job_rows[post_sel]["o"]
		if post_armed and held != null:
			n = main.job_size(held)
			ign = post_sel
		var was := board_hover
		if cell >= 0 and n != Vector2i.ZERO and not board_at.has(cell):
			cell = _board_pull(cell, n)
		board_hover = {"cell": cell, "size": n, "ok": main.board_fits(cell, n, ign)} if cell >= 0 and n != Vector2i.ZERO and not board_at.has(cell) else {}
		if board_hover != was:
			board_area.queue_redraw()
		return
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or cell < 0:
		return
	var here = board_at.get(cell)
	if here != null:
		post_sel = here["id"]
		post_armed = true
		post_on_board = true
	elif post_armed and _job_by_id(post_sel) == null and post_job_rows.has(post_sel):
		if main.place_job(post_sel, _board_pull(cell, main.job_size(post_job_rows[post_sel]["o"]))):
			_drop_post() # put down: done, as on the 매대
	elif post_armed and _job_by_id(post_sel) != null:
		main.move_job(post_sel, _board_pull(cell, main.job_size(_job_by_id(post_sel))))
		_drop_post() # moved, or a tap elsewhere: nothing stays picked (as on the 매대)
	board_hover = {}
	refresh()


func _header(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", Color(1.0, 0.85, 0.5))
	return l


func _dim(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	return l


const RANK_COLORS := [Color(0.6, 0.6, 0.6), Color(0.6, 0.78, 0.55), Color(0.5, 0.75, 0.9), Color(0.8, 0.55, 0.35),
	Color(0.8, 0.86, 0.92), Color(0.6, 0.65, 1.0), Color(1.0, 0.82, 0.25)] # F E D C B A S


# A member rank as a small framed badge: art/ui/rank_frame.png tinted with the rank's colour, or a bordered box.
func _rank_badge(rank: int) -> Label:
	var l := Label.new()
	var t := _ui("rank_frame")
	var sb: StyleBox
	if t:
		var tb := StyleBoxTexture.new()
		tb.texture = t
		tb.set_texture_margin_all(3)
		tb.content_margin_left = 4
		tb.content_margin_right = 4
		sb = tb
	else:
		var fb := StyleBoxFlat.new()
		fb.set_border_width_all(1)
		fb.border_color = Color(0.1, 0.06, 0.03)
		fb.set_corner_radius_all(2)
		fb.content_margin_left = 4
		fb.content_margin_right = 4
		fb.shadow_color = Color(0, 0, 0, 0.5)
		fb.shadow_size = 1
		fb.shadow_offset = Vector2(1, 1)
		sb = fb
	l.add_theme_stylebox_override("normal", sb)
	l.add_theme_color_override("font_color", Color(0.12, 0.08, 0.04))
	l.add_theme_font_size_override("font_size", 11)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_set_badge(l, rank)
	return l


# art/ui/region_<key>.png, or a little square in the region's colour until it exists.
func _region_tex(k: String) -> Texture2D:
	var t := _ui("region_" + k)
	if t:
		return t
	if not icons.has("region:" + k):
		var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.1, 0.06, 0.03))
		img.fill_rect(Rect2i(1, 1, 6, 6), Color.GRAY)
		icons["region:" + k] = ImageTexture.create_from_image(img)
	return icons["region:" + k]


# Special rewards as material icons with counts (names on hover).
func _special_row(parent: Control, o: Dictionary) -> void:
	var sp: Dictionary = o.get("special", {})
	for k in sp:
		_cell_under(parent, _icon(k), Color(0.55, 0.42, 0.28), "특별 보상: %s ×%d" % [S.MATERIALS[k]["name"], sp[k]]).text = "×%d" % sp[k]


func _rebuild_jobs() -> void:
	jobs_seen = main.jobs_version


func _refresh_posts() -> void:
	var pages: int = main.board_pages() # [게시1][게시2] …: one button per open board, like the 진열 shelf buttons
	board_page = clampi(board_page, 0, pages - 1)
	var rbar: HFlowContainer = post_pane["bar"]
	if pages != board_pages_seen:
		board_pages_seen = pages
		for ch in rbar.get_children():
			ch.queue_free()
		for i in pages:
			var rb := _sub_button("토벌 %d" % (i + 1))
			rb.set_meta("page", i)
			rb.pressed.connect(func(): board_page = i; board_hover = {})
			rbar.add_child(rb)
	for rb in rbar.get_children():
		rb.button_pressed = rb.get_meta("page", -1) == board_page
	var listed: Array = main.waiting_jobs() + main.jobs # [게시] on: waiting for a place, or on a board already
	listed.sort_custom(func(a, b): return a["id"] < b["id"]) # placing one doesn't move it
	var ids := ",".join(listed.map(func(o): return "%d%s" % [o["id"], o.get("state", "").left(1)]))
	if ids != post_offers_seen:
		post_offers_seen = ids
		for ch in post_pane["olist"].get_children():
			ch.queue_free()
		post_job_rows.clear()
		for o in listed:
			var oid: int = o["id"]
			var oo: Dictionary = o
			var b := _card_button(post_pane["olist"], func(c): _draw_offer_card(c, oo), func():
				post_armed = true
				post_sel = oid
				post_on_board = false)
			post_job_rows[oid] = {"o": o, "b": b}
	if _job_by_id(post_sel) == null and not post_job_rows.has(post_sel):
		post_sel = -1
	post_pane["trash"].visible = post_on_board and _job_by_id(post_sel) != null
	for oid in post_job_rows:
		var up: bool = post_job_rows[oid]["o"].has("state") # on a board: shown as the shelf shows a displayed good
		post_job_rows[oid]["b"].disabled = up
		post_job_rows[oid]["b"].modulate.a = 0.5 if up else 1.0
		post_job_rows[oid]["b"].set_pressed_no_signal(oid == post_sel)
		post_job_rows[oid]["b"].queue_redraw()
	board_at.clear()
	for bj in main.jobs:
		if int(bj.get("slot", -1)) < 0:
			continue
		var sh: Vector2i = main.job_size(bj)
		for dy in sh.y:
			for dx in sh.x:
				board_at[int(bj["slot"]) + dx + dy * S.BOARD_COLS] = bj
	board_area.queue_redraw()


# A ui picture blown up 2x with hard pixels, for nine-slice boxes (their margins don't scale).
func _ui2x(key: String) -> Texture2D:
	var k := "ui2x:" + key
	if not icons.has(k):
		var t := _ui(key)
		var img: Image = t.get_image() if t else null
		if img:
			img.decompress()
			img.resize(img.get_width() * 2, img.get_height() * 2, Image.INTERPOLATE_NEAREST)
		icons[k] = ImageTexture.create_from_image(img) if img else null
	return icons[k]


# The picked request's choices: bounty, supplies, post or turn down. A posted job shows the same card and
# every tap changes it at once (main.edit_job); it only has 내리기 at the bottom.
func _offer_side(parent: Control, o: Dictionary) -> void:
	var id: int = o["id"]
	var posted: bool = o.has("state")
	var presets: Array = S.bounty_presets(o["reward"])
	var cur := int(o.get("bounty_pref", o.get("bounty", presets[1]))) # what is set on the hunt, posted or not
	var near := 0
	for i in 3:
		if absi(presets[i] - cur) < absi(presets[near] - cur):
			near = i
	offer_pick[id] = near
	offer_supply[id] = o.get("supply_pref", "")
	offer_stamina[id] = o.get("stamina_pref", "")
	var apply := func():
		main.edit_job(id, presets[offer_pick.get(id, 1)], offer_supply.get(id, ""), true, offer_stamina.get(id, ""))
	var box := _card(parent)
	box.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 2) # a hunt and a trade share this card: nothing may move between them
	var bare := StyleBoxEmpty.new() # no border of its own: the head sits where the other info panes' heads do
	bare.set_content_margin_all(1)
	bare.content_margin_bottom = 6
	box.get_parent().add_theme_stylebox_override("panel", bare)
	var region: String = main.job_region(o)
	var head := HBoxContainer.new() # the hunt's face in the basic icon cell, its name beside it, as the other info panes
	head.add_theme_constant_override("separation", 6)
	var face := _frame_cell(head, _mon_tex(o["monster"]), S.RARITY_COLORS[TIER_EDGE[_orank(o)]], "%s급 이상만 맡아요" % S.MERC_RANKS[_orank(o)])
	face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var trade: bool = S.is_trade(o)
	var named := VBoxContainer.new()
	named.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	named.add_theme_constant_override("separation", 0)
	named.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var title := _header(S.job_title(o))
	title.add_theme_font_size_override("font_size", 14)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	var titled := HBoxContainer.new() # the hunt's name, and at the right end how long it takes
	titled.add_child(title)
	var span := _chip(titled, "clock", "소요 시간: 다녀오기까지 (스테미너 물약이 줄여요)", 46) # fixed widths: the digits must not move things
	named.add_child(titled)
	var stats := HBoxContainer.new() # 수락률 | 생존, the name's second line, where the other panes have their price
	stats.add_theme_constant_override("separation", 8)
	named.add_child(stats)
	var sat := _stat_cell(stats, "수락률", "emote_happy", "수락률: 이 현상금에 길드원이 맡을 확률")
	sat.custom_minimum_size.x = 30 # "100%", so 생존 stays put
	var surv: Label = null
	if not trade:
		var cut := VSeparator.new()
		cut.modulate = Color(1, 1, 1, 0.4)
		stats.add_child(cut)
		surv = _stat_cell(stats, "생존", "hp", "생존률: 살아 돌아오면 성공 (길드원 평균, 전투력·체력·물약이 올려요)")
	head.add_child(named)
	box.add_child(head)
	var items := HFlowContainer.new() # the goods, in the basic icon cells
	items.add_theme_constant_override("h_separation", 4)
	var brown := Color(0.55, 0.42, 0.28)
	var give := {} # a trade: good sent -> "have/need"
	var gets := {} # a trade: what comes back -> its number
	if trade:
		for k in S.TRADES[o["monster"]]["get"]:
			gets[k] = _need_chip(items, k, "받음: %s" % _got_name(k))
	var haul := {} # material -> the number under its cell, at the picked bounty
	for m in [] if trade else S.MONSTERS[o["monster"]].get("loot", S.REGIONS[region]["loot"]): # a seasonal monster brings its own material
		haul[m] = _cell_under(items, _icon(m), brown, "전리품: %s" % S.MATERIALS[m]["name"])
	var sp: Dictionary = o.get("special", {})
	for m in sp:
		_cell_under(items, _icon(m), Color(1.0, 0.6, 0.3), "특별 보상: %s ×%d" % [S.MATERIALS[m]["name"], sp[m]]).text = "×%d" % sp[m]
	var honor := _cell_under(items, _ui("star"), brown, "명예: 성공하면 쌓여요") # a reward like the rest
	honor.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	if trade: # received, a cut, then what is sent
		var cut := VSeparator.new()
		cut.modulate = Color(1, 1, 1, 0.4)
		items.add_child(cut)
		for k in S.TRADES[o["monster"]]["give"]:
			give[k] = _need_chip(items, k, "보냄: %s" % _got_name(k))
	_part_line(box)
	box.add_child(items) # the cells: 전리품·명예, or what a trade gets and sends
	var fill := Control.new() # info on top, the touch rows at the bottom
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(fill)
	var lower := HBoxContainer.new() # one row: 현상금 at the left end, the potions at the right end
	lower.add_theme_constant_override("separation", 2)
	var bcells := HBoxContainer.new()
	bcells.add_theme_constant_override("separation", 4)
	lower.add_child(bcells)
	var tiers_btn := [] # the bounty at the left end of the row, one cell per tier with its sum under it
	var tiers_num := []
	for t in 3:
		var tcol := VBoxContainer.new()
		tcol.add_theme_constant_override("separation", 0)
		tcol.size_flags_vertical = Control.SIZE_SHRINK_END
		var tier := _cell_button(Color(0.55, 0.42, 0.28))
		tier.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		tier.icon = _ui("bounty_%d" % (t + 1)) # one coin, a pile, a sack: 16 px at 2×
		tier.pressed.connect(func():
			offer_pick[id] = t
			apply.call())
		tcol.add_child(tier)
		var sum := HBoxContainer.new() # where the potion cells have their count
		sum.alignment = BoxContainer.ALIGNMENT_CENTER
		sum.add_theme_constant_override("separation", 1)
		sum.mouse_filter = Control.MOUSE_FILTER_PASS
		sum.tooltip_text = "현상금\n의뢰 수락 시 골드가 차감됩니다."
		var coin := _pic(_ui("gold"))
		coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		coin.custom_minimum_size = Vector2(10, 10)
		coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sum.add_child(coin)
		var cnum := Label.new()
		cnum.add_theme_font_size_override("font_size", 10)
		sum.add_child(cnum)
		tcol.add_child(sum)
		bcells.add_child(tcol)
		tiers_btn.append(tier)
		tiers_num.append(cnum)
	var room := Control.new()
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lower.add_child(room)
	var mid := VSeparator.new()
	mid.add_theme_constant_override("separation", 6)
	mid.modulate = Color(1, 1, 1, 0.4)
	lower.add_child(mid)
	var potrow := HBoxContainer.new() # [< 빨강 >] | [< 스테미너 >]: any number of tiers fits
	var red: Array = S.POTION_TIERS.duplicate() # 체력 1·2·3, then this job's own region 엘릭서 only (2026-12-12 사용자)
	if S.hazard_item(o) != "":
		red.append(S.hazard_item(o))
	potrow.add_theme_constant_override("separation", 3)
	var pots := []
	var kinds := [[red, offer_supply, true, "체력"], [S.STAMINA_TIERS, offer_stamina, false, "스테미너"]]
	for kind in kinds:
		var ghost: bool = trade and kind[2] # nobody dies on a trade: the red one only keeps its room
		var tiers: Array = [""] + kind[0] # the empty cell first: what is shown is what goes
		var picks: Dictionary = kind[1]
		if potrow.get_child_count() > 0:
			var gsep := VSeparator.new()
			gsep.add_theme_constant_override("separation", 6)
			gsep.modulate = Color(1, 1, 1, 0.0 if trade else 0.4)
			potrow.add_child(gsep)
		var memo := "%d:%s" % [id, kind[3]]
		var need: int = S.supply_count(o) if kind[2] else 1
		var arrows := []
		for step in [-1, 1]: # as the < > of the left switch, small; a sent potion changes with them
			var ab := Button.new()
			ab.focus_mode = Control.FOCUS_NONE
			ab.text = "<" if step < 0 else ">"
			ab.custom_minimum_size = Vector2(12, 36)
			for st in ["normal", "hover", "pressed", "disabled"]: # the theme's look, without its side padding
				var asb: StyleBox = get_theme_stylebox(st, "Button").duplicate()
				asb.content_margin_left = 1
				asb.content_margin_right = 1
				ab.add_theme_stylebox_override(st, asb)
			ab.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			ab.add_theme_font_size_override("font_size", 11)
			ab.pressed.connect(func():
				var next: int = clampi(_pot_tier(memo, tiers, picks.get(id, "")) + step, 0, tiers.size() - 1)
				var tk: String = tiers[next]
				pot_tiers[memo] = next
				picks[id] = tk if tk == "" or _tier_held(o, tk) >= need else "" # too few: shown faint, not sent
				apply.call()
				refresh())
			arrows.append([ab, step])
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 0)
		var num := Label.new()
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		num.add_theme_font_size_override("font_size", 10)
		var cell := _frame_cell(col, null, Color(0.55, 0.42, 0.28))
		cell.mouse_filter = Control.MOUSE_FILTER_PASS
		col.add_child(num)
		potrow.add_child(arrows[0][0])
		potrow.add_child(col)
		potrow.add_child(arrows[1][0])
		if ghost:
			for n in [arrows[0][0], col, arrows[1][0]]:
				n.modulate.a = 0.0
			for ar in arrows:
				ar[0].disabled = true
			cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
			num.text = " "
		else:
			pots.append({"cell": cell, "num": num, "arrows": arrows, "tiers": tiers, "picks": picks, "potion": kind[2], "memo": memo})
	potrow.size_flags_vertical = Control.SIZE_SHRINK_END # cells and the number line level with the 현상금 ones
	lower.add_child(potrow)
	box.add_child(lower)
	var auto := _auto_toggle(box, "자동 게시", func(on): main.set_job_auto(id, on))
	auto.tooltip_text = "켜면 현상금 화면에서 게시판에 붙일 수 있어요"
	auto.set_pressed_no_signal(main.job_auto(id))
	side = {"id": id, "o": o, "sat": sat, "honor": honor, "pots": pots, "n": S.supply_count(o), "cost": tiers_btn, "cnum": tiers_num, "surv": surv, "span": span, "haul": haul, "give": give, "gets": gets}


var pot_tiers := {} # "<hunt id>:<kind>" -> the step shown (0 = the empty cell); only a too-few one differs from what is sent


# The step a potion cell shows: the one sent, else the one looked at last.
func _pot_tier(memo: String, tiers: Array, cur: String) -> int:
	if cur != "":
		pot_tiers[memo] = maxi(0, tiers.find(cur))
	return pot_tiers.get(memo, 0)


const NONE_LEFT := Color(0.45, 0.45, 0.45, 0.45) # a potion cell with none in the warehouse


# A 36 px pick cell of the hunt card (현상금 coins, potions): a dark square, gold edge while picked.
func _tier_held(o: Dictionary, sp: String) -> int: # in the warehouse, plus what a posted hunt already carries
	var held: int = main.backroom.get(sp, 0)
	if o.has("state"):
		held += int(o.get("supply_n", 0)) if o.get("supply", "") == sp else 1 if o.get("stamina", "") == sp else 0
	return held


func _cell_style(b: Button, edge: Color) -> void:
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var cs := StyleBoxFlat.new()
		cs.bg_color = Color(0.4, 0.3, 0.12) if st.contains("pressed") else RARITY_FILL
		cs.border_color = Color(1.0, 0.85, 0.3) if st.contains("pressed") else edge
		cs.set_border_width_all(3 if st.contains("pressed") else 2)
		cs.set_corner_radius_all(2)
		cs.set_content_margin_all(2)
		b.add_theme_stylebox_override(st, cs)


func _cell_button(edge: Color) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.custom_minimum_size = Vector2(36, 36)
	b.expand_icon = true
	_cell_style(b, edge)
	return b


# One compartment of a number block: its name small on top, icon + value under it. Returns the value label.
# One "icon caption number" line. Returns the number's label.
func _stat_cell(parent: Control, caption: String, icon: String, tip: String) -> Label:
	var l := _chip(parent, icon, tip)
	var c := Label.new()
	c.text = caption + " "
	l.get_parent().add_child(c)
	l.get_parent().move_child(c, 1)
	return l


# A reward cell: a dark square with the icon, a small number in its corner, the meaning on hover. Returns the number.
func _reward_slot(parent: Control, tex: Texture2D, num: String, tip: String, special := false, money := false) -> Label:
	var cell := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.07, 0.06)
	sb.border_color = Color(1.0, 0.6, 0.3) if special else Color(0.45, 0.34, 0.24)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	cell.add_theme_stylebox_override("panel", sb)
	cell.custom_minimum_size = Vector2(52 if money else 32, 32) # money: a wider cell, the coin left and the sum right
	cell.tooltip_text = tip
	var pic := _pic(tex, 1 if money else 2 if tex != null and tex.get_width() <= 12 else 1)
	pic.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if money else Control.SIZE_SHRINK_CENTER
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cell.add_child(_ignore(pic))
	var l := Label.new()
	l.text = num
	l.add_theme_font_size_override("font_size", 12 if money else 9)
	if money:
		l.add_theme_color_override("font_color", GOLD_COL)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 3)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER if money else VERTICAL_ALIGNMENT_BOTTOM
	cell.add_child(_ignore(l))
	parent.add_child(cell)
	return l


# The minimum rank picked for a request: never under what its region asks for.
func _orank(o: Dictionary) -> int: # the tier is fixed: it is the difficulty
	return main.job_min_rank(o)


# art/ui/skull.png, or a little drawn skull until that file exists.
func _skull_tex() -> Texture2D:
	var t := _ui("skull")
	if t:
		return t
	if not icons.has("skull:drawn"):
		var rows := ["..XXXX..", ".XXXXXX.", "XXXXXXXX", "X..XX..X", "X..XX..X", "XXX..XXX", ".XXXXXX.", ".X.X.X.."]
		var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
		for y in 8:
			for x in 8:
				if rows[y][x] == "X":
					img.set_pixel(x, y, Color(0.3, 0.18, 0.1))
		icons["skull:drawn"] = ImageTexture.create_from_image(img)
	return icons["skull:drawn"]


func _refresh_jobs() -> void:
	if main.jobs_version != jobs_seen:
		_rebuild_jobs()
	_refresh_posts()
	_refresh_map_offers()
	if not side.is_empty():
		var id: int = side["id"]
		var o: Dictionary = side["o"]
		var reward: int = o["reward"]
		var at: int = offer_pick.get(id, 1)
		var bounty: int = S.bounty_presets(reward)[at]
		var take: float = S.take_chance(S.job_appeal(reward, bounty))
		for t in 3: # the picked cell bright, the others faint like an unpicked potion
			var sum: int = S.bounty_presets(reward)[t]
			var tier: Button = side["cost"][t]
			tier.set_pressed_no_signal(t == at)
			tier.modulate = Color.WHITE if t == at else Color(1, 1, 1, 0.4)
			tier.tooltip_text = "현상금 %dG\n의뢰 수락 시 골드가 차감됩니다." % sum
			side["cnum"][t].text = "-%d" % sum
			side["cnum"][t].add_theme_color_override("font_color", Color(1.0, 0.42, 0.36)) # paid out: red, picked or not
		side["sat"].text = "%d%%" % int(round(take * 100))
		side["sat"].add_theme_color_override("font_color", Color(0.6, 0.95, 0.6) if take >= 0.595 else Color(0.9, 0.9, 0.9) if take >= 0.395 else Color(1.0, 0.45, 0.4))
		var preview := o.duplicate() # as it would be with the picked bounty, potion and kit
		preview["bounty"] = bounty
		preview["stamina"] = offer_stamina.get(id, "")
		for pt in side["pots"]: # one cell per kind, stepped with < >: the potion shown is the one sent; faint = too few
			var tiers: Array = pt["tiers"]
			var at_tier := _pot_tier(pt["memo"], tiers, pt["picks"].get(id, ""))
			var tk: String = tiers[at_tier]
			_switch_ends(pt["arrows"], at_tier, tiers.size())
			for ar in pt["arrows"]: # unlike the left switch's head, an end arrow stays, faint like a disabled one
				ar[0].modulate.a = 0.35 if ar[0].disabled else 1.0
			var cell: PanelContainer = pt["cell"]
			var tex: Texture2D = _icon(tk if tk != "" else tiers[1]) # empty: a shade of the first bottle of its kind
			var pic: TextureRect = cell.get_child(0).get_child(0)
			pic.texture = tex
			pic.self_modulate = Color.WHITE if tk != "" else Color(0.35, 0.3, 0.27)
			pic.custom_minimum_size = tex.get_size() * maxi(1, floori(32.0 / maxf(tex.get_width(), tex.get_height()))) if tex else Vector2.ZERO # as _frame_cell
			(cell.get_theme_stylebox("panel") as StyleBoxFlat).border_color = _item_edge(tk) if tk != "" else Color(0.55, 0.42, 0.28)
			var held := _tier_held(o, tk) if tk != "" else 0
			pt["num"].text = str(held) if tk != "" else " "
			cell.modulate = Color.WHITE if tk == "" else NONE_LEFT if held < (side["n"] if pt["potion"] else 1) else Color.WHITE
			if tk == "":
				cell.tooltip_text = "물약 없음"
				continue
			var effect := "소요 시간 -%d%%" % int(round(S.STAMINA[tk] * 100)) if not pt["potion"] else "생존률 +%d%%" % int(round(S.potion_survive(tk) * 100)) # the potion's own number, not the job's
			var region = S.HAZARD.find_key(tk)
			if region != null: # an 엘릭서: which danger it answers
				effect += "\n%s %s 대비" % [S.REGIONS[region]["name"], S.HAZARD_NAMES[region]]
			cell.tooltip_text = "%s\n%s" % [S.PRODUCTS[tk]["name"], effect]
		side["span"].text = "%d시간" % S.game_hours(S.job_time(preview))
		side["honor"].text = "%d" % main.job_honor(preview)
		if S.is_trade(o):
			for k in side["give"]:
				_set_need(side["give"][k], main.have_unit(k), int(S.TRADES[o["monster"]]["give"][k]))
			var got: Dictionary = S.trade_get(preview)
			for k in side["gets"]:
				side["gets"][k].text = "%d" % got[k]
			return
		var haul: Dictionary = main.loot_mat_range(preview)
		for m in side["haul"]:
			var span: Vector2i = haul[m]
			side["haul"][m].text = "%d" % span.x if span.x == span.y else "%d~%d" % [span.x, span.y]
		preview["guard"] = offer_supply.get(id, "") == S.hazard_item(o)
		var live: float = main.job_survival_avg(preview, offer_supply.get(id, ""))
		side["surv"].text = "%d%%" % int(round(live * 100))
		side["surv"].add_theme_color_override("font_color", Color(0.6, 0.95, 0.6) if live >= 0.9 else Color(0.9, 0.9, 0.9) if live >= 0.75 else Color(1.0, 0.45, 0.4))


# ---------- 용병: the guild's mercenary roster ----------

var merc_box: VBoxContainer
var merc_seen := ""          # merc ids the list was built for
var merc_rows := {}          # merc id -> inventory slot
var fallen_sel := -1         # 추모 card picked
var merc_page := 0           # 길드원 sub-tab: 0 명단, 1 추모
var fallen_seen := -1
var merc_sel := -1           # member shown on the right
var merc_pane := {}          # the inventory split's parts
const MERC_STATES := {"idle": "대기", "visit": "방문 중", "job": "의뢰 중"}


func _merc_tab() -> Control:
	merc_box = VBoxContainer.new()
	merc_box.name = "길드원"
	var inv := _std_tab(merc_box) # the 진열 frame: info card left, card bag right with 명단 | 추모 on top
	merc_pane = inv
	for i in 2:
		var mb := _sub_button(["명단", "부활"][i])
		mb.set_meta("page", i)
		mb.pressed.connect(func(): merc_page = i)
		inv["bar"].add_child(mb)
	var gap := Control.new() # the chips sit at the bar's right end
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inv["bar"].add_child(gap)
	inv["count"] = _chip(inv["bar"], "member", "모은 길드원 / 전체")
	inv["count"].get_parent().size_flags_vertical = Control.SIZE_SHRINK_CENTER
	inv["price"].get_parent().visible = false
	inv["badge"] = _rank_badge(0) # never shown: the rank is the frame's colour (kept in the tree so it is freed)
	inv["badge"].visible = false
	inv["title"].add_child(inv["badge"])
	var state := Label.new() # never shown: the card on the right carries the state
	state.visible = false
	inv["sub"].add_child(state)
	inv["state"] = state
	var mbody := VBoxContainer.new() # a member's numbers (명단, and the fallen who left a record)
	mbody.add_theme_constant_override("separation", 3)
	inv["body"].add_child(mbody)
	inv["mbody"] = mbody
	inv["stat"] = {}
	for sd in STAT_LINES: # "icon name number" (green when gear changed it), as the lines below
		inv["stat"][sd[0]] = _stat_cell(mbody, sd[1], sd[0], "")
	var xbar := Control.new() # experience under the name: a green-gold bar, "2/4" (or MAX) inside
	xbar.custom_minimum_size = Vector2(0, 11)
	xbar.mouse_filter = Control.MOUSE_FILTER_PASS
	xbar.tooltip_text = "경험치"
	xbar.set_meta("v", 0.0)
	xbar.set_meta("t", "")
	xbar.draw.connect(func():
		var w := xbar.size.x
		xbar.draw_rect(Rect2(0, 0, w, 11), Color(0, 0, 0, 0.5))
		xbar.draw_rect(Rect2(1, 1, (w - 2) * float(xbar.get_meta("v")), 9), Color(0.62, 0.85, 0.3))
		var font := get_theme_default_font()
		var t: String = xbar.get_meta("t")
		var tw := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
		xbar.draw_string_outline(font, Vector2((w - tw) / 2.0, 9), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, 2, Color(0, 0, 0, 0.8))
		xbar.draw_string(font, Vector2((w - tw) / 2.0, 9), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color.WHITE))
	inv["sub"].add_child(xbar)
	inv["xbar"] = xbar
	inv["trust"] = _chip(mbody, "trust", "신뢰: 첫 등급업이나 의뢰 3회 성공 시 정체 공개")
	var gbox := VBoxContainer.new() # the gear part: not on the 부활 page, the dead lose it
	gbox.add_theme_constant_override("separation", 3)
	mbody.add_child(gbox)
	inv["gbox"] = gbox
	_part_line(gbox)
	var kit := HBoxContainer.new() # 머리·몸·무기 cells, each with its jobs left under it
	kit.add_theme_constant_override("separation", 4)
	inv["gear"] = {}
	for part in S.GEAR_PARTS:
		var gs := PanelContainer.new()
		gs.custom_minimum_size = Vector2(36, 36)
		gs.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		gs.mouse_filter = Control.MOUSE_FILTER_PASS
		var et := _ui("equip_slot")
		if et:
			var eb := StyleBoxTexture.new()
			eb.texture = et
			gs.add_theme_stylebox_override("panel", eb)
		else:
			gs.add_theme_stylebox_override("panel", _slot_box())
		var gc := CenterContainer.new()
		gc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var gp := _pic(null, 2)
		gc.add_child(gp)
		gs.add_child(gc)
		var gv := VBoxContainer.new()
		gv.add_theme_constant_override("separation", 0)
		var gu := Label.new()
		gu.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		gu.add_theme_font_size_override("font_size", 10)
		gv.add_child(gs)
		gv.add_child(gu)
		kit.add_child(gv)
		inv["gear"][part] = {"slot": gs, "pic": gp, "uses": gu, "empty": gs.get_theme_stylebox("panel")}
	gbox.add_child(kit)
	_part_line(mbody)
	inv["wins"] = _chip(mbody, "ok") # one record a line, as the 요리 pane's sales
	inv["refused"] = _chip(mbody, "emote_sad", "자신이 없거나 현상금이 마음에 안 들어 안 맡은 횟수")
	inv["fails"] = _chip(mbody, "fail", "쓰러진 횟수 (부활해도 남아요)")
	inv["spent"] = _chip(mbody, "gold")
	var lost := HBoxContainer.new() # 추모: the monster it fell to
	lost.add_theme_constant_override("separation", 4)
	var mp := _pic(null)
	mp.custom_minimum_size = Vector2(24, 24)
	mp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lost.add_child(mp)
	var ld := Label.new()
	lost.add_child(ld)
	inv["body"].add_child(lost)
	inv["lost"] = lost
	inv["lost_pic"] = mp
	inv["lost_day"] = ld
	var back := HBoxContainer.new() # 추모: time to the free 부활 → the rank they return at
	back.alignment = BoxContainer.ALIGNMENT_CENTER
	back.add_theme_constant_override("separation", 4)
	back.mouse_filter = Control.MOUSE_FILTER_PASS
	back.tooltip_text = "이 시간이 지나면 저절로 부활해요. 돌아오는 등급은 오른쪽"
	var clk := _pic(_ui("clock"))
	clk.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	back.add_child(clk)
	var left := Label.new()
	back.add_child(left)
	var rank_back := _rank_badge(0)
	back.add_child(rank_back)
	inv["foot"].add_child(back)
	inv["back"] = back
	inv["back_left"] = left
	inv["back_rank"] = rank_back
	var act := _foot_button(inv["foot"], "") # 부활 + coin N: the word and the sum drawn inside
	act.custom_minimum_size = Vector2(40, 26)
	var ain := HBoxContainer.new()
	ain.alignment = BoxContainer.ALIGNMENT_CENTER
	ain.add_theme_constant_override("separation", 3)
	ain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var aw := Label.new()
	ain.add_child(aw)
	var acost := _chip(ain, "gold")
	acost.get_parent().mouse_filter = Control.MOUSE_FILTER_IGNORE
	aw.text = "부활"
	aw.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
	act.add_child(ain)
	act.pressed.connect(func():
		if merc_page == 1 and main.revive(fallen_sel):
			fallen_seen = -1)
	inv["act"] = act
	inv["act_cost"] = acost
	return merc_box


# A card for each list: face in a tier frame (silhouette while unknown), name, and a second line.
func _draw_person_card(b: Button, tex: Texture2D, rank: int, known: bool, title: String, segs: Array, faded := false) -> void:
	var ring := StyleBoxFlat.new()
	ring.bg_color = RARITY_FILL
	ring.border_color = S.RARITY_COLORS[TIER_EDGE[clampi(rank, 0, TIER_EDGE.size() - 1)]]
	ring.set_border_width_all(2)
	ring.set_corner_radius_all(3)
	b.draw_style_box(ring, Rect2(3, 3, 34, b.size.y - 6))
	if tex:
		var ts: Vector2 = tex.get_size()
		var sc := maxi(1, floori(30.0 / maxf(ts.x, ts.y)))
		var tint := Color(0, 0, 0, 0.85) if not known else (Color(0.55, 0.55, 0.6, 0.7) if faded else Color.WHITE)
		b.draw_texture_rect(tex, Rect2(Vector2((40.0 - ts.x * sc) / 2.0, (42.0 - ts.y * sc) / 2.0).round(), ts * sc), false, tint)
	var font := get_theme_default_font()
	b.draw_string(font, Vector2(40, 16), title, HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 64, 12, Color(0.75, 0.75, 0.75) if faded else Color.WHITE)
	_draw_segs(b, Vector2(40, 33), segs)


func _merc_state(m: Dictionary) -> Array: # [text, colour, short mark for the slot ("" = none)]
	if m["state"] == "rest":
		return ["휴식 %d시간" % S.game_hours(m["rest_t"]), Color(1.0, 0.45, 0.4), "휴식"]
	if m["state"] == "job":
		return ["의뢰 중", Color(1.0, 0.85, 0.5), "의뢰"]
	return [MERC_STATES.get(m["state"], m["state"]), Color(0.6, 0.9, 0.6) if m["state"] == "idle" else Color(1.0, 0.85, 0.5), ""]


# The head of a 64x64 walk strip (art/<sprite>.png, first frame).
func _portrait(sprite: String) -> Texture2D:
	var k := "face:" + sprite
	if not icons.has(k):
		var path := "res://art/%s.png" % sprite
		var at: AtlasTexture = null
		if ResourceLoader.exists(path):
			at = AtlasTexture.new()
			at.atlas = load(path)
			at.region = Rect2(19, 16, 26, 26)
		icons[k] = at
	return icons[k]


func _refresh_mercs() -> void:
	var p := merc_pane
	var grid: GridContainer = p["grid"]
	for mb in p["bar"].get_children():
		if mb is Button:
			mb.set_pressed_no_signal(mb.get_meta("page", 0) == merc_page)
	p["count"].text = "%d / %d" % [main.mercs.size(), main.member_cap()]
	p["count"].get_parent().visible = merc_page == 0
	# rebuild the cards when the page or its list changes
	var key := "%d|" % merc_page
	if merc_page == 0:
		key += ",".join(main.mercs.map(func(m): return "%d:%d:%s" % [m["id"], m["rank"], str(m.get("revealed", true))]))
	else:
		key += str(main.fallen.size()) + "|" + str(fallen_seen)
	if key != merc_seen:
		merc_seen = key
		fallen_seen = main.fallen.size()
		for ch in grid.get_children():
			ch.queue_free()
		merc_rows.clear()
		if merc_page == 0:
			for m in main.mercs:
				var mid: int = m["id"]
				var mm: Dictionary = m
				merc_rows[mid] = _card_button(grid, func(b): _draw_person_card(b, _portrait(mm["sprite"]), mm["rank"], mm.get("revealed", true),
					main.merc_label(mm) if mm.get("revealed", true) else "???", [["", _merc_state(mm)[0], _merc_state(mm)[1]]]), func(): merc_sel = mid)
		else:
			for i in main.fallen.size():
				var f: Dictionary = main.fallen[i]
				var fi: int = i
				merc_rows[i] = _card_button(grid, func(b):
					_draw_person_card(b, _portrait(f["sprite"]), int(f["rank"]), f.get("revealed", true),
						f["name"], [["", "%d일차" % int(f["day"]), Color(0.7, 0.7, 0.7)]], true)
					if f.has("merc"): # time to the free 부활, where the state sits
						var t := "%d시간" % S.game_hours(f.get("t", 0.0))
						var x: float = b.size.x - 6 - get_theme_default_font().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
						b.draw_texture(_ui("clock"), Vector2(x - 14, 23))
						b.draw_string(get_theme_default_font(), Vector2(x, 33), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.85, 0.85, 0.85)), func(): fallen_sel = fi)
	# the pick: kept if still there, else the first card
	var sel: int = merc_sel if merc_page == 0 else fallen_sel
	if not merc_rows.has(sel):
		sel = merc_rows.keys()[0] if not merc_rows.is_empty() else -1
		if merc_page == 0: merc_sel = sel
		else: fallen_sel = sel
	for id in merc_rows:
		merc_rows[id].set_pressed_no_signal(id == sel)
		merc_rows[id].queue_redraw()
	var info_v: Control = p["info"].get_child(0)
	info_v.visible = sel >= 0 # an empty list leaves the card blank
	if sel < 0:
		return
	var act: Button = p["act"]
	var off := true
	p["xbar"].visible = false # _fill_merc shows it for a member
	if merc_page == 0:
		var m: Dictionary = main.mercs.filter(func(x): return x["id"] == sel)[0]
		_fill_merc(m, m.get("revealed", true))
		p["gbox"].visible = true
		var st := _merc_state(m)
		p["state"].text = st[0]
		p["state"].add_theme_color_override("font_color", st[1])
		p["lost"].visible = false
		p["back"].visible = false
		act.visible = false
	else:
		var f: Dictionary = main.fallen[sel]
		var known: bool = f.get("revealed", true)
		if f.has("merc"):
			_fill_merc(f["merc"], known)
			p["gbox"].visible = false
		else:
			_pane_head(p, _portrait(f["sprite"]), f["name"], "", false, S.RARITY_COLORS[TIER_EDGE[clampi(int(f["rank"]), 0, TIER_EDGE.size() - 1)]])
			p["mbody"].visible = false
		p["name"].text = f["name"]
		p["pic"].modulate = Color(0.55, 0.55, 0.6, 0.7) if known else Color(0, 0, 0, 0.85)
		_set_badge(p["badge"], int(f["rank"]))
		p["state"].text = "전사"
		p["state"].add_theme_color_override("font_color", Color(0.75, 0.7, 0.7))
		p["lost"].visible = true
		p["lost_pic"].texture = _mon_tex(f["monster"])
		p["lost_day"].text = "%d일차" % int(f["day"])
		act.visible = f.has("merc")
		p["back"].visible = f.has("merc")
		if f.has("merc"):
			p["back_left"].text = "%d시간" % S.game_hours(f.get("t", 0.0))
			_set_badge(p["back_rank"], S.join_rank(f["sprite"]))
			var c: int = S.revive_cost(f)
			off = main.spare() < c
			p["act_cost"].text = "%d" % c
			p["act_cost"].add_theme_color_override("font_color", Color(1.0, 0.45, 0.4) if off else GOLD_COL)
			act.tooltip_text = "골드가 모자라요" if off else ""
	act.modulate = Color(1, 1, 1, 0.45) if off else Color.WHITE
	if act.disabled != off:
		act.disabled = off


func _fill_merc(m: Dictionary, known: bool) -> void:
	var p := merc_pane
	_pane_head(p, _portrait(m["sprite"]), main.merc_label(m), "", not known, S.RARITY_COLORS[TIER_EDGE[clampi(int(m["rank"]), 0, TIER_EDGE.size() - 1)]])
	_set_badge(p["badge"], m["rank"])
	p["mbody"].visible = true
	var eff: Vector2i = S.merc_eff(m) # with the gear on
	var vals := {"hp": [eff.x, int(m["hp"])], "atk": [eff.y, int(m["atk"])]}
	for sk in vals:
		var a: Array = vals[sk]
		var v: Label = p["stat"][sk]
		v.text = "%d" % a[0]
		if a[0] != a[1]: # gear changed it
			v.add_theme_color_override("font_color", Color(0.5, 0.9, 0.5))
		else:
			v.remove_theme_color_override("font_color")
	var top: bool = m["rank"] >= S.MERC_RANKS.size() - 1
	var need: int = S.merc_exp_need(m["rank"])
	p["xbar"].visible = true
	p["xbar"].set_meta("v", 1.0 if top else clampf(float(m["exp"]) / maxf(need, 1.0), 0.0, 1.0))
	p["xbar"].set_meta("t", "MAX" if top else "%d/%d" % [m["exp"], need])
	p["xbar"].queue_redraw()
	p["trust"].get_parent().visible = not known
	p["trust"].text = "신뢰 %d/3" % mini(m.get("wins", 0), 3)
	for part in S.GEAR_PARTS:
		var cell: Dictionary = p["gear"][part]
		var t: int = S.part_tier(m, part)
		var gk: String = S.part_key(part, t) if t > 0 else ""
		var gt := _icon(gk) if gk != "" else null
		cell["pic"].texture = gt
		cell["slot"].add_theme_stylebox_override("panel", _edge_box(_item_edge(gk)) if gk != "" else cell["empty"])
		if gt:
			cell["pic"].custom_minimum_size = gt.get_size() * maxi(1, floori(30.0 / maxf(gt.get_width(), gt.get_height())))
		var same := 0 # worn parts of this cell's region (an empty cell: of the region worn most)
		for other in (S.GEAR_PARTS if t == 0 else [part]):
			var region: int = S.part_tier(m, other)
			if region > 0:
				same = maxi(same, S.GEAR_PARTS.filter(func(x): return S.part_tier(m, x) == region).size())
		cell["uses"].text = "%d/%d" % [S.part_uses(m, part), S.SET_USES] if t > 0 else ""
		var plus: int = S.part_plus(m, part) # this piece's 대장간 reinforcement, beside its name
		cell["slot"].tooltip_text = "%s\n%s%s" % [S.PRODUCTS[gk]["name"] + ("  +%d" % plus if plus > 0 else "") if gk != "" else "%s 칸 (비어 있음)" % PART_NAMES[part], _gear_stat(gk) + "\n" if gk != "" else "", _set_line(same)]
	p["wins"].text = "의뢰 성공 %d" % m.get("wins", 0)
	p["refused"].text = "의뢰 거절 %d" % m.get("refused", 0)
	p["fails"].text = "의뢰 실패 %d" % m.get("fails", 0)
	p["spent"].text = "쓴 돈 %dG" % m.get("spent", 0)


# ---------- 요리: pub dishes made from monster materials ----------

var dish_box: VBoxContainer
var dish_rows := {}          # dish -> inventory slot
var dish_none: Label
var dish_sel := ""           # dish shown on the left ("" = none touched)
var dish_group := 0          # 요리 tab shows: 0 dishes, 1 drinks, 2 접시, 3 인형, 4 sets
var deco_rows := {}          # 데코 product -> its card
var deco_sel := ""           # 데코 shown on the left
var dish_set_rows := []      # the 세트 칸 cards (a pool of S-max; main.set_slots() of them show)
var set_sel := 0             # 세트 칸 shown on the left
var dish_hand := ""          # 세트: the dish, drink, 접시 or 인형 taken from its pane; a tap on a 세트 card puts it there
var dish_set_tmp := ["", "", "", ""] # the first empty 칸 while it is no set yet: [dish, drink, 접시, 인형]
var dish_pane := {}


func _dish_tab() -> Control:
	var box := VBoxContainer.new()
	box.name = "요리"
	dish_none = Label.new()
	dish_none.text = "호프를 열면 요리를 팔 수 있어요 (연구 탭 → 호프 개장)"
	box.add_child(dish_none)
	dish_box = VBoxContainer.new()
	dish_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(dish_box)
	var inv := _std_tab(dish_box)
	dish_pane = inv
	var groups: HFlowContainer = inv["bar"] # 요리 | 술: same workings, two shelves of the menu
	inv["groups"] = groups
	for i in 5:
		var gb := _sub_button(["요리", "술", "접시", "인형", "세트"][i])
		gb.pressed.connect(func():
			dish_group = i
			dish_sel = ""
			dish_hand = "")
		groups.add_child(gb)
	for key in S.DISHES:
		var k: String = key
		dish_rows[k] = _card_button(inv["grid"], func(b): _draw_dish_card(b, k), func(): dish_sel = k)
		dish_rows[k].set_meta("tip", S.DISHES[k]["name"])
	for key in S.PRODUCTS:
		var k: String = key
		if S.PRODUCTS[k].has("deco"):
			deco_rows[k] = _card_button(inv["grid"], func(b): _draw_deco_card(b, k), func(): deco_sel = k)
			deco_rows[k].set_meta("key", k)
	inv["appeal"] = _chip(inv["sub"], "emote_love", "매력도")
	inv["appeal"].add_theme_color_override("font_color", APPEAL_COL)
	var body: VBoxContainer = inv["body"]
	var ings := HFlowContainer.new() # main ingredient (fixed) | the slots | the garnish; built per dish in _refresh_dishes
	ings.add_theme_constant_override("h_separation", 6) # as the 제작 pane's material cells
	ings.add_theme_constant_override("v_separation", 3)
	body.add_child(ings)
	inv["ings"] = ings
	inv["ings_for"] = ""
	inv["cells"] = []
	var rest := VBoxContainer.new() # the sales
	rest.add_theme_constant_override("separation", 3)
	body.add_child(rest)
	inv["rest"] = rest
	inv["sold"] = _chip(rest, "box", "팔린 수")
	inv["gold"] = _chip(rest, "gold", "번 돈")
	_auto_foot(inv, "자동 요리", func(v):
		if dish_group == 4:
			main.set_set_on(_set_list()[set_sel], v)
		elif dish_group in [2, 3]:
			main.craft_settings[deco_sel]["auto"] = v
		else:
			main.set_dish_on(dish_sel, v), func(n):
		if dish_group == 4:
			main.set_set_prio(_set_list()[set_sel], n)
		elif dish_group in [2, 3]:
			main.set_craft_prio(deco_sel, n)
		else:
			main.set_dish_prio(dish_sel, n))
	var pub_badge := _fac_badge(func(): return "pub" if dish_group == 4 else "")
	pub_badge.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	groups.add_child(pub_badge)
	inv["to_set"] = _foot_button(inv["foot"], "세트") # under [자동 …]: take this one to the 세트 cards
	inv["to_set"].pressed.connect(func(): _to_set(deco_sel if dish_group in [2, 3] else dish_sel))
	inv["unset"] = _foot_button(inv["foot"], "세트 해제") # a 세트: under its [자동 조리]
	inv["unset"].pressed.connect(func(): _set_clear(set_sel))
	var plus := Label.new() # the 세트 pane's face while no 접시 is in
	plus.text = "+"
	plus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plus.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	plus.add_theme_color_override("font_color", Color(1, 1, 1, 0.45))
	plus.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	plus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inv["pic_frame"].add_child(plus)
	inv["plus"] = plus
	for i in 4: # as many as 세트 메뉴판 can ever open: [요리][술][접시][인형], put there from the other groups
		var card := _card_button(inv["grid"], _draw_set_card, func(): _set_card_tap(i))
		dish_set_rows.append(card)
	return box


const APPEAL_COL := Color(1.0, 0.6, 0.7)


# An ingredient cell, the same on every row of the 요리 pane: a dark cell with a rarity edge (gold while picked) and a number.
# mode: "under" = the number under the cell, "plain" = the cell alone, "x" = a small remover.
# What it shows comes from its metas: key, text, red, x (a red X in place of the picture), ghost (empty), tip.
func _ing_button(parent: Control, on_pick: Callable, mode := "under") -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(36, 50) if mode == "under" else Vector2(36, 36) if mode == "plain" else Vector2(27, 27)
	b.size = b.custom_minimum_size
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.set_meta("mode", mode)
	for st in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	b.draw.connect(_draw_ing.bind(b))
	if on_pick.is_valid():
		b.pressed.connect(on_pick)
	else:
		b.disabled = true
	parent.add_child(b)
	return b


func _draw_ing(b: Button) -> void:
	var key: String = b.get_meta("key", "")
	var big: bool = b.get_meta("mode") in ["under", "plain"] # the 36 px cell of every list
	var cell := Rect2(Vector2(0.5, 0.5), Vector2(35, 35) if big else Vector2(26, 26))
	b.draw_rect(cell, RARITY_FILL)
	var edge: Color = S.RARITY_COLORS[S.product_rarity(key)] if S.PRODUCTS.has(key) else Color(0.55, 0.42, 0.28)
	b.draw_rect(cell, edge, false, 2.0 if big else 1.0)
	if b.get_meta("aim", false): # where the thing in hand goes
		b.draw_rect(cell.grow(-1), Color(1.0, 0.85, 0.3), false, 2.0)
	if b.get_meta("warn", false): # out of it: a round warning ring
		var ring := _flat(Color(0, 0, 0, 0), Color(1.0, 0.35, 0.3), 2, 9)
		ring.draw_center = false
		b.draw_style_box(ring, cell.grow(1))
	if b.get_meta("x", false):
		for dv in [Vector2(5, 5), Vector2(5, -5)]:
			b.draw_line(cell.get_center() - dv, cell.get_center() + dv, Color(0.95, 0.32, 0.26), 2.0)
		return
	var t := _icon(key) if key != "" else null
	if b.has_meta("pic"): # a 세트's own face (setting null takes the meta away)
		t = b.get_meta("pic")
	if t:
		var sz: Vector2 = t.get_size() * (2 if t.get_width() <= 12 else 1)
		b.draw_texture_rect(t, Rect2((cell.get_center() - sz / 2).round(), sz), false, Color.WHITE if not b.get_meta("red", false) else Color(1, 1, 1, 0.45))
	var font := get_theme_default_font()
	var ink := Color(1.0, 0.45, 0.4) if b.get_meta("red", false) else PANE_INK
	var text: String = b.get_meta("text", "")
	if not t and key == "" and big:
		b.draw_string(font, Vector2(0, 22), "+", HORIZONTAL_ALIGNMENT_CENTER, 36, 10, Color(1, 1, 1, 0.45))
	if b.get_meta("mode") == "under":
		b.draw_string(font, Vector2(0, 48), text, HORIZONTAL_ALIGNMENT_CENTER, 36, 10, ink)


# art/ui/set_<n>.png, the picture this 세트 was given; null (the 접시 stands in) until it is drawn.
func _set_pic(dish: String) -> Texture2D:
	var n: int = main.dishes[dish].get("set_icon", -1) if dish != "" else -1
	return _ui("set_%d" % n) if n >= 0 else null


# The 세트 칸, in order: a set's dish, or "" for an empty one (main.set_slots() of them).
func _set_list() -> Array:
	var out: Array = dish_rows.keys().filter(func(x): return not S.DISHES[x].get("drink", false) and main.dishes[x]["set"] != "")
	while out.size() < main.set_slots():
		out.append("")
	return out.slice(0, dish_set_rows.size())


# [세트] on a dish, drink, 접시 or 인형: take it in hand; the right side turns into the 세트 cards, the left shows the picked
# set's four places: a tap on those (or on a card) puts it in.
func _to_set(k: String) -> void:
	dish_hand = k
	dish_group = 4


# A tap on 세트 card i: what is in hand goes there; with empty hands the card is picked.
func _set_card_tap(i: int) -> void:
	if dish_hand == "":
		set_sel = i
	else:
		_set_put(i, dish_hand)


func _set_kind(h: String) -> int: # which of the four places: [요리][술][접시][인형]
	return (3 if S.PRODUCTS[h].has("doll") else 2) if S.PRODUCTS.has(h) else 1 if S.DISHES[h].get("drink", false) else 0


func _set_clear(i: int) -> void:
	var cur: String = _set_list()[i]
	if cur != "":
		main.set_dish_set(cur, "")
	else:
		dish_set_tmp = ["", "", "", ""]


# Dish, drink, 접시 or 인형 h into 세트 칸 i (over what is there). An empty 칸 becomes a set once dish and drink are both in.
func _set_put(i: int, h: String) -> void:
	var list := _set_list()
	if i >= list.size():
		return
	var cur: String = list[i]
	if cur == "":
		i = list.find("")
	var kind := _set_kind(h)
	set_sel = i
	if kind == 0 and h in list: # a dish already in a set stays where it is: show where
		set_sel = list.find(h)
		return
	var dish := cur
	if cur != "":
		if kind == 3:
			main.set_dish_doll(cur, h)
		elif kind == 2:
			main.set_dish_deco(cur, h)
		elif kind == 1:
			main.set_dish_set(cur, h)
		else: # another dish with the same drink, 접시 and 인형
			var dk: String = main.dishes[cur]["set"]
			var deco: String = main.dishes[cur]["deco"]
			var doll: String = main.dishes[cur]["doll"]
			main.set_dish_set(cur, "")
			main.set_dish_set(h, dk)
			main.set_dish_deco(h, deco)
			main.set_dish_doll(h, doll)
			dish = h
	else:
		dish_set_tmp[kind] = h
		if dish_set_tmp[0] != "" and dish_set_tmp[1] != "":
			dish = dish_set_tmp[0]
			main.set_dish_set(dish, dish_set_tmp[1])
			main.set_dish_deco(dish, dish_set_tmp[2])
			main.set_dish_doll(dish, dish_set_tmp[3])
			dish_set_tmp = ["", "", "", ""]
	set_sel = maxi(_set_list().find(dish), 0) if dish != "" else i # its place may shift: the sets come first
	dish_hand = ""


func _refresh_dishes() -> void:
	var pub: bool = main.lv("pub") > 0
	dish_none.visible = not pub
	dish_box.visible = pub
	if not pub:
		return
	var has := [false, false] # [요리, 술]: a group with nothing learned stays out
	for dk in dish_rows:
		if main.dish_open(dk):
			has[1 if S.DISHES[dk].get("drink", false) else 0] = true
	var decos: Array = deco_rows.keys().filter(func(x): return main.unlocked(x))
	var trays: Array = decos.filter(func(x): return not S.PRODUCTS[x].has("doll"))
	var dolls: Array = decos.filter(func(x): return S.PRODUCTS[x].has("doll"))
	var sets: bool = main.sets_open() # 접시·인형·세트 come with the 세트 메뉴판 research (2026-12-12 사용자)
	var shown := [has[0] or not has[1], has[1], sets and not trays.is_empty(), sets and not dolls.is_empty(), sets and has[0] and has[1]]
	if not shown[dish_group]:
		dish_group = 0
	if dish_group < 2 and not has[dish_group] and has[1 - dish_group]:
		dish_group = 1 - dish_group
	for i in shown.size():
		dish_pane["groups"].get_child(i).visible = shown[i]
		dish_pane["groups"].get_child(i).set_pressed_no_signal(i == dish_group)
	var p := dish_pane
	var sets_on := dish_group == 4
	p["plus"].visible = false
	p["rest"].visible = not sets_on
	if not sets_on: # a 세트 shows its own in _refresh_sets: hiding a button, even for an instant, drops the press on it
		p["ings"].visible = true
		p["foot"].visible = true
		p["auto"].visible = true
		p["prow"].visible = true
		_set_auto_dead(p, false)
		p["unset"].visible = false
	p["to_set"].visible = not sets_on and shown[4]
	p["auto"].tooltip_text = "자동 제작" if dish_group in [2, 3] else "자동 요리"
	p["auto"].set_meta("label", p["auto"].tooltip_text)
	p["auto"].queue_redraw()
	p["appeal"].get_parent().visible = not sets_on
	if not dish_group in [2, 3]:
		for k in deco_rows:
			deco_rows[k].visible = false
	if dish_group >= 2:
		for k in dish_rows:
			dish_rows[k].visible = false
	if sets_on:
		_refresh_sets()
		return
	for sb in dish_set_rows:
		sb.visible = false
	if dish_group in [2, 3]:
		_refresh_decos(trays if dish_group == 2 else dolls)
		return
	var drinks := dish_group == 1
	if not dish_rows.has(dish_sel) or S.DISHES[dish_sel].get("drink", false) != drinks or not main.dish_open(dish_sel):
		dish_sel = ""
		for dk in dish_rows: # the group's first learned one
			if S.DISHES[dk].get("drink", false) == drinks and main.dish_open(dk):
				dish_sel = dk
				break
	for k in dish_rows:
		dish_rows[k].visible = S.DISHES[k].get("drink", false) == drinks and main.dish_open(k) # not learned yet: not shown
		dish_rows[k].set_pressed_no_signal(k == dish_sel)
		dish_rows[k].queue_redraw()
	dish_pane["info"].get_child(0).visible = dish_sel != "" # nothing learned in this group yet: an empty pane
	if dish_sel == "":
		return
	var k := dish_sel
	var d: Dictionary = S.DISHES[k]
	var st: Dictionary = main.dishes[k]
	_pane_head(p, _icon(k), d["name"], "", false)
	p["price"].get_parent().visible = true
	p["price"].text = "%dG" % main.dish_price_now(k)
	p["appeal"].text = "%d" % main.dish_appeal(k)
	var slots: Array = st["slots"]
	var sig := "%s|%d" % [k, slots.size()]
	if p["ings_for"] != sig: # another dish: its places
		p["ings_for"] = sig
		for ch in p["ings"].get_children():
			ch.queue_free()
		p["cells"] = range(slots.size() + 1).map(func(_i): return _ing_button(p["ings"], Callable())) # what it takes
	var mk: String = S.dish_main(k)
	var cells: Array = p["cells"]
	for i in cells.size():
		var c: Button = cells[i]
		var x: String = mk if i == 0 else slots[i - 1]
		var need := int(d["needs"][mk]) if i == 0 else 1
		var have: int = main.have_ingredient(x) if x != "" else 0
		c.set_meta("key", x)
		c.set_meta("text", "" if x == "" else "%d/%d" % [have, need] if i == 0 else "%d" % have)
		c.set_meta("red", x != "" and have < need)
		c.set_meta("tip", "%s +%d" % [_thing_name(x), S.ingredient_appeal(x)] if i > 0 else _thing_name(x))
		c.queue_redraw()
	p["sold"].get_parent().tooltip_text = "팔린 수"
	p["gold"].get_parent().visible = true
	p["sold"].text = "누적 %d개" % int(st.get("sold", 0))
	p["gold"].text = "번 돈 %dG" % int(st.get("gold", 0))
	p["auto"].set_pressed_no_signal(st["on"])
	_prio_paint(p, int(st.get("prio", 3)))


# [접시] / [인형]: the cards, and on the left the picked one as a dish is shown: what it takes, how many are in, auto and [세트].
func _refresh_decos(open: Array) -> void:
	var p := dish_pane
	if not deco_sel in open:
		deco_sel = open[0]
	for k in deco_rows:
		deco_rows[k].visible = k in open
		deco_rows[k].set_pressed_no_signal(k == deco_sel)
		deco_rows[k].queue_redraw()
	p["info"].get_child(0).visible = true
	_pane_head(p, _icon(deco_sel), S.PRODUCTS[deco_sel]["name"], "", false, _item_edge(deco_sel))
	p["price"].get_parent().visible = false
	p["appeal"].text = "%d" % S.deco_appeal(deco_sel)
	var mats: Dictionary = S.RECIPES[deco_sel]
	if p["ings_for"] != deco_sel:
		p["ings_for"] = deco_sel
		for ch in p["ings"].get_children():
			ch.queue_free()
		p["cells"] = mats.keys().map(func(_m): return _ing_button(p["ings"], Callable()))
	var i := 0
	for m in mats:
		var c: Button = p["cells"][i]
		i += 1
		var have: int = main.materials.get(m, 0)
		c.set_meta("key", m)
		c.set_meta("text", "%d/%d" % [have, mats[m]])
		c.set_meta("red", have < mats[m])
		c.set_meta("tip", S.MATERIALS[m]["name"])
		c.queue_redraw()
	p["rest"].visible = true
	p["sold"].get_parent().tooltip_text = "창고에 있는 수"
	p["sold"].text = "창고 %d" % main.backroom.get(deco_sel, 0)
	p["gold"].get_parent().visible = false
	p["auto"].set_pressed_no_signal(main.craft_settings[deco_sel]["auto"])
	_prio_paint(p, int(main.craft_settings[deco_sel]["prio"]))


func _draw_deco_card(b: Button, k: String) -> void:
	_card_icon(b, _icon(k), _item_edge(k), true)
	b.draw_string(get_theme_default_font(), Vector2(40, 16), S.PRODUCTS[k]["name"], HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 64, 12, Color.WHITE)
	_draw_segs(b, Vector2(40, 33), [["emote_love", "%d" % S.deco_appeal(k), APPEAL_COL], ["box", "%d" % main.backroom.get(k, 0), Color.WHITE]])
	_draw_prio(b, int(main.craft_settings[k]["prio"]), main.craft_settings[k]["auto"])


# The 세트 group: the cards on the right. The left shows what is in hand (picture and name), or the picked set:
# its 접시 and name, its four places, and its own [자동 조리] and 1..5.
func _refresh_sets() -> void:
	var p := dish_pane
	var list := _set_list()
	set_sel = clampi(set_sel, 0, list.size() - 1)
	var free: int = list.find("")
	if free < 0:
		dish_set_tmp = ["", "", "", ""]
	var shown := ["", "", "", ""] # the picked card's places
	var used: Array = main.dishes.values().map(func(x): return int(x.get("set_icon", -1)))
	var free_icons: Array = range(S.SET_ICONS).filter(func(n): return not n in used) # what the empty 칸 will get, in turn
	var next_icon := 0
	var ghost: Texture2D = null # the picked empty 칸's picture to come
	for i in dish_set_rows.size():
		var b: Button = dish_set_rows[i]
		b.visible = i < list.size()
		if not b.visible:
			continue
		var cur: String = list[i]
		var parts: Array = [cur, main.dishes[cur]["set"], main.dishes[cur]["deco"], main.dishes[cur]["doll"]] if cur != "" else dish_set_tmp if i == free else ["", "", "", ""]
		b.set_meta("set", cur)
		b.set_meta("n", i + 1)
		var picked := i == set_sel
		b.set_pressed_no_signal(picked)
		var pic := _set_pic(cur)
		if cur == "" and not free_icons.is_empty():
			var n: int = free_icons[mini(next_icon, free_icons.size() - 1)]
			next_icon += 1
			pic = _ui("set_%d" % n)
			if picked:
				ghost = pic
		elif not pic and parts[2] != "":
			pic = _icon(parts[2])
		b.set_meta("pic", pic)
		b.set_meta("edge", _item_edge(parts[2]) if parts[2] != "" else Color(0.55, 0.42, 0.28))
		b.queue_redraw()
		if i == set_sel:
			shown = parts.duplicate()
	var cur: String = list[set_sel]
	var made_one: bool = dish_hand == "" and cur != "" # only a made 세트 has its [자동 조리] and 1..5
	var any: bool = dish_hand == "" and shown != ["", "", "", ""] # something in the picked 칸: it can be emptied
	p["foot"].visible = true
	p["unset"].visible = true # faint when there is nothing to take out, so the two above never move
	p["unset"].modulate.a = 1.0 if any else 0.4
	p["unset"].disabled = not any
	p["prow"].visible = true # [자동 조리] and 1..5 always stand here; dim and dead until a 세트 is made
	p["auto"].visible = true
	_set_auto_dead(p, not made_one)
	if not made_one:
		p["auto"].set_pressed_no_signal(false)
		_prio_paint(p, 0)
	p["info"].get_child(0).visible = true
	p["price"].get_parent().visible = false
	if dish_hand != "": # what is in hand on top; its place among the four is marked
		_pane_head(p, _icon(dish_hand), _thing_name(dish_hand) if S.PRODUCTS.has(dish_hand) else str(S.DISHES[dish_hand]["name"]), "", false, _item_edge(dish_hand))
		p["plus"].visible = false
	else:
		var face := ghost if cur == "" else _set_pic(cur)
		if not face and shown[2] != "":
			face = _icon(shown[2])
		_pane_head(p, face, "세트 %d" % (set_sel + 1), "", false, _item_edge(shown[2]))
		if cur == "" and face:
			p["pic"].modulate = Color(1, 1, 1, 0.35)
		p["pic_frame"].visible = true
		p["plus"].visible = face == null
	p["ings"].visible = true
	if p["ings_for"] != "set":
		p["ings_for"] = "set"
		for ch in p["ings"].get_children():
			ch.queue_free()
		p["cells"] = range(4).map(func(_h): return _ing_button(p["ings"], func():
			if dish_hand != "":
				_set_put(set_sel, dish_hand), "plain"))
	for h in 4:
		var x: String = shown[h]
		var c: Button = p["cells"][h]
		c.set_meta("aim", dish_hand != "" and h == _set_kind(dish_hand))
		_set_cell(c, x, h == 2 and cur != "" and x != "" and int(main.backroom.get(x, 0)) <= 0)
		c.set_meta("tip", "" if x == "" else _thing_name(x) if S.PRODUCTS.has(x) else str(S.DISHES[x]["name"]))
	if cur == "" or dish_hand != "":
		return
	p["auto"].set_pressed_no_signal(main.dishes[cur]["set_on"]) # on or off by hand, in stock or not: the card's ⟳ says whether it runs
	_prio_paint(p, int(main.dishes[cur]["set_prio"]))


func _set_auto_dead(p: Dictionary, dead: bool) -> void:
	for b in p["prio"] + [p["auto"]]:
		b.disabled = dead
	p["prow"].modulate = Color(1, 1, 1, 0.4) if dead else Color.WHITE


func _set_cell(c: Button, key: String, warn: bool) -> void:
	c.set_meta("key", key)
	c.set_meta("warn", warn)
	c.queue_redraw()


# A 세트 card, the shape of a goods card: its picture (faint while the 칸 is empty), number, price and sales, ⟳ while it runs.
func _draw_set_card(b: Button) -> void:
	var cur: String = b.get_meta("set", "")
	var made: bool = cur != "" and main.dishes.has(cur) and main.dishes[cur]["set"] != ""
	var pic: Texture2D = b.get_meta("pic") if b.has_meta("pic") else null
	var edge: Color = b.get_meta("edge", Color(0.55, 0.42, 0.28))
	if made:
		_card_icon(b, pic, edge)
	else:
		b.draw_style_box(_edge_box(edge), Rect2(3, 3, 34, b.size.y - 6))
		if pic:
			var ts: Vector2 = pic.get_size() * maxi(1, floori(34.0 / maxf(pic.get_width(), pic.get_height())))
			b.draw_texture_rect(pic, Rect2(Vector2((40.0 - ts.x) / 2.0, (42.0 - ts.y) / 2.0).round(), ts), false, Color(1, 1, 1, 0.35))
	b.draw_string(get_theme_default_font(), Vector2(40, 16), "세트 %d" % int(b.get_meta("n", 1)), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE if made else Color(0.7, 0.7, 0.7))
	if made:
		_draw_segs(b, Vector2(40, 33), [["gold", "%d" % main.set_price(cur), GOLD_COL], ["box", "%d" % int(main.dishes[cur].get("set_sold", 0)), Color.WHITE], ["emote_love", "%d" % main.set_appeal(cur), APPEAL_COL]], b.size.x - 18.0)
		var on: bool = main.dishes[cur]["set_on"] # priority and ⟳ in the same corners as on the 요리 and 술 cards
		var ready: bool = main.set_ready(cur)
		_draw_prio(b, int(main.dishes[cur]["set_prio"]), on and ready)
		if on and not ready:
			_draw_spin(b, Vector2(b.size.x - 11.0, b.size.y - 11.0), true)


# A 요리 card: icon, name, price and appeal; the auto marks like a 제작 card (off while it can't be cooked); its set drink small.
func _draw_dish_card(b: Button, k: String) -> void:
	var open: bool = main.dish_open(k)
	_card_icon(b, _icon(k), Color(0.75, 0.55, 0.3), open)
	if not open:
		return
	var d: Dictionary = S.DISHES[k]
	var st: Dictionary = main.dishes[k]
	var ready: bool = main.dish_ready(k)
	b.draw_string(get_theme_default_font(), Vector2(40, 16), d["name"], HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 44, 12, Color.WHITE if ready else Color(0.7, 0.7, 0.7))
	_draw_segs(b, Vector2(40, 33), [["gold", "%d" % main.dish_price_now(k), GOLD_COL], ["box", "%d" % int(st.get("sold", 0)), Color.WHITE], ["emote_love", "%d" % main.dish_appeal(k), APPEAL_COL]],
		b.size.x - (38.0 if st["set"] != "" else 20.0)) # the set drink, or the ⟳, sits at the right
	_draw_prio(b, int(st.get("prio", 3)), st["on"] and ready)
	if st["on"] and not ready:
		_draw_spin(b, Vector2(b.size.x - 11.0, b.size.y - 11.0), true)
	if st["set"] != "" and _icon(st["set"]):
		b.draw_style_box(_edge_box(_item_edge(st["set"])), Rect2(Vector2(b.size.x - 36, 22), Vector2(16, 16)))
		b.draw_texture_rect(_icon(st["set"]), Rect2(Vector2(b.size.x - 34, 24), Vector2(12, 12)), false)


func _got_name(x: String) -> String: # a good, a material or a piece of furniture
	return str(S.FURNITURE[x]["name"]) if S.FURNITURE.has(x) else _thing_name(x)


func _thing_name(x: String) -> String: # a monster material or a shop good
	return S.MATERIALS[x]["name"] if S.MATERIALS.has(x) else S.PRODUCTS[x]["name"]


func _have(x: String) -> int: # materials from the store room, goods from the warehouse crates
	return int(main.materials[x]) if S.MATERIALS.has(x) else int(main.backroom.get(x, 0))


# ---------- 인벤토리: a bag of slots on the left (60%), the picked one's details on the right (40%) ----------

const SLOT_W := 66
const PANE_INK := Color(0.95, 0.9, 0.8)   # light text on the dark pane
const PANE_DIM := Color(0.72, 0.65, 0.55)
const PANE_GOLD := Color(1.0, 0.82, 0.35)
var pane_theme: Theme
const INV_BG_MARGINS := [8, 8, 8, 8]  # nine-slice margins of art/ui/inv_bg.png (L, R, T, B)
const INFO_BG_MARGINS := [8, 8, 8, 8] # art/ui/info_bg.png
const SLOT_MARGINS := [3, 3, 3, 3]    # art/ui/slot.png


# A nine-slice box from art/ui/<key>.png, or the flat fallback until that picture exists.
func _art_box(key: String, margins: Array, content: int, fallback: StyleBox) -> StyleBox:
	var t := _ui(key)
	if not t:
		return fallback
	var sb := StyleBoxTexture.new()
	sb.texture = t
	sb.texture_margin_left = margins[0]
	sb.texture_margin_right = margins[1]
	sb.texture_margin_top = margins[2]
	sb.texture_margin_bottom = margins[3]
	sb.set_content_margin_all(content)
	if key == "inv_bg": # dotted stitching: repeat it so the dots stay 2 px apart
		sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	return sb


func _flat(bg: Color, edge: Color, width: int, content: int, shadow := 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = edge
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(content)
	if shadow > 0:
		sb.shadow_color = Color(0, 0, 0, 0.45)
		sb.shadow_size = shadow
		sb.shadow_offset = Vector2(1, 2)
	return sb


# The whole split; parent gets it filling its height. Returns the parts:
# root, grid (slots), pic/name/tag (header: big picture, name, gold tag beside it), title (the name's row), sub (under the name),
# price (a gold chip in sub), body (details), foot (buttons, same size, pinned to the bottom).
func _inv_split(parent: Control) -> Dictionary:
	if pane_theme == null: # dark ink on the light pane
		pane_theme = Theme.new()
		for type in ["Label", "CheckBox"]:
			pane_theme.set_color("font_color", type, PANE_INK)
		pane_theme.set_color("font_color", "TooltipLabel", Color(0, 0, 0, 0)) # else Label's colour shows the engine's tip too
	var h := HBoxContainer.new()
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_theme_constant_override("separation", 6)
	var bag := PanelContainer.new() # a dark bag the slots sit in
	bag.add_theme_stylebox_override("panel", _art_box("inv_bg", INV_BG_MARGINS, 9,
		_flat(Color(0.13, 0.09, 0.07), Color(0.38, 0.26, 0.15), 3, 6)))
	bag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bag.size_flags_stretch_ratio = 3.0
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	sc.add_child(grid)
	bag.add_child(sc)
	h.add_child(bag)
	var d := _info_pane()
	h.add_child(d["info"])
	parent.add_child(h)
	d.merge({"root": h, "grid": grid})
	return d


# The details card every list tab shares (발주, 재료, 진열, 게시, 요리): picture, name + tag, price chip, a divider,
# the body, and the buttons at the foot.
func _info_pane() -> Dictionary:
	if pane_theme == null:
		pane_theme = Theme.new()
		for type in ["Label", "CheckBox"]:
			pane_theme.set_color("font_color", type, PANE_INK)
		pane_theme.set_color("font_color", "TooltipLabel", Color(0, 0, 0, 0)) # else Label's colour shows the engine's tip too
	var info := PanelContainer.new() # light parchment card with the details
	info.add_theme_stylebox_override("panel", _art_box("info_bg_dark", INFO_BG_MARGINS, 9,
		_flat(Color(0.24, 0.18, 0.13), Color(0.55, 0.4, 0.22), 2, 8, 3)))
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_stretch_ratio = 2.0
	info.custom_minimum_size = Vector2(220, 0)
	info.theme = pane_theme
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	info.add_child(v)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	var pic_frame := Control.new() # holds the picture, and corner marks laid over it (jobs: region, rank)
	pic_frame.custom_minimum_size = Vector2(36, 36) # a list card's icon cell
	var ring := StyleBoxFlat.new() # the same frame as a list card's icon: rarity edge round a dark cell
	ring.bg_color = RARITY_FILL
	ring.border_color = Color(0.55, 0.42, 0.28)
	ring.set_border_width_all(2)
	ring.set_corner_radius_all(3)
	var ring_box := Panel.new()
	ring_box.add_theme_stylebox_override("panel", ring)
	ring_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ring_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic_frame.add_child(ring_box)
	var pic_box := CenterContainer.new()
	pic_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var pic := _pic(null)
	pic_box.add_child(pic)
	pic_frame.add_child(pic_box)
	top.add_child(pic_frame)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title := HBoxContainer.new()
	title.add_theme_constant_override("separation", 6)
	var nm := Label.new()
	nm.add_theme_font_size_override("font_size", 14)
	title.add_child(nm)
	var tag := Label.new()
	tag.add_theme_color_override("font_color", PANE_GOLD)
	title.add_child(tag)
	col.add_child(title)
	var sub := VBoxContainer.new()
	sub.add_theme_constant_override("separation", 0)
	col.add_child(sub)
	var price := _chip(sub, "gold", "가격")
	top.add_child(col)
	v.add_child(top)
	v.add_child(_pane_line())
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 3)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 4)
	v.add_child(foot)
	return {"info": info, "ring": ring, "pic_px": 34.0, "pic": pic, "pic_frame": pic_frame, "name": nm, "tag": tag, "title": title, "sub": sub, "price": price, "body": body, "foot": foot}


const SIDE_W := 184.0 # the left column of every list tab
const BOARD_SIDE_W := 216.0 # …but the placing boards (진열 게시 여관) are 4×4: wider, the card list narrower


# THE frame of the list tabs (발주 진열 재료 제작 요리 게시): every size and gap is set here and nowhere else.
#   left column (SIDE_W, or BOARD_SIDE_W for a board; top to bottom) | right: the card bag (inv_bg) with the sub-tab bar over a 2-column grid.
# left = null: the info card is the left column (발주 type). Else left is the left column (진열's shelf, 게시's board)
# and the info card sits under the card bag, shown when something is picked.
# Returns the _info_pane parts plus root, left, bar (hidden until a button goes in) and grid.
func _std_tab(parent: Control, left: Control = null) -> Dictionary:
	var d := _info_pane()
	var root := HBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 6)
	parent.add_child(root)
	var col: Control = left if left else d["info"]
	col.custom_minimum_size = Vector2(BOARD_SIDE_W if left else SIDE_W, col.custom_minimum_size.y)
	col.size_flags_horizontal = Control.SIZE_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(col)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 4)
	root.add_child(right)
	var bag := PanelContainer.new()
	bag.add_theme_stylebox_override("panel", _art_box("inv_bg", INV_BG_MARGINS, 9,
		_flat(Color(0.13, 0.09, 0.07), Color(0.38, 0.26, 0.15), 3, 6)))
	bag.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(bag)
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 4)
	bag.add_child(bv)
	var bar := HFlowContainer.new() # sub-tab buttons (진열 선반, 요리 요리/술)
	bar.visible = false
	bar.child_entered_tree.connect(func(_n): bar.visible = true)
	bv.add_child(bar)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	sc.add_child(grid)
	bv.add_child(sc)
	var info: Control = d["info"]
	if left: # a picture on the left (진열 shelf, 게시 board): no info card; the card bag goes to the bottom,
		# and a trash can sits in the picture's bottom-left corner while something is picked (tap = throw it away)
		root.tree_exiting.connect(info.queue_free) # never shown: its parts are only written to
		var trash := Button.new()
		trash.focus_mode = Control.FOCUS_NONE
		for st in ["normal", "hover", "pressed", "disabled"]: # a red round cell with a white X
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.85, 0.22, 0.18) if st == "normal" else (Color(0.95, 0.32, 0.26) if st == "hover" else Color(0.65, 0.16, 0.13))
			sb.border_color = Color(0.35, 0.08, 0.06)
			sb.set_border_width_all(1)
			sb.set_corner_radius_all(15)
			trash.add_theme_stylebox_override(st, sb)
		trash.draw.connect(func():
			var c := trash.size / 2.0
			for dv in [Vector2(6, 6), Vector2(6, -6)]:
				trash.draw_line(c - dv, c + dv, Color.WHITE, 3.0, true))
		trash.custom_minimum_size = Vector2(30, 30)
		trash.size = Vector2(30, 30)
		trash.set_anchors_preset(Control.PRESET_BOTTOM_LEFT) # offsets from the picture's bottom-left, whatever its size
		trash.offset_left = 6
		trash.offset_right = 36
		trash.offset_top = -36
		trash.offset_bottom = -6
		trash.visible = false
		left.add_child(trash)
		d["trash"] = trash
	var old: Control = d["foot"] # buttons stacked one over another
	var foot := VBoxContainer.new()
	foot.add_theme_constant_override("separation", 4)
	old.get_parent().add_child(foot)
	old.get_parent().move_child(foot, old.get_index())
	old.get_parent().remove_child(old)
	old.queue_free()
	d.merge({"root": root, "left": col, "bar": bar, "grid": grid, "foot": foot}, true) # true: the stacked foot replaces the old one
	return d


# The basic icon cell with a number under it (have/need, ×n). Returns the number's label.
func _cell_under(parent: Control, tex: Texture2D, edge: Color, tip := "") -> Label:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_PASS
	v.tooltip_text = tip
	_frame_cell(v, tex, edge, tip)
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 10)
	v.add_child(l)
	parent.add_child(v)
	return l


# A framed picture cell: the same frame as a list card's icon (edge colour round a dark cell, the picture at a whole-number
# scale, 36 px = a list card's icon size). tip = its name for the long-press box. known = false: a dark shape.
func _frame_cell(parent: Control, tex: Texture2D, edge: Color, tip := "", px := 36.0, known := true) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = RARITY_FILL
	sb.border_color = edge
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(3)
	pc.add_theme_stylebox_override("panel", sb)
	pc.custom_minimum_size = Vector2(px, px)
	pc.tooltip_text = tip
	_mark_item(pc, tex, known)
	var cc := CenterContainer.new()
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pic := _pic(tex)
	if tex:
		var room := px - 4.0
		var big := maxf(tex.get_width(), tex.get_height())
		pic.custom_minimum_size = (tex.get_size() * (room / big)).floor() if big > room else tex.get_size() * maxi(1, floori(room / big))
	pic.modulate = Color.WHITE if known else Color(0, 0, 0, 0.8)
	cc.add_child(pic)
	pc.add_child(cc)
	parent.add_child(pc)
	return pc


# A list card button (발주, 재료, 진열 goods): drawn by draw_fn, picked = pressed look.
func _card_button(parent: Control, draw_fn: Callable, on_pick: Callable) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 42)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.draw.connect(draw_fn.bind(b))
	b.pressed.connect(on_pick)
	parent.add_child(b)
	return b


# The header of a pane: picture at the biggest whole scale in a card's icon cell, name and tag; hidden = silhouette and "???".
func _pane_head(p: Dictionary, tex: Texture2D, title: String, tag: String, hidden: bool, edge := Color(0.55, 0.42, 0.28)) -> void:
	if p.has("ring"):
		p["ring"].border_color = edge
	var pic: TextureRect = p["pic"]
	pic.texture = tex
	pic.get_parent().get_parent().visible = tex != null
	_mark_item(pic.get_parent(), tex, not hidden)
	if tex:
		var px: float = p.get("pic_px", 34.0)
		var big := maxf(tex.get_width(), tex.get_height())
		pic.custom_minimum_size = (tex.get_size() * (px / big)).round() if big > px else tex.get_size() * maxi(1, floori(px / big)) # big art (posters) fits, small art grows by whole steps
	pic.modulate = Color(0, 0, 0, 0.85) if hidden else Color.WHITE
	p["name"].text = "???" if hidden else title
	p["tag"].text = "" if hidden else tag
	p["tag"].visible = tag != "" and not hidden


# Confirm (게시: green) or cancel (거절: red) colouring, the same on every tab.
func _yes_no(b: Button, yes: bool) -> void:
	b.self_modulate = Color(0.75, 1.0, 0.75) if yes else Color(1.0, 0.72, 0.68)
	var ink := Color(0.7, 1.0, 0.65) if yes else Color(1.0, 0.6, 0.55)
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, ink)


# A button in a pane's foot: every one the same width and height.
func _foot_button(foot: BoxContainer, text: String, toggle := false) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = toggle
	b.focus_mode = Control.FOCUS_NONE
	b.clip_text = true
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(40, 26)
	if toggle:
		b.add_theme_color_override("font_pressed_color", Color(1.0, 0.85, 0.3))
		b.add_theme_color_override("font_hover_pressed_color", Color(1.0, 0.85, 0.3))
	foot.add_child(b)
	return b


func _pane_line() -> HSeparator: # the thin line between the parts of an info pane
	var line := HSeparator.new()
	line.modulate = Color(0.4, 0.27, 0.14, 0.6)
	return line


func _part_line(parent: Control) -> void: # a part's line with air above it, so it does not stick to what is over it
	var air := Control.new()
	air.custom_minimum_size = Vector2(0, 4)
	parent.add_child(air)
	parent.add_child(_pane_line())


func _pane_text(parent: Control) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(150, 0)
	l.add_theme_color_override("font_color", PANE_DIM)
	parent.add_child(l)
	return l


# One sunken slot: picture (biggest whole scale in 52 px), a small state mark on its corner, a caption under it.
# Rarity colour ring around a slot's picture (grey / green / blue / purple / orange), name on hover.
func _rarity_ring(r: Dictionary, key: String) -> void:
	if not S.PRODUCTS.has(key):
		return
	var rr: int = S.product_rarity(key)
	var ring := Panel.new()
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sb := StyleBoxFlat.new()
	sb.bg_color = RARITY_FILL
	sb.border_color = S.RARITY_COLORS[rr]
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(3)
	ring.add_theme_stylebox_override("panel", sb)
	r["frame"].add_child(ring)
	r["frame"].move_child(ring, 0)
	r["panel"].set_meta("key", key)


func _inv_slot(grid: Container, tex: Texture2D, on_pick: Callable) -> Dictionary:
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(SLOT_W, 0)
	pc.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	pc.add_theme_stylebox_override("panel", _slot_box())
	pc.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			on_pick.call())
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_child(v)
	var frame := Control.new()
	frame.custom_minimum_size = Vector2(0, 52)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sq := _square_pic(tex, 52)
	var pic: TextureRect = sq["pic"]
	var mid := CenterContainer.new()
	mid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.add_child(sq["box"])
	frame.add_child(mid)
	var q := Label.new() # over a hidden slot's silhouette
	q.text = "?"
	q.add_theme_font_size_override("font_size", 20)
	q.add_theme_color_override("font_color", Color(0.85, 0.8, 0.7))
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	q.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.add_child(q)
	var mark := Label.new()
	var msb := StyleBoxFlat.new()
	msb.bg_color = Color(0.1, 0.07, 0.05, 0.85)
	msb.set_corner_radius_all(2)
	msb.content_margin_left = 2
	msb.content_margin_right = 2
	mark.add_theme_stylebox_override("normal", msb)
	mark.add_theme_font_size_override("font_size", 10)
	mark.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	mark.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	frame.add_child(mark)
	v.add_child(frame)
	var cap := Label.new()
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.clip_text = true
	cap.custom_minimum_size = Vector2(SLOT_W - 8, 0)
	cap.add_theme_font_size_override("font_size", 11)
	v.add_child(cap)
	var bar := ProgressBar.new() # work in progress (craft tab)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 4)
	bar.max_value = 1.0
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.visible = false
	v.add_child(bar)
	var ring := Panel.new() # gold ring over the picked slot
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rsb := StyleBoxFlat.new()
	rsb.draw_center = false
	rsb.border_color = Color(1.0, 0.85, 0.3)
	rsb.set_border_width_all(2)
	rsb.set_corner_radius_all(3)
	ring.add_theme_stylebox_override("panel", rsb)
	ring.visible = false
	pc.add_child(ring)
	grid.add_child(pc)
	return {"panel": pc, "pic": pic, "q": q, "mark": mark, "cap": cap, "ring": ring, "bar": bar, "frame": frame}


# A slot's progress bar: 0..1 shows it, below 0 hides it.
func _slot_bar(r: Dictionary, v: float) -> void:
	r["bar"].visible = v >= 0.0
	r["bar"].value = v


func _slot_box() -> StyleBox:
	var sb := StyleBoxFlat.new() # sunken: dark inside, shadow on the top and left, a light lip on the bottom and right
	sb.bg_color = Color(0.06, 0.045, 0.035)
	sb.border_color = Color(0.0, 0.0, 0.0, 0.7)
	sb.border_width_top = 2
	sb.border_width_left = 2
	sb.border_width_bottom = 1
	sb.border_width_right = 1
	sb.set_corner_radius_all(3)
	sb.set_content_margin_all(3)
	sb.shadow_color = Color(0.55, 0.42, 0.3, 0.35)
	sb.shadow_size = 1
	sb.shadow_offset = Vector2(1, 1)
	return _art_box("slot", SLOT_MARGINS, 3, sb)


# Picked = gold ring; hidden = black silhouette with "?" (its name is the caller's "???").
func _inv_set(r: Dictionary, picked: bool, hidden: bool, caption: String, mark := "", mark_col := Color.WHITE) -> void:
	r["ring"].visible = picked
	r["pic"].modulate = Color(0, 0, 0, 0.85) if hidden else Color.WHITE
	r["q"].visible = hidden
	r["cap"].text = caption
	r["cap"].add_theme_color_override("font_color", Color(0.6, 0.6, 0.6) if hidden else Color(0.92, 0.9, 0.85))
	r["mark"].text = mark
	r["mark"].visible = mark != ""
	r["mark"].add_theme_color_override("font_color", mark_col)


# A picture in a square box of side px, at the biggest whole-number scale that fits (never squashed).
func _square_pic(tex: Texture2D, side: int) -> Dictionary:
	var box := CenterContainer.new()
	box.custom_minimum_size = Vector2(side, side)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sc := maxi(1, floori(side / maxf(tex.get_width(), tex.get_height()))) if tex else 1
	var pic := _pic(tex, sc)
	box.add_child(pic)
	return {"box": box, "pic": pic}


func _wrap_label() -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(200, 0)
	l.add_theme_color_override("font_color", Color(0.78, 0.78, 0.78))
	return l


func _set_badge(l: Label, rank: int) -> void:
	l.text = S.MERC_RANKS[rank]
	var sb = l.get_theme_stylebox("normal")
	if sb is StyleBoxTexture: # dark framed tile: the letter carries the rank colour
		l.add_theme_color_override("font_color", RANK_COLORS[rank].lightened(0.15))
	else:
		sb.bg_color = RANK_COLORS[rank]
		sb.border_color = RANK_COLORS[rank].darkened(0.6)


# ---------- 길게 누르기 설명창 ----------
# Hold 1 s (mouse or touch) on anything in the panel: its tooltip_text (or its "tip" meta, a parent's, or the shelf block /
# poster under the finger) shows in a small box until the release, and that release does not press the thing.

const HOLD_MS := 1000
const HOVER_MS := 450
var hold_ms := -1 # ticks when the press began; -1 = nothing held
var hold_at := Vector2.ZERO
var hold_box: PanelContainer # the tip box: one look for a long press and for a mouse resting on something
var hold_hover := false      # it came from hovering: it goes as soon as the pointer moves
var hover_ms := -1           # ticks when the pointer came to rest; -1 = moving, pressed or already shown
var hover_at := Vector2.ZERO
var tip_edge := Color(0.55, 0.42, 0.28)
var tip_key := ""            # the item under the tip ("" = not an item)


func _tip_close() -> void:
	if hold_box:
		hold_box.queue_free()
		hold_box = null


func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		hover_ms = -1
		if hold_box and hold_hover:
			_tip_close()
		hold_ms = Time.get_ticks_msec() if e.pressed and is_visible_in_tree() else -1
		hold_at = e.position
		if not e.pressed and hold_box:
			_tip_close()
			get_viewport().set_input_as_handled()
			var up: InputEventMouseButton = e.duplicate() # the held control gets its release far away: no click
			up.position = Vector2(-999, -999)
			up.global_position = up.position
			var away := InputEventMouseMotion.new() # a button only forgets the press once the pointer has left it
			away.position = up.position
			away.global_position = up.position
			away.button_mask = MOUSE_BUTTON_MASK_LEFT
			get_viewport().push_input(away, true)
			get_viewport().push_input(up, true)
	elif e is InputEventMouseMotion:
		if hold_ms >= 0 and e.position.distance_to(hold_at) > 10.0:
			hold_ms = -1 # a drag (scrolling), not a hold
		if e.button_mask == 0 and e.position.x > -900: # a mouse without a button down: it may come to rest
			if hold_box and hold_hover and e.position.distance_to(hover_at) > 3.0:
				_tip_close()
			if not hold_box:
				hover_ms = Time.get_ticks_msec() if is_visible_in_tree() else -1
				hover_at = e.position


func _process(_d: float) -> void:
	if hold_box: # sized by now: above the finger, inside the window
		if not is_visible_in_tree():
			_tip_close()
			return
		var room: Vector2 = get_viewport_rect().size - hold_box.size - Vector2(4, 4)
		hold_box.position = (hold_at + Vector2(-hold_box.size.x / 2, -hold_box.size.y - 14)).clamp(Vector2(4, 4), room.max(Vector2(4, 4)))
		return
	var now := Time.get_ticks_msec() # real time: the game's speed does not matter
	if hold_ms >= 0 and now - hold_ms >= HOLD_MS:
		hold_ms = -1
		_tip_open(hold_at, false)
	elif hold_ms < 0 and hover_ms >= 0 and now - hover_ms >= HOVER_MS:
		hover_ms = -1
		_tip_open(hover_at, true)


# "name: what it does" / "name · what it does" / two lines -> [name, the rest]; nothing to split = all name.
func _tip_split(text: String) -> Array:
	for sep in ["\n", ": ", " · "]:
		var i := text.find(sep)
		if i > 0:
			return [text.substr(0, i), text.substr(i + sep.length())]
	return ["", text] if text.length() > 16 else [text, ""] # a sentence with no name in it: plain small text


# The set line of a piece's tip, green once all three parts are there.
func _set_line(n: int) -> String:
	return "%s세트 %d/3 · 체력 +%d · 공격 +%d" % ["§" if n >= 3 else "", n, S.GEAR_SET_HP, S.GEAR_SET_ATK]


# What a piece adds: a weapon to the attack, a head or body part to the health.
func _gear_stat(key: String) -> String:
	var p: Dictionary = S.PRODUCTS[key]
	var weapon: bool = p["gear"] == "weapon"
	return "%s +%d" % ["공격" if weapon else "체력", int((S.WEAPON_ATK if weapon else S.PART_HP)[p["gear_tier"]])]


# Parts of this piece's region together: on the 마네킹 under the pointer, else on the fullest 마네킹 that has it
# (the 길드원 cells write their own count).
func _set_count(c: Control, at: Vector2, key: String) -> int:
	var tier: int = S.PRODUCTS[key]["gear_tier"]
	var best := 0
	for id in main.displays:
		if S.slot_kind(id) != "forge":
			continue
		var blocks: Array = main.displays[id]["blocks"]
		var on_board: bool = c == grid_area and id == selected_slot
		for i in blocks.size():
			if (i != _block_at(_cell_at(at - grid_area.global_position))) if on_board else (blocks[i]["key"] != key):
				continue
			var stand := Vector2i(blocks[i]["x"] / 2, blocks[i]["y"] / 2)
			var n := blocks.filter(func(b): return Vector2i(b["x"] / 2, b["y"] / 2) == stand and int(S.PRODUCTS[b["key"]].get("gear_tier", 0)) == tier).size()
			if on_board:
				return n
			best = maxi(best, n)
	return best


# The tip box for what is under at: a near-black card with a gold edge, the name in gold (its picture in a framed cell
# when there is one), a thin line, then what it does in small grey.
func _tip_open(at: Vector2, hover: bool) -> void:
	tip_key = ""
	var under := _ctl_at(self, at)
	var parts := _tip_split(_hold_text(under, at))
	if tip_key != "": # every item: its name and what it is, framed in its rarity colour
		var gear: bool = S.PRODUCTS.get(tip_key, {}).has("gear") # gear: its number and the set, no description
		var lines: Array = [_gear_stat(tip_key) if gear else ITEM_DESC.get(tip_key, "")]
		var fx := _potion_fx(tip_key)
		if not fx.is_empty():
			lines.append(fx[1])
		if gear:
			lines.append(_set_line(_set_count(under, at, tip_key)))
		parts =[parts[0], "\n".join(lines.filter(func(x): return x != ""))]
	if parts[0] == "" and parts[1] == "":
		return
	hold_at = at
	hold_hover = hover
	hold_box = PanelContainer.new()
	hold_box.top_level = true
	hold_box.z_index = 100
	hold_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hold_box.position = Vector2(-999, -999) # placed next frame, once it has a size
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.025, 0.03, 1) # nothing shows through
	sb.border_color = tip_edge if tip_key != "" else Color(1.0, 0.85, 0.45)
	sb.set_border_width_all(2 if tip_key != "" else 1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 4
	hold_box.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hold_box.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(head)
	head.visible = parts[0] != ""
	var name_l := Label.new()
	name_l.text = parts[0]
	name_l.add_theme_font_size_override("font_size", 13)
	name_l.add_theme_color_override("font_color", Color(1.0, 0.88, 0.5))
	name_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(name_l)
	var heat: Texture2D = _storage_mark(tip_key)
	if heat:
		var hp := _pic(heat)
		hp.custom_minimum_size = hp.custom_minimum_size.min(Vector2(12, 12))
		head.add_child(hp)
	if parts[1] != "":
		var line := ColorRect.new()
		line.color = Color(1.0, 0.85, 0.45, 0.35)
		line.custom_minimum_size = Vector2(0, 1)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.visible = head.visible
		v.add_child(line)
		var body: Array = []
		var green: Array = [] # lines starting with § are shown green (an active effect)
		for ln in parts[1].split("\n"):
			(green if ln.begins_with("§") else body).append(ln.trim_prefix("§"))
		for pair in [[body, Color(0.78, 0.76, 0.72)], [green, Color(0.55, 0.95, 0.5)]]:
			if pair[0].is_empty():
				continue
			var l := Label.new()
			l.text = "\n".join(pair[0])
			l.add_theme_font_size_override("font_size", 11)
			l.add_theme_color_override("font_color", pair[1])
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if l.text.length() > 22: # long ones wrap
				l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				l.custom_minimum_size = Vector2(220, 0)
			v.add_child(l)
	add_child(hold_box)


# The deepest shown control under at (mouse filters ignored: plain pictures count too).
func _ctl_at(n: Control, at: Vector2) -> Control:
	if not n.visible or not n.get_global_rect().has_point(at):
		return null
	for i in range(n.get_child_count() - 1, -1, -1):
		var ch := n.get_child(i) as Control
		if ch != null and ch != hold_box:
			var hit := _ctl_at(ch, at)
			if hit != null:
				return hit
	return n


func _hold_text(c: Control, at: Vector2) -> String:
	if c == grid_area and main.displays.has(selected_slot): # a good on the shelf
		var i := _block_at(_cell_at(at - grid_area.global_position))
		if i >= 0:
			var b: Dictionary = main.displays[selected_slot]["blocks"][i]
			return _tip_item(b["key"])
	if c == inn_area: # a guest spot of the room: what the piece under the pointer adds, then the spot's night
		var cell := Vector2i(((at - inn_area.global_position - FRAME_IN) / BCELL).floor())
		if not Rect2i(Vector2i.ZERO, S.INN_GRID).has_point(cell) or main.inn_room_count() == 0:
			return ""
		var line := "이 자리 숙박비 %dG" % main.room_spot_fee(inn_room, cell.x / 2 + cell.y / 2 * 2)
		for b in main.inn_rooms[inn_room]["blocks"]:
			if cell in S.furn_cells(b):
				return "%s\n+%dG\n%s" % [S.FURNITURE[b["key"]]["name"], S.FURNITURE[b["key"]]["appeal"], line]
		return line
	if c == board_area: # a poster on the board
		var j = board_at.get(_board_cell(at - board_area.global_position))
		if j != null:
			return "%s\n%dG" % [S.job_title(j), int(j["bounty"])]
	while c != null:
		if str(c.get_meta("key", "")) != "": # an item cell
			return _tip_item(str(c.get_meta("key")))
		var t := str(c.get_meta("tip", ""))
		if t == "":
			t = c.get_tooltip(at - c.global_position)
		if t != "":
			return t
		c = c.get_parent() as Control
	return ""


# The little mark of a cold (얼음 매대) or hot (화염 매대) good, else null.
func _storage_mark(key: String) -> Texture2D:
	var st: String = S.PRODUCTS[key].get("storage", "") if S.PRODUCTS.has(key) else ""
	return _ui("hazard_cold") if st == "cold" else _ui("hazard_fire") if st == "hot" else null


# Sets the tip up for an item (rarity colour) and returns its name.
func _tip_item(key: String) -> String:
	tip_key = key
	tip_edge = _item_edge(key)
	for table in [S.PRODUCTS, S.MATERIALS, S.DISHES, S.FURNITURE, S.FEST_PARTS]:
		if table.has(key):
			return table[key]["name"]
	return key


# ---------- 연출: coins flying into the gold counter, chimes and fanfares ----------
# Lives on its own layer above the shop (so it plays with the panel closed) and only watches main's numbers.

const FX_TARGET := Vector2(30, 603)  # fallback until main has drawn its header


func _fx_target() -> Vector2: # the header's gold icon (fx_layer is main's child: same coordinates)
	return main.gold_icon_pos if main.gold_icon_pos != Vector2.ZERO else FX_TARGET
const FX_CFG := "user://fx.cfg"
const FX_RATE := 22050
const FX_GOLD := [Color(1.0, 0.84, 0.25), Color(1.0, 0.95, 0.6), Color(0.85, 0.6, 0.12)] # face, shine, rim
var fx_layer: Control
var fx_coins: Array = []   # {p, v, t, fly, spin, start}
var fx_texts: Array = []   # {text, p, t, life, col, size}
var fx_bits: Array = []    # sparkles {p, v, t, life, col}
var fx_last_wallet := -1.0
var fx_last_sales := 0.0
var fx_state := {}
var fx_players: Array = []
var fx_sounds := {}
var fx_sound_on := false  # off until the player turns it on (fx.cfg)
var fx_tick_cd := 0.0      # min gap between coin ticks
var fx_ding_cd := 0.0      # min gap between pick-up dings
var fx_combo := 0          # coins landed close together: each tick a little higher
var fx_combo_t := 0.0
var fx_msec := 0
var fx_inn_t := 0.0        # main's inn bounce timer last frame: a jump up = furniture just set down
# Pixel sheets rendered with pixelfx (MIT, github.com/patch-gg/pixelfx) at 15 fps: [frame size, columns, frames, pivot]
const FX_SHEETS := {
	"firework-burst": [Vector2(240, 248), 8, 55, Vector2(120, 100)],
	"soul-rise": [Vector2(96, 140), 9, 49, Vector2(48, 126)],
	"power-star": [Vector2(88, 84), 5, 24, Vector2(44, 76)],
}
const FX_TINTS := [Color.WHITE, Color(1.0, 0.9, 0.5), Color(0.6, 0.9, 1.0), Color(0.7, 1.0, 0.7)]
var fx_anims: Array = []   # {key, p, t (below 0 = not started), col}
var fx_tex := {}           # sheet textures, held here: one loaded inside draw is freed and shows as a white box
var fx_emblem := {}        # {tex, t}: the new rank's crest, big, over the guild
const FX_EMBLEM_LIFE := 3.0


func _fx_setup() -> void:
	fx_layer = Control.new()
	fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx_layer.position = Vector2(0, S.STRIP_TOP) # only the game strip: nothing spills over the detail panel
	fx_layer.size = Vector2(S.W, S.H - S.STRIP_TOP)
	fx_layer.clip_contents = true
	fx_layer.draw.connect(_fx_draw)
	fx_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for k in FX_SHEETS:
		fx_tex[k] = load("res://art/fx/%s.png" % k)
	main.add_child.call_deferred(fx_layer) # after the panel: drawn on top of everything
	var cfg := ConfigFile.new()
	if cfg.load(FX_CFG) == OK:
		fx_sound_on = bool(cfg.get_value("fx", "sound", false))
	fx_sounds = {
		"coin": _fx_bells([[1975.5, 0.0], [2637.0, 0.05]], 0.3, 18.0, 0.3), # the classic two-note coin
		"tick": _fx_bells([[2349.3, 0.0]], 0.12, 38.0, 0.2),
		"big": _fx_bells([[1046.5, 0.0], [1318.5, 0.06], [1568.0, 0.12], [2093.0, 0.18], [2637.0, 0.26]], 0.9, 6.0, 0.22),
		"fanfare": _fx_bells([[784.0, 0.0], [1046.5, 0.11], [1318.5, 0.22], [1568.0, 0.33], [2093.0, 0.5], [1568.0, 0.5]], 1.5, 3.5, 0.2),
		"ding": _fx_bells([[2093.0, 0.0], [4186.0, 0.0]], 0.35, 12.0, 0.16), # 띵: goods picked up
		"place": _fx_bells([[1318.5, 0.0], [1975.5, 0.05]], 0.3, 16.0, 0.2), # 톡: something set down
		"sparkle": _fx_bells([[2637.0, 0.0], [3136.0, 0.045], [3520.0, 0.09], [4186.0, 0.135]], 0.45, 14.0, 0.18),
		"knell": _fx_bells([[196.0, 0.0], [98.0, 0.0]], 1.8, 2.2, 0.3), # a member lost
		"thud": _fx_bells([[110.0, 0.0], [73.4, 0.05]], 0.3, 14.0, 0.45), # a failed job
	}
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.volume_db = -10.0
		add_child(p)
		fx_players.append(p)
	fx_msec = Time.get_ticks_msec()
	get_tree().process_frame.connect(_fx_tick)


# Bell tones: each note = a sine with a soft octave and twelfth, fast attack, exponential decay.
func _fx_bells(notes: Array, dur: float, decay: float, vol: float) -> AudioStreamWAV:
	var n := int(dur * FX_RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	for note in notes:
		var f: float = note[0]
		for i in range(int(note[1] * FX_RATE), n):
			var t: float = float(i) / FX_RATE - note[1]
			var env := exp(-decay * t) * minf(1.0, t * 500.0)
			s[i] += vol * env * (sin(TAU * f * t) + 0.3 * sin(TAU * 2.0 * f * t) + 0.12 * sin(TAU * 3.0 * f * t))
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		data.encode_s16(i * 2, int(clampf(s[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = FX_RATE
	w.data = data
	return w


func _fx_play(key: String, pitch := 1.0) -> void:
	if not fx_sound_on:
		return
	for p in fx_players:
		if not p.playing:
			p.stream = fx_sounds[key]
			p.pitch_scale = pitch
			p.play()
			return


func _fx_set_sound(on: bool) -> void:
	fx_sound_on = on
	var cfg := ConfigFile.new()
	cfg.set_value("fx", "sound", on)
	cfg.save(FX_CFG)


func _fx_snapshot() -> Dictionary:
	var rev := 0
	var ranks := 0
	for m in main.mercs:
		rev += 1 if m.get("revealed", true) else 0
		ranks += int(m["rank"])
	var blocks := {}
	var styles := {}
	for id in main.slot_ids():
		blocks[id] = main.displays[id]["blocks"].size() if main.displays.has(id) else 0
		styles[id] = main.displays[id]["style"] if main.displays.has(id) else 0
	var upg := {}
	for k in main.upgrades:
		upg[k] = int(main.upgrades[k]["level"])
	return {"grade": main.grade_version, "rank": main.rep_level(), "rev": rev, "ranks": ranks, "members": main.mercs.size(),
		"fallen": main.fallen.size(), "cleared": main.game_cleared, "blocks": blocks, "styles": styles, "upg": upg, "jobs": main.jobs.map(func(j): return j["id"])}


func _fx_tick() -> void:
	var now := Time.get_ticks_msec()
	var dt := minf((now - fx_msec) / 1000.0, 0.1)
	fx_msec = now
	# where sale money came from: a fresh "+NG" popup over a customer (popups are not saved, so the tag is harmless)
	var src := Vector2(-1, -1)
	for pp in main.popups:
		if not pp.has("fx"):
			pp["fx"] = true
			if pp.get("ding", false) and fx_ding_cd <= 0.0: # goods picked up: a clear little ding, at most every 0.15 s
				_fx_play("ding", randf_range(0.98, 1.04))
				fx_ding_cd = 0.15
			if str(pp["text"]).begins_with("+") and str(pp["text"]).contains("G"):
				src = pp["pos"]
			_fx_quest(pp)
	var inn_t: float = main.place_t.get("inn", 0.0)
	if inn_t > fx_inn_t: # main bounces the room itself; only the sound is ours
		_fx_play("place", randf_range(0.97, 1.05))
	fx_inn_t = inn_t
	if fx_last_wallet < 0.0: # first frame: no burst for the gold we started with
		fx_last_wallet = main.wallet
		fx_last_sales = main.stats["sales"]
		fx_state = _fx_snapshot()
		return
	# earnings (stats.sales) catch income even when an auto-order spends in the same frame; the wallet catches the rest
	var gain: float = maxf(main.stats["sales"] - fx_last_sales, main.wallet - fx_last_wallet)
	fx_last_wallet = main.wallet
	fx_last_sales = main.stats["sales"]
	if gain >= 1.0:
		_fx_gain(int(gain), src)
	_fx_milestones()
	_fx_step(dt)


func _fx_gain(g: int, src: Vector2) -> void:
	var big := g >= 100
	var from := src + Vector2(0, -16) if src.x >= 0 else _fx_target() + Vector2(randf_range(-140, -60), 60)
	var n := clampi(int(log(g + 1.0) * 2.0), 2, 12) + (10 if big else 0)
	for i in n:
		var a := randf_range(-PI * 0.9, -PI * 0.1)
		fx_coins.append({"p": from + Vector2(randf_range(-6, 6), randf_range(-3, 3)), "v": Vector2(cos(a), sin(a)) * randf_range(80, 210),
			"t": -i * 0.025, "fly": randf_range(0.3, 0.55), "spin": randf() * TAU, "start": Vector2.ZERO})
	var sum := g # gains close together add up in one number instead of piling on top of each other
	if not fx_texts.is_empty() and fx_texts[-1]["t"] < 0.6:
		sum += int(fx_texts.pop_back()["g"])
	var wide := sum >= 100
	fx_texts.append({"g": sum, "text": "+%dG" % sum, "p": _fx_target() + Vector2(-44, 48), "t": 0.0, "life": 1.2 if wide else 0.9,
		"col": Color(1.0, 0.9, 0.35) if wide else Color(1.0, 0.85, 0.45), "size": 18 if wide else 13})
	_fx_play("big" if big else "coin", randf_range(0.97, 1.04))
	if big:
		_fx_sparkle(from, 14, FX_GOLD[1])


func _fx_milestones() -> void:
	var now := _fx_snapshot()
	if now["fallen"] > fx_state["fallen"]: # their soul goes up where the portal is
		fx_anims.append({"key": "soul-rise", "p": S.PORTAL, "t": 0.0, "col": Color.WHITE})
		_fx_play("knell")
	if now["cleared"] and not fx_state["cleared"]: # the ending: a long show
		_fx_fireworks(14, 0.55)
		_fx_crest()
		_fx_play("fanfare")
	elif now["rank"] > fx_state["rank"]:
		_fx_fireworks(4, 0.45)
		_fx_crest()
		_fx_play("fanfare")
	elif now["grade"] > fx_state["grade"]:
		_fx_play("fanfare")
	elif now["ranks"] > fx_state["ranks"] or now["rev"] > fx_state["rev"] or now["members"] > fx_state["members"]:
		_fx_play("sparkle")
		_fx_sparkle(Vector2(S.W / 2.0, S.STRIP_TOP + 120.0), 22, Color(0.75, 0.65, 1.0))
		if now["members"] > fx_state["members"]: # a new member at the guild desk
			_fx_place(Rect2(S.DESK.position + Vector2(-4, -S.HERO_H), Vector2(S.DESK.size.x + 8, S.HERO_H + S.DESK.size.y)), false)
	# things newly set down in the shop: goods on a display, a better display design, furniture, a poster on the board
	var ids: Array = main.slot_ids()
	for id in now["blocks"]:
		var r: Rect2 = main.slot_rect(ids.find(id))
		if not fx_state["blocks"].has(id): # a whole new display (bought as an upgrade)
			_fx_place(r)
		elif now["blocks"][id] > fx_state["blocks"][id] or now["styles"][id] > fx_state["styles"][id]:
			_fx_place(r, now["styles"][id] > fx_state["styles"][id])
	for k in now["upg"]:
		if now["upg"][k] > fx_state["upg"].get(k, 0) and _fx_upg_rect(k).has_area():
			_fx_place(_fx_upg_rect(k))
	for i in now["jobs"].size():
		if not now["jobs"][i] in fx_state["jobs"]:
			var n := mini(i, S.BOARD_SHOWN)
			_fx_place(Rect2(S.BOARD.position + Vector2(3 + n * 18, 4), Vector2(16, S.BOARD.size.y - 8)))
	fx_state = now


# A returner's popup tells how the job went: ✗ = failed, honor + the sparkle face = a great success.
func _fx_quest(pp: Dictionary) -> void:
	var icon := str(pp.get("icon", ""))
	if icon.begins_with("mon_") and str(pp["text"]) == "✗":
		_fx_play("thud")
	elif icon == "ui_star":
		for c in main.customers:
			if c.get("type", "") == "returner" and c.get("emote", "") == "sparkle" and absf(c["x"] - pp["pos"].x) < 2.0:
				fx_anims.append({"key": "power-star", "p": Vector2(c["x"], S.STAND_Y - 40.0), "t": 0.0, "col": Color.WHITE})
				_fx_play("sparkle")
				return


func _fx_fireworks(n: int, gap: float) -> void:
	for i in n:
		fx_anims.append({"key": "firework-burst", "p": Vector2([180.0, 460.0, 300.0, 540.0, 100.0][i % 5], randf_range(420, 470)),
			"t": -i * gap, "col": FX_TINTS[i % FX_TINTS.size()]})


func _fx_crest() -> void:
	var tex: Texture2D = main.props.get("ui_rank_" + main.rank_name())
	if tex:
		fx_emblem = {"tex": tex, "t": 0.0}


# Where an upgrade shows up in the shop (empty = nothing to point at; new displays are caught by their slot).
func _fx_upg_rect(k: String) -> Rect2:
	var f2: float = S.F2_FEET
	match k:
		"workshop": return Rect2(S.WORKSHOP_X + 2, S.WORKSHOP_FEET - 26, 46, 26)
		"forge": return Rect2(S.WORKSHOP_X + 46, S.WORKSHOP_FEET - 20, 26, 20)
		"pub", "pub_tap", "pub_snack": return Rect2(S.PUB_X + 4, f2 - 42, 52, 42)
		"pub_bard": return Rect2(S.PUB_X + 58, f2 - 44, 24, 44)
		"pub_tables": return Rect2(main.pub_table_x(main.pub_tables() - 1) - 11, f2 - 18, 22, 18)
		"pub_chairs": return Rect2(main.pub_table_x(0) - 14, f2 - 20, main.pub_table_x(main.pub_tables() - 1) - main.pub_table_x(0) + 28, 20) # every table
		"cleaner", "toilet":
			return Rect2(S.DESK.position + Vector2(-4, -20), S.DESK.size + Vector2(8, 20))
	return Rect2()


# A short "just placed" beat (under a second): sparkles and a soft click.
func _fx_place(r: Rect2, big := false) -> void:
	_fx_sparkle(r.get_center(), 16 if big else 9, Color(1.0, 0.95, 0.7))
	_fx_play("sparkle" if big else "place", randf_range(0.97, 1.05))


func _fx_sparkle(at: Vector2, n: int, col: Color) -> void:
	for i in n:
		var a := randf() * TAU
		fx_bits.append({"p": at, "v": Vector2(cos(a), sin(a)) * randf_range(40, 150), "t": 0.0, "life": randf_range(0.4, 0.8), "col": col})


func _fx_step(dt: float) -> void:
	var active := not (fx_coins.is_empty() and fx_texts.is_empty() and fx_bits.is_empty()) or not (fx_anims.is_empty() and fx_emblem.is_empty())
	for a in fx_anims:
		a["t"] += dt
	fx_anims = fx_anims.filter(func(a): return a["t"] < FX_SHEETS[a["key"]][2] / 15.0)
	if not fx_emblem.is_empty():
		fx_emblem["t"] += dt
		if fx_emblem["t"] >= FX_EMBLEM_LIFE:
			fx_emblem = {}
	fx_tick_cd -= dt
	fx_ding_cd -= dt
	fx_combo_t -= dt
	if fx_combo_t <= 0.0:
		fx_combo = 0
	for c in fx_coins:
		c["t"] += dt
		c["spin"] += dt * 14.0
		if c["t"] < 0.0:
			continue
		if c["t"] < c["fly"]: # burst out under gravity
			c["v"].y += 520.0 * dt
			c["p"] += c["v"] * dt
			c["start"] = c["p"]
		else: # then pulled into the gold counter, faster and faster
			var u := clampf((c["t"] - c["fly"]) / 0.4, 0.0, 1.0)
			c["p"] = c["start"].lerp(_fx_target(), u * u) + Vector2(0, -40.0 * sin(u * PI) * (1.0 - u))
			if u >= 1.0:
				c["done"] = true
				fx_combo += 1
				fx_combo_t = 0.4
				if fx_tick_cd <= 0.0: # 찰랑: each landing a step higher while the coins keep coming
					_fx_play("tick", minf(0.9 + 0.05 * fx_combo, 1.6) * randf_range(0.98, 1.02))
					fx_tick_cd = 0.04
				if randf() < 0.5:
					_fx_sparkle(_fx_target(), 2, FX_GOLD[1])
	fx_coins = fx_coins.filter(func(c): return not c.has("done"))
	for t in fx_texts:
		t["t"] += dt
	fx_texts = fx_texts.filter(func(t): return t["t"] < t["life"])
	for b in fx_bits:
		b["t"] += dt
		b["v"] *= 1.0 - 3.0 * dt
		b["p"] += b["v"] * dt
	fx_bits = fx_bits.filter(func(b): return b["t"] < b["life"])
	if active:
		fx_layer.queue_redraw()


func _fx_draw() -> void:
	fx_layer.draw_set_transform(-fx_layer.position) # everything below is in main's coords
	for a in fx_anims:
		if a["t"] < 0.0:
			continue
		var sh: Array = FX_SHEETS[a["key"]]
		var i := mini(int(a["t"] * 15.0), sh[2] - 1)
		var cell: Vector2 = Vector2(i % int(sh[1]), i / int(sh[1])) * sh[0]
		fx_layer.draw_texture_rect_region(fx_tex[a["key"]], Rect2((a["p"] - sh[3]).round(), sh[0]), Rect2(cell, sh[0]), a["col"])
	if not fx_emblem.is_empty(): # pops in, holds, fades
		var u: float = fx_emblem["t"] / FX_EMBLEM_LIFE
		var tex: Texture2D = fx_emblem["tex"]
		var big := tex.get_size() * (64.0 / maxf(tex.get_width(), tex.get_height())) * (1.0 + 0.35 * maxf(0.0, 1.0 - u * 8.0))
		fx_layer.draw_texture_rect(tex, Rect2(Vector2(S.W / 2.0, S.STRIP_TOP + 70.0) - big / 2.0, big), false, Color(1, 1, 1, 1.0 - maxf(0.0, u - 0.8) * 5.0))
	for b in fx_bits:
		var a: float = 1.0 - b["t"] / b["life"]
		var c: Color = b["col"]
		fx_layer.draw_rect(Rect2(b["p"].round() - Vector2(1, 1), Vector2(2, 2)), Color(c.r, c.g, c.b, a))
		if a > 0.6: # little cross for the first moments
			fx_layer.draw_rect(Rect2(b["p"].round() - Vector2(2, 0), Vector2(4, 1)), Color(1, 1, 1, a * 0.6))
	for c in fx_coins:
		if c["t"] < 0.0:
			continue
		var w := roundf(maxf(absf(cos(c["spin"])) * 9.0, 2.0)) # spinning coin: width swings 2..9 px, 9 px tall
		var p: Vector2 = c["p"].round()
		fx_layer.draw_rect(Rect2(p - Vector2(w / 2.0, 4.5), Vector2(w, 9)), FX_GOLD[2]) # rim
		fx_layer.draw_rect(Rect2(p - Vector2(w / 2.0 - 1.0, 3.5), Vector2(maxf(w - 2.0, 1.0), 7)), FX_GOLD[0]) # face
		if w > 4.0:
			fx_layer.draw_rect(Rect2(p - Vector2(w / 2.0 - 2.0, 2.5), Vector2(1, 3)), FX_GOLD[1]) # shine
			fx_layer.draw_rect(Rect2(p + Vector2(-0.5, -1.5), Vector2(1, 3)), FX_GOLD[2]) # stamp
	var font := fx_layer.get_theme_default_font()
	for t in fx_texts:
		var u: float = t["t"] / t["life"]
		var pop := 1.0 + 0.4 * maxf(0.0, 1.0 - u * 6.0) # pops big, settles
		var size := int(t["size"] * pop)
		var pos: Vector2 = t["p"] + Vector2(0, -26.0 * u)
		var col: Color = t["col"]
		col.a = 1.0 - maxf(0.0, u - 0.6) / 0.4
		fx_layer.draw_string_outline(font, pos, t["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Color(0.25, 0.12, 0.0, col.a))
		fx_layer.draw_string(font, pos, t["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
