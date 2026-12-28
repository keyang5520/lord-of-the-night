class_name BloodScene
extends OathScene
## 강적의 피 (J-5): 쓰러뜨린 자리에서 피를 마심 → 스치는 기억 → 그날 밤 꺼진 네 칸 가운데 하나에 불이 켜짐 → 돌아온 힘.
## 틀 (쪽 넘기기 · 건너뛰기 · 스킬 쪽)은 OathScene 그대로. 글은 BloodReturn.TEXT

const SLOT_SECONDS: float = 1.5
## 한 박자 멈추는 줄 (글이 크게, 눌러도 이만큼은 머묾)
const BEATS: Array[String] = ["돌아보지 마!", "이름을 부른다", "딱."]
const BEAT_SECONDS: float = 1.1
const BLOOD := Color("c01830")

var _slots: Array[Dictionary] = []
var _skill: String = ""


## at = 강적의 자리, skill_id = 지금 돌아온 힘 ("" = 북쪽 골렘처럼 없음), slots = BloodReturn.lost
static func of(at: String, skill_id: String, slots: Array[Dictionary]) -> BloodScene:
	var scene := BloodScene.new()
	scene.name = "BloodScene"
	scene.friend = DarkActor.new("")
	scene._slots = slots
	scene._skill = skill_id
	for kind: String in ["drink", "memory"]:
		var list: Array = BloodReturn.lines(at, kind)
		for i in list.size():
			scene.pages.append({"kind": kind, "who": list[i][0], "text": list[i][1], "from": float(i) / list.size(), "part": 1.0 / list.size(),
					"beat": BEATS.any(func(b: String) -> bool: return String(list[i][1]).contains(b))})
	var back: Array = BloodReturn.line(at, "back")
	if skill_id != "":
		scene.pages.append({"kind": "slots"})
		scene.pages.append({"kind": "skill", "id": skill_id, "bond": "%s 「%s」" % back})
	elif not scene.pages.is_empty() and String(back[1]) != "":
		scene.pages.append({"kind": "memory", "who": back[0], "text": back[1], "from": 1.0, "part": 0.0, "beat": false})
	return scene


func _settled() -> bool:
	match String(page().get("kind", "")):
		"drink", "memory":
			return _shown >= String(page().text).length() and (not bool(page().beat) or _t >= BEAT_SECONDS)
		"slots":
			return _t >= SLOT_SECONDS
	return super()


## 멈추는 줄은 눌러도 바로 안 넘어감
func advance() -> void:
	if bool(page().get("beat", false)) and _t < BEAT_SECONDS:
		return
	super()


func _draw() -> void:
	super()
	match String(page().get("kind", "")):
		"drink": _draw_drink()
		"memory": _draw_memory()
		"slots": _draw_slots()


## 어둠 속에 숙인 미라벨: 바닥에서 핏방울이 떠올라 손으로 모이고, 둘레가 붉어짐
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
	_said_box()


## 기억: 불타던 성이 붉은 어둠 속에서 떠올랐다 흐려짐
func _draw_memory() -> void:
	var show: float = clampf(_t / 0.5, 0.0, 1.0)
	StoryArt.draw(self, size, "burning" if _skill != "" else "cellar", 0.0 if bool(page().beat) and _t < BEAT_SECONDS else _t)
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
		var now: bool = String(one.id) == _skill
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
