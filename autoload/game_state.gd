extends Node
## 전역 상태 (웹으로 치면 전역 스토어). project.godot의 [autoload]에 GameState로 등록되어
## 씬을 바꿔도 살아 있다. 지금은 "어느 전투를 할지"만 들고 있다.

const ENCOUNTER_DIR: String = "res://data/encounters/"

## 전투 선택 메뉴에서 고른 전투. 전투 씬이 시작할 때 읽는다.
var selected_encounter: EncounterData = null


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
