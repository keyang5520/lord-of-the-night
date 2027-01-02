class_name WorkReport
extends RefCounted
## 영지 형편을 읽어 화면에 보일 글 · 경고 · 할 일로 만드는 셈 (값은 안 바꿈)


## 「식탁 자리 4/6 · 2명 기다림」 (건물 창 · 툴팁). 자리 제한 없는 건물이면 ""
static func guest_text(t: TerritoryLogic, b: Dictionary) -> String:
	var seats: int = t.guest_seats_of(b)
	if seats <= 0 or int(b.get("days_left", 0)) > 0:
		return ""
	var waiting: int = t.logistics.guests_waiting(int(b.uid))
	return "%s %d/%d%s" % [t.rules.guest_seat_names.get(b.id, "자리"), t.logistics.guests_seated(int(b.uid)), seats, " · %d명 기다림" % waiting if waiting > 0 else ""]


## 영지민 패널 경고 (screens.md ⑧-1 ①): 굶주림 · 빈혈 · 너무 지친 (피로 80↑ · 쓰러짐) · 다친 영지민 수
static func resident_warnings(t: TerritoryLogic) -> Dictionary:
	var d: Dictionary = {"hungry": 0, "anemia": 0, "tired": 0, "hurt": 0}
	for p in t.book.people:
		if t.hunger_stage(p) == 2:
			d.hungry += 1
		if p.blood_vol <= t.rules.anemia_threshold:
			d.anemia += 1
		if not t.book.can_rest_work(p):
			d.tired += 1
		if t.book.is_hurt(p):
			d.hurt += 1
	return d


## 다음 큰 일까지 남은 날 (screens.md ⑧-1 ③): [{text, days}] 가까운 순. 장날
static func upcoming_events(t: TerritoryLogic) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for d in (t.reasons.market_days() if t.shop.built() else PackedInt32Array()):  # 장날은 상점이 있을 때만 (C-086)
		if d >= t.day and not t.reasons.market_blocked(d):  # 큰길 봉쇄 (C-138)
			list.append({"text": "장날", "days": d - t.day})
			break
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.days < b.days)
	return list


## 건물 기능 줄 (C-254, buildings.csv `tooltip`): `{이름}` = 이 레벨의 값, `>`로 시작하는 줄 = 앞줄에 이어지는 줄.
## 돌려주는 것 = 점 하나마다 [첫 줄, 이어지는 줄 …]. 건물 창은 지금 레벨, 건설 카드는 1
static func tip_rows(t: TerritoryLogic, data: BuildingData, level: int) -> Array[PackedStringArray]:
	var rows: Array[PackedStringArray] = []
	for line: String in data.tooltip:
		var text: String = tip_text(t, line, data, level)
		if text.begins_with(">") and not rows.is_empty():
			var last: PackedStringArray = rows[-1]
			last.append(text.substr(1).strip_edges())
			rows[-1] = last
		else:
			rows.append(PackedStringArray([text.trim_prefix(">").strip_edges()]))
	return rows


## 한 줄에 다 (설계도 설명처럼 줄을 못 나누는 곳): 점마다 「 · 」, 이어지는 줄은 빈칸으로
static func tip_plain(t: TerritoryLogic, data: BuildingData, level: int) -> PackedStringArray:
	var out: PackedStringArray = []
	for row in tip_rows(t, data, level):
		out.append(" ".join(row))
	return out


## `{checkup}` · `{build_slots}` · `{spar_seats}` · `{spar_pct}`를 이 레벨 값으로 (C-254)
static func tip_text(t: TerritoryLogic, line: String, data: BuildingData, level: int) -> String:
	if not line.contains("{"):
		return line
	var lv: int = clampi(level, 1, 3)
	return line.format({
		"checkup": t.rules.checkup_slots[mini(lv, t.rules.checkup_slots.size()) - 1],  # clinic_quota()와 같은 값
		"build_slots": data.slots(data.slot_kind(), lv),
		"spar_seats": t.rules.training_seats[mini(lv, t.rules.training_seats.size()) - 1],
		"spar_pct": roundi(t.rules.spar_ratio[mini(lv, t.rules.spar_ratio.size()) - 1] * 100.0),
	})


## 0일 세바스 안내 (act1-tutorial.md 0일 낮): 아직 안 한 첫 단계의 대사. 0일이 아니면 ""
static func tutorial_hint(t: TerritoryLogic) -> String:
	if t.day != 0:
		return ""
	if t.todo_list == null:
		t.todo_list = load(TerritoryLogic.TODO_PATH)
	for step in t.todo_list.tutorial:
		if not t.todo_met(step):
			return String(step.text)
	return t.todo_list.tutorial_done


## 「일 현황」 칸 (screens.md ⑧-1, C-020 9-2): 0이 아닌 줄만 [{id, icon, text, count, red, targets, builder_plus}].
## 쉬는 중 (일 없음 · 칸 없음) · 주인 없는 건물 · 빈 채집 칸 · 빈 식량 칸 · 건축공을 기다리는 현장 (건축 칸이 비었으면 「건축공 1명 더?」)
static func work_status(t: TerritoryLogic) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var idle: Array[Dictionary] = t.idle_people()
	if not idle.is_empty():
		var seats: Array = []
		for b in t.buildings:
			if b.days_left == 0 and t.book.free_seats(b) > 0:
				seats.append({"kind": "building", "uid": b.uid})
		list.append({"id": "idle", "icon": "users", "text": "노는 영지민", "count": idle.size(), "red": false,
			"targets": seats if not seats.is_empty() else [{"kind": "residents", "filter": "free"}]})
	if t.under_construction() + t.clear_jobs.size() > 0 and t.builders() == 0:  # 치울 곳도 (C-153)
		list.append({"id": "no_builder", "icon": "hammer", "text": "짓는 사람이 없음", "count": t.under_construction() + t.clear_jobs.size(), "red": true, "targets": [{"kind": "build", "id": "carpenter"}]})
	var no_owner: Array = []
	var empty: Dictionary = {"gather": [], "food": []}
	var empty_count: Dictionary = {"gather": 0, "food": 0}
	var waiting: Array = []
	for b in t.buildings:
		if t.waiting_carpenter(b):
			waiting.append({"kind": "building", "uid": b.uid})
		if b.days_left > 0:
			continue
		var data: BuildingData = TerritoryLogic.building_data(b.id)
		if data.slots_owner > 0 and not t.has_owner(b):
			no_owner.append({"kind": "building", "uid": b.uid})
		for kind: String in ["gather", "food"]:
			var free: int = t.book.seats_of(b, kind) - t.book.sent_to(b.uid).size()
			if free > 0:
				(empty[kind] as Array).append({"kind": "building", "uid": b.uid})
				empty_count[kind] += free
	if not no_owner.is_empty():
		list.append({"id": "no_owner", "icon": "alert-triangle", "text": "주인 없음", "count": no_owner.size(), "red": true, "targets": no_owner})
	if not (empty.gather as Array).is_empty():
		list.append({"id": "empty_gather", "icon": "axe", "text": "채집 칸 빔", "count": empty_count.gather, "red": false, "targets": empty.gather})
	if not (empty.food as Array).is_empty():
		list.append({"id": "empty_food", "icon": "meat", "text": "식량 칸 빔", "count": empty_count.food, "red": false, "targets": empty.food})
	var plans: Array = t.pending_sites().map(func(b: Dictionary) -> Dictionary: return {"kind": "building", "uid": b.uid})
	if not plans.is_empty():  # 예비 현장 (C-081): 누르면 차례로
		list.append({"id": "blueprint", "icon": "hammer", "text": "재료 기다림", "count": plans.size(), "red": false, "targets": plans})
	if not waiting.is_empty():
		var seat_free: bool = t.buildings.any(func(b: Dictionary) -> bool: return b.id == "carpenter" and b.days_left == 0 and t.book.free_seats(b) > 0)
		list.append({"id": "waiting", "icon": "hammer", "text": "건축공을 기다림", "count": waiting.size(), "red": t.builders() == 0, "targets": waiting,
			"builder_plus": seat_free and t.book.people.any(func(p: Dictionary) -> bool: return t.book.idle_reason(p) in ["none", "no_seat"])})
	return list


## 이 건물 위 빈 의자 (지도 표시, screens.md ⑧-1): "red" 주인 없음 · "yellow" 칸이 덜 참 · "" 없음
static func empty_chair(t: TerritoryLogic, b: Dictionary) -> String:
	if b.days_left > 0:
		return ""
	var data: BuildingData = TerritoryLogic.building_data(b.id)
	if data.slots_owner > 0:
		return "" if t.has_owner(b) else "red"
	var kind: String = data.slot_kind()
	if kind != "" and t.book.sent_to(b.uid).size() < t.book.seats_of(b, kind):
		return "yellow"
	return ""


## 경고 묶음 (C-006 4장): [{id, text, count, targets: [{kind, ...}]}], 위 순서가 우선, 최대 5개. 일 · 칸에 관한 줄은 「일 현황」 (work_status)
## targets kind: jobs(일자리 목록) · building(uid) · tool(gather·clear) · residents(filter) · resident(id). 같은 경고를 다시 누르면 다음 대상
static func warnings(t: TerritoryLogic) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var homeless: Array[Dictionary] = t.book.homeless()
	if not homeless.is_empty():
		list.append({"id": "homeless", "text": "집 없는 영지민 (노숙) → 집 짓기", "count": homeless.size(), "targets": [{"kind": "residents", "filter": "homeless"}]})
	for pair: Array in [["hungry", "굶는 영지민", func(p: Dictionary) -> bool: return t.hunger_stage(p) == 2],
			["anemia", "빈혈 영지민", func(p: Dictionary) -> bool: return p.blood_vol <= t.rules.anemia_threshold],
			["tired", "너무 지친 영지민", func(p: Dictionary) -> bool: return not t.book.can_rest_work(p)]]:
		var n: int = t.book.people.filter(pair[2]).size()
		if n > 0:
			list.append({"id": pair[0], "text": pair[1], "count": n, "targets": [{"kind": "residents", "filter": pair[0]}]})
	# 창고 가득으로 쉬는 생산 건물 (C-059)
	var full: Array = t.buildings.filter(func(b: Dictionary) -> bool: return t.logistics.stop_reason(b) == "full" and not t.book.seated(b.uid, "day").is_empty())
	if not full.is_empty():
		list.append({"id": "store_full", "text": "창고가 가득 차 쉬는 건물 → 창고 짓기 · 올리기", "count": full.size(),
			"targets": [{"kind": "build", "id": "storehouse"}]})
	if t.food_short():  # C-024 · C-307: 재료까지 세어 하루치가 안 되거나, 재료는 있는데 만들 사람이 없음
		list.append({"id": "food_low", "text": food_short_text(t), "count": 0, "targets": [{"kind": "build", "id": "canteen"}]})
	if t.blood >= t.blood_cap() * 0.9:  # C-022: 영주 집 피 보관이 거의 참 (승급하면 늘어남)
		list.append({"id": "blood_full", "text": "영주 집 피 보관이 거의 찼습니다 (피 %d/%d, 승급 · 지하실 피 항아리로 늘어요)" % [t.blood, t.blood_cap()], "count": 0, "targets": []})
	list.append_array(craft_notices(t))
	return list.slice(0, 5)


## 가공 주문을 다 채운 건물 알림 (C-077, notice): 「제련소: 강철 10개를 다 만들었습니다」, 누르면 그 건물로, 건물 창을 열면 사라짐
static func craft_notices(t: TerritoryLogic) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for b in t.buildings:
		var c: Dictionary = t.logistics.craft(b)
		if not c.is_empty() and not c.told:
			list.append({"id": "craft_done:%d" % b.uid, "text": t.logistics.craft_done_text(b), "count": 0, "notice": true, "targets": [{"kind": "building", "uid": int(b.uid)}]})
	return list


## 이 영지민이 경고 필터에 맞나 (영지민 목록 거르기: hungry · anemia · tired)
static func resident_matches(t: TerritoryLogic, p: Dictionary, filter: String) -> bool:
	match filter:
		"hungry":
			return t.hunger_stage(p) == 2
		"anemia":
			return p.blood_vol <= t.rules.anemia_threshold
		"tired":
			return not t.book.can_rest_work(p)
		"free":  # 노는 영지민 (칸 없음 · 반경에 할 일이 떨어짐, 「일 현황」, C-052)
			return t.idle_people().has(p)
	return true


## 경고 한 줄 (C-307). 모자라지 않으면 ""
static func food_short_text(t: TerritoryLogic) -> String:
	match t.kitchen.shortage():
		"food":
			return "식량이 모자랍니다 (음식 %d · 재료로 %d인분 더 · 하루 %d인분) → 농장 · 채집 · 사냥" % [t.edible(), t.kitchen.makeable(), t.food_need()]
		"cook":
			return "%s 모자랍니다 (재료로 %d인분을 만들 수 있어요)" % ["요리사가" if t.has_kitchen() else "식당이", t.kitchen.makeable()]
	return ""


## 지도 툴팁 한 줄
static func hunger_tip(t: TerritoryLogic, p: Dictionary) -> String:
	var stage: int = t.hunger_stage(p)
	match stage:
		2:
			return "굶주림 · 포만감 %d (어제 못 먹음)" % p.satiety
		1:
			return "배고픔 · 포만감 %d%s" % [p.satiety, " (음식이 모자람)" if t.food_short() else ""]
	return "괜찮음 · 포만감 %d" % p.satiety


## 칸에 앉은 사람이 지금 하는 일: 상태 id → 건물 창 카드에 쓸 짧은 글
const HAND_TEXT: Dictionary = {"building": "완공 기다림", "scared": "겁에 질림", "strike": "태업 중", "hurt": "다침", "sick": "배탈", "down": "쓰러져 잠", "worn": "지쳐서 쉼",
	"late": "오전엔 누워 있음", "anemia": "심한 빈혈로 쉼", "rest": "쉬는 중", "night": "밤 근무", "off": "일 끝남", "upkeep": "유지비가 밀림", "eat": "밥 먹는 중", "look": "바람 쐬는 중",
	"work": "일하는 중", "coming": "오는 중", "full": "창고가 가득", "input": "재료 없음", "held": "재료 남겨 둠", "order": "다 만듦", "no_build": "지을 것 없음", "wait": "일감 기다림"}


## 칸에 앉은 사람의 상태 id (HAND_TEXT). 「쉬는 중」은 쉬기 근무 · 휴일일 때만 나오고, 일을 못 하면 그 까닭이 나옴.
## 걸어 다니는 사람 표 (Logistics.agents)는 시계가 1분 갈 때 맞춰지므로, 방금 앉힌 사람이 아직 옛 자리 (산책 · 집 가는 길)로 적혀 있으면 「오는 중」
static func hand_state(t: TerritoryLogic, b: Dictionary, p: Dictionary) -> String:
	if int(b.days_left) > 0:
		return "building"
	if t.secret.is_shut(p):
		return "scared"
	if t.book.is_hurt(p):
		return "hurt"
	if t.book.is_sick(p):
		return "sick"
	if bool(p.get("down", false)):
		return "down"
	if t.wages.striking(p):
		return "strike"
	if not t.book.can_rest_work(p):
		return "worn"
	if int(p.blood_vol) <= t.rules.severe_anemia_threshold:
		return "anemia"
	var shift: String = String(p.get("shift", "day"))
	if shift == "rest" or t.holiday_day == t.day:
		return "rest"
	if shift == "night" or not bool(p.get("on_shift", true)):
		return "night"
	if t.minute >= t.work_end():
		return "off"
	if not t.book.can_rest_work(p, "day"):
		return "late"
	if t.wages.upkeep_short(b):
		return "upkeep"
	var lg: Logistics = t.logistics
	var a: Dictionary = lg.agents.get("p:%d" % int(p.id), {})
	if a.is_empty() or int(a.get("home", 0)) != int(b.uid) or not String(a.get("kind", "")) in ["seat", "hurt"]:
		return "coming"
	if String((a.task as Dictionary).get("type", "")) == "eat":
		return "eat"
	if ComfortVisits.is_look(a):
		return "look"
	if not lg.action(a).is_empty():
		return "work"
	if lg.is_walking(a):
		return "coming"
	var stop: String = lg.stop_reason(b)
	if stop != "":
		return stop
	if (a.task as Dictionary).is_empty():  # 막 앉아 아직 첫걸음 전
		return "no_build" if String(b.id) == "carpenter" and t.build_queue().is_empty() and t.clear_jobs.is_empty() else "coming" if not _at_door(lg, a, b) else "wait"
	return "wait" if String(b.id) in ["canteen", "bakery"] else "work"


## 그 건물 문 앞에 서 있나
static func _at_door(lg: Logistics, a: Dictionary, b: Dictionary) -> bool:
	return Vector2i(a.cell) == lg.door(int(b.uid))
