class_name DarkStageData
extends Resource
## 새 전투 「어둠 속의 손」 무대 틀 (C-186 2-1): 빛의 자리 · 종류 · 반지름, 시작 자리, 그늘, 새벽이 오는 쪽.
## data/battle/stages/*.tres는 tools/csv_to_tres.gd가 docs/data/stages.csv에서 만든다 (직접 고치지 않음).
## 좌표는 로직 단위 (무대 900 × 500, DarkRules). 왼쪽이 우리 쪽 어둠, 오른쪽이 적의 불.

@export var id: String = ""
@export var display_name: String = ""
## 영지 (east · west · south · north) · 자리 종류 (camp · forest · road · village …)
@export var region: String = ""
@export var site: String = ""

@export_group("빛")
## 같은 순서: 종류 id (DarkTypes.LIGHT_IDS) · 자리 · 반지름
@export var light_kinds: PackedStringArray = []
@export var light_spots: PackedVector2Array = []
@export var light_radii: PackedFloat32Array = []
## 그늘 (낮 전투의 고정 어둠 구역, 단계 5에서 씀)
@export var shade_spots: PackedVector2Array = []
@export var shade_radii: PackedFloat32Array = []
## 새벽빛이 번져 오는 쪽: right · left
@export var dawn_side: String = "right"

@export_group("시작 자리")
## 동료 i → i번째 자리 (모자라면 첫 자리 둘레)
@export var ally_spots: PackedVector2Array = []
## 적 i → i번째 자리 (추적자는 빼고 셈). enemy_roles[i]가 비어 있지 않으면 그 자리의 적은 그 역할
@export var enemy_spots: PackedVector2Array = []
@export var enemy_roles: PackedStringArray = []
## 추적자가 들어오는 곳 → 가서 서는 곳. (-1, -1)이면 규칙 기본값 (무대 오른쪽 위)
@export var tracker_entry: Vector2 = Vector2(-1, -1)
@export var tracker_spot: Vector2 = Vector2(-1, -1)


## 시안 (docs/archive/dark-hand-proto)과 같은 야영지. 무대 데이터가 없을 때의 안전망 · 테스트용
static func fallback() -> DarkStageData:
	var stage := DarkStageData.new()
	stage.id = "fallback_camp"
	stage.display_name = "야영지"
	stage.light_kinds = PackedStringArray(["campfire"])
	stage.light_spots = PackedVector2Array([Vector2(640, 250)])
	stage.light_radii = PackedFloat32Array([150.0])
	stage.ally_spots = PackedVector2Array([Vector2(300, 215), Vector2(305, 300), Vector2(220, 255)])
	stage.enemy_spots = PackedVector2Array([Vector2(560, 190), Vector2(565, 320), Vector2(600, 255), Vector2(690, 200), Vector2(700, 280)])
	stage.enemy_roles = PackedStringArray(["", "", "", "", ""])
	return stage


static func path_of(stage_id: String) -> String:
	return "res://data/battle/stages/%s.tres" % stage_id


## id로 읽기. 없으면 null
static func find(stage_id: String) -> DarkStageData:
	if stage_id == "" or not ResourceLoader.exists(path_of(stage_id)):
		return null
	return load(path_of(stage_id)) as DarkStageData
