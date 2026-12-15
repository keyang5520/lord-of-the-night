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
##   use_bat() · use_dark() · use_scent() — 영주 지도 능력 (field-play.md 7장)
##   go_home() — 출전 위치(성 또는 장악한 초소)까지 가장 빠른 길. 초소면 거기서 성으로 순간 이동 (+30분)
## 시계는 행동할 때만 흐른다 (field.md 1장): 이동 · 전투 · 이벤트 · 채집 · 피 냄새.
## C-085: 지도는 한 장, 성이 가운데 · 가지 4 · 고리 4. 가 본 자리와 그 길 이웃만 보이고 (flags "seen:<자리>" · "shown:<자리>", 1막 동안 남음),
## 해 뜨기 전 돌아올 수 없는 이웃은 🌅 못 감.

signal message(text: String)
signal changed
## 어둠의 상인 마차에 들름 → 화면이 상점 화면 (어두운 색)을 엶 (C-099)
signal cart_opened
## 종족 마을로 들어감 (C-112 ⑤): 화면이 마을 지도를 엶
signal village_opened(site_id: String)
## {enemies: Array[String], enemy_level: int, initiative: FieldLogic.Initiative}
signal battle_requested(request: Dictionary)
## 핀에서 동료가 합류함 (리라 · 핀치). RunState가 받아 파티에 넣는다
signal recruited(unit_id: String)

const BATTLE_KINDS: Array[String] = ["beast", "bandit", "ruin", "church", "boss", "outpost", "wanted", "wolfpack", "caravan", "convoy", "depot", "workshop", "siege", "patrol", "rescue", "dwarf_quest", "ambush"]
const KIND_NAMES: Dictionary = {"beast": "짐승 무리", "bandit": "도적 야영지", "ruin": "유적 · 예배당", "church": "교회 야영지",
	"traveler": "나그네", "event": "글 이벤트", "gather": "채집", "treasure": "보물", "boss": "보스",
	"outpost": "초소", "wanted": "현상수배 정예", "wolfpack": "늑대 무리 이동", "caravan": "상단 행렬", "convoy": "포로 호송대",
	"spring": "피의 샘", "altar": "달빛 제단", "peddler": "떠돌이 행상", "lost": "길 잃은 사람", "grave": "무덤 도굴꾼", "trap": "함정 숲길",
	"scout": "드워프 국경 정찰", "depot": "드워프 보급 창고", "abduct": "종족 마을", "workshop": "드워프 공방", "siege": "포위된 초소", "patrol": "순찰대", "dwarf_quest": "드워프 의뢰", "black_cart": "어둠의 상인 「검은 마차」",
	"rescue": "구출 (기한)", "rescue_wait": "붙잡힌 사람 (?)", "ambush": "기습"}
## 핀 아이콘 5묶음 (C-053): ⚔ 사냥 · ☠ 강적 · 👤 사람 · ✦ 쉼터 · ? 수수께끼 · ♛ 보스
const PIN_GROUPS: Dictionary = {"beast": "hunt", "bandit": "hunt", "ruin": "hunt", "church": "hunt", "wolfpack": "hunt", "caravan": "hunt", "patrol": "hunt",
	"wanted": "elite", "outpost": "elite", "workshop": "elite", "depot": "elite", "siege": "elite", "rescue": "elite", "rescue_wait": "people", "ambush": "hunt", "dwarf_quest": "elite", "black_cart": "rest",
	"traveler": "people", "convoy": "people", "lost": "people", "abduct": "people",
	"spring": "rest", "altar": "rest", "gather": "rest", "treasure": "rest", "peddler": "rest",
	"event": "mystery", "grave": "mystery", "trap": "mystery", "scout": "mystery", "boss": "boss"}
const GROUP_ICONS: Dictionary = {"hunt": "⚔", "elite": "☠", "people": "👤", "rest": "✦", "mystery": "?", "boss": "♛"}
const GROUP_NAMES: Dictionary = {"hunt": "사냥", "elite": "강적", "people": "사람", "rest": "쉼터", "mystery": "수수께끼", "boss": "보스 (보름)"}
## 드워프 핀 (분노가 오름, C-053 ⑤)
const DWARF_KINDS: Array[String] = ["scout", "depot", "abduct", "workshop"]
## 종족 마을 자리 → 마을 데이터 (C-112 ⑤ · ⑥). 마을 핀은 늘 있음 (적대 · 점령은 flags hostile: · occupied:)
const VILLAGES: Dictionary = {"dwarf_village": "res://data/villages/dwarf_village.tres", "wolf_village": "res://data/villages/wolf_village.tres", "goblin_market": "res://data/villages/goblin_market.tres", "wraith_abbey": "res://data/villages/wraith_abbey.tres"}
## 현상수배 정예 (C-053 ⑦ · C-085: 자리마다). 이름은 임시 (writer 몫). 한 번 잡으면 끝 (flags "wanted:<id>").
## site = 나오는 자리 (그 자리의 핀 목록에 wanted). site가 빈 줄은 지도에 나올 자리가 없음 (기획 확인 중)
const WANTED: Array[Dictionary] = [
	{"id": "bone_abbot", "name": "(임시) 뼈 수도원장", "site": "crypt_3", "group": "ruin_skeleton|ruin_golem|ruin_skeleton", "level": 8, "gold": 120},
	{"id": "black_powder", "name": "(임시) 검은 화약", "site": "trade_road", "group": "bandit_raider|powder_bandit|powder_bandit", "level": 10, "gold": 120},
	{"id": "iron_howl", "name": "(임시) 쇠울음", "site": "wild_edge", "group": "were_scout|were_scout|wolf", "level": 11, "gold": 180},
	{"id": "rust_beard", "name": "(임시) 녹슨 수염", "site": "", "group": "dwarf_shield|dwarf_gunner|turret", "level": 12, "gold": 200},
	{"id": "one_eye", "name": "(임시) 외눈 그르렁", "site": "", "group": "wolf|sigil_wolf|wolf", "level": 4, "gold": 60},
	{"id": "red_ledger", "name": "(임시) 붉은 장부", "site": "", "group": "bandit|bandit_accountant|bandit_archer", "level": 4, "gold": 80},
]
## 특별 핀 (C-053 ④): 밤마다 1~2개, 자리 목록에 그 종류가 있어야
## 의뢰 「인간은 죽이지 말 것」의 인간 (C-114)
const QUEST_HUMAN_FACTIONS: Array[String] = ["bandit", "church", "empire", "hunter"]
const SPECIAL_KINDS: Array[String] = ["spring", "peddler", "lost", "grave", "trap", "caravan", "convoy", "wolfpack", "wanted", "altar"]
## 지도 능력이 있는 동료 (field-play.md 7장): 볼크(대장장이) 길 뚫기 · 리라(사냥꾼) 멀리 보기 · 마르타(요리사) 자물쇠 따기
const VOLK: String = "blacksmith"
const LIRA: String = "hunter"
const MARTHA: String = "cook"
## C-053 동료 지도 능력: 핀치 뇌물 · 루 늑대 길 · 오스릭 야영
const FINCH: String = "tax_officer"
const LU: String = "wolf_child"
const OSRIC: String = "alchemist"
const EVENT_DIR: String = "res://data/night_events/"
## 빈 칸 혼잣말 글 (C-110, 방향마다 · 새벽)
const CHATTER_PATH: String = "res://data/field/night_chatter.json"

var map: NightMapData
var rules: FieldRules
var day: int = 1
## 튜토리얼 밤 번호 (C-064, RunState.tutorial_step): 0이면 날로 찾음
var tutorial_step: int = 0
## "full" 보름 · "new" 그믐 · "" 보통
var moon: String = ""
## 보름 보스를 놓을 밤인가 (RunPlan.boss_nights)
var boss_night: bool = false
## 이 밤의 보스 무리 (C-058, RunPlan.boss_groups): {group, level, site}. 비면 지도의 첫 보스
var boss_override: Dictionary = {}
## 밤이 시작한 시각 (0시부터 분): 보통 18:00, 보름 16:00, 그믐 20:00, 첫 밤 22:00. 06:00이 새벽
var start_clock: int = 18 * 60
## 밤 시작부터 흐른 분 · 새벽(06:00)까지의 길이
var minutes: int = 0
var night_length: int = 12 * 60
## 영주가 있는 자리
var site: String = "castle"
## 출전 위치 (C-053): 성 또는 장악한 초소. 돌아올 곳도 여기 (초소면 거기서 성으로 순간 이동 +outpost_home_minutes)
var home_site: String = "castle"
## 영지 피 (밤 시작 때 RunState가 넣음) · 이 밤 지도 능력에 쓴 영지 피 (귀환 때 RunState가 뺌, C-053)
var blood_pool: int = 0
var blood_spent: int = 0
## 드워프의 분노 (RunState가 넣음) · 이 밤에 더한 분노 · 드워프 핀을 건드렸나 (C-053 ⑥)
var dwarf_rage: int = 0
var rage_gain: int = 0
## 드워프 호감 (C-099 8장): 밤이 시작할 때 값 · 이 밤에 바뀐 값 · 선물 했나 · 산 강철 · 의뢰 핀을 놓나 (런이 정함)
var dwarf_favor: int = 20
var favor_gain: int = 0
var favor_gifted: bool = false
var steel_bought: int = 0
var favor_quest_open: bool = false
var favor_quest_done: bool = false
## 어둠의 상인 「검은 마차」 (C-099 9장): 이 밤 성 칸에 오나 (런이 정함) · 들렀나
var cart: bool = false
var cart_visited: bool = false
## 이 밤 파티 HP 회복 % (피의 샘 · 오스릭 야영, 런이 적용하고 0으로)
var party_heal_pct: int = 0
var camp_used: bool = false
## 설계도 · 드워프 영지민 등 밤의 특별 전리품 (RunState가 영지로)
var specials: Array[Dictionary] = []
## 오늘 밤 보복으로 포위된 초소 (RunState가 넣음, C-053 ⑥). 막으면 분노 −30
var siege_site: String = ""
var siege_result: String = ""
## 영지에 이미 있는 장인 종류 (RunState가 넣음, C-054: 한 종류 한 명 · 잃으면 다시 나옴)
var artisans_owned: Array[String] = []
## 박쥐 둥지 (설계도): 피 냄새 비용 0
var scent_blood_free: bool = false
## 자리 id → 핀 {kind, battles: [적|적], level, enemy_first: [bool], index, event, recruit, done, scented}
var pins: Dictionary = {}
## 이 밤에 얻은 것: 아이템 id(또는 wood·stone·steel·gold·blood·residents·exp) → 수
var loot: Dictionary = {}
## 1막 동안 남는 상태 (런이 넘겨줌): "seen:<자리>" 가 본 자리 · "shown:<자리>" 피 냄새 · 정찰로 드러낸 자리 (안개, C-085) ·
## "outpost:<자리>" 장악한 초소 · "looted:<자리>" 털린 장소 (C-053)
var flags: Dictionary = {}
var party_ids: Array[String] = []
var party_level: float = 1.0
## 파티 전투력 (RunState.party_power, 위험도 해골용). 0이면 party_ids · party_level로 어림
var party_power: float = 0.0
## 이 밤 핀에 숨어 있는 사람: 자리 id → 구출 id (C-099 ★4 기한 구출, 이기면 합류)
var recruit_points: Dictionary = {}
## ★4 기한 구출 (C-099): 자리 id → {id, name, guard, need (모자란 것, "" = 열림), left (남은 날)} — 런이 넣음
var rescue_pins: Dictionary = {}
## 이 밤에 가 본 자리 (런이 자리별 횟수로 셈)
var visited: Array[String] = []
## 영주 지도 능력 남은 횟수 · 다음 이동은 박쥐로 · 다음 전투는 기습 · 피 냄새를 썼나
var bat_left: int = 2
## 마구간이 있으면 마차 (C-112 ③): 두 칸 이동
var wagon: bool = false
## 포탈 (C-112 ④): 포탈 레벨 (1이면 [표시]) · 표석 자리 · 영지 마석 · 이 밤에 쓴 마석 · 출발 한 줄 (빗나감)
var portal_level: int = 0
var waystones: Array[String] = []
var mana_stones: int = 0
var mana_used: int = 0
var start_note: String = ""
var dark_left: int = 2
var scent_left: int = 1
var bat_next: bool = false
var dark_ready: bool = false
var scent_used: bool = false
## 영주 HP를 써야 할 양 (최대 HP %의 합, 런이 적용하고 0으로)
var lord_hp_cost_pct: int = 0
## 06:00 이후 햇빛 피해 횟수 (런이 영주 HP에 적용)
var sun_hits: int = 0
var returned: bool = false
## 다음 날 의심 · 새벽 보고 한 줄 · 포로 · 동료 충성 변화 (귀환 때 런이 처리)
var suspicion: int = 0
## 망령의 종 (C-112 ⑥): 다음 날 의심 −
var suspicion_cut: int = 0
## 의뢰 게시판 (C-114): 이 밤에 잡은 적 {적 id: 수} · 죽인 인간 · 교회와 싸운 수 · 데려온 길 잃은 사람
var quest_kills: Dictionary = {}
var quest_humans: int = 0
var quest_church: int = 0
var quest_rescued: int = 0
var notes: Array[String] = []
var captives: Array[String] = []
var loyalty_change: int = 0
## 핀 사이 이동 시간 배율 (칙령 달빛 걸음 −10% · 그림자 4장 −20%, C-047)
var move_mult: float = 1.0
## 칙령 (C-055): 피 냄새 맡는 개 = 시간 0 · 냄새 맡은 핀 전투 피 +N% / 새벽 지각생 = 해 뜬 뒤 N분 햇빛 없음 / 그림자 군주 = 안개 없음 (열린 자리가 다 보임)
var scent_free: bool = false
var scent_blood_pct: float = 0.0
var sun_grace: int = 0
var no_fog: bool = false
## 이번 밤 새로 밝힌 자리 수 (칙령 「밤의 지도책」 성장)
var revealed: int = 0
## 이번 밤 이긴 전투 수 (귀환 보상 칙령 카드의 금색 확률, rewards.md 3장)
var wins: int = 0
## 지금 열려 있는 글 이벤트 선택 (전투로 이어지면 끝날 때 닫힘)
var _battle: Dictionary = {}
var witch: WitchLogic = null
## 영지 단계 1~3 (C-050): 글 이벤트의 단계별 값 "15/25/40" 중 고름
var stage: int = 1
var rng: RandomNumberGenerator = RandomNumberGenerator.new()


## 리라가 사냥막을 감독하면 1 (보통 밤 전투 핀 +1, C-052)
var extra_battle_pins: int = 0
## 영지 의심 단계 (C-057, SecretLogic.stage): 2 감시 → 교회 핀 최소 1, 3 수배 → 그 교회 핀이 순찰대 (레벨 +2, 전투 2)
var suspicion_stage: int = 0
## 가짜 뱀파이어 사냥 (C-057): 오늘 밤 할 수 있나 (영지가 정함) · 할 수 있는 자리 (짐승 핀을 막 이긴 곳) · 했나
var fake_hunt_allowed: bool = false
var fake_hunt_site: String = ""
var fake_hunt_done: bool = false
## 북 · 경보 (C-097): 이 밤 드워프 칸에서 싸운 수 (0~alarm_max). 다 차면 남은 북쪽 핀 적 +1레벨 · 순찰대 핀
var alarm: int = 0
## 길 이웃 (박쥐 지름길 빼고) 캐시: 자리 → [자리…]. 안개 · 범위를 그릴 때 자주 불림
var _neighbor_cache: Dictionary = {}


func _init(p_map: NightMapData, p_rules: FieldRules = null, p_day: int = 1, p_moon: String = "", p_start_clock: int = -1) -> void:
	map = p_map
	rules = p_rules if p_rules != null else FieldRules.new()
	day = p_day
	moon = p_moon
	start_clock = p_start_clock if p_start_clock >= 0 else rules.night_start
	if p_start_clock < 0:
		match moon:  # 보름 +2시간 (해 질 녘이 이름) · 그믐 −2시간 (field.md 1장)
			"full":
				start_clock -= rules.full_moon_extra_minutes
			"new":
				start_clock += rules.new_moon_cut_minutes
	var dawn: int = (rules.night_start + rules.night_length) % (24 * 60)
	if p_start_clock >= 0:  # 성문으로 나간 시각부터 (C-068): 보름 · 그믐은 새벽 쪽 끝을 늘리고 줄임
		match moon:
			"full":
				dawn += rules.full_moon_extra_minutes
			"new":
				dawn -= rules.new_moon_cut_minutes
	night_length = posmod(dawn - start_clock, 24 * 60)
	if p_start_clock >= 0:
		night_length = maxi(night_length, rules.min_night_minutes)
	site = map.site_by_role("castle").get("id", "castle")
	home_site = site
	bat_left = rules.bat_uses
	dark_left = rules.dark_uses
	scent_left = rules.scent_uses


# ── 조회 ──────────────────────────────────────────────

## 지금 시각 "21:30"
func clock_text(at: int = -1) -> String:
	var total: int = (start_clock + (minutes if at < 0 else at)) % (24 * 60)
	return "%02d:%02d" % [total / 60, total % 60]


func is_dawn() -> bool:
	return minutes >= night_length


func is_waiting_battle() -> bool:
	return not _battle.is_empty()


func site_open(site_id: String) -> bool:
	var s: Dictionary = map.site(site_id)
	return not s.is_empty() and hidden_open(site_id)  # C-112: 열리는 날 없음 (1일부터 모든 자리) · 숨은 자리는 찾아야


## 고리 1~4 (C-085, 성 = 0) · 가지 west / east / south / north
func site_ring(site_id: String) -> int:
	return int(map.site(site_id).get("ring", 0))


func site_branch(site_id: String) -> String:
	return String(map.site(site_id).get("branch", ""))


## 그 자리의 적 레벨 (C-085: 자리마다, 없으면 구역 값)
func site_level(site_id: String) -> int:
	var s: Dictionary = map.site(site_id)
	if s.has("enemy_level"):
		return int(s.enemy_level)
	return int(map.zone(String(s.get("zone", ""))).get("enemy_level", 1))


## 가 본 자리 (성 · 출전 위치는 늘)
func site_seen(site_id: String) -> bool:
	return site_id == _castle() or site_id == home_site or flags.has("seen:" + site_id)


## 지도에 보이나 (C-085 안개 · C-097): 열린 자리 중 가 본 자리 + 거기서 길로 2칸 (서 · 짙은 숲은 바로 옆 1칸, 박쥐 지름길은 빼고,
## 열린 자리만 지나감) + 피 냄새 · 정찰로 드러낸 자리.
## flags에 남으니 한 번 보인 자리는 1막 동안 계속 보임. 칙령 「그림자 군주」면 열린 자리가 다 보임
func site_visible(site_id: String) -> bool:
	if not site_open(site_id):
		return false
	if no_fog or site_seen(site_id) or flags.has("shown:" + site_id):
		return true
	var reach: int = sight_of(site_id)
	var frontier: Array[String] = [site_id]
	var found: Dictionary = {site_id: true}
	for i in reach:
		var next: Array[String] = []
		for cur in frontier:
			for other in _road_neighbors(cur):
				if found.has(other) or not site_open(other):
					continue
				if site_seen(other):
					return true
				found[other] = true
				next.append(other)
		frontier = next
	return false


## 그 자리가 가 본 자리에서 몇 칸 안이면 보이나 (C-097: 서 · 짙은 숲 1칸, 다른 방향 2칸)
func sight_of(site_id: String) -> int:
	return rules.west_sight_steps if site_branch(site_id) == "west" else rules.sight_steps


## 길로 이어진 이웃 자리 (박쥐 지름길 빼고, 막힌 길은 포함)
func _road_neighbors(at: String) -> Array[String]:
	if _neighbor_cache.is_empty():
		for road in map.roads:
			if bool(road.get("bat", false)):
				continue
			for pair: Array in [[String(road.a), String(road.b)], [String(road.b), String(road.a)]]:
				var near: Array = _neighbor_cache.get(pair[0], [])
				if not near.has(pair[1]):
					near.append(pair[1])
				_neighbor_cache[pair[0]] = near
	var list: Array[String] = []
	list.assign(_neighbor_cache.get(at, []))
	return list


## 길(박쥐 지름길 빼고)로 n칸 안의 자리 (가까운 순, 자기 자신 빼고)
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
	return map.sites.filter(func(s: Dictionary) -> bool: return site_visible(String(s.id))).size()


## 그 자리에서 돌아올 곳까지 (초소면 + 성으로 순간 이동)
func home_from(at: String) -> int:
	var walk: int = int(route(at, home_site, false).minutes)
	if walk < 0:
		return -1
	return walk + (rules.outpost_home_minutes if home_site != _castle() else 0)


## 해 뜨기 전 돌아올 수 있나 (C-053 범위 원): 지금 + 가는 시간 + 거기서 돌아오는 시간 ≤ 밤 길이
func reachable(to: String) -> bool:
	if to == home_site:
		return true
	var go: int = travel_minutes(to)
	var back: int = home_from(to)
	return go >= 0 and back >= 0 and minutes + go + back <= night_length


## 못 가는 이유 ("" = 감). C-085: 길로 이어진 옆 자리로 한 칸씩만
func move_block_reason(to: String) -> String:
	if not site_open(to):
		return "없는 자리"
	if not site_visible(to):
		return "안개 너머 — 가 본 자리 옆까지만 보임"
	if step_minutes(to) < 0 and two_step_mid(to) != "":  # 마차 두 칸 (C-112 ③)
		var back: int = home_from(to)
		return "" if back >= 0 and minutes + two_step_minutes(to) + back <= night_length else "🌅 오늘 밤엔 너무 멀다"
	if step_minutes(to) < 0:
		var roads: Array[Dictionary] = _roads_between(site, to)
		if roads.is_empty():
			return "한 칸씩 — 길로 이어진 옆 자리만"
		if roads.all(func(road: Dictionary) -> bool: return bool(road.get("bat", false))):
			return "박쥐 변신으로만 가는 지름길"
		if roads.any(func(road: Dictionary) -> bool: return String(road.get("block", "")) == "volk"):
			return "바위로 막힌 길 (볼크가 있어야)"
		return "길이 막혀 있다"
	if not reachable(to):
		return "🌅 오늘 밤엔 너무 멀다"
	return ""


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
		if road_open(road, bat_next) and (first < 0 or int(road.minutes) < first):
			first = int(road.minutes)
	for road in _roads_between(mid, to):
		if road_open(road, bat_next) and (second < 0 or int(road.minutes) < second):
			second = int(road.minutes)
	return _scaled(first + second, bat_next) if first >= 0 and second >= 0 else -1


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


## 지금 자리에서 길 하나로 바로 가는 시간 (다음 이동이 박쥐면 박쥐로 · 시간 절반). 이웃이 아니거나 막혔으면 -1
func step_minutes(to: String, bat: bool = bat_next) -> int:
	var best: int = -1
	for road in _roads_between(site, to):
		if road_open(road, bat) and (best < 0 or int(road.minutes) < best):
			best = int(road.minutes)
	if best < 0:
		return -1
	return _scaled(best, bat)


func _scaled(total: int, bat: bool) -> int:
	if move_mult != 1.0:
		total = maxi(ceili(total * move_mult), 1)
	if bat:
		total = ceili(total / 2.0)
	return total


## 파티에 그 능력이 있나: 그 유닛 또는 그 직업의 사냥꾼
func in_party(unit_id: String) -> bool:
	return party_ids.any(func(id: String) -> bool: return id == unit_id or Units.template_of(id) == unit_id)  # 사냥꾼은 직업 틀로 (전사 = 볼크의 능력, C-099)


## 이 길로 갈 수 있나: 양 끝이 열려 있고, 박쥐 지름길은 박쥐로만, 바위로 막힌 길은 볼크가 있어야
func road_open(road: Dictionary, bat: bool) -> bool:
	if bool(road.get("bat", false)) and not bat:
		return false
	if String(road.get("block", "")) == "volk" and not in_party(VOLK):
		return false
	return site_open(road.a) and site_open(road.b)


## 가장 빠른 길 {minutes, path: [자리…]} (다익스트라). 못 가면 minutes = -1. 박쥐면 지름길도 쓰고 시간 절반
func route(from: String, to: String, bat: bool = false) -> Dictionary:
	var best: Dictionary = {from: 0}
	var came: Dictionary = {}
	var open: Array[String] = [from]
	var done: Dictionary = {}
	var links: Dictionary = {}  # 자리 → [[이웃, 분]] (길마다 road_open을 한 번만 — 모든 자리가 열려 매 프레임 범위 계산이 무거움, C-112)
	for road in map.roads:
		if road_open(road, bat):
			for pair: Array in [[String(road.a), String(road.b)], [String(road.b), String(road.a)]]:
				if not links.has(pair[0]):
					links[pair[0]] = []
				(links[pair[0]] as Array).append([pair[1], int(road.minutes)])
	while not open.is_empty():
		var cur: String = open[0]
		for s in open:
			if int(best[s]) < int(best[cur]):
				cur = s
		open.erase(cur)
		if done.has(cur):
			continue
		done[cur] = true
		if cur == to:
			break
		for link: Array in links.get(cur, []):
			var next: String = link[0]
			var cost: int = int(best[cur]) + int(link[1])
			if not best.has(next) or cost < int(best[next]):
				best[next] = cost
				came[next] = cur
				open.append(next)
	if not best.has(to):
		return {"minutes": -1, "path": []}
	var path: Array[String] = [to]
	while path[0] != from:
		path.push_front(came[path[0]])
	return {"minutes": _scaled(int(best[to]), bat), "path": path}


## 지금 자리에서 그 자리까지 이동 시간: 이웃이면 길 하나, 아니면 가장 빠른 길 (범위 원 · 살펴보기용). 못 가면 -1
func travel_minutes(to: String) -> int:
	var step: int = step_minutes(to)
	return step if step >= 0 else int(route(site, to, bat_next).minutes)


func can_move(to: String) -> bool:
	return not returned and not is_waiting_battle() and to != site and move_block_reason(to) == ""


## 지금 자리의 길 이웃 중 지금 갈 수 있는 곳 (화면: 밝게)
func movable_neighbors() -> Array[String]:
	var list: Array[String] = []
	for road in map.roads:
		var other: String = road.b if road.a == site else (road.a if road.b == site else "")
		if other != "" and not list.has(other) and can_move(other):
			list.append(other)
	return list


## 돌아갈 곳까지 가장 빠른 시간 (field-play.md 3장 「성까지 n시간」, 초소 출전이면 초소 + 순간 이동)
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


func is_battle_pin(pin: Dictionary) -> bool:
	return BATTLE_KINDS.has(String(pin.get("kind", "")))


## 남은 전투의 적 무리 (지금 차례)
func pin_enemies(pin: Dictionary) -> Array[String]:
	var list: Array[String] = []
	var battles: Array = pin.get("battles", [])
	var index: int = int(pin.get("index", 0))
	if index < battles.size():
		for enemy_id in String(battles[index]).split("|", false):
			list.append(enemy_id)
	return list


## 위험도 해골 0~3 (C-051 10장): 적 전투력 ÷ 파티 전투력. 0.3↓ 0 (아주 쉬움) · 0.6↓ 1 · 1.0↓ 2 · 그 위 3, 보스는 늘 3.
## 숫자는 화면에 안 보임. 해골 0도 늘 전투 화면 (C-085)
func danger(pin: Dictionary) -> int:
	if not is_battle_pin(pin):
		return 0
	if pin.kind == "boss":
		return 3
	var ratio: float = power_ratio(pin)
	var skulls: int = 3
	for i in rules.danger_ratios.size():
		if ratio <= rules.danger_ratios[i] + 0.0001:
			skulls = i
			break
	if in_party(LU) and pin.kind in ["beast", "wolfpack"] and skulls > 1:  # 루 늑대 길: 늑대 위험 −1 (C-053)
		skulls -= 1
	return skulls


## 이 핀의 지금 차례 무리 전투력 ÷ 파티 전투력
func power_ratio(pin: Dictionary) -> float:
	var battle_rules: BattleRules = load("res://data/battle/rules.tres")
	var enemy: float = 0.0
	for id in pin_enemies(pin):
		var data: UnitData = load("res://data/enemies/%s.tres" % id)
		if data != null:
			enemy += BattleLogic.unit_power(data, true, battle_rules, int(pin.get("level", 1)))
	return enemy / maxf(_party_power(), 1.0)


func _party_power() -> float:
	if party_power > 0.0:
		return party_power
	var total: float = 0.0
	for id in party_ids:
		var data: UnitData = Units.of(id)
		if data != null:
			total += BattleLogic.unit_power(data.at_level(roundi(party_level)), false, BattleRules.new())
	return total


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
				total += BattleLogic.stage_blood(load(path), stage, battle_rules)
	return total


## 핀 툴팁 줄들: 종류 · 위험도 · 보상 · 이동 시간 · (리라) 적 구성
func pin_tooltip(site_id: String) -> String:
	var pin: Dictionary = pin_at(site_id)
	var s: Dictionary = map.site(site_id)
	var lines: PackedStringArray = [String(s.get("name", site_id))]
	if not pin.is_empty():
		lines.append(String(pin.get("title", KIND_NAMES.get(pin.kind, pin.kind))) + ("  " + "☠".repeat(danger(pin)) if is_battle_pin(pin) and danger(pin) > 0 else ""))
		if is_battle_pin(pin):
			lines.append("도착하면 바로 전투" + (" (아주 약한 무리)" if danger(pin) == 0 else ""))
		lines.append("보상: " + _reward_hint(pin))
		if bool(pin.get("scented", false)) and pin_blood(pin) > 0:
			lines.append("피 냄새: 피 약 %d" % pin_blood(pin))
		if rage_of(pin) > 0:  # 드워프 핀 (C-053 ⑥): 분노 미리 알림
			lines.append("드워프의 분노 %d → %d (60을 넘으면 장악한 초소에 보복)" % [dwarf_rage + rage_gain, dwarf_rage + rage_gain + rage_of(pin)])
		if rage_of(pin) > 0 or String(pin.kind) == "dwarf_quest":  # 드워프 호감 (C-099)
			lines.append("드워프 호감 %d%s" % [favor_now(), "" if String(pin.kind) in ["scout", "dwarf_quest"] else " → %d (약탈)" % clampi(favor_now() + rules.favor_loot, 0, 100)])
		if is_battle_pin(pin) and in_party(LIRA):
			lines.append("적 (리라의 멀리 보기): " + _group_text(pin_enemies(pin)) + (" 외 %d번 더" % (pin.battles.size() - int(pin.index) - 1) if pin.battles.size() - int(pin.index) > 1 else ""))
	elif String(s.get("role", "")) == "outpost":
		lines.append("장악한 초소 — 해 질 녘에 출전 위치로 고를 수 있음" if outpost_taken(site_id) else "초소")
	elif String(s.get("role", "")) == "castle":
		lines.append("성 — 지나갈 수 있음 · [귀환]을 누르면 밤이 끝남")
	if site_id != site:
		var m: int = travel_minutes(site_id)
		lines.append("이동 %s%s" % [duration_text(m) if m >= 0 else "길 없음", " (박쥐)" if bat_next and m >= 0 else ""])
		var why: String = move_block_reason(site_id)
		if why != "":
			lines.append(why)
	if site_ring(site_id) > 0:
		lines.append("%s · %d고리" % [NightMapData.BRANCHES.get(site_branch(site_id), ""), site_ring(site_id)])
	var note: String = site_rule_note(site_id)
	if note != "":
		lines.append(note)
	return "\n".join(lines)


## 그 자리의 방향 규칙 한 줄 (C-097, 살펴보기): 큰길 · 지하 층 · 드워프 칸 · 갱도
func site_rule_note(site_id: String) -> String:
	var s: Dictionary = map.site(site_id)
	if bool(s.get("road", false)):
		return "큰길 — 싸우면 내일 의심 +%d · 금화 ×%s" % [rules.road_suspicion, str(rules.road_gold_mult)]
	if s.has("depth"):
		return "지하 %d층 — 피 ×%s (한 층씩만 오르내림)" % [int(s.depth), str(snappedf(pow(rules.depth_blood_mult, int(s.depth) - 1), 0.01))]
	if bool(s.get("dwarf", false)):
		return "드워프 칸 — 싸우면 경보 +1 (지금 %d/%d)" % [alarm, rules.alarm_max]
	if bool(s.get("ore", false)):
		return "갱도 — 경보 없음 · 철광석 채집 ×%d" % rules.ore_gather_mult
	if site_branch(site_id) == "west":
		return "짙은 숲 — 바로 옆 칸까지만 보임"
	return ""


static func duration_text(m: int) -> String:
	if m < 60:
		return "%d분" % m
	return "%d시간%s" % [m / 60, " %d분" % (m % 60) if m % 60 != 0 else ""]


# ── 핀 놓기 (field-play.md 4장 · 9장) ─────────────────────

## 밤 시작에 한 번. 튜토리얼 밤(지도 데이터에 그 날이 있으면)은 고정, 아니면 무작위
func place_pins(events: Array[NightEventData] = []) -> void:
	pins.clear()
	if events.is_empty():
		events = load_events()
	var tut: int = tutorial_step if tutorial_step > 0 else day
	if map.tutorial.has(tut):
		for entry: Dictionary in map.tutorial[tut]:
			var pin: Dictionary = _make_pin(String(entry.kind), String(entry.site), events)
			if entry.has("battles"):
				pin.battles = (entry.battles as Array).duplicate()
				pin.level = int(entry.get("level", pin.level))
			if entry.has("enemy_first"):
				pin.enemy_first = (entry.enemy_first as Array).duplicate()
			if entry.has("lessons"):  # 튜토리얼 전투 번호 1~6 (C-051 9장)
				pin.lessons = (entry.lessons as Array).duplicate()
			if entry.has("title"):  # 이름 붙은 무리 (C-098 늑대 우두머리)
				pin.title = String(entry.title)
			if entry.has("trinket"):  # 이기면 이 장신구 (C-098)
				pin.trinket = String(entry.trinket)
			if entry.has("event"):
				pin.event = String(entry.event)
			pins[entry.site] = pin
		_fill_open_sites(events)  # C-110: 고정 핀 그대로 + 나머지 열린 칸 채움
		return
	var boss_entry: Dictionary = boss_override if not boss_override.is_empty() else (map.bosses[0] if not map.bosses.is_empty() else {})
	if boss_night and not boss_entry.is_empty() and site_open(String(boss_entry.site)):
		var boss: Dictionary = boss_entry
		var pin: Dictionary = _make_pin("boss", boss.site, events)
		pin.battles = [String(boss.group)]
		pin.level = int(boss.get("level", pin.level))
		pins[boss.site] = pin
	_church_watch()
	if siege_site != "" and site_open(siege_site):  # 보복: 포위된 초소 (C-053 ⑥)
		pins[siege_site] = _make_pin("siege", siege_site, events)
	_place_specials(events)
	_place_frontier(events)
	_place_wolfpack(events)
	_place_rescues(events)
	# 드워프 의뢰 핀은 마을 장로 회관에서 받을 때만 (C-112 ⑤)
	if cart:  # 검은 마차는 성 칸에 (C-099)
		pins[_castle()] = _make_pin("black_cart", _castle(), events)
	for hid: String in HIDDEN:  # 찾은 숨은 자리 (C-112 ⑦)
		_place_hidden_pin(hid)
	_fill_open_sites(events)


## 핀 종류 → 비율 묶음 (C-110): 전투 · 글 이벤트 · 채집 · 보물. 그 밖 (샘 · 행상 · 정찰 …) = 특별
const FILL_KINDS: Dictionary = {"battle": ["beast", "bandit", "ruin", "church", "patrol"], "event": ["event", "traveler"], "gather": ["gather"], "treasure": ["treasure"]}


func _pin_category(kind: String) -> String:
	if BATTLE_KINDS.has(kind):
		return "battle"
	if kind in ["event", "traveler", "lost", "grave", "trap"]:
		return "event"
	if kind == "gather" or kind == "treasure":
		return kind
	return "special"


## 이 밤의 비율 (C-110): 보통 · 보름 (전투 −10%p) · 그믐 (보물 · 채집 +15%p). 감독 리라: 전투 + hunter_battle_bonus
func fill_ratio() -> Dictionary:
	var text: String = rules.pin_ratio
	if boss_night or moon == "full":
		text = rules.pin_ratio_full_moon
	elif moon == "new":
		text = rules.pin_ratio_new_moon
	var ratio: Dictionary = {}
	for entry in text.split("|", false):
		ratio[entry.get_slice(":", 0)] = float(entry.get_slice(":", 1))
	if extra_battle_pins > 0:  # 리라가 사냥막 감독 (C-052): 전투 비율 ↑ (C-110)
		ratio["battle"] = float(ratio.get("battle", 0.0)) + rules.hunter_battle_bonus * extra_battle_pins
	return ratio


## 열린 칸 전부에 핀 (C-110): 비율로 묶음을 고르고 (자리가 받는 종류만, 자주 나오는 종류 가중치), 같은 묶음이 길로 pin_run_max칸 넘게 이어지지 않게.
## 글 이벤트는 한 밤에 한 번씩이라 다 쓰면 그 자리 다른 종류로. 나그네는 글 이벤트 몫 안에서 (traveler_from_day부터 밤에 traveler_chance로 1명)
func _fill_open_sites(events: Array[NightEventData]) -> void:
	var ratio: Dictionary = fill_ratio()
	var open: Array[String] = []
	for s in map.sites:
		var sid: String = String(s.id)
		if not pins.has(sid) and String(s.get("role", "")) == "" and site_open(sid):
			open.append(sid)
	_shuffle(open)
	# 고를 묶음이 적은 칸부터 (그 칸은 어쩔 수 없으니 먼저 놓고, 고를 게 많은 칸이 줄을 피해 감)
	var choice_count: Dictionary = {}
	for at in open:
		var n: int = 0
		for cat: String in FILL_KINDS:
			if (FILL_KINDS[cat] as Array).any(func(k: String) -> bool: return map.pin_kinds(at).has(k)):
				n += 1
		choice_count[at] = n
	var order: Array[String] = []
	for n in range(0, FILL_KINDS.size() + 1):
		for at in open:
			if int(choice_count[at]) == n:
				order.append(at)
	open = order
	var traveler_done: bool = _count_kind("traveler") > 0
	for at in open:
		var kinds: PackedStringArray = map.pin_kinds(at)
		var options: Array[String] = []
		var weights: Array[float] = []
		for cat: String in FILL_KINDS:
			var allowed: Array[String] = []
			for kind: String in FILL_KINDS[cat]:
				if kinds.has(kind):
					allowed.append(kind)
			if allowed.is_empty() or float(ratio.get(cat, 0.0)) <= 0.0:
				continue
			if cat == "event" and not (allowed.has("event") and _pick_event(events) != "") and not (allowed.has("traveler") and _traveler_ok(traveler_done)):
				continue  # 글 이벤트를 다 썼고 나그네도 안 됨 → 다른 종류로
			options.append(cat)
			weights.append(float(ratio[cat]) * (rules.favored_weight if not kinds.is_empty() and (FILL_KINDS[cat] as Array).has(kinds[0]) else 1))
		if options.is_empty():
			continue
		var ok: Array[int] = []
		for i in options.size():
			if _run_length(at, options[i]) <= rules.pin_run_max:
				ok.append(i)
		if ok.is_empty():  # 어느 묶음을 놓아도 이어지면 그냥 고름
			for i in options.size():
				ok.append(i)
		var total: float = 0.0
		for i in ok:
			total += weights[i]
		var roll: float = rng.randf() * total
		var cat: String = options[ok[-1]]
		for i in ok:
			roll -= weights[i]
			if roll <= 0.0:
				cat = options[i]
				break
		var kind: String = _fill_kind(cat, kinds, traveler_done)
		if kind == "traveler":
			traveler_done = true
		pins[at] = _make_pin(kind, at, events)
		if kind == "event" and String(pins[at].event) == "":
			pins.erase(at)


## 묶음 안에서 종류 하나 (자주 나오는 종류 가중치). 나그네는 밤에 한 명까지
func _fill_kind(cat: String, kinds: PackedStringArray, traveler_done: bool) -> String:
	if cat == "event":
		if kinds.has("traveler") and _traveler_ok(traveler_done) and (not kinds.has("event") or rng.randf() < rules.traveler_chance):
			return "traveler"
		return "event"
	var allowed: Array[String] = []
	var weights: Array[int] = []
	for kind: String in FILL_KINDS[cat]:
		if kinds.has(kind):
			allowed.append(kind)
			weights.append(rules.favored_weight if kinds[0] == kind else 1)
	var total: int = 0
	for w in weights:
		total += w
	var roll: int = rng.randi_range(1, total)
	for i in allowed.size():
		roll -= weights[i]
		if roll <= 0:
			return allowed[i]
	return allowed[-1]


## 나그네를 놓을 수 있나: 밤에 한 명까지, traveler_from_day부터
func _traveler_ok(traveler_done: bool) -> bool:
	return not traveler_done and day >= rules.traveler_from_day


## at에 묶음 cat을 놓으면 길로 이어진 같은 묶음 칸이 몇 칸이 되나 (at 포함, 박쥐 지름길 빼고)
func _run_length(at: String, cat: String) -> int:
	var seen: Dictionary = {at: true}
	var frontier: Array[String] = [at]
	while not frontier.is_empty():
		var cur: String = frontier.pop_back()
		for other in _road_neighbors(cur):
			if seen.has(other) or not pins.has(other) or _pin_category(String(pins[other].kind)) != cat:
				continue
			seen[other] = true
			frontier.append(other)
	return seen.size()


## ★4 기한 구출 (C-099 4 · 5장): 열린 자리에 ☠ 구출 핀 (지키는 적, 자리 레벨 +1), 조건이 모자라면 「?」 핀 (모자란 것만 보임)
func _place_rescues(events: Array[NightEventData]) -> void:
	for at: String in rescue_pins:
		if not site_open(at):
			continue
		var info: Dictionary = rescue_pins[at]
		if String(info.need) != "" and pins.has(at):  # 「?」는 빈 자리에만 (현상수배 · 보스처럼 먼저 이겨야 하는 핀을 덮지 않음)
			continue
		var pin: Dictionary
		if String(info.need) == "":
			pin = _make_pin("rescue", at, events)
			pin.battles = [String(info.guard)]
			pin.level = int(pin.level) + 1
			pin.rescue_name = String(info.name)
			recruit_points[at] = String(info.id)
		else:
			pin = _make_pin("rescue_wait", at, events)
			pin.need = String(info.need)
		pin.title = "%s · D-%d" % [String(info.name) if String(info.need) == "" else "붙잡힌 사람", int(info.left)]
		pins[at] = pin


## 서 · 늑대 무리 (C-097 짙은 숲, wolfpack_from_day부터): 서쪽 열린 빈 자리 하나 (2고리부터, 없으면 1고리)에 움직이는 핀
func _place_wolfpack(events: Array[NightEventData]) -> void:
	if day < rules.wolfpack_from_day or int(flags.get("wolf_peace_until", -1)) >= day:
		return
	var far: Array[String] = []
	var near: Array[String] = []
	for s in map.sites:
		var sid: String = String(s.id)
		if String(s.get("branch", "")) != "west" or String(s.get("role", "")) != "" or pins.has(sid) or not site_open(sid):
			continue
		if int(s.get("ring", 0)) >= 2:
			far.append(sid)
		else:
			near.append(sid)
	var options: Array[String] = far if not far.is_empty() else near
	if options.is_empty():
		return
	var at: String = options[rng.randi_range(0, options.size() - 1)]
	var pin: Dictionary = _make_pin("wolfpack", at, events)
	pin.moving = true
	pins[at] = pin


## 늑대 무리가 영주 쪽으로 한 칸 (C-097): 영주가 서쪽 칸에 도착할 때마다, 서쪽 길로만.
## 영주 자리로 들어오면 (그 자리에 다른 일이 없을 때) 덮침 = 적 선제 전투. 다른 일이 있으면 옆에서 기다림
func _move_wolfpack() -> void:
	if site_branch(site) != "west":
		return
	for at: String in pins.keys():
		var pin: Dictionary = pins[at]
		if pin.kind != "wolfpack" or not bool(pin.get("moving", false)) or pin.done or int(pin.index) > 0 or at == site:
			continue
		var path: Array[String] = _west_path(at, site)
		if path.size() < 2:
			continue
		var to: String = path[1]
		if to == site and not pin_at(site).is_empty():
			continue
		if to != site and not pin_at(to).is_empty():
			continue
		pins.erase(at)
		pin.site = to
		pins[to] = pin
		if to == site:
			pin.enemy_first = [true]
			message.emit("늑대 무리가 덮쳐 왔다!")
		elif site_visible(to):
			message.emit("숲 속에서 늑대 울음이 가까워진다… (%s)" % String(map.site(to).name))


## 서쪽 자리끼리만 지나는 가장 짧은 길 (칸 수, 박쥐 지름길 · 막힌 길 빼고). 못 가면 []
func _west_path(from: String, to: String) -> Array[String]:
	var came: Dictionary = {from: ""}
	var queue: Array[String] = [from]
	while not queue.is_empty():
		var cur: String = queue.pop_front()
		if cur == to:
			break
		for road in map.roads:
			if not road_open(road, false):
				continue
			var other: String = road.b if road.a == cur else (road.a if road.b == cur else "")
			if other == "" or came.has(other) or site_branch(other) != "west":
				continue
			came[other] = cur
			queue.append(other)
	var path: Array[String] = []
	if not came.has(to):
		return path
	var at: String = to
	while at != "":
		path.push_front(at)
		at = String(came[at])
	return path


func load_events() -> Array[NightEventData]:
	var list: Array[NightEventData] = []
	for file_name in DirAccess.get_files_at(EVENT_DIR):
		var path: String = EVENT_DIR + file_name.trim_suffix(".remap")
		if path.ends_with(".tres"):
			list.append(load(path))
	return list


func _make_pin(kind: String, at: String, events: Array[NightEventData]) -> Dictionary:
	var pin: Dictionary = {"kind": kind, "site": at, "battles": [], "level": 1, "enemy_first": [], "index": 0, "event": "", "done": false}
	var z: Dictionary = map.zone(String(map.site(at).get("zone", "")))
	pin.level = site_level(at)
	var table: PackedStringArray = String(z.get("encounters", "")).split(";", false)
	match kind:
		"beast", "church", "patrol":  # 순찰대 (C-097): 동 큰길 · 검문소 구역 무리 1번
			if not table.is_empty():
				pin.battles = [table[rng.randi_range(0, table.size() - 1)]]
		"bandit", "ruin":  # 도적: 1번 + 「더 털기」 1번 · 유적: 연속 2번 + 보물상자
			if not table.is_empty():
				pin.battles = [table[rng.randi_range(0, table.size() - 1)], table[rng.randi_range(0, table.size() - 1)]]
		"traveler":
			pin.event = "traveler"
		"event":
			pin.event = _pick_event(events)
		"lost":
			pin.event = "lost_person"
		"grave":
			pin.event = "grave_robber"
		"trap":
			pin.event = "hunter_trap"
		"wolfpack":  # 늑대 무리 이동: 늑대 넷 (자리 레벨 +1)
			pin.battles = ["wolf|wolf|wolf|wolf"]
			pin.level = int(pin.level) + 1
		"caravan":  # 상단 행렬: 호위 1번 → 짐 (금화 · 재료 많이)
			pin.battles = ["dwarf_shield|dwarf_gunner" if site_branch(at) == "north" else "bandit|bandit_archer|bandit"]
		"convoy":  # 포로 호송대: 경비 1번 → 구하면 영지민 / 마시면 피
			pin.battles = ["silver_monk|priest|vigilante"]
		"wanted":
			var w: Dictionary = _next_wanted()
			pin.battles = [String(w.get("group", "wolf|sigil_wolf"))]
			pin.level = int(w.get("level", pin.level))
			pin.wanted = String(w.get("id", ""))
			pin.wanted_name = String(w.get("name", ""))
			pin.gold = int(w.get("gold", 50))
		"outpost":
			var o: Dictionary = map.site(at).get("outpost", {})
			pin.battles = [String(o.get("guard", "wolf|wolf"))]
			pin.level = int(o.get("level", pin.level))
			pin.outpost = String(o.get("kind", ""))
		"depot":  # 보급 창고: 전투 1 → 더 털기 1
			pin.battles = [table[0] if not table.is_empty() else "dwarf_shield|dwarf_gunner", table[-1] if not table.is_empty() else "dwarf_shield|dwarf_shield"]
		"workshop":  # 공방 습격: 연속 전투 2 (정예)
			pin.battles = ["dwarf_shield|dwarf_shield|dwarf_gunner", "dwarf_shield|turret|dwarf_gunner"]
			pin.level = int(pin.level) + 1
		"siege":  # 포위된 초소 (보복): 2웨이브
			pin.battles = ["dwarf_shield|dwarf_gunner|dwarf_shield", "dwarf_shield|dwarf_shield|turret"]
			pin.level = int(pin.level) + 1
	return pin


## 특별 핀 1~2개 (C-053 ④): 피의 샘 · 떠돌이 행상 · 길 잃은 사람 · 도굴꾼 · 함정 숲길 · 상단 행렬 · 포로 호송대 · 늑대 무리 · 현상수배 · 달빛 제단 (보름)
func _place_specials(events: Array[NightEventData]) -> void:
	var options: Array[String] = []
	for kind in SPECIAL_KINDS:
		if kind == "altar" and moon != "full":
			continue
		if kind == "wolfpack":  # 늑대 무리는 서쪽 규칙이 따로 놓음 (C-097 _place_wolfpack)
			continue
		if kind == "wanted" and _next_wanted().is_empty():
			continue
		if _pick_site(kind, true) != "":
			options.append(kind)
	_shuffle(options)
	for kind in options.slice(0, rng.randi_range(rules.special_min, rules.special_max)):
		var at: String = _pick_site(kind)
		if at != "":
			pins[at] = _make_pin(kind, at, events)


## 초소 · 드워프 핀 (C-053 ⑤): 장악 안 한 열린 초소엔 늘 지키는 무리, 드워프 장소는 다시 열리는 날이면
func _place_frontier(events: Array[NightEventData]) -> void:
	for s in map.sites:
		var at: String = String(s.id)
		if pins.has(at) or not site_open(at):
			continue
		if String(s.get("role", "")) == "outpost" and not outpost_taken(at):
			pins[at] = _make_pin("outpost", at, events)
			continue
		for kind in DWARF_KINDS:
			if map.pin_kinds(at).has(kind) and dwarf_site_ready(at, kind):
				pins[at] = _make_pin(kind, at, events)
				break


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


## 종족 마을 (C-112 ⑤): 적대 = 습격했고 아직 점령 안 함
func village_hostile(at: String) -> bool:
	return flags.has("hostile:" + at) and not flags.has("occupied:" + at)


func village_data(at: String) -> VillageData:
	return load(VILLAGES[at]) if VILLAGES.has(at) else null


## 적대 마을을 다시 털 수 있나 (n일마다)
func village_raid_ready(at: String) -> bool:
	return day - int(flags.get("looted:" + at, -100)) >= rules.village_raid_every


## 장로 회관에서 드워프 의뢰를 받음 → 깊은 갱도에 의뢰 핀
func take_dwarf_quest() -> void:
	_place_dwarf_quest([])
	changed.emit()


func _village_options(pin: Dictionary, options: Array[Dictionary]) -> void:
	var data: VillageData = village_data(site)
	var dwarf: bool = _village_dwarf(site)
	if bool(pin.get("occupy", false)) and int(pin.get("index", 0)) > 0 and int(pin.index) < pin.battles.size():  # 점령 전투 이어서
		options.append(_option("fight", "점령: 다음 전투 (%d/%d)" % [int(pin.index) + 1, pin.battles.size()]))
		options.append(_option("leave", "물러난다 (점령 실패 · 적대 그대로)"))
		return
	var raid_gain: String = "드워프 %d명 · 분노 +%d" % [rules.abduct_force, rules.rage_abduct] if dwarf else _loot_text(data.raid_loot if data != null else {})
	if village_hostile(site):
		var raid: Dictionary = _option("raid", "습격한다 (전투 · %s)" % raid_gain)
		if not village_raid_ready(site):
			raid.enabled = false
			raid.reason = "%d일마다" % rules.village_raid_every
		options.append(raid)
		if data != null:
			options.append(_option("occupy", "점령한다 (전투 %d번 · 이기면 내 마을%s)" % [data.occupy_battles.size(), " · 분노 +%d" % rules.rage_occupy if dwarf else ""]))
		options.append(_option("pass", "지나간다"))
		return
	options.append(_option("enter_village", "마을로 들어간다" + (" (내 마을)" if flags.has("occupied:" + site) else "")))
	if not flags.has("occupied:" + site):
		if dwarf:
			options.append(_option("charm", "매혹해 데려온다 (드워프 %d명 · 영주 HP %d%% · 분노 +%d · 적대가 됨)" % [rules.abduct_charm, rules.abduct_hp_pct, rules.rage_abduct]))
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


## 마을 호감 (C-112 ⑤ · ⑥): 드워프는 드워프 호감, 다른 마을은 flags favor:<자리> (20에서 시작)
func village_favor(at: String) -> int:
	if _village_dwarf(at):
		return favor_now()
	return clampi(int(flags.get("favor:" + at, 20)), 0, 100)


func village_favor_add(at: String, amount: int, why: String) -> void:
	if amount == 0 or not VILLAGES.has(at):
		return
	if _village_dwarf(at):
		_add_favor(amount, why)
		return
	var before: int = village_favor(at)
	flags["favor:" + at] = clampi(before + amount, 0, 100)
	message.emit("%s 호감 %d → %d — %s" % [String(map.site(at).name), before, village_favor(at), why])


## 마을 의뢰 (C-112 ⑥): 그 자리에 전투 핀 (자리 레벨 +1), 이기면 그 마을 호감 +rules.favor_quest
func place_village_quest(data: VillageData) -> void:
	var at: String = String(data.quest.site)
	var pin: Dictionary = _make_pin(String(data.quest.kind), at, [])
	pin.battles = [String(data.quest.group)]
	pin.level = int(pin.level) + 1
	pin.title = String(data.quest.get("title", "의뢰"))
	pin.village_quest = data.id
	pins[at] = pin
	flags["quest_day:" + data.id] = day
	changed.emit()


## 마을 의뢰를 마침: 호감 + · 망령 수도원은 숨은 자리 단서 (③ 성자의 묘 → ⑥ 옛 성터 차례로, C-112 ⑦)
func _village_quest_done(vid: String) -> void:
	village_favor_add(vid, rules.favor_quest, "의뢰")
	if vid != "wraith_abbey":
		return
	if not flags.has("heard:saint_tomb"):
		flags["heard:saint_tomb"] = true
		message.emit("망령이 속삭인다. 「묘소 셋째 층 밑… 등불을 든 자만이 성자의 잠을 볼 수 있소.」")
	elif not flags.has("heard:vampire_keep"):
		flags["heard:vampire_keep"] = true
		message.emit("망령이 속삭인다. 「남과 서 사이… 당신의 옛 집을 아는 자가 당신 곁에 있소.」")


## 싸움에 따라 마을 호감 (C-112 ⑥, 임시): 늑대인간 숲에서 싸우면 늑대인간 −5 · 교회 쪽과 싸우면 망령 +2 · 지하 묘소 망령을 잡으면 −2
func _village_fight_favor(pin: Dictionary) -> void:
	if pin.has("village_quest") or String(pin.get("kind", "")) == "abduct":
		return
	var s: Dictionary = map.site(site)
	if String(s.get("zone", "")) == "wild_edge":
		village_favor_add("wolf_village", rules.favor_were_fight, "늑대인간 숲에서 싸움")
	if String(pin.get("kind", "")) in ["church", "patrol"]:
		village_favor_add("wraith_abbey", rules.favor_church_fight, "교회와 싸움")
	if s.has("depth"):
		village_favor_add("wraith_abbey", rules.favor_crypt_fight, "지하 묘소의 망령")


## 아직 안 잡은 현상수배 정예 중 나오는 자리가 열린 첫 번째 (C-085: 자리마다)
func _next_wanted() -> Dictionary:
	for w: Dictionary in WANTED:
		var at: String = String(w.get("site", ""))
		if flags.has("wanted:" + String(w.id)) or at == "":
			continue
		if site_open(at) and map.pin_kinds(at).has("wanted"):
			return w
	return {}


## 이 핀을 건드리면 오를 드워프의 분노 (C-053 ⑥ 미리 알림)
func rage_of(pin: Dictionary) -> int:
	match String(pin.get("kind", "")):
		"scout":
			return rules.rage_scout
		"depot":
			return rules.rage_depot
		"abduct":
			return rules.rage_abduct if _village_dwarf(_pin_site(pin)) else 0  # 드워프 마을만 (C-112 ⑥)
		"workshop":
			return rules.rage_workshop
		"outpost":
			return int(map.site(_pin_site(pin)).get("outpost", {}).get("rage", 0))
	return 0


## 드워프 의뢰 핀 (호감 30↑, 3일마다, 런이 favor_quest_open으로 정함): 깊은 갱도에 정예 광물 짐승
func _place_dwarf_quest(events: Array[NightEventData]) -> void:
	var at: String = rules.favor_quest_site
	if not favor_quest_open or not site_open(at):
		return
	var pin: Dictionary = _make_pin("dwarf_quest", at, events)
	pin.battles = [rules.favor_quest_group]
	pin.level = int(pin.level) + 1
	pin.title = "드워프 의뢰 · 호감 +%d" % rules.favor_quest
	pins[at] = pin


## 지금 드워프 호감 (이 밤 바뀐 것까지)
func favor_now() -> int:
	return clampi(dwarf_favor + favor_gain, 0, 100)


## 드워프 호감 (C-099 8장): 분노 60↑인 동안은 오르지 않음
func _add_favor(amount: int, why: String) -> void:
	if amount == 0:
		return
	if amount > 0 and dwarf_rage + rage_gain >= rules.rage_retaliate:
		message.emit("드워프가 너무 화나 있어 호감이 오르지 않는다 (분노 %d)" % (dwarf_rage + rage_gain))
		return
	var before: int = favor_now()
	favor_gain += amount
	message.emit("드워프 호감 %d → %d — %s" % [before, favor_now(), why])


## 드워프 약탈이면 호감 −30 (보급 창고 · 마을 빼 오기 · 공방 · 드워프 초소)
func _loot_favor(pin: Dictionary) -> void:
	if String(pin.kind) == "abduct" and not _village_dwarf(_pin_site(pin)):
		return
	if String(pin.kind) in ["depot", "abduct", "workshop"] or (String(pin.kind) == "outpost" and rage_of(pin) > 0):
		_add_favor(rules.favor_loot, "약탈 (%s)" % KIND_NAMES.get(pin.kind, ""))


func _add_rage(amount: int, why: String) -> void:
	if amount <= 0:
		return
	rage_gain += amount
	var now: int = dwarf_rage + rage_gain
	message.emit("드워프의 분노 +%d (%d)%s — %s" % [amount, now, " · 60을 넘으면 장악한 초소에 보복" if now >= rules.rage_retaliate else "", why])


## 북 · 경보 (C-097): 드워프 칸 전투마다 +1. alarm_max가 되면 그 밤 남은 북쪽 핀 적 +alarm_level_up · 드워프 순찰대 핀 하나 (영주와 가장 가까운 빈 북쪽 자리)
func _sound_alarm() -> void:
	if alarm >= rules.alarm_max:
		return
	alarm += 1
	if alarm < rules.alarm_max:
		message.emit("🔔 드워프 종이 울린다 (경보 %d/%d)" % [alarm, rules.alarm_max])
		return
	for at: String in pins:
		var pin: Dictionary = pins[at]
		if site_branch(at) == "north" and not pin.done and is_battle_pin(pin):
			pin.level = int(pin.level) + rules.alarm_level_up
	var best: String = ""
	var best_m: int = -1
	for s in map.sites:
		var at: String = String(s.id)
		if site_branch(at) != "north" or String(s.get("role", "")) != "" or at == site or not site_open(at) or not pin_at(at).is_empty():
			continue
		var m: int = int(route(site, at, false).minutes)
		if m >= 0 and (best_m < 0 or m < best_m):
			best = at
			best_m = m
	if best != "":
		var no_events: Array[NightEventData] = []
		var patrol: Dictionary = _make_pin("patrol", best, no_events)
		patrol.battles = [rules.alarm_patrol]
		patrol.level = site_level(best) + rules.alarm_level_up
		patrol.title = "드워프 순찰대"
		pins[best] = patrol
	message.emit("🔔🔔🔔 경보! 드워프들이 깨어났다 — 남은 북쪽 적 +%d레벨%s" % [rules.alarm_level_up, " · 순찰대가 %s에" % String(map.site(best).name) if best != "" else ""])


## 장인 (C-054): 아직 없는 종류면 확률로 → 귀환하면 지하 감옥에 「?」 손님
func _maybe_artisan(kind: String, chance: float) -> void:
	if artisans_owned.has(kind) or specials.any(func(sp: Dictionary) -> bool: return String(sp.get("kind", "")) == kind):
		return
	if rng.randf() < chance:
		specials.append({"type": "artisan", "kind": kind})
		message.emit("솜씨 좋아 보이는 사람이 있다. 데려가자. (장인 「?」 — 귀환하면 지하 감옥)")


## 설계도 (C-054): 그 장소의 설계도 (이미 받은 건 RunState가 무작위로 바꿈)
func _blueprint(id: String) -> void:
	specials.append({"type": "blueprint", "id": id})
	message.emit("설계도를 찾았다!")


## 상단 행렬 (C-053 ④): 영주가 움직일 때마다 길 하나만큼 옮겨 감 (앞질러 가서 기다리면 기습)
func _move_caravans() -> void:
	for at: String in pins.keys():
		var pin: Dictionary = pins[at]
		if pin.kind != "caravan" or pin.done or int(pin.index) > 0 or at == site:
			continue
		var nexts: Array[String] = []
		for road in map.roads:
			if bool(road.get("bat", false)):
				continue
			var other: String = road.b if road.a == at else (road.a if road.b == at else "")
			if other != "" and other != site and not pins.has(other) and site_open(other) and String(map.site(other).get("role", "")) == "":
				nexts.append(other)
		if nexts.is_empty():
			continue
		var to: String = nexts[rng.randi_range(0, nexts.size() - 1)]
		pins.erase(at)
		pin.site = to
		pin.ahead = false
		pins[to] = pin
		if travel_minutes(to) >= 0 and site != to:
			for road in map.roads:  # 영주가 있는 자리 바로 옆으로 오면 「앞질렀다」 → 기다리면 기습
				if (road.a == site and road.b == to) or (road.b == site and road.a == to):
					pin.ahead = true


## 전투 핀 종류 하나: 그 종류를 놓을 빈 자리가 있고 같은 종류가 최대 수 미만인 것 중에서
## 의심 감시 · 수배 (C-057): 교회 핀이 없으면 하나 놓고, 수배면 순찰대로
func _church_watch() -> void:
	if suspicion_stage < 2:
		return
	if _count_kind("church") == 0:
		var at: String = _pick_site("church")
		if at == "":
			return
		var no_events: Array[NightEventData] = []
		pins[at] = _make_pin("church", at, no_events)
	if suspicion_stage >= 3:
		for pin: Dictionary in pins.values():
			if pin.kind == "church" and not pin.get("patrol", false):
				pin.patrol = true
				pin.level = int(pin.level) + 2
				if pin.battles.size() < 2:
					pin.battles.append(pin.battles[0] if not pin.battles.is_empty() else "priest|silver_monk")
				break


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



func _count_kind(kind: String) -> int:
	return pins.values().filter(func(p: Dictionary) -> bool: return p.kind == kind).size()


## 핀을 놓을 자리: 열린 빈 자리 중 그 종류를 받는 곳. 그 자리에 자주 나오는 종류(목록 첫 번째)면 가중치 ↑ (C-049 답)
func _pick_site(kind: String, dry_run: bool = false) -> String:
	if not dry_run and _count_kind(kind) >= rules.same_kind_max:
		return ""
	var candidates: Array[String] = []
	var weights: Array[int] = []
	for s in map.sites:
		if pins.has(s.id) or String(s.get("role", "")) != "" or not site_open(s.id):
			continue
		var kinds: PackedStringArray = map.pin_kinds(s.id)
		if not kinds.has(kind):
			continue
		if kind == "wanted" and String(_next_wanted().get("site", "")) != String(s.id):  # 현상수배는 그 정예의 자리에만
			continue
		candidates.append(s.id)
		weights.append(rules.favored_weight if kinds[0] == kind else 1)
	if candidates.is_empty():
		return ""
	if dry_run:
		return candidates[0]
	var total: int = 0
	for w in weights:
		total += w
	var roll: int = rng.randi_range(1, total)
	for i in candidates.size():
		roll -= weights[i]
		if roll <= 0:
			return candidates[i]
	return candidates[-1]


func _pick_event(events: Array[NightEventData]) -> String:
	var used: Array = pins.values().map(func(p: Dictionary) -> String: return p.event)
	var options: Array[NightEventData] = []
	var total: int = 0
	for ev in events:
		if ev.condition == "traveler" or ev.weight <= 0 or used.has(ev.id):
			continue
		if ev.condition == "full_moon" and moon != "full":
			continue
		options.append(ev)
		total += ev.weight
	if options.is_empty():
		return ""
	var roll: int = rng.randi_range(1, total)
	for ev in options:
		roll -= ev.weight
		if roll <= 0:
			return ev.id
	return options[-1].id


func _shuffle(list: Array) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Variant = list[i]
		list[i] = list[j]
		list[j] = tmp


# ── 이동 ──────────────────────────────────────────────

## 길로 이어진 옆 자리로 한 칸 (C-085). 시계가 이동 시간만큼 흐르고, 그 자리의 이웃이 드러남.
## 도착하면 그 자리 일이 바로: 전투 핀은 곧장 전투 (plan "bribe"면 핀치 뇌물로 통과) · 보물은 바로 받음. 한 일을 문장으로
func move_to(to: String, plan: String = "") -> String:
	if not can_move(to):
		return ""
	var bat: bool = bat_next
	var m: int = step_minutes(to)
	var mid: String = ""
	if m < 0:  # 마차 두 칸 (C-112 ③): 가운데 칸은 그냥 지나감 (가 본 자리로만 남음)
		mid = two_step_mid(to)
		m = two_step_minutes(to)
		flags["seen:" + mid] = true
		if not visited.has(mid):
			visited.append(mid)
	if bat:
		bat_next = false
		bat_left -= 1
	var how: String = "박쥐로 날아" if bat else ("마차로 %s 지나" % String(map.site(mid).name) if mid != "" else "이동")
	var text: String = _arrive(to, m, "%s → %s (%s)" % [how, String(map.site(to).name), duration_text(m)])
	if not returned:
		_arrive_pin(plan)
	return text


## 자리에 도착: 시계 · 안개 · 상단 행렬. 성(출전 위치)은 한 칸 이동으로는 그냥 지나가는 자리 (밤은 [귀환]으로만 끝남, C-085)
func _arrive(to: String, m: int, text: String, home: bool = false) -> String:
	var before: int = _visible_count()
	site = to
	if not visited.has(to):  # 가 본 자리 (C-099 루: 늑대 굴 그림자)
		visited.append(to)
	_spend(m)
	flags["seen:" + to] = true
	revealed += maxi(_visible_count() - before, 0)
	_move_caravans()
	if not home:
		_move_wolfpack()
		check_hidden()  # 숨은 자리 (C-112 ⑦)
	if home:
		_arrive_home()
		text = ("성으로 돌아왔다." if home_site == _castle() else "%s로 돌아와 성으로 순간 이동했다. (+%d분)" % ["초소" if String(map.site(home_site).get("role", "")) == "outpost" else "출전 위치", rules.outpost_home_minutes]) + (" (새벽 손실 %d%%)" % roundi(rules.dawn_loss_ratio * 100) if is_dawn() else "")
	message.emit(text)
	changed.emit()
	return text


## 도착하면 바로 (C-085 「한 칸 이동 · 도착」): 전투 핀 → 곧장 전투 · 보물 → 바로 받음. 글 이벤트 · 채집 · 샘 등은 pin_options()가 핀 창에
func _arrive_pin(plan: String = "") -> void:
	var pin: Dictionary = pin_here()
	if pin.is_empty():
		if String(map.site(site).get("role", "")) == "":  # 핀 없음 · 끝낸 핀 = 빈 칸 작은 일 (C-110)
			small_event()
		return
	if is_battle_pin(pin) and int(pin.index) == 0 and not bool(pin.get("freed", false)):
		act("bribe" if plan == "bribe" and can_bribe(pin) else "fight")
	elif pin.kind == "treasure":
		act("open")


## 핀치의 뇌물 (C-053): 호송대 · 상단 · 초소 · 보급 창고 경비 통과. 도착 전에 고름 (화면: 오른쪽 클릭 창)
func can_bribe(pin: Dictionary) -> bool:
	return in_party(FINCH) and String(pin.get("kind", "")) in ["convoy", "caravan", "outpost", "depot"] and int(pin.get("index", 0)) == 0 and int(loot.get("gold", 0)) >= rules.bribe_gold


## 돌아갈 곳에 도착: 초소면 성으로 순간 이동 (+30분), 밤 끝
func _arrive_home() -> void:
	if home_site != _castle():
		_spend(rules.outpost_home_minutes)
		site = _castle()
	returned = true


## [귀환]: 돌아갈 곳(성 · 출전한 초소)까지 가장 빠른 길로 한 번에 (지나는 자리의 핀은 그대로)
func go_home() -> String:
	if returned or is_waiting_battle():
		return ""
	if bat_next:  # 켜 둔 박쥐 변신은 취소 (피 돌려줌)
		bat_next = false
		blood_spent -= rules.bat_blood
	if site == home_site:  # 출전 위치에 서 있으면 바로
		_arrive_home()
		var text: String = "돌아왔다."
		message.emit(text)
		changed.emit()
		return text
	var m: int = int(route(site, home_site, false).minutes)
	if m < 0:
		return ""
	return _arrive(home_site, m, "", true)


func _castle() -> String:
	return map.site_by_role("castle").get("id", "castle")


## 이 초소를 장악했나 (C-053 ⑤, 1막 동안 남음)
func outpost_taken(site_id: String) -> bool:
	return flags.has("outpost:" + site_id)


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
	if pin.kind == "convoy" and bool(pin.get("freed", false)):  # 경비를 쓰러뜨린 호송대
		options.append(_option("free", "풀어 준다 (내일 영지민 +%d)" % rules.convoy_residents))
		options.append(_option("drink", "피를 마신다 (피 +%d · 내일 의심 +%d)" % [rules.convoy_blood, rules.convoy_suspicion]))
		return options
	if is_battle_pin(pin):
		var index: int = int(pin.index)
		var left: int = pin.battles.size() - index
		if index == 0:  # 도착하면 곧장 전투라 보통은 안 보임 (중단 저장에서 이어 왔을 때만)
			var rage: int = rage_of(pin)
			options.append(_option("fight", "전투" + (" (전투 %d번)" % pin.battles.size() if pin.battles.size() > 1 and pin.kind in ["ruin", "workshop", "siege"] else "") + (" · 드워프의 분노 %d → %d" % [dwarf_rage + rage_gain, dwarf_rage + rage_gain + rage] if rage > 0 else "")))
			return options
		elif left > 0:
			match String(pin.kind):
				"bandit", "depot":
					options.append(_option("fight", "더 털기 (전투 1번 더 + %s)" % ("금고" if pin.kind == "bandit" else "창고 안쪽")))
				"siege":
					options.append(_option("fight", "다음 웨이브를 막는다 (%d/%d)" % [index + 1, pin.battles.size()]))
				_:
					options.append(_option("fight", "더 들어간다 (전투 %d/%d)" % [index + 1, pin.battles.size()]))
		options.append(_option("leave", "떠나기"))
		return options
	match String(pin.kind):
		"black_cart":  # 어둠의 상인 (C-099)
			options.append(_option("cart", "마차에 들른다 (+%d분)" % rules.dark_visit_minutes if not cart_visited else "마차를 다시 본다"))
			options.append(_option("leave", "떠나기"))
		"rescue_wait":  # 구출 조건이 모자람 (C-099)
			options.append({"id": "wait", "label": "모자람: " + String(pin.get("need", "")), "enabled": false, "reason": String(pin.get("need", ""))})
			options.append(_option("leave", "떠나기"))
		"traveler", "event", "lost", "grave", "trap":
			var ev: NightEventData = _event(pin.event)
			if ev == null:
				options.append(_option("leave", "떠나기"))
				return options
			for i in ev.choices.size():
				var c: Dictionary = ev.choices[i]
				var label: String = String(c.text) + (" (+%d분)" % int(c.minutes) if int(c.minutes) > 0 else "")
				var reason: String = ""
				var blood_cost: int = -staged((c.effects as Dictionary).get("blood", 0))
				if blood_cost > 0 and int(loot.get("blood", 0)) < blood_cost:
					reason = "오늘 밤 모은 피가 %d 모자람" % (blood_cost - int(loot.get("blood", 0)))
				options.append({"id": "choice:%d" % i, "label": label, "enabled": reason == "", "reason": reason})
			if not ev.choices.any(func(ch: Dictionary) -> bool: return String(ch.text).contains("지나간다")):
				options.append(_option("pass", "지나간다"))  # 시간 안 듦 · 핀 끝 (C-110)
		"gather":
			for entry in gather_list():
				var item: String = entry.get_slice(":", 0)
				options.append(_option("gather:" + item, "%s × %d (+%d분)" % [_item_name(item), gather_amount(item, int(entry.get_slice(":", 1))), rules.gather_minutes]))
			options.append(_option("pass", "지나간다"))  # C-110
		"treasure":
			options.append(_option("open", "상자를 연다" + (" (마르타: 금고까지)" if in_party(MARTHA) else "")))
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
			options.append(plan)
			options.append(_option("leave", "떠나기"))
		"scout":
			options.append(_option("scout", "몰래 정찰한다 (+%d분, %d%% 들킴 · 분노 +%d)" % [rules.scout_minutes, roundi(rules.scout_caught * 100), rules.rage_scout]))
			options.append(_option("leave", "떠나기"))
		"abduct":  # 종족 마을 (C-112 ⑤): 들어가기 · 빼 오기 / 적대면 습격 · 점령. 선물 · 강철은 마을 안 건물로
			_village_options(pin, options)
	return options


## 채집 양: 갱도 칸 (ore, C-097)이면 철광석 × ore_gather_mult
func gather_amount(item: String, base: int) -> int:
	if item == "mana_ore" and site == "crystal_cave":  # 수정 동굴 ×3 (C-112)
		return base * rules.crystal_gather_mult
	if item in ["steel", "mana_ore"] and bool(map.site(site).get("ore", false)):
		return base * rules.ore_gather_mult
	if item == "moon_herb" and moon == "full":  # 보름 밤 ×2 (C-112)
		return base * 2
	return base


## 이 자리 채집 선택지 "자원:양": 기본 (나무 · 약초 · 강철) + 서쪽 = 월광초 · 갱도 = 마석 원석 (C-112)
func gather_list() -> PackedStringArray:
	var list: PackedStringArray = rules.gather_options.split("|", false)
	if site_branch(site) == "west":
		list.append("moon_herb:%d" % rules.gather_moon_herb)
	if bool(map.site(site).get("ore", false)):
		list.append("mana_ore:%d" % rules.gather_mana_ore)
	return list


## 자리 보너스 마법 재료 (C-112): 그 자리 핀을 이기거나 상자를 열면
func _magic_site_bonus(at: String) -> void:
	for entry in rules.magic_site_bonus.split("|", false):
		var parts: PackedStringArray = entry.split(":")
		if parts.size() == 3 and parts[0] == at:
			_add_loot(parts[1], int(parts[2]))
			message.emit("%s +%d" % [_item_name(parts[1]), int(parts[2])])


## 오스릭 야영 (C-053): 파티 HP 25%, +1시간, 밤에 한 번 (파티에 오스릭)
func can_camp() -> bool:
	return in_party(OSRIC) and not camp_used and not returned and not is_waiting_battle()


func camp() -> String:
	if not can_camp():
		return ""
	camp_used = true
	party_heal_pct += rules.camp_heal_pct
	_spend(rules.camp_minutes)
	return _say("오스릭이 불을 피웠다. 파티 HP +%d%% (+%d분)" % [rules.camp_heal_pct, rules.camp_minutes])


func _option(id: String, label: String) -> Dictionary:
	return {"id": id, "label": label, "enabled": true, "reason": ""}


## 핀 설명 (도착했을 때 창 제목)
func pin_title() -> String:
	var pin: Dictionary = pin_here()
	if pin.is_empty():
		return ""
	if pin.kind == "traveler" or pin.kind == "event":
		var ev: NightEventData = _event(pin.event)
		return "%s\n%s" % [ev.display_name, ev.text] if ev != null else "아무도 없다."
	if is_battle_pin(pin):
		var head: String = "%s  %s" % [String(pin.get("wanted_name", "")) if pin.kind == "wanted" else String(pin.get("title", KIND_NAMES[pin.kind])), "☠".repeat(danger(pin))]
		if rage_of(pin) > 0:
			head += "\n싸우면 드워프의 분노 %d → %d (60을 넘으면 장악한 초소에 보복)" % [dwarf_rage + rage_gain, dwarf_rage + rage_gain + rage_of(pin)]
		if in_party(LIRA):
			head += "\n적: " + _group_text(pin_enemies(pin))
		if int(pin.index) > 0 and pin.kind == "bandit":
			head += "\n야영지 안쪽에 금고가 보인다. 도적이 더 남아 있다."
		return head
	return KIND_NAMES.get(pin.kind, pin.kind)


## pin_options()의 id를 실행. 결과 문장
func act(option: String) -> String:
	var pin: Dictionary = pin_here()
	if pin.is_empty() or returned or is_waiting_battle():
		return ""
	var text: String = ""
	if option == "fight":
		if int(pin.index) == 0 and rage_of(pin) > 0 and not bool(pin.get("raged", false)):
			pin.raged = true
			_add_rage(rage_of(pin), KIND_NAMES.get(pin.kind, ""))
			_loot_favor(pin)
			if pin.kind in DWARF_KINDS:
				flags["looted:" + site] = day
		_request_pin_battle(pin)
		return "전투!"
	elif option == "bribe":
		if not can_bribe(pin):
			return ""
		_add_loot("gold", -rules.bribe_gold)
		pin.index = pin.battles.size()
		text = "핀치가 경비의 손에 금화를 쥐여 줬다. 아무도 아무것도 못 봤다."
		_pin_won(pin)
	elif option == "free":
		_add_loot("residents", rules.convoy_residents)
		_maybe_artisan("builder" if rng.randf() < 0.5 else "nun", rules.artisan_chance_high)
		if rng.randf() < rules.blueprint_chance:  # 호송대에 끌려가던 귀족 (C-054)
			_blueprint("lord_hall")
		text = "사슬을 끊어 줬다. 포로들이 영주님을 따라온다. (내일 영지민 +%d)" % rules.convoy_residents
		_finish_pin(pin)
	elif option == "drink":
		_add_loot("blood", rules.convoy_blood)
		suspicion += rules.convoy_suspicion
		text = "…호송대가 짊어지고 가던 짐이 가벼워졌다. (피 +%d · 내일 의심 +%d)" % [rules.convoy_blood, rules.convoy_suspicion]
		_finish_pin(pin)
	elif option == "spring":
		party_heal_pct += rules.spring_heal_pct
		_spend(rules.spring_minutes)
		text = "검붉은 샘물이 상처를 메운다. (파티 HP +%d%%)" % rules.spring_heal_pct
		_finish_pin(pin)
	elif option == "altar":
		blood_spent += rules.altar_blood
		party_heal_pct += 100
		text = "달빛이 피를 마셨다. 파티의 상처가 모두 아문다. (영지 피 −%d)" % rules.altar_blood
		_finish_pin(pin)
	elif option == "buy":
		_add_loot("gold", -rules.peddler_gold)
		_add_loot("potion_small", 1)
		text = "행상: 「밤길엔 이게 최고죠.」 하급 회복약 +1"
		_finish_pin(pin)
	elif option == "plan":
		_add_loot("gold", -rules.peddler_blueprint_gold)
		_blueprint("artisan_workshop")
		text = "행상: 「장인들이 탐내는 물건이죠.」 설계도 — 장인의 공방"
		_finish_pin(pin)
	elif option == "scout":
		_spend(rules.scout_minutes)
		flags["looted:" + site] = day
		if rng.randf() < rules.scout_caught:
			_add_rage(rules.rage_scout_caught, "정찰하다 들킴")
			_add_favor(rules.favor_scout_caught, "정찰하다 들킴")
			pin.battles = [String(map.zone(String(map.site(site).get("zone", ""))).get("encounters", "dwarf_shield|dwarf_gunner")).split(";", false)[0]]
			pin.event_battle = true
			_request_pin_battle(pin)
			return "들켰다!"
		_add_rage(rules.rage_scout, "정찰")
		var lit: int = _scout_reveal()
		text = "능선 위에서 드워프 땅을 내려다봤다. 모르던 자리 %d곳이 보인다." % lit
		_finish_pin(pin)
	elif option == "charm":
		lord_hp_cost_pct += rules.abduct_hp_pct
		_spend(rules.abduct_minutes)
		_add_rage(rules.rage_abduct, "마을 빼 오기")
		_add_favor(rules.favor_loot, "약탈 (마을 빼 오기)")
		flags["looted:" + site] = day
		flags["hostile:" + site] = true  # 적대 (C-112 ⑤)
		specials.append({"type": "dwarf_residents", "n": rules.abduct_charm})
		_maybe_artisan("forge_master", rules.artisan_chance_high)
		text = "영주의 눈이 붉게 빛났다. 드워프 %d명이 짐을 싸서 따라온다. (영주 HP −%d%%)" % [rules.abduct_charm, rules.abduct_hp_pct]
		pins[site] = _make_pin("abduct", site, [])  # 마을 핀은 그대로 · 이제 적대 (C-112 ⑤)
	elif option == "force" or option == "raid":  # 습격 = 적대 마을 다시 털기 (C-112 ⑤)
		if _village_dwarf(site):
			_add_rage(rules.rage_abduct, "마을 빼 오기")
			_add_favor(rules.favor_loot, "약탈 (마을 빼 오기)")
		else:  # 다른 마을: 호감 0 (C-112 ⑥)
			village_favor_add(site, -village_favor(site), "습격")
		flags["looted:" + site] = day
		flags["hostile:" + site] = true
		var vd: VillageData = village_data(site)
		pin.battles = [vd.raid_battle if vd != null and vd.raid_battle != "" else "dwarf_shield|dwarf_gunner|dwarf_shield"]
		pin.index = 0
		pin.abduct_force = true
		_request_pin_battle(pin)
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
		_request_pin_battle(pin)
		return "전투!"
	elif option == "enter_village":
		village_opened.emit(site)
		text = "%s로 들어갔다." % String(map.site(site).name)
	elif option == "cart":  # 어둠의 상인 (C-099): 처음 들를 때만 +30분, 화면이 상점을 엶
		if not cart_visited:
			_spend(rules.dark_visit_minutes)
			cart_visited = true
		cart_opened.emit()
		text = "검은 천을 두른 마차의 문이 소리 없이 열린다."
	elif option == "leave":
		text = "자리를 떴다."
		_finish_pin(pin)
	elif option == "pass":  # C-110: 시간 안 듦, 핀은 끝 (다시 지나가면 빈 칸 작은 일). 마을 핀은 그대로 (C-112 ⑤)
		text = "그냥 지나갔다."
		if pin.kind != "abduct":
			_finish_pin(pin)
	elif option.begins_with("choice:"):
		text = _choose(pin, int(option.get_slice(":", 1)))
		_fairy_word(pin)  # 요정의 말 조각 (C-112 ⑦)
	elif option.begins_with("gather:"):
		var item: String = option.get_slice(":", 1)
		for entry in gather_list():
			if entry.get_slice(":", 0) == item:
				var amount: int = gather_amount(item, int(entry.get_slice(":", 1)))
				_add_loot(item, amount)
				text = "채집: %s +%d" % [_item_name(item), amount]
		_spend(rules.gather_minutes)
		_finish_pin(pin)
	elif option == "open":
		text = _open_treasure(rules.new_moon_treasure_scale if moon == "new" else 1.0)
		_magic_site_bonus(site)
		_finish_pin(pin)
	message.emit(text)
	changed.emit()
	return text


## 핀 하나를 끝냄 (중단 저장 시점, field-play.md 8장)
func _finish_pin(pin: Dictionary) -> void:
	pin.done = true


## 전투 핀을 다 이김 (또는 뇌물): 종류별 보상 (C-053). 포로 호송대는 풀어 줄지 고르는 창이 남음
func _pin_won(pin: Dictionary) -> void:
	var at: String = _pin_site(pin)
	match String(pin.kind):
		"outpost":
			flags["outpost:" + at] = true
			var o: Dictionary = map.site(at).get("outpost", {})
			var reward: String = String(o.get("reward", ""))
			if reward.begins_with("blueprint"):
				specials.append({"type": "blueprint"})
			elif reward != "":
				_add_loot(reward.get_slice(":", 0), int(reward.get_slice(":", 1)))
			message.emit("%s 장악! 다음 밤부터 여기서 출전할 수 있다. (해 질 녘에 출전 위치)" % String(map.site(at).name))
		"wanted":
			flags["wanted:" + String(pin.get("wanted", ""))] = true
			_blueprint("crossbow_tower")
			_add_loot("gold", int(pin.get("gold", 50)))
			message.emit("현상수배 %s 처치! 현상금 금화 +%d" % [String(pin.get("wanted_name", "")), int(pin.get("gold", 50))])
		"caravan":
			_add_loot("gold", rules.caravan_gold)
			_add_loot("plank", rules.caravan_goods)
			_add_loot("alch_oil", rules.caravan_alch_oil)
			_maybe_artisan("miller", rules.artisan_chance_high)
			message.emit("상단의 짐: 금화 +%d · 판자 +%d · 연금 기름 +%d" % [rules.caravan_gold, rules.caravan_goods, rules.caravan_alch_oil])
		"convoy":
			pin.freed = true
			message.emit("경비가 쓰러졌다. 사슬에 묶인 포로들이 영주를 본다.")
			return
		"depot":
			_add_loot("plank", rules.depot_plank)
			_add_loot("steel", rules.depot_iron)
			_add_loot("meat", rules.depot_food)
			message.emit("보급 창고: 판자 +%d · 강철 +%d · 고기 +%d" % [rules.depot_plank, rules.depot_iron, rules.depot_food])
		"workshop":
			specials.append({"type": "blueprint", "id": "blast_furnace"})
			_add_loot("steel", rules.workshop_iron)
			message.emit("공방: 설계도 1 · 강철 +%d" % rules.workshop_iron)
		"siege":
			siege_result = "held"
			rage_gain -= rules.rage_siege_held
			message.emit("초소를 지켜 냈다. 드워프들이 물러간다. (분노 −%d)" % rules.rage_siege_held)
	_magic_site_bonus(at)
	_finish_pin(pin)


func _open_treasure(scale: float) -> String:
	if rng.randf() < rules.trinket_chest_chance:  # 장신구 (C-056)
		specials.append({"type": "trinket", "source": "chest"})
		message.emit("상자 바닥에 장신구가 하나 있다!")
	var gold: int = roundi(rng.randi_range(rules.treasure_gold_min, rules.treasure_gold_max) * scale)
	if not in_party(MARTHA):
		gold = gold / 2
	_add_loot("gold", gold)
	var text: String = "상자: 금화 +%d" % gold
	if in_party(MARTHA):
		_add_loot(rules.treasure_item, 1)
		text += ", %s +1 (마르타가 금고까지 땄다)" % _item_name(rules.treasure_item)
	else:
		text += " (금고는 잠겨 있다. 마르타가 있었다면…)"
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
		_request_pin_battle(pin)
		return "매복이다!"
	var parts: PackedStringArray = []
	if fx.has("blood"):
		_add_loot("blood", staged(fx.blood))
		parts.append("피 %+d" % staged(fx.blood))
	if fx.has("gold"):
		_add_loot("gold", staged(fx.gold))
		parts.append("금화 %+d" % staged(fx.gold))
	if fx.has("suspicion"):
		suspicion += staged(fx.suspicion)
		parts.append("내일 의심 +%d" % staged(fx.suspicion))
	if fx.has("lord_hp_pct"):
		lord_hp_cost_pct += -staged(fx.lord_hp_pct)
		parts.append("영주 HP %d%%" % staged(fx.lord_hp_pct))
	if fx.has("residents"):
		var n: int = rng.randi_range(int(fx.residents[0]), int(fx.residents[1]))
		_add_loot("residents", n)
		parts.append("내일 영지민 +%d" % n)
		if String(pin.get("event", "")) == "lost_person":  # 길 잃은 사람 중 감독 · 사냥꾼감 (C-099 3장)
			specials.append({"type": "lost_recruit"})
		if String(pin.get("event", "")) == "lost_person":
			quest_rescued += 1  # 의뢰 「길 잃은 가족」 (C-114)
	if fx.has("captive"):
		captives.append(String(fx.captive))
		parts.append("포로 1 (지하 감옥으로)")
	if fx.has("loyalty"):
		loyalty_change += staged(fx.loyalty)
		parts.append("동료 충성 %+d" % staged(fx.loyalty))
	if fx.has("report"):
		notes.append("세바스: " + String(fx.report))
	var text: String = String(c.text) + (" — " + ", ".join(parts) if not parts.is_empty() else "")
	if pin.kind in ["event", "grave", "trap"]:
		_maybe_artisan("crone", rules.artisan_chance_rare)  # 수수께끼 핀의 숲의 노파 (C-054)
	if fx.has("battle"):
		pin.battles = [String(fx.battle)]
		pin.level = level
		pin.event_battle = true
		message.emit(text)
		_request_pin_battle(pin)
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


## 표석 [표시] (C-112 ④): 포탈이 있으면 지금 자리에 표석 — 마석 1 · 10분. 3개까지, 넘으면 가장 오래된 표석이 사라짐.
## 성 · 초소 · 지하 · 이미 표석인 자리는 안 됨. 못 하는 이유 ("" = 됨)
func waystone_block() -> String:
	if portal_level <= 0:
		return "포탈이 없다"
	if returned or is_waiting_battle():
		return "지금은 못 한다"
	var role: String = String(map.site(site).get("role", ""))
	if role != "" or map.site(site).has("depth"):
		return "여기엔 표석을 못 세운다"
	if waystones.has(site):
		return "이미 표석이 있다"
	if mana_stones - mana_used < rules.waystone_mana:
		return "마석이 모자란다 (마석 %d)" % rules.waystone_mana
	return ""


func mark_waystone() -> String:
	var why: String = waystone_block()
	if why != "":
		return _say("표석: " + why)
	mana_used += rules.waystone_mana
	waystones.append(site)
	var gone: String = ""
	while waystones.size() > rules.waystone_max:
		gone = waystones.pop_front()
	_spend(rules.waystone_minutes)
	var text: String = "%s에 표석을 세웠다 (마석 −%d, %d분). 다음 밤 포탈로 여기서 출전할 수 있다." % [String(map.site(site).name), rules.waystone_mana, rules.waystone_minutes]
	if gone != "":
		text += " %s의 표석은 빛을 잃었다." % String(map.site(gone).get("name", gone))
	var said: String = _say(text)
	changed.emit()
	return said


## 박쥐 변신: 다음 이동 한 번을 박쥐로 (지름길 · 시간 절반). 날아갈 때가 아니라 켤 때 영지 피 (다시 누르면 취소 · 피 돌려줌)
func use_bat() -> String:
	if returned or is_waiting_battle():
		return ""
	if bat_next:
		bat_next = false
		blood_spent -= rules.bat_blood
		return _say("박쥐 변신 취소 (피 %d 돌려받음)" % rules.bat_blood)
	if bat_left <= 0:
		return _say("박쥐 변신: 오늘 밤엔 더 못 쓴다")
	if not _pay_blood(rules.bat_blood):
		return _say("박쥐 변신: 영지 피가 모자란다 (피 %d)" % rules.bat_blood)
	bat_next = true
	return _say("박쥐 변신: 다음 이동은 날아서 (지름길 · 시간 절반, 영지 피 −%d)" % rules.bat_blood)


## 어둠 걸음: 다음 전투 기습 (적 처음 4초 못 움직임). 영지 피
func use_dark() -> String:
	if returned or is_waiting_battle():
		return ""
	if dark_ready:
		return _say("어둠 걸음: 이미 그림자 속에 있다 (다음 전투 기습)")
	if dark_left <= 0:
		return _say("어둠 걸음: 오늘 밤엔 더 못 쓴다")
	if not _pay_blood(rules.dark_blood):
		return _say("어둠 걸음: 영지 피가 모자란다 (피 %d)" % rules.dark_blood)
	dark_left -= 1
	dark_ready = true
	return _say("어둠 걸음: 다음 전투는 기습 (적 처음 4초 못 움직임, 영지 피 −%d)" % rules.dark_blood)


## 피 냄새 (C-085): 지금 자리에서 두 칸 안의 열린 자리를 모두 드러냄 ("shown:", 1막 동안) + 핀마다 피 양. +10분, 밤에 1번, 영지 피
func use_scent() -> String:
	if returned or is_waiting_battle():
		return ""
	if scent_left <= 0:
		return _say("피 냄새: 오늘 밤엔 더 못 쓴다")
	if not scent_blood_free and not _pay_blood(rules.scent_blood):
		return _say("피 냄새: 영지 피가 모자란다 (피 %d)" % rules.scent_blood)
	scent_left -= 1
	scent_used = true
	var cost: int = 0 if scent_free else rules.scent_map_minutes
	_spend(cost)
	var found: int = 0
	for at in sites_within(site, rules.scent_steps):
		if not site_open(at):
			continue
		if not site_visible(at):
			flags["shown:" + at] = true
			found += 1
		if pins.has(at) and not pins[at].done:
			pins[at].scented = true
	revealed += found
	return _say("피 냄새… 두 칸 안의 자리 %d곳이 드러났다. 핀마다 피 양이 보인다. (+%d분 · 영지 피 −%d)" % [found, cost, 0 if scent_blood_free else rules.scent_blood])


func _say(text: String) -> String:
	message.emit(text)
	changed.emit()
	return text


# ── 전투 ──────────────────────────────────────────────

func _request_pin_battle(pin: Dictionary) -> void:
	var enemies: Array[String] = pin_enemies(pin)
	if enemies.is_empty():
		return
	var index: int = int(pin.index)
	var initiative: FieldLogic.Initiative = FieldLogic.Initiative.PLAYER_FIRST
	var first: Array = pin.get("enemy_first", [])
	if pin.kind != "boss" and (enemies.any(func(id: String) -> bool: return _tier(id) == BattleTypes.Tier.ELITE) or (index < first.size() and bool(first[index]))):
		initiative = FieldLogic.Initiative.ENEMY_FIRST
	if pin.kind == "caravan" and bool(pin.get("ahead", false)) and index == 0:  # 상단을 앞질러 기다림: 기습 (C-053)
		initiative = FieldLogic.Initiative.AMBUSH
	if dark_ready:  # 어둠 걸음: 기습
		dark_ready = false
		initiative = FieldLogic.Initiative.AMBUSH
	var lessons: Array = pin.get("lessons", [])
	var here: Dictionary = map.site(site)
	_battle = {"enemies": enemies, "enemy_level": int(pin.level), "initiative": initiative, "site": site,
		"lesson": int(lessons[index]) if index < lessons.size() else 0,
		"gold_mult": rules.road_gold_mult if bool(here.get("road", false)) else 1.0,  # 동 큰길 (C-097)
		"blood_mult": pow(rules.depth_blood_mult, maxi(int(here.get("depth", 1)) - 1, 0)),  # 남 지하 층 (C-097)
		"back_bite": rules.back_bite_chance if day <= rules.back_bite_until_day else 0.0, "back_bite_enemies": rules.back_bite_enemies}  # 1~3일 늑대 뒷줄 (C-098)
	if bool(here.get("dwarf", false)):  # 북 드워프 칸 (C-097): 싸울 때마다 경보 +1
		_sound_alarm()
	message.emit({FieldLogic.Initiative.AMBUSH: "그림자 속에서 덮쳤다!", FieldLogic.Initiative.PLAYER_FIRST: "먼저 공격했다!",
		FieldLogic.Initiative.ENEMY_FIRST: "적이 덮쳐 왔다!"}[initiative])
	changed.emit()
	battle_requested.emit(_battle)


## 전투가 끝난 뒤: 이기면 다음 전투로 (남았으면) 또는 핀 끝 (field-play.md 5장). 도망은 없음 (C-051).
## extra_minutes: 장기전 「동이 터온다」로 더 쓴 밤 시간 (BattleLogic.extra_minutes)
func resolve_battle(result: BattleLogic.Result, extra_minutes: int = 0) -> void:
	var at: String = String(_battle.get("site", site))
	_battle = {}
	var pin: Dictionary = pins.get(at, {})
	match result:
		BattleLogic.Result.VICTORY:
			_spend(rules.minutes_battle + extra_minutes)
			wins += 1
			if bool(map.site(at).get("road", false)):  # 동 · 눈에 띔 (C-097): 큰길 전투마다 내일 의심 +1
				suspicion += rules.road_suspicion
				message.emit("큰길에서 싸웠다. 지나가던 눈이 많았다. (내일 의심 +%d)" % rules.road_suspicion)
			if pin.is_empty():
				changed.emit()
				return
			pin.index = int(pin.index) + 1
			if pin.kind == "church" and not pin.get("event_battle", false):
				suspicion += rules.church_suspicion
				message.emit("교회 사람들을 쳤다. 내일 소문이 돌 것이다. (의심 +%d)" % rules.church_suspicion)
			if recruit_points.has(at) and int(pin.index) == 1:
				var unit_id: String = recruit_points[at]
				recruit_points.erase(at)
				recruited.emit(unit_id)
				message.emit("%s 구했다! (%s)" % [BattleTypes.josa(String(pin.get("rescue_name", _unit_name(unit_id))), "을", "를"), "감독으로 영지에" if Units.exists(unit_id) else "사냥꾼으로"])
			if int(pin.index) >= pin.battles.size() or pin.get("event_battle", false):
				if pin.kind == "beast" and fake_hunt_allowed and not fake_hunt_done:  # C-057
					fake_hunt_site = at
					message.emit("늑대 시체를 꾸밀 수 있다. (가짜 뱀파이어 사냥: +1시간 → 내일 의심 −)")
				match String(pin.kind):
					"dwarf_quest":  # 드워프 의뢰 (C-099)
						favor_quest_done = true
						_add_favor(rules.favor_quest, "드워프 의뢰")
					"bandit":
						if pin.battles.size() > 1:
							_add_loot("gold", rules.bandit_vault_gold)
							_add_loot("alch_oil", rules.vault_alch_oil)  # C-112
							message.emit("도적의 금고: 금화 +%d · 연금 기름 +%d" % [rules.bandit_vault_gold, rules.vault_alch_oil])
					"ruin":
						message.emit(_open_treasure(1.0))
				if pin.kind == "abduct" and bool(pin.get("abduct_force", false)):
					if _village_dwarf(at):
						specials.append({"type": "dwarf_residents", "n": rules.abduct_force})
						message.emit("드워프 %d명을 끌고 간다." % rules.abduct_force)
						_maybe_artisan("forge_master", rules.artisan_chance_high)
					elif village_data(at) != null:  # 다른 마을 습격 (C-112 ⑥)
						var raided: Dictionary = village_data(at).raid_loot
						for key: String in raided:
							_add_loot(key, int(raided[key]))
						message.emit("마을을 털었다: %s" % _loot_text(raided))
				if pin.has("hidden_reward"):  # 숨은 자리 (C-112 ⑦)
					_hidden_reward(String(pin.hidden_reward))
				if pin.has("village_quest"):  # 마을 의뢰 (C-112 ⑥)
					_village_quest_done(String(pin.village_quest))
				if pin.kind == "abduct" and bool(pin.get("occupy", false)):  # 점령 (C-112 ⑤): 내 마을 · 매일 새벽 공물 · 출전 위치
					flags["occupied:" + at] = true
					flags.erase("hostile:" + at)
					var vd: VillageData = village_data(at)
					if vd != null and vd.race == "dwarf":
						_add_rage(rules.rage_occupy, "마을 점령")
					message.emit("%s 점령! 이제 내 마을이다. 매일 새벽 공물이 오고, 포탈로 여기서 출전할 수 있다." % String(map.site(at).name))
				if pin.kind == "bandit":
					_maybe_artisan("clerk", rules.artisan_chance_low)
				if pin.kind == "beast" and String(map.site(at).get("zone", "")) == "wild_edge":
					_maybe_artisan("were_hunter", rules.artisan_chance_mid)
				if pin.kind == "ruin" and at == "chapel" and rng.randf() < rules.blueprint_chance:
					_blueprint("donor_fountain")
				if pin.kind == "boss" and at == "wolf_den":
					_blueprint("bat_nest")
				if pin.kind == "boss":
					specials.append({"type": "trinket", "source": "boss"})  # 보스 장신구 (C-056)
				if pin.has("trinket"):  # 정해진 장신구 (C-098 늑대 우두머리 → 늑대 이빨 목걸이)
					specials.append({"type": "trinket", "id": String(pin.trinket)})
					message.emit("우두머리의 송곳니를 뽑았다. (장신구: 늑대 이빨 목걸이)")
				_pin_won(pin)
				if pin.kind == "abduct":  # 마을 핀은 늘 있음 (C-112 ⑤)
					pins[at] = _make_pin("abduct", at, [])
	changed.emit()


## 전투 전리품을 이 밤의 전리품에 (이겼을 때). reward_items는 "가죽 1" 같은 이름 문자열
func add_battle_loot(logic: BattleLogic) -> void:
	if logic.get_result() != BattleLogic.Result.VICTORY:
		return
	if witch != null:
		witch.note_victory(logic.get_defeated_enemies().map(func(u: BattleUnit) -> String: return u.data.id))
	var blood_gain: int = logic.get_blood_to_storage()
	if scent_blood_pct > 0.0 and bool(pin_here().get("scented", false)):  # 칙령 「피 냄새 맡는 개」
		blood_gain = roundi(blood_gain * (1.0 + scent_blood_pct / 100.0))
	_add_loot("blood", blood_gain)
	_add_loot("gold", logic.get_reward_gold())
	for entry in logic.get_reward_items():
		var parts: PackedStringArray = entry.rsplit(" ", true, 1)
		var item_id: String = FieldLogic._item_id_by_name(parts[0])
		if item_id != "":
			_add_loot(item_id, int(parts[1]) if parts.size() == 2 else 1)
	add_magic_loot(logic.get_defeated_enemies().map(func(u: BattleUnit) -> String: return u.data.id))
	for u: BattleUnit in logic.get_defeated_enemies():  # 의뢰 게시판 (C-114): 처치 · 지킬 조건
		quest_kills[u.data.id] = int(quest_kills.get(u.data.id, 0)) + 1
		if u.data.faction in QUEST_HUMAN_FACTIONS:
			quest_humans += 1
		if u.data.faction == "church":
			quest_church += 1
	_village_fight_favor(pin_here())


## 전투에서 얻는 마법 재료 (C-112): 쓰러뜨린 적마다 (거미 · 박쥐 떼 → 그림자 비단 …) + 지하 묘소 영혼 재 (층마다 ×1.5) + 드워프 칸 룬 돌
func add_magic_loot(defeated: Array) -> void:
	var kill: Dictionary = {}
	for entry in rules.magic_kill.split("|", false):
		kill[entry.get_slice(":", 0)] = entry.get_slice(":", 1)
	for id in defeated:
		if kill.has(String(id)):
			_add_loot(String(kill[id]), 1)
	var s: Dictionary = map.site(site)
	if s.has("depth"):
		_add_loot("soul_ash", roundi(rules.crypt_soul_ash * pow(1.5, int(s.depth) - 1)))
	if bool(s.get("dwarf", false)):
		_add_loot("rune_stone", rules.dwarf_rune_stone)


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

func _add_loot(item: String, amount: int) -> void:
	if amount != 0:
		loot[item] = int(loot.get(item, 0)) + amount


func _tier(enemy_id: String) -> BattleTypes.Tier:
	var path: String = "res://data/enemies/%s.tres" % enemy_id
	return (load(path) as UnitData).tier if ResourceLoader.exists(path) else BattleTypes.Tier.NORMAL


func _pin_site(pin: Dictionary) -> String:
	return String(pin.get("site", ""))


func _group_text(ids: Array[String]) -> String:
	var counts: Dictionary = {}
	for id in ids:
		counts[id] = int(counts.get(id, 0)) + 1
	var parts: PackedStringArray = []
	for id: String in counts:
		var path: String = "res://data/enemies/%s.tres" % id
		var n: String = (load(path) as UnitData).display_name if ResourceLoader.exists(path) else id
		parts.append(n + (" %d" % counts[id] if counts[id] > 1 else ""))
	return ", ".join(parts)


func _reward_hint(pin: Dictionary) -> String:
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
			return "피 아주 많이 (의심)"
		"event":
			return "경우마다"
		"gather":
			return "나무 · 약초 · 철 중 하나를 많이"
		"outpost":
			return "다음 출전 위치 · " + String(map.site(_pin_site(pin)).get("outpost", {}).get("reward", "")).replace("gold:", "금화 ").replace("steel:", "강철 ").replace("blueprint:1", "설계도")
		"wanted":
			return "현상금 금화 %d" % int(pin.get("gold", 50))
		"caravan":
			return "금화 %d · 판자 %d (움직이는 핀 — 앞질러 기다리면 기습)" % [rules.caravan_gold, rules.caravan_goods]
		"convoy":
			return "영지민 %d 또는 피 %d" % [rules.convoy_residents, rules.convoy_blood]
		"wolfpack":
			return "고기 · 가죽 (늑대 넷)" + (" — 움직이는 핀: 서쪽에서 움직일 때마다 다가옴" if bool(pin.get("moving", false)) else "")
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
			return "초소를 지킴 (분노 −%d)" % rules.rage_siege_held
		"treasure":
			return "금화 · 재료" + (" (마르타: 금고까지)" if in_party(MARTHA) else " (마르타가 없으면 절반)")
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


## 작은 채집: 그 방향 자원 중 하나 +small_gather_min~max (0분)
func _small_gather() -> String:
	var items: PackedStringArray = []
	for entry in rules.small_gather.split("|", false):
		if entry.get_slice(":", 0) == site_branch(site):
			items = entry.get_slice(":", 1).split(",", false)
	if items.is_empty():
		return ""
	var item: String = items[rng.randi_range(0, items.size() - 1)]
	if rng.randi_range(1, 100) <= rules.small_magic_chance:  # 그 방향 마법 재료가 섞임 (C-112)
		for entry in rules.small_magic.split("|", false):
			if entry.get_slice(":", 0) == site_branch(site):
				item = entry.get_slice(":", 1)
	var amount: int = rng.randi_range(rules.small_gather_min, rules.small_gather_max)
	_add_loot(item, amount)
	return "길가에서 주웠다: %s +%d" % [_item_name(item), amount]


## 혼잣말: 파티 동료 한 줄 (없으면 영주). 새벽이 가까우면 새벽 줄, 아니면 그 방향 줄 (글은 data/field/night_chatter.json, writer 몫)
func _small_chatter() -> String:
	var lines: Dictionary = _chatter_lines()
	var key: String = "dawn" if is_warning() and lines.has("dawn") else site_branch(site)
	var list: Array = lines.get(key, lines.get("any", []))
	if list.is_empty():
		return "바람 소리뿐이다."
	var speakers: Array[String] = []
	for id in party_ids:
		if id != "lord" and Units.exists(id):
			speakers.append(_unit_name(id))
	var who: String = speakers[rng.randi_range(0, speakers.size() - 1)] if not speakers.is_empty() else "미라벨"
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
					return "흔적을 찾았다. %s 쪽에 %s %s이(가) 있다." % [String(map.site(other).name), GROUP_ICONS.get(PIN_GROUPS.get(pin.kind, "mystery"), "?"), KIND_NAMES.get(pin.kind, pin.kind)]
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
	var pin: Dictionary = _make_pin("ambush", site, no_events)
	pin.battles = ["|".join(group.slice(0, count))]
	pin.enemy_first = [true]
	pin.event_battle = true
	pins[site] = pin
	message.emit("어둠 속에서 무언가 덮쳐 왔다!")
	_request_pin_battle(pin)
	return "기습!"

# ── 중단 저장 (field-play.md 8장: 핀 하나를 끝낼 때마다) ──────────

func to_dict() -> Dictionary:
	return {"map": map.resource_path, "day": day, "moon": moon, "boss_night": boss_night, "boss_override": boss_override.duplicate(), "start_clock": start_clock,
		"minutes": minutes, "site": site, "pins": pins.duplicate(true), "loot": loot.duplicate(), "flags": flags.duplicate(),
		"recruit_points": recruit_points.duplicate(), "rescue_pins": rescue_pins.duplicate(true), "visited": visited.duplicate(), "suspicion_cut": suspicion_cut, "quest_kills": quest_kills.duplicate(), "quest_humans": quest_humans, "quest_church": quest_church, "quest_rescued": quest_rescued, "keep_guide": keep_guide, "has_lantern": has_lantern, "wagon": wagon, "portal_level": portal_level, "waystones": waystones.duplicate(), "mana_stones": mana_stones, "mana_used": mana_used, "bat_left": bat_left, "dark_left": dark_left, "scent_left": scent_left,
		"bat_next": bat_next, "dark_ready": dark_ready, "scent_used": scent_used, "sun_hits": sun_hits,
		"suspicion": suspicion, "notes": notes.duplicate(), "captives": captives.duplicate(), "loyalty_change": loyalty_change, "stage": stage, "wins": wins,
		"move_mult": move_mult, "night_length": night_length, "scent_free": scent_free, "scent_blood_pct": scent_blood_pct, "sun_grace": sun_grace, "no_fog": no_fog, "revealed": revealed, "party_level": party_level, "party_power": party_power,
		"suspicion_stage": suspicion_stage, "fake_hunt_allowed": fake_hunt_allowed, "fake_hunt_site": fake_hunt_site, "fake_hunt_done": fake_hunt_done,
		"alarm": alarm, "home_site": home_site, "blood_pool": blood_pool, "blood_spent": blood_spent, "dwarf_favor": dwarf_favor, "favor_gain": favor_gain, "favor_gifted": favor_gifted, "steel_bought": steel_bought, "favor_quest_open": favor_quest_open, "favor_quest_done": favor_quest_done, "cart": cart, "cart_visited": cart_visited, "dwarf_rage": dwarf_rage, "rage_gain": rage_gain,
		"party_heal_pct": party_heal_pct, "camp_used": camp_used, "specials": specials.duplicate(true), "siege_site": siege_site, "siege_result": siege_result, "artisans_owned": artisans_owned.duplicate(), "scent_blood_free": scent_blood_free}


static func from_dict(d: Dictionary, p_rules: FieldRules) -> NightMapLogic:
	var night := NightMapLogic.new(load(String(d.map)), p_rules, int(d.day), String(d.moon), int(d.start_clock))
	night.boss_night = bool(d.get("boss_night", false))
	night.boss_override = d.get("boss_override", {})
	night.suspicion_stage = int(d.get("suspicion_stage", 0))
	night.fake_hunt_allowed = bool(d.get("fake_hunt_allowed", false))
	night.fake_hunt_site = String(d.get("fake_hunt_site", ""))
	night.fake_hunt_done = bool(d.get("fake_hunt_done", false))
	night.home_site = String(d.get("home_site", night.home_site))
	night.blood_pool = int(d.get("blood_pool", 0))
	night.blood_spent = int(d.get("blood_spent", 0))
	night.dwarf_rage = int(d.get("dwarf_rage", 0))
	night.rage_gain = int(d.get("rage_gain", 0))
	night.dwarf_favor = int(d.get("dwarf_favor", 20))
	night.favor_gain = int(d.get("favor_gain", 0))
	night.favor_gifted = bool(d.get("favor_gifted", false))
	night.steel_bought = int(d.get("steel_bought", 0))
	night.favor_quest_open = bool(d.get("favor_quest_open", false))
	night.favor_quest_done = bool(d.get("favor_quest_done", false))
	night.cart = bool(d.get("cart", false))
	night.cart_visited = bool(d.get("cart_visited", false))
	night.party_heal_pct = int(d.get("party_heal_pct", 0))
	night.camp_used = bool(d.get("camp_used", false))
	night.specials.assign(d.get("specials", []))
	night.siege_site = String(d.get("siege_site", ""))
	night.siege_result = String(d.get("siege_result", ""))
	night.artisans_owned.assign(d.get("artisans_owned", []))
	night.scent_blood_free = bool(d.get("scent_blood_free", false))
	night.alarm = int(d.get("alarm", 0))
	night.minutes = int(d.minutes)
	night.site = String(d.site)
	for at: String in d.pins:  # JSON은 숫자를 실수로 돌려줌 → 정수로
		var pin: Dictionary = d.pins[at]
		pin.index = int(pin.get("index", 0))
		pin.level = int(pin.get("level", 1))
		night.pins[at] = pin
	for key: String in d.loot:
		night.loot[key] = int(d.loot[key])
	night.flags = d.get("flags", {})
	night.recruit_points = d.get("recruit_points", {})
	night.rescue_pins = d.get("rescue_pins", {})
	for v in d.get("visited", []):
		night.visited.append(String(v))
	night.bat_left = int(d.bat_left)
	night.wagon = bool(d.get("wagon", false))
	night.suspicion_cut = int(d.get("suspicion_cut", 0))
	night.quest_kills = d.get("quest_kills", {}).duplicate()
	night.quest_humans = int(d.get("quest_humans", 0))
	night.quest_church = int(d.get("quest_church", 0))
	night.quest_rescued = int(d.get("quest_rescued", 0))
	night.keep_guide = bool(d.get("keep_guide", false))
	night.has_lantern = bool(d.get("has_lantern", false))
	night.portal_level = int(d.get("portal_level", 0))
	night.waystones.assign(d.get("waystones", []))
	night.mana_stones = int(d.get("mana_stones", 0))
	night.mana_used = int(d.get("mana_used", 0))
	night.dark_left = int(d.dark_left)
	night.scent_left = int(d.scent_left)
	night.bat_next = bool(d.get("bat_next", false))
	night.dark_ready = bool(d.get("dark_ready", false))
	night.scent_used = bool(d.get("scent_used", false))
	night.sun_hits = int(d.get("sun_hits", 0))
	night.wins = int(d.get("wins", 0))
	night.move_mult = float(d.get("move_mult", 1.0))
	night.party_level = float(d.get("party_level", 1.0))
	night.party_power = float(d.get("party_power", 0.0))
	night.night_length = int(d.get("night_length", night.night_length))
	night.scent_free = bool(d.get("scent_free", false))
	night.scent_blood_pct = float(d.get("scent_blood_pct", 0.0))
	night.sun_grace = int(d.get("sun_grace", 0))
	night.no_fog = bool(d.get("no_fog", false))
	night.revealed = int(d.get("revealed", 0))
	night.suspicion = int(d.get("suspicion", 0))
	night.notes.assign(d.get("notes", []))
	night.captives.assign(d.get("captives", []))
	night.loyalty_change = int(d.get("loyalty_change", 0))
	night.stage = int(d.get("stage", 1))
	return night


## 글 이벤트 효과 값: 정수 그대로, 단계별 배열이면 지금 영지 단계 값 (C-050)
func staged(value: Variant) -> int:
	if value is Array:
		var list: Array = value
		return int(list[clampi(stage - 1, 0, list.size() - 1)]) if not list.is_empty() else 0
	return int(value)


# ── 숨은 자리 6 (C-112 ⑦) ─────────────────────────────
## 찾기 전엔 지도에 아무것도 안 그려지고 안개 · 정찰 · 피 냄새 · 그림자 군주로도 안 드러남. 찾으면 flags hidden:<자리> (1막 동안).
## 찾은 수는 어디에도 안 보여줌. 안에는 지키는 무리 (한 번) → 이기면 보상, flags cleared:<자리>
const HIDDEN: Dictionary = {
	"fairy_ring": {"battles": ["spider|bat_swarm|spider"], "loot": {"moon_herb": 8, "shadow_silk": 6}, "blueprint": true,
		"text": "요정들이 웃으며 흩어진다. 버섯 고리 안에 월광초가 가득하다."},
	"moon_gate": {"battles": ["sigil_wolf|wolf_alpha|sigil_wolf"], "loot": {"moon_fang": 4}, "blueprint": false, "title": "달의 늑대",
		"text": "늙은 달의 늑대가 쓰러지며 은빛 송곳니를 남긴다."},
	"saint_tomb": {"battles": ["wraith|ruin_golem|wraith"], "loot": {"soul_ash": 10, "votive_wax": 4}, "blueprint": false, "title": "잠든 성자의 파수꾼",
		"text": "성자의 관 위에 누군가의 이름이 새겨져 있다. 영지 어딘가에 그 이름을 아는 장인이 있을 것이다."},
	"forgotten_forge": {"battles": ["ore_beast|ruin_golem|ore_beast"], "loot": {"rune_stone": 5, "mana_stone": 3}, "blueprint": true,
		"text": "식은 화덕 옆에 드워프식 설계도가 말려 있다."},
	"goblin_den": {"battles": ["bandit_raider|powder_bandit|bandit_accountant"], "loot": {"gold": 150, "alch_oil": 4}, "blueprint": false,
		"text": "고블린들의 비상금이 쏟아진다. 주인들은 아마 화가 많이 날 것이다."},
	"vampire_keep": {"battles": ["hunter_knight|silver_monk|vigilante"], "loot": {"blood": 40}, "blueprint": true, "trinket": true,
		"text": "무너진 성벽에 붉은 문장이 남아 있다. 미라벨은 그 문장을 오래 바라보았다."},
}
## 이 밤 파티에 옛 성터 길잡이 (★4 사냥꾼, 런이 정함)
var keep_guide: bool = false
## 마석 등불을 가졌나 (런이 정함)
var has_lantern: bool = false


## 숨은 자리가 이 밤 열려 있나 (숨은 자리가 아니면 늘 참). 달의 문은 소문을 들은 뒤 보름 밤에만
func hidden_open(site_id: String) -> bool:
	if not HIDDEN.has(site_id):
		return true
	if site_id == "moon_gate":
		return flags.has("heard:moon_gate") and moon == "full"
	return flags.has("hidden:" + site_id)


## 숨은 자리를 찾음 (한 번): 지도에 길이 생기고 안에 지키는 무리
func _find_hidden(id: String, text: String) -> void:
	if flags.has("hidden:" + id):
		return
	flags["hidden:" + id] = true
	flags["seen:" + id] = true
	message.emit(text + " — 새 길: %s" % String(map.site(id).name))
	_place_hidden_pin(id)
	changed.emit()


func _place_hidden_pin(id: String) -> void:
	if not hidden_open(id) or flags.has("cleared:" + id):
		return
	var h: Dictionary = HIDDEN[id]
	var pin: Dictionary = _make_pin("ruin", id, [])
	pin.battles = (h.battles as Array).duplicate()
	pin.title = String(h.get("title", map.site(id).name))
	pin.hidden_reward = id
	pins[id] = pin


## 자리에 도착할 때 · 밤이 시작될 때: 숨은 자리 찾는 조건
func check_hidden() -> void:
	if flags.has("map:goblin_den"):  # 고블린 지도 장수의 지도
		_find_hidden("goblin_den", "기름 얼룩 지도의 동그라미가 상단 큰길 옆 바위틈을 가리킨다")
	match site:
		"heart_tree":
			if int(flags.get("fairy_words", 0)) >= 3:
				_find_hidden("fairy_ring", "요정의 말 세 조각을 읊자 늙은 나무의 뿌리가 갈라진다")
		"crypt_3":
			if has_lantern:
				_find_hidden("saint_tomb", "마석 등불이 바닥의 틈을 비춘다. 아래로 계단이 이어진다")
		"collapsed_mine":
			if flags.has("heard:forgotten_forge") and not flags.has("hidden:forgotten_forge"):
				_spend(rules.forge_search_minutes)
				_find_hidden("forgotten_forge", "소문의 벽을 두드려 보니 (+%d분) 속이 비어 있다" % rules.forge_search_minutes)
		"beast_grave":
			if keep_guide:
				_find_hidden("vampire_keep", "그레이가 코를 킁킁거리더니 덤불 너머를 가리킨다. 「…여기, 너 같은 냄새가 나.」")


## 서쪽 글 이벤트를 마칠 때마다 요정의 말 한 조각 (3개까지)
func _fairy_word(pin: Dictionary) -> void:
	if site_branch(_pin_site(pin)) != "west" or String(pin.get("kind", "")) != "event":
		return
	var n: int = int(flags.get("fairy_words", 0))
	if n >= 3:
		return
	flags["fairy_words"] = n + 1
	var words: Array[String] = ["「…뿌리 밑에…」", "「…노래하는 나무…」", "「…세 번 부르면 열린다.」"]
	message.emit("어디선가 요정의 말이 들린다: %s" % words[n])


## 숨은 자리를 지키는 무리를 이김 → 보상 (한 번)
func _hidden_reward(id: String) -> void:
	var h: Dictionary = HIDDEN[id]
	flags["cleared:" + id] = true
	for key: String in h.loot:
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
