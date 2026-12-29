class_name ResidentTable
extends Resource
## 영지민을 만들 때 쓰는 글·목록 (residents.md 3·6장). data/territory/residents.tres.
## 이름·일지 문장은 writer가 다듬을 자리 (지금은 임시 문장).

## 무작위 이름: names = 남자, names_f = 여자 (2026-12-08)
@export var names: PackedStringArray = []
@export var names_f: PackedStringArray = []


## 이야기에 나오는 사람 (동료 · 손님 · 적의 이름). 무작위로는 안 뽑음 (이름 표에 있어도. 관리인 얼굴이 표의 순서를 보니 표에서 빼지 않음)
@export var reserved: PackedStringArray = []
## 이름이 다 떨어지면 앞에 붙는 별명 (「작은 에밀」)
@export var nicknames: PackedStringArray = []


## 성별에 맞는 무작위 이름 (목록이 비면 ""). taken (지금 있는 사람들)과 등장인물은 빼고, 다 떨어지면 별명을 붙임. 난수는 한 번만 씀
func pick_name(gender: String, rng: RandomNumberGenerator, taken: Array[String] = []) -> String:
	var list: PackedStringArray = names_f if gender == "f" and not names_f.is_empty() else names
	if list.is_empty():
		return ""
	var from: int = rng.randi_range(0, list.size() - 1)
	for i in list.size():
		var free: String = list[(from + i) % list.size()]
		if not taken.has(free) and not reserved.has(free):
			return free
	return distinct(list[from], taken)


## 이미 있는 이름이면 별명을 붙여 다른 이름으로 (별명도 다 쓰면 숫자)
func distinct(person_name: String, taken: Array[String]) -> String:
	if not taken.has(person_name):
		return person_name
	for nick: String in nicknames:
		if not taken.has(nick + " " + person_name):
			return nick + " " + person_name
	var n: int = 2
	while taken.has("%s %d" % [person_name, n]):
		n += 1
	return "%s %d" % [person_name, n]


## 종족 id → 이름 (human 인간, dwarf 드워프, werewolf 늑대인간)
@export var races: Dictionary = {}
## 성격 특성 id → [이름, 설명] (residents.md 6장, 영지민마다 2개)
@export var traits: Dictionary = {}
## 같이 가질 수 없는 특성 쌍 ("diligent|lazy")
@export var trait_conflicts: PackedStringArray = []
## 솜씨 id → 이름 (wood 나무 · stone 돌 · smith 대장일 · cook 요리 · hunt 사냥 · farm 농사)
@export var skills: Dictionary = {}
## 출신 id → 이름 (native 원래 주민 · rescued 구출 · migrant 이주민 · prisoner 포로 출신 · slave 노예)
@export var origins: Dictionary = {}
## 피 맛 id → 이름 (thin 묽음 · normal 보통 · rich 진함 · rare 귀한 피)
@export var tastes: Dictionary = {}
## 나이대 id → 이름 (화면엔 숫자 나이만 보임, C-307)
@export var ages: Dictionary = {}
## 숫자 나이 (C-307): 그림 이름 (PixelArt.servant_art) → [최소, 최대]. 없는 그림은 AGE_DEFAULT
@export var age_ranges: Dictionary = {}
## 나이대가 시작하는 나이: {"middle": 35, "old": 55} (그 아래는 young)
@export var age_bands: Dictionary = {}

const AGE_DEFAULT: Array[int] = [18, 58]


## 그 그림의 나이 범위 [최소, 최대]
func age_range(art: String) -> Array[int]:
	var r: Array = age_ranges.get(art, AGE_DEFAULT)
	var out: Array[int] = [AGE_DEFAULT[0], AGE_DEFAULT[1]]
	if r.size() >= 2:
		out[0] = int(r[0])
		out[1] = int(r[1])
	return out


## 숫자 나이 → 나이대 id (young · middle · old)
func age_band(years: int) -> String:
	if years >= int(age_bands.get("old", 55)):
		return "old"
	return "middle" if years >= int(age_bands.get("middle", 35)) else "young"


## 손으로 쓴 영지민의 정해진 나이 (없으면 0)
func special_years(person_name: String) -> int:
	for s: Dictionary in special:
		if String(s.get("name", "")) == person_name and s.has("years"):
			return int(s.years)
	return 0
## 손으로 쓴 시작 영지민 (residents.md 9장, writer 몫): [{name, traits, skills: {id: 별}, note}]
@export var special: Array[Dictionary] = []
## 일지 문장: 사건 id → 문장 목록 (%s = 이름). 블랙유머 (writer가 다듬을 것)
@export var logs: Dictionary = {}


func trait_name(id: String) -> String:
	return String(traits.get(id, [id, ""])[0])


func trait_desc(id: String) -> String:
	return String(traits.get(id, ["", ""])[1])


func conflicts(a: String, b: String) -> bool:
	return trait_conflicts.has("%s|%s" % [a, b]) or trait_conflicts.has("%s|%s" % [b, a])
