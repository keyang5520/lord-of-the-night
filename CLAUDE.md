# Lord of the Night

**정체를 숨긴 뱀파이어 영주, 「밤의 영애」 미라벨** (겉은 병약한 소녀, 속은 수백 년 묵은 뱀파이어). 낮에는 인간 마을의 다정한 영주인 척 영지를 키우고, 밤에는 동료와 나가 어둠에 숨은 채 적을 낚아채는 **실시간 전투 「어둠 속의 손」**을 하는 2.5D 영지 육성 RPG.

> **2026-12-28 1막 개편이 `main`이 됨.** 옛 이야기 · 옛 전투 (자리 고정 · 박자 · 영주 카드 4장) · 걷는 필드는 코드에서 지웠음. 개편 전 main은 `origin/main-old`. 남은 일은 `docs/changes/draft/eight-points-handoff.md`, 한 일은 가장 최근 `docs/worklog/`.
> **기준 문서 일부는 아직 옛 규칙.** 문서 맨 위 `⚠ 반영 전` 표시를 먼저 보고, 문서와 코드가 다르면 코드 · 데이터가 지금 규칙. 어느 쪽이 맞는지 모르겠으면 물어볼 것.

## 기획 문서 (원본은 이 폴더의 `docs/`)

먼저 볼 것:

| 문서 | 내용 |
| --- | --- |
| `docs/README.md` | 문서 지도 + 고치는 규칙. 구조는 고정 |
| `docs/worklog/` | 푸시마다 작업 기록. 이어서 작업할 때 가장 최근 것부터 |
| `docs/changes/README.md` | 수정 목록 (확정 파일 1건 = 파일 1개) |
| `docs/changes/draft/` | 기획 초안 (주제당 1파일). 구현하지 않음. 2막으로 미룬 것은 `act2-*.md` |
| `docs/game-plan.md` · `docs/roadmap.md` | 통합 기획안 · 큰 순서 (⚠ 전투 B장 등 옛 규칙이 섞여 있음) |

시스템 문서 (`docs/systems/`):

| 주제 | 문서 |
| --- | --- |
| 전투 | `battle.md` (**지금 기준**, 「어둠 속의 손」) · `enemies.md` · `crusade.md` (성 앞 방어) · `effects.md` · `bloodlines.md` (뒤 셋은 ⚠ 옛 전투 말이 섞임) |
| 칙령 · 전리품 | `cards.md` (규칙) · `card-list.md` (32장) (**지금 기준**) · `rewards.md` (귀환 보상) |
| 성장 · 장비 | `progression.md` · `skill-cards.md` · `skill-pools.md` · `equipment.md` · `items.md` |
| 사람 | `companion-roster.md` (동료 · 관리인 명단) · `companions.md` · `residents.md` (영지민 · 의심) · `dungeon.md` (포로) |
| 밤 | `field-play.md` (밤 지도) · `field.md` (시간 · 새벽 · 피로) · `field-map-01.md` · `02` · `03` (영지별 구역) · `rivals.md` (남작군 깃발 · 반격만 남음) |
| 낮 · 영지 | `day-cycle.md` · `day-play.md` · `day-events.md` · `territory.md` · `buildings.md` · `resources.md` · `logistics.md` · `merchant.md` · `economy.md` |
| 화면 · 조작 | `screens.md` · `controls.md` |
| 지금 없는 것 | `audience.md` (알현) · `thralls.md` (권속) |

- 이야기: `docs/story/act1.md` (줄거리) · `act1-tutorial.md` (서장)
- 수치표: `docs/data/*.csv`. 메인 퀘스트 = `main_quest_oath.csv`, 서장 = `prologue_oath.csv`, 구출하는 동료 = `hunters.csv`, 연구 = `research.csv`, 칙령 = `cards.csv`

- 제목에 **미확정**이 붙은 문서는 아직 내가 검토 중. 구현하기 전에 확정됐는지 물어볼 것

- **작업할 시스템의 `docs/systems/` 문서와 관련 `docs/data/` CSV만 읽을 것.** 다른 문서는 필요할 때만
- `docs/data/*.csv`는 **기획 기준값**, `data/*.tres`는 **게임이 실제로 쓰는 데이터**. 수치를 바꿀 때는 둘을 맞출 것
- 기획 문서와 코드가 다르면 임의로 정하지 말고 나에게 물어볼 것. 정해지면 해당 `docs/` 문서도 같이 고칠 것

## 문서 규칙 (2026-12-07 개정: 초안 → 확정 → 구현 → 정리)

- **기준 문서**(`docs/game-plan.md` · `docs/roadmap.md` · `docs/systems/` · `docs/story/` · `docs/data/`)의 구조는 고정. 새 맨 위 문서·새 폴더를 만들지 않음 (예외: `docs/changes/draft/` · `docs/worklog/`)
- 기획은 네 단계로 흘러요 (초안 → 확정 → 구현 → 정리):
  1. **초안 (채팅에서 기획할 때)**: `docs/changes/draft/주제-영문.md`, **주제당 파일 하나**. 기획이 바뀌면 새 파일을 만들지 않고 **이 파일을 고쳐 씀**. 맨 위에 「정한 것 / 정할 것」. 번호 없음. 보류 · 나중에 정할 것도 여기에 (여러 파일에 흩지 않음). **Claude Code는 초안을 구현하지 않음** (참고로 읽기만)
  2. **확정 (사용자가 "확정"이라고 할 때, 채팅)**: 초안을 `docs/changes/C-번호-이름.md`로 잘라 ⬜. **번호는 `changes/README.md` 목록에 줄을 먼저 넣어 맡아 둔 뒤** 파일을 만듦 (번호 겹침 방지). 서로 엮인 것은 **묶음 하나**로, 맨 위에 구현 순서. 초안의 확정된 부분은 「→ C-n으로 확정」 한 줄로 바꿈
  3. **구현 (Claude Code)**: `changes/README.md` 목록 위에서부터 **⬜인 확정 파일만**. 구현하면서 기준 문서를 "후" 내용으로 고침
  4. **정리 (구현을 끝내는 커밋에서, 푸시 전)**: 아래 **안전장치 3개**를 다 지킨 뒤 그 **확정 파일을 지우고** 목록 줄도 지움 (요지는 푸시 때 `docs/worklog/` 기록에). 남은 「정할 것」이 있으면 지우기 전에 관련 초안으로 옮김. **`done/` 폴더는 쓰지 않음** — 지난 기록은 git에만 (`git log --grep C-030`)
- **정리 때 안전장치 3개** (확정 파일을 지우기 전에):
  1. **「없어지는 말」 검색이 0개**: 확정 파일마다 「없어지는 말」 목록 (예: `하인 급식소` · `3일 감찰` · `사흘 뒤`)을 적어 둠. `docs/` 전체 (`archive/` · `draft/` 빼고)에서 검색해 **0개일 때만** 지움. 「예전엔 ~였음」처럼 바뀐 과정을 설명하는 줄도 기준 문서에는 남기지 않음
  2. **`game-plan.md`는 매번**: 영향 문서 목록에 없어도, 통합 기획안의 해당 줄을 지금 규칙으로 고침 (한 줄이라도)
  3. **바로 못 고치는 기준 문서는 표시**: 다시 계산해야 하는 등 당장 못 고치면 그 문서 맨 위에 `> ⚠ C-n 반영 전: 무엇이 틀렸는지 한 줄` 을 붙이고, 고칠 일을 관련 초안 「정할 것」에 넣음. 고치면 표시를 지움
- **커밋 메시지가 기록**: 구현을 끝내는 커밋은 `C-번호: 제목` 으로 시작하고, 본문에 구현 메모 (기획과 다르게 한 것 · 임시로 정한 값)를 짧게. 확정 파일을 지운 뒤엔 이 커밋이 유일한 기록
- **푸시된 상태의 `docs/changes/`에는** README.md · 아직 구현 안 된 확정 파일(⬜ · 🔨 · ⏸) · `draft/` 초안 · `C-004`(임시 값 모음)만 있음. 끝난 것은 기준 문서에만
- **확정 파일은 서로 덮어쓰지 않음.** 아직 구현 전인 확정 파일을 바꿔야 하면 그 파일을 ⏸로 돌리고 초안에 다시 합친 뒤 새로 확정. 구현 중(🔨)이거나 끝난(✅) 것을 바꿀 때만 새 확정 파일
- **확정 파일은 작게**: 왜 · 전 → 후 · **없어지는 말** · 할 일 · 확인. 구현 메모는 커밋 메시지에. 구현하다 임시로 정한 값은 `C-004`(임시 값 모음)에 한 줄
- 진행 상태는 **`roadmap.md`(큰 순서)와 `changes/README.md`(세부) 두 곳에만**. 기준 문서 안에는 지금 규칙만
- 끝난·옛 문서는 `docs/archive/` (읽기만)

## 푸시 · 작업 기록 (2026-12-07)

- **세부 작업 중에는 커밋 · 푸시를 따로 권하지 않음.** 단계마다 "커밋할까요?" "푸시할까요?"를 묻지 않음. 커밋은 확정 파일(또는 묶음) 하나를 끝내는 「정리」 때 한 번, **푸시는 사용자가 하라고 할 때만**
- **푸시할 때마다 작업 기록 파일을 하나 만듦**: `docs/worklog/YYYY-MM-DD-짧은-영문.md` (같은 날 두 번째면 끝에 `-2`). 새로 만들기만 하고 지난 기록은 고치지 않음. 기록 파일도 같은 푸시에 넣음
- 다음 사람이 이것만 읽고 「지금 어디까지 왔고 무엇을 조심할지」 알 수 있게, **한 화면 안으로 짧게**:

```
# 2026-12-07 · 한 줄 요약

## 한 일
- C-032 와인 · 굶주림: 시작 피 9, 굶주림 단계식 (2~3줄)
- (지운 확정 파일은 무엇이었는지 요지를 여기에)

## 바뀐 곳
- 기준 문서: systems/resources.md · …
- 코드: scripts/territory/… (큰 덩어리만)

## 테스트
- 통과: … / 안 돌림 · 깨짐: …

## 기획과 다르게 한 것 · 남은 일 · 주의
- (브랜치 · 임시 값(C-004) · 덜 고친 문서(⚠) · 다음에 할 것)
```

- 푸시 커밋 메시지 끝에 기록 파일 이름을 한 줄 (`기록: docs/worklog/2026-12-07-…md`)

## 나에 대해

- 웹개발자. 프로그래밍은 익숙하지만 게임 개발과 Godot은 처음
- Godot 개념은 웹 개념에 빗대 짧게 설명해줘 (씬 = 컴포넌트, 노드 트리 = DOM, 시그널 = 이벤트, 오토로드 = 전역 스토어)
- 대답은 한국어로

## 환경

- Godot 4.8 stable (일반 버전, .NET 아님), GDScript. 4.7.2의 한글 입력 버그(godotengine/godot#123269)는 4.8에서 고쳐짐. 4.7.2는 쓰지 않음 (게임을 내보낼 때도)
- Windows
- 에디터는 실행·확인용. 코드와 씬은 가능하면 파일로 직접 작성

## 개발 범위 · 지금 단계

- 1막만, 플레이 종족은 뱀파이어만
- 처음부터 엔딩까지 이어지는 1막을 다듬는 단계. 도트 그림 · 음악 · 소리가 들어가 있음 (음악은 상업 이용 가능한 것만, 지금은 코드 합성 · `assets/audio/LICENSES.md`)
- **2막으로 미룸**: 동료 3성 · 후반 연구와 건물 · 종족 마을 의뢰 · 이웃 영지와의 관계. 1막에서 숨기거나 끈 목록은 `scripts/territory/territory_rules.gd`의 `act1_*`
- 새 기능을 더하기보다 덜어 내기. 1막에는 정체 숨기기 · 등불 이야기와 상관있는 것만, 하루 큰 일은 하나

## 핵심 규칙 요약 (숫자는 자주 바뀜 → 괄호의 문서 · 데이터가 기준)

- **전투 「어둠 속의 손」** (`battle.md`, 값 `data/battle/dark_rules.tres`): 모든 전투가 이 규칙 하나. 넓은 무대가 불빛과 어둠으로 나뉘고, 동료와 적은 걸어 다니며 알아서 싸움. 0.1초 고정 계산, 같은 씨앗 = 같은 결과. 배속 없이 일시정지만
- **영주**: 어둠에 숨어 커서로 적을 **낚아챔**. 어둠 속 적은 안전, 불빛 속 적은 세지만 3초 드러나 맞고 목격자가 달아남 (놓치면 의심). 낚아채서 번 **지닌 피** (최대 10)로 스킬 4칸을 씀. 게이지가 차면 **본모습** 8초. 적의 큰 공격 「노림」은 손으로 끊거나 막음
- **지는 조건은 영주 HP 0 하나**: 보통 밤 전투면 쫓겨 돌아옴 (게임 오버 아님). 동료는 죽지 않고 부상
- **동료** (`companion-roster.md`): 하겐 · 브란 · 세라 · 카스 · 엘린. 모두 밤에 구출해서 만나고 다섯까지 함께 나감. 1막은 ★2에서 멈춤. 동료 = 밤 사냥, **관리인** = 낮에 건물 감독
- **성장**: 레벨 상한 12, 동료는 영주 레벨까지. 영주 스킬은 동료와의 서약 · 강적의 피로 하나씩 돌아옴. 장비 = 무기 + 장신구 (10종) + 동료 전용 아이템
- **칙령** (`cards.md`): 32장. 낮 · 밤 칙령이 한 줄을 나눠 씀 (2칸 시작 → 최대 5칸), 걸린 것은 하루 한 장만 내림. 귀환할 때 전리품 3장 중 1장
- **밤 지도** (`field-play.md`): 밤의 땅 한 장에서 한 칸씩 이동, 시계는 행동할 때만 흐름, 18:00 ~ 06:00. 출발 · 귀환 = 성 또는 이은 포탈 거점 (성의 부서진 포탈을 낮에 고치고, 밤에 마을의 포탈을 눌러 이음, C-335). 지도 능력 (박쥐 정찰 등)은 없음. 저장 = 낮 언제든 + 출발 · 새벽 자동 + 밤엔 핀마다 중단 저장
- **1막 흐름** (`main_quest_oath.csv`): 날짜 끝 없음 (목표 약 12일). 서장 잿빛 송곳니 → 7일 남작의 감찰 식탁 → 8일 성 앞 방어전 → 금니 바르그 → **결전 세 판**을 이기면 엔딩. 지면 이틀 뒤 반격, 그것도 지면 끝. 첫날 고른 핑계가 식탁과 엔딩까지 돌아옴 (`LieThread`)
- **의심** (`residents.md` 10장): 100이 되면 교단의 진격, 못 막으면 「들킨 영주」로 끝
- **통치 저울** (`RulePath`): **공포는 영지민에 대한 공포** (적이 겁먹는 것 아님) — 새벽마다 피를 거두고 더 일하지만 문을 잠그고 밀고함. **자애**는 의심이 빨리 식고 마을이 숨기는 일을 거듦. 공포는 약버프, 자애는 약너프가 의도
- **피** (`resources.md`): 밤 (줄어서 들어옴) · 사혈 · 포로 · 공포에서 얻음. 영주 식사 · 승급 · 각성 · 전리품 다시 뽑기에 씀. 승급 · 각성할수록 식사가 늘어 **1막 끝까지 피가 모자라게**, 각성 ②는 어느 길이든 결전 전에 닿게
- **금화**: 벌이는 줄이고 쓸 곳은 늘림 (급료 · 세금 · 상점 상품 피 · 용병 · 깃발)

## 코드 규칙

- 타입을 명시한 GDScript (`var hp: int = 10`, `func attack(target: Unit) -> void:`). 타입을 모르는 채 멤버를 부르거나 다른 객체의 `_비공개` 이름을 부르면 `tests/test_typed_access.gd`가 실패함
- 파일·폴더는 snake_case, 클래스는 `class_name` PascalCase
- 카드·건물·적·스킬 수치는 코드에 박지 말고 데이터로 분리 (`data/` 아래 `.tres` Resource 또는 JSON). 규칙 값은 `*_rules.gd`의 `@export` 기본값 + `.tres`: **`.tres`에 적힌 값이 이김**, 고칠 때 둘 다 볼 것
- 로직과 화면 표시는 분리 (`*_logic.gd`는 화면을 모름, 화면 없이도 테스트 가능하게). 로직 → 화면은 시그널로
- 키 입력은 코드에 직접 쓰지 말고 InputMap 액션 이름으로 (`controls.md`)
- 전역 상태는 `GameState` 이름 대신 `GameStore.now` (화면 없는 테스트에서도 컴파일되게)
- 런 깃발 열쇠는 `Flags` 상수로. 저장에 그대로 들어가니 값을 바꾸지 말 것
- 긴 대사 · 글 표는 `data/text/<스크립트 이름>.json` → `GameText.dict()`
- 시그널에 이은 람다가 붙잡은 노드 · 객체는 먼저 사라질 수 있음 (`Lambda capture … was freed`). 한 번만 쓸 연결은 `CONNECT_ONE_SHOT`, 만든 객체는 끝날 때까지 쥐고 있기 (`CutsceneData.maker`)
- 폴더 구조:

```
scenes/      씬 (.tscn): battle/ dungeon/ field/ territory/ ui/. 노드는 대부분 스크립트가 만듦
scripts/     battle/dark/ 전투 (gimmicks/ 강적 장치) · field/ 밤 지도 · territory/ 낮 영지 · run/ 한 판의 진행 · 이야기
             village/ 종족 마을 · dungeon/ · cards/ 칙령 · items/ · ui/ 공용 화면 · fx/
data/        게임이 쓰는 데이터 (.tres · .json)
autoload/    game_state.gd (GameState: 런 · 저장 · 씬 이동) · controls.gd (InputMap)
docs/        기획 문서 (.gdignore로 Godot이 무시)
tools/       개발용 스크립트 (csv_to_tres.gd 변환기, make_*  그림 · 소리 만들기)
tests/       run_tests.py · test_* 로직 · ui_* 화면 클릭 · *_report 밸런스 숫자
```

- 어디부터 볼지:

| 고칠 것 | 시작할 파일 |
| --- | --- |
| 한 판의 상태 · 저장 | `scripts/run/run_state.gd` |
| 전투 규칙 / 화면 | `scripts/battle/dark/dark_battle_logic.gd` · `dark_rules.gd` / `dark_battle_scene.gd` · `dark_stage_view.gd` |
| 밤 지도 규칙 / 화면 | `scripts/field/night_map_logic.gd` (핀 `night_pins` · 자리 `night_sites` · 전투 앞뒤 `night_fight` · `night_battle_end`) / `night_map_scene.gd` |
| 영지 규칙 / 화면 | `scripts/territory/territory_logic.gd` · `territory_rules.gd` · `logistics.gd` / `territory_scene.gd` · `territory_hud.gd` |
| 의심 · 자애와 공포 | `scripts/territory/secret_logic.gd` · `scripts/run/rule_path.gd` |
| 서장 · 메인 퀘스트 | `scripts/run/opening_quest.gd` · `quest_log.gd` |
| 남작 · 결전 | `scripts/run/baron_*.gd` · `finale_plan.gd` |

- `docs/data/*.csv`를 고치면 `tools/csv_to_tres.gd`를 돌려 `data/`를 다시 만들 것 (`data/`의 스킬·유닛·적 .tres는 직접 고치지 말 것). `-- --check`를 붙이면 바뀔 내용만 보여 줌

### 테스트

```
python tests/run_tests.py changed      커밋 안 한 변경과 관련된 것만 (뒤에 파일을 적으면 그 파일만)
python tests/run_tests.py              빠른 묶음 (로직, 5분쯤)
python tests/run_tests.py save dark    이름에 이 글자가 든 것만
python tests/run_tests.py all          전체 (화면 클릭 · 1막 자동 플레이까지, 오래 걸림)
```

**언제 무엇을 돌리나** (사용자 2026-12-29)

| 언제 | 돌릴 것 |
| --- | --- |
| 구현하는 중 | `changed`만 |
| 확정 파일 하나를 끝낼 때 | 빠른 묶음 1번 |
| 푸시 전 | `all` 1번 |
| 문서나 글만 고침 | 안 돌림 |

- Godot은 `G:/Godot` 아래에서 가장 높은 버전을 저절로 찾음 (4.8을 쓸 것). 다른 곳이면 환경 변수 `GODOT`. 하나만 직접: `<콘솔 exe> --headless --path . --script res://tests/<이름>.gd`
- 테스트의 저장은 플레이 저장과 따로. 출력 전문은 `.godot/test_run/`
- 1막 끝까지 이어 가 보기: `tests/play_act1.gd -- path=love` · `path=fear bold=1`. 숫자만 보기: `blood_report` · `economy_report` · `dark_report` · `baron_report` · `power_report`
- 규칙을 바꾼 뒤 아직 안 맞춘 빨간 테스트가 있음 (`docs/worklog/` 최근 기록). 고치기 전에도 빨갰는지 먼저 볼 것
- **같은 폴더에서 다른 세션이 테스트나 병합 중이면 파일을 고치지 말 것** (결과가 섞임)

## Godot MCP (`.mcp.json`, `@coding-solo/godot-mcp`, 2026-12-09)

도구 이름은 `mcp__godot__<도구>`. 일을 이렇게 나눠 써요:

| 확인할 것 | 쓸 것 | 이유 |
| --- | --- | --- |
| 게임 로직 (전투 · 밤 지도 · 영지 계산) | **headless 테스트** (`python tests/run_tests.py <이름>`, 위 「테스트」) | 빠르고 출력이 짧음 (토큰 절약) |
| 실제로 켰을 때 나는 에러 (씬 로드 · 노드 경로 · 시그널 · 스크립트 오류) | MCP `run_project` → `get_debug_output` → **`stop_project`** | 사람이 F5로 보던 것을 직접 확인 |
| 씬 · 노드 만들기 | **코드로 직접** (`.tscn` · 스크립트, 「코드 규칙」) | MCP 씬 도구(`create_scene` · `add_node` · `save_scene`)는 기본 기능뿐. 쓰지 않음 |
| 파일을 옮기거나 이름을 바꾼 뒤 | MCP `update_project_uids` | `.uid` 참조가 깨지지 않게 |

- **실행했으면 반드시 `stop_project`로 멈춤.** 켜 둔 채로 다음 작업으로 넘어가지 않음.
- **확정 파일을 끝낼 때(「정리」 전)** 테스트에 더해 `run_project`로 한 번 켜서 `get_debug_output`에 에러 · 경고가 없는지 확인. 결과는 작업 끝에 한 줄로 알려줌 ("실행 확인: 에러 없음" / 에러 내용).
- `get_debug_output`은 텍스트만 받아요. **화면 모양 · 버튼 위치는 못 봐요** → 화면은 클릭 테스트(`tests/ui_*_click.gd`)나 사용자 확인으로.
- 연결이 이상하면 `/mcp` (상태 · 다시 연결). 서버 로그가 필요하면 `.mcp.json` `env`에 `"DEBUG": "true"`.
- 에이전트: `developer`는 실행 · 디버그 · UID 도구를 쓰고, `reviewer` · `playtester`는 `run_project` · `get_debug_output` · `stop_project`만 (씬을 고치는 도구는 쓰지 않음). 각 `.claude/agents/*.md`의 `tools`에 이 이름들을 넣어야 서브에이전트가 쓸 수 있음.

## 에이전트 (`.claude/agents/`)

| 에이전트 | 역할 | 코드 수정 |
| --- | --- | --- |
| `planner` | 기획자. 추천안·대안 작성, docs/ 관리, 문서 불일치 찾기 | X (docs만) |
| `developer` | Godot 개발자. 기획대로 구현, 버그 수정, 변환기 | O |
| `reviewer` | 리뷰어·QA. git diff를 기획·규칙과 비교, 테스트 실행 | X (읽기 전용) |
| `playtester` | 플레이어·밸런스. 피해·라운드 수 계산, 재미 평가, 수치 조정 제안 | X |
| `writer` | 스토리 작가. 세계관 바이블(`docs/story/bible.md`) · 줄거리 · 명칭 정리 · 대사 · 사건 · 설명문, 고딕 + 블랙유머 + 여운. 모드 3개 (대사 · 정리 · 바이블) | X (docs/story만, 다른 문서는 `changes/draft/story-names.md`에 제안) |

- 추천 흐름: `planner`로 정하기 → `developer`로 구현 → `reviewer`로 확인 → `playtester`로 밸런스 → 커밋
- reviewer·playtester는 사용량을 아끼려고 가벼운 모델(sonnet)로 설정돼 있음. **writer는 개연성 · 감성 정리를 위해 opus** (2026-12-09)

## 작업 방식

- **기획은 채팅(docs/ md만), 구현은 Claude Code.** 채팅은 `docs/changes/draft/` 초안을 고쳐 쓰고, 확정되면 `docs/changes/C-번호` 파일로 자름. Claude Code는 ⬜ 확정 파일만 구현하고 위 **문서 규칙**대로 처리할 것

- 한 번에 작게. 매 단계가 끝나면 에디터에서 F5로 실행되는 상태를 유지
- 작업이 끝나면 무엇을 확인하면 되는지(어떤 씬을 실행하고 뭘 눌러보면 되는지) 알려줄 것
- 커밋 · 푸시는 따로 권하지 않음 (위 「푸시 · 작업 기록」)
- `.godot/` 폴더는 건드리지 말 것 (Godot이 자동 생성하는 캐시)
- `.tscn`을 직접 쓸 때는 Godot 4 형식을 지키고, 확실하지 않으면 노드를 코드로 생성하는 방식을 택할 것
