# 2026-12-28 · 자동 플레이 점검 3회차 (1 ~ 3일): 누울 자리 미루기 · 요리사 밤 줄 · 창 위에 겹치는 서장 안내 · 구출 핀 위험 표시 · 밤 중단 저장의 「밤에 한 번」

## 한 일
- **「누울 자리」 (`p_beds`)를 못 끝내면 첫 전리품 ~ 길드가 모두 밀리던 것**: 송곳니를 잡은 뒤 (`p_fang` 완료 또는 `slain:w_t5`)의 낮에는 `p_beds` 를 뒤로 미룸 (`_beds_left`, `current` · `passed` 같은 규칙). 미룬 동안에도 침대를 채우면 `tick` 이 바로 끝냄 (곡식 5 그대로), 나머지를 다 하면 줄이 다시 「누울 자리」 → 이것까지 끝나야 서장 끝. 할 일 줄 끝에 「(침대 지금/필요)」
- **식당 · 창고를 다 놓고 요리사만 없는데 밤 ★ 줄이 「식당과 창고를 갖추세요」라던 것 (글만)**: `_not_ready_line` 이 놓인 건물과 요리사 칸을 봄 (「낮에 식당 요리사 칸에 한 명을 앉히세요 (노는 사람이 없으면 벌목장에서 빼기 · 지금은 성으로 귀환)」). 낮 「따뜻한 한 끼」도 식당을 놓은 뒤엔 요리사 칸을 말함. 요리사가 앉아야 굴이 열리는 조건 (C-228)은 그대로
- **서장 다음 단계의 장 제목 · 세바스 한 줄 · 고리가 열린 창 위에 겹치던 것**: `_opening_check` 가 `current(false)` 앞에서 창 (창고 · 연구 · 대장간 · 상점 · 의뢰 · 지도 · 영주 메뉴)이 열려 있으면 기다림. 완료 기록 · 보상 · 서장 끝 처리는 그대로 바로
- **구출 전투가 해골 0인데 동료가 다쳐 있으면 0/20으로 지던 것**: 구출 핀은 적어도 해골 1, 고른 동료가 부상으로 빠졌거나 동료 HP 30% 아래면 「위험」 (가기 전 · 싸우기 전 확인 창). 런이 밤 지도에 `party_weakest` (동료 중 가장 낮은 HP 비율)를 넘김. 영주 HP는 안 봄
- **밤 중단 저장에 「밤에 한 번」 표시가 빠졌던 것**: `to_dict` · `from_dict` 에 `coffin_spent` · `prayer_spent` · `battles_tonight` · `decree_night_minutes`. 끄고 이어하면 불사의 관 · 영지의 기도 · 굶주린 밤 첫 전투가 다시 켜졌고, 야간 행군령 +분은 낮 저장에서도 사라졌음. 옛 저장은 false · 0

## 바뀐 곳
- 기준 문서: game-plan.md (해골 줄) · story/act1-tutorial.md · systems/battle.md 13장 · field-play.md · screens.md
- 초안 · 임시 값: changes/draft/auto-playtest-loop.md (「정한 것」 r3 5줄 · 「정할 것」 1줄) · C-004 (301번: `rescue_skulls` 1 · `rescue_weak_hp` 0.3)
- 코드: scripts/run/opening_quest.gd · run_state.gd · scripts/territory/territory_scene.gd · scripts/field/night_map_logic.gd · night_map_scene.gd · scripts/battle/battle_power.gd
- 데이터: data/battle/power_rules.tres
- 테스트: test_oath_story · test_rescue_night (`_hurt`) · test_save_migrate (`_test_round_trip`)

## 테스트
- tests/test_*.gd 32개 (test_field_logic 빼고): 31개 통과
- 깨짐: test_main_quest_oath 11개 (3 · 4일 밤 브란 · 카스 줄). 지난 기록들과 개수 · 이름이 같음, 이번에 안 고침
- 안 돌림: 실행 확인 (Godot MCP 연결 안 됨). `ui_new_story_click` · `ui_territory_click` 은 이 PC에서 시간 초과로 끝까지 못 돎 (2 ~ 3일 낮 구간은 화면 테스트로 검증 안 됨). `ui_smithy_click` 이 한 번 실패 (`_press` 가 해제된 버튼을 누름) 뒤 다시 돌리면 통과 — 수정 전 코드로도 통과해 흔들림으로 보이나 원인은 안 봄

## 기획과 다르게 한 것 · 남은 일 · 주의
- 브랜치 main. 되돌린 수정 없음. `*.import` 1,400여 개는 이 푸시에도 안 넣음
- 화면에서 직접 본 것 없음: 「누울 자리」 미루기 (2일 낮에 집을 안 늘리고 송곳니를 잡으면 3일 낮 줄이 「첫 전리품」이어야 함), 요리사 줄 글, 구출 확인 창. 창 겹침은 임시 스크립트로만 확인 (테스트에 새 검사 없음)
- 구출 경고의 한계: 1일 밤 브란 구출은 서쪽만 열린 밤이라 확인 창은 안 뜸 (해골 1만) · 동료가 한 명뿐인 파티가 멀쩡한 HP로 지는 경우는 안 걸림 · 브란 HP가 30% 언저리면 정수 내림으로 위험이 뜰 수 있음
- **정할 것 (초안에 있음)**: 구출 전투의 해골이 전투 중 몰려오는 적 (`beats` 의 spawn)을 안 셈 — `foe_power` 에 더하면 다른 구출 전투 해골도 바뀌어 따로 검토
