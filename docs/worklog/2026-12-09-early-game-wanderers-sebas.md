# 2026-12-09 · 초반 정리: 떠돌이 3명 시작 · 일은 직접 배치 · 세바스 대화창 · 말풍선

## 한 일
- **시작**: 영지민 0명 + 영주 집 · 창고 · 폐허. 1일 06:00 성문에 정해진 떠돌이 3명 (한스 · 그레타 부부 + 엘시, 솜씨 ★1 고정) → 뒤집힌 카드 3장, 클릭하면 뒤집힘, 「함께 영지로」
- **일은 플레이어가 배치**: 처음 일 없음 (영지민 명단 줄마다 [일 ▾]). 일 나눔: 건축 · 채집 · 식량 + **요리**(식당) · **세금**(징세소, 새 솜씨 **지능**) · 주인(나머지 건물). 솜씨 이름 나무 → **벌목**, 돌 → **채광**
- **성문 면접 확률**: 매일 아침 대신 낮 · 밤 아무 때나 시간마다 낮은 확률 (`gate_visit_chance` 0.06, 1~2명)
- **하루 끝 보고 창 없음**: 바로 다음 날로 (`show_day_report = false`)
- **알현 · 청원 꺼 둠** (`audience_on = false`, 상태창 칭찬 · 경고도). 드워프 식탁 · 숭배자 「구울 후보」 청원은 지움
- **세바스**: 지도에서 안 보임. 새 게임 오프닝은 화면 아래 **세바스 대화창** (얼굴 + 긴 글 상자 + ▶, 클릭 = 다음 말, 마지막 말에 [안내 받기] [혼자 하기]). 1일 첫 일은 고르지 않고 「움막부터」 → 움막 짓기 도구 → 움막 하나 더 → 식당
- **영지민 혼잣말 말풍선**: 집 없음 · 배고픔 · 피로 · 빈혈 · 일 없음 > 의심 30/60/80 · 짝사랑 · 가족 · 모닥불 · 공사 > 기분. 화면에 2개, 같은 사람 2시간에 한 번
- 안내(튜토리얼) 고침: h_builder 단계 추가, 식당 짓는 중엔 요리사 단계를 어둡게 안 함, 단계가 바뀌면 창 닫힘

## 바뀐 곳
- 기준 문서: systems/residents.md · day-play.md · screens.md · audience.md · territory.md · buildings.md · day-cycle.md · resources.md · logistics.md · story/act1-tutorial.md · game-plan.md
- 코드: scripts/territory/ (gate_logic · resident_book · building_data · territory_guide · territory_scene · first_days_ui · castle_logic …), 새 파일 `chatter_logic.gd` · `chatter_table.gd` · `scripts/ui/sebas_dialog.gd`
- 데이터: data/territory/ residents · gate · guide · todos · petitions.tres, 새 `chatter.tres`

## 테스트
- 통과: test_territory_logic · ui_territory_click · ui_gate_click · ui_guide_click · ui_portal_click · smoke_run_ui
- 안 돌림: test_battle_logic · test_night_map_logic · ui_battle_click · ui_hunters_click (이번에 안 건드림)

## 기획과 다르게 한 것 · 남은 일 · 주의
- 확정 파일(C-0nn) 없이 채팅에서 바로 바꾼 것들. 수치는 임시 (성문 확률 0.06 · 말풍선 간격 3초 · 지능 ★ 배율)
- 밸런스 다시 봐야 함: 3명 시작 + 확률 성문으로 감찰 「영지민 40」 · 2단계 「영지민 20」 · 식량이 맞는지
- 주인 건물(대장간 · 병원 · 약초방 · 선술집 · 교리당 · 군사시설 · 마력 발전소)의 일은 사용자가 따로 정할 예정 (지금은 「주인」)
- 알현은 꺼 둠 — day-cycle · day-play · day-events · residents · territory · buildings 문서에 알현을 말하는 줄이 남아 있음
- 말풍선 대사 · 세바스 오프닝 대사는 임시 (writer로 다듬을 것)
- `ui_territory_click`은 가끔 마우스 타이밍으로 실패함 — 다시 돌리면 통과
