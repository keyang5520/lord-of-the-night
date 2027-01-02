# 밤 지도 화면 구현 안내 (사용자 승인 2026-12-23 15:36: 「이 아이콘들을 활용해서 지도화면부터 작업 진행, PC에서 필요하면 Aseprite MCP 활용」)

## 목표
밤 지도 화면을 `art/source/night_map/ref/screen_1~3.png` 모양으로 바꾼다. **그림만** 바꾼다: 규칙 · 지도 데이터 · 저장 · 노드 이름 · 조작은 지금 그대로.
사용자 원칙: 특별히 필요한 기능 · 결정이 있으면 묻고, 없으면 기존 방식 그대로.

## 정한 것
- 성 둘레: 데이터는 그대로, 그릴 때만 바깥으로 벌림 (`_map_to_screen` 한 곳). 2560px 지도 기준 r' = r + (125 + 75*up^2) * max(0, 1 - r/330), up = 위쪽 정도 (max(0, -dy/r)). 성 자신은 그대로
- 글꼴: 게임 전체와 같은 본문 글꼴 (`GameTheme`). 갈무리 (OFL)는 이제 안 쓰고 파일만 남아 있음
- 아이콘: 이 폴더의 직접 그린 것만 (game-icons 안 씀)
- 지도 능력은 꺼져 있음 (C-205): 버튼 안 보임. 켜면 지금 버튼이 그대로 나와야 함
- 상자 테두리 색: `MoonTheme` (은색). 참고 그림의 금색 테두리는 임시

## 넣은 파일
- `assets/pixel/night_map/bg.png` 배경 3840x3840 (2560 그림을 키운 임시 그림) (지도 0~1 전체, 성 = 가운데, 성 · 마을이 구워져 있음. 지금 frontier.tres로 만듦)
- `assets/pixel/night_map/icons/medal_*.png` · `glyph_*.png`
- `assets/fonts/` 갈무리 3개 + OFL
- `art/source/night_map/*.aseprite` (프레임 태그 = 아이콘 이름), `ref/` 참고 화면 · 아이콘 생성 스크립트
  - .aseprite는 코드로 만든 파일이라 Aseprite에서 아직 안 열어 봄. **먼저 Aseprite (MCP 또는 CLI `--batch --list-tags`)로 열어 확인**하고, 아이콘을 고치면 거기서 PNG로 다시 내보냄
  - `art/source` 아래 PNG는 Godot이 임포트하지 않게 `.gdignore`를 `art/source/night_map/`에 둠

## 할 일 (`scripts/field/night_map_scene.gd` 중심)
1. `_draw_faces`: 영지 색 부채꼴 대신 배경 그림 (`draw_texture_rect`, 지도 0~1 영역). 확대는 Nearest, 전체 지도 축소는 뭉개지지 않게 (linear + mipmap). 경계선 · 띠 원 · 영지 이름 · 닿는 곳 표시는 유지 (옅게)
2. 어둠: 셰이더 덮개 한 장. 마스크 = 지금의 `_vis` (자리 둘레 원 + 보이는 두 자리를 잇는 길 + 성 둘레, 가장자리 흐림, 5단계 디더). 안 보이는 곳은 지형 윤곽만 남는 남색. 서장 안개 장벽 `_draw_fog_walls` 유지
3. 길: 지나온 · 갈 수 있는 · 샛길 점선을 참고 화면 색으로. 잠긴 길 X, 숨은 길, 익숙해진 땅, 미리보기 노랑/빨강 유지
4. 자리: `_draw_site` · `_draw_mark`의 도형 · 기호를 메달 PNG로. 대응: 전투 battle / 강적 묶음 elite (순찰 patrol) / gather · treasure · rest · mystery · people · ruin · church · side / 끝낸 핀 done / 거점 base · base_locked / 핵심부 lord_<영지> / 강한 몹 strong_<영지>. 잔가지 등급 · 숨은 자리 · 고리 (고른 것, 갈 수 있는 곳) 표시는 유지
   - 확대 1단계는 원래 크기, 2 · 3단계에서 작은 자리는 지금처럼 점으로, 거점 · 강한 몹 · 핵심부는 줄이지 않고 원래 크기
5. HUD (`_build_ui` · `_panel`): 참고 화면 배치 (왼쪽 위 초상 · 날 · 피 · 짐, 위 가운데 시계 + 해뜨기까지, 오른쪽 위 할 일, 아래 [귀환] · 메뉴 · 기록). 노드 이름 (NightInfo, ClockPill, QuestButton, NightQuests, PinPanel, NightBar, Home, LogButton, PauseButton 등)과 툴팁 · 핀 창 · 마우스 상자 · 알림 기능은 유지. 핀 이름 · 숫자 · 퀘스트 글은 코드가 주는 것
6. 확인: `tests/test_night_map_logic.gd`, `tests/ui_field_click.gd` (클릭 좌표가 벌린 위치와 맞는지), 실행해서 에러 없는지와 화면 캡처 (서장 1일 밤, 그 뒤 밤, 전체 지도 M)

## 지킬 것
- CLAUDE.md 문서 규칙: `docs/changes/README.md`에 줄을 먼저 넣어 새 C-번호를 맡고 확정 파일을 만든 뒤 구현, 끝나면 `docs/systems/field-play.md` · `screens.md`를 고치고 정리
- 커밋 · 푸시는 하지 않음 (사용자가 직접 요청할 때만). 브랜치 만들지 않음. `.godot/` 손대지 않음
- 같은 폴더를 다른 작업이 함께 고치고 있음: 커밋 안 된 남의 변경을 되돌리지 말고, 고치기 직전에 파일을 다시 읽을 것
