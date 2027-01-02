extends SceneTree
## 받은 의뢰를 밤 지도에서 끝낼 수 있나: 의뢰마다 할 자리 · 표시 · 진행 수 · 글
## 실행: python tests/run_tests.py quest_marks

var _failures: int = 0


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	_test_every_quest()
	_test_progress()
	_test_missing()
	_test_words()
	print("모두 통과" if _failures == 0 else "실패 %d개" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(cond: bool, label: String) -> void:
	print("  ok   " if cond else "  FAIL ", label)
	if not cond:
		_failures += 1


func _run() -> RunState:
	GameStore.now.start_test_run("res://data/run/test_mid_day9.json")
	var run: RunState = GameStore.now.run
	run.night_index += 1
	return run


func _clear(board: QuestBoard) -> void:
	board.active.clear()
	board.offers.clear()
	board.recruit_offer = {}
	board.recruit_active = {}


## 1막에서 걸리는 의뢰 · 영입 부탁 전부: 세 밤마다 갈 수 있는 자리가 있어야 함
func _test_every_quest() -> void:
	print("[의뢰마다 할 자리]")
	var run: RunState = _run()
	var board: QuestBoard = run.territory.quest_board
	var nights: int = 0
	for q: QuestData in QuestBoard.all():
		var paths: Array = [""] if q.kind != "recruit" else QuestBoard.recruit_paths(q)
		if q.kind == "recruit" and String(QuestBoard.recruit_info(q).get("kind", "")) != "sup":
			continue  # 밤 동료는 쪽지로 안 옴
		for path: String in paths:
			_clear(board)
			if q.kind == "recruit":
				board.recruit_active = {"uid": 1, "id": q.id, "name": q.title, "path": path, "progress": 0, "ready": false}
			else:
				board.active.append(board._make(q, run.rng))
			if board.night_rows({"x": {"id": "note:" + q.id}}).is_empty():
				continue
			var empty: int = 0
			for k in 3:
				run.rng.seed = 100 + k * 37
				var night: NightMapLogic = run.make_night_map()
				nights += 1
				for row: Dictionary in night.quests.rows:
					if night.quests.sites(row).is_empty() and not night.quests.done(row):
						empty += 1
				if night.quests.rows.is_empty():
					empty += 1
			_check(empty == 0, "%s%s: 세 밤 모두 갈 자리가 있음 (없던 것 %d)" % [q.title, " (%s)" % QuestBoard.recruit_task_text(q, path) if path != "" else "", empty])
	_check(nights > 20, "돌려 본 밤 %d" % nights)


func _test_progress() -> void:
	print("[진행 수 · 표시]")
	var run: RunState = _run()
	var board: QuestBoard = run.territory.quest_board
	_clear(board)
	board.active.append(board._make(QuestBoard.data("wolf_pack"), run.rng))
	var night: NightMapLogic = run.make_night_map()
	var row: Dictionary = night.quests.rows[0]
	var at: String = night.quests.sites(row)[0]
	_check(night.quests.marks().has(at) and night.quests.line(row).ends_with("늑대 0 / 3") and night.quests.where(row).contains("쪽"), "받은 의뢰가 지도에 · %s · %s" % [night.quests.line(row), night.quests.where(row)])
	night.quest_kills = {"wolf": 2, "sigil_wolf": 1, "bandit": 4}
	_check(night.quests.done(row) and night.quests.marks().is_empty() and night.quests.where(row).contains("새벽에"), "세 마리 → 표시가 사라지고 「%s」" % night.quests.where(row))
	board.on_night(night.quest_kills, 0, 0, 0)
	_check(bool(board.active[0].ready) and board.night_rows().is_empty(), "새벽에 끝 → 다음 밤엔 안 나옴")
	# 가져오기: 창고 + 오늘 밤 주운 것
	_clear(board)
	board.active.append(board._make(QuestBoard.data("lodge_hide"), run.rng))
	run.territory.items["hide"] = 2
	night = run.make_night_map()
	row = night.quests.rows[0]
	night.loot["hide"] = 1
	_check(night.quests.have(row) == 3, "가죽: 창고 2 + 오늘 밤 1 = %d" % night.quests.have(row))
	night.loot["hide"] = 9
	_check(night.quests.where(row).contains("넘기"), "다 모으면 넘기라고 (%s)" % night.quests.where(row))
	# 길 잃은 사람을 못 데려와도 의뢰는 남음
	_clear(board)
	board.active.append(board._make(QuestBoard.data("lost_family"), run.rng))
	var lines: Array[String] = board.on_night({}, 0, 0, 0)
	_check(lines.is_empty() and board.active.size() == 1, "못 데려온 밤: 실패하지 않고 다음 밤에 다시")


## 할 자리가 하나도 없는 밤: 이름 없는 자리 하나가 그 의뢰의 것이 됨
func _test_missing() -> void:
	print("[자리가 없으면 하나 놓음]")
	var run: RunState = _run()
	var board: QuestBoard = run.territory.quest_board
	_clear(board)
	for id: String in ["wolf_pack", "elite_ghoul", "lost_family"]:
		board.active.append(board._make(QuestBoard.data(id), run.rng))
	var night: NightMapLogic = run.make_night_map()
	for row: Dictionary in night.quests.rows:
		for at: String in night.pins.keys():
			if night.quests.fits(row, at, night.pins[at]) and NightMapLogic.LANE_KINDS.has(String(night.pins[at].kind)) or String(night.pins[at].kind) == "lost":
				night.pins[at].battles = ["bandit"]
				night.pins[at].kind = "bandit"
				night.pins[at].event = ""
	night.quests.place_missing()
	for row: Dictionary in night.quests.rows:
		_check(not night.quests.sites(row).is_empty(), "%s: %s" % [row.title, night.quests.sites(row)])


func _test_words() -> void:
	print("[쉬운 글]")
	var run: RunState = _run()
	var board: QuestBoard = run.territory.quest_board
	for q: QuestData in QuestBoard.all():
		if q.kind != "recruit":
			_check(q.where != "" and QuestBoard.task_text(q) != "" and QuestBoard.reward_text(q) != "", "%s — %s / %s / %s" % [q.title, QuestBoard.task_text(q), q.where, QuestBoard.reward_text(q)])
			continue
		for path: String in QuestBoard.recruit_paths(q):
			var words: String = QuestBoard.recruit_task_text(q, path)
			_check(words != "" and not words.contains("★") and not words.contains("잔가지") and not words.contains(":"), "%s — %s" % [q.title, words])
	# 아직 못 짓는 건물을 바라는 부탁은 못 고름
	run.territory.stage = 1
	var need: QuestData = QuestBoard.data("rc_carpenter")
	var why: String = board.path_block(need, "hard")
	_check((TerritoryLogic.building_data("tavern").unlock_stage <= 1 and run.territory.unlocks.is_open("tavern")) == (why == ""), "선술집을 못 지으면 그 부탁은 닫힘 (%s)" % why)
