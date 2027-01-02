class_name HandPlay
extends RefCounted
## 밤 지도의 짧은 손놀이 (채집 · 상자 · 샘 · 포로): 화면을 모르는 규칙만. 방식 다섯에 겉모습만 다름.
## 벌은 없음: 놓쳐도 기본 양은 다 받고, 잘한 만큼 (score 0~1) 조금 더 (NightSites._skill_bonus)
##   pick  빛나는 것을 누름 (풀 · 들짐승 · 흩어진 조각)   strike 오가는 바늘이 금빛 칸에 올 때 누름 (돌 · 쇠)
##   lock  도는 바늘이 홈에 올 때 누름 (상자)            hold   누르고 있다가 금빛 선에서 뗌 (샘 · 피)
##   tie   매듭을 번호 차례로 누름 (포로 묶기 · 풀기)

const NEED: Dictionary = {"pick": 5, "strike": 4, "lock": 3, "hold": 2, "tie": 5}
## 채집 재료 → [방식, 겉모습]
const GATHER: Dictionary = {
	"ore": ["strike", "ore"], "stone": ["strike", "ore"], "steel": ["strike", "ore"], "rune_stone": ["strike", "ore"], "ore_husk": ["strike", "ore"], "mana_ore": ["strike", "ore"],
	"wood": ["strike", "log"],
	"meat": ["pick", "hare"], "beast_sinew": ["pick", "hare"], "hide": ["pick", "hare"],
	"faded_scripture": ["pick", "paper"], "ledger_scrap": ["pick", "paper"], "soul_ash": ["pick", "paper"], "gold": ["pick", "coin"],
	"herb": ["pick", "herb"], "grain": ["pick", "grain"], "moon_herb": ["pick", "herb"],
}
const SPOTS: int = 7
## 잘못 누른 뒤 다시 누를 수 있기까지 (마구 누르기 막음)
const STUN: float = 0.35

var kind: String = "pick"
var look: String = "herb"
var hits: int = 0
var need: int = 5
var seconds: float = 8.0
var left: float = 8.0
var over: bool = false
var stun: float = 0.0
## pick: 지금 빛나는 자리 · tie: 누를 차례는 hits
var lit: int = 0
var lit_left: float = 0.0
## strike · lock: 바늘과 금빛 칸 가운데 (0~1)
var needle: float = 0.0
var zone: float = 0.5
var zone_wide: float = 0.2
## hold: 차오른 만큼
var fill: float = 0.0
var holding: bool = false

var _way: float = 1.0
var _rng := RandomNumberGenerator.new()  # 놀이 전용 (밤의 주사위를 안 건드림)


func _init(p_kind: String, p_look: String, p_seconds: float, p_seed: int = 0) -> void:
	kind = p_kind
	look = p_look
	need = int(NEED[kind])
	seconds = p_seconds
	left = seconds
	if p_seed != 0:
		_rng.seed = p_seed
	else:
		_rng.randomize()
	_next_target()


func score() -> float:
	return clampf(float(hits) / need, 0.0, 1.0)


func tick(delta: float) -> void:
	if over:
		return
	left = maxf(left - delta, 0.0)
	stun = maxf(stun - delta, 0.0)
	if left <= 0.0:
		over = true
		return
	match kind:
		"pick":
			lit_left -= delta
			if lit_left <= 0.0:
				_next_target()
		"strike":
			needle += _way * delta * (0.75 + 0.1 * hits)
			if needle >= 1.0 or needle <= 0.0:
				needle = clampf(needle, 0.0, 1.0)
				_way = -_way
		"lock":
			needle = fposmod(needle + delta * (0.5 + 0.1 * hits), 1.0)
		"hold":
			if holding:
				fill += delta * 0.6
				if fill >= 1.0:  # 넘침: 처음부터
					_miss()


## 누름. i = 누른 자리 (pick · tie). 맞았으면 true
func press(i: int = -1) -> bool:
	if over or stun > 0.0:
		return false
	match kind:
		"pick":
			return _hit() if i == lit else _miss()
		"tie":
			return _hit() if i == hits else _miss()
		"strike":
			return _hit() if absf(needle - zone) <= zone_wide / 2.0 else _miss()
		"lock":
			return _hit() if absf(wrapf(needle - zone, -0.5, 0.5)) <= zone_wide / 2.0 else _miss()
		"hold":
			holding = true
	return false


## 뗌 (hold). 맞았으면 true
func release() -> bool:
	if over or kind != "hold" or not holding:
		return false
	return _hit() if absf(fill - zone) <= zone_wide / 2.0 else _miss()


func _hit() -> bool:
	hits += 1
	holding = false
	fill = 0.0
	if hits >= need:
		over = true
	else:
		_next_target()
	return true


func _miss() -> bool:
	stun = STUN
	holding = false
	fill = 0.0
	return false


func _next_target() -> void:
	match kind:
		"pick":
			lit = (lit + _rng.randi_range(1, SPOTS - 1)) % SPOTS
			lit_left = 1.5 if look != "hare" else 1.1
		"strike":
			zone_wide = 0.24
			zone = _rng.randf_range(0.2, 0.8)
		"lock":
			zone_wide = 0.16
			zone = fposmod(needle + _rng.randf_range(0.35, 0.7), 1.0)
		"hold":
			zone_wide = 0.2
			zone = _rng.randf_range(0.6, 0.85)


## 한 줄 안내
func guide() -> String:
	match kind:
		"pick":
			return {"hare": "풀숲에 나타난 토끼를 누르십시오", "paper": "반짝이는 것을 눌러 주우십시오", "coin": "반짝이는 금화를 눌러 주우십시오", "grain": "빛나는 이삭을 눌러 베십시오"}.get(look, "빛나는 것을 눌러 캐십시오")
		"strike":
			return "바늘이 금빛 칸에 올 때 누르십시오"
		"lock":
			return "바늘이 금빛 홈에 올 때 눌러 자물쇠를 푸십시오"
		"hold":
			return "누르고 있다가 금빛 선에서 떼십시오"
	return "매듭을 번호 차례로 누르십시오"


## 끝난 뒤 한마디
func praise() -> String:
	if score() >= 1.0:
		return "아주 잘했습니다!"
	return "잘했습니다" if score() >= 0.5 else "챙길 만큼 챙겼습니다"
