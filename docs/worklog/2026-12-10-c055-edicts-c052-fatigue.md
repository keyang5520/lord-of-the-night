# 2026-12-10 · C-055 칙령 40장 · 밤의 전리품 (진행 중) · C-052 피로 4단계 · 도로 걷기

## 한 일
- C-055 (🔨): 칙령 40장 (태그 피 · 번영 · 그림자 · 군림 × 10, ☀ · ☾ · ☀☾, 성장 4 · 대가 4 · 복사 1) · 태그 2 · 4 · 6장 보너스 · 밤의 전리품 3장 (칙령 · 포고 4 · 칙령 다듬기) · 서랍 4 → 6 (피 100 · 150) · 불태우기 피 +10 · 같은 칙령 「+」 ×1.5 · 거울 칙령 · 해 질 녘 칙령 바꾸기. 칙령 상태는 `EdictSet` 하나를 런 · 영지가 나눠 씀.
- C-052 (🔨): ⑦ 피로 4단계 (출정 0 · 전투 +5 · 감독 +15 · 숙소 −60, 공격 −10/−20%, 영지민 90/70%, 80↑ 출정 불가) · ② 도로 걷기 ×1.5 (돌길 장려 ×1.75). 「도로에 이어진 칸에만 건설」은 코드 · 새 게임 영주 집 둘레 도로까지 있고 **꺼 둠**.
- C-047: ⑤ 충성도 표시 끔. 남은 무기 · 스킬 목록은 C-056이 맡음 (C-056 끝낼 때 같이 지움).

## 바뀐 곳
- 기준 문서: systems/cards.md · card-list.md (40장) · rewards.md · screens.md · companions.md · field.md · field-play.md · residents.md · territory.md · game-plan.md · roadmap.md · data/cards.csv · CLAUDE.md 한 줄
- 코드: scripts/cards/ (card_data · edict_set 새로), run_state (전리품 · 서랍 · 칙령 능력치 · 피로), battle_logic (칙령 효과), night_map_logic, territory_logic · resident_book · logistics (칙령 · 피로 · 도로), reward_scene · dusk_scene, tools/csv_to_tres

## 테스트
- 통과: test_battle_logic · test_territory_logic · test_night_map_logic · test_field_logic · ui_territory_click · ui_guide_click · ui_gate_click · ui_portal_click · ui_field_click · ui_hunters_click · smoke_run_ui · MCP 실행 에러 없음 (경고만)
- 깨짐: ui_battle_click 「오른쪽 클릭 → 집중 공격」 — 커밋된 코드에서도 똑같이 실패 (이번 변경과 무관, 따로 볼 것)

## 기획과 다르게 한 것 · 남은 일 · 주의
- 임시 값 C-004 31 · 32. 서랍 넓히기는 해 질 녘 화면 「서재」 버튼 (서재 화면이 생기면 옮김). 동료 피로는 시간 대신 하루 끝에 한 번.
- 다음: `build_needs_road` 켜기 (기존 영지 테스트 · ui_territory_click을 도로 옆 건설로 고친 뒤) → C-052 ① ③ ④ (일 = 건물 칸 · 채집소 · 목수 작업장, 사용자: 지금 구조 그대로) → ⑤ ⑥.
- C-055 남은 것: 설계도 · 찾아온 사람 (C-054 뒤) · 장신구 (C-056 뒤) · `card-list.md` 「구현 전」 효과.
