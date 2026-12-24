# C-291 · 영지 이름 한글 입력 · 글자 치는 동안 화면 이동 (2026-12-24)

- 상태: 🔨 ①② 구현 끝 (2026-12-24) · ③ Godot 4.7.1 설치를 기다림
- 왜: 사용자 2026-12-24 「영지 지을때 이름 한글 하나씩 뿐이 안적히고 asd누르면 화면이 이상한곳으로 가짐」
- 영향 문서: `CLAUDE.md` (환경 · 테스트 명령의 Godot 버전) · `systems/controls.md` (3장 영지 카메라 줄)
- 구현 순서: ① 화면 이동 막기 (코드) → ② 이름 칸 다듬기 (코드) → ③ Godot 버전 바꾸기
- 대상: 8일 아침 감찰 결과 뒤 「영지 이름을 정하세요」 창 (S · A · B등급, `audit_scene.gd` `_name_panel()`). ①과 ③은 다른 입력칸에도 똑같이 들음

## 까닭 (두 문제는 원인이 서로 다름)

**1. 한글이 한 글자씩만 적힘 = Godot 4.7.2 자체의 버그.** 우리 코드 문제가 아님
- 다음 글자를 치면 앞 글자가 밀려나지 않고 덮어써짐 (「가」 다음에 「나」 → 「나」만 남음). Windows의 Microsoft 한글 입력기에서 남
- 알려진 문제: https://github.com/godotengine/godot/issues/123269 (4.7.2에서 생김, 4.7.1에서는 안 남)
- 고친 것: https://github.com/godotengine/godot/pull/123274. 엔진 소스를 견줘 확인함: **4.7.1 = 문제의 코드가 없음 · 4.7.2 = 있음 · 4.8 = 고친 코드가 들어 있음**. 4.7.3에도 들어갈 예정이지만 2026-12-24에는 아직 안 나옴
- 이 PC에서 직접 재현한 것은 아님 (증상 · 버전 · 소스가 맞는 것으로 판단). ③을 한 뒤에도 그대로면 다른 원인이니 다시 볼 것

**2. A · S · D에 화면이 움직임 = 우리 코드.** `territory_scene.gd` `_camera_keys()`가 `Input.get_vector()`로 키가 눌렸는지를 매 프레임 직접 읽음. 입력칸이 글자를 받아 가도 이 값은 그대로 눌림이라 지도가 같이 움직임. (작은 시험 프로젝트에서 확인: 글자 칸에 A가 적히면서 `camera_left`도 눌림)
- `_input()`에는 「글자를 치는 중이면 무시」가 이미 있음 (C-107). `_camera_keys()`에만 빠짐
- 영지민 창 「이름 찾기」 · 창고 「찾기」 · 만들 수 · 목표 칸도 같은 문제

## 바뀌는 것 (전 → 후)

| | 전 | 후 |
| --- | --- | --- |
| 글자 칸에 치는 동안 W A S D · 화살표 | 뒤의 지도도 움직임 | 글자 · 커서만. 지도는 그대로 |
| 글자 칸에 치는 동안 · 지도 연출 (감찰 등) 중에 마우스가 화면 끝에 닿음 | 지도가 밀림 | 안 밀림 |
| 지도 연출 중 W A S D · 화살표 | 지도가 밀려 연출이 화면 밖으로 | 안 움직임 (카메라는 연출만 움직임) |
| 이름 창이 뜰 때 | 칸을 눌러 커서를 놓고, 추천 이름을 지운 뒤 쳐야 함 | 커서가 이미 있고 추천 이름이 통째로 골라져 있음 → 바로 치면 바뀜 |
| 마지막 글자를 조합하는 중에 [이 이름으로] | 마지막 글자가 빠질 수 있음 | 마지막 글자까지 들어감 |
| Godot | 4.7.2 | **4.7.1** (4.7.3이 나오면 그것으로) |

## 할 일

### ① `scripts/territory/territory_scene.gd`

- [x] (구현은 `LineEdit.is_editing()`으로 봄: Enter로 끝낸 칸에 초점이 남아도 카메라가 다시 움직이게) 글자를 치는 중인지 보는 함수를 하나 두고 `_input()`의 C-107 줄도 이것을 쓰게 함

```gdscript
## 글자 칸에 치는 중인가 (이름 짓기 · 이름 찾기 · 만들 수 …): 단축키 · 카메라 키를 안 받음
func _typing() -> bool:
	var focus: Control = get_viewport().gui_get_focus_owner()
	return focus is LineEdit or focus is TextEdit
```

- [x] `_camera_keys()` 맨 앞 조건

```gdscript
# 전
if _report_box.visible or _modal_up():
# 후 (C-291: 글자 치는 중 · 지도 연출 중에는 키도 화면 가장자리도 안 받음)
if _report_box.visible or _modal_up() or _typing() or is_instance_valid(_map_scene):
```

- [x] `_input()`: `if get_viewport().gui_get_focus_owner() is LineEdit and not event.is_action_pressed("ui_cancel"):` → `if _typing() and not event.is_action_pressed("ui_cancel"):`

### ② `scripts/territory/audit_scene.gd` `_name_panel()`

- [x] 창이 뜨면 커서를 놓고 추천 이름을 모두 고름. `box.add_child(edit)` 다음에

```gdscript
(func() -> void:
	if is_instance_valid(edit) and edit.is_inside_tree():
		edit.grab_focus()
		edit.select_all()).call_deferred()
```

- [x] 추천 이름 버튼: `edit.text = idea` 앞에 `edit.cancel_ime()` (조합하던 글자가 추천 이름 뒤에 붙지 않게)
- [x] [이 이름으로]: `edit.text`를 읽기 **전에** `edit.apply_ime()` (조합하던 마지막 글자를 칸에 넣음)

### ③ Godot 4.7.1로

- [ ] 사용자가 4.7.1 stable (일반 버전, Windows 64비트)을 받아 `C:/Godat/`에 풀기: https://godotengine.org/download/archive/4.7.1-stable/ . 4.7.2 파일은 지우지 않아도 됨
- [ ] `.mcp.json` `GODOT_PATH`를 `C:/Godat/Godot_v4.7.1-stable_win64.exe`로
- [ ] `CLAUDE.md`: 「환경」의 `Godot 4.7.2 stable` → `Godot 4.7.1 stable (4.7.2는 한글 입력 버그가 있어 쓰지 않음)`, 「코드 규칙」 테스트 명령의 실행 파일 이름도. `.claude/agents/developer.md`도 같이
- [ ] 테스트 파일 머리말 주석의 `4.7.2`는 안 고쳐도 됨 (실행에 영향 없음)
- [ ] 바꾼 뒤 로직 테스트를 한 번 돌려 4.7.1에서도 통과하는지 확인. 4.7.1에서 깨지는 것이 있으면 고치지 말고 사용자에게 알릴 것 (그때는 4.8 또는 4.7.3 기다리기를 고름)
- **게임을 내보낼 때도 4.7.2로 만들지 않음**: 4.7.2로 만든 게임은 하는 사람에게도 같은 버그가 남

왜 4.8이 아니라 4.7.1인가: 4.8도 고쳐졌지만 큰 판올림이라 화면 · 테스트를 모두 다시 봐야 함. 4.7.1은 같은 4.7이라 바뀌는 것이 가장 적음.

**그 전에 급하면 (Windows 설정, 코드와 상관없음)**: 설정 → 시간 및 언어 → 언어 및 지역 → 한국어 「…」 → 언어 옵션 → Microsoft 입력기 「…」 → 키보드 옵션 → 「이전 버전의 Microsoft IME」 켬. 버그를 알린 사람이 4.7.2에서 이렇게 하면 된다고 적음. 하는 사람마다 켜야 하므로 해결책으로 쓰지 않음

### 테스트

- [x] `tests/ui_audit_click.gd` 이름 창 (`EstateNameOk`)에서: ① 뜨자마자 `EstateName`에 커서가 있고 글이 모두 골라져 있음 ② A 키 (`physical_keycode = KEY_A`, `unicode` 포함)를 누른 채 몇 프레임 → 칸에 글자가 적히고 지도 자리는 그대로 ③ 키를 뗌
- [x] `tests/ui_territory_click.gd`: 영지민 창 「이름 찾기」에 치는 동안 지도 자리 그대로 · 칸에서 나오면 A로 다시 움직임
- 한글 조합은 화면 없는 테스트로 못 봄 → 아래 「확인」을 사람이 직접

### 기준 문서

- [x] `systems/controls.md` 3장 카메라: 「글자 칸에 치는 동안 · 지도 연출 중에는 카메라 키와 화면 가장자리를 받지 않음」

## 안 바꾸는 것

- 이름 길이 (16자) · 추천 이름 · 이름이 쓰이는 곳 · 감찰 점수
- 글자 칸을 게임이 따로 만들어 버그를 피하는 방법: 엔진이 고쳤으므로 안 함

## 없어지는 말

- `Godot 4.7.2 stable` (CLAUDE.md)

## 확인

1. 시작 화면 → 「테스트 영지 · 6일 아침」 → 7일 18:00 감찰을 마치고 8일 아침 (B등급 이상) → 이름 창
2. 창이 뜨면 바로 한글로 「달빛골짜기」를 침 → 다섯 글자가 다 적힘
3. 한 / 영을 바꿔 `asdasd`를 침 → 글자만 적히고 뒤의 지도는 안 움직임
4. 「은빛마을」을 치고 마지막 글자에 밑줄이 있는 채로 바로 [이 이름으로] → 「제국 장부에 「은빛마을」 영지가 올랐습니다」
5. 영지민 창 「이름 찾기」에서도 2 · 3을 해 봄. 창을 닫으면 A · S · D로 지도가 다시 움직임
