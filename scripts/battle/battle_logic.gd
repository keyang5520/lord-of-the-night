class_name BattleLogic
extends RefCounted
## 전열·후열 턴제 전투 규칙 (docs/systems/battle.md v0.2).
## 화면을 전혀 모르기 때문에 테스트에서 그대로 돌릴 수 있다.
##
## 사용 흐름 (화면 쪽):
##   var actor := logic.next_turn()       # 다음 차례. 끝났으면 null
##   아군이면 → 행동력(actor.ap)이 남은 동안 use_skill / defend / use_item / swap / subdue 호출
##              다 쓰거나 "턴 종료"면 다시 next_turn() (남은 행동력은 1까지 이월)
##   적이면   → ai_step(actor)를 false가 나올 때까지 반복
##   flee()는 남은 행동력을 전부 쓴다

signal message(text: String)
## 상태가 바뀌었으니 화면을 다시 그리라는 신호
signal changed

enum Result { ONGOING, VICTORY, DEFEAT, FLED }

var rules: BattleRules
var units: Array[BattleUnit] = []
var round_number: int = 0
var current: BattleUnit = null

var fled: bool = false

## 순서 유지용 목록 + 남은 개수
var items: Array[ItemData] = []
var item_counts: Dictionary = {}

var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _queue: Array[BattleUnit] = []
var _stagger_next_round: Array[BattleUnit] = []


static func from_encounter(encounter: EncounterData) -> BattleLogic:
	var list: Array[BattleUnit] = []
	for i in encounter.party.size():
		list.append(BattleUnit.new(encounter.party[i], BattleUnit.Team.PLAYER, encounter.party_slots[i]))
	for i in encounter.enemies.size():
		list.append(BattleUnit.new(encounter.enemies[i], BattleUnit.Team.ENEMY, encounter.enemy_slots[i]))
	_name_duplicates(list)
	var logic := BattleLogic.new(list, encounter.rules)
	for i in encounter.items.size():
		logic.add_item(encounter.items[i], encounter.item_counts[i])
	return logic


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

## 지금 차례를 끝내고(남은 행동력 이월) 다음에 행동할 유닛을 돌려준다.
## 기절했거나 지속 피해로 쓰러진 유닛은 여기서 건너뛴다. 전투가 끝났으면 null.
func next_turn() -> BattleUnit:
	if current != null:
		_end_turn(current)
	current = null
	while not is_over():
		if _queue.is_empty():
			if round_number > 0:
				_end_round()
			_start_round()
		var candidate: BattleUnit = _queue.pop_front()
		if not candidate.is_active():
			continue
		if not _begin_turn(candidate):
			continue
		current = candidate
		changed.emit()
		return candidate
	changed.emit()
	return null


## 이번 라운드에 남은 순서 + 다음 라운드 순서 (현재 차례 제외)
func get_turn_preview(count: int) -> Array[BattleUnit]:
	var preview: Array[BattleUnit] = _filter(_queue, func(u: BattleUnit) -> bool: return u.is_active())
	var next_round: Array[BattleUnit] = _round_order()
	while preview.size() < count and not next_round.is_empty():
		preview.append_array(next_round)
	return preview.slice(0, count)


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
	return _filter(units, func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.ENEMY and not u.is_active())


func get_reward_blood() -> int:
	var total: int = 0
	for unit in get_defeated_enemies():
		total += unit.data.reward_blood
	return total


## 쓰러뜨리거나 제압한 적의 보상을 합친다. "가죽 1" + "가죽 1" → "가죽 2"
func get_reward_items() -> PackedStringArray:
	var totals: Dictionary = {}
	for unit in get_defeated_enemies():
		for entry in unit.data.reward_items:
			var parts: PackedStringArray = entry.rsplit(" ", true, 1)
			var item_name: String = parts[0]
			var count: int = int(parts[1]) if parts.size() == 2 and parts[1].is_valid_int() else 1
			totals[item_name] = totals.get(item_name, 0) + count
	var list: PackedStringArray = []
	for item_name: String in totals:
		list.append("%s %d" % [item_name, totals[item_name]])
	return list


## 영지 혈창고로 가는 피 (전리품). 승리했을 때만. 도망치면 아무것도 없다 (battle.md 4장)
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
	if actor.ap < skill.ap_cost:
		return "행동력 부족"
	if skill.usable_row == BattleTypes.Row.FRONT and not actor.is_front():
		return "앞줄에서만"
	if skill.usable_row == BattleTypes.Row.BACK and actor.is_front():
		return "뒷줄에서만"
	match skill.cost_type:
		BattleTypes.Cost.MP:
			if actor.mp < skill.cost:
				return "MP 부족"
		BattleTypes.Cost.HP_PCT:
			if actor.hp < hp_cost(actor, skill):
				return "HP 부족"
	if get_skill_targets(actor, skill).is_empty():
		return "대상 없음"
	return ""


## 피의 권능: 최대 HP의 N% (소수점 버림)
func hp_cost(actor: BattleUnit, skill: SkillData) -> int:
	return floori(actor.data.max_hp * skill.cost / 100.0)


## 갈증 (bloodlines.md 2장): 영주 HP 50% 이하 +20%, 30% 이하 +40%. 피해를 계산할 때마다 판정
func thirst_bonus(unit: BattleUnit) -> float:
	if not unit.data.is_lord:
		return 0.0
	var ratio: float = unit.hp_ratio()
	if ratio <= rules.thirst_ratio_2:
		return rules.thirst_bonus_2
	if ratio <= rules.thirst_ratio_1:
		return rules.thirst_bonus_1
	return 0.0


func can_use_skill(actor: BattleUnit, skill: SkillData) -> bool:
	return skill_block_reason(actor, skill) == ""


func get_skill_targets(actor: BattleUnit, skill: SkillData) -> Array[BattleUnit]:
	match skill.target:
		BattleTypes.Target.ENEMY_ONE, BattleTypes.Target.ENEMY_ALL:
			var foes: Array[BattleUnit] = foes_of(actor)
			if skill.effect == BattleTypes.Effect.CHARM:
				foes = _filter(foes, func(u: BattleUnit) -> bool: return not u.data.is_boss)
			if skill.target == BattleTypes.Target.ENEMY_ONE and skill.reach == BattleTypes.Reach.MELEE:
				var front: Array[BattleUnit] = _filter(foes, func(u: BattleUnit) -> bool: return u.is_front())
				if not front.is_empty():
					return front
			return foes
		BattleTypes.Target.ALLY_ONE:
			var allies: Array[BattleUnit] = allies_of(actor)
			if skill.effect == BattleTypes.Effect.COVER:
				allies.erase(actor)
			return allies
		_:
			var self_only: Array[BattleUnit] = [actor]
			return self_only


func defend_block_reason(actor: BattleUnit) -> String:
	if actor.ap < rules.ap_defend:
		return "행동력 부족"
	if actor.defended_this_turn:
		return "이번 턴에 이미 함"
	return ""


func item_block_reason(actor: BattleUnit, item: ItemData) -> String:
	if item.lord_only and not actor.data.is_lord:
		return "영주 전용"
	if actor.ap < rules.ap_item:
		return "행동력 부족"
	if item_counts.get(item, 0) <= 0:
		return "없음"
	return ""


func get_item_targets(actor: BattleUnit, item: ItemData) -> Array[BattleUnit]:
	if item.self_only:
		var self_only: Array[BattleUnit] = [actor]
		return self_only
	return allies_of(actor)


## 자리 바꾸기로 갈 수 있는 칸: 인접한 칸 (아군이 있으면 맞바꾸고, 비어 있으면 이동)
func get_swap_slots(actor: BattleUnit) -> Array[int]:
	var slots: Array[int] = []
	if actor.ap < rules.ap_swap:
		return slots
	for slot: int in BattleTypes.ADJACENT_SLOTS.get(actor.slot, []):
		slots.append(slot)
	return slots


## 제압할 수 있는 적: 인간형이고 HP가 20% 이하
func get_subdue_targets(actor: BattleUnit) -> Array[BattleUnit]:
	if actor.ap < rules.ap_subdue:
		return []
	return _filter(foes_of(actor), _is_subduable)


func _is_subduable(u: BattleUnit) -> bool:
	return u.team == BattleUnit.Team.ENEMY and u.data.humanoid and u.hp_ratio() <= rules.subdue_hp_ratio


func can_flee() -> bool:
	return not units.any(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.ENEMY and u.is_active() and u.data.is_boss)


## 도망 성공 확률 = 50% + (아군 평균 속도 − 적 평균 속도) × 2%
func flee_chance() -> float:
	var ally_speed: float = _average_speed(BattleUnit.Team.PLAYER)
	var enemy_speed: float = _average_speed(BattleUnit.Team.ENEMY)
	return clampf(rules.flee_base_chance + (ally_speed - enemy_speed) * rules.flee_chance_per_speed, 0.0, 1.0)


# ── 행동 ──────────────────────────────────────────────

func use_skill(actor: BattleUnit, skill: SkillData, target: BattleUnit = null) -> void:
	actor.ap -= skill.ap_cost
	_pay_cost(actor, skill)
	if not skill.is_basic_attack:
		message.emit("%s의 「%s」!" % [actor.get_display_name(), skill.display_name])

	match skill.target:
		BattleTypes.Target.ENEMY_ONE:
			if skill.deals_damage():
				_hit(actor, skill, target)
			else:
				_apply_effect(actor, skill, target)
		BattleTypes.Target.ENEMY_ALL:
			for foe in foes_of(actor):
				_hit(actor, skill, foe)
		BattleTypes.Target.ALLY_ONE:
			_apply_effect(actor, skill, target)
		BattleTypes.Target.SELF:
			_apply_effect(actor, skill, actor)
	changed.emit()


func defend(actor: BattleUnit) -> void:
	actor.ap -= rules.ap_defend
	actor.defending = true
	actor.defended_this_turn = true
	message.emit("%s: 방어 태세" % actor.get_display_name())
	changed.emit()


func use_item(actor: BattleUnit, item: ItemData, target: BattleUnit) -> void:
	actor.ap -= rules.ap_item
	item_counts[item] -= 1
	var parts: PackedStringArray = []
	if item.heal > 0:
		parts.append("HP +%d" % _heal(target, item.heal))
	if item.heal_hp_pct > 0:
		parts.append("HP +%d" % _heal(target, floori(target.data.max_hp * item.heal_hp_pct / 100.0)))
	if item.mp_restore > 0:
		parts.append("MP +%d" % target.restore_mp(item.mp_restore))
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


## 남은 행동력을 모두 쓰고 도망을 시도한다. 성공하면 true
func flee(actor: BattleUnit) -> bool:
	actor.ap = 0
	var chance: float = flee_chance()
	if rng.randf() < chance:
		fled = true
		message.emit("도망쳤다! (확률 %d%%)" % roundi(chance * 100))
	else:
		message.emit("도망 실패… (확률 %d%%)" % roundi(chance * 100))
	changed.emit()
	return fled


# ── 적 AI ─────────────────────────────────────────────

## 적의 행동 한 번. 행동했으면 true, 더 할 게 없으면 false (턴 끝)
func ai_step(actor: BattleUnit) -> bool:
	if actor.ap <= 0 or is_over():
		return false
	if actor.has_status(BattleTypes.Status.CHARM):
		return _ai_attack(actor, BattleTypes.Ai.ATTACK_RANDOM, "매혹되어 제 편을 노린다!")

	match actor.data.ai:
		BattleTypes.Ai.HEAL_IF_ALLY_BELOW_50:
			for skill in actor.data.skills:
				if skill.effect == BattleTypes.Effect.HEAL and can_use_skill(actor, skill):
					var hurt: BattleUnit = _most_hurt(get_skill_targets(actor, skill))
					if hurt != null and hurt.hp_ratio() < 0.5:
						use_skill(actor, skill, hurt)
						return true
		BattleTypes.Ai.ATTACK_FRONT:
			if actor.hp_ratio() < 0.3 and defend_block_reason(actor) == "":
				defend(actor)
				return true
	return _ai_attack(actor, actor.data.ai, "")


func _ai_attack(actor: BattleUnit, ai: BattleTypes.Ai, note: String) -> bool:
	var best: SkillData = null
	var candidates: Array[SkillData] = actor.data.skills.duplicate()
	candidates.append(actor.data.basic_attack)
	for skill in candidates:
		if skill.deals_damage() and skill.target != BattleTypes.Target.ALLY_ONE and can_use_skill(actor, skill):
			if best == null or skill.power > best.power:
				best = skill
	if best == null:
		if defend_block_reason(actor) == "":
			defend(actor)
			return true
		return false
	if note != "":
		message.emit("%s: %s" % [actor.get_display_name(), note])
	var target: BattleUnit = null
	if best.target == BattleTypes.Target.ENEMY_ONE:
		target = _ai_pick_target(ai, get_skill_targets(actor, best))
	use_skill(actor, best, target)
	return true


func _ai_pick_target(ai: BattleTypes.Ai, targets: Array[BattleUnit]) -> BattleUnit:
	match ai:
		BattleTypes.Ai.ATTACK_LOWEST_HP:
			var lowest: BattleUnit = null
			for unit in targets:
				if lowest == null or unit.hp < lowest.hp:
					lowest = unit
			return lowest
		BattleTypes.Ai.ATTACK_FRONT:
			var front: Array[BattleUnit] = _filter(targets, func(u: BattleUnit) -> bool: return u.is_front())
			if not front.is_empty():
				return _pick(front)
		BattleTypes.Ai.HEAL_IF_ALLY_BELOW_50:
			# 마을 사제는 영주를 우선 노린다
			for unit in targets:
				if unit.data.is_lord:
					return unit
	return _pick(targets)


# ── 턴 내부 ───────────────────────────────────────────

## 턴 시작: 방어·회피·수호 해제, 지속 피해, 기절 확인, 행동력·MP 채우기.
## 이번 턴을 못 쓰면 false
func _begin_turn(unit: BattleUnit) -> bool:
	unit.defending = false
	unit.defended_this_turn = false
	unit.damage_cut = 0
	unit.evading = false
	unit.covering = null
	unit.staggered = false

	for status: BattleTypes.Status in [BattleTypes.Status.BLEED, BattleTypes.Status.BURN]:
		if unit.has_status(status):
			var ratio: float = rules.bleed_hp_ratio if status == BattleTypes.Status.BLEED else rules.burn_hp_ratio
			var damage: int = maxi(roundi(unit.data.max_hp * ratio), 1)
			unit.take_damage(damage)
			unit.tick_status(status)
			message.emit("%s: %s %d 피해" % [unit.get_display_name(), BattleTypes.josa(BattleTypes.STATUS_NAMES[status], "으로", "로"), damage])
			if not unit.is_active():
				_knock_out(unit)
				return false

	if unit.has_status(BattleTypes.Status.STUN):
		unit.tick_status(BattleTypes.Status.STUN)
		unit.ap_carry = 0
		_tick_turn_end_statuses(unit)
		message.emit("%s: 기절해서 움직이지 못한다" % unit.get_display_name())
		return false

	unit.ap = unit.data.max_ap + unit.ap_carry
	unit.ap_carry = 0
	if unit.data.max_mp > 0:
		unit.restore_mp(rules.mp_regen_per_turn)
	return true


## 턴 끝: 남은 행동력은 상한까지 다음 턴으로 넘긴다
func _end_turn(unit: BattleUnit) -> void:
	if unit.is_active():
		unit.ap_carry = mini(unit.ap, rules.ap_carry_max)
		_tick_turn_end_statuses(unit)
	unit.ap = 0


func _tick_turn_end_statuses(unit: BattleUnit) -> void:
	unit.tick_status(BattleTypes.Status.CHARM)
	unit.tick_status(BattleTypes.Status.WEAKEN)


func _start_round() -> void:
	round_number += 1
	_queue = _round_order()
	_stagger_next_round.clear()
	message.emit("── %d라운드 ──" % round_number)


## 라운드 끝: 앞줄이 빈 진영은 뒷줄이 앞으로 나온다
func _end_round() -> void:
	for team: BattleUnit.Team in [BattleUnit.Team.PLAYER, BattleUnit.Team.ENEMY]:
		_pull_forward(team)


## 속도 순 (같으면 아군 먼저). 비틀거림으로 밀린 유닛은 맨 뒤
func _round_order() -> Array[BattleUnit]:
	var list: Array[BattleUnit] = _active_where(func(_u: BattleUnit) -> bool: return true)
	list.sort_custom(_acts_before)
	for unit in _stagger_next_round:
		if list.has(unit):
			list.erase(unit)
			list.append(unit)
	return list


func _acts_before(a: BattleUnit, b: BattleUnit) -> bool:
	if a.data.speed != b.data.speed:
		return a.data.speed > b.data.speed
	if a.team != b.team:
		return a.team == BattleUnit.Team.PLAYER
	return units.find(a) < units.find(b)


func _pull_forward(team: BattleUnit.Team) -> void:
	var active: Array[BattleUnit] = _active_where(func(u: BattleUnit) -> bool: return u.team == team)
	if active.is_empty() or active.any(func(u: BattleUnit) -> bool: return u.is_front()):
		return
	active.sort_custom(func(a: BattleUnit, b: BattleUnit) -> bool: return a.slot < b.slot)
	for i in active.size():
		active[i].slot = i
		message.emit("%s 앞줄로 나왔다" % BattleTypes.josa(active[i].get_display_name(), "이", "가"))


# ── 피해·효과 ─────────────────────────────────────────

func _hit(attacker: BattleUnit, skill: SkillData, target: BattleUnit) -> void:
	var victim: BattleUnit = _cover_for(target)
	if victim != target:
		message.emit("%s %s 대신 막아섰다!" % [BattleTypes.josa(victim.get_display_name(), "이", "가"), target.get_display_name()])
	if victim.evading:
		message.emit("%s → %s: 회피!" % [attacker.get_display_name(), victim.get_display_name()])
		return

	var notes: PackedStringArray = []
	var attack: float = attacker.data.attack
	if attacker.has_status(BattleTypes.Status.WEAKEN):
		attack *= rules.weaken_attack_multiplier
	var thirst: float = thirst_bonus(attacker)
	if thirst > 0.0:
		attack *= 1.0 + thirst
		notes.append("갈증 +%d%%" % roundi(thirst * 100))
	var raw: float = attack * skill.power * rules.def_constant / (rules.def_constant + victim.data.defense)
	raw *= rng.randf_range(1.0 - rules.damage_variance, 1.0 + rules.damage_variance)
	var weak: bool = skill.element != BattleTypes.Element.NONE and victim.data.weaknesses.has(skill.element)
	if weak:
		raw *= rules.weakness_multiplier
		notes.append("약점 %s" % BattleTypes.element_name(skill.element))
	if rng.randf() < rules.crit_chance:
		raw *= rules.crit_multiplier
		notes.append("치명타")
	if victim.defending:
		raw *= rules.defend_multiplier
		notes.append("방어")
	if victim.damage_cut > 0:
		raw *= 1.0 - victim.damage_cut / 100.0
		notes.append("피해 -%d%%" % victim.damage_cut)
	var damage: int = maxi(roundi(raw), 1)
	victim.take_damage(damage)

	var line: String = "%s → %s %d 피해" % [attacker.get_display_name(), victim.get_display_name(), damage]
	if not notes.is_empty():
		line += " (%s)" % ", ".join(notes)
	message.emit(line)

	if skill.effect == BattleTypes.Effect.DRAIN:
		_heal_note(attacker, floori(damage * skill.effect_value / 100.0), "흡혈")

	if not victim.is_active():
		_knock_out(victim)
		if victim.team != attacker.team:
			_on_kill(attacker, skill)
		return

	if weak:
		_stagger(victim)
	_apply_on_hit_status(skill, victim)


func _apply_on_hit_status(skill: SkillData, victim: BattleUnit) -> void:
	var status: int = -1
	match skill.effect:
		BattleTypes.Effect.BLEED:
			status = BattleTypes.Status.BLEED
		BattleTypes.Effect.BURN:
			status = BattleTypes.Status.BURN
		BattleTypes.Effect.STUN:
			status = BattleTypes.Status.STUN
		BattleTypes.Effect.WEAKEN:
			status = BattleTypes.Status.WEAKEN
	if status == -1 or rng.randf() >= skill.effect_chance:
		return
	victim.add_status(status as BattleTypes.Status, skill.effect_turns)
	message.emit("%s: %s (%d턴)" % [victim.get_display_name(), BattleTypes.STATUS_NAMES[status], skill.effect_turns])


## 피해 없는 스킬의 효과 (회복·수호·회피·매혹)
func _apply_effect(actor: BattleUnit, skill: SkillData, target: BattleUnit) -> void:
	match skill.effect:
		BattleTypes.Effect.HEAL:
			message.emit("%s HP +%d" % [target.get_display_name(), _heal(target, skill.effect_value)])
		BattleTypes.Effect.COVER:
			actor.covering = target
			message.emit("%s: 다음 차례까지 %s 지킨다" % [actor.get_display_name(), BattleTypes.josa(target.get_display_name(), "을", "를")])
		BattleTypes.Effect.DAMAGE_CUT:
			target.damage_cut = skill.effect_value
			message.emit("%s: 다음 차례까지 받는 피해 -%d%%" % [target.get_display_name(), skill.effect_value])
		BattleTypes.Effect.EVADE_ALL:
			actor.evading = true
			message.emit("%s: 박쥐 떼로 흩어졌다 (다음 차례까지 회피)" % actor.get_display_name())
		BattleTypes.Effect.CHARM:
			if target != null and target.is_active():
				target.add_status(BattleTypes.Status.CHARM, maxi(skill.effect_turns, 1))
				message.emit("%s: 매혹되었다! 다음 차례에 제 편을 공격한다" % target.get_display_name())


## 비틀거림: 이번 라운드에 아직 행동 전이면 맨 뒤로, 이미 했으면 다음 라운드 맨 뒤로
func _stagger(unit: BattleUnit) -> void:
	unit.staggered = true
	if _queue.has(unit):
		_queue.erase(unit)
		_queue.append(unit)
		message.emit("%s 비틀거린다! (이번 라운드 맨 뒤로)" % BattleTypes.josa(unit.get_display_name(), "이", "가"))
	else:
		if not _stagger_next_round.has(unit):
			_stagger_next_round.append(unit)
		message.emit("%s 비틀거린다! (다음 라운드 맨 뒤로)" % BattleTypes.josa(unit.get_display_name(), "이", "가"))


## 화상이면 회복량 절반
func _heal(target: BattleUnit, amount: int) -> int:
	if target.has_status(BattleTypes.Status.BURN):
		amount = roundi(amount * rules.burn_heal_multiplier)
	return target.heal(amount)


## target을 지키고 있는 아군이 있으면 그 아군이 대신 맞는다
func _cover_for(target: BattleUnit) -> BattleUnit:
	for unit in units:
		if unit.covering == target and unit.is_active() and unit.team == target.team:
			return unit
	return target


func _pay_cost(actor: BattleUnit, skill: SkillData) -> void:
	match skill.cost_type:
		BattleTypes.Cost.MP:
			actor.mp -= skill.cost
		BattleTypes.Cost.HP_PCT:
			# 스킬 비용으로는 HP가 1 아래로 내려가지 않는다
			actor.hp = maxi(actor.hp - hp_cost(actor, skill), 1)


## 적을 쓰러뜨렸을 때: 영주는 최대 HP 5% 회복 + 스킬의 막타 보너스 (따로 더함)
func _on_kill(attacker: BattleUnit, skill: SkillData) -> void:
	if not attacker.is_active():
		return
	if attacker.data.is_lord:
		_heal_note(attacker, floori(attacker.data.max_hp * rules.lord_kill_heal_pct / 100.0), "처치 회복")
	if skill.effect == BattleTypes.Effect.KILL_HEAL:
		_heal_note(attacker, floori(attacker.data.max_hp * skill.effect_value / 100.0), "막타 보너스")


func _heal_note(unit: BattleUnit, amount: int, reason: String) -> void:
	var healed: int = _heal(unit, amount)
	if healed > 0:
		message.emit("%s: %s HP +%d" % [unit.get_display_name(), reason, healed])


func _knock_out(unit: BattleUnit) -> void:
	unit.leave_field()
	_queue.erase(unit)
	if unit.team == BattleUnit.Team.ENEMY:
		message.emit("%s 쓰러짐" % unit.get_display_name())
	elif unit.data.is_lord:
		message.emit("%s 쓰러졌다…" % BattleTypes.josa(unit.get_display_name(), "이", "가"))
	else:
		message.emit("%s 부상으로 쓰러짐" % unit.get_display_name())


# ── 도우미 ────────────────────────────────────────────

func _team_active(team: BattleUnit.Team) -> bool:
	return units.any(func(u: BattleUnit) -> bool: return u.team == team and u.is_active())


func _average_speed(team: BattleUnit.Team) -> float:
	var list: Array[BattleUnit] = _active_where(func(u: BattleUnit) -> bool: return u.team == team)
	if list.is_empty():
		return 0.0
	var total: float = 0.0
	for unit in list:
		total += unit.data.speed
	return total / list.size()


func _most_hurt(list: Array[BattleUnit]) -> BattleUnit:
	var best: BattleUnit = null
	for unit in list:
		if best == null or unit.hp_ratio() < best.hp_ratio():
			best = unit
	return best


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
