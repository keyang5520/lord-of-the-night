class_name GimmickToll
extends DarkGimmick
## 수도원장 오도의 종소리 (2막 시험판): 못 끄는 촛불로 온통 환하고, 12초마다 종이 울리면 3.5초 동안 꺼짐 (전날 밤 등 훔치기 ②와 같은 박자).
## 오도는 망령이라 불빛 안에서만 잡힘: 부하는 어두울 때, 오도는 밝을 때. 적을 종에 던지거나 종을 직접 누르면 당겨 울림.
## 밝을 때 낚아챈 오도는 되받아치지만, 불이 막 돌아온 2초는 눈이 부셔 못 침 → 어두울 때 부하, 불이 돌아오는 순간 오도.
## HP 절반: 오도가 초 하나를 들고 걸어, 종이 울려도 그 둘레만 밝음.

const BELL: Vector2 = Vector2(450, 110)

var dark_left: float = 0.0
var next_bell: float = 0.0
var _early: bool = false
## 불이 막 돌아와 오도가 눈이 부신 초
var _blink: float = 0.0


func setup(encounter: EncounterData) -> void:
	_early = encounter.hands.has("cloud")
	boss.tag = "wraith"


func begin() -> void:
	logic.kill_fires()  # 이 무대의 빛은 촛불뿐: 종이 울리면 온통 어두워지게
	next_bell = 1.0 if _early else rules.toll_first  # 성촛대를 훔쳤으면 첫 종이 바로
	logic.throw_landed.connect(func(unit: DarkUnit, _hits: int) -> void:
		if unit.pos.distance_to(BELL) <= rules.toll_bell_reach and dark_left <= 0.0:
			said.emit(null, "날아간 %s 종을 쳤습니다" % BattleTypes.josa(unit.get_display_name(), "이", "가"))
			_ring())


func _ring() -> void:
	dark_left = rules.toll_dark
	next_bell = rules.toll_every - rules.toll_dark
	happened.emit("bell", BELL)


func tick(dt: float) -> void:
	if dark_left > 0.0:
		dark_left = maxf(dark_left - dt, 0.0)
		if dark_left <= 0.0:
			_blink = rules.toll_blink
		return
	_blink = maxf(_blink - dt, 0.0)
	next_bell -= dt
	if next_bell <= 0.0:
		_ring()


## 영주가 종을 직접 울림: 종에 손이 닿는 동안 드러나 빛 속의 부하가 덤비고, 손은 늦게 돌아옴. 부하가 없으면 값은 손뿐
func touch(p: Vector2) -> bool:
	if absf(p.x - BELL.x) > 40.0 or p.y > BELL.y + 25.0 or dark_left > 0.0 or logic.snatch_cd > 0.0 or logic.is_over():
		return false
	logic.reach_out(BELL)
	said.emit(null, "미라벨이 종을 울렸습니다")
	_ring()
	return true


## 밝은 곳의 오도는 제 손목을 잡은 손을 되받아침. 불이 막 돌아온 동안만 눈이 부셔 못 침
func hits_back(unit: DarkUnit) -> bool:
	return unit == boss and _blink <= 0.0


func casts(unit: DarkUnit) -> bool:
	return unit != boss


func counts_lit(unit: DarkUnit) -> bool:
	return unit != boss


func half() -> void:
	said.emit(boss, "…눈이 어두워 초를 들겠다.")
	happened.emit("lamp", boss.pos)


func add_lights(out: Array[Dictionary]) -> void:
	if dark_left <= 0.0:
		out.append({"kind": DarkTypes.Light.HOLY, "pos": Vector2(logic.dark.stage_width / 2.0, 250.0), "radius": logic.dark.stage_width, "owner": null, "index": -1})
	elif is_half and boss.on_stage():
		out.append({"kind": DarkTypes.Light.HOLY, "pos": boss.pos, "radius": rules.candle_held, "owner": boss, "index": -1})


func douse_block() -> String:
	return "죽은 수도사들의 촛불은 꺼지지 않아요. 종이 울리기를 기다리세요"


func hint() -> String:
	if dark_left > 0.0:
		return "촛불이 꺼졌습니다! 부하를 낚아채세요 (%d초) · 불이 돌아오는 순간 오도가 눈이 부십니다" % ceili(dark_left)
	if _blink > 0.0:
		return "오도가 눈이 부십니다! 지금 낚아채면 되받아치지 못합니다"
	return "종소리 · 부하는 어두울 때, 오도는 밝을 때 잡힙니다 · 다음 종까지 %d초 · 종을 누르%s 바로 울립니다" % [ceili(next_bell), "거나 적을 던지면" if logic.can_throw() else "면"]


func marks() -> Array[Dictionary]:
	var out: Array[Dictionary] = [{"shape": "tower", "pos": BELL, "ring": dark_left > 0.0, "ratio": 1.0 - next_bell / maxf(rules.toll_every - rules.toll_dark, 0.1)}]
	if is_half and boss.on_stage():
		out.append({"shape": "candle", "unit": boss, "pos": boss.pos})
	return out


func ai() -> bool:
	var lord: BattleUnit = logic.get_lord()
	if dark_left > 0.0 or lord == null:
		return false
	var others: int = foes().filter(func(u: DarkUnit) -> bool: return u != boss).size()
	if _blink > 0.0 and lord.hp_ratio() > (0.5 if others > 1 else 0.0) and ai_grab(boss, true):
		return true
	if next_bell > 4.0 and (ai_toss(BELL) or (others == 0 and touch(BELL))):
		return true
	return lord.hp_ratio() > (0.75 if others > 1 else 0.5) and next_bell > 1.5 and logic.lord_exposed <= 0.0 and ai_grab(boss, true)
