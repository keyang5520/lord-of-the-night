# 2026-12-28 · 세바스의 심부름을 고르는 순간 멈추던 버그 (브랜치 `eight-points`)

## 한 일
- 2일 낮부터 나오는 심부름 (「오늘은 둘 중 무엇을 할까요?」)에서 버튼을 누르면 장면이 끝나지 않고 멈췄음. 장면을 만든 `ErrandScene`이 고르기 전에 메모리에서 지워진 탓 → `CutsceneData.maker`가 연출이 끝날 때까지 쥐고 있게

## 바뀐 곳
- 코드: `scripts/territory/cutscene_data.gd` · `scripts/territory/audit_scene.gd` (`_data`)

## 테스트
- 만든 것이 살아 있는 것만 확인. 버튼을 실제로 누르는 클릭 테스트는 아직 없음

## 남은 일 · 주의
- 심부름을 실제로 누르는 테스트 넣기. 나머지는 `2026-12-28-eight-points.md` 그대로
