extends Control
## 귀환 보상 화면 (rewards.md 3장, C-055): 밤의 전리품 3장 중 1장 (최소 1장은 칙령, 포고 · 칙령 다듬기도 섞임).
## 칸이 차면 서랍으로, 서랍도 차면 하나를 불태운다 (피 +10). 같은 칙령을 또 고르면 「+」. 다시 뽑기 피 20 · 건너뛰기 금화 20.
## 규칙과 상태는 RunState가 들고, 여기서는 보여주기와 입력만 한다.

const MENU_SCENE: String = "res://scenes/ui/title.tscn"

const GRADE_NAMES: Dictionary = {
	BattleTypes.Grade.COMMON: "일반",
	BattleTypes.Grade.UNCOMMON: "고급",
	BattleTypes.Grade.RARE: "희귀",
	BattleTypes.Grade.UNIQUE: "유니크",
}
## 등급 색 (C-115): 일반 회색 · 고급 하늘색 · 희귀 금색 · 유니크 붉은 금 (+ 반짝임)
const GRADE_COLORS: Dictionary = {
	BattleTypes.Grade.COMMON: Color(0.78, 0.78, 0.8),
	BattleTypes.Grade.UNCOMMON: Color(0.45, 0.8, 1.0),
	BattleTypes.Grade.RARE: Color(1.0, 0.8, 0.3),
	BattleTypes.Grade.UNIQUE: Color(1.0, 0.5, 0.25),
}
const GOLD_BORDER: Color = Color(1.0, 0.8, 0.3)
## 종류 띠 (C-115): 아이콘 · 이름 · 색
const KIND_BANDS: Dictionary = {
	"edict": ["📜", "칙령", Color(0.55, 0.35, 0.8)],
	"decree": ["📢", "포고", Color(0.75, 0.25, 0.25)],
	"refine": ["🔨", "칙령 다듬기", Color(0.4, 0.5, 0.6)],
	"blueprint": ["📐", "설계도", Color(0.55, 0.4, 0.25)],
	"trinket": ["💍", "장신구", Color(0.2, 0.6, 0.6)],
	"visitor": ["👤", "찾아온 사람", Color(0.3, 0.6, 0.3)],
	"skill": ["⭐", "레벨업 스킬", Color(0.35, 0.6, 0.85)],
}
const CARD_SIZE: Vector2 = Vector2(196, 262)
const FLIP_SECONDS: float = 0.16

var _run: RunState

var _title: Label
## 창고의 피 · 금화 (오른쪽 위)
var _have: HBoxContainer
## 지금 할 일 큰 글 (「전리품 한 장을 고르세요」)
var _head: Label
## 그날 밤 전리품 그림 칸 줄 (C-094)
var _loot_row: VBoxContainer
var _party_box: HBoxContainer
var _prompt: Label
var _choices: VBoxContainer
## 카드 아래 버튼 줄 (모두 뒤집기 · 다시 뽑기 · 건너뛰기)
var _actions: HBoxContainer


func _ready() -> void:
	_run = GameState.run
	_build_ui()
	if _run == null:
		_prompt.text = "진행 중인 게임이 없다."
		_add_choice("메뉴로", "", _go_menu)
		return
	_refresh_title()
	_refresh_loot()
	_refresh_party()
	if _run.picks_left <= 0:
		_after_pick("이긴 전투가 없어 칙령을 내릴 거리가 없다." if not _run.oath_story else "오늘 밤은 여기까지입니다. 칙령을 내릴 만한 전리품은 아직 없습니다.")
		return
	GameState.first("first_spoils")  # 처음 전리품 (C-061)
	_show_offer()


# ── 흐름 ──────────────────────────────────────────────

func _show_offer(note: String = "") -> void:
	var offer: Array[Dictionary] = _run.make_spoils_offer()
	var head: String = ("%s 쓰러뜨렸다 — 한 번 더 고른다. " % BattleTypes.josa(String(_run.gatekeeper_tonight), "을", "를") if _run.is_field() else "보스를 잡았다 — 한 번 더 고른다. ") if _run.is_bonus_pick() else ""
	if not _run.quest_spoil_now.is_empty():  # 퀘스트 전리품 (C-141): 💀4는 금색 1장 보장
		head = "퀘스트 보상 — %s %s. " % [String(_run.quest_spoil_now.title), QuestRewards.skulls(int(_run.quest_spoil_now.grade))]
	var more: String = "앞으로 %d번 고릅니다." % _run.picks_left if _run.picks_left > 1 else ""
	_clear("%s%s%s" % [note, head, more], "%s 한 장을 고르세요" % ("퀘스트 전리품" if not _run.quest_spoil_now.is_empty() else "밤의 전리품"))
	if offer.is_empty():
		_prompt.text = "더 고를 것이 없다."
		_prompt.visible = true
	var cards: Array[Dictionary] = []
	for info: Dictionary in offer:
		var face: Dictionary = spoil_face(info)
		face["name"] = "Spoil_" + String(info.entry).replace(":", "_")
		face["tooltip"] = String(info.text)
		face["on_pick"] = _pick.bind(info)
		cards.append(face)
	_card_row(cards)
	var have: int = _run.territory.blood if _run.territory != null else _run.blood
	var reroll: Button = _side_choice("다시 뽑기 (피 %d)" % _run.plan.edict_reroll_blood, "3장을 새로 뽑는다 (가진 피 %d)" % have, _reroll)
	reroll.name = "Reroll"
	reroll.disabled = have < _run.plan.edict_reroll_blood
	_side_choice("건너뛰기 (금화 +%d)" % _run.plan.edict_skip_gold, "이번엔 아무것도 받지 않는다", _skip).name = "Skip"


## 전리품 카드 앞면 (C-115): {kind, grade, title, body}
func spoil_face(info: Dictionary) -> Dictionary:
	var kind: String = String(info.kind)
	var title: String = String(info.name)
	var body: String = String(info.text)
	match kind:
		"edict":
			var card: CardData = info.card
			if card != null:
				title = card.display_name + (" → 「+」" if info.plus else "")
				var special: String = "  · " + CardData.SPECIAL_NAMES[card.special] if card.special != CardData.Special.NONE else ""
				body = "%s %s%s\n\n%s" % [card.when_icon(), card.tag_text(), special, card.effect_text]
				var mark: String = _run.edict_scale_mark(card.id) if _run != null else ""
				if mark != "":  # 통치 저울 쪽이라 잘 나온 카드 (C-160): 구석에 작은 ☠ / ♥
					title = "%s %s" % [mark, title]
		"decree":
			body += "\n\n(한 번 쓰는 즉시 효과 · 서랍 차지)"
		"blueprint":
			body = "그 건물을 지을 수 있음 (영지에 하나)\n\n" + body
		"trinket":
			title += " → 「+」" if info.plus else ""
	return {"kind": kind, "grade": spoil_grade(info), "title": title, "body": body}


## 전리품 한 장의 등급 (C-115). 칙령 · 장신구는 자기 등급, 나머지는 표시용
## 포고 일반 · 다듬기 · 설계도 · 숙련 일꾼 · 감독감 ★2 고급 · 모험가감 ★3 희귀 · 장인 유니크
func spoil_grade(info: Dictionary) -> int:
	var entry: String = String(info.entry)
	match String(info.kind):
		"edict":
			var card: CardData = info.card
			return card.grade if card != null else BattleTypes.Grade.COMMON
		"decree":
			return BattleTypes.Grade.COMMON
		"refine", "blueprint":
			return BattleTypes.Grade.UNCOMMON
		"trinket":
			var data: EquipmentData = load("res://data/equipment/%s.tres" % String(info.id)) as EquipmentData
			return data.grade if data != null else BattleTypes.Grade.UNCOMMON
		"visitor":
			var id: String = String(info.id)
			if id == "sup" or id == "hunter":
				return BattleTypes.Grade.RARE if int(entry.get_slice(":", 2)) >= 3 else BattleTypes.Grade.UNCOMMON
			return BattleTypes.Grade.UNIQUE if entry.get_slice_count(":") > 2 else BattleTypes.Grade.UNCOMMON
	return BattleTypes.Grade.COMMON


## 전리품 카드 클릭 → 확인 창 (C-071 ④). [아니오]면 다시 고름
func _pick(info: Dictionary) -> void:
	var entry: String = info.entry
	var notes: Array[String] = []
	if _run.spoil_needs_target(entry):
		notes.append("다듬을 칙령을 다음에 고릅니다" if info.kind == "refine" else "칙령 칸과 서랍이 꽉 차 하나를 불태우거나 버려야 합니다")
	elif info.kind == "edict" and not info.plus and _run.edicts.size() >= _run.edict_slots():
		notes.append("칙령 칸이 차서 서랍으로 갑니다")
	ConfirmBox.ask("「%s」%s 가져가시겠습니까?" % [String(info.name), ConfirmBox.obj(String(info.name))], notes, _pick_now.bind(info))


func _pick_now(info: Dictionary) -> void:
	var entry: String = info.entry
	if _run.spoil_needs_target(entry):
		_ask_target(info)
		return
	_run.pick_spoil(entry)
	_after_pick(_picked_text(info, ""))


func _picked_text(info: Dictionary, target: String) -> String:
	match String(info.kind):
		"edict":
			if info.plus:
				return "%s 「+」로 강해졌다." % BattleTypes.josa("「%s」" % info.name, "이", "가")
			return "칙령을 얻었다: 「%s」%s" % [info.name, "" if _run.edicts.has(String(info.id)) else " (서랍으로)"]
		"decree":
			return "포고 %s 서랍에 넣었다. (해 질 녘에 쓸 수 있음)" % BattleTypes.josa("「%s」" % info.name, "을", "를")
		"refine":
			return "칙령 다듬기: 「%s」 → 「+」" % _entry_name(target)
	return ""


## 대상 고르기: 칙령 다듬기면 「+」할 칙령, 자리가 없으면 불태울 칙령 · 포고
func _ask_target(info: Dictionary) -> void:
	var entry: String = info.entry
	if info.kind == "refine":
		_clear("고른 칙령의 효과가 %s배가 됩니다." % str(_run.plan.edict_plus_mult), "다듬을 칙령을 고르세요")
		for card_id: String in _run.refine_targets():
			_add_choice("「%s」 다듬기" % _entry_name(card_id), _entry_tip(card_id), _pick_target.bind(info, card_id)).name = "Refine_" + card_id
	else:
		_clear("%s 받으려면 하나를 불태워야 한다. (피 +%d)" % [BattleTypes.josa("「%s」" % info.name, "을", "를"), _run.plan.edict_burn_blood], "칙령 칸과 서랍이 가득 찼습니다")
		var burnable: Array[String] = []
		if info.kind == "edict":
			burnable.append_array(_run.edicts)
		burnable.append_array(_run.edict_set.drawer)
		for old: String in burnable:
			_add_choice("「%s」 불태우기 (피 +%d)" % [_entry_name(old), _run.plan.edict_burn_blood], _entry_tip(old), _pick_target.bind(info, old)).name = "Burn_" + old.replace(":", "_")
		_add_choice("새로 받은 「%s」 버리기" % info.name, "지금 그대로 둔다", _discard.bind(info))
	_add_choice("◂ 다시 보기", "", _show_offer)


func _pick_target(info: Dictionary, target: String) -> void:
	var burned: bool = info.kind != "refine"
	var burn_name: String = _entry_name(target)
	if not _run.pick_spoil(String(info.entry), target):
		_show_offer("고르지 못했다. ")
		return
	_refresh_title()
	_after_pick(("%s 불태움 (피 +%d). " % [BattleTypes.josa("「%s」" % burn_name, "을", "를"), _run.plan.edict_burn_blood] if burned else "") + _picked_text(info, target))


func _discard(info: Dictionary) -> void:
	_run.discard_edict()
	_after_pick("%s 받지 않았다." % BattleTypes.josa("「%s」" % info.name, "은", "는"))


## 칙령 id · "decree:id" → 이름
func _entry_name(entry: String) -> String:
	if EdictSet.is_decree(entry):
		return "포고 " + String(_run.plan.decrees.get(entry.trim_prefix(EdictSet.DECREE_PREFIX), {}).get("name", entry))
	var card: CardData = RunState.load_edict(entry)
	return (card.display_name if card != null else entry) + (" +" if _run.edict_set.is_plus(entry) else "")


func _entry_tip(entry: String) -> String:
	if EdictSet.is_decree(entry):
		return String(_run.plan.decrees.get(entry.trim_prefix(EdictSet.DECREE_PREFIX), {}).get("text", ""))
	var card: CardData = RunState.load_edict(entry)
	return card.effect_text if card != null else ""


func _reroll() -> void:
	if _run.reroll_edict():
		_refresh_title()
		_show_offer("피 %d로 다시 뽑았다. " % _run.plan.edict_reroll_blood)


func _skip() -> void:
	_run.skip_edict()
	_refresh_title()
	_after_pick("이번엔 칙령을 내리지 않았다. (금화 +%d)" % _run.plan.edict_skip_gold)


func _after_pick(text: String) -> void:
	_refresh_title()
	_refresh_party()
	if _run.picks_left > 0:
		_show_offer(text + " ")
		return
	if _run.is_field() and _run.quests != null and not _run.start_quest_spoil().is_empty():  # 퀘스트 전리품 (C-141): 밤의 전리품 다음
		_show_offer(text + " ")
		return
	if _run.is_field() and _run.quests != null and not _run.quests.recruits.is_empty():  # 「찾아온 사람들」 (C-141 6-4)
		_show_recruit_pick(text)
		return
	if _show_skill_pick(text):
		return
	text = _take_skill_notes(text)
	if _run.territory != null and _run.has_next_night():
		# 필드 모드: 새벽 영지 설계 → 낮 → 해 질 녘 출발은 영지 화면에서
		_clear(text, "새벽이 밝아 옵니다")
		_main_choice("새벽: 영지로 ▶", "건설·동료 배치 → 낮 시작", _go_territory)
		return
	_run.finish_return()
	if _run.is_finished():
		_clear(text + "\n\n%s 끝! 여기까지가 1단계예요. 모은 피 %d" % [_run.plan.title, _run.blood])
		GameState.delete_save()
		_add_choice("메뉴로", "", _finish_run)
		return
	GameState.save_run()
	_clear(text + "\n\n낮이 지나고 다시 해가 진다. (자동 저장됨)")
	var where: String = "검은 숲" if _run.is_field() else _run.current_encounter().title
	_main_choice("%d일 밤 출발 ▶" % _run.current_day(), where, _go_battle)
	_add_choice("메뉴로", "", _go_menu)


# ── 레벨업 스킬 (skill-cards.md 4장): 칙령 다음에 모아서 ─────────

## 고를 레벨업 스킬이 있으면 보여 주고 true
func _show_skill_pick(note: String) -> bool:
	var pick: Dictionary = _run.next_skill_pick()
	if pick.is_empty():
		return false
	note = _take_skill_notes(note)
	var unit_id: String = pick.unit_id
	var who: String = _run.roster()[unit_id].display_name
	var room: String = "장착 %d칸" % _run.lord_equip_slots() if unit_id == "lord" else "칸 %d/%d" % [_run.cards_of(unit_id).size(), _run.card_slots(unit_id)]
	_title.text = "레벨업 — %s Lv%d" % [who, int(pick.level)]  # 전리품 다음 순서를 분명히 (C-115)
	_clear(("%s\n%s" % [note, room]).strip_edges(), "%s Lv%d, 배울 것 하나를 고르세요" % [who, int(pick.level)])
	GameState.first("first_levelup")  # 처음 레벨업 스킬 고르기 (C-061)
	var band: String = "레벨업 스킬 · %s Lv%d" % [who, int(pick.level)]
	var cards: Array[Dictionary] = []
	for skill_id: String in pick.ids:
		if not skill_id.begins_with("perk:") and not skill_id.begins_with("refine_"):
			var skill: SkillData = RunState.load_card(skill_id)
			var path: String = String(_run.pick_text(unit_id, skill_id).path)
			cards.append({"kind": "skill", "band": band, "grade": skill.grade, "name": "Skill_" + skill_id, "tooltip": skill.description,
				"title": ("[%s] " % path if path != "" else "") + skill.display_name, "body": _skill_body(skill), "on_pick": _choose_skill.bind(skill)})
			continue
		var info: Dictionary = _run.pick_text(unit_id, skill_id)  # 특기 · 카드 다듬기 (C-056)
		cards.append({"kind": "skill", "band": band, "grade": BattleTypes.Grade.NONE, "name": "Skill_" + skill_id.replace(":", "_"), "tooltip": "",
			"title": String(info.name), "body": String(info.text), "on_pick": func() -> void:
				_run.choose_skill(skill_id)
				_after_pick("%s: %s (%s)" % [who, info.name, info.text])})
	_card_row(cards)
	if unit_id != "lord" and _run.pending_picks(unit_id) >= 2:  # 늦게 합류한 동료의 지나간 고르기 (C-122): 한 번에 넘기기
		var story: Button = _side_choice("사연대로 정하기", "%s의 남은 고르기 %d개를 어울리는 방향으로 모두 자동으로 정합니다" % [who, _run.pending_picks(unit_id)], func() -> void:
			var said: PackedStringArray = _run.auto_pick_by_story(unit_id)
			_after_pick("%s: 사연대로 정했다 (%s)" % [who, " · ".join(said)]))
		story.name = "StoryPick"
	return true


## 레벨업 스킬 클릭 → 확인 창 (C-071 ③). [아니오]면 다시 고름
func _choose_skill(skill: SkillData) -> void:
	var unit_id: String = _run.skill_offer.unit_id
	var who: String = _run.roster()[unit_id].display_name
	var notes: Array[String] = []
	if _run.slots_full(unit_id):
		notes.append("스킬 칸이 차서 하나를 잊어야 합니다")
	ConfirmBox.ask("%s의 스킬로 「%s」%s 고르시겠습니까?" % [who, skill.display_name, ConfirmBox.obj(skill.display_name)], notes, _choose_skill_now.bind(skill))


func _choose_skill_now(skill: SkillData) -> void:
	var unit_id: String = _run.skill_offer.unit_id
	var who: String = _run.roster()[unit_id].display_name
	if _run.slots_full(unit_id):
		_clear("%s 배우려면 하나를 잊어야 한다." % BattleTypes.josa("「%s」" % skill.display_name, "을", "를"), "%s의 스킬 칸이 가득 찼습니다" % who)
		for old_id: String in _run.cards_of(unit_id):
			var old: SkillData = RunState.load_card(old_id)
			_add_choice("「%s」 잊기" % old.display_name, old.description, func() -> void:
				_run.choose_skill(skill.id, old.id)
				_after_pick("%s: 「%s」 잊음 → 「%s」 배움" % [who, old.display_name, skill.display_name]))
		_add_choice("새 스킬 「%s」 버리기" % skill.display_name, "지금 스킬 그대로", func() -> void:
			_run.discard_skill_pick()
			_after_pick("%s: %s 배우지 않았다." % [who, BattleTypes.josa("「%s」" % skill.display_name, "은", "는")]))
		_add_choice("◂ 다시 보기", "", func() -> void: _show_skill_pick(""))
		return
	_run.choose_skill(skill.id)
	var equipped: String = " (장착)" if unit_id == "lord" and _run.lord_equipped().has(skill.id) else (" (장착 칸이 차서 낮 상태창에서 바꿀 수 있음)" if unit_id == "lord" else "")
	_after_pick("%s 새로 배움: 「%s」%s" % [who, skill.display_name, equipped])


## 저절로 처리된 레벨업 (후보 1개 · 다 배움) 줄을 붙이고 비움
func _take_skill_notes(text: String) -> String:
	if _run.skill_notes.is_empty():
		return text
	text += "
" + "
".join(_run.skill_notes)
	_run.skill_notes.clear()
	return text


## 레벨업 스킬 카드 앞면 글: 비용 · 대기 · 무게 · 조건 줄 + 설명
func _skill_body(skill: SkillData) -> String:
	var parts: String = _skill_parts(skill)
	return (parts + "\n\n" if parts != "" else "") + skill.description


func _skill_parts(skill: SkillData) -> String:
	var parts: PackedStringArray = []
	if skill.cost_label() != "":
		parts.append(skill.cost_label())
	if skill.cooldown_sec > 0.0:
		parts.append(("재사용 %s초" if skill.owner == "lord" else "대기 %s초") % BattleOutcome._sec(skill.cooldown_sec))
	if skill.owner == "lord" and skill.cost_type != BattleTypes.Cost.CARRIED_BLOOD:
		parts.append("무게 %d" % skill.weight)
	if skill.owner != "lord":
		parts.append(condition_text(skill))
	return " · ".join(parts)


## 동료 스킬이 켜지는 조건을 읽을 수 있는 말로
static func condition_text(skill: SkillData) -> String:
	match skill.ai_condition:
		BattleTypes.AiCondition.ALLY_HP_BELOW:
			return "아군 HP %s%% 이하" % skill.ai_value
		BattleTypes.AiCondition.LORD_HP_BELOW:
			return "영주 HP %s%% 이하" % skill.ai_value
		BattleTypes.AiCondition.ENEMY_COUNT_FROM:
			return "적 %s명 이상" % skill.ai_value
		BattleTypes.AiCondition.ENEMY_HP_BELOW:
			return "HP %s%% 이하인 적" % skill.ai_value
		BattleTypes.AiCondition.TARGET_HAS:
			var status: int = BattleTypes.STATUS_IDS.get(skill.ai_value, -1)
			return "%s 걸린 적" % BattleTypes.STATUS_NAMES.get(status, skill.ai_value)
		BattleTypes.AiCondition.ENEMY_CASTING:
			return "예고 바를 띄운 적"
		BattleTypes.AiCondition.LORD_TARGETED:
			return "예고 바가 영주를 노릴 때"
		BattleTypes.AiCondition.ENEMY_FLEEING:
			return "도망치는 적"
	return "언제나"


func _go_territory() -> void:
	if GameState.trial:  # 새 이야기 시험판 (C-228): 2일 낮은 아직 없음
		add_child(TrialEnd.new())
		return
	_run.reward_pending = false
	GameState.save_dawn()  # 귀환한 새벽 자동 저장 (field.md 6장): 밤에 쓰러지면 여기로
	get_tree().change_scene_to_file(GameState.TERRITORY_SCENE)


func _go_battle() -> void:
	get_tree().change_scene_to_file(GameState.run_scene())


func _go_menu() -> void:
	get_tree().change_scene_to_file(MENU_SCENE)


func _finish_run() -> void:
	GameState.end_run()
	_go_menu()


# ── 표시 ──────────────────────────────────────────────

func _refresh_title() -> void:
	var blood: int = _run.territory.blood if _run.territory != null else _run.blood
	var gold: int = _run.territory.gold if _run.territory != null else _run.gold
	_title.text = "%d일 밤 귀환" % _run.current_day()
	for child in _have.get_children():
		child.queue_free()
	_have.add_child(NightReport.amount("blood", blood, "창고의 피"))
	_have.add_child(NightReport.amount("gold", gold, "가진 금화"))


## 그날 밤 전리품 합계 = 그림 칸 줄 (C-094). 새벽 손실이 있으면 손실 전 수에서 빨갛게 줄어듦
func _refresh_loot() -> void:
	for child in _loot_row.get_children():
		child.queue_free()
	var gained: Dictionary = _run.last_night.get("gained", {})
	var before: Dictionary = _run.last_night.get("before_loss", {})
	var entries: Array[Dictionary] = []
	for key: String in gained:
		if key in ["exp", "residents"] or int(gained[key]) <= 0:
			continue
		var entry: Dictionary = {"id": key, "count": int(gained[key])}
		if before.has(key):
			entry["before"] = int(before[key])
		entries.append(entry)
	_loot_row.get_parent().get_parent().visible = not entries.is_empty() or _run.night_wins > 0
	var head := MoonTheme.head_label("오늘 밤 얻은 것" + (" · 이긴 전투 %d" % _run.night_wins if _run.night_wins > 0 else ""), 13)
	_loot_row.add_child(head)
	if _run.last_night.get("dawn_loss", false):
		var loss := Label.new()
		loss.text = "해가 뜬 뒤라 짐의 일부를 잃었습니다"
		loss.add_theme_font_size_override("font_size", 13)
		loss.add_theme_color_override("font_color", MoonTheme.BLOOD_HI)
		_loot_row.add_child(loss)
	if not entries.is_empty():
		_loot_row.add_child(LootGrid.build(entries))


func _refresh_party() -> void:
	for child in _party_box.get_children():
		child.queue_free()
	var team: Dictionary = _run.roster()
	for unit_id: String in team:
		_party_box.add_child(NightReport.member(_run, unit_id, team[unit_id]))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_party_box.add_child(gap)
	_party_box.add_child(_edict_summary())


## 오른쪽 아래: 끼운 칙령 이름과 서랍 수. 자세한 글은 마우스를 올리면
func _edict_summary() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.name = "EdictSummary"
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	box.tooltip_text = "\n".join(edict_lines(_run))
	var names: PackedStringArray = []
	for card_id: String in _run.edicts:
		names.append(_entry_name(card_id))
	for row: Array in [["칙령 %d/%d칸 · 서랍 %d/%d" % [_run.edicts.size(), _run.edict_slots(), _run.edict_set.drawer.size(), _run.drawer_slots()], MoonTheme.INK2],
			[", ".join(names) if not names.is_empty() else "아직 끼운 칙령이 없습니다", MoonTheme.INK3 if names.is_empty() else MoonTheme.INK]]:
		var label := Label.new()
		label.text = String(row[0])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		label.add_theme_font_size_override("font_size", 13)
		label.add_theme_color_override("font_color", row[1])
		box.add_child(label)
	return box


## 칙령 칸 · 서랍 · 태그 줄 (해 질 녘 화면도 씀)
static func edict_lines(run: RunState) -> PackedStringArray:
	var lines: PackedStringArray = ["칙령 %d/%d칸" % [run.edicts.size(), run.edict_slots()]]
	for i in run.edicts.size():
		var card_id: String = run.edicts[i]
		var card: CardData = RunState.load_edict(card_id)
		if card == null:
			continue
		var copy: String = ""
		if card_id == EdictSet.MIRROR:
			var left: CardData = RunState.load_edict(run.edicts[i - 1]) if i > 0 else null
			copy = " → 「%s」 복사" % left.display_name if left != null and left.id != EdictSet.MIRROR else " (왼쪽 칸이 없어 쉼)"
		var growth: String = ""
		if card.special == CardData.Special.GROWTH:
			growth = " [쌓임 %s / %s]" % [str(snappedf(run.edict_value(card_id), 0.1)), str(card.value2 * (run.plan.edict_plus_mult if run.edict_set.is_plus(card_id) else 1.0))]
		lines.append("%d. %s%s %s %s%s%s\n    %s" % [i + 1, card.display_name, " +" if run.edict_set.is_plus(card_id) else "", card.when_icon(), card.tag_text(), copy, growth, card.effect_text])
	lines.append("서랍 %d/%d" % [run.edict_set.drawer.size(), run.drawer_slots()])
	for entry: String in run.edict_set.drawer:
		if EdictSet.is_decree(entry):
			var decree: Dictionary = run.plan.decrees.get(entry.trim_prefix(EdictSet.DECREE_PREFIX), {})
			lines.append("· 📢 %s — %s" % [decree.get("name", entry), decree.get("text", "")])
		else:
			var card: CardData = RunState.load_edict(entry)
			if card != null:
				lines.append("· 📜 %s%s %s" % [card.display_name, " +" if run.edict_set.is_plus(entry) else "", card.tag_text()])
	var counts: Dictionary = run.edict_tag_counts()
	var tags: PackedStringArray = []
	for tag: String in CardData.TAG_NAMES:
		var n: int = int(counts.get(tag, 0))
		tags.append("%s %s %d%s" % [CardData.TAG_ICONS[tag], CardData.TAG_NAMES[tag], n, " ★★★" if n >= 6 else (" ★★" if n >= 4 else (" ★" if n >= 2 else ""))])
	lines.append("태그: " + " · ".join(tags) + "  (2 · 4 · 6장 보너스)")
	return lines


# ── 카드 (C-115): 뒷면으로 깔림 → 누르면 접혔다 펴지며 뒤집힘 (떠돌이 카드와 같은 연출) ──

## cards: {name, kind, band (없으면 종류 이름), grade, title, body, tooltip, on_pick}. 다 뒤집어야 앞면을 눌러 고름
func _card_row(cards: Array[Dictionary]) -> void:
	if cards.is_empty():
		return
	var row := HBoxContainer.new()
	row.name = "SpoilCards"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	_choices.add_child(row)
	var left: Array[int] = [cards.size()]
	var flips: Array[Callable] = []
	var flip_all := Button.new()
	flip_all.name = "FlipAll"
	flip_all.text = "모두 뒤집기"
	flip_all.custom_minimum_size = Vector2(160, 34)
	MoonTheme.style_button(flip_all)
	for i in cards.size():
		var face: Dictionary = cards[i]
		var slot := Control.new()  # 자리 크기는 고정, 안의 카드만 접혔다 펴짐
		slot.custom_minimum_size = CARD_SIZE
		row.add_child(slot)
		var back: Button = _card_back(i)
		slot.add_child(back)
		var flip: Callable = func() -> void:
			if not is_instance_valid(back) or back.mouse_filter == Control.MOUSE_FILTER_IGNORE:
				return
			back.mouse_filter = Control.MOUSE_FILTER_IGNORE  # 두 번 안 눌림 (뒤집는 중)
			var tween: Tween = back.create_tween()
			tween.tween_property(back, "scale:x", 0.0, FLIP_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			tween.tween_callback(func() -> void:
				var front: Button = _card_front(face, left)
				front.scale.x = 0.0
				slot.add_child(front)
				back.queue_free()
				var open: Tween = front.create_tween()
				open.tween_property(front, "scale:x", 1.0, FLIP_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				if int(face.grade) >= BattleTypes.Grade.RARE:  # 희귀↑만 금빛 번쩍
					front.modulate = Color(1.8, 1.5, 0.8)
					open.tween_property(front, "modulate", Color.WHITE, 0.45)
				left[0] -= 1
				if left[0] == 0:
					flip_all.visible = false)
		back.pressed.connect(flip)
		flips.append(flip)
	flip_all.pressed.connect(func() -> void:
		for f: Callable in flips:
			f.call())
	_actions.add_child(flip_all)


## 뒷면: 모두 같음 (뒤집을 때 놀람)
func _card_back(i: int) -> Button:
	var back := Button.new()
	back.name = "CardBack_%d" % i
	back.focus_mode = Control.FOCUS_NONE
	back.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	back.size = CARD_SIZE
	back.pivot_offset = CARD_SIZE / 2.0
	back.text = "☾\n\n?"
	back.tooltip_text = "눌러서 뒤집기"
	back.add_theme_font_size_override("font_size", 34)
	back.add_theme_color_override("font_color", GOLD_BORDER)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		back.add_theme_stylebox_override(state, _card_style(Color(0.22, 0.14, 0.3) if state == "hover" else Color(0.16, 0.1, 0.22), GOLD_BORDER, 2))
	return back


## 앞면: 종류 띠 → 등급 배지 → 이름 → 효과 글. 희귀↑ 금색 테두리, 유니크는 테두리가 반짝임
func _card_front(face: Dictionary, left: Array[int]) -> Button:
	var grade: int = int(face.get("grade", BattleTypes.Grade.NONE))
	var color: Color = GRADE_COLORS.get(grade, Color(0.5, 0.5, 0.55))
	var front := Button.new()
	front.name = String(face.name)
	front.tooltip_text = String(face.get("tooltip", ""))
	front.focus_mode = Control.FOCUS_NONE
	front.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	front.size = CARD_SIZE
	front.pivot_offset = CARD_SIZE / 2.0
	var border: Color = GOLD_BORDER if grade >= BattleTypes.Grade.RARE else color.darkened(0.3)
	var width: int = 3 if grade >= BattleTypes.Grade.RARE else 2
	var normal: StyleBoxFlat = _card_style(Color(0.1, 0.09, 0.13), border, width)
	var hover: StyleBoxFlat = _card_style(Color(0.15, 0.13, 0.19), border, width)
	front.add_theme_stylebox_override("normal", normal)
	front.add_theme_stylebox_override("hover", hover)
	front.add_theme_stylebox_override("pressed", normal)
	if grade >= BattleTypes.Grade.UNIQUE:  # 붉은 금 반짝임: 테두리가 붉은 금 ↔ 밝은 금
		var set_border: Callable = func(c: Color) -> void:
			normal.border_color = c
			hover.border_color = c
		var shine: Tween = front.create_tween().set_loops()
		shine.tween_method(set_border, GRADE_COLORS[BattleTypes.Grade.UNIQUE], Color(1.0, 0.95, 0.6), 0.6)
		shine.tween_method(set_border, Color(1.0, 0.95, 0.6), GRADE_COLORS[BattleTypes.Grade.UNIQUE], 0.6)
	front.pressed.connect(func() -> void:
		if left[0] > 0:
			_prompt.text = "남은 카드를 모두 뒤집어야 고를 수 있다."
			_prompt.visible = true
			return
		(face.on_pick as Callable).call())

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	front.add_child(margin)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 6)
	margin.add_child(box)

	var kind_info: Array = KIND_BANDS.get(String(face.kind), ["•", String(face.kind), Color(0.4, 0.4, 0.4)])
	var band := PanelContainer.new()
	band.name = "KindBand"
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var band_style := StyleBoxFlat.new()
	band_style.bg_color = kind_info[2]
	band_style.set_corner_radius_all(4)
	band_style.content_margin_left = 6
	band.add_theme_stylebox_override("panel", band_style)
	box.add_child(band)
	_card_label(band, "%s %s" % [kind_info[0], String(face.get("band", kind_info[1]))], 13, Color.WHITE)
	if grade != BattleTypes.Grade.NONE:
		_card_label(box, "◆ " + String(GRADE_NAMES.get(grade, "?")), 13, color).name = "GradeBadge"
	_card_label(box, String(face.title), 17, Color.WHITE)
	var body: Label = _card_label(box, String(face.body), 14, Color(1, 1, 1, 0.88))
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	body.clip_text = true
	return front


func _card_label(parent: Control, text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = CARD_SIZE.x - 20
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


static func _card_style(bg: Color, border: Color, width: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(8)
	return box


## head: 지금 할 일 한 줄 (크게). prompt: 그 아래 작은 글 (방금 얻은 것 · 조건)
func _clear(prompt: String, head: String = "") -> void:
	if _run.reward_pending:  # 고르기마다 저장 (C-224): 끄고 켜도 같은 카드 · 남은 고르기부터
		GameState.save_run()
	_head.text = head
	_head.visible = head != ""
	_prompt.text = prompt.strip_edges()
	_prompt.visible = _prompt.text != ""
	for child in _choices.get_children() + _actions.get_children():
		child.queue_free()


func _add_choice(text: String, tooltip: String, on_press: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.tooltip_text = tooltip
	button.custom_minimum_size = Vector2(420, 40)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	MoonTheme.style_button(button)
	button.pressed.connect(on_press)
	_choices.add_child(button)
	return button


## 카드 아래 가로로 늘어서는 작은 버튼 (다시 뽑기 · 건너뛰기)
func _side_choice(text: String, tooltip: String, on_press: Callable) -> Button:
	var button: Button = _add_choice(text, tooltip, on_press)
	button.custom_minimum_size = Vector2(160, 34)
	button.reparent(_actions, false)
	return button


## 다음으로 가는 큰 버튼 하나
func _main_choice(text: String, tooltip: String, on_press: Callable) -> Button:
	var button: Button = NightReport.main_button(text)
	button.tooltip_text = tooltip
	button.pressed.connect(on_press)
	_choices.add_child(button)
	return button


func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = MoonTheme.PARCH2.darkened(0.35)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var root := VBoxContainer.new()  # 위: 날짜 · 창고 / 얻은 것 / 가운데: 지금 할 일 하나 / 아래: 파티 · 칙령 (C-267)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	var top: HBoxContainer = _band(root, MoonTheme.HEAD.darkened(0.25))
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 22)
	_title.add_theme_color_override("font_color", MoonTheme.SILVER_HI)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_title)
	_have = HBoxContainer.new()
	_have.add_theme_constant_override("separation", 20)
	top.add_child(_have)

	var loot: HBoxContainer = _band(root, MoonTheme.PARCH2)
	_loot_row = VBoxContainer.new()  # ⑤ 귀환 정산 1: 그날 밤 전리품 그림 칸 (C-094)
	_loot_row.name = "NightLoot"
	_loot_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_loot_row.add_theme_constant_override("separation", 5)
	loot.add_child(_loot_row)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	var center := VBoxContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 8)
	scroll.add_child(center)
	_head = Label.new()
	_head.name = "RewardHead"
	_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_head.add_theme_font_size_override("font_size", 22)
	_head.add_theme_color_override("font_color", MoonTheme.SILVER_HI)
	center.add_child(_head)
	_prompt = Label.new()
	_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.custom_minimum_size = Vector2(640, 0)
	_prompt.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_prompt.add_theme_font_size_override("font_size", 14)
	_prompt.add_theme_color_override("font_color", MoonTheme.INK2)
	center.add_child(_prompt)
	_choices = VBoxContainer.new()
	_choices.add_theme_constant_override("separation", 6)
	center.add_child(_choices)
	_actions = HBoxContainer.new()
	_actions.alignment = BoxContainer.ALIGNMENT_CENTER
	_actions.add_theme_constant_override("separation", 10)
	center.add_child(_actions)

	_party_box = _band(root, MoonTheme.PARCH2)
	_party_box.add_theme_constant_override("separation", 22)


## 화면 폭을 다 쓰는 띠 하나 (안쪽 줄을 돌려줌)
func _band(root: VBoxContainer, color: Color) -> HBoxContainer:
	var band := PanelContainer.new()
	var style: StyleBoxFlat = MoonTheme.box(color, MoonTheme.LINE, 0, 8.0)
	style.content_margin_left = 28
	style.content_margin_right = 28
	style.border_width_bottom = 1
	style.border_width_top = 1
	band.add_theme_stylebox_override("panel", style)
	root.add_child(band)
	var row := HBoxContainer.new()
	band.add_child(row)
	return row


# ── 「찾아온 사람들」 (C-141 6-4): 메인 2 · 3 · 4단계 보상 ─────────

func _show_recruit_pick(note: String) -> void:
	var pick: Dictionary = _run.quests.recruits[0]
	var picks: Array = pick.get("picks", [])
	_clear("%s\n「%s」 소문을 듣고 ★4가 갈림길에 섰다. 고르지 않은 사람은 나중에 영입 쪽지로 나올 수 있어요." % [note, String(pick.title)], "찾아온 사람들, 한 명을 고르세요")
	for qid in picks:
		var qd: QuestData = QuestBoard.data(String(qid))
		if qd == null:
			continue
		var info: Dictionary = QuestBoard.recruit_info(qd)
		var traits: Array[String] = QuestBoard.recruit_traits(qd, "easy")
		var role: String = ("동료 · " + String(QuestBoard.JOB_NAMES.get(String(info.job), String(info.job)))) if String(info.kind) == "hunter" else "감독관"
		var label: String = "%s %s — %s" % [String(info.name), "★".repeat(int(info.star)), role]
		var tip: String = "%s%s" % ["특성: " + ", ".join(traits) if not traits.is_empty() else "", "\n「%s」" % qd.quote if qd.quote != "" else ""]
		var person: String = String(info.name)
		_add_choice(label, tip, func() -> void:
			ConfirmBox.ask("%s%s 데려올까요?" % [person, ConfirmBox.obj(person)], ["자리가 없으면 손님방에서 기다려요"], func() -> void:
				_after_pick(_run.quests.take_recruit(String(qid))))).name = "Recruit_" + String(qid)
	if picks.is_empty():
		_run.quests.recruits.pop_front()
		_after_pick(note)
