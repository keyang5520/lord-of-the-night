# C-019 · 낮 영주 걷기 꺼 둠 (2026-12-06)

- 상태: ✅ 완료 (2026-12-06)
- 왜: 낮은 **경영 시뮬레이션 위주**로 간다. 영주가 직접 움직이는 콘텐츠는 밤으로 옮기거나, 나중에 특별히 필요한 이벤트 때만 쓴다. 다시 넣을 때 새로 정할 예정이라 지금은 **지우지 않고 주석 처리**.
- 영향 문서: `systems/territory.md` 10 · 11장 · `systems/day-play.md` 11장 · `systems/day-events.md` 6장 · `systems/controls.md` · `systems/screens.md` ⑧ · `systems/buildings.md` (검은 장막탑) · `systems/field.md` 1장

## 바뀌는 규칙 (전 → 후)

| | 전 (C-017 · C-018) | 후 |
| --- | --- | --- |
| 영지의 영주 | 지도 위 영주, WASD · 땅 오른쪽 클릭으로 걸음, 카메라가 따라감 | **안 보임 · 안 걸음**. 카메라 자유 이동 |
| WASD · 화살표 | 영주 이동 | **카메라 이동** (C-017 전으로) |
| Home | 영주에게 | **성으로** (C-017 전으로) |
| 낮 햇빛 피해 | 그늘 밖 10분마다 HP −10% | 없음 |
| 검은 장막탑 | 짓기 목록 「특수」, 첫 채 무료 | **짓기 목록에서 빠짐** (데이터는 그대로) |
| 영지 사건 전투 | 하루 최대 1번, "!"까지 걸어가 전투 | **생기지 않음** |
| 마녀의 집 | 3일부터 걸어가서 마녀 창 | **안 보임 · 못 들어감**. 보라 늪 지형은 그대로 |

## 한 일

- [x] `scripts/territory/territory_scene.gd`: 영주 걷기 · 햇빛 · 카메라 추적 호출, E 조사(마녀 · 사건), 오른쪽 클릭 걷기, 영주 · 장막 그늘 · 마녀 집 그리기, 미니맵 점, 장막탑 안내 대사를 주석 처리. WASD 카메라 · Home = 성으로 되돌림
- [x] `scripts/territory/territory_logic.gd`: `plan_battle_event` 호출 · 3일 늪 열림 안내 주석 처리, `buildable_list`에서 `veil_tower` 빼기
- [x] 테스트: C-017 · C-018 묶음 주석 처리, 1단계 건물 15 → 14, WASD 카메라 확인 추가
- [x] 기준 문서에 "⏸ 꺼 둠" 표시

## 구현 메모

- 다시 켤 때: 코드에서 `C-019`로 검색해 주석 해제 (`territory_scene.gd`의 `WITCH_OFF`는 `false`로, `buildable_list`의 `veil_tower` 두 줄은 지우기, `_minimap`의 `if false and ev.x >= 0`도 되돌리기).
- 함수(`_walk_lord` · `_sun_check` · `_show_battle_picker` · `_open_witch` 등)와 로직(`sun_step` · `start_battle_event` · `WitchLogic`) · 저장 칸(`lord_cell` · `battle_event`)은 남겨 둠. 전투 화면의 `GameState.territory_battle` 경로도 그대로 (안 불림).
- 굶주린 구울의 「날뛰기」는 전투 사건으로 이어지지 않음 → 지금은 표시만. 낮 콘텐츠를 다시 정할 때 같이 봄.
- 밤 필드 쪽 마녀 의뢰 한 줄은 의뢰를 받을 길이 없어 저절로 안 보임.

## 확인

- 새 게임 → 영지: 영주가 없고, WASD로 카메라가 움직이고, Home이 성으로 돌아감
- 짓기 「특수」에 검은 장막탑이 없음
- 3일이 지나도 보라 늪에 마녀의 집 · 안내가 없고, 낮에 "!" 전투 사건이 안 뜸
