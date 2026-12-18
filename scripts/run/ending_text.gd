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


## 끝 종류 (RunState.act_over: won:<영지> · exposed · conquered:<영지>)마다 넘겨 볼 글
static func lines_for(over: String, day: int) -> PackedStringArray:
	var map: NightMapData = load(RunState.FRONTIER_MAP)
	var realm: String = over.get_slice(":", 1) if over.contains(":") else ""
	var fin: Dictionary = map.finale.get(realm, {})
	var land: String = String(NightMapData.REALMS.get(realm, {}).get("short", "이웃 영지"))
	if over == "won:east":  # 케일 남작령 결전 승리 (C-132): 7장면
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
	if over.begins_with("won"):
		var others: PackedStringArray = []
		for other: String in NightMapData.REALMS:
			if other != realm:
				others.append(String(NightMapData.REALMS[other].short))
		return PackedStringArray([
			"%s 무릎을 꿇었다. 바닥에 %s 놓인다." % [BattleTypes.josa(String(fin.get("lord", "영주")), "이", "가"), BattleTypes.josa(String(fin.get("symbol", "깃발")), "이", "가")],
			"세바스가 지도를 편다. %s 위에 붉은 깃발 하나가 꽂힌다. %d일 밤의 일이다." % [land, day],
			"지도 가장자리에는 아직 주인이 셋 남아 있다. %s." % " · ".join(others),
			"그리고 그 너머, 은빛 갑옷의 긴 행렬이 국경을 향해 오고 있다. 제국은 잊지 않는다.",
			"세바스: \"영지는 좁아졌습니다, 아가씨. 이제… 나라를 지으시죠.\"",
			"1막 끝.",
		])
	if over.begins_with("conquered"):
		return PackedStringArray([
			"%s 성문을 넘었다. 방어선은 한 밤을 버티지 못했다." % BattleTypes.josa(String(fin.get("army", "이웃 군대")), "이", "가"),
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


## 남작 처리 고르기의 뒷글 (없는 id면 "")
static func choice_text(id: String) -> String:
	for c: Dictionary in BARON_CHOICES:
		if String(c.id) == id:
			return String(c.text)
	return ""
