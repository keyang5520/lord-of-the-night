# 옛 이야기 걷어 내기 (소스 정리 다음 단계)

## 정한 것
- 걷는 필드 · 옛 전투 (BattleLogic) · 고정 전투 10개 런 · 옛 성장 갈림길은 2026-12-28에 지움. 되살리지 않음
- 새 런의 기본값은 새 이야기 (`RunState.default_story = true`). 옛 이야기를 보는 테스트는 첫 줄에 `RunState.default_story = false` (`grep -l "default_story = false" tests`로 30개)
- 밤이 다음 낮에 넘기는 값은 `NightMemo` 하나로. 새 `field_flags` 열쇠를 만들지 않음
- 저장 바꾸기 전에 `tests/fixtures/saves` (개편 직전의 진짜 저장 5개)와 `test_save_migrate`가 통과해야 함

## 순서 (한 단계 = 커밋 하나)
1. **옛 이야기 저장을 어떻게 할지**: 권함 = `GameState._parse_save()`에서 `oath_story`가 거짓인 저장은 「이 저장은 지난 판의 이야기입니다」로 알리고 안 엶. 이것을 정해야 2 ~ 5를 할 수 있음
2. **테스트 영지**: `data/run/test_mid_day6*.json` · `test_solo_day1.json`을 `"oath_story": true`로. `ui_save_click` · `ui_ending_click` 등이 따라 바뀜
3. **갈림길 접기 (`oath_story` 약 120곳)**: 함수 이름 기준
   - run_state.gd (56곳): `night_encounter` `hunter_slots` `held_hunters` `cellar_due` `grant_oath` `lord_start_skills` `lord_known` `next_skill_pick` `pick_text` `_baron_dawn` `_finish_vanguard` `deploy_options` `rage_on` `make_night_map` `_random_visitor` `_wire_board` `story_night` `_rescue_dawn` `_story_dawn` `main_quest_stage` `main_quest_line`
   - night_map_logic.gd (20곳): `foe_mult` `_site_mult` `place_jonas` `place_prep` `_make_pin` `_add_rage` `_place_strong` `fang_too_early` `side_open` `_first_night_entries` `resolve_battle` `add_battle_loot`
   - territory_scene.gd (15곳) · dark_battle_scene.gd (8곳) · opening_quest.gd (`static var oath`, 14곳) · quest_log · companion_table · first_days_ui · reward_scene · dusk_scene · journal_window
   - 데이터: `data/quests`의 옛 서장 · 옛 메인 단계 표, `main_quest.csv`, `prologue.csv`
4. **접고 나면 아무도 안 부르는 것**: 이웃 영지 분노 (`rage_on()`이 늘 거짓 → `realm_rage` · 순찰대 · 포위 · 사신 · 반격), 옛 감찰 (`AuditScene`에서 남작이 아닌 갈래), 무작위 모험가 (면접 · 대기 · 내보내기), 동료 특기 (`PERKS`), 영주 카드 옛 id 옮기기 (`old_card_map`)
5. **나누기**: 남은 `run_state.gd`에서 제 저장 (`to_dict` · `from_dict`)을 갖는 것부터 — 남작 깃발 · 결전 (`_baron_*`) → `BaronFlag`, 구출 (`rescue_*`) → `RescueLog`, 귀환 보상 → `Spoils`. `territory_scene.gd`는 안쪽 클래스 `GridView` · `PeopleLayer`를 파일로

## 정할 것
- 1번: 옛 이야기 저장을 버릴지
