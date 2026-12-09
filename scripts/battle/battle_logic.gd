class_name BattleLogic
extends RefCounted
## 전열·후열 턴제 전투 규칙 (docs/systems/battle.md v0.6, C-045 반자동).
## 화면을 전혀 모르기 때문에 테스트에서 그대로 돌릴 수 있다.
##
## 진영 턴 (battle.md 3장): 속도 없음. 아군 턴 ↔ 적 턴을 번갈아 하고, 둘을 합쳐 1라운드.
## 사용 흐름 (화면 쪽):
##   while logic.next_side():               # 지금 진영 턴을 끝내고 다음 진영 턴 시작. 전투가 끝났으면 false
##     아군 턴 → 영주 차례: 플레이어가 use_skill / defend / use_item / swap / subdue / set_focus
##                 ([자동]이면 lord_auto_step(lord)를 false가 나올 때까지)
##               "턴 종료" → end_lord_turn() → get_companion_order()의 동료마다 companion_step()을 false까지
##               그다음 next_side() (캐릭터마다 남은 행동력 1까지 이월)
##     적 턴   → get_enemy_turn_order()의 적마다 ai_step(enemy)를 false가 나올 때까지 반복
##   flee()는 아군 모두의 남은 행동력을 쓰고 아군 턴을 끝낸다 (동료도 행동하지 않음)

signal message(text: String)
## 상태가 바뀌었으니 화면을 다시 그리라는 신호
signal changed

enum Result { ONGOING, VICTORY, DEFEAT, FLED }

var rules: BattleRules
var units: Array[BattleUnit] = []
var round_number: int = 0
## 지금 진영 턴인 쪽
var side: BattleUnit.Team = BattleUnit.Team.PLAYER
## true면 적 턴부터 (기습당함). 라운드는 선제 진영의 턴에서 시작한다
var enemy_first: bool = false
## 지금 행동 중인 유닛 (화면 강조용)
var current: BattleUnit = null

var fled: bool = false
## 이번 전투에서 실패한 도망 횟수 (성공 확률 +25%씩)
var flee_failures: int = 0

## 순서 유지용 목록 + 남은 개수
var items: Array[ItemData] = []
var item_counts: Dictionary = {}

var rng: RandomNumberGenerator = RandomNumberGenerator.new()

## 장기전으로 더 쓴 필드 시간 (분). 필드 단계에서 밤 시간에서 뺀다
var extra_minutes: int = 0

## 기습 성공: 적은 첫 적 턴에 행동하지 못한다
var ambush: bool = false
## 영지 건물의 밤 보너스 (day-play.md 3장 기둥 ①)
var bonuses: PackedStringArray = []
## 은 해독약 (C-016): 이 전투 동안 교회 세력에게 받는 피해 −N%
var silver_guard_pct: int = 0

## 이 전투의 적 레벨 (부르기로 나온 적도 같은 레벨)
var enemy_level: int = 1
## 피 보상 단계 (C-050): 0이면 적 데이터의 reward_blood, 1~3이면 분류 × 단계 표 (rules.blood_by_kind)
var blood_stage: int = 0
## 영주 각성 3번째 (C-050): 갈증 구간 +N (50% → 60% · 30% → 40%)
var thirst_shift: float = 0.0
## 도망 못 하는 전투 (사냥꾼의 밤, C-050)
var no_flee: bool = false
var _scaled_enemies: Dictionary = {}

## 진영 턴이 진행 중인가 (처음 next_side() 전에는 false)
var _side_active: bool = false

## 집중 공격 (battle.md 0장): 이번 아군 턴에 동료가 먼저 노릴 적. 아군 턴마다 1번, 행동력 0
var focus_target: BattleUnit = null
var focus_used: bool = false
## 영주 차례가 끝났는가 (동료 자동 행동 중). 이때 영주가 받은 행동력 +는 다음 영주 차례로
var lord_turn_done: bool = false
## [자동] 영주 AI가 멈춘 이유 (제압할 수 있는 적이 생김). 화면이 알림을 띄우고 자동을 끈다
var auto_stop_reason: String = ""
## 「이긴 이유」 (battle.md 0장): "이름|종류" → 수치. 종류 cover · block · heal · kill
var stats: Dictionary = {}


## run이 있으면 그 런에서 배운 카드·이어지는 HP·부상을 쓴다 (없으면 테스트 전투: party_cards 고정)
static func from_encounter(encounter: EncounterData, run: RunState = null) -> BattleLogic:
	var list: Array[BattleUnit] = []
	for i in encounter.party.size():
		var data: UnitData = run.party_member(encounter, i) if run != null else party_member(encounter, i)
		if data == null:
			continue  # 부상으로 이번 밤엔 못 나감
		var unit := BattleUnit.new(data, BattleUnit.Team.PLAYER, encounter.party_slots[i])
		if run != null:
			unit.hp = run.carried_hp(data)
			unit.stance = run.stance_of(data.id)
		list.append(unit)
	var rules: BattleRules = encounter.rules if encounter.rules != null else BattleRules.new()
	var scaled: Dictionary = {}
	for i in encounter.enemies.size():
		var base: UnitData = encounter.enemies[i]
		if not scaled.has(base):
			scaled[base] = scale_enemy(base, encounter.enemy_level, rules)
		list.append(BattleUnit.new(scaled[base], BattleUnit.Team.ENEMY, encounter.enemy_slots[i]))
	_name_duplicates(list)
	var logic := BattleLogic.new(list, encounter.rules)
	logic.enemy_first = encounter.enemy_first
	logic.ambush = encounter.ambush
	logic.no_flee = encounter.no_flee
	logic.bonuses = encounter.bonuses
	logic.enemy_level = encounter.enemy_level
	logic._scaled_enemies = scaled
	if run != null and run.territory != null:  # 피 보상은 영지 단계 표로 · 영주 각성 3 (C-050)
		logic.blood_stage = run.territory.stage
		logic.thirst_shift = run.awakening_thirst_shift()
	for i in encounter.items.size():
		logic.add_item(encounter.items[i], encounter.item_counts[i])
	return logic


## 적 레벨 사본 (1이면 원본 그대로). 같은 적은 같은 사본을 써야 이름이 A, B로 나뉜다
static func scale_enemy(base: UnitData, level: int, rules: BattleRules) -> UnitData:
	if level <= 1:
		return base
	var copy: UnitData = base.duplicate()
	copy.level = level
	copy.max_hp = roundi(base.max_hp * (1.0 + rules.enemy_hp_per_level * (level - 1)))
	copy.attack = roundi(base.attack * (1.0 + rules.enemy_atk_per_level * (level - 1)))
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


func _init(p_units: Array[BattleUnit], p_rules: BattleRules = null) -> void:
	units = p_units
	rules = p_rules if p_rules != null else BattleRules.new()


func add_item(item: ItemData, count: int) -> void:
	if not items.has(item):
		items.append(item)
		item_counts[item] = 0
	item_counts[item] += count


# ── 턴 진행 ───────────────────────────────────────────

## 지금 진영 턴을 끝내고(남은 행동력 이월) 다음 진영 턴을 시작한다. 전투가 끝났으면 false.
## 아군 턴인데 행동할 수 있는 아군이 없으면(전원 기절 등) 그 턴은 건너뛰지 않고 그대로 돌려준다 — 화면이 바로 다음으로 넘긴다
func next_side() -> bool:
	if _side_active:
		_end_side(side)
	current = null
	if is_over():
		changed.emit()
		return false
	var first: BattleUnit.Team = BattleUnit.Team.ENEMY if enemy_first else BattleUnit.Team.PLAYER
	if not _side_active:
		_start_battle()
		side = first
	else:
		side = _other(side)
	if side == first:
		if round_number > 0:
			_end_round()
		round_number += 1
		message.emit("── %d라운드 ──" % round_number)
	_side_active = true
	message.emit("[%s 턴]" % ("아군" if side == BattleUnit.Team.PLAYER else "적"))
	_begin_side(side)
	if side == BattleUnit.Team.PLAYER and round_number == 1 and not enemy_first and bonuses.has("first_turn_ap_1"):
		for unit in _active_where(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.PLAYER):
			unit.ap += 1
		message.emit("사냥막의 덫 덕분에 먼저 움직인다! (첫 턴 행동력 +1)")
	if side == BattleUnit.Team.PLAYER:
		focus_target = null
		focus_used = false
		lord_turn_done = false
		plan_intents()
	changed.emit()
	return not is_over()


## 이번 아군 턴에 아직 행동력이 남은 아군 (자리 순)
func get_ready_allies() -> Array[BattleUnit]:
	if side != BattleUnit.Team.PLAYER:
		return []
	return _by_slot(_active_where(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.PLAYER and u.ap > 0))


## 동료가 자동으로 행동하는 순서: 자리 순 (battle.md 0장). 영주는 빼고
func get_companion_order() -> Array[BattleUnit]:
	return _by_slot(_active_where(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.PLAYER and not u.data.is_lord))


## 영주 차례를 끝낸다 (턴 종료). 이 뒤로 동료가 자동 행동
func end_lord_turn() -> void:
	lord_turn_done = true
	current = null
	changed.emit()


## 동료 자동 행동을 한 번에 끝까지 (테스트·밸런스용, 화면은 한 행동씩 연출)
func run_companions() -> void:
	end_lord_turn()
	for unit in get_companion_order():
		var guard: int = 0
		while guard < 10 and unit.is_active() and companion_step(unit):
			guard += 1


## 적 턴에 행동하는 순서: 자리 순 (앞줄 왼쪽부터, 그다음 뒷줄)
func get_enemy_turn_order() -> Array[BattleUnit]:
	return _by_slot(_active_where(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.ENEMY))


func get_result() -> Result:
	var lord: BattleUnit = get_lord()
	if lord != null and not lord.is_active():
		return Result.DEFEAT
	if not _team_active(BattleUnit.Team.PLAYER):
		return Result.DEFEAT
	if fled:
		return Result.FLED
	if not _team_active(BattleUnit.Team.ENEMY):
		return Result.VICTORY
	return Result.ONGOING


func is_over() -> bool:
	return get_result() != Result.ONGOING


func get_lord() -> BattleUnit:
	for unit in units:
		if unit.data.is_lord:
			return unit
	return null


# ── 전투 후 정산 ──────────────────────────────────────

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


## 스스로 도망친 적 (전리품 없음)
func get_escaped_enemies() -> Array[BattleUnit]:
	return _filter(units, func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.ENEMY and u.escaped)


func get_reward_blood() -> int:
	var total: int = 0
	for unit in get_looted_enemies():
		total += blood_of(unit.data)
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


## 쓰러뜨린 적의 금화 (승리했을 때만, 제압한 적 제외)
func get_reward_gold() -> int:
	if get_result() != Result.VICTORY:
		return 0
	var total: int = 0
	for unit in get_looted_enemies():
		total += unit.data.reward_gold
	return total


## 참가자 한 명이 받는 경험치 (승리했을 때만). 광폭화 라운드 이후 승리면 -20%. 쓰러진 동료는 exp_for()에서 절반
func get_reward_exp() -> int:
	if get_result() != Result.VICTORY:
		return 0
	var total: int = 0
	for unit in get_defeated_enemies():
		total += unit.data.reward_exp
	if round_number >= rules.enrage_round:
		total = floori(total * rules.exp_long_fight_ratio)
	return total


## 이 아군이 받는 경험치
func exp_for(unit: BattleUnit) -> int:
	var amount: int = get_reward_exp()
	return floori(amount * rules.exp_downed_ratio) if unit.hp <= 0 else amount


## 영주 집으로 가는 피 (전리품). 승리했을 때만. 도망치면 아무것도 없다 (battle.md 4장)
func get_blood_to_storage() -> int:
	return get_reward_blood() if get_result() == Result.VICTORY else 0


# ── 조회 ──────────────────────────────────────────────

func unit_at(team: BattleUnit.Team, slot: int) -> BattleUnit:
	for unit in units:
		if unit.team == team and unit.slot == slot and unit.is_active():
			return unit
	return null


func allies_of(unit: BattleUnit) -> Array[BattleUnit]:
	return _active_where(func(u: BattleUnit) -> bool: return u.team == unit.team)


## 공격할 수 있는 상대. 매혹된 유닛은 자기 편(자신 제외)을 노린다.
func foes_of(unit: BattleUnit) -> Array[BattleUnit]:
	if unit.has_status(BattleTypes.Status.CHARM):
		return _active_where(func(u: BattleUnit) -> bool: return u.team == unit.team and u != unit)
	return _active_where(func(u: BattleUnit) -> bool: return u.team != unit.team)


## 이 스킬을 지금 못 쓰는 이유. 쓸 수 있으면 빈 문자열.
func skill_block_reason(actor: BattleUnit, skill: SkillData) -> String:
	if actor.cooldowns.get(skill, 0) > 0:
		return "대기 %d" % actor.cooldowns[skill]
	if actor.ap < skill.ap_cost:
		return "행동력 부족"
	if skill.usable_row == BattleTypes.Row.FRONT and not actor.is_front():
		return "앞줄에서만"
	if skill.usable_row == BattleTypes.Row.BACK and actor.is_front():
		return "뒷줄에서만"
	if skill.cost_type == BattleTypes.Cost.HP_PCT and actor.hp < hp_cost(actor, skill):
		return "HP 부족"
	if get_skill_targets(actor, skill).is_empty():
		return "대상 없음"
	return ""


## 피의 권능: 최대 HP의 N% (소수점 버림)
func hp_cost(actor: BattleUnit, skill: SkillData) -> int:
	var pct: int = skill.cost
	if actor.data.is_lord and bonuses.has("hp_cost_minus_1"):
		pct = maxi(pct - 1, 0)  # 혈창고 3레벨
	if actor.data.is_lord and bonuses.has("hp_cost_minus_2"):
		pct = maxi(pct - 2, 0)  # 진한 피 (C-011)
	return floori(actor.data.max_hp * pct / 100.0)


## 갈증 (bloodlines.md 2장): 영주 HP 50% 이하 +20%, 30% 이하 +40%. 피해를 계산할 때마다 판정
func thirst_bonus(unit: BattleUnit) -> float:
	if not unit.data.is_lord:
		return 0.0
	var ratio: float = unit.hp_ratio()
	if ratio <= rules.thirst_ratio_2 + thirst_shift:
		return rules.thirst_bonus_2
	if ratio <= rules.thirst_ratio_1 + thirst_shift:
		return rules.thirst_bonus_1
	return 0.0


func can_use_skill(actor: BattleUnit, skill: SkillData) -> bool:
	return skill_block_reason(actor, skill) == ""


func get_skill_targets(actor: BattleUnit, skill: SkillData) -> Array[BattleUnit]:
	match skill.target:
		BattleTypes.Target.ENEMY_ONE, BattleTypes.Target.ENEMY_ALL:
			var foes: Array[BattleUnit] = foes_of(actor)
			if skill.has_effect(BattleTypes.Effect.CHARM):
				foes = _filter(foes, func(u: BattleUnit) -> bool: return not u.data.is_boss)
			if skill.target == BattleTypes.Target.ENEMY_ONE and skill.reach == BattleTypes.Reach.MELEE:
				var front: Array[BattleUnit] = _filter(foes, func(u: BattleUnit) -> bool: return u.is_front())
				if not front.is_empty():
					foes = front
			if skill.target == BattleTypes.Target.ENEMY_ONE:
				# 도발: 노릴 수 있는 적 중에 도발한 캐릭터가 있으면 그 캐릭터만
				var taunting: Array[BattleUnit] = _filter(foes, func(u: BattleUnit) -> bool: return u.has_status(BattleTypes.Status.TAUNT))
				if not taunting.is_empty():
					return taunting
			return foes
		BattleTypes.Target.ALLY_ONE:
			var allies: Array[BattleUnit] = allies_of(actor)
			# 수호·행동력 주기는 다른 아군에게만
			if skill.has_effect(BattleTypes.Effect.COVER) or skill.has_effect(BattleTypes.Effect.AP_UP):
				allies.erase(actor)
			return allies
		BattleTypes.Target.ALLY_ALL:
			return allies_of(actor)
		_:
			var self_only: Array[BattleUnit] = [actor]
			return self_only


func defend_block_reason(actor: BattleUnit) -> String:
	if actor.ap < rules.ap_defend:
		return "행동력 부족"
	if actor.defended_this_turn:
		return "이번 턴에 이미 함"
	return ""


## 반격 패시브 (battle.md 4장): 볼크 · 가렛 · 루, 앞줄에 있을 때 늘 켜져 있다
func has_counter(unit: BattleUnit) -> bool:
	return rules.counter_jobs.has(unit.data.job) and unit.is_front() and unit.is_active()


func item_block_reason(actor: BattleUnit, item: ItemData) -> String:
	if not actor.data.is_lord:
		return "영주만"
	if actor.ap < rules.ap_item:
		return "행동력 부족"
	if item_counts.get(item, 0) <= 0:
		return "없음"
	if item.escape and not can_flee():
		return "보스전 불가"
	return ""


func get_item_targets(actor: BattleUnit, item: ItemData) -> Array[BattleUnit]:
	if item.self_only:
		var self_only: Array[BattleUnit] = [actor]
		return self_only
	return allies_of(actor)


## 자리 바꾸기로 갈 수 있는 칸: 인접한 칸 (아군이 있으면 맞바꾸고, 비어 있으면 이동)
func get_swap_slots(actor: BattleUnit) -> Array[int]:
	var slots: Array[int] = []
	if not actor.data.is_lord or actor.ap < rules.ap_swap:
		return slots
	for slot: int in BattleTypes.ADJACENT_SLOTS.get(actor.slot, []):
		slots.append(slot)
	return slots


## 제압할 수 있는 적: 인간형이고 HP가 20% 이하
func get_subdue_targets(actor: BattleUnit) -> Array[BattleUnit]:
	if not actor.data.is_lord or actor.ap < rules.ap_subdue:
		return []
	return _filter(foes_of(actor), _is_subduable)


func _is_subduable(u: BattleUnit) -> bool:
	return u.team == BattleUnit.Team.ENEMY and u.data.humanoid and u.hp_ratio() <= rules.subdue_hp_ratio


func can_flee() -> bool:
	return not no_flee and not units.any(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.ENEMY and u.is_active() and u.data.is_boss)


## 도망 성공 확률: 첫 시도 50%, 실패할 때마다 +25% (battle.md 4장)
func flee_chance() -> float:
	return clampf(rules.flee_base_chance + flee_failures * rules.flee_chance_per_failure, 0.0, 1.0)


# ── 행동 ──────────────────────────────────────────────

func use_skill(actor: BattleUnit, skill: SkillData, target: BattleUnit = null) -> void:
	actor.ap -= skill.ap_cost
	_pay_cost(actor, skill)
	var wait: int = skill_cooldown(skill)
	if wait > 0:
		actor.cooldowns[skill] = wait
	if not skill.is_basic_attack:
		message.emit("%s의 「%s」!" % [actor.get_display_name(), skill.display_name])

	match skill.target:
		BattleTypes.Target.ENEMY_ONE:
			if skill.deals_damage():
				var multi: SkillEffect = skill.get_effect(BattleTypes.Effect.MULTI_HIT)
				var hits: int = maxi(multi.value, 1) if multi != null else 1
				for i in hits:
					if not target.is_active() or not actor.is_active():
						break
					_hit(actor, skill, target)
			else:
				_apply_effects(actor, skill, target)
		BattleTypes.Target.ENEMY_ALL:
			for foe in foes_of(actor):
				if not actor.is_active():
					break  # 반격에 쓰러졌다
				_hit(actor, skill, foe)
		BattleTypes.Target.ALLY_ONE:
			_apply_effects(actor, skill, target)
		BattleTypes.Target.SELF:
			_apply_effects(actor, skill, actor)
		BattleTypes.Target.ALLY_ALL:
			for ally in allies_of(actor):
				_apply_effects(actor, skill, ally)
	# 공격 스킬에 붙은 버프(도발·공격↑ 등)는 쓴 사람에게
	if skill.deals_damage() and actor.is_active():
		for e in skill.effects:
			if SELF_EFFECTS.has(e.effect) and rng.randf() < e.chance:
				_apply_effect(actor, e, actor)
	changed.emit()


func defend(actor: BattleUnit) -> void:
	actor.ap -= rules.ap_defend
	actor.defending = true
	actor.defended_this_turn = true
	message.emit("%s: 방어 태세" % actor.get_display_name())
	changed.emit()


## 스킬을 쓴 뒤 기다리는 라운드: 동료는 대기 라운드(cooldown 열), 적은 재사용 대기 부품
func skill_cooldown(skill: SkillData) -> int:
	if skill.cooldown > 0:
		return skill.cooldown
	var e: SkillEffect = skill.get_effect(BattleTypes.Effect.COOLDOWN)
	return e.value if e != null else 0


## 집중 공격 (battle.md 0장): 이번 아군 턴에 동료가 이 적을 먼저 노린다. 턴당 1번, 행동력 0
func focus_block_reason() -> String:
	if side != BattleUnit.Team.PLAYER:
		return "아군 턴만"
	if focus_used:
		return "이번 턴에 이미 함"
	return ""


func set_focus(target: BattleUnit) -> void:
	focus_target = target
	focus_used = true
	message.emit("집중 공격: %s" % target.get_display_name())
	changed.emit()


func use_item(actor: BattleUnit, item: ItemData, target: BattleUnit) -> void:
	actor.ap -= rules.ap_item
	item_counts[item] -= 1
	var parts: PackedStringArray = []
	if item.heal > 0:
		parts.append("HP +%d" % _heal(target, item.heal))
	if item.heal_hp_pct > 0:
		parts.append("HP +%d" % _heal(target, floori(target.data.max_hp * item.heal_hp_pct / 100.0)))
	if item.silver_guard_pct > 0:
		silver_guard_pct = maxi(silver_guard_pct, item.silver_guard_pct)
		parts.append("교회에게 받는 피해 −%d%%" % item.silver_guard_pct)
	if item.escape and can_flee():
		for unit in allies_of(actor):
			unit.ap = 0
		fled = true
		parts.append("연기 속으로 도망쳤다!")
	message.emit("%s: %s 사용 → %s %s" % [actor.get_display_name(), item.display_name, target.get_display_name(), ", ".join(parts)])
	changed.emit()


func swap(actor: BattleUnit, slot: int) -> void:
	actor.ap -= rules.ap_swap
	var other: BattleUnit = unit_at(actor.team, slot)
	var from_slot: int = actor.slot
	actor.slot = slot
	if other != null:
		other.slot = from_slot
		message.emit("%s ↔ %s 자리 바꿈" % [actor.get_display_name(), other.get_display_name()])
	else:
		message.emit("%s: %s로 이동" % [actor.get_display_name(), _row_name(slot)])
	changed.emit()


func subdue(actor: BattleUnit, target: BattleUnit) -> void:
	actor.ap -= rules.ap_subdue
	target.subdued = true
	target.leave_field()
	message.emit("%s 제압! (전투 후 설득할 수 있다)" % BattleTypes.josa(target.get_display_name(), "을", "를"))
	changed.emit()


## 도망을 시도한다. 성공·실패와 관계없이 아군 모두의 남은 행동력을 쓴다 (이월도 없음). 성공하면 true
func flee(_actor: BattleUnit) -> bool:
	for unit in allies_of(_actor):
		unit.ap = 0
	var chance: float = flee_chance()
	if rng.randf() < chance:
		fled = true
		message.emit("도망쳤다! (확률 %d%%)" % roundi(chance * 100))
	else:
		flee_failures += 1
		message.emit("도망 실패… (확률 %d%%, 다음엔 %d%%)" % [roundi(chance * 100), roundi(flee_chance() * 100)])
	changed.emit()
	return fled


# ── 적 AI ─────────────────────────────────────────────

## 적의 행동 한 번. 행동했으면 true, 더 할 게 없으면 false (턴 끝)
func ai_step(actor: BattleUnit) -> bool:
	if actor.ap <= 0 or is_over():
		return false
	if actor.has_status(BattleTypes.Status.CHARM):
		actor.intent.clear()
		message.emit("%s: 매혹되어 제 편을 노린다!" % actor.get_display_name())
		return _ai_basic_attack(actor, BattleTypes.Ai.RANDOM)
	# 예고한 행동이 아직 할 수 있으면 그대로, 아니면 지금 다시 고른다
	var action: Dictionary = _next_intent(actor)
	if action.is_empty():
		action = _ai_choose(actor)
	if action.is_empty():
		return false
	if action.skill == null:
		defend(actor)
	else:
		use_skill(actor, action.skill, action.target)
	return true


## 적이 지금 할 행동 하나를 고른다 (실행은 하지 않음). {skill, target} — skill이 null이면 방어. 할 게 없으면 {}
func _ai_choose(actor: BattleUnit) -> Dictionary:
	var defend_ok: bool = defend_block_reason(actor) == ""
	# 도망 AI (도적 회계): 싸우지 않고 웅크린다. 실제로 빠지는 건 패시브 줄행랑
	if actor.data.ai == BattleTypes.Ai.FLEE:
		return {"skill": null, "target": actor} if defend_ok else {}
	# 인간형은 HP 30% 이하면 한 번 움직인 뒤 남은 행동력으로 방어 (enemies.md 4장 3번)
	var acted: bool = actor.ap < actor.data.max_ap
	if actor.data.humanoid and acted and actor.hp_ratio() <= rules.ai_defend_hp_ratio and defend_ok:
		return {"skill": null, "target": actor}
	# 1. 쓸 수 있는 스킬 먼저
	for skill in _ai_skill_order(actor):
		var target: BattleUnit = _ai_skill_target(actor, skill)
		if target != null:
			return {"skill": skill, "target": target}
	# 2. 남은 행동력으로 기본 공격
	var basic: SkillData = actor.data.basic_attack
	if can_use_skill(actor, basic):
		return {"skill": basic, "target": _ai_pick_target(actor, actor.data.ai, get_skill_targets(actor, basic), basic)}
	# 3. 할 게 없으면 방어
	return {"skill": null, "target": actor} if defend_ok else {}


# ── 동료 자동 · 영주 [자동] (battle.md 0장, C-045) ─────────

## 동료의 행동 한 번. 행동했으면 true, 더 할 게 없으면 false (그 동료 끝)
func companion_step(actor: BattleUnit) -> bool:
	if actor.ap <= 0 or is_over() or not actor.is_active():
		return false
	current = actor
	if actor.has_status(BattleTypes.Status.CHARM):
		message.emit("%s: 매혹되어 제 편을 노린다!" % actor.get_display_name())
		return _ai_basic_attack(actor, BattleTypes.Ai.RANDOM)
	var action: Dictionary = _companion_choose(actor)
	return _do_action(actor, action)


## [자동] 영주 「갈증 유지」의 행동 한 번. 제압할 수 있는 적이 생기면 멈추고 auto_stop_reason을 남긴다
func lord_auto_step(lord: BattleUnit) -> bool:
	if lord.ap <= 0 or is_over() or not lord.is_active():
		return false
	if not get_subdue_targets(lord).is_empty():
		auto_stop_reason = "제압할 수 있습니다"
		message.emit("제압할 수 있는 적이 있다 — [자동]을 끕니다")
		return false
	current = lord
	if lord.has_status(BattleTypes.Status.CHARM):
		return _ai_basic_attack(lord, BattleTypes.Ai.RANDOM)
	return _do_action(lord, _lord_auto_choose(lord))


func _do_action(actor: BattleUnit, action: Dictionary) -> bool:
	if action.is_empty():
		return false
	if action.skill == null:
		defend(actor)
	else:
		use_skill(actor, action.skill, action.target)
	return true


## 동료 한 명의 행동 고르기 (battle.md 0장 「동료 한 명의 행동」)
func _companion_choose(actor: BattleUnit) -> Dictionary:
	var defend_ok: bool = defend_block_reason(actor) == ""
	if actor.stance == BattleTypes.Stance.PROTECT and actor.hp_ratio() <= rules.protect_defend_hp_ratio and defend_ok:
		return {"skill": null, "target": actor}
	# ① 대기 0이고 조건이 맞는 스킬 (스킬 칸 순서, 성향에 따라 피해/보조 먼저)
	for skill in _companion_skill_order(actor):
		if not can_use_skill(actor, skill):
			continue
		var target: BattleUnit = _companion_skill_target(actor, skill)
		if target != null:
			return {"skill": skill, "target": target}
	# ② 기본 공격
	var basic: SkillData = actor.data.basic_attack
	if can_use_skill(actor, basic):
		return {"skill": basic, "target": _companion_pick_target(actor, get_skill_targets(actor, basic))}
	# ③ 남으면 방어 (공격 성향은 방어 안 함)
	if defend_ok and actor.stance != BattleTypes.Stance.AGGRESSIVE:
		return {"skill": null, "target": actor}
	return {}


## 스킬 칸 순서. 공격 성향은 피해 스킬 먼저, 보호 성향은 피해 없는 스킬(수호·회복·도발·버프) 먼저
func _companion_skill_order(actor: BattleUnit) -> Array[SkillData]:
	var damage: Array[SkillData] = []
	var support: Array[SkillData] = []
	for skill in actor.get_skills():
		if skill.deals_damage():
			damage.append(skill)
		else:
			support.append(skill)
	match actor.stance:
		BattleTypes.Stance.AGGRESSIVE:
			return damage + support
		BattleTypes.Stance.PROTECT:
			return support + damage
	return actor.get_skills()


## 이 스킬의 켜지는 조건이 맞으면 대상, 아니면 null (자신·전체 대상은 자신)
func _companion_skill_target(actor: BattleUnit, skill: SkillData) -> BattleUnit:
	var targets: Array[BattleUnit] = get_skill_targets(actor, skill)
	if targets.is_empty():
		return null
	var pool: Array[BattleUnit] = targets
	var pct: float = float(skill.ai_value) if skill.ai_value.is_valid_float() else 0.0
	match skill.ai_condition:
		BattleTypes.AiCondition.ALLY_HP_BELOW:
			var hurt: Array[BattleUnit] = _filter(allies_of(actor), func(u: BattleUnit) -> bool: return u.hp_ratio() * 100.0 <= pct)
			if hurt.is_empty():
				return null
			if skill.target == BattleTypes.Target.ALLY_ONE:
				pool = _filter(targets, func(u: BattleUnit) -> bool: return hurt.has(u))
		BattleTypes.AiCondition.LORD_HP_BELOW:
			var lord: BattleUnit = get_lord()
			if lord == null or not lord.is_active() or lord.hp_ratio() * 100.0 > pct:
				return null
			if skill.target == BattleTypes.Target.ALLY_ONE:
				pool = _filter(targets, func(u: BattleUnit) -> bool: return u == lord)
		BattleTypes.AiCondition.ENEMY_COUNT_FROM:
			if foes_of(actor).size() < int(pct):
				return null
		BattleTypes.AiCondition.ENEMY_HP_BELOW:
			pool = _filter(targets, func(u: BattleUnit) -> bool: return u.team != actor.team and u.hp_ratio() * 100.0 <= pct)
		BattleTypes.AiCondition.TARGET_HAS:
			var status: int = BattleTypes.STATUS_IDS.get(skill.ai_value, -1)
			pool = _filter(targets, func(u: BattleUnit) -> bool: return u.has_status(status))
	if pool.is_empty():
		return null
	match skill.target:
		BattleTypes.Target.SELF, BattleTypes.Target.ALLY_ALL, BattleTypes.Target.ENEMY_ALL:
			if skill.has_effect(BattleTypes.Effect.HEAL) and not allies_of(actor).any(func(u: BattleUnit) -> bool: return u.hp_ratio() < rules.ai_heal_hp_ratio):
				return null
			return actor
		BattleTypes.Target.ALLY_ONE:
			return _companion_ally_target(actor, skill, pool)
	if not skill.deals_damage() and _is_debuff(skill):
		pool = _filter(pool, func(u: BattleUnit) -> bool: return not _has_all_statuses(u, skill))
		if pool.is_empty():
			return null
	return _companion_pick_target(actor, pool)


## 아군 대상 스킬: 회복은 가장 다친 아군, 수호·행동력·공격↑은 영주, 방어↑은 가장 노려지는 아군
func _companion_ally_target(actor: BattleUnit, skill: SkillData, pool: Array[BattleUnit]) -> BattleUnit:
	var lord: BattleUnit = get_lord()
	var lord_ok: bool = lord != null and pool.has(lord)
	if skill.has_effect(BattleTypes.Effect.HEAL):
		var hurt: BattleUnit = _most_hurt(pool)
		var limit: float = 1.0 if skill.ai_condition != BattleTypes.AiCondition.ALWAYS else rules.ai_heal_hp_ratio
		return hurt if hurt != null and hurt.hp_ratio() < limit else null
	if skill.has_effect(BattleTypes.Effect.AP_UP):
		# 행동력 주기는 영주에게 (플레이어가 조종하는 건 영주뿐, skill-cards.md 3장)
		if not lord_ok:
			return null
		var e: SkillEffect = skill.get_effect(BattleTypes.Effect.AP_UP)
		if e.param != "no_cap" and lord.ap_up_this_turn >= rules.ap_up_per_turn_max:
			return null
		return lord
	if skill.has_effect(BattleTypes.Effect.DEF_UP):
		var threatened: BattleUnit = null
		for unit in pool:
			if threatened == null or get_threat_count(unit) > get_threat_count(threatened):
				threatened = unit
		if threatened != null and get_threat_count(threatened) > 0:
			return threatened
	if lord_ok:
		return lord
	return _most_hurt(pool)


## 동료의 적 대상 (battle.md 0장 성향 표): 집중 공격 표시 → 성향. 도발은 get_skill_targets가 이미 걸렀다
func _companion_pick_target(actor: BattleUnit, targets: Array[BattleUnit]) -> BattleUnit:
	if targets.is_empty():
		return null
	if focus_target != null and targets.has(focus_target):
		return focus_target
	if actor.stance == BattleTypes.Stance.AGGRESSIVE:
		return _weakest(targets)
	var at_lord: Array[BattleUnit] = _filter(targets, _intends_lord)
	if not at_lord.is_empty():
		return _weakest(at_lord)
	var front: Array[BattleUnit] = _filter(targets, func(u: BattleUnit) -> bool: return u.is_front())
	return _weakest(front if not front.is_empty() else targets)


## 이 적의 예고가 영주를 노리는가 (피해를 주는 행동)
func _intends_lord(enemy: BattleUnit) -> bool:
	for action: Dictionary in enemy.intent:
		if action.skill != null and action.skill.deals_damage():
			if action.skill.target == BattleTypes.Target.ENEMY_ALL or (action.target != null and action.target.data.is_lord):
				return true
	return false


## 영주를 노리는 적 예고가 있는가
func _lord_threatened(lord: BattleUnit) -> bool:
	return get_threat_count(lord) > 0


## [자동] 「갈증 유지」 (battle.md 0장 1~5)
func _lord_auto_choose(lord: BattleUnit) -> Dictionary:
	var ratio: float = lord.hp_ratio()
	var defend_ok: bool = defend_block_reason(lord) == ""
	var threatened: bool = _lord_threatened(lord)
	if ratio < rules.lord_auto_low_ratio and threatened and defend_ok:
		return {"skill": null, "target": lord}
	if ratio >= rules.lord_auto_low_ratio and ratio <= rules.lord_auto_high_ratio and lord.ap == 1 and threatened and defend_ok:
		return {"skill": null, "target": lord}
	var choice: SkillData = null
	for skill in lord.get_skills():
		if not skill.deals_damage() or not can_use_skill(lord, skill):
			continue
		var cost: int = hp_cost(lord, skill) if skill.cost_type == BattleTypes.Cost.HP_PCT else 0
		var drains: bool = skill.has_effect(BattleTypes.Effect.DRAIN)
		if ratio > rules.lord_auto_high_ratio:
			# 1. 배율이 가장 높은 피해 스킬 (쓴 뒤 HP 50% 이상일 때만)
			if float(lord.hp - cost) / lord.data.max_hp < rules.lord_auto_low_ratio:
				continue
			if choice == null or _ai_skill_rank(skill) > _ai_skill_rank(choice):
				choice = skill
		elif drains and (ratio >= rules.lord_auto_low_ratio or cost == 0):
			# 2·3. 흡혈 스킬 (50% 미만이면 HP를 쓰지 않는 것만)
			if choice == null or _ai_skill_rank(skill) > _ai_skill_rank(choice):
				choice = skill
	if choice != null:
		var target: BattleUnit = null
		if choice.target == BattleTypes.Target.ENEMY_ONE:
			target = _lord_pick_target(get_skill_targets(lord, choice))
		return {"skill": choice, "target": target}
	var basic: SkillData = lord.data.basic_attack
	if can_use_skill(lord, basic):
		return {"skill": basic, "target": _lord_pick_target(get_skill_targets(lord, basic))}
	return {"skill": null, "target": lord} if defend_ok else {}


## 4. 집중 공격과 같은 기준: 표시한 적 → HP가 가장 적은 적, 같으면 앞줄
func _lord_pick_target(targets: Array[BattleUnit]) -> BattleUnit:
	if focus_target != null and targets.has(focus_target):
		return focus_target
	return _weakest(targets)


# ── 적 의도 (enemies.md 1장) ──────────────────────────

## 아군 턴이 시작될 때 적마다 다음 적 턴의 행동을 미리 정한다 (화면에 예고).
## 상태를 잠깐 바꿔 가며 고르고 원래대로 돌려 놓는다
func plan_intents() -> void:
	for enemy in _active_where(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.ENEMY):
		enemy.intent.clear()
		if ambush and round_number == 1:
			continue  # 기습당한 첫 턴은 아무것도 못 함
		if enemy.has_status(BattleTypes.Status.STUN) or enemy.has_status(BattleTypes.Status.CHARM):
			continue
		var saved_ap: int = enemy.ap
		var saved_defended: bool = enemy.defended_this_turn
		var saved_cooldowns: Dictionary = enemy.cooldowns.duplicate()
		# 다음 적 턴 시작에 생길 행동력과 재사용 대기 (기절은 위에서 거름)
		enemy.ap = enemy.data.max_ap + enemy.ap_carry - enemy.status_value(BattleTypes.Status.AP_DOWN)
		enemy.defended_this_turn = false
		for skill: SkillData in enemy.cooldowns.keys():
			enemy.cooldowns[skill] -= 1
			if enemy.cooldowns[skill] <= 0:
				enemy.cooldowns.erase(skill)
		var guard: int = 0
		while enemy.ap > 0 and guard < 10:
			guard += 1
			var action: Dictionary = _ai_choose(enemy)
			if action.is_empty():
				break
			# 자기 자신을 가리키면 참조가 돌아서 메모리가 안 풀린다 → null (실행할 때 다시 채움)
			if action.target == enemy:
				action.target = null
			enemy.intent.append(action)
			if action.skill == null:
				enemy.ap -= rules.ap_defend
				enemy.defended_this_turn = true
			else:
				enemy.ap -= action.skill.ap_cost
				if skill_cooldown(action.skill) > 0:
					enemy.cooldowns[action.skill] = skill_cooldown(action.skill)
				elif not action.skill.deals_damage() and _is_debuff(action.skill):
					# 디버프는 한 턴에 한 번만 계획 (계획 중엔 효과가 실제로 걸리지 않으니까)
					enemy.cooldowns[action.skill] = 1
		enemy.ap = saved_ap
		enemy.defended_this_turn = saved_defended
		enemy.cooldowns = saved_cooldowns


## 예고한 다음 행동. 스킬을 못 쓰게 됐으면 버리고, 대상이 사라졌거나 도발 등으로 못 노리면 대상만 다시 고른다
func _next_intent(actor: BattleUnit) -> Dictionary:
	while not actor.intent.is_empty():
		var action: Dictionary = actor.intent.pop_front()
		if action.skill == null:
			if defend_block_reason(actor) == "":
				return action
			continue
		var skill: SkillData = action.skill
		if not can_use_skill(actor, skill):
			continue
		if action.target == null:
			action.target = actor
		# 이미 같은 디버프가 걸린 대상이면 그 예고는 버린다 (다른 행동을 고름)
		if not skill.deals_damage() and _is_debuff(skill) and action.target != actor and _has_all_statuses(action.target, skill):
			continue
		if skill.target == BattleTypes.Target.ENEMY_ONE or skill.target == BattleTypes.Target.ALLY_ONE:
			var targets: Array[BattleUnit] = get_skill_targets(actor, skill)
			if not targets.has(action.target):
				action.target = _ai_skill_target(actor, skill)
				if action.target == null:
					continue
		return action
	return {}


## 화면용 의도 한 줄: 큰 스킬(행동계수 2 이상)은 이름과 대상, 기본 공격·작은 스킬은 대상만. 같은 행동은 ×N
func get_intent_text(enemy: BattleUnit) -> String:
	if side == BattleUnit.Team.PLAYER and enemy.has_status(BattleTypes.Status.STUN):
		return "기절 (행동 못 함)"
	if will_flee(enemy):
		return "도망칠 셈이다!"
	if ambush and round_number == 1:
		return "기습당해 행동 못 함"
	if enemy.has_status(BattleTypes.Status.CHARM):
		return "매혹 — 제 편을 노림"
	var parts: PackedStringArray = []
	var last: String = ""
	var repeat: int = 0
	for action: Dictionary in enemy.intent:
		var text: String = _intent_part(enemy, action)
		if text == last:
			repeat += 1
			parts[parts.size() - 1] = "%s ×%d" % [text, repeat]
		else:
			last = text
			repeat = 1
			parts.append(text)
	return " · ".join(parts)


func _intent_part(enemy: BattleUnit, action: Dictionary) -> String:
	var skill: SkillData = action.skill
	if skill == null:
		return "방어"
	var target: BattleUnit = action.target
	var who: String = target.get_display_name() if target != null and target != enemy else ""
	if skill.target == BattleTypes.Target.ENEMY_ALL:
		who = "아군 전체"
	var label: String = "「%s」" % skill.display_name if skill.ap_cost >= 2 or not skill.deals_damage() else "공격"
	return label if who == "" else "%s → %s" % [label, who]


## 줄행랑처럼 "HP N% 이하면 도망" 패시브의 조건이 맞았나 (다음 자기 턴 시작에 빠짐)
func will_flee(unit: BattleUnit) -> bool:
	for p in unit.get_passives():
		if p.trigger == BattleTypes.Trigger.HP_BELOW and p.has_effect(BattleTypes.Effect.FLEE_SELF) and _passive_active(unit, p):
			return true
	return false


## 이 아군을 노리는 적 예고 (화면용): 피해를 주는 행동 수
func get_threat_count(ally: BattleUnit) -> int:
	var count: int = 0
	for enemy in _active_where(func(u: BattleUnit) -> bool: return u.team != ally.team):
		for action: Dictionary in enemy.intent:
			if action.skill != null and action.skill.deals_damage() and (action.target == ally or action.skill.target == BattleTypes.Target.ENEMY_ALL):
				count += 1
	return count


## 스킬을 고르는 순서: 부르기 → 피해 없는 스킬(회복·디버프) → 센 공격
func _ai_skill_order(actor: BattleUnit) -> Array[SkillData]:
	var list: Array[SkillData] = []
	for skill in actor.get_skills():
		if can_use_skill(actor, skill):
			list.append(skill)
	list.sort_custom(func(a: SkillData, b: SkillData) -> bool: return _ai_skill_rank(a) > _ai_skill_rank(b))
	return list


func _ai_skill_rank(skill: SkillData) -> float:
	if skill.has_effect(BattleTypes.Effect.SUMMON):
		return 100.0
	if not skill.deals_damage():
		return 50.0
	return skill.power * maxi(skill.get_effect(BattleTypes.Effect.MULTI_HIT).value if skill.has_effect(BattleTypes.Effect.MULTI_HIT) else 1, 1)


## 이 스킬을 지금 쓸 대상. 쓸 이유가 없으면 null (자신 대상은 자신)
func _ai_skill_target(actor: BattleUnit, skill: SkillData) -> BattleUnit:
	var targets: Array[BattleUnit] = get_skill_targets(actor, skill)
	if skill.has_effect(BattleTypes.Effect.SUMMON):
		return actor if _can_summon(actor, skill.get_effect(BattleTypes.Effect.SUMMON)) else null
	if skill.has_effect(BattleTypes.Effect.HEAL):
		var hurt: BattleUnit = _most_hurt(targets)
		return hurt if hurt != null and hurt.hp_ratio() < rules.ai_heal_hp_ratio else null
	if skill.target == BattleTypes.Target.SELF or skill.target == BattleTypes.Target.ALLY_ALL or skill.target == BattleTypes.Target.ENEMY_ALL:
		return actor
	if not skill.deals_damage():
		# 디버프는 한 명씩: 이미 걸린 대상이 있으면 안 쓰고 그 대상을 친다 (사냥감 표시 → 집중 공격, enemies.md 3-1)
		if targets.any(func(u: BattleUnit) -> bool: return _has_all_statuses(u, skill)):
			return null
		var fresh: Array[BattleUnit] = _filter(targets, func(u: BattleUnit) -> bool: return not _has_all_statuses(u, skill))
		return _ai_pick_target(actor, actor.data.ai, fresh, skill)
	return _ai_pick_target(actor, actor.data.ai, targets, skill)


func _is_debuff(skill: SkillData) -> bool:
	return skill.effects.any(func(e: SkillEffect) -> bool: return HIT_STATUSES.has(e.effect))


func _has_all_statuses(unit: BattleUnit, skill: SkillData) -> bool:
	for e in skill.effects:
		if HIT_STATUSES.has(e.effect) and not unit.has_status(HIT_STATUSES[e.effect]):
			return false
	return true


func _ai_basic_attack(actor: BattleUnit, ai: BattleTypes.Ai) -> bool:
	var basic: SkillData = actor.data.basic_attack
	if not can_use_skill(actor, basic):
		return false
	use_skill(actor, basic, _ai_pick_target(actor, ai, get_skill_targets(actor, basic), basic))
	return true


## AI id대로 대상 고르기 (enemies.md 4장). 취약(사냥감 표시)이 걸린 대상이 있으면 그쪽을 먼저 노린다
func _ai_pick_target(actor: BattleUnit, ai: BattleTypes.Ai, targets: Array[BattleUnit], skill: SkillData) -> BattleUnit:
	if targets.is_empty():
		return null
	# 4번: 인간형은 근접 공격 대상에서 반격 패시브가 있는 앞줄 아군을 뺀다 (다른 대상이 있을 때)
	if actor.data.humanoid and skill.reach == BattleTypes.Reach.MELEE:
		var safe: Array[BattleUnit] = _filter(targets, func(u: BattleUnit) -> bool: return not has_counter(u))
		if not safe.is_empty():
			targets = safe
	# 취약을 거는 스킬이 있는 적(사냥감 표시)만, 표시한 대상을 집중 공격한다
	var marks: bool = actor.get_skills().any(func(s: SkillData) -> bool: return s.has_effect(BattleTypes.Effect.VULNERABLE))
	if skill.deals_damage() and marks:
		var marked: Array[BattleUnit] = _filter(targets, func(u: BattleUnit) -> bool: return u.has_status(BattleTypes.Status.VULNERABLE))
		if not marked.is_empty():
			targets = marked
	match ai:
		BattleTypes.Ai.WEAKEST:
			return _most_hurt(targets)
		BattleTypes.Ai.FRONT:
			var front: Array[BattleUnit] = _filter(targets, func(u: BattleUnit) -> bool: return u.is_front())
			if not front.is_empty():
				return _pick(front)
		BattleTypes.Ai.BACK:
			var back: Array[BattleUnit] = _filter(targets, func(u: BattleUnit) -> bool: return not u.is_front())
			if not back.is_empty():
				return _pick(back)
		BattleTypes.Ai.LORD_FIRST:
			for unit in targets:
				if unit.data.is_lord:
					return unit
		BattleTypes.Ai.COUNTER_HUNTER:
			var countering: Array[BattleUnit] = _filter(targets, has_counter)
			if not countering.is_empty():
				return _pick(countering)
	return _pick(targets)


# ── 턴 내부 ───────────────────────────────────────────

## 전투 시작: 전투 시작 패시브, 건물 보너스. 대기 라운드는 모두 0에서 시작 (battle.md 1장)
func _start_battle() -> void:
	for unit in _active_where(func(_u: BattleUnit) -> bool: return true):
		for p in unit.get_passives():
			if p.trigger == BattleTypes.Trigger.BATTLE_START:
				_fire_passive(unit, p)
	# 교수대 2·3레벨: 전투 시작 시 적 1명 / 전원 약화 1턴
	var foes: Array[BattleUnit] = _active_where(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.ENEMY)
	if bonuses.has("weaken_all"):
		for foe in foes:
			foe.add_status(BattleTypes.Status.WEAKEN, 1)
		message.emit("교수대의 그림자가 적 모두를 움츠러들게 한다 (약화 1턴)")
	elif bonuses.has("weaken_one") and not foes.is_empty():
		var target: BattleUnit = _pick(foes)
		target.add_status(BattleTypes.Status.WEAKEN, 1)
		message.emit("%s 교수대를 떠올리고 움츠러든다 (약화 1턴)" % BattleTypes.josa(target.get_display_name(), "이", "가"))


## 진영 턴 시작: "다음 내 턴까지" 효과 해제, 지속 피해, 기절, 행동력 채우기, 대기 라운드 줄이기
func _begin_side(team: BattleUnit.Team) -> void:
	for unit in _by_slot(_active_where(func(u: BattleUnit) -> bool: return u.team == team)):
		_begin_unit_turn(unit)
	if ambush and team == BattleUnit.Team.ENEMY and round_number == 1:
		for unit in _active_where(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.ENEMY):
			unit.ap = 0
		message.emit("적은 등 뒤를 찔려 아직 정신을 못 차린다! (첫 턴 행동 불가)")


func _begin_unit_turn(unit: BattleUnit) -> void:
	unit.defending = false
	unit.defended_this_turn = false
	unit.damage_cut = 0
	unit.counter_used = false
	unit.covering = null
	unit.ap_up_this_turn = 0
	for status in BattleTypes.STATUS_TICK_AT_START:
		unit.tick_status(status)
	for skill: SkillData in unit.cooldowns.keys():
		unit.cooldowns[skill] -= 1
		if unit.cooldowns[skill] <= 0:
			unit.cooldowns.erase(skill)

	# 턴 시작 패시브: 줄행랑(HP 조건 + 도망), 턴 시작, N라운드부터
	for p in unit.get_passives():
		var fire: bool = false
		match p.trigger:
			BattleTypes.Trigger.TURN_START:
				fire = true
			BattleTypes.Trigger.ROUND_FROM:
				fire = round_number >= int(p.trigger_value)
			BattleTypes.Trigger.HP_BELOW:
				fire = p.has_effect(BattleTypes.Effect.FLEE_SELF) and _passive_active(unit, p)
		if fire:
			_fire_passive(unit, p)
			if not unit.is_active():
				return

	if unit.has_status(BattleTypes.Status.REGEN):
		var regen: int = floori(unit.data.max_hp * unit.status_value(BattleTypes.Status.REGEN) / 100.0)
		unit.tick_status(BattleTypes.Status.REGEN)
		_heal_note(unit, regen, "재생")

	if unit.has_status(BattleTypes.Status.BLEED):
		var damage: int = maxi(roundi(unit.data.max_hp * rules.bleed_hp_ratio), 1)
		unit.take_damage(damage)
		unit.tick_status(BattleTypes.Status.BLEED)
		message.emit("%s: 출혈로 %d 피해" % [unit.get_display_name(), damage])
		if not unit.is_active():
			_knock_out(unit)
			return
		_check_phase(unit)

	if unit.has_status(BattleTypes.Status.STUN):
		unit.tick_status(BattleTypes.Status.STUN)
		unit.ap = 0
		unit.ap_carry = 0
		unit.ap_next_bonus = 0
		message.emit("%s: 기절해서 움직이지 못한다" % unit.get_display_name())
		return

	if unit.data.self_damage_pct > 0:
		var burn: int = maxi(floori(unit.data.max_hp * unit.data.self_damage_pct / 100.0), 1)
		unit.hp = maxi(unit.hp - burn, 1)
		message.emit("%s: 은이 손을 태운다 (HP -%d)" % [unit.get_display_name(), burn])
	unit.ap = unit.data.max_ap + unit.ap_carry + unit.ap_next_bonus
	if unit.ap_next_bonus > 0:
		message.emit("%s: 받아 둔 행동력 +%d" % [unit.get_display_name(), unit.ap_next_bonus])
	unit.ap_carry = 0
	unit.ap_next_bonus = 0
	if unit.has_status(BattleTypes.Status.AP_DOWN):
		var down: int = maxi(unit.status_value(BattleTypes.Status.AP_DOWN), 1)
		unit.ap = maxi(unit.ap - down, 0)
		unit.remove_status(BattleTypes.Status.AP_DOWN)
		message.emit("%s: 행동력 -%d" % [unit.get_display_name(), down])


## 진영 턴 끝: 캐릭터마다 남은 행동력을 상한까지 다음 턴으로 넘기고, 턴 끝 상태이상을 줄인다
func _end_side(team: BattleUnit.Team) -> void:
	for unit in units:
		if unit.team != team or not unit.is_active():
			continue
		unit.ap_carry = mini(unit.ap, rules.ap_carry_max)
		unit.ap = 0
		unit.intent.clear()
		for status: BattleTypes.Status in [BattleTypes.Status.CHARM, BattleTypes.Status.WEAKEN, BattleTypes.Status.VULNERABLE,
				BattleTypes.Status.ARMOR_BREAK, BattleTypes.Status.ATK_UP]:
			unit.tick_status(status)


## 라운드 끝: 앞줄이 빈 진영은 뒷줄이 앞으로 나온다
func _end_round() -> void:
	for team: BattleUnit.Team in [BattleUnit.Team.PLAYER, BattleUnit.Team.ENEMY]:
		_pull_forward(team)
	# 장기전 압박 (battle.md 11장)
	if round_number >= rules.dawn_round:
		extra_minutes += rules.dawn_minutes_per_round
		message.emit("동이 터온다… 필드 시간 +%d분 (이 전투에서 +%d분)" % [rules.dawn_minutes_per_round, extra_minutes])
	if enrage_bonus(round_number + 1) > 0.0:
		message.emit("광폭화! 적 공격력 +%d%%" % roundi(enrage_bonus(round_number + 1) * 100))


## 이 라운드의 기본 광폭화 보너스 (12라운드 +15%, 13라운드 +30% …). 고유 광폭화(N라운드부터 패시브)가 있는 적이 있으면 0
func enrage_bonus(round_index: int = -1) -> float:
	var r: int = round_number if round_index < 0 else round_index
	if r < rules.enrage_round:
		return 0.0
	for unit in units:
		if unit.team == BattleUnit.Team.ENEMY and unit.data.passives.any(func(p: SkillData) -> bool: return p.trigger == BattleTypes.Trigger.ROUND_FROM):
			return 0.0
	return rules.enrage_atk_per_round * (r - rules.enrage_round + 1)


func _pull_forward(team: BattleUnit.Team) -> void:
	var active: Array[BattleUnit] = _active_where(func(u: BattleUnit) -> bool: return u.team == team)
	if active.is_empty() or active.any(func(u: BattleUnit) -> bool: return u.is_front()):
		return
	active = _by_slot(active)
	for i in active.size():
		active[i].slot = i
		message.emit("%s 앞줄로 나왔다" % BattleTypes.josa(active[i].get_display_name(), "이", "가"))


# ── 피해·효과 ─────────────────────────────────────────

## is_counter: 반격으로 때리는 중 (수호에 막히지 않고, 반격을 다시 부르지 않는다)
func _hit(attacker: BattleUnit, skill: SkillData, target: BattleUnit, is_counter: bool = false) -> void:
	var victim: BattleUnit = target if is_counter else _cover_for(target)
	var covered: bool = victim != target
	if covered:
		message.emit("%s %s 대신 막아섰다!" % [BattleTypes.josa(victim.get_display_name(), "이", "가"), target.get_display_name()])
	if victim.evade_charges > 0:
		victim.evade_charges -= 1
		message.emit("%s → %s: 회피!" % [attacker.get_display_name(), victim.get_display_name()])
		return

	var notes: PackedStringArray = []
	var element: BattleTypes.Element = skill.element
	if element != BattleTypes.Element.NONE:
		for e in _passive_effects(attacker, BattleTypes.Effect.ELEMENT, victim):
			element = BattleTypes.ELEMENT_IDS[e.param]
	var passive_drain: int = 0
	for e in _passive_effects(attacker, BattleTypes.Effect.DRAIN, victim):
		passive_drain += e.value
	var attack: float = attacker.data.attack
	for e in _passive_effects(attacker, BattleTypes.Effect.ATK_UP, victim):
		attack *= 1.0 + e.value / 100.0
	if attacker.team == BattleUnit.Team.ENEMY and enrage_bonus() > 0.0:
		attack *= 1.0 + enrage_bonus()
		notes.append("광폭화 +%d%%" % roundi(enrage_bonus() * 100))
	if attacker.has_status(BattleTypes.Status.WEAKEN):
		attack *= rules.weaken_attack_multiplier
	if attacker.has_status(BattleTypes.Status.ATK_UP):
		attack *= 1.0 + attacker.status_value(BattleTypes.Status.ATK_UP) / 100.0
	var thirst: float = thirst_bonus(attacker)
	if thirst > 0.0:
		attack *= 1.0 + thirst
		notes.append("갈증 +%d%%" % roundi(thirst * 100))
	# ① 기본 피해 (battle.md 2장)
	var raw: float = attack * skill.power
	raw *= rng.randf_range(1.0 - rules.damage_variance, 1.0 + rules.damage_variance)
	var weak: bool = element != BattleTypes.Element.NONE and victim.data.weaknesses.has(element)
	if weak:
		raw *= rules.weakness_multiplier
		notes.append("약점 %s" % BattleTypes.element_name(element))
	var crit: bool = rng.randf() < rules.crit_chance
	if crit:
		raw *= rules.crit_multiplier
		notes.append("치명타")
	# ② 방어력을 그대로 뺀다 (한 대마다). ③ 그래도 기본 피해의 20%는 들어간다
	var defense: float = defense_of(victim)
	var pierce: SkillEffect = skill.get_effect(BattleTypes.Effect.PIERCE)
	if pierce != null and defense > 0:
		defense *= 1.0 - pierce.value / 100.0
		notes.append("방어 %d%% 무시" % pierce.value)
	raw = maxf(raw - defense, raw * rules.min_damage_ratio)
	var before_cut: float = raw
	# ④ 피해 감소는 뺄셈 다음에 곱으로
	if victim.defending:
		raw *= rules.defend_multiplier
		notes.append("방어")
	if victim.damage_cut > 0:
		raw *= 1.0 - victim.damage_cut / 100.0
		notes.append("피해 -%d%%" % victim.damage_cut)
	if silver_guard_pct > 0 and victim.team == BattleUnit.Team.PLAYER and attacker.data.faction == "church":
		raw *= 1.0 - silver_guard_pct / 100.0
		notes.append("은 해독약 -%d%%" % silver_guard_pct)
	if victim.has_status(BattleTypes.Status.VULNERABLE):
		var vulnerable: int = victim.status_value(BattleTypes.Status.VULNERABLE)
		raw *= 1.0 + vulnerable / 100.0
		notes.append("취약 +%d%%" % vulnerable)
	var damage: int = maxi(roundi(raw), 1)
	victim.take_damage(damage)
	if victim.team == BattleUnit.Team.PLAYER:
		if covered:
			_stat(victim, "cover", damage)
		if before_cut > raw:
			_stat(victim, "block", roundi(before_cut - raw))

	var line: String = "%s%s → %s %d 피해" % ["반격! " if is_counter else "", attacker.get_display_name(), victim.get_display_name(), damage]
	if not notes.is_empty():
		line += " (%s)" % ", ".join(notes)
	message.emit(line)

	var drain: SkillEffect = skill.get_effect(BattleTypes.Effect.DRAIN)
	var drain_pct: int = passive_drain + (drain.value if drain != null else 0)
	if drain_pct > 0 and attacker.data.is_lord and bonuses.has("drain_plus_10"):
		drain_pct += 10  # 혈창고 2레벨
	if drain_pct > 0 and attacker.data.is_lord and bonuses.has("drain_plus_15"):
		drain_pct += 15  # 장미 물약 (C-011)
	if drain_pct > 0 and attacker.data.is_lord and bonuses.has("drain_plus_20"):
		drain_pct += 20  # 흡혈 강화 약 (마녀의 집, C-016)
	if drain_pct > 0:
		_heal_note(attacker, floori(damage * drain_pct / 100.0), "흡혈")
	_check_phase(victim)

	if not victim.is_active():
		_knock_out(victim)
		if victim.team != attacker.team:
			_on_kill(attacker, skill)
		return

	_apply_on_hit_status(skill, victim)

	# 반격 패시브 (battle.md 4장): 적 턴에 이 캐릭터를 처음 때린 적에게 1번 (원거리여도). 피해 = 기본 공격
	if not is_counter and side != victim.team and victim.team != attacker.team and not victim.counter_used \
			and has_counter(victim) and attacker.is_active() and not victim.has_status(BattleTypes.Status.STUN):
		victim.counter_used = true
		_hit(victim, victim.data.basic_attack, attacker, true)


## 맞힌 적에게 거는 상태 효과 (효과마다 확률을 따로 굴린다)
const HIT_STATUSES: Dictionary = {
	BattleTypes.Effect.BLEED: BattleTypes.Status.BLEED,
	BattleTypes.Effect.STUN: BattleTypes.Status.STUN,
	BattleTypes.Effect.WEAKEN: BattleTypes.Status.WEAKEN,
	BattleTypes.Effect.VULNERABLE: BattleTypes.Status.VULNERABLE,
	BattleTypes.Effect.ARMOR_BREAK: BattleTypes.Status.ARMOR_BREAK,
	BattleTypes.Effect.AP_DOWN: BattleTypes.Status.AP_DOWN,
}
## 아군·자신에게 거는 상태 효과
const BUFF_STATUSES: Dictionary = {
	BattleTypes.Effect.ATK_UP: BattleTypes.Status.ATK_UP,
	BattleTypes.Effect.DEF_UP: BattleTypes.Status.DEF_UP,
	BattleTypes.Effect.TAUNT: BattleTypes.Status.TAUNT,
	BattleTypes.Effect.REGEN: BattleTypes.Status.REGEN,
}
## 공격 스킬에 붙으면 쓴 사람에게 거는 효과
const SELF_EFFECTS: Array[BattleTypes.Effect] = [
	BattleTypes.Effect.ATK_UP, BattleTypes.Effect.DEF_UP, BattleTypes.Effect.TAUNT, BattleTypes.Effect.REGEN,
	BattleTypes.Effect.EVADE, BattleTypes.Effect.DAMAGE_CUT, BattleTypes.Effect.AP_UP,
]


## 방어력 = 기본 + 방어↑ − 방어 깨기 (0 아래로는 안 내려감)
func defense_of(unit: BattleUnit) -> int:
	var passive: int = 0
	for e in _passive_effects(unit, BattleTypes.Effect.DEF_UP):
		passive += e.value
	return maxi(unit.data.defense + passive + unit.status_value(BattleTypes.Status.DEF_UP) - unit.status_value(BattleTypes.Status.ARMOR_BREAK), 0)


func _apply_on_hit_status(skill: SkillData, victim: BattleUnit) -> void:
	for e in skill.effects:
		if HIT_STATUSES.has(e.effect) and rng.randf() < e.chance:
			_add_status(victim, HIT_STATUSES[e.effect], e)


func _add_status(unit: BattleUnit, status: BattleTypes.Status, e: SkillEffect) -> void:
	if is_immune(unit, status):
		message.emit("%s: %s 면역" % [unit.get_display_name(), BattleTypes.STATUS_NAMES[status]])
		return
	if status == BattleTypes.Status.STUN and unit.data.is_boss:
		# 보스는 기절 대신 다음 턴 행동력 -1 (effects.md 3-3)
		unit.add_status(BattleTypes.Status.AP_DOWN, 1, 1)
		message.emit("%s: 기절하지 않는다 — 대신 다음 턴 행동력 -1" % unit.get_display_name())
		return
	unit.add_status(status, e.turns, e.value)
	var size: String = ""
	match status:
		BattleTypes.Status.VULNERABLE, BattleTypes.Status.ATK_UP, BattleTypes.Status.REGEN:
			size = " %d%%" % e.value
		BattleTypes.Status.ARMOR_BREAK, BattleTypes.Status.DEF_UP:
			size = " %d" % e.value
	message.emit("%s: %s%s (%d턴)" % [unit.get_display_name(), BattleTypes.STATUS_NAMES[status], size, unit.statuses[status]])


## 피해 없는 스킬의 효과들 (회복·수호·피의 갑옷·회피·매혹·버프·디버프)
func _apply_effects(actor: BattleUnit, skill: SkillData, target: BattleUnit) -> void:
	for e in skill.effects:
		if rng.randf() >= e.chance:
			message.emit("%s: 「%s」 효과가 듣지 않았다" % [actor.get_display_name(), skill.display_name])
			continue
		# param "self": 이 효과만 쓴 사람에게 (행동력 대출의 이자 등)
		_apply_effect(actor, e, actor if e.param == "self" else target)


func _apply_effect(actor: BattleUnit, e: SkillEffect, target: BattleUnit) -> void:
	match e.effect:
		BattleTypes.Effect.HEAL:
			# 최대 HP의 N% (effects.md 3-2)
			var amount: int = floori(target.data.max_hp * e.value / 100.0)
			var healed: int = _heal(target, amount)
			_stat(actor, "heal", healed)
			message.emit("%s HP +%d" % [target.get_display_name(), healed])
		BattleTypes.Effect.COVER:
			actor.covering = target
			message.emit("%s: 다음 차례까지 %s 지킨다" % [actor.get_display_name(), BattleTypes.josa(target.get_display_name(), "을", "를")])
		BattleTypes.Effect.DAMAGE_CUT:
			target.damage_cut = e.value
			message.emit("%s: 다음 차례까지 받는 피해 -%d%%" % [target.get_display_name(), e.value])
		BattleTypes.Effect.EVADE:
			target.evade_charges = 1
			message.emit("%s: 다음 공격 1번 회피" % target.get_display_name())
		BattleTypes.Effect.AP_UP:
			# 한 캐릭터당 턴당 +1까지. no_cap이면 예외 (행동력 대출, skill-cards.md 3장)
			var room: int = 99 if e.param == "no_cap" else rules.ap_up_per_turn_max - target.ap_up_this_turn
			var gain: int = mini(e.value, room)
			if gain <= 0:
				message.emit("%s: 이번 턴엔 행동력을 더 받을 수 없다" % target.get_display_name())
			else:
				target.ap_up_this_turn += gain
				if target.data.is_lord and lord_turn_done and side == target.team:
					# 영주 차례가 이미 끝났으면 다음 영주 차례에 (skill-cards.md 3장 「다음 영주 차례」)
					target.ap_next_bonus += gain
					message.emit("%s: 다음 차례 행동력 +%d" % [target.get_display_name(), gain])
				else:
					target.ap += gain
					message.emit("%s: 행동력 +%d" % [target.get_display_name(), gain])
		BattleTypes.Effect.CHARM:
			if target != null and target.is_active():
				target.add_status(BattleTypes.Status.CHARM, maxi(e.turns, 1))
				message.emit("%s: 매혹되었다! 다음 차례에 제 편을 공격한다" % target.get_display_name())
		BattleTypes.Effect.SUMMON:
			_summon(actor, e)
		BattleTypes.Effect.FLEE_SELF:
			actor.escaped = true
			actor.leave_field()
			message.emit("%s 도망쳤다!" % BattleTypes.josa(actor.get_display_name(), "이", "가"))
		_:
			if HIT_STATUSES.has(e.effect):
				_add_status(target, HIT_STATUSES[e.effect], e)
			elif BUFF_STATUSES.has(e.effect):
				_add_status(target, BUFF_STATUSES[e.effect], e)


# ── 패시브·적 전용 부품 ────────────────────────────────

## 패시브의 발동 조건이 지금 맞는가. target: 공격 대상 (target_has·on_attack용)
func _passive_active(unit: BattleUnit, p: SkillData, target: BattleUnit = null) -> bool:
	match p.trigger:
		BattleTypes.Trigger.ALWAYS:
			return true
		BattleTypes.Trigger.PARTY_HAS:
			# 같은 편에 이 세력(또는 직업)인 다른 캐릭터가 있을 때
			return allies_of(unit).any(func(u: BattleUnit) -> bool: return u != unit and (u.data.faction == p.trigger_value or u.data.job == p.trigger_value))
		BattleTypes.Trigger.HP_BELOW:
			return unit.hp_ratio() * 100.0 <= float(p.trigger_value)
		BattleTypes.Trigger.IN_ROW:
			return unit.is_front() == (p.trigger_value == "front")
		BattleTypes.Trigger.ROUND_FROM:
			return round_number >= int(p.trigger_value)
		BattleTypes.Trigger.TARGET_HAS:
			return target != null and target.has_status(BattleTypes.STATUS_IDS[p.trigger_value])
		BattleTypes.Trigger.ON_ATTACK:
			return target != null and (p.trigger_value == "" or (p.trigger_value == "lord" and target.data.is_lord))
	return false


## 조건이 맞는 계속형 패시브의 이 종류 효과들 (공격력·방어력·흡혈·속성·면역)
func _passive_effects(unit: BattleUnit, kind_of: BattleTypes.Effect, target: BattleUnit = null) -> Array[SkillEffect]:
	var list: Array[SkillEffect] = []
	for p in unit.get_passives():
		if BattleTypes.CONTINUOUS_TRIGGERS.has(p.trigger) and _passive_active(unit, p, target):
			for e in p.effects:
				if e.effect == kind_of:
					list.append(e)
	return list


func is_immune(unit: BattleUnit, status: BattleTypes.Status) -> bool:
	for e in _passive_effects(unit, BattleTypes.Effect.IMMUNE):
		if BattleTypes.STATUS_IDS.get(e.param, -1) == status:
			return true
	return false


## 그때 한 번 발동하는 패시브 (전투 시작·턴 시작·라운드·줄행랑)
func _fire_passive(unit: BattleUnit, p: SkillData) -> void:
	message.emit("%s: 「%s」" % [unit.get_display_name(), p.display_name])
	var targets: Array[BattleUnit] = [unit]
	if p.target == BattleTypes.Target.ALLY_ALL:
		targets = allies_of(unit)
	for target in targets:
		for e in p.effects:
			if rng.randf() < e.chance:
				_apply_effect(unit, e, target)


## HP가 페이즈 기준 이하로 떨어지면 페이즈 2 스킬·패시브를 붙인다 (보스)
func _check_phase(unit: BattleUnit) -> void:
	if unit.phase_active or unit.data.phase_hp_pct <= 0 or not unit.is_active():
		return
	if unit.hp_ratio() * 100.0 > unit.data.phase_hp_pct:
		return
	unit.phase_active = true
	var names: PackedStringArray = []
	for skill in unit.data.phase_skills + unit.data.phase_passives:
		names.append(skill.display_name)
	message.emit("%s: HP %d%% 이하 — %s!" % [unit.get_display_name(), unit.data.phase_hp_pct, ", ".join(names)])


## 부를 수 있나: 부를 적이 있고, 같은 적이 최대 수보다 적고, 빈 칸이 있을 때
func _can_summon(actor: BattleUnit, e: SkillEffect) -> bool:
	if e == null or e.summon_unit == null:
		return false
	var same: int = _active_where(func(u: BattleUnit) -> bool: return u.team == actor.team and u.data.id == e.summon_unit.id).size()
	return same < e.value and _free_slot(actor.team) != -1


func _summon(actor: BattleUnit, e: SkillEffect) -> void:
	if not _can_summon(actor, e):
		message.emit("%s: 부를 수 없다 (자리 또는 수 제한)" % actor.get_display_name())
		return
	if not _scaled_enemies.has(e.summon_unit):
		_scaled_enemies[e.summon_unit] = scale_enemy(e.summon_unit, enemy_level, rules)
	var unit := BattleUnit.new(_scaled_enemies[e.summon_unit], actor.team, _free_slot(actor.team))
	units.append(unit)
	_name_duplicates(units)
	message.emit("%s 나타났다!" % BattleTypes.josa(unit.get_display_name(), "이", "가"))


## 빈 칸 (앞줄 먼저). 없으면 -1
func _free_slot(team: BattleUnit.Team) -> int:
	for slot in BattleTypes.SLOT_COUNT:
		if unit_at(team, slot) == null:
			return slot
	return -1


func _heal(target: BattleUnit, amount: int) -> int:
	return target.heal(amount)


## target을 지키고 있는 아군이 있으면 그 아군이 대신 맞는다
func _cover_for(target: BattleUnit) -> BattleUnit:
	for unit in units:
		if unit.covering == target and unit.is_active() and unit.team == target.team:
			return unit
	return target


func _pay_cost(actor: BattleUnit, skill: SkillData) -> void:
	if skill.cost_type == BattleTypes.Cost.HP_PCT:
		# 스킬 비용으로는 HP가 1 아래로 내려가지 않는다
		actor.hp = maxi(actor.hp - hp_cost(actor, skill), 1)


## 적을 쓰러뜨렸을 때: 영주는 최대 HP 5% 회복 + 스킬의 막타 보너스 (따로 더함)
func _on_kill(attacker: BattleUnit, skill: SkillData) -> void:
	if not attacker.is_active():
		return
	if attacker.team == BattleUnit.Team.PLAYER:
		_stat(attacker, "kill", 1)
	if attacker.data.is_lord:
		_heal_note(attacker, floori(attacker.data.max_hp * rules.lord_kill_heal_pct / 100.0), "처치 회복")
	var bonus: SkillEffect = skill.get_effect(BattleTypes.Effect.KILL_HEAL)
	if bonus != null:
		_heal_note(attacker, floori(attacker.data.max_hp * bonus.value / 100.0), "막타 보너스")


func _heal_note(unit: BattleUnit, amount: int, reason: String) -> void:
	var healed: int = _heal(unit, amount)
	_stat(unit, "heal", healed)
	if healed > 0:
		message.emit("%s: %s HP +%d" % [unit.get_display_name(), reason, healed])


func _knock_out(unit: BattleUnit) -> void:
	unit.leave_field()
	if unit.team == BattleUnit.Team.ENEMY:
		message.emit("%s 쓰러짐" % unit.get_display_name())
	elif unit.data.is_lord:
		message.emit("%s 쓰러졌다…" % BattleTypes.josa(unit.get_display_name(), "이", "가"))
	else:
		message.emit("%s 부상으로 쓰러짐" % unit.get_display_name())


# ── 이긴 이유 (battle.md 0장) ─────────────────────────

func _stat(unit: BattleUnit, kind: String, amount: int) -> void:
	if amount <= 0 or unit.team != BattleUnit.Team.PLAYER:
		return
	var key: String = "%s|%s" % [unit.data.display_name, kind]
	stats[key] = stats.get(key, 0) + amount


## 그 전투에서 수치가 가장 큰 항목 하나: 막은 피해 · 회복량 · 처치 수. 이기지 않았거나 없으면 ""
func get_win_reason() -> String:
	if get_result() != Result.VICTORY or stats.is_empty():
		return ""
	var best: String = ""
	for key: String in stats:
		if best == "" or stats[key] > stats[best]:
			best = key
	var who: String = best.get_slice("|", 0)
	var amount: int = stats[best]
	match best.get_slice("|", 1):
		"cover":
			return "%s의 수호가 피해 %s 막음" % [who, _num_josa(amount)]
		"block":
			return "%s의 방어가 피해 %s 막음" % [who, _num_josa(amount)]
		"heal":
			return "%s의 회복 HP +%d" % [who, amount]
		"kill":
			return "%s 적 %d명을 쓰러뜨림" % [BattleTypes.josa(who, "이", "가"), amount]
	return ""


## 숫자 뒤 을/를: 84를, 30을
static func _num_josa(n: int) -> String:
	var last: int = n % 10
	var with_reul: bool = last in [2, 4, 5, 9]
	return "%d%s" % [n, "를" if with_reul else "을"]


# ── 도우미 ────────────────────────────────────────────

func _team_active(team: BattleUnit.Team) -> bool:
	return units.any(func(u: BattleUnit) -> bool: return u.team == team and u.is_active())


## HP가 가장 적은 유닛 (같으면 앞줄, 그다음 자리 순)
func _weakest(list: Array[BattleUnit]) -> BattleUnit:
	var best: BattleUnit = null
	for unit in list:
		if best == null or unit.hp < best.hp or (unit.hp == best.hp and unit.slot < best.slot):
			best = unit
	return best


func _most_hurt(list: Array[BattleUnit]) -> BattleUnit:
	var best: BattleUnit = null
	for unit in list:
		if best == null or unit.hp_ratio() < best.hp_ratio():
			best = unit
	return best


func _other(team: BattleUnit.Team) -> BattleUnit.Team:
	return BattleUnit.Team.ENEMY if team == BattleUnit.Team.PLAYER else BattleUnit.Team.PLAYER


func _by_slot(list: Array[BattleUnit]) -> Array[BattleUnit]:
	var sorted: Array[BattleUnit] = list.duplicate()
	sorted.sort_custom(func(a: BattleUnit, b: BattleUnit) -> bool: return a.slot < b.slot)
	return sorted


func _pick(list: Array[BattleUnit]) -> BattleUnit:
	if list.is_empty():
		return null
	return list[rng.randi_range(0, list.size() - 1)]


func _row_name(slot: int) -> String:
	return "앞줄" if BattleTypes.is_front_slot(slot) else "뒷줄"


func _active_where(condition: Callable) -> Array[BattleUnit]:
	var active: Array[BattleUnit] = _filter(units, func(u: BattleUnit) -> bool: return u.is_active())
	return _filter(active, condition)


## Array.filter()는 타입 없는 배열을 돌려줘서, typed 배열로 받으려면 이걸 쓴다
static func _filter(list: Array[BattleUnit], condition: Callable) -> Array[BattleUnit]:
	var result: Array[BattleUnit] = []
	for unit in list:
		if condition.call(unit):
			result.append(unit)
	return result


## 적 하나의 피 보상 (C-050): 단계가 정해져 있으면 분류 × 단계, 보스는 단계별, 정예는 × N
func blood_of(data: UnitData) -> int:
	return stage_blood(data, blood_stage, rules)


## 단계 표로 본 적 하나의 피 (화면 없는 곳에서도: 밤 지도 쓸어버리기). stage 0이면 데이터 값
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
