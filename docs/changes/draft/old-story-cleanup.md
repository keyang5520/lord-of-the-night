# 소스 정리: 다음에 할 것

## 끝난 것 (2026-12-28)
- 옛 이야기 갈림길 (`oath_story` · `realm_money`), 옛 서장 · 메인 단계표, 옛 감찰 갈래, 이웃 영지 분노 (사신 · 공물 · 순찰대 · 되찾기 · 영향력), 1일 밤 시험판, 옛 저장 변환을 지움. 옛 이야기 저장은 타이틀에 한 줄로 알리고 안 엶
- `run_state.gd`에서 나눔 (저마다 `to_dict` · `load_dict`): `baron_front.gd` (남작 깃발 · 포위) · `night_defense.gd` (방어전 · 선발대 · 반격) · `rescue_log.gd` (구출 · 서약 · 이야기 날짜) · `spoils.gd` (귀환 보상 · 칙령) · `gear_rack.gd` (장비 · 전용 아이템) · `lord_training.gd` (스킬)
- `territory_scene.gd`에서 `grid_view.gd` · `people_layer.gd`로 옮김

## 남은 것
1. **아무도 안 부르는 낮 전투**: `TerritoryLogic.plan_battle_event` · `start_battle_event`를 테스트만 부름 → `finish_day_battle` · `make_territory_encounter` · 전투 화면의 낮 결과까지 함께 지울지, 낮 사건으로 되살릴지
2. **지도 능력** (C-205, `map_abilities_on = false`): 스위치만 꺼 둠. 되살리지 않으면 `night_map_logic.gd`에서 수백 줄이 빠짐
3. **무작위 모험가**: 길드 대기 (`hunter_waiting`) · 동료 방향 (`path_choices`) · 특기 (`perks`)는 새 이야기에서 채워지지 않음
4. `night_map_logic.gd` (약 5,900줄): 핀 만들기 · 자리 일 · 전투 정산으로 나누기
