# 소스 정리: 다음에 할 것

## 끝난 것 (2026-12-28)
- 옛 이야기 갈림길 (`oath_story` · `realm_money`), 옛 서장 · 메인 단계표, 옛 감찰 갈래, 이웃 영지 분노 (사신 · 공물 · 순찰대 · 되찾기 · 영향력), 1일 밤 시험판, 옛 저장 변환을 지움. 옛 이야기 저장은 타이틀에 한 줄로 알리고 안 엶
- `run_state.gd`에서 나눔 (저마다 `to_dict` · `load_dict`): `baron_front.gd` (남작 깃발 · 포위) · `night_defense.gd` (방어전 · 선발대 · 반격) · `rescue_log.gd` (구출 · 서약 · 이야기 날짜) · `spoils.gd` (귀환 보상 · 칙령) · `gear_rack.gd` (장비 · 전용 아이템) · `lord_training.gd` (스킬)
- `territory_scene.gd`에서 `grid_view.gd` · `people_layer.gd`로 옮김

- 낮 사건 전투 · 지도 능력 (C-205) · 낮 영주 걷기 · 늪과 마녀의 집 · 혈족 · 구울 · 피의 서약 (C-022)의 꺼 둔 코드와 데이터를 지움
- `night_map_logic.gd`에서 나눔: `night_pins.gd` (핀 놓기, `night.pins_maker`) · `night_sites.gd` (자리에서 하는 일, `night.site_work`) · `night_fight.gd` (전투 요청 · 세기 · 정산, `night.fight`)

- 꺼 둔 무작위 사건 창 (저울 사건 · 의심 구간 사건 · 의심 사건 · 알현 청원), 1~7일 감찰 세금, 동료 레벨업 방향 · 특기, 옛 저장 변환 (C-294 앞), 칙령 「세바스의 입담」을 지움
- `territory_logic.gd`에서 나눔 (`Cls.f(t, …)`): `territory_save` · `work_report` · `building_levels` · `clear_work` · `smithy_work` · `evening_visits` · `foremen`
- `territory_scene.gd`에서 나눔 (`Cls.f(scene, …)`): `town_windows` · `evening_flow` · `opening_flow` · `hud_builder` · `resident_side` · `work_side` · `todo_side` · `portal_side` · `prison_side`
- 긴 대사 표는 `data/text/<스크립트>.json` (`GameText`). 다른 객체의 비공개 이름 · 타입 모르는 접근은 `tests/test_typed_access.gd`가 막음

## 남은 것
1. 동료 대기 (`hunter_waiting`): 이름 있는 동료만 오는 지금은 길드가 안 차서 쓰일 일이 드묾
2. 큰 파일: `dark_battle_logic.gd` (약 3,300줄) · `run_state.gd` · `night_map_scene.gd` (약 3,100줄)
3. 화면 클릭 테스트 `ui_territory_click.gd` (3,500줄)는 옛 256 지도와 옛 규칙 기준. 화면마다 작은 파일로 다시 쓸 것
4. `home_256.tres` · `home_walled.tres`는 그 테스트만 씀
