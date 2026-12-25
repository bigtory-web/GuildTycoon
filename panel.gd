extends PanelContainer
# Detail panel that opens above the guild strip: ordering, loot buying, workshop, map, upgrades, stats.
# Reads and calls into main.gd.

var main # main.gd instance
var S # main.gd script, for its constants and static funcs
var order_rows := {}      # product -> inventory slot
var order_sel := ""
var trophy_rows := {}        # 창고 [트로피]: trophy id or "relic:<monster>" -> its card
var order_pane := {}
var upgrade_pane := {}    # the 연구 tab pane (a _std_tab): left detail, right list
var selected_upgrade := "fridge"
var stat := {}            # 정보 tab: name -> the number's Label
var audit_ui := {}        # 영수증 승급: "head" and one text per goal toward the next guild rank (all full = promoted at once)
const RARITY_FILL := Color(0.0, 0.0, 0.0, 0.38) # inside a rarity frame: a bit darker than around it
const AUDIT_ITEMS := [["gold", "최고 일매출", "최고 일매출 (승급 뒤 하루에 가장 많이 번 골드)"], ["sold", "매대 판매", "매대 판매 수 (승급 뒤 판 물건 개수)"], ["pub", "호프 판매", "호프 판매 수 (승급 뒤 낸 요리·술 개수)"], ["meadow", "초원", "초원 지역 등급"], ["forest", "어둠의 숲", "어둠의 숲 지역 등급"], ["mine", "버려진 광산", "버려진 광산 지역 등급"], ["dragon", "용의 둥지", "용의 둥지 지역 등급"]] # [key, short name, tip]
var top_cells: Array = [] # 영수증 많이 팔린 것: {cell, pic, n, frame}
var guild_label: Label
var guild_cards := []     # 영수증: the 승급 and 기록 cards, shown with today only
var mat_labels := {}      # material -> inventory slot
var store_cat := "shelf"     # 창고 sub-tab: "shelf" 진열, "mat" 재료, "pub" 생산
var mat_pane := {}
var craft_rows := {}      # product -> inventory slot
var craft_cat := "potion" # 제작 sub-tab: a kind from _craft_kind

# by kind (2026-12-14 사용자): the grade still shows as the cards' edge colour. 접시·인형 are made from the 요리 tab.
const CRAFT_CATS := [["potion", "물약"], ["goods", "상품"], ["fest", "행사"]] # 보석 and the 대장간 판 stay hidden in this trial (2026-12-18)
const PART_NAMES := {"weapon": "무기", "head": "투구", "body": "갑옷"}
const CELL_MARK := Color(0.85, 0.75, 0.55) # the little squares on a card: shelf cells it takes
const ITEM_DESC := { # the hover / long-press tip of an item
	"herb": "상처에 바르는 흔한 풀", "bread": "오래 가는 딱딱한 빵", "scroll": "위험할 때 길드로 돌아오는 주문", "torch": "어두운 길을 밝혀요",
	"rope": "절벽과 갱도에서 필수", "antidote": "독을 풀어 줘요", "map": "던전의 길이 그려져 있어요", "tent": "먼 길에서 밤을 지내요",
	"potion": "의뢰에 함께 보내요", "potion2": "의뢰에 함께 보내요", "potion3": "의뢰에 함께 보내요",
	"stamina": "의뢰에 함께 보내요", "stamina2": "의뢰에 함께 보내요", "stamina3": "의뢰에 함께 보내요",
	"elixir_meadow": "독 의뢰에 보내면 대비 +1칸", "elixir_forest": "출혈 의뢰에 보내면 대비 +1칸", "elixir_mine": "어둠 의뢰에 보내면 대비 +1칸",
	"elixir_snow": "냉기 의뢰에 보내면 대비 +1칸", "elixir_dragon": "화염 의뢰에 보내면 대비 +1칸",
	"herb_pouch": "약초를 담는 질긴 가죽 주머니", "jelly_jerky": "젤리를 발라 말린 고기", "jelly_polish": "장비를 반짝이게 닦아요",
	"shroom_pie": "버섯과 고기를 넣은 파이", "jelly_balm": "얼지 않는 젤리 연고", "ice_necklace": "원석과 얼음으로 엮은 목걸이",
	"scale_charm": "용 비늘에 약초를 꿴 부적", "frost_scale": "서리가 내려앉은 비늘 장식",
	"frost": "녹지 않는 얼음 결정", "icecandy": "차갑고 달콤한 얼음 사탕", "coldflask": "늘 차가운 냉기 물병", "skewer": "불에 구운 고기 꼬치", "emberstone": "식지 않는 불씨 돌", "lavabread": "뜨끈한 용암 빵", "ice_jelly": "탱글탱글 차가운 젤리", "frost_shroom": "서리에 절인 아삭한 버섯", "ice_arrows": "맞으면 얼어붙는 화살 묶음", "frost_fan": "부치면 찬바람이 부는 부채", "ice_statue": "녹지 않는 얼음 조각", "sulfur_candle": "노란 불꽃이 오래 타는 초", "lava_shroom": "용암에 구운 쫄깃한 버섯", "fire_pot": "식지 않는 무쇠 냄비", "scale_brazier": "용 비늘로 두른 화로", "tail_bbq": "육즙 가득한 용꼬리 구이", "head_meadow": "새내기의 가죽 두건", "body_meadow": "가볍고 질긴 가죽옷", "wpn_meadow": "허리춤에 차는 단검",
	"head_forest": "숲에 녹아드는 모자", "body_forest": "나뭇잎 빛깔 조끼", "wpn_forest": "멀리 쏘는 사냥 활",
	"head_mine": "갱도에서 머리를 지켜요", "body_mine": "묵직한 강철 가슴받이", "wpn_mine": "바위도 쪼개는 도끼",
	"head_snow": "귀까지 덮는 털모자", "body_snow": "눈보라를 견디는 털옷", "wpn_snow": "얼음을 벼린 창",
	"head_dragon": "불길을 막는 비늘 투구", "body_dragon": "용의 비늘로 엮은 갑옷", "wpn_dragon": "용도 베는 대검",
	"wpn_meadow_a": "처음 당겨 보는 나무 활", "wpn_meadow_m": "풀 향기 나는 지팡이",
	"wpn_forest_k": "덤불을 가르는 검", "wpn_forest_m": "옹이 진 숲 지팡이",
	"wpn_mine_a": "갱도에서 쓰는 석궁", "wpn_mine_m": "어둠을 밝히는 지팡이",
	"wpn_snow_a": "서리 맺힌 활", "wpn_snow_m": "차가운 수정 지팡이",
	"wpn_dragon_a": "용의 뼈로 깎은 활", "wpn_dragon_m": "불꽃이 도는 지팡이",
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
	"fur_mitten": "손끝까지 따뜻해요", "jelly_candy": "말랑하고 달콤한 사탕", "herb_tea": "쌉쌀한 들판의 차", "fur_pillow": "야영에서도 푹 자요", "silk_net": "끈적하고 질긴 그물", "leather_flask": "물이 새지 않아요", "smoked_meat": "오래 두고 먹어요", "silk_scarf": "비단처럼 부드러워요", "bone_flute": "갱도에 울리는 소리", "dried_shroom": "향이 짙어져요", "gem_ring": "투박하게 박은 원석", "iron_lantern": "젤리 기름으로 오래 타요", "fur_earmuff": "눈보라에도 귀가 멀쩡", "frost_lamp": "차갑게 빛나는 등불", "ice_meat": "얼음에 재운 고기", "bone_sled": "설원을 미끄러져요", "sulfur_match": "어디서든 불이 붙어요", "tail_jerky": "씹을수록 뜨거워요", "dragon_bone": "용의 기운이 깃든 부적", "fire_ring": "손가락이 따끈해요", "deco_vase": "식탁에 들꽃 한 송이", "deco_lace": "섬세한 식탁보", "deco_bonecandle": "으스스한 분위기", "deco_frostflower": "녹지 않는 서리꽃", "deco_censer": "화산의 향이 피어요", "fur_stool": "폭신한 작은 의자", "bookshelf": "모험 이야기가 가득", "bone_chair": "묘하게 편해요", "bed_silk": "거미줄로 짠 이불", "deco_frostlamp": "방이 은은하게 시원해요", "deco_brazier": "밤새 따뜻한 불", "bed_royal": "왕도 부러워할 침대", "deco_statue": "길드의 자랑",
	"deco_leaf": "싱싱한 잎을 깔아요", "deco_fur": "포근한 깔개", "deco_iron": "묵직한 접시", "deco_gem": "반짝이는 접시", "deco_ice": "끝까지 시원해요", "deco_dragon": "접시부터 전설",
}
const STAT_LINES := [["hp", "체력"], ["atk", "공격력"], ["mag", "마력"]]
var craft_sel := ""           # "" = nothing touched: the info pane stays empty
var craft_pane := {}
var craft_status: Label
var region_action: Button
var selected_region := "meadow"
var tabs: TabContainer
var receipt_tab: Control
var report_view: Control   # the list of one request's 보고서, over the 의뢰 list like the 전투 화면
var report_id := -1          # the request it shows (-1 = closed)
var map_list_sc: Control     # the 의뢰 list column (hidden while a 보고서 list covers it)
var report_box: VBoxContainer
var report_seen := ""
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
	tabs.tabs_visible = false # main.tab_bar along the bottom picks the tab
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(tabs)
	tabs.tab_changed.connect(func(_i): order_sel = ""; map_pick = ""; _close_battle()) # 창고 opens on its first card
	tabs.add_child(_shelf_and_board()) # 진열 first
	store_root = _order_tab() # no tab of its own (2026-12-15 사용자): 제작 [발주][식재료] and 관리 [재료][트로피] show it
	var craft := _craft_tab()
	tabs.add_child(craft)
	craft.add_child(store_root)
	store_root.visible = false
	tabs.add_child(_map_tab())
	tabs.add_child(_merc_tab())
	merc_box.add_child(_gear_tab()) # 12-19 사용자: 장비 lives inside 관리, next to [길드원]

	tabs.add_child(_upgrade_tab())
	tabs.add_child(_shop_tab()) # after 연구: opens with the attic
	receipt_tab = _receipt_tab()
	tabs.add_child(receipt_tab)
	tabs.add_child(_todo_tab())
	refresh()


# Tabs with nothing open yet stay out of the tab row (order kept, no gaps); a hidden current tab falls back to the first shown.
func _refresh_tab_shown() -> void:
	var hide := {"의뢰": main.quest_hides_jobs(), "연구": main.quest_hides_lab(), "상점": not main.shop_open()} # 의뢰: 퀘스트 판매 10개 뒤 (2026-12-13)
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


# The 창고 lists (goods to order, pub food, materials, trophies): one pane, moved under whichever tab shows them.
var store_root: Control
var store_on := {"제작": false, "길드원": false} # that tab shows the 창고 list instead of its own
const STORE_HOST := {"pub": "제작", "mat": "길드원", "trophy": "길드원"}


# A group button on 제작 / 관리 / the 창고 list: a 창고 group, or back to the tab's own (제작 kinds, 길드원).
func _store_go(host: String, cat: String) -> void:
	store_on[host] = STORE_HOST.has(cat)
	if store_on[host]:
		store_cat = cat
	elif cat != "merc":
		craft_cat = cat
		craft_sel = ""
	order_sel = ""


func _place_store() -> void:
	var tab: Control = tabs.get_current_tab_control()
	if not store_on.has(tab.name):
		return
	var on: bool = store_on[tab.name]
	if on and store_root.get_parent() != tab:
		if store_root.get_parent():
			store_root.get_parent().remove_child(store_root)
		tab.add_child(store_root)
	store_root.visible = on
	(craft_pane if tab.name == "제작" else merc_pane)["root"].visible = not on


func _order_tab() -> Control:
	var box := VBoxContainer.new()
	box.name = "창고" # goods to order and materials brought back, one list
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var inv := _std_tab(box)
	order_pane = inv
	mat_pane = inv
	for c in CRAFT_CATS + [["pub", "식재료"], ["merc", "길드원"]] + ([["trophy", "트로피"]] if main.ACHIEVEMENTS_ON else []):
		var cat: String = c[0]
		var cb := _sub_button(c[1])
		cb.set_meta("kind", cat)
		cb.set_meta("host", "길드원" if cat in ["merc", "mat", "trophy"] else "제작")
		if STORE_HOST.has(cat):
			cb.set_meta("cat", cat)
		cb.pressed.connect(func(): _store_go(cb.get_meta("host"), cat))
		inv["bar"].add_child(cb)
	for key in S.PRODUCTS:
		if S.PRODUCTS[key].get("craft", false) or S.PRODUCTS[key]["storage"] != "pub":
			continue # made in the workshop, or a bought good (제작 [상품] now): only the 식재료 here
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
	inv["price"].get_parent().get_child(0).texture = _ui("cost") # what I pay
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
	has["trophy"] = trophy_rows.keys()
	var host: String = store_root.get_parent().name if store_root.get_parent() else ""
	if not has.has(store_cat) or STORE_HOST[store_cat] != host:
		for c in has:
			if STORE_HOST.get(c, "") == host:
				store_cat = c
				break
	for cb in p["bar"].get_children(): # this tab's groups; a group with nothing in it stays out
		var sc: String = cb.get_meta("cat", "")
		var kind: String = cb.get_meta("kind")
		var own: bool = cb.get_meta("host") == host
		if sc != "":
			cb.visible = own and has.has(sc)
		elif kind == "merc":
			cb.visible = own
		else: # a 제작 kind: as on 제작's own bar
			cb.visible = own and craft_pane["bar"].get_children().any(func(x): return x.get_meta("cat", "") == kind and x.visible)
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
	p["body"].get_parent().visible = order_sel != ""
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
	p["price"].text = "%d" % S.gold_cost(k)
	p["price"].get_parent().tooltip_text = "구매가"
	p["price"].get_parent().visible = ok
	p["shelf"].get_parent().visible = false # auto-order keeps the shelves: the count says little here
	p["sold_day"].get_parent().visible = ok
	p["sold_all"].get_parent().visible = ok
	p["sold_day"].text = "오늘 %d개" % int(main.today["sold"].get(k, [0, 0])[0])
	p["sold_all"].text = "누적 %d개" % int(main.sold_total.get(k, 0))
	p["shelf"].text = ("창고 %d" % main.backroom.get(k, 0)) if S.PRODUCTS[k]["storage"] == "pub" else "진열 %d" % main.have_unit(k)
	p["foot"].visible = false # no [자동 발주]: goods are bought as they sell (2026-12-14 사용자)
	var st: String = S.PRODUCTS[k]["storage"]
	if not ok:
		p["where"].text = ("%s 지역이 열리고 대장장이가 있어야 해요" % S.REGIONS[S.PRODUCTS[k]["region"]]["name"]) if st == "forge" else ("설산이 열리면 만들 수 있어요" if st == "cold" else "용의 둥지가 열리면 만들 수 있어요") if st in ["cold", "hot"] else ("업그레이드에서 %s을(를) 사면 열려요" % S.STORAGE_NAMES[st]) if st != "shelf" and main.lv(st) == 0 else ("길드 %s급이 되거나 거래처를 넓히면 열려요" % S.GUILD_RANKS[S.PRODUCTS[k].get("tier", 0)])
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
	var p := mat_pane
	var n: int = main.materials.get(k, 0)
	var r := _mat_region(k)
	var known: bool = n > 0 or r == "" or main.region_open(r)
	_pane_head(p, _icon(k), S.MATERIALS[k]["name"], "", not known)
	p["price"].get_parent().visible = false # no price shown: hunt loot is free now (2026-12-14 사용자)
	p["uses_head"].visible = known
	p["uses"].visible = known
	p["mwhere"].visible = not known or r != ""
	var from: Array = S.MONSTERS.keys().filter(func(x): return S.MONSTERS[x].get("loot", {}).has(k)).map(func(x): return S.MONSTERS[x]["name"])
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
	for k in S.RECIPES: # no 장비 is made in this trial
		if S.RECIPES[k].has(m) and not S.PRODUCTS.get(k, {}).has("gear"):
			out.append([k, S.PRODUCTS[k]["name"]])
	for k in S.UPGRADED:
		if S.UPGRADED[k]["mats"].has(m):
			out.append([k, S.PRODUCTS[k]["name"] if S.PRODUCTS.has(k) else k])
	for k in S.DISHES:
		if S.DISHES[k]["needs"].has(m):
			out.append([k, S.DISHES[k]["name"]])
	return out


func _craft_tab() -> Control:
	var box := VBoxContainer.new()
	box.name = "제작"
	craft_status = Label.new()
	craft_status.clip_text = true
	box.add_child(craft_status)
	var inv := _std_tab(box)
	craft_pane = inv
	inv["price"].get_parent().get_child(0).texture = _ui("cost") # what I pay
	for gem in _gem_keys(): # [보석]: one card a kind and level
		var gk: String = gem
		craft_rows["gem:" + gk] = _card_button(inv["grid"], func(b): _draw_gem_craft_card(b, gk), func(): craft_sel = "gem:" + gk)
		craft_rows["gem:" + gk].set_meta("tip", S.gem_name(gk))
	var bought: Array = S.PRODUCTS.keys().filter(func(x): return not S.PRODUCTS[x].get("craft", false) and S.PRODUCTS[x]["storage"] != "pub")
	var order: Array = bought + S.RECIPES.keys() + S.UPGRADED.keys() + S.FEST_PARTS.keys() # bought goods first in [상품] (was 발주), then 1차 · 2차 · 3차
	var at := {}
	for i in order.size():
		at[order[i]] = i
	order.sort_custom(func(a, b): return [S.craft_tier(a), at[a]] < [S.craft_tier(b), at[b]])
	for key in order:
		var k: String = key
		craft_rows[k] = _card_button(inv["grid"], func(b): _draw_craft_card(b, k), func(): craft_sel = k)
		craft_rows[k].set_meta("tip", _by_hand(k)["name"] if not _by_hand(k).is_empty() else _thing_name(k))
	for cat in CRAFT_CATS: # like the 진열 shelf buttons
		var ck: String = cat[0]
		var cb := _sub_button(cat[1])
		cb.set_meta("cat", ck)
		cb.pressed.connect(func(): craft_cat = ck; craft_sel = "") # a new tab opens on its first item
		inv["bar"].add_child(cb)
	var sb := _sub_button("식재료") # the 호프's bought goods: the 창고 list in this tab
	sb.set_meta("store", "pub")
	sb.pressed.connect(func(): _store_go("제작", "pub"))
	inv["bar"].add_child(sb)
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
	inv["kept_row"] = HBoxContainer.new() # the warehouse's count of a kept good
	body.add_child(inv["kept_row"])
	body.move_child(inv["kept_row"], inv["needs_row"].get_index() + 1)
	inv["kept"] = _chip(inv["kept_row"], "box", "창고에 보관 (%d개까지)" % S.KEEP)
	inv["where"] = _pane_text(body)
	_auto_foot(inv, "자동 제작", func(v):
		main.craft_settings[craft_sel]["auto"] = v
		refresh(), func(n): main.set_craft_prio(craft_sel, n))
	inv["gem_btn"] = _foot_button(inv["foot"], "")
	inv["gem_btn"].pressed.connect(func():
		if craft_sel.begins_with("gem:"):
			main.gem_make(craft_sel.substr(4))
		refresh())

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
		var tex := _ui(icon) if not b.get_meta("noicon", false) else null
		var words: String = b.get_meta("label")
		var font := b.get_theme_font("font")
		var fs := b.get_theme_font_size("font_size")
		var tw := tex.get_width() + 4.0 if tex and not toggle else 0.0
		var fee := int(b.get_meta("fee", 0)) # a cost in the button's words: "자동 출동 (🪙20G)"
		var coin := _line_coin()
		var fee_w := font.get_string_size(" (", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 14.0 + font.get_string_size("%dG)" % fee, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x if fee > 0 else 0.0
		var x := roundf((b.size.x - tw - font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x - fee_w) / 2.0)
		var on := b.button_pressed
		var col: Color = b.get_theme_color("font_pressed_color" if on else "font_color")
		if toggle:
			col = Color(1.0, 0.85, 0.3) if on else Color.WHITE
		if tex:
			var ix := b.get_theme_stylebox("normal").get_margin(SIDE_LEFT) if toggle else x
			b.draw_texture(tex, Vector2(ix, roundf((b.size.y - tex.get_height()) / 2.0)), Color.WHITE)
		var base := roundf((b.size.y + font.get_ascent(fs) - font.get_descent(fs)) / 2.0)
		b.draw_string(font, Vector2(x + tw, base), words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
		if fee > 0:
			var fx := x + tw + font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			b.draw_string(font, Vector2(fx, base), " (", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
			fx += font.get_string_size(" (", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			if coin:
				b.draw_texture(coin, Vector2(fx, roundf((b.size.y - coin.get_height()) / 2.0)))
			b.draw_string(font, Vector2(fx + 14.0, base), "%dG)" % fee, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col))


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
		pb.custom_minimum_size = Vector2(0, TOUCH)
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
func _draw_prio(b: Button, pri: int, on: bool, spin := true) -> void: # spin false: a made-as-used good (no auto)
	var font := get_theme_default_font()
	var pcol: Color = S.PRIO_COLORS[pri - 1] if on else Color(1, 1, 1, 0.3)
	var psb := StyleBoxFlat.new() # the same look as the pane's 1..5 buttons: dark cell, rounded edge in the priority colour
	psb.bg_color = Color(0, 0, 0, 0.35)
	psb.border_color = pcol
	psb.set_border_width_all(1)
	psb.set_corner_radius_all(3)
	b.draw_style_box(psb, Rect2(b.size.x - 21, 5, 15, 15))
	b.draw_string(font, Vector2(b.size.x - 21, 17), "%d" % pri, HORIZONTAL_ALIGNMENT_CENTER, 15, 11, pcol)
	if not on or not spin:
		return
	_draw_spin(b, Vector2(b.size.x - 11.0, b.size.y - 11.0))


# A 제작 card: icon in its rarity frame, name, stock and price; the auto mark turning; a bar while it is being made.
func _draw_craft_card(b: Button, k: String) -> void:
	var known: bool = _craft_known(k)
	var furn: bool = not _by_hand(k).is_empty()
	_card_icon(b, _top_tex(k, _furn_tex(k)) if S.FURNITURE.has(k) else _icon(k), S.RARITY_COLORS[_craft_rarity(k)], known)
	if not known:
		return
	if furn:
		var fu := _by_hand(k)
		var room := _draw_price(b, _cost_seg(k), 24.0) # left of the priority box
		_draw_name(b, fu["name"], b.size.x - 44 - room)
		_draw_segs(b, Vector2(40, 33), [["gold", "+%d" % fu["appeal"], GOLD_COL] if S.FURNITURE.has(k) else ["up", _part_short(k), GOLD_COL]], b.size.x - 4)
		_draw_prio(b, int(main.craft_settings[k]["prio"]), true, false)
		return
	var nm: String = S.PRODUCTS[k]["name"]
	if S.PRODUCTS[k].has("gear"): # bought by members as it is made: what it gives, and the danger it answers
		var st: Dictionary = S.gear_stats(k)
		b.draw_string(get_theme_default_font(), Vector2(40, 16), nm, HORIZONTAL_ALIGNMENT_LEFT, b.size.x - (58 if S.gear_role(k) < 0 else 72), 12, Color.WHITE)
		b.draw_texture_rect(_hazard_tex(st["guard"]), Rect2(b.size.x - 16, 4, 12, 12), false)
		_draw_role(b, Vector2(b.size.x - 30, 4), S.gear_role(k))
		_draw_segs(b, Vector2(40, 33), [["atk", "+%d" % st["atk"], Color(1.0, 0.72, 0.45)] if st["atk"] > 0 else ["hp", "+%d" % st["hp"], Color(0.6, 0.95, 0.6)], _cost_seg(k)], b.size.x - 4)
		return
	var room2 := _draw_price(b, _cost_seg(k), 24.0) # made as it is used: its cost (left of the priority box)
	_draw_name(b, nm, b.size.x - 44 - room2)
	if main.kept(k):
		_draw_segs(b, Vector2(40, 33), [["box", "%d/%d" % [int(main.backroom.get(k, 0)), S.KEEP], Color.WHITE]])
	_draw_prio(b, int(main.craft_settings[k]["prio"]), true, main.kept(k)) # the turning mark only while its [자동 제작] is on


func _cost_seg(k: String) -> Array: # 제작: what one costs me (the sale price is on 진열)
	return ["cost", "%d" % S.gold_cost(k), GOLD_COL]


func _draw_gem_craft_card(b: Button, gem: String) -> void:
	_card_icon(b, _gem_tex(gem), _gem_edge(gem))
	var room := _draw_price(b, _cost_seg(gem))
	_draw_name(b, S.gem_name(gem).replace(" 보석", ""), b.size.x - 44 - room)
	var n: int = main.gems.get(gem, 0)
	_draw_segs(b, Vector2(40, 33), [["box", "%d" % n, Color.WHITE if n > 0 else EMPTY_COL]], b.size.x - 4)


# The pane for a 보석: what it takes (원석, or three loose ones of the level below), what it does, [깎기] or [합치기].
func _refresh_craft_gem(p: Dictionary, gem: String) -> void:
	_pane_head(p, _gem_tex(gem), S.gem_name(gem), "", false, _gem_edge(gem))
	p["where"].visible = false
	_craft_price(p, gem, true)
	p["fx"].get_parent().get_parent().visible = true
	var kind := gem.get_slice("_", 0)
	var trait_key = S.TRAIT_GEM.find_key(kind)
	p["fx"].get_parent().get_child(0).texture = _trait_tex(trait_key) if trait_key != null else _ui(kind)
	p["fx"].text = _gem_fx(gem)
	p["needs_row"].visible = true
	var lvl := int(gem.get_slice("_", 1))
	var below := "%s_%d" % [kind, lvl - 1]
	if p["needs_for"] != gem:
		p["needs_for"] = gem
		for ch in p["needs_row"].get_children():
			ch.queue_free()
		p["needs"] = {"cost": _need_chip(p["needs_row"], "gem", S.MATERIALS["gem"]["name"]) if lvl == 1 else _cell_under(p["needs_row"], _gem_tex(below), _gem_edge(below), "%s (안 박힌 것)" % S.gem_name(below))}
	_set_need(p["needs"]["cost"], int(main.materials.get("gem", 0)) if lvl == 1 else main.gem_free(below), S.GEM_CUT, true)
	p["foot"].visible = true
	p["prow"].visible = false
	var b: Button = p["gem_btn"]
	b.visible = true
	b.text = "깎기" if lvl == 1 else "합치기"
	var off: bool = not main.gem_can_make(gem)
	if b.disabled != off:
		b.disabled = off


func _craft_price(p: Dictionary, k: String, known: bool) -> void: # the head's chip: what one costs me
	p["price"].get_parent().visible = known
	p["price"].text = "%dG" % S.gold_cost(k)
	p["price"].get_parent().tooltip_text = "구매가" if _bought(k) else "제작 비용"


func _bought(k: String) -> bool: # a 거래처 good: no recipe, bought as it sells
	return S.PRODUCTS.has(k) and not S.PRODUCTS[k].get("craft", false)


# Furniture and poster parts: made by hand only, kept on main.furniture. {} for everything else.
func _by_hand(k: String) -> Dictionary:
	return S.FURNITURE.get(k, S.FEST_PARTS.get(k, {}))


func _part_short(k: String) -> String: # what a poster part adds, as short as a card needs
	var fp: Dictionary = S.FEST_PARTS[k]
	if fp["part"] == "main" and S.MONSTERS.has(fp["target"]):
		return "열림" # a hunt's ad opens it and nothing else
	return "+%d%%" % int(round((S.FEST_AD if fp["part"] == "main" else S.FEST_DECO) * 100.0))


func _part_fx(k: String) -> String:
	var fp: Dictionary = S.FEST_PARTS[k]
	if fp["part"] == "main": # the season's own things open only while their ad is up
		var t: String = fp["target"]
		if S.MONSTERS.has(t):
			return "%s 토벌 열림" % S.MONSTERS[t]["name"]
		return "%s 열림 · 값 %s" % [S.PRODUCTS.get(t, S.DISHES.get(t, {}))["name"], _part_short(k)]
	return "%s %s" % [{"crowd": "손님", "pub": "호프 손님", "dish": "요리", "inn": "숙박비"}[fp["boost"]], _part_short(k)]


func _craft_known(k: String) -> bool:
	if k.begins_with("gem:"):
		return true
	if S.FEST_PARTS.has(k):
		return main.fest_part_open(k)
	return main.furniture_open(k) if S.FURNITURE.has(k) else main.unlocked(k)


func _craft_rarity(k: String) -> int:
	if S.FEST_PARTS.has(k):
		return 0
	return S.FURNITURE[k]["grade"] if S.FURNITURE.has(k) else S.product_rarity(k)


func _craft_in_cat(k: String, cat: String = craft_cat) -> bool:
	return _craft_kind(k) == cat


func _craft_kind(k: String) -> String:
	if k.begins_with("gem:"):
		return "gem"
	if S.FEST_PARTS.has(k):
		return "fest"
	if S.FURNITURE.has(k):
		return "furn"
	var p: Dictionary = S.PRODUCTS.get(k, {})
	if p.has("deco"):
		return "set" # 접시·인형: in no 제작 tab
	if p.has("gear"):
		return "gear"
	if k in S.POTION_TIERS or k in S.STAMINA_TIERS or k.begins_with("elixir_"):
		return "potion"
	return "goods"


# A recipe's needs: {key: [have, need, name]} (premium goods take basic goods from stock too).
func _craft_needs(k: String) -> Dictionary:
	var out := {}
	if S.RECIPES.has(k):
		for b in S.base_goods(k): # a 2차 · 3차 takes one of the good under it first
			out[b] = [main.have_unit(b), S.base_goods(k)[b], S.PRODUCTS[b]["name"] + " (보유)"]
		for m in S.RECIPES[k]:
			out[m] = [main.materials.get(m, 0), S.RECIPES[k][m], S.MATERIALS[m]["name"]]
	else:
		var u: Dictionary = _by_hand(k) if not _by_hand(k).is_empty() else S.UPGRADED[k]
		for b in u.get("base", {}):
			out[b] = [main.have_unit(b), u["base"][b], S.PRODUCTS[b]["name"] + " (보유)"]
		for m in u["mats"]:
			out[m] = [main.materials.get(m, 0), u["mats"][m], S.MATERIALS[m]["name"]]
	return out


const HAZARD_ART := {"meadow": "poison", "forest": "bleed", "mine": "dark", "snow": "cold", "dragon": "fire"}


func _hazard_tex(h: String) -> Texture2D:
	return _ui("hazard_" + HAZARD_ART[h]) if HAZARD_ART.has(h) else null


func _draw_pips(c: CanvasItem, at: Vector2, tex: Texture2D, n: int) -> void:
	c.draw_texture_rect(tex, Rect2(at, Vector2(12, 12)), false)
	for i in S.GUARD_MAX:
		var p := at + Vector2(18 + i * 9, 6)
		if i < n:
			c.draw_circle(p, 3.5, Color(1.0, 0.85, 0.3))
		else:
			c.draw_arc(p, 3.0, 0.0, TAU, 16, Color(1.0, 0.92, 0.75, 0.5), 1.0)


# A potion's one effect, the same everywhere: [icon, "성공률 +20%"] ([] = not a potion).
# 체력 물약 = 성공률 added (약제학 included), 스테미너 = job time saved, 엘릭서 = one 대비 칸 against its danger.
func _potion_fx(k: String) -> Array:
	if S.STAMINA.has(k):
		return [_ui("clock"), "의뢰 시간 -%d%%" % int(round(S.STAMINA[k] * 100))]
	for r in S.HAZARD:
		if S.HAZARD[r] == k:
			return [_hazard_tex(r), "%s 대비 +1칸" % S.HAZARD_NAMES[r]]
	return []


func _refresh_craft() -> void:
	craft_status.visible = false
	var ws: bool = main.lv("workshop") > 0 # no workshop yet: only the bought goods
	if craft_rows.has(craft_sel) and _craft_kind(craft_sel) in CRAFT_CATS.map(func(c): return c[0]):
		craft_cat = _craft_kind(craft_sel) # picked from elsewhere: its own tab
	var first_cat := ""
	for cb in craft_pane["bar"].get_children(): # a group with nothing learned in it stays out
		if cb.has_meta("store"):
			cb.set_pressed_no_signal(false)
			continue
		var cc: String = cb.get_meta("cat", "")
		cb.visible = craft_rows.keys().any(func(x): return _craft_known(x) and _craft_in_cat(x, cc) and (ws or _bought(x)))
		if cb.visible and first_cat == "":
			first_cat = cc
	if not craft_pane["bar"].get_children().any(func(cb): return cb.visible and cb.get_meta("cat", "") == craft_cat):
		craft_cat = first_cat
	for cb in craft_pane["bar"].get_children():
		if not cb.has_meta("store"):
			cb.button_pressed = cb.get_meta("cat", "") == craft_cat
	var first := ""
	for ck in craft_rows:
		var show: bool = _craft_in_cat(ck) and _craft_known(ck) and (ws or _bought(ck)) # not learned yet: not shown (like 창고)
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
	p["kept_row"].visible = false
	p["auto"].visible = S.made_on_sale(k) and main.unlocked(k) # only what is made for the 매대: its [자동 제작] keeps 10 in the warehouse
	if p["auto"].visible:
		p["auto"].set_pressed_no_signal(main.craft_settings[k]["auto"])
	# set the foot buttons to their final state at once: hiding then showing one within a refresh cancels a press in progress (the click never lands)
	p["gem_btn"].visible = k.begins_with("gem:")
	p["prow"].visible = true
	if k.begins_with("gem:"):
		_refresh_craft_gem(p, k.substr(4))
		return
	if furn:
		_refresh_craft_furn(p, k)
		return
	var known: bool = main.unlocked(k)
	var premium: bool = S.UPGRADED.has(k)
	_pane_head(p, _icon(k), S.PRODUCTS[k]["name"], "", not known, S.RARITY_COLORS[S.product_rarity(k)])
	_craft_price(p, k, known)
	_paint_kept(p, k)
	if _bought(k): # bought as it sells: what it costs, nothing to make
		p["fx"].get_parent().get_parent().visible = false
		p["needs_row"].visible = false
		p["foot"].visible = known
		p["where"].visible = not known
		p["where"].text = "" if known else "길드 %s급이 되거나 거래처를 넓히면 열려요" % S.GUILD_RANKS[S.PRODUCTS[k].get("tier", 0)]
		_prio_paint(p, int(main.craft_settings[k]["prio"]))
		return
	var fx := _potion_fx(k) if known else []
	p["fx"].get_parent().get_parent().visible = not fx.is_empty()
	if not fx.is_empty():
		p["fx"].get_parent().get_child(0).texture = fx[0]
		p["fx"].text = fx[1]
	p["needs_row"].visible = known or S.STEP.has(k)

	p["where"].visible = not known
	if not known:
		p["where"].visible = not S.STEP.has(k) # a 2차 · 3차: the good it is made from shows in the needs cells instead
		p["where"].text = ("연구 > 레시피에서 %dG로 해금" % S.recipe_gold_cost(k)) if premium else ("%s이(가) 필요해요" % S.STORAGE_NAMES[S.PRODUCTS[k]["storage"]])
	p["foot"].visible = known # 1..5: who gets the materials first; gear: [만들기]
	if not known:
		if S.STEP.has(k):
			_paint_needs(p, k, true)
		return
	_paint_needs(p, k)
	_prio_paint(p, int(main.craft_settings[k]["prio"]))


# The warehouse count of a kept good (n/10) in the pane.
func _paint_kept(p: Dictionary, k: String) -> void:
	var kept: bool = main.kept(k)
	p["kept_row"].visible = kept
	if kept:
		p["kept"].text = "%d/%d" % [int(main.backroom.get(k, 0)), S.KEEP]


func _paint_needs(p: Dictionary, k: String, base_only := false) -> void: # base_only: a locked 2차 · 3차 shows just the good under it
	var needs := _craft_needs(k)
	if base_only:
		for m in needs.keys():
			if not S.PRODUCTS.has(m):
				needs.erase(m)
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
	_pane_head(p, _top_tex(k, _furn_tex(k)) if furn else _icon(k), fu["name"], "", not known, S.RARITY_COLORS[_craft_rarity(k)])
	p["where"].visible = false
	_craft_price(p, k, known)
	p["fx"].get_parent().get_parent().visible = known
	p["fx"].get_parent().get_child(0).texture = _ui("gold" if furn else "up")
	p["fx"].text = "숙박비 +%dG" % fu["appeal"] if furn else _part_fx(k)
	p["needs_row"].visible = known
	p["foot"].visible = known
	if not known:
		return
	_paint_needs(p, k)
	_prio_paint(p, int(main.craft_settings[k]["prio"])) # made as it goes on its board: only who gets the materials first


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
var upg_cur := 0              # the picked row's kind: 0 guild upgrade, 1 recipe, 2 행사 부품, 3 상위 상품 레시피
var upg_prod := "salve"
var upg_pick := "u:supplier:1"  # the picked row: u:<upgrade> · r:<research>
var upg_list_key := ""        # what the 연구 list was last built from
var lab_sel := "r_pudding"
var upg_fest := "fband_1"
var region_badge: TextureRect
var region_pic: TextureRect   # the region's little icon, before its name
var region_people: HFlowContainer # the region's monsters, as framed pictures
var region_desc: Label          # the picked region's two lines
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


var battle_view: Control
var battle_id := -1 # the request whose 전투 화면 is open, -1 = the list

func _open_battle(id: int) -> void: # only a hunt that is out
	var j = main.find_request(id)
	if j == null or j.get("state", "") != "taken" or S.is_trade(j):
		return
	report_id = -1
	report_view.visible = false
	map_list_sc.visible = true
	battle_id = id
	map_pick = ""
	battle_view.watch(id)
	battle_view.visible = true


func _close_battle() -> void:
	battle_id = -1
	report_id = -1
	if battle_view:
		battle_view.visible = false
	if report_view:
		report_view.visible = false
	if map_list_sc:
		map_list_sc.visible = true


func _open_reports(id: int) -> void:
	_close_battle()
	report_id = id
	map_pick = ""
	report_seen = "" # rebuild for this request
	report_view.visible = true
	map_list_sc.visible = false


func _map_tab() -> Control:
	var box := VBoxContainer.new() # a phone is upright: the card on top, the list under it
	box.name = "의뢰"
	box.add_theme_constant_override("separation", 6)
	map_list = VBoxContainer.new()
	map_list.add_theme_constant_override("separation", 2)
	var lsc := ScrollContainer.new()
	lsc.scroll_deadzone = 8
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
	region_bar.custom_minimum_size = Vector2(MAP_BAR_W, MAP_BAR_H) # as short as the list's gauges
	region_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_gauge_skin(region_bar)
	grow.add_child(region_bar)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grow.add_child(gap)
	var grow2 := HBoxContainer.new() # 생존 · 거리 on their own line: the column is narrow
	grow2.add_theme_constant_override("separation", 6)
	rcol.add_child(grow2)
	region_far = _chip(grow2, "clock")
	region_action = _foot_button(grow, "") # unlock, at the right end of the name line: the same button as 연구's buy
	region_action.size_flags_horizontal = Control.SIZE_SHRINK_END
	region_action.custom_minimum_size = Vector2(72, TOUCH)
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
	map_offer_box.size_flags_vertical = Control.SIZE_FILL # its buttons right under its content
	side.add_child(map_offer_box)

	var sc := ScrollContainer.new()
	sc.scroll_deadzone = 8
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.add_child(side)
	sc.custom_minimum_size.y = CARD_H - 14.0 # inside the frame's 7 px pad: the frame is CARD_H, as the other cards
	var right := _map_frame(box, 7)
	right.add_child(sc)
	var lframe := _map_frame(box)
	lframe.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lframe.add_child(lsc) # details on top, the region list under it
	map_list_sc = lsc
	battle_view = preload("res://battle.gd").new() # 전투 화면: covers the list while a party that is out is watched
	battle_view.main = main
	battle_view.visible = false
	battle_view.closed.connect(_close_battle)
	lframe.add_child(battle_view)
	report_view = _report_tab() # [보고서] of a request: its runs, over the list like the 전투 화면 (the tab is gone)
	report_view.visible = false
	lframe.add_child(report_view)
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
	pc.custom_minimum_size = Vector2(0, TOUCH if live else 26.0)
	pc.mouse_filter = Control.MOUSE_FILTER_PASS # a finger drag on a row scrolls the list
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
		var down := [Vector2.INF]
		pc.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
				if e.pressed: # picked on release, so a drag that scrolls picks nothing
					down[0] = e.global_position
				elif e.global_position.distance_to(down[0]) < 8.0:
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
				c.draw_texture_rect(flag, Rect2((at - Vector2(12, 12)).round(), Vector2(24, 24)), false) # 24 px whatever the art size (12 px ×2 or 24 px), like the locks
			else:
				var letter: String = S.GRADES[g]
				var w := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 5
				c.draw_rect(Rect2(at - Vector2(w / 2.0, 6), Vector2(w, 12)), GRADE_COLORS[g])
				c.draw_string(font, at + Vector2(-w / 2.0 + 2, 4), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.12, 0.08, 0.04))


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
	return main.region_ready(k) and main.can_pay(int(S.REGIONS[k]["unlock"]))


func _shine() -> Color: # a lock that can be opened now glows on and on (nothing to catch)
	var t := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * 4.0)
	return Color(1.0, 0.95, 0.6).lerp(Color(2.2, 1.9, 0.8), t)


func _lock_button(k: String) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.icon = _lock_tex()
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.custom_minimum_size = Vector2(MAP_GRADE_W, TOUCH) # no wider than the flag's cell: the same column
	b.mouse_filter = Control.MOUSE_FILTER_PASS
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
	return main.job_offers + main.jobs


func _seasonal(m: String) -> bool:
	return S.MONSTERS.get(m, {}).has("season")


# Right list of 의뢰 tab: either regions & their requests, or the guild member picker when filling a party slot.
func _refresh_map_list() -> void:
	var offers: Array = _map_offers()
	var ids: Array = offers.map(func(o): return o["id"])
	if map_offer_mode and not offer_sel in ids:
		map_offer_mode = false
		map_pick = ""
	if (battle_id != -1 and (not map_offer_mode or offer_sel != battle_id or map_pick != "")) \
			or (report_id != -1 and (not map_offer_mode or offer_sel != report_id or map_pick != "")):
		_close_battle() # another request, a region or a picker
	if not map_offer_mode:
		map_pick = ""
	var pick_sig := ""
	if map_pick == "party":
		pick_sig = "|PICK|" + ",".join(main.mercs.map(func(m):
			var mj = main.merc_job(m["id"])
			return "%d:%d:%s:%s:%d" % [m["id"], m["lv"], str(S.merc_eff(m)), m["state"], mj["id"] if mj != null else -1]))
	var key := "%s|%s|%s|%s|%s|%s|%d|%s" % [str(map_fold), ",".join(main.deep_regions), ",".join(main.unlocked_regions), ",".join(ids.map(func(i): return str(i))), selected_region, map_offer_mode, offer_sel, map_pick]
	key += "|" + ",".join(S.REGIONS.keys().map(func(k): return str(main.region_ready(k))))
	key += "|%d%s" % [main.jobs_version, pick_sig]
	mini_map.queue_redraw() # grades, fog and counts are drawn live
	if key != map_list_seen:
		map_list_seen = key
		for ch in map_list.get_children():
			ch.queue_free()
		map_rows.clear()
		pick_cards = []
		if map_pick != "":
			_build_party_picker()
			return
		for k in S.REGIONS:
			var rk: String = k
			var open: bool = main.region_open(k)
			var h := _list_row(0, "region", not map_offer_mode and k == selected_region, func():
				if open:
					map_fold[rk] = not map_fold.get(rk, false) # tap again to fold
				selected_region = rk
				map_offer_mode = false
				map_pick = "", not open and not main.region_ready(k))
			h.add_child(_ignore(_pic(_region_tex(k)))) # region | name, count | grade flag or lock | gauge (fixed columns on the right)
			var nm := Label.new()
			nm.text = S.REGIONS[k]["name"]
			nm.add_theme_color_override("font_color", Color(1, 0.95, 0.85) if open or main.region_ready(k) else Color(0.62, 0.6, 0.57))
			h.add_child(_ignore(nm))
			var here: Array = offers.filter(func(o): return main.job_region(o) == rk)
			here.sort_custom(func(a, b): return a["id"] < b["id"])
			_count_badge(h, here.size()) # the region's requests, seen even while folded
			var gap := Control.new()
			gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(_ignore(gap))
			var bar := ProgressBar.new()
			bar.show_percentage = false
			bar.custom_minimum_size = Vector2(MAP_BAR_W, MAP_BAR_H)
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
	if map_pick != "":
		for b in pick_cards:
			b.queue_redraw()
		return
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
		_bar_wins(r["bar"], k)
		_bar_gate(r["bar"], k)


func _open_pick(what: String) -> void: # a tap on the card's cell; the same cell again goes back to the hunts
	map_pick = "" if map_pick == what else what
	refresh()


# The back button of a second screen: the board head's "<" (UI규칙 "뒤로 버튼 <"), the same 32 px wide in the 메뉴판 and the 파티 짜기.
func _back_button(on_press: Callable) -> Button:
	var b := Button.new()
	b.text = "<"
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(TOUCH, TOUCH)
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.pressed.connect(on_press)
	return b


func _pick_top(text: String) -> void:
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	var back := _back_button(func(): _open_pick(""))
	top.add_child(back)
	var info := _dim(text)
	info.add_theme_font_size_override("font_size", 11)
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(info)
	map_list.add_child(top)


func _build_party_picker() -> void:
	var req = main.find_request(offer_sel)
	if req == null:
		map_pick = ""
		return
	var cur_ids: Array = main.job_party(req)
	_pick_top("파티")
	# this party's own members stay; anyone already in another party is hidden (one out on a trip may be put in: it counts from the next run) (2026-12-18 사용자)
	var ms: Array = main.mercs.filter(func(x): return x["id"] in cur_ids or (main.role_free(req, x) and main.merc_job(x["id"]) == null))
	ms.sort_custom(func(a, b):
		var a_in: bool = a["id"] in cur_ids
		var b_in: bool = b["id"] in cur_ids
		if a_in != b_in:
			return b_in
		return S.merc_power(a) > S.merc_power(b))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	map_list.add_child(grid)
	for m in ms:
		var mm: Dictionary = m
		var mid: int = mm["id"]
		var in_this: bool = mid in cur_ids
		var eff: Vector2i = S.merc_eff(mm)
		var segs: Array = _merc_segs(eff, S.merc_mag(mm))
		var mark: Array = [] # right of the name: only what keeps them from leaving at once
		if in_this:
			mark = ["", Color.WHITE]
		elif mm["state"] != "idle":
			var st := _merc_state(mm)
			mark = [st[2] if st[2] != "" else st[0], st[1]]
		var b := _card_button(grid, func(c):
			_draw_person_card(c, _portrait(mm["sprite"]), mm["lv"], mm.get("revealed", true), main.merc_label(mm), segs, false, mark),
			func():
				if main.assign_party(offer_sel, mid) and main.job_party(main.find_request(offer_sel)).size() >= S.party_cap(main.find_request(offer_sel)):
					map_pick = ""
				refresh())
		b.set_pressed_no_signal(in_this)
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		b.tooltip_text = _merc_tip(mm)


const JOB_STATES := {"posted": "게시 중", "taken": "출동 중", "returning": "복귀"}
const JOB_ICONS := {"posted": "wanted_mini", "taken": "atk", "returning": "box"}
const MAP_BAR_W := 44.0   # 지도 list: the gauge column
const MAP_BAR_H := 14.0   # ... tall enough for its 11 px "7/10"
const TOUCH := 40.0       # the smallest thing a finger presses (기획안_모바일)
const LIST_MIN := 170.0   # a list page's top never takes the room below this from its list
const MAP_GRADE_W := 40.0 # 지도 list: the grade column (a locked region's lock button is this wide) ...
const GRADE_PX := 18.0    # ... and the grade mark's size in it and on the name line


# A small gold count on a list row (nothing when 0).
func _count_badge(h: HBoxContainer, n: int) -> void:
	if n <= 0:
		return
	var l := Label.new()
	l.text = str(n)
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", Color(0.12, 0.08, 0.04))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1.0, 0.8, 0.3)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	l.add_theme_stylebox_override("normal", sb)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(_ignore(l))


# The incoming requests under a region: monster, name, assigned party count (no status words).
func _offer_rows(list: Array, _k: String) -> void:
	for o in list:
		var id: int = o["id"]
		var oh := _list_row(1, "job", map_offer_mode and id == offer_sel, func():
			offer_sel = id
			map_offer_mode = true
			map_pick = ""
			party_sel = Vector2i(-1, -1)
			main.seen_job(id)
			_close_battle())
		var face := _frame_cell(oh, _mon_tex(o["monster"]), S.RARITY_COLORS[S.job_rarity(o["monster"])], "", 22.0) # who is hunted (교역: what comes back)
		face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_ignore(face)
		var cl := Label.new()
		cl.text = S.job_title(o)
		cl.clip_text = true
		cl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		oh.add_child(_ignore(cl))
		_trip(oh, id)
		var ai := _pic(_ui("auto")) # right of the gauge: shown while 자동 출동 is on
		ai.custom_minimum_size = Vector2(14, 14)
		ai.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ai.modulate.a = 0.0
		oh.add_child(_ignore(ai))
		trips.back()["ai"] = ai
		var st := HBoxContainer.new()
		var tl := Label.new() # right end: game hours until the party is back (blank at home)
		tl.add_theme_font_size_override("font_size", 11)
		tl.add_theme_color_override("font_color", Color(0.85, 0.8, 0.6))
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		tl.custom_minimum_size.x = 44 # room for "99시간"
		st.add_child(_ignore(tl))
		trips.back()["tl"] = tl
		oh.add_child(_ignore(st)) # keeps the gauge in the same column as the region rows
		oh.get_parent().tooltip_text = S.job_title(o)


var party_sel := Vector2i(-1, -1) # the picked party slot: (request id, member id)
var trips: Array = [] # bars of requests that may be out, on the list rows and on the card

# How far a party that is out has come and the game hours left; invisible but keeping its room while it is home.
func _trip(parent: Control, id: int) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 3)
	h.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.step = 0.0
	bar.custom_minimum_size = Vector2(MAP_BAR_W, MAP_BAR_H)
	_gauge_skin(bar)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(bar)
	h.modulate.a = 0.0
	parent.add_child(_ignore(h))
	_ignore(bar)
	var blue := _flat(REST_COL, REST_COL, 0, 0)
	blue.set_expand_margin_all(-1)
	trips.append({"id": id, "box": h, "bar": bar, "blue": blue, "gold": bar.get_theme_stylebox("fill")})


func _refresh_trips() -> void:
	trips = trips.filter(func(t): return is_instance_valid(t["box"]))
	for t in trips:
		var j = main.find_request(t["id"])
		var out: bool = j != null and j.get("state", "") == "taken"
		var rest := 0.0 # else the longest rest in the party, shown blue in the same place
		if j != null and not out:
			for mid in main.job_party(j):
				var rm = main.merc_by_id(mid)
				if rm != null and rm["state"] == "rest":
					rest = maxf(rest, float(rm["rest_t"]))
		t["box"].modulate.a = 1.0 if out or rest > 0.0 else 0.0
		t["bar"].add_theme_stylebox_override("fill", t["gold"] if out else t["blue"])
		if rest > 0.0:
			t["bar"].value = 1.0 - rest / S.REST_TIME
		if t.has("ai"):
			t["ai"].modulate.a = 1.0 if j != null and j.get("go", false) and main.can_go(j) else 0.0
			t["tl"].text = "%d시간" % S.game_hours(float(j["t"]) if out else rest) if out or rest > 0.0 else ""
		if out:
			var t0: float = j["t0"] if j.has("t0") else S.job_time(j)
			t["bar"].value = 1.0 - float(j["t"]) / maxf(t0, 0.001)


# Left side: the picked request's choices (rebuilt when the pick or party changes), or the picked region's details.
func _refresh_map_offers() -> void:
	region_view.visible = not map_offer_mode
	var host: VBoxContainer = map_offer_box
	var on := map_offer_mode
	map_offer_box.visible = on # empty, it would still take the height and push the rest down
	var key := "%s|%d|%d|%s|%d" % [on, offer_sel, main.jobs_version, map_pick, main.reports.size()]
	if key == map_offers_seen:
		return
	map_offers_seen = key
	for ch in map_offer_box.get_children():
		ch.queue_free()
	side.clear()
	if not on:
		return
	var req = main.find_request(offer_sel)
	if req != null:
		_offer_side(host, req)


# The one look of a gauge: a tan 1px outline round a near-black trough, a bright fill inside it.
# "7/10" on a region's gauge: successes so far / those the next grade needs (S: nothing more to count).
func _bar_wins(bar: ProgressBar, k: String) -> void:
	var l: Label = bar.get_node_or_null("wins")
	if l == null:
		l = Label.new()
		l.name = "wins"
		l.add_theme_font_size_override("font_size", 11)
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.add_theme_constant_override("outline_size", 3)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bar.add_child(l)
	var p: Dictionary = main.region_progress[k]
	l.text = "" if p["grade"] >= S.GRADES.size() - 1 else "%d/%d" % [int(p.get("n", 0)), S.GRADE_WINS[p["grade"]]]


# Successes full but the 문지기 still stands: its face and "beaten/needed" in the gauge's place.
func _bar_gate(bar: ProgressBar, k: String) -> void:
	var p: Dictionary = main.region_progress[k]
	var on: bool = p["pct"] >= 100.0 and main.gate_need(k) > 0
	var box: HBoxContainer = bar.get_node_or_null("gate")
	bar.self_modulate.a = 0.0 if on else 1.0 # hides the gauge itself, keeps its room
	if box:
		box.visible = on
	if not on:
		return
	if box == null:
		box = HBoxContainer.new()
		box.name = "gate"
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_theme_constant_override("separation", 2)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		box.offset_top = -1 # 16 px of face on a 14 px gauge
		box.offset_bottom = 1
		var pic := _pic(null)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2(16, 16)
		box.add_child(_ignore(pic))
		var l := Label.new()
		l.add_theme_font_size_override("font_size", 11)
		box.add_child(l)
		bar.add_child(box)
	bar.get_node("wins").text = ""
	for m in S.MONSTERS:
		if S.MONSTERS[m]["region"] == k and main.is_gate(m):
			(box.get_child(0) as TextureRect).texture = _mon_tex(m)
			break
	(box.get_child(1) as Label).text = "%d/%d" % [int(p.get("gate", 0)), S.GATES[p["grade"]][1]]


const REST_COL := Color(0.35, 0.65, 1.0) # the rest gauges (the trip gauges are yellow)


func _gauge_skin(bar: ProgressBar, col := Color(1.0, 0.82, 0.25)) -> void:
	bar.add_theme_stylebox_override("background", _flat(Color(0.03, 0.02, 0.01), Color(0.78, 0.62, 0.38), 1, 0))
	var fill := _flat(col, col, 0, 0)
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
	_bar_wins(region_bar, k)
	var deep_open: bool = k in main.deep_regions
	region_far.text = _far_word(S.REGION_FAR[k])
	var times: Array = S.MONSTERS.keys().filter(func(m): return S.MONSTERS[m]["region"] == k and not _seasonal(m) and main.mon_seen(m)) \
		.map(func(m): return int(round(S.job_time({"monster": m, "count": main.job_count_now(m)}))))
	region_far.get_parent().tooltip_text = "거리: 의뢰에 %d~%d시간 걸려요" % [S.game_hours(times.min()), S.game_hours(times.max())] if not times.is_empty() else ""
	region_desc.text = r["desc"]
	var sig := "%s|%s|%d|%d" % [k, deep_open, g, S.MONSTERS.keys().filter(func(m): return main.mon_seen(m)).size()]
	if region_icons_seen != sig: # pictures only; the names come up on a long press
		region_icons_seen = sig
		for box in [region_people, region_icons]:
			for ch in box.get_children():
				ch.queue_free()
		var brown := Color(0.55, 0.42, 0.28)
		for m in S.MONSTERS: # what is hunted here; the deep ones stay dark until the deep area opens
			if S.MONSTERS[m]["region"] != k or _seasonal(m):
				continue
			var seen: bool = main.mon_seen(m)
			_frame_cell(region_people, _mon_tex(m), Color(0.7, 0.36, 0.3) if seen else Color(0.35, 0.3, 0.27),
				S.MONSTERS[m]["name"] if seen else ("%d일 뒤 열림" % main.mon_wait(m)) if main.mon_wait(m) > 0 else "%s급 정복 시 열림" % S.GRADES[S.mon_grade(m)], 30.0, seen)
		for item in _by_weight(r["loot"]):
			_frame_cell(region_icons, _icon(item), brown, "전리품: %s" % S.MATERIALS[item]["name"], 30.0)
	region_far.get_parent().visible = open
	region_action.visible = not open
	if not open: # paid in gold; what is missing shows only as a red number
		var off: bool = not _can_unlock(k) # set once per frame: flipping it cancels a click in progress
		region_action.text = "%d" % r["unlock"]
		region_action.icon = _ui("gold")
		region_action.add_theme_color_override("font_disabled_color", Color(1.0, 0.45, 0.4) if main.region_ready(k) else Color(0.6, 0.6, 0.6)) # red = gold short, grey = a condition is missing
		region_action.tooltip_text = "" if main.region_ready(k) else " · ".join(r["req"].map(func(q): return "%s %s급 필요" % [S.REGIONS[q]["name"], S.GRADES[r["need"]]]))
		region_action.disabled = off
		region_action.self_modulate = Color.WHITE if off else _shine() # glows with its padlock while it can be bought


# Guild upgrades in list order: key -> parent ("" = root)
const UPGRADE_TREE := {
	"fridge": "workshop", "stamina_lab": "fridge", "elixir_lab": "fridge", "trade": "",
	"workshop": "", "forge": "workshop", "forge_size": "forge", "auto_fit": "workshop",
	"pub": "", "set_slots": "pub",
	"inn": "pub", "inn_rooms": "inn",
	"supplier": "", "shelves": "",
}

# The 연구 list's groups (2026-12-14 사용자): one per facility (main.UPGRADE_FAC, the room from main.GIFT_FAC,
# the 호프's recipes), [길드] for what fits no facility, [행사] for the poster parts. Every row sits under the
# guild rank that opens it ("길드 F", "길드 E" …; 연구 잠금은 길드 등급).
# 2026-12-15 사용자: [길드] = 시설 업그레이드 전부, [레시피] = 요리 레시피 + 행사 부품.
const UPG_GROUPS := [["길드", "guild"], ["레시피", "recipe"]]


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
	inv["mats"] = HBoxContainer.new() # 연금실: the gold it costs (red when short), then the time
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
		elif upg_cur == 2:
			main.learn_fest(upg_fest)
		elif upg_cur == 3:
			main.learn_recipe(upg_prod)
		elif _upg_step() == int(_upg(selected_upgrade)["level"]) + 1: # main.buy takes the next level only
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


func _upg_step() -> int: # the level the picked u:<key>:<n> row stands for
	return int(upg_pick.get_slice(":", 2))


func _upg_show(i: int) -> void: # a group, with its first entry that can be bought picked (else its first)
	upg_group = i
	var rows := _upg_rows().filter(func(r): return not r.has("head"))
	var open := rows.filter(func(r): return r["state"] == "open")
	upg_pick = (open[0] if not open.is_empty() else rows[0])["id"]
	refresh()


func grid_scroll_top() -> void:
	upgrade_pane["grid"].get_parent().scroll_vertical = 0


# One row of the list: {id, level, name, tex, state (max/some/open/locked/busy), lv, max}.
func _upg_row(id: String, level: int, name: String, tex: Texture2D, state: String, lv := 0, top := 0) -> Dictionary:
	return {"id": id, "level": level, "name": name, "tex": tex, "state": state, "lv": lv, "max": top}


# A recipe row under 호프: opens with 호프 + guild rank, unlocks immediately with gold.
func _lab_row(k: String, level: int) -> Dictionary:
	var l: int = S.rlv(k)
	var top: int = S.research_max(k)
	var rank: int = S.RESEARCH[k].get("rank", 0) # the guild rank that opens it (its header says so)
	var locked: bool = main.lv("pub") == 0 or main.rep_level() < rank
	var state := "max" if l >= top else "some" if l > 0 else "locked" if locked else "open"
	return _upg_row("r:" + k, level, S.RESEARCH[k]["name"].trim_prefix("레시피: "), _lab_icon(k), state, l, top)


# One level of a facility upgrade as its own row ("거래처 확장 2"), under the grade that level needs.
func _lvl_row(key: String, n: int) -> Dictionary:
	var e := _upg(key)
	var have: int = e["level"]
	var state := "max" if have >= n else "locked" if have < n - 1 or not _upg_open(key) or not _upgrade_parent_ok(key) else "open"
	var name: String = e["label"] + (" %d" % n if int(e["max"]) > 1 else "")
	return _upg_row("u:%s:%d" % [key, n], 1, name, _upg_icon(key), state, 1 if have >= n else 0, 1)


# A poster part's recipe under 행사: learned once for gold from its guild rank (main.fest_rank).
func _fest_upg_row(k: String) -> Dictionary:
	var known: bool = main.fest_known.has(k)
	var state := "max" if known else "locked" if main.rep_level() < S.fest_rank(k) else "open"
	return _upg_row("f:" + k, 1, S.FEST_PARTS[k]["name"], _icon(k), state, 1 if known else 0, 1)


# An upgraded product's recipe: unlocked for gold once its region is open.
func _prod_upg_row(k: String) -> Dictionary:
	var known: bool = k in main.learned_recipes
	var ready: bool = main.region_open(S.UPGRADED[k]["region"])
	var state := "max" if known else "open" if ready else "locked"
	return _upg_row("p:" + k, 1, S.PRODUCTS[k]["name"], _icon(k), state, 1 if known else 0, 1)


# Room the facility gets by itself at a guild rank (main.GIFT_FAC): nothing to buy.
func _gift_row(key: String, n: int) -> Dictionary:
	var have: int = main.lv(key)
	var name: String = main.upgrades[key]["label"] + (" %d" % n if S.RANK_GIFTS[key].size() > 1 else "")
	return _upg_row("g:%s:%d" % [key, n], 1, name, _upg_icon(key), "max" if have >= n else "locked", 1 if have >= n else 0, 1)


func _upg_rows() -> Array:
	var f: String = UPG_GROUPS[upg_group][1]
	var by := {} # grade -> rows
	var add := func(g: int, row: Dictionary):
		if not by.has(g):
			by[g] = []
		by[g].append(row)
	if f == "recipe":
		for k in S.UPGRADED:
			add.call(maxi(0, S.FORGE_REGION_ORDER.find(S.UPGRADED[k]["region"])), _prod_upg_row(k))
		for k in S.RESEARCH:
			if k.begins_with("r_"):
				add.call(int(S.RESEARCH[k].get("rank", 0)), _lab_row(k, 1))
		for k in S.FEST_PARTS:
			if not S.fest_part_gone(k): # the four season goods left on 12-20: their ads go too
				add.call(S.fest_rank(k), _fest_upg_row(k))
	else:
		for key in S.UPGRADE_FAC:
			var steps: Array = S.UPGRADE_FAC[key][1]
			for i in steps.size():
				add.call(int(steps[i]), _lvl_row(key, i + 1))
		for key in S.GIFT_FAC:
			for i in S.RANK_GIFTS[key].size():
				add.call(int(S.RANK_GIFTS[key][i]), _gift_row(key, i + 1))
	var have: int = main.rep_level()
	var rows := []
	for g in S.GUILD_RANKS.size():
		if by.has(g):
			rows.append({"id": "", "level": 0, "name": "길드", "head": true, "rank": g, "low": have < g, "state": ""})
			rows += by[g]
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
	var r: Dictionary = S.RESEARCH[lab_sel]
	var lv: int = S.rlv(lab_sel)
	var top: int = S.research_max(lab_sel)
	var maxed: bool = lv >= top
	var p := upgrade_pane
	_pane_head(p, _lab_icon(lab_sel), r["name"], "Lv %d/%d" % [lv, top], false)
	p["price"].get_parent().visible = false
	p["desc"].text = r["desc"]
	p["mats"].visible = false
	var cost: int = main.research_cost(lab_sel) # gold
	var rank: int = r.get("rank", 0)
	var rank_name: String = S.GUILD_RANKS[rank]
	var reqs := []
	if not maxed and main.rep_level() < rank:
		reqs.append([_ui("rank_" + rank_name), "길드 %s급" % rank_name])
	if not maxed and main.lv("pub") == 0:
		reqs.append([_upg_icon("pub"), main.upgrades["pub"]["label"]])
	_show_reqs(reqs)
	p["need"].visible = false
	var why := " · ".join(reqs.map(func(x): return x[1]))
	var off := true
	if maxed or why != "":
		p["buy"].text = ""
	else:
		p["buy"].text = "%d" % cost
		off = not main.can_pay(cost)
	p["buy"].add_theme_color_override("font_disabled_color", Color(1.0, 0.45, 0.4) if not maxed and why == "" and not main.can_pay(cost) else Color(0.6, 0.6, 0.6))
	p["buy"].icon = _ui("gold") if not maxed and why == "" else _ui("ok") if maxed else _ui("lock")
	p["buy"].tooltip_text = "구매" if not maxed and why == "" else ("완료" if maxed else why)
	if p["buy"].disabled != off:
		p["buy"].disabled = off


# An upgrade's {label, desc, level, max}.
func _upg(key: String) -> Dictionary:
	return main.upgrades[key]


func _upg_open(key: String) -> bool:
	return main.upgrade_open(key)


func _upgrade_parent_ok(key: String) -> bool:
	var p: String = UPGRADE_TREE[key]
	return p == "" or main.lv(p) > 0


func _refresh_upgrades() -> void:
	var bar: Node = upgrade_pane["grid"].get_parent().get_parent().get_child(0)
	if upg_group >= UPG_GROUPS.size():
		_upg_show(0)
		return
	for i in UPG_GROUPS.size():
		bar.get_child(i).button_pressed = i == upg_group
	_upg_list()
	upgrade_pane["mats"].visible = false # only 연금실 research shows them
	var pick := upg_pick.split(":")
	upg_cur = 1 if pick[0] == "r" else 2 if pick[0] == "f" else 3 if pick[0] == "p" else 0
	if upg_cur == 1:
		lab_sel = pick[1]
		_refresh_lab()
		return
	if pick[0] == "g":
		_refresh_gift(pick[1], int(pick[2]))
		return
	if pick[0] == "f":
		_refresh_fest(pick[1])
		return
	if pick[0] == "p":
		_refresh_prod_recipe(pick[1])
		return
	if pick.size() < 2:
		return # nothing picked: the list is empty
	selected_upgrade = pick[1]

	var u := _upg(selected_upgrade)
	var pn := upgrade_pane
	var step := _upg_step()
	var maxed: bool = u["level"] >= step # this row's level is bought
	var later: bool = step > int(u["level"]) + 1
	var p: String = UPGRADE_TREE[selected_upgrade]
	var open: bool = _upg_open(selected_upgrade)
	var rank: String = S.GUILD_RANKS[S.UPGRADE_REP.get(selected_upgrade, 0)]
	_pane_head(pn, _upg_icon(selected_upgrade), u["label"], "Lv %d/%d" % [u["level"], u["max"]], false)
	pn["desc"].text = u["desc"]
	var at_step := u.duplicate()
	at_step["level"] = step - 1
	var c: int = u["cost"] if u.has("cost") else S.cost(at_step)
	pn["price"].get_parent().visible = false # the price is on the buy button
	pn["price"].text = "%dG" % c
	var reqs := [] # [[picture, hover name]] still missing: the guild rank, the upgrade before it
	if later:
		reqs.append([_upg_icon(selected_upgrade), "%s %d 먼저" % [u["label"], step - 1]])
	if not maxed and (later or not open):
		var fneed: int = int(S.UPGRADE_FAC[selected_upgrade][1][step - 1]) if S.UPGRADE_FAC.has(selected_upgrade) else -1
		if fneed >= 0 and main.rep_level() < fneed:
			reqs.append([_ui("rank_" + S.GUILD_RANKS[fneed]), "길드 %s급" % S.GUILD_RANKS[fneed]])
		elif not open and not later:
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
		off = not main.can_pay(c) # every guild upgrade is paid in gold
	pn["buy"].add_theme_color_override("font_disabled_color", Color(1.0, 0.45, 0.4) if why == "" and not main.can_pay(c) else Color(0.6, 0.6, 0.6))
	pn["buy"].icon = _ui("gold") if not maxed and why == "" else _ui("ok") if maxed else _ui("lock")
	pn["buy"].tooltip_text = "구매" if not maxed and why == "" else why
	if maxed:
		pn["buy"].text = ""
	elif why != "":
		pn["buy"].text = ""
	pn["buy"].disabled = off


# A facility's room at a grade (main.GIFT_FAC): it comes by itself, so the button only shows done or locked.
func _refresh_gift(key: String, n: int) -> void:
	var pn := upgrade_pane
	var u: Dictionary = main.upgrades[key]
	var g: int = S.RANK_GIFTS[key][n - 1]
	var done: bool = main.lv(key) >= n
	_pane_head(pn, _upg_icon(key), u["label"], "", false)
	pn["price"].get_parent().visible = false
	pn["desc"].text = u["desc"]
	_show_reqs([] if done else [[_ui("rank_" + S.GUILD_RANKS[g]), "길드 %s급" % S.GUILD_RANKS[g]]])
	pn["need"].visible = false
	pn["buy"].text = ""
	pn["buy"].icon = _ui("ok") if done else _ui("lock")
	pn["buy"].tooltip_text = "완료" if done else "길드 %s급이 되면 저절로" % S.GUILD_RANKS[g]
	pn["buy"].disabled = true


# A poster part's recipe (행사): its effect, the guild rank it waits for, then learn it for gold.
func _refresh_fest(k: String) -> void:
	upg_fest = k
	var pn := upgrade_pane
	var known: bool = main.fest_known.has(k)
	var rank: int = S.fest_rank(k)
	_pane_head(pn, _icon(k), S.FEST_PARTS[k]["name"], "", false)
	pn["price"].get_parent().visible = false
	pn["desc"].text = "제작 탭에서 만들 수 있게 됨 · " + _part_fx(k)
	var reqs := [] if known or main.rep_level() >= rank else [[_ui("rank_" + S.GUILD_RANKS[rank]), "길드 %s급" % S.GUILD_RANKS[rank]]]
	_show_reqs(reqs)
	pn["need"].visible = false
	var cost: int = main.fest_cost(k)
	var off: bool = known or not reqs.is_empty() or not main.can_pay(cost)
	pn["buy"].text = "" if known or not reqs.is_empty() else "%d" % cost
	pn["buy"].icon = _ui("ok") if known else _ui("lock") if not reqs.is_empty() else _ui("gold")
	pn["buy"].add_theme_color_override("font_disabled_color", Color(1.0, 0.45, 0.4) if not known and reqs.is_empty() and not main.can_pay(cost) else Color(0.6, 0.6, 0.6))
	pn["buy"].tooltip_text = "완료" if known else str(reqs[0][1]) if not reqs.is_empty() else "구매"
	if pn["buy"].disabled != off:
		pn["buy"].disabled = off


# An upgraded product's recipe: unlock for gold once its region is open (else the region is shown as the lock).
func _refresh_prod_recipe(k: String) -> void:
	upg_prod = k
	var pn := upgrade_pane
	var known: bool = k in main.learned_recipes
	var reg: String = S.UPGRADED[k]["region"]
	_pane_head(pn, _icon(k), S.PRODUCTS[k]["name"], "", false)
	pn["price"].get_parent().visible = false
	pn["desc"].text = "제작 탭에서 만들 수 있게 됨 · " + main.recipe_text(k)
	var reqs := [] if known or main.region_open(reg) else [[_region_tex(reg), S.REGIONS[reg]["name"]]]
	_show_reqs(reqs)
	pn["need"].visible = false
	var gcost: int = S.recipe_gold_cost(k)
	var off: bool = known or not reqs.is_empty() or main.wallet < gcost
	pn["buy"].text = "" if known or not reqs.is_empty() else "%d" % gcost
	pn["buy"].icon = _ui("ok") if known else _ui("lock") if not reqs.is_empty() else _ui("gold")
	pn["buy"].add_theme_color_override("font_disabled_color", Color(1.0, 0.45, 0.4) if not known and reqs.is_empty() and main.wallet < gcost else Color(0.6, 0.6, 0.6))
	pn["buy"].tooltip_text = "완료" if known else str(reqs[0][1]) if not reqs.is_empty() else "골드로 해금"
	if pn["buy"].disabled != off:
		pn["buy"].disabled = off


# 보고서: one row per finished request, newest on top: the hunt's face, ✓ or ✗, loot as icon ×n, who got hurt (2026-12-18 사용자).
func _report_tab() -> Control:
	var sc := ScrollContainer.new()
	sc.scroll_deadzone = 8
	sc.name = "보고서"
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	report_box = VBoxContainer.new()
	report_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	report_box.add_theme_constant_override("separation", 2)
	sc.add_child(report_box)
	return sc


func _rebuild_reports() -> void:
	for ch in report_box.get_children():
		ch.queue_free()
	var list: Array = main.reports.filter(func(r): return int(r.get("job", -1)) == report_id) # this request's runs; old reports have no job
	list.reverse()
	for r in list:
		var h := _list_row(0, "region", false, func(): pass, false, report_box)
		h.add_theme_constant_override("separation", 8)
		var d := Label.new() # "n회" · WIN / LOSE
		d.text = "%d회" % int(r.get("run", 1))
		d.custom_minimum_size = Vector2(32, 0)
		h.add_child(_ignore(d))
		var ok: bool = r["ok"]
		var wl := Label.new()
		wl.text = "WIN" if ok else "LOSE"
		wl.custom_minimum_size = Vector2(40, 0)
		wl.add_theme_color_override("font_color", Color(0.55, 0.95, 0.5) if ok else OUT_COL)
		h.add_child(_ignore(wl))
		var hps: Array = r.get("hp", []) # ours left/all, theirs left/all (a trade has none)
		var mhps: Array = r.get("mhp", [])
		for side in [["hp", hps, null], ["", mhps, _mon_tex(str(r["monster"]))]]:
			if side[1].size() < 2:
				continue
			var hb := HBoxContainer.new()
			hb.add_theme_constant_override("separation", 2)
			hb.custom_minimum_size = Vector2(72, 0)
			var hic := _pic(_ui("hp") if side[0] == "hp" else side[2])
			hic.custom_minimum_size = Vector2(14, 14)
			hic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hb.add_child(hic)
			var hl := Label.new()
			hl.text = "%d/%d" % [int(side[1][0]), int(side[1][1])]
			hl.add_theme_font_size_override("font_size", 11)
			hl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hb.add_child(hl)
			h.add_child(hb)
		var loot := HFlowContainer.new() # the loot, icon then ×n (wraps; under the first line when it is more than two)
		loot.add_theme_constant_override("v_separation", 2)
		loot.add_theme_constant_override("separation", 8)
		loot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		loot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for k in r.get("loot", {}):
			var one := HBoxContainer.new()
			one.add_theme_constant_override("separation", 2)
			one.tooltip_text = str(S.MATERIALS[k]["name"]) if S.MATERIALS.has(k) else str(k)
			var ic := _pic(_icon(k))
			ic.custom_minimum_size = Vector2(20, 20)
			one.add_child(ic)
			var n := Label.new()
			n.text = "×%d" % int(r["loot"][k])
			n.add_theme_font_size_override("font_size", 11)
			one.add_child(n)
			loot.add_child(one)
		for k in r.get("potions", {}): # the potions that were taken along and used
			var one := HBoxContainer.new()
			one.add_theme_constant_override("separation", 2)
			one.tooltip_text = str(S.PRODUCTS[k]["name"]) if S.PRODUCTS.has(k) else str(k)
			var ic := _pic(_icon(k))
			ic.custom_minimum_size = Vector2(20, 20)
			one.add_child(ic)
			var n := Label.new()
			n.text = "-%d" % int(r["potions"][k])
			n.add_theme_font_size_override("font_size", 11)
			n.add_theme_color_override("font_color", OUT_COL)
			one.add_child(n)
			loot.add_child(one)
		if int(r.get("gold", 0)) > 0: # a trade: the gold it paid
			var gp := HBoxContainer.new()
			gp.add_theme_constant_override("separation", 2)
			var gic := _pic(_ui("gold"))
			gic.custom_minimum_size = Vector2(20, 20)
			gp.add_child(gic)
			var gn := Label.new()
			gn.text = "+%dG" % int(r["gold"])
			gn.add_theme_font_size_override("font_size", 11)
			gp.add_child(gn)
			loot.add_child(gp)
		var drop: String = str(r.get("gear", ""))
		if drop != "" and S.PRODUCTS.has(S.gear_base(drop)): # the piece of gear that dropped, in its 등급 frame
			_frame_cell(loot, _icon(S.gear_base(drop)), _gear_edge(drop), str(S.PRODUCTS[S.gear_base(drop)]["name"]), 22.0)
		var rbox: String = str(r.get("box", "")) # a 상자 the hunt brought (old reports have none)
		if rbox != "":
			_frame_cell(loot, _box_tex(rbox), _box_edge(rbox), "장비 상자", 22.0)
		if loot.get_child_count() > (2 if hps.size() < 2 else 0): # a fight row has no room left on its first line (the four cells take ~250 px): its loot goes under it; a trade row keeps up to two
			var row: Control = h.get_parent()
			var two := VBoxContainer.new()
			two.add_theme_constant_override("separation", 2)
			row.remove_child(h)
			row.add_child(two)
			two.add_child(h)
			two.add_child(loot)
		else:
			h.add_child(loot)


# Left: one short row a day (today so far on top, then the closed days, newest first). Right: the picked day in full.
func _receipt_tab() -> Control:
	var box := VBoxContainer.new()
	box.name = "영수증"
	box.add_theme_constant_override("separation", 8)
	var lsc := ScrollContainer.new() # the same list column as the 지도 tab
	lsc.scroll_deadzone = 8
	lsc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	receipts_box = VBoxContainer.new()
	receipts_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	receipts_box.add_theme_constant_override("separation", 2)
	lsc.add_child(receipts_box)
	box.add_child(lsc)
	var rsc := ScrollContainer.new()
	rsc.scroll_deadzone = 8
	rsc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rsc.size_flags_stretch_ratio = 1.2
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
	box.move_child(rsc, 0)
	_fit_top(rsc, col, box)
	return box


# A list page's top part is as tall as what it says (never squeezing the list under LIST_MIN); the list takes the rest.
func _fit_top(sc: ScrollContainer, content: Control, page: Control) -> void:
	sc.size_flags_vertical = Control.SIZE_FILL
	var fit := func(): sc.custom_minimum_size.y = clampf(content.get_combined_minimum_size().y, 0.0,
		maxf(page.size.y + main.panel_room() - size.y - LIST_MIN, 0.0)) # as if the panel were at its tallest
	content.minimum_size_changed.connect(fit)
	page.resized.connect(fit)


# 남은 작업: the dev notes in S.TODO ([group, text] ...), laid out like 영수증: the groups on the left, the picked one's lines on the right.
var todo_sel := ""
var todo_boxes := [] # [list, lines]


func _todo_tab() -> Control:
	var page := VBoxContainer.new()
	page.name = "남은 작업"
	var box := VBoxContainer.new()
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	page.add_child(box)
	for i in 2:
		var sc := ScrollContainer.new()
		sc.scroll_deadzone = 8
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 2 if i == 0 else 6)
		sc.add_child(v)
		box.add_child(sc)
		todo_boxes.append(v)
	box.move_child(box.get_child(1), 0) # the picked group's lines on top, the groups under them
	_fit_top(box.get_child(0), todo_boxes[1], box)
	_rebuild_todo()
	page.add_child(_pane_line())
	page.add_child(_settings_row())
	return page


func _settings_row() -> Control:
	var bottom := HBoxContainer.new()
	var sound := CheckBox.new()
	sound.text = "효과음 (동전 소리·팡파르)"
	sound.focus_mode = Control.FOCUS_NONE
	sound.custom_minimum_size.y = TOUCH
	sound.button_pressed = fx_sound_on
	sound.toggled.connect(_fx_set_sound)
	sound.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(sound)
	var reset := Button.new()
	reset.text = "게임 초기화"
	reset.custom_minimum_size = Vector2(TOUCH, TOUCH)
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
const RECEIPT_NUM_W := 44.0  # 영수증 list: the 수입 · 지출 columns, an icon cell with the number under it
const IN_COL := Color(0.6, 0.9, 0.6)
const OUT_COL := Color(1.0, 0.55, 0.5)


# 수입 / 지출 pictures; the coin until they exist.
func _money_icon(key: String) -> String:
	return key if _ui(key) else "gold"


const RECEIPT_EDGE := Color(0.55, 0.42, 0.28) # the plain frame of a cell that is no item


# One day in the list: N일차 | 수입 | 지출 (fixed columns from the right). Today so far has a clock.
func _receipt_row(key: String, r: Dictionary) -> void:
	var h := _list_row(0, "region", receipt_sel == key, func(): receipt_sel = key, false, receipts_box)
	if key == "live":
		h.add_child(_ignore(_pic(_ui("clock"))))
	var nm := Label.new()
	nm.text = "%d일차" % int(r["day"])
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(_ignore(nm))
	for it in [[_money_icon("income"), "+%d" % int(r.get("income", 0)), IN_COL],
			[_money_icon("expense"), "-%d" % int(r.get("spend", 0)), OUT_COL]]:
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
	_text_cell(sum, "지출 %d" % int(r.get("spend", 0)), OUT_COL, "발주·제작·고용·일급")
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
	var grid := _text_grid(v, "승급", 2) # two columns: "최고 일매출 n/m" is too wide for three
	audit_ui["head"] = v.get_child(v.get_child_count() - 2)
	for it in AUDIT_ITEMS:
		var tip := "%s: 지금 / 다음 등급 목표" % it[2]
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
	for it in [["wage", "하루 일급 합계"], 
			["total", "누적 매출"], ["visits", "길드에 들어온 손님"], ["missed", "빈손으로 돌아간 모험가"],
			["gps", "초당 매출 (최근 60초)"], ["gap", "매 정각(06~19시)에 오는 손님 (길드 등급이 오를수록 많아짐)"]]:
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
		n.add_theme_font_size_override("font_size", 11)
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


# Every card tab splits card from list at this one line, so it never moves; under it, 4 rows of cards in a 512 panel.
const CARD_H := 252.0 # what runs longer drags inside the card


func refresh() -> void:
	_refresh_tab_shown()
	_place_store()
	_refresh_order()
	if main.displays.has(main.slot_ids()[0]):
		_refresh_display()
	_refresh_craft()

	_refresh_map()
	_refresh_jobs()
	_refresh_inn()
	_refresh_gym()
	_refresh_shop()
	_refresh_fest_board()
	_refresh_menu()
	_refresh_forge()
	_refresh_mercs()
	_refresh_gear()
	for f in head_syncs:
		f.call()


	_refresh_upgrades()

	var live: Dictionary = main.today.duplicate()
	live["end_wallet"] = main.wallet
	for k in main.stats:
		live[k] = main.stats[k] - int(main.today["stats"].get(k, 0))
	live["income"] = int(main.today.get("in", 0))
	live["spend"] = int(main.today.get("out", 0))
	var live_key := "%s|%s|%d|%d|%d|%d|%d|%d" % [live["sold"], live["extra"], int(main.wallet), live["served"], live["missed"], live["visits"], live["income"], live["spend"]]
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
	var rkey := "%d|%d|%s" % [report_id, main.reports.size(), str(main.reports[-1]) if not main.reports.is_empty() else ""]
	if rkey != report_seen:
		report_seen = rkey
		_rebuild_reports()
	if report_view.visible:
		main.reports_unread = 0

	for card in guild_cards:
		card.visible = receipt_sel == "live"

	stat["wage"].text = "일급 %dG" % main.daily_wages()
	stat["total"].text = "누적 매출 %d" % main.stats["sales"]
	stat["visits"].text = "누적 손님 %d" % main.stats["visits"]
	stat["missed"].text = "누적 빈손 %d" % main.stats["missed"]
	stat["gps"].text = "초당 매출 %.1f" % main.gold_per_sec()
	stat["gap"].text = "시간당 손님 %d명" % S.VISIT_WAVE[clampi(main.rep_level(), 0, S.VISIT_WAVE.size() - 1)]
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


func _refresh_audit(lv: int) -> void:
	var p: Dictionary = main.audit_progress()
	var top: bool = lv >= S.GUILD_RANKS.size() - 1 # the last rank: nothing more to fill (F -> E has no goals: it comes with the first close)
	audit_ui["head"].text = "길드 %s급 MAX" % main.rank_name() if top else "승급 %s → %s" % [main.rank_name(), S.GUILD_RANKS[mini(lv + 1, S.GUILD_RANKS.size() - 1)]]
	for it in AUDIT_ITEMS:
		var u: Label = audit_ui[it[0]]
		(u.get_parent() if it[0] == "gold" else u).visible = p.has(it[0])
		if not p.has(it[0]):
			continue
		u.text = "%s %s" % [it[1], main.audit_amount(it[0])]
		u.add_theme_color_override("font_color", Color(0.6, 0.95, 0.6) if p[it[0]] >= 1.0 else Color(0.9, 0.9, 0.9))


# ---------- 진열: backpack-style display grids ----------

# One frame for the three placing boards (매대 · 현상금 · 여관): same size, same 4×4 square cells, only the border art differs.
const FRAME_SIZE := Vector2(216, 240)  # art/ui/frame_shelf.png, frame_board.png, frame_inn.png
const FRAME_IN := Vector2(12, 40)      # top-left of the cells: 12 left and right, 40 above (the buttons' strip), 8 below (12-21 사용자)
const BCELL := Vector2(48, 48)         # 4 × 48 = the whole inside, no gap
const SHELF_SIZE := Vector2(340, 229)  # the 매대 alone is as wide as the window: art/ui/frame_shelf_wide.png (12-25 사용자 14-3)
const SHELF_IN := Vector2(10, 16)      # top-left of its 8 × 5 cells (2 rows, the plank, 3 rows)
const SHELF_CELL := 40.0
const SHELF_GAP := 5.0                 # the plank between the upper and lower shelf
# 메뉴판·여관·훈련장·행사 are as wide as the 매대 (art/ui/frame_*_wide.png), and still take FRAME_SIZE's height (12-25 사용자)
const ROOM_IN := Vector2(10, 24)       # 여관·훈련장: top-left of their 8 × 5 cells of SHELF_CELL
const MENU_ZONES := {"food": Rect2(10, 37, 124, 184), "side": Rect2(140, 37, 112, 90), "drink": Rect2(140, 132, 112, 89),
	"dessert": Rect2(258, 37, 72, 184), "deco": Rect2(66, 5, 27, 21)} # deco = the spot on the top plank
const FEST_RECTS := {"band": Rect2(10, 27, 320, 42), "a0": Rect2(10, 69, 118, 154), "a1": Rect2(128, 69, 118, 154),
	"d0": Rect2(246, 69, 42, 77), "d1": Rect2(288, 69, 42, 77), "d2": Rect2(246, 146, 42, 77), "d3": Rect2(288, 146, 42, 77)}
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
var hold_r := 0            # 진열: turns (90°) of the good in hand, from the turn button (2026-12-15 매대 모양 맞추기)
var turn_btn: Button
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


# One box over a block's cells with a single outline round the whole shape, no lines between its cells (2026-12-15 사용자).
func _draw_shape_box(c: Control, cells: Array, edge: Color, picked: bool) -> void:
	var fill := Color(0.3, 0.23, 0.1, 0.95) if picked else Color(0.05, 0.035, 0.025, 0.95)
	var ink := Color(1.0, 0.85, 0.3) if picked else edge
	var w := 2.0 if picked else 1.0
	var has := func(p: Vector2i) -> bool: return p in cells
	for cell in cells:
		var r := _cell_rect(cell)
		var open := [not has.call(cell + Vector2i.UP), not has.call(cell + Vector2i.RIGHT), not has.call(cell + Vector2i.DOWN), not has.call(cell + Vector2i.LEFT)]
		var ir := r.grow_individual(-1.0 if open[3] else 0.0, -1.0 if open[0] else 0.0, -1.0 if open[1] else 0.0, -1.0 if open[2] else 0.0)
		c.draw_rect(ir, fill)
		if open[0]:
			c.draw_rect(Rect2(ir.position, Vector2(ir.size.x, w)), ink)
		if open[2]:
			c.draw_rect(Rect2(ir.position + Vector2(0, ir.size.y - w), Vector2(ir.size.x, w)), ink)
		if open[3]:
			c.draw_rect(Rect2(ir.position, Vector2(w, ir.size.y)), ink)
		if open[1]:
			c.draw_rect(Rect2(ir.position + Vector2(ir.size.x - w, 0), Vector2(w, ir.size.y)), ink)
		for d in [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]: # inside corners of an L: close the outline
			if has.call(cell + Vector2i(d.x, 0)) and has.call(cell + Vector2i(0, d.y)) and not has.call(cell + d):
				var cx := ir.end.x - 1.0 - w if d.x > 0 else ir.position.x + 1.0
				var cy := ir.end.y - 1.0 - w if d.y > 0 else ir.position.y + 1.0
				c.draw_rect(Rect2(cx, cy, w, w), ink)


# A shelf good's picture in its block shape (art/shelf/<key>.png, 24×24 px a cell), or null.
func _shelf_art(key: String) -> Texture2D:
	if not icons.has("shelf:" + key):
		var path := "res://art/shelf/%s.png" % key
		icons["shelf:" + key] = load(path) if ResourceLoader.exists(path) else null
	return icons["shelf:" + key]


# The frame colour of an item: its rarity; materials and dishes have none.
func _item_edge(key: String) -> Color:
	if S.FURNITURE.has(key):
		return S.RARITY_COLORS[S.FURNITURE[key]["grade"]]
	return S.RARITY_COLORS[S.product_rarity(key)] if S.PRODUCTS.has(key) else Color(0.55, 0.42, 0.28)


const GEAR_GRADE_COL := [Color(0.55, 0.42, 0.28), Color(0.45, 0.72, 0.4), Color(0.4, 0.62, 0.95), Color(0.72, 0.45, 0.95), Color(1.0, 0.62, 0.15)] # 일반·고급·희귀·영웅·전설 (a made piece's frame)


func _gear_edge(key: String) -> Color:
	return GEAR_GRADE_COL[clampi(S.gear_grade(key), 0, 4)]


# A made piece's 단계 (하·중·상 = 1~3 small gold stars) from at (top-left), w apart; a 균형형 piece also gets a small 공격 mark after them.
func _draw_stars(c: CanvasItem, at: Vector2, key: String, w := 6.0, _fit := 0.0, shown := -1) -> void: # shown = 별 so far (the box scene stamps them one by one)
	if key == "":
		return
	var n: int = S.gear_stage(key) + 1
	var kind: int = S.gear_kind(key)
	var atk := _ui("atk") if kind == 1 else _ui("mag") if kind == 2 else null # the kind mark: 균형형 공격, 마력형 마력
	var extra := w + 2.0 if atk else 0.0
	c.draw_rect(Rect2(at - Vector2(1, 1), Vector2(w * n + extra + 2, w + 2)), Color(0, 0, 0, 0.55))
	for i in (n if shown < 0 else mini(n, shown)):
		var ctr := at + Vector2(i * w + w / 2.0, w / 2.0)
		var pts := PackedVector2Array()
		for j in 10:
			var a := -PI / 2.0 + j * PI / 5.0
			var rad := w * 0.5 if j % 2 == 0 else w * 0.22
			pts.append(ctr + Vector2(cos(a), sin(a)) * rad)
		c.draw_colored_polygon(pts, Color(1.0, 0.85, 0.25))
	if atk and shown < 0:
		c.draw_texture_rect(atk, Rect2(at + Vector2(w * n + 2.0, 0), Vector2(w, w)), false)


# A list card's left column for a made piece: its frame in the 등급 colour, the 별 along the bottom.
func _gear_card_icon(b: Button, key: String) -> void:
	_card_icon(b, _icon(S.gear_base(key)), _gear_edge(key))
	_draw_stars(b, Vector2(5, b.size.y - 12), key, 6.0, 32.0)


# A piece's numbers as segs: 체력, 공격 and 마력, each only when above 0 (a 균형형 has two, a 마력형 has 마력).
func _gear_segs(st: Dictionary) -> Array:
	var out := []
	if int(st["hp"]) > 0:
		out.append(["hp", "+%d" % int(st["hp"]), Color(0.6, 0.95, 0.6)])
	if int(st["atk"]) > 0:
		out.append(["atk", "+%d" % int(st["atk"]), Color(1.0, 0.72, 0.45)])
	if int(st["mag"]) > 0:
		out.append(["mag", "+%d" % int(st["mag"]), Color(0.55, 0.75, 1.0)])
	return out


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


# The pixel box an item picture stands for. The 24 px redraws (12-17) show as big as the art they replaced:
# 12x12 icons at double density, weapons as tall as before and 10 wide inside their clear sides.
func _item_box(tex: Texture2D) -> Vector2:
	var f := tex.resource_path.get_file().get_basename()
	if tex.get_size() != Vector2(24, 24) or not tex.resource_path.contains("art/items/"):
		return tex.get_size()
	if f.begins_with("wpn_"):
		return Vector2(10, 24)
	for pre in ["head_", "body_", "gear_", "deco_", "bed_", "fdeco_", "fad_"]:
		if f.begins_with(pre):
			return Vector2(12, 12)
	return Vector2(12, 12) if f in ["beer", "mead", "icewine", "firebrew", "flowertea", "firefly_ade", "cocoa"] else tex.get_size()


# The size to draw tex at: the biggest whole step of its _item_box that fits in room.
func _item_size(tex: Texture2D, room: Vector2) -> Vector2:
	var box := _item_box(tex)
	var sc := maxi(1, floori(minf(room.x / box.x, room.y / box.y)))
	return tex.get_size() * (box.y * sc / tex.get_height())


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
var inn_page: Control
var fest_board: Control
var menu_page: Control
var forge_page: Control


# One tab, placing boards switched over the left picture: 매대 · 메뉴판 · 여관 · 행사 · 대장간.
func _shelf_and_board() -> Control:
	var wrap := VBoxContainer.new()
	wrap.name = "진열"
	shelf_page = _display_tab()
	inn_page = _inn_tab()
	fest_board = _fest_board_tab()
	menu_page = _menu_tab()
	forge_page = _forge_tab()
	gym_page = _gym_tab()
	for page in [shelf_page, inn_page, fest_board, menu_page, forge_page, gym_page]:
		page.size_flags_vertical = Control.SIZE_EXPAND_FILL
		wrap.add_child(page)
	display_tab = wrap
	_show_page("진열")
	tabs.tab_clicked.connect(func(i):
		if tabs.get_tab_control(i) == display_tab:
			_show_page("진열"))
	return wrap


func _show_page(which: String) -> void:
	shelf_page.visible = which == "진열"
	if shelf_page.visible:
		grid_area.set_meta("page", which)
		grid_area.get_meta("upkeep").call()
	inn_page.visible = which == "여관"
	fest_board.visible = which == "행사"
	menu_page.visible = which == "메뉴판"
	forge_page.visible = which == "대장간"
	gym_page.visible = which == "훈련장"


# "< 매대 >" over the left picture of 진열 / 메뉴판 / 여관 / 행사 / 대장간: one head for all, the arrows step through them.
func _left_pages() -> Array: # the left boards in arrow order
	var pages := ["진열"]
	if main.can_cook():
		pages.append("메뉴판") # the pub's menu, once a recipe is learned
	if main.inn_room_count() > 0:
		pages.append("여관") # the attic, once built
	if main.gym_open():
		pages.append("훈련장") # from 길드 C급
	if main.lv("workshop") > 0:
		pages.append("행사") # the festival posters (their parts are made in the workshop)
	return pages # no 대장간 board in this trial


const FRAME_R := 4.0 # corner radius of a placing board, the one _flat boxes have
const FRAME_RIM := 4.0 # the shared edge above and below a board's own picture


func _draw_board_cells(c: Control, g := Vector2i(4, 4), plank := false) -> void: # the empty cells (4×4 but the 6×6 매대·토벌)
	for y in g.y:
		for x in g.x:
			var cr := _grid_cell_rect(g, Vector2i(x, y), plank).grow(-1)
			_draw_cell_line(c, cr)


func _draw_cell_line(c: Control, cr: Rect2) -> void: # one empty cell of a placing board
	c.draw_rect(cr, Color(0, 0, 0, 0.18))
	c.draw_rect(cr, Color(1.0, 0.92, 0.75, 0.24), false, 1.0)


# The frame of a small placing board (대장간, a 4×4 store) and its empty cells: the 매대's old frame_shelf rounded
# edge and sides, the board's own picture (frame_<kind>: 토벌 roof, 여관 windows and door, 대장간 anvil) between them.
func _draw_frame(c: Control, kind: String, g := Vector2i(4, 4)) -> void:
	if kind == "shelf" and g == S.GRID["shelf"]:
		_draw_shelf(c, g)
		return
	var full := Rect2(Vector2.ZERO, FRAME_SIZE)
	var shelf := _ui("frame_" + kind if kind.begins_with("poster") else "frame_shelf") # a season poster is its own rim too
	_draw_rounded(c, shelf, FRAME_SIZE)
	var art := _ui("frame_" + kind)
	if art and art != shelf:
		var side: float = FRAME_RIM if kind in ["inn", "inn_room"] else FRAME_IN.x # the 여관 keeps its wallpaper sides
		var own := full.grow_individual(-side, -FRAME_RIM, -side, -FRAME_RIM)
		c.draw_texture_rect_region(art, own, own)
	c.draw_style_box(_flat(Color(0, 0, 0, 0), Color(0.2, 0.12, 0.06), 2, 0), full)
	if kind in ["shelf", "board", "room"]: # plain inside: the art's old 4-row planks would cross the cells (12-15 사용자)
		c.draw_rect(Rect2(FRAME_IN, BCELL * 4), Color(0.2, 0.12, 0.07))
	_draw_board_cells(c, g)


func _draw_rounded(c: Control, tex: Texture2D, size_: Vector2) -> void: # cut to round corners (the pictures themselves are square)
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	for corner in 4: # top left, top right, bottom right, bottom left
		var mid := Vector2(FRAME_R if corner in [0, 3] else size_.x - FRAME_R, FRAME_R if corner < 2 else size_.y - FRAME_R)
		for i in 5:
			var p := mid + Vector2.from_angle(PI + (corner + i / 4.0) * PI / 2.0) * FRAME_R
			pts.append(p)
			uvs.append(p / size_)
	c.draw_polygon(pts, PackedColorArray([Color.WHITE]), uvs, tex)


func _draw_shelf(c: Control, g: Vector2i) -> void: # the 매대: two wide shelves and their plank, all in the picture
	var art := _ui("frame_shelf_wide")
	_draw_rounded(c, art if art else _ui("frame_shelf"), SHELF_SIZE)
	if not art: # no picture yet: plain inside and a drawn plank over the old one, stretched
		var inside := Rect2(SHELF_IN, Vector2(g) * SHELF_CELL + Vector2(0, SHELF_GAP))
		c.draw_rect(inside, Color(0.2, 0.12, 0.07))
		var top: float = SHELF_IN.y + S.SHELF_SPLIT * SHELF_CELL
		c.draw_rect(Rect2(SHELF_IN.x, top, inside.size.x, SHELF_GAP), Color(0.45, 0.28, 0.14))
	c.draw_style_box(_flat(Color(0, 0, 0, 0), Color(0.2, 0.12, 0.06), 2, 0), Rect2(Vector2.ZERO, SHELF_SIZE))
	_draw_board_cells(c, g, true)


# A wide board's picture and rim. Without the picture yet: `stand_in` stretched, the places inside painted plain
# (false, so the caller can draw its own lines).
func _draw_wide(c: Control, picture: String, stand_in: String, inside: Array) -> bool:
	var art := _ui(picture)
	_draw_rounded(c, art if art else _ui(stand_in), SHELF_SIZE)
	if not art:
		for r in inside:
			c.draw_rect(r, Color(0.2, 0.12, 0.07))
	c.draw_style_box(_flat(Color(0, 0, 0, 0), Color(0.2, 0.12, 0.06), 2, 0), Rect2(Vector2.ZERO, SHELF_SIZE))
	return art != null


func _draw_room(c: Control, picture: String, stand_in: String) -> void: # 여관·훈련장: the wide board and its cells
	_draw_wide(c, picture, stand_in, [Rect2(ROOM_IN, Vector2(S.INN_GRID) * SHELF_CELL)])
	for y in S.INN_GRID.y:
		for x in S.INN_GRID.x:
			_draw_cell_line(c, _inn_slot(Vector2i(x, y)).grow(-1))


func _wide_board(pic: Control) -> void: # after _left_switch: the wide picture, the column as tall as before
	pic.custom_minimum_size = SHELF_SIZE
	pic.set_deferred("size", SHELF_SIZE) # the old minimum still holds until the next frame
	pic.get_parent().custom_minimum_size.y = FRAME_SIZE.y


# One cell of a board: square whole-pixel cells, centred in the 4×48 px frame inside; the 매대 has its own wide one.
func _grid_cell_rect(g: Vector2i, c: Vector2i, plank: Variant = null) -> Rect2: # plank null = the 매대's if g is
	if g == S.GRID["shelf"] if plank == null else plank:
		return Rect2(SHELF_IN + Vector2(c) * SHELF_CELL + Vector2(0, SHELF_GAP if c.y >= S.SHELF_SPLIT else 0.0), Vector2(SHELF_CELL, SHELF_CELL))
	var side := floorf(BCELL.x * 4.0 / maxi(g.x, g.y))
	var org := FRAME_IN + ((BCELL * 4.0 - Vector2(g) * side) / 2.0).floor()
	return Rect2(org + Vector2(c) * side, Vector2(side, side))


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
		b.custom_minimum_size = Vector2(TOUCH, TOUCH)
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
	title.text = {"진열": "매대"}.get(here, here) # shown name; `here` stays the page key
	var row: Control = title.get_parent()
	var upkeep := func(): # an end arrow goes clear but keeps its room: the name never shifts
		var pages := _left_pages()
		var at: String = cur.call()
		title.text = {"진열": "매대"}.get(at, at)
		_switch_ends(arrows, pages.find(at), pages.size())
	row.visibility_changed.connect(upkeep) # the attic is built on another tab, so showing again is soon enough
	pic.set_meta("upkeep", upkeep)
	upkeep.call()
	pic.custom_minimum_size = FRAME_SIZE
	pic.size = FRAME_SIZE
	var hold := Control.new() # a container would reset the board's scale, so it sits in a plain box
	hold.add_child(pic)
	col.add_child(hold)
	hold.custom_minimum_size.y = FRAME_SIZE.y # its own size (scale 1): the panel is only as tall as its content
	hold.resized.connect(func(): pic.position.x = floorf((hold.size.x - pic.size.x) / 2.0))
	pic.visibility_changed.connect(func(): hold.visible = pic.visible)


var head_syncs := [] # one a board page with its picker chips up in the title row


# The picker chips (매대 1·2·3, rooms, seasons) take the name's place in the board's title row; a lone one leaves the name.
func _head_chips(pic: Control, chips: Container) -> void:
	var row: Control = pic.get_parent().get_parent().get_child(0).get_child(0)
	var title: Control = row.get_child(1) # < name >
	chips.get_parent().remove_child(chips)
	row.add_child(chips)
	row.move_child(chips, 2)
	chips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if chips is HFlowContainer:
		chips.alignment = FlowContainer.ALIGNMENT_CENTER
	head_syncs.append(func():
		var many := chips.get_children().filter(func(b): return b.visible and not b.is_queued_for_deletion()).size() > 1
		chips.visible = many
		title.visible = not many)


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
	_head_chips(grid_area, slot_bar)
	_block_card(inv)
	grid_area.custom_minimum_size = SHELF_SIZE
	grid_area.set_deferred("size", SHELF_SIZE) # the old 240 minimum still holds until the next frame
	grid_area.get_parent().custom_minimum_size.y = SHELF_SIZE.y
	_held_head(grid_area, [inv["trash"], turn_btn, inv["ok"]], slot_bar)
	return box


# A wide board has no strip above its cells: while something is held or picked, [X] ([돌리기]) [확인] take the title row
# over from the name or the picker chips (`chips`, null where the row has none), so nothing on the board is covered.
func _held_head(pic: Control, btns: Array, chips: Control = null) -> void:
	var row: Control = pic.get_parent().get_parent().get_child(0).get_child(0)
	var title: Control = row.get_child(1)
	var held := HBoxContainer.new()
	held.add_theme_constant_override("separation", 4)
	held.alignment = BoxContainer.ALIGNMENT_CENTER
	held.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	held.visible = false
	row.add_child(held)
	row.move_child(held, 2)
	for b in btns:
		b.get_parent().remove_child(b)
		b.custom_minimum_size = Vector2(BOARD_BTN, BOARD_BTN)
		held.add_child(b)
	head_syncs.append(func(): # after _head_chips', which puts the name or chips back
		held.visible = btns.any(func(b): return b.visible)
		if chips == null:
			title.visible = not held.visible
		elif held.visible:
			chips.visible = false
			title.visible = false)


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
	_wide_board(inn_area)
	inn_pane = inv
	for i in main.inn_rooms.size():
		var rb := _sub_button("1인실%d" % (i + 1))
		rb.pressed.connect(func(): inn_room = i; inn_sel = -1; refresh())
		inv["bar"].add_child(rb)
		inn_room_btns.append(rb)
	_head_chips(inn_area, inv["bar"])
	for key in S.FURNITURE:
		var k: String = key
		inn_cards[k] = _card_button(inv["grid"], func(b): _draw_furn_card(b, k),
			func(): inn_key = k; inn_sel = -1; refresh())
		inn_cards[k].set_meta("tip", S.FURNITURE[k]["name"])
	inv["trash"].tooltip_text = "빼기"
	inv["trash"].pressed.connect(func(): main.inn_remove(inn_room, inn_sel); inn_sel = -1; refresh())
	_held_head(inn_area, [inv["trash"], inv["ok"]], inv["bar"])
	inv["ok"].pressed.connect(func(): inn_sel = -1; inn_key = ""; refresh())
	return box


# ---------- 상점: furniture, 장비 상자 and hunt materials for gold (12-21 사용자), the 진열 tab's list frame ----------

var shop_pane := {}
var shop_rows := {}   # item -> its card
var shop_cat := "f"   # f 가구 · e 장비 · m 재료 · g 기구
var shop_sel := ""


func _shop_tab() -> Control:
	var box := VBoxContainer.new()
	box.name = "상점"
	var inv := _std_tab(box)
	shop_pane = inv
	for c in [["f", "가구"], ["e", "장비"], ["m", "재료"], ["g", "기구"]]:
		var cat: String = c[0]
		var cb := _sub_button(c[1])
		cb.set_meta("cat", cat)
		cb.pressed.connect(func(): shop_cat = cat; shop_sel = ""; refresh())
		inv["bar"].add_child(cb)
	inv["price"].get_parent().get_child(0).texture = _ui("cost") # what I pay
	inv["fx"] = _chip(inv["body"], "gold", "숙박비")
	inv["fx2"] = _chip(inv["body"], "atk") # a piece of 장비 shows its 체력 and 공격 in these two, as in the 길드원 > 장비 card
	inv["own"] = _chip(inv["body"], "box", "가진 수")
	var stars := Control.new()
	stars.custom_minimum_size = Vector2(0, 14)
	stars.draw.connect(func():
		if shop_sel.begins_with("e:"):
			_draw_stars(stars, Vector2(2, 2), shop_sel.substr(2), 10.0, 150.0))
	inv["body"].add_child(stars)
	inv["body"].move_child(stars, inv["fx"].get_parent().get_index())
	inv["stars"] = stars
	inv["buy"] = _foot_button(inv["foot"], "사기")
	inv["buy"].pressed.connect(func():
		if main.shop_buy(shop_sel):
			refresh())
	inv["reroll"] = _foot_button(inv["foot"], "") # six new pieces for a fee, as the 고용 page's
	_button_face(inv["reroll"], "gold", "새로 뽑기 %d" % S.REROLL_FEE)
	inv["reroll"].pressed.connect(func():
		shop_sel = ""
		main.reroll_shop_gear()
		refresh())
	return box


func _shop_parts(item: String) -> Dictionary: # picture, name, edge, own count for one item
	var k := item.substr(2)
	match item.left(2):
		"f:":
			return {"tex": _top_tex(k, _furn_tex(k)), "name": S.FURNITURE[k]["name"], "edge": S.RARITY_COLORS[S.FURNITURE[k]["grade"]], "own": int(main.furniture.get(k, 0))}
		"e:":
			return {"tex": _icon(S.gear_base(k)), "name": S.gear_stats(k)["name"], "edge": _gear_edge(k), "own": int(main.gear_bag.get(k, 0))}
		"g:":
			return {"tex": _icon(k), "name": S.GYM_GEAR[k]["name"], "edge": Color(0.55, 0.42, 0.28), "own": int(main.gym_owned.get(k, 0))}
	return {"tex": _icon(k), "name": S.MATERIALS[k]["name"], "edge": _item_edge(k), "own": int(main.materials.get(k, 0))}


func _draw_shop_card(b: Button, item: String) -> void:
	var pt := _shop_parts(item)
	if item.begins_with("e:"):
		_gear_card_icon(b, item.substr(2)) # the 장비 card's picture, edge and gold stars
	else:
		_card_icon(b, pt["tex"], pt["edge"])
	var room := _draw_price(b, ["cost", "%d" % S.shop_price(item), GOLD_COL], 6.0)
	_draw_name(b, pt["name"], b.size.x - 44 - room - (14 if item.begins_with("e:") else 0))
	if item.begins_with("e:"):
		var gk := item.substr(2)
		_draw_role(b, Vector2(b.size.x - 30 - room, 4), S.gear_role(gk))
		_draw_segs(b, Vector2(40, 33), _gear_segs(S.gear_stats(gk)), b.size.x - 4)
	elif item.begins_with("f:"):
		_draw_segs(b, Vector2(40, 33), [["gold", "+%d" % S.FURNITURE[item.substr(2)]["appeal"], GOLD_COL]], b.size.x - 4)
	elif item.begins_with("m:"):
		_draw_segs(b, Vector2(40, 33), [["box", "×%d" % S.SHOP_MAT_PACK, Color.WHITE]], b.size.x - 4)
	elif item.begins_with("g:"):
		_draw_segs(b, Vector2(40, 33), _gym_segs(S.GYM_GEAR[item.substr(2)]), b.size.x - 4)


func _refresh_shop() -> void:
	var p := shop_pane
	var items: Array = main.shop_items() if main.shop_open() else []
	for it in items:
		if not shop_rows.has(it):
			var k: String = it
			shop_rows[k] = _card_button(p["grid"], func(b): _draw_shop_card(b, k), func(): shop_sel = k; refresh())
			shop_rows[k].set_meta("tip", _shop_parts(k)["name"])
	var first := ""
	for i in items.size():
		var row: Button = shop_rows[items[i]]
		p["grid"].move_child(row, i)
		row.visible = items[i].left(1) == shop_cat
		row.modulate.a = 1.0 if main.wallet >= S.shop_price(items[i]) else 0.5 # short of gold: dim, as a good that cannot be made
		row.set_pressed_no_signal(items[i] == shop_sel)
		row.queue_redraw()
		if row.visible and first == "":
			first = items[i]
	for cb in p["bar"].get_children():
		cb.set_pressed_no_signal(cb.get_meta("cat", "") == shop_cat)
		cb.visible = cb.get_meta("cat", "") != "g" or main.gym_open() # [기구] opens with the 훈련장
	for k in shop_rows.keys(): # sold or re-rolled pieces leave the list
		if not k in items:
			shop_rows[k].queue_free()
			shop_rows.erase(k)
	if not shop_sel in items or shop_sel.left(1) != shop_cat:
		shop_sel = first
	var has: bool = shop_sel != ""
	var is_e: bool = shop_cat == "e"
	p["info"].visible = has or is_e
	p["reroll"].visible = is_e # still there with no piece left (12-23)
	p["reroll"].disabled = main.wallet < S.REROLL_FEE
	p["reroll"].set_meta("label", "새로 뽑기 %d" % S.REROLL_FEE)
	var info_v: Control = p["body"].get_parent()
	for ch in info_v.get_children(): # an empty list leaves the card blank, but its foot ([새로 뽑기]) stays
		ch.visible = has or ch == p["foot"] or ch.is_ancestor_of(p["foot"]) or (ch.size_flags_vertical & Control.SIZE_EXPAND) != 0
	p["buy"].visible = has
	for ch in p["body"].get_children(): # the chips and stars under the head (the body itself stays: it holds the foot down)
		ch.visible = has
	if not has:
		return
	var pt := _shop_parts(shop_sel)
	_pane_head(p, pt["tex"], pt["name"], "", false, pt["edge"])
	p["price"].text = "%dG" % S.shop_price(shop_sel)
	p["stars"].visible = shop_sel.begins_with("e:")
	p["stars"].queue_redraw()
	p["fx"].get_parent().visible = shop_sel.begins_with("f:") or shop_sel.begins_with("g:") or shop_sel.begins_with("e:")
	p["fx2"].get_parent().visible = false
	if shop_sel.begins_with("e:"):
		var gs: Array = _gear_segs(S.gear_stats(shop_sel.substr(2))) # 체력 first, then 공격
		for fi in 2:
			var fl: Label = p["fx"] if fi == 0 else p["fx2"]
			fl.get_parent().visible = fi < gs.size()
			if fi < gs.size():
				fl.get_parent().get_child(0).texture = _ui(gs[fi][0])
				fl.text = gs[fi][1]
	elif shop_sel.begins_with("f:"):
		p["fx"].get_parent().get_child(0).texture = _ui("gold")
		p["fx"].text = "+%dG" % S.FURNITURE[shop_sel.substr(2)]["appeal"]
	elif shop_sel.begins_with("g:"): # a training piece: 체력 or 공격 a day
		var gd: Dictionary = S.GYM_GEAR[shop_sel.substr(2)]
		p["fx"].get_parent().get_child(0).texture = _ui("hp" if int(gd["hp"]) > 0 else "atk")
		p["fx"].text = "+%d" % maxi(int(gd["hp"]), int(gd["atk"]))
	p["own"].text = "%d" % pt["own"]
	p["buy"].disabled = main.wallet < S.shop_price(shop_sel)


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


func _inn_slot(c: Vector2i) -> Rect2: # one cell of a 여관 or 훈련장 room
	return Rect2(ROOM_IN + Vector2(c) * SHELF_CELL, Vector2(SHELF_CELL, SHELF_CELL))


func _inn_cell_at(pos: Vector2) -> Vector2i:
	for y in S.INN_GRID.y:
		for x in S.INN_GRID.x:
			if _inn_slot(Vector2i(x, y)).has_point(pos):
				return Vector2i(x, y)
	return Vector2i(-9, -9)


func _inn_rect(b: Dictionary) -> Rect2:
	return Rect2(_inn_slot(Vector2i(b["x"], b["y"])).position, Vector2(_furn_size(b["key"])) * _inn_slot(Vector2i.ZERO).size)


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
	_draw_room(inn_area, "frame_inn_room_wide", "frame_inn_room")
	var font := get_theme_default_font() # one bed's night, on the right of the board's top plank
	var fee := "%dG" % main.room_price(inn_room)
	var fee_at := Vector2(SHELF_SIZE.x - 14.0 - font.get_string_size(fee, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x, 17.0)
	inn_area.draw_string_outline(font, fee_at, fee, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 3, Color.BLACK)
	inn_area.draw_string(font, fee_at, fee, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, GOLD_COL)
	var coin := _ui("gold")
	inn_area.draw_texture(coin, Vector2(fee_at.x - coin.get_width() - 3.0, 12.0 - coin.get_height() / 2.0).round())
	var blocks: Array = main.inn_rooms[inn_room]["blocks"] # no spot lines (2026-12-14 사용자: pieces may reach across spots anyway)
	var ghost_bed := _top_tex("bed_straw", _furn_tex("bed_straw"))
	if ghost_bed: # show faint default bed outline on each empty corner bed spot
		for ba in S.INN_BED_ANCHORS:
			var occupied: bool = blocks.any(func(b): return Vector2i(b["x"], b["y"]) == ba and S.FURNITURE[b["key"]]["bed"])
			if not occupied:
				var br := _inn_rect({"key": "bed_straw", "x": ba.x, "y": ba.y})
				var bsc := maxi(1, floori(minf(br.size.x / ghost_bed.get_width(), br.size.y / ghost_bed.get_height())))
				inn_area.draw_texture_rect(ghost_bed, Rect2((br.get_center() - ghost_bed.get_size() * bsc / 2.0).round(), ghost_bed.get_size() * bsc), false, Color(0.55, 0.45, 0.35, 0.25))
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
					inn_area.draw_rect(_inn_slot(Vector2i(x, y)), Color(0, 0, 0, 0.55))
	if inn_sel >= 0 and inn_sel < blocks.size() and S.furn_spot(blocks[inn_sel]["key"]) == "bed": # floor pieces: gold box
		inn_area.draw_style_box(_flat(Color(0, 0, 0, 0), Color(1.0, 0.85, 0.3), 2, 0), _inn_rect(blocks[inn_sel]).grow(-1))


# A floor piece (1칸, 가로 2 or 세로 2) in its box. Its _top art (16 px a cell) lies on the cells; else its icon.
func _draw_floor_piece(b: Dictionary, picked: bool) -> void:
	var k: String = b["key"]
	var at := _inn_rect(b)
	var edge: Color = S.RARITY_COLORS[S.FURNITURE[k]["grade"]]
	var shape: Array = S.furn_shape(k)
	var sz := _furn_size(k)
	if shape.size() == sz.x * sz.y: # a rectangle: one box
		_draw_piece_box(inn_area, at.grow(-2), edge, picked)
	else: # ㄴ·T: a box on each real cell only
		for o in shape:
			_draw_piece_box(inn_area, _inn_slot(Vector2i(b["x"], b["y"]) + o).grow(-2), edge, picked)
	var tex := _top_tex(k, _furn_tex(k))
	if tex.get_size() != Vector2(sz) * 24.0 and tex.get_size() != Vector2(sz) * 16.0: # no _top art (24 px a cell): the icon keeps a margin
		at = at.grow(-5)
	var sc := _furn_up(tex, sz, at)
	inn_area.draw_texture_rect(tex, Rect2((at.get_center() - tex.get_size() * sc / 2.0).round(), tex.get_size() * sc), false)


# How big a piece's picture is drawn: _top art (24 px a cell) 1.5× to fill the 40 px cells, else a whole step.
func _furn_up(tex: Texture2D, cells: Vector2i, at: Rect2) -> float:
	if tex.get_size() == Vector2(cells) * 24.0:
		return 1.5
	return maxf(1.0, floorf(minf(at.size.x / tex.get_width(), at.size.y / tex.get_height())))


# A bed seen from above straight on the boards: the picture, no fill.
func _draw_furn_flat(b: Dictionary) -> void:
	var art := _top_tex(b["key"], _furn_tex(b["key"]))
	var at := _inn_rect(b)
	var up := _furn_up(art, _furn_size(b["key"]), at)
	inn_area.draw_texture_rect(art, Rect2((at.get_center() - art.get_size() * up / 2.0).round(), art.get_size() * up), false)


# The box of a piece standing on a placing board (진열, 여관): rounded, its grade round it, gold while picked.
func _draw_piece_box(c: Control, r: Rect2, edge: Color, picked: bool) -> void:
	var box := _flat(Color(0.3, 0.23, 0.1, 0.95) if picked else Color(0.05, 0.035, 0.025, 0.95), Color(1.0, 0.85, 0.3) if picked else edge, 2 if picked else 1, 0)
	c.draw_style_box(box, r) # square corners (12-21 사용자: boards are square)


# Tap-tap, as on the shelf: a piece picked from the list goes onto the tapped cell (replacing); a tapped piece moves.
func _inn_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.pressed):
		return
	var cell := _inn_cell_at(e.position)
	if cell.x < 0:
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
	_card_icon(b, _top_tex(k, _furn_tex(k)), S.RARITY_COLORS[fu["grade"]])
	var font := get_theme_default_font()
	var shape: Array = S.furn_shape(k)
	var room := _draw_price(b, ["box", "×%d" % int(main.furniture.get(k, 0)), Color.WHITE], 11.0 + _shape_width(shape) * 8) # left of the shape mark: how many are in the pile
	_draw_name(b, fu["name"], b.size.x - 44 - room)
	_draw_segs(b, Vector2(40, 33), [["gold", "+%d" % fu["appeal"], GOLD_COL]], b.size.x - 4)
	_draw_shape_mark(b, shape)


func _refresh_inn() -> void:
	var rooms: int = main.inn_room_count()
	if rooms == 0:
		if inn_page.visible:
			_show_page("진열")
		return
	inn_room = clampi(inn_room, 0, rooms - 1)
	for i in inn_room_btns.size():
		inn_room_btns[i].visible = i < rooms
		inn_room_btns[i].set_pressed_no_signal(i == inn_room)
	if inn_key != "" and int(main.furniture.get(inn_key, 0)) <= 0:
		inn_key = ""
	var any_owned := false
	for k in inn_cards:
		var own: bool = int(main.furniture.get(k, 0)) > 0 # only what is in the pile (bought in the 상점)
		any_owned = any_owned or own
		inn_cards[k].visible = own
		inn_cards[k].set_pressed_no_signal(k == inn_key)
		inn_cards[k].queue_redraw()
	if inn_sel >= main.inn_rooms[inn_room]["blocks"].size():
		inn_sel = -1
	inn_pane["trash"].visible = inn_sel >= 0
	inn_pane["ok"].visible = inn_sel >= 0 or inn_key != ""
	inn_area.queue_redraw()


# ---------- 훈련장 (12-21 사용자): one room a 직업, pieces on a 5×5 board like the 여관; the day's trainee gains what the pieces add ----------

var gym_page: Control
var gym_area: Control
var gym_pane := {}
var gym_info := {}            # the left info card of a picked member (shown instead of the board on [길드원])
var gym_room := 0
var gym_chip := "gear"        # "gear" 기구 · "merc" 길드원
var gym_key := ""             # piece picked from the list
var gym_sel := -1             # block picked on the board
var gym_merc := -1            # member picked on [길드원]
var gym_cards := {}           # piece key -> card
var gym_merc_cards := {}      # merc id -> card
var gym_room_btns := []
var gym_chip_btns := []


func _gym_tab() -> Control:
	var box := VBoxContainer.new()
	box.name = "훈련장"
	gym_area = Control.new()
	gym_area.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	gym_area.draw.connect(_draw_gym)
	gym_area.gui_input.connect(_gym_input)
	var inv := _std_tab(box, gym_area)
	_left_switch(gym_area, "훈련장")
	_wide_board(gym_area)
	gym_pane = inv
	var bv: Control = inv["grid"].get_parent().get_parent()
	var rooms := HBoxContainer.new() # a room a 직업, by its icon
	rooms.add_theme_constant_override("separation", 4)
	bv.add_child(rooms)
	bv.move_child(rooms, 0)
	for ri in S.ROLES.size():
		var r: int = ri
		var rb := _sub_button(["검 훈련장", "활 훈련장", "마법 훈련장"][r])
		rb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rb.pressed.connect(func():
			gym_room = r
			gym_sel = -1
			gym_merc = -1
			refresh())
		rooms.add_child(rb)
		gym_room_btns.append(rb)
	rooms.alignment = BoxContainer.ALIGNMENT_CENTER
	_head_chips(gym_area, rooms)
	_held_head(gym_area, [inv["trash"], inv["ok"]], rooms)
	for c in [["gear", "기구"], ["merc", "길드원"]]:
		var cat: String = c[0]
		var cb := _sub_button(c[1])
		cb.pressed.connect(func():
			gym_chip = cat
			gym_key = ""
			gym_sel = -1
			refresh())
		inv["bar"].add_child(cb)
		gym_chip_btns.append(cb)
	for gk in S.GYM_GEAR:
		var k: String = gk
		gym_cards[k] = _card_button(inv["grid"], func(b): _draw_gym_card(b, k), func():
			gym_key = k
			gym_sel = -1
			refresh())
		gym_cards[k].set_meta("tip", S.GYM_GEAR[k]["name"])
	inv["trash"].tooltip_text = "빼기"
	inv["trash"].pressed.connect(func():
		main.gym_remove(gym_room, gym_sel)
		gym_sel = -1
		refresh())
	inv["ok"].pressed.connect(func(): gym_sel = -1; gym_key = ""; refresh())
	# the left card of a picked member: 1..5 and [훈련] under it, as on 제작 (it takes the board's place on [길드원])
	var d := _info_pane()
	var old: Control = d["foot"]
	var foot := VBoxContainer.new()
	foot.add_theme_constant_override("separation", 4)
	old.get_parent().add_child(foot)
	old.get_parent().move_child(foot, old.get_index())
	old.get_parent().remove_child(old)
	old.queue_free()
	d["foot"] = foot
	d["price"].get_parent().visible = false
	d["hp"] = _chip(d["body"], "hp", "체력")
	d["atk"] = _chip(d["body"], "atk", "공격")
	_auto_foot(d, "훈련", func(v):
		var m = main.merc_by_id(gym_merc)
		if m != null:
			m["train_on"] = v
		refresh(), func(n):
		var m = main.merc_by_id(gym_merc)
		if m != null:
			main.set_train_prio(m, n)
		refresh())
	var info: Control = d["info"]
	info.custom_minimum_size = Vector2.ZERO
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.visible = false
	info.custom_minimum_size.y = FRAME_SIZE.y # as tall as the board: the list and its chips stay put
	d["body"].size_flags_vertical = Control.SIZE_FILL # 1..5 and [훈련] right under the content
	gym_area.get_parent().get_parent().add_child(info) # the column, beside the board's box
	gym_info = d
	return box


func _gym_cells(b: Dictionary) -> Array:
	return S.gym_shape(b["key"]).map(func(o): return o + Vector2i(b["x"], b["y"]))


func _gym_size(k: String) -> Vector2i:
	var size := Vector2i.ONE
	for o in S.gym_shape(k):
		size = size.max(o + Vector2i.ONE)
	return size


func _gym_anchor(key: String, cell: Vector2i) -> Vector2i: # where a tap puts the piece down: any cell it would cover will do
	for o in S.gym_shape(key):
		var at: Vector2i = cell - o
		if S.gym_shape(key).all(func(p): var c: Vector2i = at + p; return c.x >= 0 and c.x < S.INN_GRID.x and c.y >= 0 and c.y < S.INN_GRID.y):
			return at
	return Vector2i(-9, -9)


func _gym_moving(blocks: Array) -> String:
	return gym_key if gym_key != "" else (blocks[gym_sel]["key"] if gym_sel >= 0 and gym_sel < blocks.size() else "")


func _draw_gym() -> void:
	_draw_room(gym_area, "frame_gym_wide", "frame_shelf")
	var font := get_theme_default_font() # the top plank: who trains today, and what the room adds a day
	var tr: Dictionary = main.gym_trainee(gym_room)
	var g: Vector2i = main.gym_gain(gym_room)
	var x := 14.0
	if not tr.is_empty():
		var face := _portrait(str(tr["sprite"]))
		if face:
			gym_area.draw_texture_rect(face, Rect2(x, 4.0, 16, 16), false)
		x += 20.0
	for gi in [["hp", g.x], ["atk", g.y]]:
		var ic := _ui(gi[0])
		if ic:
			gym_area.draw_texture(ic, Vector2(x, 6.0))
		var txt := "+%d" % gi[1]
		gym_area.draw_string_outline(font, Vector2(x + 14.0, 17.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 3, Color.BLACK)
		gym_area.draw_string(font, Vector2(x + 14.0, 17.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.6, 0.95, 0.6) if gi[0] == "hp" else Color(1.0, 0.72, 0.45))
		x += 18.0 + font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 6.0
	var blocks: Array = main.gym_rooms[gym_room]["blocks"]
	for i in blocks.size():
		var k: String = blocks[i]["key"]
		var at := Rect2(_inn_slot(Vector2i(blocks[i]["x"], blocks[i]["y"])).position, Vector2(_gym_size(k)) * _inn_slot(Vector2i.ZERO).size)
		_draw_piece_box(gym_area, at.grow(-2), Color(0.55, 0.42, 0.28), i == gym_sel)
		var tex := _icon(k)
		if tex:
			var ms := tex.get_size() * 1.5 # 36 px in the 40 px cells, as the 여관's furniture
			gym_area.draw_texture_rect(tex, Rect2((at.get_center() - ms / 2.0).round(), ms), false)
	var moving := _gym_moving(blocks)
	if moving != "": # dim where it can't go
		for y in S.INN_GRID.y:
			for cx in S.INN_GRID.x:
				if _gym_anchor(moving, Vector2i(cx, y)).x == -9:
					gym_area.draw_rect(_inn_slot(Vector2i(cx, y)), Color(0, 0, 0, 0.55))


func _gym_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.pressed):
		return
	var cell := _inn_cell_at(e.position)
	if cell.x < 0:
		return
	var blocks: Array = main.gym_rooms[gym_room]["blocks"]
	var at := -1
	for i in blocks.size():
		if cell in _gym_cells(blocks[i]):
			at = i
	var moving := _gym_moving(blocks)
	var to := _gym_anchor(moving, cell) if moving != "" else Vector2i(-9, -9)
	var stays: bool = gym_sel >= 0 and gym_sel < blocks.size() and to == Vector2i(blocks[gym_sel]["x"], blocks[gym_sel]["y"])
	if e.button_index == MOUSE_BUTTON_RIGHT and at >= 0:
		main.gym_remove(gym_room, at)
		gym_sel = -1
	elif e.button_index != MOUSE_BUTTON_LEFT:
		return
	elif gym_key == "" and at >= 0 and (gym_sel < 0 or at == gym_sel or stays): # pick it
		gym_sel = at
	elif to.x != -9:
		if main.gym_place(gym_room, moving, to, -1 if gym_key != "" else gym_sel):
			gym_key = ""
			gym_sel = -1
	refresh()


func _draw_gym_card(b: Button, k: String) -> void:
	var gd: Dictionary = S.GYM_GEAR[k]
	_card_icon(b, _icon(k), Color(0.55, 0.42, 0.28))
	var shape: Array = S.gym_shape(k)
	var room := _draw_price(b, ["box", "×%d" % int(main.gym_owned.get(k, 0)), Color.WHITE], 11.0 + _shape_width(shape) * 8)
	_draw_name(b, gd["name"], b.size.x - 44 - room)
	_draw_segs(b, Vector2(40, 33), _gym_segs(gd), b.size.x - 4)
	_draw_shape_mark(b, shape)


func _gym_segs(gd: Dictionary) -> Array: # what a piece adds a day: 체력 or 공격
	var out := []
	if int(gd["hp"]) > 0:
		out.append(["hp", "+%d" % int(gd["hp"]), Color(0.6, 0.95, 0.6)])
	if int(gd["atk"]) > 0:
		out.append(["atk", "+%d" % int(gd["atk"]), Color(1.0, 0.72, 0.45)])
	return out


func _draw_gym_merc(b: Button, id: int) -> void:
	var m = main.merc_by_id(id)
	if m == null:
		return
	_card_icon(b, _portrait(m["sprite"]), S.RARITY_COLORS[0])
	if m["state"] == "train": # training counts as resting: the same 💤 on the face
		b.draw_texture_rect(_ui("emote_zzz"), Rect2(26, 2, 12, 12), false)
	_draw_prio(b, int(m.get("train_prio", 3)), bool(m.get("train_on", true)), false)
	_draw_name(b, main.merc_label(m), b.size.x - 44 - 24)
	var t: Vector2i = S.trained(m)
	_draw_segs(b, Vector2(40, 33), [["hp", "%d/%d" % [t.x, S.TRAIN_CAP.x], Color(0.6, 0.95, 0.6)], ["atk", "%d/%d" % [t.y, S.TRAIN_CAP.y], Color(1.0, 0.72, 0.45)]], b.size.x - 4)


func _refresh_gym() -> void:
	if not main.gym_open():
		if gym_page.visible:
			_show_page("진열")
		return
	var p := gym_pane
	for i in gym_room_btns.size():
		gym_room_btns[i].set_pressed_no_signal(i == gym_room)
	gym_chip_btns[0].set_pressed_no_signal(gym_chip == "gear")
	gym_chip_btns[1].set_pressed_no_signal(gym_chip == "merc")
	if gym_key != "" and int(main.gym_owned.get(gym_key, 0)) <= 0:
		gym_key = ""
	var any_owned := false
	for k in gym_cards:
		var own: bool = int(main.gym_owned.get(k, 0)) > 0
		any_owned = any_owned or own
		gym_cards[k].visible = gym_chip == "gear" and own
		gym_cards[k].set_pressed_no_signal(k == gym_key)
		gym_cards[k].queue_redraw()
	var first := -1
	for m in main.mercs: # a card a member, only the room's 직업 shown
		var id: int = m["id"]
		if not gym_merc_cards.has(id):
			gym_merc_cards[id] = _card_button(p["grid"], func(b): _draw_gym_merc(b, id), func():
				gym_merc = id
				refresh())
		var here: bool = S.role_of(str(m["sprite"])) == gym_room
		gym_merc_cards[id].visible = gym_chip == "merc" and here
		gym_merc_cards[id].modulate.a = 0.5 if S.train_full(m) else 1.0 # at the cap: dim
		gym_merc_cards[id].set_pressed_no_signal(id == gym_merc)
		gym_merc_cards[id].queue_redraw()
		if here and first < 0:
			first = id
	var cur = main.merc_by_id(gym_merc)
	if cur == null or S.role_of(str(cur["sprite"])) != gym_room:
		gym_merc = first
		cur = main.merc_by_id(gym_merc)
	var on_merc: bool = gym_chip == "merc"
	gym_area.visible = not on_merc
	var info: Control = gym_info["info"]
	info.visible = on_merc and cur != null
	if info.visible:
		_pane_head(gym_info, _portrait(cur["sprite"]), main.merc_label(cur), "", false)
		var t: Vector2i = S.trained(cur)
		gym_info["hp"].text = "%d/%d" % [t.x, S.TRAIN_CAP.x]
		gym_info["atk"].text = "%d/%d" % [t.y, S.TRAIN_CAP.y]
		_prio_paint(gym_info, int(cur.get("train_prio", 3)))
		gym_info["auto"].set_pressed_no_signal(bool(cur.get("train_on", true)))
	var blocks: Array = main.gym_rooms[gym_room]["blocks"]
	if gym_sel >= blocks.size():
		gym_sel = -1
	p["trash"].visible = gym_sel >= 0 and not on_merc
	p["ok"].visible = (gym_sel >= 0 or gym_key != "") and not on_merc
	gym_area.queue_redraw()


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
	_wide_board(fest_area)
	fest_pane = inv
	for i in 4:
		var sb := _sub_button(S.SEASON_NAMES[i])
		sb.pressed.connect(func():
			fest_season = i
			fest_key = ""
			fest_sel = ""
			refresh())
		inv["bar"].add_child(sb)
	_head_chips(fest_area, inv["bar"])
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
	_held_head(fest_area, [inv["trash"], inv["ok"]], inv["bar"])
	return box


func _fest_row(zone: String) -> String: # main.posters' key for a zone
	return "ads" if zone.begins_with("a") else "deco" if zone.begins_with("d") else "band"


func _fest_i(zone: String) -> int: # which ad or decoration
	return int(zone.substr(1)) if zone != "band" else 0


func _fest_zone(pos: Vector2) -> String:
	for zone in FEST_ZONES:
		if FEST_RECTS[zone].has_point(pos):
			return zone
	return ""


func _fest_at(zone: String) -> String: # the part standing there ("" = empty)
	var p: Dictionary = main.posters[fest_season]
	return p["band"] if zone == "band" else p[_fest_row(zone)][_fest_i(zone)]


func _fest_fits(key: String, zone: String) -> bool:
	return {"band": "band", "main": "ads", "deco": "deco"}[S.FEST_PARTS[key]["part"]] == _fest_row(zone)


func _draw_fest() -> void:
	if fest_season < 0:
		return
	var art := "poster_%d" % fest_season
	if not _draw_wide(fest_area, "frame_%s_wide" % art, "frame_" + art if _ui("frame_" + art) else "frame_poster", FEST_RECTS.values()):
		for zone in FEST_ZONES: # board, season rim and slot grooves are one picture; this stands in for it
			_draw_cell_line(fest_area, FEST_RECTS[zone].grow(-1))
	var on: bool = main.fest_now() == fest_season
	var when := "진행 중" if on else "D-%d" % (main.fest_next_day(fest_season) - main.day_of(main.game_time))
	var font := get_theme_default_font() # on the right of the board's top plank, as the 여관's fee
	var at := Vector2(SHELF_SIZE.x - 14.0 - font.get_string_size(when, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x, 18.0)
	fest_area.draw_string_outline(font, at, when, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 3, Color.BLACK)
	fest_area.draw_string(font, at, when, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, GOLD_COL)
	for zone in FEST_ZONES:
		var r: Rect2 = FEST_RECTS[zone]
		var k := _fest_at(zone)
		if k != "": # an empty slot is just the groove in frame_poster
			_draw_piece_box(fest_area, r.grow(-2), PART_EDGE, zone == fest_sel)
			var tex := _icon(k)
			var wide := _ui("fband_wide") if zone == "band" else null # the ribbon across the top row
			if wide:
				_draw_ribbon(wide, r)
			elif tex:
				var size := _item_size(tex, Vector2.ONE * (minf(r.size.x, r.size.y) - 10.0))
				fest_area.draw_texture_rect(tex, Rect2((r.get_center() - size / 2.0).round(), size), false)
		if fest_key != "" and not _fest_fits(fest_key, zone): # dim where it can't go
			fest_area.draw_rect(r, Color(0, 0, 0, 0.35))


# The ribbon at 3× across its whole zone: the ends as drawn, the plain middle stretched.
func _draw_ribbon(tex: Texture2D, r: Rect2) -> void:
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 8
	sb.texture_margin_right = 8
	var size := Vector2(floorf((r.size.x - 4.0) / 3.0), tex.get_height())
	fest_area.draw_set_transform((r.get_center() - size * 1.5).round(), 0.0, Vector2(3, 3))
	fest_area.draw_style_box(sb, Rect2(Vector2.ZERO, size))
	fest_area.draw_set_transform(Vector2.ZERO)


# Tap-tap, as on the other boards: a part picked from the list goes onto its zone; a tapped ad or decoration moves.
func _fest_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.pressed):
		return
	var zone := _fest_zone(e.position)
	if zone == "":
		return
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
	_draw_segs(b, Vector2(40, 33), [["up", _part_short(k), GOLD_COL]])


func _refresh_fest_board() -> void:
	if main.lv("workshop") == 0: # a restart took the smith away
		if fest_board.visible:
			_show_page("진열")
		return
	if fest_season < 0:
		fest_season = S.season_of(main.day_of(main.game_time))
	for i in 4:
		fest_pane["bar"].get_child(i).set_pressed_no_signal(i == fest_season)
	if fest_key != "" and not main.furn_ready(fest_key):
		fest_key = ""
	if fest_sel != "" and _fest_at(fest_sel) == "":
		fest_sel = ""
	for k in fest_cards:
		var fp: Dictionary = S.FEST_PARTS[k]
		var ok: bool = main.furn_ready(k)
		fest_cards[k].visible = (fp["part"] == "band" or fp["season"] == fest_season) and (ok or main.fest_part_open(k))
		fest_cards[k].disabled = not ok
		fest_cards[k].modulate.a = 1.0 if ok else 0.5
		fest_cards[k].set_pressed_no_signal(k == fest_key)
		fest_cards[k].queue_redraw()
	fest_pane["trash"].visible = fest_sel != ""
	fest_area.queue_redraw()


# ---------- 메뉴판 (12-15 사용자): the pub's menu as a board. 판 = 메뉴: only what is on it sells. Zones are fixed
# like a set tray: 요리 top-left 3×2, 음료 top-right 2×2, 밑반찬 bottom-left 3, 데코 bottom-right 2. ----------

const MENU_GROUPS := [["요리", "food"], ["샐러드", "side"], ["디저트", "dessert"], ["음료", "drink"], ["데코", "deco"]]
const MENU_GHOST := {"food": "stew", "side": "herb_salad", "dessert": "pudding", "drink": "beer", "deco": "deco_leaf"} # faint in an empty cell
const MENU_VESSEL := {"food": "plate", "side": "bowl", "dessert": "dessert", "drink": "coaster"} # art/menu/<this>: under a dish's own picture
var menu_area: Control
var menu_pane := {}
var menu_cards := {}         # dish / 데코 key -> its card
var menu_group := 0
var menu_key := ""           # picked from the list
var menu_sel := -1           # picked cell on the board


func _menu_tab() -> Control:
	var box := VBoxContainer.new()
	box.name = "메뉴"
	menu_area = Control.new()
	menu_area.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	menu_area.draw.connect(_draw_menu)
	menu_area.gui_input.connect(_menu_input)
	var inv := _std_tab(box, menu_area)
	_left_switch(menu_area, "메뉴판")
	_wide_board(menu_area)
	menu_pane = inv
	for i in MENU_GROUPS.size():
		var gb := _sub_button(MENU_GROUPS[i][0])
		gb.pressed.connect(func():
			menu_group = i
			menu_key = ""
			refresh())
		inv["bar"].add_child(gb)
	for key in S.DISHES.keys() + S.PRODUCTS.keys().filter(func(x): return S.PRODUCTS[x].has("deco")):
		var k: String = key
		menu_cards[k] = _card_button(inv["grid"], func(b): _draw_menu_card(b, k),
			func():
				menu_key = k
				menu_sel = -1
				refresh())
		menu_cards[k].set_meta("tip", S.DISHES[k]["name"] if S.DISHES.has(k) else S.PRODUCTS[k]["name"])
	inv["trash"].tooltip_text = "내리기"
	inv["trash"].pressed.connect(func():
		main.menu_remove(menu_sel)
		menu_sel = -1
		refresh())
	_held_head(menu_area, [inv["trash"], inv["ok"]])
	inv["ok"].pressed.connect(func(): menu_sel = -1; menu_key = ""; refresh())
	menu_del = _board_btn("x") # the picked 세트 off the list: the same X as the top strip's, in the board's bottom-right corner
	menu_del.tooltip_text = "세트 지우기"
	menu_del.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	menu_del.offset_left = -46
	menu_del.offset_right = -6
	menu_del.offset_top = -46
	menu_del.offset_bottom = -6
	menu_del.visible = false
	menu_del.pressed.connect(func():
		main.menu_set_clear(main.menu_cur) # the 칸 stays, empty
		menu_key = ""
		menu_sel = -1
		refresh())
	menu_area.add_child(menu_del)
	# 세트 목록 (12-21 사용자): the right column's first screen; a set picked opens the dish list with 「◀ 세트 목록」 over it
	var sc: Control = inv["grid"].get_parent()
	var bv: Control = sc.get_parent()
	menu_head = HBoxContainer.new() # only the 판매 count now; the back button sits left of the chips
	menu_head.add_theme_constant_override("separation", 6)
	bv.add_child(menu_head)
	bv.move_child(menu_head, 0)
	menu_back = _back_button(func():
		menu_in_list = true
		menu_key = ""
		menu_sel = -1
		refresh())
	var bar: Control = inv["bar"]
	bar.add_child(menu_back)
	bar.move_child(menu_back, 0)
	menu_sep = VSeparator.new()
	bar.add_child(menu_sep)
	bar.move_child(menu_sep, 1)
	menu_count = Label.new()
	menu_count.add_theme_font_size_override("font_size", 12)
	menu_head.add_child(menu_count)
	menu_set_sc = ScrollContainer.new()
	menu_set_sc.scroll_deadzone = 8
	menu_set_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	menu_set_sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	menu_set_box = VBoxContainer.new()
	menu_set_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_set_box.add_theme_constant_override("separation", 4)
	menu_set_sc.add_child(menu_set_box)
	bv.add_child(menu_set_sc)
	return box


var menu_in_list := true     # the right column shows the 세트 list (else the dishes of the picked set)
var menu_del: Button
var menu_head: HBoxContainer
var menu_back: Button
var menu_sep: VSeparator
var menu_count: Label
var menu_set_sc: ScrollContainer
var menu_set_box: VBoxContainer
var menu_set_rows := []      # per set: [card, toggle]


# The list: a row a 세트 (its dishes small, its price, 판매 toggle) and a [+] at the end.
func _rebuild_menu_sets() -> void:
	for ch in menu_set_box.get_children():
		menu_set_box.remove_child(ch)
		ch.queue_free()
	menu_set_rows.clear()
	for si in main.menu_sets.size():
		var i: int = si
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		var card := _card_button(row, func(b): _draw_set_row(b, i), func():
			main.menu_set_pick(i)
			menu_in_list = false
			menu_key = ""
			menu_sel = -1
			refresh())
		card.custom_minimum_size = Vector2(0, TOUCH)
		var tg := _foot_button(row, "", true) # the same toggle as [자동 제작]: the turning mark left, the word in the middle
		tg.size_flags_horizontal = Control.SIZE_SHRINK_END
		tg.custom_minimum_size = Vector2(76, TOUCH)
		_button_face(tg, "auto", "판매", true)
		tg.toggled.connect(func(on: bool):
			if not main.menu_set_toggle(i):
				tg.set_pressed_no_signal(not on)
			refresh())
		menu_set_box.add_child(row)
		menu_set_rows.append([card, tg])


func _draw_set_row(b: Button, i: int) -> void:
	if i >= main.menu_sets.size():
		return
	var board: Array = main.menu_sets[i]["board"]
	var font := get_theme_default_font()
	var label := "세트 %d" % (i + 1)
	b.draw_string(font, Vector2(6, b.size.y / 2.0 + 4.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.85, 0.8, 0.6))
	var price: int = main.set_price(board)
	if price > 0:
		_draw_price(b, ["gold", "%d" % price, GOLD_COL], 6.0, true)
	var dishes: Array = S.set_dishes(board) # right of the name, on its line: one small framed cell a dish
	var cell := 24.0
	var gap := 4.0
	var x := 6.0 + font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 10.0
	for k in dishes:
		var cr := Rect2(x, (b.size.y - cell) / 2.0, cell, cell)
		b.draw_style_box(_edge_box(Color(0.75, 0.55, 0.3) if S.DISHES.has(k) else _item_edge(k)), cr) # the edit card's own frame (dishes: its tan)
		var tex := _icon(k)
		if tex:
			var ms := _item_size(tex, Vector2.ONE * (cell - 6.0))
			b.draw_texture_rect(tex, Rect2((cr.get_center() - ms / 2.0).round(), ms), false)
		x += cell + gap


func _menu_rect(i: int) -> Rect2: # a 칸 of main.menu_board stands for its whole zone's place
	return MENU_ZONES[S.menu_zone(i)]


func _menu_art(k: String) -> Texture2D: # art/menu/<key>.png, null without one
	if k == "":
		return null
	if not icons.has("menu:" + k):
		var path := "res://art/menu/%s.png" % k
		icons["menu:" + k] = load(path) if ResourceLoader.exists(path) else null
	return icons["menu:" + k]


func _menu_zone_rect(zone: String) -> Rect2: # the zone's whole shape: its one place (12-15 사용자)
	var r := Rect2()
	for i in main.menu_board.size():
		if S.menu_zone(i) == zone:
			r = r.merge(_menu_rect(i)) if r.has_area() else _menu_rect(i)
	return r


func _menu_at(pos: Vector2) -> int:
	for i in main.menu_board.size():
		if _menu_rect(i).has_point(pos):
			return S.menu_anchor(S.menu_zone(i))
	return -1


func _draw_menu() -> void:
	# the board picture with its empty plates (as the 대장간's 마네킹)
	var pic := _draw_wide(menu_area, "frame_menu_wide", "frame_shelf", MENU_ZONES.values())
	for zone in MENU_GHOST: # one thing per zone, drawn big on its plate (12-15 사용자: 3×2 cells' size)
		var r := _menu_zone_rect(zone)
		var i: int = S.menu_anchor(zone)
		var k: String = main.menu_board[i]
		if not pic:
			menu_area.draw_rect(r.grow(-0.5), Color(1.0, 0.85, 0.5, 0.95), false, 1.0)
		var big := _menu_art(k) # drawn for the platter, at 1× (12-15 사용자)
		var tex := big if big else _icon(k) if k != "" else (_icon(MENU_GHOST[zone]) if not pic else null) # the picture already shows the empty plate
		var dim: bool = k == "" or (S.DISHES.has(k) and not (main.dish_ready(k) and main.in_season(k))) # out of ingredients or out of season
		var plate := _menu_art(MENU_VESSEL.get(zone, "")) if big else null # one vessel per zone, under the dish (12-15 사용자)
		if plate:
			menu_area.draw_texture(plate, (r.get_center() - plate.get_size() / 2.0).round())
		if tex:
			var ms: Vector2 = tex.get_size() if big else _item_size(tex, Vector2.ONE * (minf(minf(r.size.x, r.size.y), 76.0) - 8.0))
			menu_area.draw_texture_rect(tex, Rect2((r.get_center() - ms / 2.0).round(), ms), false, Color(1, 1, 1, (0.18 if k == "" else 0.4) if dim else 1.0))
		if i == menu_sel:
			menu_area.draw_style_box(_flat(Color(0, 0, 0, 0), Color(1.0, 0.85, 0.3), 2, 0), r.grow(-2))
		var hold: String = menu_key if menu_key != "" else (main.menu_board[menu_sel] if menu_sel >= 0 else "")
		if hold != "" and S.menu_kind(hold) != zone: # dim where it can't go
			menu_area.draw_rect(r, Color(0, 0, 0, 0.45))
	var font := get_theme_default_font() # this 세트's price, on the top plank
	var fee := "%dG" % main.set_price(main.menu_board)
	var coin_w: float = _ui("gold").get_width() + 3.0
	var fee_w := font.get_string_size(fee, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var tag := _ui("menu_price_tag") # the 48×28 price tag behind the value (the shelf's own is price_tag.png)
	var mid_y := 25.0
	var mid_x := 175.0 # on the top plank
	if tag:
		menu_area.draw_texture(tag, Vector2(roundf(mid_x - tag.get_width() / 2.0), 4.0))
	var fee_at := Vector2(roundf(mid_x - (coin_w + fee_w) / 2.0 + coin_w), mid_y + 5.0) # centred on the tag
	menu_area.draw_string_outline(font, fee_at, fee, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 3, Color.BLACK)
	menu_area.draw_string(font, fee_at, fee, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, GOLD_COL)
	var coin := _ui("gold")
	menu_area.draw_texture(coin, Vector2(fee_at.x - coin.get_width() - 3.0, mid_y - coin.get_height() / 2.0).round())


# Tap-tap, as on the other boards: a pick from the list goes onto a cell of its zone; a tapped one moves (swapping).
func _menu_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.pressed):
		return
	var i := _menu_at(e.position)
	if i < 0:
		return
	var here: String = main.menu_board[i]
	if e.button_index == MOUSE_BUTTON_RIGHT and here != "":
		main.menu_remove(i)
		menu_sel = -1
	elif e.button_index != MOUSE_BUTTON_LEFT:
		return
	elif menu_key != "":
		if main.menu_place(i, menu_key):
			menu_key = ""
	elif menu_sel >= 0 and menu_sel != i and S.menu_zone(menu_sel) == S.menu_zone(i):
		main.menu_place(i, main.menu_board[menu_sel])
		menu_sel = -1
	elif here != "":
		menu_sel = i
	else:
		menu_sel = -1
	refresh()


func _draw_menu_card(b: Button, k: String) -> void:
	var deco: bool = S.PRODUCTS.has(k)
	_card_icon(b, _icon(k), _item_edge(k) if deco else Color(0.75, 0.55, 0.3))
	var room := 0.0 if deco else _draw_price(b, ["gold", "%d" % main.dish_price_now(k), GOLD_COL])
	_draw_name(b, S.PRODUCTS[k]["name"] if deco else S.DISHES[k]["name"], b.size.x - 44 - room)
	if deco:
		_draw_segs(b, Vector2(40, 33), [["emote_love", "%d" % S.deco_appeal(k), APPEAL_COL]])
	else:
		_draw_segs(b, Vector2(40, 33), [["emote_love", "%d" % main.dish_appeal(k), APPEAL_COL]])


func _refresh_menu() -> void:
	if not main.can_cook():
		if menu_page.visible:
			_show_page("진열")
		return
	if menu_set_rows.size() != main.menu_sets.size():
		_rebuild_menu_sets()
	for i in menu_set_rows.size():
		var on: bool = main.menu_sets[i]["on"]
		menu_set_rows[i][0].set_pressed_no_signal(on) # a selling set keeps the picked-card look
		menu_set_rows[i][0].queue_redraw()
		menu_set_rows[i][1].set_pressed_no_signal(on)
		var empty: bool = S.set_dishes(main.menu_sets[i]["board"]).is_empty()
		menu_set_rows[i][1].disabled = not on and (empty or main.menu_on_count() >= main.menu_set_cap()) # empty, or the 판매 seats are full
		menu_set_rows[i][0].modulate.a = 0.5 if empty else 1.0
		menu_set_rows[i][1].queue_redraw()
	menu_set_sc.visible = menu_in_list
	menu_pane["grid"].get_parent().visible = not menu_in_list
	menu_pane["bar"].visible = not menu_in_list
	menu_back.visible = not menu_in_list
	menu_sep.visible = not menu_in_list
	menu_count.visible = menu_in_list
	menu_count.text = "판매 %d/%d" % [main.menu_on_count(), main.menu_set_cap()]
	menu_del.visible = not menu_in_list and not S.set_dishes(main.menu_board).is_empty()
	var zone: String = MENU_GROUPS[menu_group][1]
	for i in MENU_GROUPS.size():
		menu_pane["bar"].get_child(i + 2).set_pressed_no_signal(i == menu_group) # after 뒤로 and its divider
	for k in menu_cards:
		var open: bool = main.unlocked(k) if S.PRODUCTS.has(k) else main.dish_open(k)
		menu_cards[k].visible = open and S.menu_kind(k) == zone
		var up: bool = main.on_menu(k)
		menu_cards[k].disabled = up or (S.PRODUCTS.has(k) and main.have_unit(k) <= 0) # on the board already / no 데코 to make
		menu_cards[k].modulate.a = 0.5 if menu_cards[k].disabled else 1.0
		menu_cards[k].set_pressed_no_signal(k == menu_key)
		menu_cards[k].queue_redraw()
	if menu_key != "" and (main.on_menu(menu_key) or S.menu_kind(menu_key) != zone):
		menu_key = ""
	if menu_sel >= main.menu_board.size() or (menu_sel >= 0 and main.menu_board[menu_sel] == ""):
		menu_sel = -1
	menu_pane["trash"].visible = menu_sel >= 0
	menu_pane["ok"].visible = menu_sel >= 0 or menu_key != ""
	menu_area.queue_redraw()


# ---------- 대장간: 마네킹 + 보석 소켓 ----------

var forge_area: Control
var forge_pane := {}
var forge_cards := {}    # 장비 or 보석 key -> Button
var forge_set := 0       # the 세트 whose tab is open
var forge_role := 0      # the mannequin tapped last = its 직업
var forge_tabs: Array = [] # [세트 1]..[세트 4]
var forge_sel := ""      # what the X takes off it: a part, or "gem:<part>"
var forge_pick := ""     # 장비 or 보석 in hand
var forge_marks: Array = [] # [[Rect2, tip]] of the numbers in the bottom band, as last drawn
# art/ui/frame_forge.png holds four 96×96 cells (one 세트's 마네킹 per 직업, 2×2); the rects below are in the first one.
const FORGE_ORG := Vector2(12, 28)
const FORGE_CELL := 96.0
const FORGE_PIECES := {"head": Rect2(12, 28, 48, 48), "body": Rect2(12, 76, 48, 48), "weapon": Rect2(60, 28, 48, 96)} # 1 · 1 · 2 of the 4×4 board's cells, no gap
const FORGE_SOCKETS := {"head": Rect2(41, 57, 16, 16), "body": Rect2(41, 105, 16, 16), "weapon": Rect2(89, 105, 16, 16)} # on the picture, bottom right


func _forge_off(i: int) -> Vector2:
	return Vector2(i % 2, i / 2) * FORGE_CELL


func _forge_cell_at(pos: Vector2) -> int: # which mannequin (-1 = none)
	if not Rect2(FORGE_ORG, Vector2(FORGE_CELL, FORGE_CELL) * 2).has_point(pos):
		return -1
	var c := Vector2i((pos - FORGE_ORG) / FORGE_CELL)
	var idx := c.x + c.y * 2
	return idx if idx < S.ROLES.size() else -1 # only the 직업s there are


# A 직업's 12px mark with its top left at `at`; its first letter until art/ui/role_*.png exists.
func _draw_role(c: CanvasItem, at: Vector2, role: int, alpha := 1.0) -> void:
	if role < 0:
		return
	var tex := _ui(S.ROLE_ICONS[role])
	if tex:
		c.draw_texture_rect(tex, Rect2(at, Vector2(12, 12)), false, Color(1, 1, 1, alpha))
	else:
		c.draw_string(get_theme_default_font(), at + Vector2(0, 11), S.ROLES[role].left(1), HORIZONTAL_ALIGNMENT_CENTER, 12, 11, Color(1.0, 0.85, 0.5, alpha))


func _gem_tex(gem: String) -> Texture2D:
	return _icon("gem_" + gem)


func _trait_tex(t: String) -> Texture2D:
	return _ui("trait_" + t)


func _gem_edge(gem: String) -> Color:
	return S.RARITY_COLORS[clampi(int(gem.get_slice("_", 1)) - 1, 0, 2)]


func _gem_fx(gem: String) -> String:
	var kind := gem.get_slice("_", 0)
	var i := int(gem.get_slice("_", 1)) - 1
	var g: Dictionary = S.GEMS[kind]
	match kind:
		"atk":
			return "+%d · 모든 특징 +%d" % [int(g["atk"][i]), int(g["power"][i])] # the chip before it carries the 공격 icon
		"hp":
			return "+%d · 성공 +%d%%" % [int(g["hp"][i]), int(round(float(g["surv"][i]) * 100.0))] # the chip before it carries the 체력 icon
	return "+%d" % int(g["power"][i]) # the chip before it carries the 특징 icon


func _gem_keys() -> Array:
	var out := []
	for kind in S.GEMS:
		for i in S.GEM_LEVELS:
			out.append("%s_%d" % [kind, i + 1])
	return out


func _forge_item_tip(key: String) -> String: # the name only (2026-12-20 사용자: 호버팁은 이름과 설명)
	return str(S.gear_stats(key)["name"])


func _forge_tab() -> Control:
	var box := VBoxContainer.new()
	box.name = "대장간"
	forge_area = Control.new()
	forge_area.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	forge_area.draw.connect(_draw_forge)
	forge_area.gui_input.connect(_forge_input)
	var inv := _std_tab(box, forge_area)
	_left_switch(forge_area, "대장간")
	forge_pane = inv
	inv["bar"].visible = true
	forge_tabs = []
	for i in 4:
		var at: int = i
		var sb := _sub_button("세트 %d" % (i + 1))
		sb.pressed.connect(func():
			forge_set = at
			forge_sel = ""
			refresh())
		inv["bar"].add_child(sb)
		forge_tabs.append(sb)
	var gear: Array = S.PRODUCTS.keys().filter(func(x): return S.PRODUCTS[x].has("gear"))
	for key in gear + _gem_keys():
		var k: String = key
		forge_cards[k] = _card_button(inv["grid"], func(b): _draw_forge_card(b, k), func():
			forge_pick = k # another card or a placing changes it; pressing it again does not
			forge_sel = ""
			refresh())
	inv["trash"].tooltip_text = "빼기"
	inv["trash"].pressed.connect(func():
		_forge_remove(forge_sel)
		refresh())
	return box


func _forge_remove(sel: String) -> void:
	if sel.begins_with("gem:"):
		main.forge_gem(forge_set, forge_role, sel.substr(4), "")
	elif sel != "":
		main.forge_take(forge_set, forge_role, sel)
	forge_sel = ""


# What is at this point of the board, in its mannequin's cell: "gem:<part>" (a socket), a part (its piece), or "".
func _forge_hit(pos: Vector2) -> String:
	var i := _forge_cell_at(pos)
	if i < 0:
		return ""
	var p := pos - _forge_off(i)
	for part in FORGE_SOCKETS:
		if FORGE_SOCKETS[part].grow(2).has_point(p):
			return "gem:" + part
	for part in FORGE_PIECES:
		if FORGE_PIECES[part].grow(2).has_point(p):
			return part
	return ""


func _forge_at(hit: String, i: int) -> String: # the 장비 or 보석 key sitting there on 직업 i's mannequin of the open 세트
	var bp: Dictionary = main.forge_blueprints[forge_set][i]
	return str(bp["gems"].get(hit.substr(4), "")) if hit.begins_with("gem:") else str(bp.get(hit, ""))


func _forge_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.pressed):
		return
	var i := _forge_cell_at(e.position)
	if i < 0 or forge_set >= main.forge_blueprints.size():
		return
	var hit := _forge_hit(e.position)
	if e.button_index == MOUSE_BUTTON_RIGHT:
		if hit != "" and _forge_at(hit, i) != "":
			forge_role = i
			_forge_remove(hit)
			refresh()
		return
	if e.button_index != MOUSE_BUTTON_LEFT:
		return
	forge_role = i
	if S.PRODUCTS.get(forge_pick, {}).has("gear"): # a piece knows its own place: any tap on the mannequin
		if main.forge_put(forge_set, i, forge_pick): # a weapon stays in hand on another 직업's mannequin
			forge_pick = ""
		forge_sel = ""
	elif forge_pick != "" and hit.begins_with("gem:") and _forge_at(hit, i) != forge_pick:
		main.forge_gem(forge_set, i, hit.substr(4), forge_pick)
		if main.gem_free(forge_pick) <= 0:
			forge_pick = ""
		forge_sel = ""
	else:
		forge_sel = hit if hit != "" and _forge_at(hit, i) != "" else ""
		if forge_sel != "":
			forge_pick = ""
	refresh()


func _draw_forge() -> void:
	_draw_frame(forge_area, "forge", Vector2i.ZERO)
	var font := get_theme_default_font()
	if forge_set >= main.forge_blueprints.size():
		return
	var only: int = S.gear_role(forge_pick) # a weapon in hand: only its 직업's mannequin stays bright
	for i in S.ROLES.size():
		var off := _forge_off(i)
		var cell := Rect2(FORGE_ORG + off, Vector2(FORGE_CELL, FORGE_CELL))
		var bp: Dictionary = main.forge_blueprints[forge_set][i]
		for part in FORGE_PIECES:
			var r: Rect2 = FORGE_PIECES[part]
			r.position += off
			var key: String = bp.get(part, "")
			var tex: Texture2D = _icon(key) if key != "" else null # empty: the picture's mannequin and hanger show (2026-12-16 사용자)
			var on: bool = i == forge_role and forge_sel == part
			_draw_cell_line(forge_area, r.grow(-1))
			if key != "":
				forge_area.draw_style_box(_flat(Color(0.05, 0.035, 0.025, 0.3), Color(1.0, 0.85, 0.3) if on else _item_edge(key), 2 if on else 1, 0), r.grow(-1)) # thin: the mannequin wears it
			if tex:
				var ts: Vector2 = tex.get_size() * (3.0 * _item_box(tex).y / tex.get_height())
				forge_area.draw_texture_rect(tex, Rect2((r.get_center() - ts / 2.0).round(), ts), false, Color.WHITE)
		for part in FORGE_SOCKETS:
			var r: Rect2 = FORGE_SOCKETS[part]
			r.position += off
			var gem := str(bp["gems"].get(part, ""))
			var lit: bool = (i == forge_role and forge_sel == "gem:" + part) or (S.gem_ok(forge_pick) and gem == "")
			var sb := _flat(Color(0, 0, 0, 0.6), Color(1.0, 0.85, 0.3) if lit else _gem_edge(gem) if gem != "" else Color(1.0, 0.92, 0.75, 0.3), 1, 0)
			sb.set_corner_radius_all(8)
			forge_area.draw_style_box(sb, r)
			if gem != "":
				forge_area.draw_texture(_gem_tex(gem), r.position + Vector2(2, 2))
		_draw_role(forge_area, cell.position + Vector2(3, 3), i)
		if only >= 0 and only != i:
			forge_area.draw_rect(cell.grow(-1), Color(0, 0, 0, 0.6))
	_draw_zones(forge_area)
	# the tapped mannequin's 대비 and 특징, on the wooden band under the cells; what is 0 stays out
	forge_marks = []
	var bp: Dictionary = main.forge_blueprints[forge_set][forge_role]
	var fake := {"gear_slots": {}, "gems": bp["gems"]}
	var items := [] # [texture, number, tip]
	var guards := {}
	for part in S.GEAR_PARTS:
		var st: Dictionary = S.gear_stats(str(bp.get(part, "")))
		if st["ok"]:
			fake["gear_slots"][part] = bp[part]
			guards[st["guard"]] = int(guards.get(st["guard"], 0)) + 1
	for g in guards:
		items.append([_hazard_tex(g), guards[g], S.HAZARD_NAMES[g]])
	var power: Dictionary = S.gear_bonus(fake)["power"]
	for t in S.TRAIT_GEM:
		var n: int = power[S.TRAIT_GEM[t]]
		if n > 0:
			var needs: Array = S.REGIONS.keys().map(func(r): return "%s %d" % [S.REGIONS[r]["name"], S.TRAIT_NEED[r]])
			items.append([_trait_tex(t), n, "%s: %s 보석으로 막음\n필요한 양: %s" % [S.TRAIT_NAMES[t], S.GEMS[S.TRAIT_GEM[t]]["name"], " · ".join(needs)]])
	var total := -6.0
	for it in items:
		total += 14.0 + font.get_string_size(str(it[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 6.0
	var x := roundf(108.0 - total / 2.0)
	for it in items:
		var w: float = 14.0 + font.get_string_size(str(it[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		forge_area.draw_texture(it[0], Vector2(x, 224))
		forge_area.draw_string_outline(font, Vector2(x + 14, 234), str(it[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 3, Color(0, 0, 0, 0.7))
		forge_area.draw_string(font, Vector2(x + 14, 234), str(it[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.92, 0.7))
		forge_marks.append([Rect2(x - 2, 218, w + 4, 22), it[2]])
		x += w + 6.0


func _forge_hold_text(pos: Vector2) -> String:
	for mk in forge_marks:
		if mk[0].has_point(pos):
			return mk[1]
	var i := _forge_cell_at(pos)
	if i < 0 or forge_set >= main.forge_blueprints.size():
		return ""
	var hit := _forge_hit(pos)
	if hit.begins_with("gem:"):
		var gem := _forge_at(hit, i)
		return S.gem_name(gem) if gem != "" else "소켓"
	if hit != "":
		var key := _forge_at(hit, i)
		return _forge_item_tip(key) if key != "" else "%s %s" % [S.ROLES[i], PART_NAMES[hit]]
	return ""


func _draw_forge_card(b: Button, k: String) -> void:
	var font := get_theme_default_font()
	if S.gem_ok(k):
		_card_icon(b, _gem_tex(k), _gem_edge(k))
		b.draw_string(font, Vector2(40, 16), S.gem_name(k).replace(" 보석", ""), HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 44, 12, Color.WHITE)
		var free: int = main.gem_free(k)
		_draw_segs(b, Vector2(40, 33), [["box", "%d" % free, Color.WHITE if free > 0 else EMPTY_COL]])
		return
	var st: Dictionary = S.gear_stats(k)
	_card_icon(b, _icon(k), S.RARITY_COLORS[clampi(int(st["tier"]) - 1, 0, 2)])
	b.set_meta("key", "") # the card's own tip, not the plain item one
	var room := _draw_price(b, ["gold", "%d" % st["price"], GOLD_COL], 20.0 if S.gear_role(k) < 0 else 34.0) # left of the danger and 직업 marks
	_draw_name(b, st["name"], b.size.x - 44 - room)
	b.draw_texture_rect(_hazard_tex(st["guard"]), Rect2(b.size.x - 16, 4, 12, 12), false)
	_draw_role(b, Vector2(b.size.x - 30, 4), S.gear_role(k))
	_draw_segs(b, Vector2(40, 33), [["atk", "+%d" % st["atk"], Color(1.0, 0.72, 0.45)] if st["atk"] > 0 else ["hp", "+%d" % st["hp"], Color(0.6, 0.95, 0.6)]], b.size.x - 16)
	if main.forge_blueprints.any(func(fs): return fs.any(func(bp): return bp.get(S.PRODUCTS[k]["gear"], "") == k)) and _ui("ok"):
		b.draw_texture(_ui("ok"), b.size - _ui("ok").get_size() - Vector2(4, 4))


func _refresh_forge() -> void:
	if main.lv("workshop") == 0:
		if forge_page.visible:
			_show_page("진열")
		return
	var n: int = main.forge_blueprints.size()
	if n == 0:
		return
	forge_set = clampi(forge_set, 0, n - 1)
	for i in forge_tabs.size():
		var tb: Button = forge_tabs[i]
		tb.disabled = i >= n
		tb.icon = _lock_tex() if i >= n else null
		tb.tooltip_text = "길드 %s급이 되면 열려요" % S.GUILD_RANKS[S.RANK_GIFTS["forge_size"][i - 1]] if i >= n else ""
		tb.set_pressed_no_signal(i == forge_set)
	for k in forge_cards:
		var b: Button = forge_cards[k]
		if S.gem_ok(k):
			b.visible = int(main.gems.get(k, 0)) > 0
			b.modulate.a = 1.0 if main.gem_free(k) > 0 else 0.55
			b.set_meta("tip", S.gem_name(k))
		else:
			b.visible = main.unlocked(k)
			b.set_meta("tip", _forge_item_tip(k))
		b.set_pressed_no_signal(k == forge_pick)
		b.queue_redraw()
	if S.gem_ok(forge_pick) and main.gem_free(forge_pick) <= 0:
		forge_pick = ""
	if forge_sel != "" and _forge_at(forge_sel, forge_set) == "":
		forge_sel = ""
	forge_pane["trash"].visible = forge_sel != ""
	forge_area.queue_redraw()


# The picked block: picture, name, count, price, and its three buttons (same size, along the bottom).
func _block_card(d: Dictionary) -> void:
	var card: Control = d["info"]
	d["n"] = _chip(d["sub"], "shelf", "가진 수 (매대+창고)")
	d["n"].get_parent().visible = false # no count (12-15 사용자)
	d["price"].get_parent().tooltip_text = "지금 받는 값"
	d["body"].visible = false
	d["body"].get_parent().get_child(1).visible = false # no divider: nothing under it but the button
	d["card"] = card
	block_take = d["trash"] # throw the picked block off the shelf (its goods back to the warehouse)
	block_take.tooltip_text = "빼기 (창고로)"
	block_take.pressed.connect(func(): main.remove_block(selected_slot, selected_block); selected_block = -1; refresh())
	block_card = d
	turn_btn = _board_btn("turn") # turns the good in hand 90° (a picked block turns where it stands if it still fits)
	turn_btn.tooltip_text = "돌리기"
	turn_btn.visible = false
	block_take.get_parent().add_child(turn_btn)
	turn_btn.pressed.connect(_turn_held)
	_board_btns(d, false, turn_btn) # X · 돌리기 · 확인 in the top strip
	d["ok"].pressed.connect(func():
		selected_block = -1
		palette_key = ""
		block_armed = false
		hover = {}
		refresh())


# The first turn, from r + `from` quarter turns on, that goes on an empty board at all (a 3-tall good never stands on a shelf).
func _turn_from(key: String, r: int, from: int) -> int:
	var g: Vector2i = S.GRID[S.slot_kind(selected_slot)]
	for i in range(from, from + 4):
		for y in g.y:
			for x in g.x:
				var cells: Array = S.block_cells({"key": key, "x": x, "y": y, "r": (r + i) % 4})
				if cells.all(func(c): return c.x < g.x and c.y < g.y) and S.one_shelf(cells, g):
					return (r + i) % 4
	return r


func _turn_held() -> void:
	var key := palette_key
	if key == "" and selected_block >= 0:
		key = main.displays[selected_slot]["blocks"][selected_block]["key"]
	if key == "":
		return
	hold_r = _turn_from(key, hold_r, 1)
	if palette_key == "" and selected_block >= 0:
		var b: Dictionary = main.displays[selected_slot]["blocks"][selected_block]
		var at := Vector2i(b["x"], b["y"])
		var g: Vector2i = S.GRID[S.slot_kind(selected_slot)]
		var spots := [] # every cell of the board, the nearest first
		for y in g.y:
			for x in g.x:
				spots.append(Vector2i(x, y))
		spots.sort_custom(func(p, q): return p.distance_squared_to(at) < q.distance_squared_to(at))
		var old := int(b.get("r", 0)) # turned where it is or close by, else the turn after; far off only if none goes close
		var turned := false
		for reach in [2.0, 99.0]:
			for i in range(1, 4):
				var r := (old + i) % 4
				if not turned and r == _turn_from(key, r, 0):
					for c in spots:
						if c.distance_to(at) <= reach and main.move_block(selected_slot, selected_block, c, r):
							hold_r = r
							turned = true
							break
	if not hover.is_empty():
		_set_hover(hover["key"], hover["cell"])
	refresh()


# Called by main when a display in the shop is clicked.
func show_left(which: String) -> void: # 진열 tab on one of its left screens (게시 / 여관 / 행사), from a tap on the strip
	tabs.current_tab = tabs.get_tab_idx_from_control(display_tab)
	_show_page(which)
	refresh()


func show_slot(id: String) -> void:
	selected_slot = id
	palette_key = ""
	selected_block = -1
	tabs.current_tab = tabs.get_tab_idx_from_control(display_tab)
	_show_page("진열")
	refresh()


func _slot_name(id: String) -> String:
	return "%s %d" % [S.STORAGE_NAMES[S.slot_kind(id)], int(id.right(1)) + 1]


func _cell_rect(c: Vector2i) -> Rect2: # one square slot of the shown board
	return _grid_cell_rect(S.GRID.get(S.slot_kind(selected_slot), Vector2i(4, 4)), c)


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
		var done: bool = main.place_replace(selected_slot, palette_key, cell, from[0], from[1], hold_r) if not from.is_empty() \
			else main.place_replace(selected_slot, palette_key, cell, "", -1, hold_r)
		if done:
			palette_key = ""
			selected_block = -1
	elif selected_block >= 0 and block_armed and i != selected_block: # the picked block moves to the tapped cell (replacing)
		var key: String = main.displays[selected_slot]["blocks"][selected_block]["key"]
		if main.place_replace(selected_slot, key, cell, selected_slot, selected_block, hold_r) or i < 0:
			selected_block = -1
	elif i >= 0: # pick it
		selected_block = i
		block_armed = true
		hold_r = int(main.displays[selected_slot]["blocks"][i].get("r", 0))
	hover = {}
	refresh()


func _set_hover(key: String, cell: Vector2i) -> void:
	var g: Vector2i = S.GRID[S.slot_kind(selected_slot)] # replacing is allowed: only the edges can stop it
	var cells: Array = S.block_cells({"key": key, "x": cell.x, "y": cell.y, "r": hold_r})
	var inside: bool = cells.all(func(c): return c.x >= 0 and c.y >= 0 and c.x < g.x and c.y < g.y) and S.one_shelf(cells, g)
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
	var font := get_theme_default_font()
	var pic := Rect2(FRAME_IN, BCELL * 4)
	_draw_frame(grid_area, "shelf", g)


	var blocks: Array = main.displays[selected_slot]["blocks"]
	var linked := {} # with a good picked on the board: the goods grouped with it (같은 용도 or 같은 온도), shown in pink
	if selected_block >= 0 and selected_block < blocks.size():
		for attr in ["use", "temp"]:
			for gr in S.shelf_groups(blocks, main.off_season_goods(), attr):
				if selected_block in gr and gr.size() > 1:
					for bi in gr:
						linked[bi] = true
	for i in blocks.size(): # one framed box per block over all its cells; a picked one stays where it is until it lands (2026-12-14 사용자)
		var b: Dictionary = blocks[i]
		var col: Color = S.PRODUCTS[b["key"]]["color"]
		var picked: bool = i == selected_block and block_armed and palette_key == "" # in hand: faded where it was
		var cells: Array = S.block_cells(b)
		_draw_shape_box(grid_area, cells, SYN_PINK if linked.has(i) and i != selected_block else S.RARITY_COLORS[S.product_rarity(b["key"])], i == selected_block)
		var a := (1.0 if main.for_sale(b["key"]) > 0 else 0.35) * (0.4 if picked else 1.0) # sold out: faded; picked up: faded too
		var mid := Rect2() # the icon over the whole block (a 2-cell weapon gets a 2-cell picture)
		for c in cells:
			mid = _cell_rect(c) if mid.size == Vector2.ZERO else mid.merge(_cell_rect(c))
		mid = mid.grow(-3)
		var itex := _icon(b["key"])
		if _draw_block_art(cells, b["key"], int(b.get("r", 0)), a):
			continue
		if itex: # whole-number scale, centred
			var ts: Vector2 = itex.get_size()
			ts = _item_size(itex, mid.size)
			grid_area.draw_texture_rect(itex, Rect2((mid.get_center() - ts / 2.0).round(), ts), false, Color(1, 1, 1, a))
		else:
			grid_area.draw_rect(Rect2(mid.get_center() - Vector2(8, 8), Vector2(16, 16)), Color(col, a))

	if not hover.is_empty(): # ghost: green = fits, red = doesn't
		var ghost: Array = S.block_cells({"key": hover["key"], "x": hover["cell"].x, "y": hover["cell"].y, "r": hold_r}) \
			.filter(func(c): return c.x >= 0 and c.y >= 0 and c.x < g.x and c.y < g.y)
		var gc := Color(0.3, 1.0, 0.4) if hover["ok"] else Color(1.0, 0.25, 0.2)
		_draw_cells(ghost, Color(gc, 0.3), gc)
		if ghost.size() == S.shape_of(hover["key"]).size(): # the picture turns with 회전 too (2026-12-15 사용자)
			_draw_block_art(ghost, hover["key"], hold_r, 0.75)


# One picture over a block's whole shape (art/shelf, 24 px a cell), turned by r; false if the good has none.
func _draw_block_art(cells: Array, key: String, r: int, a: float) -> bool:
	var art := _shelf_art(key)
	if not art:
		return false
	var box := Rect2()
	for c in cells:
		box = _cell_rect(c) if box.size == Vector2.ZERO else box.merge(_cell_rect(c))
	var sz: Vector2 = art.get_size() * _cell_rect(cells[0]).size.x / 24.0
	grid_area.draw_set_transform(box.get_center(), r * PI / 2.0)
	grid_area.draw_texture_rect(art, Rect2(-sz / 2.0, sz), false, Color(1, 1, 1, a))
	grid_area.draw_set_transform(Vector2.ZERO)
	return true


# A paper price tag hanging from the plank under a block: art/ui/price_tag.png (nine-slice) or a drawn one.
func _draw_price_tag(font: Font, top_mid: Vector2, text: String, sale: bool, max_w := 999.0) -> void:
	var w := minf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 9, max_w)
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
	grid_area.draw_string(font, r.position + Vector2(5, 10), text, HORIZONTAL_ALIGNMENT_LEFT, w - 6, 11,
		Color(0.75, 0.12, 0.08) if sale else Color(0.22, 0.14, 0.07))


# A good's second line: on a shelf (발주) = the shelf icon. The price is at the card's top right (_draw_price).
func _draw_stats(c: CanvasItem, at: Vector2, key: String, price_only := false) -> void:
	var blk_at: Array = main.block_of(key)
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
		var big := maxf(ts.x, ts.y)
		var sc := 34.0 / big if big > 34.0 else float(floori(34.0 / big)) # big art fits the frame, small art grows by whole steps
		b.draw_texture_rect(tex, Rect2(Vector2((40.0 - ts.x * sc) / 2.0, (42.0 - ts.y * sc) / 2.0).round(), (ts * sc).round()), false,
			Color.WHITE if known else Color(0, 0, 0, 0.75))
	if not known:
		b.draw_string(get_theme_default_font(), Vector2(40, 26), "???", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.6, 0.6, 0.6))



# icon + text pieces along a card's second line
# A card's name at (40, 16): too long for w, it shrinks to 9 px, then ends in "…" (never a letter cut in half).
func _draw_name(b: Control, text: String, w: float, fs := 12) -> void:
	var font := get_theme_default_font()
	var t := text
	while fs > 11 and font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w: # a little smaller first, then the "…"
		fs -= 1
	if font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w:
		while t.length() > 1 and font.get_string_size(t + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w:
			t = t.left(t.length() - 1)
		t += "…"
	b.draw_string(font, Vector2(40, 16), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)


# A card's money at the top right of its name line (icon + number, right-aligned, `right` px from the edge: room left for a mark
# there). Returns the width it takes from the edge, so the name stops before it (2026-12-20 사용자).
func _draw_price(b: Control, seg: Array, right := 6.0, mid := false) -> float: # mid: centred on the control's height
	var font := get_theme_default_font()
	var t: String = seg[1]
	var ic := _ui(seg[0])
	var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + (14.0 if ic else 0.0)
	var x: float = b.size.x - right - w
	var dy := b.size.y / 2.0 - 11.0 if mid else 0.0
	if ic:
		b.draw_texture(ic, Vector2(x, 5 + dy))
		x += 14.0
	b.draw_string(font, Vector2(x, 16 + dy), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, seg[2])
	return w + right


func _draw_segs(c: CanvasItem, at: Vector2, segs: Array, right := 0.0) -> void: # right > 0: the line stays left of it
	var font := get_theme_default_font()
	var fs := 11
	var gap := 9
	while right > 0.0 and gap > 4 and at.x + segs.reduce(func(w, sg): return w + (14 if _ui(sg[0]) else 0) + font.get_string_size(sg[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + gap, -gap) > right:
		gap = 4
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
			"fx_icon": {"visit": "member", "pub": "mug", "loot": "gold"}[kind]}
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
	_draw_segs(b, Vector2(40, 33), [["box", "%d" % n, Color.WHITE if n > 0 else EMPTY_COL]])


func _draw_card(b: Button, key: String) -> void:
	var p: Dictionary = S.PRODUCTS[key]
	var tex := _icon(key)
	_mark_item(b, tex, main.unlocked(key))
	if not main.unlocked(key): # not on sale yet: a dark silhouette
		_card_icon(b, tex, S.RARITY_COLORS[S.product_rarity(key)], false)
		return
	var ring := StyleBoxFlat.new()
	ring.bg_color = RARITY_FILL
	var none_left: bool = main.for_sale(key) <= 0
	var scarce: bool = none_left and not (main.kept(key) and main.have_unit(key) > 0) # still filling the warehouse: the rarity edge, not red
	ring.border_color = Color(0.9, 0.25, 0.2) if scarce else S.RARITY_COLORS[S.product_rarity(key)] # red: none left, nobody ordering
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
	var order_card: bool = b.get_parent() != palette_box # 식재료 list: never placed, no shape mark
	var cells := 0 if order_card else _shape_width(p["shape"])
	var room := _draw_price(b, ["cost", "%d" % S.gold_cost(key), GOLD_COL] if order_card else ["gold", "%d" % main.base_price(key), GOLD_COL], 6.0 if order_card else 9.0 + cells * 8)
	_draw_name(b, p["name"], b.size.x - 41 - room)
	var marks := _storage_marks(key)
	for mi in marks.size(): # the good's 용도 then 온도: small marks on the second line, under the name's start
		b.draw_texture_rect(marks[mi], Rect2(Vector2(40 + mi * 12, 23), Vector2(10, 10)), false)
	if not order_card:
		_draw_shape_mark(b, p["shape"])
	_draw_stats(b, Vector2(40 + 14 * marks.size(), 33), key, order_card)
	if not order_card and main.kept(key): # the warehouse's count of a good that is kept back
		_draw_segs(b, Vector2(78, 33), [["box", "%d/%d" % [int(main.backroom.get(key, 0)), S.KEEP], Color.WHITE]])
	if order_card: # 발주 keys: the shelf block's price tags after the price, the auto-order mark in the bottom-right corner
		return


func _shape_width(shape: Array) -> int: # in cells
	var w := 0
	for o in shape:
		w = maxi(w, o.x + 1)
	return w


# The little squares in a card's top-right corner: the cells the thing takes on its board.
func _draw_shape_mark(b: Control, shape: Array) -> void:
	var cells := _shape_width(shape)
	var p := 8 if shape.all(func(o): return o.y < 2) and cells < 3 else 6 # 3-row shapes: smaller squares to fit the card
	for o in shape:
		b.draw_rect(Rect2(Vector2(b.size.x - 7 - (cells - o.x) * p, 7 + o.y * p), Vector2(p - 1, p - 1)), CELL_MARK)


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
		var b := _card_button(palette_box, func(c): _draw_card(c, k), func(): palette_key = k; selected_block = -1; hold_r = _turn_from(k, 0, 0)) # same card as 발주
		b.set_meta("key", k)
		palette_rows[k] = b


# A sub-tab button over a list (진열 선반 1/2, 요리 요리/술): all the same shape.
func _sub_button(text: String) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.text = text
	b.custom_minimum_size = Vector2(TOUCH, TOUCH)
	return b


func _refresh_display() -> void:
	var ids: Array = main.slot_ids()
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
			var b := _sub_button("%s %d" % [{"shelf": "매대"}.get(kind, S.STORAGE_NAMES[kind]), int(id.right(1)) + 1])
			b.set_meta("slot", id)
			b.pressed.connect(func(): selected_slot = id; palette_key = ""; hover = {}; selected_block = -1)
			slot_bar.add_child(b)
	slot_bar.visible = true # always shown (12-21 사용자)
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

	style_label.visible = false
	var blocks: Array = main.displays[selected_slot]["blocks"]
	if selected_block >= blocks.size():
		selected_block = -1
	block_card["trash"].visible = selected_block >= 0 # nothing picked on its own: the trash shows only for a tapped block
	turn_btn.visible = palette_key != "" or (selected_block >= 0 and block_armed)
	block_card["ok"].visible = palette_key != "" or selected_block >= 0
	block_card["card"].visible = selected_block >= 0
	if selected_block >= 0:
		var b: Dictionary = blocks[selected_block]
		_pane_head(block_card, _icon(b["key"]), S.PRODUCTS[b["key"]]["name"], "", false, S.RARITY_COLORS[S.product_rarity(b["key"])])

		block_card["price"].text = "%dG" % main.block_price(b)
	grid_area.queue_redraw()


# ---------- 의뢰: client requests and the wanted board ----------

var jobs_seen := -1          # main.jobs_version the list was last built for
var offer_sel := -1          # offer shown in the side pane
var side := {}               # the side pane's live parts: id, info, fee, post, who, sup, n
func _bcell() -> float:
	return BCELL.x * 4.0 / S.BOARD_COLS # the 토벌 board's cells fill the same inside as the 4×4 boards


func _borigin() -> Vector2: # top-left of the cells
	return FRAME_IN


var map_offer_box: VBoxContainer # 의뢰 tab: the picked request's choices
var map_pick := "" # 의뢰 tab: what the right panel picks for offer_sel: "party" · "red" · "stamina" · "set", "" = the hunt list
var pick_cards: Array = [] # its cards, redrawn live (counts)
var map_offers_seen := ""


func _mon_tex(m: String) -> Texture2D:
	if S.TRADES.has(m): # a trade shows its region's trade parcel (2026-12-13 사용자)
		return _ui("trade_" + S.TRADES[m]["region"])
	var k := "mon:" + m
	if not icons.has(k):
		var face := "res://art/monsters/face_%s.png" % m # the face only, on posters; the whole body until it is drawn
		var path := face if ResourceLoader.exists(face) else "res://art/monsters/%s.png" % m
		icons[k] = load(path) if ResourceLoader.exists(path) else null
	return icons[k]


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


# The picked request's choices: supplies, post or turn down. A posted job shows the same card and
# every tap changes it at once (main.edit_job); it only has 내리기 at the bottom.
func _offer_side(parent: Control, o: Dictionary) -> void:
	var id: int = o["id"]
	var posted: bool = o.has("state")
	var box := _card(parent)
	box.get_parent().mouse_filter = Control.MOUSE_FILTER_PASS # a drag scrolls a card too long for its half
	box.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 2) # a hunt and a trade share this card: nothing may move between them
	var bare := StyleBoxEmpty.new() # no border of its own: the head sits where the other info panes' heads do
	bare.set_content_margin_all(1)
	box.get_parent().add_theme_stylebox_override("panel", bare)
	var region: String = main.job_region(o)
	var head := HBoxContainer.new() # the hunt's face in the basic icon cell, its name beside it, as the other info panes
	head.add_theme_constant_override("separation", 6)
	var face := _frame_cell(head, _mon_tex(o["monster"]), S.RARITY_COLORS[S.job_rarity(o["monster"])])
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
	var detail := Button.new() # [자세히]: the 전투 화면 in the right column while the party is out; again, back to the list
	detail.text = "자세히"
	detail.focus_mode = Control.FOCUS_NONE
	detail.custom_minimum_size = Vector2(52, TOUCH)
	detail.mouse_filter = Control.MOUSE_FILTER_PASS
	detail.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	detail.add_theme_font_size_override("font_size", 11)
	detail.pressed.connect(func():
		if battle_id == id:
			_close_battle()
		else:
			_open_battle(id)
		refresh())
	titled.add_child(detail)
	var rep := Button.new() # [보고서]: this request's runs; again, back to the list
	rep.text = "보고서"
	rep.focus_mode = Control.FOCUS_NONE
	rep.custom_minimum_size = Vector2(52, TOUCH)
	rep.mouse_filter = Control.MOUSE_FILTER_PASS
	rep.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rep.add_theme_font_size_override("font_size", 11)
	rep.pressed.connect(func():
		if report_id == id:
			_close_battle()
		else:
			_open_reports(id)
		refresh())
	titled.add_child(rep)
	named.add_child(titled)
	var stats := HBoxContainer.new() # the name's second line: the monster's 체력 · 공격력 (a trade: how many go)
	stats.add_theme_constant_override("separation", 14)
	named.add_child(stats)
	var pwr: Label = null
	if not trade: # a trade sends nobody: no 인원 chip
		var mst: Vector2i = S.monster_stats(o["monster"])
		var hp := str(mst.x)
		if main.is_gate(o["monster"]): # a 문지기 keeps its wounds: left/whole
			hp = "%d/%d" % [maxi(1, roundi(mst.x * main.gate_left(o["monster"]))), mst.x]
		_chip(stats, "hp", "체력", 40).text = hp
		_chip(stats, "atk", "공격력", 30).text = str(mst.y)
	head.add_child(named)
	box.add_child(head)
	var items := VBoxContainer.new() # the goods, in the basic icon cells: one row per kind, its name first (2026-12-14 사용자)
	items.add_theme_constant_override("separation", 4)
	var cells_of := func(title: String) -> HBoxContainer:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		var t := _dim(title)
		t.add_theme_font_size_override("font_size", 11)
		t.custom_minimum_size.x = 30
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(t)
		items.add_child(row)
		return row
	var rew: HBoxContainer = cells_of.call("보상") # a hunt's loot is a reward too: no buying (2026-12-14 사용자)
	var give := {} # a trade: good sent -> "have/need"
	var gets := {} # a trade: what comes back -> its number
	if trade:
		gets["gold"] = _cell_under(rew, _ui("gold"), Color(0.55, 0.42, 0.28), "받는 골드") # a trade pays gold
		gets["gold"].text = "%d" % S.trade_gold(o["monster"])
	var haul := {} # material -> the number under its cell
	var loot_keys: Array = [] if trade else S.MONSTERS[o["monster"]].get("loot", S.REGIONS[region]["loot"]).keys()
	for m in loot_keys: # the region basic material, then its own
		haul[m] = _cell_under(rew, _icon(m), S.RARITY_COLORS[S.mat_rarity(m)],"전리품: %s" % S.MATERIALS[m]["name"])
	var sp: Dictionary = o.get("special", {})
	for m in sp:
		_cell_under(rew, _icon(m), Color(1.0, 0.6, 0.3), "특별 보상: %s ×%d" % [S.MATERIALS[m]["name"], sp[m]]).text = "×%d" % sp[m]
	var bo: Array = [] if trade else S.box_odds(o["monster"])
	if not bo.is_empty() and bo[0] + bo[1] + bo[2] > 0.0: # the 장비 상자 a win may bring (bosses only): the likeliest one pictured, the three odds summed under it
		var best := 0
		for bi in 3:
			if bo[bi] > bo[best]:
				best = bi
		var odds := func(p: float) -> String: return "%d%%" % int(round(p * 100)) if p >= 0.01 else "%.1f%%" % (p * 100)
		var bc := _cell_under(rew, _ui("gbox_%d" % best), _box_edge("%s@%d" % [region, best]), "장비 상자\n동 %s · 은 %s · 금 %s" % [odds.call(bo[0]), odds.call(bo[1]), odds.call(bo[2])])
		bc.text = odds.call(bo[0] + bo[1] + bo[2])
	if trade: # what is sent, on its own row
		var send: HBoxContainer = cells_of.call("재료")
		for k in S.TRADES[o["monster"]]["give"]:
			give[k] = _need_chip(send, k, "보냄: %s" % _got_name(k))
	_part_line(box)
	box.add_child(items) # the cells: 전리품, or what a trade gets and sends
	if not trade:
		_part_line(box)
	var prow := HBoxContainer.new()
	prow.add_theme_constant_override("separation", 4)
	var plbl := _dim("파티")
	plbl.add_theme_font_size_override("font_size", 11)
	plbl.custom_minimum_size.x = 30
	plbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	prow.add_child(plbl)
	var p_ids: Array = main.job_party(o)
	var cap: int = S.party_cap(o)
	var zzs := []
	var rbs := [] # [member id, its rest gauge]
	var slots := [] # [member id, its slot button] of the filled slots
	for i in cap: # filled slots first, then the empty ones: no fixed 직업 per slot (2026-12-18 사용자: 3명)
		var scol := VBoxContainer.new()
		scol.add_theme_constant_override("separation", 0)
		var slot_btn := _cell_button(Color(0.55, 0.42, 0.28))
		slot_btn.toggle_mode = false
		slot_btn.custom_minimum_size = Vector2(TOUCH, TOUCH)
		slot_btn.mouse_filter = Control.MOUSE_FILTER_PASS
		if i < p_ids.size():
			var mid: int = p_ids[i]
			var m = main.merc_by_id(mid)
			_cell_style(slot_btn, S.RARITY_COLORS[0])
			slot_btn.icon = _portrait(m["sprite"]) if m != null else null
			var zz := TextureRect.new() # a member resting after a trip: 💤 on the face (can still be put in a party)
			zz.texture = _ui("emote_zzz")
			zz.mouse_filter = Control.MOUSE_FILTER_IGNORE
			zz.size = Vector2(14, 14)
			zz.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			zz.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			zz.position = Vector2(TOUCH - 16, 1)
			zz.visible = m != null and m["state"] in ["rest", "train"]
			slot_btn.add_child(zz)
			zzs.append([mid, zz])
			var rb := ProgressBar.new() # under the face: this member's rest left (blue, only while resting)
			rb.show_percentage = false
			rb.max_value = 1.0
			rb.step = 0.0
			rb.custom_minimum_size = Vector2(0, 5)
			_gauge_skin(rb, REST_COL)
			rb.modulate.a = 0.0
			rbs.append([mid, rb])
			slot_btn.tooltip_text = _merc_tip(m) if m != null else ""
			slot_btn.toggle_mode = true # a tap only picks (gold edge); the X right of the third slot takes the member out
			slots.append([mid, slot_btn])
			slot_btn.pressed.connect(func():
				party_sel = Vector2i(id, mid)
				map_pick = ""
				refresh())
		else:
			_cell_style(slot_btn, Color(1.0, 0.85, 0.3) if map_pick == "party" else Color(0.55, 0.42, 0.28))
			slot_btn.pressed.connect(func():
				party_sel = Vector2i(-1, -1)
				_open_pick("party"))
		scol.add_child(slot_btn)
		if i < p_ids.size():
			scol.add_child(_ignore(rbs.back()[1]))
		prow.add_child(scol)
	var xb := Button.new() # right of the third slot: takes the picked member out
	xb.focus_mode = Control.FOCUS_NONE
	xb.tooltip_text = "빼기"
	for st in ["normal", "hover", "pressed", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.85, 0.22, 0.18) if st == "normal" else (Color(0.95, 0.32, 0.26) if st == "hover" else Color(0.65, 0.16, 0.13))
		sb.border_color = Color(0.35, 0.08, 0.06)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(int(TOUCH / 2))
		xb.add_theme_stylebox_override(st, sb)
	xb.draw.connect(func():
		var c := xb.size / 2.0
		for dv in [Vector2(5, 5), Vector2(5, -5)]:
			xb.draw_line(c - dv, c + dv, Color.WHITE, 3.0, true))
	xb.custom_minimum_size = Vector2(TOUCH, TOUCH)
	xb.mouse_filter = Control.MOUSE_FILTER_PASS
	xb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	xb.visible = false
	xb.pressed.connect(func():
		main.unassign_party(id, party_sel.y)
		party_sel = Vector2i(-1, -1)
		map_pick = ""
		refresh())
	prow.add_child(xb)
	prow.visible = not trade # a trade has no party row (its slots are 0, only the X is built)
	box.add_child(prow)
	var fill := Control.new() # info on top, the touch rows at the bottom
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(fill)
	var cnt := Label.new() # "(1/20) (1회 성공)": runs done and won since it was turned on
	cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cnt.add_theme_font_size_override("font_size", 11)
	cnt.add_theme_color_override("font_color", Color(0.85, 0.8, 0.6))
	box.add_child(cnt)
	var go := _auto_toggle(box, "자동 교역" if trade else "자동 출동", func(v): # the party leaves and repeats by itself
		main.set_go(id, v)
		refresh())
	go.custom_minimum_size.y = TOUCH
	go.mouse_filter = Control.MOUSE_FILTER_PASS
	side = {"id": id, "o": o, "pwr": pwr, "cnt": cnt, "detail": detail, "zzs": zzs, "rbs": rbs, "slots": slots, "xb": xb, "go": go, "haul": haul, "give": give, "gets": gets}


# A 36 px pick cell of the hunt card (party, potions): a dark square, gold edge while picked.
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


# A party member's hover (see below).
func _merc_tip(m) -> String: # a party member: drawn by _tip_open as the card is (name, Lv, 직업 · icons · 스킬 · 장비)
	return "@merc:%d" % int(m["id"])


func _refresh_jobs() -> void:
	if main.jobs_version != jobs_seen:
		_rebuild_jobs()
	_refresh_map_offers()
	_refresh_trips()
	if not side.is_empty():
		var id: int = side["id"]
		var live_o = main.find_request(id)
		var o: Dictionary = live_o if live_o != null else side["o"]
		var going_on: bool = o.get("go", false)
		side["go"].disabled = not main.can_go(o)
		side["go"].set_pressed_no_signal(going_on and not side["go"].disabled)
		var preview := o.duplicate()
		preview.erase("state") # the next trip's party, not the crew out now
		var ms: Array = main.dressed_party(preview)
		var sel_on := false
		for sp in side["slots"]:
			var is_sel: bool = party_sel.x == id and party_sel.y == sp[0]
			sp[1].set_pressed_no_signal(is_sel) # a tap on the picked slot does not un-pick it
			sel_on = sel_on or is_sel
		side["xb"].visible = sel_on
		for rp in side["rbs"]:
			var rm = main.merc_by_id(rp[0])
			var resting: bool = rm != null and rm["state"] == "rest"
			rp[1].modulate.a = 1.0 if resting else 0.0
			if resting:
				rp[1].value = 1.0 - float(rm["rest_t"]) / S.REST_TIME
		for zp in side["zzs"]:
			var zm = main.merc_by_id(zp[0])
			zp[1].visible = zm != null and zm["state"] in ["rest", "train"]
		var fee_v: int = main.dispatch_fee(o)
		side["go"].set_meta("fee", fee_v if main.can_go(o) else 0) # shown in the button's own words
		side["go"].queue_redraw()
		var gn: int = int(o.get("go_n", 0))
		side["cnt"].text = "(%d/%d) (%d회 성공)" % [gn, S.GO_MAX, int(o.get("go_won", 0))] if going_on or gn > 0 else ""
		side["detail"].visible = o.get("state", "") == "taken" and not S.is_trade(o)
		if battle_id != -1 and battle_view.ended: # the run is over: back to the list; the next one does not open by itself
			_close_battle()
		if S.is_trade(o):
			for k in side["give"]:
				_set_need(side["give"][k], main.have_unit(k), int(S.TRADES[o["monster"]]["give"][k]))
			return
		var haul: Dictionary = main.loot_mat_range(preview)
		for m in side["haul"]:
			var span: Vector2i = haul[m]
			side["haul"][m].text = "%d" % span.x if span.x == span.y else "%d~%d" % [span.x, span.y]



# ---------- 장비: the chest and the 대장간 진열 (2026-12-18 사용자: 만든 장비는 입히거나 진열해 판다) ----------

var gear_pane := {}
var gear_view := "bag"  # "box" = 상자, "bag" = 보관함, "shop" = 진열
var box_got := ""       # the piece the last [열기] gave: shown where the box was
var box_anim := {}      # the opening scene while it runs (fx_box_open), {} = none
var box_bits := []      # its sparkles, which may outlive it
var gear_pick := ""     # a "key@q" of the open list
var gear_seen := ""
var gear_rows := {}


func _gear_tab() -> Control:
	var box := VBoxContainer.new()
	box.name = "장비"
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL # a child of the 길드원 tab now
	var inv := _std_tab(box)
	gear_pane = inv
	for c in [["merc", "길드원"], ["hire", "고용"], ["gear", "장비"]]: # the 길드원 chips again, 장비 lit
		var pb := _sub_button(c[1])
		var page: String = c[0]
		pb.set_meta("page", page)
		pb.pressed.connect(func():
			merc_page = page
			merc_gear = ""
			refresh())
		inv["bar"].add_child(pb)
	var cut := VSeparator.new()
	cut.modulate = Color(1, 1, 1, 0.4)
	inv["bar"].add_child(cut)
	for c in [["box", "상자"], ["bag", "보관함"], ["shop", "진열"]]:
		var gb := _sub_button(c[1])
		var view: String = c[0]
		gb.set_meta("view", view)
		gb.pressed.connect(func():
			box_anim = {}
			gear_view = view
			gear_pick = ""
			box_got = ""
			refresh())
		inv["bar"].add_child(gb)
	var body: VBoxContainer = inv["body"]
	var bview := Control.new() # the big box, then the piece it gave (the 연출 draws on it while it opens)
	bview.custom_minimum_size = Vector2(0, 104)
	bview.draw.connect(func(): _draw_box_view(bview))
	body.add_child(bview)
	inv["boxview"] = bview
	var stars := Control.new()
	stars.custom_minimum_size = Vector2(0, 14)
	stars.draw.connect(func(): _draw_stars(stars, Vector2(2, 2), gear_pick, 10.0, 150.0))
	body.add_child(stars)
	inv["stars"] = stars
	inv["fx"] = _chip(body, "hp")
	inv["fx2"] = _chip(body, "atk")
	inv["open"] = _foot_button(inv["foot"], "열기")
	inv["open"].pressed.connect(func():
		if not box_anim.is_empty(): # pressed again mid-scene: jump to the result (this click opens nothing)
			_box_finish()
			return
		if gear_view == "box" and gear_pick != "":
			var got: String = main.open_box(gear_pick)
			if got != "":
				box_got = got
				fx_box_open(inv["boxview"], gear_pick, got)
		if box_anim.is_empty():
			refresh())
	inv["move"] = _foot_button(inv["foot"], "")
	inv["move"].pressed.connect(func():
		if gear_pick != "":
			main.shelve_gear(gear_pick, gear_view == "bag")
		refresh())
	return box


func _box_tex(k: String) -> Texture2D: # "region@0 동 · 1 은 · 2 금"
	return _ui("gbox_%d" % int(k.get_slice("@", 1)))


func _box_edge(k: String) -> Color: # the region's grade colour
	return GEAR_GRADE_COL[clampi(S.FORGE_REGION_ORDER.find(k.get_slice("@", 0)), 0, 4)]


func _draw_box_card(b: Button, k: String) -> void:
	_card_icon(b, _box_tex(k), _box_edge(k))
	b.draw_string(get_theme_default_font(), Vector2(40, 16), S.REGIONS[k.get_slice("@", 0)]["name"], HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 44, 12, Color.WHITE)
	_draw_segs(b, Vector2(40, 33), [["box", "×%d" % int(main.boxes.get(k, 0)), Color.WHITE]], b.size.x - 4)


# The left picture of 상자: the picked box big, or (after [열기]) the piece it gave with its 단계 and numbers.
func _draw_box_view(c: Control) -> void:
	if not box_anim.is_empty():
		_box_scene_draw(c)
		return
	if box_got != "":
		var st: Dictionary = S.gear_stats(box_got)
		var tex := _icon(S.gear_base(box_got))
		c.draw_style_box(_edge_box(_gear_edge(box_got)), Rect2(2, 2, 72, 72))
		if tex:
			var ts := tex.get_size()
			var sc := maxi(1, floori(60.0 / maxf(ts.x, ts.y)))
			c.draw_texture_rect(tex, Rect2((Vector2(38, 38) - ts * sc / 2.0).round(), ts * sc), false)
		_draw_stars(c, Vector2(82, 6), box_got, 10.0)
		_draw_segs(c, Vector2(82, 26), _gear_segs(st))
		_box_bits_draw(c)
		return
	var bt := _box_tex(gear_pick) if gear_pick != "" else null
	if bt:
		var bs := bt.get_size()
		var bsc := maxi(1, floori(minf(c.size.x / bs.x, c.size.y / bs.y)))
		c.draw_texture_rect(bt, Rect2(((c.size - bs * bsc) / 2.0).round(), bs * bsc), false)


func _draw_gear_card(b: Button, k: String) -> void:
	var st: Dictionary = S.gear_stats(k)
	_gear_card_icon(b, k)
	b.draw_string(get_theme_default_font(), Vector2(40, 16), st["name"], HORIZONTAL_ALIGNMENT_LEFT, b.size.x - (58 if S.gear_role(k) < 0 else 72), 12, Color.WHITE)
	_draw_role(b, Vector2(b.size.x - 30, 4), S.gear_role(k))
	var n: int = int((main.gear_bag if gear_view == "bag" else main.gear_shop).get(k, 0))
	_draw_segs(b, Vector2(40, 33), _gear_segs(st) + [["box", "×%d" % n, Color.WHITE]], b.size.x - 4)


func _refresh_gear() -> void:
	var p := gear_pane
	if not box_anim.is_empty() and gear_view == "box":
		return # the box is still opening: the list and the title wait so they do not give the result away
	for gb in p["bar"].get_children():
		if gb is Button:
			gb.set_pressed_no_signal(gb.get_meta("view", "") == gear_view if gb.has_meta("view") else gb.get_meta("page", "") == "gear")
	var src: Dictionary = main.boxes if gear_view == "box" else main.gear_bag if gear_view == "bag" else main.gear_shop
	var keys: Array = src.keys()
	if gear_view == "box": # the better box first: tier, then the further region
		keys.sort_custom(func(a, b):
			var ta: int = int(a.get_slice("@", 1))
			var tb: int = int(b.get_slice("@", 1))
			if ta != tb:
				return ta > tb
			return S.FORGE_REGION_ORDER.find(a.get_slice("@", 0)) > S.FORGE_REGION_ORDER.find(b.get_slice("@", 0)))
	else:
		keys.sort_custom(func(a, b): # best first: the same piece with the higher 등급 and 별 on top
			var sa: int = S.gear_score(S.gear_stats(a))
			var sb: int = S.gear_score(S.gear_stats(b))
			return sa > sb if sa != sb else a < b)
	var sig := "%s|%s" % [gear_view, str(src)]
	if sig != gear_seen:
		gear_seen = sig
		for ch in p["grid"].get_children():
			ch.queue_free()
		gear_rows.clear()
		for key in keys:
			var k: String = key
			gear_rows[k] = _card_button(p["grid"], (func(b, boxed): _draw_box_card(b, k) if boxed else _draw_gear_card(b, k)).bind(gear_view == "box"), func():
				box_anim = {}
				gear_pick = k
				box_got = ""
				refresh())
	if not gear_rows.has(gear_pick):
		gear_pick = keys[0] if not keys.is_empty() else ""
	for k in gear_rows:
		gear_rows[k].set_pressed_no_signal(k == gear_pick)
	var info_v: Control = p["body"].get_parent()
	var boxes_on: bool = gear_view == "box"
	info_v.visible = gear_pick != "" or (boxes_on and box_got != "")
	p["boxview"].visible = boxes_on
	p["boxview"].queue_redraw()
	p["open"].visible = boxes_on # set once per refresh: hide-then-show cancels a press
	p["open"].disabled = gear_pick == ""
	p["move"].visible = not boxes_on
	p["stars"].visible = not boxes_on
	p["fx"].get_parent().visible = false
	p["fx2"].get_parent().visible = false
	p["price"].get_parent().visible = not boxes_on
	if boxes_on:
		if gear_pick != "":
			_pane_head(p, _box_tex(gear_pick), S.REGIONS[gear_pick.get_slice("@", 0)]["name"], "", false, _box_edge(gear_pick))
		return
	if gear_pick == "":
		return
	var st: Dictionary = S.gear_stats(gear_pick)
	_pane_head(p, _icon(S.gear_base(gear_pick)), st["name"], "", false, _gear_edge(gear_pick))
	p["price"].text = "%dG" % st["price"]
	p["stars"].queue_redraw()
	var gs: Array = _gear_segs(st) # every number above 0: 체력 first, then 공격
	for fi in 2:
		var fl: Label = p["fx"] if fi == 0 else p["fx2"]
		fl.get_parent().visible = fi < gs.size()
		if fi < gs.size():
			fl.get_parent().get_child(0).texture = _ui(gs[fi][0])
			fl.text = gs[fi][1]
	var mv: Button = p["move"]
	mv.text = "진열" if gear_view == "bag" else "내리기"
	mv.tooltip_text = "진열" if gear_view == "bag" else "보관함"


# ---------- 용병: the guild's mercenary roster ----------

var merc_box: VBoxContainer
var merc_seen := ""          # merc ids the list was built for
var merc_rows := {}          # merc id -> inventory slot
var merc_sel := -1           # member shown on the right
var merc_page := "merc"      # "merc" = 길드원 (members), "hire" = 고용 (applicants), "gear" = 장비 (the 보관함·진열 lists)
var fire_armed := -1         # member whose [내보내기] was pressed once
var merc_app := ""           # a 지원자's name picked instead (hire it with the foot button)
var merc_gear := ""          # a gear slot of that member is tapped: the right list shows the chest's pieces for it ("weapon" · "head" · "body")
var merc_pane := {}          # the inventory split's parts
const MERC_STATES := {"idle": "대기", "visit": "방문 중", "job": "의뢰 중", "rest": "휴식", "train": "휴식"} # training shows as resting (12-21)


func _merc_tab() -> Control:
	merc_box = VBoxContainer.new()
	merc_box.name = "길드원" # 길드원 + the 창고's 재료·트로피 (2026-12-15 사용자)
	var inv := _std_tab(merc_box) # the 진열 frame: info card left, card bag right with its groups on top
	merc_pane = inv
	for c in [["merc", "길드원"], ["hire", "고용"], ["gear", "장비"]] + ([["trophy", "트로피"]] if main.ACHIEVEMENTS_ON else []):
		var mb := _sub_button(c[1])
		var kind: String = c[0]
		mb.set_meta("kind", kind)
		mb.pressed.connect(func():
			merc_gear = ""
			if kind == "gear":
				merc_page = "gear"
				refresh()
			else:
				merc_page = "hire" if kind == "hire" else "merc"
				_store_go("길드원", "merc" if kind == "hire" else kind))
		inv["bar"].add_child(mb)
	var gap := Control.new() # the chips sit at the bar's right end
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inv["bar"].add_child(gap)
	inv["count"] = _chip(inv["bar"], "member", "길드원")
	inv["count"].get_parent().size_flags_vertical = Control.SIZE_SHRINK_CENTER
	inv["price"].get_parent().visible = false
	var badge := Label.new() # "Lv.N" right after the name, plain letters (2026-12-20 사용자)
	badge.add_theme_font_size_override("font_size", 11)
	badge.add_theme_color_override("font_color", Color(0.85, 0.8, 0.6))
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	inv["badge"] = badge
	inv["title"].add_child(inv["badge"])
	var state := Label.new() # never shown: the card on the right carries the state
	state.visible = false
	inv["sub"].add_child(state)
	inv["state"] = state
	var sbody := VBoxContainer.new() # 체력·공격력·마력 and the 스킬: a member's and an applicant's alike
	sbody.add_theme_constant_override("separation", 3)
	inv["body"].add_child(sbody)
	inv["sbody"] = sbody
	var mbody := VBoxContainer.new() # a member's numbers (명단, and the fallen who left a record)
	mbody.add_theme_constant_override("separation", 3)
	inv["body"].add_child(mbody)
	inv["mbody"] = mbody
	inv["stat"] = {}
	var srow := HBoxContainer.new() # 체력·공격력 on one line, icon and number only (12-15 사용자); green when gear changed it
	srow.add_theme_constant_override("separation", 12)
	sbody.add_child(srow)
	for sd in STAT_LINES:
		inv["stat"][sd[0]] = _chip(srow, sd[0], sd[1])
	var xbar := Control.new() # experience under the name: a green-gold bar, "2/4" (or MAX) inside
	xbar.custom_minimum_size = Vector2(0, 14)
	xbar.mouse_filter = Control.MOUSE_FILTER_PASS
	xbar.tooltip_text = "경험치"
	xbar.set_meta("v", 0.0)
	xbar.set_meta("t", "")
	xbar.draw.connect(func():
		var w := xbar.size.x
		xbar.draw_rect(Rect2(0, 0, w, 14), Color(0, 0, 0, 0.5))
		xbar.draw_rect(Rect2(1, 1, (w - 2) * float(xbar.get_meta("v")), 12), Color(0.62, 0.85, 0.3))
		var font := get_theme_default_font()
		var t: String = xbar.get_meta("t")
		var tw := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		xbar.draw_string_outline(font, Vector2((w - tw) / 2.0, 11), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 4, Color(0, 0, 0, 1.0))
		xbar.draw_string(font, Vector2((w - tw) / 2.0, 11), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE))
	inv["sub"].add_child(xbar)
	inv["xbar"] = xbar
	inv["skill"] = _chip(sbody, "atk", "스킬") # the 스킬's name, with the icon of the stat it follows
	inv["trust"] = _chip(mbody, "trust", "신뢰")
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
		gs.custom_minimum_size = Vector2(TOUCH, TOUCH)
		gs.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		gs.mouse_filter = Control.MOUSE_FILTER_PASS
		gs.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var gpart: String = part
		gs.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				_gear_slot_tap(gpart))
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
		var gg := _pic(null) # the 보석 it has set, small in the corner
		gg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		gg.custom_minimum_size = Vector2(12, 12)
		gg.size_flags_horizontal = Control.SIZE_SHRINK_END
		gg.size_flags_vertical = Control.SIZE_SHRINK_END
		gg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gs.add_child(gg)
		var gstars := Control.new() # a worn piece's 별
		gstars.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gstars.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		gstars.draw.connect(func(): _draw_stars(gstars, Vector2(3, TOUCH - 11), str(gstars.get_meta("key", "")), 6.0, 30.0))
		gs.add_child(gstars)
		var gv := VBoxContainer.new()
		gv.add_theme_constant_override("separation", 0)
		var gu := Label.new()
		gu.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		gu.add_theme_font_size_override("font_size", 11)
		gv.add_child(gs)
		gv.add_child(gu)
		kit.add_child(gv)
		inv["gear"][part] = {"slot": gs, "gem": gg, "stars": gstars, "pic": gp, "uses": gu, "empty": gs.get_theme_stylebox("panel")}
	gbox.add_child(kit)
	_part_line(mbody)
	var abody := VBoxContainer.new() # 고용비 (지원자) and 일급 (길드원)
	abody.add_theme_constant_override("separation", 3)
	inv["body"].add_child(abody)
	inv["abody"] = abody
	inv["hire_c"] = _chip(abody, "gold", "고용비 (한 번)")
	inv["wage_c"] = _chip(abody, "gold", "일급")
	inv["hire"] = _foot_button(inv["foot"], "고용")
	inv["hire"].pressed.connect(func():
		if merc_app != "" and main.hire_merc(merc_app):
			merc_app = ""
			merc_sel = main.mercs[-1]["id"] # the new member
		refresh())
	inv["fire"] = _foot_button(inv["foot"], "내보내기")
	inv["fire"].pressed.connect(func():
		if merc_app != "":
			return
		if fire_armed != merc_sel: # the first press arms it, a second within 3 seconds sends them away for good
			fire_armed = merc_sel
			get_tree().create_timer(3.0).timeout.connect(_disarm_fire)
		elif main.dismiss_merc(merc_sel):
			fire_armed = -1
			merc_seen = ""
		refresh())
	inv["reroll"] = _foot_button(inv["foot"], "") # new applicants for a fee
	_button_face(inv["reroll"], "gold", "새로 뽑기 %d" % S.REROLL_FEE)
	inv["reroll"].pressed.connect(func():
		merc_app = "" # the ones on the list are gone after it
		main.reroll_applicants()
		merc_seen = ""
		refresh())
	return merc_box


# A card for each list: face in a tier frame (silhouette while unknown), name, and a second line.
func _draw_person_card(b: Button, tex: Texture2D, lv: int, known: bool, title: String, segs: Array, faded := false, mark: Array = [], auto := false, small := 11) -> void: # auto: the 자동 mark at the bottom right (out on a request). mark: [word, colour] right of the name, ["", _] = the ✓. small: Lv and mark size
	var ring := StyleBoxFlat.new()
	ring.bg_color = RARITY_FILL
	ring.border_color = S.RARITY_COLORS[0]
	ring.set_border_width_all(2)
	ring.set_corner_radius_all(3)
	b.draw_style_box(ring, Rect2(3, 3, 34, b.size.y - 6))
	if tex:
		var ts: Vector2 = tex.get_size()
		var sc := maxi(1, floori(30.0 / maxf(ts.x, ts.y)))
		var tint := Color(0, 0, 0, 0.85) if not known else (Color(0.55, 0.55, 0.6, 0.7) if faded else Color.WHITE)
		b.draw_texture_rect(tex, Rect2(Vector2((40.0 - ts.x * sc) / 2.0, (42.0 - ts.y * sc) / 2.0).round(), ts * sc), false, tint)
	var font := get_theme_default_font()
	var mw := 0.0
	if not mark.is_empty():
		if mark[0] == "":
			mw = 14.0
			b.draw_texture(_ui("ok"), Vector2(b.size.x - 6 - mw, 6))
		else:
			mw = font.get_string_size(mark[0], HORIZONTAL_ALIGNMENT_LEFT, -1, small).x
			b.draw_string(font, Vector2(b.size.x - 6 - mw, 15), mark[0], HORIZONTAL_ALIGNMENT_LEFT, -1, small, mark[1])
			if mark.size() > 2 and _ui(mark[2]): # an icon before the word (the 고용비's coin)
				b.draw_texture(_ui(mark[2]), Vector2(b.size.x - 6 - mw - 14, 4))
				mw += 14.0
	var tmax: float = b.size.x - (64 if mark.is_empty() else 48 + mw)
	b.draw_string(font, Vector2(40, 16), title, HORIZONTAL_ALIGNMENT_LEFT, tmax, 12, Color(0.75, 0.75, 0.75) if faded else Color.WHITE)
	if known: # the level right after the name
		var tw := minf(font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x, tmax)
		b.draw_string(font, Vector2(40 + tw + 4, 16), "Lv.%d" % lv, HORIZONTAL_ALIGNMENT_LEFT, -1, small, Color(0.85, 0.8, 0.6))
	_draw_segs(b, Vector2(40, 33), segs, b.size.x - (24 if auto else 4))
	var am := _ui("auto") if auto else null
	if am:
		b.draw_texture(am, Vector2(b.size.x - am.get_width() - 4, b.size.y - am.get_height() - 3))


# 체력 · 공격력 · 마력 of a person, as card segs.
func _merc_segs(eff: Vector2i, mag: int) -> Array:
	return [["hp", "%d" % eff.x, Color(0.6, 0.95, 0.6)], ["atk", "%d" % eff.y, Color(1.0, 0.72, 0.45)], ["mag", "%d" % mag, Color(0.55, 0.75, 1.0)]]


func _merc_state(m: Dictionary) -> Array: # [text, colour, short mark for the slot ("" = none)]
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
	var gear_off: bool = main.lv("workshop") <= 0 and main.gear_bag.is_empty() and main.gear_shop.is_empty() and main.box_count() == 0 # the 장비 chip hides as the old tab did
	if gear_off and merc_page == "gear":
		merc_page = "merc"
	var hire_page: bool = merc_page == "hire"
	for mb in p["bar"].get_children():
		if mb is Button:
			mb.set_pressed_no_signal(mb.get_meta("kind", "") == merc_page)
			if mb.get_meta("kind", "") == "gear":
				mb.visible = not gear_off
	gear_pane["root"].get_parent().visible = merc_page == "gear" and not store_on["길드원"]
	if merc_page == "gear":
		p["root"].visible = false
	elif not store_on["길드원"]:
		p["root"].visible = true
	for pb in gear_pane["bar"].get_children():
		if pb is Button and pb.has_meta("page"):
			pb.visible = true
	p["count"].text = "%d" % main.mercs.size()
	# rebuild the cards when the list changes
	var cur = main.merc_by_id(merc_sel)
	if merc_gear != "" and cur == null:
		merc_gear = "" # gone: nothing to dress (out or resting can be dressed: it counts from the next trip)
	var key: String = ",".join(main.mercs.map(func(m): return "%d:%d:%s:%s:%s" % [m["id"], m["lv"], str(m.get("revealed", true)), str(S.merc_eff(m)), m["state"] == "job"])) + "|" + merc_page + "|A" + ",".join(main.applicants.map(func(a): return "%s:%s:%d:%d" % [a["name"], a["skill"], a["hp"], a["wage"]])) + "|" + str(main.wallet >= S.REROLL_FEE)
	if merc_gear != "":
		key += "|%s|%d|%s|%s" % [merc_gear, merc_sel, str(main.gear_bag), S.worn(cur, merc_gear)]
	if key != merc_seen:
		merc_seen = key
		for ch in grid.get_children():
			ch.queue_free()
		merc_rows.clear()
		if merc_gear != "":
			_build_gear_cards(grid, cur)
		for m in main.mercs if merc_gear == "" and not hire_page else []:
			var mid: int = m["id"]
			var mm: Dictionary = m
			merc_rows["m%d" % mid] = _card_button(grid, func(b):
				_draw_person_card(b, _portrait(mm["sprite"]), mm["lv"], mm.get("revealed", true),
					main.merc_label(mm) if mm.get("revealed", true) else "???", _merc_segs(S.merc_eff(mm), S.merc_mag(mm)), false, [], mm["state"] == "job"), func():
				merc_sel = mid
				merc_app = "")
		for a in main.applicants if merc_gear == "" and hire_page else []: # the applicants on [고용]
			var an: String = a["name"]
			var ad: Dictionary = a
			merc_rows["a:" + an] = _card_button(grid, func(b):
				_draw_person_card(b, _portrait(str(ad["sprite"])), ad["lv"], true, an, _merc_segs(Vector2i(ad["hp"], ad["atk"]), int(ad["mag"])), true,
					["%dG" % S.hire_cost(ad), GOLD_COL if main.wallet >= S.hire_cost(ad) else Color(1.0, 0.5, 0.45), "gold"]), func():
				merc_app = an)
	# the pick: kept if still there, else the first card
	var sel := ("a:" + merc_app) if hire_page else "m%d" % merc_sel
	if merc_gear == "" and not merc_rows.has(sel):
		sel = merc_rows.keys()[0] if not merc_rows.is_empty() else ""
		if sel.begins_with("a:"):
			merc_app = sel.substr(2)
		elif sel != "":
			merc_sel = int(sel.substr(1))
		elif hire_page:
			merc_app = ""
	for id in merc_rows:
		merc_rows[id].set_pressed_no_signal(id == sel)
		merc_rows[id].queue_redraw()
	var info_v: Control = p["body"].get_parent()
	for ch in info_v.get_children(): # an empty list leaves the card blank, but its foot ([새로 뽑기]) stays
		ch.visible = sel != "" or ch == p["foot"] or ch.is_ancestor_of(p["foot"]) or (ch.size_flags_vertical & Control.SIZE_EXPAND) != 0
	var is_app: bool = sel.begins_with("a:")
	p["hire"].visible = is_app # set once per refresh: hide-then-show cancels a press
	p["fire"].visible = not is_app and sel != "" and merc_gear == ""
	p["abody"].visible = sel != ""
	p["sbody"].visible = sel != ""
	p["reroll"].visible = hire_page
	p["reroll"].disabled = main.wallet < S.REROLL_FEE
	p["reroll"].set_meta("label", "새로 뽑기 %d" % S.REROLL_FEE)
	p["fire"].text = "정말? 한 번 더" if fire_armed == merc_sel else "내보내기"
	if sel == "":
		return
	if is_app:
		var a: Dictionary = main.applicants.filter(func(x): return x["name"] == merc_app)[0]
		var hc: int = S.hire_cost(a)
		_pane_head(p, _portrait(str(a["sprite"])), merc_app, "", false, S.RARITY_COLORS[0])
		_set_badge(p["badge"], a["lv"])
		_show_role(S.role_of(str(a["sprite"])))
		_show_stats(int(a["hp"]), int(a["hp"]), int(a["atk"]), int(a["atk"]), int(a["mag"]), int(a["mag"]), str(a.get("skill", "")))
		p["mbody"].visible = false
		p["gbox"].visible = false
		p["xbar"].visible = false
		p["hire_c"].get_parent().visible = true
		p["hire_c"].text = "고용 %dG" % hc
		p["wage_c"].text = "일급 %dG" % S.merc_wage(a)
		p["hire"].disabled = main.wallet < hc
		return
	p["hire_c"].get_parent().visible = false
	p["xbar"].visible = false # _fill_merc shows it for a member
	var m: Dictionary = main.mercs.filter(func(x): return x["id"] == merc_sel)[0]
	_fill_merc(m, m.get("revealed", true))
	p["gbox"].visible = true
	p["wage_c"].text = "일급 %dG" % S.merc_wage(m)
	p["fire"].disabled = m["state"] == "job"
	var st := _merc_state(m)
	p["state"].text = st[0]
	p["state"].add_theme_color_override("font_color", st[1])


# A gear slot tapped: its list opens on the right; tapped again, a worn piece comes off (back to the chest), an empty slot just closes.
func _gear_slot_tap(part: String) -> void:
	var m = main.merc_by_id(merc_sel)
	if m == null:
		return
	if merc_gear == part:
		if S.worn(m, part) != "":
			main.equip(merc_sel, part, "")
		merc_gear = ""
	else:
		merc_gear = part
	merc_seen = ""
	refresh()


# The chest's pieces for the open slot, best first; a weapon only for this member's own 직업.
func _build_gear_cards(grid: GridContainer, m: Dictionary) -> void:
	var role: int = S.role_of(str(m["sprite"]))
	var keys: Array = main.gear_bag.keys().filter(func(k):
		return S.PRODUCTS.get(S.gear_base(k), {}).get("gear", "") == merc_gear and (merc_gear != "weapon" or S.gear_role(k) < 0 or S.gear_role(k) == role))
	keys.sort_custom(func(a, b): return S.gear_score(S.gear_stats(a)) > S.gear_score(S.gear_stats(b)))
	for key in keys:
		var k: String = key
		_card_button(grid, func(cb):
			var st: Dictionary = S.gear_stats(k)
			_gear_card_icon(cb, k)
			cb.draw_string(get_theme_default_font(), Vector2(40, 16), st["name"], HORIZONTAL_ALIGNMENT_LEFT, cb.size.x - 44, 12, Color.WHITE)
			_draw_segs(cb, Vector2(40, 33), _gear_segs(st) + [["box", "×%d" % int(main.gear_bag.get(k, 0)), Color.WHITE]], cb.size.x - 4), func():
			if main.equip(merc_sel, merc_gear, k):
				merc_gear = ""
				merc_seen = ""
				refresh())


# The 직업 mark right of the name, for a member and for an applicant alike (role -1 = hidden).
func _disarm_fire() -> void:
	fire_armed = -1
	if is_instance_valid(merc_pane.get("fire")):
		merc_pane["fire"].text = "내보내기"


func _show_role(role: int) -> void:
	var p := merc_pane
	if not p.has("role"): # the 직업 mark, right of the name
		var rc := Control.new()
		rc.custom_minimum_size = Vector2(12, 12)
		rc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rc.mouse_filter = Control.MOUSE_FILTER_PASS
		rc.draw.connect(func(): _draw_role(rc, Vector2.ZERO, int(rc.get_meta("role", -1))))
		p["title"].add_child(rc)
		p["title"].move_child(rc, p["name"].get_index() + 1)
		p["role"] = rc
	p["role"].visible = role >= 0
	p["role"].set_meta("role", role)
	p["role"].tooltip_text = S.ROLES[role] if role >= 0 else ""
	p["role"].queue_redraw()


# 체력 · 공격력 · 마력 (green when gear changed it: the second number is the bare one) and the 스킬's name.
func _show_stats(hp: int, hp0: int, atk: int, atk0: int, mag: int, mag0: int, skill: String, who := {}) -> void:
	var p := merc_pane
	var vals := {"hp": [hp, hp0], "atk": [atk, atk0], "mag": [mag, mag0]}
	for sk in vals:
		var a: Array = vals[sk]
		var v: Label = p["stat"][sk]
		v.text = "%d" % a[0]
		if a[0] != a[1]:
			v.add_theme_color_override("font_color", Color(0.5, 0.9, 0.5))
		else:
			v.remove_theme_color_override("font_color")
	var sd: Dictionary = S.SKILLS.get(skill, {})
	p["skill"].get_parent().visible = not sd.is_empty()
	if not sd.is_empty():
		var role_i: int = int(sd["role"])
		var sk_tex := _ui("skill_" + skill) # art/ui/skill_<key>.png; until it is drawn, the 직업's icon
		p["skill"].get_parent().get_child(0).texture = sk_tex if sk_tex else _ui(S.ROLE_ICONS[role_i])
		p["skill"].text = str(sd["name"])
		var tip_lines := [str(sd["name"])] # hover: its name, what it adds, how often
		if not who.is_empty():
			tip_lines.append("피해 %d" % S.skill_dmg(who))
		tip_lines.append("%d번째 공격마다" % S.SKILL_EVERY)
		p["skill"].get_parent().set_meta("tip", "\n".join(tip_lines))
		p["skill"].get_parent().tooltip_text = ""


func _fill_merc(m: Dictionary, known: bool) -> void:
	var p := merc_pane
	_pane_head(p, _portrait(m["sprite"]), main.merc_label(m), "", not known, S.RARITY_COLORS[0])
	_set_badge(p["badge"], m["lv"])
	_show_role(S.role_of(str(m["sprite"])) if known else -1)
	p["mbody"].visible = true
	var eff: Vector2i = S.merc_eff(m) # with the gear on
	_show_stats(eff.x, int(m["hp"]), eff.y, int(m["atk"]), S.merc_mag(m), int(m.get("mag", 0)), str(m.get("skill", "")), m)
	var top: bool = m["lv"] >= S.MERC_LV_MAX
	var need: int = S.merc_exp_need(m["lv"])
	p["xbar"].visible = true
	p["xbar"].set_meta("v", 1.0 if top else clampf(float(m["exp"]) / maxf(need, 1.0), 0.0, 1.0))
	p["xbar"].set_meta("t", "MAX" if top else "%d/%d" % [m["exp"], need])
	p["xbar"].queue_redraw()
	p["trust"].get_parent().visible = not known
	p["trust"].text = "신뢰 %d/3" % mini(m.get("wins", 0), 3)
	for part in S.GEAR_PARTS:
		var cell: Dictionary = p["gear"][part]
		var st: Dictionary = S.gear_stats(S.worn(m, part))
		cell["gem"].texture = null # 특징 보석 are off in this trial
		var role_sfx: String = ["", "_a", "_m"][clampi(S.role_of(str(m["sprite"])), 0, 2)]
		var ghost_key: String = {"weapon": "wpn_meadow" + role_sfx, "head": "head_meadow", "body": "body_meadow"}[part]
		var slot_art := _ui({"weapon": "slot_weapon" + role_sfx, "head": "slot_head", "body": "slot_body"}[part]) # the empty part's outline (24 px), once drawn
		var gt: Texture2D = _icon(str(st["icon"])) if st["ok"] else slot_art if slot_art else _icon(ghost_key) # else its first piece, faded
		cell["pic"].texture = gt
		cell["pic"].modulate.a = 1.0 if st["ok"] or slot_art else 0.3
		cell["slot"].modulate.a = 1.0
		cell["slot"].add_theme_stylebox_override("panel", _edge_box(Color(1.0, 0.85, 0.3)) if merc_gear == part else _edge_box(_gear_edge(S.worn(m, part))) if st["ok"] else cell["empty"])
		cell["stars"].set_meta("key", S.worn(m, part) if st["ok"] else "")
		cell["stars"].queue_redraw()
		if gt:
			cell["pic"].custom_minimum_size = gt.get_size() * maxi(1, floori(30.0 / maxf(gt.get_width(), gt.get_height())))
		cell["uses"].text = ""
		cell["slot"].tooltip_text = str(st["name"]) if st["ok"] else PART_NAMES[part]


const APPEAL_COL := Color(1.0, 0.6, 0.7) # ♥ on the 메뉴판 cards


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
	sc.scroll_deadzone = 8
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




# THE frame of the list tabs (발주 진열 재료 제작 요리 게시): every size and gap is set here and nowhere else.
#   top: the card or the board (a portrait screen) | under it: the card bag (inv_bg) with the sub-tab bar over a 2-column grid.
# left = null: the info card is the left column (발주 type). Else left is the left column (진열's shelf, 게시's board)
# and the info card sits under the card bag, shown when something is picked.
# Returns the _info_pane parts plus root, left, bar (hidden until a button goes in) and grid.
func _std_tab(parent: Control, left: Control = null) -> Dictionary:
	var d := _info_pane()
	var root := VBoxContainer.new() # a phone is upright: the card (or board) on top, the list under it
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 6)
	parent.add_child(root)
	var col: Control = left if left else d["info"]
	col.custom_minimum_size.x = 0
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_FILL # as tall as it needs; the list takes the rest
	root.add_child(col)
	if not left: # the card's height is CARD_H; what runs longer drags inside it
		var inner: Control = col.get_child(0)
		var isc := ScrollContainer.new()
		isc.scroll_deadzone = 8
		isc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		col.remove_child(inner)
		col.add_child(isc)
		isc.add_child(inner)
		inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		d["body"].size_flags_vertical = Control.SIZE_FILL # the buttons sit right under the content
		col.custom_minimum_size.y = CARD_H
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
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
	sc.scroll_deadzone = 8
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
		var trash := _board_btn("x") # up in the board's top strip
		trash.visible = false
		left.add_child(trash)
		d["trash"] = trash
		var okb := _board_btn("ok") # 확인 = let go of what is picked
		okb.tooltip_text = "선택 취소"
		okb.visible = false
		left.add_child(okb)
		d["ok"] = okb
		_board_btns(d, false)
	var old: Control = d["foot"] # buttons stacked one over another
	var foot := VBoxContainer.new()
	foot.add_theme_constant_override("separation", 4)
	old.get_parent().add_child(foot)
	old.get_parent().move_child(foot, old.get_index())
	old.get_parent().remove_child(old)
	old.queue_free()
	d.merge({"root": root, "left": col, "bar": bar, "grid": grid, "foot": foot}, true) # true: the stacked foot replaces the old one
	return d


const SYN_PINK := Color(1.0, 0.5, 0.75) # the border of goods grouped with the picked one (12-21 사용자)
const BOARD_BTN := 40.0 # a board's X / 돌리기 / 확인 buttons, in its top strip over no cell


# The one look of a board's buttons (12-21 사용자): a 24 px square with rounded corners, a 2 px border in a darker shade of its
# colour, and a white icon (so it never melts into its colour). kind: "x" red, "ok" green, "turn" blue.
func _board_btn(kind: String) -> Button:
	var base: Color = {"x": Color(0.85, 0.22, 0.18), "ok": Color(0.2, 0.55, 0.28), "turn": Color(0.25, 0.45, 0.75)}[kind]
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = base.lightened(0.12) if st == "hover" else base.darkened(0.2) if st == "pressed" else base
		sb.border_color = base.darkened(0.6)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(4)
		b.add_theme_stylebox_override(st, sb)
	b.draw.connect(func():
		var c := b.size / 2.0
		if kind == "x":
			for dv in [Vector2(5, 5), Vector2(5, -5)]:
				b.draw_line(c - dv, c + dv, Color.WHITE, 3.0, true)
		elif kind == "ok":
			b.draw_polyline(PackedVector2Array([c + Vector2(-5, 0), c + Vector2(-1, 4), c + Vector2(6, -4)]), Color.WHITE, 3.0, true)
		else:
			b.draw_arc(c, 6.0, -PI * 0.9, PI * 0.6, 14, Color.WHITE, 2.0, true)
			var tip := c + Vector2.from_angle(PI * 0.6) * 6.0
			b.draw_colored_polygon(PackedVector2Array([tip + Vector2(-4, -1), tip + Vector2(2, -3), tip + Vector2(1, 3)]), Color.WHITE))
	b.size = Vector2(BOARD_BTN, BOARD_BTN)
	return b


# Puts the board's buttons in a row in the top strip: [X] [돌리기] [확인], flush right (or left where the strip's right end holds
# something: the 여관's fee, the 메뉴판's 데코 spot). turn = the 돌리기 button of the 매대 (X, 돌리기, 확인), else X and 확인 only.
func _board_btns(d: Dictionary, at_left: bool, turn: Control = null, x0 := 12.0) -> void:
	var row: Array = [d["trash"]] + ([turn] if turn else []) + [d["ok"]]
	for i in row.size():
		var x: float = x0 + i * (BOARD_BTN + 4.0) if at_left else FRAME_SIZE.x - 12.0 - (row.size() - i) * (BOARD_BTN + 4.0) + 4.0
		row[i].position = Vector2(x, 0) # the 40 px strip above the cells


# The basic icon cell with a number under it (have/need, ×n). Returns the number's label.
func _cell_under(parent: Control, tex: Texture2D, edge: Color, tip := "") -> Label:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_PASS
	v.tooltip_text = tip
	_frame_cell(v, tex, edge, tip)
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 11)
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
	pc.mouse_filter = Control.MOUSE_FILTER_PASS
	pc.tooltip_text = tip
	_mark_item(pc, tex, known)
	var cc := CenterContainer.new()
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pic := _pic(tex)
	if tex:
		var room := px - 4.0
		var big := maxf(tex.get_width(), tex.get_height())
		var box := _item_box(tex)
		big = maxf(box.x, box.y)
		pic.custom_minimum_size = (tex.get_size() * (room / big)).floor() if big > room else _item_size(tex, Vector2(room if box.x == box.y else INF, room))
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
	b.mouse_filter = Control.MOUSE_FILTER_PASS # a finger drag on a card scrolls the list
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
	b.custom_minimum_size = Vector2(TOUCH, TOUCH)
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
	mark.add_theme_font_size_override("font_size", 11)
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


func _set_badge(l: Label, lv: int) -> void:
	l.text = "Lv.%d" % lv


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
var tip_syn := []            # the groups of the shelf good under the tip: [[attr, value, n]...]
var tip_price := -1          # its price now on the shelf (-1 = not a shelf good)


func _tip_open(at: Vector2, hover: bool) -> void:
	tip_key = ""
	tip_syn = []
	tip_price = -1
	var under := _ctl_at(self, at)
	var raw := _hold_text(under, at)
	var mm = main.merc_by_id(int(raw.substr(6))) if raw.begins_with("@merc:") else null
	if mm != null:
		var role: int = S.role_of(str(mm["sprite"]))
		raw = main.merc_label(mm) + ("\t" + S.ROLES[role] if role >= 0 else "") + "\n-"
	var parts := _tip_split(raw)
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
	var job_txt := ""
	if parts[0].contains("\t"): # "이름\t직업": the 직업 goes to the line's end
		job_txt = parts[0].get_slice("\t", 1)
		parts[0] = parts[0].get_slice("\t", 0)
	name_l.text = parts[0]
	name_l.add_theme_font_size_override("font_size", 13)
	name_l.add_theme_color_override("font_color", Color(1.0, 0.88, 0.5))
	name_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(name_l)
	if mm != null: # the level right after the name, as on the card
		var lvl := Label.new()
		lvl.text = "Lv.%d" % int(mm["lv"])
		lvl.add_theme_font_size_override("font_size", 11)
		lvl.add_theme_color_override("font_color", Color(0.85, 0.8, 0.6))
		lvl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		lvl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head.add_child(lvl)
	if job_txt != "":
		var jl := Label.new()
		jl.text = job_txt
		jl.add_theme_font_size_override("font_size", 11)
		jl.add_theme_color_override("font_color", Color(0.78, 0.76, 0.72))
		jl.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
		jl.custom_minimum_size = Vector2(40, 0)
		jl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		jl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head.add_child(jl)
	for heat in _storage_marks(tip_key):
		var hp := _pic(heat)
		hp.custom_minimum_size = hp.custom_minimum_size.min(Vector2(12, 12))
		head.add_child(hp)
	if tip_price >= 0: # a shelf good: its price now (grouped goods sell for more), at the end of the name line
		hold_box.custom_minimum_size.x = 190
		var pr := HBoxContainer.new()
		pr.add_theme_constant_override("separation", 2)
		pr.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
		pr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var gp := _pic(_ui("gold"))
		gp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pr.add_child(gp)
		var pl := Label.new()
		pl.text = "%d" % tip_price
		pl.add_theme_font_size_override("font_size", 12)
		pl.add_theme_color_override("font_color", GOLD_COL)
		pl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pr.add_child(pl)
		head.add_child(pr)
	if parts[1] != "":
		var line := ColorRect.new()
		line.color = Color(1.0, 0.85, 0.45, 0.35)
		line.custom_minimum_size = Vector2(0, 1)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.visible = head.visible
		v.add_child(line)
		if mm != null:
			_merc_tip_rows(v, mm)
			add_child(hold_box)
			return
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
	for sy in tip_syn: # a shelf good in a 묶음: one row a group under the text, [mark] n +p%
		var srow := HBoxContainer.new()
		srow.add_theme_constant_override("separation", 4)
		srow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var stex := _kind_tex(str(sy[1]))
		if stex:
			var sp := _pic(stex)
			sp.custom_minimum_size = sp.custom_minimum_size.min(Vector2(12, 12))
			srow.add_child(sp)
		var sl := Label.new()
		sl.text = "%d +%d%%" % [sy[2], S.group_pct(int(sy[2]))]
		sl.add_theme_font_size_override("font_size", 11)
		sl.add_theme_color_override("font_color", Color(0.55, 0.95, 0.5))
		sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		srow.add_child(sl)
		v.add_child(srow)
	add_child(hold_box)


# The rows of a member's tip: 체력 · 공격력 · 마력 as on the card, the 스킬 with its stat's icon, the worn gear as the cards draw it.
func _merc_tip_rows(v: VBoxContainer, m: Dictionary) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(row)
	for seg in _merc_segs(S.merc_eff(m), S.merc_mag(m)):
		var pic := _pic(_ui(seg[0]))
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(pic)
		var l := Label.new()
		l.text = seg[1]
		l.add_theme_font_size_override("font_size", 11)
		l.add_theme_color_override("font_color", seg[2])
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(l)
	if S.SKILLS.has(m.get("skill", "")):
		var sk: Dictionary = S.SKILLS[m["skill"]]
		var srow := HBoxContainer.new()
		srow.add_theme_constant_override("separation", 4)
		srow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sp := _pic(_ui(str(sk["stat"])))
		sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		srow.add_child(sp)
		var sl := Label.new()
		sl.text = str(sk["name"])
		sl.add_theme_font_size_override("font_size", 11)
		sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		srow.add_child(sl)
		v.add_child(srow)
	var gear := HBoxContainer.new()
	gear.add_theme_constant_override("separation", 2)
	gear.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part in S.GEAR_PARTS:
		var key: String = S.worn(m, part)
		if not S.gear_stats(key)["ok"]:
			continue
		var cell := Button.new() # drawn the way the list cards draw a piece: frame in its 등급 colour, 별 below
		cell.flat = true
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.focus_mode = Control.FOCUS_NONE
		cell.custom_minimum_size = Vector2(40, 42)
		cell.draw.connect(func(): _gear_card_icon(cell, key))
		gear.add_child(cell)
	gear.visible = gear.get_child_count() > 0
	v.add_child(gear)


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
	if c == forge_area and forge_set < main.forge_blueprints.size():
		var ft := _forge_hold_text(at - forge_area.global_position)
		if ft != "":
			return ft
	if c == grid_area and main.displays.has(selected_slot): # a good on the shelf
		var i := _block_at(_cell_at(at - grid_area.global_position))
		if i >= 0:
			var b: Dictionary = main.displays[selected_slot]["blocks"][i]
			tip_syn = main.block_synergy(b)
			tip_price = main.block_price(b)
			return _tip_item(b["key"])
	if c == inn_area: # room furniture tip + whole-room nightly fee
		var cell := _inn_cell_at(at - inn_area.global_position)
		if cell.x < 0 or main.inn_room_count() == 0:
			return ""
		var line := "방 숙박비 %dG" % main.room_price(inn_room)
		for b in main.inn_rooms[inn_room]["blocks"]:
			if cell in S.furn_cells(b):
				return "%s\n+%dG\n%s" % [S.FURNITURE[b["key"]]["name"], S.FURNITURE[b["key"]]["appeal"], line]
		return line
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


# 매대 묶음 (docs/기획안_배치효과.md): each kind of good has a colour and a mark. Marks are stand-ins until the 8 icons are drawn.
const KIND_STAND_IN := {"medicine": "herb", "tool": "rope", "jewel": "gem_ring", "magic": "scroll", "life": "fur_pillow"} # 용도 marks, stand-ins until drawn


func _kind_tex(kind: String) -> Texture2D: # a 용도 or 온도 value ("cold" / "hot")
	if kind == "cold" or kind == "hot":
		return _ui("hazard_cold" if kind == "cold" else "hazard_fire")
	return _icon(KIND_STAND_IN[kind]) if KIND_STAND_IN.has(kind) else null


# The marks of a good: its 용도, then 차가움·뜨거움 if it has one (none = not a 매대 good).
func _storage_marks(key: String) -> Array:
	var out := []
	if S.PRODUCTS.has(key):
		for v in [S.good_use(key), S.good_temp(key)]:
			var t := _kind_tex(v) if v != "" else null
			if t:
				out.append(t)
	return out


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

const FX_TARGET := Vector2(30, 581)  # fallback until main has drawn its header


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
	get_tree().node_added.connect(_fx_press_hook)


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
	cfg.load(FX_CFG) # keep the 화면 배율 in the same file
	cfg.set_value("fx", "sound", on)
	cfg.save(FX_CFG)


func _fx_snapshot() -> Dictionary:
	var rev := 0
	var ranks := 0
	for m in main.mercs:
		rev += 1 if m.get("revealed", true) else 0
		ranks += int(m.get("lv", 1))
	var blocks := {}
	for id in main.slot_ids():
		blocks[id] = main.displays[id]["blocks"].size() if main.displays.has(id) else 0
	var upg := {}
	for k in main.upgrades:
		upg[k] = int(main.upgrades[k]["level"])
	return {"grade": main.grade_version, "rank": main.rep_level(), "rev": rev, "ranks": ranks, "members": main.mercs.size(),
		"fallen": main.fallen.size(), "cleared": main.game_cleared, "blocks": blocks, "upg": upg, "jobs": main.jobs.map(func(j): return j["id"])}


func _fx_tick() -> void:
	var now := Time.get_ticks_msec()
	var dt := minf((now - fx_msec) / 1000.0, 0.1)
	fx_msec = now
	if not box_anim.is_empty() or not box_bits.is_empty():
		_box_step(dt)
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


# 버튼 눌림: every button in this window gets a short squash-and-spring when pressed (no sound), hooked once as it enters the tree.
func _fx_press_hook(n: Node) -> void:
	if n is BaseButton and is_ancestor_of(n):
		n.button_down.connect(_fx_press.bind(n))


func _fx_press(b: Control) -> void:
	b.pivot_offset = b.size / 2.0
	b.scale = Vector2(0.94, 0.94)
	if b.has_meta("fx_press"):
		b.get_meta("fx_press").kill() # pressed again mid-spring: restart from the squash
	var tw := b.create_tween()
	tw.tween_property(b, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	b.set_meta("fx_press", tw)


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
	elif now["rev"] > fx_state["rev"] or now["members"] > fx_state["members"]:
		_fx_play("sparkle")
		_fx_sparkle(Vector2(S.W / 2.0, main.strip_top + 120.0), 22, Color(0.75, 0.65, 1.0))
		if now["members"] > fx_state["members"]: # a new member at the guild desk
			_fx_place(Rect2(S.DESK.position + Vector2(-4, -S.HERO_H), Vector2(S.DESK.size.x + 8, S.HERO_H + S.DESK.size.y)), false)
	# things newly set down in the shop: goods on a display, furniture, a poster on the board
	var ids: Array = main.slot_ids()
	for id in now["blocks"]:
		var r: Rect2 = main.slot_rect(ids.find(id))
		if not fx_state["blocks"].has(id): # a whole new display (bought as an upgrade)
			_fx_place(r)
		elif now["blocks"][id] > fx_state["blocks"][id]:
			_fx_place(r)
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
		fx_anims.append({"key": "firework-burst", "p": Vector2([110.0, 260.0, 180.0, 310.0, 60.0][i % 5], randf_range(420, 470)),
			"t": -i * gap, "col": FX_TINTS[i % FX_TINTS.size()]})


func _fx_crest() -> void:
	var tex: Texture2D = main.props.get("ui_rank_" + main.rank_name())
	if tex:
		fx_emblem = {"tex": tex, "t": 0.0}


# Where an upgrade shows up in the shop (empty = nothing to point at; new displays are caught by their slot).
func _fx_upg_rect(k: String) -> Rect2:
	var f2: float = S.PUB_FEET
	match k:
		"workshop": return Rect2(S.WORKSHOP_X + 2, S.WORKSHOP_FEET - 26, 46, 26)
		"forge": return Rect2(S.WORKSHOP_X + 46, S.WORKSHOP_FEET - 20, 26, 20)
		"pub": return Rect2(S.PUB_X + 4, f2 - 42, 52, 42)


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
		fx_layer.draw_texture_rect(tex, Rect2(Vector2(S.W / 2.0, main.strip_top + 70.0) - big / 2.0, big), false, Color(1, 1, 1, 1.0 - maxf(0.0, u - 0.8) * 5.0))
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


# 상자 여는 장면 (연출 session fills this): called the moment [열기] gives a piece. view = the big picture control (_draw_box_view),
# box_key "region@0/1/2", gear_key the piece it gave (already in the chest).
func fx_box_open(view: Control, box_key: String, gear_key: String) -> void:
	box_anim = {"t": 0.0, "view": view, "tier": int(box_key.get_slice("@", 1)), "got": gear_key, "stars": 0, "shakes": 0, "opened": false, "big": false}
	box_bits.clear()
	if int(box_key.get_slice("@", 1)) == 2:
		_fx_play("sparkle", 0.6) # a gold box leaks light from the very start
	view.queue_redraw()


# Timeline (s): shake 0..BOX_OPEN, the lid flies and the piece hops to its seat until BOX_SEAT, then one 별 every BOX_STAR, the numbers, the end.
const BOX_OPEN := 0.65
const BOX_SEAT := 0.95
const BOX_STAR := 0.09


func _box_end(a: Dictionary) -> float:
	return BOX_SEAT + BOX_STAR * (S.gear_stage(a["got"]) + 1) + 0.2


func _box_finish() -> void:
	var v: Control = box_anim.get("view")
	box_anim = {}
	box_bits.clear()
	refresh() # the list and the title may change now
	if is_instance_valid(v):
		v.queue_redraw()


func _box_burst(at: Vector2, n: int, col: Color, speed: float) -> void:
	for i in n:
		var a := randf() * TAU
		box_bits.append({"p": at, "v": Vector2(cos(a), sin(a)) * randf_range(0.3, 1.0) * speed, "t": 0.0, "life": randf_range(0.4, 0.9), "col": col})


func _box_step(dt: float) -> void:
	for b in box_bits:
		b["t"] += dt
		b["v"] *= 1.0 - 2.5 * dt
		b["p"] += b["v"] * dt
	box_bits = box_bits.filter(func(b): return b["t"] < b["life"])
	var v: Control = box_anim.get("view") if not box_anim.is_empty() else gear_pane.get("boxview")
	if not is_instance_valid(v):
		box_anim = {}
		box_bits.clear()
		return
	if not box_anim.is_empty():
		var a := box_anim
		a["t"] += dt
		var t: float = a["t"]
		var stage: int = S.gear_stage(a["got"])
		var seat := Vector2(38, 38)
		if t < BOX_OPEN and int(t / 0.11) > a["shakes"]: # a knock every 0.11 s, higher and higher
			a["shakes"] = int(t / 0.11)
			_fx_play("tick", 0.55 + 0.9 * t / BOX_OPEN)
		if t >= BOX_OPEN and not a["opened"]:
			a["opened"] = true
			_fx_play("big", 0.8 + 0.1 * stage)
			_box_burst(v.size / 2.0, 14 + 10 * a["tier"], _gear_edge(a["got"]).lerp(Color.WHITE, 0.5), 160.0)
		var shown := clampi(int((t - BOX_SEAT) / BOX_STAR) + 1, 0, stage + 1) if t >= BOX_SEAT else 0
		if shown > a["stars"]:
			a["stars"] = shown
			_fx_play("ding", 0.9 + 0.18 * shown)
			_box_burst(Vector2(82 + 10.0 * shown - 5.0, 11), 6, FX_GOLD[1], 60.0)
			if stage == 2 and shown == 3: # 상: the big finish
				a["big"] = true
				a["big_t"] = t
				_fx_play("fanfare")
				_box_burst(seat, 60, FX_GOLD[0], 260.0)
				_box_burst(seat, 30, Color.WHITE, 150.0)
		if t >= _box_end(a):
			_box_finish()
			return
	v.queue_redraw()


func _box_bits_draw(c: Control) -> void:
	for b in box_bits:
		var al: float = 1.0 - b["t"] / b["life"]
		var col: Color = b["col"]
		var q: Vector2 = b["p"].round()
		c.draw_rect(Rect2(q - Vector2(1, 1), Vector2(3, 3)), Color(col.r, col.g, col.b, al))
		if al > 0.5:
			c.draw_rect(Rect2(q - Vector2(3, 0), Vector2(7, 1)), Color(1, 1, 1, al * 0.7))
			c.draw_rect(Rect2(q - Vector2(0, 3), Vector2(1, 7)), Color(1, 1, 1, al * 0.7))


func _box_rays(c: Control, at: Vector2, n: int, length: float, rot: float, col: Color) -> void:
	for i in n:
		var ang := rot + TAU * i / n
		var side := TAU / n * 0.22
		c.draw_colored_polygon(PackedVector2Array([at, at + Vector2(cos(ang - side), sin(ang - side)) * length, at + Vector2(cos(ang + side), sin(ang + side)) * length]), col)


func _box_scene_draw(c: Control) -> void:
	var a := box_anim
	var t: float = a["t"]
	var tier: int = a["tier"]
	var got: String = a["got"]
	var stage: int = S.gear_stage(got)
	var ctr := (c.size / 2.0).round()
	var edge := _gear_edge(got)
	var closed := _ui("gbox_%d" % tier)
	var opened := _ui("gbox_%d_open" % tier)
	var bs := closed.get_size()
	var bsc := maxi(1, floori(minf(c.size.x / bs.x, c.size.y / bs.y)))
	if t < BOX_SEAT: # the box: shaking, then open
		var op := t >= BOX_OPEN
		var p := clampf((t - BOX_OPEN) / (BOX_SEAT - BOX_OPEN), 0.0, 1.0)
		var u := clampf(t / BOX_OPEN, 0.0, 1.0)
		var glow := 0.0
		if not op:
			glow = (0.25 + 0.75 * u) if tier == 2 else (0.35 * u if tier == 1 else 0.0) # gold leaks light all along, silver a little near the end
		if op: # the flash, then rays that fade
			glow = 1.0 - p * 0.6
			c.draw_circle(ctr, 34.0 + 30.0 * p, Color(1, 1, 1, 0.8 * (1.0 - p)))
			_box_rays(c, ctr, 10, 70.0 + 40.0 * p, t * 1.5, Color(edge.r, edge.g, edge.b, 0.5 * (1.0 - p)))
		if glow > 0.0:
			var gc := FX_GOLD[1] if tier == 2 else Color(0.85, 0.9, 1.0)
			var top := ctr + Vector2(0, -bs.y * bsc * 0.2)
			for k in 4:
				c.draw_circle(top, (16.0 + 9.0 * k) * (0.6 + 0.4 * glow), Color(gc.r, gc.g, gc.b, 0.09 * glow))
			_box_rays(c, top, 7, 26.0 + 34.0 * glow, 0.0, Color(gc.r, gc.g, gc.b, 0.12 * glow))
		var tex: Texture2D = opened if op else closed
		var off := Vector2.ZERO
		var rot := 0.0
		var pop := 1.0
		if not op: # the shake grows with u
			off = Vector2(sin(t * (45.0 + 70.0 * u)) * (1.0 + 4.5 * u * u), -absf(sin(t * 30.0)) * 2.0 * u * u).round()
			rot = sin(t * (38.0 + 60.0 * u)) * 0.09 * u
		else:
			pop = 1.0 + 0.18 * maxf(0.0, 1.0 - (t - BOX_OPEN) * 7.0)
		var al := 1.0 if not op else 1.0 - p * 0.85
		c.draw_set_transform(ctr + off, rot, Vector2(pop, pop))
		c.draw_texture_rect(tex, Rect2(-bs * bsc / 2.0, bs * bsc), false, Color(1, 1, 1, al))
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if op: # the piece springs out and hops over to its seat
			var pt := _icon(S.gear_base(got))
			if pt:
				var ts := pt.get_size()
				var sc := maxi(1, floori(60.0 / maxf(ts.x, ts.y)))
				var e := 1.0 - pow(1.0 - p, 2.0)
				var at := ctr.lerp(Vector2(38, 38), e) + Vector2(0, -34.0 * sin(p * PI))
				c.draw_texture_rect(pt, Rect2((at - ts * sc / 2.0).round(), ts * sc), false)
		_box_bits_draw(c)
		return
	# seated: the frame, then the 별 one by one, then the numbers
	var land := clampf((t - BOX_SEAT) / 0.12, 0.0, 1.0)
	var seat_c := Vector2(38, 38)
	if a["big"]: # 상: gold beams from the piece, pulsing, fading by the end
		var bt: float = t - float(a["big_t"])
		var fade := clampf(1.0 - bt / 0.5, 0.0, 1.0)
		c.draw_circle(seat_c, 46.0 * (0.7 + 0.3 * fade), Color(1.0, 0.9, 0.4, 0.3 * fade))
		_box_rays(c, seat_c, 12, 120.0 * (0.6 + 0.4 * fade), t * 2.0, Color(FX_GOLD[1].r, FX_GOLD[1].g, FX_GOLD[1].b, 0.45 * fade))
		_box_rays(c, seat_c, 6, 160.0 * (0.6 + 0.4 * fade), -t * 1.2, Color(1, 1, 0.8, 0.35 * fade))
	c.draw_style_box(_edge_box(edge), Rect2(2, 2, 72, 72))
	var tex2 := _icon(S.gear_base(got))
	if tex2:
		var ts2 := tex2.get_size()
		var sc2 := maxi(1, floori(60.0 / maxf(ts2.x, ts2.y)))
		var sq := 1.0 + 0.12 * (1.0 - land)
		c.draw_set_transform(seat_c, 0.0, Vector2(sq, 1.0 / sq))
		c.draw_texture_rect(tex2, Rect2(-ts2 * sc2 / 2.0, ts2 * sc2), false)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var n_shown: int = a["stars"]
	_draw_stars(c, Vector2(82, 6), got, 10.0, 0.0, n_shown)
	if t >= BOX_SEAT + BOX_STAR * (stage + 1) + 0.04:
		_draw_segs(c, Vector2(82, 26), _gear_segs(S.gear_stats(got)))
	_box_bits_draw(c)
