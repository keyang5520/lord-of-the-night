# 2026-12-26 · 12월 26일 플레이 피드백 (C-306), 동료 3성 사연 초안

## 한 일
- C-306 낮: 18:00 「출발을 준비할까요?」 물음 · 도로 위 건물 막음 · 감독관을 일꾼 아래 따로 · 연구 완료 큰 알림 · 칙령 안내 · 대장간 벼리는 장면
- C-306 밤: 지도 확대 · 늦어도 갈 수 있음 (늦은 만큼 벌) · 영주가 전투에 처음부터 보임 · 가장 가까운 상대를 때림 · 한 획 7초 · 서약 컷 둘 · 쓰러진 동료는 부상
- C-306 자원: 「피로 치료」 · 서랍 값 30 · 60 · 피의 도감과 기억 들고 나가기, 포로 「기억 마시기」 삭제
- 초안: `draft/companion-3star-stories.md` (사용자 확인 전, 구현 금지). C-259 6장에 안내 한 줄

## 바뀐 곳
- 기준 문서: systems/battle · cards · day-cycle · dungeon · field · field-play · screens · territory, data/prologue_oath · skills
- 코드: scripts/battle/dark · field · run · territory · ui
- 테스트: 새 `ui_day_feedback_click`. `ui_territory_click` · `ui_dark_battle_click`의 옛 기대값을 C-306 화면에 맞춤

## 테스트 (이 PC에 4.7.1이 없어 4.7.2로 돌림)
- 통과 21개: test_battle_logic · night_map_logic · territory_logic · dark_battle_logic · dark_night · oath_story · rescue_night · test_preset · exclusive_items, ui_day_feedback · smithy · gate · oath · new_story · necklace · portal · prologue · territory · dark_battle · guide, smoke_run_ui
- **깨짐**: `ui_field_click` 1개 (「도착 → [싸운다] / [즉결] 작은 창」). C-306 전 커밋에서도 똑같이 실패
- `ui_guide_click`은 처음에 1개 실패 (「09:00 뒤 연출 시작」), 다시 돌리니 통과. 가끔 실패하는 듯
- 안 돌림: 나머지 테스트, MCP `run_project` 실행 확인

## 남은 일 · 주의
- C-306은 사용자 플레이 확인을 기다림 (확정 파일 남김). 정리할 때 `game-plan.md` · `CLAUDE.md` 요약의 피의 기억 · 도감 줄도 고칠 것
- 임시 값: C-004의 258 ~ 263
- `tests/play_act1.gd`는 새 이야기 (`story=1`)를 못 따라감: 구출 핀에 안 가고 대장간을 안 지음
- pull 뒤 새 클래스를 못 찾는다는 에러가 나면 `--import`를 한 번 돌릴 것
- 다음 번호 C-307
