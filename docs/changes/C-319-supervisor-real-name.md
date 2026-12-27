# C-319 · 감독 고르는 목록에 감독관 이름이 「s1」로 뜨는 버그

> 🔨 구현 끝 · 사용자 확인 뒤 정리. 확정 (2026-12-27, 사용자 「감독관 네이밍 수정 필요 s1 이런식으로뜸」). 문서만 씀, 코드는 Claude Code에서.

## 왜
건물 창의 감독 칸 「+」를 누르면 뜨는 「누가 감독할까요?」 목록에서 감독관 이름 자리에 안쪽 번호 (`s1` · `s2` …)가 보임.

감독관은 실제로 이름을 갖고 있음 (`RunState.add_supervisor`가 이름을 뽑아 `sup_list`에 넣음). 이 목록만 이름을 다른 곳에서 찾음:

- `scripts/territory/seat_picker.gd` `_fill_supervise()` (447줄쯤)가 `companion_roster()`에서 이름을 찾고, 없으면 id를 그대로 씀
- `companion_roster()`에는 `recruited` 중 유닛 데이터 (`data/units/*.tres`)가 있는 사람만 있음. `add_supervisor`로 들어온 감독관 (`sup_list`: 무작위 ★1~3 · 영입 쪽지 · 계약서로 온 사람)은 모두 빠져 있음
- 감독관 상태창 · 동료 창 · 건물 창 감독 칸 · 금고는 `TerritoryLogic.companion_name()`을 써서 이름이 바르게 나옴

## 전 → 후
| 곳 | 전 | 후 |
| --- | --- | --- |
| 목록 줄 | ~~`s1 ★★`~~ | `한스 ★★` (그 감독관의 이름) |
| 앉힌 뒤 안내 | ~~`s1: 농장 감독을 시작해요`~~ | `한스: 농장 감독을 시작해요` |
| 옮긴 뒤 안내 | ~~`s1: 벌목장 → 농장 감독으로 옮겼어요`~~ | `한스: 벌목장 → 농장 감독으로 옮겼어요` |
| 이름순 정렬 | ~~`s1` · `s2` 번호순~~ | 보이는 이름의 가나다순 |

(「한스」는 예시.) 이름 짓는 방법 · 저장 · 숫자는 그대로. 이름은 이미 저장돼 있어서 **하던 저장에서도 바로 고쳐짐**.

## 할 일
1. `seat_picker.gd` `_fill_supervise()`: 이름을 `companion_name()`으로. 안 쓰게 된 `roster` 변수는 지움

```gdscript
var names: Dictionary = {}
for unit_id: String in t.companions:
	names[unit_id] = t.companion_name(unit_id)
```

2. 버튼의 노드 이름 `"Sup_" + unit_id`는 **그대로** (화면에 안 보이고 테스트가 씀)
3. `tests/ui_territory_click.gd`의 감독 칸 목록 검사에 이어서: `run.add_supervisor(2, "한스")`로 감독관을 넣고 목록을 열어, 그 줄에 「한스」가 있고 id가 없는지 · 누른 뒤 안내 글도 「한스」로 시작하는지. 볼크처럼 `recruited`에 든 사람은 전과 같은 이름인지도

## 없어지는 말
없음 (화면 글만 바로잡음). 기준 문서도 고칠 것 없음: 「감독관은 이름으로 보인다」는 지금 규칙 그대로.

## 확인
- 테스트: `res://tests/ui_territory_click.gd` · `res://tests/ui_people_click.gd`
- 직접: 시작 메뉴 → 「테스트 영지 · 6일 아침」 → 감독 칸이 빈 건물 → 감독 칸 「+」 → 감독관 둘이 사람 이름으로 나오면 됨. 한 명을 눌러 아래 안내 글도 확인
