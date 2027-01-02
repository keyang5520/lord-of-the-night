# 효과 사전 (v0.4 · 2026-12-10 C-051: 실시간 — 지속은 초, 무게 · 대기 초 · 지연 · 즉시 행동 · 카드 재사용 · 예고 바 조건)

> ⚠ C-203 반영 전 (단계 4 구현): 새 전투의 적은 이 효과 사전의 스킬을 쓰지 않고 빛 역할 (`enemies.md` 맨 위)로 움직임. 강적의 큰 기술은 「예고 2.5초 → 큰 한 대, 기절 · 꼭두각시로 끊김」 하나. 아래는 옛 전투 (교단의 진격 · 반격 · 낮 사건) 기준.

> 이 문서는 스킬 효과의 부품 목록. 보스전의 화면 연출 (등장 · 단계 · 분위기)은 `battle.md` 14-1장, 적의 고유 기술이 보이는 모습은 14-2장.

> 기획 가이드 B9. 스킬과 칙령 카드를 **정해진 부품의 조합**으로만 만들기 위한 목록이에요.
> 부품만 코드로 구현하면 카드는 CSV 한 줄로 늘릴 수 있어요. 새 부품이 필요하면 **이 문서에 먼저 추가**하고 카드를 만들어요.

## 0. 1막에서 쓰는 부품 (C-045 · C-051)

실시간 자동 전투라 화면에서 읽을 수 있는 수만 남겨요. 시간은 전부 초 (`battle.md` 10장 기준표).

| 묶음 | 쓰는 것 |
| --- | --- |
| 아이콘 상태 · 나쁜 것 (4) | bleed 출혈 · stun 기절 · weaken 약화 · charm 매혹 |
| 아이콘 상태 · 버프 · 디버프 (4) | atk_up 공격↑ · def_up 방어↑ · vulnerable 취약 · taunt 도발 |
| 스킬 고유 효과 (아이콘 없이 설명에만) | cover 수호 · damage_cut 피해 감소 · evade 회피 · haste 즉시 행동 · delay 지연 · card_cut 카드 재사용 줄이기 · rest 쉼 · armor_break 방어 깨기 · cleanse 정화 · regen 재생 |
| 반격 | `counter_plus`는 볼크 · 가렛 · 루의 **반격 패시브**(맞으면 바로 1번, 그 뒤 4초 쉼)를 강화하는 부품 (`battle.md` 4장) |
| 시간 · 비용 | **무게** (`weight`) · 영주 카드 **재사용** · 동료 스킬 **대기** (`cooldown_sec`, 초) · 영주 HP% · 핀치 금화 |
| 속성 | physical · silver · fire · dark |
| 동료 AI 조건 (`ai_condition`) | 4장 이름: always · ally_hp_below · lord_hp_below · enemy_count_from · enemy_hp_below · target_has · enemy_casting · lord_targeted (값은 `ai_value`) |

## 1. 카드 = 틀 + 부품

**액티브 스킬** = 틀(대상 · 무게 · 재사용/대기 · 비용 · 배율 · 속성 · 쓸 수 있는 줄) + **효과 최대 2개**
**패시브 스킬** = **발동 조건 1개** + 효과 1~2개 (+ 횟수 제한)
**칙령 카드** = 발동 조건 + 효과 (전투 효과 또는 밤·필드 효과)

예시

| 카드 | 틀 | 효과 1 | 효과 2 |
| --- | --- | --- | --- |
| 흡혈 베기 (영주) | 적 1 · 근접 · 무게 2 · 재사용 6초 · 배율 1.4 · 물리 | 흡혈 30% | — |
| 시간 대출 (핀치) | 아군 1 (영주) · 무게 1 · 대기 12초 | 영주 카드 재사용 −4초 (`card_cut`) | 자신 4초 쉼 (`rest:self`) |
| (패시브) 피 냄새 · 수인 | 조건: 출혈 걸린 적을 공격할 때 | 피해 +20% | — |
| (유니크 패시브) 사냥의 끝 · 궁수 | 조건: 적을 쓰러뜨렸을 때 · 6초에 1회 | 즉시 행동 | — |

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

같은 상태는 **중첩 없음, 남은 시간만 갱신** (`battle.md` 8장). 기본 지속은 `secN`을 비웠을 때.

| id | 효과 | 기본 지속 | 비고 |
| --- | --- | --- | --- |
| bleed | 출혈: 3초마다 최대 HP의 3% 피해 (방어 무시) | 15초 | |
| stun | 기절: 행동 불가 (박자 시계 멈춤), 예고 끊기 | 2.5초 | 보스는 대신 다음 행동 +2초 (예고 중이면 예고 +2초) |
| charm | 매혹: 제 편을 기본 공격, 예고 끊기 | 4초 | 보스 불가 |
| weaken | 약화: 공격력 -25% | 10초 | |
| vulnerable | 취약: 받는 피해 +25% | 10초 | 디버프 직업의 핵심 |
| armor_break | 방어 깨기: 방어력 -N (뺄셈 공식이라 아주 셈) | 10초 | |
| delay | 지연: 대상의 다음 행동 +N박자 (예고 중이면 예고 바가 늘어남) | 즉시 | 버퍼의 반대 (C-051) |

### 3-4. 아군에게 거는 상태·버프 (10)

| id | 효과 | 기본 지속 | 비고 |
| --- | --- | --- | --- |
| atk_up | 공격력 +N% | 10초 | |
| def_up | 방어력 +N | 10초 | |
| haste | 즉시 행동: 대상 박자 시계 즉시 0 | 즉시 | **같은 동료는 6초에 한 번** (C-051, `skill-cards.md` 3장) |
| card_cut | 영주 카드 재사용 −N초 (`card_cut:all` = 모두 0, 광란) | 즉시 | C-051 |
| rest | 쉼: N초 동안 행동 안 함 (`rest:self` = 시간 대출의 이자) | 즉시 | C-051 |
| damage_cut | 받는 피해 -N% | 5초 | 피의 갑옷 |
| cover | 수호: 지정 아군 대신 피해를 받음 | 5초 | |
| taunt | 도발: 적이 이 캐릭터만 노림 | 5초 | 전사 몫 |
| evade | 회피: 다음 공격 1번 무효 | 1번 (최대 10초) | |
| counter_plus | 반격 강화: 반격 횟수 +1 / 반격 배율 +N / 반격에 효과 추가 | 카드에 적음 | 새로. 근접 직업 패시브용 |
| cleanse | 정화: 나쁜 상태 모두 해제 | 즉시 | |

### 3-5. 위치 (1)

자리는 고정이에요 (C-051). 아군 자리를 옮기는 부품은 없어요.

| id | 효과 |
| --- | --- |
| pull | 적 뒷줄 1명을 앞줄로 끌어냄 (앞줄 빈칸이 있을 때) |

### 3-6. 밤·필드 효과 (칙령 카드 전용, 6)

| id | 효과 |
| --- | --- |
| night_time | 밤 시간 +N분 / 행동 시간 -N% |
| move_speed | 밤 지도 핀 사이 이동 시간 −N% (C-049) |
| loot_up | 피·금화·자재 등 전리품 +N% (자원 지정) |
| exp_up | 경험치 +N% |
| dawn_guard | 06시 이후 햇빛 피해 없음 N분 / 새벽 손실 -N% |

## 4. 발동 조건 (패시브·칙령 카드 14 + 동료 AI 4)

| id | 언제 |
| --- | --- |
| always | 항상 |
| battle_start | 전투 시작 시 |
| turn_start | 자기 행동마다 (박자 시계가 0이 될 때) |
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
| time_from | 전투 N초부터 10초마다 (보스 고유 광폭화, C-051) |
| ally_hp_below | 아군(영주 포함) 중 HP가 N% 이하인 사람이 있을 때 (동료 AI용, C-045) |
| lord_hp_below | 영주 HP가 N% 이하일 때 (동료 AI용, C-045) |
| enemy_count_from | 살아 있는 적이 N명 이상일 때 (동료 AI용, C-045) |
| enemy_hp_below | HP가 N% 이하인 적이 있을 때 (그 적을 대상으로, 동료 AI용, C-045) |
| enemy_casting | 예고 바를 띄운 적이 있을 때 (그 적을 대상으로, 끊으러 감, 동료 AI용, C-051) |
| lord_targeted | 예고 바가 영주를 노릴 때 (동료 AI용, C-051) |
| enemy_fleeing | 도망 바를 띄운 적이 있을 때 (그 적을 대상으로, 동료 AI용, C-127) |

**동료 성향 4개 (`battle.md` 4-2, C-156)**: 켜지는 조건 위에 성향이 순서 · 대상을 정해요. 공격 = 피해 스킬 먼저 · HP가 가장 적은 적 / 균형 = 칸 순서 · 영주를 노리는 적 → 앞줄 / 보호 = 피해 없는 스킬 먼저 · 영주를 치려는 적 · HP 40%↓ 웅크림 / **끊기** = **끊는 스킬** (부품 `stun` · `delay` · `cast_delay` 또는 조건 `enemy_casting` · `enemy_fleeing`)을 예고 · 도망 바를 띄운 적이 있을 때만 그 적에게 (바가 가장 빨리 끝나는 적), 평소엔 아껴 두고 나머지는 균형. 전체 명령 (몰아쳐라 · 지켜라 · 끊어라)은 그 전투 동안 동료 전원의 성향을 덮어씀. 지명은 조건을 무시하고 그 스킬을 바로 씀.

**횟수 제한** (선택): 없음 / 6초에 1회 / 전투당 1회

## 5. 등급별 수치 범위 (가이드)

한 등급 위로 가면 **하나만** 좋아져요 (`skill-cards.md` 2장).

| 항목 | 일반 | 고급 | 희귀 | 유니크 |
| --- | --- | --- | --- | --- |
| 공격 배율 (무게 2 기준) | 1.3 | 1.4 | 1.5 | 1.5 + 특별 효과 |
| 상태 확률 | 30% | 50% | 70% | 100% 또는 특별 효과 |
| 버프·디버프 크기 (%) | 15% | 20% | 25% | 25% + 특별 효과 |
| 방어력 +/− (뺄셈 공식) | 3 | 4 | 5 | 5 + 특별 효과 |
| 회복 (최대 HP%) | 20% | 25% | 30% | 30% + 특별 효과 |

- 무게 1짜리는 배율 -0.3, 3짜리는 +0.4 정도 (`battle.md` 기본 공격 1.0 기준).
- **재사용 · 대기 기준** (C-051): 영주 카드 무게 1 → 6~8초 · 무게 2 → 10~12초 · 무게 3 → 20초, 피해 없는 강한 효과일수록 길게. 동료 스킬 대기 6~18초.

## 6. 데이터 형식 (Claude Code 참고)

✅ 2026-12-03 반영. `skills.csv` 열:

```
id, name, owner(직업|lord|enemy), grade, kind(active|passive|unique_skill),
trigger, trigger_value, limit,
target, use_row, range, weight, cost_type, cost, cooldown_sec, ai_condition, ai_value, power, element,
effect1, value1, chance1, sec1,
effect2, value2, chance2, sec2, note
```

- 코드의 `BattleTypes.Effect` 12개 중 11개는 이 사전에 그대로 있어요 (KILL_BLOOD는 효과가 아니라 전리품 규칙이라 빠짐).
- 아직 없는 부품: cleanse, revive, execute, pull, counter_plus + 대상 4개 (아래 표).

**실시간 전투 열 (C-051)**
- `weight`: 무게 (기본 공격 1). `cooldown_sec`: 영주 카드 재사용 · 동료 스킬 대기 · 적 「N초마다」 (초, 0이면 없음).
- `sec1` · `sec2`: 효과 지속 초 (비우면 3장 표의 기본 지속).
- `ai_condition` · `ai_value`: 동료 AI가 쓰는 조건 (4장, 예: `lord_hp_below`, `60` · `target_has`, `bleed`). 비우면 `always`.
- `cost_type`: `hp_pct`(영주) · `none`. 핀치 금화 비용(`gold`)은 그 스킬을 만들 때 추가.
- `element`: `physical` · `silver` · `fire` · `dark` (`units.csv` `element_weak`도 같은 4개, 영주는 `silver|fire`).

**구현 현황 (2026-12-03)**

| 구분 | 구현됨 | 아직 |
| --- | --- | --- |
| 피해 | damage(배율), multi_hit, pierce | execute |
| 회복 | heal, drain, kill_heal | revive |
| 적에게 | bleed, stun, charm, weaken, vulnerable, armor_break, delay | — |
| 아군에게 | atk_up, def_up, haste, card_cut, rest, damage_cut, cover, taunt, evade, regen | counter_plus, cleanse |
| 위치 | — | pull |
| 적 전용 (6-1) | summon, flee_self, immune, element, phase(`enemies.csv` 열), 「N초마다」 = `cooldown_sec` 열 | surrender |
| 대상 (2장) | enemy_one, enemy_all, ally_one, ally_all, self | enemy_front, enemy_back, enemy_random_n, ally_lowest |
| 발동 조건 (4장) | 전부 읽음. 전투에서 동작: always, party_has, hp_below, in_row, target_has, on_attack, battle_start, turn_start, time_from (적 패시브). 동료 AI 조건 always · ally_hp_below · lord_hp_below · enemy_count_from · enemy_hp_below · target_has · enemy_casting · lord_targeted | 아군 패시브 카드 연결, on_kill·on_hit 등 이벤트형 |

**CSV 쓰는 법 (구현하며 정한 것)**
- 칸을 비우면: `chanceN` 100%, `secN`은 3장 표의 **기본 지속** (취약 10초, 도발 5초 …).
- 크기가 효과의 전부인 부품(drain·heal·취약·방어 깨기·공격↑·방어↑·지연·쉼·재생·연타·부르기·관통)은 `valueN` 필수. 빠지면 변환기가 오류.
- **`부품:대상` 형식**: `summon:wolf`(부를 적 id), `immune:bleed`(상태 id), `element:silver`(속성 id).
  - 모든 부품에 `:self`를 붙이면 그 효과만 **쓴 사람에게** (예: 시간 대출의 이자 `rest:self`).
  - `card_cut:all`: 영주 카드 재사용 모두 0 (광란).
- 공격 스킬에 버프 부품(공격↑·방어↑·도발·회피·재생·피해 감소)이 붙으면 쓴 사람에게 걸려요.
- 즉시 행동 · 카드 재사용 줄이기 · 수호 스킬은 자기 자신을 대상으로 못 골라요.
- **고유 스킬 강화판**: `<id>_lv4` / `_lv8` / `_lv12` 행을 두면 그 레벨부터 원래 스킬 대신 써요 (`progression.md` 4장). 지금은 영주 흡혈 베기·볼크 수호·리라 조준 사격·핀치 시간 대출·마르타 식칼 난도질의 4레벨판만.
- `heal`은 **최대 HP의 %** (치유 기도 HP 30 → 최대 HP 30%로 바뀜).
- 「식칼 난도질」 등 "근접이지만 뒷줄도"는 `reach_back` 부품 전까지 `range=ranged`로 표현.
- 「수호+」(4레벨)의 "대신 맞을 때 방어력 +3"은 지금 "수호하는 동안 방어력 +3"(`def_up:self`)으로 단순화.

## 6-1. 적 전용 부품 (B3에서 추가)

| id | 효과 |
| --- | --- |
| summon | 적 1마리 부르기 (id, 최대 수) |
| (`cooldown_sec` 열) | 스킬 재사용 대기 N초 (「N초마다」, C-051에서 부품 → 열) |
| flee_self | 「도망칠 셈이다!」 바 4초 뒤 전투에서 빠짐 |
| immune | 특정 상태 면역 (패시브) |
| surrender | HP N% 이하면 항복 (제압 확정) |
| phase_hp | HP N% 이하에서 스킬·패시브 바꾸기 (보스) |
| element | 공격 속성 바꾸기 (`element:silver`). 은도끼 수도사·드워프 화약병의 "영주를 때리면 은 속성" (`on_attack` + `lord` 조건과 함께) — 2026-12-03 추가 |

## 6-2. 스킬 풀에서 추가한 부품 (2026-12-03, `skill-pools.md` 12장)

| id | 효과 |
| --- | --- |
| def_scaling | 자신 방어력 × N 만큼 피해 |
| revenge | 지난 6초 동안 받은 피해만큼 추가 피해 |
| charge | 다음 공격·마법 배율 +N |
| crit_up / sure_crit | 치명타 확률 +N% / 확정 |
| regen | 재생: 3초마다 HP N% |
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
- 부품 취약·방어 깨기·지연·도발·반격 강화.
- 보스는 기절 대신 다음 행동 +2초 (C-051).
- 반격은 **볼크 · 가렛 · 루의 패시브** (`battle.md` 4장). 원거리로 맞아도 반격. 스킬은 반격을 강화해요(counter_plus).
