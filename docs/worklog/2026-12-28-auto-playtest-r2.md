# 2026-12-28 · 자동 플레이 점검 2회차 (1 ~ 2일): 준비 없이 나간 2일 밤 · 첫 전리품 건너뛰기 · 하루 보고 · 피 안내 글 · 서장 레벨 검사

## 한 일
- **2일 낮에 식당 · 창고를 못 끝내고 나가면 밤 지도가 텅 비던 것**: 준비 조건은 송곳니 쪽 단계 (`p_rest` · `p_fang` · `p_return2`)에만 걸림. 출발 (`p_depart2`) · 브람 구출 (`p_pack`)은 준비 없이도 진행. 브람 핀은 새 깃발 `opening:pack_open` (1일 밤 귀환 `p_return1` 을 끝낸 뒤 만든 밤에만 `RunState._open_pack` 이 넣음). 구한 뒤 ★ 줄은 「숲의 주인은 내일 — 낮에 식당과 창고를 갖추세요」, 굴은 그대로 막힘
- **서장 첫 전리품에서 [건너뛰기]를 누르면 「첫 전리품」 단계에 걸리던 것**: `RunState.can_skip_spoils()` (= `not opening_spoils`). 첫 전리품에는 건너뛰기 버튼이 없고 `skip_edict()` 도 아무것도 안 함. 다시 뽑기는 그대로
- **갈림길로 나가며 닫은 하루의 보고가 버려지던 것**: 저장되는 `RunState.day_report` 를 `run_day()` 끝에 채우고, 새벽 소식 (`_dawn_lines`) 앞에 붙임. 결산 창을 닫을 때 (`_after_dawn`) 비움. `start_day()` 가 아침 문장을 하루 보고에 또 넣던 줄은 뺌
- **「피는 밤에 사냥으로만 구할 수 있습니다」가 C-321과 반대이던 것 (글만)**: `guide.tres` `h_hut_up` · `h_owner` 와 `act1-tutorial.md` 대사를 「밤 사냥으로는 창고에 담을 피를 못 가져옵니다. 영지민의 사혈로… 치료소는 지하실 연구 「돌봄」으로」로
- **test_oath_story 「서장 레벨」 검사 3개가 옛 흐름 기준이던 것 (테스트만)**: 합류 연결 · 서 4칸 싸움 하나 · 1일 밤 끝 경험치 138 · `finish_return()` 으로 밤 넘기기

## 바뀐 곳
- 기준 문서: story/act1-tutorial.md · systems/field-play.md · rewards.md · screens.md · game-plan.md
- 초안: changes/draft/auto-playtest-loop.md (「정한 것」 r2 다섯 줄 · 「정할 것」)
- 코드: scripts/run/opening_quest.gd · run_state.gd · scripts/field/night_map_logic.gd · scripts/territory/territory_logic.gd · territory_scene.gd · scripts/ui/reward_scene.gd · data/territory/guide.tres
- 테스트: test_oath_story · test_realm_money · test_territory_logic · ui_new_story_click

## 테스트
- tests/test_*.gd 32개 (test_field_logic 빼고): 31개 통과. test_oath_story 가 다시 「모두 통과」
- 깨짐: test_main_quest_oath 11개 (3 · 4일 밤 브란 · 카스 줄). 1회차 기록과 개수 · 이름이 같음, 이번에 안 고침
- 안 돌림: 화면 클릭 테스트 (ui_*)는 이 묶음을 올리면서는 안 돌림, 실행 확인 (Godot MCP 연결 안 됨)

## 기획과 다르게 한 것 · 남은 일 · 주의
- 브랜치 main. 새 수치 · 임시 값 없음 (C-004 추가 없음). 되돌린 수정 없음
- 브람 핀 조건은 제안 (「2일 이상 + 흔적 ③」) 대신 깃발 `opening:pack_open`. 흔적 ③은 밤 도중에 생겨, 1일 밤을 못 끝낸 경우 서 4칸이 잠기기 때문
- 첫 전리품에 건너뛰기 버튼이 없다는 것은 저장소 테스트에 없음 (로직 검사만). 이미 건너뛰어 걸린 저장을 풀어 주는 옮김은 없음 (다음 밤 귀환 때 다시 제시될 것으로 보이나 실행 확인 안 함)
- 새벽 화면 연결 (`_dawn_lines`)은 테스트가 직접 안 봄. 사건 기록에는 하루 보고 전체가 한 번 더 찍힘. 오프닝 · 갈림길 면접으로 새벽이 끝나는 경로에서는 `day_report` 를 안 비움 (다음 `run_day()` 가 덮어씀)
- 피 안내 대사가 한 말풍선에 다섯 문장. 화면에서 넘치는지 못 봄
- **정할 것 (초안에 있음)**: 시작 피 9 · 식사 하루 3이면 3일 저녁까지인데 치료소를 여는 연구 「돌봄」이 4일 18:00 전에 열리기 어려워 보임 (연구 표로 본 추정). 해금을 앞당길지 · 시작 피를 늘릴지
- `*.import` 1,400여 개가 작업 폴더에서 바뀌어 있음. 이 푸시에도 넣지 않음
