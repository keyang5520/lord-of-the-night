class_name StalkLogic
extends RefCounted
## 사냥 접근 (C-165, battle.md 「사냥 접근」): 싸움 전 영주만 움직이는 그림자 차례. 화면을 모름 (웹으로 치면 상태 스토어 + 액션).
## 차례마다 하나: 다가가기 · 그림자에 숨기 · 돌 던지기 · 덮친다 · 몰래 문다 (거리 0).
## 끝나면 result: "ambush" (선제) · "first" (먼저 공격) · "exposed" (들킴 = 기습당함). 물기는 bitten · bite_mode (전투 쪽 BattleLogic.apply_bite가 정산).
## 같은 시드면 같은 굴림 (이어하기 = 접근 처음부터).

## 값이 바뀜 (화면 다시 그림)
signal changed
## 들킴 바 100%: 「들켰다!」
signal exposed

const MAX_ALERT: float = 100.0

var rules: BattleRules
var rng := RandomNumberGenerator.new()
## 이 접근의 적 (전투 유닛, 물 대상)
var enemies: Array[BattleUnit] = []
## 거리 (0이면 몰래 물기 · 선제) · 들킴 바 (0 ~ 100) · 지금 차례 (1부터)
var distance: int = 3
var alert: float = 0.0
var turn: int = 1
## 돌 던지기를 썼나 (이 접근 동안 오름 절반) · 연속으로 숨은 수
var stone_used: bool = false
var hide_streak: int = 0
## 👁 목격자 수 (있으면 다가가기 오름 +) · 그림자 걸음 (들킴 바가 오르지 않음)
var witnesses: int = 0
var shadow: bool = false
var over: bool = false
## "ambush" · "first" · "exposed" ("" = 아직)
var result: String = ""
var bitten: BattleUnit = null
## "subdue" (제압 = 포로) · "drain" (흡혈)
var bite_mode: String = ""
## 마지막 행동으로 오른 들킴 바 (화면 말풍선 · 로그용)
var last_rise: float = 0.0


func _init(p_rules: BattleRules, p_enemies: Array[BattleUnit], p_witnesses: int = 0, start_alert: float = 0.0, p_shadow: bool = false, seed: int = 0) -> void:
	rules = p_rules if p_rules != null else BattleRules.new()
	enemies = p_enemies
	witnesses = p_witnesses
	shadow = p_shadow
	distance = rules.stalk_distance
	alert = clampf(start_alert, 0.0, MAX_ALERT)
	rng.seed = seed


## 다가가기: 거리 −1, 들킴 바 + (목격자 있으면 더 큼). 거리 0이면 못 함
func approach() -> bool:
	if over or distance <= 0:
		return false
	distance -= 1
	hide_streak = 0
	var low: int = rules.stalk_rise_min
	var high: int = rules.stalk_rise_max
	if witnesses > 0:
		low += rules.stalk_witness_rise
		high += rules.stalk_witness_rise
	_raise(float(rng.randi_range(low, high)))
	_end_turn()
	return true


## 그림자에 숨기: 거리 그대로, 들킴 바 −. 연속 stalk_hide_streak번까지
func hide() -> bool:
	if over or hide_streak >= rules.stalk_hide_streak:
		return false
	hide_streak += 1
	last_rise = -minf(float(rules.stalk_hide), alert)
	alert = maxf(alert - rules.stalk_hide, 0.0)
	_end_turn()
	return true


## 돌 던지기 (접근에 한 번): 이 접근 동안 들킴 바 오름 절반. 거리 그대로
func stone() -> bool:
	if over or stone_used:
		return false
	stone_used = true
	hide_streak = 0
	last_rise = 0.0
	_end_turn()
	return true


## 덮친다: 접근 끝 → 바로 전투. 거리 0이면 선제, 아니면 먼저 공격
func pounce() -> bool:
	if over:
		return false
	_finish("ambush" if distance <= 0 else "first")
	return true


## 물 수 있나: 거리 0 · 살아 있는 적 · 보통 등급 (정예 · 강한 몹 · 보스 안 됨)
func can_bite(unit: BattleUnit) -> bool:
	return not over and distance <= 0 and unit != null and enemies.has(unit) and unit.is_active() \
		and unit.data.tier == BattleTypes.Tier.NORMAL and not unit.data.is_boss


## 이 적에게 고를 수 있는 물기 방식: 인간형 = 제압 · 흡혈, 아니면 흡혈만
static func bite_modes(unit: BattleUnit) -> PackedStringArray:
	return PackedStringArray(["subdue", "drain"]) if unit != null and unit.data.humanoid else PackedStringArray(["drain"])


## 몰래 문다: 적 하나 → 접근 끝 (선제). mode가 그 적에게 안 되면 (짐승 제압) 흡혈로
func bite(unit: BattleUnit, mode: String = "drain") -> bool:
	if not can_bite(unit):
		return false
	bitten = unit
	bite_mode = mode if bite_modes(unit).has(mode) else "drain"
	_finish("ambush")
	return true


## 못 고르는 이유 ("" = 고를 수 있음). 화면이 버튼을 어둡게 + 툴팁
func block_reason(action: String) -> String:
	if over:
		return "끝남"
	match action:
		"approach":
			return "이미 코앞" if distance <= 0 else ""
		"hide":
			return "연속 %d번까지" % rules.stalk_hide_streak if hide_streak >= rules.stalk_hide_streak else ""
		"stone":
			return "이미 던짐" if stone_used else ""
		"bite":
			if distance > 0:
				return "거리 0에서만"
			return "물 수 있는 적 없음 (보통 등급만)" if not enemies.any(can_bite) else ""
	return ""


## 다가가기 한 번의 오름 범위 (돌 · 그림자 걸음 반영, 화면 툴팁용) → Vector2i(최소, 최대)
func rise_range() -> Vector2i:
	var low: int = rules.stalk_rise_min + (rules.stalk_witness_rise if witnesses > 0 else 0)
	var high: int = rules.stalk_rise_max + (rules.stalk_witness_rise if witnesses > 0 else 0)
	return Vector2i(roundi(_scaled(low)), roundi(_scaled(high)))


func _scaled(amount: float) -> float:
	if shadow:
		return 0.0
	return amount * (0.5 if stone_used else 1.0)


func _raise(amount: float) -> void:
	last_rise = _scaled(amount)
	alert = minf(alert + last_rise, MAX_ALERT)
	_check_exposed()


## 차례가 끝남 → 다음 차례. stalk_linger_from번째 차례부터는 시작할 때마다 들킴 바 + (오래 서성이면 들킴)
func _end_turn() -> void:
	if over:
		changed.emit()
		return
	turn += 1
	if turn >= rules.stalk_linger_from:
		var linger: float = _scaled(float(rules.stalk_linger))
		alert = minf(alert + linger, MAX_ALERT)
		_check_exposed()
	changed.emit()


func _check_exposed() -> void:
	if not over and alert >= MAX_ALERT - 0.001:
		_finish("exposed")
		exposed.emit()


func _finish(how: String) -> void:
	over = true
	result = how
	changed.emit()
