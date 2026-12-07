# 2026-12-07 · 초반 영지 손보기: C-036 ~ C-041 + 일하는 몸짓 · 하늘빛 · 잔해 뒤지기 5초

## 한 일
- C-036 고어 연출 없앰 (헌혈은 그대로) · C-037 밤 사냥 꺼 둠 (포탈 늘 잠김, 초반 영지만)
- C-038 폐허는 수리 없이 잔해 뒤지기만 → 뒤지면 치워져 빈 땅 + 재료 더미
- 영지 배속 ⏸ · 1 · 2 · 3배 (F) · 영주 집 1단계는 큰 집, 승급부터 성
- 영지민 일하는 몸짓 (도끼 · 곡괭이 · 낫 · 망치) · 낮 → 노을 → 밤 하늘빛 (지도만 어두워짐)
- C-039 근무 시간 −/+ (2~20시간, 기본 16, 새벽 시작) · 끝나면 자동으로 잠 · 일찍 재우기 없앰 · 24시간 시계 HUD
- C-040 도로: 건설 탭 「도로」, 무료 · 바로 · 모양만, 끌어서 줄로, 빈 땅만 (우클릭으로 지움)
- C-041 숲 · 바위를 영주 집 약 15칸으로 · 폐허 2곳만 (이름 없이 「폐허」)
- 영주 집 지하실 잔해 뒤지기 없앰 (피 주머니 · 금화 30 · 지도 조각 · 서재 「젖은 장부」 쪽 · 4일 할 일도)
- 잔해 뒤지기: 하루 종일 → 도착해서 5분(실제 5초), 보상 바로. 실제로 도착해야 보상

## 바뀐 곳
- 기준 문서: systems/day-play.md · residents.md · day-cycle.md · screens.md · territory.md · buildings.md · logistics.md · story/act1-tutorial.md · game-plan.md · roadmap.md · data/items.csv
- 코드: scripts/territory/ (territory_scene · territory_hud · territory_logic · logistics · territory_rules · territory_guide · territory_tabs) · tools/make_home_256.gd · data/territory/ (home_256 · home_basin · library · todos · guide)

## 테스트
- 통과: test_territory_logic · ui_territory_click · ui_guide_click · ui_portal_click · ui_gate_click · smoke_run_ui

## 기획과 다르게 한 것 · 남은 일 · 주의
- 옛 왕국 지도 조각 아이템은 데이터만 남고 얻는 곳 없음 (필드 안개 생기면 다시 정함)
- C-020 · C-034 확정 파일 맨 위에 「C-039로 바뀜」 메모 (일찍 재우기 → 근무 시간)
- 임시 값: C-004 17(폐허 재료) · 18(근무 시간)
- 화면 테스트가 `start_new_run`을 부르면 user://save.json이 생김 → 돌린 뒤 지울 것
- `.gitignore` 수정 · `.claude/shin.txt` · `dasd` · `Claude outputs/`는 다른 작업 것이라 커밋 안 함
