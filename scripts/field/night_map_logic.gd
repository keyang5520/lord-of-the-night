class_name NightMapLogic
extends RefCounted
## 밤 지도 한 밤의 규칙 (C-049, field-play.md · field.md). 화면을 모르기 때문에 테스트에서 그대로 돌릴 수 있다.
## 웹으로 치면 화면 없는 상태 스토어: 화면(night_map_scene.gd)은 이걸 읽어 그리고, 누르면 함수를 부른다.
##
## 사용 흐름 (화면 쪽):
##   place_pins() — 밤 시작에 한 번 (튜토리얼 3~5일은 고정 핀, 그 뒤로는 무작위)
##   travel_minutes(자리) / can_move(자리) → move_to(자리) — 길 따라 이동, 시계가 그만큼 흐름
##   pin_options() → act(id) — 도착한 핀에서 할 일 (싸운다 · 쓸어버리기 · 선택지 · 채집 …)
##   battle_requested 신호 → 전투 화면 → add_battle_loot(전투) · resolve_battle(결과)
##   use_bat() · use_dark() · use_scent() — 영주 지도 능력 (field-play.md 7장)
##   go_home() — 성까지 가장 빠른 길 (박쥐 탑에 있고 켜져 있으면 순간 이동)
## 시계는 행동할 때만 흐른다 (field.md 1장): 이동 · 전투 · 이벤트 · 채집 · 쓸어버리기 · 피 냄새 · 박쥐 탑.

signal message(text: String)
signal changed
## {enemies: Array[String], enemy_level: int, initiative: FieldLogic.Initiative}
signal battle_requested(request: Dictionary)
## 핀에서 동료가 합류함 (리라 · 핀치). RunState가 받아 파티에 넣는다
signal recruited(unit_id: String)

const BATTLE_KINDS: Array[String] = ["beast", "bandit", "ruin", "church", "boss"]
const KIND_NAMES: Dictionary = {"beast": "짐승 무리", "bandit": "도적 야영지", "ruin": "유적 · 예배당", "church": "교회 야영지",
	"traveler": "나그네", "event": "글 이벤트", "gather": "채집", "treasure": "보물", "boss": "보스"}
## 지도 능력이 있는 동료 (field-play.md 7장): 볼크(대장장이) 길 뚫기 · 리라(사냥꾼) 멀리 보기 · 마르타(요리사) 자물쇠 따기
const VOLK: String = "blacksmith"
const LIRA: String = "hunter"
const MARTHA: String = "cook"
const EVENT_DIR: String = "res://data/night_events/"

var map: NightMapData
var rules: FieldRules
var day: int = 1
## "full" 보름 · "new" 그믐 · "" 보통
var moon: String = ""
## 보름 보스를 놓을 밤인가 (RunPlan.boss_nights)
var boss_night: bool = false
## 이 밤의 보스 무리 (C-058, RunPlan.boss_groups): {group, level, site}. 비면 지도의 첫 보스
var boss_override: Dictionary = {}
## 밤이 시작한 시각 (0시부터 분): 보통 18:00, 보름 16:00, 그믐 20:00, 첫 밤 22:00. 06:00이 새벽
var start_clock: int = 18 * 60
## 밤 시작부터 흐른 분 · 새벽(06:00)까지의 길이
var minutes: int = 0
var night_length: int = 12 * 60
## 영주가 있는 자리
var site: String = "castle"
## 자리 id → 핀 {kind, fog, battles: [적|적], level, enemy_first: [bool], index, event, recruit, done, choices_done}
var pins: Dictionary = {}
## 이 밤에 얻은 것: 아이템 id(또는 wood·stone·iron·gold·blood·residents·exp) → 수
var loot: Dictionary = {}
## 1막 동안 남는 상태 (런이 넘겨줌): "tower:<자리>" 박쥐 탑을 켬
var flags: Dictionary = {}
var party_ids: Array[String] = []
var party_level: float = 1.0
## 파티 전투력 (RunState.party_power, 위험도 해골용). 0이면 party_ids · party_level로 어림
var party_power: float = 0.0
## 이 밤 핀에 숨어 있는 동료: 자리 id → 유닛 id (RunPlan.recruits)
var recruit_points: Dictionary = {}
## 영주 지도 능력 남은 횟수 · 다음 이동은 박쥐로 · 다음 전투는 기습 · 피 냄새를 썼나
var bat_left: int = 2
var dark_left: int = 2
var scent_left: int = 1
var bat_next: bool = false
var dark_ready: bool = false
var scent_used: bool = false
## 영주 HP를 써야 할 양 (최대 HP %의 합, 런이 적용하고 0으로)
var lord_hp_cost_pct: int = 0
## 06:00 이후 햇빛 피해 횟수 (런이 영주 HP에 적용)
var sun_hits: int = 0
var returned: bool = false
## 다음 날 의심 · 새벽 보고 한 줄 · 포로 · 동료 충성 변화 (귀환 때 런이 처리)
var suspicion: int = 0
var notes: Array[String] = []
var captives: Array[String] = []
var loyalty_change: int = 0
## 핀 사이 이동 시간 배율 (칙령 달빛 걸음 −10% · 그림자 4장 −20%, C-047)
var move_mult: float = 1.0
## 칙령 (C-055): 피 냄새 맡는 개 = 시간 0 · 드러난 핀 전투 피 +N% / 새벽 지각생 = 해 뜬 뒤 N분 햇빛 없음 / 그림자 군주 = 안개 없음
var scent_free: bool = false
var scent_blood_pct: float = 0.0
var sun_grace: int = 0
var no_fog: bool = false
## 이번 밤 새로 밝힌 자리 수 (칙령 「밤의 지도책」 성장)
var revealed: int = 0
## 이번 밤 이긴 전투 수 (귀환 보상 칙령 카드의 금색 확률, rewards.md 3장)
var wins: int = 0
## 지금 열려 있는 글 이벤트 선택 (전투로 이어지면 끝날 때 닫힘)
var _battle: Dictionary = {}
var witch: WitchLogic = null
## 영지 단계 1~3 (C-050): 글 이벤트의 단계별 값 "15/25/40" 중 고름
var stage: int = 1
var rng: RandomNumberGenerator = RandomNumberGenerator.new()


## 리라가 사냥막을 감독하면 1 (보통 밤 전투 핀 +1, C-052)
var extra_battle_pins: int = 0
## 영지 의심 단계 (C-057, SecretLogic.stage): 2 감시 → 교회 핀 최소 1, 3 수배 → 그 교회 핀이 순찰대 (레벨 +2, 전투 2)
var suspicion_stage: int = 0
## 가짜 뱀파이어 사냥 (C-057): 오늘 밤 할 수 있나 (영지가 정함) · 할 수 있는 자리 (짐승 핀을 막 이긴 곳) · 했나
var fake_hunt_allowed: bool = false
var fake_hunt_site: String = ""
var fake_hunt_done: bool = false


func _init(p_map: NightMapData, p_rules: FieldRules = null, p_day: int = 1, p_moon: String = "", p_start_clock: int = -1) -> void:
	map = p_map
	rules = p_rules if p_rules != null else FieldRules.new()
	day = p_day
	moon = p_moon
	start_clock = p_start_clock if p_start_clock >= 0 else rules.night_start
	if p_start_clock < 0:
		match moon:  # 보름 +2시간 (해 질 녘이 이름) · 그믐 −2시간 (field.md 1장)
			"full":
				start_clock -= rules.full_moon_extra_minutes
			"new":
				start_clock += rules.new_moon_cut_minutes
	var dawn: int = (rules.night_start + rules.night_length) % (24 * 60)
	night_length = posmod(dawn - start_clock, 24 * 60)
	site = map.site_by_role("castle").get("id", "castle")
	bat_left = rules.bat_uses
	dark_left = rules.dark_uses
	scent_left = rules.scent_uses


# ── 조회 ──────────────────────────────────────────────

## 지금 시각 "21:30"
func clock_text(at: int = -1) -> String:
	var total: int = (start_clock + (minutes if at < 0 else at)) % (24 * 60)
	return "%02d:%02d" % [total / 60, total % 60]


func is_dawn() -> bool:
	return minutes >= night_length


func is_waiting_battle() -> bool:
	return not _battle.is_empty()


func site_open(site_id: String) -> bool:
	var s: Dictionary = map.site(site_id)
	return not s.is_empty() and int(s.get("unlock_day", 0)) <= day


func in_party(unit_id: String) -> bool:
	return party_ids.has(unit_id)


## 이 길로 갈 수 있나: 양 끝이 열려 있고, 박쥐 지름길은 박쥐로만, 바위로 막힌 길은 볼크가 있어야
func road_open(road: Dictionary, bat: bool) -> bool:
	if bool(road.get("bat", false)) and not bat:
		return false
	if String(road.get("block", "")) == "volk" and not in_party(VOLK):
		return false
	return site_open(road.a) and site_open(road.b)


## 가장 빠른 길 {minutes, path: [자리…]} (다익스트라). 못 가면 minutes = -1. 박쥐면 지름길도 쓰고 시간 절반
func route(from: String, to: String, bat: bool = false) -> Dictionary:
	var best: Dictionary = {from: 0}
	var came: Dictionary = {}
	var open: Array[String] = [from]
	var done: Dictionary = {}
	while not open.is_empty():
		var cur: String = open[0]
		for s in open:
			if int(best[s]) < int(best[cur]):
				cur = s
		open.erase(cur)
		if done.has(cur):
			continue
		done[cur] = true
		if cur == to:
			break
		for road in map.roads:
			if not road_open(road, bat):
				continue
			var next: String = ""
			if road.a == cur:
				next = road.b
			elif road.b == cur:
				next = road.a
			else:
				continue
			var cost: int = int(best[cur]) + int(road.minutes)
			if not best.has(next) or cost < int(best[next]):
				best[next] = cost
				came[next] = cur
				open.append(next)
	if not best.has(to):
		return {"minutes": -1, "path": []}
	var path: Array[String] = [to]
	while path[0] != from:
		path.push_front(came[path[0]])
	var total: int = int(best[to])
	if move_mult != 1.0:
		total = maxi(ceili(total * move_mult), 1)
	if bat:
		total = ceili(total / 2.0)
	return {"minutes": total, "path": path}


## 지금 자리에서 그 자리까지 이동 시간 (다음 이동이 박쥐면 박쥐로). 못 가면 -1
func travel_minutes(to: String) -> int:
	return int(route(site, to, bat_next).minutes)


func can_move(to: String) -> bool:
	return not returned and not is_waiting_battle() and to != site and site_open(to) and travel_minutes(to) >= 0


## 성까지 가장 빠른 시간: 걸어서 / 켜 둔 박쥐 탑에 서 있으면 순간 이동 (field-play.md 3장 「성까지 n시간」)
func home_minutes() -> int:
	if _at_active_tower():
		return rules.tower_minutes
	var walk: int = int(route(site, _castle(), false).minutes)
	return walk


## 지금 바로 성으로 가면 06:00을 넘기나 (화면의 「성까지」가 빨강)
func home_late() -> bool:
	return minutes + home_minutes() > night_length


## 지도 위 핀 (끝낸 핀은 빼고). 안개 핀이면 kind 대신 "?"를 보여 줌
func pin_at(site_id: String) -> Dictionary:
	var pin: Dictionary = pins.get(site_id, {})
	return {} if pin.is_empty() or pin.get("done", false) else pin


func pin_here() -> Dictionary:
	return pin_at(site)


func is_battle_pin(pin: Dictionary) -> bool:
	return BATTLE_KINDS.has(String(pin.get("kind", "")))


## 남은 전투의 적 무리 (지금 차례)
func pin_enemies(pin: Dictionary) -> Array[String]:
	var list: Array[String] = []
	var battles: Array = pin.get("battles", [])
	var index: int = int(pin.get("index", 0))
	if index < battles.size():
		for enemy_id in String(battles[index]).split("|", false):
			list.append(enemy_id)
	return list


## 위험도 해골 0~3 (C-051 10장): 적 전투력 ÷ 파티 전투력. 0.3↓ 0 (쓸어버리기) · 0.6↓ 1 · 1.0↓ 2 · 그 위 3, 보스는 늘 3.
## 숫자는 화면에 안 보임. 쓸어버리기를 못 하는 무리(정예 · 영입 · 튜토리얼 · 전투가 더 남음)는 최소 1
func danger(pin: Dictionary) -> int:
	if not is_battle_pin(pin):
		return 0
	if pin.kind == "boss":
		return 3
	var ratio: float = power_ratio(pin)
	var skulls: int = 3
	for i in rules.danger_ratios.size():
		if ratio <= rules.danger_ratios[i] + 0.0001:
			skulls = i
			break
	if skulls == 0 and not can_sweep(pin):
		skulls = 1
	return skulls


## 이 핀의 지금 차례 무리 전투력 ÷ 파티 전투력
func power_ratio(pin: Dictionary) -> float:
	var battle_rules: BattleRules = load("res://data/battle/rules.tres")
	var enemy: float = 0.0
	for id in pin_enemies(pin):
		var data: UnitData = load("res://data/enemies/%s.tres" % id)
		if data != null:
			enemy += BattleLogic.unit_power(data, true, battle_rules, int(pin.get("level", 1)))
	return enemy / maxf(_party_power(), 1.0)


func _party_power() -> float:
	if party_power > 0.0:
		return party_power
	var total: float = 0.0
	for id in party_ids:
		var data: UnitData = load("res://data/units/%s.tres" % id)
		if data != null:
			total += BattleLogic.unit_power(data.at_level(roundi(party_level)), false, BattleRules.new())
	return total


## 「쓸어버리기」 (field-play.md 5장, C-051 10장): 위험도 0 (적 전투력이 파티의 0.3 이하), 정예 · 보스 · 영입 대상 · 튜토리얼 전투 없음, 남은 전투 1번
func can_sweep(pin: Dictionary) -> bool:
	if not is_battle_pin(pin) or pin.kind == "boss" or recruit_points.has(_pin_site(pin)) or not (pin.get("lessons", []) as Array).is_empty():
		return false
	var battles: Array = pin.get("battles", [])
	if battles.size() - int(pin.get("index", 0)) != 1:
		return false
	if power_ratio(pin) > rules.danger_ratios[0] + 0.0001:
		return false
	return pin_enemies(pin).all(func(id: String) -> bool: return _tier(id) == BattleTypes.Tier.NORMAL and id != "bandit_accountant")


## 핀 툴팁 줄들: 종류 · 위험도 · 보상 · 이동 시간 · (리라) 적 구성
func pin_tooltip(site_id: String) -> String:
	var pin: Dictionary = pin_at(site_id)
	var s: Dictionary = map.site(site_id)
	var lines: PackedStringArray = [String(s.get("name", site_id))]
	if not pin.is_empty():
		if pin.get("fog", false):
			lines.append("? 안개에 가려져 있다 (피 냄새 · 옆 자리에 가면 보임)")
		else:
			lines.append(KIND_NAMES.get(pin.kind, pin.kind) + ("  " + "☠".repeat(danger(pin)) if is_battle_pin(pin) and danger(pin) > 0 else ""))
			if is_battle_pin(pin) and danger(pin) == 0:
				lines.append("약한 무리 — 쓸어버리기 가능")
			lines.append("보상: " + _reward_hint(pin))
			if is_battle_pin(pin) and in_party(LIRA):
				lines.append("적 (리라의 멀리 보기): " + _group_text(pin_enemies(pin)) + (" 외 %d번 더" % (pin.battles.size() - int(pin.index) - 1) if pin.battles.size() - int(pin.index) > 1 else ""))
	elif String(s.get("role", "")) == "tower":
		lines.append("박쥐 탑 — " + ("켜져 있음: 성으로 순간 이동 (+%d분)" % rules.tower_minutes if flags.has("tower:" + site_id) else "도착하면 켜짐"))
	elif String(s.get("role", "")) == "castle":
		lines.append("성 — 도착하면 귀환")
	if site_id != site:
		var m: int = travel_minutes(site_id)
		lines.append("이동 %s%s" % [duration_text(m) if m >= 0 else "길 없음", " (박쥐)" if bat_next and m >= 0 else ""])
	return "\n".join(lines)


static func duration_text(m: int) -> String:
	if m < 60:
		return "%d분" % m
	return "%d시간%s" % [m / 60, " %d분" % (m % 60) if m % 60 != 0 else ""]


# ── 핀 놓기 (field-play.md 4장 · 9장) ─────────────────────

## 밤 시작에 한 번. 튜토리얼 밤(지도 데이터에 그 날이 있으면)은 고정, 아니면 무작위
func place_pins(events: Array[NightEventData] = []) -> void:
	pins.clear()
	if events.is_empty():
		events = load_events()
	if map.tutorial.has(day):
		for entry: Dictionary in map.tutorial[day]:
			var pin: Dictionary = _make_pin(String(entry.kind), String(entry.site), events)
			if entry.has("battles"):
				pin.battles = (entry.battles as Array).duplicate()
				pin.level = int(entry.get("level", pin.level))
			if entry.has("enemy_first"):
				pin.enemy_first = (entry.enemy_first as Array).duplicate()
			if entry.has("lessons"):  # 튜토리얼 전투 번호 1~6 (C-051 9장)
				pin.lessons = (entry.lessons as Array).duplicate()
			if entry.has("event"):
				pin.event = String(entry.event)
			pin.fog = bool(entry.get("fog", false))
			pins[entry.site] = pin
		_mark_recruits()
		return
	var kinds: Array[String] = []
	var battle_count: int = 0
	var boss_entry: Dictionary = boss_override if not boss_override.is_empty() else (map.bosses[0] if not map.bosses.is_empty() else {})
	if boss_night and not boss_entry.is_empty() and site_open(String(boss_entry.site)):
		var boss: Dictionary = boss_entry
		var pin: Dictionary = _make_pin("boss", boss.site, events)
		pin.battles = [String(boss.group)]
		pin.level = int(boss.get("level", pin.level))
		pins[boss.site] = pin
		kinds = ["event", "gather"]
		battle_count = maxi(rules.pins_full_moon - kinds.size(), 0)
	elif moon == "new":
		kinds = ["treasure", "event" if rng.randf() < 0.5 else "gather"]
		battle_count = maxi(rules.pins_new_moon - kinds.size(), 0)
	else:
		kinds = ["event", "gather"]
		if day >= rules.traveler_from_day and rng.randf() < rules.traveler_chance:
			kinds.append("traveler")
		var total: int = rng.randi_range(rules.pins_min, rules.pins_max)
		battle_count = clampi(total - kinds.size(), 2, 3) + extra_battle_pins
	# 전투 핀부터 (놓을 자리가 적음): 종류를 고르면 바로 자리까지. 그다음 이벤트 · 채집 · 나그네 · 보물
	for i in battle_count:
		var kind: String = _pick_battle_kind()
		var at: String = _pick_site(kind) if kind != "" else ""
		if at != "":
			pins[at] = _make_pin(kind, at, events)
	for kind in kinds:
		var at: String = _pick_site(kind)
		if at != "":
			pins[at] = _make_pin(kind, at, events)
	_church_watch()
	_place_fog()
	_mark_recruits()


func load_events() -> Array[NightEventData]:
	var list: Array[NightEventData] = []
	for file_name in DirAccess.get_files_at(EVENT_DIR):
		var path: String = EVENT_DIR + file_name.trim_suffix(".remap")
		if path.ends_with(".tres"):
			list.append(load(path))
	return list


func _make_pin(kind: String, at: String, events: Array[NightEventData]) -> Dictionary:
	var pin: Dictionary = {"kind": kind, "site": at, "fog": false, "battles": [], "level": 1, "enemy_first": [], "index": 0, "event": "", "done": false}
	var z: Dictionary = map.zone(String(map.site(at).get("zone", "")))
	pin.level = int(z.get("enemy_level", 1))
	var table: PackedStringArray = String(z.get("encounters", "")).split(";", false)
	match kind:
		"beast", "church":
			if not table.is_empty():
				pin.battles = [table[rng.randi_range(0, table.size() - 1)]]
		"bandit", "ruin":  # 도적: 1번 + 「더 털기」 1번 · 유적: 연속 2번 + 보물상자
			if not table.is_empty():
				pin.battles = [table[rng.randi_range(0, table.size() - 1)], table[rng.randi_range(0, table.size() - 1)]]
		"traveler":
			pin.event = "traveler"
		"event":
			pin.event = _pick_event(events)
	return pin


## 전투 핀 종류 하나: 그 종류를 놓을 빈 자리가 있고 같은 종류가 최대 수 미만인 것 중에서
## 의심 감시 · 수배 (C-057): 교회 핀이 없으면 하나 놓고, 수배면 순찰대로
func _church_watch() -> void:
	if suspicion_stage < 2:
		return
	if _count_kind("church") == 0:
		var at: String = _pick_site("church")
		if at == "":
			return
		var no_events: Array[NightEventData] = []
		pins[at] = _make_pin("church", at, no_events)
	if suspicion_stage >= 3:
		for pin: Dictionary in pins.values():
			if pin.kind == "church" and not pin.get("patrol", false):
				pin.patrol = true
				pin.level = int(pin.level) + 2
				if pin.battles.size() < 2:
					pin.battles.append(pin.battles[0] if not pin.battles.is_empty() else "priest|silver_monk")
				break


## 가짜 뱀파이어 사냥: 짐승 핀을 이긴 자리에서 [시체를 꾸민다] (+60분). 했으면 true
func fake_hunt() -> bool:
	if fake_hunt_site == "" or fake_hunt_done:
		return false
	_spend(rules.fake_hunt_minutes)
	fake_hunt_done = true
	fake_hunt_site = ""
	notes.append("늑대 시체에 송곳니 자국을 내고 마을 어귀에 걸어 두었다. 「뱀파이어를 잡았다」")
	changed.emit()
	return true


func _pick_battle_kind() -> String:
	var options: Array[String] = []
	for kind in ["beast", "bandit", "ruin", "church"]:
		if _count_kind(kind) < rules.same_kind_max and _pick_site(kind, true) != "":
			options.append(kind)
	if options.is_empty():
		return ""
	return options[rng.randi_range(0, options.size() - 1)]


func _count_kind(kind: String) -> int:
	return pins.values().filter(func(p: Dictionary) -> bool: return p.kind == kind).size()


## 핀을 놓을 자리: 열린 빈 자리 중 그 종류를 받는 곳. 그 자리에 자주 나오는 종류(목록 첫 번째)면 가중치 ↑ (C-049 답)
func _pick_site(kind: String, dry_run: bool = false) -> String:
	if not dry_run and _count_kind(kind) >= rules.same_kind_max:
		return ""
	var candidates: Array[String] = []
	var weights: Array[int] = []
	for s in map.sites:
		if pins.has(s.id) or String(s.get("role", "")) != "" or not site_open(s.id):
			continue
		var kinds: PackedStringArray = map.pin_kinds(s.id)
		if not kinds.has(kind):
			continue
		candidates.append(s.id)
		weights.append(rules.favored_weight if kinds[0] == kind else 1)
	if candidates.is_empty():
		return ""
	if dry_run:
		return candidates[0]
	var total: int = 0
	for w in weights:
		total += w
	var roll: int = rng.randi_range(1, total)
	for i in candidates.size():
		roll -= weights[i]
		if roll <= 0:
			return candidates[i]
	return candidates[-1]


func _pick_event(events: Array[NightEventData]) -> String:
	var used: Array = pins.values().map(func(p: Dictionary) -> String: return p.event)
	var options: Array[NightEventData] = []
	var total: int = 0
	for ev in events:
		if ev.condition == "traveler" or ev.weight <= 0 or used.has(ev.id):
			continue
		if ev.condition == "full_moon" and moon != "full":
			continue
		options.append(ev)
		total += ev.weight
	if options.is_empty():
		return ""
	var roll: int = rng.randi_range(1, total)
	for ev in options:
		roll -= ev.weight
		if roll <= 0:
			return ev.id
	return options[-1].id


## 안개 핀 1~2개: 나그네 · 보물이 먼저 숨고, 모자라면 나머지 (보스 · 영입 핀은 빼고)
func _place_fog() -> void:
	if no_fog:
		return
	var want: int = rng.randi_range(rules.fog_min, rules.fog_max)
	var first: Array[String] = []
	var rest: Array[String] = []
	for at: String in pins:
		var kind: String = pins[at].kind
		if kind == "boss":
			continue
		if kind == "traveler" or kind == "treasure":
			first.append(at)
		else:
			rest.append(at)
	_shuffle(first)
	_shuffle(rest)
	for at in first + rest:
		if want <= 0:
			break
		pins[at].fog = true
		want -= 1


func _mark_recruits() -> void:
	for at: String in recruit_points:
		if pins.has(at):
			pins[at].fog = false  # 영입 핀은 숨기지 않음


func _shuffle(list: Array) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Variant = list[i]
		list[i] = list[j]
		list[j] = tmp


# ── 이동 ──────────────────────────────────────────────

## 그 자리로 길 따라 이동. 시계가 이동 시간만큼 흐름. 도착한 자리와 이웃의 안개가 걷힘. 한 일을 문장으로
func move_to(to: String) -> String:
	if not can_move(to):
		return ""
	var bat: bool = bat_next
	var m: int = travel_minutes(to)
	if bat:
		bat_next = false
		bat_left -= 1
		lord_hp_cost_pct += rules.dark_walk_hp_pct
	site = to
	_spend(m)
	var text: String = "%s → %s (%s)" % ["박쥐로 날아" if bat else "이동", String(map.site(to).name), duration_text(m)]
	_reveal_near(to)
	var role: String = String(map.site(to).get("role", ""))
	if role == "castle":
		returned = true
		text = "성으로 돌아왔다." + (" (새벽 손실 %d%%)" % roundi(rules.dawn_loss_ratio * 100) if is_dawn() else "")
	elif role == "tower" and not flags.has("tower:" + to):
		flags["tower:" + to] = true
		text += " — 박쥐 탑이 깨어났다. 이제 여기서 성으로 순간 이동할 수 있다."
	message.emit(text)
	changed.emit()
	return text


## [귀환]: 켜 둔 박쥐 탑이면 순간 이동, 아니면 성까지 가장 빠른 길로
func go_home() -> String:
	if returned or is_waiting_battle():
		return ""
	if _at_active_tower():
		_spend(rules.tower_minutes)
		site = _castle()
		returned = true
		var text: String = "박쥐 떼가 되어 성으로 날아왔다. (+%d분)" % rules.tower_minutes
		message.emit(text)
		changed.emit()
		return text
	bat_next = false
	return move_to(_castle())


func _at_active_tower() -> bool:
	return String(map.site(site).get("role", "")) == "tower" and flags.has("tower:" + site)


func _castle() -> String:
	return map.site_by_role("castle").get("id", "castle")


## 도착한 자리와 길로 이어진 이웃 자리의 안개 핀이 드러남
func _reveal_near(at: String) -> void:
	_unfog(at)
	for road in map.roads:
		if bool(road.get("bat", false)):
			continue
		var other: String = road.b if road.a == at else (road.a if road.b == at else "")
		if other != "":
			_unfog(other)


func _unfog(at: String) -> void:
	if pins.has(at) and pins[at].fog:
		pins[at].fog = false
		revealed += 1


# ── 핀에서 할 일 ───────────────────────────────────────

## 도착한 핀에서 고를 수 있는 것: [{id, label, enabled, reason}]. 핀이 없으면 []
func pin_options() -> Array[Dictionary]:
	var options: Array[Dictionary] = []
	var pin: Dictionary = pin_here()
	if pin.is_empty() or returned or is_waiting_battle():
		return options
	if is_battle_pin(pin):
		var index: int = int(pin.index)
		var left: int = pin.battles.size() - index
		if index == 0:
			options.append(_option("fight", "싸운다" + (" (전투 %d번)" % pin.battles.size() if pin.battles.size() > 1 and pin.kind == "ruin" else "")))
			if can_sweep(pin):
				options.append(_option("sweep", "쓸어버리기 (+%d분, 경험치 절반)" % rules.sweep_minutes))
		elif left > 0:
			match String(pin.kind):
				"bandit":
					options.append(_option("fight", "더 털기 (전투 1번 더 + 금고)"))
				_:
					options.append(_option("fight", "더 들어간다 (전투 %d/%d)" % [index + 1, pin.battles.size()]))
		options.append(_option("leave", "떠나기" if index > 0 else "그냥 지나간다"))
		return options
	match String(pin.kind):
		"traveler", "event":
			var ev: NightEventData = _event(pin.event)
			if ev == null:
				options.append(_option("leave", "지나간다"))
				return options
			for i in ev.choices.size():
				var c: Dictionary = ev.choices[i]
				var label: String = String(c.text) + (" (+%d분)" % int(c.minutes) if int(c.minutes) > 0 else "")
				var reason: String = ""
				var blood_cost: int = -staged((c.effects as Dictionary).get("blood", 0))
				if blood_cost > 0 and int(loot.get("blood", 0)) < blood_cost:
					reason = "오늘 밤 모은 피가 %d 모자람" % (blood_cost - int(loot.get("blood", 0)))
				options.append({"id": "choice:%d" % i, "label": label, "enabled": reason == "", "reason": reason})
		"gather":
			for entry in rules.gather_options.split("|", false):
				var item: String = entry.get_slice(":", 0)
				options.append(_option("gather:" + item, "%s × %d (+%d분)" % [_item_name(item), int(entry.get_slice(":", 1)), rules.gather_minutes]))
			options.append(_option("leave", "그냥 지나간다"))
		"treasure":
			options.append(_option("open", "상자를 연다" + (" (마르타: 금고까지)" if in_party(MARTHA) else "")))
	return options


func _option(id: String, label: String) -> Dictionary:
	return {"id": id, "label": label, "enabled": true, "reason": ""}


## 핀 설명 (도착했을 때 창 제목)
func pin_title() -> String:
	var pin: Dictionary = pin_here()
	if pin.is_empty():
		return ""
	if pin.kind == "traveler" or pin.kind == "event":
		var ev: NightEventData = _event(pin.event)
		return "%s\n%s" % [ev.display_name, ev.text] if ev != null else "아무도 없다."
	if is_battle_pin(pin):
		var head: String = "%s  %s" % [KIND_NAMES[pin.kind], "☠".repeat(danger(pin))]
		if in_party(LIRA):
			head += "\n적: " + _group_text(pin_enemies(pin))
		if int(pin.index) > 0 and pin.kind == "bandit":
			head += "\n야영지 안쪽에 금고가 보인다. 도적이 더 남아 있다."
		return head
	return KIND_NAMES.get(pin.kind, pin.kind)


## pin_options()의 id를 실행. 결과 문장
func act(option: String) -> String:
	var pin: Dictionary = pin_here()
	if pin.is_empty() or returned or is_waiting_battle():
		return ""
	var text: String = ""
	if option == "fight":
		_request_pin_battle(pin)
		return "전투!"
	elif option == "sweep":
		text = _sweep(pin)
	elif option == "leave":
		if is_battle_pin(pin) and int(pin.index) == 0:  # 싸우지 않고 지나침: 핀은 그대로 남음
			text = "조용히 지나쳤다. (핀은 남아 있다)"
		else:
			text = "자리를 떴다."
			_finish_pin(pin)
	elif option.begins_with("choice:"):
		text = _choose(pin, int(option.get_slice(":", 1)))
	elif option.begins_with("gather:"):
		var item: String = option.get_slice(":", 1)
		for entry in rules.gather_options.split("|", false):
			if entry.get_slice(":", 0) == item:
				_add_loot(item, int(entry.get_slice(":", 1)))
				text = "채집: %s +%d" % [_item_name(item), int(entry.get_slice(":", 1))]
		_spend(rules.gather_minutes)
		_finish_pin(pin)
	elif option == "open":
		text = _open_treasure(rules.new_moon_treasure_scale if moon == "new" else 1.0)
		_finish_pin(pin)
	message.emit(text)
	changed.emit()
	return text


## 핀 하나를 끝냄 (중단 저장 시점, field-play.md 8장)
func _finish_pin(pin: Dictionary) -> void:
	pin.done = true


func _open_treasure(scale: float) -> String:
	var gold: int = roundi(rng.randi_range(rules.treasure_gold_min, rules.treasure_gold_max) * scale)
	if not in_party(MARTHA):
		gold = gold / 2
	_add_loot("gold", gold)
	var text: String = "상자: 금화 +%d" % gold
	if in_party(MARTHA):
		_add_loot(rules.treasure_item, 1)
		text += ", %s +1 (마르타가 금고까지 땄다)" % _item_name(rules.treasure_item)
	else:
		text += " (금고는 잠겨 있다. 마르타가 있었다면…)"
	return text


func _sweep(pin: Dictionary) -> String:
	for enemy_id in pin_enemies(pin):
		var data: UnitData = load("res://data/enemies/%s.tres" % enemy_id)
		_add_loot("blood", BattleLogic.stage_blood(data, stage, load("res://data/battle/rules.tres")))
		_add_loot("gold", data.reward_gold)
		_add_loot("exp", floori(data.reward_exp * 0.5))
	if witch != null:
		witch.note_victory(pin_enemies(pin))
	_spend(rules.sweep_minutes)
	var who: String = _group_text(pin_enemies(pin))
	_finish_pin(pin)
	return "%s, 칼을 뽑기도 전에 흩어졌다. (쓸어버리기 · 경험치 절반)" % who


## 글 이벤트 선택지 i (field-play.md 6장). 전투가 붙은 선택이면 전투를 부름
func _choose(pin: Dictionary, i: int) -> String:
	var ev: NightEventData = _event(pin.event)
	if ev == null or i < 0 or i >= ev.choices.size():
		return ""
	var c: Dictionary = ev.choices[i]
	var fx: Dictionary = c.effects
	_spend(int(c.minutes))
	var zone: Dictionary = map.zone(String(map.site(site).get("zone", "")))
	# 매복: 이 확률로 그 자리 구역의 무리가 덮침 (다른 효과 대신)
	if fx.has("ambush") and rng.randi_range(1, 100) <= staged(fx.ambush):
		var table: PackedStringArray = String(zone.get("encounters", "wolf")).split(";", false)
		pin.battles = [table[rng.randi_range(0, table.size() - 1)]]
		pin.level = int(zone.get("enemy_level", 1))
		pin.enemy_first = [true]
		pin.event_battle = true
		message.emit("매복이다!")
		_request_pin_battle(pin)
		return "매복이다!"
	var parts: PackedStringArray = []
	if fx.has("blood"):
		_add_loot("blood", staged(fx.blood))
		parts.append("피 %+d" % staged(fx.blood))
	if fx.has("gold"):
		_add_loot("gold", staged(fx.gold))
		parts.append("금화 %+d" % staged(fx.gold))
	if fx.has("suspicion"):
		suspicion += staged(fx.suspicion)
		parts.append("내일 의심 +%d" % staged(fx.suspicion))
	if fx.has("lord_hp_pct"):
		lord_hp_cost_pct += -staged(fx.lord_hp_pct)
		parts.append("영주 HP %d%%" % staged(fx.lord_hp_pct))
	if fx.has("residents"):
		var n: int = rng.randi_range(int(fx.residents[0]), int(fx.residents[1]))
		_add_loot("residents", n)
		parts.append("내일 영지민 +%d" % n)
	if fx.has("captive"):
		captives.append(String(fx.captive))
		parts.append("포로 1 (지하 감옥으로)")
	if fx.has("loyalty"):
		loyalty_change += staged(fx.loyalty)
		parts.append("동료 충성 %+d" % staged(fx.loyalty))
	if fx.has("report"):
		notes.append("세바스: " + String(fx.report))
	var text: String = String(c.text) + (" — " + ", ".join(parts) if not parts.is_empty() else "")
	if fx.has("battle"):
		pin.battles = [String(fx.battle)]
		pin.level = int(zone.get("enemy_level", 1))
		pin.event_battle = true
		message.emit(text)
		_request_pin_battle(pin)
		return text
	_finish_pin(pin)
	return text


func _event(event_id: String) -> NightEventData:
	var path: String = EVENT_DIR + event_id + ".tres"
	return load(path) if event_id != "" and ResourceLoader.exists(path) else null


# ── 영주 지도 능력 (field-play.md 7장) ─────────────────────

## 박쥐 변신: 다음 이동 한 번을 박쥐로 (지름길 · 시간 절반, 날아갈 때 최대 HP 3%). 다시 누르면 취소
func use_bat() -> String:
	if returned or is_waiting_battle():
		return ""
	if bat_next:
		bat_next = false
		return _say("박쥐 변신 취소")
	if bat_left <= 0:
		return _say("박쥐 변신: 오늘 밤엔 더 못 쓴다")
	bat_next = true
	return _say("박쥐 변신: 다음 이동은 날아서 (지름길 · 시간 절반, 최대 HP %d%%)" % rules.dark_walk_hp_pct)


## 어둠 걸음: 다음 전투 기습 (적 첫 턴 행동 없음). 최대 HP 3%
func use_dark() -> String:
	if returned or is_waiting_battle():
		return ""
	if dark_ready:
		return _say("어둠 걸음: 이미 그림자 속에 있다 (다음 전투 기습)")
	if dark_left <= 0:
		return _say("어둠 걸음: 오늘 밤엔 더 못 쓴다")
	dark_left -= 1
	dark_ready = true
	lord_hp_cost_pct += rules.dark_walk_hp_pct
	return _say("어둠 걸음: 다음 전투는 기습 (적 첫 턴 행동 없음, 최대 HP %d%%)" % rules.dark_walk_hp_pct)


## 피 냄새: 안개 핀을 모두 드러내고 나그네 표시. +10분, 밤에 1번
func use_scent() -> String:
	if returned or is_waiting_battle():
		return ""
	if scent_left <= 0:
		return _say("피 냄새: 오늘 밤엔 더 못 쓴다")
	scent_left -= 1
	scent_used = true
	var cost: int = 0 if scent_free else rules.scent_map_minutes
	_spend(cost)
	var found: int = 0
	for at: String in pins:
		if pins[at].fog and not pins[at].done:
			pins[at].fog = false
			pins[at].scented = true
			revealed += 1
			found += 1
	return _say("피 냄새… 숨어 있던 것 %d곳이 드러났다. (+%d분)" % [found, cost])


func _say(text: String) -> String:
	message.emit(text)
	changed.emit()
	return text


# ── 전투 ──────────────────────────────────────────────

func _request_pin_battle(pin: Dictionary) -> void:
	var enemies: Array[String] = pin_enemies(pin)
	if enemies.is_empty():
		return
	var index: int = int(pin.index)
	var initiative: FieldLogic.Initiative = FieldLogic.Initiative.PLAYER_FIRST
	var first: Array = pin.get("enemy_first", [])
	if pin.kind != "boss" and (enemies.any(func(id: String) -> bool: return _tier(id) == BattleTypes.Tier.ELITE) or (index < first.size() and bool(first[index]))):
		initiative = FieldLogic.Initiative.ENEMY_FIRST
	if dark_ready:  # 어둠 걸음: 기습
		dark_ready = false
		initiative = FieldLogic.Initiative.AMBUSH
	var lessons: Array = pin.get("lessons", [])
	_battle = {"enemies": enemies, "enemy_level": int(pin.level), "initiative": initiative, "site": site,
		"lesson": int(lessons[index]) if index < lessons.size() else 0}
	message.emit({FieldLogic.Initiative.AMBUSH: "그림자 속에서 덮쳤다!", FieldLogic.Initiative.PLAYER_FIRST: "먼저 공격했다!",
		FieldLogic.Initiative.ENEMY_FIRST: "적이 덮쳐 왔다!"}[initiative])
	changed.emit()
	battle_requested.emit(_battle)


## 전투가 끝난 뒤: 이기면 다음 전투로 (남았으면) 또는 핀 끝 (field-play.md 5장). 도망은 없음 (C-051).
## extra_minutes: 장기전 「동이 터온다」로 더 쓴 밤 시간 (BattleLogic.extra_minutes)
func resolve_battle(result: BattleLogic.Result, extra_minutes: int = 0) -> void:
	var at: String = String(_battle.get("site", site))
	_battle = {}
	var pin: Dictionary = pins.get(at, {})
	match result:
		BattleLogic.Result.VICTORY:
			_spend(rules.minutes_battle + extra_minutes)
			wins += 1
			if pin.is_empty():
				changed.emit()
				return
			pin.index = int(pin.index) + 1
			if pin.kind == "church" and not pin.get("event_battle", false):
				suspicion += rules.church_suspicion
				message.emit("교회 사람들을 쳤다. 내일 소문이 돌 것이다. (의심 +%d)" % rules.church_suspicion)
			if recruit_points.has(at) and int(pin.index) == 1:
				var unit_id: String = recruit_points[at]
				recruit_points.erase(at)
				if not party_ids.has(unit_id):
					party_ids.append(unit_id)
				recruited.emit(unit_id)
				message.emit("%s 합류했다!" % BattleTypes.josa(_unit_name(unit_id), "이", "가"))
			if int(pin.index) >= pin.battles.size() or pin.get("event_battle", false):
				if pin.kind == "beast" and fake_hunt_allowed and not fake_hunt_done:  # C-057
					fake_hunt_site = at
					message.emit("늑대 시체를 꾸밀 수 있다. (가짜 뱀파이어 사냥: +1시간 → 내일 의심 −)")
				match String(pin.kind):
					"bandit":
						if pin.battles.size() > 1:
							_add_loot("gold", rules.bandit_vault_gold)
							message.emit("도적의 금고: 금화 +%d" % rules.bandit_vault_gold)
					"ruin":
						message.emit(_open_treasure(1.0))
				_finish_pin(pin)
	changed.emit()


## 전투 전리품을 이 밤의 전리품에 (이겼을 때). reward_items는 "가죽 1" 같은 이름 문자열
func add_battle_loot(logic: BattleLogic) -> void:
	if logic.get_result() != BattleLogic.Result.VICTORY:
		return
	if witch != null:
		witch.note_victory(logic.get_defeated_enemies().map(func(u: BattleUnit) -> String: return u.data.id))
	var blood_gain: int = logic.get_blood_to_storage()
	if scent_blood_pct > 0.0 and bool(pin_here().get("scented", false)):  # 칙령 「피 냄새 맡는 개」
		blood_gain = roundi(blood_gain * (1.0 + scent_blood_pct / 100.0))
	_add_loot("blood", blood_gain)
	_add_loot("gold", logic.get_reward_gold())
	for entry in logic.get_reward_items():
		var parts: PackedStringArray = entry.rsplit(" ", true, 1)
		var item_id: String = FieldLogic._item_id_by_name(parts[0])
		if item_id != "":
			_add_loot(item_id, int(parts[1]) if parts.size() == 2 else 1)


# ── 시계 ──────────────────────────────────────────────

func _spend(amount: int) -> void:
	if amount <= 0:
		return
	var before: int = minutes
	minutes += amount
	var warn: int = night_length - (rules.night_length - rules.warn_minutes)
	var strong: int = night_length - (rules.night_length - rules.strong_warn_minutes)
	if before < warn and minutes >= warn:
		message.emit("새벽이 다가옵니다… (04:00)")
	if before < strong and minutes >= strong:
		message.emit("곧 해가 뜬다! (05:30)")
	var ticks: int = _sun_ticks_at(minutes) - _sun_ticks_at(before)
	if ticks > 0:
		sun_hits += ticks
		message.emit("햇빛이 살을 태운다! (영주 최대 HP %d%% × %d)" % [rules.sun_damage_pct, ticks])


func _sun_ticks_at(at: int) -> int:
	if at < night_length + sun_grace:
		return 0
	return (at - night_length - sun_grace) / rules.sun_damage_every + 1


## 04:00이 지났나 (화면 가장자리 붉게)
func is_warning() -> bool:
	return minutes >= night_length - (rules.night_length - rules.warn_minutes)


# ── 작은 도우미 ─────────────────────────────────────────

func _add_loot(item: String, amount: int) -> void:
	if amount != 0:
		loot[item] = int(loot.get(item, 0)) + amount


func _tier(enemy_id: String) -> BattleTypes.Tier:
	var path: String = "res://data/enemies/%s.tres" % enemy_id
	return (load(path) as UnitData).tier if ResourceLoader.exists(path) else BattleTypes.Tier.NORMAL


func _pin_site(pin: Dictionary) -> String:
	return String(pin.get("site", ""))


func _group_text(ids: Array[String]) -> String:
	var counts: Dictionary = {}
	for id in ids:
		counts[id] = int(counts.get(id, 0)) + 1
	var parts: PackedStringArray = []
	for id: String in counts:
		var path: String = "res://data/enemies/%s.tres" % id
		var n: String = (load(path) as UnitData).display_name if ResourceLoader.exists(path) else id
		parts.append(n + (" %d" % counts[id] if counts[id] > 1 else ""))
	return ", ".join(parts)


func _reward_hint(pin: Dictionary) -> String:
	match String(pin.kind):
		"beast":
			return "피 조금 · 고기 · 가죽"
		"bandit":
			return "피 많이 · 금화 · 포로 (제압)" + (" · 금고" if pin.battles.size() > 1 else "")
		"ruin":
			return "피 · 보물상자 · 무기 재료"
		"church":
			return "피 · 은 조각 (싸우면 내일 의심 +%d)" % rules.church_suspicion
		"boss":
			return "피 아주 많이 · 승급 재료"
		"traveler":
			return "피 아주 많이 (의심)"
		"event":
			return "경우마다"
		"gather":
			return "나무 · 약초 · 철 중 하나를 많이"
		"treasure":
			return "금화 · 재료" + (" (마르타: 금고까지)" if in_party(MARTHA) else " (마르타가 없으면 절반)")
	return ""


func _item_name(item: String) -> String:
	match item:
		"wood", "stone", "iron":
			return TerritoryLogic.RESOURCE_NAMES[item]
		"gold":
			return "금화"
		"blood":
			return "피"
		"residents":
			return "영지민"
	var path: String = "res://data/items/%s.tres" % item
	return (load(path) as ItemData).display_name if ResourceLoader.exists(path) else item


func _unit_name(unit_id: String) -> String:
	var path: String = "res://data/units/%s.tres" % unit_id
	return (load(path) as UnitData).display_name if ResourceLoader.exists(path) else unit_id


# ── 중단 저장 (field-play.md 8장: 핀 하나를 끝낼 때마다) ──────────

func to_dict() -> Dictionary:
	return {"map": map.resource_path, "day": day, "moon": moon, "boss_night": boss_night, "boss_override": boss_override.duplicate(), "start_clock": start_clock,
		"minutes": minutes, "site": site, "pins": pins.duplicate(true), "loot": loot.duplicate(), "flags": flags.duplicate(),
		"recruit_points": recruit_points.duplicate(), "bat_left": bat_left, "dark_left": dark_left, "scent_left": scent_left,
		"bat_next": bat_next, "dark_ready": dark_ready, "scent_used": scent_used, "sun_hits": sun_hits,
		"suspicion": suspicion, "notes": notes.duplicate(), "captives": captives.duplicate(), "loyalty_change": loyalty_change, "stage": stage, "wins": wins,
		"move_mult": move_mult, "night_length": night_length, "scent_free": scent_free, "scent_blood_pct": scent_blood_pct, "sun_grace": sun_grace, "no_fog": no_fog, "revealed": revealed, "party_level": party_level, "party_power": party_power,
		"suspicion_stage": suspicion_stage, "fake_hunt_allowed": fake_hunt_allowed, "fake_hunt_site": fake_hunt_site, "fake_hunt_done": fake_hunt_done}


static func from_dict(d: Dictionary, p_rules: FieldRules) -> NightMapLogic:
	var night := NightMapLogic.new(load(String(d.map)), p_rules, int(d.day), String(d.moon), int(d.start_clock))
	night.boss_night = bool(d.get("boss_night", false))
	night.boss_override = d.get("boss_override", {})
	night.suspicion_stage = int(d.get("suspicion_stage", 0))
	night.fake_hunt_allowed = bool(d.get("fake_hunt_allowed", false))
	night.fake_hunt_site = String(d.get("fake_hunt_site", ""))
	night.fake_hunt_done = bool(d.get("fake_hunt_done", false))
	night.minutes = int(d.minutes)
	night.site = String(d.site)
	for at: String in d.pins:  # JSON은 숫자를 실수로 돌려줌 → 정수로
		var pin: Dictionary = d.pins[at]
		pin.index = int(pin.get("index", 0))
		pin.level = int(pin.get("level", 1))
		night.pins[at] = pin
	for key: String in d.loot:
		night.loot[key] = int(d.loot[key])
	night.flags = d.get("flags", {})
	night.recruit_points = d.get("recruit_points", {})
	night.bat_left = int(d.bat_left)
	night.dark_left = int(d.dark_left)
	night.scent_left = int(d.scent_left)
	night.bat_next = bool(d.get("bat_next", false))
	night.dark_ready = bool(d.get("dark_ready", false))
	night.scent_used = bool(d.get("scent_used", false))
	night.sun_hits = int(d.get("sun_hits", 0))
	night.wins = int(d.get("wins", 0))
	night.move_mult = float(d.get("move_mult", 1.0))
	night.party_level = float(d.get("party_level", 1.0))
	night.party_power = float(d.get("party_power", 0.0))
	night.night_length = int(d.get("night_length", night.night_length))
	night.scent_free = bool(d.get("scent_free", false))
	night.scent_blood_pct = float(d.get("scent_blood_pct", 0.0))
	night.sun_grace = int(d.get("sun_grace", 0))
	night.no_fog = bool(d.get("no_fog", false))
	night.revealed = int(d.get("revealed", 0))
	night.suspicion = int(d.get("suspicion", 0))
	night.notes.assign(d.get("notes", []))
	night.captives.assign(d.get("captives", []))
	night.loyalty_change = int(d.get("loyalty_change", 0))
	night.stage = int(d.get("stage", 1))
	return night


## 글 이벤트 효과 값: 정수 그대로, 단계별 배열이면 지금 영지 단계 값 (C-050)
func staged(value: Variant) -> int:
	if value is Array:
		var list: Array = value
		return int(list[clampi(stage - 1, 0, list.size() - 1)]) if not list.is_empty() else 0
	return int(value)
