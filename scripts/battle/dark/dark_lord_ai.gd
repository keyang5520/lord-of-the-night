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
	if logic.gimmick != null and logic.gimmick.ai():  # 강한 몹의 장치부터 푼다 (C-260)
		return true
	if logic.menace != null and logic.menace.answer():  # 동료를 노리는 적부터 끊는다
		return true
	if logic.torch_hand() != null and logic.get_lord().hp_ratio() > 0.5 and logic.snatch(logic.torch_hand()):  # 2막: 횃불을 던지려는 손
		return true
	if _stars(logic):
		return true
	if _extras(logic):
		return true
	if _snatch_dark(logic):
		return true
	if not dark_foes(logic).is_empty():
		return _bless(logic)
	for ghost: DarkUnit in foes(logic):  # 망령은 빛 속에서만 잡히니, 보는 눈이 적고 영주가 성하면 잡음
		if ghost.tag == "wraith" and logic.unit_lit(ghost) and logic.eyes_on(ghost).size() <= 1 and logic.get_lord().hp_ratio() > 0.5 and logic.snatch(ghost):
			return true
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
	if _bless(logic):
		return true
	if logic.no_prey_for > logic.dark.ai_dare_after and logic.get_lord().hp_ratio() > 0.5:  # 다 불빛 속에만 있고 답할 스킬도 없음: 보는 눈이 가장 적은 놈을 하나 끊음
		var best: DarkUnit = null
		for foe: DarkUnit in foes(logic):
			if foe.on_stage() and logic.snatch_cd <= 0.0 and (best == null or logic.eyes_on(foe).size() * 1000 + foe.hp < logic.eyes_on(best).size() * 1000 + best.hp):
				best = foe
		return best != null and logic.snatch(best)
	return false


## ★4 · ★5 동료 (2막에만 있음): 부를 만하면 이름을 부르고, 위급하면 약속을 씀
static func _stars(logic: DarkBattleLogic) -> bool:
	var mates: Array = logic.stage_units.filter(func(u: DarkUnit) -> bool: return u.is_ally() and u.on_stage() and u.data.star >= 4)
	if mates.is_empty():
		return false
	var lord_low: bool = logic.get_lord().hp_ratio() < 0.5
	if lord_low or mates.any(func(u: DarkUnit) -> bool: return u.hp_ratio() < 0.4):
		for unit: DarkUnit in mates:
			if (unit.talent != "aid" or lord_low) and logic.vow_block(unit) == "" and logic.use_vow(unit) == "":
				return true
	if logic.gimmick != null and logic.gimmick.calls_each():  # 백야등은 장치의 손이 부름
		return false
	var who: DarkUnit = logic.call_hint()
	return who != null and who.data.star >= 4 and logic.call_ally(who) == ""


## 새 영주 스킬 12 (C-203 3-1): 끼고 있을 때만 쓰는 단순한 손 (리포트 · 즉결용). 기본 3개 (장막 · 속삭임 · 가호)만 든 판에서는 아무것도 안 함
static func _extras(logic: DarkBattleLogic) -> bool:
	var has_new: bool = false
	for skill in logic.lord_skills:
		if not skill.id in ["dh_veil", "dh_whisper", "dh_bless"]:
			has_new = true
	if not has_new:
		return false
	var all: Array = foes(logic)
	var dark_list: Array = dark_foes(logic)
	var lit_list: Array = all.filter(func(u: DarkUnit) -> bool: return logic.unit_lit(u))
	var oath: SkillData = skill_of(logic, "dh_oath")
	if oath != null and logic.carried_blood <= 2 and logic.use_skill(oath):  # 피가 바닥나면 동료의 피를 받음
		return true
	var snuff: SkillData = skill_of(logic, "dh_snuff")
	if snuff != null and dark_list.is_empty() and logic.skill_block_reason(snuff) == "":  # 어둠 속에 이미 먹이가 있으면 아낌
		for unit: DarkUnit in all:
			if unit.torch_radius > 0.0 and unit.torch_off <= 0.0 and logic.use_skill(snuff, unit):
				return true
	var dread: SkillData = skill_of(logic, "dh_dread")
	if dread != null and lit_list.any(func(u: DarkUnit) -> bool: return u.fleeing) and logic.use_skill(dread):
		return true
	var leash: SkillData = skill_of(logic, "a2_leash")
	var wall: SkillData = skill_of(logic, "a2_wall")
	for unit: DarkUnit in all:
		if not unit.fleeing or unit.leash > 0.0:
			continue
		if leash != null and logic.skill_block_reason(leash, unit) == "" and logic.use_skill(leash, unit):
			return true
		if wall != null and logic.walls.is_empty() and logic.skill_block_reason(wall) == "":  # 달아나는 길 앞을 가로막음
			var way: Vector2 = logic.flee_way(unit)
			if logic.use_skill(wall, null, logic.clamp_stage(unit.pos + way * 45.0 - way.orthogonal() * 120.0), logic.clamp_stage(unit.pos + way * 45.0 + way.orthogonal() * 120.0)):
				return true
	var stroke: SkillData = skill_of(logic, "dh_stroke")
	if stroke != null and dark_list.size() >= 2 and logic.skill_block_reason(stroke) == "":
		var best: Array = []
		var best_hits: int = 1
		for a: DarkUnit in dark_list:
			for b: DarkUnit in dark_list:
				if a == b:
					continue
				var view: Dictionary = logic.stroke_preview(a.pos, b.pos)
				if (view.seen as Array).is_empty() and (view.hits as Array).size() > best_hits:
					best_hits = (view.hits as Array).size()
					best = [a.pos, b.pos]
		if not best.is_empty() and logic.use_skill(stroke, null, best[0], best[1]):
			return true
	var mark: SkillData = skill_of(logic, "dh_mark")
	if mark != null and not dark_list.is_empty() and _spare(logic, mark) and not all.any(func(u: DarkUnit) -> bool: return u.marked > 0.0) and logic.order_queue.is_empty() and logic.use_skill(mark, _lowest(dark_list)):
		return true
	var fang: SkillData = skill_of(logic, "dh_fang")
	if fang != null and not dark_list.is_empty() and logic.use_skill(fang, _lowest(dark_list)):
		return true
	if logic.time + 0.0001 < logic.unnoticed_seconds():
		return false
	var frenzy: SkillData = skill_of(logic, "dh_frenzy")
	if frenzy != null and _spare(logic, frenzy) and logic.use_skill(frenzy):
		return true
	var trail: SkillData = skill_of(logic, "dh_trail")
	if trail != null and _spare(logic, trail) and not dark_list.is_empty() and not lit_list.is_empty() and logic.trail_left <= 0.0 and logic.use_skill(trail):
		return true
	if not dark_list.is_empty() or lit_list.is_empty():
		return false
	# 어둠 속에 아무도 없음: 끌어내거나 가림
	var low: DarkUnit = _lowest(lit_list)
	var tether: SkillData = skill_of(logic, "dh_tether")
	if tether != null and _spare(logic, tether):
		for unit: DarkUnit in lit_list:
			if logic.skill_block_reason(tether, unit) == "" and logic.use_skill(tether, unit):
				return true
	var puppet: SkillData = skill_of(logic, "dh_puppet")
	if puppet != null and _spare(logic, puppet):
		for unit: DarkUnit in lit_list:
			if unit.puppet <= 0.0 and logic.skill_block_reason(puppet, unit) == "" and logic.use_skill(puppet, unit, Vector2(logic.dark.margin_side + 40.0, unit.pos.y)):
				return true
	for id: String in ["dh_mist", "dh_eclipse"]:
		var cover: SkillData = skill_of(logic, id)
		if cover != null and _spare(logic, cover) and logic.use_skill(cover, null, low.pos):
			return true
	return false


## ① 달아나는 목격자 ② HP가 가장 낮은 적 — 둘 다 어둠 속에 있는 것만
static func _snatch_dark(logic: DarkBattleLogic) -> bool:
	if logic.snatch_cd > 0.0001:
		return false
	var dark_list: Array = dark_foes(logic)
	var runners: Array = dark_list.filter(func(u: DarkUnit) -> bool: return u.door_left >= 0.0)  # 문을 두드리는 적부터
	if runners.is_empty():
		runners = dark_list.filter(func(u: DarkUnit) -> bool: return u.fleeing)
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
		if unit.is_ally() and unit.talent != "" and unit.on_stage() and unit.hp_ratio() < logic.dark.ai_bless_one_ratio:  # 용병 · 민병 하나 때문에는 안 씀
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
	return foes(logic).filter(func(u: DarkUnit) -> bool: return not logic.unit_lit(u) and (u.tag != "wraith" or u.charmed > 0.0))  # 망령은 어둠 속에서 안 잡힘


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
