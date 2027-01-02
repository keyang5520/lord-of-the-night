class_name GimmickMirrors
extends DarkGimmick
## 거울의 방 (2막 시험판, 백야 요새 둘째 판): 백야등의 빛이 거울 넷에 튕겨 빛 웅덩이 넷이 무대를 훑음. 거울이 깨질 때마다 하나씩 줄어듦.
## 거울은 낚아채기 세 번에 깨지고, 적을 던져 맞히면 두 번 몫. 지키는 적이 하나만 남으면 거울마다 금이 가 한 손에 깨짐. 넷째 큰 거울은 늘 빛 속에 있어 드러나야 깨고, 그 빛은 영주를 쫓아와 3초 비칠 때마다 HP를 태움 (이것만으로 쓰러지지는 않음).
## 그 빛이 작은 거울에 3초 머물면 거울에도 금이 한 칸 감 → 큰 거울을 먼저 깨 안전해질지, 살려 두고 빛을 끌고 다니며 작은 거울을 깨게 할지.
## 땅마다 거울 하나: 점령 = 깨진 채 시작 (대신 기사 하나 더) · 동맹 = 주인이 15 · 30 · 45초에 와서 깸 (적 모두 휘청) · 접거나 빼앗긴 땅 = 도움 없음.

const SPOTS: Array[Vector2] = [Vector2(560, 110), Vector2(560, 400), Vector2(800, 130), Vector2(800, 330)]
const HELPERS: Array[String] = ["아스트라", "오도", "브론"]

var mirrors: Array[DarkUnit] = []
var _lands: PackedStringArray = []
var _turn: float = 0.0
## 큰 거울의 빛이 있는 자리 (영주를 쫓아옴) · 영주가 그 빛에 비친 초
var _chase: Vector2 = Vector2(700, 300)
var _shown: float = 0.0
## 큰 거울의 빛이 머문 작은 거울과 그 초
var _glared: DarkUnit = null
var _glare: float = 0.0
## 지키는 적이 줄어 거울마다 금이 갔나
var _cracked: bool = false


func setup(encounter: EncounterData) -> void:
	for hand in encounter.hands:
		if hand.begins_with("mirrors:"):
			_lands = hand.trim_prefix("mirrors:").split(",")


func begin() -> void:
	logic.kill_fires()
	for i in SPOTS.size():
		var data := UnitData.new()
		data.id = "mirror"
		data.display_name = "큰 거울" if i == SPOTS.size() - 1 else "거울"
		data.max_hp = 300
		data.attack = 0
		data.defense = 0
		data.faction = "machine"
		data.light_role = "turret_off"
		var unit: DarkUnit = logic.add_foe(data, SPOTS[i])
		unit.scenery = true
		logic.units.erase(unit)  # 쓰러뜨린 적으로 안 셈 (보상 · 도감)
		mirrors.append(unit)
	for i in _lands.size():
		if _lands[i] == Act2Plan.OCCUPY:
			_shatter(mirrors[i])


func step(dt: float) -> void:
	tick(dt)


func tick(dt: float) -> void:
	_turn += dt
	if mirrors[-1].on_stage() and logic.vow_blind <= 0.0:  # 큰 거울의 빛은 영주를 쫓아옴. 오래 비치면 데임 (빛이 모두 멈춘 동안은 쉼)
		_chase = logic.clamp_stage(_chase.move_toward(logic.lord_place(), rules.mirror_chase * (1.0 + rules.light_chase * (logic.fort_light - 1)) * dt))
		_shown = _shown + dt if _chase.distance_to(logic.lord_place()) < rules.mirror_pool * 0.6 else 0.0
		_tick_glare(dt)
		if _shown >= 1.0 and _shown - dt < 1.0:
			happened.emit("warn", logic.lord_place())
		if _shown >= rules.mirror_burn:
			_shown = 0.0
			logic.burn_lord(rules.mirror_hurt, "거울에 비치지 않는 것이 거울 빛에 데었다")
			happened.emit("lamp", logic.lord_place())
	if not _cracked and left() > 0 and foes().size() - left() <= 1:  # 지키는 적이 하나만 남으면 거울마다 금이 가 한 손에 깨짐 (저절로 깨지지는 않음)
		_cracked = true
		for unit in mirrors:
			if unit.on_stage():
				unit.hp = mini(unit.hp, 100)
				happened.emit("broke", unit.pos)
		said.emit(null, "지키는 눈이 줄어 거울마다 금이 갔습니다. 이제 한 손이면 깨집니다")
	for i in _lands.size():
		if _lands[i] == Act2Plan.ALLY and logic.time >= rules.mirror_help * (i + 1) and mirrors[i].on_stage():
			said.emit(null, "%s 달려와 거울을 깼습니다!" % BattleTypes.josa(HELPERS[i], "이", "가"))
			_shatter(mirrors[i])
			for unit in foes():
				if not mirrors.has(unit):
					logic.freeze(unit, rules.mirror_stun)


## 큰 거울의 빛이 작은 거울 하나에 머무는 동안: 영주가 데는 것과 같은 초에 금이 한 칸
func _tick_glare(dt: float) -> void:
	var on: DarkUnit = null
	for unit: DarkUnit in mirrors.slice(0, mirrors.size() - 1):
		if unit.on_stage() and unit.pos.distance_to(_chase) < rules.mirror_pool * 0.6:
			on = unit
	_glare = _glare + dt if on != null and on == _glared else 0.0
	_glared = on
	if _glare >= rules.mirror_burn:
		_glare = 0.0
		happened.emit("broke", on.pos)
		said.emit(null, "큰 거울의 빛을 못 이겨 거울에 금이 갔습니다")
		logic.damage(on, 100, null, {"glare": true})


func _shatter(unit: DarkUnit) -> void:
	unit.hp = 0
	logic.knock_out(unit)
	happened.emit("broke", unit.pos)


func left() -> int:
	return mirrors.filter(func(u: DarkUnit) -> bool: return u.on_stage()).size()


func act(unit: DarkUnit, _dt: float) -> bool:
	return mirrors.has(unit)


## 큰 거울은 작은 거울이 하나라도 깨진 뒤에만 금이 감
func snatch_refuse(unit: DarkUnit) -> String:
	return "작은 거울 하나를 먼저 깨야 금이 가요" if unit == mirrors[-1] and left() == mirrors.size() else ""


## 거울은 영주의 손 · 날아온 적 · 큰 거울의 빛에만 깨짐
func soften(victim: DarkUnit, amount: int, info: Dictionary) -> int:
	if not mirrors.has(victim):
		return amount
	if snatch_refuse(victim) != "":
		return 0
	if info.has("throw"):
		return 200
	return 100 if info.has("snatch") or info.has("glare") else 0


func fallen(unit: DarkUnit) -> void:
	if mirrors.has(unit):
		said.emit(null, "거울이 깨졌습니다 · 남은 거울 %d" % left())


## 거울 i가 비추는 웅덩이의 자리
func pool(i: int) -> Vector2:
	if i == mirrors.size() - 1:
		return _chase
	var angle: float = _turn * rules.mirror_speed * (1.0 if i % 2 == 0 else -1.0) + TAU * i / 4.0
	return logic.clamp_stage(Vector2(430, 250) + Vector2(cos(angle) * 230.0, sin(angle) * 150.0))


func add_lights(out: Array[Dictionary]) -> void:
	for i in mirrors.size():
		if mirrors[i].on_stage():
			out.append({"kind": DarkTypes.Light.HOLY, "pos": pool(i), "radius": rules.mirror_pool, "owner": null, "index": -1})
	if not mirrors.is_empty() and mirrors[-1].on_stage():
		out.append({"kind": DarkTypes.Light.HOLY, "pos": mirrors[-1].pos, "radius": 70.0, "owner": null, "index": -1})


func douse_block() -> String:
	return "백야등의 빛은 거울을 깨야 줄어들어요"


func hint() -> String:
	if not mirrors.is_empty() and left() == mirrors.size():
		return "거울의 방 · 작은 거울 하나를 깨면 큰 거울도 깰 수 있습니다 · 쫓아오는 빛을 거울에 %s초 붙들어도 금이 갑니다" % BattleOutcome.sec(rules.mirror_burn)
	if not mirrors.is_empty() and mirrors[-1].on_stage():
		return ("큰 거울의 빛에 비치고 있습니다! 데기 전에 거울을 깨세요 (%d초)" % ceili(rules.mirror_burn - _shown) if _shown > 0.0 else ("거울의 방 · 큰 거울을 먼저 깰까요, 쫓아오는 빛을 끌어 작은 거울을 깨게 할까요 (남은 거울 %d)" if left() > 1 else "거울의 방 · 큰 거울의 빛이 미라벨을 쫓아옵니다. 깨세요 (남은 거울 %d)") % left()) + (" · 적을 던져도 깨집니다" if logic.can_throw() else "")
	return "거울의 방 · 거울을 낚아채 깨면 빛이 하나씩 줄어듭니다 (남은 거울 %d)" % left()


func marks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in mirrors.size():
		if mirrors[i].on_stage():
			out.append({"shape": "mirror", "pos": mirrors[i].pos, "big": i == mirrors.size() - 1, "cracks": 3 - ceili(mirrors[i].hp / 100.0), "index": i, "mirror": mirrors[i], "pool": pool(i), "radius": rules.mirror_pool,
					"text": "금이 가는 중 %d" % ceili(rules.mirror_burn - _glare) if mirrors[i] == _glared else ""})
	return out


func ai() -> bool:
	if mirrors[-1].on_stage() and snatch_refuse(mirrors[-1]) == "" and (ai_toss(mirrors[-1].pos) or ((logic.get_lord().hp_ratio() > 0.4 or foes().size() == left()) and logic.eyes_on(mirrors[-1]).is_empty() and logic.snatch(mirrors[-1]))):
		return true
	for unit in mirrors:
		if unit.on_stage() and logic.snatch_cd <= 0.0 and not logic.would_expose(unit) and logic.snatch(unit):
			return true
	return false
