extends SceneTree
## 2막을 첫 아침부터 카시안과 그 뒤까지 끝까지 돌림 (docs/changes/act2-start.md): 모두 쉬기 · 모두 지기 · 모두 접기 · 모두 이기기 · 동료 없이 이어 온 판. 날마다 저장하고 다시 엶.
## 날마다 보는 것: 할 일 글이 안 깨짐 · 쉬기 확인 창의 「잃는 것」이 실제와 같음 · 같은 자리에서 맴돌지 않음
## 실행: Godot 콘솔 exe --headless --path . --script res://tests/test_act2_whole.gd

const MOST_DAYS: int = 40

var _failures: int = 0
var gs: GameStore


func _initialize() -> void:
	create_timer(600.0).timeout.connect(func() -> void:
		print("FAIL 시간 초과")
		quit(2))
	_go.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _go() -> void:
	await process_frame
	gs = root.get_node("GameState")
	# 하루에 3초쯤 걸려서 한 번에 한 판만: 그냥 돌리면 이기기, `-- rest` 처럼 주면 그 판 (한 판에 1 ~ 2분)
	var plays: Dictionary = {
		"rest": ["모두 쉬기", "rest", 12, 5], "lose": ["모두 지기", "lose", 12, 5], "fold": ["셋 다 접기", "fold", 12, 5], "win": ["모두 이기기", "win", 12, 5],
		"alone_rest": ["동료 없이 · 9일에 이긴 판 · 쉬기", "rest", 9, 0], "alone_lose": ["동료 없이 · 15일에 이긴 판 · 지기", "lose", 15, 0],
	}
	var asked: PackedStringArray = OS.get_cmdline_user_args()
	if asked.is_empty():
		_test_light()
		asked = ["win"]
	for key: String in asked:
		var play: Array = plays[key]
		_play(String(play[0]), String(play[1]), int(play[2]), int(play[3]))
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)


## 본편처럼: 1막을 이긴 판 (그날 · 동료 수) → begin_act2
func _begin(day: int, party: int) -> RunState:
	gs.start_new_run()
	var p: Dictionary = TestPreset.read(gs.ACT2_START).duplicate(true)
	p.day = day + 1  # 이긴 다음 날 아침
	p.nights_done = day
	p.hunters = (p.hunters as Array).slice(0, party)
	TestPreset.apply(gs.run, p)
	gs.run.field_flags.erase(TestPreset.NO_CUTSCENES)
	gs.run.begin_act2()
	return gs.run


func _copy(run: RunState) -> RunState:
	return RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))


func _rest(run: RunState) -> void:
	run.run_day()
	run.leave_territory()
	run.rest_night()
	run.spoils.picks_left = 0
	run.territory.day = run.territory_day()


## 목표 자리에서 싸움마다 이기거나 (win) 짐. 길 걷기는 다른 테스트가 봄
func _fight(run: RunState, win: bool) -> void:
	run.run_day()
	run.leave_territory()
	var night: NightMapLogic = run.make_night_map()
	night.recruited.connect(run.rescue_log.on_rescued)
	for i in 8:
		var at: String = Act2Plan.goal_site(run, night.flags)
		if night.returned or at == "":
			break
		night.site = at
		if night.pin_at(at).has("land_after"):
			night.site_work.act("land:ally")
			if not night.pin_at(at).has("land_after"):
				continue
			night.site_work.act("land:occupy")
			continue
		if not night.is_waiting_battle():
			night.arrive_pin()
		if not night.is_waiting_battle():
			night.site_work.act("fight")
		if not night.is_waiting_battle():
			break
		night.fight.resolve_battle(BattleOutcome.Result.VICTORY if win else BattleOutcome.Result.DEFEAT)
		if Act2Plan.step(run, night.flags) == "carried":
			break
	if not night.returned:
		night.returned = true
	run.end_night_map(night)
	run.night_done = true
	run.spoils.picks_left = 0
	run.territory.day = run.territory_day()


func _defend(run: RunState, win: bool) -> void:
	run.defense.hold_hunters()
	run.run_day()
	run.leave_territory()
	run.defense.start_hunters({})
	for i in 3:
		if not run.defense.hunters_battle_done(BattleOutcome.Result.VICTORY if win else BattleOutcome.Result.DEFEAT):
			break
	run.defense.finish_hunters()
	run.spoils.picks_left = 0
	run.territory.day = run.territory_day()


func _sum(run: RunState, key: String) -> int:
	var out: int = 0
	for realm: String in Act2Plan.ORDER:
		var v: Variant = run.field_flags.get(key + realm, 0)
		out += (1 if v else 0) if v is bool else int(v)
	return out


func _missed(run: RunState) -> int:
	return Act2Plan.ORDER.filter(func(r: String) -> bool: return Act2Plan.lamp_of(run.field_flags, r) == Act2Plan.MISSED).size()


## 쉬면서, 미리 알려 준 것과 실제로 잃은 것을 견줌. 다르면 글
func _rest_told(run: RunState) -> String:
	var told: String = "\n".join(PackedStringArray(Act2Plan.rest_loss(run)))
	var was: Array[int] = [_missed(run), _sum(run, Flags.ACT2_LOST), _sum(run, Flags.ACT2_TAKEN), Act2Plan.fort_light(run.field_flags)]
	_rest(run)
	var bad: PackedStringArray = []
	if told.contains("훔칠 기회") or told.contains("지킬 기회"):
		if _missed(run) == was[0]:
			bad.append("등은 안 잃음")
	elif _missed(run) > was[0]:
		bad.append("등을 말 안 함")
	if (told.contains("결판 기회") or told.contains("마지막 기회")) != (_sum(run, Flags.ACT2_LOST) > was[1]):
		bad.append("결판 기회")
	if told.contains("행렬에 잃") != (_sum(run, Flags.ACT2_TAKEN) > was[2]):
		bad.append("행렬")
	if told.contains("요새의 빛 +1") != (Act2Plan.fort_light(run.field_flags) > was[3]):
		bad.append("요새의 빛 %d → %d" % [was[3], Act2Plan.fort_light(run.field_flags)])
	return "" if bad.is_empty() else "%s | %s" % [", ".join(bad), told]


func _play(title: String, how: String, day: int, party: int) -> void:
	print("[%s]" % title)
	var run: RunState = _begin(day, party)
	_check(run.territory.day == day + 1 and run.hunter_list.size() == party, "%d일 아침 · 동료 %d" % [run.territory.day, party])
	var bad: PackedStringArray = []
	var steps: PackedStringArray = []
	var seen: Array[String] = []
	var forts: int = 0
	var lights: Array[int] = []
	for i in MOST_DAYS:
		run = _copy(run)
		gs.run = run
		for j in 20:  # 아침 장면과 물음
			var id: String = Act2Plan.scene_due(run)
			if id != "":
				seen.append(id)
				if Act2Plan.take_scene(run, id).pages.is_empty():
					bad.append("%s 장면이 빔" % id)
				continue
			var ask: String = Act2Plan.question_due(run)
			if ask == "":
				break
			match ask:
				"reveal":
					Act2Plan.reveal(run, "mirror" if run.territory.suspicion >= 100 else "denied")
				"four":
					Act2Plan.asked(run)
					Act2Plan.raise_four(run, String(Act2Plan.four_due(run)[0].id))
				"five":
					Act2Plan.asked(run)
					Act2Plan.raise_five(run, "FiveDone")
		var step: String = Act2Plan.step(run)
		steps.append(step)
		var text: String = run.quests.main_line() + run.quests.main_goal() + JSON.stringify(Act2Plan.todos(run).map(func(t: Dictionary) -> String: return String(t.text) + String(t.right)))
		if text.contains("{") or text.contains("%d") or text.contains("%s") or not run.quests.main_line().contains(" — "):
			bad.append("%d일 글: %s" % [run.territory.day, text])
		if run.act_over != "":
			bad.append("%d일 끝남: %s" % [run.territory.day, run.act_over])
			break
		if step == "end":
			break
		if step == "defend":
			_defend(run, how == "win")
			continue
		if how == "fold":
			var realm: String = Act2Plan.current(run.field_flags)
			if realm != "":
				Act2Plan.card_act(run, realm, "fold")
		if step == "fort":
			forts += 1
			lights.append(Act2Plan.fort_light(run.field_flags))
			if forts > 4:  # 나흘을 미루거나 진 뒤에 이김
				_fight(run, true)
				continue
		if step == "pick" and how in ["win", "lose"]:
			Act2Plan.pick(run, Act2Plan.next_land(run.field_flags))
		if how in ["win", "lose"] and Act2Plan.goal_site(run) != "":
			if how == "win":
				var at: String = Act2Plan.current(run.field_flags)
				if at != "" and not run.field_flags.has(Flags.ACT2_DEMAND + at) and at != "west":
					run.field_flags[Flags.ACT2_DEMAND + at] = true
			_fight(run, how == "win")
			continue
		var wrong: String = _rest_told(run)
		if wrong != "":
			bad.append("쉬기 %s: %s" % [step, wrong])
	print("    %s" % " · ".join(steps))
	_check(bad.is_empty(), "글 · 장면 · 잃는 것이 맞음 %s" % " / ".join(bad.slice(0, 4)))
	_check(Act2Plan.step(run) == "end" and run.field_flags.has(Flags.ACT2_DONE), "백야 요새를 넘어 끝까지 (%d일, 요새의 빛 %s)" % [run.territory.day, lights])
	_check(seen.has("house") and seen.has("letter") and seen.has("reveal") and seen.has("march") and seen.has("after_fort"), "꼭 나와야 하는 장면이 다 나옴")
	if how == "rest" or how == "fold":
		_check(lights[-1] == 3, "요새를 미루면 밝아지고 3에서 멈춤 %s" % [lights])
	elif how == "lose":
		_check(lights[-1] == 1 and int(run.field_flags[Flags.ACT2_FALLS]) == 4, "지면 1까지만 어두워짐 %s" % [lights])
	var fin: StoryScript = Act2Plan.take_scene(run, "cassian")
	_check(not fin.pages.is_empty(), "카시안 장면")
	var recap: Array[String] = Act2Plan.recap(run)
	_check(not recap.is_empty() and recap[-1].contains("이야기는 여기까지") and run.quests.main_line().contains("백야 요새를 넘음"), "끝을 알려 줌: %s" % run.quests.main_line())
	for i in 2:
		_check(Act2Plan.rest_loss(run).is_empty(), "끝난 뒤에는 잃는 것이 없음")
		_rest(run)
	_check(Act2Plan.step(run) == "end" and run.act_over == "" and Act2Plan.todos(run).is_empty(), "그 뒤로도 영지가 이어짐")


## 얻은 두 땅 · 기획의 그날
func _day(on: int) -> RunState:
	var run: RunState = _begin(12, 5)
	var f: Dictionary = run.field_flags
	for realm: String in Act2Plan.ORDER:
		f[Flags.ACT2_ROAD + realm] = Act2Plan.DARK
		f[Flags.ACT2_LAMP + realm] = Act2Plan.STOLEN
		f[Flags.ACT2_DUEL + realm] = Act2Plan.WON if realm != "north" else Act2Plan.FOLDED
		if realm != "north":
			f[Flags.ACT2_OUT + realm] = Act2Plan.OCCUPY
	f[Flags.ACT2_NORTH] = true
	f[Flags.ACT2_TALE] = 1
	f[Flags.ACT2_REVEAL] = "told"
	f[Flags.ACT2_HELD] = 3
	f[Flags.ACT2_DAY19] = run.territory.day - (on - 19)
	return run


func _test_light() -> void:
	print("[22일 밤에 서쪽을 되찾음]")
	var run: RunState = _day(22)
	var f: Dictionary = run.field_flags
	f[Flags.ACT2_TAKEN + "west"] = true
	f[Flags.ACT2_SCARS] = 1
	f[Flags.ACT2_FEAST] = "south"
	f[Flags.ACT2_GO] = "west"
	_check(Act2Plan.fort_light(f) == 3 and run.quests.main_line().begins_with("서쪽 되찾기 — ") and run.quests.main_goal().contains("땅이 돌아오고"), "제목이 되찾기: %s" % run.quests.main_line())
	_fight(run, true)
	_check(Act2Plan.fort_light(f) == 2 and not f.has(Flags.ACT2_TAKEN + "west") and not f.has(Flags.ACT2_BEATEN), "요새의 빛은 한 칸만 (3 → %d)" % Act2Plan.fort_light(f))
	print("[간다고 해 놓고 쉰 밤]")
	run = _day(21)
	f = run.field_flags
	f[Flags.ACT2_DUEL + "north"] = Act2Plan.OPEN
	f[Flags.ACT2_TAKEN + "west"] = true
	f[Flags.ACT2_GO] = "west"
	_check(Act2Plan.rest_loss(run).any(func(t: String) -> bool: return t.contains("결판 기회")), "미리 알려 줌 %s" % [Act2Plan.rest_loss(run)])
	_rest(run)
	_check(int(f.get(Flags.ACT2_LOST + "north", 0)) == 1, "쉬면 결판 기회가 줆")
	print("[약속을 미룸]")
	run = _day(23)
	f = run.field_flags
	run.hunter_list[0]["star"] = 3
	_check(Act2Plan.question_due(run) == "five", "23일 아침에 물음")
	Act2Plan.raise_five(run, "FiveDone")
	_check(Act2Plan.question_due(run) != "five" and Act2Plan.todos(run).any(func(t: Dictionary) -> bool: return String(t.get("open", "")) == "five"), "미루면 할 일에 남음")
	Act2Plan.raise_five(run, String(run.hunter_list[0].id))
	_check(int(run.hunter_list[0].star) == 5, "나중에 들어도 ★5")
	run = _day(21)
	run.stories.check_open()
	_check(run.quests.main_goal().contains("약속을 돌려줘요"), "며칠 전부터 약속을 알림")
	print("[요새에서 진 다음 밤]")
	run = _day(24)
	f = run.field_flags
	f[Flags.ACT2_FELL] = true
	_rest(run)
	_check(Act2Plan.rest_loss(run).is_empty(), "진 다음 밤은 쉬어도 됨")
	_rest(run)
	_check(Act2Plan.fort_light(f) == 1 and Act2Plan.rest_loss(run).size() == 1, "하루만")
	_rest(run)
	_check(Act2Plan.fort_light(f) == 2 and "\n".join(PackedStringArray(run.last_night.notes)).contains("야근"), "그다음부터 밝아짐")
