class_name NightMapLogic
extends RefCounted
## 밤 지도 한 밤의 규칙 (C-049, field-play.md · field.md). 화면을 모르기 때문에 테스트에서 그대로 돌릴 수 있다.
## 웹으로 치면 화면 없는 상태 스토어: 화면(night_map_scene.gd)은 이걸 읽어 그리고, 누르면 함수를 부른다.
##
## 사용 흐름 (화면 쪽):
##   place_pins() — 밤 시작에 한 번 (튜토리얼 3~5일은 고정 핀, 그 뒤로는 무작위)
##   travel_minutes(자리) / can_move(자리) → move_to(자리) — 길로 이어진 옆 자리로 한 칸 (C-085), 시계가 그만큼 흐름.
##     도착하면 바로: 전투 핀은 곧장 전투 · 보물은 바로 받음 · 나머지는 pin_options()가 핀 창에 바로
##   pin_options() → act(id) — 도착한 핀에서 할 일 (선택지 · 채집 …)
##   battle_requested 신호 → 전투 화면 → add_battle_loot(전투) · resolve_battle(결과)
##   use_scout() · use_shadow() · use_blood_return() · use_scent() — 영주 지도 능력 (field-play.md 7장) · 사냥 연쇄는 늘 켜짐
##   go_home() — 가장 가까운 성 또는 열린 포탈 거점까지 가장 빠른 길 (밤 끝)
## 시계는 행동할 때만 흐른다 (field.md 1장): 이동 · 전투 · 이벤트 · 채집 · 피 냄새.
## C-117: 지도는 한 장, 성이 가운데 · 이웃 영지 4곳 (줄기 · 가지 · 잔가지). 가 본 자리와 그 길 이웃만 보이고 (flags "seen:<자리>" · "shown:<자리>", 1막 동안 남음),
## 포탈 거점 · 강한 몹 · 핵심부는 처음부터 아이콘이 보인다. 해 뜨기 전 돌아올 수 없는 이웃은 🌅 못 감.
## 1막 동안 남는 flags: "base_open:<자리>" 열린 포탈 거점 · "gate:<영지>" 쓰러뜨린 문지기 · "twig_taken:<자리>" 받은 잔가지 끝 좋은 보상 (옛 저장)
##   "used:<자리>" 보상을 한 번 받은 이벤트 칸 · 잔가지 끝 (C-306): 새 핀 · 작은 일 없음, 회색 ✓, 지나가는 길로만

signal message(text: String)
signal changed
## 어둠의 상인 마차에 들름 → 화면이 상점 화면 (어두운 색)을 엶 (C-099)
signal cart_opened
## 종족 마을로 들어감 (C-112 ⑤): 화면이 마을 지도를 엶
signal village_opened(site_id: String)
## {enemies: Array[String], enemy_level: int, initiative: EncounterData.Initiative}
signal battle_requested(request: Dictionary)
## 핀에서 동료가 합류함 (리라 · 핀치). RunState가 받아 파티에 넣는다
signal recruited(unit_id: String)

const BATTLE_KINDS: Array[String] = ["beast", "bandit", "ruin", "church", "boss", "elite", "wanted", "wolfpack", "caravan", "convoy", "depot", "workshop", "siege", "baron", "patrol", "rescue", "dwarf_quest", "base_quest", "ambush", "core", "side_fight", "lamp", "land_guard", "land_lord", "land_raid", "fortress"]
static var KIND_NAMES: Dictionary = GameText.dict("night_map_logic", "KIND_NAMES")
## 핀 아이콘 묶음 (C-053 · C-141): ⚔ 사냥 · ☠ 강적 · 👤 사람 · ⛺ 쉼터 · ? 수수께끼 · ♛ 강한 몹 · ✦ 서브 퀘스트 (⚔ 조우 · 다음 단계 자리)
const PIN_GROUPS: Dictionary = {"beast": "hunt", "bandit": "hunt", "ruin": "hunt", "church": "hunt", "wolfpack": "hunt", "caravan": "hunt", "patrol": "hunt",
	"wanted": "elite", "elite": "elite", "workshop": "elite", "depot": "elite", "siege": "elite", "baron": "elite", "rescue": "elite", "rescue_wait": "people", "ambush": "hunt", "dwarf_quest": "elite", "base_quest": "elite", "black_cart": "rest",
	"traveler": "people", "convoy": "people", "lost": "people", "abduct": "people", "village_task": "side",
	"breath": "rest", "spring": "rest", "altar": "rest", "gather": "rest", "treasure": "rest", "peddler": "rest", "base": "rest",
	"twig_small": "rest", "twig_good": "rest", "twig_great": "rest",
	"event": "mystery", "grave": "mystery", "trap": "mystery", "scout": "mystery", "clue": "mystery", "trap_box": "side", "boss": "boss", "core": "boss", "side": "side", "side_fight": "side", "lamp": "elite", "land_guard": "elite", "land_lord": "boss", "land_open": "people", "land_raid": "elite", "fortress": "boss"}
const GROUP_ICONS: Dictionary = {"hunt": "⚔", "elite": "☠", "people": "👤", "rest": "⛺", "mystery": "?", "boss": "♛", "side": "✦"}
const GROUP_NAMES: Dictionary = {"hunt": "사냥", "elite": "강적", "people": "사람", "rest": "쉼터", "mystery": "수수께끼", "boss": "강적", "side": "서브 퀘스트"}
## 잔가지 끝 핀 (C-117): 길이 1 · 2 · 3칸 → 등급
const TWIG_KINDS: Array[String] = ["twig_small", "twig_good", "twig_great"]
## 드워프 핀 (분노가 오름, C-053 ⑤)
## 건드리면 드워프가 등을 돌리는 자리 (한 번만 셈)
const DWARF_ANGRY: Array[String] = ["scout", "depot", "abduct", "workshop"]
## 드워프 공방을 지키는 무리 (임시)
const WORKSHOP_GROUP: String = "dwarf_shield|turret|dwarf_gunner"
const DWARF_KINDS: Array[String] = ["scout", "depot", "abduct", "workshop"]
## 종족 마을 id → 마을 데이터 (C-112 ⑤ · ⑥). 지도에서는 그 영지 첫 포탈 거점 자리 (자리의 village, C-117). 마을 핀은 늘 있음 (적대 · 점령은 flags hostile: · occupied:<마을 id>)
const VILLAGES: Dictionary = {"dwarf_village": "res://data/villages/dwarf_village.tres", "wolf_village": "res://data/villages/wolf_village.tres", "goblin_market": "res://data/villages/goblin_market.tres", "wraith_abbey": "res://data/villages/wraith_abbey.tres"}
## 현상수배 정예 (C-053 ⑦ · C-085: 자리마다). 이름은 임시 (writer 몫). 한 번 잡으면 끝 (flags "wanted:<id>").
## 나오는 자리 = 지도에서 wanted가 그 id인 자리 (tools/make_frontier.gd FIXED). 그런 자리가 없는 줄은 지도에 안 나옴 (기획 확인 중)
static var WANTED: Array[Dictionary] = GameText.rows("night_map_logic", "WANTED")
## 특별 핀 (C-053 ④): 밤마다 1~2개, 자리 목록에 그 종류가 있어야
## 의뢰 「인간은 죽이지 말 것」의 인간 (C-114)
const QUEST_HUMAN_FACTIONS: Array[String] = ["bandit", "church", "empire", "hunter"]
const SPECIAL_KINDS: Array[String] = ["spring", "peddler", "lost", "grave", "trap", "caravan", "convoy", "wolfpack", "wanted", "altar"]
## 지도 능력이 있는 동료 (field-play.md 7장): 볼크(대장장이) 길 뚫기 · 리라(모험가) 멀리 보기 · 마르타(요리사) 자물쇠 따기
const VOLK: String = "blacksmith"
const MARTHA: String = "cook"
## C-053 동료 지도 능력: 핀치 뇌물 · 루 늑대 길 · 오스릭 야영
const EVENT_DIR: String = "res://data/night_events/"
## 빈 칸 혼잣말 글 (C-110, 방향마다 · 새벽)
const CHATTER_PATH: String = "res://data/field/night_chatter.json"

var map: NightMapData
var rules: FieldRules
var day: int = 1
## 튜토리얼 밤 번호 (C-064, RunState.tutorial_step): 0이면 날로 찾음
var tutorial_step: int = 0
## 밤이 시작한 시각 (0시부터 분): 보통 18:00 (갈림길로 나간 시각). 06:00이 새벽
var start_clock: int = 18 * 60
## 밤 시작부터 흐른 분 · 새벽(06:00)까지의 길이
var minutes: int = 0
var night_length: int = 12 * 60
## 영주가 있는 자리
var site: String = "castle"
## 출전 위치 (C-117): 성 또는 열린 포탈 거점. 밤 끝은 가장 가까운 성 · 열린 거점 어디서든
var home_site: String = "castle"
## 열린 거점에서 쉬었나 (밤에 한 번)
var base_rested: bool = false
## 영지 피 (밤 시작 때 RunState가 넣음) · 이 밤 지도 능력에 쓴 영지 피 (귀환 때 RunState가 뺌, C-053)
var blood_pool: int = 0
var blood_spent: int = 0
var realms_visited: Array[String] = []
## 핵심부 결전 (C-119): 결과 ("" · "won" · "lost") · 싸운 영지
var finale_result: String = ""
var finale_realm: String = ""
## 1막 결전 상대 (C-133): 제국 산하 케일 남작령만. 다른 영지의 결전 데이터 (map.finale)는 2막용으로 남김
const ACT1_FINALE_REALM: String = "east"
## 동 문지기 금니 바르그를 쓰러뜨리면 보는 야영지 장면 (C-133, LedgerScene). 이 경로는 표시로만 쓰고 파일의 옛 글은 안 읽음
const VARG_LEDGER: String = "res://data/scenes/varg_ledger.tres"
## 서장 뒤 동쪽 들머리 1칸을 처음 밟을 때 (C-139 7장): 글 장면 「낙인 찍힌 말」
const BRANDED_HORSE: String = "res://data/scenes/branded_horse.tres"
const BRANDED_SITE: String = "e_t1"
## 지도 화면이 다음에 띄울 글 장면 경로 ("" = 없음). 띄우면 화면이 비움 (저장 안 함)
var story_pending: String = ""
## 드워프 호감 (C-099 8장): 밤이 시작할 때 값 · 이 밤에 바뀐 값 · 선물 했나 · 산 강철 · 의뢰 핀을 놓나 (런이 정함)
var dwarf_favor: int = 20
var favor_gain: int = 0
var favor_gifted: bool = false
var steel_bought: int = 0
## 숨은 자리 여는 값 (C-176): 영지에 가진 수 (출발 때 런이 넣음 — 마석 등불 · 강철) · 이 밤 쓴 수 (새벽에 런이 영지에서 뺌)
var stock_have: Dictionary = {}
var stock_spent: Dictionary = {}
var favor_quest_open: bool = false
var favor_quest_done: bool = false
## 어둠의 상인 「검은 마차」 (C-099 9장): 이 밤 성 칸에 오나 (런이 정함) · 들렀나
var cart: bool = false
var cart_visited: bool = false
## 이 밤 파티 HP 회복 % (피의 샘 · 오스릭 야영, 런이 적용하고 0으로)
var party_heal_pct: int = 0
## 이 밤 파티 HP를 최대의 n%까지 채움 (서장 숨 고르기 C-143, 이미 넘으면 그대로 · 런이 적용하고 0으로) · 숨 고르기를 했나
var party_floor_pct: int = 0
var breath_used: bool = false
## 설계도 · 드워프 영지민 등 밤의 특별 전리품 (RunState가 영지로)
var specials: Array[Dictionary] = []
## 오늘 밤 보복으로 포위된 거점 (RunState가 넣음, C-053 ⑥). 막으면 분노 −30
var siege_site: String = ""
var siege_result: String = ""
## 남작군 ⚑ (C-134, RunState가 넣음): {k: 성까지 칸, base: 출발 칸} · {} = 없음. 이 밤 ⚑ 칸 전투를 이겼나 · 이 밤 동 영지 전투 승리 수 (넓히는 일)
var baron: Dictionary = {}
var baron_pushed: bool = false
var east_wins: int = 0
## 6일 밤 남작의 덫 (C-137, RunState가 넣음): 잿불 마을 둘레 잔가지 끝에 「수상한 상자」 · 치웠나
var trap_night: bool = false
var trap_cleared: bool = false
## 이 밤 검문소 대장 (동 경계 강적)을 쓰러뜨렸나 (C-138 큰길 열기)
var checkpoint_slain: bool = false
## 서장 (C-139 · C-146, RunState가 넣음): 서 줄기 1~5칸 한 줄 · 분노 멈춤 · 송곳니 굴은 하겐이 파티에 있어야
var west_only: bool = false
## 1막 원: 성 둘레 1띠 바깥을 막음 (TerritoryRules act1_off의 far_land). 2막 시험판에서는 땅마다 따로 엶 (_act2_open)
var ringed: bool = false
## 까닭 = 네 땅의 주인이 저마다 켜 둔 꺼지지 않는 등 (글은 모두 가안). 땅마다 처음 누를 때 한 줄 (LAMP_FIRST) · 그 뒤 · 큰길이 열린 뒤 옆길
const RING_LINE: String = "주인의 등이 켜져 있다. 숨을 어둠이 없다."
const ROAD_SIDE_LINE: String = "어두운 것은 큰길뿐이다."
static var LAMP_FIRST: Dictionary = GameText.dict("night_map_logic", "LAMP_FIRST")
## 원 끝 마을 (줄기 7칸)에 처음 닿은 밤, 한 판에 한 번
const RING_END_K: int = 7
const RING_END_LINES: String = "세바스: 「여기까지입니다, 아가씨. 이 너머는 주인이 등을 켜 둔 땅입니다.」\n미라벨: 「끄면 되잖아.」\n세바스: 「끌 수 있는 등이었으면, 벌써 누가 껐겠지요.」"
const WEST_ONLY_LINE: String = "세바스: 오늘은 서쪽만 보시지요. 다른 땅의 주인들은 나중에 인사드리러 가셔도 됩니다."
## 서장 (C-146): 서쪽 줄기 1~5칸 + 성만. 옆길 (가지 · 잔가지) · 6칸 너머는 안개 장벽 · 앞 칸 일을 끝내야 다음 칸이 열림 (대사 가안)
const PROLOGUE_TRUNK: int = 5
const WEST_NORTH_LINE: String = "세바스: 오늘은 북쪽 산길과 서쪽 숲까지만 보시지요. 다른 땅의 주인들은 나중에 인사드리러 가셔도 됩니다."
const PROLOGUE_SIDE_LINE: String = "세바스: 오늘은 이 길만 따라가시지요. 옆길은 나중에 보셔도 됩니다."
const PROLOGUE_LOCK_LINE: String = "세바스: 앞의 일부터 끝내시지요."
## 처음 가는 길 (first_way): 가 본 길이 없어 자동 이동이 안 되는 먼 자리 — 칸 수 · 한 칸씩 갈 때 시간
const FIRST_WAY_LINE: String = "처음 가는 길 — 안 가 본 칸을 지남 (%d칸 · %s)"
const FANG_SITE: String = "w_t5"
var bram_id: String = ""
## 서브 퀘스트 (C-141): 런이 밤 시작에 넘겨 줌 — 퀘스트 id → {status ("" 아직 · "active" · …), step, passes}. 이 밤 한 일은 flags "side:<id>:…"로
var side_state: Dictionary = {}
## 이미 가진 설계도 (C-307): 행상이 같은 것을 또 팔지 않게
var blueprints_owned: Array[String] = []
## 이은 마을끼리 건너갈 수 있나 (성의 포탈이 서 있음 · 레벨과 횟수 제한 없음). RunState가 set_portal_level로 넣음
var portal_on: bool = false
## 자리 id → 핀 {kind, battles: [적|적], level, enemy_first: [bool], index, event, recruit, done, scented}
var pins: Dictionary = {}
## 이 밤에 얻은 것: 아이템 id(또는 wood·stone·steel·gold·blood·residents·exp) → 수
var loot: Dictionary = {}
## 1막 동안 남는 상태 (런이 넘겨줌): "seen:<자리>" 가 본 자리 · "shown:<자리>" 피 냄새 · 정찰로 드러낸 자리 (안개, C-085) ·
## "base_open:<자리>" 열린 포탈 거점 · "looted:<자리>" 털린 장소 (C-053)
var flags: Dictionary = {}
## 길잡이 늑대를 데리고 나온 밤 (C-322)
var guide_wolf: bool = false
## 숯 연기 한 단지 (다음 전투 한 번 왼쪽이 어두움) · 묘지기의 등 (이 밤 지하 묘소는 1층 레벨) · 고블린 노점의 오늘 밤 물건 (C-322)
var smoke_ready: bool = false
var crypt_lamp: bool = false
var village_junk: Array[Dictionary] = []
var party_ids: Array[String] = []
var party_level: float = 1.0
## 파티 전투력 (RunState.party_power, 위험도 해골용. 전투가 끝날 때마다 다시 셈). 0이면 party_ids · party_level로 어림
var party_power: float = 0.0
## 동료 가운데 가장 낮은 HP 비율 (RunState.party_weakest: 부상 = 0 · 동료가 없으면 1). 구출 전투의 위험 표시용
var party_weakest: float = 1.0
## 이 밤 핀에 숨어 있는 사람: 자리 id → 구출 id (C-099 ★4 기한 구출, 이기면 합류)
var recruit_points: Dictionary = {}
## ★4 기한 구출 (C-099): 자리 id → {id, name, guard, need (모자란 것, "" = 열림), left (남은 날)} — 런이 넣음
var rescue_pins: Dictionary = {}
## 사연 자리 (C-203 4-3, 런이 넣음): [{id, title, name, realm, band, enemies, stage}] — 그 영지 줄기에 「사연」 전투 핀
var story_pins: Array = []
## 이 밤의 동료 구출 (C-259, place_oath_rescues)
var oath_rescues: Array[Dictionary] = []
## 이 밤에 가 본 자리 (런이 자리별 횟수로 셈)
var visited: Array[String] = []
## 마구간이 있으면 마차 (C-112 ③): 두 칸 이동
var wagon: bool = false
## 마차 이동 시간 − (마구간 레벨, C-191)
var wagon_cut: float = 0.0
var blood_return_left: int = 1
## 이 밤 지나온 길 ("자리|자리" → true): 되돌아가면 칸마다 return_ratio (C-118)
var walked: Dictionary = {}
## 영주 HP를 써야 할 양 (최대 HP %의 합, 런이 적용하고 0으로)
var lord_hp_cost_pct: int = 0
## 06:00 이후 햇빛 피해 횟수 (런이 영주 HP에 적용)
var sun_hits: int = 0
var returned: bool = false
## 이 밤을 마을 포탈로 끝냈으면 그 자리 (화면: 포탈을 건너는 모습). 걸어서 성에 왔으면 ""
var portal_home: String = ""
## 다음 날 의심 · 새벽 소식 한 줄 · 포로 · 동료 충성 변화 (귀환 때 런이 처리)
var suspicion: int = 0
## 망령의 종 (C-112 ⑥): 다음 날 의심 −
var suspicion_cut: int = 0
## 의뢰 게시판 (C-114): 이 밤에 잡은 적 {적 id: 수} · 죽인 인간 · 교회와 싸운 수 · 데려온 길 잃은 사람
var quest_kills: Dictionary = {}
var quest_humans: int = 0
var quest_church: int = 0
var quest_rescued: int = 0
var notes: Array[String] = []
## 이 밤 나그네의 피를 마셨나 (C-132: 마르타가 있으면 새벽 소식에 한 줄)
var drank_traveler: bool = false
var captives: Array[String] = []
var loyalty_change: int = 0
## 핀 사이 이동 시간 배율 (칙령 「밤의 지도책」)
var move_mult: float = 1.0
var sun_grace: int = 0
var no_fog: bool = false
## 칙령 「가지런한 신발」: 셋 넘는 보통 무리에서 싸우기 전에 달아나는 적 수
var dread_drop: int = 0
## 이번 밤 새로 밝힌 자리 수 (칙령 「밤의 지도책」 성장)
var revealed: int = 0
## 이번 밤 이긴 전투 수 (귀환 보상 칙령 카드의 금색 확률, rewards.md 3장)
var wins: int = 0
## 쫓겨 돌아옴 (C-203 2-9 · C-204 덧붙임): 새 전투에서 영주 HP 0으로 성으로 쫓겨 옴 (그 밤 전리품 절반 · 의심 +, 런이 지닌 피를 버림)
var routed: bool = false
## 이 밤을 끝낸 패배가 있었나 (C-325): 메인 전투를 못 이긴 채면 런이 이야기 날짜를 하루 미룸
var main_lost: bool = false
## 영지 단계 1~3 (C-050): 글 이벤트의 단계별 값 "15/25/40" 중 고름
var stage: int = 1
## 소각로 (C-201): 나그네 피를 다 마셨을 때 내일 의심에서 빼는 값
var traveler_cut: int = 0
## 이 밤 길 잃은 사람을 따라나선 관리인 [{star, fit, name}] (새벽에 성으로) · 런이 이어 줌 (저장 안 함): RunState.lost_person_sup
var sup_found: Array[Dictionary] = []
var sup_roll: Callable = Callable()
var rng: RandomNumberGenerator = RandomNumberGenerator.new()


## 리라가 사냥막을 감독하면 1 (보통 밤 전투 핀 +1, C-052)
var extra_battle_pins: int = 0
## 영지 의심 단계 (C-057, SecretLogic.stage): 2 감시 → 교회 핀 최소 1, 3 수배 → 그 교회 핀이 순찰대 (레벨 +2, 전투 2)
var suspicion_stage: int = 0
## 의심 10구간 (C-161): 끄나풀 · 현상금 사냥꾼 · 수도원 적 +레벨 · 종 · 늑대 거래 (런이 밤 시작 때 채움)
var sus: NightSuspicion = NightSuspicion.new()
## 가짜 뱀파이어 사냥 (C-057): 오늘 밤 할 수 있나 (영지가 정함) · 할 수 있는 자리 (짐승 핀을 막 이긴 곳) · 했나
var fake_hunt_allowed: bool = false
var fake_hunt_site: String = ""
var fake_hunt_done: bool = false
## 북 · 경보 (C-097): 이 밤 드워프 칸에서 싸운 수 (0~alarm_max). 다 차면 남은 북쪽 핀 적 +1레벨 · 순찰대 핀
var alarm: int = 0
## 길 이웃 캐시: 자리 → [자리…]. 안개 · 범위를 그릴 때 자주 불림
var _neighbor_cache: Dictionary = {}
## 가장 빠른 길 캐시: 출발 자리 → {dist: {자리: 분}, came: {자리: 앞 자리}}. 길이 열리면 (문지기) 비움
var path_cache: Dictionary = {}
## 영지 → 문지기의 줄기 칸
var _gate_k: Dictionary = {}
## 보이는 자리 캐시 (visible_sites)
var _vis_cache: Dictionary = {}
## 밤을 끝낼 곳까지의 길 캐시 (지나온 길 절반 기준): {key, dist, came, root}
var home_cache: Dictionary = {}
## 자동 이동 길 캐시 (C-174): {key, result}
var _auto_cache: Dictionary = {}
## 이 밤 자동 이동으로 지나친 보물 · 잔가지 끝 (기록 줄)
var passed_treasure: int = 0


var fight: NightFight
## 받은 의뢰의 자리 · 진행 (목록은 런이 넣음)
var quests: QuestMarks


var pins_maker: NightPins


var site_work: NightSites


func _init(p_map: NightMapData, p_rules: FieldRules = null, p_day: int = 1, p_start_clock: int = -1) -> void:
	map = p_map
	rules = p_rules if p_rules != null else FieldRules.new()
	day = p_day
	start_clock = p_start_clock if p_start_clock >= 0 else rules.night_start
	var dawn: int = (rules.night_start + rules.night_length) % (24 * 60)
	night_length = posmod(dawn - start_clock, 24 * 60)
	if p_start_clock >= 0:
		night_length = maxi(night_length, rules.min_night_minutes)
	site = map.site_by_role("castle").get("id", "castle")
	home_site = site
	fight = NightFight.new(self)
	pins_maker = NightPins.new(self)
	site_work = NightSites.new(self)
	quests = QuestMarks.new(self)
	ringed = TerritoryRules.act_off("far_land")


# ── 조회 ──────────────────────────────────────────────

## 지금 시각 "21:30"
func clock_text(at: int = -1) -> String:
	var total: int = (start_clock + (minutes if at < 0 else at)) % (24 * 60)
	return "%02d:%02d" % [total / 60, total % 60]


func is_dawn() -> bool:
	return minutes >= night_length


func is_waiting_battle() -> bool:
	return not fight.battle.is_empty()


func site_open(site_id: String) -> bool:
	return not map.site(site_id).is_empty() and ring_open(site_id)


## 1막 원 안의 자리인가: 1띠 (숨은 칸은 전용 재료 옆길만) + 동쪽 큰길 줄기 (바르그가 내려오면 17칸까지, 바르그를 이기면 끝까지). 원을 끈 밤이면 다 됨
func ring_open(site_id: String) -> bool:
	if not ringed:
		return true
	var s: Dictionary = map.site(site_id)
	if s.is_empty() or (band_of(site_id) <= 1 and (String(s.get("kind", "")) != "hidden" or core_site(site_id))):
		return true
	if _act2_open(s):
		return true
	return String(s.get("realm", "")) == "east" and String(s.get("kind", "")) == "trunk" and int(s.trunk_k) <= east_road_end(flags)


## 2막에 열린 땅 (Act2Plan): 처음엔 등이 있는 14칸까지 줄기만, 등을 훔치면 2띠의 옆 가지까지
func _act2_open(s: Dictionary) -> bool:
	var realm: String = String(s.get("realm", ""))
	var road: String = Act2Plan.road_of(flags, realm) if realm != "" else ""
	if road == "":
		return false
	if String(s.get("kind", "")) == "trunk":
		return int(s.trunk_k) <= (int(Act2Plan.land(realm).road_end) if Act2Plan.duel_of(flags, realm) == "" else 99)
	return road == Act2Plan.DARK and String(s.get("kind", "")) != "hidden" and band_of(String(s.id)) <= 2


## 2막에 처음 걷는 줄기 (8 ~ 13칸): 결판 전에는 싸움이 없음
func quiet_road(at: String) -> bool:
	var s: Dictionary = map.site(at)
	if flags.has(Flags.ACT2) and site_realm(at) == "east" and String(s.get("kind", "")) == "trunk" and int(s.trunk_k) > 20:  # 백야 요새로 가는 길
		return true
	return String(s.get("kind", "")) == "trunk" and int(s.trunk_k) > RING_END_K and String(s.get("role", "")) == "" and Act2Plan.road_of(flags, site_realm(at)) != ""


## 원 바깥으로 열린 땅이 바뀌었는지 보는 표 (화면이 열린 칸을 기억해 둘 때)
func open_mark() -> String:
	return "%d|%s" % [east_road_end(flags), "|".join(Act2Plan.ORDER.map(func(realm: String) -> String: return Act2Plan.road_of(flags, realm) + Act2Plan.duel_of(flags, realm)))]


## 동료 전용 재료의 옆길 자리인가 (1막 원 안에도 있음, field-play.md 16장)
func core_site(site_id: String) -> bool:
	return (HIDDEN.get(hidden_id_of(site_id), {}) as Dictionary).has("core")


## 동쪽 큰길이 열린 마지막 줄기 칸 (0 = 아직 막힘)
static func east_road_end(all_flags: Dictionary) -> int:
	if all_flags.has(Flags.GATE + "east"):
		return 99
	return 17 if all_flags.has(Flags.VARG_ROAD) else 0


## 막힌 원 바깥 자리의 짧은 까닭
func ring_line(site_id: String) -> String:
	if site_realm(site_id) == "east" and site_kind(site_id) != "trunk" and east_road_end(flags) > 0:
		return ROAD_SIDE_LINE
	return RING_LINE


## 막힌 원 바깥을 눌렀을 때의 글: 땅마다 처음 한 번은 세바스 한 줄 (한 판에 한 번, 적어 둠). 큰길이 어두워진 뒤의 동쪽은 짧은 줄만
func press_ring(site_id: String) -> String:
	var realm: String = site_realm(site_id)
	var key: String = Flags.TOLD + "lamp:" + realm
	if not LAMP_FIRST.has(realm) or flags.has(key) or (realm == "east" and east_road_end(flags) > 0):
		return ring_line(site_id)
	flags[key] = true
	return String(LAMP_FIRST[realm])


## 원 끝 마을에 처음 닿았나 → 세 줄 대화. 큰길이 열린 뒤의 동쪽 마을은 끝이 아님
func _tell_ring_end(at: String) -> void:
	var key: String = Flags.TOLD + "ring_end"
	if not ringed or west_only or flags.has(key) or site_kind(at) != "trunk" or int(map.site(at).get("trunk_k", 0)) != RING_END_K:
		return
	if (site_realm(at) == "east" and east_road_end(flags) > 0) or Act2Plan.road_of(flags, site_realm(at)) != "":
		return
	flags[key] = true
	message.emit(RING_END_LINES)


## 밤이 아닐 때 (일지 · 새벽 · 영입 쪽지) 보는 같은 판정
static func site_in_act(on: NightMapData, site_id: String, all_flags: Dictionary) -> bool:
	var probe := NightMapLogic.new(on)
	probe.flags = all_flags
	return probe.site_open(site_id)


## 이웃 영지 west / east / south / north (성 · 대각선 포탈 거점은 "")
func site_realm(site_id: String) -> String:
	return String(map.site(site_id).get("realm", ""))


## 자리 종류 trunk 줄기 / branch 가지 / twig 잔가지 / cross 대각선 포탈 거점 (C-175) / hidden 숨은 칸 (C-176) / castle
func site_kind(site_id: String) -> String:
	return String(map.site(site_id).get("kind", ""))


func site_role(site_id: String) -> String:
	return String(map.site(site_id).get("role", ""))


## 그 자리의 적 레벨 (C-085: 자리마다, 없으면 구역 값)
func site_level(site_id: String) -> int:
	var s: Dictionary = map.site(site_id)
	if s.has("enemy_level"):
		return int(s.enemy_level)
	return int(map.zone(String(s.get("zone", ""))).get("enemy_level", 1))


## 가 본 자리 (성 · 출전 위치는 늘)
func site_seen(site_id: String) -> bool:
	return site_id == castle() or site_id == home_site or flags.has(Flags.SEEN + site_id)


## 처음부터 지도에 아이콘이 보이는 자리 (C-117): 포탈 거점 · 경계 강적 · 문지기 · 핵심부. 안개 속이어도 그려짐 (가는 길은 안개)
func site_marked(site_id: String) -> bool:
	return NightMapData.MARKED_ROLES.has(site_role(site_id)) and ring_open(site_id)


## 지도에 보이나 (C-085 안개 · C-097): 가 본 자리 + 거기서 길로 2칸 (서 · 짙은 숲은 바로 옆 1칸) + 피 냄새 · 정찰로 드러낸 자리.
## flags에 남으니 한 번 보인 자리는 1막 동안 계속 보임
func site_visible(site_id: String) -> bool:
	return visible_sites().has(site_id)


## 지금 보이는 자리 모두 {자리: true}. 가 본 자리들에서 한꺼번에 퍼뜨려 계산하고 깃발이 바뀔 때까지 기억 (자리 600여 곳을 하나씩 세면 이동마다 멈칫함)
func visible_sites() -> Dictionary:
	if is_same(_vis_cache.get("flags"), flags) and int(_vis_cache.get("size", -1)) == flags.size() and String(_vis_cache.get("home", "")) == home_site and bool(_vis_cache.get("no_fog", false)) == no_fog and bool(_vis_cache.get("west_only", false)) == west_only and int(_vis_cache.get("baron_k", 0)) == int(baron.get("k", 0)):
		return _vis_cache.sites
	var found: Dictionary = {}
	var steps: Dictionary = {}  # 자리 → 가장 가까운 가 본 자리까지 칸 수
	var frontier: Array[String] = []
	for s in map.sites:
		var id: String = String(s.id)
		if not hidden_shown(id):  # 숨은 칸 (C-176): 단서 전엔 안개가 걷혀도 안 보임
			continue
		if no_fog or flags.has(Flags.SHOWN + id):
			found[id] = true
		if site_seen(id):
			found[id] = true
			steps[id] = 0
			frontier.append(id)
	var far: int = maxi(rules.sight_steps, sight_in("west"))
	for i in range(1, far + 1):
		var next: Array[String] = []
		for cur in frontier:
			for other: String in neighbor_list(cur):
				if steps.has(other) or not hidden_shown(other):
					continue
				steps[other] = i
				next.append(other)
				if i <= sight_of(other):
					found[other] = true
		frontier = next
	if west_only:  # 서장 (C-146): 성 · 서 줄기 1~5칸 (2일 밤부터 북쪽 산길 3칸도)만 보임
		for id: String in found.keys():
			if not prologue_site(id):
				found.erase(id)
	elif ringed:  # 1막 원 바깥은 가 봤어도 안 보임. 남작군 깃발이 선 칸만 보임
		for id: String in found.keys():
			if not ring_open(id):
				found.erase(id)
		if baron_site() != "":
			found[baron_site()] = true
	_vis_cache = {"flags": flags, "baron_k": int(baron.get("k", 0)), "size": flags.size(), "home": home_site, "no_fog": no_fog, "west_only": west_only, "sites": found}
	return found


## 그 자리가 가 본 자리에서 몇 칸 안이면 보이나 (C-097: 서 · 짙은 숲 1칸, 다른 영지 2칸)
func sight_of(site_id: String) -> int:
	return sight_in(site_realm(site_id))


## 그 영지에서 보이는 칸 수: 늑대 거래 시야 (C-161) · 길잡이 늑대 (C-322, 겹쳐도 guide_wolf_sight까지)
func sight_in(realm: String) -> int:
	var steps: int = (rules.west_sight_steps if realm == "west" else rules.sight_steps) + sus.sight_bonus(realm)
	return maxi(steps, rules.guide_wolf_sight) if guide_wolf and realm == "west" else steps


## 길잡이 늑대 (C-322): 그 밤 서쪽이 더 멀리 보이고, 놓여 있던 늑대 무리가 물러남
func call_guide_wolf() -> void:
	guide_wolf = true
	_vis_cache = {}
	for at: String in pins.keys():
		if String(pins[at].kind) == "wolfpack" and at != site and not bool((pins[at] as Dictionary).get("done", false)):
			pins.erase(at)
	changed.emit()


## 길로 이어진 이웃 자리 (막힌 길도 포함)
func road_neighbors(at: String) -> Array[String]:
	if _neighbor_cache.is_empty():
		for road in map.roads:
			for pair: Array in [[String(road.a), String(road.b)], [String(road.b), String(road.a)]]:
				var near: Array = _neighbor_cache.get(pair[0], [])
				if not near.has(pair[1]):
					near.append(pair[1])
				_neighbor_cache[pair[0]] = near
	var list: Array[String] = []
	list.assign(_neighbor_cache.get(at, []))
	return list


## 이웃 목록을 복사하지 않고 그대로 (읽기만 할 때)
func neighbor_list(at: String) -> Array:
	if _neighbor_cache.is_empty():
		road_neighbors(at)
	return _neighbor_cache.get(at, [])


## 길로 n칸 안의 자리 (가까운 순, 자기 자신 빼고)
func sites_within(at: String, steps: int) -> Array[String]:
	var found: Array[String] = []
	var frontier: Array[String] = [at]
	for i in steps:
		var next: Array[String] = []
		for cur in frontier:
			for other in road_neighbors(cur):
				if other != at and not found.has(other):
					found.append(other)
					next.append(other)
		frontier = next
	return found


func _visible_count() -> int:
	return visible_sites().size()


## 밤을 끝낼 수 있는 곳 (C-117): 성 + 열린 포탈 거점
func home_targets() -> Array[String]:
	var list: Array[String] = [castle()]
	for at in map.sites_by_role("base"):
		if base_open(at) and site_open(at):
			list.append(at)
	return list


## 그 자리에서 (지나온 길 절반 기준으로) 가장 가까운 성 · 열린 거점 ("" = 길 없음)
func nearest_home(at: String) -> String:
	return String((_home_paths().root as Dictionary).get(at, ""))


## 그 자리에서 밤을 끝낼 곳까지 걸리는 시간 (못 가면 -1). 이 밤 지나온 길은 칸마다 절반 (C-118)
func home_from(at: String) -> int:
	var dist: Dictionary = _home_paths().dist
	return _scaled(int(dist[at])) if dist.has(at) else -1


## 그 자리에서 밤을 끝낼 곳까지 가는 길 [자리 … 성 · 거점] (화면: 귀환 연출)
func home_path(at: String) -> Array[String]:
	var found: Dictionary = _home_paths()
	var path: Array[String] = []
	if not (found.dist as Dictionary).has(at):
		return path
	path.append(at)
	while (found.came as Dictionary).has(path[-1]):
		path.append(String(found.came[path[-1]]))
	return path


## to로 간 뒤 돌아오는 시간: 방금 간 길을 되짚거나 (절반) to에서 가장 빠른 길 중 짧은 쪽 (🌅 범위, C-118). 못 오면 -1
func home_after(to: String) -> int:
	var direct: int = home_from(to)
	var here: int = home_from(site)
	var full: int = int(route(site, to).minutes)
	if here < 0 or full < 0:
		return direct
	var retrace: int = ceili(full * rules.return_ratio) + here
	return retrace if direct < 0 else mini(direct, retrace)


## 성 · 열린 거점 모두에서 한꺼번에 퍼뜨린 가장 빠른 길: {dist: {자리: 분}, came: {자리: 집 쪽 다음 칸}, root: {자리: 닿는 성 · 거점}}
func _home_paths() -> Dictionary:
	var key: int = walked.size() * 100000 + flags.size()  # 지나온 길 · 깃발 (거점 열림 · 적대)이 바뀌면 다시 (같은 수로 바뀌는 점령 · 문지기는 home_cache.clear())
	if int(home_cache.get("key", -1)) == key:
		return home_cache
	var homes: Array[String] = home_targets()
	var links: Dictionary = {}  # 자리 → [[이웃, 분]]
	for road in map.roads:
		if road_open(road):
			var cost: int = _road_cost(String(road.a), String(road.b), int(road.minutes))
			for pair: Array in [[String(road.a), String(road.b)], [String(road.b), String(road.a)]]:
				if not links.has(pair[0]):
					links[pair[0]] = []
				(links[pair[0]] as Array).append([pair[1], cost])
	var dist: Dictionary = {}
	var came: Dictionary = {}
	var root: Dictionary = {}
	var queue: Array[String] = []
	for home in homes:
		dist[home] = 0
		root[home] = home
		queue.append(home)
	var head: int = 0
	while head < queue.size():
		var cur: String = queue[head]
		head += 1
		for link: Array in links.get(cur, []):
			var total: int = int(dist[cur]) + int(link[1])
			if not dist.has(link[0]) or total < int(dist[link[0]]):
				dist[link[0]] = total
				came[link[0]] = cur
				root[link[0]] = root[cur]
				queue.append(link[0])
	home_cache = {"key": key, "dist": dist, "came": came, "root": root}
	return home_cache


func road_key(a: String, b: String) -> String:
	return a + "|" + b if a < b else b + "|" + a


## 길 하나의 시간: 이 밤 지나온 길이면 return_ratio (30분 → 15분, C-118)
func _road_cost(a: String, b: String, road_minutes: int) -> int:
	return ceili(road_minutes * rules.return_ratio) if walked.has(road_key(a, b)) else road_minutes


## 포탈 거점이 성과 이어졌나 (C-117 · C-335): 그 마을의 포탈을 눌러 봄 (점령한 마을도 눌러야 함). 적대 마을은 닫힘
func base_open(site_id: String) -> bool:
	var vid: String = village_id(site_id)
	if vid != "" and flags.has(Flags.HOSTILE + vid) and not flags.has(Flags.OCCUPIED + vid):
		return false
	if int(flags.get(Flags.BASE_CLOSED + site_id, 0)) >= day:  # 포위 · 반격으로 닫힌 포탈 (C-119): 그날 밤까지
		return false
	return flags.has(Flags.BASE_OPEN + site_id)


## 마을 일을 풀었음 (C-335): 작은 마을은 포탈이 빛나기 시작할 뿐, 눌러야 이어짐 (종족 마을은 일과 상관없이 늘 누를 수 있음)
func deed_base(site_id: String) -> void:
	if site_role(site_id) != "base" or village_id(site_id) != "" or flags.has(Flags.BASE_OPEN + site_id) or flags.has(Flags.BASE_READY + site_id):
		return
	flags[Flags.BASE_READY + site_id] = true
	var town: String = String(map.site(site_id).name)
	if flags.has(Flags.GATE_FIXED):
		message.emit("%s의 꺼진 포탈이 빛나기 시작했다. %s성과 이어진다." % [town, "누르면 " if site == site_id else "돌아가서 누르면 "])
	else:
		message.emit("%s 사람들이 포탈을 쓰게 해 준다. 하지만 맞은편, 성의 포탈이 부서져 있다." % town)


## 지금 눌러서 이을 수 있는 포탈인가 (C-335): 종족 마을 = 적대만 아니면 · 작은 마을 = 마을 일을 푼 뒤
func can_link(site_id: String) -> bool:
	if not flags.has(Flags.GATE_FIXED):  # 성의 포탈부터 고쳐야 함 (낮, RunState.make_night_map이 넣음)
		return false
	if site_role(site_id) != "base" or flags.has(Flags.BASE_OPEN + site_id):
		return false
	var vid: String = village_id(site_id)
	return not flags.has(Flags.HOSTILE + vid) if vid != "" else flags.has(Flags.BASE_READY + site_id)


## 성의 포탈이 부서져서 못 잇는 자리인가 (C-335): 적대 · 이미 이은 곳은 아님
func gate_broken_here(site_id: String) -> bool:
	return not flags.has(Flags.GATE_FIXED) and site_role(site_id) == "base" and not flags.has(Flags.BASE_OPEN + site_id) and not village_hostile(site_id)


## 마을의 포탈을 누름 (C-335, 0분)
func link_base(site_id: String) -> bool:
	if site != site_id or not can_link(site_id):
		return false
	flags.erase(Flags.BASE_READY + site_id)
	open_base(site_id)
	changed.emit()
	return true


## 안 잇고 떠나려 함 (C-335): 마을마다 한 번만 true → 화면이 세바스 한마디를 띄움
func take_link_reminder(site_id: String) -> bool:
	if not can_link(site_id) or flags.has(Flags.LINK_TOLD + site_id):
		return false
	flags[Flags.LINK_TOLD + site_id] = true
	return true


## 거점의 포탈을 엶 (1막 동안)
func open_base(site_id: String) -> void:
	if site_role(site_id) != "base" or flags.has(Flags.BASE_OPEN + site_id):
		return
	var first: bool = not flags.keys().any(func(k: String) -> bool: return k.begins_with(Flags.BASE_OPEN))
	flags[Flags.BASE_OPEN + site_id] = true
	home_cache.clear()
	message.emit(("성의 꺼진 포탈에 불이 들어왔다. " if first else "") + "%s의 포탈이 성과 이어졌다! 여기서 밤을 끝낼 수 있고, 다음 밤부터 여기서 출발할 수 있다." % String(map.site(site_id).name))  # C-335
	var realm: String = site_realm(site_id)
	if realm != "" and _band_key_base(realm) == site_id:  # 띠 2 열쇠 (C-163)
		note_familiar(realm, 2)


## 지금 걸어가서 할 일이 남은 자리 수 (C-306, 귀환 확인 창): 보이고 · 길이 이어지고 · 막히거나 잠기지 않은 핀만
func places_left() -> int:
	var count: int = 0
	for id: String in pins:
		var pin: Dictionary = pin_at(id)
		if pin.is_empty() or String(pin.get("kind", "")) == "castle" or id == site or not site_visible(id) or _auto_block(id) != "":
			continue
		if String(pin.kind) in ["boss", "core"] and strong_lock_reason(id) != "":
			continue
		if can_move(id) or int(auto_route(id).minutes) >= 0:
			count += 1
	return count


## 해 뜨기 전 돌아올 수 있나 (C-053 범위 원 · C-118 돌아오는 길은 절반): 지금 + 가는 시간 + 거기서 돌아오는 시간 ≤ 밤 길이
func reachable(to: String) -> bool:
	if int((_home_paths().dist as Dictionary).get(to, -1)) == 0:  # 성 · 열린 거점
		return true
	var go: int = travel_minutes(to)
	var back: int = home_after(to)
	return go >= 0 and back >= 0 and minutes + go + back <= night_length


## 옆 칸으로 한 번에 못 가는 이유 ("" = 감). C-085: 길로 이어진 옆 자리 (먼 자리는 자동 이동, C-174 auto_route)
func move_block_reason(to: String) -> String:
	if map.site(to).is_empty():
		return "없는 자리"
	if instant_asking():  # 즉결 (C-163): 도착한 무리 앞 — 도망 없음
		return INSTANT_ASK_LINE
	if choice_asking():  # 꼭 골라야 하는 글 이벤트 (C-310)
		return choice_line()
	if west_only and site_realm(to) != "west" and not prologue_site(to):  # 서장 (C-139): 안개 장벽
		return WEST_NORTH_LINE if north_open() else WEST_ONLY_LINE
	if not prologue_site(to):  # 서장 (C-146): 서쪽 옆길 · 6칸 너머도 안개 장벽
		return PROLOGUE_SIDE_LINE
	if prologue_locked(to):  # 서장 (C-146): 앞 칸 일부터
		return PROLOGUE_LOCK_LINE
	if fang_too_early() and to == FANG_SITE:  # 새 이야기 (C-228)
		return TOO_EARLY_LINE
	if west_only and to == FANG_SITE and (bram_id == "" or not party_ids.has(bram_id)):  # 서장: 송곳니 굴은 하겐과 함께
		return "하겐 없이는 못 이깁니다 — 출발 준비에서 넣으세요"
	if not ring_open(to):
		return ring_line(to)
	if not site_visible(to):
		return "안개 너머 — 가 본 자리 옆까지만 보임"
	if step_minutes(to) < 0 and two_step_mid(to) != "":  # 마차 두 칸 (C-112 ③)
		return ""
	if step_minutes(to) < 0:
		var roads: Array[Dictionary] = _roads_between(site, to)
		if roads.is_empty():
			return "먼 자리 — 누르면 길을 따라 감"
		return "문지기가 길을 막고 있다 — 쓰러뜨려야 지나갈 수 있다"
	return ""  # 해 뜨기 전에 못 돌아와도 갈 수 있음 (C-306): 화면이 late_note로 벌을 알림


## 거기까지 갔다 오면 해 뜬 뒤인가 (C-306): 성에 닿는 분 (밤 시작부터). 해 뜨기 전이면 -1. go · back이 없으면 옆 칸 기준
func late_home_at(to: String, go: int = -1, back: int = -1) -> int:
	if int((_home_paths().dist as Dictionary).get(to, -1)) == 0:
		return -1
	if go < 0:
		go = step_minutes(to) if step_minutes(to) >= 0 else two_step_minutes(to)
	if back < 0:
		back = home_after(to)
	if go < 0 or back < 0:
		return -1
	var at: int = minutes + go + back
	return at if at > night_length else -1


## 해 뜬 뒤 돌아오면 잃는 전리품 비율 (0 = 제때). at = 성에 닿는 분, 없으면 지금
func dawn_loss(at: int = -1) -> float:
	if at < 0:
		at = minutes
	if at < night_length:
		return 0.0
	return minf(rules.dawn_loss_ratio + floorf(float(at - night_length) / rules.dawn_loss_step_minutes) * rules.dawn_loss_step, rules.dawn_loss_max)


## 경고 한 줄: 「07:10에야 돌아옵니다 · 전리품 −50% · 햇빛에 HP −80%」
func late_note(at: int) -> String:
	var burn: int = mini(_sun_ticks_at(at) * rules.sun_damage_pct, 100)
	return "성에 %s 도착 · 전리품 −%d%%%s" % [clock_text(at), roundi(dawn_loss(at) * 100), " · 햇빛에 영주 HP −%d%%" % burn if burn > 0 else ""]


## 마차 두 칸 (C-112 ③): 마구간이 있으면 이웃의 이웃으로 한 번에. 가운데 칸은 그냥 지나감 (핀 · 작은 일 · 움직이는 핀 없음).
## 시간 = 두 길을 더한 것. 지하 묘소 (층 차례)는 두 칸으로 못 감. 가장 빠른 가운데 칸, 없으면 ""
func two_step_mid(to: String) -> String:
	if not wagon or to == site or step_minutes(to) >= 0 or map.site(to).has("depth") or map.site(site).has("depth"):
		return ""
	var best: String = ""
	var best_m: int = -1
	for road in map.roads:
		var mid: String = road.b if road.a == site else (road.a if road.b == site else "")
		if mid == "" or mid == to or map.site(mid).has("depth"):
			continue
		var m: int = _two_step_total(mid, to)
		if m >= 0 and (best_m < 0 or m < best_m):
			best = mid
			best_m = m
	return best


func two_step_minutes(to: String) -> int:
	var mid: String = two_step_mid(to)
	return _two_step_total(mid, to) if mid != "" else -1


func _two_step_total(mid: String, to: String) -> int:
	var first: int = -1
	var second: int = -1
	for road in _roads_between(site, mid):
		if road_open(road) and (first < 0 or int(road.minutes) < first):
			first = int(road.minutes)
	for road in _roads_between(mid, to):
		if road_open(road) and (second < 0 or int(road.minutes) < second):
			second = int(road.minutes)
	if first < 0 or second < 0:
		return -1
	var total: int = _road_cost(site, mid, first) + _road_cost(mid, to, second)
	return _scaled(maxi(ceili(total * (1.0 - wagon_cut) - 0.001), 1) if wagon_cut > 0.0 and total > 0 else total)


## 마차로 갈 수 있는 두 칸 자리 (화면: 밝게)
func wagon_targets() -> Array[String]:
	var list: Array[String] = []
	if not wagon:
		return list
	var near: Array[String] = []
	for road in map.roads:
		var mid: String = road.b if road.a == site else (road.a if road.b == site else "")
		if mid != "" and not near.has(mid):
			near.append(mid)
	for mid in near:
		for road in map.roads:
			var id: String = road.b if road.a == mid else (road.a if road.b == mid else "")
			if id != "" and id != site and not near.has(id) and not list.has(id) and can_move(id):
				list.append(id)
	return list


func _roads_between(a: String, b: String) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for road in map.roads:
		if (road.a == a and road.b == b) or (road.a == b and road.b == a):
			list.append(road)
	return list


## 지금 자리에서 길 하나로 바로 가는 시간. 이 밤 지나온 길이면 절반, 사냥 연쇄가 이어지는 칸이면 0분 (C-118). 이웃이 아니거나 막혔으면 -1
func step_minutes(to: String) -> int:
	var best: int = -1
	for road in _roads_between(site, to):
		if road_open(road) and (best < 0 or int(road.minutes) < best):
			best = int(road.minutes)
	if best < 0:
		return -1
	return _scaled(_road_cost(site, to, best))


func _scaled(total: int) -> int:
	if move_mult != 1.0 and total > 0:
		total = maxi(ceili(total * move_mult), 1)
	return total


## 도착하면 곧장 전투가 되는 핀인가 (첫 전투가 남은 전투 핀). 전투 앞 연출 핀 (C-167 몰린 사냥꾼)도 도착 즉시
func fights_on_arrival(pin: Dictionary) -> bool:
	if pin.is_empty() or not is_battle_pin(pin) or int(pin.get("index", 0)) != 0 or bool(pin.get("freed", false)):
		return false
	if pin.has("intro"):
		return true
	if pin.has("hidden_reward") and hidden_lock_reason(String(pin.hidden_reward)) != "":  # 숨은 자리: 여는 조건이 안 맞으면 핀 창 한 줄 (C-176)
		return false
	if String(pin.kind) == "core" or pin.has("story"):  # 결전 · 글 핀 (서브 퀘스트 · 옛 저장의 몰린 사냥꾼)은 확인하고 시작
		return false
	return String(pin.kind) != "boss" or strong_lock_reason(pin_site(pin)) == ""


## 밤에 버는 영지 피의 비율 (C-321, 규칙 night_blood_mult). blood_override: 테스트가 비율을 고정할 때 (null = 규칙 그대로)
static var blood_override: Variant = null
## 이 밤에 번 피의 합 (비율을 곱하기 전). 전리품의 피 = 이것 × 비율을 반올림한 값. 중단 저장에 들어감
var blood_full: float = 0.0


static func blood_share(p_rules: FieldRules = null) -> float:
	if blood_override != null:
		return float(blood_override)
	var r: FieldRules = p_rules if p_rules != null else load("res://data/field/rules.tres") as FieldRules
	return r.night_blood_mult if r != null else 0.0


## 지금 피 amount (비율 전)를 얻으면 실제로 받는 양. 한 번에 받는 것은 최소 1
func blood_gain(amount: int) -> int:
	var share: float = blood_share(rules)
	return maxi(BattleOutcome.blood_step(blood_full, amount, share), 1) if amount > 0 and share > 0.0 else 0


## 전투가 남긴 셈을 붙임 (NightToll)
func take_toll(toll: NightToll) -> void:
	suspicion += toll.suspicion
	if toll.loot != null:
		loot = toll.loot
	if toll.blood_full >= 0.0:
		blood_full = toll.blood_full
	if toll.said != "":
		message.emit(toll.said)


## 한 번에 받는 피 (나그네 · 글 이벤트 · 호송대 · 송곳니 · 숨은 자리). 실제로 받은 양
func gain_blood(amount: int) -> int:
	var gain: int = blood_gain(amount)
	if gain > 0:
		site_work.add_loot("blood", gain, amount)
	return gain


## 나그네에게서 직접 마신 피: 밤 피 비율 (C-321)을 곱하지 않고 적힌 만큼 다 받음. 뒤에 얻는 피의 셈이 어긋나지 않게 비율 전 양으로도 쌓음
func gain_drink(amount: int) -> int:
	site_work.add_loot("blood", amount, roundi(amount / blood_share(rules)))
	return amount


## 파티에 그 능력이 있나: 그 유닛 또는 그 직업의 모험가
func in_party(unit_id: String) -> bool:
	return party_ids.any(func(id: String) -> bool: return id == unit_id or Units.template_of(id) == unit_id)  # 모험가는 직업 틀로 (전사 = 볼크의 능력, C-099)


## 이 길로 갈 수 있나 (C-117): 문지기 (17칸)를 쓰러뜨리기 전엔 그 영지 안쪽 (18칸부터 · 거기 붙은 가지)으로 들어가는 길이 모두 막힘.
## 다른 영지에서 안쪽 4띠로 이어지는 길도 같이 막음 (문지기를 돌아갈 수 없게). 숨은 길 (C-176)은 숨은 칸이 드러나야
func road_open(road: Dictionary) -> bool:
	if ringed and not (ring_open(String(road.a)) and ring_open(String(road.b))):
		return false
	if String(road.get("kind", "")) == "hidden" and not (hidden_shown(String(road.a)) and hidden_shown(String(road.b))):
		return false
	var inner_a: String = _inner_realm(String(road.a))
	var inner_b: String = _inner_realm(String(road.b))
	if inner_a == inner_b:
		return true
	return (inner_a == "" or gate_cleared(inner_a)) and (inner_b == "" or gate_cleared(inner_b))


## 문지기 안쪽 자리면 그 영지 ("" = 바깥)
func _inner_realm(site_id: String) -> String:
	var s: Dictionary = map.site(site_id)
	var realm: String = String(s.get("realm", ""))
	if _gate_k.is_empty():
		for gate_id in map.sites_by_role("gate"):
			_gate_k[String(map.site(gate_id).realm)] = int(map.site(gate_id).trunk_k)
	return realm if realm != "" and int(s.get("near_k", 0)) > int(_gate_k.get(realm, 999)) else ""


## 그 영지의 문지기를 쓰러뜨렸나 (1막 동안)
func gate_cleared(realm: String) -> bool:
	return flags.has(Flags.GATE + realm)


func clear_gate(realm: String) -> void:
	flags[Flags.GATE + realm] = true
	path_cache.clear()
	home_cache.clear()
	message.emit("문지기가 쓰러졌다. %s 안쪽 길이 열렸다." % String(((NightMapData.REALMS as Dictionary).get(realm, {}) as Dictionary).get("short", "")))
	note_familiar(realm, 3)


# ── 익숙해진 땅 (C-163): 영지 × 띠마다 [자동] ──────────

## 띠 이름 (1 들머리 · 2 바깥 · 3 깊은 곳 · 4 내성)
const BAND_NAMES: Array[String] = ["성", "들머리", "바깥", "깊은 곳", "내성"]
## 늘 수동인 전투 (강한 몹 · 결전 · 서장 전투 · 교단의 진격)의 [자동] 툴팁
const AUTO_LOCK_HARD: String = "이 싸움은 직접 하셔야 합니다"
const INSTANT_LABEL: String = "싸우지 않고 이기기"
## 위험도 해골 위 단계 (C-266): 승률 어림이 가장 낮은 기준 (40%) 아래
const DANGER_LEVEL: int = 4
const DANGER_TEXT: String = "위험"
## 익숙해진 띠를 연 순간 (화면이 받아 세바스 first_familiar를 띄우고 비움, 저장 안 함)
var familiar_pending: String = ""
## 설정 「약한 전투는 묻지 않고 즉결」 (화면이 GameState.instant_no_ask로 넣음, 저장 안 함)
var instant_no_ask: bool = false
## 보물에 닿으면 바로 열지 않고 손으로 여나 (화면이 켬, 저장 안 함). 끄면 예전처럼 바로 받음: 자동 진행 · 테스트
var hands_on: bool = false
const INSTANT_ASK_LINE: String = "눈앞의 무리부터 — 직접 싸울지, 싸우지 않고 이길지 고르세요"
## 꼭 골라야 하는 글 이벤트 (교회 순찰대, C-310) 앞에서 떠나려 할 때 · 자동 이동이 그 칸에서 멈출 때 · 「숨는다」가 해를 넘길 때 (글은 가안)
const CHOICE_ASK_LINE: String = "순찰대가 코앞입니다. 숨을지, 싸울지 먼저 고르세요"
const CHOICE_MET_LINE: String = "%s와 마주쳤다"
const CHOICE_DAWN_NOTE: String = "숨었다 돌아가면 해가 뜹니다"
## 영지 → 띠 2의 열쇠 거점 (그 띠 마지막 거점)
var _band_base: Dictionary = {}
## 영지 → 띠 1의 열쇠 (경계 강적 자리들)
var _band_elite: Dictionary = {}


## 자리의 띠 0 (성) · 1 ~ 4 (C-175: 성 둘레 원, 지도 데이터 band). 데이터에 없으면 붙은 줄기 칸으로 (rules.band_ends)
func band_of(site_id: String) -> int:
	var s: Dictionary = map.site(site_id)
	if s.is_empty() or String(s.get("kind", "")) == "castle":
		return 0
	if s.has("band"):
		return int(s.band)
	var k: int = int(s.get("trunk_k", 0)) if String(s.get("kind", "")) == "trunk" else int(s.get("near_k", 0))
	for i in rules.band_ends.size():
		if k <= rules.band_ends[i]:
			return i + 1
	return rules.band_ends.size() + 1


## 그 자리가 속한 영지 (대각선 포탈 거점은 길로 이어진 영지들)
func band_realms(site_id: String) -> Array[String]:
	var list: Array[String] = []
	var realm: String = site_realm(site_id)
	if realm != "":
		list.append(realm)
		return list
	for near in neighbor_list(site_id):
		var r: String = site_realm(String(near))
		if r != "" and not list.has(r):
			list.append(r)
	return list


## 그 영지 그 띠가 익숙한가 (열쇠를 넘었나): 1 경계 강적 처치 · 2 바깥 거점 열기 · 3 문지기 처치 · 4 없음
func band_familiar(realm: String, band: int) -> bool:
	match band:
		0:
			return true
		1:
			if not _band_elite.has(realm):
				_band_elite[realm] = map.sites_by_role("elite", realm)
			return (_band_elite[realm] as Array).any(func(id: String) -> bool: return flags.has(Flags.SLAIN + id))
		2:
			var base: String = _band_key_base(realm)
			return base != "" and flags.has(Flags.BASE_OPEN + base)
		3:
			return gate_cleared(realm)
	return false


## 익숙해진 땅인가 (C-163 · C-175 띠): 성은 늘, 대각선 포탈 거점은 이어진 영지 중 한쪽이라도
func familiar(site_id: String) -> bool:
	var band: int = band_of(site_id)
	if band == 0:
		return true
	return band_realms(site_id).any(func(r: String) -> bool: return band_familiar(r, band))


## 띠 2 열쇠 = 그 영지 줄기에서 띠 2 안의 마지막 포탈 거점 (14칸)
func _band_key_base(realm: String) -> String:
	if _band_base.has(realm):
		return String(_band_base[realm])
	var best: String = ""
	var best_k: int = -1
	for id in map.sites_by_role("base", realm):
		var k: int = int(map.site(id).get("trunk_k", 0))
		if site_kind(id) == "trunk" and band_of(id) == 2 and k > best_k:
			best = id
			best_k = k
	_band_base[realm] = best
	return best


## 익숙하지 않은 땅의 [자동] 툴팁 (열쇠 이름). 익숙하면 ""
func familiar_key_text(site_id: String) -> String:
	if familiar(site_id):
		return ""
	var band: int = band_of(site_id)
	var realms: Array[String] = band_realms(site_id)
	if band > rules.band_ends.size() or realms.is_empty():
		return AUTO_LOCK_HARD
	var realm: String = realms[0]
	var key: String = ""
	match band:
		1:
			var ids: Array[String] = map.sites_by_role("elite", realm)
			key = String(((map.strong as Dictionary).get(ids[0], {}) as Dictionary).get("name", "강적")) if not ids.is_empty() else "강적"
		2:
			key = "바깥 거점"
		3:
			var gates: Array[String] = map.sites_by_role("gate", realm)
			key = String(((map.strong as Dictionary).get(gates[0], {}) as Dictionary).get("name", "문지기")) if not gates.is_empty() else "문지기"
	return "처음 걷는 땅 — %s 넘으면 이 땅의 사냥은 맡길 수 있습니다" % BattleTypes.josa(key, "을", "를")


## 이 핀 전투의 [자동] 잠금 이유 ("" = 켤 수 있음): 강한 몹 · 결전 · 서장 전투 · 익숙하지 않은 땅
func auto_lock_text(pin: Dictionary, lesson: int = 0) -> String:
	if String(pin.get("kind", "")) in ["boss", "core", "land_guard", "land_lord", "land_raid", "fortress"] or lesson != 0 or pin.has("oath_rescue"):
		return AUTO_LOCK_HARD
	return familiar_key_text(pin_site(pin))


## 열쇠를 넘음 → 알림 한 줄 + 화면이 세바스 first_familiar (처음 한 번)
func note_familiar(realm: String, band: int) -> void:
	var text: String = "%s %s — 익숙해진 땅. [자동]을 쓸 수 있습니다." % [String(((NightMapData.REALMS as Dictionary).get(realm, {}) as Dictionary).get("short", realm)), BAND_NAMES[band]]
	familiar_pending = text
	message.emit(text)


## 싸우지 않고 이길 수 있나 (즉결 C-163 · C-266): 해골 0이면 어느 땅이든 (강한 몹 · 결전 · 서장 · 손님 · 안내 전투 · 연출 · 글은 아님). 털기 정예 굴림은 누른 뒤
func can_instant(pin: Dictionary) -> bool:
	if pin.is_empty() or not is_battle_pin(pin) or String(pin.get("kind", "")) in ["boss", "core"] or west_only or in_tutorial():
		return false
	if pin.has("guest") or pin.has("intro") or pin.has("story") or pin.has("hidden_reward") or bool(pin.get("freed", false)) or pin.has("dark_stage") or pin.has("oath_rescue"):
		return false
	var index: int = int(pin.get("index", 0))
	var lessons: Array = pin.get("lessons", [])
	if index < lessons.size() and int(lessons[index]) != 0:
		return false
	return fight.danger(pin) == 0


## 싸우기 전에 묻는 무리인가 (C-266): 위험 단계. 서장 · 안내 전투는 꼭 지나야 하니 안 물음
func warns(pin: Dictionary) -> bool:
	return not west_only and not in_tutorial() and fight.danger(pin) >= DANGER_LEVEL


## 해골 글: "" · ☠ · ☠☠ · ☠☠☠ · 위험
static func danger_text(level: int) -> String:
	return "☠☠☠ " + DANGER_TEXT if level >= DANGER_LEVEL else "☠".repeat(level)


## 도착한 무리 앞에서 [싸운다] / [즉결]을 고르는 중 (도망 없음: 그동안 못 떠남)
func instant_asking() -> bool:
	return bool(pin_here().get("instant_ask", false)) and not returned


## 꼭 골라야 하는 글 이벤트 (must_choose, C-310) 앞: 하나를 고를 때까지 못 떠남. 핀에서 바로 셈 (저장 형식은 그대로 · 핀이 끝나면 저절로 풀림)
func choice_asking() -> bool:
	if returned or is_waiting_battle():
		return false
	return pin_here().has("village_after") or pin_here().has("road_after") or pin_here().has("land_after") or must_choose_event(pin_here()) != null  # 부탁 전투 뒤 고르기 (C-322)도


## 고르기 전에 떠나려 할 때 한 줄
func choice_line() -> String:
	return "여기서 어떻게 할지 먼저 고르세요" if pin_here().has("village_after") or pin_here().has("road_after") or pin_here().has("land_after") else CHOICE_ASK_LINE


## 그 핀이 꼭 골라야 하는 글 이벤트면 그 이벤트, 아니면 null
func must_choose_event(pin: Dictionary) -> NightEventData:
	if pin.is_empty() or not pin.has("event") or not String(pin.get("kind", "")) in ["traveler", "event", "lost", "grave", "trap", "side"]:
		return null
	var ev: NightEventData = site_work.event(String(pin.event))
	return ev if ev != null and ev.must_choose else null


## from에서 모든 자리까지 가장 빠른 길 (열린 길만): {dist: {자리: 분}, came: {자리: 앞 자리}}. 길이 성긴 지도라 줄 세워 퍼뜨림
func _paths(from: String) -> Dictionary:
	if path_cache.has(from):
		return path_cache[from]
	if not path_cache.has("#links"):
		var links: Dictionary = {}  # 자리 → [[이웃, 분]]
		for road in map.roads:
			if road_open(road):
				for pair: Array in [[String(road.a), String(road.b)], [String(road.b), String(road.a)]]:
					if not links.has(pair[0]):
						links[pair[0]] = []
					(links[pair[0]] as Array).append([pair[1], int(road.minutes)])
		path_cache["#links"] = links
	var all_links: Dictionary = path_cache["#links"]
	var dist: Dictionary = {from: 0}
	var came: Dictionary = {}
	var queue: Array[String] = [from]
	var head: int = 0
	while head < queue.size():
		var cur: String = queue[head]
		head += 1
		for link: Array in all_links.get(cur, []):
			var cost: int = int(dist[cur]) + int(link[1])
			if not dist.has(link[0]) or cost < int(dist[link[0]]):
				dist[link[0]] = cost
				came[link[0]] = cur
				queue.append(link[0])
	var found: Dictionary = {"dist": dist, "came": came}
	path_cache[from] = found
	return found


## 가장 빠른 길 {minutes, path: [자리…]} (처음 가는 길 기준). 못 가면 minutes = -1
func route(from: String, to: String) -> Dictionary:
	var found: Dictionary = _paths(from)
	if not (found.dist as Dictionary).has(to):
		return {"minutes": -1, "path": []}
	var path: Array[String] = [to]
	while path[0] != from:
		path.push_front(String(found.came[path[0]]))
	return {"minutes": _scaled(int(found.dist[to])), "path": path}


## 지금 자리에서 그 자리까지 이동 시간: 이웃이면 길 하나, 아니면 가장 빠른 길 (범위 원 · 살펴보기용). 못 가면 -1
func travel_minutes(to: String) -> int:
	var step: int = step_minutes(to)
	return step if step >= 0 else int(route(site, to).minutes)


func can_move(to: String) -> bool:
	return not returned and not is_waiting_battle() and not finale_fighting() and to != site and move_block_reason(to) == ""


## 지금 자리의 길 이웃 중 지금 갈 수 있는 곳 (화면: 밝게)
func movable_neighbors() -> Array[String]:
	var list: Array[String] = []
	for road in map.roads:
		var other: String = road.b if road.a == site else (road.a if road.b == site else "")
		if other != "" and not list.has(other) and can_move(other):
			list.append(other)
	return list


## 밤을 끝낼 곳 (성 · 열린 거점)까지 가장 빠른 시간 (field-play.md 3장 「성까지 n시간」)
func home_minutes() -> int:
	return home_from(site)


## 지금 바로 성으로 가면 06:00을 넘기나 (화면의 「성까지」가 빨강)
func home_late() -> bool:
	return minutes + home_minutes() > night_length


## 지도 위 핀 (끝낸 핀은 빼고)
func pin_at(site_id: String) -> Dictionary:
	var pin: Dictionary = pins.get(site_id, {})
	return {} if pin.is_empty() or pin.get("done", false) else pin


func pin_here() -> Dictionary:
	return pin_at(site)


## 전투 핀인가. 잔가지 끝은 지키는 적이 남아 있을 때만
func is_battle_pin(pin: Dictionary) -> bool:
	var kind: String = String(pin.get("kind", ""))
	return BATTLE_KINDS.has(kind) or ((TWIG_KINDS.has(kind) or kind == "clue") and int(pin.get("index", 0)) < (pin.get("battles", []) as Array).size())


## 세바스가 낮에 손을 써 둔 싸움 자리면 그 한 줄 (핀의 종 표시 · 설명 · 전투 앞 한마디가 같이 씀)
func errand_note(site_id: String) -> String:
	return ErrandEffects.site_note(flags, site_id) if is_battle_pin(pin_at(site_id)) else ""


## 마우스 상자 줄들 (C-116): 「이름 · 종류 ☠」 · 「n분 → 도착 시각」 (또는 못 가는 이유) · 잠김 · 피 냄새로 본 피 양
func hover_lines(site_id: String) -> PackedStringArray:
	var lines: PackedStringArray = []
	var s: Dictionary = map.site(site_id)
	if s.is_empty():
		return lines
	var pin: Dictionary = pin_at(site_id)
	var head: String = String(s.get("name", site_id))
	if not pin.is_empty():
		head += " · " + String(pin.get("title", KIND_NAMES.get(pin.kind, pin.kind)))
		if is_battle_pin(pin) and fight.danger(pin) > 0:
			head += " " + danger_text(fight.danger(pin))
	elif spent_site(site_id):
		head += " · " + SPENT_LINE
	elif bool(Dictionary(pins.get(site_id, {})).get("done", false)):
		head += " · 끝낸 곳"
	lines.append(head)
	if site_id == site:
		lines.append("지금 자리")
	elif can_move(site_id):
		var m: int = step_minutes(site_id) if step_minutes(site_id) >= 0 else two_step_minutes(site_id)
		lines.append("%s → %s 도착" % [duration_text(m), clock_text(minutes + m)])
		if late_home_at(site_id) >= 0:
			lines.append("🌅 %s: %s" % [reach_line(site_id), late_note(late_home_at(site_id))])
	else:
		var far: Dictionary = auto_route(site_id) if move_block_reason(site_id).begins_with("먼 자리") else {}  # 먼 칸 = 자동 이동 (C-174)
		if int(far.get("minutes", -1)) >= 0:
			lines.append("%d칸 · %s → %s 도착" % [(far.path as Array).size() - 1, duration_text(int(far.minutes)), clock_text(minutes + int(far.minutes))])
			if bool(far.late):
				lines.append("🌅 해 뜨기 전에 못 돌아옵니다" + (": " + late_note(minutes + int(far.minutes) + int(far.back)) if int(far.back) >= 0 else ""))
			if first_way_text(site_id) != "":
				lines.append("처음 가는 길 — 안 가 본 칸을 지남")
		else:
			var first: String = first_way_text(site_id)  # 안개 때문이면 먼저 누를 옆 칸을 알림
			lines.append(first if first != "" else ("가 본 자리로 이어진 길이 없다" if not far.is_empty() or move_block_reason(site_id).begins_with("먼 자리") else move_block_reason(site_id)))
	var lock: String = strong_lock_reason(site_id) if not pin.is_empty() and String(pin.kind) in ["boss", "core"] else ""
	if lock != "":
		lines.append("잠김 — " + lock)
	if not pin_magic(site_id).is_empty():
		lines.append(magic_line(site_id))
	if recruit_points.has(site_id) and not pin.has("oath_rescue"):
		lines.append("함께할 사람이 있다")
	return lines


## 이 핀에서 나올 수 있는 마법 재료 (C-169 핀 창 재료 아이콘, 숫자 없이): 묘소 = 영혼 재 · 갱도 = 마석 원석 · 드워프 칸 전투 = 룬 돌 ·
## 남은 전투의 적 (magic_kill) · 상단 행렬 · 도적 금고 = 연금 기름. 연구 재료 4는 쓰지 않음
func pin_magic(site_id: String) -> Array[String]:
	var list: Array[String] = []
	var pin: Dictionary = pin_at(site_id)
	var s: Dictionary = map.site(site_id)
	if pin.is_empty() or s.is_empty():
		return list
	var add: Callable = func(id: String) -> void:
		if not list.has(id):
			list.append(id)
	var battle: bool = is_battle_pin(pin)
	if battle and s.has("depth"):
		add.call("soul_ash")
	if bool(s.get("ore", false)) or bool(s.get("crystal", false)):
		add.call(ActGoods.mat("mana_ore"))
	if battle and bool(s.get("dwarf", false)):
		add.call("rune_stone")
	if battle:
		var kill: Dictionary = {}
		for entry in ActGoods.text(rules.magic_kill).split("|", false):
			kill[entry.get_slice(":", 0)] = entry.get_slice(":", 1)
		var battles: Array = pin.get("battles", [])
		for i in range(int(pin.get("index", 0)), battles.size()):
			for id in String(battles[i]).split("|", false):
				if kill.has(id):
					add.call(String(kill[id]))
	if String(pin.kind) == "caravan" or String(pin.kind) == "bandit":
		add.call(ActGoods.mat("alch_oil"))
	return list


## 핀 창 재료 줄 (C-169): 「◆ 영혼 재 · ◆ 마석 원석」 (아이콘 자리, 숫자 없음)
func magic_line(site_id: String) -> String:
	return "재료: " + " · ".join(pin_magic(site_id).map(func(id: String) -> String: return "◆ " + Goods.title(id)))


## 끝난 칸 (spent_site, C-306)에 올렸을 때 한 줄
const SPENT_LINE: String = "끝낸 곳 · 지나갈 수만 있음"


## 핀 툴팁 줄들: 종류 · 위험도 · 보상 · 이동 시간 · (리라) 적 구성
func pin_tooltip(site_id: String) -> String:
	var pin: Dictionary = pin_at(site_id)
	var s: Dictionary = map.site(site_id)
	var lines: PackedStringArray = [String(s.get("name", site_id))]
	if not pin.is_empty():
		lines.append(String(pin.get("title", KIND_NAMES.get(pin.kind, pin.kind))) + ("  " + danger_text(fight.danger(pin)) if is_battle_pin(pin) and fight.danger(pin) > 0 else ""))
		var lock: String = strong_lock_reason(site_id) if String(pin.kind) in ["boss", "core"] else ""
		if lock != "":
			lines.append("잠김 — " + lock)
		elif String(pin.kind) == "core":
			lines.append("들어가면 결전 (두 판: 성벽과 안뜰 → 영주 · 돌아갈 수 없음)")
		elif String(pin.kind) == "boss":
			lines.append("열림 — 아무 밤에나 도전 (도착하면 바로 전투)")
		if String(pin.kind) == "boss" and BloodReturn.text(site_id, "before") != "":
			lines.append(BloodReturn.text(site_id, "before"))
		elif is_battle_pin(pin):
			lines.append("싸우지 않고 이길 수 있는 약한 무리" if can_instant(pin) else "도착하면 바로 전투")
		if errand_note(site_id) != "":
			lines.append(errand_note(site_id))
		if pin.has("lane") and not bool((pin.lane as Dictionary).get("taken", false)):
			lines.append("오늘 밤의 옆길 — %s · 경험 +%d 「%s」" % [String(pin.lane.text), (load(NightMapLogic.LANES_PATH) as SidePathTable).exp_bonus, String(pin.lane.why)])
		var hint: String = _reward_hint(pin)
		if hint != "":
			lines.append("보상: " + hint)
		if not pin_magic(site_id).is_empty():
			lines.append(magic_line(site_id))
		if String(pin.kind) in ["scout", "depot", "workshop", "dwarf_quest"] or (String(pin.kind) == "abduct" and village_dwarf(site_id)):  # 드워프 호감 (C-099)
			lines.append("드워프 호감 %d%s" % [favor_now(), "" if String(pin.kind) in ["scout", "dwarf_quest"] else " → %d (약탈)" % clampi(favor_now() + rules.favor_loot, 0, 100)])
	elif String(s.get("role", "")) == "castle":
		lines.append("성 — 지나갈 수 있음 · [귀환]을 누르면 밤이 끝남")
	elif spent_site(site_id):
		lines.append(SPENT_LINE)
		if site_id == baron_site():  # C-332: 끝난 칸의 깃발은 지나가는 중 (전투 없음)
			lines.append("남작군 깃발이 지나는 중 — 여기서는 싸우지 않음. 오늘 밤 땅을 넓히면 멈춥니다")
	var role_note: String = role_note(site_id)
	if role_note != "":
		lines.append(role_note)
	if site_id != site:
		var m: int = travel_minutes(site_id)
		lines.append("이동 %s%s" % [duration_text(m) if m >= 0 else "길 없음", (" (지나온 길)" if walked.has(road_key(site, site_id)) else "")])
		var why: String = move_block_reason(site_id)
		if why.begins_with("먼 자리") and first_way_text(site_id) != "":  # 가 본 길이 없는 먼 자리: 미리보기 대신 먼저 누를 옆 칸
			why = first_way_text(site_id)
		if why != "":
			lines.append(why)
		elif late_home_at(site_id) >= 0:  # C-306: 막지 않고 늦는 시각 · 벌만
			lines.append("🌅 %s: %s" % [reach_line(site_id), late_note(late_home_at(site_id))])
	if site_realm(site_id) != "":
		lines.append("%s · %s" % [String(NightMapData.REALMS[site_realm(site_id)].name), kind_text(site_id)])
	var note: String = site_rule_note(site_id)
	if note != "":
		lines.append(note)
	return "\n".join(lines)


## 자리 종류 한 줄: 줄기 n칸 · 가지 · 잔가지 (n칸 길이)
func kind_text(site_id: String) -> String:
	var s: Dictionary = map.site(site_id)
	match String(s.get("kind", "")):
		"trunk":
			return "줄기 %d칸" % int(s.trunk_k)
		"branch":
			return "가지"
		"twig":
			return "잔가지 (%d칸 길이%s)" % [int(s.twig_depth), " · 끝" if bool(s.get("twig_end", false)) else ""]
		"cross":
			return "대각선 포탈 (두 영지 사이)"
		"hidden":
			return "숨은 자리"
	return ""


## 역할 자리 한 줄 (C-117): 포탈 거점 · 경계 강적 · 문지기 · 핵심부
func role_note(site_id: String) -> String:
	var s: Dictionary = map.site(site_id)
	var hid: String = hidden_id_of(site_id)
	if hid != "":  # 숨은 자리 (C-176)
		if flags.has(Flags.CLEARED + hid):
			return "%s — 이미 깼다" % String(HIDDEN[hid].name)
		var lock: String = hidden_lock_reason(hid)
		return "%s — %s" % [String(HIDDEN[hid].name), lock if lock != "" else "지키는 무리가 있다"]
	match String(s.get("role", "")):
		"base":
			if base_open(site_id):
				return "포탈 거점 (열림) — 갈림길에서 여기로 출전 · 여기서 밤을 끝낼 수 있음"
			if gate_broken_here(site_id):
				return "포탈 거점 (꺼짐) — 영지에서 성의 포탈을 고치면 이을 수 있음"
			if can_link(site_id) or village_id(site_id) != "":  # C-335
				return "포탈 거점 (꺼짐) — %s" % (("적대 마을이라 이을 수 없음" if village_hostile(site_id) else "잠시 닫힘") if not can_link(site_id) else ("마을에 들어가 포탈을 누르면 성과 이어짐" if village_id(site_id) != "" else "포탈이 빛나고 있음. 가서 누르면 성과 이어짐"))
			return "포탈 거점 (닫힘) — 걸어서 닿아 마을 일 (%s)을 풀면 열림" % base_task_text(site_id)
		"elite":
			return "강적 — 쓰러뜨렸다" if flags.has(Flags.SLAIN + site_id) else "강적의 자리"
		"gate":
			return "문지기 — 쓰러뜨렸다 (안쪽 길 열림)" if gate_cleared(String(s.realm)) else "문지기의 자리 — 쓰러뜨려야 안쪽으로 지나갈 수 있음"
		"core":
			return "핵심부 — %s의 자리 (%s)" % [String(((map.finale as Dictionary).get(String(s.realm), {}) as Dictionary).get("lord", "이 영지 주인")), "여기서 이기면 1막 끝" if String(s.realm) == ACT1_FINALE_REALM else "2막에 열림"]
	return ""


## 거점 마을 일 이름 (자리의 task)
func base_task_text(site_id: String) -> String:
	if village_id(site_id) != "":
		return "마을 안에서 선물 · 의뢰%s" % (" · 놀이" if village_data(site_id).play != "" else "")
	match String(map.site(site_id).get("task", "")):
		"gift":
			return "선물"
		"fight":
			return "짧은 전투"
	return String(SmallVillageData.of(site_id).get("open", "의뢰"))  # 작은 마을 여덟 (C-322)


## 그 자리의 방향 규칙 한 줄 (C-097, 살펴보기): 큰길 · 지하 층 · 드워프 칸 · 갱도
func site_rule_note(site_id: String) -> String:
	var s: Dictionary = map.site(site_id)
	if bool(s.get("road", false)):
		return "큰길 — 싸우면 내일 의심 +%d · 금화 ×%s" % [rules.road_suspicion, str(rules.road_gold_mult)]
	if s.has("depth"):
		if blood_share(rules) <= 0.0:
			return "지하 %d층 (한 층씩만 오르내림)" % int(s.depth)
		return "지하 %d층 — 피 ×%s (한 층씩만 오르내림)" % [int(s.depth), str(snappedf(pow(rules.depth_blood_mult, int(s.depth) - 1), 0.01))]
	if bool(s.get("dwarf", false)):
		return "드워프 칸 — 싸우면 경보 +1 (지금 %d/%d)" % [alarm, rules.alarm_max]
	if bool(s.get("ore", false)):
		return "갱도 — 경보 없음 · 철광석 채집 ×%d" % rules.ore_gather_mult
	if site_realm(site_id) == "west":
		return "짙은 숲 — 바로 옆 칸까지만 보임"
	return ""


static func duration_text(m: int) -> String:
	if m < 60:
		return "%d분" % m
	return "%d시간%s" % [m / 60, " %d분" % (m % 60) if m % 60 != 0 else ""]


# ── 오늘 밤의 옆길 둘 (SidePathTable) ─────────────────────

const LANES_PATH: String = "res://data/field/side_paths.tres"
const LANE_KINDS: Array[String] = ["beast", "bandit", "patrol", "church", "ruin"]
## 알맞은 무리가 없는 영지에서는 이 빈 볼거리 하나를 무리로 바꿈
const LANE_SPARE: Array[String] = ["gather", "event", "treasure", "traveler"]


## 핀 종류 → 비율 묶음 (C-110 · C-117): 전투 (사냥) · 강적 · 글 이벤트 · 채집 · 보물. 그 밖 (샘 · 행상 · 정찰 …) = 특별
const FILL_KINDS: Dictionary = {"battle": ["beast", "bandit", "ruin", "church", "patrol"], "elite": ["elite"], "event": ["event", "traveler"], "gather": ["gather"], "treasure": ["treasure"]}


func load_events() -> Array[NightEventData]:
	var list: Array[NightEventData] = []
	for file_name in DirAccess.get_files_at(EVENT_DIR):
		var path: String = EVENT_DIR + file_name.trim_suffix(".remap")
		if path.ends_with(".tres"):
			list.append(load(path))
	return list


## 드워프 장소를 털 수 있나: 정찰 · 보급 창고 · 공방 모두 장소마다 한 번 (C-332). 마을 핀은 늘 있음 (C-112 ⑤)
func dwarf_site_ready(at: String, kind: String) -> bool:
	return kind == "abduct" or not spent_site(at)


## 그 자리의 종족 마을 id (마을 거점이 아니면 ""). 마을 id를 주면 그대로
func village_id(at: String) -> String:
	if VILLAGES.has(at):
		return at
	return String(map.site(at).get("village", ""))


## 종족 마을의 지도 자리 (없으면 "")
func village_site(vid: String) -> String:
	for s in map.sites:
		if String(s.get("village", "")) == vid:
			return String(s.id)
	return ""


## 종족 마을 (C-112 ⑤): 적대 = 습격했고 아직 점령 안 함. at = 자리 또는 마을 id
func village_hostile(at: String) -> bool:
	var vid: String = village_id(at)
	return flags.has(Flags.HOSTILE + vid) and not flags.has(Flags.OCCUPIED + vid)


func village_data(at: String) -> VillageData:
	var vid: String = village_id(at)
	return ActGoods.village(load(VILLAGES[vid])) if vid != "" else null


## 적대 마을을 털 수 있나 (한 번, C-332)
func village_raid_ready(at: String) -> bool:
	return not flags.has(Flags.RAIDED + village_id(at))


func village_dwarf(at: String) -> bool:
	var data: VillageData = village_data(at)
	return data != null and data.race == "dwarf"


func loot_text(loot_dict: Dictionary) -> String:
	var parts: PackedStringArray = []
	for key: String in loot_dict:
		parts.append("%s %d" % [item_name(key), int(loot_dict[key])])
	return " · ".join(parts)


## 마을 호감 (C-112 ⑤ · ⑥): 드워프는 드워프 호감, 다른 마을은 flags favor:<마을 id> (20에서 시작). at = 자리 또는 마을 id
func village_favor(at: String) -> int:
	if village_dwarf(at):
		return favor_now()
	return clampi(int(flags.get(Flags.FAVOR + village_id(at), 20)), 0, 100)


## deed = 마을 일 (선물 · 의뢰). 종족 마을의 포탈은 일과 상관없이 직접 누름 (C-335)
func village_favor_add(at: String, amount: int, why: String, deed: bool = false) -> void:
	var vid: String = village_id(at)
	if amount == 0 or vid == "":
		return
	if deed and amount > 0 and not village_hostile(vid):
		deed_base(village_site(vid))
	if village_dwarf(vid):
		add_favor(amount, why)
		return
	var before: int = village_favor(vid)
	flags[Flags.FAVOR + vid] = clampi(before + amount, 0, 100)
	message.emit("%s 호감 %d → %d — %s" % [village_data(vid).display_name, before, village_favor(vid), why])


## 싸움에 따라 마을 호감 (C-112 ⑥, 임시): 늑대인간 숲에서 싸우면 늑대인간 −5 · 교회 쪽과 싸우면 망령 +2 · 지하 묘소 망령을 잡으면 −2
func village_fight_favor(pin: Dictionary) -> void:
	if pin.has("village_quest") or String(pin.get("kind", "")) == "abduct":
		return
	var s: Dictionary = map.site(site)
	if String(s.get("zone", "")) == "west_deep":
		village_favor_add("wolf_village", rules.favor_were_fight, "늑대인간 숲에서 싸움")
	if String(pin.get("kind", "")) in ["church", "patrol"]:
		village_favor_add("wraith_abbey", rules.favor_church_fight, "교회와 싸움")
	if s.has("depth"):
		village_favor_add("wraith_abbey", rules.favor_crypt_fight, "지하 묘소의 망령")


## 지금 드워프 호감 (이 밤 바뀐 것까지)
func favor_now() -> int:
	return clampi(dwarf_favor + favor_gain, 0, 100)


## 드워프 호감 (C-099 8장)
func add_favor(amount: int, why: String) -> void:
	if amount == 0:
		return
	var before: int = favor_now()
	favor_gain += amount
	message.emit("드워프 호감 %d → %d — %s" % [before, favor_now(), why])


## 드워프 약탈이면 호감 −30 (보급 창고 · 마을 빼 오기 · 공방)
func loot_favor(pin: Dictionary) -> void:
	if String(pin.kind) == "abduct" and not village_dwarf(pin_site(pin)):
		return
	if String(pin.kind) in ["depot", "abduct", "workshop"]:
		add_favor(rules.favor_loot, "약탈 (%s)" % KIND_NAMES.get(pin.kind, ""))


## 남작군 ⚑가 선 자리 (C-134): 동 줄기 k칸 ("" = 없음)
func baron_site() -> String:
	return flag_site(map, baron)


static func flag_site(on: NightMapData, flag: Dictionary) -> String:
	var k: int = int(flag.get("k", 0))
	if k <= 0 or bool(flag.get("gone", false)):
		return ""
	for s in on.sites:
		if String(s.get("realm", "")) == "east" and String(s.get("kind", "")) == "trunk" and int(s.get("trunk_k", 0)) == k:
			return String(s.id)
	return ""


## 결전 「항복을 권한다」를 못 쓰는 이유 ("" = 됨). 동 (C-134): 남작군 ⚑가 출발 칸에 있을 때 (동 문지기를 잡으면 ⚑는 그 자리에서 멈춤) · 다른 영지: 분노 n 아래
func surrender_block(realm: String) -> String:
	if realm == "east":
		var base: int = int(baron.get("base", rules.baron_start_k))
		var k: int = int(baron.get("k", base))
		return "" if k >= base else "남작군 깃발이 출발 칸 (%d칸)에 있어야 함 (지금 %d칸)" % [base, k]
	return ""


# ── 강한 몹 · 흔적 · 결전 (C-119) ─────────────────────────

## 흔적 글 (영지 → 1 · 2 · 3번째)
static var CLUE_TEXT: Dictionary = GameText.dict("night_map_logic", "CLUE_TEXT")


## 강한 몹 · 핵심부가 잠겨 있으면 여는 조건 한 줄 ("" = 열림). 경계 강적은 늘 열림 · 문지기는 그 영지 흔적 clue_need · 핵심부는 문지기 처치
func strong_lock_reason(site_id: String) -> String:
	var realm: String = site_realm(site_id)
	if Act2Plan.duel_of(flags, realm) != "" and site_role(site_id) in ["gate", "core"]:  # 2막 결판
		return ""
	match site_role(site_id):
		"elite":  # 서쪽 잿빛 송곳니 (C-120): 튜토리얼 밤 동안은 흔적 셋을 따라가야 굴이 열림 (튜토리얼이 끝나면 늘 열림)
			if realm == "west" and fang_too_early() and tutorial_clue_count() >= TUTORIAL_CLUES.size():
				return TOO_EARLY_LINE
			if realm == "west" and (in_tutorial() or west_only) and tutorial_clue_count() < TUTORIAL_CLUES.size():
				return "흔적 %d/%d — 잿빛 털 · 큰 발자국 · 사냥꾼의 증언을 따라가면 굴이 열림" % [tutorial_clue_count(), TUTORIAL_CLUES.size()]
		"gate":
			var n: int = clue_count(realm)
			return "" if n >= rules.clue_need or (realm == ACT1_FINALE_REALM and flags.has(Flags.VARG_ROAD)) else "흔적 %d/%d — 이 영지 잔가지 끝에서 흔적을 찾으면 열림" % [n, rules.clue_need]
		"core":
			if realm != ACT1_FINALE_REALM:  # C-133: 1막 결전은 케일 남작령만, 서 · 남 · 북 핵심부는 1막 내내 잠김
				return "아직 이 땅의 주인과 싸울 때가 아니다. (2막)"
			return "" if gate_cleared(realm) else "문지기를 쓰러뜨려야 열림"
	return ""


## 지도 아이콘 상태: "slain" 쓰러뜨림 · "locked" 잠김 (회색) · "open" 열림 (빨강) · "" 강한 몹 자리가 아님
func strong_state(site_id: String) -> String:
	var role: String = site_role(site_id)
	if not role in ["elite", "gate", "core"]:
		return ""
	if flags.has(Flags.SLAIN + site_id) or (role == "core" and flags.has(Flags.ACT_WON)):
		return "slain"
	return "locked" if strong_lock_reason(site_id) != "" else "open"


## 서장 고정 핀 밤인가 (C-139 · C-143: 지도 tutorial 1밤)
func in_tutorial() -> bool:
	return map.tutorial.has(tutorial_step if tutorial_step > 0 else day)


## 서장의 송곳니 흔적 (C-139, 모두 1일 밤): ① 서 2칸 늑대 우두머리의 잿빛 털 · ② 서 3칸 큰 발자국 · ③ 서 4칸 하겐의 증언
const TUTORIAL_CLUES: Array[String] = [
	"우두머리의 목덜미에 낯선 잿빛 털이 엉겨 있다. 이 숲엔 더 큰 것이 산다.",
	"진흙에 찍힌 큰 발자국. 손바닥 둘을 합친 것보다 크다. 굴 쪽으로 이어진다.",
	"하겐이 아가씨 입가의 피를 본다. 「…당신, 사람이 아니군.」 미라벨: 「살려 준 값이야. 입을 다물어.」 하겐: 「개도, 동료도 저놈한테 다 잃었소. 사람이든 아니든, 놈을 잡는 쪽에 서겠소.」 🩸 하겐: 밤의 서약 — 하겐: 「…고맙소. 저 너머 굴이 놈의 집이오. 놈은 무리를 불러요. 혼자선 못 이겨요. …나도 그랬으니까.」 「…따라가겠소. 놈의 굴까지.」",  # C-166 서약 장면 (대사 가안 · writer)
]


## 새 이야기의 흔적 ③ (C-228): 서약은 바로 뒤의 장면에서 하므로 증언만
const OATH_CLUE: String = "브란: 「거미만 있는 숲이 아니야. 밤마다 저 안쪽에서 뭐가 울어. 거미들이 그때마다 숨더군.」"


## 서장 숨 고르기 (C-143): 구출 자리 (서 4칸)에서 한 번, +10분 · 영주 · 하겐 HP 가득 (기획 50% → 균형 때 100%, C-004)
const BREATH_SITE: String = "w_t4"
const BREATH_MINUTES: int = 10
const BREATH_PCT: int = 100


## 새 이야기 (C-228): 2일 낮 준비 (식당 · 창고) 전에는 송곳니 굴에 못 감. 숨 고르기 자리도 그때부터
const READY_FLAG: String = "opening:day2_ready"
const TOO_EARLY_LINE: String = "브란: 굶고는 못 싸워. 내일 든든히 먹고 가."
## 새 이야기: 1일 밤 귀환 (p_return1)을 끝낸 뒤에 나선 밤 — 북쪽 산길 (북 3칸)에 하겐 구출. 식당 · 창고 준비와 상관없음 (RunState가 밤을 만들 때 넣음)
const PACK_OPEN_FLAG: String = "opening:pack_open"


func fang_too_early() -> bool:
	return west_only and not flags.has(READY_FLAG)


## 숨 고르기를 할 수 있나: 서장 서쪽 밤 · 구출 자리 · 하겐 동행 · 송곳니 전 · 이 밤 아직 안 함 · 그 자리 전투가 남아 있지 않음
func breath_ready() -> bool:
	if pin_here().has("road_fire"):  # 카스의 교수대 앞 모닥불 (3일 밤)
		return not breath_used and not returned and not is_waiting_battle()
	if not west_only or fang_too_early() or breath_used or returned or site != BREATH_SITE or is_waiting_battle():
		return false
	if bram_id == "" or not party_ids.has(bram_id) or flags.has(Flags.SLAIN + FANG_SITE):
		return false
	var pin: Dictionary = pin_here()
	return pin.is_empty() or not is_battle_pin(pin) or int(pin.get("index", 0)) >= (pin.get("battles", []) as Array).size()


## 새 이야기 2일 밤 (C-269): 송곳니를 이기면 서 3칸에서 갈라지는 옆길 세 자리가 그 밤에 열림. 가도 되고 안 가도 됨
const SIDE_PATH: Dictionary = {"w_b0_1": {"kind": "beast", "title": "옆길의 늑대", "foes": "wolf|wolf|wolf"}, "w_b0_2": {"kind": "treasure", "title": "숨겨 둔 짐", "foes": ""},
	"w_b0_3": {"kind": "bandit", "title": "숲에 숨은 도적", "foes": "bandit|bandit_archer|bandit"}}


func side_open() -> bool:
	return west_only and flags.has(Flags.SLAIN + FANG_SITE)


func open_side_path() -> void:
	for at: String in SIDE_PATH:
		var pin: Dictionary = pins_maker.make_pin(String(SIDE_PATH[at].kind), at, [] as Array[NightEventData])
		pin.title = String(SIDE_PATH[at].title)
		pin.battles = (pin.battles as Array).map(func(_group: String) -> String: return String(SIDE_PATH[at].foes))
		pins[at] = pin
		flags[Flags.SHOWN + at] = true
	_vis_cache.clear()


func breath_pin(events: Array[NightEventData]) -> Dictionary:
	var rest: Dictionary = pins_maker.make_pin("breath", BREATH_SITE, events)
	rest.battles = []
	rest.title = "숨 고르기"
	return rest


func tutorial_clue_count() -> int:
	var n: int = 0
	for i in range(1, TUTORIAL_CLUES.size() + 1):
		if flags.has(Flags.CLUE + "west_tutorial:%d" % i):
			n += 1
	return n


## 그 영지에서 찾은 흔적 수
func clue_count(realm: String) -> int:
	var n: int = 0
	for i in range(1, rules.clue_need + 1):
		if flags.has(Flags.CLUE + "%s:%d" % [realm, i]):
			n += 1
	return n


## 다음 흔적이 있는 쪽 줄기 칸 (지도에 발자국): 문지기가 남아 있고 흔적이 모자란 영지마다 하나
func footprint_sites() -> Array[String]:
	var list: Array[String] = []
	for at: String in pins:  # 튜토리얼 송곳니 흔적 (C-120): 아직 안 얻은 흔적이 있는 핀 쪽 줄기 칸
		var p: Dictionary = pins[at]
		if p.has("tclue") and not bool(p.get("done", false)) and not flags.has(Flags.CLUE + "west_tutorial:%d" % int(p.tclue)) and site_realm(at) == "west":
			var k: int = int(map.site(at).get("near_k", 0))
			for s in map.sites:
				if String(s.get("realm", "")) == "west" and String(s.get("kind", "")) == "trunk" and int(s.get("trunk_k", 0)) == k:
					list.append(String(s.id))
	if in_tutorial() or west_only or ringed:  # 흔적은 2막 몫
		return list
	for realm: String in NightMapData.REALMS:
		if gate_cleared(realm) or clue_count(realm) >= rules.clue_need:
			continue
		for i in range(1, rules.clue_need + 1):
			if flags.has(Flags.CLUE + "%s:%d" % [realm, i]):
				continue
			for at in map.sites_by_role("clue%d" % i, realm):
				var k: int = int(map.site(at).get("near_k", 0))
				for s in map.sites:
					if String(s.get("realm", "")) == realm and String(s.get("kind", "")) == "trunk" and int(s.get("trunk_k", 0)) == k:
						list.append(String(s.id))
			break
	return list


## 2일 밤 하겐이 몰려 있는 자리 (북쪽 산길 3칸): 동료마다 다른 땅에서 만나게 서 3칸에서 옮김. 산길 2칸에서 서쪽 숲 2칸으로 오솔길이 이어져 그 밤에 송곳니까지 감
const HAGEN_SITE: String = "n_t3"
const NORTH_TRUNK: int = 3
## 길목 (서 3칸)의 늑대 (전 이야기에서 하겐을 이미 구한 저장만) · 그 서장 단계
const PACK_SITE: String = "w_t3"
const PACK_FOES: String = "wolf|wolf|wolf|wolf"
const PACK_STEP: String = "p_pack"
## 새 이야기에서 잿빛 송곳니가 주는 피
const FANG_BLOOD: int = 6


## 서장 고정 핀을 끝냈나 (C-146): 흔적 (tclue) 또는 서장 단계 (ostep) 깃발. 흔적이 없는 핀 (서 1칸 늑대)은 흔적을 하나라도 얻었으면 끝낸 것 (옛 저장, OpeningQuest p_wolves와 같게)
func tutorial_entry_done(entry: Dictionary) -> bool:
	if String(entry.get("ostep", "")) == PACK_STEP:  # 새 이야기 2일 밤 길목 (C-267)
		return flags.has(Flags.OPENING + PACK_STEP)
	if entry.has("tclue"):
		return flags.has(Flags.CLUE + "west_tutorial:%d" % int(entry.tclue))
	if entry.has("ostep") and flags.has(Flags.OPENING + String(entry.ostep)):
		return true
	return entry.has("ostep") and tutorial_clue_count() > 0


## 서장에서 북쪽 산길이 열렸나: 1일 밤을 마친 뒤의 밤부터. 하겐을 이미 구한 옛 저장은 서쪽 길목에서 싸우니 안 열림
func north_open() -> bool:
	return west_only and (flags.has(READY_FLAG) or flags.has(PACK_OPEN_FLAG)) and (bram_id == "" or flags.has(Flags.OPENING + PACK_STEP))


## 서장 동안 갈 수 있고 보이는 자리 (C-146): 성 + 서쪽 줄기 1~5칸 + 2일 밤부터 북쪽 산길 1~3칸. 서장이 아니면 다 됨
func prologue_site(site_id: String) -> bool:
	if not west_only:
		return true
	var s: Dictionary = map.site(site_id)
	if String(s.get("kind", "")) == "castle" or (SIDE_PATH.has(site_id) and side_open()):
		return true
	var k: int = int(s.get("trunk_k", 0))
	if String(s.get("kind", "")) != "trunk" or k < 1:
		return false
	var realm: String = String(s.get("realm", ""))
	return (realm == "west" and k <= PROLOGUE_TRUNK) or (realm == "north" and k <= NORTH_TRUNK and north_open())


## 서장 줄기 칸이 아직 잠겼나 (C-146): 앞 줄기 칸의 고정 핀을 끝내야 열림. 성 쪽 (뒤로)은 늘 열림
func prologue_locked(site_id: String) -> bool:
	if not west_only or site_realm(site_id) != "west" or site_kind(site_id) != "trunk":
		return false
	var k: int = int(map.site(site_id).get("trunk_k", 0))
	for entry: Dictionary in pins_maker.first_night_entries():
		var at: String = String(entry.site)
		if site_kind(at) == "trunk" and site_realm(at) == "west" and int(map.site(at).get("trunk_k", 0)) == k - 1 and not tutorial_entry_done(entry):
			return true
	return false


# ── 서브 퀘스트 핀 (C-141 3-3) ─────────────────────────

## ⚔ 조우: 퀘스트 id → 나오는 곳 {realm ("" = 아무 영지), kind (trunk 줄기 · branch 가지), k 범위, 날, baron (⚑가 나온 뒤)}
const SIDE_MEET: Dictionary = {
	"sq_n_trapped_wolf": {"realm": "west", "kind": "branch", "kmin": 6, "kmax": 12, "day": 0},
	"sq_n_relic": {"realm": "south", "kind": "branch", "kmin": 4, "kmax": 10, "day": 5},
	"sq_n_miner": {"realm": "north", "kind": "branch", "kmin": 8, "kmax": 14, "day": 8},
	"sq_n_serfs": {"realm": "east", "kind": "trunk", "kmin": 3, "kmax": 6, "day": 0, "baron": true},
	"sq_n_outrider": {"realm": "", "kind": "trunk", "kmin": 10, "kmax": 22, "day": 10},
}
## ⚔ 조우가 그 밤에 나올 확률 (조건이 맞는 것 중 하나, 밤에 1개까지)
const SIDE_MEET_CHANCE: float = 0.5
## 다음 단계 전투 자리 (C-141 3-3 표): 무리 · 이름 · 글 · 버튼
const SIDE_FIGHTS: Dictionary = {
	"sq_n_relic": {"step": 1, "realm": "south", "kind": "trunk", "kmin": 9, "kmax": 12, "group": "silver_monk|silver_monk", "title": "은도끼 수도사들", "story": "빈 성물 상자를 두고 수도사들이 모닥불을 쬔다. 상자 속 은빛이 불빛에 번득인다.", "label": "성물을 되찾는다"},
	"sq_n_miner": {"step": 1, "realm": "north", "kind": "twig", "kmin": 1, "kmax": 23, "group": "ore_beast|ore_beast", "title": "광부의 은닉처", "story": "지도의 X 자리. 바위 틈에서 광물 짐승이 은닉처를 지킨다.", "label": "은닉처를 연다"},
	"sq_n_outrider": {"step": 1, "realm": "", "kind": "trunk", "kmin": 10, "kmax": 22, "group": "vigilante|crossbowman|hunter_knight", "title": "은서약 척후", "story": "은 망토의 기병이 장부를 덮고 칼을 뽑는다. 「…역시 연기는 거짓말을 안 하는군.」", "label": "척후를 막는다"},
}
const SIDE_OUTRIDER: String = "sq_n_outrider"
const SIDE_WOLF: String = "sq_n_trapped_wolf"
const SIDE_MINER: String = "sq_n_miner"
const WOLF_VILLAGE_SITE: String = "w_t7"
const DWARF_VILLAGE_SITE: String = "n_t7"


## 서브 퀘스트 상태 (런이 넘겨 준 것): status · step · passes
func side_of(id: String) -> Dictionary:
	return side_state.get(id, {})


func side_active(id: String, step: int) -> bool:
	var s: Dictionary = side_of(id)
	return String(s.get("status", "")) == "active" and int(s.get("step", 0)) == step


## 서브 퀘스트 핀에서 이김 → 그 단계 끝
func side_won(pin: Dictionary) -> void:
	var id: String = String(pin.side)
	flags[Flags.SIDE + "%s:s%d" % [id, int(pin.get("sstep", 0))]] = day
	message.emit("✦ %s — 한 단계를 마쳤다." % String(pin.get("title", id)))


## 도착: 늑대인간 사냥꾼을 마을까지 데려옴 (C-141 3-3, 다른 밤)
func _side_arrive() -> void:
	if site == WOLF_VILLAGE_SITE and side_active(SIDE_WOLF, 1) and not flags.has(Flags.SIDE + "%s:s1" % SIDE_WOLF):
		flags[Flags.SIDE + "%s:s1" % SIDE_WOLF] = day
		message.emit("✦ 늑대인간 사냥꾼이 마을 어귀에서 손을 들었다. 「…빚은 갚는다. 달의 문을 찾거든 내 이름을 대라.」")


## 성에서 열린 길로 닿는 자리인가 (문지기 안쪽은 아직 아님)
func road_reachable(site_id: String) -> bool:
	return (_paths(castle()).dist as Dictionary).has(site_id)


## 그 영지 거점 마을의 호감 (결전 준비 효과). 마을이 없으면 0
func realm_favor(realm: String) -> int:
	for at in map.sites_by_role("base", realm):
		if village_id(at) != "":
			return village_favor(at)
	return 0


## 결전이 시작돼 물러날 수 없나
func finale_fighting() -> bool:
	var pin: Dictionary = pins.get(site, {})
	return String(pin.get("kind", "")) == "core" and bool(pin.get("finale_started", false)) and not bool(pin.get("done", false))


## 결전 준비 효과 미리 보기 (확인 창)
func finale_notes(realm: String) -> PackedStringArray:
	var lines: PackedStringArray = []
	lines.append("거점 마을 호감 %d — %s" % [realm_favor(realm), "성벽 적 1 줄어듦" if realm_favor(realm) >= rules.finale_favor else "%d↑이면 성벽 적 1 줄어듦" % rules.finale_favor])
	if realm == "east":  # C-134: 남작군 ⚑
		lines.append("남작군 깃발 — %s" % ("출발 칸에 있음: 항복을 권할 수 있다 (성벽을 건너뜀)" if surrender_block(realm) == "" else surrender_block(realm)))
	return lines


## 가짜 뱀파이어 사냥: 짐승 핀을 이긴 자리에서 [시체를 꾸민다] (+60분). 했으면 true
func fake_hunt() -> bool:
	if fake_hunt_site == "" or fake_hunt_done:
		return false
	spend(rules.fake_hunt_minutes)
	fake_hunt_done = true
	fake_hunt_site = ""
	notes.append("늑대 시체에 송곳니 자국을 내고 마을 어귀에 걸어 두었다. 「뱀파이어를 잡았다」")
	changed.emit()
	return true


# ── 이동 ──────────────────────────────────────────────

## 길로 이어진 옆 자리로 한 칸 (C-085). 먼 칸은 자동 이동 (C-174: auto_route → 칸마다 auto_step). 시계가 이동 시간만큼 흐르고, 그 자리의 이웃이 드러남.
## 도착하면 그 자리 일이 바로: 전투 핀은 곧장 전투 · 보물은 바로 받음. 한 일을 문장으로.
## plan:
## "pass" = 자동 이동이 지나가는 칸 (보물 · 잔가지 끝은 안 엶) · "auto" = 자동 이동의 마지막 칸
func move_to(to: String, plan: String = "") -> String:
	if not can_move(to):
		return ""
	var m: int = step_minutes(to)
	var mid: String = ""
	if m < 0:  # 마차 두 칸 (C-112 ③): 가운데 칸은 그냥 지나감 (가 본 자리로만 남음)
		mid = two_step_mid(to)
		m = two_step_minutes(to)
		flags[Flags.SEEN + mid] = true
		if not visited.has(mid):
			visited.append(mid)
		walked[road_key(site, mid)] = true
		walked[road_key(mid, to)] = true
	else:
		walked[road_key(site, to)] = true
	var how: String = "마차로 %s 지나" % String(map.site(mid).name) if mid != "" else "이동"
	var text: String = arrive(to, m, "%s → %s (%s)" % [how, String(map.site(to).name), duration_text(m)])
	if not returned:
		pins_maker.guide_hidden()  # 그레이 길잡이 (C-176)
		arrive_pin(plan)
	return text


## 자리에 도착: 시계 · 안개 · 상단 행렬. 성 · 열린 거점은 한 칸 이동으로는 그냥 지나가는 자리 (밤은 [귀환] · 거점 [밤을 끝낸다]로만 끝남)
func arrive(to: String, m: int, text: String, home: bool = false) -> String:
	var before: int = _visible_count()
	site = to
	if not visited.has(to):  # 가 본 자리 (C-099 루: 늑대 굴 그림자)
		visited.append(to)
	if site_realm(to) != "" and not realms_visited.has(site_realm(to)):  # 이 밤 발을 들인 영지 (C-119: 안 간 영지는 분노가 식음)
		realms_visited.append(site_realm(to))
	spend(m)
	flags[Flags.SEEN + to] = true
	revealed += maxi(_visible_count() - before, 0)
	pins_maker.move_caravans()
	if home:
		returned = true
		text = home_text(to) + (" (새벽 손실 %d%%)" % roundi(dawn_loss() * 100) if is_dawn() else "")
	else:
		pins_maker.move_wolfpack()
	message.emit(text)
	if not home:
		_tell_ring_end(to)
	changed.emit()
	return text


## 도착하면 바로 (C-085 「한 칸 이동 · 도착」): 전투 핀 → 곧장 전투 · 보물 → 바로 받음. 글 이벤트 · 채집 · 샘 등은 pin_options()가 핀 창에
func arrive_pin(plan: String = "") -> void:
	if not west_only and site == BRANDED_SITE and not flags.has(Flags.STORY + "branded_horse") and not TerritoryRules.act_off("branded_horse"):  # C-139 7장
		flags[Flags.STORY + "branded_horse"] = true
		story_pending = BRANDED_HORSE
		return  # 장면을 먼저 (전투는 핀 창에서)
	var pin: Dictionary = pin_here()
	_side_arrive()  # 서브 퀘스트 (C-141): 늑대인간 사냥꾼을 마을까지
	var realm_here: String = String(map.site(site).get("realm", ""))
	if realm_here != "" and site != castle():  # ♛ 이웃 영지 서브 (C-141): 처음 들어선 영지
		flags[Flags.ARRIVED + realm_here] = true
	if pin.is_empty():
		if String(map.site(site).get("role", "")) == "" and not held(site) and not spent_site(site) and not site_reserved(site):  # 핀 없음 · 끝낸 핀 = 빈 칸 작은 일 (C-110). 끝난 칸 (C-306 · C-323)엔 없음
			site_work.small_event()
		return
	if plan == "pass":  # 자동 이동으로 지나가는 칸 (C-174 ③)
		if pin.kind == "treasure" or TWIG_KINDS.has(String(pin.kind)):
			passed_treasure += 1
			message.emit("%s — 지나쳤다 (핀은 남음)" % KIND_NAMES.get(String(pin.kind), "보물"))
			return
	if fights_on_arrival(pin):
		if can_instant(pin):  # 즉결 (C-163): 설정 「묻지 않고 즉결」이면 바로, 아니면 [싸운다] / [즉결] 작은 창 (그동안 못 떠남)
			if instant_no_ask:
				site_work.act("instant")
			else:
				pin.instant_ask = true
				message.emit("약한 무리다. 직접 싸우거나, 싸우지 않고 이길 수 있다.")
		else:
			site_work.act("fight")
	elif not hands_on and (pin.kind == "treasure" or TWIG_KINDS.has(String(pin.kind))):
		site_work.act("open")


## 밤이 끝난 글: 걸어서 성 / 마을 포탈로 성
func home_text(at: String) -> String:
	if at == castle():
		return "성으로 돌아왔다."
	portal_home = at
	return "%s의 포탈을 지나 성에 돌아왔다." % String(map.site(at).name)


## [귀환]: 가장 가까운 성 · 열린 거점까지 한 번에 — 이 밤 지나온 길은 칸마다 절반 (C-118). 지나는 자리의 핀 · 일은 그대로. 밤 끝
func go_home() -> String:
	if returned or is_waiting_battle() or finale_fighting() or instant_asking() or choice_asking():
		return ""
	var target: String = nearest_home(site)
	if target == "":
		return ""
	if site == target:  # 성 · 열린 거점에 서 있으면 바로
		returned = true
		var text: String = home_text(site)
		message.emit(text)
		changed.emit()
		return text
	return arrive(target, home_from(site), "", true)


# ── 자동 이동 · 확보한 길 (C-174) ─────────

## 보이는 먼 칸까지 가는 길 (C-174 ①): 가 본 자리만 지나는 길이 먼저, 없으면 안 가 본 칸을 거침 (fresh = true, 한 칸씩 드러나며 감). 비용 = 한 칸씩 간 것과 같음 (30분 · 이 밤 지나온 길 15분, 사냥 연쇄 0분은 안 씀).
## 마지막 칸은 보여야 함. 같은 시간이면 ① 멈추는 칸이 적은 길 ② 지나온 길이 많은 길 ③ 줄기 칸이 많은 길.
## {minutes, path: [지금 자리 … to], stops: [멈출 칸], passes: [지나칠 보물 칸], back: 돌아오는 시간, late: 🌅, alt: 30분 안쪽 다른 길 {minutes, path, stops, passes} 또는 {}}. 못 가면 minutes = -1
func auto_route(to: String) -> Dictionary:
	var none: Dictionary = {"minutes": -1, "path": [], "stops": [], "passes": [], "back": -1, "late": false, "alt": {}, "fresh": false}
	if to == site or returned or not site_visible(to) or _auto_block(to) != "":
		return none
	var key: String = "%s>%s|%d|%d|%d|%d|%d" % [site, to, walked.size(), flags.size(), pins.size(), minutes, hash(pins.keys())]
	if String(_auto_cache.get("key", "")) == key:
		return _auto_cache.result
	var best: Dictionary = _auto_search(to, {})
	var fresh: bool = int(best.minutes) < 0
	if fresh:  # 가 본 길이 없으면 안 가 본 칸을 거쳐서
		best = _auto_search(to, {}, true)
	if int(best.minutes) < 0:
		_auto_cache = {"key": key, "result": none}
		return none
	var banned: Dictionary = {}
	for i in range(1, (best.path as Array).size() - 1):
		banned[best.path[i]] = true
	best.alt = {}
	best.fresh = fresh
	if not banned.is_empty() and not fresh:  # 다른 길: 1등 길의 가운데 칸을 하나도 안 지나는 길 (칸이 겹치기만 하는 길은 버림)
		var other: Dictionary = _auto_search(to, banned)
		if int(other.minutes) >= 0 and int(other.minutes) - int(best.minutes) <= rules.auto_alt_margin_minutes:
			best.alt = other
	_auto_cache = {"key": key, "result": best}
	return best


## 처음 가는 길: 가 본 자리로 이어진 길은 없지만, 안 가 본 칸을 거치면 닿는 자리 (auto_route의 fresh).
## {next: 먼저 지날 옆 칸, steps: 칸 수, minutes: 한 칸씩 갈 때 시간}. 그런 길이 없으면 (문지기 · 숨은 길 · 서장 장벽) {}
func first_way(to: String) -> Dictionary:
	if to == site or returned or not site_visible(to) or _auto_block(to) != "":
		return {}
	var found: Dictionary = auto_route(to)
	if not bool(found.fresh) or (found.path as Array).size() < 3 or not can_move(String(found.path[1])):
		return {}
	return {"next": String(found.path[1]), "steps": (found.path as Array).size() - 1, "minutes": int(found.minutes)}


## 안개 속 자리로 가는 길에서 지금 보이는 가장 먼 칸 ("" = 길이 없음). 오늘의 목표가 아직 안 보일 때 고리가 붙을 곳
func way_point(to: String) -> String:
	if to == site or returned or _auto_block(to) != "":
		return ""
	var path: Array = _auto_search(to, {}, true).get("path", [])
	for i in range(path.size() - 1, 0, -1):
		if site_visible(String(path[i])):
			return String(path[i])
	return ""


## 처음 가는 길 한 줄 ("" = 그런 길 없음)
func first_way_text(to: String) -> String:
	var way: Dictionary = first_way(to)
	return "" if way.is_empty() else FIRST_WAY_LINE % [int(way.steps), duration_text(int(way.minutes))]


## 자리 하나가 자동 이동 길에 들어갈 수 있나 (지금 자리와 상관없는 막힘: 서장 안개 장벽 · 앞 칸 일부터 · 하겐). "" = 됨
func _auto_block(id: String) -> String:
	if map.site(id).is_empty():
		return "없는 자리"
	if west_only and site_realm(id) != "west" and not prologue_site(id):
		return WEST_NORTH_LINE if north_open() else WEST_ONLY_LINE
	if not prologue_site(id):
		return PROLOGUE_SIDE_LINE
	if prologue_locked(id):
		return PROLOGUE_LOCK_LINE
	if fang_too_early() and id == FANG_SITE:
		return TOO_EARLY_LINE
	if west_only and id == FANG_SITE and (bram_id == "" or not party_ids.has(bram_id)):
		return "하겐 없이는 못 이깁니다 — 출발 준비에서 넣으세요"
	return "" if ring_open(id) else ring_line(id)


## 가운데에서 멈출 칸인가 (도착하면 바로 싸우는 핀)
func auto_stop_site(id: String) -> bool:
	return fights_on_arrival(pin_at(id))


## 지나치기만 하는 보물 · 잔가지 끝 칸인가
func _auto_pass_site(id: String) -> bool:
	var kind: String = String(pin_at(id).get("kind", ""))
	return kind == "treasure" or TWIG_KINDS.has(kind)


## 길 찾기 한 번 (banned 칸은 안 지남). 비용 = [분, 멈추는 칸, −지나온 길, −줄기 칸] 을 앞에서부터 비교.
## fog = 안 가 본 칸 (안개 속 포함)도 지남 (first_way: 처음 가는 길, 살펴보기의 「이동 n시간」과 같은 길)
func _auto_search(to: String, banned: Dictionary, fog: bool = false) -> Dictionary:
	var found: Dictionary = _auto_flood(to, banned, fog)
	var best: Dictionary = found.best
	var came: Dictionary = found.came
	if not best.has(to):
		return {"minutes": -1, "path": [], "stops": [], "passes": [], "back": -1, "late": false}
	var path: Array[String] = [to]
	while path[0] != site:
		path.push_front(String(came[path[0]]))
	var stops: Array[String] = []
	var passes: Array[String] = []
	for i in range(1, path.size() - 1):
		if not site_visible(path[i]):  # 안개 속 칸의 핀은 미리 알려 주지 않음
			continue
		if auto_stop_site(path[i]):
			stops.append(path[i])
		elif _auto_pass_site(path[i]):
			passes.append(path[i])
	var cost: Vector2i = _way_cost(to, best[to])
	return {"minutes": cost.x, "path": path, "stops": stops, "passes": passes, "back": cost.y, "late": cost.y < 0 or minutes + cost.x + cost.y > night_length}


## 길 찾기 결과 한 줄 → (가는 분, 돌아오는 분. 못 돌아오면 −1)
func _way_cost(to: String, row: Array) -> Vector2i:
	if int((_home_paths().dist as Dictionary).get(to, -1)) == 0:  # 성 · 열린 거점
		return Vector2i(_scaled(int(row[0])), 0)
	var here_home: int = home_from(site)
	var direct: int = home_from(to)
	var retrace: int = _scaled(int(row[4])) + here_home if here_home >= 0 else -1
	return Vector2i(_scaled(int(row[0])), direct if retrace < 0 else (retrace if direct < 0 else mini(direct, retrace)))


## 지금 자리에서 퍼뜨린 길: {best: {자리: [분, 멈춤, −지나온 길, −줄기, 되짚는 분]}, came}. to가 ""면 닿는 자리 모두 (안개를 안 지날 땐 안 가 본 칸에서 멈춤)
func _auto_flood(to: String, banned: Dictionary, fog: bool) -> Dictionary:
	var links: Dictionary = {}
	for road in map.roads:
		if not road_open(road):
			continue
		var cost: int = _road_cost(String(road.a), String(road.b), int(road.minutes))
		var back: int = ceili(int(road.minutes) * rules.return_ratio)
		var was: int = 1 if walked.has(road_key(String(road.a), String(road.b))) else 0
		for pair: Array in [[String(road.a), String(road.b)], [String(road.b), String(road.a)]]:
			if not links.has(pair[0]):
				links[pair[0]] = []
			(links[pair[0]] as Array).append([pair[1], cost, was, back])
	var best: Dictionary = {site: [0, 0, 0, 0, 0]}  # 자리 → [분, 멈춤, −지나온 길, −줄기, 되짚는 분]
	var came: Dictionary = {}
	var queue: Array[String] = [site]
	var head: int = 0
	while head < queue.size():
		var cur: String = queue[head]
		head += 1
		if cur != site and (cur == to or (to == "" and not fog and not site_seen(cur))):
			continue
		var here: Array = best[cur]
		for link: Array in links.get(cur, []):
			var nxt: String = String(link[0])
			if nxt == site or banned.has(nxt):
				continue
			if nxt != to and ((to != "" and not fog and not site_seen(nxt)) or _auto_block(nxt) != ""):
				continue
			var stop: int = 1 if nxt != to and site_visible(nxt) and auto_stop_site(nxt) else 0
			var trunk: int = 1 if String(map.site(nxt).get("kind", "")) == "trunk" else 0
			var cost: Array = [int(here[0]) + int(link[1]), int(here[1]) + stop, int(here[2]) - int(link[2]), int(here[3]) - trunk, int(here[4]) + int(link[3])]
			if not best.has(nxt) or _cost_less(cost, best[nxt]):
				best[nxt] = cost
				came[nxt] = cur
				queue.append(nxt)
	return {"best": best, "came": came}


## 보이는 자리마다 오늘 밤 갈 만한가 {자리: REACH_OK · REACH_LATE · REACH_SHUT}. 누르면 가게 되는 길 (옆 칸 · auto_route)과 같은 셈, 지금 자리는 뺌
const REACH_OK: String = "ok"  ## 해 뜨기 전에 다녀올 수 있음
const REACH_LATE: String = "late"  ## 갈 수는 있지만 해 뜬 뒤에 돌아옴
const REACH_SHUT: String = "shut"  ## 아예 못 감 (길이 막힘 · 아직 안 열린 땅)
var _reach_cache: Dictionary = {}


func reach_states() -> Dictionary:
	var key: String = "%s|%d|%d|%d|%d|%s" % [site, walked.size(), flags.size(), minutes, night_length, instant_asking() or choice_asking()]
	if String(_reach_cache.get("key", "")) == key:
		return _reach_cache.states
	var out: Dictionary = {}
	if not returned:
		var seen: Dictionary = _auto_flood("", {}, false).best
		var fog: Dictionary = _auto_flood("", {}, true).best
		for id: String in visible_sites():
			if id == site:
				continue
			if _auto_block(id) != "":
				out[id] = REACH_SHUT
			elif can_move(id):
				out[id] = REACH_LATE if late_home_at(id) >= 0 else REACH_OK
			elif not seen.has(id) and not fog.has(id):
				out[id] = REACH_SHUT
			else:
				var cost: Vector2i = _way_cost(id, seen.get(id, fog.get(id, [])))
				out[id] = REACH_LATE if cost.y < 0 or minutes + cost.x + cost.y > night_length else REACH_OK
	_reach_cache = {"key": key, "states": out}
	return out


## 갈 만한지 한 줄 ("" = 다녀올 수 있음 · 지금 자리): 마우스 상자와 누른 뒤의 안내가 같이 씀
func reach_line(to: String) -> String:
	match String(reach_states().get(to, "")):
		REACH_LATE:
			return "해 뜨기 전에 못 돌아옵니다"
		REACH_SHUT:
			return "지금은 갈 수 없습니다"
	return ""


## 지금 할 일의 자리까지 길 안내 (안개 속 칸도 셈): {path, minutes, back, late}. 길이 없으면 {}
func guide_way(to: String) -> Dictionary:
	if to == "" or to == site or returned or map.site(to).is_empty() or _auto_block(to) != "":
		return {}
	var found: Dictionary = auto_route(to)
	if int(found.minutes) < 0:
		found = _auto_search(to, {}, true)
	return found if int(found.minutes) >= 0 else {}


static func _cost_less(a: Array, b: Array) -> bool:
	for i in 4:
		if int(a[i]) != int(b[i]):
			return int(a[i]) < int(b[i])
	return false


## 자동 이동이 다음 칸 앞에서 멈출 이유 ("" = 감, C-174 ③): 가운데 칸의 싸우는 핀 · 🌅 · 막힘
func auto_stop_before(next: String, last: bool) -> String:
	if returned or is_waiting_battle() or instant_asking() or story_pending != "":
		return "멈춤"
	if choice_asking():  # C-310: 고르기 전엔 [계속 가기]도 안 감
		return choice_line()
	if not last and auto_stop_site(next):
		return "%s 앞에서 멈췄다 — 싸우거나 돌아갈 길을 고르세요" % String(KIND_NAMES.get(String(pin_at(next).kind), "무리"))
	var reason: String = move_block_reason(next)
	if reason.begins_with("🌅"):
		return "여기서 더 가면 해 뜨기 전에 못 돌아온다"
	return reason


## 자동 이동 한 칸 (C-174 ③): 옆 칸으로 가고, 멈출 이유를 돌려줌 ("" = 계속). 가운데 칸은 "pass" (보물은 지나침), 마지막 칸은 "auto".
## 멈춤: 전투 (기습 · 늑대 무리 · 도착 전투) · 즉결 창 · 장면 · 처음 들어선 영지 · 귀환
func auto_step(next: String, last: bool) -> String:
	var realm: String = site_realm(next)
	var fresh: bool = realm != "" and next != castle() and not flags.has(Flags.ARRIVED + realm)
	if move_to(next, "auto" if last else "pass") == "":
		return "못 갔다"
	if returned:
		return "돌아왔다"
	if is_waiting_battle() or instant_asking():
		return "전투"
	if choice_asking():  # C-310: 그 칸에서 멈추고 창이 뜸 (기록 줄 + [계속 가기])
		return CHOICE_MET_LINE % (must_choose_event(pin_here()).display_name if must_choose_event(pin_here()) != null else String(pin_here().get("title", "")))
	if story_pending != "":
		return "장면"
	if find_core():  # 옆길이 드러남: 지나치지 않게 멈춤
		return "옆길을 찾았다"
	if fresh and not last:
		return "%s에 처음 들어섰다 — 둘러보고 계속 가기" % String(((NightMapData.REALMS as Dictionary).get(realm, {}) as Dictionary).get("short", realm))
	return ""


## 확보 (C-174 ④): 전투 핀을 이긴 길 자리 (줄기 · 가지 · 잔가지 칸). 사냥터 (짐승 · 도적 · 유적 · 교회)는 그 종류를 적음 (되찾기 후보에서 빼려고, C-323)
const HELD_HUNT_KINDS: Array[String] = ["beast", "bandit", "ruin", "church"]


func hold(at: String, kind: String) -> void:
	var s: Dictionary = map.site(at)
	if String(s.get("role", "")) != "" or not String(s.get("kind", "")) in ["trunk", "branch", "twig"] or bool(s.get("twig_end", false)):
		return
	if not flags.has(Flags.HELD + at) or HELD_HUNT_KINDS.has(kind):
		flags[Flags.HELD + at] = kind if HELD_HUNT_KINDS.has(kind) else "road"


## 보상을 한 번 받은 칸으로 적음 (C-306, 1막 동안): 줄기 · 가지 · 잔가지 칸과 흔적 자리만. 성 · 서장 고정 핀 · 다른 역할 자리는 안 적음.
## 잔가지 끝은 길 끝 보상 (_twig_reward, twig = true)에서만 — 그 자리에 놓인 다른 핀을 끝내도 길 끝 보상은 남게
func use_up(at: String, twig: bool = false) -> void:
	var s: Dictionary = map.site(at)
	if s.is_empty() or at == castle() or not String(s.get("kind", "")) in ["trunk", "branch", "twig"]:
		return
	var role: String = String(s.get("role", ""))
	if role != "" and not role in ["clue1", "clue2", "clue3"]:
		return
	if role == "" and bool(s.get("twig_end", false)) and not twig:
		return
	if bool(Dictionary(pins.get(at, {})).get("tutorial", false)):
		return
	flags[Flags.USED + at] = true


## 끝난 칸인가 (C-306): 보상을 한 번 받은 칸 · 다시 안 싸우는 전투 칸 (확보한 길 자리). 새 핀 · 작은 일이 없고 회색 ✓, 지나갈 수는 있음.
## 사냥터도 한 번 이기면 끝 (C-323)
func spent_site(site_id: String) -> bool:
	return flags.has(Flags.USED + site_id) or flags.has(Flags.HELD + site_id)


## 이야기 전투를 기다리는 칸 (C-332, 런이 넘겨 줌)
var reserved: Array[String] = []


## 끝날 때까지 비워 두는 칸인가 (C-332): 구출 · 영입 쪽지 (reserved) + 아직 안 한 마을 의뢰 · 안 잡은 현상수배의 정해진 자리
func site_reserved(at: String) -> bool:
	if reserved.has(at):
		return true
	var wanted_here: String = String(map.site(at).get("wanted", ""))
	if wanted_here != "" and not flags.has(Flags.WANTED + wanted_here):
		return true
	if TerritoryRules.act_off("village_quest"):  # 1막엔 마을 의뢰를 꺼 둠: 안 올 전투를 기다리지 않음
		return false
	var vid: String = String(_quest_sites().get(at, ""))
	return vid != "" and not flags.has(Flags.QUEST_DAY + vid)


## 마을 의뢰의 정해진 자리 {자리: 마을 id} (한 번만 읽음)
static var _quest_site_cache: Dictionary = {}


static func _quest_sites() -> Dictionary:
	if _quest_site_cache.is_empty():
		for vid: String in VILLAGES:
			_quest_site_cache[String((load(VILLAGES[vid]) as VillageData).quest.get("site", ""))] = vid
	return _quest_site_cache


## 새 전투 · 새 핀을 놓아도 되는 칸인가 (C-332): 끝난 칸 · 비워 둔 칸 · 이미 핀이 있는 칸이 아님. 핀을 놓는 곳은 모두 이것을 봄
func can_place(at: String) -> bool:
	return not pins.has(at) and site_open(at) and not spent_site(at) and not site_reserved(at)


## 정해진 자리가 이미 끝난 칸이면 가장 가까운 안 끝난 길 칸 (같은 영지, C-332). 없으면 ""
func open_near(at: String) -> String:
	for other in sites_within(at, 99):
		if other != at and can_place(other) and site_role(other) == "" and site_realm(other) == site_realm(at) and site_kind(other) in ["trunk", "branch"]:
			return other
	return ""


## 비워 둔 칸이 옛 저장에서 이미 끝난 칸이면 이 밤 다시 엶 (C-332): 이야기 전투 한 번이 남아 있으므로. 이기면 다시 닫힘
func reopen(at: String) -> void:
	flags.erase(Flags.HELD + at)
	flags.erase(Flags.USED + at)


## 확보한 자리인가: 이긴 길 자리 · 성 · 열린 거점
func held(site_id: String) -> bool:
	if flags.has(Flags.HELD + site_id):
		return true
	var s: Dictionary = map.site(site_id)
	return String(s.get("kind", "")) == "castle" or (String(s.get("role", "")) == "base" and base_open(site_id))


## 이긴 사냥터의 핀 종류 ("" = 사냥터 아님)
func held_hunt(site_id: String) -> String:
	var v: Variant = flags.get(Flags.HELD + site_id, "")
	return String(v) if v is String and HELD_HUNT_KINDS.has(String(v)) else ""


## 영지별 확보한 길 자리 수 (일지): {영지: [확보, 전체]}
static func held_counts(night_map: NightMapData, all_flags: Dictionary) -> Dictionary:
	var counts: Dictionary = {}
	var act := NightMapLogic.new(night_map)
	act.flags = all_flags
	for s in night_map.sites:
		var realm: String = String(s.get("realm", ""))
		if realm == "" or String(s.get("role", "")) != "" or not String(s.get("kind", "")) in ["trunk", "branch", "twig"] or bool(s.get("twig_end", false)) or not act.site_open(String(s.id)):
			continue
		if not counts.has(realm):
			counts[realm] = [0, 0]
		counts[realm][1] = int(counts[realm][1]) + 1
		if all_flags.has(Flags.HELD + String(s.id)):
			counts[realm][0] = int(counts[realm][0]) + 1
	return counts


func castle() -> String:
	return map.site_by_role("castle").get("id", "castle")


## 정찰 (C-053 ⑤ · C-085): 이 자리에서 가까운 안 보이는 열린 자리 scout_reveal(3)곳을 드러냄 ("shown:", 1막 동안)
func scout_reveal() -> int:
	var lit: int = 0
	for at in sites_within(site, 99):
		if lit >= rules.scout_reveal:
			break
		if site_open(at) and not site_visible(at):
			flags[Flags.SHOWN + at] = true
			lit += 1
	revealed += lit
	return lit


# ── 핀에서 할 일 ───────────────────────────────────────

## 고르는 카드에 덧붙일 쓰임새 한 줄 (C-320): (아이템, 이 자리 양) → 글. 화면이 런의 함수를 넣음 (RunState.gather_use)
var gather_use: Callable = Callable()


## 핀 설명 (도착했을 때 창 제목)
func pin_title() -> String:
	var pin: Dictionary = pin_here()
	if pin.is_empty():
		return ""
	if pin.kind == "traveler" or pin.kind == "event" or (pin.kind == "side" and String(pin.event) != ""):
		var ev: NightEventData = site_work.event(pin.event)
		return "%s\n%s" % [ev.display_name, ev.text] if ev != null else "아무도 없다."
	if pin.kind == "base":
		var town_text: String = String(SmallVillageData.of(site).get("text", ""))
		return "%s\n%s%s" % [String(map.site(site).name), town_text + "\n" if town_text != "" else "", role_note(site)]
	if pin.has("land_after"):
		return "%s\n무릎을 꿇은 주인이 미라벨의 말을 기다린다." % String(pin.title)
	if pin.kind == "land_open":
		return "%s\n%s" % [String(pin.title), String(Act2Plan.land(String(pin.land)).guard.open)]
	if pin.has("road_after"):
		return "%s\n%s" % [String(pin.title), String(pin.prep_won)]
	if pin.has("village_after"):
		return "%s\n%s" % [String(pin.title), String(village_data(String(pin.village_quest)).quest.after_scene)]
	if pin.kind == "village_task":
		return "%s\n%s" % [String(pin.title), String(village_data(String(pin.village_quest)).quest.get("scene", ""))]
	if is_battle_pin(pin):
		var head: String = "%s  %s" % [String(pin.get("wanted_name", "")) if pin.kind == "wanted" else String(pin.get("title", KIND_NAMES[pin.kind])), danger_text(fight.danger(pin))]
		if familiar(site) and auto_lock_text(pin) == "":  # 익숙해진 땅 (C-163): [자동]
			head += "  · 익숙한 땅"
		if pin.has("story") and int(pin.get("index", 0)) == 0:  # 서장 글 (C-139 몰린 사냥꾼)
			head += "\n" + String(pin.story)
		return head
	return KIND_NAMES.get(pin.kind, pin.kind)


# ── 영주 지도 능력 (field-play.md 7장) ─────────────────────

## 지도 능력 비용 (C-053): 영지 피. 모자라면 못 씀
func blood_left() -> int:
	return blood_pool - blood_spent


func pay_blood(cost: int) -> bool:
	if blood_left() < cost:
		return false
	blood_spent += cost
	return true


func _say(text: String) -> String:
	message.emit(text)
	changed.emit()
	return text


# ── 전투 ──────────────────────────────────────────────

## 이 핀 전투의 스위치 종류 (C-203 10-3): 서장 prologue · 강한 몹 strong · 결전 finale · 그 밖의 밤 지도 전투 night
func dark_kind(pin: Dictionary) -> String:
	if (west_only or in_tutorial()) and not (side_open() and SIDE_PATH.has(pin_site(pin))):  # 옆길 (C-269)은 보통 밤 전투
		return "prologue"
	match String(pin.get("kind", "")):
		"boss":
			return "strong"
		"core":
			return "finale"
	return "night"


## 지금 밤 시계 (자정 뒤 시각: 04:30 = 4.5, 저녁은 18 ~ 24). 새 전투의 새벽빛이 04시 · 05시 뒤면 일찍 번짐
func night_hour() -> float:
	return float((start_clock + minutes) % (24 * 60)) / 60.0


## 불 꺼진 땅 (이긴 길 자리)과 이웃한 자리인가 (C-203 8-1): 그 자리의 전투는 무대 왼쪽 어둠이 넓게 시작
func next_to_held(at: String) -> bool:
	for other: String in road_neighbors(at):
		if flags.has(Flags.HELD + other):
			return true
	return false


# ── 재료를 얻는 칸 (C-318, 연구 창에서 연 낮 지도) ─────────────────
# 칸 목록을 따로 적지 않고 위의 전리품 규칙 값과 지도 데이터에서 셈. 주사위를 굴리지 않고 핀 · 깃발도 안 바꿈

## 적 무리가 정해진 전투 핀 (구역 무리에서 안 뽑음) → 적이 떨어뜨리는 재료를 셀 때 뺌
const FIXED_GROUP_KINDS: Array[String] = ["wanted", "wolfpack", "caravan", "convoy", "workshop"]


## 그 재료가 나오는 보이는 칸 {자리: "sure" 싸우면 나옴 / "maybe" 밤마다 다름}
func material_sites(mat: String) -> Dictionary:
	var found: Dictionary = {}
	for id: String in visible_sites():
		if not site_open(id):  # 원 바깥의 남작군 깃발
			continue
		var way: Dictionary = _material_way(mat, id)
		if not way.is_empty():
			found[id] = String(way.grade)
	return found


## 그 칸에서 한 번에 나오는 수 (0 = 안 나옴)
func material_amount(mat: String, id: String) -> int:
	return int(_material_way(mat, id).get("n", 0))


## 마우스 상자 한 줄 (이름 빼고): 「싸워 이기면 1」 ("" = 안 나옴)
func material_note(mat: String, id: String) -> String:
	var way: Dictionary = _material_way(mat, id)
	return "%s %d" % [way.how, way.n] if not way.is_empty() else ""


## 그 영지에서 가장 멀리 밝힌 줄기 칸 ("" = 없음)
func farthest_trunk(realm: String) -> String:
	var best: String = ""
	for id: String in visible_sites():
		if site_realm(id) == realm and site_kind(id) == "trunk" and site_open(id) and (best == "" or int(map.site(id).trunk_k) > int(map.site(best).trunk_k)):
			best = id
	return best


## 그 칸에서 그 재료를 얻는 길 하나 {grade, how, n}. 여럿이면 확실한 것 먼저, 없으면 {}
func _material_way(mat: String, id: String) -> Dictionary:
	var s: Dictionary = map.site(id)
	var realm: String = site_realm(id)
	if realm == "" or site_kind(id) in ["cross", "castle"] or not site_visible(id) or spent_site(id) or bool(Dictionary(pins.get(id, {})).get("done", false)):
		return {}
	var foe_fight: Dictionary = fight.site_fight(id)
	var grade: String = String(foe_fight.get("grade", ""))
	var kind: String = String(foe_fight.get("kind", ""))
	var win: String = "싸워 이기면" if grade == "sure" else "오늘 밤 싸움이 있으면"
	var twig_end: bool = String(s.get("role", "")) in ["", "star4", "clue1", "clue2", "clue3"] and bool(s.get("twig_end", false)) and not west_only
	var twig_goods: bool = twig_end and int(s.twig_depth) >= 2 and not flags.has(Flags.TWIG_TAKEN + id)  # 좋은 보상이 나올 수 있는 길 끝
	if mat == "realm_mark":  # 밤의 강적 (C-320)
		return {"grade": "sure", "how": win, "n": 1} if kind == "boss" else {}
	if grade != "" and site_work.realm_entry(rules.research_mat, realm) == mat:
		return {"grade": grade, "how": win, "n": fight.research_amount(s, kind)}
	# 자리마다 정해진 전투 전리품. 「잘 나오는 칸」은 강한 몹처럼 이미 정해진 싸움만 (길 끝 · 숨은 자리는 maybe)
	var steady: bool = grade == "sure" and not twig_end and site_kind(id) != "hidden"
	var how: String = "싸워 이기면" if steady else "오늘 밤 싸움이 있으면"
	if grade != "" and mat == "soul_ash" and s.has("depth"):
		return {"grade": "sure" if steady else "maybe", "how": how, "n": fight.crypt_ash(s)}
	if grade != "" and mat == "rune_stone" and bool(s.get("dwarf", false)):
		return {"grade": "sure" if steady else "maybe", "how": how, "n": rules.dwarf_rune_stone}
	if mat == ActGoods.mat("alch_oil") and kind == "bandit":
		return {"grade": "sure", "how": "싸워 이기면", "n": rules.vault_alch_oil}
	if mat == ActGoods.mat("alch_oil") and grade == "maybe" and map.pin_kinds(id).has("bandit"):
		return {"grade": "maybe", "how": "도적이 있으면 이겨서", "n": rules.vault_alch_oil}
	var drop: int = fight.drop_count(mat, id, foe_fight)
	if drop > 0 and String(foe_fight.get("group", "")) != "":
		return {"grade": "sure", "how": win, "n": drop}
	if not west_only and map.pin_kinds(id).has("gather"):
		for entry in site_work.gather_list(id):
			if entry.get_slice(":", 0) == mat:
				return {"grade": "maybe", "how": "채집이 나오면", "n": site_work.gather_amount(mat, int(entry.get_slice(":", 1)), id)}
	if site_kind(id) == "twig" and (twig_end or grade != ""):
		for entry in ActGoods.text(rules.magic_site_bonus).split("|", false):
			if entry.get_slice(":", 0) == String(s.get("zone", "")) and entry.get_slice(":", 1) == mat:
				return {"grade": "maybe", "how": "길 끝을 열면" if twig_end else "오늘 밤 싸움이 있으면", "n": int(entry.get_slice(":", 2))}
	if drop > 0:
		return {"grade": "maybe", "how": "떨어뜨리는 적이 나오면 한 마리에", "n": 1}
	if twig_goods and site_work.realm_entry(ActGoods.text(rules.small_magic), realm) == mat:
		return {"grade": "maybe", "how": "길 끝에서 재료가 나오면", "n": rules.twig_good_magic}
	return {}


# ── 시계 ──────────────────────────────────────────────

func spend(amount: int) -> void:
	if amount <= 0:
		return
	var before: int = minutes
	minutes += amount
	var warn: int = night_length - (rules.night_length - rules.warn_minutes)
	var strong: int = night_length - (rules.night_length - rules.strong_warn_minutes)
	if before < warn and minutes >= warn:
		message.emit("새벽이 다가옵니다… (04:00)")
	if before < strong and minutes >= strong:
		message.emit("곧 해가 뜬다! (05:30)")
	var ticks: int = _sun_ticks_at(minutes) - _sun_ticks_at(before)
	if ticks > 0:
		sun_hits += ticks
		message.emit("햇빛이 살을 태운다! (영주 최대 HP %d%% × %d)" % [rules.sun_damage_pct, ticks])


func _sun_ticks_at(at: int) -> int:
	if at < night_length + sun_grace:
		return 0
	return (at - night_length - sun_grace) / rules.sun_damage_every + 1


## 04:00이 지났나 (화면 가장자리 붉게)
func is_warning() -> bool:
	return minutes >= night_length - (rules.night_length - rules.warn_minutes)


func tier(enemy_id: String) -> BattleTypes.Tier:
	var path: String = "res://data/enemies/%s.tres" % enemy_id
	return (load(path) as UnitData).tier if ResourceLoader.exists(path) else BattleTypes.Tier.NORMAL


func pin_site(pin: Dictionary) -> String:
	return String(pin.get("site", ""))


## 핀 보상 한 줄. 밤 피 비율이 0이면 (C-321) 「피 …」 조각을 뺌 ("" = 남는 보상 없음)
func _reward_hint(pin: Dictionary) -> String:
	var text: String = _reward_text(pin)
	if blood_share(rules) > 0.0:
		return text
	return " · ".join(Array(text.split(" · ")).filter(func(part: String) -> bool: return part != "피" and not part.begins_with("피 ")))


func _reward_text(pin: Dictionary) -> String:
	match String(pin.kind):
		"beast":
			return "피 조금 · 고기 · 가죽"
		"bandit":
			return "피 많이 · 금화 · 포로 (제압) · 금고"
		"ruin":
			return "피 · 보물상자 · 무기 재료"
		"church":
			return "피 · 은 조각 (싸우면 내일 의심 +%d)" % rules.church_suspicion
		"boss":
			return "피 아주 많이 · 승급 재료"
		"traveler":
			return "피 10 이상 (마시면 의심)"
		"event":
			return "경우마다"
		"gather":
			return "나무 · 약초 · 철 중 하나를 많이"
		"elite":
			return "피 · 보물상자 (적 레벨 +%d)" % rules.elite_level_up
		"base":
			var base: String = pin_site(pin)
			if base_open(base):
				return "쉼터 · 회복약 · 포탈"
			if can_link(base):
				return "포탈을 누르면 성과 이어짐"
			return "성의 포탈을 고친 뒤 이을 수 있음" if flags.has(Flags.BASE_READY + base) else "마을 일 (%s)을 풀면 포탈을 이을 수 있음" % base_task_text(base)
		"base_quest":
			return "거점의 포탈을 이을 수 있음"
		"twig_small":
			return "작은 보상 (그 영지 자원 · 금화)"
		"twig_good":
			return "좋은 보상 50%% (장신구 · 재료 ×2 · 마법 재료, 1막에 한 번) 아니면 작은 보상 둘"
		"twig_great":
			return "좋은 보상 확정 (1막에 한 번) · 희귀 %d%% (설계도 · 동료 단서 · 숨은 자리 입구)" % roundi(rules.twig_rare_chance * 100)
		"wanted":
			return "현상금 금화 %d" % int(pin.get("gold", 50))
		"caravan":
			return "금화 %d · 판자 %d (움직이는 핀 — 앞질러 기다리면 기습)" % [rules.caravan_gold, rules.caravan_goods]
		"convoy":
			return "영지민 %d 또는 피 %d" % [rules.convoy_residents, blood_gain(rules.convoy_blood)] if blood_share(rules) > 0.0 else "영지민 %d" % rules.convoy_residents
		"wolfpack":
			return "고기 · 가죽 (늑대 넷)" + (" — 움직이는 핀: 서쪽에서 움직일 때마다 다가옴" if bool(pin.get("moving", false)) else "")
		"baron":
			return "금화 %d · 금색 전리품 · 깃발을 %d칸으로 · 다음 새벽 영지민 +%d" % [rules.baron_gold, int(baron.get("base", rules.baron_start_k)), rules.baron_residents]
		"patrol":
			return "피 · 금화" + (" (경보로 깨어난 드워프)" if pin.has("title") else "")
		"depot":
			return "판자 · 강철 · 고기 많이"
		"workshop":
			return "설계도 · 강철"
		"abduct":
			return "드워프 영지민"
		"scout":
			return "안 가 본 자리 밝힘"
		"spring":
			return "파티 HP %d%%" % rules.spring_heal_pct
		"altar":
			return "파티 HP 가득 (영지 피 %d)" % rules.altar_blood
		"peddler":
			return "회복약 (금화 %d)" % rules.peddler_gold
		"siege":
			return "거점을 지킴"
		"treasure":
			return "금화 · 재료" + ""
	return ""


func item_name(item: String) -> String:
	match item:
		"wood", "stone", "steel":
			return Goods.NAMES[item]
		"gold":
			return "금화"
		"blood":
			return "피"
		"residents":
			return "영지민"
	return Goods.title(item)  # 재료 아이템 · 식량 · 마법 재료 (C-112)


func unit_name(unit_id: String) -> String:
	return Units.of(unit_id).display_name if Units.exists(unit_id) else unit_id


# ── 빈 칸 작은 일 (C-110) ─────────────────────────────

static var chatter_cache: Dictionary = {}


# ── 중단 저장 (field-play.md 8장: 핀 하나를 끝낼 때마다) ──────────

func to_dict() -> Dictionary:
	return {"map": map.resource_path, "day": day, "tutorial_step": tutorial_step, "realms_visited": realms_visited.duplicate(), "finale_result": finale_result, "finale_realm": finale_realm, "start_clock": start_clock,
		"minutes": minutes, "routed": routed, "main_lost": main_lost, "returned": returned, "site": site, "pins": pins.duplicate(true), "loot": loot.duplicate(), "flags": flags.duplicate(), "guide_wolf": guide_wolf, "smoke_ready": smoke_ready, "crypt_lamp": crypt_lamp, "village_junk": village_junk.duplicate(true),
		"recruit_points": recruit_points.duplicate(), "rescue_pins": rescue_pins.duplicate(true), "oath_rescues": oath_rescues.duplicate(true), "visited": visited.duplicate(), "suspicion_cut": suspicion_cut, "quest_kills": quest_kills.duplicate(), "quest_humans": quest_humans, "quest_church": quest_church, "quest_rescued": quest_rescued, "wagon": wagon, "base_rested": base_rested, "blood_return_left": blood_return_left, 
		"walked": walked.duplicate(), "sun_hits": sun_hits,
		"suspicion": suspicion, "notes": notes.duplicate(), "drank_traveler": drank_traveler, "captives": captives.duplicate(), "loyalty_change": loyalty_change, "stage": stage, "traveler_cut": traveler_cut, "sup_found": sup_found.duplicate(true), "wins": wins,
		"move_mult": move_mult, "night_length": night_length, "sun_grace": sun_grace, "no_fog": no_fog, "dread_drop": dread_drop, "revealed": revealed, "party_level": party_level, "party_power": party_power, "party_weakest": party_weakest,
		"suspicion_stage": suspicion_stage, "sus": sus.to_dict(), "fake_hunt_allowed": fake_hunt_allowed, "fake_hunt_site": fake_hunt_site, "fake_hunt_done": fake_hunt_done,
		"alarm": alarm, "reserved": reserved.duplicate(), "home_site": home_site, "blood_pool": blood_pool, "blood_full": blood_full, "blood_spent": blood_spent, "dwarf_favor": dwarf_favor, "favor_gain": favor_gain, "favor_gifted": favor_gifted, "steel_bought": steel_bought, "favor_quest_open": favor_quest_open, "favor_quest_done": favor_quest_done, "cart": cart, "cart_visited": cart_visited,
		"party_heal_pct": party_heal_pct, "party_floor_pct": party_floor_pct, "breath_used": breath_used, "specials": specials.duplicate(true), "siege_site": siege_site, "siege_result": siege_result, "baron": baron.duplicate(), "baron_pushed": baron_pushed, "east_wins": east_wins, "trap_night": trap_night, "trap_cleared": trap_cleared, "checkpoint_slain": checkpoint_slain, "west_only": west_only, "bram_id": bram_id, "side_state": side_state.duplicate(true), "blueprints_owned": blueprints_owned.duplicate(), "portal_on": portal_on, "stock_have": stock_have.duplicate(), "stock_spent": stock_spent.duplicate()}


## C-175: 옛 대각선 포탈 자리 (교차 마을) → 닿는 길의 포탈 자리
const OLD_SITE_IDS: Dictionary = {"x_ne": "p_ne", "x_es": "p_es", "x_sw": "p_sw", "x_wn": "p_wn"}


## C-320: 곁가지를 줄이며 없어진 자리 → 옛 저장에서 대신 설 자리 (성 쪽으로 가장 가까운 남은 자리)
const GONE_SITES_PATH: String = "res://data/field/maps/gone_sites.json"
static var _gone_cache: Dictionary = {}


static func gone_sites() -> Dictionary:
	if _gone_cache.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(GONE_SITES_PATH))
		if parsed is Dictionary:
			_gone_cache = parsed
	return _gone_cache


static func site_gone(id: String) -> bool:
	return gone_sites().has(id)


## 옛 저장의 자리 → 지금 지도의 자리 (없어진 자리면 대신 설 자리)
static func renamed_site(id: String) -> String:
	var now: String = String(OLD_SITE_IDS.get(id, id))
	return String(gone_sites().get(now, now))


## 깃발 "<이름>:<자리>…"의 자리가 옛 id면 새 id로. 없어진 자리 (C-320)의 깃발은 버림 — 대신 설 자리로 옮기면 안 간 자리가 끝난 칸이 됨
static func migrate_site_flags(old: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for key: String in old:
		var parts: PackedStringArray = key.split(":")
		if Array(parts.slice(1)).any(func(part: String) -> bool: return site_gone(part)):
			continue
		for i in range(1, parts.size()):
			parts[i] = renamed_site(parts[i])
		out[":".join(parts)] = old[key]
	return out


static func from_dict(d: Dictionary, p_rules: FieldRules) -> NightMapLogic:
	var night := NightMapLogic.new(load(String(d.map)), p_rules, int(d.day), int(d.start_clock))
	night.tutorial_step = int(d.get("tutorial_step", 0))
	night.routed = bool(d.get("routed", false))
	night.main_lost = bool(d.get("main_lost", false))
	night.returned = bool(d.get("returned", false))  # 쫓겨 돌아온 밤은 불러와도 끝난 밤 (다시 못 움직임)
	for r in d.get("realms_visited", []):
		night.realms_visited.append(String(r))
	night.finale_result = String(d.get("finale_result", ""))
	night.finale_realm = String(d.get("finale_realm", ""))
	night.suspicion_stage = int(d.get("suspicion_stage", 0))
	night.sus = NightSuspicion.from_dict(d.get("sus", {}))
	night.fake_hunt_allowed = bool(d.get("fake_hunt_allowed", false))
	night.fake_hunt_site = String(d.get("fake_hunt_site", ""))
	night.fake_hunt_done = bool(d.get("fake_hunt_done", false))
	night.home_site = String(d.get("home_site", night.home_site))
	night.blood_pool = int(d.get("blood_pool", 0))
	night.blood_full = float(d.get("blood_full", 0.0))
	night.blood_spent = int(d.get("blood_spent", 0))
	night.dwarf_favor = int(d.get("dwarf_favor", 20))
	night.favor_gain = int(d.get("favor_gain", 0))
	night.favor_gifted = bool(d.get("favor_gifted", false))
	night.steel_bought = int(d.get("steel_bought", 0))
	night.favor_quest_open = bool(d.get("favor_quest_open", false))
	night.favor_quest_done = bool(d.get("favor_quest_done", false))
	night.cart = bool(d.get("cart", false))
	night.cart_visited = bool(d.get("cart_visited", false))
	night.party_heal_pct = int(d.get("party_heal_pct", 0))
	night.party_floor_pct = int(d.get("party_floor_pct", 0))
	night.breath_used = bool(d.get("breath_used", false))
	night.specials.assign(d.get("specials", []))
	_load_realm_state(d, night)
	night.alarm = int(d.get("alarm", 0))
	night.minutes = int(d.minutes)
	night.site = renamed_site(String(d.site))
	night.home_site = renamed_site(night.home_site)
	var lost_quests: Array[Dictionary] = []  # 없어진 자리에 있던 진행 중 의뢰 핀 (C-320)
	for at: String in d.pins:  # JSON은 숫자를 실수로 돌려줌 → 정수로
		var pin: Dictionary = d.pins[at]
		pin.index = int(pin.get("index", 0))
		pin.level = int(pin.get("level", 1))
		if site_gone(at):
			if is_quest_pin(pin) and not bool(pin.get("done", false)):
				lost_quests.append(pin)
			continue
		if pin.has("site"):
			pin.site = renamed_site(String(pin.site))
		night.pins[renamed_site(at)] = pin
	for key: String in d.loot:
		night.loot[key] = int(d.loot[key])
	night.flags = migrate_site_flags(d.get("flags", {}))
	night.reserved.assign(d.get("reserved", []))
	for at: String in night.pins.keys():  # 옛 저장의 반복 사냥 핀 (C-323: 사냥터도 한 번이면 끝). 이름 붙은 핀은 남김. 이미 한 번 이긴 핀 (index 1↑)은 _one_fight가 끝냄
		var old: Dictionary = night.pins[at]
		if night.held_hunt(at) != "" and String(old.get("kind", "")) == night.held_hunt(at) and int(old.index) == 0 and not bool(old.get("event_battle", false)) and not old.has("title"):
			night.pins.erase(at)
	night.guide_wolf = bool(d.get("guide_wolf", false))
	night.smoke_ready = bool(d.get("smoke_ready", false))
	night.crypt_lamp = bool(d.get("crypt_lamp", false))
	night.village_junk.assign(d.get("village_junk", []))
	night.recruit_points = _kept_sites(d.get("recruit_points", {}))
	night.rescue_pins = _kept_sites(d.get("rescue_pins", {}))
	night.oath_rescues.assign((d.get("oath_rescues", []) as Array).filter(func(info: Dictionary) -> bool: return not site_gone(String(info.get("site", "")))))
	for v in d.get("visited", []):
		if not site_gone(String(v)):
			night.visited.append(String(v))
	if site_gone(String(d.site)):  # 대신 선 자리는 가 본 자리
		night.flags[Flags.SEEN + night.site] = true
		if not night.visited.has(night.site):
			night.visited.append(night.site)
	_load_tally(d, night)
	_one_fight(night)
	_move_hagen(night)
	_into_ring(night, lost_quests)
	for pin in lost_quests:
		night.move_quest_pin(pin)
	return night


## 한 칸에서 이어 싸우던 때의 밤 중단 저장: 남은 전투를 하나로, 이미 한 번 이긴 핀은 끝난 핀으로
const ONE_FIGHT_KINDS: Array[String] = ["bandit", "depot", "ruin", "workshop", "church"]
static func _one_fight(night: NightMapLogic) -> void:
	for at: String in night.pins:
		var pin: Dictionary = night.pins[at]
		var battles: Array = pin.get("battles", [])
		if not ONE_FIGHT_KINDS.has(String(pin.get("kind", ""))) or battles.size() < 2 or bool(pin.get("event_battle", false)) or bool(pin.get("done", false)):
			continue
		if int(pin.index) == 0:
			pin.battles = [WORKSHOP_GROUP if String(pin.kind) == "workshop" else String(battles[0])]
		else:
			night.fight.settle_old(pin, at)


## 하겐이 서 3칸에 있던 때의 밤 중단 저장: 아직 안 싸웠으면 북쪽 산길로 옮김
static func _move_hagen(night: NightMapLogic) -> void:
	var pin: Dictionary = night.pins.get(PACK_SITE, {})
	if String(pin.get("oath_rescue", "")) != "h_bram" or bool(pin.get("done", false)) or night.site == PACK_SITE:
		return
	night.pins.erase(PACK_SITE)
	pin.site = HAGEN_SITE
	night.pins[HAGEN_SITE] = pin
	night.recruit_points.erase(PACK_SITE)
	night.recruit_points[HAGEN_SITE] = "oath:h_bram"
	night.flags[Flags.SHOWN + HAGEN_SITE] = true


## 원 바깥에 있던 때의 밤 중단 저장: 바깥 핀은 치우고 (이어질 의뢰는 안쪽으로), 바깥에 서 있었으면 성에서 이어 감
static func _into_ring(night: NightMapLogic, lost_quests: Array[Dictionary]) -> void:
	if not night.ringed:
		return
	for at: String in night.pins.keys():
		var pin: Dictionary = night.pins[at]
		if night.ring_open(at) or String(pin.get("kind", "")) == "baron":
			continue
		if is_quest_pin(pin) and not bool(pin.get("done", false)):
			lost_quests.append(pin)
		night.pins.erase(at)
	if not night.ring_open(night.home_site):
		night.home_site = night.castle()
	if not night.ring_open(night.site):
		night.site = night.castle()


## 영지 사건 · 포탈 · 서브 퀘스트
static func _load_realm_state(d: Dictionary, night: NightMapLogic) -> void:
	night.siege_site = String(d.get("siege_site", ""))
	night.siege_result = String(d.get("siege_result", ""))
	night.baron = d.get("baron", {})
	night.baron_pushed = bool(d.get("baron_pushed", false))
	night.east_wins = int(d.get("east_wins", 0))
	night.trap_night = bool(d.get("trap_night", false))
	night.trap_cleared = bool(d.get("trap_cleared", false))
	night.checkpoint_slain = bool(d.get("checkpoint_slain", false))
	night.west_only = bool(d.get("west_only", false))
	night.bram_id = String(d.get("bram_id", ""))
	night.side_state = (d.get("side_state", {}) as Dictionary).duplicate(true)
	night.blueprints_owned.assign(d.get("blueprints_owned", []))
	night.portal_on = bool(d.get("portal_on", (d.get("flags", {}) as Dictionary).keys().any(func(k: String) -> bool: return k.begins_with(Flags.BASE_OPEN))))  # 옛 저장 (횟수로 적던 때): 이은 마을이 있으면 됨
	for key: String in d.get("stock_have", {}):
		night.stock_have[key] = int(d.stock_have[key])
	for key: String in d.get("stock_spent", {}):
		night.stock_spent[key] = int(d.stock_spent[key])


## 이 밤에 센 것
static func _load_tally(d: Dictionary, night: NightMapLogic) -> void:
	night.wagon = bool(d.get("wagon", false))
	night.wagon_cut = float(d.get("wagon_cut", 0.0))
	night.suspicion_cut = int(d.get("suspicion_cut", 0))
	night.quest_kills = (d.get("quest_kills", {}) as Dictionary).duplicate()
	night.quest_humans = int(d.get("quest_humans", 0))
	night.quest_church = int(d.get("quest_church", 0))
	night.quest_rescued = int(d.get("quest_rescued", 0))
	night.base_rested = bool(d.get("base_rested", false))
	night.blood_return_left = int(d.get("blood_return_left", 0))
	night.walked = _kept_sites(d.get("walked", {}))
	night.sun_hits = int(d.get("sun_hits", 0))
	night.wins = int(d.get("wins", 0))
	night.move_mult = float(d.get("move_mult", 1.0))
	night.party_level = float(d.get("party_level", 1.0))
	night.party_power = float(d.get("party_power", 0.0))
	night.party_weakest = float(d.get("party_weakest", 1.0))
	night.night_length = int(d.get("night_length", night.night_length))
	night.sun_grace = int(d.get("sun_grace", 0))
	night.no_fog = bool(d.get("no_fog", false))
	night.dread_drop = int(d.get("dread_drop", 0))
	night.revealed = int(d.get("revealed", 0))
	night.suspicion = int(d.get("suspicion", 0))
	night.notes.assign(d.get("notes", []))
	night.drank_traveler = bool(d.get("drank_traveler", false))
	night.captives.assign(d.get("captives", []))
	night.loyalty_change = int(d.get("loyalty_change", 0))
	night.stage = int(d.get("stage", 1))
	night.traveler_cut = int(d.get("traveler_cut", 0))
	for s: Dictionary in d.get("sup_found", []):
		night.sup_found.append({"star": int(s.star), "fit": String(s.fit), "name": String(s.name)})


## 키가 자리 ("<자리>" · 길 "<자리>|<자리>")인 표에서 없어진 자리 (C-320)를 뺌
static func _kept_sites(table: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for key: String in table:
		if not Array(key.split("|")).any(func(id: String) -> bool: return site_gone(id)):
			out[key] = table[key]
	return out


## 자리가 없어져도 이 밤에 이어져야 하는 핀 (C-320): 거점 의뢰 · 진행 중 서브 퀘스트의 다음 단계.
## 동료 사연 · 구출은 줄기 · 정해진 자리라 없어지지 않음
static func is_quest_pin(pin: Dictionary) -> bool:
	return String(pin.get("kind", "")) in ["base_quest", "side_fight"] or pin.has("side_clue")


## 없어진 자리의 의뢰 핀을 같은 조건의 남은 자리로 (C-320). 못 고르면 대신 설 자리
func move_quest_pin(pin: Dictionary) -> void:
	var to: String = ""
	if String(pin.kind) == "base_quest":
		to = pins_maker.base_quest_site(String(pin.get("base", "")))
	elif pin.has("side_clue"):
		to = pins_maker.side_site({"realm": String(pin.side_clue), "kind": "twig", "kmin": 1, "kmax": 23})
	elif SIDE_FIGHTS.has(String(pin.get("side", ""))):
		to = pins_maker.side_site(SIDE_FIGHTS[String(pin.side)])
	if to == "" or to == site:
		to = renamed_site(String(pin.site))
	if site_role(to) != "" or not site_open(to):  # 거점 · 강적 자리는 덮지 않음 (서브 퀘스트는 다음 밤에 다시 놓임)
		return
	pin.site = to
	pins[to] = pin
	if String(pin.kind) == "base_quest":
		flags[Flags.SHOWN + to] = true


## 글 이벤트 효과 값: 정수 그대로, 단계별 배열이면 지금 영지 단계 값 (C-050)
func staged(value: Variant) -> int:
	if value is Array:
		var list: Array = value
		return int(list[clampi(stage - 1, 0, list.size() - 1)]) if not list.is_empty() else 0
	return int(value)


# ── 잔가지 끝 보상 · 숨은 자리 (C-117 · C-112 ⑦) ─────────────

## 숨은 자리 6 + 전용 재료 자리 5 (core = 동료, 옆 칸에 서면 드러남, find_core) (C-176, field-play.md 16장): 띠마다 정해진 숨은 칸 (지도 kind hidden · role hidden_<id>) + 숨은 길. 단서 깃발 (heard:<id> 소문 · map:<id> 지도)이 없으면
## 그리지도 이동하지도 않음 (안개가 걷혀도). 단서를 얻으면 1막 내내 보임 · 안 닫힘. 그 칸에 지키는 무리 핀 (자리 레벨 +2) → 여는 조건이 맞으면 싸움 → 이기면 보상, cleared:<id>.
## site 숨은 칸 · band 띠 · open 여는 조건 ("" 없음 · solo 영주 혼자 · midnight 0~2시 · item:<아이템> 1개 씀 · companion:<동료 id>|<자원>:<수> 동료가 파티에 또는 자원을 씀, blacksmith = 볼크) ·
## lock 조건이 안 맞을 때 핀 창 한 줄 · rumor 소문 문장 (마을 소문 · 희귀 보상) · clues 단서 (설명용)
static var HIDDEN: Dictionary = ActGoods.deep(GameText.dict("night_map_logic", "HIDDEN"))
## 일지 (J) 「숨은 자리」 칸 6 (C-176): [{id, name, state: "unknown" 물음표 · "known" 단서 · "cleared" 깸, band, realm, lock}]
static func hidden_rows(all_flags: Dictionary) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for id: String in HIDDEN:
		var h: Dictionary = HIDDEN[id]
		var state: String = "cleared" if all_flags.has(Flags.CLEARED + id) else ("known" if all_flags.has(Flags.HEARD + id) or all_flags.has(Flags.MAP + id) else "unknown")
		rows.append({"id": id, "name": String(h.name), "state": state, "band": int(h.band), "realm": String(h.realm), "lock": String(h.get("lock", "")), "core": String(h.get("core", ""))})
	return rows


## 전용 재료를 아직 못 찾은 합류한 동료 (CoreHunt.wanted, 밤을 만들 때 · 지도 화면을 열 때 채움)
var core_wanted: Array[String] = []
## 방금 드러난 옆길의 한 줄 ("" = 없음). 화면이 「!!」로 보여 주고 비움
var core_line: String = ""


## 전용 재료의 숨은 자리 바로 옆 칸에 서 있으면 옆길이 드러남 (그 칸의 싸움 · 고르기를 끝낸 뒤). 새로 드러났으면 true
func find_core() -> bool:
	if core_wanted.is_empty() or returned or is_waiting_battle() or instant_asking() or choice_asking() or fights_on_arrival(pin_here()):
		return false
	for near: String in neighbor_list(site):
		var id: String = hidden_id_of(near)
		var named: String = String((HIDDEN.get(id, {}) as Dictionary).get("core", ""))
		if named == "" or not core_wanted.has(named) or hidden_known(id):
			continue
		core_line = CoreHunt.line(named, party_ids.any(func(u: String) -> bool: return core_ids.get(u, "") == named))
		flags[Flags.SHOWN + near] = true  # 다음 밤에 둘레가 안개여도 그 자리는 보임
		reveal_hidden(id, "옆길을 찾았다 — %s" % String(HIDDEN[id].name))
		return true
	return false


## 유닛 id → 이름 있는 동료 id (누가 말하나)
var core_ids: Dictionary = {}


## 그레이 길잡이 (C-176): 파티에 있으면 숨은 칸 바로 옆에 들어설 때 단서 없이도 드러남
const HIDDEN_GUIDE: String = "h_grey"


## 숨은 칸이 지도에 드러났나 (단서를 얻었거나 깼음). 숨은 칸이 아니면 늘 true
func hidden_shown(site_id: String) -> bool:
	if site_kind(site_id) != "hidden":
		return true
	var id: String = hidden_id_of(site_id)
	return id != "" and hidden_known(id)


## 숨은 칸 → 숨은 자리 id ("" = 숨은 칸 아님)
func hidden_id_of(site_id: String) -> String:
	var role: String = site_role(site_id)
	return role.trim_prefix("hidden_") if role.begins_with("hidden_") else ""


## 단서를 얻었나 (소문 · 지도) 또는 깼나
func hidden_known(id: String) -> bool:
	return flags.has(Flags.HEARD + id) or flags.has(Flags.MAP + id) or flags.has(Flags.CLEARED + id)


## 단서 하나를 얻음 → 숨은 칸 · 숨은 길이 드러남 + 세바스 한 줄 (이미 알면 아무것도 안 함). why = 단서 한 줄 (그 앞에 띄움)
func reveal_hidden(id: String, why: String = "") -> bool:
	if not HIDDEN.has(id) or hidden_known(id) or (ringed and not (HIDDEN[id] as Dictionary).has("core")):  # 1막에는 전용 재료 옆길만
		return false
	flags[Flags.HEARD + id] = true
	path_cache.clear()
	home_cache.clear()
	var h: Dictionary = HIDDEN[id]
	if why != "":
		message.emit(why)
	if not h.has("core"):
		message.emit("세바스: 「%s」 — 지도에 표시해 두었습니다. (%d띠 · %s)" % [String(h.name), int(h.band), String(((NightMapData.REALMS as Dictionary).get(site_realm(String(h.site)), {}) as Dictionary).get("short", ""))])
	if not west_only and site_open(String(h.site)):
		pins_maker.place_hidden_pin(id)
	return true


## 단서 없는 숨은 자리 하나에 소문 (희귀 보상). 전용 재료 자리는 옆 칸에 서야만 (find_core). 다 드러났으면 ""
func reveal_hidden_clue() -> String:
	var left: Array[String] = hidden_unknown()
	if left.is_empty():
		return ""
	var id: String = left[rng.randi_range(0, left.size() - 1)]
	reveal_hidden(id, "길 끝 바위에 누군가 새겨 둔 글: " + String(HIDDEN[id].rumor))
	return "숨은 자리 소문 — %s" % String(HIDDEN[id].name)


## 아직 단서가 없는 숨은 자리
func hidden_unknown() -> Array[String]:
	var left: Array[String] = []
	if ringed:
		return left
	for id: String in HIDDEN:
		if not hidden_known(id) and not (HIDDEN[id] as Dictionary).has("core"):
			left.append(id)
	return left


## 숨은 자리 여는 조건이 안 맞는 이유 ("" = 열림)
func hidden_lock_reason(id: String) -> String:
	var h: Dictionary = HIDDEN.get(id, {})
	var open: String = String(h.get("open", ""))
	var ok: bool = true
	if open == "solo":
		ok = party_ids.all(func(u: String) -> bool: return u == "lord")
	elif open == "midnight":
		var hour: int = ((start_clock + minutes) / 60) % 24
		ok = hour >= rules.hidden_midnight_from and hour < rules.hidden_midnight_to
	elif open.begins_with("item:"):
		var item: String = open.get_slice(":", 1)
		ok = int(stock_have.get(item, 0)) - int(stock_spent.get(item, 0)) >= 1
	elif open.begins_with("steel:"):
		ok = int(stock_have.get("steel", 0)) - int(stock_spent.get("steel", 0)) >= int(open.get_slice(":", 1))
	elif open.begins_with("companion:"):
		var unit: String = open.get_slice(":", 1).get_slice("|", 0)
		var res: String = open.get_slice("|", 1)
		ok = in_party(unit) or int(stock_have.get(res.get_slice(":", 0), 0)) - int(stock_spent.get(res.get_slice(":", 0), 0)) >= int(res.get_slice(":", 1))
	return "" if ok else String(h.get("lock", "닫혀 있다"))


const HIDDEN_LEVEL_UP: int = 2


