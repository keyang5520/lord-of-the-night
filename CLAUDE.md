# Lord of the Night

뱀파이어 영주가 밤에는 동료와 필드를 탐색하며 턴제 전투를 하고, 낮에는 직접 설계한 영지를 인재들과 키우는 2.5D 영지 육성 RPG.

## 기획 문서 (원본은 이 폴더의 `docs/`)

| 문서 | 내용 |
| --- | --- |
| `docs/README.md` | **문서 지도 + 고치는 규칙.** 구조는 고정 |
| `docs/changes/README.md` | **수정 목록** (1건 = 파일 1개). 구현을 시작할 때 먼저 볼 것 |
| `docs/game-plan.md` | **통합 기획안 (A~I 전부).** 먼저 읽을 것 |
| `docs/roadmap.md` | 구현 순서 M1~M5 + 완료 표 |
| `docs/systems/battle.md` | 전투 규칙 (행동력·행동계수 포함) |
| `docs/systems/field.md` | 필드 탐색, 시간, 조우, 피로도 |
| `docs/systems/day-cycle.md` | 하루 순환, 저장, 낮 사건, 달 주기 |
| `docs/systems/territory.md` | 영지 (256×256 한 장, 구역 5곳 · C-010), 자원, 건설, 인재 배치, 주민 |
| `docs/systems/rewards.md` | 귀환 보상 화면 (스킬·특성화 카드 묶음, 금색, 하룻밤 1장) + 6장 프로토타입 구현 |
| `docs/systems/skill-cards.md` | 직업 9개, 스킬 카드 풀·등급·습득 칸 |
| `docs/systems/companion-roster.md` | 1막 동료 9명, 직업, 영입 흐름 |
| `docs/systems/skill-pools.md` | 캐릭터 10명 × 스킬 20장 + 고유 스킬 12개 |
| `docs/systems/enemies.md` | 1막 적 24종, 보스 스킬, 적 AI, 적 의도 표시 |
| `docs/systems/effects.md` | 효과 사전: 카드·적 스킬을 만드는 부품, 발동 조건 |
| `docs/story/act1.md` | 1막 줄거리, 라이벌 영주 |
| `docs/systems/resources.md` | 자원 6종(피·금화·나무·돌·철·식량) + 마력 용량, 얻는 곳·쓰는 곳, 피 상한, 뱀파이어 식사 (2026-12-04) |
| `docs/systems/logistics.md` | 운반과 보관: 보관 칸 · 영지민이 캐고 나르기 · 건설 현장 재료 · 출고 칸 · 땅의 더미 (2026-12-05) |
| `docs/systems/cards.md` | 특성화 카드 장착·획득·태그 보너스 |
| `docs/systems/bloodlines.md` | 혈통 선택, 피의 권능(확정), 밤의 마도(보류) |
| `docs/systems/companions.md` | 동료 적성(전투/영지), 피로도와 영지 효율 |
| `docs/systems/progression.md` | 경험치(레벨 × 150), 레벨업 보상 |
| `docs/systems/items.md` | 아이템 종류, 소지 규칙, 얻는 곳 |
| `docs/systems/equipment.md` | 장비 칸·무기군·재질·등급·강화 확률·속성 |
| `docs/systems/controls.md` | 조작 v0.2: 마우스만으로도 전부, 키보드 단축키, 패드, InputMap 액션 이름 |
| `docs/systems/field-play.md` | 필드 플레이: 직접 이동·풀숲 조우·고정 보스·영주/동료 필드 능력·지역 고르기 (2026-12-04 순찰·필드 공격·기습 없앰) |
| `docs/systems/field-map-01.md` · `02` · `03` | 지역 3곳: 검은 숲 / 들판·마을 유적 / 광산·요새 |
| `docs/systems/buildings.md` | 1막 건물 (인간 마을 · 뱀파이어 건물 없음 · 피는 영주 집, C-022), 건물별 기능·대성공, 구역, 업그레이드, **집 3종 · 칸(주인·채집·식량) · 건설 10초** (C-020) |
| `docs/systems/day-play.md` | 낮 활동: 업그레이드(밤 보너스), 채집 구역, 동료 파견, 밤 준비물, 밤↔낮 제작법, 의뢰 게시판, **12장 처음 3일 제국 감찰** (C-020) |
| `docs/systems/day-events.md` | 낮 사건 20 + 중대 사건 4, 집사 지침 |
| `docs/systems/residents.md` | 영지민 개별 관리: 상태창·기분·종족 감정·헌혈·목록·지도, **성별 · 피로도 · 일 4종 · 22시 취침 · 집 · 아이 · 성문 면접 · 의심** (C-020) |
| `docs/systems/thralls.md` | 권속 — **없음** (C-022: 영지의 뱀파이어는 영주뿐, 옛 기획은 `archive/thralls-v0.1.md`) |
| `docs/systems/dungeon.md` · `audience.md` · `merchant.md` | 지하 감옥(포로) · 알현 시간(청원) · 떠돌이 상인 장날(노예) (2026-12-04) |
| `docs/systems/rivals.md` | 라이벌 영지: 긴장도, 사신, 보복 공격, 방어 전투 |
| `docs/systems/card-list.md` | 특성화 카드 40장, 시너지 고리 5개 |
| `docs/systems/economy.md` | 밸런스: 32일 수입·지출·레벨·난이도 곡선 (`docs/sim/`) |
| `docs/systems/screens.md` | 화면 17개와 화면별 정보, 구현 순서 |
| `docs/story/act1-tutorial.md` | 1막 첫 5일 튜토리얼 흐름과 대사 (1~3일 낮 경영 → 3일 밤 첫 사냥, C-020) *(추천안·미확정)* |
| `docs/data/*.csv` | 기획 수치표 (units, skills, enemies, buildings, cards, companions, items, equipment) |

- 제목에 **미확정**이 붙은 문서는 아직 내가 검토 중. 구현하기 전에 확정됐는지 물어볼 것 (2026-12-03 기준 스토리 대사만 미확정)

- **작업할 시스템의 `docs/systems/` 문서와 관련 `docs/data/` CSV만 읽을 것.** 다른 문서는 필요할 때만
- `docs/data/*.csv`는 **기획 기준값**, `data/*.tres`는 **게임이 실제로 쓰는 데이터**. 수치를 바꿀 때는 둘을 맞출 것
- 기획 문서와 코드가 다르면 임의로 정하지 말고 나에게 물어볼 것. 정해지면 해당 `docs/` 문서도 같이 고칠 것

## 문서 규칙 (2026-12-04 고정)

- **기준 문서**(`docs/game-plan.md` · `docs/roadmap.md` · `docs/systems/` · `docs/story/` · `docs/data/`)의 구조는 고정. 새 맨 위 문서·새 폴더를 만들지 않음
- **기획을 바꿀 때 (채팅)**: 기준 문서를 직접 고치지 않고 `docs/changes/C-번호-이름.md`를 새로 만들어 "전 → 후"와 할 일을 적음 + `docs/changes/README.md` 목록에 한 줄
- **구현할 때 (Claude Code)**: `docs/changes/README.md` 목록 위에서부터 ⬜인 것. 구현하면서 기준 문서를 "후" 내용으로 고치고, 수정 파일은 ✅ + 커밋 → `docs/changes/done/`으로 옮기고 목록에서 지움
- 진행 상태는 **`roadmap.md`(큰 순서)와 `changes/README.md`(세부) 두 곳에만**. 기준 문서 안에는 지금 규칙만 (구현 메모·확인받을 것은 수정 파일에)
- 끝난·옛 문서는 `docs/archive/` (읽기만)

## 나에 대해

- 웹개발자. 프로그래밍은 익숙하지만 게임 개발과 Godot은 처음
- Godot 개념은 웹 개념에 빗대 짧게 설명해줘 (씬 = 컴포넌트, 노드 트리 = DOM, 시그널 = 이벤트, 오토로드 = 전역 스토어)
- 대답은 한국어로

## 환경

- Godot 4.7.2 stable (일반 버전, .NET 아님), GDScript
- Windows
- 에디터는 실행·확인용. 코드와 씬은 가능하면 파일로 직접 작성

## 개발 범위

- 1막만, 플레이 종족은 뱀파이어만
- 지금은 그래픽 없이 도형(네모·동그라미)으로 재미부터 확인하는 프로토타입 단계

## 로드맵 (현재: 1단계 진행 중)

> ✅ **2026-12-03 기획 A~I 완료 (스토리 대사·엘프만 맨 마지막).** `docs/next/`는 `docs/`로 다시 합쳤음 → **`docs/next/` 폴더는 지울 것.**
> 이제 **필드 · 영지 · 연결을 통틀어 구현**. 순서는 `docs/roadmap.md`, 세부 수정은 `docs/changes/`. 먼저 `docs/game-plan.md`(통합 기획안)를 읽을 것.

> ✅ **2026-12-03 1단계 전투 구현 완료** (커밋 `784ddea` ~ `cd84e0e`): 구현 재개 체크리스트 1~9 + 장기전 압박 + 밸런스 1차.
> 혈통(피의 권능)·진영 턴·뺄셈 피해·반격·MP·효과 부품·적 7종+보스·패시브·적 의도 표시·밤별 파티(1일 2인 → 4일 5인)·추정 레벨·고유 강화.
> 새 게임 = 1~8일 밤 런 + 귀환 스킬 카드 보상(프로토타입, `rewards.md` 6장) + 자동 저장(`user://save.json`). 테스트 전투 메뉴도 있음.
> 밸런스 리포트: `tests/balance_report.gd` (목표는 `enemies.md` 2-2). 화면 연기 테스트: `tests/smoke_run_ui.gd`.
> 다음: 사람 플레이테스트(1단계 5번) + **통합 구현 체크리스트** 0 → 1(필드) → 2(영지) → 3(연결). 보상·메뉴 화면은 연결 때 `screens.md` 기준으로 다시 만듦.
> 동료 데이터: `units.csv`(전투 수치) + `companions.csv`(직업·적성 → 직업은 반격·카드 풀, 적성은 레벨 성장에 사용).

| 단계 | 만들 것 | 확인할 것 |
| --- | --- | --- |
| 1. 전투 | 전열 3칸 + 후열 2칸 턴제, 영주 + 동료 2명 vs 적 3종, 피의 권능 혈통 | 전투 자체가 재밌는가 |
| 2. 필드 | 쿼터뷰 맵 1개, 이동, 풀숲(랜덤 구역) 조우 + 고정 보스 → 전투 전환, 밤 시간 제한과 귀환 | 탐색 → 전투 흐름이 자연스러운가 |
| 3. 영지 | 분지 1개, 건물 5종, 자원 3종, 건물당 인재 1명 배치 | 짓고 배치하는 게 재밌는가 |
| 4. 연결 | 밤 → 낮 하루 순환, 특성화 카드 10장, 저장(영지 수동 + 출발 시 자동) | "한 판 더"가 되는가 |
| 5. 테스트 | 친구 플레이테스트 | 어디서 지루하고 어디서 웃는가 |

## 핵심 규칙 요약 (자세한 건 game-plan.md · systems/)

- 파티: 영주 포함 최대 5명. 전열 3칸(근접), 후열 2칸(원거리·마법·치료)
- 턴: **속도 없음. 아군 턴 ↔ 적 턴 번갈아** (먼저 다가간 쪽 선제, 기습당하면 적 선제). 아군 턴에는 캐릭터를 골라 번갈아 행동력을 쓰고, 모두 쓰거나 턴 종료하면 적 턴. 적은 자리 순서대로 행동
- 행동력: 아군 3, 일반 적 2, 보스 3~4. 남은 행동력은 1까지 다음 턴 이월
- 행동계수: 공격·방어·아이템·자리 바꾸기·제압 1, 스킬 1~3 (`skills.csv`의 `ap_cost`), 도망은 남은 행동력 전부
- MP(동료): 최대 50 + 레벨당 +3. 전투 시작 시 최대치 50% 회복, 매 턴 10% 회복, 해 질 녘 출발 때 가득. HP·MP 모두 전투 사이에 이어짐
- 방어: 한 턴 1번, 다음 내 턴 시작까지 받는 피해 -50%
- 반격: 전사·버서커·수인만, 앞줄, 행동계수 1, 그 캐릭터 행동 끝. 적 턴에 처음 때린 적에게 기본 공격 1번(원거리여도). 방어와 같은 턴 불가
- 장기전: 8라운드부터 라운드마다 필드 시간 +10분, 12라운드부터 적 공격력 라운드마다 +15% 누적 (광폭화)
- 동료: 누구나 전투·배치 겸용. 전투 적성/영지 적성(S~C)이 따로 있음 (`companions.csv`)
- 피로도: 출정 +20, 전투 +10. 영지 효율 0~29 100% / 30~59 70% / 60~79 40% / 80+ 배치 불가
- 피해 = (공격력 × 배율 × 0.9~1.1 × 약점·치명타 1.5) **− 방어력** (한 대마다), 최소 20%. 그다음 방어 ×0.5 등 곱 (2026-12-03 뺄셈으로 변경, `battle.md` 2장)
- **혈통**(`bloodlines.md`): 시작 시 고정 선택. 프로토타입은 **피의 권능**만. 영주 스킬은 **최대 HP의 %를 소모**(HP 1 아래로는 안 내려감), 동료 스킬은 MP
- 갈증: 영주 HP 50% 이하 공격력 +20%, 30% 이하 +40%
- 전투용 **피 게이지 없음**. 피는 영지 자원(적 처치 전리품 `reward_blood`)으로만
- 영주 사망 = 게임 오버 → 마지막 저장으로. 동료는 사망 대신 부상
- 동료: 영지 전체 최대 20명. 건물당 1명 배치 가능 (숙소·주거지 등은 배치 칸 없음)
- 특성화 카드: 낮 카드(영지) 5장 + 밤 카드(전투·탐색) 5장 장착하는 패시브. 귀환 보상은 스킬 카드와 한 화면에서 1장 (`rewards.md`). 등급 일반/고급/희귀/유니크 (common/uncommon/rare/unique), 태그 시너지
- 저장: 영지에서 수동 저장 + 필드 출발 시 자동 저장. 필드에서는 저장 불가

## 코드 규칙

- 타입을 명시한 GDScript (`var hp: int = 10`, `func attack(target: Unit) -> void:`)
- 파일·폴더는 snake_case, 클래스는 `class_name` PascalCase
- 카드·건물·적·스킬 수치는 코드에 박지 말고 데이터로 분리 (`data/` 아래 `.tres` Resource 또는 JSON)
- 전투 로직과 화면 표시는 분리 (로직은 화면 없이도 테스트 가능하게)
- 키 입력은 코드에 직접 쓰지 말고 InputMap 액션 이름으로 (`controls.md`)
- 폴더 구조:

```
scenes/      씬 (.tscn): battle/, field/, territory/, ui/
scripts/     스크립트 (.gd), scenes와 같은 하위 구조
data/        카드·건물·적·스킬 데이터
autoload/    전역 상태 (GameState 등)
docs/        기획 문서 (.gdignore로 Godot이 무시)
tools/       개발용 스크립트 (csv_to_tres.gd: docs/data/*.csv → data/*.tres)
tests/       화면 없이 돌리는 로직 테스트
```

- `docs/data/*.csv`를 고치면 `tools/csv_to_tres.gd`를 돌려 `data/`를 다시 만들 것 (`data/`의 스킬·유닛·적 .tres는 직접 고치지 말 것)
- 테스트: `Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_battle_logic.gd` · 필드: `res://tests/test_field_logic.gd` · 영지: `res://tests/test_territory_logic.gd` · 화면 클릭(기본 창 1152×648): `res://tests/ui_territory_click.gd`, `res://tests/ui_portal_click.gd`, `res://tests/ui_field_click.gd`, `res://tests/ui_gate_click.gd`, `res://tests/ui_guide_click.gd` (밸런스 숫자: `res://tests/balance_report.gd`, 경제 32일: `res://tests/economy_report.gd`, 화면 연기 테스트: `res://tests/smoke_run_ui.gd`)

## 에이전트 (`.claude/agents/`)

| 에이전트 | 역할 | 코드 수정 |
| --- | --- | --- |
| `planner` | 기획자. 추천안·대안 작성, docs/ 관리, 문서 불일치 찾기 | X (docs만) |
| `developer` | Godot 개발자. 기획대로 구현, 버그 수정, 변환기 | O |
| `reviewer` | 리뷰어·QA. git diff를 기획·규칙과 비교, 테스트 실행 | X (읽기 전용) |
| `playtester` | 플레이어·밸런스. 피해·라운드 수 계산, 재미 평가, 수치 조정 제안 | X |
| `writer` | 스토리 작가. 대사·사건·설명문, 고딕 + 블랙유머 톤 | X (docs/story만) |

- 추천 흐름: `planner`로 정하기 → `developer`로 구현 → `reviewer`로 확인 → `playtester`로 밸런스 → 커밋
- reviewer·playtester·writer는 사용량을 아끼려고 가벼운 모델(sonnet)로 설정돼 있음

## 작업 방식

- **기획은 채팅(docs/ md만), 구현은 Claude Code.** 기획에서 바뀐 것은 `docs/changes/`에 파일로 쌓이고, 구현하면 위 **문서 규칙**대로 처리할 것

- 한 번에 작게. 매 단계가 끝나면 에디터에서 F5로 실행되는 상태를 유지
- 작업이 끝나면 무엇을 확인하면 되는지(어떤 씬을 실행하고 뭘 눌러보면 되는지) 알려줄 것
- 실행되는 상태가 될 때마다 git 커밋 제안
- `.godot/` 폴더는 건드리지 말 것 (Godot이 자동 생성하는 캐시)
- `.tscn`을 직접 쓸 때는 Godot 4 형식을 지키고, 확실하지 않으면 노드를 코드로 생성하는 방식을 택할 것
