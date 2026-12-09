class_name GuideTable
extends Resource
## 세바스의 안내 고리 단계 (C-027 5장, data/territory/guide.tres). 글 · 세기만 데이터, 「언제 · 어디 · 언제 끝」은 TerritoryGuide가 id로 판단.
## 단계: {id, strength ("hard" 꼭 따라가기 · "soft" 가벼운 안내), text (세바스 한 줄), text2 (있으면: 그 단계의 둘째 모습 — 명단을 연 뒤 · 식당을 짓는 중)}. hard는 이 순서대로, soft는 조건이 맞는 맨 위 하나.

@export var steps: Array[Dictionary] = []
