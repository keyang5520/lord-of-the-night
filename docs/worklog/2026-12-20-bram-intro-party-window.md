# 2026-12-20 · 브람 구출 연출 (C-167) · 영주 메뉴 파티 창 (C-168)

## 한 일
- C-167 브람 구출: 서 4칸에 도착하면 버튼 없이 바로 전투 앞 연출 (늑대가 브람을 물고 → 미라벨 등장 → 대사) → 전투. 연출 데이터 `data/battle/intros/bram_rescue.tres`, 오버레이 `BattleIntro` (클릭 · Space · Enter 넘김, Esc 건너뛰기), 대화창 그리기는 `DialogBox`로 모음
- C-168 파티 창: 사냥 길드 칸 1 · 2 · 3 → 2 · 3 · 4 (영주 포함 최대 5). 영주 메뉴 「파티」 (P 키)에서 동료 카드를 눌러 넣고 뺌 (`RunState.party_pick`, 저장). 새 동료는 빈 칸이 있으면 저절로 파티에. 성문 확인 창 링크 둘 (「파티 바꾸기 ›」 · 「출발 준비 ›」), 출발 준비 ①도 같은 부품. 옛 「출정 ✓/✗」 지움
- 번호: 로컬에서 C-156 · C-157로 구현했는데 원격 기획이 같은 번호 (동료 지휘 · 통치 저울)를 먼저 써서 C-167 · C-168로 바꿔 다시 얹음 (C-166은 기획 쪽이 로컬에 맡아 둠). 다음 번호 C-169

## 바뀐 곳
- 기준 문서: systems/screens.md · battle.md · field-play.md · buildings.md · companion-roster.md · controls.md · day-cycle.md · story/act1-tutorial.md · game-plan.md · data/buildings.csv · data/prologue.csv · CLAUDE.md
- 코드: scripts/battle/battle_intro*.gd · battle_scene.gd · slot_view.gd · scripts/ui/dialog_box.gd · scripts/ui/party_picker.gd · scripts/run/run_state.gd (파티) · scripts/territory/lord_menu.gd · territory_scene.gd · scripts/ui/dusk_scene.gd · scripts/field/night_map_logic.gd

## 테스트
- 통과: test_territory_logic · test_night_map_logic · test_battle_logic · test_test_preset · ui_party_click (새) · ui_battle_click · ui_gate_click · ui_portal_click · ui_hunters_click · ui_field_click · ui_research_click · ui_village_click · ui_reward_skill_click · ui_ending_click. 실행 확인: 에러 없음 (옛 경고만)
- 깨짐 (이번 일 전부터): ui_prologue_click · ui_guide_click (서장 단계 22 vs 24 등). ui_territory_click은 이번 일 전 코드에서도 됐다 안 됐다 함 (「옮겼어요」 안내 줄이 서장 완료 줄에 덮임)

## 기획과 다르게 한 것 · 남은 일 · 주의
- 밸런스 안 돌림: 파티 5명 밤 난이도 (C-004 121), 브람 시작 HP 70% (C-004 120)
- 파티 아이콘 `users` (flag 아이콘 없음). first_party 대사 미확정
- 「숙소에서 쉬기 ↔ 대련장」 단추가 못 여는 옛 옆 창에 남음 → draft/companion-quests.md 정할 것 19
- 로컬 백업 브랜치 `backup/c156-c157-local` (번호 바꾸기 전 커밋, 확인 뒤 지워도 됨)
