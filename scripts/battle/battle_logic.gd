class_name BattleLogic
extends RefCounted
## 전열·후열 턴제 전투 규칙. 화면을 전혀 모르기 때문에 테스트에서 그대로 돌릴 수 있다.
##
## 사용 흐름 (화면 쪽):
##   var actor := logic.next_turn()          # 다음 차례. 끝났으면 null
##   아군이면 → use_skill / defend / use_item / swap 중 하나 호출
##   적이면   → run_ai_turn(actor)
##   다시 next_turn() ...

signal message(text: String)
## 상태가 바뀌었으니 화면을 다시 그리라는 신호
signal changed

enum Result { ONGOING, VICTORY, DEFEAT }

const WEAKNESS_MULTIPLIER: float = 1.5
## 적 AI가 기본 공격 대신 스킬을 쓸 확률
const AI_SKILL_CHANCE: float = 0.4

var units: Array[BattleUnit] = []
var round_number: int = 0
var current: BattleUnit = null

var blood: int = 0
var max_blood: int = 100
## 이번 전투에서 모은 피 (전투 후 영지로 가져갈 몫)
var blood_gained: int = 0

## 순서 유지용 목록 + 남은 개수
var items: Array[ItemData] = []
var item_counts: Dictionary = {}

var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _queue: Array[BattleUnit] = []


static func from_encounter(encounter: EncounterData) -> BattleLogic:
	var list: Array[BattleUnit] = []
	for i in encounter.party.size():
		list.append(BattleUnit.new(encounter.party[i], BattleUnit.Team.PLAYER, encounter.party_slots[i]))
	for i in encounter.enemies.size():
		list.append(BattleUnit.new(encounter.enemies[i], BattleUnit.Team.ENEMY, encounter.enemy_slots[i]))
	var logic := BattleLogic.new(list)
	logic.blood = encounter.start_blood
	logic.max_blood = encounter.max_blood
	for i in encounter.items.size():
		logic.add_item(encounter.items[i], encounter.item_counts[i])
	return logic


func _init(p_units: Array[BattleUnit]) -> void:
	units = p_units


func add_item(item: ItemData, count: int) -> void:
	if not items.has(item):
		items.append(item)
		item_counts[item] = 0
	item_counts[item] += count


# ── 턴 진행 ───────────────────────────────────────────

## 다음에 행동할 유닛을 돌려준다. 전투가 끝났으면 null.
## 비틀거리는 유닛은 여기서 차례를 건너뛴다.
func next_turn() -> BattleUnit:
	if current != null:
		current.end_turn()
	current = null
	while not is_over():
		if _queue.is_empty():
			_start_round()
		var candidate: BattleUnit = _queue.pop_front()
		if not candidate.is_alive():
			continue
		candidate.begin_turn()
		if candidate.staggered:
			candidate.staggered = false
			message.emit("%s: 비틀거려서 차례를 놓쳤다" % candidate.get_display_name())
			continue
		current = candidate
		changed.emit()
		return candidate
	changed.emit()
	return null


## 앞으로 행동할 순서 미리보기 (이번 라운드 남은 순서 + 다음 라운드)
func get_turn_preview(count: int) -> Array[BattleUnit]:
	var preview: Array[BattleUnit] = []
	for unit in _queue:
		if unit.is_alive():
			preview.append(unit)
	var next_round: Array[BattleUnit] = _alive_sorted_by_speed()
	while preview.size() < count and not next_round.is_empty():
		preview.append_array(next_round)
	return preview.slice(0, count)


func get_result() -> Result:
	var lord: BattleUnit = get_lord()
	if lord != null and not lord.is_alive():
		return Result.DEFEAT
	if not _team_alive(BattleUnit.Team.PLAYER):
		return Result.DEFEAT
	if not _team_alive(BattleUnit.Team.ENEMY):
		return Result.VICTORY
	return Result.ONGOING


func is_over() -> bool:
	return get_result() != Result.ONGOING


func get_lord() -> BattleUnit:
	for unit in units:
		if unit.data.is_lord:
			return unit
	return null


## 부상으로 쓰러진 동료 (전투 후 영지 병원으로)
func get_injured_companions() -> Array[BattleUnit]:
	var injured: Array[BattleUnit] = []
	for unit in units:
		if unit.team == BattleUnit.Team.PLAYER and not unit.data.is_lord and not unit.is_alive():
			injured.append(unit)
	return injured


# ── 조회 ──────────────────────────────────────────────

func unit_at(team: BattleUnit.Team, slot: int) -> BattleUnit:
	for unit in units:
		if unit.team == team and unit.slot == slot and unit.is_alive():
			return unit
	return null


func allies_of(unit: BattleUnit) -> Array[BattleUnit]:
	return _alive_where(func(u: BattleUnit) -> bool: return u.team == unit.team)


## 공격할 수 있는 상대. 매혹된 유닛은 자기 편(자신 제외)을 노린다.
func foes_of(unit: BattleUnit) -> Array[BattleUnit]:
	if unit.charmed:
		return _alive_where(func(u: BattleUnit) -> bool: return u.team == unit.team and u != unit)
	return _alive_where(func(u: BattleUnit) -> bool: return u.team != unit.team)


## 이 스킬을 지금 못 쓰는 이유. 쓸 수 있으면 빈 문자열.
func skill_block_reason(actor: BattleUnit, skill: SkillData) -> String:
	if skill.usable_row == BattleTypes.Row.FRONT and not actor.is_front():
		return "앞줄에서만"
	if skill.usable_row == BattleTypes.Row.BACK and actor.is_front():
		return "뒷줄에서만"
	match skill.cost_type:
		BattleTypes.Cost.MP:
			if actor.mp < skill.cost:
				return "MP 부족"
		BattleTypes.Cost.BLOOD:
			if not actor.data.is_lord or blood < skill.cost:
				return "피 부족"
	if get_skill_targets(actor, skill).is_empty():
		return "대상 없음"
	return ""


func can_use_skill(actor: BattleUnit, skill: SkillData) -> bool:
	return skill_block_reason(actor, skill) == ""


func get_skill_targets(actor: BattleUnit, skill: SkillData) -> Array[BattleUnit]:
	match skill.target:
		BattleTypes.Target.ENEMY_ONE, BattleTypes.Target.ENEMY_ALL:
			var foes: Array[BattleUnit] = foes_of(actor)
			if skill.target == BattleTypes.Target.ENEMY_ONE and skill.effect == BattleTypes.Effect.CHARM:
				foes = _filter(foes, func(u: BattleUnit) -> bool: return u.data.can_be_charmed)
			if skill.target == BattleTypes.Target.ENEMY_ONE and skill.reach == BattleTypes.Reach.MELEE:
				var front: Array[BattleUnit] = _filter(foes, func(u: BattleUnit) -> bool: return u.is_front())
				if not front.is_empty():
					return front
			return foes
		BattleTypes.Target.ALLY_ONE:
			var allies: Array[BattleUnit] = allies_of(actor)
			if skill.effect == BattleTypes.Effect.PROTECT:
				allies.erase(actor)
			return allies
		_:
			var self_only: Array[BattleUnit] = [actor]
			return self_only


func get_item_targets(actor: BattleUnit) -> Array[BattleUnit]:
	return allies_of(actor)


func has_item(item: ItemData) -> bool:
	return item_counts.get(item, 0) > 0


## 옮겨갈 수 있는 칸. 앞줄이 비게 되는 이동은 안 된다.
func get_swap_slots(actor: BattleUnit) -> Array[int]:
	var slots: Array[int] = []
	for slot in BattleTypes.SLOT_COUNT:
		if slot == actor.slot:
			continue
		if _front_alive_after_swap(actor, slot):
			slots.append(slot)
	return slots


# ── 행동 ──────────────────────────────────────────────

func use_skill(actor: BattleUnit, skill: SkillData, target: BattleUnit = null) -> void:
	_pay_cost(actor, skill)
	if skill != actor.data.basic_attack:
		message.emit("%s의 「%s」!" % [actor.get_display_name(), skill.display_name])

	var foes_before: int = foes_of(actor).size()
	match skill.target:
		BattleTypes.Target.ENEMY_ONE:
			if skill.power > 0.0:
				_hit(actor, skill, target)
			_apply_effect(actor, skill, target)
		BattleTypes.Target.ENEMY_ALL:
			for foe in foes_of(actor):
				_hit(actor, skill, foe)
		BattleTypes.Target.ALLY_ONE:
			_support(actor, skill, target)
		BattleTypes.Target.SELF:
			_support(actor, skill, actor)

	if skill.blood_per_kill > 0:
		var kills: int = foes_before - foes_of(actor).size()
		if kills > 0:
			_gain_blood(skill.blood_per_kill * kills)
	_settle()


func defend(actor: BattleUnit) -> void:
	actor.defending = true
	message.emit("%s: 방어 태세" % actor.get_display_name())
	_settle()


func use_item(actor: BattleUnit, item: ItemData, target: BattleUnit) -> void:
	item_counts[item] -= 1
	var parts: PackedStringArray = []
	if item.heal > 0:
		parts.append("HP +%d" % target.heal(item.heal))
	if item.mp_restore > 0:
		parts.append("MP +%d" % target.restore_mp(item.mp_restore))
	message.emit("%s: %s 사용 → %s %s" % [actor.get_display_name(), item.display_name, target.get_display_name(), ", ".join(parts)])
	_settle()


## 자리 바꾸기. 행동을 소모했으면 true (박쥐 변신 다음 턴은 공짜라 false)
func swap(actor: BattleUnit, slot: int) -> bool:
	var other: BattleUnit = unit_at(actor.team, slot)
	var from_slot: int = actor.slot
	actor.slot = slot
	if other != null:
		other.slot = from_slot
		message.emit("%s ↔ %s 자리 바꿈" % [actor.get_display_name(), other.get_display_name()])
	else:
		message.emit("%s: %s로 이동" % [actor.get_display_name(), _row_name(slot)])
	var turn_used: bool = not actor.free_swap
	if actor.free_swap:
		actor.free_swap = false
		message.emit("(박쥐의 날개 — 행동을 쓰지 않았다)")
	_settle()
	return turn_used


## 적 차례: 매혹됐으면 자기 편을 치고, 아니면 가끔 스킬, 보통은 기본 공격.
func run_ai_turn(actor: BattleUnit) -> void:
	if actor.charmed:
		message.emit("%s: 매혹되어 제 편을 노린다!" % actor.get_display_name())
		var targets: Array[BattleUnit] = get_skill_targets(actor, actor.data.basic_attack)
		if targets.is_empty() or not can_use_skill(actor, actor.data.basic_attack):
			message.emit("%s: 멍하니 서 있다" % actor.get_display_name())
		else:
			use_skill(actor, actor.data.basic_attack, _pick(targets))
		actor.charmed = false
		changed.emit()
		return

	var usable: Array[SkillData] = []
	for skill in actor.data.skills:
		if can_use_skill(actor, skill) and _ai_worth_using(actor, skill):
			usable.append(skill)
	var chosen: SkillData = null
	if not usable.is_empty() and rng.randf() < AI_SKILL_CHANCE:
		chosen = usable[rng.randi_range(0, usable.size() - 1)]
	elif can_use_skill(actor, actor.data.basic_attack):
		chosen = actor.data.basic_attack
	elif not usable.is_empty():
		chosen = usable[0]

	if chosen == null:
		defend(actor)
		return
	var target: BattleUnit = null
	if chosen.heal > 0:
		target = _most_hurt(get_skill_targets(actor, chosen))
	elif chosen.target in [BattleTypes.Target.ENEMY_ONE, BattleTypes.Target.ALLY_ONE]:
		target = _pick(get_skill_targets(actor, chosen))
	use_skill(actor, chosen, target)


## 회복 스킬은 HP가 70% 아래인 아군이 있을 때만 쓴다
func _ai_worth_using(actor: BattleUnit, skill: SkillData) -> bool:
	if skill.heal <= 0:
		return true
	var hurt: BattleUnit = _most_hurt(get_skill_targets(actor, skill))
	return hurt != null and float(hurt.hp) / hurt.data.max_hp < 0.7


func _most_hurt(list: Array[BattleUnit]) -> BattleUnit:
	var best: BattleUnit = null
	for unit in list:
		if best == null or float(unit.hp) / unit.data.max_hp < float(best.hp) / best.data.max_hp:
			best = unit
	return best


# ── 내부 ──────────────────────────────────────────────

func _hit(attacker: BattleUnit, skill: SkillData, target: BattleUnit) -> void:
	var victim: BattleUnit = _protector_for(target)
	if victim != target:
		message.emit("%s %s 대신 막아섰다!" % [BattleTypes.josa(victim.get_display_name(), "이", "가"), target.get_display_name()])
	if victim.evading:
		message.emit("%s → %s: 회피!" % [attacker.get_display_name(), victim.get_display_name()])
		return

	var damage: int = maxi(roundi(attacker.data.attack * skill.power) - victim.data.defense, 1)
	var notes: PackedStringArray = []
	var weak: bool = skill.element != BattleTypes.Element.NONE and victim.data.weaknesses.has(skill.element)
	if weak:
		damage = roundi(damage * WEAKNESS_MULTIPLIER)
		victim.staggered = true
		notes.append("약점(%s)! 비틀거린다" % BattleTypes.element_name(skill.element))
	if victim.defending:
		damage = maxi(floori(damage / 2.0), 1)
		notes.append("방어")
	victim.take_damage(damage)

	var line: String = "%s → %s %d 피해" % [attacker.get_display_name(), victim.get_display_name(), damage]
	if not notes.is_empty():
		line += " (%s)" % ", ".join(notes)
	message.emit(line)

	var gain: int = skill.blood_gain_flat + floori(damage * skill.blood_gain_ratio)
	if gain > 0 and attacker.data.is_lord:
		_gain_blood(gain)
	if not victim.is_alive():
		_knock_out(victim)


func _support(actor: BattleUnit, skill: SkillData, target: BattleUnit) -> void:
	if skill.heal > 0:
		var healed: int = target.heal(skill.heal)
		message.emit("%s HP +%d" % [target.get_display_name(), healed])
	_apply_effect(actor, skill, target)


func _apply_effect(actor: BattleUnit, skill: SkillData, target: BattleUnit) -> void:
	match skill.effect:
		BattleTypes.Effect.BAT_FORM:
			actor.evading = true
			actor.grant_free_swap_next_turn()
			message.emit("%s: 박쥐 떼로 흩어졌다 (다음 차례까지 회피)" % actor.get_display_name())
		BattleTypes.Effect.CHARM:
			if target != null and target.is_alive():
				target.charmed = true
				message.emit("%s: 매혹되었다! 다음 차례에 제 편을 공격한다" % target.get_display_name())
		BattleTypes.Effect.PROTECT:
			actor.protecting = target
			message.emit("%s: %s 지킨다" % [actor.get_display_name(), BattleTypes.josa(target.get_display_name(), "을", "를")])


## target을 지키고 있는 살아 있는 아군이 있으면 그 아군이 대신 맞는다
func _protector_for(target: BattleUnit) -> BattleUnit:
	for unit in units:
		if unit.protecting == target and unit.is_alive() and unit.team == target.team:
			return unit
	return target


func _pay_cost(actor: BattleUnit, skill: SkillData) -> void:
	match skill.cost_type:
		BattleTypes.Cost.MP:
			actor.mp -= skill.cost
		BattleTypes.Cost.BLOOD:
			blood -= skill.cost


func _gain_blood(amount: int) -> void:
	var actual: int = mini(amount, max_blood - blood)
	if actual <= 0:
		return
	blood += actual
	blood_gained += actual
	message.emit("피 +%d" % actual)


func _knock_out(unit: BattleUnit) -> void:
	unit.knock_out()
	if unit.team == BattleUnit.Team.ENEMY:
		message.emit("%s 쓰러짐" % unit.get_display_name())
	elif unit.data.is_lord:
		message.emit("%s 쓰러졌다…" % BattleTypes.josa(unit.get_display_name(), "이", "가"))
	else:
		message.emit("%s 부상으로 쓰러짐" % unit.get_display_name())


## 행동 뒤 정리: 앞줄이 전멸한 진영은 뒷줄을 끌어낸다
func _settle() -> void:
	for team: BattleUnit.Team in [BattleUnit.Team.PLAYER, BattleUnit.Team.ENEMY]:
		_pull_forward(team)
	changed.emit()


func _pull_forward(team: BattleUnit.Team) -> void:
	var alive: Array[BattleUnit] = _alive_where(func(u: BattleUnit) -> bool: return u.team == team)
	if alive.is_empty() or alive.any(func(u: BattleUnit) -> bool: return u.is_front()):
		return
	alive.sort_custom(func(a: BattleUnit, b: BattleUnit) -> bool: return a.slot < b.slot)
	for i in alive.size():
		alive[i].slot = i
		message.emit("%s 앞줄로 끌려 나왔다" % BattleTypes.josa(alive[i].get_display_name(), "이", "가"))


func _front_alive_after_swap(actor: BattleUnit, slot: int) -> bool:
	var other: BattleUnit = unit_at(actor.team, slot)
	for unit in allies_of(actor):
		var new_slot: int = unit.slot
		if unit == actor:
			new_slot = slot
		elif unit == other:
			new_slot = actor.slot
		if BattleTypes.is_front_slot(new_slot):
			return true
	return false


func _start_round() -> void:
	round_number += 1
	_queue = _alive_sorted_by_speed()
	message.emit("── %d라운드 ──" % round_number)


func _alive_sorted_by_speed() -> Array[BattleUnit]:
	var list: Array[BattleUnit] = _alive_where(func(_u: BattleUnit) -> bool: return true)
	list.sort_custom(_acts_before)
	return list


## 속도가 빠른 쪽이 먼저. 같으면 아군 먼저, 그다음은 목록 순서.
func _acts_before(a: BattleUnit, b: BattleUnit) -> bool:
	if a.data.speed != b.data.speed:
		return a.data.speed > b.data.speed
	if a.team != b.team:
		return a.team == BattleUnit.Team.PLAYER
	return units.find(a) < units.find(b)


func _alive_where(condition: Callable) -> Array[BattleUnit]:
	var alive: Array[BattleUnit] = _filter(units, func(u: BattleUnit) -> bool: return u.is_alive())
	return _filter(alive, condition)


## Array.filter()는 타입 없는 배열을 돌려줘서, typed 배열로 받으려면 이걸 쓴다
static func _filter(list: Array[BattleUnit], condition: Callable) -> Array[BattleUnit]:
	var result: Array[BattleUnit] = []
	for unit in list:
		if condition.call(unit):
			result.append(unit)
	return result


func _team_alive(team: BattleUnit.Team) -> bool:
	for unit in units:
		if unit.team == team and unit.is_alive():
			return true
	return false


func _pick(list: Array[BattleUnit]) -> BattleUnit:
	if list.is_empty():
		return null
	return list[rng.randi_range(0, list.size() - 1)]


func _row_name(slot: int) -> String:
	return "앞줄" if BattleTypes.is_front_slot(slot) else "뒷줄"
