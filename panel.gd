extends PanelContainer
# Detail panel that opens above the guild strip: ordering, loot buying, workshop, map, upgrades, stats.
# Reads and calls into main.gd.

var main # main.gd instance
var S # main.gd script, for its constants and static funcs
var order_rows := {}      # product -> inventory slot
var order_sel := ""
var trophy_rows := {}        # 창고 [트로피]: trophy id or "relic:<monster>" -> its card
var order_pane := {}
var upgrade_buttons := {} # upgrade -> Button (node in the tree)
var upgrade_area: Control
var upgrade_pane := {}    # the guild tree's info side (an _inv_split)
var selected_upgrade := "shelf"
var stat := {}            # 정보 tab: name -> the number's Label
var audit_ui := {}        # 영수증 승급: "head" and one text per goal toward the next guild rank (all full = promoted at once)
const RARITY_FILL := Color(0.0, 0.0, 0.0, 0.38) # inside a rarity frame: a bit darker than around it
const AUDIT_ITEMS := [["sold", "판매", "판매한 물건"], ["jobs", "의뢰", "성공한 의뢰"], ["pub", "호프", "호프 손님"], ["clean", "청결", "청결 (마감 때 청결 평균)"], ["dragon", "용의 둥지", "용의 둥지 지역 등급"], ["branch", "지부", "지부"]] # [key, short name, tip]
var top_cells: Array = [] # 영수증 많이 팔린 것: {cell, pic, n, frame}
var guild_label: Label
var guild_cards := []     # 영수증: the 승급 and 기록 cards, shown with today only
var mat_labels := {}      # material -> inventory slot
var store_cat := "shelf"     # 창고 sub-tab: "shelf" 진열, "mat" 매입, "pub" 생산
var mat_pane := {}
var craft_rows := {}      # product -> inventory slot
var craft_cat := ""       # 제작 sub-tab: "" 전체, "0".."2" = that grade
const CRAFT_CATS := [["", "전체"], ["0", "일반"], ["1", "고급"], ["2", "희귀"]] # by grade = the cards' edge colour (S.RARITY_NAMES)
const GEAR_NAMES := {"weapon": "무기", "armor": "갑옷", "trinket": "장신구"}
const CELL_MARK := Color(0.85, 0.75, 0.55) # the little squares on a card: shelf cells it takes
const ITEM_DESC := { # the hover / long-press tip of an item
	"herb": "상처에 바르는 흔한 풀", "bread": "오래 가는 딱딱한 빵", "scroll": "위험할 때 길드로 돌아오는 주문", "torch": "어두운 길을 밝혀요",
	"rope": "절벽과 갱도에서 필수", "antidote": "독을 풀어 줘요", "map": "던전의 길이 그려져 있어요", "tent": "먼 길에서 밤을 지내요",
	"potion": "의뢰에 함께 보내요", "potion2": "의뢰에 함께 보내요", "potion3": "의뢰에 함께 보내요",
	"stamina": "의뢰에 함께 보내요", "stamina2": "의뢰에 함께 보내요", "stamina3": "의뢰에 함께 보내요",
	"elixir_meadow": "의뢰에 함께 보내요", "elixir_forest": "의뢰에 함께 보내요", "elixir_mine": "의뢰에 함께 보내요",
	"elixir_snow": "의뢰에 함께 보내요", "elixir_dragon": "의뢰에 함께 보내요",
	"frost": "녹지 않는 얼음 결정", "armor": "길드원 체력이 올라요", "armor2": "길드원 체력이 올라요", "armor3": "길드원 체력이 올라요",
	"sword": "길드원 공격력이 올라요", "sword2": "길드원 공격력이 올라요", "sword3": "길드원 공격력이 올라요",
	"ring": "길드원 공속이 올라요", "ring2": "길드원 공속이 올라요", "ring3": "길드원 공속이 올라요",
	"barley": "맥주의 재료", "honey": "달콤한 술의 재료", "water": "맑은 샘물", "hops": "쌉쌀한 향", "grape": "새콤한 한 송이", "milk": "갓 짠 우유",
	"salve": "약초를 졸인 연고", "sandwich": "고기를 넣은 든든한 끼니", "scroll2": "더 확실한 귀환 주문", "torch2": "밤새 꺼지지 않아요",
	"rope2": "가죽으로 꼬아 질겨요", "antidote2": "어떤 독이든 풀어요", "map2": "함정까지 보여 줘요", "tent2": "눈보라에도 따뜻해요",
	"wildherb": "들판에 자라는 약초", "pelt": "질긴 늑대 가죽", "ore": "장비를 벼리는 광석", "gem": "다듬지 않은 보석", "ice": "차가운 기운 덩어리",
	"scale": "불에도 타지 않는 비늘", "jelly": "말랑한 슬라임 조각", "meat": "누린내 나는 고기", "mushroom": "어둠에서 자란 버섯", "tail": "귀한 별미",
	"pudding": "말랑하고 달콤해요", "stew": "뜨끈한 고기 국물", "saute": "고소한 버섯 향", "shaved": "설산 얼음을 갈았어요", "steak": "호프 최고의 접시",
	"beer": "거품 가득한 한 잔", "mead": "꿀로 빚은 술", "icewine": "시원하게 얼린 술", "firebrew": "목이 타오르는 독주",
	"bed_straw": "푹신하진 않아요", "bed_wood": "튼튼한 침대", "bed_feather": "구름 같은 잠자리", "bed_dragon": "영웅이 꿈꾸는 침대",
	"deco_plant": "방에 생기를", "deco_candle": "은은한 불빛", "deco_rug": "발이 따뜻해요", "deco_painting": "고향 풍경", "deco_trophy": "사냥의 자랑",
	"deco_lamp": "원석으로 빛나요", "deco_scale": "용을 잡은 증표",
	"deco_leaf": "싱싱한 잎을 깔아요", "deco_fur": "포근한 깔개", "deco_iron": "묵직한 쟁반", "deco_gem": "반짝이는 접시", "deco_ice": "끝까지 시원해요", "deco_dragon": "접시부터 전설",
}
const STAT_BARS := [["hp", "체력", Color(0.85, 0.25, 0.22)], ["atk", "공격력", Color(0.95, 0.55, 0.2)], ["spd", "공속", Color(0.45, 0.75, 1.0)]]
var craft_sel := ""           # "" = nothing touched: the info pane stays empty
var craft_pane := {}
var craft_status: Label
var region_info: Label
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
	tabs.add_child(_branch_tab())
	tabs.add_child(_merc_tab())
	tabs.add_child(_dish_tab())
	tabs.add_child(_upgrade_tab())
	receipt_tab = _receipt_tab()
	tabs.add_child(receipt_tab)
	event_tab = _event_tab()
	tabs.add_child(event_tab)
	tabs.add_child(_todo_tab())
	refresh()


# Tabs with nothing open yet stay out of the tab row (order kept, no gaps); a hidden current tab falls back to the first shown.
# On a branch's screen (main.view) only 지부 and 길드원 are shown; at the main guild 지부 is the one left out.
func _refresh_tab_shown() -> void:
	var away: bool = main.view != ""
	var hide := {"제작": main.lv("workshop") == 0, "요리": not main.can_cook(), "게시": true, "지부": true}
	for i in tabs.get_tab_count():
		var nm: String = tabs.get_tab_control(i).name
		var h: bool = not nm in ["지부", "길드원"] if away else hide.get(nm, false)
		if tabs.is_tab_hidden(i) != h:
			tabs.set_tab_hidden(i, h)
	if tabs.is_tab_hidden(tabs.current_tab):
		for i in tabs.get_tab_count():
			if not tabs.is_tab_hidden(i):
				tabs.current_tab = i
				break


# main switched screens (the guild name in the top band): a branch's screen opens on its 지부 tab.
func on_view_changed() -> void:
	branch_pick = ""
	_refresh_tab_shown()
	if main.view != "":
		for i in tabs.get_tab_count():
			if tabs.get_tab_title(i) == "지부":
				tabs.current_tab = i


# The branch's lodge was tapped on its screen: the panel opens on the 지부 tab.
func show_branch(_r: String) -> void:
	_refresh_tab_shown()
	main._chip_pressed("지부")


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


func _scroll(title: String, content: Control) -> Control:
	var sc := ScrollContainer.new()
	sc.name = title
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(content)
	return sc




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
	inv["shelf"] = _chip(body, "shelf", "진열 중 / 매대에 들어가는 수")
	inv["sold_day"] = _chip(body, "box", "오늘 판 수")
	inv["sold_all"] = _chip(body, "box", "지금까지 판 수")
	inv["pos_first"] = _chip(body, "shelf", "매대에 놓아야 할증을 붙일 수 있어요 (진열 탭)") # not on a shelf yet
	inv["pos_first"].text = "→ 할증"
	inv["where"] = _pane_text(body)
	var up := Label.new() # the night price over the base: (+N), light blue
	up.add_theme_color_override("font_color", NIGHT_COL)
	inv["price"].get_parent().add_child(up)
	inv["price_up"] = up
	inv["pos_night"] = _foot_button(inv["foot"], "할증", true)
	inv["pos_night"].icon = _ui("moon")
	inv["pos_night"].pressed.connect(func():
		var at: Array = main.block_of(order_sel)
		if not at.is_empty():
			main.toggle_night(at[0], at[1]))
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
	var at: Array = main.block_of(k) # its shelf block carries the price tags
	var b = main.displays[at[0]]["blocks"][at[1]] if not at.is_empty() else null
	var tagged: bool = b != null and b.get("night", false)
	var cap: int = S.markup_cap()
	var off: bool = b == null or (not tagged and main.night_tags() >= cap) # full: only the tagged ones can let go
	var bt: Button = p["pos_night"]
	bt.text = "할증 %d/%d" % [cap - main.night_tags(), cap] # tags left
	bt.tooltip_text = "밤에 %d%% 더 잘 팔려요" % S.markup_pct() + (" · 할증 목록이 찼어요" if b != null and off else "")
	bt.set_pressed_no_signal(tagged)
	bt.modulate.a = 0.45 if off else 1.0
	if bt.disabled != off:
		bt.disabled = off
	bt.visible = S.PRODUCTS[k]["storage"] != "pub" # 호프 supplies are never shelved
	var pub: bool = S.PRODUCTS[k]["storage"] == "pub"
	p["pos_first"].get_parent().visible = ok and b == null and not pub
	p["shelf"].get_parent().get_child(0).texture = _ui("box" if pub else "shelf")
	p["shelf"].get_parent().tooltip_text = "창고에 있는 수 (호프에서 바로 써요)" if pub else "진열 중 / 매대에 들어가는 수"
	_pane_head(p, _icon(k), S.PRODUCTS[k]["name"], "", not ok, S.RARITY_COLORS[S.product_rarity(k)])
	var base: int = main.base_price(k)
	p["price"].text = "%d" % base # the base price, and what the night tag adds
	p["price_up"].visible = false # the night tag no longer changes the price
	p["price"].get_parent().tooltip_text = "원래가"
	p["price"].get_parent().visible = ok
	p["shelf"].get_parent().visible = false # auto-order keeps the shelves: the count says little here
	p["sold_day"].get_parent().visible = ok
	p["sold_all"].get_parent().visible = ok
	p["sold_day"].text = "오늘 %d개" % int(main.today["sold"].get(k, [0, 0])[0])
	p["sold_all"].text = "누적 %d개" % int(main.sold_total.get(k, 0))
	p["shelf"].text = ("창고 %d" % main.backroom.get(k, 0)) if S.PRODUCTS[k]["storage"] == "pub" else "진열 %d/%d" % [main.stock[k], main.capacity(k)]
	p["foot"].visible = ok
	var st: String = S.PRODUCTS[k]["storage"]
	if not ok:
		p["where"].text = ("업그레이드에서 %s을(를) 사면 열려요" % S.STORAGE_NAMES[st]) if st != "shelf" and main.lv(st) == 0 else ("길드 %s급이 되거나 거래처를 넓히면 열려요" % S.GUILD_RANKS[S.PRODUCTS[k].get("tier", 0)])
	else:
		p["where"].text = ""
	p["auto"].set_pressed_no_signal(main.order_settings[k]["auto"])


# Where a material drops: the first region whose loot has it ("" = none).
func _mat_region(m: String) -> String:
	for r in S.REGIONS:
		if S.REGIONS[r]["loot"].has(m):
			return r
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
	for key in S.RECIPES.keys() + S.UPGRADED.keys() + S.FURNITURE.keys():
		var k: String = key
		craft_rows[k] = _card_button(inv["grid"], func(b): _draw_craft_card(b, k), func(): craft_sel = k)
		craft_rows[k].set_meta("tip", S.FURNITURE[k]["name"] if S.FURNITURE.has(k) else _thing_name(k))
	for cat in CRAFT_CATS: # like the 진열 shelf buttons
		var ck: String = cat[0]
		var cb := _sub_button(cat[1])
		cb.set_meta("cat", ck)
		cb.pressed.connect(func(): craft_cat = ck; craft_sel = "") # a new tab opens on its first item
		inv["bar"].add_child(cb)
	var body: VBoxContainer = inv["body"]
	var fxv := VBoxContainer.new() # a potion's effect (furniture: 매력도): a 창고-style row under a line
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
	var b := _foot_button(parent, text, true)
	b.icon = _ui("auto")
	b.toggled.connect(on_toggle)
	return b


# The foot the auto-making tabs share (제작, 요리): priority 1..5 over the [자동 …] toggle. Paint it with _prio_paint.
func _auto_foot(inv: Dictionary, text: String, on_auto: Callable, on_prio: Callable) -> void:
	inv["auto"] = _auto_toggle(inv["foot"], text, on_auto)
	var prow := HBoxContainer.new() # the picked one filled with its colour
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
	inv["prio_seen"] = 0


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
		for st in ["normal", "hover", "pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(st, sb)
		var fc := Color(0.1, 0.08, 0.05) if on else Color(col, 0.7)
		for st in ["font_color", "font_hover_color", "font_pressed_color"]:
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
	var furn: bool = S.FURNITURE.has(k)
	_card_icon(b, _furn_tex(k) if furn else _icon(k), S.RARITY_COLORS[_craft_rarity(k)], known)
	if not known:
		return
	if furn:
		var fu: Dictionary = S.FURNITURE[k]
		b.draw_string(get_theme_default_font(), Vector2(40, 16), fu["name"], HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 44, 12, Color.WHITE)
		var have: int = main.furniture.get(k, 0)
		_draw_segs(b, Vector2(40, 33), [["box", "%d" % have, Color.WHITE if have > 0 else EMPTY_COL], ["up", "%d" % fu["appeal"], GOLD_COL]])
		_draw_craft_bar(b, k)
		return
	var nm: String = S.PRODUCTS[k]["name"]
	b.draw_string(get_theme_default_font(), Vector2(40, 16), nm, HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 44, 12, Color.WHITE)
	var n: int = main.stock.get(k, 0) + main.backroom.get(k, 0)
	_draw_segs(b, Vector2(40, 33), [["box", "%d" % n, Color.WHITE if n > 0 else EMPTY_COL], ["gold", "%d" % main.base_price(k), GOLD_COL]])
	_draw_prio(b, int(main.craft_settings[k]["prio"]), main.craft_settings[k]["auto"])
	_draw_craft_bar(b, k)


func _craft_known(k: String) -> bool:
	return main.furniture_open(k) if S.FURNITURE.has(k) else main.unlocked(k)


func _craft_rarity(k: String) -> int:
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
		var u: Dictionary = S.FURNITURE[k] if S.FURNITURE.has(k) else S.UPGRADED[k]
		for b in u["base"]:
			out[b] = [main.backroom.get(b, 0), u["base"][b], S.PRODUCTS[b]["name"] + " (보유)"]
		for m in u["mats"]:
			out[m] = [main.materials.get(m, 0), u["mats"][m], S.MATERIALS[m]["name"]]
	return out


# A potion's one effect, the same everywhere: [icon, "생존률 +20%"] ([] = not a potion).
# 체력 물약 = 생존률 added (약제학 included), 스테미너 = job time saved, 엘릭서 = its region's 클리어률.
func _potion_fx(k: String) -> Array:
	if k in S.POTION_TIERS:
		return [_ui("hp"), "생존률 +%d%%" % int(round(S.POTION_SURVIVE[k] * (1.0 + 0.3 * main.rlv("potion")) * 100))]
	if S.STAMINA.has(k):
		return [_ui("clock"), "의뢰 시간 -%d%%" % int(round(S.STAMINA[k] * 100))]
	for r in S.HAZARD:
		if S.HAZARD[r] == k:
			return [_region_tex(r), "클리어률 +%d%%" % int(S.HAZARD_PENALTY * 100)]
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
	var furn: bool = S.FURNITURE.has(k)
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


# The pane for a piece of furniture: what it takes, its 매력도 and [만들기].
func _refresh_craft_furn(p: Dictionary, k: String) -> void:
	var fu: Dictionary = S.FURNITURE[k]
	var known: bool = _craft_known(k)
	_pane_head(p, _furn_tex(k), fu["name"], "", not known, S.RARITY_COLORS[fu["grade"]])
	for key in ["sig", "where"]:
		p[key].visible = false
	p["price"].get_parent().visible = false
	p["stars"].get_parent().visible = false
	p["fx"].get_parent().get_parent().visible = known
	p["fx"].get_parent().get_child(0).texture = _ui("emote_love")
	p["fx"].text = "매력도 %d" % fu["appeal"]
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
var map_side := ""                 # "" = region / request, a region key = its branch
var hall_box: VBoxContainer        # 지도 tab right side: a branch's deliveries
var hall_seen := ""
var branch_pick := ""       # "<region>:<i>" = that member picked (X calls them back), "<region>:+" = choosing who to send
var branch_box: VBoxContainer # the 지부 tab
var branch_seen := ""
var region_view: VBoxContainer
var region_title: Label
var region_grade: Label
var region_bar: ProgressBar
var rtree_head: Label
var rnode_buttons := {}       # region node -> Button (업그레이드 탭 > 지역)
var rnode_pane := {}          # the region tree's info side
var rnode_area: Control
var selected_rnode := "visit"
var upg_region := "meadow"    # region whose tree the 지역 page shows
var upg_region_buttons := {}  # region -> Button
var honor_label: Label         # 연구 tab head: 명예 held
var upg_pages := []           # [길드 관리 page, 지역 page, 연금실 page]
var upg_sub := []             # the sub buttons, same order
var lab_area: Control
var lab_buttons := {}         # research key -> node button (+ "bar" meta)
var lab_pane := {}
var lab_sel := "train"
var region_badge: TextureRect
var region_pic: TextureRect   # the region's little icon, before its name
var region_people: HFlowContainer # the region's monsters, as framed pictures
var region_visitors: HFlowContainer # ... and who comes from there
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
	lsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	map_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lsc.add_child(map_list)
	_map_frame(box).add_child(lsc)

	var side := VBoxContainer.new() # the picked region's details, or the picked request's choices
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.size_flags_vertical = Control.SIZE_EXPAND_FILL
	region_view = VBoxContainer.new()
	region_view.add_theme_constant_override("separation", 6)
	side.add_child(region_view)
	mini_map = Control.new()
	mini_map.custom_minimum_size = Vector2(MINI_SIZE.x, MINI_H)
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
	grow.add_child(region_badge)
	region_grade = Label.new() # the grade as a letter, only while its badge art is missing
	region_grade.add_theme_font_size_override("font_size", 11)
	grow.add_child(region_grade)
	region_bar = ProgressBar.new()
	region_bar.show_percentage = false
	region_bar.custom_minimum_size = Vector2(MAP_BAR_W, 8) # as short as the list's gauges
	region_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	region_bar.add_theme_stylebox_override("background", _flat(Color(0.3, 0.25, 0.19), Color(0.5, 0.4, 0.26), 1, 2)) # seen on the dark pane even when empty
	region_bar.add_theme_stylebox_override("fill", _flat(Color(1.0, 0.8, 0.3), Color(1.0, 0.8, 0.3), 0, 2))
	grow.add_child(region_bar)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grow.add_child(gap)
	region_surv = _chip(grow, "skull", "생존률: 크게 다쳤을 때 살아 돌아올 확률 (체력 물약이 올려요)")
	region_surv.get_parent().get_child(0).texture = _skull_tex()
	region_far = _chip(grow, "clock")
	region_action = Button.new() # where 생존 and 거리 are on an open region: 명예 star + price
	region_action.focus_mode = Control.FOCUS_NONE
	region_action.add_theme_font_size_override("font_size", 12)
	for st in ["normal", "hover", "pressed", "disabled"]: # no taller than the line
		var sb := _flat(Color(0.4, 0.3, 0.12) if st != "disabled" else Color(0.2, 0.17, 0.14), Color(1.0, 0.85, 0.3) if st != "disabled" else Color(0.45, 0.38, 0.3), 1, 0)
		sb.content_margin_left = 6
		sb.content_margin_right = 6
		region_action.add_theme_stylebox_override(st, sb)
	region_action.pressed.connect(func(): main.unlock_region(selected_region))
	grow.add_child(region_action)
	region_info = Label.new() # the region in two lines
	region_info.add_theme_font_size_override("font_size", 12)
	region_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	region_info.add_theme_color_override("font_color", Color(0.85, 0.8, 0.72))
	var air := MarginContainer.new()
	air.add_theme_constant_override("margin_top", 4)
	air.add_theme_constant_override("margin_bottom", 4)
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", _flat(Color(0, 0, 0, 0.35), Color(1.0, 0.85, 0.5, 0.3), 1, 6))
	plate.add_child(region_info)
	air.add_child(plate)
	region_view.add_child(air)
	var folk := HBoxContainer.new() # who comes from here | what they bring back
	folk.add_theme_constant_override("separation", 8)
	region_view.add_child(folk)
	region_visitors = _region_row("모험가", folk)
	folk.add_child(VSeparator.new())
	region_icons = _region_row("전리품", folk)
	region_people = _region_row("몬스터")
	map_offer_box = VBoxContainer.new()
	map_offer_box.size_flags_vertical = Control.SIZE_EXPAND_FILL # the request card takes the whole height
	side.add_child(map_offer_box)
	hall_box = VBoxContainer.new()
	hall_box.add_theme_constant_override("separation", 6)
	side.add_child(hall_box)

	var sc := ScrollContainer.new()
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.add_child(side)
	var right := _map_frame(box)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_child(sc)
	return box


# A 지도 tab frame: the same stitched box as the 진열 card bag.
func _map_frame(parent: Control, pad := 8) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", _art_box("inv_bg", INV_BG_MARGINS, pad,
		_flat(Color(0.13, 0.09, 0.07), Color(0.38, 0.26, 0.15), 3, 6)))
	parent.add_child(pc)
	return pc


const ROW_TINT := {"region": Color(0.26, 0.18, 0.09), "sub": Color(0.15, 0.13, 0.11), "job": Color(0.22, 0.13, 0.1),
	"garrison": Color(0.11, 0.18, 0.13)} # one tone per kind of row
const TREE_STEP := 8.0 # the 지도 list indents this much per level, with an ㄴ line


# One row of the region list. With on_pick the whole row is a target (frame, brighter, lights up on hover);
# without it the row only shows something (no frame, dim). level 1, 2 = under a region, drawn as ㄴ, ㄴㄴ.
# off = can be picked but not in use yet (a locked region): dark, grey edge, dim contents.
func _list_row(level: int, kind: String, picked: bool, on_pick := Callable(), off := false, into: Control = null) -> HBoxContainer:
	var live := on_pick.is_valid()
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(0, 26)
	var tint: Color = ROW_TINT[kind]
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.4, 0.3, 0.12) if picked else Color(0.09, 0.08, 0.07) if off else tint.lightened(0.08) if live else Color(tint.darkened(0.45), 0.6)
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
const MINI_H := 60.0  # how much of its height shows ...
const MINI_TOP := 16.0 # ... starting here (the markers sit between 22 and 50)
const MINI_SPOTS := {"meadow": Vector2(66, 46), "forest": Vector2(124, 38), "mine": Vector2(182, 50),
	"snow": Vector2(240, 36), "dragon": Vector2(300, 44)} # guild at the left edge, farther = more to the right


func _draw_mini() -> void:
	var c := mini_map
	var font := get_theme_default_font()
	var base := _ui("map_base")
	var art: bool = base != null and base.get_size() == MINI_SIZE # plain ground until the wide pictures exist
	c.draw_set_transform(Vector2(0, -MINI_TOP))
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
		if (e.position + Vector2(0, MINI_TOP)).distance_to(MINI_SPOTS[k]) <= 28.0:
			selected_region = k
			map_side = ""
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
		map_side = ""
		map_offer_mode = false)
	return b


# Opens 지도 with the region of a waiting request unfolded. For main's 새 의뢰 chip.
func show_offers() -> void:
	var list: Array = main.job_offers
	if not list.is_empty():
		selected_region = main.job_region(list[0])
		map_fold[selected_region] = true
	map_side = ""
	map_offer_mode = false
	main._chip_pressed("의뢰")



# Left: the regions in order; under an unfolded one its requests (new and posted) and branch, then the hall of fame.
func _refresh_map_list() -> void:
	var offers: Array = main.job_offers + main.jobs # a posted one stays listed, to be changed on the same card
	var ids: Array = offers.map(func(o): return o["id"])
	if map_offer_mode and not offer_sel in ids:
		map_offer_mode = false
	var key := "%s|%s|%s|%s|%s|%s|%s|%s|%d" % [map_side, str(main.garrison.keys()), str(map_fold), ",".join(main.deep_regions), ",".join(main.unlocked_regions), ",".join(ids.map(func(i): return str(i))), selected_region, map_offer_mode, offer_sel]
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
			var h := _list_row(0, "region", not map_offer_mode and k == selected_region and map_side == "", func():
				if open:
					map_fold[rk] = not map_fold.get(rk, false) # tap again to fold
				selected_region = rk
				map_side = ""
				map_offer_mode = false, not open and not main.region_ready(k))
			h.get_parent().custom_minimum_size.y = 40 # a region is a two-line row: told apart from its hunts
			h.add_child(_ignore(_pic(_region_tex(k)))) # region | name, count | grade flag or lock | gauge (fixed columns on the right)
			var nm := Label.new()
			nm.text = S.REGIONS[k]["name"]
			nm.add_theme_color_override("font_color", Color(1, 0.95, 0.85) if open or main.region_ready(k) else Color(0.62, 0.6, 0.57))
			h.add_child(_ignore(nm))
			var here: Array = offers.filter(func(o): return main.job_region(o) == rk)
			here.sort_custom(func(a, b): return a["id"] < b["id"] if a.has("state") == b.has("state") else b.has("state")) # new ones first
			var fresh: Array = here.filter(func(o): return o.get("new", false)) # not looked at yet
			_count_badge(h, fresh.size()) # seen even while folded
			var gap := Control.new()
			gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(_ignore(gap))
			var bar := ProgressBar.new()
			bar.show_percentage = false
			bar.custom_minimum_size = Vector2(MAP_BAR_W, 6)
			bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			bar.modulate.a = 1.0 if open else 0.0 # keeps its room so the columns stay put
			var gcell := CenterContainer.new() # conquest grade flag; a lock button while closed
			gcell.custom_minimum_size = Vector2(MAP_GRADE_W, 16)
			var badge := Label.new()
			badge.custom_minimum_size = Vector2(16, 0)
			badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			badge.add_theme_color_override("font_color", Color(0.12, 0.08, 0.04))
			var bsb := StyleBoxFlat.new()
			bsb.set_corner_radius_all(2)
			badge.add_theme_stylebox_override("normal", bsb)
			var gpic := _pic(null)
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
			if not k in main.deep_regions: # deep monsters not open yet: a dim row each
				for m in S.MONSTERS:
					if S.MONSTERS[m]["region"] == k and S.MONSTERS[m].get("deep", false):
						var lh := _list_row(1, "job", false)
						lh.add_child(_ignore(_pic(_ui("lock"))))
						var ln := Label.new()
						ln.text = "???"
						ln.size_flags_horizontal = Control.SIZE_EXPAND_FILL
						lh.add_child(_ignore(ln))
						lh.get_parent().tooltip_text = "%s급 정복 시 열림" % S.GRADES[S.DEEP_GRADE]
			if main.garrison_open(k): # top grade: the garrison's regular deliveries
				var gh := _list_row(1, "garrison", map_side == rk, func():
					selected_region = rk
					map_side = rk
					map_offer_mode = false)
				gh.add_child(_ignore(_pic(_ui("cart"))))
				var gn := Label.new()
				gn.text = "지부"
				gn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				gh.add_child(_ignore(gn))
				for gi in S.GARRISON[k].size():
					var gd: Dictionary = S.GARRISON[k][gi]
					var gp := _frame_cell(gh, _icon(gd["product"]), _item_edge(gd["product"]), "", 22.0)
					gp.modulate = Color.WHITE if main.garrison_on(k, gi) else Color(1, 1, 1, 0.35) # lit = delivering
					_ignore(gp)
				_map_pad(gh)
				gh.get_parent().tooltip_text = "정기 납품: 창고에서 실어 보내고 돈을 받아요"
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
const MAP_GRADE_W := 18.0 # 지도 list: the grade column ...


# Sub rows keep their counts in the region rows' count column: room for the gauge and the grade.
func _map_pad(h: HBoxContainer) -> void:
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(MAP_BAR_W + MAP_GRADE_W + 8, 0)
	h.add_child(_ignore(pad))


# A small gold count of waiting requests on a list row (nothing when 0).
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
			map_side = ""
			map_offer_mode = true
			main.seen_job(id))
		var cl := Label.new() # the request by name only ("고블린 토벌")
		cl.text = S.job_title(o)
		cl.clip_text = true
		cl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		oh.add_child(_ignore(cl))
		var st := HBoxContainer.new() # where a posted one stands, then ⟳ at the end while 자동 게시 is on
		st.custom_minimum_size = Vector2(MAP_BAR_W + MAP_GRADE_W + 8, 0)
		st.alignment = BoxContainer.ALIGNMENT_END
		if o.has("state"):
			st.add_child(_ignore(_pic(_ui(JOB_ICONS[o["state"]]))))
		if main.job_auto(id):
			var spin := _pic(_ui("auto"))
			spin.self_modulate = Color(0.7, 1.0, 0.7)
			st.add_child(_ignore(spin))
		oh.add_child(_ignore(st))
		oh.get_parent().tooltip_text = "%s · %dG%s" % [S.job_title(o), o.get("bounty", o["reward"]), " · " + JOB_STATES[o["state"]] if o.has("state") else ""]


# Right side: the picked request's choices (rebuilt when the pick changes), or the picked region's details.
func _refresh_map_offers() -> void:
	region_view.visible = not map_offer_mode and map_side == ""
	var host: VBoxContainer = map_offer_box # bounty and supplies are set here only (the 게시 tab just posts)
	var on := map_offer_mode
	map_offer_box.visible = on # empty, it would still take the height and push the garrison / hall down
	var key := "%s|%d|%d" % [on, offer_sel, main.jobs_version]
	if key == map_offers_seen:
		return
	map_offers_seen = key
	for ch in map_offer_box.get_children():
		ch.queue_free()
	side.clear()
	if not on:
		return
	for o in main.job_offers + main.jobs:
		if o["id"] == offer_sel:
			_offer_side(host, o)


# Right side of the 지도 tab when a branch is picked (rebuilt only when something in it changes).
func _refresh_hall() -> void:
	hall_box.visible = map_side != "" and not map_offer_mode
	if not hall_box.visible:
		hall_seen = ""
		return
	var today: int = main.day_of(main.game_time)
	var key := "gar|" + _branch_key(map_side)
	if key == hall_seen:
		return
	hall_seen = key
	for ch in hall_box.get_children():
		ch.queue_free()
	_build_branch(hall_box, map_side)


# ---------- 지부: a region's branch guild (the 지부 tab on its own screen, and the 지도 tab's 지부 row) ----------

func _branch_tab() -> Control:
	branch_box = VBoxContainer.new()
	branch_box.add_theme_constant_override("separation", 6)
	return _scroll("지부", branch_box)


# Everything the branch card shows; it is rebuilt when this changes.
func _branch_key(r: String) -> String:
	var b: Dictionary = main._branch(r)
	return "%s|%s|%s|%s|%s|%s|%s|%d|%s|%s|%s|%s" % [r, str(b["lv"]), str(b["sold"]), str(b["hunts"]), str(b["stock"]), str(b["day"]),
		str(main.garrison), main.day_of(main.game_time), branch_pick, str(main.tokens.get(r, 0)),
		",".join(main.mercs.map(func(m): return "%d%s%s" % [m["id"], m["state"], m.get("post", "")])),
		str(S.GARRISON[r].map(func(g): return main.backroom.get(g["product"], 0) + main.stock.get(g["product"], 0)))]


func _refresh_branch() -> void:
	var r: String = main.view
	if not S.REGIONS.has(r):
		branch_seen = ""
		return
	var key := _branch_key(r)
	if key == branch_seen:
		return
	branch_seen = key
	for ch in branch_box.get_children():
		ch.queue_free()
	_build_branch(branch_box, r)


# A gauge seen on the dark panes even when empty (0..1).
func _gauge(v: float) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.value = v
	bar.custom_minimum_size = Vector2(0, 8)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", _flat(Color(0.3, 0.25, 0.19), Color(0.5, 0.4, 0.26), 1, 2))
	bar.add_theme_stylebox_override("fill", _flat(Color(1.0, 0.8, 0.3), Color(1.0, 0.8, 0.3), 0, 2))
	return bar


# A tap on c runs on_tap (cells that are picked like the 진열 blocks: tap, then act).
func _tap(c: Control, on_tap: Callable) -> void:
	c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	c.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			on_tap.call())


const BRANCH_NUM_W := 56.0 # the gauges' number column, at the right end


# One branch: rank badge and the two gauges to the next rank | the chief and the members sent (tap an empty place = pick
# who goes, tap a member = the X calls them back) | the deliveries (one per member) | its stall's stock | today's takings.
func _build_branch(box: VBoxContainer, r: String) -> void:
	var today: int = main.day_of(main.game_time)
	var b: Dictionary = main._branch(r)
	var members: Array = main.garrison_members(r)
	var gold := Color(1.0, 0.85, 0.3)
	var brown := Color(0.55, 0.42, 0.28)
	var card := _card(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	var rank: String = main.branch_rank(r)
	var rart := _ui("rank_" + rank)
	var rpic: Control = _pic(rart) if rart else _header(rank)
	rpic.mouse_filter = Control.MOUSE_FILTER_PASS
	rpic.tooltip_text = "지부 %s급" % rank
	head.add_child(rpic)
	var hl := _header("%s 지부" % S.REGIONS[r]["name"])
	hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(hl)
	_chip(head, "token", "이 지역 개척 증표: 지역 강화의 개척 노드에 써요").text = "%d" % int(main.tokens.get(r, 0))
	card.add_child(head)
	var prog: Dictionary = main.branch_progress(r)
	if not prog.is_empty(): # icon | gauge | n/need in a fixed column
		var need: Dictionary = S.BRANCH_NEED[int(b["lv"])]
		for it in [["sold", "box", "판매"], ["hunts", "bounty", "토벌"]]:
			var grow := HBoxContainer.new()
			grow.add_theme_constant_override("separation", 6)
			grow.tooltip_text = "%s: 지금 / 다음 지부 등급" % it[2]
			grow.add_child(_pic(_ui(it[1])))
			grow.add_child(_gauge(prog[it[0]]))
			var n := Label.new()
			n.text = "%d/%d" % [mini(int(b[it[0]]), int(need[it[0]])), int(need[it[0]])]
			n.custom_minimum_size = Vector2(BRANCH_NUM_W, 0)
			n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			grow.add_child(n)
			card.add_child(grow)
	var mrow := HBoxContainer.new() # the chief first, then the others; as many places as the branch's rank allows
	mrow.add_theme_constant_override("separation", 4)
	var picked_id := -1
	for i in main.branch_cap(r):
		var key := "%s:%d" % [r, i]
		if i < members.size():
			var m: Dictionary = members[i]
			if branch_pick == key:
				picked_id = m["id"]
			var cell := _frame_cell(mrow, _portrait(m["sprite"]), gold if branch_pick == key else brown, # not the rank colour: an S member's gold would read as picked
				("지부장 · " if i == 0 else "") + main.merc_label(m))
			_tap(cell, func(): branch_pick = "" if branch_pick == key else key)
		else:
			var plus := "%s:+" % r
			var cell := _frame_cell(mrow, _ui("member"), gold if branch_pick == plus else brown, "보내기 (A·S급)")
			cell.get_child(0).modulate = Color(1, 1, 1, 1.0 if branch_pick == plus else 0.35)
			_tap(cell, func(): branch_pick = "" if branch_pick == plus else plus)
	if picked_id >= 0: # the picked member comes back
		var xb := Button.new()
		xb.focus_mode = Control.FOCUS_NONE
		xb.custom_minimum_size = Vector2(30, 30)
		xb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		xb.tooltip_text = "불러오기"
		for st in ["normal", "hover", "pressed"]:
			var xs := StyleBoxFlat.new()
			xs.bg_color = Color(0.85, 0.22, 0.18) if st == "normal" else (Color(0.95, 0.32, 0.26) if st == "hover" else Color(0.65, 0.16, 0.13))
			xs.border_color = Color(0.35, 0.08, 0.06)
			xs.set_border_width_all(1)
			xs.set_corner_radius_all(15)
			xb.add_theme_stylebox_override(st, xs)
		xb.draw.connect(func():
			var c := xb.size / 2.0
			for dv in [Vector2(6, 6), Vector2(6, -6)]:
				xb.draw_line(c - dv, c + dv, Color.WHITE, 3.0, true))
		xb.pressed.connect(func():
			main.recall_garrison(picked_id)
			branch_pick = "")
		mrow.add_child(xb)
	card.add_child(mrow)
	if branch_pick == "%s:+" % r: # who can go: idle A/S members, tap one
		var can: Array = main.mercs.filter(func(x): return x["state"] == "idle" and int(x["rank"]) >= S.GARRISON_MIN_RANK)
		if can.is_empty():
			card.add_child(_dim("A·S급 대기 길드원 없음"))
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 4)
		grid.add_theme_constant_override("v_separation", 4)
		for x in can:
			var xm: Dictionary = x
			var xid: int = x["id"]
			_card_button(grid, func(cb): _draw_person_card(cb, _portrait(xm["sprite"]), xm["rank"], xm.get("revealed", true),
				main.merc_label(xm) if xm.get("revealed", true) else "???", [["", _merc_state(xm)[0], _merc_state(xm)[1]]]), func():
				main.send_garrison(xid, r)
				branch_pick = "")
		card.add_child(grid)
	for i in S.GARRISON[r].size(): # deliveries: each member there keeps one going, front first
		var g: Dictionary = S.GARRISON[r][i]
		var gi: int = i
		var pk: String = g["product"]
		var open: bool = i < members.size()
		var on: bool = main.garrison_on(r, i)
		card.add_child(HSeparator.new())
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 6)
		_cell_under(top, _icon(pk), _item_edge(pk), S.PRODUCTS[pk]["name"]).text = "×%d" % g["qty"]
		var nv := VBoxContainer.new()
		nv.add_theme_constant_override("separation", 0)
		nv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var nm := Label.new()
		nm.text = S.PRODUCTS[pk]["name"]
		nv.add_child(nm)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_chip(row, "clock", "납품 주기").text = "%d일" % g["every"]
		_chip(row, "token", "한 번 납품하면 받는 개척 증표").text = "%d" % main.garrison_pay(r, i)
		var have: int = main.backroom.get(pk, 0) + main.stock.get(pk, 0) # deliveries take from the warehouse and the shelves
		var st := _chip(row, "box", "창고 + 진열 중인 수 (모자라면 다음 날 다시 봐요)")
		st.text = "%d" % have
		if have < int(g["qty"]):
			st.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4))
		if open and on:
			var nd: int = int(main.garrison["%s:%d" % [r, i]])
			_chip(row, "cart", "다음 납품 날").text = "%d일차" % nd if nd > today else "오늘"
		nv.add_child(row)
		top.add_child(nv)
		if open:
			var tg := Button.new()
			tg.toggle_mode = true
			tg.focus_mode = Control.FOCUS_NONE
			tg.icon = _ui("cart")
			tg.button_pressed = on
			tg.modulate = Color.WHITE if on else Color(1, 1, 1, 0.45)
			tg.tooltip_text = "납품 켜기 / 끄기"
			tg.toggled.connect(func(v): main.set_garrison(r, gi, v))
			top.add_child(tg)
		else: # needs one more member first
			top.modulate = Color(1, 1, 1, 0.4)
			top.add_child(_pic(_ui("lock")))
		card.add_child(top)
	if not main.branch_open(r):
		return
	card.add_child(HSeparator.new())
	var stock: Dictionary = b["stock"] # what is on the branch's stall
	var srow := HFlowContainer.new()
	srow.add_theme_constant_override("h_separation", 8)
	var sh := _pic(_ui("shelf"))
	sh.mouse_filter = Control.MOUSE_FILTER_PASS
	sh.tooltip_text = "지부 판매대"
	srow.add_child(sh)
	for p in stock:
		if int(stock[p]) > 0:
			_count_cell(srow, _icon(p), "×%d" % int(stock[p]), _thing_name(p))
	card.add_child(srow)
	var day: Dictionary = b["day"] # today's takings
	var drow := HFlowContainer.new()
	drow.add_theme_constant_override("h_separation", 8)
	var up := _chip(drow, "up", "오늘 지부가 번 것")
	up.text = ""
	_chip(drow, "gold", "골드").text = "%d" % int(day.get("gold", 0))
	_chip(drow, "star", "명예").text = "%d" % int(day.get("honor", 0))
	var loot: Dictionary = day.get("loot", {})
	for x in loot:
		_count_cell(drow, _icon(x), "%d" % int(loot[x]), _thing_name(x))
	card.add_child(drow)


# A picture cell with its number under it, named on a long press.
func _count_cell(parent: Control, tex: Texture2D, text: String, tip: String) -> void:
	_cell_under(parent, tex, _tex_edge(tex), tip).text = text


func _has_job(region: String) -> bool:
	return main.jobs.any(func(j): return main.job_region(j) == region)


func _by_weight(weights: Dictionary) -> Array: # keys, heaviest first
	var keys := weights.keys()
	keys.sort_custom(func(a, b): return weights[a] > weights[b])
	return keys


func _refresh_map() -> void:
	_refresh_map_list()
	_refresh_hall()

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
	var times: Array = S.MONSTERS.keys().filter(func(m): return S.MONSTERS[m]["region"] == k and (deep_open or not S.MONSTERS[m].get("deep", false))) \
		.map(func(m): return int(round(S.job_time({"monster": m, "count": main.job_count_now(m)}))))
	region_far.get_parent().tooltip_text = "거리: 의뢰에 %d~%d초 걸려요" % [times.min(), times.max()] if not times.is_empty() else ""
	var sig := "%s|%s" % [k, deep_open]
	if region_icons_seen != sig: # pictures only; the names come up on a long press
		region_icons_seen = sig
		for box in [region_visitors, region_people, region_icons]:
			for ch in box.get_children():
				ch.queue_free()
		var brown := Color(0.55, 0.42, 0.28)
		for sp in S.REGION_SPRITES.get(k, []): # who comes from here
			_frame_cell(region_visitors, _portrait(sp), brown, r["visitor"])
		for m in S.MONSTERS: # what is hunted here; the deep ones stay dark until the deep area opens
			if S.MONSTERS[m]["region"] != k:
				continue
			var seen: bool = deep_open or not S.MONSTERS[m].get("deep", false)
			_frame_cell(region_people, _mon_tex(m), Color(0.7, 0.36, 0.3) if seen else Color(0.35, 0.3, 0.27),
				S.MONSTERS[m]["name"] if seen else "%s급 정복 시 열림" % S.GRADES[S.DEEP_GRADE], 36.0, seen)
		for item in _by_weight(r["loot"]):
			_frame_cell(region_icons, _icon(item), brown, "전리품: %s" % S.MATERIALS[item]["name"])
	var lines: Array = [r["desc"]] if r.get("desc", "") != "" else []
	if not main.event.is_empty() and main.event["region"] == k and main.game_time < main.event["end_time"]:
		var e: Dictionary = S.EVENTS[main.event["kind"]]
		lines.append("%s %s: %s" % [e["icon"], e["name"], main.event_desc()])
	region_info.text = "\n".join(lines)
	region_info.visible = not lines.is_empty()

	region_surv.get_parent().visible = open
	region_far.get_parent().visible = open
	region_action.visible = not open
	if not open: # paid in 명예; what is missing shows only as a red number
		var off: bool = not _can_unlock(k) # set once per frame: flipping it cancels a click in progress
		region_action.text = "%d" % r["unlock"]
		region_action.icon = _ui("star")
		region_action.add_theme_color_override("font_disabled_color", Color(1.0, 0.45, 0.4))
		region_action.tooltip_text = "" if main.region_ready(k) else " · ".join(r["req"].map(func(q): return "%s %s급 필요" % [S.REGIONS[q]["name"], S.GRADES[r["need"]]]))
		region_action.disabled = off
		region_action.self_modulate = Color.WHITE if off else _shine() # glows with its padlock while it can be bought


func _refresh_region_tree() -> void:
	for r in upg_region_buttons: # locked regions stay a mystery
		var open: bool = main.region_open(r)
		upg_region_buttons[r].text = S.REGIONS[r]["name"] if open else "???"
		upg_region_buttons[r].disabled = not open
	if not main.region_open(upg_region):
		upg_region = "meadow"
		upg_region_buttons["meadow"].set_pressed_no_signal(true)
	var k := upg_region
	var g: int = main.region_progress[k]["grade"]
	rtree_head.text = "%s 강화 · 포인트 %d" % [S.REGIONS[k]["name"], main.region_points(k)]
	if main.garrison_open(k) or int(main.tokens.get(k, 0)) > 0:
		rtree_head.text += " · 증표 %d" % int(main.tokens.get(k, 0))
	rtree_head.tooltip_text = "의뢰를 마쳐 지역 등급(현재 %s)이 오를 때마다 포인트가 생겨요" % S.GRADES[g]
	for n in rnode_buttons:
		var node: Dictionary = S.REGION_NODES[n]
		var have: bool = main.region_has(k, n)
		var reachable: bool = g >= node["grade"] and (node["parent"] == "" or main.region_has(k, node["parent"]))
		_tree_node(rnode_buttons[n], node["name"], "max" if have else "open" if reachable else "locked", n == selected_rnode)
	rnode_area.queue_redraw()
	var sel: Dictionary = S.REGION_NODES[selected_rnode]
	var p := rnode_pane
	var have: bool = main.region_has(k, selected_rnode)
	_pane_head(p, null, sel["name"], "강화됨" if have else "", false)
	p["price"].get_parent().visible = false
	var need := []
	if g < sel["grade"]:
		need.append("%s 지역 등급 %s 필요 (지금 %s)" % [S.REGIONS[k]["name"], S.GRADES[mini(int(sel["grade"]), S.GRADES.size() - 1)], S.GRADES[g]])
	if sel["parent"] != "" and not main.region_has(k, sel["parent"]):
		need.append("먼저 %s" % S.REGION_NODES[sel["parent"]]["name"])
	p["desc"].text = sel["desc"]
	p["need"].text = "\n".join(need)
	p["need"].visible = not need.is_empty() and not have
	var can: bool = main.can_buy_region_node(k, selected_rnode)
	var tk: int = int(sel.get("tokens", 0)) # 개척 nodes cost 증표, the others one region point
	p["buy"].icon = _ui("ok") if have else (_ui("token") if tk > 0 else _ui("star")) if can or need.is_empty() else _ui("lock")
	p["buy"].text = "" if have else ("%d" % tk if tk > 0 else "1") if can or need.is_empty() else ""
	p["buy"].add_theme_color_override("font_disabled_color", Color(1.0, 0.45, 0.4) if need.is_empty() and not have else Color(0.6, 0.6, 0.6))
	p["buy"].tooltip_text = "강화됨" if have else ("개척 (증표 %d)" % tk if tk > 0 else "강화 (지역 포인트 1)") if can else ("증표 부족" if tk > 0 else "포인트 부족") if need.is_empty() else "조건 부족"
	p["buy"].disabled = not can


# Region node tree layout: node -> centre (parents come from REGION_NODES)
const RNODE_POS := {"visit": Vector2(50, 14), "fee": Vector2(154, 14), "loot": Vector2(258, 14),
	"cheap": Vector2(154, 40), "recruit": Vector2(258, 40),
	"dev_cart": Vector2(50, 92), "dev_visit": Vector2(154, 92), "dev_loot": Vector2(258, 92), "dev_fee": Vector2(258, 118), "dev_relic": Vector2(258, 144)} # 개척 (증표)


func _region_page() -> Control:
	var page := VBoxContainer.new()
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	var group := ButtonGroup.new()
	for r in S.REGIONS:
		var key: String = r
		var b := _pick_button(S.REGIONS[r]["name"], group, r == upg_region)
		b.pressed.connect(func(): upg_region = key)
		row.add_child(b)
		upg_region_buttons[r] = b
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	rtree_head = _header("")
	rtree_head.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(rtree_head)
	page.add_child(row)
	rnode_area = Control.new()
	rnode_area.draw.connect(_draw_rnodes)
	for n in RNODE_POS:
		if not S.REGION_NODES.has(n):
			continue
		var node_key: String = n
		rnode_buttons[n] = _tree_button(rnode_area, RNODE_POS[n], func(): selected_rnode = node_key)
		rnode_buttons[n].tooltip_text = S.REGION_NODES[n]["desc"]
	rnode_pane = _tree_split(page, rnode_area)
	rnode_pane["buy"].pressed.connect(func(): main.buy_region_node(upg_region, selected_rnode))
	return page


func _draw_rnodes() -> void:
	for n in RNODE_POS:
		var p: String = S.REGION_NODES[n]["parent"]
		if not RNODE_POS.has(p):
			continue
		_tree_line(rnode_area, RNODE_POS[p], RNODE_POS[n], main.region_has(upg_region, p))


# Upgrade tree: key -> [parent ("" = root), position of the node's centre]; three columns 104 px apart, rows 26 px, scrolls down
const UPGRADE_TREE := {
	"shelf": ["", Vector2(50, 14)], "fridge": ["shelf", Vector2(154, 14)], "freezer": ["fridge", Vector2(258, 14)],
	"sets": ["shelf", Vector2(154, 40)], "showcase": ["sets", Vector2(258, 40)],
	"scanner": ["", Vector2(50, 66)], "parttime": ["scanner", Vector2(154, 66)], "selfcheck": ["parttime", Vector2(258, 66)],
	"workshop": ["", Vector2(50, 92)], "rack": ["workshop", Vector2(154, 92)], "forge": ["rack", Vector2(258, 92)],
	"craftsman": ["workshop", Vector2(154, 118)], "signature": ["workshop", Vector2(154, 144)],
	"crystal": ["", Vector2(50, 170)], "guard": ["crystal", Vector2(154, 170)],
	"cleaner": ["", Vector2(50, 196)], "candle": ["cleaner", Vector2(154, 196)],
	"pub": ["", Vector2(50, 222)], "pub_tables": ["pub", Vector2(154, 222)], "pub_chairs": ["pub", Vector2(154, 248)],
	"pub_tap": ["pub", Vector2(154, 274)], "pub_sets": ["pub", Vector2(258, 248)], "toilet": ["pub", Vector2(154, 300)],
	"pub_snack": ["pub", Vector2(154, 326)], "pub_bard": ["pub_snack", Vector2(258, 326)],
	"inn": ["pub", Vector2(154, 352)], "inn_rooms": ["inn", Vector2(258, 352)],
	"ad": ["", Vector2(50, 378)], "supplier": ["", Vector2(154, 378)], "appraiser": ["", Vector2(50, 404)], "board_size": ["", Vector2(258, 404)], "board_appeal": ["board_size", Vector2(258, 430)],
	"design": ["", Vector2(50, 430)], # not in main.upgrades: each display's style, see _upg
}
const UPGRADE_NODE := Vector2(170, 22)
const TREE_COLS := [50.0, 154.0, 258.0] # layout columns in UPGRADE_TREE / RNODE_POS ...
const TREE_COL_X := [92.0, 292.0, 492.0] # ... drawn at these x now the tree has the full width


func _tp(v: Vector2) -> Vector2: # layout position -> where it is drawn
	var i := TREE_COLS.find(v.x)
	return Vector2(TREE_COL_X[i] if i >= 0 else v.x, v.y)


# A node tree on top, full width (scrolls: wheel or drag on the empty space), and a short info strip under it:
# picture and name on the left, the text in the middle, the buy button on the right.
func _tree_split(parent: Control, area: Control) -> Dictionary:
	var inv := _inv_split(parent)
	var h: HBoxContainer = inv["root"]
	var bag: Control = inv["grid"].get_parent().get_parent()
	var info: Control = inv["body"].get_parent().get_parent()
	h.remove_child(bag)
	h.remove_child(info)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 4)
	bag.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rows.add_child(bag)
	info.custom_minimum_size = Vector2(0, 40)
	info.size_flags_vertical = Control.SIZE_SHRINK_END
	rows.add_child(info)
	h.add_child(rows)
	var v: VBoxContainer = inv["body"].get_parent()
	for n in [inv["pic_frame"], inv["title"], inv["sub"], inv["body"], inv["foot"]]:
		n.get_parent().remove_child(n)
	for part in v.get_children():
		v.remove_child(part)
		part.queue_free()
	var strip := HBoxContainer.new() # left: icon + name ... Lv badge, the description under it | right: cost and the button
	strip.add_theme_constant_override("separation", 8)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 1)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	inv["pic_frame"].custom_minimum_size = Vector2(20, 20)
	inv["pic_px"] = 20.0
	head.add_child(inv["pic_frame"])
	inv["title"].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inv["name"].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inv["name"].add_theme_font_size_override("font_size", 13)
	var badge := StyleBoxFlat.new()
	badge.bg_color = Color(0, 0, 0, 0.35)
	badge.set_corner_radius_all(3)
	badge.content_margin_left = 6
	badge.content_margin_right = 6
	inv["tag"].add_theme_stylebox_override("normal", badge)
	inv["tag"].add_theme_font_size_override("font_size", 11)
	head.add_child(inv["title"])
	left.add_child(head)
	inv["body"].add_theme_constant_override("separation", 0)
	left.add_child(inv["body"])
	strip.add_child(left)
	var vs := VSeparator.new()
	vs.modulate = Color(0.55, 0.4, 0.22, 0.7)
	strip.add_child(vs)
	var right := HBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	inv["sub"].size_flags_vertical = Control.SIZE_SHRINK_CENTER
	right.add_child(inv["sub"])
	right.add_child(inv["foot"])
	inv["side"] = right
	strip.add_child(right)
	inv["foot"].size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_child(strip)
	var grid: GridContainer = inv["grid"]
	grid.columns = 1
	var far := Vector2.ZERO
	for b in area.get_children():
		far = far.max(b.position + b.size)
	area.custom_minimum_size = far + Vector2(4, 4)
	area.gui_input.connect(func(e):
		if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			var sc: ScrollContainer = grid.get_parent()
			sc.scroll_vertical -= int(e.relative.y))
	grid.add_child(area)
	inv["desc"] = _pane_text(inv["body"])
	inv["need"] = _pane_text(inv["body"])
	inv["need"].add_theme_color_override("font_color", Color(1.0, 0.55, 0.45))
	inv["buy"] = _foot_button(inv["foot"], "")
	inv["buy"].custom_minimum_size = Vector2(96, 30)
	inv["desc"].autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for l in [inv["desc"], inv["need"]]:
		l.add_theme_font_size_override("font_size", 11)
	inv["desc"].add_theme_color_override("font_color", Color(PANE_INK, 0.65))
	return inv


func _tree_button(area: Control, centre: Vector2, on_pick: Callable) -> Button:
	var b := Button.new()
	b.position = _tp(centre) - UPGRADE_NODE / 2
	b.size = UPGRADE_NODE
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.clip_text = true
	b.add_theme_font_size_override("font_size", 11)
	b.expand_icon = false
	b.pressed.connect(on_pick)
	area.add_child(b)
	return b


# One look for both trees: max = check + green, some = green, open = plain, locked = lock icon + grey.
func _tree_node(b: Button, text: String, state: String, picked: bool) -> void:
	b.icon = _ui("ok") if state == "max" else _ui("lock") if state == "locked" else null
	b.text = text
	b.modulate = Color(0.45, 0.45, 0.45) if state == "locked" else Color(0.75, 1.0, 0.75) if state in ["max", "some"] else Color.WHITE
	b.set_pressed_no_signal(picked)


func _tree_line(area: Control, from: Vector2, to: Vector2, lit: bool) -> void:
	var col := Color(0.85, 0.7, 0.4) if lit else Color(0.4, 0.4, 0.4)
	from = _tp(from)
	to = _tp(to)
	if from.x == to.x: # the child sits right under its parent
		area.draw_line(from + Vector2(0, UPGRADE_NODE.y / 2), to - Vector2(0, UPGRADE_NODE.y / 2), col, 2.0)
	else: # out of the parent's right side, down the gap between the columns, into the child's left side
		var mid := to.x - UPGRADE_NODE.x / 2 - 4.0
		area.draw_polyline(PackedVector2Array([from + Vector2(UPGRADE_NODE.x / 2, 0), Vector2(mid, from.y),
			Vector2(mid, to.y), to - Vector2(UPGRADE_NODE.x / 2, 0)]), col, 2.0)


func _upgrade_tab() -> Control:
	var box := VBoxContainer.new()
	box.name = "연구"
	var sub := HBoxContainer.new()
	var sg := ButtonGroup.new()
	var guild_page := VBoxContainer.new()
	var region_page := _region_page()
	region_page.visible = false
	var lab_page := _lab_page()
	lab_page.visible = false
	upg_pages = [guild_page, region_page, lab_page]
	for i in 3:
		var b := _pick_button(["길드 관리", "지역", "연금실"][i], sg, i == 0)
		b.pressed.connect(func(): _upg_page(i))
		sub.add_child(b)
		upg_sub.append(b)
	var hgap := Control.new()
	hgap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub.add_child(hgap)
	honor_label = _chip(sub, "star", "명예: 의뢰를 마치면 쌓이고, 연구에 써요")
	honor_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	box.add_child(sub)
	box.add_child(guild_page)
	box.add_child(region_page)
	box.add_child(lab_page)
	guild_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	upgrade_area = Control.new()
	upgrade_area.draw.connect(_draw_upgrades)
	for key in UPGRADE_TREE:
		var k: String = key
		upgrade_buttons[k] = _tree_button(upgrade_area, UPGRADE_TREE[k][1], func(): selected_upgrade = k)
	upgrade_pane = _tree_split(guild_page, upgrade_area)
	upgrade_pane["buy"].pressed.connect(func():
		if selected_upgrade == "design":
			main.upgrade_style(_upg("design")["slot"])
		else:
			main.buy(selected_upgrade))
	return box


func _upg_page(i: int) -> void:
	for j in upg_pages.size():
		upg_pages[j].visible = i == j
	upg_sub[i].set_pressed_no_signal(true)


# 연금실: the research tree (2 columns x 3 rows), info strip below like the other pages.
func _lab_page() -> Control:
	var page := VBoxContainer.new()
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lab_area = Control.new()
	lab_area.draw.connect(_draw_lab)
	for key in S.RESEARCH:
		var k: String = key
		var b := _tree_button(lab_area, _lab_pos(k), func(): lab_sel = k)
		b.size = _lab_node()
		b.position = _lab_pos(k) - _lab_node() / 2
		b.add_theme_constant_override("h_separation", 2)
		b.tooltip_text = "%s
%s" % [S.RESEARCH[k]["name"], S.RESEARCH[k]["desc"]] # the full name, in case the node clips it
		var dots_top: int = S.research_max(k)
		b.draw.connect(func(): # one dot per level along the bottom edge: filled = learned
			var l: int = b.get_meta("lv", 0)
			var x0 := b.size.x / 2.0 - (dots_top - 1) * 3.0
			for i in dots_top:
				var c := Vector2(x0 + i * 6.0, b.size.y - 4.0)
				if i < l:
					b.draw_circle(c, 1.5, Color(1.0, 0.85, 0.35))
				else:
					b.draw_arc(c, 1.5, 0, TAU, 8, Color(0.85, 0.8, 0.7, 0.6), 1.0)) 
		var bar := ProgressBar.new() # research under way
		bar.show_percentage = false
		bar.max_value = 1.0
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		bar.offset_top = -4
		bar.offset_left = 3
		bar.offset_right = -3
		bar.offset_bottom = -1
		var bg := StyleBoxFlat.new() # plain flat pieces: the theme's bar art is too tall for 3 px
		bg.bg_color = Color(0, 0, 0, 0.6)
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color(1.0, 0.85, 0.3)
		bar.add_theme_stylebox_override("background", bg)
		bar.add_theme_stylebox_override("fill", fill)
		b.add_child(bar)
		b.set_meta("bar", bar)
		lab_buttons[k] = b
	lab_pane = _tree_split(page, lab_area)
	var row := HBoxContainer.new() # the 명예 it costs (red when short), then the time
	row.add_theme_constant_override("separation", 8)
	lab_pane["side"].add_child(row)
	lab_pane["side"].move_child(row, 1)
	lab_pane["mats"] = row
	lab_pane["buy"].pressed.connect(func(): main.start_research(lab_sel))
	return page


const LAB_WIDTH := 592.0 # the tree area's width


func _lab_cols() -> int: # columns = the furthest pos.x + 1, so new columns never break it
	var n := 1
	for k in S.RESEARCH:
		n = maxi(n, int(S.RESEARCH[k]["pos"].x) + 1)
	return n


func _lab_node() -> Vector2:
	return Vector2(floorf(LAB_WIDTH / _lab_cols()) - 10.0, 26) # room for the level dots under the name


func _lab_pos(k: String) -> Vector2: # (column, row) -> layout position in the tree's columns
	var p: Vector2 = S.RESEARCH[k]["pos"]
	var dx := floorf(LAB_WIDTH / _lab_cols())
	return Vector2(4.0 + dx / 2.0 + p.x * dx, 14 + p.y * 30)


func _lab_icon(k: String) -> Texture2D:
	var r: Dictionary = S.RESEARCH[k]
	return _icon(r["dish"]) if r.has("dish") else _icon(r["mats"].keys()[0])


func _draw_lab() -> void:
	for k in S.RESEARCH:
		var req: String = S.RESEARCH[k]["req"]
		if req != "":
			_tree_line(lab_area, _lab_pos(req), _lab_pos(k), S.rlv(req) > 0)


func _refresh_lab() -> void:
	var busy: String = main.researching.get("key", "")
	for k in lab_buttons:
		var b: Button = lab_buttons[k]
		var l: int = S.rlv(k)
		var req: String = S.RESEARCH[k]["req"]
		var top: int = S.research_max(k)
		var state := "max" if l >= top else "some" if l > 0 else "locked" if req != "" and S.rlv(req) == 0 else "open"
		_tree_node(b, S.RESEARCH[k]["name"].trim_prefix("레시피: "), state, k == lab_sel) # the level is the dots along the bottom
		if b.get_meta("lv", -1) != l:
			b.set_meta("lv", l)
			b.queue_redraw()
		if b.icon == null: # a recipe shows its dish, the rest their first material
			b.icon = _lab_icon(k)
		var bar: ProgressBar = b.get_meta("bar")
		bar.visible = k == busy
		if k == busy:
			bar.value = 1.0 - float(main.researching["t"]) / maxf(main.research_time(k), 1.0)
	lab_area.queue_redraw()
	var r: Dictionary = S.RESEARCH[lab_sel]
	var lv: int = S.rlv(lab_sel)
	var top: int = S.research_max(lab_sel)
	var p := lab_pane
	_pane_head(p, _lab_icon(lab_sel), r["name"], "" if top == 1 else "Lv %d/%d" % [lv, top], false)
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
		var secs := int(main.research_time(lab_sel))
		p["time"].text = "%d:%02d" % [secs / 60, secs % 60]
	var why: String = main.research_block(lab_sel)
	var running: bool = busy == lab_sel
	if running:
		var left := int(main.researching["t"])
		why = "연구 중 %d:%02d" % [left / 60, left % 60]
	p["need"].text = "" if why in ["", "완료"] else why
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
	var p: String = UPGRADE_TREE[key][0]
	return p == "" or main.lv(p) > 0


func _draw_upgrades() -> void:
	for key in UPGRADE_TREE:
		var p: String = UPGRADE_TREE[key][0]
		if p != "":
			_tree_line(upgrade_area, UPGRADE_TREE[p][1], UPGRADE_TREE[key][1], main.lv(p) > 0)


func _refresh_upgrades() -> void:
	honor_label.text = "%d" % main.honor
	var lab_open: bool = main.lv("fridge") > 0 # the 연금실 page appears once the lab is built
	upg_sub[2].visible = lab_open
	if not lab_open and upg_pages[2].visible:
		_upg_page(0)
	if upg_pages[1].visible:
		_refresh_region_tree()
	if upg_pages[2].visible:
		_refresh_lab()
	for key in upgrade_buttons:
		var u := _upg(key)
		var rank_locked: bool = u["level"] == 0 and not _upg_open(key) # bought levels stay, so only unbought ones look locked
		var state := "max" if u["level"] >= u["max"] else "some" if u["level"] > 0 else "locked" if rank_locked or not _upgrade_parent_ok(key) else "open"
		_tree_node(upgrade_buttons[key], u["label"] + (" %d" % u["level"] if u["max"] > 1 and u["level"] > 0 else ""), state, key == selected_upgrade)
		upgrade_buttons[key].tooltip_text = u["desc"]
	upgrade_area.queue_redraw()

	var u := _upg(selected_upgrade)
	var pn := upgrade_pane
	var maxed: bool = u["level"] >= u["max"]
	var p: String = UPGRADE_TREE[selected_upgrade][0]
	var open: bool = _upg_open(selected_upgrade)
	var need := "길드 %s급" % S.GUILD_RANKS[S.UPGRADE_REP.get(selected_upgrade, 0)]
	_pane_head(pn, null, u["label"], "Lv %d/%d" % [u["level"], u["max"]], false)
	pn["desc"].text = u["desc"]
	var c: int = u["cost"] if u.has("cost") else S.cost(u)
	pn["price"].get_parent().visible = false # the price is on the buy button
	pn["price"].text = "%dG" % c
	var have: int = main.honor # every guild upgrade (displays' style too) is paid in 명예
	var why := ""
	if not maxed and not open:
		why = "%s 필요 (지금 %s급)" % [need, main.rank_name()]
	elif not maxed and not _upgrade_parent_ok(selected_upgrade):
		why = "먼저 %s" % main.upgrades[p]["label"]
	pn["need"].text = why
	pn["need"].visible = why != ""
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
	_text_cell(sum, "접수 %d" % r["served"])
	_text_cell(sum, "빈손 %d" % r["missed"])
	_text_cell(sum, "도난 %d" % r["stolen"])
	_text_cell(sum, "잡음 %d" % r["caught"])
	if r.has("goal"): # older receipts have none
		if r.has("closed"):
			_text_cell(sum, "목표 %d" % int(r["goal"]), Color.WHITE, "그날의 목표 매출")
		else:
			_text_cell(sum, "매출 %d/%d" % [int(r.get("sales", 0)), int(r["goal"])], Color.WHITE, "오늘 매출 / 목표")
	var night: Array = r.get("night", []) # what happened overnight: [{icon, text}]; older receipts have none
	if not night.is_empty():
		var nrow := _receipt_group(v, "밤 사건")
		for ev in night:
			_cell_under(nrow, main.props.get(ev.get("icon", ""), _ui("moon")), brown).text = str(ev.get("text", ""))
	return holder


func _rebuild_receipts(live: Dictionary) -> void:
	for box in [receipts_box, today_box]:
		for ch in box.get_children():
			ch.queue_free()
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
	today_box.add_child(_receipt_box(shown, "%d일차%s" % [int(shown["day"]), "" if shown.has("closed") else " · 진행 중"]))


# 승급: the next goal and what is left of it (the ? by the guild name opens here).
func _rank_card(parent: Control) -> Control:
	var v := _card(parent)
	guild_label = Label.new() # the next goal, the one line of guidance
	guild_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.5))
	guild_label.add_theme_font_size_override("font_size", 12)
	guild_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	guild_label.custom_minimum_size = Vector2(300, 0)
	v.add_child(guild_label)
	var grid := _text_grid(v, "승급")
	audit_ui["head"] = v.get_child(v.get_child_count() - 2)
	for it in AUDIT_ITEMS:
		audit_ui[it[0]] = _text_cell(grid, "", Color.WHITE, "%s: 지금 / 다음 등급 목표" % it[2])
	return v.get_parent()


# 기록: the running totals, and the best sellers as pictures.
func _record_card(parent: Control) -> Control:
	var v := _card(parent)
	var grid := _text_grid(v, "기록")
	for it in [["wage", "다음 주급"], ["payday", "주급을 내는 날"], ["dleft", "주급까지 남은 날"], ["paid", "지금까지 낸 주급 횟수"],
			["total", "누적 매출"], ["served", "접수한 모험가"], ["missed", "빈손으로 돌아간 모험가"], ["stolen", "도둑맞은 물건"], ["caught", "잡은 도둑"],
			["gps", "초당 매출 (최근 60초)"], ["rate", "접수 속도 (개/초)"], ["gap", "모험가가 오는 간격"],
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
	_refresh_branch()
	_refresh_jobs()
	_refresh_inn()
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
	var live_key := "%s|%s|%d|%d|%d|%d|%d|%d|%d|%d" % [live["sold"], live["extra"], int(main.wallet), live["served"], live["missed"], live["stolen"], live["caught"], live["income"], live["spend"], live["honor"]]
	var key: int = main.receipts.size() * 100000 + (int(main.receipts[-1]["day"]) if not main.receipts.is_empty() else 0)
	if key != receipts_seen and receipts_seen >= 0 and not main.receipts.is_empty():
		receipt_sel = str(int(main.receipts[-1]["day"])) # a day just closed: its receipt comes up
	if receipt_sel != "live" and not main.receipts.any(func(rc): return str(int(rc["day"])) == receipt_sel):
		receipt_sel = "live"
	receipts_seen = key
	var all_key := "%s|%d|%s" % [live_key, key, receipt_sel]
	if all_key != today_seen: # rebuilt only when something on it changed
		today_seen = all_key
		_rebuild_receipts(live)
	if tabs.get_current_tab_control() == receipt_tab:
		main.receipts_unread = 0
	if tabs.get_current_tab_control() == event_tab:
		_refresh_events()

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
	stat["served"].text = "누적 접수 %d" % main.stats["served"]
	stat["missed"].text = "누적 빈손 %d" % main.stats["missed"]
	stat["stolen"].text = "누적 도난 %d" % main.stats["stolen"]
	stat["caught"].text = "누적 잡음 %d" % main.stats["caught"]
	stat["gps"].text = "초당 매출 %.1f" % main.gold_per_sec()
	stat["rate"].text = "접수 속도 %.1f" % main.main_auto_rate()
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


# ---------- 행사 tab: weather events and night happenings on the left, the picked one on the right ----------
const NIGHT_NAMES := {"trader": "밤손님 상인", "campfire": "모닥불", "ghost": "유령 장난"}
const NIGHT_ICONS := {"trader": "cart", "campfire": "campfire", "ghost": "ghost"} # until they get event_ art
var event_tab: Control
var event_list: VBoxContainer
var event_detail: VBoxContainer
var event_sel := ""
var event_seen_key := ""


func _event_tab() -> Control:
	var box := HBoxContainer.new()
	box.name = "행사"
	box.add_theme_constant_override("separation", 8)
	var lsc := ScrollContainer.new() # the same list column as 영수증
	lsc.custom_minimum_size = Vector2(240, 0)
	lsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	event_list = VBoxContainer.new()
	event_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	event_list.add_theme_constant_override("separation", 2)
	lsc.add_child(event_list)
	box.add_child(lsc)
	var rsc := ScrollContainer.new()
	rsc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	event_detail = VBoxContainer.new()
	event_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rsc.add_child(event_detail)
	box.add_child(rsc)
	return box


func _ev_icon(kind: String) -> Texture2D: # art/ui/event_<kind>.png, else a stand-in
	if _ui("event_" + kind):
		return _ui("event_" + kind)
	if S.EVENTS[kind].has("region"):
		return _region_tex(S.EVENTS[kind]["region"])
	return _ui("star")


func _row_info(kind: String) -> Dictionary: # kind = an EVENTS key, or "night_<kind>"
	if kind.begins_with("night_"):
		var n := kind.substr(6)
		return {"name": NIGHT_NAMES[n], "tex": _ui("event_" + kind) if _ui("event_" + kind) else _ui(NIGHT_ICONS[n]), "locked": false}
	return {"name": S.EVENTS[kind]["name"], "tex": _ev_icon(kind), "locked": not main.event_unlocked(kind)}


func _refresh_events() -> void:
	var now := [] # today's event and tonight's happenings lead the list
	if main.event_running():
		now.append(main.event["kind"])
	for sh in main.night_show:
		now.append("night_" + sh["kind"])
	var order := now.duplicate()
	for k in S.EVENTS.keys() + S.NIGHT_KINDS.map(func(n): return "night_" + n):
		if not k in order:
			order.append(k)
	if not order.has(event_sel):
		event_sel = order[0]
	var seen: Array = order.map(func(k): return int(main.event_seen.get(k, 0)))
	var open: Array = order.map(func(k): return _row_info(k)["locked"])
	var key := "%s|%s|%s|%s|%s|%s" % [order, seen, open, event_sel, now, main.event.get("region", "")]
	if key == event_seen_key:
		return
	event_seen_key = key
	for box in [event_list, event_detail]:
		for ch in box.get_children():
			ch.queue_free()
	for i in order.size():
		_event_row(order[i], seen[i], order[i] in now)
	_event_info(event_sel, seen[order.find(event_sel)], event_sel in now)


func _event_row(kind: String, times: int, on: bool) -> void:
	var info := _row_info(kind)
	var h := _list_row(0, "region", event_sel == kind, func(): event_sel = kind, false, event_list)
	if times == 0 and not on:
		h.modulate = Color(1, 1, 1, 0.45) # never held yet
	_frame_cell(h, info["tex"], Color(1.0, 0.85, 0.3) if on else Color(0.55, 0.42, 0.28), "", 24.0)
	var nm := Label.new()
	nm.text = info["name"]
	nm.add_theme_font_size_override("font_size", 12)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(_ignore(nm))
	var right := CenterContainer.new() # one fixed column: the padlock, or how often it was held
	right.custom_minimum_size = Vector2(26, 0)
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if info["locked"]:
		right.add_child(_pic(_lock_tex()))
	else:
		var n := Label.new()
		n.text = "%d" % times
		n.add_theme_font_size_override("font_size", 11)
		right.add_child(_ignore(n))
	h.add_child(right)


func _event_line(parent: Control, icon: String, text: String) -> HBoxContainer: # the info-pane line: icon + words, left
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	if icon != "" and _ui(icon):
		row.add_child(_pic(_ui(icon)))
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 12)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	parent.add_child(row)
	return row


func _when_mark(parent: Control, key: String, word: String) -> void: # a season or weather: its icon, else its name
	if _ui(key):
		var p := _pic(_ui(key))
		p.mouse_filter = Control.MOUSE_FILTER_PASS
		p.tooltip_text = word
		parent.add_child(p)
	else:
		var l := Label.new()
		l.text = word
		l.add_theme_font_size_override("font_size", 12)
		parent.add_child(l)


func _event_info(kind: String, times: int, on: bool) -> void:
	var info := _row_info(kind)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	_frame_cell(head, info["tex"], Color(1.0, 0.85, 0.3) if on else Color(0.55, 0.42, 0.28))
	var nm := Label.new()
	nm.text = info["name"]
	nm.add_theme_font_size_override("font_size", 14)
	head.add_child(nm)
	event_detail.add_child(head)
	event_detail.add_child(_pane_line())
	if kind.begins_with("night_"):
		_event_line(event_detail, "moon", "밤 22시")
		event_detail.add_child(_pane_line())
		var what := {"night_trader": "재료를 60% 값에 매입", "night_campfire": "다음 의뢰 성공 +%d%%" % int(S.CAMP_BONUS * 100.0), "night_ghost": "진열 상품이 사라짐 (경비 기사가 막음)"}
		_event_line(event_detail, "", what[kind])
	else:
		var e: Dictionary = S.EVENTS[kind]
		var when := HBoxContainer.new()
		when.add_theme_constant_override("separation", 4)
		for sn in e["season"]:
			_when_mark(when, "season_%d" % sn, S.SEASON_NAMES[sn])
		for w in e["weather"]:
			_when_mark(when, "weather_" + w, S.WEATHER_NAMES[w])
		var pct := Label.new()
		pct.text = "%d%%" % int(round(float(e["chance"]) * 100.0))
		pct.add_theme_font_size_override("font_size", 12)
		when.add_child(pct)
		event_detail.add_child(when)
		event_detail.add_child(_pane_line())
		if e.has("sells"):
			var goods := HFlowContainer.new()
			goods.add_theme_constant_override("h_separation", 4)
			for item in e["sells"]:
				_cell_under(goods, _icon(item), _item_edge(item), S.PRODUCTS[item]["name"]).text = "+%d%%" % int(S.EVENT_SELL * 100.0)
			event_detail.add_child(goods)
		else:
			var d: String = e["desc"]
			if d.contains("%s"):
				d = d % (S.REGIONS[main.event["region"]]["name"] if on else "한 지역")
			_event_line(event_detail, "", d)
	event_detail.add_child(_pane_line())
	_event_line(event_detail, "", "열린 횟수 %d" % times)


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
		u.visible = p.has(it[0])
		if not p.has(it[0]):
			continue
		var need: int = S.AUDIT_NEED[lv + 1][it[0]]
		var have: int = int(main.audit_clean()) if it[0] == "clean" else main.region_grade("dragon") if it[0] == "dragon" else main.open_branches().size() if it[0] == "branch" else int(main.audit.get(it[0], 0))
		var full: bool = p[it[0]] >= 1.0
		var amount: String = ("%d%%/%d%%" if it[0] == "clean" else "%d/%d") % [have, need]
		if it[0] == "dragon": # region grades as letters; "-" while the region is closed
			amount = "%s/%s" % [S.GRADES[have] if main.region_open("dragon") else "-", S.GRADES[mini(need, S.GRADES.size() - 1)]]
		u.text = "%s %s" % [it[1], amount]
		u.add_theme_color_override("font_color", Color(0.6, 0.95, 0.6) if full else Color(0.9, 0.9, 0.9))


# ---------- 진열: backpack-style display grids ----------

# One frame for the three placing boards (매대 · 현상금 · 여관): same size, same 4×4 square cells, only the border art differs.
const FRAME_SIZE := Vector2(216, 240)  # art/ui/frame_shelf.png, frame_board.png, frame_inn.png
const FRAME_IN := Vector2(12, 28)      # top-left of the cells: 12 left and right, 28 above, 20 below
const BCELL := Vector2(48, 48)         # 4 × 48 = the whole inside, no gap
const GOLD_COL := Color(1.0, 0.86, 0.45)   # a price
const NIGHT_COL := Color(0.7, 0.8, 1.0)    # a night-tagged price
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
func _chip(parent: Control, icon: String, tip := "", min_w := 0) -> Label:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	box.tooltip_text = tip
	var pic := _pic(_ui(icon))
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


# One tab, three screens: the shelf (진열), the wanted board (게시) and the attic inn (여관), switched over the left picture.
func _shelf_and_board() -> Control:
	var wrap := VBoxContainer.new()
	wrap.name = "진열"
	shelf_page = _display_tab()
	board_page_box = _jobs_tab()
	inn_page = _inn_tab()
	for page in [shelf_page, board_page_box, inn_page]:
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
	shelf_page.visible = which == "진열"
	board_page_box.visible = which == "게시"
	inn_page.visible = which == "여관"


# "< 매대 >" over the left picture of 진열 / 게시 / 여관: one head for all three, the arrows step through them.
func _left_pages() -> Array: # the left boards in arrow order
	return ["진열", "게시", "여관"] if main.inn_room_count() > 0 else ["진열", "게시"] # the attic, once built


# The frame of a placing board and its 4×4 empty cells. kind: "shelf", "board", "inn".
func _draw_frame(c: Control, kind: String) -> void:
	var full := Rect2(Vector2.ZERO, FRAME_SIZE)
	var inner := Rect2(FRAME_IN, BCELL * 4)
	var art := _ui("frame_" + kind)
	if art == null and kind == "board":
		art = _ui("board_wood") # the old plank picture until frame_board.png exists
	if art:
		c.draw_texture_rect(art, full, false)
	else: # drawn stand-ins until the pictures exist
		var dark := Color(0.2, 0.12, 0.06)
		if kind == "shelf": # a display cabinet: crown on top, a plank under every row
			c.draw_rect(full, Color(0.55, 0.33, 0.15))
			c.draw_rect(Rect2(0, 0, FRAME_SIZE.x, 12), Color(0.68, 0.43, 0.2))
			c.draw_rect(inner, Color(0.3, 0.18, 0.09))
		elif kind == "board": # a wooden notice board with four nails
			c.draw_rect(full, Color(0.4, 0.25, 0.13))
			c.draw_rect(inner, Color(0.62, 0.45, 0.28))
			for p in [Vector2(6, 6), Vector2(FRAME_SIZE.x - 6, 6), Vector2(6, FRAME_SIZE.y - 6), FRAME_SIZE - Vector2(6, 6)]:
				c.draw_circle(p, 3.0, Color(0.75, 0.76, 0.8))
		else: # a room: ceiling beam, wall, floor boards
			c.draw_rect(full, Color(0.62, 0.52, 0.4))
			c.draw_rect(Rect2(0, 0, FRAME_SIZE.x, 12), Color(0.36, 0.23, 0.12))
			c.draw_rect(inner, Color(0.5, 0.42, 0.34))
			c.draw_rect(Rect2(0, inner.end.y, FRAME_SIZE.x, FRAME_SIZE.y - inner.end.y), Color(0.45, 0.28, 0.14))
			for x in range(24, int(FRAME_SIZE.x), 36):
				c.draw_line(Vector2(x, inner.end.y), Vector2(x - 8, FRAME_SIZE.y), dark, 1.0)
		c.draw_rect(full, dark, false, 2.0)
		c.draw_rect(inner.grow(1), dark, false, 2.0)
	for y in 4:
		for x in 4:
			var cr := Rect2(FRAME_IN + Vector2(x, y) * BCELL, BCELL).grow(-1)
			c.draw_rect(cr, Color(0, 0, 0, 0.18))
			c.draw_rect(cr, Color(1.0, 0.92, 0.75, 0.24), false, 1.0)
	if kind == "shelf" and art == null: # the planks lie over the cell edges
		for y in range(1, 5):
			c.draw_rect(Rect2(inner.position.x, inner.position.y + y * BCELL.y - 2, inner.size.x, 4), Color(0.68, 0.43, 0.2))


func _left_switch(pic: Control, here: String) -> void:
	var root := pic.get_parent()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.custom_minimum_size = Vector2(BOARD_SIDE_W, 0)
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(col)
	root.move_child(col, pic.get_index())
	root.remove_child(pic)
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
	var title := _header({"진열": "매대", "게시": "현상금"}.get(here, here)) # shown name; `here` stays the page key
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
		b.pressed.connect(func():
			var pages := _left_pages()
			var to: int = pages.find(here) + step
			if to >= 0 and to < pages.size():
				_show_page(pages[to]))
		row.add_child(b)
		arrows.append([b, step])
	row.move_child(arrows[0][0], 0)
	var upkeep := func(): # an end arrow goes clear but keeps its room: the name never shifts
		var pages := _left_pages()
		for a in arrows:
			var to: int = pages.find(here) + a[1]
			var on: bool = to >= 0 and to < pages.size()
			a[0].disabled = not on
			a[0].modulate.a = 1.0 if on else 0.0
	row.visibility_changed.connect(upkeep) # the attic is built on another tab, so showing again is soon enough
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
var inn_chips := []          # 침대 / 매력 / 1박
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
		var rb := _sub_button("방%d" % (i + 1))
		rb.pressed.connect(func(): inn_room = i; inn_sel = -1; refresh())
		inv["bar"].add_child(rb)
		inn_room_btns.append(rb)
	var info := HBoxContainer.new()
	info.add_theme_constant_override("separation", 10)
	inv["bar"].get_parent().add_child(info)
	inv["bar"].get_parent().move_child(info, 1)
	inn_chips = [_chip(info, "member", "침대 수"), _chip(info, "up", "방 매력도"), _chip(info, "gold", "침대 하나의 1박 요금")]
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


func _inn_rect(b: Dictionary) -> Rect2:
	return Rect2(FRAME_IN + Vector2(b["x"], b["y"]) * BCELL, Vector2(_furn_size(b["key"])) * BCELL)


func _moving_key(blocks: Array) -> String: # what a tap on the room would put down
	return inn_key if inn_key != "" else (blocks[inn_sel]["key"] if inn_sel >= 0 else "")


# The room seen from above: plank floor, the two side columns along the walls.
func _draw_inn_floor() -> void:
	var grid := Vector2(S.INN_GRID) * BCELL
	var plank := 16.0
	for i in int(grid.x / plank):
		var x := FRAME_IN.x + i * plank
		var col := Color("8a5a34") if i % 2 == 0 else Color("7d502e")
		if x < FRAME_IN.x + BCELL.x or x >= FRAME_IN.x + grid.x - BCELL.x:
			col = col.darkened(0.22)
		inn_area.draw_rect(Rect2(x, FRAME_IN.y, plank, grid.y), col)
		inn_area.draw_rect(Rect2(x, FRAME_IN.y, 1, grid.y), Color(0, 0, 0, 0.25))
		var y := FRAME_IN.y + 20.0 + (i * 37) % 60 # plank ends, staggered
		while y < FRAME_IN.y + grid.y:
			inn_area.draw_rect(Rect2(x, y, plank, 1), Color(0, 0, 0, 0.25))
			y += 70.0
	for x in [FRAME_IN.x, FRAME_IN.x + grid.x - 4.0]: # the walls' tops
		inn_area.draw_rect(Rect2(x, FRAME_IN.y, 4, grid.y), Color("3a2414"))
	for i in range(1, S.INN_GRID.x):
		inn_area.draw_rect(Rect2(FRAME_IN.x + i * BCELL.x, FRAME_IN.y, 1, grid.y), Color(1, 0.9, 0.7, 0.1))
	for i in range(1, S.INN_GRID.y):
		inn_area.draw_rect(Rect2(FRAME_IN.x, FRAME_IN.y + i * BCELL.y, grid.x, 1), Color(1, 0.9, 0.7, 0.1))


func _on_rug(blocks: Array, i: int) -> bool:
	for j in blocks.size():
		if j != i and S.furn_spot(blocks[j]["key"]) == "rug" and S.furn_cells(blocks[i]).any(func(c): return c in S.furn_cells(blocks[j])):
			return true
	return false


func _draw_inn() -> void:
	_draw_frame(inn_area, "inn")
	_draw_inn_floor()
	var blocks: Array = main.inn_rooms[inn_room]["blocks"]
	var order := range(blocks.size())
	order.sort_custom(func(a, b): return S.furn_spot(blocks[a]["key"]) == "rug" and S.furn_spot(blocks[b]["key"]) != "rug") # rugs lie under
	for i in order:
		var k: String = blocks[i]["key"]
		var rug: bool = S.furn_spot(k) == "rug"
		var r := _inn_rect(blocks[i]).grow(-1 if rug else -6 if _on_rug(blocks, i) else -4) # the rug stays seen round it
		var edge: Color = S.RARITY_COLORS[S.FURNITURE[k]["grade"]]
		var tex := _furn_tex(k)
		if rug: # flat on the boards, the whole cell
			inn_area.draw_rect(r, Color("8e2f28"))
			inn_area.draw_rect(r.grow(-3), Color("d9a441"), false, 1.0)
			inn_area.draw_texture_rect(tex, Rect2((r.get_center() - tex.get_size()).round(), tex.get_size() * 2), false)
			inn_area.draw_rect(r, edge, false, 1.0)
		else:
			tex = _top_tex(k, tex)
			inn_area.draw_rect(Rect2(r.position + Vector2(2, 3), r.size), Color(0, 0, 0, 0.35)) # stands on the floor
			inn_area.draw_rect(r, RARITY_FILL)
			inn_area.draw_rect(r, edge, false, 2.0)
			var sc := maxi(1, floori(minf((r.size.x - 4.0) / tex.get_width(), (r.size.y - 4.0) / tex.get_height())))
			inn_area.draw_texture_rect(tex, Rect2((r.get_center() - tex.get_size() * sc / 2.0).round(), tex.get_size() * sc), false)
	var moving := _moving_key(blocks)
	if moving != "": # dim where it can't go (a tap low on the board pulls a bed up, so those cells count)
		for y in S.INN_GRID.y:
			for x in S.INN_GRID.x:
				if not S.furn_cell_ok(moving, Vector2i(x, mini(y, S.INN_GRID.y - _furn_size(moving).y))):
					inn_area.draw_rect(Rect2(FRAME_IN + Vector2(x, y) * BCELL, BCELL), Color(0, 0, 0, 0.55))
	if inn_sel >= 0 and inn_sel < blocks.size():
		inn_area.draw_rect(_inn_rect(blocks[inn_sel]).grow(-1), Color(1.0, 0.85, 0.3), false, 3.0)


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
		if cell in S.furn_cells(blocks[i]) and (at < 0 or S.furn_spot(blocks[i]["key"]) != "rug"): # a rug only when nothing stands on it
			at = i
	var moving := _moving_key(blocks)
	if e.button_index == MOUSE_BUTTON_RIGHT and at >= 0:
		main.inn_remove(inn_room, at)
		inn_sel = -1
	elif e.button_index != MOUSE_BUTTON_LEFT:
		return
	elif inn_key == "" and at >= 0 and (inn_sel < 0 or at == inn_sel): # pick it
		inn_sel = at
	elif moving != "":
		var to := cell # a bed is two cells tall: a tap in the last row puts it one up
		to.y = mini(to.y, S.INN_GRID.y - _furn_size(moving).y)
		if main.inn_place(inn_room, moving, to, -1 if inn_key != "" else inn_sel):
			inn_key = ""
			inn_sel = -1
	refresh()


# A furniture card: icon in its rarity frame, name, how many are waiting and its 매력도; beds are marked.
func _draw_furn_card(b: Button, k: String) -> void:
	var fu: Dictionary = S.FURNITURE[k]
	_card_icon(b, _furn_tex(k), S.RARITY_COLORS[fu["grade"]])
	var font := get_theme_default_font()
	b.draw_string(font, Vector2(40, 16), fu["name"], HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 44, 12, Color.WHITE)
	var n: int = main.furniture.get(k, 0)
	_draw_segs(b, Vector2(40, 33), [["box", "%d" % n, Color.WHITE if n > 0 else EMPTY_COL], ["up", "%d" % fu["appeal"], GOLD_COL]])
	if fu["bed"]:
		b.draw_string(font, Vector2(b.size.x - 34, 33), "침대", HORIZONTAL_ALIGNMENT_RIGHT, 28, 10, PANE_DIM)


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
	inn_chips[0].text = "침대 %d" % main.room_beds(inn_room)
	inn_chips[1].text = "%d" % main.room_appeal(inn_room)
	inn_chips[2].text = "%dG" % main.room_price(inn_room)
	inn_area.queue_redraw()


# The picked block: picture, name, count, price, and its three buttons (same size, along the bottom).
func _block_card(d: Dictionary) -> void:
	var card: Control = d["info"]
	card.tooltip_text = "다른 칸을 누르면 그리로 옮겨요 (있던 물건은 창고로). 할인·할증은 발주 탭에서"
	d["n"] = _chip(d["sub"], "shelf", "진열 중 / 블록에 들어가는 수")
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
	_show_page("진열")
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
		var done: bool = main.place_replace(selected_slot, palette_key, cell, from[0], from[1]) if not from.is_empty() \
			else main.place_replace(selected_slot, palette_key, cell)
		if done:
			palette_key = ""
			selected_block = -1
	elif selected_block >= 0 and block_armed and i != selected_block: # the picked block moves to the tapped cell (replacing)
		var key: String = main.displays[selected_slot]["blocks"][selected_block]["key"]
		if main.place_replace(selected_slot, key, cell, selected_slot, selected_block) or i < 0:
			selected_block = -1
	elif i >= 0: # pick it
		selected_block = i
		block_armed = true
	hover = {}
	refresh()


func _set_hover(key: String, cell: Vector2i) -> void:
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
	_draw_frame(grid_area, "shelf")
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
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.05, 0.035, 0.025, 0.95) if i != selected_block else Color(0.3, 0.23, 0.1, 0.95)
		box.border_color = Color(1.0, 0.85, 0.3) if i == selected_block else S.RARITY_COLORS[S.product_rarity(b["key"])]
		box.set_border_width_all(2 if i == selected_block else 1)
		box.set_corner_radius_all(3)
		grid_area.draw_style_box(box, r)
		var a := 1.0 if b["units"] > 0 else 0.35 # sold out: faded
		var mid := r.grow(-3)
		var itex := _icon(b["key"])
		if itex: # whole-number scale, centred
			var ts: Vector2 = itex.get_size()
			var sc := maxi(1, floori(minf(mid.size.y / ts.y, mid.size.x / ts.x)))
			grid_area.draw_texture_rect(itex, Rect2((mid.get_center() - ts * sc / 2.0).round(), ts * sc), false, Color(1, 1, 1, a))
		else:
			grid_area.draw_rect(Rect2(mid.get_center() - Vector2(8, 8), Vector2(16, 16)), Color(col, a))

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
	var shown: int = main.stock[key]
	var pub: bool = S.PRODUCTS[key]["storage"] == "pub" # 호프 supplies: never shelved, used from the warehouse
	var held: int = main.backroom.get(key, 0)
	var blk_at: Array = main.block_of(key)
	var night: bool = not blk_at.is_empty() and main.displays[blk_at[0]]["blocks"][blk_at[1]].get("night", false)
	var second := ["box", "%d" % held, Color.WHITE if held > 0 else EMPTY_COL] if pub else ["shelf", "%d/%d" % [shown, main.capacity(key)], Color.WHITE if shown > 0 or not main.displayed(key) else EMPTY_COL]
	for seg in [["moon", "%d" % main.base_price(key), NIGHT_COL] if night else ["gold", "%d" % main.base_price(key), GOLD_COL],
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
func _trophy(k: String) -> Dictionary:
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
	_draw_segs(b, Vector2(40, 33), [["ok", "", Color.WHITE]] if t["got"] else [["bounty", "%d/%d" % [t["have"], t["need"]], Color.WHITE]])


func _refresh_trophy_info(k: String) -> void:
	var p := order_pane
	var t := _trophy(k)
	_pane_head(p, t["tex"], t["name"], "", not t["known"], t["edge"])
	p["price"].get_parent().visible = false
	p["price_up"].visible = false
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
	var cells: int = p["shape"].size()
	b.draw_string(get_theme_default_font(), Vector2(40, 16), p["name"], HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 48 - cells * 8, 12, Color.WHITE)
	for o in p["shape"]:
		b.draw_rect(Rect2(Vector2(b.size.x - 7 - (cells - o.x) * 8, 7), Vector2(7, 7)), CELL_MARK)
	var order_card: bool = b.get_parent() != palette_box
	_draw_stats(b, Vector2(40, 33), key, order_card)
	if order_card: # 발주 keys: the shelf block's price tags after the price, the auto-order mark in the bottom-right corner
		if main.order_settings[key]["auto"]:
			_draw_spin(b, Vector2(b.size.x - 11.0, b.size.y - 11.0))
		return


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
	var ids: Array = main.slot_ids()
	if not selected_slot in ids:
		selected_slot = ids[0]
	if ",".join(ids) != slot_bar_seen:
		slot_bar_seen = ",".join(ids)
		for ch in slot_bar.get_children():
			ch.queue_free()
		for id in ids:
			var b := _sub_button(_slot_name(id))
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
		var night: bool = b.get("night", false)
		_pane_head(block_card, _icon(b["key"]), S.PRODUCTS[b["key"]]["name"], "", false, S.RARITY_COLORS[S.product_rarity(b["key"])])
		block_card["n"].text = "%d/%d" % [b["units"], main.block_cap(b["key"])]
		block_card["n"].add_theme_color_override("font_color", PANE_INK if b["units"] > 0 else EMPTY_COL)
		block_card["price"].text = "%dG" % main.block_price(b)
	grid_area.queue_redraw()


# ---------- 의뢰: client requests and the wanted board ----------

var jobs_seen := -1          # main.jobs_version the list was last built for
var offer_sel := -1          # offer shown in the side pane
var side := {}               # the side pane's live parts: id, info, fee, post, who, odds, sup, n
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
var offer_guard := {}        # offer id -> the region's kit sent along (true when never set)
var offer_supply := {}       # offer id -> potion sent along ("" = none)
var offer_stamina := {}      # offer id -> 스테미너 물약 sent along ("" = none)


# A toggle button in a group; the pressed one stays highlighted in gold.
func _pick_button(text: String, group: ButtonGroup, on: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.button_group = group
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_color_override("font_pressed_color", Color(1.0, 0.85, 0.3))
	b.add_theme_color_override("font_hover_pressed_color", Color(1.0, 0.85, 0.3))
	b.button_pressed = on
	return b
const BOUNTY_NAMES := ["적음", "중간", "많음"]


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
			if not icons.has("used:" + j["monster"]): # the face's opaque part: what has to fill the space
				icons["used:" + j["monster"]] = mt.get_image().get_used_rect()
			var src: Rect2 = Rect2(icons["used:" + j["monster"]])
			var fit := minf(hole.size.x / src.size.x, hole.size.y / src.size.y)
			var sc := floorf(fit * 4.0) / 4.0 if fit >= 0.25 else fit # quarter steps: crisp enough, still fills the room
			var ms := src.size * sc
			c.draw_texture_rect_region(mt, Rect2((hole.get_center() - ms / 2.0).round(), ms), src)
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
const HAZARD_ART := {"meadow": "poison", "forest": "bleed", "mine": "dark", "snow": "cold", "dragon": "fire"} # art/ui/hazard_<this>.png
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
	var segs := [["gold", "-%d" % pay, GOLD_COL], ["star", "%d" % main.job_honor(o.merged({"bounty": pay}, true)), Color(1.0, 0.85, 0.4)]]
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


# Region conquest a job adds, as an "up" chip: +13% (region name on hover).
func _conquest_chip(parent: Control, j: Dictionary) -> void:
	var k: String = main.job_region(j)
	var g: int = main.region_progress[k]["grade"]
	var pct: float = 0.0 if g >= S.GRADES.size() - 1 else S.job_progress(k, g, S.MONSTERS[j["monster"]]["power"] * j["count"])
	_chip(parent, "up", "%s 정복도" % S.REGIONS[k]["name"]).text = "+%d%%" % int(round(pct))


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
			var rb := _sub_button("현상금 %d" % (i + 1))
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
	offer_guard[id] = o.get("guard_pref", true)
	var apply := func():
		main.edit_job(id, presets[offer_pick.get(id, 1)], offer_supply.get(id, ""), offer_guard.get(id, true), offer_stamina.get(id, ""))
	var box := _card(parent)
	box.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL
	var region: String = main.job_region(o)
	var head := HBoxContainer.new() # the wanted paper as on the board | the hunt's name over its rewards
	head.add_theme_constant_override("separation", 8)
	var paper := Control.new()
	paper.custom_minimum_size = Vector2(56, 56)
	paper.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	paper.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	paper.mouse_filter = Control.MOUSE_FILTER_PASS
	paper.tooltip_text = "%s급 이상만 맡아요" % S.MERC_RANKS[_orank(o)]
	paper.draw.connect(func(): _draw_poster(paper, Rect2(Vector2(2, 2), paper.size - Vector2(4, 4)), o))
	head.add_child(paper)
	var named := VBoxContainer.new()
	named.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	named.add_theme_constant_override("separation", 4)
	var title := _header(S.job_title(o))
	title.add_theme_font_size_override("font_size", 14)
	named.add_child(title)
	head.add_child(named)
	box.add_child(head)
	var items := HFlowContainer.new() # the goods, in the basic icon cells
	items.add_theme_constant_override("h_separation", 4)
	var brown := Color(0.55, 0.42, 0.28)
	var haul := {} # material -> the number under its cell, at the picked bounty
	for m in S.REGIONS[region]["loot"]:
		haul[m] = _cell_under(items, _icon(m), brown, "전리품: %s" % S.MATERIALS[m]["name"])
	var sp: Dictionary = o.get("special", {})
	for m in sp:
		_cell_under(items, _icon(m), Color(1.0, 0.6, 0.3), "특별 보상: %s ×%d" % [S.MATERIALS[m]["name"], sp[m]]).text = "×%d" % sp[m]
	named.add_child(items)
	var stats := HBoxContainer.new() # 명예 | 만족도 | 생존률 | 위험
	stats.add_theme_constant_override("separation", 4)
	box.add_child(stats)
	var honor := _stat_cell(stats, "명예", "star", "명예: 성공하면 쌓여요 (대성공 ×1.5, 반반 절반)")
	honor.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	var sat := _stat_cell(stats, "만족도", "emote_happy", "만족도: 이 현상금에 길드원이 맡을 확률")
	var sat_pic: TextureRect = sat.get_parent().get_child(0)
	var surv := _stat_cell(stats, "생존률", "hp", "생존률: 크게 다쳤을 때 살아 돌아올 확률 (체력 물약이 올려요)")
	var hz := _stat_cell(stats, "위험", "hazard_" + HAZARD_ART.get(region, ""), "위험: 대비 물건이 없으면 성공 -%d%%, 사망 ×%.1f" % [int(S.HAZARD_PENALTY * 100), S.HAZARD_DEATH])
	hz.text = S.HAZARD_NAMES.get(region, "")
	if hz.get_parent().get_child(0).texture == null: # no hazard art yet: the kit's own icon
		var hp: TextureRect = hz.get_parent().get_child(0)
		hp.texture = _icon(S.hazard_item(o))
		var he := _item_edge(S.hazard_item(o))
		hp.draw.connect(func(): hp.draw_rect(Rect2(Vector2(-1, -1), hp.size + Vector2(2, 2)), he, false, 1.0))
	var fill := Control.new() # info on top, the touch rows at the bottom
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(fill)
	var lower := HBoxContainer.new() # 비용 coins | potions: 체력 above, 스테미너 and the region's 엘릭서 below
	var coins := HBoxContainer.new()
	coins.add_theme_constant_override("separation", 2)
	coins.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	lower.add_child(coins)
	var split := VSeparator.new()
	split.add_theme_constant_override("separation", 18)
	split.modulate = Color(1, 1, 1, 0.6)
	lower.add_child(split)
	var pots := VBoxContainer.new()
	lower.add_child(pots)
	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 2)
	var srow2 := HBoxContainer.new()
	srow2.add_theme_constant_override("separation", 2)
	var group := ButtonGroup.new()
	var costs := []
	for i in 3: # 적음/중간/많음 as coins with their price struck on them
		var pb := _cell_button(Color(0.55, 0.42, 0.28))
		pb.button_group = group
		pb.button_pressed = offer_pick.get(id, 1) == i
		pb.tooltip_text = "현상금 %s: %dG (성공하면 길드가 내요)" % [BOUNTY_NAMES[i], presets[i]]
		pb.set_meta("gold", presets[i])
		pb.draw.connect(_draw_coin.bind(pb))
		pb.pressed.connect(func():
			offer_pick[id] = i
			apply.call())
		coins.add_child(pb)
		costs.append(pb)
	var sup := {}
	var sta := {}
	for kind in [[S.POTION_TIERS, sup, offer_supply], [S.STAMINA_TIERS, sta, offer_stamina]]:
		var picks: Dictionary = kind[2]
		for spk in kind[0]:
			var k: String = spk
			var sb := _cell_button(_item_edge(k))
			sb.icon = _icon(k)
			sb.tooltip_text = "%s · %s" % [S.PRODUCTS[k]["name"], "의뢰 시간 -%d%%" % int(round(S.STAMINA[k] * 100)) if S.STAMINA.has(k) else "생존률 %d%%" % int(round(main.survival(region, k) * 100))]
			sb.pressed.connect(func():
				picks[id] = "" if picks.get(id, "") == k else k # one tier at a time
				apply.call())
			(srow if is_same(kind[1], sup) else srow2).add_child(sb)
			kind[1][k] = sb
	var gsep := VSeparator.new()
	gsep.modulate = Color(1, 1, 1, 0.4)
	srow2.add_child(gsep)
	var gk: String = S.hazard_item(o)
	var guard := _cell_button(_item_edge(gk)) # the region's kit (해독제, 횃불 …): on by default, tap to leave it home
	guard.icon = _icon(gk)
	guard.set_meta("key", gk)
	guard.set_meta("red", -1)
	guard.tooltip_text = "%s · 클리어률 +%d%%" % [S.PRODUCTS[gk]["name"] if S.PRODUCTS.has(gk) else gk, int(S.HAZARD_PENALTY * 100)]
	guard.pressed.connect(func():
		offer_guard[id] = not offer_guard.get(id, true)
		apply.call())
	srow2.add_child(guard)
	pots.add_child(srow)
	pots.add_child(srow2)
	box.add_child(lower)
	var arow := HBoxContainer.new()
	arow.add_theme_constant_override("separation", 4)
	var auto := _auto_toggle(arow, "자동 게시", func(on): main.set_job_auto(id, on))
	auto.tooltip_text = "켜면 현상금 화면에서 게시판에 붙일 수 있어요"
	auto.set_pressed_no_signal(main.job_auto(id))
	box.add_child(arow)
	side = {"id": id, "o": o, "sat": sat, "sat_pic": sat_pic, "honor": honor, "sup": sup, "sta": sta, "n": S.supply_count(o), "cost": costs, "surv": surv, "guard": guard, "hazard": hz, "haul": haul}


const NONE_LEFT := Color(0.45, 0.45, 0.45, 0.45) # a potion cell with none in the warehouse


# A 36 px pick cell of the hunt card (현상금 coins, potions): a dark square, gold edge while picked.
func _cell_button(edge: Color) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.custom_minimum_size = Vector2(36, 36)
	b.expand_icon = true
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var cs := StyleBoxFlat.new()
		cs.bg_color = Color(0.4, 0.3, 0.12) if st.contains("pressed") else RARITY_FILL
		cs.border_color = Color(1.0, 0.85, 0.3) if st.contains("pressed") else edge
		cs.set_border_width_all(3 if st.contains("pressed") else 2)
		cs.set_corner_radius_all(2)
		cs.set_content_margin_all(2)
		b.add_theme_stylebox_override(st, cs)
	return b


func _draw_coin(b: Button) -> void: # art/ui/gold at 3×, the price struck on it
	var t := _ui("gold")
	if t:
		var sz: Vector2 = t.get_size() * 3.0
		b.draw_texture_rect(t, Rect2(((b.size - sz) / 2.0).round(), sz), false)
	var text := str(b.get_meta("gold"))
	var at := Vector2(0, b.size.y / 2.0 + 4)
	var font := get_theme_default_font()
	var short: bool = b.get_meta("short", false)
	b.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, b.size.x, 12, 4, Color("ffe9a0") if not short else Color("2a0808"))
	b.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, b.size.x, 12, Color("ff6a5a") if short else Color("3c2406"))


# One compartment of a number block: its name small on top, icon + value under it. Returns the value label.
func _stat_cell(parent: Control, caption: String, icon: String, tip: String) -> Label:
	var v := _card(parent)
	v.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.get_parent().tooltip_text = tip
	var c := Label.new()
	c.text = caption
	c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_theme_font_size_override("font_size", 10)
	c.add_theme_color_override("font_color", Color(0.7, 0.65, 0.58))
	v.add_child(c)
	var l := _chip(v, icon, tip)
	l.get_parent().alignment = BoxContainer.ALIGNMENT_CENTER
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
		var posted: bool = o.has("state")
		var reward: int = o["reward"]
		var bounty: int = S.bounty_presets(reward)[offer_pick.get(id, 1)]
		var take: float = S.take_chance(S.job_appeal(reward, bounty))
		for pb in side["cost"]: # red when the purse, less bounties owed, can't cover it (still postable)
			pb.set_meta("short", not posted and main.wallet - main.bounty_owed() < int(pb.get_meta("gold")))
			pb.queue_redraw()
		side["sat"].text = "%d%%" % int(round(take * 100))
		side["sat_pic"].texture = _ui("emote_happy") if take >= 0.7 else _ui("emote_question") if take >= 0.4 else _ui("emote_sad")
		side["sat"].add_theme_color_override("font_color", Color(0.6, 0.95, 0.6) if take >= 0.7 else Color(0.9, 0.9, 0.9) if take >= 0.4 else Color(1.0, 0.45, 0.4))
		for kind in [[side["sup"], offer_supply, side["n"]], [side["sta"], offer_stamina, 1]]: # a potion short in the warehouse can't be picked (and drops off)
			for sp in kind[0]:
				var held: int = main.backroom.get(sp, 0)
				if posted: # what already went on the poster counts as held
					held += int(o.get("supply_n", 0)) if o.get("supply", "") == sp else 1 if o.get("stamina", "") == sp else 0
				var short: bool = held < kind[2]
				var on: bool = kind[1].get(id, "") == sp
				kind[0][sp].disabled = short and not on
				kind[0][sp].set_pressed_no_signal(on)
				kind[0][sp].modulate = NONE_LEFT if held <= 0 and not on else Color(1, 1, 1, 0.75) if short and not on else Color.WHITE # none in: plainly off
		var gb: Button = side["guard"] # the region's kit: on by default; none in stock = dim, red edge
		var gstock: int = main.have_unit(gb.get_meta("key"))
		var gon: bool = offer_guard.get(id, true)
		var red := 1 if gstock <= 0 else 0
		if gb.get_meta("red") != red:
			gb.set_meta("red", red)
			for st in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
				var cs := StyleBoxFlat.new()
				cs.bg_color = Color(0.4, 0.3, 0.12) if st.contains("pressed") else RARITY_FILL
				cs.border_color = Color(1.0, 0.35, 0.3) if red else (Color(1.0, 0.85, 0.3) if st.contains("pressed") else _item_edge(gb.get_meta("key")))
				cs.set_border_width_all(3 if st.contains("pressed") else 2)
				cs.set_corner_radius_all(2)
				cs.set_content_margin_all(2)
				gb.add_theme_stylebox_override(st, cs)
		gb.set_pressed_no_signal(gon)
		gb.modulate = NONE_LEFT if gstock <= 0 else Color.WHITE if gon else Color(1, 1, 1, 0.75)
		var guarded: bool = gon and gstock > 0
		side["hazard"].add_theme_color_override("font_color", Color(0.9, 0.9, 0.9) if guarded else Color(1.0, 0.45, 0.4))
		var preview := o.duplicate() # as it would be with the picked bounty
		preview["bounty"] = bounty
		side["honor"].text = "%d" % main.job_honor(preview)
		var haul: Dictionary = main.loot_mat_range(preview)
		for m in side["haul"]:
			var span: Vector2i = haul[m]
			side["haul"][m].text = "%d" % span.x if span.x == span.y else "%d~%d" % [span.x, span.y]
		var live: float = main.survival(main.job_region(o), offer_supply.get(id, "")) # the region and the potion only
		side["surv"].text = "%d%%" % int(round(live * 100))
		side["surv"].add_theme_color_override("font_color", Color(0.6, 0.95, 0.6) if live >= 0.7 else Color(0.9, 0.9, 0.9) if live >= 0.5 else Color(1.0, 0.45, 0.4))


# ---------- 용병: the guild's mercenary roster ----------

var merc_box: VBoxContainer
var merc_seen := ""          # merc ids the list was built for
var merc_rows := {}          # merc id -> inventory slot
var hire_sel := -1           # 고용 card picked
var fallen_sel := -1         # 추모 card picked
var merc_page := 0           # 길드원 sub-tab: 0 명단, 1 고용, 2 추모
var fallen_seen := -1
var merc_sel := -1           # member shown on the right
var merc_pane := {}          # the inventory split's parts
const MERC_STATES := {"idle": "대기", "visit": "방문 중", "job": "의뢰 중"}


func _gear_key(kind: String, tier: int) -> String: # tier 0 = none (""), 1..3 = the product with that gear and tier
	for k in S.PRODUCTS:
		var p: Dictionary = S.PRODUCTS[k]
		if p.get("gear", "") == kind and p.get("gear_tier", 0) == tier:
			return k
	return ""


func _gear_name(kind: String, tier: int) -> String:
	var k := _gear_key(kind, tier)
	return S.PRODUCTS[k]["name"] if k != "" else "없음"


func _plus(n: int) -> String: # forge reinforcement
	return " +%d" % n if n > 0 else ""


func _merc_tab() -> Control:
	merc_box = VBoxContainer.new()
	merc_box.name = "길드원"
	var inv := _std_tab(merc_box) # the 진열 frame: info card left, card bag right with 명단 | 고용 | 추모 on top
	merc_pane = inv
	for i in 3:
		var mb := _sub_button(["명단", "고용", "추모"][i])
		mb.set_meta("page", i)
		mb.pressed.connect(func(): merc_page = i)
		inv["bar"].add_child(mb)
	var gap := Control.new() # the chips sit at the bar's right end
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inv["bar"].add_child(gap)
	inv["count"] = _chip(inv["bar"], "member", "길드원 / 정원")
	inv["count"].get_parent().size_flags_vertical = Control.SIZE_SHRINK_CENTER
	inv["clock"] = _chip(inv["bar"], "clock", "다음 지원자까지")
	inv["clock"].get_parent().size_flags_vertical = Control.SIZE_SHRINK_CENTER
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
	var stats := GridContainer.new() # status-window lines: name, bar, number, (+gear) in green
	stats.columns = 4
	stats.add_theme_constant_override("h_separation", 4)
	stats.add_theme_constant_override("v_separation", 1)
	inv["stat"] = {}
	for sd in STAT_BARS:
		var nl := Label.new()
		nl.text = sd[1]
		nl.add_theme_font_size_override("font_size", 11)
		stats.add_child(nl)
		var gauge := Control.new()
		gauge.custom_minimum_size = Vector2(0, 8)
		gauge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gauge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		gauge.set_meta("v", 0.0)
		gauge.set_meta("b", 0.0)
		var col: Color = sd[2]
		gauge.draw.connect(func(): _draw_stat_bar(gauge, col))
		stats.add_child(gauge)
		var vl := Label.new()
		vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		vl.custom_minimum_size = Vector2(26, 0)
		vl.add_theme_font_size_override("font_size", 11)
		stats.add_child(vl)
		var bl := Label.new() # what gear added, green; hidden at 0
		bl.custom_minimum_size = Vector2(34, 0)
		bl.add_theme_font_size_override("font_size", 10)
		bl.add_theme_color_override("font_color", Color(0.5, 0.9, 0.5))
		stats.add_child(bl)
		inv["stat"][sd[0]] = {"bar": gauge, "v": vl, "b": bl}
	mbody.add_child(stats)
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
	var kit := HBoxContainer.new() # 사정 icon, then the weapon and armour slots
	kit.add_theme_constant_override("separation", 4)
	var quirk := PanelContainer.new() # the trait icon (or its name until the art exists); the description is its tooltip
	quirk.mouse_filter = Control.MOUSE_FILTER_PASS
	quirk.custom_minimum_size = Vector2(36, 36)
	quirk.add_theme_stylebox_override("panel", _slot_box())
	var qc := CenterContainer.new()
	qc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var qpic := _pic(null, 2)
	qc.add_child(qpic)
	var qlab := Label.new()
	qlab.add_theme_font_size_override("font_size", 10)
	qc.add_child(qlab)
	quirk.add_child(qc)
	kit.add_child(quirk)
	inv["quirk"] = quirk
	inv["quirk_pic"] = qpic
	inv["quirk_lab"] = qlab
	var gear := {}
	for kind in ["weapon", "armor", "trinket"]:
		var gs := PanelContainer.new()
		gs.custom_minimum_size = Vector2(36, 36)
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
		kit.add_child(gs)
		gear[kind] = {"slot": gs, "pic": gp, "empty": gs.get_theme_stylebox("panel")}
	mbody.add_child(kit)
	inv["gear"] = gear
	var rec := HBoxContainer.new()
	rec.add_theme_constant_override("separation", 8)
	inv["wins"] = _chip(rec, "ok", "의뢰 성공")
	inv["fails"] = _chip(rec, "fail", "의뢰 실패")
	inv["spent"] = _chip(rec, "gold", "길드에서 쓴 돈")
	mbody.add_child(rec)
	inv["since"] = _pane_text(mbody)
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
	var act := _foot_button(inv["foot"], "") # 고용 (gold N) or 부활 (star N): the words and the sum drawn inside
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
	var ae := Label.new()
	ae.text = ")"
	ain.add_child(ae)
	for l in [aw, ae]:
		l.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
	act.add_child(ain)
	act.pressed.connect(func():
		if merc_page == 1:
			main.hire(hire_sel)
		elif merc_page == 2 and main.revive(fallen_sel):
			fallen_seen = -1)
	inv["act"] = act
	inv["act_word"] = aw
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
		return ["휴식 %d초" % ceili(m["rest_t"]), Color(1.0, 0.45, 0.4), "휴식"]
	if m["state"] == "garrison" and S.REGIONS.has(m.get("post", "")):
		return ["지부 · %s" % S.REGIONS[m["post"]]["name"], Color(0.6, 0.85, 1.0), "지부"]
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
	var full: bool = main.mercs.size() >= main.member_cap()
	for mb in p["bar"].get_children():
		if mb is Button:
			mb.set_pressed_no_signal(mb.get_meta("page", 0) == merc_page)
	p["count"].text = "%d / %d" % [main.mercs.size(), main.member_cap()]
	p["count"].add_theme_color_override("font_color", (Color(1.0, 0.45, 0.4) if merc_page == 1 else Color(1.0, 0.85, 0.4)) if full else Color(0.9, 0.9, 0.9)) # 고용: full = why the button is off
	p["count"].get_parent().visible = merc_page != 2
	p["clock"].get_parent().visible = merc_page == 1
	var ht := int(main.hire_t)
	p["clock"].text = "%d:%02d" % [ht / 60, ht % 60]
	# rebuild the cards when the page or its list changes
	var key := "%d|" % merc_page
	if merc_page == 0:
		key += ",".join(main.mercs.map(func(m): return "%d:%d:%s" % [m["id"], m["rank"], str(m.get("revealed", true))]))
	elif merc_page == 1:
		key += str(main.hire_pool)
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
		elif merc_page == 1:
			for i in main.hire_pool.size():
				var h: Dictionary = main.hire_pool[i]
				var hi: int = i
				merc_rows[i] = _card_button(grid, func(b): _draw_person_card(b, _portrait(S.TOWNSFOLK[0]), int(h["rank"]), false, "낯선 용병",
					[["gold", "%d" % int(h["cost"]), GOLD_COL]]), func(): hire_sel = hi)
		else:
			for i in main.fallen.size():
				var f: Dictionary = main.fallen[i]
				var fi: int = i
				merc_rows[i] = _card_button(grid, func(b): _draw_person_card(b, _portrait(f["sprite"]), int(f["rank"]), f.get("revealed", true),
					f["name"], [["", "%d일차" % int(f["day"]), Color(0.7, 0.7, 0.7)]], true), func(): fallen_sel = fi)
	# the pick: kept if still there, else the first card
	var sel: int = [merc_sel, hire_sel, fallen_sel][merc_page]
	if not merc_rows.has(sel):
		sel = merc_rows.keys()[0] if not merc_rows.is_empty() else -1
		if merc_page == 0: merc_sel = sel
		elif merc_page == 1: hire_sel = sel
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
		var st := _merc_state(m)
		p["state"].text = st[0]
		p["state"].add_theme_color_override("font_color", st[1])
		p["lost"].visible = false
		act.visible = false
	elif merc_page == 1:
		var h: Dictionary = main.hire_pool[sel]
		_pane_head(p, _portrait(S.TOWNSFOLK[0]), "낯선 용병", "", false, S.RARITY_COLORS[TIER_EDGE[int(h["rank"])]])
		p["pic"].modulate = Color(0, 0, 0, 0.85)
		_set_badge(p["badge"], int(h["rank"]))
		p["state"].text = "지원자"
		p["state"].add_theme_color_override("font_color", Color(0.6, 0.9, 0.6))
		p["mbody"].visible = false
		p["lost"].visible = false
		act.visible = true
		p["act_word"].text = "고용 ("
		p["act_cost"].get_parent().get_child(0).texture = _ui("gold")
		p["act_cost"].text = "%d" % int(h["cost"])
		p["act_cost"].add_theme_color_override("font_color", GOLD_COL if main.wallet >= int(h["cost"]) else Color(1.0, 0.45, 0.4))
		off = full or main.wallet < int(h["cost"])
		act.tooltip_text = "정원이 찼어요" if full else ("골드가 모자라요" if off else "")
	else:
		var f: Dictionary = main.fallen[sel]
		var known: bool = f.get("revealed", true)
		if f.has("merc"):
			_fill_merc(f["merc"], known)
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
		if f.has("merc"):
			var c: int = S.revive_cost(int(f["rank"]))
			p["act_word"].text = "부활 ("
			p["act_cost"].get_parent().get_child(0).texture = _ui("star")
			p["act_cost"].text = "%d" % c
			p["act_cost"].add_theme_color_override("font_color", Color(1.0, 0.85, 0.4) if main.honor >= c else Color(1.0, 0.45, 0.4))
			off = full or main.honor < c
			act.tooltip_text = "정원이 찼어요" if full else ("명예가 모자라요" if off else "")
	act.modulate = Color(1, 1, 1, 0.45) if off else Color.WHITE
	if act.disabled != off:
		act.disabled = off


# A status bar: dark track, the stat in its colour, the part gear added lighter at the end.
func _draw_stat_bar(c: Control, col: Color) -> void:
	var w := c.size.x
	var h := c.size.y
	c.draw_rect(Rect2(0, 0, w, h), Color(0, 0, 0, 0.45))
	var v: float = c.get_meta("v")
	var b: float = minf(c.get_meta("b"), v)
	c.draw_rect(Rect2(0, 0, roundf(w * (v - b)), h), col)
	if b > 0.0:
		c.draw_rect(Rect2(roundf(w * (v - b)), 0, roundf(w * b), h), col.lightened(0.45))
	c.draw_rect(Rect2(0, 0, w, h), Color(0, 0, 0, 0.6), false, 1.0)


# The info card for a member (or a fallen one's record).
func _fill_merc(m: Dictionary, known: bool) -> void:
	var p := merc_pane
	_pane_head(p, _portrait(m["sprite"]), main.merc_label(m), "", not known, S.RARITY_COLORS[TIER_EDGE[clampi(int(m["rank"]), 0, TIER_EDGE.size() - 1)]])
	_set_badge(p["badge"], m["rank"])
	p["mbody"].visible = true
	var base: Vector2i = S.merc_stats(int(m["rank"])) # bars: full at 1.5x a fresh member of the rank; speed full at 2.0
	var gb: Dictionary = S.gear_bonus(m)
	var spd: float = S.merc_spd(m)
	var vals := {"hp": [float(m["hp"]), float(gb["hp"]), base.x * 1.5, "%d" % m["hp"], "(+%d)" % gb["hp"]],
		"atk": [float(m["atk"]), float(gb["atk"]), base.y * 1.5, "%d" % m["atk"], "(+%d)" % gb["atk"]],
		"spd": [spd, float(gb["spd"]), 2.0, "%.2f" % spd, "(+%.2f)" % gb["spd"]]}
	for sk in vals:
		var a: Array = vals[sk]
		var row: Dictionary = p["stat"][sk]
		row["bar"].set_meta("v", clampf(a[0] / a[2], 0.0, 1.0))
		row["bar"].set_meta("b", clampf(a[1] / a[2], 0.0, 1.0))
		row["bar"].queue_redraw()
		row["v"].text = a[3]
		row["b"].text = a[4] if a[1] > 0.0001 else ""
	var top: bool = m["rank"] >= S.MERC_RANKS.size() - 1
	var need: int = S.merc_exp_need(m["rank"])
	p["xbar"].visible = true
	p["xbar"].set_meta("v", 1.0 if top else clampf(float(m["exp"]) / maxf(need, 1.0), 0.0, 1.0))
	p["xbar"].set_meta("t", "MAX" if top else "%d/%d" % [m["exp"], need])
	p["xbar"].queue_redraw()
	var qk: String = m.get("trait", "")
	var tr: Dictionary = S.MERC_TRAITS.get(qk, {})
	var qt: Texture2D = _ui("quirk_" + qk) if known else null
	p["quirk_pic"].texture = qt
	if qt:
		p["quirk_pic"].custom_minimum_size = qt.get_size() * 2
	p["quirk_pic"].visible = qt != null
	p["quirk_lab"].text = "" if qt else (tr.get("name", "-").left(2) if known else "?")
	p["quirk"].tooltip_text = ("사정: %s\n%s" % [tr.get("name", "-"), tr.get("desc", "")]) if known else "사정: ??? (정체가 공개되면 알 수 있어요)"
	p["trust"].get_parent().visible = not known
	p["trust"].text = "신뢰 %d/3" % mini(m.get("wins", 0), 3)
	var g: Dictionary = m.get("gear", {})
	var pl: Dictionary = m.get("plus", {})
	for kind in p["gear"]:
		var gk := _gear_key(kind, g.get(kind, 0))
		var gt := _icon(gk) if gk != "" else null
		p["gear"][kind]["pic"].texture = gt
		p["gear"][kind]["slot"].add_theme_stylebox_override("panel", _edge_box(_item_edge(gk)) if gt else p["gear"][kind]["empty"])
		if gt:
			p["gear"][kind]["pic"].custom_minimum_size = gt.get_size() * maxi(1, floori(30.0 / maxf(gt.get_width(), gt.get_height())))
		p["gear"][kind]["slot"].tooltip_text = (GEAR_NAMES[kind] + " " + _gear_name(kind, g.get(kind, 0)) + _plus(pl.get(kind, 0))) if gt else "%s 칸 (비어 있음)" % GEAR_NAMES[kind]
	p["wins"].text = "%d" % m.get("wins", 0)
	p["fails"].text = "%d" % m.get("fails", 0)
	p["spent"].text = "%dG" % m.get("spent", 0)
	p["since"].text = "가입 %d일차 · 처치 %d" % [m.get("joined", 1), m.get("kills", 0)]


# ---------- 요리: pub dishes made from monster materials ----------

var dish_box: VBoxContainer
var dish_rows := {}          # dish -> inventory slot
var dish_none: Label
var dish_sel := ""           # dish shown on the left ("" = none touched)
var dish_group := 0          # 요리 tab shows: 0 dishes, 1 drinks, 2 데코, 3 sets
var deco_rows := {}          # 데코 product -> its card
var deco_sel := ""           # 데코 shown on the left
var dish_set_rows := []      # the 세트 칸 cards (a pool of S-max; main.set_slots() of them show)
var set_sel := 0             # 세트 칸 shown on the left
var dish_hand := ""          # 세트: the dish, drink, 쟁반 or 인형 taken from its pane; a tap on a 세트 card puts it there
var dish_set_tmp := ["", "", "", ""] # the first empty 칸 while it is no set yet: [dish, drink, 쟁반, 인형]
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
	for i in 4:
		var gb := _sub_button(["요리", "술", "데코", "세트"][i])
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
	_auto_foot(inv, "자동 조리", func(v):
		if dish_group == 3:
			main.set_set_on(_set_list()[set_sel], v)
		elif dish_group == 2:
			main.craft_settings[deco_sel]["auto"] = v
		else:
			main.set_dish_on(dish_sel, v), func(n):
		if dish_group == 3:
			main.set_set_prio(_set_list()[set_sel], n)
		elif dish_group == 2:
			main.set_craft_prio(deco_sel, n)
		else:
			main.set_dish_prio(dish_sel, n))
	inv["to_set"] = _foot_button(inv["foot"], "세트") # under [자동 …]: take this one to the 세트 cards
	inv["to_set"].pressed.connect(func(): _to_set(deco_sel if dish_group == 2 else dish_sel))
	inv["unset"] = _foot_button(inv["foot"], "세트 해제") # a 세트: under its [자동 조리]
	inv["unset"].pressed.connect(func(): _set_clear(set_sel))
	var plus := Label.new() # the 세트 pane's face while no 쟁반 is in
	plus.text = "+"
	plus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plus.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	plus.add_theme_color_override("font_color", Color(1, 1, 1, 0.45))
	plus.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	plus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inv["pic_frame"].add_child(plus)
	inv["plus"] = plus
	for i in 4: # as many as 세트 메뉴판 can ever open: [요리][술][쟁반][인형], put there from the other groups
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


# art/ui/set_<n>.png, the picture this 세트 was given; null (the 쟁반 stands in) until it is drawn.
func _set_pic(dish: String) -> Texture2D:
	var n: int = main.dishes[dish].get("set_icon", -1) if dish != "" else -1
	return _ui("set_%d" % n) if n >= 0 else null


# The 세트 칸, in order: a set's dish, or "" for an empty one (main.set_slots() of them).
func _set_list() -> Array:
	var out: Array = dish_rows.keys().filter(func(x): return not S.DISHES[x].get("drink", false) and main.dishes[x]["set"] != "")
	while out.size() < main.set_slots():
		out.append("")
	return out.slice(0, dish_set_rows.size())


# [세트] on a dish, drink or 데코: take it in hand; the right side turns into the 세트 cards, the left shows the picked
# set's four places: a tap on those (or on a card) puts it in.
func _to_set(k: String) -> void:
	dish_hand = k
	dish_group = 3


# A tap on 세트 card i: what is in hand goes there; with empty hands the card is picked.
func _set_card_tap(i: int) -> void:
	if dish_hand == "":
		set_sel = i
	else:
		_set_put(i, dish_hand)


func _set_kind(h: String) -> int: # which of the four places: [요리][술][쟁반][인형]
	return (3 if S.PRODUCTS[h].has("doll") else 2) if S.PRODUCTS.has(h) else 1 if S.DISHES[h].get("drink", false) else 0


func _set_clear(i: int) -> void:
	var cur: String = _set_list()[i]
	if cur != "":
		main.set_dish_set(cur, "")
	else:
		dish_set_tmp = ["", "", "", ""]


# Dish, drink, 쟁반 or 인형 h into 세트 칸 i (over what is there). An empty 칸 becomes a set once dish and drink are both in.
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
		else: # another dish with the same drink, 쟁반 and 인형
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
	var shown := [has[0] or not has[1], has[1], not decos.is_empty(), has[0] and has[1]]
	if not shown[dish_group]:
		dish_group = 0
	if dish_group < 2 and not has[dish_group] and has[1 - dish_group]:
		dish_group = 1 - dish_group
	for i in dish_pane["groups"].get_child_count():
		dish_pane["groups"].get_child(i).visible = shown[i]
		dish_pane["groups"].get_child(i).set_pressed_no_signal(i == dish_group)
	var p := dish_pane
	var sets_on := dish_group == 3
	p["plus"].visible = false
	p["rest"].visible = not sets_on
	if not sets_on: # a 세트 shows its own in _refresh_sets: hiding a button, even for an instant, drops the press on it
		p["ings"].visible = true
		p["foot"].visible = true
		p["auto"].visible = true
		p["prow"].visible = true
		p["unset"].visible = false
	p["to_set"].visible = not sets_on and shown[3]
	p["auto"].text = "자동 제작" if dish_group == 2 else "자동 조리"
	p["appeal"].get_parent().visible = not sets_on
	if dish_group != 2:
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
	if dish_group == 2:
		_refresh_decos(decos)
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
	p["auto"].modulate = Color.WHITE if main.dish_ready(k) else Color(1, 1, 1, 0.5) # nothing to cook it with: as good as off
	_prio_paint(p, int(st.get("prio", 3)))


# [데코]: the cards, and on the left the picked one as a dish is shown: what it takes, how many are in, auto and [세트].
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
	p["auto"].modulate = Color.WHITE
	_prio_paint(p, int(main.craft_settings[deco_sel]["prio"]))


func _draw_deco_card(b: Button, k: String) -> void:
	_card_icon(b, _icon(k), _item_edge(k), true)
	b.draw_string(get_theme_default_font(), Vector2(40, 16), S.PRODUCTS[k]["name"], HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 64, 12, Color.WHITE)
	_draw_segs(b, Vector2(40, 33), [["emote_love", "%d" % S.deco_appeal(k), APPEAL_COL], ["box", "%d" % main.backroom.get(k, 0), Color.WHITE]])
	_draw_prio(b, int(main.craft_settings[k]["prio"]), main.craft_settings[k]["auto"])


# The 세트 group: the cards on the right. The left shows what is in hand (picture and name), or the picked set:
# its 쟁반 and name, its four places, and its own [자동 조리] and 1..5.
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
	p["foot"].visible = any
	p["unset"].visible = any
	p["prow"].visible = made_one
	p["auto"].visible = made_one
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
	p["auto"].text = "자동 조리"
	p["auto"].set_pressed_no_signal(main.dishes[cur]["set_on"]) # on or off by hand, in stock or not: the card's ⟳ says whether it runs
	p["auto"].modulate = Color.WHITE
	_prio_paint(p, int(main.dishes[cur]["set_prio"]))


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
		if main.dishes[cur]["set_on"]: # the same ⟳ in the same corner as on the 요리 and 술 cards
			_draw_spin(b, Vector2(b.size.x - 11.0, b.size.y - 11.0), not main.set_ready(cur))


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


# The tip box for what is under at: a near-black card with a gold edge, the name in gold (its picture in a framed cell
# when there is one), a thin line, then what it does in small grey.
func _tip_open(at: Vector2, hover: bool) -> void:
	tip_key = ""
	var parts := _tip_split(_hold_text(_ctl_at(self, at), at))
	if tip_key != "": # every item: its name and what it is, framed in its rarity colour
		var lines: Array = [ITEM_DESC.get(tip_key, "")]
		var fx := _potion_fx(tip_key)
		if not fx.is_empty():
			lines.append(fx[1])
		parts = [parts[0], "\n".join(lines.filter(func(x): return x != ""))]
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
	if parts[1] != "":
		var line := ColorRect.new()
		line.color = Color(1.0, 0.85, 0.45, 0.35)
		line.custom_minimum_size = Vector2(0, 1)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.visible = head.visible
		v.add_child(line)
		var l := Label.new()
		l.text = parts[1]
		l.add_theme_font_size_override("font_size", 11)
		l.add_theme_color_override("font_color", Color(0.78, 0.76, 0.72))
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if parts[1].length() > 22: # long ones wrap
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


# Sets the tip up for an item (rarity colour) and returns its name.
func _tip_item(key: String) -> String:
	tip_key = key
	tip_edge = _item_edge(key)
	for table in [S.PRODUCTS, S.MATERIALS, S.DISHES, S.FURNITURE]:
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
var fx_sound_on := true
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
		fx_sound_on = bool(cfg.get_value("fx", "sound", true))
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
		"cleaner", "guard", "crystal", "parttime", "selfcheck", "toilet":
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
