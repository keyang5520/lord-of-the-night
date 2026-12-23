# 영지의 특별 동료 도트 (2026-12-23)

브람 · 브란 · 세라 · 카스 · 엘린 + 미라벨. **게임에 넣는 일은 C-230 (끝남).** 이 폴더는 원본이라 Godot이 읽지 않아요 (`.gdignore`).

- `game/` = `assets/pixel/` 아래에 **그대로 복사할 그림 12장** (폴더 · 이름이 게임과 같음)
- `draw_companions.py` = 그리는 도구 (파이썬 + Pillow). `python draw_companions.py game`
- `preview_*` = 영지민과 비교 · 앞 옆 뒤 · 걷기

그림을 고칠 때 지킬 것 (사용자 확정): 영지민과 **같은 크기** (머리 폭 18 · 키 25칸), 몸통은 **날씬하게**, 세라의 **땋은 머리는 없음**.

## 카드 초상 (2026-12-23)

- `game_portraits/` 다섯 장 = `assets/portraits/companions/`에 그대로 복사. 게임에 넣는 일은 C-232 (끝남). 브람은 대화창 초상 `assets/portraits/bram.png`에도 같은 그림
- `draw_portraits.py` = 그리는 도구. 저장소 맨 위에서 `python art/source/town_companions/draw_portraits.py . <저장할 폴더>` (붓 · 얼굴 틀은 `tools/building_art/talk_people.py`를 빌려 씀)
