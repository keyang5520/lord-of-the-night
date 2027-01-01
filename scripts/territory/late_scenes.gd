class_name LateScenes
extends LieScenes
## 8 ~ 11일 낮, 문 앞에 온 사람들의 장면 (규칙 · 결과는 LateDays). 거짓말 줄기가 감찰 뒤에도 마을의 입으로 돌아옴.
## 8일 「금니 바르그」는 말을 타고 와서 돌아갈 때까지 움직이는 장면. 한낮이라 미라벨은 문 안에만 (HouseLife).

const NOON: Color = Color(1.0, 0.93, 0.7, 0.05)
## 말이 서는 곳 (그림 왼쪽 끝) · 기다리는 곳 · 말이 차지하는 칸 · 설 줄 (앞의 것부터, 빈 줄)
const HORSE_X: float = -8.6
const RIDER_X: float = -10.5
const HORSE_CELLS: int = 4
## 금화 한 번 튕기는 초
const FLIP: float = 0.7
const HORSE_ROWS: Array[float] = [5.7, 6.7, 4.7, 7.7, 8.7]


func late(name: String) -> CutsceneData:
	if name == "varg":
		return _data(_varg())
	var steps: Array = [{"do": "camera", "at": _road[0] + Vector2(0, 1)}, {"do": "caption", "text": "%d일 낮 · 영주 집 문 앞" % _t.day}, {"do": "actor", "id": "mirabel", "at": _road[0], "sprite": "lord"}]
	for row: Array in LieUi.LATE_CAST.get(name, []):
		steps.append({"do": "actor", "id": row[0], "at": _road[0] + (row[1] as Vector2), "sprite": row[0]})
	match name:
		"after":
			steps.append_array(_after())
		"door":
			steps.append_array(_door())
		"eyes":
			steps.append_array(_eyes())
	steps.append({"do": "caption", "text": ""})
	return _data(steps)


func _mate(named: String) -> bool:
	return _run.has_named(named)


## 고르기 하나: 누르면 결과를 적고, 말한 뒤 결과 줄
func _pick(node_name: String, text: String, name: String, how: String, after: Array) -> Dictionary:
	return {"name": node_name, "text": LieThread.option_text(_run, text, LateDays.outcomes(_run, name)[how]), "on": func() -> Array:
		var line: String = LateDays.answer(_run, name, how)
		_log(line)
		return after + [_say("", line)]}


# ── 8일: 금니 바르그 ───────────────────────────────────

## 장면을 열기 전에 말을 탄 채 기다리는 칸 (지도 칸)
static func rider_cell(t: TerritoryLogic) -> Vector2:
	return t.castle_center() + Vector2(RIDER_X, open_row(t, HORSE_X, HORSE_CELLS, HORSE_ROWS))


func _varg() -> Array:
	var row: float = open_row(_t, HORSE_X, HORSE_CELLS, HORSE_ROWS)
	var door: bool = HouseLife.fits(_scene.grid_view, _t)  # 커진 집은 커튼과 문 연출을 뺌
	var out: bool = _run.went_out()
	var first: bool = int(_run.field_flags.get(Flags.FIRST_OUT, 0)) == 1  # 처음 나간 밤이 1일이었나
	var night: String = "첫날 밤에" if first else "밤에"
	var gate: Vector2 = _free(Vector2(-1.5, 5.5))
	var sebas: Vector2 = _free(Vector2(0.4, 5.3), [gate])
	var porch: Vector2 = _free(Vector2(1.6, 5.0))
	var bench: Vector2 = _free(Vector2(4.5, 5.4), [porch])
	var down := Vector2(HORSE_X + 2.0, row + 0.6)
	var steps: Array = [SceneCue.music("day"), {"do": "hide_people"}, {"do": "fronts"}, {"do": "zoom", "px": ZOOM}, {"do": "camera", "at": Vector2(0.4, 3.7 + (row - HORSE_ROWS[0]) * 0.6)}, {"do": "tone", "color": NOON}]
	if door:
		steps.append({"do": "house_set", "curtain": true})
	steps.append_array([{"do": "caption", "text": "%d일 낮" % _t.day}, {"do": "actor", "id": "tobin", "at": bench}, _look("tobin", RIGHT), {"do": "actor", "id": "sebas", "at": porch}, _look("sebas", RIGHT)])
	for i in 3:  # 통나무를 다듬는 중
		steps.append_array([_hop_to("tobin", bench, 2.0), _wait(0.2)])
	# 말에서 내려 금화를 튕기며 걸어옴
	steps.append_array([SceneCue.sound("hoofs"), {"do": "roll", "from": Vector2(-15.5, row), "to": Vector2(HORSE_X, row), "sec": 3.0, "art": "varg_ride_"}, {"do": "caption", "text": ""}, _look("sebas", LEFT), _wait(0.5),
		{"do": "actor", "id": "varg", "at": down, "sprite": "varg"}, _look("varg", DOWN), {"do": "prop", "id": "cart", "at": Vector2(HORSE_X, row), "art": "varg_horse_"},
		_hop_to("varg", down + Vector2(0.4, 0.1), 6.0), _look("varg", RIGHT), _wait(0.4), {"do": "coin", "from": "varg", "loop": true, "sec": FLIP, "high": 22.0},
		SceneCue.sound("coin"), SceneCue.sound("coin", FLIP * CoinFx.REST), SceneCue.sound("coin", FLIP * CoinFx.REST * 2.0),  # 처음 세 번만
		_pace("sebas", 2.4), _go("sebas", _route(porch, sebas)), _look("sebas", LEFT),
		_pace("varg", 2.0), _go("varg", _through(down + Vector2(0.4, 0.1), [_free(Vector2(-3.2, 6.2)), gate])), _look("varg", RIGHT), _wait(0.4),
		_say("sebas", "어느 댁에서 오셨습니까."), _say("varg", "바르그요. 다들 금니라고 부르지. 땅을 못 내놓겠다니, 남작님 답장을 가져왔소.")])
	steps.append(SceneCue.music("day", SceneCue.SOFT))
	if door:
		steps.append_array([SceneCue.sound("door_peek"), {"do": "house_set", "open": HouseLife.HALF, "who": "lord"}, _wait(0.5)])
	steps.append_array([_say("varg", "오늘 해가 지기 전에 마을을 비우시오. 그러면 아무도 안 다치오."), _say("sebas", "감찰은 이미 끝났습니다. 남작님도 보고 가셨지요.", "stern"),
		_say("varg", "감찰관 장부가 수도에 닿으려면 닷새가 걸리오. 그 전에는 아직 누구 땅도 아니지."), _wait(0.4)])
	# 토빈을 알아봄. 자리는 모두 토빈에게서 잼
	var far: Vector2 = _free(bench + Vector2(1.4, 0.2), [porch])
	var near: Vector2 = _free(far + Vector2(-2.3, 0.3), [far])
	var spot: Vector2 = _free(near + Vector2(-1.0, 0.4), [near, far])
	var between: Vector2 = near.lerp(far, 0.48) + Vector2(0, -0.2)
	var back: Vector2 = near + (near - far).normalized() * 0.5
	if not _clear(near, back):
		back = near
	var start: Vector2 = bench.lerp(far, 0.35)
	steps.append_array([_go("varg", _through(gate, [_free(Vector2(-0.9, 6.4)), spot])), _look("varg", bench - spot), _look("sebas", RIGHT), _wait(0.5),
		_look("tobin", spot - bench), _hop_to("tobin", start, 6.0), _wait(0.7), _say("varg", "여기 있었군. 내가 지하에 넣어 둔 목수."),
		_go("varg", _route(spot, near)), _look("varg", far - near), _pace("tobin", 1.6), _go("tobin", _route(start, far)), _look("tobin", near - far),
		_say("tobin", "저, 저는 이제… 여기 목수예요."),
		_pace("sebas", 6.0), _go("sebas", _route(sebas, between)), _look("sebas", near - between), _hop_to("varg", back, 2.0), _wait(0.3),
		_say("sebas", "들으셨지요. 저희 목수입니다.", "stern"), _wait(0.4),
		_say("varg", "%s 저 녀석을 찾으러 사람을 하나 보냈소. 그런데 빈손으로 돌아왔더군." % night)])
	if out:
		steps.append(SceneCue.hush())
		steps.append(_say("varg", "대신 재미있는 걸 봤다고 했소. 한밤중에 뒷문으로 나가는 아가씨를."))
		steps.append_array(WatchingLight.memory(_t))
		steps.append_array([_wait(0.6), _say("mirabel", "(속마음) …나를 본 사람이 있었어.", "flustered")])
	# 문 앞으로 → 문이 닫힘 → 첫날의 핑계
	var knock: Vector2 = _free(Vector2(0.4, 6.0))
	var guard: Vector2 = _free(Vector2(1.5, 5.1), [knock])
	steps.append_array([_go("varg", _through(back, [_free(Vector2(1.6, 6.4)), knock])), _look("varg", UP)])
	steps.append(SceneCue.hush())  # 밤에 나간 적이 없어 회상이 없는 판은 여기서부터 멎음
	if door:
		steps.append_array([SceneCue.sound("shut_bolt"), {"do": "house_set", "open": HouseLife.SHUT, "who": ""}])
	steps.append_array([_wait(0.8), _say("varg", "그런데 영애께서는 %s 「%s」고 하셨다면서?" % ["그날 밤" if first else "첫날 밤", LieThread.said(_run)]),
		_pace("sebas", 5.0), _go("sebas", _route(between, guard)), _look("sebas", LEFT), _say("sebas", "아가씨는 한번 한 말은 지키시는 분입니다.", "stern"),
		_say("varg", "그럼 오늘 밤도 %s고 전하시오. 밖에 나오면 다칠 테니까." % ("누워 계시라" if LieThread.said(_run) == String(LieThread.ALIBI.sick.said) else "꼭 그러시라")), _wait(0.4),
		_look("varg", RIGHT), _wait(0.3)])
	steps.append_array(_toss("varg", "tobin", far))
	steps.append(_say("varg", "이 마을 선금이오. 사람이든 땅이든 다 값이 있지. 나는 그걸 잘 알아."))
	if _mate("h_kas"):
		steps.append(_say("h_kas", "(문 뒤에서, 작게) 저 자가 내 목값을 매겼어. 은화 여섯. 깎은 거래."))
	steps.append(_wait(0.5))
	if door:
		steps.append_array([SceneCue.sound("door_push"), {"do": "house_set", "open": HouseLife.WIDE, "who": "lord"}, _wait(0.7)])
	steps.append_array([_look("varg", UP), {"do": "choice", "who": "", "text": "", "options": _varg_options(knock, far, guard, row, night if out else "")}])
	return steps + [{"do": "caption", "text": ""}, {"do": "zoom", "px": _scene.grid_view.zoom_px}]


## 고르기 셋: 저마다 대답하고, 바르그가 떠나고, 남은 셋이 이야기함. night = 그 밤을 부르는 말 ("" = 나간 적 없음)
func _varg_options(knock: Vector2, tobin: Vector2, sebas: Vector2, row: float, night: String) -> Array:
	var after: Array = _after_varg(tobin, sebas, night)
	var asked: Array = [_say("mirabel", "당신은 얼마였는데?", "troubled"), _wait(1.6), _look("varg", LEFT), _wait(0.5), _say("varg", "…여섯 살 때, 은화 두 닢."), _wait(0.6)]
	var back: Array = [_say("mirabel", "돌려줄게. 우리는 안 파는 물건이라서.", "smug"), _look("varg", RIGHT)] + _toss("tobin", "varg", knock) + [_say("varg", "하! 안 파는 물건이 제일 비싸게 팔리지.")]
	return [
		_pick("Late_back", "「돌려줄게. 우리는 안 파는 물건이라서.」", "varg", "back", back + _ride_off(knock, row, false) + after),
		_pick("Late_kept", "「고마워. 콜록, 약값에 보탤게.」", "varg", "kept", [_say("mirabel", "고마워요. 콜록, 약값에 보탤게요.", "cough"),
			_say("varg", "…받는 사람은 처음이군."), _say("sebas", "영수증을 써 드릴까요? 돌려받으실 일은 없겠지만.", "smile")] + _ride_off(knock, row, false) + after),
		_pick("Late_asked", "「당신은 얼마였는데?」", "varg", "asked", asked + _ride_off(knock, row, true) + after
			+ [_say("tobin", "저, 이 금화는… 어떡하죠?"), _wait(0.5), _say("mirabel", "잘 갖고 있어. 내가 직접 돌려줄 거야.", "angry"), _wait(1.5)])]


## 바르그가 말을 타고 떠남 (glance = 가다 한 번 돌아봄)
func _ride_off(from: Vector2, row: float, glance: bool) -> Array:
	var way: Vector2 = _free(Vector2(-3.2, 6.4))
	var steps: Array = [_pace("varg", 2.6), _go("varg", _route(from, way))]
	if glance:
		steps.append_array([_wait(0.7), _look("varg", RIGHT), _wait(0.9)])
	return steps + [_go("varg", _route(way, Vector2(HORSE_X + 2.2, row + 0.6))), {"do": "leave", "id": "varg"}, SceneCue.sound("hoofsgo"),
		{"do": "roll", "from": Vector2(HORSE_X, row), "to": Vector2(-15.8, row), "sec": 2.6, "art": "varg_ride_", "flip": true, "even": true}, {"do": "prop", "id": "cart"}]


func _after_varg(tobin: Vector2, sebas: Vector2, night: String) -> Array:
	var at: Vector2 = _free(Vector2(2.7, 5.6), [sebas])
	var steps: Array = [_pace("tobin", 3.0), _go("tobin", _route(tobin, at)), _look("tobin", LEFT), _look("sebas", UP), _wait(0.3), SceneCue.music("day", SceneCue.LOW), _say("tobin", "저 사람이에요. 저를 지하에 가둔 사람.")]
	if night != "":
		steps.append(_say("mirabel", "%s 지켜본 것도 저 사람 부하였어. 그래서 남작이 다 알고 있던 거야." % night, "troubled"))
	return steps + [_say("sebas", "오늘 밤에 올 겁니다. 해가 지기 전에 준비하겠습니다.", "stern"), _wait(0.3)]


func _pace(id: String, cells: float) -> Dictionary:
	return {"do": "act", "id": id, "speed": cells}


func _hop_to(id: String, to: Vector2, high: float) -> Dictionary:
	return {"do": "hop", "id": id, "to": to, "sec": 0.24, "high": high}


## 금화를 높이 던짐: 받는 사람이 얼결에 폴짝 (at = 받는 사람이 선 곳), 금화는 그 손에 남음
func _toss(from: String, to: String, at: Vector2) -> Array:
	return [SceneCue.sound("toss9"), {"do": "coin", "from": from, "to": to, "sec": 0.9, "high": 46.0}, _wait(0.9), _hop_to(to, at, 3.0), _wait(0.3)]


# ── 9일: 어젯밤의 뒤 ───────────────────────────────────

## 막은 다음 날: 남겨진 어린 병사가 본 것을 말하자, 마을이 첫날의 그 거짓말을 대신 해 줌
func _after() -> Array:
	var steps: Array = [_say("", "선발대가 달아난 자리에 북 하나와 병사 하나가 남았습니다. 투구가 어깨까지 내려옵니다.")]
	if _mate("h_brann"):
		steps.append(_say("h_brann", "앞에 서 있었더니 제 발로 걸어 들어왔어. 칼은 없고, 북채만 있더라."))
	steps.append_array([_say("niko", "저 봤어요. 어젯밤에 저 아가씨가 그늘에서… 손이… 대장님이 위로 떨어졌어요!"), _say("", "마을 사람들이 하던 일을 멈춥니다.")])
	if LieThread.trusted(_run):
		steps.append_array([_say("tobin", "무슨 소리야. 우리 영주님은 어젯밤 「%s」." % LieThread.said(_run)), _say("", "「첫날도 그러셨고.」 「오늘도 그러실 거고.」 빵 굽는 사람, 나무 하는 사람, 아이까지 똑같이 말합니다. 똑같은 데서 기침도 합니다."),
			_say("", "아무도 시키지 않았습니다. 미라벨은 세바스를 봅니다. 세바스는 고개를 젓습니다. 정말 아무도 시키지 않았습니다."), _say("mirabel", "…콜록.", "flustered")])
	else:
		steps.append_array([_say("tobin", "무슨 소리야. 영주님은 어젯밤 기도하셨… 아니, 주무셨… 뭐였더라?"), _say("", "세 사람이 세 가지로 대답합니다. 모두 감싸 주려는 얼굴입니다. 그래서 더 어긋납니다."),
			_say("niko", "셋 다예요?"), _say("mirabel", "콜록… 바쁜 밤이었어.", "cough")])
	steps.append({"do": "choice", "who": "niko", "text": "저는 이제 어떻게 되나요? 본 사람은… 어떻게 되나요?", "options": [
		_pick("Late_home", "「집에 가. 본 대로 말해도 돼.」", "after", "home", [_say("mirabel", "집에 가. 본 대로 말해도 돼.", "smug"),
			_say("niko", "정말요? 아무도 안 믿을 텐데요."), _say("mirabel", "응. 나도 매일 겪어.", "troubled")]),
		_pick("Late_stay", "「투구부터 벗어. 여기선 화분으로 써.」", "after", "stay", [_say("mirabel", "투구부터 벗어. 여기선 화분으로 써.", "pout"),
			_say("niko", "…저 북도 칠 줄 알아요. 밥 먹으라고 칠까요?"), _say("", "그날부터 잿불령은 끼니마다 북소리가 납니다. 진군 북밖에 모른답니다.")]),
		_pick("Late_drink", "「졸리지? 눈 감아 봐.」", "after", "drink", [_say("mirabel", "졸리지? 눈 감아 봐.", "troubled"),
			_say("", "아주 조금이었습니다. 덜 자란 맛이 났습니다. 미라벨은 제 목도리를 풀어, 자국 위에 매 줍니다.")])]})
	return steps


## 못 막은 다음 날: 부서진 문 앞의 토빈
func _door() -> Array:
	var steps: Array = [_say("", "마을 문이 누워 있습니다. 토빈이 그 옆에 같이 누워서 경첩을 봅니다."), _say("tobin", "창고는 털렸는데요, 사람은 다 있어요. 세 번 셌어요."),
		_say("tobin", "병사들이 묻더라고요. 영주님 어디 계시냐고. 저희가 뭐랬게요?"),
		_say("tobin", "「%s」! 다 똑같이요. 문은 내줘도 그건 안 내줬어요." % LieThread.said(_run) if LieThread.trusted(_run) else "다들 다르게 말했어요. 병사들이 온 집을 다 뒤지다 지쳐서 갔어요. 일부러 그런 건… 아닌데요.")]
	if _mate("h_brann"):
		steps.append(_say("h_brann", "내가 앞이었어. 문이 무너질 때도 앞이었고. …다음엔 문이 필요 없게 할게."))
	steps.append({"do": "choice", "who": "tobin", "text": "문짝만 한 나무가 없어요. 오늘 밤은 어떡하죠?", "options": [
		_pick("Late_mine", "「내 방문을 떼.」", "door", "mine", [_say("mirabel", "내 방문을 떼. 제일 두꺼워. 햇빛도 안 들어오… 바람도 안 들어오거든.", "flustered"), _say("sebas", "커튼을 한 겹 더 달겠습니다. 문이었던 자리에.", "sigh")]),
		_pick("Late_rest", "「오늘은 다들 자. 문은 내가 볼게.」", "door", "rest", [_say("mirabel", "오늘은 다들 자. 문은 내가 볼게.", "pout"), _say("tobin", "아가씨가요? 이렇게 약하신 분이요?"),
			_say("", "그 밤, 문이 있던 자리에 병약한 아가씨 하나가 의자를 놓고 앉습니다. 숲에서는 아무것도 나오지 않습니다. 나올 리가 없습니다.")])]})
	return steps


# ── 10일: 남작이 보낸 의사 ───────────────────────────────

## 조심한 사람도 피할 수 없는 날. 엘린이 있으면 엘린이, 없으면 커튼 뒤의 토빈이 대신 막아 줌
func _eyes() -> Array:
	var elin: bool = _mate("h_elin")
	var steps: Array = [_say("", "검은 가방을 든 의사가 문 앞에 의자를 놓습니다. 가방에는 남작의 태양 도장이 찍혀 있습니다."),
		_say("의사", "남작님의 병문안입니다. 장부가 너무 깨끗해서 걱정이 되신답니다. 이렇게 아픈 분의 마을이, 이렇게 멀쩡하다니요.", "doctor"),
		_say("의사", "맥만 짚겠습니다. 여기서요. 다들 보시는 데서.", "doctor"), _say("", "마을 사람들이 모여듭니다. 응원하러 온 얼굴입니다. 그래서 더 곤란합니다.")]
	var cover: Array = [_say("h_elin", "제가 먼저 짚을게요. 저도 병자를 보는 사람이니까요."), _say("", "엘린이 미라벨의 손목을 잡습니다. 오래 잡고 있습니다."), _say("h_elin", "(아주 작게) 없네요."), _say("mirabel", "(작게) 느리다고 해. 아주.", "troubled"),
		_say("h_elin", "아주… 아주 느리신 분이네요. 많이 주무셔야겠어요."), _say("", "수녀의 귀가 빨개집니다. 태어나서 처음 하는 거짓말 같습니다. 의사는 수녀의 귀까지 적습니다."), _say("h_elin", "(작게) 저 방금 죄를 지었어요."), _say("mirabel", "(작게) 하나쯤은 괜찮아. 나는 세다가 그만뒀어.", "smug")] if elin else [
		_say("sebas", "아가씨는 볕을 못 보십니다. 커튼 사이로 손만 내밀게 하시지요.", "stern"), _say("", "커튼 사이로 손이 나옵니다. 못이 박이고, 톱밥이 묻은 손입니다."), _say("의사", "…맥이 아주 힘차십니다. 손도, 아주 크시고.", "doctor"),
		_say("", "커튼 뒤에서 토빈이 가늘게 기침합니다. 연습을 많이 한 기침입니다.")]
	var love: bool = RulePath.of(_t) == "love"
	if love:  # 자애: 마을이 줄을 섬
		cover = [_say("tobin", "선생님! 저부터요! 저 어제부터 팔꿈치가 웃겨요!"), _say("", "의사가 고개를 드니 줄이 생겨 있습니다. 모두 소매를 걷고 있습니다. 아픈 데가 없는 사람들이 아픈 데를 의논하고 있습니다."),
			_say("의사", "저는 영애님의 맥을…", "doctor"), _say("", "해가 집니다. 줄은 아직 깁니다. 맨 앞은 또 토빈입니다."), _say("mirabel", "콜록… 나는 다음에 할게.", "smug")]
	var options: Array = [_pick("Late_cover", "「…다들 왜 소매를 걷고 있어?」" if love else "「엘린. 네가 먼저 짚어 줘.」" if elin else "「세바스. 커튼.」", "eyes", "cover", cover),
		_pick("Late_scare", "「짚어 봐. 천천히.」", "eyes", "scare", [_say("mirabel", "짚어 봐. 천천히.", "smug"), _say("", "의사가 손목을 잡습니다. 자리를 옮겨 다시 잡습니다. 자기 맥을 짚어 봅니다. 자기 것은 아주 빠릅니다."),
			_say("mirabel", "(작게) 있어? 나도 가끔 찾아봐.", "troubled"), _say("", "의사는 가방을 두고 갔습니다. 의자도 두고 갔습니다. 신발도 한 짝 두고 갔습니다.")])]
	if _t.gold >= _t.rules.late_eyes_gold:
		options.append(_pick("Late_bribe", "「먼 길 오셨는데, 진찰비는 넉넉히.」", "eyes", "bribe", [_say("sebas", "진찰비입니다. 짚지 않으신 맥까지 쳐서 넣었습니다.", "smile"),
			_say("의사", "…건강하십니다. 눈으로 봐도 알겠군요.", "doctor"), _say("sebas", "명의십니다.", "smile")]))
	steps.append_array(road("doctor"))
	steps.append({"do": "choice", "who": "의사", "portrait": "doctor", "text": "자, 영애. 손목을.", "options": options})
	return steps
