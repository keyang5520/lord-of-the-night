class_name BattlePower
extends Resource
## 전투력 (C-265 · C-266): 새 전투 「어둠 속의 손」의 강함을 숫자 하나로. 밤 지도의 위험도 해골 · 싸우지 않고 이기기 조건이 이 숫자를 씀.
## 게임 화면에는 해골만 보임. 숫자는 에디터 실행 (밤 지도 마우스 상자의 [개발용] 줄)과 tests/power_report.gd에서.
##   한쪽의 전투력 = √(Σ 한 명의 HP × 그때 서 있는 편의 초당 피해)  — 무른 쪽부터 쓰러지고, 쓰러지면 그 몫의 피해가 빠짐
##   비율 = 적 전투력 ÷ 파티 전투력. 1.0 = 이길 확률 절반
## 값은 「조심스러운 손」 AI가 3초에 한 번 손을 쓰는 전투 12,216판 (무리 · 레벨 · 동료 · HP 조합 1,156가지)의 승패에 맞춘 것.
## 전투 규칙 (낚아채기 · 적 배율 · 동료 재주)을 크게 바꾸면 다시 맞춰야 함

const PATH: String = "res://data/battle/power_rules.tres"

@export_group("파티")
## 영주의 낚아채기 = 공격력 × 이 값 (초당 피해로 셈. 영주 HP는 동료가 있으면 안 셈)
@export var lord_weight: float = 2.726
## 다친 동료의 HP 몫 = 최대 HP × (지금 HP ÷ 최대 HP) ^ 이 값
@export var hurt_exp: float = 0.2151
## 동료 수: 전투력 × 동료 수 ^ 이 값
@export var count_exp: float = 0.1721
## 동료 방어력 1마다 버티는 양 +
@export var party_defense: float = 0.004981
## 쓰러진 동료의 피해가 빠지는 정도 (0 = 끝까지 다 때림, 1 = 쓰러지는 즉시 빠짐)
@export var party_order: float = 0.6726
## 동료 재주 → 숫자만으로는 안 보이는 몫 (덫 · 치료는 크고, 끌기 · 붙잡기는 작음). 없으면 1
@export var talent_weight: Dictionary = {}

@export_group("적")
## 적 방어력 1마다 버티는 양 +
@export var foe_defense: float = 0.03167
## 쓰러진 적의 피해가 빠지는 정도 (party_order와 같은 뜻)
@export var foe_order: float = 1.13
## 적 전투력 전체에 곱함 (비율 1.0이 승률 절반이 되게)
@export var foe_scale: float = 1.516
## 적 id → 숫자만으로는 안 보이는 까다로움 (망령은 어둠에서 안 잡힘 …). 없으면 1
@export var foe_weight: Dictionary = {}
## 동료가 적을수록 더 까다로운 적 (불빛을 든 순찰병 · 사제). 음수 = 동료가 적을 때 덜 까다로움 → 전투력 × (3 ÷ 동료 수) ^ (이 값 × 무리 가운데 그 적의 몫)
@export var lone_weight: Dictionary = {}

@export_group("해골에만")
## 적 id → 해골을 셀 때만 더 곱하는 값 (무리 평균). foe_weight를 바꾸면 초반 자리의 실제 적 세기 (NightFight._early_mult)까지 바뀌어서 따로 둠.
## 2026-12-28 574조건 × 10 ~ 12판 (tests/power_report.gd)에 맞춤. 없으면 1
@export var skull_weight: Dictionary = {}
## 동료가 하나뿐일 때 해골 셈에 곱함
@export var skull_solo: float = 1.0

@export_group("승률")
## 비율 → 승률 곡선의 가파름
@export var win_steep: float = 12.95
## 이길 확률이 이 값 이상이면 해골 0 · 1 · 2 · 3, 마지막 값 아래는 4 = 위험 (사용자 2026-12-24)
@export var skull_chances: PackedFloat32Array = PackedFloat32Array([0.95, 0.8, 0.6, 0.4])

@export_group("동료 구출")
## 동료 구출 전투는 적어도 이 해골 (핀의 무리 말고도 적이 더 몰려와서 전투력 셈보다 어려움)
@export var rescue_skulls: int = 1
## 구출 전투: 동료 가운데 누가 부상이거나 HP가 이 비율 아래면 위험 (가기 전 확인 창)
@export var rescue_weak_hp: float = 0.3

static var _kept: BattlePower = null


static func rules() -> BattlePower:
	if _kept == null:
		_kept = load(PATH) as BattlePower if ResourceLoader.exists(PATH) else BattlePower.new()
	return _kept


## 파티 전투력. members = 전투에 나가는 UnitData (레벨 · 장비까지 넣은 것), hp_ratio = 유닛 id → 지금 HP 비율 (없으면 가득)
func party(members: Array[UnitData], hp_ratio: Dictionary = {}) -> float:
	var rows: Array[Array] = []  # [버티는 양, 초당 피해, 쓰러지는 순서]
	var lord: UnitData = null
	for data in members:
		if data.is_lord:
			lord = data
			continue
		var now: float = clampf(float(hp_ratio.get(data.id, 1.0)), 0.0, 1.0)
		if now <= 0.0:
			continue
		var dps: float = data.attack / maxf(data.beat, 0.5)
		var weight: float = float(talent_weight.get(data.talent, 1.0))
		rows.append([data.max_hp * (1.0 + party_defense * data.defense) * pow(now, hurt_exp) * weight, dps * weight, data.max_hp / maxf(dps, 0.01)])
	var count: int = maxi(rows.size(), 1)
	if rows.is_empty():  # 영주 혼자: 적이 영주를 노리니 영주 HP로
		if lord == null:
			return 0.0
		rows.append([lord.max_hp * pow(clampf(float(hp_ratio.get(lord.id, 1.0)), 0.0, 1.0), hurt_exp), 0.0, 0.0])
	return sqrt(_stand(rows, party_order, lord.attack * lord_weight if lord != null else 0.0)) * pow(count, count_exp)


## 주는 피해 배율 (deal_mult)은 적이 그만큼 덜 때리는 것으로 셈
## 적 무리 전투력. foes = 적 id들, mult = 그 전투의 적 배율 [HP, 공격력], night = 밤의 보통 전투 (적별 배율 night_unit_mult가 걸림),
## companions = 맞서는 동료 수 (lone_weight)
func foes(ids: Array[String], level: int, mult: Array = [1.0, 1.0], night: bool = false, companions: int = 3) -> float:
	var dark: DarkRules = DarkRules.kept()
	var rows: Array[Array] = []
	var lone: float = 0.0
	for id in ids:
		var path: String = "res://data/enemies/%s.tres" % id
		var base: UnitData = load(path) as UnitData if ResourceLoader.exists(path) else null
		if base == null:
			continue
		var unit_mult: Array = dark.night_unit_mult.get(id, [1.0, 1.0]) if night else [1.0, 1.0]
		var data: UnitData = BattleOutcome.prologue_scale(DarkBattleLogic.scale_enemy_dark(base, level, dark), float(mult[0]) * float(unit_mult[0]), float(mult[1]) * float(unit_mult[1]))
		var dps: float = data.attack * dark.enemy_damage_mult / dark.deal_mult / maxf(data.beat, 0.5)
		var weight: float = float(foe_weight.get(id, 1.0))
		lone += float(lone_weight.get(id, 0.0))
		rows.append([data.max_hp * (1.0 + foe_defense * data.defense) * weight, dps * weight, data.max_hp / maxf(dps, 0.01)])
	if rows.is_empty():
		return 0.0
	return sqrt(maxf(_stand(rows, foe_order, 0.0), 0.0)) * foe_scale * pow(3.0 / maxi(companions, 1), lone / rows.size())


## 해골에만 걸리는 보정 (실제 전투의 적 세기는 그대로)
func skull_mult(ids: Array[String], companions: int) -> float:
	var sum: float = 0.0
	for id in ids:
		sum += log(float(skull_weight.get(id, 1.0)))
	return exp(sum / maxi(ids.size(), 1)) * (skull_solo if companions == 1 else 1.0)


## Σ 한 명의 버티는 양 × 그때 서 있는 편의 초당 피해 (무른 쪽부터 쓰러짐). steady = 끝까지 때리는 몫 (영주)
func _stand(rows: Array[Array], order: float, steady: float) -> float:
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[2] < b[2])
	var all: float = 0.0
	for row in rows:
		all += row[1]
	var left: float = all
	var sum: float = 0.0
	for row in rows:
		sum += row[0] * (lerpf(all, left, order) + steady)
		left -= row[1]
	return sum


## 비율 → 위험도 0 ~ 3, 4 = 위험
func skulls(ratio: float) -> int:
	var chance: float = win_chance(ratio)
	for i in skull_chances.size():
		if chance >= skull_chances[i]:
			return i
	return skull_chances.size()


## 비율로 어림한 승률 0 ~ 1
func win_chance(ratio: float) -> float:
	return 1.0 / (1.0 + pow(maxf(ratio, 0.001), win_steep))
