# 2026-12-19 · 서장 밤 한 줄 · 지지 않는 전투 (C-146) + 레벨업 스킬 확인 창 멈춤 고침

## 한 일
- C-146 서장 밤 = 서쪽 길 한 줄: 송곳니를 잡을 때까지 성 · 서 1~5칸 줄기만 보이고 감 (나머지는 안개 장벽, 무작위 핀 없음). 앞 칸 일을 끝내야 다음 칸이 열림 (「앞의 일부터 끝내시지요.」). 늑대 우두머리는 잔가지 끝 → 서 2칸 줄기로
- C-146 지지 않는 전투: 서장 고정 핀의 적만 HP · 공격력 배율 (`tmult`) · 뒷줄 물기 · 장기전 공격력 누적 끔. [자동] · 카드 없이도 4전투 모두 이김. 옛 저장 (흔적 ①만 없음)은 서 2칸에 우두머리가 다시 → 이기면 브람 합류
- 확정 파일 C-146은 지움 (요지는 위 두 줄, 자세한 건 커밋 메시지)
- 버그: 귀환 보상 화면에서 레벨업 스킬 카드를 누르면 멈춤 (`reward_scene.gd` 306줄, 타입 없는 배열을 `Array[String]`에 넣는 에러) → 고침

## 바뀐 곳
- 기준 문서: systems/field-play.md 9장 · story/act1-tutorial.md 2장 · systems/battle.md 12장 · systems/enemies.md · game-plan.md · changes/C-004 (114)
- 코드: field/night_map_logic.gd (prologue_site · prologue_locked · 고정 핀 다시 놓기) · field/night_map_scene.gd (안개 장벽 · 마커) · battle/battle_logic.gd · encounter_data.gd (적 배율 · no_enrage) · ui/reward_scene.gd · tools/make_frontier.gd
- 데이터: data/field/maps/frontier.tres

## 테스트
- 통과: test_night_map_logic · test_territory_logic · test_battle_logic · test_test_preset · balance_night_map (「아무것도 안 함」 · 「단순 AI」 각 100판 모두 이김) · ui_prologue_click · ui_field_click · ui_battle_click · ui_portal_click · ui_gate_click · ui_territory_click · ui_hunters_click
- 레벨업 스킬 확인 창: 임시 클릭 테스트로 영주 · 동료 (칸 참) 모두 확인 창 → [예] → 다음으로 넘어감 확인 (테스트 파일은 커밋 안 함)
- 깨짐 (이번 일 전부터): ui_guide_click 실패 (HEAD에서도 같음)
- 실행 확인: 에러 없음

## 기획과 다르게 한 것 · 남은 일 · 주의
- C-004 114: 서장 배율 값 · 대사 가안 2줄. 「아무것도 안 함」 끝 영주 HP 75 · 49 · 31 · 38% — 전투 1은 목표 30~60%보다 조금 쉬움
- 지면 물러나는 코드는 안전장치로 남김 (문서엔 없음)
- 커밋하지 않은 것: tests/ui_reward_skill_click.gd · 기획 초안 draft/ 새 파일들 · `Claude outputs/` · `dasd`
