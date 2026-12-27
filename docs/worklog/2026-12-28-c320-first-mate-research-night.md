# 2026-12-28 · C-320 테스트 메모 남은 일곱 가지 (구현 끝 · 플레이 확인 전) + 병합 뒤 서장 점검

## 한 일
- C-320 (다른 세션이 구현, 이 커밋은 그 작업을 올림): 구출 순서 1일 브란 · 2일 브람 · 3일 카스 · 4일 세라 · 9일 엘린 / 기본 건물은 연구 없이 (농장 · 제재소 · 대장간), 연구 단계 시간 다시 / 방향별 채집 / 보통 밤 전투 앞쪽 쉽게 (`night_ease`) / 밤 지도를 밝기로 읽기 / 「불안정한 포탈」. 자세한 것은 `changes/C-320-first-mate-research-night.md`
- 병합 (2499d13e) 뒤 서장을 장마다 에이전트 넷으로 점검 (오프닝 · 1일 낮 · 1일 밤 · 새벽 ~ 낮). 병합이 깨뜨린 곳은 옛 이름 한 줄뿐

## 바뀐 곳
- 데이터: docs/data research · buildings · battle_beats · prologue_oath · hunters · exclusives csv → data/ 다시 만듦
- 코드: scripts/run (run_state · opening_quest), scripts/field (night_map_logic · scene · art · field_rules), scripts/battle/dark, scripts/territory/research_logic 등

## 테스트 (Godot 4.8)
- 통과: `tests/test_*.gd` 30개 (걷는 필드 빼고 전부)
- 안 돌림: C-320이 들어간 상태의 화면 테스트 (`ui_*`), 실행 확인 (Godot MCP 연결 안 됨)
- 병합 전부터 깨져 있던 것: `ui_battle_hud_click` 1 · `ui_rescue_more_click` 1 · `ui_rescue_night_click` 8 (C-320 전 기준)

## 남은 일 · 주의 (서장 점검에서 나온 것, 아직 안 고침)
- **새 게임에서 C-308 영지 살림이 꺼져 있음**: `autoload/game_state.gd`가 `run.start()` 뒤에 `oath_story = true`를 넣어 `realm_money`가 늘 false (9일 급료 · 제국 세금 · 내다 파는 양이 안 돎). `test_realm_money`는 순서가 달라 못 잡음. C-320 전 커밋에서 확인한 것
- 첫 전리품 [건너뛰기] → 서장 단계가 `p_spoils`에 멈춤 (다음 밤을 다녀와야 풀림, 안내 없음)
- 「갈림길 손님」: 셋을 다 돌려보내도 끝나는 것으로 읽힘 (`gate_logic.gd` reject, 코드로만 확인)
- 옛 이름: `research_window.gd` 「징세소 · 상점에 팔기」 · `story/act1.md` 「감독관」
- `story/act1-tutorial.md` · `field-play.md` 9장 · `battle.md` 12장은 옛 20단계 서장 그대로 (실제 새 게임은 새 이야기 26단계)
- 화면 테스트는 `user://save.json`을 지우므로 `APPDATA`를 다른 폴더로 돌려서 돌릴 것
- C-307 ~ C-309 · C-313 · C-316 ~ C-320은 사용자 플레이 확인 뒤 정리. 다음 번호는 `changes/README.md`
