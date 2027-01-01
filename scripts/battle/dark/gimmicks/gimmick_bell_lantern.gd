class_name GimmickBellLantern
extends GimmickLantern
## 등 훔치기 ② 종소리에 맞춰 걷기 (2막 시험판, 남쪽): 못 끄는 촛불로 온통 환하고, 종이 울리면 잠깐 촛불도 든 성촛대도 꺼짐.
## 영주는 등을 누르고 있는 동안만 걸음. 불이 돌아올 때 기둥 그늘 안이면 안 보이고, 밖이면 들고 걷기 ①처럼 맞음.
## 이기는 조건 · 내려놓기 · 빼앗기기는 GimmickLantern 그대로.

## 종이 울려 꺼져 있는 남은 초 (0 = 환함) · 다음 종까지
var dark_left: float = 0.0
var next_bell: float = 0.0
## 마우스로 누르고 있나
var pressed: bool = false


func begin() -> void:
	super.begin()
	logic.kill_fires()  # 이 무대의 빛은 촛불뿐: 종이 울리면 온통 어두워지게
	next_bell = rules.toll_first
	for at in rules.toll_pillars:
		logic.add_dark_zone(at, rules.toll_shade, 9999.0)


func tick(dt: float) -> void:
	if dark_left > 0.0:
		dark_left = maxf(dark_left - dt, 0.0)
		if dark_left <= 0.0:
			happened.emit("lamp", pos)
	else:
		next_bell -= dt
		if next_bell <= 0.0:
			dark_left = rules.toll_dark
			next_bell = rules.toll_every - rules.toll_dark
			happened.emit("bell", pos)
			said.emit(null, "종이 울립니다. 지금 걸으세요")
	super.tick(dt)


func _tick_carried(dt: float) -> void:
	_wake()
	if not pressed and logic.foes_left() > 0:
		logic.put_lord(pos)
		return
	var to := Vector2(rules.lantern_exit, rules.lantern_home.y)
	var pace: float = rules.toll_walk if dark_left > 0.0 else rules.lantern_walk
	if logic.foes_left() == 0:
		pace = rules.lantern_fast
	logic.put_lord(pos.move_toward(to, pace * dt))
	pos = logic.lord_place()
	if pos.x <= rules.lantern_exit + 0.5:
		escaped = true


func can_grip() -> bool:
	return state in [State.HOME, State.DOWN, State.CARRIED] and not logic.is_over()


func grip(on: bool) -> bool:
	pressed = on and can_grip()
	if state == State.CARRIED:
		return pressed or not on
	return super.grip(on)


func _drop() -> void:
	pressed = false
	super._drop()


func add_lights(out: Array[Dictionary]) -> void:
	if dark_left > 0.0:
		return
	out.append({"kind": DarkTypes.Light.HOLY, "pos": Vector2(logic.dark.stage_width / 2.0, 250.0), "radius": logic.dark.stage_width, "owner": null, "index": -1})
	super.add_lights(out)


func win_title() -> String:
	return "성촛대를 훔쳐 나왔다"


func in_shade(p: Vector2) -> bool:
	for at in rules.toll_pillars:
		if p.distance_to(at) < rules.toll_shade:
			return true
	return false


func hint() -> String:
	var bell: String = "꺼져 있습니다 %d초" % ceili(dark_left) if dark_left > 0.0 else "다음 종까지 %d초" % ceili(next_bell)
	match state:
		State.CARRIED:
			return "등을 누르고 있으면 걷고 떼면 멈춥니다 · 불이 켜지면 기둥 그늘에서 기다리세요 · " + bell
		State.HOME:
			return "안 꺼지는 등을 %s초 동안 꾹 눌러 떼세요 · 종이 울리면 촛불이 꺼집니다 · %s" % [BattleOutcome.sec(rules.lantern_pull), bell]
	return super.hint()


func marks() -> Array[Dictionary]:
	var out: Array[Dictionary] = super.marks()
	out.append({"shape": "tower", "pos": GimmickToll.BELL, "ring": dark_left > 0.0, "ratio": 1.0 - next_bell / maxf(rules.toll_every - rules.toll_dark, 0.1)})
	for at in rules.toll_pillars:
		out.append({"shape": "pillar", "pos": at, "radius": rules.toll_shade})
	return out


## 자동 손: 종이 울리거나 그늘 밖이면 걷고, 환할 때 그늘 안이면 기다림
func ai() -> bool:
	if state == State.STOLEN:
		return logic.snatch(carrier)
	if state != State.CARRIED:
		if holding:
			return true
		var weak: bool = logic.get_lord().hp_ratio() < rules.lantern_ai_hp
		if weak and logic.foes_left() > 0:
			return false
		if not ai_rush and logic.foes_left() > 0 and logic.dawn_seconds_left() > rules.lantern_ai_late:
			return false
		return grip(true)
	pressed = dark_left > 0.0 or not in_shade(pos) or logic.foes_left() == 0
	return true
