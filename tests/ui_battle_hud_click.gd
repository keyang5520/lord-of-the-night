extends SceneTree
## 전투 화면 칸의 반응 (C-215): 동료 카드에 올리면 고리 · 설명, 물약 · 서약의 잔은 동료를 골라 쓰기 (카드 · 무대 · 한 번 더 누르면 알아서), 평소 클릭은 이름 부르기 (C-223).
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
	var encounter: EncounterData = load("res://tests/fixtures/dark_east_camp.tres").duplicate()
	encounter.party.assign(encounter.party.map(func(u: UnitData) -> UnitData:  # 1막 동료 (★3까지): 부르기는 전투마다 한 번
		var mate: UnitData = u.duplicate()
		mate.star = mini(mate.star, 3)
		return mate))
	encounter.items.assign([load("res://data/items/potion_small.tres"), load("res://data/items/revive_incense.tres")])
	encounter.item_counts = PackedInt32Array([3, 1])
	root.get_node("GameState").selected_encounter = encounter
	change_scene_to_file(BATTLE)
	for i in 4:
		await process_frame
	var scene: Node = current_scene
	var logic: DarkBattleLogic = scene.battle
	scene.set_process(false)  # 시간을 세워 두고 반응만 봄
	var cards: Array[Node] = scene.find_child("Portraits", true, false).get_children()
	var allies: Array = scene.ally_cards.keys()
	var potion: Button = scene.find_child("Item_potion_small", true, false)

	print("[올리기]")
	await _mouse(_center(cards[1]), false)
	scene._refresh()
	_check(scene.hover_ally == allies[1] and scene._ally_tip.visible and scene._ally_tip.text.contains("붙잡기"), "카드에 올림 → 그 동료에 고리 · 재주 설명 (%s)" % scene._ally_tip.text.replace("\n", " / "))
	_check(Rect2(0, 0, 1152, 648).encloses(scene._ally_tip.get_global_rect()), "설명 상자가 화면 안")
	_check(scene._ally_tip.text.contains("클릭: 이름 부르기 (전투마다 한 번)"), "설명 끝 줄에 이름 부르기")

	print("[이름 부르기 (C-223)]")
	await _mouse(_center(cards[1]))
	_check(logic.calls_left == 1 and scene._toast.text == "달아나는 적이 없어요", "쓸 데가 없으면 이유만 (%s)" % scene._toast.text)
	var runner: DarkUnit = logic.stage_units.filter(func(u: DarkUnit) -> bool: return not u.is_ally() and u.on_stage())[0]
	runner.fleeing = true
	allies[1].talent_cd = 9.0
	scene._advance_hint(1.0)
	scene._refresh()
	_check(scene._hint_ally == allies[1] and float(scene._hint_glow[allies[1]]) == 1.0 and float(scene._hint_glow[allies[0]]) == 0.0 and scene._ally_tip.text.contains("지금 부르면 좋아요: 적이 달아나고 있어요"), "달아나는 적 → 그 카드만 반짝이고 설명에 까닭")
	scene.paused = true
	await _mouse(_center(cards[1]))
	_check(logic.calls_left == 1, "일시정지 중엔 못 부름")
	scene.paused = false
	await _mouse(_center(cards[1]))
	_check(logic.calls_left == 0 and allies[1].grab_target == runner and not scene.is_aiming(), "평소에 누름 → 그 동료의 재주가 바로")
	_check(float(scene._called.get(allies[1], 0.0)) > 0.0, "카드가 떠오름")
	scene._advance_hint(1.0)
	_check(scene._hint_ally == null and float(scene._hint_glow[allies[1]]) == 0.0, "부르고 나면 반짝임이 꺼짐")
	runner.fleeing = false
	allies[1].grab_target = null
	scene._refresh()
	_check(scene._ally_tip.text.contains("이미 불렀어요"), "쓴 뒤 설명 (%s)" % scene._ally_tip.text.replace("\n", " / "))
	logic.calls_left = 1

	print("[물약]")
	for unit: DarkUnit in allies:
		unit.hp = 40
	allies[0].hp = 20
	await _mouse(_center(potion))
	_check(scene.is_ally_aim() and scene._hint_text().contains("동료를 클릭"), "물약 → 동료 고르기 (%s)" % scene._hint_text())
	await _mouse(_center(cards[2]))
	_check(logic.calls_left == 1, "물약을 고르는 중의 클릭은 부르기가 아님")
	_check(allies[2].hp > 40 and allies[0].hp == 20 and not scene.is_aiming(), "카드를 누름 → 그 동료에게 (HP %d)" % allies[2].hp)
	logic.item_cd = 0.0
	await _mouse(_center(potion))
	await _mouse(scene.stage_to_screen(allies[1].pos))
	_check(allies[1].hp > 40 and not scene.is_aiming(), "무대 위의 동료를 눌러도 됨 (HP %d)" % allies[1].hp)
	logic.item_cd = 0.0
	await _mouse(_center(potion))
	await _mouse(_center(potion))
	_check(allies[0].hp > 20 and not scene.is_aiming(), "한 번 더 누름 → 가장 다친 동료에게 (HP %d)" % allies[0].hp)

	logic.item_cd = 0.0
	for item: ItemData in logic.items:
		logic.item_counts[item] = 2
	logic.get_lord().hp = 10
	await _mouse(_center(potion))
	_check(scene.can_pick_lord() and scene._hint_text().contains("영주나 동료를"), "영주도 고를 수 있음 (C-263, %s)" % scene._hint_text())
	await _mouse(_center(scene.find_child("LordHpBar", true, false)))
	_check(logic.get_lord().hp > 10 and not scene.is_aiming(), "영주 HP 판을 누름 → 영주에게 (HP %d)" % logic.get_lord().hp)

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
	_check(scene.aim == oath and scene.is_ally_aim() and scene.time_scale() < 1.0, "조준 → 동료 고르기 (시간 느려짐)")
	await _mouse(_center(cards[2]))
	_check(allies[2].hp < 90 and allies[1].hp == 100 and scene.aim == null, "고른 동료가 피를 냄 (HP %d · 지닌 피 %d)" % [allies[2].hp, logic.carried_blood])
	logic.skill_cd.clear()
	allies[2].hp = 90
	scene._press_skill(2)
	scene._press_skill(2)
	_check(allies[1].hp < 100 and allies[2].hp == 90 and scene.aim == null, "한 번 더 누름 → HP가 가장 많은 동료")
	logic.skill_cd.clear()
	scene._press_skill(2)
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	root.push_input(esc)
	await process_frame
	_check(not scene.is_aiming(), "Esc → 고르기 취소")

	print("[인물 그림 (C-225)]")
	var view: Node = scene.stage_view  # 타입을 적으면 오토로드보다 먼저 컴파일돼 실패함
	_check(view.actor(allies[1]) == null, "그림이 없는 동료는 동그라미")
	for n: String in ["하겐", "브란", "세라", "카스", "엘린"]:
		allies[1].data = allies[1].data.duplicate()
		allies[1].data.display_name = n
		view._actors.clear()
		_check(view.actor(allies[1]) != null and view.actor(allies[1]).tex.get_size() == Vector2(144 * 7, 116 * 10), "%s: 그림 있음" % n)
	var foe: DarkUnit = logic.stage_units.filter(func(u: DarkUnit) -> bool: return not u.is_ally() and u.entered and u.hp > 0)[0]
	print("[적 그림 (C-229)]")
	var it: RefCounted = view.actor(foe)
	_check(it != null and it.face == -1 and it.source(false).size == it.cell, "적도 그림 (왼쪽을 봄)")
	view.advance(0.02)
	_check(scene.enemy_at(foe.pos) != null, "발밑을 누르면 그 적")
	var chest: Vector2 = view.to_stage(view.foot_of(it.shown) - Vector2(0, it.tall * 0.8) * view.dot() * view.HERO_DOT)
	_check(scene.enemy_at(chest) != null, "머리께를 눌러도 적")
	print("[겹치면 비켜 그리기 (C-229)]")
	var foes: Array = logic.stage_units.filter(func(u: DarkUnit) -> bool: return not u.is_ally() and u.on_stage())
	var before: Array = foes.map(func(u: DarkUnit) -> Vector2: return u.pos)
	for i in foes.size():  # 한곳에 몰림
		foes[i].pos = Vector2(600 + i * 6, 250 + i * 4)
	for i in 60:
		view.advance(0.05)
	var closest: float = INF
	for i in foes.size():
		_check(foes[i].pos == Vector2(600 + i * 6, 250 + i * 4) and (view.seat(foes[i]) - foes[i].pos).abs().x <= view.ASIDE_MOST.x + 0.1, "규칙의 자리는 그대로, 조금만 비킴 (%s)" % (view.seat(foes[i]) - foes[i].pos).round())
		for k in range(i + 1, foes.size()):
			closest = minf(closest, view.seat(foes[i]).distance_to(view.seat(foes[k])))
	_check(foes.size() < 2 or closest > 14.0, "보이는 자리는 서로 떨어짐 (%.0f)" % closest)
	for u: DarkUnit in foes:
		_check(scene.enemy_at(view.seat(u)) == u, "비켜 그린 발밑을 누르면 그 적")
	print("[뜨는 숫자]")
	scene.skill_fx.clear()
	for i in 6:
		scene.show_float(view.over_head(foes[0]), "-%d" % (10 + i), Color.WHITE, 1.0)
	var boxes: Array = scene.skill_fx.map(func(f: Dictionary) -> Rect2: return view.float_box(f))
	var crossed: int = 0
	for i in boxes.size():
		for k in range(i + 1, boxes.size()):
			crossed += int((boxes[i] as Rect2).intersects(boxes[k]))
	_check(boxes.size() == 6 and crossed == 0, "한 자리에 여섯이 떠도 흩어짐 (겹친 짝 %d)" % crossed)
	scene.skill_fx.clear()
	print("[이름 · HP 바 (C-223)]")
	scene.mouse_on = false
	view._pointed = null
	var plain: DarkUnit = foes.filter(func(u: DarkUnit) -> bool: return not u.data.is_boss and u.role == DarkTypes.Role.FIGHTER)[0]
	var was: Array = [plain.hp, scene.paused, logic.kind]
	plain.hp = plain.data.max_hp
	_check(not view._name_shown(plain) and not view._hp_shown(plain), "멀쩡한 보통 적: 이름 · HP 바 없음")
	view._pointed = plain
	_check(view._name_shown(plain) and view._hp_shown(plain), "올리면 둘 다")
	view._pointed = null
	plain.hp -= 1
	_check(view._hp_shown(plain) and not view._name_shown(plain), "다치면 HP 바만")
	scene.paused = true
	_check(view._name_shown(plain), "일시정지: 이름 모두")
	scene.paused = false
	logic.kind = "prologue"
	_check(view._name_shown(plain), "서장: 이름 모두")
	logic.kind = was[2]
	scene.paused = was[1]
	plain.hp = was[0]
	for i in foes.size():
		foes[i].pos = before[i]
	view.advance(3.0)
	print("[동료 그림]")
	var who: RefCounted = view.actor(allies[1])
	allies[1].hp = 50
	view.advance(0.02)
	foe.hp = 9999
	foe.data = foe.data.duplicate()
	foe.data.max_hp = 9999
	foe.pos = allies[1].pos + Vector2(-20, 0)
	logic.attack_with(allies[1], allies[1].data.basic_attack, foe)
	_check(who.act == "attack" and who.frame() == 12 and who.face == -1, "때린 순간 = 닿는 장, 적 쪽 (왼쪽)을 봄 (%d번)" % who.frame())
	view.advance(2.0)
	allies[1].hp = 0
	view.advance(1.5)
	_check(who.act == "down" and who.frame() == 34, "쓰러지면 무릎 꿇은 마지막 장")
	allies[1].hp = 50
	view.advance(0.02)
	_check(who.act != "down", "되살아나면 일어섬")
	var hp: int = foe.hp
	logic.snatch_cd = 0.0
	_check(logic.snatch(foe) and foe.hp < hp and view._lord.act == "attack" and view.lord_at().distance_to(view.seat(foe)) < 45.0, "낚아채면 미라벨이 그 적 옆에서 할큄")
	print("실패 %d" % _failures)
	await _test_cards_fit(scene, logic)
	quit(1 if _failures > 0 else 0)


## 동료 1 ~ 5명 × 스킬 칸 4 · 5개 × 창 크기: 카드가 스킬 칸 · 낚아채기 · 아이템 · 서로와 안 겹치고 화면 안 (세라 구출에서 5번 칸을 덮던 것)
func _test_cards_fit(scene: Node, logic: DarkBattleLogic) -> void:
	print("[동료 카드와 스킬 칸]")
	var base: DarkUnit = logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.is_ally())[0]
	var others: Array = logic.stage_units.filter(func(u: DarkUnit) -> bool: return not u.is_ally())
	var skill: SkillData = load("res://data/skills/dh_veil.tres")
	for slots: int in [4, 5]:
		while logic.lord_skills.size() < slots:
			logic.lord_skills.append(skill)
		for node_name: String in ["Skills", "SnatchRing"]:
			scene.find_child(node_name, true, false).free()
		scene._painted.clear()
		scene.skill_buttons.clear()
		scene._build_skills()
		for count: int in range(1, 6):
			for node_name: String in ["Portraits", "AllyTip"]:
				scene.find_child(node_name, true, false).free()
			scene.ally_cards.clear()
			scene._painted.clear()
			logic.stage_units.assign(others)
			for i in count:
				var ally: DarkUnit = DarkUnit.new(base.data, BattleUnit.Team.PLAYER) if i > 0 else base
				logic.stage_units.append(ally)
			scene._build_allies()
			for view: Vector2i in [Vector2i(1152, 648), Vector2i(1280, 720), Vector2i(1280, 800), Vector2i(1920, 1080), Vector2i(2560, 1080)]:
				root.size = view
				await process_frame
				await process_frame
				var cards: Array = scene.find_child("Portraits", true, false).get_children()
				var boxes: Array = cards.map(func(c: Control) -> Rect2: return c.get_global_rect())
				var fixed: Array = scene.skill_buttons.map(func(b: Control) -> Rect2: return b.get_global_rect())
				fixed.append((scene.find_child("SnatchRing", true, false) as Control).get_global_rect())
				var bad: String = ""
				for i in boxes.size():
					if not Rect2(Vector2.ZERO, scene.size).encloses(boxes[i]):
						bad += " 화면 밖 %s" % boxes[i]
					for other: Rect2 in fixed + boxes.slice(i + 1):
						if boxes[i].intersects(other):
							bad += " %s × %s" % [boxes[i], other]
				if bad != "" or (view.x == 1152 and count >= 4):
					_check(bad == "" and boxes.size() == count, "동료 %d · 스킬 %d · %s: 안 겹침 (카드 너비 %d)%s" % [count, slots, view, roundi(boxes[0].size.x), bad])
	root.size = Vector2i(1152, 648)
	await process_frame
