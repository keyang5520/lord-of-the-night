# MCP 먼저

**MCP로 할 수 있는 일은 MCP를 먼저 쓴다.** 셸 명령이나 파일 직접 수정은 MCP로 안 될 때만.

| 할 일 | 먼저 쓸 것 | 안 될 때 |
| --- | --- | --- |
| 게임을 켜서 에러 보기 | Godot `run_project` → `get_debug_output` → **`stop_project`** | 콘솔 exe로 실행 |
| 버전 · 프로젝트 정보 | Godot `get_godot_version` · `get_project_info` | — |
| 새 씬 · 노드 · 스프라이트 넣기 | Godot `create_scene` · `add_node` · `load_sprite` · `save_scene` | 시그널 연결 · 세부 속성은 스크립트로 |
| 파일을 옮기거나 이름을 바꾼 뒤 | Godot `update_project_uids` · `get_uid` | 에디터를 한 번 엶 |
| 도트 그림을 그리고 고치고 검사 | Aseprite 도구 (`view_sprite` · `lint_sprite`로 확인) | `tools/make_*` 스크립트로 만든 그림은 그 스크립트를 고침 |

- **게임 로직 확인은 테스트**(`testing.md`), 켰을 때 나는 에러는 MCP. MCP는 화면 모양을 못 보니 화면은 `ui_*` 테스트나 사용자 확인으로
- 코드나 씬을 고친 작업은 끝에 `run_project`로 한 번 켜 보고 결과를 한 줄로 알린다. 켰으면 반드시 `stop_project`
- 노드를 스크립트가 만드는 기존 화면은 그 방식을 따른다. MCP를 쓰려고 씬으로 바꾸지 않는다

## 연결되지 않으면 구현하지 않는다

- **Godot과 Aseprite MCP가 둘 다 연결돼 있어야 구현한다.** 하나라도 끊겼으면 `scripts/` · `scenes/` · `autoload/` · `data/` · `assets/` · `project.godot`를 고치지 않는다. 훅(`.claude/hooks/mcp_gate.py`)도 막는다
- 막히면 멈추고 어느 것이 끊겼는지 사용자에게 알린다. `/mcp`로 다시 연결하고, 설정은 `.mcp.json.example`을 본다
- **셸이나 다른 도구로 돌아가지 않는다.** 훅이 못 알아본 방법이라도 마찬가지
- 훅은 이 컴퓨터에서 서버가 켜지는지를 본다 (되면 10분 기억). 훅은 통과했는데 이 대화에 `mcp__godot__*` · `mcp__aseprite__*` 도구가 없으면 역시 멈추고 `/mcp`를 부탁한다
- 기획 문서 · 규칙 · 코드 읽기 · 테스트는 연결 없이도 된다
