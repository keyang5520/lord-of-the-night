# 2026-12-18 (2) · 영입 쪽지 · 전투 타격감 · 영주 카드 10 · 피의 기억 · 목격자 · 본모습 · 전리품 (C-123 ~ C-129)

## 한 일
- C-123 영입 쪽지: 의뢰 게시판에 영입 쪽지 1자리 · 단계 0~3 (게시판 → 송곳니 → 흔적 3 → 문지기) · ★2~5 · 쉬운/어려운 길 특성 · 손님방 → 다음 아침 합류 (영주 −2). 날짜 있던 ★4 기한 구출 삭제 → ★4 쪽지 · 그 영지 ★4 자리. 아벨 · 니엘 쪽지 끔
- C-124 전투 타격감: 사건 신호 9 · 번쩍 · 밀림 · 히트스톱 · 피해 숫자 · 흔들림 · 마지막 적 슬로모 · 효과음 7 (합성 임시) · 설정 3 (전투 [메뉴] 안, `user://settings.cfg`)
- C-125 영주 카드 10장: 근접 5 (앞줄만) · 원거리 5 · 새 카드 핏빛 안개 · 첫 스킬 카드 매혹 (1일 우두머리 뒤) · 튜토리얼 전투 4 매혹 안내 · 영주 6레벨부터 뒷줄 (핏방울)
- C-126 피의 기억 · 도감: 35% 흡혈 → 기억 · 5번 키 · 도감 5쪽 (서 · 동 카드 10장만) · 완성 보너스 · 지하 감옥 기억 마시기
- C-127 목격자: 👁 → 🔴 (흡혈 · 원거리 · 기억 카드) · 도망 바 6초 · 놓치면 의심 +5 · 보조 장치 4 · 동 · 남에 많음
- C-128 꼭두각시 (예고 기술을 빼앗아 적 편에) · 갈증 게이지 (밤 동안, 최대 = 영주 최대 HP × 2.2) · 6번 키 본모습 8초 · 갈증 공격력 보너스 반 (+10 / +20%)
- C-129 밤의 전리품: 금색 보장 = 강한 몹 · 깊은 거점 첫 밤 · 포위 방어 · 현상수배 · 7승 / 1~3승 금색 절반 / 문지기 밤만 두 번 / 칙령 6번째 칸 = 첫 문지기. 현상수배 보장이 한 번도 안 걸리던 버그 고침

## 바뀐 곳
- 기준 문서: companion-roster.md (3~7장) · day-play.md 7-4 · battle.md (7-1 ~ 7-4 새로) · skill-cards.md · bloodlines.md · enemies.md · dungeon.md · residents.md · rewards.md · cards.md · progression.md · screens.md · controls.md · field-play.md · game-plan.md · CLAUDE.md · C-004 (94~101)
- 코드: scripts/territory/quest_board.gd · quest_screen.gd · scripts/run/run_state.gd · scripts/battle/ (battle_logic · battle_scene · battle_fx 새로 · sfx 새로 · slot_view · encounter_data) · scripts/ui/reward_scene.gd · dusk_scene.gd · autoload/game_state.gd · controls.gd
- 데이터: quests.csv (recruit) · skills.csv (핏빛 안개 · 기억 10 · 본모습 4) · enemies.csv (book · memory) · assets/sfx/ 7개

## 테스트
- 통과: test_battle_logic · test_night_map_logic · test_territory_logic · ui_battle_click · ui_field_click · ui_territory_click · ui_gate_click · smoke_run_ui. 실행 확인 (MCP): 파일마다 에러 없음
- 새 테스트: tests/witness_report.gd (목격자 6초 막기)

## 기획과 다르게 한 것 · 남은 일 · 주의
- **밸런스가 크게 틀어짐 (C-128 뒤)**: balance_night_map 1일 20% · 2일 78% · 3일 96% (목표 60~75%), balance_report 7일 밤 67% → 15%. 원인 = 갈증 보너스 반 (튜토리얼 1일은 영주 혼자) + [자동]이 매혹 (HP 10%)을 자주 씀. 다음에 가장 먼저 맞출 것
- 남은 것: C-116 화면 개편 (🔨) · C-055 남은 칙령 효과 (🔨) · C-004 77~101 검토 (사람)
- 임시: 효과음 합성 · 쪽지 글 가안 (writer) · 본모습 카드 4장 이름 · 수치 · 남 · 북 · 토벌대 기억 카드 없음 · ★5 쪽지 대가 없음
- 헤드리스 테스트에선 히트스톱 · 흔들림 · 소리가 꺼짐 → 사람 확인 필요
