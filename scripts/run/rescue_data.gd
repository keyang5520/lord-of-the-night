class_name RescueData
extends Resource
## 이름 있는 ★4 · ★5 한 사람 (C-099 · C-123): 관리인 6명 (companions.csv rescue_ 열) · 이름 있는 모험가 12명 (hunters.csv) · 명인 (masters.csv).
## data/rescues/*.tres는 tools/csv_to_tres.gd가 만든다. 글은 가안 (writer 몫).
## 데려오는 길은 영입 쪽지 (quests.csv named:<id>, C-123): 쉬운 길 = 조건 (need) · 어려운 길 = 그 영지 ★4 자리에서 지키는 적 (guard)을 이김

const DIR: String = "res://data/rescues/"

static var _all: Array[RescueData] = []
## 구출 id → pin_info (밤 지도를 다시 그릴 때마다 전투 파일을 읽지 않게)
static var _infos: Dictionary = {}

@export var id: String = ""
## "sup" 감독 (id = 동료 유닛 id) · "hunter" 이름 있는 모험가
@export var kind: String = "sup"
@export var display_name: String = ""
## 모험가 직업 (warrior · archer …), 감독은 ""
@export var job: String = ""
@export var star: int = 4
## 이름 있는 모험가 (C-203 4-1): 막 (1 = 1막에 영입되는 다섯 · 2 · 3 = 뒤 막 · 0 = 예비) · 합류 ★ (승급 단계의 시작) · 영입 쪽지가 걸리는 영지 단계
@export var act: int = 1
@export var join_star: int = 2
@export var note_stage: int = 0
## 밤 지도 자리 id (frontier.tres) — 그 사람의 영지 (어려운 길 전투는 그 영지 ★4 자리에서)
@export var site: String = ""
## 조건 "built:건물 · level:건물:n · gold:n · mood:n · checkups:n · wins:자리:n · visits:자리:n · bed" (; 로 여럿)
@export var need: String = ""
## 지키는 적 "적|적|적" (자리 레벨 + 1)
@export var guard: String = ""
## 합류할 때 한마디
@export var quote: String = ""
## 밤의 서약 (C-228): 합류하면 영주가 돌려받는 스킬 id ("" = 없음) · 서약 장면에서 미라벨이 먼저 하는 약속 ("" = 대사 없이 스킬만)
@export var oath_skill: String = ""
@export var oath_promise: String = ""
## 밤 구출 (C-259, 새 이야기만): 처음 나오는 밤 (0 = 구출 없음) · 밤 지도 자리 · 전투 이름 (핀) · 세바스의 알림 한 줄 · 약속에 대한 대답 ·
## 아직 못 구한 날 새벽에 세바스가 하는 말 (C-292) · 고정 특성 (TerritoryRules.hunter_traits). 전투는 data/encounters/dark/rescue_<이름>.tres
@export var night_day: int = 0
@export var night_site: String = ""
@export var night_title: String = ""
@export var night_hint: String = ""
@export var oath_answer: String = ""
@export var wait_line: String = ""
## 전투로 구한 다음 새벽의 대화 ("이름: 대사|이름: 대사", 비면 없음)
@export var dawn_lines: String = ""
@export var trait_id: String = ""
## ★5 감독 (masters.csv): 그 건물만 감독 · 어디서 오나 (pin 밤 핀 · contract 어둠의 상인 명인 계약서) · ★5 효과
@export var fit: String = ""
@export var source: String = "pin"
## "eff" 맞는 건물 효율 + effect_value · "training_x2" 대련 경험 ×2 · "text" 글만 (아직 효과 없음)
@export var effect_kind: String = ""
@export var effect_value: float = 0.0
@export var effect_text: String = ""


## 구출 데이터 전부 (기한 시작 순)
static func all() -> Array[RescueData]:
	if _all.is_empty() and DirAccess.dir_exists_absolute(DIR):
		for file_name in DirAccess.get_files_at(DIR):
			var path: String = DIR + file_name.trim_suffix(".remap")
			if path.ends_with(".tres"):
				_all.append(load(path))
		_all.sort_custom(func(a: RescueData, b: RescueData) -> bool: return a.id < b.id)
	return _all


static func of(id: String) -> RescueData:
	for r in all():
		if r.id == id:
			return r
	return null


static func battle_path(named: String) -> String:
	return "res://data/encounters/dark/rescue_%s.tres" % named.trim_prefix("h_")


## 밤 지도 핀이 쓸 것 (이름 · 자리 · 적)
func pin_info() -> Dictionary:
	if not _infos.has(id):
		var battle: EncounterData = load(battle_path(id))
		_infos[id] = {"named": id, "name": display_name, "site": night_site, "title": night_title, "hint": night_hint, "level": battle.enemy_level, "mult": [battle.enemy_hp_mult, battle.enemy_atk_mult],
			"enemies": "|".join(PackedStringArray(battle.enemies.map(func(u: UnitData) -> String: return u.id)))}
	return (_infos[id] as Dictionary).duplicate(true)
