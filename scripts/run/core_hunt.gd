class_name CoreHunt
extends RefCounted
## 동료 전용 아이템의 핵심 재료 찾기: 강적을 지난 1띠 끝 ~ 2띠 초입에서, 숨은 자리 바로 옆 칸에 서면 「!!」와 함께 옆길이 드러남 (NightMapLogic.find_core)
## → 지키는 무리를 이기면 재료. 그 동료가 합류한 뒤에만. 저장은 숨은 자리 깃발 (heard: · cleared:)과 GearRack.exclusives뿐.

static var ROWS: Dictionary = GameText.dict("core_hunt", "ROWS")
## 그 동료가 파티에 없을 때
const ALONE_LINE: String = "풀숲이 갈라져 있다. %s 찾던 것이 이 옆에 있을지도 모른다."


## 아직 재료를 못 찾은 합류한 동료들. 잿빛 송곳니를 잡기 전에는 없음
static func wanted(run: RunState) -> Array[String]:
	var list: Array[String] = []
	if run == null or run.opening.west_phase():
		return list
	for named: String in ROWS:
		if run.has_named(named) and not run.gear_rack.exclusives.has(named) and not run.field_flags.has(Flags.CLEARED + String(ROWS[named].hidden)):
			list.append(named)
	return list


## 옆길이 드러날 때 뜨는 한 줄. here = 그 동료가 파티에 있음
static func line(named: String, here: bool) -> String:
	var who: String = ExclusiveData.of_owner(named).owner_name
	return "%s: 「%s」" % [who, String(ROWS[named].line)] if here else ALONE_LINE % BattleTypes.josa(who, "이", "가")
