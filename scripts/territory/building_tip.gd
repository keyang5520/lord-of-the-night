class_name BuildingTip
extends RefCounted
## 건물 카드 툴팁 글 (C-011, screens.md 「건물 카드 툴팁」): 짓기 목록 · 성 안 시설. RichTextLabel용 BBCode. 지도 위 건물은 툴팁 없이 누르는 건물 창으로만 (C-243)
## 기능 줄은 data/buildings의 tooltip (docs/data/buildings.csv `tooltip` 열, | 로 줄 나눔)

const RED: String = "#ff6b6b"
const DIM: String = "#a8a8a8"
const LINE: String = "[color=#5a5a5a]────────────────────────[/color]"


## 짓기 목록: 이름 · 단계 · 크기 / 비용(모자라면 빨강) · 짓기 시간 / 기능 / 유지비 / 잠김
static func for_build(t: TerritoryLogic, data: BuildingData) -> String:
	var lines: PackedStringArray = [_head(data, 0)]
	lines.append(_cost_line(t, data))
	lines.append(LINE)
	_body(lines, t, data)
	var lock: String = t.build_lock(data.id)  # 열림 사슬 조건 한 줄 (C-148) · 설계도
	if lock != "":
		lines.append("[color=%s]%s[/color]" % [RED, lock])
	elif data.unlock_stage > t.stage:
		lines.append("[color=%s]영지 %d단계에 열림[/color]" % [RED, data.unlock_stage])
	return "\n".join(lines)


## 성 안 시설 (심문실): 짓기 전이면 비용, 지었으면 상태
static func for_part(t: TerritoryLogic, id: String) -> String:
	var data: BuildingData = TerritoryLogic.building_data(id)
	var lines: PackedStringArray = [_head(data, 0)]
	if not t.castle.parts.has(id):
		lines.append(_cost_line(t, data))
	lines.append(LINE)
	_body(lines, t, data)
	if t.castle.has_part(id):
		lines.append(LINE)
		lines.append("지금: 문을 엶")
	elif t.castle.parts.has(id):
		lines.append(LINE)
		lines.append("지금: 짓는 중 (%d일 아침에 문을 엶)" % int(t.castle.parts[id]))
	elif data.unlock_stage > t.stage:
		lines.append("[color=%s]영지 %d단계에 열림[/color]" % [RED, data.unlock_stage])
	return "\n".join(lines)


static func _head(data: BuildingData, level: int, name: String = "") -> String:
	var where: String = "성 안" if data.castle_part else "%d×%d" % [data.size.x, data.size.y]
	var lv: String = " · Lv%d" % level if level > 0 and data.max_level > 1 else ""
	var label: String = BuildUnlocks.label_of(data)  # 열림 사슬 이름표 (C-148): ① 살아남기 · ② 다듬기 · ③ 돌의 성
	var head: String = "[b]%s[/b]%s   [color=%s]%s · %s[/color]" % [name if name != "" else data.display_name, lv, DIM, label if label != "" else "%d단계" % data.unlock_stage, where]
	if data.purpose != "":  # 1-1 용도 (C-061)
		head += "\n[i]%s[/i]" % data.purpose
	return head


static func _cost_line(t: TerritoryLogic, data: BuildingData) -> String:
	var parts: PackedStringArray = []
	var cost: Dictionary = data.cost()
	for key: String in cost:
		var n: int = int(cost[key])
		if n <= 0:
			continue
		var text: String = "%s %d" % [TerritoryLogic.resource_name(key), n]
		parts.append("[color=%s]%s[/color]" % [RED, text] if t.available(key) < n else text)
	var mins: int = int(data.build_seconds)  # 게임 분 (C-153)
	var span: String = ("%d시간 %d분" % [mins / 60, mins % 60] if mins % 60 != 0 else "%d시간" % (mins / 60)) if mins >= 60 else "%d분" % mins
	var time: String = "공사 %s (건축 ★1 한 명)" % span
	return "%s  [color=%s]· %s[/color]" % [" · ".join(parts) if not parts.is_empty() else "무료", DIM, time]


## 기능 2~4줄 + 유지비(빨강)
static func _body(lines: PackedStringArray, t: TerritoryLogic, data: BuildingData) -> void:
	var table: String = ""
	for row in t.tip_rows(data, 1):  # 카드는 1레벨 값. 이어지는 줄은 점 없이 윗줄 글자에 맞춤 (C-254: 두 칸 표)
		table += "[cell]• [/cell][cell expand=1]%s[/cell]" % "\n".join(row)
	if table != "":
		lines.append("[table=2]%s[/table]" % table)
	var upkeep: PackedStringArray = []
	if data.upkeep_blood > 0:
		upkeep.append("피 %d/일" % data.upkeep_blood)
	if data.upkeep_gold > 0:  # C-186
		upkeep.append("금화 %d/일" % data.upkeep_gold)
	if data.upkeep_kin > 0:
		upkeep.append("혈족 1명당 피 %d/일 (지금 혈족 %d명)" % [data.upkeep_kin, t.kin_count()])
	if not upkeep.is_empty():
		lines.append("[color=%s]유지비: %s (모자라면 그날 꺼짐)[/color]" % [RED, " · ".join(upkeep)])


## 피의 목욕탕: 혈족별 "카샤: 다시 목욕까지 hh:mm" (C-014)
static func bath_text(t: TerritoryLogic) -> String:
	var ids: Array[String] = t.kin_ids()
	if ids.is_empty():
		return "혈족이 없습니다"
	var rows: PackedStringArray = []
	for unit_id in ids:
		var left: int = t.bath_cooldown_left(unit_id)
		rows.append("%s: %s" % [t._unit_name(unit_id), "다음 새벽에 목욕" if left == 0 else "다시 목욕까지 %02d:%02d" % [left / 60, left % 60]])
	return " · ".join(rows)
