class_name SparMotion
## 대련장에서 대련하는 모습 (C-294): 대련 중인 동료가 나무칼로 둘씩 맞붙고, 남는 한 사람은 허수아비를 침.
## 몸은 동료 걷기 시트의 「팔 없는 몸」, 팔 · 나무칼은 WorkMotion의 내리치기 자세를 그대로 씀. 그림만 (경험 · 피로와 상관없음).
## 자리 · 짝은 (사람 수, 시각)만으로, 몸짓은 시간으로만 정함 → 저장할 것 없음

## 자리 (대련장 왼쪽 위 칸부터, 발): 허수아비 앞 · 한 쌍 (가운데) · 두 쌍 (왼쪽 · 오른쪽)
const DUMMY_AT := Vector2(2.95, 2.62)
const ONE_PAIR: Array[Vector2] = [Vector2(4.0, 4.95)]
const TWO_PAIRS: Array[Vector2] = [Vector2(2.25, 4.95), Vector2(5.75, 4.95)]
## 마주 선 두 사람 사이 (칸)
const GAP: float = 1.9
## 한 합 (초) · 한 판의 합 수 · 판 사이 숨 고르기 (합)
const BEAT: float = 1.25
const ROUND: int = 6
const REST: int = 2
## 짝을 바꾸는 간격 (게임 시간, 분)
const SWAP_MIN: int = 60
## 동료마다 [소매, 살, 옷, 허리띠, 허리, 바지, 신발, 신발 어두운 쪽]
const COLORS: Dictionary = {
	"h_bram": ["2f8a4c", "eeb283", "2f8a4c", "ffd75e", "562c2a", "562c2a", "8a4e34", "562c2a"],
	"h_brann": ["2f68c8", "ffcfa0", "8a4e34", "eceaf4", "2f68c8", "562c2a", "8a4e34", "562c2a"],
	"h_kas": ["3a3450", "eeb283", "3a3450", "8a4e34", "2a2238", "2a2238", "4c2e2c", "321c24"],
	"h_sera": ["25857f", "ffdcc0", "8a4e34", "eceaf4", "562c2a", "562c2a", "8a4e34", "562c2a"],
	"h_elin": ["3a4288", "ffdcc0", "ffc94a", "ffd75e", "f0e4cc", "24244e", "4c2e2c", "321c24"],
}

static var _bodies: Dictionary = {}


## count명 중 index번째의 자리와 할 일: {"at" 칸 (대련장 왼쪽 위부터), "flip" 보는 쪽, "pair" 짝 번호 (−1 = 허수아비), "side" 0 · 1}.
## minute = 게임 시각 (분): SWAP_MIN마다 짝과 허수아비 차례가 돌아감
static func place(index: int, count: int, minute: int) -> Dictionary:
	var turn: int = floori(minute / float(SWAP_MIN))
	var pairs: int = count / 2
	var seat: int = index
	if count == 3:
		seat = posmod(index + turn, 3)
	elif count >= 4 and index > 0:  # 첫 사람은 그대로, 나머지가 돌아 짝이 바뀜
		seat = 1 + posmod(index - 1 + turn, count - 1)
	if seat >= pairs * 2 or pairs == 0:
		return {"at": DUMMY_AT, "flip": 1.0, "pair": -1, "side": 0}
	var mid: Vector2 = (ONE_PAIR if pairs == 1 else TWO_PAIRS)[mini(seat / 2, 1)]
	var side: int = seat % 2
	return {"at": mid + Vector2((-0.5 if side == 0 else 0.5) * GAP, 0.0), "flip": 1.0 if side == 0 else -1.0, "pair": seat / 2, "side": side}


## 지금 몸짓: {"stage" WorkMotion 자세, "dx" 앞 (+) · 뒤 (−) 도트, "dy" 도트, "clash" 부딪힌 뒤 0~1 (−1 = 없음), "swing" 휘두른 자국}
static func pose(pair: int, side: int, time: float) -> Dictionary:
	var out: Dictionary = {"stage": "ready", "dx": 0.0, "dy": 0.0, "clash": -1.0, "swing": false}
	var t: float = time + (0.0 if pair < 0 else 0.55 * pair)
	var n: int = floori(t / BEAT)
	var ph: float = t / BEAT - n
	var beat: int = posmod(n, ROUND + REST)
	var bout: int = floori(n / float(ROUND + REST))
	if beat >= ROUND:  # 숨 고르기: 어깨가 오르내림
		out.dy = 1.0 if fmod(ph + 0.2 * side, 0.5) < 0.25 else 0.0
		if pair >= 0:
			out.dx = -2.0
		return out
	var roll: int = absi(hash(bout * 131 + beat * 17 + pair * 7))
	var attacks: bool = pair < 0 or (beat + bout) % 2 == side
	if attacks:
		out.stage = "ready" if ph < 0.16 or ph >= 0.86 else "back" if ph < 0.34 else "over" if ph < 0.46 else "strike" if ph < 0.56 else "hit"
		if pair >= 0:
			out.dx = 4.0 if ph >= 0.4 and ph < 0.8 else 2.0 if ph >= 0.3 and ph < 0.9 else 0.0
		out.swing = out.stage == "strike"
		if pair < 0 and ph >= 0.56 and ph < 0.8:
			out.clash = (ph - 0.56) / 0.24
		return out
	if roll % 3 == 0:  # 뒤로 뛰어 피함
		if ph >= 0.42 and ph < 0.86:
			var k: float = (ph - 0.42) / 0.44
			out.dx = -7.0 * sin(PI * minf(k * 1.2, 1.0))
			out.dy = -3.0 * sin(PI * minf(k * 2.0, 1.0))
		return out
	if ph >= 0.36 and ph < 0.84:  # 칼을 들어 막음: 부딪힌 순간 불꽃 + 밀려남
		out.stage = "over"
		if ph >= 0.52:
			out.dx = -2.0 if ph < 0.76 else -1.0
			if ph < 0.76:
				out.clash = (ph - 0.52) / 0.24
	return out


## 대련하는 동료 한 명. foot = 화면 발 자리, u = 칸 크기 / 16
static func draw(ci: CanvasItem, tex: Texture2D, named: String, foot: Vector2, u: float, spot: Dictionary, time: float) -> void:
	var body: Dictionary = _body(tex, named)
	if body.is_empty():
		return
	var p: Dictionary = pose(int(spot.pair), int(spot.side), time)
	var flip: float = float(spot.flip)
	ci.draw_set_transform(foot + Vector2(roundf(p.dx) * flip - 8.0 * flip, roundf(p.dy) - 32.0) * u, 0.0, Vector2(flip * u, u))
	var pic: Texture2D = WorkMotion.pose_picture(body, "sword", String(p.stage), flip > 0.0)
	ci.draw_texture_rect(pic, Rect2(Vector2(-1, 3) - Vector2(WorkMotion.POSE_AT), Vector2(WorkMotion.POSE_SIZE)), false)
	if p.swing:
		for y in WorkMotion.POSE_TRAIL.size():
			for x in WorkMotion.POSE_TRAIL[y].length():
				if WorkMotion.POSE_TRAIL[y][x] != ".":
					ci.draw_rect(Rect2(12 + x, 1 + y, 1, 1), WorkMotion.TRAIL[WorkMotion.POSE_TRAIL[y][x]])
	if p.clash >= 0.0:
		_clash(ci, Vector2(28, 22) if int(spot.pair) < 0 else Vector2(18, 15), p.clash, int(spot.pair) < 0)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 나무칼이 부딪힌 자리: 여덟 갈래 번쩍 → 튀는 조각 (허수아비는 지푸라기)
static func _clash(ci: CanvasItem, at: Vector2, k: float, straw: bool) -> void:
	if k < 0.45:
		var far: float = 3.0 + k * 8.0
		for i in 8:
			var d: Vector2 = Vector2.RIGHT.rotated(TAU * i / 8.0)
			for r in 3:
				var q: Vector2 = (at + d * (far - r)).floor()
				ci.draw_rect(Rect2(q, Vector2.ONE), Color("fffdf0") if r == 0 else Color("f8d068"))
	for i in 5:
		var a: float = (i / 4.0 - 0.5) * 2.6
		var q := Vector2(at.x + sin(a) * 12.0 * k, at.y - cos(a) * 9.0 * k + 14.0 * k * k).floor()
		ci.draw_rect(Rect2(q, Vector2(2, 1) if straw else Vector2.ONE), Color("f6d777") if straw else Color("f8d068"))


## WorkMotion 자세 그림이 받는 몸 (18×29): 걷기 시트 넷째 칸 (팔 · 무기 없는 앞모습)의 가운데 아래
static func _body(tex: Texture2D, named: String) -> Dictionary:
	if tex == null or not COLORS.has(named):
		return {}
	if _bodies.has(named):
		return _bodies[named]
	var sheet: Texture2D = PixelArt.walk_sheet(tex)
	if sheet == null:
		return {}
	var cell: Vector2i = Vector2i(PixelArt.walk_cell(sheet))
	var all: Image = sheet.get_image()
	if all.is_compressed():
		all.decompress()
	all.convert(Image.FORMAT_RGBA8)
	var img: Image = all.get_region(Rect2i(Vector2i(3 * cell.x + (cell.x - 18) / 2, cell.y - 29), Vector2i(18, 29)))
	var c: Array = COLORS[named]
	_bodies[named] = {"tex": ImageTexture.create_from_image(img), "img": img, "sleeve": Color(c[0]), "skin": Color(c[1]),
		"t": Color(c[2]), "c": Color(c[3]), "v": Color(c[4]), "n": Color(c[5]), "e": Color(c[6]), "E": Color(c[7])}
	return _bodies[named]
