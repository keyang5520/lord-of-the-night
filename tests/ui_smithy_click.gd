extends SceneTree
## 대장간 창 (C-278): 건물 창 [제작하기] → 창에서 만들기 · 강화 · 탭 · 키 · 닫기. 6일 아침 테스트 영지, 기본 창 1152×648에서 진짜 클릭으로
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_smithy_click.gd   (화면 찍기: -- shot=폴더, --headless 없이)

var _failures: int = 0
var _shot: String = ""
var s: Control
var t: TerritoryLogic
var run: RunState


func _initialize() -> void:
	create_timer(100.0, true, false, true).timeout.connect(func() -> void:
		print("  FAIL 시간 초과")
		quit(2))
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _click(pos: Vector2, double: bool = false) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.double_click = double and down
		e.position = pos
		e.global_position = pos
		root.push_input(e)
		await process_frame


func _key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		root.push_input(e)
		await process_frame
	await _frames()


func _frames(n: int = 3) -> void:
	for i in n:
		await process_frame


func _find(id: String) -> Control:
	return s.find_child(id, true, false) as Control


func _press(id: String, double: bool = false) -> void:
	var node: Control = _find(id)
	if node == null:
		_check(false, "%s 없음" % id)
		return
	var box: Node = node.get_parent()  # 굴리는 칸 안이면 보이는 자리로
	while box != null and not box is ScrollContainer:
		box = box.get_parent()
	if box != null:
		(box as ScrollContainer).ensure_control_visible(node)
		await _frames(2)
	await _click(node.get_global_rect().get_center(), double)
	await _frames()


func _screen() -> SmithyScreen:
	return s.smithy_screen


func _up() -> bool:
	return is_instance_valid(s.smithy_screen) and not s.smithy_screen.is_queued_for_deletion()


func _snap(id: String) -> void:
	if _shot != "":
		await _frames()
		root.get_texture().get_image().save_png("%s/%s.png" % [_shot, id])


func _run() -> void:
	root.size = Vector2i(1152, 648)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shot="):
			_shot = arg.trim_prefix("shot=")
	var gs: Node = root.get_node("GameState")
	gs.start_test_run("res://data/run/test_mid_day6.json")
	run = gs.run
	t = run.territory
	t.guide_on = false
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _frames(12)
	s = current_scene
	s.report_box.visible = false
	s.hud.close_popup()
	s.day_speed = 1
	run.gear_rack.exclusives.clear()
	t.orders.clear()
	if SmithyWork.smithy(t).is_empty():
		t.buildings.append({"uid": 9901, "id": "smithy", "pos": Vector2i(20, 26), "days_left": 0, "level": 1, "upgrading": false, "assigned": "", "build_min": 0})
	var smithy: Dictionary = SmithyWork.smithy(t)
	for p: Dictionary in t.book.people:  # 주인 한 명 · 볼크 감독
		if t.book.free_seats(smithy) > 0 and t.book.can_work_today(p):
			t.book.seat(p, int(smithy.uid))
	run.recruit("blacksmith")
	run.sync_companions_to_territory()
	Foremen.assign(t, "blacksmith", int(smithy.uid))
	_check(t.book.seated(int(smithy.uid)).size() == 1 and String(smithy.assigned) == "blacksmith", "(준비) 주인 1 · 볼크 감독")
	t.gold = 200
	t.gain("ore", 3 - t.available("ore"))
	t.items["temper_stone"] = 2
	t.items["hide"] = 0
	var g: Dictionary = run.gear_rack.gear.filter(func(x: Dictionary) -> bool: return GearRack.gear_data(x).slot == EquipmentData.Slot.WEAPON)[0]
	g.plus = 0

	print("[건물 창 → 대장간 창]")
	s.focus_building(int(smithy.uid))
	s.refresh()
	await _frames(4)
	_check(_find("SmithyOpen") != null and _find("ToolOrder") == null, "건물 창에는 [제작하기]만")
	await _snap("building")
	await _press("SmithyOpen")
	_check(_up() and _find("SmithyWindow").is_visible_in_tree(), "[제작하기] → 대장간 창")
	var at: int = t.minute
	await create_timer(1.5).timeout
	_check(s.windows_up() and t.minute == at, "열려 있는 동안 시계 멈춤 (%d → %d)" % [at, t.minute])
	_check(not (_find("SmithyTab_exclusive") as Button).visible, "전용 아이템이 없으면 [동료 전용] 탭 없음")
	await _snap("gear")

	t.research.done.erase("steel_forge")
	_screen().refresh()
	await _press("SmithyRow_steel_blade")
	_check((_find("SmithyAction") as Button).disabled and (_find("SmithyWarn") as Label).text == "연구 「강철 단조」 필요", "잠긴 강철 칼도 목록에 보이고 까닭은 연구 (C-280)")
	await _snap("steel_locked")

	print("[만들기]")
	await _press("SmithyRow_iron_blade")
	var gold: int = t.gold
	var ore: int = t.available("ore")
	var cost: Dictionary = SmithyWork.craft_cost(t, load("res://data/equipment/iron_blade.tres"))
	var act: Button = _find("SmithyAction")
	_check(not act.disabled and t.orders.is_empty(), "철 칼: 만들 수 있음 (%s)" % [cost])
	await _press("SmithyAction")
	_check(t.orders.size() == 1 and t.gold == gold - int(cost.gold) and t.available("ore") == ore - int(cost.ore), "주문 1 · 금화 %d · 철광석 %d 줄어듦" % [int(cost.gold), int(cost.ore)])
	_check(_up() and _find("SmithyBar") != null and is_equal_approx((_find("SmithyBar") as ProgressBar).value, snappedf(SmithyWork.order_progress(t, s.order_end()), 0.001)), "창은 열린 채 위 칸에 막대 (지도 게이지와 같은 진행)")
	t.minute = t.minute + 700
	_screen().refresh()
	var half: float = (_find("SmithyBar") as ProgressBar).value
	_check(half > 0.3 and half < 0.9 and is_equal_approx(half, snappedf(SmithyWork.order_progress(t, s.order_end()), 0.001)), "시간이 지나면 막대도 참 (%.2f)" % half)
	await _snap("order")
	t.minute = t.minute - 700
	if SmithyWork.max_orders(t) == 1:
		_check(act.disabled and (_find("SmithyWarn") as Label).text.contains("오늘 주문은"), "하루 주문을 다 쓰면 막힘 (%s)" % (_find("SmithyWarn") as Label).text)
	await _key(KEY_ENTER)
	_check(t.orders.size() <= SmithyWork.max_orders(t), "막혀 있으면 Enter로도 안 됨 (주문 %d / %d)" % [t.orders.size(), SmithyWork.max_orders(t)])
	t.orders.clear()
	t.pay({"ore": t.available("ore")})
	_screen().refresh()
	_check(act.disabled and (_find("SmithyWarn") as Label).text == "철광석 부족", "철광석이 없으면 큰 단추가 꺼지고 까닭 (%s)" % (_find("SmithyWarn") as Label).text)
	await _snap("short")
	t.gain("steel", 9)
	t.gain("plank", 9)
	_screen().refresh()
	await _frames()
	await _press("SmithyRow_tool", true)
	_check(t.orders.size() == 1 and String(t.orders[0].id) == "tool", "줄을 더블클릭하면 바로 만듦 (도구)")

	print("[강화 · 속성]")
	await _press("SmithyTab_enhance")
	await _press("SmithyRow_%d" % int(g.uid))
	_check(act.disabled and (_find("SmithyWarn") as Label).text == "연구 「담금질」 필요", "담금질 전: 강화 회색 · 까닭 (C-280)")
	await _key(KEY_ENTER)
	_check(int(g.plus) == 0, "Enter로도 강화 안 됨")
	t.research.done["temper"] = true
	_screen().refresh()
	await _frames()
	_check(act.text.begins_with("+1로 강화") and not act.disabled and (_find("Element_fire") as Button).disabled, "+0 → 「%s」 · 속성은 아직" % act.text)
	await _press("SmithyAction")
	var said: String = (_find("SmithyResult") as Label).text
	_check(int(g.plus) >= 1 and said.contains("강화 성공") and not said.contains("확률"), "+1 (%s)" % said)
	await _snap("enhance")
	g.plus = t.rules.enhance_max
	t.items["ember_core"] = 0
	_screen().refresh()
	await _frames()
	_check(_find("ElementWarn") != null and (_find("Element_fire") as Button).disabled and (_find("Element_fire") as Button).tooltip_text == "연구 「속성 새김」 필요", "+3이어도 속성 새김 전엔 회색 + 까닭 (C-280)")
	await _snap("element_locked")
	t.research.done["rune_etch"] = true
	_screen().refresh()
	_check(act.disabled and (_find("Element_fire") as Button).tooltip_text == "잔불의 핵 1 필요", "+3이면 강화 끝 · 속성 까닭은 한글 이름 (%s)" % (_find("Element_fire") as Button).tooltip_text)
	t.items["ember_core"] = 1
	_screen().refresh()
	await _frames()
	await _press("Element_fire")
	_check(String(g.element) == "fire" and (_find("SmithyResult") as Label).text.contains("화염"), "화염 속성 (%s)" % (_find("SmithyResult") as Label).text)
	await _snap("element")

	print("[키 · 닫기]")
	await _key(KEY_TAB)
	_check(_screen().tab == "gear" and not s.storage_overlay_on(), "Tab = 다음 탭 (저장소 현황은 안 뜸)")
	await _key(KEY_DOWN)
	_check(_screen().index == 1, "↓ = 다음 줄")
	await _key(KEY_UP)
	await _key(KEY_UP)
	_check(_screen().index == _screen().entries().size() - 1, "↑ = 앞 줄 (끝에서 돌아감)")
	await _key(KEY_ESCAPE)
	_check(not _up(), "Esc = 닫기")
	TownWindows.open_smithy(s)
	await _frames()
	await _click(Vector2(8, 320))
	await _frames()
	_check(not _up(), "창 밖 클릭 = 닫기")

	print("[주인 없음 · 동료 전용]")
	for p: Dictionary in t.book.sent_to(int(smithy.uid)):
		t.book.unseat(p)
	t.orders.clear()
	var _bram: Dictionary = run.hunter_list.filter(func(h: Dictionary) -> bool: return String(h.get("named", "")) == "h_bram")[0]
	run.gear_rack.exclusives["h_bram"] = "core"
	t.gain("wood", 20)
	TownWindows.open_smithy(s, "exclusive")
	await _frames()
	_check(_up() and t.book.seated(int(smithy.uid)).is_empty() and _screen().tab == "exclusive", "주인이 없어도 열림 · 전용 탭으로 바로")
	const NO_SMITH: String = "대장간에 일할 사람이 없습니다"
	await _key(KEY_ENTER)
	_check((_find("SmithyAction") as Button).disabled and (_find("SmithyWarn") as Label).text == NO_SMITH and not run.gear_rack.exclusive_made("h_bram"), "큰 단추 회색 · 까닭 한 줄 · Enter로도 안 만들어짐 (C-281)")
	for id: String in ["enhance", "gear"]:
		_screen().set_tab(id)
		await _frames(2)
		_check((_find("SmithyAction") as Button).disabled and (_find("SmithyWarn") as Label).text == NO_SMITH and (_find("SmithySeat") as Button).is_visible_in_tree(), "[%s] 탭도 같음 · [일할 사람 앉히기]" % id)
	await _snap("no_owner")
	await _press("SmithySeat")
	_check(not _up() and s.selected_uid == int(smithy.uid) and s.flash_uid == int(smithy.uid) and _find("OwnerSlot") != null, "[일할 사람 앉히기] → 건물 창 · 빈 칸이 깜빡임")
	await _frames(2)
	_check(s.side_box.get_parent_control().get_global_rect().encloses(_find("OwnerSlot").get_global_rect()), "빈 칸 「+」가 굴리지 않아도 보임")
	await _snap("seat")
	_check(t.book.seat_best(smithy) and SmithyWork.smithy_block(t) == "", "대장간에 앉힘")
	TownWindows.open_smithy(s, "exclusive")
	await _frames()
	_check(not (_find("SmithySeat") as Button).visible and not (_find("SmithyAction") as Button).disabled, "앉히고 다시 열면 만들 수 있음")
	await _snap("exclusive")
	await _key(KEY_ENTER)
	_check(not run.gear_rack.exclusive_made("h_bram"), "전용 아이템은 Enter로 저절로 안 만들어짐 (C-306)")
	await _press("SmithyAction")
	_check(run.gear_rack.exclusive_made("h_bram") and _up() and s.smithy_screen.forging(), "[만들기] → 창은 그대로 · 벼리는 장면 (C-306)")
	await create_timer(1.3).timeout
	await _snap("forge")
	await create_timer(2.4).timeout
	_check(_find("ForgeDone") != null and not s.lord_menu.status.is_visible_in_tree(), "다 되면 완성 카드 (상태창은 저절로 안 열림)")
	await _snap("forge_done")
	await _press("ForgeOk")
	_check(_up() and not s.smithy_screen.forging() and (_find("SmithyList") as Control).visible, "[확인] → 대장간 목록으로")
	gs.end_run()
	print("실패 %d" % _failures)
	quit(1 if _failures > 0 else 0)
