class_name SecretTable
extends Resource
## 정체와 의심 · 제국 감찰 글 (residents.md 10장, day-events.md 8장, day-play.md 12장, C-020). data/territory/secret.tres.
## 대사는 미확정 (writer가 다듬을 것). 수치는 TerritoryRules, 효과는 SecretLogic이 id로 처리한다.

## 의심 사건 [{id, text, a, a_tip, b, b_tip}] — 목록 순서 = 지금 있는 사건 5개
@export var events: Array[Dictionary] = []
## 의심 단계 (0 = 0~29 · 1 = 30~59 · 2 = 60~99) → 영지민 일지 · 소문 줄 후보
@export var rumors: Array[PackedStringArray] = []
## 「공공연한 비밀」이 된 날의 영지민 회의 · 그 뒤 일지 줄
@export var open_secret_lines: PackedStringArray = []
@export var open_secret_log: String = ""
## 감찰 체크리스트 6칸 [{id, text}] (id: population · housed · gate · suspicion · fatigue · satiety)
@export var checklist: Array[Dictionary] = []
## 감찰관 이름과 장면 줄
@export var inspector: String = ""
@export var arrival_lines: PackedStringArray = []
## 질문 3개 [{check, q, ok, bad}] — check = 체크리스트 id. ✔면 ok, ✖면 bad 답만 고를 수 있음
@export var questions: Array[Dictionary] = []
## 통과 · 6칸 전부 · 실패 · 저녁 식사 예 / 아니오 · 포탈 열림 줄
@export var pass_line: String = ""
@export var perfect_line: String = ""
@export var fail_line: String = ""
@export var dine_yes_line: String = ""
@export var dine_no_line: String = ""
@export var after_line: String = ""
@export var crowd_line: String = ""
## 영지 이름 기본값 제안 3개
@export var name_ideas: PackedStringArray = []
