extends Node2D
# Desktop adventurers' guild, seen as a side cross-section. You run the guild's supply desk: order crates, the porter
# shelves them, adventurers buy what is on the shelves. A day runs 06:00 to 06:00 (about 4 real minutes; nights pass
# twice as fast) and closes with a receipt. Nights bring thieves and
# drunk orcs, and every 14 days a tribute is due to guild HQ.
# The window is tall and transparent: the guild strip sits at the bottom, the detail panel opens above it.

const W := 640.0
const H := 620.0
var WEB := OS.has_feature("web") # browser build (phones): opaque, taller screen, no window tricks
var extra_h := 0.0           # browser: screen height above the 640x620 layout
const STRIP_TOP := 320.0
# two storeys: 1층 = reception (left) + shop (right); 2층 = warehouse (left) + workshop (right); stairs between
# lower ceilings (2026-12-11): each storey about 54 px high, so a 3층 fits above later
const ROOF_Y := 410.0     # the roof over 2층 (and the skyline the town and sun are drawn against)
# 3층 = the inn (2026-12-11): built with the 다락방 upgrade, it raises the roof by one storey
const ROOF3_Y := 346.0
const F3_TOP := 362.0    # 3층 ceiling
const F3_FEET := 416.0   # 3층 floor line
const SLAB2_Y := 416.0   # slab between 2층 and 3층
const STAIR2_TOP_X := 180.0 # 2층→3층 stairs, also rising right-to-left: top on 3층 here...
const STAIR2_BOT_X := 242.0 # ...bottom on 2층 here
const F2_TOP := 426.0    # 2층 ceiling
const F2_FEET := 480.0   # 2층 floor line (furniture and feet)
const SLAB_Y := 480.0    # floor slab between the storeys, 10 px thick
const F1_TOP := 490.0    # 1층 ceiling
const BACK_Y := 544.0    # 1층: where the back wall meets the floor (furniture stands here)
const STAND_Y := 556.0   # 1층: where visitors stand, in front of the furniture
const SIDEWALK_Y := 566.0
const HUD_Y := 592.0     # bottom bar: gold, clock, detail button
# left of BUILDING_X is the village street; visitors come in by the door on the left, shop deep inside on the
# right, then pay at the desk by the entrance on the way out
const BUILDING_X := 70.0
const STAIR_TOP_X := 270.0 # stairs rise right-to-left: top on 2층 here...
const STAIR_BOT_X := 332.0 # ...bottom on 1층 here
const SHOP_X := 338.0
const WORKSHOP_X := SHOP_X + 66.0 # workshop: 1층, right of the display shelf (moved down from 2층, 2026-12-11)
const WORKSHOP_FEET := BACK_Y + 2.0
const PUB_X := 340.0      # 2층 right room: the pub (호프), toilet in its far corner
const TOILET := Vector2(548, F2_FEET) # where a guest stands in the toilet (2층 floor)
const TOILET_GROSS := 6.0 # toilet dirt at which guests give up
const PUB_ENTRY := 3      # gold a guest pays on sitting down
const PUB_POUR := 8.0      # seconds between a pub guest's drinks (was 5: the pub out-earned the shop, 2026-12-11)
const DISH_PRICE_RATE := 0.8 # food (not drinks) sells for this share of its listed price (2026-12-11)
const MAX_DIRT := 24
# characters don't talk: they show a face in a bubble. Text is only the fallback when art/ui/emote_<key>.png is missing.
const EMOTE_TEXT := {"happy": "^^", "love": "<3", "angry": "!!", "sad": "..", "scared": "!", "sick": "~", "money": "G",
	"music": "♪", "drunk": "@", "zzz": "z", "question": "?", "sparkle": "*"}
const BUILDING_END := 626.0
const DOOR_X := -30.0      # off-screen, left: where visitors come from and go back to
const HERO_SCALE := 0.72 # was 0.84: smaller, toward a lower ceiling and a 3층 (2026-12-11)
const HERO_H := 35.0       # drawn character height at HERO_SCALE
const SLOT_W := 34.0       # one display (shelf / cabinet / chest / rack) per slot
const DESK := Rect2(98, 518, 48, 30)
# upgrade tree (drawn by panel.gd): a child can only be bought once its parent has a level
const UPGRADE_PARENT := {"pub_tables": "pub", "pub_chairs": "pub", "pub_snack": "pub", "pub_bard": "pub_snack", "pub_tap": "pub", "pub_sets": "pub", "toilet": "pub",
	"candle": "cleaner", "fridge": "shelf", "freezer": "fridge", "parttime": "scanner", "selfcheck": "parttime",
	"rack": "workshop", "guard": "crystal", "craftsman": "workshop", "signature": "workshop", "sets": "shelf", "forge": "rack", "showcase": "sets", "inn": "pub", "inn_rooms": "inn"}
const SLOT_PROPS := {"shelf": "shelf", "fridge": "cabinet_mana", "freezer": "chest_ice", "rack": "rack_weapon"}
const MAX_QUEUE := 6 # shoppers inside at once; halved with CROWD (was 12)
const CROWD := 2.0 # the guild is no shopping mall: visitors come this many times less often and each buys this many times more
const WALK_SPEED := 40.0
const FLEE_SPEED := 55.0     # thieves run once they have the goods
const GUARD_SPEED := 75.0
const GUARD_POST := 60.0      # just outside the door
const HURRY_PATIENCE := 25.0 # seconds a hurried knight waits in line
const DRUNK_STAY := 40.0
const BUY_WANTED := 0.7      # chance a browsing visitor takes a display's goods they came for
const BUY_IMPULSE := 0.2     # ...or goods they didn't plan to buy
const CRYSTAL_SCARE := 0.5   # share of thieves the crystal ball sends away empty-handed
const BOUNTY := 5            # gold for catching a thief
const SELF_RATE := 0.5       # items per second at each desk golem
const CLERK_RATE := 0.3      # base items per second at your desk
const STOCKER_HOME := BUILDING_END - 18.0  # the porter waits inside the storeroom door at the right end of 1층
const STORE_DOOR := Rect2(BUILDING_END - 34.0, BACK_Y - 46.0, 30.0, 46.0) # the storeroom (창고): goods wait in there, not stacked in the rooms
const STOCKER_SPEED := 45.0
const STOCKER_CARRY := 6     # units per trip
const DELIVERY_TIME := 3.0
const DAY_LENGTH := 300.0    # game seconds per day (real time is shorter: nights run NIGHT_SPEED times faster)
const NIGHT_SPEED := 2.0     # 06-22 takes 200 real seconds, 22-06 only 50
const DAY_START_HOUR := 6.0  # a guild day (and its receipt) runs from 06:00 to 06:00
const MAX_RECEIPTS := 30
# character sprites (art/<name>.png, 8 frames of 64x64 in a row)
const TOWNSFOLK := ["monk", "piper", "vine", "horn", "coral", "spark", "rain", "song"]
const REGION_SPRITES := {"meadow": ["slinger"], "forest": ["ranger"], "mine": ["cannon"], "snow": ["frost"],
	"dragon": ["blades", "lion", "seraph"]}
const CHEATS := ["+10,000G", "명예 +100,000", "연구 즉시 완료", "모든 연구·관리·지역 해금", "하루 마감 (06:00로)",
	"시간 5배속 켜기/끄기", "재고 가득 채우기", "길드원 최고 티어"]
const STAFF_SPRITES := ["archmage", "knight", "drum", "shadow", "ev_trader", "ev_cryshop", "shield", "ev_swampshop",
	"npc_cleaner", "npc_bartender", "npc_bard", "alchemist"]
const START_TIME := DAY_LENGTH * 7.0 / 24.0 # day 1, 07:00
const JOB_NEAR_RANK := 4.0 # members pick posters near their own rank this much more often (else high ranks idle on meadow jobs and the dragon waits)
const PAY_EVERY := 7 # weekly wage to the guild HQ: a regular drain on spare cash, not a wall
const NIGHT_CUSTOMERS := 0.3
const SAVE_PATH := "user://save.json"
const START_STOCK := {"herb": 8, "bread": 6}
const START_WALLET := 30.0

# "craft": true items are never ordered, only made in the workshop (box_qty/box_cost unused for them)
# shape = cells one block takes on a display grid; bundle = units one block holds; tier = 거래처 확장 level needed
const PRODUCTS := {
	"herb": {"name": "약초", "storage": "shelf", "price": 2, "box_qty": 10, "box_cost": 10, "color": Color(0.4, 0.8, 0.3),
		"shape": [Vector2i(0, 0)], "bundle": 5},
	"bread": {"name": "여행용 빵", "storage": "shelf", "price": 3, "box_qty": 8, "box_cost": 14, "color": Color(0.85, 0.62, 0.32),
		"shape": [Vector2i(0, 0), Vector2i(1, 0)], "bundle": 4},
	"scroll": {"name": "귀환 주문서", "storage": "shelf", "price": 5, "box_qty": 6, "box_cost": 18, "color": Color(0.96, 0.92, 0.72),
		"shape": [Vector2i(0, 0)], "bundle": 3},
	"torch": {"name": "횃불", "storage": "shelf", "price": 4, "box_qty": 8, "box_cost": 16, "color": Color(0.95, 0.55, 0.2),
		"shape": [Vector2i(0, 0), Vector2i(1, 0)], "bundle": 4, "tier": 1},
	"rope": {"name": "밧줄", "storage": "shelf", "price": 4, "box_qty": 6, "box_cost": 12, "color": Color(0.75, 0.62, 0.4),
		"shape": [Vector2i(0, 0)], "bundle": 3, "tier": 1},
	"antidote": {"name": "해독제", "storage": "shelf", "price": 7, "box_qty": 6, "box_cost": 24, "color": Color(0.5, 0.85, 0.55),
		"shape": [Vector2i(0, 0)], "bundle": 3, "tier": 2},
	"map": {"name": "던전 지도", "storage": "shelf", "price": 12, "box_qty": 4, "box_cost": 28, "color": Color(0.9, 0.82, 0.6),
		"shape": [Vector2i(0, 0), Vector2i(1, 0)], "bundle": 2, "tier": 3},
	"tent": {"name": "야영 텐트", "storage": "shelf", "price": 20, "box_qty": 2, "box_cost": 24, "color": Color(0.45, 0.6, 0.35),
		"shape": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)], "bundle": 1, "tier": 4},
	"potion": {"name": "체력 물약", "storage": "fridge", "price": 6, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.9, 0.2, 0.25),
		"shape": [Vector2i(0, 0)], "bundle": 3},
	"potion2": {"name": "상급 체력 물약", "storage": "fridge", "price": 14, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.95, 0.3, 0.35),
		"shape": [Vector2i(0, 0)], "bundle": 2, "grade": 1},
	"potion3": {"name": "최상급 체력 물약", "storage": "fridge", "price": 30, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(1.0, 0.4, 0.5),
		"shape": [Vector2i(0, 0)], "bundle": 2, "grade": 2},
	"stamina": {"name": "스테미너 물약", "storage": "fridge", "price": 8, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.4, 0.8, 0.4),
		"shape": [Vector2i(0, 0)], "bundle": 2, "grade": 0},
	"stamina2": {"name": "상급 스테미너 물약", "storage": "fridge", "price": 16, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.5, 0.9, 0.5),
		"shape": [Vector2i(0, 0)], "bundle": 2, "grade": 1},
	"stamina3": {"name": "최상급 스테미너 물약", "storage": "fridge", "price": 32, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.6, 1.0, 0.6),
		"shape": [Vector2i(0, 0)], "bundle": 2, "grade": 2},
	"elixir_meadow": {"name": "초원 엘릭서", "storage": "fridge", "price": 6, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.7, 0.9, 0.4),
		"shape": [Vector2i(0, 0)], "bundle": 2, "grade": 0},
	"elixir_forest": {"name": "숲 엘릭서", "storage": "fridge", "price": 10, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.3, 0.6, 0.4),
		"shape": [Vector2i(0, 0)], "bundle": 2, "grade": 0},
	"elixir_mine": {"name": "광산 엘릭서", "storage": "fridge", "price": 15, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.8, 0.7, 0.5),
		"shape": [Vector2i(0, 0)], "bundle": 2, "grade": 1},
	"elixir_snow": {"name": "설산 엘릭서", "storage": "fridge", "price": 22, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.7, 0.9, 1.0),
		"shape": [Vector2i(0, 0)], "bundle": 2, "grade": 1},
	"elixir_dragon": {"name": "용의 엘릭서", "storage": "fridge", "price": 60, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(1.0, 0.6, 0.2),
		"shape": [Vector2i(0, 0)], "bundle": 2, "grade": 2},
	"frost": {"name": "서리 결정", "storage": "freezer", "price": 22, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.6, 0.92, 1.0),
		"shape": [Vector2i(0, 0)], "bundle": 2},
	"armor": {"name": "가죽 갑옷", "storage": "rack", "price": 28, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.55, 0.35, 0.2),
		"shape": [Vector2i(0, 0), Vector2i(1, 0)], "bundle": 1, "gear": "armor", "gear_tier": 1, "gear_rank": [0, 2]},
	"sword": {"name": "철검", "storage": "rack", "price": 32, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.8, 0.82, 0.88),
		"shape": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)], "bundle": 1, "gear": "weapon", "gear_tier": 1, "gear_rank": [0, 2]},
	"sword2": {"name": "강철검", "storage": "rack", "price": 90, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.6, 0.65, 0.75),
		"shape": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)], "bundle": 1, "gear": "weapon", "gear_tier": 2, "gear_rank": [3, 4]},
	"sword3": {"name": "미스릴 검", "storage": "rack", "price": 250, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.6, 0.95, 1.0),
		"shape": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)], "bundle": 1, "gear": "weapon", "gear_tier": 3, "gear_rank": [5, 6]},
	"armor2": {"name": "사슬 갑옷", "storage": "rack", "price": 80, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.55, 0.58, 0.62),
		"shape": [Vector2i(0, 0), Vector2i(1, 0)], "bundle": 1, "gear": "armor", "gear_tier": 2, "gear_rank": [3, 4]},
	"armor3": {"name": "미스릴 갑옷", "storage": "rack", "price": 220, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.55, 0.9, 0.95),
		"shape": [Vector2i(0, 0), Vector2i(1, 0)], "bundle": 1, "gear": "armor", "gear_tier": 3, "gear_rank": [5, 6]},
	# trinkets: attack speed (공속), by tier like the other gear
	"ring": {"name": "가죽 팔찌", "storage": "rack", "price": 30, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.6, 0.42, 0.25),
		"shape": [Vector2i(0, 0)], "bundle": 1, "gear": "trinket", "gear_tier": 1, "gear_rank": [0, 2]},
	"ring2": {"name": "마력 반지", "storage": "rack", "price": 85, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.7, 0.4, 0.9),
		"shape": [Vector2i(0, 0)], "bundle": 1, "gear": "trinket", "gear_tier": 2, "gear_rank": [3, 4]},
	"ring3": {"name": "용 비늘 목걸이", "storage": "rack", "price": 230, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.9, 0.3, 0.2),
		"shape": [Vector2i(0, 0)], "bundle": 1, "gear": "trinket", "gear_tier": 3, "gear_rank": [5, 6]},
	# pub supplies: ordered in boxes, kept in the warehouse, poured at the bar (never on a display)
	"barley": {"name": "보리", "storage": "pub", "price": 1, "box_qty": 20, "box_cost": 20, "color": Color(0.85, 0.75, 0.4),
		"shape": [Vector2i(0, 0)], "bundle": 1},
	"honey": {"name": "꿀", "storage": "pub", "price": 2, "box_qty": 10, "box_cost": 20, "color": Color(1.0, 0.75, 0.2),
		"shape": [Vector2i(0, 0)], "bundle": 1},
	"water": {"name": "물", "storage": "pub", "price": 1, "box_qty": 20, "box_cost": 20, "color": Color(0.55, 0.75, 0.95),
		"shape": [Vector2i(0, 0)], "bundle": 1},
	"hops": {"name": "홉", "storage": "pub", "price": 2, "box_qty": 10, "box_cost": 20, "color": Color(0.5, 0.75, 0.3),
		"shape": [Vector2i(0, 0)], "bundle": 1},
	"grape": {"name": "포도", "storage": "pub", "price": 3, "box_qty": 10, "box_cost": 30, "color": Color(0.55, 0.25, 0.6),
		"shape": [Vector2i(0, 0)], "bundle": 1},
	"milk": {"name": "우유", "storage": "pub", "price": 2, "box_qty": 10, "box_cost": 20, "color": Color(0.95, 0.95, 0.9),
		"shape": [Vector2i(0, 0)], "bundle": 1},
	# 데코 (tableware): made on the smith's line from monster materials (RECIPES); a 세트 with one in its 데코 칸 uses one
	# per set sold and gains "deco" appeal. Opens with its region.
	"deco_leaf": {"name": "풀잎 쟁반", "storage": "pub", "price": 4, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.5, 0.8, 0.35),
		"shape": [Vector2i(0, 0)], "bundle": 1, "grade": 0, "deco": 2, "region": "meadow"},
	"deco_fur": {"name": "털가죽 쟁반", "storage": "pub", "price": 6, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.55, 0.42, 0.32),
		"shape": [Vector2i(0, 0)], "bundle": 1, "grade": 0, "deco": 3, "region": "forest"},
	"deco_iron": {"name": "철 쟁반", "storage": "pub", "price": 14, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.6, 0.62, 0.68),
		"shape": [Vector2i(0, 0)], "bundle": 1, "grade": 1, "deco": 6, "region": "mine"},
	"deco_gem": {"name": "보석 쟁반", "storage": "pub", "price": 17, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.7, 0.35, 0.8),
		"shape": [Vector2i(0, 0)], "bundle": 1, "grade": 2, "deco": 7, "region": "mine"},
	"deco_ice": {"name": "얼음 쟁반", "storage": "pub", "price": 16, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.7, 0.9, 1.0),
		"shape": [Vector2i(0, 0)], "bundle": 1, "grade": 1, "deco": 6, "region": "snow"},
	"deco_dragon": {"name": "용비늘 쟁반", "storage": "pub", "price": 40, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.85, 0.25, 0.15),
		"shape": [Vector2i(0, 0)], "bundle": 1, "grade": 2, "deco": 16, "region": "dragon"},
	# 인형 (2026-12-11): the optional 4th 세트 칸, a rare toy that comes with the set (happy-meal style). One per set sold;
	# out of 인형 the set still goes out, without it. "doll" marks it apart from the 쟁반 in the same 데코 group.
	"doll_slime": {"name": "슬라임 인형", "storage": "pub", "price": 30, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.45, 0.85, 0.5),
		"shape": [Vector2i(0, 0)], "bundle": 1, "grade": 2, "deco": 12, "doll": true, "region": "meadow"},
	"doll_wolf": {"name": "늑대 인형", "storage": "pub", "price": 40, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.6, 0.6, 0.65),
		"shape": [Vector2i(0, 0)], "bundle": 1, "grade": 2, "deco": 15, "doll": true, "region": "forest"},
	"doll_golem": {"name": "골렘 인형", "storage": "pub", "price": 50, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.6, 0.5, 0.4),
		"shape": [Vector2i(0, 0)], "bundle": 1, "grade": 2, "deco": 18, "doll": true, "region": "mine"},
	"doll_yeti": {"name": "설인 인형", "storage": "pub", "price": 60, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.9, 0.95, 1.0),
		"shape": [Vector2i(0, 0)], "bundle": 1, "grade": 2, "deco": 21, "doll": true, "region": "snow"},
	"doll_dragon": {"name": "아기 용 인형", "storage": "pub", "price": 90, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.9, 0.3, 0.2),
		"shape": [Vector2i(0, 0)], "bundle": 1, "grade": 2, "deco": 30, "doll": true, "region": "dragon"},
	# upgraded goods: a basic product + loot, made in the workshop once the recipe is learned (see UPGRADED)
	"salve": {"name": "약초 연고", "storage": "shelf", "price": 8, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.55, 0.95, 0.6),
		"shape": [Vector2i(0, 0)], "bundle": 4},
	"sandwich": {"name": "고기 샌드위치", "storage": "shelf", "price": 10, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.9, 0.5, 0.35),
		"shape": [Vector2i(0, 0), Vector2i(1, 0)], "bundle": 3},
	"scroll2": {"name": "고급 귀환 주문서", "storage": "shelf", "price": 20, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.85, 0.7, 1.0),
		"shape": [Vector2i(0, 0)], "bundle": 2},
	"torch2": {"name": "오래 타는 횃불", "storage": "shelf", "price": 12, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.75, 0.55, 0.95),
		"shape": [Vector2i(0, 0), Vector2i(1, 0)], "bundle": 3},
	"rope2": {"name": "가죽 밧줄", "storage": "shelf", "price": 12, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.55, 0.4, 0.3),
		"shape": [Vector2i(0, 0)], "bundle": 2},
	"antidote2": {"name": "만능 해독제", "storage": "shelf", "price": 18, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.3, 0.75, 0.75),
		"shape": [Vector2i(0, 0)], "bundle": 2},
	"map2": {"name": "마력 지도", "storage": "shelf", "price": 30, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.6, 0.75, 1.0),
		"shape": [Vector2i(0, 0), Vector2i(1, 0)], "bundle": 1},
	"tent2": {"name": "방한 텐트", "storage": "shelf", "price": 50, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.85, 0.85, 0.95),
		"shape": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)], "bundle": 1},
}
# upgraded goods: base product units from the warehouse + loot materials; the recipe is learned from 3 fragments
# found in loot from its region (or any open region)
const UPGRADED := {
	"salve": {"base": {"herb": 2}, "mats": {"jelly": 1}, "region": "meadow"},
	"sandwich": {"base": {"bread": 1}, "mats": {"meat": 1}, "region": "forest"},
	"rope2": {"base": {"rope": 1}, "mats": {"pelt": 1}, "region": "forest"},
	"antidote2": {"base": {"antidote": 1}, "mats": {"wildherb": 2}, "region": "forest"},
	"scroll2": {"base": {"scroll": 1}, "mats": {"gem": 1}, "region": "mine"},
	"torch2": {"base": {"torch": 1}, "mats": {"mushroom": 1}, "region": "mine"},
	"map2": {"base": {"map": 1}, "mats": {"gem": 1}, "region": "mine"},
	"tent2": {"base": {"tent": 1}, "mats": {"pelt": 2}, "region": "snow"},
}
const FRAGS_NEEDED := 3
const FRAG_CHANCE := 0.15     # per loot bundle
const SUBSTITUTE_BUY := 0.85  # a shopper after the basic item takes the upgraded one at this × the usual chance
const SIGNATURE_MARKUP := 1.3
# display grids (cols x rows) per storage kind, one row per shelf board in the image; items lie flat (1 row tall)
const GRID := {"shelf": Vector2i(4, 4), "fridge": Vector2i(4, 4), "freezer": Vector2i(4, 4), "rack": Vector2i(4, 4)} # every placing board is 4×4 (진열·게시·여관)
const ROW_FLOORS := [17.0, 31.0, 45.0, 55.0] # y of each shelf board inside a 28x60 display image (rows top to bottom)
const DISCOUNTS := [0, 10, 20, 30] # % off, cycled per block
const STYLE_COSTS := [150, 600, 2000] # display design level n -> n+1
const STYLE_APPEAL := 0.15          # buy chance x(1 + this) per design level
const STORAGE_NAMES := {"pub": "호프", "shelf": "선반", "fridge": "연금실", "freezer": "얼음 상자", "rack": "무기 거치대"}
const STORAGE_COLORS := {"shelf": Color(0.62, 0.45, 0.3), "fridge": Color(0.55, 0.45, 0.8), "freezer": Color(0.8, 0.92, 1.0),
	"rack": Color(0.42, 0.34, 0.3)}

# loot adventurers sell to the guild; price = base buying price
const MATERIALS := {
	"wildherb": {"name": "야생 약초", "price": 2, "color": Color(0.35, 0.65, 0.25)},
	"pelt": {"name": "늑대 가죽", "price": 6, "color": Color(0.5, 0.4, 0.35)},
	"ore": {"name": "철광석", "price": 7, "color": Color(0.45, 0.45, 0.5)},
	"gem": {"name": "원석", "price": 10, "color": Color(0.7, 0.3, 0.8)},
	"ice": {"name": "얼음 정수", "price": 8, "color": Color(0.7, 0.9, 1.0)},
	"scale": {"name": "용 비늘", "price": 40, "color": Color(0.8, 0.2, 0.15)},
	"jelly": {"name": "슬라임 젤리", "price": 2, "color": Color(0.45, 0.85, 0.6)},
	"meat": {"name": "늑대 고기", "price": 5, "color": Color(0.75, 0.3, 0.3)},
	"mushroom": {"name": "동굴 버섯", "price": 6, "color": Color(0.7, 0.55, 0.85)},
	"tail": {"name": "용 꼬리고기", "price": 30, "color": Color(0.85, 0.4, 0.2)},
}
# pub dishes: cooked from monster materials when a guest orders; learned and levelled with the main material
const DISHES := {
	"pudding": {"name": "젤리 푸딩", "needs": {"jelly": 2, "milk": 1, "bread": 1}, "price": 10, "region": "meadow"},
	"stew": {"name": "늑대고기 스튜", "needs": {"meat": 2, "wildherb": 1, "herb": 1, "bread": 1}, "price": 18, "region": "forest"},
	"saute": {"name": "버섯 볶음", "needs": {"mushroom": 2, "meat": 1, "herb": 1}, "price": 16, "region": "mine"},
	"shaved": {"name": "설원 빙수", "needs": {"ice": 1, "jelly": 2, "herb": 1}, "price": 20, "region": "snow"},
	"steak": {"name": "용꼬리 스테이크", "needs": {"tail": 1, "wildherb": 2, "bread": 1, "torch": 1}, "price": 50, "region": "dragon"},
	# premium drinks ("drink"): same as dishes, but poured at the bar
	"beer": {"name": "맥주", "needs": {"barley": 1, "water": 1}, "price": 4, "region": "meadow", "drink": true},
	"mead": {"name": "벌꿀주", "needs": {"jelly": 1, "honey": 1}, "price": 14, "region": "meadow", "drink": true},
	"icewine": {"name": "얼음 와인", "needs": {"ice": 1, "grape": 1}, "price": 26, "region": "snow", "drink": true},
	"firebrew": {"name": "용의 불술", "needs": {"scale": 1, "hops": 1}, "price": 60, "region": "dragon", "drink": true},
}
const MEMBER_CAP := [3, 5, 8, 12, 16, 16] # guild members allowed per guild rank; extra applicants wait
# a member's circumstances: no lines, just an effect (shown in the roster)
const MERC_TRAITS := {
	"debt": {"name": "빚이 있음", "desc": "현상금이 짜면 안 받음 · 성공하면 경험 +1"},
	"timid": {"name": "겁이 많음", "desc": "성공률 50% 미만은 거절 · 실패해도 휴식 절반"},
	"loyal": {"name": "길드에 은혜", "desc": "현상금이 짜도 잘 받아 줌 · 휴식 절반"},
	"brag": {"name": "허세", "desc": "공격 +20% · 성공률 -10%"},
	"shopper": {"name": "쇼핑광", "desc": "가게에서 물건을 2개 더 삼"},
}
# permanent growth (hp %, atk %) a member gets from each thing they buy at the guild
const GROWTH := {"herb": [1, 0], "bread": [1, 0], "scroll": [1, 0], "torch": [0, 1], "rope": [0, 1], "antidote": [2, 0],
	"map": [0, 2], "tent": [3, 0], "potion": [2, 0], "potion2": [3, 0], "potion3": [4, 0], "stamina": [0, 2], "stamina2": [0, 3], "stamina3": [0, 4], "elixir_meadow": [1, 1], "elixir_forest": [1, 1], "elixir_mine": [2, 2], "elixir_snow": [2, 2], "elixir_dragon": [4, 4], "frost": [0, 3], "armor": [10, 0], "sword": [0, 10], "armor2": [15, 0], "sword2": [0, 15], "armor3": [20, 0], "sword3": [0, 20], "ring": [0, 0], "ring2": [0, 0], "ring3": [0, 0],
	"salve": [2, 0], "sandwich": [2, 0], "scroll2": [2, 0], "torch2": [0, 2], "rope2": [0, 2], "antidote2": [4, 0], "map2": [0, 4], "tent2": [6, 0], "barley": [0, 0], "honey": [0, 0], "water": [0, 0], "hops": [0, 0], "grape": [0, 0], "milk": [0, 0],
	"deco_leaf": [0, 0], "deco_fur": [0, 0], "deco_iron": [0, 0], "deco_gem": [0, 0], "deco_ice": [0, 0], "deco_dragon": [0, 0],
	"doll_slime": [0, 0], "doll_wolf": [0, 0], "doll_golem": [0, 0], "doll_yeti": [0, 0], "doll_dragon": [0, 0]}
const PUB_GROWTH := [1, 0] # a drink
const DISH_GROWTH := [2, 2] # a dish
const GUILD_RANKS := ["F", "E", "D", "C", "B", "A"] # guild rank name per reputation level; reaching the last one (A) clears the game
# furniture and facilities that need a guild rank (reputation level) before they can be bought; the rest are open from F
const UPGRADE_REP := {"board_size": 1, "board_appeal": 1, "sets": 1, "craftsman": 2, "signature": 2, "appraiser": 1, "fridge": 1, "workshop": 1, "cleaner": 1, "crystal": 1,
	"freezer": 2, "rack": 2, "guard": 2, "parttime": 2,
	"toilet": 3, "candle": 3, "pub_bard": 3,
	"selfcheck": 4, "forge": 3, "showcase": 2, "inn": 2, "inn_rooms": 3}
const NIGHT_MARKUP := 30 # % more likely to sell at night for blocks with the markup tag (the price stays)
const DAY_GOALS := [80, 400, 900, 1400, 2000, 2000] # a good day's takings at each guild rank
const AUDIT_EVERY := 3 # days between the guild inspector's visits
# what the inspector wants to see since the last promotion
# (clean = average cleanliness at each day's close since the last promotion)
# indexed by the level being reached: [2] = E->D, [3] = D->C, [4] = C->B (F->E is the first-day gift)
# [5] = B->A, the game's goal: "dragon" is the region grade (index in GRADES) the last region must have reached (S)
const AUDIT_NEED := [{}, {}, {"sold": 450, "jobs": 14, "pub": 55, "clean": 35},
	{"sold": 800, "jobs": 30, "pub": 150, "clean": 35}, {"sold": 700, "jobs": 30, "pub": 200, "clean": 40},
	{"sold": 800, "jobs": 30, "pub": 250, "clean": 40, "dragon": 4, "branch": BRANCH_GOAL}]
const REP_NEED := [0, 10, 35, 70, 115, 170] # guild reputation points (sum of daily stars) for Lv0..4; each level opens a supplier tier
const RECIPES := {
	"potion": {"wildherb": 2},
	"potion2": {"wildherb": 3, "mushroom": 1},
	"potion3": {"wildherb": 3, "scale": 1},
	"stamina": {"meat": 1, "jelly": 1},
	"stamina2": {"meat": 2, "ice": 1},
	"stamina3": {"meat": 2, "tail": 1},
	"elixir_meadow": {"jelly": 2},
	"elixir_forest": {"pelt": 1, "wildherb": 1},
	"elixir_mine": {"mushroom": 2},
	"elixir_snow": {"ice": 2},
	"elixir_dragon": {"scale": 1, "gem": 1},
	"frost": {"ice": 2},
	"armor": {"pelt": 3},
	"sword": {"ore": 3},
	"sword2": {"ore": 5, "gem": 1},
	"armor2": {"ore": 4, "pelt": 2},
	"sword3": {"scale": 3, "ore": 2}, # dragon scales pile up late, ore and gems are short
	"armor3": {"scale": 3, "ore": 3}, # ice all goes to frost crystals and shaved ice
	"ring": {"pelt": 2, "gem": 1},
	"ring2": {"gem": 2, "ice": 2},
	"ring3": {"scale": 2, "gem": 2},
	"deco_leaf": {"wildherb": 2},
	"deco_fur": {"pelt": 1},
	"deco_iron": {"ore": 2},
	"deco_gem": {"ore": 1, "gem": 1},
	"deco_ice": {"ice": 2},
	"deco_dragon": {"scale": 1},
	"doll_slime": {"jelly": 4, "wildherb": 2},
	"doll_wolf": {"pelt": 4, "meat": 1},
	"doll_golem": {"ore": 3, "gem": 2},
	"doll_yeti": {"ice": 3, "pelt": 2},
	"doll_dragon": {"scale": 2, "tail": 1},
}
# potions are job supplies: chosen when posting, sold the moment a member takes the job
# the lab: each research takes monster materials and some time, then makes members and jobs stronger for good (3 levels each)
# cost = mats x (level + 1); time = RESEARCH_TIME x (level + 1); "req" must be at least level 1 first; "pos" is its place in the tree
const RESEARCH_TIME := 240.0
const RESEARCH_MAX := 3
const RESEARCH := {
	"train": {"name": "훈련법", "desc": "길드원이 물건·술로 크는 양 +25%", "mats": {"meat": 6, "jelly": 6}, "req": "", "pos": Vector2(0, 0)},
	"tactics": {"name": "전술 교범", "desc": "의뢰 성공률 +4%", "mats": {"pelt": 6, "ore": 4}, "req": "train", "pos": Vector2(0, 1)},
	"maps": {"name": "지도 제작", "desc": "의뢰에 걸리는 시간 -10%", "mats": {"ice": 5, "gem": 3}, "req": "tactics", "pos": Vector2(0, 2)},
	"potion": {"name": "약제학", "desc": "보급 물약 효과 +30%", "mats": {"wildherb": 8, "mushroom": 4}, "req": "", "pos": Vector2(1, 0)},
	"loot": {"name": "해체술", "desc": "의뢰 전리품 +1", "mats": {"pelt": 4, "mushroom": 4}, "req": "potion", "pos": Vector2(1, 1)},
	"dragon": {"name": "용 연구", "desc": "용의 둥지 의뢰 성공률 +6%", "mats": {"scale": 3, "tail": 2}, "req": "loot", "pos": Vector2(1, 2)},
	# recruiting: the hiring board
	"contacts": {"name": "인맥", "desc": "고용 게시판 지원자 +1명", "mats": {"meat": 4, "pelt": 2}, "req": "", "pos": Vector2(4, 0)},
	"rumor": {"name": "소문", "desc": "높은 등급 지원자가 더 자주 옴", "mats": {"ore": 4, "gem": 2}, "req": "contacts", "pos": Vector2(4, 1)},
	"contract": {"name": "계약서", "desc": "고용비 -20%", "mats": {"pelt": 4, "ice": 3}, "req": "rumor", "pos": Vector2(4, 2)},
	"barracks": {"name": "막사 규율", "desc": "길드원 정원 +1", "max": 4, "mats": {"ore": 4, "pelt": 4}, "req": "contacts", "pos": Vector2(4, 3)},
	# selling: the night markup
	"markup_n": {"name": "할증 목록", "desc": "밤 할증을 붙일 수 있는 상품 +2", "mats": {"jelly": 4, "wildherb": 4}, "req": "", "pos": Vector2(5, 0)},
	"markup_pct": {"name": "밤 장사", "desc": "할증 상품이 밤에 10% 더 팔림", "mats": {"meat": 4, "gem": 2}, "req": "markup_n", "pos": Vector2(5, 1)},
	# recipe research: one level each, teaches a pub dish (then it is levelled in the 요리 tab)
	"r_pudding": {"name": "레시피: 젤리 푸딩", "desc": "호프 메뉴에 젤리 푸딩", "mats": {"jelly": 4}, "req": "", "pos": Vector2(2, 0), "max": 1, "dish": "pudding"},
	"r_stew": {"name": "레시피: 늑대고기 스튜", "desc": "호프 메뉴에 늑대고기 스튜", "mats": {"meat": 4, "wildherb": 2}, "req": "r_pudding", "pos": Vector2(2, 1), "max": 1, "dish": "stew"},
	"r_saute": {"name": "레시피: 버섯 볶음", "desc": "호프 메뉴에 버섯 볶음", "mats": {"mushroom": 4, "meat": 2}, "req": "r_stew", "pos": Vector2(2, 2), "max": 1, "dish": "saute"},
	"r_shaved": {"name": "레시피: 설원 빙수", "desc": "호프 메뉴에 설원 빙수", "mats": {"ice": 4, "jelly": 2}, "req": "r_saute", "pos": Vector2(2, 3), "max": 1, "dish": "shaved"},
	"r_steak": {"name": "레시피: 용꼬리 스테이크", "desc": "호프 메뉴에 용꼬리 스테이크", "mats": {"tail": 2, "wildherb": 4}, "req": "r_shaved", "pos": Vector2(2, 4), "max": 1, "dish": "steak"},
	"r_mead": {"name": "레시피: 벌꿀주", "desc": "호프 메뉴에 벌꿀주", "mats": {"jelly": 4}, "req": "", "pos": Vector2(3, 0), "max": 1, "dish": "mead"},
	"r_icewine": {"name": "레시피: 얼음 와인", "desc": "호프 메뉴에 얼음 와인", "mats": {"ice": 4, "gem": 1}, "req": "r_mead", "pos": Vector2(3, 1), "max": 1, "dish": "icewine"},
	"r_firebrew": {"name": "레시피: 용의 불술", "desc": "호프 메뉴에 용의 불술", "mats": {"scale": 2, "ice": 2}, "req": "r_icewine", "pos": Vector2(3, 2), "max": 1, "dish": "firebrew"},
}


static func research_max(k: String) -> int:
	return int(RESEARCH[k].get("max", RESEARCH_MAX))
static var research_lv := {} # research key -> level (static so the static odds functions can read it)


static func rlv(k: String) -> int:
	return int(research_lv.get(k, 0))


# What goes along on a job, one of each kind: a 체력 물약 (생존률), a 스테미너 물약 (걸리는 시간), the region's 엘릭서 (클리어률: answers its hazard).
const SUPPLY_BONUS := {"potion": 0.0, "potion2": 0.0, "potion3": 0.0} # the 체력 물약 tiers (they no longer add success; see DEATH_CHANCE)
const POTION_TIERS := ["potion", "potion2", "potion3"]
const STAMINA_TIERS := ["stamina", "stamina2", "stamina3"]
const STAMINA := {"stamina": 0.2, "stamina2": 0.35, "stamina3": 0.5} # share of the job's time saved
const REGION_SURVIVE := {"meadow": 0.7, "forest": 0.6, "mine": 0.5, "snow": 0.4, "dragon": 0.3} # 생존률 with no potion: farther regions kill more
const POTION_SURVIVE := {"potion": 0.2, "potion2": 0.35, "potion3": 0.5} # added to it (약제학: ×1.3 a level), up to 95%
const REGION_FAR := {"meadow": 1.0, "forest": 1.1, "mine": 1.2, "snow": 1.35, "dragon": 1.5}    # × the job's time: farther regions take longer
# Each region's own danger and the kit that answers it (one unit per run, from the warehouse, then the shelf).
const HAZARD := {"meadow": "elixir_meadow", "forest": "elixir_forest", "mine": "elixir_mine", "snow": "elixir_snow", "dragon": "elixir_dragon"}
const HAZARD_NAMES := {"meadow": "독", "forest": "출혈", "mine": "어둠", "snow": "냉기", "dragon": "화염"}
const HAZARD_PENALTY := 0.15 # success lost without the kit
const HAZARD_DEATH := 1.5    # death risk × this without the kit
# A serious injury (critical) kills this often, by the potion sent along; 약제학 research makes potions save more.
const CRAFT_TIME := 4.0
# bounty jobs: a client pays reward = power x count x REWARD_PER_POWER; you set the bounty the mercenary gets
# and keep the rest. A bounty below the fair share (FAIR_SHARE of the reward) draws fewer takers.
const MONSTERS := {
	"slime": {"name": "슬라임", "region": "meadow", "power": 1, "count": [20, 60]},
	"rat": {"name": "들쥐", "region": "meadow", "power": 1, "count": [30, 100]},
	"wolf": {"name": "늑대", "region": "forest", "power": 2, "count": [30, 100]},
	"goblin": {"name": "고블린", "region": "forest", "power": 3, "count": [10, 50]},
	"kobold": {"name": "코볼트", "region": "mine", "power": 4, "count": [10, 40]},
	"golem": {"name": "바위 골렘", "region": "mine", "power": 12, "count": [2, 8]},
	"icewolf": {"name": "얼음 늑대", "region": "snow", "power": 6, "count": [10, 30]},
	"yeti": {"name": "설인", "region": "snow", "power": 20, "count": [2, 6]},
	"wyvern": {"name": "와이번", "region": "dragon", "power": 60, "count": [1, 4]},
	"dragon": {"name": "레드 드래곤", "region": "dragon", "power": 400, "count": [1, 1]},
	# deep areas: open when the region reaches grade B
	"slime_king": {"name": "킹 슬라임", "region": "meadow", "power": 15, "count": [1, 3], "deep": true},
	"wolf_alpha": {"name": "늑대 우두머리", "region": "forest", "power": 25, "count": [1, 3], "deep": true},
	"goblin_chief": {"name": "고블린 족장", "region": "forest", "power": 30, "count": [1, 2], "deep": true},
	"mine_wyrm": {"name": "광산 웜", "region": "mine", "power": 40, "count": [1, 2], "deep": true},
	"frost_giant": {"name": "서리 거인", "region": "snow", "power": 80, "count": [1, 2], "deep": true},
	"elder_dragon": {"name": "고룡", "region": "dragon", "power": 1000, "count": [1, 1], "deep": true},
}
# conquest: finished bounties fill a region's progress; 100% = next grade (D C B A S)
const GRADES := ["D", "C", "B", "A", "S"]
# a region opens once every region it needs is at its "need" grade (index in GRADES) and the unlock price is paid
const DEEP_GRADE := 2   # B opens the region's deep area (stronger bounties)
const DEEP_NAMES := {"meadow": "초원 지하 동굴", "forest": "숲 깊은 곳", "mine": "광산 최하층", "snow": "설산 정상",
	"dragon": "고룡의 둥지"}
# random day-long events, rolled when a day starts
# Seasons and weather (2026-12-11): a season lasts SEASON_DAYS days; each day rolls one weather from its season,
# and maybe one event that fits (no buttons, no timers: it simply runs that day, and its effects are mild).
const SEASON_DAYS := 14
const SEASON_NAMES := ["봄", "여름", "가을", "겨울"]
const WEATHER_NAMES := {"sun": "맑음", "rain": "비", "heat": "폭염", "wind": "바람", "snow": "눈"}
const SEASON_WEATHER := [{"sun": 5, "rain": 3, "wind": 1}, {"sun": 4, "heat": 3, "rain": 2}, {"sun": 4, "wind": 3, "rain": 2}, {"sun": 3, "snow": 4, "wind": 1}]
const EVENT_SELL := 0.25      # buy chance + this for the goods an event favours
const EVENT_CROWD := 1.25     # 축제: visitors come this much more often
const EVENT_MERCHANT := 1.5   # 상인 행렬: loot sellers × this
const EVENT_SURGE := 1.3      # 몬스터 범람: that region's rewards × this
const EVENT_PUB := 1.25       # 빗속 호프: pub guests × this
const EVENT_POUR := 1.2       # 폭염 장사: drinks ordered this much faster
const EVENT_DISH := 1.1       # 수확제: food (not drinks) price × this
# season / weather: where it can happen ([] = any); chance: of happening on a day that fits; sells: goods favoured
const EVENTS := {
	"flower": {"icon": "★", "name": "꽃축제", "desc": "약초·연고·해독제가 잘 팔림", "season": [0], "weather": ["sun"], "chance": 0.35, "sells": ["herb", "salve", "antidote"]},
	"rainpub": {"icon": "★", "name": "빗속 호프", "desc": "호프 손님이 늘어남", "season": [], "weather": ["rain"], "chance": 0.5},
	"heat": {"icon": "★", "name": "폭염 장사", "desc": "호프 술 주문이 빨라짐", "season": [1], "weather": ["heat"], "chance": 0.6},
	"harvest": {"icon": "★", "name": "수확제", "desc": "요리 값이 오름", "season": [2], "weather": ["sun", "wind"], "chance": 0.35},
	"firstsnow": {"icon": "★", "name": "첫눈 장터", "desc": "텐트·횃불·서리 결정이 잘 팔림", "season": [3], "weather": ["snow"], "chance": 0.5, "sells": ["tent", "tent2", "torch", "frost"]},
	"festival": {"icon": "★", "name": "축제", "desc": "모험가가 조금 더 자주 옴", "season": [], "weather": ["sun"], "chance": 0.12},
	"caravan": {"icon": "★", "name": "상인 행렬", "desc": "전리품 상인이 더 옴", "season": [], "weather": ["wind"], "chance": 0.4},
	"surge": {"icon": "★", "name": "몬스터 범람", "desc": "%s 의뢰금이 오름", "season": [], "weather": ["rain", "snow"], "chance": 0.15},
	# a region's own grand event: possible once all its relics are in; a festival, a caravan and a surge there at once
	"relic_meadow": {"icon": "★", "name": "초원 대축제", "desc": "축제 + 상인 행렬 + 초원 의뢰금", "season": [], "weather": ["sun"], "chance": 0.15, "region": "meadow", "as": ["festival", "caravan", "surge"]},
	"relic_forest": {"icon": "★", "name": "숲의 사냥제", "desc": "축제 + 상인 행렬 + 숲 의뢰금", "season": [], "weather": ["sun"], "chance": 0.15, "region": "forest", "as": ["festival", "caravan", "surge"]},
	"relic_mine": {"icon": "★", "name": "광부의 날", "desc": "축제 + 상인 행렬 + 광산 의뢰금", "season": [], "weather": ["sun"], "chance": 0.15, "region": "mine", "as": ["festival", "caravan", "surge"]},
	"relic_snow": {"icon": "★", "name": "설원 등불제", "desc": "축제 + 상인 행렬 + 설산 의뢰금", "season": [], "weather": ["sun"], "chance": 0.15, "region": "snow", "as": ["festival", "caravan", "surge"]},
	"relic_dragon": {"icon": "★", "name": "용사의 개선식", "desc": "축제 + 상인 행렬 + 용의 둥지 의뢰금", "season": [], "weather": ["sun"], "chance": 0.15, "region": "dragon", "as": ["festival", "caravan", "surge"]},
}
# hall of fame: a monster hunted RELIC_HUNTS times once its region is at the top grade is wiped out for good;
# its job is gone and a relic with a small lasting bonus goes up in the hall
# one or two lines of the client's story on each wanted poster (shown on the job card)
const JOB_STORY := { # the client's own words, shown in quotes on the request card
	"slime": "밭고랑마다 슬라임이 번져서 씨를 못 뿌려요. 좀 치워 주세요!",
	"rat": "곡식 창고에 들쥐 떼가 들끓어요. 겨울 양식 좀 지켜 주세요!",
	"slime_king": "슬라임들이 뭉쳐서 집채만 한 왕이 됐어요. 우물이 위험해요!",
	"wolf": "숲길에 늑대 떼가 나와요. 길 좀 열어 주세요!",
	"goblin": "고블린들이 오두막을 털어 갔어요. 혼쭐 좀 내 주세요!",
	"wolf_alpha": "잿빛 우두머리만 잡으면 늑대 떼가 흩어질 거예요. 부탁해요!",
	"goblin_chief": "고블린 족장이 마을을 칠 준비를 해요. 먼저 막아 주세요!",
	"kobold": "갱도에 코볼트가 둥지를 틀었어요. 일을 할 수가 없어요!",
	"golem": "바위 골렘이 갱도 입구를 막고 있어요. 치워 주세요!",
	"mine_wyrm": "웜이 광산 굴을 무너뜨리고 있어요. 제발 도와주세요!",
	"icewolf": "얼음 늑대들이 산길 수레를 습격해요. 호위 좀 해 주세요!",
	"yeti": "설인 때문에 아무도 고개를 못 넘어요. 쫓아내 주세요!",
	"frost_giant": "서리 거인 때문에 골짜기가 다 얼었어요. 살려 주세요!",
	"wyvern": "와이번이 가축을 채 가요. 목장이 텅 비었어요!",
	"dragon": "붉은 용이 깨어났어요. 왕국이 현상금을 걸었습니다!",
	"elder_dragon": "전설의 고룡이 눈을 떴어요. 길드의 이름을 걸어 주세요!",
}


static func job_story(j: Dictionary) -> String:
	return JOB_STORY.get(j["monster"], "")


const RELIC_HUNTS := 15
# 트로피 (achievements, shown with the relics in the 창고 tab's [트로피]): a lifetime record reaching each step gives one,
# +TROPHY_BONUS each to that line of work. Steps from the 40-day bots (2026-12-11): gold around day 35~40. Guild rank trophies ("rank_1" = E … "rank_5" = A) are keepsakes only.
const TROPHY_KINDS := {
	"shop": {"name": "판매", "rec": "sold", "need": [500, 1500, 3500], "desc": "구매 확률 +5%"},
	"pub": {"name": "호프", "rec": "pub", "need": [100, 300, 700], "desc": "술값 +5%"},
	"dish": {"name": "요리", "rec": "dish", "need": [50, 150, 300], "desc": "요리 값 +5%"},
	"craft": {"name": "제작", "rec": "craft", "need": [100, 400, 900], "desc": "제작 시간 -5%"},
	"inn": {"name": "여관", "rec": "inn", "need": [10, 40, 100], "desc": "숙박비 +5%"},
}
const TROPHY_TIERS := ["동", "은", "금"]
const TROPHY_BONUS := 0.05
const RELIC_BONUS := 0.05 # per relic of a kind
const RELIC_KINDS := {"visit": "손님 +5%", "pub": "호프 손님 +5%", "fee": "명예 +5%", "loot": "전리품 매입가 -5%"}
const RELICS := {"slime": "pub", "rat": "visit", "slime_king": "fee", "wolf": "loot", "goblin": "visit", "wolf_alpha": "fee",
	"goblin_chief": "pub", "kobold": "loot", "golem": "fee", "mine_wyrm": "visit", "icewolf": "pub", "yeti": "loot",
	"frost_giant": "fee", "wyvern": "visit", "dragon": "fee", "elder_dragon": "pub"}
# garrisons: a top-grade region asks for regular deliveries; switched on, a cart takes them from the warehouse every few days
const GARRISON := {
	"meadow": [{"product": "bread", "qty": 12, "every": 1}, {"product": "potion", "qty": 8, "every": 2}, {"product": "antidote", "qty": 6, "every": 2}],
	"forest": [{"product": "salve", "qty": 8, "every": 2}, {"product": "armor", "qty": 2, "every": 3}, {"product": "ring", "qty": 2, "every": 3}],
	"mine": [{"product": "torch", "qty": 10, "every": 2}, {"product": "sword", "qty": 2, "every": 3}, {"product": "armor2", "qty": 1, "every": 3}],
	"snow": [{"product": "tent", "qty": 3, "every": 2}, {"product": "frost", "qty": 4, "every": 2}, {"product": "ring2", "qty": 1, "every": 3}],
	"dragon": [{"product": "stamina2", "qty": 6, "every": 2}, {"product": "elixir_dragon", "qty": 2, "every": 3}, {"product": "ring3", "qty": 1, "every": 4}],
}

# events no longer just happen: the guild pays to hold one, for a day; one at a time; price grows with the guild rank
const MERCHANT_CHANCE := 0.12 # share of normal visitors who come to sell loot instead (caravan: 0.5)
# mercenaries: a roster that takes the board's bounties; rank F..S, stats grow with rank
const MERC_RANKS := ["F", "E", "D", "C", "B", "A", "S"]
const MERC_GROWTH := 1.7      # hp and attack x this per rank
# every region has the same small tree; one point per grade it has climbed (D->S = 4), six nodes
const REGION_NODES := {
	"visit": {"name": "모험가 방문 +10%", "desc": "손님이 더 자주 오고, 이 지역 전리품 상인이 더 자주 옴", "parent": "", "grade": 0},
	"fee": {"name": "명예 +15%", "desc": "이 지역 의뢰 명예 +15%", "parent": "visit", "grade": 0},
	"loot": {"name": "전리품 +1개", "desc": "이 지역에서 돌아오는 길드원이 전리품을 1개 더 가져옴", "parent": "fee", "grade": 0},
	"cheap": {"name": "재료 매입가 -30%", "desc": "이 지역 전리품을 30% 싸게 삼", "parent": "visit", "grade": 0},
	"recruit": {"name": "지원자 +1명", "desc": "이 지역 길드원 지원자 1명이 바로 옴", "parent": "cheap", "grade": 0},
	# 개척: bought with this region's 개척 증표 from garrison deliveries, after S
	"dev_cart": {"name": "납품 수레 빠르게", "desc": "이 지역 주둔지 납품이 하루 빨리 감", "parent": "", "grade": 4, "tokens": 10},
	"dev_visit": {"name": "손님 +20%", "desc": "이 지역 모험가가 더 자주 옴", "parent": "dev_cart", "grade": 4, "tokens": 20},
	"dev_loot": {"name": "전리품 +1개", "desc": "이 지역 의뢰 전리품 1개 더", "parent": "dev_visit", "grade": 4, "tokens": 40},
	"dev_fee": {"name": "명예 +20%", "desc": "이 지역 의뢰 명예 +20%", "parent": "dev_loot", "grade": 4, "tokens": 60},
	"dev_relic": {"name": "유물 효과 2배", "desc": "이 지역 유물 효과 2배", "parent": "dev_fee", "grade": 4, "tokens": 80},
}
const GARRISON_MIN_RANK := 5 # only A and S members can be sent to a garrison
const GARRISON_MAX := 3      # members per garrison; each one opens one delivery
# 지부: a garrison is a small guild of its own. Its members sell what the carts bring and hunt the region by themselves.
const BRANCH_RANKS := ["F", "E", "D", "C", "B", "A"]
const BRANCH_NEED := [{"sold": 30, "hunts": 6}, {"sold": 80, "hunts": 15}, {"sold": 160, "hunts": 30}, {"sold": 300, "hunts": 50}, {"sold": 500, "hunts": 80}] # to leave rank i
const BRANCH_CAP := [1, 2, 2, 3, 3, 3] # members by branch rank
const BRANCH_SELL := 12.0    # seconds per sale with one member
const BRANCH_MARKUP := 1.5   # branches sell at this × the shelf price
const BRANCH_HUNT := 150.0   # seconds per hunt with one member
const BRANCH_HONOR := 0.5    # share of a posted job's 명예 a branch hunt brings
const BRANCH_GOAL := 2       # branches the top guild rank asks for
const BRANCH_TINT := {"meadow": Color(1, 1, 1), "forest": Color(0.6, 0.75, 0.65), "mine": Color(0.78, 0.72, 0.66), "snow": Color(0.88, 0.95, 1.0), "dragon": Color(1.0, 0.62, 0.5)}
const BRANCH_X0 := 200.0     # the branch lodge on its own screen
const BRANCH_X1 := 520.0
const RESULT_NAMES := {"great": "대성공", "success": "성공", "half": "절반 성공", "fail": "실패", "critical": "실패"} # critical is only the death roll's band now
const MERC_REST := 120.0      # seconds a mercenary rests after failing a job
const MERC_NAMES := ["레온", "미라", "카일", "세라", "도윤", "에린", "바크", "루나", "가렌", "티아", "오웬", "하나",
	"브람", "시엘", "케인", "노아", "릴리", "단테", "소라", "볼크"]
const RECRUITS := {"meadow": [0, 0, 1, 1], "forest": [2, 2], "mine": [3, 3], "snow": [4, 4], "dragon": [5, 5]} # ranks joining on unlock
# emergency quests: a sudden horde in a region, pinned "!!" on the map
const REWARD_PER_POWER := 1.0 # the job's worth: bounties are a share of it, 명예 is all of it
const FAIR_SHARE := 0.6
# what the bounty step (적음 -1 / 중간 0 / 많음 +1) changes besides the success chance (+-8 %):
const BOUNTY_DEATH := 0.7  # death chance x1.7 on a mean bounty, x0.3 on a generous one
const BOUNTY_HONOR := 0.25 # 명예 brought back -25 % / +25 %; loot is one bundle fewer / more
const HIRE_EVERY := DAY_LENGTH / 3.0 # the hiring board is redrawn three times a day
const HIRE_ODDS := [60.0, 25.0, 10.0, 4.0, 1.0] # F E D C B applicants
const HIRE_COST := [50, 150, 350, 750, 1500, 2500, 4000] # gold, by rank (halved 2026-12-11, hiring under review)
const REVIVE_COST := [300, 500, 800, 1300, 2000, 3000, 4000] # 명예, by rank
const FORGE_STEP := 3         # reinforcement levels (+n) each forge level allows per piece
const SPD_TIER := [0.0, 0.10, 0.20, 0.35] # 공속 from the trinket tier worn
const FORGE_SPD := 0.05      # 공속 per trinket reinforcement
const FORGE_GROW := 5         # % attack (weapon) or hp (armour) per reinforcement
const PER_MONSTER := 1         # one job per monster: "고블린 토벌"
const BOARD_COLS := 4 # one board page is 4 × 4 cells; slot = page * BOARD_PAGE + x + y * BOARD_COLS (old 3×2 saves re-fit on load)
const BOARD_ROWS := 4
const BOARD_PAGE := BOARD_COLS * BOARD_ROWS
const BOARD_PAGES := 4 # 현상금 1..4: each 게시판 확장 adds a page
# poster paper size (cells, each cell is one full poster): swarms 1×1, lone brutes and deep bosses 2×1, the great bosses 2×2
const POSTER_SHAPES := [Vector2i(1, 1), Vector2i(2, 2), Vector2i(2, 3)] # 2026-12-11: 1×1 · 2×2 · 2×3 (tall wanted sheet)
const BOARD_SLOTS := BOARD_PAGE * BOARD_PAGES
const BOARD_APPEAL := 0.1 # take chance per 게시판 매력도 level
const BOARD_SHOWN := 3         # posters drawn on the board in the shop; the rest show as "+N"
const SCRIBE_REFUND := 400    # honor back for a 길드 서기 bought before it was dropped
const JOB_OFFER_EVERY := [120.0, 120.0, 96.0, 80.0, 68.0, 68.0] # seconds between new client requests, by guild rank: a known guild gets more work
const BOARD := Rect2(202, 498, 60, 36) # 1층 wanted board on the back wall
const GATE_X := 24.0          # outside, left of the guild: a portal opens here for whoever is off to (or back from) a dungeon
const PORTAL := Vector2(GATE_X, STAND_Y)
var portal_t := 0.0           # seconds the portal stays open
var warps := []               # {sprite, left, t}: someone being pulled into the portal
# map: req = regions that must be open first; loot is weights; items = how many things one visitor buys
const REGIONS := {
	"meadow": {"name": "초원", "desc": "길드 앞마당처럼 가까운 들판.\n슬라임과 들쥐가 풀숲에 숨어 있다.", "req": [], "unlock": 0, "visitor": "초보 모험가",
		"loot": {"wildherb": 1, "jelly": 2}, "items": [2, 4],
		"pos": Vector2(70, 75)},
	"forest": {"name": "어둠의 숲", "desc": "한낮에도 해가 들지 않는 깊은 숲.\n길을 잃으면 짐승의 밥이 된다.", "req": ["meadow"], "need": 1, "unlock": 250, "visitor": "레인저",
		"loot": {"wildherb": 2, "pelt": 2, "meat": 2}, "items": [3, 5],
		"pos": Vector2(220, 30)},
	"mine": {"name": "버려진 광산", "desc": "드워프가 떠난 뒤 버려진 갱도.\n어둠 속에 원석과 무언가가 남아 있다.", "req": ["meadow"], "need": 2, "unlock": 600, "visitor": "드워프",
		"loot": {"ore": 3, "gem": 2, "mushroom": 2}, "items": [3, 5],
		"pos": Vector2(220, 120)},
	"snow": {"name": "설산", "desc": "일 년 내내 눈보라가 치는 봉우리.\n추위를 견딘 자만 정상을 본다.", "req": ["mine"], "need": 1, "unlock": 1000, "visitor": "설원 탐험가",
		"loot": {"ice": 3, "pelt": 1, "jelly": 1}, "items": [3, 6],
		"pos": Vector2(380, 120)},
	"dragon": {"name": "용의 둥지", "desc": "불길이 꺼지지 않는 화산 분화구.\n용이 잠든 곳, 길드의 마지막 시험.", "req": ["forest", "snow"], "need": 1, "unlock": 2000,
		"visitor": "용사 파티",
		"loot": {"scale": 1, "gem": 2, "tail": 1}, "items": [5, 7], "pos": Vector2(530, 75)},
}
# visitor type -> spawn weight by day / by night
const TYPE_WEIGHTS := {
	"day": {"normal": 60, "regular": 22, "hurry": 15, "thief": 3, "drunk": 0},
	"night": {"normal": 40, "regular": 5, "hurry": 0, "thief": 40, "drunk": 15},
}
# hour -> sky color, interpolated
const SKY := [
	[0.0, Color(0.06, 0.08, 0.18)], [5.0, Color(0.06, 0.08, 0.18)], [7.0, Color(0.95, 0.7, 0.55)],
	[9.0, Color(0.55, 0.78, 0.97)], [17.0, Color(0.55, 0.78, 0.97)], [19.0, Color(0.98, 0.55, 0.35)],
	[21.0, Color(0.06, 0.08, 0.18)], [24.0, Color(0.06, 0.08, 0.18)],
]

var upgrades := {
	"fridge": {"label": "연금실", "desc": "물약·엘릭서 제작, 전리품으로 연구 (연금실 탭)", "base": 150.0, "mult": 1.0, "max": 1, "level": 0},
	"freezer": {"label": "얼음 상자", "desc": "서리 결정 판매", "base": 1000.0, "mult": 1.0, "max": 1, "level": 0},
	"shelf": {"label": "진열대", "desc": "블록당 진열 +1", "base": 40.0, "mult": 1.5, "max": 99, "level": 0},
	"ad": {"label": "길드 게시판 홍보", "desc": "모험가가 더 자주 옴", "base": 30.0, "mult": 1.35, "max": 99, "level": 0},
	"workshop": {"label": "공방", "desc": "전리품으로 고급품 제작", "base": 300.0, "mult": 1.0, "max": 1, "level": 0},
	"rack": {"label": "무기 거치대", "desc": "무기·갑옷 판매 (길드원 전용)", "base": 800.0, "mult": 1.0, "max": 1, "level": 0},
	"crystal": {"label": "감시 수정구", "desc": "도둑 절반이 들켜서 빈손으로 달아남", "base": 120.0, "mult": 1.0, "max": 1, "level": 0},
	"guard": {"label": "경비 기사", "desc": "도둑을 알아서 잡고(+5G) 취객을 내보냄", "base": 600.0, "mult": 1.0, "max": 1, "level": 0},
	"supplier": {"label": "거래처 확장", "desc": "발주 품목 추가 (횃불·밧줄 → 해독제 → 지도 → 텐트), 길드 평가점수로도 열림", "base": 100.0, "mult": 2.5, "max": 4, "level": 0},
	"scanner": {"label": "마법 주판", "desc": "접수 +0.2/초", "base": 60.0, "mult": 1.3, "max": 99, "level": 0},
	"parttime": {"label": "견습 접수원", "desc": "접수 +1/초", "base": 800.0, "mult": 1.6, "max": 99, "level": 0},
	"selfcheck": {"label": "접수 골렘", "desc": "모험가가 알아서 계산", "base": 4000.0, "mult": 3.0, "max": 3, "level": 0},
	"pub": {"label": "호프 개장", "desc": "2층에 호프: 손님이 입장료와 술값을 냄, 맥주를 배움", "base": 0.0, "mult": 1.0, "max": 1, "level": 0},
	"pub_tables": {"label": "테이블 추가", "desc": "호프 탁자 +1 (최대 4)", "base": 300.0, "mult": 2.0, "max": 3, "level": 0},
	"pub_chairs": {"label": "의자 추가", "desc": "탁자마다 좌석 +1 (최대 2인)", "base": 400.0, "mult": 2.5, "max": 1, "level": 0},
	"pub_snack": {"label": "안주 메뉴", "desc": "주문마다 +2G", "base": 250.0, "mult": 1.0, "max": 1, "level": 0},
	"pub_bard": {"label": "음유시인", "desc": "호프 손님 증가, 더 오래 머묾", "base": 2500.0, "mult": 1.0, "max": 1, "level": 0},
	"pub_tap": {"label": "맥주통 꼭지", "desc": "서빙 빨라짐", "base": 200.0, "mult": 1.5, "max": 3, "level": 0},
	"pub_sets": {"label": "세트 메뉴판", "desc": "세트 칸 +1", "base": 600.0, "mult": 2.5, "max": 3, "level": 0},
	"toilet": {"label": "휴지통", "desc": "호프 손님이 휴지를 절반만 버림", "base": 1500.0, "mult": 1.0, "max": 1, "level": 0},
	"cleaner": {"label": "청소부", "desc": "얼룩과 휴지를 치움 (단계마다 빨라짐)", "base": 150.0, "mult": 2.0, "max": 3, "level": 0},
	"candle": {"label": "향초", "desc": "얼룩이 청결도를 절반만 깎음", "base": 1200.0, "mult": 1.0, "max": 1, "level": 0},
	"craftsman": {"label": "장인의 손길", "desc": "상급품 제작에 품질 ★2·★3 (명품 2배 값), 단계마다 명품 확률 ↑", "base": 600.0, "mult": 2.5, "max": 3, "level": 0},
	"signature": {"label": "길드 명물", "desc": "상급품 하나를 명물로: 가격 +30%, 찾는 손님이 옴", "base": 1000.0, "mult": 1.0, "max": 1, "level": 0},
	"sets": {"label": "지역 세트 진열", "desc": "한 진열대에 같은 지역 상급품 2·3종 → 매력 +20%·+40%", "base": 300.0, "mult": 1.0, "max": 1, "level": 0},
	"appraiser": {"label": "감정사", "desc": "전리품 매입가 -10%", "base": 200.0, "mult": 2.0, "max": 3, "level": 0},
	"showcase": {"label": "상급품 진열장", "desc": "선반 하나 추가: 상급품과 새 물건을 놓을 자리", "base": 1200.0, "mult": 1.0, "max": 1, "level": 0},
	"board_size": {"label": "게시판 확장", "desc": "게시판 한 장 더 (현상금 2 → 현상금 4)", "base": 300.0, "mult": 3.0, "max": 3, "level": 0},
	"board_appeal": {"label": "게시판 매력도", "desc": "길드원이 의뢰를 받을 확률 +10%", "base": 400.0, "mult": 2.5, "max": 3, "level": 0},
	"inn": {"label": "다락방", "desc": "2층 왼쪽에 여관: 하루 마감 때 침대마다 (8G + 방 매력도)를 받음", "base": 400.0, "mult": 1.0, "max": 1, "level": 0},
	"inn_rooms": {"label": "여관 확장", "desc": "여관 방 +1 (방2 → 방3)", "base": 800.0, "mult": 2.5, "max": 2, "level": 0},
	"forge": {"label": "대장간", "desc": "의뢰를 마친 길드원이 철광석으로 장비를 강화하고 삯을 냄 (단계마다 +3강까지)", "base": 1500.0, "mult": 2.5, "max": 3, "level": 0},
}
var wallet := START_WALLET:
	set(v): # the day's receipt counts every gold in and out (today has the keys once a day has started)
		if today.has("in"):
			if v > wallet:
				today["in"] += v - wallet
			else:
				today["out"] += wallet - v
		wallet = v
var stock := {}    # product -> units on display (mirror of the blocks, see _recount)
var backroom := {} # product -> units delivered, not shelved yet
var orders: Array = [] # {product, t}
var sold_total := {}       # product -> units sold over the whole game
var stats := {"sales": 0, "served": 0, "missed": 0, "stolen": 0, "caught": 0}
var game_time := START_TIME
var missions_paid := 0
var next_due_day := 1 + PAY_EVERY
var hunts := {}           # monster -> jobs done (won)
var relics := []          # monsters wiped out for good (hall of fame), in order
var records := {"sold": 0, "pub": 0, "dish": 0, "craft": 0, "inn": 0} # lifetime counts for the trophies
var trophies := []        # trophies won, in order: "shop_1" … "inn_3", "rank_1" … "rank_5"
var garrison := {}        # "region:index" -> day of the next delivery, for the deliveries switched on
var tokens := {}          # region -> 개척 증표 earned from its garrison deliveries
var branches := {}        # region -> {lv, sold, hunts, stock: {product: n}, sell_t, hunt_t, day: {gold, honor, loot}}
var view := ""            # which guild the screen shows: "" = the main guild, else a branch's region (not saved)
var branch_walkers: Array = [] # visitors on the branch screen {x, sprite, back} (only for show, not saved)
var name_rect := Rect2()  # the guild name in the top band: tap to switch screens
var gold_icon_pos := Vector2.ZERO # centre of the header's gold icon, in main's canvas coords
var furniture := {}        # furniture key -> pieces made and not placed in a room
var inn_rooms := [{"blocks": []}, {"blocks": []}, {"blocks": []}] # 방1..방3: {"blocks": [{"key", "x", "y"}]} (only inn_room_count() are open)
var honor := 0:             # 명예: earned by finished bounties, spent on research
	set(v):
		if today.has("hon") and v > honor:
			today["hon"] += v - honor
		honor = v
var researching := {}      # {"key", "t"}: what the lab is working on and the seconds left
var audit := {"sold": 0, "jobs": 0, "pub": 0, "clean_sum": 0, "days": 0} # counted since the last promotion, for the inspector
var next_audit_day := 1 + AUDIT_EVERY
var rank_help_rect := Rect2() # the "?" next to the guild name (set while drawing)
var last_audit := {}        # the inspector's last verdict, for the panel: {"day", "passed", "seen": {...}}
var guild_name := "모험가 길드" # shown in the panel header
var game_over := false
var unlocked_regions: Array = ["meadow"]
var job_offers: Array = [] # client requests not posted yet {id, monster, count, reward}
var jobs: Array = []       # on the board {id, monster, count, reward, bounty, state: posted|taken|returning, t, sprite}
var jobs_version := 0      # bumped when job_offers or jobs change, so the panel rebuilds
var next_job_id := 0
var job_offer_timer := 5.0
var dirt: Array = []        # stains {x, y, kind: foot|mud|spill}; y is the floor line they sit on
var toilet_dirt := 0.0     # rises with each use; TOILET_GROSS and guests give up
var cleaner := {"pos": Vector2(250, STAND_Y), "path": [], "state": "idle", "t": 0.0, "spot": null}
var region_progress := {}  # region -> {grade: 0..4 (index in GRADES), pct: 0..100}
var deep_regions: Array = [] # regions whose deep area is open
var event := {}            # today's event {kind, region, end_time}, or empty
var weather := "sun"       # today's weather (saved)
var weather_day := -1      # the day the weather was rolled for
var event_seen := {}       # kind (or "night_<kind>") -> times it happened, for the 행사 tab
var grade_version := 0     # bumped on every grade-up; last_grade_up says which
var last_grade_up := {}    # {region, grade}
var game_cleared := false  # the guild reached its top rank (A), which asks for 용의 둥지 at S
var toasts := []           # right side, under the clock: small alerts that slide in and out [{text, icon, hero, t}]
const TOAST_TIME := 4.0
var mercs: Array = []       # roster {id, name, sprite, rank, hp, atk, exp, state: idle|visit|job|rest, rest_t}
var next_merc_id := 0
var fallen: Array = []      # members lost on a hunt: {name, sprite, rank, day, monster}, shown in the 길드원 records
var learned_recipes: Array = [] # upgraded goods whose recipe is known
var recipe_frags := {}      # upgraded good -> fragments found so far
var premium := {}           # upgraded good -> [★2 units, ★3 units] made by the craftsman and not sold yet
var signature := ""         # the guild's signature good (needs the 길드 명물 upgrade)
var region_nodes := {}      # region -> node keys bought in its tree
var carts: Array = []       # garrison delivery carts on the street heading for the gate {x}
var applicants: Array = []  # ranks waiting for a free member place (old saves; new ones go to hire_pool)
var hire_pool: Array = []   # the hiring board: {rank, cost}
var hire_t := 0.0
var materials := {}        # material -> count in the warehouse
var craft_settings := {}   # product -> {auto, prio 1..5, dir: +1/-1 for the next tap}
const CRAFT_CAP := 12       # the workshop stops making a good once this many are in stock (shelf + warehouse)
var crafting := {"product": "", "t": 0.0} # the smith at the anvil: weapons, armour, trinkets
var brewing := {"product": "", "t": 0.0}  # the alchemist at the bench: potions and everything else
var reputation := 0        # sum of every closed day's stars
var sold_all := {}         # product -> [units, gold] since the start, for the best-seller list
var gps_samples: Array = [] # stats.sales once a real second, last 60 (gold per second)
var gps_t := 0.0
var dishes := {}           # dish -> {level: 0 = not learned, on: on the menu}
var order_settings := {}   # product -> {auto}: reorder one box once shelf and warehouse are both empty
var auto_order_t := 1.0
var today := {}            # running day's ledger: {day, wallet, stats, sold: {product: [n, gold]}, extra: {label: gold}}
var receipts: Array = []   # closed days, oldest first
var receipts_unread := 0
var sprites := {}          # sprite name -> Texture2D
var props := {}            # art/props/<name>.png and art/items/<product>.png (items may be missing) -> Texture2D
var building := {}         # art/building/<name>.png: wall, floor, roof tiles and street scenery
var displays := {}        # slot id ("shelf0", ...) -> {blocks: [{key, x, y, units, discount}], style}; only displayed goods sell

# visitors: {x, target, type, state, items: [{key, name, price, done}], color, patience, timer, msg}
# states: queue/walk/scan (buying), sad (leaves empty-handed), steal/flee (thief), loiter (drunk), leave
var customers: Array = []
var stations: Array = []  # {x, spot, customer, acc}; index 0 is your desk
var place_t := {} # things just put down (slot:<id>, upg:<key>, board) -> seconds left of their little bounce
var popups: Array = []    # {text, pos, t}
var spawn_timer := 2.0
var save_timer := 5.0
var stocker := {"x": STOCKER_HOME, "target": STOCKER_HOME, "state": "idle", "product": "", "carry": 0, "block": null}
var guard_x := GUARD_POST
var clerk_bounce := 0.0
var dragging := false
var drag_offset := Vector2i()
var counter_rect := DESK.grow(6)

var info_label: Label
var due_label: Label
var notice_label: Label # (hidden) the old text notices; the chips below replace it
var chip_box: HBoxContainer # bottom-left: bordered icon chips (jobs, urgent, pay day, event, receipts); a tap jumps there
var chip_sig := ""
var letter: Control # the pay-day letter: opens from the D-n chip, any tap closes it
var title_label: Label
var panel # panel.gd instance
var over_box: Control


const PRICE_SCALE := 0.5 # upgrades got dearer while bounties paid the guild; now the guild pays them
static func cost(u: Dictionary) -> float:
	return floor(u["base"] * PRICE_SCALE * pow(u["mult"], u["level"]))


static func day_of(t: float) -> int:
	return int(floor((t - DAY_LENGTH * DAY_START_HOUR / 24.0) / DAY_LENGTH)) + 1


static func hour_of(t: float) -> float:
	return fmod(t, DAY_LENGTH) / DAY_LENGTH * 24.0


static func payment(paid: int) -> int:
	return 100 if paid == 0 else int(round(150.0 * pow(1.4, paid))) # 100, 210, 294, 412, 576…: due every week (first week eased, 2026-12-11)


static func sky_color(hour: float) -> Color:
	for i in SKY.size() - 1:
		if hour <= SKY[i + 1][0]:
			return SKY[i][1].lerp(SKY[i + 1][1], (hour - SKY[i][0]) / (SKY[i + 1][0] - SKY[i][0]))
	return SKY[-1][1]



# r in [0, 1) picks a key with probability proportional to its weight.
static func weighted_pick(weights: Dictionary, r: float) -> String:
	var total := 0.0
	for k in weights:
		total += weights[k]
	var acc := 0.0
	for k in weights:
		acc += weights[k]
		if r * total < acc:
			return k
	return weights.keys()[-1]


static func can_unlock(req: Array, open: Array) -> bool:
	return req.all(func(r): return r in open)



# Takes the recipe's materials if all are there; returns whether it did.
static func try_consume(mats: Dictionary, recipe: Dictionary) -> bool:
	for m in recipe:
		if mats.get(m, 0) < recipe[m]:
			return false
	for m in recipe:
		mats[m] -= recipe[m]
	return true


# Day rating 1..5: half the goal, the goal, few empty-handed visitors (1 in 10 at most), a clean guild.
static func rep_level_of(points: int) -> int:
	return REP_NEED.filter(func(n): return points >= n).size() - 1


func rep_level() -> int:
	return rep_level_of(reputation)


func day_goal() -> int:
	return DAY_GOALS[rep_level()]


func rank_name() -> String:
	return GUILD_RANKS[rep_level()]


# Can this upgrade be bought at the current guild rank? (owned levels always stay)
func upgrade_open(key: String) -> bool:
	return rep_level() >= UPGRADE_REP.get(key, 0)


# Labels of the facilities a rank opens, for the rank-up banner.
func rank_unlocks(level: int) -> Array:
	return UPGRADE_REP.keys().filter(func(k): return UPGRADE_REP[k] == level).map(func(k): return upgrades[k]["label"])


func gold_per_sec() -> float:
	if gps_samples.size() < 2:
		return 0.0
	return float(gps_samples[-1] - gps_samples[0]) / (gps_samples.size() - 1)


func lv(key: String) -> int:
	return upgrades[key]["level"]


func unlocked(key: String) -> bool:
	if UPGRADED.has(key):
		return key in learned_recipes
	if PRODUCTS[key].has("deco"): # 데코: once the pub can cook and the region is open
		return lv("pub") > 0 and can_cook() and region_open(PRODUCTS[key]["region"])
	var s: String = PRODUCTS[key]["storage"]
	return (s == "shelf" or lv(s) > 0) and maxi(lv("supplier"), rep_level()) >= PRODUCTS[key].get("tier", 0)


# Units one block of this product holds on a display.
func block_cap(key: String) -> int:
	return PRODUCTS[key]["bundle"] + lv("shelf")


# Total display room for a product (all its blocks together).
func capacity(key: String) -> int:
	var n := 0
	for id in displays:
		for b in displays[id]["blocks"]:
			if b["key"] == key:
				n += block_cap(key)
	return n


# Display slots in the shop, left to right: 2 shelves, then what the storage upgrades add.
func slot_ids() -> Array:
	var ids := ["shelf0", "shelf1"]
	if lv("showcase") > 0:
		ids += ["shelf2"]
	if lv("freezer") > 0:
		ids += ["freezer0"]
	if lv("rack") > 0:
		ids += ["rack0"]
	return ids


static func slot_kind(id: String) -> String:
	return id.left(-1)


static func block_cells(b: Dictionary) -> Array:
	return PRODUCTS[b["key"]]["shape"].map(func(o): return o + Vector2i(b["x"], b["y"]))


# Whether a block of this product fits at cell on a grid already holding blocks (block index `ignore` skipped).
static func fits(blocks: Array, grid: Vector2i, key: String, cell: Vector2i, ignore := -1) -> bool:
	var used := {}
	for i in blocks.size():
		if i != ignore:
			for c in block_cells(blocks[i]):
				used[c] = true
	for o in PRODUCTS[key]["shape"]:
		var c: Vector2i = cell + o
		if c.x < 0 or c.y < 0 or c.x >= grid.x or c.y >= grid.y or used.has(c):
			return false
	return true


static func discounted(price: int, discount: int) -> int:
	return maxi(1, int(round(price * (100 - discount) / 100.0)))


# How much more a night-tagged block sells at night (%), raised by the 밤 장사 research.
static func markup_pct() -> int:
	return NIGHT_MARKUP + 10 * rlv("markup_pct")


# How many blocks may carry the night tag at once (할증 목록 research).
static func markup_cap() -> int:
	return 2 + 2 * rlv("markup_n")


func night_tags() -> int:
	var n := 0
	for id in displays:
		for b in displays[id]["blocks"]:
			n += int(b.get("night", false))
	return n


func displayed(key: String) -> bool:
	return capacity(key) > 0


# The shop shows one display (the first slot) with a "+N" for the rest: they all stand at the same spot.
func slot_rect(_i: int) -> Rect2:
	return Rect2(SHOP_X + 30.0, BACK_Y - 60.0, 28.0, 60.0)


func slot_x(id: String) -> float:
	return slot_rect(maxi(slot_ids().find(id), 0)).get_center().x


# x of a display holding the product (the first one), for thieves.
func shelf_x(key: String) -> float:
	for id in slot_ids():
		if displays[id]["blocks"].any(func(b): return b["key"] == key):
			return slot_x(id)
	return slot_x("shelf0")


# Products that fit a slot's storage kind and can be had now.
func slot_choices(id: String) -> Array:
	return PRODUCTS.keys().filter(func(k): return PRODUCTS[k]["storage"] == slot_kind(id) and unlocked(k))


func can_place(id: String, key: String, cell: Vector2i, ignore := -1) -> bool:
	return displays.has(id) and key in slot_choices(id) and \
		fits(displays[id]["blocks"], GRID[slot_kind(id)], key, cell, ignore)


# Puts an empty block on a display; the porter fills it from the warehouse.
# Is this good already on some display? (one block per good)
func on_display(key: String) -> bool:
	for id in displays:
		if displays[id]["blocks"].any(func(b): return b["key"] == key):
			return true
	return false


func place_block(id: String, key: String, cell: Vector2i) -> bool:
	if not can_place(id, key, cell) or on_display(key):
		return false
	displays[id]["blocks"].append({"key": key, "x": cell.x, "y": cell.y, "units": 0, "discount": 0, "night": false})
	_bump("slot:" + id)
	save_game()
	return true


func move_block(id: String, i: int, cell: Vector2i) -> bool:
	var b: Dictionary = displays[id]["blocks"][i]
	if not can_place(id, b["key"], cell, i):
		return false
	b["x"] = cell.x
	b["y"] = cell.y
	save_game()
	return true


# Tap-tap placing: puts a good at a cell, taking off whatever block is in the way (its stock goes back to the
# warehouse). from_id/from_i = a block already on a display to move there (it keeps its stock and tags);
# without them a new empty block is placed (refused if that good is already shown elsewhere).
func place_replace(id: String, key: String, cell: Vector2i, from_id := "", from_i := -1) -> bool:
	if not displays.has(id) or not key in slot_choices(id):
		return false
	var grid: Vector2i = GRID[slot_kind(id)]
	var cells := {}
	for o in PRODUCTS[key]["shape"]:
		var c: Vector2i = cell + o
		if c.x < 0 or c.y < 0 or c.x >= grid.x or c.y >= grid.y:
			return false
		cells[c] = true
	var moving = null
	if from_id != "":
		moving = displays[from_id]["blocks"][from_i]
	elif on_display(key):
		return false
	var blocks: Array = displays[id]["blocks"]
	for i in range(blocks.size() - 1, -1, -1):
		if blocks[i] != moving and block_cells(blocks[i]).any(func(c): return cells.has(c)):
			remove_block(id, i)
	if moving == null:
		blocks.append({"key": key, "x": cell.x, "y": cell.y, "units": 0, "discount": 0, "night": false})
	else:
		displays[from_id]["blocks"].erase(moving)
		moving["x"] = cell.x
		moving["y"] = cell.y
		blocks.append(moving)
	_recount()
	_bump("slot:" + id)
	save_game()
	return true


# The display block showing this good, as [slot id, index], or [] (one block per good).
func block_of(key: String) -> Array:
	for id in displays:
		for i in displays[id]["blocks"].size():
			if displays[id]["blocks"][i]["key"] == key:
				return [id, i]
	return []


# Takes a block off the display; what was on it goes back to the warehouse.
func remove_block(id: String, i: int) -> void:
	var b: Dictionary = displays[id]["blocks"].pop_at(i)
	backroom[b["key"]] += b["units"]
	_recount()
	save_game()


func toggle_night(id: String, i: int) -> void:
	var b: Dictionary = displays[id]["blocks"][i]
	if not b.get("night", false) and night_tags() >= markup_cap():
		return
	b["night"] = not b.get("night", false)
	save_game()


func block_price(b: Dictionary) -> int:
	return discounted(base_price(b["key"]), int(b["discount"]))


# Shelf price before discount/markup: the signature good sells 30 % higher.
func base_price(key: String) -> int:
	var p: int = PRODUCTS[key]["price"]
	return int(ceil(p * SIGNATURE_MARKUP)) if key == signature and lv("signature") > 0 else p


func set_signature(key: String) -> void:
	if lv("signature") > 0 and (key == "" or key in learned_recipes):
		signature = key
		save_game()


func style_cost(id: String) -> int:
	var s: int = displays[id]["style"]
	return STYLE_COSTS[s] if s < STYLE_COSTS.size() else -1


func upgrade_style(id: String) -> void:
	var c := style_cost(id)
	if game_over or c < 0 or honor < c: # like every guild upgrade, paid in 명예
		return
	honor -= c
	displays[id]["style"] += 1
	_bump("slot:" + id)
	save_game()


# Buy chance multiplier from a display's design.
func slot_appeal(id: String) -> float:
	return 1.0 + STYLE_APPEAL * displays[id]["style"] + set_bonus(id)


# Same-region upgraded goods on one display: 2 kinds +20 %, 3 or more +40 % (with the 지역 세트 진열 upgrade).
func set_bonus(id: String) -> float:
	if lv("sets") == 0:
		return 0.0
	var per := {}
	for b in displays[id]["blocks"]:
		if UPGRADED.has(b["key"]):
			var r: String = UPGRADED[b["key"]]["region"]
			if not per.has(r):
				per[r] = []
			if not b["key"] in per[r]:
				per[r].append(b["key"])
	var best := 0
	for r in per:
		best = maxi(best, per[r].size())
	return 0.4 if best >= 3 else 0.2 if best == 2 else 0.0


# Clicking a display in the shop opens its backpack grid in the panel.
func open_slot_panel(id: String) -> void:
	if not panel.visible:
		toggle_panel()
	if panel.has_method("show_slot"):
		panel.show_slot(id)


# stock[k] mirrors the units on all displays; call after blocks change.
func _recount() -> void:
	for k in PRODUCTS:
		stock[k] = 0
	for id in displays:
		for b in displays[id]["blocks"]:
			stock[b["key"]] += b["units"]


# Takes one unit of a product off any display; returns its (discounted) price, or -1 if none.
func take_unit(key: String) -> int:
	for id in slot_ids():
		for b in displays[id]["blocks"]:
			if b["key"] == key and b["units"] > 0:
				b["units"] -= 1
				stock[key] -= 1
				return block_price(b)
	return -1


# Puts a unit back on a display with room, else in the warehouse.
func put_unit(key: String) -> void:
	for id in slot_ids():
		for b in displays[id]["blocks"]:
			if b["key"] == key and b["units"] < block_cap(key):
				b["units"] += 1
				stock[key] += 1
				return
	backroom[key] += 1


# New slots from upgrades start with one block of something not shown yet; slots no longer owned are emptied.
func _sync_displays() -> void:
	for id in displays.keys():
		if not id in slot_ids():
			for b in displays[id]["blocks"]:
				backroom[b["key"]] += b["units"]
			displays.erase(id)
	for id in slot_ids():
		if not displays.has(id):
			displays[id] = {"blocks": [], "style": 0}
			_bump("slot:" + id)
			var free := slot_choices(id).filter(func(k): return not displayed(k))
			if not free.is_empty():
				displays[id]["blocks"].append({"key": free[0], "x": 0, "y": 0, "units": 0, "discount": 0, "night": false})
	_recount()


# The porter's route is one line in x: 2층 left of the stairs, 1층 right of them, sloping in between.
static func porter_feet(x: float) -> float:
	return lerpf(F2_FEET, BACK_Y + 6.0, clampf((x - STAIR_TOP_X) / (STAIR_BOT_X - STAIR_TOP_X), 0.0, 1.0))


func is_night() -> bool:
	var h := hour_of(game_time)
	return h >= 22.0 or h < 6.0


func drunk_inside() -> bool:
	return customers.any(func(c): return c["type"] == "drunk" and c["state"] == "loiter")


func spawn_interval() -> float:
	return 12.0 * CROWD / (1.0 + 0.3 * lv("ad") + 0.3 * posted_jobs().size() + 0.1 * REGIONS.keys().filter(func(r): return region_has(r, "visit")).size()) / (NIGHT_CUSTOMERS if is_night() else 1.0) / (EVENT_CROWD if event_on("festival") else 1.0) / (1.0 + RELIC_BONUS * relic_n("visit"))


func main_auto_rate() -> float:
	return CLERK_RATE + 0.2 * lv("scanner") + 1.0 * lv("parttime")


func next_payment() -> int:
	return payment(missions_paid)


func days_until_due() -> int:
	return next_due_day - day_of(game_time)


func _ready() -> void:
	ThemeDB.fallback_font = load("res://art/fonts/Galmuri11.ttf") # Korean pixel font (OFL); browsers have no system fonts
	assert(cost({"base": 20.0, "mult": 1.15, "level": 1}) == 11)
	var bl := [{"key": "bread", "x": 0, "y": 0}] # bread takes (0,0)-(1,0)
	var g := Vector2i(3, 4)
	assert(not fits(bl, g, "herb", Vector2i(1, 0)) and fits(bl, g, "herb", Vector2i(2, 0)))
	assert(not fits(bl, g, "tent", Vector2i(1, 1)) and fits(bl, g, "tent", Vector2i(0, 3))) # 3 wide: only from column 0
	assert(fits(bl, g, "bread", Vector2i(0, 0), 0)) # moving a block ignores itself
	assert(PRODUCTS.values().all(func(p): return p["shape"].all(func(o): return o.y == 0))) # every item lies flat
	assert(craft_station("sword") == "smith" and craft_station("ring") == "smith" and craft_station("potion") == "alchemy")
	assert(markup_cap() == 2 + 2 * rlv("markup_n") and markup_pct() >= NIGHT_MARKUP)
	assert(discounted(10, 30) == 7 and discounted(2, 30) == 1 and discounted(5, 0) == 5)
	assert(route(Vector2(400, STAND_Y), Vector2(420, F2_FEET)).size() == 4 and route(Vector2(420, F2_FEET), Vector2(9, STAND_Y))[-1] == Vector2(9, STAND_Y))
	assert(route(Vector2(10, STAND_Y), Vector2(50, STAND_Y)) == [Vector2(50, STAND_Y)])
	assert(is_equal_approx(job_progress("forest", 0, region_job_size("forest")), 100.0 / 3.0))
	assert(is_equal_approx(job_progress("dragon", 0, region_job_size("dragon")), 200.0 / 3.0))
	assert(FURNITURE.values().all(func(fu): return fu["mats"].keys().all(func(m): return MATERIALS.has(m)) and fu["base"].keys().all(func(p): return PRODUCTS.has(p))))
	var ib := [{"key": "bed_straw", "x": 0, "y": 0}]
	assert(not inn_fits(ib, "deco_plant", Vector2i(0, 1)) and inn_fits(ib, "deco_plant", Vector2i(1, 0)) and not inn_fits(ib, "bed_wood", Vector2i(0, 3)) and inn_fits(ib, "bed_wood", Vector2i(0, 0), 0))
	assert(inn_fits(ib, "deco_rug", Vector2i(0, 1)) and not inn_fits(ib, "deco_painting", Vector2i(1, 0)) and inn_fits(ib, "deco_painting", Vector2i(3, 0)))
	assert(craft_station("bed_straw") == "smith")
	var f_merc := {"hp": merc_stats(0).x, "atk": merc_stats(0).y}
	assert(merc_power(f_merc) > 5.0 and merc_power(f_merc) < 7.0) # F about 6
	assert(is_equal_approx(job_success({"hp": 90, "atk": 10}, {"monster": "slime", "count": 100, "guard": true}), 2.0 / 3.0)) # power 10 vs 10
	assert(is_equal_approx(job_progress("forest", 1, region_job_size("forest") * 10.0), 200.0 / 4.5)) # capped at 2 steps
	assert(day_of(START_TIME) == 1 and day_of(DAY_LENGTH * 1.2) == 1 and day_of(DAY_LENGTH * 1.25) == 2)
	assert(is_equal_approx(hour_of(DAY_LENGTH * 1.5), 12.0))
	assert(payment(0) == 100 and payment(1) == 210)
	assert(route(Vector2(400, STAND_Y), Vector2(120, F3_FEET)).size() == 6 and route(Vector2(120, F3_FEET), Vector2(9, STAND_Y))[-1] == Vector2(9, STAND_Y))
	assert(route(Vector2(500, F2_FEET), Vector2(120, F3_FEET)) == [Vector2(STAIR2_BOT_X, F2_FEET), Vector2(STAIR2_TOP_X, F3_FEET), Vector2(120, F3_FEET)])
	assert(season_of(1) == 0 and season_of(14) == 0 and season_of(15) == 1 and season_of(57) == 0)
	for ek in EVENTS: # every event names real goods, weathers and seasons
		for gk in EVENTS[ek].get("sells", []):
			assert(PRODUCTS.has(gk), ek + " sells " + gk)
		for wk in EVENTS[ek]["weather"]:
			assert(WEATHER_NAMES.has(wk), ek)
	for sw in SEASON_WEATHER:
		for wk in sw:
			assert(WEATHER_NAMES.has(wk))
	assert(weighted_pick({"a": 1, "b": 3}, 0.2) == "a" and weighted_pick({"a": 1, "b": 3}, 0.3) == "b")
	assert(weighted_pick({"a": 0, "b": 5}, 0.0) == "b")
	assert(can_unlock(["forest", "snow"], ["meadow", "forest"]) == false)
	assert(can_unlock(["forest", "snow"], ["meadow", "forest", "snow"]))
	var m := {"pelt": 3, "ore": 1}
	assert(try_consume(m, {"pelt": 3}) and m["pelt"] == 0)
	assert(not try_consume(m, {"ore": 3}) and m["ore"] == 1)
	for n in REGION_NODES:
		assert(REGION_NODES[n]["parent"] == "" or REGION_NODES.has(REGION_NODES[n]["parent"]))
	for r in REGIONS:
		assert(MONSTERS.keys().any(func(m): return MONSTERS[m]["region"] == r), r)
	for k in UPGRADED:
		assert(PRODUCTS.has(k) and PRODUCTS[k].get("craft", false) and REGIONS.has(UPGRADED[k]["region"]))
		assert(UPGRADED[k]["base"].keys().all(func(b): return PRODUCTS.has(b)) and UPGRADED[k]["mats"].keys().all(func(m): return MATERIALS.has(m)))
	assert(roll_quality(0, 0.0) == 1 and roll_quality(1, 0.1) == 3 and roll_quality(1, 0.3) == 2 and roll_quality(3, 0.9) == 1)
	assert(gear_key("trinket", 3) == "ring3" and is_equal_approx(merc_spd({"gear": {"trinket": 2}, "plus": {"trinket": 1}}), 1.25))
	assert(gear_key("weapon", 2) == "sword2" and gear_key("armor", 0) == "" and forge_ore(0) == 1 and forge_ore(4) == 3)
	assert(gear_fits("sword", 0, 0) and not gear_fits("sword", 3, 0) and gear_fits("sword2", 3, 1) and not gear_fits("sword2", 4, 2))
	assert(roll_result(0.8, 0.3, 0.5) == "great" and roll_result(0.8, 0.3) == "success")
	assert(supply_count({"monster": "slime", "count": 20}) == 1)
	assert(roll_result(0.8, 0.1) == "great" and roll_result(0.8, 0.5) == "success" and roll_result(0.8, 0.81) == "half")
	assert(hire_rank(0.0) == 0 and hire_rank(0.999) == 4 and hire_cost(0) == HIRE_COST[0])
	assert(GARRISON.values().all(func(a): return a.size() == GARRISON_MAX and a.all(func(g): return PRODUCTS.has(g["product"]))))
	assert(HAZARD.keys().all(func(r): return REGIONS.has(r) and PRODUCTS.has(HAZARD[r])))
	assert(is_equal_approx(survival("dragon"), 0.3) and is_equal_approx(survival("dragon", "potion3"), 0.8) and survival("meadow", "potion3") <= 0.95)
	assert(survival("meadow", "") > survival("dragon", "") and survival("dragon", "potion3") > survival("dragon", "") and job_time({"monster": "slime", "count": 40, "stamina": "stamina3"}) < job_time({"monster": "slime", "count": 40}))
	assert(is_equal_approx(bounty_level({"reward": 100, "bounty": 80}), 1.0) and is_equal_approx(bounty_level({"reward": 100, "bounty": 40}), -1.0) and bounty_level({"reward": 100}) == 0.0)
	assert(roll_result(0.8, 0.9) == "fail" and roll_result(0.8, 0.99) == "critical" and roll_result(0.0, 0.0) == "half")
	assert(loot_price(10, 1.0, 0) == 10 and loot_price(10, 1.0, 3) == 7 and loot_price(1, 0.8, 3) == 1)
	assert(GROWTH.keys().size() == PRODUCTS.keys().size() and PRODUCTS.keys().all(func(k): return GROWTH.has(k)))
	assert(grow_stat(40, 1) == 41 and grow_stat(100, 6) == 106 and grow_stat(40, 0) == 40 and MEMBER_CAP.size() == REP_NEED.size())
	assert(bounty_presets(500) == [200, 300, 400] and job_appeal(500, bounty_presets(500)[1]) == 1.0)
	assert(JOB_OFFER_EVERY.size() == REP_NEED.size())
	assert(GUILD_RANKS.size() == REP_NEED.size() and DAY_GOALS.size() == REP_NEED.size() and UPGRADE_REP.values().all(func(l): return l < REP_NEED.size()))
	for k in UPGRADE_REP:
		assert(upgrades.has(k))
		if k in UPGRADE_PARENT: # a child never opens before its parent
			assert(UPGRADE_REP[k] >= UPGRADE_REP.get(UPGRADE_PARENT[k], 0), k)
	assert(rep_level_of(0) == 0 and rep_level_of(10) == 1 and rep_level_of(114) == 3 and rep_level_of(169) == 4 and rep_level_of(999) == 5)
	assert(dish_main("stew") == "meat" and dish_default_slots("stew") == ["wildherb", "herb", "bread"] and ingredient_appeal("scale") == 16 and ingredient_appeal("barley") == 1)
	assert(MONSTERS.keys().all(func(m): return RELIC_KINDS.has(RELICS.get(m, "")) and JOB_STORY.has(m)) and GARRISON.keys().all(func(r): return GARRISON[r].all(func(g): return PRODUCTS.has(g["product"]))))
	for k in DISHES:
		assert((MATERIALS.has(dish_main(k)) or k == "beer") and DISHES[k]["needs"].keys().all(func(x): return MATERIALS.has(x) or PRODUCTS.has(x)) and REGIONS.has(DISHES[k]["region"]))
	assert(is_equal_approx(job_appeal(500, 300), 1.0) and is_equal_approx(take_chance(1.0), 0.8))
	assert(take_chance(job_appeal(500, 0)) == 0.05 and take_chance(job_appeal(500, 500)) == 0.95)

	for k in PRODUCTS:
		stock[k] = 0
		backroom[k] = START_STOCK.get(k, 0) # the porter shelves it
	for k in MATERIALS:
		materials[k] = 0
	for k in REGIONS:
		region_progress[k] = {"grade": 0, "pct": 0.0}
	for k in craft_keys():
		craft_settings[k] = {"auto": false, "prio": 3, "dir": 1}
	for k in DISHES:
		dishes[k] = _new_dish(k)
	for k in PRODUCTS:
		order_settings[k] = {"auto": true, "target": 10} # only unlocked goods get ordered
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST # crisp pixel art
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED # building tiles are drawn tiled
	for n in ["wall_stone", "wall_wood", "wainscot", "floor_planks", "slab", "roof", "post", "door_frame", "grass",
			"tree", "bush", "fence", "lamp_post"]:
		building[n] = load("res://art/building/%s.png" % n)
		assert(building[n] != null, "missing art/building/%s.png" % n)
	var names: Array = TOWNSFOLK + STAFF_SPRITES
	for list in REGION_SPRITES.values():
		names += list
	for n in names:
		sprites[n] = load("res://art/%s.png" % n)
		assert(sprites[n] != null, "missing art/%s.png" % n)
	if ResourceLoader.exists("res://art/inspector.png"):
		sprites["inspector"] = load("res://art/inspector.png")
	for n in ["desk", "shelf", "cabinet_mana", "chest_ice", "rack_weapon", "stairs", "crate", "sack", "anvil",
			"workbench", "lantern", "window"]:
		props[n] = load("res://art/props/%s.png" % n)
	for n in ["backdrop", "cloud"] + REGIONS.keys().map(func(k): return "backdrop_" + k) + REGIONS.keys().map(func(k): return "ground_" + k): # optional painted background
		if ResourceLoader.exists("res://art/building/%s.png" % n):
			building[n] = load("res://art/building/%s.png" % n)
	for n in ["wanted_board", "poster", "dungeon_gate", "portal", "barrel", "bar", "stove", "pub_table", "pub_table_1", "pub_table_2", "pub_table_3", "pub_table_4", "dirt_foot", "dirt_mud",
			"dirt_spill", "dirt_tissue"]: # optional: drawn with plain shapes when missing
		if ResourceLoader.exists("res://art/props/%s.png" % n):
			props[n] = load("res://art/props/%s.png" % n)
	for k in EMOTE_TEXT: # emote faces for speech bubbles (optional: short text inside the bubble when missing)
		if ResourceLoader.exists("res://art/ui/emote_%s.png" % k):
			props["emote_" + k] = load("res://art/ui/emote_%s.png" % k)
	for k in MATERIALS: # popups show things as icons, not words (the game is meant to be translated)
		if ResourceLoader.exists("res://art/items/%s.png" % k):
			props["mat_" + k] = load("res://art/items/%s.png" % k)
	for k in MONSTERS:
		if ResourceLoader.exists("res://art/monsters/%s.png" % k):
			props["mon_" + k] = load("res://art/monsters/%s.png" % k)
		if ResourceLoader.exists("res://art/monsters/face_%s.png" % k): # just the head, for wanted posters
			props["face_" + k] = load("res://art/monsters/face_%s.png" % k)
	for k in ["gold", "member", "up", "bounty", "box", "cart", "star", "clock", "fail", "ok", "rank_F", "rank_E", "rank_D", "rank_C", "rank_B", "rank_A", "moon", "weather_sun", "weather_rain", "weather_heat", "weather_wind", "weather_snow", "event_flower", "event_rainpub", "event_heat", "event_harvest", "event_firstsnow", "event_surge", "event_festival", "event_caravan", "token", "mug", "ghost", "campfire", "trophy_shop", "trophy_pub", "trophy_dish", "trophy_craft", "trophy_inn", "trophy_rank"]:
		if ResourceLoader.exists("res://art/ui/%s.png" % k):
			props["ui_" + k] = load("res://art/ui/%s.png" % k)
	if ResourceLoader.exists("res://art/ui/bubble.png"):
		props["bubble"] = load("res://art/ui/bubble.png")
	for k in PRODUCTS: # item icons are optional: shelves fall back to coloured blocks
		if ResourceLoader.exists("res://art/items/%s.png" % k):
			props["item_" + k] = load("res://art/items/%s.png" % k)
	for k in DISHES:
		if ResourceLoader.exists("res://art/items/%s.png" % k):
			props["dish_" + k] = load("res://art/items/%s.png" % k)
	for k in FURNITURE:
		if ResourceLoader.exists("res://art/items/%s.png" % k):
			props["item_" + k] = load("res://art/items/%s.png" % k)
		if ResourceLoader.exists("res://art/props/%s.png" % k):
			props["furn_" + k] = load("res://art/props/%s.png" % k)
			if ResourceLoader.exists("res://art/props/%s_end.png" % k):
				props["furn_" + k + "_end"] = load("res://art/props/%s_end.png" % k)
	if ResourceLoader.exists("res://art/props/storeroom.png"):
		props["storeroom"] = load("res://art/props/storeroom.png")
	if ResourceLoader.exists("res://art/building/inn_front.png"):
		props["inn_front"] = load("res://art/building/inn_front.png")
	assert(slot_kind("fridge1") == "fridge")
	load_game()
	_sync_supplier()
	_sync_displays()
	if mercs.is_empty(): # new game, or a save from before the roster
		for k in unlocked_regions:
			_recruit_region(k)
	_fill_roster()
	if today.is_empty():
		_start_day()
	stations.append({"x": DESK.get_center().x, "spot": DESK.end.x + 14.0, "customer": null, "acc": 0.0})
	for i in lv("selfcheck"):
		_add_self_checkout()
	_build_backdrop()
	_build_ui()
	if WEB:
		get_viewport().size_changed.connect(_fit_screen)
		_fit_screen()
	else:
		var win := get_window()
		var usable := DisplayServer.screen_get_usable_rect(win.current_screen)
		win.position = usable.end - win.size - Vector2i(16, 0) # bottom-right, just above the taskbar
		_update_passthrough()


func _add_self_checkout() -> void:
	var x := DESK.end.x + 30.0 + (stations.size() - 1) * 26.0
	stations.append({"x": x, "spot": x + 14.0, "customer": null, "acc": 0.0})


func _build_ui() -> void:
	var hud := HBoxContainer.new()
	hud.position = Vector2(6, HUD_Y + 2)
	hud.add_theme_constant_override("separation", 10)
	add_child(hud)
	info_label = Label.new()
	info_label.add_theme_font_size_override("font_size", 13)
	hud.add_child(info_label)
	due_label = Label.new()
	due_label.add_theme_font_size_override("font_size", 13)
	hud.add_child(due_label)
	due_label.visible = false # the pay-day countdown lives in the header over the sky now
	info_label.visible = false # so do the gold and the clock
	var cheats := MenuButton.new()
	cheats.text = "☰"
	cheats.flat = false
	cheats.tooltip_text = "치트"
	cheats.add_theme_font_size_override("font_size", 12)
	var menu := cheats.get_popup()
	for label in CHEATS:
		menu.add_item(label)
	menu.id_pressed.connect(cheat)
	hud.add_child(cheats)
	var detail := Button.new()
	detail.text = "상세"
	detail.add_theme_font_size_override("font_size", 12)
	detail.pressed.connect(toggle_panel)
	hud.add_child(detail)
	var close := Button.new()
	close.text = "X"
	close.add_theme_font_size_override("font_size", 12)
	close.pressed.connect(quit_game)
	close.visible = not WEB # a browser tab is closed by the browser
	hud.add_child(close)
	notice_label = Label.new()
	notice_label.add_theme_font_size_override("font_size", 12)
	notice_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
	notice_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	notice_label.clip_text = true
	hud.size.x = W - 12.0
	hud.add_child(notice_label)
	notice_label.visible = false
	chip_box = HBoxContainer.new()
	chip_box.add_theme_constant_override("separation", 4)
	chip_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud.add_child(chip_box)
	hud.move_child(chip_box, 0) # leftmost
	title_label = Label.new() # guild name, bottom-right corner of the bar
	var title := title_label
	title.text = "모험가 길드"
	title.add_theme_font_size_override("font_size", 11)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45, 0.8))
	title.position = Vector2(W - 84, HUD_Y + 7)
	add_child(title)

	panel = preload("res://panel.gd").new()
	panel.main = self
	panel.position = Vector2(10, 10)
	panel.size = Vector2(W - 20, STRIP_TOP - 16)
	panel.visible = false
	add_child(panel)


func _ui_tex(k: String) -> Texture2D:
	var p := "res://art/ui/%s.png" % k
	return load(p) if ResourceLoader.exists(p) else null


# Bottom-left chips: [icon text], bordered; rebuilt only when what they show changes.
func _update_chips() -> void:
	var list := [] # [icon, text, border colour, action]
	var due := days_until_due()
	var short := wallet < next_payment()
	list.append(["gold", "D-%d  %dG" % [due, next_payment()], Color(1, 0.4, 0.35) if short else Color(0.95, 0.8, 0.35), "letter"])
	var fresh := job_offers.filter(func(o): return o.get("new", false)) # hunts stay on the map: only unseen ones are news
	if not fresh.is_empty():
		list.append(["wanted", "새 의뢰 %d" % fresh.size(), Color(0.95, 0.8, 0.35), "게시"])
	if not jobs.is_empty():
		list.append(["tab_post", "의뢰 %d" % jobs.size(), Color(0.7, 0.6, 0.45), "게시"])
	if receipts_unread > 0:
		list.append(["tab_receipt", "영수증 %d" % receipts_unread, Color(0.95, 0.8, 0.35), "영수증"])
	var sig := str(list)
	if sig == chip_sig:
		return
	chip_sig = sig
	for ch in chip_box.get_children():
		ch.queue_free()
	for e in list:
		var b := Button.new()
		# text only (an icon alone read oddly); e[0] is kept for a later icon pass
		b.text = e[1]
		b.add_theme_constant_override("icon_max_width", 14)
		b.add_theme_font_size_override("font_size", 11)
		b.add_theme_color_override("font_color", e[2])
		b.custom_minimum_size = Vector2(0, 22)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.08, 0.06, 0.06, 0.8)
		sb.border_color = e[2]
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(3)
		sb.content_margin_left = 4
		sb.content_margin_right = 5
		for st in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(st, sb)
		var act: String = e[3]
		b.pressed.connect(func(): _chip_pressed(act))
		chip_box.add_child(b)


func _chip_pressed(act: String) -> void:
	if act == "letter":
		_show_letter()
		return
	panel.visible = true
	for i in panel.tabs.get_tab_count():
		if panel.tabs.get_tab_title(i) == act:
			panel.tabs.current_tab = i
	panel.refresh()
	_update_passthrough()


# The pay-day letter from headquarters: what is owed and when, against the purse. Any tap closes it.
func _show_letter() -> void:
	if letter != null:
		letter.queue_free()
	var cover := Button.new() # the whole strip: a tap anywhere closes the letter
	cover.flat = true
	cover.position = Vector2(0, STRIP_TOP)
	cover.size = Vector2(W, H - STRIP_TOP)
	cover.add_theme_stylebox_override("normal", StyleBoxFlat.new())
	(cover.get_theme_stylebox("normal") as StyleBoxFlat).bg_color = Color(0, 0, 0, 0.35)
	for st in ["hover", "pressed", "focus"]:
		cover.add_theme_stylebox_override(st, cover.get_theme_stylebox("normal"))
	cover.pressed.connect(func(): cover.queue_free(); letter = null)
	add_child(cover)
	letter = cover
	var paper := PanelContainer.new()
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.93, 0.86, 0.68)
	sb.border_color = Color(0.55, 0.38, 0.2)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(2)
	sb.set_content_margin_all(12)
	paper.add_theme_stylebox_override("panel", sb)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 6)
	paper.add_child(box)
	var ink := Color(0.3, 0.2, 0.12)
	var short := wallet < next_payment()
	var rows := [["rank_" + rank_name(), guild_name, ink], ["clock", "D-%d  (%d일차)" % [days_until_due(), next_due_day], ink],
		["gold", "-%dG" % next_payment(), Color(0.75, 0.2, 0.15)], ["gold", "%dG" % wallet, Color(0.75, 0.2, 0.15) if short else Color(0.2, 0.45, 0.2)]]
	for r in rows:
		var line := HBoxContainer.new()
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ic := TextureRect.new()
		ic.texture = _ui_tex(r[0])
		ic.custom_minimum_size = Vector2(16, 16)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		line.add_child(ic)
		var lb := Label.new()
		lb.text = r[1]
		lb.add_theme_font_size_override("font_size", 13)
		lb.add_theme_color_override("font_color", r[2])
		line.add_child(lb)
		box.add_child(line)
	cover.add_child(paper)
	paper.reset_size()
	paper.position = (cover.size - paper.size) / 2.0


func cheat(id: int) -> void:
	match id:
		0: wallet += 10000
		1: honor += 100000
		2: # the running research ends now
			if not researching.is_empty():
				researching["t"] = 0.0
		3: # every research at its top level
			for k in RESEARCH:
				research_lv[k] = research_max(k)
			researching = {}
			for u in upgrades: # 길드 관리 too
				upgrades[u]["level"] = upgrades[u]["max"]
			for r in unlocked_regions: # and every node of every open region
				region_nodes[r] = REGION_NODES.keys()
			_sync_supplier()
			_sync_displays()
		4: # jump to just before 06:00, so today closes with its receipt
			var next_open := (day_of(game_time) + DAY_START_HOUR / 24.0) * DAY_LENGTH
			game_time = next_open - 0.01
		5: Engine.time_scale = 5.0 if Engine.time_scale == 1.0 else 1.0
		6: # every block full, and at least 100 of everything there is: goods, 데코, potions, gear, materials, furniture
			for d in displays.values():
				for b in d["blocks"]:
					b["units"] = block_cap(b["key"])
			for k in PRODUCTS:
				backroom[k] = maxi(int(backroom[k]), 100)
			for k in MATERIALS:
				materials[k] = maxi(int(materials[k]), 100)
			for k in FURNITURE:
				furniture[k] = maxi(int(furniture.get(k, 0)), 100)
			_recount()
		7: # every guild member at the top rank, with the growth each rank brings
			for m in mercs:
				while m["rank"] < MERC_RANKS.size() - 1:
					m["rank"] += 1
					m["hp"] = int(m["hp"] * MERC_GROWTH)
					m["atk"] = int(m["atk"] * MERC_GROWTH)
				m["exp"] = 0
				if not m.get("revealed", true):
					_reveal(m)
	popups.append({"text": "치트: " + CHEATS[id], "pos": Vector2(320, 470), "t": 1.5})
	save_game()


# Browser (phone) build: the guild sits at the bottom of a taller screen and the panel takes the space above it.
func _fit_screen() -> void:
	extra_h = maxf(get_viewport_rect().size.y - H, 0.0)
	position.y = extra_h
	panel.position = Vector2(10, 10 - extra_h)
	panel.size = Vector2(W - 20, STRIP_TOP - 16 + extra_h)
	panel.visible = true
	queue_redraw()


func toggle_panel() -> void:
	panel.visible = not panel.visible
	_update_passthrough()


# Only the guild strip (and the panel when open) takes clicks; the rest lets clicks reach the desktop.
func _update_passthrough() -> void:
	if WEB:
		return # no desktop behind a browser page
	var pts := PackedVector2Array([Vector2(0, STRIP_TOP), Vector2(W, STRIP_TOP), Vector2(W, H), Vector2(0, H)])
	if panel.visible:
		var r := Rect2(panel.position, panel.size)
		pts = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), Vector2(r.end.x, STRIP_TOP),
			Vector2(W, STRIP_TOP), Vector2(W, H), Vector2(0, H), Vector2(0, STRIP_TOP), Vector2(r.position.x, STRIP_TOP)])
	DisplayServer.window_set_mouse_passthrough(pts, get_window().get_window_id())


func buy(key: String) -> void:
	var u: Dictionary = upgrades[key]
	var c := cost(u)
	if game_over or honor < c or u["level"] >= u["max"] or (key in UPGRADE_PARENT and lv(UPGRADE_PARENT[key]) == 0) 			or not upgrade_open(key):
		return
	honor -= c # guild upgrades are paid in 명예, like research
	u["level"] += 1
	_bump("upg:" + key)
	if key == "selfcheck":
		_add_self_checkout()
	_sync_displays() # storage upgrades add display slots
	save_game()


func order(key: String) -> void:
	var c: int = PRODUCTS[key]["box_cost"]
	if game_over or not unlocked(key) or spare() < c:
		return
	wallet -= c
	backroom[key] += PRODUCTS[key]["box_qty"] # no delivery wait: the box lands by the porter, who shelves it
	_pop("item_" + key, "+%d" % PRODUCTS[key]["box_qty"], Vector2(STOCKER_HOME - 20, F1_TOP + 20))
	save_game()


# Processes up to n items for the visitor at this desk; returns how many were done.
func scan_station(st: Dictionary, n: int) -> int:
	var c = st["customer"]
	if c == null or c["state"] != "scan":
		return 0
	var used := 0
	for item in c["items"]:
		if used >= n:
			break
		if not item["done"]:
			item["done"] = true
			used += 1
	if c["items"].all(func(it): return it["done"]):
		var total := 0
		for item in c["items"]:
			total += item["price"]
			var e: Array = today["sold"].get(item["key"], [0, 0])
			today["sold"][item["key"]] = [e[0] + 1, e[1] + item["price"]]
			sold_total[item["key"]] = int(sold_total.get(item["key"], 0)) + 1
			_merc_use(c, GROWTH[item["key"]], item["price"], item["key"])
			_equip(c, item["key"])
			audit["sold"] += 1
			records["sold"] += 1
			var a: Array = sold_all.get(item["key"], [0, 0])
			sold_all[item["key"]] = [a[0] + 1, a[1] + item["price"]]
		var tip := int(ceil(total * 0.2)) if c["type"] == "regular" else 0
		if tip > 0:
			_add_extra("팁", tip)
		wallet += total + tip
		stats["sales"] += total + tip
		stats["served"] += 1
		var text := "+%dG" % total + (" (팁 %dG)" % tip if tip > 0 else "")
		popups.append({"text": text, "pos": Vector2(c["x"], 515), "t": 1.2})
		_emote(c, "love" if tip > 0 else "happy")
		c["items"] = [] # paid for: they are not shelf goods any more (save puts held goods back on the shelf)
		if c["type"] == "quest":
			_go_board(c) # came for the bounties
		elif _try_pub(c, 0.5):
			pass # up to the pub for a drink
		elif randf() < 0.5:
			c["state"] = "linger"
			c["target"] = randf_range(10, BUILDING_X - 10) # hang around on the street outside before going
			c["timer"] = randf_range(2.0, 5.0)
		else:
			_leave(c)
		st["customer"] = null
	return used


# ---------- map regions and the wanted board ----------

func region_open(key: String) -> bool:
	return key in unlocked_regions


func region_grade(key: String) -> int:
	return region_progress[key]["grade"]


# What to aim for next, in one line (shown in the 정보 tab): the next region, then the last region's top grade.
func next_goal() -> String:
	if game_cleared:
		return "목표 달성! 이제 자유롭게 운영하세요"
	for k in REGIONS:
		if region_open(k):
			continue
		if region_ready(k):
			return "%s 해금 (%dG) — 지도 탭에서" % [REGIONS[k]["name"], REGIONS[k]["unlock"]]
		var waits: Array = REGIONS[k]["req"].filter(func(r): return not region_open(r) or region_grade(r) < REGIONS[k]["need"])
		return "%s %s급 달성 → %s 해금 (의뢰를 끝낼수록 오름)" % [" · ".join(waits.map(func(r): return REGIONS[r]["name"])),
			GRADES[REGIONS[k]["need"]], REGIONS[k]["name"]]
	var last: String = REGIONS.keys()[-1]
	if region_grade(last) < GRADES.size() - 1:
		return "%s S급 달성 (지금 %s급 %d%%) → 길드 %s급" % [REGIONS[last]["name"], GRADES[region_grade(last)], int(region_progress[last]["pct"]), GUILD_RANKS[-1]]
	return "길드 %s급 승급" % GUILD_RANKS[-1]


# Every region this one needs is open and at the grade it asks for.
func region_ready(key: String) -> bool:
	return REGIONS[key]["req"].all(func(r): return region_open(r) and region_grade(r) >= REGIONS[key]["need"])


func unlock_region(key: String) -> void:
	var r: Dictionary = REGIONS[key]
	if game_over or region_open(key) or not region_ready(key) or honor < r["unlock"]:
		return
	honor -= r["unlock"] # 명예, like every guild upgrade
	unlocked_regions.append(key)
	_recruit_region(key)
	_pop("ui_up", "!", Vector2(320, 470), 2.0)
	save_game()


# Average size (power x count) of a region's ordinary bounties: one job of that size is one "step".
static func region_job_size(key: String) -> float:
	var total := 0.0
	var n := 0
	for m in MONSTERS:
		if MONSTERS[m]["region"] == key and not MONSTERS[m].get("deep", false):
			total += MONSTERS[m]["power"] * (MONSTERS[m]["count"][0] + MONSTERS[m]["count"][1]) / 2.0
			n += 1
	return total / maxi(n, 1)


# Progress % one finished job adds at a grade: 3 average jobs fill D, then 4.5, 6, 7.5 (fewer visitors since CROWD, so each job counts more); big jobs count more.
static func job_progress(key: String, grade: int, size: float) -> float:
	return 100.0 / (3.0 + 1.5 * grade) * clampf(size / region_job_size(key), 0.5, 2.0) * (2.0 if key == "dragon" else 1.0) # the last region: half the jobs, or it opens too late to finish in 40 days


func _add_progress(key: String, j: Dictionary, scale := 1.0) -> void:
	var p: Dictionary = region_progress[key]
	if p["grade"] >= GRADES.size() - 1: # S is the top: its jobs keep coming, the region stays as it is
		p["pct"] = 100.0
		return
	p["pct"] += job_progress(key, p["grade"], MONSTERS[j["monster"]]["power"] * j["count"]) * scale
	if p["pct"] < 100.0:
		return
	p["grade"] += 1
	p["pct"] = 0.0
	grade_version += 1
	last_grade_up = {"region": key, "grade": p["grade"]}
	_celebrate(GRADES[p["grade"]], "", "ui_star")
	if p["grade"] == DEEP_GRADE and not key in deep_regions:
		deep_regions.append(key)
		_pop("ui_bounty", "‼", Vector2(320, 450), 3.0)
	save_game()


# Banner, flash and fireworks over the guild.
# Good news no longer takes the whole screen: a small alert slides in on the right, under the clock, then away.
func _celebrate(text: String, sub := "", icon := "", hero := "") -> void:
	toasts.append({"text": text if sub == "" else text + " " + sub, "icon": icon, "hero": hero if sprites.has(hero) else "", "t": TOAST_TIME})
	if toasts.size() > 3:
		toasts.pop_front()


func _show_ending() -> void:
	var box := PanelContainer.new()
	box.position = Vector2(150, STRIP_TOP + 40)
	var v := VBoxContainer.new()
	box.add_child(v)
	var msg := Label.new()
	msg.text = "길드 %s급 달성!\n길드가 전설이 되었어요.\n%d일차 · 가진 돈 %dG" % [GUILD_RANKS[-1], day_of(game_time), wallet]
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(msg)
	var ok := Button.new()
	ok.text = "계속 운영하기"
	ok.pressed.connect(box.queue_free)
	v.add_child(ok)
	add_child(box)


static func season_of(day: int) -> int:
	return int((day - 1) / SEASON_DAYS) % 4


# A new day: roll its weather from the season, then maybe one event that fits it; it runs until the day ends.
func _roll_day() -> void:
	var d := day_of(game_time)
	weather_day = d
	weather = weighted_pick(SEASON_WEATHER[season_of(d)], randf())
	event = {}
	var kinds := EVENTS.keys()
	kinds.shuffle()
	kinds.sort_custom(func(p, q): return EVENTS[p].has("region") and not EVENTS[q].has("region")) # grand events get the first try
	for k in kinds:
		var e: Dictionary = EVENTS[k]
		if not event_unlocked(k) or (not e["season"].is_empty() and not season_of(d) in e["season"]) or (not e["weather"].is_empty() and not weather in e["weather"]):
			continue
		if e.has("region") and not e["region"] in unlocked_regions:
			continue
		if randf() >= float(e["chance"]):
			continue
		var day_end := DAY_LENGTH * (d + DAY_START_HOUR / 24.0)
		event = {"kind": k, "region": e.get("region", unlocked_regions.pick_random() if not unlocked_regions.is_empty() else "meadow"), "end_time": day_end, "sales0": stats["sales"]}
		event_seen[k] = int(event_seen.get(k, 0)) + 1
		_pop("ui_event_" + k if props.has("ui_event_" + k) else "ui_star", "", Vector2(320, 470), 2.5)
		break
	save_game()


# Goods today's event favours: buy chance × (1 + EVENT_SELL).
func event_sells(key: String) -> bool:
	return event_running() and key in EVENTS[event["kind"]].get("sells", [])


# Gold taken in (all sales) since the running or last event began.
func event_earned() -> int:
	return int(stats["sales"]) - int(event.get("sales0", stats["sales"]))


func event_running() -> bool:
	return not event.is_empty() and game_time < event.get("end_time", 0.0)




func event_on(kind: String) -> bool:
	var k: String = event.get("kind", "")
	return k != "" and (k == kind or kind in EVENTS[k].get("as", [])) and game_time < event.get("end_time", 0.0)


# Can this event be held at all? (a region's grand event needs all its relics)
func event_unlocked(kind: String) -> bool:
	return not EVENTS[kind].has("region") or region_relics_done(EVENTS[kind]["region"])


func event_desc() -> String:
	if event.is_empty():
		return ""
	var d: String = EVENTS[event["kind"]]["desc"]
	return d % REGIONS[event["region"]]["name"] if d.contains("%s") else d


# How a bounty compares to the fair share of the reward: 1.0 = fair.
static func job_appeal(reward: int, bounty: int) -> float:
	return bounty / maxf(reward * FAIR_SHARE, 1.0)


# Chance a mercenary at the board takes the poster.
static func take_chance(appeal: float) -> float:
	return clampf(appeal - 0.2, 0.05, 0.95)


# Seconds a job takes in the dungeon.
static func job_time(j: Dictionary) -> float:
	return clampf(30.0 + MONSTERS[j["monster"]]["power"] * j["count"] * 0.3, 30.0, 180.0) * (1.0 - 0.1 * rlv("maps")) \
		* REGION_FAR[MONSTERS[j["monster"]]["region"]] * (1.0 - STAMINA.get(j.get("stamina", ""), 0.0))


# Every job for a monster is the same size: the middle of its range (kept as "count" so the odds and rewards stay put).
static func job_count(m: String) -> int:
	return int(round((MONSTERS[m]["count"][0] + MONSTERS[m]["count"][1]) / 2.0))


# How many a job for this monster asks (S is the top grade: no growth past it).
func job_count_now(m: String) -> int:
	return job_count(m)


static func job_title(j: Dictionary) -> String:
	return "%s 토벌" % MONSTERS[j["monster"]]["name"]


func job_region(j: Dictionary) -> String:
	return MONSTERS[j["monster"]]["region"]


func posted_jobs() -> Array:
	return jobs.filter(func(j): return j["state"] == "posted")


func _find(list: Array, id: int) -> Variant:
	for j in list:
		if j["id"] == id:
			return j
	return null


# A client from an open region brings a request (deep monsters once the region's deep area is open).
func _new_job_offer() -> void:
	var ms := MONSTERS.keys().filter(func(m): return region_open(MONSTERS[m]["region"]) and \
		(not MONSTERS[m].get("deep", false) or MONSTERS[m]["region"] in deep_regions))
	var taken := (jobs + job_offers).map(func(o): return o["monster"])
	ms = ms.filter(func(m): return taken.count(m) < PER_MONSTER) # posters repeat, so a few per monster is plenty
	if ms.is_empty():
		return
	var surge := event_on("surge")
	if surge and randf() < 0.3: # the flooded region sends more requests
		var there := ms.filter(func(m): return MONSTERS[m]["region"] == event["region"])
		if not there.is_empty():
			ms = there
	var w := {}
	for k in ms: # a conquered region has less left to hunt
		w[k] = 1.0 if region_grade(MONSTERS[k]["region"]) >= GRADES.size() - 1 else 6.0
	var m: String = weighted_pick(w, randf())
	var n := job_count_now(m)
	var reward := int(round(MONSTERS[m]["power"] * n * REWARD_PER_POWER * randf_range(0.9, 1.2)))
	if surge and MONSTERS[m]["region"] == event["region"]:
		reward = int(round(reward * EVENT_SURGE))
	job_offers.append({"id": next_job_id, "monster": m, "count": n, "reward": reward, "new": true})
	next_job_id += 1
	jobs_version += 1
	_pop("mon_" + m, "!", Vector2(BOARD.get_center().x, 515), 2.0)


# Pins a client's request on the board with the bounty you chose and the lowest mercenary rank allowed to take it.
func post_job(id: int, bounty: int, min_rank := 0, supply := "", slot := -1, guard := true, stamina := "") -> void:
	var o = _find(job_offers, id)
	if game_over or o == null:
		return
	if not board_fits(slot, job_size(o)):
		slot = free_board_slot(job_size(o))
	if slot < 0:
		return
	job_offers.erase(o)
	var j: Dictionary = o.duplicate()
	for k in ["auto", "new", "bounty_pref"]:
		j.erase(k)
	j.merge({"bounty": clampi(bounty, 0, o["reward"]), "state": "posted", "t": 0.0, "sprite": "", "merc": -1,
		"min_rank": job_min_rank(o), "supply": "", "supply_n": 0}) # the tier is the difficulty: only members of that rank or higher take it (min_rank arg kept for old callers)
	j["supply_pref"] = supply if SUPPLY_BONUS.has(supply) else ""
	j["guard_pref"] = guard
	j["stamina_pref"] = stamina if STAMINA.has(stamina) else ""
	_resupply(j)
	j["slot"] = slot
	jobs.append(j)
	_bump("board")
	jobs_version += 1
	_pop("ui_gold", "-%d" % j["bounty"], Vector2(BOARD.get_center().x, 505), 2.0) # the bounty this poster will cost
	save_game()


# The map changes a hunt's bounty and potions. Not on the board: kept for when it is placed. Waiting on the board: at once.
# Out on the road: from the next round (_repost).
func edit_job(id: int, bounty: int, supply := "", guard := true, stamina := "") -> void:
	var j = _find(jobs, id)
	if j == null:
		j = _find(job_offers, id)
		if j == null:
			return
		j["bounty_pref"] = clampi(bounty, 0, int(j["reward"]))
		j["supply_pref"] = supply if SUPPLY_BONUS.has(supply) else ""
		j["guard_pref"] = guard
		j["stamina_pref"] = stamina if STAMINA.has(stamina) else ""
		jobs_version += 1
		save_game()
		return
	j["supply_pref"] = supply if SUPPLY_BONUS.has(supply) else ""
	j["guard_pref"] = guard
	j["stamina_pref"] = stamina if STAMINA.has(stamina) else ""
	if j["state"] == "posted":
		j["bounty"] = clampi(bounty, 0, int(j["reward"]))
		j.erase("bounty_pref")
		_return_supply(j)
		_resupply(j)
	else:
		j["bounty_pref"] = clampi(bounty, 0, int(j["reward"]))
	jobs_version += 1
	save_game()


# One board page's size (cells), and how many pages are open (현상금 1 + one per 게시판 확장).
func board_w() -> int:
	return BOARD_COLS


func board_h() -> int:
	return BOARD_ROWS


func board_pages() -> int:
	return 1 + lv("board_size")


# Which of the 3 poster papers (0..2) a job uses: its tier is its difficulty.
# Poster size by the monster: swarms are small, lone brutes and bosses big (the tier still shows in the border colour).
const POSTER_BY_MONSTER := {"golem": 1, "yeti": 1, "wyvern": 1, "slime_king": 1, "wolf_alpha": 1, "goblin_chief": 1,
	"mine_wyrm": 2, "frost_giant": 2, "dragon": 2, "elder_dragon": 2}


func poster_kind(j: Dictionary) -> int:
	return int(POSTER_BY_MONSTER.get(j["monster"], 0))


# Board cells a poster takes (wide × tall); the paper grows with the job's tier.
func job_size(j: Dictionary) -> Vector2i:
	return POSTER_SHAPES[poster_kind(j)]


func _board_used(ignore_id := -1) -> Dictionary:
	var used := {}
	for q in jobs:
		if q["id"] != ignore_id and q.has("slot"):
			var sh := job_size(q)
			for dy in sh.y:
				for dx in sh.x:
					used[int(q["slot"]) + dx + dy * BOARD_COLS] = true
	return used


# Does a poster of this shape fit with its top-left cell at slot? (an int size = that many cells in a row, for old callers)
func board_fits(slot: int, size: Variant, ignore_id := -1) -> bool:
	var sh: Vector2i = size if size is Vector2i else Vector2i(int(size), 1)
	var cell := slot % BOARD_PAGE
	if slot < 0 or slot / BOARD_PAGE >= board_pages() or cell % BOARD_COLS + sh.x > BOARD_COLS or cell / BOARD_COLS + sh.y > BOARD_ROWS:
		return false
	var used := _board_used(ignore_id)
	for dy in sh.y:
		for dx in sh.x:
			if used.has(slot + dx + dy * BOARD_COLS):
				return false
	return true


# The first place a poster of this shape fits, or -1 when the board is full for it.
func free_board_slot(size: Variant = Vector2i.ONE) -> int:
	for i in board_pages() * BOARD_PAGE:
		if board_fits(i, size):
			return i
	return -1


# Moves a poster on the board (the player arranges posters like a backpack); false if it doesn't fit there.
func move_job(id: int, slot: int) -> bool:
	var j = _find(jobs, id)
	if j == null or not board_fits(slot, job_size(j), id):
		return false
	j["slot"] = slot
	jobs_version += 1
	save_game()
	return true


# Sets the poster's chosen potions aside again, if there are enough.
static func hazard_item(j: Dictionary) -> String:
	return HAZARD.get(MONSTERS[j["monster"]]["region"], "")


# Units of a product the guild can hand over: warehouse plus shelves.
func have_unit(key: String) -> int:
	return int(backroom.get(key, 0)) + int(stock.get(key, 0))


func _pack_guard(j: Dictionary) -> void:
	j["guard"] = false
	var k := hazard_item(j)
	if not j.get("guard_pref", false) or k == "":
		return
	if backroom.get(k, 0) > 0:
		backroom[k] -= 1
		j["guard"] = true
	elif take_unit(k) >= 0:
		j["guard"] = true


func _resupply(j: Dictionary) -> void:
	_pack_guard(j)
	var sup := _best_tier(POTION_TIERS, j.get("supply_pref", ""), supply_count(j))
	if sup != "":
		j["supply"] = sup
		j["supply_n"] = supply_count(j)
		backroom[sup] -= j["supply_n"]
	j["stamina"] = _best_tier(STAMINA_TIERS, j.get("stamina_pref", ""), 1)
	if j["stamina"] != "":
		backroom[j["stamina"]] -= 1


# The chosen tier if the warehouse has n of it, else the best lower one it has ("" = none: the poster goes without).
func _best_tier(tiers: Array, pref: String, n: int) -> String:
	for i in range(tiers.find(pref), -1, -1):
		if backroom[tiers[i]] >= n:
			return tiers[i]
	return ""


# A finished poster goes back up for the next member (urgent ones and posters you took down are done for good).
func _repost(j: Dictionary) -> void:
	j["runs"] = int(j.get("runs", 0)) + 1 # times it has been done (or tried)
	j["state"] = "posted"
	j["merc"] = -1
	j["supply"] = ""
	j["supply_n"] = 0
	j["stamina"] = ""
	j["guard"] = false
	if j.has("bounty_pref"): # changed on the map while it was out: this round uses it
		j["bounty"] = clampi(int(j["bounty_pref"]), 0, int(j["reward"]))
		j.erase("bounty_pref")
	if j.get("stop", false): # taken off the board while out: back to the map's list
		jobs.erase(j)
		_to_offer(j, bool(j.get("stop_auto", false)))
	elif j.get("urgent", false): # 긴급 의뢰 were dropped (2026-12-11): one left over from an old save ends here
		jobs.erase(j)
	else:
		var n := job_count_now(j["monster"]) # the region may have climbed since: the next round is as big as it is now
		if n != int(j["count"]):
			j["reward"] = int(round(float(j["reward"]) * n / j["count"]))
			j["bounty"] = int(round(float(j.get("bounty", 0)) * n / j["count"]))
			j["count"] = n
		_resupply(j)
	jobs_version += 1


# Potions set aside for a poster nobody took go back to the warehouse.
func _return_supply(j: Dictionary) -> void:
	if SUPPLY_BONUS.has(j.get("supply", "")):
		backroom[j["supply"]] += int(j.get("supply_n", 0))
	if j.get("guard", false):
		backroom[hazard_item(j)] += 1
		j["guard"] = false
	if STAMINA.has(j.get("stamina", "")):
		backroom[j["stamina"]] += 1
	j["stamina"] = ""
	j["supply"] = ""
	j["supply_n"] = 0


# A hunt is like a warehouse good: once its request has come in it stays on the map for good. [자동 게시] on puts its
# card on the 현상금 screen's list; the player places it on the board (place_job), where it repeats round after round.
# X on the board takes it back to that list (cancel_job); [자동 게시] off takes it off the list and the board.
func job_auto(id: int) -> bool:
	var o = _find(job_offers, id)
	if o != null:
		return bool(o.get("auto", false))
	var j = _find(jobs, id)
	return j != null and not j.get("stop", false) or j != null and bool(j.get("stop_auto", false))


func set_job_auto(id: int, on: bool) -> void:
	var o = _find(job_offers, id)
	if o != null:
		o["auto"] = on
		o["new"] = false
	elif not on and _find(jobs, id) != null:
		cancel_job(id, false)
	jobs_version += 1
	save_game()


# The map list's 새 의뢰 mark goes once the player has looked at it.
func seen_job(id: int) -> void:
	var o = _find(job_offers, id)
	if o != null and o.get("new", false):
		o["new"] = false
		jobs_version += 1


# Hunts with [자동 게시] on that wait for a place on the board (the 현상금 screen's list).
func waiting_jobs() -> Array:
	return job_offers.filter(func(o): return o.get("auto", false))


# Puts a waiting hunt on the board at a cell, with the bounty and potions set for it on the map.
func place_job(id: int, slot: int) -> bool:
	var o = _find(job_offers, id)
	if o == null or not o.get("auto", false) or not board_fits(slot, job_size(o)):
		return false
	post_job(id, int(o.get("bounty_pref", bounty_presets(o["reward"])[1])), 0, str(o.get("supply_pref", "")), slot,
		bool(o.get("guard_pref", true)), str(o.get("stamina_pref", "")))
	return _find(jobs, id) != null


# Back to the map's list with what it was set to, and nothing taken yet.
func _to_offer(j: Dictionary, auto: bool) -> void:
	var o := {"id": j["id"], "monster": j["monster"], "count": j["count"], "reward": j["reward"], "auto": auto,
		"bounty_pref": int(j.get("bounty_pref", j.get("bounty", 0))), "supply_pref": j.get("supply_pref", ""),
		"guard_pref": j.get("guard_pref", true), "stamina_pref": j.get("stamina_pref", ""), "runs": int(j.get("runs", 0))}
	for k in ["urgent", "special"]:
		if j.has(k):
			o[k] = j[k]
	job_offers.append(o)
	jobs_version += 1


# Takes a poster off the board, back to the list (auto stays on: X on the board) or off it ([자동 게시] off).
# Someone out on it: it comes down when they are back.
func cancel_job(id: int, keep_auto := true) -> void:
	for j in jobs.filter(func(j): return j["id"] == id and j["state"] == "posted"):
		_return_supply(j)
		_to_offer(j, keep_auto)
	for j in jobs.filter(func(j): return j["id"] == id and j["state"] != "posted"):
		j["stop"] = true
		j["stop_auto"] = keep_auto
	jobs = jobs.filter(func(j): return j["id"] != id or j["state"] != "posted")
	jobs_version += 1
	save_game()


# ---------- mercenaries ----------

static func merc_stats(rank: int) -> Vector2i: # (hp, atk) for a fresh mercenary of this rank
	return Vector2i(int(round(40 * pow(MERC_GROWTH, rank))), int(round(8 * pow(MERC_GROWTH, rank))))


# The lowest member rank a poster can ask for: one rank per region along the road (meadow F .. dragon B), one more deep inside.
# The panel starts the rank choice here; the poster shows it, like the difficulty on a real wanted poster.
func job_min_rank(j: Dictionary) -> int:
	var m: Dictionary = MONSTERS[j["monster"]]
	return mini(REGIONS.keys().find(m["region"]) + (1 if m.get("deep", false) else 0), MERC_RANKS.size() - 1)


# Combat power of a mercenary: grows ~x1.7 per rank (F about 6, S about 135).
static func merc_power(m: Dictionary) -> float:
	return sqrt(float(m["hp"]) * m["atk"] * merc_spd(m)) / 3.0


# Attack speed: 1.0, plus the trinket worn and its reinforcement.
static func merc_spd(m: Dictionary) -> float:
	return 1.0 + SPD_TIER[clampi(int(m.get("gear", {}).get("trinket", 0)), 0, SPD_TIER.size() - 1)] 		+ FORGE_SPD * int(m.get("plus", {}).get("trinket", 0))


# What gear has added to each stat, for the (+n) beside it: hp, atk (kept as they grow), spd.
static func gear_bonus(m: Dictionary) -> Dictionary:
	var b: Dictionary = m.get("bonus", {})
	return {"hp": int(b.get("hp", 0)), "atk": int(b.get("atk", 0)), "spd": merc_spd(m) - 1.0}


# Attack speed per monster, for show and feel: quick ones carry less HP so the fight is just as hard.
const MONSTER_SPD := {"slime": 0.7, "rat": 1.4, "wolf": 1.4, "goblin": 1.1, "kobold": 1.0, "golem": 0.5, "icewolf": 1.3, "yeti": 0.8,
	"wyvern": 1.5, "dragon": 0.9, "slime_king": 0.6, "wolf_alpha": 1.5, "goblin_chief": 1.0, "mine_wyrm": 0.7, "frost_giant": 0.6, "elder_dragon": 1.0}


static func monster_spd(key: String) -> float:
	return float(MONSTER_SPD.get(key, 1.0))


static func monster_stats(key: String) -> Vector2i: # (hp, atk) shown for a monster; hp / 공속 keeps hp×atk×공속 tied to power
	return Vector2i(maxi(int(round(MONSTERS[key]["power"] * 10 / monster_spd(key))), 1), MONSTERS[key]["power"] * 2)


# How hard a job is: monster power, and more of them is harder but not linearly.
static func job_difficulty(j: Dictionary) -> float:
	return MONSTERS[j["monster"]]["power"] * sqrt(float(j["count"]))


static func job_success(m: Dictionary, j: Dictionary) -> float:
	var r := merc_power(m) / maxf(job_difficulty(j), 0.1)
	var lab := 0.04 * rlv("tactics") + (0.06 * rlv("dragon") if MONSTERS[j["monster"]]["region"] == "dragon" else 0.0)
	var sup: float = CAMP_BONUS if m.get("rested", false) else 0.0
	return clampf(r / (r + 0.5) - (0.1 if m.get("trait", "") == "brag" else 0.0) + lab + sup + 0.08 * bounty_level(j) 		- (0.0 if j.get("guard", false) else HAZARD_PENALTY), 0.05, 0.97)


# -1 (적음) .. 0 (중간) .. +1 (많음): a better-paid member tries harder and takes fewer risks.
static func bounty_level(j: Dictionary) -> float:
	if not j.has("bounty") or int(j.get("reward", 0)) <= 0:
		return 0.0
	return clampf((float(j["bounty"]) / j["reward"] - FAIR_SHARE) / 0.2, -1.0, 1.0)


# Potions sent with a job: 1..3 by how big it is.
static func supply_count(j: Dictionary) -> int:
	var p: float = MONSTERS[j["monster"]]["power"] * j["count"]
	return 1 + int(p >= 60) + int(p >= 200)


# Can a member of this rank, already owning gear tier owned, use this piece? (only a better piece of their rank)
static func gear_fits(key: String, rank: int, owned: int) -> bool:
	var p: Dictionary = PRODUCTS[key]
	return p.has("gear") and rank >= p["gear_rank"][0] and rank <= p["gear_rank"][1] and p["gear_tier"] > owned


# One roll r in [0,1) against success chance p: the top quarter of a win is a great win;
# a miss is a half win, a plain loss or (rarely) a serious injury, by how far it missed.
static func roll_result(p: float, r: float, great_share := 0.25) -> String:
	if r < p:
		return "great" if r < p * great_share else "success"
	var q := (r - p) / maxf(1.0 - p, 0.001)
	return "half" if q < 0.4 else "fail" if q < 0.85 else "critical"


# Chance a serious injury is fatal, with this supply potion along.
func death_chance(sup: String, region := "") -> float:
	return 1.0 - clampf(REGION_SURVIVE.get(region, 0.5) + POTION_SURVIVE.get(sup, 0.0) * (1.0 + 0.3 * rlv("potion")), 0.0, 0.95)


# 생존률: how often a badly hurt member still comes home from this region, with this 체력 물약 ("" = none).
func survival(region: String, sup := "") -> float:
	return 1.0 - death_chance(sup, region)


# Chance this member dies on this job: a miss that lands in roll_result's critical band, then the fatal roll.
func death_risk(m: Dictionary, j: Dictionary, sup := "") -> float:
	return (1.0 - job_success(m, j)) * 0.6 * death_chance(sup, job_region(j)) * (1.0 - BOUNTY_DEATH * bounty_level(j)) * (1.0 if j.get("guard", false) else HAZARD_DEATH)


# Lost on the hunt: off the roster for good (gear and growth with them), into the records; the poster goes back up.
func _merc_dies(m: Dictionary, j: Dictionary) -> void:
	fallen.append({"name": merc_label(m), "sprite": m["sprite"], "revealed": m.get("revealed", true), "rank": m["rank"], "day": day_of(game_time), "monster": j["monster"], "merc": m.duplicate(true)})
	mercs.erase(m)
	_repost(j)
	jobs_version += 1
	_celebrate(merc_label(m), "", "emote_sad")
	save_game()


static func grow_stat(v: int, pct: int) -> int:
	return v + maxi(1, int(round(v * pct / 100.0))) if pct > 0 else v


# 명예 for a finished bounty: the job's worth (its reward), with region and relic boosts.
func job_honor(j: Dictionary) -> int:
	return int(j["reward"] * (1.0 + BOUNTY_HONOR * bounty_level(j)) * (1.15 if region_has(job_region(j), "fee") else 1.0) * (1.2 if region_has(job_region(j), "dev_fee") else 1.0) * (1.0 + RELIC_BONUS * relic_n("fee")))


# Bounties of members out on jobs, owed when they come back.
# Gold free to spend: the bounties of members out on jobs are already promised (so posters never drive the purse negative).
func spare() -> float:
	return wallet - bounty_owed()


func bounty_owed() -> int:
	var n := 0
	for j in jobs:
		if j["state"] == "taken":
			n += int(j["bounty"])
	return n


static func bounty_presets(reward: int) -> Array: # 적음 / 중간 (fair) / 많음
	return [int(round(reward * 0.4)), int(round(reward * FAIR_SHARE)), int(round(reward * 0.8))]


# Successes needed to reach the next rank.
static func merc_exp_need(rank: int) -> int:
	return 2 + rank * 2


func merc_by_id(id: int):
	return _find(mercs, id)


func _recruit(rank: int) -> void:
	var st := merc_stats(rank)
	var used := mercs.map(func(m): return m["name"])
	var free := MERC_NAMES.filter(func(n): return not n in used)
	var sprite_pool: Array = TOWNSFOLK + REGION_SPRITES.values().reduce(func(a, b): return a + b, [])
	var quirk: String = MERC_TRAITS.keys().pick_random()
	mercs.append({"id": next_merc_id, "name": free.pick_random() if not free.is_empty() else "용병 %d" % next_merc_id,
		"sprite": sprite_pool.pick_random(), "rank": rank, "hp": int(st.x * randf_range(0.9, 1.1)),
		"atk": int(st.y * randf_range(0.9, 1.1) * (1.2 if quirk == "brag" else 1.0)), "exp": 0, "state": "idle", "rest_t": 0.0,
		"gear": {"weapon": 0, "armor": 0, "trinket": 0}, "plus": {"weapon": 0, "armor": 0, "trinket": 0}, "bonus": {"hp": 0, "atk": 0},
		"trait": quirk, "revealed": false, "joined": day_of(game_time), "wins": 0, "fails": 0, "kills": 0, "spent": 0})
	next_merc_id += 1


# Strangers until they earn our trust: a first rank-up or three wins shows who they are.
func merc_label(m) -> String:
	return "용병" if m == null else m["name"] if m.get("revealed", true) else "낯선 용병"


func _reveal(m: Dictionary) -> void:
	m["revealed"] = true
	for c in customers.filter(func(c): return c.get("merc_id", -1) == m["id"]):
		c["veiled"] = false
	_celebrate(m["name"], "", "ui_member")


# ---------- region trees ----------

func region_has(r: String, node: String) -> bool:
	return node in region_nodes.get(r, [])


func region_points(r: String) -> int:
	return region_grade(r) - region_nodes.get(r, []).filter(func(n): return not REGION_NODES.get(n, {}).has("tokens")).size()


func can_buy_region_node(r: String, node: String) -> bool:
	var n: Dictionary = REGION_NODES[node]
	var paid: bool = int(tokens.get(r, 0)) >= int(n["tokens"]) if n.has("tokens") else region_points(r) > 0
	return region_open(r) and not region_has(r, node) and paid and region_grade(r) >= n["grade"] \
		and (n["parent"] == "" or region_has(r, n["parent"]))


func buy_region_node(r: String, node: String) -> bool:
	if game_over or not can_buy_region_node(r, node):
		return false
	if not region_nodes.has(r):
		region_nodes[r] = []
	region_nodes[r].append(node)
	if REGION_NODES[node].has("tokens"):
		tokens[r] = int(tokens.get(r, 0)) - int(REGION_NODES[node]["tokens"])
	match node:
		"recruit":
			var rk: int = RECRUITS.get(r, [0])[0]
			hire_pool.push_front({"rank": rk, "cost": hire_cost(rk), "keep": true})
	popups.append({"text": "%s: %s" % [REGIONS[r]["name"], REGION_NODES[node]["name"]], "pos": Vector2(320, 450), "t": 2.5})
	save_game()
	return true


func _update_carts(delta: float) -> void:
	for cart in carts:
		cart["x"] -= 30.0 * delta
		if cart["x"] < GATE_X + 40:
			portal_t = 1.0
	carts = carts.filter(func(cart): return cart["x"] > GATE_X)


# The guild rank opens supplier tiers for free; the upgrade then starts from there, so buying it always adds a tier.
func _sync_supplier() -> void:
	upgrades["supplier"]["level"] = mini(maxi(lv("supplier"), rep_level()), upgrades["supplier"]["max"])


func member_cap() -> int:
	return MEMBER_CAP[rep_level()] + rlv("barracks")


static func hire_cost(rank: int) -> int:
	return int(HIRE_COST[clampi(rank, 0, HIRE_COST.size() - 1)] * (1.0 - 0.2 * rlv("contract")))


# Applicant rank: 소문 moves weight from F/E to the higher ranks.
static func hire_rank(r: float) -> int:
	var w := {}
	for i in HIRE_ODDS.size():
		w[str(i)] = HIRE_ODDS[i] * (1.0 + 0.5 * rlv("rumor") * maxi(i - 1, 0)) / (1.0 + 0.3 * rlv("rumor") * int(i <= 1))
	return int(weighted_pick(w, r))


func _refresh_hires() -> void:
	hire_pool = hire_pool.filter(func(h): return h.get("keep", false)) # region and node recruits stay until hired
	for i in 3 + rlv("contacts"):
		var rk := hire_rank(randf())
		hire_pool.append({"rank": rk, "cost": hire_cost(rk)})
	jobs_version += 1


func hire(i: int) -> bool:
	if game_over or i < 0 or i >= hire_pool.size() or mercs.size() >= member_cap():
		return false
	var h: Dictionary = hire_pool[i]
	if spare() < h["cost"]:
		return false
	wallet -= h["cost"]
	_add_extra("고용비", -h["cost"])
	hire_pool.remove_at(i)
	_recruit(h["rank"]) # still a stranger until trust is earned
	_pop("ui_member", "+1", Vector2(320, 448), 2.5)
	jobs_version += 1
	save_game()
	return true


static func revive_cost(rank: int) -> int:
	return REVIVE_COST[clampi(rank, 0, REVIVE_COST.size() - 1)]


# 부활 의식: back with gear and growth, but a day in bed.
func revive(i: int) -> bool:
	if game_over or i < 0 or i >= fallen.size() or not fallen[i].has("merc") or mercs.size() >= member_cap():
		return false
	var c := revive_cost(int(fallen[i]["rank"]))
	if honor < c:
		return false
	honor -= c
	var m: Dictionary = fallen[i]["merc"]
	m["state"] = "rest"
	m["rest_t"] = DAY_LENGTH
	mercs.append(m)
	fallen.remove_at(i)
	_celebrate(merc_label(m), "", "ui_member")
	jobs_version += 1
	save_game()
	return true


# Applicants join while there is room (new region, new day, guild rank-up).
func _fill_roster() -> void:
	while not applicants.is_empty() and mercs.size() < member_cap():
		_recruit(applicants.pop_front())
		_pop("ui_member", "+1", Vector2(320, 448), 2.5)


# A member used the guild: stats grow for good, and we remember what they spent.
# A member who bought a better piece of gear now wears it (the store remembers the tier).
func _equip(c: Dictionary, key: String) -> void:
	var m = merc_by_id(c.get("merc", -1))
	if m == null or not PRODUCTS[key].has("gear"):
		return
	var slot: String = PRODUCTS[key]["gear"]
	m["gear"][slot] = maxi(m["gear"].get(slot, 0), PRODUCTS[key]["gear_tier"])
	_pop("item_" + key, "↑", Vector2(c["x"], 490), 1.6)


func _merc_use(c: Dictionary, g: Array, gold: int, key := "") -> void:
	var m = merc_by_id(c.get("merc", -1))
	if m == null:
		return
	var boost := 1.0 + 0.25 * rlv("train")
	var hp0: int = m["hp"]
	var atk0: int = m["atk"]
	m["hp"] = grow_stat(m["hp"], int(round(g[0] * boost)))
	m["atk"] = grow_stat(m["atk"], int(round(g[1] * boost)))
	if key != "" and PRODUCTS[key].has("gear"):
		_add_bonus(m, m["hp"] - hp0, m["atk"] - atk0)
	m["spent"] = m.get("spent", 0) + gold


func _add_bonus(m: Dictionary, hp: int, atk: int) -> void:
	if not m.has("bonus"):
		m["bonus"] = {"hp": 0, "atk": 0}
	m["bonus"]["hp"] += hp
	m["bonus"]["atk"] += atk


# A region opening brings its mercenaries to the guild.
func _recruit_region(key: String) -> void:
	if key == "meadow" and mercs.is_empty(): # the founding members join for free
		applicants.append_array(RECRUITS.get(key, []))
		_fill_roster()
		return
	for rk in RECRUITS.get(key, []): # the region's veterans wait on the hiring board
		hire_pool.push_front({"rank": rk, "cost": hire_cost(rk), "keep": true})
	_pop("ui_member", "+%d" % RECRUITS.get(key, []).size(), Vector2(320, 460), 2.5)
	jobs_version += 1


# Idle mercenaries allowed on a job (rank at least its minimum).
func mercs_for(min_rank: int) -> Array:
	return mercs.filter(func(m): return m["state"] == "idle" and m["rank"] >= min_rank)


func _merc_success(m: Dictionary, j: Dictionary, bonus := 0) -> void:
	m["exp"] += bonus + (2 if job_success(m, j) < 0.5 else 1) + (1 if m.get("trait", "") == "debt" else 0) # a hard job teaches more
	m["wins"] = m.get("wins", 0) + 1
	audit["jobs"] += 1
	m["kills"] = m.get("kills", 0) + int(j["count"])
	if not m.get("revealed", true) and m["wins"] >= 3:
		_reveal(m)
	m["hp"] = int(m["hp"] * 1.03)
	m["atk"] = int(m["atk"] * 1.03)
	if m["rank"] < MERC_RANKS.size() - 1 and m["exp"] >= merc_exp_need(m["rank"]):
		m["exp"] = 0
		m["rank"] += 1
		m["hp"] = int(m["hp"] * MERC_GROWTH)
		m["atk"] = int(m["atk"] * MERC_GROWTH)
		if not m.get("revealed", true):
			_reveal(m)
		_celebrate("%s  %s" % [m["name"], MERC_RANKS[m["rank"]]], "", "ui_up", m["sprite"]) # the hero steps up, big, cheering
	_forge(m)


# 남은 작업 탭(개발 메모): [묶음, 내용]. 끝난 것은 지운다.
const TODO := [
	["아이디어", "업적: 토벌 수·매출·유물·지부 같은 기록을 달성하면 보상"],
	["확정, 아직 안 만듦", "다락방(3층) 여관: 연구로 해금, 침대 2~3개, 호프 손님·여행자가 자고 아침에 숙박비"],
	["확정, 아직 안 만듦", "다국어: 글자를 아이콘·숫자로 줄여 둔 상태, 번역은 시작 전"],
	["밸런스", "물약 3종·큰 포스터 뒤 40일 클리어가 안 됨: 의뢰 시간(거리)이나 게시판 크기 조정"],
	["밸런스", "느긋한 플레이가 15일 주급에서 해산되는 경우가 있음"],
	["밸런스", "사망 확대 뒤 길드원이 얼마나 죽는지, 부활 비용이 맞는지"],
	["밸런스", "S+ 단계(+25%)를 길드원 성장이 따라가는지"],
	["밸런스", "후반 가게 매출이 300~700으로 낮음(원인 미확인)"],
	["밸런스", "주급이 적극 플레이에서는 부담이 거의 없음: 올릴지"],
	["밸런스", "상급품(약초 연고·횃불·주문서·해독제)이 재료 부족으로 적게 팔림"],
	["밸런스", "미스릴 갑옷이 팔리는지 레시피 변경 뒤 재확인"],
	["밸런스", "지부 수입(하루 24~150G)이 너무 적은지"],
	["확인 안 함", "설산·용의 둥지 지부 화면, 지부 길드원 고르는 화면"],
	["확인 안 함", "현상금 화면 [현상금 2] 이후 판, 요리 세트 칸, 마우스 호버 팁 실제 화면"],
	["확인 안 함", "세트 우선순위가 주문에 반영되는 장면"],
	["확인 안 함", "커진 캐릭터가 2층 의자·계단·바텐더 자리와 맞는지"],
	["다듬기", "호프 손님끼리 2층에서 겹쳐 보임"],
	["다듬기", "지부 판매 동전 연출이 바로 날아감(돈은 하루 마감 때 들어옴)"],
	["다듬기", "연출 후보 15개 중 넣을 것 고르기"],
	["다듬기", "해독제·약초 연고·횃불·서리 결정이 의뢰 대비품에서 빠진 뒤 쓸모"],
]
const RARITY_NAMES := ["일반", "고급", "희귀"] # three grades only (the old 영웅·전설 colours stay for old callers)
const RARITY_COLORS := [Color(0.75, 0.75, 0.72), Color(0.4, 0.85, 0.4), Color(0.35, 0.6, 1.0), Color(0.75, 0.4, 1.0), Color(1.0, 0.7, 0.2)]

# How rare a good is, from its price: 0 common .. 4 legendary (frame colour in the panel).
static func product_rarity(key: String) -> int:
	if PRODUCTS[key].has("grade"):
		return PRODUCTS[key]["grade"]
	if PRODUCTS[key].has("gear"):
		return clampi(int(PRODUCTS[key]["gear_tier"]) - 1, 0, 2)
	var p: int = PRODUCTS[key]["price"]
	return 0 if p <= 8 else 1 if p <= 20 else 2


static func gear_key(slot: String, tier: int) -> String: # the product that is this slot's gear of this tier ("" = none)
	for k in PRODUCTS:
		if PRODUCTS[k].get("gear", "") == slot and PRODUCTS[k]["gear_tier"] == tier:
			return k
	return ""


static func forge_ore(plus: int) -> int: # iron ore for the next reinforcement
	return 1 + plus / 2


# Back from a won job, a member has one piece of gear reinforced at the forge: ore from the warehouse, a fee to the guild.
func _forge(m: Dictionary) -> void:
	for slot in ["weapon", "armor", "trinket"]:
		var key := gear_key(slot, m["gear"].get(slot, 0))
		var plus: int = m["plus"].get(slot, 0)
		if key == "" or plus >= FORGE_STEP * lv("forge") or materials["ore"] < forge_ore(plus):
			continue
		materials["ore"] -= forge_ore(plus)
		m["plus"][slot] = plus + 1
		var hp0: int = m["hp"]
		var atk0: int = m["atk"]
		if slot == "weapon":
			m["atk"] = grow_stat(m["atk"], FORGE_GROW)
		elif slot == "armor":
			m["hp"] = grow_stat(m["hp"], FORGE_GROW)
		_add_bonus(m, m["hp"] - hp0, m["atk"] - atk0) # a trinket's step is 공속, computed from plus
		var fee: int = int(PRODUCTS[key]["price"] * 0.5)
		wallet += fee
		stats["sales"] += fee
		m["spent"] = m.get("spent", 0) + fee
		_add_extra("대장간", fee)
		_pop("item_" + key, "+%d  +%dG" % [plus + 1, fee], Vector2(WORKSHOP_X + 50, WORKSHOP_FEET - 50), 2.0)
		return


# ---------- the board ----------

func _update_jobs(delta: float) -> void:
	job_offer_timer -= delta
	if job_offer_timer <= 0.0:
		job_offer_timer = JOB_OFFER_EVERY[rep_level()]
		_new_job_offer()
	hire_t -= delta
	if hire_t <= 0.0:
		hire_t = HIRE_EVERY
		_refresh_hires()
	for m in mercs:
		if m["state"] == "rest":
			m["rest_t"] -= delta
			if m["rest_t"] <= 0.0:
				m["state"] = "idle"
				m["hurt"] = false
	for j in jobs:
		if j["state"] == "taken":
			j["t"] -= delta
			if j["t"] <= 0.0: # back from the dungeon: walks in through the gate to report
				var m = merc_by_id(j["merc"])
				j["state"] = "returning"
				var sup: String = j.get("supply", "")
				j["result"] = "success" if m == null else roll_result(job_success(m, j), randf())
				if j["result"] in ["fail", "critical"] and m != null and randf() < death_chance(sup, job_region(j)) * (1.0 - BOUNTY_DEATH * bounty_level(j)) * (1.0 if j.get("guard", false) else HAZARD_DEATH):
					_merc_dies(m, j) # never comes back through the portal
					continue
				if j["result"] == "critical":
					j["result"] = "fail" # no 중상: they die or they walk home
				jobs_version += 1
				portal_t = 1.0
				customers.append({"x": GATE_X, "target": BOARD.get_center().x, "type": "returner", "region": job_region(j),
					"state": "report", "items": [], "sprite": j["sprite"] if sprites.has(j["sprite"]) else TOWNSFOLK[0],
					"left": true, "patience": 0.0, "timer": 1.5, "msg": "", "job": j["id"], "y": STAND_Y,
					"merc": j["merc"], "merc_id": j["merc"], "veiled": m != null and not m.get("revealed", true)})
				for k in 2: # dungeon mud tracked in through the front door
					_add_dirt(BUILDING_X + 30 + k * 60, STAND_Y, "mud")


# A mercenary reports back. Won: the client's reward comes in, the bounty goes out, loot is offered, the mercenary grows.
# Lost: hurt, no money; the poster goes back up for someone else.
func _complete_job(c: Dictionary) -> void:
	var j = _find(jobs, c["job"])
	var m = merc_by_id(c.get("merc", -1))
	if m != null:
		m.erase("rested") # the campfire night's rest is spent on this job
	var result: String = j.get("result", "success") if j != null else "success"
	if result in ["fail", "critical"]:
		_repost(j) # the potions were drunk on the way
		if m != null:
			m["state"] = "rest"
			m["rest_t"] = MERC_REST * (0.5 if m.get("trait", "") in ["timid", "loyal"] else 1.0)
			m["fails"] = m.get("fails", 0) + 1
		_pop("mon_" + j["monster"], "✗", Vector2(c["x"], 505), 3.5) # j is never null here: a missing job counts as a success above
		_leave(c, "sick")
		return
	if result == "half" and j != null and j["count"] > 1:
		var done: int = j["count"] / 2
		var share: float = float(done) / j["count"]
		var pay: int = int(j["bounty"] * share)
		var hon: int = int(job_honor(j) * share)
		wallet -= pay
		honor += hon
		_add_extra("의뢰비", -pay)
		_add_progress(job_region(j), {"monster": j["monster"], "count": done})
		_repost(j)
		_pop("ui_star", "×%d  +%d" % [done, hon], Vector2(c["x"], 505), 2.5)
		_emote(c, "sad")
		_offer_loot(c, 1)
		if m != null:
			m["state"] = "visit"
			m["kills"] = m.get("kills", 0) + done
		if not _try_pub(c, 0.4):
			_leave(c)
		return
	if j != null:
		var hon := job_honor(j)
		if result == "great":
			hon += hon / 2
		wallet -= int(j["bounty"])
		honor += hon
		_add_extra("의뢰비", -int(j["bounty"]))
		_add_progress(job_region(j), j)
		if j.get("urgent", false):
			for mat in j.get("special", {}):
				materials[mat] += int(j["special"][mat])
				_pop("mat_" + mat, "×%d" % j["special"][mat], Vector2(c["x"], 490), 2.5)
		_pop("ui_star", "+%d" % hon, Vector2(c["x"], 505), 2.5)
		_emote(c, "sparkle" if result == "great" else "happy")
		var n_sup := supply_count(j)
		_count_hunt(j)
		_repost(j)
		# a bigger job brings back more loot: workshop, kitchen and forge all live on it
		var lr := loot_range(j, false) # _offer_loot adds the region nodes itself
		_offer_loot(c, randi_range(lr.x, lr.y) + (3 if result == "great" else 0))
	if m != null:
		m["state"] = "visit"
		if j != null:
			_merc_success(m, j, 1 if result == "great" else 0)
	if not _try_pub(c, 0.7): # most celebrate upstairs first
		_leave(c)


# A mercenary done shopping walks to the board to look at the posters.
func _go_board(c: Dictionary) -> void:
	c["state"] = "board"
	c["target"] = BOARD.get_center().x + randf_range(-14, 14)
	c["timer"] = randf_range(1.5, 3.0)


func _board_decide(c: Dictionary) -> void:
	var m = merc_by_id(c.get("merc", -1))
	var posted := posted_jobs().filter(func(j): return m == null or m["rank"] >= j["min_rank"])
	if posted.is_empty():
		_leave(c, "question")
		return
	var j = _find(posted, c.get("job", -1))
	if j == null: # regions still being conquered draw the eye, and so do jobs this member can win
		var w := {}
		for p in posted:
			w[str(p["id"])] = (6.0 if region_grade(job_region(p)) < GRADES.size() - 1 else 1.0) * 				(2.0 if m != null and job_success(m, p) >= 0.5 else 1.0)
		j = _find(posted, int(weighted_pick(w, randf())))
	var quirk: String = m.get("trait", "") if m != null else ""
	if m != null and job_success(m, j) < (0.5 if quirk == "timid" else 0.25):
		if not _try_pub(c, 0.3):
			_leave(c, "scared")
		return
	# the guild pays on return: no gold (or only the coming week's pay), no one goes
	if wallet - bounty_owed() - (next_payment() if days_until_due() <= 2 else 0) < int(j["bounty"]):
		if not _try_pub(c, 0.3):
			_leave(c, "question")
		return
	var appeal := job_appeal(j["reward"], j["bounty"])
	var take := 0.0 if quirk == "debt" and appeal < 1.0 else maxf(take_chance(appeal), 0.6) if quirk == "loyal" else take_chance(appeal)
	take = minf(take + BOARD_APPEAL * lv("board_appeal"), 0.95) if take > 0.0 else 0.0
	if randf() < take:
		j["state"] = "taken"
		j["t"] = job_time(j)
		j["t0"] = j["t"] # for the panel's progress bar
		j["sprite"] = c["sprite"]
		j["merc"] = m["id"] if m != null else -1
		if m != null:
			m["state"] = "job"
		jobs_version += 1
		_emote(c, "sparkle")
		if SUPPLY_BONUS.has(j.get("supply", "")): # the supplies are theirs now: always sold
			var g: int = PRODUCTS[j["supply"]]["price"] * int(j["supply_n"])
			wallet += g
			stats["sales"] += g
			_add_extra("보급 물약", g)
			_pop("item_" + j["supply"], "×%d +%dG" % [j["supply_n"], g], Vector2(c["x"], 500), 1.8)
		if STAMINA.has(j.get("stamina", "")):
			wallet += PRODUCTS[j["stamina"]]["price"]
			stats["sales"] += PRODUCTS[j["stamina"]]["price"]
			_add_extra("보급 물약", PRODUCTS[j["stamina"]]["price"])
		if j.get("guard", false): # the region kit is theirs too
			var gk := hazard_item(j)
			var gg: int = PRODUCTS[gk]["price"]
			wallet += gg
			stats["sales"] += gg
			_add_extra("보급 물약", gg)
		c["state"] = "leave" # out the front door, into the portal that opens for them
		c["target"] = GATE_X
		c["merc"] = -1 # no longer just visiting
	elif not _try_pub(c, 0.3):
		_leave(c, "angry")


# ---------- pub, dirt and cleaning ----------

# Floor 2 is everything at or above the slab; walking between floors goes over the stairs.
static func upstairs(p: Vector2) -> bool:
	return p.y <= SLAB_Y + 4.0


static func floor_of(p: Vector2) -> int: # 0 = 1층, 1 = 2층, 2 = 3층
	return 2 if p.y <= SLAB2_Y + 4.0 else (1 if p.y <= SLAB_Y + 4.0 else 0)


# Waypoints from a to b (b last), taking the stairs when the floor changes.
static func route(a: Vector2, b: Vector2) -> Array:
	var foot := Vector2(STAIR_BOT_X, BACK_Y + 6.0)
	var top := Vector2(STAIR_TOP_X, F2_FEET)
	var foot2 := Vector2(STAIR2_BOT_X, F2_FEET)
	var top2 := Vector2(STAIR2_TOP_X, F3_FEET)
	var f := floor_of(a)
	var to := floor_of(b)
	var pts := []
	while f < to: # up a storey at a time
		pts.append_array([Vector2(STAIR_BOT_X + 6.0, a.y), foot, top] if f == 0 else [foot2, top2])
		f += 1
	while f > to:
		pts.append_array([top2, foot2] if f == 2 else [top, foot, Vector2(STAIR_BOT_X + 6.0, b.y)])
		f -= 1
	pts.append(b)
	return pts


# Sends a visitor along a route; their state machine picks up when the path is used up.
func _go(c: Dictionary, to: Vector2) -> void:
	c["path"] = route(Vector2(c["x"], c.get("y", STAND_Y)), to)
	c["target"] = to.x


func pub_table_x(i: int) -> float:
	return PUB_X + 90.0 + i * 56.0 # 4 tables, two guests each: every seat 28 px apart, the last by x 612


func pub_tables() -> int:
	return 1 + lv("pub_tables")


func pub_chairs() -> int: # seats at every table, 1..2 (more piled the guests on top of each other)
	return 1 + lv("pub_chairs")


# Where the guests sit at one table (feet): one each side.
const CHAIR_SPOTS := [Vector2(-14, 0), Vector2(14, 0)]


func pub_seats() -> Array:
	var seats := []
	for i in pub_tables():
		for k in pub_chairs():
			seats.append(Vector2(pub_table_x(i), F2_FEET) + CHAIR_SPOTS[k])
	return seats


func _free_seat() -> int:
	var used := customers.filter(func(c): return c.has("seat")).map(func(c): return c["seat"])
	for i in pub_seats().size():
		if not i in used:
			return i
	return -1


# 0..100: every stain and a smelly toilet take some off.
func cleanliness() -> float:
	var per := 3.0 if lv("candle") > 0 else 6.0
	return clampf(100.0 - dirt.size() * per - maxf(toilet_dirt - 3.0, 0.0) * 6.0, 0.0, 100.0)


# Buy and pub chances are scaled by this (0.6 when filthy .. 1.0 spotless).
func clean_factor() -> float:
	return 0.6 + 0.4 * cleanliness() / 100.0


func _add_dirt(x: float, y: float, kind: String) -> void:
	if dirt.size() < MAX_DIRT and x > BUILDING_X + 4 and x < BUILDING_END - 4:
		dirt.append({"x": x + randf_range(-4, 4), "y": y, "kind": kind})


# Maybe sends a visitor up to the pub instead of home; returns whether they went.
func _try_pub(c: Dictionary, chance: float) -> bool:
	var seat := _free_seat()
	if lv("pub") == 0 or seat < 0:
		return false
	chance *= CROWD * (1.6 if is_night() else 1.0) * (1.0 + 0.3 * lv("pub_bard")) * clean_factor() * (1.0 + RELIC_BONUS * relic_n("pub"))
	if randf() >= chance:
		return false
	c["state"] = "to_pub"
	audit["pub"] += 1
	records["pub"] += 1
	c["seat"] = seat
	c["entered"] = false
	_go(c, pub_seats()[seat])
	return true


const BUMP_TIME := 0.5
func _bump(key: String) -> void:
	place_t[key] = BUMP_TIME


# Scales what's drawn next around its foot point while it bounces (1 → 1.25 → 1); false when it isn't bouncing.
func _bump_on(key: String, foot: Vector2) -> bool:
	var t: float = place_t.get(key, 0.0)
	if t <= 0.0:
		return false
	var k := 1.0 + 0.25 * sin((1.0 - t / BUMP_TIME) * PI)
	draw_set_transform(foot * (1.0 - k), 0.0, Vector2(k, k))
	return true


# Top of the game strip, over the sky: the guild's rank emblem and name on the left, the next weekly payment on the right.
# Holding a header icon for a second names it (the panel has its own hold tips for its controls).
var hud_tips := []   # [[Rect2, text]], rebuilt every draw
var hold_pos := Vector2.ZERO
var hold_t := -1.0   # seconds the pointer has been down; -1 = up
var hold_tip := ""


func _draw_guild_header(font: Font) -> void:
	var y := STRIP_TOP + 4.0
	var band := Rect2(4, y, W - 8, 22)
	hud_tips = [[Rect2(band.position, Vector2(26, 22)), "길드 %s급" % rank_name()]]
	var seg := band.end.x # right edge of the header item being laid out
	draw_rect(band, Color(0.08, 0.06, 0.06, 0.7))
	draw_rect(band, Color(0.95, 0.8, 0.35, 0.8), false, 1.0)
	var shown_name: String = guild_name if view == "" else "%s 지부" % REGIONS[view]["name"]
	var shown_rank: String = rank_name() if view == "" else branch_rank(view)
	var emblem: Texture2D = props.get("ui_rank_" + shown_rank)
	if emblem != null:
		draw_texture_rect(emblem, Rect2(band.position + Vector2(3, 1), Vector2(20, 20)), false)
	else:
		draw_string(font, band.position + Vector2(6, 16), shown_rank, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 0.85, 0.4))
	draw_string(font, band.position + Vector2(28, 16), shown_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 0.92, 0.75))
	# "?" by the name: tap for the promotion gauges
	var qx := band.position.x + 34 + font.get_string_size(shown_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	name_rect = Rect2(band.position.x, band.position.y, qx - band.position.x - 2, 22)
	if not open_branches().is_empty(): # a rounded frame marks the name as the screen switch
		draw_rect(Rect2(band.position.x + 25, band.position.y + 2, qx - band.position.x - 29, 18), Color(0.95, 0.8, 0.35, 0.9), false, 1.0)
		hud_tips.append([name_rect, "화면 전환"])
	rank_help_rect = Rect2(qx, band.position.y + 3, 16, 16)
	draw_circle(rank_help_rect.get_center(), 7.5, Color(0.95, 0.8, 0.35, 0.9))
	draw_string(font, rank_help_rect.position + Vector2(4.5, 13), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.15, 0.1, 0.05))
	if view == "": # today's weather, and its event if one is on
		var wx := rank_help_rect.end.x + 8
		var wt: Texture2D = props.get("ui_weather_" + weather)
		if wt != null:
			draw_texture_rect(wt, Rect2(wx, band.position.y + 2, 18, 18), false)
		else:
			draw_string(font, Vector2(wx, band.position.y + 16), WEATHER_NAMES[weather], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.85, 0.9, 1.0))
		hud_tips.append([Rect2(wx, band.position.y, 20, 22), "%s · %s" % [SEASON_NAMES[season_of(day_of(game_time))], WEATHER_NAMES[weather]]])
		if event_running():
			var et: Texture2D = props.get("ui_event_" + event["kind"], props.get("ui_star"))
			if et != null:
				draw_texture_rect(et, Rect2(wx + 22, band.position.y + 2, 18, 18), false)
			hud_tips.append([Rect2(wx + 22, band.position.y, 20, 22), "%s: %s" % [EVENTS[event["kind"]]["name"], event_desc()]])
	# right of the band: gold, then the day and the clock (laid out right to left)
	var h := hour_of(game_time)
	var x := band.end.x - 6
	var clock := "%d일차 %02d:%02d" % [day_of(game_time), int(h), int(fmod(h, 1.0) * 60.0)]
	x -= font.get_string_size(clock, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	draw_string(font, Vector2(x, band.position.y + 16), clock, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.85, 0.9, 1.0))
	x -= 16
	var tod: Texture2D = props.get("ui_moon" if is_night() else "ui_clock")
	if tod != null:
		draw_texture_rect(tod, Rect2(x, band.position.y + 4, 14, 14), false)
	hud_tips.append([Rect2(x, band.position.y, seg - x, 22), "밤" if is_night() else "낮"])
	seg = x
	x -= 10
	var gold := "%dG" % wallet
	x -= font.get_string_size(gold, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	draw_string(font, Vector2(x, band.position.y + 16), gold, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 0.88, 0.4))
	if props.has("ui_gold"):
		draw_texture_rect(props["ui_gold"], Rect2(x - 16, band.position.y + 4, 14, 14), false)
	gold_icon_pos = Vector2(x - 9, band.position.y + 11) # where gained coins fly to (panel fx)
	hud_tips.append([Rect2(x - 16, band.position.y, seg - x + 16, 22), "골드"])
	seg = x - 16
	# 명예, left of the gold
	x -= 26
	var hon := "%d" % honor
	x -= font.get_string_size(hon, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	draw_string(font, Vector2(x, band.position.y + 16), hon, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.75, 0.85, 1.0))
	if props.has("ui_star"):
		draw_texture_rect(props["ui_star"], Rect2(x - 16, band.position.y + 4, 14, 14), false)
	hud_tips.append([Rect2(x - 16, band.position.y, seg - x + 16, 22), "명예"])
	seg = x - 16
	# cleanliness, left of the 명예
	x -= 26
	var clean := "%d%%" % cleanliness()
	x -= font.get_string_size(clean, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var ccol := Color(0.7, 1.0, 0.75) if cleanliness() >= 90.0 else Color(1, 0.85, 0.4) if cleanliness() >= 60.0 else Color(1, 0.45, 0.4)
	draw_string(font, Vector2(x, band.position.y + 16), clean, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, ccol)
	if props.has("emote_sparkle"):
		draw_texture_rect(props["emote_sparkle"], Rect2(x - 16, band.position.y + 4, 14, 14), false)
	hud_tips.append([Rect2(x - 16, band.position.y, seg - x + 16, 22), "청결"])
	if hold_tip != "":
		var tw := font.get_string_size(hold_tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		var box := Rect2(clampf(hold_pos.x - tw / 2.0 - 5.0, 4.0, W - tw - 14.0), band.end.y + 4, tw + 10, 20)
		draw_rect(box, Color(0.03, 0.025, 0.03, 1.0))
		draw_rect(box, Color(0.95, 0.8, 0.35, 0.9), false, 1.0)
		draw_string(font, box.position + Vector2(5, 14), hold_tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 0.92, 0.75))


# A floating popup led by an icon (props key: item_/mat_/mon_/ui_/emote_), with only numbers or symbols as text.
func _pop(icon: String, text: String, pos: Vector2, t := 1.5) -> void:
	popups.append({"text": text, "icon": icon, "pos": pos, "t": t})


func _emote(c: Dictionary, key: String, t := 1.6) -> void:
	c["emote"] = key
	c["emote_t"] = t


func _leave_pub(c: Dictionary, emote := "") -> void:
	if emote != "":
		_emote(c, emote)
	c.erase("seat")
	if _try_inn(c):
		return
	c["state"] = "pub_exit"
	_go(c, Vector2(BUILDING_X + 10, STAND_Y))


# One pub guest's evening: sit, order every so often, maybe visit the toilet, go home.
func _update_pub_guest(c: Dictionary, delta: float) -> void:
	match c["state"]:
		"to_pub":
			if not c["entered"]:
				c["entered"] = true
				c["stay"] = randf_range(20.0, 40.0) * (1.4 if lv("pub_bard") > 0 else 1.0)
				c["drink_t"] = 1.0
				_pub_earn(c, PUB_ENTRY, "+%dG")
				_serve(c, "ui_mug" if props.has("ui_mug") else "item_barley", "")
			c["state"] = "pub"
		"pub":
			c["stay"] -= delta
			c["drink_t"] -= delta
			if c["drink_t"] <= 0.0:
				c["drink_t"] = PUB_POUR / (1.0 + 0.2 * lv("pub_tap")) / (EVENT_POUR if event_on("heat") else 1.0)
				if not dish_open("beer"): # no beer on the menu yet: they only paid to get in
					pass
				elif not dish_ready("beer"): # out of barley or water
					_emote(c, "sad")
					c["stay"] = minf(c["stay"], 1.0)
				elif randf() < 0.7 * clean_factor():
					var drink := int(round((_plate("beer") + (2 if lv("pub_snack") > 0 else 0)) * (1.0 + TROPHY_BONUS * trophy_n("pub"))))
					_pub_earn(c, drink, "+%dG")
					_merc_use(c, PUB_GROWTH, drink)
					_order_dish(c)
					if randf() < 0.3:
						_emote(c, ["happy", "drunk", "music"].pick_random())
					if randf() < 0.12:
						_add_dirt(c["x"], F2_FEET, "spill")
				elif cleanliness() < 60.0:
					_emote(c, "sick")
			if randf() < delta * (0.004 if lv("toilet") > 0 else 0.008): # tissues on the floor (휴지통 halves it)
				_add_dirt(c["x"] + randf_range(-8, 8), F2_FEET, "tissue")
			if c["stay"] <= 0.0:
				_leave_pub(c)
		"pub_exit":
			_leave(c)
		"to_inn":
			c["state"] = "sleep"
		"sleep":
			if not is_night() or int(c["bed"]) >= inn_rooms[0]["blocks"].size(): # morning (or the bed was taken out)
				c.erase("bed")
				_emote(c, "happy")
				c["state"] = "pub_exit"
				_go(c, Vector2(BUILDING_X + 10, STAND_Y))


# ---------- dishes ----------
# A dish is fixed (learned by recipe research) and so is its main ingredient. The other slots are the player's pick
# from the pantry, one unit each. What goes in is the dish's appeal: it sets the price and how often guests order it.
# A dish can be paired with a drink as a 세트 (stored on the dish: "set" = drink), and the 세트 may carry a 데코
# ("deco" = a deco product): one goes out with every set, adding its appeal. Out of 데코 = that 세트 stops
# (dish and drink then sell on their own) until it is restocked or taken off.

const APPEAL_GOLD := 3   # price per appeal point above (or below) the plain recipe
const SET_BONUS := 1.15  # a dish and a drink sold together
const SET_MATCH := 1.25  # ... when both come from the same region


static func dish_main(key: String) -> String:
	return DISHES[key]["needs"].keys()[0]


# The plain recipe's free slots: everything but the main ingredient, one unit a slot.
static func dish_default_slots(key: String) -> Array:
	var out := []
	var needs: Dictionary = DISHES[key]["needs"]
	for x in needs.keys().slice(1):
		for i in needs[x]:
			out.append(x)
	return out


# Everything some recipe uses: what may go in a slot, or on top as garnish.
static func pantry() -> Array:
	var out := []
	for k in DISHES:
		for x in DISHES[k]["needs"]:
			if not x in out:
				out.append(x)
	return out


# Dearer ingredients are worth more appeal (wild herb 1 .. dragon scale 16).
static func ingredient_appeal(x: String) -> int:
	var price: int = MATERIALS[x]["price"] if MATERIALS.has(x) else PRODUCTS[x]["price"]
	return maxi(1, int(round(price * 0.4)))


static func dish_base_appeal(key: String) -> int:
	var a := 0
	for x in dish_default_slots(key):
		a += ingredient_appeal(x)
	return a


func _new_dish(key: String) -> Dictionary:
	return {"level": 0, "on": true, "slots": dish_default_slots(key), "deco": "", "doll": "", "set": "", "set_icon": -1, "set_on": true, "prio": 3, "set_prio": 3, "sold": 0, "gold": 0, "set_sold": 0}


func have_ingredient(x: String) -> int:
	return materials[x] if MATERIALS.has(x) else backroom[x]


func dish_open(key: String) -> bool:
	if key == "beer": # learned the moment the pub opens (2026-12-11)
		return lv("pub") > 0
	return rlv("r_" + key) > 0 or dishes[key]["level"] > 0 # taught by recipe research in the 연금실


func dish_appeal(key: String) -> int:
	var a := 0
	for x in dishes[key]["slots"]:
		a += ingredient_appeal(x)
	return a


func dish_price_now(key: String) -> int:
	var food := 1.0 if DISHES[key].get("drink", false) else DISH_PRICE_RATE * (EVENT_DISH if event_on("harvest") else 1.0)
	return maxi(1, int(round((int(DISHES[key]["price"]) + APPEAL_GOLD * (dish_appeal(key) - dish_base_appeal(key))) * food * (1.0 + TROPHY_BONUS * trophy_n("dish")))))


# Chance a guest who picked this dish goes through with the order.
func dish_chance(key: String) -> float:
	return clampf(0.3 + 0.02 * dish_appeal(key), 0.3, 0.7)


# One serving: the main ingredient and each slot.
func dish_needs(key: String) -> Dictionary:
	var main_x := dish_main(key)
	var out := {main_x: int(DISHES[key]["needs"][main_x])}
	for x in dishes[key]["slots"]:
		out[x] = out.get(x, 0) + 1
	return out


func _have_all(needs: Dictionary) -> bool:
	for x in needs:
		if have_ingredient(x) < needs[x]:
			return false
	return true


func dish_ready(k: String) -> bool:
	return _have_all(dish_needs(k))


# Can this dish's 세트 go out now: drink learned and in, and its 쟁반 in the warehouse (no 쟁반, no set; 2026-12-11).
func set_ready(key: String) -> bool:
	var d: String = dishes[key]["set"]
	var deco: String = dishes[key]["deco"]
	return d != "" and deco != "" and dishes[key]["set_on"] and dish_open(d) and dish_ready(key) and dish_ready(d) and backroom[deco] > 0


# The set's 인형, while one is left (the set goes on without it).
func set_doll(key: String) -> String:
	var x: String = dishes[key]["doll"]
	return x if x != "" and backroom[x] > 0 else ""


# 쟁반 + 인형 appeal of a set as it would go out now.
func set_appeal(key: String) -> int:
	return deco_appeal(dishes[key]["deco"]) + deco_appeal(set_doll(key))


static func deco_appeal(x: String) -> int:
	return int(PRODUCTS[x]["deco"]) if x != "" else 0


func set_dish_on(key: String, on: bool) -> void:
	dishes[key]["on"] = on


# Like crafting: 5 is cooked first; lower ones only get orders while every higher one is out of ingredients (or off).
func set_set_on(key: String, on: bool) -> void: # [자동 조리] of a 세트: off = the dish and the drink sell on their own
	dishes[key]["set_on"] = on
	save_game()


func set_set_prio(key: String, p: int) -> void: # the 세트's own priority, on the same 1..5 scale as dishes and drinks
	dishes[key]["set_prio"] = clampi(p, 1, 5)
	save_game()


# The priority a menu entry is ordered by: a dish whose 세트 can be served now goes by the set's.
func order_prio(key: String) -> int:
	var d: String = dishes[key]["set"]
	return int(dishes[key]["set_prio"]) if set_ready(key) else int(dishes[key]["prio"])


func set_dish_prio(key: String, p: int) -> void:
	dishes[key]["prio"] = clampi(p, 1, 5)


func set_dish_slot(key: String, i: int, x: String) -> void:
	if i >= 0 and i < dishes[key]["slots"].size() and x in pantry():
		dishes[key]["slots"][i] = x
		save_game()


func set_dish_deco(key: String, x: String) -> void: # the 쟁반 of this dish's 세트; "" takes it off
	if x == "" or (PRODUCTS.get(x, {}).has("deco") and not PRODUCTS[x].has("doll")):
		dishes[key]["deco"] = x
		save_game()


func set_dish_doll(key: String, x: String) -> void: # the 인형 of this dish's 세트; "" takes it off
	if x == "" or PRODUCTS.get(x, {}).has("doll"):
		dishes[key]["doll"] = x
		save_game()


func set_dish_set(key: String, drink: String) -> void: # "" breaks the set up
	if DISHES[key].get("drink", false) or (drink != "" and not DISHES.get(drink, {}).get("drink", false)):
		return
	if drink != "" and dishes[key]["set"] == "" and set_count() >= set_slots():
		return # every 세트 칸 is taken: break one up, or buy 세트 메뉴판
	if drink != "" and dishes[key]["set"] == "": # a new set takes the first set picture no other set wears
		dishes[key]["set_icon"] = _free_set_icon()
	dishes[key]["set"] = drink
	if drink == "":
		dishes[key]["set_icon"] = -1
		dishes[key]["deco"] = "" # the 쟁반 and 인형 belong to the set
		dishes[key]["doll"] = ""
	save_game()


const SET_ICONS := 10 # art/ui/set_0..9.png, one per set, given automatically (2026-12-11)


func _free_set_icon() -> int:
	var used: Array = dishes.values().map(func(x): return int(x.get("set_icon", -1)))
	for i in SET_ICONS:
		if not i in used:
			return i
	return 0


# 세트 칸: one to begin with, one more per 세트 메뉴판.
func set_slots() -> int:
	return 1 + lv("pub_sets")


func set_count() -> int:
	return dishes.keys().filter(func(k): return dishes[k]["set"] != "").size()


static func set_rate(a: String, b: String) -> float:
	return SET_MATCH if DISHES[a]["region"] == DISHES[b]["region"] else SET_BONUS


# What the dish and its set drink sell for together (0 = no set).
func set_price(key: String) -> int:
	var d: String = dishes[key]["set"]
	return int(round((dish_price_now(key) + dish_price_now(d) + APPEAL_GOLD * set_appeal(key)) * set_rate(key, d))) if d != "" else 0


# Takes one serving's ingredients and returns its price.
func _plate(k: String) -> int:
	var needs := dish_needs(k)
	for x in needs:
		if MATERIALS.has(x):
			materials[x] -= needs[x]
		else:
			backroom[x] -= needs[x]
	_recount()
	return dish_price_now(k)


const COOK_TIME := 5.0
var cooking := [] # [{key, t, guest (customer dict), gold, set (drink key or ""), drink_gold}]: orders on the stove behind the bar, cooked one at a time


func _update_cooking(delta: float) -> void:
	if cooking.is_empty():
		return
	var o: Dictionary = cooking[0]
	o["t"] -= delta
	if o["t"] > 0.0:
		return
	cooking.pop_front()
	var c: Dictionary = o["guest"]
	var g: int = o["gold"]
	var d: Dictionary = dishes[o["key"]]
	d["sold"] += 1
	records["dish"] += 1
	d["gold"] += g - int(o["drink_gold"])
	if o["set"] != "":
		d["set_sold"] += 1
		dishes[o["set"]]["sold"] += 1
		dishes[o["set"]]["gold"] += int(o["drink_gold"])
	wallet += g
	stats["sales"] += g
	_add_extra("요리 매출", g)
	_merc_use(c, DISH_GROWTH, g)
	_serve(c, "dish_" + o["key"], "+%dG" % g)


# Any dish or drink recipe learned? (the 요리 tab and the stove behind the bar show up with the first one)
func can_cook() -> bool:
	return DISHES.keys().any(func(k): return dish_open(k))


const WAITER_HOME := PUB_X + 32.0
const WAITER_SPEED := 70.0
var serving := [] # [{guest, icon, text}]: what the bartender carries to a table, one at a time. Looks only: the gold is already in.
var waiter_x := WAITER_HOME
var waiter_left := false


func _serve(c: Dictionary, icon: String, text: String) -> void:
	serving.append({"guest": c, "icon": icon, "text": text})
	if serving.size() > 4: # too far behind: just hand the oldest one over
		_served(serving.pop_front())


func _served(s: Dictionary) -> void:
	var c: Dictionary = s["guest"]
	popups.append({"text": s["text"], "icon": s["icon"], "pos": Vector2(c["x"], c.get("y", F2_FEET) - 52), "t": 1.4, "ding": true})
	_emote(c, "love")


func _update_waiter(delta: float) -> void:
	while not serving.is_empty() and not serving[0]["guest"].has("seat"): # that guest already left
		_served(serving.pop_front())
	var goal := WAITER_HOME
	if not serving.is_empty():
		var gx: float = serving[0]["guest"]["x"]
		goal = gx - 12.0
	if not is_equal_approx(waiter_x, goal):
		waiter_left = goal < waiter_x
		waiter_x = move_toward(waiter_x, goal, WAITER_SPEED * delta)
	elif not serving.is_empty():
		_served(serving.pop_front())


# Sometimes a drinker also orders food: one menu dish whose ingredients are in. Appealing dishes are picked
# and ordered more often; a dish with a set drink goes out as the set when the drink can be poured too.
func _order_dish(c: Dictionary) -> void:
	if cooking.size() >= 3: # the stove is busy
		return
	var weights := {}
	for key in DISHES:
		if dish_open(key) and dishes[key]["on"] and dish_ready(key):
			weights[key] = 2.0 + dish_appeal(key) + (set_appeal(key) if set_ready(key) else 0)
	if weights.is_empty():
		return
	for drink_kind in [false, true]: # dishes and drinks each keep only their own top priority
		var kind: Array = weights.keys().filter(func(x): return DISHES[x].get("drink", false) == drink_kind)
		var top: int = kind.map(func(x): return order_prio(x)).max() if not kind.is_empty() else 0
		for key in kind:
			if order_prio(key) < top:
				weights.erase(key)
	var k := weighted_pick(weights, randf())
	if randf() >= dish_chance(k) + (0.02 * set_appeal(k) if set_ready(k) else 0.0):
		return
	var o := {"key": k, "t": COOK_TIME, "guest": c, "gold": _plate(k), "set": "", "drink_gold": 0} # paid when it's served
	var drink: String = dishes[k]["set"]
	if set_ready(k):
		var gain := set_appeal(k)
		var doll := set_doll(k)
		backroom[dishes[k]["deco"]] -= 1
		if doll != "":
			backroom[doll] -= 1
		var both := int(round((o["gold"] + _plate(drink) + APPEAL_GOLD * gain) * set_rate(k, drink)))
		o["drink_gold"] = both - int(o["gold"])
		o["gold"] = both
		o["set"] = drink
	cooking.append(o)


# ---------- auto ordering ----------

func on_the_way(key: String) -> int:
	return orders.filter(func(o): return o["product"] == key).size() * PRODUCTS[key]["box_qty"]


func _auto_order(delta: float) -> void:
	auto_order_t -= delta
	if auto_order_t > 0.0:
		return
	auto_order_t = 1.0
	for k in PRODUCTS:
		var s: Dictionary = order_settings[k]
		if s["auto"] and not PRODUCTS[k].get("craft", false) and stock[k] + backroom[k] + on_the_way(k) == 0 				and spare() >= PRODUCTS[k]["box_cost"]:
			order(k)


func _pub_earn(c: Dictionary, gold: int, fmt: String) -> void:
	wallet += gold
	stats["sales"] += gold
	_add_extra("호프 매출", gold)
	popups.append({"text": fmt % gold, "pos": Vector2(c["x"], c["y"] - 40), "t": 1.0})


# Clicking a stain wipes it; clicking the toilet scrubs it a bit.
func clean_at(p: Vector2) -> bool:
	for d in dirt:
		if Vector2(d["x"], d["y"]).distance_to(p) < 9.0:
			dirt.erase(d)
			_pop("emote_sparkle", "", p + Vector2(0, -8), 0.6)
			return true
	if lv("pub") > 0 and Rect2(TOILET.x - 12, F2_TOP + 20, 28, F2_FEET - F2_TOP - 20).has_point(p) and toilet_dirt > 0.0:
		toilet_dirt = maxf(toilet_dirt - 1.5, 0.0)
		_pop("emote_sparkle", "", p + Vector2(0, -8), 0.7)
		return true
	return false


# The cleaner walks to the nearest stain (or, from level 2, a dirty toilet) and wipes it.
func _update_cleaner(delta: float) -> void:
	if lv("cleaner") == 0:
		return
	var cl := cleaner
	if not cl["path"].is_empty():
		cl["pos"] = cl["pos"].move_toward(cl["path"][0], 48.0 * (1.0 + 0.5 * (lv("cleaner") - 1)) * delta)
		if cl["pos"] == cl["path"][0]:
			cl["path"].pop_front()
		return
	match cl["state"]:
		"idle":
			var best = null
			for d in dirt:
				var dist: float = absf(d["x"] - cl["pos"].x) + (200.0 if upstairs(Vector2(0, d["y"])) != upstairs(cl["pos"]) else 0.0)
				if best == null or dist < best[0]:
					best = [dist, d]
			if lv("cleaner") >= 2 and lv("pub") > 0 and toilet_dirt >= 3.0 and (best == null or best[0] > 150.0):
				cl["state"] = "toilet"
				cl["path"] = route(cl["pos"], TOILET)
			elif best != null:
				cl["state"] = "wipe"
				cl["spot"] = best[1]
				cl["t"] = 1.6
				var at := Vector2(best[1]["x"], STAND_Y if not upstairs(Vector2(0, best[1]["y"])) else F2_FEET)
				cl["path"] = route(cl["pos"], at)
			else: # nothing to clean: stroll around this floor now and then
				cl["t"] -= delta
				if cl["t"] <= 0.0:
					cl["t"] = randf_range(2.0, 5.0)
					var lo := BUILDING_X + 20.0 if not upstairs(cl["pos"]) else PUB_X + 10.0
					cl["path"] = [Vector2(randf_range(lo, BUILDING_END - 30.0), cl["pos"].y)]
		"wipe":
			cl["t"] -= delta
			if cl["t"] <= 0.0:
				dirt.erase(cl["spot"])
				cl["state"] = "idle"
				cl["t"] = randf_range(1.0, 3.0)
		"toilet":
			toilet_dirt = maxf(toilet_dirt - delta * 1.5, 0.0)
			if toilet_dirt == 0.0:
				cl["state"] = "idle"


# ---------- night events ----------
# One or two things happen by themselves at 22:00 every night. Nothing to click and nothing to miss:
# what came of them is settled on the spot and listed on the morning receipt (today["night"]: [{icon, text}]).

const NIGHT_KINDS := ["trader", "campfire", "ghost"]
const CAMP_BONUS := 0.05 # job success for a member who rested by the fire, until their next job
var night_day := -1   # the day whose night has been rolled (saved)
var night_show := []  # [{kind, icon}]: tonight's scenes, drawn until morning (not saved)


func _night_log(icon: String, text: String) -> void:
	if not today.has("night"):
		today["night"] = []
	today["night"].append({"icon": icon, "text": text})


func _update_night() -> void:
	if not is_night():
		night_show.clear()
		return
	if hour_of(game_time) < 22.0 or night_day == today["day"]:
		return
	night_day = today["day"]
	var pool := NIGHT_KINDS.duplicate()
	pool.shuffle()
	for kind in pool.slice(0, 2 if randf() < 0.4 else 1):
		_night_event(kind)
	save_game()


func _night_event(kind: String) -> void:
	event_seen["night_" + kind] = int(event_seen.get("night_" + kind, 0)) + 1
	match kind:
		"trader": # a night pedlar sells a few materials cheap (bought if the guild can pay)
			var open := REGIONS.keys().filter(func(r): return region_open(r))
			if open.is_empty():
				return
			var mat := weighted_pick(REGIONS[open.pick_random()]["loot"], randf())
			var qty := randi_range(3, 5)
			var cost := maxi(1, int(MATERIALS[mat]["price"] * 0.6)) * qty
			night_show.append({"kind": kind, "icon": "mat_" + mat})
			if spare() < cost:
				_night_log("mat_" + mat, "✗")
				return
			wallet -= cost
			materials[mat] += qty
			_night_log("mat_" + mat, "×%d -%dG" % [qty, cost])
			_pop("mat_" + mat, "×%d -%dG" % [qty, cost], Vector2(60, STAND_Y - 60), 2.5)
		"campfire": # members at home rest by a fire: a little surer on their next job
			var rested := 0
			for m in mercs:
				if not m.get("state", "idle") in ["job", "garrison"]:
					m["rested"] = true
					rested += 1
			if rested == 0:
				return
			night_show.append({"kind": kind, "icon": "ui_campfire"})
			_night_log("ui_campfire", "×%d +%d%%" % [rested, int(CAMP_BONUS * 100.0)])
			_pop("ui_campfire", "×%d +%d%%" % [rested, int(CAMP_BONUS * 100.0)], Vector2(60, STAND_Y - 74), 2.5)
		"ghost": # a ghost knocks a few goods off a shelf, unless the knight is on watch
			var blocks := []
			for d in displays.values():
				blocks.append_array(d["blocks"].filter(func(x): return x["units"] > 0))
			if blocks.is_empty():
				return
			if lv("guard") > 0:
				_night_log("ui_ghost", "✗")
				return
			var b: Dictionary = blocks.pick_random()
			var lost := mini(b["units"], randi_range(1, 3))
			b["units"] -= lost
			_recount()
			night_show.append({"kind": kind, "icon": "item_" + b["key"]})
			_night_log("item_" + b["key"], "-%d" % lost)
			_pop("item_" + b["key"], "-%d" % lost, Vector2(300, 510), 2.5)


func _draw_night() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for s in night_show:
		match s["kind"]:
			"trader": # hooded pedlar outside the door, showing what he sells
				draw_hero("shadow", 56.0, STAND_Y)
				if props.has(s["icon"]):
					draw_texture_rect(props[s["icon"]], Rect2(50, STAND_Y - HERO_H - 16 + sin(t * 2.0) * 2.0, 12, 12), false)
			"campfire":
				var at := Vector2(36, STAND_Y)
				draw_circle(at - Vector2(0, 8), 22.0, Color(1.0, 0.6, 0.2, 0.1 + 0.03 * sin(t * 7.0)))
				if props.has("ui_campfire"):
					draw_texture_rect(props["ui_campfire"], Rect2(at - Vector2(9, 18), Vector2(18, 18)), false)
				else:
					draw_rect(Rect2(at - Vector2(7, 3), Vector2(14, 3)), Color(0.35, 0.22, 0.12))
					draw_circle(at - Vector2(0, 7), 5.0 + sin(t * 9.0), Color(1.0, 0.55, 0.1, 0.9))
			"ghost": # drifts along the shelves
				var g := Vector2(300 + sin(t * 0.7) * 60.0, 515 + sin(t * 2.0) * 4.0)
				if props.has("ui_ghost"):
					draw_texture_rect(props["ui_ghost"], Rect2(g - Vector2(10, 10), Vector2(20, 20)), false, Color(1, 1, 1, 0.75))
				else:
					draw_circle(g, 8.0, Color(0.9, 0.95, 1.0, 0.55))
					draw_circle(g + Vector2(-3, -1), 1.5, Color(0.1, 0.1, 0.2, 0.8))
					draw_circle(g + Vector2(3, -1), 1.5, Color(0.1, 0.1, 0.2, 0.8))


# ---------- loot buying ----------

# Loot bundles a plain success brings home (대성공 adds 3), before the region nodes add theirs. Shown on the 게시 screen.
func loot_range(j: Dictionary, with_nodes := true) -> Vector2i:
	var add := supply_count(j) - 1 + rlv("loot") + int(round(bounty_level(j)))
	var r := job_region(j)
	var nodes := int(region_has(r, "loot")) + int(region_has(r, "dev_loot")) if with_nodes else 0
	return Vector2i(maxi(1, 2 + add) + nodes, maxi(1, 4 + add) + nodes)


# Per material, how many a plain success can bring (shown "0~4" under each reward icon, 2026-12-11): every bundle
# is one weighted pick, so a material can miss entirely unless it is the region's only loot.
func loot_mat_range(j: Dictionary) -> Dictionary:
	var lr := loot_range(j)
	var pool: Dictionary = REGIONS[job_region(j)]["loot"]
	var out := {}
	for m in pool:
		out[m] = Vector2i(lr.x if pool.size() == 1 else 0, lr.y)
	return out


func _offer_loot(c: Dictionary, n := 0) -> void:
	var r: Dictionary = REGIONS[c["region"]]
	var bundle := {}
	for i in (n if n > 0 else randi_range(1, 3)) + (1 if region_has(c["region"], "loot") else 0) + (1 if region_has(c["region"], "dev_loot") else 0):
		var mat := weighted_pick(r["loot"], randf())
		bundle[mat] = bundle.get(mat, 0) + 1
	_find_fragment(c["region"])
	for mat in bundle:
		var qty: int = bundle[mat]
		var unit := loot_price(MATERIALS[mat]["price"], randf_range(0.8, 1.2) * (0.7 if region_has(c["region"], "cheap") else 1.0) * (1.0 - RELIC_BONUS * relic_n("loot")), lv("appraiser"))
		if spare() >= unit * qty: # loot is always bought, if the guild can pay (bounties still owed come first)
			wallet -= unit * qty
			materials[mat] += qty
			_pop("mat_" + mat, "×%d -%dG" % [qty, unit * qty], Vector2(140, 470), 1.6)
		else:
			_pop("mat_" + mat, "✗", Vector2(140, 470), 1.6)


# Unit price paid for loot: base × the seller's mood (0.8..1.2), 10 % off per appraiser level.
static func loot_price(base: int, mood: float, appraiser: int) -> int:
	return maxi(1, int(round(base * mood * (1.0 - 0.1 * appraiser))))






# ---------- attic inn (다락방) ----------
# A room is a 4×3 grid seen from above in the panel (tap-tap like the shelves): beds (2×1) sleep a guest each,
# decorations (1×1) only add appeal. At the day's close every bed pays INN_BASE + the room's appeal (beds are
# taken as always full; the night guests on screen are only for show). Furniture is made on the smith's line.
const INN_GRID := Vector2i(4, 4)
const INN_BASE := 8
const INN_X0 := 76.0   # the attic room: the left of 2층, where the warehouse crates stood
const INN_X1 := 164.0
const INN_DOOR_X := (INN_X0 + INN_X1) / 2.0 # the game screen shows the inn as a front wall with one door (2026-12-11)
const FURNITURE := {
	"bed_straw": {"name": "짚 침대", "bed": true, "appeal": 1, "grade": 0, "rank": 0, "mats": {"pelt": 2}, "base": {"rope": 1}},
	"bed_wood": {"name": "나무 침대", "bed": true, "appeal": 2, "grade": 0, "rank": 2, "mats": {"ore": 2, "pelt": 2}, "base": {"rope": 2}},
	"bed_feather": {"name": "깃털 침대", "bed": true, "appeal": 3, "grade": 1, "rank": 3, "mats": {"pelt": 4, "ice": 2}, "base": {"tent": 1}},
	"bed_dragon": {"name": "용비늘 침대", "bed": true, "appeal": 5, "grade": 2, "rank": 4, "mats": {"scale": 2, "pelt": 4}, "base": {"tent": 1}},
	"deco_plant": {"name": "화분", "bed": false, "appeal": 1, "grade": 0, "rank": 0, "mats": {"wildherb": 3}, "base": {"herb": 1}},
	"deco_candle": {"name": "촛대", "bed": false, "appeal": 1, "grade": 0, "rank": 0, "mats": {"ore": 1}, "base": {"torch": 1}},
	"deco_rug": {"name": "양탄자", "bed": false, "appeal": 2, "grade": 0, "rank": 2, "mats": {"pelt": 3}, "base": {}},
	"deco_painting": {"name": "풍경화", "bed": false, "appeal": 2, "grade": 1, "rank": 2, "mats": {"gem": 1}, "base": {"scroll": 1}},
	"deco_trophy": {"name": "늑대 박제", "bed": false, "appeal": 3, "grade": 1, "rank": 3, "mats": {"pelt": 3, "meat": 2}, "base": {}},
	"deco_lamp": {"name": "수정등", "bed": false, "appeal": 4, "grade": 1, "rank": 3, "mats": {"gem": 2, "ice": 2}, "base": {}},
	"deco_scale": {"name": "용 비늘 장식", "bed": false, "appeal": 6, "grade": 2, "rank": 4, "mats": {"scale": 2, "gem": 1}, "base": {}},
}


# The room is laid out seen from above (2026-12-11): a bed stands two cells tall, head up, foot down.
static func furn_shape(key: String) -> Array:
	return [Vector2i(0, 0), Vector2i(0, 1)] if FURNITURE[key]["bed"] else [Vector2i(0, 0)]


const WALL_DECO := ["deco_painting", "deco_trophy", "deco_scale"] # hung on a side wall: the left and right columns only

# Where a piece may go: "bed", "wall" (side columns), "rug" (any floor, under other pieces) or "floor".
static func furn_spot(key: String) -> String:
	if FURNITURE[key]["bed"]:
		return "bed"
	return "wall" if key in WALL_DECO else "rug" if key == "deco_rug" else "floor"


# Rugs lie under the rest: they only bump into other rugs, and the rest only into each other.
static func _same_layer(a: String, b: String) -> bool:
	return (a == "deco_rug") == (b == "deco_rug")


# Every cell of the piece inside the room, and a wall piece by a side wall.
static func furn_cell_ok(key: String, cell: Vector2i) -> bool:
	for o in furn_shape(key):
		var c: Vector2i = cell + o
		if c.x < 0 or c.y < 0 or c.x >= INN_GRID.x or c.y >= INN_GRID.y:
			return false
	return furn_spot(key) != "wall" or cell.x == 0 or cell.x == INN_GRID.x - 1


static func furn_cells(b: Dictionary) -> Array:
	return furn_shape(b["key"]).map(func(o): return o + Vector2i(b["x"], b["y"]))


# Whether a piece fits at cell in a room already holding blocks (block index ignore skipped).
static func inn_fits(blocks: Array, key: String, cell: Vector2i, ignore := -1) -> bool:
	if not furn_cell_ok(key, cell):
		return false
	var used := {}
	for i in blocks.size():
		if i != ignore and _same_layer(key, blocks[i]["key"]):
			for c in furn_cells(blocks[i]):
				used[c] = true
	return furn_shape(key).all(func(o): return not used.has(cell + o))


func inn_room_count() -> int:
	return 1 + lv("inn_rooms") if lv("inn") > 0 else 0


# Can this piece be made now? (the attic is built and the guild's rank has reached it)
func furniture_open(key: String) -> bool:
	return lv("inn") > 0 and lv("workshop") > 0 and rep_level() >= int(FURNITURE[key]["rank"])


func room_beds(r: int) -> int:
	return inn_rooms[r]["blocks"].filter(func(b): return FURNITURE[b["key"]]["bed"]).size()


func room_appeal(r: int) -> int:
	var a := 0
	for b in inn_rooms[r]["blocks"]:
		a += int(FURNITURE[b["key"]]["appeal"])
	return a


func room_price(r: int) -> int: # one night in one bed of this room
	return int(round((INN_BASE + room_appeal(r)) * (1.0 + TROPHY_BONUS * trophy_n("inn"))))


func inn_income() -> int: # what the open rooms pay at the day's close
	var g := 0
	for r in inn_room_count():
		g += room_beds(r) * room_price(r)
	return g


# Tap-tap placing in a room: puts a piece at cell, taking off whatever is in the way (back to the made pile).
# from_i = a block already in this room to move there; without it a made piece is taken from the pile.
func inn_place(r: int, key: String, cell: Vector2i, from_i := -1) -> bool:
	if r < 0 or r >= inn_room_count() or not FURNITURE.has(key):
		return false
	var blocks: Array = inn_rooms[r]["blocks"]
	var moving = blocks[from_i] if from_i >= 0 and from_i < blocks.size() else null
	if moving == null and int(furniture.get(key, 0)) <= 0:
		return false
	if not furn_cell_ok(key, cell):
		return false
	var cells := {}
	for o in furn_shape(key):
		cells[cell + o] = true
	for i in range(blocks.size() - 1, -1, -1): # what is in the way on the same layer goes back to the pile
		if blocks[i] != moving and _same_layer(key, blocks[i]["key"]) and furn_cells(blocks[i]).any(func(c): return cells.has(c)):
			inn_remove(r, i, false)
	if moving == null:
		furniture[key] = int(furniture[key]) - 1
		blocks.append({"key": key, "x": cell.x, "y": cell.y})
	else:
		moving["x"] = cell.x
		moving["y"] = cell.y
	_bump("inn")
	save_game()
	return true


# Takes a piece out of a room, back to the made pile.
func inn_remove(r: int, i: int, save := true) -> void:
	var blocks: Array = inn_rooms[r]["blocks"]
	if i < 0 or i >= blocks.size():
		return
	var key: String = blocks[i]["key"]
	furniture[key] = int(furniture.get(key, 0)) + 1
	blocks.remove_at(i)
	if save:
		save_game()


# Beds of the room drawn on screen (방1), as block indices, and where a guest lies in one.
func shown_beds() -> Array:
	if inn_room_count() == 0:
		return []
	var blocks: Array = inn_rooms[0]["blocks"]
	return range(blocks.size()).filter(func(i): return FURNITURE[blocks[i]["key"]]["bed"])


func inn_cell_w() -> float:
	return (INN_X1 - INN_X0) / INN_GRID.x


# Screen foot point of a block in 방1: the grid is the room seen from the side, so upper rows hang higher (bunks, wall pieces).
func inn_spot(b: Dictionary) -> Vector2:
	var foot: int = int(b["y"]) + furn_shape(b["key"]).size() - 1 # a bed's foot end faces the viewer
	var x := INN_X0 + (int(b["x"]) + 0.5) * inn_cell_w()
	if furn_spot(b["key"]) == "wall": # hung on the side wall
		return Vector2(x, F2_FEET - 26.0)
	return Vector2(x, F2_FEET - (INN_GRID.y - 1 - foot) * 3.0) # back rows sit a little further in


# A pub guest leaving at night takes a free bed in 방1 (for show: the fee is paid at the day's close anyway).
func _try_inn(c: Dictionary) -> bool:
	if not is_night():
		return false
	var used := customers.filter(func(o): return o.has("bed")).map(func(o): return o["bed"])
	for i in shown_beds():
		if not i in used:
			c["bed"] = i
			c["state"] = "to_inn"
			_go(c, Vector2(INN_DOOR_X, F3_FEET)) # up to 3층 and in through the door; the room itself is not drawn
			return true
	return false


func _settle_inn() -> void:
	for r in inn_room_count():
		records["inn"] += room_beds(r) # bed-nights
	var g := inn_income()
	if g > 0:
		wallet += g
		stats["sales"] += g
		_add_extra("여관", g)


# ---------- workshop ----------

static func craft_station(key: String) -> String:
	return "smith" if FURNITURE.has(key) or PRODUCTS[key].has("gear") or PRODUCTS[key].has("deco") else "alchemy"


# The line (smith or alchemist) that makes this good.
func craft_line(key: String) -> Dictionary:
	return crafting if craft_station(key) == "smith" else brewing


func craft_one(key: String) -> bool:
	var line := craft_line(key)
	if game_over or lv("workshop") == 0 or line["product"] != "":
		return false
	if FURNITURE.has(key): # made by hand only (never on [자동 제작]): mats + warehouse goods
		var fu: Dictionary = FURNITURE[key]
		if not furniture_open(key) or not fu["base"].keys().all(func(k): return backroom[k] >= fu["base"][k]) \
				or not try_consume(materials, fu["mats"]):
			return false
		for k in fu["base"]:
			backroom[k] -= fu["base"][k]
	elif UPGRADED.has(key):
		var u: Dictionary = UPGRADED[key]
		if not key in learned_recipes or not u["base"].keys().all(func(k): return backroom[k] >= u["base"][k]) \
				or not try_consume(materials, u["mats"]):
			return false
		for k in u["base"]:
			backroom[k] -= u["base"][k]
	elif not try_consume(materials, RECIPES[key]):
		return false
	line["product"] = key
	line["t"] = CRAFT_TIME * (1.0 - TROPHY_BONUS * trophy_n("craft"))
	return true


static func craft_keys() -> Array:
	return RECIPES.keys() + UPGRADED.keys()


# Quality of one upgraded good: 3 = masterpiece (5 % + 7 % per craftsman level), 2 = fine (25 %), else 1.
static func roll_quality(craftsman: int, r: float) -> int:
	if craftsman == 0:
		return 1
	return 3 if r < 0.05 + 0.07 * craftsman else 2 if r < 0.30 + 0.07 * craftsman else 1


# A recipe fragment in a loot bundle: for an open region's unlearned recipe, this region's first.
func _find_fragment(region: String) -> void:
	var open := UPGRADED.keys().filter(func(k): return not k in learned_recipes and region_open(UPGRADED[k]["region"]))
	if open.is_empty() or randf() >= FRAG_CHANCE:
		return
	var here := open.filter(func(k): return UPGRADED[k]["region"] == region)
	var k: String = (here if not here.is_empty() else open).pick_random()
	recipe_frags[k] = recipe_frags.get(k, 0) + 1
	if recipe_frags[k] >= FRAGS_NEEDED:
		learned_recipes.append(k)
		_celebrate("!", "", "item_" + k)
	else:
		_pop("item_" + k, "%d/%d" % [recipe_frags[k], FRAGS_NEEDED], Vector2(140, 455), 2.0)


func recipe_text(k: String) -> String:
	var parts := []
	for b in UPGRADED[k]["base"]:
		parts.append("%s %d" % [PRODUCTS[b]["name"], UPGRADED[k]["base"][b]])
	for m in UPGRADED[k]["mats"]:
		parts.append("%s %d" % [MATERIALS[m]["name"], UPGRADED[k]["mats"][m]])
	return " + ".join(parts)


const PRIO_COLORS := [Color(0.6, 0.6, 0.6), Color(0.45, 0.75, 1.0), Color(0.5, 0.9, 0.5), Color(1.0, 0.85, 0.35), Color(1.0, 0.55, 0.3)] # priority 1..5


func set_craft_prio(k: String, p: int) -> void:
	craft_settings[k]["prio"] = clampi(p, 1, 5)


# One tap on a recipe's priority: up to 5, then back down to 1, then up again.
func bump_craft_prio(k: String) -> void:
	var s: Dictionary = craft_settings[k]
	if int(s["prio"]) + int(s["dir"]) > 5 or int(s["prio"]) + int(s["dir"]) < 1:
		s["dir"] = -int(s["dir"])
	s["prio"] = int(s["prio"]) + int(s["dir"])


func _update_workshop(delta: float) -> void:
	if lv("workshop") == 0:
		return
	for line in [crafting, brewing]:
		_update_craft_line(line, delta)


func _update_craft_line(line: Dictionary, delta: float) -> void:
	if line["product"] == "":
		var ks := craft_keys().filter(func(k): return craft_line(k) == line)
		ks.shuffle() # same priority: random among them
		for p in range(5, 0, -1):
			for k in ks:
				var s: Dictionary = craft_settings[k]
				if s["auto"] and int(s["prio"]) == p and unlocked(k) and stock[k] + backroom[k] < CRAFT_CAP and craft_one(k):
					return
		return
	line["t"] -= delta
	if line["t"] <= 0.0:
		var key: String = line["product"]
		line["product"] = ""
		line["t"] = 0.0
		records["craft"] += 1
		if FURNITURE.has(key):
			furniture[key] = int(furniture.get(key, 0)) + 1
			_pop("item_" + key, "+1", Vector2(WORKSHOP_X + 50, WORKSHOP_FEET - 40), 1.2)
			return
		backroom[key] += 1
		var q := roll_quality(lv("craftsman"), randf()) if UPGRADED.has(key) else 1
		if q > 1:
			if not premium.has(key):
				premium[key] = [0, 0]
			premium[key][q - 2] += 1
		_pop("item_" + key, "★3" if q == 3 else "★2" if q == 2 else "+1", Vector2(WORKSHOP_X + (50 if line == crafting else 10), WORKSHOP_FEET - 40), 1.8 if q == 3 else 1.2)
		line["product"] = ""
		line["t"] = 0.0


func manual_scan(n: int) -> void:
	if scan_station(stations[0], n) > 0:
		clerk_bounce = 0.12


func _return_items(c: Dictionary) -> void:
	for item in c["items"]:
		put_unit(item["key"])
	c["items"] = []


func _leave(c: Dictionary, emote := "") -> void:
	if emote != "":
		_emote(c, emote)
	c["state"] = "leave"
	c["target"] = DOOR_X


func _spawn_customer(queue: Array) -> void:
	var type := weighted_pick(TYPE_WEIGHTS["night" if is_night() else "day"], randf())
	var region := ""
	var job := -1
	var posted := posted_jobs()
	var merc = null
	if type in ["normal", "regular"] and randf() < minf(0.6 * CROWD, 0.8): # fewer visitors: more of them are members, so jobs keep their pace
		# a roster mercenary drawn in by a poster they are allowed to take
		var options := []
		var weights := {}
		for j in posted:
			for m in mercs_for(j["min_rank"]):
				weights[str(options.size())] = JOB_NEAR_RANK if int(j["min_rank"]) >= mini(int(m["rank"]), REGIONS.size()) - 1 else 1.0 # S: no job is S-tier, so the hardest ones count as near
				options.append([j, m])
		if not options.is_empty():
			var pick: Array = options[int(weighted_pick(weights, randf()))]
			type = "quest"
			job = pick[0]["id"]
			region = job_region(pick[0])
			merc = pick[1]
			merc["state"] = "visit"
	if type == "normal" and randf() < MERCHANT_CHANCE * (EVENT_MERCHANT if event_on("caravan") else 1.0) * CROWD:
		type = "merchant" # a mercenary who only comes to sell loot
		var w := {}
		for r in unlocked_regions:
			w[r] = (2.0 if region_has(r, "visit") else 1.0) * (1.2 if region_has(r, "dev_visit") else 1.0)
		region = weighted_pick(w, randf())
	var c := {"x": DOOR_X, "y": STAND_Y, "target": DOOR_X, "type": type, "region": region, "job": job, "state": "queue", "items": [],
		"merc": merc["id"] if merc != null else -1,
		"sprite": _visitor_sprite(type, region), "left": false, "patience": HURRY_PATIENCE, "timer": 0.0, "msg": "sad"}
	customers.append(c)
	if merc != null:
		c["sprite"] = merc["sprite"]
		c["merc_id"] = merc["id"]
		c["veiled"] = not merc.get("revealed", true)
	if type == "merchant":
		c["sprite"] = REGION_SPRITES[region].pick_random()
		c["state"] = "to_sell"
		c["target"] = DESK.end.x + 36.0 + randf_range(-6, 6)
		return
	if type == "drunk":
		c["state"] = "loiter"
		c["target"] = randf_range(SHOP_X, BUILDING_END - 20)
		c["timer"] = DRUNK_STAY
		return
	if type != "thief" and drunk_inside() and randf() < 0.5:
		c["state"] = "sad" # turned away by the drunk orc
		c["target"] = BUILDING_X + 20.0
		c["msg"] = "angry"
		stats["missed"] += 1
		return
	# some come only for a drink, more at night; 2.0 beats the pub chance's cleanliness and bard factors, so only a full pub sends them shopping
	if type == "normal" and lv("pub") > 0 and randf() < (0.35 if is_night() else 0.15) * CROWD * (EVENT_PUB if event_on("rainpub") else 1.0):
		if _try_pub(c, 2.0):
			return
		_emote(c, "sad", 2.0) # the pub is full

	var wishes := []
	var avail := PRODUCTS.keys().filter(func(k): return displayed(k) and not PRODUCTS[k].has("gear"))
	if type == "quest":
		var r: Dictionary = REGIONS[region]
		var extra := 2 if merc != null and merc.get("trait", "") == "shopper" else 0
		for i in (randi_range(r["items"][0], r["items"][1]) + extra) if not avail.is_empty() else 0:
			wishes.append(avail.pick_random()) # no regional wish list any more: whatever is on the shelves
		if merc != null: # members come for a better weapon or armor of their rank when the rack has one
			for k in PRODUCTS:
				if displayed(k) and gear_fits(k, merc["rank"], merc["gear"].get(PRODUCTS[k]["gear"], 0) if PRODUCTS[k].has("gear") else 0):
					wishes.append(k)
	else:
		var count := randi_range(3, 5) if type == "regular" else randi_range(1, 3) if type == "thief" else randi_range(2, 4)
		for i in count if not avail.is_empty() else 0:
			wishes.append(avail.pick_random())
	if signature != "" and lv("signature") > 0 and displayed(signature) and randf() < 0.3:
		wishes.append(signature) # came for the guild's famous good
	if type not in ["thief", "hurry"]:
		# shoppers decide at the shelves (see _browse_decide); nothing is taken yet
		c["wishes"] = wishes
		c["state"] = "browse"
		c["stops"] = randi_range(2, 4)
		_next_browse_stop(c)
		return
	for k in wishes:
		var price := take_unit(k)
		if price >= 0:
			_take(c, k, price)
	if c["items"].is_empty():
		if type == "thief":
			c["state"] = "leave" # nothing worth taking
		else:
			c["state"] = "sad"
			c["target"] = SHOP_X + 40.0
			stats["missed"] += 1
	elif type == "thief" and lv("crystal") > 0 and randf() < CRYSTAL_SCARE:
		_return_items(c)
		_leave(c, "scared")
	elif type == "thief":
		c["state"] = "steal"
		c["target"] = shelf_x(c["items"][0]["key"])
	else:
		queue.append(c) # a hurried knight grabs and goes straight to the desk


# Which basic item on this shopper's list the upgraded good k would replace ("" if none).
func _base_wished(c: Dictionary, k: String) -> String:
	if not UPGRADED.has(k):
		return ""
	for base in UPGRADED[k]["base"]:
		if base in c.get("wishes", []):
			return base
	return ""


# The best fine/masterpiece unit of k left, used up as it sells (0 = an ordinary one).
func _take_premium(k: String) -> int:
	var p: Array = premium.get(k, [0, 0])
	var units: int = stock[k] + backroom[k] + 1 # this unit was just taken off the shelf
	while p[0] + p[1] > units: # some left the guild another way (cart, thief): drop the extras
		p[0 if p[0] > 0 else 1] -= 1
	if p[1] > 0:
		p[1] -= 1
		return 3
	if p[0] > 0:
		p[0] -= 1
		return 2
	return 0


func _take(c: Dictionary, k: String, price: int) -> void:
	c["items"].append({"key": k, "name": PRODUCTS[k]["name"], "price": price, "done": false})


# Is this block something the visitor could take? In stock, and gear only for a member it fits.
func _can_buy(mm, b: Dictionary) -> bool:
	return b["units"] > 0 and (not PRODUCTS[b["key"]].has("gear") 		or (mm != null and gear_fits(b["key"], mm["rank"], mm["gear"].get(PRODUCTS[b["key"]]["gear"], 0))))


# On their list, or the better version of something on it.
func _wants(c: Dictionary, key: String) -> bool:
	return key in c["wishes"] or _base_wished(c, key) != ""


# Browsing visitors walk to a display (one holding what they came for, if any) and stand looking at it for a while.
func _next_browse_stop(c: Dictionary) -> void:
	var ids := slot_ids()
	var mm = merc_by_id(c.get("merc", -1))
	var wanted := ids.filter(func(id): return displays[id]["blocks"].any(func(b): return _can_buy(mm, b) and _wants(c, b["key"])))
	var stocked := ids.filter(func(id): return displays[id]["blocks"].any(func(b): return _can_buy(mm, b)))
	c["slot"] = (wanted if not wanted.is_empty() else stocked if not stocked.is_empty() else ids).pick_random()
	c["target"] = slot_x(c["slot"]) + randf_range(-16, 44) # spread out in front of the one display
	c["timer"] = randf_range(2.0, 4.5)
	c["talked"] = false


# After looking at a display: maybe take one. Wanted goods are likely, others an impulse buy;
# the display's design and a block's discount make either more likely.
func _browse_decide(c: Dictionary) -> void:
	var mm = merc_by_id(c.get("merc", -1))
	var blocks: Array = displays.get(c["slot"], {"blocks": []})["blocks"].filter(func(b): return _can_buy(mm, b))
	if blocks.is_empty() or c["items"].size() >= 5 * int(CROWD):
		return
	var wanted_blocks := blocks.filter(func(b): return _wants(c, b["key"]))
	var b: Dictionary = (wanted_blocks if not wanted_blocks.is_empty() else blocks).pick_random()
	var sub := _base_wished(c, b["key"]) if not b["key"] in c["wishes"] else "" # the better version of what they came for
	var wanted: bool = b["key"] in c["wishes"] or sub != ""
	var chance: float = (BUY_WANTED if wanted else BUY_IMPULSE) * (SUBSTITUTE_BUY if sub != "" else 1.0) * slot_appeal(c["slot"]) * (1.0 + 2.0 * b["discount"] / 100.0) * clean_factor() 			* (1.0 + markup_pct() / 100.0 if b.get("night", false) and is_night() else 1.0) * (1.0 + TROPHY_BONUS * trophy_n("shop")) * (1.0 + EVENT_SELL if event_sells(b["key"]) else 1.0)
	if randf() < minf(chance, 0.95):
		var q := 0
		for n in mini(b["units"], int(CROWD)): # a bigger basket: several of it at once
			b["units"] -= 1
			stock[b["key"]] -= 1
			var one := _take_premium(b["key"])
			q = maxi(q, one)
			_take(c, b["key"], int(ceil(block_price(b) * (2.0 if one == 3 else 1.3 if one == 2 else 1.0))))
		popups.append({"text": "", "icon": "item_" + b["key"], "pos": Vector2(c["x"], c.get("y", STAND_Y) - HERO_H - 22), "t": 0.9, "ding": true})
		if q == 3:
			_emote(c, "sparkle")
		if wanted:
			c["wishes"].erase(sub if sub != "" else b["key"])
		if q != 3:
			_emote(c, "money" if b["discount"] > 0 and randf() < 0.5 else "love" if wanted else "happy", 1.0)
	elif randf() < 0.5:
		_emote(c, "question", 1.0)


# The guard deals with a thief or a drunk (no clicking: nothing in this game asks for quick reactions).
func catch(c: Dictionary) -> bool:
	if c["type"] == "thief" and c["state"] in ["steal", "flee"]:
		_return_items(c)
		stats["caught"] += 1
		wallet += BOUNTY
		_pop("ui_gold", "+%dG" % BOUNTY, Vector2(c["x"], 505), 1.2)
		_leave(c, "scared")
		return true
	if c["type"] == "drunk" and c["state"] == "loiter":
		_leave(c, "angry")
		return true
	return false


# ---------- hall of fame and garrisons ----------

func trophy_n(kind: String) -> int:
	return trophies.filter(func(t): return t.begins_with(kind + "_")).size()


# Every trophy there is, in the order the 트로피 list shows them (relics are listed apart: RELICS).
static func trophy_ids() -> Array:
	var out := []
	for k in TROPHY_KINDS:
		for i in TROPHY_TIERS.size():
			out.append("%s_%d" % [k, i + 1])
	for i in range(1, GUILD_RANKS.size()):
		out.append("rank_%d" % i)
	return out


static func trophy_name(id: String) -> String:
	var k := id.get_slice("_", 0)
	var i := int(id.get_slice("_", 1))
	if k == "rank":
		return "길드 %s급" % GUILD_RANKS[i]
	return "%s %s 트로피" % [TROPHY_KINDS[k]["name"], TROPHY_TIERS[i - 1]]


static func trophy_desc(id: String) -> String: # its effect ("" = a keepsake)
	var k := id.get_slice("_", 0)
	return "" if k == "rank" else TROPHY_KINDS[k]["desc"]


# [record so far, record needed] for a trophy (rank ones: guild rank level now / needed).
func trophy_progress(id: String) -> Vector2i:
	var k := id.get_slice("_", 0)
	var i := int(id.get_slice("_", 1))
	if k == "rank":
		return Vector2i(mini(rep_level(), i), i)
	return Vector2i(int(records[TROPHY_KINDS[k]["rec"]]), int(TROPHY_KINDS[k]["need"][i - 1]))


func _check_trophies(quiet := false) -> void:
	for id in trophy_ids():
		if id in trophies:
			continue
		var p := trophy_progress(id)
		if p.x >= p.y:
			trophies.append(id)
			if not quiet and not id.begins_with("rank"): # a rank-up already has its own toast
				_celebrate(trophy_name(id), "", "ui_trophy_" + id.get_slice("_", 0))

func relic_n(kind: String) -> int:
	var n := 0
	for m in relics.filter(func(x): return RELICS.get(x, "") == kind):
		n += 2 if region_has(MONSTERS[m]["region"], "dev_relic") else 1
	return n


func region_relics_done(r: String) -> bool:
	return MONSTERS.keys().all(func(m): return MONSTERS[m]["region"] != r or m in relics)


# Counts a won job; at the top region grade, enough of them wipe the monster out (returns true then).
func _count_hunt(j: Dictionary) -> bool:
	var m: String = j["monster"]
	hunts[m] = int(hunts.get(m, 0)) + 1
	if m in relics or hunts[m] < RELIC_HUNTS or region_grade(MONSTERS[m]["region"]) < GRADES.size() - 1:
		return false
	relics.append(m) # the hunt itself goes on: the monster keeps coming back
	_celebrate(MONSTERS[m]["name"], "", "mon_" + m)
	return true


func garrison_open(r: String) -> bool:
	return region_grade(r) >= GRADES.size() - 1


func garrison_members(r: String) -> Array:
	return mercs.filter(func(m): return m["state"] == "garrison" and m.get("post", "") == r)


# Sends an A/S member to the region's garrison for good (until recalled); each one opens the next delivery.
func send_garrison(mid: int, r: String) -> bool:
	var m = merc_by_id(mid)
	var n := garrison_members(r).size()
	if m == null or m["state"] != "idle" or m["rank"] < GARRISON_MIN_RANK or not garrison_open(r) or n >= branch_cap(r):
		return false
	m["state"] = "garrison"
	m["post"] = r
	if n < GARRISON[r].size():
		garrison["%s:%d" % [r, n]] = day_of(game_time) + 1
	save_game()
	return true


# Brings a member home; the region's last delivery stops with them.
func recall_garrison(mid: int) -> void:
	var m = merc_by_id(mid)
	if m == null or m["state"] != "garrison":
		return
	var r: String = m["post"]
	m["state"] = "idle"
	m["post"] = ""
	garrison.erase("%s:%d" % [r, garrison_members(r).size()])
	save_game()


func garrison_on(r: String, i: int) -> bool:
	return garrison.has("%s:%d" % [r, i])


func set_garrison(r: String, i: int, on: bool) -> void:
	var key := "%s:%d" % [r, i]
	if on and garrison_open(r) and i < mini(GARRISON[r].size(), garrison_members(r).size()):
		garrison[key] = day_of(game_time) + 1
	else:
		garrison.erase(key)
	save_game()


# 개척 증표 a delivery earns: more for the rarer, slower ones.
func garrison_pay(r: String, i: int) -> int:
	return 2 * int(GARRISON[r][i]["every"])


# At the start of a day: every delivery that is due goes out if the warehouse has it (otherwise it waits a day).
func _deliver_garrisons() -> void:
	var today_n := day_of(game_time)
	for key in garrison:
		if today_n < int(garrison[key]):
			continue
		var r: String = key.get_slice(":", 0)
		var i := int(key.get_slice(":", 1))
		if i >= garrison_members(r).size(): # nobody stationed for this one (old saves)
			continue
		var g: Dictionary = GARRISON[r][i]
		var p: String = g["product"]
		if backroom[p] + stock[p] < g["qty"]: # warehouse first, then off the shelves
			continue
		var from_room: int = mini(backroom[p], g["qty"])
		backroom[p] -= from_room
		for n in g["qty"] - from_room:
			take_unit(p)
		var pay := garrison_pay(r, i)
		tokens[r] = int(tokens.get(r, 0)) + pay
		var bs: Dictionary = _branch(r)["stock"] # the branch sells what the cart brought
		bs[p] = int(bs.get(p, 0)) + int(g["qty"])
		garrison[key] = today_n + maxi(1, int(g["every"]) - (1 if region_has(r, "dev_cart") else 0))
		carts.append({"x": BUILDING_X + 40.0})
		_pop("item_" + g["product"], "×%d" % g["qty"], Vector2(200, 470), 2.5)
		_pop("ui_token", "+%d" % pay, Vector2(230, 470), 2.5)


# ---------- branches (지부) ----------

func branch_open(r: String) -> bool:
	return not garrison_members(r).is_empty()


func open_branches() -> Array:
	return REGIONS.keys().filter(func(r): return branch_open(r))


func _branch(r: String) -> Dictionary:
	if not branches.has(r):
		branches[r] = {"lv": 0, "sold": 0, "hunts": 0, "stock": {}, "sell_t": BRANCH_SELL, "hunt_t": BRANCH_HUNT, "day": {"gold": 0, "honor": 0, "loot": {}}}
	return branches[r]


func branch_rank(r: String) -> String:
	return BRANCH_RANKS[int(_branch(r)["lv"])]


func branch_cap(r: String) -> int:
	return BRANCH_CAP[int(_branch(r)["lv"])]


# Gauges to the branch's next rank (0..1 each); empty at the top.
func branch_progress(r: String) -> Dictionary:
	var b := _branch(r)
	if int(b["lv"]) >= BRANCH_NEED.size():
		return {}
	var need: Dictionary = BRANCH_NEED[int(b["lv"])]
	return {"sold": minf(float(b["sold"]) / need["sold"], 1.0), "hunts": minf(float(b["hunts"]) / need["hunts"], 1.0)}


# Next screen: main guild -> each open branch -> main guild.
func cycle_view() -> void:
	var list: Array = [""] + open_branches()
	view = list[(list.find(view) + 1) % list.size()]
	branch_walkers.clear()
	if panel.has_method("on_view_changed"):
		panel.on_view_changed()
	queue_redraw()


func _branch_pop(icon: String, text: String, pos: Vector2) -> void:
	popups.append({"text": text, "icon": icon, "pos": pos, "t": 1.5, "branch": true})


# Every branch keeps working whether it is on screen or not: its members sell the delivered goods and hunt.
func _update_branches(delta: float) -> void:
	if view != "" and not branch_open(view):
		view = "" # everyone was called home
	for r in open_branches():
		var b := _branch(r)
		var staff := garrison_members(r).size()
		b["sell_t"] -= delta * staff
		if b["sell_t"] <= 0.0:
			b["sell_t"] = BRANCH_SELL
			var have: Array = b["stock"].keys().filter(func(k): return b["stock"][k] > 0)
			if not have.is_empty():
				var k: String = have.pick_random()
				var g := int(ceil(PRODUCTS[k]["price"] * BRANCH_MARKUP))
				b["stock"][k] -= 1
				b["sold"] += 1
				b["day"]["gold"] += g
				if view == r:
					branch_walkers.append({"x": -20.0, "sprite": REGION_SPRITES[r].pick_random(), "back": false, "icon": "item_" + k, "gold": g})
		b["hunt_t"] -= delta * staff
		if b["hunt_t"] <= 0.0:
			b["hunt_t"] = BRANCH_HUNT
			var ms: Array = MONSTERS.keys().filter(func(m): return MONSTERS[m]["region"] == r and (not MONSTERS[m].get("deep", false) or r in deep_regions))
			if not ms.is_empty():
				var m: String = ms.pick_random()
				var hon := int(MONSTERS[m]["power"] * MONSTERS[m]["count"][0] * REWARD_PER_POWER * BRANCH_HONOR)
				var mat := weighted_pick(REGIONS[r]["loot"], randf())
				b["hunts"] += 1
				b["day"]["honor"] += hon
				b["day"]["loot"][mat] = int(b["day"]["loot"].get(mat, 0)) + 2
				_count_hunt({"monster": m})
				if view == r:
					_branch_pop("mon_" + m, "+%d" % hon, Vector2(BRANCH_X1 - 70, F1_TOP + 10))
		if int(b["lv"]) < BRANCH_NEED.size() and branch_progress(r).values().all(func(v): return v >= 1.0):
			b["lv"] += 1
			b["sold"] = 0
			b["hunts"] = 0
			_celebrate(REGIONS[r]["name"], "", "ui_rank_" + branch_rank(r))
	for w in branch_walkers: # a buyer walks to the shelf, pays and walks back out
		var shelf_at := BRANCH_X0 + 150.0
		w["x"] += (-1.0 if w["back"] else 1.0) * WALK_SPEED * delta
		if not w["back"] and w["x"] >= shelf_at:
			w["back"] = true
			_branch_pop(w["icon"], "+%dG" % w["gold"], Vector2(shelf_at, F1_TOP + 10))
	branch_walkers = branch_walkers.filter(func(w): return w["x"] > -30.0)


# Day's end: what every branch earned comes home.
func _settle_branches() -> void:
	for r in branches:
		var d: Dictionary = branches[r]["day"]
		if d["gold"] > 0:
			wallet += d["gold"]
			stats["sales"] += d["gold"]
			_add_extra("%s 지부" % REGIONS[r]["name"], d["gold"])
		honor += d["honor"]
		for k in d["loot"]:
			materials[k] += int(d["loot"][k])
		branches[r]["day"] = {"gold": 0, "honor": 0, "loot": {}}


# The branch screen: the region's own backdrop and ground, a one-storey lodge, its shelf, board, leader and members.
func _draw_branch(font: Font, dark: float) -> void:
	var r := view
	var b := _branch(r)
	var tint: Color = BRANCH_TINT[r]
	var own_bd: bool = building.has("backdrop_" + r)
	var bd: Texture2D = building.get("backdrop_" + r, building.get("backdrop"))
	if bd != null: # until its own painting exists: the village one, tinted
		draw_texture_rect(bd, Rect2(0, SIDEWALK_Y - 20 - bd.get_height(), W, bd.get_height()), true, (Color.WHITE if own_bd else tint).darkened(dark * 0.6))
	var own_g: bool = building.has("ground_" + r)
	var ground: Texture2D = building.get("ground_" + r, building["grass"])
	draw_texture_rect(ground, Rect2(0, SIDEWALK_Y - 24, W, 24), true, (Color.WHITE if own_g else tint).darkened(0.15 + dark * 0.45))
	_draw_weather(dark)
	var indoor := Color.WHITE.darkened(0.3 + dark * 0.2)
	draw_texture_rect(building["roof"], Rect2(BRANCH_X0 - 8, F1_TOP - 16, BRANCH_X1 - BRANCH_X0 + 16, 16), true, Color.WHITE.darkened(dark * 0.5))
	draw_texture_rect(building["wall_wood"], Rect2(BRANCH_X0, F1_TOP, BRANCH_X1 - BRANCH_X0, BACK_Y - F1_TOP), true, indoor)
	draw_texture_rect(building["floor_planks"], Rect2(BRANCH_X0, BACK_Y, BRANCH_X1 - BRANCH_X0, SIDEWALK_Y - BACK_Y), true, indoor)
	for px in [BRANCH_X0, BRANCH_X1]:
		draw_texture_rect(building["post"], Rect2(px - 3, F1_TOP, 6, SIDEWALK_Y - F1_TOP), true, indoor)
	if dark > 0.2:
		_glow(Vector2((BRANCH_X0 + BRANCH_X1) / 2.0, F1_TOP + 14), 60.0, Color(1.0, 0.75, 0.35, 0.3 * dark))
	# desk and leader on the left, shelf in the middle, board on the right
	var desk: Texture2D = props["desk"]
	var members := garrison_members(r)
	if not members.is_empty():
		draw_hero(members[0]["sprite"], BRANCH_X0 + 40.0, BACK_Y + 2, false, false, 1.0, 0.0, Color.WHITE, true)
	draw_texture(desk, Vector2(BRANCH_X0 + 16, STAND_Y - desk.get_height()))
	var shelf_at := BRANCH_X0 + 150.0
	draw_texture_rect(props["shelf"], Rect2(shelf_at - 14, BACK_Y - 60, 28, 60), false, indoor)
	var row := 0
	for k in b["stock"]: # what is left to sell, with how many
		if b["stock"][k] > 0 and row < 3:
			var it: Texture2D = props.get("item_" + k)
			if it != null:
				draw_texture_rect(it, Rect2(shelf_at + 18, BACK_Y - 58 + row * 18, 14, 14), false)
			draw_string(font, Vector2(shelf_at + 34, BACK_Y - 46 + row * 18), "%d" % b["stock"][k], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 0.95, 0.85))
			row += 1
	var board_at := Rect2(BRANCH_X1 - 100, F1_TOP + 14, 60, 40)
	if props.has("wanted_board"):
		draw_texture_rect(props["wanted_board"], board_at, false, indoor)
	else:
		draw_rect(board_at, Color(0.45, 0.32, 0.2))
	for i in range(1, members.size()): # the others keep watch by the board
		draw_hero(members[i]["sprite"], BRANCH_X1 - 120.0 + i * 34.0, STAND_Y, false, true)
	for w in branch_walkers:
		draw_hero(w["sprite"], w["x"], STAND_Y, true, w["back"])
	_draw_road(dark)


func _draw_road(dark: float) -> void:
	draw_rect(Rect2(0, SIDEWALK_Y + 10, W, 3), Color(0.42, 0.38, 0.34).darkened(dark * 0.55))
	var road := Color(0.42, 0.38, 0.34).darkened(dark * 0.5)
	draw_rect(Rect2(0, SIDEWALK_Y + 13, W, H - SIDEWALK_Y - 13), road)
	for row in 4:
		for col in range(0, int(W) + 20, 20):
			var ox := 10.0 if row % 2 == 1 else 0.0
			draw_rect(Rect2(col + ox, SIDEWALK_Y + 15 + row * 10, 16, 7), road.lightened(0.08))


func _draw_popups(font: Font, branch: bool) -> void:
	for p in popups:
		if p.get("branch", false) != branch:
			continue
		var at: Vector2 = p["pos"] - Vector2(p.get("w", 0.0) / 2.0, 0.0)
		var pa := clampf(p["t"] * 2.0, 0.0, 1.0)
		var tex: Texture2D = props.get(p.get("icon", ""))
		if tex != null:
			var pop := 1.0 + 0.3 * clampf((p["t"] - 0.7) * 4.0, 0.0, 1.0) if p.get("ding", false) else 1.0 # a quick "ding" swell
			var sz := 14.0 * pop
			draw_texture_rect(tex, Rect2(at + Vector2(7 - sz / 2.0, -11 - (sz - 14.0) / 2.0), Vector2(sz, sz)), false, Color(1, 1, 1, pa))
			at.x += 16.0
		draw_string_outline(font, at, p["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color(0.1, 0.06, 0.05, pa))
		draw_string(font, at, p["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.95, 0.4, pa))


# ---------- the lab ----------

# 명예 a research level costs: the old material bill at material prices, times the level.
static func research_cost(k: String) -> int:
	var n := 0
	for mat in RESEARCH[k]["mats"]:
		n += int(RESEARCH[k]["mats"][mat]) * int(MATERIALS[mat]["price"])
	return n * (rlv(k) + 1)


# Why this research can't start now ("" = it can).
func research_block(k: String) -> String:
	if lv("fridge") == 0: # research happens in the 연금실
		return "연금실 필요"
	if not researching.is_empty():
		return "연구 중"
	if rlv(k) >= research_max(k):
		return "완료"
	var req: String = RESEARCH[k]["req"]
	if req != "" and rlv(req) == 0:
		return "%s 먼저" % RESEARCH[req]["name"]
	if honor < research_cost(k):
		return "명예 부족"
	return ""


func research_time(k: String) -> float:
	return RESEARCH_TIME * (rlv(k) + 1)


func start_research(k: String) -> bool:
	if not RESEARCH.has(k) or research_block(k) != "":
		return false
	honor -= research_cost(k)
	researching = {"key": k, "t": research_time(k)}
	_bump("upg:fridge")
	save_game()
	return true


func _update_lab(delta: float) -> void:
	if researching.is_empty():
		return
	researching["t"] -= delta
	if researching["t"] <= 0.0:
		var k: String = researching["key"]
		research_lv[k] = rlv(k) + 1
		researching = {}
		_pop("ui_up", "Lv%d" % rlv(k), Vector2(186.0, F2_FEET - 40), 3.0)
		save_game()


# No inspector: the guild moves up the moment every goal since the last promotion is met.
func _check_audit() -> void:
	if rep_level() == REP_NEED.size() - 1 and not game_cleared and region_grade("dragon") < GRADES.size() - 1:
		reputation = REP_NEED[-2] # an old save's star points reach past B: A is only ever earned here
	if game_over or rep_level() >= REP_NEED.size() - 1:
		return
	var p := audit_progress()
	if p.is_empty() or not p.values().all(func(v): return v >= 1.0):
		return
	last_audit = {"day": day_of(game_time), "passed": true, "seen": p}
	reputation = REP_NEED[rep_level() + 1]
	audit = {"sold": 0, "jobs": 0, "pub": 0, "clean_sum": 0, "days": 0}
	_sync_supplier()
	_fill_roster()
	_celebrate(rank_name(), "", "ui_rank_" + rank_name())
	if rep_level() == GUILD_RANKS.size() - 1 and not game_cleared: # the top rank is the goal of the game
		game_cleared = true
		_show_ending()
	save_game()


# How far each thing the inspector looks at is (0..1) toward the next rank.
func audit_progress() -> Dictionary:
	var out := {}
	if rep_level() + 1 >= AUDIT_NEED.size() or AUDIT_NEED[rep_level() + 1].is_empty():
		return out
	var need: Dictionary = AUDIT_NEED[rep_level() + 1]
	for k in need:
		var have: float = audit_clean() if k == "clean" else float(region_grade("dragon")) if k == "dragon" else float(open_branches().size()) if k == "branch" else float(audit.get(k, 0))
		out[k] = minf(have / float(need[k]), 1.0)
	return out


# Average cleanliness over the days closed since the last promotion (today's, before the first close).
func audit_clean() -> float:
	return float(audit["clean_sum"]) / audit["days"] if audit["days"] > 0 else cleanliness()


func _check_payment() -> void:
	if day_of(game_time) < next_due_day:
		return
	var amount := next_payment()
	if wallet < amount:
		_go_bankrupt(amount)
		return
	wallet -= amount
	missions_paid += 1
	next_due_day += PAY_EVERY
	_pop("ui_gold", "-%dG" % amount, Vector2(320, 390), 3.0)
	save_game()


func _go_bankrupt(amount: int) -> void:
	game_over = true
	over_box = PanelContainer.new()
	over_box.position = Vector2(160, STRIP_TOP + 60)
	var box := VBoxContainer.new()
	over_box.add_child(box)
	var msg := Label.new()
	msg.text = "길드가 해산됐어요…\n%d일차 본부 주급 %dG을 못 냈어요.\n(가진 돈 %dG)" % [day_of(game_time), amount, wallet]
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(msg)
	var again := Button.new()
	again.text = "처음부터"
	again.pressed.connect(restart)
	box.add_child(again)
	add_child(over_box)


# ---------- daily receipt ----------

func _start_day() -> void:
	today = {"day": day_of(game_time), "wallet": int(wallet), "stats": stats.duplicate(), "sold": {}, "extra": {}, "in": 0.0, "out": 0.0, "hon": 0}


func _add_extra(label: String, gold: int) -> void:
	today["extra"][label] = today["extra"].get(label, 0) + gold


func _close_day() -> void:
	_settle_branches()
	_settle_inn()
	var r := {"day": today["day"], "wallet": today["wallet"], "end_wallet": int(wallet),
		"sold": today["sold"], "extra": today["extra"], "night": today.get("night", [])}
	for k in stats:
		r[k] = stats[k] - int(today["stats"].get(k, 0))
	var lv_before := rep_level()
	r["goal"] = day_goal()
	r["income"] = int(today.get("in", 0)) # every gold in / out, and 명예 earned, this day
	r["spend"] = int(today.get("out", 0))
	r["honor"] = int(today.get("hon", 0))
	audit["clean_sum"] += int(cleanliness())
	audit["days"] += 1
	var pub_gift: bool = reputation < REP_NEED[1] # first day closed: straight to E rank and a free cleaner; the pub is opened in 연구 for 0 (2026-12-11)
	if pub_gift:
		reputation = maxi(reputation, REP_NEED[1])
		upgrades["cleaner"]["level"] = maxi(lv("cleaner"), 1) # the pub's floors need mopping from day one
	receipts.append(r)
	_sync_supplier()
	_fill_roster()
	if pub_gift:
		_celebrate(rank_name(), "", "ui_rank_" + rank_name())
	elif rep_level() > lv_before:
		_celebrate(rank_name(), "", "ui_rank_" + rank_name())
	if receipts.size() > MAX_RECEIPTS:
		receipts.pop_front()
	receipts_unread += 1
	_pop("ui_clock", "+%dG -%dG" % [r["income"], r["spend"]], Vector2(320, 470), 4.0)
	_start_day()
	save_game()


func restart() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	get_tree().reload_current_scene()


func _process(delta: float) -> void:
	gps_t -= delta
	if gps_t <= 0.0:
		gps_t = 1.0
		gps_samples.append(stats["sales"])
		if gps_samples.size() > 60:
			gps_samples.pop_front()
	_update_hud()
	queue_redraw()
	if hold_t >= 0.0 and hold_tip == "":
		hold_t += delta
		if hold_t >= 1.0:
			for tip in hud_tips:
				if tip[0].has_point(hold_pos):
					hold_tip = tip[1]
	if game_over:
		return
	game_time += delta * (NIGHT_SPEED if is_night() else 1.0)
	if day_of(game_time) != today["day"]:
		_close_day()
	_check_payment()
	_deliver_garrisons()
	_check_audit()
	_check_trophies()
	if weather_day != day_of(game_time):
		_roll_day()
	_update_night()
	if game_over:
		return

	var queue := customers.filter(func(c): return c["state"] == "queue")
	spawn_timer -= delta
	if spawn_timer <= 0.0:
		spawn_timer = spawn_interval()
		if customers.filter(func(c): return c["state"] in ["queue", "browse"]).size() < MAX_QUEUE:
			_spawn_customer(queue)

	for st in stations:
		if st["customer"] == null and not queue.is_empty():
			var c: Dictionary = queue.pop_front()
			st["customer"] = c
			c["state"] = "walk"
			c["target"] = st["spot"]
	for i in queue.size():
		queue[i]["target"] = stations[-1]["spot"] + 16.0 + i * 15.0

	_update_visitors(delta)
	_update_guard(delta)

	for i in stations.size():
		var st: Dictionary = stations[i]
		if st["customer"] == null or st["customer"]["state"] != "scan":
			st["acc"] = 0.0
			continue
		st["acc"] += (main_auto_rate() if i == 0 else SELF_RATE) * delta
		var k := int(st["acc"])
		if k > 0:
			st["acc"] -= k
			scan_station(st, k)

	_update_logistics(delta)
	_auto_order(delta)
	_update_jobs(delta)
	_update_lab(delta)
	_update_cooking(delta)
	_update_waiter(delta)
	_update_workshop(delta)
	_update_cleaner(delta)
	_update_carts(delta)
	_update_branches(delta)

	for p in popups:
		if not p.has("w"): # new: measure it, centre it on its spot, and step down past any popup it would cover
			p["w"] = ThemeDB.fallback_font.get_string_size(p["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + (16.0 if p.has("icon") else 0.0)
			p["pos"].x = clampf(p["pos"].x, 4.0 + p["w"] / 2.0, W - 4.0 - p["w"] / 2.0)
			for i in 12:
				if not popups.any(func(q): return q.has("w") and not is_same(q, p) and absf(q["pos"].y - p["pos"].y) < 13.0 						and absf(q["pos"].x - p["pos"].x) < (q["w"] + p["w"]) / 2.0 + 6.0):
					break
				p["pos"].y += 13.0
		p["pos"].y -= 20.0 * delta
		p["t"] -= delta
	popups = popups.filter(func(p): return p["t"] > 0.0)
	portal_t = maxf(portal_t - delta, 0.0)
	for w in warps:
		w["t"] -= delta
	warps = warps.filter(func(w): return w["t"] > 0.0)
	for k in place_t.keys():
		place_t[k] -= delta
		if place_t[k] <= 0.0:
			place_t.erase(k)
	clerk_bounce = maxf(clerk_bounce - delta, 0.0)
	for tt in toasts:
		tt["t"] -= delta
	toasts = toasts.filter(func(tt): return tt["t"] > 0.0)

	if panel.visible:
		panel.refresh()
	save_timer -= delta
	if save_timer <= 0.0:
		save_timer = 5.0
		save_game()


func _update_visitors(delta: float) -> void:
	for c in customers:
		c["emote_t"] = c.get("emote_t", 0.0) - delta
		if not c.get("path", []).is_empty(): # walking a route (stairs to the pub and back)
			var pos := Vector2(c["x"], c["y"])
			var to: Vector2 = c["path"][0]
			if to.x != pos.x:
				c["left"] = to.x < pos.x
			pos = pos.move_toward(to, WALK_SPEED * delta)
			c["x"] = pos.x
			c["y"] = pos.y
			if pos == to:
				c["path"].pop_front()
			continue
		if c["state"] in ["to_pub", "pub", "to_toilet", "toilet", "pub_exit", "to_inn", "sleep"]:
			_update_pub_guest(c, delta)
			continue
		var strolling: bool = c["state"] in ["browse", "linger"] and c["x"] > SHOP_X # slow only among the shelves
		var speed := FLEE_SPEED if c["state"] == "flee" else WALK_SPEED * 0.6 if strolling else WALK_SPEED
		if c["target"] != c["x"]:
			c["left"] = c["target"] < c["x"]
			if randf() < delta * 0.02: # muddy boots
				_add_dirt(c["x"], STAND_Y, "foot")
		c["x"] = move_toward(c["x"], c["target"], speed * delta)
		if c["state"] == "queue" and c["type"] == "hurry":
			c["patience"] -= delta
			if c["patience"] <= 0.0:
				_return_items(c)
				stats["missed"] += 1
				_leave(c, "angry")
			continue
		if c["x"] != c["target"]:
			continue
		match c["state"]:
			"walk":
				c["state"] = "scan"
			"browse":
				if not c["talked"]:
					c["talked"] = true
					if randf() < 0.35:
						_emote(c, "question", 1.2)
				c["timer"] -= delta
				if c["timer"] <= 0.0:
					_browse_decide(c)
					c["stops"] -= 1
					if c["stops"] > 0 and not c["wishes"].is_empty():
						_next_browse_stop(c)
					elif not c["items"].is_empty():
						c["state"] = "queue" # the queue loop gives it a place in line next frame
					elif c["type"] == "quest": # nothing to buy, but still here for the board
						_go_board(c)
					else: # looked around, nothing to their liking: maybe a drink upstairs instead
						stats["missed"] += 1
						if not _try_pub(c, 0.3):
							_leave(c, "sad")
			"board": # reading the posters
				c["timer"] -= delta
				if c["timer"] <= 0.0:
					_board_decide(c)
			"to_sell": # a loot merchant at the counter
				c["state"] = "sell"
				c["timer"] = 2.0
				_emote(c, "money")
			"sell":
				c["timer"] -= delta
				if c["timer"] <= 0.0:
					_offer_loot(c, randi_range(2, 4))
					if not _try_pub(c, 0.3):
						_leave(c)
			"report": # back from the dungeon at the board
				c["timer"] -= delta
				if c["timer"] <= 0.0:
					_complete_job(c)
			"linger": # paid, chatting a bit before heading out
				c["timer"] -= delta
				if c["timer"] <= 0.0:
					_leave(c)
			"sad":
				_leave(c, c["msg"])
			"steal":
				c["state"] = "flee"
				c["target"] = DOOR_X
			"flee": # made it out the door
				stats["stolen"] += c["items"].size()
				_pop("emote_angry", "-%d" % c["items"].size(), Vector2(500, 470), 2.0)
				c["items"] = []
				c["state"] = "leave"
			"inspect": # the inspector looks the shop over, then judges
				c["timer"] -= delta
				if randf() < delta * 0.4:
					_emote(c, "question", 0.8)
				if c["timer"] <= 0.0:
					_leave(c) # an old save's inspector just goes home
			"loiter":
				c["timer"] -= delta
				if randf() < delta * 0.3:
					_emote(c, "drunk", 0.8)
				if c["timer"] <= 0.0:
					_leave(c)
	for c in customers: # a roster mercenary heading home is free for the next poster
		if c["state"] == "leave" and c["x"] == c["target"] and c.get("merc", -1) >= 0:
			var m = merc_by_id(c["merc"])
			if m != null and m["state"] == "visit":
				m["state"] = "idle"
	for c in customers:
		if c["state"] == "leave" and c["target"] == GATE_X:
			if absf(c["x"] - GATE_X) < 60.0:
				portal_t = 1.0 # opens as they come near
			if c["x"] == GATE_X and sprites.has(c["sprite"]):
				warps.append({"sprite": c["sprite"], "left": c["left"], "t": 0.45})
	customers = customers.filter(func(c): return not (c["state"] == "leave" and c["x"] == c["target"]))


# The guard runs at the nearest thief or loitering drunk, otherwise walks back to the post by the door.
func _update_guard(delta: float) -> void:
	if lv("guard") == 0:
		return
	var target = null
	for c in customers:
		var bad: bool = (c["type"] == "thief" and c["state"] in ["steal", "flee"]) or \
			(c["type"] == "drunk" and c["state"] == "loiter")
		if bad and (target == null or absf(c["x"] - guard_x) < absf(target["x"] - guard_x)):
			target = c
	guard_x = move_toward(guard_x, GUARD_POST if target == null else target["x"], GUARD_SPEED * delta)
	if target != null and absf(target["x"] - guard_x) < 8.0:
		catch(target)


func _update_hud() -> void:
	var h := hour_of(game_time)
	info_label.text = "%dG (%.1f/초)  %d일차 %02d:%02d%s" % [wallet, gold_per_sec(), day_of(game_time), int(h), int(fmod(h, 1.0) * 60.0),
		" (밤)" if is_night() else ""]
	var days := days_until_due()
	due_label.text = "주급 D-%d %dG" % [days, next_payment()]
	var warn := days <= 3 and wallet < next_payment()
	due_label.add_theme_color_override("font_color", Color(1.0, 0.4, 0.4) if warn else Color(0.85, 0.85, 0.85))
	var notes := []
	if event_on(event.get("kind", "")):
		notes.append(EVENTS[event["kind"]]["name"])
	if not jobs.is_empty():
		notes.append("의뢰 %d" % jobs.size())
	var fresh := job_offers.filter(func(o): return o.get("new", false))
	if not fresh.is_empty():
		notes.append("새 의뢰 %d" % fresh.size())
	if cleanliness() < 90.0:
		notes.append("청결 %d%%" % cleanliness())
	if receipts_unread > 0:
		notes.append("새 영수증")
	notice_label.text = " · ".join(notes)
	_update_chips()
	title_label.visible = false # the chips and buttons fill the bar now


func _update_logistics(delta: float) -> void:
	for o in orders:
		o["t"] -= delta
		if o["t"] <= 0.0:
			backroom[o["product"]] += PRODUCTS[o["product"]]["box_qty"]
			_pop("item_" + o["product"], "+%d" % PRODUCTS[o["product"]]["box_qty"], Vector2(STOCKER_HOME - 20, F1_TOP + 20))
	orders = orders.filter(func(o): return o["t"] > 0.0)

	# the porter carries one load from the warehouse to the emptiest block, then walks back
	var s := stocker
	s["x"] = move_toward(s["x"], s["target"], STOCKER_SPEED * delta)
	if s["x"] != s["target"]:
		return
	match s["state"]:
		"idle":
			var best = null
			var best_slot := ""
			for id in slot_ids():
				for b in displays[id]["blocks"]:
					var room: int = block_cap(b["key"]) - b["units"]
					if room > 0 and backroom[b["key"]] > 0 and \
							(best == null or float(b["units"]) / block_cap(b["key"]) < float(best["units"]) / block_cap(best["key"])):
						best = b
						best_slot = id
			if best == null:
				return # nothing to shelve: stays in the storeroom
			var n := mini(STOCKER_CARRY, mini(backroom[best["key"]], block_cap(best["key"]) - best["units"]))
			backroom[best["key"]] -= n
			s["carry"] = n
			s["product"] = best["key"]
			s["block"] = best
			s["state"] = "to_shelf"
			s["target"] = slot_x(best_slot)
		"to_shelf":
			var b: Dictionary = s["block"]
			var still := displays.values().any(func(d): return d["blocks"].has(b)) # removed while carrying?
			var n: int = mini(s["carry"], block_cap(b["key"]) - b["units"]) if still else 0
			if n > 0:
				b["units"] += n
				stock[b["key"]] += n
				_pop("item_" + b["key"], "+%d" % n, Vector2(s["x"], 515), 1.0)
			backroom[s["product"]] += s["carry"] - n # what doesn't fit goes back
			s["carry"] = 0
			s["block"] = null
			s["state"] = "back"
			s["target"] = STOCKER_HOME
		"back":
			s["state"] = "idle"


# ---------- drawing ----------

var skyline: Array = [] # far town houses {x, w, h}, built once from a fixed seed
var trees: Array = []   # {x, r}


func _build_backdrop() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var x := -10.0
	while x < W:
		var w := rng.randf_range(30, 60)
		skyline.append({"x": x, "w": w, "h": rng.randf_range(18, 42)})
		x += w + rng.randf_range(-4, 6)
	for i in 9:
		trees.append({"x": rng.randf_range(0, W), "r": rng.randf_range(10, 16)})


# One 64x64 frame of a sprite strip (art/<name>.png: frames 0-3 walk, 4-7 attack, unused here), feet on the
# bottom edge, drawn at HERO_SCALE facing right unless `left`. Standing still shows frame 0.
# working = play frames 4..7 (staff sheets only: hammering, sweeping, strumming...)
func draw_hero(sprite: String, x: float, feet: float, walking := false, left := false, alpha := 1.0, hop := 0.0, tint := Color.WHITE, working := false) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var frame := int(t * 8.0 + x * 0.05) % 4 if walking else 0
	if working and sprites[sprite].get_width() >= 64 * 8:
		frame = 4 + int(t * 6.0) % 4
	draw_set_transform(Vector2(x, feet), 0.0, Vector2(1.0, 0.3)) # soft oval shadow, shrinking as they hop
	draw_circle(Vector2.ZERO, 10.0 - minf(hop, 8.0) * 0.5, Color(0, 0, 0, 0.25 * alpha))
	draw_set_transform(Vector2(x, feet - hop), 0.0, Vector2(-HERO_SCALE if left else HERO_SCALE, HERO_SCALE))
	for o in [Vector2(-1.2, 0), Vector2(1.2, 0), Vector2(0, -1.2), Vector2(0, 1.2)]: # dark 1 px outline so they read against the walls
		draw_texture_rect_region(sprites[sprite], Rect2(Vector2(-32, -64) + o, Vector2(64, 64)), Rect2(frame * 64, 0, 64, 64),
			Color(0.1, 0.06, 0.08, alpha * 0.85))
	draw_texture_rect_region(sprites[sprite], Rect2(-32, -64, 64, 64), Rect2(frame * 64, 0, 64, 64), Color(tint, alpha))
	draw_set_transform(Vector2.ZERO)


func draw_visitor(c: Dictionary, font: Font) -> void:
	var x: float = c["x"]
	var y: float = c.get("y", STAND_Y)
	var walking: bool = x != c["target"]
	var fade := 0.6 if c["state"] == "leave" else 1.0
	var head := Vector2(x, y - HERO_H - 4)
	var sprite: String = c["sprite"]
	if c["type"] == "thief" and lv("crystal") > 0:
		sprite = "shadow" # the crystal ball shows the hood
	if c["type"] == "drunk" and c["state"] == "loiter":
		x += sin(Time.get_ticks_msec() / 400.0) * 3.0 # swaying
	if c["state"] == "sleep": # behind the inn door: only the Z z z over it shows
		return
	var veiled: bool = c.get("veiled", false)
	draw_hero(sprite, x, y, walking, c["left"], fade, 0.0, Color(0.12, 0.1, 0.16) if veiled else Color.WHITE) # a stranger: a dark silhouette
	if c["type"] == "hurry" and c["state"] == "queue" and c["patience"] < 10.0:
		_draw_bubble(head, "angry")
	elif c.get("emote_t", 0.0) > 0.0:
		_draw_bubble(head, c["emote"])
	if c["type"] == "thief":
		if lv("crystal") > 0 and c["state"] in ["steal", "flee"]:
			draw_string(font, head + Vector2(-4, -4), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 0.3, 0.3))
		if c["state"] == "flee" and not c["items"].is_empty():
			draw_texture_rect(props["sack"], Rect2(x - 6, y - 22, 12, 12), false, Color(0.75, 0.6, 0.4)) # loot sack


# The storeroom door at the right end of 1층: a dark room with shelves of crates (art/props/storeroom.png when drawn).
func _draw_storeroom() -> void:
	if props.has("storeroom"):
		var t: Texture2D = props["storeroom"]
		draw_texture(t, Vector2(STORE_DOOR.get_center().x - t.get_width() / 2.0, STORE_DOOR.end.y - t.get_height()).round())
		return
	draw_rect(STORE_DOOR.grow(2), Color(0.32, 0.2, 0.12)) # frame
	draw_rect(STORE_DOOR, Color(0.08, 0.06, 0.07))
	for i in 3: # crates on the shelves in there
		draw_texture(props["crate"], STORE_DOOR.position + Vector2(3 + (i % 2) * 12, 6 + i * 12), Color(0.45, 0.35, 0.28))


# The attic room (방1): its own wall, the pieces back row first, "+N" for the other rooms.
func _draw_inn() -> void:
	var room := Rect2(INN_X0 - 4, F3_TOP, INN_X1 - INN_X0 + 8, F3_FEET - F3_TOP)
	if props.has("inn_front"): # the room seen from the hall: a wall with its door
		draw_texture_rect(props["inn_front"], room, false)
	else:
		draw_rect(room, Color(0.5, 0.36, 0.24))
		draw_rect(Rect2(room.position.x, room.end.y - 10, room.size.x, 10), Color(0.38, 0.26, 0.17)) # skirting
		draw_rect(Rect2(room.end.x - 3, F3_TOP, 3, room.size.y), Color(0.25, 0.16, 0.1))
		var door := Rect2(INN_DOOR_X - 10, F3_FEET - 34, 20, 34)
		draw_rect(door.grow(2), Color(0.25, 0.16, 0.1))
		draw_rect(door, Color(0.55, 0.35, 0.2))
		draw_rect(Rect2(door.position.x + 3, door.position.y + 4, 16, 14), Color(0.48, 0.3, 0.17))
		draw_rect(Rect2(door.position.x + 3, door.position.y + 22, 16, 14), Color(0.48, 0.3, 0.17))
		draw_circle(Vector2(door.end.x - 5, door.position.y + 21), 1.5, Color(0.95, 0.8, 0.35))
	_bump_on("inn", Vector2(INN_DOOR_X, F3_FEET))
	if customers.any(func(o): return o["state"] == "sleep"): # someone is asleep: Z z z drifts up over the door
		var t := Time.get_ticks_msec() / 1000.0
		for i in 3:
			var p := fmod(t * 0.5 + i / 3.0, 1.0)
			var col := Color(0.9, 0.92, 1.0, 1.0 - p)
			draw_string(ThemeDB.fallback_font, Vector2(INN_DOOR_X + 6 + p * 10, F3_FEET - 36 - p * 12), "Z", HORIZONTAL_ALIGNMENT_LEFT, -1, int(8 + i * 2), col)
	if inn_room_count() > 1: # the other rooms: a small badge, like the shelves
		var more := "+%d" % (inn_room_count() - 1)
		var mr := Rect2(INN_X0 - 2, F3_TOP + 4, 18, 13)
		draw_rect(mr.grow(1), Color(0.95, 0.8, 0.35))
		draw_rect(mr, Color(0.08, 0.06, 0.06))
		draw_string(ThemeDB.fallback_font, mr.position + Vector2(3, 10), more, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 0.9, 0.5))


# A small white speech bubble above a head: an emote face, or a short word (the cleaner's 슥삭).
func _draw_bubble(head: Vector2, key: String, word := "") -> void:
	var font := ThemeDB.fallback_font
	var tex: Texture2D = props.get("emote_" + key)
	var text: String = word if word != "" else EMOTE_TEXT.get(key, "?")
	var w := 18.0 if tex != null else maxf(18.0, font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x + 8.0)
	var r := Rect2(head.x - w / 2.0, head.y - 18.0, w, 15.0)
	if props.has("bubble") and word == "":
		draw_texture_rect(props["bubble"], Rect2(r.position - Vector2(1, 1), r.size + Vector2(2, 5)), false)
	else:
		draw_rect(r.grow(1.0), Color(0.15, 0.1, 0.12))
		draw_rect(r, Color(1, 1, 0.97))
		draw_colored_polygon(PackedVector2Array([Vector2(head.x - 3, r.end.y), Vector2(head.x + 3, r.end.y), Vector2(head.x, r.end.y + 4)]),
			Color(1, 1, 0.97))
	if tex != null:
		draw_texture_rect(tex, Rect2(head.x - 6, r.position.y + 1.5, 12, 12), false)
	else:
		draw_string(font, Vector2(r.position.x, r.end.y - 4), text, HORIZONTAL_ALIGNMENT_CENTER, w, 9, Color(0.2, 0.12, 0.1))


# The dungeon portal outside the front door: it swirls open for someone leaving or coming back, and pulls the leaver in (shrinking, with a flash).
func _draw_portal() -> void:
	var open := clampf(portal_t * 3.0, 0.0, 1.0)
	if open <= 0.0 and warps.is_empty():
		return
	var centre := PORTAL + Vector2(0, -24)
	var spin := Time.get_ticks_msec() / 300.0
	_glow(centre, 34.0 * open, Color(0.7, 0.4, 1.0, 0.45 * open))
	draw_set_transform(centre, 0.0, Vector2(0.55 * open, open))
	draw_circle(Vector2.ZERO, 22.0, Color(0.25, 0.05, 0.35, 0.9))
	for i in 4:
		draw_arc(Vector2.ZERO, 5.0 + i * 4.5, spin + i * 1.7, spin + i * 1.7 + 4.2, 14, Color(0.8, 0.5, 1.0, 0.85), 2.0)
	draw_set_transform(Vector2.ZERO)
	for w in warps: # squeezed thin and pulled up into the swirl
		var k: float = w["t"] / 0.45
		draw_set_transform(PORTAL - Vector2(0, (1.0 - k) * 20.0), 0.0, Vector2(HERO_SCALE * k * (-1.0 if w["left"] else 1.0), HERO_SCALE * (0.4 + 0.6 * k)))
		draw_texture_rect_region(sprites[w["sprite"]], Rect2(-32, -64, 64, 64), Rect2(0, 0, 64, 64), Color(1.0, 0.85, 1.0, k))
		draw_set_transform(Vector2.ZERO)
		draw_circle(centre, 10.0 * (1.0 - k) + 2.0, Color(1, 1, 1, 0.6 * k))


# Which sprite a new visitor wears.
func _visitor_sprite(type: String, region: String) -> String:
	match type:
		"regular": return "archmage"
		"hurry": return "knight"
		"drunk": return "drum"
		"quest": return REGION_SPRITES[region].pick_random()
	return TOWNSFOLK.pick_random() # normal visitors, and thieves blending in


# A box against the back wall, with a little top and side face for depth.
# Two-colour gradient over a rect: top to bottom, or left to right.
func _grad_rect(r: Rect2, a: Color, b: Color, horizontal := false) -> void:
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([a, b, b, a] if horizontal else [a, a, b, b]))


# Soft round light: stacked circles, faint at the rim.
func _glow(p: Vector2, radius: float, col: Color) -> void:
	for i in 6:
		draw_circle(p, radius * (1.0 - i / 6.0), Color(col, col.a / 3.0))


func draw_block(r: Rect2, col: Color) -> void:
	const D := 6.0
	draw_colored_polygon([r.position, r.position + Vector2(D, -D), Vector2(r.end.x + D, r.position.y - D),
		Vector2(r.end.x, r.position.y)], col.lightened(0.3))
	draw_colored_polygon([Vector2(r.end.x, r.position.y), Vector2(r.end.x + D, r.position.y - D),
		Vector2(r.end.x + D, r.end.y - D), r.end], col.darkened(0.3))
	draw_rect(r, col)
	draw_rect(r, col.darkened(0.5), false, 1.0)


# Season tint and today's weather over the outdoors; call before any building so it covers the indoors.
const SEASON_TINT := [Color(1.0, 0.6, 0.75, 0.07), Color(0.1, 0.55, 0.25, 0.07), Color(1.0, 0.55, 0.15, 0.08), Color(0.92, 0.96, 1.0, 0.12)]

func _draw_weather(dark: float) -> void:
	var area := Rect2(0, STRIP_TOP, W, SIDEWALK_Y - STRIP_TOP)
	draw_rect(area, SEASON_TINT[season_of(day_of(game_time))] * Color(1, 1, 1, 1.0 - dark * 0.5))
	var t := game_time
	match weather:
		"heat":
			draw_rect(area, Color(1.0, 0.5, 0.1, 0.1 * (1.0 - dark * 0.6)))
		"rain":
			for i in 90:
				var p := Vector2(fposmod(i * 71.3 - t * 40.0, W), STRIP_TOP + fposmod(i * 53.9 + t * 230.0, area.size.y - 7.0))
				draw_line(p, p + Vector2(-1.5, 7), Color(0.75, 0.85, 1.0, 0.5), 1.0)
		"snow":
			for i in 60:
				var p := Vector2(fposmod(i * 71.3 + sin(t * 0.8 + i) * 8.0, W), STRIP_TOP + fposmod(i * 53.9 + t * (12.0 + i % 3 * 4.0), area.size.y - 2.0))
				draw_rect(Rect2(p.round(), Vector2(2, 2)), Color(1, 1, 1, 0.85))
		"wind":
			var u := fmod(t, 9.0) / 4.0 # a gust of leaves for 4 s out of every 9
			for i in 5:
				var x := u * (W + 200.0) - 30.0 - i * 37.0
				var p := Vector2(x, STRIP_TOP + 30.0 + fposmod(i * 29.0, 18.0) + sin(x * 0.04 + i) * 6.0) # in the sky between header and roof
				if x < W:
					var d := Vector2.from_angle(t * 5.0 + i) * 4.0
					draw_colored_polygon([p - d, p + d.orthogonal() * 0.6, p + d, p - d.orthogonal() * 0.6],
						Color(0.75, 0.5, 0.2).darkened(dark * 0.4))


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var sky := sky_color(hour_of(game_time))
	var dark := clampf((0.55 - sky.get_luminance()) / 0.4, 0.0, 1.0) # 0 = day, 1 = night
	var top := STRIP_TOP

	if WEB: # opaque page behind the panel
		draw_rect(Rect2(0, -extra_h, W, extra_h + top), Color(0.12, 0.1, 0.09))
	# sky, drifting clouds, far town roofs and trees peeking over the guild roof
	_grad_rect(Rect2(0, top, W, H - top), sky.darkened(0.2).lerp(Color(0.25, 0.3, 0.6), 0.2), sky.lightened(0.2))
	var hr := hour_of(game_time)
	if hr > 5.5 and hr < 19.5: # the sun arcs over, redder near the horizon
		var f := (hr - 5.5) / 14.0
		var sun := Vector2(lerpf(30.0, W - 30.0, f), ROOF_Y - 12.0 - sin(f * PI) * 22.0)
		var warm := Color(1.0, 0.97, 0.75).lerp(Color(1.0, 0.5, 0.25), 1.0 - sin(f * PI))
		_glow(sun, 18.0, Color(warm, 0.2))
		draw_circle(sun, 7.0, warm)
	else: # moon and stars
		var f := fmod(hr - 19.5 + 24.0, 24.0) / 10.0
		var moon := Vector2(lerpf(30.0, W - 30.0, f), ROOF_Y - 12.0 - sin(f * PI) * 22.0)
		for i in 24:
			draw_rect(Rect2(fmod(i * 97.0, W), top + fmod(i * 37.0, 50.0), 1, 1), Color(1, 1, 0.9, dark * (0.5 + 0.5 * sin(i + game_time))))
		_glow(moon, 16.0, Color(0.75, 0.8, 1.0, 0.15))
		draw_circle(moon, 6.0, Color(0.95, 0.95, 0.85))
		draw_circle(moon + Vector2(3, -2), 5.0, sky.darkened(0.2)) # crescent
	var cloud := Color(1, 1, 1, 0.75).lerp(Color(0.4, 0.45, 0.6, 0.35), dark)
	for i in 4:
		var cx := fmod(i * 190.0 + game_time * (3.0 + i), W + 160.0) - 80.0
		var cy := top + 14.0 + (i % 2) * 14.0
		if building.has("cloud"):
			draw_texture(building["cloud"], Vector2(cx - 6, cy - 16), Color.WHITE.lerp(Color(0.5, 0.55, 0.7, 0.5), dark))
			continue
		for j in 3:
			draw_circle(Vector2(cx + j * 14.0, cy - (6.0 if j == 1 else 0.0)), 10.0, cloud)
	if view != "": # a branch's own screen: only the sky is shared
		_draw_branch(font, dark)
		draw_rect(Rect2(0, HUD_Y, W, H - HUD_Y), Color(0.1, 0.1, 0.12, 0.85))
		_draw_popups(font, true)
		_draw_guild_header(font)
		_draw_side_feed(font)
		return
	if building.has("backdrop"): # painted far village and hills (bottom edge sits on the street grass), dimmed at night
		var bd: Texture2D = building["backdrop"]
		draw_texture_rect(bd, Rect2(0, SIDEWALK_Y - 20 - bd.get_height(), W, bd.get_height()), true,
			Color.WHITE.darkened(dark * 0.6))
	var far := sky.lerp(Color(0.45, 0.4, 0.4), 0.5).darkened(0.15 + dark * 0.4)
	for b in skyline if not building.has("backdrop") else []:
		var r := Rect2(b["x"], ROOF_Y - b["h"], b["w"], b["h"])
		draw_rect(r, far)
		draw_colored_polygon([r.position + Vector2(-3, 0), Vector2(r.end.x + 3, r.position.y),
			Vector2(r.position.x + r.size.x / 2.0, r.position.y - r.size.x * 0.4)], far.darkened(0.25)) # gabled roof
		if dark > 0.3:
			for wy in range(int(r.position.y) + 6, int(ROOF_Y) - 4, 10):
				for wx in range(int(r.position.x) + 6, int(r.end.x) - 6, 10):
					if (wx * 7 + wy * 13) % 4 == 0:
						draw_rect(Rect2(wx, wy, 3, 4), Color(1.0, 0.75, 0.35, dark))
	var leaf := Color(0.3, 0.55, 0.35).darkened(dark * 0.6)
	for tr in trees if not building.has("backdrop") else []:
		draw_rect(Rect2(tr["x"] - 2, ROOF_Y - 10, 4, 10), Color(0.35, 0.25, 0.2).darkened(dark * 0.6))
		draw_circle(Vector2(tr["x"], ROOF_Y - 10 - tr["r"] * 0.6), tr["r"], leaf)

	# village street outside the door: grass verge, a tree, a bush and a little fence
	var outdoor := Color.WHITE.darkened(0.15 + dark * 0.45)
	var tiles: Dictionary = building # art/building/*.png, tiled with texture_repeat
	draw_texture_rect(tiles["grass"], Rect2(0, SIDEWALK_Y - 24, BUILDING_X, 24), true, outdoor)
	draw_texture_rect(tiles["fence"], Rect2(0, SIDEWALK_Y - 30, 48, 16), true, outdoor)
	draw_texture(tiles["tree"], Vector2(-8, SIDEWALK_Y - 76), outdoor)
	draw_texture(tiles["lamp_post"], Vector2(50, SIDEWALK_Y - 68), Color.WHITE if dark > 0.2 else outdoor)
	if dark > 0.2:
		_glow(Vector2(55, SIDEWALK_Y - 62), 36.0, Color(1.0, 0.75, 0.35, 0.35 * dark))
	_draw_portal()

	draw_texture_rect(tiles["grass"], Rect2(BUILDING_END, SIDEWALK_Y - 24, W - BUILDING_END, 24), true, outdoor)

	_draw_weather(dark)

	# roof
	var f3 := lv("inn") > 0
	var wall_top := F3_TOP if f3 else F2_TOP
	var roof := Rect2(BUILDING_X - 8, ROOF3_Y if f3 else ROOF_Y, BUILDING_END - BUILDING_X + 16, F2_TOP - ROOF_Y)
	draw_texture_rect(tiles["roof"], roof, true, Color.WHITE.darkened(dark * 0.5))

	# back walls of both storeys, with windows and lanterns (lit at night)
	var rooms := [[BUILDING_X, PUB_X, F2_TOP, F2_FEET, "wall_stone"],
		[PUB_X, BUILDING_END, F2_TOP, F2_FEET, "wall_wood" if lv("pub") > 0 else "wall_stone"],
		[BUILDING_X, SHOP_X, F1_TOP, BACK_Y, "wall_stone"],
		[SHOP_X, BUILDING_END, F1_TOP, BACK_Y, "wall_wood"]]
	if f3:
		rooms.append([BUILDING_X, BUILDING_END, F3_TOP, F3_FEET, "wall_wood"])
	var indoor := Color.WHITE.darkened(0.3 + dark * 0.15) # walls toned down so characters stand out
	for rm in rooms:
		draw_texture_rect(tiles[rm[4]], Rect2(rm[0], rm[2], rm[1] - rm[0], rm[3] - rm[2]), true, indoor)
		draw_texture_rect(tiles["wainscot"], Rect2(rm[0], rm[3] - 6, rm[1] - rm[0], 6), true, indoor)
	draw_texture_rect(tiles["post"], Rect2(PUB_X - 3, F2_TOP, 6, F2_FEET - F2_TOP), true, indoor) # room divider
	for wx in [130.0, 480.0]:
		draw_texture(props["window"], Vector2(wx, F2_TOP + 14))
	if f3:
		for wx in [300.0, 460.0]:
			draw_texture(props["window"], Vector2(wx, F3_TOP + 12))
	for wx in []: # the 1층 back wall holds the wanted board instead
		draw_texture(props["window"], Vector2(wx, F1_TOP + 10))
	var lamps := [[96.0 if f3 else 236.0, F2_TOP, F2_FEET], [524.0, F2_TOP, F2_FEET], [190.0, F1_TOP, STAND_Y], [510.0, F1_TOP, STAND_Y]]
	if f3:
		lamps.append_array([[380.0, F3_TOP, F3_FEET], [560.0, F3_TOP, F3_FEET]])
	for l in lamps:
		draw_texture(props["lantern"], Vector2(l[0] - 4, l[1] + 2), Color(1, 1, 1) if dark > 0.2 else Color(0.75, 0.7, 0.65))
		if dark > 0.0:
			_glow(Vector2(l[0], l[1] + 10), 30.0, Color(1.0, 0.7, 0.3, 0.3 * dark))
		if dark > 0.0:
			draw_colored_polygon([Vector2(l[0] - 4, l[1] + 14), Vector2(l[0] + 4, l[1] + 14), Vector2(l[0] + 36, l[2]),
				Vector2(l[0] - 36, l[2])], Color(1.0, 0.75, 0.35, 0.16 * dark))

	# light and shade on the walls: dim under the ceilings and into the corners, a contact shadow along the floor,
	# and by day sunbeams slanting down-right from the 2층 windows (light comes from the top left)
	var shade := Color(0.06, 0.03, 0.08)
	for rm in rooms:
		var r := Rect2(rm[0], rm[2], rm[1] - rm[0], rm[3] - rm[2])
		_grad_rect(Rect2(r.position, Vector2(r.size.x, 20)), Color(shade, 0.5), Color(shade, 0.0))
		_grad_rect(Rect2(r.position.x, r.end.y - 12, r.size.x, 12), Color(shade, 0.0), Color(shade, 0.35))
		_grad_rect(Rect2(r.position, Vector2(18, r.size.y)), Color(shade, 0.3), Color(shade, 0.0), true)
		_grad_rect(Rect2(r.end.x - 18, r.position.y, 18, r.size.y), Color(shade, 0.0), Color(shade, 0.35), true)
	if dark < 1.0:
		var ws: Vector2 = props["window"].get_size()
		var beam := Color(1.0, 0.95, 0.75).lerp(sky, 0.3)
		for wx in [130.0, 480.0]:
			var wy := F2_TOP + 14.0
			draw_polygon(PackedVector2Array([Vector2(wx + 2, wy + 2), Vector2(wx + ws.x - 2, wy + 2),
				Vector2(wx + ws.x + 26, F2_FEET), Vector2(wx + 22, F2_FEET)]),
				PackedColorArray([Color(beam, 0.22 * (1.0 - dark)), Color(beam, 0.22 * (1.0 - dark)),
				Color(beam, 0.04 * (1.0 - dark)), Color(beam, 0.04 * (1.0 - dark))]))
	# floors: the slab between storeys (whole: no hole over the stairs, 2026-12-11) and the 1층 plank floor
	draw_texture_rect(tiles["slab"], Rect2(BUILDING_X, SLAB_Y, BUILDING_END - BUILDING_X, F1_TOP - SLAB_Y), true, indoor)
	if f3:
		draw_texture_rect(tiles["slab"], Rect2(BUILDING_X, SLAB2_Y, BUILDING_END - BUILDING_X, F2_TOP - SLAB2_Y), true, indoor)
	draw_texture_rect(tiles["floor_planks"], Rect2(BUILDING_X, BACK_Y, BUILDING_END - BUILDING_X, SIDEWALK_Y - BACK_Y),
		true, indoor)
	_grad_rect(Rect2(BUILDING_X, BACK_Y, BUILDING_END - BUILDING_X, SIDEWALK_Y - BACK_Y), Color(shade, 0.3), Color(shade, 0.0))
	draw_texture_rect(tiles["post"], Rect2(BUILDING_END - 3, wall_top, 6, SIDEWALK_Y - wall_top), true, indoor) # corner post
	# the left wall is the front door: wall post down to the doorway, then the door frame onto the street
	var door := Rect2(BUILDING_X - 8, SIDEWALK_Y - 72, 16, 72)
	draw_texture_rect(tiles["post"], Rect2(BUILDING_X - 3, wall_top, 6, door.position.y - wall_top), true, indoor)
	draw_texture(tiles["door_frame"], door.position, indoor)
	# stairs: drawn mirrored so they climb from the 1층 floor on the right up to the 2층 floor on the left
	draw_set_transform(Vector2(STAIR_BOT_X + 4, SLAB_Y - 2), 0.0, Vector2(-1.0, (BACK_Y + 4 - SLAB_Y) / 75.0))
	draw_texture(props["stairs"], Vector2.ZERO)
	if f3: # and from 2층 up to the inn on 3층
		draw_set_transform(Vector2(STAIR2_BOT_X + 4, SLAB2_Y - 2), 0.0, Vector2(-1.0, (F2_FEET + 4 - SLAB2_Y) / 75.0))
		draw_texture(props["stairs"], Vector2.ZERO)
	draw_set_transform(Vector2.ZERO)


	# 1층 wanted board: a poster per job (faded with a sword while someone is on it)
	if props.has("wanted_board"):
		draw_texture_rect(props["wanted_board"], BOARD, false, indoor)
	else:
		draw_rect(BOARD, Color(0.45, 0.3, 0.18).darkened(dark * 0.25))
		draw_rect(BOARD, Color(0.28, 0.18, 0.1), false, 2.0)
	if jobs.size() > BOARD_SHOWN: # the rest as a small dark badge
		var more := "+%d" % (jobs.size() - BOARD_SHOWN)
		var mw := font.get_string_size(more, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x + 6.0
		var mr := Rect2(BOARD.end.x - mw - 2, BOARD.position.y + 13, mw, 13)
		draw_rect(mr.grow(1), Color(0.95, 0.8, 0.35))
		draw_rect(mr, Color(0.08, 0.06, 0.06))
		draw_string(font, mr.position + Vector2(3, 10), more, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 0.9, 0.5))
	_bump_on("board", Vector2(BOARD.get_center().x, BOARD.end.y))
	var shown := jobs.duplicate()
	shown.sort_custom(func(p, q): return int(p.get("slot", 99)) < int(q.get("slot", 99)))
	for i in mini(shown.size(), BOARD_SHOWN):
		var j: Dictionary = shown[i]
		var pr := Rect2(BOARD.position + Vector2(5 + i * 18, 6), Vector2(14, 26))
		var a := 1.0 if j["state"] == "posted" else 0.4
		if props.has("poster"):
			draw_texture_rect(props["poster"], pr, false, Color(1, 1, 1, a))
		else:
			draw_rect(pr, Color(0.93, 0.86, 0.66, a))
			draw_rect(Rect2(pr.position + Vector2(2, 3), Vector2(10, 2)), Color(0.7, 0.15, 0.15, a))
			draw_rect(Rect2(pr.position + Vector2(3, 8), Vector2(8, 8)), Color(0.3, 0.25, 0.2, a * 0.6)) # monster sketch
		var mt: Texture2D = props.get("face_" + j["monster"], props.get("mon_" + j["monster"]))
		if mt != null: # the wanted monster in the middle of the paper
			draw_texture_rect(mt, Rect2(pr.position + Vector2(1, 10), Vector2(11, 11)), false, Color(1, 1, 1, a))
		draw_circle(pr.position + Vector2(7, 1), 1.5, Color(0.8, 0.2, 0.2)) # pin
		if j["state"] != "posted":
			draw_string(font, pr.position + Vector2(1, 22), "★", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.9, 0.9, 0.95))

	draw_set_transform(Vector2.ZERO)
	if inn_room_count() > 0:
		_draw_inn()

	# 1층 workshop: bench, anvil and the artisan hammering while something is being made
	if lv("workshop") > 0:
		var busy: bool = crafting["product"] != ""
		_bump_on("upg:workshop", Vector2(WORKSHOP_X + 16, WORKSHOP_FEET))
		draw_texture(props["workbench"], Vector2(WORKSHOP_X + 4, WORKSHOP_FEET - 24))
		draw_set_transform(Vector2.ZERO)
		if lv("forge") > 0: # the forge is lit
			_glow(Vector2(WORKSHOP_X + 58, WORKSHOP_FEET - 10), 16.0, Color(1.0, 0.5, 0.15, 0.5))
		if not _bump_on("upg:forge", Vector2(WORKSHOP_X + 58, WORKSHOP_FEET)):
			_bump_on("upg:workshop", Vector2(WORKSHOP_X + 58, WORKSHOP_FEET))
		draw_texture(props["anvil"], Vector2(WORKSHOP_X + 50, WORKSHOP_FEET - 14))
		draw_set_transform(Vector2.ZERO)
		draw_hero("ev_swampshop", WORKSHOP_X + 46, WORKSHOP_FEET, false, false, 1.0, 0.0, Color.WHITE, busy)
		if busy:
			if props.has("item_" + crafting["product"]): # what's on the anvil
				draw_texture_rect(props["item_" + crafting["product"]], Rect2(WORKSHOP_X + 44, WORKSHOP_FEET - 62, 12, 12), false)
		# the alchemist at the bench, stirring while something brews
		var brew: bool = brewing["product"] != ""
		draw_hero("alchemist", WORKSHOP_X + 14, WORKSHOP_FEET, false, true, 1.0, 0.0, Color.WHITE, brew)
		if brew and props.has("item_" + brewing["product"]):
			draw_texture_rect(props["item_" + brewing["product"]], Rect2(WORKSHOP_X + 12, WORKSHOP_FEET - 62, 12, 12), false)

	# 2층 pub: barrels and the bartender behind the bar, tables, the bard, and the toilet in the far corner
	if lv("pub") > 0:
		for i in 2:
			if props.has("barrel"):
				draw_texture(props["barrel"], Vector2(PUB_X + 8 + i * 16, F2_FEET - 40))
			else:
				draw_block(Rect2(PUB_X + 8 + i * 16, F2_FEET - 40, 14, 16), Color(0.55, 0.36, 0.2))
		var bt := Time.get_ticks_msec() / 1000.0
		var bx := sin(bt * 0.35) * 9.0 # the bartender paces behind the bar
		var waiter_out := not serving.is_empty() or not is_equal_approx(waiter_x, WAITER_HOME) # out on the floor with an order
		if not waiter_out:
			draw_hero("npc_bartender", PUB_X + 32 + bx, F2_FEET - 4, absf(cos(bt * 0.35)) > 0.3, cos(bt * 0.35) < 0.0)
		_bump_on("upg:pub", Vector2(PUB_X + 30, F2_FEET))
		var pot := Vector2(PUB_X + 46, F2_FEET - 30)
		if can_cook(): # the stove is there from the first recipe on; lit only while something cooks
			if props.has("stove"):
				var st: Texture2D = props["stove"]
				draw_texture(st, Vector2(pot.x - st.get_width() / 2.0, F2_FEET - 22 - st.get_height()))
			else:
				draw_rect(Rect2(pot - Vector2(8, 4), Vector2(16, 9)), Color(0.22, 0.2, 0.22))
		if not cooking.is_empty(): # fire, steam, and what's cooking
			var o: Dictionary = cooking[0]
			var ct := Time.get_ticks_msec() / 1000.0
			draw_circle(pot + Vector2(0, 6), 5.0, Color(1.0, 0.5 + 0.2 * sin(ct * 9.0), 0.1, 0.8))
			if not props.has("stove"):
				draw_rect(Rect2(pot - Vector2(8, 4), Vector2(16, 9)), Color(0.22, 0.2, 0.22))
			for i in 3:
				var rise := fmod(ct * 0.8 + i * 0.33, 1.0)
				draw_circle(pot + Vector2(sin(ct * 3.0 + i) * 3.0, -6 - rise * 16.0), 2.5 + rise * 2.0, Color(1, 1, 1, 0.5 * (1.0 - rise)))
			var head := pot + Vector2(0, -30)
			draw_circle(head, 9.0, Color(1, 1, 1, 0.92))
			draw_arc(head, 9.0, -PI / 2, -PI / 2 + TAU * (1.0 - o["t"] / COOK_TIME), 20, Color(0.95, 0.7, 0.2), 2.0)
			if props.has("dish_" + o["key"]):
				draw_texture_rect(props["dish_" + o["key"]], Rect2(head - Vector2(6, 6), Vector2(12, 12)), false)
		if props.has("bar"):
			draw_texture(props["bar"], Vector2(PUB_X + 6, F2_FEET - 22))
		else:
			draw_block(Rect2(PUB_X + 6, F2_FEET - 22, 48, 22), Color(0.5, 0.32, 0.18))
		draw_set_transform(Vector2.ZERO)
		if waiter_out:
			draw_hero("npc_bartender", waiter_x, F2_FEET, true, waiter_left)
			if not serving.is_empty() and props.has(serving[0]["icon"]):
				draw_texture_rect(props[serving[0]["icon"]], Rect2(waiter_x + (-16.0 if waiter_left else 4.0), F2_FEET - 30, 12, 12), false)
		if lv("pub_bard") > 0:
			var beat := 2.0 if fmod(Time.get_ticks_msec() / 300.0, 2.0) < 1.0 else 0.0
			draw_hero("npc_bard", PUB_X + 74, F2_FEET, false, false, 1.0, 0.0, Color.WHITE, true)
			draw_string(font, Vector2(PUB_X + 78 + beat * 2, F2_FEET - 40 - beat * 3), "♪", HORIZONTAL_ALIGNMENT_LEFT, -1, 11,
				Color(1, 0.9, 0.5))

	# stains on the floors (click to wipe)
	var stain := {"foot": Color(0.35, 0.25, 0.15, 0.55), "mud": Color(0.28, 0.2, 0.12, 0.8), "spill": Color(0.85, 0.65, 0.2, 0.6), "tissue": Color(0.95, 0.95, 0.92, 0.9)}
	for d in dirt:
		if props.has("dirt_" + d["kind"]):
			var tex: Texture2D = props["dirt_" + d["kind"]]
			draw_texture(tex, Vector2(d["x"] - tex.get_width() / 2.0, d["y"] - tex.get_height() + 3))
		else:
			draw_set_transform(Vector2(d["x"], d["y"]), 0.0, Vector2(1.0, 0.35))
			draw_circle(Vector2.ZERO, 6.0 if d["kind"] != "foot" else 4.0, stain[d["kind"]])
			draw_set_transform(Vector2.ZERO)

	# 1층 shop: one display per slot; each block's items stand on the image's shelf boards, faded when empty
	var ids := slot_ids()
	if ids.size() > 1: # the other displays, as a count left of the one that is drawn
		var badge := Rect2(slot_rect(0).position + Vector2(-24, 4), Vector2(20, 14))
		draw_rect(badge, Color(0.08, 0.06, 0.06, 0.8))
		draw_rect(badge, Color(0.95, 0.8, 0.35, 0.8), false, 1.0)
		draw_string(ThemeDB.fallback_font, badge.position + Vector2(0, 11), "+%d" % (ids.size() - 1), HORIZONTAL_ALIGNMENT_CENTER, 20, 10, Color(1, 0.92, 0.75))
	for i in mini(ids.size(), 1):
		var r := slot_rect(i)
		var d: Dictionary = displays[ids[i]]
		_bump_on("slot:" + ids[i], Vector2(r.get_center().x, r.end.y))
		draw_texture(props[SLOT_PROPS[slot_kind(ids[i])]], r.position)
		var cw: float = 20.0 / GRID[slot_kind(ids[i])].x # the image's inside runs x 4..24
		for b in d["blocks"]:
			var a := 1.0 if b["units"] > 0 else 0.3
			for c in block_cells(b):
				var pos := r.position + Vector2(4.0 + c.x * cw + (cw - 6.0) / 2.0, ROW_FLOORS[c.y] - 8.0)
				if props.has("item_" + b["key"]):
					draw_texture_rect(props["item_" + b["key"]], Rect2(pos, Vector2(6, 8)), false, Color(1, 1, 1, a))
				else:
					draw_rect(Rect2(pos, Vector2(6, 8)), Color(PRODUCTS[b["key"]]["color"], a))
			if b["discount"] > 0: # red sale tag on the block's first cell
				draw_rect(Rect2(r.position + Vector2(4.0 + b["x"] * cw, ROW_FLOORS[b["y"]] - 11.0), Vector2(3, 3)),
					Color(0.9, 0.15, 0.15))
			if b.get("night", false): # night-markup tag next to it, lit at night
				draw_rect(Rect2(r.position + Vector2(8.0 + b["x"] * cw, ROW_FLOORS[b["y"]] - 11.0), Vector2(3, 3)),
					Color(0.95, 0.8, 0.2) if is_night() else Color(0.45, 0.4, 0.3))
		var style: int = d["style"]
		if style > 0: # gold trim, then a pennant, then a glow
			draw_rect(Rect2(r.position + Vector2(0, -2), Vector2(r.size.x, 2)), Color(0.95, 0.78, 0.3))
		if style > 1:
			draw_colored_polygon(PackedVector2Array([r.position + Vector2(r.size.x / 2 - 4, -2),
				r.position + Vector2(r.size.x / 2 + 4, -2), r.position + Vector2(r.size.x / 2, 5)]), Color(0.8, 0.2, 0.25))
		if style > 2:
			draw_rect(r.grow(1), Color(1.0, 0.9, 0.5, 0.25 + 0.15 * sin(Time.get_ticks_msec() / 300.0)), false, 1.0)
		draw_set_transform(Vector2.ZERO)

	# the cleaner, mopping (after the displays, so they walk in front of them)
	if lv("cleaner") > 0:
		var cl := cleaner
		var moving: bool = not cl["path"].is_empty()
		var wiping: bool = not moving and cl["state"] in ["wipe", "toilet"]
		draw_hero("npc_cleaner", cl["pos"].x, cl["pos"].y, moving, moving and cl["path"][0].x < cl["pos"].x, 1.0, 0.0, Color.WHITE, wiping)
		if wiping:
			draw_string(font, cl["pos"] + Vector2(6, -6), "*", HORIZONTAL_ALIGNMENT_LEFT, -1, 9)
			_draw_bubble(cl["pos"] + Vector2(0, -HERO_H - 4), "sparkle")

	# reception: clerk behind the desk, desk golems
	draw_hero("ev_trader", DESK.position.x - 6, BACK_Y + 2, false, false, 1.0, 4.0 if clerk_bounce > 0.0 else 0.0)
	draw_texture(props["desk"], DESK.position)
	for i in range(1, stations.size()):
		var sx: float = stations[i]["x"]
		draw_block(Rect2(sx - 7, BACK_Y - 36, 14, 36), Color(0.5, 0.5, 0.52))
		draw_circle(Vector2(sx, BACK_Y - 28), 3, Color(0.4, 0.9, 1.0)) # golem eye

	# porter: in and out of the storeroom door, crate held over the head while carrying
	var sk := stocker
	_draw_storeroom()
	var feet := porter_feet(sk["x"])
	var inside: bool = absf(sk["x"] - STOCKER_HOME) < 6.0 and sk["carry"] == 0 # in the storeroom, in its shadow
	draw_hero("ev_cryshop", sk["x"], feet, sk["x"] != sk["target"], sk["target"] < sk["x"], 1.0, 0.0, Color(0.45, 0.42, 0.5) if inside else Color.WHITE)
	if sk["carry"] > 0:
		draw_texture(props["crate"], Vector2(sk["x"] - 11, feet - HERO_H - 14), Color(0.85, 0.65, 0.45))

	# guard by the door
	if lv("guard") > 0:
		draw_hero("shield", guard_x, STAND_Y + 2, absf(guard_x - GUARD_POST) > 1.0, true)
	for cart in carts: # a little supply cart rolling out to a garrison
		var cx: float = cart["x"]
		draw_rect(Rect2(cx - 10, STAND_Y - 12, 20, 8), Color(0.55, 0.38, 0.22))
		draw_texture(props["crate"], Vector2(cx - 8, STAND_Y - 24), Color(0.85, 0.65, 0.45))
		for wx in [-6.0, 6.0]:
			draw_circle(Vector2(cx + wx, STAND_Y - 3), 3.0, Color(0.3, 0.2, 0.12))

	for c in customers:
		draw_visitor(c, font)
	for i in pub_tables() if lv("pub") > 0 else 0: # tables go in front of the guests, who then read as sitting at them
		var tx := pub_table_x(i)
		if i == pub_tables() - 1:
			_bump_on("upg:pub_tables", Vector2(tx, F2_FEET))
		_bump_on("upg:pub_chairs", Vector2(tx, F2_FEET))
		var ttex: Texture2D = props.get("pub_table_%d" % pub_chairs(), props.get("pub_table"))
		if ttex != null: # the table art grows with its chairs; bottom centre on the floor
			draw_texture(ttex, Vector2(tx - ttex.get_width() / 2.0, F2_FEET - ttex.get_height()).round())
		else:
			draw_rect(Rect2(tx - 9, F2_FEET - 15, 18, 3), Color(0.55, 0.36, 0.2))
			draw_rect(Rect2(tx - 1, F2_FEET - 12, 2, 12), Color(0.4, 0.26, 0.15))
		draw_set_transform(Vector2.ZERO)

	# cobblestone street in front
	draw_rect(Rect2(0, SIDEWALK_Y, W, 10), Color(0.6, 0.56, 0.5).darkened(dark * 0.55))
	_draw_road(dark)

	draw_rect(Rect2(0, HUD_Y, W, H - HUD_Y), Color(0.1, 0.1, 0.12, 0.85)) # HUD band at the bottom, readable on any wallpaper
	_draw_night()
	_draw_popups(font, false)
	_draw_guild_header(font)
	_draw_side_feed(font)


# Right side under the clock: standing deliveries, then alerts sliding in and out.
func _draw_side_feed(font: Font) -> void:
	var x0 := W - 172.0
	var y := STRIP_TOP + 32.0
	for key in garrison: # standing deliveries: what goes, when, for how much (time red while the warehouse is short)
		var r := Rect2(x0, y, 166, 26)
		var gr: Dictionary = GARRISON[key.get_slice(":", 0)][int(key.get_slice(":", 1))]
		var p: String = gr["product"]
		draw_rect(r, Color(0.08, 0.1, 0.16, 0.85))
		draw_rect(r, Color(0.55, 0.75, 1.0, 0.9), false, 1.0)
		var it: Texture2D = props.get("item_" + p)
		if it != null:
			draw_texture_rect(it, Rect2(r.position + Vector2(5, 4), Vector2(18, 18)), false)
		draw_string(font, r.position + Vector2(26, 17), "×%d" % gr["qty"], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.85, 0.9, 1.0))
		var due: float = (int(garrison[key]) - 1) * DAY_LENGTH + DAY_LENGTH * DAY_START_HOUR / 24.0
		var hl := maxf((due - game_time) / DAY_LENGTH * 24.0, 0.0)
		var short: bool = backroom[p] + stock[p] < gr["qty"]
		draw_string(font, r.position + Vector2(56, 17), "%d:%02d" % [int(hl), int(fmod(hl, 1.0) * 60.0)], HORIZONTAL_ALIGNMENT_LEFT, -1, 10,
			Color(1.0, 0.45, 0.4) if short else Color(0.7, 0.8, 0.95))
		var tk: Texture2D = props.get("ui_token")
		if tk != null:
			draw_texture_rect(tk, Rect2(r.end - Vector2(46, 21), Vector2(16, 16)), false)
		draw_string(font, r.position + Vector2(0, 18), "+%d" % garrison_pay(key.get_slice(":", 0), int(key.get_slice(":", 1))), HORIZONTAL_ALIGNMENT_RIGHT, 160, 12, Color(0.75, 0.95, 0.8))
		y += 30.0
	for tt in toasts:
		var age: float = TOAST_TIME - tt["t"]
		var slide := minf(minf(age, tt["t"]) / 0.3, 1.0) # 0..1 in, 1..0 out
		var r := Rect2(x0 + (1.0 - slide) * 180.0, y, 166, 30)
		draw_rect(r, Color(0.3, 0.12, 0.08, 0.88))
		draw_rect(r, Color(1.0, 0.82, 0.3, 0.9), false, 1.0)
		var tx := r.position.x + 6
		var hero: String = tt["hero"]
		if hero != "": # the promoted member, small, cheering
			var hframe := 4 + int(Time.get_ticks_msec() / 1000.0 * 7.0 / PI) % 4
			draw_texture_rect_region(sprites[hero], Rect2(r.position + Vector2(-2, -6), Vector2(34, 34)), Rect2(hframe * 64, 16, 64, 48))
			tx += 30
		else:
			var tex: Texture2D = props.get(tt["icon"])
			if tex != null:
				draw_texture_rect(tex, Rect2(r.position + Vector2(5, 5), Vector2(20, 20)), false)
				tx += 24
		draw_string(font, Vector2(tx, r.position.y + 19), tt["text"], HORIZONTAL_ALIGNMENT_LEFT, r.end.x - tx - 4, 12, Color(1.0, 0.92, 0.5))
		y += 34.0


# ---------- input / lifecycle ----------

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		var p: Vector2 = to_local(e.position) # the layout is shifted down on tall (browser) screens
		hold_t = 0.0 if e.pressed else -1.0
		hold_pos = p
		hold_tip = ""
		if e.pressed and not game_over:
			if name_rect.has_point(p) and not open_branches().is_empty():
				cycle_view()
				return
			if view != "": # the branch screen: a tap on the lodge opens its tab
				if p.y > STRIP_TOP + 30 and p.y < HUD_Y and panel.has_method("show_branch"):
					panel.show_branch(view)
				return
			if rank_help_rect.grow(3).has_point(p):
				if panel.has_method("show_rank_info"):
					panel.show_rank_info() # promotion gauges
				return
			if clean_at(p): # wipe a stain / scrub the toilet
				return
			var ids := slot_ids()
			for i in ids.size(): # click a display to arrange its blocks
				if e.pressed and slot_rect(i).has_point(p):
					open_slot_panel(ids[i])
					return
			if counter_rect.has_point(p):
				manual_scan(1)
				return
		dragging = e.pressed and not WEB
		drag_offset = DisplayServer.mouse_get_position() - get_window().position
	elif e is InputEventMouseMotion and dragging:
		get_window().position = DisplayServer.mouse_get_position() - drag_offset


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()


func quit_game() -> void:
	save_game()
	get_tree().quit()


func save_game() -> void:
	if game_over:
		return # keep the last good save; loading it hits the same unpaid bill again
	var levels := {}
	for key in upgrades:
		levels[key] = upgrades[key]["level"]
	var back := backroom.duplicate()
	if stocker["carry"] > 0:
		back[stocker["product"]] += stocker["carry"] # a load in the porter's hands goes back to the warehouse
	for c in customers: # goods a visitor is holding go back to the warehouse
		for item in c["items"]:
			back[item["key"]] += 1
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"wallet": wallet, "levels": levels, "backroom": back,
			"orders": orders, "stats": stats, "game_time": game_time, "missions_paid": missions_paid,
			"next_due_day": next_due_day, "research": research_lv, "researching": researching, "honor": honor, "hunts": hunts, "relics": relics, "records": records, "trophies": trophies, "garrison": garrison, "branches": branches, "tokens": tokens, "sold_total": sold_total, "audit": audit, "next_audit_day": next_audit_day, "last_audit": last_audit, "guild_name": guild_name, "regions": unlocked_regions, "job_offers": job_offers, "jobs": jobs, "next_job_id": next_job_id, "dirt": dirt, "toilet_dirt": toilet_dirt, "region_progress": region_progress, "deep_regions": deep_regions, "region_nodes": region_nodes, "learned_recipes": learned_recipes, "recipe_frags": recipe_frags, "premium": premium, "signature": signature,
			"event": event, "weather": weather, "weather_day": weather_day, "event_seen": event_seen, "night_day": night_day, "game_cleared": game_cleared, "mercs": mercs, "next_merc_id": next_merc_id, "fallen": fallen, "applicants": applicants, "hire_pool": hire_pool, "hire_t": hire_t, "materials": materials,
			"craft_settings": craft_settings, "crafting": crafting, "brewing": brewing, "dishes": dishes, "order_settings": order_settings, "displays": displays, "furniture": furniture, "inn_rooms": inn_rooms,
			"today": today, "reputation": reputation, "sold_all": sold_all, "receipts": receipts, "receipts_unread": receipts_unread}))


func load_game() -> void:
	research_lv = {} # static: survives a scene reload (restart), so clear it first
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(data) != TYPE_DICTIONARY:
		return # corrupt save: start fresh rather than crash
	wallet = float(data.get("wallet", START_WALLET))
	var levels: Dictionary = data.get("levels", {})
	for key in upgrades:
		upgrades[key]["level"] = clampi(int(levels.get(key, 0)), 0, upgrades[key]["max"])
	var scribe_refund := SCRIBE_REFUND if int(levels.get("scribe", 0)) > 0 else 0 # 길드 서기 is gone: its honor comes back
	# older saves have other products / no clock: keep the starting values for them
	var saved_stock: Dictionary = data.get("stock", {})
	var saved_back: Dictionary = data.get("backroom", {})
	for k in PRODUCTS: # "stock" is only in saves from before display blocks: those units go to the warehouse
		backroom[k] = int(saved_back.get(k, 0)) + int(saved_stock.get(k, 0))
	backroom["elixir_dragon"] += int(saved_back.get("elixir", 0)) # saves from before the potions were split by kind
	backroom["stamina"] += int(saved_back.get("mana", 0))
	for o in data.get("orders", []):
		if o is Dictionary and PRODUCTS.has(o.get("product")):
			orders.append({"product": o["product"], "t": float(o.get("t", DELIVERY_TIME))})
	var saved_stats: Dictionary = data.get("stats", {})
	for k in stats:
		stats[k] = int(saved_stats.get(k, 0))
	game_time = float(data.get("game_time", START_TIME))
	missions_paid = int(data.get("missions_paid", 0))
	next_due_day = int(data.get("next_due_day", 1 + PAY_EVERY))
	var hd: Dictionary = data.get("hunts", {})
	for m in hd:
		if MONSTERS.has(m):
			hunts[m] = int(hd[m])
	relics = Array(data.get("relics", [])).filter(func(m): return MONSTERS.has(m))
	var rec: Dictionary = data.get("records", {})
	for k in records:
		records[k] = int(rec.get(k, 0))
	trophies = Array(data.get("trophies", [])).filter(func(t): return t in trophy_ids())
	honor = int(data.get("honor", 0)) + scribe_refund
	var stt: Dictionary = data.get("sold_total", {})
	for k in stt:
		sold_total[k] = int(stt[k])
	var td: Dictionary = data.get("tokens", {})
	for k in td:
		tokens[k] = int(td[k])
	var gd: Dictionary = data.get("garrison", {})
	for key in gd:
		var gr: String = str(key).get_slice(":", 0)
		if GARRISON.has(gr) and int(str(key).get_slice(":", 1)) < GARRISON[gr].size():
			garrison[key] = int(gd[key])
	var bd: Dictionary = data.get("branches", {})
	for r in bd:
		if not REGIONS.has(r) or not bd[r] is Dictionary:
			continue
		var b := _branch(r)
		var sb: Dictionary = bd[r]
		b["lv"] = clampi(int(sb.get("lv", 0)), 0, BRANCH_RANKS.size() - 1)
		b["sold"] = int(sb.get("sold", 0))
		b["hunts"] = int(sb.get("hunts", 0))
		b["sell_t"] = float(sb.get("sell_t", BRANCH_SELL))
		b["hunt_t"] = float(sb.get("hunt_t", BRANCH_HUNT))
		var st: Dictionary = sb.get("stock", {})
		for k in st:
			if PRODUCTS.has(k):
				b["stock"][k] = int(st[k])
		var sd: Dictionary = sb.get("day", {})
		b["day"]["gold"] = int(sd.get("gold", 0))
		b["day"]["honor"] = int(sd.get("honor", 0))
		var sl: Dictionary = sd.get("loot", {})
		for k in sl:
			if MATERIALS.has(k):
				b["day"]["loot"][k] = int(sl[k])
	var rd: Dictionary = data.get("research", {})
	for k in rd:
		if RESEARCH.has(k):
			research_lv[k] = clampi(int(rd[k]), 0, research_max(k))
	var rg: Dictionary = data.get("researching", {})
	researching = {"key": rg["key"], "t": float(rg.get("t", 0.0))} if RESEARCH.has(rg.get("key", "")) else {}
	var au: Dictionary = data.get("audit", {})
	for k in audit:
		audit[k] = int(au.get(k, 0))
	next_audit_day = int(data.get("next_audit_day", 1 + AUDIT_EVERY))
	last_audit = data.get("last_audit", {})
	guild_name = str(data.get("guild_name", guild_name)).left(12)
	for r in data.get("regions", []):
		if REGIONS.has(r) and not r in unlocked_regions:
			unlocked_regions.append(r)
	for k in data.get("learned_recipes", []):
		if UPGRADED.has(k) and not k in learned_recipes:
			learned_recipes.append(k)
	var sf: Dictionary = data.get("recipe_frags", {})
	for k in sf:
		if UPGRADED.has(k):
			recipe_frags[k] = int(sf[k])
	var sp: Dictionary = data.get("premium", {})
	for k in sp:
		if UPGRADED.has(k) and sp[k] is Array and sp[k].size() == 2:
			premium[k] = [int(sp[k][0]), int(sp[k][1])]
	signature = str(data.get("signature", "")) if str(data.get("signature", "")) in learned_recipes else ""
	var saved_nodes: Dictionary = data.get("region_nodes", {})
	for r in saved_nodes:
		if REGIONS.has(r) and saved_nodes[r] is Array:
			region_nodes[r] = saved_nodes[r].filter(func(n): return REGION_NODES.has(n))
	var saved_prog: Dictionary = data.get("region_progress", {})
	for k in REGIONS:
		var p = saved_prog.get(k)
		if p is Dictionary:
			region_progress[k] = {"grade": clampi(int(p.get("grade", 0)), 0, GRADES.size() - 1),
				"pct": clampf(float(p.get("pct", 0.0)), 0.0, 100.0)} # an old save's "plus" (S+1 ...) is dropped: S is the top
			if region_progress[k]["grade"] == GRADES.size() - 1:
				region_progress[k]["pct"] = 100.0
	for k in data.get("deep_regions", []):
		if REGIONS.has(k) and not k in deep_regions:
			deep_regions.append(k)
	var ev = data.get("event", {})
	if ev is Dictionary and EVENTS.has(ev.get("kind", "")) and REGIONS.has(ev.get("region", "")):
		event = {"kind": ev["kind"], "region": ev["region"], "end_time": float(ev.get("end_time", 0.0)), "sales0": float(ev.get("sales0", stats["sales"]))}
	weather = str(data.get("weather", "sun")) if WEATHER_NAMES.has(str(data.get("weather", ""))) else "sun"
	weather_day = int(data.get("weather_day", -1))
	var seen = data.get("event_seen", {})
	if seen is Dictionary:
		for k in seen:
			event_seen[str(k)] = int(seen[k])
	game_cleared = bool(data.get("game_cleared", false))
	night_day = int(data.get("night_day", -1))
	next_job_id = int(data.get("next_job_id", 0))
	toilet_dirt = 0.0 # the toilet is gone: dirt is tissues on the floor now
	for d in data.get("dirt", []):
		if d is Dictionary and dirt.size() < MAX_DIRT and d.get("kind") in ["foot", "mud", "spill", "tissue"]:
			dirt.append({"x": float(d.get("x", 0)), "y": float(d.get("y", STAND_Y)), "kind": d["kind"]})
	next_merc_id = int(data.get("next_merc_id", 0))
	fallen = Array(data.get("fallen", []))
	for m in data.get("mercs", []):
		if m is Dictionary and m.has("id"):
			var st: String = str(m.get("state", "idle"))
			mercs.append({"id": int(m["id"]), "name": str(m.get("name", "용병")), "sprite": str(m.get("sprite", TOWNSFOLK[0])),
				"rank": clampi(int(m.get("rank", 0)), 0, MERC_RANKS.size() - 1), "hp": int(m.get("hp", 40)),
				"atk": int(m.get("atk", 8)), "exp": int(m.get("exp", 0)),
				"state": st if st in ["job", "rest", "garrison"] else "idle", "rest_t": float(m.get("rest_t", 0.0)), "post": str(m.get("post", "")),
				"trait": str(m["trait"]) if MERC_TRAITS.has(m.get("trait", "")) else MERC_TRAITS.keys().pick_random(),
				"joined": int(m.get("joined", 1)), "wins": int(m.get("wins", 0)), "fails": int(m.get("fails", 0)),
				"kills": int(m.get("kills", 0)), "spent": int(m.get("spent", 0)),
				"gear": {"weapon": int(m.get("gear", {}).get("weapon", 0)), "armor": int(m.get("gear", {}).get("armor", 0)), "trinket": int(m.get("gear", {}).get("trinket", 0))},
				"plus": {"weapon": int(m.get("plus", {}).get("weapon", 0)), "armor": int(m.get("plus", {}).get("armor", 0)), "trinket": int(m.get("plus", {}).get("trinket", 0))},
				"bonus": {"hp": int(m.get("bonus", {}).get("hp", 0)), "atk": int(m.get("bonus", {}).get("atk", 0))},
				"revealed": bool(m.get("revealed", int(m.get("rank", 0)) > 0))})
	hire_pool = Array(data.get("hire_pool", []))
	for h in hire_pool:
		h["rank"] = int(h["rank"])
		h["cost"] = int(h["cost"])
	hire_t = float(data.get("hire_t", 0.0))
	var old_auto: Dictionary = data.get("auto_jobs", {}) # 길드 서기 days: those hunts start with [자동 게시] on
	for r in data.get("applicants", []):
		applicants.append(clampi(int(r), 0, MERC_RANKS.size() - 1))
	var extra_keys := ["urgent", "expire", "special", "supply", "supply_n", "supply_pref", "guard", "guard_pref", "stamina", "stamina_pref", "stop", "stop_auto", "runs", "t0", "slot", "bounty_pref", "auto", "new"] # emergency quests carry these
	for o in data.get("job_offers", []):
		if o is Dictionary and MONSTERS.has(o.get("monster")) and not o.get("urgent", false): # no more 긴급 의뢰
			var no := {"id": int(o.get("id", 0)), "monster": o["monster"], "count": int(o.get("count", 1)),
				"reward": int(o.get("reward", 0))}
			for k in extra_keys:
				if o.has(k):
					no[k] = o[k]
			if old_auto.has(no["monster"]):
				no["auto"] = true
			job_offers.append(no)
	for j in data.get("jobs", []):
		if j is Dictionary and MONSTERS.has(j.get("monster")) and j.get("state") in ["posted", "taken", "returning"] \
				and not (j.get("urgent", false) and j.get("state") == "posted"): # an old 긴급 의뢰 still out finishes; one on the board is gone
			# a mercenary walking back in isn't saved: they report (and roll success) again right after loading
			var nj := {"id": int(j.get("id", 0)), "monster": j["monster"], "count": int(j.get("count", 1)),
				"reward": int(j.get("reward", 0)), "bounty": int(j.get("bounty", 0)),
				"state": "taken" if j["state"] == "returning" else j["state"],
				"t": 0.0 if j["state"] == "returning" else float(j.get("t", 0.0)), "sprite": str(j.get("sprite", "")),
				"merc": int(j.get("merc", -1)), "min_rank": job_min_rank(j)}
			for k in extra_keys:
				if j.has(k):
					nj[k] = j[k]
			var want := int(nj.get("slot", -1))
			nj.erase("slot")
			jobs.append(nj)
			var at := want if board_fits(want, job_size(nj), nj["id"]) else free_board_slot(job_size(nj))
			if at < 0:
				jobs.erase(nj) # no room on the board any more (posters grew): a waiting one goes back to the new requests
				if nj["state"] == "posted":
					_to_offer(nj, true)
			else:
				nj["slot"] = at
	var saved_furn: Dictionary = data.get("furniture", {})
	for k in FURNITURE:
		if int(saved_furn.get(k, 0)) > 0:
			furniture[k] = int(saved_furn[k])
	var saved_rooms = data.get("inn_rooms", [])
	for r in mini(saved_rooms.size() if saved_rooms is Array else 0, inn_rooms.size()):
		for b in (saved_rooms[r].get("blocks", []) if saved_rooms[r] is Dictionary else []):
			var fk := str(b.get("key", "")) if b is Dictionary else ""
			if FURNITURE.has(fk) and inn_fits(inn_rooms[r]["blocks"], fk, Vector2i(int(b.get("x", 0)), int(b.get("y", 0)))):
				inn_rooms[r]["blocks"].append({"key": fk, "x": int(b["x"]), "y": int(b["y"])})
			elif FURNITURE.has(fk): # no longer fits: back to the pile, never lost
				furniture[fk] = int(furniture.get(fk, 0)) + 1
	var saved_mats: Dictionary = data.get("materials", {})
	for k in MATERIALS:
		materials[k] = int(saved_mats.get(k, 0))
	var saved_craft: Dictionary = data.get("craft_settings", {})
	for k in craft_keys():
		var s = saved_craft.get(k)
		if s is Dictionary:
			craft_settings[k] = {"auto": bool(s.get("auto", false)), "prio": clampi(int(s.get("prio", 3)), 1, 5), "dir": 1 if int(s.get("dir", 1)) >= 0 else -1}
	var saved_dishes: Dictionary = data.get("dishes", {})
	for k in DISHES:
		var d = saved_dishes.get(k)
		if d is Dictionary:
			dishes[k]["level"] = clampi(int(d.get("level", 0)), 0, 3) # older saves: learned by paying, counts as learned
			dishes[k]["on"] = bool(d.get("on", true))
			# saved "slots" are ignored: ingredients can no longer be swapped (2026-12-11), every dish cooks its own recipe
			if PRODUCTS.get(str(d.get("deco", "")), {}).has("deco") and not PRODUCTS[str(d["deco"])].has("doll") and str(d.get("set", "")) != "":
				dishes[k]["deco"] = str(d["deco"])
			if PRODUCTS.get(str(d.get("doll", "")), {}).has("doll") and str(d.get("set", "")) != "":
				dishes[k]["doll"] = str(d["doll"])
			if DISHES.get(str(d.get("set", "")), {}).get("drink", false) and not DISHES[k].get("drink", false) and set_count() < set_slots():
				dishes[k]["set"] = str(d["set"])
				var si := int(d.get("set_icon", -1))
				dishes[k]["set_icon"] = si if si >= 0 and si < SET_ICONS else _free_set_icon()
			dishes[k]["prio"] = clampi(int(d.get("prio", 3)), 1, 5)
			dishes[k]["set_prio"] = clampi(int(d.get("set_prio", 3)), 1, 5)
			dishes[k]["set_on"] = bool(d.get("set_on", true))
			for n in ["sold", "gold", "set_sold"]:
				dishes[k][n] = int(d.get(n, 0))
	if not data.has("records"): # older save: what it has counted so far
		records["sold"] = sold_total.values().reduce(func(acc, v): return acc + int(v), 0)
		records["dish"] = dishes.keys().filter(func(k): return not DISHES[k].get("drink", false)).reduce(func(acc, k): return acc + int(dishes[k]["sold"]), 0)
	_check_trophies(true) # earned in an older version: given now, without a toast each
	var saved_orders: Dictionary = data.get("order_settings", {})
	for k in PRODUCTS:
		var o = saved_orders.get(k)
		if o is Dictionary:
			order_settings[k] = {"auto": bool(o.get("auto", true)), "target": int(o.get("target", 10))}
	for line_key in ["crafting", "brewing"]:
		var cr = data.get(line_key, {})
		if cr is Dictionary and craft_keys().has(cr.get("product", "")): # an old save's one line may hold a potion: put it on the right one
			var line := craft_line(cr["product"])
			line["product"] = cr["product"]
			line["t"] = float(cr.get("t", CRAFT_TIME))
	var saved_displays = data.get("displays", {}) # older saves have none: _sync_displays fills them in
	if saved_displays is Dictionary:
		for id in saved_displays:
			if not GRID.has(slot_kind(id)):
				continue
			var d = saved_displays[id]
			if not d is Dictionary: # older saves: one product name per display -> one block of it
				d = {"blocks": [{"key": str(d), "x": 0, "y": 0}] if PRODUCTS.has(str(d)) else [], "style": 0}
			displays[id] = {"blocks": [], "style": clampi(int(d.get("style", 0)), 0, STYLE_COSTS.size())}
			for b in d.get("blocks", []):
				var k: String = str(b.get("key", "")) if b is Dictionary else ""
				var cell := Vector2i(int(b.get("x", 0)), int(b.get("y", 0))) if k != "" else Vector2i()
				if PRODUCTS.has(k) and PRODUCTS[k]["storage"] == slot_kind(id) and \
						fits(displays[id]["blocks"], GRID[slot_kind(id)], k, cell):
					var units := clampi(int(b.get("units", 0)), 0, PRODUCTS[k]["bundle"] + lv("shelf"))
					displays[id]["blocks"].append({"key": k, "x": cell.x, "y": cell.y, "units": units,
						"discount": 0, # discounts were dropped
						"night": bool(b.get("night", false))})
				elif PRODUCTS.has(k): # a bad block: keep its goods
					backroom[k] += int(b.get("units", 0))
	for r in data.get("receipts", []):
		if r is Dictionary and r.has("day"):
			receipts.append(r)
	receipts_unread = int(data.get("receipts_unread", 0))
	reputation = int(data.get("reputation", 0))
	var sa = data.get("sold_all", {})
	if sa is Dictionary:
		for k in sa:
			if PRODUCTS.has(k) and sa[k] is Array and sa[k].size() == 2:
				sold_all[k] = [int(sa[k][0]), int(sa[k][1])]
	var t = data.get("today")
	if t is Dictionary and t.has("day") and t.has("stats"): # JSON turns ints into floats
		today = {"day": int(t["day"]), "wallet": int(t.get("wallet", wallet)), "stats": t["stats"],
			"sold": t.get("sold", {}), "extra": t.get("extra", {}), "in": float(t.get("in", 0)), "out": float(t.get("out", 0)), "hon": int(t.get("hon", 0))}
