class_name TodoList
extends Resource
## 0일 세바스 안내 (act1-tutorial.md 0일 낮). data/territory/todos.tres.
## 1~5일 날마다 할 일 · 그날 목표 줄은 없앰 (C-141: 서장 25단계 · 메인 하위 단계 · 서브 퀘스트가 맡음)
##   check: build(건물 id, "a|b" = 아무거나, ":n" = n채) · owner · have · hand · shift · home · search · assign · upgrade · clear · blood (TerritoryLogic.todo_met)

## 차례대로 [{check, arg, text}], 처음으로 못 채운 줄을 보여 줌. 대사는 미확정 (writer 몫)
@export var tutorial: Array[Dictionary] = []
## 안내를 다 따랐을 때 한 줄
@export var tutorial_done: String = ""
