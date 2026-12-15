# 2026-12-15 · 영지 UI 정리 (C-100~C-108) · 범위 효과 빼기 (C-109) · 쌓기 줄 (C-102) · 밤 지도 칸마다 핀 (C-110)

## 한 일
- C-100 · C-101 · C-103 ~ C-108 (커밋 a3f9fce): 영지 UI 정리 묶음. C-107 영지민 관리창 (`ResidentManager`, 가운데 창 · 머리줄 정렬 · 거르기 · 여러 명 고르기 · 상세) · C-108 숙소 거리 효과 · 버튼 없앰 · 떠돌이 집 배정 수정
- C-109 범위 효과 빼기: 식당 · 광장 · 교수대 · 우물 · 장식 반경 기분 · 효율 · 헌혈 효과와 범위 표시 (시계 아래 버튼 · 건설 창 「범위 보기」 · 반경 원) 없앰. 장식 3종 · 피의 분수는 꾸미기 (효과 없음), 혈액 회복은 모두 +10, 늑대인간 사냥막 기분 없음. 영주의 동상 (+8)은 그대로
- C-102 아이콘 줄 위 쌓기 줄: 「가장 급한 일」 알약 1층 → 안내 한 줄 2층 → 그 밖 (`dock_extras`), 안 겹침 · 카드 창이 열리면 그 위로 · 3줄까지
- C-110 밤 지도 칸마다 핀: 열린 칸 전부에 핀 (전투 40 · 글 이벤트 25 · 채집 25 · 보물 10, 같은 묶음 3칸까지, 보름 전투 −10 · 그믐 보물 · 채집 +15), 글 이벤트 · 채집 [지나간다], 빈 칸 작은 일 (작은 채집 · 혼잣말 · 흔적 · 기습, 1~3일 기습 없음)

## 바뀐 곳
- 기준 문서: systems/field-play.md · field.md · rewards.md · day-cycle.md · territory.md · buildings.md · residents.md · screens.md · economy.md (⚠) · game-plan.md · changes/C-004 (66 → 68) · C-020 (C-107 · C-109 줄)
- 코드: scripts/field/night_map_logic.gd (`_fill_open_sites` · `small_event`) · field_rules.gd · data/field/night_chatter.json (새) · scripts/territory/territory_scene.gd (`_layout_dock_stack`) · territory_tabs.gd · resident_manager.gd (새) · resident_book.gd · territory_logic.gd · territory_rules.gd · data/buildings/*.tres 9개 (csv_to_tres)

## 테스트
- 통과: test_night_map_logic · test_territory_logic · test_battle_logic · ui_territory_click · ui_field_click · ui_battle_click · ui_portal_click · ui_gate_click · ui_guide_click · ui_hunters_click · smoke_run_ui · balance_night_map (1~3일 71~73%)
- 실행 확인 (run_project): 에러 없음, 원래 있던 경고만
- test_territory_logic 「분수대 장식 칩」 검사가 C-104부터 깨져 있었음 (커밋 a3f9fce 메시지의 「통과」는 틀림) → C-109에서 칩 id로 찾게 고침

## 기획과 다르게 한 것 · 남은 일 · 주의
- C-110: 감독 리라 「다음 밤 사냥 핀 +1」 → 전투 비율 +10%p. 작은 채집 동 「곡식」 = 음식, 북 「철광석」 = 강철. 채울 종류가 없는 칸 (보스 · 드워프 장소 자리)은 비움. 혼잣말 영주 HP 줄은 아직 없음
- C-110 숫자 (어림, 무작위로 걷기): 4~20일 한 밤 6~8칸 · 전투 3.4~4.4번, 30밤 중 3~6밤 새벽 넘김 (도착 전투 30분을 「갈 수 있나」가 안 셈, 원래 규칙). 글 이벤트 5개뿐이라 전투가 약 48%
- 남은 일: `draft/night-map-every-spot.md` 정할 것 (economy 밤 수입 다시 계산 · 혼잣말 글 writer · 글 이벤트 늘리기)
- C-102 「그 밖」 자리는 지금 비어 있음 (예비 현장 · 비용 줄은 이미 안내 한 줄 · 지도 위)
- 남은 ⬜ 확정 파일 없음. draft/ 초안 (기획 채팅 몫)은 night-map-every-spot.md만 커밋에 넣음
