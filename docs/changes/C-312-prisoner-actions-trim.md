# C-312 · 지하 감옥에서 「기억 마시기」 · 「몸값」 없앰 (2026-12-25)

- 상태: ⬜ 확정 (2026-12-25 19:25 사용자 「기억마시기 삭제 몸값삭제」)
- 왜: 사용자가 포로 행동을 줄이기로 함. 「기억 마시기」로 얻는 기억은 지금 저녁 전투 (C-203)에서 쓰이지도 않아요.
- 영향 문서: `systems/dungeon.md` (맨 위 ⬜ 줄 · 3장) · `systems/battle.md` 7-2 · `systems/screens.md` (영주 메뉴 · 새벽 결산 · 확인 창 표) · `systems/rivals.md` · `systems/field-play.md` (북쪽 분노 내리기) · `systems/companion-roster.md` (드워프 호감) · `systems/crusade.md` · `systems/enemies.md` (심판관) · `systems/economy.md` · `systems/day-play.md` · `systems/buildings.md` · `game-plan.md` D8 · `data/enemies.csv` (심판관 note)
- 줄 번호는 2026-12-25 PC 코드 기준. 바뀌었으면 함수 이름으로 찾아요.

## 바뀌는 규칙 (전 → 후)

| | 전 | 후 |
| --- | --- | --- |
| 포로 버튼 | 심문 · 헌혈 · ~~몸값~~ · 설득 · 보관 · 팔기 · ~~기억 마시기~~ · 처형 (8개) | 심문 · 헌혈 · 설득 · 보관 · 팔기 · 처형 (**6개**, 순서 그대로) |
| 몸값 금화 | ~~도적 20 · 사제 40 · 수도사 50 · 드워프 80 · 심판관 150~~ | 없음 |
| 드워프 포로 돌려보내기 | ~~북쪽 분노 −20 · 드워프 호감 +15~~ | 없음. **다른 행동으로 옮기지 않음** (아래 「정한 것」 1) |
| 교회 포로 돌려보내기 | ~~의심 +3 (문서에만 있고 코드엔 없었음)~~ | 없음 |
| 기억 마시기 | ~~포로가 사라지고 「피의 도감」에 그 적이 「마심」~~ | 없음 |
| 피의 도감 창 · 출발 준비의 「피의 기억」 고르기 | 보임 | **숨김** (아래 「정한 것」 2) |

그대로: 포로 잡기 (제압) · 감옥 칸 수 · 포로 음식 · 탈옥 · 하루 한 가지 · 헌혈 · 설득 · 보관의 숫자.
심문 · 팔기 · 처형도 **이 파일에서는 안 바꿔요** (사용자 답 대기, 아래 「정할 것」).

## 정한 것 (삭제하면서 어긋나는 곳 맞추기)

1. **북쪽 분노 · 드워프 호감**: 포로로 내리고 올리던 길만 사라져요. 분노는 공물 −15 · 사신 통행료 −30 · 거점 지킴 −30 · 안 간 밤 −15가, 호감은 장로 회관 선물 +10 · 드워프 의뢰 +20 · 드워프 영지민이 남아 막히지 않아요.
2. **피의 도감**: 지금 전투는 모두 새 전투라 싸워서는 기억을 못 얻어요 (`memories_gained`를 채우는 곳이 옛 `battle_logic.gd`뿐). 남은 길이 감옥뿐이었으니, 이걸 없애면 도감은 **영영 못 채우는 창**이 돼요. 도감과 피의 기억은 이미 C-203 3-3에서 없애기로 했으므로 (2026-12-22 사용자 결정) 화면 두 곳만 먼저 숨겨요. 도감 데이터 · 기억 카드 · 완성 보너스 · 옛 전투 코드를 지우는 일은 C-203 6/6에 그대로 둬요.
3. **옛 저장**: 갇혀 있던 포로는 그대로 남고 버튼만 줄어요. 저장 속 `memory_drunk` · `church_ransomed` · `dwarf_returned`는 읽지 않고 버려요 (받은 몸값 금화는 그대로). 이미 채운 도감 (`blood_book`)과 완성 보너스는 C-203 6/6 때까지 건드리지 않아요.

## 없어지는 말 (정리 때 `docs/`에서 검색해 0개여야 지움, `archive/` · `draft/` · `worklog/`와 아직 남아 있는 묶음 `C-203` 빼고)

- `기억 마시기` · `몸값` · `포로 돌려보내기` · `포로를 돌려보내면` · `포로를 몸값으로`

## 할 일

코드
- [ ] `scripts/territory/castle_logic.gd`: `PRISONER_ACTIONS`에서 `ransom` · `memory` 줄 빼기 · `prisoner_block_reason` · `prisoner_action`의 두 갈래 삭제 · 변수 `memory_drunk` · `church_ransomed` · `dwarf_returned`와 저장 · 불러오기 줄 삭제
- [ ] 없는 행동 id로 부르면 아무 일도 안 하게: `prisoner_block_reason` 맨 앞에서 `PRISONER_ACTIONS`에 없으면 「할 수 없음」 (지금은 모르는 id도 그날 행동을 써 버림)
- [ ] `scripts/territory/territory_scene.gd` `_prison_view` (4435) · `_prisoner_tip` (4471): 확인 창 글과 툴팁의 `ransom` · `memory` 삭제. 확인 창은 팔기 · 처형만
- [ ] `scripts/territory/territory_rules.gd` 403: `ransom` 표 삭제, 413쯤 「설득·몸값 외」 주석 고치기
- [ ] `scripts/run/run_state.gd`: 밤을 만들 때 `dwarf_returned`를 쓰는 묶음 (4124 ~ 4128) 삭제 · `_sync_prison_memories` (496)와 부르는 두 곳 (`book_state` · `memory_options`) 삭제
- [ ] `scripts/field/field_rules.gd`: `rage_prisoner_return` (324) · `favor_prisoner` (425) 삭제, 424 주석은 드워프 영지민 줄만 남기기
- [ ] `scripts/territory/ledger_ui.gd` 261: 「의뢰 · 몸값 · 밤 전리품」 → 「의뢰 · 밤 전리품」
- [ ] `scripts/territory/lord_menu.gd` `ITEMS` (22): 「피의 도감」 줄 빼기 → 작은 동그라미 **다섯**. `_fill_book`은 C-203 6/6에서 지움 (남겨 두면 안의 「지하 감옥 포로의 기억을 마실 수도 있어요」 문장은 지금 지움)
- [ ] `scripts/ui/dusk_scene.gd` 296쯤: 「피의 기억 (전투마다 한 번 · 5번 키)」 줄 묶음 삭제

테스트
- [ ] `tests/test_battle_logic.gd` `_test_blood_memory` 끝의 「지하 감옥: 기억 마시기」 묶음 (1872 ~ 1879) 삭제. 앞의 옛 전투 기억 검사는 그대로
- [ ] `tests/test_territory_logic.gd` `_test_prison` (2191쯤): 몸값 검사를 「버튼 6개 · `ransom` · `memory`를 불러도 금화와 포로 수가 그대로이고 그날 행동도 안 씀」으로 바꿈. 뒤 검사가 「포로 2명」을 전제로 하니 포로 하나를 직접 빼 맞춤. 62줄 이름에서 「몸값」 빼기
- [ ] 새 검사: 옛 저장 (`memory_drunk` · `church_ransomed` · `dwarf_returned`가 든 것)을 불러도 에러 없음 · 포로 그대로
- [ ] 영주 메뉴 동그라미를 여섯으로 세는 클릭 테스트가 있으면 다섯으로

문서
- [ ] `dungeon.md` 3장: 「1막은 **헌혈 · 설득**(+ 보관)만 써요」, 확인 창은 「팔기 · 처형」, 두 행동 줄 삭제, 설득 줄의 드워프 호감 문장과 장인 포로 줄의 「몸값 없음」 빼기. 맨 위 ⬜ 줄의 「행동 3개」 → 「행동 2개」, 제목의 행동 목록도
- [ ] `game-plan.md` D8: 「1막은 헌혈 · 설득 (심문 · 처형 · 팔기는 1막 뒤로)」
- [ ] `battle.md` 7-2 「얻기」의 감옥 문장 삭제 · `screens.md` 영주 메뉴 「여섯」 → 「다섯」과 「피의 도감」 빼기, 밝은 창 목록 (C-217 줄)의 「피의 도감」 빼기, 새벽 결산 「의뢰와 전리품」, 확인 창 표 「포로 팔기 · 처형」
- [ ] `rivals.md` 40 · `field-play.md` 370: 「· 드워프 포로 돌려보내기」와 「· −20」 빼기. `companion-roster.md` 158: 「드워프 포로 돌려보내기 +15」 빼기
- [ ] `crusade.md` 60 · `enemies.md` 297 · `data/enemies.csv` 심판관 note의 몸값 150 빼기 (`csv_to_tres.gd` 다시 돌리기)
- [ ] `economy.md` 109 (「포로 몸값·장날」 → 「장날」) · 120 · `day-play.md` 270 · `buildings.md` 370
- [ ] `C-203` 3-3 · 8-2 · 단계 3의 「기억 마시기」 → 「감옥 쪽은 C-312에서 끝」 · `C-004` 54번 줄의 「몸값 없음」 빼기
- [ ] `draft/magic-world.md` 정할 것 4 (포로 돌려보내기를 장로 회관으로) 삭제 · `draft/old-changes-leftovers.md` ③의 「선택지 3」 → 「선택지 2 (헌혈 · 설득)」

## 정할 것 (이 파일에서 구현하지 않음 → 정리 때 `draft/old-changes-leftovers.md` ③으로 옮김)

- **심문**: 눌러도 얻는 것이 없어요. 정보 (`castle.intel`)를 쓰는 곳이 꺼 둔 옛 걷는 필드 (`field_scene.gd` → `run_state.reveal_intel`)뿐이고 지금 밤 지도는 안 읽어요. 살릴지 뺄지.
- **팔기 · 처형**: 기준 문서는 「1막 뒤로」인데 버튼이 남아 있어요. 뺄지.

## 확인

- 테스트: `test_territory_logic` · `test_battle_logic` · `test_night_map_logic` · `test_save_migrate` · `ui_territory_click`
- 사람 적을 [제압]으로 잡아 온 날 낮 → 영주 집 [지하실] → 감옥: 버튼이 심문 · 헌혈 · 설득 · 보관 · 팔기 · 처형 여섯 개
- 팔기 · 처형을 누르면 확인 창이 그대로 나옴
- 영주 메뉴 (C)에 「피의 도감」이 없고 나머지 다섯이 빈틈없이 이어짐. 출발 준비 화면에 「피의 기억」 줄이 없음
- 새벽 결산 → [내역 펼치기]에 「의뢰 · 밤 전리품」
- 포로가 있던 옛 저장을 이어하기 해도 포로가 그대로 있음
