class_name FieldEnemy
extends RefCounted
## 필드에 서 있는 보스 무리 하나 (field-play.md 3-1). 화면에는 무리에서 가장 센 적 모양으로 보인다.
## 2026-12-04: 순찰·시야·추격을 없앴다. 움직이지 않고, 앞에서 조사하면 전투.

var id: String = ""
## 전투에 나오는 적 id 목록 ("wolf|ash_fang|wolf" → ["wolf", "ash_fang", "wolf"])
var group: Array[String] = []
var zone_id: String = ""
var pos: Vector2i = Vector2i.ZERO
## 0이면 구역의 적 레벨, 아니면 이 무리만의 적 레벨 (보스)
var level: int = 0
var alive: bool = true


## 화면에 그릴 적: 보스가 있으면 보스, 없으면 첫 번째
func leader_id() -> String:
	for enemy_id in group:
		var path: String = "res://data/enemies/%s.tres" % enemy_id
		if ResourceLoader.exists(path) and (load(path) as UnitData).tier == BattleTypes.Tier.BOSS:
			return enemy_id
	return group[0] if not group.is_empty() else ""
