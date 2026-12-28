class_name BloodReturn
extends RefCounted
## 「동료는 약속으로, 강적은 피로 힘을 돌려준다」 (J-5). 그날 밤 성에서 흩어진 힘의 넷 중 둘은 서약 (RescueLog.grant_oath)으로, 둘은 강적의 피로 돌아옴.
## 규칙은 grant · lost, 글은 TEXT (story 담당). 화면은 BloodScene.

## 잃은 순서 (시작 전투의 칸 순서와 같음): [스킬, 돌려주는 이 — 동료 id 또는 강적의 자리]
const LOST: Array[Array] = [["dh_stroke", "h_bram"], ["dh_snuff", "h_sera"], ["dh_whisper", "s_t5"], ["dh_dread", "e_t5"]]
const GIVER_NAMES: Dictionary = {"h_bram": "하겐의 약속", "h_sera": "세라의 약속", "s_t5": "은도끼 수도사단의 피", "e_t5": "검문소 대장의 피"}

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
	return String(RunState.BOSS_SKILLS.get(at, ""))


## 강적을 쓰러뜨린 자리에서 바로 배움. 칸이 비면 끼우고, 찼으면 밤 지도의 바꾸기 창 (oath_swap). 이미 알면 "" (두 번 안 줌)
static func grant(run: RunState, at: String) -> String:
	var skill_id: String = skill_of(at)
	if skill_id == "" or not run.training.learn("lord", skill_id):
		return ""
	run.training.auto_equip("lord", skill_id)
	if not run.training.lord_equipped().has(skill_id):
		run.rescue_log.oath_swap = skill_id
	return skill_id


## 이 규칙이 생기기 전에 그 강적을 잡은 저장: 못 받은 힘을 채워 줌
static func fill(run: RunState) -> void:
	for at: String in RunState.BOSS_SKILLS:
		if run.field_flags.has("slain:" + at):
			grant(run, at)


## 「그날 밤 잃은 것」 네 칸: [{id 스킬, name, from 돌려주는 이, lit 되찾았나}]
static func lost(run: RunState) -> Array[Dictionary]:
	var known: Array = run.training.lord_known().map(func(s: SkillData) -> String: return s.id)
	var out: Array[Dictionary] = []
	for one: Array in LOST:
		out.append({"id": one[0], "name": RunState.load_card(String(one[0])).display_name, "from": String(GIVER_NAMES[one[1]]), "lit": known.has(one[0])})
	return out
