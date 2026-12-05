class_name ScreenFx
extends CanvasLayer
## 화면 전체 효과 층 (C-013). 웹으로 치면 화면 위에 덮는 CSS filter 레이어.
## 월드 위 · HUD 아래에 둔다 (layer 1, HUD는 2). mode: "day" 영지 · "night" 필드 · "battle" 전투
## thirst_ratio(영주 HP 비율)를 매 프레임 넣으면 갈증 가장자리가 붉어지고, flash()로 치명타 번쩍

const SHADER: Shader = preload("res://scripts/fx/screen_fx.gdshader")

var mode: String = "day"
## 영주 HP / 최대 HP (1이면 갈증 없음)
var thirst_ratio: float = 1.0
var _rect: ColorRect
var _mat: ShaderMaterial
var _flash: float = 0.0
var _time: float = 0.0


func _init(p_mode: String = "day") -> void:
	mode = p_mode
	layer = 1
	name = "ScreenFx"


func _ready() -> void:
	_rect = ColorRect.new()
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_rect.material = _mat
	add_child(_rect)
	_apply()


## 치명타: 빨갛게 번쩍 (세기 0~1, 0.25초에 사라짐)
func flash(strength: float = -1.0) -> void:
	_flash = maxf(_flash, strength if strength >= 0.0 else GoreRules.get_rules().crit_flash)


## 지금 갈증 가장자리 세기 (0 · 1단계 · 2단계 깜빡) — 테스트용
func thirst_amount() -> float:
	var g: GoreRules = GoreRules.get_rules()
	var b: BattleRules = _battle_rules()
	if thirst_ratio <= b.thirst_ratio_2:
		var beat: float = pow(absf(sin(_time * PI * g.thirst_pulse_per_second)), 6.0)
		return g.thirst_edge_2 * (0.7 + 0.3 * beat)
	if thirst_ratio <= b.thirst_ratio_1:
		return g.thirst_edge_1
	return 0.0


func _process(delta: float) -> void:
	_time += delta
	_flash = maxf(_flash - delta * 4.0, 0.0)
	_apply()


func _apply() -> void:
	if _mat == null:
		return
	var g: GoreRules = GoreRules.get_rules()
	var day: bool = mode == "day"
	var night: bool = mode == "night"
	_mat.set_shader_parameter("desaturate", g.day_desaturate if day else (g.night_desaturate if night else g.battle_desaturate))
	_mat.set_shader_parameter("red_keep", g.red_keep)
	_mat.set_shader_parameter("tint", g.day_tint)
	_mat.set_shader_parameter("tint_mix", g.day_tint_mix if day else 0.0)
	_mat.set_shader_parameter("darken", g.night_darken if night else (g.day_darken if day else 0.0))
	_mat.set_shader_parameter("vignette", g.day_vignette if day else (g.night_vignette if night else g.battle_vignette))
	_mat.set_shader_parameter("noise", g.noise)
	_mat.set_shader_parameter("thirst", thirst_amount())
	_mat.set_shader_parameter("flash", _flash)


static var _battle: BattleRules = null


## 갈증 기준 (전투 규칙과 같은 50% · 30%)
static func _battle_rules() -> BattleRules:
	if _battle == null:
		_battle = load("res://data/battle/rules.tres") if ResourceLoader.exists("res://data/battle/rules.tres") else BattleRules.new()
	return _battle
