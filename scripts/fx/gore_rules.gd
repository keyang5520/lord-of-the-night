class_name GoreRules
extends Resource
## 고어 연출 수치 (C-013 B안). data/ui/gore_rules.tres에서 조정한다. 규칙 값(흡혈·시체·사건)은 필드·영지 rules에.

const PATH: String = "res://data/ui/gore_rules.tres"

@export_group("화면 효과 (셰이더)")
## 채도 낮춤 0~1 (빨강은 red_keep만큼 살려 둠: 피·장미·촛불만 튀게)
@export var day_desaturate: float = 0.6
@export var night_desaturate: float = 0.35
@export var battle_desaturate: float = 0.0
@export var red_keep: float = 0.85
## 낮: 누렇고 병든 햇빛 (곱하는 색, 섞는 정도)
@export var day_tint: Color = Color(0.95, 0.88, 0.62)
@export var day_tint_mix: float = 0.6
## 밤: 더 어둡게 (0~1)
@export var night_darken: float = 0.18
@export var day_darken: float = 0.12
## 가장자리 어둡게 (0~1)
@export var day_vignette: float = 0.6
@export var night_vignette: float = 0.7
@export var battle_vignette: float = 0.35
## 아주 옅은 붉은 노이즈
@export var noise: float = 0.035
## 갈증 (영주 HP 50%↓ · 30%↓): 가장자리 붉음, 30%↓은 심장 박동처럼 깜빡 (초당 박동)
@export var thirst_edge_1: float = 0.35
@export var thirst_edge_2: float = 0.65
@export var thirst_pulse_per_second: float = 1.3

@export_group("전투")
## 칠 때 튀는 핏방울 수 (치명타면 ×crit_splat_mult)
@export var splat_min: int = 3
@export var splat_max: int = 6
@export var crit_splat_mult: int = 2
## 치명타: 멈춤(초) · 빨간 번쩍(0~1) · 흔들림(픽셀)
@export var hitstop_seconds: float = 0.1
@export var crit_flash: float = 0.35
@export var crit_shake: float = 5.0
## 피 없는 적 (뼛가루·돌가루): enemies.csv의 faction
@export var bloodless_factions: PackedStringArray = ["undead", "construct", "spirit"]

@export_group("색")
@export var blood_color: Color = Color(0.62, 0.03, 0.06)
@export var dried_blood_color: Color = Color(0.32, 0.08, 0.08)
## 「피 연출」을 끄면 피 대신 회색 먼지
@export var dust_color: Color = Color(0.55, 0.53, 0.5)
@export var bone_dust_color: Color = Color(0.82, 0.8, 0.72)


static var _cached: GoreRules = null


static func get_rules() -> GoreRules:
	if _cached == null:
		_cached = load(PATH) if ResourceLoader.exists(PATH) else GoreRules.new()
	return _cached


## 핏자국·피 튀김 색 (「피 연출」이 꺼져 있으면 회색 먼지). dried = 말라붙은 피
func blood(dried: bool = false) -> Color:
	if not GoreRules.gore_on():
		return dust_color
	return dried_blood_color if dried else blood_color


## 설정 「피 연출」 (GameState가 없으면 켬)
static func gore_on() -> bool:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null or not tree.root.has_node("GameState"):
		return true
	return bool(tree.root.get_node("GameState").get("gore"))


## 「피 연출」 바꾸기 (GameState가 settings.cfg에 저장)
static func set_gore_on(on: bool) -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree != null and tree.root.has_node("GameState"):
		tree.root.get_node("GameState").call("set_gore", on)
