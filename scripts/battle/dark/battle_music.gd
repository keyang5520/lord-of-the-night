class_name BattleMusic
extends RefCounted
## 전투 화면에서 지금 흐를 곡 (Music.follow가 부름)

## 전투 종류 → 곡. 없으면 보통 전투
const TRACK: Dictionary = {"strong": "strong", "crusade": "strong", "counter": "strong", "finale": "finale"}


## 곡 id → 0 ~ 1. {} = 고요
static func mix(logic: DarkBattleLogic, over: bool) -> Dictionary:
	if logic.kind == "opening":  # 붉은달 성의 밤: 성문이 열리면 결전의 곡, 검은 화면은 고요
		if over:
			return {}
		return {"finale" if logic.beats.lamp_carried else "battle": 1.0}
	if over:
		return {"night": 1.0} if not logic.defense_mode else {}  # 방어전이 끝나면 북도 곡도 뚝
	if logic.true_form_left > 0.0 and logic.kind != "finale":
		return {"strong": 1.0}
	return {String(TRACK.get(logic.kind, "battle")): 1.0}
