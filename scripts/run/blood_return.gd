class_name BloodReturn
extends RefCounted
## 「동료는 약속으로, 강적은 피로 힘을 돌려준다」 (J-5). 그날 밤 성에서 흩어진 힘의 넷 중 둘은 서약 (RescueLog.grant_oath)으로, 둘은 강적의 피로 돌아옴.
## 규칙은 LostPowers, 글은 TEXT (story 담당). 화면은 BloodScene.

## 경계 강적의 자리 → 그 싸움에서 보고 빼앗는 스킬 (C-320): 검문소 대장 = 돌아보지 마 · 은도끼 수도사단 = 속삭임
const BOSS_SKILLS: Dictionary = {"e_t5": "dh_dread", "s_t5": "dh_whisper"}

## 강적마다의 글 (story). 줄은 [말하는 사람 ("" = 해설), 글].
## before 핀 설명 · open 전투 시작 · drink 피를 마심 · memory 스치는 기억 · back 힘이 돌아온 뒤 · dawn 새벽 고르기 창의 글
static var TEXT: Dictionary = GameText.dict("blood_return", "TEXT")


## 문장 하나 (before · dawn)
static func text(at: String, key: String) -> String:
	return String((TEXT.get(at, {}) as Dictionary).get(key, ""))


## [사람, 글] 하나 (open · back). 없으면 ["", ""]
static func line(at: String, key: String) -> Array:
	return (TEXT.get(at, {}) as Dictionary).get(key, ["", ""])


## [사람, 글]의 배열 (drink · memory)
static func lines(at: String, key: String) -> Array:
	return (TEXT.get(at, {}) as Dictionary).get(key, [])


## 이 강적의 피가 돌려주는 힘 ("" = 정해진 것 없음)
static func skill_of(at: String) -> String:
	return String(BOSS_SKILLS.get(at, ""))
