class_name StageDot
extends RefCounted
## 전투 밖의 짧은 장면 (결전 앞 FinaleGate · 투닥투닥 ScuffleView)에 서는 전투 도트 하나. 규칙은 모름

var who: DarkActor
var id: String
var at: Vector2
var tint: Color = Color.WHITE
## 맞아서 희게 번쩍이는 남은 초 · 밀려난 만큼
var flash: float = 0.0
var push: float = 0.0
var _hit_yet: bool = true


## 우리 편: hero = 전투 도트 이름 ("" = 이름 없는 동료)
static func friend(hero: String, p_at: Vector2) -> StageDot:
	return _made(DarkActor.new(hero) if hero != "" else DarkFoeActor.by_id("vigilante"), hero, p_at, 1)


static func foe(unit_id: String, p_at: Vector2) -> StageDot:
	return _made(DarkFoeActor.by_id(unit_id), unit_id, p_at, -1)


static func _made(actor: DarkActor, p_id: String, p_at: Vector2, face: int) -> StageDot:
	var dot := StageDot.new()
	dot.who = actor if actor != null and actor.tex != null else null
	dot.id = p_id
	dot.at = p_at
	if dot.who != null:
		dot.who.face = face
	return dot


func play(act: String) -> void:
	if who != null and who.knows(act):
		who.play(act)


## 한 번 휘두름. 닿는 순간은 tick이 알려 줌
func swing() -> void:
	if who == null or not who.knows("attack"):
		return
	who.play("idle")
	who.play("attack")
	_hit_yet = false


func hurt() -> void:
	flash = 0.12
	push = 9.0
	if who != null and who.act in ["idle", "walk"] and who.knows("hit"):
		who.play("hit")


## dt초 흘림. 이번에 휘두른 것이 막 닿았으면 true
func tick(dt: float) -> bool:
	flash = maxf(flash - dt, 0.0)
	push = move_toward(push, 0.0, dt * 50.0)
	if who == null:
		return false
	who.t += dt
	if who.act == "attack" and not _hit_yet and who.t >= who.windup():
		_hit_yet = true
		who.strike(float(who.face) * 10.0)
		return true
	if who.act in ["attack", "hit"] and _hit_yet and who.done():
		who.play("idle")
	return false


func paint(ci: CanvasItem, k: float = 1.0, shade: Color = Color.WHITE, shadow: bool = true) -> void:
	var foot: Vector2 = (at - Vector2(push * (who.face if who != null else 1), 0.0)).round()
	var color: Color = tint * shade
	if who == null:  # 그림이 없는 적
		ci.draw_circle(foot - Vector2(0, 24) * k, 16.0 * k, color * Color("5a4a6e"))
		return
	if shadow:
		ci.draw_set_transform(foot, 0.0, Vector2(1.0, 0.26))
		ci.draw_circle(Vector2.ZERO, who.wide * 0.5 * k, Color(0, 0, 0, 0.4 * color.a))
	ci.draw_set_transform(foot, 0.0, Vector2(k * who.face, k) * who.size)
	ci.draw_texture_rect_region(who.tex, Rect2(-who.foot, who.cell), who.source(false), color)
	if flash > 0.0:
		ci.draw_texture_rect_region(who.tex, Rect2(-who.foot, who.cell), who.source(true), Color(1, 1, 1, 0.7 * color.a))
	ci.draw_set_transform(Vector2.ZERO)
