class_name CutsceneData
extends Resource
## 지도 위 연출 단계표 (C-154, MapCutscene이 차례로 재생). 그림 컷씬 (StoryScript)이 아니라 영지 · 지하실 지도 위에서 캐릭터가 움직이는 연출.
## 단계 (Dictionary, "do"로 고름):
##   tone {color} 화면 톤 · caption {text} 위 자막 ("" = 지움) · hide_people / show_people 영지민 그림
##   prop {id, at | 없으면 지움} 영지 지도 소품 (cart) · actor {id, at, carry} 배우 놓기 (sebas · mirabel) · carry {id, on}
##   camera {at} · walk {id, to} 걷기 (직선, walk_speed칸/초) · say {who, text} 대화창 (누르면 다음)
##   view {to: cellar | territory} 장면 바꾸기 (짧게 어두워짐) · coffin {at} 지하실 관 몸통 · lid {sec} 뚜껑 → 연구대 (Tween) · wait {sec}
## 감찰관 연출 (C-209, AuditScene이 코드로 만듦)에서 더 쓰는 것:
##   actor {…, sprite} 도트 그림 이름 (characters/<sprite>.png) · leave {id} 배우 치움 · walk {id, path: [칸…], trail: 따라오는 배우} · pan {to, sec} 카메라가 미끄러짐
##   mark {at, text, color | 없으면 지움} 지도 위 꼬리표 · choice {who, text, options: [{name, text, on}]} 고르기 (on이 단계 배열을 돌려주면 바로 뒤에 끼움)
##   call {on} 함수 부르기 (돌려준 단계는 바로 뒤에) · panel {build} 가운데 창 (build(box, done))
## 승급 연출 (C-210 · C-308, StageUpScene이 만듦): zoom {px} 확대 바꾸기 · land {sec, shake} 숲이 물러남 · cross {sec, shake} 이정표가 새 자리에 섬
##   rumble {sec, from, to} 기다리면서 땅이 흔들림 (세기 from → to, 1배에서 픽셀) · house {sec} 영주 집이 다시 지어짐 (HouseBuildFx)
##   shake가 없으면 0 (다른 연출은 그대로). 일시정지 메뉴 「화면 흔들림」이 꺼져 있으면 늘 0
## 「지하의 토빈」 (tobin_arrival.tres)에서 더 쓰는 것: black 검은 화면에서 밝아짐 · speed {value} 걷는 속도 바꾸기 · roll {from, to, sec} 마차가 굴러옴 (말 다리 네 장)
##   hop {id, to, sec, high, lean} 폴짝 (높이는 도트, 도는 동안 몸 기울기) · face {id, dir} 멈춰 서서 바라보는 쪽
##   act {id, …} 배우 모습 바꾸기 (null = 되돌림): lean 몸 기울기 · chain 벽 쇠사슬에 묶임 · pose [그림, 발 x 도트] 특별한 자세 · hide 숨김 · sword 목검을 손 앞에 세워 듦 (지하실, 「관과 책상」)
##     tint 물들이기 · lamp 든 등불의 밝기 (0 ~ 1) · lamp_to 그 밝기로 서서히 · lamp_side 등불을 든 쪽 (1 오른쪽 · -1 왼쪽, 없으면 걷는 쪽)
##   cellar_zoom {px, at, screen} 지하실 칸 at을 화면의 screen (0 ~ 1) 자리에 두고 확대 · 지하실의 prop chains {at} 바닥에 남은 사슬
## 「지켜보는 불빛」 (WatchingLight)에서 더 쓰는 것: sky {minute} 그 시각의 하늘빛으로 (22:00 = 1320) · fronts 이제부터 배우가 앞에 선 건물 · 나무에 가려짐 · dark {sec} 까매져서 끝까지 그대로
## 「남작의 사자」 (EnvoyScene)에서 더 쓰는 것: house_set {curtain, open: 0 닫힘 · 1 한 짝 · 2 활짝, who} 영주 집의 커튼 친 창 · 문 · 문 안에 선 사람 (HouseLife, 적은 것만 바뀜) · act의 speed 그 사람만의 걷는 속도
## 「남작의 방문」 (BaronAuditScene, 그리기는 BaronFx)에서 더 쓰는 것: roll {…, art: 마차 그림 앞에 붙는 말 (baron_), lit 창 안의 성문 등, even 천천히 출발} · prop cart {at, art, lit} 세워 둔 마차 · cart_lit {on}
##   wind {sec} 바람 한 줄기 (기다리지 않음) · true_shadow {id, on, sec} 그 배우 발밑에 본모습의 그림자 · act의 gate_lamp 흔들리지 않는 성문 등을 듦
## 「금니 바르그」 (LateScenes)에서 더 쓰는 것: roll · prop cart의 art varg_ride_ 말 탄 바르그 · varg_horse_ 말만, roll의 flip 왼쪽을 봄 · coin {from, to, sec, high, loop} 금화 (CoinFx, 적은 것이 없으면 치움)
##   memory {on} 회상: 배우 · 소품 · 집 · 카메라 · 하늘을 적어 두고 비움, 끄면 그대로 되돌림 (MemoryVeil) · choice의 text가 ""이면 대화창 없이 단추만
## 「금니의 장부」 (LedgerScene, 밤 지도 위 CampCutscene만 앎): go {id, path: [칸…], look: 멈춰서 볼 쪽} 기다리지 않고 걷기 · arrive 걷던 사람이 다 멈출 때까지
##   horse {at} 세워 둔 말 · paper {title, lines, show 보이는 줄 수, red 붉은 줄, kid 첫 줄이 서툰 큰 글씨, bill 영수증, note 여백 글, sound 새로 펼 때의 소리 (없으면 c_paper) | 없으면 접음} · still {sec} 흰 번쩍임 사이의 그림 · act의 book 장부를 듦 · lean_to 그 기울기로 서서히
## 소리 · 음악 (SceneCue가 만듦): sound {id, after 이만큼 뒤에, loop 되풀이} 효과음 한 번 · music {track, level} 배경음과 크기 (track "" = 멎음). 연출이 끝나면 화면의 원래 음악으로
## 「1막 엔딩」 (EndingPlay)의 단계는 EndingCutscene 머리말에.
## 영지 지도의 칸 (at · to)은 영주 집 가운데에서 떨어진 칸, 지하실은 지하실 칸 그대로.

@export var id: String = ""
@export var title: String = ""
@export var walk_speed: float = 2.5
## 글자가 나오는 속도 (초당 글자)
@export var chars_per_second: float = 30.0
@export var steps: Array = []
## 건너뛰면 갈 장면 ("cellar" · "territory"). territory면 다음 고르기 · 창까지만 건너뜀
@export var end_view: String = "cellar"
## 대사 없는 짧은 연출: 클릭 · Space · Esc가 모두 바로 끝
@export var click_ends: bool = false
## 단계의 고르기 · 부르기가 속한 것 (AuditScene …). 연출이 끝날 때까지 쥐고 있어야 함: 놓치면 고르는 순간 부를 곳이 사라져 화면이 멈춤
var maker: RefCounted
