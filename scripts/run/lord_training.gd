class_name LordTraining
extends RefCounted
## 배운 스킬 (skill-cards.md): 영주의 장착 칸 · 레벨업 고르기 · 다듬기, 동료가 배운 것. RunState가 하나 들고 있음 (run.training).
const SNATCH: String = "snatch"
## 특기 (C-056, 임시): id → [이름, 설명]
const PERKS: Dictionary = {"hp": ["강인함", "최대 HP +15%"], "atk": ["날 선 손", "공격력 +15%"], "def": ["굳은살", "방어력 +3"],
	"beat": ["재빠름", "박자 −0.2초"], "cd": ["손에 익음", "스킬 대기 −15%"]}
## 유닛 id → 레벨업으로 배운 스킬 id 목록 (고유 스킬은 UnitData에 있어서 여기 없음)
var cards: Dictionary = {}
## 동료 레벨업 방향 (C-056): 유닛 id → [0 · 1 …] (3 · 6 · 9레벨에 고른 방향 ① = 0 · ② = 1). 같은 방향 3번 = 완성 보너스
var path_choices: Dictionary = {}
## 동료 특기 (C-056, 5 · 10레벨 2장 중 1장): 유닛 id → ["hp", "atk" …]
var perks: Dictionary = {}
## 영주 카드 다듬기 (C-056, 다 배운 뒤): 스킬 id → {cd: 재사용 −15% 횟수, pow: 효과 +20% 횟수}
## 낚아채기 강화 (C-308)는 스킬 id 자리에 SNATCH: {cd · pow · blood}
var lord_refines: Dictionary = {}
## 경계 강적의 피로 되찾은 스킬 수 (C-308, 새 이야기): strong_kills보다 적으면 다음 새벽에 3장 중 1장
var boss_skills: int = 0
## 레벨업 스킬 (skill-cards.md 4장): 유닛 id → 스킬 고르기를 끝낸 레벨 (없으면 1)
var skill_done: Dictionary = {}
## 지금 고르는 레벨업 스킬 {unit_id, level, ids: [2개]} (비면 없음, 저장됨)
var skill_offer: Dictionary = {}
## 레벨업 스킬을 저절로 처리한 줄 (후보 1개 → 바로 배움 · 후보 없음 → 최대 HP) — 귀환 화면이 보여 주고 비움
var skill_notes: Array[String] = []
## 영주 장착 스킬 (기본 스킬 id, 해 질 녘에 바꿈). 비어 있으면 아는 것 앞에서부터
var lord_loadout: Array[String] = []

var _run: WeakRef


func _init(run: RunState) -> void:
	_run = weakref(run)


func _r() -> RunState:
	return _run.get_ref() as RunState


## 카드 다듬기 · 특기 「손에 익음」을 스킬에 (C-056): 재사용 −15%씩 · 효과(배율) +20%씩
func _refined(base: UnitData, skill: SkillData) -> SkillData:
	var r: Dictionary = lord_refines.get(skill.id, {}) if base.is_lord else {}
	var cd_cut: int = int(r.get("cd", 0)) + (1 if Array(perks.get(base.id, [])).has("cd") else 0)
	if cd_cut == 0 and int(r.get("pow", 0)) == 0:
		return skill
	var copy: SkillData = skill.duplicate()
	copy.cooldown_sec = skill.cooldown_sec * pow(0.85, cd_cut)
	copy.power = skill.power * pow(1.2, int(r.get("pow", 0)))
	return copy


## 그 동료가 아직 안 고른 고르기 (방향 · 특기) 수 — 늦게 합류하면 지나간 고르기가 한꺼번에 (C-122)
func pending_picks(unit_id: String) -> int:
	var run: RunState = _r()
	var n: int = 0
	for lv in range(int(skill_done.get(unit_id, 1)) + 1, int(run.levels.get(unit_id, 1)) + 1):
		if run.plan.companion_perk_levels.has(lv):
			n += 1
	return n


## [사연대로 정하기] (C-122): 그 동료의 남은 고르기를 「어울리는 방향」 (동료의 path, 없으면 ①)으로 모두 자동. 칸이 차면 가장 먼저 배운 것을 잊음. 고른 것들의 글
func auto_pick_by_story(unit_id: String) -> PackedStringArray:
	var run: RunState = _r()
	var said: PackedStringArray = []
	var path: int = clampi(int(run.hunter(unit_id).get("path", 0)), 0, 1)
	var data: UnitData = run.roster().get(unit_id)
	for i in 20:
		var pick: Dictionary = next_skill_pick()
		if pick.is_empty() or String(pick.unit_id) != unit_id:
			break
		var ids: Array = pick.ids
		var choice: String = String(ids[0])
		for id: String in ids:
			if data != null and data.levelup_skills.has(id) and data.levelup_skills.find(id) / 3 == path:
				choice = id
		var forget: String = ""
		if not choice.begins_with("perk:") and slots_full(unit_id) and not cards_of(unit_id).is_empty():
			forget = cards_of(unit_id)[0]
		if not choose_skill(choice, forget):
			discard_skill_pick()
			continue
		said.append(String(pick_text(unit_id, choice).name))
	return said


## 동료가 배운 스킬 칸 (skill-cards.md 6장): 1, 4레벨부터 2 (C-122) (혈족 회랑이 있으면 혈족 +1, C-011). 영주는 배우는 수에 제한 없음 (장착 칸이 따로)
func card_slots(unit_id: String) -> int:
	var run: RunState = _r()
	if unit_id == "lord":
		return 999
	var extra: int = 1 if run.kin.has(unit_id) and run.territory != null and run.territory.count_on("kin_gallery") > 0 else 0
	return run.plan.companion_learned_slots + extra


## 영주 스킬 장착 칸: 4, 영주 각성 ② (C-050) +1
func lord_equip_slots() -> int:
	var run: RunState = _r()
	return run.plan.lord_equip_slots + (1 if run.awakening >= 2 else 0)


## 영주가 아는 스킬 (기본 2 + 배운 것). 새 성장 규칙이면 영주 스킬 15 가운데 시작 2 + 배운 것 (C-203 3-1)
func lord_known() -> Array[SkillData]:
	var list: Array[SkillData] = []
	for id: String in cards.get("lord", []):
		var skill: SkillData = RunState.load_card(id)
		if skill != null and not list.has(skill):
			list.append(skill)
	return list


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


## 다음에 고를 레벨업 스킬 {unit_id, level, ids}. 없으면 {}. 동료는 홀수 레벨 (3 · 5 · 7 방향, 8 특기 — C-122), 영주는 매 레벨.
## 후보가 없거나 1개뿐인 고비는 여기서 저절로 처리하고 skill_notes에 한 줄 (귀환 정산에서 모아서 부름)
func next_skill_pick() -> Dictionary:
	var run: RunState = _r()
	if not skill_offer.is_empty():
		return skill_offer
	var boss_pick: Dictionary = _boss_skill_pick()
	if not boss_pick.is_empty():
		skill_offer = boss_pick
		return skill_offer
	var team: Dictionary = run.roster()
	var order: Array = team.keys()  # 귀환 화면 순서 (C-129): 영주 → 동료 (이번 레벨업) → 새로 합류한 동료의 지나간 고르기
	order.sort_custom(func(a: String, b: String) -> bool: return _pick_rank(a) < _pick_rank(b))
	for unit_id: String in order:
		var data: UnitData = team[unit_id]
		var level: int = int(run.levels.get(unit_id, 1))
		for lv in range(int(skill_done.get(unit_id, 1)) + 1, level + 1):
			if data.is_lord and not DarkBattleLogic.load_rules().lord_pick_levels.has(lv):  # 새 이야기 (C-228): 2 · 4 · 6 · 8 · 10레벨에만 고름
				skill_done[unit_id] = lv
				continue
			if data.is_lord:  # 새 이야기 (C-308): 레벨업은 새 스킬이 아니라 가진 스킬 · 낚아채기가 세짐 (새 스킬은 서약 · 경계 강적에서만)
				skill_offer = {"unit_id": unit_id, "level": lv, "ids": _refine_offer()}
				return skill_offer
			if not data.is_lord:  # 동료는 레벨업에 고를 것이 없음 (4-4): ★ 승급이 대신함
				skill_done[unit_id] = lv
				continue
			var candidates: Array[String] = []
			var known_ids: Array = lord_known().map(func(s: SkillData) -> String: return s.id)  # 영주 스킬 가운데 아직 모르는 것에서 (3-1)
			var pool: Array = Array(DarkBattleLogic.load_rules().lord_skill_ids).filter(func(id: String) -> bool: return not known_ids.has(id) and not (RescueLog.oath_skill_ids().has(id)))
			for skill_id: String in pool:
				if not cards_of(unit_id).has(skill_id):
					candidates.append(skill_id)
			if candidates.size() >= 2:
				run._shuffle(candidates)
				skill_offer = {"unit_id": unit_id, "level": lv, "ids": candidates.slice(0, DarkBattleLogic.load_rules().lord_offer_size)}
				return skill_offer
			skill_done[unit_id] = lv
			if candidates.size() == 1:  # 영주: 하나 남으면 바로 배움
				learn(unit_id, candidates[0])
				_auto_equip(unit_id, candidates[0])
				skill_notes.append("%s Lv%d: %s 배웠다." % [data.display_name, lv, BattleTypes.josa("「%s」" % RunState.load_card(candidates[0]).display_name, "을", "를")])
			else:  # 다 배웠으면 카드 다듬기 (C-056): 아는 카드 하나 — 재사용 −15% 또는 효과 +20%
				var known: Array[SkillData] = lord_known()
				if not known.is_empty():
					var card: SkillData = known[run.rng.randi_range(0, known.size() - 1)]
					skill_offer = {"unit_id": unit_id, "level": lv, "ids": ["refine_cd:" + card.id, "refine_pow:" + card.id]}
					return skill_offer
	return {}


## 영주 레벨업 3장 (C-308): 아는 스킬 둘까지 (재사용 또는 효과) + 낚아채기 강화로 채움
func _refine_offer() -> Array[String]:
	var run: RunState = _r()
	var ids: Array[String] = []
	var known: Array = lord_known()
	run._shuffle(known)
	for skill: SkillData in known.slice(0, 2):
		ids.append(("refine_cd:" if run.rng.randf() < 0.5 else "refine_pow:") + skill.id)
	var ups: Array = ["refine_cd:" + SNATCH, "refine_pow:" + SNATCH]
	if int((lord_refines.get(SNATCH, {}) as Dictionary).get("blood", 0)) == 0:  # 피 +1은 한 번만
		ups.append("refine_blood:" + SNATCH)
	run._shuffle(ups)
	for id: String in ups:
		if ids.size() < DarkBattleLogic.load_rules().lord_offer_size:
			ids.append(id)
	return ids


## 경계 강적의 피 (C-308): 네 방향 5칸의 강적 (서쪽 잿빛 송곳니는 본모습을 주므로 빼고)을 이길 때마다 서약으로 안 얻는 스킬 3장 중 1장. {} = 없음
func _boss_skill_pick() -> Dictionary:
	var run: RunState = _r()
	if run.territory == null or run.territory.strong_kills <= boss_skills:
		return {}
	var known: Array = lord_known().map(func(s: SkillData) -> String: return s.id)
	var pool: Array = Array(DarkBattleLogic.load_rules().lord_skill_ids).filter(func(id: String) -> bool: return not known.has(id) and not RescueLog.oath_skill_ids().has(id))
	if pool.is_empty():
		boss_skills = run.territory.strong_kills
		return {}
	run._shuffle(pool)
	for at: String in RunState.BOSS_SKILLS:  # 그 강적에게서 빼앗은 힘은 꼭 셋 안에 (C-320)
		if run.field_flags.has("slain:" + at) and pool.has(RunState.BOSS_SKILLS[at]):
			pool.erase(RunState.BOSS_SKILLS[at])
			pool.push_front(RunState.BOSS_SKILLS[at])
			break
	return {"unit_id": "lord", "level": int(skill_done.get("lord", 1)), "ids": pool.slice(0, DarkBattleLogic.load_rules().lord_offer_size), "boss": true}


## 레벨업 고르기 순서 (C-129): 영주 0 · 고를 것이 하나뿐인 동료 1 · 지나간 고르기가 쌓인 (새로 합류한) 동료 2
func _pick_rank(unit_id: String) -> int:
	if unit_id == "lord":
		return 0
	return 2 if pending_picks(unit_id) >= 2 else 1


## 레벨업 스킬 고르기: 동료 칸이 차 있으면 forget_id를 잊고 배움. 성공하면 true
func choose_skill(skill_id: String, forget_id: String = "") -> bool:
	var run: RunState = _r()
	if skill_offer.is_empty() or not Array(skill_offer.ids).has(skill_id):
		return false
	var unit_id: String = skill_offer.unit_id
	if skill_id.begins_with("perk:"):  # 특기 (C-056)
		var got: Array = perks.get(unit_id, [])
		got.append(skill_id.trim_prefix("perk:"))
		perks[unit_id] = got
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
	if not learn(unit_id, skill_id, forget_id):
		return false
	var data: UnitData = run.roster().get(unit_id)
	if data != null and not data.is_lord and data.levelup_skills.has(skill_id):  # 방향 기록 (C-056)
		var picks: Array = path_choices.get(unit_id, [])
		picks.append(data.levelup_skills.find(skill_id) / 3)
		path_choices[unit_id] = picks
	_auto_equip(unit_id, skill_id)
	_close_skill_pick()
	return true


## 완성 보너스 방향 (같은 방향 3번, C-056): 0 · 1, 없으면 -1
func path_complete(unit_id: String) -> int:
	var picks: Array = path_choices.get(unit_id, [])
	for path in 2:
		if picks.count(path) >= 3:
			return path
	return -1


## 고를 거리 글 (보상 화면): 스킬 · 특기 · 카드 다듬기. {name, text, path}
func pick_text(unit_id: String, id: String) -> Dictionary:
	var run: RunState = _r()
	if id.begins_with("perk:"):
		var perk: Array = PERKS.get(id.trim_prefix("perk:"), ["?", ""])
		return {"name": "특기 「%s」" % perk[0], "text": perk[1], "path": ""}
	if id.get_slice(":", 1) == SNATCH:  # 낚아채기 강화 (C-308)
		var dark_rules: DarkRules = DarkBattleLogic.load_rules()
		match id.get_slice(":", 0):
			"refine_cd":
				return {"name": "빠른 손", "text": "낚아채기 재사용 −%d%%" % roundi((1.0 - dark_rules.snatch_up_cd) * 100.0), "path": "낚아채기 강화"}
			"refine_blood":
				return {"name": "깊이 문다", "text": "어둠에서 낚아채 쓰러뜨리면 지닌 피 +%d 더" % dark_rules.snatch_up_blood, "path": "낚아채기 강화"}
		return {"name": "날 선 손톱", "text": "낚아채기 피해 +%d%%" % roundi(dark_rules.snatch_up_pow * 100.0), "path": "낚아채기 강화"}
	if id.begins_with("refine_"):
		var card: SkillData = RunState.load_card(id.get_slice(":", 1))
		return {"name": "「%s」 강화" % card.display_name, "text": "재사용 −15%" if id.begins_with("refine_cd") else "효과 +20%", "path": ""}
	var skill: SkillData = RunState.load_card(id)
	var data: UnitData = run.roster().get(unit_id)
	var path: String = ""
	if data != null and not data.is_lord and data.levelup_skills.has(id):
		var names: Array = RunState.COMPANION_PATHS.get(run.template_of(unit_id), ["①", "②"])
		path = "%s %s" % ["①" if data.levelup_skills.find(id) < 3 else "②", names[0 if data.levelup_skills.find(id) < 3 else 1]]
	return {"name": skill.display_name, "text": skill.description, "path": path}


## 새 스킬을 버림 (지금 칸 그대로)
func discard_skill_pick() -> void:
	if not skill_offer.is_empty():
		_close_skill_pick()


func _close_skill_pick() -> void:
	if bool(skill_offer.get("boss", false)):  # 경계 강적의 피 (C-308): 레벨업이 아님
		boss_skills += 1
	else:
		skill_done[String(skill_offer.unit_id)] = int(skill_offer.level)
	skill_offer = {}


## 영주가 새로 배운 스킬은 장착 칸이 남아 있으면 바로 장착
func _auto_equip(unit_id: String, skill_id: String) -> void:
	if unit_id != "lord":
		return
	var equipped: Array[String] = lord_equipped()
	if equipped.size() < lord_equip_slots() and not equipped.has(skill_id):
		equipped.append(skill_id)
		lord_loadout = equipped


## 스킬을 배운다. 칸이 차 있으면 forget_id를 지워야 한다. 성공하면 true
func learn(unit_id: String, card_id: String, forget_id: String = "") -> bool:
	var list: Array = cards.get(unit_id, [])
	if list.has(card_id):
		return false
	if forget_id != "":
		if not list.has(forget_id):
			return false
		list.erase(forget_id)
	if list.size() >= card_slots(unit_id):
		return false
	list.append(card_id)
	cards[unit_id] = list
	return true


func cards_of(unit_id: String) -> Array:
	return cards.get(unit_id, [])


func slots_full(unit_id: String) -> bool:
	return cards_of(unit_id).size() >= card_slots(unit_id)


func to_dict() -> Dictionary:
	return {
		"cards": cards.duplicate(true), "skill_done": skill_done.duplicate(), "skill_offer": skill_offer.duplicate(true), "boss_skills": boss_skills,
		"path_choices": path_choices.duplicate(true), "perks": perks.duplicate(true), "lord_refines": lord_refines.duplicate(true), "lord_loadout": lord_loadout.duplicate(),
	}


func load_dict(d: Dictionary) -> void:
	for key: String in d.get("skill_done", {}):
		skill_done[key] = int(d.skill_done[key])
	var offer: Dictionary = d.get("skill_offer", {})
	if not offer.is_empty():
		skill_offer = {"unit_id": String(offer.unit_id), "level": int(offer.level), "ids": Array(offer.ids).map(func(x: Variant) -> String: return String(x))}
		if bool(offer.get("boss", false)):
			skill_offer["boss"] = true
	lord_loadout.assign(Array(d.get("lord_loadout", [])).map(func(x: Variant) -> String: return String(x)))
	for unit_id: String in d.get("path_choices", {}):
		path_choices[unit_id] = Array(d.path_choices[unit_id]).map(func(x: Variant) -> int: return int(x))
	for unit_id: String in d.get("perks", {}):
		perks[unit_id] = Array(d.perks[unit_id]).map(func(x: Variant) -> String: return String(x))
	for card_id: String in d.get("lord_refines", {}):
		lord_refines[card_id] = {"cd": int(d.lord_refines[card_id].get("cd", 0)), "pow": int(d.lord_refines[card_id].get("pow", 0))}
		if int(d.lord_refines[card_id].get("blood", 0)) > 0:
			lord_refines[card_id]["blood"] = int(d.lord_refines[card_id].blood)
	var saved_cards: Dictionary = d.get("cards", {})
	for unit_id: String in saved_cards:
		var list: Array = []
		for card_id in saved_cards[unit_id]:
			list.append(String(card_id))
		cards[unit_id] = list
