class_name DarkExclusiveSkills
extends RefCounted
## 동료 전용 아이템의 전용 스킬 다섯 (exclusives.csv skill · skill_cd · skill_value): 끼고 서 있으면 대기가 찰 때마다 저절로.
## 재주가 쓰는 효과 (덫 · 기절 · 발 묶임 · 약화 · 회복)만 씀. 전투 로직이 하나 들고 있고, 글은 로직이 띄움. 쓸 곳이 없으면 기다림.

## 첫 스킬은 대기의 이만큼 지나서 (임시)
const FIRST_WAIT: float = 0.5
const STUN_SECONDS: float = 1.5
const WEAKEN_SECONDS: float = 5.0
const HEAL_BELOW: float = 0.7
## 밧줄로 끌어당긴 적이 서는 곳: 카스에게서 이만큼
const ROPE_GAP: float = 46.0

## 아이템 id → 남은 대기 초
var wait: Dictionary = {}


## 이번 틱에 쓴 것 [{unit, id, text}]
func step(logic: DarkBattleLogic, dt: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for unit: DarkUnit in logic.stage_units.duplicate():
		if not unit.is_ally() or not unit.on_stage():
			continue
		for id: String in ExclusiveData.ALL:
			if not unit.data.gear_options.has(id):
				continue
			var item: ExclusiveData = ExclusiveData.of(id)
			wait[id] = maxf(float(wait.get(id, item.skill_cd * FIRST_WAIT)) - dt, 0.0)
			if float(wait[id]) > 0.0001 or unit.is_held():
				continue
			var said: String = _use(logic, unit, id, item.skill_value)
			if said != "":
				wait[id] = item.skill_cd
				out.append({"unit": unit, "id": id, "text": "%s · %s" % [item.skill, said]})
	return out


## 한 일 ("" = 쓸 곳이 없음)
func _use(logic: DarkBattleLogic, unit: DarkUnit, id: String, value: float) -> String:
	var foes: Array[DarkUnit] = []
	for other: DarkUnit in logic.stage_units:
		if not other.is_ally() and other.on_stage():
			foes.append(other)
	if foes.is_empty():
		return ""
	match id:
		"ex_bram":
			var foe: DarkUnit = logic.nearest_foe(unit)
			logic.traps.append({"pos": foe.pos, "root": value, "branch": "", "attack": unit.data.attack})
			logic.role_used.emit(unit, "trap", {"at": foe.pos})
			return "덫 하나 더"
		"ex_brann":
			var foe: DarkUnit = logic.nearest_foe(unit)
			logic.add_status(foe, BattleTypes.Status.STUN, STUN_SECONDS)
			logic.damage(foe, maxi(roundi(unit.data.attack * value * logic.dark.deal_mult), 1), unit, {})
			return "기절"
		"ex_kas":
			var foe: DarkUnit = foes[0]
			for other: DarkUnit in foes:
				if unit.pos.distance_to(other.pos) > unit.pos.distance_to(foe.pos):
					foe = other
			if unit.pos.distance_to(foe.pos) > ROPE_GAP:
				foe.pos = logic.clamp_stage(unit.pos + (foe.pos - unit.pos).normalized() * ROPE_GAP)
			foe.rooted = maxf(foe.rooted, value)
			foe.noticed = true
			return "발 묶임"
		"ex_sera":
			var foe: DarkUnit = foes[0]
			for other: DarkUnit in foes:
				if other.hp < foe.hp:
					foe = other
			logic.add_status(foe, BattleTypes.Status.WEAKEN, WEAKEN_SECONDS)
			logic.damage(foe, maxi(roundi(unit.data.attack * value * logic.dark.deal_mult), 1), unit, {})
			return "약화"
		"ex_elin":
			var ours: Array[DarkUnit] = []
			for ally: DarkUnit in logic.stage_units:
				if ally.is_ally() and ally.on_stage():
					ours.append(ally)
			if not ours.any(func(u: DarkUnit) -> bool: return u.hp_ratio() < HEAL_BELOW):
				return ""
			for ally: DarkUnit in ours:
				ally.heal(maxi(roundi(ally.data.max_hp * value), 1))
			return "모두 HP +%d%%" % roundi(value * 100.0)
	return ""
