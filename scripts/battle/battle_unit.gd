class_name BattleUnit
extends RefCounted
## 전투 중인 유닛 하나의 상태. UnitData(원본 수치)를 들고, 바뀌는 값만 따로 가진다.

enum Team { PLAYER, ENEMY }

var data: UnitData
var team: Team
var hp: int
var mp: int
## 0~2 앞줄, 3~4 뒷줄. 쓰러지거나 제압되면 -1
var slot: int

## 이번 진영 턴에 남은 행동력
var ap: int = 0
## 지난 턴에서 넘어온 행동력
var ap_carry: int = 0

## 제압됨 (HP는 남아 있지만 전장에서 빠짐)
var subdued: bool = false
## 다음 내 턴 시작까지 받는 피해 감소
var defending: bool = false
var defended_this_turn: bool = false
## 다음 내 턴 시작까지 받는 피해 -N% (피의 갑옷). 방어와 곱으로 겹친다
var damage_cut: int = 0
## 반격 자세: 다음 내 턴 시작까지, 처음 때린 적에게 기본 공격 1번
var countering: bool = false
## 다음 내 턴 시작까지 모든 공격 회피 (박쥐로 변신)
var evading: bool = false
## 다음 내 턴 시작까지 대신 맞아주는 아군 (수호)
var covering: BattleUnit = null
## 비틀거림: 약점에 맞아 방어·피의 갑옷이 풀렸다 (표시용, 다음 내 턴 시작에 지움)
var staggered: bool = false
## 지속형 상태이상: Status → 남은 턴 수
var statuses: Dictionary = {}


func _init(p_data: UnitData, p_team: Team, p_slot: int) -> void:
	data = p_data
	team = p_team
	slot = p_slot
	hp = p_data.max_hp
	mp = p_data.max_mp


## 같은 적이 여럿이면 " A", " B"
var name_suffix: String = ""


func get_display_name() -> String:
	return data.display_name + name_suffix


## 전장에 서 있는가 (쓰러지지도 제압되지도 않음)
func is_active() -> bool:
	return hp > 0 and not subdued


func is_front() -> bool:
	return BattleTypes.is_front_slot(slot)


func has_status(status: BattleTypes.Status) -> bool:
	return statuses.get(status, 0) > 0


## 같은 상태가 다시 걸리면 지속 턴만 새로 고친다 (중첩 없음)
func add_status(status: BattleTypes.Status, turns: int) -> void:
	statuses[status] = maxi(turns, 1)


func remove_status(status: BattleTypes.Status) -> void:
	statuses.erase(status)


## 남은 턴을 1 줄이고, 0이 되면 지운다
func tick_status(status: BattleTypes.Status) -> void:
	if not statuses.has(status):
		return
	statuses[status] -= 1
	if statuses[status] <= 0:
		statuses.erase(status)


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


func hp_ratio() -> float:
	return float(hp) / data.max_hp


## 쓰러지거나 제압되어 전장에서 빠질 때
func leave_field() -> void:
	slot = -1
	ap = 0
	defending = false
	damage_cut = 0
	countering = false
	evading = false
	covering = null
	staggered = false
	statuses.clear()
