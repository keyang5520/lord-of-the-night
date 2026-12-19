class_name Portraits
## 대화창 초상 일러스트 (C-155): 표정 id → 그림. 표는 data/ui/portraits.json, 그림은 tools/make_portraits.gd가 만듦.
## 세바스는 늘 왼쪽 · 미라벨 (표정 6)은 늘 오른쪽. 그림이 없으면 null → 화면은 도형으로.

const TABLE: String = "res://data/ui/portraits.json"
## 미라벨 대사에 표정이 없을 때
const MIRABEL_DEFAULT: String = "troubled"

static var _paths: Dictionary = {}
static var _cache: Dictionary = {}


static func paths() -> Dictionary:
	if _paths.is_empty():
		var f := FileAccess.open(TABLE, FileAccess.READ)
		if f != null:
			var d: Variant = JSON.parse_string(f.get_as_text())
			if d is Dictionary:
				for k: String in d:
					if not k.begins_with("_"):
						_paths[k] = String(d[k])
	return _paths


## 말하는 사람 · 표정 id → 쓸 표정 id (세바스는 sebas 하나, 미라벨은 없으면 기본)
static func face_of(who: String, face: String = "") -> String:
	if who == "sebas":
		return "sebas"
	if who == "mirabel":
		return face if paths().has(face) and face != "sebas" else MIRABEL_DEFAULT
	return face


## 왼쪽에 서는가 (세바스 · 그 밖은 왼쪽, 미라벨만 오른쪽)
static func on_left(who: String) -> bool:
	return who != "mirabel"


static func texture(face: String) -> Texture2D:
	if _cache.has(face):
		return _cache[face]
	var path: String = String(paths().get(face, ""))
	var tex: Texture2D = null
	if path != "":
		if ResourceLoader.exists(path):
			tex = load(path) as Texture2D
		elif FileAccess.file_exists(path):  # 아직 가져오기 전 (.import 없음): 그림 파일을 바로 읽음
			var img := Image.load_from_file(ProjectSettings.globalize_path(path))
			if img != null and not img.is_empty():
				tex = ImageTexture.create_from_image(img)
	_cache[face] = tex
	return tex
