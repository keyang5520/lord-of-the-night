extends SceneTree
## 이름을 바꾸거나 지웠을 때 화면이 조용히 깨지는 것을 막는 검사.
## 1) 타입을 모르는 채 멤버를 부르는 곳이 scripts/ · autoload/에 없어야 함 (있으면 없는 이름을 불러도 실행 전엔 모름).
##    경고 둘을 오류로 켜고 파일마다 다시 컴파일 → 걸리면 SCRIPT ERROR가 찍혀 실행기가 실패로 봄
## 2) 다른 객체의 `_비공개` 이름을 부르지 않음 (자기 클래스의 객체는 됨)

func _initialize() -> void:
	await process_frame
	var files: Array[String] = []
	var stack: Array[String] = ["res://scripts", "res://autoload"]
	while not stack.is_empty():
		var d: String = stack.pop_back()
		for sub in DirAccess.get_directories_at(d):
			stack.append(d + "/" + sub)
		for f in DirAccess.get_files_at(d):
			if f.ends_with(".gd"):
				files.append(d + "/" + f)
				load(d + "/" + f)
	for key: String in ["unsafe_method_access", "unsafe_property_access"]:
		ProjectSettings.set_setting("debug/gdscript/warnings/" + key, 2)
	ProjectSettings.settings_changed.emit()
	await process_frame
	var bad: int = 0
	var outside := RegEx.create_from_string(r"(\w+|\))\.(_[a-z]\w*)")
	var text_part := RegEx.create_from_string(r'"(\\.|[^"\\])*"')
	for path in files:
		var source: String = FileAccess.get_file_as_string(path)
		if (load(path) as GDScript).reload(true) != OK:
			bad += 1
			print("  FAIL 타입: ", path)
		var line_no: int = 0
		for line in source.split("\n"):
			line_no += 1
			for m in outside.search_all(text_part.sub(line, '""', true).get_slice("#", 0)):
				if m.get_string(1) not in ["self", "super"] and not _own(source, m.get_string(2)):
					bad += 1
					print("  FAIL 비공개 이름: %s:%d %s" % [path, line_no, m.get_string()])
	print("파일 %d개 · 걸린 곳 %d" % [files.size(), bad])
	quit(1 if bad > 0 else 0)


## 이 파일이 가진 이름인가 (자기 클래스의 다른 객체를 만들 때)
func _own(source: String, member: String) -> bool:
	return RegEx.create_from_string(r"(?m)^(static )?(func|var|@onready var) %s\b" % member).search(source) != null
