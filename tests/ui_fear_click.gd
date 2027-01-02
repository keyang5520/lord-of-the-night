extends SceneTree
## 공포 값이 영지 위 줄과 밤 지도에 보이고, 재료를 펴도 위 줄이 화면을 안 넘치고, 결산 창이 새 이름을 알아봄
## 실행: 콘솔 exe --headless --path . --script res://tests/ui_fear_click.gd   (화면 찍기: -- shot=폴더, --headless 없이)

var _failures: int = 0
var _shot: String = ""


func _initialize() -> void:
	create_timer(60.0, true, false, true).timeout.connect(func() -> void:
		print("  FAIL 시간 초과")
		quit(2))
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _frames(n: int = 5) -> void:
	for i in n:
		await process_frame


func _find(id: String) -> Control:
	return current_scene.find_child(id, true, false) as Control


func _snap(id: String) -> void:
	if _shot != "":
		await _frames()
		root.get_texture().get_image().save_png("%s/%s.png" % [_shot, id])


func _run() -> void:
	root.size = Vector2i(1152, 648)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("shot="):
			_shot = arg.trim_prefix("shot=")
	var gs: Node = root.get_node("GameState")
	gs.start_test_run("res://data/run/test_mid_day6.json")
	var run: RunState = gs.run
	var t: TerritoryLogic = run.territory
	t.guide_on = false
	t.rule_scale = -34
	t.scale_ledger.clear()
	t.add_scale(-6, "처형")
	run.last_night = {"rested": false, "gained": {}, "dawn_loss": false, "prisoners": [], "joined": [], "notes": [], "night_work": [t.scale_line()]}
	t.wages.pending = true
	run.dawn_pending = true
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _frames(14)
	var row: Control = _find("LedgerScale")
	_check(row != null and (row.find_child("Value", true, false) as Label).text == "+40" and (row.find_child("Change", true, false) as Label).text == "▲6" and row.tooltip_text.contains("처형 +6"), "결산: 공포 +40 ▲6 · 내역 툴팁")
	await _snap("ledger")
	current_scene.report_box.visible = false
	t.gold = 98765
	for key: String in ["wood", "stone", "iron_ore", "steel"]:
		t.gain(key, 999)
	for open: bool in [false, true]:
		current_scene.set_pref("materials_open", open)
		current_scene.refresh()
		await _frames()
		var chip: Control = _find("FearChip")
		_check(chip != null and chip.is_visible_in_tree() == not open and (chip.get_meta("value") as Label).text == "공포 +40" and chip.tooltip_text.begins_with("공포 +40"), "영지 위 줄 「공포 +40」, 재료를 펴면 잠깐 숨음 (폄 %s)" % open)
		var clock: Rect2 = current_scene.hud.time_panel.get_global_rect()
		var bar: Rect2 = current_scene.hud.res_strip.get_global_rect()
		_check(clock.end.x <= 1152.5 and not clock.intersects(bar), "위 줄이 시계를 안 밀어냄 (자원 %s · 시계 %s)" % [bar, clock])
		await _snap("town_%s" % open)
	current_scene.set_pref("materials_open", false)
	run.dawn_pending = false
	change_scene_to_file(gs.NIGHT_MAP_SCENE)
	await _frames(14)
	var gauge: Control = _find("ScaleRow")
	_check(gauge != null and gauge.is_visible_in_tree() and (_find("ScaleLabel") as Label).text == "+40", "밤 지도 영주 판에도 +40")
	_check(not _find("LordCard").get_global_rect().intersects(_find("ClockPill").get_global_rect()), "시계 판과 안 겹침")
	await _snap("night")
	print("실패 %d" % _failures)
	quit(1 if _failures > 0 else 0)
