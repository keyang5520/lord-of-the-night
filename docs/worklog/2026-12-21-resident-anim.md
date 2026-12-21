# 2026-12-21 · 영지민 움직임 시트 (Aseprite)

## 한 일
- 영지민 그림을 한 장 → 10칸 움직임 시트로: 서기 · 숨 · 걷기 4 · 들어 올림 · 내리침 · 쪼그림 · 만세 (두 벌 색 그대로, 16×24)
- 영지 지도에서 상황별로 칸을 고름: 걷기 = 걷기 4칸, 도구 일 = 휘두르기 박자에 맞춰 들어 올림/내리침, 뒤지기 · 버섯 = 쪼그림, 과일 · 축제 = 만세, 쉬면 숨쉬기
- 걷는 쪽 · 일하는 대상 쪽으로 좌우 뒤집기
- 확정 파일 없는 그림 작업 (C-번호 없음)

## 바뀐 곳
- 그림: assets/pixel/characters/servant_anim.png · servant2_anim.png (원본 src/*_anim.aseprite)
- 코드: scripts/ui/pixel_art.gd (`servant_frame`, `Pose`) · scripts/territory/territory_scene.gd (`_pose`, `_facing`, `_person` 뒤집기)
- 테스트 도구: tests/shot_residents.gd (창 모드 스크린샷, `-- <폴더> [stay]`)

## 테스트
- 통과: test_territory_logic.gd
- 화면: shot_residents.gd로 나무꾼 들어 올림/내리침 번갈아 나오는 것 확인

## 기획과 다르게 한 것 · 남은 일 · 주의
- shot_residents.gd는 테스트 영지로 새 런을 시작해 user://save.json을 덮어씀
- 구울 · 동료 · 영주는 아직 한 장 그림
- Godot MCP 연결 안 됨 → Godot 4.8 직접 실행. 4.8이 project.godot features와 .import 파일을 고쳐 놓음 (이 커밋엔 안 넣음)
