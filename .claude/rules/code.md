---
paths:
  - "scripts/**"
  - "autoload/**"
  - "scenes/**"
  - "data/**"
  - "tests/**"
  - "tools/**"
---

# 코드 규칙

- 타입을 명시한 GDScript (`var hp: int = 10`). 타입을 모르는 채 멤버를 부르거나 남의 `_비공개` 이름을 부르면 `test_typed_access`가 실패한다
- 파일 · 폴더는 snake_case, 클래스는 `class_name` PascalCase
- 수치는 코드에 박지 않고 데이터로. 규칙 값은 `*_rules.gd`의 `@export` 기본값 + `.tres`이고 **`.tres`에 적힌 값이 이긴다**. 고칠 때 둘 다 본다
- `data/`의 스킬 · 유닛 · 적 `.tres`는 직접 고치지 않는다. `docs/data/*.csv` → `tools/csv_to_tres.gd`
- 로직과 화면을 나눈다. `*_logic.gd`는 화면을 모르고, 로직 → 화면은 시그널로
- 키는 InputMap 액션 이름으로
- 전역 상태는 `GameState` 대신 `GameStore.now` (화면 없는 테스트에서도 컴파일되게)
- 런 깃발 열쇠는 `Flags` 상수로. 저장에 그대로 들어가니 값을 바꾸지 않는다
- 긴 대사 · 글 표는 `data/text/<스크립트 이름>.json` → `GameText.dict()`
- 시그널에 이은 람다가 붙잡은 노드는 먼저 사라질 수 있다. 한 번만 쓸 연결은 `CONNECT_ONE_SHOT`, 만든 객체는 끝날 때까지 쥐고 있기
- 4.4 이후 바뀌었을 수 있는 Godot API는 `.claude/reference/godot/`를 먼저 본다
- `.tscn`을 직접 쓸 때는 Godot 4 형식. 확실하지 않으면 노드를 코드로 만든다
- `.godot/`는 건드리지 않는다
