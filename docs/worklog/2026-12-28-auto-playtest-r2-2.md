# 2026-12-28 · 자동 플레이 점검 2회차 (1 ~ 2일) 둘째 묶음: 누울 자리 단계 · 1일 밤 미완 뒤 2일 낮 안내 · 요리사 안내 글 · 갈림길 결산 카드 · 막 나선 밤 중단 저장

## 한 일
- **집을 1칸만 짓게 해 계속 노숙하고 면접이 안 열리던 것**: 서장 2일 낮 끝 (`p_farm` 뒤)에 단계 「누울 자리」 (`p_beds`). 끝 조건 = 지은 집 + 짓는 집의 침대 ≥ 영지민 + 모험가 + 1 (`OpeningQuest.SPARE_BEDS`), 보상 곡식 5, 고리 = 움막. `p_spoils` 까지 끝낸 옛 저장은 지나간 것으로. 서장 26 → 27단계
- **1일 밤을 못 끝내면 2일 낮 꼭 따라가기 (식당 → 요리사 → 창고)가 통째로 사라지던 것**: `OpeningQuest.passed(id)` (끝났거나 2일 낮부터 뒤로 미룬 1일 밤 단계), `territory_guide._not_yet` 이 `is_done` 대신 이것을 봄
- **요리사로 앉힐 노는 사람이 없을 때 안내가 없던 것 (글만)**: 노는 영지민 0명이면 `h_owner` 글이 「식당 칸 + 목록에서 일하는 사람을 고르면 옮겨 옵니다 · 벌목장에서 한 명」 (`guide.tres` `text2`), 꼭 따라가기를 끈 판은 `p_canteen` 세바스 줄 끝에 한 문장
- **빈 침대가 없어 돌아간 사람이 새벽 결산 창에 안 뜨던 것**: 저장되는 `gate.turned_away` 로 문장을 만드는 `GateLogic.full_line()`, `_start_dawn` 이 결산 소식에만 덧붙임. `dawn_alerts.json` 에 「갈림길」 카드 (바로가기 = 집)
- **막 나선 밤을 끄고 이어하면 지도가 새로 뽑히고 타이틀 날짜가 하루 뒤이던 것**: 밤 지도가 열리자마자 `save_suspend()` (`night_map_scene._ready`), `continue_info` 의 밤 조건을 `_slot_when` 과 맞춤

## 바뀐 곳
- 기준 문서: game-plan.md · roadmap.md · story/act1.md · story/act1-tutorial.md · systems/field-play.md · field.md · day-cycle.md · screens.md
- 초안 · 임시 값: changes/draft/auto-playtest-loop.md (「정한 것」 · 「정할 것」) · C-004 (300번: 남는 침대 1 · 곡식 5)
- 코드: scripts/run/opening_quest.gd · scripts/territory/territory_guide.gd · territory_scene.gd · gate_logic.gd · build_unlocks.gd · scripts/field/night_map_scene.gd · autoload/game_state.gd
- 데이터: docs/data/prologue_oath.csv → data/story/prologue_oath.tres · data/territory/guide.tres · dawn_alerts.json
- 테스트: test_oath_story · test_people_c308 · test_exclusive_items · ui_new_story_click

## 테스트
- tests/test_*.gd 32개 (test_field_logic 빼고): 31개 통과
- 깨짐: test_main_quest_oath 11개 (3 · 4일 밤 브란 · 카스 줄). 지난 기록들과 개수 · 이름이 같음, 이번에 안 고침
- 안 돌림: 화면 클릭 테스트 (ui_*), 실행 확인 (Godot MCP 연결 안 됨). `ui_new_story_click` 은 이 PC에서 시간 제한 (게임 200초)으로 2일 낮 앞에서 끊김 (`p_beds` 를 빼도 같은 자리). 「누울 자리」 구간 검사는 다시 쓴 판본으로 끝까지 못 돌려 봄

## 기획과 다르게 한 것 · 남은 일 · 주의
- 브랜치 main. 되돌린 수정 없음. `*.import` 1,400여 개는 이 푸시에도 안 넣음
- 「누울 자리」는 제안 (`p_canteen` 뒤) 대신 `p_farm` 뒤. 밤 단계는 안 막지만 2일에 안 끝내면 3일 낮 「첫 전리품」 줄이 뒤로 밀림. `C-321` · `C-228` 확정 파일 안의 「26단계」는 그대로
- 새 글 (요리사 안내 · 갈림길 카드)이 화면에 뜨는 것은 못 봄 (로직 테스트만)
- 넣지 않은 것: 짐마차 나무 30 선지급, 출발 전 「갈 곳이 없습니다」 확인 창 (이미 f3d40ab0 에서 풀림), 밤 씨앗 저장
- **정할 것 (초안에 있음)**: 1일 밤 미완인 2일 낮에도 `h_canteen` 첫 대사가 「짐마차가 왔습니다」인데 나무 30 (`p_return1` 보상)은 안 옴 · 식당 완공 대사 바로 뒤 「누울 자리」 대사가 어색한지 · 불러오기 「자동 저장」 (밤 출발)이나 영주가 쓰러져 돌아갈 때는 지도가 여전히 새로 뽑힘
- 막 나선 밤을 이어하면 첫 기록 줄이 「지도로 돌아왔다」 (세바스 첫 안내 한 줄도 다시 안 나옴)
