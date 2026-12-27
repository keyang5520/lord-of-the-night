# 2026-12-28 · 자동 플레이 점검 1회차 (1 ~ 1일): 새 이야기 1일의 막힘 다섯 가지

## 한 일
- **영지 살림이 새 게임에서 꺼져 있던 것**: `start_new_run` · `start_oath_trial`이 `oath_story`를 `run.start()` 뒤에 넣어 `realm_money`가 false로 굳음 → 앞에서 넣음. `oath_story` 저장은 불러올 때 `realm_money`를 켬 (날짜 조건 없음)
- **1일 밤을 못 끝내면 2일 낮 서장이 멈추던 것**: 2일 낮부터는 못 끝낸 밤 단계를 뒤로 미루고 낮 단계 먼저. 송곳니 굴은 「1일 밤 귀환 + 창고」 둘 다 끝나야 열림. 귀환 단계를 끝낸 `tick`은 거기서 멈춤
- **「지붕 하나」(p_hut)가 벌목장만으로 끝나던 것**: 건물 표 category가 housing인 건물만 셈 (공사 중도 인정)
- **18:00 서장 출발 창이 Esc · 창 밖 클릭으로 바로 출발하던 것**: `ConfirmBox.ask` opts에 `locked` 추가, 서장 출발 창 (`p_depart` · `p_depart2`)만 [출발한다] 버튼으로만 닫힘. 밀려 닫히면 30분 뒤 다시 물음
- **밤에 지고 성으로 돌아온 상태가 중단 저장에 안 남던 것**: `NightMapLogic.to_dict` · `from_dict`에 `returned` 추가

## 바뀐 곳
- 기준 문서: story/act1-tutorial.md (밤을 못 끝낸 날의 순서 한 줄) · systems/day-cycle.md · screens.md · controls.md (버튼으로만 닫히는 창)
- 초안: changes/draft/auto-playtest-loop.md (새로 만듦, 「정한 것 / 정할 것」)
- 코드: autoload/game_state.gd · scripts/run/run_state.gd · opening_quest.gd · scripts/field/night_map_logic.gd · scripts/ui/confirm_box.gd · scripts/territory/territory_scene.gd
- 테스트: test_realm_money · test_oath_story · test_save_migrate · ui_new_story_click · ui_territory_click

## 테스트
- origin/main (C-320 ~ C-324 합침)과 로컬 C-321 「밤 피 없음」 위에 다시 얹은 뒤 tests/test_*.gd 32개 (test_field_logic 빼고): 30개 통과
- 깨짐 (origin/main 0097a5a0에서 이미 같은 자리): test_main_quest_oath 11개 (3 · 4일 밤 브란 · 카스 줄), test_oath_story 3개 (1일 밤 경험치 · 「이김: wolf」). 이번 수정 탓 아님, 안 고침
- 흔들림: 없음 (얹기 전에 test_night_map_logic 3줄이 한 번 깨진 것은 그때 C-321 커밋이 파일을 바꾸던 중이었음)
- 안 돌림: 화면 클릭 테스트 (ui_*), tests/play_act1.gd, 실행 확인 (Godot MCP 연결 안 됨)

## 기획과 다르게 한 것 · 남은 일 · 주의
- 브랜치 main. 새 수치 · 임시 값 없음
- 9일을 넘긴 새 이야기 저장은 불러오는 순간부터 급료 · 제국 세금이 붙음. 8일 「이름을 올리는 값」을 넘긴 저장은 확인 안 함
- 1일 밤을 못 끝내면 브란 구출 2일 밤, 브람 · 송곳니 3일 밤으로 밀림. 3일 카스 구출과 겹치는지 확인 안 함 (초안 「정할 것」)
- ui_territory_click · ui_rescue_night_click이 돌릴 때마다 다른 자리에서 붙었다 떨어짐 (수정 전에도 같음)
- play_act1.gd는 서장 출발 창을 `close_any()`로 넘기던 테스트라 이제 30분 뒤 재질문이 됨. 돌려 보지 않음
- 「패배 → 끄기 → 이어하기」는 로직 테스트만, 화면에서는 안 돌려 봄
- `*.import` 1,237개가 작업 폴더에서 바뀌어 있음 (4.8 키가 빠진 모양). 이 푸시에는 넣지 않음
- 얹을 때 푼 충돌: C-321 「밤 피 없음」이 고친 반복 사냥 안내 (`is_repeat_hunt` · `repeat_hunt_note`)는 C-323이 없앤 것이라 뺌. C-004 임시 값 293 → 299. **C-321 번호가 둘** (밤 피 없음 · 꺼지지 않는 등불), changes/README.md에 적어 둠
