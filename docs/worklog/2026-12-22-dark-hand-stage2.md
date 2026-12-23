# 2026-12-22 · 어둠 속의 손 단계 1 · 2 + 영주도 맞는다 (C-203 2/6 · C-204)

## 한 일
- C-184 · C-185 정리: 「없어지는 말」 0개 확인 뒤 확정 파일 삭제 (업그레이드 조건 · 영지민 바람 창 없앰, 구현은 dbef123)
- C-203 단계 1 뼈대: `BattleOutcome` 뽑기 · `scripts/battle/dark/` (규칙 · 무대 · 로직 · AI · 화면) · 테스트 메뉴에 새 전투 2판
- C-203 단계 2: 동료 재주 5 · 태도 · 표적 · 아이템 · 제압 · 지닌 피 챙기기 (출발 준비 0 ~ 10) · 쫓겨 돌아옴 · 시작 셋 · 적 빛 역할 · 무대 틀 7 · 칙령 전투 문장 · 스위치 `night` (밤 지도 보통 전투 = 새 전투)
- C-204 (새 확정, 사용자 2026-12-22): 영주 HP 유지 · 불빛 안에서 낚아채면 지닌 피 −2 대신 1.5초 드러나서 맞음 · HP 0 = 쫓겨 돌아옴
- 확보한 사냥터 (사용자 2026-12-22, C-203 8-1): 도착해도 안 싸움 · [사냥한다]만 · 반복 사냥 경험치 50% · 피 · 금화 70% · 안내 셋
- 개발용 「AI 자동전투」 버튼 (옛 전투, 앞 기록 `2026-12-22-ai-finish-button.md`)

## 바뀐 곳
- 기준 문서: battle.md (⚠ 2/6) · field-play.md · field.md · card-list.md · items.md · resources.md · screens.md · buildings.md · game-plan.md
- 코드: scripts/battle/dark/ · battle_outcome.gd · scripts/field/night_map_logic.gd · scripts/run/run_state.gd · scripts/ui/dusk_scene.gd
- 데이터: docs/data/ enemies · items · cards · stages.csv → data/, data/battle/dark_rules.tres

## 테스트
- 통과 (다시 돌림): test_dark_battle_logic · test_dark_lord_ai · test_dark_stage · test_dark_night · ui_dark_battle_click · test_battle_logic · test_night_map_logic · ui_ai_finish_click
- 실패: ui_gate_click 4줄 (단계 1 커밋에서도 같은 줄, 원인 모름) · ui_party_click · ui_research_click · ui_territory_click (이 PC `.godot/imported` 그림 캐시가 비어서, 에디터로 한 번 열면 됨)
- 안 돌림: ui_guide_click · 옛 리포트 셋 · economy_report. 게임 창에서 밤 지도 → 새 전투는 사람 눈으로 못 봄

## 기획과 다르게 한 것 · 남은 일 · 주의
- **밸런스 목표 미달** (`tests/dark_report.gd`): 한 판 평균 43초 (목표 60 ~ 90) · 승률이 전투마다 0% 아니면 100% · 챙긴 피 10이 0보다 −5%p · 2일 밤은 전부 쫓겨 돌아옴 · 「욕심」이 너무 셈 (영주가 거의 안 맞음). 임시 값은 C-004 158 ~ 166번
- 단계 2 제목은 ⬜ 그대로 (밸런스 · 사용자 플레이 확인 뒤 ✅). 재미없으면 `data/battle/rules.tres` `dark_kinds`에서 `night`만 빼면 옛 전투
- 정해야 할 것: 「불사의 관」이 영주 HP 0에도 걸리는지 · 해골 식의 영주 몫 · 「밤의 행군」 (스킬이 늘 찬 채 시작해 효과 없음) · 드러난 영주를 사람 보통 적이 안 침 (보고 굳어서) · 그 밖은 `changes/dark-hand-todo.md` F장
- C-178 ~ C-183은 🔨 그대로 (그림 캐시 때문에 클릭 테스트 확인 보류)
- **번호 바꿈**: 새 전투 확정 파일 C-186 · C-187 → **C-203 · C-204** (원격의 C-186 = 세율 · 급료, C-187 = 상인 시세와 겹쳐서). 커밋 제목 `C-186 (1/6)` · `(2/6)`과 앞선 기록 둘 (`dark-hand-confirm` · `ai-finish-button`)은 옛 번호 그대로. C-004 임시 값 줄도 145 ~ 153 → 158 ~ 166
- **원격 main (C-184 ~ C-202 영지 작업)과 합침**: 충돌 6파일 — 전투 · 밤 지도는 PC 쪽, 영지 쪽은 원격 (사용자 결정). 합친 뒤 통과: 새 전투 5 · test_battle_logic · test_night_map_logic · test_territory_logic · test_test_preset · ui_field_click · ui_ai_finish_click. 나머지 ui_* 는 합친 뒤 안 돌림
- **동료 규칙**: 「이름 있는 다섯만」 확정 (사용자). 원격의 모험가 · 길드 (C-195 · C-199)에 남은 무작위 영입 경로는 C-203 단계 3에서 걷어냄
