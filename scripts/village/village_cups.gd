## 세 컵 (C-322 ③, 고블린): 금화가 든 컵을 눈으로 쫓음. 판마다 [가져간다] / [한 판 더], 셋째 판엔 멈춘 뒤 속임수
class_name VillageCups
extends VillagePlay

const ROUNDS: int = 3

## 몇 번째 판 (0 ~ 2) · 이번 판이 시작될 때 금화 자리 · 섞기 [[자리, 자리]] · 지금 금화 자리
var step: int = 0
var start: int = 0
var swaps: Array[Vector2i] = []
var coin: int = 0
## 속임수로 옮긴 자리 (-1 = 아직 · 없음)
var trick_to: int = -1
## 맞혀서 [가져간다] / [한 판 더]를 고르는 중
var won_round: bool = false


func _start(rng: RandomNumberGenerator) -> void:
	village.night.site_work._add_loot("gold", -village.night.rules.gamble_bet)
	_shuffle(rng)


func _shuffle(rng: RandomNumberGenerator) -> void:
	start = rng.randi_range(0, 2)
	coin = start
	trick_to = -1
	won_round = false
	swaps = []
	for i in village.night.rules.cup_swaps[step]:
		var still: int = rng.randi_range(0, 2)
		var pair := Vector2i(1 if still == 0 else 0, 1 if still == 2 else 2)
		swaps.append(pair)
		if coin == pair.x:
			coin = pair.y
		elif coin == pair.y:
			coin = pair.x


## 셋째 판에만: 멈춘 뒤 금화를 옆 컵으로 슬쩍 옮김 → 옮긴 자리 (-1 = 속임수 없음)
func trick() -> int:
	if step < ROUNDS - 1 or trick_to >= 0 or over:
		return -1
	trick_to = 1 if coin != 1 else (0 if village.night.rng.randf() < 0.5 else 2)
	coin = trick_to
	return trick_to


## [손목을 잡는다]: 속임수 뒤에만. 셋째 판 값 + 호감
func catch_hand() -> bool:
	if over or trick_to < 0:
		return false
	_pay("「들켰다! 제대로 된 손님이네!」 고블린들이 박수를 친다.", village.night.rules.cup_catch_favor)
	return true


## 컵을 고름 → 맞았나. 틀리면 판돈까지 잃고 끝, 셋째 판을 맞히면 바로 받음
func pick(i: int) -> bool:
	if over or won_round:
		return false
	if i != coin:
		_end({}, 0, false, "빈 컵이다. 고블린들이 배를 두드린다. (금화 −%d)" % village.night.rules.gamble_bet)
		return false
	won_round = true
	if step >= ROUNDS - 1:
		take()
	return true


## [가져간다]: 판돈 + 이번 판 값
func take() -> void:
	if won_round and not over:
		_pay("고블린이 금화를 하나하나 아쉬워하며 밀어 준다.", 0)


## [한 판 더]
func again() -> void:
	if won_round and not over and step < ROUNDS - 1:
		step += 1
		_shuffle(village.night.rng)


func quit() -> void:
	if not over:
		_end({}, 0, false, "컵이 멎기 전에 일어섰다. 판돈은 판에 남았다. (금화 −%d)" % village.night.rules.gamble_bet)


func _pay(line: String, favor: int) -> void:
	var win: int = village.night.rules.cup_wins[step]
	_end({"gold": village.night.rules.gamble_bet + win}, favor, true, line, {"gold": win})
