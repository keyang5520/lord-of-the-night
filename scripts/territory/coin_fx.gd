class_name CoinFx
## 금화 튕기기 · 던지기 (MapCutscene의 coin 단계, 「금니 바르그」): 손에서 떠서 빙글 돌고 손으로 돌아옴.

const DARK := Color("1b1020")
const GOLD := Color("ffd75e")
const SHINE := Color("fff3b8")
const HAND: Vector2 = Vector2(9, -9)  # 발에서 손까지 (도트)
const REST: float = 1.7  # 한 번 튕기고 쥐고 있다가 다시 튕기기까지 (튕기는 시간의 배)
const SPIN: Array[float] = [5.0, 3.0, 1.0, 3.0]  # 도는 동안의 폭 (도트)


## place = 칸 → 화면 자리 (지도마다 다름). coin = {from, to 두 사람, t, sec, high 뜨는 높이 (도트), loop 제 손에서 되풀이}. 두 사람 가운데 하나라도 없으면 안 그림
static func draw(ci: CanvasItem, place: Callable, actors: Dictionary, coin: Dictionary, px: float) -> void:
	if coin.is_empty() or not actors.has(coin.from) or not actors.has(coin.to):
		return
	var k: float = float(coin.t) / float(coin.sec)
	k = minf(fmod(k, REST) if bool(coin.loop) else k, 1.0)
	var at: Vector2 = _hand(place, actors[coin.from] as Dictionary, px).lerp(_hand(place, actors[coin.to] as Dictionary, px), k) - Vector2(0, sin(k * PI) * float(coin.high)) * px
	at = (at / px).round() * px
	var w: float = SPIN[int(float(coin.t) * 16.0) % SPIN.size()] if k > 0.0 and k < 1.0 else SPIN[0]
	ci.draw_rect(Rect2(at - Vector2(w / 2.0 + 1.0, 3.5) * px, Vector2(w + 2.0, 7.0) * px), DARK)
	ci.draw_rect(Rect2(at - Vector2(w / 2.0, 2.5) * px, Vector2(w, 5.0) * px), GOLD)
	ci.draw_rect(Rect2(at - Vector2(w / 2.0, 2.5) * px, Vector2(1.0, 4.0) * px), SHINE)


static func _hand(place: Callable, who: Dictionary, px: float) -> Vector2:
	var side: float = signf((who.get("dir", Vector2.RIGHT) as Vector2).x)
	return (place.call(who.cell) as Vector2) + Vector2(side * HAND.x, HAND.y - float(who.get("hop", 0.0))) * px
