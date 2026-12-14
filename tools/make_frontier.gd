## 밤 지도 한 장 (C-085 방사형): 영지(성)가 가운데, 가지 4개 (서 · 동 · 남 · 북)가 고리 4개를 지나 바깥으로 뻗음.
## data/field/maps/frontier.tres 를 만든다 (다시 돌리면 덮어씀). 표는 docs/systems/field-play.md 4장 · field-map-01~03.md.
## 실행: Godot --headless --path . --script res://tools/make_frontier.gd
## 자리 좌표 = 가운데 + 고리 반지름 × (cos, −sin) (각도 0° = 오른쪽, 90° = 위). 가로로 긴 타원 (NightMapData.RING_RX · RING_RY)
extends SceneTree

const OUT: String = "res://data/field/maps/frontier.tres"

## 구역 (적 무리 목록): [id, 이름, 기준 레벨 (자리에 enemy_level이 있으면 그 값), 무리 (";" 후보, "|" 한 무리)]
const ZONES: Array = [
	["forest_road", "숲길", 1, "wolf;wolf|wolf;wolf|wolf"],
	["bandit_camp", "도적 야영지", 1, "bandit|bandit_archer;bandit|bandit"],
	["chapel", "무너진 예배당", 3, "bandit|priest"],
	["graveyard", "묘지 야영지", 5, "silver_monk|priest;silver_monk"],
	["wolf_den", "늑대 굴", 4, "wolf|wolf;wolf|wolf|wolf;wolf|sigil_wolf"],
	["plains", "들판", 4, "wolf|wolf|wolf;bandit_raider|bandit_archer|bandit"],
	["ruins", "마을 유적", 5, "ruin_skeleton|ruin_skeleton;ruin_skeleton|ruin_golem;bandit|priest|bandit"],
	["crypt", "지하 묘소", 7, "ruin_skeleton|ruin_skeleton|ruin_skeleton;ruin_golem|ruin_skeleton"],
	["bandit_fort", "도적 초소", 7, "bandit_raider|powder_bandit|bandit;bandit|bandit_archer|powder_bandit"],
	["wild_edge", "늑대인간 숲", 9, "were_scout|wolf;were_scout|wolf|wolf"],
	["mine", "광산", 9, "dwarf_shield|dwarf_gunner;turret|dwarf_shield"],
	["dwarf_border", "드워프 국경", 10, "dwarf_shield|dwarf_gunner;dwarf_shield|dwarf_shield|dwarf_gunner"],
	["dwarf_keep", "국경 요새", 12, "dwarf_shield|dwarf_shield|dwarf_gunner|turret"],
]

## 자리: [id, 이름, 가지, 고리, 각도, 구역, 놓일 핀 ("|"), 적 레벨, 열리는 날, 역할]
const SITES: Array = [
	["castle", "영지 · 성", "", 0, 0, "forest_road", "", 1, 0, "castle"],
	# 서 · 검은 숲
	["forest_path", "숲길", "west", 1, 180, "forest_road", "beast|gather|traveler|event", 1, 1, ""],
	["herb_grove", "약초 숲", "west", 2, 195, "forest_road", "gather|beast|treasure|event", 2, 1, ""],
	["wolf_den", "늑대 굴", "west", 2, 165, "wolf_den", "beast|boss", 4, 4, ""],
	["blood_spring", "피의 샘", "west", 3, 200, "forest_road", "spring|event|peddler", 6, 9, ""],
	["bat_tower", "버려진 망루", "west", 3, 160, "wolf_den", "", 6, 9, "outpost"],
	["wild_edge", "늑대인간 숲", "west", 4, 180, "wild_edge", "beast|trap|wanted", 9, 16, ""],
	# 동 · 들판과 도적
	["bandit_camp", "도적 야영지", "east", 1, 0, "bandit_camp", "bandit", 1, 2, ""],
	["crossroads", "갈림길", "east", 2, 15, "plains", "traveler|event|lost", 4, 4, ""],
	["plains_gate", "들판 어귀", "east", 2, -15, "plains", "beast|caravan|traveler", 4, 4, ""],
	["windmill", "부서진 풍차", "east", 3, 20, "plains", "gather|event|wolfpack", 6, 9, ""],
	["bandit_fort", "도적 초소", "east", 3, -10, "bandit_fort", "", 7, 9, "outpost"],
	["trade_road", "상단 큰길", "east", 4, 0, "plains", "caravan|traveler|wanted", 9, 16, ""],
	# 남 · 교회와 죽은 자의 땅
	["chapel", "무너진 예배당", "south", 1, 270, "chapel", "ruin|treasure", 3, 3, ""],
	["graveyard", "묘지 야영지", "south", 2, 255, "graveyard", "church|event|grave", 5, 4, ""],
	["old_village", "마을 유적", "south", 2, 285, "ruins", "ruin|treasure|convoy", 5, 4, ""],
	["crypt", "지하 묘소", "south", 3, 262, "crypt", "ruin|grave|wanted", 7, 9, ""],
	["moon_altar", "달빛 제단", "south", 3, 290, "ruins", "altar|event", 7, 9, ""],
	# 북 · 광산과 드워프 국경
	["rock_pass", "바위 고개", "north", 1, 90, "forest_road", "gather|beast|event", 3, 4, ""],
	["mine_gate", "광산 입구", "north", 2, 75, "forest_road", "gather|beast", 4, 4, ""],
	["deep_mine", "깊은 갱도", "north", 2, 105, "crypt", "ruin|treasure", 5, 4, ""],
	["dwarf_barracks", "드워프 초병 막사", "north", 3, 70, "mine", "", 9, 16, "outpost"],
	["scout_ridge", "국경 능선", "north", 3, 100, "dwarf_border", "scout", 10, 16, ""],
	["dwarf_depot", "보급 창고", "north", 4, 68, "dwarf_border", "depot", 10, 16, ""],
	["dwarf_village", "드워프 마을", "north", 4, 50, "dwarf_border", "abduct", 10, 17, ""],
	["border_post", "드워프 국경 초소", "north", 4, 89, "dwarf_keep", "", 11, 18, "outpost"],
	["dwarf_workshop", "드워프 공방", "north", 4, 110, "dwarf_border", "workshop", 11, 18, ""],
	["border_keep", "국경 사령관 요새", "north", 4, 128, "dwarf_keep", "boss", 12, 19, ""],
]

## 길: [a, b, 분, 덧붙임] 덧붙임: "" 가지 · "side" 곁길 · "volk" 볼크 곁길 (바위로 막힘) · "bat" 박쥐 지름길
const ROADS: Array = [
	["castle", "forest_path", 30, ""], ["castle", "bandit_camp", 30, ""], ["castle", "chapel", 30, ""], ["castle", "rock_pass", 30, ""],
	# 서
	["forest_path", "herb_grove", 60, ""], ["forest_path", "wolf_den", 60, ""], ["herb_grove", "blood_spring", 60, ""],
	["wolf_den", "bat_tower", 60, ""], ["blood_spring", "wild_edge", 60, ""], ["bat_tower", "wild_edge", 60, ""],
	# 동
	["bandit_camp", "crossroads", 60, ""], ["bandit_camp", "plains_gate", 60, ""], ["crossroads", "windmill", 60, ""],
	["plains_gate", "bandit_fort", 60, ""], ["bandit_fort", "trade_road", 60, ""],
	# 남
	["chapel", "graveyard", 60, ""], ["chapel", "old_village", 60, ""], ["graveyard", "crypt", 60, ""], ["old_village", "moon_altar", 60, ""],
	# 북
	["rock_pass", "mine_gate", 60, ""], ["rock_pass", "deep_mine", 60, ""], ["mine_gate", "dwarf_barracks", 60, ""], ["deep_mine", "scout_ridge", 60, ""],
	["dwarf_barracks", "scout_ridge", 30, ""],
	["dwarf_barracks", "dwarf_depot", 60, ""], ["dwarf_barracks", "border_post", 60, ""], ["dwarf_depot", "dwarf_village", 60, ""],
	["scout_ridge", "dwarf_workshop", 60, ""], ["border_post", "dwarf_workshop", 60, ""], ["dwarf_workshop", "border_keep", 60, ""],
	# 곁길 (이웃 가지 잇기)
	["wolf_den", "graveyard", 60, "volk"], ["deep_mine", "bat_tower", 60, "volk"],
	["crossroads", "mine_gate", 90, "side"], ["moon_altar", "bandit_fort", 90, "side"],
	# 박쥐 지름길 (박쥐 변신 때만 · 시간 절반)
	["castle", "wolf_den", 90, "bat"], ["castle", "old_village", 90, "bat"], ["windmill", "dwarf_barracks", 60, "bat"],
]

## 보름 보스 (RunPlan.boss_groups가 덮어씀). 첫 줄이 기본
const BOSSES: Array = [["wolf_den", "wolf|ash_fang|wolf", 4]]

## 초소 4종 (C-053): 자리 → [kind, 지키는 무리, 레벨, 분노, 보상]
const OUTPOSTS: Dictionary = {
	"bat_tower": ["watchtower", "wolf|wolf|wolf", 6, 0, "gold:20"],
	"bandit_fort": ["bandit_post", "bandit_raider|bandit_archer|powder_bandit", 7, 0, "gold:60"],
	"dwarf_barracks": ["dwarf_barracks", "dwarf_shield|dwarf_gunner", 9, 10, "steel:15"],
	"border_post": ["dwarf_post", "dwarf_shield|dwarf_shield|dwarf_gunner|turret", 11, 30, "blueprint:1"],
}

## 튜토리얼 밤 1~3 (C-064 · C-085 하루에 한 방향): 밤 → 고정 핀
const TUTORIAL: Dictionary = {
	1: [
		{"site": "forest_path", "kind": "beast", "battles": ["wolf"], "level": 1, "lessons": [1]},
		{"site": "herb_grove", "kind": "beast", "battles": ["wolf|wolf"], "level": 1, "lessons": [2]},
	],
	2: [
		{"site": "bandit_camp", "kind": "bandit", "battles": ["bandit|wolf", "bandit|bandit_archer"], "level": 1, "lessons": [3, 4]},
		{"site": "herb_grove", "kind": "gather"},
		{"site": "forest_path", "kind": "event", "event": "lost_person"},
	],
	3: [
		{"site": "chapel", "kind": "ruin", "battles": ["bandit|priest|bandit_accountant", "wolf|wolf|bandit|priest"], "level": 1, "lessons": [5, 6], "enemy_first": [false, true]},
		{"site": "forest_path", "kind": "traveler"},
		{"site": "herb_grove", "kind": "treasure"},
	],
}


func _init() -> void:
	var map := NightMapData.new()
	map.id = "frontier"
	map.display_name = "밤의 땅"
	for z: Array in ZONES:
		map.zones.append({"id": z[0], "name": z[1], "enemy_level": z[2], "encounters": z[3]})
	var ids: Dictionary = {}
	for s: Array in SITES:
		var ring: int = s[3]
		var pos := Vector2(0.5, 0.5)
		if ring > 0:
			var rad: float = deg_to_rad(float(s[4]))
			pos += Vector2(NightMapData.RING_RX[ring - 1] * cos(rad) / NightMapData.SPAN.x, -NightMapData.RING_RY[ring - 1] * sin(rad) / NightMapData.SPAN.y)
		var site: Dictionary = {"id": s[0], "name": s[1], "branch": s[2], "ring": ring, "angle": s[4], "pos": pos.snappedf(0.001),
			"zone": s[5], "pins": s[6], "enemy_level": s[7], "unlock_day": s[8], "role": s[9]}
		if OUTPOSTS.has(s[0]):
			var o: Array = OUTPOSTS[s[0]]
			site.outpost = {"kind": o[0], "guard": o[1], "level": o[2], "rage": o[3], "reward": o[4]}
		map.sites.append(site)
		ids[s[0]] = true
	for r: Array in ROADS:
		assert(ids.has(r[0]) and ids.has(r[1]), "길 %s—%s" % [r[0], r[1]])
		var road: Dictionary = {"a": r[0], "b": r[1], "minutes": r[2]}
		match String(r[3]):
			"bat":
				road.bat = true
			"volk":
				road.block = "volk"
				road.side = true
			"side":
				road.side = true
		map.roads.append(road)
	for b: Array in BOSSES:
		map.bosses.append({"site": b[0], "group": b[1], "level": b[2]})
	map.tutorial = TUTORIAL.duplicate(true)
	var err: int = ResourceSaver.save(map, OUT)
	print("frontier.tres: 자리 %d · 길 %d · 구역 %d (%s)" % [map.sites.size(), map.roads.size(), map.zones.size(), "ok" if err == OK else "오류 %d" % err])
	quit(0 if err == OK else 1)
