class_name BuildingTip
extends RefCounted
## 건물 툴팁 글 (C-011, screens.md ⑧-1 건물 툴팁): 짓기 목록 · 지도 위 건물 · 성 안 시설. RichTextLabel용 BBCode.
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


## 지도 위 건물: 이름 · 레벨 / 기능 / 유지비 / 지금 상태
static func for_building(t: TerritoryLogic, b: Dictionary) -> String:
	if b.is_empty():
		return ""
	var data: BuildingData = TerritoryLogic.building_data(b.id)
	var name: String = t.home_name(b)
	var lines: PackedStringArray = [_head(data, int(b.get("level", 1)), name)]
	lines.append(LINE)
	if data.beds > 0:  # 집 (C-188): 지금 단계 값
		lines.append("• 어른 %d명" % t.home_beds(b))
		lines.append("• 잠 회복 −%d/시간" % t.home_sleep(b))
		var kind: Array = t.home_mood_of(b)
		if not kind.is_empty():
			lines.append("• 기분 %+d" % int(kind[1]))
		if t.home_beds(b) == 2 and data.rooms <= 1:
			lines.append("• 둘이 살면 기분 %+d · 남녀 한 쌍이면 ♥ 짝" % t.rules.home_together_mood)
		if t.wages.upkeep_of(b) > 0:
			lines.append("[color=%s]유지비: 금화 %d/일 (모자라면 그날 집 기분 보너스 없음)[/color]" % [RED, t.wages.upkeep_of(b)])
	else:
		_body(lines, t, data)
	lines.append(LINE)
	lines.append(_status(t, b, data))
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
	for line in data.tooltip:
		lines.append("• " + line)
	var upkeep: PackedStringArray = []
	if data.upkeep_blood > 0:
		upkeep.append("피 %d/일" % data.upkeep_blood)
	if data.upkeep_gold > 0:  # C-186
		upkeep.append("금화 %d/일" % data.upkeep_gold)
	if data.upkeep_kin > 0:
		upkeep.append("혈족 1명당 피 %d/일 (지금 혈족 %d명)" % [data.upkeep_kin, t.kin_count()])
	if not upkeep.is_empty():
		lines.append("[color=%s]유지비: %s (모자라면 그날 꺼짐)[/color]" % [RED, " · ".join(upkeep)])


## 지금 상태 한 줄: 공사 (건축공을 기다림) · 효율 · 칸 · 배치 동료 · 창고 상한 · 멈춘 이유 · 피 부족
static func _status(t: TerritoryLogic, b: Dictionary, data: BuildingData) -> String:
	if t.is_pending_site(b):  # 예비 현장 (C-081)
		return "지금: 예비 현장 · %s · %d번째" % [t.blueprint_text(b), t.pending_rank(b)]
	if t.waiting_carpenter(b):
		return "지금: 공사 현장 · 건축공을 기다림"
	if b.days_left > 0:
		return "지금: 짓는 중 · %d초 남음" % t.build_minutes_left(b)
	if t.wages.upkeep_short(b) and data.beds == 0:
		return "[color=%s]지금: 유지비가 밀려 멈춤 (내일 06:00에 다시)[/color]" % RED
	if not t.is_on(b):
		return "[color=%s]지금: 피 부족으로 꺼짐 (내일 06:00에 다시 유지비)[/color]" % RED
	if data.slots_owner > 0 and not t.has_owner(b):
		return "[color=%s]지금: 주인 없음 — 멈춤 (건물 창 주인 칸 「+」)[/color]" % RED
	var parts: PackedStringArray = ["효율 %d%%" % roundi(t.efficiency(b) * 100)]
	var kind: String = data.slot_kind()
	if kind != "":
		parts.append("%s %d/%d" % [ResidentBook.JOB_TEXT[kind], t.book.seated(b.uid).size(), t.book.seats_of(b, kind)])
	if data.talent_slot:
		var who: String = t.companion_name(b.assigned) if b.assigned != "" else "없음"
		parts.append("동료 %s" % who)
	if t.guest_text(b) != "":  # 손님 자리 (C-213)
		parts.append(t.guest_text(b))
	if b.id == "storehouse":
		parts.append("상한 + 나무 %d" % data.storage_cap("wood", int(b.get("level", 1))))
	if t.logistics.is_craft(b):  # 가공 주문 (C-077): 「판자 3 / 10 · 나무 모자람」
		parts.append(t.logistics.craft_status(b))
	if Kitchen.is_kitchen(b) and int(b.days_left) == 0:  # 식당 · 빵집 (C-130): 「음식 22 / 목표 30 · 지금 만드는 중: …」
		parts.append("음식 %d / 목표 %d · %s" % [t.kitchen.store_total(int(b.uid)), t.kitchen.target(b), t.kitchen.status_line(b)])
	match t.logistics.stop_reason(b):
		"order":
			if int(t.logistics.craft(b).goal) > 0 and t.logistics.craft(b).mode == "count":
				parts.append("주문 끝 — 쉼")
		"full":
			parts.append("[color=%s]창고 가득 — 쉼[/color]" % RED)
		"input":
			parts.append("[color=%s]원료 없음 — 쉼[/color]" % RED)
	match b.id:
		"blood_rose_garden":
			parts.append("검은 장미 %d" % int(t.items.get("black_rose", 0)))
		"blood_distillery":
			parts.append("진한 피 %d" % int(t.items.get("thick_blood", 0)))
		"masquerade_hall":
			parts.append("연회: %s" % ("열 수 있음" if t.banquet_block_reason() == "" else t.banquet_block_reason()))
		"blood_bath":
			parts.append(bath_text(t))
	return "지금: " + " · ".join(parts)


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
