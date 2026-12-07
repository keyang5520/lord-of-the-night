class_name TodoList
extends Resource
## 세바스의 할 일 목록 (day-play.md 9-2): 1~5일 새벽마다 3개, 끝내면 작은 보상. 안 해도 불이익 없음. 1~3일은 감찰 체크리스트 길잡이 (C-020)
## data/territory/todos.tres. 한 줄 = {day, id, text, check, arg, reward, choice, choice_reward}
##   check: repair(폐허 id 또는 건물 id, ":n" = n곳) · build(건물 id, "a|b" = 아무거나, ":n" = n채, 주문만 해도 됨) · owner(건물 id: 주인 있음) · diet(식량 종류 n가지) · directive(오늘 지침 고름) · gather(채집 구역 1곳+)
##          home(주거지에 직접 들인 영지민 1명+) · hand(건물 id: 영지민을 보냄) · shift(근무 id: 그 근무인 영지민이 있음) · search(폐허 id) · assign("동료 id:건물|건물", 건물 비우면 아무 건물) · upgrade(2레벨로 올림) · clear(오늘 개간 칸 수) · blood(피 이상)
##   reward / choice_reward: {gold·wood·stone·iron·blood·food·happiness·fear·"loyalty:동료 id": 수}
##   choice: 조건 대신 누를 수 있는 버튼 글자 (예: "교수대를 짓지 않는다"). 비우면 버튼 없음

@export var todos: Array[Dictionary] = []
## 0일 세바스 안내 (act1-tutorial.md 0일 낮): 차례대로 [{check, arg, text}], 처음으로 못 채운 줄을 보여 줌. 대사는 미확정 (writer 몫)
@export var tutorial: Array[Dictionary] = []
## 안내를 다 따랐을 때 한 줄
@export var tutorial_done: String = ""
## 오늘의 목표 (C-005 5장): 할 일 칸 맨 위 한 줄 [{day, text}]. 1~5일만 (6일부터는 의뢰 게시판)
@export var goals: Array[Dictionary] = []


## 그날 목표 문장 (없으면 "")
func goal_for(day: int) -> String:
	for g in goals:
		if int(g.day) == day:
			return String(g.text)
	return ""


func for_day(day: int) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for todo in todos:
		if int(todo.day) == day:
			list.append(todo)
	return list
