class_name WitchRules
extends Resource
## 마녀의 집 수치 (C-016, C-018부터 영지 보라 늪): 친분 단계 · 상점 물건과 값 · 의뢰 · 「마녀의 부탁」. data/field/witch.tres
## 값은 C-016 제안값. 대사(talk_lines 등)는 writer 몫이라 지금은 (임시).

@export_group("친분")
## 단계가 시작하는 친분: 낯선 손님 0 · 단골 30 · 밤의 벗 70
@export var tier_at: Array[int] = [0, 30, 70]
@export var tier_names: Array[String] = ["낯선 손님", "단골", "밤의 벗"]
@export var friendship_max: int = 100
## 의뢰를 끝내면 +, 기한을 넘기면 −
@export var quest_friendship: int = 10
@export var fail_friendship: int = -5
## 단골부터 의뢰 보상 ×이만큼 ("보상 +1단계")
@export var regular_reward_mult: float = 1.5

@export_group("상점")
## 물건: {item, gold, blood, slot}. slot = fixed(늘) · random(매일 random_slots개) · regular(단골부터) · rare(단골부터, 매일 하나) · friend(밤의 벗)
## ready = false면 칸만 보이고 못 삼 (저주 장신구: 상인 저주 장신구 표가 생기면)
@export var stock: Array[Dictionary] = [
	{"item": "witch_heal", "gold": 20, "blood": 10, "slot": "fixed"},
	{"item": "witch_mana", "gold": 20, "blood": 10, "slot": "fixed"},
	{"item": "smoke_bomb", "gold": 30, "blood": 15, "slot": "random"},
	{"item": "silver_antidote", "gold": 35, "blood": 18, "slot": "random"},
	{"item": "wolf_bait", "gold": 15, "blood": 8, "slot": "random"},
	{"item": "fog_incense", "gold": 25, "blood": 12, "slot": "random"},
	{"item": "bloodlust_draught", "gold": 50, "blood": 25, "slot": "regular"},
	{"item": "frost_crystal", "gold": 40, "blood": 20, "slot": "rare"},
	{"item": "silver_shard", "gold": 40, "blood": 20, "slot": "rare"},
	{"item": "cursed_trinket", "gold": 80, "blood": 40, "slot": "friend", "ready": false, "name": "저주 장신구"},
]
@export var random_slots: int = 2
## 한 칸에서 하루(06:00 ~ 다음 06:00)에 살 수 있는 수
@export var stock_per_slot: int = 2
## 마녀가 사 주는 재료와 값 (정가 × sell_ratio, 적어도 1)
@export var sell_items: Array[String] = ["herb", "bone", "wolf_fang", "black_rose"]
@export var sell_ratio: float = 0.7

@export_group("의뢰")
## 일반 의뢰: {id, kind, item | enemy, need, days, rewards: [[보상 하나 = {key: 수}], ...] (여럿이면 받을 때 고름), text}
## kind: gather(모아 오기, 가진 것을 넘김) · hunt(그 무리가 낀 전투에서 이기기) · elite(그 적 처치) · prisoner(감옥의 포로 넘기기)
## days: 받은 날 + days 날까지 넘김 (1 = 받은 뒤 첫 사냥 밤에 잡고 그 새벽에 넘김). ready = false면 아직 안 나옴
@export var quests: Array[Dictionary] = [
	{"id": "gather_herb", "kind": "gather", "item": "herb", "need": 5, "days": 3, "rewards": [{"witch_heal": 2}, {"gold": 40}], "text": "약초 5"},
	{"id": "gather_fang", "kind": "gather", "item": "wolf_fang", "need": 3, "days": 3, "rewards": [{"witch_heal": 2}, {"gold": 40}], "text": "늑대 송곳니 3"},
	{"id": "gather_bone", "kind": "gather", "item": "bone", "need": 4, "days": 3, "rewards": [{"witch_heal": 2}, {"gold": 40}], "text": "무덤 뼈 4"},
	{"id": "hunt_wolves", "kind": "hunt", "enemy": "wolf", "need": 3, "days": 1, "rewards": [{"blood": 20}], "text": "늑대 무리 3번 사냥 (다음 사냥 밤)"},
	{"id": "elite_sigil", "kind": "elite", "enemy": "sigil_wolf", "need": 1, "days": 3, "rewards": [{"frost_crystal": 1}, {"silver_shard": 1}], "text": "인장 늑대 처치"},
	{"id": "prisoner_priest", "kind": "prisoner", "enemy": "priest", "need": 1, "days": 5, "rewards": [{"cursed_trinket": 1}], "text": "사제 포로 1명", "ready": false},
]

@export_group("마녀의 부탁 (친분 70↑, 1막에 1번)")
## 1 잃어버린 책장 (검은 숲의 witch_page 지점, 영지 2단계부터) · 2 묘지의 이름 (검은 숲의 보스 witch_step 2) · 3 보름의 가마솥 (보름날 피, C-018)
@export var chain_titles: Array[String] = ["잃어버린 책장", "묘지의 이름", "보름의 가마솥"]
@export var chain_pages: int = 3
@export var chain_page_stage: int = 2
@export var chain_blood: int = 50
## 마지막 보상 카드 (card-list.md에서 효과를 정하면). 지금은 이름만
@export var chain_card_name: String = "마녀의 계약"

@export_group("필드")
## 늑대 미끼: 다음 풀숲 조우를 이 무리로
@export var bait_group: String = "wolf|wolf"

@export_group("대사 (임시 — writer가 바꿈)")
@export var greeting: String = "(임시) 늙은 마녀: 어서 오렴, 밤의 손님. 송곳니 달린 손님은 언제나 환영이란다. 돈을 안 깎거든."
@export var talk_lines: Array[String] = [
	"(임시) 늙은 마녀: 교회 놈들은 날 백 년째 태우려 하지. 장작값이 아까울 텐데.",
	"(임시) 늙은 마녀: 피는 금화보다 정직해. 거짓말을 하면 맛이 변하거든.",
	"(임시) 늙은 마녀: 숲의 늑대들? 내 손님은 아니야. 재료지.",
	"(임시) 늙은 마녀: 네 집사, 세바스라고 했나. 그 녀석 할아버지가 내 가마솥을 훔쳐 갔었지.",
]
