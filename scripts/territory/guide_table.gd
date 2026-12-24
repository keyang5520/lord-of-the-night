class_name GuideTable
extends Resource
## 세바스의 안내 (C-027 5장 · C-061, data/territory/guide.tres). 글만 데이터, 「언제 · 어디 · 언제 끝」은 코드가 id로 판단.
## steps: 1일 꼭 따라가기 단계 {id, text (고리 옆 한 줄), text2 (있으면: 그 단계의 둘째 모습), text_pick (있으면: 칸 「+」 목록이 열린 뒤, C-101), say (있으면: 단계가 시작될 때 세바스 대화창 대사 목록),
##   done_say (있으면: 그 단계를 해낸 순간 대사)}. 이 순서대로. 대사 앞 「[토빈] 」 = 그 줄은 토빈이 말함 (C-076)
## first: 처음 하는 일 안내 {id, lines (대화창 1~3마디), ring (있으면: 기본 고리 노드 이름)}. TerritoryGuide · 밤 지도 · 전투가 GameState.first(id)로 부름

@export var steps: Array[Dictionary] = []
## 새 이야기 (C-228 · C-267)의 꼭 따라가기: 1일 벌목장 → 나무 모으기 → 움막, 2일 식당 → 창고. after = 이 서장 단계를 끝낸 뒤에 열림
@export var oath_steps: Array[Dictionary] = []
@export var first: Array[Dictionary] = []
