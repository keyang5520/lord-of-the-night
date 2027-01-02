extends SceneTree
## 기획 수치표(docs/data/*.csv) → 게임 데이터(data/*.tres) 변환기.
## (skills, units, enemies, items, buildings, cards, equipment)
## skills.csv 형식은 effects.md 6장 (효과 2묶음, 발동 조건, owner=직업)
## CSV를 고친 뒤 이걸 돌리면 data/skills, data/units, data/enemies, data/items가 다시 만들어진다.
## (웹으로 치면 스키마/시드 생성 스크립트)
##
## 실행:        Godot_v4.8-stable_win64_console.exe --headless --path . --script res://tools/csv_to_tres.gd
## 미리보기만:  ... --script res://tools/csv_to_tres.gd -- --check   (파일은 안 쓰고 바뀔 내용만 출력)
##
## 안전장치: 모든 행을 먼저 검사하고, 오류가 하나라도 있으면 아무 파일도 쓰지 않는다.
## 성공하면 CSV에서 사라진 .tres(예: 옛 bat_form.tres)는 지운다.

const DOCS: String = "res://docs/data/"

## 도형 색 (표시용이라 CSV에 없음)
const COLORS: Dictionary = {
	"lord": Color(0.6, 0.1, 0.25),
	"blacksmith": Color(0.45, 0.4, 0.35),
	"hunter": Color(0.3, 0.5, 0.3),
	"tax_officer": Color(0.75, 0.65, 0.3),
	"cook": Color(0.7, 0.35, 0.3),
	"wolf": Color(0.45, 0.45, 0.5),
	"bandit": Color(0.55, 0.4, 0.2),
	"priest": Color(0.85, 0.8, 0.55),
	"bandit_archer": Color(0.5, 0.45, 0.25),
	"bandit_accountant": Color(0.6, 0.55, 0.4),
	"silver_monk": Color(0.75, 0.78, 0.85),
	"sigil_wolf": Color(0.55, 0.5, 0.65),
	"ash_fang": Color(0.35, 0.33, 0.35),
	"wolf_alpha": Color(0.62, 0.62, 0.66),  # 회색 갈기 (C-098)
	"vigilante": Color(0.6, 0.45, 0.3),
	"crossbowman": Color(0.55, 0.55, 0.6),
	"hunter_knight": Color(0.85, 0.85, 0.95),
}

## 레벨당 HP·공격력 성장: 전투 적성별 (progression.md 3장). 영주(피의 권능)는 HP +12
const GROWTH_BY_APTITUDE: Dictionary = {"S": [10, 2], "A": [8, 2], "B": [7, 1], "C": [5, 1]}
const LORD_GROWTH: Array = [12, 2]
## 레벨당 방어력 성장 (battle.md 2장, 뺄셈 공식용): 전사 +1.5, 암살자 +1.1, 영주·버서커 +1/2레벨, 나머지 +1/3레벨
const DEF_GROWTH_BY_JOB: Dictionary = {"warrior": 1.5, "berserker": 0.5, "assassin": 1.1}
const LORD_DEF_GROWTH: float = 0.5
const DEFAULT_DEF_GROWTH: float = 1.0 / 3.0
## 고유 스킬 강화판 id 접미사와 그 레벨 (progression.md 4장 고비 레벨)
const UPGRADE_SUFFIXES: Dictionary = {"_lv4": 4, "_lv8": 8, "_lv12": 12}

const ROWS: Dictionary = {"any": BattleTypes.Row.ANY, "front": BattleTypes.Row.FRONT, "back": BattleTypes.Row.BACK}
## 대상 (effects.md 2장). enemy_front 등 나머지 대상은 6단계(효과 부품)에서 추가
const TARGETS: Dictionary = {
	"enemy_one": BattleTypes.Target.ENEMY_ONE,
	"enemy_all": BattleTypes.Target.ENEMY_ALL,
	"ally_one": BattleTypes.Target.ALLY_ONE,
	"self": BattleTypes.Target.SELF,
	"ally_all": BattleTypes.Target.ALLY_ALL,
}
const GRADES: Dictionary = {
	"": BattleTypes.Grade.NONE,
	"common": BattleTypes.Grade.COMMON,
	"uncommon": BattleTypes.Grade.UNCOMMON,
	"rare": BattleTypes.Grade.RARE,
	"unique": BattleTypes.Grade.UNIQUE,
}
const KINDS: Dictionary = {
	"active": BattleTypes.SkillKind.ACTIVE,
	"passive": BattleTypes.SkillKind.PASSIVE,
	"unique_skill": BattleTypes.SkillKind.UNIQUE_SKILL,
}
## 발동 조건 (effects.md 4장)
const TRIGGERS: Dictionary = {
	"": BattleTypes.Trigger.NONE,
	"always": BattleTypes.Trigger.ALWAYS,
	"battle_start": BattleTypes.Trigger.BATTLE_START,
	"turn_start": BattleTypes.Trigger.TURN_START,
	"on_attack": BattleTypes.Trigger.ON_ATTACK,
	"on_basic_attack": BattleTypes.Trigger.ON_BASIC_ATTACK,
	"on_kill": BattleTypes.Trigger.ON_KILL,
	"on_counter": BattleTypes.Trigger.ON_COUNTER,
	"on_hit": BattleTypes.Trigger.ON_HIT,
	"on_ally_down": BattleTypes.Trigger.ON_ALLY_DOWN,
	"hp_below": BattleTypes.Trigger.HP_BELOW,
	"target_has": BattleTypes.Trigger.TARGET_HAS,
	"in_row": BattleTypes.Trigger.IN_ROW,
	"party_has": BattleTypes.Trigger.PARTY_HAS,
	"time_from": BattleTypes.Trigger.TIME_FROM,
}
const LIMITS: Dictionary = {
	"": BattleTypes.Limit.NONE,
	"per_turn": BattleTypes.Limit.PER_TURN,
	"per_battle": BattleTypes.Limit.PER_BATTLE,
}
const REACHES: Dictionary = {"melee": BattleTypes.Reach.MELEE, "ranged": BattleTypes.Reach.RANGED, "self": BattleTypes.Reach.SELF}
const COSTS: Dictionary = {
	"none": BattleTypes.Cost.NONE,
	"hp_pct": BattleTypes.Cost.HP_PCT,
	"carried_blood": BattleTypes.Cost.CARRIED_BLOOD,  # 지닌 피 (C-203 새 전투 영주 스킬)
}
const ELEMENTS: Dictionary = {
	"none": BattleTypes.Element.NONE,
	"physical": BattleTypes.Element.PHYSICAL,
	"fire": BattleTypes.Element.FIRE,
	"silver": BattleTypes.Element.SILVER,
	"dark": BattleTypes.Element.DARK,
}
## 효과 부품 id (effects.md 3장) → 코드에 구현된 효과
const EFFECTS: Dictionary = {
	"drain": BattleTypes.Effect.DRAIN,
	"evade": BattleTypes.Effect.EVADE,
	"charm": BattleTypes.Effect.CHARM,
	"stun": BattleTypes.Effect.STUN,
	"cover": BattleTypes.Effect.COVER,
	"bleed": BattleTypes.Effect.BLEED,
	"weaken": BattleTypes.Effect.WEAKEN,
	"heal": BattleTypes.Effect.HEAL,
	"damage_cut": BattleTypes.Effect.DAMAGE_CUT,
	"kill_heal": BattleTypes.Effect.KILL_HEAL,
	"vulnerable": BattleTypes.Effect.VULNERABLE,
	"armor_break": BattleTypes.Effect.ARMOR_BREAK,
	"delay": BattleTypes.Effect.DELAY,
	"haste": BattleTypes.Effect.HASTE,
	"card_cut": BattleTypes.Effect.CARD_CUT,
	"rest": BattleTypes.Effect.REST,
	"atk_up": BattleTypes.Effect.ATK_UP,
	"def_up": BattleTypes.Effect.DEF_UP,
	"taunt": BattleTypes.Effect.TAUNT,
	"regen": BattleTypes.Effect.REGEN,
	"multi_hit": BattleTypes.Effect.MULTI_HIT,
	"summon": BattleTypes.Effect.SUMMON,
	"flee_self": BattleTypes.Effect.FLEE_SELF,
	"immune": BattleTypes.Effect.IMMUNE,
	"element": BattleTypes.Effect.ELEMENT,
	"pierce": BattleTypes.Effect.PIERCE,
	"execute": BattleTypes.Effect.EXECUTE,
	"detonate": BattleTypes.Effect.DETONATE,
	"cast_delay": BattleTypes.Effect.CAST_DELAY,
	"armor_store": BattleTypes.Effect.ARMOR_STORE,
}
## "부품:대상" 형식으로 param이 꼭 있어야 하는 부품 (summon:wolf, immune:bleed, element:silver)
const PARAM_REQUIRED: Array[String] = ["summon", "immune", "element"]
## secN을 비우면 쓰는 기본 지속 초 (C-051 6장: 출혈 15 · 기절 2.5 · 매혹 4 · 그 밖의 상태 n턴 × 5)
const DEFAULT_SECONDS: Dictionary = {
	"bleed": 15.0, "stun": 2.5, "charm": 4.0, "weaken": 10.0,
	"vulnerable": 10.0, "armor_break": 10.0, "atk_up": 10.0, "def_up": 10.0, "taunt": 5.0, "regen": 15.0,
	"damage_cut": 5.0, "cover": 5.0,
}
## valueN이 꼭 있어야 하는 부품 (크기가 효과의 전부라서)
const VALUE_REQUIRED: Array[String] = [
	"drain", "heal", "damage_cut", "kill_heal", "vulnerable", "armor_break", "delay", "atk_up", "def_up", "regen",
	"multi_hit", "summon", "rest", "pierce", "execute", "cast_delay", "armor_store",
]
## 효과 사전에는 있지만 아직 코드가 없는 부품 (쓰면 오류로 알려준다)
const PLANNED_EFFECTS: Array[String] = [
	"damage", "revive", "poison", "surrender", "phase_hp",
	"counter", "counter_plus", "cleanse", "mp_up", "swap_ally", "pull",
]
## 효과 칸이 몇 묶음인가 (effect1~, effect2~)
const EFFECT_SLOTS: int = 2
## 적 AI (enemies.md 4장)
const AIS: Dictionary = {
	"random": BattleTypes.Ai.RANDOM,
	"weakest": BattleTypes.Ai.WEAKEST,
	"front": BattleTypes.Ai.FRONT,
	"back": BattleTypes.Ai.BACK,
	"lord_first": BattleTypes.Ai.LORD_FIRST,
	"counter_hunter": BattleTypes.Ai.COUNTER_HUNTER,
	"flee": BattleTypes.Ai.FLEE,
	"support": BattleTypes.Ai.SUPPORT,
}
const TIERS: Dictionary = {"normal": BattleTypes.Tier.NORMAL, "elite": BattleTypes.Tier.ELITE, "boss": BattleTypes.Tier.BOSS}

## 변환기가 관리하는 폴더. 여기 있는 .tres 중 CSV에 없는 건 지운다
const OUTPUT_DIRS: Array[String] = ["res://data/skills", "res://data/units", "res://data/enemies", "res://data/items",
	"res://data/buildings", "res://data/cards", "res://data/equipment", "res://data/exclusives", "res://data/night_events", "res://data/rescues", "res://data/stories", "res://data/quests", "res://data/story", "res://data/research", "res://data/battle/stages", "res://data/battle/beats"]
## 카드·장비 등급 (스킬 카드와 같은 이름, skill-cards.md 2장)
const RARITIES: Dictionary = {
	"common": BattleTypes.Grade.COMMON,
	"uncommon": BattleTypes.Grade.UNCOMMON,
	"rare": BattleTypes.Grade.RARE,
	"unique": BattleTypes.Grade.UNIQUE,
}
const ITEM_KINDS: Dictionary = {
	"consumable": ItemData.Kind.CONSUMABLE,
	"material": ItemData.Kind.MATERIAL,
	"upgrade": ItemData.Kind.UPGRADE,
	"valuable": ItemData.Kind.VALUABLE,
}
const ITEM_PLACES: Array[String] = ["battle", "field", "territory", "smithy", "shop"]
const CARD_WHEN: Dictionary = {"day": CardData.When.DAY, "night": CardData.When.NIGHT, "both": CardData.When.BOTH}
const CARD_SPECIALS: Dictionary = {"": CardData.Special.NONE, "cost": CardData.Special.COST, "copy": CardData.Special.COPY}
## 칙령 카드 태그 4종 (cards.md 5장: 피 · 번영 · 그림자 · 군림)
const CARD_TAGS: Array[String] = ["blood", "prosperity", "shadow", "dominion"]
const EQUIP_SLOTS: Dictionary = {
	"weapon": EquipmentData.Slot.WEAPON,
	"armor": EquipmentData.Slot.ARMOR,
	"accessory": EquipmentData.Slot.ACCESSORY,
}
const EQUIP_GROUPS: Dictionary = {
	"weapon": ["melee", "ranged", "magic"],
	"armor": ["light", "heavy"],
	"accessory": [""],
}
const EQUIP_SOURCES: Array[String] = ["smithy", "chest", "boss"]

var _errors: int = 0
var _skills: Dictionary = {}
## companions.csv의 id → job (units.csv의 동료에 붙인다)
var _jobs: Dictionary = {}
## 적 id → UnitData (summon 부품이 찾는다)
var _enemies: Dictionary = {}
## companions.csv의 id → 전투 적성 (S~C)
var _aptitudes: Dictionary = {}
## companions.csv의 id → 감독 ★ (C-099)
var _stars: Dictionary = {}
var _start_loyalty: Dictionary = {}
## companions.csv의 id → 충성 성향 (fear·loyal·ambition·faith·contract)
var _loyalty_types: Dictionary = {}
## items.csv의 id → ItemData (장비 재료 검사용)
var _items: Dictionary = {}
## 재료 칸에 아이템 대신 쓸 수 있는 영지 자원 (resources.md, C-059: 철 → 강철 · 철광석)
const RESOURCE_KEYS: Array[String] = ["gold", "blood", "wood", "stone", "steel", "ore", "food", "plank", "brick"]
## 보관 칸에 쓸 수 있는 것 (C-024: 식량 재료 · 식당 음식 dish)
const STORAGE_KEYS: Array[String] = ["wood", "stone", "ore", "steel", "plank", "brick", "grain", "fish", "meat", "fruit", "flour", "smoked", "dish",
	"beast_sinew", "ledger_scrap", "faded_scripture", "ore_husk", "moon_herb", "shadow_silk", "moon_fang", "soul_ash", "votive_wax", "mana_ore", "rune_stone", "alch_oil", "mana_stone", "arcane_ink", "realm_mark"]  # 연구 재료 4 (C-154) + 마법 재료 (C-112)
## 저장 대기열: [{resource, path}]. 검사를 다 통과한 뒤에만 실제로 쓴다
var _pending: Array[Dictionary] = []


func _init() -> void:
	var check_only: bool = "--check" in OS.get_cmdline_user_args()
	_build_all()
	if _errors > 0:
		printerr("오류 %d개: 아무 파일도 쓰지 않았습니다. CSV나 변환기를 고친 뒤 다시 돌리세요." % _errors)
		quit(1)
		return
	var stale: Array[String] = _find_stale_files()
	if check_only:
		_print_preview(stale)
		quit(0)
		return
	_write_all(stale)
	quit(1 if _errors > 0 else 0)


func _build_all() -> void:
	_make_basic_attacks()
	for row in _read_csv("skills.csv"):
		_make_skill(row)
	_link_upgrades()
	for row in _read_csv("companions.csv"):
		_jobs[row.id] = row.job
		_aptitudes[row.id] = row.battle_aptitude
		_stars[row.id] = int(row.star)
		_start_loyalty[row.id] = int(row.start_loyalty)
		_loyalty_types[row.id] = row.loyalty_type
		if String(row.get("rescue_site", "")) != "":  # ★4 기한 구출 (C-099 4장)
			_make_rescue("sup", row.id, row.name, "", int(row.star), row, "rescue_")
	for row in _read_csv("units.csv"):
		_make_unit(row, false)
	for row in _read_csv("enemies.csv"):
		_make_unit(row, true)
	_link_summons()
	for row in _read_csv("items.csv"):
		_make_item(row)
	for row in _read_csv("buildings.csv"):
		_make_building(row)
	for row in _read_csv("cards.csv"):
		_make_card(row)
	for row in _read_csv("equipment.csv"):
		_make_equipment(row)
	for row in _read_csv("exclusives.csv"):  # 동료 전용 아이템 (C-264)
		_make_exclusive(row)
	for row in _read_csv("masters.csv"):  # ★5 감독 (C-099 6장)
		_make_master(row)
	for row in _read_csv("hunters.csv"):  # 이름 있는 모험가 ★4 (C-099 5장)
		_make_rescue("hunter", row.id, row.name, row.job, int(row.star), row, "")
	for row in _read_csv("quests.csv"):  # 의뢰 게시판 (C-114)
		_make_quest(row)
	_make_opening(_read_csv("prologue_oath.csv"), "res://data/story/prologue_oath.tres", PackedStringArray(["빈 마을", "첫 사냥", "빚진 용병", "숲의 주인", "돌아온 아침", "나눌 빵, 나갈 자리"]))  # 새 이야기 27단계 (C-228: 6장, 6장은 4일부터)
	_make_main_quest(_read_csv("main_quest_oath.csv"), "res://data/story/main_quest_oath.tres")  # 새 이야기의 메인 퀘스트 (C-321)
	_make_side_quests(_read_csv("side_quests.csv"))  # 서브 퀘스트 (C-141)
	for row in _read_csv("night_events.csv"):
		_make_night_event(row)
	_make_research(_read_csv("research.csv"))  # 지하 연구실 연구 나무 (C-154)
	_make_material_sources(_read_csv("material_sources.csv"))  # 재료의 공급처 (resources.md 2-4)
	for row in _read_csv("stages.csv"):  # 새 전투 무대 틀 (C-203)
		_make_stage(row)
	_make_beats(_read_csv("battle_beats.csv"))  # 전투 진행표 (C-226)
	for row in _read_csv("stories.csv"):  # 동료 사연 퀘스트 (C-203 4-3)
		_make_story(row)


func _write_all(stale: Array[String]) -> void:
	for dir in OUTPUT_DIRS:
		DirAccess.make_dir_recursive_absolute(dir)
	for entry in _pending:
		var err: Error = ResourceSaver.save(entry.resource, entry.path)
		if err != OK:
			_error("저장 실패 %s (%d)" % [entry.path, err])
	for path in stale:
		var err: Error = DirAccess.remove_absolute(path)
		if err == OK:
			print("  삭제: ", path)
		else:
			_error("삭제 실패 %s (%d)" % [path, err])
	print("완료: 파일 %d개 저장, %d개 삭제 (오류 %d)" % [_pending.size(), stale.size(), _errors])


## 관리 폴더의 .tres 중 이번에 만들지 않는 파일
func _find_stale_files() -> Array[String]:
	var made: Dictionary = {}
	for entry in _pending:
		made[entry.path] = true
	var stale: Array[String] = []
	for dir in OUTPUT_DIRS:
		if not DirAccess.dir_exists_absolute(dir):
			continue
		for file_name in DirAccess.get_files_at(dir):
			var path: String = dir.path_join(file_name)
			if file_name.get_extension() == "tres" and not made.has(path):
				stale.append(path)
	return stale


## --check: 파일을 쓰지 않고 새로 생길/바뀔/지울 파일과 값 차이를 출력
func _print_preview(stale: Array[String]) -> void:
	var changed: int = 0
	for entry in _pending:
		var path: String = entry.path
		if not FileAccess.file_exists(path):
			print("  새 파일: ", path)
			changed += 1
			continue
		var old: Resource = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
		var diffs: PackedStringArray = _diff(old, entry.resource)
		if not diffs.is_empty():
			print("  변경: %s" % path)
			for line in diffs:
				print("      ", line)
			changed += 1
	for path in stale:
		print("  삭제 예정: ", path)
	print("미리보기: 오류 0, 새로 만들거나 바뀌는 파일 %d개, 지울 파일 %d개 (아무것도 쓰지 않음)" % [changed, stale.size()])


func _diff(old: Resource, new: Resource) -> PackedStringArray:
	var diffs: PackedStringArray = []
	for prop in new.get_property_list():
		if not (prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		var prop_name: String = prop.name
		var before: String = _show(old.get(prop_name)) if old != null else "?"
		var after: String = _show(new.get(prop_name))
		if before != after:
			diffs.append("%s: %s → %s" % [prop_name, before, after])
	return diffs


## 비교용 문자열. 다른 리소스는 파일 이름(id)으로 비교한다
func _show(value: Variant) -> String:
	if value is SkillEffect:
		var e: SkillEffect = value
		return "%s(%d, %s초, %d%%)" % [BattleTypes.Effect.keys()[e.effect], e.value, e.seconds, roundi(e.chance * 100)]
	if value is Resource:
		return (value as Resource).resource_path.get_file().get_basename()
	if value is Array:
		var parts: PackedStringArray = []
		for item in value:
			parts.append(_show(item))
		return "[" + ", ".join(parts) + "]"
	return str(value)


## 기본 공격은 CSV에 없고 battle.md 기준: 무게 1, 배율 1.0
func _make_basic_attacks() -> void:
	var melee := SkillData.new()
	melee.id = "basic_melee"
	melee.display_name = "공격"
	melee.description = "앞줄 적 1명 근접 공격 (배율 1.0)"
	melee.usable_row = BattleTypes.Row.FRONT
	melee.is_basic_attack = true
	_save(melee, "res://data/skills/basic_melee.tres")
	_skills["basic_melee"] = melee

	var ranged := SkillData.new()
	ranged.id = "basic_ranged"
	ranged.display_name = "공격"
	ranged.description = "적 1명 원거리 공격 (배율 1.0)"
	ranged.reach = BattleTypes.Reach.RANGED
	ranged.is_basic_attack = true
	_save(ranged, "res://data/skills/basic_ranged.tres")
	_skills["basic_ranged"] = ranged

	var drop := SkillData.new()  # C-125: 뒷줄 영주의 기본 공격
	drop.id = "basic_blood_drop"
	drop.display_name = "핏방울"
	drop.description = "적 1명 원거리 어둠 공격 (배율 0.8) — 뒷줄에 선 영주의 기본 공격"
	drop.reach = BattleTypes.Reach.RANGED
	drop.power = 0.8
	drop.element = BattleTypes.Element.DARK
	drop.is_basic_attack = true
	_save(drop, "res://data/skills/basic_blood_drop.tres")
	_skills["basic_blood_drop"] = drop


func _make_skill(row: Dictionary) -> void:
	var skill := SkillData.new()
	skill.id = row.id
	skill.display_name = row.name
	skill.owner = row.owner
	skill.grade = _lookup(GRADES, row.grade, "grade", row.id)
	skill.kind = _lookup(KINDS, row.kind, "kind", row.id)
	skill.trigger = _lookup(TRIGGERS, row.trigger, "trigger", row.id)
	skill.trigger_value = row.trigger_value
	skill.limit = _lookup(LIMITS, row.limit, "limit", row.id)
	_check_trigger(skill)
	skill.usable_row = _lookup(ROWS, row.use_row, "use_row", row.id)
	skill.target = _lookup(TARGETS, row.target, "target", row.id)
	skill.reach = _lookup(REACHES, row.range, "range", row.id)
	skill.weight = int(row.weight)
	skill.cost_type = _lookup(COSTS, row.cost_type, "cost_type", row.id)
	skill.cost = int(row.cost)
	skill.cooldown_sec = float(row.cooldown_sec) if row.get("cooldown_sec", "") != "" else 0.0
	skill.ai_condition = _lookup(BattleTypes.AI_CONDITION_IDS, row.get("ai_condition", "") if row.get("ai_condition", "") != "" else "always", "ai_condition", row.id)
	skill.ai_value = row.get("ai_value", "")
	_check_ai_condition(skill)
	skill.power = float(row.power)
	skill.element = _lookup(ELEMENTS, row.element if row.element != "" else "none", "element", row.id)
	var effects: Array[SkillEffect] = []
	for i in range(1, EFFECT_SLOTS + 1):
		var e: SkillEffect = _parse_effect(row, i)
		if e != null:
			effects.append(e)
	skill.effects = effects
	skill.description = _describe(skill, row.note)
	if skill.cost_type == BattleTypes.Cost.CARRIED_BLOOD:  # 새 전투 영주 스킬 (C-203): 효과 부품이 아직 없어 설명은 note 그대로
		skill.description = row.note
	_save(skill, "res://data/skills/%s.tres" % skill.id)
	_skills[skill.id] = skill


## 아이템 전부. 전투 효과는 지금 처리할 수 있는 것(heal_hp, heal_hp_pct …)만 battle_ready
func _make_item(row: Dictionary) -> void:
	var item := ItemData.new()
	item.id = row.id
	item.display_name = row.name
	item.kind = _lookup(ITEM_KINDS, row.kind, "kind", row.id)
	var places := PackedStringArray(_split(row.use_in))
	for place in places:
		if not place in ITEM_PLACES:
			_error("아이템 %s: use_in 값 '%s'을 모름" % [row.id, place])
	item.use_in = places
	item.effect = row.effect
	item.value = int(row.value)
	item.price = int(row.price)
	item.dark_effect = String(row.get("dark_effect", ""))  # 새 전투 효과 (C-203 2-12)
	item.dark_value = int(row.dark_value) if String(row.get("dark_value", "")) != "" else 0
	if item.dark_effect != "" and not DarkBattleLogic.ITEM_TARGETS.has(item.dark_effect):
		_error("아이템 %s: dark_effect 값 '%s'을 모름" % [row.id, item.dark_effect])
	item.proto = row.proto == "true"
	item.self_only = row.target == "self"
	# 영주 전용 여부는 items.csv에 열이 없어 note로 판단한다
	item.lord_only = row.note.begins_with("영주 전용")
	item.description = row.note
	if item.kind == ItemData.Kind.CONSUMABLE and "battle" in places:
		item.battle_ready = true
		match row.effect:
			"heal_hp":
				item.heal = item.value
				item.description = "아군 1명 HP %d 회복" % item.heal
			"heal_hp_pct":
				item.heal_hp_pct = item.value
				item.description = "최대 HP %d%% 회복" % item.heal_hp_pct
			"silver_guard":
				item.silver_guard_pct = item.value
				item.description = "그 전투 동안 교회(수도사·사제)에게 받는 피해 −%d%%" % item.value
			_:
				item.battle_ready = false
		if item.lord_only and item.battle_ready:
			item.description = "영주 전용. " + item.description
	_items[item.id] = item
	_save(item, "res://data/items/%s.tres" % item.id)


func _make_building(row: Dictionary) -> void:
	var building := BuildingData.new()
	building.id = row.id
	building.display_name = row.name
	var size: PackedStringArray = row.size.split("x")
	if row.size == "castle":  # 성 안 시설 (심문실): 지도에 안 놓음
		building.castle_part = true
		building.size = Vector2i.ZERO
	elif size.size() != 2 or not size[0].is_valid_int() or not size[1].is_valid_int():
		_error("건물 %s: size는 '2x2' 형식 ('%s')" % [row.id, row.size])
	else:
		building.size = Vector2i(int(size[0]), int(size[1]))
	building.cost_gold = int(row.cost_gold)
	building.cost_wood = int(row.cost_wood)
	building.cost_stone = int(row.cost_stone)
	building.cost_steel = int(row.cost_steel)
	building.cost_plank = int(row.get("cost_plank", "0"))  # C-021
	building.cost_brick = int(row.get("cost_brick", "0"))
	building.cost_blood = int(row.cost_blood)
	for entry in String(row.get("cost_magic", "")).split(";", false):  # 마법 재료 비용 (C-112): "mana_ore:1;soul_ash:2"
		var parts: PackedStringArray = entry.split(":")
		if parts.size() != 2 or not parts[1].is_valid_int() or not STORAGE_KEYS.has(parts[0]):
			_error("건물 %s: cost_magic은 '재료:수;재료:수' 형식 ('%s')" % [row.id, entry])
			continue
		building.cost_magic[parts[0]] = int(parts[1])
	building.build_seconds = int(row.build_seconds)
	building.unlock_stage = int(row.unlock_stage)
	if building.unlock_stage < 1 or building.unlock_stage > 3:
		_error("건물 %s: unlock_stage는 1~3" % row.id)
	building.unlock_by = String(row.get("unlock_by", ""))  # 열림 사슬 (C-148)
	building.unlock_arg = String(row.get("unlock_arg", ""))
	if not building.unlock_by in ["", "start", "first_res", "res_peak", "built", "first_cook", "night_return", "residents", "first_prisoner", "companions", "fang", "stage", "level", "research", "realm"]:
		_error("건물 %s: unlock_by '%s'를 모름" % [row.id, building.unlock_by])
	if building.unlock_by in ["res_peak", "level"] and building.unlock_arg.split(":").size() != 2:
		_error("건물 %s: unlock_arg는 'id:수' ('%s')" % [row.id, building.unlock_arg])
	building.talent_slot = row.talent_slot == "true"
	building.fit_job = row.fit_job
	building.fit_companion = row.fit_companion
	# fit_job에는 맞는 동료 id(cook = 마르타)가 들어간다. 동료 명단에 없으면 2막 인재 직업(농부·학자 …)으로 보고 알림만
	if row.fit_job != "" and not _jobs.has(row.fit_job):
		print("  (참고) 건물 %s: fit_job '%s'는 아직 없는 인재 (2막)" % [row.id, row.fit_job])
	building.effect_text = row.effect
	building.needs_mana = int(row.needs_mana)
	building.proto = row.proto == "true"
	building.ruin_only = row.get("ruin_only", "") == "true"
	building.category = row.get("category", "")
	building.upkeep_blood = int(row.get("upkeep_blood", "0"))
	building.upkeep_gold = int(row.get("upkeep_gold", "0"))
	building.aura_radius = float(row.get("aura_radius", "0"))
	building.aura_mood = int(row.get("aura_mood", "0"))
	building.aura_text = row.get("aura_text", "")
	building.night_bonus = row.get("night_bonus", "")
	building.slots_owner = int(row.get("slots_owner", "0"))
	building.slots_gather = int(row.get("slots_gather", "0"))
	building.slots_food = int(row.get("slots_food", "0"))
	building.slots_build = int(row.get("slots_build", "0"))  # C-059 건축소
	building.slots_per_level = int(row.get("slots_per_level", "0"))
	building.slots_max = int(row.get("slots_max", "0"))
	building.worker = row.get("worker", "")
	building.purpose = row.get("purpose", "")
	if building.purpose == "":
		print("경고: 건물 %s: purpose 열이 비었음 (C-061, 새 건물은 용도 한 줄을 꼭 채움)" % row.id)
	building.beds = int(row.get("beds", "0"))
	building.rooms = int(row.get("rooms", "0"))
	building.max_count = int(row.get("max_count", "0"))
	building.blueprint = row.get("blueprint", "") == "true"
	building.tooltip = PackedStringArray(_split(row.get("tooltip", "")))
	if building.tooltip.is_empty():
		_error("건물 %s: tooltip 열이 비었음 (C-011, 모든 건물)" % row.id)
	# 보관 칸 (C-059 상한): "wood:100" · "stone:80|steel:30" · 레벨별은 "dish:60/120/200"
	for entry in _split(row.get("storage", "")):
		var parts: PackedStringArray = entry.split(":")
		var caps: Array = []
		for value in (parts[1].split("/") if parts.size() == 2 else PackedStringArray()):
			if value.is_valid_int():
				caps.append(int(value))
		if parts.size() != 2 or caps.is_empty() or not STORAGE_KEYS.has(parts[0]):
			_error("건물 %s: storage는 '자원:칸' 또는 '자원:1레벨/2레벨/3레벨' 형식 ('%s')" % [row.id, entry])
			continue
		building.storage[parts[0]] = caps
	building.max_level = int(row.max_level)
	if building.max_level > 1:
		var levels: Array[Dictionary] = []
		for column in ["upgrade_items_2", "upgrade_items_3"]:
			var items: Dictionary = {}
			for entry in _split(row[column]):
				var parts: PackedStringArray = entry.split(":")
				if parts.size() != 2 or not parts[1].is_valid_int():
					_error("건물 %s: %s는 'id:개수' 형식 ('%s')" % [row.id, column, entry])
					continue
				if not _items.has(parts[0]) and not RESOURCE_KEYS.has(parts[0]):
					_error("건물 %s: %s의 재료 '%s'가 items.csv에 없음" % [row.id, column, parts[0]])
				items[parts[0]] = int(parts[1])
			levels.append(items)
		building.upgrade_items = levels
		building.night_bonuses = PackedStringArray([row.night_bonus_2, row.night_bonus_3])
		building.upgrade_reqs = PackedStringArray([String(row.get("upgrade_req_2", "")), String(row.get("upgrade_req_3", ""))])
		for req: String in building.upgrade_reqs:  # 업그레이드 조건 (C-184): 종류 · 값 형식, 레벨당 2개까지
			var entries: Array[String] = _split(req)
			if entries.size() > 2:
				_error("건물 %s: 업그레이드 조건은 레벨당 2개까지 ('%s')" % [row.id, req])
			for entry: String in entries:
				var kind: String = entry.get_slice(":", 0)
				var parts: int = entry.split(":").size()
				if not (kind in ["built", "research"] and parts == 2 or kind == "level" and parts == 3 or kind in ["residents", "companions", "stage"] and parts == 2 and entry.get_slice(":", 1).is_valid_int()):
					_error("건물 %s: 업그레이드 조건 '%s' 형식이 틀림" % [row.id, entry])
	_save(building, "res://data/buildings/%s.tres" % building.id)


## 밤 지도 글 이벤트 (C-049, field-play.md 6장). 효과 칸 "피:+15;의심_다음날:+8" → {blood: 15, suspicion: 8}
const NIGHT_EVENT_EFFECTS: Dictionary = {"피": "blood", "금화": "gold", "의심_다음날": "suspicion", "영주HP%": "lord_hp_pct",
	"영지민_다음날": "residents", "전투": "battle", "매복": "ambush", "포로": "captive", "충성": "loyalty", "보고": "report", "서브": "side", "요나스": "jonas"}
const NIGHT_EVENT_CONDITIONS: Array[String] = ["", "traveler", "pin", "sidequest"]


## 효과 값 (숫자 또는 단계별 배열)의 가장 작은 값
func _lowest(value: Variant) -> int:
	if value is Array:
		return int((value as Array).min()) if not (value as Array).is_empty() else 0
	return int(value)


func _make_night_event(row: Dictionary) -> void:
	var ev := NightEventData.new()
	ev.id = row.id
	ev.display_name = row.name
	ev.stage = int(row.stage)
	ev.weight = int(row.weight)
	ev.condition = row.condition
	if not ev.condition in NIGHT_EVENT_CONDITIONS:
		_error("글 이벤트 %s: 모르는 조건 '%s'" % [row.id, row.condition])
	ev.text = row.text
	var choices: Array[Dictionary] = []
	for i in range(1, 4):
		var text: String = row.get("choice%d_text" % i, "")
		if text == "":
			continue
		var effects: Dictionary = {}
		for part in String(row.get("choice%d_effects" % i, "")).split(";", false):
			var key: String = part.get_slice(":", 0).strip_edges()
			var value: String = part.substr(part.find(":") + 1).strip_edges() if part.contains(":") else ""
			if not NIGHT_EVENT_EFFECTS.has(key):
				_error("글 이벤트 %s: 모르는 효과 '%s'" % [row.id, key])
				continue
			var effect: String = NIGHT_EVENT_EFFECTS[key]
			match effect:
				"battle", "captive", "report", "side", "jonas":
					effects[effect] = value
				"residents":
					effects[effect] = [int(value.get_slice("~", 0)), int(value.get_slice("~", 1)) if value.contains("~") else int(value)]
				_:
					if value.contains("/"):  # 영지 단계별 값 "15/25/40" (C-050)
						var staged: Array[int] = []
						for part2 in value.split("/", false):
							staged.append(int(part2))
						effects[effect] = staged
					else:
						effects[effect] = int(value)
		choices.append({"text": text, "minutes": int(row.get("choice%d_minutes" % i, "0")), "effects": effects})
	if choices.is_empty():
		_error("글 이벤트 %s: 선택지가 없음" % row.id)
	ev.choices = choices
	ev.must_choose = String(row.get("must_choose", "")) == "1"
	if ev.must_choose and not choices.any(func(c: Dictionary) -> bool: return not (c.effects as Dictionary).has("blood") or _lowest(c.effects.blood) >= 0):
		_error("글 이벤트 %s: must_choose인데 조건 없이 고를 수 있는 선택지 (피 − 없는 것)가 없음 → 막힘" % row.id)
	_save(ev, "res://data/night_events/%s.tres" % ev.id)


## 이름 있는 ★4 · ★5 (C-099 · C-123): 감독관 (companions.csv rescue_ 열) · 이름 있는 모험가 (hunters.csv) · 명인 (masters.csv) → data/rescues/<id>.tres. 데려오는 길은 영입 쪽지 (quests.csv named:<id>)
const RESCUE_NEEDS: Array[String] = ["built", "level", "gold", "mood", "checkups", "wins", "visits", "bed", "day", "flag"]
const MASTER_EFFECTS: Array[String] = ["eff", "training_x2", "text"]
const HUNTER_JOBS: Array[String] = ["warrior", "archer", "buffer", "assassin", "beast", "healer"]


func _make_rescue(kind: String, id: String, display_name: String, job: String, star: int, row: Dictionary, prefix: String) -> void:
	var r := RescueData.new()
	r.id = id
	r.kind = kind
	r.display_name = display_name
	r.job = job
	r.star = star
	r.site = row[prefix + "site"]
	r.need = row[prefix + "need"]
	r.guard = row[prefix + "guard"]
	r.quote = row[prefix + "quote"]
	if kind == "hunter":  # C-203 4-1: 막 (1막 다섯만 영입됨, 0 = 예비) · 합류 ★ · 쪽지가 걸리는 영지 단계
		r.act = int(row.get("act", "1"))
		r.join_star = int(row.get("join_star", "2"))
		r.note_stage = int(row.get("note_stage", "0"))
		r.oath_skill = String(row.get("oath_skill", ""))  # 밤의 서약 (C-228): 합류하면 영주가 돌려받는 스킬
		r.oath_promise = String(row.get("oath_promise", ""))
		r.night_day = int(row.get("night_day", "0"))  # 밤 구출 (C-259)
		r.night_site = String(row.get("night_site", ""))
		r.night_title = String(row.get("night_title", ""))
		r.night_hint = String(row.get("night_hint", ""))
		r.oath_answer = String(row.get("oath_answer", ""))
		r.wait_line = String(row.get("wait_line", ""))
		r.dawn_lines = String(row.get("dawn_lines", ""))
		r.trait_id = String(row.get("trait", ""))
	if kind == "hunter" and not job in HUNTER_JOBS:
		_error("모험가 %s: 모르는 직업 '%s'" % [id, job])
	for part in r.need.split(";", false):
		if not part.get_slice(":", 0) in RESCUE_NEEDS:
			_error("구출 %s: 모르는 조건 '%s'" % [id, part])
	for enemy in r.guard.split("|", false):
		if not FileAccess.file_exists("res://data/enemies/%s.tres" % enemy) and not _pending.any(func(e: Dictionary) -> bool: return String(e.path).ends_with("/%s.tres" % enemy)):
			_error("구출 %s: 모르는 적 '%s'" % [id, enemy])
	_save(r, "res://data/rescues/%s.tres" % id)


## ★5 감독 (masters.csv): 밤 핀 (source pin)은 구출과 같은 흐름, 계약서 (contract)는 어둠의 상인에서
func _make_master(row: Dictionary) -> void:
	var source: String = row.source
	if source == "pin":
		_make_rescue("sup", row.id, row.name, "", 5, row, "")
	else:
		var m := RescueData.new()
		m.id = row.id
		m.kind = "sup"
		m.display_name = row.name
		m.star = 5
		_save(m, "res://data/rescues/%s.tres" % m.id)
	var r: RescueData = _pending[-1].resource
	r.fit = row.fit
	r.source = source
	r.effect_kind = row.effect_kind
	r.effect_value = float(row.effect_value)
	r.effect_text = row.effect_text
	if not source in ["pin", "contract"]:
		_error("★5 감독 %s: 모르는 출처 '%s'" % [row.id, source])
	if not r.effect_kind in MASTER_EFFECTS:
		_error("★5 감독 %s: 모르는 효과 '%s'" % [row.id, r.effect_kind])
	if not FileAccess.file_exists("res://data/buildings/%s.tres" % r.fit):
		_error("★5 감독 %s: 모르는 건물 '%s'" % [row.id, r.fit])


func _make_card(row: Dictionary) -> void:
	var card := CardData.new()
	card.id = row.id
	card.display_name = row.name
	card.when = _lookup(CARD_WHEN, row.when, "when", row.id)
	card.grade = _lookup(RARITIES, row.rarity, "rarity", row.id)
	card.special = _lookup(CARD_SPECIALS, row.special, "special", row.id)
	var tags := PackedStringArray(_split(row.tags))
	for tag in tags:
		if not tag in CARD_TAGS:
			_error("카드 %s: 모르는 태그 '%s'" % [row.id, tag])
	card.tags = tags
	card.value = float(row.value) if row.value != "" else 0.0
	card.value2 = float(row.value2) if row.value2 != "" else 0.0
	card.effect_text = row.effect
	card.open_value = float(row.open_value) if row.open_value != "" else 0.0
	card.open_value2 = float(row.open_value2) if row.open_value2 != "" else 0.0
	card.open_text = row.open_effect
	_save(card, "res://data/cards/%s.tres" % card.id)


func _make_equipment(row: Dictionary) -> void:
	var equip := EquipmentData.new()
	equip.id = row.id
	equip.display_name = row.name
	equip.slot = _lookup(EQUIP_SLOTS, row.slot, "slot", row.id)
	if not row.group in EQUIP_GROUPS.get(row.slot, []):
		_error("장비 %s: %s의 group은 %s 중 하나 ('%s')" % [row.id, row.slot, EQUIP_GROUPS.get(row.slot, []), row.group])
	equip.group = row.group
	equip.tier = int(row.tier)
	equip.grade = _lookup(RARITIES, row.grade, "grade", row.id)
	equip.attack = int(row.atk)
	equip.hp = int(row.hp)
	equip.defense = int(row.def)
	equip.option = row.option
	if not row.source in EQUIP_SOURCES:
		_error("장비 %s: source 값 '%s'을 모름" % [row.id, row.source])
	equip.source = row.source
	equip.cost_gold = int(row.cost_gold)
	var materials: Dictionary = {}
	for entry in _split(row.cost_materials):
		var parts: PackedStringArray = entry.split(":")
		if parts.size() != 2 or not parts[1].is_valid_int():
			_error("장비 %s: 재료는 'id:개수' 형식 ('%s')" % [row.id, entry])
			continue
		if not _items.has(parts[0]) and not RESOURCE_KEYS.has(parts[0]):
			_error("장비 %s: 재료 '%s'가 items.csv에 없음" % [row.id, parts[0]])
		materials[parts[0]] = int(parts[1])
	equip.cost_materials = materials
	_save(equip, "res://data/equipment/%s.tres" % equip.id)


## 동료 전용 아이템 (C-264)
func _make_exclusive(row: Dictionary) -> void:
	var data := ExclusiveData.new()
	data.id = row.id
	data.owner = row.owner
	data.owner_name = row.owner_name
	data.display_name = row.name
	data.core = row.core
	data.core_from = row.core_from
	for entry in _split(row.cost):
		var parts: PackedStringArray = entry.split(":")
		if parts.size() != 2 or not parts[1].is_valid_int() or not RESOURCE_KEYS.has(parts[0]):
			_error("전용 아이템 %s: 재료는 '자원 id:개수' 형식 ('%s')" % [row.id, entry])
			continue
		data.cost[parts[0]] = int(parts[1])
	if not String(row.value).is_valid_float():
		_error("전용 아이템 %s: value는 숫자 ('%s')" % [row.id, row.value])
	data.value = float(row.value)
	data.effect = row.effect
	data.sebas = row.sebas
	if not String(row.skill_cd).is_valid_float() or not String(row.skill_value).is_valid_float():
		_error("전용 아이템 %s: skill_cd · skill_value는 숫자" % row.id)
	data.skill = row.skill
	data.skill_cd = float(row.skill_cd)
	data.skill_value = float(row.skill_value)
	data.skill_text = row.skill_text
	_save(data, "res://data/exclusives/%s.tres" % data.id)


## 동료 AI 조건 값 검사 (effects.md 4장): % · 명 수는 숫자, target_has는 상태 id
func _check_ai_condition(skill: SkillData) -> void:
	match skill.ai_condition:
		BattleTypes.AiCondition.ALWAYS, BattleTypes.AiCondition.ENEMY_CASTING, BattleTypes.AiCondition.LORD_TARGETED, BattleTypes.AiCondition.ENEMY_FLEEING:
			pass
		BattleTypes.AiCondition.TARGET_HAS:
			if not BattleTypes.STATUS_IDS.has(skill.ai_value):
				_error("스킬 %s: ai_value — 모르는 상태 '%s'" % [skill.id, skill.ai_value])
		_:
			if not skill.ai_value.is_valid_int():
				_error("스킬 %s: ai_value는 숫자여야 함 ('%s')" % [skill.id, skill.ai_value])


## 패시브는 발동 조건이 있어야 하고, 액티브는 없어야 한다. 조건 값도 검사
func _check_trigger(skill: SkillData) -> void:
	var is_passive: bool = skill.kind == BattleTypes.SkillKind.PASSIVE
	if is_passive and skill.trigger == BattleTypes.Trigger.NONE:
		_error("스킬 %s: 패시브에는 trigger가 필요함" % skill.id)
	if not is_passive and skill.trigger != BattleTypes.Trigger.NONE:
		_error("스킬 %s: 액티브인데 trigger가 있음" % skill.id)
	var value: String = skill.trigger_value
	match skill.trigger:
		BattleTypes.Trigger.HP_BELOW, BattleTypes.Trigger.TIME_FROM:
			if not value.is_valid_int():
				_error("스킬 %s: trigger_value는 숫자여야 함 ('%s')" % [skill.id, value])
		BattleTypes.Trigger.TARGET_HAS:
			if not BattleTypes.STATUS_IDS.has(value):
				_error("스킬 %s: 모르는 상태 '%s'" % [skill.id, value])
		BattleTypes.Trigger.IN_ROW:
			if value != "front" and value != "back":
				_error("스킬 %s: in_row는 front/back" % skill.id)
		BattleTypes.Trigger.ON_ATTACK:
			if value != "" and value != "lord":
				_error("스킬 %s: on_attack 값은 비우거나 lord" % skill.id)


## effectN / valueN / chanceN(%, 비우면 100) / secN(초) 한 묶음 → SkillEffect. effectN이 비었으면 null
## "summon:wolf"처럼 콜론 뒤는 param
func _parse_effect(row: Dictionary, n: int) -> SkillEffect:
	var text: String = row["effect%d" % n]
	if text == "":
		return null
	var id: String = text.get_slice(":", 0)
	var param: String = text.get_slice(":", 1) if text.contains(":") else ""
	if not EFFECTS.has(id):
		if id in PLANNED_EFFECTS:
			_error("스킬 %s: 효과 '%s'는 아직 구현되지 않은 부품 (6단계)" % [row.id, id])
		else:
			_error("스킬 %s: effects.md에 없는 효과 '%s'" % [row.id, id])
		return null
	var value_text: String = row["value%d" % n]
	if id in VALUE_REQUIRED and value_text == "":
		_error("스킬 %s: 효과 '%s'에는 value%d가 필요함" % [row.id, id, n])
	var sec_text: String = row["sec%d" % n]
	var seconds: float = DEFAULT_SECONDS.get(id, 0.0) if sec_text == "" else float(sec_text)
	var chance_text: String = row["chance%d" % n]
	var e := SkillEffect.make(EFFECTS[id], int(value_text), seconds, 1.0 if chance_text == "" else int(chance_text) / 100.0)
	e.param = param
	if id in PARAM_REQUIRED and param == "":
		_error("스킬 %s: 효과 '%s'는 '%s:대상' 형식이어야 함" % [row.id, id, id])
	if not id in PARAM_REQUIRED and not param in ["", "self", "all"]:
		_error("스킬 %s: 효과 '%s'의 param은 self(쓴 사람에게) 또는 all(card_cut: 모두 0으로)만" % [row.id, id])
	if param == "all" and id != "card_cut":
		_error("스킬 %s: all은 card_cut에만" % row.id)
	if id == "immune" and not BattleTypes.STATUS_IDS.has(param):
		_error("스킬 %s: immune — 모르는 상태 '%s'" % [row.id, param])
	if id == "element" and not ELEMENTS.has(param):
		_error("스킬 %s: element — 모르는 속성 '%s'" % [row.id, param])
	return e


## "<id>_lv4" 같은 강화판을 원래 스킬에 연결한다 (lv4 → lv8 → lv12 순서로 이어짐)
func _link_upgrades() -> void:
	for skill_id: String in _skills:
		for suffix: String in UPGRADE_SUFFIXES:
			if not skill_id.ends_with(suffix):
				continue
			var base_id: String = skill_id.trim_suffix(suffix)
			# _lv8의 원래 스킬은 _lv4판 (있으면)
			for lower: String in UPGRADE_SUFFIXES:
				if UPGRADE_SUFFIXES[lower] < UPGRADE_SUFFIXES[suffix] and _skills.has(base_id + lower):
					base_id += lower
			if not _skills.has(base_id):
				_error("스킬 %s: 강화할 원래 스킬 '%s'가 없음" % [skill_id, base_id])
				continue
			_skills[base_id].upgraded = _skills[skill_id]
			_skills[base_id].upgrade_level = UPGRADE_SUFFIXES[suffix]


## summon:적id → 실제 적 데이터 연결 (적을 다 만든 뒤에)
func _link_summons() -> void:
	for skill: SkillData in _skills.values():
		for e in skill.effects:
			if e.effect == BattleTypes.Effect.SUMMON:
				if _enemies.has(e.param):
					e.summon_unit = _enemies[e.param]
				else:
					_error("스킬 %s: summon — enemies.csv에 없는 적 '%s'" % [skill.id, e.param])


func _make_unit(row: Dictionary, is_enemy: bool) -> void:
	var unit := UnitData.new()
	unit.id = row.id
	unit.display_name = row.name
	unit.color = COLORS.get(row.id, Color.GRAY)
	unit.max_hp = int(row.hp)
	unit.attack = int(row.atk)
	unit.defense = int(row.def)
	unit.beat = float(row.beat)
	unit.basic_attack = _skills["basic_melee"] if row.row == "front" else _skills["basic_ranged"]
	# 새 전투 (C-203 9장): 걸음 · 사거리 · 빛 역할. 비면 0 / "" = DarkRules 기본값
	unit.speed = float(row.get("speed", "")) if row.get("speed", "") != "" else 0.0
	unit.attack_range = float(row.get("range", "")) if row.get("range", "") != "" else 0.0
	if is_enemy:
		unit.light_role = String(row.get("light_role", ""))
		if not DarkTypes.ROLE_IDS.has(unit.light_role):
			_error("적 %s: light_role 값 '%s'을 모름" % [row.id, unit.light_role])
		unit.gimmick = String(row.get("gimmick", ""))
		if unit.gimmick != "" and not GimmickMaker.KINDS.has(unit.gimmick):
			_error("적 %s: gimmick 값 '%s'을 모름" % [row.id, unit.gimmick])
		unit.art = String(row.get("art", ""))
		if unit.art != "" and not FoeArts.ARTS.has(unit.art):
			_error("적 %s: art 값 '%s'을 모름" % [row.id, unit.art])
		unit.light_radius = float(row.get("light_radius", "")) if row.get("light_radius", "") != "" else 0.0

	unit.skills = _skill_list(row.id, _split(row.skills), false)
	unit.passives = _skill_list(row.id, _split(row.get("passive", "")), true)
	# 레벨업 스킬 후보 (skill-cards.md 4장, C-047): id만 (액티브인지 확인)
	var candidates: PackedStringArray = []
	for skill in _skill_list(row.id, _split(row.get("levelup_skills", "")), false):
		candidates.append(skill.id)
	unit.levelup_skills = candidates

	var weaknesses: Array[BattleTypes.Element] = []
	for element in _split(row.element_weak):
		weaknesses.append(_lookup(ELEMENTS, element, "element_weak", row.id))
	unit.weaknesses = weaknesses

	if is_enemy:
		unit.ai = _lookup(AIS, row.ai, "ai", row.id)
		unit.tier = _lookup(TIERS, row.tier, "tier", row.id)
		unit.is_boss = unit.tier == BattleTypes.Tier.BOSS
		unit.faction = row.faction
		unit.region = row.region
		unit.book = String(row.get("book", ""))
		unit.memory_skill = String(row.get("memory", ""))
		if not unit.memory_skill in ["", "none"] and not _skills.has(unit.memory_skill):
			_error("적 %s: memory — skills.csv에 없는 기억 카드 '%s'" % [row.id, unit.memory_skill])
		unit.humanoid = row.humanoid == "true"
		unit.reward_blood = int(row.reward_blood)
		unit.reward_gold = int(row.reward_gold)
		unit.reward_exp = int(row.reward_exp)
		unit.reward_items = PackedStringArray(_split(row.reward_items))
		_parse_phase(unit, row.phase)
		_enemies[unit.id] = unit
		_save(unit, "res://data/enemies/%s.tres" % unit.id)
	else:
		unit.is_lord = row.type == "lord"
		if unit.is_lord:
			unit.hp_per_level = LORD_GROWTH[0]
			unit.atk_per_level = LORD_GROWTH[1]
			unit.def_per_level = LORD_DEF_GROWTH
		if row.type == "companion":
			if _jobs.has(row.id):
				unit.job = _jobs[row.id]
				var growth: Array = GROWTH_BY_APTITUDE.get(_aptitudes[row.id], [0, 0])
				unit.hp_per_level = growth[0]
				unit.atk_per_level = growth[1]
				unit.def_per_level = DEF_GROWTH_BY_JOB.get(unit.job, DEFAULT_DEF_GROWTH)
				unit.star = int(_stars.get(row.id, 0))
				unit.start_loyalty = _start_loyalty.get(row.id, 50)
				unit.loyalty_type = _loyalty_types.get(row.id, "")
			else:
				_error("%s: companions.csv에 없는 동료 (직업을 모름)" % row.id)
		_save(unit, "res://data/units/%s.tres" % unit.id)


## 동료 사연 퀘스트 (C-203 4-3): stories.csv → data/stories/<id>.tres
const STORY_PREPS: Array[String] = ["pay", "show", "level", "spar"]
const STORY_EFFECTS: Array[String] = ["gold", "rage", "suspicion", "scale", "happy", "flag"]


func _make_story(row: Dictionary) -> void:
	var s := StoryData.new()
	s.id = row.id
	s.hunter = row.hunter
	s.to_star = int(row.to_star)
	s.title = row.title
	s.wins = int(row.wins)
	s.wins_star2 = int(row.wins_star2)
	s.min_level = int(row.min_level)
	s.band = int(row.band)
	s.realm = row.realm
	s.prep = row.prep
	s.prep_text = row.prep_text
	s.stage = row.stage
	s.enemies = PackedStringArray(_split(row.enemies))
	s.a_name = row.a_name
	s.a_text = row.a_text
	s.a_effect = row.a_effect
	s.b_name = row.b_name
	s.b_text = row.b_text
	s.b_effect = row.b_effect
	s.open_line = row.open_line
	s.tale = row.tale
	for option in s.prep.split("|", false):
		if not option.get_slice(":", 0) in STORY_PREPS:
			_error("사연 %s: 모르는 낮 준비 '%s'" % [s.id, option])
	for text: String in [s.a_effect, s.b_effect]:
		for part in text.split(";", false):
			if not part.get_slice(":", 0) in STORY_EFFECTS:
				_error("사연 %s: 모르는 값 '%s'" % [s.id, part])
	for enemy in s.enemies:
		if not FileAccess.file_exists("res://data/enemies/%s.tres" % enemy) and not _pending.any(func(e: Dictionary) -> bool: return String(e.path).ends_with("/%s.tres" % enemy)):
			_error("사연 %s: 모르는 적 '%s'" % [s.id, enemy])
	if not _pending.any(func(e: Dictionary) -> bool: return String(e.path).ends_with("/stages/%s.tres" % s.stage)):
		_error("사연 %s: 모르는 무대 '%s'" % [s.id, s.stage])
	_save(s, "res://data/stories/%s.tres" % s.id)


## 전투 진행표 (C-226): battle_beats.csv → data/battle/beats/<script>.tres. 시각 순서로 적음 (when은 지금 time만)
func _make_beats(rows: Array) -> void:
	var made: Dictionary = {}
	for row: Dictionary in rows:
		var beats: DarkBeats = made.get(row.script)
		if beats == null:
			beats = DarkBeats.new()
			beats.id = row.script
			made[row.script] = beats
		var label: String = "전투 진행표 %s %s번" % [row.script, row.order]
		if not DarkBeats.WHENS.has(row.when) or not String(row.value).is_valid_float():
			_error("%s: when '%s' · value '%s' (%s와 수만 됨)" % [label, row.when, row.value, " · ".join(DarkBeats.WHENS)])
		if not DarkBeats.ACTIONS.has(row["do"]):
			_error("%s: do '%s'을 모름" % [label, row["do"]])
		var args := PackedStringArray(_split(row.args))
		for part in args:
			if row["do"] == "spawn" and (part.split(":").size() < 3 or not part.get_slice(":", 1).is_valid_float() or not part.get_slice(":", 2).is_valid_float()):
				_error("%s: spawn '%s' (적:x:y[:stand · flee])" % [label, part])
			if row["do"] == "rule" and not DarkBeats.RULES.has(part.get_slice("=", 0)):
				_error("%s: 모르는 규칙 '%s'" % [label, part])
		if row.when == "time" and not beats.rows.is_empty() and float(row.value) < float(beats.rows[-1].at):
			_error("%s: 시각이 앞줄보다 이름" % label)
		beats.rows.append({"at": float(row.value), "do": row["do"], "who": row.who, "args": args, "text": row.text})
		if row.when != "time":  # 구출 전투 (C-259): 앞줄이 끝난 뒤부터
			beats.rows[-1]["when"] = row.when
	for id: String in made:
		_save(made[id], "res://data/battle/beats/%s.tres" % id)


## 새 전투 무대 틀 (C-203 2-1 · 9장): stages.csv → data/battle/stages/<id>.tres.
## lights "종류:x:y:반지름|…" · ally_spots · enemy_spots "x:y|x:y:역할" (역할을 적으면 그 자리의 적은 데이터의 light_role 대신 그 역할) · tracker_entry · tracker_spot "x:y" · shades "x:y:반지름|…"
func _make_stage(row: Dictionary) -> void:
	var stage := DarkStageData.new()
	stage.id = row.id
	stage.display_name = row.name
	stage.region = row.region
	stage.site = row.site
	stage.backdrop = row.backdrop
	if not ResourceLoader.exists("res://assets/pixel/battle/bg/%s_night.png" % stage.backdrop) and not FileAccess.file_exists("res://assets/pixel/battle/bg/%s_night.png" % stage.backdrop):
		_error("무대 %s: 배경 그림 '%s'이 없음" % [row.id, stage.backdrop])
	stage.dawn_side = row.dawn_side if row.dawn_side != "" else "right"
	if not stage.dawn_side in ["left", "right"]:
		_error("무대 %s: dawn_side 값 '%s'을 모름 (left · right)" % [row.id, stage.dawn_side])
	stage.pin_kinds = PackedStringArray(_split(row.get("pin_kinds", "")))
	for part in _split(row.lights):
		var f: PackedStringArray = part.split(":")
		if f[0] == "moon":  # 달빛: 무대 전체
			stage.moon = true
			continue
		if f[0] == "cloud" and f.size() == 2 and f[1].is_valid_float():  # 구름 그림자: 가운데 x
			stage.cloud_spots.append(float(f[1]))
			continue
		if f.size() != 4 or not DarkTypes.LIGHT_IDS.has(f[0]):
			_error("무대 %s: lights '%s' (종류:x:y:반지름)" % [row.id, part])
			continue
		stage.light_kinds.append(f[0])
		stage.light_spots.append(Vector2(float(f[1]), float(f[2])))
		stage.light_radii.append(float(f[3]))
	for part in _split(row.ally_spots):
		stage.ally_spots.append(_stage_point(row.id, "ally_spots", part))
	for part in _split(row.enemy_spots):
		var f: PackedStringArray = part.split(":")
		var role: String = f[2] if f.size() >= 3 else ""
		if not DarkTypes.ROLE_IDS.has(role):
			_error("무대 %s: enemy_spots '%s'의 역할을 모름" % [row.id, part])
		stage.enemy_spots.append(_stage_point(row.id, "enemy_spots", part))
		stage.enemy_roles.append(role)
	stage.tracker_entry = _stage_point(row.id, "tracker_entry", row.tracker_entry) if row.tracker_entry != "" else Vector2(-1, -1)
	stage.tracker_spot = _stage_point(row.id, "tracker_spot", row.tracker_spot) if row.tracker_spot != "" else Vector2(-1, -1)
	stage.flags = PackedStringArray(_split(row.get("flags", "")))
	for part in _split(row.get("webs", "")):
		var w: PackedStringArray = part.split(":")
		if w.size() != 3:
			_error("무대 %s: webs '%s' (x:y:반지름)" % [row.id, part])
			continue
		stage.web_spots.append(Vector2(float(w[0]), float(w[1])))
		stage.web_radii.append(float(w[2]))
	if stage.ally_spots.is_empty() or stage.enemy_spots.is_empty():
		_error("무대 %s: ally_spots · enemy_spots가 비었음" % row.id)
	_save(stage, "res://data/battle/stages/%s.tres" % stage.id)


func _stage_point(stage_id: String, column: String, text: String) -> Vector2:
	var f: PackedStringArray = text.split(":")
	if f.size() < 2 or not f[0].is_valid_float() or not f[1].is_valid_float():
		_error("무대 %s: %s '%s' (x:y)" % [stage_id, column, text])
		return Vector2.ZERO
	return Vector2(float(f[0]), float(f[1]))


## 스킬 id 목록 → 리소스. want_passive면 패시브만, 아니면 액티브만 받는다
func _skill_list(owner_id: String, ids: Array[String], want_passive: bool) -> Array[SkillData]:
	var list: Array[SkillData] = []
	for skill_id in ids:
		if not _skills.has(skill_id):
			_error("%s: 없는 스킬 '%s'" % [owner_id, skill_id])
			continue
		var skill: SkillData = _skills[skill_id]
		if (skill.kind == BattleTypes.SkillKind.PASSIVE) != want_passive:
			_error("%s: '%s'는 %s 칸에 넣을 수 없음" % [owner_id, skill_id, "passive" if not want_passive else "skills"])
			continue
		list.append(skill)
	return list


## phase 열: "50:hunger|..." → HP 50% 이하에서 붙는 스킬·패시브
func _parse_phase(unit: UnitData, text: String) -> void:
	if text == "":
		return
	var pct: String = text.get_slice(":", 0)
	if not text.contains(":") or not pct.is_valid_int():
		_error("%s: phase는 'HP%%:스킬|스킬' 형식 ('%s')" % [unit.id, text])
		return
	unit.phase_hp_pct = int(pct)
	var skills: Array[SkillData] = []
	var passives: Array[SkillData] = []
	for skill_id in _split(text.get_slice(":", 1)):
		if not _skills.has(skill_id):
			_error("%s: phase에 없는 스킬 '%s'" % [unit.id, skill_id])
		elif _skills[skill_id].kind == BattleTypes.SkillKind.PASSIVE:
			passives.append(_skills[skill_id])
		else:
			skills.append(_skills[skill_id])
	unit.phase_skills = skills
	unit.phase_passives = passives


## 버튼 툴팁용 설명: 대상·배율·효과를 자동으로 적고 note를 붙인다
func _describe(skill: SkillData, note: String) -> String:
	var parts: PackedStringArray = []
	match skill.target:
		BattleTypes.Target.ENEMY_ONE:
			parts.append("적 1명")
		BattleTypes.Target.ENEMY_ALL:
			parts.append("적 전체")
		BattleTypes.Target.ALLY_ONE:
			parts.append("아군 1명")
		BattleTypes.Target.SELF:
			parts.append("자신")
	if skill.power > 0.0:
		var reach: String = "근접" if skill.reach == BattleTypes.Reach.MELEE else "원거리"
		parts.append("%s %s 공격 (배율 %s)" % [BattleTypes.element_name(skill.element), reach, skill.power])
	for e in skill.effects:
		var effect_text: String = _describe_effect(e)
		if e.chance < 1.0:
			effect_text += " (확률 %d%%)" % roundi(e.chance * 100)
		parts.append("→ " + effect_text)
	var text: String = " ".join(parts)
	# 효과가 있으면 note는 대개 같은 설명이라 생략. 패시브는 note가 조건까지 담고 있어 note를 쓴다
	if skill.kind == BattleTypes.SkillKind.PASSIVE and note != "":
		return "(패시브) " + note
	if note != "" and skill.effects.is_empty():
		text += ". " + note
	return text


func _describe_effect(e: SkillEffect) -> String:
	var value: int = e.value
	var sec: String = "%s초" % _sec_text(e.seconds)
	match e.effect:
		BattleTypes.Effect.DRAIN:
			return "준 피해의 %d%%만큼 HP 회복" % value
		BattleTypes.Effect.EVADE:
			return "다음 공격 1번 회피 (최대 10초)"
		BattleTypes.Effect.VULNERABLE:
			return "취약 %s (받는 피해 +%d%%)" % [sec, value]
		BattleTypes.Effect.ARMOR_BREAK:
			return "방어 깨기 %s (방어력 -%d)" % [sec, value]
		BattleTypes.Effect.DELAY:
			return "대상의 다음 행동 +%d박자" % value
		BattleTypes.Effect.HASTE:
			return "대상의 박자 시계 즉시 0 (같은 동료는 6초에 한 번)"
		BattleTypes.Effect.CARD_CUT:
			return "영주 카드 재사용 모두 0으로" if e.param == "all" else "영주 카드 재사용 전부 -%d초" % value
		BattleTypes.Effect.REST:
			return ("자신 " if e.param == "self" else "") + "%d초 동안 행동 안 함" % value
		BattleTypes.Effect.ATK_UP:
			return "공격력 +%d%% %s" % [value, sec]
		BattleTypes.Effect.DEF_UP:
			return "방어력 +%d %s" % [value, sec]
		BattleTypes.Effect.TAUNT:
			return "도발 %s (적이 이 캐릭터만 노림)" % sec
		BattleTypes.Effect.REGEN:
			return "재생 %s (3초마다 최대 HP %d%%)" % [sec, value]
		BattleTypes.Effect.MULTI_HIT:
			return "%d번 연타" % value
		BattleTypes.Effect.SUMMON:
			return "%s 부르기 (최대 %d)" % [e.param, value]
		BattleTypes.Effect.FLEE_SELF:
			return "전투에서 도망"
		BattleTypes.Effect.IMMUNE:
			return "%s 면역" % e.param
		BattleTypes.Effect.ELEMENT:
			return "%s 속성으로 공격" % e.param
		BattleTypes.Effect.PIERCE:
			return "방어력 %d%% 무시" % value
		BattleTypes.Effect.CHARM:
			return "매혹 %s (제 편을 공격, 보스에게는 실패)" % sec
		BattleTypes.Effect.STUN:
			return "기절 %s (보스는 다음 행동 +2초)" % sec
		BattleTypes.Effect.COVER:
			return "%s 동안 대신 피해를 받음" % sec
		BattleTypes.Effect.BLEED:
			return "출혈 %s (3초마다 최대 HP 3%%)" % sec
		BattleTypes.Effect.WEAKEN:
			return "약화 %s" % sec
		BattleTypes.Effect.HEAL:
			return "최대 HP %d%% 회복" % value
		BattleTypes.Effect.DAMAGE_CUT:
			return "%s 동안 받는 피해 -%d%%" % [sec, value]
		BattleTypes.Effect.KILL_HEAL:
			return "쓰러뜨린 적마다 최대 HP %d%% 추가 회복" % value
	return ""


## 2.5 → "2.5", 10.0 → "10"
static func _sec_text(seconds: float) -> String:
	return str(int(seconds)) if is_equal_approx(seconds, roundf(seconds)) else "%.1f" % seconds


func _read_csv(file_name: String) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var file := FileAccess.open(DOCS + file_name, FileAccess.READ)
	if file == null:
		_error("%s 열기 실패" % file_name)
		return rows
	var header: PackedStringArray = file.get_csv_line()
	while not file.eof_reached():
		var line: PackedStringArray = file.get_csv_line()
		if line.size() < header.size():
			continue
		var row: Dictionary = {}
		for i in header.size():
			row[header[i].strip_edges()] = line[i].strip_edges()
		rows.append(row)
	return rows


func _split(text: String) -> Array[String]:
	var list: Array[String] = []
	for part in text.split("|", false):
		list.append(part.strip_edges())
	return list


func _lookup(table: Dictionary, key: String, column: String, owner_id: String) -> int:
	if not table.has(key):
		_error("%s: %s 값 '%s'을 모름" % [owner_id, column, key])
		return 0
	return table[key]


## 바로 쓰지 않고 대기열에 넣는다. 경로는 지금 정해 둬야 유닛이 스킬을 외부 파일로 참조한다
func _save(resource: Resource, path: String) -> void:
	resource.take_over_path(path)
	_pending.append({"resource": resource, "path": path})


func _error(text: String) -> void:
	_errors += 1
	printerr("  ✗ ", text)


## 의뢰 게시판 (C-114): quests.csv → data/quests/<id>.tres
const QUEST_KINDS: Array[String] = ["fetch", "kill", "rescue", "build", "recruit"]
const RECRUIT_TASKS: Array[String] = ["fetch", "kill", "build", "need", "fight"]
const QUEST_KEEPS: Array[String] = ["", "no_human", "no_church"]
## 연구 나무 (C-154): 칸마다 data/research/<id>.tres. 앞 칸 · 여는 건물 · 재료 id를 검사
func _make_research(rows: Array) -> void:
	var ids: Dictionary = {}
	for row in rows:
		ids[String(row.id)] = true
	var building_ids: Dictionary = {}
	for row in _read_csv("buildings.csv"):
		building_ids[String(row.id)] = true
	for row in rows:
		var r := ResearchData.new()
		r.id = row.id
		r.display_name = row.name
		r.glyph = row.glyph
		r.row = int(row.row)
		r.col = float(row.col)
		r.parents = PackedStringArray(String(row.parents).split("|", false))
		for p in r.parents:
			if not ids.has(p):
				_error("연구 %s: 앞 칸 '%s'가 없음" % [row.id, p])
		r.opens_building = PackedStringArray(String(row.opens_building).split("|", false))
		for b in r.opens_building:
			if not building_ids.has(b):
				_error("연구 %s: 건물 '%s'가 없음" % [row.id, b])
		r.opens_upgrade = row.opens_upgrade
		if not r.opens_upgrade in ["", "steel_upgrades", "clinic_lv2", "smithy_enhance", "steel_weapons", "weapon_element"]:
			_error("연구 %s: 모르는 업그레이드 '%s'" % [row.id, r.opens_upgrade])
		for entry in String(row.effect).split("|", false):
			r.effect[entry.get_slice(":", 0)] = int(entry.get_slice(":", 1))
		for entry in String(row.cost).split("|", false):
			var key: String = entry.get_slice(":", 0)
			if not (key in RESOURCE_KEYS or key in STORAGE_KEYS or _items.has(key)):
				_error("연구 %s: 모르는 재료 '%s'" % [row.id, key])
			r.cost[key] = int(entry.get_slice(":", 1))
		r.hours = int(row.hours)
		r.lab_level = int(row.lab_level)
		r.need_stage = maxi(int(row.get("need_stage", "1")), 1)  # C-201: 영지 단계
		r.note = row.note
		r.act = maxi(int(row.get("act", "1")), 1)  # C-170: 2막 칸 (1막엔 숨김)
		r.lane = String(row.get("lane", "material"))  # C-180: 연구 창 갈래
		if not r.lane in ["material", "life", "food", "home", "blood"]:
			_error("연구 %s: 모르는 갈래 '%s'" % [row.id, r.lane])
		r.lane_row = int(row.get("lane_row", "0"))
		r.step = clampi(int(row.get("step", "1")), 1, 8)
		if r.need_stage <= 2 and (r.hours <= 0 or r.cost.is_empty()):  # 2 · 3승급 칸은 2막에서 채움
			_error("연구 %s: 시간 · 재료가 비었음" % row.id)
		_save(r, "res://data/research/%s.tres" % r.id)


## 재료의 공급처: material_sources.csv → data/territory/material_sources.tres. 재료마다 여러 줄, 건물 id를 검사
func _make_material_sources(rows: Array) -> void:
	var building_ids: Dictionary = {}
	for row in _read_csv("buildings.csv"):
		building_ids[String(row.id)] = true
	var table := MaterialSources.new()
	for row in rows:
		var key: String = row.material
		if not (key in RESOURCE_KEYS or key in STORAGE_KEYS or _items.has(key) or MaterialSources.OTHER_TITLES.has(key)):
			_error("재료 공급처: 모르는 재료 '%s'" % key)
		if not MaterialSources.WHEN_TEXT.has(String(row.when)):
			_error("재료 공급처 %s: 모르는 때 '%s'" % [key, row.when])
		if String(row.building) != "" and not building_ids.has(String(row.building)):
			_error("재료 공급처 %s: 모르는 건물 '%s'" % [key, row.building])
		if String(row.text) == "":
			_error("재료 공급처 %s: 글이 비었음" % key)
		table.rows.append({"material": key, "when": String(row.when), "building": String(row.building), "text": String(row.text)})
	_save(table, MaterialSources.PATH)


func _make_quest(row: Dictionary) -> void:
	var q := QuestData.new()
	q.id = row.id
	q.title = row.title
	q.kind = row.kind
	if not q.kind in QUEST_KINDS:
		_error("의뢰 %s: 모르는 종류 '%s'" % [row.id, row.kind])
	q.requester = row.requester
	if not (q.requester in ["resident", "wanderer"] or q.requester.begins_with("companion:") or q.requester.begins_with("owner:")):
		_error("의뢰 %s: 모르는 의뢰한 사람 '%s'" % [row.id, row.requester])
	q.need = _quest_pairs(row.id, row.need)
	if q.need.is_empty() and q.kind != "recruit":
		_error("의뢰 %s: need가 비었음" % row.id)
	q.keep = row.keep
	if not q.keep in QUEST_KEEPS:
		_error("의뢰 %s: 모르는 지킬 조건 '%s'" % [row.id, row.keep])
	q.reward = _quest_pairs(row.id, row.reward)
	q.suspicion = row.suspicion == "true"
	q.weight = int(row.weight)
	q.day_from = int(row.day_from)
	q.rare = row.rare == "true"
	q.text = row.text
	q.where = String(row.get("where", ""))
	if q.where == "" and q.kind != "recruit":
		_error("의뢰 %s: where(어디서)가 비었음" % row.id)
	q.grade = clampi(int(row.get("grade", "1")) if String(row.get("grade", "")).is_valid_int() else 1, 1, 4)  # 난이도 💀1~4 (C-141 6장)
	if q.kind == "recruit":  # 영입 쪽지 (C-123)
		q.recruit = row.recruit
		q.stage = int(row.stage)
		q.easy = row.easy
		q.easy_traits = row.easy_traits
		q.hard = row.hard
		q.hard_traits = row.hard_traits
		q.path = int(row.path) if String(row.path).is_valid_int() else 1
		q.quote = row.quote
		if not q.recruit.get_slice(":", 0) in ["hunter", "sup", "named"]:
			_error("영입 %s: 모르는 사람 '%s'" % [row.id, q.recruit])
		for task: String in [q.easy, q.hard]:
			if not task.get_slice(":", 0) in RECRUIT_TASKS:
				_error("영입 %s: 모르는 할 일 '%s'" % [row.id, task])
	_save(q, "res://data/quests/%s.tres" % q.id)


## "a:1;b|c:2;discount:x:30" → {a: 1, "b|c": 2, "discount:x": 30} (마지막 : 뒤가 수)
func _quest_pairs(id: String, text: String) -> Dictionary:
	var d: Dictionary = {}
	for part in text.split(";", false):
		var at: int = part.rfind(":")
		if at > 0 and not part.substr(at + 1).strip_edges().is_valid_int():  # 「card:hunt_journal」처럼 수가 없으면 1
			d[part.strip_edges()] = 1
			continue
		if at <= 0:
			_error("의뢰 %s: '%s'에 수가 없음" % [id, part])
			continue
		d[part.substr(0, at).strip_edges()] = int(part.substr(at + 1))
	return d


## 서장 퀘스트 단계표 (C-139 · C-228): prologue.csv · prologue_oath.csv → data/story/*.tres. reward = "wood:5;gold:10" (xp_bram = 하겐 경험치)
func _make_opening(rows: Array[Dictionary], path: String, chapters: PackedStringArray) -> void:
	var table := OpeningTable.new()
	var seen: Dictionary = {}
	for row in rows:
		if seen.has(row.id):
			_error("서장 %s: id 겹침" % row.id)
		seen[row.id] = true
		var reward: Dictionary = {}
		for part in String(row.reward).split(";", false):
			var kv: PackedStringArray = part.split(":")
			if kv.size() != 2 or int(kv[1]) <= 0:
				_error("서장 %s: 보상 '%s'" % [row.id, part])
				continue
			reward[kv[0]] = int(kv[1])
		if not String(row.when) in ["day", "night"]:
			_error("서장 %s: when '%s'" % [row.id, row.when])
		table.steps.append({"id": row.id, "chapter": int(row.chapter), "night": String(row.when) == "night", "title": row.title, "goal": row.goal,
			"reward": reward, "reward_text": row.reward_text, "sebas": row.sebas, "ring": row.ring, "from": int(row.get("from", "0"))})
	table.chapters = chapters
	_save(table, path)


## 메인 퀘스트 (C-141 · C-321): main_quest.csv (옛 이야기) · main_quest_oath.csv (새 이야기) → data/story/. 새 칸은 옛 표에 없으니 빈 값
func _make_main_quest(rows: Array[Dictionary], path: String) -> void:
	var table := QuestTable.new()
	for row in rows:
		var picks: Array = []
		for id in String(row.recruit_pick).split("|", false):
			var sup: PackedStringArray = id.split(":")  # sup:★:맞는 건물 · named:이름 있는 관리인
			if not (sup[0] == "sup" and sup.size() == 3 and int(sup[1]) in [1, 2, 3] and TerritoryLogic.building_data(sup[2]) != null) \
				and not (sup[0] == "named" and sup.size() == 2 and ResourceLoader.exists("res://data/quests/rc_%s.tres" % sup[1])):
				_error("메인 %s: 찾아오는 관리인 '%s'" % [row.id, id])
			picks.append(id)
		table.rows.append({"id": row.id, "stage": int(row.stage), "sub": int(row.sub), "title": row.title, "goal": row.goal, "grade": int(row.grade), "unique": row.unique, "recruit_pick": picks,
			"when": row.get("when", ""), "from": int(row.get("from", "0")), "who": row.get("who", ""), "sebas": row.get("sebas", ""), "done": row.get("done", ""),
			"wait": row.get("wait", ""), "question": row.get("question", ""), "answer": row.get("answer", "")})
	_save(table, path)


## 서브 퀘스트 (C-141): side_quests.csv → data/story/side_quests.tres. steps = "a|b|c"
const SIDE_BRANCHES: Array[String] = ["board", "recruit", "night", "realm", "village", "home"]
func _make_side_quests(rows: Array[Dictionary]) -> void:
	var table := QuestTable.new()
	for row in rows:
		if not String(row.branch) in SIDE_BRANCHES:
			_error("서브 %s: 모르는 갈래 '%s'" % [row.id, row.branch])
		if not String(row.grade).is_valid_int() or int(row.grade) < 1 or int(row.grade) > 4:
			_error("서브 %s: 난이도 '%s'" % [row.id, row.grade])
		table.rows.append({"id": row.id, "branch": row.branch, "title": row.title, "grade": int(row.grade), "story": row.story, "where": row.where,
			"steps": Array(String(row.steps).split("|", false)), "unique": row.unique, "miss": row.miss})
	_save(table, "res://data/story/side_quests.tres")
