class_name GimmickLamp
extends DarkGimmick
## 베르톨트 케일의 성문 등 (C-260 5장 결전 3판). 빛 다섯 칸이 무대를 거의 덮고, 본모습도 드러남. 장막 · 불씨 삼키기로 안 꺼짐.
## 동료의 이름을 부르면 (동료마다 한 번) 미라벨이 약속을 외치고 한 칸 줄어듦. 못 온 동료 · 쓰러진 동료는 남작의 HP가 줄 때 성문 밖에서 목소리로.
## 약속은 한 번에 하나씩 (lamp_call_gap), 외칠 때마다 남작이 한마디로 받고 큰 기술을 모음. 등을 빼앗기면 등 기름을 던져 불을 지름 (둘째 단계).
## 두 칸 이하 또는 HP 25%면 등이 흔들리고, 그때 남작을 낚아채면 등을 빼앗음 → 빛이 꺼지고 남작은 무방비.

## 그 동료에게 한 약속 (12일 저녁 식탁의 말과 짝, BaronPlan.SUPPER)
const VOWS: Dictionary = {
	"h_bram": "다시는 혼자 숲에 두지 않겠다.",
	"h_brann": "나는 내 사람을 미끼로 쓰지 않는다.",
	"h_kas": "빚으로 묶지 않겠다. 떠나도 좋다.",
	"h_sera": "여기선 아무도 값으로 세지 않는다.",
	"h_elin": "데리러 가자. 산 사람부터, 하나도 안 두고.",
}
const NAMES: Dictionary = {"h_bram": "하겐", "h_brann": "브란", "h_kas": "카스", "h_sera": "세라", "h_elin": "엘린"}
## 약속을 못 맺은 동료 (길드에서 온 사람)를 부를 때
const PLAIN_VOW: String = "같이 가자."

## 약속마다 남작이 받는 말 (순서대로, 대사는 story 담당)
const ANSWERS: PackedStringArray = ["약속? 저는 선금만 받습니다.", "바람에도 안 꺼지는 등이오. 말로 꺼지겠소?", "…이상하군. 기름은 가득한데.", "내 이름은 7년 동안 아무도 안 불렀소.", "그만. 그만 부르시오. 어두워지잖소."]
const LAST_WORDS: String = "기름은 아직 남았소. 그 성이 타던 냄새, 기억나시오?"

## 다음 약속까지 · 남작이 되받기까지 (-1 = 없음) · 다음 기름까지 · 날아오는 기름 {pos, left}
var _gap: float = 0.0
var _answer: float = -1.0
var _oil: float = 0.0
var oil: Dictionary = {}
var steps: int = 5
var taken: bool = false
var shaking: bool = false
var walking: bool = false
## 약속을 이미 외친 동료 (id)
var kept: PackedStringArray = []
## 함께 나오지 못한 동료 (id, 서약한 다섯 중) · 10일 밤에 사연을 들어 준 동료 (약속이 두 칸)
var absent: PackedStringArray = []
var bond: String = ""
var _voices: int = 0
var _pace: float = 60.0


func setup(encounter: EncounterData) -> void:
	absent = encounter.absent
	bond = encounter.bond
	steps = rules.lamp_radius.size() - 1


## 유닛 → 동료 id: 런의 동료는 hunter id라 이름으로도 찾음
static func named(unit: DarkUnit) -> String:
	if VOWS.has(unit.data.id):
		return unit.data.id
	return String(NAMES.find_key(unit.data.display_name)) if NAMES.values().has(unit.data.display_name) else unit.data.id


func hint() -> String:
	if taken:
		return "남작이 등 기름을 던집니다! 불길 밖으로 나온 남작을 낚아채세요"
	if shaking:
		return "등이 흔들립니다! 남작을 낚아채 등을 빼앗으세요"
	if _gap > 0.0:
		return "남작이 약속을 되받아칩니다 · 다음 이름까지 %d초 (남은 빛 %d칸)" % [ceili(_gap), steps]
	return "성문 등 · 본모습도 드러납니다. 동료의 이름을 부르면 빛이 줄어듭니다 (남은 빛 %d칸)" % steps


func add_lights(out: Array[Dictionary]) -> void:
	if not taken and steps > 0 and boss.on_stage():
		out.append({"kind": DarkTypes.Light.GATE, "pos": boss.pos, "radius": rules.lamp_radius[steps], "owner": boss, "index": -1})


func sees_all(unit: DarkUnit) -> bool:
	return not taken and steps > 0 and boss.on_stage() and unit.pos.distance_to(boss.pos) < rules.lamp_radius[steps] and logic.unit_lit(unit)


func douse_block() -> String:
	return "" if taken else "이 불은 삼켜지지 않아요"


func calls_each() -> bool:
	return true


func was_called(unit: DarkUnit) -> bool:
	return kept.has(named(unit))


func called(unit: DarkUnit) -> bool:
	_vow(named(unit))
	return true


func call_wait() -> float:
	return _gap if not taken else 0.0


func call_hint() -> DarkUnit:
	if taken or shaking:
		return null
	for unit in allies():
		if logic.call_block_reason(unit) == "":
			return unit
	return null


## 약속 하나: 외치고 빛이 줄어듦
func _vow(id: String) -> void:
	if kept.has(id):
		return
	kept.append(id)
	said.emit(null, "미라벨: 「%s」" % String(VOWS.get(id, PLAIN_VOW)))
	if taken:
		return
	steps = maxi(steps - (2 if id == bond else 1), 1)
	happened.emit("lamp_dim", boss.pos)
	_gap = rules.lamp_call_gap
	_answer = rules.lamp_answer
	_check_shake()


func _check_shake() -> void:
	if shaking or taken or (steps > rules.lamp_shake_steps and boss.hp_ratio() > rules.lamp_shake_hp):
		return
	shaking = true
	happened.emit("lamp_shake", boss.pos)
	said.emit(boss, "그 힘은… 성과 함께 불탔을 텐데!")


func tick(dt: float) -> void:
	_gap = maxf(_gap - dt, 0.0)
	if not boss.on_stage():
		return
	if taken:
		_burn(dt)
		return
	if _answer > 0.0:
		_answer -= dt
		if _answer <= 0.0:  # 약속 하나에 남작의 한마디 + 큰 기술
			said.emit(boss, ANSWERS[mini(kept.size() - 1, ANSWERS.size() - 1)])
			boss.wind_cd = 0.0
			boss.noticed = true
	while _voices < rules.lamp_voices.size() and boss.hp_ratio() <= rules.lamp_voices[_voices]:
		_voices += 1
		_voice()
	_check_shake()


## 둘째 단계: 가장 가까운 동료 발밑에 등 기름 → 불길 (빛). 남작은 그 불빛 속에 숨으려 함
func _burn(dt: float) -> void:
	boss.speed = _pace * rules.oil_speed
	if not oil.is_empty():
		oil.left = float(oil.left) - dt
		if float(oil.left) <= 0.0:
			logic.temp_lights.append({"kind": DarkTypes.Light.FIRE, "pos": oil.pos, "radius": rules.oil_radius, "life": rules.oil_seconds, "smoke": 0.0})
			for unit in allies():
				if unit.pos.distance_to(oil.pos) < rules.oil_radius:
					logic.damage(unit, maxi(roundi(unit.data.max_hp * rules.oil_hurt), 1), boss, {"cast": true, "menace": true})
			happened.emit("lamp_shake", oil.pos)
			oil = {}
		return
	_oil -= dt
	var foe: DarkUnit = logic.nearest_foe(boss)
	if _oil <= 0.0 and foe != null and can_act(boss):
		_oil = rules.oil_every
		oil = {"pos": foe.pos, "left": rules.oil_warn}


## 성문 밖에서 들리는 목소리: 못 온 동료 먼저, 그다음 쓰러진 동료
func _voice() -> void:
	for id in absent:
		if not kept.has(id):
			said.emit(null, "성문 밖에서 %s의 목소리가 들립니다" % String(NAMES.get(id, "동료")))
			_vow(id)
			return
	for unit in logic.stage_units:
		if unit.is_ally() and unit.hp <= 0 and not unit.escaped and VOWS.has(named(unit)) and not kept.has(named(unit)):
			_vow(named(unit))
			return


func half() -> void:
	walking = true
	if not taken:
		said.emit(boss, "길을 찾는 건 제 특기라고 했지요.")


## HP 절반까지는 제자리에서 등을 들고 섬 (손이 닿는 동료만 침)
func act(unit: DarkUnit, _dt: float) -> bool:
	if unit != boss or walking or taken:
		return false
	var foe: DarkUnit = logic.nearest_foe(unit)
	if foe == null:
		return false
	if unit.pos.distance_to(foe.pos) <= unit.attack_range:
		logic.try_attack(unit, foe)
	return true


func snatched(target: DarkUnit, killed: bool) -> void:
	if target != boss or not shaking or taken:
		return
	taken = true
	_pace = boss.speed
	_oil = rules.lamp_taken_freeze + 0.5
	happened.emit("lamp_out", boss.pos)
	said.emit(null, "미라벨: 「그건 어머니의 힘이었지. 이건 내 것이다.」")
	said.emit(boss, LAST_WORDS)
	if not killed:
		logic.freeze(boss, rules.lamp_taken_freeze)


func soften(victim: DarkUnit, amount: int, _info: Dictionary) -> int:
	if victim == boss and taken:
		return roundi(amount * rules.lamp_taken_mult)
	if bond != "" and kept.has(bond) and victim.is_ally() and named(victim) == bond:  # 10일 밤에 부탁을 들어 준 동료 (C-260)
		return roundi(amount * rules.lamp_bond_guard)
	return amount


func marks() -> Array[Dictionary]:
	if taken and not oil.is_empty():
		return [{"shape": "oil", "pos": oil.pos, "radius": rules.oil_radius, "left": oil.left}]
	if taken or not boss.on_stage():
		return []
	return [{"shape": "lamp", "pos": boss.pos, "unit": boss, "swing": shaking, "steps": steps, "most": rules.lamp_radius.size() - 1}]


func ai() -> bool:
	if taken:
		return false
	if shaking:
		return ai_grab(boss, true)
	var who: DarkUnit = call_hint()
	if who != null and logic.time > 3.0:
		return logic.call_ally(who) == ""
	var lord: BattleUnit = logic.get_lord()
	return lord != null and lord.hp_ratio() > 0.5 and logic.snatch_cd <= 0.0 and logic.dark_foes_none() and ai_grab(boss, true)
