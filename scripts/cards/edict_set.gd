class_name EdictSet
extends RefCounted
## 영주가 가진 칙령 (cards.md, C-055): 전투 칸 · 영지 칸 (C-297, 순서 = 칸 자리) · 서랍 · 「+」 · 성장 카드 누적.
## RunState와 TerritoryLogic이 같은 객체를 나눠 써서, 고르면 영지에도 바로 걸린다 (웹으로 치면 공유 스토어).
## 효과 수치는 edict_value(id): 장착 안 했으면 0, 「+」면 ×plus_mult, 거울 칙령이 복사하면 그만큼 한 번 더.

const MIRROR: String = "mirror_edict"
const DECREE_PREFIX: String = "decree:"

const SIDES: Array[CardData.Slot] = [CardData.Slot.BATTLE, CardData.Slot.HOME]

## 전투 칸 · 영지 칸에 끼운 칙령 id (칸 순서대로)
var battle: Array[String] = []
var home: Array[String] = []
## C-297 전 저장의 장착 목록 (한 묶음): 칸 수를 아는 RunState.migrate_edicts가 나눠 끼우고 비움
var legacy: Array[String] = []
## 서랍: 칙령 id 또는 "decree:포고id"
var drawer: Array[String] = []
## 「+」 강화한 칙령 id (한 번만)
var plus: Array[String] = []
## 성장 카드 id → 쌓인 횟수
var growth: Dictionary = {}
## 서재에서 넓힌 서랍 칸 수
var drawer_bought: int = 0
var plus_mult: float = 1.5


static func load_card(card_id: String) -> CardData:
	var path: String = "res://data/cards/%s.tres" % card_id
	return load(path) if ResourceLoader.exists(path) else null


static func is_decree(entry: String) -> bool:
	return entry.begins_with(DECREE_PREFIX)


## 장착한 칙령 전부 (전투 칸 + 영지 칸, 읽기만: 바꾸려면 battle · home이나 RunState의 함수로)
func equipped() -> Array[String]:
	var list: Array[String] = battle + home
	list.make_read_only()
	return list


## 그 쪽 칸의 목록 (EITHER는 없음 → 빈 목록)
func cells(side: CardData.Slot) -> Array[String]:
	if side == CardData.Slot.BATTLE:
		return battle
	return home if side == CardData.Slot.HOME else [] as Array[String]


## 이 칙령이 끼워진 쪽. 안 끼웠으면 EITHER
func side_of(card_id: String) -> CardData.Slot:
	if battle.has(card_id):
		return CardData.Slot.BATTLE
	return CardData.Slot.HOME if home.has(card_id) else CardData.Slot.EITHER


## 이 칙령을 넣을 수 있는 쪽 (표의 side, 「둘 다」면 전투 먼저)
static func sides_for(card_id: String) -> Array[CardData.Slot]:
	var card: CardData = load_card(card_id)
	var list: Array[CardData.Slot] = []
	for side: CardData.Slot in SIDES:
		if card != null and card.fits(side):
			list.append(side)
	return list


## 목록을 처음부터 제 쪽 칸에 나눠 끼움 (「둘 다」는 자리가 있는 쪽, 전투 먼저). 자리가 없어 남은 것 (옛 저장 · 테스트 영지)
func wear(ids: Array, battle_slots: int = 99, home_slots: int = 99) -> Array[String]:
	battle.clear()
	home.clear()
	var left: Array[String] = []
	for id: String in ids:
		var put: bool = false
		for side: CardData.Slot in sides_for(id):
			if cells(side).size() < (battle_slots if side == CardData.Slot.BATTLE else home_slots):
				cells(side).append(id)
				put = true
				break
		if not put:
			left.append(id)
	return left


## 거울 칙령을 왼쪽 칸 카드로 바꾼 실제로 걸리는 목록. 쪽마다 따로 풂 (그 쪽 맨 왼쪽 거울 · 거울 옆 거울은 아무것도 안 함)
func effective(side: CardData.Slot = CardData.Slot.EITHER) -> Array[String]:
	if side == CardData.Slot.EITHER:
		return effective(CardData.Slot.BATTLE) + effective(CardData.Slot.HOME)
	var row: Array[String] = cells(side)
	var list: Array[String] = []
	for i in row.size():
		if row[i] != MIRROR:
			list.append(row[i])
		elif i > 0 and row[i - 1] != MIRROR:
			list.append(row[i - 1])
	return list


## side를 주면 그 쪽 칸에 걸린 것만 (「둘 다」 칙령은 놓은 쪽 효과만, C-297). 안 주면 아무 쪽
func has(card_id: String, side: CardData.Slot = CardData.Slot.EITHER) -> bool:
	return effective(side).has(card_id)


## 몇 장 걸렸나 (거울 복사 포함)
func copies(card_id: String, side: CardData.Slot = CardData.Slot.EITHER) -> int:
	return effective(side).count(card_id)


func owns(card_id: String) -> bool:
	return battle.has(card_id) or home.has(card_id) or drawer.has(card_id)


func is_plus(card_id: String) -> bool:
	return plus.has(card_id)


## 효과 첫 수치 (장착 안 했으면 0). 성장 카드는 쌓인 만큼 (최대치까지)
func value(card_id: String, side: CardData.Slot = CardData.Slot.EITHER) -> float:
	var n: int = copies(card_id, side)
	if n == 0:
		return 0.0
	var card: CardData = load_card(card_id)
	if card == null:
		return 0.0
	var mult: float = plus_mult if is_plus(card_id) else 1.0
	if card.special == CardData.Special.GROWTH:
		return minf(int(growth.get(card_id, 0)) * card.value * mult, card.value2 * mult) * n
	return card.value * mult * n


## 효과 둘째 수치 (조건 · 대가 · 둘째 효과, 「+」 안 받음). 장착 안 했으면 0
func value2(card_id: String, side: CardData.Slot = CardData.Slot.EITHER) -> float:
	if not has(card_id, side):
		return 0.0
	var card: CardData = load_card(card_id)
	return card.value2 if card != null else 0.0


## 「둘 다」 칙령의 둘째 효과: 거울이 복사하면 그만큼 한 번 더 (C-297)
func value2_all(card_id: String, side: CardData.Slot) -> float:
	return value2(card_id, side) * copies(card_id, side)


## 백분율 효과를 배율로: value 10 → 0.1
func pct(card_id: String) -> float:
	return value(card_id) / 100.0


## 성장 카드에 한 번 쌓기 (장착했을 때만, 최대치를 넘으면 더 안 쌓음). 쌓였으면 true
func grow(card_id: String, times: int = 1) -> bool:
	if not has(card_id) or times <= 0:
		return false
	var card: CardData = load_card(card_id)
	if card == null or card.value <= 0.0:
		return false
	var cap: int = ceili(card.value2 / card.value)
	var now: int = int(growth.get(card_id, 0))
	if now >= cap:
		return false
	growth[card_id] = mini(now + times, cap)
	return true


## 태그별 장수: 두 쪽을 합쳐 (거울 복사는 복사한 카드의 태그)
func tag_counts() -> Dictionary:
	var counts: Dictionary = {}
	for card_id: String in effective():
		var card: CardData = load_card(card_id)
		if card == null:
			continue
		for tag: String in card.tags:
			counts[tag] = int(counts.get(tag, 0)) + 1
	return counts


## 태그 보너스 단계 0 · 2 · 4 · 6 (cards.md 5장)
func tag_level(tag: String) -> int:
	var n: int = int(tag_counts().get(tag, 0))
	return 6 if n >= 6 else (4 if n >= 4 else (2 if n >= 2 else 0))


func to_dict() -> Dictionary:
	return {"battle": battle.duplicate(), "home": home.duplicate(), "drawer": drawer.duplicate(), "plus": plus.duplicate(), "growth": growth.duplicate(), "drawer_bought": drawer_bought}


func load_dict(d: Dictionary) -> void:
	battle.assign(Array(d.get("battle", [])).map(func(x: Variant) -> String: return String(x)))
	home.assign(Array(d.get("home", [])).map(func(x: Variant) -> String: return String(x)))
	legacy.assign(Array(d.get("equipped", [])).map(func(x: Variant) -> String: return String(x)))
	drawer.clear()
	plus.clear()
	for id in d.get("drawer", []):
		drawer.append(String(id))
	for id in d.get("plus", []):
		plus.append(String(id))
	growth = {}
	var saved: Dictionary = d.get("growth", {})
	for key: String in saved:
		growth[key] = int(saved[key])
	drawer_bought = int(d.get("drawer_bought", 0))


## 조건에 맞는 것만 남김
func keep_only(ok: Callable) -> void:
	for list: Array[String] in [battle, home, drawer, plus, legacy]:
		list.assign(list.filter(ok))
