class_name DarkTestPlan
extends RefCounted
## 5인 테스트 전투 (개발용)의 셋팅: 몇 단계 · 영주 스킬 4칸 · 동료 4명과 ★3 갈래 · 시험용 스위치. 고르는 화면은 DarkTestSetup.
## 게임을 켜 둔 동안만 기억함 (static = 웹의 모듈 전역 변수). 저장 · 런과는 상관없음.
## 단계 = data/encounters/dark/의 test_party5.tres (1단계) → party5_2 ~ N.tres. 파일을 더하면 단계가 늘어남

const DIR: String = "res://data/encounters/dark/"
const MATES: Array[String] = ["bram", "bran", "sera", "kas", "elin"]
const MATE_COUNT: int = 4
const SKILL_COUNT: int = 4
## 시험용 스위치: id → [이름, 설명]
const CHEATS: Dictionary = {
	"blood": ["지닌 피 무한", "지닌 피가 늘 가득"],
	"cooldown": ["재사용 없음", "스킬 · 낚아채기 · 아이템을 바로 다시"],
	"thirst": ["갈증 가득", "본모습 (6번 키)을 언제든"],
	"immortal": ["우리 편 무적", "영주와 동료 HP가 안 줄어듦"],
	"dummy": ["적 HP 회복", "한 방에 쓰러지지 않으면 적 HP가 바로 참"],
	"exclusive": ["전용 아이템", "고른 동료가 모두 자기 전용 아이템을 낀 채로 (C-264)"],
	"forms": ["변형 스킬", "고른 영주 스킬을 모두 강적의 심장으로 바뀐 모양으로"],
	"no_dawn": ["시간 제한 없음", "새벽빛이 안 옴"],
}

static var stage: int = 0
static var skills: Array[String] = ["dh_veil", "dh_whisper", "dh_bless"]
static var mates: Array[String] = ["bram", "bran", "kas", "elin"]
## 동료 → 갈래 ("" · "a" · "b")
static var branches: Dictionary = {}
static var cheats: Dictionary = {}


static func stage_paths() -> PackedStringArray:
	var paths: PackedStringArray = [DIR + "test_party5.tres"]
	while ResourceLoader.exists(DIR + "party5_%d.tres" % (paths.size() + 1)):
		paths.append(DIR + "party5_%d.tres" % (paths.size() + 1))
	return paths


static func stage_data(i: int) -> EncounterData:
	return load(stage_paths()[i]) as EncounterData


static func has_next() -> bool:
	return stage + 1 < stage_paths().size()


static func on(id: String) -> bool:
	return bool(cheats.get(id, false))


static func mate(id: String) -> UnitData:
	return load(DIR + "mates/%s.tres" % id) as UnitData


## 스킬 칸에 넣기 · 빼기. 칸이 다 찼으면 false
static func toggle_skill(id: String) -> bool:
	if skills.has(id):
		skills.erase(id)
	elif skills.size() < SKILL_COUNT:
		skills.append(id)
	else:
		return false
	return true


static func toggle_mate(id: String) -> bool:
	if mates.has(id):
		mates.erase(id)
	elif mates.size() < MATE_COUNT:
		mates.append(id)
	else:
		return false
	return true


## 지금 셋팅대로 만든 전투 (단계 파일의 사본. 파일은 안 바뀜)
static func build() -> EncounterData:
	var made: EncounterData = stage_data(stage).duplicate()
	var level: int = made.party_levels[0]
	var party: Array[UnitData] = [made.party[0]]
	var levels: PackedInt32Array = [level]
	var cards: PackedStringArray = ["|".join(PackedStringArray(skills))]
	for id in MATES:
		if mates.has(id):
			var unit: UnitData = mate(id).duplicate()
			unit.talent_branch = String(branches.get(id, ""))
			unit.star = maxi(unit.star, 3)
			if on("exclusive"):
				var worn: PackedStringArray = unit.gear_options.duplicate()
				worn.append("ex_brann" if id == "bran" else "ex_" + id)
				unit.gear_options = worn
			party.append(unit)
			levels.append(level)
			cards.append("")
	made.party = party
	made.party_levels = levels
	made.party_cards = cards
	made.no_enrage = made.no_enrage or on("no_dawn")
	return made


## 시험용 스위치를 전투에 걸기 (전투 화면이 계산하기 전후로 부름)
static func apply_cheats(logic: DarkBattleLogic) -> void:
	if logic.is_over():
		return
	if on("forms"):
		for i in logic.lord_skills.size():
			if not logic.lord_skills[i].evolved:
				logic.lord_skills[i] = LordTraining.evolved_form(logic.lord_skills[i])
	if on("blood"):
		logic.carried_blood = logic.dark.blood_max
	if on("cooldown"):
		logic.snatch_cd = 0.0
		logic.item_cd = 0.0
		for id: String in logic.skill_cd:
			logic.skill_cd[id] = 0.0
	if on("thirst") and logic.true_form_left <= 0.0:
		logic.thirst_gauge = logic.thirst_max()
	for unit in logic.units:
		if unit.is_active() and on("immortal" if unit.team == BattleUnit.Team.PLAYER else "dummy"):
			unit.hp = unit.data.max_hp
