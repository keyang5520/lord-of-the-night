class_name BuildingTip
extends RefCounted
## 건물 카드 툴팁 글 (C-011, screens.md 「건물 카드 툴팁」): 짓기 목록 · 성 안 시설. RichTextLabel용 BBCode. 지도 위 건물은 툴팁 없이 누르는 건물 창으로만 (C-243)
## 기능 줄은 data/buildings의 tooltip (docs/data/buildings.csv `tooltip` 열, | 로 줄 나눔)

const RED: String = "#ff6b6b"
const GREEN: String = "#7fd88f"
const DIM: String = "#a8a8a8"
const LINE: String = "[color=#5a5a5a]────────────────────────[/color]"


## 짓기 목록: 이름 · 단계 · 크기 / 비용(모자라면 빨강) · 짓기 시간 / 기능 / 유지비 / 잠김
static func for_build(t: TerritoryLogic, data: BuildingData) -> String:
	var lines: PackedStringArray = [_head(data, 0)]
	lines.append(_cost_line(t, data))
	lines.append(LINE)
	_body(lines, t, data)
	_growth(lines, t, data)
	var lock: String = t.build_lock(data.id)  # 열림 사슬 조건 한 줄 (C-148) · 설계도
	if lock != "":
		lines.append("[color=%s]%s[/color]" % [RED, lock])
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
		var text: String = "%s %d" % [Goods.title(key), n]
		parts.append("[color=%s]%s[/color]" % [RED, text] if t.available(key) < n else text)
	var mins: int = int(data.build_seconds)  # 게임 분 (C-153)
	var span: String = ("%d시간 %d분" % [mins / 60, mins % 60] if mins % 60 != 0 else "%d시간" % (mins / 60)) if mins >= 60 else "%d분" % mins
	var time: String = "공사 %s (건축 ★1 한 명)" % span
	return "%s  [color=%s]· %s[/color]" % [" · ".join(parts) if not parts.is_empty() else "무료", DIM, time]


## 「움막보다」 (나은 것 초록 · 못한 것 빨강) + 「2레벨이 되면」: 지금 → 다음 숫자
static func _growth(lines: PackedStringArray, t: TerritoryLogic, data: BuildingData) -> void:
	var versus: Dictionary = BuildingLevels.against_before(t, data.id)
	if not versus.is_empty() and not (versus.rows as Array).is_empty():
		lines.append(LINE)
		lines.append("[b]%s보다[/b]" % versus.name)
		lines.append(_change_table((versus.rows as Array).map(func(r: Dictionary) -> Array: return [r, {1: GREEN, -1: RED}.get(int(r.better), DIM)])))
	var next: Array[Dictionary] = BuildingLevels.next_if_built(t, data.id)
	if not next.is_empty():
		lines.append(LINE)
		lines.append("[b]2레벨로 올리면[/b]")
		lines.append(_change_table(next.map(func(r: Dictionary) -> Array: return [r, RED if bool(r.upkeep) else GREEN])))


static func _change_table(rows: Array) -> String:
	var out: String = ""
	for row: Array in rows:
		out += "[cell]%s  [/cell][cell][color=%s]%s → [/color][/cell][cell][color=%s]%s[/color][/cell]" % [row[0].name, DIM, row[0].now, row[1], row[0].next]
	return "[table=3]%s[/table]" % out


## 기능 2~4줄 + 유지비(빨강)
static func _body(lines: PackedStringArray, t: TerritoryLogic, data: BuildingData) -> void:
	var table: String = ""
	for row in WorkReport.tip_rows(t, data, 1):  # 카드는 1레벨 값. 이어지는 줄은 점 없이 윗줄 글자에 맞춤 (C-254: 두 칸 표)
		table += "[cell]• [/cell][cell expand=1]%s[/cell]" % "\n".join(row)
	if table != "":
		lines.append("[table=2]%s[/table]" % table)
	var upkeep: PackedStringArray = []
	if data.upkeep_blood > 0:
		upkeep.append("피 %d/일" % data.upkeep_blood)
	if data.upkeep_gold > 0:  # C-186
		upkeep.append("금화 %d/일" % data.upkeep_gold)
	if not upkeep.is_empty():
		lines.append("[color=%s]유지비: %s (모자라면 그날 꺼짐)[/color]" % [RED, " · ".join(upkeep)])


