# C-325 · 구출 전투 안내 글을 화면 맨 위로 (2026-12-28)

- 상태: ⬜ 확정
- 요청: 신호진 2026-12-28 13:09 「화면을 가려서 더 위에 뜨게해줘」 (세라 구출 전투의 「횃불이 꺼졌어요. 어둠에 든 적부터 낚아채고 추적자까지 잡으세요」)
- 왜: 동료 구출 전투의 안내 상자가 무대 위쪽 (위에서 69 ~ 105)에 떠서 위 줄에 선 인물의 얼굴 · HP 바를 가림. 구출 전투에는 새벽 막대가 없어서 맨 위 가운데가 비어 있음
- 영향 문서: `systems/screens.md` 전투 화면 표 「위 가운데 (`DawnBar`)」 줄, `game-plan.md` 전투 화면 줄 (있으면)
- 그림: `C-325-before-after.png` (위 = 지금, 아래 = 바꾼 뒤. 게임을 띄워 찍음)

## 바뀌는 규칙 (전 → 후, 1152 × 648 기준)

| | 전 | 후 |
| --- | --- | --- |
| 높이 | 위에서 69 ~ 105 | **9 ~ 41** (양옆 칸과 같은 높이 9에서 시작) |
| 가로 | 화면 가운데 | **왼쪽 이름 칸과 오른쪽 목격자 칸 사이의 가운데** (두 칸을 안 가림) |
| 글자 | Galmuri9 20 (`t`) | **Galmuri14 15 (`s`)**, 양옆 칸과 같은 글자. 가장 긴 안내 (카스, 575)도 한 줄로 들어감 |
| 조준 안내 (금색 띠) | 구출 전투의 안내가 떠 있으면 108 | 구출 전투는 늘 **69** (안내 글 바로 아래로 따라 올라옴) |

- 구출 다섯 (브란 · 브람 · 카스 · 세라 · 엘린)의 안내 · 싸우는 중 한마디 · 「n번을 누르세요」가 모두 같은 상자 (`RescueLine`)라 같이 바뀜
- 글 내용 · 색 · 테두리 · 뜨는 때는 그대로. 다른 전투의 안내 (서장 · 강한 몹)는 안 바꿈: 거기는 맨 위에 새벽 막대가 있음
- 글자를 20 그대로 두면 이 문장부터 한 줄에 안 들어가고, 두 줄이면 67까지 내려와서 줄임

## 할 일

- [ ] 아래 두 파일 고치기 (사본에서 돌려 본 그대로)
- [ ] `tests/ui_rescue_more_click.gd`: 배우는 안내가 떠 있을 때 `RescueLine`의 아래 끝이 `Orders`의 위 끝 (43.5)보다 위이고, `PlacePanel` · `WitnessPanel`과 안 겹치는지 확인 한 줄
- [ ] `screens.md` 표에 「구출 전투는 새벽 막대 자리에 안내 글」 한 줄

```diff
diff --git a/scripts/battle/dark/dark_battle_scene.gd b/scripts/battle/dark/dark_battle_scene.gd
index 1be1a58..3b391a5 100644
--- a/scripts/battle/dark/dark_battle_scene.gd
+++ b/scripts/battle/dark/dark_battle_scene.gd
@@ -1380,7 +1380,7 @@ func _refresh() -> void:
 	# 안내 줄: 조준 중엔 금색 띠, 평소엔 흐린 한 줄. 적을 가리키는 동안은 숨김 (C-311, 불빛 안의 적은 머리 위 붉은 상자가 알림)
 	_hint.text = _hint_text()
 	_hint.visible = _hint.text != "" and (is_aiming() or (gimmick_view == null and enemy_at(_mouse_stage) == null) or (gimmick_view == null and not _mouse_on))
-	_hint.position.y = (72.0 if _lesson_label != null and _lesson_label.visible else 46.0) * DarkHud.U
+	_hint.position.y = (72.0 if rescue == null and _lesson_label != null and _lesson_label.visible else 46.0) * DarkHud.U
 	_hint.add_theme_stylebox_override("normal", _aim_box if is_aiming() else _plain_box)
 	_hint.add_theme_color_override("font_color", GOLD if is_aiming() else Color(DarkHud.SUB, 0.75))
 	_stage_view.refresh()
diff --git a/scripts/battle/dark/dark_rescue.gd b/scripts/battle/dark/dark_rescue.gd
index 854cbbd..0be0117 100644
--- a/scripts/battle/dark/dark_rescue.gd
+++ b/scripts/battle/dark/dark_rescue.gd
@@ -5,6 +5,7 @@ extends Control
 ## 웹으로 치면 게임 캔버스 위의 대화 모달. 클릭 · Space · Enter = 다음, Esc · 「건너뛰기」 = 이어지는 대사를 한꺼번에 넘김.
 ## 고치는 임시 도형 (그림은 C-261 몫)
 
+const LINE_TOP: float = 6.0  # 안내 글 자리 (도트, 양옆 칸과 같은 높이)
 const TYPE_SPEED: float = 34.0  # 초당 글자
 const SAY_SECONDS: float = 3.0
 ## 고치가 찢어져 떨어지는 초
@@ -64,10 +65,8 @@ func _ready() -> void:
 	for node: Control in [scene._dawn_bar, scene._dawn_label]:  # 구출 전투는 새벽빛이 없음
 		node.visible = false
 	_line = scene._line_label("RescueLine", Color(1.0, 0.92, 0.7))
-	_line.add_theme_font_override("font", DarkHud.font("t"))
-	_line.add_theme_font_size_override("font_size", DarkHud.font_size("t"))
 	_line.add_theme_stylebox_override("normal", scene._line_box(Color(DarkHud.SILVER, 0.8)))
-	scene._center(_line, "tc", 46.0)
+	scene._center(_line, "tc", LINE_TOP)
 	scene._lesson_label = _line
 	_skip = Button.new()
 	_skip.name = "RescueSkip"
@@ -206,11 +205,18 @@ func _process(delta: float) -> void:
 		_oath = null
 	_say_left = maxf(_say_left - (0.0 if scene._paused else delta), 0.0)
 	_line.text = _lesson() if _held() == "learn" else (_said if _say_left > 0.0 else _hint)
+	_line.reset_size()
+	_line.position.x = _line_middle() - scene.size.x / 2.0 - _line.size.x / 2.0
 	_line.visible = _line.text != "" and not _talking() and not scene._over
 	_line.add_theme_color_override("font_color", DarkHud.GOLD if _held() == "learn" else Color(1.0, 0.92, 0.7))
 	queue_redraw()
 
 
+## 안내 글의 가운데: 왼쪽 이름 칸과 오른쪽 목격자 칸 사이 (둘 다 안 가리게)
+func _line_middle() -> float:
+	return (scene._foe_line.get_global_rect().end.x + scene._witness.get_global_rect().position.x) / 2.0
+
+
 ## 배우는 스킬의 안내 글. {칸} = 그 스킬이 있는 칸 번호
 func _lesson() -> String:
 	return String(runner.held.text).replace("{칸}", str(_slot_of(runner.learning) + 1))
```

## 없어지는 말

- 없음 (문서에 이 자리를 적은 곳이 없음)

## 확인

- 시작 화면 → 세라 구출 시험판: 대사 뒤 안내 글이 맨 위, 이름 칸과 목격자 칸 사이에 한 줄로 뜨고 인물을 안 가림
- 카스 구출 시험판: 가장 긴 안내 「횃불이 많아 숨을 어둠이 없어요. …」도 양옆 칸과 안 겹침
- 사본 테스트: `ui_rescue_click` · `ui_dark_battle_click` 통과. `ui_rescue_more_click`의 「쓰면 시간이 다시 흐름」 (엘린)과 `ui_rescue_night_click`의 「영지 새벽: 바로 결산 창」은 **고치기 전에도 실패** (이 일과 상관없음). `ui_rescue_night_click`의 「세라가 재주를 처음 쓸 때 …」 묶음도 고치기 전 코드에서 네 번 중 세 번 실패함 (돌릴 때마다 다름)
