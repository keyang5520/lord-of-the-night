class_name DawnAlerts
extends RefCounted
## 결산 창 「오늘 챙길 일」 (C-203, screens.md ⑦): 어젯밤 문장에서 놓치면 안 되는 것만 골라 짧은 카드로.
## 표는 data/territory/dawn_alerts.json (위에 있을수록 먼저): find 정규식 · tag · title · sub · go.
## {1} = 정규식 묶음, {1이} = 묶음 + 이/가. title이 없으면 첫 문장, sub가 없으면 괄호 속 글.

const PATH: String = "res://data/territory/dawn_alerts.json"


## [{tag, title, sub, go, name, line}] (name = 첫 묶음: 사람 이름 등, line = 원래 문장)
static func pick(lines: Array[String]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var used: Dictionary = {}
	for rule: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(PATH)):
		var regex := RegEx.create_from_string(String(rule.find))
		for line in lines:
			if used.has(line):
				continue
			var text: String = line.trim_prefix("세바스: ").trim_prefix("⚠ ")
			var hit: RegExMatch = regex.search(text)
			if hit == null:
				continue
			used[line] = true
			var note: String = text.substr(text.find("(") + 1, text.rfind(")") - text.find("(") - 1) if text.contains("(") and text.rfind(")") > text.find("(") else ""
			out.append({"tag": _fill(String(rule.tag), hit), "title": _fill(String(rule.get("title", _first(text))), hit), "sub": _fill(String(rule.get("sub", note)), hit),
				"go": String(rule.go), "name": hit.get_string(1) if hit.get_group_count() > 0 else "", "line": line})
	return out


static func _first(text: String) -> String:
	var end: int = text.find(". ")
	return text if end < 0 else text.left(end)


static func _fill(text: String, hit: RegExMatch) -> String:
	for i in range(1, hit.get_group_count() + 1):
		text = text.replace("{%d이}" % i, BattleTypes.josa(hit.get_string(i), "이", "가")).replace("{%d}" % i, hit.get_string(i))
	return text
