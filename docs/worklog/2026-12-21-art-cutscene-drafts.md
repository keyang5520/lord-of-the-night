# 2026-12-21 · 건물 도트 그림 · 서장 컷신 그림 · 기획 초안 모음

## 한 일
- 건물 도트 그림: 기존 25개 다시 그림 + 새 건물 그림 추가 (`assets/pixel/td/buildings/`), 만드는 툴 `tools/building_art/`
- 서장 컷신: 장면 그림 4장 (`assets/cutscene/opening_0~3.png`)을 띄우고 불티 · 먼지 · 안개 · 새벽빛을 얹음. 그림이 없으면 예전 도형 그림
- 기획 초안 24개 (`docs/changes/draft/`) — 구현하지 않음
- 에이전트 (developer · reviewer)가 `.claude/reference/godot/` 참고 문서를 보게 함
- 작업 소스 · 결과물도 같이 올림: `art/` (컷신 원본), `Claude outputs/`, `dasd`

## 바뀐 곳
- 기준 문서: 없음
- 코드: scripts/ui/opening_cutscene.gd, tests/ui_reward_skill_click.gd (새로)

## 테스트
- 이번 푸시에서는 안 돌림

## 기획과 다르게 한 것 · 남은 일 · 주의
- 확정 파일 구현 아님 (C-번호 없음)
- `dasd`는 git log 출력이 저장된 파일로 보임 → 필요 없으면 지울 것
- `art/`는 31MB로 저장소가 커짐
