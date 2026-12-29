extends "res://tests/support/town_test.gd"
## 「공포」 글: 보이는 부호 (+ 가 더 무서움) · 플레이어 글에 옛 이름 「저울」이 안 남았나

## 스토리 쪽에서 같이 고치는 글 (심부름 표 · 칙령 표). 고치면 여기서 지움
const LATER: Array[String] = ["res://data/run/errands.tres", "res://data/cards/bonfire_festival.tres", "res://data/cards/iron_curfew.tres", "res://data/cards/willing_tribute.tres"]
## 물건으로서의 저울 (물물교환 장면)
const REAL_SCALES: String = "저울도 말도 없다"


func _tests() -> void:
	_run("부호: 안쪽 − (공포)가 보이는 +", _test_sign)
	_run("플레이어 글에 「저울」이 없음", _test_no_old_name)


func _test_sign() -> void:
	_check(FearText.num(-12) == "+12" and FearText.num(5) == "−5" and FearText.num(0) == "0", "−12 → +12 · +5 → −5 · 0")
	var t: TerritoryLogic = _flat()
	t.rule_scale = -30
	t.add_scale(-10, "처형")
	_check(t.rule_scale == -40, "안쪽 값은 그대로 (−40)")
	_check(t.scale_line() == "공포 +30 → +40 (공포) · 처형 +10", "새벽 한 줄: %s" % t.scale_line())
	_check(FearText.stage_range(t.rules, -1) == "+10 ~ +19", "엄격 범위: %s" % FearText.stage_range(t.rules, -1))
	var gauge := FearGauge.new()
	gauge.show_town(t)
	_check((gauge.get_node("ScaleLabel") as Label).text == "+40" and gauge.tooltip_text.begins_with("공포 +40"), "막대 옆 숫자 · 툴팁")
	gauge.free()
	t.rule_scale = 35
	_check(t.secret.scale_next_text() == "「공포」 영주까지 +55", "자애에서 남은 값: %s" % t.secret.scale_next_text())


func _test_no_old_name() -> void:
	var bad: Array[String] = []
	var quoted := RegEx.create_from_string("\"[^\"]*저울[^\"]*\"")
	for path in _files("res://scripts", [".gd"]) + _files("res://autoload", [".gd"]):
		for line in FileAccess.get_file_as_string(path).split("\n"):
			var code: String = line.strip_edges()
			if code.begins_with("#") or code.begins_with("@export_group"):
				continue
			var hit: RegExMatch = quoted.search(code.get_slice("  #", 0))
			if hit != null and not hit.get_string().contains(REAL_SCALES):
				bad.append("%s: %s" % [path, hit.get_string()])
	for path in _files("res://data", [".tres", ".json"]):
		if not LATER.has(path) and FileAccess.get_file_as_string(path).contains("저울"):
			bad.append(path)
	_check(bad.is_empty(), "옛 이름이 남은 곳: %s" % [bad])


func _files(dir: String, ends: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for sub in DirAccess.get_directories_at(dir):
		out.append_array(_files(dir.path_join(sub), ends))
	for file in DirAccess.get_files_at(dir):
		if ends.any(func(e: String) -> bool: return file.ends_with(e)):
			out.append(dir.path_join(file))
	return out
