# 2026-12-22 · 스타듀풍 그림 · 달밤의 성채 UI · 업그레이드 조건 (진행 중 저장)

## 한 일
- C-178 건물 칸 2배 · 영지민 16×32 · 96×60 지도 (스타듀풍 건물 · 타일 그림)
- C-179 건물에서 일하는 모습 (자세 · 도구 · 소품 · 쌓이는 그림)
- C-180 영지 UI 「달밤의 성채」 (자원 바 가운데 · 아래 건설 바 · 할 일 상자 · 연구 갈래 · 먹거리 연구)
- C-181 건물 정보 창 · 창고 창 · C-182 큰 창에서 UI 줄이기 · C-183 영주 집 창
- C-184 업그레이드 조건 · C-185 영지민 바람 · 1일 「지붕」 창 없앰
- 음악 · 효과음 (`assets/audio/`, `tools/make_audio.py`), 대화창 도트 얼굴, 부탁 창 삭제

## 바뀐 곳
- 기준 문서: systems/buildings.md · territory.md 등
- 코드: scripts/territory/ (building_panel · work_motion · territory_scene · hud · tabs), scripts/ui/ (moon_theme · ui_scale · storage_window · research_window · dialog_box)
- 그림: assets/pixel/ (td/buildings · tiles · characters/residents), tools/building_art/

## 테스트
- 이번 푸시에서 따로 돌리지 않음 (사용자 요청으로 지금 상태 그대로 저장)

## 기획과 다르게 한 것 · 남은 일 · 주의
- C-178 ~ C-185 확정 파일은 아직 🔨 (정리 안 함). 끝낼 때 「없어지는 말」 검색 · 파일 삭제
- `art/source/backup_pre_hires/` · `backup_pre_stardew/` 백업 폴더는 커밋에 넣지 않음 (로컬에만)
- 원격의 「영지민 움직임 시트」 커밋 (territory_scene · pixel_art)과 병합함
