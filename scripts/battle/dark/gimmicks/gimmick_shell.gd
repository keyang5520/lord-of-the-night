class_name GimmickShell
extends DarkGimmick
## 광산 골렘의 돌 껍질 (C-260): 평소엔 피해가 절반. 큰 기술 뒤 잠깐 등이 열려 크게 다침 (참았다 낚아챌 때).
## HP 절반: 등이 계속 열려 있지만 거기서 불빛이 샘.

var open_left: float = 0.0
var _winding: bool = false


func hint() -> String:
	if is_half:
		return "껍질이 갈라졌습니다. 갈라진 틈에서 불빛이 샙니다"
	return "등이 열렸습니다! 지금 낚아채면 크게 다칩니다" if open_left > 0.0 else "돌 껍질 · 큰 기술을 쓴 뒤에 등이 열립니다"


func tick(dt: float) -> void:
	open_left = maxf(open_left - dt, 0.0)
	if boss.wind_left > 0.0:
		_winding = true
	elif _winding:
		_winding = false
		open_left = rules.shell_seconds
		happened.emit("shell_open", boss.pos)


func soften(victim: DarkUnit, amount: int, _info: Dictionary) -> int:
	if victim != boss:
		return amount
	var mult: float = rules.shell_leak_mult if is_half else (rules.shell_open if open_left > 0.0 else rules.shell_shut)
	return maxi(roundi(amount * mult), 1)


func half() -> void:
	boss.torch_radius = rules.shell_leak
	said.emit(null, "골렘의 등이 갈라져 불빛이 새어 나옵니다")
	happened.emit("shell_open", boss.pos)


func marks() -> Array[Dictionary]:
	if open_left <= 0.0 and not is_half:
		return []
	return [{"shape": "ring", "pos": boss.pos, "unit": boss, "radius": 24.0, "color": Color("ff9a4a"), "text": "" if is_half else "%d초" % ceili(open_left)}]


func ai() -> bool:
	return open_left > 0.0 and ai_grab(boss)
