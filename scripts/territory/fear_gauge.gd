class_name FearGauge
extends HBoxContainer
## 「공포  ♥ [막대] ☠  +12」 한 줄: 밤 지도 왼쪽 위 영주 판. 마우스를 올리면 지금 효과 · 다음 단계 (tip은 영지 위 줄 칸도 같이 씀).

var _bar: ScaleBar
var _value: Label


func _init(bar_width: float = 64.0, font_size: int = 13) -> void:
	name = "ScaleRow"
	add_theme_constant_override("separation", 5)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var title := _word("공포", font_size)
	title.name = "ScaleTitle"
	_word("♥", font_size).add_theme_color_override("font_color", ScaleBar.KIND_COLOR)
	_bar = ScaleBar.new()
	_bar.name = "ScaleBar"
	_bar.custom_minimum_size.x = bar_width
	_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bar)
	_word("☠", font_size).add_theme_color_override("font_color", ScaleBar.FEAR_COLOR)
	_value = _word("", font_size)
	_value.name = "ScaleLabel"


func _word(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label


func show_town(t: TerritoryLogic) -> void:
	_bar.show_town(t)
	_value.text = FearText.num(t.rule_scale)
	tooltip_text = tip(t)


## "공포 +12 · 지금: 보통 / 오르면 무서운 영주 · 내리면 다정한 영주 / 효과 / 다음까지"
static func tip(t: TerritoryLogic) -> String:
	return "%s · 지금: %s\n+ 는 무서운 영주 (☠) · − 는 다정한 영주 (♥). %s\n%s\n%s" % [
		FearText.gauge(t.rule_scale), t.secret.scale_name(), t.secret.drift_text(), t.secret.scale_text(), t.secret.scale_next_text()]
