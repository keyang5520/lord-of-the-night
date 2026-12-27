# 2026-12-28 · 자동 플레이 점검 4회차 (1 ~ 4일): 대장간 자재 채우기 · 메인 1장 구출 날짜 · 처음 가는 길 안내 · 굶주림 글 · 노는 사람 0명 안내

## 한 일
- **대장간 벽돌 막힘**: 첫 전리품 보상 (판자 10 · 벽돌 15)이 대장간 값과 딱 같아, 연구에 벽돌을 하나만 써도 서장 「이빨을 벼릴 곳」 (`p_smithy`)에서 멈췄음. 낮에 그 단계 차례인데 대장간을 아직 안 놓았으면 모자란 판자 · 벽돌을 대장간 값 (`build_cost("smithy")`)까지 **한 번만** 채움 (상한까지 · 금화는 안 채움 · `notes.smithy_stock`, 기록 줄 「세바스: 대장간 자재는 따로 챙겨 두었습니다.」)
- **메인 1장 구출 날짜**: 단계표가 옛 날짜 (3 · 4 · 5일)라 1일에 구한 브란이 3일 밤에 「★ 완료 (금화 +15)」로 나왔음. 서장 동안 끝낸 구출 단계는 줄 · 금화 없이 `main_done` 에만 적음 (서장에서 못 구했으면 1장의 남은 일 → 금화 15 그대로). `from` 3 · 4 · 5 → 1 · 3 · 4 (C-320 구출 날). 메인 단계 금화 합 180 → 많아야 165
- **밤 지도 「처음 가는 길」**: 가 본 길이 없는 먼 자리 (3일 밤 목표 카스 = 동 4칸)에 「처음 가는 길 — 빛나는 옆 칸부터 한 칸씩 (4칸 · 2시간)」 + 먼저 누를 옆 칸에 작은 금색 고리. 마우스 글 · 살펴보기 글 · 기록 줄 · 버튼 글을 같은 말로. 자동 이동 규칙 (가 본 자리만, C-174)은 그대로
- **굶주림 글**: 새벽 소식 · 출정 준비 글이 늘 「−15%」이던 것을 실제 단계 값 (15 · 30 · 45)으로 (글만). `hunger_pct` · `next_hunger_pct`, 안 쓰는 `lord_hunger_hp_pct` 지움. 사냥을 꺼 둔 판은 두 글이 안 나옴
- **노는 사람 0명 안내**: 「뿌릴 땅」 · 「송곳니 목걸이」 낮 ★ 줄 끝에, 그 건물 칸이 비었고 노는 영지민이 0명일 때만 「 (노는 사람이 없으면 벌목장에서 빼기)」 (글만, 끝 조건 그대로)

## 바뀐 곳
- 기준 문서: story/act1-tutorial.md · story/act1.md (3장 단계표) · systems/rewards.md · systems/field-play.md · systems/screens.md · game-plan.md (이동 수단 줄)
- 초안: changes/draft/auto-playtest-loop.md (「정한 것」 r4 5줄 · 「정할 것」 1줄). C-004 는 새 수치가 없어 안 고침
- 코드: scripts/run/opening_quest.gd (`_stock_smithy` · `_no_hand`) · scripts/run/quest_log.gd (`_update_oath_main`) · scripts/field/night_map_logic.gd (`first_way` · `_auto_search` fog) · night_map_scene.gd · scripts/territory/territory_logic.gd · territory_rules.gd · territory_scene.gd · scripts/ui/dusk_scene.gd
- 데이터: docs/data/main_quest_oath.csv → data/story/main_quest_oath.tres
- 테스트: tests/test_main_quest_oath.gd · test_oath_story.gd · test_night_map_logic.gd · test_territory_logic.gd

## 테스트
- tests/test_*.gd 32개 (test_field_logic 빼고): 32개 모두 통과 (지난 기록의 test_main_quest_oath 11개 실패가 이번에 풀림)
- 깨짐: `ui_rescue_night_click` 「영지 새벽: 바로 결산 창」 (이번 수정을 빼도 똑같이 실패 · 안 고침). 다른 `ui_*.gd` 는 이 푸시에서 안 돌림
- 안 돌림: 실행 확인 (Godot MCP 연결 안 됨) → 금색 고리 · 굶주림 글 · ★ 줄 덧말은 눈으로 못 봄

## 기획과 다르게 한 것 · 남은 일 · 주의
- 브랜치 main. 되돌린 수정 없음. `*.import` 1,400여 개는 이 푸시에도 안 넣음
- 대장간: 금화 20 이 모자라면 여전히 막힘. 일부러 벽돌을 다 쓰고 오면 최대 판자 10 · 벽돌 15 를 한 번 공짜로 받음
- `tools/csv_to_tres.gd` 를 돌리면 `data/skills/` 여섯 파일에서 uid 줄만 빠짐 (이번엔 `git checkout` 으로 되돌려 둠)
- 구현 전 확정 파일 `changes/C-321-main-quest-lamp.md` · `C-321-main-quest-oath.csv` 의 표는 옛 날짜 (3 · 4 · 5일) 그대로
- **정할 것 (초안에 있음)**: 서장에서 구한 브란 몫의 금화 15를 없앤 채 둘지 · 5일 밤 ★이 「오늘 밤 할 일은 끝났다」로 시작하는 것
