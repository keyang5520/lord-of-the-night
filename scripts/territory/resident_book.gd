class_name ResidentBook
extends RefCounted
## 영지민 한 명씩 (residents.md) + 구울 (thralls.md 4장). TerritoryLogic이 들고 있고, 화면을 모른다.
##
## 영지민 = 사전 하나: {id, name, race, age, origin, home(건물 uid, 0 = 성), home_pref(직접 고른 집: 0 자동 · 주거지 uid · -1 성),
##   job_pref(앉은 칸의 일 = 건물이 정함 (C-052): "build" 건축공 · "gather" 채집 · "food" 식량 · "cook" 요리 · "tax" 세금 · "owner" 주인 · "" 노는 영지민), work_pref(앉을 칸 건물 uid),
##   job(오늘 실제로 하는 일: job_pref 또는 "idle"), work(앉은 칸 건물 uid), gender("m"·"f"), satiety, fatigue(피로도 0~100, 높을수록 나쁨), down(쓰러져 자는 중), late_day(그날 오전 일 못 함), blood_vol, health, loyalty, memories: [{key, text, value, days}],
##   traits: [2], skills: {솜씨 id: 별}, family/friends/rivals: [id], taste, donate(""·"exclude"·"priority"), donations,
##   donated_today, low_days, log: [문장], petition_day, rest_until}
## 영지 행복 = 영지민 기분 평균, 영지 공포 = 영지민 공포 평균 (구울·포로 제외, residents.md 2장).

const TABLE_PATH: String = "res://data/territory/residents.tres"
const SKILL_IDS: Array[String] = ["wood", "stone", "smith", "cook", "farm", "int", "build"]
## 일 (residents.md 7-1, C-020 · C-059): 모두 건물 칸에 앉아서 함 (건축 = 건축소 칸). "" = 일 없음 (쉬는 중)
const JOBS: Array[String] = ["build", "gather", "food", "cook", "tax", "owner"]
const JOB_TEXT: Dictionary = {"build": "건축공", "gather": "채집", "food": "식량", "cook": "요리", "tax": "장부", "owner": "주인", "": "노는 중"}
## 건물 하나를 맡는 일 (칸 1, 비면 그 건물이 멈춤): 요리 = 식당 · 세금 = 징세소 · 주인 = 나머지 (BuildingData.OWNER_JOB)
const OWNER_JOBS: Array[String] = ["cook", "tax", "owner"]
const IDLE_TEXT: Dictionary = {"rest": "휴식 (피로 · 빈혈 · 쉬기 근무)", "none": "노는 중", "no_seat": "노는 중 (빈 칸이 없음)", "site": "공사 중 (완공되면 일하러 감)", "hurt": "다침"}
## 성별 (residents.md 3장, C-020)
const GENDER_TEXT: Dictionary = {"m": "남", "f": "여"}
## 이름으로 찾는 이야기 인물: 떠난 뒤에도 장면에 나와 떠나보낼 수 없음 (LieThread도 같이 씀)
const STORY_NAMES: Array[String] = ["토빈", "한나", "요나스"]
## 종족별 솜씨 경향 (residents.md 6장): 드워프 돌·대장일, 늑대인간 나무·농사
const RACE_SKILLS: Dictionary = {"dwarf": ["stone", "smith"], "werewolf": ["wood", "farm"]}
## 건물 → 맞는 솜씨 (빈 칸 「+」 고르기)
## 칸 건물 → 맞는 솜씨 (빈 칸 「+」 순서 · ★ 속도). 낚시터는 낚시 솜씨가 없어 농사 (C-195, 임시 C-004)
const SKILL_FOR: Dictionary = {"canteen": "cook", "smithy": "smith", "quarry": "stone", "mine": "stone", "lumber_yard": "wood", "farm": "farm",
	"sawmill": "wood", "brick_kiln": "stone", "smelter": "smith", "bakery": "cook", "carpenter": "build",
	"mill": "farm", "smokehouse": "cook", "fishing_hut": "farm", "tax_office": "int", "mana_grinder": "smith", "alchemy_lab": "int", "herb_hut": "int"}  # C-112. 치료소의 지능은 부상 치료 시간에만 (Injuries)
## 기분 이유 이름 (기억 key → 상태창 글)
const MEMORY_TEXT: Dictionary = {"donated": "어제 사혈을 받음", "worship_donated": "사혈의 기쁨", "checkup": "영주님이 건강을 챙겨 주심", "family_donated": "가족이 사혈을 너무 자주 받음",
	"family_executed": "가족이 처형됨", "family_died": "가족을 잃음", "petition_yes": "청원이 받아들여짐",
	"petition_no": "청원이 거절됨", "stubborn_no": "청원이 거절됨 (고집쟁이)", "dismissed": "알현에서 돌려보내짐", "praised": "영주의 칭찬",
	"fight": "다툼", "prisoner_start": "갇혀 있던 기억", "todo": "세바스의 배려", "slave_start": "노예로 팔려 옴",
	"dwarf_soup": "\"수프는 수프다\"", "execution_seen": "처형을 봄", "slept_rough": "바닥에서 잠",
	"big_rat": "쥐가 크다", "organ": "오르간 소리", "noble_taste": "귀족의 맛", "garlic_gone": "마늘 수프가 사라짐"}

## 태도 7종 (C-158, residents.md 4-1장): id → [이름, 아이콘]. 저장하지 않고 attitude()가 매번 계산
const ATTITUDE_TEXT: Dictionary = {"worship": ["숭배", "🩸"], "adore": ["경애", "👍"], "follow": ["따름", "·"], "wary": ["눈치", "👀"],
	"scared": ["겁먹음", "😨"], "grudge": ["원망", "💢"], "leaving": ["떠날 마음", "⚠"]}
## 머리 위 아이콘 우선순위 (C-158): 하나만 그림. 나머지는 상태창에서
const HEAD_ICONS: Array[String] = ["leaving", "strike", "shut", "starving", "severe_anemia", "down", "hurt", "grudge", "hungry", "anemia", "scared", "adore"]
## 상태 막대 단계 이름 (C-158): 0 좋음 · 1 보통 · 2 나쁨 · 3 아주 나쁨 (보통은 이름 없음, 피로만 「지침」)
const BAR_STAGE_TEXT: Dictionary = {"mood": ["신남", "", "우울", "절망"], "satiety": ["배부름", "", "배고픔", "굶주림"],
	"fatigue": ["개운함", "지침", "녹초", "쓰러짐"], "blood_vol": ["넉넉함", "", "빈혈", "심한 빈혈"]}

var people: Array[Dictionary] = []
## 부상 (Injuries): 마지막으로 누가 다친 날 · 다칠 수 있게 된 날 (−1 = 서장 중) · 화면이 꺼내 갈 소식 [{id, text}] (저장 안 함)
var hurt_day: int = -1
var hurt_from: int = -1
var hurt_news: Array[Dictionary] = []
## attitude_now 캐시 (저장 안 함): 게임 분 도장 → {id: 태도}
var _attitude_stamp: int = -1
var _attitude_cache: Dictionary = {}
var next_id: int = 1
## 사혈 방침 (영지에 하나, 병원 창에서 고름): light · normal · squeeze. 1레벨 치료소는 늘 light
var policy: String = "light"
## 자발적 일손 · 공사 거들기 (C-160, 저장 안 함): 오늘 스스로 일을 찾은 사람 id → true (새벽 소식 한 줄) ·
## 머리 위 「제가 해 볼게요!」를 띄울 사람 id (화면이 꺼내 감) · 공사 현장 uid → 거드는 사람 id
var self_found: Dictionary = {}
var shout_queue: Array[int] = []
var helping: Dictionary = {}
var table: ResidentTable
var _t: WeakRef


## 늘 「혼자가 편함」인 사람 · 연인 · 부부가 좋아하는 집 · 여관 (혼자 살아도 덤이 없음)
const SOLO_NAME: String = "토빈"
const COUPLE_HOMES: Array[String] = ["house", "big_house"]
const INN: String = "dormitory"
const SOLO_TEXT: String = "혼자 사는 게 편함"


func _init(territory: TerritoryLogic) -> void:
	_t = weakref(territory)
	table = load(TABLE_PATH)


func _terr() -> TerritoryLogic:
	return _t.get_ref()


func _rules() -> TerritoryRules:
	return _terr().rules


## 방금 지은 이름 몇 개 (아직 명단에 없는 사람끼리도 안 겹치게, 저장 안 함)
const JUST_NAMED: int = 12
var _just_named: Array[String] = []


func _rng() -> RandomNumberGenerator:
	return _terr().rng


# ── 만들기 ────────────────────────────────────────────

## 타고난 취향이 「혼자가 편함」인가: 나이처럼 번호로 정함 (저장 안 함). 토빈은 늘
func solo_nature(p: Dictionary) -> bool:
	if not p.get("id") is int:  # 모험가 · 빈 카드
		return false
	return String(p.get("name", "")) == SOLO_NAME or absi(int(p.id) * 61 + 7) % 100 < _rules().solo_percent


## 지금 혼자 사는 게 편한가: 연인 · 부부가 되면 취향 대신 둘의 규칙을 따름
func likes_alone(p: Dictionary) -> bool:
	if not solo_nature(p):
		return false
	var life: VillageLife = _terr().life
	var bond: Dictionary = life.bond_of(int(p.id)) if life != null else {}
	return bond.is_empty() or bond.kind == "crush"


## 숫자 나이 (C-307): 그 사람 그림 (PixelArt.servant_art)에 맞는 범위 안에서 번호로 고정. 보여 주기만 하고 효과는 없음
func years_for(id: int, gender: String) -> int:
	var r: Array[int] = table.age_range(PixelArt.servant_art(id, gender))
	return r[0] + absi(id * 37 + 11) % (r[1] - r[0] + 1)


## 화면에 보이는 나이 「45세」. 나이를 보이는 화면은 모두 이 함수를 씀
func years_text(p: Dictionary) -> String:
	var years: int = int(p.get("years", 0))
	return "%d세" % (years if years > 0 else years_for(int(p.get("id", 0)), String(p.get("gender", ""))))

## 지금 영지에 있거나 올 사람들의 이름: 영지민 · 면접 지원자 · 동료 · 관리인 · 방금 지은 이름
func taken_names() -> Array[String]:
	var t: TerritoryLogic = _terr()
	var out: Array[String] = _just_named.duplicate()
	var groups: Array = [people]
	if t != null:
		groups.append_array([t.hunters, t.companions.values(), [t.quest_board.recruit_offer, t.quest_board.recruit_active]])
		if t.gate != null:
			groups.append(t.gate.applicants.map(func(a: Dictionary) -> Dictionary: return a.get("person", {})))
	for group: Array in groups:
		for who: Dictionary in group:
			if String(who.get("name", "")) != "":
				out.append(String(who.name))
	return out


## 아무와도 안 겹치는 새 이름 (영지민 · 무작위 동료 · 관리인 · 영입 쪽지가 모두 씀). more = 영지가 모르는 사람들의 이름
func new_name(gender: String, rng: RandomNumberGenerator, more: Array[String] = []) -> String:
	var made: String = table.pick_name(gender, rng, taken_names() + more)
	_just_named.append(made)
	if _just_named.size() > JUST_NAMED:
		_just_named.pop_front()
	return made


## 영지민 한 명 (아직 명단에 안 넣음). special = 손으로 쓴 영지민 {name, gender, traits, skills}. 성별은 반반 (residents.md 3장, C-020).
## 일은 없음으로 시작 (2026-12-09): 영주가 명단 · 상태창 · 건물 칸에서 정해야 일함
func make(origin: String, race: String = "human", special: Dictionary = {}) -> Dictionary:
	var rng: RandomNumberGenerator = _rng()
	rng.randi_range(0, 2)  # 옛 나이대 뽑기 자리 (C-307): 값은 안 쓰지만 빼면 같은 시드의 이름 · 솜씨 · 특성이 모두 밀림
	var p: Dictionary = {"id": next_id, "name": "", "race": race, "age": "young", "years": 0, "origin": origin,
		"gender": String(special.get("gender", "m" if rng.randf() < 0.5 else "f")), "down": false, "late_day": -1,
		"home": 0, "home_pref": 0, "job": "idle", "work": 0, "job_pref": String(special.get("job", "build")) if _rules().auto_jobs else "", "work_pref": 0, "shift": "day", "satiety": _rules().new_arrival_satiety, "fatigue": 0, "blood_vol": 100, "health": 100,
		"loyalty": 30, "memories": [], "traits": [], "skills": {}, "family": [], "friends": [], "rivals": [], "spouse": 0,
		"taste": _pick_weighted(_rules().taste_weights), "donate": "", "donations": 0, "donated_today": false, "low_days": 0,
		"log": [], "petition_day": -99, "rest_until": -1}
	next_id += 1
	p.years = int(special.years) if special.has("years") else years_for(int(p.id), String(p.gender))  # 숫자 나이 (C-307): 정해진 인물은 늘 같은 값, 나머지는 그림에 맞는 범위에서 번호로 고정
	p.age = table.age_band(int(p.years))
	if special.has("taste"):
		p.taste = String(special.taste)
	if special.has("blood_vol"):  # 정해진 혈액량 (C-063 첫 건축공: 며칠 굶어 낮은 쪽)
		p.blood_vol = int(special.blood_vol)
	if special.has("quote") and special.get("start", false):  # 상태창 한마디 (C-063 첫 건축공, 떠돌이 한마디는 면접 카드에만)
		p.quote = String(special.quote)
	p.name = String(special.get("name", new_name(p.gender, rng)))
	if p.name == "":
		p.name = "영지민 %d" % p.id
	if special.has("traits"):
		p.traits = Array(special.traits).duplicate()
	else:
		var ids: Array = table.traits.keys()
		while (p.traits as Array).size() < 2 and ids.size() >= 2:
			var pick: String = ids[rng.randi_range(0, ids.size() - 1)]
			if not (p.traits as Array).has(pick) and not ((p.traits as Array).size() == 1 and table.conflicts(p.traits[0], pick)):
				(p.traits as Array).append(pick)
	if special.has("skills"):
		for key: String in special.skills:
			p.skills[key] = int(special.skills[key])
	else:
		var pool: Array = RACE_SKILLS.get(race, SKILL_IDS)
		var count: int = 1 if rng.randf() < 0.6 else 2
		var rolled: Dictionary = {}  # 솜씨는 한 사람에 하나 (처음 뽑힌 것). 둘째도 굴리고 버림: 빼면 같은 시드의 다음 이름 · 특성이 모두 밀림
		while rolled.size() < count:
			var skill: String = pool[rng.randi_range(0, pool.size() - 1)] if rolled.is_empty() else SKILL_IDS[rng.randi_range(0, SKILL_IDS.size() - 1)]
			var star: int = 2 if race != "human" and rolled.is_empty() else (1 if rng.randf() < 0.75 else 2)
			if rolled.is_empty():
				p.skills = {skill: star}
			rolled[skill] = true
		if (p.traits as Array).has("handy"):  # 손재주 +1은 ★4까지 (C-258: ★5는 장인 밑에서만)
			var first: String = (p.skills as Dictionary).keys()[0]
			p.skills[first] = maxi(int(p.skills[first]), mini(int(p.skills[first]) + 1, _rules().handy_max))
	# 좋아하는 음식 (C-059 6장): 식당 요리 / 빵, 반반
	p.favorite = String(special.get("favorite", "bread" if rng.randf() < 0.5 else "canteen"))
	match origin:
		"prisoner":
			p.loyalty = 10
		"slave":
			(p.memories as Array).append(_memory("slave_start", "노예로 팔려 옴", 30 - _rules().mood_base, 5))
	return p


## 명단에 넣고 집을 정한다. 일지 첫 줄
func add(p: Dictionary) -> Dictionary:
	people.append(p)
	if _terr() != null and not p.has("arrived"):
		p.arrived = _terr().day  # 들어온 날 (C-162 수도원 밀정: 최근 들어온 사람)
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
## 정해진 사람 중 1일 떠돌이 · 규칙 테스트용 (start 표시 없는 것, 순서대로)
func wanderer_specials() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for s: Dictionary in table.special:
		if not s.get("start", false):
			list.append(s)
	return list

## 새 게임 06:00부터 있는 사람 (C-063 첫 건축공 토빈). 집 없음(노숙) · 포만 70 · 칸에 앉지 않고 stand 건물 앞에 서 있음 (C-076, 꼭 따라가기 ①이 앉힘)
## 새 게임 06:00부터 있는 사람 (C-063: 건축소 칸의 첫 건축공). 집 없음(노숙) · 포만 70 · 건축소 칸에 앉힘
func add_start_people() -> void:
	for s: Dictionary in table.special:
		if not s.get("start", false):
			continue
		var p: Dictionary = make(String(s.get("origin", "native")), "human", s)
		p.satiety = 70
		add(p)
		var stand_at: String = String(s.get("stand", ""))  # C-076: 칸에 앉지 않고 그 건물 앞에 서 있음 (쉬는 중)
		for b in _terr().buildings:
			if b.id == stand_at:
				p.stand = int(b.uid)
				break


func start_population(count: int) -> void:
	var specials: Array[Dictionary] = wanderer_specials()
	for i in count:
		var special: Dictionary = specials[i] if i < specials.size() else {}
		var p: Dictionary = make(String(special.get("origin", "native")), "human", special)
		p.satiety = 70  # 시작 5명 (새로 온 사람은 new_arrival_satiety, C-024)
		people.append(p)
	_make_relations(people)
	var couples: Dictionary = {}  # 같은 couple (한스 · 그레타)은 부부 (C-256)
	for i in mini(count, specials.size()):
		var key: String = String(specials[i].get("couple", ""))
		if key != "":
			couples[key] = couples.get(key, []) + [people[people.size() - count + i]]
	for key: String in couples:
		var pair: Array = couples[key]
		if pair.size() == 2 and String(pair[0].gender) != String(pair[1].gender):
			pair[0].spouse = int(pair[1].id)
			pair[1].spouse = int(pair[0].id)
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
				if a != b and not (a.family as Array).has(b.id):
					(a.family as Array).append(b.id)
		index += size
	# 친구 2쌍, 앙숙 1쌍 (수다쟁이는 친구 하나 더)
	for k in 3 + list.filter(func(p: Dictionary) -> bool: return (p.traits as Array).has("chatty")).size():
		_relate(shuffled, "friends" if k != 0 else "rivals")


func _relate(list: Array[Dictionary], kind: String) -> void:
	if list.size() < 2:
		return
	var a: Dictionary = list[_rng().randi_range(0, list.size() - 1)]
	var b: Dictionary = list[_rng().randi_range(0, list.size() - 1)]
	if a == b or (a.family as Array).has(b.id) or (a.friends as Array).has(b.id) or (a.rivals as Array).has(b.id):
		return
	(a[kind] as Array).append(b.id)
	(b[kind] as Array).append(a.id)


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
			(other[kind] as Array).erase(p.id)
		if int(other.get("spouse", 0)) == int(p.id):
			other.spouse = 0
	var t: TerritoryLogic = _terr()
	if t != null and t.life != null:  # 서로 좋아함 · 연인 · 「같은 방」 바람 줄도 지움 → 남은 사람이 다시 고백할 수 있음 (C-256)
		t.life.forget_person(int(p.id))
	assign_jobs()  # 빠진 사람의 칸이 비게


## 떠났던 사람이 그 사람으로 돌아옴 (2막): 적어 둔 기록 그대로 (이름 · 기억 · 일지). 마을에 남은 가족 · 친구와 다시 이어짐
func come_back(raw: Dictionary) -> Dictionary:
	var p: Dictionary = normalize_person(raw)
	p.erase("_old_spouse")
	p.home = 0
	for kind: String in ["family", "friends", "rivals"]:
		p[kind] = (p[kind] as Array).filter(func(id: Variant) -> bool: return not by_id(int(id)).is_empty())
		for id: Variant in p[kind]:
			var ties: Array = by_id(int(id))[kind]
			if not ties.has(int(p.id)):
				ties.append(int(p.id))
	var mate: Dictionary = by_id(int(p.get("spouse", 0)))
	if mate.is_empty() or int(mate.get("spouse", 0)) != 0:
		p.spouse = 0
	else:
		mate.spouse = int(p.id)
	people.append(p)
	assign_homes()
	assign_jobs()
	return p


func has_trait(p: Dictionary, id: String) -> bool:
	return (p.traits as Array).has(id)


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

## 집 빈자리 (residents.md 8장, C-020 · C-078): **노숙하는 영지민만** 빈자리로 (어른 정원만큼). 집이 있는 사람은 자동으로 절대 안 옮김.
## 들어가는 순서: 집마다 맞는 사람 먼저 (움막 = 혼자가 편한 사람 · 오두막 · 대저택 = ♥인 둘 · 여관 = 나머지),
## 그다음 남은 자리에 ♥인 둘 → 피로 높은 사람.
## first_uid를 주면 그 집부터 채움 (완공 순간). 직접 고른 집(home_pref)은 건드리지 않음 (C-005 4장), 그 집이 없어지면(철거) 다시 자동.
## home_pref −1 = 「내보내기」 (집 없이): 내보낸 그날(out_day)만 자동에서 빠지고, 다음 날부터 다시 자동 대상.
## 돌려줌: 새로 들어간 사람들 [{person, uid}]
func assign_homes(first_uid: int = 0) -> Array[Dictionary]:
	var t: TerritoryLogic = _terr()
	var free: Dictionary = {}
	var order: Array[int] = []
	if first_uid != 0 and t.is_home(t.by_uid(first_uid)):
		order.append(first_uid)
	for b in t.buildings:
		if t.is_home(b):
			free[b.uid] = t.home_beds(b)
			if not order.has(int(b.uid)):
				order.append(int(b.uid))
	for p in people:
		var pref: int = int(p.get("home_pref", 0))
		if pref < 0 and int(p.get("out_day", -1)) != t.day:
			p.home_pref = 0  # 내보낸 다음 날부터 다시 자동 (C-078)
			pref = 0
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
	var moved: Array[Dictionary] = []
	var waiting: Array[Dictionary] = people.filter(func(p: Dictionary) -> bool: return int(p.home) == 0 and int(p.get("home_pref", 0)) == 0)
	if waiting.is_empty():
		return moved
	_fill_homes(order, free, waiting, moved, true)  # 맞는 사람 → 아무나
	_fill_homes(order, free, waiting, moved, false)
	return moved


## 빈자리를 채움. fitting = 그 집에 맞는 사람만 (안 맞으면 자리를 비워 둠)
func _fill_homes(order: Array[int], free: Dictionary, waiting: Array[Dictionary], moved: Array[Dictionary], fitting: bool) -> void:
	for uid: int in order:
		if int(free[uid]) <= 0 or waiting.is_empty():
			continue
		var groups: Array = _move_in_groups(waiting)
		if fitting:
			groups = groups.filter(_fits_home.bind(_terr().by_uid(uid)))
		for group: Array in groups:
			if group.size() > int(free[uid]):
				continue  # 짝은 둘이 같이 들어갈 자리가 있을 때만 (안 되면 다음 묶음)
			for p: Dictionary in group:
				p.home = uid
				waiting.erase(p)
				moved.append({"person": p, "uid": uid})
				_write_log(p, "moved")
			free[uid] = int(free[uid]) - group.size()
			if int(free[uid]) <= 0:
				break
		while not fitting and int(free[uid]) > 0 and not waiting.is_empty():  # 남은 자리: 짝을 갈라서라도 피로 높은 사람부터
			var p: Dictionary = waiting.pop_front()
			p.home = uid
			moved.append({"person": p, "uid": uid})
			_write_log(p, "moved")
			free[uid] = int(free[uid]) - 1


## 이 묶음 (♥인 둘 또는 한 사람)이 이 집에 맞나
func _fits_home(group: Array, b: Dictionary) -> bool:
	if group.size() == 2:
		return COUPLE_HOMES.has(String(b.id))
	match String(b.id):
		"hovel":
			return likes_alone(group[0])
		INN:
			return not likes_alone(group[0])
	return false


## 이 집에 사는 수. 동료는 길드에서 자서 안 셈
func living_in(uid: int) -> int:
	return residents_of(uid).size()


## 들어갈 묶음 (C-078 · C-256): ♥인 둘 (서로 좋아함 · 따로 사는 연인 · 부부) → 한 사람씩 (피로 높은 순). waiting은 피로 높은 순으로 정렬해 둠
func _move_in_groups(waiting: Array[Dictionary]) -> Array:
	waiting.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.fatigue) > int(b.fatigue) if int(a.fatigue) != int(b.fatigue) else int(a.id) < int(b.id))
	var groups: Array = []
	var used: Dictionary = {}
	var t: TerritoryLogic = _terr()
	if t.life != null:
		for p: Dictionary in waiting:
			if used.has(int(p.id)):
				continue
			var bond: Dictionary = t.life.bond_of(int(p.id))
			var other: Dictionary = by_id(int(bond.id)) if not bond.is_empty() else {}
			if not other.is_empty() and waiting.has(other) and not used.has(int(other.id)):
				groups.append([p, other])
				used[int(p.id)] = true
				used[int(other.id)] = true
	for p: Dictionary in waiting:
		if not used.has(int(p.id)):
			groups.append([p])
	return groups


## 집 없는 영지민 (screens.md ⑧-1 ①): 갈림길에서 노숙 (C-020: 예전 성 아랫마을 움막 20자리는 없앰)
func homeless() -> Array[Dictionary]:
	return people.filter(func(p: Dictionary) -> bool: return p.home == 0)


## 들어갈 수 있는 집 uid (빈자리 있음, 지금 사는 집 포함)
func home_options(p: Dictionary = {}) -> Array[int]:
	var t: TerritoryLogic = _terr()
	var list: Array[int] = []
	for b in t.buildings:
		if t.is_home(b) and (living_in(b.uid) < t.home_beds(b) or p.get("home", -9) == b.uid):
			list.append(b.uid)
	return list


func residents_of(uid: int) -> Array[Dictionary]:
	return people.filter(func(o: Dictionary) -> bool: return o.home == uid)


## 집을 직접 정함 (C-005 4장): 집 uid 또는 0 = 집 없이 (노숙). 고른 집은 자동이 안 바꿈, 「집 없이」는 그날만 (C-078). 자리가 없으면 false
func set_home(p: Dictionary, uid: int) -> bool:
	if uid != 0 and not home_options(p).has(uid):
		return false
	p.home_pref = uid if uid != 0 else -1
	if uid == 0:
		p.out_day = _terr().day  # 「내보내기」 · 집 없이: 그날만 자동에서 빠짐 (C-078)
	if p.home != uid:
		p.home = uid
		_write_log(p, "moved")
	return true


## 이 집으로 옮기면 (C-005 4장): {mood: 기분 변화, reasons: ["우물 +5 없어짐", "꽃밭 +5"]} — 자리 효과만 비교
func home_mood_preview(p: Dictionary, uid: int) -> Dictionary:
	var before_home: int = p.home
	return _preview_move(p, func() -> void: p.home = uid, func() -> void: p.home = before_home)


## 옮겨 보고(move) 되돌리며(back) 이 사람의 기분 변화와 까닭을 잼
func _preview_move(p: Dictionary, move: Callable, back: Callable) -> Dictionary:
	var before: Array[Dictionary] = place_reasons(p)
	var mood_before: int = mood(p)
	move.call()
	var after: Array[Dictionary] = place_reasons(p)
	var result: Dictionary = {"mood": mood(p) - mood_before, "reasons": []}
	back.call()
	var texts_after: Array = after.map(func(r: Dictionary) -> String: return r.text)
	var texts_before: Array = before.map(func(r: Dictionary) -> String: return r.text)
	for r in before:
		if not texts_after.has(r.text):
			(result.reasons as Array).append("%s %+d 없어짐" % [r.text, r.value])
	for r in after:
		if not texts_before.has(r.text):
			(result.reasons as Array).append("%s %+d" % [r.text, r.value])
	return result


## 사는 사람 바꾸기 (C-287, 집 창 얼굴 왼쪽 클릭): old_who 자리에 new_p.
## 집이 있던 사람이면 둘이 집을 맞바꾸고, 노숙이었으면 살던 사람은 다른 빈자리로 (없으면 노숙). 먼저 검사하고, 안 되면 아무것도 안 바꾸고 false.
## old_who의 집을 먼저 비워야 꽉 찬 집에도 들어감
func swap_home(old_who: Dictionary, new_p: Dictionary, b: Dictionary) -> bool:
	var uid: int = int(b.uid)
	if not _terr().is_home(b) or int(old_who.get("home", 0)) != uid or int(new_p.home) == uid:
		return false
	var from: int = int(new_p.home)
	old_who.home = 0
	if not set_home(new_p, uid):
		old_who.home = uid
		return false
	if from != 0 and set_home(old_who, from):
		return true
	old_who.home_pref = 0  # 「내보내기」 (set_home 0)가 아님: 오늘도 빈자리가 있으면 들어감
	assign_homes()
	return true


## 바꾸기 미리 보기 (C-287): 둘 다 옮긴 상태로 재고 되돌림. {mood, reasons: 새 사람, old_mood: 살던 사람 (갈 집이 안 정해졌으면 0)}
func swap_home_preview(old_who: Dictionary, new_p: Dictionary, uid: int) -> Dictionary:
	var from: int = int(new_p.home)
	var old_home: int = int(old_who.home)
	var move := func() -> void:
		old_who.home = from
		new_p.home = uid
	var back := func() -> void:
		old_who.home = old_home
		new_p.home = from
	var result: Dictionary = _preview_move(new_p, move, back)
	result["old_mood"] = int(_preview_move(old_who, move, back).mood) if from != 0 else 0
	return result


## 이 집 자리의 효과 한 줄 (주거지 창 맨 위): "우물 근처 (+5) · 꽃밭 근처 (+5)". 효과 없으면 "특별한 것 없음"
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
			if b.is_empty() or seats_of(b, kind) <= 0:
				p.work_pref = 0  # 건물이 없어졌거나 그 일 칸이 없는 건물 → 칸 풀기
				p.seat_lock = false
				uid = 0
		if kind == "build" and uid == 0:  # 칸 없이 고른 건축 → 빈 건축소 칸이 생기면 앉음 (C-059)
			for shop in t.buildings:
				if shop.id == "carpenter" and seats_of(shop, "build") > sent_to(int(shop.uid)).size():
					uid = int(shop.uid)
					p.work_pref = uid
					break
		if kind == "" or uid == 0 or not can_work_today(p):
			continue
		var b: Dictionary = t.by_uid(uid)
		if b.days_left == 0 and int(taken.get(uid, 0)) < seats_of(b, kind):
			p.work = uid
			taken[uid] = int(taken.get(uid, 0)) + 1
			p.job = kind


## 이 건물의 이 일 칸 수 (레벨마다 늘어나는 칸 포함: 건축소 2 → 3 → 4)
func seats_of(b: Dictionary, kind: String) -> int:
	return TerritoryLogic.building_data(b.id).slots(kind, int(b.get("level", 1)))


## 오늘 일을 할 수 있나 (심한 빈혈 · 피로 · 쉬기 근무가 아님)
func can_work_today(p: Dictionary) -> bool:
	return p.blood_vol > _rules().severe_anemia_threshold and can_rest_work(p) and String(p.get("shift", "day")) != "rest"


## 일 정하기 (면접 · 상태창 · 영지민 목록 · 건물 칸 「+」): kind = JOBS 중 하나 또는 "" (일 없음), uid = 앉을 칸.
## 칸이 꽉 찼거나 그 일 칸이 없는 건물이면 false. 칸 없이 고른 일(uid 0)은 칸이 생길 때까지 「칸 없음」
func set_job(p: Dictionary, kind: String, uid: int = 0) -> bool:
	if kind == "build" and uid == 0:  # 건축공만 고르면 빈 건축소 칸으로 (C-059: 건축공은 칸에 앉아야 일함)
		for shop in _terr().buildings:
			if shop.id == "carpenter" and free_seats(shop) > 0:
				uid = int(shop.uid)
				break
	if kind != "" and (not JOBS.has(kind) or uid == 0):
		return false
	if uid != 0 and not _terr().by_uid(uid).is_empty():  # 건물 칸의 일로 (식당 = 요리 · 징세소 = 세금 · 건축소 = 건축)
		var kind_here: String = TerritoryLogic.building_data(_terr().by_uid(uid).id).slot_kind()
		if kind_here != "":
			kind = kind_here
	if uid != 0:
		var b: Dictionary = _terr().by_uid(uid)
		if b.is_empty() or seats_of(b, kind) <= 0:
			return false
		var others: int = sent_to(uid).filter(func(o: Dictionary) -> bool: return o.id != p.id).size()
		if others >= seats_of(b, kind):
			return false
	if kind == "" and uid == 0 and String(p.get("job_pref", "")) != "":  # 영주가 칸에서 뺀 사람: 그날은 스스로 다시 안 앉음 (C-160)
		p.self_off_day = _terr().day
	p.job_pref = kind
	p.work_pref = uid
	p.seat_lock = false  # C-342: 자물쇠는 seat_by_hand만 검. 칸에서 빼거나 저절로 앉으면 풀림
	assign_jobs()
	return true


# ── 자발적 일손 · 공사 거들기 (C-160, 저울 +50↑) ─────────────────

## 스스로 일을 찾을 수 있는 노는 영지민: 칸 없음 · 오늘 일할 수 있음 · 낮 근무 · 오늘 영주가 뺀 사람 아님 · 거드는 중 아님
func _self_pool() -> Array[Dictionary]:
	var t: TerritoryLogic = _terr()
	var out: Array[Dictionary] = []
	for p: Dictionary in t.idle_people():
		if not can_work_today(p) or not String(p.get("shift", "day")) in ["day", "both"] or int(p.get("self_off_day", -1)) == t.day:
			continue
		if bool(p.get("down", false)) or pick_block_reason(p) != "" or helping.values().has(int(p.id)):
			continue
		out.append(p)
	return out


## 매 시각 (TerritoryLogic._end_hour): 노는 영지민 1명이 빈 칸에 스스로 앉음 — 솜씨 ★가 가장 높은 (사람, 칸) 먼저, 맞는 솜씨가 없으면 아무 빈 칸.
## 건축소 칸은 뺌. 앉은 사람 ({} = 아무도)
func volunteer_hour() -> Dictionary:
	var t: TerritoryLogic = _terr()
	if not t.volunteers_on():
		return {}
	var pool: Array[Dictionary] = _self_pool()
	if pool.is_empty():
		return {}
	var seats: Array[Dictionary] = t.buildings.filter(func(b: Dictionary) -> bool:
		return String(b.id) != "carpenter" and int(b.days_left) == 0 and t.is_on(b) and free_seats(b) > 0)
	if seats.is_empty():
		return {}
	var best_p: Dictionary = pool[0]
	var best_b: Dictionary = seats[0]
	var best_star: int = 0
	for b: Dictionary in seats:
		var skill: String = String(SKILL_FOR.get(b.id, ""))
		if skill == "":
			continue
		for p: Dictionary in pool:
			var star: int = int((p.get("skills", {}) as Dictionary).get(skill, 0))
			if star > best_star:
				best_star = star
				best_p = p
				best_b = b
	if not seat(best_p, int(best_b.uid)):
		return {}
	self_found[int(best_p.id)] = true
	shout_queue.append(int(best_p.id))
	return best_p


## 10분마다 (TerritoryLogic.work_until): 건축공이 도착해 짓고 있는 현장마다 노는 영지민 1명이 거듦 (가까운 사람 먼저). 저울이 내려가면 모두 그만둠
func assign_helpers() -> void:
	var t: TerritoryLogic = _terr()
	var before: Dictionary = helping
	helping = {}
	if not t.volunteers_on():
		return
	for b: Dictionary in t.buildings:
		if not t.is_build_site(b) or t.logistics.crew_on(int(b.uid), false) == 0:
			continue
		var uid: int = int(b.uid)
		var pool: Array[Dictionary] = _self_pool()
		var kept: Dictionary = by_id(int(before.get(uid, -1)))
		if not kept.is_empty() and pool.has(kept):  # 거들던 사람은 그대로
			helping[uid] = int(kept.id)
			continue
		if pool.is_empty():
			return
		var site: Vector2 = t.center_of(b)
		pool.sort_custom(func(a: Dictionary, c: Dictionary) -> bool: return home_center(a).distance_to(site) < home_center(c).distance_to(site))
		helping[uid] = int(pool[0].id)
		self_found[int(pool[0].id)] = true


## 이 공사 현장을 거드는 사람이 있나 (건축공 공사 속도 +20%)
func site_helped(uid: int) -> bool:
	return helping.has(uid)


## 이 사람이 거드는 현장 uid (0 = 안 거듦)
func helping_site(p: Dictionary) -> int:
	for uid: int in helping:
		if int(helping[uid]) == int(p.id):
			return uid
	return 0


## 이 건물 칸에 앉힘 (일은 건물이 정함, C-052). uid 0 = 칸에서 빼서 노는 영지민으로. 칸이 꽉 찼거나 칸 없는 건물이면 false
func seat(p: Dictionary, uid: int) -> bool:
	if uid == 0:
		return set_job(p, "", 0)
	var b: Dictionary = _terr().by_uid(uid)
	if b.is_empty():
		return false
	return set_job(p, TerritoryLogic.building_data(b.id).slot_kind(), uid)


## 영주가 직접 앉힘 (C-308): 「모두 다시 배치」가 안 옮기게 자물쇠. 칸에서 빼면 풀림
func seat_by_hand(p: Dictionary, uid: int) -> bool:
	if not seat(p, uid):
		return false
	p.seat_lock = uid != 0  # set_job이 푼 자물쇠를 다시 검
	return true


## 자동 배치 안 (C-308): 빈 칸마다 능률이 가장 높은 사람. 식당 → 건축소 → 나머지는 건물마다 한 명씩 돌아가며. 아직 아무것도 안 바꿈
## all = 일하던 사람도 다시 배치 (직접 앉힌 사람은 그대로). [{id, from, to}] = 바뀌는 사람만
func plan_seats(all: bool) -> Array[Dictionary]:
	var t: TerritoryLogic = _terr()
	var pool: Array[Dictionary] = people.filter(func(p: Dictionary) -> bool:
		if not can_work_today(p) or bool(p.get("down", false)) or pick_block_reason(p) != "":
			return false
		return int(p.get("work_pref", 0)) == 0 or (all and not bool(p.get("seat_lock", false))))
	var moving: Dictionary = {}
	for p in pool:
		moving[int(p.id)] = int(p.get("work_pref", 0))
	var seats: Array = []  # [몇 번째 사람, 순서, 건물]
	for i in t.buildings.size():
		var b: Dictionary = t.buildings[i]
		var kind: String = TerritoryLogic.building_data(b.id).slot_kind()
		if kind == "" or int(b.days_left) > 0 or not t.is_on(b):
			continue
		var stay: int = sent_to(int(b.uid)).filter(func(p: Dictionary) -> bool: return not moving.has(int(p.id))).size()
		for n in range(stay, seats_of(b, kind)):
			var first: int = {"canteen": -2, "carpenter": -1}.get(String(b.id), 0)
			seats.append([n if first == 0 else first, i, b])
	seats.sort_custom(func(a: Array, c: Array) -> bool: return a[0] < c[0] if a[0] != c[0] else a[1] < c[1])
	var out: Array[Dictionary] = []
	for s: Array in seats:
		if pool.is_empty():
			break
		var b: Dictionary = s[2]
		var best: Dictionary = pool[0]
		for p in pool:
			var gap: float = work_power(p, b) - work_power(best, b)
			if gap > 0.001 or (absf(gap) <= 0.001 and int(moving[int(p.id)]) == int(b.uid) and int(moving[int(best.id)]) != int(b.uid)):  # 같으면 하던 사람이 그대로
				best = p
		pool.erase(best)
		if int(moving[int(best.id)]) != int(b.uid):
			out.append({"id": int(best.id), "from": int(moving[int(best.id)]), "to": int(b.uid)})
	for p in pool:  # 앉을 칸이 없어진 사람
		if int(moving[int(p.id)]) != 0:
			out.append({"id": int(p.id), "from": int(moving[int(p.id)]), "to": 0})
	return out


## 자동 배치 안대로 바꿈
func apply_seats(moves: Array[Dictionary]) -> void:
	for m: Dictionary in moves:  # 모두 빼고 나서 앉힘 (꽉 찬 칸끼리 바꿀 수 있게)
		var p: Dictionary = by_id(int(m.id))
		if not p.is_empty():
			p.work_pref = 0
			p.job_pref = ""
	for m: Dictionary in moves:
		var p: Dictionary = by_id(int(m.id))
		if not p.is_empty() and int(m.to) != 0:
			seat(p, int(m.to))
	assign_jobs()


func locked_people() -> Array[Dictionary]:
	return people.filter(func(p: Dictionary) -> bool: return bool(p.get("seat_lock", false)) and int(p.get("work_pref", 0)) != 0)


## 이 건물 칸에 보낸 영지민 (지금 앉은 사람 + 보냈지만 아직 짓는 중 · 휴식이라 못 앉은 사람)
func sent_to(uid: int) -> Array[Dictionary]:
	return people.filter(func(p: Dictionary) -> bool: return int(p.get("work_pref", 0)) == uid and String(p.get("job_pref", "")) != "")


## 이 건물의 빈 칸 수 (칸 없는 건물은 0)
func free_seats(b: Dictionary) -> int:
	var kind: String = TerritoryLogic.building_data(b.id).slot_kind()
	if kind == "":
		return 0
	return maxi(seats_of(b, kind) - sent_to(b.uid).size(), 0)


## 빈 칸 「+」를 눌렀을 때 고를 사람: 쉬는 중(일 없음 · 칸 없음) 먼저 → 그 칸에 맞는 솜씨 높은 순 → 이름순. 이미 그 칸에 있는 사람은 뺌
## 솜씨 ★ 속도 배수: 맞는 솜씨 ★1 ×1 · ★2 ×1.5 … ★5 ×3, 솜씨 없음 ×1 (동료 · 세바스도 ×1).
## C-330: ★2 이하 영지민은 그 건물 감독의 「스승」이면 ×1.2, ★3 값을 넘지 않음. b = 일하는 건물 (비우면 지금 앉은 건물)
func star_speed(p: Dictionary, skill: String, b: Dictionary = {}) -> float:
	var r: TerritoryRules = _rules()
	var stars: int = mini(int((p.get("skills", {}) as Dictionary).get(skill, 0)), r.skill_star_max) if skill != "" else 0
	var speed: float = 1.0 + r.skill_speed_per_star * maxi(stars - 1, 0)
	if stars > r.apprentice_star_max or not p.has("skills"):  # 동료 · 세바스 · 관리인은 덤 없음 (솜씨 표가 없음)
		return speed
	var t: TerritoryLogic = _terr()
	if b.is_empty():
		b = t.by_uid(int(p.get("work", 0)))
	if b.is_empty() or not Foremen.sup_trait_on(t, b, "mentor"):
		return speed
	return minf(speed * r.apprentice_speed, maxf(speed, 1.0 + r.skill_speed_per_star * r.apprentice_star_max))


func seat_candidates(b: Dictionary) -> Array[Dictionary]:
	var skill: String = SKILL_FOR.get(b.id, "")
	var list: Array[Dictionary] = people.filter(func(p: Dictionary) -> bool: return int(p.get("work_pref", 0)) != b.uid)
	list.sort_custom(func(a: Dictionary, c: Dictionary) -> bool:
		var ia: int = 0 if a.job == "idle" else 1
		var ic: int = 0 if c.job == "idle" else 1
		if ia != ic:
			return ia < ic
		var sa: int = int((a.skills as Dictionary).get(skill, 0))
		var sc: int = int((c.skills as Dictionary).get(skill, 0))
		return sa > sc if sa != sc else a.id < c.id)
	return list


## 빈 칸 「+」 (건물 창 · 일자리 목록): 고를 사람 맨 위(쉬는 사람 → 솜씨) 한 명을 그 칸의 일로 앉힘. 칸이 꽉 찼거나 사람이 없으면 false
func seat_best(b: Dictionary) -> bool:
	var kind: String = TerritoryLogic.building_data(b.id).slot_kind()
	if kind == "" or free_seats(b) <= 0:
		return false
	var pool: Array[Dictionary] = seat_candidates(b).filter(func(p: Dictionary) -> bool: return p.job == "idle" and can_work_today(p) and pick_block_reason(p) == "")
	if pool.is_empty():
		return false
	return set_job(pool[0], kind, b.uid)


# ── 칸 「+」 목록 (C-065) ─────────────────────────────

## 목록 정렬: 능률순 (기본) · 피로 낮은 순 · 이름순
const PICK_SORTS: Array[String] = ["power", "fatigue", "name"]
const PICK_SORT_TEXT: Dictionary = {"power": "능률순", "fatigue": "피로 낮은 순", "name": "이름순"}


## 이 건물에서 낼 효율 (능률순 정렬 · 툴팁): 맞는 솜씨 ★ 속도 × 개인 효율 (기분 · 빈혈 · 피로 단계 …)
func work_power(p: Dictionary, b: Dictionary) -> float:
	return star_speed(p, String(SKILL_FOR.get(b.id, "")), b) * efficiency(p)


## 목록에서 못 고르는 이유 ("" = 고를 수 있음): 겁에 질림 · 다침 · 피로 80↑ · 심한 빈혈
func pick_block_reason(p: Dictionary) -> String:
	if _terr().secret != null and _terr().secret.is_shut(p):
		return SecretLogic.SCARED_WHY
	if is_hurt(p):
		return "다쳐서 나을 때까지 일을 못 해요"
	if int(p.fatigue) >= _rules().fatigue_no_work:
		return "쓰러지기 직전이라 쉬어야 해요"
	if int(p.blood_vol) <= _rules().severe_anemia_threshold:
		return "피가 너무 모자라 일을 못 해요 (심한 빈혈)"
	return ""


## 칸 「+」 목록: 이 건물 칸에 없는 영지민 전부 (쓰러진 사람 빼고). 노는 사람 묶음 먼저, 묶음 안에서 sort 순
func pick_list(b: Dictionary, sort: String = "power") -> Array[Dictionary]:
	var list: Array[Dictionary] = people.filter(func(p: Dictionary) -> bool:
		return int(p.get("work_pref", 0)) != int(b.uid) and not bool(p.get("down", false)))
	var power: Dictionary = {}
	for p in list:
		power[p.id] = work_power(p, b)
	list.sort_custom(func(a: Dictionary, c: Dictionary) -> bool:
		if _terr().secret.is_shut(a) != _terr().secret.is_shut(c):
			return _terr().secret.is_shut(c)  # 겁에 질린 사람은 맨 아래
		var ia: int = 0 if int(a.get("work_pref", 0)) == 0 else 1  # 노는 사람 = 앉은 칸이 없음
		var ic: int = 0 if int(c.get("work_pref", 0)) == 0 else 1
		if ia != ic:
			return ia < ic
		var by_name: bool = String(a.name) < String(c.name) if String(a.name) != String(c.name) else a.id < c.id
		match sort:
			"name":
				return by_name
			"fatigue":
				if int(a.fatigue) != int(c.fatigue):
					return int(a.fatigue) < int(c.fatigue)
		if not is_equal_approx(float(power[a.id]), float(power[c.id])):
			return float(power[a.id]) > float(power[c.id])
		if int(a.fatigue) != int(c.fatigue):
			return int(a.fatigue) < int(c.fatigue)
		return by_name)
	return list


## 목록에서 고름: 이 사람을 이 건물 칸에 앉힘 (다른 칸에서 일하던 사람이면 옮겨 옴). 못 앉히면 false
func seat_from_list(p: Dictionary, b: Dictionary) -> bool:
	if pick_block_reason(p) != "" or free_seats(b) <= 0:
		return false
	return seat_by_hand(p, int(b.uid))


## 앉은 사람 바꾸기 (C-282, 칸 얼굴 왼쪽 클릭): old_p 자리에 new_p. 다른 건물에서 일하던 사람이면 그쪽 칸이 빔. 먼저 검사하고, 안 되면 아무것도 안 바꾸고 false
func swap_seat(old_p: Dictionary, new_p: Dictionary, b: Dictionary) -> bool:
	var uid: int = int(b.uid)
	if int(old_p.get("work_pref", 0)) != uid or int(new_p.get("work_pref", 0)) == uid:
		return false
	if bool(new_p.get("down", false)) or pick_block_reason(new_p) != "":
		return false
	var job: String = String(old_p.get("job_pref", ""))
	var off_day: int = int(old_p.get("self_off_day", -1))
	var locked: bool = bool(old_p.get("seat_lock", false))
	unseat(old_p)  # 꽉 찬 칸은 set_job이 거절하므로 먼저 비움
	if seat_by_hand(new_p, uid):
		return true
	old_p.job_pref = job
	old_p.work_pref = uid
	old_p.self_off_day = off_day
	old_p.seat_lock = locked
	assign_jobs()
	return false


## 이 사람을 일터 칸에서 뺌 → 노는 영지민 (건물 창 칸 오른쪽 클릭 · 상태창 「일터에서 빼기」, C-116)
func unseat(p: Dictionary) -> void:
	set_job(p, "", 0)


## 칸 「−」: 마지막에 보낸 사람을 칸에서 빼 노는 영지민으로. 뺀 사람 ({} = 없음)
func unseat_last(uid: int) -> Dictionary:
	var sent: Array[Dictionary] = sent_to(uid)
	if sent.is_empty():
		return {}
	var p: Dictionary = sent[-1]
	set_job(p, "", 0)
	return p


## 놀고 있는 이유 (screens.md ⑧-1 「일 현황」): "rest" 쉬는 중 (피로 · 빈혈 · 쉬기) · "none" 일 없음 · "no_seat" 칸 없음 · "" 일하는 중
func idle_reason(p: Dictionary) -> String:
	if p.job != "idle":
		return ""
	if is_hurt(p):
		return "hurt"
	if not can_work_today(p):
		return "rest"
	if String(p.get("job_pref", "")) == "":
		return "none"
	var site: Dictionary = _terr().by_uid(int(p.get("work_pref", 0)))
	if not site.is_empty() and int(site.days_left) > 0:
		return "site"  # 공사 중인 칸에 미리 앉음 (C-153): 완공되면 바로 일하러 감, 노는 사람으로 안 셈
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


## 솜씨 하나라도 ★3 이상인 영지민 수 (칙령 「길드 헌장」, C-297)
func skilled_count() -> int:
	return people.filter(func(p: Dictionary) -> bool: return (p.skills as Dictionary).values().any(func(star: Variant) -> bool: return int(star) >= 3)).size()


## 등급 줄 (상태창 「기분」 탭, C-258): ★1 ~ ★5 · 드워프 화덕장이 · 명품, 솜씨가 없으면 「보통」. ★은 처음 받은 그대로 (C-330)
func grade_text(p: Dictionary) -> String:
	if String(p.get("artisan", "")) != "":
		return "★%d · %s · 명품" % [top_star(p), String(_rules().artisans.get(p.artisan, [p.artisan])[0])]
	return rank_label(p) if top_star(p) > 0 else "보통"


## 가장 높은 솜씨 ★ (C-258: 이름 옆 별 · 움막 −5를 가르는 별)
static func top_star(p: Dictionary) -> int:
	var top: int = 0
	for key: String in p.get("skills", {}):
		top = maxi(top, int(p.skills[key]))
	return top


## 솜씨 하나와 별 「건축 ★2」 · 없으면 「건축 —」 (C-300). skill이 비면 가장 높은 솜씨 (같으면 먼저 적힌 것), 솜씨가 하나도 없으면 ""
func skill_mark(p: Dictionary, skill: String = "") -> String:
	var skills: Dictionary = p.get("skills", {})
	if skill == "":
		for key: String in skills:
			if int(skills[key]) > int(skills.get(skill, 0)):
				skill = key
		if skill == "":
			return ""
	var stars: int = int(skills.get(skill, 0))
	return "%s %s" % [table.skills.get(skill, skill), "★%d" % stars if stars > 0 else "—"]


## 별 이름: 「숙련공」 · 「달인」 · 「장인」, ★1 ~ 2는 "". 화면엔 안 보이고 ★3부터인지 가르는 데 씀
func rank_name(p: Dictionary) -> String:
	return String(_rules().rank_names.get(top_star(p), ""))


## 이름 옆 글자: 「★1」 ~ 「★5」 (솜씨가 하나도 없으면 "")
func rank_label(p: Dictionary) -> String:
	return "★%d" % top_star(p) if top_star(p) > 0 else ""


## 이름 옆 글자 툴팁: 「품삯 하루 금화 4 · 움막 · 판자집을 싫어함 (기분 −5)」. 싫어함은 ★3부터
func rank_tip(p: Dictionary) -> String:
	var t: TerritoryLogic = _terr()
	var wage: int = t.wages.wage_of(p) if t != null and t.wages != null else 0
	var pay: String = "품삯 하루 금화 %d" % wage if wage > 0 else "아직 품삯 없음"
	if rank_name(p) == "":
		return pay
	return ("%s · 움막 · 판자집을 싫어함 (기분 %d)" % [pay, _rules().home_paid_poor_mood]).replace("-", "−")


func seated(uid: int, phase: String = "") -> Array[Dictionary]:
	return people.filter(func(p: Dictionary) -> bool: return p.job != "idle" and p.work == uid and (phase == "" or works_in(p, phase)))


## 건축공 (건축소 칸에 앉은 건축 영지민, phase: "day" 낮 · "night" 밤 · "" 전부)
func builders(phase: String = "") -> Array[Dictionary]:
	return people.filter(func(p: Dictionary) -> bool: return p.job == "build" and int(p.work) != 0 and (phase == "" or works_in(p, phase)))


## 이 때(낮·밤)에 일하는가: 근무 (낮·밤·연속·쉬기) + 피로 (80↑ · 쓰러짐 · 쓰러진 다음 날 오전이면 못 함)
func works_in(p: Dictionary, phase: String) -> bool:
	var shift: String = p.get("shift", "day")
	if phase == "day" and _terr() != null and _terr().wages != null and _terr().wages.striking(p):
		return false  # 태업 (C-186)
	if _terr() != null and _terr().secret != null and _terr().secret.is_shut(p):
		return false  # 의심 10↑: 겁에 질린 날 (SecretLogic.shut_in)
	return (shift == phase or shift == "both") and can_rest_work(p, phase) and not is_sick(p) and not is_hurt(p)


## 날생선 · 날고기로 배탈 (C-024): sick_until (날 × 10000 + 분)까지 일 못 함
func is_sick(p: Dictionary) -> bool:
	var t: TerritoryLogic = _terr()
	return t != null and t.day * 10000 + t.minute < int(p.get("sick_until", -1))


## 다쳐서 일을 못 하나 (Injuries)
func is_hurt(p: Dictionary) -> bool:
	return Injuries.is_hurt(_terr(), p)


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
	(p.memories as Array).append(_memory(key, MEMORY_TEXT.get(key, key), v, d))


## 글이 정해진 기억 (음식 기분 「갓 구운 빵」 · 「또 귀리죽이야」 · 「배탈」, C-024). 같은 key는 새로 고침
func add_memory_text(p: Dictionary, key: String, text: String, value: int, days: int) -> void:
	for m: Dictionary in p.memories:
		if m.key == key:
			m.text = text
			m.value = value
			m.days = days
			return
	(p.memories as Array).append(_memory(key, text, value, days))


## 이 영지민의 기분 이유 목록 [{text, value}] (상태창의 중심)
func mood_reasons(p: Dictionary) -> Array[Dictionary]:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	var v: Dictionary = r.mood_values
	var list: Array[Dictionary] = []
	if int(p.satiety) < r.hunger_satiety_starving:  # 음식 경고 (food_short)와 상관없이 그 사람의 포만감만
		list.append({"text": "굶주림", "value": v.starving})
	elif int(p.satiety) < r.hunger_satiety_hungry:
		list.append({"text": "배고픔", "value": v.hungry})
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
	if is_hurt(p):
		list.append({"text": "다쳐서 아픔", "value": r.hurt_mood})
	list.append_array(place_reasons(p))
	if t.wages != null and t.wages.heavy_on():  # 세율 무겁게 (C-186)
		list.append({"text": "쓸 것까지 내다 팖", "value": r.tax_heavy_mood})
	if int(p.get("debt", 0)) > 0:  # 외상 (C-186): 빚이 남은 동안
		list.append({"text": "품삯이 밀림 (금화 %d)" % int(p.debt), "value": r.wage_unpaid_mood})
	if p.race == "dwarf":
		if t.count_built("canteen") > 0 and not t.castle.dwarf_table and people.any(func(o: Dictionary) -> bool: return o.race != "dwarf"):
			list.append({"text": "다른 종족과 같은 식당", "value": v.dwarf_table})
		if p.work != 0 and ["smithy", "quarry", "mine"].has(t.by_uid(p.work).get("id", "")):
			list.append({"text": "대장간·채석장·광산 일", "value": v.dwarf_work})
	for m: Dictionary in p.memories:
		list.append({"text": String(m.text) if String(m.key) == LONG_WORK else "%s (%d일)" % [m.text, m.days], "value": m.value})
	var band: int = band_mood(p, list)
	if band != 0:  # 의심 구간 (C-161): 다른 이유를 다 더한 뒤 (경애 · 숭배 판정이 이 값에 안 걸리게)
		list.append({"text": "의심 %d↑" % (t.secret.band() * 10) if band < 0 else "좋은 영주님 (의심 낮음)", "value": band})
	return list


## 의심 구간 기분 (C-161): 표 값. − 값은 저울 고마움↑ (+20)이면 절반 (0 쪽으로 내림) · 저울 자애의 길↑ (+50)이면 「경애」 · 「숭배」는 안 받음.
## reasons = 구간을 뺀 다른 기분 이유 (그 합으로 태도를 봄 — 기분 → 태도 → 기분이 돌지 않게)
func band_mood(p: Dictionary, reasons: Array[Dictionary]) -> int:
	var t: TerritoryLogic = _terr()
	if t == null or t.secret == null:
		return 0
	var r: TerritoryRules = _rules()
	var v: int = int(t.secret.band_effect("mood", 0))
	if v >= 0:
		return v
	var base: int = r.mood_base
	for reason in reasons:
		base += int(reason.value)
	base = clampi(base, 0, int(t.secret.scale_effect("mood_cap", 100)))
	if band_exempt(p, base):
		return 0
	if t.rule_scale >= r.band_half_scale:
		v = -(absi(v) / 2)
	return v


## 저울 자애의 길↑ (+50)이고 태도 「경애」 · 「숭배」면 의심 구간의 기분 − · 효율 − · 떠남을 안 받음 (C-161). m = 그 사람 기분
func band_exempt(p: Dictionary, m: int) -> bool:
	var t: TerritoryLogic = _terr()
	return t != null and t.rule_scale >= _rules().band_exempt_scale and attitude(p, m) in ["worship", "adore"]


## 연인 · 부부가 함께 살면 기분이 오르는 집 (오두막 · 대저택 갈래)
func couple_home(b: Dictionary) -> bool:
	return COUPLE_HOMES.has(String(b.get("id", "")))


## 숙련공이 싫어하는 집 = 움막 · 판자집 (석조 주택 전, C-188 · C-257). 기분 규칙과 집 창 글이 같이 씀
func poor_home(b: Dictionary) -> bool:
	return String(b.get("id", "")) == "hovel" and int(b.get("level", 1)) < 3


## 사는 자리 때문에 생기는 기분 이유: 집 종류 · 영지 전체 효과 (영주의 동상) · 늪 냄새. 건물 둘레 반경 기분은 없음 (C-109)
func place_reasons(p: Dictionary) -> Array[Dictionary]:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	var list: Array[Dictionary] = []
	var home: Vector2 = home_center(p)
	if p.home != 0:  # 집 종류 (C-188): 단계 기분 · 둘만의 집 · 혼자 사는 집 · 숙련공의 초라한 집
		var b: Dictionary = t.by_uid(p.home)
		var kind: Array = t.home_mood_of(b)
		var alone: bool = likes_alone(p)
		var poor: bool = poor_home(b) and not alone and p.has("skills") and rank_name(p) != ""  # ★3 ~ 5 (품삯과 상관없이, C-258)
		if not kind.is_empty() and not (poor and int(kind[1]) < 0):  # 「초라한 집」과 「움막 −3」은 겹쳐 깎지 않음
			list.append({"text": String(kind[0]), "value": int(kind[1])})
		var bond: Dictionary = t.life.bond_of(int(p.id)) if t.life != null and p.has("id") else {}
		if couple_home(b) and not bond.is_empty() and bond.kind != "crush" and int(by_id(int(bond.id)).get("home", 0)) == int(p.home):
			list.append({"text": "둘만의 집", "value": r.home_couple_mood})
		elif alone and String(b.get("id", "")) != INN and living_in(int(b.uid)) == 1:
			list.append({"text": "혼자 사는 집", "value": r.home_alone_mood})
		if poor:
			list.append({"text": "%s에겐 초라한 집" % rank_label(p), "value": r.home_paid_poor_mood})
	var seen: Dictionary = {}
	for src: Dictionary in t.aura_sources():  # 영지 전체 효과만 (반경 0, 예: 영주의 동상)
		var data: BuildingData = src.data
		if data.aura_mood == 0 or not src.global or seen.has(src.id):
			continue
		seen[src.id] = true
		list.append({"text": data.aura_text, "value": data.aura_mood + roundi(t.level_bonus(String(src.id)))})
	if t.level_bonus("well") > 0.0:  # 우물 2 · 3레벨 (C-191)
		list.append({"text": "맑은 물", "value": roundi(t.level_bonus("well"))})
	return list


## 기분 0~100. 통치 저울 얼어붙은 마을이면 최대 70 (C-157)
func mood(p: Dictionary) -> int:
	var total: int = _rules().mood_base
	for reason in mood_reasons(p):
		total += int(reason.value)
	var t: TerritoryLogic = _terr()
	var cap: int = int(t.secret.scale_effect("mood_cap", 100)) if t != null and t.secret != null else 100
	return clampi(total, 0, cap)


## 이 사람이 사는 집이 그 종류면 레벨, 아니면 0 (C-188)
func home_level(p: Dictionary, id: String) -> int:
	var b: Dictionary = _terr().by_uid(int(p.home)) if int(p.home) != 0 else {}
	return int(b.get("level", 1)) if String(b.get("id", "")) == id else 0


## 의심 셈에서 이 사람의 몫: 밤의 장원에 살면 절반 (C-188)
func suspicion_share(p: Dictionary) -> float:
	return _rules().home_manor_suspicion if home_level(p, "big_house") >= 3 else 1.0


## 지금 집 안에서 자는 중인가 (지도에서 숨김 · 집 불 끔, C-188). 걸어가는 중 · 노숙 · 쓰러짐 · 밤 근무 · 광장 축제는 아님
func asleep_inside(p: Dictionary) -> bool:
	var t: TerritoryLogic = _terr()
	if int(p.home) == 0 or p.get("down", false) or t.life.evening() or t.logistics.agents.has("p:%d" % int(p.id)):
		return false
	if t.minute >= t.work_end():
		return not works_in(p, "night")
	var shift: String = String(p.get("shift", "day"))  # 낮잠: fatigue_hour와 같은 셈
	var h: int = t.minute / 60
	return shift == "rest" or (int(p.get("late_day", -1)) == t.day and h < _rules().collapse_late_hours) or (shift == "night" and h < _rules().night_hours)


## 불 꺼진 집: 집 uid → true. 누가 자고 있고, 아직 자러 올 사람이 없는 집 (밤 근무 · 쓰러진 사람은 기다리지 않음)
func dark_homes() -> Dictionary:
	var dark: Dictionary = {}
	var awake: Dictionary = {}
	for p in people:
		if asleep_inside(p):
			dark[int(p.home)] = true
		elif not p.get("down", false) and not works_in(p, "night"):
			awake[int(p.home)] = true
	for uid: int in awake:
		dark.erase(uid)
	return dark


## 개인 효율 (residents.md 4·5장): 기분·빈혈·특성·태도 (얼어붙은 마을 효율은 건물 쪽 통치 저울, C-157). 심한 빈혈이면 0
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
	var att: String = attitude(p, m)  # 태도 (C-158): 경애 +5%. 공포의 길은 일하는 사람 모두 (RulePath)
	if att == "adore":
		eff += r.attitude_adore_eff
	if _terr() != null:
		eff += RulePath.eff(_terr())
	eff += band_efficiency(p, m)
	if _terr() != null and home_level(p, "big_house") >= 2:  # 귀족의 관저 (C-188)
		eff += r.home_noble_eff
	var t: TerritoryLogic = _terr()
	if t != null:  # 의심 구간 사건 (C-162): 밀고자 회유 [마음을 산다] 그날 일 안 함 · 탈출 행렬 [길을 막는다] 그 가족들 효율 − (며칠)
		if int(p.get("off_day", -1)) == t.day or (t.wages != null and t.wages.striking(p)):
			return 0.0
		if int(p.get("eff_cut_until", -1)) >= t.day:
			eff -= float(p.get("eff_cut", 0.0))
	return maxf(eff, 0.0)


## 의심 구간 효율 (C-161): 신앙심 특성 −5% (30~79) · 모두 −10% (80↑, 공포의 길↓은 안 받음 — 겁에 질려 일함) · 저울 +50↑ 경애 · 숭배는 안 받음.
## 개인 효율 합에 더함 (통치 저울 건물 효율 −10%는 건물 쪽에서 곱)
func band_efficiency(p: Dictionary, m: int) -> float:
	var t: TerritoryLogic = _terr()
	if t == null or t.secret == null or band_exempt(p, m):
		return 0.0
	var cut: float = 0.0
	if has_trait(p, "pious"):
		cut += float(t.secret.band_effect("eff_pious", 0.0))
	if t.secret.scale_stage() > -2:
		cut += float(t.secret.band_effect("eff_all", 0.0))
	return cut


# ── 태도 (C-158) ──────────────────────────────────────

## 이 영지민의 태도 id (ATTITUDE_TEXT). 위에서부터: 숭배 · 떠날 마음 · 원망 / 겁먹음 · 경애 · 눈치 · 따름.
## m = 미리 구한 기분 (-1이면 여기서 계산)
func attitude(p: Dictionary, m: int = -1) -> String:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	if has_trait(p, "worshipper"):
		return "worship"
	if t != null and int(p.get("leave_day", -1)) == t.day:  # 태업에 앞장섰다가 교수대를 구경함 (C-186): 그날
		return "leaving"
	if m < 0:
		m = mood(p)
	var scale: int = t.rule_scale if t != null else 0
	var no_leave: bool = t != null and t.secret != null and bool(t.secret.scale_effect("no_leave", false))
	if m <= r.leave_mood and not no_leave and int(p.get("low_days", 0)) >= maxi(leave_days_needed() - 1, 1):
		return "leaving"
	var fear_line: int = r.attitude_fear_scale_coward if has_trait(p, "coward") else r.attitude_fear_scale
	if scale <= r.attitude_fear_scale and m <= r.mood_low:
		return "grudge"
	if scale <= fear_line and m > r.mood_low:
		return "grudge" if has_trait(p, "stubborn") else "scared"  # 고집쟁이: 겁먹는 대신 원망
	if m >= r.attitude_adore_mood and scale >= (r.attitude_adore_scale_pious if has_trait(p, "pious") else r.attitude_adore_scale):
		return "adore"
	if m <= r.attitude_wary_mood and scale <= r.attitude_wary_scale and scale > r.attitude_fear_scale:
		return "follow" if has_trait(p, "chatty") else "wary"  # 수다쟁이: 눈치 보지 않음
	return "follow"


## 같은 게임 분 안에선 한 번만 계산 (걷기 · 머리 위 아이콘처럼 자주 묻는 곳). 규칙 판정은 attitude()를 씀
func attitude_now(p: Dictionary) -> String:
	var t: TerritoryLogic = _terr()
	var stamp: int = t.day * 10000 + t.minute if t != null else 0
	if stamp != _attitude_stamp:
		_attitude_stamp = stamp
		_attitude_cache.clear()
	var id: int = int(p.get("id", 0))
	if not _attitude_cache.has(id):
		_attitude_cache[id] = attitude(p)
	return String(_attitude_cache[id])


func attitude_name(id: String) -> String:
	return String(ATTITUDE_TEXT.get(id, ["?", ""])[0])


func attitude_icon(id: String) -> String:
	return String(ATTITUDE_TEXT.get(id, ["", "?"])[1])


## 태도가 나온 이유 한 줄 (관리창 상세): "기분 28 · 공포 +62 → 원망"
func attitude_reason(p: Dictionary) -> String:
	var t: TerritoryLogic = _terr()
	var m: int = mood(p)
	var id: String = attitude(p, m)
	if id == "worship":
		return "뱀파이어 숭배자 → 숭배"
	var parts: PackedStringArray = ["기분 %d" % m]
	if id == "leaving":
		parts.append("%d일째" % int(p.get("low_days", 0)))
	parts.append(FearText.gauge(t.rule_scale if t != null else 0))
	for trait_id: String in ["coward", "pious", "stubborn", "chatty"]:
		if has_trait(p, trait_id):
			parts.append(table.trait_name(trait_id))
	return "%s → %s" % [" · ".join(parts), attitude_name(id)]


## 이 태도인 영지민
func with_attitude(id: String) -> Array[Dictionary]:
	return people.filter(func(p: Dictionary) -> bool: return attitude(p) == id)


## 머리 위 아이콘 하나 (HEAD_ICONS 순서로 먼저 걸리는 것, 없으면 "")
func head_icon(p: Dictionary) -> String:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	var att: String = attitude(p)
	var hunger: int = t.hunger_stage(p) if t != null else 0
	var blood: int = int(p.get("blood_vol", 100))
	var down: bool = bool(p.get("down", false)) or r.fatigue_stage(int(p.get("fatigue", 0))) >= 3
	var have: Dictionary = {"leaving": att == "leaving", "strike": t != null and t.wages != null and t.wages.striking(p), "shut": t != null and t.secret != null and t.secret.is_shut(p), "starving": hunger >= 2, "severe_anemia": blood <= r.severe_anemia_threshold, "down": down, "hurt": Injuries.is_hurt(t, p),
		"grudge": att == "grudge", "hungry": hunger == 1, "anemia": blood <= r.anemia_threshold, "scared": att == "scared", "adore": att == "adore"}
	for key: String in HEAD_ICONS:
		if bool(have[key]):
			return key
	return ""


## 막대 단계 (0 좋음 · 1 보통 · 2 나쁨 · 3 아주 나쁨). 경계는 rules 값 그대로 (C-158)
func bar_stage(kind: String, value: int) -> int:
	var r: TerritoryRules = _rules()
	match kind:
		"mood":
			return 0 if value >= r.mood_high else (3 if value <= r.leave_mood else (2 if value <= r.mood_low else 1))
		"satiety":
			return 0 if value >= r.fed_threshold else (3 if value < r.hunger_satiety_starving else (2 if value < r.hunger_satiety_hungry else 1))
		"fatigue":
			return r.fatigue_stage(value)
		"blood_vol":
			return 0 if value >= r.checkup_threshold else (3 if value <= r.severe_anemia_threshold else (2 if value <= r.anemia_threshold else 1))
	return 1


## 막대 옆 단계 이름 ("녹초" · 보통이면 "")
func bar_stage_text(kind: String, value: int) -> String:
	var names: Array = BAR_STAGE_TEXT.get(kind, [])
	var i: int = bar_stage(kind, value)
	return String(names[i]) if i < names.size() else ""


## 떠나기까지 기분 15↓가 이어져야 하는 날 (기본 3 · 저울 고마움 +1)
func leave_days_needed() -> int:
	var r: TerritoryRules = _rules()
	var t: TerritoryLogic = _terr()
	if t == null:
		return r.leave_days
	return r.leave_days + int(t.secret.scale_effect("leave_days", 0))


func average_mood() -> int:
	if people.is_empty():
		return _rules().mood_base
	var total: int = 0
	for p in people:
		total += mood(p)
	return roundi(float(total) / people.size())


# ── 위치 (지도·반경) ──────────────────────────────────

func home_center(p: Dictionary) -> Vector2:
	var t: TerritoryLogic = _terr()
	var b: Dictionary = t.by_uid(p.home) if p.home != 0 else {}
	return t.center_of(b) if not b.is_empty() else t.castle_center()


## 지금 하는 일 (상태창·지도)
func activity(p: Dictionary) -> String:
	if p.get("down", false):
		return "쓰러져 자는 중 (내일 오전 일 못 함)"
	if is_hurt(p):
		return Injuries.text(_terr(), p)
	if _terr().secret != null and _terr().secret.is_shut(p):
		return SecretLogic.SCARED_WHY
	var look: String = ComfortVisits.text(_terr(), p)
	if look != "":
		return look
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
		return "사혈 뒤 쉬는 중"
	if p.satiety <= 0:
		return "굶는 중"
	if helping_site(p) != 0:  # 공사 거들기 (C-160)
		return "공사를 거드는 중 (%s)" % TerritoryLogic.building_data(_terr().by_uid(helping_site(p)).get("id", "house")).display_name
	match p.job:
		"build":
			return "일하는 중 (건축: 건축소 → 현장)"
		"gather", "food", "cook", "tax", "owner":
			return "일하는 중 (%s: %s)" % [JOB_TEXT[p.job], TerritoryLogic.building_data(_terr().by_uid(p.work).get("id", "house")).display_name]
	return IDLE_TEXT.get(idle_reason(p), "노는 중") + ("" if p.blood_vol > _rules().severe_anemia_threshold else " (심한 빈혈)")


## 일 이름 (상태창 · 목록 · 칸 툴팁): "건축공 (건축소)" · "채집 (벌목장)" · "요리 (식당)" · "노는 중" · "휴식 (…)"
func job_text(p: Dictionary) -> String:
	if p.job == "idle":
		var reason: String = idle_reason(p)
		return String(IDLE_TEXT.get(reason, "노는 중"))
	if p.work != 0:
		return "%s (%s)" % [JOB_TEXT[p.job], TerritoryLogic.building_data(_terr().by_uid(p.work).get("id", "house")).display_name]
	return String(JOB_TEXT[p.job])


# ── 하루 ──────────────────────────────────────────────

## 하루 식량 (대식가 ×1.5)
func food_need() -> float:
	var need: float = 0.0
	for p in people:
		need += _rules().food_per_resident * (1.5 if has_trait(p, "glutton") else 1.0)
	return need


## 오늘 「보통 · 짜내기」 사혈을 받을 수 있는 사람 (방침 기준 이상, 「우선」 먼저 → 혈액량 높은 순)
func donor_list() -> Array[Dictionary]:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	var threshold: int = int(r.donation_policies.get(policy, 60))
	var candidates: Array[Dictionary] = people.filter(func(p: Dictionary) -> bool:
		return p.donate != "exclude" and not is_hurt(p) and t.day > p.rest_until and not p.donated_today and (p.blood_vol >= threshold or p.donate == "priority") and p.blood_vol > r.severe_anemia_threshold)
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa: int = (1000 if a.donate == "priority" else 0) + a.blood_vol
		var pb: int = (1000 if b.donate == "priority" else 0) + b.blood_vol
		return pa > pb if pa != pb else a.id < b.id)
	return candidates


## 「보통 · 짜내기」 사혈 (병원): 자리 수만큼 방침 기준 이상인 영지민 → 피. {blood: int, count: int}
func donate(slots: int) -> Dictionary:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	var candidates: Array[Dictionary] = donor_list()
	var total: float = 0.0
	var count: int = 0
	for p: Dictionary in candidates.slice(0, slots):
		var taste: float = float(r.taste_mult.get(p.taste, 1.0))
		if p.taste == "rare" and t.count_on("blood_distillery") > 0:
			taste *= r.rare_blood_distill_mult  # 피 증류소 (C-011)
		var bath: float = r.bath_donation if int(p.get("bath_day", -1)) == t.day else 0.0  # 목욕탕 (C-044)
		total += r.donation_blood * taste * (1.0 + bath) * t.edict_donation_mult()
		p.blood_vol = maxi(p.blood_vol - r.donation_cost, 0)
		p.donations += 1
		p.donated_today = true
		count += 1
		if has_trait(p, "worshipper"):
			add_memory(p, "worship_donated")
			p.loyalty = clampi(p.loyalty + 2, 0, 100)
			_write_log(p, "worshipper_donated")
		else:
			if bool(t.secret.scale_effect("volunteer_mood", 0)):  # 성녀 영주: 스스로 받은 사혈 기분 +2 (C-157)
				add_memory_text(p, "volunteer", "스스로 받은 사혈", int(t.secret.scale_effect("volunteer_mood", 0)), 2)
			elif not bool(t.secret.scale_effect("donate_no_mood", false)):  # 자애의 길 이상: 사혈을 받아도 기분 안 상함 (C-157)
				add_memory(p, "donated")
			_write_log(p, "donated")
		if p.donations % 3 == 0:  # 가족이 3번째 사혈마다 기분 −
			for id: int in p.family:
				var other: Dictionary = by_id(id)
				if not other.is_empty():
					add_memory(other, "family_donated")
	return {"blood": roundi(total), "count": count}


## 「가볍게」 사혈: 혈액량 checkup_threshold↑인 사람만, 「우선」 → 높은 순으로 slots명. 피 계산은 보통 · 짜내기와 같고
## 혈액량 −checkup_cost · 기분 +2 「영주님이 건강을 챙겨 주심」 · 사혈 횟수(가족 기분)는 안 셈. 한 사람은 하루 한 번 (donated_today)
func checkup(slots: int) -> Dictionary:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	var candidates: Array[Dictionary] = checkup_list()
	var total: float = 0.0
	var count: int = 0
	for p: Dictionary in candidates.slice(0, slots):
		var taste: float = float(r.taste_mult.get(p.taste, 1.0))
		if p.taste == "rare" and t.count_on("blood_distillery") > 0:
			taste *= r.rare_blood_distill_mult
		var bath: float = r.bath_donation if int(p.get("bath_day", -1)) == t.day else 0.0
		total += r.donation_blood * taste * (1.0 + bath) * t.edict_donation_mult()
		p.blood_vol = maxi(p.blood_vol - r.checkup_cost, 0)
		p.donated_today = true
		count += 1
		if has_trait(p, "worshipper"):
			add_memory(p, "worship_donated")
		else:
			add_memory(p, "checkup", int(r.mood_values.get("checkup", 0)) + int(t.secret.scale_effect("checkup_mood", 0)))  # 고마움: 기분 +2 더 (C-157)
		_write_log(p, "checkup")
	return {"blood": roundi(total), "count": count}


## 오늘 「가볍게」 사혈을 받을 수 있는 사람 (「우선」 먼저 → 혈액량 높은 순)
func checkup_list() -> Array[Dictionary]:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	var list: Array[Dictionary] = people.filter(func(p: Dictionary) -> bool:
		return p.donate != "exclude" and not is_hurt(p) and t.day > p.rest_until and not p.donated_today and p.blood_vol >= r.checkup_threshold)
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if (a.donate == "priority") != (b.donate == "priority"):
			return a.donate == "priority"
		return a.blood_vol > b.blood_vol if a.blood_vol != b.blood_vol else a.id < b.id)
	return list


## 혈액량·건강 (낮이 끝날 때). fed = 오늘 끼니를 거르지 않았나.
## 포만감은 먹을 때 (배고프면 알아서, Kitchen · C-024)와 시간마다(fatigue_hour · night_sleep), 피로도도 시간마다 (C-020)
func daily_needs(fed: bool) -> void:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	for p in people:
		var regen: int = r.blood_regen  # C-109: 식당 가까운 집 보너스 없음
		if p.blood_vol <= r.anemia_threshold and EveningVisits.clinic_staffed(t):  # 치료소 빈혈 치료 (C-069)
			regen = roundi(regen * r.anemia_heal_mult)
		regen += r.blood_regen_trait if has_trait(p, "sturdy") else (-r.blood_regen_trait if has_trait(p, "frail") else 0)
		p.blood_vol = clampi(p.blood_vol + regen, 0, 100)
		var health: int = 3 + (r.hospital_health if EveningVisits.has_hospital(t) else 0)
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
	# 다툼: 기분 30↓ 앙숙끼리. 경비 서는 모험가가 있으면 말림 (C-195)
	var fought: Dictionary = {}
	var guards: int = _terr().guard_count() if _terr() != null else 0
	for p in people:
		for id: int in p.rivals:
			var other: Dictionary = by_id(id)
			if other.is_empty() or fought.has(p.id) or fought.has(id):
				continue
			if mood(p) <= r.mood_low and mood(other) <= r.mood_low and rng.randf() < r.fight_chance:
				fought[p.id] = true
				fought[id] = true
				if guards > 0:
					report.append("%s %s 다툴 뻔했지만 경비가 말렸습니다." % [BattleTypes.josa(String(p.name), "과", "와"), BattleTypes.josa(String(other.name), "이", "가")])
					continue
				for who in [p, other]:
					who.health = maxi(who.health - 5, 0)
					add_memory(who, "fight")
				_write_log(p, "fight", other.name)
				_write_log(other, "fight", p.name)
				report.append("%s %s 다퉜습니다. 둘 다 코피. 아까운 피입니다." % [BattleTypes.josa(String(p.name), "과", "와"), BattleTypes.josa(String(other.name), "이", "가")])
	for p in people.duplicate():
		for m: Dictionary in (p.memories as Array).duplicate():
			m.days -= 1
			if m.days <= 0:
				(p.memories as Array).erase(m)
		p.donated_today = false
		if p.health <= 0:
			report.append("%s 쓰러져 일어나지 못했습니다. 세바스가 조용히 삽을 챙겼습니다." % BattleTypes.josa(String(p.name), "이", "가"))
			_grieve(p, "family_died")
			remove(p)
			continue
		if mood(p) <= r.leave_mood:
			p.low_days += 1
		else:
			p.low_days = 0
		var t: TerritoryLogic = _terr()
		var leave_days: int = leave_days_needed()  # 고마움: 3 → 4일 (C-157) · 철의 통금 두 배 (C-055)
		if p.low_days >= leave_days:
			if t != null and bool(t.secret.scale_effect("no_leave", false)):  # 공포의 길 · 얼어붙은 마을: 못 떠남 (C-157)
				if p.low_days == leave_days:
					report.append("%s 떠나고 싶어 하지만 무서워서 못 떠납니다. 밤마다 짐을 쌌다 풉니다." % BattleTypes.josa(String(p.name), "은", "는"))
			else:
				report.append("%s 영지를 떠났습니다. (기분 %d가 %d일째)" % [BattleTypes.josa(String(p.name), "이", "가"), mood(p), p.low_days])
				remove(p)
		elif attitude(p) == "leaving" and p.low_days > 0:  # 태도 「떠날 마음」 (C-158): 하루 전 예고
			report.append("⚠ %s 짐을 싸고 있습니다. 이대로면 내일 떠납니다. (기분 %d가 %d일째)" % [BattleTypes.josa(String(p.name), "이", "가"), mood(p), p.low_days])


## 떠난 뒤에도 이야기에 나와 떠나보낼 수 없는 사람인가
func is_story(p: Dictionary) -> bool:
	return String(p.get("name", "")) in STORY_NAMES


## 떠나보내기 버튼이 막히는 까닭 ("" = 한 명이라도 보낼 수 있음)
func dismiss_block(list: Array[Dictionary]) -> String:
	if list.any(func(p: Dictionary) -> bool: return not is_story(p)):
		return ""
	return "%s 떠나보낼 수 없어요" % BattleTypes.josa(" · ".join(list.map(func(p: Dictionary) -> String: return String(p.name))), "은", "는")


## 이 사람들을 떠나보내면 치르는 값: {go 떠날 사람, stay 못 떠나보내 남는 사람, suspicion 의심, owed 품삯이 밀린 사람 수, owed_suspicion 그 때문에 더 오르는 의심,
## spouses 남는 부부 (따로 살아도), partners 같은 집에 남는 연인 · 서로 좋아함, mates 남는 같은 집 사람}. 의심은 한 사람씩 내보낸 것의 합, 기분은 남는 사람만
func dismiss_cost(list: Array[Dictionary]) -> Dictionary:
	var t: TerritoryLogic = _terr()
	var base: int = _rules().dismiss_suspicion
	var go: Array[Dictionary] = list.filter(func(p: Dictionary) -> bool: return not is_story(p))
	var spouses: Array[Dictionary] = []
	var partners: Array[Dictionary] = []
	var mates: Array[Dictionary] = []
	var cost: Dictionary = {"go": go, "stay": list.filter(is_story), "suspicion": 0, "owed": 0, "owed_suspicion": 0, "spouses": spouses, "partners": partners, "mates": mates}
	for p in go:
		cost.suspicion += t.secret.gain_of(base)
		if int(p.get("debt", 0)) > 0:
			cost.owed += 1
			cost.owed_suspicion += t.secret.gain_of(base * 2) - t.secret.gain_of(base)
		var spouse: Dictionary = by_id(int(p.get("spouse", 0)))
		if not spouse.is_empty() and not go.has(spouse):
			spouses.append(spouse)
		if t.by_uid(int(p.home)).is_empty():
			continue
		var bond: Dictionary = t.life.bond_of(int(p.id)) if t.life != null else {}
		for other in residents_of(int(p.home)):
			if go.has(other):
				continue
			if not bond.is_empty() and int(bond.id) == int(other.id):  # 같은 집에 사는 ♥ 상대 (C-256)
				partners.append(other)
			elif not mates.has(other):
				mates.append(other)
	cost.mates = mates.filter(func(p: Dictionary) -> bool: return not partners.has(p) and not spouses.has(p))
	cost.partners = partners.filter(func(p: Dictionary) -> bool: return not spouses.has(p))
	return cost


## 떠나보내기 (상태창 · 영지민 창): 영지에서 내보냄. 짝 · 같은 집 사람 기분, 의심 (품삯이 밀렸으면 한 번 더). 결과 문장 한 줄
func dismiss(list: Array[Dictionary]) -> String:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = _rules()
	var cost: Dictionary = dismiss_cost(list)
	var go: Array[Dictionary] = cost.go
	if go.is_empty():
		return dismiss_block(list)
	for other: Dictionary in cost.spouses:
		add_split(other)
	for other: Dictionary in cost.partners:
		add_memory_text(other, "sent_away", "짝을 떠나보냄", r.dismiss_partner_mood, r.dismiss_partner_days)
	for other: Dictionary in cost.mates:
		add_memory_text(other, "sent_away", "같은 집 사람이 쫓겨남", r.dismiss_house_mood, r.dismiss_house_days)
	for p in go:
		remove(p)
	var sus: int = int(cost.suspicion) + int(cost.owed_suspicion)
	t.secret.raise(sus, "떠나보낸 영지민")
	t.logistics.dirty = true
	return "%s 영지를 떠났습니다.%s%s" % [BattleTypes.josa(String(go[0].name), "이", "가") if go.size() == 1 else "%d명이" % go.size(),
		" 못 받은 품삯 이야기를 길에서 할 겁니다." if int(cost.owed) > 0 and go.size() == 1 else "", " (의심 +%d)" % sus if sus > 0 else ""]


## 부부가 갈라져 남은 사람 (면접 · 떠나보내기). 열쇠가 sent_away와 달라 「같은 집 사람이 쫓겨남」이 덮어쓰지 않음
func add_split(p: Dictionary) -> void:
	add_memory_text(p, "couple_split", "짝과 헤어짐", _rules().couple_split_mood, _rules().couple_split_days)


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
		line = BattleTypes.fill_name(line, arg)
	(p.log as Array).append("%d일: %s" % [_terr().day, line])
	while (p.log as Array).size() > 5:
		(p.log as Array).pop_front()


func write_log(p: Dictionary, key: String, arg: String = "") -> void:
	_write_log(p, key, arg)


## 일지에 그대로 한 줄 (의심 단계 소문 · 공공연한 비밀, C-020)
func add_log(p: Dictionary, line: String) -> void:
	(p.log as Array).append("%d일: %s" % [_terr().day, line])
	while (p.log as Array).size() > 5:
		(p.log as Array).pop_front()


## 사는 곳 짧게: "오두막" · "노숙"
func place_text_short(p: Dictionary) -> String:
	var b: Dictionary = _terr().by_uid(int(p.home)) if int(p.home) != 0 else {}
	return _terr().home_name(b) if not b.is_empty() else "노숙"


# ── 저장 ──────────────────────────────────────────────

func to_dict() -> Dictionary:
	return {"people": people.duplicate(true), "next_id": next_id, "policy": policy, "hurt_day": hurt_day, "hurt_from": hurt_from}


func load_dict(d: Dictionary) -> void:
	people.clear()
	next_id = int(d.get("next_id", 1))
	policy = String(d.get("policy", "light"))
	hurt_day = int(d.get("hurt_day", -1))
	hurt_from = int(d.get("hurt_from", -1))
	for raw: Dictionary in d.get("people", []):
		people.append(normalize_person(raw))
	for p in people:  # 옛 저장 (C-256 전): 서로 family가 상대 한 명뿐이고 성별이 다르면 부부
		if bool(p.get("_old_spouse", false)):
			p.erase("_old_spouse")
			var fam: Array = p.family
			var o: Dictionary = by_id(int(fam[0])) if fam.size() == 1 else {}
			if not o.is_empty() and Array(o.family) == [int(p.id)] and String(o.gender) != String(p.gender):
				p.spouse = int(o.id)
	for p in people:
		p.erase("_old_spouse")
	_part_names()
	for raw: Dictionary in d.get("children", []):  # C-062 전 저장: 아이는 바로 어른 영지민으로
		people.append(_adult_from_child(raw))


## 옛 저장에서 이미 겹친 이름: 먼저 온 사람은 그대로, 뒤에 온 사람에게 별명 (「작은 에밀」). 사람은 번호로 찾으니 이름만 바뀜
func _part_names() -> void:
	var seen: Array[String] = []
	for p: Dictionary in people:
		p.name = table.distinct(String(p.name), seen)
		seen.append(String(p.name))


## 옛 저장의 아이 → 어른 영지민 (솜씨는 부모 중 하나를 닮음 ★1, 집 · 일은 아직 없음, C-062)
func _adult_from_child(raw: Dictionary) -> Dictionary:
	var parents: Array[Dictionary] = []
	for key: String in ["mother", "father"]:
		var o: Dictionary = by_id(int(raw.get(key, 0)))
		if not o.is_empty():
			parents.append(o)
	var skill: String = SKILL_IDS[0]
	if not parents.is_empty() and not (parents[0].skills as Dictionary).is_empty():
		skill = String((parents[0].skills as Dictionary).keys()[0])
	var gender: String = String(raw.get("gender", "m"))
	var saved_id: int = next_id
	next_id = int(raw.get("id", next_id))
	var p: Dictionary = make("born", "human", {"name": String(raw.get("name", "")), "gender": gender, "job": "", "skills": {skill: 1}})
	next_id = maxi(saved_id, int(p.id) + 1)
	p.satiety = int(raw.get("satiety", 70))
	for o in parents:
		(p.family as Array).append(o.id)
		(o.family as Array).append(p.id)
	return p


## JSON에서 읽은 영지민 한 명을 정리 (수가 float로 옴 · 예전 저장 값 바꾸기). 면접 지원자(GateLogic)도 씀
func normalize_person(raw: Dictionary) -> Dictionary:
	var p: Dictionary = raw.duplicate(true)
	if not p.has("fatigue"):  # 예전 저장: 수면(높을수록 좋음) → 피로도 (C-020)
		p.fatigue = clampi(100 - int(p.get("sleep", 70)), 0, 100)
	p.erase("sleep")
	p.erase("had_child")  # C-062: 아이 없음
	p.erase("birth_day")
	p.erase("fear")  # C-157: 개인 공포 없앰 → 통치 저울 (TerritoryLogic.from_dict가 옛 평균을 저울로)
	if not p.has("gender"):  # 예전 저장: 성별이 없었음 → id로 반반
		p.gender = "m" if int(p.get("id", 0)) % 2 == 1 else "f"
	if int(p.get("years", 0)) <= 0:  # 예전 저장 (C-307 전): 숫자 나이가 없음 → 정해진 인물 (원래 주민)은 그 나이, 나머지는 그림에 맞는 범위에서 번호로
		var fixed: int = table.special_years(String(p.get("name", ""))) if String(p.get("origin", "")) == "native" else 0
		p.years = fixed if fixed > 0 else years_for(int(p.get("id", 0)), String(p.gender))
	p.years = int(p.years)
	p.age = table.age_band(p.years)
	p.down = bool(p.get("down", false))
	p.late_day = int(p.get("late_day", -1))
	for key in ["id", "home", "work", "satiety", "fatigue", "blood_vol", "health", "loyalty", "donations", "low_days", "petition_day", "rest_until", "stand"]:
		p[key] = int(p.get(key, 0))
	p.sick_until = int(p.get("sick_until", -1))
	p.hurt_at = int(p.get("hurt_at", -1))  # 부상 (없으면 안 다침)
	p.treat_until = int(p.get("treat_until", -1))
	p.treat_uid = int(p.get("treat_uid", 0))
	p.paid = bool(p.get("paid", false))  # 금화 장부 (C-186): 계약금을 받고 온 사람 (시작 날 전에도 품삯, C-317) · 밀린 품삯
	p.debt = int(p.get("debt", 0))
	p.erase("raise_no")  # 옛 저장 (C-317 전)
	p.erase("raise_day")
	for key in ["debt_since", "leave_day"]:
		p[key] = int(p.get(key, -1))
	p.out_day = int(p.get("out_day", -1))  # 「내보내기」 한 날 (C-078)
	p.last_meals = Array(p.get("last_meals", [])).map(func(x: Variant) -> String: return String(x))
	for key in []:
		p[key] = int(p.get(key, 0))
	for kind in ["family", "friends", "rivals"]:
		var ids: Array = []
		for id in p.get(kind, []):
			ids.append(int(id))
		p[kind] = ids
	var artisan: String = String(p.get("artisan", ""))
	if artisan != "" and p.has("skills"):  # 옛 저장 (C-258 전): 밤에 데려온 장인은 ★4 → ★5
		var art_skill: String = String(_rules().artisans.get(artisan, ["", "", ""])[2])
		if art_skill != "" and (p.skills as Dictionary).has(art_skill):
			p.skills[art_skill] = maxi(int(p.skills[art_skill]), _rules().artisan_skill)
	if not p.has("spouse"):
		p["_old_spouse"] = true  # load_dict가 옛 부부를 되살림 (C-256)
	p.spouse = int(p.get("spouse", 0))
	var skills: Dictionary = {}
	for key: String in p.get("skills", {}):
		var to: String = "farm" if key == "hunt" else key  # 사냥 솜씨는 없어짐 (C-195) → 농사
		skills[to] = maxi(int(skills.get(to, 0)), int(p.skills[key]))
	var best: String = GateLogic.top_skill({"skills": skills})  # 옛 저장의 솜씨 둘: ★이 높은 하나만 (같으면 먼저 적힌 것)
	p.skills = {best: int(skills[best])} if best != "" else {}
	for gone: String in ["exp", "trait_offer", "heir"]:  # C-330: ★은 처음 받은 그대로 — 옛 저장의 경험 · 특성 고르기 · 배운 장인 표시는 버림
		p.erase(gone)
	var memories: Array = []
	for m: Dictionary in p.get("memories", []):
		memories.append({"key": String(m.key), "text": String(m.text), "value": int(m.value), "days": int(m.days)})
	p.memories = memories
	p.donated_today = bool(p.get("donated_today", false))
	p.shift = String(p.get("shift", "day"))
	p.favorite = String(p.get("favorite", "bread" if int(p.id) % 2 == 0 else "canteen"))  # C-059 전 저장: id로 반반
	p.work_pref = int(p.get("work_pref", 0))
	p.home_pref = int(p.get("home_pref", 0))
	if p.get("job_pref", "") == "rest":  # 예전 "쉬게 하기" → 근무 쉬기
		p.job_pref = ""
		p.shift = "rest"
	return p


# ── 근무·수면 (residents.md 7-1) ──────────────────────

## 근무 이름 (상태창·목록)
const SHIFT_TEXT: Dictionary = {"day": "낮 근무", "night": "밤 근무", "both": "연속 근무", "rest": "쉬기"}


## 근무 시작 (낮 06:00): 오늘 낮 근무에 드는지 정해 둠 (중간에 근무를 바꿔도 오늘은 그대로, logistics)
func start_shift(phase: String) -> void:
	for p in people:
		p.on_shift = (String(p.get("shift", "day")) in [phase, "both"])


## 긴 근무 기억 열쇠
const LONG_WORK: String = "long_work"
## 오늘 칸에 앉아 낮 근무를 한 사람 id → true (저장 안 함: 낮에 불러오면 그 뒤 시간부터 다시 적힘)
var worked_today: Dictionary = {}


## 새벽 결산: 어제 칸에서 낮 근무를 한 영지민에게 「어제 n시간 일함」 (하루). 지쳐서 일찍 멈춘 사람도 그날 근무 시간대로
func remember_long_work() -> void:
	var t: TerritoryLogic = _terr()
	var minutes: int = t.work_end()
	for p: Dictionary in people:
		if not worked_today.has(int(p.id)) and not _on_day_job(p):
			continue
		var both: bool = String(p.get("shift", "day")) == "both"
		var value: int = _rules().long_work_both_mood if both else t.long_work_mood(minutes)
		if value != 0:
			add_memory_text(p, LONG_WORK, "어제 낮밤을 이어 일함" if both else "어제 %s 일함" % TerritoryLogic.work_length_text(minutes), value, 1)
	worked_today.clear()


func has_long_work() -> bool:
	return people.any(func(p: Dictionary) -> bool: return (p.memories as Array).any(func(m: Dictionary) -> bool: return String(m.key) == LONG_WORK))


## 지금 칸에 앉아 낮 근무를 하는 영지민인가
func _on_day_job(p: Dictionary) -> bool:
	return String(p.job) != "idle" and int(p.work) != 0 and bool(p.get("on_shift", true)) and _terr().holiday_day != _terr().day and works_in(p, "day")


## 영지민 낮 한 시간 (06:00부터 h번째)이 지남 — 피로도 (residents.md 7-2, C-020).
## 일하면 +3 (100이면 그 자리에서 쓰러져 잠 → 다음 날 오전 일 못 함) · 쓰러져 자면 노숙만큼 회복 ·
## 밤 근무 영지민은 06:00~14:00 낮잠, 「쉬기」 근무 · 쓰러진 다음 날 오전은 집에서 잠. 근무 시간이 끝나면 다 같이 잠 (C-039)
func fatigue_hour(h: int) -> void:
	var r: TerritoryRules = _rules()
	var t: TerritoryLogic = _terr()
	var laid_up: Dictionary = {}  # 이 시간에 이미 다쳐 있던 사람
	for p in people:
		if is_hurt(p):
			laid_up[int(p.id)] = true
	Injuries.roll(t, t.logistics.take_worked())  # 피로를 올리기 전 값으로
	for p in people:
		if _on_day_job(p):
			worked_today[int(p.id)] = true
		if p.get("down", false):
			p.fatigue = maxi(int(p.fatigue) - r.sleep_rough, 0)
			p.satiety = maxi(int(p.satiety) - r.satiety_sleep_hour, 0)
			continue
		var shift: String = String(p.get("shift", "day"))
		var late: bool = int(p.get("late_day", -1)) == t.day and h < r.collapse_late_hours
		var asleep: bool = false
		if laid_up.has(int(p.id)):  # 다친 사람: 집에서 쉬는 동안은 잘 때처럼 풀림, 치료소에 간 동안은 그대로
			if not t.logistics.to_clinic(int(p.id)):
				p.fatigue = maxi(int(p.fatigue) - sleep_rate(p), 0)
				asleep = true
		elif (shift == "day" or shift == "both") and p.get("on_shift", true) and not late and int(p.fatigue) < r.rest_stop:
			if not t.life.charmed(p) and not t.life.evening() and not t.logistics.order_rest(int(p.work)):  # 눈빛 받은 사람 · 광장 축제 중 · 가공 주문 끝 · 0개로 앉아 쉬는 사람은 안 지침 (C-031 · C-068 · C-077)
				p.fatigue = int(p.fatigue) + (mini(r.rest_work_hour, r.sup_ironman_hour) if _under_ironman(p) else r.rest_work_hour)
			if p.fatigue >= 100:
				collapse(p)
		elif shift == "rest" or late or (shift == "night" and h < r.night_hours):
			p.fatigue = maxi(int(p.fatigue) - sleep_rate(p), 0)
			asleep = true
		# 포만감 (residents.md 7-3): 깨어 있으면 −3, 자면 −1
		p.satiety = maxi(int(p.satiety) - (r.satiety_sleep_hour if asleep else r.satiety_awake_hour), 0)


## 「철인」 관리인이 감독하는 건물에서 일하나
func _under_ironman(p: Dictionary) -> bool:
	var b: Dictionary = _terr().by_uid(int(p.work))
	return not b.is_empty() and Foremen.sup_trait_on(_terr(), b, "ironman")


## 피로 100: 그 자리에서 쓰러져 잠 (오늘 남은 시간 일 안 함, 다음 날 오전도 못 함)
func collapse(p: Dictionary) -> void:
	p.fatigue = 100
	p.down = true
	p.late_day = _terr().day + 1
	_write_log(p, "collapsed")


## 이 영지민이 오늘 밤 노숙하나 (집 없음, C-020)
func sleeps_rough(p: Dictionary) -> bool:
	return p.home == 0


## 잠 회복 (시간당): 집 단계마다 (rules.home_tiers) · 노숙 −3, 게으름 −1 더
func sleep_rate(p: Dictionary, rough: bool = false) -> int:
	var r: TerritoryRules = _rules()
	var rate: int = r.sleep_rough
	if not rough and p.home != 0:
		var home: Dictionary = _terr().by_uid(p.home)
		rate = _terr().home_sleep(home) if not home.is_empty() else r.sleep_rough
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
			if not _terr().logistics.order_rest(int(p.work)):  # 가공 0개 · 주문 끝이면 앉아 쉼 (C-077)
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
	return {"rough": rough_names, "down": down_names}


# ── 집 (residents.md 8장, C-020 · C-062) ──────────────

## 영지민 수 (감찰 · 화면 위 인구 · 세금)
func population() -> int:
	return people.size()


## 영지 포만감 평균 (screens.md ⑧-1)
func average_satiety() -> int:
	if people.is_empty():
		return 0
	var total: int = 0
	for p in people:
		total += int(p.satiety)
	return roundi(float(total) / people.size())


## 영지 피로도 평균 (screens.md ⑧-1)
func average_fatigue() -> int:
	if people.is_empty():
		return 0
	var total: int = 0
	for p in people:
		total += int(p.fatigue)
	return roundi(float(total) / people.size())


## 밤의 미사 (핏빛 예배당, C-011): 숭배자가 아닌 영지민 n명(신자 빼고)이 숭배자로 (공포 → 충성은 통치 저울 +5, C-157). 바뀐 이름들
func chapel_mass(n: int) -> Array[String]:
	var names: Array[String] = []
	var pool: Array[Dictionary] = people.filter(func(p: Dictionary) -> bool: return not has_trait(p, "worshipper") and not has_trait(p, "pious"))
	for i in mini(n, pool.size()):
		var p: Dictionary = pool.pop_at(_rng().randi_range(0, pool.size() - 1))
		(p.traits as Array).append("worshipper")
		names.append(p.name)
	return names


