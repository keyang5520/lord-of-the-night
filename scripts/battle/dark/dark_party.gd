class_name DarkParty
extends RefCounted
## 전투가 런에서 받는 것 (RunState.battle_party가 채움). 전투 규칙은 런을 모름

## EncounterData.party와 같은 차례. null = 부상으로 이번 밤엔 못 나감
var units: Array[UnitData] = []
var hp: Array[int] = []
var lord_level: int = 1
## 지닐 수 있는 피 (0 = 규칙의 blood_max)
var blood_max: int = 0
## 낚아채기 강화 (C-308): {cd · pow · blood: 고른 횟수}
var snatch_up: Dictionary = {}
## 피 보상을 정하는 영지 단계 (0 = 영지 없음)
var blood_stage: int = 0
