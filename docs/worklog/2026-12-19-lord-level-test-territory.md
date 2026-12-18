# 2026-12-19 · 영주 레벨 패 · 적 레벨 경험치 · 테스트 영지 6일 아침 (C-144 · C-145)

## 한 일
- C-144 영주 레벨이 늘 보임: 영지 영주 메뉴 · 밤 지도 왼쪽 아래에 레벨 패 (Lv · 경험치 바 · 툴팁, 오르면 바가 튐). 전투 이름표 Lv1도 늘 표시. 적 레벨마다 경험치 +10%. 상태창 장비 · 스킬 격자에도 능력치 줄, 레벨업 뒤 처음 열면 오른 능력치가 초록으로 깜빡임
- C-145 테스트 영지: 시작 메뉴 테스트 목록 맨 위 「🏰 테스트 영지 · 6일 아침」 (서장 끝 · 영주 Lv6 · 영지민 28 · 건물 30 · 동료 3 · 감찰 하루 전). `data/run/test_*.json` 파일을 더 넣으면 줄이 늘어남
- 확정 파일 C-144 · C-145는 지움 (요지는 위 두 줄, 자세한 건 커밋 메시지)

## 바뀐 곳
- 기준 문서: systems/progression.md · enemies.md · screens.md · game-plan.md · CLAUDE.md (테스트 목록)
- 코드: scripts/ui/lord_level.gd (새) · territory/lord_menu.gd · status_screen.gd · field/night_map_scene.gd · battle/slot_view.gd · battle_logic.gd (scale_enemy) · run/run_state.gd (seen_levels) · run/test_preset.gd (새) · autoload/game_state.gd (start_test_run) · battle/battle_select.gd
- 데이터: data/battle/rules.tres (enemy_exp_per_level) · data/run/test_mid_day6.json (새)

## 테스트
- 통과: test_battle_logic · test_test_preset (새) · test_territory_logic · test_night_map_logic · ui_battle_click · ui_field_click · ui_territory_click · ui_portal_click · ui_gate_click · ui_hunters_click · smoke_run_ui · ui_ending_click
- 깨짐 (이번 일 전부터): ui_guide_click 실패 9 (HEAD에서도 같음)
- 실행 확인 (MCP): 메뉴 → 테스트 영지 → 영지 → 성문 → 6일 밤 지도, 에러 없음 (예전 경고만)
- 안 돌림: 밸런스 리포트

## 기획과 다르게 한 것 · 남은 일 · 주의
- C-004 112: 경험치 +10%는 임시 (1막 약 12일 경험 곡선 때 다시). 격자 모드는 격자가 28px 짧음
- C-004 113: 테스트 영지에서 피의 기억 「잿빛 송곳니」 뺌 (기억 카드가 없음) · 영지민 기분 못 넣음 · 서장은 24단계를 다 끝낸 것으로
- 테스트 영지를 누르면 `user://save.json`을 덮어씀 (확인 창 있음)
- 남은 일: draft/old-changes-leftovers.md 8장 (progression.md의 12레벨 내용 · 경험 곡선)
- 커밋하지 않은 것: 기획 초안 draft/ 새 파일들 · `Claude outputs/` · `dasd` (기획 채팅 몫이라 그대로 둠)
