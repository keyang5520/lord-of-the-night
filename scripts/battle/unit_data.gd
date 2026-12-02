class_name UnitData
extends Resource
## 유닛(영주·동료·적)의 기본 수치. data/ 아래 .tres 파일로 만들어서 쓴다.

@export var display_name: String = ""
@export var color: Color = Color.GRAY
@export var max_hp: int = 10
@export var max_mp: int = 0
@export var attack: int = 1
@export var defense: int = 0
@export var speed: int = 1
## 영주: 스킬에 피를 쓰고, 쓰러지면 게임 오버
@export var is_lord: bool = false
@export var can_be_charmed: bool = true
@export var basic_attack: SkillData
@export var skills: Array[SkillData] = []
@export var weaknesses: Array[BattleTypes.Element] = []
