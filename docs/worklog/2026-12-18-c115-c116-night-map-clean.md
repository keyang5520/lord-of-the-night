# 2026-12-18 · 동료 동그라미 늘 보이기 · 철거 안내 글 빼기 (C-115) · 사냥 맵 정리 (C-116)

## 한 일
- C-115: 영주 메뉴 「동료」 동그라미는 동료가 없어도 늘 보임 (동료 창 「감독 0」 · 「사냥꾼 0」 + 「아직 동료가 없습니다」 + 얻는 법 한 줄). 철거 도구 안내 글 · 툴팁 · 처음 안내 `first_clear` 없음 (건물 확인 창 · 결과 한 줄 · 밝은 칸은 그대로)
- C-116: 영주 지도 능력 3개 (박쥐 변신 · 어둠 걸음 · 피 냄새) · 박쥐 지름길 3개 삭제. 칙령 박쥐 떼 = 이동 −15% · 등 뒤의 그림자 = 전투 처음 5초 영주 공격 +25% · 피 냄새 맡는 개 = 핀에 마우스를 대면 피 양 + 핀 전투 피 +10%, 박쥐 둥지 = 이동 −10%
- C-116 화면: 지도가 화면 전체. 늘 = 위 가운데 시계 알약 · 아래 [귀환 n분] · 구석 기록 ≡. 있을 때만 = 왼쪽 위 작은 줄 (툴팁) · 「📜 n」 · 핀 창. 핀은 아이콘만 (⚔ ? ✿ ◆ ☠, 끝낸 핀 회색 ✓), 마우스 상자 「이름 · 종류 · n분 → 도착 시각」, 고른 길만 금색

## 바뀐 곳
- 기준 문서: systems/field-play.md (3 · 7 · 11장) · screens.md (② · ⑧-1 · 처음 안내 표) · card-list.md · buildings.md · field.md · field-map-01.md · battle.md · controls.md · day-cycle.md · effects.md · game-plan.md · roadmap.md · story/act1-tutorial.md · data/cards.csv · buildings.csv · C-004 (76) · C-055 (칙령 문구)
- 코드: scripts/field/night_map_scene.gd (HUD · 그리기 다시 씀) · night_map_logic.gd (`hover_lines` 새로, 능력 삭제) · field_rules.gd · run_state.gd · battle_logic.gd (등 뒤의 그림자) · territory/lord_menu.gd · territory_scene.gd · data/field/maps/frontier.tres · tools/make_frontier.gd · data/territory/guide.tres

## 테스트
- 통과: test_night_map_logic · test_battle_logic · test_territory_logic · ui_field_click · ui_territory_click · ui_hunters_click · ui_gate_click · ui_guide_click · ui_battle_click · ui_portal_click. 실행 확인: 콘솔 exe로 창을 띄워 에러 없음
- MCP `run_project`는 몇 초 만에 프로세스가 사라져 출력을 못 받음 (원인 모름)

## 기획과 다르게 한 것 · 남은 일 · 주의
- **상단 행렬을 앞질러 기다리면 기습 (C-053)은 남겨 둠** — C-116은 「아군 기습 없음」. 정할 것은 `draft/night-map-clean.md` 끝 · C-004 76
- `shown:` 플래그는 드워프 정찰 · 빈 칸 「흔적」이 계속 씀 (피 냄새 부분만 없앰). 옛 중단 저장의 능력 값은 무시하고 불러옴
- C-115: 감독 얻는 법 문구는 `companion-roster.md` 대로 (면접 아님). `first_clear`를 통째로 지워 「빈 땅이 아님」 때 뜨던 안내도 없음
- 꺼 둔 걷는 필드 (`field_logic` · `field_scene`)의 옛 능력 코드 · InputMap `ability_1~3`은 그대로
- 다음: 목록에 ⬜ 없음 (C-020 · C-047 · C-055 남은 것)
