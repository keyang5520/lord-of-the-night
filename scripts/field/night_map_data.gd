class_name NightMapData
extends Resource
## 밤 지도 한 장 (C-049 · C-117, field-play.md 4장). data/field/maps/<지역>.tres.
## 지역 일러스트 한 장 위의 자리(site)와 자리를 잇는 길(road). 밤마다 자리에 핀이 놓인다.
## C-117 · C-175: 성이 가운데, 이웃 영지 4곳 (서 · 동 · 남 · 북). 영지마다 줄기 23칸 (휜 줄기) + 여러 방향 가지 + 잔가지 (막다른 길).
## 띠 4개 = 성 둘레 원 (1띠 줄기 1~7 · 2띠 8~14 · 3띠 15~17 · 4띠 18~23). 영지끼리 닿는 곳 16 (이웃 영지마다 4: 1띠 1 · 2띠 2 (하나는 대각선 포탈) · 3띠 1) + 성 옆 오솔길 4
## 만드는 곳: tools/make_frontier.gd (docs/data/night_sites.csv · night_roads.csv)

## 이웃 영지: id → {name 이름, short 짧은 이름, color 색, rule 방향 규칙 한 줄, motto 살펴보기 한 줄}
const REALMS: Dictionary = {
	"west": {"name": "서 · 은갈기 늑대인간 부족령", "short": "은갈기 부족령", "color": Color("4caf50"),
		"rule": "짙은 숲 — 옆 칸까지만 보인다 · 늑대 무리가 다가온다", "motto": "길을 잃기 쉽지만 먹을 것은 많다"},
	"east": {"name": "동 · 케일 남작령", "short": "남작령", "color": Color("e0a030"),
		"rule": "눈에 띔 — 큰길에서 싸우면 내일 의심 +1 · 금화 ×1.5", "motto": "빠르고 돈이 되지만 눈에 띈다"},
	"south": {"name": "남 · 성 오도 수도원령", "short": "수도원령", "color": Color("a8a0c8"),
		"rule": "아래로 — 지하 묘소는 한 층씩 · 내려갈수록 적 +1레벨 · 피 ×1.5", "motto": "깊이 내려갈수록 피가 진하다"},
	"north": {"name": "북 · 브론의 드워프 국경령", "short": "드워프 국경령", "color": Color("8fa8c8"),
		"rule": "경보 — 드워프와 싸울 때마다 종 +1, 3이면 남은 북쪽 적 +1레벨 · 순찰대", "motto": "느리고 단단하지만 쇠가 나온다"},
}
## 줄기 칸 → 구역 (들머리 · 경계 · 바깥 · 깊은 곳 · 내성): [마지막 칸, id 뒷말, 이름]
const PARTS: Array = [[4, "entry", "들머리"], [7, "border", "경계"], [14, "outer", "바깥"], [17, "deep", "깊은 곳"], [23, "keep", "내성"]]
## 처음부터 지도에 아이콘이 보이는 역할 (C-117: 포탈 거점 · 경계 강적 · 문지기 · 핵심부)
const MARKED_ROLES: Array[String] = ["base", "elite", "gate", "core"]

@export var id: String = ""
@export var display_name: String = ""
## 구역 (적 무리 목록): [{id, name, enemy_level, encounters: "wolf;wolf|wolf"}]  (";" 후보, "|" 한 무리의 적)
@export var zones: Array[Dictionary] = []
## 자리: [{id, name, realm: north/east/south/west/"", kind: trunk/branch/twig/cross (대각선 포탈 거점)/hidden (숨은 칸)/castle, trunk_k (줄기 칸, 줄기가 아니면 0),
##   near_k (붙은 줄기 칸), band (띠 0 성 · 1 ~ 4), twig_depth (잔가지 길이 1~3, 잔가지가 아니면 0), twig_end (잔가지 끝), role: castle/base/elite/gate/core/clue1~3/star4/"",
##   pos: Vector2 (지도 안 0~1), zone, pins: "beast|gather", enemy_level, task (거점 마을 일: gift/quest/fight),
##   (방향 규칙) road: 동 큰길 · depth: 남 지하 층 · dwarf: 북 드워프 칸 · ore: 갱도 · crystal: 수정 동굴 · village: 종족 마을 id}]
## pins: 놓일 수 있는 핀 종류. 첫 종류가 그 자리에 자주 나오는 종류 (C-049 답: 같은 자리엔 같은 종류가 자주)
@export var sites: Array[Dictionary] = []
## 길: [{a, b, minutes, kind: trunk 줄기 / branch 가지 / twig 잔가지 / cross_path 성 옆 오솔길 / cross_link 영지끼리 닿는 길 / cross_portal 포탈 길 / hidden 숨은 길}]
@export var roads: Array[Dictionary] = []
## 강한 몹 (C-119): 자리 (경계 강적 5칸 · 문지기 17칸) → {unit, name, group: "wolf|ash_fang|wolf", level}. 늘 지도에 있음
@export var strong: Dictionary = {}
## 핵심부 결전 (C-119): 영지 → {lord, army, symbol, level, battles: [성벽, 안뜰, 영주]}
@export var finale: Dictionary = {}
## 튜토리얼 밤 고정 핀: 밤 → [{site, kind, battles: ["wolf", "wolf|wolf"], level, event, lessons, enemy_first: [false, true]}]
@export var tutorial: Dictionary = {}

var _index: Dictionary = {}


## 전투 앞 연출 (C-167) id들: 서장 핀의 intro. 밤 지도 깃발 「seen:<연출>」에 쓰임
func intro_ids() -> Array[String]:
	var ids: Array[String] = []
	for night: Variant in tutorial:
		for pin: Dictionary in tutorial[night]:
			if pin.has("intro"):
				ids.append(String(pin.intro))
	return ids


func site(site_id: String) -> Dictionary:
	if _index.size() != sites.size():
		_index.clear()
		for s in sites:
			_index[String(s.id)] = s
	return _index.get(site_id, {})


func site_by_role(role: String) -> Dictionary:
	for s in sites:
		if String(s.get("role", "")) == role:
			return s
	return {}


## 그 역할의 자리 id들 (realm을 주면 그 영지만)
func sites_by_role(role: String, realm: String = "") -> Array[String]:
	var list: Array[String] = []
	for s in sites:
		if String(s.get("role", "")) == role and (realm == "" or String(s.get("realm", "")) == realm):
			list.append(String(s.id))
	return list


func zone(zone_id: String) -> Dictionary:
	for z in zones:
		if z.id == zone_id:
			return z
	return {}


## 이 자리의 핀 종류 목록 (첫 번째가 자주 나오는 종류)
func pin_kinds(site_id: String) -> PackedStringArray:
	return String(site(site_id).get("pins", "")).split("|", false)


## 줄기 칸 → 구역 [id 뒷말, 이름]
static func part_of(k: int) -> Array:
	for p: Array in PARTS:
		if k <= int(p[0]):
			return [p[1], p[2]]
	return [PARTS[-1][1], PARTS[-1][2]]


## 자리 사이 최소 간격 (지도 기준 0~1, C-147 · C-175): 가까이 · 둘레 보기에서 마커가 안 겹침 (C-175 지도 최소 약 0.0107, C-004)
const MIN_SITE_GAP: float = 0.010


## 띠 원 반지름 (지도 안 0~1, 성 = 가운데): [1띠 바깥, 2띠 바깥, 3띠 바깥, 4띠 바깥]. 줄기 n칸은 성에서 n × 한 눈금 (C-175) → 띠 마지막 칸 + 반 눈금
func band_rings() -> PackedFloat32Array:
	var center: Vector2 = site("castle").get("pos", Vector2(0.5, 0.5))
	var unit_sum: float = 0.0
	var count: int = 0
	var last_k: Dictionary = {}  # 띠 → 그 띠 줄기 마지막 칸
	for s in sites:
		if String(s.get("kind", "")) != "trunk":
			continue
		var k: int = int(s.trunk_k)
		unit_sum += center.distance_to(s.pos) / k
		count += 1
		var band: int = int(s.get("band", 0))
		last_k[band] = maxi(int(last_k.get(band, 0)), k)
	var rings := PackedFloat32Array()
	if count == 0:
		return rings
	var unit: float = unit_sum / count
	for band in range(1, 5):
		if last_k.has(band):
			rings.append((int(last_k[band]) + 0.5) * unit)
	return rings


## 그 점 (지도 안 0~1)이 어느 영지 땅인가 (C-175): 가장 가까운 줄기 칸의 영지 ("" = 줄기 없음)
func land_realm(p: Vector2) -> String:
	var best: String = ""
	var best_d: float = INF
	for s in sites:
		if String(s.get("kind", "")) != "trunk":
			continue
		var d: float = p.distance_squared_to(s.pos)
		if d < best_d:
			best_d = d
			best = String(s.realm)
	return best


## 지도 모양 검사 (C-147): 간격이 MIN_SITE_GAP보다 좁은 두 자리 · 엇갈린 길 (영지끼리 닿는 길 cross_* 빼고). 문제마다 한 줄, 없으면 빈 목록
func layout_problems() -> Array[String]:
	var out: Array[String] = []
	for i in sites.size():
		var a: Vector2 = sites[i].get("pos", Vector2.ZERO)
		for j in range(i + 1, sites.size()):
			var d: float = a.distance_to(sites[j].get("pos", Vector2.ZERO))
			if d < MIN_SITE_GAP - 0.00001:
				out.append("간격 %.4f: %s · %s" % [d, sites[i].id, sites[j].id])
	var pos: Dictionary = {}
	for s in sites:
		pos[s.id] = s.get("pos", Vector2.ZERO)
	var list: Array[Dictionary] = []
	for r in roads:
		if not String(r.get("kind", "")).begins_with("cross") and pos.has(r.a) and pos.has(r.b):
			list.append(r)
	for i in list.size():
		for j in range(i + 1, list.size()):
			var p: Dictionary = list[i]
			var q: Dictionary = list[j]
			if p.a in [q.a, q.b] or p.b in [q.a, q.b]:
				continue  # 한 자리를 나눠 쓰는 길은 엇갈림이 아님
			if Geometry2D.segment_intersects_segment(pos[p.a], pos[p.b], pos[q.a], pos[q.b]) != null:
				out.append("엇갈린 길: %s–%s × %s–%s" % [p.a, p.b, q.a, q.b])
	return out
