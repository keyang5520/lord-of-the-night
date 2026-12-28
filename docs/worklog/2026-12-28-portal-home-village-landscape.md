# 2026-12-28 · 성의 부서진 포탈 · 밤 마을 전체 화면 풍경 · 의뢰 게시판을 영주 집에 · 1막 비용 빠듯하게 외 (C-312 · C-314 · C-325 ~ C-337)

## 한 일
- C-312 지하 감옥 「기억 마시기」 · 「몸값」 / C-314 포로 피 뽑기 컷신 (글 없이 그림만)
- C-325 구출 전투 안내 글을 화면 맨 위로 / C-326 공사 줄 순서 ▲ ▼ 한 칸씩 / C-327 컷신 · 대화창 중 뒤 지도 잠금
- C-328 찾아온 ★4 관리인은 바로 합류 / C-330 ★은 안 올라감 (처음 받은 ★ 그대로)
- C-329 모든 건물이 레벨마다 모습이 바뀜 / C-331 연구를 영지 승급에 맞춰 열기 · 연구 그림
- C-332 밤 지도가 처음으로 돌아가는 버그 · 전투 한 번
- C-333 밤 마을: 미라벨은 안 보이고 누르기만 / C-334 1막 금화 · 재료 빠듯하게 (비용 · 연구 시간)
- C-335 성의 부서진 포탈: 새 이야기는 포탈이 부서진 채 서 있고 돌 20 · 3시간으로 고침. 밤에 마을의 포탈을 누르면 이어지고, 이은 포탈은 포탈 지도
- C-336 의뢰 게시판을 영주 집에 합침 (영주 집 [의뢰] 탭, 건물 `quest_board`는 숨김 · 의뢰 다섯 삭제)
- C-337 밤 마을 넷을 전체 화면 풍경으로: 칸 지도를 없애고 땅 그림 한 장 + 자리표 `data/villages/<마을>_land.json` (도트 576×324), 건물 반대쪽 창, 노란 테두리
- 모두 「구현 끝 · 사용자 확인 뒤 정리」 (확정 파일 남김)

## 바뀐 곳
- 기준 문서: systems/field-play · field · buildings · territory · screens · day-play · companion-roster · game-plan · roadmap · story/act1 · data/buildings.csv · quests.csv · CLAUDE.md
- 코드: scripts/village/ (data · view · screen 다시 씀) · scripts/ui/portal_map_window.gd · drain_scene.gd · scripts/territory/quest_tab.gd · quest_board.gd · building_panel.gd · territory_scene.gd · territory_logic.gd · scripts/field/night_map_*.gd
- 그림: 건물 레벨 그림 · 연구 그림 · 마을 풍경 (`assets/pixel/village/land/`). 옛 마을 바닥 타일 (`assets/pixel/village/tiles/`)은 지움

## 테스트 (Godot 4.8)
- 통과 (C-337 뒤): `test_night_map_logic` · `test_old_gate` · `test_territory_logic` · `test_main_quest_oath` · `test_rescue_night` · `test_act1_order` / `ui_village_click` · `ui_portal_link_click` · `ui_portal_map_click` · `ui_portal_home_click` · `ui_gate_repair_click` · `ui_field_click` · `ui_portal_click` · `ui_gate_click` · `ui_main_quest_click` · `ui_rescue_click` · 화면 없이 켜기 에러 없음
- 통과 (C-335 뒤, C-337 뒤엔 다시 안 돌림): `test_realm_money` · `test_dark_companions` · `test_day_scenes` · `test_oath_story` · `test_people_c308` · `test_rescue_brann` · `test_save_migrate` · `test_test_preset` / `ui_territory_click` · `ui_guide_click` · `ui_land_click` · `ui_hunters_click` · `ui_save_click`
- 안 돌림: 나머지 테스트 · Godot MCP `run_project` · 밸런스 (리포트 · 수치 조정 없음)

## 기획과 다르게 한 것 · 남은 일 · 주의
- **화면 모양은 사람이 아직 안 봄** (헤드리스 테스트만): C-335 포탈 고치기 → 잇기 → 귀환 → 포탈 지도, C-337 네 마을 그림 · 창 자리 · 노란 테두리 · 놀이 넷 · 부탁 뒤 남는 것
- C-335 패치 중 4곳은 손으로 맞춤 (C-327 카메라 잠금 · C-334 비용 · C-336 게시판 클릭 삭제를 살림)
- 「통행세」는 동쪽 영지 이야기의 낱말이라 그대로 둠 (C-336 「없어지는 말」에서 뺌)
- 임시 값은 C-004에 (C-335 포탈 자리 · 돌 20 · 3시간, C-337 사람 수 · 빠르기 · 기록 글 5초 등)
- 내보내기 설정 (`export_presets.cfg`)이 아직 없음. 만들 때 `data/villages/*_land.json`이 들어가게 `*.json`을 넣을 것
- 1막 비용을 바꾼 뒤 (C-334) 경제 · 밸런스는 다시 안 재 봄
