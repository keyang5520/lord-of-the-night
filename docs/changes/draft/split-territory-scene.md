# 초안 · territory_scene.gd 나누기 (2026-12-10)

> 채팅 기획. 구현하지 않음. 정해지면 이 파일을 고쳐 쓰고, 다 정해지면 「확정」해서 `C-번호`로 자름.
> 기능 변경 없는 코드 정리 (리팩터링). 기획 문서(`systems/` 등)는 바뀌지 않음.

## 정한 것
- 목표: `scripts/territory/territory_scene.gd` 4,729줄(함수 125개) → **약 1,200줄** (변수 · `_ready` · `_process` · 입력 · 이어 붙이는 함수만 남김)
- 방식: 이미 있는 `FirstDaysUi.new(self, _t)` · `TerritoryTabs` · `TerritoryHud`처럼 **화면을 받아 쓰는 RefCounted 도우미**로 떼어냄
- **한 단계 = 커밋 하나, 동작은 그대로**. 기능 작업과 섞지 않음
- 단계마다 테스트: `test_territory_logic` · `ui_territory_click` · `ui_gate_click` · `ui_guide_click` · `ui_portal_click` · `smoke_run_ui`
- **C-047 · C-048 · 밭(`draft/farming.md`) 구현보다 먼저** (셋 다 이 파일을 건드림)

## 정할 것
1. 4단계(낮 흐름)까지 할지, 3단계에서 멈출지
2. 안쪽 클래스가 읽는 비공개 변수(`scene._hover` · `_box_from` · `_mode` 등 약 25종)를 공개 함수로 바꾸는 건 언제 (1단계 바로 / 나중)
3. 다음 차례: `territory_logic.gd`(3,037줄) · `run_state.gd`(1,926줄)도 이어서 나눌지

## 내용

### 지금 파일 구성 (2026-12-10)

| 줄 | 내용 | 크기 |
| --- | --- | --- |
| 1–612 | 변수 · `_ready` · `_process` · 낮 시계 · 툴팁 · 첫날 장면 | 약 610 |
| 613–979 | HUD가 부르는 것 · 지도 입력 · 낮 진행(`_start_day`) | 약 370 |
| 980–1173 | 포탈 → 사냥 맵 · 새벽 보고 | 약 190 |
| 1174–1889 | 표시: 오른쪽 창 · 할 일 · 경고 · 건물 창(일손 · 집 · 대장간) · 장비 · 강화 | 약 715 |
| 1890–3044 | 성 · 영지민 목록/상태창 · 감옥 · 서약 · 장터 · 알현 | 약 1,155 |
| 3045–3342 | 영주 걷기 · 낮 햇빛 · 영지 사건 전투 | 약 300 |
| 3343–4729 | 안쪽 클래스 `GridView`(643) · `Minimap`(115) · `PeopleLayer`(628) | 약 1,390 |

### 1단계 · 안쪽 클래스 3개를 파일로 (약 −1,390줄, 위험 가장 낮음)
- `GridView` → `territory_grid_view.gd` (`class_name TerritoryGridView`)
- `Minimap` → `territory_minimap.gd` (`class_name TerritoryMinimap`)
- `PeopleLayer` → `territory_people_layer.gd` (`class_name TerritoryPeopleLayer`)
- 셋 다 이미 `scene.`으로만 화면에 닿음 → 거의 잘라 붙이기. 비공개 변수 직접 읽기는 일단 그대로

### 2단계 · 오른쪽 창: 영지민 · 성 (약 −1,100줄)
- `resident_panel.gd`: `_residents_view` · `_residents_header` · `_resident_row` · `_resident_view` · 탭 4개(`_resident_work_tab` · 집 · `_resident_mood_tab` · `_resident_people_tab`) · `_pick_row` · `_header_chip`
- `castle_panels.gd`: `_castle_view` · `_prison_view` · `_prisoner_tip` · `_oath_view` · `_market_view` · `_show_audience`

### 3단계 · 건물 선택 창 (약 −500줄)
- `building_panel.gd`: `_refresh_side` · `_hands_section` · `_house_section` · `_smithy_section` · `_search_button` · `_gear_view` · `_workshop_view`
- 밭 · 작물 창이 여기에 붙으므로 **밭 구현 전에**

### 4단계 (고를 것) · 낮 흐름 (약 −600줄)
- `day_flow.gd`: `_start_day` · `_show_portal` · `_show_dawn_report` · `_show_battle_picker` · `_sun_check` · `_walk_lord` · `_lord_walk_to`
- 시계 · `_process`와 많이 엮여 있어 가장 어려움 → 마지막
