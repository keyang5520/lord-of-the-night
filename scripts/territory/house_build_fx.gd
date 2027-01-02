class_name HouseBuildFx
extends RefCounted
## 승급 연출의 「성 짓기」 그림 (C-308): 나무 비계가 서고 → 옛 집이 위부터 헐리고 → 새 성이 아래부터 쌓이고 → 비계가 걷히며 「쿵」.
## 진짜 공사가 아님 (게임 시간 · 건축공 · 재료를 안 씀). 의식의 힘으로 연출 안에서 바로 지어지는 그림만.
## GridView가 영주 집 자리에서 부름: draw(grid, 옛 그림, 새 그림, 바닥, k) — k = MapCutscene 「house」 단계의 진행 0 ~ 1.

## 연출 길이 (초, StageUpScene이 house 단계에 그대로 넣음)와 그 안의 때
const SECONDS: float = 4.4
const SCAFFOLD_UP: float = 0.5
const TEAR_END: float = 1.4
const BUILD_END: float = 3.6
const SCAFFOLD_DOWN: float = 4.1
## 한 번에 헐리고 쌓이는 높이 (그림 도트)
const ROW: int = 8
## 비계: 새 성보다 좌우로 넓은 도트 · 가로대 간격 · 기둥 수
const SCAFFOLD_PAD: float = 6.0
const RAIL_GAP: float = 30.0
const POSTS: int = 4
const WOOD: Color = Color("be864e")
const WOOD_DARK: Color = Color("966238")
const WOOD_LINE: Color = Color("301c1e")
const DUST: Color = Color(0.72, 0.7, 0.68)
const SPARK: Color = Color(1.0, 0.86, 0.45)
## 흔들림 세기 (1배에서 픽셀): 헐릴 때 · 끝의 「쿵」 (0.3초에 0으로)
const SHAKE_TEAR: float = 1.0
const SHAKE_THUD: float = 3.0
const STARS: int = 10


## 그림 속 의뢰 게시판 네모 (C-336): 그림 이름 → 왼쪽 x · 위 y · 폭 · 높이 (도트). 지도 배율을 곱해 누르는 자리로 씀
const BOARD_BOX: Dictionary = {"manor_board": Rect2(62, 102, 32, 38), "castle_board": Rect2(94, 113, 38, 58), "castle_3_board": Rect2(98, 198, 46, 46)}


## 영주 집 그림 이름: 1단계 큰 집 · 2단계 작은 돌성 · 3단계 밤의 성 (그림 파일이 없으면 2단계 성).
## board = 의뢰 게시판이 붙었나 (C-336): 붙었으면 같은 크기의 「_board」 그림 (지도 · 영주 집 창 · 승급 연출 모두 이 함수로)
static func art(stage: int, board: bool = false) -> String:
	var base: String = "manor"
	if stage > 1:
		base = "castle_3" if stage >= 3 and PixelArt.td_building("castle_3") != null else "castle"
	return base + "_board" if board and PixelArt.td_building(base + "_board") != null else base


## 진행 k (0 ~ 1)일 때 흔들림 세기
static func shake_level(k: float) -> float:
	var sec: float = k * SECONDS
	if sec >= SCAFFOLD_DOWN:
		return SHAKE_THUD * clampf(1.0 - (sec - SCAFFOLD_DOWN) / (SECONDS - SCAFFOLD_DOWN), 0.0, 1.0)
	return SHAKE_TEAR if sec >= SCAFFOLD_UP and sec < TEAR_END else 0.0


## 밤 창 불빛이 켜지는 때인가 (「쿵」부터)
static func lights_on(k: float) -> bool:
	return k * SECONDS >= SCAFFOLD_DOWN


## 옛 집에서 헐려 없어진 높이 · 새 성이 쌓인 높이 (그림 도트, ROW씩)
static func torn_px(k: float, old_h: float) -> float:
	var f: float = clampf((k * SECONDS - SCAFFOLD_UP) / (TEAR_END - SCAFFOLD_UP), 0.0, 1.0)
	return old_h if f >= 1.0 else minf(floorf(f * old_h / ROW) * ROW, old_h)


static func built_px(k: float, new_h: float) -> float:
	var f: float = clampf((k * SECONDS - TEAR_END) / (BUILD_END - TEAR_END), 0.0, 1.0)
	return new_h if f >= 1.0 else minf(floorf(f * new_h / ROW) * ROW, new_h)


## foot = 영주 집 바닥의 화면 사각형, s = 그림 도트 하나의 화면 크기. 두 그림은 바닥 아래 끝 · 가운데에 맞춤
static func draw(ci: CanvasItem, old_tex: Texture2D, new_tex: Texture2D, foot: Rect2, s: float, k: float, alpha: float = 1.0) -> void:
	if old_tex == null or new_tex == null:
		return
	var sec: float = k * SECONDS
	var base := Vector2(foot.get_center().x, foot.end.y)
	var old_size: Vector2 = old_tex.get_size()
	var new_size: Vector2 = new_tex.get_size()
	var tint := Color(1, 1, 1, alpha)
	# 옛 집: 위에서 아래로 헐림
	var torn: float = torn_px(k, old_size.y)
	if torn < old_size.y:
		ci.draw_texture_rect_region(old_tex, Rect2(base.x - old_size.x * s / 2.0, base.y - (old_size.y - torn) * s, old_size.x * s, (old_size.y - torn) * s),
			Rect2(0, torn, old_size.x, old_size.y - torn), tint)
		if torn > 0.0:
			_puffs(ci, base + Vector2(0, -(old_size.y - torn) * s), old_size.x * s, s, sec, DUST, false)
	# 새 성: 아래에서 위로 쌓임
	var built: float = built_px(k, new_size.y)
	if built > 0.0:
		ci.draw_texture_rect_region(new_tex, Rect2(base.x - new_size.x * s / 2.0, base.y - built * s, new_size.x * s, built * s),
			Rect2(0, new_size.y - built, new_size.x, built), tint)
		if built < new_size.y:
			_puffs(ci, base + Vector2(0, -built * s), new_size.x * s, s, sec, DUST, true)
	# 비계: 아래에서 위로 서고, 위에서 아래로 걷힘
	var up: float = clampf(sec / SCAFFOLD_UP, 0.0, 1.0) if sec < BUILD_END else clampf(1.0 - (sec - BUILD_END) / (SCAFFOLD_DOWN - BUILD_END), 0.0, 1.0)
	if up > 0.0:
		_scaffold(ci, base, (new_size.x + SCAFFOLD_PAD * 2.0) * s, (maxf(old_size.y, new_size.y) + 4.0) * s, s, up, alpha)
	# 「쿵」: 발밑 먼지가 퍼지고 금빛 별이 퍼졌다 사라짐
	if sec >= SCAFFOLD_DOWN:
		var f: float = clampf((sec - SCAFFOLD_DOWN) / (SECONDS - SCAFFOLD_DOWN), 0.0, 1.0)
		for i in 8:
			var side: float = -1.0 if i % 2 == 0 else 1.0
			var at: Vector2 = base + Vector2(side * (new_size.x * 0.5 * s * (0.35 + 0.75 * f) + i * s), -f * (2.0 + i % 3) * s)
			ci.draw_rect(Rect2(at, Vector2(3.0, 3.0) * s), Color(DUST, 0.75 * (1.0 - f) * alpha))
		var mid: Vector2 = base + Vector2(0, -new_size.y * s * 0.5)
		for i in STARS:
			var dir := Vector2(cos(TAU * i / STARS + 0.3), sin(TAU * i / STARS + 0.3) * 0.8)
			var at: Vector2 = mid + dir * new_size.x * s * (0.45 + 0.4 * f)
			var arm: float = roundf(1.0 + 2.0 * sin(PI * f)) * s
			var col := Color(SPARK, (1.0 - f) * alpha)
			ci.draw_rect(Rect2(at - Vector2(arm, s / 2.0), Vector2(arm * 2.0, s)), col)
			ci.draw_rect(Rect2(at - Vector2(s / 2.0, arm), Vector2(s, arm * 2.0)), col)


## 헐리는 줄 · 쌓이는 줄의 먼지 네모 (쌓일 때는 금빛 불티도)
static func _puffs(ci: CanvasItem, mid: Vector2, width: float, s: float, sec: float, col: Color, sparks: bool) -> void:
	var beat: int = floori(sec / 0.08)
	for i in 7:
		var h: int = absi((beat + i * 31) * 7349 + i * 9151)
		var x: float = mid.x - width / 2.0 + width * float(h % 100) / 100.0
		var lift: float = float((h / 100) % 5) * s
		ci.draw_rect(Rect2(Vector2(x, mid.y - lift - s), Vector2(2.0, 2.0) * s), Color(col, 0.55 + 0.1 * (i % 3)))
		if sparks and i % 2 == 0:
			ci.draw_rect(Rect2(Vector2(x + 3.0 * s, mid.y - lift - 4.0 * s), Vector2(s, s)), Color(SPARK, 0.9))


## 나무 비계: 기둥 · 가로대 · 비스듬한 버팀목. up = 선 높이 비율 (아래부터)
static func _scaffold(ci: CanvasItem, base: Vector2, width: float, height: float, s: float, up: float, alpha: float) -> void:
	var top: float = base.y - height * up
	var left: float = base.x - width / 2.0
	var gap: float = width / float(POSTS - 1)
	var post_w: float = 2.0 * s
	var line := Color(WOOD_LINE, alpha)
	var rails: int = floori(height / (RAIL_GAP * s))
	for r in range(1, rails + 1):  # 버팀목 → 가로대 → 기둥 순서로 겹침
		var y: float = base.y - r * RAIL_GAP * s
		if y < top:
			break
		for i in POSTS - 1:
			var lean: bool = (i + r) % 2 == 0  # 칸마다 번갈아 기울어짐
			var from := Vector2(left + gap * (i if lean else i + 1) + post_w / 2.0, y + RAIL_GAP * s)
			var to := Vector2(left + gap * (i + 1 if lean else i) + post_w / 2.0, y)
			ci.draw_line(from, to, Color(WOOD_DARK, alpha), maxf(s, 1.0))
		ci.draw_rect(Rect2(left - s, y - s, width + post_w, 3.0 * s), line)
		ci.draw_rect(Rect2(left, y, width + post_w - 2.0 * s, s), Color(WOOD, alpha))
	for i in POSTS:
		var x: float = left + gap * i
		ci.draw_rect(Rect2(x - s, top - s, post_w + 2.0 * s, base.y - top + s), line)
		ci.draw_rect(Rect2(x, top, post_w, base.y - top), Color(WOOD, alpha))
		ci.draw_rect(Rect2(x + post_w - s, top, s, base.y - top), Color(WOOD_DARK, alpha))
