class_name BattleTypes
extends RefCounted
## 전투에서 공통으로 쓰는 열거형과 상수 모음. (TS의 enum 파일 같은 것)

enum Element { NONE, FIRE, ICE, SILVER, DARK, HOLY }
enum Reach { MELEE, RANGED }
enum Row { ANY, FRONT, BACK }
enum Target { ENEMY_ONE, ENEMY_ALL, ALLY_ONE, SELF }
enum Cost { NONE, MP, BLOOD }
enum Effect { NONE, BAT_FORM, CHARM, PROTECT }

## 한 진영의 칸: 0~2 앞줄, 3~4 뒷줄
const FRONT_SLOTS: int = 3
const SLOT_COUNT: int = 5

const ELEMENT_NAMES: Dictionary = {
	Element.NONE: "무속성",
	Element.FIRE: "화염",
	Element.ICE: "냉기",
	Element.SILVER: "은",
	Element.DARK: "어둠",
	Element.HOLY: "신성",
}

const ROW_NAMES: Dictionary = {
	Row.ANY: "아무 줄",
	Row.FRONT: "앞줄",
	Row.BACK: "뒷줄",
}


static func is_front_slot(slot: int) -> bool:
	return slot >= 0 and slot < FRONT_SLOTS


static func element_name(element: int) -> String:
	return ELEMENT_NAMES.get(element, "?")


## 받침에 맞춰 조사를 붙인다. josa("영주", "이", "가") → "영주가"
static func josa(word: String, with_batchim: String, without_batchim: String) -> String:
	if word.is_empty():
		return word
	var code: int = word.unicode_at(word.length() - 1)
	var is_hangul: bool = code >= 0xAC00 and code <= 0xD7A3
	var has_batchim: bool = is_hangul and (code - 0xAC00) % 28 != 0
	return word + (with_batchim if has_batchim else without_batchim)
