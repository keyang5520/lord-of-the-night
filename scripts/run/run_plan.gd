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
## 의심과 상관없이 사냥꾼이 오는 날 (줄거리 강제 사냥꾼의 밤, C-050 — 가장 센 판). 스토리 날짜가 정해지면 숫자만 바꿈
@export var forced_hunter_days: PackedInt32Array = [25]
## 캐릭터마다 스킬 카드 습득 칸 (skill-cards.md 7장: 3칸 시작)
@export var card_slots: int = 3
## 귀환 보상: 묶음 수, 묶음 안 카드 수 (rewards.md 3장)
@export var bundles_per_offer: int = 3
@export var cards_per_bundle: int = 3
## 등급 뽑기 가중치: 일반·고급·희귀·유니크
@export var grade_weights: PackedInt32Array = [60, 30, 9, 1]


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
