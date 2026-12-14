class_name StoryScript
extends Resource
## 글 장면 데이터 (C-075, screens.md). 웹으로 치면 대화 연출용 JSON 한 벌 — 대사는 코드가 아니라 여기(data/scenes/*.tres)에.
## pages: 장 = 배경 · 인물 배치 단위, lines: 대사 = 클릭 단위
##   page: {"bg": 배경 이름, "left": 인물/표정, "right": 인물/표정, "lines": [line…]}
##   line: {"who": 인물 (없으면 해설), "kind": "say" 보통 · "whisper" 속삭임 · "thought" 속마음 · "small" 작게 · "narr" 해설,
##          "face": 인물/표정 (말하는 쪽 그림을 바꿈), "left" · "right": 이 줄부터 그 자리 인물을 바꿈, "text": 글}
##   인물/표정 = "tobin/cry" 처럼. 표정이 없으면 "tobin"

@export var id: String = ""
@export var title: String = ""
@export var pages: Array[Dictionary] = []


## 대사 수 (▼ n / 전체)
func line_count() -> int:
	var n: int = 0
	for page: Dictionary in pages:
		n += (page.get("lines", []) as Array).size()
	return n
