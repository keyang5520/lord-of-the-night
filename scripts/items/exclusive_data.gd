class_name ExclusiveData
extends Resource
## 동료 전용 아이템 하나 (C-264). data/exclusives/*.tres는 tools/csv_to_tres.gd가 docs/data/exclusives.csv에서 만든다.
## 동료마다 하나. 핵심 재료를 정해진 전투에서 한 번 얻고, 대장간에서 한 번 만들면 그 동료에게 바로 끼워진다 (교환 · 강화 없음).
## 가졌는지 · 만들었는지는 RunState.exclusives, 전투 효과는 DarkBattleLogic (전투원 데이터의 gear_options에 이 id가 들어감).

const DIR: String = "res://data/exclusives/%s.tres"
## 대장간 · 화면에 보이는 순서
const ALL: Array[String] = ["ex_bram", "ex_brann", "ex_kas", "ex_sera", "ex_elin"]

@export var id: String = ""
## 주인 (hunters.csv의 id)
@export var owner: String = ""
@export var owner_name: String = ""
@export var display_name: String = ""
## 핵심 재료 이름 · 얻는 곳
@export var core: String = ""
@export var core_from: String = ""
## 함께 드는 흔한 재료: 자원 id → 개수
@export var cost: Dictionary = {}
## 효과 숫자 (전투 규칙이 읽음)
@export var value: float = 0.0
@export var effect: String = ""
## 만들었을 때 세바스 한 줄
@export var sebas: String = ""

static var _kept: Dictionary = {}


static func of(item_id: String) -> ExclusiveData:
	if not _kept.has(item_id):
		var path: String = DIR % item_id
		_kept[item_id] = load(path) if ResourceLoader.exists(path) else null
	return _kept[item_id]


## 이 사람 (hunters.csv id)의 전용 아이템. 없으면 null
static func of_owner(named: String) -> ExclusiveData:
	for item_id: String in ALL:
		var data: ExclusiveData = of(item_id)
		if data != null and data.owner == named:
			return data
	return null


func icon() -> Texture2D:
	return PixelArt.texture("items", id)


func core_icon() -> Texture2D:
	return PixelArt.texture("items", "mat_" + id)
