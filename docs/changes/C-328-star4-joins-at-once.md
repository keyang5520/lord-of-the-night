# C-328 · 찾아온 ★4는 바로 합류, 숙소가 없으면 아무 건물에서 잠

> ⬜ 확정 (2026-12-28, 사용자 「별4짜리는 받아도 등록이 안돼? 없는데?」 → 「그냥 아무건물이나 일단 자고 거기는 디버프가 있겠지? 나중에 열리는거에서 잠녀 디버프없고 맞지?」). 문서만 씀, 코드는 Claude Code에서. 원인은 코드를 읽어 찾음 (게임을 돌려 보진 않음).

## 왜

「찾아온 사람들」에서 ★4 관리인 (핀치 · 마르타 …)을 골라도 관리인 탭에 없음.

- `run_state.gd` `join_named_recruit()`가 `recruit_room("sup")`을 물음 → 동료 숙소가 없거나 관리인이 4명이면 합류하지 않고 `quests.waiting`에만 들어감. 관리인 탭은 `territory.companions`만 봐서 안 보임
- 동료 숙소는 연구 「객실」 뒤에야 지을 수 있는데 첫 ★4는 8일 아침에 옴
- 버그 ①: 낮 보상 창 (`quest_reward_window.gd` `next()`)이 결과 글을 받고도 남은 보상이 없으면 바로 닫혀 「손님방에서 기다립니다」를 못 봄
- 버그 ②: `take_recruit()`가 `recruit_gone`에 넣은 것을 `_sync_board()`가 떠난 사람으로 읽어, 기다리는 사람이 일지에 「떠남」으로 적힘

## 바뀌는 규칙 (전 → 후)

| | 전 | 후 |
| --- | --- | --- |
| 찾아온 ★4 관리인의 합류 | ~~동료 숙소가 있고 관리인이 4명보다 적어야. 아니면 손님방에서 기다림~~ | **고르면 바로 합류.** 숙소 · 4명 제한을 안 봄 |
| 숙소 침대가 없는 관리인이 쉬는 곳 | ~~영주 집 바닥~~ | **다른 건물**: ① 맞는 건물 → ② 식당 → ③ 영주 집 (다 지은 것 중 앞에서부터) |
| 그때 피로 (쉬는 날) | −30 / 일 | **그대로 −30** (숙소의 절반 = 디버프) |
| 동료 숙소 침대 (한 채 4명) | −60 / 일 | **그대로 −60** (디버프 없음) |
| 화면 | 어디서 자는지 안 보임 | 관리인 상세에 「잠자리」 한 줄 |

- **디버프는 쉬는 날 피로가 절반만 풀리는 것 하나.** 효율 · 기분은 안 깎음. 감독한 날은 숙소가 있든 없든 전처럼 +15
- 건물에서 자도 그 건물의 집 자리 · 일하는 칸 · 감독 칸을 차지하지 않고 생산도 안 바뀜
- 숙소를 다 지으면 옮기는 조작 없이 그날부터 숙소 침대를 씀. 5번째부터는 다시 다른 건물
- **안 바뀌는 것**: 의뢰 게시판 **영입 쪽지**의 조건 (동료 숙소 + 관리인 4명까지, 받기 전에 까닭이 보임). 찾아온 ★4도 그 4명에 셈 · 밤에 함께 나가는 동료의 잠 (집, 없으면 영주 집 바닥 −30)

## 할 일

### ① 바로 합류 — `scripts/run/run_state.gd` `join_named_recruit()`
- [ ] 자리 확인을 밤 동료 (`hunter`)일 때만:
```gdscript
if String(info.kind) == "hunter" and recruit_room("hunter") != "":
	return ""
```
- [ ] 관리인 결과 문장 끝에 잠자리: 숙소 침대가 아니면 ` 동료 숙소가 없어 %s에서 잡니다. (쉴 때 피로가 절반만 풀림)`. 침대가 있는데 모자란 것이면 「동료 숙소가 가득 차」. 막 합류한 사람은 `sync_companions_to_territory()` 뒤에 물어야 잠자리가 나옴
- [ ] `recruit_room()` · `RECRUIT_SUP_CAP`은 그대로 (게시판이 씀)

### ② 하던 저장 · 일지 「떠남」 — `scripts/run/quest_log.gd`
- [ ] `_sync_board()`의 `recruit_gone` 반복에서 `waiting.has(qid)`면 건너뜀
- [ ] `_join_waiting()`에서 합류하면: `board.recruit_done`에 없을 때 넣고, `sides["sq_rc_" + qid]`의 status가 「left」면 「active」로 되돌린 뒤 `_end(..., "done", ...)`. 전에 잘못 적힌 「떠남」이 「끝」이 됨
- [ ] 따로 옮기는 코드는 필요 없음: 영지 화면의 `_refresh()` → `quests.update()` → `_join_waiting()`이 불러온 저장의 `waiting`을 바로 합류시킴
- [ ] `take_recruit()`에서 바로 합류했을 때도 `recruit_done`에 넣음

### ③ 결과 글이 남게 — `quest_reward_window.gd` · `territory_scene.gd`
- [ ] `QuestRewardWindow`에 `var last_note: String`. `next(note)`에서 `closed`를 부르기 전에 `last_note = note`
- [ ] `_open_quest_reward()`의 `closed` 처리: 창을 비우기 전에 `last_note`를 받아 두고, `_refresh()` **뒤에** `_log(글)` + `_prompt.text = 글` (빈 글이면 안 함). 퀘스트 전리품을 고른 글도 같이 남게 됨
- [ ] 확인 창의 「자리가 없으면 손님방에서 기다려요」 두 곳 (`quest_reward_window.gd` · `reward_scene.gd`)을 바꿈. 관리인이고 숙소 빈 침대가 없을 때만 「동료 숙소에 빈 침대가 없으면 다른 건물에서 자요 (쉴 때 피로가 절반만 풀림)」, 있으면 줄 없음. 밤 동료면 지금 글 그대로

### ④ 잠자리 — `scripts/territory/territory_logic.gd`
- [ ] 한 곳에서 정하고 피로 · 그림 · 글이 같이 씀:
```gdscript
## 관리인의 잠자리 (C-328): 쉬는 사람부터 숙소 침대 (한 채 4), 없으면 맞는 건물 → 식당 → {} (영주 집)
## {id: {"building": 건물 또는 {}, "bed": 숙소 침대인가}}
func sup_sleep_places() -> Dictionary
```
  - 침대 순서: 지금 피로 계산처럼 `companions` 순서로 **쉬는 관리인 (감독 안 하는)** 먼저, 남으면 감독 중인 사람
  - 다 지은 (`days_left == 0`) 건물만. 맞는 건물은 `sup_fits()`, 여러 채면 `buildings` 순서 첫 채
  - 숙소가 여러 채면 첫 채부터 4명씩
- [ ] 하루 끝 피로 (「6. 피로」): `lodging_left` 셈 대신 이 함수의 `bed`로 `fatigue_lodging` / `fatigue_floor`. **반복 전에 한 번만** 부름 (도는 중에 `unassign`으로 바뀌지 않게). 숫자는 그대로

### ⑤ 보이기
- [ ] `territory_scene.gd` `_draw_resting_companions()`: 모두 한 곳 앞이 아니라 각자 잠자리 건물 앞에 💤. 앞에 서는 간격 · 줄 규칙은 그대로, 세는 `i`를 건물마다 따로. `{}`면 영주 집 (`castle_rect`)
- [ ] `companion_table.gd` `_sup_detail()`과 지도 옆 관리인 창 (`sup_side.gd`)에 한 줄: 「잠자리: 동료 숙소」 / 「잠자리: 식당 · 쉴 때 피로가 절반만 풀림」 (뒤의 것은 주의 색). 툴팁 「동료 숙소를 지으면 피로가 다 풀려요 (연구 「객실」)」
- [ ] `building_panel.gd`의 해제 버튼 툴팁 「감독 해제 (동료 숙소에서 쉼)」 → 「감독 해제 (쉬러 감)」

### ⑥ 기준 문서
- [ ] `systems/companion-roster.md`: 1장 관리인 피로 줄 · 5장 「찾아온 사람들」 (자리가 없으면 … → 고르면 바로 합류). 4장 영입 쪽지는 그대로
- [ ] `systems/companions.md` 2장: 쉼 줄 · 「동료 숙소 앞 💤」 → 잠자리 건물 앞
- [ ] `systems/buildings.md` 동료 숙소 줄 · `systems/screens.md` 관리인 도트 (쉬는 자리) · 낮 퀘스트 보상 창 · 관리인 상세
- [ ] `docs/data/buildings.csv` `barracks_rest`의 effect · tooltip: 「영주 집 바닥」 → 「다른 건물」, 「동료」 → 「관리인」 (밤 동료는 집에서 잠). `tools/csv_to_tres.gd`를 돌림
- [ ] `game-plan.md` 동료 · 관리인 줄과 피로 줄

## 없어지는 말
- `자리가 없으면 손님방에서 기다렸다가`
- `침대가 모자라면 영주 집 바닥` · `침대가 모자란 동료는 영주 집 바닥` · `관리인은 침대가 없으면 영주 집 바닥`

(밤 동료의 「집이 없으면 영주 집 바닥 −30」은 남음.)

## 확인
- 테스트 (`test_people_c308.gd` 또는 `test_territory_logic.gd`에 더함)
  1. 숙소 없이 `take_recruit("rc_tax_officer")` → 바로 `territory.companions`에 있고 `waiting`은 빔
  2. 관리인이 이미 4명이어도 합류. 이때 게시판 `recruit_room("sup")`은 여전히 막힘
  3. `waiting`에 `rc_cook`이 있고 일지가 「left」인 저장 → `quests.update()` 한 번에 합류, 일지 「done」, 두 번 불러도 한 명
  4. 쉬는 관리인 피로 80: 숙소 없음 → 50, 숙소 있음 → 20. 숙소 하나에 쉬는 사람 5명 → 4명 −60 · 1명 −30
  5. 잠자리: 맞는 건물 있음 → 그 건물, 없음 → 식당, 식당도 없음 → 영주 집, 짓는 중인 건물은 안 씀
- 화면 테스트: 낮 보상 창에서 ★4를 고르면 창이 닫힌 뒤 안내 글 · 영지 기록에 이름이 있고 관리인 탭에 줄이 있음
- 직접: 숙소 없이 8일 아침 감찰을 통과 → 핀치나 마르타를 고름 → 관리인 탭에 바로 보이고 상세에 잠자리와 「절반만 풀림」. 숙소를 지으면 「잠자리: 동료 숙소」로 바뀜
