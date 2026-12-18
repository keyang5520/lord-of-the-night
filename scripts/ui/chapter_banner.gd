class_name ChapterBanner
extends Control
## 서장 장 제목 (C-139): 화면 가운데 큰 글 1.5초, 누르면 바로 넘김. 떠 있는 동안 영지 시계 멈춤 (영지 화면이 _cutscene으로 둠)

signal finished

const SECONDS: float = 1.5

var _left: float = SECONDS


func setup(text: String) -> void:
	name = "ChapterBanner"
	process_mode = Node.PROCESS_MODE_ALWAYS  # 세바스 대화창이 트리를 멈춰도 1.5초는 흐름
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var label := Label.new()
	label.name = "ChapterTitle"
	label.text = text
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 40)
	label.add_theme_color_override("font_color", Color("f1c40f"))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		close()


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed:
		close()


func close() -> void:
	if is_queued_for_deletion():
		return
	finished.emit()
	queue_free()
