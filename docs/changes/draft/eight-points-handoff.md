# 1막 개편 이어받기 (2026-12-28 4라운드에서 멈춤)

새 세션에서 할 말: **「docs/changes/draft/eight-points-handoff.md 읽고 이어서 진행해줘」**

## 어디서
- 폴더 `G:\LordOfTheNight\lord-of-the-night`, 브랜치 `main` (개편 버전 + 옛 main 병합 00a25e8d). 옛 main = `origin/main-old`. 작업 폴더 `.claude/worktrees/…`와 `eight-points` 폴더는 지워졌음
- 한 일과 테스트 상태: `docs/worklog/2026-12-28-eight-points.md` · `-2.md`
- Godot `G:/Godot/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe`. 테스트는 `python tests/run_tests.py` (이름 일부를 주면 그것만)
- 플레이 저장 폴더 `%APPDATA%\LordOfThenight_eight_points` (`project.godot`의 custom_user_dir). 테스트는 `--script`로 돌리면 저장이 저절로 따로
- 창을 띄울 때는 `--position 6000,6000 --audio-driver Dummy`로 화면 밖에

## 점수 (스토리 / 전투 / 첫 플레이 / 흐름 / 소스 / 디자인) — 목표 모두 8
개편 전 6.5/6/5.5/5/5/6.5 → 2차 8.5/7.5/8.0/7.5/6.0/7.5 → 3차 8.0/7.5/7.5/7.0/6.5/8.0. 5차 (2026-12-29, 75e81543, 새 심사자 둘, 소스는 안 봄) **8.5/7.5/7.5/7.0/–/7.5**. 4차 (2026-12-29, 커밋 d4be2716) **8.0/7.5/7.5/7.0/6.5/8.0** (3차와 같음. 전투 · 디자인 심사자는 옛 점수를 먼저 봄)

## 다음 순서
1. ✅ 흐름 (병합 뒤 다시 잼, 한 판씩): 두 길 모두 11일에 각성 ②, 11일 아침 피 공포 79 · 자애 65, 14일에 결전 승리. 피 값은 안 바꿈. 볼 것: 공포 판은 14일 새벽 금고가 0
2. ✅ 디자인: 상점 상품 셋 (고칠 것 없음) · 공포 두 줄 · 여섯 ~ 여덟 명 전투 화면 (4번 스킬 안 가림, 민병 · 용병 그림은 있는 적 그림을 빌림 → 전용 그림은 나중에 (사용자))
3. ✅ 전투: 해골 (`power_rules.tres` skull_weight) · Lambda 오류 둘 · 결전 (평범한 칙령, Lv 7 / 8, 40판): 엘린 있는 넷 85 / 93%, 엘린 없는 넷 3 / 28% → 판 사이 회복 50% (`finale_rest_alone`)으로 30 / 50% 안팎, 용병은 힘을 60%로 (`hired_*`) 엘린 없는 넷 70% 안팎
4. ✅ 소스: 로직 테스트 51개 모두 초록 (거의 옛 기대값, 게임 버그는 통치 저울 설명 글 하나). 못 누르던 「늦은 근무」 지침을 지움. **클릭 테스트는 아직 옛 화면 기준이 남음** (guide · territory · new_story · gate · ledger · research · smithy · portal · party · land · day_scenes · reward_skill · title · rescue_more · people · field · skill_fx · rescue_night)
5. ✅ 새 게임 → 엔딩 (전투 · 보상 · 엔딩마다 껐다 켬): 자애 · 공포 둘 다 12일 승리, 각성 ② 11일 / 10일. 4차 채점 끝, 심사가 찾은 버그 (방어전 도중 나가 새 게임을 하면 밤 전투가 안 열림)는 고침 (`GameState._reset_session`)
   **5라운드 (2026-12-29) 끝.** 첫 플레이 · 전투 · 흐름 담당이 고치고 스토리 · 디자인은 부탁받은 것만. 전체 테스트 3번: 83/105 → 87/104 → 87/104 (2 · 3번째 실패 목록 같음: 옛 화면 기준 클릭 16 + 꺼 둔 일 내기 test_day_scenes)
   **6라운드에서 고칠 것 (효과 큰 순서)**
   - 흐름: 자애로 답해도 저울 +30에 잘 안 닿음 (네 판 중 한 판, 9일. 공포는 6일) → 조용한 밤에도 다정한 선택 하나 · 요나스를 살리면 저울 + · 또는 문턱 30 → 20 / 의심 60에 꼭 겪는 사건 하나 / 7 · 8일 밤이 얇음 / 결전 전 굶주림에 대가가 없음
   - 첫 플레이: 1 · 2일 낮이 고리 따라 누르기 → 2일은 할 일을 먼저 보여 주고 순서를 맡김 / 1일 할 일이 08:54에 끝나고 저녁까지 감음 / 안 쓰는 조절 (근무 시간 · 식사 · 즉시 취침)이 첫날부터 보임
   - 전투: 바르그 (11일)가 결전보다 어려움 (3초 손: 8% 대 100%) / 「치켜든 횃불」 노림이 실제로는 안 나옴 (`dark_menace.gd:176`, `lord_shown_kinds`가 비어 있음) / 시작 스킬이 거의 최선 / 어둠 속 노림에 「낚아채면 끊김」을 안 알려 줌 / 남 15칸은 어떤 손으로도 0%
   - 디자인: 전투 제목이 상자를 넘침 (`dark_battle_scene.gd:306`) / 난전에서 몸과 큰 글이 겹침 / 밤 지도 글이 길에 묻힘 / 동료 카드 글자 / 글꼴 섞임
   - 스토리: 남작 처리와 공포 엔딩의 끝맛 · 기록청 장의 고정 글 (`ending_text.gd:54`)
   - 소스 (4차 지적 그대로): 클릭 테스트를 짧은 길 5 ~ 6개로 · `run_state.gd` 나누기 · 저장 열쇠 표
   - 오류 하나: `territory_scene.gd:630` layout_dock_stack `!is_inside_tree()` (진행에는 영향 없음)
6. 8점 뒤: 전체 테스트, `CLAUDE.md`를 지금 규칙으로, 저장 폴더 이름 정하기

## 사용자가 정한 것
- 공포는 **영지민에 대한 공포** (적이 겁먹는 것 아님), 핵심 이득은 피, 약버프. 자애는 약너프
- 각성 ②는 늦어도 누구나 결전 전에. 승급 · 각성할수록 영주 식사가 늘어 피를 끝까지 씀
- 금화 벌이는 줄이고 쓸 곳 늘리기. 덜어 내기 (정체 숨기기 · 등불과 상관없으면 1막에서 뺌, 하루 큰 일 하나)
- 동료 3성 · 후반 연구와 건물 · 종족 마을 의뢰는 2막. 2막 = 세 영지와의 관계, 3막 = 제국 (카시안)
- 칙령 32장 · 한 줄 다섯 칸 · 하루 한 장 내림. 브람 → 하겐. 음악은 상업 이용 가능한 것만 (코드 합성)
- 테스트는 최소로, 8점 뒤 전체 한 번. 푸시는 말할 때만. C 드라이브에 복사하지 않음. 궁금해서 하는 질문은 답만

## 일하는 방식
담당 다섯 (흐름 · 스토리 · 전투 · 디자인 · 소스)을 에이전트로 띄워 자기 칸을 맡기고, 심사는 고치지 않은 새 에이전트가. 아래는 담당마다 멈춘 곳 (줄 번호 · 게시판 이름은 그때 기준, `board\…`는 이 파일로 대신함)

---
# 담당: flow

# 4라운드 멈춤
전체가 컴파일되고 test_day_flow 통과. 아래 숫자 가운데 「안 잼」은 마지막 조정 뒤 자동 플레이로 확인하지 않은 것.

## 끝낸 것
- **끄기**: `TerritoryRules.act1_off` (일 내기 · 빵/남매 · 바람 · 축제 · 기침 · 마을 의뢰 · 사자 대화창 · 먼 영주 표시 · 길 위 서브 넷), 쉬는 심부름 `ErrandTable.off` = d5 d6 d8 d9 d10. 4일 사자는 심부름이 대신
- **K1** 연구를 시키고 창을 닫으면 영지로 올라옴 · Esc = 영지로 (캡처 확인). **K2** 움막 고리 (좌표 확인). **K3** CSV 쉼표 (다른 CSV 8개도 봄, 그 한 줄뿐). **K4** 1일 안내 중 새 건물 알림은 기록만, 해 진 뒤 글
- **11일 밤 멈춤**: 봇 문제였음 (결전 길의 거점에서 막아선 무리에게 답을 안 함). 게임 쪽은 [귀환]을 누르면 까닭을 말하게 함
- **서장 25 → 22단계**, 할 일의 「1/25」 숨김
- **공포 · 자애** `RulePath`, 할 일 상자 한 줄. **각성** 1막은 둘까지, 「각성까지 피 n (하루 식사 피 n)」 한 줄
- **금화**: 버는 양 줄임, 상점 상품 셋 (`ShopLogic` DEAL_TEXT · deal_price · reset_deals), 상점은 9일에 저절로 열림
- **오늘의 목표**: `goal_site` 가 ★♥◆만 가리킴, 안개 속이면 길목 (`way_point`, 「목표는 이쪽」). 봇 두 판의 1 ~ 12일 표에서 메인 자리에 붙음 (9일 s_t4, 10일 n_t4). 첫 지도 안내는 동쪽 등 하나
- **설명 글**: 길드 · 장날 · 우물 · 광장 · 교수대 · 창고 · 감찰 S · 관리인 % · 도움말 · 각성 n/2 · 「(구현 전)」 보너스 셋을 있는 것으로 · baron_back · people 보상. 울타리 · 빗물통은 8일 아침에 열림
- 테스트 통과: test_day_flow (공포 · 상점 검사 더함), test_town_growth, test_exclusive_items

## 반만 한 것
- 피 곡선 (안 잼): `awaken_costs` · `blood_altar_2` 재료 · `prep_blood` · `RulePath._blood_due` 를 마지막에 바꿈. 바꾸기 전 판에서는 두 길 모두 각성 ②에 못 닿음
- 6일 「수상한 상자」 목표 자리 (`night_map_scene.quest_rows` c1d): 고쳤지만 안 돌려 봄
- `test_oath_story` 458줄 스크립트 오류 (HAND_STEPS 검사, 원인 안 봄) · `test_day_scenes` 일 내기 1건 실패 · `test_nightmap_pins`는 마지막 변경 뒤 결과를 못 봄
- 상품 셋과 공포 한 줄의 화면은 안 열어 봄 → design(ad5fd80aeaee81405)을 아직 안 부름
- 문서 (buildings.md · resources.md · game-plan.md)에 새 숫자를 안 옮김

## 시작 안 한 것
- 세 판 비교 · 연구 갈래 막기 (어림 계산으로는 부지런해도 63 ~ 75%라 그대로 둘지 정할 것) · 바리케이드 (battle과) · 포고 카드를 1막에서 끌지 · 2일 물음이 어긋난 뒤 바로 보이는 일 · 첫 떠돌이의 비밀 · 새벽 소식 셋 상한 · 「회관 → 관리인 숙소」 같은 이름은 story

## 정한 숫자
- 공포: 문턱 −20 · 피난민 거절 −20 · 의심 40/70에서 효율 +15/25/35% · 새벽 피 6/9/12 (문 안 잠근 사람 수까지) · 문 잠금 +1/1/2 · 의심 +2/3/4 · 70부터 도주 30% (의심 +5) · 잠긴 집마다 판자 3 벽돌 3 음식 2 · 근무 +2시간 피로 +6 · 영지민 8이면 승급 (모자란 한 명마다 피 6)
- 자애: 의심 식음 −5 → −4, 대신 숨겨 줌은 하루걸러
- 피: 각성 45 · 55 (전 60 · 100) · 식사 3 → 5, 각성마다 +2 · 밤 피 비율 1/3 → 0.4 · 선발대 +25 · 화약 수레 +15 · 금고 피 40 → 30
- 금화: 밤 전투 ×0.7 · 메인 하위 단계 15 → 0 · 장 보상 20/40/60 · 방어전 150 → 60 · 감찰 S 160 A 100 · 금고 300/350
- 상품: 피 12 = 100 (+50) · 용병 120 (+60) · 깃발 150 (+100), 8일부터 하루 하나씩

---
# 담당: battle

# 4라운드 멈춤 (19:2x)
## 끝낸 것
- M1 다섯째 동료: `RunState.make_field_encounter` 옛 다섯 칸이 차면 그다음 번호로 함께 나감. 화면에서 여섯이 선 모습은 안 봄.
- 장신구: 20 → 10종 (뽑기 8 + 보스 2). 새 효과 7 (held_bite_25 · start_blood_2 · kill_haste · menace_half · church_cut_30 · fallen_lord_heal_20 · 영주에게도 되는 survive_once), 수치는 `DarkRules` 「장신구」. 없앤 열은 옛 저장을 읽을 때 `GearRack.GONE_TRINKETS`로 바꿔 줌. 효과마다의 테스트는 없음.
- 몸 밀림: `_push_apart` · `_nudge`. 적은 아군에게 안 밀리고, 불빛 속 적은 제 편에 밀려도 어둠으로 안 나감. 전용 테스트는 없음.
- M2: 같은 편 간격 넓힘, 커서 아래 적을 맨 앞에 · 둘레는 어둡게, 재주 글은 하나만. 눈으로 확인 안 함.
- M5: 약속 · 동료 대답 · 남작 말을 `DarkGimmickView` 한 줄에 세움, 「빛 속 한 방」은 말풍선이 있으면 발밑에. 눈으로 확인 안 함.
- test_text의 battle 글 (망루 · 석궁 망대 · 울타리 · 빗물통 · 바리케이드 · 피의 맹세 · 침착함은 실제로 노림 +1초 · 겁쟁이 · 동료 「고유」 줄 · 이름 부르기 · 방어 밤 · 함정 · 스킬 글의 임시 표시 · 길드 · 병원).
- 구출 진행표의 「모르는 적」: 낮에 빼낸 적이면 조용히 안 옴 (`DarkBeatRunner._spawn`). 그 심부름을 켠 구출 전투는 안 돌려 봄.
- 바리케이드: 남김 (적 −1 · 문 +4초). flow가 짓기 목록에 넣으면 됨.
- 난이도 M3 · M4: 값을 넣음. 마지막 측정 = 결전 세 판 (Lv8, 칙령 5, 16번씩) 엘린 있는 넷 75% · 다섯 69% · 엘린 없는 셋 44% · 넷 25%. 첫 · 둘째 판 통과는 88~100%. 밤 네 판 연속 (20번씩): 9일 넷 80%, 11일 다섯 55%, 앞선 측정으로 9일 셋 70% · 11일 셋 55%. 엘린 치료 50/8초 → 24/9초 (밤 9 · 11일의 넷 · 다섯은 28일 때 잰 값).
## 반만 한 것
- 하룻밤 용병: 전투 쪽만. `RunState.hire_tonight() · has_hired() · add_hired()`. 파는 쪽(flow)이 `hire_tonight()`을 부르기 전에는 안 나옴. 실제 전투로 안 돌려 봄. 깃발 "hired_night"는 `Flags` 상수로 옮길 것.
- 해골 (승률 어림)이 실제보다 무섭게 뜸: test_battle_power의 「1~4칸 가장 위험해도 해골 2」가 4. `BattlePower.foes`를 지금 전투에 다시 맞춰야 함. 같은 테스트의 남작군 배율 줄도 옛 기대값.
- 이름 통일 「경계 강적 · 강한 몹 → 강적」은 안 함.
- 문서: docs/systems/equipment.md 장신구 표 · battle.md 15장 (동료 수 배율 crowd_mult · finale_crowd, 응급 처치 24/9초) · companion-roster.md 피의 맹세가 옛 글.
## 시작 안 한 것
- M4의 「아낀 것이 셋째 판에 이어지게」를 위한 새 규칙 (지금은 HP · 피 이어짐과 25% 회복 그대로), 공포 약버프 · 징발병에 따른 난이도, 화면 캡처.
## 테스트
- 통과: menace · realms · companions · lord_skills · edicts · defense · baron_battles · ui_dark_battle_click.
- 남은 실패: test_dark_night 2 (귀환 때 돌아오는 피 — 새벽 정산이 바뀐 듯, 내 변경 아님으로 보이나 확인 안 함) · test_battle_power 2 · test_town_hunters 2 (제련소 · 동료 숙소 쪽지, 전투 밖).

---
# 담당: source

# 4라운드 멈춤 (이 세션에서 이어서 함)
**끝낸 것**
- `resolve_battle` → `scripts/field/night_battle_end.gd` (핀 종류별 won/lost 함수), 의심 · 잃는 전리품 셈은 값만 받는 `night_toll.gd`
- 서로 참조하는 덩어리: 심사 기준 157 (다른 담당 변경 뒤 169) → 가장 큰 것 51 (낮 화면). 영지 규칙 25 · 런 16 · 전투 16 · 밤 지도 5로 갈라짐
- 100줄 넘는 함수 30 → 3 (모두 battle 파일: `_show_result` · `_tick_unit` · `use_skill`)
- 깃발 열쇠 `Flags` (scripts/run/flags.gd), 설정 `GameSettings`, 빈 구역 제목 · `dasd` 삭제
- Lambda capture freed: `first_guide.gd`만 고침 (화면이 바뀌면 이을 일을 안 부름). 화면에서 재현 · 확인은 안 함
**반만 한 것**
- 전투 끝 처리 옛 · 새 비교: 끝까지 못 돌림. 찾은 차이 하나 (vq + 강적, 실제로 없는 조합)는 고침, 나머지는 글 (이름 · 「강적」)뿐
- night_sites · night_fight는 아직 night를 통째로 받음. 깃발 열쇠는 dark 폴더와 일부 `errand:` · `prep10:gold` 등이 글자 그대로
**시작 안 한 것**: flow가 끈 기능의 죽은 코드 · 화면 열어 보기 (ui_people_click · 밤 지도 하나) · evening_flow/opening_flow의 Lambda · 옛 이야기 코드 정리 (`open-decisions.md` 33 · 34)
**빨간 테스트** (18:58~ 돈 빠른 묶음, 그 뒤 다시 안 돌림. 규칙 변경 탓인지 내 이름 옮김 탓인지 안 가름): test_town_land · test_town_hunters · test_town_homes · test_town_people · test_town_suspicion · test_town_nights · test_nightmap_story · test_nightmap_villages · test_oath_story · test_main_quest_oath · test_baron_plan · test_dark_night. 앞쪽 몇 개는 $TMP/fast.out에 더 있음. test_edicts도 확인 필요
빠른 묶음 정확히는 30/49 통과. 위에 빠진 것: test_dark_battle_logic · test_battle_power · test_town_gold · test_town_growth · test_nightmap_pins · test_day_flow · test_typed_access(그 뒤 고침)

---
# 담당: story · design
- story: 4라운드 몫 끝 (하겐, 5일 한 장면, 식탁 연습, 엔딩 10장). 남은 것: 다른 장면의 농담 훑기, 해설의 「습니다 / 다」 섞임
- design: 흰 네모 · 밤 지도 이름표 · 파티 창 · 전리품 화면 끝. 남은 것: flow의 상품 셋 · 공포 한 줄 화면 다듬기

---
# 전체 테스트 때 볼 것

# 전체 테스트 때 볼 것 (테스트 이름 | 의심되는 원인 | 구현한 담당)
test_territory_logic | 옛 전투 · 옛 성장 (상한 8 · 동료 방향 고르기 · 옛 영주 카드) 삭제 뒤 안 돌려 봄. 옛 규칙 검사가 떨어지면 지우기 | source
test_night_map_logic | 위와 같음 (즉결 · 패배가 새 전투 기준으로 바뀜) | source
ui_territory_click · ui_reward_skill_click | 옛 영주 카드 · 모험가 ★4 · 5 화면을 보던 부분. 안 돌려 봄 | source
test_oath_story | 「p_…」 단계 표를 읽는 곳에서 'id' 없는 Dictionary (27단계 → 6장으로 바뀐 표) | flow
ui_*_click 가운데 첫 줄에 RunState.default_story = false가 있는 것 | 옛 이야기 기준으로 고정만 해 둠. 새 이야기로 옮기는 것은 다음 라운드 | source
test_night_map_logic | 나그네 피 10 · 의심 10으로 고친 줄, 결전 원군은 이웃 분노가 켜졌을 때만 | story
test_territory_logic | 하루 의심 감소 −3, 2일 「창문의 그림자」는 새 이야기에서 LieThread로 (옛 이야기 설정이 필요할 수 있음) | story
test_main_quest_oath · ui_main_quest_click | 1장 · 3장 답과 단서 문장 바뀜 | story
ui_lie_click · ui_baron_click | 식탁에 「손을 봤다는 사람」 줄이 더해짐 (놓친 목격자가 있을 때만), 머리 위 눈 그림 | story
ui_rescue_night_click | 결과 창 글이 합류 카드로 옮겨져 검사 문장을 바꿈 (다시 안 돌림). 「TalentLine」 4개 · 「영지 새벽: 바로 결산 창」 1개는 실패했음 (느린 기계의 시간 초과이거나 전투 · 흐름 변경) | design · battle · flow
ui_baron_evening_click | 엔딩 장수 12 → 13으로 고친 검사만 다시 확인 | design
ui_territory_click | 영주 초상 22×22 → 38×38 「가면」, 영주 패 글, 동료 카드 136×252 | design
ui_title_click | 시험판 줄이 dev_lines 뒤로 (--script면 보임) | design
ui_ending_click | 엔딩 화면 배치를 새로 함 | design
ui_party_click · ui_field_click · ui_smithy_click · ui_village_click | 작은 글자 10~12 → 13 (밤 지도 15)로 넘침 · 버튼 자리 | design
ui_new_story_click | 1일 안내 뒤 저절로 저녁으로 감기 (dusk_auto), 핑계 창, 3일 대장간 → 4일 농장으로 고쳐 둠. 고친 뒤 끝까지 안 돌려 봄. 앞선 실행에서 「누울 자리」 대사 1줄이 안 잡힌 적 있음 (기다림 시간 의심) | flow
ui_main_quest_click · ui_c308_click · ui_day_scenes_click · ui_market_click · ui_gate_click | 할 일 줄이 「그 밖에 n」에 접힘 → 누르기 전 scene._set_pref("todo_more", true) (뒤 셋은 넣어 둠) | flow
ui_ledger_click | 새 이야기 결산 창에 품삯 칩 · 「세금 먼저」 없음, 「오늘 살림」 한 줄 | flow
ui_land_click · economy_report | 승급 15명 · 피 30 · 판자 20 · 벽돌 20, 2단계 식사 4 | flow
ui_research_click | 새 이야기에서 연구 mana · noble · ash_furnace(1~3) · blood_*_3 숨김 | flow
test_dark_lord_skills · test_dark_battle_logic | J-1 스킬 효과가 늘어남 (장막 · 올가미 뒤 굳음, 속삭임은 어둠에 닿으면 멈춤, 불씨 삼키기 뒤 재사용 0) | battle
test_dark_realms · balance_dungeon | 영주 AI가 빛 속 망령을 낚아챔, 사제 · 망령 노림 | battle
ui_skill_fx | 손톱자국 · 멈춤 시간 기대값을 고치고 안 돌려 봄, 스킬 소리 이름이 늘어남 | battle
ui_rescue_night_click | 「TalentLine」 4개: 전투 쪽 원인인지 확인 안 함 | battle
ui_new_story_click (확인함) | 막힘 아님, 느린 것: 2일 낮만 따로 돌리니 식당 → 창고 → 농사 → 누울 자리 → 해 질 녘까지 넘어감 (scratchpad\flow_day2.gd). 테스트의 200초 제한을 늘리거나 1일 · 2일 이후로 나눌 것. 「누울 자리」 대사도 나옴 (앞에 「건축공」 안내가 끼면 그다음) | flow
ui_baron_click · ui_baron_evening_click | 식탁 셋째 질문의 새 고르기 (믿는 말 3/3), 11일 장부 첫 장 줄이 늘어남 | story
ui_ending_click · test_night_map_logic (엔딩 줄) | 이긴 판 엔딩에 두 장이 더해짐, 「1막 완료」 글이 늘어 넘치는지 | story
test_baron_plan | 부탁을 마친 말 (BOND_WON), 새벽에 동료의 요나스 한마디가 하루 하나씩 더해짐 | story
test_territory_logic · ui_land_click | 승급 12명 · 피 24 · 판자 15 · 벽돌 15, 감찰 영지민 12 · 의심 25, 의심 구간 10 ~ 69의 지원자 · 「곁눈질」 이름 | flow
ui_gate_click · test_main_quest_oath | 에버른 공부가 3일부터 | flow
test_night_map_logic · ui_field_click | 옆길 핀 둘 (이름 · 보상) · 이름 없는 무리는 점 | flow
test_oath_story · test_act1_order | 1 · 2일 밤 서장을 못 끝내면 (쉰 밤 포함) 이야기 날짜가 하루 밀림 | flow
ui_territory_click · ui_guide_click | 자원 칸 · 건설 묶음이 열릴 때만 보임 (옛 검사는 9개가 늘 보인다고 봄), 날짜 판 순서 「1일 · 마을 · 단계」 | design
ui_audit_click · ui_baron_click · ui_lie_click | 고르기 버튼이 글이 다 찍힌 뒤에 보임 (버튼 자체는 바로 있음) | design
ui_pause_click | 설정에 「글자 크게」 · 「또렷한 글자」 두 줄 | design
test_dark_battle_logic · test_dark_stage · test_dark_night | margin_top 95 · body_gap 29 · 노림 4초 · 피의 가호 45로 자리 · 회복 기대값이 어긋날 수 있음 | battle
test_baron_plan · ui_baron_click | 강적 · 결전 배율 (baron_rules.gd) 바뀜 | battle
ui_title_click · ui_pause_click | 배경음이 Music으로 옮겨짐, 설정에 배경음 크기 · 켜기 줄 | battle
test_night_map_logic | 옆길 핀은 해골 적어도 1, 곱하기 lane_mult | battle
test_dark_defense · ui_hunters_click | 문에 닿으면 바로가 아니라 12초 두드린 뒤 부서짐, 동료가 빠져나간 적을 막으러 감 | battle

- (source 3라운드) night_map_logic을 나눠 이름이 바뀜: test_night_map_logic · test_territory_logic · ui_field_click 한 번 돌려 볼 것. 불러오기는 통과, 실행은 안 함.
ui_territory_click · ui_guide_click · ui_gate_click | 5일부터 자원 칸 · 근무 · 식사 줄이 접힘 (누르려면 set_pref("materials_open"/"orders_open", true)), 건설 버튼 글은 meta "label" | design
ui_ending_click | 버튼이 한 줄 (EndingAgain · EndingNext), 완료 글은 ActDoneCard | design
ui_field_click | 이름표 자리 · 알림 상자 · 범위 점선 | design
test_oath_story · ui_oath_click · test_territory_logic | 서장 27 → 25단계 (숨 고르기 · 큰 울음소리 단계 없앰, 울음소리 연출은 그대로) | flow
ui_baron_evening_click | 10일 준비 창에 「금고를 연다」 (PrepGold_blood · PrepGold_bribe) | flow
test_battle_power · progression 관련 | 다음 레벨 경험 레벨 × 150 → 135, 옆길 +90 | flow
test_dark_lord_ai | 조심스러운 손이 7초 동안 어둠 속에 적이 없으면 불빛 속을 한 번 낚아챔 (「불빛 안은 안 건드림」 검사가 어긋남) | battle
test_dark_defense | 석궁 망대 20% · 꿰임, 빗물통 진창 · 물벼락 | battle
test_baron_plan · ui_baron_click | 결전 3판 이름 부르기 사이 5.5초, 등을 뺏긴 뒤 기름 단계 | battle
- J-4: 밤에 공포일 때 닫힌 덧창이 창 불빛을 가리는지 눈으로 보기 · hovel 1~3레벨 모습 (낮 화면, 저울 ±30 이상)
ui_reward_skill_click · test_dark_lord_skills · test_oath_story | 강적의 피 고르기에서 돌아보지 마 · 속삭임이 빠지고 쓰러뜨린 자리에서 바로 배움 | battle
ui_field_click · ui_oath_click | 강적을 이기면 결과 창 위에 BloodScene이 덮임 (건너뛰기 Esc) | battle
test_territory_logic · ui_day_scenes_click | 저울 단계 경계 ±50 → ±30, 이야기 선택의 저울 값 커짐, 하루 식음 1 | flow
test_night_map_logic | 바르그 뒤 큰길 비우기 · 강한 몹 표시 | flow
test_lie_thread | 웃어넘김 저울 +6 · 겁줌 −12 | flow
test_dark_companions · test_oath_story · test_rescue_night · ui_new_story_click | 1막 승급 · 사연 없음, 브란 ★2 합류. 3성 사연을 여는 검사는 rules.act1_last_star = 3이 필요 | story
test_baron_plan | 결전 적은 둘까지만 줄고, 판 사이 HP 25% 회복, 배율이 파티 레벨을 따라감 | battle
- (edict) test_town_nights · test_dark_night · test_dark_battle_logic · test_test_preset · test_people_c308 · test_town_land · test_nightmap_pins · ui_territory_click · ui_guide_click: 새 칙령 규칙에 맞춰 고쳤지만 문법만 확인하고 돌리지 않음. test_edicts는 통과. 칙령 효과 검사는 모두 test_edicts로 옮김
- (edict) 전투 승률: 새 칙령 (바람 탓 · 피의 군주 · 고개를 들지 마라 · 소문의 주인)이 난이도 곡선에 주는 영향은 안 잼. 너무 세면 cards.csv value만 낮추면 됨

- (source 4라운드) 아직 실패하는 빠른 테스트 = 규칙 · 이야기를 바꾼 담당이 맞출 것: battle — test_dark_night · test_dark_companions · test_dark_lord_skills · test_dark_realms · test_dark_battle_logic · test_dark_defense · test_battle_power · test_baron_battles / flow — test_oath_story (서장 순서 · 경험치) · test_main_quest_oath 2 · test_baron_plan 1.
test_edicts | 피의 서약 12% · 소문의 주인 3% (18%) · 절대 군주 15% | battle

- (source 4라운드, 화면 클릭) 옛 규칙 · 글 기준이라 실패가 남음: ui_gate · ui_portal · ui_day_scenes · ui_new_story (4라운드 전 코드에서도 같은 곳에서 실패) · ui_ledger · ui_market · ui_party · ui_reward_skill · ui_pause · ui_smithy (속성 새김이 2막으로) · ui_research · ui_oath 1건. ui_territory_click은 안 돌림.
- design 4R: ui_party_click (파티 카드 규칙이 바뀌어 검사 문장 고침) · ui_opening_battle_click (Esc = 건너뛰기) · ui_research_click · ui_field_click · ui_reward_skill_click · ui_ending_click (10장)
- (story 4라운드) ui_baron_evening_click · ui_gate_click · ui_baron_click · play_act1 · ui_c308_click: 엔딩 10장 · 식탁 연습 · 5일 행렬로 검사 줄을 고쳤거나 영향 있음, 아직 안 돌림
- (flow) test_main_quest_oath 4개 실패: 금화 15 (단계 금화가 바뀜) 3 · 「서장에서 못 구한 브란은 남은 일」 1. 금화 규칙이 정해진 뒤 검사 고치기
- (flow) test_day_flow: 심부름 d5 · d6 · d8 · d9 · d10을 껐는데 검사는 아직 d5를 골라서 68줄에서 멈춤
