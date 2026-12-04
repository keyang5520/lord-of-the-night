class_name TodoList
extends Resource
## 세바스의 할 일 목록 (day-play.md 9-2): 0~4일 새벽마다 3개, 끝내면 작은 보상. 안 해도 불이익 없음.
## data/territory/todos.tres. 한 줄 = {day, id, text, check, arg, reward, choice, choice_reward}
##   check: repair(폐허 id 또는 건물 id) · build(건물 id, 주문만 해도 됨) · directive(오늘 지침 고름) · gather(채집 구역 1곳+)
##          search(폐허 id) · assign("동료 id:건물|건물", 건물 비우면 아무 건물) · upgrade(2레벨로 올림) · clear(오늘 개간 칸 수) · blood(피 이상)
##   reward / choice_reward: {gold·material·blood·food·happiness·fear·"loyalty:동료 id": 수}
##   choice: 조건 대신 누를 수 있는 버튼 글자 (예: "교수대를 짓지 않는다"). 비우면 버튼 없음

@export var todos: Array[Dictionary] = []


func for_day(day: int) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for todo in todos:
		if int(todo.day) == day:
			list.append(todo)
	return list
