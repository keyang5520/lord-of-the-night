extends Node
## 전역 상태 (웹으로 치면 전역 스토어). project.godot의 [autoload]에 GameState로 등록되어
## 씬을 바꿔도 살아 있다. 지금 하는 런(run)과, 테스트 전투 메뉴에서 고른 전투를 들고 있다.
##
## 저장: 밤 출발 시 자동 저장 (day-cycle.md) → user://save.json. 웹의 localStorage 같은 곳으로,
## Windows에서는 %APPDATA%/Godot/app_userdata/<프로젝트 이름>/ 아래에 생긴다.

const ENCOUNTER_DIR: String = "res://data/encounters/"
const RUN_PLAN: String = "res://data/run/stage1_run.tres"
const SAVE_PATH: String = "user://save.json"

## 테스트 전투 메뉴에서 고른 전투 (런이 아닐 때). 전투 씬이 시작할 때 읽는다.
var selected_encounter: EncounterData = null
## 지금 하는 런. null이면 테스트 전투
var run: RunState = null


# ── 런 ────────────────────────────────────────────────

func start_new_run() -> void:
	run = RunState.new(load(RUN_PLAN))
	run.rng.randomize()
	run.start()
	selected_encounter = null
	save_run()


## 저장 파일에서 이어하기. 파일이 없거나 깨졌으면 false
func load_run() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not parsed is Dictionary or int(parsed.get("version", 0)) != RunState.SAVE_VERSION:
		return false
	run = RunState.from_dict(load(RUN_PLAN), parsed)
	run.rng.randomize()
	selected_encounter = null
	return true


## 밤 출발 시 자동 저장. 이 밤에 지면 여기로 돌아온다 (영주 사망 = 마지막 저장으로)
func save_run() -> void:
	if run == null:
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("저장 실패: %s" % FileAccess.get_open_error())
		return
	file.store_string(JSON.stringify(run.to_dict(), "\t"))


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(SAVE_PATH)


func end_run() -> void:
	run = null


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
