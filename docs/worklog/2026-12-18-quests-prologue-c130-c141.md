# 2026-12-18 (4) · 복수 스토리 1막 구현 · 서장 25단계 · 창고 창 · 메인/서브 퀘스트 (C-130 ~ C-141)

## 한 일
- C-130 식당 · 빵집 메뉴와 목표량 + 시작 음식 / C-131 도로 없이도 건설, 1일 길 깔기 안내
- C-132 ~ C-138 복수 스토리 1막: 이름 · 줄거리 · 오프닝 · 엔딩, 결전 = 케일 남작령 고정, 남작군 ⚑ 진군, 영향력 → 분노 바닥, 감찰 이야기 (에버른 가 공부 · 남작의 사자 · 피난민 · 수색 명단 · 남작의 덫), 영지를 키울 이유 (우물 옆 기침 · 큰길 봉쇄 · 유품)
- C-140 창고 창 (보관 · 버리기 · 건물 탭, I 키)
- C-139 서장 25단계 (건축 → 서쪽 사냥 → 브람 → 잿빛 송곳니 → 장비 · 칙령) + 밸런스 (서장 밤 적 레벨 −1)
- C-141 메인 하위 단계 · 서브 퀘스트 6갈래 ✦ (📌 👤 🌙 ♛ 🏘 🏰) · 난이도 💀1~4 보상 (퀘스트 전리품) · 메인 2 · 3 · 4 「찾아온 사람들」 ★4 · 일지 창 (J) · 게시판 쪽지 · 마을 의뢰 한 번씩 · 1~5일 할 일 목록 없앰 · 쉼터 아이콘 ⛺

## 바뀐 곳
- 기준 문서: story/act1 · act1-tutorial, systems/day-play · screens · field-play · companion-roster · rewards · progression · buildings · merchant · controls, game-plan · roadmap, data/main_quest.csv · side_quests.csv (새) · quests.csv `grade` · night_events.csv (sidequest 5줄)
- 코드: scripts/run/quest_log.gd · quest_rewards.gd · quest_table.gd (새), scripts/ui/journal_window.gd · quest_reward_window.gd (새), run_state · night_map_logic/scene · territory_scene · quest_board · reward_scene, 서장 opening_quest

## 테스트
- 통과: test_battle_logic · test_night_map_logic · test_territory_logic, ui_territory · field · prologue · village · portal · gate · hunters · battle · ending, smoke_run_ui. 실행 확인 (MCP): 에러 없음
- 깨짐: ui_guide_click (C-141 전부터, C-139 서장 흐름과 안 맞음 — 테스트를 새 서장대로 고칠 것)

## 기획과 다르게 한 것 · 남은 일 · 주의
- 임시 값 · 해석: C-004 109 (서장) · 110 (퀘스트: 손님 동행 = 표시만, 순례자 손님방 · HP −5% 생략, 게시판 ! 아이콘 생략, 고유 보상 숫자)
- 퀘스트 상태는 깃발 · 영지에서 매번 읽음 → 옛 저장은 처음 갱신 때 보상 없이 맞춤
- 다음: C-142 (전투 속도 3배, ⬜). `changes/README.md`의 C-142 줄 · `draft/old-changes-leftovers.md`는 기획 채팅 쪽 수정이라 이 푸시에 안 넣음
