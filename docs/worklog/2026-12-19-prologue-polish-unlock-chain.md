# 2026-12-19 · 서장 22단계 다듬기 · 재료를 따라 건물이 열림 · 밤 지도 자리 간격

## 한 일
- C-147 밤 지도 자리 간격: 어느 두 자리든 0.014 이상, 길이 엇갈리지 않음
- C-150 서장 다듬기 (C-149 합침): 24 → 22단계 (길 단계 · 브람의 기술 없앰, 창고는 움막 뒤 3단계, 2일 낮은 장비 · 칙령 먼저). 오프닝 대화창은 한 줄 + 안내 질문, 「장부에 오르기」는 1일 첫 면접 뒤. 7단계 끝에 아가씨 식사 + 성문 고리, 18:00 첫 식사 피 칸 깜빡임. 서장 전투마다 새 것 하나 ~ 둘, 갈증은 처음 HP 50%↓ 때, 카드 0장이면 결과 창 한 줄
- C-148 재료를 따라 건물이 열림: 코드 · 문서 · 테스트는 C-150 커밋에 같이 들어감 (같은 파일). **확정 파일은 ⬜로 남음**

## 바뀐 곳
- 기준 문서: story/act1-tutorial.md · systems/battle.md · field-play.md · screens.md · day-play.md · logistics.md · equipment.md · buildings.md · game-plan.md · roadmap.md
- 데이터: docs/data/prologue.csv · buildings.csv → data/, data/territory/guide.tres
- 코드: scripts/territory/build_unlocks.gd (새), territory_scene · territory_guide · audit_logic · run/opening_quest · battle/battle_scene

## 테스트
- 통과: test_territory_logic · test_night_map_logic · test_battle_logic · test_test_preset · ui_guide_click (전엔 9개 실패) · ui_gate_click · ui_territory_click · ui_field_click · ui_portal_click · ui_battle_click · ui_hunters_click. 실행 확인: 에러 없음
- balance_night_map: 모두 이김 · 끝 HP +21%p는 맞음, 걸린 시간은 8% 짧음 (목표 30%) → 끝 코드 1

## 기획과 다르게 한 것 · 남은 일 · 주의
- C-148 정리 남음: 집 2레벨 (움막 · 오두막 · 공동 숙소)이 무엇을 하는지 사용자 답 기다림. 임시 값 C-004 115
- C-004 116: 카드를 쓴 보람 「시간 30%↓」는 tmult로 못 맞춤 (카드 수치 문제), battle.md 맨 위 ⚠
- ui_territory_click은 가끔 다른 자리에서 실패 (클릭 타이밍), 다시 돌리면 통과
- tests/ui_reward_skill_click.gd는 커밋 안 함 (사용자 결정)
