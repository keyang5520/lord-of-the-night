class_name VillageMood
extends RefCounted
## 자애와 공포가 마을에 남긴 모습 (RulePath.of를 매번 읽음, 저장 없음).
## 자애: 집마다 덧창이 열리고 꽃 상자 · 영주 집 문 앞에 들꽃 병과 작은 등. 공포: 덧창이 닫히고 문에 마늘 타래 · 영주 집 앞은 비어 있음.
## 그림 = assets/pixel/td/mood/<집>_love · _fear · gift (art/source/ruins/mood.lua). 집 그림과 크기가 같아 그대로 겹침.

const DIR: String = "res://assets/pixel/td/mood/"

static var _art: Dictionary = {}


static func _tex(file: String) -> Texture2D:
	if not _art.has(file):
		var path: String = DIR + file + ".png"
		_art[file] = load(path) if ResourceLoader.exists(path) else null
	return _art[file]


## 다 지은 집 하나 (집이 아니면 그림이 없어 안 그림). 밤 창 불빛 뒤에 불러야 닫힌 덧창이 불빛을 가림
static func home(ci: CanvasItem, path: String, tex: Texture2D, rect: Rect2, tint: Color, row: float = -1.0) -> void:
	if path == "" or tex == null:
		return
	var over: Texture2D = _tex("%s_%s" % [tex.resource_path.get_file().get_basename(), path])
	if over != null:
		BodyHole.paint(ci, over, rect, tint, row)


## 영주 집 문 앞 선물 (자애만). px = 도트 하나의 화면 크기
static func gift(ci: CanvasItem, path: String, rect: Rect2, px: float, alpha: float) -> void:
	var tex: Texture2D = _tex("gift") if path == "love" else null
	if tex != null:
		var size: Vector2 = tex.get_size() * px
		ci.draw_texture_rect(tex, Rect2(Vector2(rect.get_center().x - size.x / 2.0, rect.end.y - size.y * 0.6), size), false, Color(1, 1, 1, alpha))
