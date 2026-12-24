class_name BattleTypes
extends RefCounted
## 전투에서 공통으로 쓰는 열거형과 상수 모음. (TS의 enum 파일 같은 것)
## 규칙 수치(치명타 확률 등)는 여기가 아니라 BattleRules(data/battle/rules.tres)에 있다.

## 속성 4개 (battle.md 7장, C-045): 물리 · 은 · 화염 · 어둠 (교회의 빛은 은)
enum Element { NONE, PHYSICAL, FIRE, SILVER, DARK }
enum Reach { MELEE, RANGED, SELF }
enum Row { ANY, FRONT, BACK }
enum Target { ENEMY_ONE, ENEMY_ALL, ALLY_ONE, SELF, ALLY_ALL }
## HP_PCT: 최대 HP의 % 소모 (bloodlines.md 피의 권능). 전투용 피 게이지는 없다.
## 시간은 박자 · 재사용 · 대기 셋뿐 (SkillData.weight · cooldown_sec, C-051 실시간)
## CARRIED_BLOOD: 지닌 피 칸 (새 전투 「어둠 속의 손」 영주 스킬, C-203)
enum Cost { NONE, HP_PCT, CARRIED_BLOOD }
## 효과 부품 (effects.md 3장). 값은 SkillEffect.value / seconds / chance
## DRAIN: 준 피해의 N%만큼 HP 회복, DAMAGE_CUT: N초 동안 받는 피해 -N%, KILL_HEAL: 쓰러뜨린 적마다 최대 HP N% 추가 회복
## EVADE: 다음 공격 1번 무효 (최대 10초), REGEN: 3초마다 최대 HP N% 회복
## DELAY: 대상의 다음 행동 +N박자, HASTE: 대상 박자 시계 즉시 0 (같은 동료는 6초에 한 번),
## CARD_CUT: 영주 카드 재사용 -N초 (param all = 모두 0), REST: N초 동안 행동 안 함 (C-051)
## 적 전용 (effects.md 6-1): SUMMON 부르기(param=적 id, value=최대 수),
## FLEE_SELF 전투에서 빠짐, IMMUNE 상태 면역(param=상태 id), MULTI_HIT 같은 대상 N번,
## ELEMENT 공격 속성 바꾸기(param=속성 id), PIERCE 방어력 N% 무시 (effects.md 3-1)
enum Effect { NONE, DRAIN, EVADE, CHARM, STUN, COVER, BLEED, WEAKEN, HEAL, DAMAGE_CUT, KILL_HEAL,
	VULNERABLE, ARMOR_BREAK, DELAY, HASTE, ATK_UP, DEF_UP, TAUNT, REGEN,
	SUMMON, CARD_CUT, FLEE_SELF, IMMUNE, MULTI_HIT, ELEMENT, PIERCE, REST,
	EXECUTE, DETONATE, CAST_DELAY, ARMOR_STORE }  # C-125: 마무리 (보통 적 HP n%↓) · 출혈 터뜨리기 · 예고 바 +n초 · 막은 피해 모으기 (최대 +n%)
## 카드 등급 (skill-cards.md 2장). 적 스킬·영주 시작 스킬은 NONE
enum Grade { NONE, COMMON, UNCOMMON, RARE, UNIQUE }
## active: 눌러서 쓰는 스킬, passive: 조건에 자동 발동, unique_skill: 캐릭터 고유 스킬 (풀 밖)
enum SkillKind { ACTIVE, PASSIVE, UNIQUE_SKILL }
## 패시브 발동 조건 (effects.md 4장). 액티브는 NONE
## TURN_START: 자기 행동마다, TIME_FROM: 전투 N초부터 10초마다 (C-051)
enum Trigger { NONE, ALWAYS, BATTLE_START, TURN_START, ON_ATTACK, ON_BASIC_ATTACK, ON_KILL, ON_COUNTER, ON_HIT,
	ON_ALLY_DOWN, HP_BELOW, TARGET_HAS, IN_ROW, PARTY_HAS, TIME_FROM }
## 패시브 횟수 제한
enum Limit { NONE, PER_TURN, PER_BATTLE }
## 지속형 상태 (battle.md 8장, effects.md 3-3·3-4). 남은 시간은 초 (C-051). 크기가 있는 상태는 BattleUnit.status_values에
enum Status { BLEED, STUN, CHARM, WEAKEN, VULNERABLE, ARMOR_BREAK, ATK_UP, DEF_UP, TAUNT, REGEN }
## 나쁜 상태 (정화로 지우는 것)
const DEBUFFS: Array[Status] = [Status.BLEED, Status.STUN, Status.CHARM, Status.WEAKEN,
	Status.VULNERABLE, Status.ARMOR_BREAK]
## 화면에 아이콘으로 띄우는 상태 8개 (battle.md 8장): 나쁜 상태 4 + 버프·디버프 4.
## 나머지(방어 깨기 · 재생)는 스킬 고유 효과라 설명에만
const ICON_STATUSES: Array[Status] = [Status.BLEED, Status.STUN, Status.WEAKEN, Status.CHARM,
	Status.ATK_UP, Status.DEF_UP, Status.VULNERABLE, Status.TAUNT]
## 적 AI: 누구를 노리는가 (enemies.md 4장). 동료도 성향에 따라 같은 함수를 쓴다 (battle.md 0장)
enum Ai { RANDOM, WEAKEST, FRONT, BACK, LORD_FIRST, COUNTER_HUNTER, FLEE, SUPPORT }
## 동료 성향 (battle.md 4-2, C-045 · C-156): 공격 · 균형(기본) · 보호 · 끊기 (예고 바 · 도망 바를 띄운 적 먼저)
## 저장에 숫자로 들어가므로 새 값은 끝에만 붙임
enum Stance { AGGRESSIVE, BALANCED, PROTECT, INTERRUPT }
## 동료 스킬의 켜지는 조건 (effects.md 4장 동료 AI용, skills.csv ai_condition). 값은 SkillData.ai_value
## ENEMY_CASTING: 예고 바를 띄운 적이 있음 (그 적이 대상), LORD_TARGETED: 예고 바가 영주를 노림 (C-051)
enum AiCondition { ALWAYS, ALLY_HP_BELOW, LORD_HP_BELOW, ENEMY_COUNT_FROM, ENEMY_HP_BELOW, TARGET_HAS,
	ENEMY_CASTING, LORD_TARGETED, ENEMY_FLEEING }  # C-127: 도망 바를 띄운 적 (목격자 · 도적 회계)
## 적 등급 (enemies.md 1장)
enum Tier { NORMAL, ELITE, BOSS }

## 한 진영의 칸: 0~2 앞줄, 3~4 뒷줄
##   앞줄  0  1  2
##   뒷줄   3  4
const FRONT_SLOTS: int = 3
const SLOT_COUNT: int = 5

## CSV에 쓰는 id → 값 (부품 param, 패시브 조건 값)
const STATUS_IDS: Dictionary = {
	"bleed": Status.BLEED, "stun": Status.STUN, "charm": Status.CHARM, "weaken": Status.WEAKEN,
	"vulnerable": Status.VULNERABLE, "armor_break": Status.ARMOR_BREAK,
	"atk_up": Status.ATK_UP, "def_up": Status.DEF_UP, "taunt": Status.TAUNT, "regen": Status.REGEN,
}
const ELEMENT_IDS: Dictionary = {
	"none": Element.NONE, "physical": Element.PHYSICAL, "fire": Element.FIRE,
	"silver": Element.SILVER, "dark": Element.DARK,
}
const AI_CONDITION_IDS: Dictionary = {
	"always": AiCondition.ALWAYS, "ally_hp_below": AiCondition.ALLY_HP_BELOW,
	"lord_hp_below": AiCondition.LORD_HP_BELOW, "enemy_count_from": AiCondition.ENEMY_COUNT_FROM,
	"enemy_hp_below": AiCondition.ENEMY_HP_BELOW, "target_has": AiCondition.TARGET_HAS,
	"enemy_casting": AiCondition.ENEMY_CASTING, "lord_targeted": AiCondition.LORD_TARGETED, "enemy_fleeing": AiCondition.ENEMY_FLEEING,
}
const STANCE_NAMES: Dictionary = {
	Stance.AGGRESSIVE: "공격",
	Stance.BALANCED: "균형",
	Stance.PROTECT: "보호",
	Stance.INTERRUPT: "끊기",
}
## 전체 명령 (C-156): 그 전투 동안 동료 전원의 성향을 덮어씀. 명령 = 성향 값
const COMMAND_NAMES: Dictionary = {
	Stance.AGGRESSIVE: "몰아쳐라",
	Stance.PROTECT: "지켜라",
	Stance.INTERRUPT: "끊어라",
}
## 조건만 맞으면 계속 효과를 내는 패시브 발동 조건 (전투 시작·자기 행동·N초부터처럼 "그때 한 번"인 것은 제외)
const CONTINUOUS_TRIGGERS: Array[Trigger] = [Trigger.ALWAYS, Trigger.PARTY_HAS, Trigger.HP_BELOW, Trigger.IN_ROW,
	Trigger.TARGET_HAS, Trigger.ON_ATTACK]

const ELEMENT_NAMES: Dictionary = {
	Element.NONE: "없음",
	Element.PHYSICAL: "물리",
	Element.FIRE: "화염",
	Element.SILVER: "은",
	Element.DARK: "어둠",
}

const ROW_NAMES: Dictionary = {
	Row.ANY: "아무 줄",
	Row.FRONT: "앞줄",
	Row.BACK: "뒷줄",
}

const STATUS_NAMES: Dictionary = {
	Status.BLEED: "출혈",
	Status.STUN: "기절",
	Status.CHARM: "매혹",
	Status.WEAKEN: "약화",
	Status.VULNERABLE: "취약",
	Status.ARMOR_BREAK: "방어깨기",
	Status.ATK_UP: "공격↑",
	Status.DEF_UP: "방어↑",
	Status.TAUNT: "도발",
	Status.REGEN: "재생",
}


static func is_front_slot(slot: int) -> bool:
	return slot >= 0 and slot < FRONT_SLOTS


static func element_name(element: int) -> String:
	return ELEMENT_NAMES.get(element, "?")


## 숫자를 읽은 소리의 받침 (0 = 영 · 십, 1 = 일 …). 값은 한글 받침 번호 (0 = 없음 · 8 = ㄹ)
const DIGIT_FINALS: Dictionary = {"0": 17, "1": 8, "2": 0, "3": 16, "4": 0, "5": 0, "6": 1, "7": 8, "8": 8, "9": 0}


## 받침에 맞춰 조사를 붙인다. josa("영주", "이", "가") → "영주가". 닫는 괄호 (」 · 』)는 건너뛰고, 숫자는 읽는 소리로 봄
static func josa(word: String, with_batchim: String, without_batchim: String) -> String:
	if word.is_empty():
		return word
	var last: String = word.rstrip("」』").right(1)
	var code: int = last.unicode_at(0) if last != "" else 0
	var is_hangul: bool = code >= 0xAC00 and code <= 0xD7A3
	var final_consonant: int = (code - 0xAC00) % 28 if is_hangul else int(DIGIT_FINALS.get(last, 0))
	# "으로/로"는 ㄹ 받침(8)일 때도 "로": 출혈로, 화상으로
	if with_batchim == "으로" and final_consonant == 8:
		return word + without_batchim
	return word + (with_batchim if final_consonant != 0 else without_batchim)


## 데이터 글 틀의 "%s"에 이름을 넣고 바로 뒤 조사도 맞춤. fill_name("%s와 다퉜다", "토빈") → "토빈과 다퉜다"
static func fill_name(text: String, word: String) -> String:
	for pair: Array in [["이랑", "랑"], ["과", "와"], ["은", "는"], ["이", "가"], ["을", "를"]]:
		text = text.replace("%s" + pair[1] + " ", josa(word, pair[0], pair[1]) + " ")
	return text.replace("%s", word)
