class_name BattleUnit
extends RefCounted
## 전투 중인 유닛 하나의 상태. UnitData(원본 수치)를 들고, 바뀌는 값만 따로 가진다.

enum Team { PLAYER, ENEMY }

var data: UnitData
var team: Team
var hp: int
var mp: int
## 0~2 앞줄, 3~4 뒷줄. 쓰러지면 -1
var slot: int

## 다음 자기 차례까지 받는 피해 절반
var defending: bool = false
## 다음 자기 차례까지 모든 공격 회피 (박쥐로 변신)
var evading: bool = false
## 약점을 맞아 다음 차례를 놓친다
var staggered: bool = false
## 다음 차례에 자기 편을 공격한다 (매혹의 눈)
var charmed: bool = false
## 이 유닛이 대신 맞아주는 아군 (경비대장 수호)
var protecting: BattleUnit = null
## 이번 차례에 자리 바꾸기가 행동을 소모하지 않는다
var free_swap: bool = false

var _pending_free_swap: bool = false


func _init(p_data: UnitData, p_team: Team, p_slot: int) -> void:
	data = p_data
	team = p_team
	slot = p_slot
	hp = p_data.max_hp
	mp = p_data.max_mp


func get_display_name() -> String:
	return data.display_name


func is_alive() -> bool:
	return hp > 0


func is_front() -> bool:
	return BattleTypes.is_front_slot(slot)


func take_damage(amount: int) -> void:
	hp = maxi(hp - amount, 0)


## 실제로 회복한 양을 돌려준다
func heal(amount: int) -> int:
	var before: int = hp
	hp = mini(hp + amount, data.max_hp)
	return hp - before


func restore_mp(amount: int) -> int:
	var before: int = mp
	mp = mini(mp + amount, data.max_mp)
	return mp - before


## 자기 차례가 시작될 때: 지난 턴에 건 방어·회피·수호가 풀린다
func begin_turn() -> void:
	defending = false
	evading = false
	protecting = null
	free_swap = _pending_free_swap
	_pending_free_swap = false


func end_turn() -> void:
	free_swap = false


func grant_free_swap_next_turn() -> void:
	_pending_free_swap = true


func knock_out() -> void:
	slot = -1
	defending = false
	evading = false
	charmed = false
	protecting = null
