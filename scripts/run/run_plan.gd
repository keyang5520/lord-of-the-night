class_name RunPlan
extends Resource
## 한 판(런)의 밤 구성. data/run/stage1_run.tres에서 조정한다.
## night_days[i]일 밤에 night_encounters[i]의 전투를 차례로 한다 ("1|2" → stage1_01, stage1_02).

@export var title: String = ""
## 필드 모드: 이 지도를 밤마다 돌아다닌다 (비우면 night_encounters의 고정 전투 런)
@export var field_map: String = ""
## 필드 모드: 해 질 녘에 고르는 지역 "id:이름:열리는 날|…" (field-play.md 7장). 지도가 있는 지역만 갈 수 있음
@export var regions: String = ""
## 0일 낮 오프닝 대사 (act1-tutorial.md 0일차, 대사는 미확정 — writer 몫)
@export var opening_lines: PackedStringArray = []
## 오프닝 컷씬에서 줄마다 보여 줄 장면 (0 불타는 성 · 1 마차 · 2 안개 숲 · 3 옛 마을, OpeningCutscene)
@export var opening_scenes: PackedInt32Array = []
## 오프닝 컷씬 다음 · 1일 06:00 전에 보는 글 장면 (C-075 「지하의 토빈」, StoryScript 경로, 비우면 없음)
@export var opening_story: String = ""
## 필드 모드: 영지 분지 지도 (비우면 영지 없음)
@export var territory_map: String = ""
## 런 시작 소지품 "potion_small:3|blood_pouch:1"
@export var start_items: String = ""
## 첫 밤은 해 질 녘(18:00)에서 이만큼(분) 지나 출발 (C-020: 감찰 뒤 22:00에 재우고 첫 사냥 → 240 = 짧은 밤)
@export var first_night_late_minutes: int = 0
## 고정 전투 런 (stage1_run.tres)만 씀. 밤 지도 런은 날짜 끝이 없음 (C-119: 결전을 이기면 1막 끝)
@export var night_days: PackedInt32Array = []
@export var night_encounters: PackedStringArray = []
## 고정 전투 런의 보스 밤: 귀환 보상을 한 번 더 고른다 (rewards.md 3장)
@export var boss_nights: PackedInt32Array = []
## 레벨업 스킬 (skill-cards.md 4 · 6장, C-047): 동료가 배운 스킬 칸 (칸 2 = 고유 1 + 배운 것 1), 이 레벨부터 +1
@export var companion_learned_slots: int = 1
@export var companion_extra_slot_level: int = 4
## 동료가 스킬을 고르는 레벨 (영주는 매 레벨)
@export var companion_pick_levels: PackedInt32Array = [3, 5, 7]
## 동료 특기 고르는 레벨 (C-056): 5 · 10
@export var companion_perk_levels: PackedInt32Array = [8]
## 동료 고유 스킬 강화 (C-122): 이 레벨마다 자동으로 한 단계 — 배율 + step (배율이 없는 스킬은 재사용 대기 × (1 − step))
@export var companion_unique_levels: PackedInt32Array = [2, 6]
@export var companion_unique_step: float = 0.1
## 새 동료 · 관리인의 합류 레벨 = 영주 레벨 − 이 값 (최소 1, C-122)
@export var join_level_gap: int = 2
## 후보 중 보여 주는 수
@export var skill_offer_size: int = 2
## 영주 스킬 장착 칸, 후보가 다 떨어진 뒤 레벨업마다 최대 HP
@export var lord_equip_slots: int = 4
## 영주가 뒷줄에 설 수 있는 레벨 (C-125, 임시) · 튜토리얼 첫 스킬 카드 (늑대 우두머리 전투 = 튜토리얼 전투 2를 이기면) · 그 카드를 끼울 칸 (0부터)
@export var lord_back_level: int = 6
@export var first_card: String = "charm_eye"
@export var first_card_lesson: String = "tutorial_2"
@export var first_card_slot: int = 1
@export var lord_exhausted_hp: int = 5
## 칙령 카드 (cards.md · rewards.md, C-047): 시작 칸, 한 번에 보여 주는 장수
@export var edict_slots_base: int = 3
## 새 이야기: 이날 새벽에 칙령 칸 +1 (C-308)
@export var edict_slot_day: int = 5
@export var edict_offer_size: int = 3
## 등급 확률 일반 · 고급 · 희귀 · 유니크: 보통 밤 / 금색 보장 밤 (cards.md 4장)
@export var edict_weights: PackedInt32Array = [60, 28, 10, 2]
@export var edict_weights_gold: PackedInt32Array = [40, 35, 20, 5]
## edict_low_wins_max (3)승 이하 밤은 희귀 · 유니크 확률에 곱함 (「금색 확률 낮음」, C-004 임시)
@export var edict_low_wins_gold_mult: float = 0.5
## 금색 낮춤이 걸리는 승수 (이하) · 금색 보장 승수 (이상) — C-129: 한 밤 전투 5~6 (C-118)에 맞춤, 가안
@export var edict_low_wins_max: int = 3
## 통치 저울과 칙령 후보 (C-160, 임시): 저울 −50↓이면 공포 쪽 카드 · +50↑이면 자애 쪽 카드가 같은 등급 안에서 이 배수만큼 잘 나옴
@export var edict_fear_cards: PackedStringArray = ["legion_of_dread", "dread_aura", "cold_gaze", "iron_curfew"]
@export var edict_kind_cards: PackedStringArray = ["benevolent_lord", "bonfire_festival", "oath_of_loyalty", "accomplice_village"]
@export var edict_scale_mult: float = 1.5
## 밤 전투 기본 효과 (C-160, 임시): 저울 −50↓ 「공포의 기운」 칙령 없이 약화 초 · 칙령이 있으면 + 초 / +50↑ 「영지의 기도」 보호막 = 영주 최대 HP %
@export var scale_dread_seconds: float = 3.0
@export var scale_dread_bonus: float = 3.0
@export var scale_prayer_shield: int = 10
@export var edict_gold_wins: int = 7
## 다시 뽑기 피 · 건너뛰기 금화 (rewards.md 3장)
@export var edict_reroll_blood: int = 20
@export var edict_skip_gold: int = 20
## 서랍 (C-055): 처음 칸 · 영주 집 서재에서 넓히는 피 (4 → 5 → 6) · 불태우면 피 · 같은 카드 「+」 배율
@export var drawer_slots_base: int = 4
@export var drawer_slot_costs: PackedInt32Array = [30, 60]
@export var edict_burn_blood: int = 10
@export var edict_plus_mult: float = 1.5
## 칙령 문구의 「영지 피 50마다 · 50↑」 · 「금화 100마다 (10번까지)」
@export var edict_blood_step: int = 50
@export var edict_gold_step: int = 100
@export var edict_gold_max: int = 10
## 태그 보너스 (C-297, C-004 임시): 군림 6장 열린 포탈 거점마다 파티 공격력 +2% (최대 20%) · 그림자 6장 밤에 오르는 분노 ×0.5
@export var edict_dominion6_pct: float = 2.0
@export var edict_dominion6_max: float = 20.0
@export var edict_shadow6_rage: float = 0.5
## 밤의 전리품 종류별 확률 (C-059): 칙령 50 · 장신구 5 · 포고 20 · 설계도 10 · 칙령 다듬기 10 · 찾아온 사람 5.
## 아직 없는 종류(spoils_ready에 없는 것)의 몫은 칙령으로
@export var spoils_weights: Dictionary = {"edict": 50, "trinket": 5, "decree": 20, "blueprint": 10, "refine": 10, "visitor": 5}
## 찾아온 사람이 장인일 확률 (C-054)
@export var visitor_artisan_chance: float = 0.2
@export var spoils_ready: PackedStringArray = PackedStringArray(["edict", "decree", "refine", "blueprint", "visitor", "trinket"])
## 포고 (한 번 쓰는 즉시 효과, 서랍 차지): id → {name, text, mood · wood · stone · plank · brick · suspicion · night_minutes}
@export var decrees: Dictionary = {
	"festival": {"name": "축제 선포", "text": "영지민 기분 +15", "mood": 15},
	"levy": {"name": "징발령", "text": "판자 · 벽돌 +40", "plank": 40, "brick": 40},
	"amnesty": {"name": "사면령", "text": "의심 −15", "suspicion": -15},
	"night_march": {"name": "야간 행군령", "text": "오늘 밤 +2시간 (해 질 녘에 씀)", "night_minutes": 120},
}

func night_count() -> int:
	return night_days.size()


func encounter_path(id: String) -> String:
	return "res://data/encounters/stage1_%02d.tres" % int(id)


