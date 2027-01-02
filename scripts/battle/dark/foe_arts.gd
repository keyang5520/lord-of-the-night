class_name FoeArts
extends RefCounted
## 적의 고유 기술: 강적은 공통 「큰 기술」 대신, 몇몇 정예와 보통 적은 평소 공격 한 번 대신 씀. 어느 기술인지는 enemies.csv의 art 칸.
## 예고 (DarkUnit.wind_left)가 시작될 때 상대가 서 있던 자리를 노림 → 그 자리를 벗어나면 안 맞음 (영주는 다른 곳에 손을 쓰면 자리가 옮겨짐).
## 기절 · 굳음 · 꼭두각시로 끊김은 공통 큰 기술과 같음. 한 기술에 한 사람은 한 번만 맞고, 피해에는 위쪽 한도가 있음. 값은 DarkRules 「고유 기술」.
## 화면은 DarkBattleLogic의 art_started · art_fired · art_broken만 들으면 됨.

const ARTS: Dictionary = {
	"moon_howl": {"name": "재의 달", "text": "재로 된 늑대 셋이 차례로 무대를 가로질러 달립니다"},
	"fire_rain": {"name": "횃불 비", "text": "불화살이 다섯 자리에 꽂히고, 그 자리가 잠깐 환해집니다"},
	"gold_burst": {"name": "금화 폭발", "text": "금화 자루가 넓게 터집니다"},
	"lamp_sweep": {"name": "꺼지지 않는 빛", "text": "빛기둥이 무대를 쓸고 지나갑니다. 연기와 안개 속에는 닿지 않습니다"},
	"pounce": {"name": "달려들기", "text": "몸을 낮췄다가 한 줄로 덮칩니다"},
	"silver_cross": {"name": "은빛 십자", "text": "바닥의 은빛 십자가 터집니다"},
	"quake": {"name": "땅울림", "text": "주먹으로 내리쳐 둘레의 땅이 갈라집니다"},
	"aimed_shot": {"name": "조준 사격", "text": "한 줄로 겨눈 뒤 쏩니다"},
	"mend": {"name": "치유", "text": "다친 적 하나를 낫게 합니다"},
}
## 늑대가 들어오는 높이의 어긋남 · 모자란 상대 대신 벌어지는 자리
const LANE_TILT: Array[float] = [-50.0, 40.0, 0.0]
const SPREAD: Array[Vector2] = [Vector2(0, -105), Vector2(0, 105), Vector2(-120, 50), Vector2(120, -50)]

var logic: DarkBattleLogic
## 예고 중: 유닛 → {art, area}
var winding: Dictionary = {}
## 차례로 터지는 중: {unit, art, area, index, count, wait, step, done (이미 맞은 유닛), lord (영주가 맞았나)}
var shots: Array[Dictionary] = []
var _turn: int = 0


func _init(p_logic: DarkBattleLogic) -> void:
	logic = p_logic


static func info(art: String) -> Dictionary:
	return ARTS.get(art, {"name": "큰 기술", "text": ""})


func row(art: String) -> Dictionary:
	return logic.dark.foe_arts.get(art, {})


## 지금 이 적이 쓸 고유 기술 ("" = 공통 큰 기술)
func art_of(unit: DarkUnit) -> String:
	var art: String = unit.data.art
	if art == "lamp_sweep" and logic.gimmick is GimmickLamp and (logic.gimmick as GimmickLamp).taken:  # 등을 빼앗긴 남작
		return ""
	return art if ARTS.has(art) else ""


## 대장이 아닌 적 (정예 · 보통 적)
static func is_small(unit: DarkUnit) -> bool:
	return unit.role != DarkTypes.Role.BOSS


# ── 시작 ──────────────────────────────────────────────

## 대장이 아닌 적의 차례: 때릴 수 있을 때 그 한 대 대신 예고를 시작함. 시작했으면 true. 한 번에 한 명만
func try_small(unit: DarkUnit, dt: float) -> bool:
	if unit.data.art == "" or not is_small(unit) or logic.kind == "opening" or logic.beats != null or logic.act2:
		return false
	unit.wind_cd -= dt
	if unit.wind_cd > 0.0 or unit.attack_cd > 0.0001 or not unit.noticed or unit.hunting or unit.rooted > 0.0 or _busy():
		return false
	var seconds: float = float(row(unit.data.art).get("seconds", logic.dark.boss_cast_seconds_small))
	return start(unit, seconds)


## 다른 적이 기술 · 노림을 쓰는 중이거나 대장의 큰 기술이 곧 옴
func _busy() -> bool:
	if not shots.is_empty() or (logic.menace != null and logic.menace.by != null):
		return true
	for other in logic.stage_units:
		if not other.is_ally() and other.on_stage() and (other.wind_left > 0.0 or (other.role == DarkTypes.Role.BOSS and other.noticed and other.wind_cd < 2.0)):
			return true
	return false


## 예고 시작. 노릴 상대가 없으면 false
func start(unit: DarkUnit, seconds: float) -> bool:
	var art: String = art_of(unit)
	var area: Dictionary = _area(unit, art)
	if area.is_empty():
		return false
	_turn += 1
	winding[unit] = {"art": art, "area": area}
	unit.wind_left = seconds
	logic.message.emit("%s 「%s」 (%s초)" % [unit.get_display_name(), info(art).name, BattleOutcome.sec(seconds)])
	logic.cast_changed.emit(unit, true)
	logic.art_started.emit(unit, art, area, seconds)
	return true


## 이번 기술 뒤 다음까지 쉬는 초
func rest(unit: DarkUnit) -> float:
	return float(row(unit.data.art).get("every", logic.dark.boss_cast_every)) if is_small(unit) else logic.dark.boss_cast_every


## 노릴 수 있는 자리 (가까운 순). 영주는 둘째에 끼움
func _targets(unit: DarkUnit) -> Array[Vector2]:
	var list: Array[Vector2] = []
	for other in logic.stage_units:
		if other.is_ally() and other.on_stage():
			list.append(other.pos)
	list.sort_custom(func(a: Vector2, b: Vector2) -> bool: return unit.pos.distance_to(a) < unit.pos.distance_to(b))
	if logic.lord_reachable():
		list.insert(mini(1, list.size()), logic.lord_place())
	return list


func _area(unit: DarkUnit, art: String) -> Dictionary:
	var r: Dictionary = row(art)
	if art == "mend":
		var hurt: DarkUnit = null
		for other in logic.stage_units:
			if other != unit and not other.is_ally() and other.on_stage() and not other.data.is_boss and other.hp_ratio() < float(r.below) and (hurt == null or other.hp_ratio() < hurt.hp_ratio()):
				hurt = other
		return {"shape": "target", "unit": hurt} if hurt != null else {}
	var targets: Array[Vector2] = _targets(unit)
	if targets.is_empty():
		return {}
	var pick: Vector2 = targets[_turn % targets.size()]
	var wide: float = logic.dark.stage_width
	match art:
		"moon_howl":
			var lines: Array = []
			for i in 3:
				var through: Vector2 = targets[i] if i < targets.size() else logic.clamp_stage(targets[i % targets.size()] + SPREAD[i % SPREAD.size()])
				var from := Vector2(wide, logic.clamp_stage(Vector2(0.0, through.y + LANE_TILT[i])).y)
				if wide - through.x < 80.0:
					from.y = through.y
				var slope: float = (through.y - from.y) / minf(through.x - wide, -1.0)
				lines.append([from, Vector2(0.0, from.y - slope * wide)])
			return {"shape": "line", "lines": lines, "width": float(r.width), "step": float(r.step)}
		"fire_rain":
			var spots: Array = []
			for i in 5:
				spots.append(targets[i] if i < targets.size() else logic.clamp_stage(targets[i % targets.size()] + SPREAD[i % SPREAD.size()]))
			return {"shape": "spots", "spots": spots, "radius": float(r.radius), "step": float(r.step)}
		"gold_burst":
			return {"shape": "circle", "at": pick, "radius": float(r.radius)}
		"quake":
			return {"shape": "circle", "at": unit.pos, "radius": float(r.radius)} if unit.pos.distance_to(targets[0]) <= float(r.radius) else {}
		"silver_cross":
			return {"shape": "cross", "at": pick, "size": float(r.size), "width": float(r.width)}
		"lamp_sweep":
			var left: int = targets.filter(func(p: Vector2) -> bool: return p.x <= unit.pos.x).size()
			return {"shape": "sweep", "from": unit.pos.x, "to": 0.0 if left * 2 >= targets.size() else wide, "width": float(r.width), "seconds": float(r.sweep)}
		"pounce", "aimed_shot":
			var far: float = float(r.reach) if art == "pounce" else unit.attack_range
			if unit.pos.distance_to(targets[0]) > far:
				return {}
			var way: Vector2 = unit.pos.direction_to(targets[0]) if unit.pos.distance_to(targets[0]) > 1.0 else Vector2.LEFT
			return {"shape": "line", "lines": [[unit.pos, logic.clamp_stage(targets[0] + way * float(r.past))]], "width": float(r.width), "step": 0.0}
	return {}


# ── 끊김과 터짐 ────────────────────────────────────────

## 대장이 아닌 적의 기술이 끊기는 다른 까닭 (굳음 · 기절 · 꼭두각시는 모두 같음): 홀림 · 끌려 나옴 · 달아남 · 기도 끊김
func stopped(unit: DarkUnit) -> bool:
	if not is_small(unit) or not winding.has(unit):
		return false
	return unit.lured > 0.0 or unit.taunt_left > 0.0 or unit.fleeing or (winding[unit].art == "mend" and unit.pray_break > 0.0)


## 어둠 속에서 영주의 손이 닿음: 대장이 아니면 끊김 (노림과 같음)
func touched(unit: DarkUnit, lit: bool) -> void:
	if not lit and is_small(unit) and unit.wind_left > 0.0 and winding.has(unit):
		unit.wind_left = 0.0
		unit.wind_cd = rest(unit)
		logic.message.emit("%s 끊겼다!" % BattleTypes.josa("%s의 %s" % [unit.get_display_name(), info(String(winding[unit].art)).name], "이", "가"))
		logic.cast_changed.emit(unit, false)
		drop(unit)


## 그 적의 기술을 모두 거둠 (끊김 · 쓰러짐)
func drop(unit: DarkUnit) -> void:
	var art: String = ""
	if winding.has(unit):
		art = String(winding[unit].art)
		winding.erase(unit)
	for shot in shots:
		if shot.unit == unit:
			art = String(shot.art)
	shots = shots.filter(func(s: Dictionary) -> bool: return s.unit != unit)
	if art != "":
		logic.art_broken.emit(unit, art)


## 예고가 끝남: 고유 기술이면 터뜨리고 true
func release(unit: DarkUnit) -> bool:
	if not winding.has(unit):
		return false
	var art: String = String(winding[unit].art)
	var area: Dictionary = winding[unit].area
	winding.erase(unit)
	if is_small(unit):  # 평소 공격 한 번 대신
		unit.attack_cd = maxf(unit.data.beat, 0.2)
	unit.acted_at = logic.time
	var count: int = 1
	var gap: float = float(area.get("step", 0.0))
	match String(area.shape):
		"line":
			count = (area.lines as Array).size()
		"spots":
			count = (area.spots as Array).size()
		"sweep":
			count = int(row(art).pieces)
			gap = float(area.seconds) / count
	shots.append({"unit": unit, "art": art, "area": area, "index": 0, "count": count, "wait": 0.0, "step": gap, "done": [], "lord": false})
	_run(shots.back(), 0.0)
	_sweep_done()
	return true


func step(dt: float) -> void:
	for unit: DarkUnit in winding.keys():
		if not unit.on_stage():
			drop(unit)
	for shot: Dictionary in shots.duplicate():
		var unit: DarkUnit = shot.unit
		if not unit.on_stage() or unit.is_held() or unit.puppet > 0.0:
			drop(unit)
		else:
			_run(shot, dt)
	_sweep_done()


func _sweep_done() -> void:
	shots = shots.filter(func(s: Dictionary) -> bool: return int(s.index) < int(s.count))


func _run(shot: Dictionary, dt: float) -> void:
	shot.wait = float(shot.wait) - dt
	while int(shot.index) < int(shot.count) and float(shot.wait) <= 0.0001:
		_burst(shot)
		shot.index = int(shot.index) + 1
		shot.wait = float(shot.wait) + float(shot.step)
		if logic.is_over():
			return


func _burst(shot: Dictionary) -> void:
	var unit: DarkUnit = shot.unit
	var art: String = shot.art
	var area: Dictionary = (shot.area as Dictionary).duplicate()
	area["index"] = int(shot.index)
	var hits: Array[DarkUnit] = []
	if art == "mend":
		var hurt: DarkUnit = area.unit
		if hurt.on_stage():
			hurt.heal(roundi(hurt.data.max_hp * float(row(art).heal)))
			hits.append(hurt)
		logic.art_fired.emit(unit, art, area, hits)
		return
	var done: Array = shot.done
	for other in logic.stage_units:
		if other.is_ally() and other.on_stage() and not done.has(other) and inside(area, other.pos, int(shot.count)) and not _hidden(art, other.pos):
			hits.append(other)
	if art == "aimed_shot" and hits.size() > 1:  # 화살 한 발: 맨 앞 사람만
		hits.sort_custom(func(a: DarkUnit, b: DarkUnit) -> bool: return unit.pos.distance_to(a.pos) < unit.pos.distance_to(b.pos))
		hits.resize(1)
	var lord: BattleUnit = logic.get_lord()
	var on_lord: bool = not bool(shot.lord) and not (art == "aimed_shot" and not hits.is_empty()) and logic.lord_reachable() \
			and inside(area, logic.lord_place(), int(shot.count)) and not _hidden(art, logic.lord_place())
	area["lord"] = on_lord  # 영주는 DarkUnit이 아니라 hits에 못 들어감
	done.append_array(hits)
	shot.lord = bool(shot.lord) or on_lord
	if art == "fire_rain":
		logic.temp_lights.append({"kind": DarkTypes.Light.FIRE, "pos": area.spots[int(shot.index)], "radius": float(row(art).radius), "life": float(row(art).glow), "smoke": 0.0})
	if art == "pounce" and unit.rooted <= 0.0:
		unit.pos = (area.lines[0] as Array)[1]
	logic.art_fired.emit(unit, art, area, hits)
	for other in hits:
		logic.damage(other, hurt_of(unit, art, other), unit, {"cast": true, "art": art})
	if on_lord:
		logic.hit_lord(unit, float(row(art).lord), String(info(art).name), ceili(lord.data.max_hp * logic.dark.art_lord_cap))


## 동료 하나가 맞을 때의 피해: 공격력 × 배율, 최대 HP의 한도까지
func hurt_of(unit: DarkUnit, art: String, victim: DarkUnit) -> int:
	var raw: float = unit.data.attack * float(row(art).power) * logic.dark.enemy_damage_mult
	return clampi(roundi(raw), 1, maxi(floori(victim.data.max_hp * logic.dark.art_ally_cap), 1))


## 빛기둥은 연기 · 안개 · 달 가리기 속에 안 닿음
func _hidden(art: String, p: Vector2) -> bool:
	return art == "lamp_sweep" and (logic.in_dark_zone(p) or logic.in_eclipse(p))


## area의 index번째 조각 안인가 (count = sweep을 나눈 조각 수)
static func inside(area: Dictionary, p: Vector2, count: int = 1) -> bool:
	var index: int = int(area.get("index", 0))
	match String(area.shape):
		"line":
			var line: Array = area.lines[index]
			return p.distance_to(Geometry2D.get_closest_point_to_segment(p, line[0], line[1])) <= float(area.width) / 2.0
		"spots":
			return p.distance_to(area.spots[index]) <= float(area.radius)
		"circle":
			return p.distance_to(area.at) <= float(area.radius)
		"cross":
			var d: Vector2 = (p - (area.at as Vector2)).abs()
			return minf(d.x, d.y) <= float(area.width) / 2.0 and maxf(d.x, d.y) <= float(area.size)
		"sweep":
			var a: float = lerpf(area.from, area.to, float(index) / count)
			var b: float = lerpf(area.from, area.to, float(index + 1) / count)
			return p.x >= minf(a, b) - float(area.width) / 2.0 and p.x <= maxf(a, b) + float(area.width) / 2.0
	return false
