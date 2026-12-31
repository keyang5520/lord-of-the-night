class_name FestivalTable
extends Resource
## 광장 축제 (C-068) 대사 · 연출 값 (data/territory/festival.tres). 대사는 가안 — writer가 채움.
## 굴리는 확률 · 시각 · 효과는 rules.tres (TerritoryRules), 여기는 글과 연출 길이만.

## 18:00 세바스 질문 · [열어 준다] · [오늘은 안 된다] 뒤 한 줄
@export var question: String = "마을 사람들이 광장에서 축제를 열고 싶어 합니다. 축제를 여시겠습니까?"
## 질문 아래 작은 글 · 연 밤에 갈림길이나 포탈을 누르면
@export var question_note: String = "열면 오늘 밤은 사냥을 나갈 수 없습니다."
@export var closed_line: String = "오늘 밤은 축제입니다. 내일 나가시지요."
@export var yes_line: String = "그럼 등불을 걸겠습니다. 인간들은 노래 몇 곡에 일 년 치 시름을 잊지요."
@export var no_line: String = "알겠습니다. 오늘은 일찍 재우겠습니다."
## 축제 중 머리 위 말풍선 (모인 사람만, 화면에 동시 bubble_max개)
@export var bubbles: Array[String] = []
## 고백 컷인 대사 [[왼쪽, 오른쪽], …] (무작위)
@export var confess_lines: Array = []
## 연출 (초): 오픈 첫 번째 · 두 번째부터 / 고백 컷인 첫 쌍 · 두 번째 쌍부터 · 등불 수 · 폭죽 수
@export var open_seconds: float = 2.0
@export var open_short_seconds: float = 1.0
@export var confess_seconds: float = 3.0
@export var confess_short_seconds: float = 1.0
@export var lanterns: int = 10
@export var fireworks: int = 3
