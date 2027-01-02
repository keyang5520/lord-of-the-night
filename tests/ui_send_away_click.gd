extends SceneTree
## 영지민 창에서 여러 명 떠나보내기: 확인 창 글 · 치르는 값 · 이야기 인물은 남음 · 상태창과 같은 창. 9일 아침 테스트 영지에서 진짜 마우스 클릭으로
## 실행: Godot_v4.8-stable_win64_console.exe --headless --path . --script res://tests/ui_send_away_click.gd   (화면 찍기: -- shot=폴더, --headless 없이)

var _failures: int = 0
var s: Control


func _initialize() -> void:
	ProjectSettings.set_setting("gui/timers/tooltip_delay_sec", 3600.0)
	create_timer(60.0).timeout.connect(func() -> void:
		print("  FAIL 시간 초과")
		quit(2))
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _frames(n: int = 3) -> void:
	for i in n:
		await process_frame


func _click(control: Control) -> void:
	var pos: Vector2 = control.get_global_rect().get_center()
	var move := InputEventMouseMotion.new()
	move.position = pos
	move.global_position = pos
	root.push_input(move)
	await process_frame
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = pos
		e.global_position = pos
		root.push_input(e)
		await process_frame
	await _frames()


func _snap(id: String) -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shot="):
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s.png" % [arg.trim_prefix("shot="), id])


func _tick(p: Dictionary) -> void:
	var row: Node = s.manager.find_child("ResidentRow_%d" % int(p.id), true, false)
	var up: Node = s.manager.rows.get_parent()
	while not up is ScrollContainer:
		up = up.get_parent()
	(up as ScrollContainer).ensure_control_visible(row)
	await _frames(2)
	await _click(row.find_children("*", "CheckBox", true, false)[0])


func _away() -> Button:
	return s.manager.find_child("MultiSendAway", true, false)


## 확인 창의 글 (질문 + 줄들)
func _lines() -> Array:
	return ConfirmBox.current.box.get_children().filter(func(n: Node) -> bool: return n is Label).map(func(n: Label) -> String: return n.text)


func _sent(p: Dictionary) -> int:
	for m: Dictionary in p.memories:
		if m.key == "sent_away":
			return int(m.value)
	return 0


func _run() -> void:
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	gs.start_test_run("res://data/run/test_mid_day9.json")
	gs.run.territory.guide_on = false
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _frames(10)
	s = current_scene
	s.report_box.visible = false
	s.hud.close_popup()
	s.day_speed = 0
	var t: TerritoryLogic = s.terr
	var book: ResidentBook = t.book
	var list: Array = book.people.filter(func(p: Dictionary) -> bool: return not book.is_story(p))
	var a: Dictionary = list[0]
	var b: Dictionary = list[1]
	var c: Dictionary = list[2]
	var d: Dictionary = list[3]
	var e: Dictionary = list[4]
	var tobin: Dictionary = list[5]
	tobin.name = "토빈"
	for p: Dictionary in book.people:
		p.debt = 0
		p.spouse = 0
		p.home = 0
	t.life.crushes = []
	t.life.couples = [[int(a.id), int(d.id)]]
	var house: int = 0
	for x: Dictionary in t.buildings:
		if t.home_beds(x) > 0:
			house = int(x.uid)
			break
	for p: Dictionary in [a, b, d, e]:  # a · b가 나가고 d (♥) · e가 남음
		p.home = house
	c.debt = 3
	t.suspicion = 10
	s.open_residents("")
	await _frames()
	print("[영지민 창 떠나보내기]")
	# 근무 시간 [−] [+] 툴팁의 내일 기분
	var hours_was: int = s.terr.work_hours
	for want: Array in [[16, "−6"], [12, "그대로"]]:
		s.terr.work_hours = want[0]
		s.hud.tick(0.0)
		var tips: Array = ["WorkHoursLess", "WorkHoursMore", "WorkHoursLabel"].map(func(id: String) -> String: return (s.find_child(id, true, false) as Control).tooltip_text)
		_check(tips.all(func(tip: String) -> bool: return tip.ends_with("%d시간: 내일 기분 %s" % want)), "툴팁 「%d시간: 내일 기분 %s」" % want)
	s.terr.work_hours = hours_was
	_check(house != 0 and _away() == null or not s.manager._multi.visible, "아무도 안 고르면 줄이 없음")
	for p: Dictionary in [a, b, c, tobin]:
		await _tick(p)
	var bar: Control = s.manager._multi
	_check(_away() != null and not _away().disabled and s.manager.get_global_rect().encloses(bar.get_global_rect()) and Rect2(0, 0, 1152, 648).encloses(s.manager.get_global_rect())
		and bar.get_children().all(func(n: Control) -> bool: return bar.get_global_rect().encloses(n.get_global_rect())), "[떠나보내기]가 보이고 줄이 창 안 (%s)" % bar.get_global_rect())
	await _snap("away_bar")
	var one: int = t.secret.gain_of(2)
	var more: int = t.secret.gain_of(4) - one
	await _click(_away())
	var want: Array = ["3명을 떠나보낼까요?", "%s · %s · %s" % [a.name, b.name, c.name], "· 의심 +%d" % (one * 3), "· 밀린 품삯이 있는 1명 때문에 의심 +%d 더" % more,
		"· 남는 사람: %s (♥) 기분 −10, 5일" % d.name, "· 남는 사람: 같은 집 1명 기분 −5, 3일", "· 토빈은 떠나보낼 수 없어 남습니다"]
	_check(ConfirmBox.is_open() and _lines() == want, "확인 창 글 (%s)" % [_lines()])
	await _snap("away_ask")
	var people: int = book.people.size()
	await _click(ConfirmBox.current.no_button)
	_check(book.people.size() == people and s.manager.checked.size() == 4 and t.suspicion == 10, "[아니오] → 아무 일 없이 고르기가 남음")
	s.manager.pick = int(a.id)
	await _click(_away())
	await _click(ConfirmBox.current.yes_button)
	_check(book.people.size() == people - 3 and book.people.has(tobin) and s.manager.visible and s.manager.checked.is_empty() and s.manager.find_child("ResidentRow_%d" % int(a.id), true, false) == null, "[예] → 창은 열린 채 셋만 빠지고 고르기가 풀림")
	_check(t.suspicion == 10 + one * 3 + more and _sent(d) == -10 and _sent(e) == -5, "의심 · 기분이 확인 창대로 (의심 %d, %d, %d)" % [t.suspicion, _sent(d), _sent(e)])
	_check(s.prompt.text == "3명이 영지를 떠났습니다. (의심 +%d)" % (one * 3 + more), "결과 한 줄 (%s)" % s.prompt.text)
	s.refresh()
	await _frames()
	_check(s.manager.find_child("DetailName", true, false) == null, "나간 사람이 있던 상세는 비움")
	await _snap("away_done")
	# 이야기 인물만 고르면 회색
	await _tick(tobin)
	_check(_away().disabled and _away().tooltip_text == "토빈은 떠나보낼 수 없어요", "토빈만 고르면 회색 + 까닭")
	await _tick(tobin)
	# ♥ 둘을 같이: 짝 기분 줄 없음
	t.life.couples = [[int(d.id), int(e.id)]]
	d.memories = []
	await _tick(d)
	await _tick(e)
	await _click(_away())
	_check(_lines() == ["2명을 떠나보낼까요?", "%s · %s" % [d.name, e.name], "· 의심 +%d" % (one * 2)], "♥ 둘을 같이 내보내면 짝 기분 줄이 없음 (%s)" % [_lines()])
	await _click(ConfirmBox.current.no_button)
	# 부부는 따로 살아도 −30, 10일
	d.spouse = int(e.id)
	e.spouse = int(d.id)
	e.home = 0
	var split_notes: Array[String] = ResidentSide.dismiss_notes(t, [d] as Array[Dictionary])
	_check(split_notes.has("· 남는 사람: %s (♥) 기분 −30, 10일" % e.name), "부부 줄은 −30, 10일 (%s)" % [split_notes])
	d.spouse = 0
	e.spouse = 0
	e.home = house
	# 상태창: 같은 확인 창 · 이야기 인물은 회색
	s.select_person("p:%d" % int(tobin.id))
	await _frames()
	var side: Button = s.select_panel.find_child("SendAway", true, false)
	_check(side.disabled and side.tooltip_text == "토빈은 떠나보낼 수 없어요", "토빈 상태창 버튼도 회색")
	s.select_person("p:%d" % int(d.id))
	await _frames()
	(s.select_panel.find_child("SendAway", true, false) as Button).pressed.emit()
	await _frames()
	_check(_lines() == ["%s 떠나보낼까요?" % BattleTypes.josa(String(d.name), "을", "를"), "· 의심 +%d" % one, "· 남는 사람: %s (♥) 기분 −10, 5일" % e.name], "상태창: 같은 확인 창 (%s)" % [_lines()])
	people = book.people.size()
	await _click(ConfirmBox.current.yes_button)
	_check(book.people.size() == people - 1 and _sent(e) == -10 and s.side_view == "residents", "상태창 [예] → 떠나고 영지민 창으로")
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
