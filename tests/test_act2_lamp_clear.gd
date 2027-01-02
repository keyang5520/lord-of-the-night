extends "res://tests/test_act2_first_day.gd"
## 2막 첫날 등 훔치기 AI: 다 잡고 나가기 (test_act2_first_day에서 나눔)
## 실행: python tests/run_tests.py test_act2_lamp_clear


func _checks() -> void:
	_test_battle([false])
