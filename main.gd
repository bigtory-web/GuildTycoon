extends Node2D
# Desktop adventurers' guild, seen as a side cross-section. You run the guild's supply desk: order crates, the porter
# shelves them, adventurers buy what is on the shelves. A day runs 06:00 to 06:00 (about 4 real minutes; nights pass
# twice as fast, the guild shut and its staff asleep) and closes with a receipt, the members' wages paid.
# The window is tall and transparent: the guild strip sits at the bottom, the detail panel opens above it.

const W := 640.0
const H := 598.0 # was 620: the dirt road under the building is gone, the HUD band sits right under 1층 (2026-12-13 사용자)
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
const STAIR2_TOP_X := 290.0 # 2층→3층 stairs, stacked right above the 1층 ones (2026-12-12 사용자), rising right-to-left: top on 3층 here...
const STAIR2_BOT_X := 332.0 # ...bottom on 2층 here
const F2_TOP := 426.0    # 2층 ceiling
const F2_FEET := 480.0   # 2층 floor line (furniture and feet)
const SLAB_Y := 480.0    # floor slab between the storeys, 10 px thick
const F1_TOP := 490.0    # 1층 ceiling
const BACK_Y := 544.0    # 1층: where the back wall meets the floor (furniture stands here)
const STAND_Y := 556.0   # 1층: where visitors stand, in front of the furniture
const SIDEWALK_Y := 566.0
const HUD_Y := 570.0     # bottom bar: chips, detail button (a 4 px strip of road above it)
# left of BUILDING_X is the village street; visitors come in by the door on the left, shop deep inside on the
# right, then pay at the desk by the entrance on the way out
const BUILDING_X := 70.0
const STAIR_STEP_W := 0.7 # stairs drawn at 70% width (2026-12-12 사용자: 좁게)
const STAIR_TOP_X := 290.0 # stairs rise right-to-left: top on 2층 here...
const STAIR_BOT_X := 332.0 # ...bottom on 1층 here
const SHOP_X := 338.0
const WORKSHOP_X := 84.0 # 대장간: 2층 left, the workshop (smith and alchemist) then the gear display (2026-12-12 사용자)
const WORKSHOP_FEET := F2_FEET
const FORGE_RECT := Rect2(178, F2_FEET - 44, 44, 44) # the gear display (마네킹) on 2층, art/props/forge_display.png
const PUB_X := 340.0      # 2층 right room: the pub (호프), toilet in its far corner
const PUB_EAT := 1.0      # seconds a pub guest stays once served: sit, get it, go (2026-12-14 사용자)
const DISH_PRICE_RATE := 0.8 # food (not drinks) sells for this share of its listed price (2026-12-11)
# characters don't talk: they show a face in a bubble. Text is only the fallback when art/ui/emote_<key>.png is missing.
const EMOTE_TEXT := {"happy": "^^", "love": "<3", "angry": "!!", "sad": "..", "scared": "!", "sick": "~", "money": "G",
	"music": "♪", "drunk": "@", "zzz": "z", "question": "?", "sparkle": "*"}
const BUILDING_END := 626.0
const DOOR_X := -30.0      # off-screen, left: where visitors come from and go back to
const HERO_SCALE := 0.72 # was 0.84: smaller, toward a lower ceiling and a 3층 (2026-12-11)
const HERO_H := 35.0       # drawn character height at HERO_SCALE
const SLOT_W := 34.0       # one display (shelf / cabinet / chest / rack) per slot
const DESK := Rect2(98, 518, 48, 30) # where the desk stood (gone 2026-12-12 사용자): loot sellers still stop here, effects still land here
# upgrade tree (drawn by panel.gd): a child can only be bought once its parent has a level
const UPGRADE_PARENT := {
		"inn": "pub", "inn_rooms": "inn", "set_slots": "pub", "fridge": "workshop", "stamina_lab": "fridge", "elixir_lab": "fridge"}
const SLOT_PROPS := {"shelf": "shelf", "fridge": "cabinet_mana", "freezer": "chest_ice", "forge": "rack_weapon", "cold": "shelf_cold", "hot": "shelf_hot"}
const MAX_QUEUE := 10 # shoppers inside at once: the rest of an hour's group waits outside until one leaves
const VISIT_WAVE := [2, 3, 4, 5, 6, 8] # visitors arriving on each hour 06~19, by guild rank F..A (2026-12-14 사용자)
const CROWD := 2.0 # the guild is no shopping mall: visitors come this many times less often and each buys this many times more
const WALK_SPEED := 40.0
const BUY_WANTED := 0.7      # chance a browsing visitor takes a display's goods they came for
const BUY_IMPULSE := 0.2     # ...or goods they didn't plan to buy
const STOCKER_HOME := BUILDING_END - 18.0  # the porter waits inside the storeroom door at the right end of 1층

const DELIVERY_TIME := 3.0
const DAY_LENGTH := 300.0    # game seconds per day (real time is shorter: nights run NIGHT_SPEED times faster)
const NIGHT_SPEED := 4.0     # 06-24 takes 225 real seconds, 00-06 only about 19 (2026-12-14 사용자: nights twice as fast)
const DAY_START_HOUR := 0.0  # a guild day (and its receipt) closes at 24:00 with the day's result card (2026-12-14 사용자)
const MAX_RECEIPTS := 30
# character sprites (art/<name>.png, 8 frames of 64x64 in a row)
const TOWNSFOLK := ["wolf", "dancer", "boar", "fox", "drum", "squire", "batling", "valkyrie", "assassin", "demonlord"] # customers only (타이니 히어로즈 전사·암살자): never a member's picture
# 12-20: only the names are drawn from here now (_roll_applicants); the rest is for members of older saves.
# 용병 명단 (2026-12-12 사용자: 고용 없음; 2026-12-15: 지역 등급 C·B·A·S 업마다 보충; 2026-12-16: 그림은 타이니 히어로즈 영웅, 직업은 그림대로, 이름으로 구분).
# [sprite, name, region, region grade it joins at (-1 = when the region opens), rank on joining, quirk]
const MERC_ROSTER := [
	# 초원 (처음 7명: 기사 3 · 궁수 2 · 마법사 2, 지역 등급으로 3명 더 = 10명). 힐러 없음 (12-19 사용자 30-2)
	["shield", "레온", "meadow", -1, 0, "loyal"], ["ranger", "카일", "meadow", -1, 1, "shopper"],
	["shield", "민수", "meadow", -1, 0, "shopper"], ["candle", "지아", "meadow", -1, 0, "loyal"], ["ranger", "하준", "meadow", -1, 1, "brag"],
	["shield", "서연", "meadow", -1, 0, "debt"], ["candle", "유진", "meadow", -1, 1, "loyal"],
	["ranger", "다인", "meadow", 1, 1, "shopper"], ["candle", "세라", "meadow", 2, 1, "brag"],
	["shield", "엘라", "meadow", 4, 2, "debt"],
	# 어둠의 숲 (해금 3: 직업마다 1명 + C 1 + B 2 + S 2 = 8명; 다른 지역도 같다)
	["windlord", "도윤", "forest", -1, 2, "loyal"], ["bat", "아린", "forest", -1, 2, "shopper"], ["bear", "마르코", "forest", -1, 2, "brag"],
	["bear", "수아", "forest", 1, 2, "timid"],
	["windlord", "에린", "forest", 2, 2, "debt"], ["bat", "카이", "forest", 2, 2, "loyal"],
	["bear", "바크", "forest", 4, 3, "timid"], ["windlord", "니나", "forest", 4, 3, "brag"],
	# 버려진 광산
	["cannon", "루나", "mine", -1, 3, "brag"], ["mudgolem", "드렉", "mine", -1, 3, "loyal"], ["thunderbird", "베라", "mine", -1, 3, "timid"],
	["mudgolem", "토르", "mine", 1, 3, "debt"],
	["cannon", "가렌", "mine", 2, 3, "debt"], ["thunderbird", "이안", "mine", 2, 3, "shopper"],
	["mudgolem", "티아", "mine", 4, 4, "loyal"], ["cannon", "제이", "mine", 4, 4, "timid"],
	# 설산
	["knight", "오웬", "snow", -1, 4, "shopper"], ["gate", "프레야", "snow", -1, 4, "loyal"], ["warlock", "칼", "snow", -1, 4, "debt"],
	["knight", "아이리스", "snow", 1, 4, "timid"],
	["gate", "브람", "snow", 2, 4, "brag"], ["warlock", "루카", "snow", 2, 4, "shopper"],
	["knight", "시엘", "snow", 4, 5, "timid"], ["gate", "에릭", "snow", 4, 5, "brag"],
	# 용의 둥지
	["kraken", "케인", "dragon", -1, 5, "debt"], ["shaman", "발키", "dragon", -1, 5, "brag"], ["necro", "이그니", "dragon", -1, 5, "shopper"],
	["kraken", "클레어", "dragon", 1, 5, "timid"],
	["shaman", "노아", "dragon", 2, 5, "loyal"], ["necro", "단테", "dragon", 2, 5, "shopper"],
	["kraken", "릴리", "dragon", 4, 6, "shopper"], ["shaman", "볼크", "dragon", 4, 6, "debt"],
]
# 직업 (2026-12-16 사용자): a member's job is their picture's. A party takes at most one of each; party slots and 마네킹 go in this order.
const ROLES := ["기사", "궁수", "마법사"]
const ROLE_ICONS := ["role_knight", "role_archer", "role_mage"] # art/ui/<이름>.png, 12×12
const REGION_SPRITES := {"meadow": ["shield", "ranger", "candle"], "forest": ["bear", "windlord", "bat"],
	"mine": ["mudgolem", "cannon", "thunderbird"], "snow": ["knight", "gate", "warlock"],
	"dragon": ["kraken", "shaman", "necro"]} # = MERC_ROSTER by region, in ROLES order
# 스킬 (12-20 사용자 41-2 고침: "직업마다 몇가지씩해서 랜덤", 회복 없음): every SKILL_EVERY-th blow of a member lands this on top, worth one
# stat × its rate, so the stat says which 장비 suits them. An average member's adds half their 공격 again, whichever stat it is (임시).
const SKILL_EVERY := 4
const SKILL_RATE := {"hp": 0.2, "atk": 2.0, "mag": 2.0}
const SKILLS := {
	"k_hp": {"name": "방패치기", "role": 0, "stat": "hp"}, "k_atk": {"name": "강타", "role": 0, "stat": "atk"}, "k_mag": {"name": "마력 검", "role": 0, "stat": "mag"},
	"a_hp": {"name": "버티고 쏘기", "role": 1, "stat": "hp"}, "a_atk": {"name": "연속 공격", "role": 1, "stat": "atk"}, "a_mag": {"name": "마법 화살", "role": 1, "stat": "mag"},
	"m_hp": {"name": "생명 불꽃", "role": 2, "stat": "hp"}, "m_atk": {"name": "지팡이 치기", "role": 2, "stat": "atk"}, "m_mag": {"name": "큰 한 방", "role": 2, "stat": "mag"},
}
const ROLE_STATS := [[1.25, 0.95, 0.6], [1.0, 1.25, 0.7], [1.0, 0.9, 1.5]] # 체력 · 공격력 · 마력 of each 직업, × STAT_SPREAD by luck (임시)
const STAT_SPREAD := [0.7, 1.3]
const CHEATS := ["+10,000G", "연구 즉시 완료", "모든 연구·관리·지역 해금", "하루 마감 (06:00로)",
	"시간 5배속 켜기/끄기", "재고 가득 채우기", "길드원 최고 티어"]
const STAFF_SPRITES := ["ev_trader", "ev_cryshop", "ev_swampshop",
	"npc_bartender", "alchemist", "npc_cook", "staff_bartender", "staff_smith", "staff_clerk"]
const SLEEP_STAFF := ["ev_swampshop", "alchemist", "npc_researcher", "npc_bartender", "npc_cook", "ev_trader", "ev_cryshop",
	"staff_bartender", "staff_smith", "staff_clerk", "staff_board", "staff_fest"] # staff_inn stays up: the inn works at night
# staff_*: the guild's own staff, drawn facing the viewer at their spot by the wall (2026-12-14 사용자), unlike the side-on visitors
const START_TIME := DAY_LENGTH * 7.0 / 24.0 # day 1, 07:00
const JOB_NEAR_RANK := 4.0 # members pick posters near their own rank this much more often (else high ranks idle on meadow jobs and the dragon waits)
const PAY_EVERY := 7 # 주급: every week, apart from the members' 일급 and whoever is hired (12-20 사용자 39-2: "주급은 길드원 고용 수랑 관계없잖아")
const WEEKLY_FEE := [50, 150, 300, 600, 1000, 1500] # by guild rank F..A (임시)
const RED_DAYS := 7 # this many days in the red without a break and the guild is dissolved (12-20 사용자)
const SAVE_PATH := "user://save.json"
const SAVE_BAK := "user://save.bak.json" # the save before the last one: loaded when save.json is missing or broken
const SAVE_TMP := "user://save.tmp.json" # written first, then renamed: a crash mid-write never touches save.json
const START_STOCK := {"herb": 8, "bread": 6}
const START_WALLET := 500.0 # two 초원 members (210 each) and a few days of 일급·출동비; nobody joins free (12-20 사용자: "차라리 기본 지급금을 높여서 예외처리를 방지하자", 임시)

# "craft": true items are never ordered, only made in the workshop (box_qty/box_cost unused for them)
# shape = cells one block takes on a display grid; bundle = units one block holds; tier = 거래처 확장 level needed
const PRODUCTS := {
	"herb": {"name": "약초", "storage": "shelf", "price": 2, "box_qty": 10, "box_cost": 10, "color": Color(0.4, 0.8, 0.3),
		"shape": [Vector2i(0, 0)], "bundle": 5},
	"bread": {"name": "여행용 빵", "storage": "shelf", "price": 3, "box_qty": 8, "box_cost": 14, "color": Color(0.85, 0.62, 0.32),
		"shape": [Vector2i(0, 0)], "bundle": 4},
	"scroll": {"name": "귀환 주문서", "storage": "shelf", "price": 5, "box_qty": 6, "box_cost": 18, "color": Color(0.96, 0.92, 0.72),
		"shape": [Vector2i(0, 0), Vector2i(1, 0)], "bundle": 3},
	"torch": {"name": "횃불", "storage": "shelf", "price": 4, "box_qty": 8, "box_cost": 16, "color": Color(0.95, 0.55, 0.2),
		"shape": [Vector2i(0, 0), Vector2i(0, 1)], "bundle": 4, "tier": 1},
	"rope": {"name": "밧줄", "storage": "shelf", "price": 4, "box_qty": 6, "box_cost": 12, "color": Color(0.75, 0.62, 0.4),
		"shape": [Vector2i(0, 0), Vector2i(1, 0)], "bundle": 3, "tier": 1},
	"antidote": {"name": "해독제", "storage": "shelf", "price": 7, "box_qty": 6, "box_cost": 24, "color": Color(0.5, 0.85, 0.55),
		"shape": [Vector2i(0, 0)], "bundle": 3, "tier": 2},
	"map": {"name": "던전 지도", "storage": "shelf", "price": 12, "box_qty": 4, "box_cost": 28, "color": Color(0.9, 0.82, 0.6),
		"shape": [Vector2i(0, 0), Vector2i(1, 0)], "bundle": 2, "tier": 3},
	"tent": {"name": "야영 텐트", "storage": "shelf", "price": 20, "box_qty": 2, "box_cost": 24, "color": Color(0.45, 0.6, 0.35),
		"shape": [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)], "bundle": 1, "tier": 4},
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
	"frost": {"name": "서리 결정", "storage": "cold", # 얼음 매대에만 (2026-12-12 사용자)
		 "price": 54, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.6, 0.92, 1.0),
		"shape": [Vector2i(0, 0), Vector2i(0, 1)], "bundle": 2},
	"icecandy": {"name": "얼음 사탕", "storage": "cold", "price": 26, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.55, 0.8, 1.0),
		"shape": [Vector2i(0, 0)], "bundle": 3},
	# seasonal goods: made any time, bought only in their season ("season" 0 봄 … 3 겨울)
	"bouquet": {"name": "꽃다발", "storage": "shelf", "price": 30, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(1.0, 0.7, 0.8),
		"shape": [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 0)], "bundle": 2, "season": 0},
	"lantern": {"name": "반딧불 등", "storage": "shelf", "price": 44, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.85, 1.0, 0.45),
		"shape": [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2)], "bundle": 2, "season": 1},
	"shroom_basket": {"name": "버섯 바구니", "storage": "shelf", "price": 50, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.9, 0.55, 0.25),
		"shape": [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)], "bundle": 2, "season": 2},
	"cloak": {"name": "겨울 망토", "storage": "shelf", "price": 80, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.8, 0.2, 0.2),
		"shape": [Vector2i(0, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)], "bundle": 1, "season": 3},
	"coldflask": {"name": "냉기 물병", "storage": "cold", "price": 48, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.7, 0.95, 1.0),
		"shape": [Vector2i(0, 0), Vector2i(0, 1)], "bundle": 2},
	"skewer": {"name": "화염 고기 꼬치", "storage": "hot", "price": 124, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.9, 0.35, 0.2),
		"shape": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)], "bundle": 2},
	"emberstone": {"name": "불씨 돌", "storage": "hot", "price": 114, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(1.0, 0.55, 0.15),
		"shape": [Vector2i(0, 0)], "bundle": 2},
	"lavabread": {"name": "용암 빵", "storage": "hot", "price": 118, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.85, 0.4, 0.15),
		"shape": [Vector2i(0, 0), Vector2i(1, 0)], "bundle": 2},
	# 얼음·화염 매대 새 상품 (2026-12-17 사용자: 6×6이 된 만큼 매대마다 8종). Open with the display, like the three above.
	"ice_jelly": {"name": "얼음 젤리", "storage": "cold", "price": 32, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.6, 0.9, 0.95),
		"shape": [Vector2i(0, 0), Vector2i(1, 0)], "bundle": 3},
	"frost_shroom": {"name": "서리 버섯 절임", "storage": "cold", "price": 42, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.7, 0.75, 0.95),
		"shape": [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)], "bundle": 2},
	"ice_arrows": {"name": "얼음 화살 묶음", "storage": "cold", "price": 54, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.75, 0.9, 1.0),
		"shape": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)], "bundle": 2},
	"frost_fan": {"name": "냉기 부채", "storage": "cold", "price": 68, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.8, 0.95, 1.0),
		"shape": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1)], "bundle": 2},
	"ice_statue": {"name": "얼음 조각상", "storage": "cold", "price": 92, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.65, 0.88, 1.0),
		"shape": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)], "bundle": 1},
	"sulfur_candle": {"name": "유황 초", "storage": "hot", "price": 94, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.95, 0.8, 0.25),
		"shape": [Vector2i(0, 0), Vector2i(0, 1)], "bundle": 3},
	"lava_shroom": {"name": "용암 버섯 구이", "storage": "hot", "price": 98, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.9, 0.45, 0.2),
		"shape": [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)], "bundle": 2},
	"fire_pot": {"name": "불꽃 무쇠 냄비", "storage": "hot", "price": 106, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.45, 0.4, 0.4),
		"shape": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)], "bundle": 2},
	"scale_brazier": {"name": "비늘 화로", "storage": "hot", "price": 148, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.85, 0.3, 0.15),
		"shape": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)], "bundle": 1},
	"tail_bbq": {"name": "용꼬리 바비큐", "storage": "hot", "price": 185, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.8, 0.35, 0.2),
		"shape": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1)], "bundle": 1},
	# 장비 (2026-12-12 · 12-16 사용자): 지역마다 투구·갑옷·무기. 대장간 마네킹에 놓으면 길드가 제작·지급 (수치는 GEAR_STAT).
	# 무기는 직업마다 하나씩 ("role" = ROLES 순서, 같은 지역이면 수치·값·재료가 같다). 투구·갑옷은 누구나, 착용 랭크 제한 없음.
	"head_meadow": {"name": "견습 두건", "storage": "forge", "region": "meadow", "price": 15, "craft": true, "box_qty": 1, "box_cost": 0,
		"color": Color(0.6, 0.42, 0.25), "shape": [Vector2i(0, 0)], "bundle": 1, "gear": "head", "gear_tier": 1},
	"body_meadow": {"name": "견습 가죽옷", "storage": "forge", "region": "meadow", "price": 20, "craft": true, "box_qty": 1, "box_cost": 0,
		"color": Color(0.6, 0.42, 0.25), "shape": [Vector2i(0, 0)], "bundle": 1, "gear": "body", "gear_tier": 1},
	"wpn_meadow": {"name": "견습 단검", "storage": "forge", "region": "meadow", "price": 18, "craft": true, "box_qty": 1, "box_cost": 0,
		"color": Color(0.6, 0.42, 0.25), "shape": [Vector2i(0, 0), Vector2i(0, 1)], "bundle": 1, "gear": "weapon", "gear_tier": 1, "role": 0},
	"wpn_meadow_a": {"name": "견습 활", "storage": "forge", "region": "meadow", "price": 18, "craft": true, "box_qty": 1, "box_cost": 0,
		"color": Color(0.6, 0.42, 0.25), "shape": [Vector2i(0, 0), Vector2i(0, 1)], "bundle": 1, "gear": "weapon", "gear_tier": 1, "role": 1},
	"wpn_meadow_m": {"name": "견습 지팡이", "storage": "forge", "region": "meadow", "price": 18, "craft": true, "box_qty": 1, "box_cost": 0,
		"color": Color(0.6, 0.42, 0.25), "shape": [Vector2i(0, 0), Vector2i(0, 1)], "bundle": 1, "gear": "weapon", "gear_tier": 1, "role": 2},
	"head_forest": {"name": "사냥꾼 모자", "storage": "forge", "region": "forest", "price": 33, "craft": true, "box_qty": 1, "box_cost": 0,
		"color": Color(0.35, 0.6, 0.3), "shape": [Vector2i(0, 0)], "bundle": 1, "gear": "head", "gear_tier": 2},
	"body_forest": {"name": "사냥꾼 조끼", "storage": "forge", "region": "forest", "price": 44, "craft": true, "box_qty": 1, "box_cost": 0,
		"color": Color(0.35, 0.6, 0.3), "shape": [Vector2i(0, 0)], "bundle": 1, "gear": "body", "gear_tier": 2},
	"wpn_forest": {"name": "사냥꾼 활", "storage": "forge", "region": "forest", "price": 39, "craft": true, "box_qty": 1, "box_cost": 0,
		"color": Color(0.35, 0.6, 0.3), "shape": [Vector2i(0, 0), Vector2i(0, 1)], "bundle": 1, "gear": "weapon", "gear_tier": 2, "role": 1},
	"wpn_forest_k": {"name": "사냥꾼 검", "storage": "forge", "region": "forest", "price": 39, "craft": true, "box_qty": 1, "box_cost": 0,
		"color": Color(0.35, 0.6, 0.3), "shape": [Vector2i(0, 0), Vector2i(0, 1)], "bundle": 1, "gear": "weapon", "gear_tier": 2, "role": 0},
	"wpn_forest_m": {"name": "사냥꾼 지팡이", "storage": "forge", "region": "forest", "price": 39, "craft": true, "box_qty": 1, "box_cost": 0,
		"color": Color(0.35, 0.6, 0.3), "shape": [Vector2i(0, 0), Vector2i(0, 1)], "bundle": 1, "gear": "weapon", "gear_tier": 2, "role": 2},
	"head_mine": {"name": "광부 안전모", "storage": "forge", "region": "mine", "price": 60, "craft": true, "box_qty": 1, "box_cost": 0,
		"color": Color(0.6, 0.65, 0.75), "shape": [Vector2i(0, 0)], "bundle": 1, "gear": "head", "gear_tier": 3},
	"body_mine": {"name": "광부 흉갑", "storage": "forge", "region": "mine", "price": 80, "craft": true, "box_qty": 1, "box_cost": 0,
		"color": Color(0.6, 0.65, 0.75), "shape": [Vector2i(0, 0)], "bundle": 1, "gear": "body", "gear_tier": 3},
	"wpn_mine": {"name": "광부 곡괭이", "storage": "forge", "region": "mine", "price": 70, "craft": true, "box_qty": 1, "box_cost": 0,
		"color": Color(0.6, 0.65, 0.75), "shape": [Vector2i(0, 0), Vector2i(0, 1)], "bundle": 1, "gear": "weapon", "gear_tier": 3, "role": 0},
	"wpn_mine_a": {"name": "광부 석궁", "storage": "forge", "region": "mine", "price": 70, "craft": true, "box_qty": 1, "box_cost": 0,
		"color": Color(0.6, 0.65, 0.75), "shape": [Vector2i(0, 0), Vector2i(0, 1)], "bundle": 1, "gear": "weapon", "gear_tier": 3, "role": 1},
	"wpn_mine_m": {"name": "광부 등불 지팡이", "storage": "forge", "region": "mine", "price": 70, "craft": true, "box_qty": 1, "box_cost": 0,
		"color": Color(0.6, 0.65, 0.75), "shape": [Vector2i(0, 0), Vector2i(0, 1)], "bundle": 1, "gear": "weapon", "gear_tier": 3, "role": 2},
	"head_snow": {"name": "설원 털모자", "storage": "forge", "region": "snow", "price": 99, "craft": true, "box_qty": 1, "box_cost": 0,
		"color": Color(0.8, 0.9, 1.0), "shape": [Vector2i(0, 0)], "bundle": 1, "gear": "head", "gear_tier": 4},
	"body_snow": {"name": "설원 털옷", "storage": "forge", "region": "snow", "price": 132, "craft": true, "box_qty": 1, "box_cost": 0,
		"color": Color(0.8, 0.9, 1.0), "shape": [Vector2i(0, 0)], "bundle": 1, "gear": "body", "gear_tier": 4},
	"wpn_snow": {"name": "설원 얼음창", "storage": "forge", "region": "snow", "price": 115, "craft": true, "box_qty": 1, "box_cost": 0,
		"color": Color(0.8, 0.9, 1.0), "shape": [Vector2i(0, 0), Vector2i(0, 1)], "bundle": 1, "gear": "weapon", "gear_tier": 4, "role": 0},
	"wpn_snow_a": {"name": "설원 얼음활", "storage": "forge", "region": "snow", "price": 115, "craft": true, "box_qty": 1, "box_cost": 0,
		"color": Color(0.8, 0.9, 1.0), "shape": [Vector2i(0, 0), Vector2i(0, 1)], "bundle": 1, "gear": "weapon", "gear_tier": 4, "role": 1},
	"wpn_snow_m": {"name": "설원 수정 지팡이", "storage": "forge", "region": "snow", "price": 115, "craft": true, "box_qty": 1, "box_cost": 0,
		"color": Color(0.8, 0.9, 1.0), "shape": [Vector2i(0, 0), Vector2i(0, 1)], "bundle": 1, "gear": "weapon", "gear_tier": 4, "role": 2},
	"head_dragon": {"name": "용비늘 투구", "storage": "forge", "region": "dragon", "price": 156, "craft": true, "box_qty": 1, "box_cost": 0,
		"color": Color(0.9, 0.3, 0.2), "shape": [Vector2i(0, 0)], "bundle": 1, "gear": "head", "gear_tier": 5},
	"body_dragon": {"name": "용비늘 갑옷", "storage": "forge", "region": "dragon", "price": 208, "craft": true, "box_qty": 1, "box_cost": 0,
		"color": Color(0.9, 0.3, 0.2), "shape": [Vector2i(0, 0)], "bundle": 1, "gear": "body", "gear_tier": 5},
	"wpn_dragon": {"name": "용비늘 대검", "storage": "forge", "region": "dragon", "price": 182, "craft": true, "box_qty": 1, "box_cost": 0,
		"color": Color(0.9, 0.3, 0.2), "shape": [Vector2i(0, 0), Vector2i(0, 1)], "bundle": 1, "gear": "weapon", "gear_tier": 5, "role": 0},
	"wpn_dragon_a": {"name": "용뼈 활", "storage": "forge", "region": "dragon", "price": 182, "craft": true, "box_qty": 1, "box_cost": 0,
		"color": Color(0.9, 0.3, 0.2), "shape": [Vector2i(0, 0), Vector2i(0, 1)], "bundle": 1, "gear": "weapon", "gear_tier": 5, "role": 1},
	"wpn_dragon_m": {"name": "용의 불꽃 지팡이", "storage": "forge", "region": "dragon", "price": 182, "craft": true, "box_qty": 1, "box_cost": 0,
		"color": Color(0.9, 0.3, 0.2), "shape": [Vector2i(0, 0), Vector2i(0, 1)], "bundle": 1, "gear": "weapon", "gear_tier": 5, "role": 2},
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
	# 데코 (접시 and 인형 in one group, 2026-12-14 사용자): made from monster materials when a set goes out; a 세트 needs
	# its one 데코 (no 데코, no set) and gains its "deco" appeal. Opens with its region.
	"deco_leaf": {"name": "풀잎 접시", "storage": "pub", "price": 4, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.5, 0.8, 0.35),
		"shape": [Vector2i(0, 0)], "bundle": 1, "grade": 0, "deco": 2, "region": "meadow"},
	"deco_fur": {"name": "털가죽 접시", "storage": "pub", "price": 6, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.55, 0.42, 0.32),
		"shape": [Vector2i(0, 0)], "bundle": 1, "grade": 0, "deco": 3, "region": "forest"},
	"deco_iron": {"name": "철 접시", "storage": "pub", "price": 14, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.6, 0.62, 0.68),
		"shape": [Vector2i(0, 0)], "bundle": 1, "grade": 1, "deco": 6, "region": "mine"},
	"deco_gem": {"name": "보석 접시", "storage": "pub", "price": 17, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.7, 0.35, 0.8),
		"shape": [Vector2i(0, 0)], "bundle": 1, "grade": 2, "deco": 7, "region": "mine"},
	"deco_ice": {"name": "얼음 접시", "storage": "pub", "price": 16, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.7, 0.9, 1.0),
		"shape": [Vector2i(0, 0)], "bundle": 1, "grade": 1, "deco": 6, "region": "snow"},
	"deco_dragon": {"name": "용비늘 접시", "storage": "pub", "price": 40, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.85, 0.25, 0.15),
		"shape": [Vector2i(0, 0)], "bundle": 1, "grade": 2, "deco": 16, "region": "dragon"},
	"doll_slime": {"name": "슬라임 인형", "storage": "pub", "price": 30, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.45, 0.85, 0.5),
		"shape": [Vector2i(0, 0)], "bundle": 1, "grade": 2, "deco": 12, "region": "meadow"},
	"doll_wolf": {"name": "늑대 인형", "storage": "pub", "price": 40, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.6, 0.6, 0.65),
		"shape": [Vector2i(0, 0)], "bundle": 1, "grade": 2, "deco": 15, "region": "forest"},
	"doll_golem": {"name": "골렘 인형", "storage": "pub", "price": 50, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.6, 0.5, 0.4),
		"shape": [Vector2i(0, 0)], "bundle": 1, "grade": 2, "deco": 18, "region": "mine"},
	"doll_yeti": {"name": "설인 인형", "storage": "pub", "price": 60, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.9, 0.95, 1.0),
		"shape": [Vector2i(0, 0)], "bundle": 1, "grade": 2, "deco": 21, "region": "snow"},
	"doll_dragon": {"name": "아기 용 인형", "storage": "pub", "price": 90, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.9, 0.3, 0.2),
		"shape": [Vector2i(0, 0)], "bundle": 1, "grade": 2, "deco": 30, "region": "dragon"},
	"deco_vase": {"name": "들꽃 꽃병", "storage": "pub", "price": 10, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.8, 0.6, 0.85),
		"shape": [Vector2i(0, 0)], "bundle": 1, "grade": 1, "deco": 5, "region": "meadow"},
	"deco_lace": {"name": "거미줄 레이스", "storage": "pub", "price": 14, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.95, 0.95, 1),
		"shape": [Vector2i(0, 0)], "bundle": 1, "grade": 1, "deco": 7, "region": "forest"},
	"deco_bonecandle": {"name": "뼈 촛대", "storage": "pub", "price": 20, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.9, 0.88, 0.8),
		"shape": [Vector2i(0, 0)], "bundle": 1, "grade": 1, "deco": 9, "region": "mine"},
	"deco_frostflower": {"name": "서리꽃 장식", "storage": "pub", "price": 28, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.6, 0.85, 1),
		"shape": [Vector2i(0, 0)], "bundle": 1, "grade": 2, "deco": 12, "region": "snow"},
	"deco_censer": {"name": "유황 향로", "storage": "pub", "price": 50, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.95, 0.75, 0.25),
		"shape": [Vector2i(0, 0)], "bundle": 1, "grade": 2, "deco": 22, "region": "dragon"},
	# upgraded goods: a basic product + loot, made in the workshop once the recipe is learned (see UPGRADED)
	"salve": {"name": "약초 연고", "storage": "shelf", "price": 8, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.55, 0.95, 0.6),
		"shape": [Vector2i(0, 0), Vector2i(0, 1)], "bundle": 4},
	"sandwich": {"name": "고기 샌드위치", "storage": "shelf", "price": 18, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.9, 0.5, 0.35),
		"shape": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)], "bundle": 3},
	"scroll2": {"name": "고급 귀환 주문서", "storage": "shelf", "price": 24, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.85, 0.7, 1.0),
		"shape": [Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1)], "bundle": 2},
	"torch2": {"name": "오래 타는 횃불", "storage": "shelf", "price": 22, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.75, 0.55, 0.95),
		"shape": [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2)], "bundle": 3},
	"rope2": {"name": "가죽 밧줄", "storage": "shelf", "price": 14, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.55, 0.4, 0.3),
		"shape": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)], "bundle": 2},
	"antidote2": {"name": "만능 해독제", "storage": "shelf", "price": 18, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.3, 0.75, 0.75),
		"shape": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1)], "bundle": 2},
	"map2": {"name": "마력 지도", "storage": "shelf", "price": 36, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.6, 0.75, 1.0),
		"shape": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)], "bundle": 1},
	"tent2": {"name": "방한 텐트", "storage": "shelf", "price": 50, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.85, 0.85, 0.95),
		"shape": [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2)], "bundle": 1},
	# 섞은 상품 (12-14 사용자): a lower region's material + this region's, so the early hunts still matter once the
	# 매대 fills with later goods. Open with the region ("mix"), no recipe to learn.
	"herb_pouch": {"name": "약초 가죽 주머니", "storage": "shelf", "price": 24, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.6, 0.5, 0.3),
		"shape": [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)], "bundle": 3, "region": "forest", "mix": true},
	"jelly_jerky": {"name": "젤리 육포", "storage": "shelf", "price": 28, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.8, 0.4, 0.35),
		"shape": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)], "bundle": 3, "region": "forest", "mix": true},
	"jelly_polish": {"name": "젤리 광택제", "storage": "shelf", "price": 38, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.5, 0.85, 0.7),
		"shape": [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)], "bundle": 3, "region": "mine", "mix": true},
	"shroom_pie": {"name": "버섯 고기 파이", "storage": "shelf", "price": 46, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.8, 0.6, 0.4),
		"shape": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)], "bundle": 2, "region": "mine", "mix": true},
	"jelly_balm": {"name": "방한 젤리 연고", "storage": "shelf", "price": 38, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.6, 0.85, 1.0),
		"shape": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 1)], "bundle": 3, "region": "snow", "mix": true},
	"ice_necklace": {"name": "얼음 원석 목걸이", "storage": "shelf", "price": 115, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.7, 0.8, 1.0),
		"shape": [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 2)], "bundle": 2, "region": "snow", "mix": true},
	"scale_charm": {"name": "비늘 약초 부적", "storage": "shelf", "price": 112, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.85, 0.35, 0.25),
		"shape": [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 2)], "bundle": 1, "region": "dragon", "mix": true},
	"frost_scale": {"name": "서리 비늘 장식", "storage": "shelf", "price": 215, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.75, 0.6, 0.9),
		"shape": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 2)], "bundle": 1, "region": "dragon", "mix": true},
	# 더 늘린 섞은 상품 (12-15 사용자: 꾸준히 열 것), 지역마다 4개 + 새 재료
	"fur_mitten": {"name": "토끼털 장갑", "storage": "shelf", "price": 10, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.85, 0.75, 0.6),
		"shape": [Vector2i(0, 0), Vector2i(0, 1)], "bundle": 4, "region": "meadow", "mix": true},
	"jelly_candy": {"name": "젤리 사탕", "storage": "shelf", "price": 7, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.5, 0.9, 0.6),
		"shape": [Vector2i(0, 0), Vector2i(1, 0)], "bundle": 4, "region": "meadow", "mix": true},
	"herb_tea": {"name": "약초차", "storage": "shelf", "price": 9, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.5, 0.75, 0.35),
		"shape": [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)], "bundle": 4, "region": "meadow", "mix": true},
	# 생활용품 (12-21 사용자: 매대 용도 "생활용품"). 숫자 임시
	"herb_soap": {"name": "약초 비누", "storage": "shelf", "price": 8, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.5, 0.8, 0.4),
		"shape": [Vector2i(0, 0)], "bundle": 3, "region": "meadow", "mix": true},
	"fur_towel": {"name": "털 수건", "storage": "shelf", "price": 14, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.95, 0.92, 0.85),
		"shape": [Vector2i(0, 0), Vector2i(1, 0)], "bundle": 3, "region": "meadow", "mix": true},
	"bone_comb": {"name": "뼈 빗", "storage": "shelf", "price": 18, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.9, 0.88, 0.8),
		"shape": [Vector2i(0, 0), Vector2i(1, 0)], "bundle": 3, "region": "forest", "mix": true},
	"hand_mirror": {"name": "손거울", "storage": "shelf", "price": 24, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.75, 0.8, 0.85),
		"shape": [Vector2i(0, 0), Vector2i(0, 1)], "bundle": 3, "region": "mine", "mix": true},
	"mint_soap": {"name": "서리 박하 비누", "storage": "shelf", "price": 30, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.7, 0.9, 1.0),
		"shape": [Vector2i(0, 0)], "bundle": 3, "region": "snow", "mix": true},
	"ice_pack": {"name": "얼음 찜질팩", "storage": "shelf", "price": 40, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.4, 0.6, 0.95),
		"shape": [Vector2i(0, 0), Vector2i(1, 0)], "bundle": 3, "region": "snow", "mix": true},
	"bath_salt": {"name": "온천 소금", "storage": "shelf", "price": 60, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(1.0, 0.65, 0.55),
		"shape": [Vector2i(0, 0), Vector2i(0, 1)], "bundle": 3, "region": "dragon", "mix": true},
	"warm_stone": {"name": "따뜻한 돌 주머니", "storage": "shelf", "price": 70, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.9, 0.4, 0.2),
		"shape": [Vector2i(0, 0)], "bundle": 3, "region": "dragon", "mix": true},
	"fur_pillow": {"name": "토끼털 베개", "storage": "shelf", "price": 16, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.9, 0.85, 0.75),
		"shape": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)], "bundle": 3, "region": "meadow", "mix": true},
	"silk_net": {"name": "거미줄 그물", "storage": "shelf", "price": 22, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.85, 0.85, 0.9),
		"shape": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)], "bundle": 3, "region": "forest", "mix": true},
	"leather_flask": {"name": "가죽 물통", "storage": "shelf", "price": 15, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.55, 0.42, 0.3),
		"shape": [Vector2i(0, 0), Vector2i(0, 1)], "bundle": 3, "region": "forest", "mix": true},
	"smoked_meat": {"name": "훈제 고기", "storage": "shelf", "price": 20, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.65, 0.3, 0.25),
		"shape": [Vector2i(0, 0), Vector2i(1, 0)], "bundle": 3, "region": "forest", "mix": true},
	"silk_scarf": {"name": "거미줄 손수건", "storage": "shelf", "price": 18, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.95, 0.9, 0.95),
		"shape": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1)], "bundle": 3, "region": "forest", "mix": true},
	"bone_flute": {"name": "뼈 피리", "storage": "shelf", "price": 26, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.9, 0.88, 0.8),
		"shape": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)], "bundle": 3, "region": "mine", "mix": true},
	"dried_shroom": {"name": "말린 버섯", "storage": "shelf", "price": 22, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.65, 0.5, 0.75),
		"shape": [Vector2i(0, 0), Vector2i(0, 1)], "bundle": 3, "region": "mine", "mix": true},
	"gem_ring": {"name": "원석 반지", "storage": "shelf", "price": 70, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.75, 0.4, 0.85),
		"shape": [Vector2i(0, 0), Vector2i(1, 0)], "bundle": 2, "region": "mine", "mix": true},
	"iron_lantern": {"name": "철 랜턴", "storage": "shelf", "price": 30, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.55, 0.55, 0.6),
		"shape": [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2)], "bundle": 2, "region": "mine", "mix": true},
	"fur_earmuff": {"name": "털 귀마개", "storage": "shelf", "price": 24, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.9, 0.85, 0.8),
		"shape": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)], "bundle": 3, "region": "forest", "mix": true},
	"frost_lamp": {"name": "서리 등불", "storage": "shelf", "price": 58, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.6, 0.85, 1),
		"shape": [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)], "bundle": 2, "region": "snow", "mix": true},
	"ice_meat": {"name": "얼음 고기 절임", "storage": "shelf", "price": 56, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.75, 0.5, 0.55),
		"shape": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)], "bundle": 2, "region": "snow", "mix": true},
	"bone_sled": {"name": "뼈 썰매", "storage": "shelf", "price": 62, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.85, 0.85, 0.9),
		"shape": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(2, 1)], "bundle": 1, "region": "mine", "mix": true},
	"sulfur_match": {"name": "유황 성냥", "storage": "shelf", "price": 98, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.95, 0.8, 0.25),
		"shape": [Vector2i(0, 0), Vector2i(0, 1)], "bundle": 2, "region": "dragon", "mix": true},
	"tail_jerky": {"name": "용꼬리 육포", "storage": "shelf", "price": 95, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.85, 0.4, 0.25),
		"shape": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)], "bundle": 2, "region": "dragon", "mix": true},
	"dragon_bone": {"name": "용뼈 부적", "storage": "shelf", "price": 144, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.9, 0.6, 0.45),
		"shape": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 1)], "bundle": 1, "region": "dragon", "mix": true},
	"fire_ring": {"name": "화염 원석 반지", "storage": "shelf", "price": 200, "craft": true, "box_qty": 1, "box_cost": 0, "color": Color(0.95, 0.4, 0.2),
		"shape": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)], "bundle": 1, "region": "dragon", "mix": true},
}
# upgraded goods: base product units from the warehouse + loot materials; the recipe is learned for gold once its region is open (12-20 사용자: 레시피 조각 없앰)
# found in loot from its region (or any open region)
const UPGRADED := {
	"salve": {"base": {"herb": 2}, "mats": {"jelly": 1}, "region": "meadow"},
	"sandwich": {"base": {"bread": 1}, "mats": {"meat": 2}, "region": "forest"},
	"rope2": {"base": {"rope": 1}, "mats": {"pelt": 1}, "region": "forest"},
	"antidote2": {"base": {"antidote": 1}, "mats": {"wildherb": 3}, "region": "forest"},
	"scroll2": {"base": {"scroll": 1}, "mats": {"silk": 2}, "region": "mine"},
	"torch2": {"base": {"torch": 1}, "mats": {"mushroom": 1, "ore": 1}, "region": "mine"},
	"map2": {"base": {"map": 1}, "mats": {"pelt": 2}, "region": "mine"},
	"tent2": {"base": {"tent": 1}, "mats": {"pelt": 2}, "region": "mine"},
}
const RECIPE_GOLD_COST := {"meadow": 200, "forest": 500, "mine": 1200, "snow": 2500, "dragon": 4000} # UPGRADED 해금 골드 (지역별)
const SUBSTITUTE_BUY := 0.85  # a shopper after the basic item takes the upgraded one at this × the usual chance

# display grids (cols x rows) per storage kind, one row per shelf board in the image; items lie flat (1 row tall)
const SHELF_SPLIT := 3 # 매대 = 윗칸 3줄 + 아랫칸 3줄; a block can't cross the plank between (2026-12-15 사용자)
const GRID := {"shelf": Vector2i(6, 6), "fridge": Vector2i(4, 4), "freezer": Vector2i(4, 4), "forge": Vector2i(4, 4)} # 4×4 boards (게시·여관); the 매대·얼음·화염 are 6×6 with a plank (12-17 사용자)
const ROW_FLOORS := [14.0, 24.0, 34.0, 42.0] # y of each shelf board inside a 28x44 display image (2026-12-13 사용자: 낮게) (rows top to bottom)
const SHELF_FLOORS := [24.0, 42.0] # the 매대 picture has two boards only: upper rows on the first, lower on the bottom (12-15 사용자)


# The board a grid row stands on in the 1층 picture: the 6×6 매대 = upper/lower (SHELF_SPLIT), the 4×4 ones a board a row.
static func row_floor(g: Vector2i, y: int) -> float:
	return SHELF_FLOORS[0 if y < SHELF_SPLIT else 1] if g == GRID["shelf"] else ROW_FLOORS[y * 4 / g.y]
const DISCOUNTS := [0, 10, 20, 30] # % off, cycled per block
# 가격·매입가·팔릴 확률을 올리던 연구 (2026-12-14 사용자 삭제): 예전 세이브는 쓴 명예를 돌려줌 (cut_v). [base, mult]
const CUT_UPGRADES := {"appraiser": [200.0, 2.0], "signature": [1000.0, 1.0], "pub_snack": [250.0, 1.0], "craftsman": [600.0, 2.5], "sets": [300.0, 1.0]}
const CUT_STYLE_COSTS := [150, 600, 2000] # 진열대 디자인 단계별 명예
const CUT2_UPGRADES := {"ad": [30.0, 1.35], "board_appeal": [400.0, 2.5], "pub_tap": [200.0, 1.5]} # 수치만 올리던 것 (2026-12-14 사용자 삭제, cut2_v)
const CUT3_UPGRADES := {"pub_bard": [2500.0, 1.0]} # 음유시인 (2026-12-14 사용자: 필요없어, cut3_v)
const CUT4_UPGRADES := {"cleaner": [150.0, 2.0], "candle": [1200.0, 1.0], "toilet": [1500.0, 1.0]} # 청결 (2026-12-14 사용자: 의미없어, cut4_v)
const CUT5_UPGRADES := {"auto_supply": [1500.0, 1.0]} # 자동 보급 (2026-12-16 사용자: 물약에서 자동 제거, cut5_v)
const CUT6_UPGRADES := {"forge": [1500.0, 2.5], "auto_fit": [1500.0, 1.0]} # 강화·자동 맞춤 (2026-12-20 사용자: 효과 없는 연구 빼기, cut6_v)
const STORAGE_NAMES := {"pub": "호프", "shelf": "선반", "fridge": "연금실", "freezer": "얼음 상자", "forge": "대장간", "cold": "얼음 매대", "hot": "화염 매대"}
const STORAGE_COLORS := {"shelf": Color(0.62, 0.45, 0.3), "fridge": Color(0.55, 0.45, 0.8), "freezer": Color(0.8, 0.92, 1.0),
	"forge": Color(0.42, 0.34, 0.3), "cold": Color(0.6, 0.85, 1.0), "hot": Color(0.95, 0.45, 0.25)}

# loot adventurers sell to the guild; price = base buying price
const MATERIALS := {
	"wildherb": {"name": "야생 약초", "price": 2, "color": Color(0.35, 0.65, 0.25)},
	"pelt": {"name": "늑대 가죽", "price": 6, "color": Color(0.5, 0.4, 0.35)},
	"ore": {"name": "철광석", "price": 7, "color": Color(0.45, 0.45, 0.5)},
	"gem": {"name": "원석", "price": 30, "color": Color(0.7, 0.3, 0.8)},
	"ice": {"name": "얼음 정수", "price": 8, "color": Color(0.7, 0.9, 1.0)},
	"scale": {"name": "용 비늘", "price": 40, "color": Color(0.8, 0.2, 0.15)},
	"jelly": {"name": "슬라임 젤리", "price": 2, "color": Color(0.45, 0.85, 0.6)},
	"meat": {"name": "고기", "price": 5, "color": Color(0.75, 0.3, 0.3)},
	"mushroom": {"name": "동굴 버섯", "price": 6, "color": Color(0.7, 0.55, 0.85)},
	"tail": {"name": "용 꼬리고기", "price": 30, "color": Color(0.85, 0.4, 0.2)},
	# 새 몬스터 재료 (2026-12-15 사용자: 야생 약초 한 가지에 몰린 레시피를 나눔)
	"fur": {"name": "토끼 털", "price": 3, "color": Color(0.85, 0.75, 0.6)},
	"silk": {"name": "거미줄", "price": 5, "color": Color(0.9, 0.9, 0.95)},
	"bone": {"name": "뼈", "price": 7, "color": Color(0.9, 0.88, 0.8)},
	"frost_crystal": {"name": "서리 결정", "price": 12, "color": Color(0.55, 0.8, 1.0)},
	"sulfur": {"name": "유황", "price": 25, "color": Color(0.95, 0.85, 0.2)},
	# seasonal monsters' own materials
	"petal": {"name": "꽃잎", "price": 3, "color": Color(1.0, 0.6, 0.75)},
	# 가구 재료: only a 교역 brings them, and 여관 가구 is made of nothing else (2026-12-20 사용자 "이쪽에서만 주도록")
	"firefly_dust": {"name": "반딧불 가루", "price": 5, "color": Color(0.8, 1.0, 0.4)},
	"autumn_shroom": {"name": "가을 버섯", "price": 8, "color": Color(0.85, 0.5, 0.2)},
	"snowflake": {"name": "눈 결정", "price": 10, "color": Color(0.85, 0.95, 1.0)},
}
# pub dishes: cooked from monster materials when a guest orders; learned and levelled with the main material
const DISHES := {
	"pudding": {"name": "젤리 푸딩", "needs": {"jelly": 2, "milk": 1, "bread": 1}, "price": 10, "region": "meadow", "dessert": true},
	"stew": {"name": "늑대고기 스튜", "needs": {"meat": 2, "wildherb": 1, "herb": 1, "bread": 1}, "price": 18, "region": "forest"},
	"saute": {"name": "버섯 볶음", "needs": {"mushroom": 2, "meat": 1, "herb": 1}, "price": 16, "region": "mine"},
	"shaved": {"name": "설원 빙수", "needs": {"ice": 1, "jelly": 1, "milk": 1, "herb": 1}, "price": 20, "region": "snow", "dessert": true},
	"steak": {"name": "용꼬리 스테이크", "needs": {"tail": 1, "herb": 1, "honey": 1, "bread": 1, "torch": 1}, "price": 50, "region": "dragon"},
	# premium drinks ("drink"): same as dishes, but poured at the bar
	"beer": {"name": "맥주", "needs": {"barley": 1, "water": 1}, "price": 4, "region": "meadow", "drink": true},
	"mead": {"name": "벌꿀주", "needs": {"jelly": 1, "honey": 1}, "price": 14, "region": "meadow", "drink": true},
	"icewine": {"name": "얼음 와인", "needs": {"ice": 1, "grape": 1}, "price": 26, "region": "snow", "drink": true},
	"firebrew": {"name": "용의 불술", "needs": {"scale": 1, "hops": 1}, "price": 60, "region": "dragon", "drink": true},
	# seasonal: on the menu from the start (no recipe), ordered only in their season
	"flowertea": {"name": "꽃차", "needs": {"petal": 1, "water": 1}, "price": 12, "region": "meadow", "drink": true, "season": 0},
	"firefly_ade": {"name": "반딧불 에이드", "needs": {"firefly_dust": 1, "water": 1}, "price": 14, "region": "forest", "drink": true, "season": 1},
	"hotpot": {"name": "버섯 전골", "needs": {"autumn_shroom": 2, "meat": 1, "herb": 1}, "price": 30, "region": "mine", "season": 2},
	"cocoa": {"name": "코코아", "needs": {"snowflake": 1, "milk": 1}, "price": 22, "region": "snow", "drink": true, "season": 3},
	# 밑반찬 ("side", 12-15 사용자): small cheap dishes, the same workings as dishes, on the 메뉴판's 반찬 row
	"jelly_snack": {"name": "젤리 과자", "needs": {"jelly": 1, "honey": 1}, "price": 5, "region": "meadow", "dessert": true},
	"herb_salad": {"name": "약초 무침", "needs": {"wildherb": 1, "herb": 1}, "price": 6, "region": "forest", "side": true},
	"shroom_grill": {"name": "버섯 구이", "needs": {"mushroom": 1, "herb": 1}, "price": 7, "region": "mine", "side": true},
	"cheese": {"name": "서리 치즈", "needs": {"ice": 1, "milk": 1}, "price": 9, "region": "snow", "side": true},
}
const MEMBER_CAP := [3, 5, 8, 12, 16, 16] # guild members allowed per guild rank; extra applicants wait
# a member's circumstances: 사정 기능은 없앰 (2026-12-12 사용자) — kept only as data, no effect, not shown
const MERC_TRAITS := {
	"debt": {"name": "빚이 있음", "desc": "성공하면 경험 +1"},
	"timid": {"name": "겁이 많음", "desc": "성공률 50% 미만은 거절"},
	"loyal": {"name": "길드에 은혜", "desc": "휴식 절반"},
	"brag": {"name": "허세", "desc": "공격 +20% · 성공률 -10%"},
	"shopper": {"name": "쇼핑광", "desc": "가게에서 물건을 2개 더 삼"},
}
const GUILD_RANKS := ["F", "E", "D", "C", "B", "A"] # guild rank name per reputation level; reaching the last one (A) clears the game
# furniture and facilities that need a guild rank (reputation level) before they can be bought; the rest are open from F
const UPGRADE_REP := {"pub": 1, "workshop": 1, "inn": 2, "trade": 2}
# key -> [시설, [단계마다 필요한 길드 등급 0 F · 1 E · 2 D · 3 C · 4 B]] (12-15: 시설 등급 없앰, 연구는 [길드] 한 묶음)
const UPGRADE_FAC := {
	"supplier": ["shop", [0, 1, 1, 2]], "shelves": ["shop", [1, 3]],
	"pub": ["pub", [0]], "set_slots": ["pub", [2, 3, 4]],
	"inn": ["inn", [0]],
}
# 공간 보상(RANK_GIFTS)도 그 시설 등급으로 (2026-12-14 사용자; 2026-12-15: 게시판 확장 제거)
const GIFT_FAC := {"inn_rooms": "inn"} # 대장간 확장(마네킹 +1) not shown: no 마네킹 any more (12-18)
const DAY_GOALS := [80, 400, 900, 1400, 2000, 2000] # a good day's takings at each guild rank
const AUDIT_EVERY := 3 # days between the guild inspector's visits
# what the inspector wants to see since the last promotion
# indexed by the level being reached: [2] = E->D, [3] = D->C, [4] = C->B (F->E is the first-day gift)
# [5] = B->A, the game's goal: "dragon" is the region grade (index in GRADES) the last region must have reached (S)
# counts keep it climbing day by day, 매출액 (gold in) makes the big steps
# Next rank: the best day's takings and a region's grade (GRADES index: 2 = B, 4 = S). 시설 등급 없앰 (2026-12-15 사용자).
# sold = 매대 판매 수, pub = 호프 판매 수 since the last rank (12-17 사용자: 한 번에 채우는 조건만 있어서). 봇 12-17: 지역 B쯤에 차게
const AUDIT_NEED := [{}, {}, {"gold": 600, "meadow": 2, "sold": 200, "pub": 10},
	{"gold": 1500, "forest": 2, "sold": 600, "pub": 35}, {"gold": 3000, "mine": 2, "sold": 800, "pub": 50},
	{"gold": 4500, "dragon": 4, "sold": 1500, "pub": 100}]
const REP_NEED := [0, 10, 35, 70, 115, 170] # guild reputation points (sum of daily stars) for Lv0..4; each level opens a supplier tier
# 1차 → 2차 → 3차 (12-20 사용자 "3차까지 잇기"): a good here takes ONE of the good named, plus its own RECIPES row. Shelf goods not here are 1차.
const STEP := {
	"jelly_jerky": "jelly_candy", "herb_pouch": "herb_tea", "fur_earmuff": "fur_mitten", "jelly_polish": "salve", "shroom_pie": "sandwich",
	"bone_sled": "rope2", "jelly_balm": "salve", "ice_necklace": "gem_ring", "frost_lamp": "iron_lantern", "ice_meat": "smoked_meat",
	"icecandy": "jelly_candy", "ice_jelly": "herb_tea", "coldflask": "leather_flask", "frost_shroom": "dried_shroom", "ice_arrows": "bone_flute",
	"frost_fan": "silk_scarf", "ice_statue": "map2", "frost": "scroll2", "bouquet": "silk_scarf", "lantern": "iron_lantern",
	"shroom_basket": "dried_shroom", "cloak": "tent2", "tail_jerky": "jelly_jerky", "scale_charm": "herb_pouch", "sulfur_match": "jelly_polish",
	"sulfur_candle": "jelly_balm", "skewer": "ice_meat", "tail_bbq": "ice_meat", "lavabread": "shroom_pie", "fire_pot": "coldflask",
	"scale_brazier": "frost_lamp", "fire_ring": "ice_necklace", "frost_scale": "ice_necklace", "lava_shroom": "frost_shroom", "dragon_bone": "ice_arrows",
	"emberstone": "frost",
}
const KEEP := 20 # 12-21 사용자: 20개까지; of each good a higher one needs, kept in the warehouse ("10개까지는 미리 보관"); only what is over is sold
const RECIPES := {
	"potion": {"wildherb": 2},
	"potion2": {"mushroom": 2, "jelly": 1},
	"potion3": {"frost_crystal": 2, "scale": 1},
	"stamina": {"meat": 1, "jelly": 1},
	"stamina2": {"meat": 2, "ice": 1},
	"stamina3": {"meat": 2, "tail": 1},
	"elixir_meadow": {"jelly": 2},
	"elixir_forest": {"silk": 2},
	"elixir_mine": {"mushroom": 2},
	"elixir_snow": {"ice": 2},
	"elixir_dragon": {"sulfur": 1, "scale": 1},
	"frost": {"frost_crystal": 1},
	"icecandy": {"ice": 1},
	"coldflask": {"ice": 2},
	"bouquet": {"petal": 2},
	"lantern": {"firefly_dust": 2},
	"cloak": {"snowflake": 2},
	"shroom_basket": {"autumn_shroom": 2},
	"skewer": {"tail": 1},
	"emberstone": {"sulfur": 1},
	"lavabread": {"tail": 1},
	"ice_jelly": {"ice": 1, "jelly": 1},
	"frost_shroom": {"ice": 1},
	"ice_arrows": {"frost_crystal": 1},
	"frost_fan": {"frost_crystal": 2},
	"ice_statue": {"frost_crystal": 2},
	"sulfur_candle": {"sulfur": 1},
	"lava_shroom": {"sulfur": 1},
	"fire_pot": {"sulfur": 1},
	"scale_brazier": {"scale": 1},
	"tail_bbq": {"tail": 2},
	"herb_pouch": {"pelt": 1}, # 초원 + 숲
	"jelly_jerky": {"meat": 2}, # 초원 + 숲
	"jelly_polish": {"ore": 2}, # 초원 + 광산
	"shroom_pie": {"mushroom": 2}, # 숲 + 광산
	"jelly_balm": {"frost_crystal": 1}, # 초원 + 설산
	"ice_necklace": {"ice": 2}, # 광산 + 설산
	"scale_charm": {"scale": 1}, # 초원 + 용
	"frost_scale": {"scale": 1}, # 설산 + 용
	"deco_leaf": {"wildherb": 2},
	"deco_fur": {"pelt": 1},
	"deco_iron": {"ore": 2},
	"deco_gem": {"ore": 1, "bone": 1},
	"deco_ice": {"ice": 2},
	"deco_dragon": {"scale": 1},
	"doll_slime": {"jelly": 3, "fur": 1},
	"doll_wolf": {"pelt": 4, "meat": 1},
	"doll_golem": {"ore": 3, "bone": 2},
	"doll_yeti": {"ice": 3, "pelt": 2},
	"doll_dragon": {"scale": 1, "tail": 1},
	"fur_mitten": {"fur": 2},
	"jelly_candy": {"wildherb": 1, "jelly": 1},
	"herb_tea": {"wildherb": 3},
	"fur_pillow": {"fur": 2, "wildherb": 2},
	"herb_soap": {"wildherb": 2, "jelly": 1},
	"fur_towel": {"fur": 3},
	"bone_comb": {"bone": 2},
	"hand_mirror": {"ore": 2, "silk": 1},
	"mint_soap": {"ice": 1, "wildherb": 2},
	"ice_pack": {"ice": 2, "pelt": 1},
	"bath_salt": {"sulfur": 1, "ore": 1},
	"warm_stone": {"sulfur": 1, "pelt": 1},
	"silk_net": {"silk": 2, "fur": 1},
	"leather_flask": {"pelt": 1, "wildherb": 1},
	"smoked_meat": {"meat": 2, "wildherb": 1},
	"silk_scarf": {"silk": 2},
	"bone_flute": {"bone": 1, "ore": 1},
	"dried_shroom": {"mushroom": 2},
	"gem_ring": {"gem": 1, "ore": 1},
	"iron_lantern": {"ore": 2, "jelly": 1},
	"fur_earmuff": {"pelt": 1},
	"frost_lamp": {"frost_crystal": 1},
	"ice_meat": {"ice": 2},
	"bone_sled": {"bone": 3},
	"sulfur_match": {"sulfur": 1},
	"tail_jerky": {"tail": 1},
	"dragon_bone": {"scale": 1},
	"fire_ring": {"sulfur": 1},
	"deco_vase": {"wildherb": 2, "fur": 1},
	"deco_lace": {"silk": 2},
	"deco_bonecandle": {"bone": 2, "ore": 1},
	"deco_frostflower": {"frost_crystal": 2},
	"deco_censer": {"sulfur": 1, "ore": 2},
}
# potions are job supplies: chosen when posting, sold the moment a member takes the job
# the lab: each research takes monster materials and some time, then makes members and jobs stronger for good (3 levels each)
# cost = mats x (level + 1); time = RESEARCH_TIME x (level + 1); "req" must be at least level 1 first; "pos" is its place in the tree
const RESEARCH_TIME := 240.0
const RESEARCH_MAX := 3
const RESEARCH := {
	# recruiting: the hiring board
	# recipe research: one level each, teaches a pub dish; opens at a guild rank, not after another recipe (2026-12-13 사용자)
	"r_beer": {"name": "레시피: 맥주", "desc": "호프 메뉴에 맥주", "mats": {}, "req": "", "pos": Vector2(1, 0), "max": 1, "rank": 0, "dish": "beer"}, # 호프를 열고 직접 배움 (2026-12-13 사용자)
	"r_pudding": {"name": "레시피: 젤리 푸딩", "desc": "호프 메뉴에 젤리 푸딩", "mats": {"jelly": 4}, "req": "", "pos": Vector2(2, 0), "max": 1, "rank": 0, "dish": "pudding"},
	"r_mead": {"name": "레시피: 벌꿀주", "desc": "호프 메뉴에 벌꿀주", "mats": {"jelly": 4}, "req": "", "pos": Vector2(3, 0), "max": 1, "rank": 0, "dish": "mead"},
	"r_stew": {"name": "레시피: 늑대고기 스튜", "desc": "호프 메뉴에 늑대고기 스튜", "mats": {"meat": 4, "wildherb": 2}, "req": "", "pos": Vector2(2, 1), "max": 1, "rank": 1, "dish": "stew"},
	"r_saute": {"name": "레시피: 버섯 볶음", "desc": "호프 메뉴에 버섯 볶음", "mats": {"mushroom": 4, "meat": 2}, "req": "", "pos": Vector2(2, 2), "max": 1, "rank": 2, "dish": "saute"},
	"r_icewine": {"name": "레시피: 얼음 와인", "desc": "호프 메뉴에 얼음 와인", "mats": {"ice": 5}, "req": "", "pos": Vector2(3, 1), "max": 1, "rank": 2, "dish": "icewine"},
	"r_shaved": {"name": "레시피: 설원 빙수", "desc": "호프 메뉴에 설원 빙수", "mats": {"ice": 4, "jelly": 2}, "req": "", "pos": Vector2(2, 3), "max": 1, "rank": 3, "dish": "shaved"},
	"r_firebrew": {"name": "레시피: 용의 불술", "desc": "호프 메뉴에 용의 불술", "mats": {"scale": 2, "ice": 2}, "req": "", "pos": Vector2(3, 2), "max": 1, "rank": 3, "dish": "firebrew"},
	"r_steak": {"name": "레시피: 용꼬리 스테이크", "desc": "호프 메뉴에 용꼬리 스테이크", "mats": {"tail": 2, "sulfur": 2}, "req": "", "pos": Vector2(2, 4), "max": 1, "rank": 3, "dish": "steak"},
	"r_jelly_snack": {"name": "레시피: 젤리 과자", "desc": "디저트에 젤리 과자", "mats": {"jelly": 3}, "req": "", "pos": Vector2(4, 0), "max": 1, "rank": 0, "dish": "jelly_snack"},
	"r_herb_salad": {"name": "레시피: 약초 무침", "desc": "샐러드에 약초 무침", "mats": {"wildherb": 3}, "req": "", "pos": Vector2(4, 1), "max": 1, "rank": 1, "dish": "herb_salad"},
	"r_shroom_grill": {"name": "레시피: 버섯 구이", "desc": "샐러드에 버섯 구이", "mats": {"mushroom": 3}, "req": "", "pos": Vector2(4, 2), "max": 1, "rank": 2, "dish": "shroom_grill"},
	"r_cheese": {"name": "레시피: 서리 치즈", "desc": "샐러드에 서리 치즈", "mats": {"ice": 3}, "req": "", "pos": Vector2(4, 3), "max": 1, "rank": 3, "dish": "cheese"},
}


static func research_max(k: String) -> int:
	return int(RESEARCH[k].get("max", RESEARCH_MAX))
static var research_lv := {} # research key -> level (static so the static odds functions can read it)


static func rlv(k: String) -> int:
	return int(research_lv.get(k, 0))


# What goes along on a job, one of each kind: a 체력 물약 (생존률), a 스테미너 물약 (걸리는 시간), the region's 엘릭서 (클리어률: answers its hazard).
const SUPPLY_BONUS := {"potion": 0.0, "potion2": 0.0, "potion3": 0.0, "elixir_meadow": 0.0, "elixir_forest": 0.0, "elixir_mine": 0.0, "elixir_snow": 0.0, "elixir_dragon": 0.0} # the red slot: 체력 물약 tiers, then the region 엘릭서 (2026-12-12)
const POTION_TIERS := ["potion", "potion2", "potion3"] # the only ones that fall back to a lower tier when short
const STAMINA_TIERS := ["stamina", "stamina2", "stamina3"]
const STAMINA := {"stamina": 0.2, "stamina2": 0.35, "stamina3": 0.5} # share of the job's time saved
const REGION_SURVIVE := {"meadow": 0.6, "forest": 0.35, "mine": 0.3, "snow": 0.25, "dragon": 0.2} # 생존률 with no potion, no 체력: farther regions kill more (2026-12-12 사용자: low, so deaths and gear matter)
const HP_SURVIVE := 0.4 # 체력 (gear included) adds up to this much: HP_MAX → +40%p
const POTION_SURVIVE := {"potion": 0.1, "potion2": 0.15, "potion3": 0.2, "elixir_meadow": 0.1, "elixir_forest": 0.1, "elixir_mine": 0.1, "elixir_snow": 0.1, "elixir_dragon": 0.1} # added to it (약제학: ×1.3 a level), up to 95%
const REGION_FAR := {"meadow": 1.0, "forest": 1.1, "mine": 1.2, "snow": 1.35, "dragon": 1.5}    # × the job's time: farther regions take longer
# Each region's own danger and the kit that answers it (one unit per run, from the warehouse, then the shelf).
const HAZARD := {"meadow": "elixir_meadow", "forest": "elixir_forest", "mine": "elixir_mine", "snow": "elixir_snow", "dragon": "elixir_dragon"}
const HAZARD_NAMES := {"meadow": "독", "forest": "출혈", "mine": "어둠", "snow": "냉기", "dragon": "화염"}
# 위험은 몬스터마다 하나 (2026-12-16 사용자): its region's own, but for these. The keys are HAZARD's.
const MON_HAZARD := {"spider": "meadow", "skeleton": "forest", "cave_spider": "meadow",
	"ice_spirit": "mine", "mammoth": "forest", "imp": "mine", "firefly": "mine", "giant_shroom": "meadow"}
const GUARD_MAX := 3 # 대비 칸: one each for 무기 · 투구 · 갑옷
const GUARD_LOSS := {"meadow": 0.06, "forest": 0.12, "mine": 0.14, "snow": 0.16, "dragon": 0.18} # 생존률 lost per empty 대비 칸, by the hunt's region
# 특징은 몬스터마다 하나 (2026-12-16 사용자): the 보석 that answers it. 떼 → 공격속도, 재빠름 → 명중률, 단단함 → 치명타.
const TRAIT_NAMES := {"swarm": "떼", "swift": "재빠름", "tough": "단단함"}
const TRAIT_GEM := {"swarm": "spd", "swift": "hit", "tough": "crit"}
const MON_TRAIT := {
	"slime": "swarm", "horn_rabbit": "swift", "giant_bee": "swift", "slime_king": "tough",
	"wolf": "swarm", "spider": "swift", "wolf_alpha": "swift", "goblin_chief": "tough",
	"kobold": "swarm", "skeleton": "tough", "cave_spider": "swift", "mine_wyrm": "tough",
	"icewolf": "swarm", "ice_spirit": "swift", "mammoth": "tough", "frost_giant": "tough",
	"imp": "swift", "lava_slime": "swarm", "drake": "tough", "dragon": "tough",
	"flower_sprite": "swift", "firefly": "swift", "giant_shroom": "tough", "snow_golem": "tough",
}
const TRAIT_NEED := {"meadow": 10, "forest": 20, "mine": 30, "snow": 45, "dragon": 60} # what a party member's three 보석 have to add up to
const TRAIT_LOSS := {"meadow": 0.06, "forest": 0.14, "mine": 0.18, "snow": 0.22, "dragon": 0.26} # 생존률 lost with none of it
# A serious injury (critical) kills this often, by the potion sent along; 약제학 research makes potions save more.
# bounty jobs: reward = power x count x REWARD_PER_POWER is the job's worth. A trip costs no gold
# (2026-12-16 사용자: 현상금 없앰, 제작에 골드가 들어서).
# 교역 (2026-12-12 사용자, 2026-12-21 다시): each region's trading partners come by for goods made from hunts and pay gold
# for them, more than the 매대 does (12-21 사용자 "교역은 일단 골드 정도만"; 상점에 없는 가구 later). No member goes ("파티원이 필요없겠다"), no 출동비, never fails. Two a region
# (12-21 사용자): one once it is open, the "s" one once it is S급. Several goods for several materials, so it reads as a deal and not 1:1.
const TRADES := {
	"tr_meadow_bed": {"name": "초원 마을", "region": "meadow", "give": {"jelly_candy": 4, "herb_tea": 2}},
	"tr_meadow_s": {"name": "초원 꽃집", "region": "meadow", "s": true, "give": {"fur_mitten": 3, "fur_pillow": 2}},
	"tr_forest_table": {"name": "숲 목공소", "region": "forest", "give": {"smoked_meat": 3, "silk_scarf": 2}},
	"tr_forest_s": {"name": "숲 사냥꾼 야영지", "region": "forest", "s": true, "give": {"leather_flask": 3, "silk_net": 2}},
	"tr_mine_bed": {"name": "광부 마을", "region": "mine", "give": {"iron_lantern": 3, "dried_shroom": 2}},
	"tr_mine_s": {"name": "광산 가구점", "region": "mine", "s": true, "give": {"bone_flute": 3, "gem_ring": 1}},
	"tr_snow_bed": {"name": "설원 털가죽 상인", "region": "snow", "give": {"ice_meat": 3, "frost_lamp": 2}},
	"tr_snow_s": {"name": "설원 수정 공방", "region": "snow", "s": true, "give": {"frost_shroom": 3, "ice_arrows": 2}},
	"tr_dragon_bed": {"name": "용의 둥지 순례자", "region": "dragon", "give": {"tail_jerky": 2, "scale_charm": 1}},
	"tr_dragon_s": {"name": "화산 공방", "region": "dragon", "s": true, "give": {"dragon_bone": 2, "lava_shroom": 1}},
}


# 등급 테두리 of the 의뢰 tab (RARITY_COLORS index, 12-21 사용자 "토벌이랑 교역이랑 등급 테두리 넣어"):
# 0 일반 몬스터 · 1 중간, 첫 교역 · 2 보스, S급 교역.
static func job_rarity(key: String) -> int:
	if TRADES.has(key):
		return 2 if TRADES[key].get("s", false) else 1
	return 2 if MONSTERS[key].get("deep", false) else 1 if MONSTERS[key].get("mid", false) else 0


# 0 지역 기본 · 1 몬스터 고유 · 2 원석.
static func mat_rarity(m: String) -> int:
	return 0 if m in BASE_MATS else 2 if m == "gem" else 1


static func is_trade(j: Dictionary) -> bool:
	return TRADES.has(j.get("monster", ""))


# A poster's subject: a monster, or a trading partner (both carry name and region).
static func mdef(key: String) -> Dictionary:
	return TRADES[key] if TRADES.has(key) else MONSTERS[key]


static func trade_worth(key: String) -> int: # what the goods sent are worth
	var n := 0
	for k in TRADES[key]["give"]:
		n += int(PRODUCTS[k]["price"]) * int(TRADES[key]["give"][k])
	return n


func trade_ready(j: Dictionary, held := 0) -> bool: # every good the trade sends can be had at once (held = gold kept for something else)
	var g: Dictionary = TRADES[j["monster"]]["give"]
	return g.keys().all(func(k): return have_unit(k) >= int(g[k])) and _can_pay(g, held)


const TRADE_GAIN := 1.5 # 교역 pays this much over the goods' 매대 price (임시)


static func trade_gold(key: String) -> int: # what a 교역 pays when it comes home
	var g := 0.0
	for k in TRADES[key]["give"]:
		g += float(PRODUCTS[k]["price"]) * int(TRADES[key]["give"][k])
	return int(round(g * TRADE_GAIN))


# "loot" = the region's base material first, then the monster's own; 중간 brings both of its region. 보스: one of its own and a 원석, the box is what it is hunted for (12-21 사용자 "5개 말고 3개로").
# How many is the material's, not the monster's (mat_haul): the same wherever it drops. What you want to make
# picks the hunt. Seasonal monsters bring only their own.
const MONSTERS := {
	# 지역마다 일반 2 · 중간 1 ("mid": 지역 C급부터) · 보스 1 ("deep": 지역 C급부터, 12-20) (2026-12-16 사용자: 3·2·1에서 줄임)
	"slime": {"name": "슬라임", "region": "meadow", "power": 1, "count": [20, 60], "loot": {"wildherb": 1, "jelly": 1}},
	"horn_rabbit": {"name": "뿔토끼", "region": "meadow", "power": 1, "count": [20, 60], "loot": {"wildherb": 1, "fur": 1}}, # 무기의 철 (들쥐가 빠진 뒤, 12-16)
	"giant_bee": {"name": "거대 벌", "region": "meadow", "power": 8, "count": [5, 15], "mid": true, "loot": {"wildherb": 1, "jelly": 1, "fur": 1}},
	"slime_king": {"name": "킹 슬라임", "region": "meadow", "power": 15, "count": [1, 3], "deep": true, "loot": {"jelly": 1, "gem": 1}},
	"wolf": {"name": "늑대", "region": "forest", "power": 2, "count": [30, 100], "loot": {"meat": 1, "pelt": 1}},
	"spider": {"name": "독거미", "region": "forest", "power": 3, "count": [10, 50], "loot": {"meat": 1, "silk": 1}},
	"wolf_alpha": {"name": "늑대 우두머리", "region": "forest", "power": 25, "count": [1, 3], "mid": true, "loot": {"meat": 1, "pelt": 1, "silk": 1}},
	"goblin_chief": {"name": "고블린 족장", "region": "forest", "power": 30, "count": [1, 2], "deep": true, "loot": {"pelt": 1, "gem": 1}},
	"kobold": {"name": "코볼트", "region": "mine", "power": 4, "count": [10, 40], "loot": {"ore": 1, "mushroom": 1}},
	"skeleton": {"name": "해골 광부", "region": "mine", "power": 5, "count": [10, 30], "loot": {"ore": 1, "bone": 1}},
	"cave_spider": {"name": "동굴 거미", "region": "mine", "power": 15, "count": [2, 8], "mid": true, "loot": {"ore": 1, "mushroom": 1, "bone": 1}},
	"mine_wyrm": {"name": "광산 웜", "region": "mine", "power": 40, "count": [1, 2], "deep": true, "loot": {"ore": 1, "bone": 1, "gem": 1}},
	"icewolf": {"name": "얼음 늑대", "region": "snow", "power": 6, "count": [10, 30], "loot": {"ice": 1, "pelt": 1}},
	"ice_spirit": {"name": "얼음 정령", "region": "snow", "power": 7, "count": [10, 30], "loot": {"ice": 1, "frost_crystal": 1}},
	"mammoth": {"name": "매머드", "region": "snow", "power": 30, "count": [1, 4], "mid": true, "loot": {"ice": 1, "pelt": 1, "frost_crystal": 1}},
	"frost_giant": {"name": "서리 거인", "region": "snow", "power": 80, "count": [1, 2], "deep": true, "loot": {"ice": 1, "frost_crystal": 1, "gem": 1}},
	"imp": {"name": "화염 임프", "region": "dragon", "power": 35, "count": [5, 15], "loot": {"sulfur": 1, "tail": 1}},
	"lava_slime": {"name": "용암 슬라임", "region": "dragon", "power": 25, "count": [5, 20], "loot": {"sulfur": 1, "scale": 1}},
	"drake": {"name": "드레이크", "region": "dragon", "power": 100, "count": [1, 4], "mid": true, "loot": {"sulfur": 1, "tail": 1, "scale": 1}},
	"dragon": {"name": "레드 드래곤", "region": "dragon", "power": 400, "count": [1, 1], "deep": true, "loot": {"sulfur": 1, "tail": 1, "scale": 1, "gem": 1}},
	# seasonal: posted any time, but members go out only in their season; each brings back its own material ("loot")
	"flower_sprite": {"name": "꽃 정령", "region": "meadow", "power": 2, "count": [10, 30], "season": 0, "loot": {"petal": 1}},
	"firefly": {"name": "반딧불 정령", "region": "forest", "power": 3, "count": [10, 30], "season": 1, "loot": {"firefly_dust": 1}},
	"giant_shroom": {"name": "거대 버섯", "region": "mine", "power": 10, "count": [2, 6], "season": 2, "loot": {"autumn_shroom": 1}},
	"snow_golem": {"name": "눈 골렘", "region": "snow", "power": 18, "count": [2, 6], "season": 3, "loot": {"snowflake": 1}},
}
# conquest: finished bounties fill a region's progress; 100% = next grade (D C B A S)
const GRADES := ["D", "C", "B", "A", "S"]
# a region opens once every region it needs is at its "need" grade (index in GRADES) and the unlock price is paid
const DEEP_GRADE := 1   # C opens the region's deep area: its boss, the only source of 장비 상자 (12-20 사용자 "C급부터"; was A)
const MID_GRADE := 1    # C opens a region's 중간 몬스터 ("mid")


# The region grade a monster's bounties need: 보스 B, 중간 C, 일반 none.
static func mon_grade(m: String) -> int:
	return DEEP_GRADE if MONSTERS[m].get("deep", false) else MID_GRADE if MONSTERS[m].get("mid", false) else 0


func mon_seen(m: String) -> bool: # its bounties can come (the region itself aside)
	var r: String = MONSTERS[m]["region"]
	return (r in deep_regions) if MONSTERS[m].get("deep", false) else region_grade(r) >= mon_grade(m) and mon_wait(m) == 0


# Days until a 일반 몬스터's bounties come (12-15 사용자): a region's two come one a day from the day it opened, not
# all at once. 0 = now; a region opened before region_day was kept (old saves) has them all.
func mon_wait(m: String) -> int:
	var r: String = MONSTERS[m]["region"]
	if mon_grade(m) > 0 or MONSTERS[m].has("season") or not region_day.has(r):
		return 0
	var order := MONSTERS.keys().filter(func(x): return MONSTERS[x]["region"] == r and mon_grade(x) == 0 and not MONSTERS[x].has("season")).find(m)
	return maxi(0, int(region_day[r]) + order - day_of(game_time))
const DEEP_NAMES := {"meadow": "초원 지하 동굴", "forest": "숲 깊은 곳", "mine": "광산 최하층", "snow": "설산 정상",
	"dragon": "고룡의 둥지"}
# random day-long events, rolled when a day starts
# Seasons and weather (2026-12-11): a season lasts SEASON_DAYS days; each day rolls one weather from its season,
# and maybe one event that fits (no buttons, no timers: it simply runs that day, and its effects are mild).
const SEASON_DAYS := 14
const SEASON_NAMES := ["봄", "여름", "가을", "겨울"]
const SEASON_KEYS := ["spring", "summer", "autumn", "winter"] # art/building/<backdrop|grass|tree>_<key>.png

# This season's painting of an outdoor piece (backdrop, grass, tree), else the plain one.
func season_art(n: String) -> Texture2D:
	return building.get("%s_%s" % [n, SEASON_KEYS[season_of(day_of(game_time))]], building.get(n))
const WEATHER_NAMES := {"sun": "맑음", "rain": "비", "wind": "바람", "snow": "눈"}
const SEASON_WEATHER := [{"sun": 5, "rain": 3, "wind": 1}, {"sun": 4, "rain": 2}, {"sun": 4, "wind": 3, "rain": 2}, {"sun": 3, "snow": 4}]
# hall of fame: a monster hunted RELIC_HUNTS times once its region is at the top grade is wiped out for good;
# its job is gone and a relic with a small lasting bonus goes up in the hall
# one or two lines of the client's story on each wanted poster (shown on the job card)
const JOB_STORY := { # the client's own words, shown in quotes on the request card
	"slime": "밭고랑마다 슬라임이 번져서 씨를 못 뿌려요. 좀 치워 주세요!",
	"flower_sprite": "봄만 되면 꽃 정령이 밭을 꽃밭으로 바꿔 버려요. 꽃잎은 가져가셔도 돼요!",
	"firefly": "여름밤 숲길을 반딧불 정령이 홀려요. 길 잃는 사람이 늘었어요.",
	"giant_shroom": "가을 갱도에 거대 버섯이 자라 길을 막았어요. 베어 주세요!",
	"snow_golem": "겨울이면 눈 골렘이 산길을 막아요. 썰매가 못 다녀요!",
	"slime_king": "슬라임들이 뭉쳐서 집채만 한 왕이 됐어요. 우물이 위험해요!",
	"wolf": "숲길에 늑대 떼가 나와요. 길 좀 열어 주세요!",
	"wolf_alpha": "잿빛 우두머리만 잡으면 늑대 떼가 흩어질 거예요. 부탁해요!",
	"goblin_chief": "고블린 족장이 마을을 칠 준비를 해요. 먼저 막아 주세요!",
	"kobold": "갱도에 코볼트가 둥지를 틀었어요. 일을 할 수가 없어요!",
	"mine_wyrm": "웜이 광산 굴을 무너뜨리고 있어요. 제발 도와주세요!",
	"icewolf": "얼음 늑대들이 산길 수레를 습격해요. 호위 좀 해 주세요!",
	"frost_giant": "서리 거인 때문에 골짜기가 다 얼었어요. 살려 주세요!",
	"dragon": "붉은 용이 깨어났어요. 왕국이 현상금을 걸었습니다!",
	"horn_rabbit": "뿔토끼가 채소밭을 들이받고 다녀요. 울타리가 남아나질 않아요!",
	"giant_bee": "벌통만 한 벌이 꽃밭을 차지했어요. 아이들이 못 나가요!",
	"spider": "숲길마다 독거미 줄이 쳐졌어요. 나무꾼이 못 다녀요!",
	"skeleton": "옛 광부들의 해골이 아직도 곡괭이를 휘둘러요. 쉬게 해 주세요.",
	"cave_spider": "동굴 거미가 갱도를 거미줄로 막았어요. 짐수레가 걸려요!",
	"ice_spirit": "얼음 정령이 우물을 꽁꽁 얼려 버렸어요. 물을 못 길어요!",
	"mammoth": "매머드가 산길 다리를 밟아 부쉈어요. 길 좀 열어 주세요!",
	"imp": "화염 임프가 장작더미에 장난을 쳐요. 집이 탈 뻔했어요!",
	"lava_slime": "용암 슬라임이 흘러내려 길을 녹여요. 막아 주세요!",
	"drake": "드레이크가 화산 길목을 지켜요. 용사님들이 못 지나가요!",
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

	"inn": {"name": "여관", "rec": "inn", "need": [10, 40, 100], "desc": "숙박비 +5%"},
}
const TROPHY_TIERS := ["동", "은", "금"]
const TROPHY_BONUS := 0.05
# Trophies and relics are hidden and give nothing for now (2026-12-18 사용자: they unlock on their own anyway; maybe out-of-game
# achievements later). Records and what was earned stay in the save.
const ACHIEVEMENTS_ON := false
const RELIC_BONUS := 0.05 # per relic of a kind
const RELIC_KINDS := {"visit": "손님 +5%", "pub": "호프 손님 +5%", "loot": "토벌 전리품 +5%"}
const RELICS := {"slime": "pub", "slime_king": "loot", "wolf": "loot", "wolf_alpha": "loot",
	"goblin_chief": "pub", "kobold": "loot", "mine_wyrm": "visit", "icewolf": "pub",
	"frost_giant": "loot", "dragon": "loot",
	"horn_rabbit": "loot", "giant_bee": "visit", "spider": "loot",
	"skeleton": "loot", "cave_spider": "loot", "ice_spirit": "loot", "mammoth": "pub",
	"imp": "visit", "lava_slime": "pub", "drake": "loot",
	"flower_sprite": "visit", "firefly": "pub", "giant_shroom": "loot", "snow_golem": "loot"}
# events no longer just happen: the guild pays to hold one, for a day; one at a time; price grows with the guild rank

# mercenaries: a roster that takes the board's bounties; rank F..S, stats grow with rank
const MERC_RANKS := ["F", "E", "D", "C", "B", "A", "S"]
const MERC_GROWTH := 1.3      # hp and attack x this per old rank (power ×1.7): Lv.30 = the old S
const MERC_LV_MAX := 30       # 레벨 Lv.1~30 instead of ranks F~S (2026-12-18 사용자: "오르는 폭이 너무 커. 레벨로 차근차근")
const HP_MAX := 999           # 체력 3자리, 공격 2자리까지 (2026-12-12 사용자)
const ATK_MAX := 99
const MAG_MAX := 999
const POWER_DIV := 167.0      # power = hp × atk / this: F 100×10 about 6, S about 140
const RESULT_NAMES := {"success": "성공", "fail": "실패"} # 대성공·반반 없음 (2026-12-12 사용자); a fail may also be a death
const MERC_REST := 120.0      # seconds a mercenary rests after failing a job
const MERC_NAMES := ["레온", "미라", "카일", "세라", "도윤", "에린", "바크", "루나", "가렌", "티아", "오웬", "하나",
	"브람", "시엘", "케인", "노아", "릴리", "단테", "소라", "볼크"]
# emergency quests: a sudden horde in a region, pinned "!!" on the map
const BASE_MATS := ["wildherb", "meat", "ore", "ice", "sulfur"] # each region's base: every hunt there but the first two 보스 brings it
const HAUL := [8, 6, 3] # how many a hunt brings of a 흔함 (BASE_MATS) · 보통 · 귀함 (원석, 보스만) material, wherever it drops (12-20 사용자; 원석 1 → 3, 12-23 "보스 손해야? 수치조절해")
const REST_TIME := 30.0 # 돌아오면 성공·실패 모두 쉼 (12-19 사용자 "복귀하면 바로 안보내고 휴식시간 있게", 12-21 절반으로)
const HUNT_FEE := [3, 5, 8, 10, 20] # a member, of a hunt: 일반 · 중간 as is, 보스 ×2 (12-23 사용자 "비용이 너무 높은것도 문제": a won hunt always pays, 보스 most; 임시)
const SLIME_FEE := 0 # free, so a guild in the red can always send someone (12-20 사용자 "슬라임 토벌은 0원으로")
const JOB_LEN := 3 # 의뢰 1~1.5분 (2026-12-21 사용자: 2~3분에서 절반): about 3× the old trip, so one job counts as 3 (reward, loot, region, exp, audit)
const REWARD_PER_POWER := 1.0 # the job's worth
const REGION_FEE := {"meadow": 0.3} # a region's job worth (so its bounties) × this (2026-12-13 사용자: 초원 의뢰비 크게 낮춤)
const CRAFT_RATE := 0.2 # making anything costs this share of its price in gold, on top of its materials (2026-12-16 사용자)
const REVIVE_COST := [50, 150, 350, 750, 1500, 2500, 2500] # 골드, by the member's joining rank: back at once (else free after REVIVE_WAIT)
const REVIVE_WAIT := DAY_LENGTH * 7.0 # a fallen member comes back by itself 7 days later (2026-12-16 사용자)
const FORGE_HP := 12          # 대장간 +1 on 투구·갑옷: 체력 +12
const FORGE_ATK := 2          # 대장간 +1 on 무기: 공격 +2
const SET_USES := 10          # jobs a piece lasts
const GEAR_PARTS := ["weapon", "head", "body"]
const GEAR_SET_HP := 25       # 무기+투구+갑옷 3부위 세트 보너스
const GEAR_SET_ATK := 4
const FORGE_REGION_ORDER := ["meadow", "forest", "mine", "snow", "dragon"]
const GEAR_BAG := 4 # taken-off pieces a member keeps per part (one per set); the oldest goes first
# 지역 장비 15종 (2026-12-16 사용자): 투구·갑옷 = 체력, 무기 = 공격. Each piece answers its own region's HAZARD with one 대비 칸.
const GEAR_STAT := {
	"meadow": {"head": 27, "body": 33, "weapon": 8}, "forest": {"head": 58, "body": 72, "weapon": 15},
	"mine": {"head": 100, "body": 120, "weapon": 24}, "snow": {"head": 145, "body": 175, "weapon": 34},
	"dragon": {"head": 200, "body": 250, "weapon": 46},
}
# 보석 (2026-12-16 사용자): one socket per part of a 마네킹. Never worn out. Keys are "spd_1" .. "atk_3"; the values are by level.
const GEMS := {
	"spd": {"name": "공격속도", "power": [10, 20, 30]}, "hit": {"name": "명중률", "power": [10, 20, 30]}, "crit": {"name": "치명타", "power": [10, 20, 30]},
	"atk": {"name": "공격력", "atk": [3, 6, 10], "power": [5, 10, 15]}, # half as good against every trait
	"hp": {"name": "체력", "hp": [25, 50, 80], "surv": [0.01, 0.03, 0.04]},
}
const GEM_LEVELS := 3
const GEM_CUT := 2 # 원석 for a level 1 one; also how many of a level make the next
const OLD_MAT_REGION := {"wildherb": "meadow", "jelly": "meadow", "fur": "meadow", "pelt": "forest", "silk": "forest", "ore": "mine", "bone": "mine", "mushroom": "mine",
	"gem": "mine", "ice": "snow", "frost_crystal": "snow", "scale": "dragon", "sulfur": "dragon"} # saves from the 조합판 days (forge_v 2)
const PER_MONSTER := 1         # one job per monster: "고블린 토벌"
const BOARD_COLS := 6 # one board page is 6 × 6 cells (12-15 사용자); slot = page * BOARD_PAGE + x + y * BOARD_COLS (older saves re-fit on load)
const BOARD_ROWS := 6
const BOARD_PAGE := BOARD_COLS * BOARD_ROWS
const BOARD_PAGES := 4 # 현상금 1..4: each 게시판 확장 adds a page
# poster paper size (cells, each cell is one full poster): swarms 1×1, lone brutes and deep bosses 2×1, the great bosses 2×2
const POSTER_SHAPES := [Vector2i(2, 2), Vector2i(3, 2), Vector2i(3, 3)] # 12-15 사용자 on the 6×6 board: 2×2 · 3×2 · 3×3
const BOARD_SLOTS := BOARD_PAGE * BOARD_PAGES

const BOARD_SHOWN := 3         # posters drawn on the board in the shop; the rest only on the tab
const SCRIBE_REFUND := 400    # gold back for a 길드 서기 bought before it was dropped
const BOARD := Rect2(202, 498, 60, 36) # 1층 wanted board on the back wall
const GATE_X := 24.0          # outside, left of the guild: a portal opens here for whoever is off to (or back from) a dungeon
const PORTAL := Vector2(GATE_X, STAND_Y)
var portal_t := 0.0           # seconds the portal stays open
var warps := []               # {sprite, left, t}: someone being pulled into the portal
# map: req = regions that must be open first; loot is weights; items = how many things one visitor buys
const REGIONS := {
	"meadow": {"name": "초원", "desc": "길드 앞마당처럼 가까운 들판.\n슬라임과 들쥐가 풀숲에 숨어 있다.", "req": [], "unlock": 0, "visitor": "초보 모험가",
		"loot": {"wildherb": 8, "jelly": 6, "fur": 6}, "items": [2, 4],
		"pos": Vector2(70, 75)},
	"forest": {"name": "어둠의 숲", "desc": "한낮에도 해가 들지 않는 깊은 숲.\n길을 잃으면 짐승의 밥이 된다.", "req": ["meadow"], "need": 4, "unlock": 250, "visitor": "레인저",
		"loot": {"meat": 8, "pelt": 6, "silk": 6}, "items": [3, 5],
		"pos": Vector2(220, 30)},
	"mine": {"name": "버려진 광산", "desc": "드워프가 떠난 뒤 버려진 갱도.\n어둠 속에 원석과 무언가가 남아 있다.", "req": ["forest"], "need": 4, "unlock": 600, "visitor": "드워프",
		"loot": {"ore": 8, "mushroom": 6, "bone": 6}, "items": [3, 5],
		"pos": Vector2(220, 120)},
	"snow": {"name": "설산", "desc": "일 년 내내 눈보라가 치는 봉우리.\n추위를 견딘 자만 정상을 본다.", "req": ["mine"], "need": 4, "unlock": 1000, "visitor": "설원 탐험가",
		"loot": {"ice": 8, "frost_crystal": 6, "pelt": 6}, "items": [3, 6],
		"pos": Vector2(380, 120)},
	"dragon": {"name": "용의 둥지", "desc": "불길이 꺼지지 않는 화산 분화구.\n용이 잠든 곳, 길드의 마지막 시험.", "req": ["snow"], "need": 4, "unlock": 2000,
		"visitor": "용사 파티",
		"loot": {"sulfur": 8, "tail": 6, "scale": 6}, "items": [5, 7], "pos": Vector2(530, 75)},
}
# visitor type -> spawn weight (nobody comes at night: the guild is shut; 도둑·취객 없음, 2026-12-12 사용자)
# hour -> sky color, interpolated
const SKY := [
	[0.0, Color(0.06, 0.08, 0.18)], [5.0, Color(0.06, 0.08, 0.18)], [7.0, Color(0.95, 0.7, 0.55)],
	[9.0, Color(0.55, 0.78, 0.97)], [17.0, Color(0.55, 0.78, 0.97)], [19.0, Color(0.98, 0.55, 0.35)],
	[21.0, Color(0.06, 0.08, 0.18)], [24.0, Color(0.06, 0.08, 0.18)],
]

var upgrades := {
	"fridge": {"label": "연금실", "desc": "체력 물약 제작", "base": 150.0, "mult": 1.0, "max": 1, "level": 0},

	"workshop": {"label": "공방", "desc": "전리품으로 고급품 제작", "base": 300.0, "mult": 1.0, "max": 1, "level": 0},
	"supplier": {"label": "거래처 확장", "desc": "발주 품목 추가 (횃불·밧줄 → 해독제 → 지도 → 텐트)", "base": 100.0, "mult": 2.5, "max": 4, "level": 0},
	"shelves": {"label": "매대 추가", "desc": "1층 매대 +1", "base": 600.0, "mult": 2.5, "max": 2, "level": 0},
	"stamina_lab": {"label": "스테미너 물약", "desc": "연금술사가 스테미너 물약을 만듦", "base": 300.0, "mult": 1.0, "max": 1, "level": 0},
	"elixir_lab": {"label": "지역 엘릭서", "desc": "연금술사가 지역 엘릭서를 만듦", "base": 600.0, "mult": 1.0, "max": 1, "level": 0},
	"trade": {"label": "교역", "desc": "열린 지역의 교역이 들어옴", "base": 800.0, "mult": 1.0, "max": 1, "level": 0},
	"pub": {"label": "호프 개장", "desc": "2층에 호프: 손님이 메뉴에서 골라 먹고 감, 맥주를 배움", "base": 0.0, "mult": 1.0, "max": 1, "level": 0},


	"forge_size": {"label": "대장간 확장", "desc": "마네킹 +1 (장비 세트 하나 더)", "base": 400.0, "mult": 3.0, "max": 3, "level": 0},

	"inn": {"label": "다락방", "desc": "2층 왼쪽에 여관: 하루 마감 때 침대마다 (8G + 방 매력도)를 받음", "base": 400.0, "mult": 1.0, "max": 1, "level": 0},
	"set_slots": {"label": "세트 칸", "desc": "호프 세트 칸 +1", "base": 500.0, "mult": 2.0, "max": 3, "level": 0},
	"inn_rooms": {"label": "여관 확장", "desc": "여관 방 +1", "base": 800.0, "mult": 2.5, "max":  2, "level": 0},
}
var wallet := START_WALLET:
	set(v): # the day's receipt counts every gold in and out (today has the keys once a day has started)
		if today.has("in"):
			if v > wallet:
				today["in"] += v - wallet
				audit["gold"] = maxi(int(audit.get("gold", 0)), int(today["in"])) # 최고 일매출 since the last rank (2026-12-12 사용자)
			else:
				today["out"] += wallet - v
		wallet = v
		if v >= 0.0: # out of the red: the count to 해산 starts over
			red_days = 0

var stock := {}    # product -> units on display (mirror of the blocks, see _recount)
var backroom := {} # product -> units delivered, not shelved yet
var orders: Array = [] # {product, t}
var sold_total := {}       # product -> units sold over the whole game
var stats := {"sales": 0, "served": 0, "missed": 0, "stolen": 0, "caught": 0, "visits": 0} # visits: everyone who came in (receipt r["visits"])
var game_time := START_TIME
var next_due_day := 1 + PAY_EVERY # the 주급 goes out at the close of the day before
var red_days := 0 # days in a row that closed with the wallet still below zero
var hunts := {}           # monster -> jobs done (won)
var relics := []          # monsters wiped out for good (hall of fame), in order
var records := {"sold": 0, "pub": 0, "dish": 0, "craft": 0, "inn": 0} # lifetime counts for the trophies
var quest := -1 # 1~3일차 퀘스트 (2026-12-13 사용자): index into QUESTS; -1 = none (older saves, or all done)
var quest_saw := {} # screens a quest asks the player to open ("mat" = 창고 [재료]); panel sets it
var trophies := []        # trophies won, in order: "shop_1" … "inn_3", "rank_1" … "rank_5"
var name_rect := Rect2()  # the guild name in the top band: tap for the 승급 card
var gold_icon_pos := Vector2.ZERO # centre of the header's gold icon, in main's canvas coords
var furniture := {}        # furniture key -> pieces made and not placed in a room
var inn_rooms := [{"blocks": []}, {"blocks": []}, {"blocks": []}] # 방1..방3: {"blocks": [{"key", "x", "y"}]} (only inn_room_count() are open)
var researching := {}      # {"key", "t"}: what the lab is working on and the seconds left
var audit := {"sold": 0, "jobs": 0, "pub": 0, "gold": 0, "days": 0} # counted since the last promotion, for the inspector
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
var region_progress := {}  # region -> {grade: 0..4 (index in GRADES), pct: 0..100}
var deep_regions: Array = [] # regions whose deep area is open
var region_day := {"meadow": 1} # region -> the day it opened (its 일반 몬스터 come one a day); old saves load {} = all open
var weather := "sun"       # today's weather (saved)
var weather_day := -1      # the day the weather was rolled for
var grade_version := 0     # bumped on every grade-up; last_grade_up says which
var last_grade_up := {}    # {region, grade}
var game_cleared := false  # the guild reached its top rank (A), which asks for 용의 둥지 at S
var toasts := []           # right side, under the clock: small alerts that slide in and out [{text, icon, hero, t}]
const TOAST_TIME := 4.0
var mercs: Array = []       # roster {id, name, sprite, rank, hp, atk, exp, state: idle|visit|job|rest, rest_t}
var next_merc_id := 0
var fallen: Array = []      # members lost on a hunt: {name, sprite, rank, day, monster}, shown in the 길드원 records
var learned_recipes: Array = [] # upgraded goods whose recipe is known

var materials := {}        # material -> count in the warehouse
var craft_settings := {}   # product -> {auto, prio 1..5, dir: +1/-1 for the next tap}
var crafting := {"product": "", "t": 0.0} # the smith at the anvil: weapons, armour, trinkets
var brewing := {"product": "", "t": 0.0}  # the alchemist at the bench: potions and everything else
var reputation := 0        # sum of every closed day's stars
var sold_all := {}         # product -> [units, gold] since the start, for the best-seller list
var gps_samples: Array = [] # stats.sales once a real second, last 60 (gold per second)
var gps_t := 0.0
var dishes := {}           # dish -> {level: 0 = not learned, slots, sold, gold}
var menu_board := []       # the 세트 being looked at: 호프 메뉴판 cells, MENU_GRID.x × y keys ("" = empty)
var menu_sets := []        # 세트 메뉴 (12-21 사용자): [{"board": cells, "on": 판매 중}]; menu_board is one of these boards
var menu_cur := 0
var order_settings := {}   # product -> {auto}: reorder one box once shelf and warehouse are both empty
var auto_order_t := 1.0
var today := {}            # running day's ledger: {day, wallet, stats, sold: {product: [n, gold]}, extra: {label: gold}}
var receipts: Array = []   # closed days, oldest first
var receipts_unread := 0
# 의뢰 보고서 (2026-12-18 사용자: "전투 후에 보상같은것도 영수증처럼"): one card per finished job, newest last
var reports: Array = []      # {day, monster, ok, loot: {mat: n}, hurt: name or "", party: [names]}
var reports_unread := 0
const REPORTS_KEEP := 30
const HEAL_DIV := 5 # 치료비 = 예전 부활비 ÷ 5
var sprites := {}          # sprite name -> Texture2D
var props := {}            # art/props/<name>.png and art/items/<product>.png (items may be missing) -> Texture2D
var building := {}         # art/building/<name>.png: wall, floor, roof tiles and street scenery
var displays := {}        # slot id ("shelf0", ...) -> {blocks: [{key, x, y, units, discount}], style}; only displayed goods sell
var forge_blueprints := [] # 세트 1~4, each one 마네킹 per 직업 (ROLES order): [[{"weapon": "wpn_mine", "head": "", "body": "", "gems": {"weapon": "spd_1"}}, ...], ...]
var gems := {}             # 보석 owned, the set ones too: {"spd_1": 2}
var forge_version := 0     # UI refresh signal when forge_blueprints change

# visitors: {x, target, type, state, items: [{key, name, price, done}], color, patience, timer, msg}
# states: queue/walk/scan (buying), sad (leaves empty-handed), leave
var customers: Array = []
var place_t := {} # things just put down (slot:<id>, upg:<key>, board) -> seconds left of their little bounce
var popups: Array = []    # {text, pos, t}
var spawn_timer := 0.0
var wave_hour := -1 # the last game hour (counted from game start) whose group came
var wave_left := 0  # of this hour's group, still to come in (one a second)
var save_timer := 5.0
var stocker := {"x": STOCKER_HOME, "target": STOCKER_HOME, "state": "idle", "product": "", "carry": 0, "block": null}
var dragging := false
var drag_offset := Vector2i()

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


func game_speed() -> float: # game seconds per real second: nights go faster
	return NIGHT_SPEED if is_night() else 1.0


# A span in game hours (a day = 24 h = DAY_LENGTH game seconds): how the panel shows job, research and revive times.
static func game_hours(sec: float) -> int:
	return maxi(0, ceili(sec / (DAY_LENGTH / 24.0)))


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


# Day rating 1..5: half the goal, the goal, few empty-handed visitors (1 in 10 at most).
static func rep_level_of(points: int) -> int:
	return REP_NEED.filter(func(n): return points >= n).size() - 1


func rep_level() -> int:
	return rep_level_of(reputation)


func day_goal() -> int:
	return DAY_GOALS[rep_level()]


func rank_name() -> String:
	return GUILD_RANKS[rep_level()]


# Can this upgrade be bought at the current guild rank? (owned levels always stay)
const GOODS_REGION := {"cold": "snow", "hot": "dragon"} # 얼음·화염 goods come once this region is open
# Room that grows by itself, not bought (2026-12-13 사용자): one level at each guild rank listed (E 1 · D 2 · C 3 · B 4 · A 5);
const RANK_GIFTS := {"forge_size": [2, 3, 4], "inn_rooms": [2, 3]} # 방 3개까지 (12-21 사용자: 3층 왼쪽은 훈련장)


func gift_level(k: String) -> int:
	return RANK_GIFTS[k].filter(func(r): return rep_level() >= r).size()


func _sync_rank_gifts() -> void:
	var changed := false
	for k in RANK_GIFTS:
		var n := mini(gift_level(k), int(upgrades[k]["max"]))
		if n > lv(k): # room once given stays (a save from the facility-grade days may be ahead of its rank)
			if n > lv(k):
				_bump("upg:" + k)
			upgrades[k]["level"] = n
			changed = true
	if changed:
		_sync_displays()
func upgrade_open(key: String) -> bool:
	var need := upgrade_fac_need(key)
	return rep_level() >= UPGRADE_REP.get(key, 0) and (need < 0 or rep_level() >= need)


# The guild rank an upgrade's next level needs (-1 = not in UPGRADE_FAC; 2026-12-14 사용자: 연구 잠금은 길드 등급).
func upgrade_fac_need(key: String) -> int:
	if not UPGRADE_FAC.has(key):
		return -1
	var g: Array = UPGRADE_FAC[key][1]
	return int(g[mini(lv(key), g.size() - 1)])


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
	if PRODUCTS.get(key, {}).get("storage", "") == "fridge": # 물약·엘릭서 are put away (12-19 출동비로 바꿈); 연금실 연구 줄도 UPGRADE_FAC에서 뺌
		return false
	if PRODUCTS.get(key, {}).has("season"): # 계절 상품 4가지 are put away for now (12-20 사용자 "계절상품은 일단 빼자"); take this line out to bring them back
		return false
	if STEP.has(key) and not unlocked(STEP[key]): # 2차 · 3차: what it is made from first
		return false
	if UPGRADED.has(key):
		return key in learned_recipes
	if PRODUCTS[key].has("deco"): # 데코: once the pub cooks and the region is open (세트 메뉴판 gone, 12-15)
		return can_cook() and region_open(PRODUCTS[key]["region"])
	if PRODUCTS[key].has("gear"): # a region's set, once the smith works and the region is open
		return lv("workshop") > 0 and region_open(PRODUCTS[key]["region"])
	if PRODUCTS[key].get("mix", false): # 섞은 상품: once its region is open (12-14 사용자)
		return lv("workshop") > 0 and region_open(PRODUCTS[key]["region"])
	if key in STAMINA_TIERS and lv("stamina_lab") == 0: # 게시판 E: 스테미너 물약 (2026-12-14)
		return false
	if key.begins_with("elixir_") and lv("elixir_lab") == 0: # 게시판 D: 지역 엘릭서
		return false
	var s: String = PRODUCTS[key]["storage"]
	return (s == "shelf" or (region_open(GOODS_REGION[s]) if GOODS_REGION.has(s) else lv(s) > 0)) and lv("supplier") >= PRODUCTS[key].get("tier", 0)


# Units one block of this product holds on a display.
func block_cap(key: String) -> int:
	return PRODUCTS[key]["bundle"] # 진열대 upgrade removed (2026-12-12 사용자): the porter refills anyway


# Total display room for a product (all its blocks together).
func capacity(key: String) -> int:
	var n := 0
	for id in displays:
		for b in displays[id]["blocks"]:
			if b["key"] == key:
				n += block_cap(key)
	return n


# Display slots in the shop, : one 6×6 매대 (대장간 uses forge_blueprints, not displays).
func slot_ids() -> Array: # 매대 1개 + 연구 [매대 추가] (12-21 사용자: "매대 개수는 더 늘릴 거였어")
	var out := []
	for i in 1 + lv("shelves"):
		out.append("shelf%d" % i)
	return out


static func slot_kind(id: String) -> String:
	return id.left(-1)


# A product's cells turned 90° clockwise r times, moved back to start at (0, 0) (매대 모양 맞추기, 2026-12-15 사용자).
static func shape_of(key: String, r := 0) -> Array:
	var cells: Array = PRODUCTS[key]["shape"]
	for i in posmod(r, 4):
		cells = cells.map(func(o): return Vector2i(-o.y, o.x))
	var lo := Vector2i(cells.map(func(o): return o.x).min(), cells.map(func(o): return o.y).min())
	return cells.map(func(o): return o - lo)


static func block_cells(b: Dictionary) -> Array:
	return shape_of(b["key"], int(b.get("r", 0))).map(func(o): return o + Vector2i(b["x"], b["y"]))


# Whether a block of this product fits at cell on a grid already holding blocks (block index `ignore` skipped).
static func fits(blocks: Array, grid: Vector2i, key: String, cell: Vector2i, ignore := -1, r := 0) -> bool:
	var used := {}
	for i in blocks.size():
		if i != ignore:
			for c in block_cells(blocks[i]):
				used[c] = true
	var cells: Array = shape_of(key, r).map(func(o): return cell + o)
	for c in cells:
		if c.x < 0 or c.y < 0 or c.x >= grid.x or c.y >= grid.y or used.has(c):
			return false
	return one_shelf(cells, grid)


# On the 매대 (the only 6×6 grid) every cell of a block is on the same plank: upper 3 rows or lower 3.
static func one_shelf(cells: Array, grid: Vector2i) -> bool:
	return grid != GRID["shelf"] or cells.all(func(c): return (c.y < SHELF_SPLIT) == (cells[0].y < SHELF_SPLIT))


static func empty_mannequin() -> Dictionary:
	return {"weapon": "", "head": "", "body": "", "gems": {}}


static func empty_forge_set() -> Array: # one 마네킹 per 직업
	var out := []
	for r in ROLES.size():
		out.append(empty_mannequin())
	return out


func _sync_forge_blueprints() -> void:
	var want := (1 + lv("forge_size")) if lv("workshop") > 0 else 0
	while forge_blueprints.size() < want:
		forge_blueprints.append(empty_forge_set())
	if forge_blueprints.size() > want and want > 0:
		forge_blueprints.resize(want)


func _mannequin_ok(set_i: int, role: int) -> bool:
	return set_i >= 0 and set_i < forge_blueprints.size() and role >= 0 and role < ROLES.size()


# A piece goes on its own part of a 마네킹 (the same piece may stand on several: each with its own 보석). A weapon only on its own 직업's.
func forge_put(set_i: int, role: int, key: String) -> bool:
	_sync_forge_blueprints()
	if game_over or not _mannequin_ok(set_i, role) or not PRODUCTS.get(key, {}).has("gear") or not unlocked(key) or not gear_role(key) in [-1, role]:
		return false
	forge_blueprints[set_i][role][PRODUCTS[key]["gear"]] = key
	_forge_changed()
	return true


func forge_take(set_i: int, role: int, part: String) -> void:
	if game_over or not _mannequin_ok(set_i, role) or not part in GEAR_PARTS:
		return
	forge_blueprints[set_i][role][part] = ""
	_forge_changed()


# Sets a 보석 in a socket ("" takes it out). One 보석 sits in one place only.
func forge_gem(set_i: int, role: int, part: String, gem: String) -> bool:
	if game_over or not _mannequin_ok(set_i, role) or not part in GEAR_PARTS:
		return false
	var sock: Dictionary = forge_blueprints[set_i][role]["gems"]
	if gem == "":
		sock.erase(part)
	elif sock.get(part, "") == gem:
		return true
	elif gem_free(gem) <= 0:
		return false
	else:
		sock[part] = gem
	_forge_changed()
	return true


func _forge_changed() -> void:
	forge_version += 1
	jobs_version += 1 # the hunt cards show what the sets do
	_bump("forge")
	save_game()


static func gem_ok(gem: String) -> bool:
	var p := gem.split("_")
	return p.size() == 2 and GEMS.has(p[0]) and p[1] in ["1", "2", "3"]


static func gem_name(gem: String) -> String:
	var p := gem.split("_")
	return "%s 보석 %s단계" % [GEMS[p[0]]["name"], p[1]]


# 보석 owned and in no socket.
func gem_free(gem: String) -> int:
	var n := int(gems.get(gem, 0))
	for bset in forge_blueprints:
		for mq in bset:
			n -= mq["gems"].values().count(gem)
	return n


func gem_can_make(gem: String) -> bool: # level 1 is cut from 원석, the next from three of the one below (loose ones only)
	if not gem_ok(gem) or lv("workshop") == 0:
		return false
	var below := _gem_below(gem)
	return wallet >= gold_cost(gem) and (int(materials["gem"]) >= GEM_CUT if below == "" else gem_free(below) >= GEM_CUT)


static func _gem_below(gem: String) -> String:
	var p := gem.split("_")
	return "" if p[1] == "1" else "%s_%d" % [p[0], int(p[1]) - 1]


func gem_make(gem: String) -> bool:
	if game_over or not gem_can_make(gem):
		return false
	var below := _gem_below(gem)
	if below == "":
		materials["gem"] -= GEM_CUT
	else:
		gems[below] -= GEM_CUT
	wallet -= craft_cost(gem)
	gems[gem] = int(gems.get(gem, 0)) + 1
	records["craft"] += 1
	staff_act["staff_smith"] = STAFF_ACT
	_forge_changed()
	return true


# What a 장비 piece does ("ok" false for no piece).
static func gear_stats(key: String) -> Dictionary: # key = a product or a made "product@q" (등급·별 scale stats and price)
	var base := gear_base(key)
	if not PRODUCTS.get(base, {}).has("gear"):
		return {"ok": false, "key": "", "hp": 0, "atk": 0, "mag": 0, "price": 0, "tier": 0, "guard": "", "icon": "", "name": "", "grade": 0, "kind": 0, "stage": 1}
	var p: Dictionary = PRODUCTS[base]
	var mult: float = GEAR_STAGE_MULT[gear_stage(key)]
	var v: float = GEAR_STAT[p["region"]][p["gear"]] * mult
	var kind := gear_kind(key)
	var weapon: bool = p["gear"] == "weapon"
	var hp := 0 if weapon else int(round(v * (GEAR_BAL_HP if kind > 0 else 1.0)))
	var atk := int(round(v * (GEAR_MAG_WPN[0] if kind == 2 else 1.0))) if weapon else maxi(1, int(round(v * GEAR_BAL_ATK))) if kind == 1 else 0
	var mag := 0 if kind != 2 else int(round(v * GEAR_MAG_WPN[1])) if weapon else maxi(1, int(round(v * GEAR_BAL_MAG)))
	return {"ok": true, "key": key, "hp": hp, "atk": atk, "mag": mag,
		"price": int(round(int(p["price"]) * mult)), "tier": int(p["gear_tier"]), "guard": p["region"], "icon": base, "name": p["name"],
		"grade": gear_grade(key), "kind": kind, "stage": gear_stage(key)}


static func gear_score(st: Dictionary) -> int: # 별 count most
	return int(st["hp"]) + int(st["atk"]) * 10 + int(st["mag"]) * 4


static func discounted(price: int, discount: int) -> int:
	return maxi(1, int(round(price * (100 - discount) / 100.0)))


func displayed(key: String) -> bool:
	return capacity(key) > 0


# The shop shows one display (the first slot) with a "+N" for the rest: they all stand at the same spot.
func slot_rect(i: int) -> Rect2: # i = index in slot_ids()
	var ids := slot_ids()
	return rect_of(ids[i] if i >= 0 and i < ids.size() else "shelf0")


func rect_of(id: String) -> Rect2:
	if slot_kind(id) == "forge":
		return FORGE_RECT
	return Rect2(SHOP_X + 30.0 + 36.0 * int(id.right(1)), BACK_Y - 44.0, 28.0, 44.0) # 매대 side by side


func shown_ids() -> Array: # the 1층 displays drawn
	return shop_ids()


func slot_x(id: String) -> float:
	if slot_kind(id) == "forge":
		return FORGE_RECT.get_center().x
	return rect_of(id).get_center().x


# The 1층 displays (the 대장간 board stands upstairs).
func shop_ids() -> Array:
	return slot_ids().filter(func(id): return slot_kind(id) != "forge")


# x of a display holding the product (the first one), for thieves.
func shelf_x(key: String) -> float:
	for id in slot_ids():
		if displays[id]["blocks"].any(func(b): return b["key"] == key):
			return slot_x(id)
	return slot_x("shelf0")


# 얼음·화염 goods ("storage" cold/hot) share the 매대 with the rest (12-20 사용자).
static func fits_kind(id: String, key: String) -> bool:
	var st: String = PRODUCTS[key]["storage"]
	return ("shelf" if st in ["cold", "hot"] else st) == slot_kind(id)


# Products that fit a slot's storage kind and can be had now.
func slot_choices(id: String) -> Array:
	return PRODUCTS.keys().filter(func(k): return fits_kind(id, k) and unlocked(k) and \
		(slot_kind(id) == "forge" or not PRODUCTS[k].get("craft", false) or have_unit(k) > 0 or on_display(k))) # made goods show once some are made (2026-12-13 사용자)


func can_place(id: String, key: String, cell: Vector2i, ignore := -1, r := 0) -> bool:
	return displays.has(id) and key in slot_choices(id) and \
		fits(displays[id]["blocks"], GRID[slot_kind(id)], key, cell, ignore, r)


# The first free [cell, r] for a good on a grid (scanning rows, then turns), or [].
static func find_spot(blocks: Array, grid: Vector2i, key: String) -> Array:
	var used := {} # the taken cells once, not per try (fits() per cell was ~6 ms a good on the 6×6 매대)
	for b in blocks:
		for c in block_cells(b):
			used[c] = true
	for r in 4:
		var sh := shape_of(key, r)
		for y in grid.y:
			for x in grid.x:
				var at := Vector2i(x, y)
				var cells: Array = sh.map(func(o): return at + o)
				if cells.all(func(c): return c.x < grid.x and c.y < grid.y and not used.has(c)) and one_shelf(cells, grid):
					return [at, r]
	return []


# Puts an empty block on a display; the porter fills it from the warehouse.
# Is this good already on some display? (one block per good)
func on_display(key: String) -> bool:
	for id in displays:
		if displays[id]["blocks"].any(func(b): return b["key"] == key):
			return true
	return false


func place_block(id: String, key: String, cell: Vector2i, r := 0) -> bool:
	if not can_place(id, key, cell, -1, r) or on_display(key):
		return false
	displays[id]["blocks"].append({"key": key, "x": cell.x, "y": cell.y, "r": r, "units": 0, "discount": 0})
	_bump("slot:" + id)
	save_game()
	return true


func move_block(id: String, i: int, cell: Vector2i, r := -1) -> bool:
	var b: Dictionary = displays[id]["blocks"][i]
	r = int(b.get("r", 0)) if r < 0 else r
	if not can_place(id, b["key"], cell, i, r):
		return false
	b["x"] = cell.x
	b["y"] = cell.y
	b["r"] = r
	save_game()
	return true


# Tap-tap placing: puts a good at a cell, taking off whatever block is in the way (its stock goes back to the
# warehouse). from_id/from_i = a block already on a display to move there (it keeps its stock and tags);
# without them a new empty block is placed (refused if that good is already shown elsewhere).
func place_replace(id: String, key: String, cell: Vector2i, from_id := "", from_i := -1, r := 0) -> bool:
	if not displays.has(id) or not key in slot_choices(id):
		return false
	var grid: Vector2i = GRID[slot_kind(id)]
	var cells := {}
	for o in shape_of(key, r):
		var c: Vector2i = cell + o
		if c.x < 0 or c.y < 0 or c.x >= grid.x or c.y >= grid.y:
			return false
		cells[c] = true
	if not one_shelf(cells.keys(), grid):
		return false
	var moving = null
	if from_id != "":
		moving = displays[from_id]["blocks"][from_i]
	elif on_display(key): # one block per good, gear too (2026-12-14 사용자: 같은 부위를 여러 마네킹에 걸 이유가 없음)
		return false
	var blocks: Array = displays[id]["blocks"]
	for i in range(blocks.size() - 1, -1, -1):
		if blocks[i] != moving and block_cells(blocks[i]).any(func(c): return cells.has(c)):
			remove_block(id, i)
	if moving == null:
		blocks.append({"key": key, "x": cell.x, "y": cell.y, "r": r, "units": 0, "discount": 0})
	else:
		displays[from_id]["blocks"].erase(moving)
		moving["x"] = cell.x
		moving["y"] = cell.y
		moving["r"] = r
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


# 매대 묶음 효과 (docs/기획안_배치효과.md, 12-20 사용자 "이대로"): goods of one kind touching side to side are a group; each one
# joined adds GROUP_BONUS % to the price of all of them.
const GROUP_BONUS := 5
# 매대 상품의 두 속성 (12-21 사용자): 온도(일반·차가움·뜨거움)와 용도 5가지. 붙어 있는 같은 용도끼리, 같은 온도끼리 따로 묶여
# 각각 +5%씩, 둘 다면 더한다. 일반 온도와 용도 없는 것(음식·옷, 나중에 정리)은 묶이지 않는다.
const GOOD_USE_KEYS := ["medicine", "tool", "jewel", "magic", "life"] # 약 · 도구 · 보석 · 마법 · 생활용품
const GOOD_USES := {
	"medicine": ["herb", "salve", "antidote", "antidote2", "herb_pouch", "jelly_balm"],
	"tool": ["map", "map2", "rope", "rope2", "tent", "tent2", "silk_net", "leather_flask", "jelly_polish", "bone_sled",
		"torch", "torch2", "iron_lantern", "frost_lamp", "sulfur_match", "lantern", "coldflask", "ice_arrows", "frost_fan",
		"fire_pot", "sulfur_candle", "scale_brazier"],
	"jewel": ["gem_ring", "ice_necklace", "bone_flute", "frost_scale", "dragon_bone", "fire_ring", "bouquet", "ice_statue"],
	"magic": ["scroll", "scroll2", "scale_charm", "frost", "emberstone"],
	"life": ["fur_pillow", "herb_soap", "fur_towel", "bone_comb", "hand_mirror", "mint_soap", "ice_pack", "bath_salt", "warm_stone"],
}
const GOOD_TEMPS := {"cold": ["frost_lamp", "ice_necklace", "frost_scale", "ice_meat", "mint_soap", "ice_pack"], "hot": ["fire_ring", "sulfur_match", "bath_salt", "warm_stone"]} # besides the old 얼음·화염 goods


static func is_shelf_good(key: String) -> bool:
	return PRODUCTS.get(key, {}).get("storage", "") in ["shelf", "cold", "hot"] and not PRODUCTS[key].has("gear")


static func good_use(key: String) -> String: # "" = none
	for k in GOOD_USES:
		if key in GOOD_USES[k]:
			return k
	return ""


static func good_temp(key: String) -> String: # "" = 일반
	var st: String = PRODUCTS.get(key, {}).get("storage", "")
	if st in ["cold", "hot"]:
		return st
	for k in GOOD_TEMPS:
		if key in GOOD_TEMPS[k]:
			return k
	return ""


static func good_attr(key: String, attr: String) -> String:
	return good_temp(key) if attr == "temp" else good_use(key)



# The groups on a 매대: [[block index, ...], ...], a lone block is a group of one. off = goods that do not count (out of season).
static func shelf_groups(blocks: Array, off := [], attr := "use") -> Array: # attr "use" 용도 · "temp" 온도
	var at := {} # cell -> block index
	for i in blocks.size():
		if not blocks[i]["key"] in off:
			for c in block_cells(blocks[i]):
				at[c] = i
	var seen := {}
	var out := []
	for i in blocks.size():
		if seen.has(i):
			continue
		seen[i] = true
		var group := [i]
		if not blocks[i]["key"] in off and good_attr(blocks[i]["key"], attr) != "":
			for g in group: # grows while it is walked
				for c in block_cells(blocks[g]):
					for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
						var n: int = at.get(c + d, -1)
						if n >= 0 and not seen.has(n) and good_attr(blocks[n]["key"], attr) == good_attr(blocks[i]["key"], attr):
							seen[n] = true
							group.append(n)
		out.append(group)
	return out


func off_season_goods() -> Array: # their number does not count (A6-1)
	return PRODUCTS.keys().filter(func(k): return PRODUCTS[k].has("season") and int(PRODUCTS[k]["season"]) != season_of(day_of(game_time)))


static func group_pct(n: int) -> int: # what a group of n adds, %
	return GROUP_BONUS * (n - 1)


# The block's groups: [[attr, value, n], ...] for each attr whose group holds more than this block (for the price and the hover tip).
func block_synergy(b: Dictionary) -> Array:
	var out := []
	for id in displays:
		var blocks: Array = displays[id]["blocks"]
		for i in blocks.size():
			if is_same(blocks[i], b):
				for attr in ["use", "temp"]:
					for g in shelf_groups(blocks, off_season_goods(), attr):
						if i in g and g.size() > 1:
							out.append([attr, good_attr(b["key"], attr), g.size()])
	return out


func block_price(b: Dictionary) -> int:
	var pct := 0
	for s in block_synergy(b):
		pct += group_pct(s[2])
	return discounted(ceili(base_price(b["key"]) * (100 + pct) / 100.0), int(b["discount"]))


# Shelf price before discount: the festival poster's ad only.
func base_price(key: String) -> int:
	var p: int = PRODUCTS[key]["price"]
	return int(ceil(p * fest_price(key)))


# Clicking a display in the shop opens its backpack grid in the panel.
# Which 진열 screen a tap on the strip opens: the wanted board (토벌), this season's festival poster (행사), the inn rooms (여관).
func _left_page_at(p: Vector2) -> String:
	var pse := season_of(day_of(game_time))
	var ptex: Texture2D = props.get("fest_poster_%d" % pse)
	if ptex != null and lv("workshop") > 0 and (posters[pse]["band"] != "" or posters[pse]["ads"].any(func(k): return k != "")) \
			and Rect2(Vector2(BOARD.position.x - ptex.get_width() - 6, BOARD.position.y + 2), ptex.get_size()).has_point(p):
		return "행사"
	if can_cook() and Rect2(PUB_X, F2_TOP, 600.0 - PUB_X, F2_FEET - F2_TOP).has_point(p): # the pub: its 메뉴판 (요리 탭 없앰, 12-15 사용자)
		return "메뉴판"
	if gym_open() and Rect2(GYM_FRONT.position.x, F3_TOP, GYM_FRONT.size.x, F3_FEET - F3_TOP).has_point(p):
		return "훈련장"
	var rooms := inn_room_count()
	if rooms > 0 and Rect2(INN_FRONT_X1 - INN_FRONT_W * rooms, F3_TOP, INN_FRONT_W * rooms, F3_FEET - F3_TOP).has_point(p):
		return "여관"
	return ""


# 상점 (12-21 사용자): 가구, 장비, 토벌 재료 for gold, one big buy each ("한번에 확 나가는게 더 재밌다"). Prices 임시.
# 장비 (12-23 사용자 "상점상자는빼고. 골라사게해"): SHOP_GEAR_N pieces out at a time, picked by eye; a bought one's place stays
# empty until [새로 뽑기] (REROLL_FEE), as with the 지원자. 상자 come from 보스 only.
const SHOP_GEAR_N := 6
const SHOP_GEAR_G := [150, 300, 700]      # 하·중·상, × the region's place (초원 1 … 용 5)
const SHOP_GEAR_STAGE_P := [45, 40, 15]   # 하·중·상 %
const SHOP_GEAR_NEW := 0.7                # this many are of the farthest open region, the rest of any open one
var shop_gear := []        # the "key@q" pieces out now, no two alike
var shop_rolled := false   # the first ones have come (free)
const SHOP_MAT_PACK := 10            # 재료 come ten at a time
const SHOP_MAT_RATE := 3             # at this many times their worth, so hunting stays the cheap way


func shop_open() -> bool:
	return inn_room_count() > 0


# What the 상점 sells now: "f:<furniture>", "e:<장비 key@q>", "m:<material>", "g:<기구>".
func shop_items() -> Array:
	var out := FURNITURE.keys().filter(func(k): return furniture_open(k)).map(func(k): return "f:" + k)
	out += shop_gear.map(func(k): return "e:" + k)
	var mats := {}
	for mk in MONSTERS:
		if region_open(MONSTERS[mk]["region"]) and not MONSTERS[mk].has("season"):
			for m in MONSTERS[mk]["loot"]:
				if m != "gem":
					mats[m] = true
	if gym_open():
		out += GYM_GEAR.keys().map(func(k): return "g:" + k)
	return out + MATERIALS.keys().filter(func(m): return mats.has(m)).map(func(m): return "m:" + m)


static func shop_price(item: String) -> int:
	var k := item.substr(2)
	match item.left(2):
		"f:":
			return gold_cost(k)
		"e:":
			return SHOP_GEAR_G[gear_stage(k)] * (gear_grade(k) + 1)
		"m:":
			return int(MATERIALS[k]["price"]) * SHOP_MAT_RATE * SHOP_MAT_PACK
		"g:":
			return train_fee(gym_gain_of([{"key": k}])) * GYM_PRICE_DAYS
	return 0


func shop_buy(item: String) -> bool:
	var g := shop_price(item)
	if game_over or not shop_open() or not item in shop_items() or wallet < g:
		return false
	var k := item.substr(2)
	match item.left(2):
		"f:":
			furniture[k] = int(furniture.get(k, 0)) + 1
		"e:":
			gear_bag[k] = int(gear_bag.get(k, 0)) + 1
			shop_gear.erase(k)
		"m:":
			materials[k] += SHOP_MAT_PACK
		"g:":
			gym_owned[k] = int(gym_owned.get(k, 0)) + 1
	wallet -= g
	_add_extra("상점", -g)
	staff_act["staff_shop"] = STAFF_ACT # hands it over, then bows
	jobs_version += 1
	save_game()
	return true


func _roll_shop_gear() -> void:
	var open := FORGE_REGION_ORDER.filter(func(k): return region_open(k))
	shop_gear = []
	while shop_gear.size() < SHOP_GEAR_N:
		var tier: int = open.size() if randf() < SHOP_GEAR_NEW else randi_range(1, open.size())
		var k := roll_gear(tier, SHOP_GEAR_STAGE_P)
		if not k in shop_gear:
			shop_gear.append(k)
	shop_rolled = true
	jobs_version += 1


func reroll_shop_gear() -> bool: # [새로 뽑기]
	if game_over or not shop_open() or wallet < REROLL_FEE:
		return false
	wallet -= REROLL_FEE
	_add_extra("상점", -REROLL_FEE)
	_roll_shop_gear()
	save_game()
	return true


# ---------- 훈련장 (12-21 사용자): 3층 왼쪽, 직업마다 방 하나. 영구히 세지는 곳 ("영구적으로 수치를 올려주는 무엇인가") ----------
# Pieces bought in 상점 go on a room's 5×5 board; each day one member of that 직업 trains there (priority 1..5 first,
# the same priority by turns), pays the 훈련비 as it starts, can't go out that day, and at the day's close keeps what
# the room's pieces add. Numbers 임시.
const GYM_RANK := 3                 # 길드 C급
const GYM_GEAR := {
	"gym_mat": {"name": "훈련 매트", "hp": 3, "atk": 0},
	"gym_dummy": {"name": "나무 인형", "hp": 0, "atk": 1},
	"gym_treadmill": {"name": "러닝머신", "hp": 6, "atk": 0, "shape": "h2"},
	"gym_weights": {"name": "역기", "hp": 0, "atk": 2, "shape": "h2"},
	"gym_bag": {"name": "샌드백", "hp": 10, "atk": 0, "shape": "v2"},
	"gym_target": {"name": "과녁", "hp": 0, "atk": 3, "shape": "v2"},
}
const GYM_FEE := Vector2i(2, 10)    # 훈련비: G per 체력 · 공격 the day adds
const GYM_PRICE_DAYS := 15          # a piece costs its day's 훈련비 × this
const TRAIN_CAP := Vector2i(200, 20) # most one member gets from training
var gym_rooms := [{"blocks": []}, {"blocks": []}, {"blocks": []}] # ROLES order
var gym_owned := {}                 # pieces bought and not on a board


func gym_open() -> bool:
	return rep_level() >= GYM_RANK


static func gym_shape(key: String) -> Array:
	return FURN_SHAPES[GYM_GEAR[key].get("shape", "1")]


static func gym_fits(blocks: Array, key: String, cell: Vector2i, ignore := -1) -> bool:
	var used := {}
	for i in blocks.size():
		if i != ignore:
			for o in gym_shape(blocks[i]["key"]):
				used[o + Vector2i(blocks[i]["x"], blocks[i]["y"])] = true
	return gym_shape(key).all(func(o): var c: Vector2i = cell + o; return c.x >= 0 and c.x < INN_GRID.x and c.y >= 0 and c.y < INN_GRID.y and not used.has(c))


# Puts an owned piece (or moves block from_i) at cell; whatever is in the way goes back to the owned pile.
func gym_place(r: int, key: String, cell: Vector2i, from_i := -1) -> bool:
	if r < 0 or r >= gym_rooms.size() or not GYM_GEAR.has(key) or not gym_open():
		return false
	var blocks: Array = gym_rooms[r]["blocks"]
	var moving = blocks[from_i] if from_i >= 0 and from_i < blocks.size() else null
	if moving == null and int(gym_owned.get(key, 0)) <= 0:
		return false
	var cells := {}
	for o in gym_shape(key):
		cells[cell + o] = true
	if not cells.keys().all(func(c): return c.x >= 0 and c.x < INN_GRID.x and c.y >= 0 and c.y < INN_GRID.y):
		return false
	for i in range(blocks.size() - 1, -1, -1):
		if blocks[i] != moving and gym_shape(blocks[i]["key"]).any(func(o): return cells.has(o + Vector2i(blocks[i]["x"], blocks[i]["y"]))):
			gym_remove(r, i, false)
	if moving == null:
		gym_owned[key] = int(gym_owned[key]) - 1
		blocks.append({"key": key, "x": cell.x, "y": cell.y})
	else:
		moving["x"] = cell.x
		moving["y"] = cell.y
	save_game()
	return true


func gym_remove(r: int, i: int, save := true) -> void:
	var blocks: Array = gym_rooms[r]["blocks"]
	if i < 0 or i >= blocks.size():
		return
	gym_owned[blocks[i]["key"]] = int(gym_owned.get(blocks[i]["key"], 0)) + 1
	blocks.remove_at(i)
	if save:
		save_game()


static func gym_gain_of(blocks: Array) -> Vector2i: # 체력 · 공격 a day in a room with these pieces
	var g := Vector2i.ZERO
	for b in blocks:
		g += Vector2i(int(GYM_GEAR[b["key"]]["hp"]), int(GYM_GEAR[b["key"]]["atk"]))
	return g


func gym_gain(r: int) -> Vector2i:
	return gym_gain_of(gym_rooms[r]["blocks"])


static func train_fee(g: Vector2i) -> int:
	return g.x * GYM_FEE.x + g.y * GYM_FEE.y


static func trained(m: Dictionary) -> Vector2i:
	var t = m.get("trained", {})
	return Vector2i(int(t.get("hp", 0)), int(t.get("atk", 0))) if t is Dictionary else Vector2i.ZERO


static func train_full(m: Dictionary) -> bool:
	var t := trained(m)
	return t.x >= TRAIN_CAP.x and t.y >= TRAIN_CAP.y


func gym_trainee(r: int) -> Dictionary: # who is in room r today ({} = nobody)
	for m in mercs:
		if m["state"] == "train" and role_of(str(m["sprite"])) == r:
			return m
	return {}


func set_train_prio(m: Dictionary, p: int) -> void:
	m["train_prio"] = clampi(p, 1, 5)


# At the day's close: today's trainees keep what their room adds, and the next of each 직업 goes in.
func _settle_gym() -> void:
	for r in gym_rooms.size():
		var t := gym_trainee(r)
		if not t.is_empty():
			var g := gym_gain(r)
			var had := trained(t)
			t["trained"] = {"hp": mini(had.x + g.x, TRAIN_CAP.x), "atk": mini(had.y + g.y, TRAIN_CAP.y)}
			t["state"] = "idle"
		if not gym_open():
			continue
		var g2 := gym_gain(r)
		var fee := train_fee(g2)
		if g2 == Vector2i.ZERO or wallet < fee:
			continue # no pieces, or no money: nobody trains tomorrow
		var pick := mercs.filter(func(m): return role_of(str(m["sprite"])) == r and bool(m.get("train_on", true)) and not train_full(m) and m["state"] == "idle")
		if pick.is_empty():
			continue
		pick.sort_custom(func(a, b): return int(a.get("train_prio", 3)) > int(b.get("train_prio", 3)) or int(a.get("train_prio", 3)) == int(b.get("train_prio", 3)) and int(a.get("train_last", 0)) < int(b.get("train_last", 0)))
		var m: Dictionary = pick[0]
		wallet -= fee
		_add_extra("훈련비", -fee)
		m["state"] = "train"
		m["train_last"] = day_of(game_time)


# 1층 x of the furniture seller: left of where the rabbit stands by the festival poster.
func shop_x() -> float:
	var ptex: Texture2D = props.get("fest_poster_0")
	return BOARD.position.x - (ptex.get_width() if ptex != null else 40.0) - 44.0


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


# Takes one unit of a displayed product; returns its (discounted) price, or -1 if none.
# A displayed product sells while the guild has any (shelf + warehouse, 2026-12-12 사용자): the porter is only for show.
func take_unit(key: String) -> int:
	var at = null
	for id in slot_ids():
		for b in displays[id]["blocks"]:
			if b["key"] == key:
				if b["units"] > 0:
					_take_one(b)
					return block_price(b)
				if at == null:
					at = b
	if at != null and for_sale(key) > 0:
		_take_one(at)
		return block_price(at)
	return -1


# One unit of this block sold: off the shelf if any are there, else from the warehouse (or made, for a 상품).
func _take_one(b: Dictionary) -> void:
	if b["units"] > 0:
		b["units"] -= 1
		stock[b["key"]] -= 1
	else:
		_spend_one(b["key"])


# One unit leaves the guild: the warehouse first, then the shelves, then (a 상품) made from its materials.
func _spend_one(k: String) -> void:
	if backroom[k] > 0:
		backroom[k] -= 1
		return
	for id in displays:
		for b in displays[id]["blocks"]:
			if b["key"] == k and b["units"] > 0:
				b["units"] -= 1
				stock[k] -= 1
				return
	if made_on_sale(k) and makeable(k) > 0:
		_make_one(k)
	elif bought(k): # bought from the supplier the moment it is used
		wallet -= buy_cost(k)


# 발주 goods (the supplier's: shelf goods and pub supplies) are never stocked ahead (2026-12-14 사용자): each one is
# bought the moment it sells or goes into something, at buy_cost, while the guild can pay. No boxes, no 자동 발주.
static func bought(k: String) -> bool:
	return PRODUCTS.has(k) and not PRODUCTS[k].get("craft", false)


# What one costs from the supplier: shelf goods sell for barely more (2026-12-14 사용자: the money is in made goods,
# so the bounties matter); pub supplies are never sold, their price is what they cost.
static func buy_cost(k: String) -> int:
	var p: int = PRODUCTS[k]["price"]
	return p if PRODUCTS[k]["storage"] == "pub" else maxi(1, p - maxi(1, int(round(p * 0.1))))


# The gold making one takes: CRAFT_RATE of its price (gear too since 12-18: it is sold or worn, not paid for on equip). 가구·행사 부품·보석 have no price: of what goes into them.
static func craft_cost(k: String) -> int:
	var worth := 0
	if PRODUCTS.has(k):
		worth = PRODUCTS[k]["price"]
	elif gem_ok(k):
		worth = int(MATERIALS["gem"]["price"] * pow(GEM_CUT, int(k.get_slice("_", 1))))
	elif FURNITURE.has(k): # 가구 = 상점 (12-21 사용자): one big buy, what it adds to a night's fee × FURN_DAYS
		return ((INN_BASE if FURNITURE[k]["bed"] else 0) + int(FURNITURE[k]["appeal"])) * FURN_DAYS
	else:
		var u: Dictionary = FEST_PARTS[k]
		for m in u["mats"]:
			worth += int(MATERIALS[m]["price"]) * int(u["mats"][m])
		for b in u.get("base", {}):
			worth += int(PRODUCTS[b]["price"]) * int(u["base"][b])
	return maxi(1, int(round(worth * CRAFT_RATE)))


# All the gold one costs the guild: a bought good's price, or the making plus the goods bought for it. What 제작 shows.
static func gold_cost(k: String) -> int:
	if bought(k):
		return buy_cost(k)
	var g := craft_cost(k)
	var base := base_goods(k)
	for b in base:
		g += int(base[b]) * gold_cost(b)
	return g


# The goods (not materials) one takes: bought ones for an upgraded good, the 1차 · 2차 under it (STEP), or a furniture's.
static func base_goods(k: String) -> Dictionary:
	return {STEP[k]: 1} if STEP.has(k) else UPGRADED.get(k, FURNITURE.get(k, FEST_PARTS.get(k, {}))).get("base", {})


static func craft_tier(k: String) -> int: # 1차 · 2차 · 3차 of a good made for the 매대, 0 for everything else
	if STEP.has(k):
		return 1 + craft_tier(STEP[k])
	return 1 if made_on_sale(k) and PRODUCTS[k]["storage"] in ["shelf", "cold", "hot"] else 0


# Kept in the warehouse up to KEEP (12-20), now by its own switch:
# 12-21 사용자: only what its [자동 제작] is on for (6-1, all off at first); the 1..5 priority picks which fills first.
func kept(k: String) -> bool:
	return made_on_sale(k) and bool(craft_settings.get(k, {}).get("auto", false)) and unlocked(k)


# How many may go to a shopper: of a kept good only what is over KEEP - 1 (the next one refills it).
func for_sale(k: String) -> int:
	return int(stock.get(k, 0)) + maxi(0, int(backroom.get(k, 0)) - KEEP + 1) if kept(k) else have_unit(k)


# One at a time, the emptiest first, so they fill together; never out of today's 일급 and 주급.
func _fill_kept() -> void:
	var low := ""
	for k in craft_settings:
		if kept(k) and int(backroom[k]) < KEEP and wallet - gold_cost(k) >= bills_today() and makeable(k) > 0 \
				and (low == "" or int(craft_settings[k]["prio"]) > int(craft_settings[low]["prio"]) \
				or int(craft_settings[k]["prio"]) == int(craft_settings[low]["prio"]) and int(backroom[k]) < int(backroom[low])):
			low = k
	if low != "":
		_make_one(low)
		backroom[low] += 1


# Every made good (상품·물약·장비·접시·인형) is made the moment it is used (2026-12-14 사용자): never ahead, no
# warehouse stock, no craft time; it is there while its materials last. Furniture and poster parts are made at once by hand.
static func made_on_sale(k: String) -> bool:
	return PRODUCTS.has(k) and PRODUCTS[k].get("craft", false) and not PRODUCTS[k].has("gear")


# The gold covers everything in `needs` that has to be bought or made, all together (have_unit only looks at one good at a time).
func _can_pay(needs: Dictionary, held := 0) -> bool:
	var g := 0
	for k in needs:
		if PRODUCTS.has(k):
			g += maxi(0, int(needs[k]) - int(backroom.get(k, 0)) - int(stock.get(k, 0))) * gold_cost(k)
	return g <= wallet - held


static func sale_mats(k: String) -> Dictionary:
	return UPGRADED[k]["mats"] if UPGRADED.has(k) else RECIPES[k]


# How many of a 상품 its materials (and, for an upgraded one, its base goods) make now.
func makeable(k: String) -> int:
	if UPGRADED.has(k) and not k in learned_recipes or STEP.has(k) and not unlocked(k):
		return 0
	var n := 99 # no gold check (12-20 사용자: in the red the guild still trades its way out): a sale pays more than the making
	var mats := sale_mats(k)
	var left := _free_mats(k)
	for m in mats:
		n = mini(n, maxi(int(left[m]), 0) / int(mats[m]))
	var base := base_goods(k)
	for b in base:
		n = mini(n, have_unit(b) / int(base[b]))
	return n


# Materials a good may use: each higher-priority good that can be made keeps one's worth first
# (2026-12-14 사용자: 같이 팔릴 때 우선순위 높은 쪽이 먼저 만들어 팖). All at 3 (the start): nothing is kept.
func _free_mats(k: String) -> Dictionary:
	var left := materials.duplicate()
	var p := int(craft_settings[k]["prio"])
	for h in craft_settings:
		if h == k or int(craft_settings[h]["prio"]) <= p or not made_on_sale(h) or not unlocked(h):
			continue
		var hm := sale_mats(h)
		if hm.keys().all(func(x): return int(materials[x]) >= int(hm[x])):
			for x in hm:
				left[x] = int(left[x]) - int(hm[x])
	return left


func _make_one(k: String) -> void:
	var mats := sale_mats(k)
	for m in mats:
		materials[m] -= int(mats[m])
	wallet -= craft_cost(k)
	var base := base_goods(k)
	for b in base:
		for i in int(base[b]):
			_spend_one(b)
	records["craft"] += 1
	staff_act["staff_smith"] = STAFF_ACT # the smith makes it as it sells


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
			displays[id] = {"blocks": []}
			_bump("slot:" + id)
	_sync_forge_blueprints()
	_recount()


const LAST_ENTRY := 22.0 # no new visitors from here to morning: the guild empties before it shuts at 24:00


# 3층 stands once the inn needs it (the 3층 lab NPCs are gone, 2026-12-13 사용자: 하는 게 없어서).
func has_f3() -> bool:
	return lv("inn") > 0


# 2층 stands from E급 on; a new game starts with 1층 only (2026-12-13 사용자, 퀘스트).
func has_f2() -> bool:
	return quest < 0 or rep_level() >= 1


func roof_top() -> float: # the roof's top edge: over the highest storey there is
	return ROOF3_Y if has_f3() else ROOF_Y if has_f2() else F1_TOP - (F2_TOP - ROOF_Y)


func is_night() -> bool:
	var h := hour_of(game_time)
	return h < 6.0 # shut 00~06 (2026-12-14 사용자: open till 24시)


# One hour's group: by guild rank, +1 by chance from the festival's crowd ads and 방문 relics.
func wave_size() -> int:
	var extra := fest_boost("crowd") - 1.0 + RELIC_BONUS * relic_n("visit")
	return VISIT_WAVE[clampi(rep_level(), 0, VISIT_WAVE.size() - 1)] + (1 if randf() < extra else 0)


# 일급: paid at every day's close for everyone hired (12-20 사용자: "일급인데 왜 주급으로 처리해? 그냥 매일 매일 감소시키면되잖아").
func daily_wages() -> int:
	return mercs.reduce(func(t, m): return t + merc_wage(m), 0)


func weekly_fee() -> int:
	return WEEKLY_FEE[clampi(rep_level(), 0, WEEKLY_FEE.size() - 1)]


func days_until_due() -> int:
	return maxi(1, next_due_day - day_of(game_time))


func bills_today() -> int: # what the coming close takes
	return daily_wages() + (weekly_fee() if days_until_due() <= 1 else 0)


# The money chips, the letter: [text, short of gold] for the 일급, the 주급 and, in the red, the days left until 해산.
func bill_lines() -> Array:
	var out := [["일급 -%dG" % daily_wages(), wallet < daily_wages()],
		["주급 D-%d  -%dG" % [days_until_due(), weekly_fee()], wallet < weekly_fee()]]
	if wallet < 0.0:
		out.append(["해산 D-%d" % (RED_DAYS - red_days), true])
	return out


func _ready() -> void:
	ThemeDB.fallback_font = load("res://art/fonts/Galmuri11.ttf") # Korean pixel font (OFL); browsers have no system fonts
	assert(cost({"base": 20.0, "mult": 1.15, "level": 1}) == 11)
	var bl := [{"key": "scroll", "x": 0, "y": 0}] # scroll takes (0,0)-(1,0)
	var g := Vector2i(3, 4)
	assert(not fits(bl, g, "herb", Vector2i(1, 0)) and fits(bl, g, "herb", Vector2i(2, 0)))
	assert(not fits(bl, g, "tent", Vector2i(2, 0)) and fits(bl, g, "tent", Vector2i(0, 1)) and fits(bl, g, "tent", Vector2i(1, 2), -1, 2)) # L: (0,0)(0,1)(1,1)
	assert(fits(bl, g, "scroll", Vector2i(0, 0), 0)) # moving a block ignores itself
	assert(PRODUCTS.keys().all(func(k): return shape_of(k) == PRODUCTS[k]["shape"])) # shapes start at (0, 0)
	assert(shape_of("tent", 1) == [Vector2i(1, 0), Vector2i(0, 0), Vector2i(0, 1)] and shape_of("tent", 4) == shape_of("tent"))
	assert(find_spot([], Vector2i(1, 3), "rope") == [Vector2i(0, 0), 1]) # a 2-wide good stands up in a 1-wide gap
	assert(not fits([], GRID["shelf"], "torch", Vector2i(0, 2)) and fits([], GRID["shelf"], "torch", Vector2i(0, 3)) and fits([], GRID["shelf"], "tent2", Vector2i(0, 3)))
	assert(craft_station("head_meadow") == "smith" and craft_station("wpn_dragon") == "smith" and craft_station("potion") == "alchemy")
	assert(DISHES.values().all(func(d): return d["needs"].keys().slice(1).all(func(x): return int(d["needs"][x]) == 1)))
	assert(made_on_sale("bouquet") and made_on_sale("potion") and not made_on_sale("head_meadow") and made_on_sale("deco_leaf") and not made_on_sale("herb"))
	assert(PRODUCTS.keys().filter(func(k): return made_on_sale(k)).all(func(k): return RECIPES.has(k) or UPGRADED.has(k)))
	assert(bought("herb") and bought("barley") and not bought("bouquet") and buy_cost("herb") == 1 and buy_cost("tent") == 18 and buy_cost("barley") == 1)
	assert(discounted(10, 30) == 7 and discounted(2, 30) == 1 and discounted(5, 0) == 5)
	assert(route(Vector2(400, STAND_Y), Vector2(420, F2_FEET)).size() == 4 and route(Vector2(420, F2_FEET), Vector2(9, STAND_Y))[-1] == Vector2(9, STAND_Y))
	assert(route(Vector2(10, STAND_Y), Vector2(50, STAND_Y)) == [Vector2(50, STAND_Y)])

	assert(is_equal_approx(party_difficulty({"monster": "slime", "count": 100}), 20.0))
	for rg in FORGE_REGION_ORDER: # 18-1: 맨몸 30%, 일반 장비 한 벌 60%
		assert(is_equal_approx(success_for(region_ref_power(rg, false), rg), 0.3) and is_equal_approx(success_for(region_ref_power(rg, true), rg), 0.6), rg)
	assert(gear_grade("head_mine@12") == 2 and gear_grade("head_meadow") == 0 and gear_kind("head_mine@12") == 1 and gear_stage("head_mine@12") == 2 and gear_kind("wpn_mine@12") == 0 and gear_stage("head_meadow") == 1)
	assert(gear_stats("head_mine@1")["hp"] == 100 and gear_stats("head_mine@1")["atk"] == 0 and gear_stats("head_mine@11")["hp"] == 70 and gear_stats("head_mine@11")["atk"] == 8 and gear_stats("head_mine@2")["hp"] == 125 and gear_stats("head_mine@0")["hp"] == 80)
	assert(merc_wage({"name": "레온"}) == 15 and merc_wage({"name": "볼크"}) == 15 + 12 * 4 + 3 * 6 and hire_cost({"name": "레온"}) == 210)
	var hd := {"mercs": [{"name": "미라", "gear_slots": {"weapon": "wpn_mine_h@2", "head": "head_mine@1"}}, {"name": "레온"}], "gear_bag": {"wpn_mine_m@2": 1}}
	_drop_healers(hd)
	assert(hd["mercs"].size() == 1 and hd["gear_bag"] == {"wpn_mine_m@2": 2, "head_mine@1": 1} and GONE_HEROES.all(func(nm): return _roster_entry(nm).is_empty()))
	var Battle := preload("res://battle.gd")
	for bw in [true, false]: # the fight ends as the job does, and never shows the end early
		var bp: Dictionary = Battle.plan_fight([{"hp": 100, "atk": 10}, {"hp": 120, "atk": 14}], 20, 65, 150.0, bw, 3, 7)
		assert((Battle.party_hp(bp, Battle._blows_by(bp, 150.0)) > 0) == bw and Battle.party_hp(bp, Battle._blows_by(bp, 75.0)) > 0, "battle")
	assert(box_odds("slime") == [0.0, 0.0, 0.0] and is_equal_approx(box_odds("slime_king")[2], 0.03))
	for u in GOOD_USES: # 용도 lists name real 매대 goods, each once
		for k in GOOD_USES[u]:
			assert(is_shelf_good(k) and good_use(k) == u, k)
	var gb := [{"key": "torch", "x": 0, "y": 0}, {"key": "torch2", "x": 0, "y": 0}, {"key": "bread", "x": 0, "y": 0}]
	gb[1]["x"] = block_cells(gb[0]).map(func(c): return c.x).max() + 1
	gb[2]["x"] = block_cells(gb[1]).map(func(c): return c.x).max() + 1
	assert(shelf_groups(gb) == [[0, 1], [2]] and shelf_groups(gb, ["torch2"]) == [[0], [1], [2]] and group_pct(5) == 20)
	var gc := [{"key": "coldflask", "x": 0, "y": 0}, {"key": "ice_statue", "x": 0, "y": 0}, {"key": "rope", "x": 0, "y": 0}]
	gc[1]["x"] = block_cells(gc[0]).map(func(c): return c.x).max() + 1
	gc[2]["x"] = block_cells(gc[1]).map(func(c): return c.x).max() + 1
	assert(shelf_groups(gc, [], "temp") == [[0, 1], [2]] and shelf_groups(gc) == [[0], [1], [2]] and good_temp("rope") == "" and good_use("bread") == "")
	assert(GATES.size() == GRADES.size() - 1 and REGIONS.keys().all(func(r): return ["mid", "deep"].all(func(w): return MONSTERS.values().any(func(md): return md["region"] == r and md.get(w, false)))), "every region has a 중간 and a 보스 for its 문지기")
	assert(GRADE_WINS.size() == GRADES.size() - 1 and BOX_STAGE_P.size() == 3 and ([BOX_TIER_P] + BOX_STAGE_P).all(func(w): return w[0] + w[1] + w[2] == 100))
	assert(gear_key("head_mine", 1, 2) == "head_mine@12" and _gear_v5("head_mine@532") == "head_mine@1")
	assert(party_success([{"hp": 167, "atk": 10}], {"monster": "slime", "count": 100, "guard": true}) < party_success([{"hp": 167, "atk": 10}, {"hp": 167, "atk": 10}], {"monster": "slime", "count": 100, "guard": true}))
	assert(FURNITURE.values().all(func(fu): return fu["mats"].keys().all(func(m): return MATERIALS.has(m)) and fu["base"].keys().all(func(p): return PRODUCTS.has(p))))
	var ib := [{"key": "bed_straw", "x": 0, "y": 0}]
	assert(not inn_fits(ib, "deco_candle", Vector2i(0, 1)) and inn_fits(ib, "deco_candle", Vector2i(4, 0)) and inn_fits([], "deco_bigrug", Vector2i(1, 3)) and not inn_fits([], "deco_bigrug", Vector2i(1, 4)) \
		and inn_fits(ib, "bed_wood", Vector2i(2, 0)) and not inn_fits(ib, "bed_wood", Vector2i(0, 1)) and not inn_fits([], "bed_wood", Vector2i(0, 4))) # 1인실: a bed anywhere it fits
	assert(not inn_fits(ib, "deco_plant", Vector2i(-1, 0)) and not inn_fits(ib, "deco_plant", Vector2i(1, 5)))
	assert(craft_station("bed_straw") == "smith")
	var sb := ["", "", "", "", "", "", "", "", "", "", "stew", "", "", "", "", "", "", "", "mead", "", "", "", "", "", "", ""]
	assert(set_dishes(sb) == ["stew", "mead"] and is_equal_approx(set_synergy(sb), 0.0) and is_equal_approx(set_synergy(["beer", "pudding", "jelly_snack", ""]), SET_REGION_BONUS))
	assert(menu_anchor("side") == 0 and menu_anchor("dessert") == 3 and menu_anchor("food") == 10 and menu_anchor("drink") == 18 and menu_anchor("deco") == MENU_DECO)
	assert(menu_kind("pudding") == "dessert" and menu_kind("stew") == "food" and menu_kind("herb_salad") == "side" and menu_kind("beer") == "drink")
	assert(room_price_of([{"key": "bed_straw", "x": 0, "y": 0}, {"key": "deco_plant", "x": 1, "y": 1}, {"key": "deco_plant", "x": 3, "y": 0}]) == INN_BASE + 5 \
		and room_price_of([{"key": "deco_plant", "x": 3, "y": 0}]) == 0 and room_price_of([{"key": "bed_wood", "x": 4, "y": 3}]) == INN_BASE + 2)
	var wide := [{"key": "bed_straw", "x": 0, "y": 0}, {"key": "bed_straw", "x": 4, "y": 0}, {"key": "deco_table", "x": 1, "y": 2}]
	assert(room_price_of(wide) == 2 * INN_BASE + 1 + 1 + 2)
	assert(furn_cell_ok("deco_table", Vector2i(1, 0)) and furn_cell_ok("deco_table", Vector2i(0, 2)) and furn_cell_ok("deco_wardrobe", Vector2i(2, 3)))
	assert(furn_cell_ok("deco_table", Vector2i(3, 0)) and not furn_cell_ok("deco_table", Vector2i(4, 0)) and not furn_cell_ok("deco_table", Vector2i(1, 5)))
	var f_merc := {"hp": merc_stats(0).x, "atk": merc_stats(0).y}
	assert(merc_power(f_merc) > 5.0 and merc_power(f_merc) < 7.0) # F about 6
	assert(is_equal_approx(job_success({"hp": 167, "atk": 10}, {"monster": "slime", "count": 100, "guard": true}), 2.0 / 3.0)) # power 10 vs 10
	assert(day_of(START_TIME) == 1 and day_of(DAY_LENGTH * 0.99) == 1 and day_of(DAY_LENGTH * 1.01) == 2)
	assert(is_equal_approx(hour_of(DAY_LENGTH * 1.5), 12.0))
	for t in TRADES:
		assert(REGIONS.has(TRADES[t]["region"]) and TRADES[t]["give"].keys().all(func(k): return PRODUCTS.has(k)) and not MONSTERS.has(t) and trade_gold(t) > 0, t)
	assert(trade_gold("tr_meadow_bed") == int(round((PRODUCTS["jelly_candy"]["price"] * 4 + PRODUCTS["herb_tea"]["price"] * 2) * TRADE_GAIN)) and job_title({"monster": "tr_meadow_bed"}) == "초원 마을 교역")
	assert(TRADES.size() == 2 * REGIONS.size() and FURNITURE.values().all(func(fu): return fu["mats"].is_empty() and fu["base"].is_empty()))
	assert(gym_fits([{"key": "gym_treadmill", "x": 0, "y": 0}], "gym_bag", Vector2i(2, 0)) and not gym_fits([{"key": "gym_treadmill", "x": 0, "y": 0}], "gym_bag", Vector2i(1, 0)) \
		and gym_gain_of([{"key": "gym_bag"}, {"key": "gym_target"}]) == Vector2i(10, 3) and train_fee(Vector2i(10, 3)) == 50)
	assert(merc_eff({"hp": 100, "atk": 10, "trained": {"hp": 30, "atk": 2}}).x == 130 + gear_bonus({"hp": 100, "atk": 10})["hp"])
	assert(shop_price("f:bed_straw") == (INN_BASE + 1) * FURN_DAYS and shop_price("e:head_forest@12") == SHOP_GEAR_G[2] * 2 and shop_price("m:jelly") == MATERIALS["jelly"]["price"] * SHOP_MAT_RATE * SHOP_MAT_PACK)
	assert(craft_cost("bed_straw") == (INN_BASE + 1) * FURN_DAYS and gold_cost("deco_statue") == 10 * FURN_DAYS)
	assert(mat_rarity("wildherb") == 0 and mat_rarity("jelly") == 1 and mat_rarity("gem") == 2 and job_rarity("slime_king") == 2 and job_rarity("tr_mine_s") == 2)
	assert(TRADES.values().all(func(t): return t["give"].keys().all(func(k): return made_on_sale(k) and not UPGRADED.has(k) and not UPGRADED.has(STEP.get(k, "")) and not UPGRADED.has(STEP.get(STEP.get(k, ""), "")))), "a 교역 must not need a bought recipe")
	assert(game_hours(DAY_LENGTH) == 24 and game_hours(DAY_LENGTH / 2.0) == 12)
	assert(hunt_haul("slime") == {"wildherb": 8, "jelly": 6} and hunt_haul("slime_king") == {"jelly": 6, "gem": 3})
	var net := {} # 이긴 토벌에서 남는 것(셋이 갔을 때): 늘 남고, 그 지역에서는 보스가 가장 많이 (12-23)
	for mk in MONSTERS:
		if not MONSTERS[mk].has("season"):
			net[mk] = hunt_haul(mk).keys().reduce(func(t, m): return t + hunt_haul(mk)[m] * int(MATERIALS[m]["price"]), 0) - PARTY_MAX * member_fee(mk)
	for mk in net:
		assert(net[mk] > 0 and (not MONSTERS[mk].get("deep", false) or net.keys().all(func(o): return MONSTERS[o]["region"] != MONSTERS[mk]["region"] or net[o] <= net[mk])), mk)
	for sk in STEP: # every chain ends at a 1차 within three steps, and no material comes twice in it (makeable counts each step alone)
		assert(RECIPES.has(sk) and craft_tier(sk) in [2, 3] and PRODUCTS[sk]["price"] > PRODUCTS[STEP[sk]]["price"], sk)
		var seen := sale_mats(sk).keys()
		var at: String = STEP[sk]
		while at != "":
			assert(sale_mats(at).keys().all(func(m): return not m in seen), sk)
			seen += sale_mats(at).keys()
			at = STEP.get(at, "")
	assert(route(Vector2(400, STAND_Y), Vector2(120, F3_FEET)).size() == 6 and route(Vector2(120, F3_FEET), Vector2(9, STAND_Y))[-1] == Vector2(9, STAND_Y))
	assert(route(Vector2(500, F2_FEET), Vector2(120, F3_FEET)) == [Vector2(STAIR2_BOT_X, F2_FEET), Vector2(STAIR2_TOP_X, F3_FEET), Vector2(120, F3_FEET)])
	assert(season_of(1) == 0 and season_of(14) == 0 and season_of(15) == 1 and season_of(57) == 0)
	for fk in FEST_PARTS: # every poster part: real materials, a real seasonal target, its season's good
		var fp: Dictionary = FEST_PARTS[fk]
		assert(fp["mats"].keys().all(func(m): return MATERIALS.has(m)) and fp.get("base", {}).keys().all(func(m): return PRODUCTS.has(m)), fk)
		if fp["part"] == "main":
			var tg: Dictionary = PRODUCTS.get(fp["target"], DISHES.get(fp["target"], MONSTERS.get(fp["target"], {})))
			assert(int(tg.get("season", -1)) == int(fp["season"]), fk)
	assert(fest_now(1) == 0 and fest_now(SEASON_DAYS + 1) == 1 and fest_next_day(season_of(day_of(game_time))) == day_of(game_time))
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
	for r in REGIONS:
		assert(MONSTERS.keys().any(func(m): return MONSTERS[m]["region"] == r), r)
	for k in UPGRADED:
		assert(PRODUCTS.has(k) and PRODUCTS[k].get("craft", false) and REGIONS.has(UPGRADED[k]["region"]))
		assert(UPGRADED[k]["base"].keys().all(func(b): return PRODUCTS.has(b)) and UPGRADED[k]["mats"].keys().all(func(m): return MATERIALS.has(m)))

	assert(gear_grade("wpn_dragon@1") == 4 and gear_stats("wpn_dragon@1")["atk"] == GEAR_STAT["dragon"]["weapon"] and gear_stats("wpn_dragon@2")["price"] == int(round(PRODUCTS["wpn_dragon"]["price"] * 1.25)) and role_weapon("wpn_dragon@2", 1) == "wpn_dragon_a@2")
	for gk in PRODUCTS.keys().filter(func(k): return PRODUCTS[k].has("gear")):
		assert(not RECIPES.has(gk) and gear_stats(gk)["guard"] == PRODUCTS[gk]["region"] and FORGE_REGION_ORDER.find(PRODUCTS[gk]["region"]) + 1 == PRODUCTS[gk]["gear_tier"], gk)
	var tm := {"hp": 100, "atk": 10, "gear_slots": {"weapon": "wpn_mine", "head": "head_mine", "body": "body_snow"}, "plus": {"weapon": 2, "head": 1},
		"gems": {"weapon": "crit_2", "head": "atk_1", "body": "hp_3"}}
	var tb := gear_bonus(tm)
	assert(tb["atk"] == 24 + 2 * FORGE_ATK + GEAR_SET_ATK + 3 and tb["hp"] == 100 + FORGE_HP + 175 + GEAR_SET_HP + 80 and tb["guards"] == {"mine": 2, "snow": 1})
	assert(is_equal_approx(tb["surv"], 0.04) and tb["power"] == {"spd": 5, "hit": 5, "crit": 25})
	assert(is_equal_approx(party_trait([tm], {"monster": "skeleton"}), 25.0 / 30.0) and party_trait([tm, {"hp": 1, "atk": 1}], {"monster": "slime_king"}) == 0.5)
	assert(gear_bonus({"hp": 1, "atk": 1, "gems": {"head": "hp_3"}})["hp"] == 0) # a 보석 works through the piece it sits on
	assert(MON_HAZARD.keys().all(func(k): return MONSTERS.has(k) and HAZARD.has(MON_HAZARD[k])) and MONSTERS.keys().all(func(k): return TRAIT_GEM.has(MON_TRAIT.get(k, ""))))
	assert(is_equal_approx(party_guard([tm, {"hp": 100, "atk": 10}], {"monster": "kobold", "guard": true}), 2.0) and party_guard([tm], {"monster": "slime"}) == 0.0)
	assert(old_piece("body", ["ore", "bone", "ore", "fur", "fur", "scale"]) == "body_mine" and old_piece("head", ["ore", ""]) == "" and old_piece("head", "head_snow") == "head_snow" and old_piece("head", "wpn_snow") == "")
	var rk := {"lv": 11, "hp": 999, "atk": 99}
	_lv_stats(rk)
	assert(rk["hp"] == merc_stats(11).x and rk["atk"] == merc_stats(11).y)
	assert(merc_stats(1) == Vector2i(100, 10) and merc_stats(MERC_LV_MAX).x == int(round(100 * pow(MERC_GROWTH, 6))) and merc_stats(2).x > 100)
	assert(rank_to_lv(0) == 1 and rank_to_lv(MERC_RANKS.size() - 1) == MERC_LV_MAX and merc_exp_need(1) == 15)
	assert(merc_eff({"hp": 990, "atk": 98, "gear_slots": {"weapon": "wpn_dragon", "body": "body_dragon"}}) == Vector2i(HP_MAX, ATK_MAX))
	assert(MERC_ROSTER.all(func(e): return REGIONS.has(e[2]) and MERC_TRAITS.has(e[5]) and not e[0] in TOWNSFOLK and e[0] in REGION_SPRITES[e[2]]))
	assert(MERC_ROSTER.map(func(e): return e[1]).all(func(nm): return MERC_ROSTER.filter(func(e2): return e2[1] == nm).size() == 1)) # unique name per mercenary
	assert(supply_count({"monster": "slime", "count": 20}) == 1)
	assert(HAZARD.keys().all(func(r): return REGIONS.has(r) and PRODUCTS.has(HAZARD[r])))
	assert(is_equal_approx(survival("dragon"), 0.2) and is_equal_approx(survival("dragon", "potion3"), 0.4) and survival("meadow", "potion3") <= 0.95)
	assert(survival("meadow", "", {"hp": 500, "atk": 10}) > survival("meadow", "", {"hp": 100, "atk": 10}) and survival("meadow", "potion3", {"hp": HP_MAX, "atk": 10}) <= 0.95)
	assert(survival("meadow", "") > survival("dragon", "") and survival("dragon", "potion3") > survival("dragon", "") and job_time({"monster": "slime", "count": 40, "stamina": "stamina3"}) < job_time({"monster": "slime", "count": 40}))

	assert(join_rank("shield") == 0 and join_rank("bear") == 2 and join_rank("nobody") == 0 and revive_cost({"sprite": "bear"}) == REVIVE_COST[2])
	for r in REGIONS: # every region brings one of each 직업 when it opens, and has a weapon for each
		assert(REGION_SPRITES[r].size() == ROLES.size() and range(ROLES.size()).all(func(ri): return MERC_ROSTER.any(func(e): return e[2] == r and e[3] == -1 and role_of(e[0]) == ri)), r)
		assert(range(ROLES.size()).all(func(ri): return gear_role(part_key("weapon", FORGE_REGION_ORDER.find(r) + 1, ri)) == ri), r)
	assert(role_weapon("wpn_forest", 0) == "wpn_forest_k" and role_weapon("head_mine", 2) == "head_mine" and role_weapon("", 1) == "" and role_of("bear") == 0 and role_of("wolf") == -1)
	assert(MEMBER_CAP.size() == REP_NEED.size())
	for r in REGIONS: # 12-20: whoever turns up has a 스킬 of their own 직업, and it counts
		for sp in REGION_SPRITES[r]:
			var ap := _applicant("", sp, r)
			assert(SKILLS[ap["skill"]]["role"] == role_of(sp) and skill_dmg(ap) > 0 and merc_wage(ap) > 0 and merc_power(ap) > ap["hp"] * ap["atk"] / POWER_DIV)
	assert(gear_stats("wpn_mine@21")["mag"] > 0 and gear_stats("head_mine@21")["mag"] > 0 and gear_stats("head_mine@11")["mag"] == 0)
	assert(craft_cost("herb_pouch") == 5 and gold_cost("salve") == 4 and craft_cost("hit_1") == 12 and craft_cost("hit_3") == 48)
	assert(craft_cost("head_meadow") == 3 and recipe_gold_cost("salve") == 200 and recipe_gold_cost("tent2") == 1200)
	assert(PRODUCTS.keys().filter(func(k): return made_on_sale(k)).all(func(k): return gold_cost(k) <= discounted(PRODUCTS[k]["price"], DISCOUNTS[-1]))) # never sold under cost
	assert(GUILD_RANKS.size() == REP_NEED.size() and DAY_GOALS.size() == REP_NEED.size() and UPGRADE_REP.values().all(func(l): return l < REP_NEED.size()))
	for k in UPGRADE_REP:
		assert(upgrades.has(k))
		if k in UPGRADE_PARENT: # a child never opens before its parent
			assert(UPGRADE_REP[k] >= UPGRADE_REP.get(UPGRADE_PARENT[k], 0), k)
	assert(rep_level_of(0) == 0 and rep_level_of(10) == 1 and rep_level_of(114) == 3 and rep_level_of(169) == 4 and rep_level_of(999) == 5)
	assert(dish_main("stew") == "meat" and dish_default_slots("stew") == ["wildherb", "herb", "bread"] and ingredient_appeal("scale") == 16 and ingredient_appeal("barley") == 1)
	assert(MONSTERS.keys().all(func(m): return RELIC_KINDS.has(RELICS.get(m, "")) and JOB_STORY.has(m)))
	for k in DISHES:
		assert((MATERIALS.has(dish_main(k)) or k == "beer") and DISHES[k]["needs"].keys().all(func(x): return MATERIALS.has(x) or PRODUCTS.has(x)) and REGIONS.has(DISHES[k]["region"]))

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
	menu_board.clear()
	menu_board.resize(MENU_DECO + 1)
	menu_board.fill("")
	menu_sets = [{"board": menu_board, "on": true}]
	menu_cur = 0
	_pad_sets()
	posters = [empty_poster(), empty_poster(), empty_poster(), empty_poster()]
	for k in PRODUCTS:
		order_settings[k] = {"auto": true, "target": 10} # only unlocked goods get ordered
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST # crisp pixel art
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED # building tiles are drawn tiled
	for n in ["wall_stone", "wall_wood", "wall_shop", "wall_pub", "wall_inn", "wainscot", "floor_planks", "slab", "roof", "post", "door_frame", "grass",
			"tree", "bush", "fence", "lamp_post"]:
		building[n] = load("res://art/building/%s.png" % n)
		assert(building[n] != null, "missing art/building/%s.png" % n)
	for n in ["wall_hall", "wall_forge", "street", "door_open", "door_closed"]: # optional: older art stands in until they exist
		if ResourceLoader.exists("res://art/building/%s.png" % n):
			building[n] = load("res://art/building/%s.png" % n)
	var names: Array = TOWNSFOLK + STAFF_SPRITES
	for n in names:
		sprites[n] = load("res://art/%s.png" % n)
		assert(sprites[n] != null, "missing art/%s.png" % n)
	for n in ["staff_board", "staff_fest", "staff_inn", "staff_shop", "staff_gym"]: # owl board keeper, rabbit festival promoter, sheep innkeeper, furniture seller: drawn once the picture is in
		if ResourceLoader.exists("res://art/%s.png" % n):
			sprites[n] = load("res://art/%s.png" % n)
	if ResourceLoader.exists("res://art/npc_researcher.png"):
		sprites["npc_researcher"] = load("res://art/npc_researcher.png")
	for e in MERC_ROSTER: # a mercenary whose picture is not drawn yet waits to join
		if ResourceLoader.exists("res://art/%s.png" % e[0]):
			sprites[e[0]] = load("res://art/%s.png" % e[0])
	if ResourceLoader.exists("res://art/inspector.png"):
		sprites["inspector"] = load("res://art/inspector.png")
	for n in ["desk", "shelf", "cabinet_mana", "chest_ice", "rack_weapon", "stairs", "crate", "sack", "anvil",
			"workbench", "lantern", "window"]:
		props[n] = load("res://art/props/%s.png" % n)
	for se in SEASON_KEYS: # each season its own painting (2026-12-13 사용자); the plain ones stand in when missing
		for n in ["backdrop", "grass", "tree"]:
			if ResourceLoader.exists("res://art/building/%s_%s.png" % [n, se]):
				building["%s_%s" % [n, se]] = load("res://art/building/%s_%s.png" % [n, se])
	for n in ["backdrop", "cloud"] + REGIONS.keys().map(func(k): return "backdrop_" + k) + REGIONS.keys().map(func(k): return "ground_" + k): # optional painted background
		if ResourceLoader.exists("res://art/building/%s.png" % n):
			building[n] = load("res://art/building/%s.png" % n)
	for n in ["wanted_board", "poster", "dungeon_gate", "portal", "barrel", "bar", "stove", "pub_table", "pub_table_1", "pub_table_2", "pub_table_3", "pub_table_4",
			"forge_display", "shelf_cold", "shelf_hot"]: # optional: drawn with plain shapes when missing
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
	for k in ["gold", "member", "up", "bounty", "box", "cart", "star", "clock", "fail", "ok", "rank_F", "rank_E", "rank_D", "rank_C", "rank_B", "rank_A", "moon", "weather_sun", "weather_rain", "weather_heat", "weather_wind", "weather_snow", "event_flower", "event_rainpub", "event_heat", "event_harvest", "event_firstsnow", "event_surge", "event_festival", "event_caravan", "token", "mug", "shelf", "upg_pub", "ghost", "campfire", "trophy_shop", "trophy_pub", "trophy_dish", "trophy_craft", "trophy_inn", "trophy_rank", "medal_1", "medal_2", "medal_3", "season_0", "season_1", "season_2", "season_3", "gbox_0", "gbox_1", "gbox_2"]:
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
	for k in FURNITURE.keys() + FEST_PARTS.keys():
		if ResourceLoader.exists("res://art/items/%s.png" % k):
			props["item_" + k] = load("res://art/items/%s.png" % k)
		if ResourceLoader.exists("res://art/props/%s.png" % k):
			props["furn_" + k] = load("res://art/props/%s.png" % k)
			if ResourceLoader.exists("res://art/props/%s_end.png" % k):
				props["furn_" + k + "_end"] = load("res://art/props/%s_end.png" % k)
	for t in TRADES: # a trade poster shows its region's trade parcel (2026-12-13 사용자: 받는 물건 대신 지역별 교역 아이콘)
		var tp := "res://art/ui/trade_%s.png" % TRADES[t]["region"]
		if ResourceLoader.exists(tp):
			props["face_" + t] = load(tp)
			props["mon_" + t] = props["face_" + t]

	if ResourceLoader.exists("res://art/building/gym_front.png"):
		props["gym_front"] = load("res://art/building/gym_front.png")
	if ResourceLoader.exists("res://art/building/inn_front.png"):
		props["inn_front"] = load("res://art/building/inn_front.png")
	for i in 4: # the season's festival poster on the shop wall, left of the wanted board (2026-12-13 사용자)
		if ResourceLoader.exists("res://art/props/fest_poster_%d.png" % i):
			props["fest_poster_%d" % i] = load("res://art/props/fest_poster_%d.png" % i)
	for i in 3: # one look per room, so the doors read apart (2026-12-12 사용자)
		if ResourceLoader.exists("res://art/building/inn_front_%d.png" % (i + 1)):
			props["inn_front_%d" % (i + 1)] = load("res://art/building/inn_front_%d.png" % (i + 1))
	assert(slot_kind("fridge1") == "fridge")
	assert(not kept("jelly_candy")) # [자동 제작] starts off for everything
	assert(fest_part_gone("fad_bouquet") and not fest_part_gone("fad_cocoa") and not fest_part_gone("fad_flower_sprite"))
	load_game()
	_sync_rank_gifts()
	_sync_displays()
	_check_roster() # new game: the founders; older saves: whoever their regions have earned
	if today.is_empty():
		_start_day()
	_build_backdrop()
	_build_ui()
	if WEB:
		get_viewport().size_changed.connect(_fit_screen)
		_fit_screen()
	else:
		var cfg := ConfigFile.new()
		cfg.load(VIEW_CFG)
		set_view_scale(float(cfg.get_value("view", "scale", 1.0)))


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
	for bl in bill_lines():
		list.append(["gold", bl[0], Color(1, 0.4, 0.35) if bl[1] else Color(0.95, 0.8, 0.35), "letter"])
	var fresh := job_offers.filter(func(o): return o.get("new", false)) # hunts stay on the map: only unseen ones are news
	if not fresh.is_empty() and not quest_hides_jobs():
		list.append(["wanted", "새 의뢰 %d" % fresh.size(), Color(0.95, 0.8, 0.35), "의뢰"])
	if not jobs.is_empty():
		list.append(["tab_post", "의뢰 %d" % jobs.size(), Color(0.7, 0.6, 0.45), "의뢰"])
	if receipts_unread > 0:
		list.append(["tab_receipt", "영수증 %d" % receipts_unread, Color(0.95, 0.8, 0.35), "영수증"])
	if reports_unread > 0: # 의뢰 보고서 (2026-12-18 사용자)
		list.append(["tab_post", "보고서 %d" % reports_unread, Color(0.95, 0.8, 0.35), "의뢰"]) # 보고서 탭은 없어지고 의뢰 [보고서] 버튼으로 (12-21)
	if box_count() > 0: # 장비 상자 waiting to be opened (12-19 사용자 "하단 허드에도")
		list.append(["gbox_%d" % boxes.keys().map(func(k): return int(k.get_slice("@", 1))).max(), "상자 %d" % box_count(), Color(0.95, 0.8, 0.35), "상자"])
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
	if act == "부활": # 길드원 탭의 [길드원]: 쓰러진 사람이 흐리게, 골라서 부활
		act = "길드원"
		panel._store_go("길드원", "merc")
		panel.merc_page = "merc"
	if act == "상자": # 길드원 탭 [장비]의 [상자]
		act = "길드원"
		panel._store_go("길드원", "merc")
		panel.merc_page = "gear"
		panel.gear_view = "box"
	for i in panel.tabs.get_tab_count():
		if panel.tabs.get_tab_title(i) == act:
			panel.tabs.current_tab = i
	panel.refresh()
	_update_passthrough()


# What one 승급 condition shows, have/need: "C/B", "820/600", "92%/90%".
func audit_amount(k: String) -> String:
	var need_all: Dictionary = AUDIT_NEED[rep_level() + 1]
	var need: int = need_all[k]
	if REGIONS.has(k):
		return "%s/%s" % [GRADES[region_grade(k)] if region_open(k) else "-", GRADES[mini(need, GRADES.size() - 1)]]
	return "%d/%d" % [int(audit.get(k, 0)), need]


const AUDIT_ICONS := {"gold": "gold", "sold": "shelf", "pub": "mug", "meadow": "region_meadow", "forest": "region_forest", "mine": "region_mine", "dragon": "region_dragon"}
var rank_card: Control # the 승급 card: opens from the guild name or its "?", any tap closes it


func _card_pic(k: String, side: float) -> TextureRect:
	var ic := TextureRect.new()
	ic.texture = _ui_tex(k)
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ic.custom_minimum_size = Vector2(side, side)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return ic


func _card_label(text: String, size: int, col: Color) -> Label:
	var lb := Label.new()
	lb.text = text
	lb.add_theme_font_size_override("font_size", size)
	lb.add_theme_color_override("font_color", col)
	lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return lb


# The 승급 card (2026-12-14 사용자): the rank now and next, how many conditions are met, then each one.
func show_rank_card() -> void:
	if rank_card != null:
		rank_card.queue_free()
	var cover := Button.new() # the whole strip: a tap anywhere closes the card
	cover.flat = true
	cover.position = Vector2(0, STRIP_TOP)
	cover.size = Vector2(W, H - STRIP_TOP)
	cover.add_theme_stylebox_override("normal", StyleBoxFlat.new())
	(cover.get_theme_stylebox("normal") as StyleBoxFlat).bg_color = Color(0, 0, 0, 0.35)
	for st in ["hover", "pressed", "focus"]:
		cover.add_theme_stylebox_override(st, cover.get_theme_stylebox("normal"))
	cover.pressed.connect(func(): cover.queue_free(); rank_card = null)
	add_child(cover)
	rank_card = cover
	var gold := Color(0.95, 0.8, 0.35)
	var green := Color(0.6, 0.95, 0.6)
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.custom_minimum_size = Vector2(320, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.07, 0.06, 0.97)
	sb.border_color = gold
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(12)
	card.add_theme_stylebox_override("panel", sb)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	var lv := rep_level()
	var top := lv >= GUILD_RANKS.size() - 1
	var p := {} if top else audit_progress()
	# head: just the emblem and the rank now (2026-12-14 사용자: no name, next rank, count, bar or footnote)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("separation", 8)
	head.add_child(_card_pic("rank_" + rank_name(), 28))
	head.add_child(_card_label("길드 %s급" % rank_name(), 14, gold))
	box.add_child(head)
	if top:
		box.add_child(_card_label("최고 등급", 13, green))
	elif p.is_empty():
		box.add_child(_card_label("첫 마감(아침 6시)에 E급", 12, Color(0.9, 0.9, 0.9)))
	else:
		var grid := GridContainer.new()
		grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 16)
		grid.add_theme_constant_override("v_separation", 4)
		for it in panel.AUDIT_ITEMS:
			if not p.has(it[0]):
				continue
			var ok: bool = p[it[0]] >= 1.0
			var line := HBoxContainer.new()
			line.mouse_filter = Control.MOUSE_FILTER_IGNORE
			line.add_theme_constant_override("separation", 5)
			line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			line.add_child(_card_pic(AUDIT_ICONS.get(it[0], "star"), 16))
			var nm := _card_label(it[1], 12, Color(0.9, 0.9, 0.9))
			nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			line.add_child(nm)
			line.add_child(_card_label(audit_amount(it[0]), 12, green if ok else Color(0.9, 0.9, 0.9)))
			var mark := _card_pic("ok", 12)
			mark.modulate = Color.WHITE if ok else Color(1, 1, 1, 0)
			line.add_child(mark)
			grid.add_child(line)
		box.add_child(grid)
	cover.add_child(card)
	card.reset_size()
	card.position = (cover.size - card.size) / 2.0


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
	var short := wallet < bills_today()
	var rows := [["rank_" + rank_name(), guild_name, ink]] + bill_lines().map(func(bl): return ["clock", bl[0], Color(0.75, 0.2, 0.15) if bl[1] else ink]) + [
		["gold", "%dG" % wallet, Color(0.75, 0.2, 0.15) if short else Color(0.2, 0.45, 0.2)]]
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
		1: # the running research ends now
			if not researching.is_empty():
				researching["t"] = 0.0
		2: # every research at its top level
			for k in RESEARCH:
				research_lv[k] = research_max(k)
			researching = {}
			for k in FEST_PARTS: # 행사 부품 제작법 too
				fest_known[k] = true
			for u in upgrades: # 길드 관리 too
				upgrades[u]["level"] = upgrades[u]["max"]
			_pad_sets()
			for k in GYM_GEAR: # 훈련장 기구 to try (12-21 사용자)
				gym_owned[k] = int(gym_owned.get(k, 0)) + 3
			for r in REGIONS: # every region open, at S with its deep area (2026-12-12 사용자: "최고로 보고 싶어")
				if not r in unlocked_regions:
					unlocked_regions.append(r)
				region_progress[r]["grade"] = GRADES.size() - 1
				region_progress[r]["pct"] = 100.0
				if not r in deep_regions:
					deep_regions.append(r)
			grade_version += 1
			_check_roster()
			_sync_displays()
		3: # jump to just before 24:00, so today closes with its receipt
			var next_open := (day_of(game_time) + DAY_START_HOUR / 24.0) * DAY_LENGTH
			game_time = next_open - 0.01
		4: Engine.time_scale = 5.0 if Engine.time_scale == 1.0 else 1.0
		5: # every block full, and at least 100 of everything there is: goods, 데코, potions, gear, materials, furniture
			for d in displays.values():
				for b in d["blocks"]:
					b["units"] = block_cap(b["key"])
			for k in PRODUCTS:
				backroom[k] = maxi(int(backroom[k]), 100)
			for k in MATERIALS:
				materials[k] = maxi(int(materials[k]), 100)
			for k in FURNITURE.keys() + FEST_PARTS.keys():
				furniture[k] = maxi(int(furniture.get(k, 0)), 100)
			_recount()
		6: # every guild member at the top level, with the growth each level brings
			for m in mercs:
				m["lv"] = MERC_LV_MAX
				_lv_stats(m)
				m["exp"] = 0
				if not m.get("revealed", true):
					_reveal(m)
	popups.append({"text": "치트: " + CHEATS[id], "pos": Vector2(320, 470), "t": 1.5})
	save_game()


# Browser (phone) build: the guild sits at the bottom of a taller screen and the panel takes the space above it.
func _fit_screen() -> void:
	extra_h = maxf(get_viewport_rect().size.y - H, 0.0)
	_place_layout()
	panel.visible = true


# extra_h above 0: room above the layout (browser); below 0: the screen is too short, the panel gets shorter.
func _place_layout() -> void:
	position.y = extra_h
	panel.position = Vector2(10, 10 - extra_h)
	panel.size = Vector2(W - 20, STRIP_TOP - 16 + extra_h)
	queue_redraw()


const VIEW_CFG := "user://fx.cfg"
const VIEW_SCALES := [1.0, 1.5, 2.0] # 화면 배율 (2026-12-14 사용자: 3배는 너무 커서 1·1.5·2배)
var view_scale := 1.0


func view_scale_fits(s: float) -> bool: # the window's width fits the screen
	return W * s <= DisplayServer.screen_get_usable_rect(get_window().current_screen).size.x or s <= 1.0


func set_view_scale(s: float) -> void:
	if WEB:
		return
	view_scale = 1.0
	for v in VIEW_SCALES: # the nearest allowed one that fits (old saves had 3)
		if v <= s and view_scale_fits(v):
			view_scale = v
	var win := get_window()
	var usable := DisplayServer.screen_get_usable_rect(win.current_screen)
	var h := maxi(mini(int(H * view_scale), usable.size.y), int(H)) # too tall: the panel above the strip shrinks
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	win.content_scale_factor = view_scale
	win.size = Vector2i(int(W * view_scale), h)
	win.position = Vector2i(maxi(usable.position.x, usable.end.x - win.size.x - 16), usable.end.y - h) # bottom-right, just above the taskbar
	extra_h = float(h) / view_scale - H
	_place_layout()
	_update_passthrough()
	var cfg := ConfigFile.new()
	cfg.load(VIEW_CFG)
	cfg.set_value("view", "scale", view_scale)
	cfg.save(VIEW_CFG)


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
	for i in pts.size(): # layout -> window pixels
		pts[i] = (pts[i] + Vector2(0, extra_h)) * view_scale
	DisplayServer.window_set_mouse_passthrough(pts, get_window().get_window_id())


# 연구·업그레이드·지역·행사 부품은 골드 (2026-12-20 사용자: 명예 없앰). What costs 0 can be had with the wallet below zero too.
func can_pay(c: float) -> bool:
	return c <= 0.0 or wallet >= c


func buy(key: String) -> void:
	var u: Dictionary = upgrades[key]
	var c := cost(u)
	if game_over or key in RANK_GIFTS or not can_pay(c) or u["level"] >= u["max"] or (key in UPGRADE_PARENT and lv(UPGRADE_PARENT[key]) == 0) 			or not upgrade_open(key):
		return
	wallet -= c
	u["level"] += 1
	_bump("upg:" + key)
	_pad_sets()
	_sync_displays() # storage upgrades add display slots
	save_game()


func order(key: String) -> void:
	var c: int = PRODUCTS[key]["box_cost"]
	if game_over or not unlocked(key) or wallet < c:
		return
	wallet -= c
	backroom[key] += PRODUCTS[key]["box_qty"] # no delivery wait: the box lands by the porter, who shelves it
	_pop("item_" + key, "+%d" % PRODUCTS[key]["box_qty"], Vector2(STOCKER_HOME - 20, F1_TOP + 20))
	save_game()


# Processes up to n items for the visitor at this desk; returns how many were done.
# Paid on the spot, the moment goods come off the display, like a pint upstairs (2026-12-12 사용자): no queue at the desk.
func _pay(c: Dictionary) -> void:
	staff_act["staff_clerk"] = STAFF_ACT # the clerk cheers, then bows
	var total := 0
	for item in c["items"]:
		total += item["price"]
		var e: Array = today["sold"].get(item["key"], [0, 0])
		today["sold"][item["key"]] = [e[0] + 1, e[1] + item["price"]]
		sold_total[item["key"]] = int(sold_total.get(item["key"], 0)) + 1
		_merc_use(c, item["price"])
		_equip(c, item["key"])
		audit["sold"] += 1
		records["sold"] += 1
		var a: Array = sold_all.get(item["key"], [0, 0])
		sold_all[item["key"]] = [a[0] + 1, a[1] + item["price"]]
	wallet += total
	stats["sales"] += total
	if not c.get("paid", false):
		stats["served"] += 1
	c["paid"] = true
	popups.append({"text": "+%dG" % total, "pos": Vector2(c["x"], c.get("y", STAND_Y) - HERO_H - 8), "t": 1.2})
	c["items"] = [] # paid for: they are not shelf goods any more


# Done shopping: visiting guild members check the 2F forge for assembled gear upgrades, then leave.
func _after_shop(c: Dictionary) -> void:
	if c.get("merc", -1) >= 0:
		pass # 장비 지급 없음 (12-18: gear drops from hunts, worn by hand)
	_leave(c)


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
	if game_over or region_open(key) or not region_ready(key) or not can_pay(r["unlock"]):
		return
	wallet -= r["unlock"]
	unlocked_regions.append(key)
	region_day[key] = day_of(game_time)
	_check_roster()
	_pop("ui_up", "!", Vector2(320, 470), 2.0)
	save_game()


# Progress % one finished job adds at a grade: 3 average jobs fill D, then 4.5, 6, 7.5 (fewer visitors since CROWD, so each job counts more); big jobs count more.
# region pace (2026-12-12 사용자: 초원 A급 7일, 어둠의 숲 A급 14일, each region opens at the one before's A)
# 지역 티어 = 성공 횟수 (12-19 사용자: "의뢰성공횟수로 지역 티어 올랐으면", "횟수 더늘려 지금은 너무 쉬워"): D→C, C→B, B→A, A→S. 임시
const GRADE_WINS := [10, 25, 50, 100]

# 문지기 (12-23 사용자 50-1): on top of the 횟수, a grade needs its 문지기 beaten: C→B the 중간, B→A the 보스, A→S the 보스 ×3.
# What a losing party took off it stays off (region_progress "left", 0..1), so the next one goes on from there: no time limit.
const GATES := [["", 0], ["mid", 1], ["deep", 1], ["deep", 3]] # by grade: [which of the region's monsters, how many times]
const GATE_HIT := 0.8 # a losing party takes about this × its 성공률 of what is left (임시): the stronger, the more
const GATE_HIT_MIN := 0.05


func gate_need(region: String) -> int: # times its 문지기 has still to fall for the next grade
	var p: Dictionary = region_progress[region]
	return 0 if p["grade"] >= GATES.size() else maxi(0, GATES[p["grade"]][1] - int(p.get("gate", 0)))


func is_gate(m: String) -> bool:
	if not MONSTERS.has(m):
		return false
	var r: String = MONSTERS[m]["region"]
	return gate_need(r) > 0 and MONSTERS[m].get(GATES[region_grade(r)][0], false)


func gate_left(m: String) -> float: # the share of its 체력 it still has
	return float(region_progress[MONSTERS[m]["region"]].get("left", 1.0)) if is_gate(m) else 1.0


func _gate_end(j: Dictionary, won: bool) -> void:
	if not is_gate(j["monster"]):
		return
	var p: Dictionary = region_progress[job_region(j)]
	if won:
		p["gate"] = int(p.get("gate", 0)) + 1
		p["left"] = 1.0
	elif j.has("fall"):
		p["left"] = clampf(minf(gate_left(j["monster"]), float(j["hp0"]) * (1.0 - float(j["fall"]))), 0.02, 1.0)


func _add_progress(key: String) -> void: # one more success there
	var p: Dictionary = region_progress[key]
	if p["grade"] >= GRADES.size() - 1: # S is the top: its jobs keep coming, the region stays as it is
		p["pct"] = 100.0
		return
	p["n"] = mini(int(p.get("n", 0)) + 1, GRADE_WINS[p["grade"]])
	p["pct"] = 100.0 * p["n"] / GRADE_WINS[p["grade"]]


# Regions whose bar is full go up a grade at 06:00, with the guild's 승급 (2026-12-13 사용자: 즉시 말고 아침에).
func _grade_up_regions() -> void:
	for key in region_progress:
		var p: Dictionary = region_progress[key]
		if p["grade"] < GRADES.size() - 1 and p["pct"] >= 100.0 and gate_need(key) == 0:
			_region_up(key)


func _region_up(key: String) -> void:
	var p: Dictionary = region_progress[key]
	p["grade"] += 1
	p["pct"] = 0.0
	p["n"] = 0
	p["gate"] = 0
	p["left"] = 1.0
	grade_version += 1
	last_grade_up = {"region": key, "grade": p["grade"]}
	_check_roster()
	_celebrate(GRADES[p["grade"]], "", "ui_star")
	if p["grade"] >= DEEP_GRADE and not key in deep_regions:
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


# A new day: roll its weather from the season and sync seasonal festival hunts.
func _roll_day() -> void:
	var d := day_of(game_time)
	weather_day = d
	weather = weighted_pick(SEASON_WEATHER[season_of(d)], randf())
	_sync_fest_hunts()
	save_game()


# ---------- seasons and festivals (2026-12-12 사용자) ----------
# Every season has its own job and goods (bought / gone out on only then), and its festival runs the whole season
# (2026-12-15 사용자: D-n 기간 없음, 그 계절이 되면 적용). How it is held is a poster the player decorates on the
# 진열 [행사] board (2026-12-13 사용자): a ribbon (just a decoration now), two ads (that season good or dish sells dearer), decorations.
const YEAR_DAYS := 56
const FESTS := [{"name": "꽃축제"}, {"name": "여름밤 축제"}, {"name": "수확제"}, {"name": "등불제"}]
const SEASON_REGION := ["meadow", "forest", "mine", "snow"] # whose seasonal material the season's parts are made of
const FEST_AD := 0.3     # the main ad's good or dish: price +30 %
const FEST_DECO := 0.03  # each decoration: its boost +3 %
# Poster parts, made by hand on the alchemist's line, kept in the furniture pile until placed. part: band / main / deco.
# main "target" = the season good or dish advertised; deco "boost" = crowd (shop visitors), pub (pub guests), dish (food price), inn (inn fee).
const FEST_PARTS := {
	"fband_1": {"name": "행사 띠", "part": "band", "boost": "crowd", "mats": {"pelt": 1}}, # the top row's one decoration (2026-12-15 사용자)
	# hunt ads open the season monster's job; made of its region's plain loot (the season materials come only from those hunts)
	"fad_flower_sprite": {"name": "꽃 정령 토벌 광고", "part": "main", "season": 0, "target": "flower_sprite", "mats": {"jelly": 2, "fur": 1}},
	"fad_firefly": {"name": "반딧불 정령 토벌 광고", "part": "main", "season": 1, "target": "firefly", "mats": {"silk": 1, "meat": 1}},
	"fad_giant_shroom": {"name": "거대 버섯 토벌 광고", "part": "main", "season": 2, "target": "giant_shroom", "mats": {"mushroom": 2, "ore": 1}},
	"fad_snow_golem": {"name": "눈 골렘 토벌 광고", "part": "main", "season": 3, "target": "snow_golem", "mats": {"ice": 2, "jelly": 1}},
	"fad_bouquet": {"name": "꽃다발 광고", "part": "main", "season": 0, "target": "bouquet", "mats": {"petal": 3}},
	"fad_flowertea": {"name": "꽃차 광고", "part": "main", "season": 0, "target": "flowertea", "mats": {"petal": 2}, "base": {"water": 1}},
	"fad_lantern": {"name": "반딧불 등 광고", "part": "main", "season": 1, "target": "lantern", "mats": {"firefly_dust": 3}},
	"fad_ade": {"name": "반딧불 에이드 광고", "part": "main", "season": 1, "target": "firefly_ade", "mats": {"firefly_dust": 2}, "base": {"water": 1}},
	"fad_basket": {"name": "버섯 바구니 광고", "part": "main", "season": 2, "target": "shroom_basket", "mats": {"autumn_shroom": 3}},
	"fad_hotpot": {"name": "버섯 전골 광고", "part": "main", "season": 2, "target": "hotpot", "mats": {"autumn_shroom": 2, "meat": 1}},
	"fad_cloak": {"name": "겨울 망토 광고", "part": "main", "season": 3, "target": "cloak", "mats": {"snowflake": 3}},
	"fad_cocoa": {"name": "코코아 광고", "part": "main", "season": 3, "target": "cocoa", "mats": {"snowflake": 2}, "base": {"milk": 1}},
	"fdeco_wreath": {"name": "꽃 화환", "part": "deco", "season": 0, "boost": "crowd", "mats": {"petal": 2}},
	"fdeco_ribbon": {"name": "나비 리본", "part": "deco", "season": 0, "boost": "pub", "mats": {"petal": 1}},
	"fdeco_balloon": {"name": "반딧불 풍선", "part": "deco", "season": 1, "boost": "crowd", "mats": {"firefly_dust": 1}},
	"fdeco_paperlamp": {"name": "여름 등롱", "part": "deco", "season": 1, "boost": "pub", "mats": {"firefly_dust": 2}},
	"fdeco_leaves": {"name": "낙엽 화환", "part": "deco", "season": 2, "boost": "crowd", "mats": {"autumn_shroom": 1}},
	"fdeco_scarecrow": {"name": "허수아비", "part": "deco", "season": 2, "boost": "dish", "mats": {"autumn_shroom": 2}},
	"fdeco_snowflake": {"name": "눈꽃 장식", "part": "deco", "season": 3, "boost": "crowd", "mats": {"snowflake": 1}},
	"fdeco_candle": {"name": "촛불 화환", "part": "deco", "season": 3, "boost": "inn", "mats": {"snowflake": 2}},
}
# The 4×4 board (2026-12-13 사용자): top row = the ribbon, rows 1-2 = two ads (2×2 each, left x 0, right x 2), bottom row = decorations.
const POSTER_AD_CELLS := [Vector2i(0, 1), Vector2i(2, 1)] # each ad's top-left cell
const POSTER_DECO_CELLS := [Vector2i(0, 3), Vector2i(1, 3), Vector2i(2, 3), Vector2i(3, 3)]
var posters := [] # per season {band, ads: [2 keys or ""], deco: [4 keys or ""]}; parts are used up when its festival ends (saved)


static func empty_poster() -> Dictionary:
	return {"band": "", "ads": ["", ""], "deco": ["", "", "", ""]}


# Poster parts open with the workshop; a season's own parts once its material's region is open.
# An ad for something put away (계절 상품, 12-20): not made, not in 연구 (12-21 사용자 "연구에서 안나오게한것들 가려줘").
static func fest_part_gone(key: String) -> bool:
	return PRODUCTS.has(str(FEST_PARTS[key].get("target", ""))) and PRODUCTS[FEST_PARTS[key]["target"]].has("season")


func fest_part_open(key: String) -> bool:
	var fp: Dictionary = FEST_PARTS[key]
	if fest_part_gone(key):
		return false
	return lv("workshop") > 0 and fest_known.has(key) and (not fp.has("season") or region_open(SEASON_REGION[int(fp["season"])]))


# 행사 부품 제작법 (2026-12-14 사용자): learned in 연구 [행사] for gold from a guild rank; 띠 D-1 comes free.
# The season materials they are made of hold the rest back.
const FEST_COST := [30, 100, 200, 400] # 골드 by rank F E D C (임시)
var fest_known := {"fband_1": true}


static func fest_rank(k: String) -> int:
	var fp: Dictionary = FEST_PARTS[k]
	match fp["part"]:
		"band": return 0
		"main": return 0 if MONSTERS.has(fp["target"]) else 1 if PRODUCTS.has(fp["target"]) else 2 # 토벌 F · 상품 E · 요리·술 D
	return 0 if fp["boost"] == "crowd" else 2 # 손님 장식 F · 호프·요리·여관 장식 D


func fest_cost(k: String) -> int:
	return FEST_COST[fest_rank(k)]


func learn_fest(k: String) -> bool:
	if fest_known.has(k) or rep_level() < fest_rank(k) or not can_pay(fest_cost(k)):
		return false
	wallet -= fest_cost(k)
	fest_known[k] = true
	save_game()
	return true


# Puts a part from the pile on the season's poster (slot: an ad or deco index; null = first empty); what was there goes back.
func poster_place(se: int, key: String, slot = null) -> bool:
	if not FEST_PARTS.has(key) or not furn_ready(key):
		return false
	var fp: Dictionary = FEST_PARTS[key]
	if fp.has("season") and int(fp["season"]) != se:
		return false
	var p: Dictionary = posters[se]
	if fp["part"] == "band":
		_poster_back(p["band"])
		p["band"] = key
	else:
		var row: Array = p["ads" if fp["part"] == "main" else "deco"]
		var i: int = int(slot) if slot != null else maxi(row.find(""), 0)
		if i < 0 or i >= row.size():
			return false
		_poster_back(row[i])
		row[i] = key
	if int(furniture.get(key, 0)) <= 0:
		craft_one(key) # made as it goes up (12-15 사용자)
	furniture[key] -= 1
	_sync_fest_hunts.call_deferred() # its hunt opens now; deferred, so moving an ad (off, then on) keeps the hunt's party
	save_game()
	return true


# Takes a part off a season's poster back to the pile: row "band" / "ads" / "deco", i its index (band: 0).
func poster_remove(se: int, row: String, i := 0) -> void:
	var p: Dictionary = posters[se]
	if row == "band":
		_poster_back(p["band"])
		p["band"] = ""
	elif row in ["ads", "deco"] and i >= 0 and i < p[row].size():
		_poster_back(p[row][i])
		p[row][i] = ""
	_sync_fest_hunts.call_deferred()
	save_game()


func _poster_back(key: String) -> void:
	if key != "":
		furniture[key] = int(furniture.get(key, 0)) + 1


# Today's festival's ad targets (empty = none running).
func fest_targets() -> Array:
	var se := fest_now()
	return [] if se < 0 else posters[se]["ads"].filter(func(k): return k != "").map(func(k): return FEST_PARTS[k]["target"])


# Today's festival's decorations of one kind, as a factor: 1.0 + 3 % each.
func fest_boost(kind: String) -> float:
	var se := fest_now()
	if se < 0:
		return 1.0
	return 1.0 + FEST_DECO * (posters[se]["deco"] + [posters[se]["band"]]).filter(func(k): return k != "" and FEST_PARTS[k]["boost"] == kind).size()


func fest_price(key: String) -> float:
	return 1.0 + FEST_AD if key != "" and key in fest_targets() else 1.0


# At the close of a season's last day its poster is used up: the next year's is made anew.
func _use_up_posters(d: int) -> void:
	if season_of(d + 1) != season_of(d):
		posters[season_of(d)] = empty_poster()


# The season whose festival runs on day d (today if -1): always the season itself (2026-12-15 사용자).
func fest_now(d := -1) -> int:
	return season_of(day_of(game_time) if d < 0 else d)


# The first day of the season's festival from today on: for the D-n on the 행사 tab.
func fest_next_day(se: int) -> int:
	var d := day_of(game_time)
	while season_of(d) != se:
		d += 1
	return d


# Seasonal goods, dishes and jobs only go in their own season.
# A season hunt is open only while its festival runs with its ad on the poster (2026-12-13 사용자). Goods and dishes
# are just recipes: made, they sell any time (12-15 사용자: "있으면 팔려도").
func in_season(key: String) -> bool:
	return not MONSTERS.get(key, {}).has("season") or key in fest_targets()



# Seconds a job takes in the dungeon.
# What a potion adds to 생존률 (약제학 is gone, 2026-12-12 사용자: better potions do that).
static func potion_survive(sup: String) -> float:
	return POTION_SURVIVE.get(sup, 0.0)


static func job_time(j: Dictionary) -> float:
	return clampf(60.0 + mdef(j["monster"]).get("power", 0) * j["count"] * 0.05, 60.0, 90.0) \
		* REGION_FAR[mdef(j["monster"])["region"]] * (1.0 - STAMINA.get(j.get("stamina", ""), 0.0))


# Every job for a monster is the same size: the middle of its range (kept as "count" so the odds and rewards stay put).
static func job_count(m: String) -> int:
	return 1 if TRADES.has(m) else int(round((MONSTERS[m]["count"][0] + MONSTERS[m]["count"][1]) / 2.0))


# How many a job for this monster asks (S is the top grade: no growth past it).
func job_count_now(m: String) -> int:
	return job_count(m)


static func job_title(j: Dictionary) -> String:
	return ("%s 교역" if is_trade(j) else "%s 토벌") % mdef(j["monster"])["name"]


static func job_region(j: Dictionary) -> String:
	return mdef(j["monster"])["region"]


func find_request(id: int) -> Variant:
	var j = _find(jobs, id)
	return j if j != null else _find(job_offers, id)


const PARTY_MAX := 3 # one of each 직업 at most, on any request (2026-12-18 사용자: 3명)


# How many may go on a request: nobody on a 교역 (2026-12-21 사용자 "교역은 파티원이 필요없겠다").
static func party_cap(j: Dictionary) -> int:
	return 0 if is_trade(j) else PARTY_MAX


func can_go(j: Dictionary) -> bool: # somebody to send, or a 교역, which needs nobody
	return is_trade(j) or not job_party(j).is_empty()


# Alive member IDs currently assigned to a request's party.
func job_party(j: Dictionary) -> Array:
	var out := []
	for mid in j.get("party", []):
		var id := int(mid)
		if merc_by_id(id) != null and not id in out and out.size() < party_cap(j): # an older save's 4th member drops off
			out.append(id)
	return out


# Alive member dicts in this request's active crew (while taken) or assigned party.
func party_members(j: Dictionary) -> Array:
	var ids: Array = j.get("crew", []) if j.get("state", "") == "taken" else job_party(j)
	var out := []
	for mid in ids:
		var m = merc_by_id(int(mid))
		if m != null:
			out.append(m)
	return out


# Which request (in jobs or job_offers) this member is assigned to, or null.
func merc_job(merc_id: int) -> Variant:
	for q in jobs + job_offers:
		if merc_id in job_party(q):
			return q
	return null


func assign_party(job_id: int, merc_id: int) -> bool:
	var j = find_request(job_id)
	var m = merc_by_id(merc_id)
	if game_over or j == null or m == null: # out on a request is fine: it counts from the next trip (12-20 사용자 "다음판부터 하게 하면 되잖아")
		return false
	var cur := job_party(j)
	if merc_id in cur or cur.size() >= party_cap(j) or not role_free(j, m):
		return false
	var prev = merc_job(merc_id)
	if prev != null:
		var pp := job_party(prev)
		pp.erase(merc_id)
		prev["party"] = pp
	cur.append(merc_id)
	j["party"] = _by_role(cur)
	j["new"] = false
	jobs_version += 1
	save_game()
	return true


func role_free(j: Dictionary, m: Dictionary) -> bool: # nobody of this member's 직업 in the party yet
	var r := role_of(str(m["sprite"]))
	return not job_party(j).any(func(pid): return role_of(str(merc_by_id(pid)["sprite"])) == r)


func _by_role(ids: Array) -> Array: # party IDs in slot order: 기사, 궁수, 마법사
	ids.sort_custom(func(a, b): return role_of(str(merc_by_id(a)["sprite"])) < role_of(str(merc_by_id(b)["sprite"])))
	return ids


# [자동 출동] on the hunt card: on = the party leaves and repeats GO_MAX times ("go_n" done, "go_won" of them won, 12-20 사용자
# "20회 끝나면 자동 출동하지 않음"), off = it rests once it is back. The counts stay on the card till it is turned on again.
const GO_MAX := 20


func set_go(job_id: int, on: bool) -> void:
	var j = find_request(job_id)
	if j == null:
		return
	if on and not j.get("go", false):
		j["go_n"] = 0
		j["go_won"] = 0
	j["go"] = on and can_go(j)
	jobs_version += 1
	save_game()


func unassign_party(job_id: int, merc_id: int) -> void:
	var j = find_request(job_id)
	if j == null:
		return
	var cur := job_party(j)
	if not merc_id in cur:
		return
	cur.erase(merc_id)
	j["party"] = cur
	jobs_version += 1
	save_game()


func _find(list: Array, id: int) -> Variant:
	for j in list:
		if j["id"] == id:
			return j
	return null


# Every hunt and trade of an open region is on the map at once (deep monsters once its deep area is open; season hunts
# through the festival poster). One request per monster, kept for good (2026-12-13 사용자: 간격 없이 한꺼번에).
func _new_job_offer() -> void:
	var ms := MONSTERS.keys().filter(func(m): return region_open(MONSTERS[m]["region"]) and not MONSTERS[m].has("season") and mon_seen(m))
	if lv("trade") > 0: # 길드 D급에 여관과 같이 (AUTO_OPEN, 2026-12-21)
		ms += TRADES.keys().filter(func(t): return region_open(TRADES[t]["region"]) and (not TRADES[t].get("s", false) or region_progress[TRADES[t]["region"]]["grade"] >= GRADES.size() - 1))
	var taken := (jobs + job_offers).map(func(o): return o["monster"])
	for m in ms.filter(func(k): return not k in taken):
		var n := job_count_now(m)
		var reward := trade_worth(m) if TRADES.has(m) else int(round(MONSTERS[m]["power"] * n * REWARD_PER_POWER * JOB_LEN * randf_range(0.9, 1.2) * REGION_FEE.get(MONSTERS[m]["region"], 1.0)))
		job_offers.append({"id": next_job_id, "monster": m, "count": n, "reward": reward, "party": [], "new": true})
		next_job_id += 1
		jobs_version += 1
		_pop("mon_" + m, "!", Vector2(BOARD.get_center().x, 515), 2.0)


# Season hunts (2026-12-15: direct party dispatch): open in job_offers while their poster ad is up, dropped once it comes down.
func _sync_fest_hunts() -> void:
	var want: Array = fest_targets().filter(func(k): return MONSTERS.has(k))
	job_offers = job_offers.filter(func(o): return not MONSTERS.get(o["monster"], {}).has("season") or o["monster"] in want)
	var have := (jobs + job_offers).map(func(q): return q["monster"])
	for m in want:
		if not m in have and region_open(MONSTERS[m]["region"]):
			var n := job_count_now(m)
			var reward := int(round(MONSTERS[m]["power"] * n * REWARD_PER_POWER * JOB_LEN * REGION_FEE.get(MONSTERS[m]["region"], 1.0)))
			job_offers.append({"id": next_job_id, "monster": m, "count": n, "reward": reward, "party": [], "new": true})
			next_job_id += 1
	jobs_version += 1


# The 의뢰 tab changes a hunt's potions; takes effect on the next party departure.
func edit_job(id: int, supply := "", guard := true, stamina := "") -> void:
	var j = find_request(id)
	if j == null:
		return
	j["supply_pref"] = supply if SUPPLY_BONUS.has(supply) else ""
	j["guard_pref"] = guard
	j["stamina_pref"] = stamina if STAMINA.has(stamina) else ""
	jobs_version += 1
	save_game()


func dispatch_fee(o: Dictionary) -> int: # what sending its party costs, each time
	return 0 if is_trade(o) else member_fee(o["monster"]) * job_party(o).size()


static func member_fee(key: String) -> int:
	var i := maxi(FORGE_REGION_ORDER.find(mdef(key)["region"]), 0)
	if key == "slime":
		return SLIME_FEE
	var md: Dictionary = MONSTERS[key]
	return HUNT_FEE[i] * (2 if md.get("deep", false) else 1)


func _rest(m: Dictionary) -> void:
	m["state"] = "rest"
	m["rest_t"] = REST_TIME


# Sends an assigned party out from job_offers -> jobs (repeating automatically while its party stays assigned).
func _dispatch_party(o: Dictionary) -> void:
	var p_ids := job_party(o)
	if not can_go(o):
		return
	var n := job_count_now(o["monster"])
	if n != int(o["count"]) and int(o["count"]) > 0:
		var old_c := int(o["count"])
		o["reward"] = maxi(1, int(round(float(o["reward"]) * n / old_c)))
		o["count"] = n
	var fee := dispatch_fee(o)
	if fee > 0 and wallet < fee: # waits at home until there is money
		return
	if is_trade(o) and not trade_ready(o, bills_today()): # its goods never eat today's 일급 and 주급
		return
	job_offers.erase(o)
	var j: Dictionary = o.duplicate(true)
	j.erase("new")
	j.merge({"state": "taken", "crew": p_ids.duplicate(), "party": p_ids.duplicate(),
		"merc": -1 if p_ids.is_empty() else p_ids[0], "sprite": "" if p_ids.is_empty() else merc_by_id(p_ids[0])["sprite"],
		"supply": "", "supply_n": 0, "stamina": "", "guard": false}, true)
	var bx := BOARD.get_center().x
	if fee > 0:
		wallet -= fee
		_add_extra("출동비", -fee)
		_pop("ui_gold", "-%dG" % fee, Vector2(bx, 500), 1.8)
	staff_act["staff_board"] = STAFF_ACT # the board keeper stamps it
	if is_trade(j):
		_send_trade_goods(j, bx)
	j["t"] = job_time(j)
	j["t0"] = j["t"]
	roll_win(j)
	for c in customers: # 방문 중이어도 바로 출발 (12-19 사용자: "그냥 바로 보내. 어차피 돈은 다 냈잖아"): the visitor just goes
		if int(c.get("merc", -1)) in p_ids:
			if not c["items"].is_empty():
				_pay(c) # what they hold is paid for on the way out
			c["state"] = "leave"
			c["target"] = c["x"]
	for mid in p_ids:
		var m = merc_by_id(mid)
		if m != null:
			m["state"] = "job"
			warps.append({"sprite": m["sprite"], "left": true, "t": 0.45})
			portal_t = 1.0
	jobs.append(j)
	_bump("board")
	jobs_version += 1


# After a round finishes, the request returns to job_offers keeping its assigned party and preferences.
func _return_to_offer(j: Dictionary, won = null) -> void:
	jobs.erase(j)
	if j.get("urgent", false):
		jobs_version += 1
		return
	if MONSTERS.get(j["monster"], {}).has("season") and not j["monster"] in fest_targets():
		jobs_version += 1
		return
	var o := {"id": j["id"], "monster": j["monster"], "count": j["count"], "reward": j["reward"],
		"party": job_party(j),
		"supply_pref": j.get("supply_pref", ""), "guard_pref": j.get("guard_pref", true),
		"stamina_pref": j.get("stamina_pref", ""), "runs": int(j.get("runs", 0)) + 1, "set": job_set(j), "go": j.get("go", false)}
	o["go_n"] = int(j.get("go_n", 0)) + 1
	o["go_won"] = int(j.get("go_won", 0)) + (1 if won == true else 0)
	if o["go_n"] >= GO_MAX:
		o["go"] = false
	if j.has("special"):
		o["special"] = j["special"]
	job_offers.append(o)
	jobs_version += 1


# Sets the poster's chosen potions aside again, if there are enough.
static func hazard_item(j: Dictionary) -> String:
	return HAZARD.get(job_hazard(j), "")


# Units of a product the guild can hand over: warehouse plus shelves.
func have_unit(key: String) -> int:
	var more := makeable(key) if made_on_sale(key) else 99 if bought(key) else 0 # made or bought as it goes, in the red too
	return int(backroom.get(key, 0)) + int(stock.get(key, 0)) + more


# The chosen tier if the warehouse has n of it, else the best lower one it has ("" = none: the poster goes without).
func _best_tier(tiers: Array, pref: String, n: int) -> String:
	for i in range(tiers.find(pref), -1, -1): # pref "" or not in tiers: -1, nothing
		if have_unit(tiers[i]) >= n:
			return tiers[i]
	return ""


# Potions set aside for a legacy posted job go back to the warehouse on save migration.
func _return_supply(j: Dictionary) -> void:
	if SUPPLY_BONUS.has(j.get("supply", "")):
		backroom[j["supply"]] += int(j.get("supply_n", 0))
	j["guard"] = false
	if STAMINA.has(j.get("stamina", "")):
		backroom[j["stamina"]] += 1
	j["stamina"] = ""
	j["supply"] = ""
	j["supply_n"] = 0


# The map list's 새 의뢰 mark goes once the player has looked at it.
func seen_job(id: int) -> void:
	var o = _find(job_offers, id)
	if o != null and o.get("new", false):
		o["new"] = false
		jobs_version += 1


# ---------- mercenaries ----------

static func merc_stats(lv: int) -> Vector2i: # (hp, atk) of this level: a member's own stats are only these (2026-12-12 사용자)
	var g := pow(MERC_GROWTH, (clampi(lv, 1, MERC_LV_MAX) - 1) * (MERC_RANKS.size() - 1) / float(MERC_LV_MAX - 1)) # +5.6% a level
	return Vector2i(int(round(100 * g)), int(round(10 * g)))


static func _lv_stats(m: Dictionary) -> void:
	var v := merc_stats(int(m["lv"]))
	var luck: Array = m.get("roll", [1.0, 1.0, 1.0]) # 직업 × what they were born with
	m["hp"] = int(round(v.x * float(luck[0])))
	m["atk"] = int(round(v.y * float(luck[1])))
	m["mag"] = int(round(v.y * float(luck[2])))


# Old rank F..S → the level with the same strength (F 1, E 6, … S 30).
static func rank_to_lv(rank: int) -> int:
	return clampi(1 + int(round(rank * (MERC_LV_MAX - 1) / float(MERC_RANKS.size() - 1))), 1, MERC_LV_MAX)



# Combat power of a mercenary: grows ~x1.7 per rank (F about 6, S about 140), worn gear included, at most ~590.
static func merc_power(m: Dictionary) -> float:
	var e := merc_eff(m)
	return float(e.x) * (e.y + skill_dmg(m) / float(SKILL_EVERY)) / POWER_DIV


static func merc_mag(m: Dictionary) -> int: # 마력 with the gear worn
	return mini(int(m.get("mag", 0)) + int(gear_bonus(m)["mag"]), MAG_MAX)


static func skill_dmg(m: Dictionary) -> int: # what one 스킬 adds to its blow (0 = none)
	if not SKILLS.has(m.get("skill", "")):
		return 0
	var stat: String = SKILLS[m["skill"]]["stat"]
	var e := merc_eff(m)
	return int(round({"hp": e.x, "atk": e.y, "mag": merc_mag(m)}[stat] * SKILL_RATE[stat]))


# Stats with the gear worn, as shown (in green when gear changes them): capped like the base stats.
static func merc_eff(m: Dictionary) -> Vector2i:
	var b := gear_bonus(m)
	var t := trained(m) # 훈련장: kept apart from the level's own numbers (_lv_stats rewrites those)
	return Vector2i(mini(int(m["hp"]) + b["hp"] + t.x, HP_MAX), mini(int(m["atk"]) + b["atk"] + t.y, ATK_MAX))


static func worn(m: Dictionary, part: String) -> String: # the piece's product key ("" = bare)
	return str(m.get("gear_slots", {}).get(part, ""))


static func part_tier(m: Dictionary, part: String) -> int:
	return int(gear_stats(worn(m, part))["tier"])


static func full_set(m: Dictionary) -> bool: # weapon + head + body all forged & worn
	return GEAR_PARTS.all(func(p): return part_tier(m, p) > 0)


# 대장간 강화 of one worn piece (0 when the part is empty).
static func part_plus(m: Dictionary, part: String) -> int:
	return int(m.get("plus", {}).get(part, 0)) if part_tier(m, part) > 0 else 0


# Jobs left on one worn piece (0 when the part is empty).
static func part_uses(m: Dictionary, part: String) -> int:
	return int(m.get("uses", {}).get(part, 0)) if part_tier(m, part) > 0 else 0


static func has_gear(m: Dictionary) -> bool:
	return GEAR_PARTS.any(func(p): return part_tier(m, p) > 0)


# Everything worn adds up: pieces, 강화, the 3-piece bonus, 대비 칸 ("guards") and the 보석 ("power": what counts against each trait).
static func gear_bonus(m: Dictionary) -> Dictionary:
	var hp := 0
	var atk := 0
	var mag := 0
	var surv := 0.0
	var guards := {}
	var power := {"spd": 0, "hit": 0, "crit": 0}
	var n := 0
	for p in GEAR_PARTS:
		var st := gear_stats(worn(m, p))
		if not st["ok"]:
			continue
		n += 1
		hp += int(st["hp"]) + (FORGE_HP * part_plus(m, p) if p != "weapon" else 0)
		atk += int(st["atk"]) + (FORGE_ATK * part_plus(m, p) if p == "weapon" else 0)
		mag += int(st["mag"])
		guards[st["guard"]] = int(guards.get(st["guard"], 0)) + 1
		var gem := str(m.get("gems", {}).get(p, ""))
		if not gem_ok(gem):
			continue
		var kind := gem.get_slice("_", 0)
		var i := int(gem.get_slice("_", 1)) - 1
		var g: Dictionary = GEMS[kind]
		hp += int(g["hp"][i]) if g.has("hp") else 0
		atk += int(g["atk"][i]) if g.has("atk") else 0
		surv += float(g["surv"][i]) if g.has("surv") else 0.0
		for t in power:
			if t == kind or kind == "atk":
				power[t] += int(g["power"][i])
	if n == GEAR_PARTS.size():
		hp += GEAR_SET_HP
		atk += GEAR_SET_ATK
	return {"hp": hp, "atk": atk, "mag": mag, "surv": surv, "guards": guards, "power": power}


static func clamp_stats(m: Dictionary) -> void:
	m["hp"] = clampi(int(m["hp"]), 1, HP_MAX)
	m["atk"] = clampi(int(m["atk"]), 1, ATK_MAX)
	m["mag"] = clampi(int(m.get("mag", 0)), 0, MAG_MAX)


# (hp, atk) shown for a hunt: one big monster (12-20 사용자 "여러명잡는게 아니라 1명만"); MONSTERS "count" stays only as the size of the
# job. Worked back from the 성공률 (12-20 "맞게 올려줘": only 체력 · 공격 show): trading blows one for one, a party at 50% falls just as
# the monster does. 공격 = a member's at the region's level (중간 ×1.5, 보스 ×2), 체력 holds the rest. Shown only, never rolled.
static func monster_stats(key: String) -> Vector2i:
	var md: Dictionary = MONSTERS[key]
	var reg: String = md["region"]
	var atk := int(round(merc_stats(int(REGION_LV[reg])).y * (2.0 if md.get("deep", false) else 1.5 if md.get("mid", false) else 1.0)))
	var p0 := region_ref_power(reg, false)
	var drel := party_difficulty({"monster": key, "count": job_count(key)}) / maxf(region_ref_diff(reg), 0.1)
	var even := p0 * pow(region_ref_power(reg, true) / p0, 2.0 / 3.0) * drel # the power success_for gives 50%
	return Vector2i(maxi(10, int(round(even * POWER_DIV / atk / 10.0)) * 10), atk)


# How hard a job is: monster power, and more of them is harder but not linearly.
static func job_difficulty(j: Dictionary) -> float:
	return mdef(j["monster"]).get("power", 0) * sqrt(float(j["count"]))


static func job_success(m: Dictionary, j: Dictionary) -> float:
	if is_trade(j):
		return 1.0 # a trade always comes home
	var r := merc_power(m) / maxf(job_difficulty(j), 0.1)
	return clampf(r / (r + 0.5), 0.05, 0.97)


# Potions sent with a job: 1..3 by how big it is.
static func supply_count(j: Dictionary) -> int:
	var p: float = mdef(j["monster"]).get("power", 0) * j["count"]
	return 1 + int(p >= 60) + int(p >= 200)


# Can a member of this rank, already owning gear tier owned, use this piece? (only a better piece of their rank)
static func gear_fits(key: String, rank: int, owned: int) -> bool:
	var p: Dictionary = PRODUCTS[key]
	return p.has("gear") and rank >= int(p["gear_tier"]) - 1 and p["gear_tier"] > owned


# Chance a failed job is fatal: the region, this 체력 물약, the member's 체력, and assembled gear survival bonus.
func death_chance(sup: String, region := "", m := {}) -> float:
	var hp: float = merc_eff(m).x if m.has("hp") else 0.0
	var gsurv: float = float(gear_bonus(m)["surv"]) if m.has("hp") else 0.0
	return 1.0 - clampf(REGION_SURVIVE.get(region, 0.5) + potion_survive(sup) + gsurv \
		+ HP_SURVIVE * hp / HP_MAX, 0.0, 0.95)


# Power odds averaged over every member (0 with nobody); only the bots read it now.
func job_success_avg(j: Dictionary) -> float:
	var ms := mercs
	if ms.is_empty():
		return 0.0
	var t := 0.0
	for m in ms:
		t += job_success(m, j)
	return t / ms.size()


# 생존률: how often a member still comes home from a failed job in this region, with this 체력 물약 ("" = none).
func survival(region: String, sup := "", m := {}) -> float:
	return 1.0 - death_chance(sup, region, m)


static func party_power(ms: Array) -> float:
	var total := 0.0
	for m in ms:
		total += merc_power(m)
	return total


static func party_difficulty(j: Dictionary) -> float: # sized for a party of three at most: 일반 2, 중간 2.5, 보스 3 (more members make it easier)
	var m: Dictionary = mdef(j["monster"])
	return job_difficulty(j) * (3.0 if m.get("deep", false) else 2.5 if m.get("mid", false) else 2.0)


# The HAZARD key this hunt's monster brings ("" for a trade).
static func job_hazard(j: Dictionary) -> String:
	return MON_HAZARD.get(j["monster"], job_region(j)) if not is_trade(j) else ""


# 대비 칸 filled against this hunt, 0..GUARD_MAX, averaged over the party; its 엘릭서 ("guard") fills one more.
static func party_guard(ms: Array, j: Dictionary) -> float:
	var el := 1 if j.get("guard", false) else 0
	if ms.is_empty():
		return el
	var t := 0.0
	for m in ms:
		t += mini(int(gear_bonus(m)["guards"].get(job_hazard(j), 0)) + el, GUARD_MAX)
	return t / ms.size()


# The monster's 특징 ("" for a trade), and how far the party's 보석 answer it, 0..1 averaged over the party.
static func job_trait(j: Dictionary) -> String:
	return MON_TRAIT.get(j["monster"], "")


static func party_trait(ms: Array, j: Dictionary) -> float:
	if ms.is_empty() or job_trait(j) == "":
		return 0.0
	var need: float = TRAIT_NEED[job_region(j)]
	var t := 0.0
	for m in ms:
		t += minf(float(gear_bonus(m)["power"][TRAIT_GEM[job_trait(j)]]) / need, 1.0)
	return t / ms.size()


static func party_success(ms: Array, j: Dictionary) -> float:
	if is_trade(j):
		return 1.0
	if ms.is_empty():
		return 0.0
	var reg := job_region(j)
	var drel := party_difficulty(j) / maxf(region_ref_diff(reg), 0.1) * float(j.get("hp0", 1.0)) # a 문지기 already hurt
	return clampf(success_for(party_power(ms), reg, drel), 0.05, 0.97) # 별은 장비 능력치로 들어감 (gear_stats)


# 성공률 목표 (12-19 사용자 18-1): 그 지역 레벨(REGION_LV) 3명이 보통 일반 의뢰에서 맨몸 30%, 지역 일반 장비 한 벌 60%,
# 별을 다 채우면 90% (별은 party_success에서 더함). Power counts on a log scale, so each region's 장비 한 벌 is worth exactly +30%p.
const REGION_LV := {"meadow": 1, "forest": 6, "mine": 11, "snow": 16, "dragon": 21}


static func success_for(power: float, reg: String, drel := 1.0) -> float:
	var p0 := region_ref_power(reg, false)
	var k := 0.3 / log(region_ref_power(reg, true) / p0)
	return 0.3 + k * log(maxf(power, 0.01) / (p0 * drel))


static func region_ref_power(reg: String, geared: bool) -> float: # 3 members at the region's level, bare or in its 일반 장비
	var st := merc_stats(int(REGION_LV.get(reg, 1)))
	var m := {"hp": st.x, "atk": st.y, "mag": st.y, "skill": "k_atk", "gear_slots": {}}
	if geared:
		var tier := FORGE_REGION_ORDER.find(reg) + 1
		for p in GEAR_PARTS:
			m["gear_slots"][p] = part_key(p, tier, 0)
	return 3.0 * merc_power(m)


static func region_ref_diff(reg: String) -> float: # a middling 일반 hunt there
	var t := 0.0
	var n := 0
	for k in MONSTERS:
		var md: Dictionary = MONSTERS[k]
		if md["region"] == reg and not md.get("mid", false) and not md.get("deep", false) and md.has("count"):
			t += party_difficulty({"monster": k, "count": (md["count"][0] + md["count"][1]) / 2.0})
			n += 1
	return t / maxi(n, 1)


func party_death_risk(ms: Array, j: Dictionary, sup := "") -> float:
	if is_trade(j):
		return 0.0
	# 실패 = 1 - 성공률 (+ 물약), 12-19: no more region danger or 대비 칸 on top
	return clampf(1.0 - party_success(ms, j) - potion_survive(sup), 0.03, 0.95)


# 생존률 shown on a request: base survival when no party is assigned, rising with the assigned party's power & HP.
func job_survival_avg(j: Dictionary, sup := "", ms = null) -> float: # ms: e.g. dressed_party(j), else who is on it as they are
	var jj := j.duplicate()
	jj["guard"] = sup != "" and sup == hazard_item(j)
	return 1.0 - party_death_risk(party_members(j) if ms == null else ms, jj, sup)


# Lost on the hunt: off the roster, into the records, and removed from this request's party.
func _merc_dies_member(m: Dictionary, j: Dictionary) -> void:
	m["fails"] = int(m.get("fails", 0)) + 1
	m["gear_slots"] = {}
	m["gems"] = {}
	m["uses"] = {}
	m["plus"] = {}
	m.erase("bag")
	var p_ids := job_party(j)
	p_ids.erase(m["id"])
	j["party"] = p_ids
	m["back_to"] = j["id"] # revive() puts them back in this party
	fallen.append({"name": merc_label(m), "sprite": m["sprite"], "revealed": m.get("revealed", true), "lv": m["lv"], "day": day_of(game_time), "monster": j["monster"], "merc": m.duplicate(true), "t": REVIVE_WAIT})
	mercs.erase(m)
	_celebrate(merc_label(m), "", "emote_sad")
	if m.get("auto_revive", false): # 자동 부활 (12-15 사용자): paid at once when the gold is there, else the usual wait
		revive(fallen.size() - 1)
	save_game()



# Experience for the next level. A won hunt gives JOB_LEN (twice on a hard one), so Lv.n takes n + 4 wins: 5 for the first, 33 for the
# last, 551 to Lv.30 (12-20 사용자 "레벨업 속도 너무 빨라. 엄청느려야돼"; it was about 38). A region D→S is 185 wins = about Lv.16. 임시
static func merc_exp_need(lv: int) -> int:
	return (lv + 4) * JOB_LEN


func merc_by_id(id: int):
	return _find(mercs, id)


# 고용 (12-20 사용자: "42명이 덜컥나오는게 말이야"): HIRE_SEATS 지원자 at a time, their 직업·능력치·스킬 by luck, from any open region.
# They wait until [새로 뽑기] is paid for; a hired one's place stays empty till then. 고용비 once, then 일급 each day. Numbers 임시.
const WAGE_BASE := 15
const WAGE_REGION := 12 # per region step (초원 0 … 용 4)
const WAGE_RANK := 3    # per level step (5 levels = one region)
const HIRE_WEEKS := 14  # 고용비 = 일급 × this (2주, 임시)
const HIRE_SEATS := 3
const REROLL_FEE := 50
var applicants := []
var applied := false # the first three have come (free, one of each 직업)


static func _applicant(name: String, sprite: String, region: String) -> Dictionary:
	var ri := maxi(FORGE_REGION_ORDER.find(region), 0)
	var role := maxi(role_of(sprite), 0)
	var luck := range(3).map(func(_i): return randf_range(STAT_SPREAD[0], STAT_SPREAD[1]))
	var a := {"name": name, "sprite": sprite, "region": region, "lv": REGION_LV[region], "exp": 0,
		"roll": range(3).map(func(i): return snappedf(ROLE_STATS[role][i] * luck[i], 0.001)),
		"skill": SKILLS.keys().filter(func(k): return SKILLS[k]["role"] == role).pick_random(),
		"wage": int(round((WAGE_BASE + (WAGE_REGION + WAGE_RANK) * ri) * (luck[0] + luck[1] + luck[2]) / 3.0))} # the better, the dearer
	_lv_stats(a)
	return a


func _roll_applicants(each_role := false) -> void:
	var taken := mercs.map(func(m): return m["name"])
	var names := MERC_ROSTER.map(func(e): return e[1])
	var free := names.filter(func(n): return not n in taken)
	if free.size() < HIRE_SEATS: # shortcut: over 39 hired share names, fine until the guild can pay that many
		free = names
	free.shuffle()
	applicants = []
	for i in HIRE_SEATS:
		var reg: String = unlocked_regions.pick_random()
		applicants.append(_applicant(free[i], REGION_SPRITES[reg][i if each_role else randi() % ROLES.size()], reg))
	applied = true
	jobs_version += 1


func reroll_applicants() -> bool: # [새로 뽑기]
	if game_over or wallet < REROLL_FEE:
		return false
	wallet -= REROLL_FEE
	_add_extra("고용", -REROLL_FEE)
	_roll_applicants()
	save_game()
	return true


func _join(a: Dictionary) -> void:
	var m := a.duplicate(true)
	m.merge({"id": next_merc_id, "state": "idle", "rest_t": 0.0, "gear_slots": {}, "uses": {}, "plus": {}, "trait": MERC_TRAITS.keys()[0],
		"revealed": true, "joined": day_of(game_time), "wins": 0, "fails": 0, "kills": 0, "spent": 0})
	mercs.append(m)
	next_merc_id += 1


func _recruit(e: Array) -> void: # a named one of MERC_ROSTER joins (test harnesses)
	_join(_applicant(e[1], e[0], e[2]))


static func merc_wage(who: Dictionary) -> int: # fixed at birth; members from before 12-20 by the old list
	if who.has("wage"):
		return int(who["wage"])
	var e := _roster_entry(str(who.get("name", "")))
	return WAGE_BASE if e.is_empty() else WAGE_BASE + WAGE_REGION * maxi(FORGE_REGION_ORDER.find(e[2]), 0) + WAGE_RANK * int(e[4])


static func hire_cost(who: Dictionary) -> int:
	return merc_wage(who) * HIRE_WEEKS


static func _roster_entry(name: String) -> Array:
	for e in MERC_ROSTER:
		if e[1] == name:
			return e
	return []


func _check_roster() -> void:
	if not applied and not sprites.is_empty():
		_roll_applicants(true)


func hire_merc(name: String) -> bool:
	var i := applicants.find_custom(func(a): return a["name"] == name)
	if game_over or i < 0 or wallet < hire_cost(applicants[i]):
		return false
	var a: Dictionary = applicants[i]
	wallet -= hire_cost(a)
	_add_extra("고용", -hire_cost(a))
	_join(a)
	applicants.remove_at(i)
	jobs_version += 1
	save_game()
	return true


# Gone for good (일급 stops); their gear goes to the chest and they leave any party. Not while out on a job.
func dismiss_merc(id: int) -> bool:
	var m = merc_by_id(id)
	if game_over or m == null or m["state"] == "job":
		return false
	_dismiss(m)
	jobs_version += 1
	save_game()
	return true


func _dismiss(m: Dictionary) -> void:
	for p in GEAR_PARTS:
		var k := worn(m, p)
		if k != "":
			gear_bag[k] = int(gear_bag.get(k, 0)) + 1
	for j in jobs:
		var p_ids := job_party(j)
		if m["id"] in p_ids:
			p_ids.erase(m["id"])
			j["party"] = p_ids
	mercs.erase(m)


# 힐러 없앰 (12-19 사용자 30-2 "영웅까지 모두 없애기"): an older save's healers leave, what they wore goes back to the chest, their
# weapons become the same region's 마법사 piece. Works on the raw save, before anything is read from it.
const GONE_HEROES := ["미라", "태오", "로한", "윤슬", "레이", "그론", "미아", "한별", "세나", "아벨", "소라"]


static func _no_healer_weapon(key: String) -> String:
	var base := gear_base(key)
	return base.trim_suffix("_h") + "_m" + key.substr(base.length()) if base.begins_with("wpn_") and base.ends_with("_h") else key


static func _drop_healers(data: Dictionary) -> void:
	for bag in ["gear_bag", "gear_shop"]:
		if data.get(bag) is Dictionary:
			var out := {}
			for k in data[bag]:
				var nk := _no_healer_weapon(str(k))
				out[nk] = int(out.get(nk, 0)) + int(data[bag][k])
			data[bag] = out
	if not data.get("mercs") is Array:
		return
	var keep := []
	for m in data["mercs"]:
		if not m is Dictionary or not str(m.get("name", "")) in GONE_HEROES:
			keep.append(m)
			continue
		var worn_now = m.get("gear_slots")
		for p in (worn_now if worn_now is Dictionary else {}):
			var k := _no_healer_weapon(str(worn_now[p]))
			if PRODUCTS.get(gear_base(k), {}).has("gear"):
				if not data.get("gear_bag") is Dictionary:
					data["gear_bag"] = {}
				data["gear_bag"][k] = int(data["gear_bag"].get(k, 0)) + 1
	data["mercs"] = keep
	if data.get("fallen") is Array:
		data["fallen"] = data["fallen"].filter(func(f): return not f is Dictionary or not str(f.get("name", "")) in GONE_HEROES)


# Saves from the hiring days: keep known roster names intact, and match only unknown names to free roster entries.
func _assign_roster() -> void:
	var by_name := {}
	for e in MERC_ROSTER:
		by_name[e[1]] = e
	var used := {}
	var loose := []
	for f in fallen: # their picture follows the roster too (a revived member keeps it)
		var fn := str(f.get("name", ""))
		var fs: String = by_name[fn][0] if by_name.has(fn) else str(f.get("sprite", "")) if sprites.has(str(f.get("sprite", ""))) else REGION_SPRITES["meadow"][0]
		f["sprite"] = fs
		if f.get("merc") is Dictionary:
			f["merc"]["sprite"] = fs
		if by_name.has(fn):
			used[fn] = true
	for m in mercs:
		var mn := str(m.get("name", ""))
		if m.get("skill", "") != "": # came by luck (12-20): keeps their own picture and name
			used[mn] = true
			continue
		if by_name.has(mn) and not used.has(mn):
			used[mn] = true
			m["sprite"] = by_name[mn][0]
		else:
			loose.append(m)
	for m in loose:
		var picked: Array = []
		for e in MERC_ROSTER:
			if not used.has(e[1]) and sprites.has(e[0]) and region_open(e[2]) and e[0] == m["sprite"]:
				picked = e
				break
		if picked.is_empty():
			for e in MERC_ROSTER:
				if not used.has(e[1]) and sprites.has(e[0]) and region_open(e[2]):
					picked = e
					break
		if not picked.is_empty():
			used[picked[1]] = true
			m["sprite"] = picked[0]
			m["name"] = picked[1]


# Strangers until they earn our trust: a first rank-up or three wins shows who they are.
func merc_label(m) -> String:
	return "용병" if m == null else m["name"] if m.get("revealed", true) else "낯선 용병"


func _reveal(m: Dictionary) -> void:
	m["revealed"] = true
	for c in customers.filter(func(c): return c.get("merc_id", -1) == m["id"]):
		c["veiled"] = false
	_celebrate(m["name"], "", "ui_member")


static func role_of(sprite: String) -> int: # a member's 직업 (ROLES index) from their picture; -1 = not a member's picture
	for r in REGION_SPRITES:
		if sprite in REGION_SPRITES[r]:
			return REGION_SPRITES[r].find(sprite)
	return -1


func member_cap() -> int: # no cap any more: the roster is the whole guild
	return MERC_ROSTER.size()


# The rank a roster member joined at (by unique name first, falling back to sprite for legacy callers).
static func join_rank(key: String) -> int:
	for e in MERC_ROSTER:
		if e[1] == key:
			return e[4]
	for e in MERC_ROSTER:
		if e[0] == key:
			return e[4]
	return 0


# Gold to bring a fallen member back at once: by the rank they will come back at.
static func revive_cost(f: Dictionary) -> int:
	var key := str(f.get("name", ""))
	if key == "":
		key = str(f.get("sprite", ""))
	return REVIVE_COST[clampi(join_rank(key), 0, REVIVE_COST.size() - 1)]


# 부활: back at the joining rank, fresh stats, no gear, no experience — the cycle starts over. Gold, or free when the wait is up.
func revive(i: int, free := false) -> bool:
	if game_over or i < 0 or i >= fallen.size() or not fallen[i].has("merc"):
		return false
	var c := revive_cost(fallen[i])
	if not free:
		if wallet < c:
			return false
		wallet -= c
		_add_extra("부활", -c)
	var m: Dictionary = fallen[i]["merc"]
	var r := join_rank(str(m.get("name", m["sprite"])))
	var st := merc_stats(rank_to_lv(r))
	m["lv"] = rank_to_lv(r)
	m["hp"] = st.x
	m["atk"] = st.y
	m["exp"] = 0
	m["gear_slots"] = {}
	m["uses"] = {}
	m["plus"] = {}
	m["state"] = "idle"
	m["rest_t"] = 0.0
	mercs.append(m)
	fallen.remove_at(i)
	var q = find_request(int(m.get("back_to", -1))) # back to the party they fell from, if their place is still free and their rank still does
	m.erase("back_to")
	if q != null:
		var ids := job_party(q)
		if ids.size() < party_cap(q) and role_free(q, m):
			ids.append(int(m["id"]))
			q["party"] = _by_role(ids)
	_celebrate(merc_label(m), "", "ui_member")
	jobs_version += 1
	save_game()
	return true


# Legacy _equip no-op.
func _equip(_c: Dictionary, _key: String) -> void:
	pass


func _merc_use(c: Dictionary, gold: int) -> void: # 쓴 돈 only: buying no longer grows a member (2026-12-12 사용자)
	var m = merc_by_id(c.get("merc", -1))
	if m != null:
		m["spent"] = m.get("spent", 0) + gold


func _merc_success_party(m: Dictionary, j: Dictionary, p_succ: float) -> void:
	m["exp"] += int(round((2 if p_succ < 0.5 else 1) * JOB_LEN)) # a hard job teaches more
	m["wins"] = m.get("wins", 0) + 1
	m["kills"] = m.get("kills", 0) + 1
	if not m.get("revealed", true) and m["wins"] >= 3:
		_reveal(m)
	var up := false
	while m["lv"] < MERC_LV_MAX and m["exp"] >= merc_exp_need(m["lv"]):
		m["exp"] -= merc_exp_need(m["lv"])
		m["lv"] += 1
		up = true
	if m["lv"] >= MERC_LV_MAX:
		m["exp"] = 0
	if up:
		_lv_stats(m)
		if not m.get("revealed", true):
			_reveal(m)
		_pop("ui_up", "Lv.%d" % m["lv"], Vector2(BOARD.get_center().x, 475), 2.5) # small steps, small sign (no big 축하)
	clamp_stats(m)


# 의뢰마다 장비 세트 (2026-12-16 사용자): the 대장간 set this hunt's party wears.
func job_set(j: Dictionary) -> int:
	return clampi(int(j.get("set", 0)), 0, maxi(forge_blueprints.size() - 1, 0))


func set_job_set(job_id: int, i: int) -> void: # put on at the next departure
	var j = find_request(job_id)
	if game_over or j == null or i < 0 or i >= forge_blueprints.size():
		return
	j["set"] = i
	jobs_version += 1
	save_game()


# The party as it would leave now, dressed in the hunt's set (copies): the hunt card's numbers.
func dressed_party(j: Dictionary) -> Array:
	var mats := materials.duplicate()
	var out := []
	for id in job_party(j): # as they are: gear is worn by hand now (2026-12-18), no set to dress in
		out.append(merc_by_id(id).duplicate(true))
	return out


# 남은 작업 탭(개발 메모): [묶음, 내용]. 끝난 것은 지운다.
const TODO := [
	["사용자 고민 중", "길드원 등급 이름 (7단계 유지, T1~T5 같은 표기로 바꿀지)"],
	["사용자 고민 중", "여관 세트처럼 돈을 올려 주는 보너스, 침대·장식 소모품 여부"],
	["사용자 고민 중", "트로피·유물: 화면에서 숨기고 효과도 끔(12-18). 아웃게임 업적으로 옮길지"],
	["밸런스", "교역 골드(매대 값 × 1.5)와 가구 값(하루 숙박비 × 20)이 맞는지(임시)"],
	["확정, 아직 안 만듦", "다국어: 글자를 아이콘·숫자로 줄여 둔 상태, 번역은 시작 전"],
	["밸런스", "목표 속도(초원 A급 7일, 숲 A급 14일)가 맞는지: 직접 플레이로 확인"],
	["밸런스", "제작 비용(판매가 20%)이 맞는지, 현상금을 없앤 뒤 골드가 너무 쌓이지 않는지"],
	["밸런스", "지도 제작 연구를 없애 의뢰 시간이 30% 길어진 영향"],
	["밸런스", "낮춘 생존률(초원 60 ~ 용 20%)에서 사망·부활(하루 또는 골드)이 맞는지"],
	["밸런스", "일급이 적극 플레이에서는 부담이 거의 없음: 올릴지"],
	["밸런스", "후반 가게 매출이 낮음(원인 미확인)"],
	["밸런스", "상급품(약초 연고·횃불·주문서·해독제)이 재료 부족으로 적게 팔림"],
	["밸런스", "새 재료 5종(토끼 털·거미줄·뼈·서리 결정·유황)으로 나눈 레시피의 재료 수급"],
	["밸런스", "몬스터 지역마다 일반 3·중간 2(C)·보스 1(B)로 바꾼 뒤 의뢰 수·난이도"],
	["밸런스", "가구·행사 부품을 올릴 때 바로 만들면서 재료가 상품과 겹치는지 (우선순위로 충분한지)"],
	["확인 안 함", "예전 세이브: 6×6 토벌 판에서 커진 포스터가 다시 붙는지, 자리 없으면 새 의뢰로 돌아가는지"],
	["확인 안 함", "길드원 탭에서 쓰러진 길드원 골라 부활, 자동 부활 마크"],
	["확인 안 함", "제작 [상품]: 공방 있는 세이브에서 사 오는 상품 정보 칸"],
	["확인 안 함", "요리사 NPC가 화덕 옆에서 요리할 때만 요리 동작인지"],
	["확인 안 함", "거리 호버팁 n시간, 연구 중 n시간 글자"],

	["확인 안 함", "여관 칸 누르기·고른 상태, 부활 실제 플레이"],

	["확인 안 함", "캐릭터 0.72배가 2층 의자·계단·바텐더 자리와 맞는지"],
	["다듬기", "토벌 포스터(2×2·3×2·3×3)에서 몬스터 얼굴 크기와 빈 공간"],
	["다듬기", "호프 손님끼리 2층에서 겹쳐 보임"],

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


static func part_key(part: String, tier: int, role := 0) -> String: # the product for this part and tier ("" = none); a weapon also by 직업
	for k in PRODUCTS:
		if PRODUCTS[k].get("gear", "") == part and PRODUCTS[k]["gear_tier"] == tier and int(PRODUCTS[k].get("role", role)) == role:
			return k
	return ""


static func gear_role(key: String) -> int: # the 직업 a weapon is for (-1 = anyone's piece)
	return int(PRODUCTS.get(gear_base(key), {}).get("role", -1))


static func role_weapon(key: String, role: int) -> String: # the same region's weapon for this 직업 (any other piece as it is), 등급·별 kept
	var base := gear_base(key)
	if PRODUCTS.get(base, {}).get("gear", "") != "weapon":
		return key
	return part_key("weapon", int(PRODUCTS[base]["gear_tier"]), role) + key.substr(base.length())


static func _fit_weapons(m: Dictionary) -> void: # a weapon from an older save becomes the same region's piece of the member's own 직업
	var r := role_of(str(m.get("sprite", "")))
	if r < 0:
		return
	if worn(m, "weapon") != "":
		m["gear_slots"]["weapon"] = role_weapon(worn(m, "weapon"), r)
	for b in m.get("bag", {}).get("weapon", []):
		b["key"] = role_weapon(str(b["key"]), r)


# A member's gear from an older save: the hiring days' pieces (weapon / armour / trinket tiers 0..3) or this morning's
# one-tier sets, as head·body·weapon of about the same strength.
static func old_gear(m: Dictionary) -> Dictionary:
	var g = m.get("gear", {})
	if g is Dictionary and (g.has("head") or g.has("body") or g.has("weapon")):
		var out := {}
		for p in ["head", "body", "weapon"]:
			out[p] = clampi(int(g.get(p, 0)), 0, FORGE_REGION_ORDER.size())
		return out
	var t: int = int(m.get("set", 0))
	if not m.has("set") and g is Dictionary:
		for slot in g:
			t = maxi(t, [0, 1, 3, 5][clampi(int(g[slot]), 0, 3)])
	t = clampi(t, 0, FORGE_REGION_ORDER.size())
	return {"head": t, "body": t, "weapon": t}


# Per-piece counts from a save; a save from the one-count-per-set days gives every worn piece the set's count.
static func _load_parts(m: Dictionary, key: String, old_key: String, dflt: int) -> Dictionary:
	var out := {}
	var g := old_gear(m)
	for p in g:
		if int(g[p]) > 0:
			out[p] = int(m[key].get(p, dflt)) if m.get(key) is Dictionary else int(m.get(old_key, dflt))
	return out


# The worn piece that stands for the whole outfit in a popup: body, else head, else weapon.
static func worn_icon(m: Dictionary) -> String:
	for p in ["body", "head", "weapon"]:
		var st := gear_stats(worn(m, p))
		if st["ok"]:
			return str(st["icon"])
	return ""


# One job's wear, counted only back home: at 0 the piece comes off here, never out on the hunt (2026-12-12 사용자).
func _wear_set(m: Dictionary, x: float) -> void:
	for p in GEAR_PARTS:
		if part_tier(m, p) == 0:
			continue
		m["uses"][p] = part_uses(m, p) - 1
		if m["uses"][p] > 0:
			continue
		var st := gear_stats(worn(m, p))
		_pop("item_" + str(st["icon"]), "✗", Vector2(x, 490), 2.0)
		if m.get("gear_slots") is Dictionary:
			m["gear_slots"].erase(p)
		m["uses"].erase(p)
		m["plus"].erase(p)


# ---------- party dispatches ----------

func _update_jobs(delta: float) -> void:
	if Engine.get_process_frames() % 30 == 0: # twice a second is plenty: a region or its deep area just opened
		_new_job_offer()
	if Engine.get_process_frames() % 15 == 0 and not game_over:
		for o in job_offers.duplicate():
			var p_ids := job_party(o)
			if o.get("go", false) and can_go(o) and p_ids.all(func(mid): var mm = merc_by_id(mid); return mm != null and not mm["state"] in ["job", "rest", "train"]):
				_dispatch_party(o)
	for i in range(fallen.size() - 1, -1, -1):
		if fallen[i].has("merc"):
			fallen[i]["t"] = float(fallen[i].get("t", REVIVE_WAIT)) - delta
			if fallen[i]["t"] <= 0.0:
				revive(i, true)
	for m in mercs:
		if m["state"] == "rest":
			m["rest_t"] -= delta
			if m["rest_t"] <= 0.0:
				m["state"] = "idle"
				m["hurt"] = false
	for j in jobs.duplicate():
		if j["state"] == "taken":
			j["t"] -= delta
			if j["t"] <= 0.0: # 100%: done on the spot, no walk back (12-14 사용자)
				_finish_party_job(j)


# 승패 is rolled when the party leaves, with the same 성공률, so the 전투 화면 (battle.gd) can play out what will happen.
func roll_win(j: Dictionary) -> bool:
	if is_trade(j):
		return true
	if not j.has("win"): # also a job saved before 12-19
		var ms: Array = j.get("crew", []).map(func(id): return merc_by_id(int(id))).filter(func(m): return m != null)
		var gate := is_gate(j["monster"])
		if gate:
			j["hp0"] = gate_left(j["monster"])
		j["win"] = randf() >= party_death_risk(ms, j, j.get("supply", ""))
		if gate and not j["win"]:
			j["fall"] = clampf(GATE_HIT * party_success(ms, j) * randf_range(0.6, 1.4), GATE_HIT_MIN, 0.85)
	return j["win"]


func _finish_party_job(j: Dictionary) -> void:
	var bx := BOARD.get_center().x
	var crew_ids: Array = j.get("crew", [j.get("merc", -1)])
	var ms := []
	for mid in crew_ids:
		var mm = merc_by_id(int(mid))
		if mm != null and not mm in ms:
			ms.append(mm)
	var sup: String = j.get("supply", "")
	var p_succ := party_success(ms, j)
	if ms.is_empty() and not is_trade(j):
		_return_to_offer(j)
		return
	# 성공률 하나 (2026-12-18 사용자: 사망·부상 없음, "이미 성공률로도 실패를 보는데"): a failed job just brings nothing back
	if not roll_win(j):
		for mm in ms:
			_rest(mm)
			mm["fails"] = int(mm.get("fails", 0)) + 1
		_pop("mon_" + j["monster"], "✗", Vector2(bx, 505), 3.0)
		_report(j, false, {}, ms, null, "")
		_gate_end(j, false)
		_return_to_offer(j, false)
		return
	var got_loot := {}
	if is_trade(j):
		_receive_trade(j, bx)
	else:
		_gate_end(j, true)
		_add_progress(job_region(j))
		today["jobs"] = int(today.get("jobs", 0)) + 1
		audit["jobs"] += JOB_LEN
		if j.get("urgent", false):
			for mat in j.get("special", {}):
				materials[mat] += int(j["special"][mat])
				_pop("mat_" + mat, "×%d" % j["special"][mat], Vector2(bx, 490), 2.5)
		_count_hunt(j)
		got_loot = _offer_loot(j["monster"])
	var box := "" if is_trade(j) else _box_drop(j)
	if box != "":
		_pop("ui_gbox_" + box.get_slice("@", 1), "!", Vector2(bx, 480), 3.0)
	_report(j, true, got_loot, ms, null, "")
	if is_trade(j):
		reports[-1]["gold"] = trade_gold(j["monster"])
	reports[-1]["box"] = box
	for mm in ms: # no wear, no 장비 지급, no 강화 any more (2026-12-18 사용자)
		_rest(mm)
		_merc_success_party(mm, j, p_succ)
	_return_to_offer(j, true)


# 장비 제작 (2026-12-18 사용자: 드롭 "별로" → 재료로 골라 만듦). A made piece is "<product>@q", q = 종류 × 10 + 단계.
# 12-19 사용자 26-3 "종류도 갈리고 단계도 갈림" (강화·별은 뺌: "강화레벨이 다르니까 개별로 처리하기엔 개수가 너무 많아"):
# 투구·갑옷은 종류 0 체력형 / 1 균형형(체력 조금 + 공격 조금), 무기는 직업별 제품이 종류. 단계 0 하 · 1 중 · 2 상, 능력치 고정.
# 같은 종류·단계는 보관함에서 겹친다. 등급(테두리) = 지역, 고정.
const GEAR_STAGE_MULT := [0.8, 1.0, 1.25] # 하·중·상 (임시)
const GEAR_BAL_HP := 0.7   # 균형형: 체력 × this
const GEAR_BAL_ATK := 0.08 # 균형형: 공격 = 그 부위 체력 × this
const GEAR_BAL_MAG := 0.24 # 마력형 (12-20, 종류 2): 체력 × GEAR_BAL_HP, 마력 = 그 부위 체력 × this: the better pick only for a 마력 스킬
const GEAR_MAG_WPN := [0.5, 1.5] # 마력형 무기: 공격 · 마력 = 무기 공격 × these
var gear_bag := {}  # the guild's chest: {"key@q": count}, worn pieces are not in it
var gear_shop := {} # 대장간 진열: {"key@q": count}, 2층 visitors buy these


static func gear_base(key: String) -> String:
	return key.get_slice("@", 0)


static func gear_q(key: String) -> int: # 중(1) for a plain product key (old saves)
	return clampi(int(key.get_slice("@", 1)), 0, 22) if "@" in key else 1


static func gear_grade(key: String) -> int: # 0 일반 … 4 전설 (테두리 색) = the piece's region
	return clampi(FORGE_REGION_ORDER.find(str(PRODUCTS.get(gear_base(key), {}).get("region", ""))), 0, 4)


static func gear_kind(key: String) -> int: # 0 체력형 (무기는 공격형) · 1 균형형 (무기에는 없음) · 2 마력형
	var k := clampi(gear_q(key) / 10, 0, 2)
	return 0 if k == 1 and PRODUCTS.get(gear_base(key), {}).get("gear", "") == "weapon" else k


static func gear_stage(key: String) -> int: # 0 하 · 1 중 · 2 상
	return clampi(gear_q(key) % 10, 0, 2)


static func gear_key(base: String, kind: int, stage: int) -> String:
	return "%s@%d" % [base, kind * 10 + stage]


# Older keys (별·강화 시절, gear_v < 5) → 체력형 중.
static func _gear_v5(old: String) -> String:
	return gear_key(gear_base(old), 0, 1)


static func _roll(weights: Array) -> int:
	var r := randi_range(1, weights.reduce(func(a, b): return a + b, 0))
	for i in weights.size():
		r -= int(weights[i])
		if r <= 0:
			return i
	return 0


# 장비 상자 (12-19 사용자 32-2 "지역마다", "금은동"; 제작 대신 "로또재미랑 상자까는 재미"): a won hunt may bring one, kept until it is tapped open.
# Keys are "<region>@<0 동 · 1 은 · 2 금>", so the same ones stack. All odds 임시.
const BOX_CHANCE := 0.1            # 보스만 (12-20 사용자 "보스한테만… 10%도 충분히 많은데")
const BOX_TIER_P := [20, 50, 30]   # 동·은·금
const BOX_STAGE_P := [[70, 27, 3], [30, 50, 20], [0, 40, 60]]    # 하·중·상, by the box
var boxes := {}


static func box_odds(m: String) -> Array: # chance of a 동 · 은 · 금 box from a won hunt, 0..1 each, as the 의뢰 card shows; all 0 but for a 보스
	return BOX_TIER_P.map(func(w): return BOX_CHANCE * w / 100.0 if MONSTERS[m].get("deep", false) else 0.0)


func _box_drop(j: Dictionary) -> String: # the box a won hunt brings ("" = none)
	if not MONSTERS[j["monster"]].get("deep", false) or randf() >= BOX_CHANCE:
		return ""
	var key := "%s@%d" % [job_region(j), _roll(BOX_TIER_P)]
	boxes[key] = int(boxes.get(key, 0)) + 1
	return key


func box_count() -> int:
	return boxes.values().reduce(func(t, n): return t + int(n), 0)


static func roll_gear(tier: int, stage_p: Array) -> String: # a piece of that region (1 … 5): 부위·직업·종류 by luck, 단계 by stage_p
	var part: String = GEAR_PARTS.pick_random()
	return gear_key(part_key(part, tier, randi() % ROLES.size()), [0, 2].pick_random() if part == "weapon" else randi() % 3, _roll(stage_p))


# Opens one into the chest; returns the piece's "key@q" ("" = none of that box).
func open_box(key: String) -> String:
	if game_over or int(boxes.get(key, 0)) <= 0:
		return ""
	boxes[key] = int(boxes[key]) - 1
	if boxes[key] <= 0:
		boxes.erase(key)
	var got := roll_gear(FORGE_REGION_ORDER.find(key.get_slice("@", 0)) + 1, BOX_STAGE_P[int(key.get_slice("@", 1))])
	gear_bag[got] = int(gear_bag.get(got, 0)) + 1
	jobs_version += 1
	save_game()
	return got


# Chest ↔ 대장간 진열 (to_shop false brings one back).
func shelve_gear(key: String, to_shop := true) -> bool:
	var from: Dictionary = gear_bag if to_shop else gear_shop
	var to: Dictionary = gear_shop if to_shop else gear_bag
	if game_over or int(from.get(key, 0)) <= 0:
		return false
	from[key] = int(from[key]) - 1
	if from[key] <= 0:
		from.erase(key)
	to[key] = int(to.get(key, 0)) + 1
	jobs_version += 1
	save_game()
	return true


# 장비 입히기 (2026-12-18 사용자): a piece from the chest onto a member ("" = take it off); the old one goes back in the chest.
func equip(merc_id: int, part: String, key: String) -> bool:
	var m = merc_by_id(merc_id)
	if game_over or m == null or not part in GEAR_PARTS: # also while out or resting (12-20 사용자): that run is already rolled, so it counts from the next
		return false
	if key != "":
		var p: Dictionary = PRODUCTS.get(gear_base(key), {})
		if p.get("gear", "") != part or int(gear_bag.get(key, 0)) <= 0:
			return false
		if part == "weapon" and gear_role(key) >= 0 and gear_role(key) != role_of(str(m["sprite"])):
			return false
	var old := worn(m, part)
	if old != "":
		gear_bag[old] = int(gear_bag.get(old, 0)) + 1
	if not m.get("gear_slots") is Dictionary:
		m["gear_slots"] = {}
	if key == "":
		m["gear_slots"].erase(part)
	else:
		gear_bag[key] = int(gear_bag[key]) - 1
		if gear_bag[key] <= 0:
			gear_bag.erase(key)
		m["gear_slots"][part] = key
	m["gems"] = {} # 특징 보석: off in this trial
	jobs_version += 1
	save_game()
	return true



static func heal_cost(m: Dictionary) -> int:
	return maxi(1, revive_cost({"name": m.get("name", ""), "sprite": m.get("sprite", "")}) / HEAL_DIV)


# 치료: gold, and a hurt member is back at once.
func heal(id: int) -> bool:
	var m = merc_by_id(id)
	if game_over or m == null or m["state"] != "rest" or not m.get("hurt", false):
		return false
	var c := heal_cost(m)
	if wallet < c:
		return false
	wallet -= c
	_add_extra("치료", -c)
	m["state"] = "idle"
	m["rest_t"] = 0.0
	m["hurt"] = false
	jobs_version += 1
	return true


# How a fight ended, as the 전투 화면 plays it: [[party left, party full], [monster left, monster full]] ([] for a 교역).
func _fight_end(j: Dictionary, ms: Array, ok: bool) -> Array:
	if is_trade(j) or ms.is_empty():
		return [[], []]
	var heroes := ms.map(func(m): var e := merc_eff(m); return {"hp": e.x, "atk": maxi(e.y, 1), "dmg": skill_dmg(m)})
	var st := monster_stats(j["monster"])
	var start := maxi(1, roundi(st.x * float(j.get("hp0", 1.0)))) # a 문지기 starts with what was left of it
	var p: Dictionary = preload("res://battle.gd").plan_fight(heroes, start, 1, float(j.get("t0", job_time(j))), ok, st.y, hash("%d|%d" % [int(j["id"]), int(j.get("runs", 0))]), SKILL_EVERY, float(j.get("fall", 0.0)))
	var full := int(p["full"])
	return [[int(round(p["full"] - p["loss"])) if ok else 0, full], [0 if ok else maxi(1, int(round(start * (1.0 - float(p["units"]))))), st.x]]


func _report(j: Dictionary, ok: bool, loot: Dictionary, ms: Array, hurt = null, gear := "") -> void:
	var pots := {} # 들고 간 물약 (12-18 사용자: 보고서에 차감된 물약도)
	for k in ["supply", "stamina"]:
		var key := str(j.get(k, ""))
		if key != "" and PRODUCTS.has(key):
			pots[key] = int(pots.get(key, 0)) + (maxi(1, int(j.get("supply_n", 1))) if k == "supply" else 1)
	var end := _fight_end(j, ms, ok)
	reports.append({"day": day_of(game_time), "monster": j["monster"], "ok": ok, "loot": loot.duplicate(), "job": int(j["id"]),
		"run": int(j.get("runs", 0)) + 1, "hp": end[0], "mhp": end[1],
		"hurt": merc_label(hurt) if hurt != null else "", "party": ms.map(func(x): return merc_label(x)), "potions": pots, "gear": gear})
	while reports.size() > REPORTS_KEEP:
		reports.pop_front()
	reports_unread += 1


# A trade sets off: its goods leave the warehouse first, then the shelves.
func _send_trade_goods(j: Dictionary, x: float) -> void:
	var g: Dictionary = TRADES[j["monster"]]["give"]
	for k in g:
		for n in int(g[k]):
			_spend_one(k)
		_pop("item_" + k, "-%d" % g[k], Vector2(x, 480), 2.0)


# A trade comes home with its gold.
func _receive_trade(j: Dictionary, x: float) -> void:
	var g := trade_gold(j["monster"])
	wallet += g
	stats["sales"] += g
	_add_extra("교역", g)
	_pop("ui_gold", "+%dG" % g, Vector2(x, 490), 2.5)


# ---------- pub ----------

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


const PUB_TABLES := 4 # scenery only: guests don't sit (2026-12-14 사용자), so the 테이블·의자 gifts are gone
const PUB_MAX := 8    # pub guests at once


# Guests wander their area and stop now and then (2026-12-14 사용자: no standing at one display or seat).
static func shop_spot() -> float:
	return randf_range(SHOP_X - 16.0, BUILDING_END - 24.0)


static func forge_spot() -> float:
	return randf_range(WORKSHOP_X + 20.0, STAIR_TOP_X - 16.0)


static func pub_spot() -> float:
	return randf_range(PUB_X + 60.0, BUILDING_END - 20.0)


const HOP_TIME := 0.35 # the little jump when they buy or get their order


func _hop(c: Dictionary) -> void:
	c["hop_at"] = Time.get_ticks_msec() / 1000.0


# The one pub rule (2026-12-14 사용자): an ordinary visitor walking in goes up for a drink this often.
const PUB_CHANCE := 0.3


func pub_chance() -> float:
	return PUB_CHANCE * fest_boost("pub") * (1.0 + RELIC_BONUS * relic_n("pub"))


# Sends a visitor up to a free pub seat; false when there is none (or no 맥주 yet, or night).
func _try_pub(c: Dictionary) -> bool:
	var inside := customers.filter(func(x): return x["state"] in ["to_pub", "pub", "pub_eat"]).size()
	if not dish_open("beer") or inside >= PUB_MAX or is_night(): # no pub guests before 맥주 is learned
		return false
	c["state"] = "to_pub"
	records["pub"] += 1
	c["stops"] = randi_range(1, 2)
	_go(c, Vector2(pub_spot(), F2_FEET))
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


# Top of the game strip, over the sky: the guild's rank emblem and name on the left, the gold on the right.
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
	var shown_name: String = guild_name
	var shown_rank: String = rank_name()
	var emblem: Texture2D = props.get("ui_rank_" + shown_rank)
	if emblem != null:
		draw_texture_rect(emblem, Rect2(band.position + Vector2(3, 1), Vector2(20, 20)), false)
	else:
		draw_string(font, band.position + Vector2(6, 16), shown_rank, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 0.85, 0.4))
	draw_string(font, band.position + Vector2(28, 16), shown_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 0.92, 0.75))
	# "?" by the name: tap for the promotion gauges
	var qx := band.position.x + 34 + font.get_string_size(shown_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	name_rect = Rect2(band.position.x, band.position.y, qx - band.position.x - 2, 22)
	rank_help_rect = Rect2(qx, band.position.y + 3, 16, 16)
	draw_circle(rank_help_rect.get_center(), 7.5, Color(0.95, 0.8, 0.35, 0.9))
	draw_string(font, rank_help_rect.position + Vector2(4.5, 13), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.15, 0.1, 0.05))
	var fe := fest_now() # today's festival (no weather icon: weather is only scenery, 2026-12-13 사용자)
	if fe >= 0:
		var wx := rank_help_rect.end.x + 8
		var et: Texture2D = props.get("ui_star")
		if et != null:
			draw_texture_rect(et, Rect2(wx, band.position.y + 2, 18, 18), false)
		var adname := ", ".join(fest_targets().filter(func(ad): return not MONSTERS.has(ad)).map(func(ad): return PRODUCTS[ad]["name"] if PRODUCTS.has(ad) else DISHES[ad]["name"]))
		var tip: String = str(FESTS[fe]["name"]) + (" · %s +%d%%" % [adname, int(FEST_AD * 100)] if adname != "" else "")
		hud_tips.append([Rect2(wx, band.position.y, 20, 22), tip])
	# right of the band: gold, then the day and the clock (laid out right to left)
	var h := hour_of(game_time)
	var x := band.end.x - 6
	if is_night(): # the night clock steps by 30 minutes (2026-12-14 사용자)
		h = floorf(h * 2.0) / 2.0
	var clock := "%d일차 %02d:%02d" % [day_of(game_time), int(h), int(fmod(h, 1.0) * 60.0)]
	x -= font.get_string_size(clock, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	draw_string(font, Vector2(x, band.position.y + 16), clock, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.85, 0.9, 1.0))
	x -= 16
	var sea := season_of(day_of(game_time)) # the season's mark by the clock, not a clock (2026-12-14 사용자)
	var tod: Texture2D = props.get("ui_season_%d" % sea, props.get("ui_clock"))
	if tod != null:
		draw_texture_rect(tod, Rect2(x, band.position.y + 4, 14, 14), false)
	hud_tips.append([Rect2(x, band.position.y, seg - x, 22), SEASON_NAMES[sea] + (" · 밤" if is_night() else "")])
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
	if _try_inn(c):
		return
	c["state"] = "pub_exit"
	_go(c, Vector2(BUILDING_X + 10, STAND_Y))


# One pub guest: wander the pub, stop, order once from the menu (it comes at once, with a hop), go home.
func _update_pub_guest(c: Dictionary, delta: float) -> void:
	match c["state"]:
		"to_pub": # at a spot: a moment's pause
			c["state"] = "pub"
			c["timer"] = randf_range(0.6, 1.4)
		"pub":
			if is_night(): # closing time: the pub empties (a few go up to the inn)
				_leave_pub(c)
				return
			c["timer"] -= delta
			if c["timer"] > 0.0:
				return
			if c["stops"] > 0: # on a little further
				c["stops"] -= 1
				c["state"] = "to_pub"
				_go(c, Vector2(pub_spot(), F2_FEET))
				return
			c["orders"] = 0
			_order_pub(c)
			if not c.get("served", false): # nothing on the menu can be made
				_leave_pub(c, "sad")
				return
			c["state"] = "pub_eat"
			c["stay"] = PUB_EAT
		"pub_eat":
			c["stay"] -= delta
			if c["stay"] <= 0.0 or is_night():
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


static func dish_main(key: String) -> String:
	return DISHES[key]["needs"].keys()[0]


# The plain recipe's free slots: everything but the main ingredient, one unit a slot.
# One slot per side ingredient, never the same one twice (12-14 사용자: 똑같은 게 두 개면 안 됨).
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
	return {"level": 0, "slots": dish_default_slots(key), "sold": 0, "gold": 0}


func have_ingredient(x: String) -> int:
	return materials[x] if MATERIALS.has(x) else have_unit(x)


func dish_open(key: String) -> bool:
	if key == "beer": # its own research now, pressed by hand (2026-12-13 사용자)
		return rlv("r_beer") > 0
	if DISHES[key].has("season"): # the seasonal menu comes with the pub (2026-12-12)
		return lv("pub") > 0
	return rlv("r_" + key) > 0 or dishes[key]["level"] > 0 # taught by recipe research in the 연금실


func dish_appeal(key: String, board: Array = menu_board) -> int:
	var a := 0 if DISHES[key].get("drink", false) else menu_deco_appeal(board) # 데코 on the 메뉴판 lifts every dish and 반찬
	for x in dishes[key]["slots"]:
		a += ingredient_appeal(x)
	return a


func dish_price_now(key: String, board: Array = menu_board) -> int:
	var drink: bool = DISHES[key].get("drink", false)
	var food := (1.0 if drink else DISH_PRICE_RATE * fest_boost("dish")) * fest_price(key) # the festival poster's ad and 허수아비
	return maxi(1, int(round((int(DISHES[key]["price"]) + APPEAL_GOLD * (dish_appeal(key, board) - dish_base_appeal(key))) * food * (1.0 + TROPHY_BONUS * trophy_n("pub" if drink else "dish")))))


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
	return true # no gold check: the plate pays for itself


func dish_ready(k: String) -> bool:
	return _have_all(dish_needs(k))


static func deco_appeal(x: String) -> int:
	return int(PRODUCTS[x]["deco"]) if x != "" else 0


# ---------- 호프 메뉴판 (12-15 사용자): 판 = 메뉴. 5×5, zones fixed like a set tray: 요리 bottom-left 3×3 (the main
# dish sits nearest), 샐러드 ("side") above it 3×2, 디저트 top-right 2×3, 음료 bottom-right 2×2; the 데코 has one spot
# of its own on the top plank (MENU_DECO, after the 25 cells). ----------
const MENU_GRID := Vector2i(5, 5)
const MENU_SPLIT := [2, 3] # the row each side's lower zone starts at: left (샐러드 | 요리), right (디저트 | 음료)
const MENU_DECO := 25


static func menu_zone(i: int) -> String:
	if i == MENU_DECO:
		return "deco"
	var x := i % MENU_GRID.x
	var y := i / MENU_GRID.x
	if x < 3:
		return "side" if y < MENU_SPLIT[0] else "food"
	return "dessert" if y < MENU_SPLIT[1] else "drink"


# 12-15 사용자: one thing per zone (요리·반찬·음료·데코 하나씩), kept in the zone's first cell.
static func menu_anchor(zone: String) -> int:
	for i in MENU_DECO + 1:
		if menu_zone(i) == zone:
			return i
	return -1


static func menu_kind(key: String) -> String:
	if PRODUCTS.has(key):
		return "deco" if PRODUCTS[key].has("deco") else ""
	if not DISHES.has(key):
		return ""
	return "drink" if DISHES[key].get("drink", false) else "side" if DISHES[key].get("side", false) else "dessert" if DISHES[key].get("dessert", false) else "food"


func on_menu(key: String) -> bool: # on the 세트 being looked at
	return key in menu_board


# Puts a dish, drink, 반찬 or 데코 on cell i of its zone. One already on the board swaps places; a new 데코 is made
# (from materials) as it goes up, and what it pushes off goes back (a 데코 to the warehouse).
func menu_place(i: int, key: String) -> bool:
	if i < 0 or i >= menu_board.size() or menu_kind(key) == "" or menu_kind(key) != menu_zone(i):
		return false
	i = menu_anchor(menu_zone(i)) # anywhere in the zone means its one place
	if not (unlocked(key) if PRODUCTS.has(key) else dish_open(key)):
		return false
	var from := menu_board.find(key)
	if from == i:
		return true
	if from < 0 and PRODUCTS.has(key):
		if have_unit(key) <= 0 or int(backroom.get(key, 0)) <= 0 and wallet < gold_cost(key): # a 데코 is not sold: never on credit
			return false
		_spend_one(key)
	if from >= 0:
		menu_board[from] = menu_board[i]
	else:
		_menu_drop(menu_board[i])
	menu_board[i] = key
	_recount()
	save_game()
	return true


func menu_remove(i: int) -> void:
	if i >= 0 and i < menu_board.size():
		i = menu_anchor(menu_zone(i))
		_menu_drop(menu_board[i])
		menu_board[i] = ""
		_recount()
		save_game()


func _menu_drop(key: String) -> void:
	if key != "" and PRODUCTS.has(key):
		backroom[key] += 1 # a 데코 taken down is kept


func _menu_auto(key: String) -> void: # a newly learned recipe takes the first free cell of its zone
	if on_menu(key) or menu_kind(key) == "":
		return
	var i := menu_anchor(menu_kind(key))
	if menu_board[i] == "":
		menu_board[i] = key


func menu_deco_appeal(board: Array = menu_board) -> int:
	var a := 0
	for k in board:
		if menu_kind(k) == "deco":
			a += deco_appeal(k)
	return a


# What a zone can serve right now: on the board, learned, in season, the ingredients in.
func _menu_ready(zone: String) -> Array:
	return menu_board.filter(func(k): return k != "" and menu_kind(k) == zone and dish_open(k) and in_season(k) and dish_ready(k))


# Takes one serving's ingredients and returns its price.
func _plate(k: String) -> int:
	var needs := dish_needs(k)
	for x in needs:
		if MATERIALS.has(x):
			materials[x] -= needs[x]
		else:
			for i in int(needs[x]):
				_spend_one(x)
	_recount()
	return dish_price_now(k)


# One order lands on the guest's table at once (2026-12-14 사용자: no cooking wait, they get it and go).
func _serve_order(o: Dictionary) -> void:
	staff_act["staff_bartender"] = STAFF_ACT # the bartender cheers it out
	var c: Dictionary = o["guest"]
	var g: int = o["gold"]
	var d: Dictionary = dishes[o["key"]]
	d["sold"] += 1
	records["dish"] += 1
	d["gold"] += g
	wallet += g
	stats["sales"] += g
	_add_extra("요리 매출", g)
	_merc_use(c, g)
	audit["pub"] += 1 # 호프 판매 수: each dish or drink served (승급 조건, 12-17)
	_served({"guest": c, "icon": "dish_" + o["key"], "text": "+%dG" % g}) # no carrying (2026-12-14 사용자)
	c["served"] = true
	c["orders"] = int(c.get("orders", 1)) - 1
	_hop(c)
	if c["orders"] <= 0 and randf() < 0.3:
		_emote(c, ["happy", "drunk", "music"].pick_random())


# Any dish or drink recipe learned? (the 요리 tab and the stove behind the bar show up with the first one)
func can_cook() -> bool:
	return DISHES.keys().any(func(k): return dish_open(k))


func _served(s: Dictionary) -> void:
	var c: Dictionary = s["guest"]
	popups.append({"text": s["text"], "icon": s["icon"], "pos": Vector2(c["x"], c.get("y", F2_FEET) - 52), "t": 1.4, "ding": true})
	_emote(c, "love")


# A pub guest orders one 세트 (12-21 사용자 "낱개로 팔지 않아. 다 세트로"): one of those 판매 중 whose ingredients
# are all in, the dearer ones more often.
func _order_pub(c: Dictionary) -> void:
	var ready := menu_sets.filter(func(s): return s["on"] and set_ready(s["board"]))
	if ready.is_empty():
		return
	var w := {}
	for i in ready.size():
		w[str(i)] = 2.0 + set_price(ready[i]["board"])
	_serve_set(c, ready[int(weighted_pick(w, randf()))]["board"])


# ---------- 세트 메뉴 (12-21 사용자): a 메뉴판 is one 세트; many of them in a list, only those 판매 중 are ordered ----------
const SET_REGION_BONUS := 0.1 # 같은 지역 요리 2개마다 (12-21 사용자: 시너지는 일단 이것만; 맛 is for later, here only)
const SET_SLOTS := 3 # 세트 칸 at the start; 연구 [세트 칸] adds one a level (12-21 사용자: [+] 없이 빈 칸만, 연구로)


func menu_set_cap() -> int: # 판매 중 at once: E 2 · D 3 · C 4 · B 5
	return rep_level() + 1


func menu_on_count() -> int:
	return menu_sets.filter(func(s): return s["on"]).size()


static func set_dishes(board: Array) -> Array:
	return board.filter(func(k): return k != "" and DISHES.has(k))


static func set_synergy(board: Array) -> float:
	var n := {}
	for k in set_dishes(board):
		var r: String = DISHES[k]["region"]
		n[r] = int(n.get(r, 0)) + 1
	var s := 0.0
	for r in n:
		s += int(n[r]) / 2 * SET_REGION_BONUS
	return s


func set_needs(board: Array) -> Dictionary:
	var out := {}
	for k in set_dishes(board):
		var nd := dish_needs(k)
		for x in nd:
			out[x] = int(out.get(x, 0)) + int(nd[x])
	return out


func set_ready(board: Array) -> bool:
	var ds := set_dishes(board)
	return not ds.is_empty() and ds.all(func(k): return dish_open(k) and in_season(k)) and _have_all(set_needs(board))


func set_price(board: Array) -> int:
	var g := 0
	for k in set_dishes(board):
		g += dish_price_now(k, board)
	return int(round(g * (1.0 + set_synergy(board))))


func _serve_set(c: Dictionary, board: Array) -> void:
	var g := set_price(board)
	var ds := set_dishes(board)
	for k in ds:
		_plate(k)
		dishes[k]["sold"] += 1
		records["dish"] += 1
		audit["pub"] += 1 # 호프 판매 수: each dish or drink served (승급 조건, 12-17)
	dishes[ds[0]]["gold"] += g
	staff_act["staff_bartender"] = STAFF_ACT
	wallet += g
	stats["sales"] += g
	_add_extra("요리 매출", g)
	_merc_use(c, g)
	var face: String = ds.filter(func(k): return menu_kind(k) == "food").front() if ds.any(func(k): return menu_kind(k) == "food") else ds[0]
	_served({"guest": c, "icon": "dish_" + face, "text": "+%dG" % g})
	c["served"] = true
	_hop(c)
	if randf() < 0.3:
		_emote(c, ["happy", "drunk", "music"].pick_random())


func menu_set_pick(i: int) -> void:
	if i >= 0 and i < menu_sets.size():
		menu_cur = i
		menu_board = menu_sets[i]["board"]


func menu_slot_count() -> int:
	return SET_SLOTS + lv("set_slots")


func _pad_sets() -> void: # empty 세트 칸 up to what the research allows
	while menu_sets.size() < menu_slot_count():
		var b := []
		b.resize(MENU_DECO + 1)
		b.fill("")
		menu_sets.append({"board": b, "on": false})


func menu_set_toggle(i: int) -> bool:
	if i < 0 or i >= menu_sets.size() or not menu_sets[i]["on"] and (menu_on_count() >= menu_set_cap() or set_dishes(menu_sets[i]["board"]).is_empty()):
		return false
	menu_sets[i]["on"] = not menu_sets[i]["on"]
	save_game()
	return true


func menu_set_clear(i: int) -> void: # empties the 칸 (it stays); its 데코 goes back to the warehouse
	if i < 0 or i >= menu_sets.size():
		return
	for k in menu_sets[i]["board"]:
		_menu_drop(k)
	menu_sets[i]["board"].fill("")
	menu_sets[i]["on"] = false
	save_game()


func _menu_pick(keys: Array) -> String:
	var weights := {}
	for k in keys:
		weights[k] = 2.0 + dish_appeal(k)
	return weighted_pick(weights, randf())


func _cook_order(c: Dictionary, k: String) -> void:
	c["orders"] = int(c.get("orders", 0)) + 1
	_serve_order({"key": k, "guest": c, "gold": _plate(k)})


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
		if s["auto"] and not PRODUCTS[k].get("craft", false) and stock[k] + backroom[k] + on_the_way(k) == 0 				and wallet >= PRODUCTS[k]["box_cost"]:
			order(k)


# ---------- loot buying ----------

static func mat_haul(m: String) -> int:
	return HAUL[0] if m in BASE_MATS else HAUL[2] if m == "gem" else HAUL[1]


static func hunt_haul(monster: String) -> Dictionary: # {material: how many} one won hunt brings
	var out := {}
	for m in MONSTERS[monster]["loot"]:
		out[m] = mat_haul(m)
	return out


func loot_mat_range(j: Dictionary) -> Dictionary: # for the card, which shows "low~high": one number, always the same now
	var out := hunt_haul(j["monster"])
	for m in out:
		out[m] = Vector2i(out[m], out[m])
	return out


# A hunt's haul is free: part of its reward (2026-12-14 사용자).
func _offer_loot(monster: String) -> Dictionary:
	var bundle := hunt_haul(monster)
	for mat in bundle:
		materials[mat] += bundle[mat]
		_pop("mat_" + mat, "×%d" % bundle[mat], Vector2(140, 470), 1.6)
	return bundle


# ---------- attic inn (다락방) ----------
# A room is a 4×3 grid seen from above in the panel (tap-tap like the shelves): beds (2×1) sleep a guest each,
# decorations (1×1) only add appeal. At the day's close every bed pays INN_BASE + the room's appeal (beds are
# taken as always full; the night guests on screen are only for show). Furniture is made on the smith's line.
const INN_GRID := Vector2i(5, 5) # 12-16 사용자: 5×5, whole-room fee; 12-21 사용자: 1인실, the bed goes anywhere
const INN_BASE := 8
const FURN_DAYS := 20 # a piece pays itself back in this many nights (임시)
const INN_BEDS := 1 # 1인실 (12-21 사용자 "1인실이 4개")
const INN_BED_ANCHORS := [] # no fixed bed spots any more
const INN_X0 := 76.0   # the attic room: the left of 2층, where the warehouse crates stood
const INN_X1 := 164.0
const INN_FRONT_W := 96.0     # one room's front wall (art/building/inn_front.png)
const INN_FRONT_X1 := 620.0   # 3층 right end: the rooms' doors stand side by side from here leftwards (2026-12-12 사용자)
const INN_DOOR_X := INN_FRONT_X1 - INN_FRONT_W / 2.0 # 방1's door, rightmost: the one sleepers go through
const FURNITURE := {
	"bed_straw": {"name": "짚 침대", "bed": true, "appeal": 1, "grade": 0, "rank": 0, "mats": {}, "base": {}},
	"bed_wood": {"name": "나무 침대", "bed": true, "appeal": 2, "grade": 0, "rank": 1, "mats": {}, "base": {}},
	"bed_feather": {"name": "깃털 침대", "bed": true, "appeal": 3, "grade": 1, "rank": 1, "mats": {}, "base": {}},
	"bed_dragon": {"name": "용비늘 침대", "bed": true, "appeal": 5, "grade": 2, "rank": 3, "mats": {}, "base": {}},
	"deco_plant": {"name": "화분", "bed": false, "appeal": 2, "grade": 0, "rank": 0, "mats": {}, "base": {}, "shape": "v2"},
	"deco_candle": {"name": "촛대", "bed": false, "appeal": 1, "grade": 0, "rank": 0, "mats": {}, "base": {}},
	"deco_lamp": {"name": "수정등", "bed": false, "appeal": 4, "grade": 1, "rank": 2, "mats": {}, "base": {}},
	"deco_table": {"name": "탁자", "bed": false, "appeal": 2, "grade": 0, "rank": 1, "mats": {}, "base": {}, "shape": "h2"},
	"deco_wardrobe": {"name": "옷장", "bed": false, "appeal": 2, "grade": 0, "rank": 2, "mats": {}, "base": {}, "shape": "v2"},
	# 12-15 사용자: 후반에도 열 가구 (새 재료)
	"fur_stool": {"name": "토끼털 의자", "bed": false, "appeal": 2, "grade": 0, "rank": 1, "mats": {}, "base": {}},
	"bookshelf": {"name": "책장", "bed": false, "appeal": 5, "grade": 1, "rank": 2, "mats": {}, "base": {}, "shape": "h3"},
	"bone_chair": {"name": "뼈 의자", "bed": false, "appeal": 3, "grade": 1, "rank": 3, "mats": {}, "base": {}},
	"bed_silk": {"name": "비단 침대", "bed": true, "appeal": 4, "grade": 1, "rank": 3, "mats": {}, "base": {}},
	"deco_frostlamp": {"name": "서리 등", "bed": false, "appeal": 6, "grade": 2, "rank": 4, "mats": {}, "base": {}, "shape": "v2"},
	"deco_brazier": {"name": "화로", "bed": false, "appeal": 7, "grade": 2, "rank": 4, "mats": {}, "base": {}, "shape": "h2"},
	"bed_royal": {"name": "왕실 침대", "bed": true, "appeal": 7, "grade": 2, "rank": 4, "mats": {}, "base": {}},
	"deco_statue": {"name": "용 조각상", "bed": false, "appeal": 10, "grade": 2, "rank": 4, "mats": {}, "base": {}, "shape": "sq2"},
	# 12-19 사용자: "칸 모양을 매대처럼 다양하게" — 새 10종 (매력·재료·등급은 임시)
	"deco_chest": {"name": "보물 상자", "bed": false, "appeal": 3, "grade": 1, "rank": 2, "mats": {}, "base": {}},
	"deco_globe": {"name": "지구본", "bed": false, "appeal": 4, "grade": 1, "rank": 2, "mats": {}, "base": {}, "shape": "h2"},
	"deco_bathtub": {"name": "욕조", "bed": false, "appeal": 4, "grade": 1, "rank": 2, "mats": {}, "base": {}, "shape": "h2"},
	"deco_piano": {"name": "피아노", "bed": false, "appeal": 5, "grade": 1, "rank": 3, "mats": {}, "base": {}, "shape": "h2"},
	"deco_sofa": {"name": "소파", "bed": false, "appeal": 5, "grade": 1, "rank": 2, "mats": {}, "base": {}, "shape": "L3"},
	"deco_roundtable": {"name": "둥근 식탁", "bed": false, "appeal": 5, "grade": 1, "rank": 2, "mats": {}, "base": {}, "shape": "sq2"},
	"deco_fireplace": {"name": "벽난로", "bed": false, "appeal": 7, "grade": 2, "rank": 3, "mats": {}, "base": {}, "shape": "h3"},
	"deco_aquarium": {"name": "수조", "bed": false, "appeal": 7, "grade": 2, "rank": 3, "mats": {}, "base": {}, "shape": "v3"},
	"deco_weaponrack": {"name": "무기 걸이", "bed": false, "appeal": 7, "grade": 2, "rank": 3, "mats": {}, "base": {}, "shape": "T4"},
	"deco_bigrug": {"name": "큰 카펫", "bed": false, "appeal": 8, "grade": 2, "rank": 3, "mats": {}, "base": {}, "shape": "r23"},
}
# Floor piece shapes (no turning). ㄴ·T 모양도 됨 (12-19 사용자가 12-12 "ㄱ·ㄴ 없음"을 뒤집음). 모두 가운데 3줄(x 1~3)에 들어감.
const FURN_SHAPES := {"1": [Vector2i(0, 0)], "h2": [Vector2i(0, 0), Vector2i(1, 0)], "v2": [Vector2i(0, 0), Vector2i(0, 1)],
	"h3": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)], "v3": [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2)],
	"L3": [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)], "sq2": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)],
	"r23": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)],
	"T4": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1)]}


# The room is laid out seen from above (2026-12-11): a bed stands two cells tall, head up, foot down.
static func furn_shape(key: String) -> Array:
	return [Vector2i(0, 0), Vector2i(0, 1)] if FURNITURE[key]["bed"] else FURN_SHAPES[FURNITURE[key].get("shape", "1")]


# Where a piece may go: "bed" or "floor". No wall pieces and no rugs (2026-12-12 사용자).
static func furn_spot(key: String) -> String:
	return "bed" if FURNITURE[key]["bed"] else "floor"


# Beds sit in the four corners of the 5×5 room; floor decorations go freely on any of the remaining 17 cells.
static func furn_cell_ok(key: String, cell: Vector2i) -> bool:
	if cell.y < 0 or cell.y >= INN_GRID.y or cell.x < 0 or cell.x >= INN_GRID.x:
		return false
	return furn_shape(key).all(func(o): var c: Vector2i = cell + o; return c.x >= 0 and c.x < INN_GRID.x and c.y >= 0 and c.y < INN_GRID.y)


static func furn_cells(b: Dictionary) -> Array:
	return furn_shape(b["key"]).map(func(o): return o + Vector2i(b["x"], b["y"]))


# Whether a piece fits at cell in a room already holding blocks (block index ignore skipped).
static func inn_fits(blocks: Array, key: String, cell: Vector2i, ignore := -1) -> bool:
	if not furn_cell_ok(key, cell):
		return false
	var used := {}
	for i in blocks.size():
		if i != ignore:
			for c in furn_cells(blocks[i]):
				used[c] = true
	return furn_shape(key).all(func(o): return not used.has(cell + o))


func inn_room_count() -> int:
	return 1 + lv("inn_rooms") if lv("inn") > 0 else 0


# Can this piece be made now? (the attic is built and the guild's rank has reached it)
func furniture_open(key: String) -> bool:
	return lv("inn") > 0 and lv("workshop") > 0 and rep_level() >= int(FURNITURE[key]["rank"]) # "rank" = 길드 등급 (12-15 사용자: 시설 등급 없앰)


func room_beds(r: int) -> int:
	return inn_rooms[r]["blocks"].filter(func(b): return FURNITURE[b["key"]]["bed"]).size()


func room_appeal(r: int) -> int:
	var a := 0
	for b in inn_rooms[r]["blocks"]:
		a += int(FURNITURE[b["key"]]["appeal"])
	return a


# Whole-room nightly fee (12-16 사용자: 자리세 폐지): 0 without any bed, else (beds × INN_BASE + total furniture appeal) × trophy bonus.
static func room_price_of(blocks: Array, trophies := 0) -> int:
	var beds := 0
	var appeal := 0
	for b in blocks:
		appeal += int(FURNITURE[b["key"]]["appeal"])
		if FURNITURE[b["key"]]["bed"]:
			beds += 1
	return int(round((beds * INN_BASE + appeal) * (1.0 + TROPHY_BONUS * trophies))) if beds > 0 else 0


func room_price(r: int) -> int:
	return room_price_of(inn_rooms[r]["blocks"], trophy_n("inn"))


func inn_income() -> int: # what the open rooms pay at the day's close
	var g := 0
	for r in inn_room_count():
		g += room_price(r)
	return g


# Tap-tap placing in a room: puts a piece at cell, taking off whatever is in the way (back to the made pile).
# from_i = a block already in this room to move there; without it a made piece is taken from the pile.
func inn_place(r: int, key: String, cell: Vector2i, from_i := -1) -> bool:
	if r < 0 or r >= inn_room_count() or not FURNITURE.has(key):
		return false
	var blocks: Array = inn_rooms[r]["blocks"]
	var moving = blocks[from_i] if from_i >= 0 and from_i < blocks.size() else null
	if moving == null and not furn_ready(key):
		return false
	if not furn_cell_ok(key, cell):
		return false
	var cells := {}
	for o in furn_shape(key):
		cells[cell + o] = true
	if FURNITURE[key]["bed"] and moving == null and blocks.filter(func(b): return FURNITURE[b["key"]]["bed"] \
			and not furn_cells(b).any(func(c): return cells.has(c))).size() >= INN_BEDS:
		return false # a full room: a new bed only goes over one of its beds
	for i in range(blocks.size() - 1, -1, -1): # what is in the way on the same layer goes back to the pile
		if blocks[i] != moving and furn_cells(blocks[i]).any(func(c): return cells.has(c)):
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
	var x := INN_X0 + (clampi(int(b["x"]), 0, INN_GRID.x - 1) + 0.5) * inn_cell_w() # wall pieces sit just outside the floor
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
			staff_act["staff_inn"] = STAFF_ACT # the sheep hands over a key, then bows
			_go(c, Vector2(INN_DOOR_X, F3_FEET)) # up to 3층 and in through the door; the room itself is not drawn
			return true
	return false


func _settle_inn() -> void:
	for r in inn_room_count():
		records["inn"] += room_beds(r) # bed-nights
	var g := int(round(inn_income() * fest_boost("inn"))) # 촛불 화환 (the day closes before the clock turns)
	if g > 0:
		wallet += g
		stats["sales"] += g
		_add_extra("여관", g)


# ---------- workshop ----------

static func craft_station(key: String) -> String:
	if FEST_PARTS.has(key): # poster parts: the alchemist's paper and paint
		return "alchemy"
	return "smith" if FURNITURE.has(key) or PRODUCTS[key].has("gear") or PRODUCTS[key].has("deco") else "alchemy"


# The line (smith or alchemist) that makes this good.
func craft_line(key: String) -> Dictionary:
	return crafting if craft_station(key) == "smith" else brewing


# Furniture and poster parts, by hand: done at once (2026-12-14 사용자: 제작 시간 없음).
func craft_one(key: String) -> bool:
	if not piece_makeable(key):
		return false
	var u: Dictionary = FEST_PARTS[key] if FEST_PARTS.has(key) else FURNITURE[key]
	try_consume(materials, u["mats"])
	wallet -= craft_cost(key)
	for k in u.get("base", {}):
		for i in int(u["base"][k]):
			_spend_one(k)
	records["craft"] += 1
	staff_act["staff_smith"] = STAFF_ACT # holds it up, then wipes her brow
	furniture[key] = int(furniture.get(key, 0)) + 1 # furniture and poster parts wait in the pile
	_pop("item_" + key, "+1", Vector2(WORKSHOP_X + 50, WORKSHOP_FEET - 40), 1.2)
	return true


static func craft_keys() -> Array:
	return RECIPES.keys() + UPGRADED.keys() + FURNITURE.keys() + FEST_PARTS.keys() \
		+ PRODUCTS.keys().filter(func(x): return not PRODUCTS[x].get("craft", false) and PRODUCTS[x]["storage"] != "pub") # bought goods: a priority with no effect, so 제작 [상품] looks the same (12-15 사용자)


# Furniture / a poster part can be made now: open, its goods there, and materials left over by higher priorities.
func piece_makeable(key: String) -> bool:
	if game_over or lv("workshop") == 0 or not (FEST_PARTS.has(key) and fest_part_open(key) or FURNITURE.has(key) and furniture_open(key)):
		return false
	var u: Dictionary = FEST_PARTS[key] if FEST_PARTS.has(key) else FURNITURE[key]
	var base: Dictionary = u.get("base", {})
	var left := _free_mats(key)
	return wallet >= gold_cost(key) and base.keys().all(func(k): return have_unit(k) >= int(base[k])) and u["mats"].keys().all(func(m): return int(left.get(m, 0)) >= int(u["mats"][m]))


# A piece can go on its board: one in the pile (taken off a board) or one made right then.
func furn_ready(key: String) -> bool: # 가구 is bought in 상점 only (12-21 사용자 19-1): the board places what is owned
	return int(furniture.get(key, 0)) > 0 if FURNITURE.has(key) else int(furniture.get(key, 0)) > 0 or piece_makeable(key)


static func recipe_gold_cost(k: String) -> int:
	return int(RECIPE_GOLD_COST.get(UPGRADED[k]["region"], 500))


# Unlocks an UPGRADED good's recipe for gold, once its region is open.
func learn_recipe(k: String) -> bool:
	if not UPGRADED.has(k) or k in learned_recipes:
		return false
	var gcost := recipe_gold_cost(k)
	if not region_open(UPGRADED[k]["region"]) or wallet < gcost:
		return false
	wallet -= gcost
	_add_extra("레시피", -gcost)
	learned_recipes.append(k)
	_celebrate("!", "", "item_" + k)
	save_game()
	return true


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


func _return_items(c: Dictionary) -> void:
	for item in c["items"]:
		put_unit(item["key"])
	c["items"] = []


func _leave(c: Dictionary, emote := "") -> void:
	if emote != "":
		_emote(c, emote)
	c["state"] = "leave"
	c["target"] = DOOR_X


func _spawn_customer() -> void:
	var type := "normal" # one kind of shopper (2026-12-14 사용자: 단골·급한 손님 없앰, 겉모습만 여러 가지)
	var region := ""
	var job := -1
	var merc = null
	if randf() < 0.66: # idle guild members still visit to shop 1F and buy gear at 2F forge
		var idle := mercs.filter(func(m): return m["state"] == "idle")
		if not idle.is_empty():
			merc = idle.pick_random()
			type = "quest"
			region = unlocked_regions.pick_random()
			merc["state"] = "visit"

	var c := {"x": DOOR_X, "y": STAND_Y, "target": DOOR_X, "type": type, "region": region, "job": job, "state": "queue", "items": [],
		"merc": merc["id"] if merc != null else -1,
		"sprite": _visitor_sprite(type, region), "left": false, "timer": 0.0, "msg": "sad"}
	customers.append(c)
	stats["visits"] += 1
	if merc != null:
		c["sprite"] = merc["sprite"]
		c["merc_id"] = merc["id"]
		c["veiled"] = not merc.get("revealed", true)

	# some come only for a drink: the only way into the pub; a full pub sends them shopping
	if type == "normal" and dish_open("beer") and randf() < pub_chance():
		if _try_pub(c):
			return
		_emote(c, "sad", 2.0) # the pub is full

	var wishes := []
	var avail := PRODUCTS.keys().filter(func(k): return displayed(k) and not PRODUCTS[k].has("gear") and in_season(k))
	if type == "quest":
		var r: Dictionary = REGIONS[region]
		for i in randi_range(r["items"][0], r["items"][1]) if not avail.is_empty() else 0:
			wishes.append(avail.pick_random()) # no regional wish list any more: whatever is on the shelves
	else:
		var count := randi_range(2, 4)
		for i in count if not avail.is_empty() else 0:
			wishes.append(avail.pick_random())

	# shoppers decide at the shelves (see _browse_decide); nothing is taken yet
	c["wishes"] = wishes
	c["state"] = "browse"
	c["stops"] = randi_range(2, 4)
	_next_browse_stop(c)


# Which basic item on this shopper's list the upgraded good k would replace ("" if none).
func _base_wished(c: Dictionary, k: String) -> String:
	if not UPGRADED.has(k):
		return ""
	for base in UPGRADED[k]["base"]:
		if base in c.get("wishes", []):
			return base
	return ""


func _take(c: Dictionary, k: String, price: int) -> void:
	c["items"].append({"key": k, "name": PRODUCTS[k]["name"], "price": price, "done": false})


# Is this block something the visitor could take?
func _can_buy(_mm, b: Dictionary) -> bool:
	return for_sale(b["key"]) > 0 and not PRODUCTS[b["key"]].has("gear")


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
	if not gear_shop.is_empty() and lv("workshop") > 0 and randf() < GEAR_SHOP_VISIT:
		c["slot"] = "forge0"
	if slot_kind(c["slot"]) == "forge": # up the stairs to the 대장간, anywhere in it
		_go(c, Vector2(forge_spot(), F2_FEET))
	elif floor_of(Vector2(c["x"], c.get("y", STAND_Y))) != 0:
		_go(c, Vector2(shop_spot(), STAND_Y))
	else:
		c["target"] = shop_spot() # anywhere on the shop floor, not in front of the display
	c["timer"] = randf_range(0.6, 1.5) # a moment's pause, then maybe a buy
	c["talked"] = false


# After looking at a display: maybe take one. Wanted goods are likely, others an impulse buy;
# the display's design and a block's discount make either more likely.
func _browse_decide(c: Dictionary) -> void:
	if c["slot"] == "forge0":
		_browse_gear(c)
		return
	var mm = merc_by_id(c.get("merc", -1))
	var blocks: Array = displays.get(c["slot"], {"blocks": []})["blocks"].filter(func(b): return _can_buy(mm, b))
	if blocks.is_empty() or c["items"].size() >= 5 * int(CROWD):
		return
	var wanted_blocks := blocks.filter(func(b): return _wants(c, b["key"]))
	var b: Dictionary = (wanted_blocks if not wanted_blocks.is_empty() else blocks).pick_random()
	var sub := _base_wished(c, b["key"]) if not b["key"] in c["wishes"] else "" # the better version of what they came for
	var wanted: bool = b["key"] in c["wishes"] or sub != ""
	var chance: float = (BUY_WANTED if wanted else BUY_IMPULSE) * (SUBSTITUTE_BUY if sub != "" else 1.0) * (1.0 + 2.0 * b["discount"] / 100.0) * (1.0 + TROPHY_BONUS * trophy_n("shop")) * (1.0 if in_season(b["key"]) else 0.0)
	if randf() < minf(chance, 0.95):
		for n in mini(for_sale(b["key"]), int(CROWD)): # a bigger basket: several of it at once
			_take_one(b)
			_take(c, b["key"], block_price(b))
		popups.append({"text": "", "icon": "item_" + b["key"], "pos": Vector2(c["x"], c.get("y", STAND_Y) - HERO_H - 22), "t": 0.9, "ding": true})
		_pay(c)
		_hop(c)
		if wanted:
			c["wishes"].erase(sub if sub != "" else b["key"])
		_emote(c, "money" if b["discount"] > 0 and randf() < 0.5 else "love" if wanted else "happy", 1.0)
	elif randf() < 0.5:
		_emote(c, "question", 1.0)


# 대장간 진열 (12-18 사용자: 남는 장비는 팔기): a visitor upstairs may take one piece, at its 등급·별 price.
const GEAR_SHOP_VISIT := 0.25 # chance a browse stop is the 대장간 while it has pieces out
const GEAR_SHOP_BUY := 0.5


func _browse_gear(c: Dictionary) -> void:
	if gear_shop.is_empty() or c["items"].size() >= 5 * int(CROWD) or randf() >= GEAR_SHOP_BUY:
		if randf() < 0.5:
			_emote(c, "question", 1.0)
		return
	var key: String = gear_shop.keys().pick_random()
	gear_shop[key] = int(gear_shop[key]) - 1
	if gear_shop[key] <= 0:
		gear_shop.erase(key)
	_take(c, gear_base(key), int(gear_stats(key)["price"]))
	popups.append({"text": "", "icon": "item_" + gear_base(key), "pos": Vector2(c["x"], c.get("y", STAND_Y) - HERO_H - 22), "t": 0.9, "ding": true})
	_pay(c)
	_hop(c)
	_emote(c, "love" if gear_grade(key) >= 2 else "happy", 1.0)
	jobs_version += 1


# ---------- hall of fame ----------

func trophy_n(kind: String) -> int:
	if not ACHIEVEMENTS_ON:
		return 0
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
			if ACHIEVEMENTS_ON and not quiet and not id.begins_with("rank"): # a rank-up already has its own toast
				_celebrate(trophy_name(id), "", "ui_trophy_" + id.get_slice("_", 0))

func relic_n(kind: String) -> int:
	if not ACHIEVEMENTS_ON:
		return 0
	var n := 0
	for m in relics.filter(func(x): return RELICS.get(x, "") == kind):
		n += 1
	return n


func region_relics_done(r: String) -> bool:
	return MONSTERS.keys().all(func(m): return MONSTERS[m]["region"] != r or m in relics)


# Counts a won job; at the top region grade, enough of them wipe the monster out (returns true then).
func _count_hunt(j: Dictionary) -> bool:
	var m: String = j["monster"]
	if TRADES.has(m):
		return false
	hunts[m] = int(hunts.get(m, 0)) + 1
	if m in relics or hunts[m] < RELIC_HUNTS or region_grade(MONSTERS[m]["region"]) < GRADES.size() - 1:
		return false
	relics.append(m) # the hunt itself goes on: the monster keeps coming back
	if ACHIEVEMENTS_ON:
		_celebrate(MONSTERS[m]["name"], "", "mon_" + m)
	return true


func _draw_road(dark: float) -> void:
	if building.has("street"): # a country dirt road (2026-12-13 사용자: grey pavement did not fit the scenery)
		draw_texture_rect(building["street"], Rect2(0, SIDEWALK_Y, W, H - SIDEWALK_Y), true, Color.WHITE.darkened(dark * 0.55))
		return
	draw_rect(Rect2(0, SIDEWALK_Y + 10, W, 3), Color(0.42, 0.38, 0.34).darkened(dark * 0.55))
	var road := Color(0.42, 0.38, 0.34).darkened(dark * 0.5)
	draw_rect(Rect2(0, SIDEWALK_Y + 13, W, H - SIDEWALK_Y - 13), road)
	for row in 4:
		for col in range(0, int(W) + 20, 20):
			var ox := 10.0 if row % 2 == 1 else 0.0
			draw_rect(Rect2(col + ox, SIDEWALK_Y + 15 + row * 10, 16, 7), road.lightened(0.08))


func _draw_popups(font: Font) -> void:
	for p in popups:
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

# 골드 a research level costs: the old material bill at material prices, times the level.
static func research_cost(k: String) -> int:
	var n := 0
	for mat in RESEARCH[k]["mats"]:
		n += int(RESEARCH[k]["mats"][mat]) * int(MATERIALS[mat]["price"])
	return n * (rlv(k) + 1)


# Why this recipe can't unlock now ("" = it can).
func research_block(k: String) -> String:
	if lv("pub") == 0: # recipes belong to the 호프 (2026-12-13 사용자)
		return "호프 필요"
	if rlv(k) >= research_max(k):
		return "완료"
	var req: String = RESEARCH[k]["req"]
	if req != "" and rlv(req) == 0:
		return "%s 먼저" % RESEARCH[req]["name"]
	if rep_level() < int(RESEARCH[k].get("rank", 0)): # "rank" = 길드 등급
		return "길드 %s급" % GUILD_RANKS[int(RESEARCH[k]["rank"])]
	if not can_pay(research_cost(k)):
		return "골드 부족"
	return ""


func research_time(_k: String) -> float:
	return 0.0


func start_research(k: String) -> bool:
	if not RESEARCH.has(k) or research_block(k) != "":
		return false
	wallet -= research_cost(k)
	research_lv[k] = rlv(k) + 1 # instant unlock, no wait timer (2026-12-13 사용자)
	if RESEARCH[k].has("dish"):
		_menu_auto(RESEARCH[k]["dish"]) # a new recipe goes straight onto a free cell of the 메뉴판
	_bump("upg:pub")
	_pop("ui_up", "Lv%d" % rlv(k), Vector2(PUB_X + 30.0, F2_FEET - 40), 3.0)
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
# 연구 탭 묶음의 머리(공방)는 사지 않고 길드 등급이 되면 저절로 열림 (2026-12-12 사용자).
# 호프 개장은 직접 누름 (2026-12-13 사용자: 퀘스트가 안내)
const AUTO_OPEN := ["workshop", "inn", "trade"] # 다락방도 길드 D급이면 저절로 (2026-12-15 사용자: 연구 탭 [여관][길드] 없앰)


func _auto_open() -> void:
	_sync_rank_gifts()
	for k in AUTO_OPEN:
		if lv(k) == 0 and upgrade_open(k):
			upgrades[k]["level"] = 1
			_bump("upg:" + k)
			_sync_displays()
			save_game()



# ---------- 1~3일차 퀘스트 (2026-12-13 사용자: 튜토리얼 대신, 직접 하고 퀘스트는 안내만) ----------
# [icon, text, goal]: goal > 0 shows "n/goal". The line sits under the clock; done = the next one, by itself.
const QUESTS := [
	["ui_shelf", "매대에 상품 놓기", 3], # 1일차: no visitors until then (3 goods: 약초·여행용 빵·귀환 주문서)
	["ui_gold", "물건 팔기", 10], # opens the 의뢰 tab
	["ui_member", "길드원 고용", 0], # 12-19 사용자: 출동 전에 고용
	["ui_bounty", "길드원 넣고 출동", 0],
	["ui_bounty", "토벌 1회 완료", 0], # done once a party is out (12-20 사용자 "보내는 것만으로도 클리어")
	["ui_moon", "내일 아침 E급 승급", 0], # 2일차: 2층 appears with E급
	["ui_upg_pub", "연구: 호프 개장", 0],
	["dish_beer", "연구: 맥주", 0], # no pub guests until then
	["ui_mug", "호프 손님 받기", 0], # 3일차 (창고 [재료] 보기는 12-19 [재료] 칩과 함께 없앰)
	["dish_pudding", "연구: 젤리 푸딩", 0],
	["dish_pudding", "요리 팔기", 0],
]


func quest_hides_jobs() -> bool: # the 의뢰 tab and its board wait for the first 10 sales
	return quest >= 0 and quest < 2


func quest_hides_lab() -> bool: # the 연구 tab waits for the 호프 개장 quest (2026-12-13 사용자)
	return quest >= 0 and quest < 6


func _shelved_kinds() -> int: # different goods on the 매대 (대장간 boards aside)
	var n := 0
	for id in slot_ids():
		if slot_kind(id) != "forge":
			n += displays[id]["blocks"].size()
	return n


func quest_count() -> int: # progress toward a quest's goal
	return _shelved_kinds() if quest == 0 else records["sold"] if quest == 1 else 0


# Tapping the quest line opens the screen where it is done (2026-12-13 사용자). "" = nothing to press for it.
const QUEST_TAB := ["진열", "", "길드원", "의뢰", "", "", "연구", "연구", "", "연구", "메뉴판"] # 메뉴판: a 진열 page, 길드원: [고용]
var quest_rect := Rect2()


func _quest_go() -> void:
	var tab: String = QUEST_TAB[quest]
	if tab == "":
		return
	_chip_pressed(tab)
	if tab == "연구": # [길드] for 호프 개장, [레시피] for the recipes
		panel._upg_show(0 if quest == 6 else 1)
		panel.upg_pick = "u:pub:1" if quest == 6 else "r:r_beer" if quest == 7 else "r:r_pudding"
	elif tab == "메뉴판":
		panel.show_left("메뉴판")
	elif tab == "길드원":
		panel._store_go("길드원", "merc")
		panel.merc_page = "hire"
	panel.refresh()


func _quest_done() -> bool:
	match quest:
		0: return _shelved_kinds() >= QUESTS[0][2]
		1: return records["sold"] >= QUESTS[1][2]
		2: return not mercs.is_empty()
		3: return job_offers.any(func(q): return q.get("go", false)) or not jobs.is_empty() or today.get("jobs", 0) > 0
		4: return not jobs.is_empty() or today.get("jobs", 0) > 0 or hunts.values().any(func(n): return n > 0)
		5: return rep_level() >= 1
		6: return lv("pub") > 0
		7: return rlv("r_beer") > 0
		8: return records["pub"] > 0
		9: return rlv("r_pudding") > 0
		10: return DISHES.keys().any(func(k): return not DISHES[k].get("drink", false) and dishes[k]["sold"] > 0)
	return false


func _check_quest() -> void:
	while quest >= 0 and _quest_done():
		quest += 1
		_pop("ui_ok", "", Vector2(W - 90.0, STRIP_TOP + 40.0), 2.0)
		if quest >= QUESTS.size():
			quest = -1 # all done: the rank goals lead from here
		save_game()


func _check_audit() -> void:
	_auto_open()
	if shop_open() and not shop_rolled:
		_roll_shop_gear()
	if rep_level() == REP_NEED.size() - 1 and not game_cleared and region_grade("dragon") < GRADES.size() - 1:
		reputation = REP_NEED[-2] # an old save's star points reach past B: A is only ever earned here
	if game_over or rep_level() >= REP_NEED.size() - 1:
		return


# 승급 happens at 06:00, when night turns to morning, not the moment the goals are met (2026-12-13 사용자).
func _promote() -> void:
	if game_over or rep_level() >= REP_NEED.size() - 1:
		return
	var p := audit_progress()
	if p.is_empty() or not p.values().all(func(v): return v >= 1.0):
		return
	last_audit = {"day": day_of(game_time), "passed": true, "seen": p}
	reputation = REP_NEED[rep_level() + 1]
	audit = {"sold": 0, "jobs": 0, "pub": 0, "gold": 0, "days": 0}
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
		var have: float = (float(region_grade(k)) if region_open(k) else 0.0) if REGIONS.has(k) else float(audit.get(k, 0))
		out[k] = minf(have / float(need[k]), 1.0)
	return out


# 12-19 사용자: "마이너스까지는 일단 게임에서 지원하고": paid even into the red. 37-1 (12-20): RED_DAYS days in the red without a break = 해산.
func _pay_wages() -> void: # at the day's close, after the inn's takings
	if wallet < 0.0: # still in the red since the last close
		red_days += 1
	var bills := {"일급": daily_wages()}
	if int(today["day"]) + 1 >= next_due_day:
		bills["주급"] = weekly_fee()
		next_due_day = int(today["day"]) + 1 + PAY_EVERY
	for k in bills:
		if bills[k] > 0:
			wallet -= bills[k]
			_add_extra(k, -bills[k])
			_pop("ui_gold", "-%dG" % bills[k], Vector2(320, 390 if k == "일급" else 366), 3.0)


func _go_bankrupt() -> void:
	game_over = true
	over_box = PanelContainer.new()
	over_box.position = Vector2(160, STRIP_TOP + 60)
	var box := VBoxContainer.new()
	over_box.add_child(box)
	var msg := Label.new()
	msg.text = "길드가 해산됐어요…\n%d일 동안 마이너스였어요.\n(가진 돈 %dG)" % [RED_DAYS, wallet]
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(msg)
	var again := Button.new()
	again.text = "처음부터"
	again.pressed.connect(restart)
	box.add_child(again)
	add_child(over_box)


# ---------- daily receipt ----------

func _start_day() -> void:
	today = {"day": day_of(game_time), "wallet": int(wallet), "stats": stats.duplicate(), "sold": {}, "extra": {}, "in": 0.0, "out": 0.0}


func _add_extra(label: String, gold: int) -> void:
	today["extra"][label] = today["extra"].get(label, 0) + gold


func _close_day() -> void:
	_settle_inn()
	_pay_wages()
	_settle_gym()
	_use_up_posters(int(today["day"]))
	var r := {"day": today["day"], "wallet": today["wallet"], "end_wallet": int(wallet),
		"sold": today["sold"], "extra": today["extra"]}
	for k in stats:
		r[k] = stats[k] - int(today["stats"].get(k, 0))
	var lv_before := rep_level()
	r["goal"] = day_goal()
	r["income"] = int(today.get("in", 0)) # every gold in / out this day
	r["spend"] = int(today.get("out", 0))
	r["jobs"] = int(today.get("jobs", 0))
	r["items"] = today["sold"].values().reduce(func(a, e): return a + int(e[0]), 0)
	audit["days"] += 1
	var pub_gift: bool = reputation < REP_NEED[1] # first day closed: straight to E rank; the pub is opened in 연구 for 0 (2026-12-11)
	if pub_gift:
		reputation = maxi(reputation, REP_NEED[1])
	receipts.append(r)
	if pub_gift:
		_celebrate(rank_name(), "", "ui_rank_" + rank_name())
	elif rep_level() > lv_before:
		_celebrate(rank_name(), "", "ui_rank_" + rank_name())
	if receipts.size() > MAX_RECEIPTS:
		receipts.pop_front()
	receipts_unread += 1
	_show_day_card(r)
	_start_day()
	save_game()


# The day's result at 24:00 (2026-12-14 사용자): what came in and went out, goods sold, jobs. Any tap closes it.
var day_card: Control


func _show_day_card(r: Dictionary) -> void:
	if day_card != null:
		day_card.queue_free()
	var cover := Button.new() # the whole strip: a tap anywhere closes the card
	cover.flat = true
	cover.position = Vector2(0, STRIP_TOP)
	cover.size = Vector2(W, H - STRIP_TOP)
	var dim := StyleBoxFlat.new()
	dim.bg_color = Color(0, 0, 0, 0.35)
	for st in ["normal", "hover", "pressed", "focus"]:
		cover.add_theme_stylebox_override(st, dim)
	cover.pressed.connect(func(): cover.queue_free(); day_card = null)
	add_child(cover)
	day_card = cover
	var gold := Color(0.95, 0.8, 0.35)
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.custom_minimum_size = Vector2(260, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.07, 0.06, 0.97)
	sb.border_color = gold
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(12)
	card.add_theme_stylebox_override("panel", sb)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("separation", 8)
	head.add_child(_card_pic("moon", 20))
	head.add_child(_card_label("%d일차 결과" % int(r["day"]), 14, gold))
	box.add_child(head)
	var grid := GridContainer.new()
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 4)
	for row in [["gold", "번 돈", "+%dG" % int(r["income"]), Color(0.6, 0.95, 0.6)], ["gold", "쓴 돈", "-%dG" % int(r["spend"]), Color(1.0, 0.55, 0.5)],
			["cart", "판 물건", "%d개" % int(r["items"]), Color(0.9, 0.9, 0.9)], ["bounty", "의뢰", "%d건" % int(r["jobs"]), Color(0.9, 0.9, 0.9)]]:
		var line := HBoxContainer.new()
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_theme_constant_override("separation", 5)
		line.add_child(_card_pic(row[0], 14))
		var nm := _card_label(row[1], 12, Color(0.8, 0.75, 0.65))
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(nm)
		line.add_child(_card_label(row[2], 12, row[3]))
		line.custom_minimum_size.x = 110
		grid.add_child(line)
	box.add_child(grid)
	cover.add_child(card)
	card.reset_size()
	card.position = (cover.size - card.size) / 2.0


func restart() -> void:
	for p in [SAVE_PATH, SAVE_BAK, SAVE_TMP]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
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
	game_time += delta * game_speed()
	if day_of(game_time) != today["day"]:
		_close_day()
		_promote()
		_grade_up_regions()
	if red_days >= RED_DAYS:
		_go_bankrupt()
	_check_audit()
	_check_quest()
	_check_trophies()
	if weather_day != day_of(game_time):
		_roll_day()
	if game_over:
		return

	var open := quest != 0 and hour_of(game_time) >= 6.0 and hour_of(game_time) < LAST_ENTRY # 밤에는 문을 닫음, 그 2시간 전부터 새 손님 없음 (2026-12-13 사용자)
	var hour := int(game_time / (DAY_LENGTH / 24.0))
	if open and hour != wave_hour: # on the hour a group comes (2026-12-14 사용자)
		wave_hour = hour
		wave_left = wave_size()
	if not open:
		wave_left = 0
	spawn_timer -= delta
	if wave_left > 0 and spawn_timer <= 0.0 and customers.filter(func(c): return c["state"] == "browse").size() < MAX_QUEUE:
		spawn_timer = 1.0
		wave_left -= 1
		_spawn_customer()

	_update_visitors(delta)

	if Engine.get_process_frames() % 20 == 0:
		_fill_kept()
	_update_jobs(delta * game_speed()) # long timers run on the game clock, like the day count (2026-12-12 사용자)
	_update_lab(delta * game_speed())
	if not is_night(): # the staff sleep: shelving, orders, cooking, and crafting wait for morning
		_update_logistics(delta) # old saves' warehouse units go up on the shelves; nothing is ordered any more
	for k in staff_act.keys():
		staff_act[k] -= delta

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
		if c["state"] in ["to_pub", "pub", "pub_eat", "pub_exit", "to_inn", "sleep"]:
			_update_pub_guest(c, delta)
			continue
		var strolling: bool = c["state"] == "browse" and c["x"] > SHOP_X # slow only among the shelves
		var speed := WALK_SPEED * 0.6 if strolling else WALK_SPEED
		if c["target"] != c["x"]:
			c["left"] = c["target"] < c["x"]
		c["x"] = move_toward(c["x"], c["target"], speed * delta)
		if c["x"] != c["target"]:
			continue
		match c["state"]:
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
						continue
					if floor_of(Vector2(c["x"], c["y"])) != 0: # done upstairs at the 대장간: back down first (the pub routes itself)
						c["path"] = route(Vector2(c["x"], c["y"]), Vector2(STAIR_BOT_X + 6.0, STAND_Y))
					if c.get("paid", false):
						_after_shop(c)
					elif c["type"] == "quest": # guild member done checking shop/forge
						_leave(c)
					else: # looked around, nothing to their liking: maybe a drink upstairs instead
						stats["missed"] += 1
						_leave(c, "sad")
			"board", "report": # legacy states from before direct party dispatch
				_leave(c)

			"sad":
				_leave(c, c["msg"])
			"inspect": # the inspector looks the shop over, then judges
				c["timer"] -= delta
				if randf() < delta * 0.4:
					_emote(c, "question", 0.8)
				if c["timer"] <= 0.0:
					_leave(c) # an old save's inspector just goes home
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


func _update_hud() -> void:
	var h := hour_of(game_time)
	info_label.text = "%dG (%.1f/초)  %d일차 %02d:%02d%s" % [wallet, gold_per_sec(), day_of(game_time), int(h), int(fmod(h, 1.0) * 60.0),
		" (밤)" if is_night() else ""]
	due_label.text = bill_lines().map(func(bl): return bl[0]).reduce(func(a, e): return a + " · " + e)
	var warn := wallet < bills_today()
	due_label.add_theme_color_override("font_color", Color(1.0, 0.4, 0.4) if warn else Color(0.85, 0.85, 0.85))
	var notes := []
	if fest_now() >= 0:
		notes.append(FESTS[fest_now()]["name"])
	if not jobs.is_empty():
		notes.append("의뢰 %d" % jobs.size())
	var fresh := job_offers.filter(func(o): return o.get("new", false))
	if not fresh.is_empty():
		notes.append("새 의뢰 %d" % fresh.size())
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

	# 매대 fill themselves from the warehouse (2026-12-13 사용자: 관리인이 걸어 나르는 건 의미 없어서 없앰)
	for id in slot_ids():
		for b in displays[id]["blocks"]:
			var n: int = 0 if kept(b["key"]) else mini(block_cap(b["key"]) - b["units"], backroom[b["key"]]) # a kept good stays in the warehouse
			if n > 0:
				backroom[b["key"]] -= n
				b["units"] += n
				stock[b["key"]] += n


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
func draw_hero(sprite: String, x: float, feet: float, walking := false, left := false, alpha := 1.0, hop := 0.0, tint := Color.WHITE, working := false, pose := -1) -> void:
	if sprite in SLEEP_STAFF and is_night(): # gone to bed
		return
	var t := Time.get_ticks_msec() / 1000.0
	var frame := int(t * 8.0 + x * 0.05) % 4 if walking else 0
	if sprite.begins_with("staff_"): # front-facing staff breathe slowly while idle
		frame = int(t * 2.0 + x * 0.05) % 4
	if working and sprites[sprite].get_width() >= 64 * 8:
		frame = 4 + int(t * 6.0) % 4
	if pose >= 0:
		frame = pose
	draw_set_transform(Vector2(x, feet), 0.0, Vector2(1.0, 0.3)) # soft oval shadow, shrinking as they hop
	draw_circle(Vector2.ZERO, 10.0 - minf(hop, 8.0) * 0.5, Color(0, 0, 0, 0.25 * alpha))
	draw_set_transform(Vector2(x, feet - hop), 0.0, Vector2(-HERO_SCALE if left else HERO_SCALE, HERO_SCALE))
	for o in [Vector2(-1.2, 0), Vector2(1.2, 0), Vector2(0, -1.2), Vector2(0, 1.2)]: # dark 1 px outline so they read against the walls
		draw_texture_rect_region(sprites[sprite], Rect2(Vector2(-32, -64) + o, Vector2(64, 64)), Rect2(frame * 64, 0, 64, 64),
			Color(0.1, 0.06, 0.08, alpha * 0.85))
	draw_texture_rect_region(sprites[sprite], Rect2(-32, -64, 64, 64), Rect2(frame * 64, 0, 64, 64), Color(tint, alpha))
	draw_set_transform(Vector2.ZERO)


# The acting staff's sheets (staff_clerk, staff_board, staff_smith): 0-1 breathe, 2-3 call out / point / hammer, 4-5 react (cheer + bow, stamp, show it + wipe brow).
const STAFF_ACT := 1.2
var staff_act := {} # sprite -> seconds left of its reaction


func _staff_pose(sprite: String, x: float) -> int:
	var t := Time.get_ticks_msec() / 1000.0
	var left: float = staff_act.get(sprite, 0.0)
	if left > 0.0:
		return 4 if left > STAFF_ACT / 2.0 else 5
	# staff are busy most of the time, with short rests (2026-12-14 사용자: standing idle looked too idle)
	if sprite == "staff_clerk" and fmod(t, 4.0) < 3.0: # calls out to the street
		return 2 + int(t * 4.0) % 2
	if sprite == "staff_board" and (customers.any(func(c): return c["state"] == "board") or fmod(t, 5.0) < 3.0): # points at the posters
		return 2 + int(t * 1.5) % 2
	if sprite == "staff_smith" and (crafting["product"] != "" or fmod(t, 5.0) < 4.0): # clang, clang at the anvil
		return 2 + int(t * 3.0) % 2
	if sprite == "staff_bartender" and fmod(t + 2.0, 5.0) < 4.0: # polishing mugs
		return 2 + int(t * 3.0) % 2
	if sprite == "staff_fest": # the trumpet while a festival is on, else the flyer waved
		if fest_now() >= 0:
			return 4 + int(t * 3.0) % 2
		if fmod(t + 1.0, 5.0) < 3.5:
			return 2 + int(t * 3.0) % 2
	if sprite == "staff_inn":
		if is_night(): # nodding off between guests
			return 2 + int(t * 0.8) % 2
		if fmod(t + 3.0, 6.0) < 2.0: # by day: a key held out to the hall, then a bow
			return 4 if fmod(t + 3.0, 6.0) < 1.0 else 5
	return int(t * 2.0 + x * 0.05) % 2


func draw_visitor(c: Dictionary, font: Font) -> void:
	var x: float = c["x"]
	var y: float = c.get("y", STAND_Y)
	var walking: bool = x != c["target"]
	var fade := 0.6 if c["state"] == "leave" else 1.0
	var head := Vector2(x, y - HERO_H - 4)
	var sprite: String = c["sprite"]
	if c["state"] == "sleep": # behind the inn door: only the Z z z over it shows
		return
	var veiled: bool = c.get("veiled", false)
	var ht: float = Time.get_ticks_msec() / 1000.0 - float(c.get("hop_at", -9.0))
	var hop := 4.0 * sin(ht / HOP_TIME * PI) if ht < HOP_TIME else 0.0
	draw_hero(sprite, x, y, walking, c["left"], fade, hop, Color(0.12, 0.1, 0.16) if veiled else Color.WHITE) # a stranger: a dark silhouette
	if c.get("emote_t", 0.0) > 0.0:
		_draw_bubble(head, c["emote"])


# The inn on 3층's right: one front wall with its door per 4인실 (방1 rightmost), seen from the hall.
const GYM_FRONT := Rect2(76, 0, 96, 0) # 3층 left: x and width of the 훈련장 front (the floor's height is filled in)


func _draw_inn() -> void:
	var gt: Texture2D = props.get("gym_front")
	if gym_open() and has_f3() and gt != null: # 훈련장 on 3층's left (12-21 사용자)
		draw_texture_rect(gt, Rect2(GYM_FRONT.position.x, F3_TOP, GYM_FRONT.size.x, F3_FEET - F3_TOP), false)
	if gym_open() and has_f3() and sprites.has("staff_gym"): # the 훈련장 trainer in front of the room (12-21 사용자)
		var gx := GYM_FRONT.position.x + GYM_FRONT.size.x - 14.0
		draw_hero("staff_gym", gx, F3_FEET, false, false, 1.0, 0.0, Color.WHITE, false, _staff_pose("staff_gym", gx))
	for i in inn_room_count():
		_draw_inn_front(Rect2(INN_FRONT_X1 - INN_FRONT_W * (i + 1), F3_TOP, INN_FRONT_W, F3_FEET - F3_TOP), props.get("inn_front_%d" % (i + 1), props.get("inn_front")))
	_bump_on("inn", Vector2(INN_DOOR_X, F3_FEET))
	draw_set_transform(Vector2.ZERO)
	if sprites.has("staff_inn") and inn_room_count() > 0: # the sheep innkeeper left of the doors
		var sx := INN_FRONT_X1 - INN_FRONT_W * inn_room_count() - 24.0
		draw_hero("staff_inn", sx, F3_FEET - 17, false, false, 1.0, 0.0, Color.WHITE, false, _staff_pose("staff_inn", sx)) # behind her desk
		var dk: Texture2D = props.get("desk")
		if dk != null: # the reception desk in front of her
			draw_texture(dk, Vector2(sx - dk.get_width() / 2.0, F3_FEET - dk.get_height()).round())
	if customers.any(func(o): return o["state"] == "sleep"): # someone is asleep: Z z z drifts up over the door
		var t := Time.get_ticks_msec() / 1000.0
		for i in 3:
			var p := fmod(t * 0.5 + i / 3.0, 1.0)
			var col := Color(0.9, 0.92, 1.0, 1.0 - p)
			draw_string(ThemeDB.fallback_font, Vector2(INN_DOOR_X + 6 + p * 10, F3_FEET - 36 - p * 12), "Z", HORIZONTAL_ALIGNMENT_LEFT, -1, int(8 + i * 2), col)


func _draw_inn_front(room: Rect2, tex: Texture2D) -> void:
	var door_x := room.get_center().x
	if tex != null: # the room seen from the hall: a wall with its door
		draw_texture_rect(tex, room, false)
	else:
		draw_rect(room, Color(0.5, 0.36, 0.24))
		draw_rect(Rect2(room.position.x, room.end.y - 10, room.size.x, 10), Color(0.38, 0.26, 0.17)) # skirting
		draw_rect(Rect2(room.end.x - 3, F3_TOP, 3, room.size.y), Color(0.25, 0.16, 0.1))
		var door := Rect2(door_x - 10, F3_FEET - 34, 20, 34)
		draw_rect(door.grow(2), Color(0.25, 0.16, 0.1))
		draw_rect(door, Color(0.55, 0.35, 0.2))
		draw_rect(Rect2(door.position.x + 3, door.position.y + 4, 16, 14), Color(0.48, 0.3, 0.17))
		draw_rect(Rect2(door.position.x + 3, door.position.y + 22, 16, 14), Color(0.48, 0.3, 0.17))
		draw_circle(Vector2(door.end.x - 5, door.position.y + 21), 1.5, Color(0.95, 0.8, 0.35))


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
		"quest": return REGION_SPRITES[region].pick_random()
	return TOWNSFOLK.pick_random() # shoppers: looks only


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
	var season := season_of(day_of(game_time))
	var area := Rect2(0, STRIP_TOP, W, SIDEWALK_Y - STRIP_TOP)
	if not building.has("backdrop_" + SEASON_KEYS[season]): # the season's painting already shows it
		draw_rect(area, SEASON_TINT[season] * Color(1, 1, 1, 1.0 - dark * 0.5))
	var t := game_time
	match weather:
		"rain": # straight down, three depths: far drops are slower, shorter, fainter
			for i in 210:
				var d := i % 3
				var p := Vector2(fposmod(i * 0.7548777, 1.0) * W, STRIP_TOP + fposmod(fposmod(i * 0.5698403, 1.0) * area.size.y + t * (150.0 + d * 55.0), area.size.y - 8.0))
				draw_rect(Rect2(p.floor(), Vector2(1, 3 + d * 2)), Color(0.72, 0.82, 1.0, 0.4 + d * 0.2))
			var roof_y := roof_top()
			for i in 56: # splashes: half on the two yards, half along the roof top
				var u := t * 1.7 + i * 0.37
				var r := fposmod(i * 47.0 + floorf(u) * 131.0, 997.0) / 997.0
				var p := Vector2(BUILDING_X - 8.0 + r * (BUILDING_END - BUILDING_X + 16.0), roof_y - 1.0)
				if i % 2 == 0:
					var x := r * (BUILDING_X + W - BUILDING_END)
					p = Vector2(x if x < BUILDING_X else x - BUILDING_X + BUILDING_END, SIDEWALK_Y - 3.0 - i % 5 * 4.0)
				p = p.floor()
				var col := Color(0.86, 0.93, 1.0, 0.95)
				if fposmod(u, 1.0) < 0.14:
					draw_rect(Rect2(p, Vector2(1, 1)), col)
				elif fposmod(u, 1.0) < 0.32:
					draw_rect(Rect2(p + Vector2(-2, -1), Vector2(1, 1)), col)
					draw_rect(Rect2(p + Vector2(2, -1), Vector2(1, 1)), col)
		"snow":
			for i in 130:
				var big := i % 3 == 0
				var p := Vector2(fposmod(i * 0.7548777 * W + sin(t * 0.7 + i) * 7.0, W), STRIP_TOP + fposmod(fposmod(i * 0.5698403, 1.0) * area.size.y + t * (16.0 if big else 9.0 + i % 3), area.size.y - 2.0))
				draw_rect(Rect2(p.floor(), Vector2(2, 2) if big else Vector2(1, 1)), Color(1, 1, 1, 0.95 if big else 0.7))
		"wind": # spring petals, autumn leaves; no drifting bits in other seasons
			if season != 0 and season != 2:
				return
			var cols: Array = [Color(1.0, 0.86, 0.9), Color(1.0, 0.68, 0.78), Color(0.9, 0.5, 0.64)] if season == 0 else [Color(0.96, 0.66, 0.2), Color(0.85, 0.42, 0.14), Color(0.56, 0.32, 0.14)]
			for i in 64:
				var p := Vector2(fposmod(fposmod(sin(i * 12.99) * 4375.85, 1.0) * W + t * (11.0 + i % 4 * 3.0) + sin(t * 1.3 + i) * 9.0, W),
					STRIP_TOP + fposmod(fposmod(sin(i * 78.23) * 4375.85, 1.0) * area.size.y + t * (10.0 + i % 3 * 4.0) + sin(t * 2.1 + i * 2.0) * 3.0, area.size.y - 4.0)).floor()
				var c: Color = cols[i % 2].darkened(dark * 0.4)
				var edge: Color = cols[2].darkened(dark * 0.4)
				var flip := int(t * 2.0 + i) % 2 == 0 # tumbles between two dot shapes
				if season == 0:
					draw_rect(Rect2(p, Vector2(4, 3) if flip else Vector2(3, 4)), c)
					draw_rect(Rect2(p + (Vector2(3, 2) if flip else Vector2(2, 3)), Vector2(1, 1)), edge)
				else:
					draw_rect(Rect2(p + Vector2(1, 0), Vector2(3, 2) if flip else Vector2(2, 3)), c)
					draw_rect(Rect2(p + Vector2(0, 1), Vector2(2, 2)), c)
					draw_rect(Rect2(p + (Vector2(0, 3) if flip else Vector2(2, 2)), Vector2(1, 1)), edge)


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var sky := sky_color(hour_of(game_time))
	var dark := clampf((0.55 - sky.get_luminance()) / 0.4, 0.0, 1.0) # 0 = day, 1 = night
	var top := STRIP_TOP
	var overcast: float = {"rain": 1.0, "snow": 0.55}.get(weather, 0.0) # greys sky, clouds and far town; `dark` stays from the clear sky
	var grey := sky.get_luminance() * 0.85
	sky = sky.lerp(Color(grey, grey * 1.02, grey * 1.08), overcast)

	if WEB: # opaque page behind the panel
		draw_rect(Rect2(0, -extra_h, W, extra_h + top), Color(0.12, 0.1, 0.09))
	# sky, drifting clouds, far town roofs and trees peeking over the guild roof
	_grad_rect(Rect2(0, top, W, H - top), sky.darkened(0.2).lerp(Color(0.25, 0.3, 0.6), 0.2 * (1.0 - overcast)), sky.lightened(0.2))
	var hr := hour_of(game_time)
	if weather == "rain": # sun, moon and stars are behind the clouds
		pass
	elif hr > 5.5 and hr < 19.5: # the sun arcs over, redder near the horizon
		var f := (hr - 5.5) / 14.0
		var sun := Vector2(lerpf(30.0, W - 30.0, f), ROOF_Y - 12.0 - sin(f * PI) * 22.0)
		var warm := Color(1.0, 0.97, 0.75).lerp(Color(1.0, 0.5, 0.25), 1.0 - sin(f * PI))
		_glow(sun, 18.0, Color(warm, 0.2))
		draw_circle(sun, 7.0, warm)
	else: # moon and stars
		var f := fmod(hr - 19.5 + 24.0, 24.0) / 10.0
		var moon := Vector2(lerpf(30.0, W - 30.0, f), ROOF_Y - 12.0 - sin(f * PI) * 22.0)
		for i in 24:
			draw_rect(Rect2(fmod(i * 97.0, W), top + fmod(i * 37.0, 50.0), 1, 1), Color(1, 1, 0.9, dark * (0.5 + 0.5 * sin(i + game_time)) * (1.0 - overcast)))
		_glow(moon, 16.0, Color(0.75, 0.8, 1.0, 0.15))
		draw_circle(moon, 6.0, Color(0.95, 0.95, 0.85))
		draw_circle(moon + Vector2(3, -2), 5.0, sky.darkened(0.2)) # crescent
	var cloud := Color(1, 1, 1, 0.75).lerp(Color(0.4, 0.45, 0.6, 0.35), dark)
	var cloud_tint := Color.WHITE.lerp(Color(0.62, 0.65, 0.72), overcast)
	cloud *= cloud_tint
	for i in 4:
		var cx := fmod(i * 190.0 + game_time * (3.0 + i), W + 160.0) - 80.0
		var cy := top + 14.0 + (i % 2) * 14.0
		if building.has("cloud"):
			draw_texture(building["cloud"], Vector2(cx - 6, cy - 16), Color.WHITE.lerp(Color(0.5, 0.55, 0.7, 0.5), dark) * cloud_tint)
			continue
		for j in 3:
			draw_circle(Vector2(cx + j * 14.0, cy - (6.0 if j == 1 else 0.0)), 10.0, cloud)
	if building.has("backdrop"): # painted far village and hills (bottom edge sits on the street grass), dimmed at night
		var bd: Texture2D = season_art("backdrop")
		draw_texture_rect(bd, Rect2(0, SIDEWALK_Y - 20 - bd.get_height(), W, bd.get_height()), true,
			Color.WHITE.lerp(Color(0.74, 0.77, 0.84), overcast).darkened(dark * 0.6))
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
	draw_texture_rect(season_art("grass"), Rect2(0, SIDEWALK_Y - 24, BUILDING_X, 24), true, outdoor)
	draw_texture_rect(tiles["fence"], Rect2(0, SIDEWALK_Y - 30, 48, 16), true, outdoor)
	draw_texture(season_art("tree"), Vector2(-8, SIDEWALK_Y - 76), outdoor)
	draw_texture(tiles["lamp_post"], Vector2(50, SIDEWALK_Y - 68), Color.WHITE if dark > 0.2 else outdoor)
	if dark > 0.2:
		_glow(Vector2(55, SIDEWALK_Y - 62), 36.0, Color(1.0, 0.75, 0.35, 0.35 * dark))
	_draw_portal()

	draw_texture_rect(season_art("grass"), Rect2(BUILDING_END, SIDEWALK_Y - 24, W - BUILDING_END, 24), true, outdoor)

	_draw_weather(dark)

	# roof
	var f3 := has_f3()
	var f2 := has_f2() # a new game: 1층 only, the roof right on top (2026-12-13 사용자)
	var wall_top := F3_TOP if f3 else F2_TOP if f2 else F1_TOP
	var roof := Rect2(BUILDING_X - 8, roof_top(), BUILDING_END - BUILDING_X + 16, F2_TOP - ROOF_Y)
	draw_texture_rect(tiles["roof"], roof, true, Color.WHITE.darkened(dark * 0.5))

	# back walls of both storeys, with windows and lanterns (lit at night)
	var rooms := [[BUILDING_X, SHOP_X, F1_TOP, BACK_Y, "wall_stone"], # 1층 hall with the boards: stone
		[SHOP_X, BUILDING_END, F1_TOP, BACK_Y, "wall_shop"]]
	if f2:
		rooms.append_array([[BUILDING_X, PUB_X, F2_TOP, F2_FEET, "wall_forge" if tiles.has("wall_forge") else "wall_stone"], # 2층 대장간: light plaster so its props read (2026-12-13 사용자)
			[PUB_X, BUILDING_END, F2_TOP, F2_FEET, "wall_pub" if lv("pub") > 0 else "wall_stone"]]) # each floor its own paper (2026-12-13 사용자)
	if f3:
		rooms.append([BUILDING_X, BUILDING_END, F3_TOP, F3_FEET, "wall_inn"])
	var indoor := Color.WHITE.darkened(0.3 + dark * 0.15) # walls toned down so characters stand out
	for rm in rooms:
		draw_texture_rect(tiles[rm[4]], Rect2(rm[0], rm[2], rm[1] - rm[0], rm[3] - rm[2]), true, indoor)
		draw_texture_rect(tiles["wainscot"], Rect2(rm[0], rm[3] - 6, rm[1] - rm[0], 6), true, indoor)
	if f2:
		draw_texture_rect(tiles["post"], Rect2(PUB_X - 3, F2_TOP, 6, F2_FEET - F2_TOP), true, indoor) # room divider
		for wx in [130.0, 480.0]:
			draw_texture(props["window"], Vector2(wx, F2_TOP + 14))
	if f3:
		for wx in [130.0, 250.0]: # the left end is free again (lab NPCs gone, 2026-12-13)
			draw_texture(props["window"], Vector2(wx, F3_TOP + 12))
	for wx in []: # the 1층 back wall holds the wanted board instead
		draw_texture(props["window"], Vector2(wx, F1_TOP + 10))
	var lamps := [[190.0, F1_TOP, STAND_Y], [510.0, F1_TOP, STAND_Y]]
	if f2:
		lamps.append_array([[96.0 if f3 else 236.0, F2_TOP, F2_FEET], [524.0, F2_TOP, F2_FEET]])
	if f3:
		lamps.append_array([[150.0, F3_TOP, F3_FEET], [230.0, F3_TOP, F3_FEET]])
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
	if dark < 1.0 and f2:
		var ws: Vector2 = props["window"].get_size()
		var beam := Color(1.0, 0.95, 0.75).lerp(sky, 0.3)
		for wx in [130.0, 480.0]:
			var wy := F2_TOP + 14.0
			draw_polygon(PackedVector2Array([Vector2(wx + 2, wy + 2), Vector2(wx + ws.x - 2, wy + 2),
				Vector2(wx + ws.x + 26, F2_FEET), Vector2(wx + 22, F2_FEET)]),
				PackedColorArray([Color(beam, 0.22 * (1.0 - dark)), Color(beam, 0.22 * (1.0 - dark)),
				Color(beam, 0.04 * (1.0 - dark)), Color(beam, 0.04 * (1.0 - dark))]))
	# floors: the slab between storeys (whole: no hole over the stairs, 2026-12-11) and the 1층 plank floor
	if f2:
		draw_texture_rect(tiles["slab"], Rect2(BUILDING_X, SLAB_Y, BUILDING_END - BUILDING_X, F1_TOP - SLAB_Y), true, indoor)
	if f3:
		draw_texture_rect(tiles["slab"], Rect2(BUILDING_X, SLAB2_Y, BUILDING_END - BUILDING_X, F2_TOP - SLAB2_Y), true, indoor)
	draw_texture_rect(tiles["floor_planks"], Rect2(BUILDING_X, BACK_Y, BUILDING_END - BUILDING_X, SIDEWALK_Y - BACK_Y),
		true, indoor)
	_grad_rect(Rect2(BUILDING_X, BACK_Y, BUILDING_END - BUILDING_X, SIDEWALK_Y - BACK_Y), Color(shade, 0.3), Color(shade, 0.0))
	draw_texture_rect(tiles["post"], Rect2(BUILDING_END - 3, wall_top, 6, SIDEWALK_Y - wall_top), true, indoor) # corner post
	draw_texture_rect(tiles["post"], Rect2(BUILDING_X - 3, wall_top, 6, SIDEWALK_Y - wall_top), true, indoor) # left corner post: no front door drawn (2026-12-14 사용자)
	# stairs: drawn mirrored so they climb from the 1층 floor on the right up to the 2층 floor on the left
	if f2:
		draw_set_transform(Vector2(STAIR_BOT_X + 4, SLAB_Y - 2), 0.0, Vector2(-STAIR_STEP_W, (BACK_Y + 4 - SLAB_Y) / 75.0))
		draw_texture(props["stairs"], Vector2.ZERO)
	if f3: # and from 2층 up to the inn on 3층
		draw_set_transform(Vector2(STAIR2_BOT_X + 4, SLAB2_Y - 2), 0.0, Vector2(-STAIR_STEP_W, (F2_FEET + 4 - SLAB2_Y) / 75.0))
		draw_texture(props["stairs"], Vector2.ZERO)
	draw_set_transform(Vector2.ZERO)


	# 1층 wanted board: a poster per job (faded while someone is on it)
	if props.has("wanted_board"):
		draw_texture_rect(props["wanted_board"], BOARD, false, indoor)
	else:
		draw_rect(BOARD, Color(0.45, 0.3, 0.18).darkened(dark * 0.25))
		draw_rect(BOARD, Color(0.28, 0.18, 0.1), false, 2.0)
	var pse := season_of(day_of(game_time)) # this season's festival poster, once something is on it
	var ptex: Texture2D = props.get("fest_poster_%d" % pse)
	if ptex != null and (posters[pse]["band"] != "" or posters[pse]["ads"].any(func(k): return k != "")):
		draw_texture(ptex, Vector2(BOARD.position.x - ptex.get_width() - 6, BOARD.position.y + 2))
	if sprites.has("staff_fest") and lv("workshop") > 0 and ptex != null: # the rabbit promoter left of the festival poster
		var fx := BOARD.position.x - ptex.get_width() - 20.0
		draw_hero("staff_fest", fx, BACK_Y, false, false, 1.0, 0.0, Color.WHITE, false, _staff_pose("staff_fest", fx))
	if sprites.has("staff_shop") and inn_room_count() > 0: # the furniture seller, left of the rabbit (12-21 사용자)
		draw_hero("staff_shop", shop_x(), BACK_Y, false, false, 1.0, 0.0, Color.WHITE, false, _staff_pose("staff_shop", shop_x()))
	_bump_on("board", Vector2(BOARD.get_center().x, BOARD.end.y))
	if not quest_hides_jobs() and sprites.has("staff_board"): # the owl keeper beside the board: points at it, stamps a job taken
		draw_set_transform(Vector2.ZERO)
		draw_hero("staff_board", BOARD.end.x + 14.0, BACK_Y, false, false, 1.0, 0.0, Color.WHITE, false, _staff_pose("staff_board", BOARD.end.x + 14.0))
	var shown := (jobs + job_offers).filter(func(q): return q.get("state", "") == "taken" or not job_party(q).is_empty())
	for i in mini(shown.size(), BOARD_SHOWN):
		var j: Dictionary = shown[i]
		var pr := Rect2(BOARD.position + Vector2(5 + i * 18, 6), Vector2(14, 26))
		var a := 0.4 if j.get("state", "") == "taken" else 1.0
		if props.has("poster"):
			draw_texture_rect(props["poster"], pr, false, Color(1, 1, 1, a))
		else:
			draw_rect(pr, Color(0.93, 0.86, 0.66, a))
			draw_rect(Rect2(pr.position + Vector2(2, 3), Vector2(10, 2)), Color(0.7, 0.15, 0.15, a))
			draw_rect(Rect2(pr.position + Vector2(3, 8), Vector2(8, 8)), Color(0.3, 0.25, 0.2, a * 0.6)) # monster sketch
		var mt: Texture2D = props.get("face_" + j["monster"], props.get("mon_" + j["monster"]))
		if mt != null: # the wanted monster in the middle of the paper
			draw_texture_rect(mt, Rect2(pr.position + Vector2(1, 10), Vector2(11, 11)), false, Color(1, 1, 1, a))
		draw_circle(pr.position + Vector2(7, 1), 1.5, Color(0.8, 0.2, 0.2)) # pin (a taken job's poster is only faded, no mark: 2026-12-14 사용자)

	draw_set_transform(Vector2.ZERO)
	if inn_room_count() > 0:
		_draw_inn()

	# 2층 workshop: bench, anvil and the artisan hammering while something is being made
	if lv("workshop") > 0:
		var busy: bool = crafting["product"] != ""
		_bump_on("upg:workshop", Vector2(WORKSHOP_X + 58, WORKSHOP_FEET))
		draw_texture(props["anvil"], Vector2(WORKSHOP_X + 50, WORKSHOP_FEET - 14))
		draw_set_transform(Vector2.ZERO)
		draw_hero("staff_smith", WORKSHOP_X + 46, WORKSHOP_FEET, false, false, 1.0, 0.0, Color.WHITE, false, _staff_pose("staff_smith", WORKSHOP_X + 46))
		if busy:
			if props.has("item_" + crafting["product"]): # what's on the anvil
				draw_texture_rect(props["item_" + crafting["product"]], Rect2(WORKSHOP_X + 44, WORKSHOP_FEET - 62, 12, 12), false)

	# 2층 대장간: the gear display beside the workshop
	if lv("workshop") > 0:
		_bump_on("forge", Vector2(FORGE_RECT.get_center().x, FORGE_RECT.end.y))
		if props.get("forge_display") != null:
			draw_texture(props["forge_display"], FORGE_RECT.position)
		else: # shortcut: the old weapon rack until the picture is in
			draw_texture_rect(props["rack_weapon"], Rect2(FORGE_RECT.position + Vector2(8, 0), Vector2(28, 44)), false)
		draw_set_transform(Vector2.ZERO)

	# 2층 pub: barrels and the bartender behind the bar, tables, the bard, and the toilet in the far corner
	if lv("pub") > 0:
		for i in 2:
			if props.has("barrel"):
				draw_texture(props["barrel"], Vector2(PUB_X + 8 + i * 16, F2_FEET - 40))
			else:
				draw_block(Rect2(PUB_X + 8 + i * 16, F2_FEET - 40, 14, 16), Color(0.55, 0.36, 0.2))
		draw_hero("staff_bartender", PUB_X + 22.0, F2_FEET - 4, false, false, 1.0, 0.0, Color.WHITE, false, _staff_pose("staff_bartender", PUB_X + 22.0)) # stays behind the bar (2026-12-14 사용자: no cook)

		_bump_on("upg:pub", Vector2(PUB_X + 30, F2_FEET))
		var pot := Vector2(PUB_X + 46, F2_FEET - 30)
		if can_cook(): # the stove is there from the first recipe on; lit only while something cooks
			if props.has("stove"):
				var st: Texture2D = props["stove"]
				draw_texture(st, Vector2(pot.x - st.get_width() / 2.0, F2_FEET - 22 - st.get_height()))
			else:
				draw_rect(Rect2(pot - Vector2(8, 4), Vector2(16, 9)), Color(0.22, 0.2, 0.22))
			draw_set_transform(Vector2.ZERO)
		if props.has("bar"):
			draw_texture(props["bar"], Vector2(PUB_X + 6, F2_FEET - 22))
		else:
			draw_block(Rect2(PUB_X + 6, F2_FEET - 22, 48, 22), Color(0.5, 0.32, 0.18))
		draw_set_transform(Vector2.ZERO)


	# 1층 shop: the squirrel clerk by the wall right of the displays: calls out to the street, cheers at a sale (2026-12-14 사용자)
	var clerk_x := SHOP_X + 30.0 + 36.0 * shop_ids().size() + 18.0 # right of the last 매대
	draw_hero("staff_clerk", clerk_x, BACK_Y, false, false, 1.0, 0.0, Color.WHITE, false, _staff_pose("staff_clerk", clerk_x))
	draw_set_transform(Vector2.ZERO)
	# 1층 shop: one display per slot; each block's items stand on the image's shelf boards, faded when empty
	var ids := shown_ids()
	for i in ids.size():
		var r := rect_of(ids[i])
		var d: Dictionary = displays[ids[i]]
		_bump_on("slot:" + ids[i], Vector2(r.get_center().x, r.end.y))
		var pic = props.get(SLOT_PROPS[slot_kind(ids[i])])
		if pic == null: # shortcut: a tinted shelf until the picture is in
			draw_texture(props["shelf"], r.position, STORAGE_COLORS[slot_kind(ids[i])].lerp(Color.WHITE, 0.4))
		else:
			draw_texture(pic, r.position)
		var g: Vector2i = GRID[slot_kind(ids[i])]
		var cw: float = 20.0 / g.x # the image's inside runs x 4..24
		for b in d["blocks"]:
			var a := 1.0 if for_sale(b["key"]) > 0 else 0.3
			for c in [Vector2i(b["x"], b["y"])] if g.x > 4 else block_cells(b): # 6×6 매대: one icon per block (cells are too small)
				var pos := r.position + Vector2(4.0 + c.x * cw + (cw - 6.0) / 2.0, row_floor(g, c.y) - 8.0)
				if props.has("item_" + b["key"]):
					var it: Texture2D = props["item_" + b["key"]]
					var isz := it.get_size() * minf(7.0 / it.get_width(), 8.0 / it.get_height()) # keep the picture's shape (24×24 since 12-17)
					draw_texture_rect(it, Rect2(pos + Vector2(3.0 - isz.x / 2.0, 8.0 - isz.y), isz), false, Color(1, 1, 1, a))
				else:
					draw_rect(Rect2(pos, Vector2(6, 8)), Color(PRODUCTS[b["key"]]["color"], a))
			if b["discount"] > 0: # red sale tag on the block's first cell
				draw_rect(Rect2(r.position + Vector2(4.0 + b["x"] * cw, row_floor(g, int(b["y"])) - 11.0), Vector2(3, 3)),
					Color(0.9, 0.15, 0.15))
		draw_set_transform(Vector2.ZERO)


	for i in PUB_TABLES if lv("pub") > 0 else 0: # scenery behind the guests, who walk past them
		var tx := pub_table_x(i)
		var ttex: Texture2D = props.get("pub_table_2", props.get("pub_table"))
		if ttex != null: # bottom centre on the floor
			draw_texture(ttex, Vector2(tx - ttex.get_width() / 2.0, F2_FEET - ttex.get_height()).round())
		else:
			draw_rect(Rect2(tx - 9, F2_FEET - 15, 18, 3), Color(0.55, 0.36, 0.2))
			draw_rect(Rect2(tx - 1, F2_FEET - 12, 2, 12), Color(0.4, 0.26, 0.15))
	for c in customers:
		draw_visitor(c, font)

	# the street in front
	if not building.has("street"):
		draw_rect(Rect2(0, SIDEWALK_Y, W, 10), Color(0.6, 0.56, 0.5).darkened(dark * 0.55))
	_draw_road(dark)

	draw_rect(Rect2(0, HUD_Y, W, H - HUD_Y), Color(0.1, 0.1, 0.12, 0.85)) # HUD band at the bottom, readable on any wallpaper
	_draw_popups(font)
	_draw_guild_header(font)
	_draw_side_feed(font)


# Right side under the clock: alerts sliding in and out.
func _draw_side_feed(font: Font) -> void:
	var x0 := W - 172.0
	var y := STRIP_TOP + 32.0
	if quest >= 0: # the quest line, pinned above the alerts
		var q: Array = QUESTS[quest]
		var qt: String = q[1] + (" %d/%d" % [mini(quest_count(), q[2]), q[2]] if q[2] > 0 else "")
		var qr := Rect2(x0, y, 166, 20)
		quest_rect = qr if QUEST_TAB[quest] != "" else Rect2()
		draw_rect(qr, Color(0.08, 0.06, 0.06, 0.8))
		draw_rect(qr, Color(0.95, 0.8, 0.35, 0.8), false, 1.0)
		var qi: Texture2D = props.get(q[0])
		var qx := qr.position.x + 4
		if qi != null:
			draw_texture_rect(qi, Rect2(qx, y + 3, 14, 14), false)
			qx += 18
		draw_string(font, Vector2(qx, y + 15), qt, HORIZONTAL_ALIGNMENT_LEFT, qr.end.x - qx - 4, 12, Color(1.0, 0.92, 0.75))
		y += 24.0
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
	if e is InputEventKey and e.pressed and not e.echo and e.ctrl_pressed and e.keycode == KEY_C and not WEB:
		copy_shot()
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		var p: Vector2 = to_local(e.position) # the layout is shifted down on tall (browser) screens
		hold_t = 0.0 if e.pressed else -1.0
		hold_pos = p
		hold_tip = ""
		if e.pressed and not game_over:
			if quest >= 0 and quest_rect.has_point(p):
				_quest_go()
				return
			if rank_help_rect.grow(3).has_point(p) or name_rect.has_point(p):
				show_rank_card() # 승급 조건 (2026-12-14 사용자)
				return
			var ids := shown_ids()
			for i in ids.size(): # click a display to arrange its blocks
				if e.pressed and rect_of(ids[i]).has_point(p):
					open_slot_panel(ids[i])
					return
			if e.pressed and lv("workshop") > 0 and FORGE_RECT.has_point(p): # 장비는 길드원 탭 [길드원]에서 입힘 (12-18)
				panel._store_go("길드원", "merc")
				panel.merc_page = "merc"
				_chip_pressed("길드원")
				return
			if e.pressed and BOARD.grow(2).has_point(p) and not quest_hides_jobs():
				_chip_pressed("의뢰")
				return
			if e.pressed and inn_room_count() > 0 and Rect2(shop_x() - 12.0, BACK_Y - 44.0, 24.0, 44.0).has_point(p): # the seller: his 상점 tab
				_chip_pressed("상점")
				return
			var left := _left_page_at(p) # the other placing spots: their 진열 screen (2026-12-14 사용자)
			if left != "":
				if not panel.visible:
					toggle_panel()
				panel.show_left(left)
				return
		dragging = e.pressed and not WEB
		drag_offset = DisplayServer.mouse_get_position() - get_window().position
	elif e is InputEventMouseMotion and dragging:
		get_window().position = DisplayServer.mouse_get_position() - drag_offset


# Ctrl+C: the game alone, transparent around it and cropped to what is drawn, onto the clipboard (2026-12-18 사용자)
func copy_shot() -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var r := img.get_used_rect()
	if r.size == Vector2i.ZERO:
		return
	var path := OS.get_temp_dir().path_join("guild_shot.png")
	img.get_region(r).save_png(path)
	# Godot can't put an image on the clipboard: PowerShell puts the PNG (keeps transparency) and a plain bitmap
	OS.create_process("powershell.exe", ["-NoProfile", "-STA", "-WindowStyle", "Hidden", "-Command",
		"Add-Type -A System.Windows.Forms,System.Drawing; $b=[IO.File]::ReadAllBytes('%s'); $d=New-Object Windows.Forms.DataObject; $d.SetData('PNG',(New-Object IO.MemoryStream(,$b))); $d.SetImage([Drawing.Image]::FromStream((New-Object IO.MemoryStream(,$b)))); [Windows.Forms.Clipboard]::SetDataObject($d,$true)" % path])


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
	var f := FileAccess.open(SAVE_TMP, FileAccess.WRITE)
	if f:
		var ok := f.store_string(JSON.stringify({"wallet": wallet, "levels": levels, "backroom": back,
			"orders": orders, "stats": stats, "game_time": game_time, "red_days": red_days, "next_due_day": next_due_day,
			"research": research_lv, "researching": researching, "hunts": hunts, "relics": relics, "records": records, "trophies": trophies, "sold_total": sold_total, "audit": audit, "next_audit_day": next_audit_day, "last_audit": last_audit, "guild_name": guild_name, "regions": unlocked_regions, "job_offers": job_offers, "jobs": jobs, "next_job_id": next_job_id, "region_progress": region_progress, "deep_regions": deep_regions, "region_day": region_day, "learned_recipes": learned_recipes, 
			"weather": weather, "weather_day": weather_day, "posters": posters, "sets_v": 1, "gift_v": 1, "fee_v": 1, "cut_v": 1, "cut2_v": 1, "cut3_v": 1, "cut4_v": 1, "cut5_v": 1, "cut6_v": 1, "trade_v": 1, "fac_v": 1, "party_v": 1, "go_v": 1, "forge_v": 4, "gems": gems, "forge_blueprints": forge_blueprints, "fest_known": fest_known, "quest": quest, "game_cleared": game_cleared, "mercs": mercs, "stat_v": 2, "shelf_v": 1, "shelf56_v": 1, "inn6_v": 1, "inn5_v": 1, "day_gold_v": 1, "next_merc_id": next_merc_id, "fallen": fallen, "materials": materials,
			"craft_settings": craft_settings, "crafting": crafting, "brewing": brewing, "dishes": dishes, "menu": menu_board, "menu_sets": menu_sets, "menu_cur": menu_cur, "order_settings": order_settings, "displays": displays, "gym_rooms": gym_rooms, "gym_owned": gym_owned, "furniture": furniture, "inn_rooms": inn_rooms,
			"today": today, "reputation": reputation, "sold_all": sold_all, "receipts": receipts, "receipts_unread": receipts_unread, "reports": reports, "reports_unread": reports_unread, "fall_v": 1, "gear_bag": gear_bag, "gear_shop": gear_shop, "drop_v": 1, "gear_v": 5, "applicants": applicants, "applied": applied, "boxes": boxes, "shop_gear": shop_gear, "shop_rolled": shop_rolled}))
		f.close()
		if not ok: # disk full: the good save stays
			return
		if save_good: # a broken one never replaces the good backup
			DirAccess.rename_absolute(SAVE_PATH, SAVE_BAK)
		save_good = DirAccess.rename_absolute(SAVE_TMP, SAVE_PATH) == OK


var save_good := false # save.json is known to be whole (loaded or written by this run)


# A piece from a save: its key, or the 조합판's full cell list (forge_v 2) = the piece of its main region, the one its picture showed.
static func old_piece(part: String, raw) -> String:
	if raw is String:
		return raw if PRODUCTS.get(gear_base(raw), {}).get("gear", "") == part else ""
	if not raw is Array or raw.is_empty() or not raw.all(func(mk): return OLD_MAT_REGION.has(str(mk))):
		return ""
	var best := ""
	var n := 0
	for r in FORGE_REGION_ORDER:
		var c: int = raw.filter(func(mk): return OLD_MAT_REGION[str(mk)] == r).size()
		if c > 0 and c >= n: # a tie goes to the further region
			best = r
			n = c
	return old_region_piece(part, best)


static func old_region_piece(part: String, region: String) -> String:
	return part_key(part, FORGE_REGION_ORDER.find(region) + 1)


static func _load_gems(raw) -> Dictionary: # sockets: part -> 보석
	var out := {}
	for p in GEAR_PARTS:
		if raw is Dictionary and gem_ok(str(raw.get(p, ""))):
			out[p] = str(raw[p])
	return out


static func _load_bag(raw) -> Dictionary:
	var out := {}
	for p in GEAR_PARTS:
		for b in (raw[p] if raw is Dictionary and raw.get(p) is Array else []):
			var key := old_piece(p, b.get("key", b.get("cells"))) if b is Dictionary else ""
			if key != "":
				out[p] = out.get(p, []) + [{"key": key, "uses": int(b.get("uses", 1)), "plus": int(b.get("plus", 0))}]
	return out


func _read_save(path: String) -> Variant: # null when missing or broken
	return JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null


func load_game() -> void:
	research_lv = {} # static: survives a scene reload (restart), so clear it first
	var data = _read_save(SAVE_PATH)
	save_good = typeof(data) == TYPE_DICTIONARY
	if not save_good:
		data = _read_save(SAVE_BAK)
	if typeof(data) != TYPE_DICTIONARY:
		quest = 0 # a new game walks through the 1~3일차 quests
		return
	wallet = float(data.get("wallet", START_WALLET))
	var levels: Dictionary = data.get("levels", {})
	for key in upgrades:
		upgrades[key]["level"] = clampi(int(levels.get(key, 0)), 0, upgrades[key]["max"])
	var scribe_refund := (SCRIBE_REFUND if int(levels.get("scribe", 0)) > 0 else 0) + (120 if int(levels.get("crystal", 0)) > 0 else 0) + (600 if int(levels.get("guard", 0)) > 0 else 0) # 길드 서기 is gone: its price comes back
	for i in clampi(int(levels.get("pub_sets", 0)), 0, 4): # 세트 메뉴판 is gone (메뉴판, 12-15): what its levels cost comes back
		scribe_refund += int(cost({"base": 600.0, "mult": 2.5, "level": i}))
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
	next_due_day = int(data.get("next_due_day", day_of(game_time) + PAY_EVERY)) # a save of 12-20 had no 주급
	red_days = int(data.get("red_days", 0)) # 일급 a 12-19 save had piled up for its 주급날 ("wage_owed") is let go
	var hd: Dictionary = data.get("hunts", {})
	for m in hd:
		if MONSTERS.has(m):
			hunts[m] = int(hd[m])
	relics = Array(data.get("relics", [])).filter(func(m): return MONSTERS.has(m))
	var rec: Dictionary = data.get("records", {})
	for k in records:
		records[k] = int(rec.get(k, 0))
	trophies = Array(data.get("trophies", [])).filter(func(t): return t in trophy_ids())
	var gift_refund := 0 # saves from before the rank gifts: the 명예 spent on them comes back
	if not data.has("gift_v"):
		for k in RANK_GIFTS:
			for l in clampi(int(levels.get(k, 0)), 0, upgrades[k]["max"]):
				gift_refund += int(floor(upgrades[k]["base"] * PRICE_SCALE * pow(upgrades[k]["mult"], l)))
	if not data.has("cut_v"): # 가격·매입가·확률 연구를 없앰 (2026-12-14): 쓴 명예를 돌려줌
		for k in CUT_UPGRADES:
			for l in clampi(int(levels.get(k, 0)), 0, 3):
				gift_refund += int(floor(CUT_UPGRADES[k][0] * PRICE_SCALE * pow(CUT_UPGRADES[k][1], l)))
		var sd = data.get("displays", {})
		if sd is Dictionary:
			for id in sd:
				if sd[id] is Dictionary:
					for l in clampi(int(sd[id].get("style", 0)), 0, CUT_STYLE_COSTS.size()):
						gift_refund += CUT_STYLE_COSTS[l]
	if not data.has("cut2_v"): # 홍보·게시판 매력도·맥주통 꼭지를 없앰 (2026-12-14): 쓴 명예를 돌려줌
		for k in CUT2_UPGRADES:
			for l in clampi(int(levels.get(k, 0)), 0, 99):
				gift_refund += int(floor(CUT2_UPGRADES[k][0] * PRICE_SCALE * pow(CUT2_UPGRADES[k][1], l)))
	if not data.has("cut3_v"): # 음유시인을 없앰 (2026-12-14)
		for k in CUT3_UPGRADES:
			for l in clampi(int(levels.get(k, 0)), 0, 99):
				gift_refund += int(floor(CUT3_UPGRADES[k][0] * PRICE_SCALE * pow(CUT3_UPGRADES[k][1], l)))
	if not data.has("cut4_v"): # 청결·청소부·향초·휴지통을 없앰 (2026-12-14); 청소부 1단계는 공짜였음
		for k in CUT4_UPGRADES:
			for l in range(1 if k == "cleaner" else 0, clampi(int(levels.get(k, 0)), 0, 99)):
				gift_refund += int(floor(CUT4_UPGRADES[k][0] * PRICE_SCALE * pow(CUT4_UPGRADES[k][1], l)))
	if not data.has("cut5_v"): # 자동 보급을 없앰 (2026-12-16)
		for k in CUT5_UPGRADES:
			for l in clampi(int(levels.get(k, 0)), 0, 99):
				gift_refund += int(floor(CUT5_UPGRADES[k][0] * PRICE_SCALE * pow(CUT5_UPGRADES[k][1], l)))
	if not data.has("cut6_v"): # 강화·자동 맞춤을 없앰 (2026-12-20)
		for k in CUT6_UPGRADES:
			for l in clampi(int(levels.get(k, 0)), 0, 99):
				gift_refund += int(floor(CUT6_UPGRADES[k][0] * PRICE_SCALE * pow(CUT6_UPGRADES[k][1], l)))
	if not data.has("trade_v"): # 교역 opens by itself now (2026-12-21)
		gift_refund += 800 * clampi(int(levels.get("trade", 0)), 0, 1)
	wallet += scribe_refund + gift_refund # 남은 명예("honor")는 골드로 바꾸지 않음: 한꺼번에 들어오면 돈이 남아돎 (2026-12-20)
	var stt: Dictionary = data.get("sold_total", {})
	for k in stt:
		sold_total[k] = int(stt[k])
	var rd: Dictionary = data.get("research", {})
	for k in rd:
		if RESEARCH.has(k):
			research_lv[k] = clampi(int(rd[k]), 0, research_max(k))
	var rg: Dictionary = data.get("researching", {})
	if RESEARCH.has(rg.get("key", "")): # finish any in-progress recipe research from older saves
		var rk: String = rg["key"]
		research_lv[rk] = mini(rlv(rk) + 1, research_max(rk))
	researching = {}
	quest = int(data.get("quest", -1))
	if quest >= 2 and int(data.get("gear_v", 0)) < 4: # 12-19: "길드원 고용" went in at 2, "창고 [재료] 보기" (old 8) came out
		quest = [0, 1, 3, 4, 5, 6, 7, 8, 9, 9, 10][mini(quest, 10)]
	if not data.has("quest") and int(levels.get("pub", 0)) > 0: # saves from before 맥주 was its own research: the pub already pours it
		research_lv["r_beer"] = 1
	var au: Dictionary = data.get("audit", {})
	for k in audit:
		audit[k] = int(au.get(k, 0))
	if not data.has("day_gold_v"): # 매출액 was a running total before: the best day starts over
		audit["gold"] = 0
	next_audit_day = int(data.get("next_audit_day", 1 + AUDIT_EVERY))
	last_audit = data.get("last_audit", {})
	guild_name = str(data.get("guild_name", guild_name)).left(12)
	for r in data.get("regions", []):
		if REGIONS.has(r) and not r in unlocked_regions:
			unlocked_regions.append(r)
	for k in data.get("learned_recipes", []):
		if UPGRADED.has(k) and not k in learned_recipes:
			learned_recipes.append(k)

	var saved_prog: Dictionary = data.get("region_progress", {})
	for k in REGIONS:
		var p = saved_prog.get(k)
		if p is Dictionary:
			region_progress[k] = {"grade": clampi(int(p.get("grade", 0)), 0, GRADES.size() - 1),
				"pct": clampf(float(p.get("pct", 0.0)), 0.0, 100.0)} # an old save's "plus" (S+1 ...) is dropped: S is the top
			if region_progress[k]["grade"] == GRADES.size() - 1:
				region_progress[k]["pct"] = 100.0
			else: # an older save's gauge becomes that share of the 횟수
				var need: int = GRADE_WINS[region_progress[k]["grade"]]
				region_progress[k]["n"] = clampi(int(p.get("n", roundi(region_progress[k]["pct"] * need / 100.0))), 0, need)
				region_progress[k]["pct"] = 100.0 * region_progress[k]["n"] / need
				region_progress[k]["gate"] = maxi(0, int(p.get("gate", 0)))
				region_progress[k]["left"] = clampf(float(p.get("left", 1.0)), 0.02, 1.0)
			if region_progress[k]["grade"] >= DEEP_GRADE and not k in deep_regions: # saved when bosses came at A
				deep_regions.append(k)
	region_day = {}
	var saved_rd = data.get("region_day", {})
	if saved_rd is Dictionary:
		for k in saved_rd:
			region_day[k] = int(saved_rd[k])
	for k in data.get("deep_regions", []):
		if REGIONS.has(k) and not k in deep_regions:
			deep_regions.append(k)
	weather = str(data.get("weather", "sun")) if WEATHER_NAMES.has(str(data.get("weather", ""))) else "sun"
	weather_day = int(data.get("weather_day", -1))
	game_cleared = bool(data.get("game_cleared", false))
	next_job_id = int(data.get("next_job_id", 0))
	next_merc_id = int(data.get("next_merc_id", 0))
	_drop_healers(data)
	fallen = Array(data.get("fallen", []))
	for f in fallen:
		f["revealed"] = true
		if f.get("merc") is Dictionary: # JSON made it a float, and [3].has(3.0) is false
			f["merc"]["id"] = int(f["merc"]["id"])
	var fv := int(data.get("forge_v", 0))
	var raw_mercs := Array(data.get("mercs", []))
	if not data.has("fall_v"): # 사망·부상 없음 (2026-12-18): the fallen are back on the roster, ready
		for f in fallen:
			if f.get("merc") is Dictionary:
				var fm: Dictionary = f["merc"]
				fm["state"] = "idle"
				fm.erase("back_to")
				raw_mercs.append(fm)
		fallen = fallen.filter(func(f): return not f.get("merc") is Dictionary)
	for m in raw_mercs:
		if m is Dictionary and m.has("id"):
			var st: String = str(m.get("state", "idle"))
			var gslots := {}
			var mu := {}
			var mp := {}
			if fv >= 2:
				if m.get("gear_slots") is Dictionary:
					for p in GEAR_PARTS:
						var key := old_piece(p, m["gear_slots"].get(p))
						if key != "":
							gslots[p] = key
				for p in GEAR_PARTS:
					if m.get("uses") is Dictionary and m["uses"].has(p):
						mu[p] = int(m["uses"][p])
					if m.get("plus") is Dictionary and m["plus"].has(p):
						mp[p] = int(m["plus"][p])
			elif fv == 1: # migrate v1 2-part (w_gear/a_gear)
				var w_reg := ""
				if m.get("w_gear") is Dictionary:
					var bk := str(m["w_gear"].get("blade", ""))
					if bk.begins_with("blade_"):
						w_reg = bk.substr(6)
				if w_reg in FORGE_REGION_ORDER:
					gslots["weapon"] = old_region_piece("weapon", w_reg)
					mu["weapon"] = int(m.get("uses", {}).get("weapon", SET_USES)) if m.get("uses") is Dictionary else SET_USES
					mp["weapon"] = int(m.get("plus", {}).get("weapon", 0)) if m.get("plus") is Dictionary else 0
				var a_reg := ""
				if m.get("a_gear") is Dictionary:
					var pk := str(m["a_gear"].get("plate", ""))
					if pk.begins_with("plate_"):
						a_reg = pk.substr(6)
				if a_reg in FORGE_REGION_ORDER:
					for p in ["head", "body"]:
						gslots[p] = old_region_piece(p, a_reg)
						mu[p] = int(m.get("uses", {}).get("armor", SET_USES)) if m.get("uses") is Dictionary else SET_USES
						mp[p] = int(m.get("plus", {}).get("armor", 0)) if m.get("plus") is Dictionary else 0
			else: # migrate pre-forge_v tier gear
				var og := old_gear(m)
				for p in GEAR_PARTS:
					var t := clampi(int(og.get(p, 0)), 0, FORGE_REGION_ORDER.size())
					if t > 0:
						gslots[p] = part_key(p, t)
						mu[p] = int(m.get("uses", {}).get(p, SET_USES)) if m.get("uses") is Dictionary else SET_USES
						mp[p] = int(m.get("plus", {}).get(p, 0)) if m.get("plus") is Dictionary else 0
			mercs.append({"id": int(m["id"]), "name": str(m.get("name", "용병")), "sprite": str(m.get("sprite", TOWNSFOLK[0])),
				"lv": clampi(int(m["lv"]), 1, MERC_LV_MAX) if m.has("lv") else rank_to_lv(clampi(int(m.get("rank", 0)), 0, MERC_RANKS.size() - 1)), "hp": int(m.get("hp", 40)),
				"atk": int(m.get("atk", 8)), "exp": int(m.get("exp", 0)),
				"state": st if st in ["job", "rest", "train"] else "idle", "rest_t": minf(float(m.get("rest_t", 0.0)), REST_TIME), "post": str(m.get("post", "")),
				"trait": str(m["trait"]) if MERC_TRAITS.has(m.get("trait", "")) else MERC_TRAITS.keys().pick_random(),
				"joined": int(m.get("joined", 1)), "wins": int(m.get("wins", 0)), "fails": int(m.get("fails", 0)),
				"kills": int(m.get("kills", 0)), "spent": int(m.get("spent", 0)), "auto_revive": bool(m.get("auto_revive", false)),
				"gear_slots": gslots, "uses": mu, "plus": mp, "bag": _load_bag(m.get("bag")), "gems": _load_gems(m.get("gems")),
				"revealed": true, "skill": str(m.get("skill", "")),
				"trained": {"hp": int(m.get("trained", {}).get("hp", 0)), "atk": int(m.get("trained", {}).get("atk", 0))} if m.get("trained") is Dictionary else {"hp": 0, "atk": 0},
				"train_on": bool(m.get("train_on", true)), "train_prio": clampi(int(m.get("train_prio", 3)), 1, 5), "train_last": int(m.get("train_last", 0))}) # no 낯선 용병 any more (2026-12-13 사용자: 처음부터 모습을 보여 줌)
			if SKILLS.has(m.get("skill", "")):
				for k in ["roll", "wage"]:
					mercs[-1][k] = m[k]
	gems.clear()
	var sgems = data.get("gems", {})
	if sgems is Dictionary:
		for g in sgems:
			if gem_ok(g) and int(sgems[g]) > 0:
				gems[g] = int(sgems[g])
	forge_blueprints.clear()
	var sbp = data.get("forge_blueprints", [])
	if sbp is Array:
		for raw in sbp:
			var bset := empty_forge_set()
			if fv >= 4 and raw is Array: # one 마네킹 per 직업
				for r in mini(raw.size(), ROLES.size()):
					if raw[r] is Dictionary:
						for kind in GEAR_PARTS:
							bset[r][kind] = role_weapon(old_piece(kind, raw[r].get(kind)), r)
						bset[r]["gems"] = _load_gems(raw[r].get("gems"))
				forge_blueprints.append(bset)
				continue
			var clean := empty_mannequin()
			if raw is Dictionary:
				if fv >= 2:
					for kind in GEAR_PARTS:
						clean[kind] = old_piece(kind, raw.get(kind))
					clean["gems"] = _load_gems(raw.get("gems"))
				elif fv == 1: # convert v1 blueprint weapon/armor
					if raw.get("weapon") is Dictionary:
						var bk := str(raw["weapon"].get("blade", ""))
						if bk.begins_with("blade_") and bk.substr(6) in FORGE_REGION_ORDER:
							clean["weapon"] = old_region_piece("weapon", bk.substr(6))
					if raw.get("armor") is Dictionary:
						var pk := str(raw["armor"].get("plate", ""))
						if pk.begins_with("plate_") and pk.substr(6) in FORGE_REGION_ORDER:
							clean["head"] = old_region_piece("head", pk.substr(6))
							clean["body"] = old_region_piece("body", pk.substr(6))
			for r in ROLES.size(): # forge_v 3 and older: 마네킹 i → 세트 i, every 직업 in its pieces (the weapon their own); the 보석 stay on the 기사
				for kind in GEAR_PARTS:
					bset[r][kind] = role_weapon(clean[kind], r)
			bset[0]["gems"] = clean["gems"]
			forge_blueprints.append(bset)
	_sync_forge_blueprints()
	if fv == 0: # migrate legacy displays["forge*"] + refund leftover old gear stock
		var sd = data.get("displays", {})
		if sd is Dictionary and not forge_blueprints.is_empty():
			for fid in sd:
				if str(fid).begins_with("forge") and sd[fid] is Dictionary:
					for b in sd[fid].get("blocks", []):
						var bk := str(b.get("key", "")) if b is Dictionary else ""
						if PRODUCTS.has(bk) and PRODUCTS[bk].has("gear"):
							var gp := str(PRODUCTS[bk]["gear"])
							for r in ROLES.size():
								if forge_blueprints[0][r][gp] == "":
									forge_blueprints[0][r][gp] = role_weapon(bk, r)
		for k in PRODUCTS:
			if PRODUCTS[k].has("gear") and int(backroom.get(k, 0)) > 0:
				wallet += int(backroom[k]) * int(PRODUCTS[k]["price"])
				backroom[k] = 0
	_assign_roster()
	for m in mercs: # from before 12-20: 체력·공격 as they were, 마력 and 스킬 by luck
		if not SKILLS.has(m["skill"]):
			var role := maxi(role_of(str(m["sprite"])), 0)
			m["wage"] = merc_wage(m)
			m["skill"] = SKILLS.keys().filter(func(k): return SKILLS[k]["role"] == role).pick_random()
			m["roll"] = [1.0, 1.0, snappedf(ROLE_STATS[role][2] * randf_range(STAT_SPREAD[0], STAT_SPREAD[1]), 0.001)]
		_lv_stats(m)
	for m in mercs: # weapons of older saves become the member's own 직업's
		_fit_weapons(m)
	var old_auto: Dictionary = data.get("auto_jobs", {}) # 길드 서기 days: those hunts start with [자동 게시] on
	var extra_keys := ["hp0", "fall", "urgent", "expire", "special", "supply", "supply_n", "supply_pref", "guard", "guard_pref", "stamina", "stamina_pref", "runs", "t0", "new", "party", "crew", "set", "go", "go_n", "go_won", "win"]
	var best_set := 0 # hunts saved before sets were picked per hunt: the strongest one
	var set_score := func(bs): return bs.reduce(func(t, mq): return t + GEAR_PARTS.reduce(func(t2, p): return t2 + gear_score(gear_stats(mq[p])), 0), 0)
	for i in forge_blueprints.size():
		if set_score.call(forge_blueprints[i]) > set_score.call(forge_blueprints[best_set]):
			best_set = i
	for o in data.get("job_offers", []):
		if o is Dictionary and (MONSTERS.has(o.get("monster")) or TRADES.has(o.get("monster"))) and not o.get("urgent", false): # no more 긴급 의뢰
			var no := {"id": int(o.get("id", 0)), "monster": o["monster"], "count": int(o.get("count", 1)),
				"reward": int(o.get("reward", 0)), "party": []}
			for k in extra_keys:
				if o.has(k):
					no[k] = o[k]
			job_offers.append(no)
	for j in data.get("jobs", []):
		if j is Dictionary and (MONSTERS.has(j.get("monster")) or TRADES.has(j.get("monster"))) and j.get("state") in ["posted", "taken", "returning"] \
				and not (j.get("urgent", false) and j.get("state") == "posted"):
			var nj := {"id": int(j.get("id", 0)), "monster": j["monster"], "count": int(j.get("count", 1)),
				"reward": int(j.get("reward", 0)),
				"state": "taken" if j["state"] == "returning" else j["state"],
				"t": 0.0 if j["state"] == "returning" else float(j.get("t", 0.0)), "sprite": str(j.get("sprite", "")),
				"merc": int(j.get("merc", -1)), "party": []}
			for k in extra_keys:
				if j.has(k):
					nj[k] = j[k]
			if nj["state"] == "posted": # legacy board poster: return reserved potions and merge into job_offers
				_return_supply(nj)
				if not MONSTERS.get(nj["monster"], {}).has("season"):
					job_offers.append({"id": nj["id"], "monster": nj["monster"], "count": nj["count"], "reward": nj["reward"],
						"party": [],
						"supply_pref": nj.get("supply_pref", ""), "guard_pref": nj.get("guard_pref", true),
						"stamina_pref": nj.get("stamina_pref", ""), "runs": int(nj.get("runs", 0))})
			else:
				if not nj.has("crew") or not (nj["crew"] is Array) or nj["crew"].is_empty():
					nj["crew"] = [nj["merc"]] if nj["merc"] >= 0 else []
				jobs.append(nj)
	for j in jobs: # a crew member who is gone (힐러): the others carry on
		j["crew"] = [] if is_trade(j) else Array(j["crew"]).filter(func(mid): return merc_by_id(int(mid)) != null)
		if not j["crew"].is_empty():
			j["merc"] = int(j["crew"][0])
			j["sprite"] = merc_by_id(j["merc"])["sprite"]
	jobs = jobs.filter(func(j): return is_trade(j) or not j["crew"].is_empty())
	var away := {} # a member out on a hunt that no longer exists (a monster taken out) is back home
	for j in jobs:
		for mid in j.get("crew", []):
			away[int(mid)] = true
	for m in mercs:
		if m["state"] == "job" and not away.has(int(m["id"])):
			m["state"] = "idle"
	var seen_party := {} # sanitize party IDs across all requests: valid alive mercs, one request per member
	for q in jobs + job_offers:
		var clean := []
		for mid in (q.get("party", []) if q.get("party", []) is Array else []):
			var id := int(mid)
			var mm = merc_by_id(id)
			if mm != null and not seen_party.has(id) and clean.size() < party_cap(q) \
					and not clean.any(func(c): return role_of(str(merc_by_id(c)["sprite"])) == role_of(str(mm["sprite"]))): # one of each 직업: the first stays
				seen_party[id] = true
				clean.append(id)
		q["party"] = _by_role(clean)
		if not data.has("go_v"): # saved before [출동]: every party was already repeating
			q["go"] = not clean.is_empty()
	for j in jobs + job_offers:
		j["set"] = int(j.get("set", best_set))
		if j.get("supply_pref", "") in HAZARD.values() and j["supply_pref"] != hazard_item(j): # its region's 엘릭서, no longer the one for its hazard
			j["supply_pref"] = POTION_TIERS[-1]
	for j in jobs + job_offers:
		var fee: float = 1.0 if data.has("fee_v") or TRADES.has(j["monster"]) else REGION_FEE.get(job_region(j), 1.0)
		if fee < 1.0: # saved before 초원 got cheaper: same step, the new price
			j["reward"] = maxi(1, int(round(int(j["reward"]) * fee)))
	var saved_furn: Dictionary = data.get("furniture", {})
	for k in FURNITURE.keys() + FEST_PARTS.keys():
		if int(saved_furn.get(k, 0)) > 0:
			furniture[k] = int(saved_furn[k])
	for old in ["fband_2", "fband_3"]: # 행사 띠 D-2·D-3 became the one 행사 띠 (2026-12-15)
		if int(saved_furn.get(old, 0)) > 0:
			furniture["fband_1"] = int(furniture.get("fband_1", 0)) + int(saved_furn[old])
	var spost = data.get("posters", [])
	for i in mini(spost.size() if spost is Array else 0, 4):
		var q = spost[i]
		if not q is Dictionary:
			continue
		var bk := "fband_1" if str(q.get("band", "")).begins_with("fband_") else ""
		if FEST_PARTS.has(bk) and FEST_PARTS[bk]["part"] == "band":
			posters[i]["band"] = bk
		# a part that no longer fits (the old 8-cell layout's extra decorations, its single "main") goes back to the pile
		var al: Array = q.get("ads", [q.get("main", "")]) if (q.get("ads", []) is Array) else []
		var dl: Array = q.get("deco", []) if q.get("deco", []) is Array else []
		for row in [["ads", al, "main"], ["deco", dl, "deco"]]:
			for j in row[1].size():
				var pk := str(row[1][j])
				if not FEST_PARTS.has(pk) or FEST_PARTS[pk]["part"] != row[2]:
					continue
				if j < posters[i][row[0]].size():
					posters[i][row[0]][j] = pk
				else:
					_poster_back(pk)
	var saved_gym = data.get("gym_rooms", [])
	for r in mini(saved_gym.size() if saved_gym is Array else 0, gym_rooms.size()):
		for b in (saved_gym[r].get("blocks", []) if saved_gym[r] is Dictionary else []):
			var gk := str(b.get("key", "")) if b is Dictionary else ""
			if GYM_GEAR.has(gk) and gym_fits(gym_rooms[r]["blocks"], gk, Vector2i(int(b.get("x", 0)), int(b.get("y", 0)))):
				gym_rooms[r]["blocks"].append({"key": gk, "x": int(b["x"]), "y": int(b["y"])})
	var saved_owned = data.get("gym_owned", {})
	for gk in (saved_owned if saved_owned is Dictionary else {}):
		if GYM_GEAR.has(str(gk)):
			gym_owned[str(gk)] = int(saved_owned[gk])
	var saved_rooms = data.get("inn_rooms", [])
	for r in (saved_rooms.size() if saved_rooms is Array else 0): # an old 방4 empties into the pile below
		for b in (saved_rooms[r].get("blocks", []) if saved_rooms[r] is Dictionary else []):
			var fk := str(b.get("key", "")) if b is Dictionary else ""
			if not FURNITURE.has(fk):
				continue
			var bx := int(b.get("x", 0))
			var by := int(b.get("y", 0))
			if not data.has("inn5_v"): # migrate 4×4 or 6×6 room -> 5×5 with beds in 4 corners
				if FURNITURE[fk]["bed"]:
					bx = 0 if bx == 0 else INN_GRID.x - 1
					by = 0 if by == 0 else 3
				else:
					bx = clampi(bx, 0, INN_GRID.x - 1)
					by = clampi(by, 0, INN_GRID.y - 1)
			if r < inn_rooms.size() and inn_fits(inn_rooms[r]["blocks"], fk, Vector2i(bx, by)) and not (FURNITURE[fk]["bed"] and room_beds(r) >= INN_BEDS):
				inn_rooms[r]["blocks"].append({"key": fk, "x": bx, "y": by})
			else: # no longer fits: back to the pile, never lost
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
			# saved "slots" are ignored: ingredients can no longer be swapped (2026-12-11), every dish cooks its own recipe
			for n in ["sold", "gold"]:
				dishes[k][n] = int(d.get(n, 0))
	var saved_menu = data.get("menu")
	if saved_menu is Array and saved_menu.size() == menu_board.size():
		for i in menu_board.size():
			var mk := str(saved_menu[i])
			if mk != "" and menu_kind(mk) == menu_zone(i) and menu_board[menu_anchor(menu_zone(i))] == "":
				menu_board[menu_anchor(menu_zone(i))] = mk # one per zone (12-15): the first one stays
			elif menu_kind(mk) != "" and not on_menu(mk):
				_menu_drop(mk) # a 데코 that no longer fits goes back to the warehouse
	elif saved_menu is Array: # an older board (5×3, or 5×5 before 디저트·the 데코 spot): the same things, into their zones
		for mk in saved_menu:
			if menu_kind(str(mk)) != "":
				_menu_auto(str(mk))
				if not on_menu(str(mk)):
					_menu_drop(str(mk))
	else: # before the 메뉴판 (세트 gone, 12-15): what was on the menu goes up by itself
		for k in DISHES:
			var d = saved_dishes.get(k)
			if dish_open(k) and (not d is Dictionary or bool(d.get("on", true))):
				_menu_auto(k)
	var saved_sets = data.get("menu_sets")
	if saved_sets is Array and not saved_sets.is_empty(): # 세트 메뉴 (12-21); an older save keeps its one board as 세트 1, 판매 중
		menu_sets = []
		for s in saved_sets:
			var b := []
			b.resize(MENU_DECO + 1)
			b.fill("")
			var sb = s.get("board") if s is Dictionary else null
			if sb is Array and sb.size() == b.size():
				for i in b.size():
					var mk := str(sb[i])
					if mk != "" and menu_kind(mk) == menu_zone(i) and b[menu_anchor(menu_zone(i))] == "":
						b[menu_anchor(menu_zone(i))] = mk
			menu_sets.append({"board": b, "on": bool(s.get("on", false)) if s is Dictionary else false})
		for i in range(menu_sets.size() - 1, -1, -1): # more 판매 중 than the rank allows: the last ones rest
			if menu_on_count() > menu_set_cap():
				menu_sets[i]["on"] = false
		_pad_sets()
		menu_set_pick(clampi(int(data.get("menu_cur", 0)), 0, menu_sets.size() - 1))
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
		if cr is Dictionary and craft_keys().has(cr.get("product", "")): # an old save's good on the anvil: done (no craft time now)
			backroom[cr["product"]] += 1
	var saved_displays = data.get("displays", {}) # older saves have none: _sync_displays fills them in
	if saved_displays is Dictionary:
		var old4: bool = not data.has("shelf56_v") # 4×4 매대 1~3장 (or the short-lived 8×8·6×6·5×5) → one 6×6 (2026-12-15; 5×6 saves fit as they are): shelfN sits at its quarter, then any free spot
		var sids: Array = saved_displays.keys()
		sids.sort_custom(func(x, y): return slot_kind(x) == "shelf" and slot_kind(y) != "shelf") # the 매대 keeps its places; 얼음·화염 매대 goods (gone 12-20) take what is free
		for sid in sids:
			if not GRID.has(slot_kind(sid)) and not slot_kind(sid) in ["cold", "hot"]:
				continue
			var id: String = "shelf0" if (old4 and slot_kind(sid) == "shelf") or slot_kind(sid) in ["cold", "hot"] else sid
			var off := Vector2i(4 * (int(sid.right(1)) % 2), 4 * (int(sid.right(1)) / 2)) if id != sid and slot_kind(sid) == "shelf" else Vector2i()
			var d = saved_displays[sid]
			if not d is Dictionary: # older saves: one product name per display -> one block of it
				d = {"blocks": [{"key": str(d), "x": 0, "y": 0}] if PRODUCTS.has(str(d)) else []}
			if not displays.has(id):
				displays[id] = {"blocks": []}
			for b in d.get("blocks", []):
				var k: String = str(b.get("key", "")) if b is Dictionary else ""
				var cell := Vector2i(int(b.get("x", 0)), int(b.get("y", 0))) + off if k != "" else Vector2i()
				var rot := posmod(int(b.get("r", 0)), 4) if k != "" else 0
				if PRODUCTS.has(k) and fits_kind(id, k) \
						and not fits(displays[id]["blocks"], GRID[slot_kind(id)], k, cell, -1, rot):
					var at := find_spot(displays[id]["blocks"], GRID[slot_kind(id)], k) # new shapes (매대 12-15, 얼음·화염 12-17): wherever it fits
					if not at.is_empty():
						cell = at[0]
						rot = at[1]
				if PRODUCTS.has(k) and fits_kind(id, k) and \
						fits(displays[id]["blocks"], GRID[slot_kind(id)], k, cell, -1, rot):
					var units := clampi(int(b.get("units", 0)), 0, block_cap(k))
					backroom[k] += maxi(int(b.get("units", 0)) - units, 0) # more than a block holds now (진열대 upgrade gone): the rest to the warehouse
					displays[id]["blocks"].append({"key": k, "x": cell.x, "y": cell.y, "r": rot, "units": units,
						"discount": 0})
				elif PRODUCTS.has(k): # a bad block: keep its goods
					backroom[k] += int(b.get("units", 0))
	for r in data.get("receipts", []):
		if r is Dictionary and r.has("day"):
			receipts.append(r)
	receipts_unread = int(data.get("receipts_unread", 0))
	for r in data.get("reports", []):
		if r is Dictionary and r.has("monster"):
			reports.append(r)
	reports_unread = int(data.get("reports_unread", 0))
	var gv := int(data.get("gear_v", 0))
	for pair in [["gear_bag", gear_bag], ["gear_shop", gear_shop]]:
		var gb = data.get(pair[0], {})
		if gb is Dictionary:
			for k in gb:
				if PRODUCTS.get(gear_base(str(k)), {}).has("gear") and int(gb[k]) > 0:
					var nk := str(k) if gv >= 5 else _gear_v5(str(k))
					pair[1][nk] = int(pair[1].get(nk, 0)) + int(gb[k])
	if gv < 5: # older gear keys (별·강화 시절) → 체력형 중
		for m in mercs:
			for p in m.get("gear_slots", {}).keys():
				m["gear_slots"][p] = _gear_v5(str(m["gear_slots"][p]))
	boxes = {}
	var sbx = data.get("boxes", {})
	for k in (sbx if sbx is Dictionary else {}):
		if REGIONS.has(str(k).get_slice("@", 0)) and int(sbx[k]) > 0:
			boxes[str(k).get_slice("@", 0) + "@%d" % clampi(int(str(k).get_slice("@", 1)), 0, 2)] = int(sbx[k])
	var sg = data.get("shop_gear", [])
	shop_gear = (sg if sg is Array else []).map(func(k): return str(k)).filter(func(k): return PRODUCTS.get(gear_base(k), {}).has("gear"))
	shop_rolled = bool(data.get("shop_rolled", false))
	var ap = data.get("applicants", [])
	if ap is Array:
		for a in ap:
			if a is Dictionary and SKILLS.has(a.get("skill", "")) and sprites.has(a.get("sprite", "")):
				var na: Dictionary = a.duplicate(true)
				na["lv"] = clampi(int(a.get("lv", 1)), 1, MERC_LV_MAX)
				na["exp"] = int(a.get("exp", 0))
				_lv_stats(na)
				applicants.append(na)
	applied = bool(data.get("applied", false))
	if not data.has("drop_v"): # 장비 드롭 (12-18): what members kept in their bags goes to the guild's chest; wear and 강화 are gone
		for m in mercs:
			for part in m.get("bag", {}):
				for b in m["bag"][part]:
					var bk := str(b.get("key", ""))
					if PRODUCTS.get(bk, {}).has("gear"):
						gear_bag[bk] = int(gear_bag.get(bk, 0)) + 1
	for m in mercs:
		m.erase("bag")
		m["uses"] = {}
		m["plus"] = {}
		m["gems"] = {}
	reputation = int(data.get("reputation", 0))
	var sa = data.get("sold_all", {})
	if sa is Dictionary:
		for k in sa:
			if PRODUCTS.has(k) and sa[k] is Array and sa[k].size() == 2:
				sold_all[k] = [int(sa[k][0]), int(sa[k][1])]
	var t = data.get("today")
	if t is Dictionary and t.has("day") and t.has("stats"): # JSON turns ints into floats
		today = {"day": int(t["day"]), "wallet": int(t.get("wallet", wallet)), "stats": t["stats"],
			"sold": t.get("sold", {}), "extra": t.get("extra", {}), "in": float(t.get("in", 0)), "out": float(t.get("out", 0))}
	_sync_fest_hunts() # season hunts follow the posters (old saves had them on the map)
	var fk = data.get("fest_known")
	if fk is Dictionary:
		fest_known = fk
	else: # 행사 부품 제작법이 연구가 됨 (2026-12-14): 예전 세이브는 가진 부품만 배운 걸로
		for k in FEST_PARTS:
			if int(furniture.get(k, 0)) > 0 or posters.any(func(q): return q["band"] == k or k in q["ads"] or k in q["deco"]):
				fest_known[k] = true
	fest_known["fband_1"] = true
	for old in ["fband_2", "fband_3"]: # paid for (E 100, C 400): given back once, the part is gone
		if fest_known.has(old):
			fest_known.erase(old)
			wallet += 100 if old == "fband_2" else 400
	var shown := {} # one block per good: old saves hung the same part on several 마네킹; the later ones go back to the warehouse
	for id in displays:
		var keep := []
		for b in displays[id]["blocks"]:
			if shown.has(b["key"]):
				backroom[b["key"]] += int(b["units"])
			else:
				shown[b["key"]] = true
				keep.append(b)
		displays[id]["blocks"] = keep.filter(func(b): return not PRODUCTS[b["key"]].has("season"))
		for b in keep:
			if PRODUCTS[b["key"]].has("season"):
				backroom[b["key"]] += int(b["units"])
	for k in PRODUCTS: # put away (12-20): what is left of them is paid back at its price
		if PRODUCTS[k].has("season"):
			wallet += backroom[k] * int(PRODUCTS[k]["price"])
			backroom[k] = 0
	_sync_forge_blueprints()
	_recount()
	if not data.has("fac_v"): # 시설 등급이 업그레이드·공간을 엶 (2026-12-14): 예전 세이브는 지금 길드 등급에서, 가진 것은 그대로
		upgrades["supplier"]["level"] = mini(maxi(lv("supplier"), rep_level()), upgrades["supplier"]["max"])
		if lv("fridge") > 0:
			upgrades["stamina_lab"]["level"] = 1
			upgrades["elixir_lab"]["level"] = 1
		upgrades["trade"]["level"] = 1
