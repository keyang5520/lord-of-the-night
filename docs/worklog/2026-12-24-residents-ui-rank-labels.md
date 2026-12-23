# 2026-12-24 · 영지 화면 다듬기 · 동료 도트 · ♥ 관계 · 여관 기분 · 등급 글자 (C-179 · C-230 ~ C-258)

## 한 일
- 건물에서 일하는 모습 정리 (C-179) · 특별 동료 도트 5명 + 미라벨 (C-230) · 동료 카드 · 동료 탭 큰 창 (C-232 · C-238 · C-245)
- 안내: 컷신 막기 · 고리 딱 맞게 · 장비 칸 바로 열기 (C-231 · C-240 · C-235), 이어하기 = 끝낸 화면 그대로 (C-242)
- 건물 창: 마우스 올림 창 없앰 · 완공해도 안 뜸 · 옮기면 사람은 그 자리 · 설명 글 · 업그레이드 칸 둘로 (C-243 · C-246 · C-244 · C-254 · C-255)
- 나무 · 돌 하나씩 치우기 (C-234) · 철거 반짝이 없앰 (C-250) · 움막 단계 그림 (C-251) · 연구 시간 702시간 (C-252)
- 출정 표시 = 이정표 빛 + 「출정 가능 ›」 (C-253) · 갈림길 이정표와 종 한 줄 (C-247) · 사람 칸 숫자에 동료 (C-248) · 지도에서 동료 상태창 (C-249)
- **♥ 관계 보이기** (C-256): 관리창 ♥ · 칩 「♥ n쌍」 · 상태창 분홍 줄 · 지도 하트, ♥인 둘이 같은 집일 때만 +3, 부부(spouse) 저장
- **여관 기분 −3 · −1 · 0** (C-257), 유지비 못 낸 날도 −는 남음
- **★3 숙련공 · ★4 달인 · ★5 장인** (C-258): 이름 옆 금색 글자 (관리창 · 상태창 · 두 고르는 목록 · 건물 카드), 움막 · 판자집 −5는 품삯 상관없이 ★3~5, 밤에 데려온 장인 ★5 (옛 저장 올림), 손재주는 ★4까지
- 그 밖: 동료 · 영주 탭 얼굴 · 투명해지는 버그 · 칙령 창 끊김 · 사냥 아이콘 (C-233 · C-236 · C-237 · C-239 · C-241)

## 바뀐 곳
- 기준 문서: systems/residents · buildings · screens · territory · research, game-plan, roadmap, `data/buildings.csv`
- 코드: `scripts/territory/` (resident_book · village_life · building_panel · seat_picker · resident_manager · territory_scene · wage_ledger · castle_logic), `scripts/run/run_state.gd`

## 테스트
- 통과: test_territory_logic · ui_territory_click · ui_ledger_click · ui_gate_click · ui_prologue_click · ui_land_click · test_test_preset · ui_guide_click (가끔 한 번 실패, 다시 돌리면 통과). 게임을 켜서 에러 없음
- economy_report: C-257 뒤 금화 장부 「세금만」 판 12일 영지민 28 → 27, C-258 뒤 다시 28. 28일 표는 그대로

## 기획과 다르게 한 것 · 남은 일 · 주의
- 임시 값: C-004 216 ~ 226 (여관 기분 226 · 하트 225 등)
- 고르는 목록 창 폭 240 그대로 (있는 곳 글만 말줄임) — 1152×648에서 이름 · 글자가 안 잘리는지 눈으로 볼 것
- `art/source/backup_pre_hires/` · `backup_pre_stardew/` · `hovel_levels/` · `scenes/battle/battle_select.tscn`은 커밋에 안 넣음 (로컬에만)
- 다음 번호 C-259
