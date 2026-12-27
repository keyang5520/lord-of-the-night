## 냄새 쫓기 (C-322 ②, 늑대인간): 족장이 짐승을 한 번만 말해 줌 → 갈림 셋에서 발자국 고르기
class_name VillageTrail
extends VillagePlay

const FORKS: int = 3
## 갈림마다 보이는 것 (첫째 깊이만 · 둘째 깊이와 방향 · 셋째 냄새까지)
const TRAIL_SEEN: Array[PackedStringArray] = [["depth"], ["depth", "wind"], ["depth", "wind", "smell"]]
const DEPTHS: PackedStringArray = ["얕음", "깊음"]
const WINDS: PackedStringArray = ["바람을 안고", "바람을 등지고"]
const SMELLS: PackedStringArray = ["풀", "흙", "피", "꿀"]

## 오늘 쫓을 짐승 {id, name, depth, wind, smell, say}
var beast: Dictionary = {}
## 갈림 셋 [{prints: [{depth, wind, smell}] 셋, answer: 번째}]
var forks: Array[Dictionary] = []
var step: int = 0
var hits: int = 0


func _start(rng: RandomNumberGenerator) -> void:
	var beasts: Array = village.data.play_data.get("beasts", [])
	beast = beasts[rng.randi_range(0, beasts.size() - 1)]
	forks = trail_forks(beast, rng)


## 갈림 셋: 답 하나 + 헛발자국 둘. 보이는 것만으로 답이 꼭 하나.
## 첫째 = 깊이가 다른 둘 · 둘째 · 셋째 = 하나나 두 가지만 다른 둘 (보이는 것 가운데 하나는 꼭 다름)
static func trail_forks(p_beast: Dictionary, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var truth: Dictionary = {"depth": p_beast.depth, "wind": p_beast.wind, "smell": p_beast.smell}
	var out: Array[Dictionary] = []
	for i in FORKS:
		var seen: PackedStringArray = TRAIL_SEEN[i]
		var fakes: Array[Dictionary] = []
		for depth in DEPTHS:
			for wind in WINDS:
				for smell in SMELLS:
					var f: Dictionary = {"depth": depth, "wind": wind, "smell": smell}
					var differ: int = f.keys().filter(func(k: String) -> bool: return f[k] != truth[k]).size()
					if (differ == 1 or differ == 2) and not look_same(f, truth, seen):
						fakes.append(f)
		var picked: Array[Dictionary] = [fakes.pop_at(rng.randi_range(0, fakes.size() - 1))]
		var other: Array[Dictionary] = fakes.filter(func(f: Dictionary) -> bool: return not look_same(f, picked[0], seen))
		if other.is_empty():  # 첫 갈림은 깊이가 둘뿐이라 헛발자국 둘이 같아 보임
			other = fakes
		picked.append(other[rng.randi_range(0, other.size() - 1)])
		var answer: int = rng.randi_range(0, 2)
		picked.insert(answer, truth.duplicate())
		out.append({"prints": picked, "answer": answer})
	return out


static func look_same(a: Dictionary, b: Dictionary, seen: PackedStringArray) -> bool:
	for k in seen:
		if a[k] != b[k]:
			return false
	return true


## 이번 갈림에서 발자국 하나를 고름 → 맞았나. 셋째면 끝
func pick(i: int) -> bool:
	if over:
		return false
	var right: bool = i == int(forks[step].answer)
	hits += 1 if right else 0
	step += 1
	if step >= FORKS:
		var r: FieldRules = village.night.rules
		_end(r.trail_loot[hits], r.trail_favor[hits], hits >= r.trail_win_hits, String(village.data.play_data.lines[hits]))
	return right
