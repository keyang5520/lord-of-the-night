class_name OpeningTable
extends Resource
## 서장 퀘스트 단계표 (C-139, docs/data/prologue_oath.csv → data/story/prologue_oath.tres). 글 · 보상만 데이터, 끝 조건은 OpeningQuest가 id로 판단.
## steps: [{id, chapter (1~3), night (밤 단계), title, goal (끝 조건 글), reward {자원: 수}, reward_text, sebas (단계 시작 대사), ring (고리 노드 이름)}] 이 순서대로
## chapters: 장 제목 (1장부터)

@export var steps: Array[Dictionary] = []
@export var chapters: PackedStringArray = ["빈 마을", "첫 사냥", "돌아온 아침"]
