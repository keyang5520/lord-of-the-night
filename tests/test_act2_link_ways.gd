extends "res://tests/test_act2_link.gd"
## 남은 일 · 반격 밤 · 이기는 길 (test_act2_link에서 나눔)
## 실행: python tests/run_tests.py test_act2_link_ways


func _checks() -> void:
	_test_leftovers()
	_test_same_night_army()
	_test_ways()
