# 2026-12-14 · C-099 감독 · 사냥꾼 끝 (밤은 영주 + 사냥꾼, 감독은 감독만)

## 한 일
- C-099 감독 · 사냥꾼 (커밋 ① ~ ⑧ + 정리): 감독 = 낮에 건물 감독만, 사냥꾼 = 밤 사냥만. 둘 다 금색 ★1~5 + 특성.
  밤 파티 = 영주 + 사냥꾼 (사냥 길드 레벨 1~4), 사냥꾼 숙소 · 훈련장 · 부상 치료. ★1~3 = 면접 사냥꾼 지원자 · 길 잃은 사람 · 포로 설득 · 찾아온 사람,
  ★4 = 기한 안 밤 구출 12명 (동료 6 · 이름 있는 사냥꾼 6), ★5 = 15일부터 밤 핀 · 명인 계약서 (감독 21 · 사냥꾼 6). 드워프 호감 · 어둠의 상인 「검은 마차」.
- 지운 확정 파일: `C-099-supervisors-hunters.md` (요지 위와 같음, 지금 규칙은 `systems/companion-roster.md`)
- C-098 1~3일 밤 다시 맞춤: 1일 영주 혼자 72% · 2일 영주 + ★1~2 사냥꾼 70% · 3일 74% (`frontier.tres` tutorial)

## 바뀐 곳
- 기준 문서: systems/companion-roster.md (다시 씀) · companions.md · territory.md · residents.md · buildings.md · field-play.md · battle.md · skill-cards.md · progression.md · merchant.md · rewards.md · dungeon.md · day-play.md · screens.md · story/act1-tutorial.md (⚠) · game-plan.md · CLAUDE.md · C-004 (64~67)
- 데이터: docs/data/hunters.csv · masters.csv (새) · companions.csv · buildings.csv → data/rescues/ · data/buildings/
- 코드: scripts/run/run_state.gd (사냥꾼 · 감독 목록 · 구출 · 호감) · rescue_data.gd · territory/hunters_logic.gd · dark_merchant_logic.gd · shop_screen.gd · gate_logic.gd · field/night_map_logic.gd

## 테스트
- 통과: test_territory_logic · test_night_map_logic · test_battle_logic · ui_territory_click · ui_field_click · ui_portal_click · ui_gate_click · ui_hunters_click · ui_guide_click · ui_battle_click · smoke_run_ui · balance_night_map (65~75%)
- 깨짐 (원래부터): test_field_logic (꺼 둔 걷는 필드) — `Logistics.piled` 없음 (C-059 때부터) · 마녀 가마솥. 파티 부분은 새 규칙으로 고침
- 실행 확인 (MCP): 에러 없음 (경고만)

## 기획과 다르게 한 것 · 남은 일 · 주의
- 임시 값은 C-004 64~67. ★5 효과 중 여러 개는 글만 (효과 없음)
- 수인 · 힐러는 유닛 데이터가 없어 사냥꾼으로 안 나옴 (그레이 · 엘린 · 쇠발톱 · 세실 포함)
- 의뢰 게시판 · 낮 사건 ★3은 그 기능이 없어 빠짐. 남은 정할 것은 `draft/night-hunters.md`
- act1-tutorial.md 2 · 3일 대사는 옛 흐름 (⚠, writer)
