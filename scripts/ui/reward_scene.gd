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
## 카드가 저절로 뒤집히는 시간: 처음 기다림 · 장마다 · 접히고 펴지는 시간 (C-267, 모두 뒤집기 버튼은 없앰)
const FLIP_WAIT: float = 0.12
const FLIP_GAP: float = 0.16
const FLIP_SECONDS: float = 0.14

var _run: RunState

var _title: Label
## 창고의 피 · 금화 (오른쪽 위)
var _have: HBoxContainer
## 지금 할 일 큰 글 (「전리품 한 장을 고르세요」)
var _head: Label
## 그날 밤 전리품 그림 칸 줄 (C-094)
var _loot_row: VBoxContainer
var _party_box: HBoxContainer
## 카드를 고르는 동안 숨기는 두 띠 (얻은 것 · 파티)
var _loot_band: Control
var _party_band: Control
var _picking: bool = false
## 카드 뒤의 돌 제단 (칙령 제단과 같은 그림 조각)
var _altar: AltarBack
var _prompt: Label
var _choices: VBoxContainer
## 카드 아래 버튼 줄 (다시 뽑기 · 건너뛰기)
var _actions: HBoxContainer


func _ready() -> void:
	_run = GameStore.now.run
	_build_ui()
	if _run == null:
		_prompt.text = "진행 중인 게임이 없다."
		_add_choice("메뉴로", "", _go_menu)
		return
	_refresh_title()
	_refresh_loot()
	_refresh_party()
	if _run.spoils.picks_left <= 0:
		_after_pick("오늘 밤은 여기까지입니다. 칙령을 내릴 만한 전리품은 아직 없습니다.")
		return
	GameStore.now.first("first_spoils")  # 처음 전리품 (C-061)
	_show_offer()


# ── 흐름 ──────────────────────────────────────────────

func _show_offer(note: String = "") -> void:
	var offer: Array[Dictionary] = _run.spoils.make_spoils_offer()
	var head: String = ("%s 쓰러뜨렸다 — 한 번 더 고른다. " % BattleTypes.josa(String(_run.spoils.gatekeeper_tonight), "을", "를")) if _run.spoils.is_bonus_pick() else ""
	if not _run.spoils.quest_spoil_now.is_empty():  # 퀘스트 전리품 (C-141): 💀4는 금색 1장 보장
		head = "퀘스트 보상 — %s %s. " % [String(_run.spoils.quest_spoil_now.title), QuestRewards.skulls(int(_run.spoils.quest_spoil_now.grade))]
	var more: String = "앞으로 %d번 고릅니다. " % _run.spoils.picks_left if _run.spoils.picks_left > 1 else ""
	if offer.any(func(info: Dictionary) -> bool: return String(info.kind) == "edict"):
		more += "칙령 칸 " + _run.spoils.edict_count_text()
	_clear("%s%s%s" % [note, head, more], "%s 한 장을 고르세요" % ("퀘스트 전리품" if not _run.spoils.quest_spoil_now.is_empty() else "밤의 전리품"))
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
	if _run.spoils.can_skip_spoils():  # 서장 첫 전리품에는 없음
		_side_choice("건너뛰기 (금화 +%d)" % _run.plan.edict_skip_gold, "이번엔 아무것도 받지 않는다", _skip).name = "Skip"


## 글이 이보다 길면 조금 작게
const LONG_FROM: int = 34
const LONG_SIZE: int = 14


## 전리품 카드 앞면 (C-115 · C-267): 이름 → 효과 (body, 문장마다 한 줄) → 덧붙는 말 (foot, 작게)
func spoil_face(info: Dictionary) -> Dictionary:
	var kind: String = String(info.kind)
	var title: String = String(info.name)
	var body: String = String(info.text)
	var foot: PackedStringArray = []
	var band: String = ""
	var foot_color: Color = MoonTheme.INK3
	match kind:
		"edict":
			var card: CardData = info.card
			if card != null:
				title = card.display_name
				band = "칙령 · %s" % " · ".join(Array(card.tags).map(func(tag: String) -> String: return String(CardData.TAG_NAMES.get(tag, tag))))
				body = card.effect_text.replace(". ", "\n")
				if info.plus:
					foot.append("이미 가진 칙령: 고르면 「+」로 강해짐")
				elif _run != null:  # 지금 빌드에 어떻게 맞나
					foot.append(_run.spoils.fit_line(card.id))
					foot_color = MoonTheme.INK if foot[-1].begins_with("걸면") else MoonTheme.INK2
				if _run != null and _run.spoils.edict_scale_mark(card.id) != "":  # 통치 저울 쪽이라 잘 나온 카드 (C-160)
					foot.append("%s 통치 저울과 어울림" % _run.spoils.edict_scale_mark(card.id))
		"decree":
			foot.append("한 번 쓰면 사라짐 · 서랍에 보관")
		"blueprint":
			var bonus: String = BuildingLevels.blueprint_bonus_text(_run.territory, String(info.id)).trim_prefix(" + ") if _run != null and _run.territory != null else ""
			title = title.trim_suffix(" + " + bonus) if bonus != "" else title
			var tips: Array = Array(body.split(" · ", false)).filter(func(t: String) -> bool: return not t in ["효과 없음", "영지에 하나"] and not t.begins_with("설계도가 있어야"))
			body = "\n".join(tips.slice(0, 3))
			foot.append("이 건물을 하나 지을 수 있게 됨")
			if bonus != "":
				foot.append("재료 %s 같이 받음" % BattleTypes.josa(bonus, "을", "를"))
		"trinket":
			body = body.get_slice(" · 같은 것을", 0).replace(" · ", "\n")
			foot.append("이미 가진 장신구: 고르면 「+」 (최대 HP +5%)" if info.plus else "영주나 동료가 낌")
		"visitor":
			if info.has("other"):  # 관리인 (C-307): 맞는 건물 → 특성, 한 줄씩
				body = body.replace(" · ", "\n")
				foot.append(String(info.other))
	var face: Dictionary = {"kind": kind, "grade": spoil_grade(info), "title": title, "body": body, "foot": "\n".join(foot), "icon": SpoilCard.icon_of(info),
		"body_size": LONG_SIZE if body.length() > LONG_FROM else SpoilCard.BODY_SIZE,
		"marks": EdictPanel.WHEN_MARKS[(info.card as CardData).when] if info.get("card") != null else []}
	face["foot_color"] = foot_color
	if band != "":
		face["band"] = band
	return face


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
	if _run.spoils.spoil_needs_target(entry):
		notes.append("다듬을 칙령을 다음에 고릅니다" if info.kind == "refine" else "칙령 칸과 서랍이 꽉 차 하나를 불태우거나 버려야 합니다")
	elif info.kind == "edict" and not info.plus and not _run.spoils.edict_room():
		notes.append("제단이 차서 서랍으로 갑니다. 거시려면 하루에 한 장, 다른 칙령을 내리셔야 합니다")
	ConfirmBox.ask("「%s」%s 가져가시겠습니까?" % [String(info.name), ConfirmBox.obj(String(info.name))], notes, _pick_now.bind(info))


func _pick_now(info: Dictionary) -> void:
	var entry: String = info.entry
	if _run.spoils.spoil_needs_target(entry):
		_ask_target(info)
		return
	_run.spoils.pick_spoil(entry)
	_after_pick(_picked_text(info, ""))


func _picked_text(info: Dictionary, target: String) -> String:
	match String(info.kind):
		"edict":
			if info.plus:
				return "%s 「+」로 강해졌다." % BattleTypes.josa("「%s」" % info.name, "이", "가")
			return "칙령을 얻었다: 「%s」 (%s)" % [info.name, "제단에 걸림" if _run.spoils.edicts.has(String(info.id)) else "서랍으로"]
		"decree":
			return "포고 %s 서랍에 넣었다. (해 질 녘에 쓸 수 있음)" % BattleTypes.josa("「%s」" % info.name, "을", "를")
		"refine":
			return "칙령 다듬기: 「%s」 → 「+」" % _entry_name(target)
	return ""


## 대상 고르기: 칙령 다듬기면 「+」할 칙령, 자리가 없으면 불태울 칙령 · 포고
func _ask_target(info: Dictionary) -> void:
	if info.kind == "refine":
		_clear("고른 칙령의 효과가 %s배가 됩니다." % str(_run.plan.edict_plus_mult), "다듬을 칙령을 고르세요")
		for card_id: String in _run.spoils.refine_targets():
			_add_choice("「%s」 다듬기" % _entry_name(card_id), _entry_tip(card_id), _pick_target.bind(info, card_id)).name = "Refine_" + card_id
	else:
		_clear("%s 받으려면 하나를 불태워야 한다. (피 +%d)" % [BattleTypes.josa("「%s」" % info.name, "을", "를"), _run.plan.edict_burn_blood], "칙령 칸과 서랍이 가득 찼습니다")
		for old: String in _run.spoils.burn_targets(info):  # 같은 쪽 칸 + 서랍 (C-297)
			_add_choice("「%s」 불태우기 (피 +%d)" % [_entry_name(old), _run.plan.edict_burn_blood], _entry_tip(old), _pick_target.bind(info, old)).name = "Burn_" + old.replace(":", "_")
		_add_choice("새로 받은 「%s」 버리기" % info.name, "지금 그대로 둔다", _discard.bind(info))
	_add_choice("◂ 다시 보기", "", _show_offer)


func _pick_target(info: Dictionary, target: String) -> void:
	var burned: bool = info.kind != "refine"
	var burn_name: String = _entry_name(target)
	if not _run.spoils.pick_spoil(String(info.entry), target):
		_show_offer("고르지 못했다. ")
		return
	_refresh_title()
	_after_pick(("%s 불태움 (피 +%d). " % [BattleTypes.josa("「%s」" % burn_name, "을", "를"), _run.plan.edict_burn_blood] if burned else "") + _picked_text(info, target))


func _discard(info: Dictionary) -> void:
	_run.spoils.discard_edict()
	_after_pick("%s 받지 않았다." % BattleTypes.josa("「%s」" % info.name, "은", "는"))


## 칙령 id · "decree:id" → 이름
func _entry_name(entry: String) -> String:
	if EdictSet.is_decree(entry):
		return "포고 " + String(((_run.plan.decrees as Dictionary).get(entry.trim_prefix(EdictSet.DECREE_PREFIX), {}) as Dictionary).get("name", entry))
	var card: CardData = Spoils.load_edict(entry)
	return (card.display_name if card != null else entry) + (" +" if _run.spoils.edict_set.is_plus(entry) else "")


func _entry_tip(entry: String) -> String:
	if EdictSet.is_decree(entry):
		return String(((_run.plan.decrees as Dictionary).get(entry.trim_prefix(EdictSet.DECREE_PREFIX), {}) as Dictionary).get("text", ""))
	var card: CardData = Spoils.load_edict(entry)
	return card.effect_text if card != null else ""


func _reroll() -> void:
	if _run.spoils.reroll_edict():
		_refresh_title()
		_show_offer("피 %d로 다시 뽑았다. " % _run.plan.edict_reroll_blood)


func _skip() -> void:
	_run.spoils.skip_edict()
	_refresh_title()
	_after_pick("이번엔 칙령을 내리지 않았다. (금화 +%d)" % _run.plan.edict_skip_gold)


func _after_pick(text: String) -> void:
	_refresh_title()
	_refresh_party()
	if _run.spoils.picks_left > 0:
		_show_offer(text + " ")
		return
	if _run.quests != null and not _run.spoils.start_quest_spoil().is_empty():  # 퀘스트 전리품 (C-141): 밤의 전리품 다음
		_show_offer(text + " ")
		return
	if _run.quests != null and not _run.quests.recruits.is_empty():  # 「찾아온 사람들」 (C-141 6-4)
		_show_recruit_pick(text)
		return
	if _show_skill_pick(text):
		return
	if _run.territory != null and _run.has_next_night():
		# 필드 모드: 새벽 영지 설계 → 낮 → 해 질 녘 출발은 영지 화면에서
		_clear(text, "새벽이 밝아 옵니다")
		_main_choice("새벽: 영지로 ▶", "건설·동료 배치 → 낮 시작", _go_territory)
		return
	_run.finish_return()
	if _run.is_finished():
		_clear(text + "\n\n%s 끝! 여기까지가 1단계예요. 모은 피 %d" % [_run.plan.title, _run.blood])
		GameStore.now.delete_save()
		_add_choice("메뉴로", "", _finish_run)
		return
	GameStore.now.save_run()
	_clear(text + "\n\n낮이 지나고 다시 해가 진다. (자동 저장됨)")
	var where: String = "검은 숲"
	_main_choice("%d일 밤 출발 ▶" % _run.current_day(), where, _go_battle)
	_add_choice("메뉴로", "", _go_menu)


# ── 레벨업 스킬 (skill-cards.md 4장): 칙령 다음에 모아서 ─────────

## 고를 레벨업 스킬이 있으면 보여 주고 true
func _show_skill_pick(note: String) -> bool:
	var pick: Dictionary = _run.training.next_skill_pick()
	if pick.is_empty():
		return false
	var unit_id: String = pick.unit_id
	var who: String = _run.roster()[unit_id].display_name
	var room: String = "장착 %d칸" % _run.training.lord_equip_slots() if unit_id == "lord" else "칸 %d/%d" % [_run.training.cards_of(unit_id).size(), _run.training.card_slots(unit_id)]
	_title.text = "레벨업 · %s Lv%d" % [who, int(pick.level)]  # 전리품 다음 순서를 분명히 (C-115)
	_clear(("%s\n%s" % [note, room]).strip_edges(), "%s Lv%d, %s 하나를 고르세요" % [who, int(pick.level), "강하게 할 것" if String(pick.ids[0]).begins_with("refine_") else "배울 것"])
	if bool(pick.get("boss", false)):  # 경계 강적의 피 (C-308)
		_title.text = "강적의 피"
		_clear(("%s\n%s" % [note, room]).strip_edges(), _boss_line())
	GameStore.now.first("first_levelup")  # 처음 레벨업 스킬 고르기 (C-061)
	var cards: Array[Dictionary] = []
	for skill_id: String in pick.ids:
		if not skill_id.begins_with("refine_"):
			var skill: SkillData = RunState.load_card(skill_id)
			var path: String = String(_run.training.pick_text(unit_id, skill_id).path)
			cards.append({"kind": "skill", "grade": skill.grade, "name": "Skill_" + skill_id, "tooltip": skill.description,
				"title": skill.display_name, "body": _skill_text(skill), "foot": "\n".join(PackedStringArray([path, _skill_parts(skill)]).slice(0 if path != "" else 1)), "icon": _skill_icon(skill), "on_pick": _choose_skill.bind(skill)})
			continue
		var info: Dictionary = _run.training.pick_text(unit_id, skill_id)  # 특기 · 카드 다듬기 (C-056)
		cards.append({"kind": "skill", "grade": BattleTypes.Grade.NONE, "name": "Skill_" + skill_id.replace(":", "_"), "tooltip": "",
			"title": String(info.name), "body": String(info.text), "foot": String(info.path), "icon": _refine_icon(skill_id), "on_pick": func() -> void:
				_run.training.choose_skill(skill_id)
				_after_pick("%s: %s (%s)" % [who, info.name, info.text])})
	_card_row(cards)
	return true


## 레벨업 스킬 클릭 → 확인 창 (C-071 ③). [아니오]면 다시 고름
func _choose_skill(skill: SkillData) -> void:
	var unit_id: String = _run.training.skill_offer.unit_id
	var who: String = _run.roster()[unit_id].display_name
	ConfirmBox.ask("%s의 스킬로 「%s」%s 고르시겠습니까?" % [who, skill.display_name, ConfirmBox.obj(skill.display_name)], [], _choose_skill_now.bind(skill))


func _choose_skill_now(skill: SkillData) -> void:
	var unit_id: String = _run.training.skill_offer.unit_id
	var who: String = _run.roster()[unit_id].display_name
	_run.training.choose_skill(skill.id)
	var equipped: String = " (장착)" if unit_id == "lord" and _run.training.lord_equipped().has(skill.id) else (" (장착 칸이 차서 낮 상태창에서 바꿀 수 있음)" if unit_id == "lord" else "")
	_after_pick("%s 새로 배움: 「%s」%s" % [who, skill.display_name, equipped])

## 레벨업 스킬 카드의 효과 글: 앞의 「갈래 · 지닌 피 n.」은 아래 작은 줄과 겹치니 빼고, 문장마다 한 줄
func _skill_text(skill: SkillData) -> String:
	return OathScene.skill_line(skill).replace(" (이름 임시)", "").replace(" — ", ", ").replace(". ", "\n")


## 강화 카드 그림: 그 스킬의 그림 (낚아채기 · 특기는 공통 그림)
static func _refine_icon(id: String) -> Texture2D:
	var skill: SkillData = RunState.load_card(id.get_slice(":", 1)) if id.begins_with("refine_") and not id.ends_with(":" + LordTraining.SNATCH) else null
	return _skill_icon(skill) if skill != null else PixelArt.icon("special")


static func _skill_icon(skill: SkillData) -> Texture2D:
	var art: Texture2D = DarkHud.tex("skills/" + skill.id)
	return art if art != null else PixelArt.icon("special")


## 비용 · 대기 · 무게 · 조건 한 줄
func _skill_parts(skill: SkillData) -> String:
	var parts: PackedStringArray = []
	if skill.cost_label() != "":
		parts.append(skill.cost_label())
	if skill.cooldown_sec > 0.0:
		parts.append(("재사용 %s초" if skill.owner == "lord" else "대기 %s초") % BattleOutcome.sec(skill.cooldown_sec))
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
	_run.reward_pending = false
	GameStore.now.save_dawn()  # 귀환한 새벽 자동 저장 (field.md 6장): 밤에 쓰러지면 여기로
	get_tree().change_scene_to_file(GameStore.TERRITORY_SCENE)


func _go_battle() -> void:
	get_tree().change_scene_to_file(GameStore.now.run_scene())


func _go_menu() -> void:
	get_tree().change_scene_to_file(MENU_SCENE)


func _finish_run() -> void:
	GameStore.now.end_run()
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
	_loot_band.set_meta("empty", entries.is_empty() and _run.spoils.night_wins <= 0)
	_show_bands()
	var head := MoonTheme.head_label("오늘 밤 얻은 것" + (" · 이긴 전투 %d" % _run.spoils.night_wins if _run.spoils.night_wins > 0 else ""), 13)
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
	for card_id: String in _run.spoils.edicts:
		names.append(_entry_name(card_id))
	for row: Array in [["칙령 " + _run.spoils.edict_count_text(), MoonTheme.INK2],
			[", ".join(names) if not names.is_empty() else "아직 끼운 칙령이 없습니다", MoonTheme.INK3 if names.is_empty() else MoonTheme.INK]]:
		var label := Label.new()
		label.text = String(row[0])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		label.add_theme_font_size_override("font_size", 13)
		label.add_theme_color_override("font_color", row[1])
		box.add_child(label)
	return box


## 칙령 칸 · 서랍 · 태그 줄 (아래 띠 툴팁)
static func edict_lines(run: RunState) -> PackedStringArray:
	var lines: PackedStringArray = []
	var row: Array[String] = run.spoils.edict_set.worn
	for i in row.size():
		var card: CardData = Spoils.load_edict(row[i])
		if card == null:
			continue
		var copy: String = ""
		if row[i] == EdictSet.MIRROR:
			var left: CardData = Spoils.load_edict(row[i - 1]) if i > 0 else null
			copy = " → 「%s」" % left.display_name if left != null else " (첫 칸이라 쉼)"
		lines.append("%d. %s %s%s\n    %s" % [i + 1, EdictPanel.edict_name(run, row[i]), card.tag_text(), copy, card.effect_text])
	for entry: String in run.spoils.edict_set.drawer:
		if EdictSet.is_decree(entry):
			lines.append("서랍 · 포고 %s" % (run.plan.decrees.get(entry.trim_prefix(EdictSet.DECREE_PREFIX), {}) as Dictionary).get("name", entry))
		else:
			lines.append("서랍 · %s" % EdictPanel.edict_name(run, entry))
	var counts: Dictionary = run.spoils.edict_tag_counts()
	for tag: String in EdictSet.BONUS:
		if int(counts.get(tag, 0)) > 0:
			lines.append(EdictPanel.tag_chip_text(tag, int(counts[tag]), run.spoils.edict_tag_level(tag)))
	return lines


# ── 카드 (C-115 · C-267): 뒷면으로 깔렸다가 왼쪽부터 저절로 뒤집힘. 모양은 SpoilCard ──

## cards: SpoilCard의 face + on_pick. 다 뒤집힌 뒤에 눌러 고름
func _card_row(cards: Array[Dictionary]) -> void:
	if cards.is_empty():
		return
	_picking = true
	_show_bands()
	var row := HBoxContainer.new()
	row.name = "SpoilCards"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	_choices.add_child(row)
	var left: Array[int] = [cards.size()]
	for i in cards.size():
		var slot := Control.new()  # 자리 크기는 고정, 안의 카드만 접혔다 펴짐
		slot.custom_minimum_size = SpoilCard.SIZE
		row.add_child(slot)
		var back: Button = SpoilCard.back(i)
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(back)
		var tween: Tween = back.create_tween()
		tween.tween_interval(FLIP_WAIT + FLIP_GAP * i)
		tween.tween_property(back, "scale:x", 0.0, FLIP_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tween.tween_callback(_open_card.bind(slot, back, cards[i], left))


## 접힌 뒷면 자리에 앞면을 펴 보임. 희귀↑만 금빛 번쩍
func _open_card(slot: Control, back: Button, face: Dictionary, left: Array[int]) -> void:
	var grade: int = int(face.get("grade", BattleTypes.Grade.NONE))
	var front: Button = SpoilCard.front(face, String(GRADE_NAMES.get(grade, "")), GRADE_COLORS.get(grade, MoonTheme.INK2))
	front.scale.x = 0.0
	slot.add_child(front)
	back.queue_free()
	left[0] -= 1
	front.pressed.connect(func() -> void:
		if left[0] <= 0:
			(face.on_pick as Callable).call())
	front.mouse_entered.connect(func() -> void: front.create_tween().tween_property(front, "position:y", -8.0, 0.08))
	front.mouse_exited.connect(func() -> void: front.create_tween().tween_property(front, "position:y", 0.0, 0.08))
	var open: Tween = front.create_tween()
	open.tween_property(front, "scale:x", 1.0, FLIP_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if grade >= BattleTypes.Grade.RARE:
		front.modulate = Color(1.8, 1.5, 0.8)
		open.tween_property(front, "modulate", Color.WHITE, 0.45)


## 카드를 고르는 동안에는 카드만 보이게 위아래 띠를 숨김 (C-267). 다 고르면 다시 보임
func _show_bands() -> void:
	_loot_band.visible = not _picking and not bool(_loot_band.get_meta("empty", true))
	_party_band.visible = not _picking


## head: 지금 할 일 한 줄 (크게). prompt: 그 아래 작은 글 (방금 얻은 것 · 조건)
func _clear(prompt: String, head: String = "") -> void:
	if _run.reward_pending:  # 고르기마다 저장 (C-224): 끄고 켜도 같은 카드 · 남은 고르기부터
		GameStore.now.save_run()
	_picking = false
	_show_bands()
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
	_altar = AltarBack.new()
	_altar.scene = self
	_altar.picking = func() -> bool: return _picking
	add_child(_altar)

	var root := VBoxContainer.new()  # 위: 날짜 · 창고 / 얻은 것 / 가운데: 지금 할 일 하나 / 아래: 파티 · 칙령 (C-267)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	var top: HBoxContainer = _band(root, MoonTheme.HEAD.darkened(0.25))
	_title = Label.new()
	GameTheme.title(_title, 22)
	_title.add_theme_color_override("font_color", MoonTheme.SILVER_HI)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_title)
	_have = HBoxContainer.new()
	_have.add_theme_constant_override("separation", 20)
	top.add_child(_have)

	var loot: HBoxContainer = _band(root, MoonTheme.PARCH2)
	_loot_band = loot.get_parent()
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
	center.add_theme_constant_override("separation", 14)
	scroll.add_child(center)
	_head = Label.new()
	_altar.head_label = _head
	_head.name = "RewardHead"
	_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	GameTheme.title(_head, 26)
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
	_altar.choices = _choices
	_choices.add_theme_constant_override("separation", 6)
	center.add_child(_choices)
	_actions = HBoxContainer.new()
	_actions.alignment = BoxContainer.ALIGNMENT_CENTER
	_actions.add_theme_constant_override("separation", 10)
	center.add_child(_actions)

	_party_box = _band(root, MoonTheme.PARCH2)
	_party_band = _party_box.get_parent()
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


# ── 「찾아온 사람들」 (C-141 6-4): 메인 1 · 2 · 3장 보상 ─────────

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
		var role: String = ("동료 · " + String(QuestBoard.JOB_NAMES.get(String(info.job), String(info.job)))) if String(info.kind) == "hunter" else String((load("res://data/territory/rules.tres") as TerritoryRules).sup_titles.get(String(info.named), "관리인"))
		var label: String = "%s %s — %s" % [String(info.name), "★".repeat(int(info.star)), role]
		var tip: String = "%s%s" % ["특성: " + ", ".join(traits) if not traits.is_empty() else "", "\n「%s」" % qd.quote if qd.quote != "" else ""]
		var person: String = String(info.name)
		_add_choice(label, tip, func() -> void:
			ConfirmBox.ask("%s%s 데려올까요?" % [person, ConfirmBox.obj(person)], _run.rescue_log.recruit_note(String(info.kind)), func() -> void:
				_after_pick(_run.quests.take_recruit(String(qid))))).name = "Recruit_" + String(qid)
	if picks.is_empty():
		_run.quests.recruits.pop_front()
		_after_pick(note)


## 강적의 피 (새벽): 마지막으로 잡은 강적의 글
func _boss_line() -> String:
	var line: String = ""
	for at: String in BloodReturn.TEXT:
		if GameStore.now.run.field_flags.has(Flags.SLAIN + at) and BloodReturn.text(at, "dawn") != "" and not GameStore.now.run.field_flags.has(Flags.BLOOD_TOLD + at):
			line = BloodReturn.text(at, "dawn")
			GameStore.now.run.field_flags[Flags.BLOOD_TOLD + at] = true
			break
	return line if line != "" else "강적의 피에서 덤으로 새 힘 하나를 얻습니다. 하나를 고르세요"


## 카드 줄을 둘러싼 제단: 머리글이 상인방 판에, 카드가 두 기둥 사이에 놓임. 칙령 제단 그림 (EdictPanel.pixel)을 조각내 폭에 맞춤. 고르는 동안만 보임
class AltarBack extends Control:
	const DOT: float = 3.0
	const PILLAR: float = 39.0
	var scene: Control
	## 머리글 (문패 너비를 맞춤)
	var head_label: Label
	var choices: VBoxContainer
	## 지금 고르는 중인가
	var picking: Callable
	var _beat: int = -1

	func _init() -> void:
		name = "AltarBack"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _process(_delta: float) -> void:
		queue_redraw()

	## 그림 조각 (도트 칸) → 화면 네모. flip = 좌우로 뒤집음
	func _piece(src: Rect2, to: Rect2, flip: bool = false) -> void:
		var r: Rect2 = to
		if flip:
			draw_set_transform(Vector2(to.position.x * 2.0 + to.size.x, 0.0), 0.0, Vector2(-1.0, 1.0))
		draw_texture_rect_region(EdictPanel.pixel("background"), r, Rect2(src.position * DOT, src.size * DOT))
		if flip:
			draw_set_transform(Vector2.ZERO)

	func _draw() -> void:
		var row: Control = choices.get_node_or_null("SpoilCards")
		if not bool(picking.call()) or row == null or row.get_child_count() == 0:
			return
		var first: Rect2 = (row.get_child(0) as Control).get_global_rect()
		var last: Rect2 = (row.get_child(row.get_child_count() - 1) as Control).get_global_rect()
		var head: Rect2 = head_label.get_global_rect()
		if head.size.y <= 0.0 or first.position.y < head.end.y:  # 아직 자리가 안 잡힌 첫 순간
			return
		var inner := Rect2(first.position.x - 24.0, roundf(head.get_center().y), last.end.x - first.position.x + 48.0, 0.0)
		inner.size.y = first.end.y + 14.0 - inner.position.y
		var beam: float = inner.position.y - 18.0  # 상인방 맨 위
		_piece(Rect2(20, 27, 128, 90), inner)
		var left := Rect2(inner.position.x - PILLAR, beam + 36.0, PILLAR, inner.end.y - beam - 36.0)
		var right := Rect2(inner.end.x, left.position.y, PILLAR, left.size.y)
		for side: Array in [[left, false], [right, true]]:
			var p: Rect2 = side[0]
			_piece(Rect2(6, 27, 13, 14), Rect2(p.position, Vector2(PILLAR, 42)), side[1])
			_piece(Rect2(6, 44, 13, 50), Rect2(p.position + Vector2(0, 42), Vector2(PILLAR, p.size.y - 42.0 - 42.0)), side[1])
			_piece(Rect2(6, 104, 13, 14), Rect2(p.position.x, p.end.y - 42.0, PILLAR, 42.0), side[1])
			_piece(Rect2(7, 0, 11, 15), Rect2(p.position.x + 3.0, beam - 42.0, 33, 45), side[1])
		var from: float = left.position.x - 9.0
		var wide: float = right.end.x + 9.0 - from
		var plate: float = minf(head_label.get_theme_font("font").get_string_size(head_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, head_label.get_theme_font_size("font_size")).x + 72.0, wide - 100.0)
		var mid: float = inner.get_center().x
		_piece(Rect2(12, 14, 6, 13), Rect2(from, beam, wide, 39))
		var runes: float = (wide - plate) / 2.0
		if runes > 100.0:
			_piece(Rect2(22, 14, 28, 13), Rect2(mid - plate / 2.0 - 84.0, beam, 84, 39))
			_piece(Rect2(119, 14, 28, 13), Rect2(mid + plate / 2.0, beam, 84, 39))
		_piece(Rect2(50, 13, 8, 13), Rect2(mid - plate / 2.0, beam - 3.0, 24, 39))
		_piece(Rect2(60, 13, 40, 13), Rect2(mid - plate / 2.0 + 24.0, beam - 3.0, plate - 48.0, 39))
		_piece(Rect2(111, 13, 8, 13), Rect2(mid + plate / 2.0 - 24.0, beam - 3.0, 24, 39))
		_piece(Rect2(28, 0, 112, 13), Rect2(mid - 168.0, beam - 42.0, 336, 39))
		_piece(Rect2(1, 119, 24, 10), Rect2(from - 6.0, inner.end.y, wide + 12.0, 24))
		var beat: int = int(Time.get_ticks_msec() / 200.0)
		for x: float in [from - 24.0, right.end.x + 21.0]:  # 기둥 밖 촛불
			for ring: Array in [[30.0, 0.10], [18.0, 0.16]]:
				draw_circle(Vector2(x + 4.5, inner.end.y - 66.0), ring[0], Color(1.0, 0.7, 0.3, ring[1]))
			draw_rect(Rect2(x, inner.end.y - 51.0, 9, 51), Color("f2e2c0"))
			draw_rect(Rect2(x + 6.0, inner.end.y - 51.0, 3, 51), Color("c9a878"))
			draw_texture(EdictPanel.pixel("flame_%d" % (beat % 2)), Vector2(x, inner.end.y - 69.0))
