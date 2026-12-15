## 밤 지도 한 장 (C-085 방사형 · C-097 방향마다 다른 모양 50칸): 영지(성)가 가운데, 가지 4개 (서 · 동 · 남 · 북)가 고리 4개를 지나 바깥으로 뻗음.
## data/field/maps/frontier.tres 를 만든다 (다시 돌리면 덮어씀). 표는 docs/systems/field-play.md 4장 · field-map-01~03.md.
## 실행: Godot --headless --path . --script res://tools/make_frontier.gd
## 자리 좌표 = 가운데 + 고리 반지름 × (cos, −sin) (각도 0° = 오른쪽, 90° = 위). 가로로 긴 타원 (NightMapData.ring_pos)
extends SceneTree

const OUT: String = "res://data/field/maps/frontier.tres"

## 구역 (적 무리 목록): [id, 이름, 기준 레벨 (자리에 enemy_level이 있으면 그 값), 무리 (";" 후보, "|" 한 무리)]
const ZONES: Array = [
	["forest_road", "숲길", 2, "wolf|wolf;wolf|wolf|wolf;wolf|wolf|wolf"],  # C-098: 늑대 2 / 3 / 3
	["dark_wood", "짙은 숲", 4, "wolf|spider;spider|spider|wolf;bat_swarm|wolf|wolf"],
	["bat_cave", "박쥐 동굴", 6, "bat_swarm|bat_swarm;bat_swarm|spider|bat_swarm"],
	["wolf_den", "늑대 굴", 4, "wolf|wolf;wolf|wolf|wolf;wolf|sigil_wolf"],
	["wild_edge", "늑대인간 숲", 9, "were_scout|wolf;were_scout|wolf|wolf"],
	["bandit_camp", "도적 야영지", 1, "bandit|bandit_archer;bandit|bandit"],
	["highway", "큰길", 1, "road_patrol|road_patrol;bandit|road_patrol;bandit|bandit_archer"],
	["plains", "들판", 4, "wolf|wolf|wolf;bandit_raider|bandit_archer|bandit"],
	["checkpoint", "검문소", 7, "road_patrol|road_patrol|bandit_archer;road_patrol|bandit_raider|road_patrol"],
	["bandit_fort", "도적 초소", 7, "bandit_raider|powder_bandit|bandit;bandit|bandit_archer|powder_bandit"],
	["chapel", "무너진 예배당", 3, "bandit|priest"],
	["graveyard", "묘지 야영지", 5, "silver_monk|priest;silver_monk"],
	["ruins", "마을 유적", 5, "ruin_skeleton|ruin_skeleton;ruin_skeleton|ruin_golem;bandit|priest|bandit"],
	["ossuary", "납골 탑", 5, "ruin_skeleton|wraith;ghoul|ruin_skeleton"],
	["crypt", "지하 묘소", 7, "ruin_skeleton|ghoul;ghoul|ghoul|wraith;ruin_golem|ruin_skeleton|wraith"],
	["monastery", "수도원 폐허", 7, "silver_monk|wraith;priest|ghoul|silver_monk"],
	["mountain", "산길", 3, "ore_beast|wolf;ore_beast;wolf|wolf|ore_beast"],
	["tunnel", "갱도", 5, "ore_beast|bat_swarm;ore_beast|ore_beast;bat_swarm|bat_swarm|ore_beast"],
	["mine", "광산", 9, "dwarf_shield|dwarf_gunner;turret|dwarf_shield"],
	["dwarf_border", "드워프 국경", 10, "dwarf_shield|dwarf_gunner;dwarf_shield|dwarf_shield|dwarf_gunner"],
	["dwarf_keep", "국경 요새", 12, "dwarf_shield|dwarf_shield|dwarf_gunner|turret"],
]

## 자리: [id, 이름, 가지, 고리, 각도, 구역, 놓일 핀 ("|"), 적 레벨, 역할, 꼬리표 ("|")] (C-112: 1일부터 모든 자리가 열림)
## 꼬리표 (C-097 방향 규칙): road 동 큰길 (싸우면 내일 의심 +1 · 금화 ×1.5) · depth=n 남 지하 n층 (피 ×1.5^(n−1)) ·
## dwarf 북 드워프 칸 (싸우면 경보 +1) · ore 갱도 (철광석 채집 ×2) · r=3.5 그림에서 놓이는 고리 (지하로 내려가는 모양)
const SITES: Array = [
	["castle", "영지 · 성", "", 0, 0, "forest_road", "", 1, "castle", ""],
	# 서 · 검은 숲 (15): 얽힌 미로, 길은 모두 30분
	["forest_path", "숲길", "west", 1, 180, "forest_road", "beast|gather|traveler|event", 2, "", ""],
	["thicket", "덤불길", "west", 1, 208, "forest_road", "beast|gather|event", 2, "", ""],
	["fallen_oak", "쓰러진 고목", "west", 1, 152, "forest_road", "beast|treasure|event", 2, "", ""],
	["herb_grove", "약초 숲", "west", 2, 195, "forest_road", "gather|beast|treasure|event", 3, "", ""],
	["wolf_den", "늑대 굴", "west", 2, 165, "wolf_den", "beast|boss", 4, "", ""],
	["spider_nest", "거미 둥지", "west", 2, 220, "dark_wood", "beast|treasure", 4, "", ""],
	["mushroom_marsh", "버섯 습지", "west", 2, 140, "dark_wood", "gather|event|beast", 4, "", ""],
	["blood_spring", "피의 샘", "west", 3, 212, "forest_road", "spring|event|peddler", 6, "", ""],
	["bat_tower", "버려진 망루", "west", 3, 165, "wolf_den", "", 6, "outpost", ""],
	["bat_cave", "박쥐 동굴", "west", 3, 188, "bat_cave", "beast|treasure", 6, "", ""],
	["hunter_lodge", "사냥꾼 오두막", "west", 3, 142, "dark_wood", "trap|event|gather", 6, "", ""],
	["wild_edge", "늑대인간 숲", "west", 4, 177, "wild_edge", "beast|trap|wanted", 9, "", ""],
	["moon_glade", "달그림자 빈터", "west", 4, 200, "wild_edge", "beast|event", 9, "", ""],
	["heart_tree", "늙은 나무의 심장", "west", 4, 155, "dark_wood", "treasure|gather|event", 9, "", ""],
	["beast_grave", "짐승 무덤", "west", 4, 223, "wild_edge", "beast|grave|treasure", 9, "", ""],
	["wolf_village", "늑대인간 부락", "west", 4, 211, "wild_edge", "abduct", 9, "", "village"],  # 종족 마을 (C-112 ⑥)
	# 동 · 들판과 큰길 (12): 곧은 큰길 (30분, road) + 양옆 갈래 (1시간)
	["signpost", "이정표", "east", 1, 0, "highway", "patrol|traveler|event", 1, "", "road"],
	["bandit_camp", "도적 야영지", "east", 1, 28, "bandit_camp", "bandit", 2, "", ""],
	["crossroads", "갈림길", "east", 2, 0, "highway", "traveler|patrol|event|lost", 4, "", "road"],
	["lone_farm", "외딴 농가", "east", 2, 24, "plains", "event|gather|beast|lost", 4, "", ""],
	["plains_gate", "들판 어귀", "east", 2, -20, "plains", "beast|caravan|traveler", 4, "", ""],
	["watermill", "물레방아", "east", 2, -40, "plains", "gather|event|treasure", 4, "", ""],
	["checkpoint", "검문소", "east", 3, 0, "checkpoint", "patrol|caravan|convoy", 7, "", "road"],
	["windmill", "부서진 풍차", "east", 3, 22, "plains", "gather|event", 6, "", ""],
	["granary", "곡물 창고", "east", 3, -20, "bandit_camp", "bandit|treasure|event", 6, "", ""],
	["bandit_fort", "도적 초소", "east", 3, -40, "bandit_fort", "", 7, "outpost", ""],
	["trade_road", "상단 큰길", "east", 4, 4, "checkpoint", "caravan|traveler|wanted", 9, "", "road"],
	["post_station", "역참", "east", 4, -16, "highway", "traveler|patrol|peddler|event", 9, "", "road"],
	["goblin_market", "고블린 땅굴 시장", "east", 3, 11, "plains", "abduct", 7, "", "village"],  # 종족 마을 (C-112 ⑥)
	# 남 · 교회와 무덤 (10): 한 줄 순례길 (1시간) + 지하 묘소 1 · 2 · 3층 (층마다 30분, 차례로만)
	["chapel", "무너진 예배당", "south", 1, 270, "chapel", "ruin|treasure", 4, "", ""],
	["pilgrim_rest", "순례자 쉼터", "south", 1, 246, "graveyard", "event|church|traveler", 3, "", ""],
	["graveyard", "묘지 야영지", "south", 2, 262, "graveyard", "church|event|grave", 5, "", ""],
	["old_village", "마을 유적", "south", 2, 288, "ruins", "ruin|treasure|convoy", 5, "", ""],
	["ossuary", "납골 탑", "south", 2, 236, "ossuary", "ruin|treasure|grave", 5, "", ""],
	["crypt", "지하 묘소 1층", "south", 3, 262, "crypt", "ruin|grave", 7, "", "depth=1"],
	["crypt_2", "지하 묘소 2층", "south", 3, 265, "crypt", "ruin|treasure", 8, "", "depth=2|r=3.45"],
	["crypt_3", "지하 묘소 3층", "south", 3, 268, "crypt", "ruin|wanted|treasure", 9, "", "depth=3|r=3.9"],
	["moon_altar", "달빛 제단", "south", 3, 292, "ruins", "altar|event", 7, "", ""],
	["monastery", "수도원 폐허", "south", 3, 236, "monastery", "church|ruin|event", 7, "", ""],
	["wraith_abbey", "망령 수도원", "south", 3, 249, "monastery", "abduct", 7, "", "village"],  # 종족 마을 (C-112 ⑥)
	# 북 · 광산과 드워프 국경 (8 + 4고리 5): 오르막 산길 하나 (1시간 30분) + 옆으로 막다른 갱도
	["rock_pass", "바위 고개", "north", 1, 90, "mountain", "gather|beast|event", 3, "", ""],
	["quarry_cliff", "채석 절벽", "north", 1, 115, "mountain", "gather|treasure", 3, "", "ore"],
	["mine_gate", "광산 입구", "north", 2, 75, "mountain", "gather|beast", 4, "", ""],
	["deep_mine", "깊은 갱도", "north", 2, 100, "tunnel", "gather|ruin|treasure", 5, "", "ore"],
	["collapsed_mine", "무너진 갱도", "north", 2, 124, "tunnel", "gather|treasure|beast", 5, "", "ore"],
	["dwarf_barracks", "드워프 초병 막사", "north", 3, 70, "mine", "", 9, "outpost", "dwarf"],
	["scout_ridge", "국경 능선", "north", 3, 98, "dwarf_border", "scout", 10, "", "dwarf"],
	["crystal_cave", "수정 동굴", "north", 3, 122, "tunnel", "gather|treasure|beast", 9, "", "ore"],
	["dwarf_depot", "보급 창고", "north", 4, 68, "dwarf_border", "depot", 10, "", "dwarf"],
	["dwarf_village", "드워프 마을", "north", 4, 50, "dwarf_border", "abduct", 10, "", "dwarf|village"],
	["border_post", "드워프 국경 초소", "north", 4, 89, "dwarf_keep", "", 11, "outpost", "dwarf"],
	["dwarf_workshop", "드워프 공방", "north", 4, 110, "dwarf_border", "workshop", 11, "", "dwarf"],
	["border_keep", "국경 사령관 요새", "north", 4, 128, "dwarf_keep", "boss", 12, "", "dwarf"],
	# 숨은 자리 6 (C-112 ⑦): 찾기 전엔 지도에 없음 (hidden) · 적 레벨 = 입구 +2
	["fairy_ring", "요정 고리", "west", 4, 146, "dark_wood", "", 11, "", "hidden|r=4.3"],
	["moon_gate", "달의 문", "west", 4, 204, "wild_edge", "", 11, "", "hidden|r=4.35"],
	["saint_tomb", "잠든 성자의 묘", "south", 3, 271, "crypt", "", 11, "", "hidden|depth=4|r=4.3"],
	["forgotten_forge", "잊힌 대장간", "north", 3, 134, "tunnel", "", 7, "", "hidden|ore|r=2.8"],
	["goblin_den", "고블린 비밀 굴", "east", 4, 12, "bandit_camp", "", 11, "", "hidden|r=4.35"],
	["vampire_keep", "옛 뱀파이어 성터", "south", 4, 230, "ruins", "", 11, "", "hidden|r=4.3"],
]

## 길: [a, b, 분, 덧붙임] 덧붙임: "" 가지 · "side" 곁길 · "volk" 볼크 곁길 (바위로 막힘) · "bat" 박쥐 지름길
const ROADS: Array = [
	["castle", "forest_path", 30, ""], ["castle", "signpost", 30, ""], ["castle", "chapel", 60, ""], ["castle", "rock_pass", 90, ""],
	# 서 · 미로 (모두 30분, 되돌아오는 고리가 많음)
	["forest_path", "thicket", 30, ""], ["forest_path", "fallen_oak", 30, ""], ["forest_path", "herb_grove", 30, ""], ["forest_path", "wolf_den", 30, ""],
	["thicket", "herb_grove", 30, ""], ["thicket", "spider_nest", 30, ""], ["fallen_oak", "wolf_den", 30, ""], ["fallen_oak", "mushroom_marsh", 30, ""],
	["herb_grove", "spider_nest", 30, ""], ["herb_grove", "blood_spring", 30, ""], ["herb_grove", "bat_cave", 30, ""], ["spider_nest", "blood_spring", 30, ""],
	["wolf_den", "bat_tower", 30, ""], ["wolf_den", "bat_cave", 30, ""], ["mushroom_marsh", "hunter_lodge", 30, ""], ["hunter_lodge", "bat_tower", 30, ""],
	["blood_spring", "beast_grave", 30, ""], ["blood_spring", "moon_glade", 30, ""], ["bat_cave", "moon_glade", 30, ""], ["bat_cave", "wild_edge", 30, ""],
	["bat_tower", "wild_edge", 30, ""], ["bat_tower", "heart_tree", 30, ""], ["hunter_lodge", "heart_tree", 30, ""],
	["heart_tree", "wild_edge", 30, ""], ["wild_edge", "moon_glade", 30, ""], ["moon_glade", "beast_grave", 30, ""],
	["moon_glade", "wolf_village", 30, ""], ["beast_grave", "wolf_village", 30, ""],
	# 동 · 큰길 30분 (성 → 이정표 → 갈림길 → 검문소 → 상단 큰길 → 역참) + 갈래 1시간
	["signpost", "crossroads", 30, ""], ["crossroads", "checkpoint", 30, ""], ["checkpoint", "trade_road", 30, ""], ["trade_road", "post_station", 30, ""],
	["signpost", "bandit_camp", 60, ""], ["bandit_camp", "lone_farm", 60, ""], ["crossroads", "lone_farm", 60, ""], ["crossroads", "plains_gate", 60, ""],
	["plains_gate", "watermill", 60, ""], ["checkpoint", "windmill", 60, ""], ["lone_farm", "windmill", 60, ""], ["checkpoint", "granary", 60, ""],
	["plains_gate", "bandit_fort", 60, ""], ["granary", "bandit_fort", 60, ""], ["bandit_fort", "post_station", 60, ""],
	["checkpoint", "goblin_market", 60, ""], ["trade_road", "goblin_market", 60, ""],
	# 남 · 순례길 1시간 + 지하 묘소 (묘지 야영지에서 내려감, 층마다 30분)
	["chapel", "graveyard", 60, ""], ["chapel", "old_village", 60, ""], ["chapel", "pilgrim_rest", 60, ""], ["pilgrim_rest", "ossuary", 60, ""],
	["graveyard", "ossuary", 60, ""], ["ossuary", "monastery", 60, ""], ["old_village", "moon_altar", 60, ""],
	["monastery", "wraith_abbey", 60, ""],
	["graveyard", "crypt", 30, ""], ["crypt", "crypt_2", 30, ""], ["crypt_2", "crypt_3", 30, ""],
	# 북 · 오르막 산길 1시간 30분 (성 → 바위 고개 → 광산 입구 → 초병 막사) + 막다른 갱도 · 4고리 드워프 쪽은 1시간 그대로
	["rock_pass", "mine_gate", 90, ""], ["rock_pass", "quarry_cliff", 90, ""], ["mine_gate", "deep_mine", 90, ""], ["deep_mine", "collapsed_mine", 90, ""],
	["mine_gate", "dwarf_barracks", 90, ""], ["dwarf_barracks", "scout_ridge", 30, ""], ["scout_ridge", "crystal_cave", 90, ""],
	["dwarf_barracks", "dwarf_depot", 60, ""], ["dwarf_barracks", "border_post", 60, ""], ["dwarf_depot", "dwarf_village", 60, ""],
	["scout_ridge", "dwarf_workshop", 60, ""], ["border_post", "dwarf_workshop", 60, ""], ["dwarf_workshop", "border_keep", 60, ""],
	# 곁길 (이웃 가지 잇기)
	# 숨은 자리 입구 (C-112 ⑦)
	["heart_tree", "fairy_ring", 30, ""], ["moon_glade", "moon_gate", 30, ""], ["crypt_3", "saint_tomb", 30, ""],
	["collapsed_mine", "forgotten_forge", 90, ""], ["trade_road", "goblin_den", 60, ""], ["beast_grave", "vampire_keep", 60, "side"],
	["wolf_den", "graveyard", 60, "volk"], ["deep_mine", "bat_tower", 60, "volk"],
	["lone_farm", "mine_gate", 90, "side"], ["moon_altar", "bandit_fort", 90, "side"],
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

## 튜토리얼 밤 1~3 (C-098: 단순 AI로 밤마다 65~75%, tests/balance_night_map.gd — 1일 숲길 Lv2 → 우두머리 Lv2 · 2일 Lv2 · 3일 Lv2, C-099 영주 + 사냥꾼 1명 기준 둘 다 매복)
const TUTORIAL: Dictionary = {
	1: [
		{"site": "forest_path", "kind": "beast", "battles": ["wolf|wolf"], "level": 2, "lessons": [1]},
		# 첫 정예 (C-098): 늑대 우두머리 혼자 (1일 밤은 영주 혼자), 이기면 늑대 이빨 목걸이
		{"site": "herb_grove", "kind": "beast", "battles": ["wolf_alpha"], "level": 2, "lessons": [2], "title": "늑대 우두머리의 무리", "trinket": "wolf_tooth"},
	],
	2: [
		{"site": "bandit_camp", "kind": "bandit", "battles": ["bandit|wolf", "bandit|bandit_archer"], "level": 2, "lessons": [3, 4], "enemy_first": [true, true]},
		{"site": "herb_grove", "kind": "gather"},
		{"site": "forest_path", "kind": "event", "event": "lost_person"},
	],
	3: [
		{"site": "chapel", "kind": "ruin", "battles": ["bandit|priest", "wolf|wolf|priest"], "level": 2, "lessons": [5, 6], "enemy_first": [true, true]},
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
		var site: Dictionary = {"id": s[0], "name": s[1], "branch": s[2], "ring": ring, "angle": s[4],
			"zone": s[5], "pins": s[6], "enemy_level": s[7], "role": s[8]}
		var place: float = float(ring)
		for tag: String in String(s[9]).split("|", false):  # 방향 규칙 꼬리표 (C-097)
			if tag.begins_with("depth="):
				site.depth = int(tag.get_slice("=", 1))
			elif tag.begins_with("r="):
				place = float(tag.get_slice("=", 1))
			else:
				site[tag] = true
		site.pos = NightMapData.ring_pos(place, float(s[4])).snappedf(0.001)
		if OUTPOSTS.has(s[0]):
			var o: Array = OUTPOSTS[s[0]]
			site.outpost = {"kind": o[0], "guard": o[1], "level": o[2], "rage": o[3], "reward": o[4]}
		assert(not ids.has(s[0]), "자리 겹침 %s" % s[0])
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
