extends SceneTree
## 적의 고유 기술 연출 (FoeArtView): 기술마다 예고 → 터짐 → 끊김이 그려지고 소리가 남 · 여러 조각은 하나씩 사라짐 · 전투 규칙은 안 건드림 · 설정을 끄면 안 떨림.
## 전투가 기술을 쓸 때까지 기다리지 않고 처리 함수를 직접 부름. 실행: Godot --headless --path . --script res://tests/ui_foe_art_click.gd

var _failures: int = 0


func _initialize() -> void:
	create_timer(50.0, true, false, true).timeout.connect(func() -> void:
		print("FAIL 시간 초과")
		quit(2))
	_run.call_deferred()


func _check(ok: bool, text: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", text])
	if not ok:
		_failures += 1


func _area(art: String, unit: DarkUnit) -> Dictionary:
	match art:
		"moon_howl":
			return {"shape": "line", "lines": [[Vector2(880, 120), Vector2(20, 180)], [Vector2(880, 250), Vector2(20, 250)], [Vector2(880, 380), Vector2(20, 320)]], "width": 60.0, "step": 0.1}
		"fire_rain":
			return {"shape": "spots", "spots": [Vector2(200, 120), Vector2(330, 300), Vector2(450, 180), Vector2(560, 360), Vector2(260, 400)], "radius": 60.0, "step": 0.1}
		"lamp_sweep":
			return {"shape": "sweep", "from": 850.0, "to": 50.0, "width": 60.0, "seconds": 0.5}
		"silver_cross":
			return {"shape": "cross", "at": Vector2(400, 250), "size": 170.0, "width": 60.0}
		"gold_burst", "quake", "새 기술":
			return {"shape": "circle", "at": Vector2(400, 250), "radius": 130.0}
		"mend":
			return {"shape": "target", "unit": unit}
	return {"shape": "line", "lines": [[unit.pos, Vector2(200, 250)]], "width": 40.0, "step": 0.0}


func _run() -> void:
	root.size = Vector2i(1152, 648)
	var enc: EncounterData = load("res://data/encounters/dark/test_party5.tres")
	root.get_node("GameState").selected_encounter = enc
	change_scene_to_file("res://scenes/battle/dark_battle.tscn")
	for i in 4:
		await process_frame
	var s: DarkBattleScene = current_scene as DarkBattleScene
	s.paused = true
	var view: DarkStageView = s.stage_view
	var arts: FoeArtView = view.arts
	var played: Dictionary = view.fx.sfx.played
	var foe: DarkUnit = null
	for u: DarkUnit in s.battle.stage_units:
		if not u.is_ally() and u.on_stage():
			foe = u
	var hp: int = foe.hp
	var hits: Array[DarkUnit] = []
	for art: String in FoeArtView.SOUNDS.keys() + ["새 기술"]:  # 표에 없는 기술도 그려짐
		var row: Array = FoeArtView.SOUNDS.get(art, FoeArtView.SOUND_OTHER)
		var area: Dictionary = _area(art, foe)
		var count: int = 5 if art == "fire_rain" else (3 if art == "moon_howl" else 1)
		var before: int = int(played.get(row[0], 0))
		arts.on_started(foe, art, area, 1.0)
		_check(arts.casting(foe) and int(played.get(row[0], 0)) == before + 1, "%s: 예고와 소리" % art)
		for k in 3:
			arts.advance(0.3)
			await process_frame
		before = int(played.get(row[3], 0))
		for i in count:
			if count > 1:
				_check(arts.casting(foe), "%s: %d번째가 터지기 전까지 남은 자리는 그대로" % [art, i + 1])
			var now: Dictionary = area.duplicate()
			now["index"] = i
			arts.on_fired(foe, art, now, hits)
			arts.advance(0.1)
			await process_frame
		_check(not arts.casting(foe) and int(played.get(row[3], 0)) == before + count, "%s: 터짐 %d번 · 예고는 사라짐" % [art, count])
		arts.on_started(foe, art, area, 1.0)
		arts.advance(0.5)
		before = int(played.get("art_break", 0))
		var floats: int = s.skill_fx.size()
		arts.on_broken(foe, art)
		arts.on_broken(foe, art)  # 두 번 불려도 한 번만
		await process_frame
		_check(not arts.casting(foe) and int(played.get("art_break", 0)) == before + 1 and s.skill_fx.size() == floats + 1, "%s: 끊김 한 번" % art)
	var beam: Dictionary = _area("lamp_sweep", foe)
	beam["index"] = 0
	arts.on_started(foe, "lamp_sweep", beam, 1.0)
	arts.on_fired(foe, "lamp_sweep", beam, hits)
	var breaks: int = int(played.get("art_break", 0))
	arts.on_broken(foe, "lamp_sweep")
	_check(int(played.get("art_break", 0)) == breaks + 1, "쓸고 지나가던 빛기둥도 도중에 끊김")
	for pair: Array in [["art_started", arts.on_started], ["art_fired", arts.on_fired], ["art_broken", arts.on_broken]]:
		_check(s.battle.is_connected(pair[0], pair[1]), "전투의 %s에 이어져 있음" % pair[0])
	arts.on_started(foe, "quake", _area("quake", foe), 1.0)
	arts.advance(4.0)
	_check(not arts.casting(foe), "터짐도 끊김도 안 온 예고는 저절로 치움")
	var shaking: bool = GameSettings.now.fx_shake
	GameSettings.now.fx_shake = false
	view.fx.shake(4.0, 1.0)
	_check(view.fx.shake_offset() == Vector2.ZERO, "「화면 흔들림」을 끄면 안 떨림")
	GameSettings.now.fx_shake = shaking
	_check(foe.hp == hp, "연출은 HP를 안 건드림")
	quit(1 if _failures > 0 else 0)
