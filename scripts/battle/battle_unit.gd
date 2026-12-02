class_name BattleUnit
extends RefCounted
## 전투 중인 유닛 하나의 상태. UnitData(원본 수치)를 들고, 바뀌는 값(HP 등)만 따로 가진다.

enum Team { PLAYER, ENEMY }

var data: UnitData
var team: Team
var hp: int


func _init(p_data: UnitData, p_team: Team) -> void:
	data = p_data
	team = p_team
	hp = p_data.max_hp


func get_display_name() -> String:
	return data.display_name


func is_alive() -> bool:
	return hp > 0


func take_damage(amount: int) -> void:
	hp = maxi(hp - amount, 0)
