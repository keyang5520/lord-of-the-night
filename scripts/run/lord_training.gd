class_name LordTraining
extends RefCounted
## 배운 스킬 (skill-cards.md): 영주의 장착 칸 · 레벨업 고르기 · 다듬기, 동료가 배운 것. RunState가 하나 들고 있음 (run.training).
const SNATCH: String = "snatch"
## 고를 것 id의 앞글자: 강적의 심장으로 스킬 모양 바꾸기 (evolve:dh_stroke)
const EVOLVE: String = "evolve:"
## 변형한 스킬의 이름 · 설명: 스킬 id → {name, text}. 효과는 DarkBattleLogic.use_skill, 숫자는 DarkRules의 form_*
static var FORMS: Dictionary = GameText.dict("skill_forms", "FORMS")
## 유닛 id → 레벨업으로 배운 스킬 id 목록 (고유 스킬은 UnitData에 있어서 여기 없음)
var cards: Dictionary = {}
## 영주 카드 다듬기 (C-056, 다 배운 뒤): 스킬 id → {cd: 재사용 −15% 횟수, pow: 효과 +20% 횟수}
## 낚아채기 강화 (C-308)는 스킬 id 자리에 SNATCH: {cd · pow · blood}
var lord_refines: Dictionary = {}
## 강적의 심장을 쓴 횟수: strong_kills보다 적으면 다음 새벽에 고름 (옛 저장에서는 강적의 피로 배운 스킬 수)
var boss_skills: int = 0
## 강적의 자리 → 그 심장으로 고른 것 (evolve:스킬 id, 바꿀 스킬이 없었으면 refine_…)
var hearts: Dictionary = {}
var _formed: Dictionary = {}
## 레벨업 스킬 (skill-cards.md 4장): 유닛 id → 스킬 고르기를 끝낸 레벨 (없으면 1)
var skill_done: Dictionary = {}
## 지금 고르는 레벨업 스킬 {unit_id, level, ids: [2개]} (비면 없음, 저장됨)
var skill_offer: Dictionary = {}
## 영주 장착 스킬 (기본 스킬 id, 해 질 녘에 바꿈). 비어 있으면 아는 것 앞에서부터
var lord_loadout: Array[String] = []

var _run: WeakRef


func _init(run: RunState) -> void:
	_run = weakref(run)


func _r() -> RunState:
	return _run.get_ref() as RunState


## 카드 다듬기를 스킬에 (C-056): 재사용 −15%씩 · 효과(배율) +20%씩
func refined(base: UnitData, skill: SkillData) -> SkillData:
	var r: Dictionary = lord_refines.get(skill.id, {}) if base.is_lord else {}
	var cd_cut: int = int(r.get("cd", 0))
	if cd_cut == 0 and int(r.get("pow", 0)) == 0:
		return skill
	var copy: SkillData = skill.duplicate()
	copy.cooldown_sec = skill.cooldown_sec * pow(0.85, cd_cut)
	copy.power = skill.power * pow(1.2, int(r.get("pow", 0)))
	return copy


## 동료가 배운 스킬 칸 (skill-cards.md 6장): 1, 4레벨부터 2 (C-122) (혈족 회랑이 있으면 혈족 +1, C-011). 영주는 배우는 수에 제한 없음 (장착 칸이 따로)
func card_slots(unit_id: String) -> int:
	var run: RunState = _r()
	if unit_id == "lord":
		return 999
	var extra: int = 0
	return run.plan.companion_learned_slots + extra


## 영주 스킬 장착 칸: 4, 영주 각성 ② (C-050) +1
func lord_equip_slots() -> int:
	var run: RunState = _r()
	return run.plan.lord_equip_slots + (1 if run.awakening >= 2 else 0)


## 영주가 아는 스킬 (기본 2 + 배운 것). 새 성장 규칙이면 영주 스킬 15 가운데 시작 2 + 배운 것 (C-203 3-1)
func lord_known() -> Array[SkillData]:
	var list: Array[SkillData] = []
	for id: String in cards.get("lord", []):
		var skill: SkillData = form(id)
		if skill != null and not list.has(skill):
			list.append(skill)
	return list


## 변형한 스킬인가
func is_evolved(skill_id: String) -> bool:
	return hearts.values().has(EVOLVE + skill_id)


## 지금 영주가 쓰는 모양의 스킬 (변형했으면 이름 · 설명이 바뀐 사본)
func form(skill_id: String) -> SkillData:
	if not is_evolved(skill_id):
		return RunState.load_card(skill_id)
	if not _formed.has(skill_id):
		_formed[skill_id] = evolved_form(RunState.load_card(skill_id))
	return _formed[skill_id]


## 스킬을 변형한 사본. id · 지닌 피 · 재사용은 그대로
static func evolved_form(skill: SkillData) -> SkillData:
	if not FORMS.has(skill.id):
		return skill
	var copy: SkillData = skill.duplicate()
	copy.evolved = true
	copy.display_name = String(FORMS[skill.id].name)
	copy.description = "%s. 변형: %s" % [skill.description, FORMS[skill.id].text]
	return copy


## 영주 장착 스킬 id: 고른 것 중 아는 것, 칸만큼. 아무것도 안 골랐으면 아는 것 앞에서부터
func lord_equipped() -> Array[String]:
	var known: Array[String] = []
	for skill in lord_known():
		known.append(skill.id)
	var source: Array[String] = lord_loadout if not lord_loadout.is_empty() else known
	var result: Array[String] = []
	for skill_id in source:
		if known.has(skill_id) and not result.has(skill_id) and result.size() < lord_equip_slots():
			result.append(skill_id)
	return result


## 영주 스킬 장착 켜기 · 끄기 (낮 상태창 · 해 질 녘, C-093). 칸이 차 있으면 못 켬. 밤 사냥 중엔 못 바꿈. 성공하면 true
func set_lord_equip(skill_id: String, on: bool) -> bool:
	if loadout_locked():
		return false
	var equipped: Array[String] = lord_equipped()
	if on:
		if equipped.has(skill_id) or equipped.size() >= lord_equip_slots():
			return false
		if not lord_known().any(func(s: SkillData) -> bool: return s.id == skill_id):
			return false
		equipped.append(skill_id)
	else:
		if not equipped.has(skill_id) or equipped.size() <= 1:
			return false
		equipped.erase(skill_id)
	lord_loadout = equipped
	return true


## 밤 사냥 중 (출발 ~ 귀환): 영주 스킬을 못 바꿈 (C-093)
func loadout_locked() -> bool:
	var run: RunState = _r()
	return run.departed and not run.night_done


## 상태창 스킬 동그라미 (C-093): 이 스킬을 칸 at에 — 빈 칸(at ≥ 장착 수)이면 뒤에 붙이고, 찬 칸이면 그 스킬과 바꿈 (이미 낀 스킬이면 두 칸 자리 바꿈). 성공하면 true
func place_lord_skill(skill_id: String, at: int) -> bool:
	if loadout_locked() or at < 0 or at >= lord_equip_slots():
		return false
	if not lord_known().any(func(s: SkillData) -> bool: return s.id == skill_id):
		return false
	var list: Array[String] = lord_equipped()
	var from: int = list.find(skill_id)
	if at >= list.size():
		if from >= 0:
			return false  # 이미 끼고 있음
		list.append(skill_id)
	elif from >= 0:
		list[from] = list[at]
		list[at] = skill_id
	else:
		list[at] = skill_id
	lord_loadout = list
	return true


## 다음에 고를 것 {unit_id, level, ids}. 없으면 {}. 영주만: 강적의 심장 (변형) → 정한 레벨의 강화. 동료는 레벨업에 고를 것이 없음
func next_skill_pick() -> Dictionary:
	var run: RunState = _r()
	if not skill_offer.is_empty():
		return skill_offer
	var boss_pick: Dictionary = _boss_skill_pick()
	if not boss_pick.is_empty():
		skill_offer = boss_pick
		return skill_offer
	for lv in range(int(skill_done.get("lord", 1)) + 1, int(run.levels.get("lord", 1)) + 1):
		if not DarkRules.kept().lord_pick_levels.has(lv):
			skill_done["lord"] = lv
			continue
		skill_offer = {"unit_id": "lord", "level": lv, "ids": _refine_offer()}
		return skill_offer
	return {}


## 영주 레벨업 3장 (C-308): 아는 스킬 둘까지 (재사용 또는 효과) + 낚아채기 강화로 채움
func _refine_offer() -> Array[String]:
	var run: RunState = _r()
	var ids: Array[String] = []
	var known: Array = lord_known()
	run.shuffle(known)
	for skill: SkillData in known.slice(0, 2):
		ids.append(("refine_cd:" if run.rng.randf() < 0.5 else "refine_pow:") + skill.id)
	var ups: Array = ["refine_cd:" + SNATCH, "refine_pow:" + SNATCH]
	if int((lord_refines.get(SNATCH, {}) as Dictionary).get("blood", 0)) == 0:  # 피 +1은 한 번만
		ups.append("refine_blood:" + SNATCH)
	run.shuffle(ups)
	for id: String in ups:
		if ids.size() < DarkRules.kept().lord_offer_size:
			ids.append(id)
	return ids


## 강적을 쓰러뜨린 자리에서 바로: 심장으로 바꿀 스킬 고르기를 엶 (화면 BloodScene). 못 고르고 닫으면 새벽 보상 화면에서 고름
func offer_heart(at: String) -> void:
	if skill_offer.is_empty() and BloodReturn.has_heart(at) and not hearts.has(at):
		skill_offer = _heart_offer(at)


## 아는 스킬 가운데 아직 안 바꾼 것 셋까지 (낀 스킬부터). 바꿀 것이 없으면 레벨업과 같은 강화
func _heart_offer(at: String) -> Dictionary:
	var run: RunState = _r()
	var worn: Array[String] = lord_equipped()
	var picks: Array = lord_known().map(func(s: SkillData) -> String: return s.id).filter(func(id: String) -> bool: return FORMS.has(id) and not is_evolved(id))
	run.shuffle(picks)
	picks = picks.filter(func(id: String) -> bool: return worn.has(id)) + picks.filter(func(id: String) -> bool: return not worn.has(id))
	var ids: Array = picks.slice(0, DarkRules.kept().lord_offer_size).map(func(id: String) -> String: return EVOLVE + id)
	return {"unit_id": "lord", "level": int(skill_done.get("lord", 1)), "ids": ids if not ids.is_empty() else Array(_refine_offer()), "boss": true, "at": at}


## 심장을 아직 안 쓴 강적이 있으면 그 고르기 (서쪽 잿빛 송곳니는 본모습을 주므로 안 셈). {} = 없음
func _boss_skill_pick() -> Dictionary:
	var run: RunState = _r()
	if run.territory == null or run.territory.strong_kills <= boss_skills:
		return {}
	for at: String in BloodReturn.HEARTS:
		if run.field_flags.has(Flags.SLAIN + at) and not hearts.has(at):
			return _heart_offer(at)
	return _heart_offer("")


## 고르기에서 하나를 고름 (강적의 심장 = 변형, 레벨업 = 강화). 성공하면 true
func choose_skill(skill_id: String) -> bool:
	if skill_offer.is_empty() or not Array(skill_offer.ids).has(skill_id):
		return false
	var unit_id: String = skill_offer.unit_id
	if bool(skill_offer.get("boss", false)):
		hearts[_heart_key()] = skill_id
	if skill_id.begins_with(EVOLVE):
		_close_skill_pick()
		return true
	if skill_id.begins_with("refine_"):  # 영주 카드 다듬기 (C-056)
		var card_id: String = skill_id.get_slice(":", 1)
		var r: Dictionary = lord_refines.get(card_id, {"cd": 0, "pow": 0})
		var part: String = skill_id.get_slice(":", 0).trim_prefix("refine_")
		r[part] = int(r.get(part, 0)) + 1
		lord_refines[card_id] = r
		_close_skill_pick()
		return true
	if not learn(unit_id, skill_id):
		return false
	auto_equip(unit_id, skill_id)
	_close_skill_pick()
	return true


## 심장을 적어 둘 자리. 어느 강적인지 모르면 (옛 저장) 번호로
func _heart_key() -> String:
	var at: String = String(skill_offer.get("at", ""))
	return at if at != "" and not hearts.has(at) else "heart_%d" % hearts.size()


## 고를 거리 글 (보상 화면): 스킬 · 다듬기. {name, text, path}
func pick_text(unit_id: String, id: String) -> Dictionary:
	var run: RunState = _r()
	if id.begins_with(EVOLVE):
		var base: SkillData = RunState.load_card(id.trim_prefix(EVOLVE))
		return {"name": String(FORMS[base.id].name), "text": String(FORMS[base.id].text), "path": "「%s」에서 바뀜" % base.display_name}
	if id.get_slice(":", 1) == SNATCH:  # 낚아채기 강화 (C-308)
		var dark_rules: DarkRules = DarkRules.kept()
		match id.get_slice(":", 0):
			"refine_cd":
				return {"name": "빠른 손", "text": "낚아채기 재사용 −%d%%" % roundi((1.0 - dark_rules.snatch_up_cd) * 100.0), "path": "낚아채기 강화"}
			"refine_blood":
				return {"name": "깊이 문다", "text": "어둠에서 낚아채 쓰러뜨리면 지닌 피 +%d 더" % dark_rules.snatch_up_blood, "path": "낚아채기 강화"}
		return {"name": "날 선 손톱", "text": "낚아채기 피해 +%d%%" % roundi(dark_rules.snatch_up_pow * 100.0), "path": "낚아채기 강화"}
	if id.begins_with("refine_"):
		var card: SkillData = form(id.get_slice(":", 1))
		return {"name": "「%s」 강화" % card.display_name, "text": "재사용 −15%" if id.begins_with("refine_cd") else "효과 +20%", "path": ""}
	var skill: SkillData = RunState.load_card(id)
	return {"name": skill.display_name, "text": skill.description, "path": ""}


func _close_skill_pick() -> void:
	if bool(skill_offer.get("boss", false)):  # 강적의 심장: 레벨업이 아님
		boss_skills += 1
	else:
		skill_done[String(skill_offer.unit_id)] = int(skill_offer.level)
	skill_offer = {}


## 영주가 새로 배운 스킬은 장착 칸이 남아 있으면 바로 장착
func auto_equip(unit_id: String, skill_id: String) -> void:
	if unit_id != "lord":
		return
	var equipped: Array[String] = lord_equipped()
	if equipped.size() < lord_equip_slots() and not equipped.has(skill_id):
		equipped.append(skill_id)
		lord_loadout = equipped


## 스킬을 배운다. 이미 알거나 칸이 찼으면 false
func learn(unit_id: String, card_id: String) -> bool:
	var list: Array = cards.get(unit_id, [])
	if list.has(card_id):
		return false
	if list.size() >= card_slots(unit_id):
		return false
	list.append(card_id)
	cards[unit_id] = list
	return true


func cards_of(unit_id: String) -> Array:
	return cards.get(unit_id, [])


func to_dict() -> Dictionary:
	return {
		"cards": cards.duplicate(true), "skill_done": skill_done.duplicate(), "skill_offer": skill_offer.duplicate(true), "boss_skills": boss_skills, "hearts": hearts.duplicate(),
		"lord_refines": lord_refines.duplicate(true), "lord_loadout": lord_loadout.duplicate(),
	}


func load_dict(d: Dictionary) -> void:
	for key: String in d.get("skill_done", {}):
		skill_done[key] = int(d.skill_done[key])
	var offer: Dictionary = d.get("skill_offer", {})
	if not offer.is_empty():
		skill_offer = {"unit_id": String(offer.unit_id), "level": int(offer.level), "ids": Array(offer.ids).map(func(x: Variant) -> String: return String(x))}
		if bool(offer.get("boss", false)):
			skill_offer["boss"] = true
			skill_offer["at"] = String(offer.get("at", ""))
			if (skill_offer.ids as Array).any(func(id: String) -> bool: return not id.begins_with(EVOLVE) and not id.begins_with("refine_")):  # 새 스킬을 고르던 옛 저장: 다음에 변형으로 다시 뽑음
				skill_offer = {}
	for at: String in d.get("hearts", {}):
		hearts[at] = String(d.hearts[at])
	lord_loadout.assign(Array(d.get("lord_loadout", [])).map(func(x: Variant) -> String: return String(x)))
	for card_id: String in d.get("lord_refines", {}):
		lord_refines[card_id] = {"cd": int((d.lord_refines[card_id] as Dictionary).get("cd", 0)), "pow": int((d.lord_refines[card_id] as Dictionary).get("pow", 0))}
		if int((d.lord_refines[card_id] as Dictionary).get("blood", 0)) > 0:
			lord_refines[card_id]["blood"] = int(d.lord_refines[card_id].blood)
	var saved_cards: Dictionary = d.get("cards", {})
	for unit_id: String in saved_cards:
		var list: Array = []
		for card_id in saved_cards[unit_id]:
			list.append(String(card_id))
		cards[unit_id] = list
