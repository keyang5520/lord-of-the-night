# Lord of the Night

정체를 숨긴 뱀파이어 영주 미라벨의 2.5D 영지 육성 RPG. 낮에는 인간 마을의 다정한 영주인 척 영지를 키우고, 밤에는 어둠에 숨어 적을 낚아채는 실시간 전투를 한다. **1막 · 뱀파이어만** 만들고, 지금은 처음부터 엔딩까지 이어진 1막을 다듬는 단계.

둘이 같이 개발한다. 대답은 한국어로, Godot 개념은 쉬운 말로 짧게 설명한다.

## 어디를 볼까

- **기획은 `docs/game-plan.md`(지도)에서 시작.** 시스템마다 문서 · 데이터 · 코드 · 상태가 한 줄씩 있다
- 큰 그림은 `docs/plan/` 다섯 장: `structure` 구조 · `story` 스토리 · `design` 디자인 · `flow` 흐름 · `sound` 사운드
- **작업할 시스템의 문서와 데이터만 읽는다.** 문서 맨 위에 ⚠가 있으면 옛 규칙이 섞인 것이라 코드 · 데이터가 지금 규칙
- 지금까지 한 일은 `docs/worklog/`의 최근 기록, 기다리는 일은 `docs/changes/`
- `docs/data/*.csv`는 기획 숫자, `data/*.tres`는 게임이 쓰는 숫자. 둘은 늘 같아야 한다

## 일하는 순서

1. **기획**: 초안(`docs/changes/draft/`)은 자유롭게 고친다. 채팅에서는 기획 문서만 고치고 코드는 Claude Code가 맡는다
2. **확정**: 사용자가 "확정"하면 `docs/changes/주제-영문.md`로. 목적 · 바뀌는 규칙 · 안 바뀌는 것 · 완료 조건 · 미정 항목을 채운다. 번호는 붙이지 않는다
3. **구현**: ⬜ 확정 파일, 또는 사용자가 이 대화에서 바로 시킨 일. 결과를 바꾸는 미정 항목이 있으면 먼저 묻는다
4. **정리**: 기준 문서를 지금 규칙으로 고치고 확정 파일을 지운다. 작업 기록에 덧붙인다

한 번에 작게, 끝날 때마다 실행되는 상태로. 새 기능을 더하기보다 덜어 낸다.

## 꼭 지킬 것

- **기획과 구현은 늘 같아야 한다.** 구현이 달라지면 같은 커밋에서 문서도 고친다. 크게 다르면 멈추고 「⚠ 기획과 많이 다름」, 이미 구현된 기획을 바꾸게 되면 「⚠ 완료된 기획이 바뀜」을 먼저 알린다 → `.claude/rules/plan-vs-code.md`
- **테스트는 바뀐 것과 관련된 것만.** 작은 작업에 전체를 돌리지 않는다 → `.claude/rules/testing.md`
  - 늘 `python tests/run_tests.py`로 돌린다. 이미 통과한 것은 건너뛰고, 늦거나 멈춘 것은 실행기가 끊는다. Godot을 직접 켜야 하면 꼭 시간 제한(`timeout`)을 건다
  - **오래 걸리는 것을 기다리며 방치하지 않는다.** 끊긴 것은 두고 나머지를 진행한 뒤, `python tests/run_tests.py cuts`로 원인을 찾아 작업 기록에 남긴다. 끊긴 것을 통과로 보고하지 않는다
- **MCP로 할 수 있는 일은 MCP 먼저. Godot · Aseprite MCP 가운데 하나라도 연결되지 않으면 구현하지 않고 알린다** (기획 문서 작업은 됨) → `.claude/rules/mcp-first.md`
- 문서를 고칠 때는 `.claude/rules/planning.md`, 코드를 고칠 때는 `.claude/rules/code.md`

## 작업 기록

**한 사람당 하루 한 파일**: `docs/worklog/YYYY-MM-DD-이름.md` (이름 = `git config user.name`). 파일을 바꾼 작업이 끝날 때마다 덧붙인다. 지난 날의 기록과 다른 사람의 기록은 고치지 않는다. 모아 보기는 `/today`.

```
# 2026-12-29 · 이름

## 한 일
- 주제: 무엇을 왜 (한두 줄)

## 기획과 달라진 점
- 전 → 후, 고친 문서

## 테스트
- 돌린 것과 결과 / 안 돌린 것

## 플레이 확인
- [ ] 어디서 무엇을 눌러 보면 되는지

## 남은 일 · 주의
- …
```

## 커밋 · 푸시

- 커밋이나 푸시를 할지 단계마다 묻지 않는다. 커밋은 확정 파일 하나를 끝낼 때 한 번, **푸시는 사용자가 하라고 할 때만**
- 커밋 메시지는 `주제: 한 일`. 본문에 기획과 다르게 한 것과 임시로 정한 값을 짧게
- 푸시할 때는 그날의 작업 기록도 같이 넣는다

## 끝 보고

바뀐 것 · 기획과 달라진 점 · 테스트와 실행 확인 결과 · 사용자가 눌러 볼 것을 짧게.

## 환경

- Windows · Godot 4.8 stable (일반 버전, GDScript). 4.7.x는 쓰지 않는다
- 테스트 실행기가 Godot을 찾는다. 못 찾으면 환경 변수 `GODOT`에 콘솔 exe 경로
- Godot · Aseprite MCP 설정은 컴퓨터마다 다르다 (`.mcp.json.example`). `GODOT_PATH`는 폴더가 아니라 **exe 파일**
- 소리 팩 둘은 GitHub에 없다. itch.io에서 직접 받아 (0원) 바탕화면에 푼다: [RPG Essentials](https://leohpaz.itch.io/rpg-essentials-sfx-free) · [Fantasy 200](https://tommusic.itch.io/free-fantasy-200-sfx-pack)
- 그다음 `python tools/import_pack_sounds.py`를 한 번 돌린다 (다른 곳에 풀었으면 그 폴더를 뒤에 적는다). 없어도 게임은 돌고 그 소리만 안 난다

## 코드에서 시작할 곳

| 고칠 것 | 파일 |
| --- | --- |
| 한 판의 상태 · 저장 | `scripts/run/run_state.gd` · `autoload/game_state.gd` |
| 전투 규칙 / 화면 | `scripts/battle/dark/dark_battle_logic.gd` · `dark_rules.gd` / `dark_battle_scene.gd` · `dark_stage_view.gd` |
| 밤 지도 규칙 / 화면 | `scripts/field/night_map_logic.gd` · `night_pins.gd` · `night_fight.gd` / `night_map_scene.gd` |
| 영지 규칙 / 화면 | `scripts/territory/territory_logic.gd` · `territory_rules.gd` / `territory_scene.gd` · `territory_hud.gd` |
| 서장 · 메인 퀘스트 · 남작 | `scripts/run/opening_quest.gd` · `quest_log.gd` · `baron_*.gd` · `finale_plan.gd` |

씬의 노드는 대부분 스크립트가 만든다. `tools/`는 변환기와 그림 · 소리 만들기, `tests/play_act1.gd`는 1막 자동 플레이.

## 에이전트 (`.claude/agents/`)

`planner` 기획 문서 · `developer` 구현 · `reviewer` 읽기 전용 검토 · `playtester` 재미와 밸런스 · `writer` 이야기와 대사. 작은 일은 맡기지 않고 직접 한다.
