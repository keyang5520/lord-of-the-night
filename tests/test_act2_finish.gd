extends SceneTree
## 2막 19 ~ 24일 (docs/changes/act2-start.md): ★4 → 북쪽 등 지키기 → 은빛 행렬 → 브론 → 떠난 사람 → ★5 → 백야 요새 세 판 → 카시안. 새 장치 넷 · 이어 쓰기 · 5성의 약속.
## 실행: Godot 콘솔 exe --headless --path . --script res://tests/test_act2_finish.gd   (-- fights = AI로 전투마다 12판 재기)

var _failures: int = 0
var gs: GameStore
var _rules: Dictionary = {}  # 대사 갈래: 장면 id → 조건까지 적힌 글
var _said: Dictionary = {}  # 대사 갈래: 이미 만든 장면의 글


func _initialize() -> void:
	create_timer(900.0).timeout.connect(func() -> void:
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
	if "fights" in OS.get_cmdline_user_args():
		_fights()
	elif "lines" in OS.get_cmdline_user_args():  # 대사만 (몇 초)
		_test_lines()
		_test_people()
		_test_after()
	elif "gimmicks" in OS.get_cmdline_user_args():  # 새 장치와 별만 (한 번에 다 돌리면 시간 제한 120초를 넘음)
		_test_keep()
		_test_furnace()
		_test_mirrors()
		_test_gate()
		_test_white()
		_test_stars()
	else:
		_test_story()
		_test_taken()
		_test_slip()
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)


## 기획의 19일 낮 (방어전이 끝난 다음 날)
func _at_19(how: String = Act2Plan.OCCUPY) -> RunState:
	gs.start_act2_trial(false)
	var run: RunState = gs.run
	for realm: String in ["west", "south"]:
		Act2Plan.pick(run, realm)
		Act2Plan.stole(run.field_flags, realm)
		run.field_flags[Flags.BASE_OPEN + String(Act2Plan.land(realm).lamp_site)] = true
		run.field_flags[Flags.ACT2_MET + realm] = true
		run.field_flags[Flags.GATE + realm] = true
		Act2Plan.meet(run, realm)
		Act2Plan.pick_branch(run, realm, "a")
		Act2Plan.choose(run.field_flags, realm, how)
	run.field_flags[Flags.ACT2_TALE] = run.territory.day
	Act2Plan.reveal(run, "denied")
	run.defense.start_hunters({})
	for i in 3:
		run.defense.hunters_battle_done(BattleOutcome.Result.VICTORY)
	run.defense.finish_hunters()
	run.spoils.picks_left = 0
	run.territory.day = run.territory_day()
	_scenes(run)
	return run


func _scenes(run: RunState) -> Array[String]:
	var seen: Array[String] = []
	for i in 20:
		var id: String = Act2Plan.scene_due(run)
		if id == "":
			break
		Act2Plan.take_scene(run, id)
		seen.append(id)
	return seen


func _rest(run: RunState) -> void:
	run.run_day()
	run.leave_territory()
	run.rest_night()
	run.spoils.picks_left = 0
	run.territory.day = run.territory_day()


func _night(run: RunState) -> NightMapLogic:
	run.run_day()
	run.leave_territory()
	var night: NightMapLogic = run.make_night_map()
	night.recruited.connect(run.rescue_log.on_rescued)
	return night


func _sunrise(run: RunState, night: NightMapLogic) -> void:
	if not night.returned:
		night.go_home()
	run.end_night_map(night)
	run.night_done = true
	run.spoils.picks_left = 0
	run.territory.day = run.territory_day()


func _walk(night: NightMapLogic, letter: String, last: int) -> bool:
	for k in range(int(night.map.site(night.site).trunk_k) + 1, last + 1):
		var to: String = "%s_t%d" % [letter, k]
		if not night.can_move(to):
			_check(false, "%s로 갈 수 있음 (%s)" % [to, night.move_block_reason(to)])
			return false
		night.move_to(to)
		if night.is_waiting_battle() and k != last:
			_check(false, "%s에 싸움이 없음 %s" % [to, night.pin_here()])
			return false
	return true


func _win(night: NightMapLogic) -> void:
	night.fight.resolve_battle(BattleOutcome.Result.VICTORY)


func _mate(run: RunState, named: String) -> Dictionary:
	for h: Dictionary in run.hunter_list:
		if String(h.get("named", "")) == named:
			return h
	return {}


func _test_story() -> void:
	print("[19일: 빈자리의 날]")
	var run: RunState = _at_19()
	_check(Act2Plan.date(run) == 19 and Act2Plan.step(run) == "oath", "19일: %s" % run.quests.main_line())
	_check(Act2Plan.question_due(run) == "four" and Act2Plan.four_due(run).size() == 2, "아침마다 한 사람의 이름을 부름 (둘 가운데)")
	_check(Act2Plan.raise_four(run, String(_mate(run, "h_grey").id)).contains("냄새는 같아"), "그레이의 대답")
	Act2Plan.asked(run)
	_check(Act2Plan.question_due(run) == "" and int(_mate(run, "h_rowan").star) == 3, "하루에 하나")
	_check(int(run.field_flags.get(Flags.ACT2_LEFT, 0)) > 0, "떠난 사람 수를 적어 둠 (%d)" % int(run.field_flags.get(Flags.ACT2_LEFT, 0)))
	_rest(run)
	print("[20일: 북쪽 · 첫 행렬]")
	_check(Act2Plan.date(run) == 20 and Act2Plan.step(run) == "tonight" and run.deploy_site == "n_t7", "북쪽이 열림: %s" % run.quests.main_line())
	_check(Act2Plan.question_due(run) == "four", "한 사람만 남아도 물음")
	Act2Plan.raise_four(run, String(_mate(run, "h_rowan").id))
	_check(int(_mate(run, "h_rowan").star) == 4, "다음 아침 로완의 이름을 부름")
	_check(_scenes(run).has("north_letter"), "노크스의 이름으로 편지")
	_check(Act2Plan.march_line(run, "west").contains("모자람 (0 / 4)"), "부인한 판의 첫 행렬은 둘 덜. 서쪽에 행렬: %s" % Act2Plan.march_line(run, "west"))
	var ids: Array = run.hunter_list.map(func(h: Dictionary) -> String: return String(h.id))
	Act2Plan.card_act(run, "west", "keep:" + String(ids[0]))
	ids[1] = String(_mate(run, "h_grey").id)
	_check(Act2Plan.power(run, "west") == 3 and Act2Plan.guard_state(run, "west", 20) == "short", "★2 하나로는 모자람")
	Act2Plan.card_act(run, "west", "keep:" + String(ids[1]))
	_check(Act2Plan.guard_state(run, "west", 20) == "held" and Act2Plan.keepers(run).size() == 2, "★4 그레이까지 세워야 막음")
	var copy: RunState = RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(Act2Plan.date(copy) == 20 and Act2Plan.keepers(copy).size() == 2, "저장하고 불러와도 그대로")
	var night: NightMapLogic = _night(run)
	_check(night.home_site == "n_t7", "드워프 교역 마을에서 나감")
	if not _walk(night, "n", 14):
		return
	var logic: DarkBattleLogic = run.dark_battle(run.night_encounter(night.fight.battle), 5)
	_check(logic.gimmick is GimmickKeepLamp, "북쪽 등 지키기 (%s)" % night.clock_text())
	_win(night)
	_check(run.has_named("h_hargan") and Act2Plan.lamp_of(night.flags, "north") == "stolen", "등을 지키고 그림발트를 만남")
	_sunrise(run, night)
	_check(not run.field_flags.has(Flags.ACT2_TAKEN + "west"), "지킴이들이 서쪽을 막음")
	for id: String in ids.slice(0, 2):
		Act2Plan.card_act(run, "west", "call:" + id)
	_check(Act2Plan.keepers(run).is_empty(), "둘 다 불러들임")
	print("[21일: 브론]")
	_check(Act2Plan.date(run) == 21 and Act2Plan.step(run) == "lord" and _scenes(run).has("north_stolen"), "결판의 날: %s" % run.quests.main_line())
	_check(Act2Plan.card_act(run, "north", "demand") != "", "화약값을 대신 갚음")
	var hargan: String = String(_mate(run, "h_hargan").id)
	if not run.party_pick.has(hargan):  # 지킴이를 불러들이면 빈 칸은 목록 위부터 차서, 새 동료는 골라서 데려감
		run.party_toggle(run.party_pick[-1])
		run.party_toggle(hargan)
	night = _night(run)
	_check(night.home_site == "n_t14" and night.site == "n_t20" and night.pin_at("n_t17").is_empty(), "등을 지킨 값: 경비 없이 진지 앞부터")
	if not _walk(night, "n", 23):
		return
	logic = run.dark_battle(run.night_encounter(night.fight.battle), 5)
	_check(logic.gimmick is GimmickFurnace and logic.stage_units.any(func(u: DarkUnit) -> bool: return u.talent == "shade"), "용광로 문 · 그림발트의 방패 그늘")
	_win(night)
	night.site_work.act("land:ally")
	_sunrise(run, night)
	print("[22일: 불씨의 날]")
	_check(Act2Plan.date(run) == 22 and Act2Plan.step(run) == "march" and Act2Plan.outcome_of(run.field_flags, "north") == "ally", "행렬의 날: %s" % run.quests.main_line())
	_check(_scenes(run).has("ember"), "불씨의 날")
	_check(Act2Plan.branch_due(run) == "north", "그림발트의 갈래")
	Act2Plan.pick_branch(run, "north", "b")
	_check(Act2Plan.sorry_due(run) and Act2Plan.fort_light(run.field_flags) == 1, "사과는 언제든 · 요새의 빛 1")
	for id: String in ids.slice(0, 2) + [String(_mate(run, "h_rowan").id)]:
		if int(run.hunter(id).star) == 4:
			Act2Plan.card_act(run, "south", "keep:" + id)
	Act2Plan.card_act(run, "west", "go:west")
	_check(Act2Plan.guard_state(run, "south", 22) == "held" and run.deploy_site == "w_t14" and Act2Plan.step(run) == "go", "남쪽은 ★4 둘 · 서쪽은 내가: %s" % run.quests.main_line())
	night = _night(run)
	_check(night.home_site == "w_t14", "숯쟁이 마을에서 시작")
	night.arrive_pin()
	_check(night.is_waiting_battle() and Array(night.fight.battle.hands).has("keep"), "행렬이 걸어 들어옴 %s" % [night.pin_here().get("title", "")])
	_win(night)
	_check(night.returned, "그 밤은 거기서 끝")
	_sunrise(run, night)
	_check(not run.field_flags.has(Flags.ACT2_TAKEN + "west") and not run.field_flags.has(Flags.ACT2_TAKEN + "south") and not run.field_flags.has(Flags.ACT2_GO), "두 땅을 다 지킴")
	print("[23일: 한 식탁]")
	_check(Act2Plan.date(run) == 23 and Act2Plan.step(run) == "table", "23일: %s" % run.quests.main_line())
	var id_table: String = Act2Plan.scene_due(run)
	_check(id_table == "table" and JSON.stringify(Act2Plan.take_scene(run, "table").pages).contains("값은 나중에"), "이웃들과 한 식탁")
	_check(Act2Plan.sorry_due(run), "떠난 사람을 찾아갈 수 있음")
	var people: int = run.territory.book.people.size()
	Act2Plan.say_sorry(run, "lamp")
	_check(run.territory.book.people.size() > people and not Act2Plan.sorry_due(run), "떠난 사람이 돌아옴 (%d → %d명)" % [people, run.territory.book.people.size()])
	_check(Act2Plan.fort_light(run.field_flags) == 0 and run.quests.main_goal().contains("요새의 빛 0/3"), "행렬을 직접 돌려보내 요새의 빛 0")
	for h: Dictionary in run.hunter_list:
		if Act2Plan.STARS.five.has(String(h.named)):
			h["star"] = 4
	var due: Array[Dictionary] = Act2Plan.five_due(run)
	_check(due.size() >= 2, "★5로 올릴 사람 %d" % due.size())
	Act2Plan.raise_five(run, String(due[0].id))
	Act2Plan.raise_five(run, String(due[1].id))
	_check(Act2Plan.five_due(run).is_empty() and run.unit_view(String(due[0].id)).star == 5, "둘까지만")
	_rest(run)
	print("[24일: 백야 요새]")
	_check(Act2Plan.date(run) == 24 and Act2Plan.step(run) == "fort" and run.deploy_site == "e_t20" and _scenes(run).has("march"), "출정: %s" % run.quests.main_line())
	night = _night(run)
	if not _walk(night, "e", 23):
		return
	_check(night.is_waiting_battle() and String(night.fight.battle.hands_stage) == "fort_1", "성문 (%s)" % night.clock_text())
	_win(night)
	night.site_work.act("fight")
	_check(night.is_waiting_battle() and String(night.fight.battle.hands_stage) == "fort_2", "이어서 거울의 방")
	logic = run.dark_battle(run.night_encounter(night.fight.battle), 5)
	logic.start()
	_check(logic.gimmick is GimmickMirrors and (logic.gimmick as GimmickMirrors).left() == 2, "점령한 두 땅의 거울은 깨진 채 시작")
	_win(night)
	night.site_work.act("fight")
	logic = run.dark_battle(run.night_encounter(night.fight.battle), 5)
	_check(logic.gimmick is GimmickWhiteLamp, "이졸데와 백야등")
	_win(night)
	_check(night.returned and night.story_pending == Act2Plan.ENDING and night.flags.has(Flags.ACT2_DONE), "이긴 뒤 카시안")
	_sunrise(run, night)
	_check(Act2Plan.step(run) == "end" and _scenes(run) == (["after_fort"] as Array[String]), "다음 아침: %s" % run.quests.main_line())
	_rest(run)
	_check(Act2Plan.step(run) == "end" and run.act_over == "", "그 뒤로도 이어짐")


## 못 훔침 · 접음 · 빼앗김 · 떠난 사람 · 공개 · 사과 · 남작의 모든 조합: 빈 쪽이 없고 어긋나는 줄이 없음
func _test_lines() -> void:
	print("[대사 갈래]")
	var run: RunState = _at_19()
	var bad: PackedStringArray = []
	var began: int = Time.get_ticks_msec()
	var count: int = 0
	for west: String in ["occupy", "ally", "folded", "taken"]:
		for south: String in ["occupy", "ally", "folded", "taken"]:
			for north: String in ["occupy", "ally", "folded"]:
				for lamp: String in ["stolen", "missed"]:
					var state: Dictionary = {"west": west, "south": south, "north": north}
					_put_lands(run, state, lamp)
					for how: String in ["told", "denied", "mirror"]:
						for after: String in ["none", "left", "say", "lamp"]:
							for baron: String in ["", "drank", "jailed"]:
								_put_tale(run, how, after, baron)
								bad.append_array(_wrong_lines(run, state, lamp, how, after, baron))
								count += 1
	_check(bad.is_empty(), "조합 %d개 가운데 어긋난 곳 %d (%d초) %s" % [count, bad.size(), (Time.get_ticks_msec() - began) / 1000, " / ".join(bad.slice(0, 5))])
	# 한 사람만 떠났고 찾아간 판 · 훔친 적이 없는 판 · 훔치고 접은 땅 · 요새 사이의 말
	_put_tale(run, "told", "say", "")
	run.field_flags[Flags.ACT2_LEFT] = 1
	_check(JSON.stringify(Act2Plan.take_scene(run, "cassian").pages).contains("이제 빈자리가 없어") and not JSON.stringify(Act2Plan.take_scene(run, "sorry_say").pages).contains("옆집 문"), "한 사람이 돌아오면 빈자리가 없음")
	for lamp: String in ["stolen", "missed"]:
		_put_lands(run, {"west": "folded", "south": "ally", "north": "ally"}, lamp)
		_check(JSON.stringify(Act2Plan.take_scene(run, "north_stolen").pages).contains("천으로 쌌어") == (lamp == "stolen"), "천으로 싼 것은 훔친 판에만 (%s)" % lamp)
		_check(Act2Plan.folded_text(run.field_flags, "west").contains("돌려놓았습니다") == (lamp == "stolen"), "접은 땅의 훔친 등 (%s)" % lamp)
	for how: String in ["told", "denied", "mirror"]:
		for at in 2:
			_check(Act2Plan.fort_between({Flags.ACT2_REVEAL: how}, at).contains(String(Act2Plan.FORT.between_said[how][at])), "요새 사이 %s %d" % [how, at])
	# 모든 쪽에 사람마다 있는 표정만 · 아는 사람만 · 조건에 모르는 머리말이 없음
	for id: String in Act2Plan.SCENES:
		for page: Dictionary in Act2Plan.SCENES[id].pages:
			if not StoryArt.BACKS.has(String(page.bg)):
				bad.append("%s 배경 %s" % [id, page.bg])
			for row: Array in page.lines:
				var who: String = String(row[0])
				if who != "" and not StoryScene.PEOPLE.has(who):
					bad.append("%s 모르는 사람 %s" % [id, who])
				if row.size() > 2 and String(row[2]) != "" and not Portraits.paths().has(("" if who == "mirabel" else who + "_") + String(row[2])):
					bad.append("%s %s 표정 %s" % [id, who, row[2]])
	_check(bad.is_empty(), "배경 · 사람 · 표정이 다 있음 %s" % " / ".join(bad.slice(0, 5)))
	# 말하는 사람은 늘 화면에 섬
	_put_tale(run, "told", "none", "")
	var stands: String = ""
	var seen: bool = true
	for page: Dictionary in Act2Plan.take_scene(run, "table").pages:
		stands = String(page.left)
		for one: Dictionary in page.lines:
			stands = String(one.get("left", stands))
			seen = seen and String(one.who) in ["", stands, String(page.right)]
	_check(seen and stands == "sebas", "토빈이 말할 때 서고 세바스가 돌아옴")
	# 공포의 길: 등을 켠 사람이 빨리 돌아감 / 못 훔친 동맹의 글
	var kept: int = run.territory.rule_scale
	for scale: int in [kept, 0, -100]:
		run.territory.rule_scale = scale
		var path: String = RulePath.of(run.territory)
		_check(JSON.stringify(Act2Plan.take_scene(run, "empty").pages).contains("빠른 걸음") == (scale == -100) and (path == "fear") == (scale == -100), "빠른 걸음은 공포의 길에만 (%s)" % RulePath.word(path))
	run.territory.rule_scale = kept
	for realm: String in Act2Plan.ORDER:
		for lamp: String in ["stolen", "missed"]:
			_put_lands(run, {realm: "ally"}, lamp)
			_check((Act2Plan.choose(run.field_flags, realm, "ally") == String(Act2Plan.land(realm).after.ally_missed)) == (lamp == "missed"), "%s 동맹의 글 (%s)" % [realm, lamp])


## 새끼 셋 (요구를 안 들어준 점령) · 공개 날 묻는 사람의 그림 · 사과 장면 둘 · 누워 있는 에버른
func _test_people() -> void:
	print("[사람]")
	var run: RunState = _at_19()
	var f: Dictionary = run.field_flags
	_put_lands(run, {"west": "occupy", "south": "ally", "north": "ally"}, "stolen")
	for asked: bool in [true, false]:
		f.erase(Flags.ACT2_DEMAND + "west")
		if asked:
			f[Flags.ACT2_DEMAND + "west"] = true
		_check(JSON.stringify(Act2Plan.take_scene(run, "west_occupy").pages).contains("의자가 넷") != asked, "새끼 셋은 안 들어준 판에만 (%s)" % asked)
		f[Flags.ACT2_DAY19] = run.territory.day - 4
		_check(JSON.stringify(Act2Plan.take_scene(run, "table").pages).contains("새끼 셋이 먹는") != asked, "식탁에도 (%s)" % asked)
	var stands: Dictionary = {"lied": "hanna", "truth": "hanna", "dream": "jonas", "known": "jonas", "sent": "", "": ""}
	for home: bool in [true, false]:  # 한나 · 요나스가 마을에 있음 · 떠남
		for p: Dictionary in run.territory.book.people:
			if String(p.name) in ["한나", "요나스"]:
				p["name"] = "떠난 사람"
		if home:
			run.territory.book.people[0]["name"] = "한나"
			run.territory.book.people[1]["name"] = "요나스"
		for how: String in ["told", "denied", "mirror"]:
			for end: String in stands:
				f.erase(Flags.JONAS_END)
				if end != "":
					f[Flags.JONAS_END] = end
				var page: Dictionary = Act2Plan.take_scene(run, how).pages[1]
				var want: String = String(stands[end]) if home else ""
				_check(String(page.left) == want and JSON.stringify(page.lines).contains("이름을 모르는 영지민") == (want == ""), "%s · %s (%s): 왼쪽에 「%s」" % [how, end, home, page.left])
	# 첫 만남: 만난 날이 적힌 판에만, 그 땅의 다른 장면보다 먼저
	for id: String in Act2Plan.SCENES:
		f[Flags.ACT2_SCENE + id] = true
	f.erase(Flags.ACT2_SCENE + "meet_west")
	f.erase(Flags.ACT2_SCENE + "west_occupy")
	_check(Act2Plan.scene_due(run) == "west_occupy", "날이 없는 옛 저장에는 첫 만남이 안 나옴")
	f[Flags.ACT2_MET + "west"] = run.territory.day - 1
	_check(Act2Plan.scene_due(run) == "meet_west", "그레이를 구한 다음 날 아침")
	Act2Plan.take_scene(run, "meet_west")
	_check(Act2Plan.scene_due(run) == "west_occupy", "이긴 날이면 이어서 땅의 장면")
	for how: String in ["told", "denied", "mirror"]:
		for after: String in ["say", "lamp"]:
			_put_tale(run, how, after, "")
			for id: String in Act2Plan.SCENES:
				if not id.begins_with("sorry_"):
					f[Flags.ACT2_SCENE + id] = true
			f.erase(Flags.ACT2_SCENE + "sorry_" + after)
			_check(Act2Plan.scene_due(run) == "sorry_" + after, "고른 뒤 바로 사과 장면 (%s)" % after)
			_check(JSON.stringify(Act2Plan.take_scene(run, "sorry_" + after).pages).contains("시녀") == (how == "denied"), "사과 %s · %s" % [after, how])
	var bed: Dictionary = Act2Plan.take_scene(run, "south_stolen").pages[1]
	_check(String(bed.left) == "evern/evern_bed" and (bed.lines as Array).all(func(one: Dictionary) -> bool: return String(one.who) != "evern" or String(one.get("left", bed.left)) == "evern/evern_bed"), "에버른은 말할 때도 누워 있음")


## 한나가 남았는지 · 안 들어준 부탁 셋 · 출정을 본 뒤의 사과
func _test_after() -> void:
	print("[무거운 말의 뒤]")
	var run: RunState = _at_19()
	var f: Dictionary = run.field_flags
	_put_lands(run, {"west": "occupy", "south": "occupy", "north": "occupy"}, "stolen")
	f[Flags.ACT2_DAY19] = run.territory.day - 4
	f[Flags.JONAS_END] = "lied"
	var hanna: Dictionary = {}
	for p: Dictionary in run.territory.book.people:
		if String(p.name) == "한나":
			hanna = p
	if hanna.is_empty():  # 시험판의 시작이 요나스를 살린 판이면 한 사람의 이름을 빌림
		hanna = run.territory.book.people[0]
	for home: bool in [true, false]:
		hanna["name"] = "한나" if home else "떠난 사람"
		_check(JSON.stringify(Act2Plan.take_scene(run, "empty").pages).contains("한 그릇만 뜬다") == home, "빈자리의 한나 (%s)" % home)
		_check(JSON.stringify(Act2Plan.take_scene(run, "after_fort").pages).contains("문을 잡고") == home, "끝 아침의 한나 (%s)" % home)
	f[Flags.JONAS_END] = "dream"
	_check(not JSON.stringify(Act2Plan.take_scene(run, "after_fort").pages).contains("한나"), "다른 판에는 안 나옴")
	for row: Array in [["west", "새끼 셋이 먹는"], ["south", "담을 함이 없어서요"], ["north", "갱도에서 올라온"]]:
		for asked: bool in [true, false]:
			f.erase(Flags.ACT2_DEMAND + String(row[0]))
			if asked:
				f[Flags.ACT2_DEMAND + String(row[0])] = true
			_check(JSON.stringify(Act2Plan.take_scene(run, "table").pages).contains(String(row[1])) != asked, "%s의 안 들어준 부탁 (%s)" % [row[0], asked])
	_put_tale(run, "told", "left", "")
	var before: String = JSON.stringify(Act2Plan.take_scene(run, "march").pages)
	f[Flags.ACT2_SORRY] = "say"
	_check(before.contains("굴뚝 연기가") and not JSON.stringify(Act2Plan.take_scene(run, "after_fort").pages).contains("했죠"), "출정을 본 뒤 사과해도 안 한 말을 되짚지 않음")


func _put_lands(run: RunState, state: Dictionary, lamp: String) -> void:
	var f: Dictionary = run.field_flags
	for realm: String in state:
		f[Flags.ACT2_ROAD + realm] = Act2Plan.DARK
		f[Flags.ACT2_LAMP + realm] = lamp
		f.erase(Flags.ACT2_OUT + realm)
		f.erase(Flags.ACT2_TAKEN + realm)
		f[Flags.ACT2_DUEL + realm] = Act2Plan.FOLDED if state[realm] == "folded" else Act2Plan.WON
		if state[realm] != "folded":
			f[Flags.ACT2_OUT + realm] = "occupy" if state[realm] == "taken" else state[realm]
		if state[realm] == "taken":
			f[Flags.ACT2_TAKEN + realm] = true


func _put_tale(run: RunState, how: String, after: String, baron: String) -> void:
	var f: Dictionary = run.field_flags
	f[Flags.ACT2_REVEAL] = how
	f[Flags.ACT2_LEFT] = 1 if after == "none" else 4
	f.erase(Flags.ACT2_SORRY)
	if after in ["say", "lamp"]:
		f[Flags.ACT2_SORRY] = after
	for one: String in ["drank", "jailed"]:
		f.erase(Flags.ACT1_BARON + one)
	if baron != "":
		f[Flags.ACT1_BARON + baron] = true


func _wrong_lines(run: RunState, state: Dictionary, lamp: String, how: String, after: String, baron: String) -> PackedStringArray:
	var out: PackedStringArray = []
	var tag: String = "%s %s %s %s %s" % [state.values(), lamp, how, after, baron]
	var on: Dictionary = {"house": 19, "empty": 19, "oath4": 19, "north_letter": 20, "ember": 22, "table": 23, "march": 24, "cassian": 24, "after_fort": 24}
	on[how] = 19
	for realm: String in state:
		on["%s_%s" % [realm, lamp]] = 21
		if state[realm] in ["occupy", "ally"]:
			on["%s_%s" % [realm, state[realm]]] = 22
	var said: Dictionary = {}
	run.field_flags.erase(Flags.ACT2_SLIP)
	for id: String in on:
		if not _rules.has(id):
			_rules[id] = JSON.stringify(Act2Plan.SCENES[id].pages)
		# 그 장면의 조건이 보는 것이 같으면 한 번만 만듦 (모든 조합을 보되 빠르게)
		var key: String = "%s|%s|%s|%s|%s|%s" % [id, state.values(), lamp, how if String(_rules[id]).contains(Flags.ACT2_REVEAL) else "", after if String(_rules[id]).contains(Flags.ACT2_SORRY) or String(_rules[id]).contains("left:") else "", baron if String(_rules[id]).contains(Flags.ACT1_BARON) else ""]
		if _said.has(key):
			said[id] = _said[key]
			continue
		run.field_flags[Flags.ACT2_DAY19] = run.territory.day - (int(on[id]) - 19)
		var made: StoryScript = Act2Plan.take_scene(run, id)
		if made.pages.size() != (Act2Plan.SCENES[id].pages as Array).size():
			out.append("%s 빈 쪽 [%s]" % [id, tag])
		var texts: PackedStringArray = []
		for page: Dictionary in made.pages:
			for one: Dictionary in page.lines:
				texts.append(String(one.text))
		said[id] = "\n".join(texts)
		_said[key] = said[id]
	# [장면, 글, 나와야 하나]
	var west: bool = state.west in ["occupy", "ally"]
	var south: bool = state.south in ["occupy", "ally"]
	var north: bool = state.north in ["occupy", "ally"]
	var light: int = Act2Plan.fort_light(run.field_flags)
	var tobin: bool = Act2Plan._fits(run, "home:토빈")
	var rows: Array = [
		["empty", "안 쓴 그릇", after != "none"], ["empty", "남는 그릇이 거의 없다", after == "none"],
		["empty", "몇은 남았을까", after != "none" and how == "denied"], ["empty", "한참 서 있었다", after != "none" and how == "told"], ["empty", "틈은 있었어", after != "none" and how == "mirror"],
		["empty", "제 목이 아니에요", how == "denied"], ["empty", "반은 빚", how == "mirror"], ["empty", "정원이면", how == "told"],
		["north_letter", "이런 쓸모가", state.west == "ally"], ["north_letter", "몸은 하나", state.west == "occupy"],
		["cassian", "거의 다 남았어", after == "none"], ["cassian", "몇은 돌아왔어", after == "say"], ["cassian", "거의 다 돌아왔어", after == "lamp"], ["cassian", "조금 넓어졌어", after == "left"],
		["cassian", "서쪽과 남쪽의 불", state.west == "taken" and state.south == "taken"], ["cassian", "던 서쪽의 불", state.west == "taken" and state.south != "taken"],
		["cassian", "던 남쪽의 불", state.west != "taken" and state.south == "taken"], ["cassian", "기름 냄새만", state.west != "taken" and state.south != "taken" and lamp != "missed"],
		["cassian", "거의 다 기름", state.west != "taken" and state.south != "taken" and lamp == "missed"], ["cassian", "그 뒤를 따라간다", "taken" in [state.west, state.south] and lamp == "missed"],
		["cassian", "내가. 일곱 살", true], ["cassian", "얼굴 보여", how == "told"], ["cassian", "이건 거짓말", how == "denied"], ["cassian", "네 거울에는", how == "mirror"],
		["ember", "「시녀에게」", how == "denied"], ["ember", "거울에 없던", how == "mirror"], ["ember", "「노크스에게」", how == "told"],
		["north_letter", "가짜 이름 할증", how == "told"], ["north_letter", "시녀라고 들었", how == "denied"], ["north_letter", "거울이 먼저", how == "mirror"],
		["north_letter", "빈 등틀만 보고", state.west == "folded"],
		["after_fort", "한 번 깜박인다", state.values().has("ally")], ["after_fort", "붉은 갓을 쓴", (west or south or north) and not state.values().has("ally")], ["after_fort", "문틈으로 불빛", not (west or south or north)],
		["after_fort", "아무도 안 잔", after == "none"], ["after_fort", "어서 오세요", after == "say"], ["after_fort", "두고 온 등", after == "lamp"], ["after_fort", "마당이 쓸려", after == "left"],
		["oath4", "밝은 데서 불러도", how == "told"], ["oath4", "시녀라고 했지", how == "denied"], ["oath4", "거울이 먼저", how == "mirror"],
		["table", "이번엔 포도주", how == "told" and tobin], ["table", "포도주 값을", how == "told" and not tobin],
		["table", "시녀님도", how == "denied" and tobin], ["table", "시녀님 자리", how == "denied" and not tobin],
		["table", "거울은 치워", how == "mirror" and tobin], ["table", "거울을 다 떼어", how == "mirror" and not tobin],
		["ember", "내가 돌아올 때까지", state.values().has("ally")], ["ember", "누구에게 한 약속", (west or south or north) and not state.values().has("ally")],
		["after_fort", "빌린 글자", how == "told"], ["after_fort", "시녀 겸직", how == "denied"], ["after_fort", "거울 떼어 낸", how == "mirror"],
		["march", "미안하다는 말은", after == "say"], ["march", "작은 등이", after == "lamp"], ["march", "굴뚝 연기가", after in ["left", "none"]],
		["table", "먹을 만하다", baron == "jailed"], ["table", "겁 맛만", baron == "drank"], ["table", "찾아 두었습니다", baron == ""],
		["house", "지하실까지", baron == "jailed"], ["house", "떠나신 것은", baron == "drank"], ["house", "반은 사실", baron == ""],
		["north_letter", "서쪽에도", west], ["north_letter", "훔치는 쪽이 아니네", not west],
		["ember", "서쪽과 남쪽에", west and south], ["ember", "오늘 밤 서쪽에", west and not south],
		["ember", "오늘 밤 남쪽에", south and not west], ["ember", "들를 데가 없", not west and not south],
		["ember", "덜어 온 불씨", west or south or north], ["ember", "혼자 탄다", not (west or south or north)], ["ember", "서쪽 불씨는 못", state.west == "taken"],
		["table", "의자만 늘었다", west or south or north], ["table", "아무도 안 앉았다", not (west or south or north)],
		["table", "여느 하늘과 같다", light == 0], ["table", "한 겹 더 희다", light in [1, 2]], ["table", "그림자가 둘", light == 3],
		["table", "쫓겨난 뒤로 처음", state.west == "ally"], ["table", "숲 냄새가 안 나", state.west == "taken"],
		["table", "빈 접시에도 기도", state.south == "ally"], ["table", "남쪽 종이 안 들려요", state.south == "taken"], ["table", "값은 나중에", state.north == "ally"],
		["cassian", "빈자리가 없어", false], ["cassian", "엄마가 막아선 거", true], ["after_fort", "마늘 아님", true],
		["table", "먼 데서 한 번", state.west == "folded"], ["table", "조문 편지만", state.south == "folded"], ["table", "의자값은 빠져", state.north == "folded"],
	]
	if state.west == "ally":
		rows.append_array([["west_ally", "7년 안 걸렸어", lamp == "stolen"], ["west_ally", "못 훔쳤어", lamp == "missed"]])
	for row: Array in rows:
		if String(said[row[0]]).contains(String(row[1])) != bool(row[2]):
			out.append("%s 「%s」 [%s]" % [row[0], row[1], tag])
	return out


func _test_taken() -> void:
	print("[빼앗긴 땅 · 진 요새]")
	var run: RunState = _at_19()
	_rest(run)
	_rest(run)
	_check(Act2Plan.card_state(run, "west") == "taken", "못 막으면 은빛 구름")
	_check(Act2Plan.duel_of(run.field_flags, "north") == "open" and Act2Plan.lamp_of(run.field_flags, "north") == "missed", "북쪽 등도 못 지킴")
	var stone: Dictionary = {"wood": run.territory.amount_of("wood"), "herb": run.territory.amount_of("herb")}
	Act2Plan.card_act(run, "west", "go:west")
	var night: NightMapLogic = _night(run)
	night.arrive_pin()
	_check(night.is_waiting_battle() and not Array(night.fight.battle.get("hands", [])).has("keep"), "되찾기 (%s)" % night.pin_here().get("title", ""))
	_win(night)
	_sunrise(run, night)
	_check(Act2Plan.card_state(run, "west") == "occupy", "되찾음 %s" % stone)
	run = _at_19()
	_rest(run)
	Act2Plan.card_act(run, "north", "fold")
	_rest(run)
	run.field_flags[Flags.ACT2_DUEL + "north"] = Act2Plan.FOLDED
	for i in 3:
		_rest(run)
	_check(Act2Plan.step(run) == "fort", "북쪽을 접어도 24일에 요새")
	_check(Act2Plan.mirror_lands(run.field_flags).ends_with("none"), "도움 없는 땅: %s" % Act2Plan.mirror_lands(run.field_flags))
	night = _night(run)
	_walk(night, "e", 23)
	night.fight.resolve_battle(BattleOutcome.Result.DEFEAT)
	_check(night.returned and not night.routed, "져도 벌 없이 돌아옴")
	_sunrise(run, night)
	_check(Act2Plan.step(run) == "fort" and run.act_over == "", "다음 밤 다시")
	# 적을 다 쓰러뜨렸지만 등은 빼앗김
	run = _at_19()
	_rest(run)
	night = _night(run)
	_walk(night, "n", 14)
	night.pin_here()["lamp_lost"] = true
	_win(night)
	_sunrise(run, night)
	_check(Act2Plan.lamp_of(run.field_flags, "north") == "missed", "이겨도 등을 빼앗기면 못 지킨 것")
	night = _night(run)
	_check(String(night.pin_at("n_t17").battles[0]).ends_with("hunter_knight|hunter_knight"), "다음 날 경비에 기사 둘이 더")


func _test_slip() -> void:
	print("[밀리는 날]")
	var run: RunState = _at_19()
	_rest(run)
	_rest(run)
	_check(Act2Plan.date(run) == 21, "21일")
	_rest(run)
	_check(Act2Plan.date(run) == 21, "북쪽 결판을 놓치면 하루 밀림")
	_rest(run)
	_rest(run)
	_check(Act2Plan.duel_of(run.field_flags, "north") == "folded" and Act2Plan.date(run) == 22, "세 번 놓치면 접고 22일")


func _logic(run: RunState, night: NightMapLogic, seed: int = 5) -> DarkBattleLogic:
	return run.dark_battle(run.night_encounter(night.fight.battle), seed)


## 그 판의 전투. kind = keep · raid · guard · bron · fort0 · fort1 · fort2
func _battle(kind: String, seed: int = 5) -> DarkBattleLogic:
	var run: RunState = _at_19(Act2Plan.ALLY if kind == "fort1" else Act2Plan.OCCUPY)
	run.rng.seed = seed
	_rest(run)
	var at: String = "n_t14"
	if kind != "keep":
		run.field_flags.erase(Flags.ACT2_TAKEN + "west")
		run.field_flags.erase(Flags.ACT2_LAMP + "north")
	if kind in ["guard", "bron"]:
		Act2Plan.stole(run.field_flags, "north")
		run.field_flags[Flags.ACT2_MET + "north"] = true
		run.field_flags[Flags.GATE + "north"] = true
		Act2Plan.meet(run, "north")
		run.field_flags[Flags.ACT2_DUEL + "north"] = Act2Plan.OPEN if kind == "guard" else Act2Plan.GUARD
		at = "n_t17" if kind == "guard" else "n_t23"
	elif kind in ["raid", "retake"]:
		run.field_flags[Flags.ACT2_GO] = "west"
		if kind == "retake":
			run.field_flags[Flags.ACT2_TAKEN + "west"] = true
		at = "w_t14"
	elif kind.begins_with("fort"):
		Act2Plan.stole(run.field_flags, "north")
		run.field_flags[Flags.ACT2_MET + "north"] = true
		Act2Plan.meet(run, "north")
		Act2Plan.choose(run.field_flags, "north", Act2Plan.ALLY)
		run.field_flags[Flags.ACT2_DAY19] = run.territory.day - 5
		for h: Dictionary in run.hunter_list:
			h["star"] = 4
		run.refresh_hunter_units()
		at = "e_t23"
	var night: NightMapLogic = _night(run)
	night.site = at
	if kind.begins_with("fort"):
		night.pins[at].index = int(kind.right(1))
	night.site_work.act("fight")
	return _logic(run, night, seed)


func _still(logic: DarkBattleLogic) -> void:
	for unit: DarkUnit in logic.stage_units:
		unit.frozen = 600.0
		unit.pos = Vector2(100, 440) if unit.is_ally() else Vector2(860, 60)


func _foes(logic: DarkBattleLogic) -> Array[DarkUnit]:
	return logic.stage_units.filter(func(u: DarkUnit) -> bool: return not u.is_ally() and u.on_stage())


func _test_keep() -> void:
	print("[등 지키기]")
	var logic: DarkBattleLogic = _battle("keep")
	logic.start()
	_still(logic)
	var keep: GimmickKeepLamp = logic.gimmick
	var thief: DarkUnit = keep.taker
	_check(thief != null and keep.radius() > 100.0, "한 명이 이미 떼는 중")
	thief.frozen = 0.0
	thief.pos = keep.home
	logic.run_for(4.0)
	_check(keep.radius() < 50.0, "떼는 동안 빛이 줄어듦 (%d)" % roundi(keep.radius()))
	thief.pos = keep.home + Vector2(25.0, 0.0)
	logic.run_for(0.2)
	_check(not logic.unit_lit(thief), "마지막 2초에는 떼는 적도 어둠 속")
	logic.run_for(1.6)
	_check(keep.state == GimmickKeepLamp.State.CARRIED, "떼어 들고 감")
	logic.freeze(thief, 30.0)
	logic.run_for(0.2)
	_check(keep.state == GimmickKeepLamp.State.DOWN, "굳히면 떨어뜨림")
	_still(logic)
	logic.run_for(3.3)
	_check(keep.state == GimmickKeepLamp.State.HOME and keep.pos == keep.home, "3초 떼어 놓으면 제자리")
	for unit in _foes(logic):
		unit.hp = 0
		logic.knock_out(unit)
	logic.run_for(0.3)
	_check(keep.wave == 2 and _foes(logic).size() >= 2 and not logic.is_over(), "둘째 웨이브 %d명" % _foes(logic).size())
	_still(logic)
	thief = keep.taker if keep.taker != null else _foes(logic)[0]
	logic.run_for(0.1)
	thief = _foes(logic)[0]
	for unit in _foes(logic):
		unit.frozen = 600.0
	thief.frozen = 0.0
	thief.pos = keep.home
	logic.run_for(20.0)
	_check(keep.lost and not logic.is_over(), "끝까지 들고 나가면 빼앗기고 전투는 이어짐")
	for unit in _foes(logic):
		unit.hp = 0
		logic.knock_out(unit)
	logic.run_for(0.3)
	_check(logic.get_result() == BattleOutcome.Result.VICTORY and keep.win_title() == "등을 빼앗겼다", "다 쓰러뜨리면 끝")


func _test_furnace() -> void:
	print("[용광로 문]")
	var logic: DarkBattleLogic = _battle("bron")
	logic.start()
	_still(logic)
	var door: GimmickFurnace = logic.gimmick
	var mob: DarkUnit = _foes(logic).filter(func(u: DarkUnit) -> bool: return u != door.boss)[0]
	_check(not logic.unit_lit(mob), "문이 닫혀 있으면 어두움")
	var wait: float = door.next_open
	door.snatched(mob, false)
	_check(door.next_open > wait, "부하를 낚아채면 늦춰짐")
	door.snatched(mob, false)
	wait = door.next_open
	door.snatched(mob, false)
	_check(door.next_open == wait, "한 문에 두 번까지만")
	door.next_open = 0.1
	logic.run_for(0.3)
	_check(door.open_left > 0.0 and logic.unit_lit(mob), "열리면 온통 환함")
	mob.pos = door.DOOR
	logic.throw_landed.emit(mob, 0)
	_check(door.open_left <= 0.0 and not logic.unit_lit(mob), "던져 부딪히면 닫힘")
	door.is_half = true
	door.half()
	door.boss.pos = Vector2(500, 250)
	for unit: DarkUnit in logic.stage_units:
		if unit.is_ally():
			unit.pos = Vector2(200, 250)
	_check(logic.is_lit(Vector2(400, 250)) and not logic.is_lit(Vector2(590, 250)), "문짝을 들면 앞만 환하고 등 뒤는 어두움")
	_check(logic.unit_lit(door.boss) and door.hits_back(door.boss), "문을 든 브론도 그 빛 안 · 되받아침")
	logic.bumped.emit(door.boss, Vector2.RIGHT, 1)
	_check(door.down_left > 0.0 and not logic.unit_lit(door.boss) and door.soften(door.boss, 100, {}) == 140, "적을 던져 맞히면 문을 놓쳐 어두워짐")
	logic.run_for(6.2)
	_check(door.down_left <= 0.0 and logic.unit_lit(door.boss), "6초 뒤 다시 듦")
	for i in 2:
		door.snatched(door.boss, false)
	_check(door.down_left > 0.0, "두 번 낚아채도 놓침")


func _test_mirrors() -> void:
	print("[거울의 방]")
	var logic: DarkBattleLogic = _battle("fort1")
	logic.start()
	_still(logic)
	var room: GimmickMirrors = logic.gimmick
	_check(room.left() == 4, "동맹이면 넷 다 선 채 시작")
	_check(logic.snatch_block_reason(room.mirrors[3]) != "" and logic.snatch_block_reason(room.mirrors[0]) == "", "큰 거울은 작은 거울 하나를 깬 뒤에만")
	var spot: Vector2 = room.mirrors[3].pos
	logic.run_for(16.0)
	_check(room.left() == 3 and not room.mirrors[0].on_stage(), "15초에 아스트라가 하나 깸")
	_check(room.mirrors[3].pos.distance_to(spot) < 800.0 and logic.unit_lit(room.mirrors[3]), "큰 거울은 늘 환함")
	room._chase = logic.lord_place()
	room._shown = 2.8
	var lord_hp: int = logic.get_lord().hp
	logic.run_for(0.4)
	_check(logic.get_lord().hp < lord_hp, "큰 거울의 빛에 3초 비치면 뎀 (−%d)" % (lord_hp - logic.get_lord().hp))
	room._chase = Vector2(880, 480)
	room._shown = 2.8
	lord_hp = logic.get_lord().hp
	logic.run_for(0.4)
	_check(logic.get_lord().hp == lord_hp and room._shown == 0.0, "벗어나면 처음부터 셈")
	logic.damage(room.mirrors[3], 200, null, {})
	_check(room.mirrors[3].hp == 300, "동료의 칼에는 안 깨짐")
	for i in 3:
		logic.damage(room.mirrors[3], 50, null, {"snatch": true})
	_check(not room.mirrors[3].on_stage() and room.left() == 2, "낚아채기 세 번에 깨짐")
	var glass: DarkUnit = room.mirrors[1]
	var stood: Vector2 = glass.pos
	var guard: DarkUnit = _foes(logic).filter(func(u: DarkUnit) -> bool: return not u.scenery)[0]
	guard.pos = glass.pos + Vector2(-20, 0)
	_check(not logic.can_fly(glass) and not logic.attackers_for(guard).has(glass), "거울은 못 던지고, 영주를 치지도 않음")
	var breaks: Array = [0]
	logic.knocked_out.connect(func(_u: BattleUnit, _last: bool) -> void: breaks[0] += 1)
	glass.hp = 200
	guard.pos = glass.pos + Vector2(-150, 0)
	logic._throw(guard, Vector2(150, 0))
	logic.run_for(0.5)
	_check(not glass.on_stage() and glass.pos == stood and int(breaks[0]) == 1, "던진 적에 맞으면 한 번만 깨짐 (%d)" % int(breaks[0]))
	for unit in _foes(logic):
		if not unit.scenery:
			unit.hp = 0
			logic.knock_out(unit)
	logic.run_for(0.3)
	_check(room.left() == 1 and room.mirrors[2].hp <= 100 and not logic.is_over(), "지키는 적이 없으면 남은 거울에 금이 감 (저절로 깨지지는 않음)")
	logic.snatch_cd = 0.0
	_check(logic.snatch(room.mirrors[2]) and logic.is_over(), "한 손으로 마저 깨면 끝남")
	logic = _battle("fort1")
	logic.start()
	_still(logic)
	room = logic.gimmick
	for unit in _foes(logic):
		if not unit.scenery:
			unit.hp = 0
			logic.knock_out(unit)
	logic.run_for(0.3)
	_check(room.left() == 4 and room.mirrors[3].hp == 100 and not logic.is_over(), "거울 넷 모두 금이 간 채 한 손씩 기다림")


func _test_gate() -> void:
	print("[성문의 경보 · 행렬]")
	var logic: DarkBattleLogic = _battle("fort0")
	logic.start()
	_still(logic)
	var gate: GimmickGate = logic.gimmick
	var count: int = _foes(logic).size()
	gate.left = 0.2
	logic.run_for(0.5)
	_check(gate.rung and _foes(logic).size() == count + 2, "경보가 울리면 둘이 더 들어옴 (한 번)")
	logic = _battle("raid")
	logic.start()
	var keep: GimmickKeepLamp = logic.gimmick
	var sung: float = keep._pull_speed()
	for unit in _foes(logic):
		if unit.role == DarkTypes.Role.PRIEST:
			unit.hp = 0
			logic.knock_out(unit)
	_check(sung > 1.0 and keep._pull_speed() < 1.0, "행렬: 사제가 노래하는 동안 떼는 손이 빠름")


func _test_white() -> void:
	print("[백야등]")
	var logic: DarkBattleLogic = _battle("fort2")
	logic.start()
	_still(logic)
	var lamp: GimmickWhiteLamp = logic.gimmick
	var wide: int = lamp.steps
	var names: Array = logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.is_ally() and u != logic.get_lord())
	for unit: DarkUnit in names:
		unit.frozen = 0.0
	_check(logic.call_ally(names[0]) == "" and lamp.steps == wide - 1, "이름을 부르면 한 칸 어두워짐")
	_check(lamp.call_wait() > 0.0, "다음 이름까지 %.0f초" % lamp.call_wait())
	lamp.steps = 1
	_check(lamp.soften(lamp.boss, 100, {}) == 160, "어두우면 피해가 큼")
	lamp.window = 0.0
	logic.run_for(0.3)
	_check(lamp.steps == 1, "틈이 열리지 않으면 저절로는 안 밝아짐")
	lamp.steps = 2
	lamp._gap = 0.0
	_check(logic.call_ally(names[0]) != "" and lamp.steps == 2, "같은 동료를 잇달아 못 부름")
	_check(logic.call_ally(names[1]) == "" and lamp.steps == 1 and lamp.window > 0.0, "다른 동료를 부르면 이졸데의 틈")
	logic.run_for(7.2)
	_check(lamp.steps == 3 and not lamp.was_called(names[0]) and lamp.hits_back(lamp.boss), "7초 뒤 다시 치켜들고 이름도 처음부터")
	logic.bumped.emit(lamp.boss, Vector2.RIGHT, 1)
	_check(lamp.steps == 2, "적을 던져 맞혀도 한 칸")
	lamp.boss.hp = roundi(lamp.boss.data.max_hp * 0.6)
	logic.run_for(1.2)
	names[0].call_rest = 0.0
	_check(lamp.stage == 2 and logic.call_ally(names[0]) == "" and lamp.steps == 3 and logic.link_of(names[0]) > 0.0, "둘째 단계: 이름은 이어 쓰기만, 등은 안 어두워짐")
	logic.add_dark_zone(lamp.boss.pos)
	_check(logic.unit_lit(lamp.boss), "안개로는 백야등을 못 가림")
	lamp.snatched(lamp.boss, false)
	_check(lamp.steps == 1 and lamp.window > 0.0, "등을 든 이졸데를 낚아채면 두 칸")
	lamp.boss.hp = roundi(lamp.boss.data.max_hp * 0.3)
	logic.run_for(0.5)
	_check(lamp.stage == 2 and lamp.window > 0.0, "열린 틈은 단계가 바뀔 때도 끝까지 감")
	lamp.window = 0.0
	logic.run_for(0.2)
	lamp.snatched(_foes(logic).filter(func(u: DarkUnit) -> bool: return u != lamp.boss)[0], false)
	_check(lamp.stage == 3 and lamp.steps == 2, "셋째 단계: 부하를 낚아채면 한 칸")
	lamp.window = 0.0
	lamp.steps = 3
	logic.stills = true
	_check(logic.use_still() == "" and lamp.steps == 2 and logic.vow_blind == 0.0 and logic.still_left > 7.0 and logic.use_still() != "", "먼 땅의 등 끄기는 백야등을 한 칸만 · 손은 8초 세짐 · 한 전투에 한 번")


func _test_stars() -> void:
	print("[이어 쓰기 · 약속]")
	var run: RunState = _at_19()
	Act2Plan.raise_four(run, String(_mate(run, "h_grey").id))
	_check(int(_mate(run, "h_grey").star) == 4, "★4")
	var logic: DarkBattleLogic = _battle("fort0")
	logic.start()
	_still(logic)
	var mate: DarkUnit = logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.is_ally() and u != logic.get_lord())[0]
	mate.frozen = 0.0
	_check(logic.call_ally(mate) == "" and logic.link_unit == mate and logic.link_left > 7.0, "%s: 이름을 부르면 8초 이어짐 (%s)" % [mate.get_display_name(), mate.talent])
	mate.talent = "trap"
	var traps: int = logic.traps.size()
	logic._follow_skill(_foes(logic)[0], Vector2(-1, -1))
	_check(logic.traps.size() > traps and logic.link_left <= 0.0, "다음 스킬에 닿은 적 발밑에 덫")
	for id: String in DarkTypes.TALENT_NAMES:  # 공개 뒤 (아무도 안 달아나는 판)에도 여덟 재주의 이름이 모두 이어 쓰기를 엶
		mate.talent = id
		mate.call_rest = 0.0
		logic.link_left = 0.0
		_check(logic.call_ally(mate) == "" and logic.link_of(mate) > 0.0, "%s: 부르면 이어짐" % id)
	mate.talent = "grab"
	_check(logic._grab_runner(mate) == null and logic._grab_pick(mate) != null, "붙잡기: 달아나는 적이 없으면 횃불 든 적 · 가까운 부하")
	var other: DarkUnit = logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.is_ally() and u != mate)[0]
	other.data.star = 4
	other.talent = "drum"
	other.frozen = 0.0
	_check(logic.call_ally(other) == "" and logic.link_of(mate) > 0.0 and logic.link_of(other) > 0.0, "둘을 부르면 둘 다 남음")
	logic._follow_skill(_foes(logic)[0], Vector2(-1, -1))
	_check(logic.link_of(mate) == 0.0 and logic.link_of(other) == 0.0, "다음 스킬 하나에 함께 이어짐")
	_check(logic.use_vow(mate) != "", "★4는 약속을 못 씀")
	mate.data.star = 5
	mate.talent = "trap"
	mate.vow_ready = true
	_check(logic.use_vow(mate) == "" and logic.use_vow(mate) != "", "★5의 약속은 밤에 한 번")
	var foe: DarkUnit = _foes(logic)[0]
	foe.torch_radius = 80.0
	foe.rooted = 5.0
	_check(not logic.unit_lit(foe), "숲이 된 자리: 덫에 걸린 적은 불빛 속에서도 어둠")
	mate.vow_used = false
	mate.talent = "pull"
	logic.use_vow(mate)
	_check(logic.vow_guard > 11.0 and logic.vow_guard_by == mate, "브란이 12초 대신 맞음")


## AI로 재기: 이기는 비율 · 걸린 초 · 영주 HP · 쓰러진 동료
func _fights() -> void:
	var runs: int = _runs()
	for kind: String in ["keep", "guard", "bron", "raid", "fort0", "fort1", "fort2", "retake"]:
		if OS.get_cmdline_user_args().size() > 1 and not kind in OS.get_cmdline_user_args():  # -- fights bron = 그 전투만
			continue
		var wins: int = 0
		var seconds: float = 0.0
		var hp: float = 0.0
		var fallen: int = 0
		var lost: int = 0
		for i in runs:
			var logic: DarkBattleLogic = _battle(kind, 100 + i)
			logic.ai_policy = DarkTypes.Policy.CAREFUL
			for n in 9000:
				logic.step()
				if logic.is_over():
					break
			wins += 1 if logic.get_result() == BattleOutcome.Result.VICTORY else 0
			lost += 1 if logic.gimmick is GimmickKeepLamp and (logic.gimmick as GimmickKeepLamp).lost else 0
			seconds += logic.time / runs
			hp += maxf(logic.get_lord().hp_ratio(), 0.0) / runs
			fallen += logic.get_injured_companions().size()
		print("  -- %s: 승 %d/%d · %.0f초 · 영주 HP %d%% · 쓰러진 동료 %d · 빼앗긴 등 %d" % [kind, wins, runs, seconds, roundi(hp * 100.0), fallen, lost])


## -- fights … runs=6 이면 판 수를 바꿈 (값을 고치는 동안 빨리 볼 때. 적어 두는 값은 12판)
func _runs() -> int:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("runs="):
			return maxi(int(arg.trim_prefix("runs=")), 1)
	return 12
