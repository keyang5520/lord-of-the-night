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

@export_group("적")
## 수풀: N칸 걸을 때마다 조우 확률 (2026-12-04 순찰 적을 없애며 15% → 30%, 평균 약 13칸에 한 번)
@export var brush_steps: int = 4
@export var brush_chance: float = 0.3
## 튜토리얼 밤 (act1-tutorial.md 1일 밤): 이 밤엔 수풀 무리가 파티 수보다 크지 않음 (혼자면 늑대 1, 볼크와 2). 0이면 끔
@export var tutorial_night: int = 1
## 약한 적 즉시 처치 (걷는 필드, 꺼 둠): 적 레벨이 파티 평균보다 N 이상 낮으면
@export var instant_kill_level_gap: int = 5
## 위험도 해골 (C-051 10장): 적 전투력 ÷ 파티 전투력이 이 값 이하면 해골 0 (아주 쉬움) · 1 · 2, 그 위 3. 임시 (C-004)
@export var danger_ratios: PackedFloat32Array = PackedFloat32Array([0.3, 0.6, 1.0])

@export_group("영주 능력 (field-play.md 5장)")
## 어둠 걸음: N초 동안 수풀 조우 없음 (2026-12-04, 포켓몬 벌레 퇴치 스프레이 자리), 재사용 대기, 최대 HP N%
@export var dark_walk_seconds: float = 5.0
@export var dark_walk_cooldown: float = 30.0
@export var dark_walk_hp_pct: int = 3
## 박쥐 변신: 밤 시간 +N분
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
## 보름 밤 +N분 (해 질 녘이 그만큼 이름) · 그믐 밤 −N분 (해 질 녘이 늦음)
@export var full_moon_extra_minutes: int = 120
@export var new_moon_cut_minutes: int = 120
## 늦게 나가도 밤은 이만큼은 남음 (분, C-068: 그믐 03:00 출발 같은 때)
@export var min_night_minutes: int = 60
## 핀 하나 끝낼 때 드는 시간 (분): 채집 · 피 냄새 (전투는 minutes_battle)
@export var gather_minutes: int = 20
@export var scent_map_minutes: int = 10
## 피 냄새가 드러내는 거리 (지금 자리에서 길 n칸 안, C-085)
@export var scent_steps: int = 2
## 열린 칸 전부에 핀 (C-110): 묶음 비율 (전투 · 글 이벤트 · 채집 · 보물) 보통 · 보름 (전투 −10%p) · 그믐 (보물 · 채집 +15%p). C-004 임시
@export var pin_ratio: String = "battle:40|event:25|gather:25|treasure:10"
@export var pin_ratio_full_moon: String = "battle:30|event:25|gather:25|treasure:10"
@export var pin_ratio_new_moon: String = "battle:40|event:25|gather:40|treasure:25"
## 같은 묶음이 길로 이어지는 칸 수 최대 (C-110)
@export var pin_run_max: int = 3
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
## 나그네: N일 밤부터 밤마다 이 확률로 1명
@export var traveler_from_day: int = 4
## 가짜 뱀파이어 사냥 (C-057): 시체를 꾸미는 데 쓰는 밤 시간 (분)
@export var fake_hunt_minutes: int = 60
@export var traveler_chance: float = 0.5
## 자리마다 자주 나오는 종류 (그 자리 목록의 첫 종류)에 주는 가중치 (나머지 1). C-004 임시
@export var favored_weight: int = 4
## 영주 지도 능력 횟수 (밤마다): 박쥐 변신 · 어둠 걸음 · 피 냄새. HP 비용은 dark_walk_hp_pct
## 지도 능력 비용 = 영지 피 (C-053): 박쥐 변신 · 어둠 걸음 · 피 냄새
@export var bat_blood: int = 5
@export var dark_blood: int = 5
@export var scent_blood: int = 3
## 초소에서 출전했으면 돌아와서 성으로 순간 이동하는 데 드는 분 (C-053)
@export var outpost_home_minutes: int = 30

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
## 드워프의 분노: 정찰 +5 (들키면 +15) · 창고 +15 · 마을 +20 · 공방 +25 (초소는 지도 데이터) · 60↑ 보복 · 막으면 −30
@export var rage_scout: int = 5
@export var rage_scout_caught: int = 15
@export var rage_depot: int = 15
@export var rage_abduct: int = 20
@export var rage_workshop: int = 25
@export var rage_retaliate: int = 60
@export var rage_siege_held: int = 30
## 분노 내려가기: 하루 −5 (드워프 핀을 안 건드린 밤 −10) · 초소를 잃으면 −10 · 공물 금화 50 / 철 20 → −15 · 보복은 예고 이틀 뒤 밤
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
@export var bat_uses: int = 2
@export var dark_uses: int = 2
@export var scent_uses: int = 1
## 채집 핀: 하나 골라 많이 "아이템:수|…" (C-004 임시)
@export var gather_options: String = "wood:12|herb:4|steel:4"
## 보물 핀: 금화 최소~최대, 마르타가 없으면 절반. 그믐이면 × new_moon_treasure_scale (C-004 임시)
@export var treasure_gold_min: int = 30
@export var treasure_gold_max: int = 60
@export var treasure_item: String = "whetstone"
@export var new_moon_treasure_scale: float = 1.5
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
## 드워프 마을 [거래] 선물: 그 밤 모은 금화 · 강철로, 밤마다 1번
@export var favor_gift: int = 10
@export var favor_gift_gold: int = 50
@export var favor_gift_steel: int = 10
## 드워프 의뢰 (호감 30↑, 깊은 갱도, 3일마다): 정예 광물 짐승
@export var favor_quest: int = 20
@export var favor_quest_from: int = 30
@export var favor_quest_every: int = 3
@export var favor_quest_site: String = "deep_mine"
@export var favor_quest_group: String = "ore_beast|ore_beast|ore_beast"
## 드워프 포로 돌려보내기 · 기분 70↑ 드워프 영지민 1명당 하루
@export var favor_prisoner: int = 15
@export var favor_happy_mood: int = 70
## 약탈 (보급 창고 · 마을 빼 오기 · 공방 · 드워프 초소) · 정찰 들킴
@export var favor_loot: int = -30
@export var favor_scout_caught: int = -10
## 호감 30: 드워프 마을에서 강철 사기 (금화 / 개, 밤마다 상한)
@export var favor_steel_at: int = 30
@export var favor_steel_price: int = 8
@export var favor_steel_max: int = 10
## 호감 60 · 100: ★5 감독 (드워프 갱도장 · 화덕장)
@export var favor_sup_steps: Array[Dictionary] = [{"at": 60, "name": "드워프 갱도장", "fit": "mine"}, {"at": 100, "name": "드워프 화덕장", "fit": "smelter"}]

## 어둠의 상인에 들르면 (C-099 9장, 한 번만)
@export var dark_visit_minutes: int = 30
