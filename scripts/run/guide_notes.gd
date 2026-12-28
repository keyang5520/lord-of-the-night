class_name GuideNotes
extends RefCounted
## 처음 하는 일 안내 (C-061)의 기억: 켜짐 · 본 안내. 런의 영지 데이터 (guide_on · guide_done)에 저장됨

## 지금 런의 영지를 돌려주는 함수 (없으면 null)
var town: Callable
## 테스트 자동 (C-177): 안내를 띄우지도, 본 것으로 치지도 않음
var test_auto: bool = false


func _init(p_town: Callable) -> void:
	town = p_town


func _t() -> TerritoryLogic:
	return town.call() as TerritoryLogic


func is_on() -> bool:
	return _t() != null and _t().guide_on


func set_on(on: bool) -> void:
	if _t() != null:
		_t().guide_on = on


func seen(id: String) -> bool:
	return _t() != null and _t().guide_done.has(id)


func mark(id: String) -> void:
	if _t() != null and not _t().guide_done.has(id):
		_t().guide_done.append(id)


## 이 안내를 지금 띄울까
func wants(id: String) -> bool:
	return is_on() and not seen(id) and not test_auto
