class_name TodoSide
extends RefCounted
## 할 일 판 (오른쪽 시계 아래, screens.md 「할 일 판」): 무엇이 줄로 뜨나. 짜임과 모양은 TodoCard


## 할 일 제목 옆 배지: 1~7일 감찰 D-n (C-087) · 그 뒤 진행 중 서브 ✦ 수 (C-141)
static func todo_badge(scene: TerritoryScene) -> String:
	if scene.terr.audit.shown_days_left() >= 0:
		return "감찰 D-%d" % scene.terr.audit.shown_days_left()
	var n: int = scene.the_run.quests.active_ids().size() if scene.the_run != null and scene.the_run.quests != null else 0  # 그 뒤 진행 중 ✦ 수 (C-141)
	return "이야기 %d" % n if n > 0 else ""


## 할 일 상자 펼치기 (급한 일 「할 일: …」 · 감찰 날 · 4 키)
static func open_todos(scene: TerritoryScene) -> void:
	scene.set_pref("todo_open", true)
	refresh_todos(scene)


static func refresh_todos(scene: TerritoryScene) -> void:
	for child in scene.todo_box.get_children():
		scene.todo_box.remove_child(child)  # 이름 (MainQuest 등)이 새 줄과 겹치지 않게 바로 뺌
		child.queue_free()
	var open: bool = scene.pref("todo_open", true)
	scene.todo_toggle.text = "할 일" if open else "할 일 +"
	scene.todo_badge.text = todo_badge(scene) if not scene.day_done else ""
	scene.todo_badge.add_theme_color_override("font_color", CozyTheme.BAD if scene.terr.audit.shown_days_left() >= 0 else CozyTheme.INK2)
	(scene.todo_badge.get_parent() as Control).visible = scene.todo_badge.text != ""
	if scene.journal_button != null:
		scene.journal_button.text = "일지" + (" •" if scene.the_run != null and scene.the_run.quests != null and scene.the_run.quests.dot else "")
	scene.todo_box.visible = open
	var quests: QuestLog = scene.the_run.quests if scene.the_run != null else null
	var top: VBoxContainer = DayKit.column(2)  # 지금 할 일 하나
	top.name = "TodoNow"
	scene.todo_box.add_child(top)
	var hot: VBoxContainer = DayKit.column(1)  # 오늘을 넘기면 안 되는 줄: 접히지 않음
	hot.name = "TodoHot"
	scene.todo_box.add_child(hot)
	var more: VBoxContainer = DayKit.column(1)
	more.name = "TodoMore"
	scene.todo_box.add_child(more)
	var threat: Dictionary = quests.threat() if quests != null and not scene.day_done else {}
	if not threat.is_empty():  # ⚠ 위협 (C-141): 가장 급한 줄
		var parts: PackedStringArray = String(threat.text).trim_prefix("⚠ ").split(" — ")
		todo_row(scene, hot, "ThreatTodo", parts[0], parts[1] if parts.size() > 1 else "", CozyTheme.ROSE, scene.select_castle, String(threat.text), CozyTheme.ROSE)
	var studying: bool = false
	if not scene.day_done:
		LieUi.todos(scene, hot)  # 핑계를 묻는 사람 · 문 앞의 가족: 해 지면 사라지니 급한 줄
	var job: Dictionary = SebasErrand.open_row(scene.the_run) if not scene.day_done else {}
	var job_first: bool = not job.is_empty() and (OpeningFlow.opening_free(scene) or OpeningFlow.opening_rising(scene))
	if job_first:
		TodoCard.errand(scene, top, job, true)
	if quests != null and quests.main_line() != "":
		if job_first:
			studying = _add_main_line(scene, quests, more, more)
		else:
			var inner: VBoxContainer = TodoCard.now(top)
			studying = _add_main_line(scene, quests, inner, more)
			TodoCard.go(inner, inner.get_node("MainQuest") as Button)
	if not job.is_empty() and not job_first:
		TodoCard.errand(scene, more, job, false)
	if not studying and not scene.day_done and scene.terr.audit.study_block(scene.terr.day) == "":  # 감찰 전날: 메인 줄이 이미 연습이면 안 겹치게
		todo_row(scene, more, "StudyTodo", "식탁 연습", "해 질 녘", CozyTheme.GRAPE, (func() -> void: TownWindows.press_study(scene)), "누르면 지금 합니다. 그냥 두면 해 질 녘에 세바스가 부릅니다")
	if scene.first_ui != null and not scene.day_done:  # 4~7일 감찰 장부 (day-play.md 12-1)
		scene.first_ui.add_ledger(more)
	var wanted: Array[Dictionary] = []
	if scene.terr.day == scene.terr.rules.audit_day and scene.terr.audit.result.is_empty() and not scene.day_done:
		wanted = scene.terr.audit.wanted_seen()
	if not wanted.is_empty():  # 7일 아침 (C-137): 감찰관 눈에 띌 수색 명단
		var row: Button = todo_row(scene, hot, "WantedTodo", "쫓기는 피난민 %d명 숨기기" % wanted.size(), "", CozyTheme.ROSE, (func() -> void: TownWindows.show_wanted(scene)), "정화령에 쫓기는 피난민입니다. 감찰관의 수색 명단에 이름이 있어 눈에 띄면 한 명마다 마을 점수가 4점 깎입니다.\n밤 근무나 채집을 시키거나 지하 창고에 숨기면 됩니다. 누르면 그 사람들을 봅니다")
		todo_button(scene, row, "WantedHide", "숨기기", func() -> void:
			scene.add_event(scene.terr.audit.hide_wanted())
			scene.refresh()).tooltip_text = "지하 창고에 숨긴다: 오늘 감찰관 눈에 안 띔 (밤 근무 · 채집 칸에 둬도 안 보여요)"
	var stay: Array[String] = []
	if scene.the_run != null and not scene.day_done:
		stay = scene.the_run.left_out_mates()
	if not stay.is_empty():  # 길드 자리가 모자라 함께 못 나가는 동료: 자리가 생길 때까지 접히지 않고 남음
		var names: String = ", ".join(stay.map(func(id: String) -> String: return String(scene.the_run.hunter(id).name)))
		todo_row(scene, hot, "GuildRoomTodo", "길드 %s" % ("공사 중" if scene.terr.buildings.any(func(b: Dictionary) -> bool: return String(b.id) == "hunters_guild" and (int(b.days_left) > 0 or bool(b.upgrading))) else "짓기" if scene.the_run.guild_level() == 0 else "올리기"), "%s 자리 없음" % names, CozyTheme.ROSE, scene.go_guild,
			"%s 길드를 %s 밤에 함께 나갑니다. 지금은 파티 칸이 꽉 찼습니다 (영주 메뉴 「파티」에서 다른 동료와 바꿀 수도 있음)" % [BattleTypes.josa(names, "은", "는"), scene.guild_room_how()])
	if not scene.day_done:
		TodoCard.night_loot(scene, more)
	DaySceneUi.todos(scene, more)  # 낮 사건 (C-309)
	if scene.terr.reasons.road_todo() != "":  # 큰길 봉쇄 (C-138)
		todo_row(scene, more, "RoadTodo", "막힌 큰길 열기", "", CozyTheme.ROSE, (func() -> void: TownWindows.open_journal(scene)), scene.terr.reasons.road_todo())
	if quests != null and not scene.day_done:  # 고정한 서브 최대 3 (C-141)
		scene.add_quest_lines(more)
	if not scene.day_done and scene.terr.shop.market.todo_text() != "":  # 상인의 납품 계약 (C-187): 누르면 상점
		var deal: Array = scene.terr.shop.market.todo_parts()
		todo_row(scene, more, "ContractTodo", deal[0], deal[1], CozyTheme.LEAF, (func() -> void: TownWindows.open_shop(scene, "deal")), scene.terr.shop.market.todo_text(), CozyTheme.LEAF if scene.terr.shop.market.offered() else CozyTheme.INK)
	var hint: String = WorkReport.tutorial_hint(scene.terr) if not scene.day_done else ""
	if hint != "":  # 0일 세바스 안내 (act1-tutorial.md)
		_todo_note(scene, "TodoHint", hint)
	if not scene.day_done and scene.terr.secret.watched() and scene.terr.suspicion >= scene.terr.rules.suspicion_todo_from and scene.terr.secret.tithe_day != scene.terr.day:
		var why: String = scene.terr.secret.tithe_block_reason()
		var alms: Button = todo_row(scene, hot, "TitheTodo", "교회 헌금 · 의심 −%d" % scene.terr.rules.tithe_value, "", CozyTheme.ROSE, Callable(), "하루 한 번. 의심이 100이 되면 다음 날 밤 교단이 옵니다" if scene.the_run == null or not scene.the_run.in_act2() else "하루 한 번. 의심은 감찰의 날까지 남아 있어요")
		var pay: Button = todo_button(scene, alms, "TithePay", "금화 %d" % scene.terr.secret.tithe_cost(), func() -> void:
			scene.add_event(scene.terr.secret.pay_tithe())
			scene.refresh())
		pay.disabled = why != ""
		pay.tooltip_text = why
	_add_info(scene, more)
	TodoCard.fold(scene, scene.todo_box, hot, more)
	top.visible = top.get_child_count() > 0
	hot.visible = hot.get_child_count() > 0
	if not top.visible and not hot.visible and more.get_child_count() == 0:
		_todo_note(scene, "TodoEmpty", "급한 일이 없습니다")


## 알아만 두면 되는 줄 (누를 곳이 없음): 내일 · 남작의 눈 · 각성까지 피 · 다스리는 길
static func _add_info(scene: TerritoryScene, more: VBoxContainer) -> void:
	var ahead: String = SebasErrand.tomorrow(scene.the_run)
	if ahead != "":
		TodoCard.info(more, "TomorrowLine", QuestLook.icon("sun"), ahead)
	if scene.day_done:
		return
	if scene.terr.secret.watch_line() != "":  # 감찰 뒤: 의심은 손을 써야 내려감
		TodoCard.info(more, "WatchLine", PixelArt.icon("suspicion"), scene.terr.secret.watch_line())
	if scene.the_run != null and scene.the_run.awaken_cost() > 0 and scene.terr.research.facility_level("altar") > scene.the_run.awakening:  # 피의 다음 쓸 곳
		var lack: int = scene.the_run.awaken_cost() - scene.terr.blood
		TodoCard.info(more, "AwakenLine", PixelArt.icon("blood"), ("영주 각성까지 피 %d" % lack if lack > 0 else "영주 각성을 할 수 있음 · 지하실 제단") + " (하루 식사 피 %d)" % scene.terr.lord_meal())
	if RulePath.line(scene.terr) != "" and not scene.the_run.in_act2():  # 2막은 할 일과 요새의 빛만으로도 칸이 참 (다스리는 길은 자원 바의 공포에)
		TodoCard.info(more, "RuleLine", PixelArt.icon("royal_medal"), RulePath.line(scene.terr))


## 메인 퀘스트 한 줄 (C-133 · C-141 · C-208): 지금 하위 단계 이름 + 오른쪽 진행. 서장은 아래에 끝 조건 한 줄 (무엇을 할지 알아야 하니).
## 지금 단계가 「에버른 가 공부」면 true
static func _add_main_line(scene: TerritoryScene, quests: QuestLog, box: VBoxContainer, more: VBoxContainer) -> bool:
	var day_step: bool = scene.the_run.opening.active() and not OpeningFlow.opening_free(scene)  # 4일 농장 · 길드: 1장이 열렸어도 낮엔 이것부터
	if quests.stage() >= 2 and not day_step:
		return _add_oath_main(scene, quests, box, more)
	if scene.the_run.opening.active():  # 서장 (C-139): 누르면 그 단계의 세바스 한 줄 다시
		var cur: Dictionary = scene.the_run.opening.current(false)
		var parts: PackedStringArray = scene.the_run.opening.line(false).split(" — ", true, 1)
		var head: PackedStringArray = parts[0].split(" · ", true, 1)
		var tip: String = String(cur.get("goal", ""))
		match String(cur.get("id", "")):
			"p_equip":
				tip += "\n누르면 장비 칸이 열려요"
			"p_necklace":
				tip += "\n누르면 대장간이 열려요" if not SmithyWork.smithy(scene.terr).is_empty() else "\n대장간이 다 지어지면 만들 수 있어요 (누르면 짓는 곳을 보여 줘요)"
			"p_edict":
				tip += "\n누르면 칙령 창이 열려요"
		var row: Button = todo_row(scene, box, "MainQuest", head[1] if head.size() > 1 else parts[0], head[0] if head.size() > 1 else "", CozyTheme.GRAPE, (func() -> void: OpeningFlow.opening_replay(scene)), tip)
		var block: bool = scene.guide_flow.hard_active()  # 1장 꼭 따라가기 동안엔 고리 클릭을 가리지 않게
		if block:
			row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if parts.size() > 1:
			_todo_note(scene, "MainGoal", parts[1], box)
		return false
	if scene.the_run.in_act2():  # 2막 (Act2Plan): 땅 카드를 쓸 일이 있는 날은 누르면 지도, 그 밑에 할 일과 지금 상태
		var act2: PackedStringArray = quests.main_line().split(" — ", true, 1)
		var open_map: Callable = func() -> void: TownWindows.open_day_map(scene)
		todo_row(scene, box, "MainQuest", act2[0], "", CozyTheme.GRAPE, open_map if Act2Plan.on_map(scene.the_run) and not scene.day_done else (func() -> void: TownWindows.open_journal(scene)), quests.main_goal()).set_meta("go", "지도 열기" if Act2Plan.on_map(scene.the_run) and not scene.day_done else "자세히")
		_todo_note(scene, "MainGoal", act2[1], box)
		if not scene.day_done:
			for job: Dictionary in Act2Plan.todos(scene.the_run):
				var opens: String = String(job.get("open", ""))
				var press: Callable = open_map
				if opens == "journal":
					press = func() -> void: TownWindows.open_journal(scene)
				elif opens != "":
					press = func() -> void: EveningFlow.ask_act2(scene, opens)
				todo_row(scene, more, "LandTodo_%d" % more.get_child_count(), String(job.text), String(job.right), CozyTheme.ROSE if bool(job.hot) else CozyTheme.GRAPE, press, String(job.get("tip", Act2Plan.TODO.tip if opens == "" else "")), CozyTheme.ROSE if bool(job.hot) else CozyTheme.INK)
			if Act2Plan.light_line(scene.the_run) != "":
				TodoCard.note(box, "MirrorLine", Act2Plan.light_line(scene.the_run))
		return false
	var stage: Dictionary = quests.stage_row(quests.stage())
	var sub: Dictionary = quests.current_sub()
	var title: String = String(stage.get("title", ""))
	var tip: String = "%s\n%s" % [quests.main_line(), quests.main_goal()]
	if sub.is_empty():
		todo_row(scene, box, "MainQuest", title, "보기 ›", CozyTheme.GRAPE, (func() -> void: TownWindows.open_journal(scene)), tip).set_meta("go", "자세히")
		return false
	var study: bool = String(sub.title).begins_with("식탁 연습")
	var progress: String = quests.sub_progress(String(sub.id))
	todo_row(scene, box, "MainQuest", String(sub.title), progress.replace(" / ", "/") if progress != "" else "보기 ›", CozyTheme.GRAPE, (func() -> void: TownWindows.press_study(scene)) if study else (func() -> void: TownWindows.open_journal(scene)), tip).set_meta("go", "지금 하기" if study else "자세히")
	return study


static func _add_oath_main(scene: TerritoryScene, quests: QuestLog, box: VBoxContainer, more: VBoxContainer) -> bool:
	var now: Dictionary = quests.main_now()
	var study: bool = String(now.id) == "c1s"
	var tip: String = "%s\n%s" % [String(quests.stage_row(quests.stage()).get("title", "")), String(now.goal)]
	todo_row(scene, box, "MainQuest", String(now.title), String(now.progress) if String(now.progress) != "" else "보기 ›", CozyTheme.GRAPE, (func() -> void: TownWindows.press_study(scene)) if study else (func() -> void: TownWindows.open_journal(scene, "main")), tip).set_meta("go", "지금 하기" if study else "자세히")
	var tonight: Dictionary = now.tonight
	if not tonight.is_empty():
		var side: String = quests.sub_side(tonight)
		_todo_note(scene, "MainTonight", "오늘 밤: %s%s" % [quests.sub_label(tonight), " · " + side if side != "" else ""], box)
	elif String((now.row as Dictionary).get("when", "")) != "day":
		_todo_note(scene, "MainGoal", String(now.goal), box)
	var left: Array[Dictionary] = quests.main_leftovers().filter(func(l: Dictionary) -> bool: return String(l.id) != "c1s")  # 공부는 아래 「에버른 가 공부」 줄이 보임
	for i in mini(left.size(), TerritoryScene.LEFT_MAX):
		var node_name: String = "MainLeft_%d" % i
		if i == TerritoryScene.LEFT_MAX - 1 and left.size() > TerritoryScene.LEFT_MAX:
			todo_row(scene, more, node_name, "남은 일 %d개" % (left.size() - i), "보기 ›", CozyTheme.INK2, (func() -> void: TownWindows.open_journal(scene, "main")), "\n".join(left.slice(i).map(func(l: Dictionary) -> String: return "%s — %s" % [l.title, l.goal])))
			break
		var l: Dictionary = left[i]
		todo_row(scene, more, node_name, "남은 일 · " + String(l.label), String(l.side) if String(l.side) != "" else String(l.progress), CozyTheme.INK2,
			(func() -> void: OpeningFlow.opening_replay(scene)) if bool(l.opening) else (func() -> void: TownWindows.open_journal(scene, "main")), "%s\n%s" % [l.title, l.goal])
	return study


## 할 일 한 줄 (C-208): 그림 · 이름 ……… 값. 자세한 글은 툴팁, 누르면 그곳으로. 바탕은 마우스를 올렸을 때만. dot이 ROSE면 급한 줄 (붉은 글)
## 지금 할 일 칸 (NowCard)에 넣으면 이름이 커짐
static func todo_row(scene: TerritoryScene, box: Container, node_name: String, left: String, right: String, dot: Color, on_press: Callable = Callable(), tip: String = "", right_color: Color = CozyTheme.INK) -> Button:
	var b := Button.new()
	b.name = node_name
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 24)
	CozyTheme.style_button(b, CozyTheme.LEMON, 2.0)
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	b.tooltip_text = tip
	if on_press.is_valid():
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.pressed.connect(on_press)
	box.add_child(b)
	var row: HBoxContainer = DayKit.row(6)
	row.name = "Row"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.add_child(DayKit.picture(TodoCard.icon_for(node_name), 18.0))
	var name_label: Label = DayKit.text(left, TodoCard.TEXT, CozyTheme.BAD if dot == CozyTheme.ROSE else CozyTheme.INK)
	name_label.name = "Left"
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(name_label)
	var value: Label = DayKit.text(right, TodoCard.SMALL, CozyTheme.INK2 if right_color == CozyTheme.INK else right_color)
	value.name = "Right"
	row.add_child(value)
	if box.name == "NowCard":
		TodoCard.enlarge(b)
	return b


## 할 일 줄 오른쪽의 작은 버튼
static func todo_button(scene: TerritoryScene, line: Button, node_name: String, text: String, on_press: Callable) -> Button:
	var b: Button = DayKit.button(text, "plain", on_press, node_name)
	CozyTheme.style_button(b, CozyTheme.PEACH, 3.0)
	b.add_theme_font_size_override("font_size", TodoCard.SMALL)
	b.custom_minimum_size = Vector2(0, 22)
	line.get_node("Row").add_child(b)
	return b


static func _todo_note(scene: TerritoryScene, node_name: String, text: String, box: Container = null) -> void:
	if box != null and box.name != "NowCard":
		return  # 짧은 줄로 밀린 메인: 조건은 툴팁에
	TodoCard.note(box if box != null else scene.todo_box, node_name, text)


static func _reward_text(scene: TerritoryScene, reward: Dictionary) -> String:
	if reward.is_empty():
		return "찾은 것"
	var parts: PackedStringArray = []
	for key: String in reward:
		var label: String = {"happiness": "행복"}.get(key, "")
		if key.begins_with("loyalty:"):
			var unit_id: String = key.get_slice(":", 1)
			label = "%s 충성" % Foremen.companion_name(scene.terr, unit_id)
		if label == "":
			parts.append(scene.terr.loot_text({key: reward[key]}))
		else:
			parts.append("%s +%d" % [label, reward[key]])
	return ", ".join(parts)
