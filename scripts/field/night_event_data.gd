class_name NightEventData
extends Resource
## 밤 지도의 글 이벤트 하나 (C-049, field-play.md 6장). data/night_events/*.tres는 tools/csv_to_tres.gd가
## docs/data/night_events.csv에서 만든다. 글은 가안 (writer 몫).

@export var id: String = ""
@export var display_name: String = ""
## 몇 단계 지역에 나오나 (0 = 나그네처럼 따로 놓는 것)
@export var stage: int = 1
## 무작위로 고를 때 가중치
@export var weight: int = 10
## "traveler" = 나그네 핀 전용, "pin" = 고정 핀 전용, "" = 아무 때나
@export var condition: String = ""
@export_multiline var text: String = ""
## 공통 단추 [지나간다]를 안 붙임 (C-307, 교회 순찰대): 선택지 중 하나를 꼭 골라야 함
## [{text, minutes, effects: {blood, gold, suspicion, lord_hp_pct, residents: [최소, 최대], battle: "적|적", ambush: %, captive, loyalty, report}}]
@export var choices: Array[Dictionary] = []
## true = 대가를 꼭 골라야 하는 이벤트 (C-310, 교회 순찰대): 창에 [지나간다]가 안 붙고, 하나를 고를 때까지 옆 칸 이동 · 귀환을 못 함
@export var must_choose: bool = false
