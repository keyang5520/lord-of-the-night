class_name RunPlan
extends Resource
## 한 판(런)의 밤 구성. data/run/stage1_run.tres에서 조정한다.
## night_days[i]일 밤에 night_encounters[i]의 전투를 차례로 한다 ("1|2" → stage1_01, stage1_02).

@export var title: String = ""
## 필드 모드: 이 지도를 밤마다 돌아다닌다 (비우면 night_encounters의 고정 전투 런)
@export var field_map: String = ""
## 필드 모드: 밤마다 파티 (영주 포함, 자리 순서대로) — companion-roster.md 합류 흐름
@export var party_by_night: PackedStringArray = []
## 필드 모드: 밤에 조사해서 합류하는 동료 "유닛 id:밤:조사 지점 id|…" (act1-tutorial.md 1일 밤 볼크).
## 그 밤 party_by_night에 있어도 찾기 전까지는 파티에 없음. 못 찾고 귀환하면 새벽에 제 발로 찾아옴
@export var recruits: String = ""
## 낮 성문 면접으로 오는 동료 "유닛 id:날|…" (residents.md 9장, C-020: 볼크 2일 · 마르타 3일). 받기 전까지는 파티에 없음
@export var interview_recruits: String = ""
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
@export var night_days: PackedInt32Array = []
@export var night_encounters: PackedStringArray = []
## 보스 밤: 귀환 보상을 한 번 더 고른다 (rewards.md 3장)
@export var boss_nights: PackedInt32Array = []
## 보스 밤마다 보스 무리 (C-058): 날 → {group, level, site}. 없으면 지도의 첫 보스
@export var boss_groups: Dictionary = {}
## 의심과 상관없이 교단이 오는 날 (줄거리 강제 교단의 진격 = 28일 제국 토벌대, C-058 — 가장 센 판)
@export var forced_hunter_days: PackedInt32Array = [28]
## 레벨업 스킬 (skill-cards.md 4 · 6장, C-047): 동료가 배운 스킬 칸 (칸 2 = 고유 1 + 배운 것 1), 이 레벨부터 +1
@export var companion_learned_slots: int = 1
@export var companion_extra_slot_level: int = 8
## 동료가 스킬을 고르는 레벨 (영주는 매 레벨)
@export var companion_pick_levels: PackedInt32Array = [3, 6, 9]
## 동료 특기 고르는 레벨 (C-056): 5 · 10
@export var companion_perk_levels: PackedInt32Array = [5, 10]
## 후보 중 보여 주는 수
@export var skill_offer_size: int = 2
## 영주 스킬 장착 칸, 후보가 다 떨어진 뒤 레벨업마다 최대 HP
@export var lord_equip_slots: int = 4
@export var lord_exhausted_hp: int = 5
## 칙령 카드 (cards.md · rewards.md, C-047): 시작 칸, 한 번에 보여 주는 장수
@export var edict_slots_base: int = 3
@export var edict_offer_size: int = 3
## 등급 확률 일반 · 고급 · 희귀 · 유니크: 보통 밤 / 보스 · 보름 밤 (cards.md 4장)
@export var edict_weights: PackedInt32Array = [60, 28, 10, 2]
@export var edict_weights_gold: PackedInt32Array = [40, 35, 20, 5]
## 1~2승 밤은 희귀 · 유니크 확률에 곱함 (「금색 확률 낮음」, C-004 임시)
@export var edict_low_wins_gold_mult: float = 0.5
## 다시 뽑기 피 · 건너뛰기 금화 (rewards.md 3장)
@export var edict_reroll_blood: int = 20
@export var edict_skip_gold: int = 20
## 서랍 (C-055): 처음 칸 · 영주 집 서재에서 넓히는 피 (4 → 5 → 6) · 불태우면 피 · 같은 카드 「+」 배율
@export var drawer_slots_base: int = 4
@export var drawer_slot_costs: PackedInt32Array = [100, 150]
@export var edict_burn_blood: int = 10
@export var edict_plus_mult: float = 1.5
## 칙령 문구의 「영지 피 50마다 · 50↑」 · 「금화 100마다 (10번까지)」
@export var edict_blood_step: int = 50
@export var edict_gold_step: int = 100
@export var edict_gold_max: int = 10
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


## 면접으로 오는 동료: 유닛 id → 날
func interview_offers() -> Dictionary:
	var result: Dictionary = {}
	for entry in interview_recruits.split("|", false):
		result[entry.get_slice(":", 0)] = int(entry.get_slice(":", 1))
	return result


## 이 밤(1부터)에 필드에서 찾아야 합류하는 동료: 유닛 id → 조사 지점 id
func recruits_on(day: int) -> Dictionary:
	var result: Dictionary = {}
	for entry in recruits.split("|", false):
		var parts: PackedStringArray = entry.split(":")
		if parts.size() == 3 and int(parts[1]) == day:
			result[parts[0]] = parts[2]
	return result
