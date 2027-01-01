class_name CampCutscene
extends MapCutscene
## 밤 지도 위에 덮는 야영지 연출 (1막 엔딩 EndingCutscene이 이어 씀): 영지 지도 없이 전투 배경 한 장 앞에서 MapCutscene의 단계 (말 · 걷기 · 금화 …)를 재생.
## 더 아는 단계 (go · arrive · horse · paper · still, act의 book · lean_to)는 CutsceneData 머리말에.

## 그림은 장면이 끝날 때까지 쥐고 있음 (그리는 함수에서만 부르면 흰 화면이 됨)
const CAMP: Texture2D = preload("res://assets/pixel/battle/bg/camp_night.png")
const FIRE: Texture2D = preload("res://assets/pixel/village/bonfire.png")
const HORSE: Texture2D = preload("res://assets/pixel/cellar/varg_horse_cart.png")
const WAVE: Texture2D = preload("res://assets/cutscene/opening/03.png")  # 시작 컷씬: 숲의 등불에 손을 흔드는 미라벨

const CENTER := Vector2(0.4, 3.7)  # 화면 가운데의 칸
const CELL: float = 16.0  # 한 칸 (도트)
const CAMP_AT := Vector2(-362, -130)  # 화면 가운데에서 배경 왼쪽 위까지 (도트)
const COVER := Vector2(214, 108)  # 배경이 덮는 반쪽 너비 · 높이 (도트): 넘으면 한 배 더 키움
const FIRE_AT := Vector2(30, 26)
const CAMP_LIGHT := Color(1.25, 1.2, 1.25)
const LOWEST: float = 3.4  # 가운데에서 이만큼 아래 칸까지는 대화창에 안 가리게
const LEAN_SPEED: float = 4.0
const PAPER_W: float = 450.0
const PAPER_TOP: float = 70.0
const ROW_H: float = 34.0
const ROW_GAP: float = 0.35  # 새 줄이 하나씩 나오는 간격 (초)
const NOTE_H: float = 60.0
const RED := Color("7a1420")

var _going: Dictionary = {}  # 걷는 사람 → {path, look}
var _awaiting: bool = false
var _horse: Vector2 = Vector2.INF
var _paper: Dictionary = {}
var _still: Dictionary = {}


func play(p_data: CutsceneData) -> void:
	data = p_data
	_speed = data.walk_speed
	_view = "camp"


func _process(delta: float) -> void:
	for id: String in _going.keys():
		var a: Dictionary = _actor_dict(id)
		var path: Array = _going[id].path
		_step(a, (a.cell as Vector2).move_toward(path[0] as Vector2, float(a.get("speed", _speed)) * delta))
		if (a.cell as Vector2).distance_to(path[0] as Vector2) < 0.01:
			path.remove_at(0)
			if path.is_empty():
				_stop(id)
	if _awaiting and _going.is_empty():
		_awaiting = false
		_busy = false
	for a: Dictionary in _actors.values():
		if a.has("lean_to"):
			a["lean"] = move_toward(float(a.get("lean", 0.0)), float(a.lean_to), delta * LEAN_SPEED)
	if not _paper.is_empty():
		_paper.t += delta
		_paper.k += delta
	if not _still.is_empty():
		_still.t += delta
		if _still.t >= _still.sec:
			_still = {}
	super(delta)


func _play_step(s: Dictionary) -> void:
	match String(s.do):
		"go":
			_going[String(s.id)] = {"path": (s.path as Array).duplicate(), "look": s.look}
		"arrive":
			_awaiting = true
			_busy = true
		"horse":
			_horse = s.at
		"paper":
			if not s.has("title"):
				_paper = {}
				return
			var same: bool = String(_paper.get("title", "")) == String(s.title)
			if not same and not _skipping:
				sounds.play(String(s.get("sound", "c_paper")))
			var had: Array = [_paper.shown, not (_paper.note as Array).is_empty()] if same else [0, false]
			# t = 펼친 뒤 · k = 이번 줄들이 나온 뒤 흐른 초, from = 앞서 보이던 줄 수
			_paper = {"title": s.title, "lines": s.lines, "shown": int(s.show), "red": int(s.red), "kid": bool(s.get("kid", false)), "bill": bool(s.get("bill", false)),
				"torn": bool(s.get("torn", false)), "note": s.get("note", []), "t": float(_paper.t) if same else 0.0, "k": 0.0, "from": had[0], "had_note": had[1]}
		"still":
			_still = {"t": 0.0, "sec": float(s.sec), "tex": load(String(s.art)) if s.has("art") else WAVE}
			_wait_left = float(s.sec)
			_busy = true
		_:
			super(s)


func _stop(id: String) -> void:
	var a: Dictionary = _actor_dict(id)
	a.moving = false
	a.dir = _going[id].look
	a.look = true
	_going.erase(id)


func _finish_moves() -> void:
	super()
	for id: String in _going.keys():
		_actor_dict(id).cell = (_going[id].path as Array)[-1]
		_stop(id)
	_awaiting = false
	_still = {}


func _cell(at: Vector2) -> Vector2:
	return at


## 도트 하나의 크기: 배경이 화면을 다 덮는 가장 작은 배
func dot() -> float:
	return ceilf(maxf(size.x / (COVER.x * 2.0), size.y / (COVER.y * 2.0)) - 0.01)


## CENTER 칸이 놓이는 화면 자리
func _middle(px: float) -> Vector2:
	var floor_y: float = DialogBox.box_rect(size).position.y - 6.0 - LOWEST * CELL * px
	return Vector2(size.x / 2.0, minf(size.y / 2.0, floor_y)).round()


func place(cell: Vector2) -> Vector2:
	var px: float = dot()
	return _middle(px) + (cell - CENTER) * CELL * px


func _actor_art(id: String, file: String) -> Texture2D:
	var tex: Texture2D = super(id, file)
	return tex if tex != null else PixelArt.servant(absi(hash(id)))  # 이름 없는 동료


func _draw() -> void:
	var px: float = dot()
	_draw_back(px)
	var ids: Array = _actors.keys()
	ids.sort_custom(func(p: String, q: String) -> bool: return (_actors[p].cell as Vector2).y < (_actors[q].cell as Vector2).y)
	for id: String in ids:
		var a: Dictionary = _actors[id]
		var at: Vector2 = place(a.cell as Vector2)
		_draw_person(id, a, at, px)
		if bool(a.get("book", false)):
			_draw_book(at, px, a)
	draw_rect(Rect2(Vector2.ZERO, size), _tone)
	CoinFx.draw(self, place, _actors, _coin, px)
	if not _paper.is_empty():
		_draw_paper()
	if not _still.is_empty():
		_draw_still()
	_draw_over()
	super()  # 밝아지기 · 검은 띠 · 자막 · 대화창


func _draw_back(px: float) -> void:
	var mid: Vector2 = _middle(px)
	draw_texture_rect(CAMP, Rect2(mid + CAMP_AT * px, Vector2(CAMP.get_size()) * px), false, CAMP_LIGHT)
	var at: Vector2 = mid + FIRE_AT * px
	StoryArt.glow(self, at, 96.0 * px * (1.0 + 0.05 * sin(_clock * 9.0) + 0.03 * sin(_clock * 23.0)), Color("ff9a3c"), 0.5)
	var fire: Vector2 = Vector2(FIRE.get_size()) * px
	draw_texture_rect(FIRE, Rect2((at - Vector2(fire.x / 2.0, fire.y - 6.0 * px)).round(), fire), false)
	if _horse != Vector2.INF:
		var tall: Vector2 = Vector2(HORSE.get_size()) * px
		var rect := Rect2(place(_horse) + Vector2(-0.4, 0.4) * CELL * px - Vector2(0, tall.y), tall)
		_shadow(rect.position + Vector2(22, 66) * px, 16.0 * px)
		draw_texture_rect(HORSE, rect, false)


## 사람 · 종이 위, 대화창 밑에 덮는 것 (이어 쓰는 연출용)
func _draw_over() -> void:
	pass


## 손에 든 장부
func _draw_book(at: Vector2, px: float, a: Dictionary) -> void:
	var hand: Vector2 = (at + Vector2(signf((a.get("dir", Vector2.RIGHT) as Vector2).x) * 7.0, -9.0) * px).round()
	draw_rect(Rect2(hand - Vector2(5, 4) * px, Vector2(10, 8) * px), Color("1b1020"))
	draw_rect(Rect2(hand - Vector2(4, 3) * px, Vector2(8, 6) * px), Color("7a4634"))
	draw_rect(Rect2(hand - Vector2(3, 2) * px, Vector2(6, 4) * px), Color("e6d3a3"))
	draw_rect(Rect2(hand - Vector2(0, 3) * px, Vector2(1, 6) * px), Color("482634"))


## 펼친 장부 · 영수증이 놓이는 자리 (화면 위 가운데, 대화창 위)
func paper_rect() -> Rect2:
	var h: float = 84.0 + (_paper.lines as Array).size() * ROW_H + (NOTE_H if bool(_paper.bill) else 24.0)
	return Rect2(Vector2((size.x - PAPER_W) / 2.0 + 24.0, PAPER_TOP), Vector2(PAPER_W, h))


func _draw_paper() -> void:
	var e: float = ease(minf(float(_paper.t) / 0.35, 1.0), 0.3)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.03, 0.35 * e))
	var r: Rect2 = paper_rect()
	r.position.y -= (1.0 - e) * 60.0
	if not bool(_paper.torn):
		draw_rect(r.grow(12), Color("1b1020", e))
		draw_rect(r.grow(9), Color("5a3324", e))
	draw_rect(r, Color("1b1020", e))
	draw_rect(r.grow(-3), Color("efe6cc" if bool(_paper.bill) else "e6d3a3", e))
	if bool(_paper.torn):
		_draw_torn(r.grow(-3), e)
	var font: Font = ThemeDB.fallback_font
	draw_string(font, r.position + Vector2(24, 44), String(_paper.title), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("4a1c28", e))
	var lines: Array = _paper.lines
	for n in lines.size():
		var top: Vector2 = r.position + Vector2(18, 70.0 + n * ROW_H)
		draw_rect(Rect2(top + Vector2(0, ROW_H - 1.0), Vector2(PAPER_W - 36.0, 1)), Color(0.45, 0.3, 0.2, 0.18 * e))
		if n >= int(_paper.shown):
			continue
		var come: float = _come(maxi(n - int(_paper.from), 0)) if n >= int(_paper.from) else 1.0
		var red: bool = n == int(_paper.red)
		if red:
			draw_rect(Rect2(top, Vector2(PAPER_W - 36.0, ROW_H - 2.0)), Color(0.75, 0.15, 0.12, 0.22 * come * e))
		var big: bool = bool(_paper.kid) and n == 0
		draw_string(font, top + Vector2(10, 26 if big else 24), String(lines[n]), HORIZONTAL_ALIGNMENT_LEFT, -1, 27 if big else 19, Color(RED if red else Color("2a1a1c"), come * e))
	var note: Array = _paper.note
	if not note.is_empty():  # 여백의 다른 글씨: 작고 조금 기울고 푸른 잉크
		var come: float = 1.0 if bool(_paper.had_note) else _come(maxi(int(_paper.shown) - int(_paper.from), 0))
		var red: bool = int(_paper.red) == LedgerScene.NOTE_ROW
		var top: Vector2 = r.position + Vector2(18, 74.0 + lines.size() * ROW_H)
		if red:
			draw_rect(Rect2(top, Vector2(PAPER_W - 36.0, NOTE_H - 10.0)), Color(0.75, 0.15, 0.12, 0.22 * come * e))
		draw_set_transform(top + Vector2(40, 22), -0.02)
		for i in note.size():
			draw_string(font, Vector2(i * 14.0, i * 22.0), String(note[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(RED if red else Color("2f3560"), come * e))
		draw_set_transform(Vector2.ZERO)


## 뜯긴 종이 한 장: 표지 없이 아래가 들쭉날쭉
func _draw_torn(r: Rect2, e: float) -> void:
	const TEETH: int = 12
	for ink: bool in [true, false]:  # 테두리를 다 깐 뒤 종이
		for i in TEETH:
			var tooth := Rect2(r.position.x + i * r.size.x / TEETH, r.end.y - 1.0, r.size.x / TEETH, 4.0 + float(i * 7 % 5) * 3.0)
			draw_rect(tooth.grow_individual(3, 0, 3, 3) if ink else tooth, Color("1b1020" if ink else "e6d3a3", e))


## 새로 나오는 줄 가운데 i번째가 얼마나 보이나 (0 ~ 1)
func _come(i: int) -> float:
	return clampf((float(_paper.k) - i * ROW_GAP) * 3.0, 0.0, 1.0)


## 하얗게 번쩍이고 천천히 다가가는 그림, 다시 번쩍이며 돌아옴
func _draw_still() -> void:
	var t: float = _still.t
	var left: float = float(_still.sec) - t
	var view := Rect2(Vector2.ZERO, size)
	if t > 0.2:
		draw_rect(view, Color("08070c"))
		var tex: Texture2D = _still.tex
		var art: Vector2 = Vector2(tex.get_size()) * size.x / tex.get_width() * (1.0 + 0.05 * t)
		draw_texture_rect(tex, Rect2((size - art) / 2.0, art), false)
	var white: float = t / 0.2 if t < 0.2 else maxf(0.0, 1.0 - (t - 0.2) / 0.35)
	if left < 0.25:
		white = maxf(white, 1.0 - left / 0.25)
	draw_rect(view, Color(1, 1, 1, white))
