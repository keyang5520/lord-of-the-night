extends SceneTree
## 1막을 새 게임부터 엔딩까지 실제 화면으로 이어서 가 보는 자동 플레이 (C-224). 중간에 막히거나 튕기면 실패 (종료 코드 1).
## 전투는 「AI 자동전투」(개발용)로 끝내고, 영지는 규칙 함수로 짓고 앉힌다. 난이도를 재는 것이 아니라 「끝까지 이어지는가」만 본다.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 30 --path . --script res://tests/play_act1.gd -- reload=1 boost=8
##   seed=1     무작위 씨앗
##   reload=1   전투 · 보상 · 엔딩 화면이 바뀔 때마다 껐다 켜고 「이어하기」
##   boost=8    영주 · 동료 레벨을 「날짜 + 8」까지 올리고 HP · 금화 · 의심 · 동료 · 거점 열기를 도움 (0 = 도움 없음, 사람처럼)
##   bold=1     대담하게: 심부름은 공격 쪽, 나그네를 마심 (0 = 조심하게)
##   path=love | fear  찾아온 사람 · 피난민에게 자애 (기본) 또는 공포로 답함
##   load=<파일>  그 저장 파일에서 이어서
##   days=30    이 날을 넘기면 멈춤
## 날마다 새벽에 한 줄 (■): 의심 · 피 · 금화 · 인구 · 레벨 · 남작군 깃발. 저장은 테스트 폴더에. 5분쯤 걸림.

const BUILD_ORDER: Array[Array] = [["lumber_yard", 1], ["hovel", 3], ["canteen", 1], ["storehouse", 1], ["hovel", 5], ["farm", 1], ["herb_hut", 1], ["hunters_guild", 1], ["smithy", 1], ["forager_hut", 1], ["hovel", 8], ["shop", 1],
	["sawmill", 1], ["tax_office", 1], ["quarry", 1], ["brick_kiln", 1], ["farm", 2], ["hovel", 12], ["hunting_lodge", 1], ["hovel", 16]]
## 앞에서부터 한 명씩 (벌목장만 둘). 뒤 칸 사람을 빼서라도 앞 칸을 채움
## 먼저 시키는 연구 (나머지는 나무 순서)
const STUDY_FIRST: Array[String] = ["farming", "bellows", "woodwork", "home_expand_1", "kiln", "blood_jar", "blood_altar", "blood_altar_2", "care", "healing_prayer"]
const SEAT_ORDER: Array[String] = ["canteen", "farm", "lumber_yard", "herb_hut", "forager_hut", "smithy", "quarry", "tax_office", "sawmill", "brick_kiln"]
## 도울 때 7일부터 함께하는 동료
const HELP_COMPANIONS: Array[String] = ["h_brann", "h_sera", "h_elin"]
## 밤 지도에서 자동으로 고르지 않는 것 (charm · force · raid = 마을 약탈: 적대가 되어 그 마을 포탈이 안 열림)
const SKIP_OPTIONS: Array[String] = ["pass", "leave", "locked", "surrender", "instant", "side_leave", "end_night", "base_buy", "charm", "force", "raid"]

var gs: Node
var seed_value: int = 1
var reload: bool = false
var max_day: int = 30
var boost: int = 0
var bold: bool = false
var from_save: String = ""
var fear: bool = false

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
			"path": fear = arg.ends_with("fear")
			"load": from_save = arg.get_slice("=", 1)
			"bold": bold = value == 1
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
	for i in 240:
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
		elif not scene.has_method("window_open") or not await _close_territory_window(scene):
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
	if scene.cutscene is BaronPrepPanel:  # 10일 준비: 살 수 있으면 금고 (피) · 첫 동료의 부탁
		for want: String in ["PrepGold_blood", "PrepGold_bribe"]:
			var gold: Button = scene.cutscene.find_child(want, true, false) as Button
			if gold != null and not gold.disabled:
				gold.pressed.emit()
				await _frames(2)
				break
		var bonds: Array[Button] = _buttons(scene.cutscene).filter(func(b: Button) -> bool: return String(b.name).begins_with("Prep_bond_"))
		if not bonds.is_empty():
			bonds[0].pressed.emit()
			await _frames(2)
		(scene.cutscene.find_child("PrepLater", true, false) as Button).pressed.emit()
	elif is_instance_valid(scene.cutscene):
		scene.cutscene.skip()
	elif is_instance_valid(scene.map_scene):
		_answer_map_scene(scene.map_scene)
	elif is_instance_valid(scene.talk):
		if scene.talk is SebasDialog:
			scene.talk._finish("")
		elif not _press_first(scene.talk, ["건너뛰기"]) and scene.talk.has_method("skip"):
			scene.talk.skip()
	elif scene.report_box.visible:
		var debt: Button = scene.report_box.find_child("LedgerDebt", true, false)
		var go: Button = scene.ledger_ui._go if is_instance_valid(scene.ledger_ui._go) else null
		if debt != null and (go == null or go.disabled):  # 돈이 모자란 날엔 「하루 시작」이 없음
			debt.pressed.emit()
		elif not scene.ledger_ui.accept() and not _press_first(scene.report_panel, ["거절", "나가", "그만"]):
			_press_first(scene.report_panel)
	elif scene.portal_box.visible:
		var store: Logistics = gs.run.territory.logistics
		if store.overflowing():
			for row: Dictionary in store.overflow_rows():
				store.discard(String(row.res), int(row.over))
			scene.show_overflow()
			await _frames(2)
		_press_first(scene.portal_box, ["−", "버리기", "팔기"])
	elif scene.windows_up():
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
	if list.is_empty():  # 물음이 찍히는 중 (답은 그 뒤에 나옴)
		cut._advance_say()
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
	_ready_party(run)
	if _said_day != t.day:
		_said_day = t.day
		print("%d일 낮 · 영주 Lv%d · 동료 %d · 피 %d 금화 %d 음식 %d · 영지민 %d/%d · 의심 %d · 서장 %s · 거점 · 흔적 %s" % [t.day, _lord_level(), run.hunter_list.size(),
			t.blood, t.gold, t.food, t.residents, t.housing(), t.suspicion, "중" if run.opening.active() else "끝",
			run.field_flags.keys().filter(func(k: String) -> bool: return k.get_slice(":", 0) in ["base_open", "gate"] or k.begins_with("clue:east"))])
	for i in 1500:
		if not is_instance_valid(scene) or current_scene != scene or _stuck != "":
			return
		scene.day_speed = 40
		if scene.leaving:
			await _frames(4)
			continue
		if scene.window_open() or gs.guide_busy() or scene.windows_up():
			await _clear_windows(scene)
			continue
		if scene.minute < 1070:  # 한 시간씩 (낮 사건은 그대로 뜸)
			scene.minute = minf(scene.minute + 60, 1070)
			scene._run_hours()
			_manage(t)
		await _frames(4)
		if is_instance_valid(scene) and current_scene == scene and not scene.leaving and scene.departure_shown():  # 감찰 · 식사 같은 18:00 순서가 다 끝난 뒤
			PortalSide.portal_go(scene)
			await _frames(4)
	_stop("낮이 안 끝남 (%d일 %d분)" % [t.day, t.minute])


var _dawn_day: int = -1
var _night_fights: int = 0


func _dawn_line(t: TerritoryLogic) -> void:
	if _dawn_day == t.day:
		return
	_dawn_day = t.day
	var run: RunState = gs.run
	if _night_fights > 0 or t.day > 1:
		print("      어젯밤 전투 %d · 경험 %d" % [_night_fights, run.night_exp])
	_night_fights = 0
	print("■ %d일 저울 %+d(%s) 의심 %d(%s) 피 %d 금 %d 음식 %d 인구 %d/%d 문잠금 %d 단계 %d | Lv %d 동료 %d | 서장 %s | 승급 %s | 믿음 %d 등급 %s | %s" % [t.day, t.rule_scale, t.secret.scale_name(), t.suspicion, t.secret.stage_name(), t.blood, t.gold, t.food, t.book.people.size(), t.housing(),
		t.secret.shut_count(), t.stage, _lord_level(), run.hunter_list.size(), run.opening.current(false).get("id", "끝"), BuildingLevels.stage_up_block_reason(t), LieThread.trust(run), t.audit.result.get("grade", "-"), run.baron_front.baron_text()])
	print("      연구 %s%s · 벽돌 %d · 판자 %d · 가마 %d · 힘줄 %d 쪽지 %d 돌 %d" % [", ".join(PackedStringArray(t.research.done.keys())), " (하는 중 %s)" % t.research.current if t.research.current != "" else "", t.amount_of("brick"), t.amount_of("plank"), t.count_built("brick_kiln"), t.amount_of("beast_sinew"), t.amount_of("ledger_scrap"), t.amount_of("stone")])
	for line: String in run.last_report:
		if line.contains(" → ") and (line.begins_with("의심 ") or line.begins_with("소문 ")):
			print("      " + line)


## 피와 금화를 씀: 할 수 있으면 각성 · 상점의 되풀이 상품 (피 → 깃발 → 용병). 결전 전날부터는 용병 먼저
func _spend(run: RunState, t: TerritoryLogic) -> void:
	if t.suspicion >= t.rules.hunters_warn and t.secret.tithe_block_reason() == "":  # 세바스가 경고하면 헌금
		print("  ✝ %d일 %s" % [t.day, t.secret.pay_tithe()])
	if run.awaken_block_reason() == "" and run.awaken_cost() > 0 and t.blood - run.awaken_cost() >= t.lord_meal() + 2 + (0 if t.stage >= 2 else int(BuildingLevels.stage_up_cost(t).get("blood", 0))):
		print("  ◆ %d일 %s" % [t.day, run.awaken()])
	if t.shop.is_open():
		for id: String in (["deal_hired", "deal_blood", "deal_flag"] if run.field_flags.has("gate:east") or t.day >= 11 else ["deal_blood", "deal_flag", "deal_hired"]):
			for e: Dictionary in t.shop.buy_entries():
				if String(e.id) == id and t.shop.buy_block(e) == "" and (t.day != 9 or t.gold - t.shop.price_of(e) >= 0):
					print("  ◇ %d일 %s" % [t.day, t.shop.buy(e)])
					break


## 안내를 따르는 사람처럼: 핑계 · 심부름 · 낮 사람 · 공부 · 면접 · 건설 · 자리 · 승급
func _manage(t: TerritoryLogic) -> void:
	var run: RunState = gs.run
	_dawn_line(t)
	if BuildingLevels.stage_up_block_reason(t) == "":
		print("  ★ 승급 %d일 %02d시" % [t.day, 6 + t.minute / 60])
		BuildingLevels.stage_up(t)
	_spend(run, t)
	if LieThread.alibi_due(run):
		LieThread.pick_alibi(run, "sick")
	if not SebasErrand.open_row(run).is_empty():
		SebasErrand.pick(run, "b" if bold else "a")
	var who: Dictionary = LieThread.today(run)
	if not who.is_empty():
		print("      낮 사람 %s: %s" % [who.id, _meet(run, who).left(120)])
	if t.audit.refugee_due(t.day):
		for line: String in t.audit.take_refugees("away" if fear else "all"):
			print("      " + line.left(90))
	if t.audit.study_block(t.day) == "":
		for page: String in AuditLogic.STUDY_ORDER:
			t.audit.study(page, String(AuditLogic.STUDY[page].answer))
		t.audit.finish_study(t.day)
	for i in 12:
		var list: Array = t.gate.open_today()
		if list.is_empty() or t.gate.waiting() == 0:
			break
		if int(list[0].get("fee", 0)) <= t.gold:
			t.gate.accept(0, t.gate.default_home(list[0]))
		else:
			t.gate.reject(0)
	t.gate.take_joined()
	for b: Dictionary in t.buildings:
		if t.logistics.is_craft(b) and not t.logistics.is_keep(b) and t.logistics.craft(b).mode == "count" and int(t.logistics.craft(b).goal) == 0:
			t.logistics.set_craft_loop(b, true)
	_gather(t, "stone", "R")
	_gather(t, "wood", "F")
	if t.stage >= 2:  # 1승급 연구를 할 자리
		BuildingLevels.clear_cellar_wall(t)
	if t.research.current == "":
		var rest: Array = ResearchLogic.order().filter(func(id: String) -> bool: return not STUDY_FIRST.has(id))
		for id: String in STUDY_FIRST + rest:
			if (id == "farming" or run.opening.is_done("p_farm")) and t.research.start(t, id):
				break
	if t.housing() < t.book.people.size() + 2 and t.housing() > 2:
		_build(t, "hovel")
	for want: Array in BUILD_ORDER:
		var data: BuildingData = TerritoryLogic.building_data(String(want[0]))
		if data == null or not TerritoryLogic.buildable_list(t.stage).has(data) or not t.unlocks.is_open(String(want[0])) or (want[0] == "hovel" and int(want[1]) > 3 and t.housing() >= t.book.people.size() + 3):
			continue
		if t.buildings.filter(func(b: Dictionary) -> bool: return b.id == want[0] and String(b.get("ruin", "")) == "").size() < int(want[1]):
			_build(t, String(want[0]))
	_build(t, "portal")  # 새 이야기 (C-320): 포탈이 있어야 거점에서 출발
	if t.book.builders().is_empty():
		preload("res://tests/support/town_help.gd").add_builder(t)
	_seats = SEAT_ORDER.duplicate()
	if t.stage < 2 and t.amount_of("brick") < 15:  # 할 일이 「승급까지 벽돌 n」이라고 하면 가마부터
		_seats.erase("brick_kiln")
		_seats.insert(3, "brick_kiln")
	for id: String in _seats:
		for b: Dictionary in t.buildings:
			if String(b.id) == id:
				_fill_seat(t, b, 2 if id == "lumber_yard" else 1)
	t.book.assign_jobs()
	if BuildingLevels.stage_up_block_reason(t) == "":
		print("  ★ 승급 %d일 %02d시" % [t.day, 6 + t.minute / 60])
		BuildingLevels.stage_up(t)
	for data: ExclusiveData in run.gear_rack.exclusive_list():  # 서장 「송곳니 목걸이」와 동료 전용 아이템 (C-264)
		run.gear_rack.craft_exclusive(data)
	if run.spoils.edicts.all(func(e: String) -> bool: return e == ""):
		for entry: String in run.spoils.edict_set.drawer.duplicate():
			if run.spoils.equip_edict(entry):
				break
	if fear:
		_fear_edicts(run.spoils)


## 공포로 가는 사람은 저울을 자애로 미는 번영 칙령을 내리고 군림을 검
func _fear_edicts(spoils: Object) -> void:
	for down: String in ["bonfire_festival", "benevolent_lord"]:
		if not spoils.edict_set.worn.has(down):
			continue
		var up: Array = spoils.edict_set.drawer.filter(func(e: String) -> bool: return not EdictSet.is_decree(e) and EdictSet.load_card(e).tags.has("dominion"))
		if not up.is_empty():
			spoils.equip_edict(up[0], down)
		elif down == "bonfire_festival" or spoils.edict_set.tag_level("prosperity") >= EdictSet.TITLE:
			spoils.unequip_edict(down)


## 오늘 찾아온 사람에게 답함 (말은 늘 맞춤)
func _meet(run: RunState, who: Dictionary) -> String:
	match String(who.kind):
		"talk":
			return str(LieThread.answer_talk(run, who.id, LieThread.alibi(run)).get("line", ""))
		"react":
			return LieThread.answer_react(run, who.id, "hard" if fear else "soft")
	if String(who.id) == "march":
		var said: Array[String] = run.territory.audit.take_refugees("away" if fear else "all")
		LieThread.end_march(run)
		return " ".join(said)
	if String(who.id) == "jonas":
		return LieThread.answer_visit(run, "truth" if String(run.field_flags.get("jonas", "")) == "drank" else "dream")
	var late: String = String(who.id).trim_prefix("late:")
	return LateDays.answer(run, late, String({"varg": "kept", "after": "drink", "door": "rest", "elin": "fine", "eyes": "scare"}[late] if fear else {"varg": "back", "after": "stay", "door": "mine", "elin": "fine", "eyes": "cover"}[late]))


var _seats: Array[String] = []


## 노는 사람이 없으면 덜 급한 칸에서 한 명을 옮겨 옴
func _fill_seat(t: TerritoryLogic, b: Dictionary, need: int) -> void:
	for i in 6:
		if t.book.sent_to(int(b.uid)).size() >= need or t.book.free_seats(b) <= 0:
			return
		if t.book.seat_best(b):
			continue
		var moved: bool = false
		for k in range(_seats.size() - 1, _seat_rank(String(b.id)), -1):
			for o: Dictionary in t.buildings:
				if not moved and String(o.id) == _seats[k] and not t.book.sent_to(int(o.uid)).is_empty():
					t.book.unseat_last(int(o.uid))
					moved = true
		if not moved:
			return


func _seat_rank(id: String) -> int:
	return _seats.find(id) if _seats.has(id) else 99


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
				ClearWork.clear_cell_now(t, c + at)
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
	elif f.has("base_open:e_t14") and (boost == 0 or f.has("clue:east:1") or f.has(Flags.VARG_ROAD)):
		deploy = "e_t14"
	elif f.has("base_open:e_t7") and boost > 0:
		deploy = "e_t7"
	run.set_deploy(deploy)
	if boost > 0:
		run.territory.suspicion = mini(run.territory.suspicion, 40)
		run.territory.gold = maxi(run.territory.gold, 300)
	if boost > 0 and not run.opening.active():
		if run.territory_day() >= 7:
			for named: String in HELP_COMPANIONS:
				if not run.hunter_list.any(func(h: Dictionary) -> bool: return String(h.get("named", "")) == named):
					var data: Variant = RescueData.of(named)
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
	if _night_steps == 0:
		print("      목표 %d일: %s → %s%s" % [night.day, String(scene.quest_rows()[0].text).left(70) if not scene.quest_rows().is_empty() else "", scene.goal_site(), " (길목)" if scene.goal_far else ""])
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
			night.open_base(night.site)  # 마을 일은 건너뜀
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
	print("      %d일 밤 귀환: %s에서 · 다음 목표 「%s」 · 남은 %d분 · HP %d%% · 옆길 %s" % [night.day, night.site, to, night.night_length - night.minutes, roundi(run.lord_hp_ratio() * 100.0), night.pins_maker.lanes().keys()])
	if night.go_home() == "" and not night.returned:
		_stop("귀환이 안 됨 (%d일, %s)" % [night.day, night.site])
		return
	scene._after_action()
	await _frames(45)


## 지금 자리에서 할 수 있는 일 하나 (자리마다 두 번까지). 했으면 true
func _act_here(scene: Node, night: NightMapLogic) -> bool:
	if boost == 0 and String(night.pin_here().get("kind", "")) == "traveler":  # 나그네: 대담하면 마시고, 조심하면 보내 줌
		if _tried.has("t%d:%s" % [night.day, night.site]):
			return false
		_tried["t%d:%s" % [night.day, night.site]] = 1
		var ways: Array = night.site_work.pin_options()
		var way: Dictionary = ways[0] if bold else ways[2] if ways.size() > 2 else ways[-1]
		print("      %d일 밤 나그네: %s" % [night.day, way.get("label", way.id)])
		scene._act(String(way.id))
		await _frames(4)
		return true
	var in_finale: bool = night.finale_fighting()
	if boost == 0 and night.flags.has("gate:east") and night.site_role(night.site) == "base" and not night.instant_asking():  # 결전 길: 마을 일로 힘 빼지 않음
		_tried["%d:%s" % [night.day, night.site]] = 1
		return false
	var hurt: bool = gs.run.lord_hp_ratio() < 0.35
	for option: Dictionary in night.site_work.pin_options():
		var id: String = String(option.id)
		var key: String = "%d:%s:%s" % [night.day, night.site, id]
		if not bool(option.enabled) or SKIP_OPTIONS.has(id) or (id == "finale" and boost > 0 and _lord_level() < 10):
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
		if String(night.pin_at(NightMapLogic.HAGEN_SITE).get("oath_rescue", "")) != "" and night.site != NightMapLogic.HAGEN_SITE and night.north_open():  # 2일 밤: 하겐부터
			return NightMapLogic.HAGEN_SITE
		var west: Dictionary = {"w_t1": ["opening:p_wolves", "clue:west_tutorial:1"], "w_t2": ["clue:west_tutorial:1"], "w_t3": ["clue:west_tutorial:2"], "w_t4": ["clue:west_tutorial:3"], "w_t5": []}
		for at: String in west:
			if at != night.site and not f.has("slain:" + at) and not (west[at] as Array).any(func(flag: String) -> bool: return f.has(flag)):
				return at
		return ""
	if gs.run.lord_hp_ratio() < 0.35:
		return ""
	if boost == 0:  # 사람처럼: 지도가 가리키는 목표 → 옆길 → 가까운 싸움
		var star: String = String(current_scene.goal_site())
		for at: String in [star] + night.pins_maker.lanes().keys():
			if at == "" or at == "castle" or at == night.site or _tried.has("%d:%s" % [night.day, at]):
				continue
			var step: String = _step_to(night, at)
			if step != "" and night.move_block_reason(step) == "":
				return at
			_tried["%d:%s" % [night.day, at]] = 1
		return _nearest_hunt(night)
	var lv: int = _lord_level()
	var goals: Array[Array] = []
	if night.gate_cleared("east"):
		goals.append([night.map.sites_by_role("core", "east")[0], 10])
	elif night.clue_count("east") >= 3 or f.has(Flags.VARG_ROAD):  # 바르그가 내려왔으면 흔적 없이
		goals.append([night.map.sites_by_role("gate", "east")[0], 9])
	for base: Array in [["e_t7", 4], ["e_t14", 7]]:
		if not f.has("base_open:" + String(base[0])) and night.site_open(String(base[0])):
			goals.append(base)
	for i in [1, 2, 3]:
		if not f.has("clue:east:%d" % i) and not night.ringed:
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
	if is_instance_valid(scene) and scene.over and scene.defense_view != null:  # 성 앞 방어: 끝나는 연출을 클릭으로 넘긴 것처럼
		scene.defense_view.skip_end()
		await _frames(4)
	var title: Label = scene.find_child("ResultTitle", true, false)
	var ok: Button = scene.find_child("ResultOk", true, false)
	if title == null or ok == null:
		for u: DarkUnit in scene.battle.stage_units:  # 안 끝나는 까닭을 남김
			print("   남은: %s %s HP %d/%d 무대 %s 달아남 %s 빛 %s" % [u.get_display_name(), u.pos, u.hp, u.data.max_hp, u.on_stage(), u.fleeing, scene.battle.unit_lit(u)])
		print("   전투 %.0f초 · 낚아챔 %d · 무대 %s · 웨이브 %d" % [scene.battle.time, scene.battle.snatches, scene.battle.encounter_id if "encounter_id" in scene.battle else "", scene.battle.wave_index])
		print("   끝 %s · 화면 끝 %s · 방어 %s · 남은 웨이브 %d · 쉼 %.1f · 장치 %s · 끝 연출 %s" % [scene.battle.get_result(), scene.over, scene.battle.defense_mode, scene.battle.later_waves.size(), scene.battle.rest_left, scene.battle.gimmick, scene.defense_view.end_t if scene.defense_view != null else -9.0])
		_stop("전투 결과 창이 안 뜸")
		return
	var kind: String = scene.encounter.dark_kind
	_night_fights += 1
	var counts: Dictionary = _fights.get_or_add(kind, {})
	counts[title.text] = int(counts.get(title.text, 0)) + 1
	if kind != "night" or gs.run.lord_hp_ratio() < 0.05 or title.text.contains("쓰러졌다"):
		print("  전투 (%s) %s → %s · 영주 HP %d%%" % [kind, scene.encounter.title, title.text, roundi(gs.run.lord_hp_ratio() * 100.0)])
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

## 끝에 닿으면 끝까지 넘김: 이긴 판은 2막의 첫 아침, 진 판은 타이틀
func _ending() -> void:
	print("★ 엔딩: %s (%d일, Lv%d)" % [gs.run.act_over, gs.run.current_day(), _lord_level()])
	for i in 30:
		if _place() != "ending":
			if gs.run != null and gs.run.in_act2():
				print("★ 2막: %d일 아침 (%s)" % [gs.run.territory.day, _place()])
			elif gs.run != null:
				_stop("이겼는데 2막으로 안 이어짐")
			return
		if not _press_first(current_scene, ["건너뛰기"]):  # 고르는 단추 먼저, 없으면 건너뛰기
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
	gs.start_new_run()
	if from_save != "":  # 이어서: 다른 판의 저장에서 시작
		DirAccess.copy_absolute(from_save, ProjectSettings.globalize_path(gs.save_path))
		if not gs.load_run():
			_stop("저장을 못 엶: " + from_save)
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
	print("결과: %s" % ("통과 — 새 게임부터 결전 승리 엔딩을 지나 2막 아침까지" if won else ("엔딩 「%s」 (막힘 없음)" % over if _stuck == "" else "실패 — " + _stuck)))
	quit(1 if _stuck != "" else 0)
