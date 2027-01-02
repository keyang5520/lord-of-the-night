## 밤 지도 한 장 (C-117 · C-175): 영지(성)가 가운데, 이웃 영지 4곳 (서 · 동 · 남 · 북)마다 줄기 23칸 + 가지 + 잔가지, 띠 4개 (성 둘레 원), 영지끼리 닿는 곳 8 (C-320).
## docs/data/night_sites.csv (자리 · 좌표 · 띠) · night_roads.csv (길)을 읽어 data/field/maps/frontier.tres 를 만든다 (다시 돌리면 덮어씀).
## 표는 docs/systems/field-play.md 4장. 실행: Godot --headless --path . --script res://tools/make_frontier.gd
## 자리 이름은 「구역 이름 · 종류」 자동, 거점 · 강한 몹 · 핵심부 이름은 CSV label. 적 레벨 = 줄기 칸 표 (가지 +0 · 잔가지 +1 · 남 지하는 층마다 +1)
## 길 종류: trunk · branch · twig (나무) · cross_path 오솔길 · cross_link 닿는 길 · cross_portal 포탈 길 (가운데 · 끝에 대각선 포탈 거점) · hidden 숨은 길 (C-176)
extends SceneTree

const OUT: String = "res://data/field/maps/frontier.tres"
const SITES_CSV: String = "res://docs/data/night_sites.csv"
const ROADS_CSV: String = "res://docs/data/night_roads.csv"
## 길 하나 (분): 모두 같음
const ROAD_MINUTES: int = 20
## 줄기 칸 1~23의 적 레벨 (0번은 성). 7 · 14 · 20 = 포탈 거점, 5 경계 강적, 17 문지기, 23 핵심부
const TRUNK_LEVEL: Array[int] = [1, 1, 2, 2, 3, 4, 5, 5, 6, 6, 7, 7, 8, 8, 8, 9, 9, 10, 11, 11, 11, 11, 12, 12]

## 영지 × 구역 (들머리 · 경계 · 바깥 · 깊은 곳 · 내성): [구역 이름, 적 무리 (";" 후보, "|" 한 무리)]
const ZONES: Dictionary = {
	"west": [
		["숲 어귀", "wolf|wolf;wolf|wolf|wolf;wolf|wolf|wolf"],
		["늑대 굴 숲", "wolf|wolf;wolf|wolf|wolf;wolf|sigil_wolf;wolf|spider"],
		["짙은 숲", "wolf|spider;spider|spider|wolf;bat_swarm|wolf|wolf;bat_swarm|spider|bat_swarm"],
		["늑대인간 숲", "were_scout|wolf;were_scout|wolf|wolf;bat_swarm|sigil_wolf|wolf"],
		["부족 성소", "were_scout|were_scout|wolf;were_scout|sigil_wolf|wolf"],
	],
	"east": [
		["큰길 어귀", "bandit|bandit_archer;bandit|bandit;road_patrol|road_patrol"],
		["검문소 들판", "bandit|road_patrol;bandit|bandit_archer;wolf|wolf|wolf;bandit_raider|bandit_archer|bandit"],
		["남작령 들판", "road_patrol|road_patrol|bandit_archer;road_patrol|bandit_raider|road_patrol;bandit_raider|bandit_archer|bandit"],
		["도적 언덕", "bandit_raider|powder_bandit|bandit;bandit|bandit_archer|powder_bandit"],
		["남작 성 아랫마을", "road_patrol|bandit_raider|road_patrol;bandit_raider|powder_bandit|bandit_archer"],
	],
	"south": [
		["순례길 어귀", "bandit|priest;ruin_skeleton|ruin_skeleton"],
		["묘지", "silver_monk|priest;silver_monk;ruin_skeleton|ruin_skeleton"],
		["마을 유적", "ruin_skeleton|ruin_golem;ruin_skeleton|wraith;ghoul|ruin_skeleton;bandit|priest|bandit"],
		["지하 묘소 언덕", "ruin_skeleton|ghoul;ghoul|ghoul|wraith;ruin_golem|ruin_skeleton|wraith"],
		["수도원 경내", "silver_monk|wraith;priest|ghoul|silver_monk"],
	],
	"north": [
		["산길 어귀", "ore_beast|wolf;ore_beast;wolf|wolf|ore_beast"],
		["광산 입구", "ore_beast|bat_swarm;ore_beast|ore_beast;bat_swarm|bat_swarm|ore_beast"],
		["광산", "dwarf_shield|dwarf_gunner;turret|dwarf_shield;ore_beast|ore_beast"],
		["드워프 국경", "dwarf_shield|dwarf_gunner;dwarf_shield|dwarf_shield|dwarf_gunner"],
		["국경 요새", "dwarf_shield|dwarf_shield|dwarf_gunner|turret;dwarf_shield|dwarf_shield|dwarf_gunner"],
	],
}
## 자리 종류 이름: 영지 → [줄기, 가지, 잔가지]
const KIND_WORDS: Dictionary = {"west": ["숲길", "샛길", "짐승 길"], "east": ["큰길", "갈래길", "오솔길"],
	"south": ["순례길", "옛길", "지하 묘소"], "north": ["산길", "벼랑길", "갱도"]}
## 사냥 핀 종류: 영지 → 구역 5개마다 (들머리 … 내성) "|" 후보
const HUNT_KINDS: Dictionary = {
	"west": ["beast", "beast", "beast", "beast", "beast"],
	"east": ["bandit", "beast|bandit", "bandit|patrol", "bandit", "patrol|bandit"],
	"south": ["ruin|church", "church", "ruin", "ruin", "church|ruin"],
	"north": ["beast", "beast", "patrol|beast", "patrol", "patrol"],
}
## 특별 핀 (밤마다 1~2개가 이 중에서): 영지 → 가지 자리에 넷 중 하나꼴로 하나씩
const SPECIAL_KINDS: Dictionary = {"west": ["spring", "trap", "grave", "lost"], "east": ["convoy", "peddler", "lost", "caravan"],
	"south": ["altar", "grave", "convoy", "spring"], "north": ["peddler", "lost"]}
## 자리 종류 → 자주 나오는 묶음을 고를 비율 (rules.tres pin_ratio_* 와 같은 값)
const FAVOR_RATIO: Dictionary = {"trunk": [["battle", 60], ["elite", 10], ["event", 10], ["gather", 10], ["treasure", 10]],
	"branch": [["battle", 45], ["event", 20], ["gather", 25], ["treasure", 10]],
	"twig": [["battle", 30], ["event", 30], ["gather", 40]]}
## 포탈 거점 마을 일 (줄기 칸 → gift 선물 · quest 의뢰 · fight 짧은 전투). 교차 마을은 의뢰
const BASE_TASKS: Dictionary = {7: "gift", 14: "quest", 20: "fight"}
## 14칸 마을 넷은 여는 법이 저마다 (C-322): 글 · 고르기는 data/field/small_villages.tres
const SITE_TASKS: Dictionary = {"w_t14": "kiln", "e_t14": "toll", "s_t14": "regrave", "n_t14": "quiet"}
## 종족 마을 = 영지의 첫 포탈 거점 (C-117: 종족 마을은 거점 마을로 합침)
const VILLAGES: Dictionary = {"n_t7": "dwarf_village", "w_t7": "wolf_village", "e_t7": "goblin_market", "s_t7": "wraith_abbey"}
## 고정 장소: 영지 → {붙은 줄기 칸: [가지의 몇 번째 칸, 핀 종류 또는 "wanted:<id>"]}
const FIXED: Dictionary = {
	"north": {9: [2, "scout"], 12: [2, "depot"], 15: [2, "workshop"]},
	"east": {12: [1, "wanted:black_powder"]}, "west": {15: [1, "wanted:iron_howl"]},
}

## 강한 몹 (C-119): 자리 (role elite 경계 강적 · gate 문지기) → [적 id, 이름, 무리, 레벨]. 늘 지도에 있고 날짜 마감 없음
const STRONG: Dictionary = {
	"w_t5": ["ash_fang", "잿빛 송곳니", "ash_fang", 1, [0.7, 0.9]],  # C-139: 서장 영주 + 하겐 (Lv1, 혼자 나오고 늑대를 부름). 다섯째 = 서장 동안 [HP · 공격력 배율] (C-146)
	"e_t5": ["checkpoint_captain", "검문소 대장", "road_patrol|checkpoint_captain|road_patrol", 4],
	"s_t5": ["axe_prior", "은도끼 수도사단", "silver_monk|axe_prior|silver_monk", 4],
	"n_t5": ["mine_golem", "광산 골렘", "ore_beast|mine_golem|ore_beast", 4],
	"w_t17": ["moon_wolf", "달의 늑대", "were_scout|moon_wolf|sigil_wolf", 10],
	"e_t17": ["gold_tooth_varg", "금니 바르그", "powder_bandit|gold_tooth_varg|bandit_raider", 10],
	"s_t17": ["bone_abbot", "뼈 수도원장", "wraith|bone_abbot|ruin_golem", 10],
	"n_t17": ["dwarf_commander", "국경 사령관", "dwarf_shield|dwarf_commander|dwarf_gunner", 10],
}
## 핵심부 결전 (C-119): 영지 → 영주 이름 · 군 이름 (「○○ 진격까지 2일」) · 무릎 꿇는 상징 · 레벨 · 연속 전투 3 (성벽 → 안뜰 → 영주) · 원군 (다른 영지가 잠잠하면 그 영지 경비 1명이 적으로 안 옴 → 성벽 적 −1 대신 임시)
const FINALE: Dictionary = {
	"west": {"lord": "은갈기 아스트라", "army": "은갈기 부족", "symbol": "은빛 갈기 깃발", "level": 12,
		"battles": ["were_scout|were_scout|sigil_wolf|wolf", "were_scout|sigil_wolf|were_scout", "were_scout|astra|sigil_wolf"]},
	"east": {"lord": "베르톨트 케일", "army": "남작군", "symbol": "남작의 인장 반지", "flag": "케일 가문 깃발", "level": 12,
		"battles": ["road_patrol|road_patrol|crossbowman|road_patrol", "road_patrol|bandit_raider|crossbowman", "road_patrol|baron|crossbowman"]},
	"south": {"lord": "망령 수도원장 오도", "army": "수도원군", "symbol": "은 성물함", "level": 12,
		"battles": ["ruin_skeleton|ruin_golem|wraith|ruin_skeleton", "silver_monk|priest|wraith", "silver_monk|abbot|wraith"]},
	"north": {"lord": "강철수염 브론", "army": "브론군", "symbol": "브론의 강철 망치", "level": 12,
		"battles": ["dwarf_shield|turret|dwarf_gunner|dwarf_shield", "dwarf_shield|dwarf_gunner|turret", "dwarf_shield|bron|dwarf_gunner"]},
}

## 서장 튜토리얼 밤 1 (C-139 · C-143): 서 1~4칸 (흔적 셋 · 하겐 구출) → 숨 고르기 (서 4칸, NightMapLogic) → 서 5칸 잿빛 송곳니 (STRONG).
## tclue = 이 핀의 첫 전투를 이기면 (전투가 없으면 살피면) 얻는 송곳니 흔적 번호 · ostep = 끝내는 서장 단계 · guest = 그 전투만 함께 싸우는 모험가 (하겐)
## intro = 도착하면 바로 전투 앞 연출 (C-167 몰린 사냥꾼).
## 서장 (C-146): 서 줄기 1~5칸 한 줄, 앞 칸을 끝내야 다음 칸. tmult = [적 HP 배율, 적 공격력 배율] — 카드 · 아이템 · [자동] 없이도 이기게 (tests/balance_night_map.gd, C-004)
const TUTORIAL: Dictionary = {
	1: [
		{"site": "w_t1", "kind": "beast", "battles": ["wolf|wolf"], "level": 1, "lessons": [1], "ostep": "p_wolves", "tmult": [0.6, 0.8]},
		# 첫 정예 (C-098): 늑대 우두머리 혼자 (영주 혼자), 이기면 흔적 ① 잿빛 털 · 매혹의 눈 (C-125)
		{"site": "w_t2", "kind": "beast", "battles": ["wolf_alpha"], "level": 1, "lessons": [2], "title": "늑대 우두머리의 무리", "tclue": 1, "tmult": [0.6, 0.6]},
		{"site": "w_t3", "kind": "clue", "tclue": 2},
		# C-167: 도착하면 바로 전투 앞 연출 (intro) → 전투
		{"site": "w_t4", "kind": "beast", "battles": ["wolf|wolf|wolf"], "level": 1, "lessons": [3], "title": "몰린 사냥꾼", "tclue": 3, "guest": "h_bram", "tmult": [0.6, 0.6], "intro": "bram_rescue"},
	],
}


func _init() -> void:
	var map := NightMapData.new()
	map.id = "frontier"
	map.display_name = "황혼 변경"
	for realm: String in ZONES:
		for i in NightMapData.PARTS.size():
			var first_k: int = 1 if i == 0 else int(NightMapData.PARTS[i - 1][0]) + 1
			map.zones.append({"id": "%s_%s" % [realm, NightMapData.PARTS[i][1]], "name": ZONES[realm][i][0], "enemy_level": TRUNK_LEVEL[first_k], "encounters": ZONES[realm][i][1]})
	var rows: Array[Dictionary] = _read_csv(SITES_CSV)
	var road_rows: Array[Dictionary] = _read_csv(ROADS_CSV)
	var by_id: Dictionary = {}
	for row in rows:
		assert(not by_id.has(row.id), "자리 겹침 %s" % row.id)
		by_id[row.id] = row
	# 붙은 줄기 칸 (near_k) = CSV trunk_k (C-175: 가지 · 잔가지 · 숨은 칸도 붙은 줄기 칸이 적혀 있음)
	var near: Dictionary = {"castle": 0}
	for row in rows:
		near[row.id] = int(row.trunk_k) if row.trunk_k != "" else 0
	# 잔가지 몇 번째 칸 (twig_i) · 잔가지 길이 (twig_depth): 잔가지 길만 따라 잔가지가 아닌 자리에서 몇 칸
	var twig_i_of: Dictionary = _twig_steps(by_id, road_rows)
	var twig_depth_of: Dictionary = _twig_depths(by_id, road_rows, twig_i_of)
	var branch_cell: Dictionary = {}  # 가지 자리 → 그 가지의 몇 번째 칸
	for row in rows:
		var sid: String = row.id
		var realm: String = row.realm
		var kind: String = row.kind
		var k: int = int(near.get(sid, 0))
		var depth: int = int(twig_depth_of.get(sid, 0))
		var twig_i: int = int(twig_i_of.get(sid, 0))
		var part_i: int = _part_index(k)
		var site: Dictionary = {"id": sid, "realm": realm, "kind": kind, "trunk_k": int(row.trunk_k) if kind == "trunk" else 0, "near_k": k, "band": int(row.band),
			"twig_depth": depth, "twig_end": kind == "twig" and _twig_leaf(sid, twig_i, road_rows, twig_i_of), "role": row.role,
			"pos": Vector2(float(row.x), float(row.y)), "zone": "%s_%s" % [realm if realm != "" else "west", NightMapData.PARTS[part_i][1]], "pins": ""}
		if kind == "branch" and row.new != "1":  # 고정 장소는 C-117 가지에만 (새 가지 id는 칸 번호 규칙이 다름)
			branch_cell[sid] = int(sid.get_slice("_", 2))
		# 적 레벨
		var level: int = TRUNK_LEVEL[clampi(k, 0, 23)]
		if kind == "twig":
			level += twig_i if realm == "south" else 1
		site.enemy_level = level
		# 방향 규칙 꼬리표 (C-097): 동 큰길 = 줄기 · 남 지하 = 잔가지 (층) · 북 드워프 칸 = 바깥부터 · 갱도 = 북 잔가지
		if realm == "east" and kind == "trunk":
			site.road = true
		if realm == "south" and kind == "twig":
			site.depth = twig_i
		if realm == "north" and kind == "twig":
			site.ore = true
			if bool(site.twig_end) and depth == 3 and row.role == "":
				site.crystal = true
		elif realm == "north" and k >= 8:
			site.dwarf = true
		# 이름
		if row.label != "":
			site.name = row.label
		elif kind == "hidden":  # 숨은 칸 (C-176): 이름은 NightMapLogic.HIDDEN
			site.name = String(NightMapLogic.HIDDEN.get(String(row.role).trim_prefix("hidden_"), {}).get("name", "숨은 자리"))
		elif kind == "twig" and realm == "south":
			site.name = "%s · 지하 묘소 %d층" % [ZONES[realm][part_i][0], twig_i]
		elif bool(site.get("crystal", false)):
			site.name = "%s · 수정 동굴" % ZONES[realm][part_i][0]
		else:
			var word: String = KIND_WORDS[realm][["trunk", "branch", "twig"].find(kind)]
			site.name = "%s · %s%s" % [ZONES[realm][part_i][0], word, " %d" % k if kind == "trunk" else (" 끝" if bool(site.twig_end) else "")]
		# 역할
		if row.role == "base":
			site.task = SITE_TASKS.get(sid, BASE_TASKS.get(int(site.trunk_k), "quest"))
			if VILLAGES.has(sid):
				site.village = VILLAGES[sid]
			if kind == "cross":
				site.enemy_level = 7
		# 놓일 핀
		if row.role == "" and not bool(site.twig_end):
			site.pins = _pins_for(site, part_i)
		map.sites.append(site)
	# 고정 장소 (드워프 장소 · 현상수배)
	var fixed_left: Dictionary = FIXED.duplicate(true)
	for site in map.sites:
		var fixed: Dictionary = fixed_left.get(String(site.realm), {})
		if not branch_cell.has(site.id) or not fixed.has(int(site.near_k)) or int(branch_cell[site.id]) != int(fixed[int(site.near_k)][0]):
			continue
		var what: String = fixed[int(site.near_k)][1]
		if what.begins_with("wanted:"):
			site.wanted = what.get_slice(":", 1)
			site.pins = String(site.pins) + "|wanted"
		else:
			site.pins = what
		fixed.erase(int(site.near_k))  # 영지마다 한 곳
	for r in road_rows:
		assert(by_id.has(r.a) and by_id.has(r.b), "길 %s—%s" % [r.a, r.b])
		map.roads.append({"a": r.a, "b": r.b, "minutes": ROAD_MINUTES, "kind": r.kind})
	for site_id: String in STRONG:
		assert(by_id.has(site_id) and String(by_id[site_id].role) in ["elite", "gate"], "강한 몹 자리 %s" % site_id)
		var st: Array = STRONG[site_id]
		map.strong[site_id] = {"unit": st[0], "name": st[1], "group": st[2], "level": st[3]}
		if st.size() > 4:  # 서장 적 배율 (C-146)
			map.strong[site_id].tmult = st[4]
	map.finale = FINALE.duplicate(true)
	map.tutorial = TUTORIAL.duplicate(true)
	for problem: String in map.layout_problems():  # C-147: 자리 간격 0.014 · 길 엇갈림 (night_sites.csv 좌표를 고칠 것)
		push_warning("night_sites.csv %s" % problem)
		print("경고 %s" % problem)
	var err: int = ResourceSaver.save(map, OUT)
	print("frontier.tres: 자리 %d · 길 %d · 구역 %d (%s)" % [map.sites.size(), map.roads.size(), map.zones.size(), "ok" if err == OK else "오류 %d" % err])
	quit(0 if err == OK else 1)


## 잔가지 자리 → 잔가지가 아닌 자리에서 잔가지 길로 몇 칸 (1부터)
func _twig_steps(by_id: Dictionary, road_rows: Array[Dictionary]) -> Dictionary:
	var links: Dictionary = {}
	for r in road_rows:
		if r.kind == "twig":
			for pair: Array in [[String(r.a), String(r.b)], [String(r.b), String(r.a)]]:
				if not links.has(pair[0]):
					links[pair[0]] = []
				(links[pair[0]] as Array).append(pair[1])
	var steps: Dictionary = {}
	var queue: Array[String] = []
	for id: String in links:
		if String(by_id[id].kind) != "twig":
			steps[id] = 0
			queue.append(id)
	var head: int = 0
	while head < queue.size():
		var cur: String = queue[head]
		head += 1
		for other: String in links[cur]:
			if not steps.has(other):
				steps[other] = int(steps[cur]) + 1
				queue.append(other)
	for id: String in steps.keys():
		if String(by_id[id].kind) != "twig":
			steps.erase(id)
	return steps


## 잔가지 자리 → 그 잔가지 줄 (잔가지 길로 이어진 잔가지들)의 가장 먼 칸 수
func _twig_depths(_by_id: Dictionary, road_rows: Array[Dictionary], steps: Dictionary) -> Dictionary:
	var group: Dictionary = {}  # 잔가지 → 묶음 번호
	var links: Dictionary = {}
	for r in road_rows:
		if r.kind == "twig" and steps.has(r.a) and steps.has(r.b):
			(links.get_or_add(String(r.a), []) as Array).append(String(r.b))
			(links.get_or_add(String(r.b), []) as Array).append(String(r.a))
	var depth_of: Dictionary = {}
	for id: String in steps:
		if group.has(id):
			continue
		var members: Array[String] = [id]
		group[id] = true
		var i: int = 0
		while i < members.size():
			for other: String in links.get(members[i], []):
				if not group.has(other):
					group[other] = true
					members.append(other)
			i += 1
		var deepest: int = 0
		for m in members:
			deepest = maxi(deepest, int(steps[m]))
		for m in members:
			depth_of[m] = deepest
	return depth_of


## 잔가지 끝: 더 깊은 잔가지 칸이 이어지지 않음
func _twig_leaf(sid: String, twig_i: int, road_rows: Array[Dictionary], steps: Dictionary) -> bool:
	for r in road_rows:
		if r.kind != "twig":
			continue
		var other: String = String(r.b) if r.a == sid else (String(r.a) if r.b == sid else "")
		if other != "" and int(steps.get(other, 0)) > twig_i:
			return false
	return true


func _part_index(k: int) -> int:
	for i in NightMapData.PARTS.size():
		if k <= int(NightMapData.PARTS[i][0]):
			return i
	return NightMapData.PARTS.size() - 1


## 그 자리에 놓일 수 있는 핀 종류 ("|"). 첫 번째 = 자주 나오는 종류 (자리 id로 정해지는 주사위 — 다시 만들어도 같음)
func _pins_for(site: Dictionary, part_i: int) -> String:
	var realm: String = site.realm
	var kind: String = site.kind
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(String(site.id))
	var hunts: PackedStringArray = String(HUNT_KINDS[realm][part_i]).split("|", false)
	if hunts.size() > 1 and dice.randf() < 0.5:
		hunts.reverse()
	if realm == "east" and kind == "trunk" and not hunts.has("patrol"):  # 큰길엔 순찰대도
		hunts.append("patrol")
	var groups: Dictionary = {"battle": hunts, "event": PackedStringArray(["event"]), "gather": PackedStringArray(["gather"])}
	if kind != "twig":
		groups["treasure"] = PackedStringArray(["treasure"])
	if kind == "trunk":
		groups["elite"] = PackedStringArray(["elite"])
		if realm in ["east", "south"] and part_i <= 2:
			groups["event"] = PackedStringArray(["event", "traveler"])
	var ratio: Array = FAVOR_RATIO[kind]
	var total: int = 0
	for entry: Array in ratio:
		total += int(entry[1])
	var roll: int = dice.randi_range(1, total)
	var favored: String = "battle"
	for entry: Array in ratio:
		roll -= int(entry[1])
		if roll <= 0:
			favored = entry[0]
			break
	var list: PackedStringArray = []
	list.append_array(groups[favored])
	for g: String in groups:
		if g != favored:
			list.append_array(groups[g])
	if kind == "branch" and dice.randf() < 0.25:
		var specials: Array = SPECIAL_KINDS[realm]
		list.append(specials[dice.randi_range(0, specials.size() - 1)])
	if realm == "east" and kind == "trunk" and part_i >= 2 and dice.randf() < 0.3:
		list.append("caravan")
	return "|".join(list)


func _read_csv(path: String) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var file := FileAccess.open(path, FileAccess.READ)
	assert(file != null, "없음: " + path)
	var header: PackedStringArray = file.get_csv_line()
	while not file.eof_reached():
		var line: PackedStringArray = file.get_csv_line()
		if line.size() < header.size() or line[0] == "":
			continue
		var row: Dictionary = {}
		for i in header.size():
			row[header[i]] = line[i]
		list.append(row)
	return list
