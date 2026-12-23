# 캐릭터 도트 (미라벨 · 브람 · 브란 · 세라 · 카스 · 엘린)

같은 6명을 **쓰는 곳에 따라 두 그림체**로 만들어 둔 폴더예요. (2026-12-23 결정)

| 폴더 | 쓰는 곳 | 한 프레임 | 프레임 | 방향 |
| --- | --- | --- | --- | --- |
| `chibi/` | **낮**: 영지에서 활동하는 캐릭터 | 40×42 | 12 | 정면만 |
| `hero_night/` | **밤**: 전투 캐릭터 | 144×116 | 35 | 오른쪽만 |

> **hero_night는 전투 화면에 연결했어요** (C-225, 2026-12-23). `.aseprite`를 고친 뒤 `art/source/battle_ui/hero_export.lua`를 돌리면 게임 그림이 바뀌어요. chibi는 게임에 연결하지 않아요: 영지의 동료 · 미라벨 도트는 chibi를 본보기로 `art/source/town_companions/`에 새로 그렸어요 (C-230, 앞 · 옆 · 뒤 걷기).

## 파일

두 폴더 모두 이름 규칙이 같아요.

- `이름.aseprite`: 부위별 레이어 + 동작 태그가 있는 원본
- `이름_sheet.png`: 가로 한 줄 시트 (게임에는 이것을 쓰면 됨)
- `이름.png`: 첫 프레임 한 장
- `preview*.png` · `preview*.gif`: 눈으로 확인하는 용도
- `src/`: 그림을 만드는 Aseprite Lua 스크립트 (`.gdignore`로 Godot이 무시)

이름: `mirabel` `bram` `bran` `sera` `kas` `elin`

## 프레임 표 (번호는 1부터. Godot `Sprite2D.frame`은 0부터라 1을 뺌)

**chibi** (시트 480×42, `hframes = 12`)

| 태그 | 프레임 | 한 장 시간 |
| --- | --- | --- |
| `idle` | 1~8 | 0.17초 |
| `walk` | 9~12 | 0.13초 |

**hero_night** (시트 5040×116, `hframes = 35`)

| 태그 | 프레임 | 한 장 시간 | 메모 |
| --- | --- | --- | --- |
| `idle` | 1~8 | 0.14초 | 반복 |
| `attack` | 9~20 | 프레임마다 다름 | 맞는 순간: 근접(미라벨 · 브란 · 카스 · 엘린) = 13, 활(브람 · 세라) 발사 = 15 |
| `walk` | 21~28 | 0.10초 | 반복 |
| `hit` | 29~31 | 0.06 · 0.12 · 0.10초 | |
| `down` | 32~35 | 0.10 · 0.10 · 0.12 · 0.60초 | 무릎 꿇기. 마지막 장에서 멈춤 |

- 정확한 시간은 `.aseprite`의 프레임 시간을 볼 것
- **hero_night 발 기준점은 (54, 108)**. 칸 가운데가 아니에요 (오른쪽은 무기 · 효과 자리). 위치를 맞출 때 이 점을 땅에 놓을 것
- chibi는 가로 가운데 (x = 20), 발바닥이 칸 맨 아래쪽
- `preview_battle.png`는 hero_night를 **2배**로 올린 모습. 도트가 뭉개지지 않게 정수 배로만 키울 것
- 왼쪽을 볼 때는 `flip_h` (hero_night는 기준점도 같이 뒤집어야 함: x = 143 − 54 = 89)

## 그림 규칙 (새 캐릭터 · 적을 그릴 때)

**hero_night**: 자세는 자연스럽게, 디테일은 촘촘하게

- 무릎을 굽히고 발을 벌린 전투 자세. 꼿꼿이 세우지 않음
- 옷자락은 짧고 해지게 해서 다리가 보이게 (치마 · 수녀복은 예외)
- 명암은 큰 면 3~4단계. 잔줄을 많이 넣지 않음. 주름은 몇 줄만
- 빛은 왼쪽 위 달빛. 발쪽으로 갈수록 어둡게. 외곽선 `#0A080D`
- 색은 차분하게. 선명한 빨강은 피 · 미라벨에게만
- 디테일은 얼굴, 버클, 갑옷, 무기에 모음

**chibi**: 2~3등신, 밝은 색, 레이어마다 자기 색에 맞는 짙은 외곽선

## 고치는 법

**`.aseprite`나 PNG를 직접 고친 뒤 스크립트를 돌리면 고친 것이 덮어써져요.** 스크립트를 고치거나, 손으로 고치기로 했으면 그 캐릭터는 스크립트를 다시 돌리지 않기.

이 폴더에서 PowerShell로 (`src` 값은 **전체 경로**이고 **`/`로 끝나야** 함):

```powershell
$ase = "C:\Program Files (x86)\Steam\steamapps\common\Aseprite\Aseprite.exe"
$dir = (Get-Location).Path -replace '\\','/'

# hero_night: 그림 (한 명만이면 뒤에 bran) → .aseprite → 미리보기
python "$dir/hero_night/src/heroes.py"
& $ase -b --script-param "src=$dir/hero_night/src/" --script "$dir/hero_night/src/sheet_ase.lua" | Out-Host
& $ase -b --script-param "src=$dir/hero_night/src/" --script "$dir/hero_night/src/show.lua" | Out-Host

# chibi: 그림 + 미리보기 한 번에
& $ase -b --script-param "src=$dir/chibi/src/" --script "$dir/chibi/src/run.lua" | Out-Host
```

| 고칠 것 | hero_night/src | chibi/src |
| --- | --- | --- |
| 몸 · 옷 · 무기 · 색 | `preview2.png` · 부위 나누기 `heroes.py` | `chibi_a.lua` · `chibi_b.lua` (글자 한 개 = 픽셀 한 개) |
| 얼굴 · 머리 | `preview2.png` (감은 눈은 `heroes.py`의 `EYES`) | 위와 같음 |
| 자세 · 동작 · 효과 | `poses.json` · `heroes.py` · `fx_*.png` | `chibi_anim.lua` |
| 붓 · 명암 · 외곽선 | `rig.py` | `chibi_lib.lua` |
| 원본 그림에서 도트 되살리기 | `look_cut.py` | 없음 |
| 미리보기 | GIF = `show.lua` · `preview.png` · `preview_battle.png` = `python preview_now.py` (변신 후 미라벨 · 새 적 · 게임 배경) | `run.lua` |

- **hero_night 여섯 명은 2026-12-23부터 `hero_night/preview2.png` (사용자가 준 새 모습)의 도트를 그대로 써요.** 순서: `look_cut.py` (도트 되살리기 → `look_*.png`) → `heroes.py` (부위를 나눠 35장, 자세표 `poses.json`) → `sheet_ase.lua` (.aseprite) → `show.lua` · `preview_now.py`. **`acts.lua`를 돌리면 옛 모습으로 덮어써지니 돌리지 않기** (`figures` · `heads` · `puppet` · `acts.lua`는 옛 모습 그리는 법)
- **`art/source/mirabel_reference.jpg`를 지우거나 옮기지 말 것.** hero_night 미라벨 얼굴을 이 그림에서 만들어요
- hero_night의 좌표는 72×64 뼈대 기준이고 1.5배로 그려져요 (`brush.lua`의 `tp`)

## 남은 일

- [ ] hero_night: 적을 같은 그림체로 (지금 적은 단순한 옛 도트라 차이가 남)
- [ ] hero_night 미라벨: 뒷머리 끝이 살짝 천처럼 보임
- [x] hero_night: 게임에 연결 (C-225)

## 지난 기록

옛 시안 `night`(72×64)와 `hero`(144×116)는 `hero_night`로 합친 뒤 2026-12-23에 지웠어요. git에 올린 적이 없어 되살릴 수 없어요.
