class_name BloodScene
extends OathScene
## 강적의 심장: 쓰러뜨린 자리에서 가슴의 심장을 꺼내 마심 → 스치는 기억 → 아는 스킬 셋 중 하나를 골라 모양을 바꿈 → 네 칸 가운데 하나에 불이 켜짐 → 바뀐 스킬.
## 고르지 않고 닫으면 고르기는 남아서 새벽 보상 화면에 나옴.
## 틀 (쪽 넘기기 · 건너뛰기 · 스킬 쪽)은 OathScene 그대로. 글은 BloodReturn.TEXT

const SLOT_SECONDS: float = 1.5
## 한 박자 멈추는 줄 (글이 크게, 눌러도 이만큼은 머묾)
const BEATS: Array[String] = ["돌아보지 마!", "이름을 부른다", "딱."]
const BEAT_SECONDS: float = 1.1
const BLOOD := Color("c01830")

## 심장 도트 (칸 하나 = HEART_PX)
const HEART: Array[String] = ["0110110", "1211111", "1111111", "0111110", "0011100", "0001000"]
const HEART_PX: float = 5.0

var _slots: Array[Dictionary] = []
var _at: String = ""
var _run: RunState
var _cards: HBoxContainer


## at = 강적의 자리. 고를 것은 run.training.skill_offer (offer_heart가 열어 둠)
static func of(at: String, run: RunState) -> BloodScene:
	var scene := BloodScene.new()
	scene.name = "BloodScene"
	scene.friend = DarkActor.new("")
	scene._at = at
	scene._run = run
	for kind: String in ["drink", "memory"]:
		var list: Array = BloodReturn.lines(at, kind)
		for i in list.size():
			scene.pages.append({"kind": kind, "who": list[i][0], "text": list[i][1], "from": float(i) / list.size(), "part": 1.0 / list.size(),
					"beat": BEATS.any(func(b: String) -> bool: return String(list[i][1]).contains(b))})
	if not scene.pages.is_empty() and scene._offered():
		scene.pages.append({"kind": "choose"})
	return scene


## 지금 고를 것이 이 강적의 심장인가
func _offered() -> bool:
	return String(_run.training.skill_offer.get("at", "")) == _at and bool(_run.training.skill_offer.get("boss", false))


func _next() -> void:
	super()
	if not _done and String(page().get("kind", "")) == "choose":
		_open_cards()


## 건너뛰기: 고르기가 남았으면 거기로. 고르는 자리에서 또 닫으면 새벽에 고름
func close() -> void:
	if _offered() and _cards == null and String(pages.back().kind) == "choose":
		_page = pages.size() - 2
		_next()
		return
	super()


func _open_cards() -> void:
	_cards = HBoxContainer.new()
	_cards.name = "HeartCards"
	_cards.theme = NightMapArt.theme()
	_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	_cards.add_theme_constant_override("separation", 18)
	for id: String in _run.training.skill_offer.ids:
		var info: Dictionary = _run.training.pick_text("lord", id)
		var b := Button.new()
		b.name = "Heart_" + id.replace(":", "_")
		b.icon = DarkHud.tex("skills/" + id.get_slice(":", 1)) if id.get_slice(":", 1) != LordTraining.SNATCH else PixelArt.icon("special")
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.text = "%s\n%s\n\n%s" % [info.name, info.path, info.text]
		b.custom_minimum_size = Vector2(300, 250)
		MoonTheme.style_button(b, 14.0)
		b.pressed.connect(_pick.bind(id))
		_cards.add_child(b)
	add_child(_cards)
	_cards.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_cards.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_cards.grow_vertical = Control.GROW_DIRECTION_BOTH
	(_cards.get_child(0) as Button).grab_focus()


func _pick(id: String) -> void:
	if not _run.training.choose_skill(id):
		return
	_cards.queue_free()
	var info: Dictionary = _run.training.pick_text("lord", id)
	var back: Array = BloodReturn.line(_at, "back")
	_slots = LostPowers.lost(_run)
	if _slots.any(func(s: Dictionary) -> bool: return String(s.at) == _at):
		pages.append({"kind": "slots"})
	if id.begins_with(LordTraining.EVOLVE):
		var skill_id: String = id.trim_prefix(LordTraining.EVOLVE)
		pages.append({"kind": "skill", "id": skill_id, "title": "「%s」 → 「%s」" % [RunState.load_card(skill_id).display_name, info.name], "line": String(info.text), "bond": "%s 「%s」" % back})
	else:
		pages.append({"kind": "memory", "who": back[0], "text": back[1], "from": 1.0, "part": 0.0, "beat": false})
	_next()


## 고르는 동안 Space · Enter는 카드 단추가 받음
func _input(event: InputEvent) -> void:
	if String(page().get("kind", "")) == "choose" and event.is_action("ui_accept"):
		return
	super(event)


func _settled() -> bool:
	match String(page().get("kind", "")):
		"drink", "memory":
			return _shown >= String(page().text).length() and (not bool(page().beat) or _t >= BEAT_SECONDS)
		"slots":
			return _t >= SLOT_SECONDS
	return super()


## 멈추는 줄은 눌러도 바로 안 넘어감. 고르는 쪽은 카드로만 넘어감
func advance() -> void:
	if String(page().get("kind", "")) == "choose":
		return
	if bool(page().get("beat", false)) and _t < BEAT_SECONDS:
		return
	super()


func _draw() -> void:
	super()
	match String(page().get("kind", "")):
		"drink": _draw_drink()
		"memory": _draw_memory()
		"slots": _draw_slots()
		"choose": _draw_choose()


## 뛰는 심장 (at = 가운데). 골렘의 심장은 돌
func _draw_heart(at: Vector2, k: float) -> void:
	var px: float = HEART_PX * k * (1.0 + 0.14 * maxf(sin(_t * 7.0), 0.0))
	var stone: bool = _at == "n_t5"
	for y in HEART.size():
		for x in HEART[y].length():
			var c: String = HEART[y][x]
			if c != "0":
				var tint: Color = (Color("c9c4d4") if stone else Color("ff8a94")) if c == "2" else (Color("6f6a7c") if stone else BLOOD)
				draw_rect(Rect2(at + (Vector2(x, y) - Vector2(3.5, 3.0)) * px, Vector2(px, px)).grow(0.5), tint)


## 고르기: 심장 아래에 카드 (단추)
func _draw_choose() -> void:
	StoryArt.draw(self, size, "cellar", _t)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.16, 0.0, 0.04, 0.78))
	for ring in 7:
		draw_circle(Vector2(size.x / 2.0, size.y * 0.12), 30.0 + ring * 20.0, Color(BLOOD, 0.05))
	_draw_heart(Vector2(size.x / 2.0, size.y * 0.12), 1.6)
	_center(size.y * 0.21, "심장이 아는 힘 하나를 바꾸려 한다. 하나를 고르세요", DarkHud.INK, "t")


## 어둠 속에 숙인 미라벨: 쓰러진 몸에서 꺼낸 심장이 손으로 올라오고, 핏방울이 모이고, 둘레가 붉어짐
func _draw_drink() -> void:
	if _bg != null:
		draw_texture_rect(_bg, Rect2(Vector2.ZERO, size), false, Color(0.34, 0.24, 0.34))
	var ground: float = size.y * 0.7
	var gone: float = clampf(float(page().from) + float(page().part) * clampf(_t / 1.6, 0.0, 1.0), 0.0, 1.0)
	var mouth := Vector2(size.x * 0.5, ground - 150.0)
	var pool := Vector2(size.x * 0.5 + 96.0, ground + 6.0)
	draw_set_transform(pool, 0.0, Vector2(1.0, 0.32))
	draw_circle(Vector2.ZERO, 92.0 * (1.0 - 0.75 * gone), Color(BLOOD, 0.85))
	draw_circle(Vector2(-18, -14), 40.0 * (1.0 - 0.75 * gone), Color("ff4a5e", 0.35))
	draw_set_transform(Vector2.ZERO)
	for ring in 9:
		draw_circle(mouth + Vector2(0, 40), 40.0 + ring * 26.0, Color(BLOOD, 0.05 * gone))
	_person(_lord, Vector2(size.x * 0.5, ground), 1, true)
	for i in 26:  # 방울: 웅덩이에서 입으로
		var u: float = fposmod(_t * 0.75 + i * 0.0383 * 3.0, 1.0)
		if u > gone * 1.6:
			continue
		var from: Vector2 = pool + Vector2(sin(i * 2.7) * 80.0, cos(i * 1.9) * 16.0)
		var at: Vector2 = from.lerp(mouth, ease(u, 2.0)) + Vector2(sin(u * PI + i) * 34.0 * (1.0 - u), -sin(u * PI) * 46.0)
		var px: float = 8.0 if i % 3 == 0 else 5.0
		draw_rect(Rect2((at / 2.0).round() * 2.0, Vector2(px, px)), Color("ff4a5e") if i % 4 else Color("ffd9c0"))
	if gone < 0.98:
		_draw_heart(pool.lerp(mouth + Vector2(26, 10), ease(clampf(gone * 1.7, 0.0, 1.0), 0.5)), 1.0 - 0.6 * clampf((gone - 0.7) / 0.28, 0.0, 1.0))
	_said_box()


## 기억: 불타던 성이 붉은 어둠 속에서 떠올랐다 흐려짐
func _draw_memory() -> void:
	var show: float = clampf(_t / 0.5, 0.0, 1.0)
	StoryArt.draw(self, size, "burning" if _at != "n_t5" else "cellar", 0.0 if bool(page().beat) and _t < BEAT_SECONDS else _t)
	var still: bool = bool(page().beat) and _t < BEAT_SECONDS  # 한 박자: 불빛도 멎음
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.32, 0.0, 0.06, 0.62 if still else 0.45 + 0.12 * sin(_t * 9.0)))
	for i in 12:  # 가장자리부터 먹어 드는 어둠
		draw_rect(Rect2(Vector2.ZERO, size).grow(-i * 9.0), Color(0.05, 0.0, 0.02, 0.10), false, 18.0)
	if show < 1.0 and (float(page().from) == 0.0 or bool(page().beat)):
		draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.85, 0.8, 1.0 - show))
	_said_box()


## 그날 밤 꺼진 네 칸: 되찾은 것은 켜져 있고, 지금 하나에 불이 옮겨붙음
func _draw_slots() -> void:
	var k: float = 2.4
	var gap: float = 66.0
	var wide: float = (_slots.size() * gap - (gap - 51.0)) * DarkHud.U * k
	var left: float = (size.x - wide) / 2.0
	var top: float = size.y * 0.32
	_center(size.y * 0.16, "그날 밤 잃은 것", DarkHud.SUB, "t")
	for i in _slots.size():
		var one: Dictionary = _slots[i]
		var now: bool = String(one.at) == _at
		var fire: float = clampf((_t - 0.6) / 0.5, 0.0, 1.0) if now else (1.0 if bool(one.lit) else 0.0)
		var at := Vector2(left + i * gap * DarkHud.U * k, top)
		draw_set_transform(at, 0.0, Vector2(k, k))
		if fire > 0.0:
			for g in 3 if now else 1:
				DarkHud.glow(self, 0, 0, 51, 60, Color(LAMP, fire))
		DarkHud.block(self, 0, 0, 51, 60, DarkHud.DARK, 3)
		DarkHud.box(self, 1, 1, 49, 58, Color("17121f").lerp(Color("54142a"), fire), Color("342e42").lerp(DarkHud.GOLD, fire))
		if fire < 0.5:
			DarkHud.art(self, "ui/lamp_dead", 18, 17)
		else:
			DarkHud.art(self, "skills/" + String(one.id), 11, 16)
		if now and _t > 0.6 and _t < 1.5:  # 옮겨붙는 불티
			for s in 16:
				var u: float = (_t - 0.6) / 0.9
				var way := Vector2.from_angle(TAU * s / 16.0 + 0.2)
				DarkHud.rect(self, 25.5 + way.x * 44.0 * u, 30.0 + way.y * 44.0 * u, 2, 2, Color(LAMP_HI, 1.0 - u))
		draw_set_transform(Vector2.ZERO)
		var under := Vector2(at.x + 25.5 * DarkHud.U * k, top + 67.0 * DarkHud.U * k)
		DarkHud.text_px(self, under, String(one.name) if fire > 0.5 else "꺼져 있다", (DarkHud.GOLD if now else DarkHud.INK) if fire > 0.5 else DarkHud.DIM, "t", 0)
		if fire > 0.5:
			DarkHud.text_px(self, under + Vector2(0, 32), String(one.from), DarkHud.SUB, "s", 0)


## 글 상자: 말하는 사람이 있으면 이름 + 「말」, 없으면 가운데 해설. 멈추는 줄은 크게
func _said_box() -> void:
	var box := Rect2(size.x * 0.1, size.y * 0.78, size.x * 0.8, 96)
	draw_style_box(MoonTheme.talk(), box)
	var who: String = page().who
	var said: String = String(page().text).left(int(_shown))
	if who != "":
		DarkHud.text_px(self, box.position + Vector2(24, 12), who, DarkHud.GOLD, "s")
		DarkHud.text_px(self, box.position + Vector2(24, 42), "「%s」" % said, DarkHud.INK, "t")
	else:
		var big: bool = page().beat
		DarkHud.text_px(self, Vector2(size.x / 2.0, box.position.y + (26.0 if big else 32.0)), String(page().text) if big else said, LAMP_HI if big else DarkHud.INK, "m" if big else "t", 0)
	if _settled() and fmod(_t, 1.0) < 0.6:
		DarkHud.text_px(self, box.end - Vector2(20, 28), "▼", DarkHud.SUB, "s", 1)
