class_name FieldRules
extends Resource
## 필드 규칙 수치 (field.md, field-play.md). data/field/rules.tres에서 조정한다.

@export_group("시간")
## 밤 시작·끝 (분, 0시 기준): 18:00 ~ 다음 날 06:00
@export var night_start: int = 18 * 60
@export var night_length: int = 12 * 60
## 실시간 시계: 실제 1초에 흐르는 게임 분 (day-cycle.md 0장, R-09: 1초 = 1분, 서 있어도 흐름)
@export var minutes_per_second: float = 1.0
## 한 칸 걸을 때마다 더 드는 시간 (분). 2026-12-04 걸음 수 시계는 없앰 → 0 (실시간 시계로)
@export var minutes_per_tile: int = 0
@export var minutes_battle: int = 30
@export var minutes_instant_kill: int = 5
@export var minutes_gather: int = 10
@export var minutes_lost_person: int = 10
## 새벽 경고 (밤 시작부터 분): 04:00, 05:30
@export var warn_minutes: int = 10 * 60
@export var strong_warn_minutes: int = 11 * 60 + 30
## 06:00 이후 게임 10분마다 영주 최대 HP의 10% 햇빛 피해
@export var sun_damage_every: int = 10
@export var sun_damage_pct: int = 10
## 06:00 이후 귀환하면 그날 얻은 자원 손실 비율
@export var dawn_loss_ratio: float = 0.3
## 밤 지도 (C-306): 06:00을 넘겨 돌아오면 늦은 N분마다 손실이 더 커짐 · 가장 많이 잃는 비율. 먼 곳도 못 가게 막지 않고 벌로만
@export var dawn_loss_step_minutes: int = 30
@export var dawn_loss_step: float = 0.1
@export var dawn_loss_max: float = 0.6

@export_group("적")
## 수풀: N칸 걸을 때마다 조우 확률 (2026-12-04 순찰 적을 없애며 15% → 30%, 평균 약 13칸에 한 번)
@export var brush_steps: int = 4
@export var brush_chance: float = 0.3
## 튜토리얼 밤 (act1-tutorial.md 1일 밤): 이 밤엔 수풀 무리가 파티 수보다 크지 않음 (혼자면 늑대 1, 볼크와 2). 0이면 끔
@export var tutorial_night: int = 1
## 약한 적 즉시 처치 (걷는 필드, 꺼 둠): 적 레벨이 파티 평균보다 N 이상 낮으면
@export var instant_kill_level_gap: int = 5

@export_group("영주 능력 (field-play.md 5장)")
## (꺼 둔 걷는 필드) 기척 숨기기: N초 동안 수풀 조우 없음 (2026-12-04, 포켓몬 벌레 퇴치 스프레이 자리), 재사용 대기, 최대 HP N%
@export var dark_walk_seconds: float = 5.0
@export var dark_walk_cooldown: float = 30.0
@export var dark_walk_hp_pct: int = 3
## (꺼 둔 걷는 필드) 박쥐로 건너기: 밤 시간 +N분
@export var bat_minutes: int = 10
## 피 냄새: 반경 N칸의 숨은 물건·길 잃은 사람을 N초 동안 표시, 밤 시간 +N분
@export var scent_radius: int = 15
@export var scent_seconds: float = 60.0
@export var scent_minutes: int = 5
## 박쥐 탑 순간 이동 (field.md 2장)
@export var tower_minutes: int = 30

@export_group("밤 지도 (C-049, field-play.md)")
## 걷는 필드 대신 밤 지도를 쓴다 (걷기 장면은 코드만 남김)
@export var use_night_map: bool = true
## 핀으로 날아가는 연출 (초). C-049: 1.5초 고정
@export var move_anim_seconds: float = 1.5
## 이 밤 지나온 길로 되돌아갈 때 칸마다 드는 시간 비율 (C-118: 30분 → 15분). [귀환] · 🌅 범위도 이 기준
@export var return_ratio: float = 0.5
## 늦게 나가도 밤은 이만큼은 남음 (분, C-068: 03:00 출발 같은 때)
@export var min_night_minutes: int = 60
## 핀 하나 끝낼 때 드는 시간 (분): 채집 · 피 냄새 (전투는 minutes_battle)
@export var gather_minutes: int = 20
@export var scent_map_minutes: int = 10
## 피 냄새가 드러내는 거리 (지금 자리에서 길 n칸 안, C-085)
@export var scent_steps: int = 2
## 자리 종류마다 핀 묶음 비율 (C-117): 줄기 · 가지 · 잔가지 가운데 (사냥 · 강적 · 글 이벤트 · 채집 · 보물)
@export var pin_ratio_trunk: String = "battle:60|elite:10|event:10|gather:10|treasure:10"
@export var pin_ratio_branch: String = "battle:45|event:20|gather:25|treasure:10"
@export var pin_ratio_twig: String = "battle:30|event:30|gather:40"
## 같은 묶음이 길로 이어지는 칸 수 최대 (C-110 · C-117): 전투만 pin_run_battle_max칸까지
@export var pin_run_max: int = 2
@export var pin_run_battle_max: int = 3
## 강적 핀 (C-117, 임시): 그 구역 무리 · 적 레벨 +
@export var elite_level_up: int = 1
## 감독 리라 (사냥막): 다음 밤 전투 비율 + (C-052 「사냥 핀 +1」 → C-110 비율)
@export var hunter_battle_bonus: float = 10.0
## 특별 핀 같은 종류 최대 수 (특별 · 교회 감시 핀을 놓을 때)
@export var same_kind_max: int = 2
## 빈 칸 작은 일 (C-110): 핀 없는 칸 · 끝낸 핀 칸에 들어올 때마다 하나. 확률 · 1~3일 기습 없음 · 작은 채집 (방향:자원,자원) · 기습 적 수
@export var small_chance: String = "gather:40|chatter:30|trace:20|ambush:10"
@export var small_ambush_until_day: int = 3
@export var small_gather: String = "west:herb,wood|east:food,wood|south:blood,herb|north:steel,stone"
@export var small_gather_min: int = 1
@export var small_gather_max: int = 2
@export var small_ambush_min: int = 1
@export var small_ambush_max: int = 2

@export_group("연구 재료 (C-154, 임시)")
## 영지마다 나오는 흔한 재료 (얻는 칸은 연구 창에서 연 지도에만, C-318): 그 영지 자리에서 이긴 전투마다 research_win · 잔가지 칸 +research_twig ·
## 정예 · 강한 몹 · 결전은 research_strong (보통 몫 대신) · 작은 채집에 research_small_chance% · 동 도적 야영지 더 털기 · 남 지하 묘소 층 · 북 갱도 칸 +research_extra
@export var research_mat: String = "west:beast_sinew|east:ledger_scrap|south:faded_scripture|north:ore_husk"
@export var research_win: int = 1
@export var research_twig: int = 1
@export var research_strong: int = 3
@export var research_extra: int = 1
@export var research_small_chance: int = 10

@export_group("마법 재료 (C-112 ②, 임시)")
## 작은 채집에 섞이는 그 방향 마법 재료 (%) · 방향 → 재료
@export var small_magic_chance: int = 10
@export var small_magic: String = "west:moon_herb|east:alch_oil|south:soul_ash|north:mana_ore"
## 채집 양 배수 (갱도 ×2, 수정 동굴 ×3)
@export var crystal_gather_mult: int = 3
## 적을 쓰러뜨리면 (적 id → 재료, 한 마리에 1)
@export var magic_kill: String = "spider:shadow_silk|bat_swarm:shadow_silk|were_scout:moon_fang|priest:votive_wax|silver_monk:votive_wax"
## 지하 묘소 전투를 이기면 영혼 재 (층마다 ×1 · ×1.5 · ×2.25, 남 「아래로」와 같이) · 드워프 칸 전투를 이기면 룬 돌
@export var crypt_soul_ash: int = 2
@export var dwarf_rune_stone: int = 1
## 잔가지 칸의 핀을 끝내면 그 구역 재료를 더 (구역 → 재료:수, C-117 임시): 짙은 숲 그림자 비단 · 늑대인간 숲 월광초 · 광산 룬 돌
@export var magic_site_bonus: String = "west_outer:shadow_silk:2|west_deep:moon_herb:2|north_outer:rune_stone:2"
## 상단 행렬 · 도적 금고 (더 털기) → 연금 기름
@export var caravan_alch_oil: int = 2
@export var vault_alch_oil: int = 1
## 나그네: N일 밤부터 밤마다 이 확률로 1명
@export var traveler_from_day: int = 4
## 가짜 뱀파이어 사냥 (C-057): 시체를 꾸미는 데 쓰는 밤 시간 (분)
@export var fake_hunt_minutes: int = 60
@export var traveler_chance: float = 0.5
## 자리마다 자주 나오는 종류 (그 자리 목록의 첫 종류)에 주는 가중치 (나머지 1). C-004 임시
@export var favored_weight: int = 4
## 지도 능력 비용 = 영지 피 (C-053 · C-118): 박쥐 정찰 · 그림자 걸음 · 피의 귀환 · 피 냄새. 횟수는 아래 *_uses
@export var bat_scout_blood: int = 3
@export var shadow_blood: int = 5
@export var blood_return_blood: int = 10
@export var scent_blood: int = 3
## 박쥐 정찰 (C-118): 지금 자리에서 길 n칸 안의 안개를 걷고 핀 속을 봄 · +분
@export var bat_scout_steps: int = 2
@export var bat_scout_minutes: int = 10
## 사냥 연쇄 (C-118): 전투를 이긴 바로 다음 이동이 옆 칸 전투 핀이면 이동 0분 · 연쇄마다 그 전투 피 +N% (최대 chain_max)
@export var chain_max: int = 3
@export var chain_blood_pct: int = 10

@export_group("강한 몹 · 흔적 · 영지 분노 · 결전 (C-119, 임시)")
## 문지기를 여는 흔적 수 · 흔적 핀을 지키는 적이 있을 확률 · 살피는 시간 (분)
@export var clue_need: int = 3
@export var clue_guard_chance: float = 0.5
@export var clue_search_minutes: int = 10
## 영지 분노 (영지마다 0~100): 그 영지 n칸부터의 전투 + · 흔적 + · 경계 강적 · 문지기 처치 + · 거점 마을 의뢰 · 선물 − · 안 간 밤 −
@export var rage_from_k: int = 8
## 띠 (C-163 익숙해진 땅 · C-175 띠 4개): 줄기 칸 (가지 · 잔가지는 붙은 줄기 칸) 띠 1 · 2 · 3의 마지막 칸. 그 위는 띠 4 (늘 수동).
## 지도 데이터에 band가 있으면 그것을 씀 (이 값은 band 없는 지도용)
@export var band_ends: PackedInt32Array = PackedInt32Array([7, 14, 17])
## 숨은 자리 달의 문 (C-176): 이 시각부터 이 시각 전까지만 열림 (0시 ~ 2시)
@export var hidden_midnight_from: int = 0
@export var hidden_midnight_to: int = 2

## 밤 지도 자동 이동 · 확보한 길 · 되찾기 (C-174, 가안 → C-004 142)
## 자동 이동 한 칸 연출 (초) · 전체 최대 (칸이 많으면 칸마다 줄임)
@export var auto_step_seconds: float = 0.4
@export var auto_total_max_seconds: float = 3.0
## 미리보기 A · B 길: 1등 길과 이 분 안쪽 차이인 다른 길
@export var auto_alt_margin_minutes: int = 30
## 되찾기 핀 수: 그 영지 분노 문턱:곳 (높은 것부터 맞는 것)
@export var reclaim_anger_steps: String = "30:1|60:2"
## 되찾기 핀이 나오는 날 (서장 · 그 전엔 없음)
@export var reclaim_from_day: int = 4
## 되찾기 무리 레벨 + · 치우면 금화
@export var reclaim_level_bonus: int = 1
@export var reclaim_gold: int = 30
@export var rage_battle: int = 3
@export var rage_clue: int = 5
@export var rage_elite_kill: int = 10
@export var rage_gate_kill: int = 25
@export var rage_base_deed: int = -10
@export var rage_quiet_night: int = 15
## 분노 단계: alert↑ 그 영지 적 +레벨 · 순찰대 핀 / rage_retaliate (60)↑ 다음 밤 거점 포위 (안 막으면 그 포탈 n일 닫힘) / counter (100) n일 뒤 밤 반격 방어전
@export var rage_alert: int = 30
@export var rage_alert_level: int = 1
@export var rage_counter: int = 100
@export var counter_delay_days: int = 2
@export var portal_closed_days: int = 2
## 반격 방어전: 다 막으면 금화 · 못 막으면 그 영지 분노가 이 값으로
@export var counter_win_gold: int = 150
@export var rage_after_counter: int = 50
## 사신 (분노 60↑에서 영지마다 한 번): 통행료 금화 → 분노 −
@export var envoy_toll_gold: int = 80
@export var envoy_toll_rage: int = 30
## 결전 준비 효과: 그 영지 거점 마을 호감 n↑ → 성벽 적 −1 / 다른 영지 분노 n 아래 둘 이상 → 원군 1 / 그 영지 분노 n 아래 → 항복 권고 (성벽 건너뜀)
@export var finale_favor: int = 60
@export var finale_calm_rage: int = 30

@export_group("의심 10구간 · 이웃 영지 (C-161, 임시)")
## 남 수도원: 의심 이 값↑이면 안 간 밤 분노가 rage_quiet_south만 식음 · 이 값↑이면 남 영지 모든 적 +레벨 · 이 값↑ (종)이면 매일 밤 순찰대 핀 +1
@export var south_cool_from: int = 50
@export var rage_quiet_south: int = 10
@export var south_level_from: int = 70
@export var south_level: int = 1
@export var bell_from: int = 90
## 북 드워프: 의심 이 값↓ (0~9)이면 공물 분노 감소 + · 공물 값 [의심↑, 배율 +] (높은 쪽부터) · 이 값↑이면 강철 공물 안 받음 (금화만)
@export var tribute_calm_below: int = 10
@export var tribute_calm_bonus: int = 5
@export var tribute_markups: Array[Vector2] = [Vector2(70, 0.2), Vector2(50, 0.1)]
@export var tribute_steel_block_from: int = 90
## 동 남작: 끄나풀 · 현상금 사냥꾼 (첫 전투에 섞이는 적 id) · 남작의 보고서 뒤 ⚑ +n칸
@export var spy_enemy: String = "baron_spy"
@export var bounty_enemy: String = "bounty_hunter"
@export var baron_report_steps: int = 1

@export_group("남작군 ⚑ (C-134, 임시)")
## 동 영지 분노 대신: 8일 06:00 동 줄기 8칸에 나타남 (감찰 S · A면 10일, C면 7칸). 넓히는 일을 안 한 새벽마다 성 쪽으로 1칸
@export var baron_appear_day: int = 8
@export var baron_late_day: int = 10
@export var baron_start_k: int = 8
@export var baron_c_start_k: int = 7
## 의심 이 값↑ (감시) 새벽은 2칸 · 영지민이 처음 이 수를 넘은 새벽 +1칸 (한 번) · 이 밤 동 영지 전투 n번↑이면 넓힌 셈
@export var baron_watch_suspicion: int = 60
@export var baron_pop: int = 50
@export var baron_east_battles: int = 3
## 밀어내기 (⚑ 칸 전투, 2웨이브 · 자리 레벨 +1): 금화 · 다음 새벽 영지민 (갈림길 면접 없이) · 성까지 n칸 이하면 빨강 · 경고
@export var baron_gold: int = 40
@export var baron_residents: int = 2
@export var baron_near: int = 3
## 남작의 덫 (C-137): 「수상한 상자」 살펴 치우기 (분)
@export var trap_box_minutes: int = 30

@export_group("영향력 · 분노 바닥 (C-135, 임시)")
## 영향력 = 열린 포탈 거점 + 쓰러뜨린 강한 몹 × slain + 영지민 people명마다 1. 서 · 남 · 북 분노 바닥 = 영향력 × floor
@export var influence_slain: int = 2
@export var influence_people: int = 25
@export var influence_floor: int = 3
## 바닥이 처음 이 값을 넘은 새벽에 세바스 경고 (영지마다 한 줄)
@export var influence_warn: int = 30

@export_group("목격자 (C-127, 임시)")
## 전투마다 목격자 수 0 · 1 · 2명 가중치 (영지마다). 동 · 남 (마을 근처)에 많고 서 · 북엔 거의 없음. 사람 적에게만 붙음
@export var witness_weights: String = "west:90,10,0|east:20,50,30|south:20,50,30|north:85,15,0"

@export_group("털기 위험 (C-118, 임시)")
## 더 털 수 있는 횟수 (도적 야영지 · 보급 창고) · 털 때마다 적 레벨 + · 보상 배율 (누적)
@export var loot_more_max: int = 2
@export var loot_more_level: int = 1
@export var loot_more_reward_mult: float = 1.5
## n번째 털기부터 정예가 섞일 확률 · 섞이는 적 (핀 종류 → 적 id, 무리의 마지막 적과 바꿈)
@export var loot_more_elite_from: int = 2
@export var loot_more_elite_chance: float = 0.3
@export var loot_more_elites: String = "bandit:bandit_raider|depot:turret"
## 마지막 털기를 이기면 좋은 보상이 나올 확률 · 털 때마다 그 영지 분노 +
@export var loot_more_good_chance: float = 0.25
@export var loot_more_rage: int = 5

@export_group("포탈 거점 · 잔가지 끝 (C-117, 임시)")
## 거점 마을 일: 선물 금화 (그 밤 모은 금화) · 의뢰 받는 시간 (분) · 의뢰 적 레벨 +
@export var base_gift_gold: int = 30
@export var base_quest_minutes: int = 10
@export var base_quest_level_up: int = 1
## 열린 거점에서 쉬기 (밤에 한 번): 파티 HP % · 분
@export var base_rest_heal_pct: int = 25
@export var base_rest_minutes: int = 30
## 포탈 건물 레벨 1 · 2 → 한 밤 건너가기 횟수 (C-171: 열린 거점끼리 0분 · 전투 없음)
@export var portal_hops: PackedInt32Array = PackedInt32Array([0, 3, 5])
## 잔가지 끝 작은 보상: 그 영지 자원 수 · 금화
@export var twig_small_min: int = 3
@export var twig_small_max: int = 5
@export var twig_small_gold_min: int = 10
@export var twig_small_gold_max: int = 20
## 2칸 끝: 좋은 보상 확률 · 지키는 적 확률 / 3칸 끝: 희귀 확률 · 금화 더
@export var twig_good_chance: float = 0.5
@export var twig_guard_chance: float = 0.5
@export var twig_rare_chance: float = 0.2
@export var twig_great_gold: int = 40
## 좋은 보상: 재료 ×2 (그 영지 자원 둘, 하나에 이만큼) · 마법 재료 수
@export var twig_good_amount: int = 6
@export var twig_good_magic: int = 3

@export_group("종족 마을 (C-112 ⑤, 임시)")
## 점령한 마을은 사는 값 ×1.5 (시장 값은 마을 데이터 market)
@export var village_occupied_mult: float = 1.5
## 대장장이 마석 가공 대행: 마석 원석 2 + 금화 → 마석 1
@export var village_refine_gold: int = 10
## 시간: 사고팔기 · 대화 0분 / 소문 · 의뢰 받기 +10분
@export var village_rumor_minutes: int = 10
@export var village_quest_minutes: int = 10
## 적대 마을 습격 · 다시 털기는 n일마다
@export var village_raid_every: int = 3
## 드워프 교역 마을 점령 = 분노 +40
@export var rage_occupy: int = 40
## 싸움에 따른 마을 호감 (C-112 ⑥): 늑대인간 숲 −5 · 교회 쪽 +2 (망령) · 지하 묘소 −2 (망령)
@export var favor_were_fight: int = -5
@export var favor_church_fight: int = 2
@export var favor_crypt_fight: int = -2
## 고블린 (C-112 ⑥): 잡동사니 노점 물건 3개 · 값 범위 · 장물아비 +30% · 도박 판돈 · 지도 값
@export var junk_count: int = 3
@export var junk_price_min: int = 8
@export var junk_price_max: int = 30
@export var fence_bonus: float = 1.3
@export var gamble_bet: int = 20
@export var gamble_minutes: int = 10
## 세 컵 (C-322, 가안): 판마다 섞는 수 · 한 번 섞는 초 · 여기서 멈추면 남는 금화 · 속임수 [멈춘 뒤 · 옮기는 · 손목을 잡을 수 있는] 초 · 잡으면 호감
@export var cup_swaps: PackedInt32Array = PackedInt32Array([5, 7, 9])
@export var cup_seconds: PackedFloat32Array = PackedFloat32Array([0.45, 0.35, 0.28])
@export var cup_wins: PackedInt32Array = PackedInt32Array([10, 25, 45])
@export var cup_trick_seconds: PackedFloat32Array = PackedFloat32Array([0.5, 0.35, 2.0])
@export var cup_catch_favor: int = 10
## 흥정: 깎을 때마다 처음 값의 % · 번마다 화낼 확률 % · 단골 (호감)은 −%p / 떨이 시각 · 값
@export var haggle_step_pct: int = 20
@export var haggle_anger: PackedInt32Array = PackedInt32Array([15, 35, 60])
@export var haggle_friend: Vector2i = Vector2i(50, 10)
@export var sale_hours: Vector2i = Vector2i(2, 12)
@export var sale_mult: float = 0.5
@export var map_price: int = 100
## 늑대인간 달 의식 (하룻밤 1번): 피 20 → 7일 동안 늑대 무리가 안 덮침
@export var moon_rite_blood: int = 20
@export var moon_rite_days: int = 7
## 늑대인간 부락 (C-322, 가안): 냄새 쫓기 시간 · 맞힌 수 (0 ~ 3)마다 얻는 것과 호감 · 이긴 것으로 치는 수
@export var trail_minutes: int = 20
@export var trail_loot: Array[Dictionary] = [{}, {"meat": 2}, {"meat": 4, "hide": 1}, {"meat": 6, "hide": 3}]
@export var trail_favor: PackedInt32Array = PackedInt32Array([0, 0, 5, 10])
@export var trail_win_hits: int = 2
## 달맞이: 시각 [부터, 까지) · 호감 · 시간 · 파티 HP %
@export var howl_hours: Vector2i = Vector2i(0, 2)
@export var howl_favor: int = 30
@export var howl_minutes: int = 10
@export var howl_heal_pct: int = 20
## 길잡이 늑대: 고기 → 그 밤 서쪽이 보이는 칸 수 (늑대 거래 시야와 겹쳐도 이만큼)
@export var guide_wolf_meat: int = 3
@export var guide_wolf_sight: int = 2
## 망령의 종 (하룻밤 1번, +10분): 다음 날 의심 −3
@export var bell_suspicion: int = 3
@export var bell_minutes: int = 10
## 망령 수도원 (C-322, 가안): 자정 미사 시각 · 그때 종의 의심 − / 이름 찾기 시간 · 하나마다 영혼 재 · 호감 · 다섯을 다 찾으면 촛농 · 의심 − / 이야기 값 시간 · 밤마다 수
@export var mass_hours: Vector2i = Vector2i(0, 1)
@export var mass_suspicion: int = 5
@export var name_minutes: int = 10
@export var name_ash: int = 2
@export var name_favor: int = 10
@export var name_last_wax: int = 4
@export var name_last_suspicion: int = 5
@export var story_minutes: int = 10
@export var story_max: int = 4
## 드워프 교역 마을 (C-322, 가안): 모루 박자 = 시간 · 한쪽 끝에서 끝까지 초 (세 번) · 금빛 · 붉은 구간 너비 · 구간이 안 닿는 양 끝 · 입력을 안 받는 초 · 기다리는 초 · 점수 단계 [진 것 · 못 · 솜씨]마다 강철 · 호감 · 단계 시작 점수
@export var anvil_minutes: int = 10
@export var anvil_seconds: PackedFloat32Array = PackedFloat32Array([1.1, 0.9, 0.7])
@export var anvil_gold_zone: float = 0.08
@export var anvil_red_zone: float = 0.24
@export var anvil_margin: float = 0.15
@export var anvil_wait: Vector2 = Vector2(1.0, 10.0)
@export var anvil_steps: PackedInt32Array = PackedInt32Array([0, 3, 5])
@export var anvil_steel: PackedInt32Array = PackedInt32Array([0, 1, 3])
@export var anvil_favor: PackedInt32Array = PackedInt32Array([0, 5, 10])
## 주문판 밤마다 수 · 교대 맥주 시각 · 금화 · 호감 · 새김돌 룬 돌 · 금화
@export var order_max: int = 5
@export var beer_hours: Vector2i = Vector2i(22, 23)
@export var beer_gold: int = 10
@export var beer_favor: int = 5
@export var carve_rune: int = 2
@export var carve_gold: int = 20
## 작은 마을 여덟 (C-322, 가안): 14칸 여는 법 시간 · 금화 / 열린 뒤 하나: 밀가루 · 뒷문 물건 금화 · 벽의 글 시간 · 의심 − · 은 우물 쉬기 % · 덫길 가죽
@export var town_work_minutes: int = 40
@export var town_pay_gold: int = 40
@export var town_flour: int = 3
@export var town_smuggle_gold: int = 25
@export var town_poster_minutes: int = 20
@export var town_poster_suspicion: int = 2
@export var town_well_heal_pct: int = 40
@export var town_trap_hide: int = 3

@export_group("밤의 땅 (C-053)")
## 특별 핀 (피의 샘 · 행상 · 상단 · 호송대 · 현상수배 …) 밤마다 몇 개
@export var special_min: int = 1
@export var special_max: int = 2
## 드워프 침투 핀: 정찰 +30분 · 들킬 30% · 밝히는 자리 3 / 보급 창고 3일마다 / 마을 빼 오기 매혹 2명 (영주 HP 10%) · 전투 4명 · +1시간
@export var scout_minutes: int = 30
@export var scout_caught: float = 0.3
@export var scout_reveal: int = 3
@export var depot_every: int = 3
@export var abduct_charm: int = 2
@export var abduct_force: int = 4
@export var abduct_hp_pct: int = 10
@export var abduct_minutes: int = 60
## 드워프의 분노: 정찰 +5 (들키면 +15) · 창고 +15 · 마을 +20 · 공방 +25 · 60↑ 보복 · 막으면 −30
@export var rage_scout: int = 5
@export var rage_scout_caught: int = 15
@export var rage_depot: int = 15
@export var rage_abduct: int = 20
@export var rage_workshop: int = 25
@export var rage_retaliate: int = 60
@export var rage_siege_held: int = 30
## 분노 내려가기: 하루 −5 (드워프 핀을 안 건드린 밤 −10) · 포위된 거점을 잃으면 −10 · 공물 금화 50 / 철 20 → −15 · 보복은 예고 이틀 뒤 밤
@export var rage_decay: int = 5
@export var rage_decay_quiet: int = 10
@export var rage_outpost_lost: int = 10
@export var rage_tribute: int = 15
@export var rage_prisoner_return: int = 20
@export var tribute_gold: int = 50
@export var tribute_iron: int = 20
@export var siege_delay_days: int = 2
## 보상: 상단 금화 80 · 판자 10 / 보급 창고 판자 20 · 철 10 · 고기 10 / 공방 철 10 + 설계도 / 호송대 영지민 2 또는 피 20 (의심 +3)
@export var caravan_gold: int = 80
@export var caravan_goods: int = 10
@export var depot_plank: int = 20
@export var depot_iron: int = 10
@export var depot_food: int = 10
@export var workshop_iron: int = 10
@export var convoy_residents: int = 2
@export var convoy_blood: int = 20
@export var convoy_suspicion: int = 3
## 쉼터: 피의 샘 HP 40% · +1시간 / 달빛 제단 피 20 / 행상 회복약 금화 30
@export var spring_heal_pct: int = 40
@export var spring_minutes: int = 60
@export var altar_blood: int = 20
@export var peddler_gold: int = 30
## 동료 지도 능력: 핀치 뇌물 금화 30 · 오스릭 야영 HP 25% · +1시간
@export var bribe_gold: int = 30
## 장인 · 설계도 (C-054): 나올 확률 (마을 빼 오기 · 호송대 · 상단 50% / 늑대인간 숲 30% / 도적 25% / 수수께끼 15%) · 설계도 30% · 행상 설계도 금화 60
@export var artisan_chance_high: float = 0.5
@export var artisan_chance_mid: float = 0.3
@export var artisan_chance_low: float = 0.25
@export var artisan_chance_rare: float = 0.15
@export var blueprint_chance: float = 0.3
@export var peddler_blueprint_gold: int = 60
## 장신구 (C-056): 보물상자에서 나올 확률
@export var trinket_chest_chance: float = 0.25
@export var camp_heal_pct: int = 25
@export var camp_minutes: int = 60
@export var bat_scout_uses: int = 2
## 지도 능력 스위치 (C-205): false = 영주 지도 능력 5 · 모험가 지도 능력을 꺼 둠 (버튼 · 단축키 · 출발 준비 능력 줄이 안 보이고 규칙이 안 걸림). true면 예전 그대로
@export var map_abilities_on: bool = false
## 꺼진 동안 밤의 전리품 후보 · 짓기 목록에서 빠지는 것 (효과가 지도 능력 · 선제 시작에만 걸린 칙령 · 건물. 데이터는 그대로)
@export var map_ability_cards: PackedStringArray = PackedStringArray(["blood_hound", "bat_swarm", "shadow_back", "night_march"])
@export var map_ability_buildings: PackedStringArray = PackedStringArray(["bat_nest"])
## 밤에 나가서 벌어 오는 영지 피의 비율 (C-321): 전투 · 나그네 · 글 이벤트 · 숨은 자리의 피, 챙겨 간 것보다 많이 남은 지닌 피에 곱함. 1 = 다 받음 · 0 = 밤에는 안 들어옴
@export var night_blood_mult: float = 1.0 / 3.0
@export var shadow_uses: int = 2
@export var blood_return_uses: int = 1
@export var scent_uses: int = 1
## 채집 핀: 하나 골라 많이 "아이템:수|…" (C-004 임시). 방향마다 다름 (C-320), 영지 없는 자리는 gather_options
@export var gather_options: String = "wood:12|herb:4"
@export var gather_by_realm: Dictionary = {"west": "herb:6|meat:3|moon_herb:2", "east": "grain:10|gold:20|alch_oil:2",
	"south": "stone:12|faded_scripture:3|soul_ash:2", "north": "ore:5|ore_husk:3|rune_stone:2"}
## 갱도 칸 (북)에 더 나오는 것. 강철은 여기와 제련소에서만
@export var gather_ore_site: String = "steel:2|mana_ore:2"
## 보물 핀: 금화 최소~최대, 마르타가 없으면 절반 (C-004 임시)
@export var treasure_gold_min: int = 30
@export var treasure_gold_max: int = 60
@export var treasure_item: String = "whetstone"
## 보물 핀에서 강화석 1이 나올 확률 % (C-172, 마르타 없이도 · 안 나오면 지금처럼 숫돌 규칙, C-004 임시)
@export var treasure_temper_chance: int = 20
## 화약 도적을 쓰러뜨리면 화약 1이 나올 확률 % (C-172, C-004 임시)
@export var powder_drop_chance: int = 30
## 도적 야영지 「더 털기」 금고 금화 (C-004 임시)
@export var bandit_vault_gold: int = 40
## 교회 야영지와 싸우면 다음 날 의심 +N
@export var church_suspicion: int = 3

@export_group("방향 규칙 (C-097)")
## 안개: 가 본 자리에서 몇 칸까지 보이나 (서 · 짙은 숲만 west_sight_steps)
@export var sight_steps: int = 2
@export var west_sight_steps: int = 1
## 서 · 늑대 무리 (움직이는 핀): 이 날부터 (튜토리얼 밤엔 없음). 영주가 서쪽에서 움직일 때마다 한 칸씩 다가옴
@export var wolfpack_from_day: int = 4
## 동 · 눈에 띔: 큰길 칸에서 싸우면 전투마다 내일 의심 +N · 금화 ×배율
@export var road_suspicion: int = 1
@export var road_gold_mult: float = 1.5
## 남 · 아래로: 지하 묘소 한 층 내려갈수록 피 ×배율 (1층 ×1 · 2층 ×1.5 · 3층 ×2.25). 적 레벨은 자리 값 (7 · 8 · 9)
@export var depth_blood_mult: float = 1.5
## 북 · 경보: 드워프 칸 전투마다 +1, 이 값이 되면 그 밤 남은 북쪽 핀 적 +alarm_level_up · 드워프 순찰대 핀
@export var alarm_max: int = 3
@export var alarm_level_up: int = 1
@export var alarm_patrol: String = "dwarf_shield|dwarf_shield|dwarf_gunner"
## 갱도 칸 (ore) 채집: 철광석 × 배율
@export var ore_gather_mult: int = 2

@export_group("1~3일 밤 (C-098)")
## 이 날까지 (1~3일 밤) 늑대가 뒷줄을 노림 (앞줄을 뛰어넘어 물어뜯음, 동료가 쓰러질 수 있게)
@export var back_bite_until_day: int = 3
## 그 확률 (늑대가 대상을 고를 때마다)
@export var back_bite_chance: float = 0.3
## 뒷줄을 노리는 적 id ("|")
@export var back_bite_enemies: String = "wolf|wolf_alpha"

@export_group("이동")
## 영주가 한 칸 움직이는 실제 시간 (초) — 화면용. 그동안 칸 사이를 미끄러지고, 도착하면 칸이 바뀜 (C-012).
## 대각선은 ×1.41 (거리 √2). 밤 시간은 칸마다 minutes_per_tile 그대로
@export var player_step_seconds: float = 0.18
## 카메라가 보이는 영주 자리를 따라가는 늦음 (초, C-012)
@export var camera_follow_seconds: float = 0.1

## 드워프 호감 (C-099 8장, 분노와 따로, 값은 임시 C-004)
@export var favor_start: int = 20
## 드워프 교역 마을 [거래] 선물: 그 밤 모은 금화 · 강철로, 밤마다 1번
@export var favor_gift: int = 10
@export var favor_gift_gold: int = 50
@export var favor_gift_steel: int = 10
## 드워프 의뢰 (호감 30↑, 깊은 갱도, 한 번 · C-141): 정예 광물 짐승
@export var favor_quest: int = 20
@export var favor_quest_from: int = 30
@export var favor_quest_site: String = "n_b2_1"
@export var favor_quest_group: String = "ore_beast|ore_beast|ore_beast"
## 드워프 포로 돌려보내기 · 기분 70↑ 드워프 영지민 1명당 하루
@export var favor_prisoner: int = 15
@export var favor_happy_mood: int = 70
## 약탈 (보급 창고 · 마을 빼 오기 · 공방) · 정찰 들킴
@export var favor_loot: int = -30
@export var favor_scout_caught: int = -10
## 호감 30: 드워프 교역 마을에서 강철 사기 (금화 / 개, 밤마다 상한)
@export var favor_steel_at: int = 30
@export var favor_steel_price: int = 8
@export var favor_steel_max: int = 10
## 호감 60 · 100: ★5 감독 (드워프 갱도장 · 화덕장)
@export var favor_sup_steps: Array[Dictionary] = [{"at": 60, "name": "드워프 갱도장", "fit": "mine"}, {"at": 100, "name": "드워프 화덕장", "fit": "smelter"}]

## 어둠의 상인에 들르면 (C-099 9장, 한 번만)
@export var dark_visit_minutes: int = 30

@export_group("서브 퀘스트 (C-141)")
## 덫에 걸린 사냥꾼의 피를 마심: 서 분노 +
@export var side_wolf_rage: int = 15
## 광부의 지도: 몫을 줌 (강철 · 룬 돌 · 드워프 호감) / 다 가짐
@export var side_miner_give_steel: int = 8
@export var side_miner_give_rune: int = 1
@export var side_miner_favor: int = 20
@export var side_miner_keep_steel: int = 15
@export var side_miner_keep_rune: int = 3
