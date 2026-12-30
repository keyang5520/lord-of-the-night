class_name Injuries
extends RefCounted
## 영지민 부상 (residents.md 7-2-1): 위험한 일터에서 녹초인 채 일하면 가끔 다치고, 약초사가 있는 치료소에서 낫는다.
## 사람마다 셋만 적음: hurt_at 다친 때 · treat_until 치료가 끝나는 때 · treat_uid 치료소 (때 = 날 × 1440 + 분, −1 = 없음).
## 걷기 · 줄 · 자리는 Logistics (sync_hurt), 화면은 ResidentSide · PeopleLayer


static func now(t: TerritoryLogic) -> int:
	return t.day * 1440 + t.minute


## 아직 다쳐 있나: 치료가 끝났거나 다친 때부터 hurt_rest_minutes가 지나면 나음 (밤에 시간이 건너뛰어도 같음)
static func is_hurt(t: TerritoryLogic, p: Dictionary) -> bool:
	var at: int = int(p.get("hurt_at", -1))
	if t == null or at < 0 or now(t) >= at + t.rules.hurt_rest_minutes:
		return false
	var until: int = int(p.get("treat_until", -1))
	return until < 0 or now(t) < until


## 치료소 안에 있나 (지도에서 안 보임)
static func in_treatment(t: TerritoryLogic, p: Dictionary) -> bool:
	return int(p.get("treat_until", -1)) >= 0 and is_hurt(t, p)


## 다친 기록을 지움 (다 나음)
static func clear(p: Dictionary) -> void:
	p.hurt_at = -1
	stop_treatment(p)


static func stop_treatment(p: Dictionary) -> void:
	p.treat_until = -1
	p.treat_uid = 0


## 다칠 수 있는 때인가: 서장이 끝난 다음 날부터 (hurt_from은 런이 정함)
static func started(t: TerritoryLogic) -> bool:
	return t.book.hurt_from >= 0 and t.day >= t.book.hurt_from


## 이대로 일하면 다칠 수 있는 사람인가 (건물 창 얼굴 툴팁)
static func at_risk(t: TerritoryLogic, p: Dictionary, b: Dictionary) -> bool:
	return started(t) and t.rules.hurt_buildings.has(String(b.get("id", ""))) and int(p.get("fatigue", 0)) >= t.rules.hurt_fatigue and int(p.get("fatigue", 0)) < t.rules.rest_stop and not is_hurt(t, p)


## 한 시간이 끝날 때 (피로를 올리기 전): 그 시간에 실제로 일한 사람마다 굴림. 하루에 영지 전체에서 한 명까지
static func roll(t: TerritoryLogic, worked: Dictionary) -> void:
	if not started(t) or t.book.hurt_day == t.day:
		return
	for p: Dictionary in t.book.people:
		var b: Dictionary = t.by_uid(int(worked.get(int(p.id), 0)))
		if b.is_empty() or not at_risk(t, p, b) or t.rng.randf() >= t.rules.hurt_chance:
			continue
		hurt(t, p, b)
		return


static func hurt(t: TerritoryLogic, p: Dictionary, b: Dictionary) -> void:
	p.hurt_at = now(t)
	stop_treatment(p)
	t.book.hurt_day = t.day
	t.book.hurt_news.append({"id": int(p.id), "text": "%s %s에서 다쳤습니다. 너무 지쳐 있었습니다." % [BattleTypes.josa(String(p.name), "이", "가"), TerritoryLogic.building_data(String(b.id)).display_name]})


## 지금 다친 사람을 받는 치료소인가: 약초사가 근무 중
static func clinic_open(t: TerritoryLogic, b: Dictionary) -> bool:
	return String(b.get("id", "")) == "herb_hut" and t.is_on(b) and t.minute < t.work_end() and not t.wages.upkeep_short(b) and not t.book.seated(int(b.uid), "day").is_empty()


## 이 치료소의 부상 치료 시간 (분): 레벨 ÷ 약초사 솜씨 「지능」 배수
static func treat_minutes(t: TerritoryLogic, b: Dictionary) -> int:
	var table: Array[int] = t.rules.hurt_treat_minutes
	var speed: float = 1.0
	for p: Dictionary in t.book.seated(int(b.uid)):
		speed = maxf(speed, t.book.star_speed(p, String(ResidentBook.SKILL_FOR.herb_hut), b))
	return maxi(roundi(table[clampi(int(b.get("level", 1)), 1, table.size()) - 1] / speed), 1)


## 진료 자리에 들어감: 시간은 이때 정해지고, 뒤에 약초사가 바뀌어도 그대로
static func admit(t: TerritoryLogic, p: Dictionary, b: Dictionary) -> void:
	p.treat_until = now(t) + treat_minutes(t, b)
	p.treat_uid = int(b.uid)


## 치료소 창 한 줄: 「부상 치료 1시간 (약초사 지능 ★3)」
static func clinic_line(t: TerritoryLogic, b: Dictionary) -> String:
	var hands: Array[Dictionary] = t.book.seated(int(b.uid))
	if hands.is_empty():
		return "약초사가 없어 부상 치료를 쉽니다."
	var star: int = 0
	for p: Dictionary in hands:
		star = maxi(star, int((p.get("skills", {}) as Dictionary).get(String(ResidentBook.SKILL_FOR.herb_hut), 0)))
	var m: int = treat_minutes(t, b)
	var parts: PackedStringArray = []
	if m >= 60:
		parts.append("%d시간" % (m / 60))
	if m % 60 > 0:
		parts.append("%d분" % (m % 60))
	return "부상 치료 %s (약초사 지능 %s)" % [" ".join(parts), "★%d" % star if star > 0 else "없음"]


## 상태창의 하는 일 글
static func text(t: TerritoryLogic, p: Dictionary) -> String:
	if in_treatment(t, p):
		var left: int = int(p.treat_until) - now(t)
		return "다침 · 치료받는 중 (%d:%02d 남음)" % [left / 60, left % 60]
	match t.logistics.guest_stage(int(p.id)):
		"wait":
			return "다침 · 줄 서는 중"
		"go":
			return "다침 · 치료소로 가는 중" if t.logistics.to_clinic(int(p.id)) else "다침 · 밥 먹는 중"
		"eat":
			return "다침 · 밥 먹는 중"
	return "다침 · 집에서 쉼"
