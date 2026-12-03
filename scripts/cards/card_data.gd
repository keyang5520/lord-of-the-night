class_name CardData
extends Resource
## 특성화 카드 하나 (cards.md, card-list.md). 낮 카드 5장 + 밤 카드 5장 장착하는 패시브.
## data/cards/*.tres는 tools/csv_to_tres.gd가 docs/data/cards.csv에서 만든다.
## 효과(effect_text)는 아직 문장 그대로 — 연결 구현(통합 체크리스트 3-2) 때 부품으로 나눈다.

enum Kind { DAY, NIGHT }

@export var id: String = ""
@export var display_name: String = ""
@export var kind: Kind = Kind.DAY
## 등급: 스킬 카드와 같은 일반·고급·희귀·유니크
@export var grade: BattleTypes.Grade = BattleTypes.Grade.COMMON
## 태그 (blood, fear, trade, defense, night, kin …) — 태그 시너지 (cards.md)
@export var tags: PackedStringArray = []
## 역할 분류 (주민, 건설, 영주, 파티 …) — 화면에서 묶어 보기용
@export var role: String = ""
@export_multiline var effect_text: String = ""
@export var proto: bool = false
