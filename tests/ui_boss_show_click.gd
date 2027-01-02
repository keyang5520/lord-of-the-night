extends SceneTree
## 보스전 연출 (BossShow): 등장은 전투를 안 멈추고 누르면 끝남 · HP 절반과 25%에서 단계 · 음악의 층 · 마무리 뒤 결과 창 · 보스가 없으면 없음.
## 실행: Godot --headless --path . --script res://tests/ui_boss_show_click.gd   (화면 찍기: --headless 없이 -- shot=폴더)

var _failures: int = 0
var _shot: String = ""


func _initialize() -> void:
	create_timer(60.0, true, false, true).timeout.connect(func() -> void:
		print("FAIL 시간 초과")
		quit(2))
	_run.call_deferred()


func _check(ok: bool, text: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", text])
	if not ok:
		_failures += 1


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _snap(shot_name: String) -> void:
	if _shot == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [_shot, shot_name])


func _unit(unit_name: String, id: String, hp: int, lord: bool = false) -> UnitData:
	var d := UnitData.new()
	d.display_name = unit_name
	d.id = id
	d.max_hp = hp
	d.attack = 6
	d.beat = 2.0
	d.is_lord = lord
	var basic := SkillData.new()
	basic.is_basic_attack = true
	d.basic_attack = basic
	return d


func _open(foes: String, stage: String, kind: String) -> DarkBattleScene:
	var enc := EncounterData.new()
	var party: Array[UnitData] = [_unit("미라벨", "lord", 900, true)]
	for id: String in ["h_bram", "h_brann", "h_kas", "h_sera"]:
		party.append(_unit(String(Vows.NAMES[id]), id, 500))
	enc.party = party
	enc.party_cards = PackedStringArray(["dh_veil|dh_snuff|dh_stroke|dh_bless"])
	var list: Array[UnitData] = []
	for id: String in foes.split("|"):
		list.append(load("res://data/enemies/%s.tres" % id))
	enc.enemies = list
	enc.stage = stage
	enc.dark_kind = kind
	enc.title = "보스전"
	enc.carried_blood = 9
	enc.gimmicks = true
	enc.rules = load("res://data/battle/rules.tres")
	root.get_node("GameState").selected_encounter = enc
	change_scene_to_file("res://scenes/battle/dark_battle.tscn")
	await process_frame
	await process_frame
	await process_frame
	return current_scene as DarkBattleScene


func _run() -> void:
	root.size = Vector2i(1152, 648)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("shot="):
			_shot = a.trim_prefix("shot=")
	BossShow.force = true
	print("[보스 없는 전투]")
	var plain: DarkBattleScene = await _open("wolf|wolf", "west_boss_01", "strong")
	_check(plain.boss_show == null and BattleMusic.mix(plain.battle, false) == {"strong": 1.0}, "연출도 보스 곡도 없음")
	for who: Array in [["ash_fang|wolf", "west_boss_01", "strong"], ["checkpoint_captain|road_patrol", "east_boss_01", "strong"], ["gold_tooth_varg|bandit", "east_boss_01", "strong"], ["baron|road_patrol", "finale_lamp", "finale"]]:
		await _fight(who[0], who[1], who[2])
	BossShow.force = false
	quit(1 if _failures > 0 else 0)


func _fight(foes: String, stage: String, kind: String) -> void:
	print("[%s]" % foes)
	var s: DarkBattleScene = await _open(foes, stage, kind)
	var show: BossShow = s.boss_show
	var boss: DarkUnit = show.boss
	_check(boss != null and show.intro_left > 0.0 and s.stage_view.fx.sfx.played.has("boss_enter"), "등장과 등장 소리")
	var before: float = s.battle.time
	await _wait(0.9)
	_check(s.battle.time == before and s.stage_view.scale.x > 1.0, "등장하는 동안 전투는 기다림 · 보스 쪽으로 확대")
	_check(s.stage_view.fx.sfx.played.has(String(show.look.cry)), "보스마다 다른 소리")
	await _snap(boss.data.id + "_1")
	var key := InputEventKey.new()
	key.keycode = KEY_F5
	key.pressed = true
	root.push_input(key)
	_check(show.intro_left <= 0.0 and s.stage_view.scale == Vector2.ONE, "아무 키나 누르면 바로 끝나고 배율이 돌아옴")
	if s.gimmick_view != null:
		await process_frame
		_check(s.gimmick_view.drop > 0.0, "장치 안내가 HP 막대를 비켜 내려감")
	var calm: Dictionary = BattleMusic.mix(s.battle, false, show.heat())
	boss.hp = floori(boss.data.max_hp * 0.5)
	await process_frame
	await process_frame
	s._banner("알림 한 줄", DarkHud.RED, 0.2)
	await process_frame
	await process_frame
	var tops: Array[Control] = [s.foe_line, s.dawn_bar, s.witness, s._hint, s._banner_label]
	for button: Control in s._orders.get_children() + s._tools.get_children():
		tops.append(button)
	if s.gimmick_view != null:
		tops.append_array(s.gimmick_view.lines())
	tops.assign(tops.filter(func(c: Control) -> bool: return c.visible))
	var boxes: Array[Rect2] = [Rect2((1152.0 - BossShow.BAR_W * DarkHud.U) / 2.0, BossShow.BAR_Y, BossShow.BAR_W * DarkHud.U, 37.5)]
	for c in tops:
		boxes.append(c.get_global_rect())
	var crossed: int = 0
	for i in boxes.size():
		for k in range(i + 1, boxes.size()):
			crossed += int(boxes[i].intersects(boxes[k]))
	_check(crossed == 0, "위쪽 칸 · HP 막대 · 글이 서로 안 겹침 (겹친 짝 %d)" % crossed)
	_check(show.stage == 1 and s.stage_view.fx.sfx.played.get("boss_phase", 0) == 1, "절반: 둘째 단계")
	await _wait(0.4)
	await _snap(boss.data.id + "_2")
	boss.hp = floori(boss.data.max_hp * 0.25)
	await process_frame
	await process_frame
	_check(show.stage == 2, "25%: 마지막 단계")
	var hot: Dictionary = BattleMusic.mix(s.battle, false, show.heat())
	var layer: String = "finale_hot" if kind == "finale" else "boss_hot"
	_check(float(hot[layer]) > float(calm[layer]) and hot.has("finale" if kind == "finale" else "boss"), "음악의 층이 커짐")
	boss.hp = boss.data.max_hp
	await process_frame
	_check(show.stage == 2, "회복해도 단계는 되돌아가지 않음")
	for u: DarkUnit in s.battle.stage_units:
		if not u.is_ally():
			s.battle.damage(u, 99999, null, {"snatch": true})
			s.battle.damage(u, 99999, null, {"snatch": true})  # 송곳니는 절반에서 한 번 멈춤
	for i in 30:
		if s.over:
			break
		await process_frame
	_check(s.over and show.end_t >= 0.0 and s.find_child("ResultOk", true, false) == null and show.slow() < 1.0, "쓰러뜨리면 느려지고 결과 창은 아직")
	await _wait(1.0)
	await _snap(boss.data.id + "_3")
	root.push_input(key)
	await process_frame
	_check(s.find_child("ResultPanel", true, false) != null and s.stage_view.scale == Vector2.ONE, "누르면 결과 창")
