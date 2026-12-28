class_name NightMemo
extends RefCounted
## 그 밤에 무엇을 들켰나 (한 곳에만 적음): 밤이 쓰고, 다음 낮의 반응 · 할 일 줄 · 초상이 읽는다.
## 밤 동안에는 밤 지도의 flags에 적는다 (NightMapLogic.flags). 새벽에 런의 field_flags로 합쳐지므로 낮에는 run.field_flags를 넘기면 된다.
## 저장 모양: flags.last_night = {day: 그 밤의 날, <무엇>: 몇 번}. 날이 다르면 옛 밤의 것이라 0으로 읽힘.

const KEY: String = "last_night"
## 싸운 수 · 놓친 목격자 · 나그네의 피를 마심 · 불빛 속에서 낚아챔 · 그렇게 쓰러뜨림
const BATTLES: String = "battles"
const WITNESS: String = "escaped"
const DRANK: String = "drank"
const LIT: String = "lit"
const LIT_KILLS: String = "lit_kills"


static func add(flags: Dictionary, night_day: int, what: String, n: int = 1) -> void:
	if n <= 0:
		return
	var note: Dictionary = (flags.get(KEY, {}) as Dictionary).duplicate()  # 밤 지도의 flags는 런의 얕은 사본이라, 안쪽 사전을 같이 고치지 않게
	if int(note.get("day", 0)) != night_day:
		note = {"day": night_day}
	note[what] = int(note.get(what, 0)) + n
	flags[KEY] = note


static func count(flags: Dictionary, night_day: int, what: String) -> int:
	var note: Dictionary = flags.get(KEY, {})
	return int(note.get(what, 0)) if int(note.get("day", 0)) == night_day else 0


## 전투 하나가 끝날 때
static func add_battle(flags: Dictionary, night_day: int, logic: DarkBattleLogic) -> void:
	add(flags, night_day, BATTLES)
	add(flags, night_day, WITNESS, logic.witness_escaped)
	add(flags, night_day, LIT, logic.lit_snatches)
	add(flags, night_day, LIT_KILLS, logic.lit_kills)


## 다음 날 사람들이 말할 일 하나: 목격자를 놓침이 마신 것보다 급함. "witness" · "drank" · ""
static func worst(flags: Dictionary, night_day: int) -> String:
	if count(flags, night_day, WITNESS) > 0:
		return "witness"
	return "drank" if count(flags, night_day, DRANK) > 0 else ""
