class_name MemoryVeil
extends ColorRect
## 회상 (MapCutscene의 memory 단계): 지도 위에 덮어 거의 흑백으로 보이게 하고, 열고 닫을 때 하얗게 번쩍임.

const FLASH_SECONDS: float = 0.45
const SHADER: Shader = preload("res://scripts/territory/memory_veil.gdshader")

var flash: float = 0.0


func _init() -> void:
	name = "MemoryVeil"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var look := ShaderMaterial.new()
	look.shader = SHADER
	material = look
	visible = false


## on = 회상으로, 아니면 지금으로. 건너뛰는 중이면 번쩍이지 않음
func turn(on: bool, blink: bool) -> void:
	flash = 1.0 if blink else 0.0
	visible = on or blink
	(material as ShaderMaterial).set_shader_parameter("gray", 1.0 if on else 0.0)
	(material as ShaderMaterial).set_shader_parameter("flash", flash)


func _process(delta: float) -> void:
	if flash <= 0.0:
		return
	flash = move_toward(flash, 0.0, delta / FLASH_SECONDS)
	(material as ShaderMaterial).set_shader_parameter("flash", flash)
	if flash <= 0.0 and float((material as ShaderMaterial).get_shader_parameter("gray")) <= 0.0:
		visible = false
