## 모루 박자 (C-322 ⑤, 드워프): 오가는 표시가 금빛 · 붉은 구간에 왔을 때 내려침, 세 번
class_name VillageAnvil
extends VillagePlay

const STRIKES: int = 3

## 칠 때마다 구간의 가운데 (0 ~ 1) · 지금까지의 점수들
var zones: Array[float] = []
var points: Array[int] = []


func _start(rng: RandomNumberGenerator) -> void:
	var r: FieldRules = village.night.rules
	var edge: float = r.anvil_margin + r.anvil_red_zone / 2.0
	for i in STRIKES:
		zones.append(rng.randf_range(edge, 1.0 - edge))


## 몇 초 뒤 표시의 자리 (0 = 왼쪽 끝 · 1 = 오른쪽 끝)
func marker(seconds: float) -> float:
	return pingpong(seconds / village.night.rules.anvil_seconds[mini(points.size(), STRIKES - 1)], 1.0)


## 그 자리에서 치면 몇 점: 금빛 2 · 붉은 1 · 밖 0
func score_at(pos: float, zone: float) -> int:
	var r: FieldRules = village.night.rules
	var gap: float = absf(pos - zone)
	if gap <= r.anvil_gold_zone / 2.0 + 0.00001:
		return 2
	return 1 if gap <= r.anvil_red_zone / 2.0 + 0.00001 else 0


## 내려침 (pos < 0 = 10초 동안 안 침) → 점수. 세 번이면 끝
func strike(pos: float) -> int:
	if over:
		return 0
	var got: int = score_at(pos, zones[points.size()]) if pos >= 0.0 else 0
	points.append(got)
	if points.size() >= STRIKES:
		var r: FieldRules = village.night.rules
		var step: int = 0
		for i in r.anvil_steps.size():
			if total() >= r.anvil_steps[i]:
				step = i
		var steel: int = r.anvil_steel[step]
		_end({"steel": steel} if steel > 0 else {}, r.anvil_favor[step], step > 0, String(village.data.play_data.lines[step]))
	return got


func total() -> int:
	return points.reduce(func(sum: int, p: int) -> int: return sum + p, 0)
