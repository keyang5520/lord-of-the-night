# C-184 · 건물 업그레이드 조건 (2026-12-22)

- 상태: 🔨 구현 끝 · 커밋 때 정리 (이 파일 지움)
- 왜: 사용자 「업그레이드는 재료만 있으면 되는 게 아니라 조건도 있어야. 제재소를 지어야 주택이 2레벨로 가능하다든지」 → 추천안으로 확정 (집 2레벨은 승급 대신 건물 조건 · 레벨당 최대 2개 · 「포로 누적」 종류는 안 넣고 교수대는 건물 조건)
- 영향 문서: `systems/buildings.md` 1장 · 2-1장, `systems/residents.md` 집 표, `systems/screens.md` ⑦ 건물 창, `game-plan.md`, `data/buildings.csv`

## 바뀌는 규칙 (전 → 후)

| | 전 | 후 |
| --- | --- | --- |
| 업그레이드 조건 | 집 2레벨 = 승급 뒤 · 3레벨 = 영지 2단계 · 강철 업그레이드 = 연구 「제련」 · 치료소 2 = 「치유의 기도」 (코드에 박힘) | `buildings.csv` `upgrade_req_2/3` (레벨당 0~2개: built · level · residents · companions · research · stage) + 3레벨 영지 2단계 (그대로). 표는 `buildings.md` 2-1장 |
| 집 2레벨 | 승급 의식 뒤 | 오두막 = 제재소 · 벽돌 가마 / 공동 숙소 = 벽돌 가마 · 영지민 12 (승급 전에도) |
| 건물 창 단계 상자 | 재료 + 노란 이유 한 줄 | 재료 위에 조건 줄 (✓ 청록 / ✗ 빨강) |

## 없어지는 말 (정리 때 `docs/`에서 검색해 0개여야 지움)

- `승급 뒤에만` · `집 2레벨 업그레이드` · `승급 뒤 집 2레벨` · `home_lv2_stage`

## 할 일

- [x] `docs/data/buildings.csv` `upgrade_req_2` · `upgrade_req_3` → `tools/csv_to_tres.gd` (형식 · 레벨당 2개 검사) → `BuildingData.upgrade_reqs`
- [x] `territory_logic.gd` `upgrade_conditions` · `upgrade_block_reason` (박힌 조건 셋을 데이터로), `rules.home_lv2_stage` 없앰
- [x] `building_panel.gd` 단계 상자 조건 줄
- [x] 기준 문서 · C-004 144번 (임시 숫자)
- [x] `test_territory_logic.gd` (사냥막 · 창고 · 집 2레벨)

## 확인

- 테스트 영지 → 오두막 누름 → 「2레벨에 드는 것」 아래 「✗ 제재소가 있어야 합니다」 · 「✗ 벽돌 가마가 …」, [업그레이드] 회색 + 툴팁. 제재소 · 벽돌 가마를 지으면 ✓로 바뀌고 버튼이 켜짐
