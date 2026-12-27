class_name GimmickCandles
extends DarkGimmick
## 「촛불지기」의 초 (C-324). 던전에서 끄거나 켜 둔 촛대 셋이 그대로 보스 방의 불이 됨 (EncounterData.candles).
## 촛불지기는 망령이라 불빛 안에서만 손에 잡힘. 꺼진 초를 때때로 하나씩 다시 켬.
## 끄고 들어온 초 하나마다 공격력이 오름 (다 꺼 두면 부하는 쉽고 촛불지기는 사나움).
## HP 절반: 가장 가까운 초를 뽑아 들고 걸어 다님 → 그 둘레가 늘 밝음 (박쥐 장막으로 안 꺼짐).

var next_light: float = 0.0
var holding: bool = false
## 끄고 들어온 초의 수
var doused: int = 0
var _states: PackedInt32Array = []


func setup(encounter: EncounterData) -> void:
	_states = encounter.candles
	next_light = rules.candle_every


func begin() -> void:
	for i in mini(_states.size(), logic.fires.size()):
		logic.fires[i].off = _states[i] == 0
	doused = Array(_states).count(0)
	boss.data.attack = roundi(boss.data.attack * (1.0 + rules.candle_anger * doused))  # from_encounter가 만든 사본이라 원본은 그대로


func hint() -> String:
	if holding:
		return "촛불지기가 초를 들었습니다. 이제 어디서나 손에 잡히지만, 낚아채면 드러납니다"
	return "촛불지기는 불빛 안에서만 손에 잡힙니다 (켜진 초 %d)%s" % [_lit(), " · 끈 초 %d개만큼 성났습니다" % doused if doused > 0 else ""]


func _lit() -> int:
	return logic.fires.filter(func(f: Dictionary) -> bool: return not bool(f.off)).size()


func tick(dt: float) -> void:
	if holding or not can_act(boss):
		return
	next_light -= dt
	if next_light > 0.0:
		return
	next_light = rules.candle_every
	var at: int = _nearest(true)
	if at >= 0:
		_kindle(at)


## 촛불지기에게 가장 가까운 꺼진 (켜진) 초. 없으면 -1
func _nearest(off: bool) -> int:
	var best: int = -1
	for i in logic.fires.size():
		var fire: Dictionary = logic.fires[i]
		if bool(fire.off) == off and not bool(fire.get("gone", false)) and (best < 0 or boss.pos.distance_to(fire.pos) < boss.pos.distance_to(logic.fires[best].pos)):
			best = i
	return best


func _kindle(at: int) -> void:
	logic.fires[at].off = false
	logic.fires[at].off_for = 0.0
	happened.emit("lamp_lit", logic.fires[at].pos)
	said.emit(boss, "아직… 끌 때가 아닙니다.")


func half() -> void:
	holding = true
	var at: int = _nearest(false)
	if at < 0:
		at = _nearest(true)
	if at >= 0:  # 뽑아 든 자리는 비어 어두워짐
		logic.fires[at].off = true
		logic.fires[at]["gone"] = true
		logic.fires[at].erase("wet")  # 젖은 화살로 끈 초였어도 뽑은 자리엔 다시 안 붙음
	happened.emit("lamp_shake", boss.pos)
	said.emit(boss, "이 불만은… 내가 들고 가겠습니다.")


func add_lights(out: Array[Dictionary]) -> void:
	if holding and boss.on_stage():
		out.append({"kind": DarkTypes.Light.GATE, "pos": boss.pos, "radius": rules.candle_held, "owner": boss, "index": -1})


func marks() -> Array[Dictionary]:
	return [{"shape": "candle", "pos": boss.pos, "unit": boss}] if holding and boss.on_stage() else []


## 자동 손: 어둠 속 부하가 없고 영주 HP가 넉넉하면 불빛 안의 촛불지기를 낚아챔 (드러남을 감수)
func ai() -> bool:
	var lord: BattleUnit = logic.get_lord()
	return lord != null and lord.hp_ratio() > rules.candle_ai_hp and logic.snatch_cd <= 0.0 and logic.unit_lit(boss) \
			and not DarkLordAi.dark_foes(logic).any(func(u: DarkUnit) -> bool: return u != boss) and ai_grab(boss, true)
