## 냄새 쫓기 화면 (C-322): 족장의 말 (한 번만) → 갈림 셋에서 발자국 고르기 → 결과. 규칙은 VillagePlay
class_name PlayTrail
extends PlayWindow

const CARD := Vector2(210, 250)
const SMELL_COLORS: Dictionary = {"풀": Color("8fd16a"), "흙": Color("b98a5e"), "피": Color("e0465a"), "꿀": Color("ffc44d")}


func _show_start() -> void:
	_clear()
	_text("냄새 쫓기", 20, GOLD)
	_text("족장이 땅에 코를 대더니, 한 번만 말한다.", 14, INK_DIM)
	_text("「%s」" % String(_game().beast.say), 18)
	_button("TrailHeard", "들었다", _show_fork.bind(""))


func _show_fork(note: String) -> void:
	_clear()
	_text("갈림길 %d / %d" % [_game().step + 1, VillageTrail.FORKS], 20, GOLD)
	_text((note + " " if note != "" else "") + "오늘 짐승의 발자국을 고르세요.", 14, INK_DIM)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_box.add_child(row)
	var seen: PackedStringArray = VillageTrail.TRAIL_SEEN[_game().step]
	var prints: Array = _game().forks[_game().step].prints
	for i in prints.size():
		var card := Button.new()
		card.name = "Print%d" % i
		card.focus_mode = Control.FOCUS_NONE
		card.custom_minimum_size = CARD
		card.draw.connect(_draw_print.bind(card, prints[i], seen))
		card.pressed.connect(_pick.bind(i))
		row.add_child(card)
	_button("TrailQuit", "그만둔다", func() -> void:
		_game().quit()
		_finish())


func _pick(i: int) -> void:
	var right: bool = _game().pick(i)
	if _game().over:
		_finish()
	else:
		_show_fork("냄새가 짙어진다." if right else "냄새가 옅어진다.")


func _finish() -> void:
	_show_result("냄새 쫓기 — %d / %d" % [_game().hits, VillageTrail.FORKS], "불가로 돌아간다")


## 발자국 카드: 깊을수록 진하고 테두리가 두꺼움 · 바람 줄기와 발끝의 방향 · 냄새 색 방울. 아래에 글로도
func _draw_print(card: Button, p: Dictionary, seen: PackedStringArray) -> void:
	var c := Vector2(card.size.x / 2.0, 92)
	var deep: bool = String(p.depth) == "깊음"
	card.draw_rect(Rect2(14, 14, card.size.x - 28, 156), Color("4a3630"))
	if seen.has("wind"):  # 바람은 늘 위에서 아래로. 안고 = 발끝이 위
		for i in 4:
			var x: float = 36.0 + i * 46.0
			card.draw_line(Vector2(x, 24), Vector2(x, 62), Color(0.75, 0.88, 1.0, 0.55), 2.0)
			card.draw_colored_polygon(PackedVector2Array([Vector2(x - 4, 60), Vector2(x + 4, 60), Vector2(x, 68)]), Color(0.75, 0.88, 1.0, 0.55))
	var up: float = -1.0 if not seen.has("wind") or String(p.wind) == WIND_INTO else 1.0
	var ink: Color = Color("1c1013") if deep else Color("7d6052")
	for part: Array in [[Vector2(0, 14), 19.0], [Vector2(-24, -8), 8.5], [Vector2(-9, -19), 9.0], [Vector2(9, -19), 9.0], [Vector2(24, -8), 8.5]]:
		var at: Vector2 = c + Vector2(part[0].x, part[0].y * -up) + Vector2(0, 10)
		if deep:  # 깊이 눌린 가장자리
			card.draw_circle(at + Vector2(0, 2), float(part[1]) + 4.0, Color("8a6650"))
		card.draw_circle(at, float(part[1]), ink)
	if seen.has("smell"):
		for i in 5:
			card.draw_circle(c + Vector2(-52 + i * 26, 60 - absf(i - 2) * 5.0), 4.0 + i % 2, SMELL_COLORS.get(String(p.smell), INK))
	var names: Dictionary = {"depth": "깊이: %s" % p.depth, "wind": "%s 걸음" % p.wind, "smell": "%s 냄새" % p.smell}
	var y: float = 192.0
	for k in seen:
		card.draw_string(card.get_theme_font("font"), Vector2(0, y), String(names[k]), HORIZONTAL_ALIGNMENT_CENTER, card.size.x, 15, INK)
		y += 22.0


const WIND_INTO: String = "바람을 안고"


func _game() -> VillageTrail:
	return play as VillageTrail
