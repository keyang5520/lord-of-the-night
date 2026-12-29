class_name PrisonSide
extends RefCounted
## 오른쪽 창: 지하 감옥


## 지하 감옥 (dungeon.md 2장): 포로 카드 + 하루 행동 하나
static func prison_view(scene: TerritoryScene) -> void:
	var castle: CastleLogic = scene.terr.castle
	scene.side_label("지하 감옥 (%d/%d칸)" % [castle.prisoners.size(), castle.prison_cells()], 20)
	scene.side_label("밤에 제압한 인간형 적이 포로로 와요. 포로도 식량 %.1f을 먹고, 가끔 탈옥해요. 포로 1명당 하루 한 가지." % scene.terr.rules.food_per_prisoner, 12)
	if scene.last_result != "":
		scene.side_label(scene.last_result, 13)
	# C-022: 심문실 증축은 없앰 (뱀파이어 건물)
	if castle.prisoners.is_empty():
		scene.side_label("비어 있어요. 밤에 인간형 적을 「제압」하면 데려와요.", 13)
	for p in castle.prisoners:
		scene.side_label("%s · 건강 %d · 심문 %d/%d%s" % [p.name, p.health, p.interrogations, scene.terr.rules.interrogations, " · 오늘 함" if p.acted_day == scene.terr.day else ""], 14)
		var row := HFlowContainer.new()
		for action: String in CastleLogic.PRISONER_ACTIONS:
			var reason: String = castle.prisoner_block_reason(p.id, action)
			var button := Button.new()
			button.text = CastleLogic.PRISONER_ACTIONS[action]
			button.tooltip_text = _prisoner_tip(scene, action, p) + ("\n못 함: " + reason if reason != "" else "")
			button.disabled = reason != "" or scene.day_done
			var id: int = p.id
			var who: String = String(p.name)
			button.pressed.connect(func() -> void:
				var run_it: Callable = func() -> void:
					scene.last_result = castle.prisoner_action(id, action)
					if action == "donate" and not castle.last_drain.is_empty():
						_play_drain(scene, castle.last_drain)
					scene.refresh()
				# 포로가 사라지는 선택은 확인 창 (C-071 ⑤): 팔기 · 처형
				var question: String = {"sell": "포로 %s 상인에게 파시겠습니까?",
					"execute": "포로 %s 처형하시겠습니까?"}.get(action, "")
				if question == "":
					run_it.call()
				else:
					ConfirmBox.ask(question % (who + ConfirmBox.obj(who)), [_prisoner_tip(scene, action, castle.prisoner_by_id(id))], run_it))
			row.add_child(button)
		scene.side_box.add_child(row)
	scene.back_to_castle()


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
			return "피 +%d, 건강 −%d" % [r.prisoner_donate_blood, r.prisoner_donate_health] + ("\n이번에 뽑으면 죽어요" if int(p.health) <= r.prisoner_donate_health else "")
		"persuade":
			return "성공하면 영지민이 됨 (지금 확률 %d%%: 기본 %d%%, 공포 %s면 +10%%p, 심문실 +%d%%, 교회 포로는 핏빛 예배당 +%d%%)" % [
				roundi(scene.terr.castle.persuade_chance(p) * 100), roundi(r.persuade_base * 100), FearText.stage_range(r, -1), roundi(r.interrogation_persuade * 100), roundi(r.chapel_persuade * 100)]
		"keep":
			return "아무것도 안 함 (탈옥 확률이 줄어듦)"
		"sell":
			return "장날(상점이 있을 때)에 상인에게 팖"
		"execute":
			return "피 +%d, %s, 신앙형 동료 충성 %d" % [r.execute_blood, FearText.gauge(-r.scale_execute), r.faith_execute_loyalty]
	return ""
