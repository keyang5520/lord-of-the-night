# 2026-12-20 · 전투 지휘 · 영주 차례 멈춤 · 사냥 접근 / 통치 저울 · 의심 10구간 (C-156 ~ C-165)

## 한 일
- C-156 동료 지휘: 표적 T · 전체 명령 F1 ~ F3 · 새 성향 「끊기」 · 동료 지명 (대기 6초)
- C-164 영주 차례 멈춤: 영주 박자에 전투가 멈추고 공격(Space) · 기다리기(W) · 순서 띠 · 설정 「영주 차례에 멈춤」
- C-163 익숙해진 땅: 구역마다 [자동] 허용 · 강한 몹은 늘 수동 · 약한 전투 [즉결] · 설정 「약한 전투는 묻지 않고 즉결」
- C-165 사냥 접근: 싸움 전 그림자 차례 (다가가기 · 물기, `BattleLogic.apply_bite`)
- C-157 통치 저울: 공포 · 자애를 −100 ~ +100 한 줄로 (사람마다 공포 · 건물 `aura_fear` 없앰), 왼쪽 위 저울 막대
- C-158 영지민 태도 7종 (`ResidentBook.attitude`) · 관리창 「태도」 칸
- C-159 저울 단계 낮 사건 6개 (`scale_events.gd`)
- C-161 의심 10구간: 영지민 상태 · 이웃 영지 4곳 반응 · 현상 수배서 · 게이지 눈금 10칸, 새 적 남작의 첩자 · 현상금 사냥꾼
- C-162 의심 구간 사건 16개 (`band_events.gd`)
- C-160 저울과 게임 연결 1차: 늦은 근무 · 자발적 일손 · 공사 거들기 · 공포의 기운 · 영지의 기도(보호막) · 칙령 후보 ×1.5

## 바뀐 곳
- 기준 문서: game-plan.md · systems/battle · controls · screens · effects · field · field-play · residents · territory · day-events · audience · companion-roster · crusade · buildings · cards · rewards 등, data/buildings · cards · enemies · items.csv
- 초안: draft/manual-battle · fear-kindness · suspicion-bands (남은 정할 것)
- 코드: scripts/battle/ (command_bar · turn_panel · order_strip · stalk_logic · stalk_view 새로), scripts/territory/ (scale_bar · scale_events · band_events 새로), scripts/field/night_suspicion.gd 새로

## 테스트
- Godot 4.8로 돌림 (이 PC에 4.7.2 없음): test_territory_logic 1392 · test_night_map_logic 626 · test_battle_logic 417 · test_battle_command 43 · test_battle_turn_stop 32 · test_stalk_logic 54 · test_test_preset 34 · ui_territory 398 · ui_battle 87 · ui_field 45 · ui_party 22 · ui_portal 23 · ui_gate 38 · ui_research 23 · ui_hunters 10, 모두 실패 0 · smoke_run_ui 에러 없음
- 깨짐 (이번 작업 전부터): ui_prologue_click 7 · ui_guide_click 10 · ui_hunters_click 가끔 타이밍 1
- MCP run_project는 못 돌림, 밸런스 리포트 안 돌림

## 기획과 다르게 한 것 · 남은 일 · 주의
- 임시 값: C-004 122 ~ 131 (저울 하루 이동이 느림 · 밀고자 회유 대상 · 순회 수사 대가 · 교단의 진격 [자동] 잠금 · 「야반도주」 이름 겹침 · 늦은 근무 시간 등)
- CLAUDE.md 핵심 규칙 요약의 「영주: 기본 공격 자동」 · 「[자동] 버튼은 모든 전투에 필수」가 옛 말 (안 고침)
- 버그 (안 고침): 마녀 재판이 특성 `gossip`을 찾는데 데이터 id는 `chatty`
- Godot 4.8 에디터 재저장분은 git stash 「godot-4.8-editor-resave」에 보관 (tooltip 등 값이 빠져 있어 살펴볼 것), 4.8이 고친 .import는 커밋하지 않음
- 사건 · 대사 문장은 모두 가안
