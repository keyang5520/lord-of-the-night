class_name QuestTable
extends Resource
## 퀘스트 글표 (C-141): 글 · 난이도 · 고유 보상 글만 데이터, 시작 · 끝 조건은 QuestLog가 id로 판단.
## 메인 (docs/data/main_quest_oath.csv → data/story/main_quest_oath.tres): rows = [{id, stage (1~5), sub (0 = 단계 줄, 1~ 하위 단계), title, goal, grade, unique, recruit_pick: [찾아오는 관리인 "sup:3:lumber_yard" · "named:tax_officer"]}]
## 서브 (docs/data/side_quests.csv → data/story/side_quests.tres): rows = [{id, branch, title, grade, story, where, steps: [글], unique, miss}]

@export var rows: Array[Dictionary] = []


func row(id: String) -> Dictionary:
	for r: Dictionary in rows:
		if String(r.id) == id:
			return r
	return {}
