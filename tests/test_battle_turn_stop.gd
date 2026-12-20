extends SceneTree
## 영주 차례 멈춤 (C-164): 기다림 상태 · 영주 행동 API · 기다리기 · 순서 띠 미리보기. 화면 없이 로직만.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_battle_turn_stop.gd

const P := BattleUnit.Team.PLAYER
const E := BattleUnit.Team.ENEMY

var _failures: int = 0


func _init() -> void:
	_run("설정 끔 = 실시간 그대로 · 켬 + 매 차례 기본 공격 = 끔 + 카드 안 씀 (같은 시드)", _test_same_results)
	_run("[자동] 켬 = 멈추지 않음 (설정과 상관없이 같은 결과)", _test_auto_same)
	_run("차례 동안 시간 · 대기 · HP가 안 변함", _test_frozen)
	_run("카드는 차례에만 · 무게 0 카드는 차례 유지 · 무게 1↑ = 차례 끝", _test_cards)
	_run("차례를 안 끝내는 것: 제압 · 아이템 · 표적 · 명령", _test_free_actions)
	_run("기다리기: 다음 차례 박자 절반 뒤 · 받는 피해 −20%", _test_wait)
	_run("기절 중엔 차례가 안 옴 · 칠 적이 없으면 안 멈춤", _test_stun_and_empty)
	_run("차례 중 [자동]을 켜면 그 자리에서 풀림", _test_auto_releases)
	_run("순서 띠: 첫 칸 = 실제로 다음에 행동한 캐릭터 (20판) · 예고 · 미리보기", _test_preview)
	print("")
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)


func _run(test_name: String, test: Callable) -> void:
	print("[%s]" % test_name)
	test.call()


func _check(cond: bool, label: String) -> void:
	if cond:
		print("  ok   ", label)
	else:
		_failures += 1
		print("  FAIL ", label)


func _rules() -> BattleRules:
	var r := BattleRules.new()
	r.damage_variance = 0.0
	r.crit_chance = 0.0
	r.enemy_damage_mult = 1.0
	r.enemy_hp_mult = 1.0
	r.start_jitter = 0.0
	return r


func _skill(props: Dictionary = {}) -> SkillData:
	var s := SkillData.new()
	s.display_name = String(props.get("display_name", "기술"))
	s.id = String(props.get("id", s.display_name))
	s.usable_row = BattleTypes.Row.ANY
	for key: String in props:
		if not key in ["effect", "effect_value", "effect_seconds", "display_name", "id"]:
			s.set(key, props[key])
	if props.has("effect"):
		var e := SkillEffect.make(props.effect, int(props.get("effect_value", 0)), props.get("effect_seconds", 2.5))
		var list: Array[SkillEffect] = [e]
		s.effects = list
	return s


func _data(unit_name: String, hp: int, atk: int, props: Dictionary = {}) -> UnitData:
	var d := UnitData.new()
	d.display_name = unit_name
	d.id = unit_name
	d.max_hp = hp
	d.attack = atk
	d.beat = 2.0
	d.basic_attack = _skill({"display_name": "공격", "is_basic_attack": true, "usable_row": BattleTypes.Row.FRONT})
	for key: String in props:
		d.set(key, props[key])
	return d


func _encounter(i: int) -> EncounterData:
	return load("res://data/encounters/stage1_%02d.tres" % i)


## 끝까지: turn_stop이면 매 차례 기본 공격. 제압이 생기면 제압 (양쪽 같게). 결과 한 줄: 끝난 초 · 유닛 HP들
func _fight(logic: BattleLogic) -> String:
	var guard: int = 0
	while not logic.is_over() and guard < 20000:
		guard += 1
		logic.step()
		if logic.awaiting_lord:
			logic.lord_attack()
		if logic.auto_lord == false and logic.auto_stop_reason != "":
			logic.auto_stop_reason = ""
			logic.auto_lord = true
	var hps: PackedStringArray = []
	for u in logic.units:
		hps.append(str(u.hp))
	return "%.1f:%s" % [logic.time, ",".join(hps)]


# ── 테스트 ────────────────────────────────────────────

func _test_same_results() -> void:
	var same: int = 0
	var total: int = 0
	var diff: PackedStringArray = []
	var turns: Array[int] = [0]  # 람다는 값을 복사해 잡으므로 배열로
	for i in range(1, 11):
		for seed_value in 3:
			var realtime := BattleLogic.from_encounter(_encounter(i))
			realtime.rng.seed = seed_value
			var a: String = _fight(realtime)
			var stopped := BattleLogic.from_encounter(_encounter(i))
			stopped.rng.seed = seed_value
			stopped.turn_stop = true
			stopped.lord_turn.connect(func() -> void: turns[0] += 1)
			var b: String = _fight(stopped)
			total += 1
			if a == b:
				same += 1
			else:
				diff.append("%d:%d %s ≠ %s" % [i, seed_value, a, b])
	_check(diff.is_empty(), "밤별 전투 10개 × 시드 3: %d / %d 같음 %s" % [same, total, " · ".join(diff)])
	_check(turns[0] > 30, "영주 차례가 실제로 옴 (%d번)" % turns[0])


func _test_auto_same() -> void:
	var diff: PackedStringArray = []
	for i in [3, 6, 9]:
		var a := BattleLogic.from_encounter(_encounter(i))
		a.rng.seed = 7
		a.auto_lord = true
		var b := BattleLogic.from_encounter(_encounter(i))
		b.rng.seed = 7
		b.auto_lord = true
		b.turn_stop = true
		var ra: String = _fight(a)
		var rb: String = _fight(b)
		if ra != rb or b.awaiting_lord:
			diff.append("%d: %s ≠ %s" % [i, ra, rb])
	_check(diff.is_empty(), "[자동] 켬: 설정 켬 · 끔 결과 같음 %s" % " · ".join(diff))


## 영주 앞줄 · 늑대 앞줄. 차례가 올 때까지 돌림
func _turn_setup(extra: Array[BattleUnit] = []) -> Array:
	var cut := _skill({"display_name": "흡혈 베기", "id": "drain_cut", "power": 1.0, "weight": 2, "cooldown_sec": 6.0, "reach": BattleTypes.Reach.MELEE})
	var frenzy := _skill({"display_name": "광란", "id": "frenzy", "weight": 0, "cooldown_sec": 6.0, "target": BattleTypes.Target.SELF, "effect": BattleTypes.Effect.ATK_UP, "effect_value": 10, "effect_seconds": 5.0})
	var lord_data := _data("영주", 500, 20, {"is_lord": true})
	lord_data.skills = [cut, frenzy] as Array[SkillData]
	var lord := BattleUnit.new(lord_data, P, 0)
	var wolf := BattleUnit.new(_data("늑대", 900, 30), E, 0)
	var list: Array[BattleUnit] = [lord, wolf]
	list.append_array(extra)
	var logic := BattleLogic.new(list, _rules())
	logic.rng.seed = 3
	logic.turn_stop = true
	var guard: int = 0
	while not logic.awaiting_lord and guard < 200:
		guard += 1
		logic.step()
	return [logic, lord, wolf, cut, frenzy]


func _test_frozen() -> void:
	var s: Array = _turn_setup()
	var logic: BattleLogic = s[0]
	var lord: BattleUnit = s[1]
	var wolf: BattleUnit = s[2]
	_check(logic.awaiting_lord and logic.lord_turn_open(), "영주 박자 시계 0 → 영주 차례 (%.1f초)" % logic.time)
	var t: float = logic.time
	var hp: Array[int] = [lord.hp, wolf.hp]
	var wolf_timer: float = wolf.beat_timer
	var cds: Dictionary = lord.cooldowns.duplicate()
	for i in 100:
		logic.step()
	_check(is_equal_approx(logic.time, t) and is_equal_approx(wolf.beat_timer, wolf_timer) and lord.cooldowns == cds and [lord.hp, wolf.hp] == hp,
		"step() 100번에도 시간 · 박자 · 대기 · HP 그대로")
	_check(logic.lord_attack(), "공격 → 차례 끝")
	_check(not logic.awaiting_lord and wolf.hp < hp[1], "늑대가 맞음 (%d → %d)" % [hp[1], wolf.hp])
	_check(not logic.lord_attack(), "차례 밖 공격은 안 됨")


func _test_cards() -> void:
	var s: Array = _turn_setup()
	var logic: BattleLogic = s[0]
	var lord: BattleUnit = s[1]
	var cut: SkillData = s[3]
	var frenzy: SkillData = s[4]
	lord.cooldowns.clear()
	logic.lord_attack()
	_check(logic.card_block_reason(cut) == BattleLogic.NOT_YOUR_TURN and not logic.use_card(cut), "차례 밖: 카드 못 씀 (「차례 아님」)")
	var guard: int = 0
	while not logic.awaiting_lord and guard < 200:
		guard += 1
		logic.step()
	lord.cooldowns.clear()
	_check(logic.use_card(frenzy) and logic.awaiting_lord, "무게 0 카드 (광란) 뒤 여전히 차례")
	_check(logic.use_card(cut) and not logic.awaiting_lord, "무게 2 카드 → 차례 끝")
	_check(is_equal_approx(lord.beat_timer, lord.data.beat * 2), "다음 차례 = 박자 × 무게 (%.1f초)" % lord.beat_timer)


func _test_free_actions() -> void:
	var s: Array = _turn_setup()
	var logic: BattleLogic = s[0]
	var wolf: BattleUnit = s[2]
	var potion := ItemData.new()
	potion.id = "potion"
	potion.display_name = "물약"
	potion.heal = 10
	potion.battle_ready = true
	logic.add_item(potion, 2)
	_check(logic.use_item(potion) and logic.awaiting_lord, "아이템 → 차례 그대로")
	logic.set_focus(wolf)
	_check(logic.awaiting_lord and logic.focus_target == wolf, "표적 → 차례 그대로")
	logic.set_command(BattleTypes.Stance.PROTECT)
	_check(logic.awaiting_lord, "전체 명령 → 차례 그대로")


func _test_wait() -> void:
	var s: Array = _turn_setup()
	var logic: BattleLogic = s[0]
	var lord: BattleUnit = s[1]
	var wolf: BattleUnit = s[2]
	var t: float = logic.time
	_check(logic.lord_wait() and not logic.awaiting_lord and lord.wait_guard, "기다리기 → 차례 끝 · 피해 감소 켬")
	var guard: int = 0
	var hp_before: int = lord.hp
	var hits: Array[int] = []
	logic.hit.connect(func(_a: BattleUnit, v: BattleUnit, amount: int, _i: Dictionary) -> void:
		if v == lord:
			hits.append(amount))
	while not logic.awaiting_lord and guard < 200:
		guard += 1
		logic.step()
		if wolf.beat_timer > 0.0 and lord.hp == hp_before and guard > 2:
			wolf.beat_timer = minf(wolf.beat_timer, 0.05)  # 기다리는 동안 늑대가 한 번 치게
	_check(is_equal_approx(logic.time - t, lord.data.beat * 0.5), "다음 차례가 박자 절반 뒤 (%.1f초 → %.1f초)" % [t, logic.time])
	_check(not hits.is_empty() and hits[0] == roundi(30 * 0.8), "그 사이 받은 피해 −20%% (%s, 그냥 맞으면 30)" % str(hits))
	_check(not lord.wait_guard, "다음 차례가 오면 피해 감소 끝")


func _test_stun_and_empty() -> void:
	var s: Array = _turn_setup()
	var logic: BattleLogic = s[0]
	var lord: BattleUnit = s[1]
	var wolf: BattleUnit = s[2]
	logic.lord_attack()
	lord.add_status(BattleTypes.Status.STUN, 5.0)
	var turned: bool = false
	for i in 40:
		logic.step()
		turned = turned or logic.awaiting_lord
	_check(not turned, "기절 4초 동안 차례가 안 옴")
	lord.remove_status(BattleTypes.Status.STUN)
	var guard: int = 0
	while not logic.awaiting_lord and guard < 100:
		guard += 1
		logic.step()
	_check(logic.awaiting_lord, "기절이 풀리면 차례")
	# 차례 중 적이 사라짐 (웨이브 사이 등): 다음 step()에서 풀림
	var next_wave: Array[UnitData] = [_data("늑대2", 900, 30)]
	logic.add_wave(next_wave, PackedInt32Array([0]))
	wolf.hp = 0
	wolf.leave_field()
	logic.step()
	_check(not logic.awaiting_lord and not logic.is_over(), "칠 적이 없어지면 (웨이브 사이) 멈춤이 풀림")


func _test_auto_releases() -> void:
	var s: Array = _turn_setup()
	var logic: BattleLogic = s[0]
	var wolf: BattleUnit = s[2]
	var hp: int = wolf.hp
	logic.auto_lord = true
	_check(not logic.lord_turn_open(), "[자동]을 켜면 차례가 열려 있지 않음")
	logic.step()
	_check(not logic.awaiting_lord and wolf.hp < hp, "다음 step()에서 기본 공격 하고 풀림")
	logic.turn_stop = false
	logic.auto_lord = false
	logic.run_for(10.0)
	_check(not logic.awaiting_lord, "설정 끔: 안 멈춤")


## 각 유닛이 마지막으로 행동한 시각 (_act · 예고 바 쏘기에서 바뀜)
func _acted(logic: BattleLogic) -> Dictionary:
	var d: Dictionary = {}
	for u in logic.units:
		d[u] = u.acted_at
	return d


func _test_preview() -> void:
	var matched: int = 0
	var tried: int = 0
	var notes: PackedStringArray = []
	for n in 20:
		var logic := BattleLogic.from_encounter(_encounter(3 + n % 8))
		logic.rng.seed = n
		logic.turn_stop = true
		var guard: int = 0
		while not logic.awaiting_lord and not logic.is_over() and guard < 2000:
			guard += 1
			logic.step()
		if logic.is_over():
			continue
		var first: Array[Dictionary] = logic.order_preview()
		var lord_first: bool = not first.is_empty() and first[0].unit == logic.get_lord() and is_equal_approx(float(first[0].at_sec), 0.0)
		logic.lord_attack()
		var plan: Array[Dictionary] = logic.order_preview()
		var before: Dictionary = _acted(logic)
		var t0: float = logic.time
		var acted: Array[BattleUnit] = []
		guard = 0
		while acted.is_empty() and not logic.is_over() and guard < 200:
			guard += 1
			logic.step()
			for u: BattleUnit in before:
				if u.acted_at != before[u]:
					acted.append(u)
			if logic.awaiting_lord and acted.is_empty():
				acted.append(logic.get_lord())
		tried += 1
		var ok: bool = lord_first and not plan.is_empty() and acted.has(plan[0].unit) and is_equal_approx(float(plan[0].at_sec), logic.time - t0)
		if ok:
			matched += 1
		else:
			notes.append("%d: 띠 %s %.1f초 · 실제 %s %.1f초" % [n, plan[0].unit.get_display_name() if not plan.is_empty() else "-", float(plan[0].at_sec) if not plan.is_empty() else -1.0,
				",".join(acted.map(func(u: BattleUnit) -> String: return u.get_display_name())), logic.time - t0])
	_check(tried >= 18 and matched == tried, "차례 때 첫 칸 = 영주, 공격 뒤 첫 칸 = 다음에 행동한 캐릭터 · 시각: %d / %d %s" % [matched, tried, " · ".join(notes)])

	# 예고 · 미리보기: 무게 · 늦추기 · 예고 늦추기
	var s: Array = _turn_setup()
	var logic2: BattleLogic = s[0]
	var lord: BattleUnit = s[1]
	var wolf: BattleUnit = s[2]
	var cut: SkillData = s[3]
	var slam := _skill({"display_name": "대지 강타", "power": 2.0, "weight": 2})
	wolf.cast_skill = slam
	wolf.cast_target = lord
	wolf.cast_total = 2.0
	wolf.cast_left = 1.5
	var plan2: Array[Dictionary] = logic2.order_preview()
	var cast_entry: Dictionary = {}
	for e in plan2:
		if e.unit == wolf and e.cast_skill != null:
			cast_entry = e
	_check(plan2.size() == 8 and plan2[0].unit == lord, "띠 8칸 · 첫 칸 영주 (차례)")
	# 늑대는 영주 뒤 순서라 멈춘 계산에서 한 번 더 줄어듦: 1.5 − 0.1
	_check(not cast_entry.is_empty() and cast_entry.cast_skill == slam and cast_entry.cast_target == lord and is_equal_approx(float(cast_entry.at_sec), 1.4),
		"예고 중인 적 = 예고가 끝나는 자리에 기술 이름 + 대상 (1.4초)")
	var after_basic: Array[Dictionary] = logic2.preview_after(lord.data.basic_attack)
	var after_cut: Array[Dictionary] = logic2.preview_after(cut)
	_check(_lord_at(after_cut) > _lord_at(after_basic) and is_equal_approx(_lord_at(after_basic), 2.0) and is_equal_approx(_lord_at(after_cut), 4.0),
		"미리보기: 기본 공격 뒤 다음 차례 2초 · 무게 2 카드 뒤 4초")
	var chain := _skill({"display_name": "피의 사슬", "id": "blood_chain", "power": 0.5, "weight": 1, "reach": BattleTypes.Reach.RANGED, "effect": BattleTypes.Effect.CAST_DELAY, "effect_value": 2})
	var chained: Array[Dictionary] = logic2.preview_after(chain, wolf)
	var moved: float = -1.0
	for e in chained:
		if e.unit == wolf and e.cast_skill != null:
			moved = float(e.at_sec)
	_check(is_equal_approx(moved, 3.4), "피의 사슬 미리보기: 예고가 2초 밀림 (1.4 → %.1f초)" % moved)
	_check(is_equal_approx(_lord_at(logic2.preview_wait()), 1.0), "기다리기 미리보기: 다음 차례 1초 뒤")
	_check(is_equal_approx(wolf.cast_left, 1.5) and logic2.awaiting_lord, "미리보기는 로직 값을 안 바꿈")


## 띠에서 영주가 처음 나오는 시각
func _lord_at(plan: Array[Dictionary]) -> float:
	for e in plan:
		if e.unit.data.is_lord:
			return float(e.at_sec)
	return -1.0
