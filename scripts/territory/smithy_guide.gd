class_name SmithyGuide
extends RefCounted
## 대장간 안내를 끝까지 (서장 「송곳니 목걸이」부터): [제작하기] → 목걸이 → 동료 무기 주문 → 6시간 뒤 나온 무기를 그 동료에게 장착.
## 고리는 다음에 누를 곳으로 옮겨 감. 만드는 규칙 (사람 · 시간 · 재료)은 모르고, 주문이 있나 · 나왔나 · 꼈나만 봄

## 본 안내 (guide_done): 무기를 주문해 봄 · 벼린 무기를 끼워 봄
const ORDERED: String = "smithy_weapon_ordered"
const WORN: String = "smithy_weapon_worn"
const RING_SECONDS: float = 90.0
## 목걸이를 막 주문했을 때만 앞에 붙는 말 (이빨을 못 찾았으면 목걸이 없이 무기부터)
const AFTER_NECKLACE: String = "목걸이는 한 사람의 것이지요. 다음은 무기입니다. "
const ORDER_LINES: Array[String] = ["「%s」 하나면 %s의 손이 달라질 겁니다.",
	"대장간의 [제작하기]에서 고르고 [만들기]를 누르십시오. 값은 바로 치르고, 물건은 여섯 시간 뒤에 나옵니다. 늦게 시키시면 새벽에 받으십니다."]
## 재료나 금화가 모자랄 때 한 번 (동료에게 맞는 가장 싼 무기 기준). 갖추면 ORDER_LINES로 이어짐
const SHORT: String = "smithy_weapon_short"
const SHORT_LINE: String = "다음은 무기입니다. 「%s」에 드는 것은 %s. 철광석은 광산에서 캡니다. 갖추시면 제가 다시 여쭙겠습니다."
const WEAR_LINE: String = "대장간에서 「%s」 하나가 나왔습니다. 무기는 상자 안에서 아무도 베지 못하지요. %s에게 쥐여 주시지요. 「장착」을 누르시면 됩니다."
const DONE_LINE: String = "이제 그 손이 제값을 하겠군요. 다음 무기도 같은 차례입니다. 대장간에서 주문하고, 여섯 시간 뒤에 받아, 상태창에서 끼우시면 됩니다."


## 0.5초마다 (영지 화면): 대장간이 서면 (목걸이 단계가 와 있으면 그 뒤에) 한 번씩, 하루에 한 번만 말함 (주문한 것이 나오면 다시) (끝낼 때까지 조르지 않게)
static func check(scene: TerritoryScene) -> void:
	var run: RunState = scene.the_run
	var t: TerritoryLogic = scene.terr
	if run == null or t.guide_done.has(WORN) or not GameStore.now.guide_is_on() or run.opening.skipped or String(run.opening.current(false).get("id", "")) == OpeningQuest.NECKLACE_STEP:
		return
	if not t.guide_done.has(ORDERED):
		if _ordering(t) or not _newest_weapon(run).is_empty():  # 이미 벼려 본 옛 저장
			t.guide_done.append(ORDERED)
		elif _may_say(scene):
			_say_order(scene)
		return
	if _ordering(t):
		return
	var made: Dictionary = _newest_weapon(run)
	if made.is_empty() or run.gear_rack.gear_wearer(int(made.uid)) != "":  # 꼈거나, 팔아서 없음
		if scene.windows_up() or not _quiet(scene):
			return
		t.guide_done.append(WORN)
		if not made.is_empty() and scene.smithy_led:
			GameStore.now.first_guide.stop_ring()
			GameStore.now.first_guide.say([DONE_LINE] as Array[String])
		return
	if _may_say(scene):
		_say_wear(scene, made)


## 대장간 고리가 떠 있는 동안엔 다른 처음 안내가 기다림
static func leading(scene: TerritoryScene) -> bool:
	return scene.smithy_led and GameStore.now.first_guide.ringing()


## 말하고 나서 다음에 누를 곳으로 옮겨 가는 고리. 대장간이 화면 밖이면 고리를 못 보니 가운데로. weapon은 ring()과 같음
static func lead(scene: TerritoryScene, lines: Array[String], weapon: String = "") -> void:
	scene.smithy_led = true
	var b: Dictionary = _building(scene.terr)
	if not b.is_empty() and not scene.windows_up():
		scene.grid_view.focus_cell(scene.terr.center_of(b))
	GameStore.now.first_guide.say_ring(lines, ring(scene, weapon), RING_SECONDS, true)


static func _quiet(scene: TerritoryScene) -> bool:
	return not TownWindows.answer_up(scene) and not scene.leaving and not scene.day_done


static func _may_say(scene: TerritoryScene) -> bool:
	return scene.smithy_told_day != scene.terr.day and scene.calm() and not scene.selection_open() and scene.opening_quiet()


static func _say_order(scene: TerritoryScene) -> void:
	var pick: Array = _pick(scene.the_run, scene.terr)
	if pick.is_empty():  # 더 나은 무기가 없음
		return
	if not bool(pick[2]):
		if not scene.terr.guide_done.has(SHORT):
			scene.terr.guide_done.append(SHORT)
			var cost: Dictionary = SmithyWork.craft_cost(scene.terr, pick[0])
			GameStore.now.first_guide.say([SHORT_LINE % [(pick[0] as EquipmentData).display_name, ", ".join(PackedStringArray(cost.keys().map(func(key: String) -> String: return "%s %d" % [Goods.title(key), int(cost[key])])))]] as Array[String])
		return
	scene.smithy_told_day = scene.terr.day
	var data: EquipmentData = pick[0]
	var before: String = AFTER_NECKLACE if scene.the_run.gear_rack.exclusive_ordered(OpeningQuest.BRAM) or scene.the_run.gear_rack.exclusive_made(OpeningQuest.BRAM) else ""
	lead(scene, [before + ORDER_LINES[0] % [data.display_name, pick[1]], ORDER_LINES[1]] as Array[String], data.id)


static func _say_wear(scene: TerritoryScene, made: Dictionary) -> void:
	var who: Dictionary = _best_hand(scene.the_run, GearRack.gear_data(made))
	if who.is_empty():
		return
	scene.smithy_told_day = scene.terr.day
	scene.smithy_led = true
	var id: String = String(who.id)
	var uid: int = int(made.uid)
	GameStore.now.first_guide.say([WEAR_LINE % [scene.the_run.gear_rack.gear_name(made), String(who.name)]] as Array[String], func() -> void:
		if not is_instance_valid(scene) or scene.leaving:
			return
		TownWindows.make_room(scene)
		scene.lord_menu.open_gear(id, "weapon", uid)
		GameStore.now.first_guide.point(func() -> Rect2:
			if not is_instance_valid(scene) or scene.the_run.gear_rack.gear_wearer(uid) != "" or not scene.lord_menu.status.visible:
				return Rect2()
			return scene.guide_flow.node_rect("GridAction"), RING_SECONDS, true))


## 다음에 누를 곳. weapon "" = 하겐의 목걸이 (서장), 아니면 그 무기를 주문할 때까지
static func ring(scene: TerritoryScene, weapon: String = "") -> Callable:
	return func() -> Rect2:
		if not is_instance_valid(scene) or scene.the_run == null:
			return Rect2()
		var t: TerritoryLogic = scene.terr
		var own: ExclusiveData = ExclusiveData.of_owner(OpeningQuest.BRAM)
		var row: String = weapon if weapon != "" else own.id
		if is_instance_valid(scene.smithy_screen) and scene.smithy_screen.forging():  # 벼리는 장면 → 완성 카드
			var show: Rect2 = scene.guide_flow.node_rect("ForgeShow")
			return show if show.size != Vector2.ZERO else TerritoryScene.FIELD_AIMING
		if t.orders.any(func(o: Dictionary) -> bool: return String(o.id) == row) or (weapon != "" and _ordering(t)) or (weapon == "" and scene.the_run.gear_rack.exclusive_made(own.owner)):
			return Rect2()
		if is_instance_valid(scene.smithy_screen):
			return _in_screen(scene, "gear" if weapon != "" else "exclusive", row)
		var b: Dictionary = _building(t)
		if b.is_empty():
			return Rect2()
		if int(b.days_left) > 0:  # 아직 짓는 중: 고리는 숨어서 기다림
			return TerritoryScene.FIELD_AIMING
		if scene.selected_uid == int(b.uid):
			var open: Control = scene.guide_flow.find_target("SmithyOpen")
			if open != null and not scene.select_scroll.get_global_rect().encloses(open.get_global_rect()):
				scene.select_scroll.ensure_control_visible(open)
			return open.get_global_rect() if open != null else Rect2()
		return scene.guide_flow.building_rect(b)


## 대장간 창 안: 탭 → 줄 → [만들기]. 사람은 없어도 만들어지니 앉히라고 하지 않음. 지금 못 만들면 숨음
static func _in_screen(scene: TerritoryScene, tab: String, row: String) -> Rect2:
	var screen: SmithyScreen = scene.smithy_screen
	if screen.tab != tab:
		return scene.guide_flow.node_rect("SmithyTab_" + tab)
	if String(screen.current().get("id", "")) != row:
		return scene.guide_flow.node_rect("SmithyRow_" + row)
	var act: Button = scene.guide_flow.find_target("SmithyAction") as Button
	return act.get_global_rect() if act != null and not act.disabled else TerritoryScene.FIELD_AIMING


static func _building(t: TerritoryLogic) -> Dictionary:
	for b: Dictionary in t.buildings:
		if String(b.id) == "smithy":
			return b
	return {}


## 무기를 만드는 중인가 (도구 · 전용 아이템은 빼고)
static func _ordering(t: TerritoryLogic) -> bool:
	return t.orders.any(func(o: Dictionary) -> bool: return ResourceLoader.exists("res://data/equipment/%s.tres" % String(o.id)))


## 동료의 공격이 가장 많이 오르는 무기 [EquipmentData, 동료 이름, 값을 치를 수 있나]. 치를 수 있는 것이 먼저. 없으면 []
static func _pick(run: RunState, t: TerritoryLogic) -> Array:
	if SmithyWork.smithy(t).is_empty() or t.orders.size() >= SmithyWork.max_orders(t):
		return []
	var best: Array = []
	var most: int = 0
	var paid: bool = false
	for data: EquipmentData in SmithyWork.craft_list(t):
		if SmithyWork.craft_lock_reason(t, data) != "":
			continue
		var can: bool = t.can_pay(SmithyWork.craft_cost(t, data))
		var who: Dictionary = _best_hand(run, data)
		if not who.is_empty() and ((can and not paid) or (can == paid and int(who.gain) > most)):
			paid = can
			most = int(who.gain)
			best = [data, String(who.name), can]
	return best


## 이 무기를 쥐면 가장 많이 세지는 동료 {id, name, gain}. 더 센 것을 이미 다 쥐었으면 {}
static func _best_hand(run: RunState, data: EquipmentData) -> Dictionary:
	var best: Dictionary = {}
	for h: Dictionary in run.hunter_list:
		var id: String = String(h.id)
		if not run.roster().has(id) or String(RunState.WEAPON_GROUPS.get(String(Units.of(id).job), "melee")) != data.group:
			continue
		var now: Dictionary = run.gear_rack.equipped_gear(id, "weapon")
		var gain: int = data.attack - (GearRack.gear_data(now).attack + int(now.plus) if not now.is_empty() else 0)
		if gain > int(best.get("gain", 0)):
			best = {"id": id, "name": String(run.roster()[id].display_name), "gain": gain}
	return best


## 대장간에서 가장 나중에 나온 무기 ({} = 없음)
static func _newest_weapon(run: RunState) -> Dictionary:
	var last: Dictionary = {}
	for g: Dictionary in run.gear_rack.gear:
		var data: EquipmentData = GearRack.gear_data(g)
		if data.slot == EquipmentData.Slot.WEAPON and data.source == "smithy":
			last = g
	return last
