class_name PrisonSide
extends RefCounted
## 오른쪽 창: 지하 감옥 (dungeon.md). 영지민 · 동료 · 관리인 상태창과 같은 뼈대 (PersonLook.side_head · foot_button).
## 위에서 아래로: 철창 그림 · 「포로 n / 칸」 → 방금 한 일 한 줄 → 포로마다 얼굴 · 이름 · 건강 막대 · 하루 한 가지 단추 → 도움말 한 줄

## 단추 바탕: 자주 누르는 피 뽑기만 분홍으로 크게, 나머지는 같은 종이색
const ACTIONS: Array[String] = ["donate", "interrogate", "keep", "sell", "execute"]


static func prison_view(scene: TerritoryScene) -> void:
	var castle: CastleLogic = scene.terr.castle
	var side: VBoxContainer = scene.side_box
	var ready: int = castle.prisoners.filter(func(p: Dictionary) -> bool: return int(p.acted_day) != scene.terr.day).size()
	var photo: PanelContainer = DayKit.slot(PixelArt.prisoner(int(castle.prisoners[0].id) if not castle.prisoners.is_empty() else 0), 60.0, CozyTheme.LILAC)
	var parts: Array = PersonLook.side_head(scene, photo, "지하 감옥", "쓸 수 있는 포로 %d명" % ready if ready > 0 else ("오늘은 모두 썼음" if not castle.prisoners.is_empty() else "비어 있음"), CozyTheme.GOOD if ready > 0 else CozyTheme.INK2, "PrisonNow")
	(parts[1] as Control).add_child(DayKit.text("포로 %d / %d칸" % [castle.prisoners.size(), castle.prison_cells()], PersonLook.SIDE_NOTE, CozyTheme.INK2))
	side.add_child(parts[0])
	if scene.last_result != "":
		side.add_child(SupSide.strip(scene.last_result, CozyTheme.LEMON, LordLook.icon("blood"), PersonLook.SIDE_NOTE))
	if castle.prisoners.is_empty():
		side.add_child(DayKit.empty("밤에 사람인 적을 「제압」하면\n이곳으로 데려와요"))
	for p: Dictionary in castle.prisoners:
		side.add_child(PersonLook.rule())
		side.add_child(_prisoner(scene, p))
	side.add_child(PersonLook.rule())
	side.add_child(DayKit.text("한 명에게 하루 한 가지. 포로도 하루 식량 %.1f을 먹고, 가끔 달아나요." % scene.terr.rules.food_per_prisoner, PersonLook.SIDE_NOTE, CozyTheme.INK2, 200.0))
	PersonLook.foot_button(scene, "영주 집", CozyTheme.PAPER2, scene.select_castle, "PrisonBack").tooltip_text = "영주 집 창으로"


## 포로 한 명: [얼굴] 이름 · 건강 ▬▬ 80 · 심문 1/3 → 하루 한 가지 단추 다섯 (오늘 했으면 「오늘은 끝」)
static func _prisoner(scene: TerritoryScene, p: Dictionary) -> VBoxContainer:
	var castle: CastleLogic = scene.terr.castle
	var id: int = int(p.id)
	var done: bool = int(p.acted_day) == scene.terr.day
	var box: VBoxContainer = DayKit.column(6)
	box.name = "Prisoner_%d" % id
	var line: HBoxContainer = DayKit.row(8)
	box.add_child(line)
	line.add_child(DayKit.slot(PixelArt.prisoner(id), 48.0, CozyTheme.PAPER2))
	var words: VBoxContainer = DayKit.column(2)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(words)
	var first: HBoxContainer = DayKit.row(6)
	words.add_child(first)
	var who: Label = DayKit.text(String(p.name), PersonLook.SIDE_BODY)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	first.add_child(who)
	first.add_child(DayKit.text("심문 %d / %d" % [int(p.interrogations), scene.terr.rules.interrogations], PersonLook.SIDE_NOTE, CozyTheme.INK2))
	var health: int = int(p.health)
	words.add_child(PersonLook.stat_line("heart", "건강", health, Color("6fb45f") if health > 50 else (Color("ec8a3a") if health > scene.terr.rules.prisoner_donate_health else CozyTheme.BAD), str(health)))
	if done:
		box.add_child(DayKit.text("오늘은 끝", PersonLook.SIDE_NOTE, CozyTheme.INK2))
		return box
	var row: HBoxContainer = DayKit.row(4)
	box.add_child(row)
	for action: String in ACTIONS:
		row.add_child(_act_button(scene, castle, p, action))
	return box


static func _act_button(scene: TerritoryScene, castle: CastleLogic, p: Dictionary, action: String) -> Button:
	var id: int = int(p.id)
	var who: String = String(p.name)
	var reason: String = castle.prisoner_block_reason(id, action)
	var run_it: Callable = func() -> void:
		scene.last_result = castle.prisoner_action(id, action)
		if action == "donate" and not castle.last_drain.is_empty():
			_play_drain(scene, castle.last_drain)
		scene.refresh()
	# 포로가 사라지는 선택은 확인 창 (C-071 ⑤): 팔기 · 처형
	var question: String = {"sell": "포로 %s 상인에게 파시겠습니까?", "execute": "포로 %s 처형하시겠습니까?"}.get(action, "")
	var button: Button = DayKit.button(CastleLogic.PRISONER_ACTIONS[action], "plain", func() -> void:
		if question == "":
			run_it.call()
		else:
			ConfirmBox.ask(question % (who + ConfirmBox.obj(who)), [_prisoner_tip(scene, action, castle.prisoner_by_id(id))], run_it), "Prison_%s_%d" % [action, id])
	button.add_theme_font_size_override("font_size", PersonLook.SIDE_NOTE)
	button.custom_minimum_size.y = 30
	CozyTheme.style_button(button, CozyTheme.PINK if action == "donate" else CozyTheme.PAPER2, 5.0)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.size_flags_stretch_ratio = 1.5 if action == "donate" else 1.0
	button.tooltip_text = _prisoner_tip(scene, action, p) + ("\n못 함: " + reason if reason != "" else "")
	button.disabled = reason != "" or scene.day_done
	return button


## 피 뽑기 컷신 (C-314): 보는 동안 시계 멈춤 (scene.cutscene으로 셈). 숫자는 이미 끝났으니 건너뛰어도 그대로
static func _play_drain(scene: TerritoryScene, info: Dictionary) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 24
	scene.add_child(layer)
	var cut := DrainScene.new()
	cut.setup(info)
	scene.cutscene = cut
	cut.finished.connect(func() -> void:
		if scene.cutscene == cut:
			scene.cutscene = null
		layer.queue_free())
	layer.add_child(cut)


static func _prisoner_tip(scene: TerritoryScene, action: String, p: Dictionary) -> String:
	var r: TerritoryRules = scene.terr.rules
	match action:
		"interrogate":
			return "다음 밤 필드 정보 +%d (숨은 곳이 보임) · %s" % [r.interrogation_intel if scene.terr.castle.has_part("interrogation_room") else 1, FearText.gauge(-r.scale_interrogate)]
		"donate":
			return "피 +%d, 건강 −%d" % [r.prisoner_donate_blood_by_stage[clampi(scene.terr.stage - 1, 0, r.prisoner_donate_blood_by_stage.size() - 1)], r.prisoner_donate_health] + ("\n이번에 뽑으면 죽어요" if int(p.health) <= r.prisoner_donate_health else "")
		"keep":
			return "아무것도 안 함 (탈옥 확률이 줄어듦)"
		"sell":
			return "장날(상점이 있을 때)에 상인에게 팖"
		"execute":
			return "피 +%d, %s, 신앙형 동료 충성 %d" % [r.execute_blood, FearText.gauge(-r.scale_execute), r.faith_execute_loyalty]
	return ""
