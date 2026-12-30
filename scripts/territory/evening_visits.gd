class_name EveningVisits
extends RefCounted
## 저녁 손님: 치료소 (병원) · 선술집에 들르는 영지민


## 주인(약초사)이 앉은 치료소가 있나 (C-069, id herb_hut): 있으면 빈혈 영지민 혈액량 회복 2배
static func clinic_staffed(t: TerritoryLogic) -> bool:
	return clinic_slots(t) > 0


## 치료소 하루 사혈 자리 = 주인이 앉은 치료소마다 레벨별 자리 (효율과 상관없음, 복지 건물 규칙)
static func clinic_slots(t: TerritoryLogic) -> int:
	var n: int = 0
	for b in t.buildings:
		n += clinic_quota(t, b)
	return n


## 이 치료소가 하루에 보는 사람 수 (주인이 없거나 치료소가 아니면 0). 성녀 영주: 병원부터 스스로 받는 사혈 자리 +2 (C-157)
static func clinic_quota(t: TerritoryLogic, b: Dictionary) -> int:
	if b.id != "herb_hut" or not t.is_on(b) or t.book.seated(b.uid).is_empty():
		return 0
	var level: int = clampi(int(b.get("level", 1)), 1, t.rules.checkup_slots.size())
	return t.rules.checkup_slots[level - 1] + (int(t.secret.scale_effect("hospital_slots", 0)) if level >= t.rules.hospital_level else 0)


## 이 레벨이 병원인가 (치료소 2레벨부터): 사혈 방침을 고름
static func is_hospital(t: TerritoryLogic, b: Dictionary) -> bool:
	return String(b.get("id", "")) == "herb_hut" and int(b.get("level", 1)) >= t.rules.hospital_level


## 다 지은 병원이 있나 (영지민 건강 +)
static func has_hospital(t: TerritoryLogic) -> bool:
	return BuildUnlocks.built_level(t, "herb_hut") >= t.rules.hospital_level


## 이 건물이 쓰는 사혈 방침: 1레벨 치료소는 늘 「가볍게」
static func policy_of(t: TerritoryLogic, b: Dictionary) -> String:
	return t.book.policy if is_hospital(t, b) else "light"


## 이 선술집에 하룻저녁 들르는 손님 수 = 자리 × 도는 횟수 (C-213). 주인이 없으면 0
static func tavern_quota(t: TerritoryLogic, b: Dictionary) -> int:
	if b.id != "tavern" or not t.is_on(b) or t.book.seated(b.uid).is_empty():
		return 0
	return t.guest_seats_of(b) * t.rules.tavern_rounds


## 선술집에 들를 사람: 기분 낮은 순 n명 (누운 사람 · 배탈 · 다친 사람 빼고)
static func tavern_guests(t: TerritoryLogic, n: int) -> Array[Dictionary]:
	var guests: Array[Dictionary] = t.book.people.filter(func(p: Dictionary) -> bool: return not p.get("down", false) and not t.book.is_sick(p) and not t.book.is_hurt(p))
	guests.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return t.book.mood(a) < t.book.mood(b) if t.book.mood(a) != t.book.mood(b) else int(a.id) < int(b.id))
	return guests.slice(0, n)


## 오늘 퇴근길에 누가 어디를 들르나 (C-213): 영지민 id → [건물 uid …] (치료소 먼저, 선술집은 나중).
## 지도에서 걷고 줄 서는 모습만 정함. 피 · 기분은 하루가 끝날 때 _close_work_day가 같은 기준으로 셈
static func visit_plan(t: TerritoryLogic) -> Dictionary:
	var plan: Dictionary = {}
	var send: Callable = func(list: Array[Dictionary], quota_of: Callable) -> void:
		var i: int = 0
		for b in t.buildings:
			for k in int(quota_of.call(b)):
				if i >= list.size():
					return
				var id: int = int(list[i].id)
				if not plan.has(id):
					plan[id] = []
				(plan[id] as Array).append(int(b.uid))
				i += 1
	send.call(t.book.checkup_list(), func(b: Dictionary) -> int: return clinic_quota(t, b) if policy_of(t, b) == "light" else 0)
	var donors: Array[Dictionary] = t.book.donor_list().filter(func(p: Dictionary) -> bool: return not plan.has(int(p.id)))
	send.call(donors, func(b: Dictionary) -> int: return clinic_quota(t, b) if policy_of(t, b) != "light" else 0)
	send.call(tavern_guests(t, t.book.people.size()), func(b: Dictionary) -> int: return tavern_quota(t, b))
	return plan


## 「가볍게」 사혈 (C-069): 보통 · 짜내기보다 먼저 (한 사람은 하루 한 곳). 의심은 오르지 않음
static func checkups(t: TerritoryLogic, lines: Array[String]) -> void:
	t.checkups_today = 0
	for b in t.buildings:
		var slots: int = clinic_quota(t, b) if policy_of(t, b) == "light" else 0
		if slots <= 0:
			continue
		var result: Dictionary = t.book.checkup(slots)
		var count: int = int(result.count)
		if count > 0:
			var steps: int = (t.checkups_light + count) / t.rules.scale_checkup_every - t.checkups_light / t.rules.scale_checkup_every
			if steps > 0:  # 사혈 5명마다 저울 +1 (C-157)
				t.add_scale(t.rules.scale_checkup * steps, "가벼운 사혈")
			t.checkups_light += count
			_take_blood(t, b, count, float(result.blood), lines)
		_potion(t, b, lines)


## 「보통 · 짜내기」 사혈 (병원 하나, 하루가 끝날 때): 한 명마다 의심 + · 짜내기로 뽑은 날 저울 −
static func hard_bleeding(t: TerritoryLogic, b: Dictionary, crit: bool, lines: Array[String]) -> void:
	if policy_of(t, b) == "light":
		return
	var slots: int = clinic_quota(t, b)
	if slots <= 0:
		return
	var result: Dictionary = t.book.donate(slots)
	var count: int = int(result.count)
	if t.book.policy == "squeeze" and count > 0:
		t.add_scale(-t.rules.scale_squeeze_day, "사혈 짜내기")
	_take_blood(t, b, count, int(result.blood) * (1.0 + float(t.secret.scale_effect("donation", 0.0))), lines)  # 통치 저울: 공포의 길 +10% · 얼어붙은 마을 +15% (C-157)
	_potion(t, b, lines)
	t.secret.add(count * t.rules.suspicion_donation, "병원 사혈")
	if crit:
		t.blood = mini(t.blood + 20, t.blood_cap())
		lines.append("대성공! 희귀 혈액형 (피 +20)")


## 뽑은 피를 넣고 보고 한 줄. 오스릭 감독: 사혈 피 +20% (C-052)
static func _take_blood(t: TerritoryLogic, b: Dictionary, count: int, amount: float, lines: Array[String]) -> void:
	t.checkups_today += count
	t.checkups_total += count
	var before: int = t.blood
	t.blood = mini(t.blood + t.edict_blood(roundi(amount * (1.0 + t.rules.supervise_donation if Foremen.special(t, b, "alchemist") else 1.0))), t.blood_cap())
	lines.append("%s: 영지민 %d명 사혈 치료, 피 +%d" % [t.home_name(b), count, t.blood - before])


## 오스릭 감독: 하루 하급 회복약 1 (C-052)
static func _potion(t: TerritoryLogic, b: Dictionary, lines: Array[String]) -> void:
	if Foremen.special(t, b, "alchemist"):
		t.items["potion_small"] = int(t.items.get("potion_small", 0)) + 1
		lines.append("오스릭: 하급 회복약 1개를 달였습니다.")


## 근무가 끝나 집에 가는 길 (C-044): 목욕탕 (피로 높은 순 8명/채 · 피로 −15 · 그날 사혈 피 +10%) · 선술집 (주인이 있으면 기분 낮은 순, 한 채에 자리 × 3명 · 기분 +4, C-213)
static func evening_visits(t: TerritoryLogic, lines: Array[String]) -> void:
	var awake: Array[Dictionary] = t.book.people.filter(func(p: Dictionary) -> bool: return not p.get("down", false) and not t.book.is_sick(p) and not t.book.is_hurt(p))
	var baths: int = 0
	for b in t.buildings:
		if b.id == "bathhouse" and t.is_on(b):
			baths += t.rules.bath_visitors + roundi(t.level_bonus("bathhouse", int(b.get("level", 1))))
	if baths > 0:
		var tired: Array[Dictionary] = awake.filter(func(p: Dictionary) -> bool: return int(p.fatigue) > 0)
		tired.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.fatigue) > int(b.fatigue) if int(a.fatigue) != int(b.fatigue) else int(a.id) < int(b.id))
		tired = tired.slice(0, baths)
		for p in tired:
			p.fatigue = maxi(int(p.fatigue) - t.rules.bath_fatigue, 0)
			p.bath_day = t.day
		if not tired.is_empty():
			lines.append("목욕탕: 영지민 %d명이 몸을 씻고 갔습니다 (피로 −%d · 오늘 사혈 피 +%d%%)" % [tired.size(), t.rules.bath_fatigue, roundi(t.rules.bath_donation * 100)])
	var bars: int = 0
	for b in t.buildings:
		bars += tavern_quota(t, b)
	if bars > 0:
		var guests: Array[Dictionary] = tavern_guests(t, bars)
		for p in guests:
			t.book.add_memory_text(p, "tavern", "선술집에서 한잔", t.rules.tavern_mood, t.rules.tavern_mood_days)
		if not guests.is_empty():
			lines.append("선술집: 영지민 %d명이 한잔하고 갔습니다 (기분 +%d). 영주님 몫의 잔은 늘 비어 있습니다." % [guests.size(), t.rules.tavern_mood])
