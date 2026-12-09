# 효과 사전 (v0.3 · 2026-12-09 C-045: 반자동 전투에서 쓰는 부품 정리)

> 기획 가이드 B9. 스킬과 칙령 카드를 **정해진 부품의 조합**으로만 만들기 위한 목록이에요.
> 부품만 코드로 구현하면 카드는 CSV 한 줄로 늘릴 수 있어요. 새 부품이 필요하면 **이 문서에 먼저 추가**하고 카드를 만들어요.

## 0. 1막에서 쓰는 부품 (2026-12-09 C-045)

반자동 전투라 화면에서 읽을 수 있는 수만 남겨요.

| 묶음 | 쓰는 것 |
| --- | --- |
| 아이콘 상태 · 나쁜 것 (4) | bleed 출혈 · stun 기절 · weaken 약화 · charm 매혹 |
| 아이콘 상태 · 버프 · 디버프 (4) | atk_up 공격↑ · def_up 방어↑ · vulnerable 취약 · taunt 도발 |
| 스킬 고유 효과 (아이콘 없이 설명에만) | cover 수호 · damage_cut 피해 감소 · evade 회피 · ap_up 행동력 주기 · ap_down 행동력 - · armor_break 방어 깨기 · cleanse 정화 · regen 재생 |
| 반격 | `counter_plus`는 볼크 · 가렛 · 루의 **반격 패시브**를 강화하는 부품 (`battle.md` 4장) |
| 비용 | 영주 HP% · 동료 **대기 라운드** (`cooldown`) · 핀치 금화 |
| 속성 | physical · silver · fire · dark |
| 동료 AI 조건 (`ai_condition`) | 4장 이름: always · ally_hp_below · lord_hp_below · enemy_count_from · enemy_hp_below · target_has (값은 `ai_value`) |

## 1. 카드 = 틀 + 부품

**액티브 스킬** = 틀(대상 · 행동계수 · 비용 · 배율 · 속성 · 쓸 수 있는 줄) + **효과 최대 2개**
**패시브 스킬** = **발동 조건 1개** + 효과 1~2개 (+ 횟수 제한)
**칙령 카드** = 발동 조건 + 효과 (전투 효과 또는 밤·필드 효과)

예시

| 카드 | 틀 | 효과 1 | 효과 2 |
| --- | --- | --- | --- |
| 흡혈 베기 (영주) | 적 1 · 근접 · 행동계수 2 · 배율 1.4 · 물리 | 흡혈 30% | — |
| 행동력 대출 (핀치) | 아군 1 · 행동계수 1 | 행동력 +2 | 자신 다음 턴 행동력 -1 |
| (패시브) 피 냄새 · 수인 | 조건: 출혈 걸린 적을 공격할 때 | 피해 +20% | — |
| (유니크 패시브) 사냥의 끝 · 궁수 | 조건: 적을 쓰러뜨렸을 때 · 턴당 1회 | 행동력 +1 | — |

## 2. 대상 (9)

| id | 대상 | 비고 |
| --- | --- | --- |
| enemy_one | 적 1명 | 근접이면 앞줄만 (`battle.md` 5장) |
| enemy_all | 적 전체 | |
| enemy_front | 적 앞줄 전체 | 새로 |
| enemy_back | 적 뒷줄 전체 | 새로. 근접 불가 |
| enemy_random_n | 무작위 적에게 N번 | 새로. 연타 |
| ally_one | 아군 1명 (자신 포함) | |
| ally_all | 아군 전체 | 새로 |
| ally_lowest | HP 비율이 가장 낮은 아군 | 새로. 자동 회복용 |
| self | 자신 | |

## 3. 효과 부품 (29 + 밤·필드 6)

### 3-1. 피해 (4)

| id | 효과 | 값 |
| --- | --- | --- |
| damage | 피해 (틀의 배율·속성) | — |
| multi_hit | 같은 대상에게 N번 (배율은 1회분) | 횟수 |
| pierce | 방어력 N% 무시 | % |
| execute | 대상 HP가 N% 이하면 피해 ×1.5 | % |

### 3-2. 회복 (4)

| id | 효과 | 값 |
| --- | --- | --- |
| heal | HP 회복 (최대 HP의 %) | % |
| drain | 준 피해의 N%만큼 회복 | % |
| kill_heal | 쓰러뜨린 적마다 최대 HP N% 회복 | % |
| revive | 쓰러진 아군을 HP N%로 일으킴. **전투당 1회** | % |

### 3-3. 적에게 거는 상태 (9)

같은 상태는 **중첩 없음, 지속 턴만 갱신** (`battle.md` 8장).

| id | 효과 | 기본 지속 | 비고 |
| --- | --- | --- | --- |
| bleed | 출혈: 턴마다 최대 HP 5% 피해 | 3턴 | 기존 |
| stun | 기절: 행동 불가 | 1턴 | 기존. 보스는 행동력 -1로 대체 |
| charm | 매혹: 상대편으로 행동 | 1턴 | 기존. 보스 불가 |
| weaken | 약화: 공격력 -25% | 2턴 | 기존 |
| vulnerable | 취약: 받는 피해 +25% | 2턴 | 새로. 디버프 직업의 핵심 |
| armor_break | 방어 깨기: 방어력 -N (뺄셈 공식이라 아주 셈) | 2턴 | 새로 |
| ap_down | 행동력 -1 (다음 자기 턴) | 1턴 | 새로. 버퍼의 반대 |

### 3-4. 아군에게 거는 상태·버프 (10)

| id | 효과 | 기본 지속 | 비고 |
| --- | --- | --- | --- |
| atk_up | 공격력 +N% | 2턴 | |
| def_up | 방어력 +N | 2턴 | |
| ap_up | 행동력 +N (이번 턴) | 즉시 | **한 캐릭터당 턴당 +1까지** (`skill-cards.md` 3장). 대출처럼 예외는 카드에 명시 |
| damage_cut | 받는 피해 -N% | 다음 내 턴까지 | 기존 (피의 갑옷) |
| cover | 수호: 지정 아군 대신 피해를 받음 | 다음 내 턴까지 | 기존 |
| taunt | 도발: 적이 이 캐릭터만 노림 | 1턴 | 새로. 전사 몫 |
| evade | 회피: 다음 공격 1번 무효 | 1번 | 기존 EVADE |
| counter_plus | 반격 강화: 반격 횟수 +1 / 반격 배율 +N / 반격에 효과 추가 | 카드에 적음 | 새로. 근접 직업 패시브용 |
| cleanse | 정화: 나쁜 상태 모두 해제 | 즉시 | |

### 3-5. 위치 (2)

| id | 효과 |
| --- | --- |
| swap_ally | 아군 1명과 자리 바꾸기 (행동계수 없이) |
| pull | 적 뒷줄 1명을 앞줄로 끌어냄 (앞줄 빈칸이 있을 때) |

### 3-6. 밤·필드 효과 (칙령 카드 전용, 6)

| id | 효과 |
| --- | --- |
| night_time | 밤 시간 +N분 / 행동 시간 -N% |
| move_speed | 밤 지도 핀 사이 이동 시간 −N% (C-049) |
| map_ability | 영주 지도 능력 횟수 +N (박쥐 변신 · 어둠 걸음 · 피 냄새 중 지정, C-049) |
| loot_up | 피·금화·자재 등 전리품 +N% (자원 지정) |
| exp_up | 경험치 +N% |
| dawn_guard | 06시 이후 햇빛 피해 없음 N분 / 새벽 손실 -N% |

## 4. 발동 조건 (패시브·칙령 카드 14 + 동료 AI 4)

| id | 언제 |
| --- | --- |
| always | 항상 |
| battle_start | 전투 시작 시 |
| turn_start | 내 턴 시작 시 |
| on_attack | 공격할 때 (스킬 포함) |
| on_basic_attack | 기본 공격할 때 |
| on_kill | 적을 쓰러뜨렸을 때 |
| on_counter | 반격할 때 (반격은 기본 공격으로도 쳐요 → on_basic_attack도 발동) |
| on_hit | 피해를 받았을 때 |
| on_ally_down | 아군이 쓰러졌을 때 |
| hp_below | 내 HP가 N% 이하일 때 (갈증과 같은 방식) |
| target_has | 대상이 특정 상태일 때 (예: 출혈 걸린 적) |
| in_row | 앞줄/뒷줄에 있을 때 |
| party_has | 파티에 특정 직업·줄 구성이 있을 때 (칙령 카드 파티 규칙용) |
| round_from | N라운드부터 |
| ally_hp_below | 아군(영주 포함) 중 HP가 N% 이하인 사람이 있을 때 (동료 AI용, C-045) |
| lord_hp_below | 영주 HP가 N% 이하일 때 (동료 AI용, C-045) |
| enemy_count_from | 살아 있는 적이 N명 이상일 때 (동료 AI용, C-045) |
| enemy_hp_below | HP가 N% 이하인 적이 있을 때 (그 적을 대상으로, 동료 AI용, C-045) |

**횟수 제한** (선택): 없음 / 턴당 1회 / 전투당 1회

## 5. 등급별 수치 범위 (가이드)

한 등급 위로 가면 **하나만** 좋아져요 (`skill-cards.md` 2장).

| 항목 | 일반 | 고급 | 희귀 | 유니크 |
| --- | --- | --- | --- | --- |
| 공격 배율 (행동계수 2 기준) | 1.3 | 1.4 | 1.5 | 1.5 + 특별 효과 |
| 상태 확률 | 30% | 50% | 70% | 100% 또는 특별 효과 |
| 버프·디버프 크기 (%) | 15% | 20% | 25% | 25% + 특별 효과 |
| 방어력 +/− (뺄셈 공식) | 3 | 4 | 5 | 5 + 특별 효과 |
| 회복 (최대 HP%) | 20% | 25% | 30% | 30% + 특별 효과 |

- 행동계수 1짜리는 배율 -0.3, 3짜리는 +0.4 정도 (`battle.md` 기본 공격 1.0 기준).

## 6. 데이터 형식 (Claude Code 참고)

✅ 2026-12-03 반영. `skills.csv` 열:

```
id, name, owner(직업|lord|enemy), grade, kind(active|passive|unique_skill),
trigger, trigger_value, limit,
target, use_row, range, ap_cost, cost_type, cost, power, element,
effect1, value1, chance1, turns1,
effect2, value2, chance2, turns2, note
```

- 코드의 `BattleTypes.Effect` 12개 중 11개는 이 사전에 그대로 있어요 (KILL_BLOOD는 효과가 아니라 전리품 규칙이라 빠짐).
- 새로 구현할 부품: vulnerable, armor_break, ap_down, ap_up, atk_up, def_up, taunt, cleanse, revive, multi_hit, pierce, execute, swap_ally, pull + 대상 5개 + 발동 조건 13개.

**반자동 전투 열 (2026-12-09)** — `cost` 다음에 둬요.
- `cooldown`: 동료 스킬 대기 라운드 1~3 (영주 · 적은 0). 적의 「N턴마다」는 지금처럼 `cooldown` 부품.
- `ai_condition` · `ai_value`: 동료 AI가 쓰는 조건 (4장, 예: `lord_hp_below`, `60` · `target_has`, `bleed`). 비우면 `always`.
- `cost_type`: `hp_pct`(영주) · `none`. 핀치 금화 비용(`gold`)은 그 스킬을 만들 때 추가.
- `element`: `physical` · `silver` · `fire` · `dark` (`units.csv` `element_weak`도 같은 4개, 영주는 `silver|fire`).

**구현 현황 (2026-12-03)**

| 구분 | 구현됨 | 아직 |
| --- | --- | --- |
| 피해 | damage(배율), multi_hit, pierce | execute |
| 회복 | heal, drain, kill_heal | revive |
| 적에게 | bleed, stun, charm, weaken, vulnerable, armor_break, ap_down | — |
| 아군에게 | atk_up, def_up, ap_up, damage_cut, cover, taunt, evade, regen | counter_plus, cleanse |
| 위치 | — | swap_ally, pull |
| 적 전용 (6-1) | summon, cooldown, flee_self, immune, element, phase(`enemies.csv` 열) | surrender |
| 대상 (2장) | enemy_one, enemy_all, ally_one, ally_all, self | enemy_front, enemy_back, enemy_random_n, ally_lowest |
| 발동 조건 (4장) | 전부 읽음. 전투에서 동작: always, party_has, hp_below, in_row, target_has, on_attack, battle_start, turn_start, round_from (적 패시브). 동료 AI 조건 always · ally_hp_below · lord_hp_below · enemy_count_from · enemy_hp_below · target_has | 아군 패시브 카드 연결, on_kill·on_hit 등 이벤트형 |

**CSV 쓰는 법 (구현하며 정한 것)**
- 칸을 비우면: `chanceN` 100%, `turnsN`은 3장 표의 **기본 지속** (취약 2턴, 도발 1턴 …).
- 크기가 효과의 전부인 부품(drain·heal·취약·방어 깨기·공격↑·방어↑·행동력 ±·재생·연타·부르기·재사용 대기·관통)은 `valueN` 필수. 빠지면 변환기가 오류.
- **`부품:대상` 형식**: `summon:wolf`(부를 적 id), `immune:bleed`(상태 id), `element:silver`(속성 id).
  - 모든 부품에 `:self`를 붙이면 그 효과만 **쓴 사람에게** (예: 행동력 대출의 이자 `ap_down:self`).
  - `ap_up:no_cap`: "한 캐릭터당 턴당 +1" 제한 예외 (행동력 대출, 3-4 표의 "카드에 명시").
- 공격 스킬에 버프 부품(공격↑·방어↑·도발·회피·재생·피해 감소·행동력 +)이 붙으면 쓴 사람에게 걸려요.
- 행동력 +·수호 스킬은 자기 자신을 대상으로 못 골라요.
- **고유 스킬 강화판**: `<id>_lv4` / `_lv8` / `_lv12` 행을 두면 그 레벨부터 원래 스킬 대신 써요 (`progression.md` 4장). 지금은 영주 흡혈 베기·볼크 수호·리라 조준 사격·핀치 행동력 대출·마르타 식칼 난도질의 4레벨판만.
- `heal`은 **최대 HP의 %** (치유 기도 HP 30 → 최대 HP 30%로 바뀜).
- 「식칼 난도질」 등 "근접이지만 뒷줄도"는 `reach_back` 부품 전까지 `range=ranged`로 표현.
- 「수호+」(4레벨)의 "대신 맞을 때 방어력 +3"은 지금 "수호하는 동안 방어력 +3"(`def_up:self`)으로 단순화.

## 6-1. 적 전용 부품 (B3에서 추가)

| id | 효과 |
| --- | --- |
| summon | 적 1마리 부르기 (id, 최대 수) |
| cooldown | 스킬 재사용 대기 N턴 |
| flee_self | 다음 턴 전투에서 빠짐 |
| immune | 특정 상태 면역 (패시브) |
| surrender | HP N% 이하면 항복 (제압 확정) |
| phase_hp | HP N% 이하에서 스킬·패시브 바꾸기 (보스) |
| element | 공격 속성 바꾸기 (`element:silver`). 은도끼 수도사·드워프 화약병의 "영주를 때리면 은 속성" (`on_attack` + `lord` 조건과 함께) — 2026-12-03 추가 |

## 6-2. 스킬 풀에서 추가한 부품 (2026-12-03, `skill-pools.md` 12장)

| id | 효과 |
| --- | --- |
| def_scaling | 자신 방어력 × N 만큼 피해 |
| revenge | 지난 적 턴에 받은 피해만큼 추가 피해 |
| charge | 다음 공격·마법 배율 +N |
| crit_up / sure_crit | 치명타 확률 +N% / 확정 |
| regen | 재생: 턴마다 HP N% |
| form | 변신 (켜고 끄는 상태) |
| stealth | 은신: 적이 노리지 못함 |
| spread | 상태이상 옮기기·복사 |
| per_debuff | 걸린 디버프 수만큼 배율 + |
| random_pick | 여러 효과 중 무작위 1개 |
| status_immune | 상태이상 면역 |
| lost_hp_scaling | 잃은 HP에 비례 |
| reach_back | 근접이지만 뒷줄도 노림 |
| 비용 gold | 전투 중 금화로 비용 |

## 7. 확정 (2026-12-03)

- 카드 1장에 효과 최대 2개.
- 새 부품 취약·방어 깨기·행동력 감소·도발·반격 강화 추가.
- 보스는 기절 대신 행동력 -1.
- 반격은 **볼크 · 가렛 · 루의 패시브** (`battle.md` 4장). 원거리로 맞아도 반격. 스킬은 반격을 강화해요(counter_plus).
