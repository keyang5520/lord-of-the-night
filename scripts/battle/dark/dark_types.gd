class_name DarkTypes
extends RefCounted
## 새 전투 「어둠 속의 손」 (C-203)의 열거형 · id 표. 규칙 값은 DarkRules (data/battle/dark_rules.tres).

## 적의 빛 역할 (2-5 · 5-1). 단계 1은 넷 + 추적자, 나머지 (방패 · 석상 · 망령 …)는 뒤 단계에서 끝에 붙임
## COWARD 도망꾼 (싸움이 시작되면 달아남) · POWDER 화약 (섬광 → 연기, 영주 눈부심) — 단계 2
## PRIEST 사제 (서서 기도 = 성광) · TURRET 포탑 (안 움직임 = 탐조등) — 단계 4. 그 밖의 남 · 북 적은 싸움꾼으로 움직이고 DarkUnit.tag로 가림
enum Role { FIGHTER, TORCH, KEEPER, BOSS, TRACKER, COWARD, POWDER, PRIEST, TURRET }
## 빛의 종류 (2-2). 단계 1은 모닥불 · 든 횃불 · 꽂힌 횃불 + 새벽빛
## FIRE 화염병 불길 (4초) · POWDER 화약 섬광 (2초) · MOON 달빛 (무대 전체, 구름 그림자 아래만 어둠) — 단계 2
## HOLY 성광 (사제 기도 · 심판관 성광탄) · SEARCH 탐조등 · FORGE 용광로 (못 끄는 고정 빛) — 단계 4
## GATE 성문 등 (결전 3판, 못 끄고 본모습도 드러남, C-260)
enum Light { CAMPFIRE, TORCH, FLARE, DAWN, FIRE, POWDER, MOON, HOLY, SEARCH, FORGE, GATE }
## 영주 AI 정책 (2-11 · 14장 리포트): 손 안 씀 · 조심스러운 손 · 낚아채기만 · 욕심 (불빛 안도 낚아챔)
enum Policy { NONE, CAREFUL, SNATCH_ONLY, GREEDY }

## enemies.csv light_role · stages.csv 역할 → 값 ("" = 싸움꾼)
const ROLE_IDS: Dictionary = {
	"": Role.FIGHTER, "fighter": Role.FIGHTER, "torch": Role.TORCH, "keeper": Role.KEEPER,
	"boss": Role.BOSS, "tracker": Role.TRACKER, "coward": Role.COWARD, "powder": Role.POWDER,
	"priest": Role.PRIEST, "turret": Role.TURRET, "silver": Role.FIGHTER, "shield": Role.FIGHTER, "golem": Role.FIGHTER,
	"bat": Role.FIGHTER, "wraith": Role.FIGHTER, "judge": Role.FIGHTER,
}
const ROLE_NAMES: Dictionary = {
	Role.FIGHTER: "싸움꾼", Role.TORCH: "빛잡이", Role.KEEPER: "불지기", Role.BOSS: "대장", Role.TRACKER: "추적자",
	Role.COWARD: "도망꾼", Role.POWDER: "화약", Role.PRIEST: "사제", Role.TURRET: "포탑",
}
## 동료 재주 (4-2): id → 이름. 누가 무엇을 쓰는지는 DarkRules.role_by_named · role_by_job
## ★3 갈래 이름 (C-203 4-2, 임시): 재주 → [가 (어둠 쪽), 나 (불빛 쪽)]
const BRANCH_NAMES: Dictionary = {"trap": ["길들인 이빨", "터지는 덫"], "pull": ["등을 맡긴다", "칼값"], "torch_shot": ["젖은 화살", "정확한 셈"],
	"grab": ["남의 목", "빚 독촉"], "aid": ["잠드는 향", "살아 계시죠"], "howl": ["무리의 목소리", "달을 등지고"], "drum": ["느린 박자", "진군 박자"], "shade": ["깊은 그늘", "세워 둔 문"]}


static func branch_name(talent: String, branch: String) -> String:
	if not BRANCH_NAMES.has(talent) or not branch in ["a", "b"]:
		return ""
	return String(BRANCH_NAMES[talent][0 if branch == "a" else 1])


## 이름을 불렀는데 쓸 대상이 없을 때 (C-223)
const CALL_MISS: Dictionary = {
	"trap": "덫 놓을 어둠이 없어요", "pull": "불빛 안에 적이 없어요", "torch_shot": "끌 횃불이 없어요",
	"grab": "달아나는 적이 없어요", "aid": "다친 사람도, 켜진 불도 없어요",
	"howl": "울음을 들을 짐승이 가까이 없어요", "drum": "북을 칠 상대가 없어요", "shade": "막아설 상대가 없어요",
}
## 지금이 부를 만한 순간인 까닭 (카드가 반짝일 때 설명 상자에, C-223)
const CALL_HINT: Dictionary = {
	"trap": "다친 동료에게 적이 다가와요", "pull": "적이 모두 불빛 안이에요", "torch_shot": "횃불이 적을 지키고 있어요",
	"grab": "적이 달아나고 있어요", "aid": "동료가 위험해요",
	"howl": "울음에 굳을 적이 모여 있어요", "drum": "모두 힘껏 칠 때예요", "shade": "어둠이 하나도 없어요",
}
## 부를 만한 동료가 여럿이면 앞의 것 하나만 반짝임
const CALL_HINT_ORDER: Array[String] = ["aid", "grab", "trap", "torch_shot", "pull", "shade", "howl", "drum"]
const TALENT_NAMES: Dictionary = {"trap": "덫 놓기", "pull": "끌어내기", "torch_shot": "횃불 쏘기", "grab": "붙잡기", "aid": "응급 처치 · 향 피우기", "howl": "울음", "drum": "북소리", "shade": "방패 그늘"}
## 전투 시작 (2-8): 먼저 공격 · 선제 · 기습당함
enum Start { FIRST, AMBUSH, ENEMY_FIRST }
## stages.csv lights의 종류 → 값 (무대에 놓는 고정 빛)
const LIGHT_IDS: Dictionary = {"campfire": Light.CAMPFIRE, "moon": Light.MOON, "forge": Light.FORGE}
