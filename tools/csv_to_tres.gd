extends SceneTree
## 기획 수치표(docs/data/*.csv) → 게임 데이터(data/*.tres) 변환기. (skills, units, enemies, items)
## CSV를 고친 뒤 이걸 돌리면 data/skills, data/units, data/enemies가 다시 만들어진다.
## (웹으로 치면 스키마/시드 생성 스크립트)
##
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tools/csv_to_tres.gd

const DOCS: String = "res://docs/data/"

## 도형 색 (표시용이라 CSV에 없음)
const COLORS: Dictionary = {
	"lord": Color(0.6, 0.1, 0.25),
	"blacksmith": Color(0.45, 0.4, 0.35),
	"hunter": Color(0.3, 0.5, 0.3),
	"wolf": Color(0.45, 0.45, 0.5),
	"bandit": Color(0.55, 0.4, 0.2),
	"priest": Color(0.85, 0.8, 0.55),
}

## 동료 MP 최대치 (battle.md 1장)
const COMPANION_MAX_MP: int = 30

const ROWS: Dictionary = {"any": BattleTypes.Row.ANY, "front": BattleTypes.Row.FRONT, "back": BattleTypes.Row.BACK}
const TARGETS: Dictionary = {
	"enemy_single": BattleTypes.Target.ENEMY_ONE,
	"enemy_all": BattleTypes.Target.ENEMY_ALL,
	"ally_single": BattleTypes.Target.ALLY_ONE,
	"self": BattleTypes.Target.SELF,
}
const REACHES: Dictionary = {"melee": BattleTypes.Reach.MELEE, "ranged": BattleTypes.Reach.RANGED, "self": BattleTypes.Reach.SELF}
const COSTS: Dictionary = {"none": BattleTypes.Cost.NONE, "mp": BattleTypes.Cost.MP, "blood": BattleTypes.Cost.BLOOD}
const ELEMENTS: Dictionary = {
	"none": BattleTypes.Element.NONE,
	"physical": BattleTypes.Element.PHYSICAL,
	"fire": BattleTypes.Element.FIRE,
	"ice": BattleTypes.Element.ICE,
	"silver": BattleTypes.Element.SILVER,
	"holy": BattleTypes.Element.HOLY,
	"dark": BattleTypes.Element.DARK,
}
## effect 문자열의 접두어 → 효과. "drain_30"처럼 뒤 숫자는 effect_value
const EFFECTS: Dictionary = {
	"drain": BattleTypes.Effect.DRAIN,
	"evade_all": BattleTypes.Effect.EVADE_ALL,
	"charm": BattleTypes.Effect.CHARM,
	"kill_blood": BattleTypes.Effect.KILL_BLOOD,
	"stun": BattleTypes.Effect.STUN,
	"cover": BattleTypes.Effect.COVER,
	"bleed": BattleTypes.Effect.BLEED,
	"burn": BattleTypes.Effect.BURN,
	"weaken": BattleTypes.Effect.WEAKEN,
	"heal": BattleTypes.Effect.HEAL,
}
const AIS: Dictionary = {
	"attack_lowest_hp": BattleTypes.Ai.ATTACK_LOWEST_HP,
	"attack_front": BattleTypes.Ai.ATTACK_FRONT,
	"heal_if_ally_below_50": BattleTypes.Ai.HEAL_IF_ALLY_BELOW_50,
}

var _errors: int = 0
var _skills: Dictionary = {}


func _init() -> void:
	for dir in ["res://data/skills", "res://data/units", "res://data/enemies", "res://data/items"]:
		DirAccess.make_dir_recursive_absolute(dir)
	_make_basic_attacks()
	for row in _read_csv("skills.csv"):
		_make_skill(row)
	for row in _read_csv("units.csv"):
		_make_unit(row, false)
	for row in _read_csv("enemies.csv"):
		_make_unit(row, true)
	for row in _read_csv("items.csv"):
		_make_item(row)
	print("완료: 스킬 %d개, 아이템 생성 (오류 %d)" % [_skills.size(), _errors])
	quit(1 if _errors > 0 else 0)


## 기본 공격은 CSV에 없고 battle.md 4장 표 기준: 행동계수 1, 배율 1.0
func _make_basic_attacks() -> void:
	var melee := SkillData.new()
	melee.id = "basic_melee"
	melee.display_name = "공격"
	melee.description = "앞줄 적 1명 근접 공격 (배율 1.0). 영주는 피 +5"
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


func _make_skill(row: Dictionary) -> void:
	var skill := SkillData.new()
	skill.id = row.id
	skill.display_name = row.name
	skill.usable_row = _lookup(ROWS, row.use_row, "use_row", row.id)
	skill.target = _lookup(TARGETS, row.target, "target", row.id)
	skill.reach = _lookup(REACHES, row.range, "range", row.id)
	skill.ap_cost = int(row.ap_cost)
	skill.cost_type = _lookup(COSTS, row.cost_type, "cost_type", row.id)
	skill.cost = int(row.cost)
	skill.power = float(row.power)
	skill.element = _lookup(ELEMENTS, row.element if row.element != "" else "none", "element", row.id)
	skill.effect_turns = int(row.effect_turns)
	_parse_effect(skill, row.effect)
	# 확률은 note의 "확률 30%"에서 읽는다
	var chance := RegEx.create_from_string("확률\\s*(\\d+)\\s*%").search(row.note)
	if chance != null:
		skill.effect_chance = int(chance.get_string(1)) / 100.0
	skill.description = _describe(skill, row.note)
	_save(skill, "res://data/skills/%s.tres" % skill.id)
	_skills[skill.id] = skill


## 전투용 소모품 중 프로토타입 대상(proto=true)만 만든다
func _make_item(row: Dictionary) -> void:
	if row.kind != "consumable" or row.proto != "true" or not "battle" in _split(row.use_in):
		return
	var item := ItemData.new()
	item.id = row.id
	item.display_name = row.name
	item.self_only = row.target == "self"
	match row.effect:
		"heal_hp":
			item.heal = int(row.value)
			item.description = "아군 1명 HP %d 회복" % item.heal
		"restore_mp":
			item.mp_restore = int(row.value)
			item.description = "아군 1명 MP %d 회복" % item.mp_restore
		"restore_blood":
			item.blood_restore = int(row.value)
			item.lord_only = true
			item.description = "영주 전용. 피 %d 회복" % item.blood_restore
		_:
			_error("아이템 %s: 전투에서 아직 지원하지 않는 effect '%s'" % [row.id, row.effect])
			return
	if int(row.ap_cost) != 1:
		_error("아이템 %s: 행동계수는 지금 1만 지원" % row.id)
	_save(item, "res://data/items/%s.tres" % item.id)


func _parse_effect(skill: SkillData, text: String) -> void:
	if text == "":
		return
	var match_result := RegEx.create_from_string("^([a-z_]+?)(?:_(\\d+))?$").search(text)
	if match_result == null or not EFFECTS.has(match_result.get_string(1)):
		_error("스킬 %s: 모르는 effect '%s'" % [skill.id, text])
		return
	skill.effect = EFFECTS[match_result.get_string(1)]
	if match_result.get_string(2) != "":
		skill.effect_value = int(match_result.get_string(2))


func _make_unit(row: Dictionary, is_enemy: bool) -> void:
	var unit := UnitData.new()
	unit.id = row.id
	unit.display_name = row.name
	unit.color = COLORS.get(row.id, Color.GRAY)
	unit.max_hp = int(row.hp)
	unit.attack = int(row.atk)
	unit.defense = int(row.def)
	unit.speed = int(row.spd)
	unit.max_ap = int(row.ap)
	unit.basic_attack = _skills["basic_melee"] if row.row == "front" else _skills["basic_ranged"]

	var skills: Array[SkillData] = []
	for skill_id in _split(row.skills):
		if _skills.has(skill_id):
			skills.append(_skills[skill_id])
		else:
			_error("%s: 없는 스킬 '%s'" % [row.id, skill_id])
	unit.skills = skills

	var weaknesses: Array[BattleTypes.Element] = []
	for element in _split(row.element_weak):
		weaknesses.append(_lookup(ELEMENTS, element, "element_weak", row.id))
	unit.weaknesses = weaknesses

	if is_enemy:
		unit.ai = AIS.get(row.ai, BattleTypes.Ai.ATTACK_RANDOM)
		unit.humanoid = row.humanoid == "true"
		unit.is_boss = row.get("boss", "") == "true"
		unit.reward_blood = int(row.reward_blood)
		unit.reward_items = PackedStringArray(_split(row.reward_items))
		_save(unit, "res://data/enemies/%s.tres" % unit.id)
	else:
		unit.is_lord = row.type == "lord"
		unit.max_mp = COMPANION_MAX_MP if row.type == "companion" else 0
		_save(unit, "res://data/units/%s.tres" % unit.id)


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
	if skill.deals_damage():
		var reach: String = "근접" if skill.reach == BattleTypes.Reach.MELEE else "원거리"
		parts.append("%s %s 공격 (배율 %s)" % [BattleTypes.element_name(skill.element), reach, skill.power])
	var effect_text: String = _describe_effect(skill)
	if effect_text != "":
		if skill.effect_chance < 1.0:
			effect_text += " (확률 %d%%)" % roundi(skill.effect_chance * 100)
		parts.append("→ " + effect_text)
	var text: String = " ".join(parts)
	# 효과가 있으면 note는 대개 같은 설명이라 생략
	if note != "" and skill.effect == BattleTypes.Effect.NONE:
		text += ". " + note
	return text


func _describe_effect(skill: SkillData) -> String:
	var value: int = skill.effect_value
	var turns: int = skill.effect_turns
	match skill.effect:
		BattleTypes.Effect.DRAIN:
			return "준 피해의 %d%%만큼 피 획득" % value
		BattleTypes.Effect.EVADE_ALL:
			return "다음 내 턴까지 모든 공격 회피"
		BattleTypes.Effect.CHARM:
			return "%d턴 매혹 (제 편을 공격, 보스에게는 실패)" % turns
		BattleTypes.Effect.KILL_BLOOD:
			return "쓰러뜨린 적마다 피 +%d" % value
		BattleTypes.Effect.STUN:
			return "기절 %d턴" % turns
		BattleTypes.Effect.COVER:
			return "다음 내 턴까지 대신 피해를 받음"
		BattleTypes.Effect.BLEED:
			return "출혈 %d턴" % turns
		BattleTypes.Effect.BURN:
			return "화상 %d턴" % turns
		BattleTypes.Effect.WEAKEN:
			return "약화 %d턴" % turns
		BattleTypes.Effect.HEAL:
			return "HP %d 회복" % value
	return ""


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


func _save(resource: Resource, path: String) -> void:
	var err: Error = ResourceSaver.save(resource, path)
	if err != OK:
		_error("저장 실패 %s (%d)" % [path, err])
	resource.take_over_path(path)


func _error(text: String) -> void:
	_errors += 1
	printerr("  ✗ ", text)
