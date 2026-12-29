class_name ErrandScene
extends AuditScene
## 세바스의 심부름을 묻는 짧은 장면: 사람 사건 (LieScenes)과 같은 틀 — 할 일 줄을 누르면 그 자리에서 대화 · 고르기. 규칙은 SebasErrand.

var _run: RunState


func _init(scene: TerritoryScene, territory: TerritoryLogic) -> void:
	super(scene, territory)
	_run = scene.the_run


## 지금 물을 것이 없으면 null
func build() -> CutsceneData:
	var row: Dictionary = SebasErrand.open_row(_run)
	if row.is_empty():
		return null
	var options: Array = []
	for side: String in ["a", "b"]:
		options.append({"name": "Errand_" + side, "text": "%s\n%s" % [row[side].title, ChoiceFx.text(SebasErrand.outcome(row, side), _t)], "on": _answer.bind(side, String(row[side].say))})
	options.append({"name": "Errand_later", "text": "조금 있다가 정할게.", "on": func() -> Array: return []})
	return _data([{"do": "choice", "who": "sebas", "portrait": "sebas", "text": "저는 하나뿐입니다, 아가씨. 오늘은 둘 중 무엇을 할까요?", "options": options}, {"do": "caption", "text": ""}])


func _answer(side: String, said: String) -> Array:
	for line: String in SebasErrand.pick(_run, side):
		_log(line)
	return [_say("sebas", said, "smile")]


static func open(scene: TerritoryScene) -> void:
	if not scene.calm() or scene.day_done:
		return
	var data: CutsceneData = ErrandScene.new(scene, scene.terr).build()
	if data != null:
		scene.play_map_scene(data, func() -> void: scene.refresh())
