class_name EnvoyScene
extends AuditScene
## 4일 아침 「남작의 사자」 (day-play.md 12-0장): 걸어 들어와 땅을 내놓으라 하고, 커튼 친 집을 들여다보려다 돌아감. 지도 위 연출 (MapCutscene), 고르기 없음.
## 미라벨은 해가 떠 있어 문 밖으로 안 나옴 (HouseLife가 문 안에 그림). 자리는 영주 집 가운데에서 떨어진 칸이고, 지은 건물과 겹치면 가까운 빈칸으로 옮김.

const MORNING: Color = Color(1.0, 0.8, 0.5, 0.06)
const ZOOM: float = 48.0
const UP: Vector2 = Vector2(0, -1)
const DOWN: Vector2 = Vector2(0, 1)
const ENVOY_PACE: float = 3.0
## 두 사람이 이보다 붙어 서지 않게 (칸)
const APART: float = 0.8
const SEARCH: int = 4
## 토빈: 몸 반쪽만 보이는 자리 (영주 집 단계별, 그림의 벽 끝에 맞춤) · 숨을 때 더 들어가는 칸 · 나올 때 벗어나는 칸
const PEEK_X: Array[float] = [2.7, 3.3, 4.3]
const HIDE_IN: float = 1.5
const OUT: float = 0.4
const PEEK_Y: float = 0.6


func make() -> CutsceneData:
	var tobin: bool = _t.book.people.any(func(p: Dictionary) -> bool: return String(p.get("name", "")) == ResidentBook.SOLO_NAME)
	var door: bool = HouseLife.fits(_scene.grid_view, _t)  # 커진 집은 창 · 문 자리가 달라 커튼과 문 연출을 뺌
	# 서는 자리: 문 앞에서 마주 봄 → 창 쪽 → 반대쪽 창
	var envoy: Array[Vector2] = [_free(Vector2(-1.3, 5.5)), _free(Vector2(-0.7, 4.6)), _free(Vector2(1.9, 4.8))]
	var sebas: Array[Vector2] = [_free(Vector2(0.4, 5.1), envoy[0]), _free(Vector2(0.15, 4.4), envoy[1]), _free(Vector2(0.9, 4.5), envoy[2])]
	var enter: Array = [Vector2(0.3, 10.5), Vector2(0.3, 6.5)]
	if not _clear(enter[0], enter[1]):
		enter = _inward()
	var steps: Array = [{"do": "hide_people"}, {"do": "fronts"}, {"do": "zoom", "px": ZOOM}, {"do": "camera", "at": Vector2(0.4, 3.7)}, {"do": "tone", "color": MORNING}]
	if door:
		steps.append({"do": "house_set", "curtain": true})
	steps.append_array([{"do": "caption", "text": "%d일 아침" % _t.day}, {"do": "wait", "sec": 0.6},
		{"do": "actor", "id": "envoy", "at": enter[0], "sprite": "envoy"}, {"do": "act", "id": "envoy", "speed": ENVOY_PACE},
		_go("envoy", enter.slice(1) + _route(enter[-1], envoy[0])), _look("envoy", UP), _wait(0.3)])
	var out: Vector2 = _free(Vector2(0.4, 4.0))
	steps.append_array([{"do": "actor", "id": "sebas", "at": out}, {"do": "act", "id": "sebas", "speed": 2.6},
		_go("sebas", _route(out, sebas[0])), _look("sebas", envoy[0] - sebas[0]), _look("envoy", sebas[0] - envoy[0]), {"do": "caption", "text": ""}, _wait(0.3),
		_say("sebas", "이른 아침에 어쩐 일이십니까. 케일 남작님 댁에서 오셨지요."),
		_say("envoy", "이 땅은 본디 남작령이오. 누구 허락을 받고 사는 거요?"),
		_say("sebas", "주인 없는 마을이라 들었습니다. 개간 신청서도 성읍에 냈고요.", "smile"),
		_say("envoy", "그 신청서를 남작님도 보셨소. 그래서 내가 온 거요."),
		_say("sebas", "그럼 옛 장부도 보셨겠군요. 세금 낼 때는 없는 마을이라고 적혀 있었습니다. 남작님 서명으로요.", "stern")])
	# 움찔 물러섬. 여기서부터 언짢은 얼굴
	var back: Vector2 = envoy[0] - (sebas[0] - envoy[0]).normalized() * 0.3
	steps.append_array([{"do": "hop", "id": "envoy", "to": back, "sec": 0.22, "high": 2.0}, _wait(0.8),
		_sour("…아무튼 감찰청에 고발했소. 7일에 감찰관이 올 때 남작님도 같이 오실 거요."), _wait(0.3), _look("envoy", UP), _wait(0.8),
		_sour("아침인데 커튼을 다 쳐 놨군. 주인은 안에 있소?")])
	# 창 쪽으로 다가가면 막아섬, 반대쪽으로 돌아가면 또
	steps.append_array([_go("envoy", _route(back, envoy[1])), _look("envoy", sebas[1] - envoy[1]),
		{"do": "act", "id": "sebas", "speed": 5.0}, _go("sebas", _route(sebas[0], sebas[1])), _look("sebas", envoy[1] - sebas[1]), _wait(0.3),
		_say("sebas", "아가씨는 몸이 약하셔서 볕을 못 보십니다.", "smile"),
		_go("envoy", _through(envoy[1], [_free(Vector2(-0.4, 5.5)), _free(Vector2(1.7, 5.5)), envoy[2]])),
		_go("sebas", _route(sebas[1], sebas[2])), _look("sebas", envoy[2] - sebas[2]), _look("envoy", sebas[2] - envoy[2]), _wait(0.6)])
	var side: float = _tobin_side()
	var peek: float = _peek_x()
	var hide := Vector2(side * (peek - HIDE_IN), PEEK_Y)
	if tobin:
		steps.append_array([{"do": "actor", "id": "tobin", "at": hide}, {"do": "act", "id": "tobin", "speed": 2.0},
			_go("tobin", [Vector2(side * peek, PEEK_Y)]), _look("tobin", DOWN), _wait(0.5)])
	steps.append(_sour("…그리고 이 집 지하에 있던 사람. 그자도 돌려보내시오."))
	if tobin:
		steps.append({"do": "hop", "id": "tobin", "to": hide, "sec": 0.22, "high": 3.0})
	var turn: Vector2 = _free(Vector2(0.3, 7.1))
	var leave: Array = [Vector2(0.3, 11.0)] if _clear(turn, Vector2(0.3, 11.0)) else _outward(turn)
	steps.append_array([_wait(0.9), _say("sebas", "….", "surprised"), _say("sebas", "무슨 말씀인지 모르겠습니다.", "stern"), _sour("7일까지요. 분명히 전했소."),
		_go("envoy", _through(envoy[2], [_free(Vector2(1.0, 6.1)), turn])), _look("envoy", UP), _look("sebas", DOWN), _wait(1.2),
		_go("envoy", leave), {"do": "leave", "id": "envoy"}, _wait(0.4)])
	steps.append_array(_after(tobin, door, sebas[2], side, peek))
	return _finish(steps)


## 사자가 간 뒤: 미라벨은 문 안에서만 내다봄
func _after(tobin: bool, door: bool, sebas: Vector2, side: float, peek: float) -> Array:
	var steps: Array = []
	if door:
		steps.append_array([{"do": "house_set", "open": HouseLife.HALF, "who": "lord"}, _wait(0.6)])
	steps.append_array([_say("mirabel", "…갔어?", "troubled"), _look("sebas", UP), _wait(0.2), _say("sebas", "갔습니다. 나오지는 마십시오. 해가 떴습니다.")])
	if door:
		steps.append({"do": "house_set", "open": HouseLife.WIDE})
	if tobin:
		var from := Vector2(side * (peek + OUT), 1.0)
		var at: Vector2 = _free(Vector2(side * 2.1, 4.9), sebas)
		steps.append_array([{"do": "act", "id": "tobin", "speed": 3.2}, {"do": "actor", "id": "tobin", "at": from},
			_go("tobin", _through(from, [Vector2(from.x, 4.8), at])), _look("tobin", sebas - at), _look("sebas", at - sebas), _wait(0.2),
			_say("tobin", "저… 저를 돌려보내시는 건 아니죠?", "tobin_weak"), _say("mirabel", "안 보내. 너는 우리 목수잖아.", "pout"),
			{"do": "hop", "id": "tobin", "to": at, "sec": 0.3, "high": 4.0}, _wait(0.3)])
	var seen: String = "…나도 봤을까? 밤에 나가는 거." if _scene.the_run.went_out() else "…나도 봤을까?"
	steps.append_array([_say("mirabel", "그런데 이상해. 토빈이 지하에 있던 건 우리밖에 모르는데.", "troubled"), _look("sebas", UP), _wait(0.3),
		_say("sebas", "저희 말고도 누가 이 집을 지켜보고 있었군요.", "worried"), _wait(0.6),
		_say("mirabel", seen, "troubled"), _say("sebas", "모르겠습니다. 7일까지는 더 조심하셔야겠습니다.", "worried"),
		_say("mirabel", "감찰관이 지하를 보자고 하면 어떡해.", "troubled"), _say("sebas", "그래서 관을 책상으로 바꿔 둔 겁니다.", "smile"), _wait(0.5)])
	if door:
		steps.append_array([{"do": "house_set", "open": HouseLife.HALF}, _wait(0.3), {"do": "house_set", "open": HouseLife.SHUT}, _wait(1.2)])
	return steps


## 이야기가 밀린 판은 대사 속 날짜도 밀림
func _finish(steps: Array) -> CutsceneData:
	for s: Dictionary in steps:
		if String(s.do) == "say":
			s.text = _scene.the_run.rescue_log.story_text(String(s.text))
	var d: CutsceneData = _data(steps)
	d.id = "envoy"
	return d


func _sour(text: String) -> Dictionary:
	return _say("envoy", text, "envoy_sour")


func _go(id: String, path: Array) -> Dictionary:
	return {"do": "walk", "id": id, "path": path, "follow": false}


func _look(id: String, dir: Vector2) -> Dictionary:
	return {"do": "face", "id": id, "dir": dir}


func _wait(sec: float) -> Dictionary:
	return {"do": "wait", "sec": sec}


# ── 자리 찾기 ────────────────────────────────────────

func _cell_of(at: Vector2) -> Vector2i:
	return Vector2i((at + _t.castle_center()).floor())


## 이 자리에 설 수 있으면 그대로, 막혔으면 집 앞쪽의 가장 가까운 빈칸 (other = 마주 선 사람, 겹치지 않게)
func _free(want: Vector2, other: Vector2 = Vector2.INF) -> Vector2:
	if _t.logistics.lord_walkable(_cell_of(want)) and want.distance_to(other) >= APART:
		return want
	var best: Vector2 = want
	var gap: float = INF
	var front: int = _t.map.castle_rect().end.y
	var home: Vector2i = _cell_of(want)
	for y in range(maxi(home.y - SEARCH, front), home.y + SEARCH + 1):
		for x in range(home.x - SEARCH, home.x + SEARCH + 1):
			var at: Vector2 = _rel(Vector2i(x, y))
			if at.distance_to(want) < gap and at.distance_to(other) >= APART and _t.logistics.lord_walkable(Vector2i(x, y)):
				best = at
				gap = at.distance_to(want)
	return best


## 곧장 걸어도 막힌 칸을 안 지나나
func _clear(from: Vector2, to: Vector2) -> bool:
	var n: int = maxi(ceili(from.distance_to(to) * 4.0), 1)
	for i in n + 1:
		if not _t.logistics.lord_walkable(_cell_of(from.lerp(to, float(i) / n))):
			return false
	return true


## 걸어갈 길 (from은 빼고): 곧장, 막혔으면 돌아서. 길이 없으면 곧장
func _route(from: Vector2, to: Vector2) -> Array:
	if _clear(from, to):
		return [to]
	var out: Array = []
	for c: Vector2i in _t.logistics.path_for_lord(_cell_of(from), _cell_of(to)):
		out.append(_rel(c))
	if not out.is_empty():
		out.remove_at(out.size() - 1)
	out.append(to)
	return out


func _through(from: Vector2, points: Array) -> Array:
	var out: Array = []
	for p: Vector2 in points:
		out.append_array(_route(from, p))
		from = p
	return out


## 곧장 내려가는 길이 막혔을 때: 들어온 길로 되돌아감
func _outward(from: Vector2) -> Array:
	var back: Array = _inward()
	back.reverse()
	return _route(from, back[0]) + back.slice(1)


func _peek_x() -> float:
	return PEEK_X[clampi(_t.stage, 1, PEEK_X.size()) - 1]


## 토빈이 숨을 쪽 (1 오른쪽 · -1 왼쪽): 집 옆이 비어 있는 쪽
func _tobin_side() -> float:
	var x: float = _peek_x() + OUT
	for side: float in [1.0, -1.0]:
		if _clear(Vector2(side * x, 1.0), Vector2(side * x, 4.8)):
			return side
	return 1.0
