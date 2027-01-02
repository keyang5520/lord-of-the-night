class_name EndingText
extends RefCounted
## 1막 끝 화면의 글 (C-119 · C-132, story/act1.md 4장). 화면 (ending_scene.gd)과 떼어 화면 없이도 테스트.
## 이긴 판의 움직이는 장면은 EndingPlay, 여기에는 그 사이의 글 한 장 (모닥불)과 진 판의 글.

## 남작 처리 고르기 (C-132): 2막에 흔적. 런의 field_flags에 「act1_baron:<id>」를 남김
const BARON_CHOICES: Array[Dictionary] = [
	{"id": "drank", "label": "피를 마신다", "path": "공포의 길"},
	{"id": "jailed", "label": "감옥에 가둔다", "path": "자애의 길"},
]
const CHOICE_PROMPT: String = "이 사람을 어떻게 할까."
## 4일 밤 모닥불의 끝 (LieThread jonas_end). "" = 못 만남
static var FIRE_END: Dictionary = GameText.dict("ending_text", "FIRE_END")

## 진 판의 마지막 장: 되돌아갈 새벽이 남아 있을 때만
const REWIND: String = "관 뚜껑이 열린다. 세바스가 식은 차를 치우고 새 차를 내려놓는다. \"악몽을 꾸셨습니까, 아가씨. …꿈이었다면, 아직 고칠 수 있겠군요.\""


## 끝 종류 (RunState.act_over: won:<영지> · exposed · conquered:<영지>)마다 넘겨 볼 글. 이긴 판은 두 장면 사이의 모닥불 한 장
static func lines_for(over: String, day: int, run: RunState = null) -> PackedStringArray:
	if not over.begins_with("won"):
		return _lost_lines(over, day)
	var fire: String = String(run.field_flags.get(Flags.JONAS_END, "")) if run != null else ""
	return PackedStringArray([String(FIRE_END.get(fire, FIRE_END[""]))])


## 마을이 창문을 여는가: "fear" 공포의 길 · "trusted" 믿게 한 말 (LieThread.trusted) · "slip" 말이 어긋난 판
static func village(run: RunState) -> String:
	if run.territory != null and RulePath.of(run.territory) == "fear":
		return "fear"
	return "trusted" if LieThread.trusted(run) else "slip"


## 그 줄의 뒤에 깔 도트 배경 (StoryArt.BACKS) · 왼쪽 사람 · 오른쪽 사람 ("인물/표정", 없으면 ""). 못 찾으면 앞 장의 배경을 그대로
const PLACES: Array[Array] = [["한나의 집에", "gate_home", "hanna", "mirabel/troubled"], ["한나가 문 앞에", "gate_home", "hanna", "mirabel/troubled"],
	["남쪽에서 편지가", "supper", "sebas/worried", "mirabel/troubled"], ["요나스네 굴뚝", "gate_home", "liese", "mirabel/pout"], ["요나스가 모닥불", "gate_home", "jonas", "mirabel/troubled"], ["숲길의 모닥불", "gate_home", "", "mirabel/troubled"],
	["갈림길을 넘었다", "burning", "", ""], ["영주 집 문을 부쉈다", "burning", "", ""], ["관 뚜껑이 열린다. 세바스", "cellar", "sebas", ""]]


## 그 줄의 [배경, 왼쪽, 오른쪽] (없으면 빈 배열)
static func place_of(line: String) -> Array:
	for row: Array in PLACES:
		if line.contains(row[0]):
			return row.slice(1)
	return []


static func _lost_lines(over: String, day: int) -> PackedStringArray:
	var realm: String = over.get_slice(":", 1) if over.contains(":") else ""
	var fin: Dictionary = (load(RunState.FRONTIER_MAP) as NightMapData).finale.get(realm, {})
	if over.begins_with("conquered"):
		return PackedStringArray([
			"%s 갈림길을 넘었다. 방어선은 한 밤을 버티지 못했다." % BattleTypes.josa(String(fin.get("army", "이웃 군대")), "이", "가"),
			"영주 집 지붕에 %s 걸렸다. 영지민들은 새 주인에게 고개를 숙였다." % BattleTypes.josa(String(fin.get("flag", fin.get("symbol", "남의 깃발"))), "이", "가"),
			"세바스: \"마차는 준비해 뒀습니다. …이번에도, 집은 못 지켰습니다.\"",
			"영지는 지도에서 지워졌다. (%d일)" % day,
		])
	return PackedStringArray([
		"심판관들이 영주 집 문을 부쉈다. 관 뚜껑이 열리고, 횃불이 안을 비췄다.",
		"다정한 영주님의 정체를 온 마을이 보았다. 누군가는 울었고, 누군가는 돌을 들었다.",
		"세바스: \"들키셨습니다, 아가씨. 다음엔… 조금만 덜 드시지요.\"",
		"「들킨 영주」 — 영지는 교단의 것이 되었다. (%d일)" % day,
	])


## 「1막 완료」 화면 글 (C-224): 끝낸 판을 이어하기로 다시 열었을 때
static func done_text(place: String, day: int, level: int, residents: int, baron: String, run: RunState = null) -> String:
	var fate: String = {"drank": "피를 마셨다", "jailed": "지하 감옥에 있다"}.get(baron, "")
	return "\n".join(PackedStringArray([
		"%s%d일 밤, 케일 남작령에 붉은 깃발을 꽂았다." % [place + " · " if place != "" else "", day],
		"영주 레벨 %d · 영지민 %d명%s" % [level, residents, " · 케일 남작: %s" % fate if fate != "" else ""],
	]) + (LieThread.summary(run) if run != null else PackedStringArray()) + PackedStringArray([
		"",
		"%d일 아침, 밤은 더 먼 땅으로 이어집니다." % (day + 1),
	]))
