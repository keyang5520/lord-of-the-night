class_name EndingText
extends RefCounted
## 1막 끝 화면의 글 (C-119 · C-132, story/act1.md 4장). 화면 (ending_scene.gd)과 떼어 화면 없이도 테스트

## 이 줄이 오면 화면이 [▶] 대신 고르기 버튼을 보임 (케일 남작 처리, C-132)
const CHOICE: String = "@choice"
## 남작 처리 고르기 (C-132): 글만 · 2막에 흔적 — 런의 field_flags에 「act1_baron:<id>」를 남김
const BARON_CHOICES: Array[Dictionary] = [
	{"id": "drank", "label": "피를 마신다", "path": "공포의 길",
		"text": "미라벨이 남작의 목덜미를 잡는다. 비명은 길지 않았다. 반지 낀 손이 바닥에서 한 번 떨리고 멈춘다."},
	{"id": "jailed", "label": "감옥에 가둔다", "path": "자애의 길",
		"text": "남작은 지하 감옥으로 끌려간다. 세바스: \"길을 아는 자는 늘 쓸모가 있지요. 이번엔 우리 쪽 길을 알려 주게 될 겁니다.\""},
]
## 고르기 위에 보일 글
const CHOICE_PROMPT: String = "떨고 있는 남작을 내려다본다. 이 자를 어떻게 할까."


## 새 이야기에만 있는 장면 (C-260)
const LAMP_TAKEN: String = "불이 꺼진 성문 등을 미라벨이 들어 올린다. 칼로 긁어 낸 자리 아래, 붉은 달이 그대로 있다. \"…찾았다. 집에 가자.\""
static var LAMP_HUNG: String = GameText.table("ending_text", "LAMP_HUNG")
const DIARY_LAST: String = "젖어 붙어 있던 어머니의 일기, 마지막 장이 떨어진다. 「오늘 밤이 마지막이라면, 카시안에게 문을 맡긴다. 그 아이는 알 것이다.」 미라벨은 한참 동안 넘길 장이 없는 일기를 들고 서 있다."

## 카시안 (2일 목검 → 5일 서명 → 11일 장부)의 끝: 일기 다음, 「1막 끝」 앞
const SWORD_LAST: String = "세바스가 묻는다. \"목검은 어떻게 할까요, 아가씨.\" 미라벨은 그것을 등 아래, 문 바로 안쪽에 세워 둔다. \"두어. 문을 열어 준 애니까, 닫는 법도 물어봐야지.\""

## 고르기 앞: 7년을 쫓은 사람과의 짧은 대화
const BARON_TALK: PackedStringArray = [
	"미라벨이 남작 앞에 쪼그려 앉는다. \"7년 동안 뭐라고 물을지 연습했어.\" 남작이 고개를 든다. \"그 밤, 길이 어둡지는 않았어?\"",
	"\"…밝았소. 문에 걸린 등을 떼어 들고 갔으니까.\" 남작은 한참 만에 말을 잇는다. \"창문에서 영애가 손을 흔드셨소. 손님인 줄 알고. …나도 흔들었소.\"",
	"\"기억나.\" 미라벨이 말한다. \"인사를 잘하는 아저씨라고 생각했어.\"",
]
## 고른 뒤 남작 성의 아침 (지도 장면 다음)
const BARON_AFTER: Dictionary = {
	"drank": "남작 성의 하인들이 아침 식탁을 차린다. 의자 하나가 빈다. 아무도 찾지 않는다. 세바스가 밀린 품삯 일곱 달 치를 센다. 미라벨은 입을 헹군다. \"겁 맛이었어. 그게 다였어.\"",
	"jailed": "지하 감옥에서 남작이 벽에 길을 그린다. 뒷길, 앞길, 기사단이 올 길. \"이번에는 누구를 안내하는 거요?\" 미라벨은 대답 대신 계단에 등을 하나 걸어 준다. 바람이 불면 꺼지는, 보통 등이다.",
}

## 마을이 문을 여는가: 믿게 한 말 (LieThread.trusted) · 공포의 길 · 말이 어긋난 판. %s = 첫날의 핑계
static var VILLAGE_END: Dictionary = GameText.dict("ending_text", "VILLAGE_END")
## 4일 밤 모닥불의 끝 (LieThread jonas_end). "" = 못 만남
static var FIRE_END: Dictionary = GameText.dict("ending_text", "FIRE_END")

## 진 판의 마지막 장: 되돌아갈 새벽이 남아 있을 때만
const REWIND: String = "관 뚜껑이 열린다. 세바스가 식은 차를 치우고 새 차를 내려놓는다. \"악몽을 꾸셨습니까, 아가씨. …꿈이었다면, 아직 고칠 수 있겠군요.\""


## 끝 종류 (RunState.act_over: won:<영지> · exposed · conquered:<영지>)마다 넘겨 볼 글
## 이긴 판: 빼앗은 등 · 등을 문에 검 · 어머니의 일기 마지막 장을 더함
## run이 있으면 이 판의 선택에 따라 두 장이 달라짐 (마을 · 모닥불)
static func lines_for(over: String, day: int, run: RunState = null) -> PackedStringArray:
	var lines: PackedStringArray = _lines_for(over, day)
	if not over.begins_with("won"):
		return lines
	lines.insert(lines.size() - 1, DIARY_LAST)
	lines.insert(lines.size() - 1, SWORD_LAST)
	lines.insert(lines.find(CHOICE) + 1, LAMP_HUNG)
	var ask: int = lines.find(CHOICE)
	for i in BARON_TALK.size():
		lines.insert(ask + i, BARON_TALK[i])
	lines.insert(0, LAMP_TAKEN)
	if run != null and run.territory != null:
		var how: String = "fear" if RulePath.of(run.territory) == "fear" else "trusted" if LieThread.trusted(run) else "slip"
		var fire: String = String(FIRE_END.get(String(run.field_flags.get("jonas_end", "")), FIRE_END[""]))
		var at: int = lines.find(LAMP_HUNG) + 1
		lines.insert(at, fire)
		lines.insert(at, String(VILLAGE_END[how]) % LieThread.said(run) if how == "trusted" else String(VILLAGE_END[how]))
	return lines


## 남작을 어떻게 했는지 고른 뒤의 글 목록: 고르기 줄을 뒷글로 바꾸고, 지도 장면 다음에 그 성의 아침을 더함
static func with_choice(lines: PackedStringArray, id: String) -> PackedStringArray:
	var out: PackedStringArray = lines.duplicate()
	var at: int = out.find(CHOICE)
	if at < 0 or not BARON_AFTER.has(id):
		return out
	out[at] = choice_text(id)
	for i in out.size():
		if out[i].begins_with("세바스가 지도를"):
			out.insert(i + 1, String(BARON_AFTER[id]))
			break
	return out


## 그 줄에 같이 보일 성문 등 (GateLampArt.look, 없으면 "")
static func lamp_of(line: String) -> String:
	return {LAMP_TAKEN: "out", LAMP_HUNG: "red"}.get(line, "")


## 그 줄의 뒤에 깔 도트 배경 (StoryArt.BACKS) · 왼쪽 사람 · 오른쪽 사람 ("인물/표정", 없으면 ""). 못 찾으면 앞 장의 배경을 그대로
const PLACES: Array[Array] = [["미라벨이 남작 앞에", "hall", "baron", "mirabel/troubled"], ["나도 흔들었소", "hall", "baron", "mirabel/troubled"], ["인사를 잘하는", "hall", "baron", "mirabel/troubled"],
	["아침 식탁을 차린다", "hall", "sebas", "mirabel/troubled"], ["벽에 길을 그린다", "cellar", "baron", "mirabel/troubled"],
	["마을 창문", "gate_home", "tobin", "mirabel/flustered"], ["한나의 집에", "gate_home", "hanna", "mirabel/troubled"], ["한나가 문 앞에", "gate_home", "hanna", "mirabel/troubled"],
	["남쪽에서 편지가", "supper", "sebas/worried", "mirabel/troubled"], ["요나스네 굴뚝", "gate_home", "liese", "mirabel/pout"], ["요나스가 모닥불", "gate_home", "jonas", "mirabel/troubled"], ["숲길의 모닥불", "gate_home", "", "mirabel/troubled"],
	["불이 꺼진 성문 등", "gate_stone", "", ""], ["무릎을 꿇고", "hall", "baron", "mirabel/fang"], ["@choice", "hall", "baron", "mirabel/fang"], ["남작의 목덜미", "hall", "", "mirabel/fang"],
	["지하 감옥으로", "hall", "sebas/smile", "mirabel/smug"], ["마을 문에 등을", "gate_home", "", ""], ["세바스가 지도를", "supper", "sebas", "mirabel/smug"], ["봉인된 명령서", "hall", "sebas/worried", "mirabel/troubled"],
	["수도 기록청", "archive", "", ""], ["카시안: ", "archive", "", ""], ["긴 행렬", "march", "", ""], ["나라를 지으", "gate_home", "sebas/smile", "mirabel/smug"], ["어머니의 일기", "cellar", "", "mirabel/troubled"],
	["목검은", "gate_home", "sebas", "mirabel/pout"], ["갈림길을 넘었다", "burning", "", ""], ["영주 집 문을 부쉈다", "burning", "", ""], ["관 뚜껑이 열린다. 세바스", "cellar", "sebas", ""]]


## 그 줄의 [배경, 왼쪽, 오른쪽] (없으면 빈 배열)
static func place_of(line: String) -> Array:
	for row: Array in PLACES:
		if line.contains(row[0]):
			return row.slice(1)
	return []


static func _lines_for(over: String, day: int) -> PackedStringArray:
	var map: NightMapData = load(RunState.FRONTIER_MAP)
	var realm: String = over.get_slice(":", 1) if over.contains(":") else ""
	var fin: Dictionary = map.finale.get(realm, {})
	if over.begins_with("won"):  # 케일 남작령 결전 승리 (C-132 · C-133: 1막 결전은 이것 하나): 7장면
		fin = map.finale.get(NightMapLogic.ACT1_FINALE_REALM, {})
		return PackedStringArray([
			"%s 무릎을 꿇고 %s 바닥에 내려놓는다. \"나는 길만 알려 줬어! 불은 카시안이 질렀다!\"" % [BattleTypes.josa(String(fin.get("lord", "남작")), "이", "가"), BattleTypes.josa(String(fin.get("symbol", "인장 반지")), "을", "를")],
			CHOICE,
			"세바스가 지도를 편다. 케일 남작령 위에 붉은 깃발이 꽂히고, 남작령이 잿불령에 합쳐진다. %d일 밤의 일이다." % day,
			"남작의 서재, 봉인된 명령서 한 장. 「정화령 2차 — 황혼 변경. 은서약 기사단, 해빙기에 출발.」",
			"수도 기록청. 은서약 기사단장 카시안 발레르가 변경 장부 묶음을 넘기다 멈춘다. 「잿불령 · 개간 영주 미라벨 에버른 · 병약한 소녀 · 늙은 집사 동행 · 장부상 문제없음.」",
			"카시안: \"에버른이라… 노크스의 낮을 맡던 집안이지.\" 그가 장부를 덮는다. \"…너무 평범하군.\"",
			"은빛 갑옷의 긴 행렬이 수도를 나선다. 맨 앞에, 카시안이 있다.",
			"세바스: \"숨을 시간은 끝났습니다, 아가씨. 이제… 나라를 지으시죠.\"",
			"1막 끝.",
		])
	if over.begins_with("conquered"):
		return PackedStringArray([
			"%s 갈림길을 넘었다. 방어선은 한 밤을 버티지 못했다." % BattleTypes.josa(String(fin.get("army", "이웃 군대")), "이", "가"),
			"영주 집 지붕에 %s 걸렸다. 영지민들은 새 주인에게 고개를 숙였다." % BattleTypes.josa(String(fin.get("flag", fin.get("symbol", "남의 깃발"))), "이", "가"),
			"세바스: \"마차는 준비해 뒀습니다. …이번에도, 성은 못 챙겼습니다.\"",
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
		"2막은 아직 준비 중입니다. 이 저장은 지워지지 않습니다.",
	]))


## 남작 처리 고르기의 뒷글 (없는 id면 "")
static func choice_text(id: String) -> String:
	for c: Dictionary in BARON_CHOICES:
		if String(c.id) == id:
			return String(c.text)
	return ""
