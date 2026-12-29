class_name ErrandTable
extends Resource
## 세바스의 심부름 (낮마다 둘 중 하나) 글 · 값과 「내일」 예고. data/run/errands.tres에서 고침. 규칙은 SebasErrand.
## rows: [{id, day (이야기의 날, 0 = 12일 뒤로 날마다), from (그날 몇 분부터, 06:00 = 0), need (있어야 하는 깃발, "" = 없음), a, b}]
## a · b: {title 단추, gain 그 밤에 얻는 것 (글, "" = 없음. 숫자는 fx에서 저절로 = ChoiceFx.text), say 시켰을 때, fx 한 일의 효과, dawn 다음 새벽 (했을 때), miss_fx 안 한 일의 뒤탈, miss 다음 새벽 (안 했을 때)}
## fx: drop 적 하나가 빠지는 자리 (선발대 vanguard) / soft 자리 (선발대 vanguard · 결전 finale_0 ~ 2) · soft_hp 배율 (그 전투 적 HP) / suspicion / gold · plank · grain … / satiety · fatigue (모두) / finale 적이 하나 빠지는 결전 판 (0부터) / flag 남작군 깃발 (−1 = 그 새벽 멈춤, 1 = 한 칸 더) / hunted 끌려가는 피난민

@export var rows: Array[Dictionary] = []
## 쉬는 심부름의 id: 문 앞에 사람이 오는 날 (5 · 8 · 9 · 10일)과 식탁 연습을 하는 6일. 하루에 고르는 일은 하나
@export var off: PackedStringArray = PackedStringArray(["d5", "d6", "d8", "d9", "d10"])
## 이야기의 날 → 전날 할 일 상자 맨 아래 한 줄
@export var tomorrow: Dictionary = {}
