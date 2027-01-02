class_name GimmickWhiteLamp
extends DarkGimmick
## 이졸데의 백야등 (2막 시험판, 백야 요새 마지막 판): 1막 성문 등과 같은 규칙. 단계마다 답이 하나이고, 맞힐 때마다 빛이 한 칸 줄어듦. 저절로는 안 밝아짐.
## 한 칸이면 이졸데가 비틀거리고 (피해 +), 7초 뒤 등을 다시 세 칸으로 치켜듦. HP 절반: 치켜드는 것이 빨라짐.
## HP 셋째마다 답이 바뀜: ① 이름 (한 차례에 한 번씩) ② 투구를 내려 이름이 안 들림 → 등을 든 이졸데를 낚아챔 (되받아침) ③ 빛을 나눠 든 부하를 낚아챔 (사냥 순서면 한꺼번에 셋). ② ③의 이름은 재주와 이어 쓰기만. 열린 틈은 단계가 바뀌어도 끝까지 감.
## 답할 상대가 없으면 (① 부를 동료가 없음 · ③ 부하가 없음) 이졸데의 손이 답 (answer). 그래서 어느 단계도 안 막힘.
## 적을 던지거나 끌어 이졸데에게 부딪히면 언제나 한 칸. 아무 스킬이 없어도 이름과 손만으로 풀림.

var steps: int = 0
var _gap: float = 0.0
## 어두워진 등을 다시 치켜들 때까지 남은 초 (0 = 아직 밝음) · 이번 차례에 이미 부른 동료
var window: float = 0.0
var _asked: Array[DarkUnit] = []
## 지금 단계 (1 이름 · 2 손 · 3 나눠 든 빛) · 들여보낼 기사 · 실에 끌려와 이미 부딪힌 적
var stage: int = 1
var _guard: UnitData = null
var _dragged: DarkUnit = null
## 답이 아닌 손을 짚어 주는 말을 쉬는 초
var _told: float = 0.0


func setup(encounter: EncounterData) -> void:
	steps = rules.white_radius.size() - (2 if encounter.hands.has("lamp_low") else 1)  # 요새 준비 (남쪽)면 한 칸 어둡게 시작


## 부를 수 있는 동료 (재주가 있고 서 있음)
func _names() -> Array[DarkUnit]:
	return allies().filter(func(u: DarkUnit) -> bool: return u.talent != "")


## 지금 등을 어둡게 하는 것 (1 이름 · 2 이졸데의 손 · 3 부하). 그 단계의 상대가 없으면 손
func answer() -> int:
	if (stage == 1 and _names().is_empty()) or (stage == 3 and foes().size() <= 1):
		return 2
	return stage


func begin() -> void:
	logic.kill_fires()
	for unit in foes():
		if unit != boss and _guard == null:
			_guard = unit.data
	logic.bumped.connect(func(other: DarkUnit, _way: Vector2, _count: int) -> void:
		if other == boss and window <= 0.0:
			said.emit(null, "날아온 적에 맞아 백야등이 흔들립니다")
			_dim())


## 빛이 한 칸 줄어듦. 한 칸 이하가 되면 잠깐 이졸데의 틈
func _dim() -> void:
	steps = maxi(steps - 1, 0)
	happened.emit("lamp_dim", boss.pos)
	if steps <= 1 and window <= 0.0:
		window = (rules.white_window_half if is_half else rules.white_window) - rules.light_window * (logic.fort_light - 1)
		happened.emit("open", boss.pos)


## 다음 단계로: 등을 다시 치켜들고 기사를 부름
func _next_stage() -> void:
	stage += 1
	steps = maxi(steps, rules.white_back)
	window = 0.0
	_asked.clear()
	_gap = 1.0
	if stage == 2:
		logic.refill_calls()
	for unit in allies():  # 새 단계: ★4의 이름도 다시 부를 수 있음
		unit.call_rest = 0.0
	said.emit(boss, "투구를 내려라. 이름은 듣지 않는다." if stage == 2 else "빛을 나눠 들어라. 하나도 놓치지 마라!")
	happened.emit("lamp", boss.pos)
	if _guard != null:
		for i in rules.white_guards[mini(stage - 2, rules.white_guards.size() - 1)]:
			bring(_guard, Vector2(logic.dark.stage_width - 40.0, 160.0 + 200.0 * i), rules.white_guard_hp)


func snatched(target: DarkUnit, _killed: bool) -> void:
	if window > 0.0 or steps <= 1 or not boss.on_stage():
		return
	if target == boss and answer() == 2:  # 등을 든 손을 잡음: 맞는 값이 커서 두 칸
		steps -= 1
		_dim()
	elif target == boss and _told <= 0.0:
		_told = 6.0
		said.emit(null, "등이 흔들리지 않습니다. " + ("이름을 불러야 합니다" if stage == 1 else "빛은 부하들이 나눠 들고 있습니다"))
	elif target != boss and stage == 3:
		_dim()


## 실에 끌려온 적이 이졸데에게 부딪힘 (한 번 걸 때마다 한 번)
func _tick_drag() -> void:
	if logic.string_unit == null:
		_dragged = null
	elif logic.string_unit != _dragged and window <= 0.0 and logic.string_unit.pos.distance_to(boss.pos) <= rules.door_hit:
		_dragged = logic.string_unit
		said.emit(null, "끌려온 적에 부딪혀 백야등이 흔들립니다")
		_dim()


func stilled() -> bool:
	if window <= 0.0:
		_dim()
	said.emit(null, "먼 땅의 등에 붉은 갓이 내려오자 백야등도 한 칸 흔들립니다")
	return true


func still_waste() -> String:
	return "백야등이 이미 어두워요" if window > 0.0 else ""


## 백야등의 빛은 안개로 못 가림
func outshines(unit: DarkUnit) -> bool:
	return unit == boss and steps > 1


func tick(dt: float) -> void:
	_gap = maxf(_gap - dt, 0.0)
	_told = maxf(_told - dt, 0.0)
	if not _asked.is_empty() and _names().all(func(u: DarkUnit) -> bool: return _asked.has(u)):  # 아직 안 부른 동료가 쓰러졌으면 처음부터 다시
		_asked.clear()
	if boss.on_stage():
		if window <= 0.0 and stage <= rules.white_stages.size() and boss.hp_ratio() <= rules.white_stages[stage - 1]:
			_next_stage()
		_tick_drag()
	if window > 0.0:
		window = maxf(window - dt, 0.0)
		if window <= 0.0 and boss.on_stage():  # 이졸데가 등을 다시 치켜듦: 이름도 처음부터
			steps = rules.white_back
			_asked.clear()
			said.emit(boss, "등을 들어라. 이름 따위로는 꺼지지 않는다.")
			happened.emit("lamp", boss.pos)


func add_lights(out: Array[Dictionary]) -> void:
	if boss.on_stage():
		out.append({"kind": DarkTypes.Light.GATE, "pos": boss.pos, "radius": rules.white_radius[steps], "owner": boss, "index": -1})


func sees_all(unit: DarkUnit) -> bool:
	return steps > 1 and boss.on_stage() and unit.pos.distance_to(boss.pos) < rules.white_radius[steps] and logic.unit_lit(unit)


## 이름이 등을 끄는 것은 첫 단계뿐. 그 뒤로는 보통 전투처럼 재주와 이어 쓰기만
func calls_each() -> bool:
	return stage == 1


## 한 차례에 한 번씩. 서 있는 동료를 다 부르면 다시 처음부터
func was_called(unit: DarkUnit) -> bool:
	return _asked.has(unit)


func called(unit: DarkUnit) -> bool:
	if stage > 1:
		return false
	_asked.append(unit)
	if allies().all(func(u: DarkUnit) -> bool: return _asked.has(u) or u.talent == ""):
		_asked.clear()
	_gap = rules.white_gap
	said.emit(null, "미라벨: 「%s!」" % unit.get_display_name())
	_dim()
	return true


## 등이 밝은 동안의 이졸데는 낚아챈 손을 벰
func hits_back(unit: DarkUnit) -> bool:
	return unit == boss and steps > 1


func call_wait() -> float:
	return _gap


func call_hint() -> DarkUnit:
	if window > 0.0 or stage > 1:  # 이미 어두움: 아껴 둠
		return null
	for unit in allies():
		if _gap <= 0.0 and logic.call_block_reason(unit) == "":
			return unit
	return null


func soften(victim: DarkUnit, amount: int, _info: Dictionary) -> int:
	return roundi(amount * rules.white_weak) if victim == boss and steps <= 1 else amount


func casts(unit: DarkUnit) -> bool:
	return unit != boss


func counts_lit(unit: DarkUnit) -> bool:
	return unit != boss


func half() -> void:
	said.emit(boss, "이 마을은 밤째로 없앤다고 했다!")


func douse_block() -> String:
	return ["백야등은 이름을 불러야 어두워져요", "백야등은 이졸데의 손을 낚아채야 어두워져요", "백야등은 빛을 나눠 든 부하를 낚아채야 어두워져요"][answer() - 1]


func hint() -> String:
	if steps <= 1:
		return "지금! 이졸데를 낚아채세요 (%d초 · 피해 ×%s)" % [ceili(window), BattleOutcome.sec(rules.white_weak)]
	match answer():
		2:
			var why: String = {1: "① 손 · 부를 동료가 없습니다. ", 3: "③ 손 · 빛을 나눠 들 부하가 없습니다. "}.get(stage, "② 손 · ")
			return why + "등을 든 이졸데를 낚아채세요 (되받아침 · 남은 빛 %d칸)" % steps
		3:
			return "③ 부하 · 빛을 나눠 든 부하를 낚아채세요 (남은 빛 %d칸)" % steps
	return "① 이름 · 동료를 차례로 부르세요 (남은 빛 %d칸%s)" % [steps, " · 다음 이름까지 %d초" % ceili(_gap) if _gap > 0.0 else ""]


func marks() -> Array[Dictionary]:
	return [{"shape": "white_lamp", "pos": boss.pos, "unit": boss, "swing": steps <= 1, "steps": steps, "most": rules.white_radius.size() - 1}] if boss.on_stage() else []


func ai() -> bool:
	if steps <= 1 and ai_grab(boss, logic.get_lord().hp_ratio() > 0.3):
		return true
	if window <= 0.0 and ai_toss(boss.pos):
		return true
	if window <= 0.0 and answer() == 3:
		for unit in foes():
			if unit != boss and ai_grab(unit, logic.get_lord().hp_ratio() > 0.5):
				return true
	if window <= 0.0 and answer() == 2 and logic.get_lord().hp_ratio() > 0.35 and logic.lord_exposed <= 0.0 and ai_grab(boss, true):
		return true
	var who: DarkUnit = call_hint()
	return who != null and logic.time > 2.0 and logic.call_ally(who) == ""
