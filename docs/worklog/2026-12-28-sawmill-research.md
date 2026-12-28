# 2026-12-28 · C-326 제재소도 연구 「목공」으로

## 한 일
- C-326: 벽돌 가마처럼 제재소도 연구로 엶. 「목공」 (나무 10 · 4시간)을 끝내면 열리고, 목공의 판자 +25%는 없앰. 첫 밤 귀환에는 길드 · 농장만 열림
- 확정 파일은 남김 (사용자 확인 뒤 정리)

## 바뀐 곳
- 데이터: `buildings.csv` · `research.csv` · `sawmill.tres` · `woodwork.tres` (.tres는 손으로 맞춤, 변환기는 안 돌림)
- 코드: 주석만 (`build_unlocks.gd` · `research_logic.gd` · `logistics.gd`)
- 문서: `changes/README.md` · `C-004` 291번. `systems/buildings.md`는 이미 「연구: 목공」

## 테스트
- 통과: `test_territory_logic` · `ui_research_click` (실패 0)
- 안 돌림: `ui_territory_click` · 게임을 켜서 보는 확인

## 남은 일 · 주의
- 초반 판자: 꼭 드는 곳은 3일 대장간뿐이고 첫 전리품 (판자 10 · 벽돌 15)으로 받음. 단계표와 건물 값을 읽어 확인, 처음부터 플레이해 보지는 않음
- 번호 C-325는 다른 작업 (1막 밤 지도 순서, 아직 커밋 전)이 맡음. 다음 번호 C-327
