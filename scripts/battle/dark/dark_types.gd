class_name DarkTypes
extends RefCounted
## 새 전투 「어둠 속의 손」 (C-186)의 열거형 · id 표. 규칙 값은 DarkRules (data/battle/dark_rules.tres).

## 적의 빛 역할 (2-5 · 5-1). 단계 1은 넷 + 추적자, 나머지 (방패 · 석상 · 망령 …)는 뒤 단계에서 끝에 붙임
enum Role { FIGHTER, TORCH, KEEPER, BOSS, TRACKER }
## 빛의 종류 (2-2). 단계 1은 모닥불 · 든 횃불 · 꽂힌 횃불 + 새벽빛
enum Light { CAMPFIRE, TORCH, FLARE, DAWN }
## 영주 AI 정책 (2-11 · 14장 리포트): 손 안 씀 · 조심스러운 손 · 낚아채기만 · 욕심 (불빛 안도 낚아챔)
enum Policy { NONE, CAREFUL, SNATCH_ONLY, GREEDY }

## enemies.csv light_role · stages.csv 역할 → 값 ("" = 싸움꾼)
const ROLE_IDS: Dictionary = {
	"": Role.FIGHTER, "fighter": Role.FIGHTER, "torch": Role.TORCH, "keeper": Role.KEEPER,
	"boss": Role.BOSS, "tracker": Role.TRACKER,
}
const ROLE_NAMES: Dictionary = {
	Role.FIGHTER: "싸움꾼", Role.TORCH: "빛잡이", Role.KEEPER: "불지기", Role.BOSS: "대장", Role.TRACKER: "추적자",
}
## stages.csv lights의 종류 → 값 (무대에 놓는 고정 빛)
const LIGHT_IDS: Dictionary = {"campfire": Light.CAMPFIRE}
