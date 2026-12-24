# 2026-12-24 · 낚아채기만으로 시작 · 동료 넷 구출을 밤 지도에 · 남작 결전 (C-228 · C-259 · C-260 · C-268 · C-269)

## 한 일
- **시작 스킬 둘을 없앰** (C-228, 사용자 「최초에는 낚아채기만」): 새 이야기는 낚아채기만으로 시작, 첫 스킬은 브람의 서약 (한 획). 박쥐 장막 · 피의 가호는 레벨업 후보로 (10레벨 + 다섯 명 = 10개). 서장 전투에서도 끼운 스킬이 모두 보임
- 1일 밤 우두머리 · 브람 구출은 스킬 없이: 브람이 불빛 밖에서 안 움직이고 쏨 (약 80초 → 20초). 카스 구출은 적 배율을 낮춤
- **동료 넷 구출** (C-259): 카스 · 세라 · 엘린 전투, 밤 지도 구출 핀, 못 구하면 이틀 뒤 새벽에 스스로, 되찾은 스킬을 끼울 칸 고르기
- **남작과 결전** (C-260) · 밤 지도 창 크기 (C-268) · 2일 밤 옆길과 목걸이 확인 화면 (C-269)

## 바뀐 곳
- 기준 문서: systems/screens · field-play, `data/` hunters · stages · battle_beats · prologue_oath
- 코드: `scripts/battle/dark/` (dark_battle_logic · dark_rules · dark_rescue · gimmicks/) · `scripts/run/` (run_state · baron_*) · `scripts/field/` · `scripts/territory/` (baron_* · territory_scene)

## 테스트
- 통과: test_oath_story · test_rescue_night · test_dark_lord_skills · test_save_migrate · test_dark_battle_logic · test_dark_prologue · ui_oath_click · ui_fang_click · ui_prologue_click · ui_rescue_click
- ui_new_story_click: 혼자 돌리면 통과, 다른 테스트와 같이 돌리면 2일 낮 식당에서 시간 초과 (까닭 못 밝힘)
- 안 돌림: 남작 (test_baron_* · ui_baron_*) · ui_rescue_more_click · ui_rescue_night_click · 게임 실행 확인 (MCP)

## 남은 일 · 주의
- C-228 · C-259 · C-260 · C-263 ~ C-269는 **사용자 확인 대기**라 확정 파일을 안 지움
- 임시 값: 브람이 서는 자리 `oath_bram_corner` 1.25 · 카스 구출 적 HP 0.35 · 공격력 0.6 (C-004 238)
- 새 클래스를 넣은 뒤 headless 테스트가 「not declared」로 깨지면 `--headless --import`를 한 번 돌릴 것
- 「한 획」 금색 선: 늑대 자리가 흔들려 100판 중 34판은 셋이 아니라 둘만 지남 (전부터 있던 것)
- 영주 각성 2 뒤 다섯째 스킬 칸: 낮에는 끼워지는데 전투는 넷까지만 받음 (안 고침)
- 다음 번호 C-270
