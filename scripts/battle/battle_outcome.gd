class_name BattleOutcome
extends RefCounted
## 전투 결과 틀 (C-203 10-2): 밖 (RunState · NightMapLogic · 보상 · 리포트)이 전투에서 읽는 것만 모은 부모.
## 옛 전투 BattleLogic과 새 전투 DarkBattleLogic이 둘 다 이것을 따른다 — 웹으로 치면 두 구현이 같이 지키는 인터페이스 + 같이 쓰는 정산 함수.
## 만들기는 각자 `from_encounter(encounter, run)` (돌려주는 타입이 달라 여기엔 없음).
## 단계 6에서 옛 전투를 지우면 「옛 전투만」 표시가 붙은 값도 같이 지운다.

## RETREAT (철수) = 새 전투 「빛에 밀려남」. 옛 전투는 안 씀. 숫자는 저장 · 비교에 쓰이니 끝에만 붙임
enum Result { ONGOING, VICTORY, DEFEAT, RETREAT }

var rules: BattleRules
## 양쪽 모두 (새 전투는 무대에 없는 영주도 들어 있음: 경험치 · 이어지는 HP 정산용)
var units: Array[BattleUnit] = []
## 전투가 시작되고 흐른 시간 (초)
var time: float = 0.0

## 순서 유지용 목록 + 남은 개수
var items: Array[ItemData] = []
var item_counts: Dictionary = {}

## 더 쓴 밤 시간 (분): 옛 전투 「동이 터온다」 · 새 전투 철수 +60. 밤 지도가 밤 시간에서 뺀다
var extra_minutes: int = 0
## 갈증 게이지 (C-128): 밤 동안 이어짐 (EncounterData.thirst → 끝나면 런이 받아 감)
var thirst_gauge: float = 0.0
## 빠져나간 목격자 수 (밤 지도가 의심 +)
var witness_escaped: int = 0
## 칙령 「불사의 관」 · 「영지의 기도」가 이 전투에서 발동했나 → RunState가 그 밤엔 다시 안 넘김
var coffin_used: bool = false
var prayer_used: bool = false
## 옛 전투만 (C-126 피의 기억): 이 전투에서 얻은 기억 (적 종류 id)
var memories_gained: Array[String] = []

## 금화 · 피 보상 배율 (C-097 밤 지도 방향 규칙, EncounterData)
var gold_mult: float = 1.0
var blood_mult: float = 1.0
## 경험치 배율 (C-203 8-1 반복 사냥, EncounterData.exp_mult)
var exp_mult: float = 1.0
## 피 보상 단계 (C-050): 0이면 적 데이터의 reward_blood, 1~3이면 분류 × 단계 표 (rules.blood_by_kind)
var blood_stage: int = 0
## 「이긴 이유」: "이름|종류" → 수치. 종류 cover · block · heal · kill
var stats: Dictionary = {}


# ── 결과 ──────────────────────────────────────────────

func get_result() -> Result:
	return Result.ONGOING


func is_over() -> bool:
	return get_result() != Result.ONGOING


## 0.1초 진행 (각 전투가 구현)
func step() -> void:
	pass


## 테스트 · 밸런스용: 초만큼 진행 (끝나면 멈춤)
func run_for(seconds: float) -> void:
	var steps: int = roundi(seconds / rules.tick)
	for i in steps:
		if is_over():
			return
		step()


## 화면 없이 끝까지 (즉결 · 리포트 · 테스트). 안전 상한 초
func run_to_end(max_seconds: float = 900.0) -> void:
	run_for(max_seconds)


## 전투 시간 0:32
func time_text() -> String:
	var total: int = floori(time)
	return "%d:%02d" % [total / 60, total % 60]


# ── 사람 ──────────────────────────────────────────────

## 새 전투에선 무대에 없는 영주 값
func get_lord() -> BattleUnit:
	for unit in units:
		if unit.data.is_lord:
			return unit
	return null


## 부상으로 쓰러진 동료 (전투 후 영지 병원으로)
func get_injured_companions() -> Array[BattleUnit]:
	return _filter(units, func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.PLAYER and not u.data.is_lord and u.hp <= 0)


func get_subdued_enemies() -> Array[BattleUnit]:
	return _filter(units, func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.ENEMY and u.subdued)


func get_defeated_enemies() -> Array[BattleUnit]:
	return _filter(units, func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.ENEMY and not u.is_active() and not u.escaped)


## 전리품을 주는 적: 쓰러뜨린 적 (제압한 적은 포로가 되므로 피·금화·재료 없음, dungeon.md 1장)
func get_looted_enemies() -> Array[BattleUnit]:
	return _filter(units, func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.ENEMY and not u.is_active() and not u.escaped and not u.subdued)


## 스스로 도망친 · 빠져나간 적 (전리품 없음)
func get_escaped_enemies() -> Array[BattleUnit]:
	return _filter(units, func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.ENEMY and u.escaped)


# ── 보상 (옛 · 새 전투가 같은 식) ─────────────────────

## 보상을 받는 결과인가: 승리. 새 전투는 철수도 (그때까지 쓰러뜨린 적의 몫만)
func _rewards_open() -> bool:
	return get_result() == Result.VICTORY


## 경험치 배율: 옛 전투는 광폭화 시간 이후 승리면 −20%. 새 전투는 그대로
func _exp_ratio() -> float:
	return 1.0


func get_reward_blood() -> int:
	var total: int = 0
	for unit in get_looted_enemies():
		total += blood_of(unit.data)
	if blood_mult != 1.0:  # 남 지하 층 (C-097)
		total = roundi(total * blood_mult)
	return total


## 쓰러뜨린 적의 보상을 합친다 (제압한 적은 포로라 없음). "가죽 1" + "가죽 1" → "가죽 2"
func get_reward_items() -> PackedStringArray:
	var totals: Dictionary = {}
	for unit in get_looted_enemies():
		for entry in unit.data.reward_items:
			var parts: PackedStringArray = entry.rsplit(" ", true, 1)
			var item_name: String = parts[0]
			var count: int = int(parts[1]) if parts.size() == 2 and parts[1].is_valid_int() else 1
			totals[item_name] = totals.get(item_name, 0) + count
	var list: PackedStringArray = []
	for item_name: String in totals:
		list.append("%s %d" % [item_name, totals[item_name]])
	return list


## 쓰러뜨린 적의 금화 (보상을 받는 결과일 때만, 제압한 적 제외)
func get_reward_gold() -> int:
	if not _rewards_open():
		return 0
	var total: int = 0
	for unit in get_looted_enemies():
		total += unit.data.reward_gold
	if units.any(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.PLAYER and _opt(u, "loot_gold_10")):  # 도적의 장갑 (C-056)
		total = roundi(total * 1.1)
	if units.any(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.PLAYER and _opt(u, "book_bandit")):  # 피의 도감 도적 쪽 완성 (C-126)
		total = roundi(total * 1.2)
	if gold_mult != 1.0:  # 동 큰길 (C-097)
		total = roundi(total * gold_mult)
	return total


## 참가자 한 명이 받는 경험치 (보상을 받는 결과일 때만). 쓰러진 동료는 exp_for()에서 절반
func get_reward_exp() -> int:
	if not _rewards_open():
		return 0
	var total: int = 0
	for unit in get_defeated_enemies():
		total += unit.data.reward_exp
	var ratio: float = _exp_ratio()
	if ratio != 1.0:
		total = floori(total * ratio)
	if exp_mult != 1.0:
		total = floori(total * exp_mult)
	return total


## 이 아군이 받는 경험치
func exp_for(unit: BattleUnit) -> int:
	var amount: int = get_reward_exp()
	return floori(amount * rules.exp_downed_ratio) if unit.hp <= 0 else amount


## 영주 집으로 가는 피 (전리품). 보상을 받는 결과일 때만
func get_blood_to_storage() -> int:
	return get_reward_blood() if _rewards_open() else 0


## 적 하나의 피 보상 (C-050): 단계가 정해져 있으면 분류 × 단계, 보스는 단계별, 정예는 × N
func blood_of(data: UnitData) -> int:
	return stage_blood(data, blood_stage, rules)


## 단계 표로 본 적 하나의 피 (화면 없는 곳에서도: 밤 지도 피 냄새). stage 0이면 데이터 값
static func stage_blood(data: UnitData, stage: int, p_rules: BattleRules) -> int:
	if stage <= 0 or p_rules == null:
		return data.reward_blood
	var i: int = clampi(stage - 1, 0, 2)
	if data.tier == BattleTypes.Tier.BOSS:
		return p_rules.blood_boss[mini(i, p_rules.blood_boss.size() - 1)]
	var kind: String = blood_kind(data.faction)
	if kind == "":
		return 0
	var values: Array = p_rules.blood_by_kind.get(kind, [0])
	var value: int = int(values[mini(i, values.size() - 1)])
	return value * (p_rules.blood_elite_mult if data.tier == BattleTypes.Tier.ELITE else 1)


## 전투력 (C-051 10장, 위험도 해골용 · 화면엔 안 보임): HP × 공격 ÷ 박자 × (1 + 스킬 0.1개씩).
## 적은 적 HP 배율 · 적 피해 배율 · 적 레벨을 넣어서. 임시 식 (C-004)
static func unit_power(data: UnitData, is_enemy: bool, p_rules: BattleRules, level: int = 1) -> float:
	var d: UnitData = scale_enemy(data, level, p_rules) if is_enemy else data
	var attack: float = d.attack * (p_rules.enemy_damage_mult if is_enemy else 1.0)
	return d.max_hp * attack / maxf(d.beat, 0.5) * (1.0 + 0.1 * d.skills.size())


## 적 faction → 피 분류: beast · human · church ("" = 피 없음)
static func blood_kind(faction: String) -> String:
	match faction:
		"beast":
			return "beast"
		"church":
			return "church"
		"bandit", "empire", "hunter", "human", "dwarf":
			return "human"
	return ""


# ── 피해 공식 (battle.md 2장, 옛 · 새 전투가 같이 씀) ──

## 한 대의 피해: 기본 피해 × 무작위 × 약점 × 치명타 − 방어력, 그래도 그 값의 min_ratio는 들어감.
## raw = 공격력 × 배율 (버프 · 약화를 곱한 뒤) · roll = 무작위 (1 ± 편차) · weak_mult · crit_mult = 해당 없으면 1.0.
## 피해 감소 · 취약 같은 곱은 부른 쪽이 이 뒤에
static func hit_damage(raw: float, roll: float, weak_mult: float, crit_mult: float, armor: float, min_ratio: float) -> float:
	raw *= roll
	raw *= weak_mult
	raw *= crit_mult
	return maxf(raw - armor, raw * min_ratio)


# ── 전투 준비 도우미 ──────────────────────────────────

## 서장 전투 (C-146): 레벨 성장 뒤 HP · 공격력 배율. 1이면 그대로
static func prologue_scale(data: UnitData, hp_mult: float, atk_mult: float) -> UnitData:
	if is_equal_approx(hp_mult, 1.0) and is_equal_approx(atk_mult, 1.0):
		return data
	var weak: UnitData = data.duplicate()
	weak.max_hp = maxi(roundi(data.max_hp * hp_mult), 1)
	weak.attack = maxi(roundi(data.attack * atk_mult), 1)
	return weak


## 적 사본: 적 HP 배율 (C-051 1장) + 적 레벨 (HP · 공격 · 경험치). 같은 적은 같은 사본을 써야 이름이 A, B로 나뉜다
static func scale_enemy(base: UnitData, level: int, p_rules: BattleRules) -> UnitData:
	var lv: int = maxi(level, 1)
	if lv <= 1 and is_equal_approx(p_rules.enemy_hp_mult, 1.0):
		return base
	var copy: UnitData = base.duplicate()
	copy.level = lv
	copy.max_hp = roundi(base.max_hp * p_rules.enemy_hp_mult * (1.0 + p_rules.enemy_hp_per_level * (lv - 1)))
	copy.attack = roundi(base.attack * (1.0 + p_rules.enemy_atk_per_level * (lv - 1)))
	copy.reward_exp = roundi(base.reward_exp * (1.0 + p_rules.enemy_exp_per_level * (lv - 1)))  # C-144
	return copy


## 전투에 나가는 파티원 i: 그 밤의 레벨 + 장착한 스킬 카드
static func party_member(encounter: EncounterData, i: int) -> UnitData:
	var level: int = encounter.party_levels[i] if i < encounter.party_levels.size() else 1
	var data: UnitData = encounter.party[i].at_level(level)
	if i < encounter.party_cards.size():
		var list: Array[SkillData] = data.skills.duplicate()
		for card_id in encounter.party_cards[i].split("|", false):
			var card: SkillData = load("res://data/skills/%s.tres" % card_id.strip_edges())
			if card == null:
				push_error("%s: 없는 스킬 카드 '%s'" % [encounter.title, card_id])
				continue
			list.append(card.upgraded_for(level))
		data.skills = list
	return data


## 같은 데이터의 유닛이 둘 이상이면 이름 뒤에 A, B, C…
static func _name_duplicates(list: Array[BattleUnit]) -> void:
	var counts: Dictionary = {}
	for unit in list:
		counts[unit.data] = counts.get(unit.data, 0) + 1
	var seen: Dictionary = {}
	for unit in list:
		if counts[unit.data] > 1:
			var index: int = seen.get(unit.data, 0)
			unit.name_suffix = " " + char(65 + index)
			seen[unit.data] = index + 1


# ── 도우미 ────────────────────────────────────────────

## 장신구 효과가 있나 (C-056, UnitData.gear_options)
func _opt(unit: BattleUnit, id: String) -> bool:
	return unit != null and unit.data.gear_options.has(id)


func _team_active(team: BattleUnit.Team) -> bool:
	return units.any(func(u: BattleUnit) -> bool: return u.team == team and u.is_active())


## Array.filter()는 타입 없는 배열을 돌려줘서, typed 배열로 받으려면 이걸 쓴다
static func _filter(list: Array[BattleUnit], condition: Callable) -> Array[BattleUnit]:
	var result: Array[BattleUnit] = []
	for unit in list:
		if condition.call(unit):
			result.append(unit)
	return result


## 화면 · 로그용 초: 2.5 → "2.5", 4.0 → "4"
static func _sec(seconds: float) -> String:
	return str(roundi(seconds)) if is_equal_approx(seconds, roundf(seconds)) else "%.1f" % seconds
