class_name ResidentBook
extends RefCounted
## 영지민 한 명씩 (residents.md) + 구울 (thralls.md 4장). TerritoryLogic이 들고 있고, 화면을 모른다.
##
## 영지민 = 사전 하나: {id, name, race, age, origin, home(건물 uid, 0 = 성), home_pref(직접 고른 집: 0 자동 · 주거지 uid · -1 성),
##   job_pref(앉은 칸의 일 = 건물이 정함 (C-052): "build" 목수 · "gather" 채집 · "food" 식량 · "cook" 요리 · "tax" 세금 · "owner" 주인 · "" 노는 영지민), work_pref(앉을 칸 건물 uid),
##   job(오늘 실제로 하는 일: job_pref 또는 "idle"), work(앉은 칸 건물 uid), gender("m"·"f"), satiety, fatigue(피로도 0~100, 높을수록 나쁨), down(쓰러져 자는 중), late_day(그날 오전 일 못 함), blood_vol, health, fear, loyalty, memories: [{key, text, value, days}],
##   traits: [2], skills: {솜씨 id: 별}, family/friends/rivals: [id], taste, donate(""·"exclude"·"priority"), donations,
##   donated_today, low_days, log: [문장], petition_day, rest_until, ghoul_candidate}
## 영지 행복 = 영지민 기분 평균, 영지 공포 = 영지민 공포 평균 (구울·포로 제외, residents.md 2장).

const TABLE_PATH: String = "res://data/territory/residents.tres"
const SKILL_IDS: Array[String] = ["wood", "stone", "smith", "cook", "hunt", "farm", "int"]
## 일 = 건물 칸 (residents.md 7-1, C-052): 칸에 앉히면 그 건물의 일. "" = 노는 영지민
const JOBS: Array[String] = ["build", "gather", "food", "cook", "tax", "owner"]
const JOB_TEXT: Dictionary = {"build": "목수", "gather": "채집", "food": "식량", "cook": "요리", "tax": "세금", "owner": "주인", "": "노는 중"}
## 건물 하나를 맡는 일 (칸 1, 비면 그 건물이 멈춤): 요리 = 식당 · 세금 = 징세소 · 주인 = 나머지 (BuildingData.OWNER_JOB)
const OWNER_JOBS: Array[String] = ["cook", "tax", "owner"]
const IDLE_TEXT: Dictionary = {"rest": "휴식 (피로 · 빈혈 · 쉬기 근무)", "none": "노는 중", "no_seat": "노는 중 (칸이 아직 짓는 중)"}
## 성별 (residents.md 3장, C-020)
const GENDER_TEXT: Dictionary = {"m": "남", "f": "여"}
## 종족별 솜씨 경향 (residents.md 6장): 드워프 돌·대장일, 늑대인간 사냥·나무
const RACE_SKILLS: Dictionary = {"dwarf": ["stone", "smith"], "werewolf": ["hunt", "wood"]}
## 건물 → 맞는 솜씨 (빈 칸 「+」 고르기)
## 칸 건물 → 맞는 솜씨 (빈 칸 「+」 순서 · ★ 속도). 낚시터는 낚시 솜씨가 없어 사냥 (임시, C-004)
const SKILL_FOR: Dictionary = {"canteen": "cook", "bakery": "cook", "hunting_lodge": "hunt", "smithy": "smith", "quarry": "stone", "mine": "stone", "lumber_yard": "wood", "farm": "farm",
	"sawmill": "wood", "brick_kiln": "stone", "smelter": "smith", "forester": "wood", "forager_hut": "farm", "carpenter": "smith",
	"garden": "farm", "mill": "farm", "smokehouse": "cook", "fishing_hut": "hunt", "tax_office": "int"}
## 기분 이유 이름 (기억 key → 상태창 글)
const MEMORY_TEXT: Dictionary = {"donated": "어제 헌혈함", "worship_donated": "헌혈의 기쁨", "family_donated": "가족이 헌혈을 너무 자주 함",
	"family_ghoul": "가족이 구울이 됨", "family_executed": "가족이 처형됨", "family_died": "가족을 잃음", "petition_yes": "청원이 받아들여짐",
	"petition_no": "청원이 거절됨", "stubborn_no": "청원이 거절됨 (고집쟁이)", "dismissed": "알현에서 돌려보내짐", "praised": "영주의 칭찬",
	"fight": "다툼", "prisoner_start": "갇혀 있던 기억", "todo": "세바스의 배려", "slave_start": "노예로 팔려 옴",
	"dwarf_soup": "\"수프는 수프다\"", "execution_seen": "처형을 봄", "slept_rough": "바닥에서 잠",
	"baby": "아이가 태어남",
	"big_rat": "쥐가 크다", "organ": "오르간 소리", "noble_taste": "귀족의 맛", "garlic_gone": "마늘 수프가 사라짐"}

var people: Array[Dictionary] = []
## 아이 (residents.md 8-3, C-020): 영지민 명단과 따로 (일 · 헌혈 · 세금 · 피로 없음). {id, name, gender, mother, father, born_day, satiety}.
## 집 = 엄마(없으면 아빠)의 집. 7일 뒤 어른이 되면 people로 옮김
var children: Array[Dictionary] = []
## 구울: [{id, name, former, hungry_days, fed}] (thralls.md 4장)
var ghouls: Array[Dictionary] = []
var next_id: int = 1
## 헌혈 정책 (병원 패널): light · normal · squeeze
var policy: String = "normal"
var table: ResidentTable
var _t: WeakRef


func _init(territory: TerritoryLogic) -> void:
	_t = weakref(territory)
	table = load(TABLE_PATH)


func _terr() -> TerritoryLogic:
	return _t.get_ref()


func _rules() -> TerritoryRules:
	return _terr().rules


func _rng() -> RandomNumberGenerator:
	return _terr().rng


# ── 만들기 ────────────────────────────────────────────

## 영지민 한 명 (아직 명단에 안 넣음). special = 손으로 쓴 영지민 {name, gender, traits, skills}. 성별은 반반 (residents.md 3장, C-020).
## 일은 없음으로 시작 (2026-12-09): 영주가 명단 · 상태창 · 건물 칸에서 정해야 일함
func make(origin: String, race: String = "human", special: Dictionary = {}) -> Dictionary:
	var rng: RandomNumberGenerator = _rng()
	var p: Dictionary = {"id": next_id, "name": "", "race": race, "age": ["young", "middle", "old"][rng.randi_range(0, 2)], "origin": origin,
		"gender": String(special.get("gender", "m" if rng.randf() < 0.5 else "f")), "down": false, "late_day": -1,
		"home": 0, "home_pref": 0, "job": "idle", "work": 0, "job_pref": "", "work_pref": 0, "shift": "day", "satiety": _rules().new_arrival_satiety, "fatigue": 0, "blood_vol": 100, "health": 100,
		"fear": 0, "loyalty": 30, "memories": [], "traits": [], "skills": {}, "family": [], "friends": [], "rivals": [],
		"taste": _pick_weighted(_rules().taste_weights), "donate": "", "donations": 0, "donated_today": false, "low_days": 0,
		"log": [], "petition_day": -99, "rest_until": -1, "ghoul_candidate": false}
	next_id += 1
	if special.has("age"):  # 정해진 인물 (떠돌이 3명): 나이 · 피 맛도 늘 같음
		p.age = String(special.age)
	if special.has("taste"):
		p.taste = String(special.taste)
	p.name = String(special.get("name", table.pick_name(p.gender, rng)))
	if p.name == "":
		p.name = "영지민 %d" % p.id
	if special.has("traits"):
		p.traits = Array(special.traits).duplicate()
	else:
		var ids: Array = table.traits.keys()
		while p.traits.size() < 2 and ids.size() >= 2:
			var pick: String = ids[rng.randi_range(0, ids.size() - 1)]
			if not p.traits.has(pick) and not (p.traits.size() == 1 and table.conflicts(p.traits[0], pick)):
				p.traits.append(pick)
	if special.has("skills"):
		for key: String in special.skills:
			p.skills[key] = int(special.skills[key])
	else:
		var pool: Array = RACE_SKILLS.get(race, SKILL_IDS)
		var count: int = 1 if rng.randf() < 0.6 else 2
		while p.skills.size() < count:
			var skill: String = pool[rng.randi_range(0, pool.size() - 1)] if p.skills.is_empty() else SKILL_IDS[rng.randi_range(0, SKILL_IDS.size() - 1)]
			p.skills[skill] = 2 if race != "human" and p.skills.is_empty() else (1 if rng.randf() < 0.75 else 2)
		if p.traits.has("handy"):
			var first: String = p.skills.keys()[0]
			p.skills[first] = mini(p.skills[first] + 1, _rules().skill_star_max)
	match origin:
		"prisoner":
			p.fear = 50
			p.loyalty = 10
		"slave":
			p.fear = 60
			p.memories.append(_memory("slave_start", "노예로 팔려 옴", 30 - _rules().mood_base, 5))
	return p


## 명단에 넣고 집을 정한다. 일지 첫 줄
func add(p: Dictionary) -> Dictionary:
	people.append(p)
	_write_log(p, "arrived")
	if p.origin == "prisoner" and p.race != "human":
		add_memory(p, "prisoner_start")
	assign_homes()
	return p


func add_new(count: int, origin: String, race: String = "human") -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for i in count:
		list.append(add(make(origin, race)))
	return list


## 시작 영지민 (residents.md 1장): 손으로 쓴 2명 (한스·그레타, 마을에 남아 있던 부부) + 그 위로는 무작위. 가족·친구·앙숙을 몇 쌍
func start_population(count: int) -> void:
	for i in count:
		var special: Dictionary = table.special[i] if i < table.special.size() else {}
		var p: Dictionary = make(String(special.get("origin", "native")), "human", special)
		p.satiety = 70  # 시작 5명 (새로 온 사람은 new_arrival_satiety, C-024)
		people.append(p)
	_make_relations(people)
	assign_homes()


func _make_relations(list: Array[Dictionary]) -> void:
	var rng: RandomNumberGenerator = _rng()
	var shuffled: Array[Dictionary] = list.duplicate()
	for i in range(shuffled.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Dictionary = shuffled[i]
		shuffled[i] = shuffled[j]
		shuffled[j] = tmp
	# 가족: 앞에서부터 2~3명씩 몇 집
	var index: int = 0
	while index + 1 < shuffled.size() and index < shuffled.size() / 2:
		var size: int = mini(rng.randi_range(2, 3), shuffled.size() - index)
		var members: Array[Dictionary] = shuffled.slice(index, index + size)
		for a in members:
			for b in members:
				if a != b and not a.family.has(b.id):
					a.family.append(b.id)
		index += size
	# 친구 2쌍, 앙숙 1쌍 (수다쟁이는 친구 하나 더)
	for k in 3 + list.filter(func(p: Dictionary) -> bool: return p.traits.has("chatty")).size():
		_relate(shuffled, "friends" if k != 0 else "rivals")


func _relate(list: Array[Dictionary], kind: String) -> void:
	if list.size() < 2:
		return
	var a: Dictionary = list[_rng().randi_range(0, list.size() - 1)]
	var b: Dictionary = list[_rng().randi_range(0, list.size() - 1)]
	if a == b or a.family.has(b.id) or a.friends.has(b.id) or a.rivals.has(b.id):
		return
	a[kind].append(b.id)
	b[kind].append(a.id)


func by_id(id: int) -> Dictionary:
	for p in people:
		if p.id == id:
			return p
	return {}


## 명단에서 뺌 (떠남·죽음·구울·처형). 관계도 지움
func remove(p: Dictionary) -> void:
	people.erase(p)
	for other in people:
		for kind in ["family", "friends", "rivals"]:
			other[kind].erase(p.id)
	assign_jobs()  # 빠진 사람의 칸이 비게


func has_trait(p: Dictionary, id: String) -> bool:
	return p.traits.has(id)


func _pick_weighted(weights: Dictionary) -> String:
	var total: int = 0
	for key: String in weights:
		total += int(weights[key])
	var roll: int = _rng().randi_range(1, maxi(total, 1))
	for key: String in weights:
		roll -= int(weights[key])
		if roll <= 0:
			return key
	return weights.keys()[0]


# ── 집·일자리 (residents.md 7장) ──────────────────────

## 집 빈자리 (residents.md 8장, C-020): 집이 없거나 무너진 영지민을 빈자리로 (어른 정원만큼). 자리가 없으면 집 없음 → 노숙.
## 직접 고른 집(home_pref)은 건드리지 않음 (C-005 4장). 그 집이 없어지면(철거) 다시 자동. home_pref −1 = 「내보내기」 (집 없이)
func assign_homes() -> void:
	var t: TerritoryLogic = _terr()
	var free: Dictionary = {}
	for b in t.buildings:
		if t.is_home(b):
			free[b.uid] = TerritoryLogic.building_data(b.id).beds
	for p in people:
		var pref: int = int(p.get("home_pref", 0))
		if pref > 0 and not free.has(pref):
			p.home_pref = 0
		elif pref > 0:
			p.home = pref
		elif pref < 0:
			p.home = 0
	for p in people:
		if free.has(p.home):
			free[p.home] -= 1
		elif p.home != 0:
			p.home = 0
	for p in people:
		if p.home != 0 or int(p.get("home_pref", 0)) < 0:
			continue
		for uid: int in free:
			if free[uid] > 0:
				p.home = uid
				free[uid] -= 1
				break


## 집 없는 영지민 (screens.md ⑧-1 ①): 성문 앞에서 노숙 (C-020: 예전 성 아랫마을 움막 20자리는 없앰)
func homeless() -> Array[Dictionary]:
	return people.filter(func(p: Dictionary) -> bool: return p.home == 0)


## 다른 주거지로 옮기기 (알현 「다툼」): 빈자리가 있는 다음 집, 없으면 성. 옮긴 곳 uid
func move_home(p: Dictionary) -> int:
	var options: Array[int] = [0]
	options.append_array(home_options(p))
	var next: int = options[(options.find(p.home) + 1) % options.size()]
	set_home(p, next)
	return next


## 들어갈 수 있는 집 uid (빈자리 있음, 지금 사는 집 포함)
func home_options(p: Dictionary = {}) -> Array[int]:
	var t: TerritoryLogic = _terr()
	var list: Array[int] = []
	for b in t.buildings:
		if t.is_home(b) and (residents_of(b.uid).size() < TerritoryLogic.building_data(b.id).beds or p.get("home", -9) == b.uid):
			list.append(b.uid)
	return list


func residents_of(uid: int) -> Array[Dictionary]:
	return people.filter(func(o: Dictionary) -> bool: return o.home == uid)


## 집을 직접 정함 (C-005 4장): 집 uid 또는 0 = 집 없이 (노숙). 새벽 자동 배정이 덮어쓰지 않음. 자리가 없으면 false
func set_home(p: Dictionary, uid: int) -> bool:
	if uid != 0 and not home_options(p).has(uid):
		return false
	p.home_pref = uid if uid != 0 else -1
	if p.home != uid:
		p.home = uid
		_write_log(p, "moved")
	return true


## 이 집으로 옮기면 (C-005 4장): {mood: 기분 변화, fear: 공포 변화, reasons: ["성 이웃 −3 없어짐", "식당 +5"]} — 자리 효과만 비교
func home_mood_preview(p: Dictionary, uid: int) -> Dictionary:
	var before_home: int = p.home
	var before: Array[Dictionary] = place_reasons(p)
	var mood_before: int = mood(p)
	var fear_before: int = fear_of(p)
	p.home = uid
	var after: Array[Dictionary] = place_reasons(p)
	var result: Dictionary = {"mood": mood(p) - mood_before, "fear": fear_of(p) - fear_before, "reasons": []}
	p.home = before_home
	var texts_after: Array = after.map(func(r: Dictionary) -> String: return r.text)
	var texts_before: Array = before.map(func(r: Dictionary) -> String: return r.text)
	for r in before:
		if not texts_after.has(r.text):
			result.reasons.append("%s %+d 없어짐" % [r.text, r.value])
	for r in after:
		if not texts_before.has(r.text):
			result.reasons.append("%s %+d" % [r.text, r.value])
	return result


## 이 집 자리의 효과 한 줄 (주거지 창 맨 위): "성 이웃 (기분 −3, 공포 +5) · 식당 근처 (+5)". 효과 없으면 "특별한 것 없음"
func place_text(uid: int) -> String:
	var dummy: Dictionary = {"home": uid, "traits": [], "race": "human"}
	var parts: PackedStringArray = []
	for r in place_reasons(dummy):
		parts.append("%s (%+d)" % [r.text, r.value])
	return " · ".join(parts) if not parts.is_empty() else "특별한 것 없음"


## 일 정하기 (residents.md 7-1, C-052): 자동 배정 없음. 일 = 앉은 건물 칸 (work_pref), 일(job_pref)은 그 건물이 정함.
## 일을 못 하는 사람 (피로 80↑ · 쓰러짐 · 심한 빈혈 · 쉬기 근무)은 휴식. 칸이 꽉 찼거나 짓는 중이면 그 칸엔 못 앉음 (id 순) → 노는 영지민
func assign_jobs() -> void:
	var t: TerritoryLogic = _terr()
	var taken: Dictionary = {}
	for p in people:
		p.job = "idle"
		p.work = 0
		var kind: String = String(p.get("job_pref", ""))
		var uid: int = int(p.get("work_pref", 0))
		if uid != 0:
			var b: Dictionary = t.by_uid(uid)
			if b.is_empty() or TerritoryLogic.building_data(b.id).slots(kind) <= 0:
				p.work_pref = 0  # 건물이 없어졌거나 그 일 칸이 없는 건물 → 칸 풀기
				uid = 0
		if kind == "" or not can_work_today(p):
			continue
		if uid != 0:
			var b: Dictionary = t.by_uid(uid)
			if b.days_left == 0 and int(taken.get(uid, 0)) < TerritoryLogic.building_data(b.id).slots(kind):
				p.work = uid
				taken[uid] = int(taken.get(uid, 0)) + 1
		if p.work == 0:
			continue  # 앉을 칸이 없음 → 노는 영지민
		p.job = kind


## 오늘 일을 할 수 있나 (심한 빈혈 · 피로 · 쉬기 근무가 아님)
func can_work_today(p: Dictionary) -> bool:
	return p.blood_vol > _rules().severe_anemia_threshold and can_rest_work(p) and String(p.get("shift", "day")) != "rest"


## 일 정하기 (면접 · 상태창 · 건물 칸 「+」): kind = JOBS 중 하나 또는 "" (노는 영지민), uid = 앉을 칸.
## 일은 칸이 있어야 함 (C-052: 칸 없는 건축 · 채집 · 식량 없음). 칸이 꽉 찼거나 그 일 칸이 없는 건물이면 false. 보통은 seat()을 씀
func set_job(p: Dictionary, kind: String, uid: int = 0) -> bool:
	if kind != "" and (not JOBS.has(kind) or uid == 0):
		return false
	if uid != 0 and kind in OWNER_JOBS and not _terr().by_uid(uid).is_empty():  # 건물 하나 맡는 일은 그 건물의 일로 (식당 = 요리 · 징세소 = 세금)
		kind = TerritoryLogic.building_data(_terr().by_uid(uid).id).owner_job()
	if uid != 0:
		var b: Dictionary = _terr().by_uid(uid)
		if b.is_empty() or TerritoryLogic.building_data(b.id).slots(kind) <= 0:
			return false
		var others: int = sent_to(uid).filter(func(o: Dictionary) -> bool: return o.id != p.id).size()
		if others >= TerritoryLogic.building_data(b.id).slots(kind):
			return false
	p.job_pref = kind
	p.work_pref = uid
	assign_jobs()
	return true


## 이 건물 칸에 앉힘 (일은 건물이 정함, C-052). uid 0 = 칸에서 빼서 노는 영지민으로. 칸이 꽉 찼거나 칸 없는 건물이면 false
func seat(p: Dictionary, uid: int) -> bool:
	if uid == 0:
		return set_job(p, "", 0)
	var b: Dictionary = _terr().by_uid(uid)
	if b.is_empty():
		return false
	return set_job(p, TerritoryLogic.building_data(b.id).slot_kind(), uid)


## 이 건물 칸에 보낸 영지민 (지금 앉은 사람 + 보냈지만 아직 짓는 중 · 휴식이라 못 앉은 사람)
func sent_to(uid: int) -> Array[Dictionary]:
	return people.filter(func(p: Dictionary) -> bool: return int(p.get("work_pref", 0)) == uid and String(p.get("job_pref", "")) != "")


## 이 건물의 빈 칸 수 (칸 없는 건물은 0)
func free_seats(b: Dictionary) -> int:
	var kind: String = TerritoryLogic.building_data(b.id).slot_kind()
	if kind == "":
		return 0
	return maxi(TerritoryLogic.building_data(b.id).slots(kind) - sent_to(b.uid).size(), 0)


## 빈 칸 「+」를 눌렀을 때 고를 사람: 쉬는 중(일 없음 · 칸 없음) 먼저 → 그 칸에 맞는 솜씨 높은 순 → 이름순. 이미 그 칸에 있는 사람은 뺌
## 솜씨 ★ 속도 배수: 맞는 솜씨 ★1 ×1 · ★2 ×1.5 … ★5 ×3, 솜씨 없음 ×1 (동료 · 세바스도 ×1)
func star_speed(p: Dictionary, skill: String) -> float:
	var stars: int = mini(int(p.get("skills", {}).get(skill, 0)), _rules().skill_star_max) if skill != "" else 0
	return 1.0 + _rules().skill_speed_per_star * maxi(stars - 1, 0)


func seat_candidates(b: Dictionary) -> Array[Dictionary]:
	var skill: String = SKILL_FOR.get(b.id, "")
	var list: Array[Dictionary] = people.filter(func(p: Dictionary) -> bool: return int(p.get("work_pref", 0)) != b.uid)
	list.sort_custom(func(a: Dictionary, c: Dictionary) -> bool:
		var ia: int = 0 if a.job == "idle" else 1
		var ic: int = 0 if c.job == "idle" else 1
		if ia != ic:
			return ia < ic
		var sa: int = int(a.skills.get(skill, 0))
		var sc: int = int(c.skills.get(skill, 0))
		return sa > sc if sa != sc else a.id < c.id)
	return list


## 빈 칸 「+」 (건물 창 · 일자리 목록): 고를 사람 맨 위(쉬는 사람 → 솜씨) 한 명을 그 칸의 일로 앉힘. 칸이 꽉 찼거나 사람이 없으면 false
func seat_best(b: Dictionary) -> bool:
	var kind: String = TerritoryLogic.building_data(b.id).slot_kind()
	if kind == "" or free_seats(b) <= 0:
		return false
	var pool: Array[Dictionary] = seat_candidates(b).filter(func(p: Dictionary) -> bool: return p.job == "idle" and can_work_today(p))
	if pool.is_empty():
		return false
	return set_job(pool[0], kind, b.uid)


## 칸 「−」: 마지막에 보낸 사람을 칸에서 빼 노는 영지민으로. 뺀 사람 ({} = 없음)
func unseat_last(uid: int) -> Dictionary:
	var sent: Array[Dictionary] = sent_to(uid)
	if sent.is_empty():
		return {}
	var p: Dictionary = sent[-1]
	set_job(p, "", 0)
	return p


## 놀고 있는 이유 (screens.md ⑧-1 「일 현황」): "rest" 휴식 (피로 · 빈혈 · 쉬기) · "none" 칸 없음 · "no_seat" 고른 칸이 아직 짓는 중 · 꽉 참 · "" 일하는 중
func idle_reason(p: Dictionary) -> String:
	if p.job != "idle":
		return ""
	if not can_work_today(p):
		return "rest"
	if String(p.get("job_pref", "")) == "":
		return "none"
	return "no_seat"


## 이 건물 칸에 앉아 일하는 영지민. phase "" 전부 · "day" 낮에 일하는 · "night" 밤에 일하는 (residents.md 7-4)
# ── 영지민 성장 · 장인 (C-054) ────────────────────────────

## 이 건물에 앉은 장인 (그 건물이 맞는 건물인 장인). 없으면 {}
func master_of(b: Dictionary) -> Dictionary:
	for q in seated(int(b.uid)):
		var kind: String = String(q.get("artisan", ""))
		if kind != "" and String(_rules().artisans.get(kind, ["", ""])[1]) == String(b.id):
			return q
	return {}


## 하루 끝 (advance_day): 칸에서 일한 사람마다 그 일의 경험 +10 → ★ 오름 · ★3 숙련 (특성 2개 중 1개 · 직함) · ★5 후계자 (장인 밑에서만)
func daily_growth(report: Array[String]) -> void:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	var mult: float = r.workshop_exp_mult if t.count_built("artisan_workshop") > 0 else 1.0
	for p in people:
		var b: Dictionary = t.by_uid(int(p.get("work", 0)))
		if b.is_empty() or int(b.days_left) > 0:
			continue
		var skill: String = SKILL_FOR.get(String(b.id), "")
		if skill == "":
			continue
		var master: Dictionary = master_of(b)
		var under: bool = not master.is_empty() and int(master.id) != int(p.id)
		var gain: int = roundi(r.exp_per_day * mult * (r.artisan_exp_mult if under else 1.0))
		if not p.has("exp"):
			p.exp = {}
		p.exp[skill] = int(p.exp.get(skill, 0)) + gain
		var star: int = maxi(int(p.skills.get(skill, 0)), 1)
		while star < r.skill_star_max and int(p.exp[skill]) >= r.exp_thresholds[mini(star - 1, r.exp_thresholds.size() - 1)]:
			if star >= 4 and not under:
				break  # ★5는 장인 밑에서만
			star += 1
			p.skills[skill] = star
			var label: String = String(table.skills.get(skill, skill))
			if star == 3 and String(p.get("grade", "")) == "":
				p.grade = "skilled"
				p.title = "%s %s" % [TerritoryLogic.building_data(String(b.id)).worker if TerritoryLogic.building_data(String(b.id)).worker != "" else label, p.name]
				var pool: Array = Array(r.skilled_traits).filter(func(id: String) -> bool: return not p.traits.has(id))
				var offer: Array = []
				while offer.size() < 2 and not pool.is_empty():
					offer.append(pool.pop_at(_rng().randi_range(0, pool.size() - 1)))
				p.trait_offer = offer
				report.append("%s: %s ★3 — 숙련! 「%s」. 특성 하나를 골라 주세요 (영지민 창)." % [p.name, label, p.title])
			elif star == 5 and under:
				p.heir = String(master.artisan)
				report.append("%s: %s ★5 — %s의 후계자가 됐습니다 (스승 효과 절반)." % [p.name, label, master.name])
			else:
				report.append("%s: %s ★%d" % [p.name, label, star])


## 숙련 특성 고르기 (C-054): 제안된 2개 중 하나
func choose_trait(p: Dictionary, trait_id: String) -> bool:
	if not (p.get("trait_offer", []) as Array).has(trait_id):
		return false
	p.traits.append(trait_id)
	p.trait_offer = []
	if trait_id == "handy" and not p.skills.is_empty():
		var first: String = p.skills.keys()[0]
		p.skills[first] = mini(int(p.skills[first]) + 1, _rules().skill_star_max)
	return true


## 장인 종류 이름 (「?」면 아직 모름)
func grade_text(p: Dictionary) -> String:
	if String(p.get("artisan", "")) != "":
		return "장인 · " + String(_rules().artisans.get(p.artisan, [p.artisan])[0])
	if String(p.get("heir", "")) != "":
		return "후계자 (%s)" % String(_rules().artisans.get(p.heir, [p.heir])[0])
	if String(p.get("grade", "")) == "skilled":
		return "숙련"
	return "보통"


func seated(uid: int, phase: String = "") -> Array[Dictionary]:
	return people.filter(func(p: Dictionary) -> bool: return p.job != "idle" and p.work == uid and (phase == "" or works_in(p, phase)))


## 목수 작업장 칸에 앉은 목수 (phase: "day" 낮 · "night" 밤 · "" 전부)
func builders(phase: String = "") -> Array[Dictionary]:
	return people.filter(func(p: Dictionary) -> bool: return p.job == "build" and (phase == "" or works_in(p, phase)))


## 공사하는 사람 (C-052): 목수 → 목수가 없으면 노는 영지민 아무나 → 그도 없으면 쉬는 근무 영지민 (깨어 있고 피로 80 아래). 다 없으면 []
func build_crew(phase: String = "day") -> Array[Dictionary]:
	var crew: Array[Dictionary] = builders(phase)
	if not crew.is_empty():
		return crew
	crew = people.filter(func(p: Dictionary) -> bool: return p.job == "idle" and can_work_today(p) and works_in(p, phase))
	if not crew.is_empty():
		return crew
	return people.filter(func(p: Dictionary) -> bool: return String(p.get("shift", "day")) == "rest" and can_rest_work(p, phase) and not is_sick(p) and p.blood_vol > _rules().severe_anemia_threshold)


## 목수가 아닌데 공사를 돕는 사람인가 (노는 · 쉬는 영지민, C-052)
func helps_build(p: Dictionary, phase: String = "day") -> bool:
	return p.job != "build" and builders(phase).is_empty() and build_crew(phase).has(p)


## 이 때(낮·밤)에 일하는가: 근무 (낮·밤·연속·쉬기) + 피로 (80↑ · 쓰러짐 · 쓰러진 다음 날 오전이면 못 함)
func works_in(p: Dictionary, phase: String) -> bool:
	var shift: String = p.get("shift", "day")
	return (shift == phase or shift == "both") and can_rest_work(p, phase) and not is_sick(p)


## 날생선 · 날고기로 배탈 (C-024): sick_until (날 × 10000 + 분)까지 일 못 함
func is_sick(p: Dictionary) -> bool:
	var t: TerritoryLogic = _terr()
	return t != null and t.day * 10000 + t.minute < int(p.get("sick_until", -1))


## 지금 깨어 있나 (낮 시계 안에서): 쓰러짐 · 밤 근무 낮잠 · 쓰러진 다음 날 오전이면 잠
func awake(p: Dictionary) -> bool:
	var r: TerritoryRules = _rules()
	var t: TerritoryLogic = _terr()
	if p.get("down", false) or t.holiday_day == t.day:  # 교단의 진격 「영지민을 숨긴다」 다음 날 (C-050)
		return false
	if String(p.get("shift", "day")) == "night" and t.minute < r.night_hours * 60:
		return false
	return not (int(p.get("late_day", -1)) == t.day and t.minute < r.collapse_late_hours * 60)


## 피로 때문에 못 일하는가 (residents.md 7-2): 쓰러져 자는 중 · 피로 80↑ · (낮이면) 쓰러진 다음 날 오전 (06:00 + 6시간까지)
func can_rest_work(p: Dictionary, phase: String = "") -> bool:
	var r: TerritoryRules = _rules()
	if p.get("down", false) or int(p.get("fatigue", 0)) >= r.rest_stop:
		return false
	if phase == "day":
		var t: TerritoryLogic = _terr()
		if t != null and int(p.get("late_day", -1)) == t.day and t.minute < r.collapse_late_hours * 60:
			return false
	return true

## 건물 산출에 곱하는 칸 영지민 효율 (칸에 앉은 사람이 없으면 1.0)
func labor_mult(uid: int, phase: String = "day") -> float:
	var hands: Array[Dictionary] = seated(uid, phase)
	if hands.is_empty():
		return 1.0
	var total: float = 0.0
	for p in hands:
		total += efficiency(p)
	return total / hands.size()


# ── 기분·공포 (residents.md 4·5장) ────────────────────

func _memory(key: String, text: String, value: int, days: int) -> Dictionary:
	return {"key": key, "text": text, "value": value, "days": days}


## 며칠짜리 기억 하나 (값·날은 rules.mood_values / mood_days, value로 덮어쓸 수 있음)
func add_memory(p: Dictionary, key: String, value: Variant = null, days: int = -1) -> void:
	var r: TerritoryRules = _rules()
	var v: int = int(value) if value != null else int(r.mood_values.get(key, 0))
	var d: int = days if days >= 0 else int(r.mood_days.get(key, 2))
	for m: Dictionary in p.memories:
		if m.key == key:  # 같은 기억은 새로 고침
			m.value = v
			m.days = d
			return
	p.memories.append(_memory(key, MEMORY_TEXT.get(key, key), v, d))


## 글이 정해진 기억 (음식 기분 「갓 구운 빵」 · 「또 귀리죽이야」 · 「배탈」, C-024). 같은 key는 새로 고침
func add_memory_text(p: Dictionary, key: String, text: String, value: int, days: int) -> void:
	for m: Dictionary in p.memories:
		if m.key == key:
			m.text = text
			m.value = value
			m.days = days
			return
	p.memories.append(_memory(key, text, value, days))


func add_memory_all(key: String, value: Variant = null, days: int = -1) -> void:
	for p in people:
		add_memory(p, key, value, days)


## 공포 올리기 (겁쟁이 ×1.5, 뱀파이어 숭배자는 공포 대신 충성)
func add_fear(p: Dictionary, amount: int) -> void:
	if amount > 0 and has_trait(p, "worshipper"):
		p.loyalty = clampi(p.loyalty + amount, 0, 100)
		return
	var scaled: int = roundi(amount * (1.5 if amount > 0 and has_trait(p, "coward") else 1.0))
	p.fear = clampi(p.fear + scaled, 0, 100)


func add_fear_all(amount: int) -> void:
	for p in people:
		add_fear(p, amount)


## 이 영지민의 기분 이유 목록 [{text, value}] (상태창의 중심)
func mood_reasons(p: Dictionary) -> Array[Dictionary]:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	var v: Dictionary = r.mood_values
	var list: Array[Dictionary] = []
	if p.satiety <= 0:
		list.append({"text": "굶주림", "value": v.starving})
	elif p.satiety >= r.fed_threshold:
		list.append({"text": "배부름" + (" (대식가)" if has_trait(p, "glutton") else ""), "value": v.fed + (v.glutton_fed if has_trait(p, "glutton") else 0)})
	if int(p.fatigue) >= r.rest_stop:
		list.append({"text": "너무 지침", "value": v.tired})
	elif int(p.fatigue) <= r.rest_good:
		list.append({"text": "잘 잠", "value": v.slept})
	if p.blood_vol <= r.severe_anemia_threshold:
		list.append({"text": "심한 빈혈", "value": v.severe_anemia})
	elif p.blood_vol <= r.anemia_threshold:
		list.append({"text": "빈혈", "value": v.anemia})
	list.append_array(place_reasons(p))
	if p.race == "dwarf":
		if t.count_built("canteen") > 0 and not t.castle.dwarf_table and people.any(func(o: Dictionary) -> bool: return o.race != "dwarf"):
			list.append({"text": "다른 종족과 같은 식당", "value": v.dwarf_table})
		if p.work != 0 and ["smithy", "quarry", "mine"].has(t.by_uid(p.work).get("id", "")):
			list.append({"text": "대장간·채석장·광산 일", "value": v.dwarf_work})
	if p.race == "werewolf" and t.is_full_moon():
		list.append({"text": "보름", "value": v.full_moon_wolf})
	for m: Dictionary in p.memories:
		list.append({"text": "%s (%d일)" % [m.text, m.days], "value": m.value})
	return list


## 사는 자리 때문에 생기는 기분 이유 (residents.md 4장 반경 효과): 식당·우물·광장·교수대·성 이웃·사냥막(늑대인간)
func place_reasons(p: Dictionary) -> Array[Dictionary]:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	var v: Dictionary = r.mood_values
	var list: Array[Dictionary] = []
	var home: Vector2 = home_center(p)
	var canteen: Dictionary = t.nearest_built("canteen", home, r.canteen_radius)
	if not canteen.is_empty():
		list.append({"text": "식당이 가까움", "value": v.canteen_good if t.efficiency(canteen) >= 1.5 else v.canteen})
	if not t.nearest_built("well", home, t.rules.well_radius).is_empty():
		list.append({"text": "우물이 가까움", "value": v.well})
	if not t.nearest_built("plaza", home, r.plaza_radius).is_empty():
		list.append({"text": "광장이 가까움", "value": v.plaza})
	if not t.nearest_built("gallows", home, r.gallows_radius).is_empty():
		list.append({"text": "교수대가 보임", "value": v.gallows})
	if p.home != 0:  # 집 종류 (C-020): 움막 「비가 샘」 · 공동 숙소 「코 고는 소리」
		var kind: Array = r.home_mood.get(String(t.by_uid(p.home).get("id", "")), [])
		if not kind.is_empty():
			list.append({"text": String(kind[0]), "value": int(kind[1])})
	# C-022: 영주 집 가까이 산다고 기분이 떨어지는 규칙 (예전 「뱀파이어 이웃」 −3 · 신자 −5)은 없앰
	if p.race == "werewolf" and not t.nearest_built("hunting_lodge", home, 6.0).is_empty():
		list.append({"text": "사냥막 근처 집", "value": v.lodge_wolf})
	# 뱀파이어 건물 (C-011): 박쥐 똥 · 섬뜩하게 아름다움 · 구울 이웃 · 피의 분수 · 축축함 (같은 건물은 한 번만)
	var seen: Dictionary = {}
	var decor: int = 0
	var decor_names: PackedStringArray = []
	for src: Dictionary in t.aura_sources():
		var data: BuildingData = src.data
		if data.aura_mood == 0 or not (src.global or home.distance_to(src.center) <= data.aura_radius):
			continue
		if data.category == "decor":  # 장식 (C-044): 화단 · 가로등 · 조각상은 겹치면 더함, 최대 +6
			decor += data.aura_mood
			if not decor_names.has(data.aura_text):
				decor_names.append(data.aura_text)
			continue
		if seen.has(src.id):
			continue
		seen[src.id] = true
		if src.id == "blood_fountain" and has_trait(p, "worshipper"):
			list.append({"text": "피의 분수 (숭배자)", "value": r.fountain_worship_mood})
		else:
			list.append({"text": data.aura_text, "value": data.aura_mood})
	if decor != 0:
		list.append({"text": " · ".join(decor_names), "value": mini(decor, r.decor_mood_cap)})
	if t.smells_swamp(home):  # 보라 늪 가장자리 (C-018)
		list.append({"text": "늪 냄새", "value": r.swamp_smell_mood})
	return list


## 뱀파이어 건물 때문에 더해지는 공포 (구울 우리 · 피의 분수 · 심문실, C-011)
func aura_fear(p: Dictionary) -> int:
	var total: int = 0
	var seen: Dictionary = {}
	var home: Vector2 = home_center(p)
	for src: Dictionary in _terr().aura_sources():
		var data: BuildingData = src.data
		if data.aura_fear == 0 or seen.has(src.id) or not (src.global or home.distance_to(src.center) <= data.aura_radius):
			continue
		seen[src.id] = true
		total += data.aura_fear
	return total


func mood(p: Dictionary) -> int:
	var total: int = _rules().mood_base
	for reason in mood_reasons(p):
		total += int(reason.value)
	return clampi(total, 0, 100)


## 공포 = 개인 공포 + 지금 상태 (C-022: 영주 집 가까이 +5는 없앰)
func fear_of(p: Dictionary) -> int:
	var extra: int = 0
	extra += aura_fear(p)
	var t: TerritoryLogic = _terr()
	if t != null:
		extra += t.edict_fear()  # 칙령 철의 통금 · 피의 세금 (C-047)
	return clampi(p.fear + extra, 0, 100)


## 개인 효율 (residents.md 4·5장): 기분·빈혈·공포·특성. 심한 빈혈이면 0
func efficiency(p: Dictionary) -> float:
	var r: TerritoryRules = _rules()
	if p.blood_vol <= r.severe_anemia_threshold:
		return 0.0
	var eff: float = 1.0
	var m: int = mood(p)
	if m >= r.mood_high:
		eff += r.eff_mood_high
	elif m <= r.mood_low:
		eff += r.eff_mood_low
	if p.blood_vol <= r.anemia_threshold:
		eff += r.eff_anemia
	if fear_of(p) >= r.fear_freeze:
		eff += r.eff_fear_freeze
	if not can_rest_work(p):
		return 0.0
	var stage: int = r.fatigue_stage(int(p.fatigue))  # 피로 4단계 (C-052): 지침 −10% · 녹초 −30%
	if stage >= 1 and stage <= 2:
		eff -= r.fatigue_resident_cut[stage]
	if has_trait(p, "diligent"):
		eff += r.eff_diligent
	if _terr().life != null and _terr().life.charmed(p):  # 창가의 눈빛 (C-031 ⑥)
		eff += r.gaze_speed
	if has_trait(p, "lazy"):
		eff -= r.eff_diligent
	return maxf(eff, 0.0)


func average_mood() -> int:
	if people.is_empty():
		return _rules().mood_base
	var total: int = 0
	for p in people:
		total += mood(p)
	return roundi(float(total) / people.size())


func average_fear() -> int:
	if people.is_empty():
		return 0
	var total: int = 0
	for p in people:
		total += fear_of(p)
	return roundi(float(total) / people.size())


# ── 위치 (지도·반경) ──────────────────────────────────

func home_center(p: Dictionary) -> Vector2:
	var t: TerritoryLogic = _terr()
	var b: Dictionary = t.by_uid(p.home) if p.home != 0 else {}
	return t.center_of(b) if not b.is_empty() else t.castle_center()


## 성 반경 6칸 안에 사는가 (성 안에 살면 당연히)
func near_castle(p: Dictionary) -> bool:
	return p.home == 0 or home_center(p).distance_to(_terr().castle_center()) <= _rules().castle_radius


## 일터 (앉은 칸 건물, 건축 · 채집은 공사 · 캐는 자리, 없으면 집)
func work_center(p: Dictionary) -> Vector2:
	var t: TerritoryLogic = _terr()
	if p.work != 0:
		var b: Dictionary = t.by_uid(p.work)
		if not b.is_empty():
			return t.center_of(b)
	if p.job == "build" or helps_build(p):
		var sites: Array[Vector2] = t.work_sites()
		if not sites.is_empty():
			return sites[p.id % sites.size()]
	return home_center(p)


## 지금 하는 일 (상태창·지도)
func activity(p: Dictionary) -> String:
	if p.get("down", false):
		return "쓰러져 자는 중 (내일 오전 일 못 함)"
	if int(p.fatigue) >= _rules().rest_stop:
		return "너무 지쳐 쉬는 중 (피로 %d)" % int(p.fatigue)
	var t: TerritoryLogic = _terr()
	if int(p.get("late_day", -1)) == t.day and t.minute < _rules().collapse_late_hours * 60:
		return "어제 쓰러져서 오전엔 누워 있음"
	match String(p.get("shift", "day")):
		"night":
			return "자는 중 (밤 근무)"
		"rest":
			return "쉬는 중"
	if p.donated_today:
		return "헌혈 휴식"
	if p.satiety <= 0:
		return "굶는 중"
	match p.job:
		"build":
			return "일하는 중 (목수: 공사 · 재료 나르기)"
		"gather", "food", "cook", "tax", "owner":
			return "일하는 중 (%s: %s)" % [JOB_TEXT[p.job], TerritoryLogic.building_data(_terr().by_uid(p.work).get("id", "house")).display_name]
	if helps_build(p) and t.under_construction() > 0:
		return "노는 중 → 공사 돕는 중 (목수가 없음)"
	return IDLE_TEXT.get(idle_reason(p), "노는 중") + ("" if p.blood_vol > _rules().severe_anemia_threshold else " (심한 빈혈)")


## 일 이름 (상태창 · 목록 · 칸 툴팁): "목수 (목수 작업장)" · "채집 (벌목장)" · "요리 (식당)" · "노는 중" · "휴식 (…)"
func job_text(p: Dictionary) -> String:
	if p.job == "idle":
		var reason: String = idle_reason(p)
		return String(IDLE_TEXT.get(reason, "노는 중"))
	if p.work != 0:
		return "%s (%s)" % [JOB_TEXT[p.job], TerritoryLogic.building_data(_terr().by_uid(p.work).get("id", "house")).display_name]
	return String(JOB_TEXT[p.job])


# ── 하루 ──────────────────────────────────────────────

## 한 사람의 하루 식량 (대식가 ×1.5)
func food_of(p: Dictionary) -> float:
	return _rules().food_per_resident * (1.5 if has_trait(p, "glutton") else 1.0)


## 하루 식량 (대식가 ×1.5)
func food_need() -> float:
	var need: float = _rules().food_per_child * children.size()
	for p in people:
		need += _rules().food_per_resident * (1.5 if has_trait(p, "glutton") else 1.0)
	return need


## 헌혈 (병원): 자리 수만큼 정책 기준 이상인 영지민 → 피. {blood: int, count: int}
func donate(slots: int) -> Dictionary:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	var threshold: int = int(r.donation_policies.get(policy, 60))
	var candidates: Array[Dictionary] = people.filter(func(p: Dictionary) -> bool:
		return p.donate != "exclude" and t.day > p.rest_until and (p.blood_vol >= threshold or p.donate == "priority") and p.blood_vol > r.severe_anemia_threshold)
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa: int = (1000 if a.donate == "priority" else 0) + a.blood_vol
		var pb: int = (1000 if b.donate == "priority" else 0) + b.blood_vol
		return pa > pb if pa != pb else a.id < b.id)
	var total: float = 0.0
	var count: int = 0
	for p in candidates.slice(0, slots):
		var taste: float = float(r.taste_mult.get(p.taste, 1.0))
		if p.taste == "rare" and t.count_on("blood_distillery") > 0:
			taste *= r.rare_blood_distill_mult  # 피 증류소 (C-011)
		var bath: float = r.bath_donation if int(p.get("bath_day", -1)) == t.day else 0.0  # 목욕탕 (C-044)
		var fountain: float = r.fountain_donation if t.buildings.any(func(fb: Dictionary) -> bool: return fb.id == "donor_fountain" and int(fb.days_left) == 0 and t.center_of(fb).distance_to(home_center(p)) <= r.fountain_radius) else 0.0  # 피의 분수 (설계도, C-054)
		total += r.donation_blood * taste * (1.0 + bath + fountain) * t.edict_donation_mult()
		p.blood_vol = maxi(p.blood_vol - r.donation_cost, 0)
		p.donations += 1
		p.donated_today = true
		count += 1
		if has_trait(p, "worshipper"):
			add_memory(p, "worship_donated")
			p.loyalty = clampi(p.loyalty + 2, 0, 100)
			_write_log(p, "worshipper_donated")
		else:
			if not t.secret.kind_path():  # 자애의 길: 헌혈해도 기분 안 상함 (C-057)
				add_memory(p, "donated")
			_write_log(p, "donated")
		if policy == "squeeze":
			add_fear(p, r.squeeze_fear)
		if p.donations % 3 == 0:  # 가족이 3번째 헌혈마다 기분 −
			for id: int in p.family:
				var other: Dictionary = by_id(id)
				if not other.is_empty():
					add_memory(other, "family_donated")
	return {"blood": roundi(total), "count": count}


## 혈액량·건강 (낮이 끝날 때). fed = 오늘 끼니를 거르지 않았나.
## 포만감은 먹을 때 (배고프면 알아서, Kitchen · C-024)와 시간마다(fatigue_hour · night_sleep), 피로도도 시간마다 (C-020)
func daily_needs(fed: bool) -> void:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	for p in people:
		var near_canteen: bool = not t.nearest_built("canteen", home_center(p), r.canteen_radius).is_empty()
		var regen: int = r.blood_regen_canteen if fed and near_canteen else r.blood_regen
		regen += r.blood_regen_trait if has_trait(p, "sturdy") else (-r.blood_regen_trait if has_trait(p, "frail") else 0)
		p.blood_vol = clampi(p.blood_vol + regen, 0, 100)
		var health: int = 3 + (3 if t.count_built("hospital") > 0 else 0)
		if not fed:
			health = -5
			_write_log(p, "starving")
		if p.blood_vol <= r.severe_anemia_threshold:
			health -= 5
		p.health = clampi(p.health + health, 0, 100)


## 하루 끝: 기억 줄이기, 다툼, 떠남, 쓰러짐. 보고 문장
func end_of_day(report: Array[String]) -> void:
	var r: TerritoryRules = _rules()
	var rng: RandomNumberGenerator = _rng()
	# 다툼: 기분 30↓ 앙숙끼리
	var fought: Dictionary = {}
	for p in people:
		for id: int in p.rivals:
			var other: Dictionary = by_id(id)
			if other.is_empty() or fought.has(p.id) or fought.has(id):
				continue
			if mood(p) <= r.mood_low and mood(other) <= r.mood_low and rng.randf() < r.fight_chance:
				fought[p.id] = true
				fought[id] = true
				for who in [p, other]:
					who.health = maxi(who.health - 5, 0)
					add_memory(who, "fight")
				_write_log(p, "fight", other.name)
				_write_log(other, "fight", p.name)
				report.append("%s와(과) %s가 다퉜습니다. 둘 다 코피. 아까운 피입니다." % [p.name, other.name])
	for p in people.duplicate():
		for m: Dictionary in p.memories.duplicate():
			m.days -= 1
			if m.days <= 0:
				p.memories.erase(m)
		p.donated_today = false
		if p.health <= 0:
			report.append("%s가 쓰러져 일어나지 못했습니다. 세바스가 조용히 삽을 챙겼습니다." % p.name)
			_grieve(p, "family_died")
			remove(p)
			continue
		if mood(p) <= r.leave_mood:
			p.low_days += 1
		else:
			p.low_days = 0
		var t: TerritoryLogic = _terr()
		# 칙령 「철의 통금」 (C-055): 떠나는 영지민 −50% = 떠나기까지 두 배 오래
		var leave_cut: float = t.edict_set.value2("iron_curfew") / 100.0 if t != null else 0.0
		var leave_days: int = roundi(r.leave_days / maxf(1.0 - leave_cut, 0.1))
		var blocked_fear: int = r.leave_blocked_fear
		if p.low_days >= leave_days:
			if fear_of(p) >= blocked_fear:
				if p.low_days == leave_days:
					report.append("%s는 떠나고 싶어 하지만 무서워서 못 떠납니다. 밤마다 짐을 쌌다 풉니다." % p.name)
			else:
				report.append("%s가 영지를 떠났습니다. (기분 %d가 %d일째)" % [p.name, mood(p), p.low_days])
				remove(p)


## 가족에게 슬픈 기억
func _grieve(p: Dictionary, key: String) -> void:
	for id: int in p.family:
		var other: Dictionary = by_id(id)
		if not other.is_empty():
			add_memory(other, key)


## 기분 나쁜 순으로 n명 떠남 (3일 굶주림)
func leave_unhappiest(n: int) -> Array[String]:
	var sorted: Array[Dictionary] = people.duplicate()
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return mood(a) < mood(b))
	var names: Array[String] = []
	for p in sorted.slice(0, n):
		names.append(p.name)
		remove(p)
	return names


func _write_log(p: Dictionary, key: String, arg: String = "") -> void:
	var lines: Array = table.logs.get(key, [])
	if lines.is_empty():
		return
	var line: String = String(lines[_rng().randi_range(0, lines.size() - 1)])
	if line.contains("%s"):
		line = line % arg
	p.log.append("%d일: %s" % [_terr().day, line])
	while p.log.size() > 5:
		p.log.pop_front()


func write_log(p: Dictionary, key: String, arg: String = "") -> void:
	_write_log(p, key, arg)


## 일지에 그대로 한 줄 (의심 단계 소문 · 공공연한 비밀, C-020)
func add_log(p: Dictionary, line: String) -> void:
	p.log.append("%d일: %s" % [_terr().day, line])
	while p.log.size() > 5:
		p.log.pop_front()


## 사는 곳 짧게: "오두막" · "노숙"
func place_text_short(p: Dictionary) -> String:
	var b: Dictionary = _terr().by_uid(int(p.home)) if int(p.home) != 0 else {}
	return TerritoryLogic.building_data(b.id).display_name if not b.is_empty() else "노숙"


# ── 구울 (thralls.md 4장) ─────────────────────────────

## 오늘 일할 수 있는 구울 수 (굶은 구울은 쉼)
func working_ghouls() -> int:
	return ghouls.filter(func(g: Dictionary) -> bool: return g.fed).size()


func add_ghoul(name: String, former: String) -> Dictionary:
	var g: Dictionary = {"id": next_id, "name": name, "former": former, "hungry_days": 0, "fed": true}
	next_id += 1
	ghouls.append(g)
	return g


## 구울 식사 결과 (해 질 녘). fed_count명만 먹음 → 나머지 굶주림, 3일이면 날뜀
func feed_ghouls(fed_count: int, report: Array[String]) -> void:
	var r: TerritoryRules = _rules()
	for i in ghouls.size():
		var g: Dictionary = ghouls[i]
		g.fed = i < fed_count
		g.hungry_days = 0 if g.fed else g.hungry_days + 1
	for g in ghouls.duplicate():
		if g.hungry_days >= r.ghoul_rampage_days and _terr().count_on("ghoul_pen") == 0 and not g.get("rampage", false):  # 구울 우리가 있으면 안 날뜀 (C-011)
			g.rampage = true  # 다음 날 낮 전투 사건 「날뛰는 구울」 (C-017): 영주가 가서 말려야 함
			report.append("굶주린 구울 %s의 눈이 뒤집혔습니다. 내일 낮에 날뛸 겁니다." % g.name)



# ── 저장 ──────────────────────────────────────────────

func to_dict() -> Dictionary:
	return {"people": people.duplicate(true), "children": children.duplicate(true), "ghouls": ghouls.duplicate(true), "next_id": next_id, "policy": policy}


func load_dict(d: Dictionary) -> void:
	people.clear()
	ghouls.clear()
	children.clear()
	for raw: Dictionary in d.get("children", []):
		children.append({"id": int(raw.id), "name": String(raw.name), "gender": String(raw.get("gender", "m")), "mother": int(raw.get("mother", 0)),
			"father": int(raw.get("father", 0)), "born_day": int(raw.get("born_day", 0)), "satiety": int(raw.get("satiety", 70))})
	next_id = int(d.get("next_id", 1))
	policy = String(d.get("policy", "normal"))
	for raw: Dictionary in d.get("people", []):
		people.append(normalize_person(raw))
	for raw: Dictionary in d.get("ghouls", []):
		ghouls.append({"id": int(raw.id), "name": String(raw.name), "former": String(raw.get("former", "")), "hungry_days": int(raw.get("hungry_days", 0)),
			"fed": bool(raw.get("fed", true))})


## JSON에서 읽은 영지민 한 명을 정리 (수가 float로 옴 · 예전 저장 값 바꾸기). 면접 지원자(GateLogic)도 씀
func normalize_person(raw: Dictionary) -> Dictionary:
	var p: Dictionary = raw.duplicate(true)
	if not p.has("fatigue"):  # 예전 저장: 수면(높을수록 좋음) → 피로도 (C-020)
		p.fatigue = clampi(100 - int(p.get("sleep", 70)), 0, 100)
	p.erase("sleep")
	if not p.has("gender"):  # 예전 저장: 성별이 없었음 → id로 반반
		p.gender = "m" if int(p.get("id", 0)) % 2 == 1 else "f"
	p.down = bool(p.get("down", false))
	p.late_day = int(p.get("late_day", -1))
	for key in ["id", "home", "work", "satiety", "fatigue", "blood_vol", "health", "fear", "loyalty", "donations", "low_days", "petition_day", "rest_until"]:
		p[key] = int(p.get(key, 0))
	p.sick_until = int(p.get("sick_until", -1))
	if p.has("birth_day"):
		p.birth_day = int(p.birth_day)
	p.last_meals = Array(p.get("last_meals", [])).map(func(x: Variant) -> String: return String(x))
	for key in []:
		p[key] = int(p.get(key, 0))
	for kind in ["family", "friends", "rivals"]:
		var ids: Array = []
		for id in p.get(kind, []):
			ids.append(int(id))
		p[kind] = ids
	var skills: Dictionary = {}
	for key: String in p.get("skills", {}):
		skills[key] = int(p.skills[key])
	p.skills = skills
	var exp: Dictionary = {}  # 일 경험 (C-054)
	for key: String in p.get("exp", {}):
		exp[key] = int(p.exp[key])
	p.exp = exp
	var memories: Array = []
	for m: Dictionary in p.get("memories", []):
		memories.append({"key": String(m.key), "text": String(m.text), "value": int(m.value), "days": int(m.days)})
	p.memories = memories
	p.donated_today = bool(p.get("donated_today", false))
	p.ghoul_candidate = bool(p.get("ghoul_candidate", false))
	p.shift = String(p.get("shift", "day"))
	p.work_pref = int(p.get("work_pref", 0))
	p.home_pref = int(p.get("home_pref", 0))
	if p.get("job_pref", "") == "rest":  # 예전 "쉬게 하기" → 근무 쉬기
		p.job_pref = ""
		p.shift = "rest"
	return p


## 예전 저장의 일 (C-020 전: "worker" · "hand" · 자동) → 일 4종 (건물을 다 불러온 뒤 TerritoryLogic.from_dict가 부름). "worker" = 건축, "hand" = 그 건물 칸의 일, 자동이면 그날 하던 일 그대로
func upgrade_old_job(p: Dictionary) -> void:
	var pref: String = String(p.get("job_pref", ""))
	var job: String = String(p.get("job", "idle"))
	if pref == "owner" and int(p.get("work_pref", 0)) != 0:  # 2026-12-09: 식당 주인 → 요리 · 징세소 주인 → 세금
		var seat_b: Dictionary = _terr().by_uid(int(p.work_pref))
		if not seat_b.is_empty():
			p.job_pref = TerritoryLogic.building_data(seat_b.id).owner_job()
			pref = String(p.job_pref)
			if job == "owner":
				p.job = pref
				job = pref
	if JOBS.has(pref) or (pref == "" and p.has("job") and not ["worker", "hand"].has(job)):
		if not JOBS.has(job):
			p.job = "idle"
		if int(p.get("work_pref", 0)) == 0 or _terr().by_uid(int(p.work_pref)).is_empty():  # C-052: 칸 없는 건축 · 채집 · 식량 → 노는 영지민
			p.job_pref = ""
			p.work_pref = 0
			p.job = "idle"
		return
	var t: TerritoryLogic = _terr()
	var kind_of: Callable = func(uid: int) -> String:
		var b: Dictionary = t.by_uid(uid)
		return "build" if b.is_empty() else TerritoryLogic.building_data(b.id).slot_kind()
	match pref:
		"worker":
			p.job_pref = "build"
			p.work_pref = 0
		"hand":
			p.job_pref = kind_of.call(int(p.get("work_pref", 0)))
		"idle":
			p.job_pref = ""
			p.work_pref = 0
		_:
			if job == "hand":
				p.work_pref = int(p.get("work", 0))
				p.job_pref = kind_of.call(p.work_pref)
			else:
				p.job_pref = "build"
	if int(p.get("work_pref", 0)) == 0:  # C-052: 칸 없는 일은 없음 → 노는 영지민
		p.job_pref = ""
	p.job = "idle"


# ── 근무·수면 (residents.md 7-1) ──────────────────────

## 근무 이름 (상태창·목록)
const SHIFT_TEXT: Dictionary = {"day": "낮 근무", "night": "밤 근무", "both": "연속 근무", "rest": "쉬기"}


## 근무 시작 (낮 06:00): 오늘 낮 근무에 드는지 정해 둠 (중간에 근무를 바꿔도 오늘은 그대로, logistics)
func start_shift(phase: String) -> void:
	for p in people:
		p.on_shift = (String(p.get("shift", "day")) in [phase, "both"])


## 영지민 낮 한 시간 (06:00부터 h번째)이 지남 — 피로도 (residents.md 7-2, C-020).
## 일하면 +3 (100이면 그 자리에서 쓰러져 잠 → 다음 날 오전 일 못 함) · 쓰러져 자면 노숙만큼 회복 ·
## 밤 근무 영지민은 06:00~14:00 낮잠, 「쉬기」 근무 · 쓰러진 다음 날 오전은 집에서 잠. 근무 시간이 끝나면 다 같이 잠 (C-039)
func fatigue_hour(h: int) -> void:
	var r: TerritoryRules = _rules()
	var t: TerritoryLogic = _terr()
	for p in people:
		if p.get("down", false):
			p.fatigue = maxi(int(p.fatigue) - r.sleep_rough, 0)
			p.satiety = maxi(int(p.satiety) - r.satiety_sleep_hour, 0)
			continue
		var shift: String = String(p.get("shift", "day"))
		var late: bool = int(p.get("late_day", -1)) == t.day and h < r.collapse_late_hours
		var asleep: bool = false
		if (shift == "day" or shift == "both") and p.get("on_shift", true) and not late and int(p.fatigue) < r.rest_stop:
			if not t.life.charmed(p) and not t.life.evening():  # 눈빛 받은 사람 · 모닥불 시간엔 안 지침 (C-031)
				p.fatigue = int(p.fatigue) + r.rest_work_hour
			if p.fatigue >= 100:
				collapse(p)
		elif shift == "rest" or late or (shift == "night" and h < r.night_hours):
			p.fatigue = maxi(int(p.fatigue) - sleep_rate(p), 0)
			asleep = true
		# 포만감 (residents.md 7-3): 깨어 있으면 −2, 자면 −1
		p.satiety = maxi(int(p.satiety) - (r.satiety_sleep_hour if asleep else r.satiety_awake_hour), 0)
	for c in children:
		c.satiety = maxi(int(c.satiety) - r.satiety_awake_hour, 0)


## 피로 100: 그 자리에서 쓰러져 잠 (오늘 남은 시간 일 안 함, 다음 날 오전도 못 함)
func collapse(p: Dictionary) -> void:
	p.fatigue = 100
	p.down = true
	p.late_day = _terr().day + 1
	_write_log(p, "collapsed")


## 이 영지민이 오늘 밤 노숙하나 (집 없음, C-020)
func sleeps_rough(p: Dictionary) -> bool:
	return p.home == 0


## 잠 회복 (시간당): 집마다 (오두막 −7 · 움막 · 공동 숙소 −5 · 큰 집 −7) · 노숙 −3, 게으름 −1 더
func sleep_rate(p: Dictionary, rough: bool = false) -> int:
	var r: TerritoryRules = _rules()
	var rate: int = r.sleep_rough
	if not rough and p.home != 0:
		rate = int(r.sleep_recovery.get(String(_terr().by_uid(p.home).get("id", "")), r.sleep_rough))
	return rate + (r.sleep_lazy if has_trait(p, "lazy") else 0)


## 밤잠 (bed = 재운 시각 = 근무가 끝난 시각, 06:00부터 분: 22:00 = 960 · 08:00 = 120 → 다음 06:00까지, C-039).
## 밤 근무 영지민은 22:00~06:00 일함 (+3 × 8시간). 나머지는 집에서 잠, 집이 없거나 · 쓰러졌으면 그 자리에서 (노숙 회복, 기분 −5 「바닥에서 잠」).
## 돌려줌: {rough: 노숙한 이름들, down: 밤새 일하다 쓰러진 이름들}
func night_sleep(bed: int) -> Dictionary:
	var r: TerritoryRules = _rules()
	var hours: float = maxf(24 * 60 - bed, 0) / 60.0
	var rough_names: Array[String] = []
	var down_names: Array[String] = []
	for p in people:
		p.slept_home = false
		p.bed_fatigue = int(p.fatigue)
		if works_in(p, "night"):
			p.satiety = maxi(int(p.satiety) - roundi(r.satiety_awake_hour * hours), 0)
			p.fatigue = int(p.fatigue) + r.rest_work_hour * r.night_hours
			if p.fatigue >= 100:
				p.fatigue = 100
				p.late_day = _terr().day  # 밤이 지나 이미 다음 날
				down_names.append(String(p.name))
				_write_log(p, "collapsed")
			continue
		var rough: bool = p.get("down", false) or sleeps_rough(p)
		p.fatigue = maxi(int(p.fatigue) - roundi(sleep_rate(p, rough) * hours), 0)
		p.satiety = maxi(int(p.satiety) - roundi(r.satiety_sleep_hour * hours), 0)
		p.down = false
		p.slept_home = not rough
		if rough:
			add_memory(p, "slept_rough")
			rough_names.append(String(p.name))
	for c in children:
		c.satiety = maxi(int(c.satiety) - roundi(r.satiety_sleep_hour * hours), 0)
	return {"rough": rough_names, "down": down_names}


# ── 집과 아이 (residents.md 8장, C-020) ──────────────

## 집의 방마다 사는 어른 [[방 0 사람들], [방 1 …]] (id 순으로 방 정원만큼 채움. 큰 집 = 방 2개 × 2명)
func home_rooms(b: Dictionary) -> Array:
	var data: BuildingData = TerritoryLogic.building_data(b.id)
	var rooms: int = maxi(data.rooms, 1)
	var per: int = maxi(data.beds / rooms, 1)
	var living: Array[Dictionary] = residents_of(b.uid)
	living.sort_custom(func(a: Dictionary, c: Dictionary) -> bool: return a.id < c.id)
	var list: Array = []
	for i in rooms:
		list.append(living.slice(i * per, (i + 1) * per))
	return list


## 방에 남 1 + 여 1, 딱 두 명만 (♥ 짝이 맞음)
static func is_pair(room: Array) -> bool:
	return room.size() == 2 and [String(room[0].get("gender", "")), String(room[1].get("gender", ""))].has("m") \
		and [String(room[0].get("gender", "")), String(room[1].get("gender", ""))].has("f")


## 짝이 맞은 방 수 (집 창 · 영지민 패널 ♥)
func pairs_in(b: Dictionary) -> int:
	return home_rooms(b).filter(func(room: Array) -> bool: return is_pair(room)).size()


## 아이의 집 (엄마 집, 없으면 아빠 집, 둘 다 없으면 0)
func child_home(c: Dictionary) -> int:
	for key: String in ["mother", "father"]:
		var parent: Dictionary = by_id(int(c.get(key, 0)))
		if not parent.is_empty() and int(parent.home) != 0:
			return int(parent.home)
	return 0


## 이 방 어른들의 아이 (방마다 아이 상한)
func kids_of(room: Array) -> Array[Dictionary]:
	var ids: Array = room.map(func(p: Dictionary) -> int: return int(p.id))
	return children.filter(func(c: Dictionary) -> bool: return ids.has(int(c.get("mother", 0))) or ids.has(int(c.get("father", 0))))


## 이 집 아이 수
func kids_in(b: Dictionary) -> int:
	return children.filter(func(c: Dictionary) -> bool: return child_home(c) == b.uid).size()


## 밤사이 아이 (residents.md 8-2): 방에 남녀 딱 두 명 · 둘 다 그 집에서 잠 (노숙 · 쓰러짐 · 밤 근무 X) · 포만감 50↑ · 피로 80↓ (잘 때) ·
## 방의 아이 상한 미만이면 80% (한스 · 그레타의 첫 아이는 100%). 06:00 보고 문장
func births() -> Array[String]:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	var lines: Array[String] = []
	for b in t.buildings:
		if not t.is_home(b):
			continue
		var data: BuildingData = TerritoryLogic.building_data(b.id)
		var cribs: int = data.cribs / maxi(data.rooms, 1)
		for room: Array in home_rooms(b):
			if not is_pair(room) or kids_of(room).size() >= cribs:
				continue
			if room.any(func(p: Dictionary) -> bool: return not p.get("slept_home", false) or int(p.satiety) < r.birth_satiety or int(p.get("bed_fatigue", p.fatigue)) > r.birth_fatigue):
				continue
			var mother: Dictionary = room[0] if room[0].gender == "f" else room[1]
			var father: Dictionary = room[1] if room[0].gender == "f" else room[0]
			var first: bool = int(mother.id) <= 2 and int(father.id) <= 2 \
				and not bool(mother.get("had_child", false))
			if t.day - int(mother.get("birth_day", -99)) <= r.birth_rest_nights:  # 출산 쉼 3밤 (C-033)
				continue
			var chance: float = r.birth_chance_bonfire if t.bonfire_night_day == t.day - 1 else r.birth_chance
			if not first and _rng().randf() >= chance:
				continue
			var baby_gender: String = "m" if _rng().randf() < 0.5 else "f"
			var baby_name: String = table.pick_name(baby_gender, _rng())
			var c: Dictionary = {"id": next_id, "name": baby_name if baby_name != "" else "아기 %d" % next_id,
				"gender": baby_gender, "mother": mother.id, "father": father.id, "born_day": t.day, "satiety": 70}
			next_id += 1
			children.append(c)
			mother.had_child = true
			mother.birth_day = t.day
			father.had_child = true
			for parent: Dictionary in [mother, father]:
				add_memory(parent, "baby")
			lines.append("%s와 %s의 집에서 아기 울음소리가 들립니다. (%s, %s)" % [father.name, mother.name, c.name, GENDER_TEXT[c.gender]])
	if not lines.is_empty():
		lines.append("세바스: 인간은 번식이 빠릅니다. 저도 놀랐습니다.")
	return lines


## 아이가 7일 뒤 어른이 됨 (솜씨는 부모 중 하나를 닮음 ★1, 일은 아직 없음). 보고 문장
func grow_children() -> Array[String]:
	var t: TerritoryLogic = _terr()
	var lines: Array[String] = []
	for c: Dictionary in children.duplicate():
		if t.day - int(c.born_day) < _rules().child_days:
			continue
		children.erase(c)
		var parent: Dictionary = by_id(int(c.mother)) if not by_id(int(c.mother)).is_empty() else by_id(int(c.father))
		var skill: String = SKILL_IDS[0]
		if not parent.is_empty() and not parent.skills.is_empty():
			skill = String(parent.skills.keys()[_rng().randi_range(0, parent.skills.size() - 1)])
		var saved_id: int = next_id
		next_id = int(c.id)
		var p: Dictionary = make("born", "human", {"name": c.name, "gender": c.gender, "job": "", "skills": {skill: 1}})
		next_id = saved_id
		p.age = "young"
		p.satiety = int(c.satiety)
		for key: String in ["mother", "father"]:
			var o: Dictionary = by_id(int(c.get(key, 0)))
			if not o.is_empty():
				p.family.append(o.id)
				o.family.append(p.id)
		add(p)
		lines.append("%s이(가) 어른이 되었습니다. 일을 정해 주세요. (솜씨: %s ★1)" % [c.name, skill])
	return lines


## 영지민 수 (감찰 · 화면 위 인구) = 어른 영지민 + 아이. 승급 조건(영지민 20 / 70)은 어른만 (C-020 정한 것 6)
func population() -> int:
	return people.size() + children.size()


## 영지 포만감 평균 (아이 포함, screens.md ⑧-1 — 아이는 C-020 ⑤)
func average_satiety() -> int:
	if people.is_empty() and children.is_empty():
		return 0
	var total: int = 0
	for p in people + children:
		total += int(p.satiety)
	return roundi(float(total) / (people.size() + children.size()))


## 가장 나쁜 3명 (화면 위 피로 · 포만감 툴팁): key "fatigue" 높은 순 · "satiety" 낮은 순 → "피로 92 · 한스 — 노숙 중"
func worst_three(key: String) -> Array[String]:
	var list: Array[Dictionary] = people.duplicate()
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ka: int = -int(a.fatigue) if key == "fatigue" else int(a.satiety)
		var kb: int = -int(b.fatigue) if key == "fatigue" else int(b.satiety)
		return ka < kb if ka != kb else a.id < b.id)
	var lines: Array[String] = []
	for p in list.slice(0, 3):
		var note: String = activity(p)
		if key == "fatigue" and sleeps_rough(p):
			note = "집 없음 (노숙)"
		lines.append("%s %d · %s — %s" % ["피로" if key == "fatigue" else "포만감", int(p.fatigue) if key == "fatigue" else int(p.satiety), p.name, note])
	return lines


## 영지 피로도 평균 (아이 뺌, screens.md ⑧-1)
func average_fatigue() -> int:
	if people.is_empty():
		return 0
	var total: int = 0
	for p in people:
		total += int(p.fatigue)
	return roundi(float(total) / people.size())


## 밤에 짓는 사람 수 (밤·연속 근무 목수 + 배부른 구울)
func night_workers() -> int:
	var count: int = builders("night").size()
	return count + ghouls.filter(func(g: Dictionary) -> bool: return g.fed).size()


## 밤의 미사 (핏빛 예배당, C-011): 숭배자가 아닌 영지민 n명(신자 빼고)이 숭배자로, 모든 영지민 공포의 ratio만큼 충성으로. 바뀐 이름들
func chapel_mass(n: int, ratio: float) -> Array[String]:
	var names: Array[String] = []
	var pool: Array[Dictionary] = people.filter(func(p: Dictionary) -> bool: return not has_trait(p, "worshipper") and not has_trait(p, "pious"))
	for i in mini(n, pool.size()):
		var p: Dictionary = pool.pop_at(_rng().randi_range(0, pool.size() - 1))
		p.traits.append("worshipper")
		names.append(p.name)
	for p in people:
		var moved: int = floori(p.fear * ratio)
		p.fear -= moved
		p.loyalty = mini(int(p.get("loyalty", 30)) + moved, 100)
	return names
