# 2026-12-24 · 새 이야기로 바뀐 1 ~ 2일 · 전용 아이템 · 해골 다시 정하기 · 버그와 조사 고침 (C-228 · C-259 · C-263 ~ C-267)

## 한 일
- **「새 게임 시작」이 새 이야기로 바뀜** (C-228 · C-267): 1일 벌목장 → 나무 → 움막 · 밤엔 브람 구출과 서약까지, 2일 식당 · 창고 · 농사 연구 → 밤에 잿빛 송곳니와 첫 본모습. 스킬은 전투마다 하나씩. 칙령 끼우기 · 건설 취소 안내, 전투 결과 창과 귀환 화면 새로
- **동료 전용 아이템** 다섯 (C-264) · **브란 구출 전투** 시험판 (C-259, 나머지 셋은 아직)
- **전투력 숫자 · 해골** (C-265 → C-266): 어림 승률 95 · 80 · 60 · 40% 기준, 핀 아래 늘 보임, 위험하면 확인 창, 해골 없으면 싸우지 않고 이기기
- **해 보고 나온 버그 일곱** (C-263): 다친 채 돌아온 벌 · 회복약을 영주에게 · 첫 전투만 이겨도 차지 등
- **자동 플레이로 찾은 버그 다섯**: 남작군 ⚑이 살아 있는 강한 몹 칸을 건너뜀 (6 → 4칸, 옛 저장의 5칸 ⚑은 6칸으로) · 상한 음식 알림 두 번 · 반격 방어전 패배 글 「남작군이…」 · 할 일의 「n/3」 글자 · 조사 (을/를 · 이/가 등 약 50곳)
- 그림 · 소리 초안 (C-261 · C-262), 남작과 결전 기획 문서 (C-260)

## 바뀐 곳
- 기준 문서: game-plan · systems/battle · field-play · rivals · screens · companion-roster · controls, `data/` csv 여러 개
- 코드: `scripts/battle/dark/` · `scripts/battle/battle_power.gd` · `scripts/run/` (run_state · opening_quest) · `scripts/field/` · `scripts/territory/` · `scripts/ui/` (reward_scene · night_report · oath_scene)

## 테스트
- 통과: 로직 11개 (battle · night_map · territory · oath_story · exclusive_items · dark_battle · dark_companions · dark_night · dark_prologue · battle_power · test_preset), 화면 11개 (new_story · fang · oath · territory · field · dark_battle · hunters · title · battle_hud · prologue · rescue)
- ui_guide_click: 세 번 중 한 번 「09:00 뒤 연출 시작」에서 실패, 다시 돌린 두 번은 통과 (전에도 가끔 실패하던 테스트)
- 안 돌림: test_rescue_brann · test_party5_stages · ui_save_click 등 나머지. 새 이야기를 1막 끝까지 이어서 해 보지는 않음

## 남은 일 · 주의
- C-228 · C-259 · C-263 ~ C-267은 **사용자 확인 대기**라 확정 파일을 안 지움
- 조사는 `BattleTypes.josa()` · 데이터 글은 `fill_name()`으로. 새벽 글을 바꾸면 `data/territory/dawn_alerts.json`의 찾는 글도 같이 볼 것 (안 맞으면 「오늘 챙길 일」 카드가 안 뜸)
- 브람의 2성 사연 「옛 사냥터」가 아직 「큰 덫을 벼린다」고 말함
- 못 밝힌 것: 적이 한둘 남아 80초 넘게 끄는 전투 (C-263의 「적이 공격 안 함」 고침으로 나아졌는지 확인 필요) · 사건 글에 「가안」이 그대로 보임
- 임시 값은 C-004. 다음 번호 C-268
