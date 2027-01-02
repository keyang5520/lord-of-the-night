extends SceneTree
## 동료 구출 (C-259)을 밤 지도에: 나오는 밤 · 자리 · 이기면 합류 (스킬 · 특성 · 전용 재료) · 지면 다음 밤 · 이틀 뒤 새벽에 스스로 · 저장 · 옛 새 게임은 그대로.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_rescue_night.gd

const SKILL: Dictionary = {"h_kas": "dh_veil", "h_sera": "dh_mist", "h_elin": "dh_tether"}
const SITE: Dictionary = {"h_kas": "e_t4", "h_sera": "w_t6", "h_elin": "s_t4"}
const DAY: Dictionary = {"h_kas": 3, "h_sera": 4, "h_elin": 9}
var _failures: int = 0


func _init() -> void:
	_when()
	_win()
	_together()
	_lose()
	_hurt()
	_late()
	_overlap()
	_early_exp()
	if not OS.get_cmdline_user_args().has("quick"):  # -- quick = 무거운 40판을 빼고
		_battles()
	print("")
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)


func _check(cond: bool, label: String) -> void:
	if not cond:
		_failures += 1
	print("  ok   " if cond else "  FAIL ", label)


## day일 밤을 앞둔 새 이야기. 송곳니를 잡았고 브란 · 하겐이 있음 (joined = 이미 구한 사람)
func _run_at(day: int, joined: Array = []) -> RunState:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 7
	run.start()
	run.opening.skip()
	run.field_flags["slain:w_t5"] = true
	run.prologue = false
	run.night_index = day - 1
	run.territory.buildings.append({"uid": 9902, "id": "hunters_guild", "pos": Vector2i(0, 0), "days_left": 0, "level": 1, "assigned": "", "build_min": 0})
	run.levels["lord"] = mini(day + 1, 10)
	for named: String in ["h_brann", "h_bram"] + joined:
		var d: RescueData = RescueData.of(named)
		run.add_hunter(d.join_star, d.job, d.display_name, named)
		for h: Dictionary in run.hunter_list:
			run.levels[h.id] = maxi(day - 1, 1)
	run.rescue_log.oath_scenes.clear()
	return run


func _night(run: RunState, asks: Array = []) -> NightMapLogic:
	run.departed = true
	run.night_done = false
	var night: NightMapLogic = run.make_night_map()
	night.battle_requested.connect(func(r: Dictionary) -> void: asks.append(r))
	return night


func _here(night: NightMapLogic) -> Array:
	return night.oath_rescues.map(func(d: Dictionary) -> String: return String(d.named))


## 그 자리에 서서 싸움을 검
func _fight(night: NightMapLogic, at: String) -> void:
	night.site = at
	night.site_work.act("fight")


func _next_dawn(run: RunState, night: NightMapLogic) -> Array:
	run.end_night_map(night)
	var notes: Array = run.last_night.notes
	run.night_done = false
	run.night_index += 1
	run.injured.clear()
	run.carry_injuries()
	return notes


func _when() -> void:
	print("[나오는 밤]")
	for named: String in DAY:
		var before: Array = _here(_night(_run_at(int(DAY[named]) - 1)))
		var run: RunState = _run_at(int(DAY[named]))
		var night: NightMapLogic = _night(run)
		var pin: Dictionary = night.pin_at(String(SITE[named]))
		_check(not before.has(named) and _here(night).has(named) and String(pin.get("oath_rescue", "")) == named and night.site_visible(String(SITE[named])), "%s: %d일 밤 %s에 (안개 속이라도 보임) · 전날엔 없음" % [named, DAY[named], SITE[named]])
		_check(not night.can_instant(pin) and night.auto_lock_text(pin) != "", "%s: 싸우지 않고 이기기 · [자동] 없음" % named)
		var minutes: int = int(night.route("castle", String(SITE[named])).minutes)
		_check(minutes > 0 and minutes * 2 <= night.night_length - 60, "%s: 성에서 가는 데 %d분, 밤 %d분 안에 다녀옴" % [named, minutes, night.night_length])
	var early: RunState = _run_at(3)
	early.opening.skipped = false
	early.field_flags.erase("slain:w_t5")
	_check(_here(_night(early)).is_empty(), "송곳니를 아직 못 잡았으면 안 나옴")


func _win() -> void:
	print("[이김]")
	for named: String in SKILL:
		var run: RunState = _run_at(int(DAY[named]))
		var asks: Array = []
		var night: NightMapLogic = _night(run, asks)
		night.recruited.connect(run.rescue_log.on_rescued)
		_fight(night, String(SITE[named]))
		var encounter: EncounterData = run.night_encounter(asks[0])
		_check(encounter.dark_kind == "rescue" and encounter.beats != null and String(encounter.party[-1].id) == GuestIds.RESCUE, "%s: 구출 전투 · 손님으로 갇힌 동료" % named)
		night.fight.resolve_battle(BattleOutcome.Result.VICTORY)
		_check(run.training.lord_known().any(func(s: SkillData) -> bool: return s.id == SKILL[named]) and not run.gear_rack.exclusives.has(named) and run.rescue_log.oath_scenes.is_empty(), "%s: 스킬 · 전용 재료는 안 줌 (숨은 자리) · 서약 장면은 다시 안 보임" % named)
		run.rescue_log.on_rescued("oath:" + named)
		_check(run.hunter_list.size() == 3, "%s: 두 번 불러도 한 명" % named)
		night.site = "castle"
		var notes: Array = _next_dawn(run, night)
		for line: String in RescueData.of(named).dawn_lines.split("|", false):
			_check(notes.any(func(n: String) -> bool: return n.contains(line.get_slice(": ", 1))), "%s: 다음 새벽 한마디 「%s」" % [named, line.get_slice(": ", 1)])
		_check(run.rescue_log.rescue_talks.is_empty() and not _here(_night(run)).has(named), "%s: 다음 밤엔 안 나옴" % named)
	# 칸이 찼을 때
	var full: RunState = _run_at(4)
	for id: String in ["dh_step", "dh_smoke", "dh_nail", "dh_fang", "dh_snuff", "dh_mark"]:
		if ResourceLoader.exists("res://data/skills/%s.tres" % id) and full.training.lord_equipped().size() < 4:
			(full.training.cards.get_or_add("lord", []) as Array).append(id)
			full.training.auto_equip("lord", id)
	_check(full.training.lord_equipped().size() == 4, "네 칸이 참 %s" % [full.training.lord_equipped()])
	var night2: NightMapLogic = _night(full)
	full.rescue_log.win_oath_rescue("h_sera")
	_check(full.rescue_log.oath_swap == "dh_mist" and not full.training.lord_equipped().has("dh_mist"), "칸을 고를 차례")
	var back: RunState = RunState.from_dict(full.plan, JSON.parse_string(JSON.stringify(full.to_dict())))
	_check(back.rescue_log.oath_swap == "dh_mist" and back.rescue_log.rescue_days == full.rescue_log.rescue_days and back.rescue_log.rescue_core_day == full.rescue_log.rescue_core_day, "저장하고 불러와도 이어짐")
	full.rescue_log.place_oath_skill(1)
	_check(full.training.lord_equipped()[1] == "dh_mist" and full.training.lord_equipped().size() == 4 and full.rescue_log.oath_swap == "", "2번 칸과 바꿈 %s" % [full.training.lord_equipped()])
	full.rescue_log.win_oath_rescue("h_kas")
	_check(not full.gear_rack.exclusives.has("h_kas") and full.rescue_log.rescue_cores.is_empty(), "구해도 재료는 없음")
	full.rescue_log.rescue_cores.append("h_kas")  # 옛 저장: 새벽에 건네받기로 한 재료
	night2.site = "castle"
	_next_dawn(full, night2)
	_check(full.gear_rack.exclusives.get("h_kas", "") == "core", "옛 저장의 밀린 재료는 새벽에 건네받음")
	_check(full.held_hunters() == 0 and full.hunter_room() == (full.hunter_cap() > 0), "서약한 동료는 길드 자리를 안 차지 (%d명)" % full.hunter_list.size())


## 구한 밤 이어 싸우기 (C-269): 칸이 차도 함께 · HP는 그대로 · 갈 만한 싸움이 남아 있음 · 다음 밤부터는 칸대로
func _together() -> void:
	print("[구한 밤에 함께]")
	var order: Array = DAY.keys()
	for named: String in order:
		var run: RunState = _run_at(int(DAY[named]), order.slice(0, order.find(named)))
		run.party_pick.assign(run.hunter_list.map(func(h: Dictionary) -> String: return String(h.id)).slice(-run.hunter_slots()))
		var asks: Array = []
		var night: NightMapLogic = _night(run, asks)
		night.recruited.connect(run.rescue_log.on_rescued)
		for who: String in ["lord"] + run.hunter_party_ids():  # 이 전투로 모두 레벨이 오르게: 그래도 HP는 안 참
			run.exp[who] = run.exp_to_next(int(run.levels[who])) - 1
		run.carried_blood = 6
		var road: Dictionary = night.route("castle", String(SITE[named]))
		night.minutes = int(road.minutes)
		_fight(night, String(SITE[named]))
		var encounter: EncounterData = run.night_encounter(asks[0])
		var logic: DarkBattleLogic = run.dark_battle(encounter, 3)
		logic.ai_policy = DarkTypes.Policy.CAREFUL
		logic.run_to_end(600.0)
		var left: Dictionary = {}
		for u: BattleUnit in logic.units:
			if u.team == BattleUnit.Team.PLAYER:
				left[u.data.id] = u.hp_ratio()
		var before: int = run.hunter_party_ids().size()
		run.party_notes.clear()
		run.battle_done_lines(logic, encounter)
		RunState.settle_night_battle(logic, night)
		if logic.get_result() != BattleOutcome.Result.VICTORY:
			_check(false, "%s: 이 판은 이겨야 함" % named)
			continue
		var id: String = String(run.hunter_list[-1].id)
		_check(run.hunter_party_ids().has(id) and not run.party_notes.any(func(n: String) -> bool: return n.begins_with("파티 칸이")), "%s: 칸 %d에 동료 %d명 + 구한 사람" % [named, run.hunter_slots(), before])
		_check(run.last_level_ups.has("lord") or int(run.levels.lord) >= run.level_cap_of("lord"), "%s: 이기며 레벨이 오름 %s" % [named, run.last_level_ups])
		var kept: bool = true
		for who: String in left:
			var mine: String = id if who == GuestIds.RESCUE else who
			var data: UnitData = run.unit_view(mine)
			if float(left[who]) > 0.0 and absf(run.carried_hp(data) / float(data.max_hp) - float(left[who])) > 0.03:
				kept = false
				print("       ", mine, " ", left[who], " → ", run.carried_hp(data), "/", data.max_hp)
		_check(run.hunter_party_ids().all(func(who: String) -> bool: return run.field_flags.has(RunState.TALENT_TOLD + who) == (who != id)), "%s: 재주 소개는 막 구한 사람만 남음" % named)
		_check(kept, "%s: 남은 HP가 그대로 이어짐 %s" % [named, left.values().map(func(v: float) -> String: return "%d%%" % roundi(v * 100))])
		night.party_ids = run.tonight_party_ids()
		night.party_power = run.party_power()
		var fights: Array = []
		for at: String in night.pins:
			var pin: Dictionary = night.pins[at]
			if night.is_battle_pin(pin) and int(night.route(night.site, at).get("minutes", 0)) > 0 \
					and night.minutes + int(night.route(night.site, at).minutes) + 60 + int(night.route(at, "castle").minutes) <= night.night_length:
				fights.append(night.fight.danger(pin))
		fights.sort()
		_check(fights.filter(func(d: int) -> bool: return d <= 2).size() >= 2, "%s: 이 밤에 더 갈 수 있는 싸움 %d곳 (쉬운 순 해골 %s)" % [named, fights.size(), fights.slice(0, 12)])
		var next: EncounterData = run.make_field_encounter(["wolf"], 1, 0)
		var follow: DarkBattleLogic = run.dark_battle(next, 1)
		var same: bool = true
		for u: BattleUnit in follow.units:
			if u.team == BattleUnit.Team.PLAYER:
				same = same and u.hp == run.carried_hp(run.unit_view(u.data.id))
		_check(same and follow.units.any(func(u: BattleUnit) -> bool: return u.data.id == id), "%s: 다음 전투에 그 HP로 함께 섬 (%d명)" % [named, next.party.size()])
		var back: RunState = RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
		_check(back.hunter_party_ids() == run.hunter_party_ids() and back.hp == run.hp, "%s: 저장하고 불러와도 같음" % named)
		night.site = "castle"
		run.end_night_map(night)
		_check(run.rescue_log.rescued_tonight.is_empty() and run.hunter_party_ids().size() <= run.hunter_slots(), "%s: 돌아오면 다시 칸대로" % named)


## 3일 밤 교수대 길: 둘째 칸은 비고 셋째 칸 모닥불에서 한 번 HP 가득. 저장해도 그대로
func _gallows_road() -> void:
	print("[교수대로 가는 길]")
	var night: NightMapLogic = _night(_run_at(3))
	_check(night.pin_at("e_t2").is_empty() and String(night.pin_at("e_t3").get("kind", "")) == "breath", "동 2칸은 비고 동 3칸은 모닥불")
	_check(night.is_battle_pin(night.pin_at("e_t1")) and night.is_battle_pin(night.pin_at("e_t4")), "첫 칸과 교수대는 전투")
	night = NightMapLogic.from_dict(JSON.parse_string(JSON.stringify(night.to_dict())), load("res://data/field/rules.tres"))
	night.site = "e_t3"
	_check(night.breath_ready() and night.site_work.act("breath").contains("모두 HP 가득") and night.party_floor_pct == 100 and not night.breath_ready(), "숨 고르기는 한 번 · 모두 가득")


func _lose() -> void:
	_gallows_road()
	print("[짐]")
	var run: RunState = _run_at(3)
	var night: NightMapLogic = _night(run)
	night.recruited.connect(run.rescue_log.on_rescued)
	_fight(night, "e_t4")
	night.fight.resolve_battle(BattleOutcome.Result.DEFEAT)
	_check(night.returned and not night.routed and run.hunter_list.size() == 2, "물러나고 그 밤 끝 (전리품 · 의심은 그대로)")
	var loaded: NightMapLogic = NightMapLogic.from_dict(JSON.parse_string(JSON.stringify(night.to_dict())), load("res://data/field/rules.tres"))
	_check(_here(loaded) == ["h_kas"] and String(loaded.pin_at("e_t4").get("oath_rescue", "")) == "h_kas", "밤을 저장하고 불러와도 자리가 남음")
	_next_dawn(run, night)
	_check(_here(_night(run)) == ["h_kas"], "다음 밤: 카스가 남음, 이야기가 하루 밀려 세라는 아직 (C-325) %s" % [_here(_night(run))])
	_next_dawn(run, _night(run))
	_check(_here(_night(run)) == ["h_kas", "h_sera"], "그다음 밤: 세라도 나옴 %s" % [_here(_night(run))])


## 구출 전투의 위험 표시 (자동 플레이 점검 r3): 전투 중에 적이 더 몰려오니 적어도 해골 1 · 동료가 다쳤거나 HP가 낮으면 위험 (확인 창)
func _hurt() -> void:
	print("[다친 동료와 구출 전투]")
	var power: BattlePower = BattlePower.rules()
	var run: RunState = _run_at(3)
	var night: NightMapLogic = _night(run)
	var pin: Dictionary = night.pin_at("e_t4")
	_check(run.party_weakest() == 1.0 and night.party_weakest == 1.0, "모두 멀쩡하면 가장 낮은 HP 비율 1")
	night.party_power = 99999.0
	_check(night.fight.danger(pin) == power.rescue_skulls and not night.warns(pin) and not night.can_instant(pin), "아주 강해도 구출은 해골 %d (0은 안 됨)" % power.rescue_skulls)
	var who: String = run.hunter_party_ids()[0]
	var full: int = run.unit_view(who).max_hp
	run.hp[who] = ceili(full * power.rescue_weak_hp)
	night.party_weakest = run.party_weakest()
	_check(night.fight.danger(pin) == power.rescue_skulls, "동료 HP %d%%: 아직 안 물음" % roundi(power.rescue_weak_hp * 100.0))
	run.hp[who] = maxi(floori(full * power.rescue_weak_hp) - 1, 1)
	night.party_weakest = run.party_weakest()
	_check(night.fight.danger(pin) == NightMapLogic.DANGER_LEVEL and night.warns(pin), "동료 HP가 그 아래: 위험 · 싸우기 전에 물음")
	var other: Dictionary = {"kind": "beast", "site": "e_t3", "battles": ["wolf"], "index": 0, "level": 1}
	_check(night.fight.danger(other) == 0, "다른 전투의 해골은 그대로")
	var loaded: NightMapLogic = NightMapLogic.from_dict(JSON.parse_string(JSON.stringify(night.to_dict())), load("res://data/field/rules.tres"))
	_check(loaded.warns(loaded.pin_at("e_t4")), "밤을 저장하고 불러와도 위험")
	run.hp.erase(who)
	run.injured.append(who)
	_check(run.party_pick.has(who) and not run.tonight_party_ids().has(who) and run.party_weakest() == 0.0, "고른 동료가 부상으로 빠지면 0")
	run.injured.clear()
	_check(run.day_map().party_weakest == 1.0, "낮 지도: 다 나았으면 1")


func _late() -> void:
	print("[못 구하면 안 옴 · 핀이 남음 (C-292)]")
	for named: String in DAY:
		var joined: Array = DAY.keys().slice(0, DAY.keys().find(named))
		var run: RunState = _run_at(int(DAY[named]), joined)
		var data: RescueData = RescueData.of(named)
		var size: int = run.hunter_list.size()
		var stay: bool = true
		var said: bool = true
		_next_dawn(run, _night(run))
		for i in 3:  # 이틀을 훌쩍 넘김
			run.rest_night()
			said = said and run.last_night.notes.any(func(n: String) -> bool: return n.contains(data.wait_line)) and not run.last_night.notes.any(func(n: String) -> bool: return n.contains(data.night_hint))
			run.night_done = false
			run.night_index += 1
			stay = stay and run.rescue_log.oath_rescues(run.current_day()).any(func(d: RescueData) -> bool: return d.id == named)
		_check(run.hunter_list.size() == size and run.rescue_log.oath_scenes.is_empty() and not run.gear_rack.exclusives.has(named), "%s: 아무도 스스로 안 옴 · 스킬 · 재료도 없음" % named)
		_check(stay and said and data.wait_line != "", "%s: 핀이 남고 새벽마다 「%s」" % [named, data.wait_line])
		var night: NightMapLogic = _night(run)
		_check(String(night.pin_at(String(SITE[named])).get("oath_rescue", "")) == named, "%s: %d일 밤에도 같은 자리" % [named, run.current_day()])
		run.rescue_log.win_oath_rescue(named)
		_check(run.hunter_list.size() == size + 1 and run.training.lord_known().any(func(k: SkillData) -> bool: return k.id == SKILL[named]), "%s: 늦게 구해도 합류 · 스킬" % named)
	# 남작군 깃발이 카스 자리 (동 4칸)에
	var flag: RunState = _run_at(9, ["h_sera", "h_elin"])
	flag.baron_front.baron_flag = {"k": 4, "base": 8, "day": 8}
	var night4: NightMapLogic = _night(flag)
	_check(night4.baron_site() == "e_t4" and String(night4.pin_at("e_t4").get("kind", "")) == "baron" and not _here(night4).has("h_kas") and not flag.rescue_log.rescue_days.has("h_kas"), "깃발이 동 4칸이면 깃발 전투가 남고 카스 핀은 안 섬")
	var notes: Array = []
	flag.rescue_log.rescue_rumors(9, notes)
	_check(notes.size() == 1 and String(notes[0]).contains("깃발부터 치워야 카스에게"), "그 새벽 소식 = 까닭")
	flag.baron_front.baron_flag["k"] = 3
	_check(_here(_night(flag)) == ["h_kas"], "깃발이 옮겨 가면 다시 나옴")
	# 옛 저장: 이미 찾아온 사람의 안 본 장면만 지움
	var old: Dictionary = JSON.parse_string(JSON.stringify(_run_at(6, ["h_sera"]).to_dict()))
	old["rescue_late"] = ["h_sera"]
	old["oath_scenes"] = ["h_sera"]
	old["rescue_days"] = {"h_kas": 3}
	var back: RunState = RunState.from_dict(load("res://data/run/stage1_field.tres"), old)
	_check(back.rescue_log.oath_scenes.is_empty() and back.hunter_list.size() == 3 and _here(_night(back)).has("h_kas"), "옛 저장: 찾아온 세라는 그대로 · 이틀 지난 카스 핀이 다시")


func _overlap() -> void:
	print("[밀림]")
	var run: RunState = _run_at(6)
	_check(_here(_night(run)) == ["h_kas", "h_sera"], "늦게 시작한 저장: 밀린 사람이 함께 나옴")
	var points: Dictionary = {}
	for named: String in SITE:
		points[SITE[named]] = true
	_check(points.size() == 3, "세 자리가 서로 다름")
	var board_run: RunState = _run_at(6)
	if board_run.territory != null:
		var hidden: Array = ["rc_h_brann", "rc_h_kas", "rc_h_sera", "rc_h_elin"].filter(func(id: String) -> bool: return board_run.territory.quest_board._recruit_can_offer(QuestBoard.data(id), [2, 3, 4, 5]))
		_check(hidden.is_empty(), "새 이야기: 영입 쪽지에는 넷이 안 걸림")


## 전투만 무겁다 → -- battles 로 따로 (느린 묶음은 나란히)
func _battles() -> void:
	print("[런의 파티로 끝까지 · 조심스러운 손]")
	var order: Array = DAY.keys()
	for named: String in order:
		var wins: int = 0
		var seconds: float = 0.0
		var fallen: int = 0
		for seed_value in 10:
			var run: RunState = _run_at(int(DAY[named]), order.slice(0, order.find(named)))
			var party: Array = run.hunter_list.map(func(h: Dictionary) -> String: return String(h.id)).slice(-2)
			run.party_pick.assign(party)
			var asks: Array = []
			var night: NightMapLogic = _night(run, asks)
			run.carried_blood = 6
			_fight(night, String(SITE[named]))
			var encounter: EncounterData = run.night_encounter(asks[0])
			var logic: DarkBattleLogic = run.dark_battle(encounter, seed_value + 1)
			logic.ai_policy = DarkTypes.Policy.CAREFUL
			logic.run_to_end(600.0)
			wins += 1 if logic.get_result() == BattleOutcome.Result.VICTORY else 0
			seconds += logic.time
			fallen += logic.get_injured_companions().size()
			if seed_value == 0:
				print("       파티 ", encounter.party.map(func(u: UnitData) -> String: return u.display_name), " 레벨 ", encounter.party_levels, " 적 레벨 ", encounter.enemy_level)
		_check(wins >= (8 if named == "h_kas" else 9), "%s: %d / 10판 · 한 판 %.0f초 · 쓰러진 동료 합 %d" % [named, wins, seconds / 10.0, fallen])


## 3 ~ 7일 밤 경험치 2배 (C-284) · 손님이 레벨이 올라도 레벨업 줄이 안 깨짐
func _early_exp() -> void:
	print("[날짜와 경험치]")
	var ask: Dictionary = {"enemies": ["wolf"], "enemy_level": 3, "initiative": 0}
	var got: Array = []
	for day: int in [1, 5, 9, 12]:
		var at: RunState = _run_at(day)
		var fight: DarkBattleLogic = at.battle_of(at.night_encounter(ask))
		for u: BattleUnit in fight.units:
			if u.team == BattleUnit.Team.ENEMY:
				u.hp = 0
		fight.step()
		got.append(fight.get_reward_exp())
	_check(int(got[0]) > 0 and got.all(func(n: int) -> bool: return n == int(got[0])), "같은 적 · 같은 레벨이면 1 · 5 · 9 · 12일 밤 경험치가 같음 %s" % [got])
	var run: RunState = _run_at(4, ["h_kas"])
	var asks: Array = []
	_fight(_night(run, asks), String(SITE["h_sera"]))
	var encounter: EncounterData = run.night_encounter(asks[0])
	var logic: DarkBattleLogic = run.dark_battle(encounter, 3)
	logic.ai_policy = DarkTypes.Policy.CAREFUL
	logic.run_to_end(600.0)
	for id: String in ["lord", GuestIds.RESCUE]:
		run.exp[id] = 9999
	var lines: PackedStringArray = run.battle_done_lines(logic, encounter)
	_check(logic.get_result() == BattleOutcome.Result.VICTORY and run.last_level_ups.has(GuestIds.RESCUE) and not lines.is_empty(), "손님이 레벨이 올라도 레벨업 줄이 나옴 %s" % [lines])
