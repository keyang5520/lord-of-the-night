# 2026-12-29 · 묻는 창에서 영지 멈춤 · 집 없이 면접 · 솜씨 묶기 · 도구 쓰는 사람 · 자물쇠 풀림 (C-338 ~ C-342) + C-330 정리

## 한 일
- C-338 묻는 창 (18:00 핑계 창 · 공용 확인 창 · 포탈 창)이 떠 있는 동안 사람 · 말풍선도 멈춤
- C-339 집이 없어도 아침 면접이 옴 (받으면 노숙 · 카드 아래 붉은 줄 · 「잘 곳이 없어 돌아갔습니다」 카드 없앰)
- C-340 영지민 창 「솜씨」 = 같은 솜씨끼리 → 별 순 (솜씨순만 노는 사람도 제 덩어리 안)
- C-341 도구를 쓰는 일꾼 얼굴에 망치 · 「도구 덕에 +n」 · 대장간 창 「쓰는 중 a / b」. 「하루 약 n개」에 솜씨 ★ 속도도 넣음 (사용자 2026-12-29)
- C-342 칸에서 빼면 자물쇠 (`seat_lock`)도 풀림
- 다섯 모두 「구현 끝 · 사용자 확인 뒤 정리」 (확정 파일 남김). 같이 온 패치를 그대로 넣음
- **C-330 정리** (확정 파일 지움): 영지민 ★ 고정만으로 끝. 동료 ★ 고정 · 사연은 재주 갈래만 주기는 안 넣고 `draft/act2-companion-stars.md` 「정할 것」으로
- **C-331 연구 · C-334 비용**은 초안으로 돌림: `draft/research-by-stage.md` · `draft/act1-tight-costs.md` (패치 · 그림도 `draft/`)

## 바뀐 곳
- 기준 문서: systems/day-cycle · screens · residents · territory · logistics · story/act1-tutorial · game-plan · data/buildings.csv · prologue_oath.csv · changes/C-004 · C-308
- 코드: scripts/territory/ people_layer · territory_scene · gate_logic · first_days_ui · evening_flow · resident_manager · resident_book · smithy_work · smithy_screen · building_panel · territory_logic (`daily_yield(b, with_tool, with_star)`) · territory_rules · scripts/run/opening_quest
- 테스트: 새 `ui_resident_sort_click` · 고친 `test_people_c308` · `test_town_hunters` · `ui_new_story_click` · `ui_territory_click`

## 테스트 (Godot 4.8)
- 통과: `test_people_c308` · `test_town_work` · `test_town_growth` · `ui_c308_click` · `ui_lie_click` · `ui_resident_sort_click` · 새 검사 모두 (고치기 전 실패 → 뒤 통과) · 화면 없이 켜기 에러 없음
- 고치기 전에도 같은 줄에서 실패 (그대로 둠): `ui_new_story_click` · `ui_territory_click` · `ui_people_click` · `ui_smithy_click` · `ui_gate_click` · `test_town_hunters` 2 · `test_town_people` 3 · `test_town_homes` 2 · `test_day_scenes` 1 · `test_oath_story` (458줄 오류)
- 비교 안 함: `test_town_gold` 실패 2 (상점 연구 · 상인 오는 날). 결과 줄이 안 잡힘: `test_save_migrate`
- 안 돌림: 나머지 테스트 · Godot MCP `run_project` (이 세션에 없음) · 밸런스

## 기획과 다르게 한 것 · 남은 일 · 주의
- **화면은 사람이 아직 안 봄**: C-338 ~ C-342 (망치 · 「쓰는 중」 · 면접 카드 붉은 줄은 화면 테스트가 앞에서 멈춰 못 봄) + 지난 병합의 포탈 · 밤 마을 · [의뢰] 탭 · 건물 레벨 그림 · 피 뽑기 컷신
- 「하루 약 n개」: 솜씨 ★ · 도구는 건물 창에만. 납품 계약 수량 · 징세 예상은 둘 다 뺀 값 그대로. 낮 사건 「일 내기」 배율은 안 넣음
- 옛 저장에서 이미 잘못 잠긴 채 일하는 사람은 「🔒 숫자」를 한 번 눌러 풀어야 함 (C-342)
- 숨긴 건물 「장인의 공방」 설명 글은 csv와 `.tres`를 손으로 같이 고침 (변환기 안 돌림)
- `CLAUDE.md` 테스트 목록에 없는 파일이 남아 있음 (`test_territory_logic.gd` 등) · C-205 지도 능력 한 줄도 그대로
- 화면 테스트 여럿이 앞부분에서 멈춰 뒤 검사가 못 돎 → 따로 고칠 일
