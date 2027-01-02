class_name StorageWindow
extends Control
## 창고 창 (C-140, screens.md 「창고 창」): 널빤지 벽의 선반에 자원이 그림으로 쌓여 있고, 고르면 오른쪽 종이에 쓰임새 · 오늘 · 7일 흐름 · 얻는 곳 · [버리기] · [상점에 팔기].
## 자원은 영지 전체 하나의 수 (C-059) → 어느 창고를 눌러도 같은 선반. 열려 있는 동안 영지 시계는 멈춤 (territory_scene이 봄).
## 웹으로 치면 왼쪽 상품 격자 + 오른쪽 상세 칸으로 된 재고 모달.

signal closed
## 버렸을 때 (영지 화면이 숫자를 다시 그림)
signal changed
## 상점 링크
signal shop_requested

const WINDOW: Vector2 = Vector2(1080, 600)
const SIDE_W: float = 336.0
const COLUMNS: int = 5
const CELL_H: float = 150.0
## 빈 칸까지 채워 선반처럼 보이는 가장 적은 줄 수
const MIN_ROWS: int = 3
## 이만큼 차면 「거의 가득」 · 이 시간 안에 차면 「곧 가득」
const NEAR_FULL: float = 0.9
const SOON_HOURS: float = 6.0
## 분류 탭: [id, 글, 그림으로 쓸 자원]
const FILTERS: Array[Array] = [["all", "전체", ""], ["wood", "나무", "wood"], ["stone", "돌", "stone"], ["metal", "금속", "steel"], ["food", "먹을 것", "fruit"], ["magic", "연구", "ledger_scrap"], ["full", "가득 찬 것", ""]]
## 선반에 놓이는 차례 (C-067 · C-112 마법). 피 · 금화는 창고 밖이라 안 보임
const GROUP_ORDER: Array[String] = ["wood", "stone", "metal", "food", "magic", "other"]
## 상점 표에 없는 쓰임새
const MORE_USES: Dictionary = {"meat": "식당 요리의 재료입니다.", "smoked": "오래 두고 먹는 고기입니다."}

## 분류 · 고른 자원 · 선반을 굴린 자리 (게임이 켜 있는 동안만 기억)
static var filter: String = "all"
static var last_picked: String = ""
static var _rolled: int = 0

var picked: String = ""
## 버릴 양
var amount: int = 1
var _t: TerritoryLogic
var _tabs: HBoxContainer
var _scroll: ScrollContainer
var _grid: GridContainer
var _side: VBoxContainer
var _note: Label


## start_res: 처음 고를 자원 ("" = 마지막에 본 것)
func setup(territory: TerritoryLogic, start_res: String = "") -> void:
	_t = territory
	picked = start_res if start_res != "" else last_picked


func _ready() -> void:
	var root: VBoxContainer = WoodWindow.open(self, "StoragePanel", WINDOW, close)
	var level: int = 1  # 가장 높은 창고의 지금 모습 (C-329)
	for b: Dictionary in _stores():
		level = maxi(level, int(b.get("level", 1)))
	var n: int = _stores().size()
	var head: PanelContainer = DayKit.header("창고" if n > 0 else "영주 집 보관함", PixelArt.td_level("storehouse", level), CozyTheme.PEACH, "StorageClose", close, "창고 %d채 · 더 짓거나 올리면 더 많이 쌓습니다" % n if n > 0 else "창고를 지으면 더 많이 쌓습니다")
	head.find_child("Title", true, false).name = "StorageTitle"
	root.add_child(head)
	_tabs = DayKit.row(0)
	root.add_child(_tabs)
	var body := DayKit.row(10)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)
	var shelf := PanelContainer.new()
	shelf.name = "StorageShelf"
	shelf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shelf.add_theme_stylebox_override("panel", MoonTheme.box(Color("5a3428"), ShopLook.EDGE, 4, 7.0))
	body.add_child(shelf)
	_grid = GridContainer.new()
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", 0)
	_grid.add_theme_constant_override("v_separation", 0)
	_scroll = DayKit.scroll(_grid)
	_scroll.name = "StorageScroll"
	shelf.add_child(_scroll)
	_side = WoodWindow.paper(14.0)
	_side.name = "StorageSide"
	var page := _side.get_parent() as Control
	page.custom_minimum_size.x = SIDE_W
	body.add_child(page)
	rebuild()
	await get_tree().process_frame
	_scroll.scroll_vertical = _rolled


func close() -> void:
	last_picked = picked
	_rolled = _scroll.scroll_vertical
	closed.emit()
	queue_free()


# ── 선반 ──────────────────────────────────────────────

## 지금 분류에 보일 자원 (한 번도 얻은 적 없는 것은 안 보임)
func shown(which: String = filter) -> Array[String]:
	var lg: Logistics = _t.logistics
	var out: Array[String] = []
	for group: String in GROUP_ORDER:
		if which != group and which not in ["all", "full"]:
			continue
		for res: String in lg.group_items(group):
			if Logistics.STORED.has(res) and (lg.seen.has(res) or lg.stock(res) > 0) and (which != "full" or float(lg.stock(res)) >= NEAR_FULL * maxi(lg.capacity(res), 1)):
				out.append(res)
	return out


func rebuild() -> void:
	if filter != "all" and shown().is_empty():
		filter = "all"
	var list: Array = []
	for f: Array in FILTERS:
		var n: int = shown(f[0]).size()
		if n == 0 and f[0] != "all":
			continue
		list.append({"id": f[0], "name": f[1], "icon": DayKit.goods(f[2]) if f[2] != "" else null, "badge": str(n) if f[0] == "full" else "", "node": "StorageFilter_" + String(f[0])})
	_clear(_tabs)
	_tabs.add_child(DayKit.tabs(list, filter, func(id: String) -> void:
		filter = id
		_scroll.scroll_vertical = 0
		rebuild()))
	_clear(_grid)
	var lg: Logistics = _t.logistics
	var goods: Array[String] = shown()
	if not goods.has(picked):
		var full: Array = goods.filter(func(res: String) -> bool: return lg.stock(res) > 0)
		picked = full[0] if not full.is_empty() else ("" if goods.is_empty() else goods[0])
		amount = 1
	for i in maxi(ceili(goods.size() / float(COLUMNS)), MIN_ROWS) * COLUMNS:
		var cell := StorageCell.new()
		cell.custom_minimum_size.y = CELL_H
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_grid.add_child(cell)
		if i >= goods.size():
			cell.disabled = true
			continue
		var res: String = goods[i]
		cell.show_goods(res, lg.stock(res), lg.capacity(res), int(lg.today_in.get(res, 0)) - int(lg.today_out.get(res, 0)), _mark_of(res))
		cell.pressed.connect(pick.bind(res))
	_show_picked()


## 눈에 띄는 딱지: 가득 · 거의 가득 · 곧 가득 (오늘 들어오는 빠르기로)
func _mark_of(res: String) -> Array:
	var lg: Logistics = _t.logistics
	var cap: int = lg.capacity(res)
	var now: int = lg.stock(res)
	if cap <= 0 or now <= 0:
		return []
	if now >= cap:
		return ["가득", ShopLook.RED]
	if float(now) / cap >= NEAR_FULL:
		return ["거의 가득", Color("d07a22")]
	return ["곧 가득", Color("d07a22")] if _full_in(res) > 0 else []


## 오늘 들어오는 빠르기로 몇 시간 뒤 가득 차나 (SOON_HOURS 안일 때만, 아니면 0)
func _full_in(res: String) -> int:
	var lg: Logistics = _t.logistics
	var rate: float = float(int(lg.today_in.get(res, 0)) - int(lg.today_out.get(res, 0))) / maxf(_t.minute / 60.0, 1.0)
	var left: int = lg.capacity(res) - lg.stock(res)
	if rate <= 0.0 or left <= 0 or left / rate > SOON_HOURS:
		return 0
	return maxi(ceili(left / rate), 1)


func pick(res: String) -> void:
	if picked != res:
		picked = res
		amount = 1
	_show_picked()


func _show_picked() -> void:
	for cell: StorageCell in _grid.get_children():
		cell.set_pressed_no_signal(cell.res != "" and cell.res == picked)
		cell.queue_redraw()
	_fill_side()


# ── 오른쪽 종이 ───────────────────────────────────────

func _fill_side() -> void:
	_clear(_side)
	_note = DayKit.text("", DayKit.NOTE, CozyTheme.GOOD, SIDE_W - 30.0)
	_note.name = "StorageNote"
	_note.visible = false
	if picked == "":
		var none: VBoxContainer = DayKit.empty("아직 쌓아 둔 것이 없습니다.\n벌목장과 채석장을 지으면\n여기에 쌓입니다.", DayKit.goods("wood"))
		none.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_side.add_child(none)
		_side.add_child(_note)
		return
	var lg: Logistics = _t.logistics
	var now: int = lg.stock(picked)
	var cap: int = lg.capacity(picked)
	amount = clampi(amount, 1, maxi(now, 1))
	var head := DayKit.row(12)
	_side.add_child(head)
	head.add_child(DayKit.slot(DayKit.goods(picked), 72.0))
	var words := DayKit.column(3)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(words)
	var title: Label = DayKit.text(Goods.title(picked), DayKit.TITLE)
	title.name = "PickedName"
	words.add_child(title)
	words.add_child(DayKit.text("가진 수 %d / %d%s" % [now, cap, " · %d시간 뒤 가득" % _full_in(picked) if _full_in(picked) > 0 else ""], DayKit.NOTE, CozyTheme.BAD if now >= cap else CozyTheme.INK2))
	var inside := DayKit.column(6)
	var area: ScrollContainer = DayKit.scroll(inside)
	area.name = "StorageInfo"
	_side.add_child(area)
	var use: String = String(ShopScreen.USES.get(picked, MORE_USES.get(picked, "")))
	if use != "":
		inside.add_child(DayKit.text(use, DayKit.BODY, CozyTheme.INK, SIDE_W - 46.0))
	inside.add_child(_flow())
	inside.add_child(DayKit.text("얻는 곳", DayKit.NOTE, CozyTheme.INK2))
	for line: Array in MaterialSources.lines(_t, picked):
		inside.add_child(MaterialLink.source_row(line, true, SIDE_W - 84.0))
	_side.add_child(_note)
	_side.add_child(HSeparator.new())
	_side.add_child(_amount_row(now))
	_side.add_child(_buttons(now))


## 오늘과 7일 흐름: 하루에 는 양은 위로, 준 양은 아래로
func _flow() -> Control:
	var lg: Logistics = _t.logistics
	var got: int = int(lg.today_in.get(picked, 0))
	var used: int = int(lg.today_out.get(picked, 0))
	var box := DayKit.column(2)
	var line := DayKit.row(10)
	box.add_child(line)
	var title := DayKit.text("오늘", DayKit.NOTE, CozyTheme.INK2)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(title)
	if got == 0 and used == 0:
		line.add_child(DayKit.text("그대로", DayKit.NOTE, CozyTheme.INK2))
	if got > 0:
		line.add_child(DayKit.text("들어옴 +%d" % got, DayKit.NOTE, CozyTheme.GOOD))
	if used > 0:
		line.add_child(DayKit.text("나감 −%d" % used, DayKit.NOTE, CozyTheme.BAD))
	var days: Array = (lg.history.get(picked, []) as Array).duplicate()
	days.append(got - used)
	var chart := Week.new()
	chart.values = days.slice(maxi(days.size() - 7, 0))
	chart.custom_minimum_size.y = 64.0
	chart.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(chart)
	return box


func _amount_row(now: int) -> Control:
	var line := DayKit.row(4)
	line.name = "DropRow"
	var less := DayKit.button("−", "plain", _set_amount.bind(amount - 1), "DropMinus")
	var n := DayKit.text(str(amount), DayKit.HEAD)
	n.name = "DropAmount"
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var more := DayKit.button("+", "plain", _set_amount.bind(amount + 1), "DropPlus")
	for c: Control in [less, n, more, DayKit.button("10", "plain", _set_amount.bind(10), "Drop10"), DayKit.button("절반", "plain", _set_amount.bind(maxi(now / 2, 1)), "DropHalf"), DayKit.button("전부", "plain", _set_amount.bind(now), "DropAll")]:
		line.add_child(c)
		if c is Button:
			c.custom_minimum_size.x = 38.0
			(c as Button).disabled = now <= 0
	less.disabled = amount <= 1
	more.disabled = amount >= now
	return line


func _buttons(now: int) -> Control:
	var box := DayKit.column(4)
	var line := DayKit.row()
	var drop_it := DayKit.button("버리기", "danger", ask_drop, "DropButton")
	drop_it.custom_minimum_size = Vector2(96, 42)
	drop_it.disabled = now <= 0
	line.add_child(drop_it)
	if _t.shop.built():  # 상점이 있으면 (C-086): 버리기 전에 팔기
		var sell := DayKit.button("상점에 팔러 가기", "main", func() -> void: shop_requested.emit(), "StorageShop")
		sell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(sell)
		var why: Label = DayKit.block(sell, "" if _t.shop.is_open() else "상점은 06시부터 22시까지 엽니다")
		if why != null:
			box.add_child(why)
	else:
		drop_it.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(line)
	return box


func _set_amount(n: int) -> void:
	amount = clampi(n, 1, maxi(_t.logistics.stock(picked), 1))
	_fill_side()


## [버리기] → 확인 창 (C-071) → [예]면 버림
func ask_drop() -> void:
	if picked == "" or _t.logistics.stock(picked) <= 0:
		return
	var res: String = picked
	var n: int = amount
	ConfirmBox.ask("%s %d%s 버리시겠습니까?" % [Goods.title(res), n, ConfirmBox.obj(str(n))], ["버린 것은 돌아오지 않습니다"], func() -> void:
		drop(res, n), Callable(), {"danger": true})


## 버림 (넘친 물건 창과 같은 함수, C-059). 0 아래로는 안 감
func drop(res: String, n: int) -> void:
	var lg: Logistics = _t.logistics
	var before: int = lg.stock(res)
	lg.discard(res, n)
	var gone: int = before - lg.stock(res)
	rebuild()
	if gone > 0:
		_note.text = "%s %d%s 버렸습니다" % [Goods.title(res), gone, ConfirmBox.obj(str(gone))]
		_note.visible = true
		_shake.call_deferred(res)
	changed.emit()


## 칸이 한 번 흔들림 (격자가 자리를 정한 뒤)
func _shake(res: String) -> void:
	var cell: Control = find_child("Cell_" + res, true, false)
	if cell == null:
		return
	var tw := cell.create_tween()
	var x0: float = cell.position.x
	for dx: float in [4.0, -4.0, 2.0, 0.0]:
		tw.tween_property(cell, "position:x", x0 + dx, 0.04)


func _stores() -> Array:
	return _t.buildings.filter(func(b: Dictionary) -> bool: return String(b.id) == "storehouse" and int(b.days_left) == 0)


func _clear(box: Container) -> void:
	for child in box.get_children():
		box.remove_child(child)  # 새 것이 같은 이름을 쓰게 바로 뺌
		child.queue_free()


# ── 키 ────────────────────────────────────────────────

## Esc · I = 닫기 · 방향키 = 고르기 · Tab = 다음 분류 · Enter = 상점에 팔러 가기
func _unhandled_key_input(event: InputEvent) -> void:
	var view: Viewport = get_viewport()  # 닫으면서 트리에서 빠지면 나중에는 null
	if not event.is_pressed() or ConfirmBox.is_open():
		return
	var step: int = 0
	if event.is_action_pressed("ui_left", true):
		step = -1
	elif event.is_action_pressed("ui_right", true):
		step = 1
	elif event.is_action_pressed("ui_up", true):
		step = -COLUMNS
	elif event.is_action_pressed("ui_down", true):
		step = COLUMNS
	elif event.is_echo():
		return
	elif event.is_action_pressed("ui_cancel") or event.is_action_pressed("open_storage"):
		view.set_input_as_handled()
		UiSounds.cue("cancel")
		close()
		return
	elif event.is_action_pressed("shop_tab"):
		var ids: Array = FILTERS.map(func(f: Array) -> String: return f[0]).filter(func(id: String) -> bool: return id == "all" or not shown(id).is_empty())
		filter = ids[(ids.find(filter) + 1) % ids.size()]
		rebuild()
	elif event.is_action_pressed("ui_accept") and not event.is_action_pressed("time_pause"):
		var sell := find_child("StorageShop", true, false) as Button
		if sell == null or sell.disabled:
			return
		view.set_input_as_handled()
		sell.pressed.emit()
		return
	else:
		return
	view.set_input_as_handled()
	if step != 0:
		_step(step)


func _step(step: int) -> void:
	var goods: Array[String] = shown()
	var next: int = goods.find(picked) + step
	if next < 0 or next >= goods.size():
		return
	pick(goods[next])
	_scroll.ensure_control_visible(_grid.get_child(next) as Control)


## 7일 막대: 하루에 는 만큼 위로 (초록), 준 만큼 아래로 (붉게). 맨 오른쪽이 오늘
class Week:
	extends Control
	var values: Array = []

	func _draw() -> void:
		var font: Font = ThemeDB.fallback_font
		var step: float = size.x / 7.0
		var up: float = 0.0
		var down: float = 0.0
		for v: int in values:
			up = maxf(up, v)
			down = maxf(down, -v)
		var room: float = size.y - 18.0 - (14.0 if up > 0.0 else 0.0) - (14.0 if down > 0.0 else 0.0)
		var unit: float = room / maxf(up + down, 1.0)
		var zero: float = (14.0 if up > 0.0 else 0.0) + up * unit if up + down > 0.0 else size.y - 24.0
		draw_rect(Rect2(size.x - step, 0, step, size.y), Color(CozyTheme.LEMON, 0.6))
		draw_rect(Rect2(0, zero, size.x, 2), CozyTheme.LINE)
		for i in 7:
			var x: float = step * i
			var at: int = i - (7 - values.size())
			draw_string(font, Vector2(x, size.y - 3), "오늘" if i == 6 else "−%d일" % (6 - i), HORIZONTAL_ALIGNMENT_CENTER, step, 13, CozyTheme.INK if i == 6 else CozyTheme.INK3)
			if at < 0 or int(values[at]) == 0:
				draw_rect(Rect2(x + step * 0.5 - 3, zero - 1, 6, 4), CozyTheme.FADED)
				continue
			var v: int = values[at]
			var high: float = maxf(absf(v) * unit, 3.0)
			draw_rect(Rect2(x + 9, zero - high if v > 0 else zero + 2.0, step - 18, high), Color("6fae62") if v > 0 else Color("d9707c"))
			draw_string(font, Vector2(x, zero - high - 3 if v > 0 else zero + high + 13), ("+%d" if v > 0 else "−%d") % absi(v), HORIZONTAL_ALIGNMENT_CENTER, step, 13, CozyTheme.GOOD if v > 0 else CozyTheme.BAD)
