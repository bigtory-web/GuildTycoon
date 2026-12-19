# 1~3일차 퀘스트 흐름 테스트 (docs/기획.md "1~3일차 퀘스트"). A new game, done by a bot that does only what each
# quest line asks, checking the locks on the way. Ends with QUEST_OK, or QUEST_FAIL <why>.
# Run from the project folder:  & .\tools\run.ps1 -Harness tools\quest.gd -TimeoutSec 240
# Appended to main.gd by run.ps1, so it reads main's variables directly.
var _qh := 0
var _qseen := -2
var _qfail := ""


func _qtabs() -> Array:
	var out := []
	for i in panel.tabs.get_tab_count():
		if not panel.tabs.is_tab_hidden(i):
			out.append(panel.tabs.get_tab_title(i))
	return out


func _qcheck(ok: bool, why: String) -> void:
	if not ok and _qfail == "":
		_qfail = "q%d day %d: %s" % [quest, day_of(game_time), why]


func _physics_process(_d: float) -> void:
	_qh += 1
	if _qh == 2:
		Engine.time_scale = 20.0
		_qcheck(quest == 0, "a new game starts at quest 0")
		_qcheck(not has_f2(), "1층 only at the start")
		_qcheck(slot_choices(slot_ids()[0]) == ["herb", "bread", "scroll"], "매대 list is 약초·빵·주문서, got %s" % [slot_choices(slot_ids()[0])])
		_qcheck(_shelved_kinds() == 0, "the first 매대 starts empty")
	if quest != _qseen: # entering a quest: the tabs it should show, then tap its line like a player
		_qseen = quest
		var t := _qtabs()
		print("Q ", quest, " day ", day_of(game_time), " ", t)
		if quest >= 0:
			_qcheck(("의뢰" in t) == (quest >= 2), "의뢰 tab from quest 2")
			_qcheck(("연구" in t) == (quest >= 6), "연구 tab from quest 6")
			_qcheck(has_f2() or quest < 6, "2층 by E급 (quest 6); 판매 명예로 더 일찍 올 수 있음 (고용을 기다리면 하루가 넘어감)")
			if QUEST_TAB[quest] != "":
				_quest_go()
				_qcheck(panel.tabs.get_tab_title(panel.tabs.current_tab) in [QUEST_TAB[quest], "진열"], "tapping the line opens its tab")
	if _qh == 120: # time has passed with an empty 매대: nobody may have come
		_qcheck(customers.is_empty(), "no visitors before goods are on the 매대")
		for k in ["herb", "bread", "scroll"]:
			for c in 16:
				if not on_display(k):
					place_block(slot_ids()[0], k, Vector2i(c % 4, c / 4))
	match quest:
		2:
			if not applicants.is_empty() and hire_merc(str(applicants[0]["name"])):
				print("HIRED day ", day_of(game_time), " wallet ", wallet)
		3:
			if not job_offers.is_empty() and not mercs.is_empty():
				for m in mercs: # everyone at home, as a player would
					if assign_party(job_offers[0]["id"], m["id"]):
						set_go(job_offers[0]["id"], true)
		6:
			buy("pub")
		7:
			start_research("r_beer")
		9:
			honor = maxi(honor, research_cost("r_pudding")) # shortcut: the bot does not wait for 명예 from jobs
			start_research("r_pudding")
		10:
			materials["jelly"] = maxi(materials["jelly"], 4) # shortcut: or it waits days for jelly to come back
	if _qfail != "":
		print("QUEST_FAIL ", _qfail)
		get_tree().quit()
	elif quest == -1:
		print("QUEST_OK day ", day_of(game_time))
		get_tree().quit()
	elif day_of(game_time) > 6:
		print("QUEST_FAIL stuck at quest %d on day %d (wallet %d, mercs %d, pudding %s)" % [quest, day_of(game_time), wallet, mercs.size(), dishes.get("pudding", {})])
		get_tree().quit()
