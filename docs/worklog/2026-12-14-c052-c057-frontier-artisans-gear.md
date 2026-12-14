# 2026-12-14 · C-057 · C-052 · C-053 · C-054 · C-056 끝 (확정 파일 ⬜ 다 구현)

## 한 일
- C-057 의심 · 통치 · 교단의 진격: 의심 5단계 · 새벽 내역 · 핑계 3선택 · 헌금 · 마녀 재판 · 가짜 뱀파이어 사냥 · 공포/자애의 길 · 하루 전 예고 · 방어 시설 5 · 방어선 · 예비 칸 · 민병 · 앞마당 배경 · 정비 (`hunters-night.md` → `crusade.md`)
- 28일 정리: 강제 교단의 진격 = 28일 제국 토벌대 (25일 · 32일 줄 · 균열 줄 지움)
- C-052 끝: 제련소(광석) · 도구 · 빵집 · 농가 밭 드래그 · 젖은 땅 · 동료 숙소 💤
- C-053 밤의 땅: 지도 한 장 (`frontier.tres`, `tools/make_frontier.py`) · 지대 3 · 안개 · 🌅 범위 · 핀 5묶음 · 특별 핀 · 지도 능력 영지 피 · 초소 장악 → 출전 위치 · 드워프 침투 · 분노 · 보복 · 공물 · 새 적 8 · 보스 2
- C-054: 영지민 경험 · ★ · 숙련 · 후계자 · 장인 7 (감옥 「?」) · 명품 · 설계도 건물 5 · 전리품 📐 · 👤
- C-056: 무기 1 + 장신구 1 (갑옷 없음) · 재질 · 강화 실패 없음 · 장신구 20 · 동료 방향 ① ② · 완성 보너스 · 특기 · 영주 카드 다듬기
- 지운 확정 파일: C-052 · C-053 · C-054 · C-056 · C-057 (C-047은 「없어지는 말」 때문에 남김)

## 바뀐 곳
- 기준 문서: residents · crusade · field-play · field · field-map-01~03 · buildings · enemies · equipment · skill-cards · progression · rewards · screens · game-plan · roadmap · CLAUDE.md
- 코드: secret_logic · hunters_logic · battle_logic (방어 시설 · 장신구 20) · night_map_logic (전면) · run_state · territory_logic · logistics · resident_book · castle_logic · dusk_scene · night_map_scene

## 테스트
- 통과: test_battle_logic · test_territory_logic · test_night_map_logic · ui_field · ui_portal · ui_hunters · ui_gate · ui_territory · ui_guide. 실행 확인 에러 없음
- 깨짐: ui_battle_click 「집중 공격」 1개 (오늘 전부터)

## 기획과 다르게 한 것 · 남은 일 · 주의
- **원격 `c059-no-hauling` 브랜치 (C-059 ~ C-076, 27커밋)와 갈라져 있음 — 합치면 51개 파일 충돌.** 특히 C-059 「운반 없는 생산」 ↔ 오늘 C-052. 어느 쪽 기준인지 먼저 정할 것
- 임의로 정한 것 · 결정 필요한 것: `changes/draft/review-2026-12-14.md` (임시 값은 `C-004` 36~40)
- 남은 구현: C-020 작은 것 · C-047 문서 말 · C-055 칙령 효과 일부 · 루 · 오스릭 유닛
