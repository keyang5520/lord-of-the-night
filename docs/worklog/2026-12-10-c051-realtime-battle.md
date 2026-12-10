# 2026-12-10 · C-051 실시간 전투 끝 · C-047 레벨업 스킬 · 칙령 효과 진행 중

## 한 일
- **C-051 실시간 전투 (끝, 확정 파일 지움)**: 턴제 → 0.1초 고정 루프. 박자(아군 2 · 적 3 · 보스 2초) · 무게 · 영주 카드 4장(재사용 + HP, 시작 때 절반) · 동료 완전 자동(대기 6~18초 + 조건, 새 조건 enemy_casting · lord_targeted) · 예고 바(무게 2↑, 2초 · 보스 2.5초, 기절 · 매혹으로 끊김) · 웅크림 · 반격 4초 · 상태 초 · 장기전 45초 / 70초 · 도망 없음 · 1 · 2배 + 일시정지 카드 예약. 사냥꾼의 밤은 한 화면 3웨이브 (사이 5초, 웨이브마다 저장). 튜토리얼 전투 6개에 안내 한 줄. 위험도 해골 = 전투력 비교 (쓸어버리기도).
- **C-047 (진행 중, 확정 파일 남음)**: ③ 레벨업 스킬 (동료 3 · 6 · 9레벨 · 영주 매 레벨 2개 중 1개, 영주 장착 4, 해 질 녘 장착 버튼) · ② 칙령 첫 10장 효과 · 태그 보너스 · 귀환 칙령 3장 화면. 남은 것: ④ 무기 1칸 · ⑤ 1막 동료 6명 · CSV 30장 · 해 질 녘 칙령 바꾸기.
- docs/sim 옛 파이썬 5개 지움.

## 바뀐 곳
- 기준 문서: systems/battle.md (다시 씀) · effects · enemies · skill-cards · skill-pools · bloodlines · progression · equipment · items · cards · card-list · companion-roster · controls · screens · field · field-play · hunters-night · day-play · day-cycle · economy · dungeon · field-map-01/03 · story/act1-tutorial · game-plan B1 · roadmap · rewards · data/*.csv
- 코드: scripts/battle/ (battle_logic · battle_scene · slot_view · battle_rules · battle_unit · 데이터 클래스), run_state (칙령 · 레벨업 · party_power · 웨이브), night_map_logic (위험도 · 튜토리얼 lessons), autoload/controls (전투 키), tools/csv_to_tres

## 테스트
- 통과: test_battle_logic · test_night_map_logic · test_territory_logic · test_field_logic · ui_battle_click · ui_hunters_click · ui_field_click · ui_portal_click · ui_gate_click · ui_guide_click · smoke_run_ui · headless 실행 에러 0
- ui_territory_click: headless 통과, 창 모드는 실행마다 다른 항목이 실패 (환경 문제로 보임, 영지 코드 안 건드림)

## 기획과 다르게 한 것 · 남은 일 · 주의
- 임시 값 C-004 30번: **적 피해 ×0.5** 손잡이 추가 · 예고 바는 박자 × 무게 안 · 볼크 수호 조건 그대로 · 핀치 「시간 대출」 이름 · 튜토리얼 4번 = 도적 + 궁수 · 프로토타입 적 레벨 조정 · 위험도 식.
- balance_report: 1~6 전투 9~30초 (목표 30~45초보다 짧음) · 보스 약 107초 승률 17% · 레벨 하나에 승률이 크게 뒤집힘 → 사람 플레이테스트로.
- 성수병 출혈 −5초는 문구만 (코드 없음). Godot MCP는 `.mcp.json` GODOT_PATH가 폴더라 안 켜짐.
- 다음: C-047 ④ ⑤ · CSV 30장 (draft/renewal.md 정할 것 1 · 2, 이제 초 단위 형식).
