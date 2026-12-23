class_name StoryData
extends Resource
## 동료 사연 퀘스트 하나 (C-203 4-3): 함께 이긴 전투 수가 차면 사연 자리가 생김 → 낮 준비 → 밤 전투 → (★3이면 갈래 선택) → 다음 새벽 승급.
## data/stories/*.tres는 tools/csv_to_tres.gd가 docs/data/stories.csv에서 만든다 (직접 고치지 않음). 제목 · 글 · 값은 전부 임시.

@export var id: String = ""
## 이름 있는 동료 id (hunters.csv) · 이 사연으로 오르는 ★ (2 · 3)
@export var hunter: String = ""
@export var to_star: int = 2
@export var title: String = ""
## 열리는 조건: 함께 이긴 전투 수 (★2로 합류한 동료는 wins_star2) · 동료 레벨
@export var wins: int = 4
@export var wins_star2: int = 4
@export var min_level: int = 0
## 사연 자리: 띠 (1 = 그 영지 줄기 1 ~ 5칸 · 2 = 8 ~ 14칸) · 영지
@export var band: int = 1
@export var realm: String = "west"
## 낮 준비: "pay:자원:n;자원:n" 치름 · "show:gold:n" 가지고만 있으면 됨 · "level:건물:n" · "spar" 대련장에서 하루 (피로 +). "|" = 둘 중 하나
@export var prep: String = ""
@export var prep_text: String = ""
## 밤 전투: 무대 틀 · 적
@export var stage: String = ""
@export var enemies: PackedStringArray = []
## ★3 사연의 선택 (가 = a · 나 = b): 이름 · 글 · 곁들이는 값 "gold:80;rage:west:5;suspicion:5;scale:-5;happy:3;flag:이름"
@export var a_name: String = ""
@export var a_text: String = ""
@export var a_effect: String = ""
@export var b_name: String = ""
@export var b_text: String = ""
@export var b_effect: String = ""
## 사연 자리가 생길 때 세바스 한 줄 · 일지에 보이는 줄거리
@export var open_line: String = ""
@export var tale: String = ""


func has_choice() -> bool:
	return to_star >= 3 and a_name != "" and b_name != ""
