class_name OpeningFlow
extends RefCounted
## 서장과 메인 퀘스트의 안내 · 연출 순서


## 새 이야기의 메인 (C-321): 장이 바뀌면 큰 글 한 번 ([혼자 하기]면 기록만) → 단계가 처음 ★이 되면 세바스 한 줄을 기록에.
## 「서장 끝」 큰 글 · 8일 감찰 결과 · 보상 창이 먼저
static func main_check(scene: TerritoryScene) -> void:
	if scene.the_run == null or scene.the_run.quests == null or not scene.calm() or scene.grade_due() or scene.the_run.spoils.quest_rewards_pending():
		return
	var op: OpeningQuest = scene.the_run.opening
	if not op.skipped and not op.active() and not op.end_shown:
		return
	var chapter: Dictionary = scene.the_run.quests.take_chapter()
	if not chapter.is_empty():
		scene.add_event("★ 새 목표: %s" % String(chapter.title))
		if String(chapter.sebas) != "":
			scene.add_event("세바스: 「%s」" % String(chapter.sebas))
		if GameStore.now.guide_is_on():
			show_chapter(scene, String(chapter.title))
		return
	var said: String = scene.the_run.quests.take_say()
	if said != "":
		scene.add_event("세바스: 「%s」" % said)


## 새 이야기 (C-228): 창고를 짓는 단계 (2일 낮)가 끝나기 전에는 넘친 물건 창을 안 띄움. 넘친 것은 기다림
static func storage_soon(scene: TerritoryScene) -> bool:
	return scene.the_run != null and scene.the_run.opening != null and not scene.the_run.opening.is_done("p_storage")


## 장 제목 큰 글 (C-139): 1.5초 · 누르면 넘김, 떠 있는 동안 시계 멈춤 (cutscene)
static func show_chapter(scene: TerritoryScene, text: String, then: Callable = Callable()) -> void:
	TownWindows.make_room(scene)
	var layer := CanvasLayer.new()
	layer.layer = 25
	scene.add_child(layer)
	var banner := ChapterBanner.new()
	banner.setup(text)
	scene.cutscene = banner
	banner.finished.connect(func() -> void:
		layer.queue_free()
		if scene.cutscene == banner:
			scene.cutscene = null
		if then.is_valid() and not scene.leaving:
			then.call())
	layer.add_child(banner)


## 서장 단계 줄을 누름 (C-139): [안내 받기]면 그 단계의 세바스 한 줄 + 고리, [혼자 하기]면 툴팁만
static func opening_replay(scene: TerritoryScene) -> void:
	var cur: Dictionary = scene.the_run.opening.current(false) if scene.the_run != null else {}
	match String(cur.get("id", "")):  # 그 창을 바로 엶 (C-235, 안내를 꺼도). 세바스 대사는 다시 안 띄움
		"p_equip":
			if scene.can_open_lord_window():
				var uid: int = 0
				for g: Dictionary in scene.the_run.gear_rack.gear:
					if String(g.id) == OpeningQuest.FANG_TOOTH:
						uid = int(g.uid)
				GameStore.now.first_guide.stop_ring()
				scene.lord_menu.open_gear("lord", "accessory", uid)
			return
		"p_necklace":  # 다 지은 대장간의 [동료 전용] 탭을 바로 (C-264 · C-278)
			if not SmithyWork.smithy(scene.terr).is_empty():
				GameStore.now.first_guide.stop_ring()
				if SmithyWork.smithy_block(scene.terr) == "":
					TownWindows.open_smithy(scene, "exclusive")
					scene.smithy_led = true
					GameStore.now.first_guide.point(SmithyGuide.ring(scene), SmithyGuide.RING_SECONDS, true)
				else:  # 주인부터 앉힘 (C-281)
					TownWindows.seat_smith(scene)
					if GameStore.now.guide_is_on():
						say_opening_ring(scene, cur)
			else:  # 아직 짓는 중: 그 대장간을 보여 주고 기다리라고 말함 (눌러도 말이 없던 것)
				var rising: Dictionary = _smithy_rising(scene)
				if not rising.is_empty():
					GameStore.now.first_guide.stop_ring()
					scene.focus_building(int(rising.uid))
					if GameStore.now.guide_is_on():
						GameStore.now.first_guide.say([TerritoryScene.SMITHY_RISING_SAY] as Array[String])
			return
		"p_edict":
			_show_edicts(scene)
			return
	if cur.is_empty() or not GameStore.now.guide_is_on() or String(cur.sebas) == "":
		return
	if bool(cur.get("night", false)) and not scene.gate_lit():  # 18:00 전: 나가라고 하지 않음 (C-306)
		var wait_lines: Array[String] = ["아직 해가 높습니다. 18:00이 되면 제가 여쭙겠습니다. 그때까지는 영지를 돌보시지요."]
		wait_lines.append("더 볼일이 없으시면 시계 옆 [저녁까지 ▶▶]를 누르십시오.")  # 새 이야기: 시계 옆 버튼으로 넘길 수 있음 (can_skip_to_dusk)
		GameStore.now.first_guide.say(wait_lines)
		return
	if String(cur.id) == "p_depart":  # 밤으로 가는 곳: 갈림길을 화면에 보여 주고 고리
		scene.guide_flow.lead_to_gate([String(cur.sebas)] as Array[String])
		return
	say_opening_ring(scene, cur)


static func _smithy_rising(scene: TerritoryScene) -> Dictionary:
	for b: Dictionary in scene.terr.buildings:
		if String(b.id) == "smithy" and int(b.days_left) > 0:
			return b
	return {}


## 서장 단계의 세바스 한 줄 + 고리 (C-240): 고리 이름이 BuildItem_<건물>이면 칩 → 카드로 옮겨 가는 고리 (칩을 눌러도 안 끝남)
static func say_opening_ring(scene: TerritoryScene, cur: Dictionary) -> void:
	if String(cur.id) == "p_edict":  # 영주 버튼 → 칙령 → 서랍의 카드 → 빈 칸으로 옮겨 가는 고리 (C-267)
		GameStore.now.guide_mark("first_edict")  # 같은 이야기를 두 번 안 함
		GameStore.now.first_guide.say([String(cur.sebas), TerritoryScene.EDICT_WHERE] as Array[String], func() -> void:
			if is_instance_valid(scene) and not scene.leaving:
				_show_edicts(scene))
		return
	if OpeningQuest.STUDY_STEPS.has(String(cur.id)):  # 연구대 → 「농사」 · 「풀무」 → [연구하기]로 옮겨 가는 고리 (C-267)
		GameStore.now.first_guide.say_ring([String(cur.sebas)] as Array[String], study_ring(scene, String(OpeningQuest.STUDY_STEPS[String(cur.id)])), TerritoryScene.EDICT_RING_SECONDS, true)
		return
	if String(cur.id) == "p_field":  # 농장 카드 → 놓은 농장의 빈 칸으로 옮겨 가는 고리 (C-285)
		GameStore.now.first_guide.say_ring([String(cur.sebas)] as Array[String], field_ring(scene), TerritoryScene.EDICT_RING_SECONDS, true)
		return
	if String(cur.id) == "p_necklace":  # 대장간 → 주인 칸 → [제작하기] → 목걸이 → [만들기]로 옮겨 가는 고리
		SmithyGuide.lead(scene, [String(cur.sebas)] as Array[String])
		return
	var ring: Variant = opening_ring(scene, String(cur.get("ring", "")))
	GameStore.now.first_guide.say_ring([String(cur.sebas)] as Array[String], ring, FirstGuide.RING_SECONDS, ring is Callable)


## 칙령 창을 같이 열고 끼우는 법 (C-306). 다 끼우면 _edict_done이 늘리는 법을 말함
static func _show_edicts(scene: TerritoryScene) -> void:
	if not scene.can_open_lord_window():
		return
	if not (scene.lord_menu.window.visible and scene.lord_menu.current == "edicts"):  # open은 다시 누르면 닫음
		scene.lord_menu.open("edicts")
	if GameStore.now.guide_is_on():
		scene.edict_told = true
		GameStore.now.first_guide.say_ring(TerritoryScene.EDICT_LINES, edict_ring(scene), TerritoryScene.EDICT_RING_SECONDS, true)


## 처음 끼운 순간: 바꾸는 법 · 늘리는 법 (C-306, 안내를 보던 판에서 한 번)
static func edict_done(scene: TerritoryScene) -> void:
	if not scene.edict_told or scene.the_run.spoils.edicts.is_empty() or GameStore.now.guide_busy():
		return
	scene.edict_told = false
	GameStore.now.first_guide.say(TerritoryScene.EDICT_MORE)


## 칙령 (· 농사 · 풀무 연구 · 농장) 고리가 떠 있는 동안엔 다른 처음 안내가 끼어들지 않음
static func edict_guiding(scene: TerritoryScene) -> bool:
	return scene.the_run != null and GameStore.now.first_guide.ringing() and String(scene.the_run.opening.current(false).get("id", "")) in ["p_edict", "p_farm", "p_bellows", "p_field"]


## 칙령을 끼울 때까지 다음에 누를 곳을 따라가는 고리. 끼웠으면 없음
static func edict_ring(scene: TerritoryScene) -> Callable:
	return func() -> Rect2:
		if not is_instance_valid(scene) or scene.the_run == null or not scene.the_run.spoils.edicts.is_empty():
			return Rect2()
		if scene.lord_menu.window.visible and scene.lord_menu.current == "edicts":
			var picked: bool = String(scene.lord_menu.edict_state.get("from", "")) == "drawer"
			return scene.guide_flow.node_rect("Slot_*" if picked else "Drawer_*")
		return scene.guide_flow.node_rect("LordItem_edicts" if scene.lord_menu.expanded() else "LordButton")


## 그 연구 (「농사」 · 「풀무」)를 시작할 때까지 다음에 누를 곳: 영주 집 → [내려가기] → 연구대 → 연구 칸 → [연구하기]. 다른 연구 중이거나 시작했으면 없음 (C-267)
static func study_ring(scene: TerritoryScene, study: String) -> Callable:
	return func() -> Rect2:
		if not is_instance_valid(scene) or scene.terr.research.current != "" or scene.terr.research.done.has(study):
			return Rect2()
		if is_instance_valid(scene.research_screen):
			var press: Button = scene.research_screen.start_button if scene.research_screen.selected == study else scene.research_screen.node_buttons.get(study)
			return press.get_global_rect() if is_instance_valid(press) else Rect2()
		if scene.in_cellar:
			var desk: Rect2 = scene.cellar.sprite_rect("desk")
			return Rect2(scene.cellar.global_position + desk.position, desk.size)
		var go: Rect2 = scene.guide_flow.node_rect("CellarButton")
		return go if go.size != Vector2.ZERO else scene.guide_flow.world_rect(scene.terr.castle_center() - Vector2(1.5, 1.5), Vector2(3, 3))


## 농장을 놓고 한 명 앉힐 때까지 다음에 누를 곳: 「먹거리」 칩 → 농장 카드 → 농장 → 빈 칸 「+」 → 목록 (C-285)
static func field_ring(scene: TerritoryScene) -> Callable:
	var build: Callable = scene.guide_flow.ring_build("farm")
	return func() -> Rect2:
		if not is_instance_valid(scene) or scene.the_run == null or scene.the_run.opening.is_done("p_field"):
			return Rect2()
		var farms: Array = scene.terr.buildings.filter(func(b: Dictionary) -> bool: return String(b.id) == "farm")
		if farms.any(func(b: Dictionary) -> bool: return not scene.terr.book.sent_to(int(b.uid)).is_empty()):
			return Rect2()
		if not farms.is_empty():
			return scene.guide_flow.ring_seat(int(farms[0].uid), "SeatSlot").call()
		if scene.tool_mode == TerritoryScene.Mode.BUILD and scene.building_now == "farm":
			return TerritoryScene.FIELD_AIMING
		return build.call()


## 서장 고리 이름 → 고리: 「BuildItem_」 = 그 건물 짓는 길 · 빈 이름 = 없음 · 나머지 = 이름 그대로
static func opening_ring(scene: TerritoryScene, ring_name: String) -> Variant:
	if ring_name == "":
		return null
	if ring_name.begins_with("BuildItem_"):
		return scene.guide_flow.ring_build(ring_name.trim_prefix("BuildItem_"))
	return ring_name


static func opening_free(scene: TerritoryScene) -> bool:
	var cur: Dictionary = scene.the_run.opening.current(false)
	return cur.is_empty() or bool(cur.get("night", false))


## 서장 단계가 공사만 기다리나 (길드 · 대장간): 다 서면 그 단계가 바뀌어 넘기기가 멈춤
static func opening_rising(scene: TerritoryScene) -> bool:
	match String(scene.the_run.opening.current(false).get("id", "")):
		"p_guild":
			return scene.terr.buildings.any(func(b: Dictionary) -> bool: return String(b.id) == "hunters_guild" and int(b.days_left) > 0)
		"p_necklace":
			return not _smithy_rising(scene).is_empty() and SmithyWork.smithy(scene.terr).is_empty()
	return false


## 새 게임 오프닝 컷씬 (act1-tutorial.md 0장, 2026-12-08): 장면 4개 + 자막 → 끝나면 오프닝 창 (감찰 소식 · 안내 받을지).
## 대사는 미확정 — 데이터(stage1_field.tres의 opening_lines · opening_scenes)에 있음
static func play_opening(scene: TerritoryScene) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20  # 안내 고리(10)보다 위
	scene.add_child(layer)
	var test_skip: bool = OpeningCutscene.skip_next  # 화면 테스트가 오프닝을 건너뛰면 글 장면도 건너뜀
	var cut := OpeningCutscene.new()
	scene.cutscene = cut
	if not scene.the_run.plan.oath_opening_lines.is_empty():
		cut.setup(scene.the_run.plan.oath_opening_lines, scene.the_run.plan.oath_opening_scenes)
	else:
		cut.setup(scene.the_run.plan.opening_lines, scene.the_run.plan.opening_scenes)
	cut.finished.connect(func() -> void:
		layer.queue_free()
		if test_skip or scene.the_run.plan.opening_story == "" or not ResourceLoader.exists(scene.the_run.plan.opening_story):
			scene.cutscene = null
			_show_opening(scene)
		else:
			scene.play_story(load(scene.the_run.plan.opening_story), (func() -> void: _show_opening(scene))))
	layer.add_child(cut)


## 「장부에 오르기」를 들을 때인가: 3일 대장간을 놓은 뒤 (새 굴뚝 연기), 늦어도 3일 12:00. 2일 아침엔 장 제목 · 식당 · 「관과 책상」이 이미 몰려 있음
const LEDGER_DAY: int = 3
const LEDGER_LATEST_MINUTE: int = 360


static func ledger_due(op: OpeningQuest, t: TerritoryLogic) -> bool:
	if t.audit.ledger_told or not op.is_done("p_canteen") or t.day < LEDGER_DAY:
		return false
	return t.day > LEDGER_DAY or op.is_done("p_smithy") or t.minute >= LEDGER_LATEST_MINUTE


## 오프닝 창 (C-136 「장부에 오르기」): 개간 신청 · 7일 감찰 소식 → 안내를 받을지 → 갈림길 면접
static func _show_opening(scene: TerritoryScene) -> void:
	# 세바스 대화창 (2026-12-09): 화면 아래, 클릭하면 다음 말 → 마지막 말에서 안내를 받을지
	var layer := CanvasLayer.new()
	layer.layer = 20  # 안내 고리(10)보다 위
	scene.add_child(layer)
	var again: bool = int(scene.pref("guide_games", 0)) > 0  # 두 번째 게임부터는 「혼자 하기」가 앞
	var yes: Dictionary = {"name": "GuideYes", "text": "안내 받기 ▶", "main": not again}
	var no: Dictionary = {"name": "GuideNo", "text": "혼자 하기 ▶", "main": again}
	scene.talk = SebasDialog.new()
	scene.talk.setup(TerritoryScene.SEBAS_OPENING, [no, yes] if again else [yes, no])
	scene.talk.chosen.connect(func(choice: String) -> void:
		layer.queue_free()
		scene.talk = null
		scene.set_pref("guide_games", int(scene.pref("guide_games", 0)) + 1)
		scene.guide_flow.set_on(choice == "GuideYes")
		scene.the_run.dawn_pending = false
		scene.terr.gate.open_today()  # C-076: 1일 떠돌이는 아침엔 아직 안 옴 (건설부터). 온 사람은 종이 알림 (C-220)
		scene.report_box.visible = false
		scene.refresh())
	layer.add_child(scene.talk)
