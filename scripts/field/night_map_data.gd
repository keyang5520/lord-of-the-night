class_name NightMapData
extends Resource
## 밤 지도 한 장 (C-049, field-play.md 4장 · field-map-01~03.md 0장). data/field/maps/<지역>.tres.
## 지역 일러스트 한 장 위의 자리(site)와 자리를 잇는 길(road). 밤마다 자리에 핀이 놓인다.
## C-085 방사형: 성이 가운데, 가지 4개 (서 · 동 · 남 · 북)가 고리 1~4를 지나 바깥으로. 만드는 곳: tools/make_frontier.gd

## 고리 1~4의 자리 반지름 (그림 px, 가로로 긴 타원) · 고리 띠 바깥 경계 · 지도 한 장의 폭 (좌표 0~1로 줄일 때)
const RING_RX: Array[float] = [150.0, 290.0, 420.0, 540.0]
const RING_RY: Array[float] = [105.0, 200.0, 290.0, 370.0]
const BAND_RX: Array[float] = [205.0, 345.0, 475.0, 595.0]
const BAND_RY: Array[float] = [143.0, 238.0, 328.0, 408.0]
const SPAN: Vector2 = Vector2(1240.0, 860.0)
## 가지: id → 이름
const BRANCHES: Dictionary = {"west": "서 · 검은 숲", "east": "동 · 들판과 큰길", "south": "남 · 교회와 무덤", "north": "북 · 광산과 드워프 국경"}
## 방향마다 규칙 하나 (C-097): 지도 위에 한 줄
const BRANCH_RULES: Dictionary = {
	"west": "짙은 숲 — 옆 칸까지만 보인다 · 늑대 무리가 다가온다",
	"east": "눈에 띔 — 큰길에서 싸우면 내일 의심 +1 · 금화 ×1.5",
	"south": "아래로 — 지하 묘소는 한 층씩 · 내려갈수록 적 +1레벨 · 피 ×1.5",
	"north": "경보 — 드워프와 싸울 때마다 종 +1, 3이면 남은 북쪽 적 +1레벨 · 순찰대",
}
## 방향마다 한 줄 성격 (살펴보기)
const BRANCH_MOTTOS: Dictionary = {"west": "길을 잃기 쉽지만 먹을 것은 많다", "east": "빠르고 돈이 되지만 눈에 띈다",
	"south": "깊이 내려갈수록 피가 진하다", "north": "느리고 단단하지만 쇠가 나온다"}


## 고리(소수도 됨: 3.5 = 3고리와 4고리 사이) · 각도 → 지도 안 0~1 좌표
static func ring_pos(place: float, angle: float) -> Vector2:
	if place <= 0.0:
		return Vector2(0.5, 0.5)
	var i: int = clampi(floori(place) - 1, 0, RING_RX.size() - 1)
	var j: int = mini(i + 1, RING_RX.size() - 1)
	var t: float = clampf(place - floorf(place), 0.0, 1.0) if place < RING_RX.size() else 0.0
	var rx: float = lerpf(RING_RX[i], RING_RX[j], t)
	var ry: float = lerpf(RING_RY[i], RING_RY[j], t)
	var rad: float = deg_to_rad(angle)
	return Vector2(0.5, 0.5) + Vector2(rx * cos(rad) / SPAN.x, -ry * sin(rad) / SPAN.y)

@export var id: String = ""
@export var display_name: String = ""
## 구역 (적 무리 목록): [{id, name, enemy_level, encounters: "wolf;wolf|wolf"}]  (";" 후보, "|" 한 무리의 적)
@export var zones: Array[Dictionary] = []
## 자리: [{id, name, branch, ring, angle, pos: Vector2 (지도 안 0~1), zone, pins: "beast|gather", enemy_level, unlock_day, role: "castle"/"outpost"/"",
##   (C-097 방향 규칙) road: 동 큰길 · depth: 남 지하 층 · dwarf: 북 드워프 칸 · ore: 갱도}]
## pins: 놓일 수 있는 핀 종류. 첫 종류가 그 자리에 자주 나오는 종류 (C-049 답: 같은 자리엔 같은 종류가 자주)
@export var sites: Array[Dictionary] = []
## 길: [{a, b, minutes, block: ""/"volk", bat: false, side: false}]. bat = 박쥐 변신으로만 가는 지름길 · side = 이웃 가지를 잇는 곁길
@export var roads: Array[Dictionary] = []
## 보스 (보름): [{site, group: "wolf|ash_fang|wolf", level}]
@export var bosses: Array[Dictionary] = []
## 튜토리얼 밤 고정 핀: 밤 → [{site, kind, battles: ["wolf", "wolf|wolf"], level, event, lessons, enemy_first: [false, true]}]
@export var tutorial: Dictionary = {}


func site(site_id: String) -> Dictionary:
	for s in sites:
		if s.id == site_id:
			return s
	return {}


func site_by_role(role: String) -> Dictionary:
	for s in sites:
		if String(s.get("role", "")) == role:
			return s
	return {}


func zone(zone_id: String) -> Dictionary:
	for z in zones:
		if z.id == zone_id:
			return z
	return {}


## 이 자리의 핀 종류 목록 (첫 번째가 자주 나오는 종류)
func pin_kinds(site_id: String) -> PackedStringArray:
	return String(site(site_id).get("pins", "")).split("|", false)
