class_name CoreScene
extends AuditScene
## 서약한 동료가 낮에 전용 재료의 자리를 알려 주는 짧은 대화 (CoreHunt). 심부름 (ErrandScene)과 같은 틀.


static func todos(scene: TerritoryScene, box: Container) -> void:
	var named: String = CoreHunt.teller(scene.the_run)
	if named != "":
		TodoSide.todo_row(scene, box, "CoreTodo", String(CoreHunt.ROWS[named].todo), "듣기", CozyTheme.GRAPE, func() -> void: open(scene),
			"%s의 전용 아이템 재료가 어디 있는지 알려 줍니다. 들으면 밤 지도에 표시됩니다" % ExclusiveData.of_owner(named).owner_name)


static func open(scene: TerritoryScene) -> void:
	var named: String = CoreHunt.teller(scene.the_run)
	if named == "" or not scene.calm() or scene.day_done:
		return
	scene.play_map_scene(CoreScene.new(scene, scene.terr).build(named), func() -> void:
		scene.add_event(CoreHunt.tell(scene.the_run, named))
		scene.refresh())


func build(named: String) -> CutsceneData:
	var steps: Array = []
	for l: Array in CoreHunt.ROWS[named].lines:
		steps.append(_say(String(l[0]), String(l[1]), String(l[2])))
	var id: String = String(CoreHunt.ROWS[named].hidden)
	steps.append(_say("", "밤 지도에 「%s」%s 표시했습니다. 지키는 것이 있습니다." % [NightMapLogic.HIDDEN[id].name, BattleTypes.josa(String(NightMapLogic.HIDDEN[id].name), "을", "를").trim_prefix(String(NightMapLogic.HIDDEN[id].name))]))
	steps.append({"do": "caption", "text": ""})
	return _data(steps)
