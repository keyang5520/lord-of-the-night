class_name EdictSet
extends RefCounted
## 영주가 가진 칙령 (cards.md): 제단에 건 것 (한 줄, 순서 = 칸 자리) · 서랍 · 「+」 · 오늘 내린 칙령.
## RunState와 TerritoryLogic이 같은 객체를 나눠 써서, 걸면 영지에도 바로 듣는다 (웹으로 치면 공유 스토어).
## 규칙 한 문장: 걸려 있던 칙령은 하루에 한 장만 내릴 수 있다 (빈 칸에 거는 것 · 자리 옮기기는 언제나).
## 방금 건 칙령은 INK분 동안 먹이 안 말라 그냥 뗄 수 있고, 방금 내린 칙령도 그 안에 다시 걸면 안 내린 것으로 친다 (잘못 눌렀을 때).

const MIRROR: String = "mirror_edict"
const DECREE_PREFIX: String = "decree:"
## 먹이 마르는 시간 (게임 분)
const INK: int = 30
## 태그 보너스가 켜지는 장수: 2장 「버릇」 · 3장 「칭호」
const HABIT: int = 2
const TITLE: int = 3
## 태그 → 칭호 · 2장 · 3장 글 · 칭호를 얻었을 때 세바스의 말. 수치는 TerritoryRules edict_* · DarkRules edict_*
static var BONUS: Dictionary = GameText.dict("edict_set", "BONUS")

## 제단에 건 칙령 id (칸 순서대로)
var worn: Array[String] = []
## 서랍: 칙령 id 또는 "decree:포고id"
var drawer: Array[String] = []
## 「+」 강화한 칙령 id (한 번만)
var plus: Array[String] = []
## 서재에서 넓힌 서랍 칸 수
var drawer_bought: int = 0
var plus_mult: float = 1.5
## 2막: 정체가 드러남 → 의심에 기대던 칙령이 새 뜻으로 (저장 안 함, SecretLogic.revealed가 넣어 줌)
var revealed: bool = false
## 오늘 건 칙령 id → 건 때 (게임 분) · 마지막으로 내린 날과 때와 칙령
var hung: Dictionary = {}
var down_day: int = -1
var down_at: int = -1
var down_id: String = ""


static func load_card(card_id: String) -> CardData:
	var path: String = "res://data/cards/%s.tres" % card_id
	return load(path) if ResourceLoader.exists(path) else null


static func is_decree(entry: String) -> bool:
	return entry.begins_with(DECREE_PREFIX)


## 제단에 건 칙령 전부 (읽기만: 바꾸려면 RunState.spoils의 함수로)
func equipped() -> Array[String]:
	var list: Array[String] = worn.duplicate()
	list.make_read_only()
	return list


## 목록을 처음부터 다시 걺. 없는 칙령 · 자리가 없어 남은 것을 돌려줌 (옛 저장 · 테스트 영지)
func wear(ids: Array, slots: int = 99) -> Array[String]:
	worn.clear()
	hung.clear()
	var left: Array[String] = []
	for id: String in ids:
		if load_card(id) != null and worn.size() < slots:
			worn.append(id)
		else:
			left.append(id)
	return left


## 거울을 바로 앞 칸의 칙령으로 바꾼, 실제로 걸리는 목록 (첫 칸의 거울은 쉼)
func effective() -> Array[String]:
	var list: Array[String] = []
	for i in worn.size():
		if worn[i] != MIRROR:
			list.append(worn[i])
		elif i > 0:
			list.append(worn[i - 1])
	return list


func has(card_id: String) -> bool:
	return copies(card_id) > 0


## 몇 장 걸렸나 (거울 복사 포함)
func copies(card_id: String) -> int:
	return effective().count(card_id)


func owns(card_id: String) -> bool:
	return worn.has(card_id) or drawer.has(card_id)


func is_plus(card_id: String) -> bool:
	return plus.has(card_id)


## 효과 첫 수치 (안 걸었으면 0)
func value(card_id: String) -> float:
	var n: int = copies(card_id)
	var card: CardData = load_card(card_id) if n > 0 else null
	return (card.open_value if changed(card) else card.value) * (plus_mult if is_plus(card_id) else 1.0) * n if card != null else 0.0


## 효과 둘째 수치 (조건 · 대가 · 둘째 효과, 「+」 안 받음). 안 걸었으면 0
func value2(card_id: String) -> float:
	var card: CardData = load_card(card_id) if has(card_id) else null
	if card == null:
		return 0.0
	return card.open_value2 if changed(card) else card.value2


## 정체가 드러나 뜻이 바뀐 칙령인가
func changed(card: CardData) -> bool:
	return revealed and card.open_text != ""


## 지금 뜻의 카드 글
func text_of(card: CardData) -> String:
	if card == null:
		return ""
	return card.open_text if changed(card) else card.effect_text


## 태그별 장수 (거울은 복사한 카드의 태그)
func tag_counts() -> Dictionary:
	return _count_tags(effective())


static func _count_tags(ids: Array[String]) -> Dictionary:
	var counts: Dictionary = {}
	for card_id: String in ids:
		var card: CardData = load_card(card_id)
		if card == null:
			continue
		for tag: String in card.tags:
			counts[tag] = int(counts.get(tag, 0)) + 1
	return counts


## 태그 보너스 단계: 0 · 2 (버릇) · 3 (칭호)
func tag_level(tag: String) -> int:
	return level_of(int(tag_counts().get(tag, 0)))


static func level_of(n: int) -> int:
	return TITLE if n >= TITLE else (HABIT if n >= HABIT else 0)


## 지금 부르는 이름 ("" = 아직 없음)
func title() -> String:
	for tag: String in BONUS:
		if tag_level(tag) >= TITLE:
			return String(BONUS[tag].title)
	return ""


# ── 하루에 한 장 ──────────────────────────────────────

## 이 칙령을 지금 내릴 수 있나. now = 게임 분 (날 × 1440 + 시각)
func can_take_down(card_id: String, now: int) -> bool:
	return worn.has(card_id) and (_wet(card_id, now) or down_day != now / 1440)


## 방금 걸어 먹이 안 마름
func _wet(card_id: String, now: int) -> bool:
	return hung.has(card_id) and now - int(hung[card_id]) < INK and now >= int(hung[card_id])


## 내림 (칸에서는 부른 쪽이 뺌)
func note_down(card_id: String, now: int) -> void:
	if not _wet(card_id, now):
		down_day = now / 1440
		down_at = now
		down_id = card_id
	hung.erase(card_id)


## 걺. 방금 내린 것을 다시 걸면 안 내린 것으로
func note_up(card_id: String, now: int) -> void:
	if card_id == down_id and now - down_at < INK and now >= down_at:
		down_day = -1
		down_id = ""
	else:
		hung[card_id] = now


func to_dict() -> Dictionary:
	return {"worn": worn.duplicate(), "drawer": drawer.duplicate(), "plus": plus.duplicate(), "drawer_bought": drawer_bought,
		"hung": hung.duplicate(), "down_day": down_day, "down_at": down_at, "down_id": down_id}


## 전투 칸 · 영지 칸이 따로이던 저장은 이어서 한 줄로 (넘치는 것은 Spoils.fit_slots가 서랍으로)
func load_dict(d: Dictionary) -> void:
	var row: Array = d.get("worn", Array(d.get("battle", [])) + Array(d.get("home", [])))
	worn.assign(row.map(func(x: Variant) -> String: return String(x)))
	drawer.assign(Array(d.get("drawer", [])).map(func(x: Variant) -> String: return String(x)))
	plus.assign(Array(d.get("plus", [])).map(func(x: Variant) -> String: return String(x)))
	drawer_bought = int(d.get("drawer_bought", 0))
	hung = {}
	var saved: Dictionary = d.get("hung", {})
	for key: String in saved:
		hung[key] = int(saved[key])
	down_day = int(d.get("down_day", -1))
	down_at = int(d.get("down_at", -1))
	down_id = String(d.get("down_id", ""))


## 조건에 맞는 것만 남김 (데이터에서 없어진 칙령을 조용히 버릴 때)
func keep_only(ok: Callable) -> void:
	for list: Array[String] in [worn, drawer, plus]:
		list.assign(list.filter(ok))
