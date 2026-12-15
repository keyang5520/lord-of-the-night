# 2026-12-15 · 마법 세계 확장 (C-112) + 영주 그림 (C-111)

## 한 일
- C-111 영주 픽셀 그림 다시 그림 (`lord.png`, `art.py`)
- C-112 마법 세계 확장 (확정 파일 지움, 요지):
  - ① 밤 지도 열리는 날 없앰 (1일부터 다 열림, 🌅 범위가 막음)
  - ② 마법 재료 8 + 가공 2 (「마법」 묶음), 마석 연마소 · 연금 공방, 건물 재료에 마법 재료 (`cost_magic`)
  - ③ 마구간 → 밤 지도 마차 두 칸 (가운데 칸은 그냥 지나감)
  - ④ 포탈 건물 (불안정한 포탈 → 포탈) · 출전 위치 창 ⑱-2 · 밤 [표시] 표석 3개
  - ⑤ 마을 화면 (밤 지도 위에 덮는 작은 지도) · 호감 · 적대 · 점령 · 공물, 드워프 마을
  - ⑥ 늑대인간 부락 · 고블린 땅굴 시장 · 망령 수도원
  - ⑦ 숨은 자리 6 (찾기 전엔 지도에 없음, 찾은 수는 안 보여줌) · 연금 공방 [마석 등불 만들기]

## 바뀐 곳
- 기준 문서: systems/field-play.md (15 · 16장 새로) · buildings.md · resources.md · screens.md (⑱-2 · ⑱-3) · field-map-01~03 · companion-roster.md · items.md · merchant.md · territory.md · controls.md · game-plan.md · C-004 (69~72)
- 코드: scripts/village/ (새로: VillageData · VillageLogic · VillageScreen) · data/villages/*.tres · scripts/field/night_map_logic.gd (마차 · 표석 · 마을 핀 · 숨은 자리) · night_map_scene.gd · run_state.gd (포탈 · 공물) · territory_* (마법 재료 · 등불) · tools/make_frontier.gd (자리 53 + 숨은 6)

## 테스트
- 통과: test_night_map_logic · test_territory_logic · ui_territory_click · ui_field_click · ui_portal_click · ui_village_click (새로) · ui_battle_click · ui_gate_click · smoke_run_ui. 실행 확인: 에러 없음
- 주의: ui_field_click은 다른 Godot 테스트와 동시에 돌리면 타이밍이 어긋나 멈출 수 있음 → 혼자 돌릴 것

## 기획과 다르게 한 것 · 남은 일 · 주의
- 임시 값은 C-004 69~72. 포탈 설계도는 승급하는 순간 · 표석은 순서 있는 목록 · 드워프 의뢰 핀은 장로 회관에서 받을 때만 · 공물은 사냥 나간 밤 다음 새벽만 · 고블린/망령 경비는 지금 있는 적
- 남은 것은 draft/magic-world.md: 룬 새김 · 마을 사냥꾼 고용 · 드워프 무기 강화 · 포로 돌려보내기 위치 · 고블린 적 · writer 글 (마을 · 소문 · 숨은 자리 이름 · 길잡이 그레이)
- 새 class_name을 만든 뒤엔 `--import`를 먼저 돌려야 테스트가 읽힘
