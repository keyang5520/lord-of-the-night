# 2026-12-21 · 밤의 서약 · 재료 길잡이 · 포탈 건너가기 · 밤 지도 띠 · 숨은 자리 · 자동 이동 (C-166 · C-169 ~ C-176)

## 한 일
- C-166 밤의 서약: 동료는 모두 서약한 공범 (띠 「🩸 ○○: 밤의 서약」 · 길드 규칙 첫 줄 · 브람 서약 대사), 내보낸 동료는 영지를 떠남
- C-169 재료 길잡이: 연구 창 · 재료 툴팁에 방향 한 글자, 핀 창에 마법 재료 줄 (「◆ 이름」)
- C-170 연구 「마력」 · 마력 발전소 1막 숨김 (연구 18칸 · 268시간)
- C-171 포탈 건물 = 밤 도중 열린 거점끼리 0분 건너가기 (1레벨 1번 · 2레벨 3번)
- C-172 잔불의 핵 · 화약 · 금니 조각 · 강화석 얻는 곳
- C-173 설계도를 얻으면 그 건물 마법 재료 한 번치 (처음 한 번, 포탈 빼기)
- C-175 밤 지도 손질: 띠 4개 · 622자리 · 영지끼리 닿는 곳 16 (옛 교차 마을 포탈 → `p_*`, 옛 저장 옮김)
- C-176 숨은 자리 6: 띠마다 고정 칸 · 단서로 드러남 · 여는 조건 · 일지 칸
- C-174 밤 지도 자동 이동 (두 번 누르기 · 미리보기 · 멈추는 때) · 확보한 길 · 보이는 되찾기
- fix: 마녀 재판이 수다쟁이 특성을 `gossip`으로 찾던 것 → `chatty`

## 바뀐 곳
- 기준 문서: game-plan.md · systems/field-play · field-map-01 ~ 03 · screens · items · resources · rewards · buildings · territory · companion-roster · battle · day-play (⚠ C-045 표시 지움) · story/act1-tutorial, data/night_sites · night_roads · research · buildings · enemies · items.csv
- 코드: scripts/field/ (night_map_logic · night_map_scene · night_map_data · field_rules), tools/make_frontier.gd, scripts/territory/ (연구 · 동료 · 설계도), scripts/ui/journal_window.gd, scripts/village/
- 정해 줄 것 모음: `changes/draft/open-decisions-2026-12-21.md` (20개)

## 테스트
- Godot 4.8로 돌림 (이 PC에 4.7.2 없음), 합친 main 기준 실패 0: test_night_map_logic · test_territory_logic · test_battle_logic · test_battle_command · test_battle_turn_stop · test_stalk_logic · test_test_preset · ui_territory · ui_field · ui_portal · ui_gate · ui_research · ui_party · ui_battle · ui_hunters · smoke_run_ui
- ui_territory_click이 가끔 1~2개 실패 (건물 창 앉힐 사람 고르기, Out of bounds, 원인 못 찾음). ui_prologue_click · ui_guide_click은 원래 깨짐
- MCP run_project는 못 돌림 (도구 없음). 밸런스 리포트 안 돌림

## 기획과 다르게 한 것 · 남은 일 · 주의
- 임시 값: C-004 132 · 140 ~ 142. 정해 줄 것은 `draft/open-decisions-2026-12-21.md`
- 대각선 포탈 셋은 가지 끝 칸을 포탈로 씀 (남서만 새 자리 `p_sw`), 자리 최소 간격 0.010
- 요정의 말 단서 · 성자의 이름을 아는 석공은 안 넣음 (`draft/act1-map-hidden.md` 정할 것 6)
- `make_frontier.gd`에 서장 브람 구출 연출을 넣음 (지도를 다시 만들면 빠지던 것)
- Godot 4.8이 바꾼 아이콘 `.import`는 커밋하지 않음 · stash 「godot-4.8-editor-resave」 그대로
