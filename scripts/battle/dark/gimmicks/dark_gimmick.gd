class_name DarkGimmick
extends RefCounted
## 강한 몹의 고유 장치 하나 (C-260 4장): 전투 규칙 (DarkBattleLogic)이 아래 자리에서 부름. 장치마다 파일 하나 (scripts/battle/dark/gimmicks/).
## 어느 장치인지는 enemies.csv의 gimmick 칸, 켜는 것은 EncounterData.gimmicks (새 이야기에서만). HP가 절반이 되면 half()가 한 번.
## 웹으로 치면 보스마다 다른 플러그인을 한 전투에 하나 꽂는 것.

const RULES_PATH: String = "res://data/battle/gimmick_rules.tres"
const KINDS: PackedStringArray = ["bell", "coins", "gate_lamp", "prayer", "shell", "moonbeam", "bones", "shield_wall", "candles"]

## 화면에 띄울 말: 누가 (null = 해설) · 글
signal said(unit: DarkUnit, text: String)
## 장치가 바뀜 (소리 · 이펙트): 이름 · 자리
signal happened(what: String, at: Vector2)

var logic: DarkBattleLogic
var boss: DarkUnit
var rules: GimmickRules
var is_half: bool = false


## 이 전투의 장치 (gimmick이 적힌 적이 있으면). 없으면 null
static func find(p_logic: DarkBattleLogic, encounter: EncounterData) -> DarkGimmick:
	for unit in p_logic.stage_units:
		if not unit.is_ally() and KINDS.has(unit.data.gimmick):
			var one: DarkGimmick = _make(unit.data.gimmick)
			one.logic = p_logic
			one.boss = unit
			one.rules = load(RULES_PATH)
			one.setup(encounter)
			return one
	return null


static func _make(kind: String) -> DarkGimmick:
	match kind:
		"bell":
			return GimmickBell.new()
		"coins":
			return GimmickCoins.new()
		"gate_lamp":
			return GimmickLamp.new()
		"prayer":
			return GimmickPrayer.new()
		"shell":
			return GimmickShell.new()
		"moonbeam":
			return GimmickMoonbeam.new()
		"bones":
			return GimmickBones.new()
		"candles":
			return GimmickCandles.new()
	return GimmickShieldWall.new()


func setup(_encounter: EncounterData) -> void:
	pass


## 전투가 시작될 때 (모두 제자리에 선 뒤)
func begin() -> void:
	pass


## 0.1초마다. HP 절반도 여기서 봄
func step(dt: float) -> void:
	if not is_half and boss.on_stage() and boss.hp * 2 <= boss.data.max_hp:
		is_half = true
		half()
	tick(dt)


func tick(_dt: float) -> void:
	pass


func half() -> void:
	pass


## 이 적의 이번 0.1초를 장치가 대신함 (true면 보통 움직임을 건너뜀)
func act(_unit: DarkUnit, _dt: float) -> bool:
	return false


## 이 적이 노릴 상대를 바꿈
func target_for(_unit: DarkUnit, target: DarkUnit) -> DarkUnit:
	return target


## 받는 피해를 바꿈
func soften(_victim: DarkUnit, amount: int, _info: Dictionary) -> int:
	return amount


## 쓰러질 뻔한 적을 붙잡음 (true = 아직 안 쓰러짐)
func save(_victim: DarkUnit) -> bool:
	return false


func fallen(_unit: DarkUnit) -> void:
	pass


func snatched(_target: DarkUnit, _killed: bool) -> void:
	pass


## 장치가 내는 빛을 목록에 더함
func add_lights(_out: Array[Dictionary]) -> void:
	pass


## 본모습도 못 숨는 빛 안인가 (성문 등)
func sees_all(_unit: DarkUnit) -> bool:
	return false


## 이 전투에서 동료마다 한 번씩 이름을 부르나 (결전 3판)
func calls_each() -> bool:
	return false


## 이 동료는 이미 불렀나 (calls_each일 때)
func was_called(_unit: DarkUnit) -> bool:
	return false


## 이름을 불렀을 때: 재주를 쓸 데가 없어도 장치에 쓸 데가 있으면 true
func called(_unit: DarkUnit) -> bool:
	return false


## 다음 이름을 부를 수 있을 때까지 (초)
func call_wait() -> float:
	return 0.0


## 지금 부르면 장치가 풀리는 동료 (카드가 반짝임)
func call_hint() -> DarkUnit:
	return null


## 불씨 삼키기 · 장막이 안 통할 때의 말 ("" = 상관없음)
func douse_block() -> String:
	return ""


## 어떻게 푸는지 한 줄 (전투 내내 위에 보임, "" = 없음)
func hint() -> String:
	return ""


## 화면에 그릴 표시: [{shape: bell · broken_bell · coins · lamp · ring · pray · bones, pos, radius, color, text, unit}]
func marks() -> Array[Dictionary]:
	return []


## 화면 없이 도는 영주 (DarkLordAi)가 장치에 먼저 손을 씀. 썼으면 true
func ai() -> bool:
	return false


# ── 장치들이 같이 쓰는 것 ─────────────────────────────

func foes() -> Array[DarkUnit]:
	return logic.stage_units.filter(func(u: DarkUnit) -> bool: return not u.is_ally() and u.on_stage())


func allies() -> Array[DarkUnit]:
	return logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.is_ally() and u.on_stage())


## 서서 움직일 수 있는 상태인가 (굳음 · 기절 · 홀림 · 발 묶임이면 아님)
func can_act(unit: DarkUnit) -> bool:
	return unit.on_stage() and not unit.is_held() and unit.puppet <= 0.0 and unit.lured <= 0.0 and unit.rooted <= 0.0


## 전투 도중 새로 들어오는 적. 보상은 없음 (더 부르게 해서 버는 일이 없게)
func bring(data: UnitData, at: Vector2, hp_ratio: float = 1.0) -> DarkUnit:
	var one: UnitData = data.duplicate()
	one.max_hp = maxi(roundi(data.max_hp * hp_ratio), 1)
	one.reward_blood = 0
	one.reward_gold = 0
	one.reward_exp = 0
	one.reward_items = PackedStringArray()
	var unit: DarkUnit = logic.add_foe(one, at)
	unit.noticed = true
	return unit


## 어둠 속의 그 적을 낚아챔 (AI가 씀)
func ai_grab(unit: DarkUnit, even_lit: bool = false) -> bool:
	return unit != null and (even_lit or not logic.would_expose(unit)) and logic.snatch(unit)
