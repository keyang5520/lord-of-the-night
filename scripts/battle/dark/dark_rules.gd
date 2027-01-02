class_name DarkRules
extends Resource
## 새 전투 「어둠 속의 손」 규칙 값 (C-203 2장). data/battle/dark_rules.tres에서 조정한다.
## 전부 임시 값 (docs/changes/C-004). 거리는 무대 단위 (900 × 500), 시간은 초.
## 피해 공식 · 적 레벨 · 상태 값은 옛 BattleRules에서 옮겨 온 것 (단계 6에서 BattleRules를 지움).

const PATH: String = "res://data/battle/dark_rules.tres"

static var _kept: DarkRules = null


## 처음 한 번만 읽고 기억 (C-233)
static func kept() -> DarkRules:
	if _kept == null:
		_kept = load(PATH) as DarkRules if ResourceLoader.exists(PATH) else DarkRules.new()
	return _kept


@export_group("불빛 속 낚아채기")
## 피해 배율 · 쓰러뜨렸을 때 지닌 피 · 손이 돌아오는 초 (어둠 속은 snatch_cooldown) · 드러난 뒤 맞기 시작할 때까지의 초
@export var lit_snatch_power: float = 2.0
@export var lit_kill_blood: int = 2
## 빛 속에서 한 번 낚아채이고도 버틴 적은 손을 본 셈: 어둠에 한 번 들어갔다 나올 때까지 빛 속 손의 피해 배율이 이것 (강적 · 망령 · 서장은 빼고)
@export var lit_wary_power: float = 0.5
@export var lit_snatch_cooldown: float = 2.5
@export var lit_penalty_delay: float = 0.5

@export_group("스킬마다 다른 한 가지 (J-1)")
## 장막: 불이 꺼지는 순간 빛 속에 있던 적이 휘청이는 초 (강한 적은 빼고)
@export var veil_startle: float = 0.6
## 속삭임: 어둠에 닿으면 굳는 초 · 홀린 등이 남는 초 · 다음 낚아채기 배율
@export var whisper_hold: float = 1.1
@export var charm_seconds: float = 3.0
@export var charm_mult: float = 1.5
## 내던지기: 던져진 적과 부딪힌 적이 휘청이는 초
@export var tether_stagger: float = 0.8
## 피의 가호로 노림을 버티면: 때린 적이 기절하는 초
@export var parry_stun: float = 1.5
## 서약의 잔: 피를 내준 동료의 공격 +% · 초
@export var oath_fury: int = 40
@export var oath_fury_seconds: float = 6.0

## 거듭 드러나면: 한 번마다 받는 피해 +비율 · 상한 배율
@export var lit_again: float = 0.35
@export var lit_again_most: float = 2.4

## 영주 AI 「조심스러운 손」이 어둠 속에 적이 없을 때 참는 초
@export var ai_dare_after: float = 7.0

@export_group("장신구 (equipment.csv option)")
## 늑대 이빨: 묶이거나 굳은 적 피해 + · 깨진 성수병: 교회 피해 − · 송곳니 목걸이: 쓰러뜨린 뒤 손 (초) · 피 맺힌 반지: 시작 피 · 리본: 영주 회복 · 귀마개: 노림 피해 배율
@export var trinket_held: float = 0.25
@export var trinket_church: float = 0.3
@export var trinket_haste: float = 0.4
@export var trinket_blood: int = 2
@export var trinket_ribbon: float = 0.2
@export var trinket_menace: float = 0.5
## 특성 「침착함」: 노림을 받을 때 버는 초
@export var calm_seconds: float = 1.0

@export_group("노림 (DarkMenace)")
## 불빛 속 손이 노림을 늦추는 초 (한 번) · 영주가 드러난 동안 다음 노림이 다가오는 빠르기
@export var menace_lit_delay: float = 1.0
@export var menace_exposed_rate: float = 2.5
## 망령이 지닌 피를 빼앗는 양 (이보다 적게 지녔으면 안 노림) · 사제의 찬송이 낫게 하는 적 최대 HP 비율
@export var drain_blood: int = 3
## 피를 써서 헛손질하게 하면 망령의 형체가 드러나는 초 (어둠 속에서도 낚아챌 수 있음)
@export var wraith_bare: float = 4.0
@export var hymn_heal: float = 0.08
## 나오는 전투 종류 · 첫 번째까지 · 그다음 사이 · 자세를 잡는 초 · 손에 끊겼을 때 휘청이는 초
@export var menace_kinds: PackedStringArray = PackedStringArray(["night"])
@export var menace_first: float = 4.0
## 다음 노림까지: 적이 둘 이하일 때 → 다섯 이상일 때
@export var menace_every: float = 7.0
@export var menace_every_many: float = 3.5
@export var menace_seconds: float = 3.5
## 레벨이 오를수록 빨라져 8레벨에는 이만큼
@export var menace_seconds_late: float = 2.7
@export var menace_stagger: float = 1.0
## 맞으면 잃는 HP (동료 최대 HP의 비율, 적 1레벨 → 8레벨) · 피의 가호를 받는 중이면 곱함
@export var menace_hurt_low: float = 0.12
@export var menace_hurt_high: float = 0.42
@export var menace_bless_mult: float = 0.4
## 치켜든 횃불: 빛 반지름 배율 · 초
@export var kindle_mult: float = 1.6
@export var kindle_seconds: float = 8.0
## 영주 AI가 답하기까지 보는 초 (사람의 반응 시간)
@export var menace_ai_wait: float = 0.9

@export_group("무대와 시간 (2-1)")
@export var stage_width: float = 900.0
@export var stage_height: float = 500.0
## 계산 간격: 이 간격으로만 진행해서 같은 씨앗이면 같은 결과
@export var tick: float = 0.1
## 스킬 대상을 고르는 동안 시간이 흐르는 비율 (화면)
@export var aim_time_scale: float = 0.3
## 걸어 다닐 수 있는 안쪽 여백: 좌우 · 위 · 아래
@export var margin_side: float = 16.0
@export var margin_top: float = 95.0
@export var margin_bottom: float = 16.0
## 시작 자리 흔들림 (± 절반)
@export var spawn_jitter: float = 30.0
## 첫 공격까지의 흔들림: 전투 시작 때 공격 대기 = 무작위 (0 ~ 1) × 공격 간격 × N (옛 전투의 start_jitter와 같은 뜻. 0이면 모두 바로 침)
@export var attack_start_jitter: float = 1.0
## 서로 밀어내는 거리 (두 사람 사이가 이보다 가까우면 밀려남)
@export var body_gap: float = 29.0
## 맞붙은 적과 아군이 겹칠 때 아군이 비켜서는 정도 (0 ~ 1)
@export var foe_gap: float = 0.5

@export_group("빛과 어둠 (2-2)")
@export var campfire_radius: float = 150.0
@export var torch_radius: float = 95.0
## 꽂힌 횃불 (추적자가 던짐): 반지름 · 남는 초 · 떨어지는 데 걸리는 초 · 던지기 재사용
@export var flare_radius: float = 75.0
@export var flare_seconds: float = 10.0
@export var flare_delay: float = 0.7
@export var flare_cooldown: float = 4.0
## 연기 · 밤안개 (어둠 구역, 빛을 이김): 반지름 · 초
@export var smoke_radius: float = 90.0
@export var smoke_seconds: float = 8.0
## 불지기가 꺼진 모닥불을 다시 지피는 데 걸리는 초 (불지기가 없으면 다시 안 켜짐)
@export var keeper_relight_seconds: float = 8.0

@export_group("영주: 지닌 피 · 낚아채기 (2-3)")
@export var blood_max: int = 10
## 피 항아리 연구 전의 상한 (연구하면 blood_max)
@export var blood_max_first: int = 5
## 어둠 속에서 피가 있는 적을 낚아채면 영주가 되찾는 HP · 쓰러뜨리면 (임시)
@export var sip_heal: int = 3
@export var sip_heal_kill: int = 8
@export var snatch_cooldown: float = 1.5
## 낚아채기 피해 = 영주 공격력 × N (방어 무시)
@export var snatch_power: float = 2.0
## 클릭 반지름 (화면이 이 안의 가장 가까운 적을 고름)
@export var snatch_click_radius: float = 26.0
## 어둠 속에서 맞히면 + · 그 타격으로 쓰러뜨리면 (합쳐서) +
@export var snatch_gain: int = 1
@export var snatch_kill_gain: int = 2
## 불빛 안에서 낚아채면 영주가 그 자리에 드러나는 초 (C-204): 그동안 그 빛 안의 적이 영주를 한 번씩 공격 (원거리는 바로, 근접은 사거리 안일 때)
@export var lord_exposed_sec: float = 3.0
## 드러난 영주가 받는 피해 배율 (적 피해 배율 뒤에 곱함) · 드러난 동안 칠 수 있는 근접 적이 그 자리로 달려드는 걸음 배율
@export var lord_hit_mult: float = 2.2
@export var lord_rush_speed: float = 1.5
## 「욕심」 AI: 영주 HP가 이 비율 아래면 불빛 안 낚아채기를 멈춤
@export var ai_greedy_hp_ratio: float = 0.3
## 갈증 보너스: 지닌 피가 이하이면 낚아채기 피해 +. 더 낮은 단계가 우선
@export var thirst_blood_1: int = 3
@export var thirst_bonus_1: float = 0.1
@export var thirst_blood_2: int = 1
@export var thirst_bonus_2: float = 0.2
## 스킬을 안 낀 채 들어왔을 때의 시작 스킬 (3-1 「시작 2」)
@export var start_skills: PackedStringArray = PackedStringArray(["dh_veil", "dh_bless"])

@export_group("영주 스킬 효과 (3-1. 지닌 피 값 · 재사용은 skills.csv)")
## 박쥐 장막: 든 횃불이 꺼져 있는 초 (모닥불은 불지기 규칙)
@export var veil_seconds: float = 6.0
## 속삭임: 걸어 나오는 초 · 걸음 배율
@export var whisper_seconds: float = 4.0
@export var whisper_speed_mult: float = 1.2
## 피의 가호: 동료 전원 HP + · 초 · 그동안 공격 간격 −비율
@export var bless_heal: int = 60
@export var bless_seconds: float = 5.0
@export var bless_interval_cut: float = 0.3

@export_group("동료 ★3 갈래 10 (4-2, 전부 임시 값)")
## 하겐 가 「길들인 이빨」: 발 묶임 초 · 어둠 쪽으로 끌어오는 거리 / 나 「터지는 덫」: 던지는 거리 · 피해 (공격력 ×) · 주변 기절 수 · 반지름 · 초
@export var trap_tame_root: float = 6.0
@export var trap_tame_pull: float = 40.0
@export var trap_throw: float = 220.0
@export var trap_blast_power: float = 2.0
@export var trap_blast_count: int = 2
@export var trap_blast_radius: float = 70.0
@export var trap_blast_stun: float = 1.0
## 브란 가 「등을 맡긴다」: 어둠에 들어서는 순간 굳는 초 / 나 「칼값」: 불빛 안 공격 +
@export var pull_back_freeze: float = 1.0
@export var pull_price_attack: float = 0.3
## 세라 가 「젖은 화살」: 모닥불이 꺼져 있는 초 / 나 「정확한 셈」: 취약 초 · %
@export var wet_arrow_seconds: float = 4.0
@export var count_vulnerable_seconds: float = 10.0
@export var count_vulnerable_pct: int = 30
## 카스 가 「남의 목」: 어둠 쪽으로 끌고 오는 거리 / 나 「빚 독촉」: 피해 (공격력 ×) · 사람 적이면 금화 +
@export var grab_drag: float = 90.0
@export var grab_debt_power: float = 2.0
@export var grab_debt_gold: int = 5
## 엘린 가 「잠드는 향」: 연기 안의 적 걸음 · 공격 간격 − / 나 「살아 계시죠」: 일으킬 때 HP 비율
@export var incense_slow: float = 0.3
@export var aid_revive_ratio: float = 0.3

@export_group("남 · 북의 빛과 적 · 강한 몹 (단계 4, 전부 임시 값)")
## 성광 반지름 (사제 light_radius가 비었을 때) · 맞으면 기도가 끊기는 초
@export var holy_radius: float = 120.0
@export var pray_break_seconds: float = 4.0
## 탐조등: 길이 · 각 (도) · 한 바퀴 초
@export var search_length: float = 380.0
@export var search_angle: float = 30.0
@export var search_turn: float = 12.0
## 심판관 성광탄: 대기 · 반지름 · 초
@export var judge_cooldown: float = 12.0
@export var judge_radius: float = 120.0
@export var judge_seconds: float = 6.0
## 은 수도사를 낚아채면 잃는 지닌 피 · 방패 (안 싸우는 중) · 석상의 낚아채기 피해 × · 방패가 「싸우는 중」으로 치는 초 · 박쥐가 불빛 안에서 공격 ×
@export var silver_burn: int = 1
@export var shield_snatch_mult: float = 0.6
@export var shield_engage_seconds: float = 3.0
@export var golem_snatch_mult: float = 0.5
@export var bat_lit_attack: float = 0.5
## 강한 몹의 큰 기술 (2-5): 대기 초 · 예고 초 (강한 몹 / 역할만 대장) · 피해 (공격력 ×) · 닿는 여유 거리
@export var boss_cast_every: float = 10.0
@export var boss_cast_seconds: float = 2.5
@export var boss_cast_seconds_small: float = 2.0
@export var boss_cast_power: float = 2.5
@export var boss_cast_reach: float = 30.0
## 적의 고유 기술 (FoeArts, enemies.csv art 칸). 강적은 위의 대기 · 예고 초를 그대로 쓰고 공통 큰 기술 대신 나감.
## power = 동료 피해 (공격력 ×) · lord = 영주 피해 (×, 방어력 빼고) · seconds · every = 정예와 보통 적의 예고 · 대기 초 · 나머지는 모양의 크기
@export var foe_arts: Dictionary = {
	"moon_howl": {"power": 2.2, "lord": 1.3, "width": 48.0, "step": 0.45},
	"fire_rain": {"power": 1.7, "lord": 1.0, "radius": 44.0, "step": 0.18, "glow": 1.2},
	"gold_burst": {"power": 2.0, "lord": 1.2, "radius": 95.0},
	"lamp_sweep": {"power": 1.5, "lord": 1.0, "width": 60.0, "sweep": 2.4, "pieces": 8},
	"pounce": {"power": 1.2, "lord": 1.0, "width": 44.0, "reach": 260.0, "past": 40.0, "seconds": 1.6, "every": 10.0},
	"silver_cross": {"power": 1.3, "lord": 1.0, "size": 120.0, "width": 44.0, "seconds": 2.0, "every": 10.0},
	"quake": {"power": 1.3, "lord": 1.0, "radius": 90.0, "seconds": 2.0, "every": 10.0},
	"aimed_shot": {"power": 1.2, "lord": 1.0, "width": 16.0, "past": 60.0, "seconds": 1.5, "every": 11.0},
	"mend": {"heal": 0.08, "below": 0.7, "seconds": 2.0, "every": 14.0},
}
## 고유 기술 하나에 맞는 한도 (최대 HP의 비율): 동료 · 영주
@export var art_ally_cap: float = 0.35
@export var art_lord_cap: float = 0.25
## 강한 몹 전투의 적 배율 (새 전투의 enemy_hp_mult · enemy_damage_mult에 곱함): 경계 강적 (5칸) · 문지기 (17칸) · 핵심부 결전
@export var strong_hp_mult: float = 0.3
@export var strong_atk_mult: float = 0.6
@export var gate_hp_mult: float = 0.25
@export var gate_atk_mult: float = 0.5
## 자리마다 따로 정한 배율 [HP, 공격력] (밤 지도 자리 id → 배율). 없는 자리는 위의 strong_* · gate_* 값
@export var strong_site_mult: Dictionary = {}
## 밤의 보통 전투 (스위치 종류 night)에서만 곱하는 적별 배율 [HP, 공격력] (적 id → 배율). 강한 몹 · 결전 · 방어전 · 서장에는 안 걸림
@export var night_unit_mult: Dictionary = {}
## 초반 자리의 적 세기 (C-266): 성에서 몇 칸 (near_k) → [가장 약하게, 가장 세게, 맞서는 동료 수]. 무리의 전투력 (BattlePower)이 이 사이에 들게 HP · 공격력을 같이 곱함.
## 1 ~ 4칸 = 2일 밤 영주 2레벨 + 하겐 1레벨 (전투력 약 101), 5 ~ 7칸 = 3 ~ 5일 밤 동료 2 ~ 3명 (182 ~ 230)에게 해골 1 ~ 2
@export var early_power: Dictionary = {}
## 보통 밤 전투의 세기 곡선: [적 레벨이 이 이하, HP 배율, 공격력 배율] 앞에서부터. 강적 · 구출 · 서장 · 결전은 빼고.
## HP로 늘리지 않고 공격으로 올림: 밤이 깊을수록 스킬로 답하지 않은 대가가 커짐
@export var night_ease: Array = [[2, 0.65, 0.6], [3, 0.85, 1.8], [4, 1.0, 1.5], [5, 1.0, 1.25], [99, 1.0, 1.12]]
## 동료가 셋을 넘을 때 하나마다 더해지는 적 HP · 공격력 (밤 전투 · 강적)
@export var crowd_mult: Array[float] = [0.2, 0.25]
## 보통 밤 전투에 함께 나오는 잔챙이 수 · 무리가 이보다 커지지는 않게. 늘어난 만큼 하나하나는 약해짐 (무리 전체의 세기는 그대로). 전리품은 피만 (임시)
@export var swarm_add: int = 2
@export var swarm_most: int = 7
## 1막 중반 (이 날 밤부터)과 성 앞 방어: 잔챙이를 무리 수만큼 더해 적을 두 배로 (사용자 2027-01-02) · 그때의 가장 큰 무리
@export var swarm_mid_day: int = 6
@export var swarm_mid_most: int = 10
## 두 배로 늘린 무리의 한 명: HP는 수만큼 나누고, 공격력은 수의 이 제곱만큼만 나눔 (방어력에 깎이는 몫이 있어 똑같이 나누면 오히려 덜 아픔)
@export var crowd_atk_exp: float = 0.6
## 무리에 평범한 졸개가 없을 때 대신 오는 적 (세력 → 적 id). 불빛 · 덫 같은 특별한 재주는 늘리지 않음
@export var swarm_filler: Dictionary = {"empire": "bandit_raider", "hunter": "silver_monk", "church": "silver_monk", "dwarf": "dwarf_shield", "undead": "ruin_skeleton", "bandit": "bandit", "beast": "wolf", "werewolf": "wolf"}
## 밤마다 둘인 이름 붙은 옆길 (SidePathTable): 위에 더 곱함 [HP, 공격력]. 해골은 적어도 하나
@export var lane_mult: Array = [1.1, 1.35]
## 2일 밤, 송곳니를 이긴 뒤 열리는 옆길 두 전투의 범위 (C-269, early_power와 같은 꼴)
@export var side_path_power: Array = [59.6, 62.9, 1]
## early_power가 걸리는 핀 종류 (남작군 · 포위 · 되찾기 · 현상수배처럼 나중에 오는 무리는 뺌)
@export var early_kinds: PackedStringArray = PackedStringArray(["beast", "church", "patrol", "bandit", "ruin", "elite", "clue", "convoy", "caravan", "wolfpack", "twig_small", "twig_good", "twig_great"])
@export var finale_hp_mult: float = 0.5
@export var finale_atk_mult: float = 0.6
## 핵심부 결전 (연속 3)의 무대 틀 (판마다 어둠이 좁아짐)
@export var finale_stages: PackedStringArray = PackedStringArray(["finale_1", "finale_2", "finale_3"])

@export_group("성 앞 방어 · 낮 전투 (단계 5, 전부 임시 값)")
## 웨이브 사이 숨 고르기 초 · 문에 닿으면 못 막는 적 수 · 문에 닿는 거리 · 이 거리 안에 동료가 있으면 문 대신 그 동료와 싸움
@export var wave_rest: float = 5.0
## 웨이브를 하나 막을 때마다 서 있는 동료와 영주가 되찾는 HP 비율 (임시)
@export var wave_heal: float = 0.12
@export var door_limit: int = 3
## 웨이브 사이에 동료가 돌아와 서는 줄 (무대 폭의 비율)
@export var guard_line: float = 0.6
## 문에 닿은 적이 문을 부수는 초 · 튼튼한 성문이 더해 주는 초
@export var door_seconds: float = 12.0
@export var door_seconds_gate: float = 4.0
@export var door_reach: float = 26.0
@export var defense_aggro: float = 170.0
## 함정 준비: 웨이브마다 깔리는 덫 수 / 예비 칸이 들어오는 초
@export var defense_traps: int = 2
@export var reserve_delay: float = 2.0
## 성 앞 방어의 적 배율 [HP, 공격력] (새 전투의 enemy_hp_mult · enemy_damage_mult에 곱함)
@export var crusade_hp_mult: float = 1.0
@export var crusade_atk_mult: float = 1.0
## 반격 방어전 (C-119)만의 적 배율 [HP, 공격력]. 교단의 진격은 위의 crusade_* 값
@export var counter_hp_mult: float = 1.0
@export var counter_atk_mult: float = 1.0

@export_group("서장 전투 4 (6-1, 전부 임시 값)")
## 서장 밤 자리 → 무대 틀 · 적 배율 [HP, 공격력] (새 전투의 enemy_hp_mult · enemy_damage_mult에 곱함. 「낚아채기만」으로 이기게 맞춤)
@export var prologue_stages: Dictionary = {"w_t1": "pro_wolves", "w_t2": "pro_alpha", "w_t3": "pro_wolves", "w_t4": "pro_bram", "w_t5": "pro_fang"}
@export var prologue_mult: Dictionary = {"w_t1": [0.3, 0.6], "w_t2": [0.3, 0.6], "w_t3": [0.4, 0.5], "w_t4": [0.4, 0.5], "w_t5": [1.2, 0.7]}
## 서장 밤에 챙긴 채 시작하는 지닌 피 · 몰린 사냥꾼의 하겐이 먼저 물린 HP 비율
@export var prologue_carry: int = 3
@export var prologue_bram_bite: float = 0.3
## 몰린 하겐이 서는 곳: 모닥불 반지름 × 이만큼 왼쪽. 새 이야기는 불빛 가장자리 밖에서 안 움직이고 쏨 — 영주에게 낚아채기밖에 없으니, 늑대가 하겐을 따라 어둠으로 나와야 함
@export var prologue_bram_corner: float = 0.5
@export var oath_bram_corner: float = 1.25
## 안내 문장 (전투 화면 위 한 줄, 전부 임시): 안내 번호 → 글
@export var prologue_lines: Dictionary = {"act2_leash": "그레이: 「그림자를 밟아. 이렇게.」 그림자 목줄 ({a2_leash}번)을 누르고, 묶을 적을 클릭하세요.","tutorial_1_wait": "금색 고리의 늑대를 클릭하세요. 영주의 손이 어둠 속에서 낚아채요.", "tutorial_1": "어둠 속의 적을 클릭하면 낚아채요. 1.5초마다 한 번 · 낚아챌 때마다 지닌 피가 차요.", "tutorial_2": "불빛 속의 적은 두 배로 아프게 낚아채지만, 드러나 맞아요. 불 밖으로 나올 때를 기다려도 돼요.", "tutorial_3": "동료는 알아서 싸워요. 새로 얻은 속삭임 ({dh_whisper}번)으로 불 곁의 늑대를 어둠으로 꾀어내고, 박쥐 장막 ({dh_veil}번)으로 불을 잠깐 끌 수 있어요.", "tutorial_4": "달빛 아래는 불빛과 같아요. 구름 그림자가 지날 때 낚아채세요. 하겐이 다치면 피의 가호 ({dh_bless}번)로 북돋아 주세요."}
## 새 이야기 (C-228): 같은 전투에서 위 글 대신 나오는 안내 (임시 · 미확정)
@export var oath_lines: Dictionary = {"tutorial_4": "달빛 아래는 불빛과 같아요. 구름 그림자가 놈을 덮을 때 낚아채세요.", "tutorial_4_wait": "구름이 걷혀 숨을 곳이 없어요. 화면을 누르거나 6번을 눌러 본모습을 드러내세요.", "tutorial_4_form": "지금은 달빛도 아가씨를 막지 못해요. 마음껏 낚아채세요!", "tutorial_6": "길목의 늑대 넷이에요. 어둠 속에 둘 이상 모이면 한 획 ({dh_stroke}번)으로 함께 베세요."}
## 기존 새 게임의 서장 (C-263): 안내 문장에 나온 스킬만 칸이 보임 (없는 번호 = 모두). 피의 가호는 전투 4에서 소개
@export var prologue_skills_shown: Dictionary = {3: ["dh_veil", "dh_whisper"]}
## 새 이야기: 첫 본모습을 안 쓰고 버티면 구름이 돌아올 때까지의 초 (임시 값, C-004)
@export var bare_moon_seconds: float = 12.0
## 새 이야기: 잿빛 송곳니를 이긴 뒤의 글 (임시 · 미확정)
@export var oath_fang_after: PackedStringArray = PackedStringArray(["하겐: 「…그게, 진짜 모습이오?」", "미라벨: 「무서우면 도망가도 된다.」", "하겐: 「혼자 두지 않겠다고 한 건 아가씨요.」"])
## 몰린 사냥꾼: 전투 앞 · 이긴 뒤의 글 (하겐 = 첫 목격자 → 밤의 서약. 대사는 임시 · 미확정)
@export var prologue_bram_before: PackedStringArray = PackedStringArray(["모닥불 곁, 사냥꾼 하나가 늑대 셋에 몰려 있다.", "하겐: 「…젠장, 화살이 모자라.」"])
@export var prologue_bram_after: PackedStringArray = PackedStringArray(["불빛 속에서 하겐은 그 손을 똑똑히 보았다. 활이 천천히 올라온다.", "하겐: 「…방금 그거, 사람 손이 아니었소.」", "하겐: 「…늑대보다는 낫겠지. 잘 곳만 주면 활은 영주님 거요. 본 건 밤에 묻겠소.」", "🩸 하겐: 밤의 서약"])

@export_group("이름 부르기 (C-223): 동료 카드를 눌러 그 동료의 재주를 바로")
## 전투마다 (방어전은 웨이브마다) 부를 수 있는 횟수. 0 = 끔
@export var calls_per_battle: int = 1
## 동료가 이 수를 넘으면 한 명마다 한 번 더 부름 (넷 = 2번, 다섯 = 3번. 같은 동료는 한 번만)
@export var calls_crowd: int = 3
## 카드가 반짝이는 때 (부를 만한 순간): 동료 HP가 이 비율 아래면 위급 · 재주 대기가 이 초보다 많이 남았을 때만 (곧 스스로 쓸 재주는 안 알림)
@export var call_hint_hp: float = 0.4
@export var call_hint_wait: float = 2.0
## 브란 · 세라: 어둠 속에 낚아챌 적이 이 초 넘게 하나도 없을 때부터 (전투 첫머리와 잠깐 스치는 때는 안 알림)
@export var call_hint_no_prey: float = 3.0
## 부르면 무대에 뜨는 한마디 (대사는 임시 · 미확정): 이름 있는 동료 id → 글
@export var call_lines: Dictionary = {"h_bram": "덫은 늘 하나 더 있소.", "h_brann": "불렀나. 칼값은 하지.", "h_sera": "셌어요. 하나.", "h_kas": "빚은 목으로 갚지.", "h_elin": "살아 계시죠?"}

@export_group("영주에게 덤빔 (C-204 덧붙임, 임시 값)")
## 동료가 다 쓰러진 뒤 · 마지막 사람 적이 영주를 칠 때: 피해 배율 (드러나 맞는 lord_hit_mult와 따로) · 치는 간격 배율 (제 박자 ×)
@export var lord_hunt_hit_mult: float = 1.0
@export var lord_hunt_interval_mult: float = 1.0
## 동료가 서 있는 동안, 동료보다 가까운 영주를 칠 때의 피해 배율 (C-306)
@export var lord_near_hit_mult: float = 0.6
## 처음부터 영주 혼자인 전투 (먼저 공격): 적이 이 초 뒤 영주를 알아채고 달려듦 (동료가 있으면 unnoticed_seconds · 선제 · 기습은 그대로)
@export var solo_unnoticed: float = 1.5
## 영주가 무대를 걸어 다니는 전투 (5인 테스트 전투): 낚아챈 자리에 서 있는 초 · 돌아가는 걸음 · 동료들 가운데에서 뒤로 떨어진 거리
@export var lord_stay_sec: float = 1.0
## 새 이야기에서 영주가 처음부터 무대에 보이고 걸어 다니는 전투 종류 (C-306). C-308에서 비움: 영주는 어둠 속에 숨어 안 보이고, 불빛에서 낚아채 드러났을 때만 맞음
@export var lord_shown_kinds: PackedStringArray = PackedStringArray()
@export var lord_walk_speed: float = 130.0
@export var lord_home_gap: float = 85.0

@export_group("영주 스킬 15 (3-1, 전부 임시 값. 지닌 피 값 · 재사용은 skills.csv)")
## 달 가리기: 반지름 · 초 (밤안개는 연기 값 smoke_radius · smoke_seconds)
@export var eclipse_radius: float = 120.0
@export var eclipse_seconds: float = 6.0
## 불씨 삼키기: 든 횃불이 꺼져 있는 초 · 지닌 피 + · 찍은 자리에서 횃불까지 닿는 거리
@export var snuff_seconds: float = 8.0
@export var snuff_blood: int = 1
@export var snuff_reach: float = 46.0
## 꼭두각시: 조종 초 · 정예가 걸릴 확률 · 같은 적 내성 초
@export var puppet_seconds: float = 5.0
@export var puppet_elite_chance: float = 0.5
@export var puppet_resist: float = 15.0
## 내던지기 (엘린, 임시): 가장 멀리 날아가는 거리 · 당긴 거리 1에 날아가는 거리 · 이만큼은 당겨야 던짐 · 지나가며 부딪히는 폭 · 나는 빠르기 · 당기는 동안 시간 비율. 휘청임은 tether_stagger
## throw_power: 부딪힐 때마다 부딪힌 적과 던져진 적이 받는 피해 (영주 공격력 ×, 방어력 무시. 낚아채기는 snatch_power)
@export var throw_power: float = 2.0
## 피안개 (세라, 임시): 안에 있는 적이 N초마다 받는 피해 (영주 공격력 ×, 방어력 무시) · 그 간격. 크기와 길이는 밤안개와 같음 (smoke_*)
@export var fog_power: float = 0.75
@export var fog_interval: float = 1.0
## 내던져져 피안개 안에 떨어진 적이 그 안개에서 받는 피해 배율
@export var fog_thrown_mult: float = 2.0
@export var throw_length: float = 320.0
@export var throw_gain: float = 3.2
@export var throw_min_pull: float = 18.0
@export var throw_width: float = 38.0
@export var throw_speed: float = 620.0
@export var throw_time_scale: float = 0.15
## 사냥 순서 (2막 시험판, 임시. 피의 표식을 바꿈): 몇 번째 손인가에 따른 피해 배율 (수 = 찍을 수 있는 적) · 다 찍고 첫 손까지 초 · 손과 손 사이 초
@export var order_mults: PackedFloat32Array = PackedFloat32Array([1.0, 1.5, 2.0])
@export var order_delay: float = 0.4
@export var order_gap: float = 0.3
## 실 끌기 (2막 시험판, 임시. 꼭두각시를 바꿈): 끌고 다니는 초 · 끌려오는 빠르기 · 끄는 동안 시간 비율. 같은 적 내성은 puppet_resist
@export var string_seconds: float = 3.0
@export var string_speed: float = 220.0
@export var string_time_scale: float = 0.5
## 그림자 목줄 (시험판, 임시. 불씨 삼키기 자리): 지닌 피 · 재사용 · 묶여 있는 초 · 줄 길이 · 묶인 자리에 생기는 어둠의 반지름
@export var leash_cost: int = 2
@export var leash_cd: float = 8.0
@export var leash_seconds: float = 6.0
@export var leash_length: float = 110.0
## 묶인 적이 달아나는 걸음 배율: 놀라 더 세게 버둥거려서 줄이 자주 튕김 (달아나는 걸음이 느려진 뒤 더함)
@export var leash_panic: float = 2.0
@export var leash_dark: float = 48.0
## 검은 울타리 (시험판, 임시. 서약의 잔 자리): 지닌 피 · 재사용 · 서 있는 초 · 최대 / 최소 길이 · 막는 두께 · 둘레 어둠의 반지름
@export var wall_cost: int = 3
@export var wall_cd: float = 12.0
@export var wall_seconds: float = 5.0
@export var wall_length: float = 260.0
@export var wall_least: float = 40.0
@export var wall_thick: float = 12.0
@export var wall_dark: float = 38.0
## 한 획: 최대 길이 · 선에서 벨 수 있는 거리 · 낚아채기 피해 × · 긋는 동안 시간 비율 (화면) · 2명 이상 벨 때 한 명마다 지닌 피 +
@export var stroke_length: float = 340.0
@export var stroke_width: float = 20.0
@export var stroke_power: float = 1.5
@export var stroke_time_scale: float = 0.15
@export var stroke_multi_blood: int = 1
## 피의 표식: 적 수 · 초 · 한 획 · 낚아채기 피해 × · 어둠에 들어서는 순간 굳는 초
@export var mark_count: int = 3
@export var mark_seconds: float = 10.0
@export var mark_mult: float = 2.0
@export var mark_freeze: float = 0.5
## 붉은 자국: 지속 초 · 남는 어둠의 폭 · 어둠이 남는 초
@export var trail_seconds: float = 8.0
@export var trail_width: float = 60.0
@export var trail_life: float = 4.0
## 남김없이: 낚아채기 피해 × · 얻는 피 ×
@export var fang_power: float = 2.5
@export var fang_gain_mult: int = 2
## 돌아보지 마: 달아나는 적이 굳는 초 (그동안 어둠 속으로 침)
@export var dread_seconds: float = 3.0
## 붉은 밤: 초 · 동료 공격 +비율 · 그동안 낚아채기 재사용
@export var frenzy_seconds: float = 6.0
@export var frenzy_attack: float = 0.3
@export var frenzy_snatch_cd: float = 1.0
## 서약의 잔: 동료의 지금 HP에서 받는 비율 (이 비율 아래인 동료에게는 못 씀) · 지닌 피 +
@export var oath_hp_ratio: float = 0.3
@export var oath_blood: int = 3

@export_group("변형한 스킬 (강적의 심장, 모두 임시). 이름 · 설명은 data/text/skill_forms.json")
## 두 획: 되돌아오는 둘째 획의 피해 배율
@export var form_back: float = 0.6
@export var form_reach: float = 240.0
## 박쥐 떼 · 월식의 표식 초 · 붉은 낙인의 초 비율 · 미로 안개가 굳히는 초 · 모두 멈춰가 불빛 안의 적을 굳히는 초
@export var form_mark: float = 5.0
@export var form_mark_all: float = 0.5
@export var form_mist: float = 1.0
@export var form_dread: float = 1.5
## 피의 방패: 최대 HP의 비율까지 · 도는 잔: 한 사람이 내는 HP 비율 · 공격 + · 피 발자국: 적 수 · 두 입: 둘째 적의 피해 비율 · 긴 밤: 쓰러질 때마다 + 초 · 모두 합쳐 이만큼까지
@export var form_shield: float = 0.2
@export var form_oath_hp: float = 0.1
@export var form_oath_fury: int = 20
@export var form_trail: int = 3
@export var form_fang: float = 0.5
@export var form_frenzy: float = 1.0
@export var form_frenzy_most: float = 6.0

@export_group("갈증 게이지 · 본모습 (2-3) · 성장 (8-7)")
## 갈증 게이지가 가득인 값 (스킬에 쓴 지닌 피 + 낚아채기로 얻은 지닌 피) · 본모습 초 · 그동안 낚아채기 재사용 · 끝난 뒤 스킬 지닌 피 값 +
@export var thirst_full: float = 40.0
@export var true_form_seconds: float = 8.0
@export var true_form_snatch_cd: float = 0.75
@export var true_form_cost_up: int = 1
## 본모습이 될 때 · 풀릴 때 적이 밀려나는 거리 (영주에게서) · 한 번에 가장 멀리 (120을 넘으면 화면에서 순간 이동으로 보임) · 풀릴 때 밀려난 적이 굳는 초 (풀림 그림 1.4초를 안 가리게)
@export var form_push: float = 150.0
@export var form_push_most: float = 115.0
@export var form_push_hold: float = 1.4
## 영주 레벨업마다 고르는 스킬 후보 수 · 1막 레벨 상한 (목표 10 · 고비 4 · 7 · 10)
@export var lord_offer_size: int = 3
## 낚아채기 강화 (C-308, 새 이야기의 레벨업): 재사용 ×(한 번마다) · 피해 +(한 번마다) · 쓰러뜨릴 때 지닌 피 + (한 번만)
@export var snatch_up_cd: float = 0.88
@export var snatch_up_pow: float = 0.15
@export var snatch_up_blood: int = 1
## 새 이야기 (C-228): 영주가 스킬을 고르는 레벨. 다른 레벨은 HP와 공격력만 오름 (12 = 시작 2 + 서약 5 + 고르기 5)
@export var lord_pick_levels: PackedInt32Array = PackedInt32Array([2, 4, 6, 8, 10])
@export var level_cap: int = 12
## 영주가 이 레벨이면 스킬 재사용 − (8-7: 12레벨 −10%)
@export var lord_cd_level: int = 12
@export var lord_cd_cut: float = 0.1
## 영주가 배울 수 있는 스킬 15 (3-1 표 순서). 시작 = start_skills · 서장 = prologue_skill · 나머지는 레벨업 3개 중 1개
@export var lord_skill_ids: PackedStringArray = PackedStringArray(["dh_veil", "dh_mist", "dh_eclipse", "dh_snuff", "dh_whisper", "dh_puppet", "dh_tether", "dh_stroke", "dh_mark", "dh_trail", "dh_fang", "dh_bless", "dh_dread", "dh_frenzy", "dh_oath"])

@export_group("동료 · 적의 걸음과 사거리 (2-4. 유닛 데이터의 speed · range가 0일 때)")
@export var ally_speed_melee: float = 60.0
@export var ally_speed_ranged: float = 50.0
@export var enemy_speed_melee: float = 80.0
@export var enemy_speed_ranged: float = 60.0
@export var range_melee: float = 30.0
@export var range_ranged: float = 220.0

@export_group("적 역할 (2-5)")
## 시작 (먼저 공격, 2-8): 적이 이 초 동안 동료를 못 알아챔 (맞으면 그 적은 바로 알아챔)
@export var unnoticed_seconds: float = 5.0
## 빛잡이: 따라다니는 싸움꾼 뒤 거리
@export var torch_follow_distance: float = 40.0
## 불지기: 제 빛의 가장자리에서 이만큼 안쪽까지만 움직임
@export var keeper_margin: float = 40.0
## 적이 멀뚱히 서 있지 않게 (C-263): 근접 불지기가 불을 두고 나오는 동료 거리 · 불지기가 닿지 않는 상대를 바라보는 초 · 빛잡이가 횃불을 든 채 덤비는 거리 · 옆의 적이 맞으면 같이 알아채는 거리
@export var keeper_engage: float = 150.0
@export var keeper_patience: float = 3.0
@export var torch_engage: float = 90.0
@export var alert_radius: float = 120.0
## 대장: 싸울 부하가 이 수 이하로 남거나 · 동료가 이 거리 안에 오거나 · 맞으면 나옴
@export var boss_minions_left: int = 1
@export var boss_engage_distance: float = 150.0
## 추적자: 들어오는 시각 · 걸음
@export var tracker_enter_time: float = 8.0
@export var tracker_speed: float = 70.0

@export_group("목격자 (2-6)")
## 굳음 초 → 걸음 배율로 달아남 · 달아나는 중 받는 피해 × · 빠져나가면 의심 + (한 전투 최대)
@export var witness_freeze: float = 0.7
## 칙령 칭호 (EdictSet.BONUS): 피 3장 어둠 속에서 쓰러뜨린 뒤 손 재사용 (초) · 그림자 3장 본 사람이 더 굳는 초 · 군림 3장 약화된 적 낚아채기 피해 +
@export var edict_blood3_snatch_cd: float = 0.3
@export var edict_shadow3_freeze: float = 1.5
@export var edict_dominion3_snatch: float = 0.15
@export var flee_speed_mult: float = 0.4
@export var flee_damage_mult: float = 1.5
@export var witness_suspicion: int = 4
@export var witness_suspicion_max: int = 8
## 짐승은 목격 대신 울음: 불빛 안에서 낚아챈 자리의 이 거리 안에 짐승이 있으면 짐승 무리 공격 +% · 초
@export var howl_radius: float = 120.0
@export var howl_attack: int = 15
@export var howl_seconds: float = 6.0

@export_group("피해와 상태 (2-7, 옛 BattleRules에서)")
@export var min_damage_ratio: float = 0.2
@export var damage_variance: float = 0.35
@export var crit_chance: float = 0.12
@export var crit_multiplier: float = 1.5
@export var weakness_multiplier: float = 1.5
## 적 배율 (9장: 새 전투에서 다시 맞춤. HP ×1.2 · 피해 ×1.0에서 시작)
@export var enemy_hp_mult: float = 5.0
## 적에게 주는 피해는 모두 × deal_mult (동료 · 영주 · 덫 · 던지기 · 안개). 받는 피해는 enemy_damage_mult (0.45 → 0.585 → 0.76, 1.3배씩 두 번, 사용자 2027-01-02)
@export var deal_mult: float = 2.0
@export var enemy_damage_mult: float = 0.76
@export var enemy_hp_per_level: float = 0.15
@export var enemy_atk_per_level: float = 0.10
@export var enemy_exp_per_level: float = 0.1
## 출혈: N초마다 최대 HP의 비율 (방어력 무시) · 약화: 공격력 ×
@export var bleed_hp_ratio: float = 0.03
@export var bleed_interval: float = 3.0
@export var weaken_attack_multiplier: float = 0.75

@export_group("끝 · 새벽빛 (2-9 · 2-10)")
## 전투 N초부터 초당 M으로 번짐. 밤 시계 04:00 뒤 · 05:00 뒤면 더 일찍 (단계 2에서 밤 시계를 받음)
@export var dawn_from: float = 45.0
@export var dawn_speed: float = 12.0
@export var dawn_from_4: float = 30.0
@export var dawn_from_5: float = 15.0


## 새벽빛이 번지기 시작하는 전투 시각. night_hour = 밤 시계 (자정 뒤 시각, 4.5 = 04:30. 모르면 음수)
func dawn_from_at(night_hour: float) -> float:
	if night_hour >= 5.0 and night_hour < 12.0:
		return dawn_from_5
	if night_hour >= 4.0 and night_hour < 12.0:
		return dawn_from_4
	return dawn_from

## 빛에 밀려남 (철수): 밤 시간 +분
@export var retreat_minutes: int = 60
## 뒤탈 없는 사냥 (빠져나간 적 0 · 쓰러진 동료 0으로 승리): 그 전투 피 보상 +비율
@export var clean_blood_bonus: float = 0.15

@export_group("영주 AI 「조심스러운 손」 (2-11)")
## AI가 손을 쓸지 보는 간격 (초)
@export var ai_interval: float = 0.3
## 동료 HP 합이 이 비율 아래면 피의 가호 · 서 있는 동료 한 명이 이 비율 아래로 떨어져도 (한 명이 쓰러지기 직전)
@export var ai_bless_hp_ratio: float = 0.4
@export var ai_bless_one_ratio: float = 0.5
## 「지닌 피가 넉넉하면」: 박쥐 장막 · 속삭임을 쓰고도 이만큼은 남을 때만
@export var ai_spare_blood: int = 3

@export_group("동료 재주 (4-2). 값 둘은 ★1 · ★2")
## 누가 어떤 재주를 쓰나: 이름 있는 동료 (hunters.csv id) 먼저, 없으면 직업. 단계 3에서 hunters.csv `role` 열로 옮김
@export var role_by_named: Dictionary = {"h_bram": "trap", "h_brann": "pull", "h_sera": "torch_shot", "h_kas": "grab", "h_elin": "aid", "h_grey": "howl", "h_rowan": "drum", "h_hargan": "shade"}
@export var role_by_job: Dictionary = {"warrior": "pull", "archer": "trap", "assassin": "grab", "healer": "aid"}
## 재주 대기는 전투 시작 때 이 비율만큼 남은 채 (특성 「질풍」이면 0)
@export var talent_start_ratio: float = 0.5
## 덫 놓기 (하겐): 전투에 놓는 수 · 발 묶임 초 · 대기 · 자기 앞 거리 · 밟는 반지름
@export var trap_count: PackedInt32Array = PackedInt32Array([2, 3])
@export var trap_root: PackedFloat32Array = PackedFloat32Array([3.0, 4.0])
@export var trap_cooldown: float = 10.0
@export var trap_distance: float = 80.0
@export var trap_radius: float = 34.0
## 덫을 밟은 적 (C-263): 놓은 동료 공격력 × 이 값의 피해 (방어 무시) · 기절 초
@export var trap_power: float = 1.5
@export var trap_stun: float = 1.5
## 끌어내기 (브란): 도발하는 불빛 안의 적 수 · 초 · 그동안 받는 피해 −비율 · 대기 · 닿는 거리
@export var pull_count: PackedInt32Array = PackedInt32Array([2, 3])
@export var pull_seconds: float = 6.0
@export var pull_cut: PackedFloat32Array = PackedFloat32Array([0.3, 0.4])
@export var pull_cooldown: float = 14.0
@export var pull_reach: float = 320.0
## 횃불 쏘기 (세라): 든 횃불이 꺼져 있는 초 · 날아오는 추적자의 횃불을 떨굴 확률 · 대기
@export var torch_shot_seconds: float = 8.0
@export var torch_shot_flare_chance: float = 0.5
@export var torch_shot_cooldown: float = 9.0
## 붙잡기 (카스): 달아나는 적에게 붙는 걸음 배율 · 기절 초 · 어둠 속 공격 +비율 · 대기
@export var grab_speed: float = 2.0
@export var grab_stun: float = 1.5
@export var grab_dark_attack: float = 0.3
@export var grab_cooldown: float = 8.0
## 응급 처치 · 향 피우기 (엘린): 회복량 · 대기 · 동료 HP가 이 비율 아래일 때 씀 · 향 대기 (반지름 · 초는 연기 값)
@export var aid_heal: int = 24
@export var aid_cooldown: float = 9.0
@export var aid_hp_ratio: float = 0.7
@export var incense_cooldown: float = 18.0
## 되받아침 패시브 (전사 · 버서커 · 수인): 맞으면 바로 기본 공격 1번, 그 뒤 N초는 다시 안 함
@export var counter_jobs: PackedStringArray = PackedStringArray(["warrior", "berserker", "beast"])
@export var counter_cooldown: float = 4.0
## 태도 「기다려라」: 불빛 가장자리에서 이만큼 떨어져 멈춤
@export var hold_margin: float = 12.0

@export_group("동료 특성 (4-1 끝 줄, 옛 값 그대로)")
## 겁쟁이: HP 이 비율 아래면 어둠으로 물러남 · 피의 맹세: 지닌 피 이하이면 공격 + · 흡혈: 준 피해 % 회복 · 급소: 치명타 +
@export var trait_coward_hp: float = 0.3
@export var trait_oath_blood: int = 3
@export var trait_oath_atk: float = 0.3
@export var trait_vampiric_pct: int = 10
@export var trait_vital_crit: float = 0.1

@export_group("시작 셋 (2-8)")
## 선제 (그림자 걸음 · 기습): 못 알아채는 초 (+ 첫 낚아채기 재사용 없음)
@export var ambush_unnoticed: float = 12.0
## 기습당함: 적이 동료를 둘러싸는 반지름
@export var surround_radius: float = 90.0
## 불 꺼진 땅과 이웃한 자리: 무대 왼쪽 이만큼은 못 밝히는 어둠
@export var left_dark: float = 150.0

@export_group("아이템 (2-12)")
@export var item_cooldown: float = 5.0
## 피 주머니: 지닌 피 + · 성수: 지닌 피 − · 화염병: 반지름 · 불길 (빛) 초
@export var holy_blood_cost: int = 1
@export var flask_radius: float = 110.0
@export var flask_fire_seconds: float = 4.0
## 독병: 출혈처럼 N초 동안 (피해는 아이템 값 × 3초마다)
@export var poison_seconds: float = 12.0

@export_group("적 역할 (단계 2: 도망꾼 · 화약 · 정예 울음 · 달빛)")
## 도망꾼이 빠져나가면: 이 적이면 그 전투 금화 보상 없음 / 이 적이면 의심 + · 그 영지 분노 +
@export var gold_runners: PackedStringArray = PackedStringArray(["bandit_accountant"])
@export var spy_runners: PackedStringArray = PackedStringArray(["baron_spy"])
@export var spy_suspicion: int = 5
## 화약: 터지는 반지름 · 섬광 초 (빛 + 영주 눈부심) · 그 뒤 연기 초 · 던지는 간격
@export var powder_radius: float = 110.0
@export var powder_flash: float = 2.0
@export var powder_smoke: float = 8.0
@export var powder_cooldown: float = 10.0
## 정예 짐승 (늑대 우두머리 · 인장 늑대)이 섞인 무리의 울음: 공격 +% · 초
@export var howl_elite_attack: int = 25
@export var howl_elite_seconds: float = 8.0
## 달빛의 구름 그림자: 폭 · 흘러가는 걸음 (초당)
@export var cloud_width: float = 220.0
@export var cloud_speed: float = 25.0

@export_group("밤과 닿는 곳 (2-9 · 8-1 · 8-3 · 8-5)")
## 쫓겨 돌아옴 (영주 HP 0): 그 밤 전리품이 남는 비율 · 의심 +
@export var rout_loot_ratio: float = 0.5
@export var rout_suspicion: int = 5
## 영주 스킬 재사용은 전투 시작 때 이 비율만큼 남은 채 (0 = 찬 채 시작). 칙령 「밤의 행군」 · 밤 보너스 cards_ready면 선제 전투에서 늘 찬 채
@export var skill_start_ratio: float = 0.0
## 서장을 끝낸 영주가 아는 스킬 (3-1 「서장 전투 2를 이기면 1」. 단계 3에서 배우는 흐름을 넣기 전까지)
@export var prologue_skill: String = "dh_whisper"
## 전투력 (C-265): 추적자 한 명마다 적 전투력 ×
@export var skull_tracker: float = 1.1


## ★별 값 (★1 → 첫 값, ★2↑ → 둘째 값)
static func by_star_i(values: PackedInt32Array, star: int) -> int:
	return values[clampi(star, 1, values.size()) - 1] if not values.is_empty() else 0


static func by_star_f(values: PackedFloat32Array, star: int) -> float:
	return values[clampi(star, 1, values.size()) - 1] if not values.is_empty() else 0.0


## 갈증 보너스 (낚아채기 피해 +비율)
func thirst_bonus(blood: int) -> float:
	if blood <= thirst_blood_2:
		return thirst_bonus_2
	if blood <= thirst_blood_1:
		return thirst_bonus_1
	return 0.0


## 2막 동료의 재주 (시험판, 임시). 울음 (그레이): 대기 · 반지름 · 짐승 / 사람이 굳는 초 · 어둠 속 공격 + / 북소리 (로완): 대기 · 이어지는 초 · 공격 +% · 느린 박자에 굳는 초
@export var cry_cooldown: float = 12.0
@export var cry_radius: float = 200.0
@export var cry_beast: float = 3.0
@export var cry_human: float = 2.0
@export var cry_dark_attack: float = 0.3
@export var drum_cooldown: float = 14.0
@export var drum_seconds: float = 6.0
@export var drum_attack: float = 25.0
@export var drum_slow: float = 2.0
## 정체가 드러난 뒤 (2막 시험판): 횃불을 던지기까지의 초 (불빛 속 손이 돌아오는 lit_snatch_cooldown보다 길어야 손으로 끊을 수 있음) · 무대에 놓이는 횃불 수 (간격은 flare_cooldown)
@export var reveal_windup: float = 3.5
@export var reveal_flares: int = 3
## 성 앞에서 아무도 안 들켰을 때 의심으로 던지기까지의 초 (둘째 웨이브부터 웨이브마다 한 번) · 점령한 땅의 등을 껐을 때 모든 빛이 멈추는 초
@export var reveal_suspect: float = 7.0
@export var still_seconds: float = 8.0
## 붉은 갓을 내린 동안 낚아채기 피해 · 던진 횃불이 타는 초와 반지름 · 2막의 붙잡기가 스스로 달려드는 거리
@export var still_snatch: float = 1.5
@export var reveal_life: float = 18.0
@export var reveal_radius: float = 95.0
@export var grab_reach: float = 180.0
## 방패 그늘 (그림발트): 대기 · 반지름 · 이어지는 초
@export var shade_cooldown: float = 11.0
@export var shade_radius: float = 70.0
@export var shade_seconds: float = 5.0
## 4성 (이름을 부르면 다음 스킬에 이어짐): 이어지는 초 · 닿은 적의 거리 · 도발과 약화의 초 · 끄는 거리 · 어둠의 반지름과 초 · 흩어지는 거리
@export var link_seconds: float = 8.0
## ★4를 다시 부를 수 있을 때까지의 초
@export var link_rest: float = 20.0
@export var link_reach: float = 110.0
@export var link_taunt: float = 4.0
@export var link_drag: float = 90.0
@export var link_shade: float = 45.0
@export var link_shade_seconds: float = 5.0
@export var link_scatter: float = 60.0
## 5성 (밤에 한 번): 이어지는 초 · 함께 낚아채는 피해 배율 · 되돌리는 영주 HP
@export var vow_seconds: float = 12.0
@export var vow_grab_power: float = 0.7
@export var vow_heal: float = 0.4
