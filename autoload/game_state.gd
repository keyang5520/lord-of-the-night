class_name GameStore
extends Node
## 전역 상태 (웹으로 치면 전역 스토어). project.godot의 [autoload]에 GameState로 등록되어
## 씬을 바꿔도 살아 있다. 지금 하는 런(run)과, 테스트 전투 메뉴에서 고른 전투를 들고 있다.
##
## 저장: 밤 출발 시 자동 저장 (day-cycle.md) → user://save.json. 웹의 localStorage 같은 곳으로,
## Windows에서는 %APPDATA%/Godot/app_userdata/<프로젝트 이름>/ 아래에 생긴다.
## 테스트 (--script로 뜬 실행)는 user://test/<스크립트 이름>/ 아래에만 쓴다: 플레이 저장을 못 건드리게 (user_file())

## 지금 떠 있는 전역 상태. 스크립트는 오토로드 이름 대신 이걸로 부름 (class_name 스크립트가 화면 없는 테스트에서도 컴파일되게)
static var now: GameStore

## 새 게임 = 필드 런.
const FIELD_PLAN: String = "res://data/run/stage1_field.tres"
## 밤 지도 (C-049)
const NIGHT_MAP_SCENE: String = "res://scenes/field/night_map.tscn"
const FIELD_RULES: String = "res://data/field/rules.tres"
const BATTLE_SCENE: String = "res://scenes/battle/dark_battle.tscn"
const TERRITORY_SCENE: String = "res://scenes/territory/territory.tscn"
## 해 질 녘 준비 (screens.md ①): 지역·파티 확인 → 출발(자동 저장) 또는 쉬기
const DUSK_SCENE: String = "res://scenes/ui/dusk.tscn"
## 1막 끝 화면 (C-119): 결전 승리 엔딩 · 들킨 영주 · 반격 패배
const ENDING_SCENE: String = "res://scenes/ui/ending.tscn"
## 귀환 보상 화면 (C-055)
const REWARD_SCENE: String = "res://scenes/ui/reward.tscn"
var save_path: String = user_file("save.json")
## 밤 지도: 핀 하나를 끝낼 때마다 중단 저장 (field-play.md 8장). 귀환하거나 쓰러지면 지움
var suspend_path: String = user_file("suspend.json")
## 귀환한 새벽 자동 저장의 사본: 밤에 영주가 쓰러지면 여기로 (마지막 새벽, C-049)
var dawn_path: String = user_file("dawn.json")
## 그 하루 앞 새벽의 사본: 1막을 진 뒤 「앞선 새벽으로」 (엔딩 화면)
var dawn_prev_path: String = user_file("dawn_prev.json")
## 메뉴 「저장하기」로 직접 저장한 것의 사본 (C-207): 자동 저장이 덮어쓰지 않음
var manual_path: String = user_file("manual.json")
const TEST_DIR: String = "user://test/"

## 테스트 전투 메뉴에서 고른 전투 (런이 아닐 때). 전투 씬이 시작할 때 읽는다.
var selected_encounter: EncounterData = null
## 던전 시험판 (C-324): 타이틀에서 들어간 던전 한 판. 저장 안 함, 타이틀로 돌아가면 사라짐
var dungeon: DungeonRun = null
const DUNGEON_SCENE: String = "res://scenes/dungeon/dungeon.tscn"
## 지금 하는 런. null이면 테스트 전투
var run: RunState = null
## 밤 지도 모드: 지금 밤 (전투에 갔다 와도 그대로 이어짐, C-049)
var night_map: NightMapLogic = null:
	set(value):
		night_map = value
		if run != null:
			run.opening.night_flags = night_map.flags if night_map != null else {}
			if night_map != null:
				night_map.sup_roll = run.lost_person_sup
## 필드에서 만난 전투 (전투 화면이 읽고, 끝나면 null)
var field_encounter: EncounterData = null
## 사냥꾼의 밤 웨이브 전투 (C-050): 끝나면 다음 웨이브 또는 새벽으로
var hunters_battle: bool = false
## 이 밤의 해 질 녘 지역 고르기를 했나
var field_region_chosen: bool = false
## 출발 준비 화면을 영지 갈림길에서 열었나 (C-068: [닫기]로 영지에 돌아감 · 하루는 [출발] 때 닫음)
var prep_from_territory: bool = false
## 출발 준비 화면에서 첫 밤을 나섬: 영지로 돌아가 「지켜보는 불빛」을 보고 떠남
var depart_on_arrival: bool = false
## 전투 [자동] (battle.md 0장): 켜 두면 다음 전투로 이어짐 (보스 · 정예 전투는 꺼진 채 시작).
var battle_auto: bool = false
## 테스트 자동 (C-177, F9 · 에디터에서만): 전투 [자동]을 잠금 무시하고 켬 · 밤 지도 자동 사냥 · 처음 안내 대화창 안 띄움. 저장 안 함
var test_auto: bool:
	get:
		return guide.test_auto
	set(value):
		guide.test_auto = value
## 설정 (GameSettings)을 두는 파일
var settings_path: String = user_file("settings.cfg")
var music := Music.new()
## 처음 하는 일 안내 (C-061, FirstGuide). 켜짐 · 본 안내는 런의 영지 데이터 (guide_on · guide_done)에 저장
var first_guide: FirstGuide
var guide := GuideNotes.new(func() -> TerritoryLogic: return run.territory if run != null else null)


## 사용자 파일의 경로. 게임은 user://이름, 테스트 · 도구 (--script · -s)는 user://test/<스크립트 이름>/이름
static func user_file(file_name: String) -> String:
	return _user_dir() + file_name


static func _user_dir() -> String:
	var args: PackedStringArray = OS.get_cmdline_args()
	for i in args.size():
		if args[i] in ["--script", "-s"]:
			var who: String = args[i + 1].get_file().get_basename() if i + 1 < args.size() else ""
			return TEST_DIR + (who if who != "" else "script") + "/"
	return "user://"


## 테스트 실행이면 제 폴더를 만들고 지난 실행의 파일을 비움 (늘 같은 상태에서 시작)
func _prepare_test_dir() -> void:
	var dir: String = _user_dir()
	if not dir.begins_with(TEST_DIR):
		return
	DirAccess.make_dir_recursive_absolute(dir)
	for file_name: String in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir + file_name)


func _enter_tree() -> void:
	now = self


func _ready() -> void:
	_prepare_test_dir()
	_set_fallback_fonts()
	GameTheme.apply(get_tree())
	first_guide = FirstGuide.new()
	first_guide.state = guide
	add_child(first_guide)
	load_settings()
	music.name = "Music"
	add_child(music)


## 한글 · 이모지 글꼴을 이름으로 정해 둠 (C-233): 안 정하면 Godot이 한글 · 🔒 ★ 🩸가 든 글마다 컴퓨터 글꼴을 다시 찾아 창이 끊김
func _set_fallback_fonts() -> void:
	var list: Array[Font] = []
	for names: Array in [["Malgun Gothic"], ["Segoe UI Emoji"], ["Segoe UI Symbol"]]:
		var f := SystemFont.new()
		f.font_names = PackedStringArray(names)
		list.append(f)
	ThemeDB.fallback_font.fallbacks = list


## 설정 (GameSettings) 불러오기 · 저장
func load_settings() -> void:
	GameSettings.now.read_from(settings_path)
	GameTheme.refresh()


func save_settings() -> void:
	GameSettings.now.write_to(settings_path)
	GameTheme.refresh()


# ── 처음 하는 일 안내 (C-061, screens.md ⑧-2) ──────────

func guide_is_on() -> bool:
	return guide.is_on()


func guide_set_on(on: bool) -> void:
	guide.set_on(on)


func guide_seen(id: String) -> bool:
	return guide.seen(id)


func guide_mark(id: String) -> void:
	guide.mark(id)


## 이 안내를 지금 띄울까 (켜짐 · 아직 안 봄 · 테스트 자동 (C-177) 중이 아님 — 그땐 본 것으로 치지도 않음)
func guide_wants(id: String) -> bool:
	return guide.wants(id)


## 테스트 자동 켬 / 끔 (C-177): 내보낸 게임에선 안 켜짐
func set_test_auto(on: bool) -> void:
	if on == test_auto or (on and not OS.is_debug_build()):
		return
	test_auto = on


## 처음 하는 일 안내 하나: 켰고 처음이면 세바스 대화창 (게임 멈춤) → 닫히면 then → 고리 15초.
## 안 띄우면 then을 바로 부름. ring = 노드 이름 (String) 또는 화면 사각형을 주는 Callable (null = 데이터의 기본 고리)
func first(id: String, ring: Variant = null, then: Callable = Callable(), still: Callable = Callable()) -> bool:
	return first_guide.request(id, ring, then, still)


## 처음 안내 대화창이 떠 있나 (그동안 시계 · 전투 멈춤)
func guide_busy() -> bool:
	return first_guide != null and first_guide.busy()

# ── 런 ────────────────────────────────────────────────

## 한 판에만 사는 값을 비움. 새 게임 · 불러오기 · 끝내기가 모두 부름: 하나라도 남으면 새 판의 밤 전투가 앞 판의 방어전으로 열림
func _reset_session() -> void:
	dungeon = null
	selected_encounter = null
	night_map = null
	field_encounter = null
	field_region_chosen = false
	prep_from_territory = false
	depart_on_arrival = false
	hunters_battle = false


func start_new_run(plan_path: String = FIELD_PLAN) -> void:
	_reset_session()
	run = RunState.new(load(plan_path))
	run.rng.randomize()
	run.start()
	if run.territory != null:
		run.territory.wood = run.territory.rules.oath_start_wood
	for path: String in [suspend_path, dawn_path, dawn_prev_path, manual_path]:
		_remove_save(path)
	save_run()


## 테스트 영지 (C-145, 개발용): 새 런 → data/run/test_*.json 상태로 채움 → 저장 (지금 저장을 덮어씀). 그 뒤는 보통 런과 같음
func start_test_run(path: String) -> Array[String]:
	start_new_run()  # 이야기는 테스트 영지 파일이 정함
	var warn: Array[String] = TestPreset.apply(run, TestPreset.read(path))
	save_run()
	return warn


## 저장을 두는 곳을 바꿈. "" = 본편, "act2_" = 「2막 시작 (시험판)」. 타이틀로 돌아오면 늘 본편으로 (TitleScene)
var saves_prefix: String = ""


func use_saves(prefix: String) -> void:
	if prefix == saves_prefix:
		return
	saves_prefix = prefix
	save_path = user_file(prefix + "save.json")
	suspend_path = user_file(prefix + "suspend.json")
	dawn_path = user_file(prefix + "dawn.json")
	dawn_prev_path = user_file(prefix + "dawn_prev.json")
	manual_path = user_file(prefix + "manual.json")


const ACT2_SAVES: String = "act2_"
const ACT2_START: String = "res://data/run/act2_start.json"


## 「2막 시작 (시험판)」: 1막을 평균치로 막 이긴 판. ending = 엔딩부터, 아니면 다음 날 아침부터. 본편 저장은 안 건드림
## lied = 요나스를 마시고 한나에게 거짓말한 판
func start_act2_trial(ending: bool, lied: bool = false) -> Array[String]:
	use_saves(ACT2_SAVES)
	var warn: Array[String] = start_test_run(ACT2_START)
	LieThread.settle_trial(run, lied)
	run.field_flags[Flags.ACT2_TRIAL] = true
	if not ending:
		run.field_flags[Flags.ACT1_BARON + String(EndingText.BARON_CHOICES[1].id)] = true
		run.begin_act2()
	save_dawn()
	return warn


## 시험판을 하던 곳부터. 저장이 없으면 false
func continue_act2_trial() -> bool:
	use_saves(ACT2_SAVES)
	if load_run():
		return true
	use_saves("")
	return false


func has_act2_trial() -> bool:
	return FileAccess.file_exists(user_file(ACT2_SAVES + "save.json"))


const MY_SAVES: String = "my_act1_"
## 사람이 직접 1막을 끝낸 판 (2027-01-02, 13일 10시 05분의 저장 그대로)
const MY_ACT1_END: String = "res://data/run/my_act1_end.json"


## 타이틀 「내가 끝낸 판」: 직접 논 판의 1막 끝에서. ending = 남작을 이긴 밤의 엔딩부터, 아니면 저장한 13일 아침 그대로.
## 저장은 본편 · 시험판과 따로. 저장 판이 바뀌어 못 열면 false
func start_my_act1_end(ending: bool) -> bool:
	use_saves(MY_SAVES)
	if not load_run(MY_ACT1_END):
		use_saves("")
		return false
	if ending:  # begin_act2가 적어 둔 것을 되돌림: 엔딩을 다시 보고 고르면 13일 새벽부터
		for key: String in run.field_flags.keys():
			if key == Flags.ACT2 or key == Flags.ACT1_ENDING_SEEN or key.begins_with(Flags.ACT2_SCENE) or key.begins_with(Flags.ACT1_BARON):
				run.field_flags.erase(key)
		run.act_over = "won:east"
	save_dawn()
	return true


func continue_my_act1_end() -> bool:
	use_saves(MY_SAVES)
	if load_run():
		return true
	use_saves("")
	return false


func has_my_act1_end() -> bool:
	return FileAccess.file_exists(user_file(MY_SAVES + "save.json"))


## 새 게임의 맨 앞: 시작 전투 「붉은달 성의 밤」을 아직 안 끝냈나. 도중에 껐다 켜면 그 전투 처음부터
const OPENING_BATTLE: String = "res://data/encounters/dark/opening.tres"
const OPENING_DUE: String = "opening_battle"


func opening_battle_due() -> bool:
	return run != null and run.prologue and run.field_flags.has(OPENING_DUE)


## 「새 게임 시작」: 새 이야기 + 맨 앞에 시작 전투
func start_new_game() -> void:
	start_new_run()
	run.field_flags[OPENING_DUE] = true
	save_run()


## 시작 전투를 끝냄 (건너뛰기도): 다시 안 나옴
func opening_battle_done() -> void:
	selected_encounter = null
	if run != null:
		run.field_flags.erase(OPENING_DUE)
		save_run()


## 런의 다음 화면 (필드 모드면 필드, 아니면 전투)
func run_scene() -> String:
	if run != null and run.act_over != "":  # 1막이 끝난 저장 (C-224): 엔딩 · 「1막 완료」 화면
		return ENDING_SCENE
	if run != null and run.reward_pending:  # 귀환 정산 도중에 끈 저장 (C-224): 보상 화면부터
		return REWARD_SCENE
	if opening_battle_due():
		selected_encounter = load(OPENING_BATTLE)
		return BATTLE_SCENE
	if run != null and run.prologue:
		return TERRITORY_SCENE  # 0일 낮부터
	if run != null and run.night_done and run.spoils.picks_left == 0:
		return TERRITORY_SCENE  # 쉬기 뒤 저장 → 새벽 영지에서 이어하기
	if run != null and bool(run.defense.hunters.get("active", false)):  # 사냥꾼의 밤 도중 (C-050): 지금 웨이브부터
		field_encounter = run.defense.hunters_encounter()
		hunters_battle = true
		return BATTLE_SCENE
	return NIGHT_MAP_SCENE if run != null else BATTLE_SCENE


# ── 저장 파일 (C-224) ─────────────────────────────────
# 쓰다가 꺼져도 남도록: 옆 파일 (.tmp)에 다 쓴 뒤 이름을 바꾸고, 바로 앞 저장은 .bak으로 남긴다.

## 저장 하나를 안전하게 씀. 못 쓰면 false (앞 저장은 그대로)
func _write_save(path: String, text: String) -> bool:
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		push_error("저장 실패: %s" % FileAccess.get_open_error())
		return false
	file.store_string(text)
	file.flush()
	var failed: bool = file.get_error() != OK
	file.close()
	if failed:
		push_error("저장 실패: 파일을 끝까지 쓰지 못함 (%s)" % path)
		DirAccess.remove_absolute(path + ".tmp")
		return false
	if not _parse_save(path).is_empty():  # 깨진 저장으로 멀쩡한 .bak을 덮지 않음
		if FileAccess.file_exists(path + ".bak"):
			DirAccess.remove_absolute(path + ".bak")
		DirAccess.rename_absolute(path, path + ".bak")
	elif FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	if DirAccess.rename_absolute(path + ".tmp", path) == OK:
		return true
	push_error("저장 실패: 이름을 바꾸지 못함 (%s)" % path)
	return false


## 저장 파일을 읽음. 없거나 · 깨졌거나 · 지금 버전에서 못 여는 저장이면 {}
func _parse_save(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()  # parse_string()은 깨진 파일마다 엔진 오류를 찍음
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return {}
	var data: Dictionary = json.data
	if int(data.get("version", 0)) != RunState.SAVE_VERSION or not ResourceLoader.exists(String(data.get("plan", ""))):
		return {}
	if not bool(data.get("oath_story", false)):  # 지난 이야기의 저장은 안 엶 (타이틀이 한 줄로 알림)
		return {}
	return data


## 이 저장으로 실제 읽을 파일: 그 파일 → (바꿔치기 도중에 꺼졌으면) .tmp → (깨졌으면) 바로 앞 저장 .bak. 없으면 ""
func _readable_save(path: String) -> String:
	if not _parse_save(path).is_empty():
		return path
	if not _parse_save(path + ".tmp").is_empty():
		return path + ".tmp"
	if (FileAccess.file_exists(path) or FileAccess.file_exists(path + ".tmp")) and not _parse_save(path + ".bak").is_empty():
		return path + ".bak"
	return ""


func _remove_save(path: String) -> void:
	for each: String in [path, path + ".tmp", path + ".bak"]:
		if FileAccess.file_exists(each):
			DirAccess.remove_absolute(each)


## 「이어하기」가 읽을 저장: 밤 중단 저장 → 자동 저장 → (둘 다 못 열면) 마지막 새벽 · 직접 저장 중 나중 것. 없으면 ""
func _continue_path() -> String:
	for path: String in [suspend_path, save_path]:
		if _readable_save(path) != "":
			return path
	var best: String = ""
	var best_time: int = -1
	for path: String in [dawn_path, manual_path]:
		var real: String = _readable_save(path)
		if real != "" and FileAccess.get_modified_time(real) > best_time:
			best = path
			best_time = FileAccess.get_modified_time(real)
	return best


## 저장 파일에서 이어하기. 밤 지도 중단 저장이 있으면 그 핀에서. 열 수 있는 저장이 없으면 false
func load_run(path: String = "") -> bool:
	if path == "":
		path = _continue_path()
	var real: String = _readable_save(path) if path != "" else ""
	if real == "":
		return false
	_reset_session()
	var parsed: Dictionary = _parse_save(real)
	run = RunState.from_dict(load(String(parsed.plan)), parsed)
	run.rng.randomize()
	if parsed.has("night_map") and not (load(String(parsed.night_map.map)) as NightMapData).site(NightMapLogic.renamed_site(String(parsed.night_map.site))).is_empty():  # 옛 지도 (C-117 전)의 중단 저장은 버림
		night_map = NightMapLogic.from_dict(parsed.night_map, load(FIELD_RULES))
		night_map.rng.randomize()
		run.quests.watch(night_map)
		field_region_chosen = true
	if path == suspend_path:  # 중단 저장은 불러오면 지움: 전투를 되돌리는 용도가 아님 (day-cycle.md 2장). 밤 지도가 열리면 그 자리에서 다시 저장함
		clear_suspend()
	saved_mark = progress_mark()  # 불러온 그대로면 「저장 안 한 진행」 없음
	return true


## 밤에 영주가 쓰러짐 (햇빛 · 전투): 마지막 새벽으로 (없으면 마지막 저장 = 이 밤 출발). 중단 저장은 지움
func load_last_dawn() -> bool:
	clear_suspend()
	var dawn: bool = _readable_save(dawn_path) != "" and _saved_day(dawn_path) <= _saved_day(save_path)  # 옛 저장을 불러와 다시 하는 중이면 (C-207) 나중 새벽으로 건너뛰지 않게
	return load_run(dawn_path if dawn else save_path) or load_run()


## 핀 하나를 끝낼 때마다 (field-play.md 8장): 런 + 지금 밤 지도
func save_suspend() -> bool:
	if run == null or night_map == null:
		return false
	var data: Dictionary = run.to_dict()
	data["plan"] = run.plan.resource_path
	data["night_map"] = night_map.to_dict()
	return _write_save(suspend_path, JSON.stringify(data, "\t"))


func clear_suspend() -> void:
	_remove_save(suspend_path)


## 귀환한 새벽 자동 저장 (field.md 6장) + 사본 (밤에 쓰러지면 여기로)
## 1막을 진 판이면 새벽 사본은 그대로 둠: 거기로 되돌아가야 함
func save_dawn() -> void:
	if not save_run():
		return
	clear_suspend()
	if run.act_over != "":
		return
	_keep_dawn_prev()
	_write_save(dawn_path, FileAccess.get_file_as_string(save_path))


## 새 새벽을 쓰기 직전: 하루라도 이른 새벽이면 「앞선 새벽」으로 남김. 옛 저장을 불러와 날이 되돌아갔으면 앞날의 사본은 지움
func _keep_dawn_prev() -> void:
	var day: int = _saved_day(save_path)
	var last: int = _saved_day(dawn_path)
	if last > 0 and last < day:
		_write_save(dawn_prev_path, FileAccess.get_file_as_string(_readable_save(dawn_path)))
	elif _saved_day(dawn_prev_path) >= day:
		_remove_save(dawn_prev_path)


## 1막을 진 뒤 되돌아갈 수 있는 새벽들 (이른 날부터). {path, day}
func rewind_dawns() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var over_day: int = _saved_day(save_path)
	for path: String in [dawn_prev_path, dawn_path]:
		var day: int = _saved_day(path)
		if day <= 0 or day > over_day or String(_parse_save(_readable_save(path)).get("act_over", "")) != "":  # 진 채로 덮인 옛 사본 · 다른 시간의 새벽은 뺌
			continue
		if list.is_empty() or int(list[-1].day) < day:
			list.append({"path": path, "day": day})
	return list


## 그 새벽으로 되돌아가 거기서부터 다시 (자동 저장 · 마지막 새벽도 그날로). 직접 저장은 그대로
func rewind_to(path: String) -> bool:
	if not load_run(path):
		return false
	clear_suspend()
	save_dawn()
	return true


## 해 질 녘 출발: 지역을 정하고 자동 저장 → 밤 (해 질 녘 준비 「출발」 · 영지 포탈 「예」 공통, screens.md ①⑱)
func depart_to_field(region_id: String) -> void:
	run.region = region_id
	field_region_chosen = true
	if not run.went_out():
		run.field_flags[Flags.FIRST_OUT] = run.current_day()
	night_map = null
	clear_suspend()
	save_run()
	get_tree().change_scene_to_file(NIGHT_MAP_SCENE)

## 밤 출발 시 자동 저장. 이 밤에 지면 여기로 돌아온다 (영주 사망 = 마지막 저장으로)
func save_run() -> bool:
	if run == null:
		return false
	var data: Dictionary = run.to_dict()
	data["plan"] = run.plan.resource_path
	if not _write_save(save_path, JSON.stringify(data, "\t")):
		return false
	saved_mark = progress_mark()
	saved_clock = Time.get_time_string_from_system().left(5)
	return true


## 메뉴 「저장하기」 (C-207): 낮이면 언제든. 이어하기가 읽는 저장 + 직접 저장 사본. 영지 화면이면 카메라 · 배속도 (C-242)
func save_manual() -> bool:
	var scene: DayScreen = _day_scene()
	if scene != null:
		run.day_view = scene.day_view_now()
	if not save_run():
		return false
	return _write_save(manual_path, FileAccess.get_file_as_string(save_path))


## 지금 화면이 낮 영지면 그 화면 (C-242), 아니면 null
func _day_scene() -> DayScreen:
	return get_tree().current_scene as DayScreen if is_inside_tree() else null


## 나갈 때 저장할 수 있나 (C-242): 영지 화면이고 하루를 닫는 중 · 떠나는 중이 아님
func can_save_leaving() -> bool:
	var scene: DayScreen = _day_scene()
	return run != null and scene != null and scene.can_leave()


## 영지에서 타이틀 · 종료 · 창 ✕ (C-242): 지금 모습 그대로 자동 저장 (직접 저장 · 마지막 새벽은 안 덮음). 저장했으면 true
func save_leaving() -> bool:
	if not can_save_leaving():
		return false
	run.day_view = _day_scene().day_view_now()
	return save_run()


## 창 ✕ · Alt+F4 (C-242): 영지면 묻지 않고 저장. 밤 지도는 핀마다 저장하므로 그대로
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_leaving()


## 「불러오기」 목록 (C-207): 직접 저장 · 마지막 새벽 · 자동 저장. 자동 저장이 위 둘과 같은 파일이면 뺌
func save_slots() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var seen: Array[String] = []
	for entry: Array in [["manual", manual_path, "직접 저장"], ["dawn", dawn_path, "마지막 새벽"], ["auto", save_path, "자동 저장"]]:
		var path: String = entry[1]
		var real: String = _readable_save(path)
		if real == "" or seen.has(FileAccess.get_md5(real)):
			continue
		var parsed: Dictionary = _parse_save(real)
		seen.append(FileAccess.get_md5(real))
		var at: int = FileAccess.get_modified_time(real) + int(Time.get_time_zone_from_system().bias) * 60
		var d: Dictionary = Time.get_datetime_dict_from_unix_time(at)
		list.append({"id": entry[0], "path": path, "title": entry[2],
			"info": "%s   (%d월 %d일 %02d:%02d 저장)" % [_slot_when(parsed), d.month, d.day, d.hour, d.minute]})
	return list


## 타이틀 「이어하기」 옆 글 (C-212): 「제 5일차 · 잿불 마을」 (load_run()이 읽을 저장 기준). 열 수 있는 저장이 없으면 ""
func continue_info() -> String:
	var path: String = _continue_path()
	if path == "":
		return ""
	var night: bool = path == suspend_path
	var data: Dictionary = _parse_save(_readable_save(path))
	var t: Dictionary = data.get("territory", {})
	if t.is_empty():
		return "%d일 밤" % (int(data.get("night_index", 0)) + 1)
	var out: bool = night or bool(data.get("reward_pending", false)) or (not bool(data.get("prologue", false)) and not bool(data.get("night_done", false)))  # 밤에 나가면 영지는 이미 다음 날이라 밤 날짜로 (출발 자동 저장도, _slot_when과 같은 조건)
	var text: String = "제 %d일차%s" % [int(data.get("night_index", 0)) + 1 if out else int(t.get("day", 1)), " 밤" if out else ""]
	var over: String = String(data.get("act_over", ""))
	if over != "":  # 1막이 끝난 저장 (C-224): 이긴 판 · 진 판 (엔딩에서 새벽을 고름)
		text = "피의 깃발" if over.begins_with("won") else "제 %d일차 · 무너진 밤" % int(t.get("day", 1))
	var land: String = _saved_place(t)
	return text if land == "" else "%s · %s" % [text, land]


## 저장 속 영지 이름 (AuditLogic.place_name()과 같은 규칙). 1일에 아직 이름을 듣기 전이면 ""
func _saved_place(t: Dictionary) -> String:
	var audit: Dictionary = t.get("audit", {})
	var result: Dictionary = audit.get("result", {})
	if bool(result.get("done", false)) and String(result.get("grade", "")) in ["S", "A", "B"]:
		var given: String = String((t.get("secret", {}) as Dictionary).get("estate_name", ""))
		return given if given != "" else "잿불령"
	return "잿불 마을" if bool(audit.get("ledger_told", true)) or int(t.get("day", 1)) >= 2 else ""


func _slot_when(data: Dictionary) -> String:
	var t: Dictionary = data.get("territory", {})
	if t.is_empty():
		return "%d일 밤" % (int(data.get("night_index", 0)) + 1)
	if String(data.get("act_over", "")).begins_with("won"):  # C-224
		return "피의 깃발 · 제 %d일차" % int(t.get("day", 1))
	if bool(data.get("reward_pending", false)):
		return "%d일 밤 귀환" % (int(data.get("night_index", 0)) + 1)
	if not bool(data.get("prologue", false)) and not bool(data.get("night_done", false)):
		return "%d일 밤 출발" % (int(data.get("night_index", 0)) + 1)
	var m: int = 360 + int(t.get("minute", 0))
	return "제 %d일차 · %02d:%02d" % [int(t.get("day", 1)), m / 60 % 24, m % 60]


func _saved_day(path: String) -> int:
	var real: String = _readable_save(path)
	return int((_parse_save(real).get("territory", {}) as Dictionary).get("day", 0)) if real != "" else 0


## 고른 저장을 불러옴 (C-207). 밤 중단 저장은 지움 (다음 「이어하기」가 그 밤으로 안 가게)
func load_slot(path: String) -> bool:
	if not load_run(path):
		return false
	clear_suspend()
	return true


## 마지막 저장 뒤 진행이 있나 (C-071 ⑩ 메뉴로 나가기 확인): 영지 날 · 분으로 어림
var saved_mark: String = ""
var saved_clock: String = ""


func progress_mark() -> String:
	if run == null or run.territory == null:
		return ""
	return "%d:%d" % [run.territory.day, run.territory.minute]


func unsaved_progress() -> bool:
	return run != null and progress_mark() != saved_mark


func has_save() -> bool:
	return FileAccess.file_exists(save_path) or _continue_path() != ""


func delete_save() -> void:
	for path: String in [save_path, manual_path, dawn_prev_path]:
		_remove_save(path)


func delete_dawn() -> void:
	_remove_save(dawn_path)


func end_run() -> void:
	_reset_session()
	run = null


## 저장 파일은 있는데 지난 이야기의 것이라 못 여나 (타이틀 「이어하기」 글)
func has_old_story_save() -> bool:
	for path: String in [save_path, dawn_path, manual_path, suspend_path]:
		if FileAccess.file_exists(path):
			var json := JSON.new()
			if json.parse(FileAccess.get_file_as_string(path)) == OK and json.data is Dictionary and not bool((json.data as Dictionary).get("oath_story", false)):
				return true
	return false
