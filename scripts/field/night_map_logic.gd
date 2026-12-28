class_name NightMapLogic
extends RefCounted
## 밤 지도 한 밤의 규칙 (C-049, field-play.md · field.md). 화면을 모르기 때문에 테스트에서 그대로 돌릴 수 있다.
## 웹으로 치면 화면 없는 상태 스토어: 화면(night_map_scene.gd)은 이걸 읽어 그리고, 누르면 함수를 부른다.
##
## 사용 흐름 (화면 쪽):
##   place_pins() — 밤 시작에 한 번 (튜토리얼 3~5일은 고정 핀, 그 뒤로는 무작위)
##   travel_minutes(자리) / can_move(자리) → move_to(자리) — 길로 이어진 옆 자리로 한 칸 (C-085), 시계가 그만큼 흐름.
##     도착하면 바로: 전투 핀은 곧장 전투 · 보물은 바로 받음 · 나머지는 pin_options()가 핀 창에 바로
##   pin_options() → act(id) — 도착한 핀에서 할 일 (선택지 · 채집 · 더 털기 …)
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

const BATTLE_KINDS: Array[String] = ["beast", "bandit", "ruin", "church", "boss", "elite", "wanted", "wolfpack", "caravan", "convoy", "depot", "workshop", "siege", "baron", "patrol", "rescue", "dwarf_quest", "base_quest", "ambush", "core", "side_fight"]
const KIND_NAMES: Dictionary = {"beast": "짐승 무리", "bandit": "도적 야영지", "ruin": "유적 · 예배당", "church": "교회 야영지",
	"traveler": "나그네", "event": "글 이벤트", "gather": "채집", "treasure": "보물", "boss": "강한 몹",
	"elite": "강적 무리", "wanted": "현상수배 정예", "wolfpack": "늑대 무리 이동", "caravan": "상단 행렬", "convoy": "포로 호송대",
	"breath": "숨 고르기", "spring": "피의 샘", "altar": "달빛 제단", "peddler": "떠돌이 행상", "lost": "길 잃은 사람", "grave": "무덤 도굴꾼", "trap": "함정 숲길",
	"scout": "드워프 국경 정찰", "depot": "드워프 보급 창고", "abduct": "종족 마을", "workshop": "드워프 공방", "siege": "포위된 거점", "baron": "남작군 ⚑", "patrol": "순찰대", "dwarf_quest": "드워프 의뢰", "black_cart": "어둠의 상인 「검은 마차」",
	"rescue": "영입 쪽지 전투", "rescue_wait": "붙잡힌 사람 (?)", "ambush": "기습",
	"village_task": "마을의 부탁", "core": "핵심부 결전", "clue": "흔적", "trap_box": "수상한 상자", "side": "서브 퀘스트", "side_fight": "서브 퀘스트 전투",
	"base": "포탈 거점", "base_quest": "거점 의뢰", "twig_small": "잔가지 끝 · 작은 보상", "twig_good": "잔가지 끝 · 좋은 보상", "twig_great": "잔가지 끝 · 아주 좋은 보상"}
## 핀 아이콘 묶음 (C-053 · C-141): ⚔ 사냥 · ☠ 강적 · 👤 사람 · ⛺ 쉼터 · ? 수수께끼 · ♛ 강한 몹 · ✦ 서브 퀘스트 (⚔ 조우 · 다음 단계 자리)
const PIN_GROUPS: Dictionary = {"beast": "hunt", "bandit": "hunt", "ruin": "hunt", "church": "hunt", "wolfpack": "hunt", "caravan": "hunt", "patrol": "hunt",
	"wanted": "elite", "elite": "elite", "workshop": "elite", "depot": "elite", "siege": "elite", "baron": "elite", "rescue": "elite", "rescue_wait": "people", "ambush": "hunt", "dwarf_quest": "elite", "base_quest": "elite", "black_cart": "rest",
	"traveler": "people", "convoy": "people", "lost": "people", "abduct": "people", "village_task": "side",
	"breath": "rest", "spring": "rest", "altar": "rest", "gather": "rest", "treasure": "rest", "peddler": "rest", "base": "rest",
	"twig_small": "rest", "twig_good": "rest", "twig_great": "rest",
	"event": "mystery", "grave": "mystery", "trap": "mystery", "scout": "mystery", "clue": "mystery", "trap_box": "side", "boss": "boss", "core": "boss", "side": "side", "side_fight": "side"}
const GROUP_ICONS: Dictionary = {"hunt": "⚔", "elite": "☠", "people": "👤", "rest": "⛺", "mystery": "?", "boss": "♛", "side": "✦"}
const GROUP_NAMES: Dictionary = {"hunt": "사냥", "elite": "강적", "people": "사람", "rest": "쉼터", "mystery": "수수께끼", "boss": "강한 몹", "side": "서브 퀘스트"}
## 잔가지 끝 핀 (C-117): 길이 1 · 2 · 3칸 → 등급
const TWIG_KINDS: Array[String] = ["twig_small", "twig_good", "twig_great"]
## 드워프 핀 (분노가 오름, C-053 ⑤)
## 건드리면 드워프가 등을 돌리는 자리 (한 번만 셈)
const DWARF_ANGRY: Array[String] = ["scout", "depot", "abduct", "workshop"]
const DWARF_KINDS: Array[String] = ["scout", "depot", "abduct", "workshop"]
## 종족 마을 id → 마을 데이터 (C-112 ⑤ · ⑥). 지도에서는 그 영지 첫 포탈 거점 자리 (자리의 village, C-117). 마을 핀은 늘 있음 (적대 · 점령은 flags hostile: · occupied:<마을 id>)
const VILLAGES: Dictionary = {"dwarf_village": "res://data/villages/dwarf_village.tres", "wolf_village": "res://data/villages/wolf_village.tres", "goblin_market": "res://data/villages/goblin_market.tres", "wraith_abbey": "res://data/villages/wraith_abbey.tres"}
## 현상수배 정예 (C-053 ⑦ · C-085: 자리마다). 이름은 임시 (writer 몫). 한 번 잡으면 끝 (flags "wanted:<id>").
## 나오는 자리 = 지도에서 wanted가 그 id인 자리 (tools/make_frontier.gd FIXED). 그런 자리가 없는 줄은 지도에 안 나옴 (기획 확인 중)
const WANTED: Array[Dictionary] = [
	{"id": "black_powder", "name": "검은 화약", "group": "bandit_raider|powder_bandit|powder_bandit", "level": 10, "gold": 120},
	{"id": "iron_howl", "name": "쇠울음", "group": "were_scout|were_scout|wolf", "level": 11, "gold": 180},
	{"id": "rust_beard", "name": "녹슨 수염", "group": "dwarf_shield|dwarf_gunner|turret", "level": 12, "gold": 200},
	{"id": "one_eye", "name": "외눈 그르렁", "group": "wolf|sigil_wolf|wolf", "level": 4, "gold": 60},
	{"id": "red_ledger", "name": "붉은 장부", "group": "bandit|bandit_accountant|bandit_archer", "level": 4, "gold": 80},
]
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
## 동 문지기 금니 바르그를 쓰러뜨리면 보는 글 장면 (C-133)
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
## 서장 (C-139 · C-146, RunState가 넣음): 서 줄기 1~5칸 한 줄 · 분노 멈춤 · 송곳니 굴은 브람이 파티에 있어야
var west_only: bool = false
const WEST_ONLY_LINE: String = "세바스: 오늘은 서쪽만 보시지요. 다른 땅의 주인들은 나중에 인사드리러 가셔도 됩니다."
## 서장 (C-146): 서쪽 줄기 1~5칸 + 성만. 옆길 (가지 · 잔가지) · 6칸 너머는 안개 장벽 · 앞 칸 일을 끝내야 다음 칸이 열림 (대사 가안)
const PROLOGUE_TRUNK: int = 5
const PROLOGUE_SIDE_LINE: String = "세바스: 오늘은 이 길만 따라가시지요. 옆길은 나중에 보셔도 됩니다."
const PROLOGUE_LOCK_LINE: String = "세바스: 앞의 일부터 끝내시지요."
## 처음 가는 길 (first_way): 가 본 길이 없어 자동 이동이 안 되는 먼 자리 — 칸 수 · 한 칸씩 갈 때 시간
const FIRST_WAY_LINE: String = "처음 가는 길 — 빛나는 옆 칸부터 한 칸씩 (%d칸 · %s)"
const FANG_SITE: String = "w_t5"
var bram_id: String = ""
## 서브 퀘스트 (C-141): 런이 밤 시작에 넘겨 줌 — 퀘스트 id → {status ("" 아직 · "active" · …), step, passes}. 이 밤 한 일은 flags "side:<id>:…"로
var side_state: Dictionary = {}
## 영지에 이미 있는 장인 종류 (RunState가 넣음, C-054: 한 종류 한 명 · 잃으면 다시 나옴)
var artisans_owned: Array[String] = []
## 이미 가진 설계도 (C-307): 행상이 같은 것을 또 팔지 않게
var blueprints_owned: Array[String] = []
## 포탈 건물 (C-171): 한 밤 건너가기 최대 (0 = 건물 없음) · 남은 횟수. RunState가 set_portal_level로 넣음
var portal_hops_max: int = 0
var portal_hops_left: int = 0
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
## 핀 사이 이동 시간 배율 (칙령 달빛 걸음 −10% · 그림자 4장 −20%, C-047)
var move_mult: float = 1.0
var sun_grace: int = 0
var no_fog: bool = false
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
var _path_cache: Dictionary = {}
## 영지 → 문지기의 줄기 칸
var _gate_k: Dictionary = {}
## 보이는 자리 캐시 (visible_sites)
var _vis_cache: Dictionary = {}
## 밤을 끝낼 곳까지의 길 캐시 (지나온 길 절반 기준): {key, dist, came, root}
var _home_cache: Dictionary = {}
## 자동 이동 길 캐시 (C-174): {key, result}
var _auto_cache: Dictionary = {}
var _first_cache: Dictionary = {}  # first_way (처음 가는 길) 기억
## 이 밤 자동 이동으로 지나친 보물 · 잔가지 끝 (기록 줄)
var passed_treasure: int = 0


var fight: NightFight


var pins_maker: NightPins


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


# ── 조회 ──────────────────────────────────────────────

## 지금 시각 "21:30"
func clock_text(at: int = -1) -> String:
	var total: int = (start_clock + (minutes if at < 0 else at)) % (24 * 60)
	return "%02d:%02d" % [total / 60, total % 60]


func is_dawn() -> bool:
	return minutes >= night_length


func is_waiting_battle() -> bool:
	return not fight._battle.is_empty()


func site_open(site_id: String) -> bool:
	return not map.site(site_id).is_empty()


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
	return site_id == _castle() or site_id == home_site or flags.has("seen:" + site_id)


## 처음부터 지도에 아이콘이 보이는 자리 (C-117): 포탈 거점 · 경계 강적 · 문지기 · 핵심부. 안개 속이어도 그려짐 (가는 길은 안개)
func site_marked(site_id: String) -> bool:
	return NightMapData.MARKED_ROLES.has(site_role(site_id))


## 지도에 보이나 (C-085 안개 · C-097): 가 본 자리 + 거기서 길로 2칸 (서 · 짙은 숲은 바로 옆 1칸) + 피 냄새 · 정찰로 드러낸 자리.
## flags에 남으니 한 번 보인 자리는 1막 동안 계속 보임. 칙령 「그림자 군주」면 다 보임
func site_visible(site_id: String) -> bool:
	return visible_sites().has(site_id)


## 지금 보이는 자리 모두 {자리: true}. 가 본 자리들에서 한꺼번에 퍼뜨려 계산하고 깃발이 바뀔 때까지 기억 (자리 600여 곳을 하나씩 세면 이동마다 멈칫함)
func visible_sites() -> Dictionary:
	if is_same(_vis_cache.get("flags"), flags) and int(_vis_cache.get("size", -1)) == flags.size() and String(_vis_cache.get("home", "")) == home_site and bool(_vis_cache.get("no_fog", false)) == no_fog and bool(_vis_cache.get("west_only", false)) == west_only:
		return _vis_cache.sites
	var found: Dictionary = {}
	var steps: Dictionary = {}  # 자리 → 가장 가까운 가 본 자리까지 칸 수
	var frontier: Array[String] = []
	for s in map.sites:
		var id: String = String(s.id)
		if not hidden_shown(id):  # 숨은 칸 (C-176): 단서 전엔 안개가 걷혀도 · 「그림자 군주」로도 안 보임
			continue
		if no_fog or flags.has("shown:" + id):
			found[id] = true
		if site_seen(id):
			found[id] = true
			steps[id] = 0
			frontier.append(id)
	var far: int = maxi(rules.sight_steps, sight_in("west"))
	for i in range(1, far + 1):
		var next: Array[String] = []
		for cur in frontier:
			for other: String in _neighbor_list(cur):
				if steps.has(other) or not hidden_shown(other):
					continue
				steps[other] = i
				next.append(other)
				if i <= sight_of(other):
					found[other] = true
		frontier = next
	if west_only:  # 서장 (C-146): 성 · 서 줄기 1~5칸만 보임
		for id: String in found.keys():
			if not prologue_site(id):
				found.erase(id)
	_vis_cache = {"flags": flags, "size": flags.size(), "home": home_site, "no_fog": no_fog, "west_only": west_only, "sites": found}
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
		if String(pins[at].kind) == "wolfpack" and at != site and not bool(pins[at].get("done", false)):
			pins.erase(at)
	changed.emit()


## 길로 이어진 이웃 자리 (막힌 길도 포함)
func _road_neighbors(at: String) -> Array[String]:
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
func _neighbor_list(at: String) -> Array:
	if _neighbor_cache.is_empty():
		_road_neighbors(at)
	return _neighbor_cache.get(at, [])


## 길로 n칸 안의 자리 (가까운 순, 자기 자신 빼고)
func sites_within(at: String, steps: int) -> Array[String]:
	var found: Array[String] = []
	var frontier: Array[String] = [at]
	for i in steps:
		var next: Array[String] = []
		for cur in frontier:
			for other in _road_neighbors(cur):
				if other != at and not found.has(other):
					found.append(other)
					next.append(other)
		frontier = next
	return found


func _visible_count() -> int:
	return visible_sites().size()


## 밤을 끝낼 수 있는 곳 (C-117): 성 + 열린 포탈 거점
func home_targets() -> Array[String]:
	var list: Array[String] = [_castle()]
	for at in map.sites_by_role("base"):
		if base_open(at):
			list.append(at)
	return list


## 그 자리에서 (지나온 길 절반 기준으로) 가장 가까운 성 · 열린 거점 ("" = 길 없음)
func nearest_home(at: String) -> String:
	return String(_home_paths().root.get(at, ""))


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
	var key: int = walked.size() * 100000 + flags.size()  # 지나온 길 · 깃발 (거점 열림 · 적대)이 바뀌면 다시 (같은 수로 바뀌는 점령 · 문지기는 _home_cache.clear())
	if int(_home_cache.get("key", -1)) == key:
		return _home_cache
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
	_home_cache = {"key": key, "dist": dist, "came": came, "root": root}
	return _home_cache


func _road_key(a: String, b: String) -> String:
	return a + "|" + b if a < b else b + "|" + a


## 길 하나의 시간: 이 밤 지나온 길이면 return_ratio (30분 → 15분, C-118)
func _road_cost(a: String, b: String, road_minutes: int) -> int:
	return ceili(road_minutes * rules.return_ratio) if walked.has(_road_key(a, b)) else road_minutes


## 포탈 거점이 열렸나 (C-117): 마을 일을 풀었거나 점령한 마을. 적대 마을은 닫힘
func base_open(site_id: String) -> bool:
	var vid: String = village_id(site_id)
	if vid != "":
		if flags.has("occupied:" + vid):
			return true
		if flags.has("hostile:" + vid):
			return false
	if int(flags.get("base_closed:" + site_id, 0)) >= day:  # 포위 · 반격으로 닫힌 포탈 (C-119): 그날 밤까지
		return false
	return flags.has("base_open:" + site_id)


## 거점의 포탈을 엶 (1막 동안)
func _open_base(site_id: String) -> void:
	if site_role(site_id) != "base" or flags.has("base_open:" + site_id):
		return
	flags["base_open:" + site_id] = true
	message.emit("%s의 포탈이 열렸다! %s, 여기서 밤을 끝낼 수 있다." % [String(map.site(site_id).name), "성의 포탈을 고치면 여기서 출발할 수 있고"])
	var realm: String = site_realm(site_id)
	if realm != "" and _band_key_base(realm) == site_id:  # 띠 2 열쇠 (C-163)
		_note_familiar(realm, 2)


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
	if not site_open(to):
		return "없는 자리"
	if instant_asking():  # 즉결 (C-163): 도착한 무리 앞 — 도망 없음
		return INSTANT_ASK_LINE
	if choice_asking():  # 꼭 골라야 하는 글 이벤트 (C-310)
		return choice_line()
	if west_only and String(map.site(to).get("kind", "")) != "castle" and site_realm(to) != "west":  # 서장 (C-139): 안개 장벽
		return WEST_ONLY_LINE
	if not prologue_site(to):  # 서장 (C-146): 서쪽 옆길 · 6칸 너머도 안개 장벽
		return PROLOGUE_SIDE_LINE
	if prologue_locked(to):  # 서장 (C-146): 앞 칸 일부터
		return PROLOGUE_LOCK_LINE
	if fang_too_early() and to == FANG_SITE:  # 새 이야기 (C-228)
		return TOO_EARLY_LINE
	if west_only and to == FANG_SITE and (bram_id == "" or not party_ids.has(bram_id)):  # 서장: 송곳니 굴은 브람과 함께
		return "브람 없이는 못 이깁니다 — 출발 준비에서 넣으세요"
	if not site_visible(to):
		return "안개 너머 — 가 본 자리 옆까지만 보임"
	if step_minutes(to) < 0 and two_step_mid(to) != "":  # 마차 두 칸 (C-112 ③)
		return ""
	if step_minutes(to) < 0:
		var roads: Array[Dictionary] = _roads_between(site, to)
		if roads.is_empty():
			return "먼 자리 — 누르면 가 본 자리를 따라 가는 길 미리보기"
		if sus.blocked_road == _road_key(site, to):
			return CROSS_LINE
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
func _fights_on_arrival(pin: Dictionary) -> bool:
	if pin.is_empty() or not is_battle_pin(pin) or int(pin.get("index", 0)) != 0 or bool(pin.get("freed", false)):
		return false
	if pin.has("intro"):
		return true
	if pin.has("hidden_reward") and hidden_lock_reason(String(pin.hidden_reward)) != "":  # 숨은 자리: 여는 조건이 안 맞으면 핀 창 한 줄 (C-176)
		return false
	if String(pin.kind) == "core" or pin.has("story"):  # 결전 · 글 핀 (서브 퀘스트 · 옛 저장의 몰린 사냥꾼)은 확인하고 시작
		return false
	return String(pin.kind) != "boss" or strong_lock_reason(_pin_site(pin)) == ""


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


## 한 번에 받는 피 (나그네 · 글 이벤트 · 호송대 · 송곳니 · 숨은 자리). 실제로 받은 양
func _gain_blood(amount: int) -> int:
	var gain: int = blood_gain(amount)
	if gain > 0:
		_add_loot("blood", gain, amount)
	return gain


## 나그네에게서 직접 마신 피: 밤 피 비율 (C-321)을 곱하지 않고 적힌 만큼 다 받음. 뒤에 얻는 피의 셈이 어긋나지 않게 비율 전 양으로도 쌓음
func _gain_drink(amount: int) -> int:
	_add_loot("blood", amount, roundi(amount / blood_share(rules)))
	return amount


## 파티에 그 능력이 있나: 그 유닛 또는 그 직업의 모험가
func in_party(unit_id: String) -> bool:
	return party_ids.any(func(id: String) -> bool: return id == unit_id or Units.template_of(id) == unit_id)  # 모험가는 직업 틀로 (전사 = 볼크의 능력, C-099)


## 이 길로 갈 수 있나 (C-117): 문지기 (17칸)를 쓰러뜨리기 전엔 그 영지 안쪽 (18칸부터 · 거기 붙은 가지)으로 들어가는 길이 모두 막힘.
## 다른 영지에서 안쪽 4띠로 이어지는 길도 같이 막음 (문지기를 돌아갈 수 없게). 숨은 길 (C-176)은 숨은 칸이 드러나야
func road_open(road: Dictionary) -> bool:
	if String(road.get("kind", "")) == "hidden" and not (hidden_shown(String(road.a)) and hidden_shown(String(road.b))):
		return false
	if sus.blocked_road != "" and _road_key(String(road.a), String(road.b)) == sus.blocked_road:  # 은 십자가 (C-162)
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
	return flags.has("gate:" + realm)


func _clear_gate(realm: String) -> void:
	flags["gate:" + realm] = true
	_path_cache.clear()
	_home_cache.clear()
	message.emit("문지기가 쓰러졌다. %s 안쪽 길이 열렸다." % String(NightMapData.REALMS.get(realm, {}).get("short", "")))
	_note_familiar(realm, 3)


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
	for near in _neighbor_list(site_id):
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
			return (_band_elite[realm] as Array).any(func(id: String) -> bool: return flags.has("slain:" + id))
		2:
			var base: String = _band_key_base(realm)
			return base != "" and flags.has("base_open:" + base)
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
			key = String(map.strong.get(ids[0], {}).get("name", "경계 강적")) if not ids.is_empty() else "경계 강적"
		2:
			key = "바깥 거점"
		3:
			var gates: Array[String] = map.sites_by_role("gate", realm)
			key = String(map.strong.get(gates[0], {}).get("name", "문지기")) if not gates.is_empty() else "문지기"
	return "처음 걷는 땅 — %s 넘으면 이 땅의 사냥은 맡길 수 있습니다" % BattleTypes.josa(key, "을", "를")


## 이 핀 전투의 [자동] 잠금 이유 ("" = 켤 수 있음): 강한 몹 · 결전 · 서장 전투 · 익숙하지 않은 땅
func auto_lock_text(pin: Dictionary, lesson: int = 0) -> String:
	if String(pin.get("kind", "")) in ["boss", "core"] or lesson != 0 or pin.has("oath_rescue"):
		return AUTO_LOCK_HARD
	return familiar_key_text(_pin_site(pin))


## 열쇠를 넘음 → 알림 한 줄 + 화면이 세바스 first_familiar (처음 한 번)
func _note_familiar(realm: String, band: int) -> void:
	var text: String = "%s %s — 익숙해진 땅. [자동]을 쓸 수 있습니다." % [String(NightMapData.REALMS.get(realm, {}).get("short", realm)), BAND_NAMES[band]]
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
	return pin_here().has("village_after") or must_choose_event(pin_here()) != null  # 부탁 전투 뒤 고르기 (C-322)도


## 고르기 전에 떠나려 할 때 한 줄
func choice_line() -> String:
	return "여기서 어떻게 할지 먼저 고르세요" if pin_here().has("village_after") else CHOICE_ASK_LINE


## 그 핀이 꼭 골라야 하는 글 이벤트면 그 이벤트, 아니면 null
func must_choose_event(pin: Dictionary) -> NightEventData:
	if pin.is_empty() or not pin.has("event") or not String(pin.get("kind", "")) in ["traveler", "event", "lost", "grave", "trap", "side"]:
		return null
	var ev: NightEventData = _event(String(pin.event))
	return ev if ev != null and ev.must_choose else null


## from에서 모든 자리까지 가장 빠른 길 (열린 길만): {dist: {자리: 분}, came: {자리: 앞 자리}}. 길이 성긴 지도라 줄 세워 퍼뜨림
func _paths(from: String) -> Dictionary:
	if _path_cache.has(from):
		return _path_cache[from]
	if not _path_cache.has("#links"):
		var links: Dictionary = {}  # 자리 → [[이웃, 분]]
		for road in map.roads:
			if road_open(road):
				for pair: Array in [[String(road.a), String(road.b)], [String(road.b), String(road.a)]]:
					if not links.has(pair[0]):
						links[pair[0]] = []
					(links[pair[0]] as Array).append([pair[1], int(road.minutes)])
		_path_cache["#links"] = links
	var all_links: Dictionary = _path_cache["#links"]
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
	_path_cache[from] = found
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
	return SebasErrand.site_note(flags, site_id) if is_battle_pin(pin_at(site_id)) else ""


## 피 냄새로 본 이 핀의 피 양 (남은 전투 적의 피 합). 전투 핀이 아니면 0
func pin_blood(pin: Dictionary) -> int:
	if not is_battle_pin(pin):
		return 0
	var battle_rules: BattleRules = load("res://data/battle/rules.tres")
	var total: int = 0
	var battles: Array = pin.get("battles", [])
	for i in range(int(pin.get("index", 0)), battles.size()):
		for id in String(battles[i]).split("|", false):
			var path: String = "res://data/enemies/%s.tres" % id
			if ResourceLoader.exists(path):
				total += BattleOutcome.stage_blood(load(path), stage, battle_rules)
	return BattleOutcome.blood_step(blood_full, total, blood_share(rules))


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
			lines.append("🌅 해 뜬 뒤에 돌아옴: " + late_note(late_home_at(site_id)))
	else:
		var far: Dictionary = auto_route(site_id) if move_block_reason(site_id).begins_with("먼 자리") else {}  # 먼 칸 = 자동 이동 (C-174)
		if int(far.get("minutes", -1)) >= 0:
			lines.append("%d칸 · %s → %s 도착%s (누르면 미리보기)" % [(far.path as Array).size() - 1, duration_text(int(far.minutes)), clock_text(minutes + int(far.minutes)), " · 🌅" if bool(far.late) else ""])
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
		add.call("mana_ore")
	if battle and bool(s.get("dwarf", false)):
		add.call("rune_stone")
	if battle:
		var kill: Dictionary = {}
		for entry in rules.magic_kill.split("|", false):
			kill[entry.get_slice(":", 0)] = entry.get_slice(":", 1)
		var battles: Array = pin.get("battles", [])
		for i in range(int(pin.get("index", 0)), battles.size()):
			for id in String(battles[i]).split("|", false):
				if kill.has(id):
					add.call(String(kill[id]))
	if String(pin.kind) == "caravan" or (String(pin.kind) == "bandit" and Array(pin.get("battles", [])).size() > 1 and not bool(pin.get("inner_done", false))):
		add.call("alch_oil")
	return list


## 핀 창 재료 줄 (C-169): 「◆ 영혼 재 · ◆ 마석 원석」 (아이콘 자리, 숫자 없음)
func magic_line(site_id: String) -> String:
	return "재료: " + " · ".join(pin_magic(site_id).map(func(id: String) -> String: return "◆ " + TerritoryLogic.resource_name(id)))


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
			lines.append("들어가면 결전 (연속 전투 3: 성벽 → 안뜰 → 영주 · 돌아갈 수 없음)")
		elif String(pin.kind) == "boss":
			lines.append("열림 — 아무 밤에나 도전 (도착하면 바로 전투)")
		elif is_battle_pin(pin):
			lines.append("싸우지 않고 이길 수 있는 약한 무리" if can_instant(pin) else "도착하면 바로 전투")
		if errand_note(site_id) != "":
			lines.append(errand_note(site_id))
		if pin.has("lane") and not bool(pin.lane.get("taken", false)):
			lines.append("오늘 밤의 옆길 — %s 「%s」" % [String(pin.lane.text), String(pin.lane.why)])
		var hint: String = _reward_hint(pin)
		if hint != "":
			lines.append("보상: " + hint)
		if not pin_magic(site_id).is_empty():
			lines.append(magic_line(site_id))
		if String(pin.kind) in ["scout", "depot", "workshop", "dwarf_quest"] or (String(pin.kind) == "abduct" and _village_dwarf(site_id)):  # 드워프 호감 (C-099)
			lines.append("드워프 호감 %d%s" % [favor_now(), "" if String(pin.kind) in ["scout", "dwarf_quest"] else " → %d (약탈)" % clampi(favor_now() + rules.favor_loot, 0, 100)])
		if int(pin.get("index", 0)) > 0 and loot_more_left(pin) > 0:  # 털기 위험 미리 보기 (C-118)
			lines.append("더 털기: " + loot_more_note(pin))
	elif String(s.get("role", "")) == "castle":
		lines.append("성 — 지나갈 수 있음 · [귀환]을 누르면 밤이 끝남")
	elif spent_site(site_id):
		lines.append(SPENT_LINE)
	var role_note: String = role_note(site_id)
	if role_note != "":
		lines.append(role_note)
	if site_id != site:
		var m: int = travel_minutes(site_id)
		lines.append("이동 %s%s" % [duration_text(m) if m >= 0 else "길 없음", (" (지나온 길)" if walked.has(_road_key(site, site_id)) else "")])
		var why: String = move_block_reason(site_id)
		if why.begins_with("먼 자리") and first_way_text(site_id) != "":  # 가 본 길이 없는 먼 자리: 미리보기 대신 먼저 누를 옆 칸
			why = first_way_text(site_id)
		if why != "":
			lines.append(why)
		elif late_home_at(site_id) >= 0:  # C-306: 막지 않고 늦는 시각 · 벌만
			lines.append("🌅 해 뜬 뒤에 돌아옴: " + late_note(late_home_at(site_id)))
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
		if flags.has("cleared:" + hid):
			return "%s — 이미 깼다" % String(HIDDEN[hid].name)
		var lock: String = hidden_lock_reason(hid)
		return "%s — %s" % [String(HIDDEN[hid].name), lock if lock != "" else "지키는 무리가 있다"]
	match String(s.get("role", "")):
		"base":
			if base_open(site_id):
				return "포탈 거점 (열림) — 갈림길에서 여기로 출전 · 여기서 밤을 끝낼 수 있음"
			return "포탈 거점 (닫힘) — 걸어서 닿아 마을 일 (%s)을 풀면 열림" % base_task_text(site_id)
		"elite":
			return "경계 강적 — 쓰러뜨렸다" if flags.has("slain:" + site_id) else "경계 강적의 자리"
		"gate":
			return "문지기 — 쓰러뜨렸다 (안쪽 길 열림)" if gate_cleared(String(s.realm)) else "문지기의 자리 — 쓰러뜨려야 안쪽으로 지나갈 수 있음"
		"core":
			return "핵심부 — %s의 자리 (%s)" % [String(map.finale.get(String(s.realm), {}).get("lord", "이 영지 주인")), "여기서 이기면 1막 끝" if String(s.realm) == ACT1_FINALE_REALM else "2막에 열림"]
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


# ── 핀 놓기 (field-play.md 4장 · 9장) ─────────────────────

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


## 드워프 장소를 다시 털 수 있나 (정찰 밤마다 · 보급 창고 3일마다 · 마을 · 공방은 장소마다 한 번)
func dwarf_site_ready(at: String, kind: String) -> bool:
	var last: int = int(flags.get("looted:" + at, -100))
	match kind:
		"scout", "abduct":  # 마을 핀은 늘 있음 (C-112 ⑤)
			return true
		"depot":
			return day - last >= rules.depot_every
		_:
			return last < 0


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
	return flags.has("hostile:" + vid) and not flags.has("occupied:" + vid)


func village_data(at: String) -> VillageData:
	var vid: String = village_id(at)
	return load(VILLAGES[vid]) if vid != "" else null


## 적대 마을을 다시 털 수 있나 (n일마다)
func village_raid_ready(at: String) -> bool:
	return day - int(flags.get("looted:" + village_id(at), -100)) >= rules.village_raid_every


## 장로 회관에서 드워프 의뢰를 받음 → 깊은 갱도에 의뢰 핀
func take_dwarf_quest() -> void:
	pins_maker._place_dwarf_quest([])
	changed.emit()


func _village_options(pin: Dictionary, options: Array[Dictionary]) -> void:
	var data: VillageData = village_data(site)
	var dwarf: bool = _village_dwarf(site)
	if bool(pin.get("occupy", false)) and int(pin.get("index", 0)) > 0 and int(pin.index) < pin.battles.size():  # 점령 전투 이어서
		options.append(_option("fight", "점령: 다음 전투 (%d/%d)" % [int(pin.index) + 1, pin.battles.size()]))
		options.append(_option("leave", "물러난다 (점령 실패 · 적대 그대로)"))
		return
	var raid_gain: String = "드워프 %d명 · 호감 %d" % [rules.abduct_force, rules.favor_loot] if dwarf else _loot_text(data.raid_loot if data != null else {})
	if village_hostile(site):
		var raid: Dictionary = _option("raid", "습격한다 (전투 · %s)" % raid_gain)
		if not village_raid_ready(site):
			raid.enabled = false
			raid.reason = "%d일마다" % rules.village_raid_every
		options.append(raid)
		if data != null:
			options.append(_option("occupy", "점령한다 (전투 %d번 · 이기면 내 마을%s)" % [data.occupy_battles.size(), ""]))
		options.append(_option("pass", "지나간다"))
		return
	var vid: String = village_id(site)
	options.append(_option("enter_village", "마을로 들어간다" + (" (내 마을)" if flags.has("occupied:" + vid) else "")))
	if pins_maker.side_miner_due():  # 광부의 지도 3단계 (C-141)
		options.append(_option("miner_give", "✦ 광부의 몫을 동생에게 준다"))
		options.append(_option("miner_keep", "✦ 몫을 다 가진다"))
	if base_open(site):
		_base_open_options(options)
	else:
		options.append({"id": "base_info", "label": "포탈 닫힘 — 마을 안에서 선물이나 의뢰를 하%s면 열림" % ("거나 놀이에서 이기" if data != null and data.play != "" else ""), "enabled": false, "reason": "마을로 들어가서"})
	if not flags.has("occupied:" + vid):
		if dwarf:
			options.append(_option("charm", "매혹해 데려온다 (드워프 %d명 · 영주 HP %d%% · 적대가 됨)" % [rules.abduct_charm, rules.abduct_hp_pct]))
			options.append(_option("force", "힘으로 끌고 온다 (전투 · %s · 적대가 됨)" % raid_gain))
		else:
			options.append(_option("force", "습격한다 (전투 · %s · 적대가 됨)" % raid_gain))
	options.append(_option("pass", "지나간다"))


func _village_dwarf(at: String) -> bool:
	var data: VillageData = village_data(at)
	return data != null and data.race == "dwarf"


func _loot_text(loot_dict: Dictionary) -> String:
	var parts: PackedStringArray = []
	for key: String in loot_dict:
		parts.append("%s %d" % [_item_name(key), int(loot_dict[key])])
	return " · ".join(parts)


## 마을 호감 (C-112 ⑤ · ⑥): 드워프는 드워프 호감, 다른 마을은 flags favor:<마을 id> (20에서 시작). at = 자리 또는 마을 id
func village_favor(at: String) -> int:
	if _village_dwarf(at):
		return favor_now()
	return clampi(int(flags.get("favor:" + village_id(at), 20)), 0, 100)


## deed = 마을 일 (선물 · 의뢰): 그 마을 거점의 포탈이 열림 (C-117)
func village_favor_add(at: String, amount: int, why: String, deed: bool = false) -> void:
	var vid: String = village_id(at)
	if amount == 0 or vid == "":
		return
	if deed and amount > 0 and not village_hostile(vid):
		_open_base(village_site(vid))
	if _village_dwarf(vid):
		_add_favor(amount, why)
		return
	var before: int = village_favor(vid)
	flags["favor:" + vid] = clampi(before + amount, 0, 100)
	message.emit("%s 호감 %d → %d — %s" % [village_data(vid).display_name, before, village_favor(vid), why])


## 부탁 핀에서 고를 것 (C-322): 데이터의 choices. 재료가 모자란 줄은 흐리게 + 까닭
func _task_options(pin: Dictionary, options: Array[Dictionary]) -> void:
	_choice_options(pin, "choices", "task:", options)


## 데이터의 고르기 줄들 (key = choices 도착해서 · after 이긴 뒤) → 값 · 시간 · 얻는 것 · 호감을 괄호에
func _choice_options(pin: Dictionary, key: String, prefix: String, options: Array[Dictionary]) -> void:
	for c: Dictionary in village_data(String(pin.village_quest)).quest.get(key, []):
		var parts: PackedStringArray = []
		var why: PackedStringArray = []
		if bool(c.get("fight", false)):
			var foe: Dictionary = pin.duplicate()
			foe.kind = String(village_data(String(pin.village_quest)).quest.kind)
			var skulls: String = danger_text(fight.danger(foe))
			parts.append("전투" + (" " + skulls if skulls != "" else ""))
		var cost: Dictionary = c.get("cost", {})
		for res: String in cost:
			parts.append("%s %d" % [_item_name(res), int(cost[res])])
			if int(loot.get(res, 0)) < int(cost[res]):
				why.append("%s %d 필요 · 지금 %d" % [_item_name(res), int(cost[res]), int(loot.get(res, 0))])
		if int(c.get("minutes", 0)) > 0:
			parts.append("+%d분" % int(c.minutes))
		if c.has("hint"):
			parts.append(String(c.hint))
		if c.has("gain"):
			parts.append(_loot_text(c.gain))
		if int(c.favor) != 0:
			parts.append("호감 %+d" % int(c.favor))
		var o: Dictionary = _option(prefix + String(c.id), "%s (%s)" % [String(c.label), " · ".join(parts)])
		o.enabled = why.is_empty()
		o.reason = " · ".join(why)
		options.append(o)


## 부탁에서 하나를 고름 (C-322): 전투면 핀을 그 종류로 바꿔 싸움 (지면 되돌림), 아니면 값을 치르고 바로 끝
func _pick_task(pin: Dictionary, id: String) -> String:
	var vid: String = String(pin.village_quest)
	var quest: Dictionary = village_data(vid).quest
	var c: Dictionary = village_data(vid).quest_choice(id)
	if c.is_empty():
		return ""
	if bool(c.get("fight", false)):
		pin.kind = String(quest.kind)
		pin.vq = id
		return act("fight")
	for res: String in c.get("cost", {}):
		if int(loot.get(res, 0)) < int(c.cost[res]):
			return ""
	for res: String in c.get("cost", {}):
		_add_loot(res, -int(c.cost[res]))
	for res: String in c.get("gain", {}):
		_add_loot(res, int(c.gain[res]))
	_spend(int(c.get("minutes", 0)))
	pin.erase("village_after")
	_finish_pin(pin)
	_village_quest_done(vid, id)
	return String(c.get("text", ""))


## 마을 의뢰를 마침 (한 번뿐): 호감 + · 망령 수도원은 숨은 자리 단서 (잠든 성자의 묘, C-176)
## result = 고른 것 (C-322, flags "vq:<마을>"): 호감은 그 값으로, 포탈은 호감과 상관없이 열림
func _village_quest_done(vid: String, result: String = "") -> void:
	flags["quest_done:" + vid] = true  # 마을마다 한 번 (C-141)
	if vid == "dwarf_village":
		favor_quest_done = true
	if village_data(vid).quest.has("dawn"):  # 다음 새벽 영지에서 고를 일 (C-322 반지)
		flags["ring:pending"] = true
	var c: Dictionary = village_data(vid).quest_choice(result)
	if not c.is_empty():
		flags["vq:" + vid] = result
	village_favor_add(vid, int(c.get("favor", rules.favor_quest)), "부탁" if not c.is_empty() else "의뢰", true)
	if not village_hostile(vid):
		_open_base(village_site(vid))
	if vid != "wraith_abbey":
		return
	reveal_hidden("saint_tomb", "망령이 속삭인다. " + String(HIDDEN.saint_tomb.rumor))  # 숨은 자리 단서 (C-176)


## 싸움에 따라 마을 호감 (C-112 ⑥, 임시): 늑대인간 숲에서 싸우면 늑대인간 −5 · 교회 쪽과 싸우면 망령 +2 · 지하 묘소 망령을 잡으면 −2
func _village_fight_favor(pin: Dictionary) -> void:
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
func _add_favor(amount: int, why: String) -> void:
	if amount == 0:
		return
	var before: int = favor_now()
	favor_gain += amount
	message.emit("드워프 호감 %d → %d — %s" % [before, favor_now(), why])


## 드워프 약탈이면 호감 −30 (보급 창고 · 마을 빼 오기 · 공방)
func _loot_favor(pin: Dictionary) -> void:
	if String(pin.kind) == "abduct" and not _village_dwarf(_pin_site(pin)):
		return
	if String(pin.kind) in ["depot", "abduct", "workshop"]:
		_add_favor(rules.favor_loot, "약탈 (%s)" % KIND_NAMES.get(pin.kind, ""))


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
const CLUE_TEXT: Dictionary = {
	"west": ["나무 껍질에 사람 키보다 높이 긁힌 발톱 자국.", "달빛이 고인 웅덩이 가에 은빛 털 한 줌.", "빈터 한가운데, 무릎 꿇은 늑대들의 발자국이 둥글게 나 있다."],
	"east": ["불 꺼진 야영지에 금니 자국이 난 금화 한 닢.", "통행세 장부에서 찢겨 나간 한 장. 이름마다 줄이 그어져 있다.", "초소로 가는 수레 자국. 화약 냄새가 난다."],
	"south": ["묘비 뒤에 뼈로 엮은 묵주가 걸려 있다.", "촛농이 흘러 굳은 계단. 아래에서 기도 소리가 올라온다.", "납골 벽의 빈 칸 하나. 안쪽에 수도원장의 인장이 찍혀 있다."],
	"north": ["바위에 박힌 제식 쇠뇌 살.", "갱도 벽에 분필로 적은 교대 시각.", "국경 사령부의 봉인이 찍힌 명령서 조각."],
}


## 강한 몹 · 핵심부가 잠겨 있으면 여는 조건 한 줄 ("" = 열림). 경계 강적은 늘 열림 · 문지기는 그 영지 흔적 clue_need · 핵심부는 문지기 처치
func strong_lock_reason(site_id: String) -> String:
	var realm: String = site_realm(site_id)
	match site_role(site_id):
		"elite":  # 서쪽 잿빛 송곳니 (C-120): 튜토리얼 밤 동안은 흔적 셋을 따라가야 굴이 열림 (튜토리얼이 끝나면 늘 열림)
			if realm == "west" and fang_too_early() and tutorial_clue_count() >= TUTORIAL_CLUES.size():
				return TOO_EARLY_LINE
			if realm == "west" and (in_tutorial() or west_only) and tutorial_clue_count() < TUTORIAL_CLUES.size():
				return "흔적 %d/%d — 잿빛 털 · 큰 발자국 · 사냥꾼의 증언을 따라가면 굴이 열림" % [tutorial_clue_count(), TUTORIAL_CLUES.size()]
		"gate":
			var n: int = clue_count(realm)
			return "" if n >= rules.clue_need or (realm == ACT1_FINALE_REALM and flags.has("varg_road")) else "흔적 %d/%d — 이 영지 잔가지 끝에서 흔적을 찾으면 열림" % [n, rules.clue_need]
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
	if flags.has("slain:" + site_id) or (role == "core" and flags.has("act_won")):
		return "slain"
	return "locked" if strong_lock_reason(site_id) != "" else "open"


## 서장 고정 핀 밤인가 (C-139 · C-143: 지도 tutorial 1밤)
func in_tutorial() -> bool:
	return map.tutorial.has(tutorial_step if tutorial_step > 0 else day)


## 서장의 송곳니 흔적 (C-139, 모두 1일 밤): ① 서 2칸 늑대 우두머리의 잿빛 털 · ② 서 3칸 큰 발자국 · ③ 서 4칸 브람의 증언
const TUTORIAL_CLUES: Array[String] = [
	"우두머리의 목덜미에 낯선 잿빛 털이 엉겨 있다. 이 숲엔 더 큰 것이 산다.",
	"진흙에 찍힌 큰 발자국. 손바닥 둘을 합친 것보다 크다. 굴 쪽으로 이어진다.",
	"브람이 아가씨 입가의 피를 본다. 「…당신, 사람이 아니군.」 미라벨: 「살려 준 값이야. 입을 다물어.」 브람: 「개도, 동료도 저놈한테 다 잃었소. 사람이든 아니든, 놈을 잡는 쪽에 서겠소.」 🩸 브람: 밤의 서약 — 브람: 「…고맙소. 저 너머 굴이 놈의 집이오. 놈은 무리를 불러요. 혼자선 못 이겨요. …나도 그랬으니까.」 「…따라가겠소. 놈의 굴까지.」",  # C-166 서약 장면 (대사 가안 · writer)
]


## 새 이야기의 흔적 ③ (C-228): 서약은 바로 뒤의 장면에서 하므로 증언만
const OATH_CLUE: String = "브란: 「거미만 있는 숲이 아니야. 밤마다 저 안쪽에서 뭐가 울어. 거미들이 그때마다 숨더군.」"


## 서장 숨 고르기 (C-143): 구출 자리 (서 4칸)에서 한 번, +10분 · 영주 · 브람 HP 가득 (기획 50% → 균형 때 100%, C-004)
const BREATH_SITE: String = "w_t4"
const BREATH_MINUTES: int = 10
const BREATH_PCT: int = 100


## 새 이야기 (C-228): 2일 낮 준비 (식당 · 창고) 전에는 송곳니 굴에 못 감. 숨 고르기 자리도 그때부터
const READY_FLAG: String = "opening:day2_ready"
const TOO_EARLY_LINE: String = "브란: 굶고는 못 싸워. 내일 든든히 먹고 가."
## 새 이야기: 1일 밤 귀환 (p_return1)을 끝낸 뒤에 나선 밤 — 길목 (서 3칸)에 브람 구출. 식당 · 창고 준비와 상관없음 (RunState가 밤을 만들 때 넣음)
const PACK_OPEN_FLAG: String = "opening:pack_open"


func fang_too_early() -> bool:
	return west_only and not flags.has(READY_FLAG)


## 숨 고르기를 할 수 있나: 서장 서쪽 밤 · 구출 자리 · 브람 동행 · 송곳니 전 · 이 밤 아직 안 함 · 그 자리 전투가 남아 있지 않음
func breath_ready() -> bool:
	if not west_only or fang_too_early() or breath_used or returned or site != BREATH_SITE or is_waiting_battle():
		return false
	if bram_id == "" or not party_ids.has(bram_id) or flags.has("slain:" + FANG_SITE):
		return false
	var pin: Dictionary = pin_here()
	return pin.is_empty() or not is_battle_pin(pin) or int(pin.get("index", 0)) >= (pin.get("battles", []) as Array).size()


## 새 이야기 2일 밤 (C-269): 송곳니를 이기면 서 3칸에서 갈라지는 옆길 세 자리가 그 밤에 열림. 가도 되고 안 가도 됨
const SIDE_PATH: Dictionary = {"w_b0_1": {"kind": "beast", "title": "옆길의 늑대", "foes": "wolf|wolf|wolf"}, "w_b0_2": {"kind": "treasure", "title": "숨겨 둔 짐", "foes": ""},
	"w_b0_3": {"kind": "bandit", "title": "숲에 숨은 도적", "foes": "bandit|bandit_archer|bandit"}}


func side_open() -> bool:
	return west_only and flags.has("slain:" + FANG_SITE)


func _open_side_path() -> void:
	for at: String in SIDE_PATH:
		var pin: Dictionary = pins_maker._make_pin(String(SIDE_PATH[at].kind), at, [] as Array[NightEventData])
		pin.title = String(SIDE_PATH[at].title)
		pin.battles = pin.battles.map(func(_group: String) -> String: return String(SIDE_PATH[at].foes))
		pins[at] = pin
		flags["shown:" + at] = true
	_vis_cache.clear()


func _breath_pin(events: Array[NightEventData]) -> Dictionary:
	var rest: Dictionary = pins_maker._make_pin("breath", BREATH_SITE, events)
	rest.battles = []
	rest.title = "숨 고르기"
	return rest


func _breath_option() -> Dictionary:
	return _option("breath", "숨 고르기 (+%d분 · 영주 · 브람 HP 가득, 한 번)" % BREATH_MINUTES)


func tutorial_clue_count() -> int:
	var n: int = 0
	for i in range(1, TUTORIAL_CLUES.size() + 1):
		if flags.has("clue:west_tutorial:%d" % i):
			n += 1
	return n


func _take_tutorial_clue(pin: Dictionary) -> String:
	var i: int = clampi(int(pin.get("tclue", 1)), 1, TUTORIAL_CLUES.size())
	flags["clue:west_tutorial:%d" % i] = true
	var n: int = tutorial_clue_count()
	var text: String = "%s (흔적 %d/%d)" % [TUTORIAL_CLUES[i - 1] if not (i == 3) else OATH_CLUE, n, TUTORIAL_CLUES.size()]
	if n >= TUTORIAL_CLUES.size() and fang_too_early():
		text += " — 굴을 찾았다. 서 5칸, 잿빛 송곳니의 집이다."
	elif n >= TUTORIAL_CLUES.size():
		text += " — 굴이 열렸다! 서 5칸의 잿빛 송곳니가 기다린다."
	elif i == 1:
		text += " — 지도 서쪽의 회색 ♛이 그놈의 굴이다."
	return text


## 그 영지에서 찾은 흔적 수
func clue_count(realm: String) -> int:
	var n: int = 0
	for i in range(1, rules.clue_need + 1):
		if flags.has("clue:%s:%d" % [realm, i]):
			n += 1
	return n


func _take_clue(pin: Dictionary) -> String:
	var at: String = _pin_site(pin)
	var realm: String = site_realm(at)
	var i: int = int(pin.get("clue", 1))
	flags["clue:%s:%d" % [realm, i]] = true
	var n: int = clue_count(realm)
	var texts: Array = CLUE_TEXT.get(realm, [])
	var text: String = "%s (흔적 %d/%d)" % [String(texts[i - 1]) if i - 1 < texts.size() else "흔적을 찾았다.", n, rules.clue_need]
	if n >= rules.clue_need:
		var gate: Array[String] = map.sites_by_role("gate", realm)
		var who: String = String(map.strong.get(gate[0], {}).get("name", "문지기")) if not gate.is_empty() else "문지기"
		text += " — %s의 자리가 열렸다! 이제 아무 밤에나 도전할 수 있다." % who
	return text


## 다음 흔적이 있는 쪽 줄기 칸 (지도에 발자국): 문지기가 남아 있고 흔적이 모자란 영지마다 하나
func footprint_sites() -> Array[String]:
	var list: Array[String] = []
	for at: String in pins:  # 튜토리얼 송곳니 흔적 (C-120): 아직 안 얻은 흔적이 있는 핀 쪽 줄기 칸
		var p: Dictionary = pins[at]
		if p.has("tclue") and not bool(p.get("done", false)) and not flags.has("clue:west_tutorial:%d" % int(p.tclue)) and site_realm(at) == "west":
			var k: int = int(map.site(at).get("near_k", 0))
			for s in map.sites:
				if String(s.get("realm", "")) == "west" and String(s.get("kind", "")) == "trunk" and int(s.get("trunk_k", 0)) == k:
					list.append(String(s.id))
	if in_tutorial() or west_only:
		return list
	for realm: String in NightMapData.REALMS:
		if gate_cleared(realm) or clue_count(realm) >= rules.clue_need:
			continue
		for i in range(1, rules.clue_need + 1):
			if flags.has("clue:%s:%d" % [realm, i]):
				continue
			for at in map.sites_by_role("clue%d" % i, realm):
				var k: int = int(map.site(at).get("near_k", 0))
				for s in map.sites:
					if String(s.get("realm", "")) == realm and String(s.get("kind", "")) == "trunk" and int(s.get("trunk_k", 0)) == k:
						list.append(String(s.id))
			break
	return list


## 2일 밤 길목 (서 3칸)의 늑대 (전 이야기에서 브람을 이미 구한 저장만) · 그 서장 단계
const PACK_SITE: String = "w_t3"
const PACK_FOES: String = "wolf|wolf|wolf|wolf"
const PACK_STEP: String = "p_pack"
## 새 이야기에서 잿빛 송곳니가 주는 피
const FANG_BLOOD: int = 6


## 서장 고정 핀을 끝냈나 (C-146): 흔적 (tclue) 또는 서장 단계 (ostep) 깃발. 흔적이 없는 핀 (서 1칸 늑대)은 흔적을 하나라도 얻었으면 끝낸 것 (옛 저장, OpeningQuest p_wolves와 같게)
func _tutorial_entry_done(entry: Dictionary) -> bool:
	if String(entry.get("ostep", "")) == PACK_STEP:  # 새 이야기 2일 밤 길목 (C-267)
		return flags.has("opening:" + PACK_STEP)
	if entry.has("tclue"):
		return flags.has("clue:west_tutorial:%d" % int(entry.tclue))
	if entry.has("ostep") and flags.has("opening:" + String(entry.ostep)):
		return true
	return entry.has("ostep") and tutorial_clue_count() > 0


## 서장 동안 갈 수 있고 보이는 자리 (C-146): 성 + 서쪽 줄기 1~5칸. 서장이 아니면 다 됨
func prologue_site(site_id: String) -> bool:
	if not west_only:
		return true
	var s: Dictionary = map.site(site_id)
	if String(s.get("kind", "")) == "castle" or (SIDE_PATH.has(site_id) and side_open()):
		return true
	var k: int = int(s.get("trunk_k", 0))
	return String(s.get("realm", "")) == "west" and String(s.get("kind", "")) == "trunk" and k >= 1 and k <= PROLOGUE_TRUNK


## 서장 줄기 칸이 아직 잠겼나 (C-146): 앞 줄기 칸의 고정 핀을 끝내야 열림. 성 쪽 (뒤로)은 늘 열림
func prologue_locked(site_id: String) -> bool:
	if not west_only or site_realm(site_id) != "west" or site_kind(site_id) != "trunk":
		return false
	var k: int = int(map.site(site_id).get("trunk_k", 0))
	for entry: Dictionary in pins_maker._first_night_entries():
		var at: String = String(entry.site)
		if site_kind(at) == "trunk" and int(map.site(at).get("trunk_k", 0)) == k - 1 and not _tutorial_entry_done(entry):
			return true
	return false


# ── 서브 퀘스트 핀 (C-141 3-3) ─────────────────────────

## ⚔ 조우: 퀘스트 id → 나오는 곳 {realm ("" = 아무 영지), kind (trunk 줄기 · branch 가지), k 범위, 날, baron (⚑가 나온 뒤)}
const SIDE_MEET: Dictionary = {
	"sq_n_trapped_wolf": {"realm": "west", "kind": "branch", "kmin": 6, "kmax": 12, "day": 0},
	"sq_n_relic": {"realm": "south", "kind": "branch", "kmin": 4, "kmax": 10, "day": 5},
	"sq_n_miner": {"realm": "north", "kind": "branch", "kmin": 8, "kmax": 14, "day": 8},
	"sq_n_serfs": {"realm": "east", "kind": "trunk", "kmin": 3, "kmax": 8, "day": 0, "baron": true},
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


func _side_active(id: String, step: int) -> bool:
	var s: Dictionary = side_of(id)
	return String(s.get("status", "")) == "active" and int(s.get("step", 0)) == step


## 글 창 선택 효과 「서브」: "id:start" · "id:pass" · "id:bad" (C-141)
func _side_choice(pin: Dictionary, value: String) -> String:
	var id: String = value.get_slice(":", 0)
	var what: String = value.get_slice(":", 1)
	match what:
		"start":
			flags["side:%s:start" % id] = day
			pin.side = id
			pin.sstep = 0
			if id == SIDE_WOLF:  # 덫을 풀어 줌 → 달의 문 단서 (C-176)
				reveal_hidden("moon_gate", "늑대인간 사냥꾼이 이를 악문다. 「…달빛 빈터. 자정에 가 봐라.」")
			return "✦ 새 이야기"
		"pass":
			flags["side:%s:pass" % id] = int(side_of(id).get("passes", 0)) + 1
			return "✦ 다른 밤에 다시 만날지도 모른다" if int(flags["side:%s:pass" % id]) < 2 else "✦ 지나침"
		"bad":
			flags["side:%s:bad" % id] = day
			return "✦ 끝 (먹음)"
	return ""


## 서브 퀘스트 핀에서 이김 → 그 단계 끝
func _side_won(pin: Dictionary) -> void:
	var id: String = String(pin.side)
	flags["side:%s:s%d" % [id, int(pin.get("sstep", 0))]] = day
	message.emit("✦ %s — 한 단계를 마쳤다." % String(pin.get("title", id)))


## 도착: 늑대인간 사냥꾼을 마을까지 데려옴 (C-141 3-3, 다른 밤)
func _side_arrive() -> void:
	if site == WOLF_VILLAGE_SITE and _side_active(SIDE_WOLF, 1) and not flags.has("side:%s:s1" % SIDE_WOLF):
		flags["side:%s:s1" % SIDE_WOLF] = day
		message.emit("✦ 늑대인간 사냥꾼이 마을 어귀에서 손을 들었다. 「…빚은 갚는다. 달의 문을 찾거든 내 이름을 대라.」")


## 성에서 열린 길로 닿는 자리인가 (문지기 안쪽은 아직 아님)
func road_reachable(site_id: String) -> bool:
	return (_paths(_castle()).dist as Dictionary).has(site_id)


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


## 설계도 (C-054): 그 장소의 설계도 (이미 받은 건 RunState가 무작위로 바꿈)
func _blueprint(id: String) -> void:
	specials.append({"type": "blueprint", "id": id})
	message.emit("설계도를 찾았다!")


const CROSS_LINE: String = "은 십자가가 걸린 길 — 오늘 밤은 못 지나간다"


## 가짜 뱀파이어 사냥: 짐승 핀을 이긴 자리에서 [시체를 꾸민다] (+60분). 했으면 true
func fake_hunt() -> bool:
	if fake_hunt_site == "" or fake_hunt_done:
		return false
	_spend(rules.fake_hunt_minutes)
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
		flags["seen:" + mid] = true
		if not visited.has(mid):
			visited.append(mid)
		walked[_road_key(site, mid)] = true
		walked[_road_key(mid, to)] = true
	else:
		walked[_road_key(site, to)] = true
	var how: String = "마차로 %s 지나" % String(map.site(mid).name) if mid != "" else "이동"
	var text: String = _arrive(to, m, "%s → %s (%s)" % [how, String(map.site(to).name), duration_text(m)])
	if not returned:
		pins_maker._guide_hidden()  # 그레이 길잡이 (C-176)
		_arrive_pin(plan)
	return text


## 자리에 도착: 시계 · 안개 · 상단 행렬. 성 · 열린 거점은 한 칸 이동으로는 그냥 지나가는 자리 (밤은 [귀환] · 거점 [밤을 끝낸다]로만 끝남)
func _arrive(to: String, m: int, text: String, home: bool = false) -> String:
	var before: int = _visible_count()
	site = to
	if not visited.has(to):  # 가 본 자리 (C-099 루: 늑대 굴 그림자)
		visited.append(to)
	if site_realm(to) != "" and not realms_visited.has(site_realm(to)):  # 이 밤 발을 들인 영지 (C-119: 안 간 영지는 분노가 식음)
		realms_visited.append(site_realm(to))
	_spend(m)
	flags["seen:" + to] = true
	revealed += maxi(_visible_count() - before, 0)
	pins_maker._move_caravans()
	if home:
		returned = true
		text = ("성으로 돌아왔다." if to == _castle() else "%s의 포탈로 성에 돌아왔다." % String(map.site(to).name)) + (" (새벽 손실 %d%%)" % roundi(dawn_loss() * 100) if is_dawn() else "")
	else:
		pins_maker._move_wolfpack()
	message.emit(text)
	changed.emit()
	return text


## 도착하면 바로 (C-085 「한 칸 이동 · 도착」): 전투 핀 → 곧장 전투 · 보물 → 바로 받음. 글 이벤트 · 채집 · 샘 등은 pin_options()가 핀 창에
func _arrive_pin(plan: String = "") -> void:
	if not west_only and site == BRANDED_SITE and not flags.has("story:branded_horse"):  # C-139 7장
		flags["story:branded_horse"] = true
		story_pending = BRANDED_HORSE
		return  # 장면을 먼저 (전투는 핀 창에서)
	var pin: Dictionary = pin_here()
	_side_arrive()  # 서브 퀘스트 (C-141): 늑대인간 사냥꾼을 마을까지
	var realm_here: String = String(map.site(site).get("realm", ""))
	if realm_here != "" and site != _castle():  # ♛ 이웃 영지 서브 (C-141): 처음 들어선 영지
		flags["arrived:" + realm_here] = true
	if pin.is_empty():
		if String(map.site(site).get("role", "")) == "" and not held(site) and not spent_site(site):  # 핀 없음 · 끝낸 핀 = 빈 칸 작은 일 (C-110). 끝난 칸 (C-306 · C-323)엔 없음
			small_event()
		return
	if plan == "pass":  # 자동 이동으로 지나가는 칸 (C-174 ③)
		if pin.kind == "treasure" or TWIG_KINDS.has(String(pin.kind)):
			passed_treasure += 1
			message.emit("%s — 지나쳤다 (핀은 남음)" % KIND_NAMES.get(String(pin.kind), "보물"))
			return
	if _fights_on_arrival(pin):
		if can_instant(pin):  # 즉결 (C-163): 설정 「묻지 않고 즉결」이면 바로, 아니면 [싸운다] / [즉결] 작은 창 (그동안 못 떠남)
			if instant_no_ask:
				act("instant")
			else:
				pin.instant_ask = true
				message.emit("약한 무리다. 직접 싸우거나, 싸우지 않고 이길 수 있다.")
		else:
			act("fight")
	elif pin.kind == "treasure" or TWIG_KINDS.has(String(pin.kind)):
		act("open")


## [귀환]: 가장 가까운 성 · 열린 거점까지 한 번에 — 이 밤 지나온 길은 칸마다 절반 (C-118). 지나는 자리의 핀 · 일은 그대로. 밤 끝
func go_home() -> String:
	if returned or is_waiting_battle() or finale_fighting() or instant_asking() or choice_asking():
		return ""
	var target: String = nearest_home(site)
	if target == "":
		return ""
	if site == target:  # 성 · 열린 거점에 서 있으면 바로
		returned = true
		var text: String = "돌아왔다."
		message.emit(text)
		changed.emit()
		return text
	return _arrive(target, home_from(site), "", true)


# ── 자동 이동 · 확보한 길 · 보이는 되찾기 (C-174) ─────────

## 가 본 자리를 따라 먼 칸까지 가는 길 (C-174 ①). 비용 = 한 칸씩 간 것과 같음 (30분 · 이 밤 지나온 길 15분, 사냥 연쇄 0분은 안 씀).
## 지나가는 칸은 가 본 자리 (seen:)만, 마지막 칸만 보이면 됨. 같은 시간이면 ① 멈추는 칸이 적은 길 ② 지나온 길이 많은 길 ③ 줄기 칸이 많은 길.
## {minutes, path: [지금 자리 … to], stops: [멈출 칸], passes: [지나칠 보물 칸], back: 돌아오는 시간, late: 🌅, alt: 30분 안쪽 다른 길 {minutes, path, stops, passes} 또는 {}}. 못 가면 minutes = -1
func auto_route(to: String) -> Dictionary:
	var none: Dictionary = {"minutes": -1, "path": [], "stops": [], "passes": [], "back": -1, "late": false, "alt": {}}
	if to == site or returned or not site_visible(to) or _auto_block(to) != "":
		return none
	var key: String = "%s>%s|%d|%d|%d|%d|%d" % [site, to, walked.size(), flags.size(), pins.size(), minutes, hash(pins.keys())]
	if String(_auto_cache.get("key", "")) == key:
		return _auto_cache.result
	var best: Dictionary = _auto_search(to, {})
	if int(best.minutes) < 0:
		_auto_cache = {"key": key, "result": none}
		return none
	var banned: Dictionary = {}
	for i in range(1, (best.path as Array).size() - 1):
		banned[best.path[i]] = true
	best.alt = {}
	if not banned.is_empty():  # 다른 길: 1등 길의 가운데 칸을 하나도 안 지나는 길 (칸이 겹치기만 하는 길은 버림)
		var other: Dictionary = _auto_search(to, banned)
		if int(other.minutes) >= 0 and int(other.minutes) - int(best.minutes) <= rules.auto_alt_margin_minutes:
			best.alt = other
	_auto_cache = {"key": key, "result": best}
	return best


## 처음 가는 길: 가 본 자리로 이어진 길 (auto_route)은 없지만, 안 가 본 칸을 거치면 닿는 자리 (안개 때문에만 막힌 곳).
## {next: 먼저 누를 옆 칸, steps: 칸 수, minutes: 한 칸씩 갈 때 시간}. 그런 길이 없으면 (문지기 · 숨은 길 · 서장 장벽) {}
func first_way(to: String) -> Dictionary:
	if to == site or returned or not site_visible(to) or _auto_block(to) != "":
		return {}
	var key: String = "%s>%s|%d|%d|%d|%d|%d" % [site, to, walked.size(), flags.size(), pins.size(), minutes, hash(pins.keys())]
	if String(_first_cache.get("key", "")) == key:
		return _first_cache.result
	var result: Dictionary = {}
	if int(auto_route(to).minutes) < 0:
		var found: Dictionary = _auto_search(to, {}, true)
		if int(found.minutes) >= 0 and (found.path as Array).size() >= 3 and can_move(String(found.path[1])):
			result = {"next": String(found.path[1]), "steps": (found.path as Array).size() - 1, "minutes": int(found.minutes)}
	_first_cache = {"key": key, "result": result}
	return result


## 처음 가는 길 한 줄 ("" = 그런 길 없음)
func first_way_text(to: String) -> String:
	var way: Dictionary = first_way(to)
	return "" if way.is_empty() else FIRST_WAY_LINE % [int(way.steps), duration_text(int(way.minutes))]


## 자리 하나가 자동 이동 길에 들어갈 수 있나 (지금 자리와 상관없는 막힘: 서장 안개 장벽 · 앞 칸 일부터 · 브람). "" = 됨
func _auto_block(id: String) -> String:
	if not site_open(id):
		return "없는 자리"
	if west_only and String(map.site(id).get("kind", "")) != "castle" and site_realm(id) != "west":
		return WEST_ONLY_LINE
	if not prologue_site(id):
		return PROLOGUE_SIDE_LINE
	if prologue_locked(id):
		return PROLOGUE_LOCK_LINE
	if fang_too_early() and id == FANG_SITE:
		return TOO_EARLY_LINE
	if west_only and id == FANG_SITE and (bram_id == "" or not party_ids.has(bram_id)):
		return "브람 없이는 못 이깁니다 — 출발 준비에서 넣으세요"
	return ""


## 가운데에서 멈출 칸인가 (도착하면 바로 싸우는 핀 · 되찾기 핀)
func _auto_stop_site(id: String) -> bool:
	return _fights_on_arrival(pin_at(id))


## 지나치기만 하는 보물 · 잔가지 끝 칸인가
func _auto_pass_site(id: String) -> bool:
	var kind: String = String(pin_at(id).get("kind", ""))
	return kind == "treasure" or TWIG_KINDS.has(kind)


## 길 찾기 한 번 (banned 칸은 안 지남). 비용 = [분, 멈추는 칸, −지나온 길, −줄기 칸] 을 앞에서부터 비교.
## fog = 안 가 본 칸 (안개 속 포함)도 지남 (first_way: 처음 가는 길, 살펴보기의 「이동 n시간」과 같은 길)
func _auto_search(to: String, banned: Dictionary, fog: bool = false) -> Dictionary:
	var links: Dictionary = {}
	for road in map.roads:
		if not road_open(road):
			continue
		var cost: int = _road_cost(String(road.a), String(road.b), int(road.minutes))
		var back: int = ceili(int(road.minutes) * rules.return_ratio)
		var was: int = 1 if walked.has(_road_key(String(road.a), String(road.b))) else 0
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
		if cur != site and cur == to:
			continue
		var here: Array = best[cur]
		for link: Array in links.get(cur, []):
			var nxt: String = String(link[0])
			if nxt == site or banned.has(nxt):
				continue
			if nxt != to and ((not fog and not site_seen(nxt)) or _auto_block(nxt) != ""):
				continue
			var stop: int = 1 if nxt != to and _auto_stop_site(nxt) else 0
			var trunk: int = 1 if String(map.site(nxt).get("kind", "")) == "trunk" else 0
			var cost: Array = [int(here[0]) + int(link[1]), int(here[1]) + stop, int(here[2]) - int(link[2]), int(here[3]) - trunk, int(here[4]) + int(link[3])]
			if not best.has(nxt) or _cost_less(cost, best[nxt]):
				best[nxt] = cost
				came[nxt] = cur
				queue.append(nxt)
	if not best.has(to):
		return {"minutes": -1, "path": [], "stops": [], "passes": [], "back": -1, "late": false}
	var path: Array[String] = [to]
	while path[0] != site:
		path.push_front(String(came[path[0]]))
	var stops: Array[String] = []
	var passes: Array[String] = []
	for i in range(1, path.size() - 1):
		if _auto_stop_site(path[i]):
			stops.append(path[i])
		elif _auto_pass_site(path[i]):
			passes.append(path[i])
	var m: int = _scaled(int(best[to][0]))
	var here_home: int = home_from(site)
	var direct: int = home_from(to)
	var retrace: int = _scaled(int(best[to][4])) + here_home if here_home >= 0 else -1
	var back_m: int = direct if retrace < 0 else (retrace if direct < 0 else mini(direct, retrace))
	if int((_home_paths().dist as Dictionary).get(to, -1)) == 0:  # 성 · 열린 거점
		back_m = 0
	return {"minutes": m, "path": path, "stops": stops, "passes": passes, "back": back_m, "late": back_m < 0 or minutes + m + back_m > night_length}


static func _cost_less(a: Array, b: Array) -> bool:
	for i in 4:
		if int(a[i]) != int(b[i]):
			return int(a[i]) < int(b[i])
	return false


## 자동 이동이 다음 칸 앞에서 멈출 이유 ("" = 감, C-174 ③): 가운데 칸의 싸우는 핀 · 되찾기 핀 · 🌅 · 막힘
func auto_stop_before(next: String, last: bool) -> String:
	if returned or is_waiting_battle() or instant_asking() or story_pending != "":
		return "멈춤"
	if choice_asking():  # C-310: 고르기 전엔 [계속 가기]도 안 감
		return choice_line()
	if not last and _auto_stop_site(next):
		return "%s 앞에서 멈췄다 — 싸우거나 돌아갈 길을 고르세요" % String(KIND_NAMES.get(String(pin_at(next).kind), "무리"))
	var reason: String = move_block_reason(next)
	if reason.begins_with("🌅"):
		return "여기서 더 가면 해 뜨기 전에 못 돌아온다"
	return reason


## 자동 이동 한 칸 (C-174 ③): 옆 칸으로 가고, 멈출 이유를 돌려줌 ("" = 계속). 가운데 칸은 "pass" (보물은 지나침), 마지막 칸은 "auto".
## 멈춤: 전투 (기습 · 늑대 무리 · 도착 전투) · 즉결 창 · 장면 · 처음 들어선 영지 · 귀환
func auto_step(next: String, last: bool) -> String:
	var realm: String = site_realm(next)
	var fresh: bool = realm != "" and next != _castle() and not flags.has("arrived:" + realm)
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
	if fresh and not last:
		return "%s에 처음 들어섰다 — 둘러보고 계속 가기" % String(NightMapData.REALMS.get(realm, {}).get("short", realm))
	return ""


## 확보 (C-174 ④): 전투 핀을 이긴 길 자리 (줄기 · 가지 · 잔가지 칸). 사냥터 (짐승 · 도적 · 유적 · 교회)는 그 종류를 적음 (되찾기 후보에서 빼려고, C-323)
const HELD_HUNT_KINDS: Array[String] = ["beast", "bandit", "ruin", "church"]


func _hold(at: String, kind: String) -> void:
	var s: Dictionary = map.site(at)
	if String(s.get("role", "")) != "" or not String(s.get("kind", "")) in ["trunk", "branch", "twig"] or bool(s.get("twig_end", false)):
		return
	if not flags.has("held:" + at) or HELD_HUNT_KINDS.has(kind):
		flags["held:" + at] = kind if HELD_HUNT_KINDS.has(kind) else "road"


## 보상을 한 번 받은 칸으로 적음 (C-306, 1막 동안): 줄기 · 가지 · 잔가지 칸과 흔적 자리만. 성 · 서장 고정 핀 · 다른 역할 자리는 안 적음.
## 잔가지 끝은 길 끝 보상 (_twig_reward, twig = true)에서만 — 그 자리에 놓인 다른 핀을 끝내도 길 끝 보상은 남게
func _use_up(at: String, twig: bool = false) -> void:
	var s: Dictionary = map.site(at)
	if s.is_empty() or at == _castle() or not String(s.get("kind", "")) in ["trunk", "branch", "twig"]:
		return
	var role: String = String(s.get("role", ""))
	if role != "" and not role in ["clue1", "clue2", "clue3"]:
		return
	if role == "" and bool(s.get("twig_end", false)) and not twig:
		return
	if bool(Dictionary(pins.get(at, {})).get("tutorial", false)):
		return
	flags["used:" + at] = true


## 끝난 칸인가 (C-306): 보상을 한 번 받은 칸 · 다시 안 싸우는 전투 칸 (확보한 길 자리). 새 핀 · 작은 일이 없고 회색 ✓, 지나갈 수는 있음.
## 사냥터도 한 번 이기면 끝 (C-323)
func spent_site(site_id: String) -> bool:
	return flags.has("used:" + site_id) or flags.has("held:" + site_id)


## 확보한 자리인가: 이긴 길 자리 · 성 · 열린 거점
func held(site_id: String) -> bool:
	if flags.has("held:" + site_id):
		return true
	var s: Dictionary = map.site(site_id)
	return String(s.get("kind", "")) == "castle" or (String(s.get("role", "")) == "base" and base_open(site_id))


## 이긴 사냥터의 핀 종류 ("" = 사냥터 아님)
func held_hunt(site_id: String) -> String:
	var v: Variant = flags.get("held:" + site_id, "")
	return String(v) if v is String and HELD_HUNT_KINDS.has(String(v)) else ""


## 영지별 확보한 길 자리 수 (일지): {영지: [확보, 전체]}
static func held_counts(night_map: NightMapData, all_flags: Dictionary) -> Dictionary:
	var counts: Dictionary = {}
	for s in night_map.sites:
		var realm: String = String(s.get("realm", ""))
		if realm == "" or String(s.get("role", "")) != "" or not String(s.get("kind", "")) in ["trunk", "branch", "twig"] or bool(s.get("twig_end", false)):
			continue
		if not counts.has(realm):
			counts[realm] = [0, 0]
		counts[realm][1] = int(counts[realm][1]) + 1
		if all_flags.has("held:" + String(s.id)):
			counts[realm][0] = int(counts[realm][0]) + 1
	return counts


func _castle() -> String:
	return map.site_by_role("castle").get("id", "castle")


## 정찰 (C-053 ⑤ · C-085): 이 자리에서 가까운 안 보이는 열린 자리 scout_reveal(3)곳을 드러냄 ("shown:", 1막 동안)
func _scout_reveal() -> int:
	var lit: int = 0
	for at in sites_within(site, 99):
		if lit >= rules.scout_reveal:
			break
		if site_open(at) and not site_visible(at):
			flags["shown:" + at] = true
			lit += 1
	revealed += lit
	return lit


# ── 핀에서 할 일 ───────────────────────────────────────

## 도착한 핀에서 고를 수 있는 것: [{id, label, enabled, reason}]. 핀이 없으면 []
func pin_options() -> Array[Dictionary]:
	var options: Array[Dictionary] = []
	var pin: Dictionary = pin_here()
	if pin.is_empty() or returned or is_waiting_battle():
		return options
	if pin.has("village_after"):  # 부탁 전투를 이긴 자리 (C-322): 꼭 하나를 고름
		_choice_options(pin, "after", "after:", options)
		return options
	if pin.has("hidden_reward") and int(pin.get("index", 0)) == 0 and hidden_lock_reason(String(pin.hidden_reward)) != "":  # 숨은 자리 여는 조건 (C-176)
		var why: String = hidden_lock_reason(String(pin.hidden_reward))
		options.append({"id": "locked", "label": why, "enabled": false, "reason": why})
		options.append(_option("pass", "물러난다"))
		return options
	if pin.kind == "convoy" and bool(pin.get("freed", false)):  # 경비를 쓰러뜨린 호송대
		options.append(_option("free", "풀어 준다 (내일 영지민 +%d)" % rules.convoy_residents))
		options.append(_option("drink", "피를 마신다 (피 +%d · 내일 의심 +%d)" % [blood_gain(rules.convoy_blood), rules.convoy_suspicion] if blood_share(rules) > 0.0 else "피를 마신다 (내일 의심 +%d)" % rules.convoy_suspicion))
		return options
	var lock: String = strong_lock_reason(site) if String(pin.kind) in ["boss", "core"] else ""  # 강한 몹 · 핵심부 (C-119)
	if lock != "":
		options.append({"id": "locked", "label": "잠김: " + lock, "enabled": false, "reason": lock})
		options.append(_option("pass", "물러난다"))
		return options
	if pin.kind == "core":
		if not bool(pin.get("finale_started", false)):
			var realm: String = site_realm(site)
			options.append(_option("finale", "결전을 시작한다 (연속 전투 3 · 돌아갈 수 없음)"))
			var surrender: Dictionary = _option("surrender", "항복을 권한다 (성벽을 건너뛰고 안뜰부터)")
			if surrender_block(realm) != "":
				surrender.enabled = false
				surrender.reason = surrender_block(realm)
			options.append(surrender)
			options.append(_option("pass", "물러난다"))
		else:
			options.append(_option("fight", "결전: %s (%d/%d)" % [["성벽", "안뜰", "영주"][clampi(int(pin.index), 0, 2)], int(pin.index) + 1, pin.battles.size()]))
		return options
	if pin.kind == "side" and pin.has("side_clue"):  # 척후의 흔적 (C-141)
		options.append(_option("side_search", "흔적을 살핀다 (+%d분)" % rules.clue_search_minutes))
		options.append(_option("pass", "지나간다"))
		return options
	if pin.kind == "trap_box":  # 남작의 덫 (C-137): 살펴 치움 (전투 없음)
		options.append(_option("inspect_box", "상자를 살펴 치운다 (+%d분)" % rules.trap_box_minutes))
		options.append(_option("pass", "지나간다"))
		return options
	if pin.kind == "clue" and not is_battle_pin(pin):
		options.append(_option("search", "흔적을 살핀다 (+%d분)" % rules.clue_search_minutes))
		options.append(_option("pass", "지나간다"))
		return options
	if is_battle_pin(pin):
		var index: int = int(pin.index)
		var left: int = pin.battles.size() - index
		if index == 0:  # 도착하면 곧장 전투라 보통은 안 보임 (중단 저장에서 이어 왔을 때만)
			options.append(_option("fight", String(pin.fight_label)) if pin.has("fight_label") else _option("fight", "전투" + (" (전투 %d번)" % pin.battles.size() if pin.battles.size() > 1 and pin.kind in ["ruin", "workshop", "siege"] else "")))
			if can_instant(pin):  # 즉결 (C-163): 도착 → [싸운다] / [즉결]
				if not pin.has("fight_label"):
					options[-1].label = String(options[-1].label).replace("전투", "싸운다")
				options.append(_option("instant", INSTANT_LABEL))
			return options
		elif left > 0:
			match String(pin.kind):
				"bandit", "depot":
					options.append(_option("fight", "더 털기 (%s)" % loot_more_note(pin)))
				"siege":
					options.append(_option("fight", "다음 웨이브를 막는다 (%d/%d)" % [index + 1, pin.battles.size()]))
				_:
					options.append(_option("fight", "더 들어간다 (전투 %d/%d)" % [index + 1, pin.battles.size()]))
			if can_instant(pin):  # 즉결 (C-163): 털기 정예 굴림은 누른 뒤
				options.append(_option("instant", INSTANT_LABEL))
		if breath_ready():  # 서장 숨 고르기 (C-143): 구출에 이긴 자리에서 한 번
			options.append(_breath_option())
		options.append(_option("leave", "떠나기"))
		return options
	match String(pin.kind):
		"breath":  # 서장 숨 고르기 자리 (C-143, 구출 다음 밤부터)
			if breath_ready():
				options.append(_breath_option())
			options.append(_option("pass", "지나간다"))
		"black_cart":  # 어둠의 상인 (C-099)
			options.append(_option("cart", "마차에 들른다 (+%d분)" % rules.dark_visit_minutes if not cart_visited else "마차를 다시 본다"))
			options.append(_option("leave", "떠나기"))
		"rescue_wait":  # 구출 조건이 모자람 (C-099)
			options.append({"id": "wait", "label": "모자람: " + String(pin.get("need", "")), "enabled": false, "reason": String(pin.get("need", ""))})
			options.append(_option("leave", "떠나기"))
		"traveler", "event", "lost", "grave", "trap", "side":
			var ev: NightEventData = _event(pin.event)
			if ev == null:
				options.append(_option("leave", "떠나기"))
				return options
			var longest: int = 0
			for c: Dictionary in ev.choices:
				longest = maxi(longest, int(c.minutes))
			for i in ev.choices.size():
				var c: Dictionary = ev.choices[i]
				var label: String = String(c.text) + (" (+%d분)" % int(c.minutes) if int(c.minutes) > 0 else "")
				var reason: String = ""
				var blood_cost: int = -staged((c.effects as Dictionary).get("blood", 0))
				if blood_cost > 0 and blood_left() < blood_cost:  # 내는 피는 영지 피로 (C-321)
					reason = "영지 피 %d 필요" % blood_cost
				var choice: Dictionary = {"id": "choice:%d" % i, "label": label, "enabled": reason == "", "reason": reason}
				if ev.must_choose and not (c.effects as Dictionary).has("battle") and int(c.minutes) == longest and minutes + longest + home_minutes() > night_length:  # C-310: 못 피하니 미리 알림 (가장 오래 걸리는 「숨는다」)
					choice.note = CHOICE_DAWN_NOTE
				options.append(choice)
			if not ev.must_choose and not ev.choices.any(func(ch: Dictionary) -> bool: return String(ch.text).contains("지나간다")):
				options.append(_option("pass", "지나간다"))  # 시간 안 듦 · 핀 끝 (C-110). 꼭 골라야 하는 이벤트엔 없음 (C-310)
		"gather":
			for entry in gather_list():
				var item: String = entry.get_slice(":", 0)
				var amount: int = gather_amount(item, int(entry.get_slice(":", 1)))
				options.append(_option("gather:" + item, "%s × %d (+%d분)%s" % [_item_name(item), amount, rules.gather_minutes, _gather_note(item, amount)]))
			options.append(_option("pass", "지나간다"))  # C-110
		"treasure":
			options.append(_option("open", "상자를 연다"))
		"twig_small", "twig_good", "twig_great":
			options.append(_option("open", "길 끝을 살펴본다"))
		"base":
			_base_options(pin, options)
		"spring":
			options.append(_option("spring", "샘물을 마신다 (파티 HP %d%%, +%d분)" % [rules.spring_heal_pct, rules.spring_minutes]))
			options.append(_option("leave", "떠나기"))
		"altar":
			var offer: Dictionary = _option("altar", "피 %d를 바친다 (파티 HP 가득)" % rules.altar_blood)
			if blood_left() < rules.altar_blood:
				offer.enabled = false
				offer.reason = "영지 피 %d 필요" % rules.altar_blood
			options.append(offer)
			options.append(_option("leave", "떠나기"))
		"peddler":
			var buy: Dictionary = _option("buy", "회복약을 산다 (금화 %d)" % rules.peddler_gold)
			if int(loot.get("gold", 0)) < rules.peddler_gold:
				buy.enabled = false
				buy.reason = "오늘 밤 모은 금화 %d 필요" % rules.peddler_gold
			options.append(buy)
			var plan: Dictionary = _option("plan", "설계도를 산다 — 장인의 공방 (금화 %d)" % rules.peddler_blueprint_gold)
			if int(loot.get("gold", 0)) < rules.peddler_blueprint_gold:
				plan.enabled = false
				plan.reason = "오늘 밤 모은 금화 %d 필요" % rules.peddler_blueprint_gold
			if blueprints_owned.has("artisan_workshop") or specials.any(func(sp: Dictionary) -> bool: return String(sp.get("type", "")) == "blueprint" and String(sp.get("id", "")) == "artisan_workshop"):
				plan.enabled = false
				plan.reason = "이미 가진 설계도"
			options.append(plan)
			options.append(_option("leave", "떠나기"))
		"scout":
			options.append(_option("scout", "몰래 정찰한다 (+%d분, %d%% 들킴)" % [rules.scout_minutes, roundi(rules.scout_caught * 100)]))
			options.append(_option("leave", "떠나기"))
		"abduct":  # 종족 마을 (C-112 ⑤): 들어가기 · 빼 오기 / 적대면 습격 · 점령. 선물 · 강철은 마을 안 건물로
			_village_options(pin, options)
		"village_task":  # 마을의 부탁 (C-322)
			_task_options(pin, options)
			options.append(_option("pass", "지나간다"))
	return options


## 포탈 거점 핀 (C-117): 닫힘 = 마을 일 하나 (자리의 task: 선물 · 의뢰 · 짧은 전투) / 열림 = 쉬기 · 회복약 · 밤 끝
func _base_options(pin: Dictionary, options: Array[Dictionary]) -> void:
	if base_open(site):
		_base_open_options(options)
		options.append(_option("pass", "지나간다"))
		return
	var town: Dictionary = SmallVillageData.of(site)
	match String(map.site(site).get("task", "quest")):
		"kiln", "toll", "regrave", "quiet":  # 14칸 마을 (C-322): 여는 법이 저마다
			for way: Dictionary in town.ways:
				if (String(way.get("alarm", "")) == "none" and alarm > 0) or (String(way.get("alarm", "")) == "loud" and alarm == 0):
					continue
				options.append(_way_option(pin, way))
		"gift":
			var gift: Dictionary = _option("base_gift", "선물을 건넨다 (금화 %d) — 포탈이 열림" % rules.base_gift_gold)
			if int(loot.get("gold", 0)) < rules.base_gift_gold:
				gift.enabled = false
				gift.reason = "오늘 밤 모은 금화 %d 필요" % rules.base_gift_gold
			options.append(gift)
		"fight":
			options.append(_option("base_fight", "진지를 친다 (짧은 전투) — 이기면 포탈이 열림"))
		_:
			var quest: Dictionary = _option("base_quest", "의뢰를 받는다 (+%d분) — 근처의 적을 쓰러뜨리면 포탈이 열림" % rules.base_quest_minutes)
			if bool(pin.get("quest_taken", false)):
				quest.enabled = false
				quest.reason = "이미 받았다"
			options.append(quest)
	options.append(_option("pass", "지나간다"))


## 14칸 마을을 여는 한 가지 (C-322): fight 그 자리 전투 · work 시간 · pay 금화 · quest 근처 의뢰 · quiet 바로
func _way_option(pin: Dictionary, w: Dictionary) -> Dictionary:
	var note: String = {"fight": "전투", "work": "+%d분" % rules.town_work_minutes, "pay": "금화 %d" % rules.town_pay_gold, "quest": "+%d분 · 근처 전투" % rules.base_quest_minutes, "quiet": "경보 0"}[String(w.kind)]
	if String(w.kind) == "fight":
		var foe: Dictionary = pin.duplicate()
		foe.merge({"kind": "base_quest", "battles": [String(w.group)], "index": 0}, true)
		note = (note + " " + danger_text(fight.danger(foe))).strip_edges()
	var o: Dictionary = _option("way:" + String(w.id), "%s (%s) — 포탈이 열림" % [String(w.label), note])
	if String(w.kind) == "pay" and int(loot.get("gold", 0)) < rules.town_pay_gold:
		o.enabled = false
		o.reason = "오늘 밤 모은 금화 %d 필요 · 지금 %d" % [rules.town_pay_gold, int(loot.get("gold", 0))]
	if String(w.kind) == "quest" and bool(pin.get("quest_taken", false)):
		o.enabled = false
		o.reason = "이미 받았다"
	return o


func _open_way(pin: Dictionary, id: String) -> String:
	var ways: Array = (SmallVillageData.of(site).ways as Array).filter(func(way: Dictionary) -> bool: return String(way.id) == id)
	if ways.is_empty() or base_open(site):
		return ""
	var w: Dictionary = ways[0]
	if not _way_option(pin, w).enabled:
		return ""
	match String(w.kind):
		"fight":
			return fight._fight_for_base(pin, String(w.group))
		"quest":
			_spend(rules.base_quest_minutes)
			return pins_maker._place_base_quest(pin, String(w.group))
		"work":
			_spend(rules.town_work_minutes)
		"pay":
			_add_loot("gold", -rules.town_pay_gold)
	_open_base(site)
	return String(w.said)


## 열린 작은 마을에서 하룻밤에 한 번 (C-322, perk:<자리>:<날>)
func _perk_option(perk: Dictionary) -> Dictionary:
	var note: String = ""
	var why: String = ""
	match String(perk.id):
		"flour":
			note = "%s %d" % [_item_name("flour"), rules.town_flour]
		"hammer":
			why = "경보가 없다" if alarm <= 0 else ""
			note = "지금 %d/%d" % [alarm, rules.alarm_max]
		"smuggle":
			note = "금화 %d → %s 1" % [rules.town_smuggle_gold, _item_name(_smuggled())]
			if int(loot.get("gold", 0)) < rules.town_smuggle_gold:
				why = "오늘 밤 모은 금화 %d 필요 · 지금 %d" % [rules.town_smuggle_gold, int(loot.get("gold", 0))]
		"poster":
			note = "+%d분 · 내일 의심 −%d" % [rules.town_poster_minutes, rules.town_poster_suspicion]
		"trails":
			note = "가죽 %d → 안 보이는 자리 %d곳" % [rules.town_trap_hide, rules.scout_reveal]
			if int(loot.get("hide", 0)) < rules.town_trap_hide:
				why = "오늘 밤 모은 가죽 %d 필요 · 지금 %d" % [rules.town_trap_hide, int(loot.get("hide", 0))]
	if flags.has("perk:%s:%d" % [site, day]):
		why = "오늘 밤엔 이미 했다"
	var o: Dictionary = _option("perk", String(perk.label) + (" (%s)" % note if note != "" else ""))
	o.enabled = why == ""
	o.reason = why
	return o


## 뒷문 물건: 짝수 날 룬 돌 · 홀수 날 연금 기름
func _smuggled() -> String:
	return "rune_stone" if day % 2 == 0 else "alch_oil"


func _use_perk() -> String:
	var perk: Dictionary = SmallVillageData.of(site).get("perk", {})
	if perk.is_empty() or not base_open(site) or not _perk_option(perk).enabled:
		return ""
	flags["perk:%s:%d" % [site, day]] = true
	var text: String = String(perk.said)
	match String(perk.id):
		"smoke":
			smoke_ready = true
		"flour":
			_add_loot("flour", rules.town_flour)
		"lamp":
			crypt_lamp = true
		"hammer":
			alarm -= 1
		"smuggle":
			_add_loot("gold", -rules.town_smuggle_gold)
			_add_loot(_smuggled(), 1)
		"poster":
			_spend(rules.town_poster_minutes)
			suspicion_cut += rules.town_poster_suspicion
		"trails":
			_add_loot("hide", -rules.town_trap_hide)
			text += " (모르던 자리 %d곳)" % _scout_reveal()
	return text


## [쉬어 간다]의 HP %: 은 우물은 더 많이 (C-322)
func rest_pct() -> int:
	return rules.town_well_heal_pct if String(SmallVillageData.of(site).get("scene", "")) == "well" else rules.base_rest_heal_pct


## 열린 거점에서 할 수 있는 것 (마을 거점도 같이 씀)
func _base_open_options(options: Array[Dictionary]) -> void:
	var rest: Dictionary = _option("rest", "쉬어 간다 (파티 HP %d%%, +%d분)" % [rest_pct(), rules.base_rest_minutes])
	if base_rested:
		rest.enabled = false
		rest.reason = "오늘 밤엔 이미 쉬었다"
	options.append(rest)
	var perk: Dictionary = SmallVillageData.of(site).get("perk", {})
	if not perk.is_empty():
		options.append(_perk_option(perk))
	var buy: Dictionary = _option("base_buy", "회복약을 산다 (금화 %d)" % rules.peddler_gold)
	if int(loot.get("gold", 0)) < rules.peddler_gold:
		buy.enabled = false
		buy.reason = "오늘 밤 모은 금화 %d 필요" % rules.peddler_gold
	options.append(buy)
	options.append(_option("end_night", "여기서 밤을 끝낸다 (포탈로 성에)"))
	if portal_hops_max > 0:  # 포탈 건물 (C-171): 다른 열린 거점으로 건너가기
		var hop: Dictionary = _option("portal_hop", "포탈로 건너간다 (포탈 %d/%d)" % [portal_hops_left, portal_hops_max])
		if portal_hops_left <= 0:
			hop.enabled = false
			hop.reason = "오늘 밤 포탈은 다 썼다 (포탈 0/%d)" % portal_hops_max
		elif portal_hop_targets().is_empty():
			hop.enabled = false
			hop.reason = "건너갈 다른 열린 거점이 없다"
		options.append(hop)


## 포탈 건물 레벨 → 이 밤 건너가기 횟수 (C-171 · C-320): 1레벨은 0 (출전 위치만) · 2 = 3번 · 3 = 5번
func set_portal_level(level: int) -> void:
	portal_hops_max = rules.portal_hops[clampi(level, 1, rules.portal_hops.size()) - 1] if level > 0 else 0
	portal_hops_left = portal_hops_max


## 건너갈 수 있는 열린 거점 (C-171): 지금 자리 말고 · 열림 · 오늘 밤 포위된 거점은 빼고 (문지기 안쪽 거점은 문지기를 잡아야 열리니 그대로)
func portal_hop_targets() -> Array[String]:
	var list: Array[String] = []
	for id: String in map.sites_by_role("base"):
		if id == site or not base_open(id) or not site_open(id):
			continue
		if id == siege_site and String(pin_at(id).get("kind", "")) == "siege":
			continue
		list.append(id)
	return list


## 건너가기를 할 수 있나: 포탈 건물 · 남은 횟수 · 지금 자리가 열린 거점 · 갈 곳
func can_portal_hop() -> bool:
	return portal_hops_left > 0 and site_role(site) == "base" and base_open(site) and not returned and not is_waiting_battle() and not portal_hop_targets().is_empty()


## 포탈로 건너감 (C-171): 0분 · 전투 없음 · 가운데 칸 일 없음. 도착한 거점 핀 창이 그대로 열림
func portal_hop(to: String) -> String:
	if not can_portal_hop() or not portal_hop_targets().has(to):
		return ""
	portal_hops_left -= 1
	var text: String = _arrive(to, 0, "포탈로 %s → %s (0분 · 포탈 %d/%d)" % [String(map.site(site).name), String(map.site(to).name), portal_hops_left, portal_hops_max])
	_arrive_pin()
	return text


## 채집 양: 갱도 칸 (ore, C-097)이면 철광석 × ore_gather_mult
func gather_amount(item: String, base: int, at: String = site) -> int:
	if item == "mana_ore" and bool(map.site(at).get("crystal", false)):  # 수정 동굴 ×3 (C-112)
		return base * rules.crystal_gather_mult
	if item in ["steel", "mana_ore"] and bool(map.site(at).get("ore", false)):
		return base * rules.ore_gather_mult
	return base


## 이 자리 채집 선택지 "자원:양" (C-320): 방향마다 다름 + 갱도 칸은 강철 · 마석 원석
func gather_list(at: String = site) -> PackedStringArray:
	var list: PackedStringArray = String(rules.gather_by_realm.get(site_realm(at), rules.gather_options)).split("|", false)
	if bool(map.site(at).get("ore", false)):
		list.append_array(rules.gather_ore_site.split("|", false))
	return list


## 고르는 카드에 덧붙일 쓰임새 한 줄 (C-320): (아이템, 이 자리 양) → 글. 화면이 런의 함수를 넣음 (RunState.gather_use)
var gather_use: Callable = Callable()


func _gather_note(item: String, amount: int) -> String:
	var note: String = String(gather_use.call(item, amount, int(loot.get(item, 0)))) if gather_use.is_valid() else ""
	return " · " + note if note != "" else ""


## 잔가지 칸 보너스 마법 재료 (C-112 · C-117): 그 구역 잔가지 칸의 핀을 이기거나 상자를 열면
func _magic_site_bonus(at: String) -> void:
	if site_kind(at) != "twig":
		return
	var zone_id: String = String(map.site(at).get("zone", ""))
	for entry in rules.magic_site_bonus.split("|", false):
		var parts: PackedStringArray = entry.split(":")
		if parts.size() == 3 and parts[0] == zone_id:
			_add_loot(parts[1], int(parts[2]))
			message.emit("%s +%d" % [_item_name(parts[1]), int(parts[2])])


func _option(id: String, label: String) -> Dictionary:
	return {"id": id, "label": label, "enabled": true, "reason": ""}


## 핀 설명 (도착했을 때 창 제목)
func pin_title() -> String:
	var pin: Dictionary = pin_here()
	if pin.is_empty():
		return ""
	if pin.kind == "traveler" or pin.kind == "event" or (pin.kind == "side" and String(pin.event) != ""):
		var ev: NightEventData = _event(pin.event)
		return "%s\n%s" % [ev.display_name, ev.text] if ev != null else "아무도 없다."
	if pin.kind == "base":
		var town_text: String = String(SmallVillageData.of(site).get("text", ""))
		return "%s\n%s%s" % [String(map.site(site).name), town_text + "\n" if town_text != "" else "", role_note(site)]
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
		if int(pin.index) > 0 and pin.kind == "bandit":
			head += "\n야영지 안쪽에 금고가 보인다. 도적이 더 남아 있다."
		return head
	return KIND_NAMES.get(pin.kind, pin.kind)


## pin_options()의 id를 실행. 결과 문장
func act(option: String) -> String:
	var pin: Dictionary = pin_here()
	if pin.is_empty() or returned or is_waiting_battle():
		return ""
	if pin.has("village_after") and not option.begins_with("after:"):
		return ""
	if option in ["pass", "leave"] and must_choose_event(pin) != null:  # C-310: 꼭 골라야 하는 이벤트는 그냥 못 지나감
		return ""
	var text: String = ""
	if option == "instant" and not can_instant(pin):  # 즉결 (C-163)
		return ""
	if option in ["fight", "instant"]:
		if int(pin.index) == 0 and pin.kind in DWARF_ANGRY and not bool(pin.get("raged", false)):
			pin.raged = true
			_loot_favor(pin)
			if pin.kind in DWARF_KINDS:
				flags["looted:" + site] = day
		fight._request_pin_battle(pin, option == "instant")
		return "전투!"
	elif option == "free":
		_add_loot("residents", rules.convoy_residents)
		pins_maker._maybe_artisan("builder" if rng.randf() < 0.5 else "nun", rules.artisan_chance_high)
		if rng.randf() < rules.blueprint_chance:  # 호송대에 끌려가던 귀족 (C-054)
			_blueprint("lord_hall")
		text = "사슬을 끊어 줬다. 포로들이 영주님을 따라온다. (내일 영지민 +%d)" % rules.convoy_residents
		_finish_pin(pin)
	elif option == "drink":
		var drunk: int = _gain_blood(rules.convoy_blood)
		suspicion += rules.convoy_suspicion
		text = "…호송대가 짊어지고 가던 짐이 가벼워졌다. " + ("(피 +%d · 내일 의심 +%d)" % [drunk, rules.convoy_suspicion] if drunk > 0 else "(내일 의심 +%d)" % rules.convoy_suspicion)
		_finish_pin(pin)
	elif option == "spring":
		party_heal_pct += rules.spring_heal_pct
		_spend(rules.spring_minutes)
		text = "검붉은 샘물이 상처를 메운다. (파티 HP +%d%%)" % rules.spring_heal_pct
		_use_up(site)
		_finish_pin(pin)
	elif option == "altar":
		blood_spent += rules.altar_blood
		party_heal_pct += 100
		text = "달빛이 피를 마셨다. 파티의 상처가 모두 아문다. (영지 피 −%d)" % rules.altar_blood
		_use_up(site)
		_finish_pin(pin)
	elif option == "buy":
		_add_loot("gold", -rules.peddler_gold)
		_add_loot("potion_small", 1)
		text = "행상: 「밤길엔 이게 최고죠.」 하급 회복약 +1"
		_use_up(site)
		_finish_pin(pin)
	elif option == "plan":
		_add_loot("gold", -rules.peddler_blueprint_gold)
		_blueprint("artisan_workshop")
		text = "행상: 「장인들이 탐내는 물건이죠.」 설계도 — 장인의 공방"
		_use_up(site)
		_finish_pin(pin)
	elif option == "scout":
		_spend(rules.scout_minutes)
		flags["looted:" + site] = day
		if rng.randf() < rules.scout_caught:
			_add_favor(rules.favor_scout_caught, "정찰하다 들킴")
			pin.battles = [String(map.zone(String(map.site(site).get("zone", ""))).get("encounters", "dwarf_shield|dwarf_gunner")).split(";", false)[0]]
			pin.event_battle = true
			fight._request_pin_battle(pin)
			return "들켰다!"
		var lit: int = _scout_reveal()
		text = "능선 위에서 드워프 땅을 내려다봤다. 모르던 자리 %d곳이 보인다." % lit
		_finish_pin(pin)
	elif option == "charm":
		lord_hp_cost_pct += rules.abduct_hp_pct
		_spend(rules.abduct_minutes)
		_add_favor(rules.favor_loot, "약탈 (마을 빼 오기)")
		flags["looted:" + village_id(site)] = day
		flags["hostile:" + village_id(site)] = true  # 적대 (C-112 ⑤)
		specials.append({"type": "dwarf_residents", "n": rules.abduct_charm})
		pins_maker._maybe_artisan("forge_master", rules.artisan_chance_high)
		text = "영주의 눈이 붉게 빛났다. 드워프 %d명이 짐을 싸서 따라온다. (영주 HP −%d%%)" % [rules.abduct_charm, rules.abduct_hp_pct]
		pins[site] = pins_maker._make_pin("abduct", site, [])  # 마을 핀은 그대로 · 이제 적대 (C-112 ⑤)
	elif option == "force" or option == "raid":  # 습격 = 적대 마을 다시 털기 (C-112 ⑤)
		if _village_dwarf(site):
			_add_favor(rules.favor_loot, "약탈 (마을 빼 오기)")
		else:  # 다른 마을: 호감 0 (C-112 ⑥)
			village_favor_add(site, -village_favor(site), "습격")
		flags["looted:" + village_id(site)] = day
		flags["hostile:" + village_id(site)] = true
		var vd: VillageData = village_data(site)
		pin.battles = [vd.raid_battle if vd != null and vd.raid_battle != "" else "dwarf_shield|dwarf_gunner|dwarf_shield"]
		pin.index = 0
		pin.abduct_force = true
		fight._request_pin_battle(pin)
		return "전투!"
	elif option == "occupy":  # 점령 (C-112 ⑤): 전투 3 (경비 → 정예 → 우두머리), 자리 레벨 +1
		var vd: VillageData = village_data(site)
		pin.battles = vd.occupy_battles.duplicate()
		pin.index = 0
		pin.occupy = true
		pin.abduct_force = false
		if not bool(pin.get("occupy_leveled", false)):
			pin.level = int(pin.level) + 1
			pin.occupy_leveled = true
		fight._request_pin_battle(pin)
		return "전투!"
	elif option.begins_with("after:"):
		text = _pick_task(pin, option.get_slice(":", 1))
	elif option.begins_with("task:"):
		text = _pick_task(pin, option.get_slice(":", 1))
		if text == "" or text == "전투!":
			return text
	elif option == "enter_village":
		flags["entered:" + village_id(site)] = true  # 🏘 마을 서브 (C-141)
		village_opened.emit(site)
		text = "%s 들어갔다." % BattleTypes.josa(String(map.site(site).name), "으로", "로")
	elif option == "cart":  # 어둠의 상인 (C-099): 처음 들를 때만 +30분, 화면이 상점을 엶
		if not cart_visited:
			_spend(rules.dark_visit_minutes)
			cart_visited = true
		cart_opened.emit()
		text = "검은 천을 두른 마차의 문이 소리 없이 열린다."
	elif option == "base_gift":  # 거점 마을 일 (C-117)
		if int(loot.get("gold", 0)) < rules.base_gift_gold:
			return ""
		_add_loot("gold", -rules.base_gift_gold)
		text = "마을 사람들에게 선물을 건넸다. 굳어 있던 얼굴들이 조금 풀린다. (금화 −%d)" % rules.base_gift_gold
		_open_base(site)
	elif option == "base_quest":
		if bool(pin.get("quest_taken", false)):
			return ""
		_spend(rules.base_quest_minutes)
		text = pins_maker._place_base_quest(pin)
	elif option == "base_fight":
		var table: PackedStringArray = String(map.zone(String(map.site(site).get("zone", ""))).get("encounters", "")).split(";", false)
		if table.is_empty():
			return ""
		return fight._fight_for_base(pin, table[rng.randi_range(0, table.size() - 1)])
	elif option.begins_with("way:"):
		text = _open_way(pin, option.get_slice(":", 1))
		if text == "" or text == "전투!":
			return text
	elif option == "perk":
		text = _use_perk()
		if text == "":
			return ""
	elif option == "breath":  # 서장 숨 고르기 (C-143)
		if not breath_ready():
			return ""
		breath_used = true
		party_floor_pct = maxi(party_floor_pct, BREATH_PCT)
		_spend(BREATH_MINUTES)
		flags["opening:p_rest"] = true
		text = "브람: 「붕대는 있소. 한 번뿐이오.」 거친 천으로 상처를 동였다. (영주 · 브람 HP 가득)"
		if String(pin.kind) == "breath":
			_finish_pin(pin)
	elif option == "rest":
		if base_rested or not base_open(site):
			return ""
		base_rested = true
		party_heal_pct += rest_pct()
		_spend(rules.base_rest_minutes)
		text = "거점의 불가에서 숨을 돌렸다. (파티 HP +%d%%)" % rest_pct()
	elif option == "base_buy":
		if int(loot.get("gold", 0)) < rules.peddler_gold:
			return ""
		_add_loot("gold", -rules.peddler_gold)
		_add_loot("potion_small", 1)
		text = "거점 상인에게서 하급 회복약을 샀다. (금화 −%d)" % rules.peddler_gold
	elif option == "end_night":  # 열린 거점에서 밤 끝 (C-117)
		if not base_open(site):
			return ""
		returned = true
		text = "%s의 포탈로 성에 돌아왔다." % String(map.site(site).name)
	elif option == "leave":
		text = "자리를 떴다."
		_finish_pin(pin)
	elif option == "pass":  # C-110: 시간 안 듦, 핀은 끝 (다시 지나가면 빈 칸 작은 일). 마을 · 거점 · 강한 몹 · 핵심부 · 흔적 핀은 그대로 (C-112 ⑤ · C-119)
		text = "그냥 지나갔다."
		if not pin.kind in ["abduct", "base", "boss", "core", "clue", "village_task"]:
			_finish_pin(pin)
	elif option == "side_search":  # 척후의 흔적 (C-141)
		if not pin.has("side_clue"):
			return ""
		_spend(rules.clue_search_minutes)
		flags["side:%s:clue:%s" % [SIDE_OUTRIDER, String(pin.side_clue)]] = day
		text = "✦ 말발굽 자국과 찢어진 장부 한 장. 「…연기 셋, 장부에 없음.」 척후가 여기도 들렀다."
		_finish_pin(pin)
	elif option == "miner_give" or option == "miner_keep":  # 광부의 몫 (C-141)
		if not pins_maker.side_miner_due():
			return ""
		text = pins_maker._side_miner(option == "miner_give")
	elif option == "inspect_box":  # 남작의 덫 (C-137)
		if pin.kind != "trap_box":
			return ""
		_spend(rules.trap_box_minutes)
		trap_cleared = true
		flags["main:box"] = true  # 메인 퀘스트 「남작의 상자」 (C-321)
		text = "피 묻은 은잔과 붉은 달 문장이 든 상자. 누군가 감찰관 눈에 띄게 두려 했다. 숲 깊이 묻었다."
		_finish_pin(pin)
	elif option == "search":  # 흔적을 살핌 (C-119)
		if pin.kind != "clue" or is_battle_pin(pin):
			return ""
		_spend(rules.clue_search_minutes)
		text = _take_tutorial_clue(pin) if pin.has("tclue") else _take_clue(pin)
		if not pin.has("tclue"):
			_use_up(site)
		if pin.has("ostep"):  # 서장 단계 (C-139)
			flags["opening:" + String(pin.ostep)] = true
		_finish_pin(pin)
	elif option in ["finale", "surrender"]:  # 핵심부 결전 (C-119): 준비 효과를 적용하고 연속 전투 3
		if pin.kind != "core" or strong_lock_reason(site) != "" or bool(pin.get("finale_started", false)):
			return ""
		var realm: String = site_realm(site)
		if option == "surrender" and surrender_block(realm) != "":
			return ""
		pin.finale_started = true
		finale_realm = realm
		if realm_favor(realm) >= rules.finale_favor:
			var wall: PackedStringArray = String(pin.battles[0]).split("|", false)
			if wall.size() > 1:
				wall.remove_at(wall.size() - 1)
				pin.battles[0] = "|".join(wall)
			message.emit("거점 마을 사람들이 성벽 문지기 하나를 빼돌렸다. (성벽 적 −1)")
		if flags.has("prep10:wolf"):  # 서쪽 늑대와 거래함 (C-260): 마지막 판에
			pin.wolf_ally = BaronPlan.rules().wolf_ally
		if option == "surrender":
			pin.index = 1
			message.emit("항복 권고에 성벽 문이 열렸다. 안뜰부터 싸운다.")
		fight._request_pin_battle(pin)
		return "결전!"
	elif option.begins_with("choice:"):
		text = _choose(pin, int(option.get_slice(":", 1)))
	elif option.begins_with("gather:"):
		var item: String = option.get_slice(":", 1)
		for entry in gather_list():
			if entry.get_slice(":", 0) == item:
				var amount: int = gather_amount(item, int(entry.get_slice(":", 1)))
				_add_loot(item, amount)
				text = "채집: %s +%d" % [_item_name(item), amount]
		_spend(rules.gather_minutes)
		if text != "":
			_use_up(site)
		_finish_pin(pin)
	elif option == "open":
		if TWIG_KINDS.has(String(pin.kind)):  # 잔가지 끝 (C-117)
			text = _twig_reward(pin)
		else:
			text = _open_treasure(1.0)
			_use_up(site)
		_magic_site_bonus(site)
		if is_same(pins.get(site), pin):  # 숨은 자리 입구가 열렸으면 그 핀이 대신 놓임
			_finish_pin(pin)
	message.emit(text)
	changed.emit()
	return text


## 핀 하나를 끝냄 (중단 저장 시점, field-play.md 8장)
func _finish_pin(pin: Dictionary) -> void:
	pin.done = true


func _open_treasure(scale: float) -> String:
	if rng.randf() < rules.trinket_chest_chance:  # 장신구 (C-056)
		specials.append({"type": "trinket", "source": "chest"})
		message.emit("상자 바닥에 장신구가 하나 있다!")
	var gold: int = roundi(rng.randi_range(rules.treasure_gold_min, rules.treasure_gold_max) * scale)
	gold = gold / 2
	_add_loot("gold", gold)
	var text: String = "상자: 금화 +%d" % gold
	if rng.randi_range(1, 100) <= rules.treasure_temper_chance:  # 강화석 (C-172): 장비 강화 재료
		_add_loot("temper_stone", 1)
		text += ", %s +1" % _item_name("temper_stone")
	else:
		text += " (금고는 잠겨 있다.)"
	return text


## 글 이벤트 선택지 i (field-play.md 6장). 전투가 붙은 선택이면 전투를 부름
func _choose(pin: Dictionary, i: int) -> String:
	var ev: NightEventData = _event(pin.event)
	if ev == null or i < 0 or i >= ev.choices.size():
		return ""
	var c: Dictionary = ev.choices[i]
	var fx: Dictionary = c.effects
	_spend(int(c.minutes))
	var zone: Dictionary = map.zone(String(map.site(site).get("zone", "")))
	var level: int = site_level(site)
	# 매복: 이 확률로 그 자리 구역의 무리가 덮침 (다른 효과 대신)
	if fx.has("ambush") and rng.randi_range(1, 100) <= staged(fx.ambush):
		var table: PackedStringArray = String(zone.get("encounters", "wolf")).split(";", false)
		pin.battles = [table[rng.randi_range(0, table.size() - 1)]]
		pin.level = level
		pin.enemy_first = [true]
		pin.event_battle = true
		message.emit("매복이다!")
		fight._request_pin_battle(pin)
		return "매복이다!"
	var parts: PackedStringArray = []
	var paid: bool = false  # 피 + · 금화 + · 영지민 · 포로를 줬나 → 이 칸은 끝 (C-306)
	if fx.has("blood"):
		if staged(fx.blood) < 0:  # 피를 내는 선택: 영지 피에서 (C-321)
			_pay_blood(-staged(fx.blood))
			parts.append("영지 피 %d" % staged(fx.blood))
		elif blood_share(rules) > 0.0:
			parts.append("피 %+d" % (_gain_drink(staged(fx.blood)) if pin.kind == "traveler" else _gain_blood(staged(fx.blood))))
		paid = paid or staged(fx.blood) > 0
		if pin.kind == "traveler" and staged(fx.blood) > 0:
			drank_traveler = true
			if not fx.has("lord_hp_pct") and not fx.has("jonas"):  # 다음 날 낮에 사람들이 말함 (LieThread)
				NightMemo.add(flags, day, NightMemo.DRANK)
	if fx.has("jonas"):
		flags["jonas"] = String(fx.jonas)
		flags["jonas_day"] = day
	if pin.kind == "traveler" and site_realm(site) == "east" and site_kind(site) == "trunk":  # 동 큰길 나그네의 소문 (C-176)
		reveal_hidden("goblin_den", "나그네가 중얼거린다. " + String(HIDDEN.goblin_den.rumor))
	if fx.has("gold"):
		_add_loot("gold", staged(fx.gold))
		parts.append("금화 %+d" % staged(fx.gold))
		paid = paid or staged(fx.gold) > 0
	if fx.has("suspicion"):
		var sus_add: int = staged(fx.suspicion)
		if pin.kind == "traveler" and not fx.has("lord_hp_pct"):  # 지하실 소각로 (C-201): 「피를 마신다」만 (「조금만」 +2는 그대로)
			sus_add = maxi(sus_add - traveler_cut, 0)
		suspicion += sus_add
		parts.append("내일 의심 +%d" % sus_add)
	if fx.has("lord_hp_pct"):
		lord_hp_cost_pct += -staged(fx.lord_hp_pct)
		parts.append("영주 HP %d%%" % staged(fx.lord_hp_pct))
	if fx.has("residents"):
		var n: int = rng.randi_range(int(fx.residents[0]), int(fx.residents[1]))
		_add_loot("residents", n)
		parts.append("내일 영지민 +%d" % n)
		paid = paid or n > 0
		if String(pin.get("event", "")) == "lost_person":  # 길 잃은 사람 중 감독 · 모험가감 (C-099 3장)
			specials.append({"type": "lost_recruit"})
		if String(pin.get("event", "")) == "lost_person":
			quest_rescued += 1  # 의뢰 「길 잃은 가족」 (C-114)
			reveal_hidden("fairy_ring", "길 잃은 사람이 떨며 말한다. 「…숲 북쪽에서 아이들이 웃었어요. 혼자 있을 때만요.」")
	if fx.has("captive"):
		captives.append(String(fx.captive))
		parts.append("포로 1 (지하 감옥으로)")
		paid = true
	if fx.has("loyalty"):
		loyalty_change += staged(fx.loyalty)
		parts.append("동료 충성 %+d" % staged(fx.loyalty))
	if fx.has("report"):
		notes.append("세바스: " + String(fx.report))
	if fx.has("side"):  # 서브 퀘스트 (C-141): 시작 · 지나침 · 나쁜 끝
		var said: String = _side_choice(pin, String(fx.side))
		if said != "":
			parts.append(said)
		paid = paid or String(fx.side).get_slice(":", 1) == "start"  # ✦ 조우: 이야기를 시작함
	if paid:
		_use_up(site)
	var text: String = String(c.text) + (" — " + ", ".join(parts) if not parts.is_empty() else "")
	if pin.kind in ["event", "grave", "trap"]:
		pins_maker._maybe_artisan("crone", rules.artisan_chance_rare)  # 수수께끼 핀의 숲의 노파 (C-054)
	if fx.has("battle"):
		pin.battles = [String(fx.battle)]
		pin.level = level
		pin.event_battle = true
		message.emit(text)
		fight._request_pin_battle(pin)
		return text
	_finish_pin(pin)
	return text


func _event(event_id: String) -> NightEventData:
	var path: String = EVENT_DIR + event_id + ".tres"
	return load(path) if event_id != "" and ResourceLoader.exists(path) else null


# ── 영주 지도 능력 (field-play.md 7장) ─────────────────────

## 지도 능력 비용 (C-053): 영지 피. 모자라면 못 씀
func blood_left() -> int:
	return blood_pool - blood_spent


func _pay_blood(cost: int) -> bool:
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
	if (west_only or in_tutorial()) and not (side_open() and SIDE_PATH.has(_pin_site(pin))):  # 옆길 (C-269)은 보통 밤 전투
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
	for other: String in _road_neighbors(at):
		if flags.has("held:" + other):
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
		if site_realm(id) == realm and site_kind(id) == "trunk" and (best == "" or int(map.site(id).trunk_k) > int(map.site(best).trunk_k)):
			best = id
	return best


## 그 칸에서 그 재료를 얻는 길 하나 {grade, how, n}. 여럿이면 확실한 것 먼저, 없으면 {}
func _material_way(mat: String, id: String) -> Dictionary:
	var s: Dictionary = map.site(id)
	var realm: String = site_realm(id)
	if realm == "" or site_kind(id) in ["cross", "castle"] or not site_visible(id) or spent_site(id) or bool(Dictionary(pins.get(id, {})).get("done", false)):
		return {}
	var foe_fight: Dictionary = fight._site_fight(id)
	var grade: String = String(foe_fight.get("grade", ""))
	var kind: String = String(foe_fight.get("kind", ""))
	var win: String = "싸워 이기면" if grade == "sure" else "오늘 밤 싸움이 있으면"
	var twig_end: bool = String(s.get("role", "")) in ["", "star4", "clue1", "clue2", "clue3"] and bool(s.get("twig_end", false)) and not west_only
	var twig_goods: bool = twig_end and int(s.twig_depth) >= 2 and not flags.has("twig_taken:" + id)  # 좋은 보상이 나올 수 있는 길 끝
	if mat == "realm_mark":  # 밤의 강적 (C-320)
		return {"grade": "sure", "how": win, "n": 1} if kind == "boss" else {}
	if grade != "" and _realm_entry(rules.research_mat, realm) == mat:
		return {"grade": grade, "how": win, "n": fight._research_amount(s, kind)}
	# 자리마다 정해진 전투 전리품. 「잘 나오는 칸」은 강한 몹처럼 이미 정해진 싸움만 (길 끝 · 숨은 자리는 maybe)
	var steady: bool = grade == "sure" and not twig_end and site_kind(id) != "hidden"
	var how: String = "싸워 이기면" if steady else "오늘 밤 싸움이 있으면"
	if grade != "" and mat == "soul_ash" and s.has("depth"):
		return {"grade": "sure" if steady else "maybe", "how": how, "n": fight._crypt_ash(s)}
	if grade != "" and mat == "rune_stone" and bool(s.get("dwarf", false)):
		return {"grade": "sure" if steady else "maybe", "how": how, "n": rules.dwarf_rune_stone}
	if mat == "alch_oil" and kind == "bandit":
		return {"grade": "sure", "how": "더 털면", "n": rules.vault_alch_oil}
	if mat == "alch_oil" and grade == "maybe" and map.pin_kinds(id).has("bandit"):
		return {"grade": "maybe", "how": "도적이 있으면 더 털어서", "n": rules.vault_alch_oil}
	var drop: int = fight._drop_count(mat, id, foe_fight)
	if drop > 0 and String(foe_fight.get("group", "")) != "":
		return {"grade": "sure", "how": win, "n": drop}
	if not west_only and map.pin_kinds(id).has("gather"):
		for entry in gather_list(id):
			if entry.get_slice(":", 0) == mat:
				return {"grade": "maybe", "how": "채집이 나오면", "n": gather_amount(mat, int(entry.get_slice(":", 1)), id)}
	if site_kind(id) == "twig" and (twig_end or grade != ""):
		for entry in rules.magic_site_bonus.split("|", false):
			if entry.get_slice(":", 0) == String(s.get("zone", "")) and entry.get_slice(":", 1) == mat:
				return {"grade": "maybe", "how": "길 끝을 열면" if twig_end else "오늘 밤 싸움이 있으면", "n": int(entry.get_slice(":", 2))}
	if drop > 0:
		return {"grade": "maybe", "how": "떨어뜨리는 적이 나오면 한 마리에", "n": 1}
	if twig_goods and _realm_entry(rules.small_magic, realm) == mat:
		return {"grade": "maybe", "how": "길 끝에서 재료가 나오면", "n": rules.twig_good_magic}
	return {}


# ── 시계 ──────────────────────────────────────────────

func _spend(amount: int) -> void:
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


# ── 작은 도우미 ─────────────────────────────────────────

## full: 피만, 비율을 곱하기 전의 양 (C-321). 늘어난 피가 0이어도 쌓아 둠
func _add_loot(item: String, amount: int, full: int = 0) -> void:
	blood_full += full
	if full != 0 and LOOT_MORE_KINDS.has(String((pins.get(site, {}) as Dictionary).get("kind", ""))) and not bool(pins[site].get("done", false)):
		pins[site].gained_blood = int(pins[site].get("gained_blood", 0)) + full
	if amount != 0:
		loot[item] = int(loot.get(item, 0)) + amount
		var here: Dictionary = pins.get(site, {})
		if LOOT_MORE_KINDS.has(String(here.get("kind", ""))) and not bool(here.get("done", false)):  # 털다가 지면 잃을 것 (C-118)
			var gained: Dictionary = here.get("gained", {})
			gained[item] = int(gained.get(item, 0)) + amount
			here.gained = gained


# ── 털기 위험 (C-118) ──────────────────────────────────

## 더 털 수 있는 핀 (도적 야영지 · 보급 창고)
const LOOT_MORE_KINDS: Array[String] = ["bandit", "depot"]


## 지금 차례가 몇 번째 털기인가 (0 = 첫 전투 · 털 수 없는 핀)
func loot_more_count(pin: Dictionary) -> int:
	return int(pin.get("index", 0)) if LOOT_MORE_KINDS.has(String(pin.get("kind", ""))) and not bool(pin.get("event_battle", false)) else 0


## 남은 털기 수
func loot_more_left(pin: Dictionary) -> int:
	return maxi((pin.get("battles", []) as Array).size() - maxi(int(pin.get("index", 0)), 1), 0) if LOOT_MORE_KINDS.has(String(pin.get("kind", ""))) else 0


## 핀 창 · 살펴보기의 미리 보기: 「적 Lv+n · 정예 30% · 보상 ×1.5 · 지면 다 잃음」
func loot_more_note(pin: Dictionary) -> String:
	var n: int = loot_more_count(pin)
	var parts: PackedStringArray = ["적 Lv+%d" % (n * rules.loot_more_level)]
	if n >= rules.loot_more_elite_from and _kind_entry(rules.loot_more_elites, String(pin.kind)) != "":
		parts.append("정예 %d%%" % roundi(rules.loot_more_elite_chance * 100))
	parts.append("보상 ×%s" % String.num(pow(rules.loot_more_reward_mult, n), 2))
	if n == 1:
		parts.append("금고" if pin.kind == "bandit" else "창고 안쪽")
	elif n >= rules.loot_more_max:
		parts.append("좋은 보상 %d%%" % roundi(rules.loot_more_good_chance * 100))
	parts.append("지면 여기서 얻은 것을 다 잃음")
	if bool(pin.get("safe_loot", false)):
		return "연습이라 위험 없음 — 보통은 " + " · ".join(parts)
	return " · ".join(parts)


## "종류:값|종류:값" 에서 그 종류의 값
func _kind_entry(table: String, kind: String) -> String:
	for entry in table.split("|", false):
		if entry.get_slice(":", 0) == kind:
			return entry.get_slice(":", 1)
	return ""


func _tier(enemy_id: String) -> BattleTypes.Tier:
	var path: String = "res://data/enemies/%s.tres" % enemy_id
	return (load(path) as UnitData).tier if ResourceLoader.exists(path) else BattleTypes.Tier.NORMAL


func _pin_site(pin: Dictionary) -> String:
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
			return "피 많이 · 금화 · 포로 (제압)" + (" · 금고" if pin.battles.size() > 1 else "")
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
			return "쉼터 · 회복약 · 포탈" if base_open(_pin_site(pin)) else "마을 일 (%s)을 풀면 포탈이 열림" % base_task_text(_pin_site(pin))
		"base_quest":
			return "거점의 포탈이 열림"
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


func _item_name(item: String) -> String:
	match item:
		"wood", "stone", "steel":
			return TerritoryLogic.RESOURCE_NAMES[item]
		"gold":
			return "금화"
		"blood":
			return "피"
		"residents":
			return "영지민"
	return TerritoryLogic.resource_name(item)  # 재료 아이템 · 식량 · 마법 재료 (C-112)


func _unit_name(unit_id: String) -> String:
	return Units.of(unit_id).display_name if Units.exists(unit_id) else unit_id


# ── 빈 칸 작은 일 (C-110) ─────────────────────────────

## 핀 없는 칸 · 끝낸 핀 칸에 들어올 때마다 하나: 작은 채집 · 혼잣말 · 흔적 · 기습 (확률은 rules.small_chance, 1~3일 기습 없음). 한 일을 문장으로
func small_event() -> String:
	var table: Dictionary = {}
	for entry in rules.small_chance.split("|", false):
		table[entry.get_slice(":", 0)] = float(entry.get_slice(":", 1))
	if day <= rules.small_ambush_until_day:
		table.erase("ambush")
	var total: float = 0.0
	for w: float in table.values():
		total += w
	var roll: float = rng.randf() * total
	var pick: String = "chatter"
	for key: String in table:
		roll -= float(table[key])
		if roll <= 0.0:
			pick = key
			break
	var text: String = ""
	match pick:
		"gather":
			text = _small_gather()
		"trace":
			text = _small_trace()
		"ambush":
			text = _small_ambush()
	if text == "":
		text = _small_chatter()
	if text != "기습!":  # 기습은 전투 요청이 알림을 냄
		message.emit(text)
		changed.emit()
	return text


## "west:herb,wood|east:…" 같은 표에서 그 영지 값 (없으면 "")
func _realm_entry(table: String, realm: String) -> String:
	for entry in table.split("|", false):
		if entry.get_slice(":", 0) == realm:
			return entry.get_slice(":", 1)
	return ""


## 작은 채집: 그 영지 자원 중 하나 +small_gather_min~max (0분)
func _small_gather() -> String:
	var realm: String = site_realm(site)
	var items: PackedStringArray = _realm_entry(rules.small_gather, realm).split(",", false)
	if items.is_empty():
		return ""
	var item: String = items[rng.randi_range(0, items.size() - 1)]
	if rng.randi_range(1, 100) <= rules.small_magic_chance and _realm_entry(rules.small_magic, realm) != "":  # 그 영지 마법 재료가 섞임 (C-112)
		item = _realm_entry(rules.small_magic, realm)
	elif rng.randi_range(1, 100) <= rules.research_small_chance and _realm_entry(rules.research_mat, realm) != "":  # 연구 재료 (C-154)
		item = _realm_entry(rules.research_mat, realm)
	var amount: int = rng.randi_range(rules.small_gather_min, rules.small_gather_max)
	_add_loot(item, amount)
	return "길가에서 주웠다: %s +%d" % [_item_name(item), amount]


## 혼잣말: 파티 동료 한 줄 (없으면 영주). 새벽이 가까우면 새벽 줄, 아니면 그 방향 줄 (글은 data/field/night_chatter.json, writer 몫)
func _small_chatter() -> String:
	var lines: Dictionary = _chatter_lines()
	var key: String = "dawn" if is_warning() and lines.has("dawn") else site_realm(site)
	var list: Array = lines.get(key, lines.get("any", []))
	if list.is_empty():
		return "바람 소리뿐이다."
	var speakers: Array[String] = []
	for id in party_ids:
		if id != "lord" and Units.exists(id):
			speakers.append(_unit_name(id))
	var who: String = speakers[rng.randi_range(0, speakers.size() - 1)] if not speakers.is_empty() else "미라벨"
	var own: Dictionary = (lines.get("mates", {}) as Dictionary).get(who, {})  # 이름 있는 동료는 자기 말투로
	if not own.is_empty():
		list = own.get("dawn", list) if key == "dawn" else (own.get(key, []) as Array) + (own.get("any", []) as Array)
	return "%s: 「%s」" % [who, String(list[rng.randi_range(0, list.size() - 1)])]


static var _chatter_cache: Dictionary = {}


static func _chatter_lines() -> Dictionary:
	if _chatter_cache.is_empty() and FileAccess.file_exists(CHATTER_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CHATTER_PATH))
		if parsed is Dictionary:
			_chatter_cache = parsed
	return _chatter_cache


## 흔적: 아직 안 보이는 핀 칸 중 길로 가장 가까운 곳 하나를 드러냄 (1막 동안 보임). 없으면 "" (→ 혼잣말)
func _small_trace() -> String:
	var seen: Dictionary = {site: true}
	var frontier: Array[String] = [site]
	while not frontier.is_empty():
		var next: Array[String] = []
		for cur in frontier:
			for other in _road_neighbors(cur):
				if seen.has(other) or not site_open(other):
					continue
				seen[other] = true
				if not site_visible(other) and not pin_at(other).is_empty():
					flags["shown:" + other] = true
					var pin: Dictionary = pin_at(other)
					return "흔적을 찾았다. %s 쪽에 %s %s 있다." % [String(map.site(other).name), GROUP_ICONS.get(PIN_GROUPS.get(pin.kind, "mystery"), "?"), BattleTypes.josa(String(KIND_NAMES.get(pin.kind, pin.kind)).trim_suffix(" ⚑"), "이", "가")]
				next.append(other)
		frontier = next
	return ""


## 기습: 그 구역 무리에서 약한 적 1~2마리, 적 선제 (기습 규칙 그대로). 그 칸에 잠깐 기습 핀을 둠
func _small_ambush() -> String:
	var table: PackedStringArray = String(map.zone(String(map.site(site).get("zone", ""))).get("encounters", "")).split(";", false)
	if table.is_empty():
		return ""
	var group: PackedStringArray = table[rng.randi_range(0, table.size() - 1)].split("|", false)
	var count: int = mini(rng.randi_range(rules.small_ambush_min, rules.small_ambush_max), group.size())
	var no_events: Array[NightEventData] = []
	var pin: Dictionary = pins_maker._make_pin("ambush", site, no_events)
	pin.battles = ["|".join(group.slice(0, count))]
	pin.enemy_first = [true]
	pin.event_battle = true
	pins[site] = pin
	message.emit("어둠 속에서 무언가 덮쳐 왔다!")
	fight._request_pin_battle(pin)
	return "기습!"

# ── 중단 저장 (field-play.md 8장: 핀 하나를 끝낼 때마다) ──────────

func to_dict() -> Dictionary:
	return {"map": map.resource_path, "day": day, "tutorial_step": tutorial_step, "realms_visited": realms_visited.duplicate(), "finale_result": finale_result, "finale_realm": finale_realm, "start_clock": start_clock,
		"minutes": minutes, "routed": routed, "main_lost": main_lost, "returned": returned, "site": site, "pins": pins.duplicate(true), "loot": loot.duplicate(), "flags": flags.duplicate(), "guide_wolf": guide_wolf, "smoke_ready": smoke_ready, "crypt_lamp": crypt_lamp, "village_junk": village_junk.duplicate(true),
		"recruit_points": recruit_points.duplicate(), "rescue_pins": rescue_pins.duplicate(true), "oath_rescues": oath_rescues.duplicate(true), "visited": visited.duplicate(), "suspicion_cut": suspicion_cut, "quest_kills": quest_kills.duplicate(), "quest_humans": quest_humans, "quest_church": quest_church, "quest_rescued": quest_rescued, "wagon": wagon, "base_rested": base_rested, "blood_return_left": blood_return_left, 
		"walked": walked.duplicate(), "sun_hits": sun_hits,
		"suspicion": suspicion, "notes": notes.duplicate(), "drank_traveler": drank_traveler, "captives": captives.duplicate(), "loyalty_change": loyalty_change, "stage": stage, "traveler_cut": traveler_cut, "wins": wins,
		"move_mult": move_mult, "night_length": night_length, "sun_grace": sun_grace, "no_fog": no_fog, "revealed": revealed, "party_level": party_level, "party_power": party_power, "party_weakest": party_weakest,
		"suspicion_stage": suspicion_stage, "sus": sus.to_dict(), "fake_hunt_allowed": fake_hunt_allowed, "fake_hunt_site": fake_hunt_site, "fake_hunt_done": fake_hunt_done,
		"alarm": alarm, "home_site": home_site, "blood_pool": blood_pool, "blood_full": blood_full, "blood_spent": blood_spent, "dwarf_favor": dwarf_favor, "favor_gain": favor_gain, "favor_gifted": favor_gifted, "steel_bought": steel_bought, "favor_quest_open": favor_quest_open, "favor_quest_done": favor_quest_done, "cart": cart, "cart_visited": cart_visited,
		"party_heal_pct": party_heal_pct, "party_floor_pct": party_floor_pct, "breath_used": breath_used, "specials": specials.duplicate(true), "siege_site": siege_site, "siege_result": siege_result, "baron": baron.duplicate(), "baron_pushed": baron_pushed, "east_wins": east_wins, "trap_night": trap_night, "trap_cleared": trap_cleared, "checkpoint_slain": checkpoint_slain, "west_only": west_only, "bram_id": bram_id, "side_state": side_state.duplicate(true), "artisans_owned": artisans_owned.duplicate(), "blueprints_owned": blueprints_owned.duplicate(), "portal_hops_max": portal_hops_max, "portal_hops_left": portal_hops_left, "stock_have": stock_have.duplicate(), "stock_spent": stock_spent.duplicate()}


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
	night.side_state = d.get("side_state", {}).duplicate(true)
	night.artisans_owned.assign(d.get("artisans_owned", []))
	night.blueprints_owned.assign(d.get("blueprints_owned", []))
	night.portal_hops_max = int(d.get("portal_hops_max", 0))
	night.portal_hops_left = int(d.get("portal_hops_left", 0))
	for key: String in d.get("stock_have", {}):
		night.stock_have[key] = int(d.stock_have[key])
	for key: String in d.get("stock_spent", {}):
		night.stock_spent[key] = int(d.stock_spent[key])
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
	for at: String in night.pins.keys():  # 옛 저장의 반복 사냥 핀 (C-323: 사냥터도 한 번이면 끝). 「더 털기」 중 (index 1↑) · 이름 붙은 핀은 남김
		var old: Dictionary = night.pins[at]
		if night.held_hunt(at) != "" and String(old.get("kind", "")) == night.held_hunt(at) and int(old.index) == 0 and not bool(old.get("event_battle", false)) and not old.has("title"):
			night.pins.erase(at)
	night.guide_wolf = bool(d.get("guide_wolf", false))
	night.smoke_ready = bool(d.get("smoke_ready", false))
	night.crypt_lamp = bool(d.get("crypt_lamp", false))
	night.village_junk.assign(d.get("village_junk", []))
	night.recruit_points = _kept_sites(d.get("recruit_points", {}))
	night.rescue_pins = _kept_sites(d.get("rescue_pins", {}))
	night.oath_rescues.assign(d.get("oath_rescues", []).filter(func(info: Dictionary) -> bool: return not site_gone(String(info.get("site", "")))))
	for v in d.get("visited", []):
		if not site_gone(String(v)):
			night.visited.append(String(v))
	if site_gone(String(d.site)):  # 대신 선 자리는 가 본 자리
		night.flags["seen:" + night.site] = true
		if not night.visited.has(night.site):
			night.visited.append(night.site)
	night.wagon = bool(d.get("wagon", false))
	night.wagon_cut = float(d.get("wagon_cut", 0.0))
	night.suspicion_cut = int(d.get("suspicion_cut", 0))
	night.quest_kills = d.get("quest_kills", {}).duplicate()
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
	night.revealed = int(d.get("revealed", 0))
	night.suspicion = int(d.get("suspicion", 0))
	night.notes.assign(d.get("notes", []))
	night.drank_traveler = bool(d.get("drank_traveler", false))
	night.captives.assign(d.get("captives", []))
	night.loyalty_change = int(d.get("loyalty_change", 0))
	night.stage = int(d.get("stage", 1))
	night.traveler_cut = int(d.get("traveler_cut", 0))
	for pin in lost_quests:
		night._move_quest_pin(pin)
	return night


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
func _move_quest_pin(pin: Dictionary) -> void:
	var to: String = ""
	if String(pin.kind) == "base_quest":
		to = pins_maker._base_quest_site(String(pin.get("base", "")))
	elif pin.has("side_clue"):
		to = pins_maker._side_site({"realm": String(pin.side_clue), "kind": "twig", "kmin": 1, "kmax": 23})
	elif SIDE_FIGHTS.has(String(pin.get("side", ""))):
		to = pins_maker._side_site(SIDE_FIGHTS[String(pin.side)])
	if to == "" or to == site:
		to = renamed_site(String(pin.site))
	if site_role(to) != "":  # 거점 · 강한 몹 자리는 덮지 않음 (서브 퀘스트는 다음 밤에 다시 놓임)
		return
	pin.site = to
	pins[to] = pin
	if String(pin.kind) == "base_quest":
		flags["shown:" + to] = true


## 글 이벤트 효과 값: 정수 그대로, 단계별 배열이면 지금 영지 단계 값 (C-050)
func staged(value: Variant) -> int:
	if value is Array:
		var list: Array = value
		return int(list[clampi(stage - 1, 0, list.size() - 1)]) if not list.is_empty() else 0
	return int(value)


# ── 잔가지 끝 보상 · 숨은 자리 (C-117 · C-112 ⑦) ─────────────

## 숨은 자리 6 (C-176, field-play.md 16장): 띠마다 정해진 숨은 칸 (지도 kind hidden · role hidden_<id>) + 숨은 길. 단서 깃발 (heard:<id> 소문 · map:<id> 지도)이 없으면
## 그리지도 이동하지도 않음 (안개가 걷혀도 · 「그림자 군주」로도). 단서를 얻으면 1막 내내 보임 · 안 닫힘. 그 칸에 지키는 무리 핀 (자리 레벨 +2) → 여는 조건이 맞으면 싸움 → 이기면 보상, cleared:<id>.
## site 숨은 칸 · band 띠 · open 여는 조건 ("" 없음 · solo 영주 혼자 · midnight 0~2시 · item:<아이템> 1개 씀 · companion:<동료 id>|<자원>:<수> 동료가 파티에 또는 자원을 씀, blacksmith = 볼크) ·
## lock 조건이 안 맞을 때 핀 창 한 줄 · rumor 소문 문장 (마을 소문 · 희귀 보상) · clues 단서 (설명용)
const HIDDEN: Dictionary = {
	"goblin_den": {"name": "고블린 비밀 굴", "site": "h_goblin_den", "realm": "east", "band": 1, "open": "", "lock": "",
		"battles": ["bandit_raider|powder_bandit|bandit_accountant"], "loot": {"gold": 150, "alch_oil": 4}, "blueprint": false,
		"rumor": "「큰길 갈림목 바위 밑에 고블린들이 비상금을 숨긴 굴이 있다더군.」",
		"clues": "고블린 지도 장수의 지도 · 동 큰길 나그네",
		"text": "고블린들의 비상금이 쏟아진다. 주인들은 아마 화가 많이 날 것이다."},
	"fairy_ring": {"name": "요정 고리", "site": "h_fairy_ring", "realm": "west", "band": 2, "open": "solo", "lock": "혼자 오라는 웃음소리 — 동료를 두고 영주 혼자 와야 열린다",
		"battles": ["spider|bat_swarm|spider"], "loot": {"moon_herb": 8, "shadow_silk": 6}, "blueprint": true,
		"rumor": "「숲 북쪽 끝에서 아이 웃음소리를 들었소. 혼자일 때만 들린다더군.」",
		"clues": "박쥐 정찰 (2칸 안) · 길 잃은 사람",
		"text": "요정들이 웃으며 흩어진다. 버섯 고리 안에 월광초가 가득하다."},
	"moon_gate": {"name": "달의 문", "site": "h_moon_gate", "realm": "west", "band": 2, "open": "midnight", "lock": "달빛 빈터 — 자정에만 열린다 (0~2시)",
		"battles": ["sigil_wolf|wolf_alpha|sigil_wolf"], "loot": {"moon_fang": 4}, "blueprint": false, "title": "달의 늑대",
		"rumor": "「달빛 빈터 한가운데, 자정이면 문이 열린다.」",
		"clues": "늑대인간 주술사 소문 · 덫에 걸린 사냥꾼을 풀어 줌",
		"text": "늙은 달의 늑대가 쓰러지며 은빛 송곳니를 남긴다."},
	"saint_tomb": {"name": "잠든 성자의 묘", "site": "h_saint_tomb", "realm": "south", "band": 3, "open": "item:mana_lantern", "lock": "등불 없이는 내려갈 수 없다 (마석 등불 1개를 씀)",
		"battles": ["wraith|ruin_golem|wraith"], "loot": {"soul_ash": 10, "votive_wax": 4}, "blueprint": false, "title": "잠든 성자의 파수꾼",
		"rumor": "「묘소 맨 아래층보다 더 아래가 있소. 빛 없이는 아무도 못 내려갔지.」",
		"clues": "망령 수도원 의뢰 끝 · 수도원 소문",
		"text": "성자의 관 위에 누군가의 이름이 새겨져 있다. 영지 어딘가에 그 이름을 아는 장인이 있을 것이다."},
	"forgotten_forge": {"name": "잊힌 대장간", "site": "h_forgotten_forge", "realm": "north", "band": 3, "open": "companion:blacksmith|steel:10", "lock": "무너진 벽 — 볼크라면 뚫을 텐데… (또는 강철 10)",
		"battles": ["ore_beast|ruin_golem|ore_beast"], "loot": {"rune_stone": 5, "mana_stone": 3, "ember_core": 1}, "blueprint": true,
		"rumor": "「무너진 갱도 안쪽 벽 너머에서 망치 소리가 들린대.」",
		"clues": "드워프 소문 · 광부의 지도",
		"text": "식은 화덕 옆에 드워프식 설계도가 말려 있다."},
	"vampire_keep": {"name": "옛 뱀파이어 성터", "site": "h_vampire_keep", "realm": "south", "band": 4, "open": "", "lock": "",
		"battles": ["hunter_knight|silver_monk|vigilante"], "loot": {"blood": 40}, "blueprint": true, "trinket": true,
		"rumor": "「남과 서 사이, 옛 성이 무너진 자리에 붉은 문장이 남아 있다지.」",
		"clues": "망령 수도원 소문 · 금니의 장부 뒤 세바스 · 그레이 길잡이",
		"text": "무너진 성벽에 붉은 문장이 남아 있다. 미라벨은 그 문장을 오래 바라보았다."},
}
## 일지 (J) 「숨은 자리」 칸 6 (C-176): [{id, name, state: "unknown" 물음표 · "known" 단서 · "cleared" 깸, band, realm, lock}]
static func hidden_rows(all_flags: Dictionary) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for id: String in HIDDEN:
		var h: Dictionary = HIDDEN[id]
		var state: String = "cleared" if all_flags.has("cleared:" + id) else ("known" if all_flags.has("heard:" + id) or all_flags.has("map:" + id) else "unknown")
		rows.append({"id": id, "name": String(h.name), "state": state, "band": int(h.band), "realm": String(h.realm), "lock": String(h.get("lock", ""))})
	return rows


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
	return flags.has("heard:" + id) or flags.has("map:" + id) or flags.has("cleared:" + id)


## 단서 하나를 얻음 → 숨은 칸 · 숨은 길이 드러남 + 세바스 한 줄 (이미 알면 아무것도 안 함). why = 단서 한 줄 (그 앞에 띄움)
func reveal_hidden(id: String, why: String = "") -> bool:
	if not HIDDEN.has(id) or hidden_known(id):
		return false
	flags["heard:" + id] = true
	_path_cache.clear()
	_home_cache.clear()
	var h: Dictionary = HIDDEN[id]
	if why != "":
		message.emit(why)
	message.emit("세바스: 「%s」 — 지도에 표시해 두었습니다. (%d띠 · %s)" % [String(h.name), int(h.band), String(NightMapData.REALMS.get(site_realm(String(h.site)), {}).get("short", ""))])
	if not west_only and site_open(String(h.site)):
		pins_maker._place_hidden_pin(id)
	return true


## 단서 없는 숨은 자리 하나에 소문 (희귀 보상). 다 드러났으면 ""
func _reveal_hidden_clue() -> String:
	var left: Array[String] = hidden_unknown()
	if left.is_empty():
		return ""
	var id: String = left[rng.randi_range(0, left.size() - 1)]
	reveal_hidden(id, "길 끝 바위에 누군가 새겨 둔 글: " + String(HIDDEN[id].rumor))
	return "숨은 자리 소문 — %s" % String(HIDDEN[id].name)


## 아직 단서가 없는 숨은 자리
func hidden_unknown() -> Array[String]:
	var left: Array[String] = []
	for id: String in HIDDEN:
		if not hidden_known(id):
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
	elif open.begins_with("companion:"):
		var unit: String = open.get_slice(":", 1).get_slice("|", 0)
		var res: String = open.get_slice("|", 1)
		ok = in_party(unit) or int(stock_have.get(res.get_slice(":", 0), 0)) - int(stock_spent.get(res.get_slice(":", 0), 0)) >= int(res.get_slice(":", 1))
	return "" if ok else String(h.get("lock", "닫혀 있다"))


## 여는 조건에 드는 값을 냄 (전투를 시작할 때 한 번): 등불 1 · 볼크가 없으면 강철
func _pay_hidden(id: String) -> String:
	var open: String = String(HIDDEN[id].get("open", ""))
	var cost: Dictionary = {}
	if open.begins_with("item:"):
		cost[open.get_slice(":", 1)] = 1
	elif open.begins_with("companion:") and not in_party(open.get_slice(":", 1).get_slice("|", 0)):
		var res: String = open.get_slice("|", 1)
		cost[res.get_slice(":", 0)] = int(res.get_slice(":", 1))
	var parts: PackedStringArray = []
	for key: String in cost:
		stock_spent[key] = int(stock_spent.get(key, 0)) + int(cost[key])
		parts.append("%s −%d" % [_item_name(key), int(cost[key])])
	return " · ".join(parts)


const HIDDEN_LEVEL_UP: int = 2


## 잔가지 끝 핀을 엶 (지키는 적이 있으면 이긴 뒤): 작은 보상 / 좋은 보상 / 희귀. 등급과 상관없이 1막에 한 번 (used, C-306)
func _twig_reward(pin: Dictionary) -> String:
	var at: String = _pin_site(pin)
	_use_up(at, true)
	var parts: PackedStringArray = []
	match String(pin.kind):
		"twig_good":
			if bool(pin.get("good", false)):
				parts.append(_good_reward(at))
				flags["twig_taken:" + at] = true
			else:
				parts.append(_small_reward(at))
				parts.append(_small_reward(at))
		"twig_great":
			parts.append(_good_reward(at))
			_add_loot("gold", rules.twig_great_gold)
			parts.append("금화 +%d" % rules.twig_great_gold)
			flags["twig_taken:" + at] = true
			if bool(pin.get("rare", false)):
				parts.append(_rare_reward(at))
		_:
			parts.append(_small_reward(at))
	return "길 끝에서 찾았다: " + " · ".join(parts)


## 작은 보상: 그 영지 자원 조금 또는 금화 조금
func _small_reward(at: String) -> String:
	var items: PackedStringArray = _realm_entry(rules.small_gather, site_realm(at)).split(",", false)
	if items.is_empty() or rng.randf() < 0.5:
		var gold: int = rng.randi_range(rules.twig_small_gold_min, rules.twig_small_gold_max)
		_add_loot("gold", gold)
		return "금화 +%d" % gold
	var item: String = items[rng.randi_range(0, items.size() - 1)]
	var amount: int = rng.randi_range(rules.twig_small_min, rules.twig_small_max)
	_add_loot(item, amount)
	return "%s +%d" % [_item_name(item), amount]


## 좋은 보상: 장신구 · 재료 ×2 (그 영지 자원 둘) · 마법 재료 중 하나
func _good_reward(at: String) -> String:
	var realm: String = site_realm(at)
	var items: PackedStringArray = _realm_entry(rules.small_gather, realm).split(",", false)
	var magic: String = _realm_entry(rules.small_magic, realm)
	var options: Array[String] = ["trinket"]
	if not items.is_empty():
		options.append("goods")
	if magic != "":
		options.append("magic")
	match options[rng.randi_range(0, options.size() - 1)]:
		"goods":
			var parts: PackedStringArray = []
			for item in items:
				_add_loot(item, rules.twig_good_amount)
				parts.append("%s +%d" % [_item_name(item), rules.twig_good_amount])
			return " · ".join(parts)
		"magic":
			_add_loot(magic, rules.twig_good_magic)
			return "%s +%d" % [_item_name(magic), rules.twig_good_magic]
	specials.append({"type": "trinket", "source": "chest"})
	return "장신구 하나"


## 희귀 보상: 설계도 · 동료 단서 · 숨은 자리 소문 (단서 없는 곳이 있을 때, C-176)
func _rare_reward(_at: String) -> String:
	var options: Array[String] = ["blueprint", "recruit"]
	if not hidden_unknown().is_empty():
		options.append("hidden")
	match options[rng.randi_range(0, options.size() - 1)]:
		"recruit":
			specials.append({"type": "lost_recruit"})
			return "누군가 머물다 간 흔적 (동료 단서)"
		"hidden":
			return _reveal_hidden_clue()
	_blueprint("")
	return "설계도"


## 숨은 자리를 지키는 무리를 이김 → 보상 (한 번)
func _hidden_reward(id: String) -> void:
	var h: Dictionary = HIDDEN[id]
	flags["cleared:" + id] = true
	_path_cache.clear()
	for key: String in h.loot:
		if key == "blood":
			_gain_blood(int(h.loot[key]))
		else:
			_add_loot(key, int(h.loot[key]))
	if bool(h.get("blueprint", false)):
		_blueprint("")
	if bool(h.get("trinket", false)):
		specials.append({"type": "trinket", "source": "boss"})
	message.emit(String(h.text))


## 의뢰 「길 잃은 가족」 (C-114): 가 본 자리의 길 잃은 사람 핀을 데려오지 못했으면 수
func quest_missed_lost() -> int:
	var n: int = 0
	for at in pins:
		var pin: Variant = pins[at]
		if pin is Dictionary and String(pin.get("kind", "")) == "lost" and not bool(pin.get("done", false)) and visited.has(String(at)):
			n += 1
	return n
