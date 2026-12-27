# 2026-12-28 · 자동 플레이 점검 1회차 (1 ~ 1일) 두 번째 묶음: 서장 밤 목표 고리 · 해 질 녘까지 넘기기 · 첫 새벽 정산

## 한 일
- **서장 첫 밤에 「오늘의 목표」 고리가 없고 할 일 ★ 줄이 안 눌리던 것**: `OpeningQuest.night_site()`가 지금 밤 단계의 자리를 돌려줌 (늑대 `w_t1` → 우두머리 `w_t2` → 큰 발자국 `w_t3` → 구출 `w_t4`, 귀환 단계는 성). `QuestLog.main_site`는 메인 1단계 + 서장이 켜져 있으면 이 값을 씀. 자리가 없는 단계 (큰 울음소리)는 그대로 고리 없음
- **1일 안내가 08:53쯤 끝나면 18:00까지 할 일이 없던 것 (1배속 약 6분)**: 시계 옆 [해 질 녘까지 ▶▶] 버튼. 새 이야기 서장에서 다음 단계가 밤이고 18:00 전이며 창 · 안내가 없을 때만 보임. 확인 창 → 18:00까지 감고 멈춤 (저절로 출발하지 않음). 감는 중에 창 · 안내가 뜨면 멈추고, 닫은 뒤 다시 눌러야 이어짐
- **첫 새벽에 지난밤이 없는데 「바닥에서 잤습니다」가 뜨고 토빈 포만 · 기분이 깎이던 것**: `RunState.start()`에서 `territory.slept_day = territory.day`. 1일 06:00 잠 정산을 건너뜀 (포만 70 · 기분 61 그대로)
- **1일 낮 안내 글이 새 버튼을 안 알려 주던 것 (글만)**: 움막 완공 대사 마지막 줄 · 낮에 밤 단계 ★ 줄을 눌렀을 때 세바스 대사 · 할 일 줄 `WAIT_DUSK_OATH` (새 이야기에만, 옛 흐름 문구는 그대로)

## 바뀐 곳
- 기준 문서: systems/screens.md · day-cycle.md · residents.md · game-plan.md
- 초안: changes/draft/auto-playtest-loop.md 「정한 것」 네 줄
- 코드: scripts/run/opening_quest.gd · quest_log.gd · run_state.gd · scripts/territory/territory_scene.gd · territory_hud.gd · data/territory/guide.tres (`h_hut_up` `done_say`)
- 테스트: test_oath_story · test_realm_money · ui_new_story_click

## 테스트
- tests/test_*.gd 32개 (test_field_logic 빼고): 30개 통과
- 깨짐: test_main_quest_oath 11개 (3 · 4일 밤 브란 · 카스 줄), test_oath_story 3개 (「1일 밤 끝: 영주 1레벨 (경험치 60 / 150)」 · 「이김: wolf」 둘). 지난 기록 (2026-12-28-auto-playtest-r1.md)의 깨짐과 개수 · 이름이 같음. 이번에 고치지 않았고, 이번 수정을 뺀 상태에서 다시 돌려 비교하지는 않음
- 안 돌림: 화면 클릭 테스트 (ui_*)는 이 묶음을 올리면서는 안 돌림 (수정할 때 ui_new_story_click에 검사를 넣어 돌렸다고 전달받음), 실행 확인 (Godot MCP 연결 안 됨)

## 기획과 다르게 한 것 · 남은 일 · 주의
- 브랜치 main. 새 수치 · 임시 값 없음 ([해 질 녘까지 ▶▶] 빠르기는 `DAWN_SKIP_SPEED` 그대로, C-004 추가 없음). 되돌린 수정 없음
- 밤 목표 자리 표는 옛 20단계 서장에도 적용됨. 옛 서장의 자리가 새 이야기와 같은지 확인 안 함. 구출 뒤 · 귀환 단계의 고리는 씬에서 직접 안 봄 (로직만)
- [해 질 녘까지 ▶▶]의 「창이 뜨면 멈춤」은 갈림길 창으로만 확인, 실제 낮 사건 창으로는 안 돌려 봄
- 1일 잠 정산 건너뛰기는 옛 새 게임 · 서약 시험판 · 테스트 영지에도 같이 적용됨 (같은 `start()`)
- 2일 식당 완공 대사 (`h_canteen_up`)에는 버튼 안내가 아직 없음
- `*.import` 1,400여 개가 작업 폴더에서 바뀌어 있음 (4.8 키가 빠진 모양). 이 푸시에도 넣지 않음
- 프로젝트 루트의 `c308_2_cursor.png` (ui_c308_click이 만든 스크린샷)는 지움
