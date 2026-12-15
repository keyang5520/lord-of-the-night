# 2026-12-15 · 동료 카드 (C-112) · 칙령 제단 (C-113) · 의뢰 게시판 (C-114)

## 한 일
- C-112 동료 창 별 등급 카드: 「감독 n」 · 「사냥꾼 n」 탭 + 카드 격자 (한 줄 5장, ★ 높은 순), 얼굴은 조합 도트 (`PortraitArt`), 카드를 누르면 같은 모양 상태창
- C-113 칙령 창 = 「칙령 제단」: 칸 6 · 문양 선 · 박쥐 심장 · 태그 칩 · 서랍 / 포고, 칙령 카드를 끌지 않고 눌러서 옮김 (`place_edict`). 공용 카드 `CardTile` (`scenes/ui/card_tile.tscn`), 그림 자리 표 (`screens.md` 끝)
- C-114 의뢰 게시판 건물 (4일부터 · 「마을」 칩): 쪽지 3장 · 받기 2개 · 기한 없음 · 가져오기 넘기기 · 처치 · 구출 · 영지 일 자동 완료 · 실패 · 포기 → 기분 −5 (동료 충성 −3) · 👁 의심 +3 (조건을 어기면 +5) · 보상 할인 · 칙령 카드. 밤 지도 오른쪽 위 받은 의뢰 줄
- 버그: 도로 · 철거 도구를 쥔 채 「건설」 → 도구를 놓음 (아래 줄은 한 번에 하나만)

## 바뀐 곳
- 기준 문서: systems/screens.md · cards.md · companion-roster.md · day-play.md (7-4 새로) · buildings.md · game-plan.md · roadmap.md · C-004 (73~75) · 새 표 docs/data/quests.csv
- 코드: scripts/ui/card_tile.gd · portrait_art.gd · edict_panel.gd (다시 씀) · scripts/territory/companion_cards.gd · quest_board.gd · quest_data.gd · quest_screen.gd (새로) · lord_menu.gd · night_map_logic/scene (의뢰 셈) · run_state.gd · tools/csv_to_tres.gd (quests) · data/quests/

## 테스트
- 통과: test_territory_logic · test_battle_logic · test_night_map_logic · ui_territory_click · ui_field_click · ui_gate_click · smoke_run_ui. 실행 확인: 에러 없음 (원래 있던 경고만)

## 기획과 다르게 한 것 · 남은 일 · 주의
- 임시 값 C-004 73~75. 의뢰: 게시판을 막 지었으면 처음 열 때 쪽지를 붙임 · 「인간」 = 도적 · 교회 · 제국 · 사냥꾼 진영 · 「처치 · 구출 중 대상이 죽음」 실패는 대상이 없어 안 넣음
- 그림 없음: 카드 틀 · 칙령 그림 · 동료 얼굴 · 제단 · 의뢰 게시판 · 쪽지 모두 도형 (`screens.md` 「그림 자리」 경로에 png를 넣으면 바뀜)
- 클릭 테스트의 `_press`는 화면 좌표로 누름 → 창을 다시 그린 직후엔 두 프레임 기다려야 함
