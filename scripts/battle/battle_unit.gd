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
## 스스로 도망쳐 전장에서 빠짐 (전리품 없음)
var escaped: bool = false
## HP 조건을 넘어 페이즈 2 스킬·패시브가 붙었는가
var phase_active: bool = false
## 스킬 → 남은 재사용 대기 턴
var cooldowns: Dictionary = {}
## 적 의도: 다음 적 턴에 할 행동들 [{skill, target}] (skill이 null이면 방어). 아군 턴 시작에 정해진다
var intent: Array[Dictionary] = []
## 다음 내 턴 시작까지 받는 피해 감소
var defending: bool = false
var defended_this_turn: bool = false
## 다음 내 턴 시작까지 받는 피해 -N% (피의 갑옷). 방어와 곱으로 겹친다
var damage_cut: int = 0
## 반격 자세: 다음 내 턴 시작까지, 처음 때린 적에게 기본 공격 1번
var countering: bool = false
## 남은 회피 횟수: 다음 공격 1번 무효 (effects.md evade, 쓸 때까지 남음, 겹치지 않음)
var evade_charges: int = 0
## 이번 턴에 행동력 +를 받은 양 (한 캐릭터당 턴당 +1까지)
var ap_up_this_turn: int = 0
## 다음 내 턴 시작까지 대신 맞아주는 아군 (수호)
var covering: BattleUnit = null
## 비틀거림: 약점에 맞아 방어·피의 갑옷이 풀렸다 (표시용, 다음 내 턴 시작에 지움)
var staggered: bool = false
## 지속형 상태: Status → 남은 턴 수
var statuses: Dictionary = {}
## 크기가 있는 상태의 값: Status → N (취약 25 → +25%, 방어 깨기 3 → 방어력 -3)
var status_values: Dictionary = {}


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
	return hp > 0 and not subdued and not escaped


func is_front() -> bool:
	return BattleTypes.is_front_slot(slot)


## 지금 쓸 수 있는 스킬 목록 (페이즈 2면 추가 스킬 포함)
func get_skills() -> Array[SkillData]:
	var list: Array[SkillData] = data.skills.duplicate()
	if phase_active:
		list.append_array(data.phase_skills)
	return list


func get_passives() -> Array[SkillData]:
	var list: Array[SkillData] = data.passives.duplicate()
	if phase_active:
		list.append_array(data.phase_passives)
	return list


func has_status(status: BattleTypes.Status) -> bool:
	return statuses.get(status, 0) > 0


## 같은 상태가 다시 걸리면 지속 턴만 새로 고친다 (중첩 없음). 값은 더 큰 쪽을 남긴다
func add_status(status: BattleTypes.Status, turns: int, value: int = 0) -> void:
	statuses[status] = maxi(turns, 1)
	if value != 0:
		status_values[status] = maxi(status_values.get(status, 0), value)


func remove_status(status: BattleTypes.Status) -> void:
	statuses.erase(status)
	status_values.erase(status)


## 걸려 있지 않으면 0
func status_value(status: BattleTypes.Status) -> int:
	return status_values.get(status, 0) if has_status(status) else 0


## 남은 턴을 1 줄이고, 0이 되면 지운다
func tick_status(status: BattleTypes.Status) -> void:
	if not statuses.has(status):
		return
	statuses[status] -= 1
	if statuses[status] <= 0:
		remove_status(status)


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
	evade_charges = 0
	covering = null
	staggered = false
	statuses.clear()
	intent.clear()
	status_values.clear()
