# 2026-12-10 · 1막 다시 짜기 확정 (C-052 ~ C-058) · 밤 지도 미리보기 도구

## 한 일
- 기획: 초안 `draft/act1-redesign.md` 12건을 확정 파일 7개로 자름 — C-052 낮의 뼈대 · C-053 밤 지도 · 드워프 국경 · C-054 장인 · 설계도 · C-055 칙령 40장 · 전리품 · C-056 장비 · 레벨업 · C-057 의심 · 교단의 진격 · C-058 1막 달력 28일. 그림 `art/preview/night-map-v2.svg` · `crusade-battle.svg`.
- C-047: 칙령 목록은 C-055, 장비 · 레벨업 목록은 C-056이 대신함. C-048은 ⏸ (새 초안과 음식 · 라이벌이 반대).
- 개발 도구: `tools/preview_night_map.gd` — 새 게임 → 조용한 날 자동으로 넘김 → 3일 밤 지도 화면을 바로 띄움.
- Godot MCP: `.mcp.json` GODOT_PATH를 exe 파일로 고친 뒤 다시 연결됨.

## 바뀐 곳
- 문서: changes/README.md (목록 · 다음 번호 C-059) · changes/C-052~058 · draft/act1-redesign.md · art/preview/*.svg
- 코드: tools/preview_night_map.gd (게임 코드는 그대로)

## 테스트
- 미리보기 도구 실행: 「밤 지도: NightMap 3일 밤 22:00」, 에러 없음. 다른 테스트는 코드 변경이 없어 안 돌림.

## 기획과 다르게 한 것 · 남은 일 · 주의
- 확정 파일이 많이 쌓임: 순서는 changes/README.md 위에서부터 (C-047 남은 것 → C-052 …). draft/act1-redesign.md에 남은 정할 것 5개.
- 실행: `Godot_v4.7.2-stable_win64.exe --path . --script res://tools/preview_night_map.gd`
