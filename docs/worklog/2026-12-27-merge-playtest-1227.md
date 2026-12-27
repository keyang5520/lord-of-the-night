# 2026-12-27 · 12월 27일 테스트 메모 (C-307 ~ C-309)와 GitHub 쪽 (사혈 · ★ 품삯 · 재료 지도 · Godot 4.8)을 합침

## 한 일
- 이 PC의 C-307 (테스트 메모 여덟 가지) · C-308 (그 답: 영지 살림 · 장부소 · 관리인 · 마차 뒤지기 …) · C-309 (낮 사건 셋)를 GitHub의 C-306 ~ C-319와 합침. 충돌 33개 파일
- 이름: 이 PC의 「징세소 → 장부소」 · 「감독관 → 관리인」과 GitHub의 「헌혈 · 건강검진 → 사혈」을 둘 다 살림 (기준 문서 · 화면 글)

## 겹쳐서 하나로 정한 것
- **교회 순찰대** (이 PC C-307 `no_pass` / GitHub C-310 `must_choose`): GitHub 것을 씀 ([지나간다] 없음 + 고를 때까지 못 떠남). `no_pass` 열은 없앰
- **연구 재료 → 지도** (이 PC C-308 11번 금색 고리 / GitHub C-318): GitHub 것을 씀 (얻는 칸에 청록 고리 · 가진 수). 이 PC의 `find_key` · `map_requested`와 그 화면 테스트는 뺌
- **품삯** (`wage_ledger.gd`): 새 이야기 (`realm_money`)는 이 PC C-308 그대로 — 9일 새벽부터 보통 영지민 한 명 1 · 숙련 4 · 달인 6 · 제국 세금. 그 밖 (옛 새 게임 · 테스트 영지)은 GitHub C-317 — 칸이 있는 영지민 ★마다 1 · 2 · 4 · 6 · 8, 첫 장부소 완공 다음 날부터. 품삯 요청 청원은 둘 다 없음 (C-317)
- C-004 임시 값: GitHub의 264 · 265번 → **285 · 286번** (264 ~ 284는 이 PC C-307 ~ C-309)

## 바뀐 곳
- 기준 문서: game-plan · systems/residents · screens · resources · economy · field-play 등 11개
- 코드: scripts/territory/wage_ledger.gd (합침) · territory_scene · ledger_ui, scripts/ui/day_map_window · research_window, scripts/field/night_map_logic · night_event_data, tools/csv_to_tres.gd

## 테스트 (Godot 4.8)
- 통과: `tests/test_*.gd` 30개 (걷는 필드 빼고 전부) · 화면 `ui_research_click` · `ui_day_map_click` · `ui_ledger_click` · `ui_field_click` · `ui_territory_click`
- 안 돌림: 나머지 화면 테스트, 밸런스 · 경제 리포트. Godot MCP가 연결이 안 돼 `run_project` 확인은 못 함

## 남은 일 · 주의
- **C-307 ~ C-309 번호가 둘**: 이 PC의 확정 파일 셋과 GitHub에서 이미 끝낸 것 (영지민 나이 · 승급 연출 · 밤 지도 확대). 기준 문서의 「C-307」 · 「C-308」은 어느 쪽인지 내용으로 가릴 것. 다음 번호 C-320
- **품삯이 두 벌**: 새 이야기에도 ★별 품삯을 쓸지는 사용자가 정할 것 (`draft/gold-flow.md`)
- 코드 주석 · 옛 새 게임 화면 글의 「징세소」는 그대로 (새 이야기만 「장부소」)
- C-307 ~ C-309 · C-313 · C-316 ~ C-319는 사용자 플레이 확인 뒤 정리
