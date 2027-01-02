class_name HomeForest
extends RefCounted
## 2막: 땅을 얻으면 (점령 · 동맹) 다음 새벽에 본거지 숲이 그 방향으로 한쪽 열림 (territory.md 「얻은 땅 쪽 숲」). 한 번 열린 쪽은 안 닫힘.

const TEXT: String = "home_forest"
static var NAMES: Dictionary = GameText.dict(TEXT, "NAMES")
static var LINES: Dictionary = GameText.dict(TEXT, "LINES")
static var SAID: Dictionary = GameText.dict(TEXT, "SAID")
## 카메라가 영주 집에서 열린 쪽 가운데로 가는 정도
const LOOK: float = 0.75


## 얻은 땅 쪽을 모두 엶. 새로 열린 쪽들
static func sync(run: RunState) -> Array[String]:
	var got: Array[String] = []
	var t: TerritoryLogic = run.territory
	if t == null or not run.in_act2():
		return got
	t.forest_act2 = true
	t.forest_ahead.clear()
	for realm: String in Act2Plan.ORDER:
		if Act2Plan.outcome_of(run.field_flags, realm) != "":
			got.append(realm)
		elif Act2Plan.duel_of(run.field_flags, realm) != Act2Plan.FOLDED:
			t.forest_ahead.append(realm)
	return ClearWork.open_sides(t, got)


## 새벽: 새로 열린 쪽을 알리고 아침 연출을 걸어 둠
static func dawn(run: RunState, notes: Array[String]) -> void:
	var t: TerritoryLogic = run.territory
	if t == null:
		return
	var before: int = t.map.land_cells(t.stage)
	var fresh: Array[String] = sync(run)
	var after: int = t.map.land_cells(t.stage)
	if after <= before:  # 옛 지도 · 2단계 전 (승급할 때 함께 열림)
		return
	t.forest_news.append_array(fresh)
	notes.append(String(LINES.note) % [_names(fresh), before, after])


static func _names(sides: Array) -> String:
	var out: PackedStringArray = []
	for side: String in sides:
		out.append(String(NAMES[side]))
	return " · ".join(out)


static func line(sides: Array) -> String:
	return String(LINES.prompt) % _names(sides)


## 안 열린 숲의 까닭 ("" = 지금은 못 여는 쪽)
static func closed_line(side: String) -> String:
	return String(LINES.ahead) % String(NAMES[side]) if NAMES.has(side) else String(LINES.closed)


## 아침 연출: 그쪽으로 카메라 → 숲이 걷힘 → (남쪽이면 이정표가 새로 섬)
static func scene(t: TerritoryLogic, sides: Array[String], before: Array) -> CutsceneData:
	var side: String = sides[-1]
	var d := CutsceneData.new()
	d.id = "forest_open"
	d.title = String(LINES.title)
	d.end_view = "territory"
	var steps: Array[Dictionary] = [
		{"do": "zoom", "px": StageUpScene.FAR_ZOOM}, {"do": "camera", "at": Vector2.ZERO},
		{"do": "tone", "color": StageUpScene.RITUAL}, {"do": "caption", "text": String(LINES.title)},
		{"do": "pan", "to": middle(t, side) * LOOK, "sec": 1.2},
		_say(String(SAID[side][0])),
		{"do": "land", "sec": StageUpScene.LAND_SECONDS, "shake": StageUpScene.LAND_SHAKE},
		{"do": "caption", "text": String(LINES.caption) % [_names(sides), t.map.land_cells(t.stage, before), t.map.land_cells(t.stage)]},
	]
	if sides.has("south"):
		steps.append({"do": "cross", "sec": StageUpScene.CROSS_SECONDS, "shake": StageUpScene.CROSS_SHAKE})
	steps.append(_say(String(SAID[side][1])))
	d.steps.assign(steps)
	return d


## 그 조각의 가운데 (영주 집에서 떨어진 칸)
static func middle(t: TerritoryLogic, side: String) -> Vector2:
	var sum := Vector2.ZERO
	var n: int = 0
	for y in t.map.size().y:
		for x in t.map.size().x:
			if t.map.side_of(Vector2i(x, y)) == side:
				sum += Vector2(x, y)
				n += 1
	return sum / maxf(n, 1.0) - t.castle_center()


static func _say(text: String) -> Dictionary:
	return {"do": "say", "who": "sebas", "portrait": "", "text": text}
