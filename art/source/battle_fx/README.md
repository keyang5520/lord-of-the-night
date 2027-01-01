# 스킬 이펙트 도트 (C-227)

전투 무대 (`hero_night` 인물)와 **같은 도트 크기**의 이펙트. 영주 (`lord/`, 48장. `bump` · `land` · `mist_red` · `hunt_cut` · `hunt_smoke` · `wall_on` · `leash_peg`는 `.aseprite`에 바로 그린 것이라 고칠 때는 only=export) · 동료 (`party/`, 24장 · 대표 스킬 큰 그림 `party_big/`, 9장).

| 파일 | 무엇 |
| --- | --- |
| `lord/이름.aseprite` | 고칠 수 있는 원본 (프레임 시간 포함) |
| `lord/이름.png` | 스크립트가 그린 가로 한 줄 |
| `lord/frames.txt` | 이름 · 너비 · 높이 · 장수 · 기준점 x y · 장마다 ms |
| `src/kit.py` | 색 · 붓 (띠 · 고리 · 박쥐 · 핏방울 · 연기) |
| `src/lord_a.py` · `src/lord.py` | 그림 하나 = 함수 하나 (앞: 낚아채기 · 장막 · 유혹 / 뒤: 송곳니 · 군림) |
| `src/vamp.py` | 본모습. `queen_*.png` 다섯 층 (날개 둘 · 몸 · 팔 둘)을 자세 값 (`Pose`)대로 움직여 모든 장을 만듦 |
| `src/queen_cut.py` | `art/source/chat/미라벨_디자인_개선안2.png`에서 도트 격자를 되살려 위 층들과 `girl_v2.png`를 뽑음. **개선안 그림을 지우거나 옮기지 말 것** |
| `src/party.py` | 동료 재주 (브람 덫 · 브란 끌어내기 · 세라 횃불 쏘기 · 카스 붙잡기 · 엘린 치료와 향) + 화살. 색은 인물 옷에서 뽑음 |
| `src/pack.lua` | PNG → `.aseprite` → 게임 그림 + `dark_fx_sheets.gd` |
| `preview.gif` · `preview.png` · `preview_form.gif` (본모습) · `preview_party.gif` (동료) | 눈으로 보는 용도 (`src/preview.py`) |

이름 끝 `_on` = 이어지는 동안 반복 · `_off` = 풀릴 때.

## 고치는 법

```powershell
$ase = "C:\Program Files (x86)\Steam\steamapps\common\Aseprite\Aseprite.exe"
$src = "G:/LordOfTheNight/lord-of-thenight/art/source/battle_fx/src/"

# 스크립트를 고쳤을 때 (Python + numpy + Pillow)
python "$($src)lord.py"     # 영주
python "$($src)party.py"    # 동료
python "$($src)party_big.py" # 동료 대표 스킬 (브람 턱 · 브란 방패 · 세라 매 · 카스 사슬 · 엘린 장미창), 붓은 silk.py. 미리보기 = show_party.py → show/
& $ase -b --script-param "src=$src" --script "$($src)pack.lua" | Out-Host

# .aseprite를 손으로 고쳤을 때: 내보내기만. 위 두 줄을 돌리면 손으로 고친 것이 덮어써짐
& $ase -b --script-param "src=$src" --script-param only=export --script "$($src)pack.lua" | Out-Host
```

칸 크기 · 기준점을 바꾸면 `frames.txt`도 맞춰야 함. 장수 · 시간은 `.aseprite`를 따름.

2막 장치의 소품 (종틀 · 종 · 백야등 · 냄새 · 기둥 · 거울)은 `src/act2_props.lua`를 Aseprite로 돌리면 `a2_*.aseprite`와 `assets/pixel/battle/props/a2_*.png`가 같이 나옴 (맨 위 `ROOT`만 이 컴퓨터 경로로).

## 그림 규칙

- 부드럽게 하기 (반투명 가장자리) 없음. 사라질 때는 조각조각 부서지거나 (`fade`) 박쥐 · 핏방울로 흩어짐 (`scatter`). 점점이 구멍 뚫기 금지. 안개 · 불길 · 달무리만 반투명
- 갈래색 6단계 (`kit.py`): 장막 남보라 · 유혹 분홍 · 송곳니 선홍 · 군림 금 + 선홍
- 때리는 순간은 밝은 심 1 ~ 2장, 전체 0.4 ~ 1초. 오래 남는 것은 작고 어둡게 (HP 바 · 이름을 안 가리게)
- 정수 배로만 키울 것
