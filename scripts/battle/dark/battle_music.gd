class_name BattleMusic
extends RefCounted
## 전투 화면에서 지금 흐를 곡 (Music.follow가 부름)

## 전투 종류 → 곡. 없으면 보통 전투
const TRACK: Dictionary = {"strong": "strong", "crusade": "strong", "counter": "strong", "finale": "finale"}


## 곡 id → 0 ~ 1. {} = 고요
## heat = 보스전의 거센 층 크기 (BossShow.heat, −1 = 보스 없음). 층은 바탕 곡과 길이가 같아 박자가 맞음 (Music.WITH)
static func mix(logic: DarkBattleLogic, over: bool, heat: float = -1.0) -> Dictionary:
	if logic.kind == "opening":  # 붉은달 성의 밤: 성문이 열리면 결전의 곡, 검은 화면은 고요
		if over:
			return {}
		return {"finale" if logic.beats.lamp_carried else "battle": 1.0}
	if over:
		return {"night": 1.0} if not logic.defense_mode else {}  # 방어전이 끝나면 북도 곡도 뚝
	if heat >= 0.0 and logic.kind == "finale":
		return {"finale": 1.0, "finale_hot": heat}
	if heat >= 0.0:
		return {"boss": 1.0, "boss_hot": heat}
	if logic.true_form_left > 0.0 and logic.kind != "finale":
		return {"strong": 1.0}
	return {String(TRACK.get(logic.kind, "battle")): 1.0}
