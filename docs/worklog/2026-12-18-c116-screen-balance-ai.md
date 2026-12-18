# 2026-12-18 (3) · 밤 지도 화면 정리 (C-116 일부) · [자동] 매혹 판단

## 한 일
- C-116 (일부) 밤 지도 화면: 지도 = 화면 전체 · 위 가운데 시계 알약 · 아래 가운데 능력 묶음 (C-118 그림자 걸음 · 박쥐 정찰 · 피 냄새 · 피의 귀환) + [귀환 n분] · 오른쪽 아래 기록 ≡ · 있을 때만 왼쪽 위 작은 줄 · 「📜 n」 · 핀 창 · 4초 한 줄 알림. 핀은 아이콘만 (끝낸 핀 회색 ✓) + 마우스 상자 (`hover_lines`) · 고른 길만 금색. 다른 세션 커밋 `05a26f2`의 화면 규칙을 지금 화면 (C-117~C-129)에 다시 얹음 (worktree 브랜치 `c116-screen` → 합침)
- 밸런스 (일부): [자동] 영주는 HP 50%↑일 때만 매혹, 꼭두각시 매혹은 큰 예고 (무게 2↑)에만. 수치 · 데이터는 안 바꿈 (밸런스는 나중에 한 번에 — 사용자)

## 바뀐 곳
- 코드: scripts/field/night_map_scene.gd (HUD · 핀 그리기) · night_map_logic.gd (`hover_lines`) · scripts/battle/battle_logic.gd (`lord_auto_choice`)
- 테스트: tests/ui_field_click.gd (C-116 화면 확인 9개)

## 테스트
- 통과: test_night_map_logic · test_battle_logic · test_territory_logic · ui_field_click · ui_battle_click · smoke_run_ui (합친 뒤). 실행 확인 (MCP): 에러 없음

## 남은 일 · 주의
- **C-116 문서만 남음** (README C-116 줄): field-play.md 3 · 7 · 11장, screens.md ② · ⑧-1 · 처음 안내 표를 지금 화면으로 (능력은 C-118대로)
- **밸런스는 나중에 한 번에**: 매혹 판단 수정 **전** 숫자 — balance_night_map 1일 20% (전투 하나씩은 100% · 100%, HP가 이어져 무너짐) · 2일 78% · 3일 97% (목표 60~75%), balance_report 예배당 2층 42% · 도적 야영지 32% (나머지 100%) · 4일 밤 97%. 수정 뒤는 아직 안 잼 → 이어서 할 때 두 리포트부터. 1일 밤은 `tools/make_frontier.gd` TUTORIAL · `enemies.csv` `wolf_alpha` 쪽
- C-055 남은 칙령 효과 8장 (구현 전 표시) 아직
- 사람이 볼 것: 아래 능력 묶음이 핀을 가리지 않는지 · 마우스 상자가 화면 끝에서 잘리지 않는지 · 「📜 n」 창과 핀 창이 겹치지 않는지
- `ui_field_click`은 테스트를 여러 개 동시에 돌리면 「귀환 → 보상 화면」이 시간에 걸릴 때가 있음 (단독으로는 통과)
