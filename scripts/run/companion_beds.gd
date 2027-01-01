class_name CompanionBeds
extends RefCounted
## 다친 동료와 치료소 침대 (companion-roster.md 2장): HP%가 게임 시간 1시간마다 참. RunState가 하나 들고 있음 (run.beds).
## 침대에 눕힌 동료는 hunter의 duty가 "heal" · bed = 건물 uid · duty_was = 전에 하던 낮 일

const CLINIC: String = "herb_hut"
const DUTY: String = "heal"
## 0시 = 06:00. 저녁 6시까지의 시간
const DUSK_HOUR: int = 12

## 다친 동료: id → 지금 HP % (100이면 지움)
var hurt: Dictionary = {}
## 쓰러진 동료 (부상): id → 이 HP %가 되어야 다시 나감
var down: Dictionary = {}
## 오늘 밤 영지에 없던 동료 (밤 동안은 안 참): id → true
var out: Dictionary = {}
## 여기까지 셈한 때 (1일 06:00부터가 아니라 0일부터 센 시간). −1 = 아직
var clock: int = -1
## 하루를 닫을 때 (밤에 나가기 전) 넘어간 밤 시간. 아직 안 더했고 새벽에 영지에 남은 동료에게만 더함. −1 = 낮
var night: int = -1

var _run: WeakRef


func _init(run: RunState) -> void:
	_run = weakref(run)


func _r() -> RunState:
	return _run.get_ref() as RunState


# ── 지금 상태 ─────────────────────────────────────────

func is_hurt(id: String) -> bool:
	return hurt.has(id)


func is_down(id: String) -> bool:
	return down.has(id)


## 지금 HP % (안 다쳤으면 100)
func ratio(id: String) -> float:
	return float(hurt.get(id, 100.0))


func pct(id: String) -> int:
	return clampi(floori(ratio(id) + 0.001), 0, 100)


## 하루를 닫은 뒤 새벽이 오기 전인가 (출발 준비 · 밤)
func in_night() -> bool:
	return night >= 0 or (_r().departed and not _r().night_done)


## 이 HP로 싸움을 시작함
func start_hp(id: String, max_hp: int) -> int:
	return max_hp if not hurt.has(id) else clampi(floori(max_hp * ratio(id) / 100.0), 1, max_hp)


## 1시간에 차는 % (침대 · 특성까지)
func rate(id: String) -> float:
	var r: TerritoryRules = _r().territory_rules()
	var b: Dictionary = bed_of(id)
	var each: float = r.heal_rest if b.is_empty() else heal_of(int(b.get("level", 1)))
	return each * (r.heal_trait_mult if Array(_r().hunter(id).get("traits", [])).has("h_quick_heal") else 1.0)


## 그 레벨 침대가 1시간에 채우는 %
func heal_of(level: int) -> float:
	var table: PackedFloat32Array = _r().territory_rules().heal_bed
	return table[clampi(level, 1, table.size()) - 1]


## 가득 찰 때까지 남은 시간
func hours_left(id: String) -> int:
	return ceili((100.0 - ratio(id)) / maxf(rate(id), 0.01) - 0.001)


## 오늘 저녁 6시의 HP %. 이미 저녁이거나 밤이면 지금 값
func dusk_pct(id: String) -> int:
	var run: RunState = _r()
	if run.territory == null or in_night() or not hurt.has(id):
		return pct(id)
	return clampi(floori(ratio(id) + rate(id) * maxi(DUSK_HOUR - run.territory.minute / 60, 0) + 0.001), 0, 100)


## 「부상 40%」 · 「다침 62%」 (멀쩡하면 "")
func state_text(id: String) -> String:
	return "" if not hurt.has(id) else "%s %d%%" % ["부상" if is_down(id) else "다침", pct(id)]


## 「저녁 6시에 85%」 (저녁이면 "")
func dusk_text(id: String) -> String:
	var run: RunState = _r()
	if not hurt.has(id) or run.territory == null or in_night() or run.territory.minute >= DUSK_HOUR * 60:
		return ""
	var then: int = dusk_pct(id)
	return "저녁 6시에 %s" % ("가득" if then >= 100 else "%d%%" % then)


## 「다침 62% · 저녁 6시에 85%」
func full_text(id: String) -> String:
	var later: String = dusk_text(id)
	return state_text(id) + (" · " + later if later != "" else "")


# ── 침대 ──────────────────────────────────────────────

## 이 건물의 침대 수 (다 지은 치료소 · 병원만)
func beds_in(b: Dictionary) -> int:
	if String(b.get("id", "")) != CLINIC or int(b.get("days_left", 0)) > 0:
		return 0
	var table: PackedInt32Array = _r().territory_rules().clinic_beds
	return table[clampi(int(b.get("level", 1)), 1, table.size()) - 1]


## 이 건물 침대에 누운 동료들
func sleepers(uid: int) -> Array[String]:
	var list: Array[String] = []
	for h: Dictionary in _r().hunter_list:
		if String(h.get("duty", "")) == DUTY and int(h.get("bed", 0)) == uid:
			list.append(String(h.id))
	return list


## 이 동료가 누운 건물 ({} = 안 누움)
func bed_of(id: String) -> Dictionary:
	var h: Dictionary = _r().hunter(id)
	if String(h.get("duty", "")) != DUTY or _r().territory == null:
		return {}
	return _r().territory.by_uid(int(h.get("bed", 0)))


## 빈 침대가 있는 건물 가운데 레벨이 가장 높은 것 ({} = 없음)
func free_clinic() -> Dictionary:
	var best: Dictionary = {}
	if _r().territory == null:
		return best
	for b: Dictionary in _r().territory.buildings:
		if beds_in(b) > sleepers(int(b.uid)).size() and (best.is_empty() or int(b.get("level", 1)) > int(best.get("level", 1))):
			best = b
	return best


## 눕히지 못하는 이유 ("" = 됨). uid 0 = 아무 데나
func lie_block(id: String, uid: int = 0) -> String:
	var t: TerritoryLogic = _r().territory
	if t == null or not t.buildings.any(func(b: Dictionary) -> bool: return beds_in(b) > 0):
		return "치료소가 없음"
	if not hurt.has(id):
		return "다친 데가 없음"
	if out.has(id) or in_night():
		return "밤이 지나야 함"
	if uid != 0:
		return "" if beds_in(t.by_uid(uid)) > sleepers(uid).size() else "침대가 찼음"
	return "" if not free_clinic().is_empty() else "침대가 찼음"


## 침대에 눕힘. 못 하면 이유
func lie(id: String, uid: int = 0) -> String:
	sync()
	var why: String = lie_block(id, uid)
	if why != "":
		return why
	var h: Dictionary = _r().hunter(id)
	if String(h.get("duty", "rest")) != DUTY:
		h.duty_was = String(h.get("duty", "rest"))
	h.duty = DUTY
	h.bed = uid if uid != 0 else int(free_clinic().uid)
	_r().sync_duties()
	return ""


## 침대에서 일어남: 전에 하던 낮 일로 (자리가 찼으면 쉬기). 저녁에 일어나면 그날 일은 안 함
func rise(id: String) -> void:
	var run: RunState = _r()
	var h: Dictionary = run.hunter(id)
	if String(h.get("duty", "")) != DUTY:
		return
	var was: String = String(h.get("duty_was", "rest"))
	h.duty = was if was == "rest" or run.duty_count(was, id) < run.duty_seats(was) else "rest"
	h.bed = 0
	h.erase("duty_was")
	if run.territory != null and run.territory.minute >= DUSK_HOUR * 60:
		h.idle_today = true
	run.sync_duties()


# ── 다침 · 나음 ───────────────────────────────────────

## 밤에 쓰러짐: 0%에서 시작해 가득 차야 다시 나감. 영지 1단계는 30%에서 시작 · 50%부터 (초반 부상 완화)
func knock(id: String) -> void:
	var run: RunState = _r()
	var r: TerritoryRules = run.territory_rules()
	var early: bool = run.territory != null and run.territory.stage <= 1
	hurt[id] = float(r.down_start_early if early else 0)
	down[id] = _ready_at()


## 쓰러진 동료가 다시 나갈 수 있는 HP %
func _ready_at() -> int:
	return _r().territory_rules().down_ready_early if _r().territory != null and _r().territory.stage <= 1 else 100


## 밤에서 돌아옴: 싸운 동료는 남은 HP 그대로 (쓰러진 동료는 knock이 정한 값)
func come_home() -> void:
	var run: RunState = _r()
	for h: Dictionary in run.hunter_list:
		var id: String = String(h.id)
		if not run.hp.has(id):
			continue
		out[id] = true
		if down.has(id) or run.injured.has(id):
			continue
		var now: float = 100.0 * float(run.hp[id]) / maxf(run.unit_view(id).max_hp, 1.0)
		if now >= 100.0:
			hurt.erase(id)
		else:
			hurt[id] = maxf(now, 1.0)


## 밤에 나감: 나가는 동료는 침대를 비움. 밤 동안은 안 참
func leave() -> void:
	sync()
	out.clear()
	for id: String in _r().hunter_party_ids():
		if _r().hunter(id).is_empty():
			continue
		out[id] = true
		rise(id)


## 그 자리에서 다 나음
func heal(id: String) -> void:
	hurt.erase(id)
	down.erase(id)
	_r().injured.erase(id)
	rise(id)


## 푹 쉰 밤: 쓰러지지 않은 동료는 가득
func rest_all() -> void:
	for id: String in hurt.keys():
		if not down.has(id):
			heal(id)


## 떠난 동료 · 손님
func forget(id: String) -> void:
	hurt.erase(id)
	down.erase(id)
	out.erase(id)


## 지금 시각 (시간)
func now_hour() -> int:
	var t: TerritoryLogic = _r().territory
	return t.day * 24 + t.minute / 60 if t != null else -1


## 지난 시간만큼 채움. 다 나은 사람 문장
func sync() -> Array[String]:
	var lines: Array[String] = []
	var now: int = now_hour()
	if now < 0:
		return lines
	var hours: int = now - clock if clock >= 0 else 0
	clock = now
	return _fill(hours)


## 밤에 나가 있는 동료 빼고 이 시간만큼 채움
func _fill(hours: int) -> Array[String]:
	var lines: Array[String] = []
	if hours <= 0:
		return lines
	for id: String in hurt.keys():
		var h: Dictionary = _r().hunter(id)
		if h.is_empty():
			forget(id)
			continue
		if out.has(id):
			continue
		hurt[id] = minf(ratio(id) + rate(id) * hours, 100.0)
		if ratio(id) > 99.999:
			heal(id)
			lines.append("%s 다 나았습니다." % BuildUnlocks.josa(String(h.name), "이", "가"))
		elif down.has(id) and ratio(id) >= float(down[id]):
			down.erase(id)
			_r().injured.erase(id)
			lines.append("%s 상처를 싸매고 다시 나설 수 있습니다. (HP %d%%)" % [BuildUnlocks.josa(String(h.name), "이", "가"), pct(id)])
			_r().sync_duties()
	return lines


## 하루를 닫아 다음 날로 넘어간 바로 뒤 (먼저 sync()로 그 시각까지 채워 둠): 넘어간 밤 시간은 적어만 둠
func close_day() -> void:
	var now: int = now_hour()
	night = maxi(night, 0) + (now - clock if clock >= 0 and now >= 0 else 0)
	clock = now


## 새벽 (사냥에서 돌아옴 · 쉰 밤 · 성 앞 방어 뒤): 영지에 남았던 동료는 밤 시간만큼 차고, 돌아온 동료도 이제부터 참.
## rested = 쉰 밤. 다친 동료가 있고 빈 침대가 있으면 한 줄
func dawn(rested: bool = false) -> Array[String]:
	var lines: Array[String] = sync()
	lines.append_array(_fill(night))
	night = -1
	out.clear()
	if rested:
		rest_all()
	var names: PackedStringArray = []
	for h: Dictionary in _r().hunter_list:
		if hurt.has(String(h.id)) and bed_of(String(h.id)).is_empty():
			names.append(String(h.name))
	var clinic: Dictionary = free_clinic()
	if not names.is_empty() and not clinic.is_empty():
		lines.append("%s 다쳤습니다. %s에 빈 침대가 있습니다." % [BuildUnlocks.josa(" · ".join(names), "이", "가"), _r().territory.home_name(clinic)])
	return lines


# ── 저장 ──────────────────────────────────────────────

func to_dict() -> Dictionary:
	return {"hurt": hurt.duplicate(), "down": down.duplicate(), "out": out.keys(), "clock": clock, "night": night}


func load_dict(d: Dictionary) -> void:
	for id: String in d.get("hurt", {}):
		hurt[id] = float(d.hurt[id])
	for id: String in d.get("down", {}):
		down[id] = int(d.down[id])
	for id: Variant in d.get("out", []):
		out[String(id)] = true
	clock = int(d.get("clock", -1))
	night = int(d.get("night", -1))
	if _r().night_done:  # 옛 저장: 낮인데 「어젯밤 나간 동료」 표시가 남아 못 눕던 것
		out.clear()


## 침대가 없던 때의 저장: 「부상 n일」 → 0%부터 · 「다침」 → 적힌 시작 HP. 침대는 모두 빈 채
func load_old(d: Dictionary) -> void:
	for id: String in d.get("wounds", {}):
		hurt[id] = clampf(float(d.wounds[id]), 1.0, 99.0)
	for id: String in d.get("start_hp", {}):
		if not _r().hunter(id).is_empty():
			var now: float = 100.0 * float(d.start_hp[id]) / maxf(_r().unit_view(id).max_hp, 1.0)
			if now < 100.0:
				hurt[id] = maxf(now, 1.0)
	for id: String in d.get("injury_days", {}):
		hurt[id] = 0.0
		down[id] = _ready_at()
