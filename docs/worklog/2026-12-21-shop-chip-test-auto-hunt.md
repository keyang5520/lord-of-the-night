# 2026-12-21 · 상점 마을 칩 · 먹거리 시작 건물 · ▶▶▶ 없앰 · 테스트 자동 사냥 F9 (C-177)

## 한 일
- C-177 상점: 짓기 목록 「마을」 칩 맨 앞 (설계도 전엔 숨김), [좋다] → 「● 새로」 + 사건 기록
- 새 게임 먹거리는 식당 · 농장만. 낚시터 · 채집꾼 오두막 · 사냥막은 영지민 8명, 훈제막은 먹거리 칩에서 뺌
- ▶▶▶ 5배속(다음 사건까지) 없앰. 1·2·3배 · 일시정지 · [새벽까지 ▶▶]는 그대로
- F9 테스트 자동 사냥 (에디터 실행만): 전투 [자동] 강제 + 3배속, 밤 지도는 가까운 보통 전투 핀을 돌다 HP 30% · 시간 · 핀 없음이면 귀환

## 바뀐 곳
- 기준 문서: game-plan.md · systems/buildings · merchant · day-cycle · screens · controls · story/act1-tutorial, data/buildings.csv
- 코드: scripts/territory/ (territory_tabs · territory_scene · territory_hud · build_unlocks · shop_logic · territory_rules), autoload/ (controls · game_state), scripts/battle/battle_scene.gd, scripts/field/night_map_scene.gd, scripts/ui/first_guide.gd

## 테스트
- Godot 4.7.2로 돌림, 실패 0: test_territory_logic · test_night_map_logic · test_battle_logic · test_test_preset · ui_field · ui_battle · ui_guide · ui_auto_hunt (새로)
- ui_territory_click은 여전히 가끔 1~2개 실패 (내보내기 · 안내 줄, C-177과 무관). 상점 · 칩 검사는 매번 통과
- MCP run_project: 에러 없음. 밸런스 안 봄

## 기획과 다르게 한 것 · 남은 일 · 주의
- 임시 값: C-004 143. 자동 사냥이 위험 핀도 골라서 1일 파티가 「광물 짐승」에서 질 수 있음 → 건너뛸지 기획에서 정할 것
- `battle.md`의 「▶▶▶ 3배」 · 「0.25배속」은 전투 속도라 남김 (없어지는 말 검색에 걸림)
- 건물 PNG · `.claude/agents` · `opening_cutscene.gd` 로컬 변경은 커밋하지 않음
