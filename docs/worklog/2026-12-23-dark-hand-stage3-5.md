# 2026-12-23 · 어둠 속의 손 단계 3 ~ 5: 모든 전투가 새 전투 (C-203 5/6 · C-204 덧붙임 · C-205)

## 한 일
- C-203 단계 2 밸런스 1차: 한 판 43 → 67초 · 쫓겨 돌아오는 밤 100 / 90 / 70% → 33 / 0 / 4%
- C-204 덧붙임 (사용자 2026-12-23): **지는 조건 = 영주 HP 0 하나** · 동료가 다 쓰러지면 적이 영주 자리로 덤빔 · 드러난 영주는 그 빛 안의 누구나 침 · 마지막 사람 적은 안 달아남 · 불사의 관 = 영주 HP 0에
- C-205 (새 확정): 밤 지도의 영주 · 모험가 지도 능력을 지우지 않고 **꺼 둠** (`data/field/rules.tres` `map_abilities_on = false`)
- C-203 단계 3: 영주 스킬 15 · 한 획 · 레벨업 3택 · 갈증 게이지 · 본모습 · 레벨 상한 12 / 이름 있는 동료 다섯 · 승급 · 사연 퀘스트 7 / 서장 전투 4 · 세바스 한 마디 · 옛 저장 옮기기
- C-203 단계 4: 빛 다섯 (성광 · 탐조등 · 용광로 · 화약 · 눈부심) · 남북 적 역할 · 경계 강적 · 문지기 · 결전 (연속 3)
- C-203 단계 5: 교단의 진격 · 반격 방어전 (거꾸로 된 무대 · 문에 3명) · 방어 시설 새 효과 (횃불 기둥 → 빗물통) · 낮 사건 전투

## 바뀐 곳
- 기준 문서: field-play · field · screens · controls · buildings · companion-roster · card-list · resources · game-plan (해당 절). 맨 위 ⚠만 넣은 것: battle · enemies · effects · field-map-01 ~ 03 · rivals · crusade · territory · day-events · skill-cards · progression · bloodlines · companions · act1-tutorial
- 코드: scripts/battle/dark/ · scripts/run/ (run_state · story_quests · story_data) · scripts/field/night_map_logic.gd · scripts/ui/ (dusk_scene · journal_window · lord_level)
- 데이터: docs/data/ skills · hunters · stories · stages · enemies · buildings · cards.csv → data/, data/battle/dark_rules.tres · rules.tres (스위치 8종 전부)

## 테스트
- 통과 (다시 돌림): 새 전투 11 (test_dark_*) · test_save_migrate · test_battle_logic · test_night_map_logic · test_territory_logic · test_test_preset · ui_dark_battle_click · ui_hunters_click · ui_field_click · ui_prologue_click · ui_ending_click · ui_ai_finish_click
- 실패: ui_gate_click 4줄 · ui_party_click 3 ~ 5줄 (3줄은 전부터, 2줄은 흔들림 · 원인 모름) · ui_territory_click 2줄 · ui_research_click (이 PC `.godot/imported` 그림 캐시)
- 안 함: 사람이 게임 창에서 해 보기 (전부 AI · 헤드리스로만 확인) · ui_guide_click은 3-다 때만 · economy_report

## 기획과 다르게 한 것 · 남은 일 · 주의
- **단계 6 (옛 전투 지우기)은 시작 전.** 사용자 플레이 확인 뒤에. 그 전까지 `data/battle/rules.tres` `dark_kinds`에서 종류를 빼면 옛 전투로 돌아감
- **밸런스 미달** (전부 AI 기준): 북 보통 무리 0% · 강한 몹 절반 100% · 결전 3판째 서 0 / 동 100 / 남 80 / 북 50% · 교단 0 ~ 20% · 반격 방어전 100% · 사연 전투는 이긴 판 없음. 목표 숫자를 사용자가 정해야 함
- 안 넣은 것: 강한 몹별 고유 장치 · 사연 선택의 영지 효과 넷 (깃발만) · 브람 구출 움직이는 연출 (글만) · 방어전 화면의 문 · 울타리 표시 · 빗물통 그림 · 경험치 계수 (지도 50% = 10레벨)
- 이렇게 읽고 넣음 (사용자 확인 필요): 처음부터 영주 혼자인 전투도 적이 덤빔 (C-203 6-2와 다름) · 방어전에서 막는 동료가 없으면 적은 문으로 감 · 사연 자리는 준비 뒤에만 놓임
- 정할 것 모음: 난이도 목표 · 브람 시작 ★ (★2라 「빈 개집」이 안 열림) · 「누구나 친다」 범위 · C-205에 걸린 칙령 넷 (피 냄새 맡는 개 · 박쥐 떼 · 등 뒤의 그림자 · 밤의 행군)과 박쥐 둥지 · 상단 앞지르기 선제 · 길드 인원과 다섯 명 · `CLAUDE.md` 핵심 규칙 요약 (아직 옛 전투 글)
- 임시 값 · 이름 · 문장은 C-004 158 ~ 201번. 스킬 · 갈래 · 사연 이름과 대사는 전부 임시 (writer)
- 새 규칙 (영주 스킬 · 이름 있는 동료만)은 스위치 `night`가 켜져 있을 때 걸림. 옛 규칙을 보는 테스트는 맨 위에서 스위치를 끈 채 돎
- C-178 ~ C-183은 🔨 그대로 (그림 캐시 때문에 클릭 테스트 확인 보류)
