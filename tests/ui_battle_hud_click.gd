extends SceneTree
## 전투 화면 칸의 반응 (C-215): 동료 카드에 올리면 고리 · 설명, 물약 · 서약의 잔은 동료를 골라 쓰기 (카드 · 무대 · 한 번 더 누르면 알아서), 평소 클릭은 아무 일 없음.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_battle_hud_click.gd

const BATTLE: String = "res://scenes/battle/dark_battle.tscn"

var _failures: int = 0


func _initialize() -> void:
	create_timer(40.0).timeout.connect(func() -> void:
		print("  FAIL 시간 초과")
		quit(2))
	_run.call_deferred()


func _check(ok: bool, text: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", text])
	if not ok:
		_failures += 1


func _mouse(at: Vector2, click: bool = true) -> void:
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	root.push_input(move)
	await process_frame
	if click:
		for pressed: bool in [true, false]:
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = pressed
			e.position = at
			e.global_position = at
			root.push_input(e)
	await process_frame


func _center(node: Control) -> Vector2:
	return node.get_global_rect().get_center()


func _run() -> void:
	root.size = Vector2i(1152, 648)  # headless 기본 창은 64×64라 그 밖 클릭이 버려짐
	await process_frame
	var encounter: EncounterData = load("res://data/encounters/dark/test_east_camp.tres").duplicate()
	encounter.items.assign([load("res://data/items/potion_small.tres"), load("res://data/items/revive_incense.tres")])
	encounter.item_counts = PackedInt32Array([3, 1])
	root.get_node("GameState").selected_encounter = encounter
	change_scene_to_file(BATTLE)
	for i in 4:
		await process_frame
	var scene: Node = current_scene
	var logic: DarkBattleLogic = scene._logic
	scene.set_process(false)  # 시간을 세워 두고 반응만 봄
	var cards: Array[Node] = scene.find_child("Portraits", true, false).get_children()
	var allies: Array = scene._ally_cards.keys()
	var potion: Button = scene.find_child("Item_potion_small", true, false)

	print("[올리기]")
	await _mouse(_center(cards[1]), false)
	scene._refresh()
	_check(scene.hover_ally == allies[1] and scene._ally_tip.visible and scene._ally_tip.text.contains("붙잡기"), "카드에 올림 → 그 동료에 고리 · 재주 설명 (%s)" % scene._ally_tip.text.replace("\n", " / "))
	_check(Rect2(0, 0, 1152, 648).encloses(scene._ally_tip.get_global_rect()), "설명 상자가 화면 안")
	await _mouse(_center(cards[1]))
	_check(not scene.is_aiming() and logic.snatches == 0, "평소에 누름 → 아무 일도 없음")

	print("[물약]")
	for unit: DarkUnit in allies:
		unit.hp = 40
	allies[0].hp = 20
	await _mouse(_center(potion))
	_check(scene.is_ally_aim() and scene._hint_text().contains("동료를 클릭"), "물약 → 동료 고르기 (%s)" % scene._hint_text())
	await _mouse(_center(cards[2]))
	_check(allies[2].hp > 40 and allies[0].hp == 20 and not scene.is_aiming(), "카드를 누름 → 그 동료에게 (HP %d)" % allies[2].hp)
	logic.item_cd = 0.0
	await _mouse(_center(potion))
	await _mouse(scene.stage_to_screen(allies[1].pos))
	_check(allies[1].hp > 40 and not scene.is_aiming(), "무대 위의 동료를 눌러도 됨 (HP %d)" % allies[1].hp)
	logic.item_cd = 0.0
	await _mouse(_center(potion))
	await _mouse(_center(potion))
	_check(allies[0].hp > 20 and not scene.is_aiming(), "한 번 더 누름 → 가장 다친 동료에게 (HP %d)" % allies[0].hp)

	print("[되살림 향]")
	logic.item_cd = 0.0
	allies[0].hp = 0
	allies[1].hp = 0
	await _mouse(_center(scene.find_child("Item_revive_incense", true, false)))
	_check(scene.can_pick(allies[0]) and scene.can_pick(allies[1]) and not scene.can_pick(allies[2]), "쓰러진 동료만 고를 수 있음")
	await _mouse(_center(cards[1]))
	_check(allies[1].hp > 0 and allies[0].hp <= 0, "고른 동료가 일어섬")

	print("[서약의 잔]")
	var oath: SkillData = load("res://data/skills/dh_oath.tres")
	logic.lord_skills[2] = oath
	logic.carried_blood = 3
	allies[1].hp = 100
	allies[2].hp = 90
	scene._press_skill(2)
	_check(scene._aim == oath and scene.is_ally_aim() and scene.time_scale() < 1.0, "조준 → 동료 고르기 (시간 느려짐)")
	await _mouse(_center(cards[2]))
	_check(allies[2].hp < 90 and allies[1].hp == 100 and scene._aim == null, "고른 동료가 피를 냄 (HP %d · 지닌 피 %d)" % [allies[2].hp, logic.carried_blood])
	logic.skill_cd.clear()
	allies[2].hp = 90
	scene._press_skill(2)
	scene._press_skill(2)
	_check(allies[1].hp < 100 and allies[2].hp == 90 and scene._aim == null, "한 번 더 누름 → HP가 가장 많은 동료")
	logic.skill_cd.clear()
	scene._press_skill(2)
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	root.push_input(esc)
	await process_frame
	_check(not scene.is_aiming(), "Esc → 고르기 취소")
	print("실패 %d" % _failures)
	quit(1 if _failures > 0 else 0)
