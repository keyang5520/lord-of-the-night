class_name DungeonRun
extends RefCounted
## 던전 한 판의 상태와 규칙 (C-324). 화면 없이도 돎. 시험판이라 저장 · 영지 · 밤 지도와 상관없음 (GameState.dungeon이 들고 있음).
## 방을 옮기고, 싸우고, 촛대를 끄거나 켜고, 인장 둘을 모아 보스 문을 엶. HP · 지닌 피 · 갈증은 전투 사이에 이어짐.

const SOUTH: String = "res://data/dungeon/south_crypt.tres"
const BATTLE_RULES: String = "res://data/battle/rules.tres"

var data: DungeonData
var at: String = ""
var seen: Dictionary = {}
var won: Dictionary = {}
var taken: Dictionary = {}
## 촛대 번호 → 켜져 있나
var candles: Dictionary = {}
var shortcut_open: bool = false
var rested: bool = false
var night: int = 1
var minutes: int = 0
## 유닛 id → 남은 HP (0 = 부상, 이번 밤에는 못 싸움)
var hp: Dictionary = {}
var blood: int = 0
var thirst: float = 0.0
var party: Array[UnitData] = []
var finished: bool = false
var fighting: String = ""


static func begin(path: String = SOUTH) -> DungeonRun:
	var made := DungeonRun.new()
	made.data = load(path)
	for one in made.data.rooms:
		if int(one.get("candle", 0)) > 0:
			made.candles[int(one.candle)] = true
	made.party = made._party()
	made._enter_night()
	return made


## 5인 전투 셋팅에서 고른 영주 스킬 · 동료를 그대로 씀 (안 골랐으면 그 기본값)
func _party() -> Array[UnitData]:
	var list: Array[UnitData] = [load("res://data/units/lord.tres") as UnitData]
	for id in DarkTestPlan.MATES:
		if DarkTestPlan.mates.has(id):
			var unit: UnitData = DarkTestPlan.mate(id).duplicate()
			unit.talent_branch = String(DarkTestPlan.branches.get(id, ""))
			unit.star = maxi(unit.star, 3) if unit.talent_branch != "" else unit.star
			list.append(unit)
	return list


func _enter_night() -> void:
	at = String(data.rooms[0].id)
	seen[at] = true
	minutes = 0
	rested = false
	blood = data.start_blood
	thirst = 0.0
	for unit in party:
		hp[unit.id] = max_hp(unit)


func max_hp(unit: UnitData) -> int:
	return unit.at_level(data.party_level).max_hp


## 나갔다가 다음 밤에 다시: HP는 가득, 이긴 방 · 인장 · 촛대 · 지름길은 그대로
func next_night() -> void:
	night += 1
	_enter_night()


func room() -> Dictionary:
	return data.room(at)


func needs_fight(room_id: String) -> bool:
	return not (data.room(room_id).get("enemies", []) as Array).is_empty() and not won.has(room_id)


## 이 방에서 갈 수 있는 방 (열린 지름길까지)
func links(room_id: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray(data.room(room_id).get("links", []))
	if shortcut_open:
		for one in data.rooms:
			var to: String = String(one.get("shortcut", ""))
			if to == "":
				continue
			if room_id == String(one.id):
				out.append(to)
			elif room_id == to:
				out.append(String(one.id))
	return out


## 못 가는 이유 ("" = 갈 수 있음)
func move_block(to: String) -> String:
	if finished:
		return "다 깬 던전"
	if to == at or not links(at).has(to):
		return "이어진 방이 아니에요"
	if needs_fight(at) and not seen.has(to):
		return "적을 이겨야 지나갈 수 있어요"
	if bool(data.room(to).get("boss", false)) and taken.size() < data.seals_needed:
		return "문이 잠겨 있어요 (인장 %d / %d)" % [taken.size(), data.seals_needed]
	return ""


func move(to: String) -> bool:
	if move_block(to) != "":
		return false
	at = to
	seen[to] = true
	minutes += data.move_minutes
	return true


## 지도에 이름이 보이는 방: 가 본 방과 그 옆방
func known(room_id: String) -> bool:
	return seen.has(room_id) or Array(links(room_id)).any(func(other: String) -> bool: return seen.has(other))


func can_take() -> bool:
	return String(room().get("take", "")) != "" and not taken.has(at)


func take() -> bool:
	if not can_take():
		return false
	taken[at] = true
	return true


func can_touch_candle() -> bool:
	return int(room().get("candle", 0)) > 0 and not needs_fight(at) and not finished


func toggle_candle() -> bool:
	if not can_touch_candle():
		return false
	var number: int = int(room().candle)
	candles[number] = not bool(candles[number])
	minutes += data.act_minutes
	return true


func can_rest() -> bool:
	return bool(room().get("rest", false)) and not rested


## 쉬기: 서 있는 사람만 HP가 참. 부상한 동료는 다음 밤까지 못 싸움
func rest() -> bool:
	if not can_rest():
		return false
	rested = true
	minutes += data.rest_minutes
	for unit in party:
		if int(hp[unit.id]) > 0:
			hp[unit.id] = mini(int(hp[unit.id]) + ceili(max_hp(unit) * data.rest_pct / 100.0), max_hp(unit))
	return true


func can_open_shortcut() -> bool:
	return String(room().get("shortcut", "")) != "" and not shortcut_open


func open_shortcut() -> bool:
	if not can_open_shortcut():
		return false
	shortcut_open = true
	minutes += data.act_minutes
	return true


# ── 전투 ──────────────────────────────────────────────

## 지금 방의 전투. 쓰러진 동료는 빠짐
func encounter() -> EncounterData:
	var here: Dictionary = room()
	var made := EncounterData.new()
	made.title = "%s · %s" % [data.title, String(here.name)]
	made.lesson = String(here.get("lesson", ""))
	made.rules = load(BATTLE_RULES)
	made.dark_kind = "night"  # 밤 전투와 같은 적별 배율 (DarkRules.night_unit_mult)
	made.no_enrage = true  # 지하라 새벽빛이 안 들어옴
	made.stage = String(here.stage)
	made.enemy_level = int(here.level)
	made.enemy_hp_mult = float(here.mult[0])
	made.enemy_atk_mult = float(here.mult[1])
	made.carried_blood = blood
	made.thirst = thirst
	made.gimmicks = bool(here.get("boss", false))
	var cards: PackedStringArray = []
	var levels: PackedInt32Array = []
	for unit in party:
		if int(hp[unit.id]) <= 0:
			continue
		made.party.append(unit)
		levels.append(data.party_level)
		cards.append("|".join(PackedStringArray(DarkTestPlan.skills)) if unit.is_lord else "")
	made.party_levels = levels
	made.party_cards = cards
	for id: String in here.enemies:
		made.enemies.append(load("res://data/enemies/%s.tres" % id))
	if made.gimmicks:
		for number in range(1, data.candle_count() + 1):
			made.candles.append(int(bool(candles[number])))
	fighting = at
	return made


## 이어지는 HP를 전투에 넣음 (전투를 만든 바로 뒤)
func carry_in(logic: DarkBattleLogic) -> void:
	for unit in logic.units:
		if unit.team == BattleUnit.Team.PLAYER and hp.has(unit.data.id):
			unit.hp = clampi(int(hp[unit.data.id]), 1, unit.data.max_hp)


## 전투가 끝나면 한 번. 이겼으면 true. 졌으면 쫓겨남: 다음 밤 입구부터
func settle(logic: DarkBattleLogic) -> bool:
	if fighting == "":
		return logic.get_result() == BattleOutcome.Result.VICTORY
	var place: String = fighting
	fighting = ""
	minutes += data.fight_minutes
	if logic.get_result() != BattleOutcome.Result.VICTORY:
		next_night()
		return false
	for unit in logic.units:
		if unit.team == BattleUnit.Team.PLAYER:
			hp[unit.data.id] = maxi(unit.hp, 0)
	blood = logic.carried_blood
	thirst = logic.thirst_gauge
	won[place] = true
	finished = bool(data.room(place).get("boss", false))
	return true
