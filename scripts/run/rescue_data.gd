class_name RescueData
extends Resource
## ★4 기한 구출 하나 (C-099 4 · 5장): 감독 동료 6명 (companions.csv rescue_ 열) · 이름 있는 사냥꾼 6명 (hunters.csv).
## data/rescues/*.tres는 tools/csv_to_tres.gd가 만든다. 글은 가안 (writer 몫).
## 흐름: 복선 (hint_when이 되면 새벽 보고 한 줄) → 기한 (day_from~day_to) 안 밤에 조건 (need)이 맞으면 그 자리에 ☠ 구출 핀,
## 안 맞으면 「?」 핀 (모자란 것) → 지키는 적 (guard)을 이기면 합류. 기한이 지나면 miss 한 줄, 그 1막엔 끝

@export var id: String = ""
## "sup" 감독 (id = 동료 유닛 id) · "hunter" 이름 있는 사냥꾼
@export var kind: String = "sup"
@export var display_name: String = ""
## 사냥꾼 직업 (warrior · archer …), 감독은 ""
@export var job: String = ""
@export var star: int = 4
## 밤 지도 자리 id (frontier.tres)
@export var site: String = ""
@export var day_from: int = 1
@export var day_to: int = 28
## 조건 "built:건물 · level:건물:n · gold:n · mood:n · checkups:n · wins:자리:n · visits:자리:n · moon:full · bed" (; 로 여럿)
@export var need: String = ""
## 지키는 적 "적|적|적" (자리 레벨 + 1)
@export var guard: String = ""
## 복선이 나오는 때 (need와 같은 말, "day:n" 도 됨)
@export var hint_when: String = ""
@export var hint: String = ""
## 기한을 놓쳤을 때 새벽 보고
@export var miss: String = ""
## 합류할 때 한마디
@export var quote: String = ""
## ★5 감독 (masters.csv): 그 건물만 감독 · 어디서 오나 (pin 밤 핀 · contract 어둠의 상인 명인 계약서) · ★5 효과
@export var fit: String = ""
@export var source: String = "pin"
## "eff" 맞는 건물 효율 + effect_value · "training_x2" 훈련 경험 ×2 · "text" 글만 (아직 효과 없음)
@export var effect_kind: String = ""
@export var effect_value: float = 0.0
@export var effect_text: String = ""
