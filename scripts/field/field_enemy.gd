class_name FieldEnemy
extends RefCounted
## 필드에 보이는 적 무리 하나 (field-play.md 3-1). 화면에는 첫 번째 적 모양으로 보인다.

enum State { PATROL, CHASE, RETURN }

var id: String = ""
## 전투에 나오는 적 id 목록 ("wolf|wolf" → ["wolf", "wolf"])
var group: Array[String] = []
var zone_id: String = ""
## 순찰 경로를 칸 단위로 펼친 것 (왕복)
var path: Array[Vector2i] = []
var path_index: int = 0
var path_dir: int = 1
var pos: Vector2i = Vector2i.ZERO
var facing: Vector2i = Vector2i.DOWN
var state: State = State.PATROL
var sight: int = 4
## 0이면 구역의 적 레벨, 아니면 이 무리만의 적 레벨 (보스)
var level: int = 0
var alive: bool = true
## 움직임 타이머 (초)
var step_timer: float = 0.0
## 놓친 뒤 흐른 시간 (초)
var lost_timer: float = 0.0
## 도망친 직후 잠깐 다시 덤비지 않는 시간 (초)
var calm_timer: float = 0.0


## 꺾이는 점들 → 칸 단위 경로
static func expand_path(points: Array) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	for i in points.size():
		var p: Vector2i = points[i]
		if tiles.is_empty():
			tiles.append(p)
			continue
		var cur: Vector2i = tiles[-1]
		while cur != p:
			cur += Vector2i(signi(p.x - cur.x), signi(p.y - cur.y))
			tiles.append(cur)
	return tiles


func leader_id() -> String:
	return group[0] if not group.is_empty() else ""
