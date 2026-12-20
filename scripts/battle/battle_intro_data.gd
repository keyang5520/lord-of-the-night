class_name BattleIntroData
extends Resource
## 전투 앞 연출 단계표 (C-167, BattleIntro가 차례로 재생). 그림 컷씬이 아니라 전투 무대 위에서: 끝나면 화면이 그대로 싸움이 됨.
## 단계 (Dictionary, "do"로 고름):
##   caption {text} 위 자막 · narrate {text} 해설 (대화창, 이름표 없음) · say {who, face, text} 대사 (누르면 다음)
##   hide {unit} / appear {unit} 칸의 유닛 숨김 · 나타남 (흐림 → 또렷 0.3초) · lunge {from, to, dmg_pct} 튀어 나가 때림 (dmg_pct면 진짜 HP를 최대 HP의 그 %만큼 깎음)
##   shoot {from, to, miss} 화살 · telegraph {unit, sec, stop_at} 예고 바만 그림 (stop_at까지 차고 멈춤) · cut {unit} 예고 바 깨짐 「끊김!」 + 밀림
##   flash {} 화면 가장자리 붉은 번쩍 · turn {team} 그 편이 몸을 돌림 (살짝 흔들림) · banner {text, sec} 가운데 큰 글 · wait {sec}
##   skip_to {} 건너뛰기 (Esc)가 여기로 옴 (그 앞 단계의 남는 결과만 바로: 나타남 · 숨김 · 피해 · 끊김)
## 유닛: lord · guest (손님 아군, 없으면 영주 아닌 첫 아군) · enemy:<칸 번호>

@export var id: String = ""
## 글자가 나오는 속도 (초당 글자)
@export var chars_per_second: float = 30.0
@export var steps: Array = []
