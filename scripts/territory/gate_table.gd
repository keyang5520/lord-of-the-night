class_name GateTable
extends Resource
## 갈림길 면접 글 (residents.md 9장, screens.md ⑲, C-020). data/territory/gate.tres. 대사는 미확정 (writer가 다듬을 것).

## 솜씨 id → 지원자 한마디 후보
@export var quotes: Dictionary = {}
## 피 맛 id → 세바스의 귓속말 후보
@export var whispers: Dictionary = {}
## 수상한 지원자 [{id, title, quote, whisper, trait, stars, suspicion, tip}] — 효과는 GateLogic이 id로 (clerk = 감찰 질문 하나를 미리 알려 줌)
@export var suspicious: Array[Dictionary] = []
## 특별 지원자 (동료) {유닛 id: {name, quote, whisper, tip, needs: 이 건물이 있어야 옴}}. 언제 오는지는 런 (RunPlan.interview_recruits)
@export var companions: Dictionary = {}
## 부부 · 가족 카드의 한 줄 사연 (C-031 ④, 가안 — writer)
@export var stories: PackedStringArray = PackedStringArray()
