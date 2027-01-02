class_name GameSettings
extends RefCounted
## 설정 창에서 켜고 끄는 것 (소리 · 읽기 · 연출). settings.cfg에 저장. 화면 · 소리는 전역 상태(GameStore)를 거치지 않고 이것만 봄

static var now := GameSettings.new()

var fx_shake: bool = true
var fx_numbers: bool = true
## 읽기 편하게: 대사 · 도움말 글자 크게 · 또렷한 글자 (고대비)
var big_text: bool = false
var high_contrast: bool = false
## 약한 전투는 묻지 않고 즉결 (C-163): 켜면 즉결 조건이 맞는 핀은 [싸운다] / [즉결] 창 없이 바로 결과 (기본 끔)
var instant_no_ask: bool = false
## 밤 지도의 채집 · 상자 · 샘에서 짧은 손놀이를 함 (끄면 고르는 즉시 기본 양)
var hand_plays: bool = true
## 노림에 답할 스킬을 늘 알려 주기 (끄면 처음 몇 번만)
var menace_help: bool = false
var sfx_volume: float = 0.8
## 배경음 켬 / 끔 (C-212) · 크기 (0~1)
var bgm_on: bool = true
var music_volume: float = 0.6


func read_from(path: String) -> void:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	fx_shake = bool(cfg.get_value("battle", "shake", fx_shake))
	fx_numbers = bool(cfg.get_value("battle", "numbers", fx_numbers))
	big_text = bool(cfg.get_value("read", "big_text", big_text))
	high_contrast = bool(cfg.get_value("read", "high_contrast", high_contrast))
	instant_no_ask = bool(cfg.get_value("battle", "instant_no_ask", instant_no_ask))
	hand_plays = bool(cfg.get_value("night", "hand_plays", hand_plays))
	menace_help = bool(cfg.get_value("battle", "menace_help", menace_help))
	sfx_volume = clampf(float(cfg.get_value("audio", "sfx_volume", sfx_volume)), 0.0, 1.0)
	bgm_on = bool(cfg.get_value("audio", "bgm", bgm_on))
	music_volume = clampf(float(cfg.get_value("audio", "music_volume", music_volume)), 0.0, 1.0)


func write_to(path: String) -> void:
	var cfg := ConfigFile.new()
	cfg.load(path)
	cfg.set_value("battle", "shake", fx_shake)
	cfg.set_value("battle", "numbers", fx_numbers)
	cfg.set_value("read", "big_text", big_text)
	cfg.set_value("read", "high_contrast", high_contrast)
	cfg.set_value("battle", "instant_no_ask", instant_no_ask)
	cfg.set_value("night", "hand_plays", hand_plays)
	cfg.set_value("battle", "menace_help", menace_help)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("audio", "bgm", bgm_on)
	cfg.set_value("audio", "music_volume", music_volume)
	cfg.save(path)
