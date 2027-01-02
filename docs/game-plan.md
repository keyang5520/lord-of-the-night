# 기획 지도

> 기획을 찾거나 고칠 때 **여기서 시작**해요. 큰 그림은 `plan/`의 다섯 장, 자세한 규칙은 `systems/`, 숫자는 `data/*.csv`가 기준이에요.
> 옛 통합 기획안은 `archive/game-plan-2026-12-29.md` (읽기만, 옛 전투 규칙이 섞여 있음).

**한 줄**: 정체를 숨긴 뱀파이어 영주 미라벨. 낮에는 다정한 영주인 척 마을을 키우고, 밤에는 어둠에 숨어 적을 낚아챈다. 들키면 끝이다.

## 큰 그림 다섯

| 축 | 문서 | 답하는 질문 |
| --- | --- | --- |
| 구조 | `plan/structure.md` | 무엇이 재미이고, 시스템끼리 무엇을 주고받나 |
| 스토리 | `plan/story.md` | 누구의 이야기이고, 1막은 어디서 끝나나 |
| 디자인 | `plan/design.md` | 어떻게 보이고 어떻게 조작하나 |
| 흐름 | `plan/flow.md` | 하루와 1막이 어떤 순서로 지나가나 |
| 사운드 | `plan/sound.md` | 언제 무엇이 들리나 |

## 시스템 지도

상태 — ✅ 구현됨 · 문서가 기준 / 🔧 구현됨 · 문서에 옛 규칙이 섞임 (문서 맨 위 ⚠ 먼저, 다르면 코드가 지금 규칙) / 🔨 만들어 놓고 해 보는 중 · 확정 파일이 기준 / 📝 구현 전 · 자유롭게 고쳐도 됨 / 💤 꺼 둠
**✅ · 🔧는 완료된 기획**이라 바꾸기 전에 알려야 해요 (`.claude/rules/plan-vs-code.md`).

| 시스템 | 상태 | 문서 (`systems/`) | 숫자 · 데이터 | 코드 (`scripts/`) |
| --- | --- | --- | --- | --- |
| 전투 | ✅ | `battle.md` | `data/battle/dark_rules.tres` | `battle/dark/` |
| 전투력 · 위험도 해골 | ✅ | `battle.md` 13장 | `data/battle/power_rules.tres` | `battle/battle_power.gd` |
| 적 · 강적 | 🔧 | `enemies.md` · `effects.md` | `enemies.csv` | `battle/dark/gimmicks/` |
| 성 앞 방어 | 🔧 | `crusade.md` | `data/battle/stages/` | `run/night_defense.gd` |
| 스킬 (영주 · 동료) | 🔧 | `skill-cards.md` · `skill-pools.md` · `bloodlines.md` | `skills.csv` | `run/lord_training.gd` · `run/vows.gd` |
| 성장 | 🔧 | `progression.md` | `units.csv` | `run/units.gd` |
| 장비 · 아이템 | ✅ 장비 / 🔧 아이템 | `equipment.md` · `items.md` | `equipment.csv` · `exclusives.csv` · `items.csv` | `items/` · `run/gear_rack.gd` |
| 칙령 · 귀환 보상 | ✅ | `cards.md` · `card-list.md` · `rewards.md` | `cards.csv` | `cards/` · `run/spoils.gd` |
| 동료 · 관리인 | ✅ 명단 / 🔧 상세 | `companion-roster.md` · `companions.md` | `companions.csv` · `hunters.csv` · `masters.csv` | `territory/hunters_logic.gd` · `foremen.gd` |
| 영지민 · 의심 · 공포 | ✅ | `residents.md` | `territory_rules.gd` | `territory/secret_logic.gd` · `resident_*.gd` · `run/rule_path.gd` |
| 포로 | ✅ | `dungeon.md` | `territory_rules.gd` | `territory/prison_side.gd` |
| 영지 지도 | ✅ | `territory.md` | `stages.csv` | `territory/territory_logic.gd` |
| 건물 | 🔧 | `buildings.md` | `buildings.csv` | `territory/building_*.gd` |
| 연구 | ✅ | `buildings.md` 1장 | `research.csv` | `territory/research_logic.gd` · `build_unlocks.gd` |
| 자원 · 생산 · 건설 | 🔧 자원 / ✅ 생산 | `resources.md` · `logistics.md` | `territory_rules.gd` · `material_sources.csv` (공급처) | `territory/logistics.gd` · `goods.gd` |
| 경제 · 상점 | 🔧 경제 / ✅ 상점 | `economy.md` · `merchant.md` | `territory_rules.gd` | `territory/shop_logic.gd` · `market_logic.gd` · `wage_ledger.gd` |
| 낮 활동 · 낮 사건 | ✅ | `day-play.md` · `day-events.md` | `territory_rules.gd` | `territory/day_scenes.gd` · `reason_events.gd` |
| 하루 순환 · 저장 | ✅ | `day-cycle.md` · `field.md` | — | `run/run_state.gd` |
| 밤 지도 | ✅ | `field-play.md` | `night_sites.csv` · `night_roads.csv` · `night_events.csv` | `field/` |
| 네 영지의 구역 | 🔧 | `field-map-01.md` · `02` · `03` | `night_sites.csv` | `field/night_sites.gd` |
| 종족 마을 | ✅ | `field-play.md` 15장 | `data/villages/` | `village/` |
| 이웃 영지 · 남작 · 결전 | 🔧 | `rivals.md` | `data/run/` | `run/baron_*.gd` · `run/finale_plan.gd` |
| 메인 퀘스트 | ✅ | `story/act1.md` | `prologue_oath.csv` · `main_quest_oath.csv` | `run/opening_quest.gd` · `run/quest_log.gd` |
| 2막 (1막 엔딩 뒤 이어짐) | 🔨 해 보는 중 | `changes/act2-start.md` | `data/text/act2_plan.json` · `data/run/act2_start.json` (시험판) | `run/act2_plan.gd` |
| 화면 · 조작 | ✅ | `screens.md` · `controls.md` | — | `ui/` · `territory/territory_hud.gd` |
| 던전 (타이틀 시험판만) | 📝 본편 연결 | `changes/draft/dungeon.md` | `data/dungeon/` | `dungeon/` |
| 알현 · 권속 | 💤 | `audience.md` · `thralls.md` | — | — |

관련 테스트는 여기에 적지 않아요. `tests/test_map.json`이 바뀐 파일을 보고 골라요.
