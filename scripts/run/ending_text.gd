class_name EndingText
extends RefCounted
## 1막 끝 화면의 글 (C-119, story/act1.md 4장). 화면 (ending_scene.gd)과 떼어 화면 없이도 테스트


## 끝 종류 (RunState.act_over: won:<영지> · exposed · conquered:<영지>)마다 넘겨 볼 글
static func lines_for(over: String, day: int) -> PackedStringArray:
	var map: NightMapData = load(RunState.FRONTIER_MAP)
	var realm: String = over.get_slice(":", 1) if over.contains(":") else ""
	var fin: Dictionary = map.finale.get(realm, {})
	var land: String = String(NightMapData.REALMS.get(realm, {}).get("short", "이웃 영지"))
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
			"영주 집 지붕에 %s 걸렸다. 영지민들은 새 주인에게 고개를 숙였다." % BattleTypes.josa(String(fin.get("symbol", "남의 깃발")), "이", "가"),
			"세바스: \"마차는 준비해 뒀습니다. …이번에도, 성은 못 챙겼습니다.\"",
			"영지는 지도에서 지워졌다. (%d일)" % day,
		])
	return PackedStringArray([
		"심판관들이 영주 집 문을 부쉈다. 관 뚜껑이 열리고, 횃불이 안을 비췄다.",
		"다정한 영주님의 정체를 온 마을이 보았다. 누군가는 울었고, 누군가는 돌을 들었다.",
		"세바스: \"들키셨습니다, 아가씨. 다음엔… 조금만 덜 드시지요.\"",
		"「들킨 영주」 — 영지는 교단의 것이 되었다. (%d일)" % day,
	])
