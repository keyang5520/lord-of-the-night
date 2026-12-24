class_name CardData
extends Resource
## 칙령 카드 하나 (cards.md, card-list.md, C-055). 영주가 영지와 밤 전체에 거는 장착형 패시브 (전투 칸 3 + 영지 칸 3 · 서랍 4, C-297).
## data/cards/*.tres는 tools/csv_to_tres.gd가 docs/data/cards.csv에서 만든다.
## 효과는 RunState.edict_value(id)로 각 시스템이 확인한다 (장착 안 했으면 0, 「+」면 ×1.5, 거울 칙령이 복사하면 한 번 더).

## 언제 걸리나: 낮 · 밤 · 둘 다 (자료용. 화면에는 끼우는 쪽 side를 보여 줌, C-297)
enum When { DAY, NIGHT, BOTH }
## 특별한 카드: 성장(쓸수록 쌓임) · 대가(강하지만 손해) · 복사(거울 칙령)
enum Special { NONE, GROWTH, COST, COPY }

## 끼우는 쪽 (C-297): 전투 칸 · 영지 칸 · 둘 다 (놓은 쪽 효과만). 규칙 함수에 EITHER를 주면 「아무 쪽」
enum Slot { BATTLE, HOME, EITHER }

const SIDE_NAMES: Array[String] = ["전투", "영지", "전투 · 영지"]
const SPECIAL_NAMES: Array[String] = ["", "성장", "대가", "복사"]
## 태그 4종 (cards.md 5장)
const TAG_NAMES: Dictionary = {"blood": "피", "prosperity": "번영", "shadow": "그림자", "dominion": "군림"}
const TAG_ICONS: Dictionary = {"blood": "🩸", "prosperity": "⚒", "shadow": "🌑", "dominion": "👑"}

@export var id: String = ""
@export var display_name: String = ""
@export var when: When = When.BOTH
@export var side: Slot = Slot.EITHER
## 등급: 일반 · 고급 · 희귀 · 유니크
@export var grade: BattleTypes.Grade = BattleTypes.Grade.COMMON
## 태그 blood · prosperity · shadow · dominion — 2장 · 4장 · 6장 보너스 (cards.md 5장)
@export var tags: PackedStringArray = []
@export var special: Special = Special.NONE
## 효과 수치 (문구의 첫 숫자). 「+」 강화면 ×1.5
@export var value: float = 0.0
## 두 번째 수치 (성장 카드는 최대치, 대가 카드는 대가, 나머지는 조건 · 둘째 효과). 「+」에도 그대로
@export var value2: float = 0.0
@export_multiline var effect_text: String = ""


## 이 쪽 칸에 끼울 수 있나
func fits(to: Slot) -> bool:
	return side == Slot.EITHER or side == to


func tag_text() -> String:
	var parts: PackedStringArray = []
	for tag: String in tags:
		parts.append("%s %s" % [TAG_ICONS.get(tag, ""), TAG_NAMES.get(tag, tag)])
	return " · ".join(parts)
