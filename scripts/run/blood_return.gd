class_name BloodReturn
extends RefCounted
## 「약속은 힘을 돌려주고, 강적의 심장은 힘을 바꾼다」. 새 스킬은 서약 (RescueLog.grant_oath)으로만, 강적은 아는 스킬 하나의 모양을 바꿈.
## 규칙은 LordTraining (offer_heart · hearts), 글은 TEXT (story 담당). 화면은 BloodScene.

## 심장을 마시는 경계 강적의 자리 (동 검문소 대장 · 남 은도끼 수도사단 · 북 광산 골렘). 서쪽 잿빛 송곳니는 본모습을 줌
const HEARTS: Array[String] = ["e_t5", "s_t5", "n_t5"]

## 강적마다의 글 (story). 줄은 [말하는 사람 ("" = 해설), 글].
## before 핀 설명 · open 전투 시작 · drink 심장을 꺼내 마심 · memory 스치는 기억 · back 힘이 바뀐 뒤 · dawn 새벽 고르기 창의 글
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


static func has_heart(at: String) -> bool:
	return HEARTS.has(at)
