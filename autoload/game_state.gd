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
const FIELD_SCENE: String = "res://scenes/field/field.tscn"
const BATTLE_SCENE: String = "res://scenes/battle/battle.tscn"
const TERRITORY_SCENE: String = "res://scenes/territory/territory.tscn"
## 해 질 녘 준비 (screens.md ①): 지역·파티 확인 → 출발(자동 저장) 또는 쉬기
const DUSK_SCENE: String = "res://scenes/ui/dusk.tscn"
const SAVE_PATH: String = "user://save.json"

## 테스트 전투 메뉴에서 고른 전투 (런이 아닐 때). 전투 씬이 시작할 때 읽는다.
var selected_encounter: EncounterData = null
## 지금 하는 런. null이면 테스트 전투
var run: RunState = null
## 필드 모드: 지금 밤의 필드 (전투에 갔다 와도 그대로 이어짐)
var field: FieldLogic = null
## 필드에서 만난 전투 (전투 화면이 읽고, 끝나면 null)
var field_encounter: EncounterData = null
## 영지 사건 전투 (C-017): field_encounter를 영지에서 만들었으면 true → 전투가 끝나면 영지로
var territory_battle: bool = false
## 이 밤의 해 질 녘 지역 고르기를 했나
var field_region_chosen: bool = false

## 설정 (user://settings.cfg, 런 저장과 따로): 「피 연출」 켬/끔 (C-013, 끄면 핏자국·피 튀김이 회색 먼지)
const SETTINGS_PATH: String = "user://settings.cfg"
var gore: bool = true


func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		gore = bool(cfg.get_value("display", "gore", true))


func set_gore(on: bool) -> void:
	gore = on
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("display", "gore", on)
	cfg.save(SETTINGS_PATH)


# ── 런 ────────────────────────────────────────────────

func start_new_run(plan_path: String = FIELD_PLAN) -> void:
	run = RunState.new(load(plan_path))
	run.rng.randomize()
	run.start()
	selected_encounter = null
	field = null
	field_encounter = null
	save_run()


## 런의 다음 화면 (필드 모드면 필드, 아니면 전투)
func run_scene() -> String:
	if run != null and run.prologue:
		return TERRITORY_SCENE  # 0일 낮부터
	if run != null and run.is_field() and run.night_done and run.picks_left == 0:
		return TERRITORY_SCENE  # 쉬기 뒤 저장 → 새벽 영지에서 이어하기
	return FIELD_SCENE if run != null and run.is_field() else BATTLE_SCENE


## 저장 파일에서 이어하기. 파일이 없거나 깨졌으면 false
func load_run() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not parsed is Dictionary or int(parsed.get("version", 0)) != RunState.SAVE_VERSION:
		return false
	var plan_path: String = parsed.get("plan", RUN_PLAN)
	if not ResourceLoader.exists(plan_path):
		return false
	run = RunState.from_dict(load(plan_path), parsed)
	run.rng.randomize()
	selected_encounter = null
	field = null
	field_encounter = null
	return true


## 해 질 녘 출발: 지역을 정하고 자동 저장 → 필드 (해 질 녘 준비 「출발」 · 영지 포탈 「예」 공통, screens.md ①⑱)
func depart_to_field(region_id: String) -> void:
	run.region = region_id
	field_region_chosen = true
	save_run()
	get_tree().change_scene_to_file(FIELD_SCENE)

## 밤 출발 시 자동 저장. 이 밤에 지면 여기로 돌아온다 (영주 사망 = 마지막 저장으로)
func save_run() -> void:
	if run == null:
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("저장 실패: %s" % FileAccess.get_open_error())
		return
	var data: Dictionary = run.to_dict()
	data["plan"] = run.plan.resource_path
	file.store_string(JSON.stringify(data, "\t"))


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(SAVE_PATH)


func end_run() -> void:
	run = null
	field = null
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
