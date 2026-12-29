class_name ResearchData
extends Resource
## 연구 한 칸 (C-154, docs/data/research.csv → data/research/<id>.tres). 지하 연구실 연구 나무 (1막 나무 21칸 · 6줄 · 갈래 3, C-170 · C-180).
## 규칙은 ResearchLogic, 화면은 ResearchWindow.

@export var id: String = ""
@export var display_name: String = ""
## 칸 아이콘 자리에 쓰는 글자 하나 (그림 단계 전)
@export var glyph: String = ""
## 나무 줄 (1부터, 위 → 아래) · 가로 자리 (0 ~ 1 비율)
@export var row: int = 1
@export var col: float = 0.5
## 연구 창 갈래 (C-180): material 재료 · 쇠 / life 살림 · 돌봄 / food 먹거리 · 사냥 / home 주거 / blood 피 (지하실 시설, C-201) · 갈래 안 줄 (0부터) · 왼쪽 → 오른쪽 칸 (1~8, 5부터 1승급 · 7부터 2승급 · 8부터 3승급)
@export var lane: String = "material"
@export var lane_row: int = 0
@export var step: int = 1
## 앞 칸: 이 중 하나만 끝나도 연구할 수 있음 (비면 처음 칸)
@export var parents: PackedStringArray = []
## 끝나면 여는 것: 건물 id들 · 업그레이드 키 (steel_upgrades · clinic_lv2) · 효과 {키: 값}
@export var opens_building: PackedStringArray = []
@export var opens_upgrade: String = ""
@export var effect: Dictionary = {}
## 재료 (자원 id → 수, 「연구하기」를 누를 때 한꺼번에 냄)
@export var cost: Dictionary = {}
## 연구 시간 (게임 시간, 세바스 혼자)
@export var hours: int = 1
## 지하 연구실 레벨 (2 = 무너진 벽을 치워야 함)
@export var lab_level: int = 1
## 영지 단계 (2 = 1승급 뒤 · 3 = 2승급 뒤 · 4 = 3승급 뒤)
@export var need_stage: int = 1
@export var note: String = ""
## 나오는 막 (C-170: 「마력」 = 2막). ResearchLogic.ACT보다 크면 나무에 안 그리고 세지도 않음
@export var act: int = 1
