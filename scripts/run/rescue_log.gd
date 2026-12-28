class_name RescueLog
extends RefCounted
## 동료를 얻는 일 (C-099 · C-123 · C-259): 밤에 구함 · 영입 쪽지 · 서약으로 돌려받은 힘 · 이야기 날짜가 밀림. RunState가 하나 들고 있음 (run.rescue_log).
## 구출하는 다섯 사람. 앞의 둘은 서장 (1 · 2일 밤)이라 고정 핀으로 나옴 (C-320) (나오는 순서) . 구출 전투를 이겨야만 합류하고, 구할 때까지 핀이 남음 (C-292)
const RESCUES: Array[String] = ["h_brann", "h_bram", "h_kas", "h_sera", "h_elin"]
const RESCUE_DIR: String = "res://data/rescues/"
const RECRUIT_SUP_CAP: int = 4
## 오늘 밤의 메인 전투를 아직 못 이겼나: 가장 늦게 열린 것 하나만 봄. 6 · 7 · 8 · 11 · 12일은 밀 것이 없음
const STORY_FIGHTS: Dictionary = {1: "h_brann", 2: "slain:w_t5", 3: "h_kas", 4: "h_sera", 5: "slain:e_t5", 9: "h_elin", 10: "prep10:powder"}
## 밀린 날짜를 영지 규칙에 (영지 코드는 rules의 날짜를 그대로 읽음). 원본 규칙은 안 건드림
const STORY_DAY_KEYS: Array[String] = ["audit_day", "audit_trap_day", "audit_envoy_day", "audit_refugee_day", "reason_cough_day", "hunters_from_day"]
## ★4 기한 구출 (C-099): 구함 · 놓침 · 복선 보고함 · 기한 첫날 알림 (구출 id) · 자리별 이긴 밤 · 가 본 밤
var rescue_done: Array[String] = []
## 길드 첫 완공 때 세바스가 길드 규칙 첫 줄 (밤의 서약, C-166)을 말했나
var oath_told: bool = false
## 서약을 맺은 이름 있는 동료 id · 아직 안 보여 준 서약 장면 (밤 지도가 하나씩 꺼냄)
var oath_done: Array[String] = []
var oath_scenes: Array[String] = []
static var _oath_ids: Array[String] = []
## named → 처음 나온 밤
var rescue_days: Dictionary = {}
## 다음 새벽에 건넬 전용 재료의 주인 · 재료를 받은 마지막 밤 · 칸을 고를 차례인 스킬 ("" = 없음)
var rescue_cores: Array[String] = []
var rescue_core_day: int = 0
var oath_swap: String = ""
## 전투로 구해, 다음 새벽에 한마디 나눌 사람
var rescue_talks: Array[String] = []
## 이 밤에 구한 사람 (C-269): 파티 칸과 상관없이 새벽까지 함께 싸움. 다음 밤부터는 파티 칸대로
var rescued_tonight: Array[String] = []
## 메인 전투에서 진 밤 다음 새벽의 날들 (C-325, 새 이야기만): 그 새벽부터의 이야기 날짜가 하루씩 밀림
var story_delays: Array[int] = []
static var _rescue_cache: Array[RescueData] = []

## 구출 id → rescue_info (밤 지도를 다시 그릴 때마다 전투 파일을 읽지 않게)
static var _rescue_infos: Dictionary = {}
var _run: WeakRef


func _init(run: RunState) -> void:
	_run = weakref(run)


func _r() -> RunState:
	return _run.get_ref() as RunState


static func oath_banner(who: String) -> String:
	return "🩸 %s: 밤의 서약" % who


## 밤의 서약 (C-228): 이름 있는 1막 동료가 합류하면 그 사람과 맺은 서약으로 잃었던 스킬 하나를 돌려받음. 부르는 곳은 add_hunter 하나.
## 장착 칸이 비었으면 바로 끼우고, 찼으면 알림만. 이미 알면 아무것도 안 함. 돌려받은 스킬 id ("" = 없음)
func grant_oath(named: String) -> String:
	var run: RunState = _r()
	if named == "":
		return ""
	var data: RescueData = rescue_data(named)
	if data == null or data.oath_skill == "" or oath_done.has(named):
		return ""
	oath_done.append(named)
	if run.training.lord_known().any(func(s: SkillData) -> bool: return s.id == data.oath_skill):
		return ""
	var list: Array = run.training.cards.get("lord", [])
	list.append(data.oath_skill)
	run.training.cards["lord"] = list
	run.training._auto_equip("lord", data.oath_skill)
	if not run.training.lord_equipped().has(data.oath_skill):
		var skill_name: String = RunState.load_card(data.oath_skill).display_name
		run.party_notes.append("「%s」%s 돌아왔습니다. 장착 칸이 찼으니 출발 준비에서 낄 수 있어요" % [skill_name, BattleTypes.josa(skill_name, "이", "가").trim_prefix(skill_name)])
	oath_scenes.append(named)
	return data.oath_skill


## 브람의 서약이 속삭임이던 저장 (C-267 전): 한 획으로 바꿈. 속삭임은 다음 동료 브란이 돌려주니, 둘 다 만난 뒤면 그대로
func _swap_bram_oath() -> void:
	var run: RunState = _r()
	var known: Array = run.training.cards.get("lord", [])
	if not oath_done.has("h_bram") or oath_done.has("h_brann") or known.has("dh_stroke") or not known.has("dh_whisper"):
		return
	known[known.find("dh_whisper")] = "dh_stroke"
	if run.training.lord_loadout.has("dh_whisper"):
		run.training.lord_loadout[run.training.lord_loadout.find("dh_whisper")] = "dh_stroke"


## 서약 순서를 바꾸기 전 저장 (C-320 전): 이미 서약한 사람이 이제 돌려주는 스킬이 없으면 그것도 줌 (전에 받은 스킬은 그대로)
func _fill_oath_skills() -> void:
	var run: RunState = _r()
	for named: String in oath_done:
		var data: RescueData = rescue_data(named)
		if data == null or data.oath_skill == "" or run.training.lord_known().any(func(s: SkillData) -> bool: return s.id == data.oath_skill):
			continue
		(run.training.cards.get_or_add("lord", []) as Array).append(data.oath_skill)
		run.training._auto_equip("lord", data.oath_skill)


## 서약으로만 돌려받는 스킬 id들 (레벨업 고르기에서 늘 빠짐, C-228)
static func oath_skill_ids() -> Array[String]:
	if _oath_ids.is_empty():
		for file_name in DirAccess.get_files_at("res://data/rescues"):
			var data: RescueData = load("res://data/rescues/" + file_name.trim_suffix(".remap")) as RescueData
			if data != null and data.oath_skill != "":
				_oath_ids.append(data.oath_skill)
	return _oath_ids


## 밤 지도에 넘기는 구출 자리 (C-259)
func _rescue_pin_info(list: Array[RescueData]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for data: RescueData in list:
		out.append(rescue_info(data))
	return out


static func rescue_info(data: RescueData) -> Dictionary:
	if not _rescue_infos.has(data.id):
		_rescue_infos[data.id] = _read_rescue_info(data)
	return (_rescue_infos[data.id] as Dictionary).duplicate(true)


static func _read_rescue_info(data: RescueData) -> Dictionary:
	var battle: EncounterData = load(RunState.rescue_battle_path(data.id))
	return {"named": data.id, "name": data.display_name, "site": data.night_site, "title": data.night_title, "hint": data.night_hint, "level": battle.enemy_level, "mult": [battle.enemy_hp_mult, battle.enemy_atk_mult],
		"enemies": "|".join(PackedStringArray(battle.enemies.map(func(u: UnitData) -> String: return u.id)))}


## 구출 데이터 전부 (기한 시작 순)
static func rescues() -> Array[RescueData]:
	if _rescue_cache.is_empty() and DirAccess.dir_exists_absolute(RESCUE_DIR):
		for file_name in DirAccess.get_files_at(RESCUE_DIR):
			var path: String = RESCUE_DIR + file_name.trim_suffix(".remap")
			if path.ends_with(".tres"):
				_rescue_cache.append(load(path))
		_rescue_cache.sort_custom(func(a: RescueData, b: RescueData) -> bool: return a.id < b.id)
	return _rescue_cache


static func rescue_data(id: String) -> RescueData:
	for r in rescues():
		if r.id == id:
			return r
	return null


## 이 판에서 쓸 수 있는 구출인가 (모험가는 그 직업의 틀 유닛이 있어야, 수인 · 힐러는 아직 없음)
func rescue_usable(r: RescueData) -> bool:
	var run: RunState = _r()
	if r.site == "":  # 명인 계약서 ★5는 핀이 아님 (어둠의 상인)
		return false
	if r.kind == "sup":  # 감독은 전투 데이터가 없어도 됨 (루 · 오스릭)
		return true
	return Units.exists(String(run._territory_rules().hunter_jobs.get(r.job, "")))


## 조건 한 줄 → 모자란 것 (맞으면 "")
func _need_gap(part: String, day: int) -> String:
	var run: RunState = _r()
	var key: String = part.get_slice(":", 0)
	var arg: String = part.get_slice(":", 1) if part.get_slice_count(":") > 1 else ""
	var n: int = int(part.get_slice(":", 2)) if part.get_slice_count(":") > 2 else int(arg)
	var t: TerritoryLogic = run.territory
	match key:
		"day":
			return "" if day >= n else "%d일부터" % n
		"built":
			return "" if t != null and t.count_built(arg) > 0 else "%s 필요" % TerritoryLogic.building_data(arg).display_name
		"level":
			var best: int = 0
			if t != null:
				for b in t.buildings:
					if b.id == arg and int(b.days_left) == 0:
						best = maxi(best, int(b.get("level", 1)))
			return "" if best >= n else "%s %d레벨 필요" % [TerritoryLogic.building_data(arg).display_name, n]
		"gold":
			var gold_now: int = t.gold if t != null else run.gold
			return "" if gold_now >= n else "금화 %d 보유 (지금 %d)" % [n, gold_now]
		"mood":
			var mood: int = t.book.average_mood() if t != null else 0
			return "" if mood >= n else "영지민 평균 기분 %d 이상 (지금 %d)" % [n, mood]
		"checkups":
			var done: int = t.checkups_total if t != null else 0
			return "" if done >= n else "치료소 사혈 누적 %d명 (지금 %d)" % [n, done]
		"wins":
			var w: int = int(run.site_wins.get(arg, 0))
			return "" if w >= n else "%s에서 %d번 이기기 (지금 %d)" % [_site_name(arg), n, w]
		"visits":
			var v: int = int(run.site_visits.get(arg, 0))
			return "" if v >= n else "%s에 %d번 가 보기 (지금 %d)" % [_site_name(arg), n, v]
		"flag":  # 런 깃발 (예: 열린 포탈 거점 "base_open:n_t14")
			var flag: String = part.substr(5)
			return "" if run.field_flags.has(flag) else ("%s 포탈 열기" % _site_name(flag.get_slice(":", 1)) if flag.begins_with("base_open:") else flag)
		"bed":
			return "" if run.hunter_cap() > 0 else "길드"
	return part


## 조건 전부 → 모자란 것 (" · "로 이음, 맞으면 "")
func rescue_gap(text: String, day: int) -> String:
	var gaps: PackedStringArray = []
	for part in text.split(";", false):
		var gap: String = _need_gap(part, day)
		if gap != "":
			gaps.append(gap)
	return " · ".join(gaps)


func _site_name(site_id: String) -> String:
	var run: RunState = _r()
	var path: String = run.night_map_path() if run.plan != null else ""
	if path == "" or not ResourceLoader.exists(path):
		return site_id
	return String((load(path) as NightMapData).site(site_id).get("name", site_id))


## 영입 쪽지 단계 (C-123): 0 게시판 뒤 · 1 잿빛 송곳니를 잡음 · 2 어느 영지든 흔적 3 (문지기 열림) · 3 문지기를 잡음
func recruit_stage() -> int:
	var run: RunState = _r()
	var map: NightMapData = load(RunState.FRONTIER_MAP)
	for gate in map.sites_by_role("gate"):
		if run.field_flags.has("slain:" + gate):
			return 3
	var need: int = (load("res://data/field/rules.tres") as FieldRules).clue_need
	for realm: String in NightMapData.REALMS:
		var n: int = 0
		for i in range(1, need + 1):
			if run.field_flags.has("clue:%s:%d" % [realm, i]):
				n += 1
		if n >= need:
			return 2
	return 1 if run.field_flags.has("slain:w_t5") else 0


## 영입 쪽지를 받을 자리 ("" = 됨): 동료 = 길드 자리 · 관리인 = 동료 숙소 + 관리인 4명까지
func recruit_room(kind: String) -> String:
	var run: RunState = _r()
	if kind == "hunter":
		if run.hunter_cap() <= 0:
			return "길드가 있어야 받음"
		return "" if run.hunter_room() else "길드가 가득 (%d명)" % run.hunter_cap()
	if run.territory == null or run.territory.count_built("barracks_rest") == 0:
		return "동료 숙소가 있어야 받음"
	var sups: int = run.sup_list.size() + run.recruited.filter(func(id: String) -> bool: return id != "lord").size()
	return "" if sups < RECRUIT_SUP_CAP else "관리인 자리가 가득 (%d명)" % RECRUIT_SUP_CAP


## 손님방 사람의 밤 전투 자리 · 적 ({} = 없음): 어려운 길 「fight」만
func recruit_fight() -> Dictionary:
	var run: RunState = _r()
	if run.territory == null:
		return {}
	var board: QuestBoard = run.territory.quest_board
	var a: Dictionary = board.recruit_active
	if a.is_empty() or bool(a.ready):
		return {}
	var qd: QuestData = QuestBoard.data(String(a.id))
	var task: Dictionary = QuestBoard.parse_task(QuestBoard.recruit_task(qd, String(a.path)))
	if String(task.type) != "fight":
		return {}
	var map: NightMapData = load(RunState.FRONTIER_MAP)
	var info: Dictionary = QuestBoard.recruit_info(qd)
	var guard: String = String(task.group)
	var realm: String = String(task.realm)
	if guard == "guard":
		var r: RescueData = rescue_data(String(info.named))
		if r == null:
			return {}
		guard = r.guard
		realm = String(map.site(r.site).get("realm", "west"))
		var star4: Array[String] = map.sites_by_role("star4", realm)
		return {"site": star4[0], "guard": guard} if not star4.is_empty() else {}
	var best: String = ""  # 그 영지 가지 칸 중 줄기 3칸부터 가장 가까운 빈 자리 (C-004)
	var best_k: int = 999
	for s in map.sites:
		if String(s.get("realm", "")) == realm and String(s.get("kind", "")) == "branch" and String(s.get("role", "")) == "" and int(s.get("near_k", 0)) >= 3:
			var k: int = int(s.near_k)
			if k < best_k or (k == best_k and String(s.id) < best):
				best = String(s.id)
				best_k = k
	return {"site": best, "guard": guard} if best != "" else {}


## 이 밤의 영입 전투 핀: 자리 id → {id ("note:<쪽지 id>"), name, guard, need "", left 0}
func rescue_pins(_day: int) -> Dictionary:
	var run: RunState = _r()
	var out: Dictionary = {}
	var fight: Dictionary = recruit_fight()
	if not fight.is_empty():
		var a: Dictionary = run.territory.quest_board.recruit_active
		out[String(fight.site)] = {"id": "note:" + String(a.id), "name": String(a.name), "guard": String(fight.guard), "need": "", "left": 0}
	return out


## 이 밤 핀에 숨어 있는 사람 (지점 id → id)
func recruit_points() -> Dictionary:
	var run: RunState = _r()
	var points: Dictionary = {}
	var pins: Dictionary = rescue_pins(run.current_day())
	for site_id: String in pins:
		points[site_id] = String(pins[site_id].id)
	return points


## 밤에 구함 (밤 지도 신호): 영입 쪽지 전투면 손님방 사람이 아침에 합류, 아니면 바로 합류
func on_rescued(unit_id: String) -> void:
	var run: RunState = _r()
	if unit_id.begins_with("story:"):  # 사연 전투를 이김 (C-203 4-3)
		run.stories.on_won(unit_id.trim_prefix("story:"))
		return
	if unit_id.begins_with("oath:"):  # 동료 구출 (C-259)
		win_oath_rescue(unit_id.trim_prefix("oath:"))
		return
	if unit_id.begins_with("note:"):
		if run.territory != null and String(run.territory.quest_board.recruit_active.get("id", "")) == unit_id.trim_prefix("note:"):
			run.territory.quest_board.recruit_mark_ready()
		return
	run.recruit(unit_id)


## 이야기 날짜 (기획의 날) → 이 런의 날. 이미 지난 날은 안 바뀜
func story_date(base: int) -> int:
	var at: int = base
	for dawn: int in story_delays:
		if at >= dawn:
			at += 1
	return at


## 글 속의 「n일」 (4 ~ 12일)을 이 런의 날로
func story_text(text: String) -> String:
	if story_delays.is_empty():
		return text
	var find := RegEx.create_from_string("(?<![0-9])([4-9]|1[0-2])일")
	var out: String = ""
	var from: int = 0
	for m: RegExMatch in find.search_all(text):
		out += text.substr(from, m.get_start() - from) + "%d일" % story_date(int(m.get_string(1)))
		from = m.get_end()
	return out + text.substr(from)


## 이 런의 밤 → 이야기로 몇 번째 밤 (0 = 옛 이야기)
func story_night(day: int) -> int:
	return maxi(day - story_delays.filter(func(dawn: int) -> bool: return dawn <= day).size(), 1)


func story_fight_left(day: int) -> bool:
	var run: RunState = _r()
	if run.field_flags.has("varg_road") or run.field_flags.has("gate:east") or run.field_flags.has("act_won"):
		return false
	var key: String = String(STORY_FIGHTS.get(story_night(day), ""))
	if key == "" or oath_done.has(key) or run.field_flags.has(key):
		return false
	return not (key == "prep10:powder" and String(run.field_flags.get("prep10_pick", "")) == "none")


## 서장이 밀렸나: 이야기로 첫 밤에 브란을, 둘째 밤에 송곳니를 못 끝냄 (졌든 · 쉬었든 · 준비가 덜 됐든). 남작의 날짜도 같이 하루씩 밀림
func _opening_behind(day: int) -> bool:
	var run: RunState = _r()
	if run.opening.skipped or not run.opening.active():
		return false
	match story_night(day):
		1:
			return not oath_done.has("h_brann")
		2:
			return not run.field_flags.has("slain:" + OpeningQuest.FANG_SITE)
	return false


## 메인 전투를 못 이기고 쫓겨 온 새벽: 남은 이야기가 모두 하루 밀림
func _delay_story(dawn_day: int) -> void:
	var run: RunState = _r()
	story_delays.append(dawn_day)
	if run.territory != null:
		run.territory.rules = story_rules()


func story_rules() -> TerritoryRules:
	var base: TerritoryRules = load("res://data/territory/rules.tres")
	var out: TerritoryRules = base.duplicate()
	for key: String in STORY_DAY_KEYS:
		out.set(key, story_date(int(base.get(key))))
	var skips := PackedInt32Array()
	for d: int in base.scene_skip_days:
		skips.append(story_date(d))
	out.scene_skip_days = skips
	return out


## 그날 밤 구출할 수 있는 사람들. 앞 이야기 (잿빛 송곳니)가 끝나야 나오고, 앞사람을 못 구했어도 제 날에는 나옴
func oath_rescues(day: int) -> Array[RescueData]:
	var run: RunState = _r()
	var out: Array[RescueData] = []
	if run.opening.west_phase():
		return out
	for named: String in RESCUES:
		var data: RescueData = rescue_data(named)
		if data == null or data.night_day <= 0 or day < story_date(data.night_day) or run._has_named(named) or oath_done.has(named):
			continue
		out.append(data)
	return out


## 남작군 깃발이 그 자리에 서 있나 (C-292): 그 밤은 구출 핀 대신 깃발 전투. 깃발이 옮겨 가면 다시 나옴
func _rescue_blocked(data: RescueData) -> bool:
	var run: RunState = _r()
	return NightMapLogic.flag_site(load(run.night_map_path()), run.baron_front.baron_flag) == data.night_site


## 밤이 시작됨 (나가든 쉬든 성을 지키든): 처음 나온 밤을 적어 둠
func _open_rescues(day: int) -> Array[RescueData]:
	var run: RunState = _r()
	if not run.opening.west_phase():  # 송곳니를 잡은 뒤 처음 시작하는 밤 = 1장 (C-321)
		run.field_flags["main:open1"] = true
	var list: Array[RescueData] = oath_rescues(day)
	for data: RescueData in list:
		if not rescue_days.has(data.id) and not _rescue_blocked(data):
			rescue_days[data.id] = day
	return list


## 구출 전투를 이김: 바로 합류 · 스킬 · 전용 재료. 서약 장면은 전투 안에서 봤으니 다시 안 보임
func win_oath_rescue(named: String) -> void:
	var run: RunState = _r()
	if run._has_named(named):
		return
	var told: int = run.party_notes.size()
	var id: String = _join_rescued(named)
	run.party_notes.assign(run.party_notes.slice(0, told) + run.party_notes.slice(told).filter(func(n: String) -> bool: return not n.begins_with("파티 칸이 찼습니다")))
	if not run.night_done:
		rescued_tonight.append(id)
	run.hp[id] = clampi(ceili(run.unit_view(id).max_hp * run._guest_ratio), 1, run.unit_view(id).max_hp)  # 구출 전투에서 남은 HP 그대로
	run._guest_ratio = 1.0
	rescue_talks.append(named)
	oath_scenes.erase(named)
	var skill_id: String = rescue_data(named).oath_skill
	if not run.training.lord_equipped().has(skill_id):
		oath_swap = skill_id
	if rescue_core_day == run.current_day():  # 전용 재료는 하룻밤에 하나: 둘째 것은 다음 새벽에 건넴
		rescue_cores.append(named)
	elif named != OpeningQuest.BRAM and run.gear_rack.give_exclusive_core(named):  # 브람의 재료는 그 밤 송곳니에게서
		rescue_core_day = run.current_day()


func _join_rescued(named: String) -> String:
	var run: RunState = _r()
	var data: RescueData = rescue_data(named)
	if not rescue_done.has(named):
		rescue_done.append(named)
	var id: String = run.add_hunter(data.join_star, data.job, data.display_name, named, [data.trait_id] if data.trait_id != "" else [])
	run.sync_companions_to_territory()
	return id


## 되찾은 스킬을 이 칸에 (구출한 밤에는 밤 중에도 바꿀 수 있음). at < 0 = 나중에
func place_oath_skill(at: int) -> void:
	var run: RunState = _r()
	var skill_id: String = oath_swap
	oath_swap = ""
	if skill_id == "" or at < 0 or at >= run.training.lord_equip_slots() or run.training.lord_equipped().has(skill_id):
		return
	var list: Array[String] = run.training.lord_equipped()
	if at < list.size():
		list[at] = skill_id
	else:
		list.append(skill_id)
	run.training.lord_loadout = list


## 새벽 (new_day = 밝아 온 날): 어젯밤 구한 사람의 한마디 · 밀린 전용 재료 · 남작 이야기
func _rescue_dawn(new_day: int, notes: Array) -> void:
	var run: RunState = _r()
	notes.append_array(SebasErrand.dawn(run, new_day))
	for named: String in rescue_talks:
		for line: String in rescue_data(named).dawn_lines.split("|", false):
			notes.append("%s: 「%s」" % [line.get_slice(": ", 0), line.get_slice(": ", 1)])
	rescue_talks.clear()
	for named: String in rescue_cores:
		if run.gear_rack.give_exclusive_core(named):
			notes.append("%s: 어젯밤 챙겨 온 재료를 건넸습니다. 대장간에서 전용 아이템을 만들 수 있습니다." % rescue_data(named).display_name)
	rescue_cores.clear()
	if not run.opening.west_phase():
		notes.append_array(BaronPlan.dawn_lines(run, new_day))  # 남작 이야기의 이음매 (C-260)


## 새벽: 오늘 밤 구할 사람의 소문 (C-259 · C-292). 처음 나오는 날 = 알림 줄, 그 뒤로는 「아직 기다리는 줄」, 깃발이 막고 있으면 까닭.
## 남작군 깃발이 움직인 뒤 (_baron_dawn)에 부를 것
func _rescue_rumors(new_day: int, notes: Array) -> void:
	for data: RescueData in oath_rescues(new_day):
		var line: String = data.wait_line if rescue_days.has(data.id) else data.night_hint
		if _rescue_blocked(data):
			line = "검문소 앞에 남작군이 진을 쳤습니다. 깃발부터 치워야 %s에게 갑니다." % data.display_name
		notes.append("세바스: 「%s」" % line)


## 아침 (C-123): 조건 길은 맞았는지 보고, 끝낸 손님방 사람을 데려옴. 새벽 소식 문장
func _recruit_dawn(notes: Array[String]) -> void:
	var run: RunState = _r()
	if run.territory == null:
		return
	var board: QuestBoard = run.territory.quest_board
	var a: Dictionary = board.recruit_active
	if a.is_empty():
		return
	var qd: QuestData = QuestBoard.data(String(a.id))
	var task: Dictionary = QuestBoard.parse_task(QuestBoard.recruit_task(qd, String(a.path)))
	if not bool(a.ready) and String(task.type) == "need" and rescue_gap(String(task.cond), run.current_day()) == "":
		board.recruit_mark_ready()
	if not bool(a.ready):
		return
	var info: Dictionary = QuestBoard.recruit_info(qd)
	var traits: Array = QuestBoard.recruit_traits(qd, String(a.path))
	var person: String = String(a.name)
	match String(info.kind):
		"hunter":
			var id: String = run.add_or_wait_hunter(int(info.star), String(info.job), person, String(info.named), "영입 쪽지", traits)
			if id == "":
				notes.append("%s: 동료가 되려 했지만 길드가 찼습니다. 한 명을 내보내야 받을 수 있습니다." % person)
		_:
			if String(info.named) != "" and String(info.fit) == "":  # 이름 있는 관리인 (볼크 · 리라 …): 동료 유닛
				if not run.recruited.has(String(info.named)):
					run.recruited.append(String(info.named))
				run.sync_companions_to_territory()
			else:
				run.add_supervisor(int(info.star), person, String(info.fit), traits)
				if String(info.named) != "":
					run.sup_list[-1].master = String(info.named)
					run.sync_companions_to_territory()
	if String(info.named) != "" and not rescue_done.has(String(info.named)):
		rescue_done.append(String(info.named))
	board.finish_recruit()
	notes.append("세바스: 손님방의 %s %s 짐을 풀었습니다. 이제 %s입니다.%s" % [person, "★".repeat(int(info.star)), "동료" if String(info.kind) == "hunter" else "관리인", " 「%s」" % qd.quote if qd.quote != "" else ""])


## 메인 영입 보상 (C-141 6-4): 이름 있는 ★4를 쉬운 길 특성으로 데려옴. 자리가 없으면 "" (손님방에서 기다림)
func join_named_recruit(qid: String) -> String:
	var run: RunState = _r()
	var qd: QuestData = QuestBoard.data(qid)
	if qd == null or run.territory == null:
		return ""
	var info: Dictionary = QuestBoard.recruit_info(qd)
	if recruit_room(String(info.kind)) != "":
		return ""
	var traits: Array = QuestBoard.recruit_traits(qd, "easy")
	var person: String = String(info.name)
	match String(info.kind):
		"hunter":
			if run.add_or_wait_hunter(int(info.star), String(info.job), person, String(info.named), "찾아온 사람들", traits) == "":
				return ""
		_:
			if String(info.named) != "" and String(info.fit) == "":
				if not run.recruited.has(String(info.named)):
					run.recruited.append(String(info.named))
			else:
				run.add_supervisor(int(info.star), person, String(info.fit), traits)
				if String(info.named) != "":
					run.sup_list[-1].master = String(info.named)
			run.sync_companions_to_territory()
	if String(info.named) != "" and not rescue_done.has(String(info.named)):
		rescue_done.append(String(info.named))
	return "세바스: %s %s 짐을 풀었습니다. 이제 %s입니다.%s" % [person, "★".repeat(int(info.star)), "동료" if String(info.kind) == "hunter" else "관리인", " 「%s」" % qd.quote if qd.quote != "" else ""]


func to_dict() -> Dictionary:
	return {
		"oath_done": oath_done.duplicate(), "oath_scenes": oath_scenes.duplicate(), "rescue_days": rescue_days.duplicate(), "story_delays": story_delays.duplicate(),
		"rescue_cores": rescue_cores.duplicate(), "rescue_core_day": rescue_core_day, "oath_swap": oath_swap, "rescued_tonight": rescued_tonight.duplicate(),
		"rescue_talks": rescue_talks.duplicate(), "oath_told": oath_told, "rescue_done": rescue_done.duplicate(),
	}


func load_dict(d: Dictionary) -> void:
	oath_done.assign(d.get("oath_done", []))
	oath_scenes.assign(d.get("oath_scenes", []))
	for v in d.get("story_delays", []):  # C-325
		story_delays.append(int(v))
	for named: String in d.get("rescue_days", {}):  # 동료 구출 (C-259)
		rescue_days[named] = int(d.rescue_days[named])
	for named: String in d.get("rescue_late", []):  # C-292 전 저장: 스스로 찾아온 사람의 안 본 서약 장면 (스킬은 이미 받음, 이제 새벽 장면이 없음)
		oath_scenes.erase(named)
	rescue_cores.assign(d.get("rescue_cores", []))
	rescue_core_day = int(d.get("rescue_core_day", 0))
	oath_swap = String(d.get("oath_swap", ""))
	oath_told = bool(d.get("oath_told", false))
	rescue_talks.assign(d.get("rescue_talks", []))
	rescued_tonight.assign(d.get("rescued_tonight", []))
	for v in d.get("rescue_done", []):  # 옛 저장의 기한 구출 기록 (놓침 · 복선)은 버림 (C-123)
		rescue_done.append(String(v))
