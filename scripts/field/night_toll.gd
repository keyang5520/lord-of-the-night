class_name NightToll
extends RefCounted
## 밤 전투가 남기는 셈 하나: 의심 · 잃는 전리품 · 알림. 지도 상태를 모르고, 받은 값으로만 셈해 돌려줌 (NightMapLogic.take_toll이 붙임)

var suspicion: int = 0
## 바뀐 전리품 (null = 그대로)
var loot: Variant = null
## 이 밤 얻은 피의 비율 전 합 (−1 = 그대로)
var blood_full: float = -1.0
var said: String = ""


## 큰길에서 싸움 (C-097): 내일 의심 +
static func road(add: int) -> NightToll:
	var toll := NightToll.new()
	toll.suspicion = add
	toll.said = "큰길에서 싸웠다. 지나가던 눈이 많았다. (내일 의심 +%d)" % add
	return toll


## 교회 사람들을 침
static func church(add: int) -> NightToll:
	var toll := NightToll.new()
	toll.suspicion = add
	toll.said = "교회 사람들을 쳤다. 내일 소문이 돌 것이다. (의심 +%d)" % add
	return toll


## 털다가 짐 (C-118): 그 자리에서 얻은 것을 다 잃음
static func greed(have: Dictionary, gained: Dictionary, have_blood_full: float, gained_blood: int) -> NightToll:
	var toll := NightToll.new()
	var left: Dictionary = have.duplicate()
	for key: String in gained:
		left[key] = int(left.get(key, 0)) - int(gained[key])
		if int(left[key]) == 0:
			left.erase(key)
	toll.loot = left
	toll.blood_full = maxf(have_blood_full - gained_blood, 0.0)
	toll.said = "욕심이 과했다. 이 자리에서 얻은 것을 모두 잃었다."
	return toll


## 쫓겨 돌아옴 (C-203 2-9 · C-204): 그 밤 전리품을 keep만큼만 남김 (따라온 사람은 그대로) · 의심 +
static func rout(have: Dictionary, keep: float, add: int) -> NightToll:
	var toll := NightToll.new()
	var left: Dictionary = have.duplicate()
	for key: String in have:
		if int(have[key]) > 0 and key != "residents":
			left[key] = floori(int(have[key]) * keep)
			if int(left[key]) == 0:
				left.erase(key)
	toll.loot = left
	toll.suspicion = add
	toll.said = "영주가 쓰러졌다. 쫓겨 성으로 돌아왔다. (이 밤 전리품 절반 · 내일 의심 +%d)" % add
	return toll
