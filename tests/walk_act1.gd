extends SceneTree
## 1막 밤 지도 자동 걷기 (C-325): 3 ~ 12일 밤을 이어서 걸으며 열린 자리 · 막힌 자리 · 전투 핀 · 그날의 메인 자리에 닿는지를 셈.
## 전투는 모두 이긴 것으로 침 (난이도는 안 잼). 하룻밤 전투는 FIGHTS번까지, 05시 전에 돌아옴.
## 실행: Godot --headless --path . --script res://tests/walk_act1.gd [-- 시드 수]

const FIGHTS: int = 10
const MAIN: Dictionary = {3: "e_t4", 4: "w_t6", 5: "e_t5", 6: "", 9: "s_t4", 10: "n_t4", 11: "e_t17", 12: "e_t23"}
const REALMS: Array[String] = ["west", "east", "south", "north"]
var _failures: int = 0
var _sum: Dictionary = {}


func _init() -> void:
	var seeds: int = 5
	for a: String in OS.get_cmdline_user_args():
		if a.is_valid_int():
			seeds = int(a)
	for s in seeds:
		_walk(s + 1)
	print("\n%d판 평균 (밤 | 열린 자리 | 전투 핀 처음 → 끝 | 전투 | 채집 · 이벤트 | 쓴 시간(분) | 메인 도착(분))" % seeds)
	for day: int in _sum:
		var r: Array = _sum[day]
		print("%2d일 | %5.1f | %4.1f → %4.1f | %4.1f | %4.1f | %4.0f | %s" % [day, r[0] / seeds, r[1] / seeds, r[2] / seeds, r[3] / seeds, r[4] / seeds, r[5] / seeds, "%4.0f" % (r[6] / seeds) if String(MAIN.get(day, "")) != "" else "-"])
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)


func _bad(text: String) -> void:
	_failures += 1
	print("  FAIL ", text)


func _start(run_seed: int) -> RunState:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = run_seed
	run.start()
	run.opening.skip()
	run.field_flags["slain:w_t5"] = true
	run.prologue = false
	run.night_index = 2
	run.territory.buildings.append({"uid": 9902, "id": "hunters_guild", "pos": Vector2i(0, 0), "days_left": 0, "level": 1, "assigned": "", "build_min": 0})
	for named: String in ["h_brann", "h_bram"]:
		var d: RescueData = RescueData.of(named)
		run.add_hunter(d.join_star, d.job, d.display_name, named)
	for k in range(1, 6):
		run.field_flags["seen:w_t%d" % k] = true
	run.rescue_log.oath_scenes.clear()
	return run


func _walk(run_seed: int) -> void:
	seed(run_seed)
	var run: RunState = _start(run_seed)
	for day in range(3, 13):
		run.night_index = day - 1
		if day in [7, 8]:
			continue
		if day == 10:
			BaronPlan.pick_prep(run, "bond:h_kas")
		if day >= 9:
			run.field_flags["vanguard"] = "won"
		run.deploy_site = "castle"
		if day >= 11:  # 바르그가 내려온 뒤: 방앗간 마을에서 출발
			run.set_deploy("e_t14")
			if run.deploy_site != "e_t14":
				_bad("시드 %d · %d일: 방앗간 마을에서 출발 못 함" % [run_seed, day])
		run.levels["lord"] = mini(day + 1, 10)
		run.departed = true
		run.night_done = false
		run.injured.clear()
		var night: NightMapLogic = run.make_night_map()
		night.instant_no_ask = false
		night.recruited.connect(run.rescue_log.on_rescued)
		_night(run, night, day, run_seed)
		night.site = night.home_site
		run.end_night_map(night)


func _open_sites(night: NightMapLogic) -> Array[String]:
	var out: Array[String] = []
	for s: Dictionary in night.map.sites:
		if night.site_open(String(s.id)):
			out.append(String(s.id))
	return out


func _battle_pins(night: NightMapLogic) -> int:
	return night.pins.keys().filter(func(at: String) -> bool: return night.site_open(at) and night.is_battle_pin(night.pin_at(at))).size()


## 길을 따라 한 칸씩. 도착할 때마다 거기 일을 끝냄
func _go(night: NightMapLogic, to: String, st: Dictionary) -> void:
	for step in 40:
		if night.site == to or night.returned:
			return
		var path: Array = night.route(night.site, to).path
		if path.size() < 2 or night.move_to(String(path[1])) == "":
			return
		_work(night, st)


func _work(night: NightMapLogic, st: Dictionary) -> void:
	for turn in 12:
		if night.returned:
			return
		if night.is_waiting_battle():
			st.fights = int(st.fights) + 1
			night.fight.resolve_battle(BattleOutcome.Result.VICTORY)
			continue
		night.story_pending = ""
		var pick: String = ""
		for o: Dictionary in night.site_work.pin_options():
			if bool(o.get("enabled", true)) and not String(o.id) in ["pass", "leave", "surrender", "end_night", "home", "sleep"] and not String(o.id).begins_with("rest"):
				pick = String(o.id)
				break
		if pick == "" or night.site_work.act(pick) == "":
			return
		if not night.is_waiting_battle():
			st.acts = int(st.acts) + 1


func _night(run: RunState, night: NightMapLogic, day: int, run_seed: int) -> void:
	var open: Array[String] = _open_sites(night)
	var lost: Array[String] = []
	for at: String in open:
		if not at.begins_with("castle") and int(night.route(night.home_site, at).minutes) < 0:
			lost.append(at)
	for at: String in night.pins:
		if not night.site_open(at) and not (at == night.baron_site() and String(night.pins[at].kind) == "baron"):  # 남작군 깃발만 원 밖에서도 보임 (rivals.md 2-1장)
			_bad("시드 %d · %d일: 닫힌 땅 %s에 핀 (%s)" % [run_seed, day, at, night.pins[at].kind])
	var goal: String = run.quests.main_site(night.flags)
	if goal != "" and not night.site_open(goal):
		_bad("시드 %d · %d일: 메인 목표가 닫힌 땅 %s" % [run_seed, day, goal])
	if not lost.is_empty():
		var hidden: Array = lost.filter(func(at: String) -> bool: return not night.hidden_shown(at))
		if hidden.size() < lost.size():
			print("  시드 %d · %d일: 못 닿는 자리 %s" % [run_seed, day, lost.filter(func(at: String) -> bool: return not hidden.has(at))])
	var per: Array = REALMS.map(func(r: String) -> int: return open.filter(func(at: String) -> bool: return night.site_realm(at) == r).size())
	var pins0: int = _battle_pins(night)
	var main: String = String(MAIN.get(day, ""))
	var main_at: int = 0
	var st: Dictionary = {"fights": 0, "acts": 0}
	if main != "":
		if not (night.site_visible(main) or night.site_marked(main)) or night.pin_at(main).is_empty():
			_bad("시드 %d · %d일: 메인 자리 %s가 안 보이거나 핀이 없음" % [run_seed, day, main])
		_go(night, main, st)
		main_at = night.minutes
		if night.site != main and not night.returned:
			_bad("시드 %d · %d일: 메인 자리 %s에 못 감 (지금 %s, %s)" % [run_seed, day, main, night.site, night.move_block_reason(main)])
		elif not night.pin_at(main).is_empty() and night.is_battle_pin(night.pin_at(main)):
			_bad("시드 %d · %d일: 메인 자리 %s를 못 끝냄 (%s)" % [run_seed, day, main, night.site_work.pin_options()])
	var skip: Dictionary = {}
	while not night.returned and int(st.fights) < FIGHTS:
		var best: String = ""
		var least: int = 1 << 20
		for at: String in night.pins:
			if skip.has(at) or at == night.site or night.pin_at(at).is_empty() or not night.site_open(at) or not night.site_visible(at) or String(night.pin_at(at).kind) in ["boss", "core"]:
				continue
			var m: int = int(night.route(night.site, at).minutes)
			if m >= 0 and m < least:
				least = m
				best = at
		if best == "" or night.minutes + least + 60 + night.home_from(best) > night.night_length - 60:
			break
		skip[best] = true
		_go(night, best, st)
	var row: Array = _sum.get_or_add(day, [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	var now: Array = [open.size(), pins0, _battle_pins(night), st.fights, st.acts, night.minutes + night.home_minutes(), main_at]
	for i in 7:
		row[i] += float(now[i])
	print("시드 %d · %2d일: 열린 자리 %3d (서동남북 %s) 전투 핀 %2d → %2d · 전투 %2d · 일 %2d · %d분" % [run_seed, day, now[0], per, now[1], now[2], now[3], now[4], now[5]])
