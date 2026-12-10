class_name CardData
extends Resource
## 칙령 카드 하나 (cards.md, card-list.md). 영주가 영지와 밤 전체에 거는 장착형 패시브 (칸 3 → 6, C-047).
## data/cards/*.tres는 tools/csv_to_tres.gd가 docs/data/cards.csv에서 만든다.
## 효과(effect_text)는 문장 그대로, 효과는 RunState.has_edict(id)로 각 시스템이 확인한다.
## proto = 지금 보상으로 나오는 카드 (cards.md 7장 첫 10장).

## 낮 / 밤 구분은 C-047에서 한 묶음이 되어 쓰지 않음 (CSV 열만 남음, 30장 목록 때 정리)
enum Kind { DAY, NIGHT }

@export var id: String = ""
@export var display_name: String = ""
@export var kind: Kind = Kind.DAY
## 등급: 스킬 카드와 같은 일반·고급·희귀·유니크
@export var grade: BattleTypes.Grade = BattleTypes.Grade.COMMON
## 태그 blood · fear · shadow (피 · 공포 · 그림자) — 2장 · 4장 보너스 (cards.md 5장)
@export var tags: PackedStringArray = []
## 역할 분류 (주민, 건설, 영주, 파티 …) — 화면에서 묶어 보기용
@export var role: String = ""
@export_multiline var effect_text: String = ""
@export var proto: bool = false
