# 2026-12-22 · 개발용 「AI 자동전투」 버튼 (전투를 바로 끝까지)

## 한 일
- 전투 화면 오른쪽 위 ([메뉴] 왼쪽)에 「🤖 AI 자동전투」 버튼. 누르면 그 전투를 그 자리에서 끝까지 계산하고 바로 결과 창
- 영주 카드는 기존 [자동] 「갈증 유지」 AI (`BattleLogic.lord_auto_choice`) 그대로 — 기본 공격만보다 세고 보통 사람만큼만 씀. 즉결 (C-163)과 같은 계산 · 같은 정산
- 확정 파일 없는 개발용 임시 기능 (테스트 때 전투를 하나씩 보는 시간이 길어서). 기획 문서는 안 고침

## 바뀐 곳
- 코드: `scripts/battle/battle_scene.gd` (`_ai_finish()` · 버튼 `AiFinishButton`) · `scripts/battle/battle_fx.gd` (`clear()`)
- 테스트: `tests/ui_ai_finish_click.gd` (새로)

## 테스트
- 통과: `ui_ai_finish_click.gd` (보통 전투 · 보스 전투 · 일시정지 중 누르기)
- 안 돌림: 다른 테스트 전부 · 실제 창 실행 · 사냥 접근 중 누르기

## 기획과 다르게 한 것 · 남은 일 · 주의
- 브랜치 main. 디버그 빌드 (에디터 F5)에서만 보임 (`OS.is_debug_build()`), 내보낸 빌드엔 없음
- [자동] 잠금 · 영주 차례 멈춤 · 일시정지 · 사냥 접근과 상관없이 끝냄. 전투 앞 연출 중엔 숨김
- 제압할 수 있는 적이 남아 있는 동안은 영주가 카드를 안 쓰고 기본 공격만 함 ([자동] 로직 그대로)
- 임시 기능: 출시 전 지울 것 (버튼 · `_ai_finish` · `AI_FINISH_MAX_STEPS` · 테스트)
- 이 푸시에 안 넣은 작업 중 파일: `docs/changes/` C-186 · 초안 · `docs/archive/dark-hand-proto/` · `2026-12-22-dark-hand-confirm.md`
