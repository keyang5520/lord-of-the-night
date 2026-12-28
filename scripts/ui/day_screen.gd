class_name DayScreen
extends Control
## 낮 영지 화면이 전역 상태에 보여 주는 것 (C-242): 나갈 때 저장할 모습 · 지금 나가도 되나

## 카메라 · 배속처럼 다시 켤 때 돌려놓을 것
func day_view_now() -> Dictionary:
	return {}


## 하루를 닫는 중 · 떠나는 중이 아님
func can_leave() -> bool:
	return false
