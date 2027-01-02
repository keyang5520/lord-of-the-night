class_name QuestData
extends Resource
## 의뢰 게시판 (영주 집, C-336)의 의뢰 하나 (C-114, docs/data/quests.csv → data/quests/<id>.tres)

@export var id: String = ""
@export var title: String = ""
## fetch 가져오기 · kill 처치 · rescue 구출 · build 영지 일 · recruit 영입 쪽지 (C-123, 따로 1자리)
@export var kind: String = "fetch"
## resident 영지민 · wanderer 떠돌이 · companion:<id> 관리인 · owner:<건물> 그 건물이 있을 때 영지민
@export var requester: String = "resident"
## fetch {자원 · 아이템 id: 수} · kill {적 id: 수} (적 id 여러 개는 "a|b") · rescue {"lost": 수} · build {건물 id: 레벨}
@export var need: Dictionary = {}
## 지킬 조건: "" · no_human (인간을 죽이지 말 것) · no_church (교회 쪽과 싸우지 말 것)
@export var keep: String = ""
## 고유 보상 (C-141: 금화 · 판자 · 경험치는 난이도 기본 보상이) {자원 · 아이템: 수, mood: 의뢰한 사람 기분, happy: 영지민 모두 기분, loyalty: 동료 충성, discount:<건물>: %, card:<칙령>: 1, people: 그 가족 영지민}
@export var reward: Dictionary = {}
## 👁 의뢰: 실패 · 포기하면 의심 +3 (조건을 어기면 +5)
@export var suspicion: bool = false
@export var weight: int = 10
@export var day_from: int = 4
## 희귀 의뢰 (8일부터, C-141: 게시판 2레벨 없음)
@export var rare: bool = false
## 쪽지 글 (의뢰한 사람 말)
@export var text: String = ""
## 어디서 하는지 한 줄 (쪽지의 「어디서」)
@export var where: String = ""
## 난이도 💀1~4 (C-141 6장): 기본 보상 (QuestRewards)
@export var grade: int = 1

## ── 영입 쪽지 (C-123, kind recruit) ──
## 누구: "hunter:★:직업" · "sup:★:맞는 건물" · "named:<구출 id>" (data/rescues의 이름 있는 ★4 · ★5)
@export var recruit: String = ""
## 처음 나오는 단계 0~3 (RunState.recruit_stage)
@export var stage: int = 0
## 쉬운 길 / 어려운 길: 할 일 하나 ("fetch:gold:60" · "kill:wolf|sigil_wolf:3" · "build:mill:1" · "need:level:smithy:2;gold:300" · "fight:적|적@영지" · "fight:guard" = ★4 자리의 지키는 적) · 그 길로 끝내면 얻는 특성 ("a|b")
@export var easy: String = ""
@export var easy_traits: String = ""
@export var hard: String = ""
@export var hard_traits: String = ""
## C-122 [사연대로 정하기] 방향 (1 · 2)
@export var path: int = 1
## 합류할 때 한마디
@export var quote: String = ""
