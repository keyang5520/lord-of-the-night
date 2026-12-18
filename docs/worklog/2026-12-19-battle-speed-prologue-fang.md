# 2026-12-19 · 전투 3배속 · 서장 1일 밤에 잿빛 송곳니까지 (C-142 · C-143)

## 한 일
- C-142 전투 속도 1 · 2 · 3배: [▶▶] · Tab이 1 → 2 → 3 → 1 순서로 바뀜 (코드는 이미 있었음, 주석 · 문서만 맞춤)
- C-143 서장 24단계 3장 (빈 마을 · 첫 사냥 · 돌아온 아침): 1일 밤에 브람을 구출하면 바로 동료로 동행 → 서 4칸 [숨 고르기] (+10분, HP 가득, 한 번) → 서 5칸 잿빛 송곳니. 송곳니를 잡으면 네 영지가 열리고 분노 · ⚑ 멈춤이 풀림. 2일 아침 브람이 영주 집 앞에 서 있고 (말풍선 · 상태창), 사냥꾼 숙소를 지으면 들어감. 첫 기습 때 세바스 한 마디 `first_ambush`. 2밤 기습 · 밤 채비 단계는 없앰

## 바뀐 곳
- 기준 문서: story/act1-tutorial.md · systems/battle.md 12장 · field-play.md 9장 · screens.md · companion-roster.md · enemies.md · story/act1.md · game-plan.md · roadmap.md · day-play.md · controls.md (C-142)
- 데이터: docs/data/prologue.csv · enemies.csv (늑대 우두머리 공격 17) → data/ 다시 만듦, frontier.tres (2밤 서장 핀 없앰)
- 코드: scripts/run/opening_quest.gd · run_state.gd · field/night_map_logic.gd · battle/battle_scene.gd · territory/territory_scene.gd · status_screen.gd

## 테스트
- 통과: test_battle_logic · test_night_map_logic · test_territory_logic · smoke_run_ui · ui_territory / field / prologue / battle / gate / portal / village / hunters / ending / guide_click
- balance_night_map: 서장 1밤 전체를 버틴 비율 68% (목표 60~75%). 실행 확인: 에러 없음

## 기획과 다르게 한 것 · 남은 일 · 주의
- C-004 111: 숨 고르기 = HP 가득 (기획 50%면 1밤 5%), 서장 중 브람은 부상 없음 · 늘 파티, 「돌아온 아침」 장 제목은 전리품 화면 뒤
- 대사는 아직 미확정 (writer 몫)
- docs/changes/README.md · draft/는 기획 채팅이 고치는 중이라 커밋에 안 넣음 (C-143 줄은 작업 트리에서만 지움)
