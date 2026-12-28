# 2026-12-28 · C-321 밤에 버는 영지 피를 원래 값의 1/3로

## 한 일
- 피가 남아돌아 밤 피를 모두 없앴다가 (`ff6fd864`), 4일부터 굶게 되어 **1/3만 받는 것**으로 바꿈 (`386f16be`)
- 대상: 밤 전투 (보스 · 송곳니 · 구출) · 나그네 · 글 이벤트 · 호송대 · 숨은 자리. 반올림은 그 밤에 모은 피 전체로 (`blood_full`, 중단 저장에 들어감), 한 번에 받는 선택지는 최소 1
- 지닌 피: 챙겨 간 만큼은 그대로, 더 찬 몫만 1/3로 돌아옴. 교회 순찰대 매혹 값 5는 영지 피에서

## 바뀐 곳
- 기준 문서: systems/resources.md · field-play.md · card-list.md · economy.md (⚠) · game-plan.md · story/act1-tutorial.md · CLAUDE.md
- 코드: scripts/field/field_rules.gd (`night_blood_mult`) · night_map_logic.gd · scripts/battle/battle_outcome.gd (`blood_step`) · scripts/run/run_state.gd (`_return_carry`)
- 데이터: prologue · prologue_oath · cards · guide.tres (세바스의 첫 피 안내, 임시 C-004 299)

## 테스트
- Godot 4.8, 임시 복사본: 관련 테스트 28개 가운데 27개 통과
- 깨짐: `ui_new_story_click` 「누울 자리」 할 일 줄 (이번 수정 전에도 똑같이 실패 · 안 고침)
- 안 돌림: 나머지 테스트 · 실행 확인 (Godot MCP 연결 안 됨). 화면은 눈으로 못 봄

## 기획과 다르게 한 것 · 남은 일 · 주의
- 브랜치 main. `*.import` 1,400여 개는 안 넣음
- `changes/C-321-no-night-blood.md`는 사용자 확인 뒤 정리 (새벽 피 비교표가 여기 있음)
- 정할 것: 승급 의식 (40 · 80)과 각성 (60 · 100 · 150)의 피를 다시 맞출지. 지닌 피를 매일 다 쓰면 4 · 5일에 굶음
