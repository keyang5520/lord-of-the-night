class_name DungeonData
extends Resource
## 던전 하나의 방과 길 (C-324). data/dungeon/*.tres. 규칙은 DungeonRun, 화면은 DungeonScene.

@export var id: String = ""
@export var title: String = ""
## 들어갈 때 한 줄 · 다 깼을 때 한 줄
@export var enter_line: String = ""
@export var clear_line: String = ""
## 방: {id, name, at (지도 자리), links (이어진 방 id), text, enemies (적 id), level, mult ([HP, 공격력]), stage, candle (촛대 번호 1~), take (인장 이름), rest, shortcut (여는 방 id), boss}
@export var rooms: Array[Dictionary] = []
## 보스 문을 여는 데 드는 인장 수
@export var seals_needed: int = 2
## 이기면 보여 줄 보상 (시험판은 보여 주기만)
@export var rewards: PackedStringArray = []

@export_group("드는 시간 (분) · 회복")
@export var move_minutes: int = 10
@export var fight_minutes: int = 30
@export var act_minutes: int = 10
@export var rest_minutes: int = 30
@export var rest_pct: int = 25

@export_group("시험판 파티")
@export var party_level: int = 5
@export var start_blood: int = 4


func room(room_id: String) -> Dictionary:
	for one in rooms:
		if String(one.id) == room_id:
			return one
	return {}


func candle_count() -> int:
	return rooms.filter(func(r: Dictionary) -> bool: return int(r.get("candle", 0)) > 0).size()
