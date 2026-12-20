class_name BattleUnit
extends RefCounted
## 전투 중인 유닛 하나의 상태. UnitData(원본 수치)를 들고, 바뀌는 값만 따로 가진다.
## 실시간 (C-051): 시간은 전부 초. 박자 시계가 0이 되면 행동 하나.

enum Team { PLAYER, ENEMY }

var data: UnitData
var team: Team
var hp: int
## 0~2 앞줄, 3~4 뒷줄. 쓰러지거나 제압되면 -1
var slot: int

## 다음 행동까지 남은 초 (박자 시계). 0 이하가 되면 행동
var beat_timer: float = 0.0

## 제압됨 (HP는 남아 있지만 전장에서 빠짐)
var subdued: bool = false
## 스스로 도망쳐 전장에서 빠짐 (전리품 없음)
var escaped: bool = false
## HP 조건을 넘어 페이즈 2 스킬·패시브가 붙었는가
var phase_active: bool = false
## 스킬 → 남은 재사용 · 대기 (초). 영주 카드도 여기
var cooldowns: Dictionary = {}
## 예고 바 (적의 큰 스킬): 쏠 스킬 · 대상 · 남은 초. cast_skill이 null이면 예고 중 아님
var cast_skill: SkillData = null
var cast_target: BattleUnit = null
var cast_left: float = 0.0
var cast_total: float = 0.0
## 「도망칠 셈이다!」 바 남은 초 (0이면 없음) · 바 전체 길이. 다 차면 전장에서 빠짐
var flee_left: float = 0.0
var flee_total: float = 0.0
## 목격자 (C-127): 0 아님 · 1 👁 (봤지만 아직 모름) · 2 🔴 (본색을 봄) · 목격자로서 도망 중인가
var witness: int = 0
var witness_flee: bool = false
## 웅크림: 다음 자기 행동까지 받는 피해 감소
var crouching: bool = false
## 직전 행동이 웅크림이었나 (웅크림과 공격을 번갈아)
var crouched_last: bool = false
## 기다리기 (C-164): 다음 자기 차례까지 받는 피해 −rules.wait_damage_cut
var wait_guard: bool = false
## 받는 피해 -N% (피의 갑옷), 남은 초
var damage_cut: int = 0
## 피의 갑옷 (C-125): 막은 피해로 모은 다음 카드 위력 + (%) · 모을 수 있는 최대 (갑옷을 쓰면 정해짐)
var armor_charge: float = 0.0
var armor_store_max: int = 0
## 매혹 내성 (C-125): 이 전투 시각까지 다시 매혹 안 됨
var charm_resist_until: float = -1.0
var damage_cut_left: float = 0.0
## 반격 패시브: 다시 반격할 수 있을 때까지 남은 초
var counter_cd: float = 0.0
## 동료 성향 (battle.md 0장). 영주·적은 쓰지 않음
var stance: BattleTypes.Stance = BattleTypes.Stance.BALANCED
## 전체 명령 중에 이 동료만 성향을 따로 바꿈 (C-156): 그 전투 동안 개인 성향을 씀
var stance_override: bool = false
## 지명 (C-156): 다음 행동을 이 스킬 · 대상으로 고정 {skill, target}. 비면 없음
var forced: Dictionary = {}
## 남은 회피 횟수: 다음 공격 1번 무효 (최대 evade_seconds초)
var evade_charges: int = 0
var evade_left: float = 0.0
## 「즉시 행동」을 다시 받을 수 있을 때까지 남은 초
var haste_cd: float = 0.0
## 대신 맞아주는 아군 (수호)과 남은 초
var covering: BattleUnit = null
var cover_left: float = 0.0
## 지속형 상태: Status → 남은 초
var statuses: Dictionary = {}
## 크기가 있는 상태의 값: Status → N (취약 25 → +25%, 방어 깨기 3 → 방어력 -3)
var status_values: Dictionary = {}
## 출혈 · 재생 · 6초마다 효과의 다음 발동까지 남은 초
var bleed_tick: float = 0.0
var regen_tick: float = 0.0
var periodic_tick: float = 0.0
## 마지막으로 노린 상대 (「노리는 적」 표시 · 보호 성향)
var last_target: BattleUnit = null
## 방금 행동한 시각 (화면 연출: 0.3초 튀어 나감)
var acted_at: float = -10.0
## 마지막으로 맞은 시각 (화면: 맨 위 큰 HP 바 = 지금 공격당하는 적, C-094). 규칙에는 안 씀
var hit_at: float = -10.0
## 보호막 (C-160 「영지의 기도」): 남은 양. 피해를 HP보다 먼저 받음
var shield: int = 0


func _init(p_data: UnitData, p_team: Team, p_slot: int) -> void:
	data = p_data
	team = p_team
	slot = p_slot
	hp = p_data.max_hp


## 같은 적이 여럿이면 " A", " B"
var name_suffix: String = ""


func get_display_name() -> String:
	return data.display_name + name_suffix


## 전장에 서 있는가 (쓰러지지도 제압되지도 않음)
func is_active() -> bool:
	return hp > 0 and not subdued and not escaped


func is_front() -> bool:
	return BattleTypes.is_front_slot(slot)


func is_casting() -> bool:
	return cast_skill != null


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
	return statuses.get(status, 0.0) > 0.0


## 같은 상태가 다시 걸리면 남은 시간만 새로 고친다 (중첩 없음). 값은 더 큰 쪽을 남긴다
func add_status(status: BattleTypes.Status, seconds: float, value: int = 0) -> void:
	statuses[status] = maxf(seconds, 0.1)
	if value != 0:
		status_values[status] = maxi(status_values.get(status, 0), value)


func remove_status(status: BattleTypes.Status) -> void:
	statuses.erase(status)
	status_values.erase(status)


## 걸려 있지 않으면 0
func status_value(status: BattleTypes.Status) -> int:
	return status_values.get(status, 0) if has_status(status) else 0


## 모든 상태의 남은 시간을 dt만큼 줄이고, 다 된 것은 지운다
func tick_statuses(dt: float) -> void:
	for status: BattleTypes.Status in statuses.keys():
		statuses[status] -= dt
		if statuses[status] <= 0.0001:
			remove_status(status)


func cancel_cast() -> void:
	cast_skill = null
	cast_target = null
	cast_left = 0.0
	cast_total = 0.0


## 보호막 (「영지의 기도」 C-160): 피해를 HP보다 먼저 받음
func take_damage(amount: int) -> void:
	if shield > 0:
		var soak: int = mini(shield, amount)
		shield -= soak
		amount -= soak
	hp = maxi(hp - amount, 0)


## 실제로 회복한 양을 돌려준다
func heal(amount: int) -> int:
	var before: int = hp
	hp = mini(hp + amount, data.max_hp)
	return hp - before


func hp_ratio() -> float:
	return float(hp) / data.max_hp


## 쓰러지거나 제압되어 전장에서 빠질 때
func leave_field() -> void:
	slot = -1
	crouching = false
	damage_cut = 0
	damage_cut_left = 0.0
	evade_charges = 0
	covering = null
	last_target = null
	flee_left = 0.0
	cancel_cast()
	statuses.clear()
	status_values.clear()
