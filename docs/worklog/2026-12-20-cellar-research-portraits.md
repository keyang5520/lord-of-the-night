# 2026-12-20 · 지하 연구실 · 서장 손질 · 대화창 일러스트

## 한 일
- C-148 (마무리): 집 2레벨 「벽돌 집」 (오두막 · 공동 숙소, 승급 뒤), 집 값은 TerritoryLogic.home_* 하나로
- C-152 · C-153: 오프닝 자막 7줄 다듬기 · 공사 1 ~ 8시간 (크기 기준) · 치우기는 건축공 · 서장 집 · 창고는 놓으면 넘어감
- C-154 지하 연구실: ② · ③ 건물 18채는 지하실 연구대에서 세바스가 연구를 끝내야 열림 (연구 19칸 `docs/data/research.csv`). 연구 재료 4 (서 짐승 힘줄 · 동 장부 쪽지 · 남 빛바랜 경전 · 북 광물 껍질)는 영지 자리 전투에서. 영주 집 [지하실] → 지하실 지도 (감옥 · 연구대 · 무너진 벽), 연구 창, 서장 끝 지도 위 연출 「관과 책상」
- C-151: 카드 없이 이긴 서장 전투 대사 「카드를 쓰셨으면 훨씬 덜 다치셨을 겁니다.」, 카드 보람 목표는 끝 HP 20%p↑만
- C-155: 대화창 초상 = 일러스트 (세바스 1 · 미라벨 표정 6, `art/source/chat` → `assets/portraits`), 「관과 책상」 대사마다 표정 + 끝 줄 「…제재소 정도는 안다.」
- ui_territory_click 고침: 창고 [버리기]는 누르기 직전 나무와 비교 · 오두막 주문 뒤 「지붕 하나」 완료 문장도 맞음으로

## 바뀐 곳
- 기준 문서: systems/buildings.md · dungeon.md · day-play.md · resources.md · screens.md · territory.md · battle.md · field-play.md · field-map-01 · 02 · story/act1.md · act1-tutorial.md · game-plan.md · data/buildings.csv · research.csv
- 코드: scripts/territory/research_logic.gd · cellar_view.gd · map_cutscene.gd · cutscene_data.gd, scripts/ui/research_window.gd · portraits.gd, tools/make_portraits.gd, data/research · data/scenes/coffin_desk.tres · data/ui/portraits.json

## 테스트
- 통과: 전투 · 밤 지도 · 영지 · 테스트 영지 · ui 클릭 9개 (새 ui_research_click) · 연기 테스트 · balance_night_map. 실행 확인: 에러 없음

## 기획과 다르게 한 것 · 남은 일 · 주의
- 지하실은 따로 된 .tscn이 아니라 영지 장면 안의 뷰. 연출 속 세바스는 직선으로 걸음. 감옥 창은 예전 것 그대로 (draft/old-changes-leftovers.md 9)
- 임시 값 C-004 118 · 119 (연구 재료 · 연구 시간). 연구 속도 밸런스는 안 봄 (draft/boss-sites-act1-finale.md 40)
- 오프닝 · 꼭 따라가기 안내의 SebasDialog는 아직 도트 얼굴. headless --import가 assets/portraits를 안 가져와 그림 파일을 바로 읽는 길도 있음
- ui_territory_click의 오두막 문장은 user://territory_ui.cfg `guide_games`에 따라 달라짐 (버튼 순서만 바꿔야 하는데 이유는 아직 모름)
- economy.md 맨 위 ⚠ C-154 (다시 계산할 것)
