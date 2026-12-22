class_name DarkLordAi
extends RefCounted
## 새 전투 「어둠 속의 손」 영주 AI (C-203 2-11). 화면 없이도 돎: 즉결 · 밸런스 리포트 · 테스트의 기준 플레이.
## DarkBattleLogic이 ai_interval마다 act()를 한 번 부르고, 한 번에 손 하나만 쓴다.
## 「조심스러운 손」: ① 어둠 속에 달아나는 목격자가 있으면 그것 ② 어둠 속 적 가운데 HP가 가장 낮은 것
##   ③ 어둠 속에 아무도 없고 지닌 피가 넉넉하면 박쥐 장막 → 속삭임 ④ 동료 HP 합이 40% 아래면 피의 가호
##   ⑤ 불빛 안은 안 건드림 · 본모습은 안 씀.
## 나머지 정책 (리포트 비교용): 손 안 씀 · 낚아채기만 (어둠 속만) · 욕심 (불빛 안도 가리지 않고 낚아챔).


## 손을 하나 썼으면 true
static func act(logic: DarkBattleLogic, policy: DarkTypes.Policy) -> bool:
	match policy:
		DarkTypes.Policy.CAREFUL:
			return _careful(logic)
		DarkTypes.Policy.SNATCH_ONLY:
			return _snatch_dark(logic)
		DarkTypes.Policy.GREEDY:
			return _greedy(logic)
	return false


static func _careful(logic: DarkBattleLogic) -> bool:
	if _snatch_dark(logic):
		return true
	if not dark_foes(logic).is_empty():
		return _bless(logic)
	if _bless(logic):  # ④ 동료가 위험하면 피의 가호부터 (지닌 피를 장막에 먼저 써 버리지 않게)
		return true
	# ③ 어둠 속에 아무도 없음: 박쥐 장막 → 속삭임 (지닌 피가 넉넉할 때만). 적이 아직 동료를 못 알아챈 동안은 아낌 (불이 다시 켜질 때쯤에야 싸움이 붙음)
	if logic.time + 0.0001 < logic.unnoticed_seconds():
		return false
	var veil: SkillData = skill_of(logic, "dh_veil")
	if veil != null and _spare(logic, veil) and logic.use_skill(veil):
		return true
	var whisper: SkillData = skill_of(logic, "dh_whisper")
	if whisper != null and _spare(logic, whisper) and logic.skill_block_reason(whisper) == "":
		var target: DarkUnit = _lowest(foes(logic).filter(func(u: DarkUnit) -> bool: return u.can_be_lured() and u.lured <= 0.0))
		if target != null and logic.use_skill(whisper, target):
			return true
	return _bless(logic)


## ① 달아나는 목격자 ② HP가 가장 낮은 적 — 둘 다 어둠 속에 있는 것만
static func _snatch_dark(logic: DarkBattleLogic) -> bool:
	if logic.snatch_cd > 0.0001:
		return false
	var dark_list: Array = dark_foes(logic)
	var runners: Array = dark_list.filter(func(u: DarkUnit) -> bool: return u.fleeing)
	var target: DarkUnit = _lowest(runners) if not runners.is_empty() else _lowest(dark_list)
	return target != null and logic.snatch(target)


## 욕심: 빛을 가리지 않고 HP가 가장 낮은 적 (지닌 피가 모자라 불빛 안을 못 낚아채면 어둠 속 적)
static func _greedy(logic: DarkBattleLogic) -> bool:
	if logic.snatch_cd > 0.0001:
		return false
	var lord: BattleUnit = logic.get_lord()
	if lord != null and lord.hp_ratio() < logic.dark.ai_greedy_hp_ratio:  # 영주 HP가 절반 아래면 불빛 안은 멈춤 (C-204)
		return _snatch_dark(logic)
	var target: DarkUnit = _lowest(foes(logic))
	if target != null and logic.snatch(target):
		return true
	return _snatch_dark(logic)


## ④ 동료 HP 합이 기준 아래면 피의 가호
static func _bless(logic: DarkBattleLogic) -> bool:
	var bless: SkillData = skill_of(logic, "dh_bless")
	if bless == null:
		return false
	var hp: int = 0
	var max_hp: int = 0
	for unit in logic.stage_units:
		if unit.is_ally():
			hp += maxi(unit.hp, 0)
			max_hp += unit.data.max_hp
	var one_low: bool = false
	for unit in logic.stage_units:
		if unit.is_ally() and unit.on_stage() and unit.hp_ratio() < logic.dark.ai_bless_one_ratio:
			one_low = true
	if max_hp <= 0 or (float(hp) / max_hp >= logic.dark.ai_bless_hp_ratio and not one_low):
		return false
	return logic.use_skill(bless)


## 「지닌 피가 넉넉하면」: 쓰고도 ai_spare_blood만큼 남음
static func _spare(logic: DarkBattleLogic, skill: SkillData) -> bool:
	return logic.carried_blood - logic.skill_cost(skill) >= logic.dark.ai_spare_blood


## 무대 위의 적 (서 있고 들어온)
static func foes(logic: DarkBattleLogic) -> Array:
	return logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.team == BattleUnit.Team.ENEMY and u.on_stage())


## 어둠 속의 적
static func dark_foes(logic: DarkBattleLogic) -> Array:
	return foes(logic).filter(func(u: DarkUnit) -> bool: return not logic.is_lit(u.pos))


static func skill_of(logic: DarkBattleLogic, id: String) -> SkillData:
	for skill in logic.lord_skills:
		if skill.id == id:
			return skill
	return null


## HP가 가장 낮은 것 (같으면 앞 순서)
static func _lowest(list: Array) -> DarkUnit:
	var best: DarkUnit = null
	for unit: DarkUnit in list:
		if best == null or unit.hp < best.hp:
			best = unit
	return best
