extends "res://tests/test_act2_link.gd"
## 동료가 적은 시작 둘 (test_act2_link에서 나눔)
## 실행: python tests/run_tests.py test_act2_link_starts


func _checks() -> void:
	_play("동료 하나 · 공포 · 10일 · 의심 95", {"party": 1, "day": 10, "scale": -60, "suspicion": 95})
	_play("동료 없음 · 15일 · 레벨 5 · 거점 없음 · 마을이 등을 돌림", {"party": 0, "day": 15, "scale": 0, "suspicion": 50, "level": 5, "bare": true})
