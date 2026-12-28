extends SceneTree
## 1막을 새 게임부터 엔딩까지 실제 화면으로 이어서 가 보는 자동 플레이 (C-224). 중간에 막히거나 튕기면 실패 (종료 코드 1).
## 전투는 「AI 자동전투」(개발용)로 끝내고, 영지는 규칙 함수로 짓고 앉힌다. 난이도를 재는 것이 아니라 「끝까지 이어지는가」만 본다.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 30 --path . --script res://tests/play_act1.gd -- reload=1 boost=8
##   seed=1     무작위 씨앗
##   reload=1   전투 · 보상 · 엔딩 화면이 바뀔 때마다 껐다 켜고 「이어하기」
##   boost=8    영주 · 동료 레벨을 「날짜 + 8」까지 올리고 HP · 금화 · 의심 · 동료 · 거점 열기를 도움 (0 = 도움 없음)
##   story=1   새 이야기 (서약 · 남작, C-228 · C-260)로
##   days=30    이 날을 넘기면 멈춤
## 주의: user:// 의 저장 파일을 새로 만든다. 5분쯤 걸림.

const BUILD_ORDER: Array[Array] = [["hovel", 1], ["storehouse", 1], ["lumber_yard", 1], ["canteen", 1], ["hunters_guild", 1], ["farm", 1], ["quarry", 1], ["smithy", 1],
	["forager_hut", 1], ["tax_office", 1], ["sawmill", 1], ["farm", 2], ["hospital", 1], ["storehouse", 2]]
const SEAT_ORDER: Array[String] = ["canteen", "farm", "forager_hut", "lumber_yard", "quarry", "tax_office", "smithy"]
## 도울 때 7일부터 함께하는 동료
const HELP_COMPANIONS: Array[String] = ["h_brann", "h_sera", "h_elin"]
## 밤 지도에서 자동으로 고르지 않는 것 (charm · force · raid = 마을 약탈: 적대가 되어 그 마을 포탈이 안 열림)
const SKIP_OPTIONS: Array[String] = ["pass", "leave", "locked", "surrender", "instant", "side_leave", "end_night", "base_buy", "charm", "force", "raid"]

var gs: Node
var seed_value: int = 1
var reload: bool = false
var max_day: int = 30
var boost: int = 0
var story: bool = false

var _stuck: String = ""
var _tried: Dictionary = {}
var _fights: Dictionary = {}
var _night_steps: int = 0
var _said_day: int = -1
var _reloads: int = 0


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		var value: int = int(arg.get_slice("=", 1))
		match arg.get_slice("=", 0):
			"seed": seed_value = value
			"reload": reload = value == 1
			"days": max_day = value
			"boost": boost = value
			"story": story = value == 1
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _place() -> String:
	return current_scene.scene_file_path.get_file().get_basename() if current_scene != null else ""


func _stop(why: String) -> void:
	if _stuck == "":
		_stuck = why
		print("!! %s\n   화면: %s" % [why, str(_texts(current_scene, [])).right(700)])


## 화면에 보이는 글 (막혔을 때 보고용)
func _texts(node: Node, out: Array[String]) -> Array[String]:
	if node is Button and (node as Button).is_visible_in_tree():
		out.append("[%s]%s" % [(node as Button).text, "x" if (node as Button).disabled else ""])
	elif node is Label and (node as Label).is_visible_in_tree():
		out.append((node as Label).text)
	if node != null:
		for child in node.get_children():
			_texts(child, out)
	return out


func _buttons(node: Node) -> Array[Button]:
	var list: Array[Button] = []
	for b: Button in node.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and not b.disabled and not b.is_queued_for_deletion():
			list.append(b)
	return list


func _press_first(node: Node, avoid: Array[String] = []) -> bool:
	for b: Button in _buttons(node):
		if not avoid.any(func(word: String) -> bool: return b.text.contains(word) or String(b.name) == word):
			b.pressed.emit()
			return true
	return false


# ── 껐다 켜기 ─────────────────────────────────────────

## 게임을 껐다 켜서 이어하기. 화면 · 날 · 밤 지도 진행이 그대로인지 봄
func _restart() -> void:
	var place: String = _place()
	var day: int = gs.run.current_day()
	var flags: int = gs.run.field_flags.size() if gs.night_map == null else gs.night_map.flags.size()
	var gold: int = gs.run.territory.gold
	gs.end_run()
	if not gs.load_run():
		_stop("불러오기 실패 (%d일, %s)" % [day, place])
		return
	_reloads += 1
	change_scene_to_file(gs.run_scene())
	await _frames(6)
	var flags_now: int = gs.run.field_flags.size() if gs.night_map == null else gs.night_map.flags.size()
	if _place() != place or gs.run.current_day() != day or flags_now < flags or gs.run.territory.gold != gold:
		_stop("이어하기가 다름: %s %d일 깃발 %d 금화 %d → %s %d일 깃발 %d 금화 %d" % [place, day, flags, gold, _place(), gs.run.current_day(), flags_now, gs.run.territory.gold])


# ── 창 넘기기 ─────────────────────────────────────────

func _clear_windows(scene: Node) -> void:
	for i in 60:
		if not is_instance_valid(scene) or current_scene != scene:
			return
		if gs.guide_busy():
			for d in root.find_children("*", "", true, false):
				if d is SebasDialog and not d._done:
					d._finish("")
			await _frames(2)
		elif ConfirmBox.is_open():
			if not _press_confirm(i % 7 != 6):
				ConfirmBox.close_any()
			await _frames(2)
		elif not scene.has_method("_window_open") or not await _close_territory_window(scene):
			return
	_stop("창이 안 닫힘")


func _press_confirm(yes: bool) -> bool:
	for box in root.find_children("*", "", true, false):
		if box is ConfirmBox and not box.is_queued_for_deletion() and yes and is_instance_valid(box.yes_button) and not box.yes_button.disabled:
			box.close(true)
			return true
	return false


## 영지에 떠 있는 창 하나를 답하고 넘김. 떠 있는 것이 없으면 false
func _close_territory_window(scene: Node) -> bool:
	if is_instance_valid(scene._cutscene):
		scene._cutscene.skip()
	elif is_instance_valid(scene._map_scene):
		_answer_map_scene(scene._map_scene)
	elif is_instance_valid(scene._talk):
		if scene._talk is SebasDialog:
			scene._talk._finish("")
		elif not _press_first(scene._talk, ["건너뛰기"]) and scene._talk.has_method("skip"):
			scene._talk.skip()
	elif scene._report_box.visible:
		var debt: Button = scene._report_box.find_child("LedgerDebt", true, false)
		var go: Button = scene._ledger_ui._go if is_instance_valid(scene._ledger_ui._go) else null
		if go != null and go.disabled and debt != null:
			debt.pressed.emit()
		elif not scene._ledger_ui.accept() and not _press_first(scene._report_panel, ["거절", "나가", "그만"]):
			_press_first(scene._report_panel)
	elif scene._portal_box.visible:
		var store: Logistics = gs.run.territory.logistics
		if store.overflowing():
			for row: Dictionary in store.overflow_rows():
				store.discard(String(row.res), int(row.over))
			scene._show_overflow()
			await _frames(2)
		_press_first(scene._portal_box, ["−", "버리기", "팔기"])
	elif scene._windows_up():
		var escape := InputEventAction.new()
		escape.action = "ui_cancel"
		escape.pressed = true
		for layer in scene.get_children():
			if layer is CanvasLayer and layer.layer >= 15:
				_press_first(layer, ["Skip"])
		root.push_input(escape)
	else:
		return false
	await _frames(3)
	return true


## 지도 위 연출 (감찰 등): 고르기면 첫 답, 이름 창이면 [이 이름으로]
func _answer_map_scene(cut: MapCutscene) -> void:
	if not is_instance_valid(cut._box):
		cut.skip()
		return
	var list: Array[Button] = _buttons(cut._box)
	if list.is_empty():
		return
	var pick: Button = list[0]
	for b: Button in list:
		if b.text == "이 이름으로":
			pick = b
	pick.pressed.emit()


# ── 낮 ────────────────────────────────────────────────

func _day() -> void:
	var scene: Node = current_scene
	var run: RunState = gs.run
	var t: TerritoryLogic = run.territory
	await _frames(3)
	if not is_instance_valid(scene) or current_scene != scene:
		return
	await _clear_windows(scene)
	if current_scene != scene or _stuck != "":
		return
	_manage(t)
	if t.audit.days_left() in [0, 1] and t.audit.tax_due() > 0:
		t.audit.pay_tax()
	_ready_party(run)
	if _said_day != t.day:
		_said_day = t.day
		print("%d일 낮 · 영주 Lv%d · 동료 %d · 피 %d 금화 %d 음식 %d · 영지민 %d/%d · 의심 %d · 서장 %s · 거점 · 흔적 %s" % [t.day, _lord_level(), run.hunter_list.size(),
			t.blood, t.gold, t.food, t.residents, t.housing(), t.suspicion, "중" if run.opening.active() else "끝",
			run.field_flags.keys().filter(func(k: String) -> bool: return k.get_slice(":", 0) in ["base_open", "gate"] or k.begins_with("clue:east"))])
	for i in 1500:
		if not is_instance_valid(scene) or current_scene != scene or _stuck != "":
			return
		scene._speed = 40
		if scene._leaving:
			await _frames(4)
			continue
		if scene._window_open() or gs.guide_busy() or scene._windows_up():
			await _clear_windows(scene)
			continue
		if scene._minute < 1070:  # 한 시간씩 (낮 사건은 그대로 뜸)
			scene._minute = minf(scene._minute + 60, 1070)
			scene._run_hours()
			_manage(t)
		await _frames(4)
		if is_instance_valid(scene) and current_scene == scene and not scene._leaving and scene.gate_lit():
			scene._portal_go()
			await _frames(4)
	_stop("낮이 안 끝남 (%d일 %d분)" % [t.day, t.minute])


## 면접 · 건설 · 자리 · 승급 · 서장 장비와 칙령
func _manage(t: TerritoryLogic) -> void:
	for i in 40:
		if t.gate.open_today().is_empty():
			break
		var a: Dictionary = t.gate.open_today()[0]
		if int(a.get("fee", 0)) <= t.gold and (t.day <= 3 or t.residents < t.housing() + 2):
			t.gate.accept(0, t.gate.default_home(a))
		else:
			t.gate.reject(0)
	t.gate.take_joined()
	for b: Dictionary in t.buildings:
		if t.logistics.is_craft(b) and not t.logistics.is_keep(b) and t.logistics.craft(b).mode == "count" and int(t.logistics.craft(b).goal) == 0:
			t.logistics.set_craft_loop(b, true)
	_gather(t, "stone", "R")
	_gather(t, "wood", "F")
	if t.research.current == "":
		for id: String in ResearchLogic.order():
			if (id == "farming" or gs.run.opening.is_done("p_farm")) and t.research.start(t, id):
				break
	if t.housing() <= t.residents:
		_build(t, "hovel")
	for want: Array in BUILD_ORDER:
		if t.buildings.filter(func(b: Dictionary) -> bool: return b.id == want[0] and String(b.get("ruin", "")) == "").size() < int(want[1]):
			_build(t, String(want[0]))
	while t.book.builders().size() < 2 and t.book.add_builder():
		pass
	var seats: Array = t.buildings.filter(func(b: Dictionary) -> bool: return b.id != "carpenter")
	seats.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _seat_rank(a.id) < _seat_rank(b.id))
	for b: Dictionary in seats:
		while t.book.free_seats(b) > 0 and t.book.seat_best(b):
			pass
	t.book.assign_jobs()
	if t.stage_up_block_reason() == "":
		t.stage_up()
	var run: RunState = gs.run
	_build(t, "portal")  # 새 이야기 (C-320): 포탈이 있어야 거점에서 출발
	for data: ExclusiveData in run.gear_rack.exclusive_list():  # 서장 「송곳니 목걸이」와 동료 전용 아이템 (C-264)
		run.gear_rack.craft_exclusive(data)
	if run.opening.active():
		for g: Dictionary in run.gear_rack.gear:
			if String(g.id) == "ashen_fang_tooth" and run.gear_rack.gear_wearer(int(g.uid)) == "":
				run.gear_rack.equip("lord", int(g.uid))
		if run.spoils.edicts.all(func(e: String) -> bool: return e == ""):
			for entry: String in run.spoils.edict_set.drawer.duplicate():
				if run.spoils.equip_edict(entry):
					break


func _seat_rank(id: String) -> int:
	return SEAT_ORDER.find(id) if SEAT_ORDER.has(id) else 99


func _ring(r: int) -> Array[Vector2i]:
	var list: Array[Vector2i] = []
	for y in range(-r, r + 1):
		for x in range(-r, r + 1):
			if maxi(absi(x), absi(y)) == r:
				list.append(Vector2i(x, y))
	return list


func _gather(t: TerritoryLogic, res: String, ground: String) -> void:
	var c := Vector2i(t.castle_center())
	var left: int = 6  # C-234: 한 번에 나무 · 돌 하나 (4) → 12 → 6
	for r in range(1, 40):
		for at: Vector2i in _ring(r):
			if left <= 0 or t.amount_of(res) >= 30:
				return
			if t.ground(c + at) == ground:
				t.clear_cell_now(c + at)
				left -= 1


## 성에서 가까운 빈자리에, 둘레 한 칸을 비워 두고 지음
func _build(t: TerritoryLogic, id: String) -> bool:
	var data: BuildingData = TerritoryLogic.building_data(id)
	if data == null or not t.can_pay(data.cost()):
		return false
	var c := Vector2i(t.castle_center())
	for r in range(4, 40):
		for at: Vector2i in _ring(r):
			if posmod(at.x, 3) == 0 and posmod(at.y, 3) == 0 and t.place_block_reason(id, c + at) == "" and _has_margin(t, data.size, c + at):
				return t.place(id, c + at)
	return false


func _has_margin(t: TerritoryLogic, size: Vector2i, cell: Vector2i) -> bool:
	for y in range(-1, size.y + 1):
		for x in range(-1, size.x + 1):
			if not t.building_at(cell + Vector2i(x, y)).is_empty():
				return false
	return true


func _lord_level() -> int:
	return int(gs.run.levels.get("lord", 1))


## 출전 위치 · 파티 · 지닌 피. boost면 레벨 · 동료 · 금화 · 의심을 도움
func _ready_party(run: RunState) -> void:
	var f: Dictionary = run.field_flags
	var deploy: String = "castle"
	if f.has("base_open:e_t20"):
		deploy = "e_t20"
	elif f.has("base_open:e_t14") and f.has("clue:east:1"):
		deploy = "e_t14"
	elif f.has("base_open:e_t7"):
		deploy = "e_t7"
	run.set_deploy(deploy)
	if boost > 0:
		run.territory.suspicion = mini(run.territory.suspicion, 40)
		run.territory.gold = maxi(run.territory.gold, 300)
	if boost > 0 and not run.opening.active():
		if run.territory_day() >= 7:
			for named: String in HELP_COMPANIONS:
				if not run.hunter_list.any(func(h: Dictionary) -> bool: return String(h.get("named", "")) == named):
					var data: Variant = RescueLog.rescue_data(named)
					run.add_hunter(2, data.job, data.display_name, named)
			for b: Dictionary in run.territory.buildings:
				if b.id == "hunters_guild":
					b.level = 3
			run.sync_companions_to_territory()
		for id: String in run.roster():
			run.levels[id] = maxi(int(run.levels.get(id, 1)), mini(run.territory_day() + boost, 12))
	run.fill_party_slots()
	run.set_carry_pick(10)


# ── 밤 ────────────────────────────────────────────────

func _night() -> void:
	var scene: Node = current_scene
	var run: RunState = gs.run
	await _frames(3)
	if not is_instance_valid(scene) or current_scene != scene:
		return
	await _clear_windows(scene)
	if current_scene != scene or _stuck != "":
		return
	var night: NightMapLogic = gs.night_map
	if night == null or scene._leaving:
		await _frames(20)
		return
	var story: Node = scene.find_child("NightStory", true, false)
	if story != null:
		story.skip()
		await _frames(3)
		return
	for shop: Variant in [scene._cart_screen, scene._village_screen]:
		if is_instance_valid(shop):
			shop.get_parent().queue_free()
			await _frames(3)
			return
	_night_steps += 1
	if _night_steps > 200:
		_stop("밤이 안 끝남 (%d일, %s)" % [night.day, night.site])
		return
	if night.is_waiting_battle():
		await _frames(10)
		return
	if scene._instant_open:
		_press_first(scene._pin_box)
		await _frames(3)
		return
	if boost > 0 and not run.opening.active():
		run.hp.clear()  # 가득
		if night.site_role(night.site) == "base" and not night.flags.has("base_open:" + night.site) and night.site != "e_t20":
			night._open_base(night.site)  # 마을 일은 건너뜀
	if await _act_here(scene, night):
		return
	var to: String = _next_goal(night)
	var step: String = _step_to(night, to) if to != "" else ""
	if step != "" and (night.move_block_reason(step) != "" or night.minutes + night.step_minutes(step) + 75 + night.home_from(night.site) > night.night_length):
		step = ""
	if step != "":
		night.move_to(step)
		scene._after_action()
		await _frames(3)
		return
	if night.go_home() == "" and not night.returned:
		_stop("귀환이 안 됨 (%d일, %s)" % [night.day, night.site])
		return
	scene._after_action()
	await _frames(45)


## 지금 자리에서 할 수 있는 일 하나 (자리마다 두 번까지). 했으면 true
func _act_here(scene: Node, night: NightMapLogic) -> bool:
	var in_finale: bool = night.finale_fighting()
	var hurt: bool = gs.run.lord_hp_ratio() < 0.35
	for option: Dictionary in night.site_work.pin_options():
		var id: String = String(option.id)
		var key: String = "%d:%s:%s" % [night.day, night.site, id]
		if not bool(option.enabled) or SKIP_OPTIONS.has(id) or (id == "finale" and _lord_level() < 10):
			continue
		if not in_finale and (int(_tried.get(key, 0)) >= 2 or (id == "fight" and (hurt or int(night.pin_here().get("index", 0)) > 0))):
			continue
		_tried[key] = int(_tried.get(key, 0)) + 1
		if id == "finale":
			print("%d일 밤 · 결전 시작 (Lv%d)" % [night.day, _lord_level()])
		scene._act(id)
		await _frames(4)
		if is_instance_valid(scene) and current_scene == scene:
			await _clear_windows(scene)
		return true
	_tried["%d:%s" % [night.day, night.site]] = 1
	return false


## 서장은 서쪽 다섯 자리, 그 뒤는 동쪽: 거점 7 → 14 → 흔적 셋 → 문지기 → 남작. 할 것이 없으면 가까운 싸움
func _next_goal(night: NightMapLogic) -> String:
	var f: Dictionary = night.flags
	if gs.run.opening.west_phase():
		var west: Dictionary = {"w_t1": ["opening:p_wolves", "clue:west_tutorial:1"], "w_t2": ["clue:west_tutorial:1"], "w_t3": ["clue:west_tutorial:2"], "w_t4": ["clue:west_tutorial:3"], "w_t5": []}
		for at: String in west:
			if at != night.site and not f.has("slain:" + at) and not (west[at] as Array).any(func(flag: String) -> bool: return f.has(flag)):
				return at
		return ""
	if gs.run.lord_hp_ratio() < 0.35:
		return ""
	var lv: int = _lord_level()
	var goals: Array[Array] = []
	if night.gate_cleared("east"):
		goals.append([night.map.sites_by_role("core", "east")[0], 10])
	elif night.clue_count("east") >= 3:
		goals.append([night.map.sites_by_role("gate", "east")[0], 9])
	for base: Array in [["e_t7", 4], ["e_t14", 7]]:
		if not f.has("base_open:" + String(base[0])):
			goals.append(base)
	for i in [1, 2, 3]:
		if not f.has("clue:east:%d" % i):
			goals.append([night.map.sites_by_role("clue%d" % i, "east")[0], 2 + i * 2])
	for goal: Array in goals:
		if lv >= int(goal[1]) and String(goal[0]) != night.site:
			return String(goal[0])
	return _nearest_hunt(night)


func _nearest_hunt(night: NightMapLogic) -> String:
	var best: String = ""
	var best_cost: int = 1 << 30
	for id: String in night.pins:
		var pin: Dictionary = night.pins[id]
		if id == night.site or not night.is_battle_pin(pin) or String(pin.kind) in ["boss", "core"] or int(pin.get("index", 0)) > 0 \
				or _tried.has("%d:%s" % [night.day, id]) or night.fight.pin_level(pin) > _lord_level() + 1:
			continue
		var cost: int = _path(night, id).size() * 10 - night.fight.pin_level(pin) * 4
		if cost < best_cost and _path(night, id).size() > 1:
			best_cost = cost
			best = id
	return best


func _step_to(night: NightMapLogic, to: String) -> String:
	var path: Array[String] = _path(night, to)
	return path[1] if path.size() > 1 else ""


## 길을 따라 칸 수가 가장 적은 길 [지금 자리 … to]. 안 잡은 문지기는 지나가지 않음
func _path(night: NightMapLogic, to: String) -> Array[String]:
	var links: Dictionary = {}
	for road: Dictionary in night.map.roads:
		links.get_or_add(String(road.a), []).append(String(road.b))
		links.get_or_add(String(road.b), []).append(String(road.a))
	var from: Dictionary = {night.site: ""}
	var queue: Array[String] = [night.site]
	while not queue.is_empty() and not from.has(to):
		var at: String = queue.pop_front()
		for next: String in links.get(at, []):
			if not from.has(next) and (next == to or night.site_role(next) != "gate" or night.gate_cleared(night.site_realm(next))):
				from[next] = at
				queue.append(next)
	var path: Array[String] = []
	var step: String = to if from.has(to) else ""
	while step != "":
		path.push_front(step)
		step = from[step]
	return path


# ── 전투 · 보상 ───────────────────────────────────────

func _battle() -> void:
	var scene: Node = current_scene
	await _frames(3)
	if not is_instance_valid(scene) or current_scene != scene:
		return
	await _clear_windows(scene)
	if scene.find_child("ResultTitle", true, false) == null:
		scene._ai_finish()
	await _frames(4)
	var title: Label = scene.find_child("ResultTitle", true, false)
	var ok: Button = scene.find_child("ResultOk", true, false)
	if title == null or ok == null:
		_stop("전투 결과 창이 안 뜸")
		return
	var kind: String = scene.encounter.dark_kind
	var counts: Dictionary = _fights.get_or_add(kind, {})
	counts[title.text] = int(counts.get(title.text, 0)) + 1
	if kind != "night":
		print("  전투 (%s) %s → %s" % [kind, scene.encounter.title, title.text])
	ok.pressed.emit()
	await _frames(6)


func _reward() -> void:
	var scene: Node = current_scene
	await _frames(2)
	if not is_instance_valid(scene) or current_scene != scene:
		return
	await _clear_windows(scene)
	for b: Button in _buttons(scene):
		if b.text == "모두 뒤집기":
			b.pressed.emit()
			await _frames(60)
			return
	if not _press_first(scene, ["Reroll", "Skip", "메뉴"]):
		_press_first(scene, ["Reroll", "메뉴"])
	await _frames(3)


# ── 이어 가기 ─────────────────────────────────────────

## 끝에 닿으면 끝까지 넘기고 타이틀로
func _ending() -> void:
	print("★ 엔딩: %s (%d일, Lv%d)" % [gs.run.act_over, gs.run.current_day(), _lord_level()])
	for i in 30:
		if _place() != "ending":
			return
		_press_first(current_scene)
		await _frames(3)
	_stop("엔딩이 안 넘어감")


## 밤 전투를 마치고 지도로 돌아옴 (쫓겨 돌아왔거나 결전이 끝났으면 바로 귀환이라 뺌)
func _back_on_map(place: String, last: String) -> bool:
	return place == "night_map" and last == "dark_battle" and gs.night_map != null and not gs.night_map.returned


func _run() -> void:
	await process_frame
	seed(seed_value)
	gs = root.get_node("GameState")
	root.size = Vector2i(1152, 648)
	DepartureFx.skip_all = true
	OpeningCutscene.skip_next = true
	if story:
		gs.start_new_run()
	else:
		gs.start_new_run()
	gs.run.rng.seed = seed_value
	gs.run.territory.rng.seed = seed_value
	gs.run.territory.guide_on = false
	change_scene_to_file(gs.run_scene())
	await _frames(5)
	var last: String = ""
	var over: String = ""
	var same: int = 0
	while _stuck == "":
		var place: String = _place()
		same = same + 1 if place == last else 0
		if same > 600:
			_stop("같은 화면에서 못 나감 (%s)" % place)
			break
		if gs.run != null and gs.run.current_day() > max_day:
			_stop("%d일이 지나도 1막이 안 끝남" % max_day)
			break
		if place != last and place != "night_map":
			_night_steps = 0
		if reload and place != last and (place in ["reward", "ending"] or (place == "territory" and last == "reward") or _back_on_map(place, last)):
			await _frames(3)
			if place == _place() and (place != "ending" or gs.run.act_over.begins_with("won")):
				await _restart()
		last = place
		match place:
			"territory": await _day()
			"night_map": await _night()
			"dark_battle": await _battle()
			"reward": await _reward()
			"dusk":
				if gs.run.defense.hunters_due():
					current_scene._defend()
				else:
					current_scene._depart()
				await _frames(5)
			"ending":
				over = gs.run.act_over
				await _ending()
				break
			"title": _stop("타이틀로 튕김")
			_: await _frames(5)
	print("전투: %s · 껐다 켠 횟수 %d" % [_fights, _reloads])
	var won: bool = over == "won:east" and _stuck == ""
	print("결과: %s" % ("통과 — 새 게임부터 결전 승리 엔딩까지" if won else ("엔딩 「%s」 (막힘 없음)" % over if _stuck == "" else "실패 — " + _stuck)))
	quit(1 if _stuck != "" else 0)
