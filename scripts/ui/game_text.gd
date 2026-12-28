class_name GameText
extends RefCounted
## 긴 대사 · 글 표를 data/text/<스크립트 이름>.json에서 읽음. 스크립트에는 이름과 쓰는 법만 남김.
## 쓰는 법: static var TALKS: Dictionary = GameText.dict("lie_thread", "TALKS")

const DIR: String = "res://data/text/%s.json"

static var _files: Dictionary = {}


static func table(file: String, key: String) -> Variant:
	if not _files.has(file):
		_files[file] = _whole(JSON.parse_string(FileAccess.get_file_as_string(DIR % file)))
	assert((_files[file] as Dictionary).has(key), "data/text/%s.json에 %s가 없음" % [file, key])
	return (_files[file] as Dictionary)[key]


static func dict(file: String, key: String) -> Dictionary:
	return table(file, key)


static func list(file: String, key: String) -> Array:
	return table(file, key)


static func lines(file: String, key: String) -> PackedStringArray:
	return PackedStringArray(list(file, key))


static func texts(file: String, key: String) -> Array[String]:
	var out: Array[String] = []
	out.assign(list(file, key))
	return out


static func rows(file: String, key: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.assign(list(file, key))
	return out


static func pairs(file: String, key: String) -> Array[Array]:
	var out: Array[Array] = []
	out.assign(list(file, key))
	return out


## JSON은 수를 모두 소수로 읽음 → 정수로 되돌림
static func _whole(value: Variant) -> Variant:
	if value is float and is_equal_approx(value, roundf(value)):
		return int(value)
	if value is Dictionary:
		var made: Dictionary = {}
		for key: Variant in value:
			made[key] = _whole((value as Dictionary)[key])
		return made
	if value is Array:
		return (value as Array).map(_whole)
	return value
