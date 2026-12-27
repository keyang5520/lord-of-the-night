extends SceneTree
## 새 전투 무대 데이터 (C-203 2-1 · 9장): data/battle/stages/*.tres가 모두 읽히고, 적이 빛 안에서 · 동료가 어둠에서 시작하는지.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_dark_stage.gd

const STAGE_DIR: String = "res://data/battle/stages/"
## 적이 일부러 어둠에서 시작하는 무대: 한 획을 바로 써 보게 셋이 한 줄로 (C-267)
const DARK_START: PackedStringArray = ["crypt_ward", "crypt_boss", "pro_stroke"]
const DARK_ENCOUNTER_DIR: String = "res://data/encounters/dark/"

var _failures: int = 0


func _init() -> void:
	_run("무대 틀: 전부 읽힘 · 빛 · 시작 자리", _test_stages)
	_run("stages.csv와 data/battle/stages가 같은 목록", _test_csv)
	_run("규칙 값 · 새 전투 테스트 전투가 읽힘", _test_data)
	print("")
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)


func _run(test_name: String, test: Callable) -> void:
	print("[%s]" % test_name)
	test.call()


func _check(cond: bool, label: String) -> void:
	if cond:
		print("  ok   ", label)
	else:
		_failures += 1
		print("  FAIL ", label)


func _stage_ids() -> PackedStringArray:
	var ids: PackedStringArray = []
	for file_name in DirAccess.get_files_at(STAGE_DIR):
		var clean: String = file_name.trim_suffix(".remap")
		if clean.ends_with(".tres"):
			ids.append(clean.get_basename())
	ids.sort()
	return ids


func _in_light(stage: DarkStageData, p: Vector2) -> bool:
	if stage.moon:  # 달빛: 구름 그림자 (시작 자리) 밖이면 불빛
		var rules: DarkRules = DarkBattleLogic.load_rules()
		for x in stage.cloud_spots:
			if absf(p.x - x) < rules.cloud_width / 2.0:
				return false
		return true
	for i in stage.light_spots.size():
		if p.distance_to(stage.light_spots[i]) < stage.light_radii[i]:
			return true
	return false


func _test_stages() -> void:
	var rules: DarkRules = DarkBattleLogic.load_rules()
	var ids: PackedStringArray = _stage_ids()
	_check(ids.size() >= 1 and ids.has("east_camp_01"), "무대 틀 %d개 (동쪽 야영지 east_camp_01 포함)" % ids.size())
	for id in ids:
		var stage: DarkStageData = DarkStageData.find(id)
		_check(stage != null and stage.id == id and stage.display_name != "", "%s: 읽힘 (%s)" % [id, stage.display_name if stage != null else "?"])
		if stage == null:
			continue
		var all_lit: bool = stage.flags.has("trap_shade") or stage.flags.has("sun")  # 낮 무대 (sun): 온 무대 햇빛 + 그늘  # 사연 무대 (C-203 4-3): 어둠이 거의 없는 달빛 (덫 밑만 그늘)
		var no_light: bool = stage.light_spots.is_empty() and not stage.moon and (not stage.web_spots.is_empty() or stage.flags.has("all_dark"))  # 사연 무대: 빛 없는 거미 숲 (거미줄이 손을 막음)
		_check(stage.light_kinds.size() == stage.light_spots.size() and stage.light_spots.size() == stage.light_radii.size() and (stage.light_spots.size() >= 1 or (stage.moon and stage.cloud_spots.size() >= 1) or all_lit or no_light),
				"%s: 빛 %d개%s (종류 · 자리 · 반지름 수가 같음)" % [id, stage.light_spots.size(), " + 달빛 · 구름 그림자 %d" % stage.cloud_spots.size() if stage.moon else ""])
		var known: bool = true
		for kind in stage.light_kinds:
			known = known and DarkTypes.LIGHT_IDS.has(kind)
		_check(known, "%s: 아는 빛 종류만" % id)
		var enemies_lit: bool = true
		for p in stage.enemy_spots:
			# 시작 자리 흔들림 (± 절반)을 넣어도 빛 안
			enemies_lit = enemies_lit and _in_light(stage, p + Vector2(-rules.spawn_jitter / 2.0, 0)) and _in_light(stage, p + Vector2(0, rules.spawn_jitter / 2.0))
		_check(stage.enemy_spots.size() >= 1 and (enemies_lit or no_light or stage.flags.has("sun") or DARK_START.has(id)), "%s: 적 시작 자리 %d곳이 모두 빛 안" % [id, stage.enemy_spots.size()])
		var allies_dark: bool = true
		for p in stage.ally_spots:
			allies_dark = allies_dark and not _in_light(stage, p) and p.x < rules.stage_width / 2.0
		_check(stage.ally_spots.size() >= 1 and (allies_dark or all_lit), "%s: 동료 시작 자리 %d곳이 모두 왼쪽 어둠" % [id, stage.ally_spots.size()])
		var inside: bool = true
		for p in stage.enemy_spots + stage.ally_spots + stage.light_spots:
			inside = inside and p.x >= 0.0 and p.x <= rules.stage_width and p.y >= 0.0 and p.y <= rules.stage_height
		_check(inside, "%s: 자리가 모두 무대 (%d × %d) 안" % [id, int(rules.stage_width), int(rules.stage_height)])
		_check(stage.enemy_roles.size() == stage.enemy_spots.size() and Array(stage.enemy_roles).all(func(r: String) -> bool: return DarkTypes.ROLE_IDS.has(r)), "%s: 자리마다 역할 칸 (아는 역할만)" % id)
		_check(stage.dawn_side in ["left", "right"], "%s: 새벽이 오는 쪽 %s" % [id, stage.dawn_side])
	var camp: DarkStageData = DarkStageData.find("east_camp_01")
	_check(camp.light_kinds == PackedStringArray(["campfire"]) and camp.light_spots[0] == Vector2(640, 250) and is_equal_approx(camp.light_radii[0], 150.0), "동쪽 야영지: 모닥불 1 (640, 250) 반지름 150 — 시안과 같은 배치")
	_check(camp.enemy_spots.size() >= 5 and camp.ally_spots.size() >= 3 and camp.tracker_spot == Vector2(735, 170), "동쪽 야영지: 적 자리 %d · 동료 자리 %d · 추적자 자리" % [camp.enemy_spots.size(), camp.ally_spots.size()])
	var regions: Dictionary = {}
	for id in ids:
		regions[DarkStageData.find(id).region] = int(regions.get(DarkStageData.find(id).region, 0)) + 1
	_check(int(regions.get("east", 0)) >= 2 and int(regions.get("west", 0)) >= 2 and int(regions.get("any", 0)) >= 1, "무대 틀: 동 %d · 서 %d · 남 · 북 임시 %d" % [int(regions.get("east", 0)), int(regions.get("west", 0)), int(regions.get("any", 0))])
	_check(DarkStageData.find("west_wood_01").moon and DarkStageData.find("west_wood_01").light_text() == "달빛과 구름 그림자", "서쪽 틀은 달빛 + 구름 그림자")
	_check(DarkStageData.find(DarkStageData.pick("east", "bandit", 3)).region == "east" and DarkStageData.find(DarkStageData.pick("west", "beast", 1)).region == "west"
			and DarkStageData.find(DarkStageData.pick("south", "ruin", 0)).region == "south" and DarkStageData.find(DarkStageData.pick("north", "beast", 0)).region == "north", "자리에 맞는 틀 고르기: 동 → 동 · 서 → 서 · 남 → 남 · 북 → 북 (단계 4)")
	_check(DarkStageData.find(DarkStageData.pick("east", "patrol", 0)).site == "road" and DarkStageData.pick("east", "bandit", 7) == DarkStageData.pick("east", "bandit", 7), "핀 종류가 맞는 틀을 먼저 (순찰대 → 길목) · 같은 씨앗 = 같은 틀")
	_check(not DarkStageData.pick("east", "bandit", 0).begins_with("test_"), "테스트 판 틀은 밤 지도에서 안 뽑힘")
	_check(DarkStageData.find("없는_무대") == null and DarkStageData.fallback().light_spots.size() == 1, "없는 id는 null · 안전망 무대는 모닥불 1")


func _test_csv() -> void:
	var file := FileAccess.open("res://docs/data/stages.csv", FileAccess.READ)
	_check(file != null, "docs/data/stages.csv가 있음")
	if file == null:
		return
	var header: PackedStringArray = file.get_csv_line()
	var csv_ids: PackedStringArray = []
	while not file.eof_reached():
		var line: PackedStringArray = file.get_csv_line()
		if line.size() >= header.size():
			csv_ids.append(line[0])
	csv_ids.sort()
	_check(csv_ids == _stage_ids(), "CSV %d줄 = .tres %d개 (csv_to_tres.gd를 돌린 상태)" % [csv_ids.size(), _stage_ids().size()])


func _test_data() -> void:
	_check(ResourceLoader.exists(DarkBattleLogic.RULES_PATH) and load(DarkBattleLogic.RULES_PATH) is DarkRules, "data/battle/dark_rules.tres가 DarkRules로 읽힘")
	var r: DarkRules = DarkBattleLogic.load_rules()
	_check(is_equal_approx(r.stage_width, 900.0) and is_equal_approx(r.stage_height, 500.0) and is_equal_approx(r.tick, 0.1), "무대 900 × 500 · 계산 0.1초")
	_check(r.blood_max == 10 and is_equal_approx(r.snatch_cooldown, 1.5) and is_equal_approx(r.snatch_power, 2.0) and r.lord_exposed_sec > 0.0, "지닌 피 상한 10 · 낚아채기 1.5초 · ×2.0 · 불빛 안에서 드러나는 시간 %s초 (C-204, 밸런스 값)" % r.lord_exposed_sec)
	_check(is_equal_approx(r.dawn_from, 45.0) and is_equal_approx(r.dawn_speed, 12.0) and r.retreat_minutes == 60, "새벽빛 45초부터 초당 12 · 철수 +60분")
	for id: String in ["dh_veil", "dh_whisper", "dh_bless"]:
		var skill: SkillData = load("res://data/skills/%s.tres" % id)
		_check(skill != null and skill.cost_type == BattleTypes.Cost.CARRIED_BLOOD and skill.cost > 0 and skill.cooldown_sec > 0.0, "스킬 %s: 지닌 피 %d · 재사용 %s초" % [id, skill.cost if skill != null else 0, skill.cooldown_sec if skill != null else 0.0])
	var count: int = 0
	for file_name in DirAccess.get_files_at(DARK_ENCOUNTER_DIR):
		var path: String = DARK_ENCOUNTER_DIR + file_name.trim_suffix(".remap")
		if not path.ends_with(".tres"):
			continue
		count += 1
		var enc: EncounterData = load(path)
		_check(enc != null and DarkStageData.find(enc.stage) != null, "%s: 무대 %s가 있음" % [path.get_file(), enc.stage if enc != null else "?"])
		if enc == null:
			continue
		var logic := DarkBattleLogic.from_encounter(enc)
		logic.rng.seed = 1
		logic.start()
		var lit: bool = true
		var dark: bool = true
		for u in logic.stage_units:
			if u.team == BattleUnit.Team.ENEMY and u.entered:
				lit = lit and logic.is_lit(u.pos)
			elif u.team == BattleUnit.Team.PLAYER:
				dark = dark and not logic.is_lit(u.pos)
		_check((lit or enc.beats != null) and dark, "%s: 시작할 때 적은 빛 안 · 동료는 어둠 속" % path.get_file())
		_check(enc.enemies.size() - logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.role == DarkTypes.Role.TRACKER).size() <= logic.stage.enemy_spots.size(), "%s: 적 수만큼 시작 자리가 있음" % path.get_file())
	_check(count >= 1, "새 전투 테스트 전투 %d개" % count)
