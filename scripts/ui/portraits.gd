class_name Portraits
## 대화창 초상 일러스트 (C-155): 표정 id → 그림. 표는 data/ui/portraits.json, 그림은 tools/make_portraits.gd가 만듦.
## 도트 초상 (사용자 그림 2장 + 표정): 세바스 6 · 미라벨 8. 세바스는 늘 왼쪽 · 미라벨은 늘 오른쪽. 그림이 없으면 null → 화면은 도형으로.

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


## 세바스 표정 별칭 (글 장면 「sebas/cough」 같은 옛 이름 → 도트 표정)
const SEBAS_ALIAS: Dictionary = {"cough": "sebas_stern", "happy": "sebas_smile", "weak": "sebas_worried"}
## 미라벨 표정 별칭 (글 장면의 옛 이름)
const MIRABEL_ALIAS: Dictionary = {"fang": "smug", "cry": "troubled", "weak": "cough", "happy": "laugh"}


## 말하는 사람 · 표정 id → 쓸 표정 id (세바스는 sebas · sebas_<표정>, 미라벨은 없으면 기본)
## 세바스 표정은 "smile" · "sebas_smile" 둘 다 받음
static func face_of(who: String, face: String = "") -> String:
	if who == "sebas":
		if face.begins_with("sebas_") and paths().has(face):
			return face
		if paths().has("sebas_" + face):
			return "sebas_" + face
		return String(SEBAS_ALIAS.get(face, "sebas"))
	if who == "mirabel":
		face = String(MIRABEL_ALIAS.get(face, face))
		return face if paths().has(face) and not face.begins_with("sebas") else MIRABEL_DEFAULT
	return who if face == "" and paths().has(who) else face  # 감찰관 오토 · 서기 루카는 표정 하나 (C-209)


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
