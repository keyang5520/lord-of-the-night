extends SceneTree
## 출발 준비 화면 (screens.md ①): 모든 고르기가 있고, [출발]이 굴리지 않아도 늘 보이고, 잘리는 것이 없음. 진짜 클릭으로
## 실행: 콘솔 exe --headless --path . --script res://tests/ui_dusk_click.gd   (화면 찍기: -- shot=폴더, --headless 없이)

const DUSK: String = "res://scenes/ui/dusk.tscn"
const SIZES: Array[Vector2i] = [Vector2i(1152, 648), Vector2i(1280, 800), Vector2i(1920, 1080)]
var _failures: int = 0
var _shot: String = ""
var run: RunState


func _initialize() -> void:
	create_timer(60.0, true, false, true).timeout.connect(func() -> void:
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


func _find(id: String) -> Control:
	return current_scene.find_child(id, true, false) as Control


func _press(id: String) -> void:
	var node: Control = _find(id)
	if node == null:
		_check(false, "%s 없음" % id)
		return
	var box: Node = node.get_parent()
	while box != null and not box is ScrollContainer:
		box = box.get_parent()
	if box != null:
		(box as ScrollContainer).ensure_control_visible(node)
		await _frames(2)
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = node.get_global_rect().get_center()
		e.global_position = e.position
		root.push_input(e)
		await process_frame
	await _frames()


func _snap(id: String) -> void:
	if _shot != "":
		await _frames(4)
		root.get_texture().get_image().save_png("%s/%s.png" % [_shot, id])


## 단추가 굴리지 않고 화면 안에 다 보이고, 아래 띠의 것끼리 안 겹치고, 옆으로 잘리는 것이 없음
func _check_fits(where: String, main: Array[String] = ["Depart", "Close"]) -> void:
	var view: Rect2 = current_scene.get_viewport_rect()
	var foot: Array[Rect2] = [_find("CarryRow").get_global_rect()]
	var bad: Array[String] = []
	for id in main:
		foot.append(_find(id).get_global_rect())
	for i in foot.size():
		if not view.encloses(foot[i]):
			bad.append("아래 띠 %d 화면 밖 %s" % [i, foot[i]])
		for k in range(i + 1, foot.size()):
			if foot[i].intersects(foot[k]):
				bad.append("아래 띠 %d · %d 겹침" % [i, k])
	for b: Control in current_scene.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and (b.get_global_rect().end.x > view.end.x + 0.5 or b.get_global_rect().position.x < -0.5):
			bad.append("%s 옆으로 잘림" % b.name)
	_check(bad.is_empty(), "%s: [출발]이 늘 보이고 안 겹침 %s" % [where, bad])


func _run() -> void:
	root.size = SIZES[0]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shot="):
			_shot = arg.trim_prefix("shot=")
	var gs: Node = root.get_node("GameState")
	gs.start_test_run("res://data/run/test_mid_day6.json")
	run = gs.run
	run.territory.guide_on = false
	gs.prep_from_territory = true
	change_scene_to_file(DUSK)
	await _frames(8)
	print("[한눈에]")
	for id: String in ["PartyPicker", "PartySlots", "Trinket_lord", "LordSkills", "CarryRow", "CarryLess", "CarryCount", "CarryMore", "Depart", "Close", "DuskTab_edict"]:
		_check(_find(id) != null and _find(id).is_visible_in_tree(), "%s가 있음" % id)
	for size in SIZES:
		root.size = size
		await _frames(4)
		_check_fits("창 %s" % size)
		await _snap("dusk_%d" % size.x)
	root.size = SIZES[0]
	await _frames(4)

	print("[고르기]")
	var was: int = run.carry_pick
	await _press("CarryMore")
	_check(run.carry_pick == was + 1 and (_find("CarryCount") as Label).text.begins_with("%d /" % run.carry_pick), "지닌 피 [+] → %d" % run.carry_pick)
	await _press("CarryLess")
	_check(run.carry_pick == was, "[−] → 되돌림")
	var mate: String = run.hunter_party_ids()[0]
	var stance: int = run.stance_of(mate)
	await _press("Stance_" + mate)
	_check(run.stance_of(mate) != stance, "성향 단추 → 바뀜")
	var skill: String = run.training.lord_equipped()[0]
	await _press("LordSkill_" + skill)
	_check(not run.training.lord_equipped().has(skill), "켜 둔 스킬을 누르면 꺼짐")
	await _press("LordSkill_" + skill)
	_check(run.training.lord_equipped().has(skill), "다시 누르면 켜짐")
	await _press("PartySlot_" + mate)
	_check(not run.hunter_party_ids().has(mate) and _find("PartyCard_" + mate) != null, "파티 칸을 누르면 빠지고 아래 카드로")
	_check_fits("카드 줄이 생겨도")
	await _snap("dusk_card")
	await _press("DuskTab_edict")
	_check(_find("EdictSlots").is_visible_in_tree() and not _find("PartyPicker").is_visible_in_tree(), "[칙령 제단] 탭")
	_check_fits("칙령 제단")
	await _snap("dusk_edict")
	await _press("DuskTab_party")

	print("[붐비는 저녁: 출전 위치 · 위협]")
	for at: String in (load(RunState.FRONTIER_MAP) as NightMapData).sites_by_role("base"):
		run.field_flags[Flags.BASE_OPEN + at] = true
	current_scene._refresh()
	await _frames(4)
	_check(_find("Deploy") != null and run.deploy_options().size() > 4, "열린 거점이 있으면 출전 위치 단추")
	_check_fits("출전 위치 %d곳" % run.deploy_options().size())
	await _snap("dusk_deploy")
	var base: String = String(run.deploy_options()[1].id)
	await _press("Deploy_" + base)
	_check(run.deploy_site == base, "거점을 누르면 거기서 시작")

	print("[교단의 진격]")
	run.territory.secret.hunters_tonight = true
	change_scene_to_file(DUSK)
	await _frames(8)
	for id: String in ["Defend", "HuntAnyway", "Prep_barrier", "Prep_donation", "Prep_hide", "Prep_trap", "Prep_call_all"]:
		_check(_find(id) != null, "%s가 있음" % id)
	_check_fits("교단의 진격", ["Defend", "HuntAnyway"])
	await _snap("dusk_hunters")

	print("[남작의 선발대]")
	run.territory.secret.hunters_tonight = false
	run.defense.counter = {"day": run.next_night_day(), "realm": "east", "finale": false, "vanguard": true}
	change_scene_to_file(DUSK)
	await _frames(8)
	_check(run.defense.vanguard_tonight() and _find("HuntAnyway") == null and _find("Prep_hide") == null, "[사냥을 나간다] · 「영지민을 숨긴다」 없음")
	_check(["Defend", "Prep_barrier", "Prep_donation", "Prep_trap", "Prep_call_all"].all(func(id: String) -> bool: return _find(id) != null), "[성을 지킨다]와 준비 넷")
	_check(current_scene.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text.contains("못 막으면 끝입니다")), "「못 막으면 끝입니다」")
	_check_fits("남작의 선발대", ["Defend"])
	await _snap("dusk_vanguard")
	gs.end_run()
	print("실패 %d" % _failures)
	quit(1 if _failures > 0 else 0)
