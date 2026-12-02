class_name BattleTypes
extends RefCounted
## 전투에서 공통으로 쓰는 열거형과 상수 모음. (TS의 enum 파일 같은 것)
## 규칙 수치(치명타 확률 등)는 여기가 아니라 BattleRules(data/battle/rules.tres)에 있다.

enum Element { NONE, PHYSICAL, FIRE, ICE, SILVER, HOLY, DARK }
enum Reach { MELEE, RANGED, SELF }
enum Row { ANY, FRONT, BACK }
enum Target { ENEMY_ONE, ENEMY_ALL, ALLY_ONE, SELF }
## HP_PCT: 최대 HP의 % 소모 (bloodlines.md 피의 권능). 기존 .tres의 숫자가 바뀌지 않게 새 값은 끝에 붙인다
enum Cost { NONE, MP, BLOOD, HP_PCT }
## 스킬 부가 효과. 값은 SkillData.effect_value / effect_turns / effect_chance
## DAMAGE_CUT: 받는 피해 -N%, KILL_HEAL: 쓰러뜨린 적마다 최대 HP N% 회복 (새 값은 끝에)
enum Effect { NONE, DRAIN, EVADE_ALL, CHARM, KILL_BLOOD, STUN, COVER, BLEED, BURN, WEAKEN, HEAL, DAMAGE_CUT, KILL_HEAL }
## 지속형 상태이상 (battle.md 8장)
enum Status { BLEED, BURN, STUN, CHARM, WEAKEN }
## 적 행동 방식 (enemies.csv의 ai)
enum Ai { ATTACK_RANDOM, ATTACK_LOWEST_HP, ATTACK_FRONT, HEAL_IF_ALLY_BELOW_50 }

## 한 진영의 칸: 0~2 앞줄, 3~4 뒷줄
##   앞줄  0  1  2
##   뒷줄   3  4
const FRONT_SLOTS: int = 3
const SLOT_COUNT: int = 5
## 자리 바꾸기로 갈 수 있는 인접 칸
const ADJACENT_SLOTS: Dictionary = {
	0: [1, 3],
	1: [0, 2, 3, 4],
	2: [1, 4],
	3: [0, 1, 4],
	4: [1, 2, 3],
}

const ELEMENT_NAMES: Dictionary = {
	Element.NONE: "없음",
	Element.PHYSICAL: "물리",
	Element.FIRE: "화염",
	Element.ICE: "냉기",
	Element.SILVER: "은",
	Element.HOLY: "신성",
	Element.DARK: "어둠",
}

const ROW_NAMES: Dictionary = {
	Row.ANY: "아무 줄",
	Row.FRONT: "앞줄",
	Row.BACK: "뒷줄",
}

const STATUS_NAMES: Dictionary = {
	Status.BLEED: "출혈",
	Status.BURN: "화상",
	Status.STUN: "기절",
	Status.CHARM: "매혹",
	Status.WEAKEN: "약화",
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
	var final_consonant: int = (code - 0xAC00) % 28 if is_hangul else 0
	# "으로/로"는 ㄹ 받침(8)일 때도 "로": 출혈로, 화상으로
	if with_batchim == "으로" and final_consonant == 8:
		return word + without_batchim
	return word + (with_batchim if final_consonant != 0 else without_batchim)
