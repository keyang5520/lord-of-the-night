# 2026-12-23 · 전투 인물 · 적 · 스킬 그림, 이름 부르기, 시작 전투, 1막 끝까지 저장 (C-223 ~ C-227 · C-229)

여러 세션이 나란히 한 작업을 한 번에 묶은 커밋.

## 한 일
- C-225 · C-229 전투 무대 그림: 영주 · 이름 있는 동료 다섯 · 적 41종 · 시작 전투의 은서약과 서약기사가 도트로 섬
- C-227 스킬 이펙트: 영주 스킬 15 · 낚아채기 · 본모습, 동료 재주 5 (남은 것 = 3/3 적)
- C-223 이름 부르기 (동료 카드를 누르면 전투마다 한 번 재주를 바로 씀) · 이름과 HP 바 줄이기 · 겹친 그림 벌리기 · 박쥐 떼는 근접
- C-226 시작 전투 「붉은달 성의 밤」: 타이틀 「초기 전투」로 들어감 (새 게임 흐름은 그대로). 전투 진행표 `battle_beats.csv`
- C-224 저장 · 불러오기 고침 (밤 지도 진행이 지워지던 것 · 보상 화면 · 결전 직후) · 「1막 완료」 화면
- 개발자 테스트 목록 정리: 테스트 영지 2개 + 「5인 전투 (영주 + 동료 4)」만. 옛 도적 야영지 판은 자동 테스트용으로 `tests/fixtures/dark_east_camp.tres`

## 바뀐 곳
- 기준 문서: controls · day-cycle · enemies · field · screens, game-plan, `docs/data/` (enemies · skills · stages · prologue · 새 battle_beats)
- 코드: `scripts/battle/dark/` (새 dark_actor · dark_foe_actor · dark_skill_fx · dark_fx_sheets · dark_beats · dark_beat_runner · dark_opening), `scripts/run/run_state.gd`, `scripts/ui/`, `autoload/game_state.gd`
- 그림: `assets/pixel/battle/` (hero · foe · fx · talents), 원본 `art/source/battle_dot` · `battle_fx`

## 테스트
- 통과 25개: test_dark_* 전부 · test_field_logic · test_test_preset · test_save_migrate · ui_ (dark_battle · ai_finish · battle_hud · skill_fx · party_fx · pause · title · opening_battle · save · portal · auto_hunt)
- 안 돌림: test_territory_logic · test_night_map_logic · test_battle_* · ui_prologue · ui_hunters · ui_field · 영지 화면 테스트 · play_act1 · 밸런스 리포트

## 기획과 다르게 한 것 · 남은 일 · 주의
- C-223 · C-224 · C-225 · C-227 · C-229는 **사용자 화면 확인 뒤 정리** (확정 파일을 아직 안 지움). C-226은 일단 마무리, 파일 정리만 남음
- C-228 (서약 규칙 · 1~2일 다시 짜기)은 ⬜ 구현 전. 다음 번호 C-230
- 5인 전투의 동료 능력치는 임시. 세라는 `data/encounters/dark/test_party5.tres` `party` 줄에서 바꿔 넣음
- `csv_to_tres.gd`를 돌리면 스킬 .tres 6개의 uid가 빠지는 차이가 생김 (내용은 같음, 되돌려 둠)
