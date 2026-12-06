# C-001 · 문서 구조 고정 (2026-12-04)

- **상태**: ✅ 2026-12-06
- **누가**: Claude Code (파일 옮기기·지우기는 채팅에서 못 해요)
- **왜**: 진행 상태를 적는 곳이 5군데(`design.md` 정한 것 · `game-plan.md` 진행 현황 · `planning-guide.md` 체크리스트·구현 메모 · `change-requests.md` · 각 시스템 문서의 확정/구현 메모)로 흩어져서 무엇이 최신인지 헷갈려요.

## 바뀌는 규칙 (전 → 후)

| | 전 | 후 |
| --- | --- | --- |
| 수정 기록 | `change-requests.md` 한 파일 + 문서 곳곳 | **`docs/changes/` 에 수정 1건 = 파일 1개** (`changes/README.md`) |
| 구현 순서 | `planning-guide.md` 맨 아래 | **`docs/roadmap.md`** |
| 기획 체크리스트 A~I | `planning-guide.md` | 끝났으니 **보관** (`docs/archive/`) |
| 초기 구상 | `docs/design.md` (계속 고침) | **보관** (`docs/archive/design.md`). 요약은 `game-plan.md` 하나 |

## 할 일

- [x] `docs/archive/` 만들고 옮기기 (`git mv`): `docs/planning-guide.md`, `docs/design.md`
- [x] `docs/change-requests.md` 지우기 (내용은 `changes/done/2026-12-04-R01-R13.md`에 보관됨)
- [x] 프로젝트 맨 위 `Claude outputs/` 폴더 지우기 (`field-brush-encounter.patch` 하나 — 필요하면 `docs/archive/`로)
- [x] 맨 위 옛 프로토타입 `player.gd` · `player.gd.uid` · `main.tscn` 이 안 쓰이면 지우기 (`project.godot`의 main scene 확인)
- [x] 코드·문서 안의 `planning-guide.md` · `design.md` · `change-requests.md` 링크를 새 위치로 (`grep -rn` 으로 찾기)
- [x] `game-plan.md` 맨 위 "진행 현황" 표를 "구현 상태는 `roadmap.md`, 수정은 `changes/`" 한 줄로 바꾸기
- [x] 끝나면 이 파일 상태 ✅ + 커밋, `changes/done/`으로 옮기기

## 확인

- `docs/` 맨 위에 `README.md` · `game-plan.md` · `roadmap.md` 와 폴더(`systems/` · `story/` · `data/` · `changes/` · `archive/` · `sim/` · `art/`)만 있음

## 구현 메모 (2026-12-06)

- `planning-guide.md` · `design.md` → `docs/archive/`. `change-requests.md` 지움.
- `Claude outputs/field-brush-encounter.patch` → `docs/archive/`. 그 폴더의 나머지 파일(도트 미리보기 png·zip)은 git에 없는 사람 파일이라 **지우지 않고 그대로 둠** — 필요 없으면 직접 지우기.
- 옛 프로토타입 `main.tscn` · `player.gd` · `player.gd.uid` 지움 (main scene은 `scenes/battle/battle_select.tscn`, 다른 곳에서 안 씀).
- 링크 고침: `game-plan.md`(맨 위 · 진행 현황 표 → 한 줄), `roadmap.md`, `systems/economy.md` · `equipment.md` · `screens.md` · `territory.md`, `.claude/agents/developer.md` · `planner.md` · `writer.md`.
- 옛 링크가 남은 곳: `changes/C-004` · `C-020`(과정 기록이라 그대로), `archive/` 안.
