class_name LedgerUi
extends RefCounted
## 금화 장부 화면 (C-186, screens.md 「새벽 결산 창」): 새벽 결산 창 · 태업 사건 창 · 징세소 세율 칩 · 선술집 구인 공고.
## 계산은 WageLedger · GateLogic. 창은 영지 화면의 보고 창(_report_box)을 빌려 씀 (떠 있는 동안 시계가 멈춤).

const SEBAS_RICH: String = "간밤의 사냥과 낮의 땀방울이 꽤 짭짤했습니다, 아가씨. 햇빛만 피하신다면 완벽한 아침이군요."
const SEBAS_THIN: String = "금고가 조금 홀쭉해졌습니다만, 아직 영지민들의 목덜미만큼 바싹 마르진 않았습니다."
const SEBAS_SHORT: String = "불길한 소식입니다, 아가씨. 금고 바닥에서 쥐들이 굶어 죽는 소리가 들립니다."

var scene: Node
var _t: TerritoryLogic
## 결산 창의 「하루 시작」 (고르는 버튼 둘일 땐 null → ui_accept가 안 먹음)
var _go: Button = null
var _bonus: bool = false
var _notice_skill: String = ""


func _init(p_scene: Node, territory: TerritoryLogic) -> void:
	scene = p_scene
	_t = territory


func _box() -> VBoxContainer:
	var box: VBoxContainer = scene._report_box
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
	box.visible = true
	return box


func _label(box: Container, text: String, size: int = 13, color: Color = MoonTheme.INK) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	box.add_child(label)
	return label


func _button(box: Container, id: String, text: String, on_press: Callable) -> Button:
	var button := Button.new()
	button.name = id
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	MoonTheme.style_button(button)
	button.pressed.connect(on_press)
	box.add_child(button)
	return button


func _said(text: String) -> void:
	if text != "":
		scene._log(text)
		scene._prompt.text = text


# ── 새벽 결산 창 ──────────────────────────────────────

## 장부 한 줄: 「• 이름 ······ ±금화」. 0이면 흐리게, 마우스를 올리면 내역
func _row(box: Container, id: String, text: String, amount: int, list: Array = [], total: bool = false) -> void:
	var row := HBoxContainer.new()
	row.name = id
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	var tips: PackedStringArray = []
	for item: Array in list:
		tips.append("%s  %d" % [item[0], int(item[1])])
	row.tooltip_text = "\n".join(tips) if not tips.is_empty() else "없음"
	var color: Color = MoonTheme.INK3 if amount == 0 else MoonTheme.INK
	var left := Label.new()
	left.text = ("▶ " if total else "• ") + text
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var right := Label.new()
	right.name = "Amount"
	right.text = "%+d" % amount if amount != 0 else "0"
	for label: Label in [left, right]:
		label.add_theme_font_size_override("font_size", 13)
		label.add_theme_color_override("font_color", color)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(label)
	if amount != 0:
		right.add_theme_color_override("font_color", MoonTheme.DONE if amount > 0 else MoonTheme.BLOOD_HI)
	box.add_child(row)


static func _detail(flow: Dictionary, line: String) -> Array:
	var list: Array = []
	var d: Dictionary = flow.detail.get(line, {})
	for why: String in d:
		list.append([why, d[why]])
	return list


## 06:00, 새벽 보고 다음 (면접 · 알현보다 먼저). 낼 것이 없으면 바로 then
func show_ledger(then: Callable) -> void:
	_go = null
	if not _t.wages.pending:
		then.call()
		return
	var w: WageLedger = _t.wages
	var y: Dictionary = w.yesterday
	var d: Dictionary = w.dues()
	var income: int = WageLedger.income(y)
	var extra: int = w.bonus_cost(d)
	if _t.gold < int(d.total) + extra:
		_bonus = false
	var out: int = int(d.total) + (extra if _bonus else 0)
	var short: bool = _t.gold < int(d.total)
	var box: VBoxContainer = _box()
	_label(box, "제 %d일 새벽 — 세바스의 영지 결산 장부" % _t.day, 19, MoonTheme.SILVER_HI).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sebas: Label = _label(box, "세바스: 「%s」" % (SEBAS_SHORT if short else (SEBAS_RICH if income >= out else SEBAS_THIN)), 13, FirstDaysUi.SEBAS)
	sebas.name = "LedgerSebas"
	var page := PanelContainer.new()
	page.name = "LedgerPage"
	page.add_theme_stylebox_override("panel", MoonTheme.box(MoonTheme.PARCH2, MoonTheme.LINE, 1, 8))
	box.add_child(page)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	page.add_child(col)
	_label(col, "어제 들어온 돈", 13, MoonTheme.SILVER)
	_row(col, "RowTax", "징세소 세금 (%d명 · %s)" % [_t.book.people.size(), WageLedger.RATE_NAMES[w.rate]], int(y.tax), _detail(y, "tax"))
	_row(col, "RowSale", "상점에 판 돈 (장날 포함)", int(y.sale), _detail(y, "sale"))
	if int(y.contract) > 0:  # 납품 계약 (C-187)
		_row(col, "RowContract", "상인 계약", int(y.contract), _detail(y, "contract"))
	_row(col, "RowOther", "의뢰 · 몸값 · 밤 전리품", int(y.other), _detail(y, "other"))
	_row(col, "RowIncome", "합계", income, [], true)
	_label(col, "어제 그 밖에 쓴 돈", 13, MoonTheme.SILVER)
	_row(col, "RowSpent", "건설 · 연구 · 상점에서 산 것 · 헌금 · 계약금 · 공고", -int(y.spent), _detail(y, "spent"))
	_label(col, "오늘 나갈 돈", 13, MoonTheme.SILVER)
	_row(col, "RowWages", "숙련공 품삯 (%d명)" % d.wage_list.size(), -int(d.wages), d.wage_list)
	_row(col, "RowSups", "감독관 품삯 (%d명)" % d.sup_list.size(), -int(d.sups), d.sup_list)
	_row(col, "RowUpkeep", "큰 건물 유지비 (%d채)" % d.upkeep_list.size(), -int(d.upkeep), d.upkeep_list)
	if int(d.debt) > 0:
		_row(col, "RowDebt", "밀린 품삯", -int(d.debt), d.debt_list)
	if _bonus:
		_row(col, "RowBonus", "웃돈 +50%", -extra, [["품삯에 얹는 돈", extra]])
	_row(col, "RowOut", "합계", -out, [], true)
	col.add_child(HSeparator.new())
	_row(col, "RowNet", "어제 들어온 돈 − 오늘 나갈 돈", income - out, [["들어온 돈", income], ["나갈 돈", out]])
	var safe: Label = _label(col, "• 금고 (지금 → 내고 나면)   %s" % ("%d → %d" % [_t.gold, _t.gold - out] if not short else "%d · %d 모자람" % [_t.gold, out - _t.gold]), 13, MoonTheme.BLOOD_HI if short else MoonTheme.INK)
	safe.name = "LedgerSafe"
	col.add_child(HSeparator.new())
	_label(col, "통치 저울 %+d %s   |   의심 %d %s   |   식량 %d (오늘 먹을 양 약 %d)" % [_t.rule_scale, _t.secret.scale_name(), _t.suspicion, _t.secret.stage_name(), _t.food, _t.food_need()], 13)
	if _t.shop.market.news() != "":  # 시세가 바뀐 날 · 장날 (C-187)
		_label(col, _t.shop.market.news(), 13, MoonTheme.SILVER_HI).name = "LedgerMarket"
	var check := Button.new()
	check.name = "LedgerBonus"
	check.toggle_mode = true
	check.text = "[%s]  오늘은 웃돈 +50%% (금화 %d)" % ["✓" if _bonus else "   ", extra]
	MoonTheme.style_button(check)
	check.tooltip_text = "품삯에 절반을 더 얹어 줌: 유급 영지민 기분 +%d (3일) · 저울 +1" % _t.rules.wage_bonus_mood
	check.focus_mode = Control.FOCUS_NONE
	check.button_pressed = _bonus
	check.disabled = extra <= 0 or _t.gold < int(d.total) + extra
	check.toggled.connect(func(on: bool) -> void:
		_bonus = on
		show_ledger(then))
	box.add_child(check)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	if not short:
		_go = _button(row, "LedgerGo", "하루 시작", func() -> void: _settle("pay", then))
		_go.custom_minimum_size = Vector2(160, 34)
		return
	var debt: Button = _button(row, "LedgerDebt", "외상", func() -> void: _settle("debt", then))
	debt.tooltip_text = "낼 수 있는 만큼 내고 (유지비 먼저) 나머지는 빚으로. 못 받은 사람 기분 %d · 의심 +%d\n빚이 생긴 지 %d일째 새벽에도 남아 있으면 태업" % [_t.rules.wage_unpaid_mood, _t.rules.wage_unpaid_suspicion, _t.rules.strike_after_days]
	var squeeze: Button = _button(row, "LedgerSqueeze", "피의 압박", func() -> void: _settle("squeeze", then))
	squeeze.tooltip_text = "「…품삯 얘기를 꺼낸 자는 영주님 침실로 오라 하셨습니다.」\n오늘 품삯과 빚을 없앰 · 저울 %d · 유급 영지민 기분 %d (3일). 유지비는 낼 수 있는 만큼" % [_t.rules.wage_squeeze_scale, _t.rules.wage_squeeze_mood]
	for b: Button in [debt, squeeze]:
		b.custom_minimum_size = Vector2(140, 34)


func _settle(choice: String, then: Callable) -> void:
	_go = null
	for line in _t.wages.settle(choice, _bonus):
		_said(line)
	_bonus = false  # 웃돈은 매일 다시 꺼짐
	scene._report_box.visible = false
	scene._refresh()
	then.call()


## ui_accept (Enter · Space): 「하루 시작」. 눌렀으면 true
func accept() -> bool:
	if not is_instance_valid(_go) or not _go.is_visible_in_tree():
		return false
	_go.pressed.emit()
	return true


# ── 태업 사건 창 ──────────────────────────────────────

func show_strike() -> void:
	var w: WageLedger = _t.wages
	var leader: Dictionary = _t.book.by_id(int(w.strike.leader))
	var names: Array = w.strikers().map(func(p: Dictionary) -> String: return String(p.name))
	var debt: int = w.total_debt()
	var box: VBoxContainer = _box()
	_label(box, "낮 사건 · 태업 ✊", 20, FirstDaysUi.PURPLE)
	_label(box, "%s %s에 모여 섰습니다. (%s)\n%s: 「손은 둘인데 품삯은 이틀째 하나도 없습니다.」" % ["일을 멈춘 영지민이", "광장" if not scene._plaza().is_empty() else "영주 집 앞", " · ".join(names), leader.get("name", "앞장선 사람")], 14)
	var pay: Button = _button(box, "StrikePay", "밀린 품삯을 다 준다  (금화 %d · 모인 사람 기분 +%d)" % [debt, _t.rules.strike_pay_mood], _answer.bind("pay"))
	pay.disabled = _t.gold < debt
	if pay.disabled:
		pay.tooltip_text = "금화가 모자랍니다"
	_button(box, "StrikeRest", "하루 쉬게 한다  (오늘 일 안 함 · 빚은 그대로 · 저울 +%d)" % _t.rules.strike_rest_scale, _answer.bind("rest"))
	var gallows: bool = _t.count_built("gallows") > 0
	_button(box, "StrikeShow", "%s  (바로 일터로 · 저울 %d · 모인 사람 기분 %d)" % ["교수대 구경" if gallows else "본보기로 꾸짖는다", _t.rules.strike_gallows_scale if gallows else _t.rules.strike_scold_scale, _t.rules.strike_gallows_mood], _answer.bind("show"))


func _answer(choice: String) -> void:
	_said(_t.wages.answer_strike(choice))
	scene._report_box.visible = false
	scene._refresh()


# ── 건물 창: 징세소 세율 · 선술집 구인 공고 ───────────

func tax_section() -> Control:
	var w: WageLedger = _t.wages
	var r: TerritoryRules = _t.rules
	var col := VBoxContainer.new()
	col.name = "TaxRate"
	_label(col, "세율", 14)
	var row := HFlowContainer.new()
	col.add_child(row)
	var keep: String = w.rate
	for key: String in WageLedger.RATE_NAMES:
		w.rate = key  # 세율마다 하루 세금을 미리 셈
		var per_day: float = 0.0
		for b in _t.buildings:
			if b.id == "tax_office" and b.days_left == 0:
				per_day += float(_t.daily_yield(b).get("gold", 0.0)) * _t.edict_production_mult()
		var chip: Button = _button(row, "Tax_" + key, String(WageLedger.RATE_NAMES[key]), func() -> void:
			w.rate = key
			scene._refresh())
		chip.disabled = keep == key or scene._day_done
		chip.tooltip_text = "영지민 %d명 · 하루 약 +%d" % [_t.book.people.size(), roundi(per_day)] + String({"light": "\n%d일 이어지면 저울 +%d" % [r.tax_light_days, r.tax_light_scale],
			"heavy": "\n매일 저울 %d · 영지민 모두 기분 %d 「세금이 무거움」" % [r.tax_heavy_scale, r.tax_heavy_mood]}.get(key, ""))
		if keep == key:
			chip.text = "✓ " + chip.text
	w.rate = keep
	return col


func notice_section() -> Control:
	var gate: GateLogic = _t.gate
	var r: TerritoryRules = _t.rules
	var col := VBoxContainer.new()
	col.name = "HireNotice"
	_label(col, "구인 공고 (하루 한 번)" if gate.notice_limit() == 1 else "구인 공고 (오늘 %d / %d번)" % [gate.notices_today(), gate.notice_limit()], 14)
	var pick := OptionButton.new()
	pick.name = "NoticeSkill"
	pick.focus_mode = Control.FOCUS_NONE
	pick.add_item("솜씨 안 고름")
	var ids: Array[String] = [""]
	for id: String in ResidentBook.SKILL_IDS:
		pick.add_item("%s ★2 이상 한 명 (+%d)" % [_t.book.table.skills.get(id, id), r.hire_notice_skill_cost])
		ids.append(id)
	pick.select(maxi(ids.find(_notice_skill), 0))
	pick.item_selected.connect(func(i: int) -> void:
		_notice_skill = ids[i]
		scene._refresh())
	col.add_child(pick)
	var why: String = gate.notice_block(_notice_skill)
	var post: Button = _button(col, "NoticePost", "구인 공고 (금화 %d)" % gate.notice_cost(_notice_skill), func() -> void:
		_said(gate.post_notice(_notice_skill))
		scene._refresh())
	post.disabled = why != "" or scene._day_done
	var people: Array[int] = gate.notice_people(gate.notices_today())
	post.tooltip_text = why if why != "" else "%d시간 안에 성문에 지원자 %d~%d명. %d%%는 숙련 지원자 (계약금 %d)" % [r.hire_notice_hours, people[0], people[1], roundi(gate.notice_skilled() * 100), r.skilled_signing_fee]
	if gate.notice_at >= 0 and gate.notice_day == _t.day:
		_label(col, "공고를 붙였습니다. 곧 성문에 사람이 옵니다.", 12, MoonTheme.INK2)
	return col
