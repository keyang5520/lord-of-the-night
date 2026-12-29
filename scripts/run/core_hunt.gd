class_name CoreHunt
extends RefCounted
## 동료 전용 아이템의 핵심 재료 찾기: 서약한 동료가 낮에 자리를 알려 줌 → 밤 지도의 숨은 자리 (NightMapLogic.HIDDEN의 core)가 드러남 → 지키는 무리를 이기면 재료.
## 저장은 숨은 자리 깃발 (heard: · cleared:)과 GearRack.exclusives뿐.

static var ROWS: Dictionary = GameText.dict("core_hunt", "ROWS")


## 지금 할 말이 있는 동료 ("" = 없음): 합류했고, 재료가 없고, 아직 안 들음. 잿빛 송곳니를 잡기 전에는 서쪽 이야기만이라 말하지 않음
static func teller(run: RunState) -> String:
	if run == null or run.opening.west_phase():
		return ""
	for named: String in ROWS:
		if run.has_named(named) and not run.gear_rack.exclusives.has(named) and not run.field_flags.has(Flags.HEARD + String(ROWS[named].hidden)) \
				and not run.field_flags.has(Flags.CLEARED + String(ROWS[named].hidden)):
			return named
	return ""


## 들음: 오늘 밤부터 지도에 숨은 길과 지키는 무리가 보임. 기록에 남길 말
static func tell(run: RunState, named: String) -> String:
	var id: String = String(ROWS[named].hidden)
	run.field_flags[Flags.HEARD + id] = true
	run.field_flags[Flags.SHOWN + String(NightMapLogic.HIDDEN[id].site)] = true  # 둘레가 안개여도 그 자리는 보임
	return "%s 알려 준 곳: 밤 지도 %s 「%s」 (%s의 재료)" % [BattleTypes.josa(ExclusiveData.of_owner(named).owner_name, "이", "가"),
		String((NightMapData.REALMS[String(NightMapLogic.HIDDEN[id].realm)] as Dictionary).short), String(NightMapLogic.HIDDEN[id].name), ExclusiveData.of_owner(named).display_name]
