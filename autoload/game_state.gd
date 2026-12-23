extends Node
## 전역 상태 (웹으로 치면 전역 스토어). project.godot의 [autoload]에 GameState로 등록되어
## 씬을 바꿔도 살아 있다. 지금 하는 런(run)과, 테스트 전투 메뉴에서 고른 전투를 들고 있다.
##
## 저장: 밤 출발 시 자동 저장 (day-cycle.md) → user://save.json. 웹의 localStorage 같은 곳으로,
## Windows에서는 %APPDATA%/Godot/app_userdata/<프로젝트 이름>/ 아래에 생긴다.

const ENCOUNTER_DIR: String = "res://data/encounters/"
## 새 게임 = 필드 런. 전투만 런(고정 전투 10개)은 빠른 확인용
const FIELD_PLAN: String = "res://data/run/stage1_field.tres"
const RUN_PLAN: String = "res://data/run/stage1_run.tres"
## 걷는 필드 (C-049로 꺼 둠, 코드만 남김) · 밤 지도 (C-049). 어느 쪽인지는 field_scene() — rules.tres의 use_night_map
const FIELD_SCENE: String = "res://scenes/field/field.tscn"
const NIGHT_MAP_SCENE: String = "res://scenes/field/night_map.tscn"
const FIELD_RULES: String = "res://data/field/rules.tres"
const BATTLE_SCENE: String = "res://scenes/battle/battle.tscn"
const TERRITORY_SCENE: String = "res://scenes/territory/territory.tscn"
## 해 질 녘 준비 (screens.md ①): 지역·파티 확인 → 출발(자동 저장) 또는 쉬기
const DUSK_SCENE: String = "res://scenes/ui/dusk.tscn"
## 1막 끝 화면 (C-119): 결전 승리 엔딩 · 들킨 영주 · 반격 패배
const ENDING_SCENE: String = "res://scenes/ui/ending.tscn"
const SAVE_PATH: String = "user://save.json"
## 밤 지도: 핀 하나를 끝낼 때마다 중단 저장 (field-play.md 8장). 귀환하거나 쓰러지면 지움
const SUSPEND_PATH: String = "user://suspend.json"
## 귀환한 새벽 자동 저장의 사본: 밤에 영주가 쓰러지면 여기로 (마지막 새벽, C-049)
const DAWN_PATH: String = "user://dawn.json"
## 메뉴 「저장하기」로 직접 저장한 것의 사본 (C-207): 자동 저장이 덮어쓰지 않음
const MANUAL_PATH: String = "user://manual.json"

## 테스트 전투 메뉴에서 고른 전투 (런이 아닐 때). 전투 씬이 시작할 때 읽는다.
var selected_encounter: EncounterData = null
## 지금 하는 런. null이면 테스트 전투
var run: RunState = null
## 필드 모드: 지금 밤의 필드 (전투에 갔다 와도 그대로 이어짐)
var field: FieldLogic = null
## 밤 지도 모드: 지금 밤 (전투에 갔다 와도 그대로 이어짐, C-049)
var night_map: NightMapLogic = null
## 필드에서 만난 전투 (전투 화면이 읽고, 끝나면 null)
var field_encounter: EncounterData = null
## 영지 사건 전투 (C-017): field_encounter를 영지에서 만들었으면 true → 전투가 끝나면 영지로
var territory_battle: bool = false
## 사냥꾼의 밤 웨이브 전투 (C-050): 끝나면 다음 웨이브 또는 새벽으로
var hunters_battle: bool = false
## 이 밤의 해 질 녘 지역 고르기를 했나
var field_region_chosen: bool = false
## 출발 준비 화면을 영지 갈림길에서 열었나 (C-068: [닫기]로 영지에 돌아감 · 하루는 [출발] 때 닫음)
var prep_from_territory: bool = false
## 전투 [자동] (battle.md 0장): 켜 두면 다음 전투로 이어짐 (보스 · 정예 전투는 꺼진 채 시작). 속도 1 · 2 · 4배
var battle_auto: bool = false
var battle_speed: int = 1
## 켜 둔 전체 명령 (C-156, Stance 값 · 없음 -1): 다음 전투에도 이어짐. 저장 안 함 (게임을 끄면 없음)
var battle_command: int = -1
## 테스트 자동 (C-177, F9 · 에디터에서만): 전투 [자동]을 잠금 무시하고 켬 + 3배 · 밤 지도 자동 사냥 · 처음 안내 대화창 안 띄움. 저장 안 함
var test_auto: bool = false
var _test_speed_before: int = 1
## 전투 연출 설정 (C-124): 화면 흔들림 · 피해 숫자 · 효과음 크기 (0~1). user://settings.cfg에 저장
const SETTINGS_PATH: String = "user://settings.cfg"
## 영주 차례에 멈춤 (C-164): 켜면 영주 박자마다 전투가 멈추고 카드 · 공격 · 기다리기를 고름 (기본 켬). 끄면 실시간. settings.cfg에 저장
var battle_turn_stop: bool = true
## 약한 전투는 묻지 않고 즉결 (C-163): 켜면 즉결 조건이 맞는 핀은 [싸운다] / [즉결] 창 없이 바로 결과 (기본 끔). settings.cfg에 저장
var instant_no_ask: bool = false
## 사냥 접근 건너뛰기 (C-165): 켜면 싸움 전 그림자 차례 없이 바로 전투 (기본 끔). settings.cfg에 저장
var stalk_skip: bool = false
var fx_shake: bool = true
var fx_numbers: bool = true
var sfx_volume: float = 0.8
## 타이틀 화면 배경음 켬 / 끔 (C-212). settings.cfg에 저장
var bgm_on: bool = true
## 처음 하는 일 안내 (C-061, FirstGuide). 켜짐 · 본 안내는 런의 영지 데이터 (guide_on · guide_done)에 저장

var first_guide: FirstGuide


func _ready() -> void:
	first_guide = FirstGuide.new()
	first_guide.state = self
	add_child(first_guide)
	load_settings()


## 전투 설정 불러오기 · 저장 (C-124 연출 · C-164 영주 차례에 멈춤)
func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	fx_shake = bool(cfg.get_value("battle", "shake", fx_shake))
	battle_turn_stop = bool(cfg.get_value("battle", "turn_stop", battle_turn_stop))
	instant_no_ask = bool(cfg.get_value("battle", "instant_no_ask", instant_no_ask))
	stalk_skip = bool(cfg.get_value("battle", "stalk_skip", stalk_skip))
	fx_numbers = bool(cfg.get_value("battle", "numbers", fx_numbers))
	sfx_volume = clampf(float(cfg.get_value("audio", "sfx_volume", sfx_volume)), 0.0, 1.0)
	bgm_on = bool(cfg.get_value("audio", "bgm", bgm_on))


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("battle", "shake", fx_shake)
	cfg.set_value("battle", "turn_stop", battle_turn_stop)
	cfg.set_value("battle", "instant_no_ask", instant_no_ask)
	cfg.set_value("battle", "stalk_skip", stalk_skip)
	cfg.set_value("battle", "numbers", fx_numbers)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("audio", "bgm", bgm_on)
	cfg.save(SETTINGS_PATH)


# ── 처음 하는 일 안내 (C-061, screens.md ⑧-2) ──────────

func guide_is_on() -> bool:
	return run != null and run.territory != null and run.territory.guide_on


func guide_set_on(on: bool) -> void:
	if run != null and run.territory != null:
		run.territory.guide_on = on


func guide_seen(id: String) -> bool:
	return run != null and run.territory != null and run.territory.guide_done.has(id)


func guide_mark(id: String) -> void:
	if run != null and run.territory != null and not run.territory.guide_done.has(id):
		run.territory.guide_done.append(id)


## 이 안내를 지금 띄울까 (켜짐 · 아직 안 봄 · 테스트 자동 (C-177) 중이 아님 — 그땐 본 것으로 치지도 않음)
func guide_wants(id: String) -> bool:
	return guide_is_on() and not guide_seen(id) and not test_auto


## 테스트 자동 켬 / 끔 (C-177): 켜면 전투 속도 3배, 끄면 켜기 전 속도로. 내보낸 게임에선 안 켜짐
func set_test_auto(on: bool) -> void:
	if on == test_auto or (on and not OS.is_debug_build()):
		return
	test_auto = on
	if on:
		_test_speed_before = battle_speed
		battle_speed = 3
	else:
		battle_speed = _test_speed_before


## 처음 하는 일 안내 하나: 켰고 처음이면 세바스 대화창 (게임 멈춤) → 닫히면 then → 고리 15초.
## 안 띄우면 then을 바로 부름. ring = 노드 이름 (String) 또는 화면 사각형을 주는 Callable (null = 데이터의 기본 고리)
func first(id: String, ring: Variant = null, then: Callable = Callable(), still: Callable = Callable()) -> bool:
	return first_guide.request(id, ring, then, still)


## 처음 안내 대화창이 떠 있나 (그동안 시계 · 전투 멈춤)
func guide_busy() -> bool:
	return first_guide != null and first_guide.busy()

# ── 런 ────────────────────────────────────────────────

func start_new_run(plan_path: String = FIELD_PLAN) -> void:
	run = RunState.new(load(plan_path))
	run.rng.randomize()
	run.start()
	selected_encounter = null
	field = null
	night_map = null
	field_encounter = null
	for path in [SUSPEND_PATH, DAWN_PATH, MANUAL_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	save_run()


## 테스트 영지 (C-145, 개발용): 새 런 → data/run/test_*.json 상태로 채움 → 저장 (지금 저장을 덮어씀). 그 뒤는 보통 런과 같음
func start_test_run(path: String) -> Array[String]:
	start_new_run()
	var warn: Array[String] = TestPreset.apply(run, TestPreset.read(path))
	save_run()
	return warn


## 밤 화면: 밤 지도 (C-049) 또는 꺼 둔 걷는 필드
func field_scene() -> String:
	var rules: FieldRules = load(FIELD_RULES)
	return NIGHT_MAP_SCENE if rules.use_night_map else FIELD_SCENE


## 런의 다음 화면 (필드 모드면 필드, 아니면 전투)
func run_scene() -> String:
	if run != null and run.prologue:
		return TERRITORY_SCENE  # 0일 낮부터
	if run != null and run.is_field() and run.night_done and run.picks_left == 0:
		return TERRITORY_SCENE  # 쉬기 뒤 저장 → 새벽 영지에서 이어하기
	if run != null and bool(run.hunters.get("active", false)):  # 사냥꾼의 밤 도중 (C-050): 지금 웨이브부터
		field_encounter = run.hunters_encounter()
		hunters_battle = true
		return BATTLE_SCENE
	return field_scene() if run != null and run.is_field() else BATTLE_SCENE


## 저장 파일에서 이어하기. 밤 지도 중단 저장이 있으면 그 핀에서. 파일이 없거나 깨졌으면 false
func load_run(path: String = "") -> bool:
	if path == "":
		path = SUSPEND_PATH if FileAccess.file_exists(SUSPEND_PATH) else SAVE_PATH
	if not FileAccess.file_exists(path):
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary or int(parsed.get("version", 0)) != RunState.SAVE_VERSION:
		return false
	var plan_path: String = parsed.get("plan", RUN_PLAN)
	if not ResourceLoader.exists(plan_path):
		return false
	run = RunState.from_dict(load(plan_path), parsed)
	run.rng.randomize()
	selected_encounter = null
	field = null
	night_map = null
	field_encounter = null
	field_region_chosen = false
	prep_from_territory = false
	territory_battle = false
	hunters_battle = false
	if parsed.has("night_map") and not (load(String(parsed.night_map.map)) as NightMapData).site(String(parsed.night_map.site)).is_empty():  # 옛 지도 (C-117 전)의 중단 저장은 버림
		night_map = NightMapLogic.from_dict(parsed.night_map, load(FIELD_RULES))
		night_map.witch = run.witch
		night_map.rng.randomize()
		field_region_chosen = true
	if path == SUSPEND_PATH:  # 중단 저장은 불러오면 지움: 전투를 되돌리는 용도가 아님 (day-cycle.md 2장)
		clear_suspend()
	saved_mark = progress_mark()  # 불러온 그대로면 「저장 안 한 진행」 없음
	return true


## 밤에 영주가 쓰러짐 (햇빛 · 전투): 마지막 새벽으로 (없으면 마지막 저장 = 이 밤 출발). 중단 저장은 지움
func load_last_dawn() -> bool:
	clear_suspend()
	return load_run(DAWN_PATH if FileAccess.file_exists(DAWN_PATH) and _saved_day(DAWN_PATH) <= _saved_day(SAVE_PATH) else SAVE_PATH)  # 옛 저장을 불러와 다시 하는 중이면 (C-207) 나중 새벽으로 건너뛰지 않게


## 핀 하나를 끝낼 때마다 (field-play.md 8장): 런 + 지금 밤 지도
func save_suspend() -> bool:
	if run == null or night_map == null:
		return false
	var data: Dictionary = run.to_dict()
	data["plan"] = run.plan.resource_path
	data["night_map"] = night_map.to_dict()
	var file := FileAccess.open(SUSPEND_PATH, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data, "\t"))
	return true


func clear_suspend() -> void:
	if FileAccess.file_exists(SUSPEND_PATH):
		DirAccess.remove_absolute(SUSPEND_PATH)


## 귀환한 새벽 자동 저장 (field.md 6장) + 사본 (밤에 쓰러지면 여기로)
func save_dawn() -> void:
	clear_suspend()
	save_run()
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.copy_absolute(SAVE_PATH, DAWN_PATH)


## 해 질 녘 출발: 지역을 정하고 자동 저장 → 밤 (해 질 녘 준비 「출발」 · 영지 포탈 「예」 공통, screens.md ①⑱)
func depart_to_field(region_id: String) -> void:
	run.region = region_id
	field_region_chosen = true
	night_map = null
	clear_suspend()
	save_run()
	get_tree().change_scene_to_file(field_scene())

## 밤 출발 시 자동 저장. 이 밤에 지면 여기로 돌아온다 (영주 사망 = 마지막 저장으로)
func save_run() -> bool:
	if run == null:
		return false
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("저장 실패: %s" % FileAccess.get_open_error())
		return false
	var data: Dictionary = run.to_dict()
	data["plan"] = run.plan.resource_path
	file.store_string(JSON.stringify(data, "\t"))
	saved_mark = progress_mark()
	saved_clock = Time.get_time_string_from_system().left(5)
	return true


## 메뉴 「저장하기」 (C-207): 낮이면 언제든. 이어하기가 읽는 저장 + 직접 저장 사본
func save_manual() -> bool:
	if not save_run():
		return false
	return DirAccess.copy_absolute(SAVE_PATH, MANUAL_PATH) == OK


## 「불러오기」 목록 (C-207): 직접 저장 · 마지막 새벽 · 자동 저장. 자동 저장이 위 둘과 같은 파일이면 뺌
func save_slots() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var seen: Array[String] = []
	for entry: Array in [["manual", MANUAL_PATH, "직접 저장"], ["dawn", DAWN_PATH, "마지막 새벽"], ["auto", SAVE_PATH, "자동 저장"]]:
		var path: String = entry[1]
		if not FileAccess.file_exists(path) or seen.has(FileAccess.get_md5(path)):
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not parsed is Dictionary or int(parsed.get("version", 0)) != RunState.SAVE_VERSION:
			continue
		seen.append(FileAccess.get_md5(path))
		var at: int = FileAccess.get_modified_time(path) + int(Time.get_time_zone_from_system().bias) * 60
		var d: Dictionary = Time.get_datetime_dict_from_unix_time(at)
		list.append({"id": entry[0], "path": path, "title": entry[2],
			"info": "%s   (%d월 %d일 %02d:%02d 저장)" % [_slot_when(parsed), d.month, d.day, d.hour, d.minute]})
	return list


## 타이틀 「이어하기」 옆 글 (C-212): 「제 5일차 · 잿불 마을」 (load_run()이 읽을 저장 기준). 열 수 있는 저장이 없으면 ""
func continue_info() -> String:
	var night: bool = FileAccess.file_exists(SUSPEND_PATH)
	var path: String = SUSPEND_PATH if night else SAVE_PATH
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if not data is Dictionary or int(data.get("version", 0)) != RunState.SAVE_VERSION or not ResourceLoader.exists(String(data.get("plan", RUN_PLAN))):
		return ""
	var t: Dictionary = data.get("territory", {})
	if t.is_empty():
		return "%d일 밤" % (int(data.get("night_index", 0)) + 1)
	var text: String = "제 %d일차%s" % [int(t.get("day", 1)), " 밤" if night else ""]
	var land: String = _saved_place(t)
	return text if land == "" else "%s · %s" % [text, land]


## 저장 속 영지 이름 (AuditLogic.place_name()과 같은 규칙). 1일에 아직 이름을 듣기 전이면 ""
func _saved_place(t: Dictionary) -> String:
	var audit: Dictionary = t.get("audit", {})
	var result: Dictionary = audit.get("result", {})
	if bool(result.get("done", false)) and String(result.get("grade", "")) in ["S", "A", "B"]:
		var given: String = String((t.get("secret", {}) as Dictionary).get("estate_name", ""))
		return given if given != "" else "잿불령"
	return "잿불 마을" if bool(audit.get("ledger_told", true)) or int(t.get("day", 1)) >= 2 else ""


func _slot_when(data: Dictionary) -> String:
	var t: Dictionary = data.get("territory", {})
	if t.is_empty():
		return "%d일 밤" % (int(data.get("night_index", 0)) + 1)
	if not bool(data.get("prologue", false)) and not bool(data.get("night_done", false)):
		return "%d일 밤 출발" % (int(data.get("night_index", 0)) + 1)
	var m: int = 360 + int(t.get("minute", 0))
	return "제 %d일차 · %02d:%02d" % [int(t.get("day", 1)), m / 60 % 24, m % 60]


func _saved_day(path: String) -> int:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return int((parsed.get("territory", {}) as Dictionary).get("day", 0)) if parsed is Dictionary else 0


## 고른 저장을 불러옴 (C-207). 밤 중단 저장은 지움 (다음 「이어하기」가 그 밤으로 안 가게)
func load_slot(path: String) -> bool:
	if not load_run(path):
		return false
	clear_suspend()
	return true


## 마지막 저장 뒤 진행이 있나 (C-071 ⑩ 메뉴로 나가기 확인): 영지 날 · 분으로 어림
var saved_mark: String = ""
var saved_clock: String = ""


func progress_mark() -> String:
	if run == null or run.territory == null:
		return ""
	return "%d:%d" % [run.territory.day, run.territory.minute]


func unsaved_progress() -> bool:
	return run != null and progress_mark() != saved_mark


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func delete_save() -> void:
	for path: String in [SAVE_PATH, MANUAL_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func end_run() -> void:
	run = null
	field = null
	night_map = null
	field_encounter = null


# ── 테스트 전투 ───────────────────────────────────────

## 1단계 테스트 전투 목록 (파일 이름 순: stage1_01, stage1_02 …)
func list_encounters() -> Array[EncounterData]:
	var list: Array[EncounterData] = []
	var names: PackedStringArray = DirAccess.get_files_at(ENCOUNTER_DIR)
	names.sort()
	for file_name in names:
		# 내보낸 게임에서는 .tres가 .tres.remap으로 바뀌어 있다
		var path: String = ENCOUNTER_DIR + file_name.trim_suffix(".remap")
		if path.ends_with(".tres"):
			var encounter: EncounterData = load(path) as EncounterData
			if encounter != null:
				list.append(encounter)
	return list


## 목록에서 다음 전투. 마지막이면 null
func next_encounter(current: EncounterData) -> EncounterData:
	var list: Array[EncounterData] = list_encounters()
	var index: int = list.find(current)
	if index == -1 or index + 1 >= list.size():
		return null
	return list[index + 1]
