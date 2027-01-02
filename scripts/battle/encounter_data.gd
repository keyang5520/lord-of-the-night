class_name EncounterData
extends Resource
## 전투 한 판의 구성: 아군·적 배치, 가져간 아이템.
## *_slots는 같은 순서의 유닛이 설 칸 (0~2 앞줄, 3~4 뒷줄).

## 누가 먼저 움직이나: 아군 먼저 · 적이 덮침 · 그림자 속에서 덮침 (선제)
enum Initiative { PLAYER_FIRST, ENEMY_FIRST, AMBUSH }

@export var title: String = ""
## 이 전투에서 새로 배우는 것 (battle.md 12장)
@export var lesson: String = ""
## 적 레벨: 파티 레벨에 맞춰 적이 세진다 (enemies.md 2장). 레벨당 성장은 BattleRules
@export var enemy_level: int = 1
## 영지 건물의 밤 보너스 id (day-play.md 3장): drain_plus_10, cards_ready, weaken_one …
@export var bonuses: PackedStringArray = []
## 칙령 효과 (C-055): 칙령 id → 수치 (「+」 · 거울 복사 반영). 태그 단계는 "tag_blood" → 0 · 2 · 4 · 6
@export var edicts: Dictionary = {}
## true면 선제 (기습 성공): 아군 박자 시계 0, 적은 처음 4초 행동 없음 (C-051 10장)
@export var ambush: bool = false
## 핵심부 결전 (C-119): 져도 게임 오버가 아님 (성으로 끌려옴 → 반격 예고) · 원군으로 오는 유닛 (적 데이터 id, 아군 예비 칸)
@export var finale: bool = false
## 목격자 수 (C-127): 사람 적 중 👁 (0~2, 밤 지도가 영지마다 정함)
@export var witnesses: int = 0
## 강한 몹 (C-119 · C-120): 져도 게임 오버가 아님 — 물러나고 핀은 그대로
@export var retreat: bool = false
@export var reserve_ids: PackedStringArray = []
## true면 기습당함: 적 박자 시계 0, 아군은 박자만큼 기다림 (C-051 2장)
@export var enemy_first: bool = false
## 밤 지도 방향 규칙 (C-097): 이긴 전투의 금화 · 피 배율 (동 큰길 금화 ×1.5 · 남 지하 층마다 피 ×1.5)
@export var gold_mult: float = 1.0
## 이기면 모두에게 더 주는 경험 (밤 지도의 옆길)
@export var exp_bonus: int = 0
## enemies의 뒤에서 몇이 덤으로 나온 잔챙이인가 (전리품은 피만)
@export var extras: int = 0
## 이어서 들어올 무리 [{ids, level, mult [HP, 공격력]}]: 한 전투의 2 · 3웨이브 (점령 · 남작군 · 포위 · 결전)
@export var waves: Array = []
## 대장의 호위 {squads: ["id|id", …], least, rest}: 서 있는 호위가 least 이하면 rest초 뒤 다음 무리. 대장이 쓰러지면 모두 달아남 (비면 없음)
@export var guards: Dictionary = {}
## 이 전투의 경험치 배율
@export var exp_mult: float = 1.0
@export var blood_mult: float = 1.0
## 밤에 버는 영지 피의 비율 · 이 밤에 이미 모은 (비율 전) 피 (C-321). 반올림을 밤 전체로 하려고 전투가 앎
@export var blood_share: float = 1.0
@export var blood_base: float = 0.0
## 뒷줄 노림 (C-098 1~3일 늑대): 이 적들은 대상을 고를 때 이 확률로 뒷줄 (앞줄을 뛰어넘음)
@export var back_bite_chance: float = 0.0
@export var back_bite_enemies: PackedStringArray = []
## 서장 전투 (C-146): 적 HP · 공격력 배율 (레벨 성장 뒤에 곱함) · 70초 뒤 적 공격력 누적 끔
@export var enemy_hp_mult: float = 1.0
@export var enemy_atk_mult: float = 1.0
@export var no_enrage: bool = false
## 영주가 어둠에 숨지 않고 무대에 서 있는 전투 (5인 테스트 전투): 늘 보이고, 가까운 적이 언제든 침
@export var lord_stands: bool = false
## 이 전투에서만 곱하는 적별 배율 [HP, 공격력] (적 id → 배율). 밤 전투는 DarkRules.night_unit_mult를 씀
@export var enemy_unit_mult: Dictionary = {}
@export var party: Array[UnitData] = []
@export var party_slots: PackedInt32Array = []
## 파티원 레벨 (같은 순서, 비우면 1). 밤에 맞춘 추정 레벨
@export var party_levels: PackedInt32Array = []
## 파티원이 그 밤까지 얻어 장착한 스킬 카드 id ("hammer_stun|provoke"), 같은 순서. 고유 스킬은 UnitData에 이미 있음
@export var party_cards: PackedStringArray = []
@export var enemies: Array[UnitData] = []
@export var enemy_slots: PackedInt32Array = []
@export var items: Array[ItemData] = []
@export var item_counts: PackedInt32Array = []
@export var rules: BattleRules
## 피의 기억 (C-126): 들고 나가는 기억 카드 스킬 id ("" = 없음) · 보스 기억을 얻어도 되나 (밤마다 한 번)
@export var memory_skill: String = ""
## 갈증 게이지 (C-128): 이 밤 지금까지 찬 양 (런이 넣고, 전투가 끝나면 런이 받아 감)
@export var thirst: float = 0.0
## 영주 각성 ③: 본모습에 드는 갈증 게이지가 이만큼 (비율) 덜 듦
@export var thirst_ease: float = 0.0
## 전투 앞 연출 (C-167): data/battle/intros/<id>.tres. "" = 없음. 밤 지도가 런에 한 번만 실어 보냄
@export var intro: String = ""
## [자동]을 켤 수 있나 (C-163 익숙해진 땅). 밤 지도가 익숙하지 않은 땅 · 강한 몹 · 결전 · 서장 전투면 false + 툴팁 한 줄.
## 기본 true라 다른 전투 (영지 사건 · 전투 선택 메뉴)는 그대로. 교단의 진격은 전투 화면이 false로
@export var auto_ok: bool = true
@export var auto_lock_text: String = ""
## 새 전투 「어둠 속의 손」 (C-203): 무대 데이터 id (data/battle/stages/<id>.tres). 비면 자리 종류 · 영지로 고름 (단계 2) ·
## 지닌 피 시작 값 (단계 1은 전투 데이터가 줌. 단계 2부터 런이 넣고 전투가 끝나면 런이 받아 감)
@export var stage: String = ""
@export var carried_blood: int = 0
## 새 전투: 전투가 시작되는 밤 시계 (자정 뒤 시각, 4.5 = 04:30). 04시 · 05시 뒤면 새벽빛이 일찍 번짐 (2-10). 모르면 -1 (단계 2에서 밤 지도가 넣음)
@export var night_hour: float = -1.0
## 새 전투로 돌리는 전투인가: 스위치 종류 (night · prologue · strong …, "" = 옛 전투). 밤 지도 · 런이 넣음
@export var dark_kind: String = ""
## 전투 진행표 (C-226, data/battle/beats/<id>.tres). 있으면 enemies는 처음부터 나오지 않고 진행표의 spawn이 넣음. 비면 보통 전투
@export var beats: DarkBeats = null
## 무대 왼쪽의 못 밝히는 어둠 폭 (불 꺼진 땅과 이웃한 자리 = 150, 8-1)
@export var left_dark: float = 0.0
## 강한 몹의 장치를 켬 (C-260, 새 이야기에서만) · 결전 3판에 함께 못 온 동료 id (성문 밖 목소리) · 10일 밤에 사연을 들어 준 동료 id
@export var gimmicks: bool = false
@export var absent: PackedStringArray = []
@export var bond: String = ""
## 던전 보스 방의 초 (C-324): 무대의 빛과 같은 순서로 1 = 켜짐 · 0 = 꺼짐
@export var candles: PackedInt32Array = []
## 2막 시험판에서만 켜는 새 손동작 (lantern은 「2막 시작」의 밤 지도도 씀): order = 피의 표식 대신 「사냥 순서」 · string = 꼭두각시 대신 「실 끌기」 · leash = 불씨 삼키기 자리에 「그림자 목줄」 · wall = 서약의 잔 자리에 「검은 울타리」 · lantern · bell = 등 훔치기 ① ② (GimmickLantern · GimmickBellLantern) · cloud = 등을 훔쳐 주인전이 유리하게 시작 · revealed = 정체가 드러난 뒤 (본 적이 횃불을 던짐). 비면 1막 그대로
@export var hands: PackedStringArray = []
