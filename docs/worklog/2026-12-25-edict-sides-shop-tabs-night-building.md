# 2026-12-25 · 칙령 전투 칸 · 영지 칸, 대장간 창, 대련, 상점 탭, 밤 공사 (C-270 ~ C-305)

## 한 일
- **C-270 ~ C-276**: 안내 고리 · 지하실 연출 · 대장간 게이지 · 이름 있는 감독관 도트 · 동료 카드 창 · 일하는 사람 누르기
- **C-277 ~ C-281**: 게시판 영입은 감독관만 · 대장간 전용 창과 주인 · 대장간 연구 3칸 · 출정 때 두 명으로 보이던 동료
- **C-282 ~ C-286**: 앉은 사람 바꾸기 · 성 이웃 의심 없앰 · 3 ~ 7일 경험치 2배 · 서장 농장 단계 · 연구 칸 그림
- **C-287 ~ C-290**: 집 사는 사람 바꾸기 · 출정 동료 모습 · 「테스트 영지 · 9일 아침」 · 동료와 감독관이 영지에서 움직임
- **C-291 ①②**: 영지 이름 한글 입력, 글자 치는 동안 화면 이동 멈춤 (③ Godot 4.7.1은 남음)
- **C-292 ~ C-296**: 못 구한 동료는 스스로 안 옴 · ★1~3 감독관 도트 · 대련 모습 (대련장 8×6) · 칙령 제단 그림 · 면접 나중에 정하기 (24시간)
- **C-297**: 칙령을 전투 칸 3 + 영지 칸 3으로. 효과가 비어 있던 칙령과 태그 보너스를 채움. C-055 (칙령 40장)도 같이 끝남
- **C-298 ~ C-302**: 상점 탭 셋 · 감독관 머리 위 눈 없앰 · 바꾸기 목록 「지금」 줄 솜씨 별 · 집 목록 ♥ · 밤에도 이어지는 공사
- **C-303 ~ C-305**: 판자 · 벽돌 「채울 수」 30 · 지을 수 있는 건물 먼저 · 나무 울타리 · 빗물통 · 마력 발전소 숨김

## 바뀐 곳
- 기준 문서: systems/ cards · card-list · screens · buildings · territory · residents · crusade 등, game-plan, CLAUDE.md
- 코드: `scripts/cards/edict_set.gd` (battle · home) · `scripts/run/run_state.gd` · `scripts/territory/` · `scripts/ui/edict_panel.gd` · `reward_scene.gd`
- 그림: `assets/ui/altar/` · `foreman_*` · `training_yard`. 만드는 곳 `tools/building_art/altar_art.py`

## 테스트
- 마지막 코드로 통과: 로직 (battle · territory · night_map · dark_battle · dark_night · test_preset · exclusive_items) · 화면 (territory · new_story · guide · land · people · field · hunters · save · dark_battle · prologue) · smoke_run_ui. 실행 에러 · 경고 0
- ui_new_story_click은 `--headless` 없이 돌릴 것 (붙이면 시간 초과)
- 전부터 깨짐: ui_oath_click 2 · ui_rescue_night_click 4. ui_guide_click은 「09:00 뒤 연출 시작」이 가끔 깨짐 (낮 사건 창이 떠 있을 때)

## 남은 일 · 주의
- **밸런스 안 잼**: 밤에 걸리는 칙령이 최대 3장으로 줄어 더 어려워졌을 것
- C-291 ③: Godot 4.7.1을 `C:/Godat/`에 두면 경로 · 문서를 바꾸고 로직 테스트
- `run.edicts`는 읽기만 됨. 바꿀 때는 `edict_set.battle` · `home` 또는 `wear()`
- 건물의 `damaged` (수리 상태)가 저장되지 않아 불러오면 사라짐 (안 고침)
- 임시 값 C-004 239 ~ 257 · 남은 정할 것은 `draft/old-changes-leftovers.md`
- 다음 번호 C-306
