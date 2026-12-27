# 자동 플레이 점검 루프 (초안)

> 에이전트 10명이 1일 → 1~2일 → … → 1~10일을 돌며 찾은 것을 투표로 골라 하나씩 고친 기록. 기획안에서 크게 안 벗어나는 수정만 (확정 파일 없이 바로 고침).

## 정한 것

- 2026-12-28 r1 · 실제 「새 게임 시작」 (새 이야기)에서 영지 살림 (C-308 · C-309)이 켜지게 함 · `start_new_run` 이 `run.start()` 뒤에 `oath_story` 를 넣어 `territory.realm_money` 가 늘 false였음 (2일부터의 정해진 아침 도착 · 8일 장부소 · 의뢰 게시판 · 9일 급료 · 제국 세금 · 낮 사건 셋 · 감찰 취향에서 「세금」 빼기가 안 돎). `oath_story` 를 `start()` 앞에서 넣고 (서약 시험판도 같은 순서), 꺼진 채 저장된 새 이야기 런은 불러올 때 켬 (날짜 조건 없음) · `autoload/game_state.gd` · `scripts/run/run_state.gd` (`from_dict`) · `tests/test_realm_money.gd` (`GameState.start_new_run` 길 검사 추가)
- 2026-12-28 r1 · 새 이야기에서 1일 밤을 다 못 끝내도 2일 낮 단계 (식당 · 창고 · 농사 연구)가 나아가게 함 · `current(false)` 가 안 끝난 맨 앞 단계 (1일 밤 것)를 돌려줘 `tick()` 이 거기서 멈췄음 (식당 보상 · 「장부에 오르기」 · 지하실 「관과 책상」이 하루 넘게 밀림). 2일 낮부터는 남은 2장 밤 단계를 뒤로 미루고, 낮 단계를 다 하면 줄이 다시 그 밤 단계를 가리킴 (다음 밤에 순서대로 이어짐). 함께: 송곳니 굴 (`READY_FLAG`)은 1일 밤 귀환 + 창고 둘 다 끝나야 열림 (안 그러면 서 3칸에 큰 발자국과 브람 구출이 겹침), 귀환 단계를 끝낸 tick은 거기서 멈춤 (다음 밤 「출발」이 같이 끝나지 않게) · `scripts/run/opening_quest.gd` · `tests/test_oath_story.gd` (`_late_first_night`) · `docs/story/act1-tutorial.md`
- 2026-12-28 r1 · 「지붕 하나」 (`p_hut`)는 집 (건물 표 `category` = housing: 움막 · 오두막 · 여관 …)을 놓아야 끝나게 함 (공사 중이어도 인정, C-153 그대로) · 끝 조건이 「시작 건물 · 폐허가 아닌 건물이 하나라도」여서 새 이야기 순서 (벌목장 → 손님 → 일할 손 → 지붕 하나)에서는 벌목장만으로 움막 없이 끝나고 금화 10을 받았음 (할 일 줄은 「해 질 녘」인데 꼭 따라가기는 아직 움막을 지으라고 함) · `scripts/run/opening_quest.gd` · `tests/test_oath_story.gd` (`_roof`) · `tests/ui_territory_click.gd` (서장 단계를 정해진 자리에서 끝냄: 칸을 다 채운 뒤 · 첫 집 주문 뒤)
- 2026-12-28 r1 · 서장 18:00 「사냥을 나가실 시간입니다」 창 (`p_depart` · `p_depart2`)은 [출발한다] 버튼으로만 닫히게 함 · 버튼 하나짜리 창이라 Esc · 창 밖 클릭 (= 아니오)이 그대로 `_portal_go` 를 불렀음. 횃불이 켜지고 1.5초 뒤 저절로 뜨는 창이어서 건물을 누르려던 클릭 · 다른 창을 닫으려던 Esc가 곧 출발이 됨. 공용 확인 창에 `locked` 옵션 (Esc · 창 밖 클릭은 먹기만, 다른 창이 밀어낼 때 · `close_any` 는 아무것도 안 부르고 닫힘 → `depart_ask_minutes` 뒤 다시 뜸) · `scripts/ui/confirm_box.gd` · `scripts/territory/territory_scene.gd` (`_ask_depart`) · `tests/ui_new_story_click.gd` · `docs/systems/day-cycle.md` · `screens.md` · `controls.md`
- 2026-12-28 r1 · 밤에 지고 성으로 쫓겨 돌아온 상태 (`returned`)가 밤 중단 저장에 남게 함 · `to_dict` · `from_dict` 에 `returned` 가 없어, 패배 결과 창에서 게임을 끄고 「이어하기」하면 끝난 밤이 다시 열려 (성에서 또 움직이고 같은 핀에 다시 감) 「쫓겨 돌아오면 이 밤은 여기까지」 규칙이 깨졌음. 이제 불러오면 밤 지도가 곧바로 밤 끝 (귀환)으로 넘어감. 값이 없는 옛 저장은 안 끝난 밤으로 읽음 · `scripts/field/night_map_logic.gd` · `tests/test_save_migrate.gd` (`_test_night`)

## 정할 것

- `tests/ui_rescue_night_click.gd` 의 「세라가 재주를 처음 쓸 때 설명 한 줄」 넷이 돌릴 때마다 붙었다 떨어졌다 함 (위 수정 전에도 같음). 전투 무작위에 달린 검사로 보임
- 1일 밤을 못 끝내면 브란 · 브람 구출이 하루씩 밀림 (브람 구출 · 송곳니는 3일 밤). 3일 카스 구출과 겹치는지 다음 라운드에서 볼 것
- 영지 살림이 켜진 뒤의 2 ~ 3일 흐름 (정해진 아침 도착 · 침대가 없어 지원자가 돌아가는지)을 다음 라운드에서 다시 볼 것
