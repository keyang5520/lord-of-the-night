# 2026-12-23 · 밝은 종이 창 · 면접 종 · 낮 지도 창 (영지 C-216 ~ C-222) + 원격 C-214 · C-215와 합침

## 한 일
- 낮 영지의 건물 창 · 상점 · 영지민 · 영주 메뉴 · 대화창을 밝은 종이로 (C-216 · C-217, 지하실 · 밤은 달밤의 성채 그대로)
- 왼쪽 위 영주 탭 판 `LordCard` (C-218) · 사건 기록 창은 왼쪽 아래 (C-219)
- 갈림길 면접은 **면접 종** `GateBell`을 눌러 시작, 안 만난 사람은 다음 날도 기다림 (C-220)
- 일지 창 800×570 · 글 13 이상 (C-221)
- **낮 지도 창** `DayMapWindow` (M): 첫 밤 뒤부터, 보기만, 시계 멈춤 (C-222)
- 원격 main의 C-203 6/6 일부 · C-214 밤 지도 그림 · C-215 전투 화면 그림을 합침

## 바뀐 곳
- 기준 문서: screens · residents · day-cycle · day-play · territory · controls · merchant · buildings, game-plan, act1-tutorial, `data/prologue.csv`
- 코드: `scripts/territory/` (새 `gate_bell` · `cellar_light.gdshader`), `scripts/ui/` (새 `day_map_window`, `cozy_theme`), `scripts/field/night_map_scene.gd`

## 테스트 (합친 뒤)
- 통과: `test_night_map_logic` · `test_territory_logic` · `test_test_preset` · `ui_territory_click` · `ui_gate_click` · `ui_guide_click` · `ui_title_click` · `ui_day_map_click` · `ui_field_click` · `ui_land_click` · `ui_pause_click`. 게임을 켜서 에러 없음 (경고만)
- 흔들림: `test_territory_logic`의 「음식이 떨어지면 줄이 풀림」이 한 번 실패, 다시 돌리면 통과 (합치기 전 3ec299b도 통과)
- 안 함: 전투 테스트 · `smoke_run_ui` · 밸런스 리포트 · 사람이 해 보기

## 기획과 다르게 한 것 · 남은 일 · 주의
- **번호 겹침**: 원격이 C-214 · C-215를 먼저 써서, 로컬 C-214 ~ C-220을 **C-216 ~ C-222로 +2** 밀었음 (문서 · 코드 주석). 다음 번호 C-223
- 합칠 때: 낮 지도 창은 밤 지도의 새 그림 (배경 · 어둠 마스크 · 벌린 좌표)을 따름 — `_cam_at()`은 벌린 좌표, 전체 보기는 `_origin()`을 덮어씀. 화면은 사람이 한 번 봐 줄 것
- `guide.tres`: 원격의 「아래 「재료」」 문구 + 로컬의 종 대사를 같이 살림
- `art/source/backup_pre_hires/` · `backup_pre_stardew/`는 여전히 커밋 안 함 (로컬에만)
