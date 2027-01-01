class_name DarkHud
extends RefCounted
## 새 전투 화면의 도트 그리기 도구 (C-215): 색 · 글꼴 · 그림 · 상자 · 막대 · 키 표시. 규칙은 모름, 화면 (DarkBattleScene)이 부름.
## 웹으로 치면 공용 CSS + 작은 그리기 함수 묶음. 좌표는 도트 단위: 한 도트 = 화면 U 픽셀 (창 1152 = 768 도트).

const U: float = 1.5
const ART: String = "res://assets/pixel/battle/"
const GLYPH: String = "res://assets/pixel/night_map/icons/"

const DARK := Color("0b0812")
const PANEL := Color("1e1729")
const PANEL_HI := Color("2a2140")
const WELL := Color("120d1c")
const INK := Color("ece6f5")
const SUB := Color("b9aecb")
const DIM := Color("8a7fa0")
const SILVER := Color("c9d3e6")
const SILVER_HI := Color("e9eef8")
const SILVER_LOW := Color("5c6480")
const OFF := Color("4a4458")
const GOLD := Color("ffd76b")
const RED := Color("ff6478")
const BLOOD := Color("a8202f")
const READY := Color("8fe0ff")

## 스킬 갈래 → [바탕, 윗빛, 줄]. 갈래: 장막 veil · 송곳니 fang · 유혹 charm · 군림 rule
const BRANCH: Dictionary = {
	"veil": [Color("2b2a66"), Color("3d3c8c"), Color("8f8af0")],
	"fang": [Color("54142a"), Color("7c1f38"), Color("ff6a78")],
	"charm": [Color("4c1c54"), Color("6c2a74"), Color("ff9ade")],
	"rule": [Color("54380f"), Color("7a5418"), Color("ffd45a")],
}
const SKILL_BRANCH: Dictionary = {
	"dh_veil": "veil", "dh_snuff": "veil", "dh_mist": "veil", "dh_eclipse": "veil",
	"dh_stroke": "fang", "dh_mark": "fang", "dh_fang": "fang", "dh_trail": "fang",
	"dh_whisper": "charm", "dh_tether": "charm", "dh_puppet": "charm",
	"dh_bless": "rule", "dh_oath": "rule", "dh_dread": "rule", "dh_frenzy": "rule",
	"a2_leash": "charm", "a2_wall": "veil",
}
## 칸 (51 도트)에 안 들어가는 이름은 짧게. 툴팁에는 온 이름
const SHORT: Dictionary = {"dh_snuff": "삼키기", "dh_tether": "올가미", "dh_dread": "돌아보지", "a2_leash": "목줄", "a2_wall": "울타리"}
## 동료 칸 바탕 (재주별) [바탕, 윗빛]
const ALLY_TINT: Dictionary = {
	"trap": [Color("2c4a34"), Color("3e6846")], "pull": [Color("2a3f6c"), Color("3c5890")], "torch_shot": [Color("1e4c50"), Color("2c6a6c")],
	"aid": [Color("40385e"), Color("5c5284")], "grab": [Color("3c2650"), Color("58386e")],
	"howl": [Color("3a4250"), Color("566074")], "drum": [Color("503a26"), Color("74563a")], "shade": [Color("3a3a48"), Color("585870")],
}
const TALENT_HELP: Dictionary = {
	"trap": "적 앞 어둠에 덫을 놓아요. 밟으면 다치고 기절한 뒤 발이 묶여요", "pull": "불빛 안의 적을 도발해 어둠으로 끌고 나와요",
	"torch_shot": "적이 든 횃불을 쏴서 떨어뜨려요", "grab": "달아나는 적에게 달려가 붙잡아요",
	"aid": "가장 다친 동료의 HP를 채우고, 향 연기로 어둠을 만들어요",
	"howl": "가까운 짐승과 늑대인간을 울음으로 굳혀요. 어둠 속에서는 더 세게 때려요", "drum": "북을 쳐서 동료 모두의 공격을 잠깐 올려요",
	"shade": "방패를 세워 등 뒤에 어둠을 만들어요",
}

## 글 종류 → [글꼴, 크기]. 창 1152에서 또렷한 크기만 씀 (갈무리 14 = 15px · 9의 두 배 = 20px · 11 굵게의 배수)
const FONTS: Dictionary = {
	"s": ["res://assets/fonts/Galmuri14.ttf", 15], "t": ["res://assets/fonts/Galmuri9.ttf", 20],
	"m": ["res://assets/fonts/Galmuri11-Bold.ttf", 24], "l": ["res://assets/fonts/Galmuri11-Bold.ttf", 36],
}

static var _tex: Dictionary = {}
static var _fonts: Dictionary = {}


static func font(kind: String) -> Font:
	if not _fonts.has(kind):  # 붙들고 있어야 함: 놓으면 글자 그림이 지워져 흰 네모로 나옴
		_fonts[kind] = load(String(FONTS[kind][0])) as Font
	return _fonts[kind]


static func font_size(kind: String) -> int:
	return int(FONTS[kind][1])


## 그림 (없으면 null). 이름은 ART 아래 경로 (skills/dh_veil) 또는 res:// 온 경로
static func tex(id: String) -> Texture2D:
	if not _tex.has(id):
		var path: String = id if id.begins_with("res://") else ART + id + ".png"
		_tex[id] = load(path) if ResourceLoader.exists(path) else null
	return _tex[id]


static func rect(ci: CanvasItem, x: float, y: float, w: float, h: float, color: Color) -> void:
	ci.draw_rect(Rect2(x * U, y * U, w * U, h * U), color)


## 모서리를 계단으로 깎은 칸
static func block(ci: CanvasItem, x: float, y: float, w: float, h: float, color: Color, cut: int) -> void:
	for i in cut:
		rect(ci, x + cut - i, y + i, w - 2 * (cut - i), 1, color)
		rect(ci, x + cut - i, y + h - 1 - i, w - 2 * (cut - i), 1, color)
	rect(ci, x, y + cut, w, h - 2 * cut, color)


## 바탕 + 테두리 한 도트
static func box(ci: CanvasItem, x: float, y: float, w: float, h: float, fill: Color, line: Color, cut: int = 2) -> void:
	block(ci, x, y, w, h, line, cut)
	block(ci, x + 1, y + 1, w - 2, h - 2, fill, maxi(cut - 1, 0))


## 떠 있는 판: 그림자 · 테두리 · 윗빛 · 네 귀 못
static func panel(ci: CanvasItem, x: float, y: float, w: float, h: float, line: Color = SILVER) -> void:
	rect(ci, x + 2, y + 3, w - 1, h - 1, Color(0.02, 0.01, 0.04, 0.6))
	block(ci, x, y, w, h, DARK, 2)
	box(ci, x + 1, y + 1, w - 2, h - 2, PANEL, line, 1)
	rect(ci, x + 3, y + 3, w - 6, maxf(2.0, floorf(h / 3.0)), PANEL_HI)
	rect(ci, x + 3, y + h - 3, w - 6, 1, WELL)
	for corner: Vector2 in [Vector2(x, y), Vector2(x + w - 3, y), Vector2(x, y + h - 3), Vector2(x + w - 3, y + h - 3)]:
		rect(ci, corner.x, corner.y, 3, 3, SILVER_HI)
		rect(ci, corner.x + 1, corner.y + 1, 1, 1, BLOOD)


## 둘레로 번지는 빛 (준비됨 · 위험)
static func glow(ci: CanvasItem, x: float, y: float, w: float, h: float, color: Color) -> void:
	for i: int in range(5, 0, -1):
		ci.draw_rect(Rect2((x - i) * U, (y - i) * U, (w + 2 * i) * U, (h + 2 * i) * U), Color(color, (0.5 - i * 0.085) * color.a), false, U)


static func bar(ci: CanvasItem, x: float, y: float, w: float, h: float, ratio: float, color: Color, hi: Color) -> void:
	rect(ci, x - 1, y - 1, w + 2, h + 2, SILVER_LOW)
	rect(ci, x, y, w, h, WELL)
	var n: float = floorf(w * clampf(ratio, 0.0, 1.0))
	if ratio > 0.0:
		rect(ci, x, y, maxf(n, 1.0), h, color)
		rect(ci, x, y, maxf(n, 1.0), 1, hi)


static func art(ci: CanvasItem, id: String, x: float, y: float, tint: Color = Color.WHITE) -> void:
	var t: Texture2D = tex(id)
	if t != null:
		ci.draw_texture_rect(t, Rect2(x * U, y * U, t.get_width() * U, t.get_height() * U), false, tint)


## 가운데에서 시계 방향으로 차오르는 그림 (재사용 고리)
static func radial(ci: CanvasItem, id: String, x: float, y: float, ratio: float) -> void:
	var t: Texture2D = tex(id)
	if t == null or ratio <= 0.0:
		return
	if ratio >= 0.999:
		art(ci, id, x, y)
		return
	var size: Vector2 = t.get_size() * U
	var at := Vector2(x, y) * U
	var points: PackedVector2Array = [at + size / 2.0]
	var uvs: PackedVector2Array = [Vector2(0.5, 0.5)]
	var steps: int = maxi(ceili(ratio * 48.0), 2)
	for i in steps + 1:
		var dir := Vector2.from_angle(-PI / 2.0 + TAU * ratio * i / steps)
		var uv: Vector2 = Vector2(0.5, 0.5) + dir * 0.5
		uvs.append(uv)
		points.append(at + uv * size)
	ci.draw_colored_polygon(points, Color.WHITE, uvs, t)


static func text_width(line: String, kind: String = "s") -> float:
	return font(kind).get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size(kind)).x / U


## 「13일 밤 · 유적 해골 2, 마을 사제, 망령 수도원장 오도」가 칸 (most 도트)보다 길면 뒤의 이름을 「외 N」으로 줄임. first = 꼭 남길 이름 (강한 적)
static func fit_names(line: String, most: float, first: String = "") -> String:
	if text_width(line) <= most:
		return line
	var at: int = line.rfind(" · ")
	var head: String = line.substr(0, at + 3) if at >= 0 else ""
	var names: PackedStringArray = line.substr(at + 3 if at >= 0 else 0).split(", ")
	for i in names.size():
		if first != "" and names[i].begins_with(first) and i > 0:
			var lead: String = names[i]
			names.remove_at(i)
			names.insert(0, lead)
			break
	for keep in range(names.size() - 1, 0, -1):
		var rest: int = 0
		for i in range(keep, names.size()):
			rest += maxi(names[i].get_slice(" ", names[i].get_slice_count(" ") - 1).to_int(), 1)
		var short: String = "%s%s 외 %d" % [head, ", ".join(names.slice(0, keep)), rest]
		if text_width(short) <= most:
			return short
	return line


## 글 한 줄. at = 위 끝 (도트), align −1 왼쪽 · 0 가운데 · 1 오른쪽
static func text(ci: CanvasItem, at: Vector2, line: String, color: Color = INK, kind: String = "s", align: int = -1, outline: bool = true) -> void:
	text_px(ci, at * U, line, color, kind, align, outline)


## 글 한 줄 (화면 픽셀 자리)
static func text_px(ci: CanvasItem, at: Vector2, line: String, color: Color = INK, kind: String = "s", align: int = -1, outline: bool = true) -> void:
	var f: Font = font(kind)
	var size: int = font_size(kind)
	var w: float = f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := Vector2(at.x - (w / 2.0 if align == 0 else (w if align > 0 else 0.0)), at.y + f.get_ascent(size)).round()
	if outline:
		ci.draw_string_outline(f, p, line, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 6 if kind == "l" else 4, Color(DARK, color.a))
	ci.draw_string(f, p, line, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


## 키보드 키 표시. 너비 (도트)를 돌려줌
static func key(ci: CanvasItem, x: float, y: float, label: String, on: bool = true) -> float:
	var w: float = key_width(label)
	rect(ci, x, y, w, 13, DARK)
	rect(ci, x + 1, y + 1, w - 2, 11, SILVER_HI if on else Color("6a6478"))
	rect(ci, x + 1, y + 11, w - 2, 1, Color("8a94ae") if on else Color("3a3648"))
	text(ci, Vector2(x + w / 2.0 + 0.3, y + 0.5), label, PANEL, "s", 0, false)
	return w


static func key_width(label: String) -> float:
	return ceilf(text_width(label)) + 6.0


# ── 칸 그리기 (좌표는 칸 왼쪽 위가 0) ────────────────────────

## 새벽까지 남은 시간: 달 → 해. 스무 초 아래면 주황
static func dawn(ci: CanvasItem, left: float, total: float) -> void:
	var hot: bool = left >= 0.0 and left < 20.0
	panel(ci, 0, 0, 232, 30, Color("ffb060") if hot else SILVER)
	art(ci, GLYPH + "glyph_moon.png", 6, 7)
	art(ci, GLYPH + "glyph_sunrise.png", 210, 7)
	var gone: float = 0.0 if left < 0.0 or total <= 0.0 else clampf(1.0 - left / total, 0.0, 1.0)
	for i in 30:
		var on: bool = i / 30.0 >= gone
		rect(ci, 26 + i * 6, 18, 5, 6, (Color("ff9a3c") if hot else Color("8f7be0")) if on else WELL)
		if on:
			rect(ci, 26 + i * 6, 18, 5, 1, Color("ffd8a0") if hot else Color("c4b4ff"))
	if left >= 0.0:
		var x: float = roundf(clampf(26 + gone * 180, 30, 206))
		for i in 4:
			rect(ci, x - 3 + i, 14 + i, 7 - 2 * i, 1, GOLD)


## 위쪽 조작 단추: 이름 + 키. 켜져 있으면 밝은 바탕
static func order(ci: ArtButton, label: String, key_label: String, on: bool, dim: bool) -> void:
	var w: float = ci.size.x / U
	var hover: bool = ci.is_hovered() and not dim
	box(ci, 0, 0, w, 16, Color("3b2f5c") if on else (PANEL_HI if hover else Color("241c30")), SILVER_HI if on or hover else SILVER_LOW)
	var x: float = 5.0
	if label == "||":  # 일시정지 그림
		rect(ci, 5, 4, 2, 8, INK)
		rect(ci, 9, 4, 2, 8, INK)
		x = 14.0
	else:
		text(ci, Vector2(x, 2.5), label, Color(DIM, 0.8) if dim else (INK if on or hover else SUB), "s", -1, false)
		x += text_width(label) + 3.0
	if key_label != "":
		key(ci, x, 1.5, key_label, not dim)


static func order_width(label: String, key_label: String) -> float:
	var w: float = 14.0 if label == "||" else 5.0 + text_width(label) + 3.0
	return ceilf(w + (key_width(key_label) + 3.0 if key_label != "" else 1.0))


## 영주 판의 초상 (판 위로 튀어나옴)
static func lord_face(ci: CanvasItem, face: String, line: Color, hot: bool) -> void:
	if hot:
		glow(ci, 0, 2, 54, 64, Color("ff3b52"))
	box(ci, 0, 0, 54, 66, Color("7c1f38") if hot else Color("3a1020"), line)
	var t: Texture2D = tex("res://assets/portraits/mirabel_%s.png" % face)
	if t != null:
		ci.draw_texture_rect_region(t, Rect2(2 * U, 3 * U, 50 * U, 60 * U), Rect2(18, 0, 300, 360))
	rect(ci, 2, 63, 50, 1, line)


## 갈증 줄. 가득이면 붉은 「본모습 드러내기」 단추
static func thirst(ci: ArtButton, ratio: float, ready: bool, left: float) -> void:
	if left > 0.0:
		box(ci, 0, 0, 128, 14, Color("7c1f38"), RED)
		text(ci, Vector2(64, 1.5), "본모습 %.1f초" % left, Color("fff2cc"), "s", 0)
	elif ready:
		box(ci, 0, 0, 128, 14, Color("d0344a") if ci.is_hovered() else BLOOD, GOLD)
		text(ci, Vector2(55, 1.5), "본모습 드러내기", Color("fff2cc"), "s", 0)
		key(ci, 113, 0.5, "6")
	else:
		text(ci, Vector2(1, 1.5), "갈증", DIM)
		bar(ci, 27, 5, 70, 4, ratio, Color("8c3ad0"), Color("c88cff"))
		text(ci, Vector2(126, 1.5), "%d%%" % floori(ratio * 100), SUB, "s", 1)


static func item(ci: ArtButton, data: ItemData, count: int, blocked: bool, aiming: bool, cooldown: float, first: bool) -> void:
	if aiming:
		glow(ci, 0, 0, 28, 27, GOLD)
	box(ci, 0, 0, 28, 27, PANEL_HI if ci.is_hovered() and not blocked else Color("241c30"), GOLD if aiming else (SILVER if not blocked else SILVER_LOW))
	var t: Texture2D = tex("res://assets/pixel/icons/%s.png" % data.id)
	var tint := Color(0.5, 0.48, 0.58) if blocked else Color.WHITE
	if t != null:
		ci.draw_texture_rect(t, Rect2(((Vector2(28, 27) - t.get_size()) / 2.0).round() * U, t.get_size() * U), false, tint)
	else:
		text(ci, Vector2(14, 7), data.display_name.left(2), INK if not blocked else DIM, "s", 0)
	if cooldown > 0.0:
		text(ci, Vector2(14, 8), "%d" % ceili(cooldown), INK, "s", 0)
	text(ci, Vector2(26, 15), str(count), INK if not blocked else DIM, "s", 1)
	if first:
		key(ci, -3, -4, "Q", not blocked)


## 스킬 칸 51 × 60. d: {id, name, number, cost, blood, cd, total, block, aiming}
static func skill(ci: ArtButton, d: Dictionary) -> void:
	var id: String = String(d.id)
	var tone: Array = BRANCH[String(SKILL_BRANCH.get(id, "veil"))]
	var cd: float = d.cd
	var low: bool = int(d.cost) > int(d.blood)
	var off: bool = String(d.block) != "" and not bool(d.aiming)
	var line: Color = GOLD if bool(d.aiming) else (OFF if off else (SILVER_HI if ci.is_hovered() else SILVER))
	if bool(d.aiming):
		glow(ci, 0, 0, 51, 60, GOLD)
	rect(ci, 2, 3, 51, 60, Color(0.02, 0.01, 0.04, 0.66))
	block(ci, 0, 0, 51, 60, DARK, 3)
	box(ci, 1, 1, 49, 58, Color("221c2e") if off else tone[0], line)
	if not off:
		rect(ci, 3, 3, 45, 16, tone[1])
	if tex("skills/" + id) != null:
		art(ci, "skills/" + id, 11, 13, Color(0.42, 0.40, 0.50) if off else Color.WHITE)
	if cd > 0.0:  # 남은 만큼 아래에서 덮음
		var h: float = ceilf(40.0 * clampf(cd / maxf(float(d.total), 0.1), 0.0, 1.0))
		rect(ci, 3, 43 - h, 45, h, Color(0.04, 0.02, 0.09, 0.62))
		rect(ci, 3, 43 - h, 45, 1, SILVER)
	rect(ci, 3, 44, 45, 13, WELL)
	rect(ci, 3, 43, 45, 1, Color("3a3448") if off else tone[2])
	text(ci, Vector2(25.5, 45), String(d.name if bool(d.get("evolved", false)) or bool(d.get("full", false)) else SHORT.get(id, d.name)), DIM if off else INK, "s", 0, false)
	if cd > 0.0:
		text(ci, Vector2(25.5, 12), "%d" % ceili(cd), INK, "l", 0)
	elif low:
		text(ci, Vector2(25.5, 28), "피 부족", RED, "s", 0)
	for i in int(d.cost):  # 드는 피
		art(ci, "ui/pip_%s" % ("dim" if cd > 0.0 else ("lack" if low and i >= int(d.blood) else "on")), 42 - i * 6, 4)
	key(ci, -2, -4, str(d.number), not off)


## 빈 칸. dead = 꺼진 서약등 (새 이야기): 되찾을 자리라는 것이 보이게
static func empty_slot(ci: CanvasItem, number: int, dead: bool = false) -> void:
	block(ci, 0, 0, 51, 60, Color(DARK, 0.7), 3)
	box(ci, 1, 1, 49, 58, Color("17121f"), Color("342e42"))
	if dead:
		dead_lamp(ci)
	else:
		text(ci, Vector2(25.5, 25), "빈 칸", Color(DIM, 0.6), "s", 0, false)
	key(ci, -2, -4, str(number), false)


## 꺼진 서약등 (칸 가운데) + 이름
static func dead_lamp(ci: CanvasItem) -> void:
	art(ci, "ui/lamp_dead", 18, 12)
	text(ci, Vector2(25.5, 43), "꺼진 서약", Color(DIM, 0.85), "s", 0, false)


## 낚아채기 메달 (79 × 87, 가운데 39.5): 붉은 고리 = 재사용. lit = 불빛 속의 적을 가리키는 중 → 손이 불꽃을 쥔 손으로 바뀌고 보는 눈의 수가 뜸
static func medal(ci: CanvasItem, ratio: float, seconds: float, lit: bool, eyes: int, power: float = 2.0) -> void:
	var ready: bool = ratio >= 1.0
	if ready:
		art(ci, "ui/glow_%s" % ("gold" if lit else "red"), 0, 0)
	art(ci, "ui/medal_%s" % ("on" if ready else "off"), 8, 8)
	radial(ci, "ui/ring_%s" % ("red" if ready else "dim"), 8, 8, ratio)
	if lit and ready:
		var beat: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 110.0)
		for i in 8:  # 톱니 테: 색을 못 가려도 모양이 다르게
			var way := Vector2.from_angle(TAU * i / 8.0)
			var mid := Vector2(39.5, 39.5) * U
			var side: Vector2 = way.orthogonal() * 5.0 * U
			ci.draw_colored_polygon(PackedVector2Array([mid + way * 33.0 * U + side, mid + way * (40.0 + 3.0 * beat) * U, mid + way * 33.0 * U - side]), GOLD)
		art(ci, "ui/hand_lit", 25, 19)
	else:
		art(ci, "ui/hand", 25, 22, Color.WHITE if ready else Color(1, 1, 1, 0.3))
	if not ready:
		text(ci, Vector2(39.5, 26), "%.1f" % seconds, INK, "m", 0)
	box(ci, 9, 62, 61, 14, Color("5a1020") if lit else WELL, GOLD if lit else (SILVER if ready else SILVER_LOW))
	if lit:
		text(ci, Vector2(39.5, 63.5), "×%s · 눈 %d" % [String.num(power, 1).trim_suffix(".0"), eyes], GOLD, "s", 0, false)
	else:
		text(ci, Vector2(39.5, 63.5), "낚아채기", INK if ready else DIM, "s", 0, false)


## 동료 카드 (칸 너비 × 70, 보통 58. 자리가 모자라면 화면이 좁은 칸을 줌). pick = 지금 이 동료를 고를 수 있음 (물약 · 서약의 잔 조준 중) · lamp = 이름을 부를 수 있음 (금색 서약등) · lift = 방금 불려 떠오른 도트
static func ally(ci: ArtButton, unit: DarkUnit, face: Texture2D, wait: float, pick: bool, lamp: bool = false, lift: float = 0.0, hint: float = 0.0) -> void:
	var w: float = ci.size.x / U
	var mid: float = floorf(w / 2.0)
	ci.draw_set_transform(Vector2(0, -lift * U))
	var down: bool = unit.hp <= 0
	var low: bool = not down and unit.hp_ratio() < 0.3
	var tone: Array = ALLY_TINT.get(unit.talent, [Color("33304a"), Color("4a4668")])
	var hover: bool = ci.is_hovered()
	var line: Color = GOLD if pick else (RED if low else (OFF if down else (SILVER_HI if hover else SILVER)))
	if pick or lift > 0.0:
		glow(ci, 0, 0, w, 70, GOLD)
	elif hint > 0.0:  # 지금 부를 만한 순간 (C-223)
		glow(ci, 0, 0, w, 70, Color(GOLD, hint))
		glow(ci, 0, 0, w, 70, Color(GOLD, hint))
		line = line.lerp(GOLD, hint)
	elif low:
		glow(ci, 0, 0, w, 70, Color("ff3b52"))
	rect(ci, 2, 3, w, 70, Color(0.02, 0.01, 0.04, 0.66))
	block(ci, 0, 0, w, 70, DARK, 3)
	box(ci, 1, 1, w - 2, 68, Color("1c1826") if down else tone[0], line)
	rect(ci, 3, 3, w - 6, 20, Color("262032") if down else (Color("5c1426") if low else tone[1]))
	if face != null:
		var k: float = 1.0 if face.get_width() > 40 else 48.0 / face.get_height()
		var size: Vector2 = face.get_size() * k
		var cut: float = maxf(size.x - (w - 4.0), 0.0) / 2.0  # 좁은 칸이면 얼굴 양옆을 조금 자름
		ci.draw_texture_rect_region(face, Rect2(Vector2(mid - size.x / 2.0 + cut, 41.0 - size.y) * U, Vector2(size.x - 2.0 * cut, size.y) * U), Rect2(cut / k, 0, (size.x - 2.0 * cut) / k, size.y / k), Color(0.42, 0.40, 0.48) if down else Color.WHITE)
	rect(ci, 3, 41, w - 6, 26, WELL)
	rect(ci, 2, 41, w - 4, 1, line)
	text(ci, Vector2(5, 37), unit.get_display_name(), DIM if down else INK)
	for i in clampi(unit.talent_star, 0, 5) if text_width(unit.get_display_name()) + (8.0 if lamp else 0.0) + unit.talent_star * 7.0 < w - 6.0 else 0:  # 긴 이름이면 별은 설명 상자에만
		art(ci, "ui/star_%s" % ("off" if down else "on"), w - 10 - i * 7, 37)
	if down:
		text(ci, Vector2(mid, 52), "부상", RED, "s", 0)
		return
	if lamp:
		oath_lamp(ci, 6.0 + text_width(unit.get_display_name()), 39)
	bar(ci, 5, 49, w - 10, 3, unit.hp_ratio(), Color("e0384c") if low else Color("5fbf6c"), Color("ff9098") if low else Color("b4f0b8"))
	if unit.talent == "":
		return
	var ready: bool = unit.talent_cd <= 0.0
	rect(ci, 3, 53, w - 6, 14, Color("1c4458") if ready else Color("1a1424"))
	if not ready:  # 재주 대기: 아래에서 위로 차오름
		var h: float = floorf(14.0 * clampf(1.0 - unit.talent_cd / maxf(wait, 0.1), 0.0, 1.0))
		rect(ci, 3, 67 - h, w - 6, h, Color("2c3a54"))
		if h > 0.0:
			rect(ci, 3, 67 - h, w - 6, 1, SILVER_LOW)
	var icon: Texture2D = tex("talents/" + unit.talent)
	if icon != null:
		art(ci, "talents/" + unit.talent, mid - icon.get_width() / 2.0, 60.0 - icon.get_height() / 2.0, Color.WHITE if ready else Color(0.55, 0.53, 0.66))
	else:  # 그림이 아직 없으면 이름
		text(ci, Vector2(mid, 54.5), talent_name(unit.talent), READY if ready else DIM, "s", 0, false)


## ★4 · ★5: 카드 위의 작은 이름표 (이어 쓰기 · 약속). ratio = 남은 만큼 아래 줄, 0이면 줄 없이 글만
static func mate_tag(ci: CanvasItem, w: float, line: String, ratio: float, color: Color) -> void:
	var wide: float = maxf(w, ceilf(text_width(line)) + 8.0)
	var x: float = floorf((w - wide) / 2.0)
	if ratio > 0.0:
		glow(ci, 0, 0, w, 70, color)
	box(ci, x, -17, wide, 16, WELL, color)
	text(ci, Vector2(w / 2.0, -15), line, color, "s", 0, false)
	if ratio > 0.0:
		rect(ci, x + 2, -4, (wide - 4.0) * clampf(ratio, 0.0, 1.0), 2, color)


## 꾹 누르는 동안 얼굴 둘레로 차는 고리
static func hold_ring(ci: CanvasItem, w: float, ratio: float) -> void:
	if ratio <= 0.0:
		return
	var at := Vector2(w / 2.0, 22.0) * U
	ci.draw_arc(at, 17.0 * U, 0.0, TAU, 40, Color(DARK, 0.8), 6.0 * U)
	ci.draw_arc(at, 17.0 * U, -PI / 2.0, -PI / 2.0 + TAU * ratio, 40, GOLD, 3.0 * U)


## 부른 동료의 카드에서 스킬 칸까지 늘어진 빛 (화면 픽셀 자리). 빛 알갱이가 칸 쪽으로 흐름
static func thread(ci: CanvasItem, from: Vector2, to: Vector2) -> void:
	var points: PackedVector2Array = []
	for i in 17:
		var t: float = i / 16.0
		points.append(from.lerp(to, t) + Vector2(0, -sin(t * PI) * 26.0 * U))
	ci.draw_polyline(points, Color(READY, 0.25), 4.0 * U)
	ci.draw_polyline(points, Color(READY, 0.8), 1.0 * U)
	var run: float = fposmod(Time.get_ticks_msec() / 700.0, 1.0)
	ci.draw_circle(points[int(run * 16.0)], 2.5 * U, SILVER_HI)


## 작은 금색 서약등 (5 × 8): 이 동료의 이름을 부를 수 있음
static func oath_lamp(ci: CanvasItem, x: float, y: float) -> void:
	rect(ci, x - 1, y - 1, 7, 10, Color(GOLD, 0.22))
	rect(ci, x + 1, y, 3, 1, GOLD)
	rect(ci, x, y + 1, 5, 6, Color("b87a2a"))
	rect(ci, x + 1, y + 2, 3, 4, GOLD)
	rect(ci, x + 2, y + 3, 1, 2, Color("fffbe0"))
	rect(ci, x + 1, y + 7, 3, 1, GOLD)


static func talent_name(id: String) -> String:
	return String(DarkTypes.TALENT_NAMES.get(id, id)).get_slice(" · ", 0)


## 그림만 있는 칸: 무엇을 그릴지는 만든 쪽이 paint로 줌
class Art extends Control:
	var paint: Callable

	func _init(p_paint: Callable = Callable()) -> void:
		paint = p_paint
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if paint.is_valid():
			paint.call(self)


## 누르는 칸: 글 (text)은 테스트 · 접근성용으로 갖고만 있고, 보이는 것은 paint가 그림
class ArtButton extends Button:
	var paint: Callable

	func _init(p_paint: Callable = Callable()) -> void:
		paint = p_paint
		focus_mode = Control.FOCUS_NONE  # Space (일시정지)가 버튼을 누르지 않게
		clip_text = true
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_disabled_color", "font_focus_color"]:
			add_theme_color_override(state, Color.TRANSPARENT)
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)

	func _draw() -> void:
		if paint.is_valid():
			paint.call(self)
