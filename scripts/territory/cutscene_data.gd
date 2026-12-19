class_name CutsceneData
extends Resource
## 지도 위 연출 단계표 (C-154, MapCutscene이 차례로 재생). 그림 컷씬 (StoryScript)이 아니라 영지 · 지하실 지도 위에서 캐릭터가 움직이는 연출.
## 단계 (Dictionary, "do"로 고름):
##   tone {color} 화면 톤 · caption {text} 위 자막 ("" = 지움) · hide_people / show_people 영지민 그림
##   prop {id, at | 없으면 지움} 영지 지도 소품 (cart) · actor {id, at, carry} 배우 놓기 (sebas · mirabel) · carry {id, on}
##   camera {at} · walk {id, to} 걷기 (직선, walk_speed칸/초) · say {who, text} 대화창 (누르면 다음)
##   view {to: cellar | territory} 장면 바꾸기 (짧게 어두워짐) · coffin {at} 지하실 관 몸통 · lid {sec} 뚜껑 → 연구대 (Tween) · wait {sec}
## 영지 지도의 칸 (at · to)은 영주 집 가운데에서 떨어진 칸, 지하실은 지하실 칸 그대로.

@export var id: String = ""
@export var title: String = ""
@export var walk_speed: float = 2.5
## 글자가 나오는 속도 (초당 글자)
@export var chars_per_second: float = 30.0
@export var steps: Array = []
