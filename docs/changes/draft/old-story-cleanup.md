# 소스 정리: 다음에 할 것

## 끝난 것 (2026-12-28)
- 옛 이야기 갈림길 (`oath_story` · `realm_money`), 옛 서장 · 메인 단계표, 옛 감찰 갈래, 이웃 영지 분노 (사신 · 공물 · 순찰대 · 되찾기 · 영향력), 1일 밤 시험판, 옛 저장 변환을 지움. 옛 이야기 저장은 타이틀에 한 줄로 알리고 안 엶
- `run_state.gd`에서 나눔 (저마다 `to_dict` · `load_dict`): `baron_front.gd` (남작 깃발 · 포위) · `night_defense.gd` (방어전 · 선발대 · 반격) · `rescue_log.gd` (구출 · 서약 · 이야기 날짜) · `spoils.gd` (귀환 보상 · 칙령) · `gear_rack.gd` (장비 · 전용 아이템) · `lord_training.gd` (스킬)
- `territory_scene.gd`에서 `grid_view.gd` · `people_layer.gd`로 옮김

- 낮 사건 전투 · 지도 능력 (C-205) · 낮 영주 걷기 · 늪과 마녀의 집 · 혈족 · 구울 · 피의 서약 (C-022)의 꺼 둔 코드와 데이터를 지움
- `night_map_logic.gd`에서 나눔: `night_pins.gd` (핀 놓기, `night.pins_maker`) · `night_sites.gd` (자리에서 하는 일, `night.site_work`) · `night_fight.gd` (전투 요청 · 세기 · 정산, `night.fight`)

## 남은 것
1. **무작위 모험가**: 길드 대기 (`hunter_waiting`) · 동료 방향 (`path_choices`) · 특기 (`perks`)는 새 이야기에서 채워지지 않음
2. 뱀파이어 건물 (C-022로 짓기 목록에서 빠진 것)의 효과 코드가 영지 쪽에 조금 남음
3. `territory_scene.gd` (약 5,200줄) · `territory_logic.gd` (약 4,600줄)는 아직 큼
