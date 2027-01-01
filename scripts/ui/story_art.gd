class_name StoryArt
extends RefCounted
## 이야기 장면의 도트 배경 (글 장면 StoryScene · 지도 연출의 식탁 MapCutscene · 서약의 지하 OathScene · 1막 끝이 같이 씀).
## 그림은 assets/pixel/story/ (원본 art/source/story_art · tools/make_story_art.py), 576×324 칸 — 기본 창 1152×648에서 한 칸 = 2픽셀.
## 웹으로 치면 캔버스에 그리는 공용 함수 모음: 그리는 쪽 Control의 _draw()에서 부르고, 움직이려면 매 프레임 queue_redraw().

const CELL := Vector2(576, 324)
## 배경 이름 → 그림 경로 · 물들임. 이름은 data/scenes/*.tres의 bg
const BACKS: Dictionary = {
	"supper": ["res://assets/pixel/story/supper.png", Color.WHITE],
	"cellar": ["res://assets/pixel/story/cellar.png", Color.WHITE],
	"village_night": ["res://assets/pixel/story/gate_home.png", Color.WHITE],
	"gate_home": ["res://assets/pixel/story/gate_home.png", Color.WHITE],
	"gate_day": ["res://assets/pixel/story/gate_day.png", Color.WHITE],
	"gate_dawn": ["res://assets/pixel/story/gate_dawn.png", Color.WHITE],
	"cloister": ["res://assets/pixel/story/cloister.png", Color.WHITE],
	"cloister_candle": ["res://assets/pixel/story/cloister_candle.png", Color.WHITE],
	"fort_hall": ["res://assets/pixel/story/fort_hall.png", Color.WHITE],
	"kale_day": ["res://assets/pixel/story/kale_day.png", Color.WHITE],
	"kale_dawn": ["res://assets/pixel/story/kale_dawn.png", Color.WHITE],
	"ward": ["res://assets/pixel/story/ward.png", Color.WHITE],
	"gate_stone": ["res://assets/pixel/story/gate_stone.png", Color.WHITE],
	"hall": ["res://assets/pixel/story/hall.png", Color.WHITE],
	"march": ["res://assets/pixel/story/march.png", Color.WHITE],
	"archive": ["res://assets/pixel/story/archive.png", Color.WHITE],
	"bandit_camp": ["res://assets/pixel/battle/bg/camp_night.png", Color(0.7, 0.66, 0.78)],
	"workshop_dawn": ["res://assets/pixel/story/gate_arrive.png", Color.WHITE],
	"burning": ["res://assets/cutscene/opening_0.png", Color.WHITE],
}
## 식당: 초의 심지 · 화덕 (그림 도트) · 벽 그림자의 가운데와 바닥
const CANDLES: Array[Vector2] = [Vector2(218, 184), Vector2(309, 190), Vector2(416, 187), Vector2(229, 31), Vector2(259, 36), Vector2(288, 37), Vector2(317, 36), Vector2(346, 31)]
const FIRE_AT := Vector2(16, 142)
const SHADOW_AT := Vector2(341, 8)
## 식탁의 등불: 창턱 · 식탁 가운데 (등 그림의 가운데 아래)
const LAMP_AT: Dictionary = {"sill": Vector2(288, 148), "table": Vector2(288, 194)}
const LAMP_SIZE := Vector2(96, 112)
## 지하의 등 다섯 (매단 곳 x)
const OATH_X: Array[int] = [115, 202, 288, 374, 461]
const OATH_CELL := Vector2(72, 136)
const EMBER := Color("ff4a5e")
const GOLD := Color("ffb43c")

static var _glow: Texture2D
## 불러온 배경을 들고 있음: 그리는 함수에서만 쓰고 놓으면 그림이 지워져 흰 화면이 됨
static var _backs: Dictionary = {}


## 화면을 채우는 배율과 왼쪽 위 (그림 도트 → 화면)
static func fit(view: Vector2) -> Transform2D:
	var k: float = maxf(view.x / CELL.x, view.y / CELL.y)
	return Transform2D(0.0, Vector2(k, k), 0.0, Vector2((view.x - CELL.x * k) / 2.0, 0.0))


static func has(bg: String) -> bool:
	return BACKS.has(bg)


## 배경 한 장. opts = shadow (벽에 진 본모습 0~1) · eyes (그림자의 눈 0~1) · lamp ("sill" · "table") · hung (마을 문에 붉은 등이 걸려 있음) · lit (지하의 켜진 등 수) · fresh (마지막 등이 켜진 정도 0~1)
static func draw(ci: CanvasItem, view: Vector2, bg: String, t: float, opts: Dictionary = {}) -> void:
	ci.draw_rect(Rect2(Vector2.ZERO, view), Color("0a080d"))
	if not BACKS.has(bg):
		return
	var tex: Texture2D = _tex(String(BACKS[bg][0]))
	if tex == null:
		return
	ci.draw_set_transform_matrix(fit(view))
	ci.draw_texture_rect(tex, Rect2(Vector2.ZERO, CELL), false, BACKS[bg][1])
	match bg:
		"supper":
			_supper(ci, t, opts)
		"gate_home", "gate_day", "gate_dawn":
			if bool(opts.get("hung", false)):
				glow(ci, Vector2(288, 104), 116.0, EMBER, (0.6 if bg != "gate_day" else 0.25) + 0.03 * sin(t * 6.0))
				gate_lamp(ci, "lamp", Vector2(240, 44), "red", 10.0 + t)
		"cellar":
			_cellar(ci, t, int(opts.get("lit", 0)), float(opts.get("fresh", 1.0)))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _supper(ci: CanvasItem, t: float, opts: Dictionary) -> void:
	var shade: float = float(opts.get("shadow", 0.0))
	if shade > 0.0:  # 촛불에 흔들리는 그림자: 앞에 앉은 것은 병약한 소녀, 벽에 있는 것은 본모습
		var f: int = int(t / 0.2) % 8
		var at: Vector2 = SHADOW_AT + Vector2(sin(t * 1.7) * 1.5, 0.0).round()
		ci.draw_texture_rect_region(_story("shadow"), Rect2(at, Vector2(235, 178)), Rect2(f * 300, 0, 235, 178), Color(1, 1, 1, shade))
		var eyes: float = float(opts.get("eyes", 0.0))
		if eyes > 0.0:
			ci.draw_texture_rect_region(_story("shadow_eyes"), Rect2(at, Vector2(235, 178)), Rect2(0, 0, 235, 178), Color(1, 1, 1, eyes))
		_again(ci, Rect2(341, 170, 235, 154))  # 식탁은 그림자보다 앞
	glow(ci, FIRE_AT + Vector2(32, 36), 96.0, GOLD, 0.30 + 0.05 * sin(t * 7.0))
	ci.draw_texture_rect_region(_story("supper_fire"), Rect2(FIRE_AT, Vector2(64, 56)), Rect2(int(t / 0.11) % 8 * 64, 0, 64, 56))
	for i in CANDLES.size():
		ci.draw_texture_rect_region(_story("supper_candle"), Rect2(CANDLES[i] - Vector2(20, 30), Vector2(40, 40)), Rect2((int(t / 0.12) + i * 3) % 8 * 40, 0, 40, 40))
	var lamp: String = String(opts.get("lamp", ""))
	if LAMP_AT.has(lamp):
		var foot: Vector2 = LAMP_AT[lamp]
		glow(ci, foot - Vector2(0, 48), 92.0, GOLD, 0.55)
		gate_lamp(ci, "lamp", foot - Vector2(LAMP_SIZE.x / 2.0, LAMP_SIZE.y - 5.0), "gold", t)


## 배경의 한 조각을 다시 그림 (앞에 있는 것)
static func _again(ci: CanvasItem, rect: Rect2) -> void:
	ci.draw_texture_rect_region(_story("supper_front"), rect, rect)


static func _cellar(ci: CanvasItem, t: float, lit: int, fresh: float) -> void:
	for i in OATH_X.size():
		var on: float = 0.0 if i >= lit else (1.0 if i < lit - 1 else fresh)
		if on > 0.0:
			glow(ci, Vector2(OATH_X[i], 138), 84.0, EMBER, on * (0.62 + 0.05 * sin(t * 5.0 + i)))
		var f: int = 0 if on <= 0.0 else (1 + int(on * 6.99) if on < 1.0 else 8 + (int(t / 0.14) + i * 3) % 8)
		ci.draw_texture_rect_region(_story("oath_lamp"), Rect2(Vector2(OATH_X[i] - 36, 36), OATH_CELL), Rect2(Vector2(f * OATH_CELL.x, 0), OATH_CELL))


## 붉은달 성문 등 하나 (그림 도트 자리). look: gold 남작이 든 금빛 불 (흔들리지 않음) · crest 긁힌 자국 아래로 달이 비침 · out 불이 꺼지고 달이 드러남 · red 우리 불이 다시 켜짐.
## t = 이 등이 보인 뒤 흐른 초 — crest · out · red는 1~3초에 걸쳐 바뀜
static func gate_lamp(ci: CanvasItem, kind: String, at: Vector2, look: String, t: float) -> void:
	var gold: float = 1.0
	var red: float = 0.0
	var moon: float = 0.0
	match look:
		"crest":
			moon = clampf((t - 0.5) / 1.4, 0.0, 1.0) * (0.72 + 0.12 * sin(t * 2.4))
		"out":  # 금빛 불이 몇 번 깜박이고 꺼짐 → 긁힌 자국이 부스러지고 붉은 달
			gold = 0.0 if t > 1.1 else clampf(1.25 - t, 0.0, 1.0) * (0.35 if int(t * 11.0) % 3 == 0 else 1.0)
			moon = clampf((t - 1.4) / 1.2, 0.0, 1.0)
		"red":  # 부싯불 두 번 → 붉은 불
			gold = 0.0
			moon = 1.0
			red = 0.0 if t < 0.5 else (0.45 if t < 0.62 else (0.0 if t < 0.95 else clampf(0.5 + (t - 0.95), 0.0, 1.0)))
	_part(ci, kind, "body", at)
	if gold > 0.0:
		_part(ci, kind, "glass_gold", at, gold)
		_part(ci, kind, "flame_gold", at, gold)
	if red > 0.0:
		_part(ci, kind, "glass_red", at, red)
		_part(ci, kind, "flame_red", at, 1.0 if red > 0.4 else 0.0, int(t / 0.13) % 6)
	_part(ci, kind, "bars", at)
	if moon > 0.0:
		_part(ci, kind, "moon", at)
	if moon < 1.0:
		_part(ci, kind, "scratch", at, 1.0 - moon)
	if look == "out" and t > 1.1 and t < 4.0:  # 심지에서 오르는 연기 (2칸 도트)
		var box: Vector2 = _cell(kind)
		for i in 7:
			var up: float = (t - 1.1) * 26.0 - i * 5.0
			if up > 0.0 and up < 60.0:
				ci.draw_rect(Rect2((at + Vector2(box.x * 0.5 + sin(up * 0.16 + i) * 5.0, box.y * 0.62 - up)).round(), Vector2(2, 2)), Color(0.75, 0.73, 0.82, 0.5 * (1.0 - up / 60.0)))


static func _cell(kind: String) -> Vector2:
	var body: Texture2D = _story(kind + "_body")
	return body.get_size() if body != null else LAMP_SIZE


static func _part(ci: CanvasItem, kind: String, part: String, at: Vector2, alpha: float = 1.0, frame: int = 0) -> void:
	var box: Vector2 = _cell(kind)
	var tex: Texture2D = _story("%s_%s" % [kind, part])
	if tex != null and alpha > 0.0:
		ci.draw_texture_rect_region(tex, Rect2(at, box), Rect2(Vector2(frame * box.x, 0), box), Color(1, 1, 1, alpha))


## 계단으로 옅어지는 빛 (도트 그림에 맞게 부드러운 번짐을 안 씀)
static func glow(ci: CanvasItem, at: Vector2, radius: float, color: Color, power: float) -> void:
	if _glow == null:
		var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				var d: float = Vector2(x - 31.5, y - 31.5).length() / 32.0
				img.set_pixel(x, y, Color(1, 1, 1, ceilf((1.0 - d) * 6.0) / 6.0 * 0.5 if d < 1.0 else 0.0))
		_glow = ImageTexture.create_from_image(img)
	ci.draw_texture_rect(_glow, Rect2(at - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, Color(color, clampf(power, 0.0, 1.0)))


## 마주 앉은 두 사람: 왼쪽 손님 · 오른쪽 미라벨. 발밑 (floor_y)까지 서고, 말하지 않는 쪽은 어둡게. height = 초상 높이
static func person(ci: CanvasItem, view: Vector2, who: String, face: String, left: bool, floor_y: float, height: float, lit: bool, margin: float = 0.03) -> bool:
	var tex: Texture2D = Portraits.texture(Portraits.face_of(who, face))
	if tex == null:
		return false
	var wide: float = height * float(tex.get_width()) / float(tex.get_height())
	var x: float = view.x * margin if left else view.x * (1.0 - margin) - wide
	var tint: Color = Color.WHITE if lit else Color(0.56, 0.5, 0.6)
	ci.draw_texture_rect(tex, Rect2(Vector2(x, floor_y - height).round(), Vector2(wide, height)), false, tint)
	return true


static func _story(id: String) -> Texture2D:
	return PixelArt.texture("story", id)


static func _tex(path: String) -> Texture2D:
	if not _backs.has(path):
		_backs[path] = load(path) if ResourceLoader.exists(path) else null
	return _backs[path]
