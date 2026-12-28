class_name PixelArt
extends RefCounted
## 도트 그림 1차 (R-11, assets/pixel/). 그림 경로를 한 곳에서 정하고 불러 둔다 (없으면 null → 화면은 예전 도형으로).
## 타일 16×16, 건물 = 칸 수 × 16, 사람 16×24, 늑대 24×16. 그리는 쪽은 칸 크기에 맞춰 늘려 그림 (텍스처 필터 Nearest).

const DIR: String = "res://assets/pixel/%s/%s.png"
## 동료 id → 그림 파일 이름 (companions.csv의 id와 이름이 달라서)
const COMPANION_FILES: Dictionary = {
	"blacksmith": "volk", "hunter": "lira", "tax_officer": "finch", "cook": "martha", "wolf_child": "lu",
	"alchemist": "osric", "priest": "abel", "guard_captain": "garet", "mage": "niel",
}
## 영지 지도 땅 기호 → 타일 ("." 빈 땅은 grass / grass2를 칸마다 섞음)
const GROUND_TILES: Dictionary = {"H": "herb", "M": "mushroom", "F": "forest", "R": "rock", "C": "castle_ground", "X": "ruin"}

static var _cache: Dictionary = {}


static func texture(folder: String, file: String) -> Texture2D:
	var path: String = DIR % [folder, file]
	if not _cache.has(path):
		_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _cache[path]


static func tile(file: String) -> Texture2D:
	return texture("tiles", file)


## 영지 칸 하나의 땅 타일 ("B" 건물 자리는 풀)
static func ground_tile(ch: String, cell: Vector2i) -> Texture2D:
	if GROUND_TILES.has(ch):
		return tile(GROUND_TILES[ch])
	return tile("grass2" if (cell.x * 7 + cell.y * 13) % 5 == 0 else "grass")


static func building(id: String) -> Texture2D:
	return texture("buildings", id)


static func character(file: String) -> Texture2D:
	return texture("characters", file)


static func icon(file: String) -> Texture2D:
	return texture("icons", file)


## ── 네모 칸 3/4 시점 (C-008, assets/pixel/td/): 솟는 건물·나무·바위·벽 + 숲/바위 바닥. 땅은 원래 tiles/ 16×16. 없으면 null → 도형 ──
const TD_DIR: String = "res://assets/pixel/td/%s/%s.png"
## 영지 땅 기호 → 땅 타일 (숲·바위는 바닥만, 나무·바위는 위로 솟는 그림으로 따로)
const TD_GROUND: Dictionary = {"H": ["tiles", "herb"], "M": ["tiles", "mushroom"], "P": ["tiles", "path"],
	"W": ["tiles", "water"], "=": ["tiles", "bridge"], "I": ["td", "rock_floor"],
	"F": ["td", "forest_floor"], "R": ["td", "rock_floor"]}


static func td(folder: String, file: String) -> Texture2D:
	var path: String = TD_DIR % [folder, file]
	if not _cache.has(path):
		_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _cache[path]


## 영지 칸 하나의 땅 ("B" 건물 자리 · "C" 영주 집 자리 · "X" 폐허 자리는 풀)
static func td_ground(ch: String, cell: Vector2i) -> Texture2D:
	if TD_GROUND.has(ch):
		var entry: Array = TD_GROUND[ch]
		return td("tiles", entry[1]) if entry[0] == "td" else tile(entry[1])
	return _grass(cell)


## 빈 풀밭 (2026-12-22): 거의 민무늬, 드문드문 꽃 (grass2) · 밝은 얼룩 (grass3)
static func _grass(cell: Vector2i) -> Texture2D:
	var n: int = absi((cell.x * 73856093) ^ (cell.y * 19349663)) % 97
	var other: Texture2D = tile("grass2") if n < 6 else tile("grass3") if n < 14 else null
	return other if other != null else tile("grass")


static func td_building(id: String) -> Texture2D:
	return td("buildings", id)


## 연구 칸 그림 (C-286): research/<연구 id>.png → 없으면 여는 건물 그림 → 둘 다 없으면 null (화면이 첫 글자로)
static func research_art(d: ResearchData) -> Texture2D:
	var tex: Texture2D = texture("research", d.id)
	if tex == null and not d.opens_building.is_empty():
		tex = td_building(String(d.opens_building[0]))
	for key: String in d.effect:  # 기본 건물의 산출을 올리는 연구 (C-320): 그 건물 그림
		if tex == null and key.begins_with("yield_"):
			tex = td_building(key.trim_prefix("yield_"))
	return tex


## 단계 그림: <건물>_<레벨>.png가 있으면 그것, 없으면 1단계 그림 (C-251)
static func td_level(id: String, level: int) -> Texture2D:
	var tex: Texture2D = td("buildings", "%s_%d" % [id, level]) if level > 1 else null
	return tex if tex != null else td_building(id)


## 영지 지도에 그리는 다 지은 건물 그림: 단계 그림, 방앗간은 날개 없는 몸 (날개는 WorkMotion이 돌려 그림)
static func td_map(id: String, level: int) -> Texture2D:
	var body: Texture2D = td_level("mill_body", level) if id == "mill" else null
	return body if body != null else td_level(id, level)


## 이 레벨의 모습이 그림으로 있나 (테스트가 빠진 그림을 찾음, C-329)
static func has_level_art(id: String, level: int) -> bool:
	return level <= 1 or td("buildings", "%s_%d" % [id, level]) != null


## 솟는 것: tree · tree2 · rock · wall
static func td_object(file: String) -> Texture2D:
	return td("objects", file)


## 그림의 이 자리(그림 안 좌표, 픽셀)가 투명하지 않나 — 솟은 그림 클릭 판정 (C-008). Image는 한 번만 꺼내 둠
static var _images: Dictionary = {}


static func opaque_at(tex: Texture2D, pixel: Vector2) -> bool:
	if tex == null:
		return true
	if not _images.has(tex):
		_images[tex] = tex.get_image()
	var img: Image = _images[tex]
	if img == null:
		return true
	var x: int = clampi(int(pixel.x), 0, img.get_width() - 1)
	var y: int = clampi(int(pixel.y), 0, img.get_height() - 1)
	return img.get_pixel(x, y).a > 0.1


## 영지민 (C-178): 16×32 그림 10명 중 하나를 id로 고정 (성별을 알면 남 · 여 그림에서). characters/residents/
const RESIDENTS_M: Array[String] = ["farmer", "elder", "boy", "smith", "guard"]
const RESIDENTS_F: Array[String] = ["baker", "girl", "weaver", "herbwife", "maid"]


static func servant(id: int, gender: String = "") -> Texture2D:
	return texture("characters/residents", servant_art(id, gender))


## 그 영지민의 그림 이름 (번호로 고정). 나이 범위도 이 이름으로 정함 (C-307)
static func servant_art(id: int, gender: String = "") -> String:
	var pool: Array[String] = RESIDENTS_M if gender == "m" else RESIDENTS_F if gender == "f" else RESIDENTS_M + RESIDENTS_F
	return pool[absi(id * 7 + floori(id / 3.0)) % pool.size()]


## 지하 감옥의 포로 (2026-12-23): 누더기 옷 여섯 가지 중 하나를 포로 번호로 고정 (어떤 적이었든 감옥에선 누더기)
const PRISONER_ARTS: int = 6


static func prisoner(id: int) -> Texture2D:
	return texture("characters/prisoners", "rags%d" % (absi(id) % PRISONER_ARTS + 1))


## 네 방향 시트 (tools/building_art/people.py · art/source/town_companions): 가로 서기 · 걸음 1 · 걸음 2 · 팔 없는 몸, 세로 앞 · 옆 (오른쪽) · 뒤. 그림 이름이 같은 시트 (없으면 null)
## 한 칸 크기는 시트마다 (walk_cell): 영지민 18×29 · 이름 있는 동료 · 미라벨 40×40 (C-230). WALK_CELL은 영지민 몸 (일하는 몸짓 work_motion만 씀)
const WALK_CELL := Vector2(18, 29)
const WALK_COLS: int = 4
const WALK_ROWS: int = 3
enum Look { DOWN, SIDE, UP }
static var _walks: Dictionary = {}


static func walk_sheet(tex: Texture2D) -> Texture2D:
	if tex == null:
		return null
	if not _walks.has(tex):
		var file: String = tex.resource_path.get_file().get_basename()
		_walks[tex] = texture("characters/walk", file) if ResourceLoader.exists("res://assets/pixel/characters/walk/%s.png" % file) else null
	return _walks[tex]


## 시트 한 칸 크기 = 시트 크기 ÷ (4, 3) (C-230)
static func walk_cell(sheet: Texture2D) -> Vector2:
	return WALK_CELL if sheet == null else Vector2(sheet.get_size()) / Vector2(WALK_COLS, WALK_ROWS)


## 시트에서 그 방향(Look) · 칸의 자리 (cell = 한 칸 크기, walk_cell)
static func walk_region(look: int, frame: int, cell: Vector2 = WALK_CELL) -> Rect2:
	return Rect2(Vector2(frame, look) * cell, cell)


## 지도 위 연출 배우 한 명 (map_cutscene · cellar_view): 발 = foot, 도트 하나 = px. a = {dir: 걷는 쪽, moving: 걷는 중}.
## 네 방향 시트가 있으면 걷는 쪽을 보고 발을 바꿔 디딤, 없으면 한 장 그림을 살짝 들썩
static func draw_actor(ci: CanvasItem, tex: Texture2D, foot: Vector2, px: float, a: Dictionary) -> void:
	var moving: bool = bool(a.get("moving", false))
	var dir: Vector2 = a.get("dir", Vector2.DOWN)
	var tick: int = int(Time.get_ticks_msec() / 150.0) % 4
	var sheet: Texture2D = walk_sheet(tex)
	if sheet == null:
		var ts: Vector2 = Vector2(tex.get_size()) * px
		var hop: float = px * float(tick % 2) if moving else 0.0
		ci.draw_texture_rect(tex, Rect2(foot - Vector2(ts.x / 2.0, ts.y + hop), ts), false)
		return
	var look: int = Look.DOWN
	if moving:
		look = Look.SIDE if absf(dir.x) >= absf(dir.y) else Look.UP if dir.y < 0.0 else Look.DOWN
	var frame: int = [1, 0, 2, 0][tick] if moving else 0
	var cell: Vector2 = walk_cell(sheet)
	var size: Vector2 = cell * px
	ci.draw_set_transform(foot, 0.0, Vector2(-1.0 if look == Look.SIDE and dir.x < 0.0 else 1.0, 1.0))
	ci.draw_texture_rect_region(sheet, Rect2(Vector2(-size.x / 2.0, -size.y), size), walk_region(look, frame, cell))
	ci.draw_set_transform(Vector2.ZERO)


## 영지민 움직임 시트 (Aseprite 원본: assets/pixel/characters/src/*_anim.aseprite, 16×24 × 10칸 가로)
## 0 서기 · 1 숨 내쉼 · 2~5 걷기 (발 듦 · 지나감 · 반대 발 · 지나감) · 6 들어 올림 · 7 내리침 · 8 쪼그림 · 9 만세
enum Pose { IDLE, BREATH, WALK1, PASS1, WALK2, PASS2, WIND_UP, STRIKE, CROUCH, CHEER }
const SERVANT_FRAMES: int = 10
static var _frames: Dictionary = {}


## 그 영지민의 움직임 한 칸 (시트가 없으면 예전 한 장 그림)
static func servant_frame(id: int, pose: int) -> Texture2D:
	var file: String = ("servant2" if id % 2 == 1 else "servant") + "_anim"
	var key: String = "%s:%d" % [file, pose]
	if not _frames.has(key):
		var sheet: Texture2D = character(file)
		if sheet == null:
			_frames[key] = servant(id)
		else:
			var atlas := AtlasTexture.new()
			atlas.atlas = sheet
			var w: float = sheet.get_width() / float(SERVANT_FRAMES)
			atlas.region = Rect2(w * clampi(pose, 0, SERVANT_FRAMES - 1), 0, w, sheet.get_height())
			_frames[key] = atlas
	return _frames[key]


## 전투·필드 유닛 그림: 영주 · 동료 · 적 (없으면 null)
static func unit(id: String, is_lord: bool = false) -> Texture2D:
	if is_lord or id == "lord":
		return character("lord")
	if COMPANION_FILES.has(id):
		return texture("companions", COMPANION_FILES[id])
	return texture("enemies", id)


## 관리인의 영지 도트 (C-274): 이름 있는 여섯은 자기 그림 (companions/, 40×40 + 걷기 시트), 이름 없는 ★1~3은 제복 그림 (foreman_*, info = territory.companions[id]), 명인 ★5는 영지민 그림 하나를 id로 고정
static func overseer(id: String, info: Dictionary = {}) -> Texture2D:
	if COMPANION_FILES.has(id):
		return texture("companions", COMPANION_FILES[id])
	if is_foreman(id, info):
		var tex: Texture2D = texture("companions", "foreman_%s_%d" % [foreman_look(id, String(info.get("name", ""))), int(info.star)])
		if tex != null:
			return tex
	return servant(absi(hash(id)))


## 이름 없는 관리인 ★1~3 (art/source/town_foremen): 남색 외투 · 어깨띠 (★ 색) · 받침판. 얼굴은 남 m1~m4 · 여 f1~f4
const FOREMAN_MAX_STAR: int = 3
const FOREMAN_FACES: int = 4
## 영입 쪽지로 오는 네 사람은 이름에 맞는 얼굴
const FOREMAN_NAMED: Dictionary = {"쫓겨난 방앗간 일꾼": "m3", "약초꾼 노파": "f3", "술꾼 목수": "m4", "은퇴한 조련사": "m2"}
const RESIDENT_NAMES: String = "res://data/territory/residents.tres"


static func is_foreman(id: String, info: Dictionary) -> bool:
	return not COMPANION_FILES.has(id) and String(info.get("master", "")) == "" and int(info.get("star", 0)) in range(1, FOREMAN_MAX_STAR + 1)


## 얼굴 이름. 성별은 저장하지 않으므로 이름 목록에서 찾음. 이름 순서로 나눠서 늘 같은 얼굴 (목록에 없는 이름은 id로)
static func foreman_look(id: String, named: String) -> String:
	if FOREMAN_NAMED.has(named):
		return FOREMAN_NAMED[named]
	var table: ResidentTable = load(RESIDENT_NAMES)
	for pair: Array in [["m", table.names], ["f", table.names_f]]:
		var at: int = (pair[1] as PackedStringArray).find(named)
		if at >= 0:
			return "%s%d" % [pair[0], at % FOREMAN_FACES + 1]
	var n: int = absi(hash(id)) % (FOREMAN_FACES * 2)
	return "%s%d" % ["m" if n < FOREMAN_FACES else "f", n % FOREMAN_FACES + 1]


## 작은 얼굴 칸에 넣을 그림 (C-274): 40×40은 손에 든 연장 자리만큼 비어 있어 몸이 작아 보임 → 몸만 잘라 줌
const OVERSEER_FACE := Rect2(8, 4, 24, 36)
static var _faces: Dictionary = {}


static func overseer_face(id: String, info: Dictionary = {}) -> Texture2D:
	var tex: Texture2D = overseer(id, info)
	if tex == null or tex.get_width() < 40:
		return tex
	if not _faces.has(tex):
		var crop := AtlasTexture.new()
		crop.atlas = tex
		crop.region = OVERSEER_FACE
		_faces[tex] = crop
	return _faces[tex]


## 카드의 큰 얼굴 칸 (정사각)에 넣을 머리 · 가슴 (이름 없는 ★1~3)
const FOREMAN_BUST := Rect2(8, 7, 24, 24)


static func foreman_bust(id: String, info: Dictionary) -> Texture2D:
	var crop := AtlasTexture.new()
	crop.atlas = overseer(id, info)
	crop.region = FOREMAN_BUST
	return crop


## 이름 있는 동료의 영지 도트 (C-230, companions/h_bram 등): h = 모험가 한 명 (run.hunter(id)). 모험가 id는 h1 · h2라서 이름 (named)으로 찾음. 없으면 null
static func hunter(h: Dictionary) -> Texture2D:
	var named: String = String(h.get("named", ""))
	return texture("companions", named) if named != "" else null


## 그림을 상자 안에 비율 유지로 넣고 바닥에 붙인 자리 (서 있는 사람·짐승)
static func fit_bottom(tex: Texture2D, box: Rect2) -> Rect2:
	var s: Vector2 = Vector2(tex.get_size())
	var k: float = minf(box.size.x / s.x, box.size.y / s.y)
	var size: Vector2 = s * k
	return Rect2(Vector2(box.position.x + (box.size.x - size.x) / 2.0, box.end.y - size.y), size)
