class_name OathScene
extends Control
## 밤의 서약 장면 · 큰 울음소리 (C-228): 밤 지도 위에 덮는 짧은 장면 (약 10초).
## 서약 = 손을 내미는 미라벨 → 약속 · 대답 → 손을 맞잡고 붉은 실이 묶임 (C-306) → 영주 집 지하에 등 하나가 켜짐 → 돌려받은 스킬. 웹으로 치면 전체 화면 모달 슬라이드.
## 클릭 · ui_accept (Space · Enter) = 다음 (글이 찍히는 중이면 먼저 다 보임), 「건너뛰기」 · Esc = 바로 끝. 끝나면 finished.
## 인물은 전투 도트 (DarkActor), 지하 그림은 임시 도형. 대사는 임시 (hunters.csv oath_promise · quote · 아래 HOWL)

signal finished

const TYPE_SPEED: float = 26.0  # 초당 글자
const FADE: float = 0.4
## 등을 켜는 데 걸리는 초 · 울음소리가 울리는 초
const LAMP_SECONDS: float = 0.9
const HOWL_SECONDS: float = 1.8
## 미라벨이 걸어 나오는 초 · 손을 맞잡고 실이 다 묶이는 초 (C-306)
const WALK_SECONDS: float = 1.6
const VOW_SECONDS: float = 2.4
const LAMP := Color("ff4a5e")
const LAMP_HI := Color("ffd9c0")
## 지하의 등 수 = 1막에 서약하는 동료 수
const LAMPS: int = 5
## 서약 뒤 동료가 덧붙이는 한 줄 (브람만: 첫 목격자, C-166)
const AFTER: Dictionary = {"h_bram": "…오늘 밤 본 건, 밤에 묻겠소."}
## 스킬 설명이 길어 한 줄로 안 들어가는 것만 짧게
const SKILL_LINES: Dictionary = {"dh_stroke": "끌어서 선을 그으면, 선에 닿은 어둠 속 적을 한 번에 벤다."}
## 전투 도트가 있는 동료 (hunters.csv id → hero 그림 이름)
const ACTORS: Dictionary = {"h_bram": "bram", "h_brann": "bran", "h_kas": "kas", "h_sera": "sera", "h_elin": "elin"}
const HOWL: Array[Dictionary] = [
	{"kind": "howl"},
	{"kind": "talk", "who": "브람", "text": "…저놈이오. 개를 물어 간 놈."},
	{"kind": "talk", "who": "미라벨", "text": "지금 가자."},
	{"kind": "talk", "who": "브람", "text": "빈속에 이 다리로는 안 되오. 내일 든든히 먹고, 그때 갑시다."},
]

## 장면 쪽들: {kind: "scene" (lines, 미라벨이 걸어 나와 손을 내밂) · "vow" (lines, 손을 맞잡음) · "talk" (who, text) · "lamp" · "skill" (id, 있으면 line = 설명 대신 보일 한 줄) · "howl"}
var pages: Array[Dictionary] = []
var _page: int = -1
var _t: float = 0.0
var _shown: float = 0.0
var _done: bool = false
var _lit: int = 0  # 켜진 등 (이번 것 포함)
var _lord: DarkActor
var _friend: DarkActor
var _bg: Texture2D


## 서약 장면. count = 지금까지 맺은 서약 수 (켜진 등)
static func oath(named: String, count: int) -> OathScene:
	var scene := OathScene.new()
	scene.name = "OathScene"
	var data: RescueData = RunState.rescue_data(named)
	scene._friend = DarkActor.new(String(ACTORS.get(named, "")))
	scene._lit = clampi(count, 1, LAMPS)
	if data.oath_promise != "":
		scene.pages.append({"kind": "scene", "lines": ["늑대들이 물러간 숲. %s 다친 다리로 겨우 서 있다." % BattleTypes.josa(data.display_name, "은", "는") if named == "h_bram" else "싸움이 그친 자리. %s 아직 숨을 고르고 있다." % BattleTypes.josa(data.display_name, "은", "는"),
			"미라벨이 다가가 손을 내민다."]})
		scene.pages.append({"kind": "talk", "who": "미라벨", "text": data.oath_promise})
		scene.pages.append({"kind": "talk", "who": data.display_name, "text": data.oath_answer if data.oath_answer != "" else data.quote})
		scene.pages.append({"kind": "vow", "lines": ["%s 그 손을 잡는다. 물지도, 피를 나누지도 않는다." % BattleTypes.josa(data.display_name, "이", "가"),
			"먼저 건넨 약속과 돌아온 대답. 그것이 서약이다."]})
		if AFTER.has(named):
			scene.pages.append({"kind": "talk", "who": data.display_name, "text": String(AFTER[named])})
	scene.pages.append({"kind": "lamp"})
	var gift: Dictionary = {"kind": "skill", "id": data.oath_skill, "bond": "%s 동료가 되었습니다. 이제 밤마다 함께 싸웁니다." % BattleTypes.josa(data.display_name, "이", "가")}
	if SKILL_LINES.has(data.oath_skill):
		gift["line"] = SKILL_LINES[data.oath_skill]
	scene.pages.append(gift)
	return scene


static func howl() -> OathScene:
	var scene := OathScene.new()
	scene.name = "HowlScene"
	scene._friend = DarkActor.new("bram")
	scene.pages.assign(HOWL)
	return scene


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_lord = DarkActor.new("mirabel")
	_bg = DarkHud.tex("bg/camp_night")
	var skip_button := Button.new()
	skip_button.name = "OathSkip"
	skip_button.text = "건너뛰기 ▶▶"
	skip_button.focus_mode = Control.FOCUS_NONE
	skip_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	skip_button.position = Vector2(-140, 16)
	skip_button.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	skip_button.pressed.connect(close)
	add_child(skip_button)
	_next()


func page() -> Dictionary:
	return pages[_page] if _page >= 0 and _page < pages.size() else {}


## 이 쪽이 다 보였나 (글이 다 찍힘 · 등이 켜짐 · 울음이 멎음)
func _settled() -> bool:
	match String(page().get("kind", "")):
		"talk": return _shown >= String(page().text).length()
		"scene": return _t >= WALK_SECONDS
		"vow": return _t >= VOW_SECONDS
		"lamp": return _t >= LAMP_SECONDS + 0.4
		"howl": return _t >= HOWL_SECONDS
	return _t >= 0.4


## 클릭: 아직이면 마저 보이고, 다 보였으면 다음 쪽
func advance() -> void:
	if _done:
		return
	if not _settled():
		_shown = 9999.0
		_t = maxf(_t, maxf(HOWL_SECONDS, VOW_SECONDS))
		return
	_next()


func _next() -> void:
	_page += 1
	_t = 0.0
	_shown = 0.0
	if _page >= pages.size():
		close()
	queue_redraw()


func close() -> void:
	if _done:
		return
	_done = true
	finished.emit()


func _process(delta: float) -> void:
	_t += delta
	_shown += delta * TYPE_SPEED
	if String(page().get("kind", "")) == "howl" and _t >= HOWL_SECONDS + 0.5:  # 울음은 저절로 다음으로
		_next()
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		advance()


func _input(event: InputEvent) -> void:
	if _done or event.is_echo():
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
	elif event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		advance()


# ── 그리기 ────────────────────────────────────────────

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), DarkHud.DARK)
	match String(page().get("kind", "")):
		"scene": _draw_meet()
		"vow": _draw_vow()
		"talk": _draw_talk()
		"lamp": _draw_cellar()
		"skill": _draw_skill()
		"howl": _draw_howl()
	if _page == 0 and _t < FADE:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 1.0 - _t / FADE))


func _center(y: float, line: String, color: Color, kind: String) -> void:
	DarkHud.text_px(self, Vector2(size.x / 2.0, y), line, color, kind, 0)


## 아래 글 상자 (말하는 사람 없이 장면을 적음)
func _story_box(lines: Array) -> void:
	var box := Rect2(size.x * 0.14, size.y * 0.79, size.x * 0.72, 88)
	draw_rect(box, Color(DarkHud.PANEL, 0.94))
	draw_rect(box, DarkHud.SILVER_LOW, false, 2.0)
	for i in lines.size():
		var show: float = clampf(_t * 2.0 - i * 1.4, 0.0, 1.0)
		DarkHud.text_px(self, Vector2(size.x / 2.0, box.position.y + 14.0 + i * 32.0), String(lines[i]), Color(DarkHud.INK, show), "t", 0)
	if _settled() and fmod(_t, 1.0) < 0.6:
		DarkHud.text_px(self, box.end - Vector2(20, 26), "▼", DarkHud.SUB, "s", 1)


## 만남: 미라벨이 왼쪽에서 걸어와 앞에 섬 (C-306)
func _draw_meet() -> void:
	if _bg != null:
		draw_texture_rect(_bg, Rect2(Vector2.ZERO, size), false, Color(0.55, 0.5, 0.65))
	var ground: float = size.y * 0.7
	var walk: float = ease(clampf(_t / WALK_SECONDS, 0.0, 1.0), 0.6)
	_person(_lord, Vector2(size.x * lerpf(0.1, 0.36, walk), ground), 1, true)
	_person(_friend, Vector2(size.x * 0.64, ground), -1, true)
	_story_box(page().lines)


## 맞잡은 손: 두 사람이 다가서고, 맞닿은 곳에서 붉은 실이 둘을 감아 묶음 (C-306)
func _draw_vow() -> void:
	if _bg != null:
		draw_texture_rect(_bg, Rect2(Vector2.ZERO, size), false, Color(0.34, 0.28, 0.42))
	var ground: float = size.y * 0.7
	var near: float = ease(clampf(_t / 0.8, 0.0, 1.0), 0.5)
	var bind: float = clampf((_t - 0.8) / (VOW_SECONDS - 0.8), 0.0, 1.0)
	var hands := Vector2(size.x * 0.5, ground - 62.0)
	for ring in 9:
		draw_circle(hands, 24.0 + ring * 22.0, Color(LAMP, 0.045 * bind * (0.85 + 0.15 * sin(_t * 5.0))))
	_person(_lord, Vector2(size.x * lerpf(0.36, 0.44, near), ground), 1, true)
	_person(_friend, Vector2(size.x * lerpf(0.64, 0.56, near), ground), -1, true)
	var thread := PackedVector2Array()  # 두 사람을 감는 실
	var steps: int = int(90.0 * bind)
	for i in steps + 1:
		var a: float = i / 90.0 * TAU * 2.5 + PI
		thread.append(hands + Vector2(cos(a) * 118.0, sin(a) * 20.0 + 46.0 - i / 90.0 * 92.0))
	if thread.size() >= 2:
		draw_polyline(thread, Color(LAMP, 0.35), 7.0)
		draw_polyline(thread, Color(LAMP_HI, 0.9), 2.0)
	if bind > 0.0:
		draw_circle(hands, 9.0 + 3.0 * sin(_t * 6.0), Color(LAMP_HI, bind))
		for i in 14:  # 떠오르는 불티
			var up: float = fposmod(_t * 0.4 + i * 0.137, 1.0)
			draw_rect(Rect2(hands + Vector2(sin(i * 2.4 + _t) * (30.0 + i * 8.0), 40.0 - up * 190.0), Vector2(4, 4)), Color(LAMP, bind * (1.0 - up)))
	_story_box(page().lines)


## 두 사람이 마주 봄: 말하는 쪽이 밝음
func _draw_talk() -> void:
	if _bg != null:
		draw_texture_rect(_bg, Rect2(Vector2.ZERO, size), false, Color(0.55, 0.5, 0.65))
	var who: String = String(page().who)
	var ground: float = size.y * 0.7
	_person(_lord, Vector2(size.x * 0.36, ground), 1, who == "미라벨")
	_person(_friend, Vector2(size.x * 0.64, ground), -1, who != "미라벨")
	var box := Rect2(size.x * 0.14, size.y * 0.77, size.x * 0.72, 104)
	draw_rect(box, Color(DarkHud.PANEL, 0.94))
	draw_rect(box, DarkHud.SILVER_LOW, false, 2.0)
	DarkHud.text_px(self, box.position + Vector2(22, 14), who, DarkHud.GOLD, "s")
	DarkHud.text_px(self, box.position + Vector2(22, 44), "「%s」" % String(page().text).left(int(_shown)), DarkHud.INK, "t")
	if _settled() and fmod(_t, 1.0) < 0.6:
		DarkHud.text_px(self, box.end - Vector2(20, 28), "▼", DarkHud.SUB, "s", 1)


func _person(who: DarkActor, at: Vector2, face: int, speaking: bool) -> void:
	if who.tex == null:
		return
	var frame: int = int(_t / 0.14) % 8
	var big: float = 3.0
	draw_set_transform(at, 0.0, Vector2(big * face, big))
	draw_texture_rect_region(who.tex, Rect2(-who.foot, who.cell), Rect2(Vector2(frame % DarkActor.COLS, frame / DarkActor.COLS) * who.cell, who.cell), Color.WHITE if speaking else Color(0.5, 0.47, 0.6))
	draw_set_transform(Vector2.ZERO)


## 영주 집 지하 (임시 도형): 벽에 걸린 등 다섯, 서약한 수만큼 켜짐. 마지막 하나가 지금 켜짐
func _draw_cellar() -> void:
	var u: float = 6.0
	for row in 14:  # 벽돌 벽
		for col in 18:
			var x: float = col * 72.0 - (36.0 if row % 2 == 1 else 0.0)
			draw_rect(Rect2(x, row * 40.0, 69, 37), Color("17121f") if (row * 7 + col * 3) % 5 != 0 else Color("1c1626"))
	draw_rect(Rect2(0, size.y * 0.8, size.x, size.y * 0.2), Color("0e0a14"))
	draw_rect(Rect2(0, 96, size.x, 12), Color("2a2030"))  # 들보
	var fresh: float = clampf(_t / LAMP_SECONDS, 0.0, 1.0)
	for i in LAMPS:
		var at := Vector2(size.x * (0.5 + (i - (LAMPS - 1) / 2.0) * 0.15), size.y * 0.42)
		var glow: float = 0.0 if i >= _lit else (1.0 if i < _lit - 1 else fresh * (0.88 + 0.12 * sin(_t * 9.0)))
		draw_line(Vector2(at.x, 108), at - Vector2(0, 7 * u), Color("3a3346"), 3.0)
		for ring in 7:
			draw_circle(at, (6.0 + ring * 5.0) * u * 0.8, Color(LAMP, 0.055 * glow))
		draw_rect(Rect2(at - Vector2(5, 6) * u, Vector2(10, 13) * u), DarkHud.DARK)
		draw_rect(Rect2(at - Vector2(4, 7) * u, Vector2(8, 1) * u), DarkHud.SILVER_LOW)
		draw_rect(Rect2(at - Vector2(4, 5) * u, Vector2(8, 11) * u), Color("2b2733").lerp(LAMP, glow))
		draw_rect(Rect2(at - Vector2(1, 2) * u, Vector2(2, 6) * u), Color("3c3746").lerp(LAMP_HI, glow))
	_center(size.y * 0.84, "영주 집 지하. 꺼져 있던 등 하나가 저절로 켜진다.", DarkHud.SUB, "t")


## 돌려받은 스킬: 크게
func _draw_skill() -> void:
	var skill: SkillData = RunState.load_card(String(page().id))
	if skill == null:
		return
	var mid := Vector2(size.x / 2.0, size.y * 0.36)
	var grow: float = clampf(_t / 0.35, 0.0, 1.0)
	for ring in 8:
		draw_circle(mid, 60.0 + ring * 18.0, Color(LAMP, 0.035 * grow))
	var art: Texture2D = DarkHud.tex("skills/" + skill.id)
	if art != null:
		var px: Vector2 = art.get_size() * roundf(3.0 + 2.0 * grow)
		draw_texture_rect(art, Rect2(mid - px / 2.0, px), false)
	_center(size.y * 0.55, "「%s」%s 돌아왔다" % [skill.display_name, BattleTypes.josa(skill.display_name, "이", "가").trim_prefix(skill.display_name)], DarkHud.GOLD, "l")
	_center(size.y * 0.65, String(page().get("line", skill_line(skill))), DarkHud.INK, "s")
	if String(page().get("bond", "")) != "":  # 서약으로 얻은 것 (C-306)
		_center(size.y * 0.76, String(page().bond), DarkHud.GOLD, "t")


## 스킬 설명 한 줄: 앞의 「갈래 · 지닌 피」와 뒤의 개발용 괄호를 뺌
static func skill_line(skill: SkillData) -> String:
	var text: String = skill.description
	var cut: int = text.find(". ")
	if cut >= 0 and text.left(cut).contains("지닌 피"):
		text = text.substr(cut + 2)
	return text.get_slice(" (C-", 0)


## 큰 울음소리: 검은 화면 · 흔들리는 글 · 숲 안쪽의 두 눈
func _draw_howl() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	var ratio: float = clampf(_t / HOWL_SECONDS, 0.0, 1.0)
	var power: float = sin(ratio * PI)
	var shake := Vector2(sin(_t * 71.0), cos(_t * 57.0)) * 6.0 * power
	for ring in 5:  # 소리가 퍼지는 고리
		var r: float = fmod(_t * 0.6 + ring * 0.2, 1.0)
		draw_arc(Vector2(size.x / 2.0, size.y * 0.34) + shake, 60.0 + r * 460.0, 0.0, TAU, 72, Color(DarkHud.SILVER, 0.22 * power * (1.0 - r)), 2.0)
	for side: float in [-1.0, 1.0]:
		var eye := Vector2(size.x / 2.0 + side * 42.0, size.y * 0.34) + shake
		draw_rect(Rect2(eye - Vector2(15, 4.0 * power), Vector2(30, 8.0 * power)), Color("cfd6e6", 0.9))
	var cry: String = "아우우우우우우우".left(2 + int(ratio * 6.0))
	DarkHud.text_px(self, Vector2(size.x / 2.0, size.y * 0.55) + shake, cry, Color(DarkHud.INK, clampf(power * 2.0, 0.0, 1.0)), "l", 0)
