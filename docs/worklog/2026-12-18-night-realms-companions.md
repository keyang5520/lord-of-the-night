# 2026-12-18 · 밤의 땅 이웃 영지 4곳 · 강한 몹/결전 · 동료 구성 · 동료 성장

## 한 일
- C-117 밤 지도 다시 짜기: 이웃 영지 4곳 (서 늑대인간 · 동 남작 · 남 망령 수도원 · 북 드워프), 381자리 · 길 392, 포탈 거점 16 (마을 일을 풀어 엶 → 출전 위치 · 밤 끝), 자리 종류별 핀 비율, 잔가지 끝 보상, M 확대 3단계
- C-118 밤 시간: 한 칸 30분 · 지나온 길 15분 ([귀환] · 🌅 범위도), 달 주기 (보름 · 그믐) 삭제, 낮 1초 = 1.5분 · 빨리 감기 5배속, 새 능력 사냥 연쇄 · 박쥐 정찰 · 그림자 걸음 · 피의 귀환, 털기 위험
- C-119 강한 몹 8 · 핵심부 4가 늘 지도에 (흔적 3 → 문지기 · 문지기 → 핵심부), 영지 분노 4 (30 순찰대 · 60 포위 · 사신 · 100 반격 방어전), 핵심부 결전 3연전 → 엔딩 화면 (`scenes/ui/ending.tscn`), 교단의 진격 Lv14 (못 막으면 「들킨 영주」), 날짜 끝 없음 (28일 제한 삭제)
- C-120 튜토리얼 3일: 흔적 셋 (잿빛 털 · 도적의 말 · 발자국) → 3일 밤 잿빛 송곳니. 강한 몹에게 져도 물러남 (게임 오버 아님)
- C-121 동료 구성: 밤 = 「동료」 · 낮 = 「감독관」, 사냥 길드 1~3명 · 숙소 침대 2 · 4 (차면 내보내기 창), 수인 · 힐러 유닛, 2일 첫 동료 ★2 전사/궁수 고르기, 동료 특성 12개 효과
- C-122 동료 성장: 1막 최대 8레벨, 2·6 고유 강화 · 3·5·7 방향 · 4 칸 +1 · 8 특기, 합류 레벨 = 영주 −2 (지나간 고르기 + [사연대로 정하기]), 훈련장 → 대련장 (지난밤 영주 경험의 60%, 영주 −1까지)
- 성능: 안개 계산을 한 번에 (한 칸 이동 0.7초 → 0.07초), 밤 지도 테스트 2분 16초 → 1분 20초

## 바뀐 곳
- 기준 문서: systems/field-play.md · field.md · field-map-01~03 · day-cycle.md · enemies.md · crusade.md · rivals.md (다시 씀) · companion-roster.md · companions.md · progression.md · skill-cards.md · buildings.md · screens.md · economy.md (⚠) · story/act1.md · act1-tutorial.md · game-plan.md · roadmap.md · CLAUDE.md · C-004 (77~93)
- 코드: scripts/field/night_map_logic.gd (크게) · night_map_scene.gd · night_map_data.gd · run/run_state.gd · run/ending_text.gd (새) · ui/ending_scene.gd (새) · territory/hunters_logic.gd · gate_logic.gd · battle/battle_logic.gd · battle_scene.gd · tools/make_frontier.gd
- 데이터: docs/data/night_sites.csv · night_roads.csv (새, 지도 원본) · enemies.csv (강한 몹 9종 새로) · units.csv · skills.csv · buildings.csv → data/ 다시 만듦

## 테스트
- 통과: test_night_map_logic · test_territory_logic · test_battle_logic · ui_field_click · ui_territory_click · ui_gate_click · ui_portal_click · ui_hunters_click · ui_village_click · ui_ending_click (새) · smoke_run_ui. 실행 확인 (MCP): 에러 없음 (경고만)
- 안 돌림: ui_guide_click · ui_battle_click (오래 걸림), balance_report · economy_report

## 기획과 다르게 한 것 · 남은 일 · 주의
- **다른 세션의 C-115 · C-116 (원격 `b2adead` · `05a26f2`)과 합침** (사용자: 능력은 C-118대로). C-115 (동료 동그라미 늘 보이기 · 철거 안내 글 빼기)는 그대로 옮김 (탭 이름만 「동료 0」 · 「감독관 0」). C-116의 능력 삭제 · 칙령 글 (박쥐 떼 이동 −15% 등)은 버리고 C-118을 따름. **C-116의 밤 지도 화면 개편은 빠짐** — 옛 지도 기준으로 `night_map_scene.gd`를 다시 쓴 것이라 지금 화면과 합칠 수 없었음 → `docs/changes/README.md` C-116 줄 🔨 (커밋 `05a26f2`의 화면 부분을 지금 화면에 다시 얹을 것). 같은 날짜의 `2026-12-18-c115-c116-night-map-clean.md` 기록 중 능력 삭제 · 칙령 줄은 지금 코드와 다름
- **다음 할 일**: `docs/changes/README.md` 목록 위에서부터 — C-123 (영입 쪽지) → C-124 ~ C-129. C-055는 🔨 그대로
- **튜토리얼 밸런스 다시 맞출 것** (`draft/boss-sites-act1-finale.md` 39번): C-121 뒤 버틴 비율 1일 72% · 2일 94% · 3일 99% (목표 60~75%). `tests/balance_night_map.gd` → `tools/make_frontier.gd` TUTORIAL · STRONG["w_t5"] · enemies.csv ash_fang
- 재지 않은 목표값: 한 밤 전투 5~6 · 1막 약 12일 · 교단 승률 5% · 다른 경계 강적 셋 (Lv4 · HP 950~1300은 너무 셀 수 있음). economy.md는 ⚠ (다시 계산)
- 임시 값은 C-004 77~93, 물어볼 것은 `draft/boss-sites-act1-finale.md` 6~39 · `draft/companion-quests.md` 「정할 것」 3~14
- 잿빛 송곳니는 크게 약해짐 (HP 1050 → 220 · 공 13 · 혼자 · Lv2). 새 적 9종 수치 · 기술은 임시 (남작 · 수도원장 이름 가안)
- 옛 저장은 밤 지도 기록이 지워짐 (새 게임 권장). 2일 첫 동료는 사냥꾼 숙소가 있어야 받음
- C-122 남은 것: [사연대로 정하기] 버튼 (`reward_scene.gd` StoryPick) 화면 테스트 없음 · 감독관 합류 레벨이 실제로 쓰이는지 확인 안 함 · 방향 3번 vs 배운 칸 2 (7레벨에 하나 잊음 — 의도 확인)
- 꺼 둔 걷는 필드 코드 (field_logic · field_scene · test_field_logic)에 옛 능력 이름이 남아 있음 — 지워도 되는지 물어볼 것
- Godot 콘솔 테스트는 여러 개를 동시에 띄워 병렬로 돌리면 빠름 (각 1~2분)
