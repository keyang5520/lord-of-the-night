# 밤 전투의 적 41종 (hero_night 그림체)

`docs/data/enemies.csv`의 적 41종 전부. 파일 이름 = 적 id. 동료 `hero_night/`와 같은 붓 · 옷 · 팔다리 부품으로 그렸어요. **전투 화면에 연결했어요** (C-229). 그림을 고친 뒤 `python src/export.py`를 돌리면 게임 그림 (`assets/pixel/battle/foe/`)이 바뀌어요. `이름_off`는 든 불이 꺼진 그림.

- `이름.aseprite` 부위별 레이어 + 동작 태그 (`wraith` · `abbot`은 비치는 그림이라 한 레이어) · `이름_sheet.png` 가로 한 줄 시트 · `이름.png` 첫 장
- `frames/이름.json` **연결할 때 읽을 표**: `cell` 칸 · `foot` 발 자리 · `hit` 공격이 닿는 장 · `tags` 동작 (번호는 1부터) · `times` 장마다 초
- `preview.png` 전체 · `preview_*.gif` 동작 · `preview_battle_동서남북.png` 게임 배경에 동료와 같이

| 칸 | 발 자리 | 적 |
| --- | --- | --- |
| 144×116 (동료와 같음) | (54, 108) | 나머지 29종 |
| **212×160** (1.3배) | **(92, 150)** | 강한 몹 12종: ash_fang · moon_wolf · astra · gold_tooth_varg · checkpoint_captain · baron · axe_prior · abbot · bone_abbot · dwarf_commander · bron · mine_golem |

## 동작

앞 35장은 동료와 순서가 같음: `idle` 1~8 · `attack` 9~20 · `walk` 21~28 · `hit` 29~31 · `down` 32~35 (적은 **완전히 쓰러짐**, 마지막 장에서 멈춤). 공격이 닿는 장은 근접 13 · 원거리 15 (`hit` 값). 그 뒤 장 번호는 적마다 달라서 `tags`를 읽을 것.

| 태그 | 장 | 누가 | 뜻 |
| --- | --- | --- | --- |
| `kneel` | 3 | 제압되는 적 | 무기를 놓고 무릎 꿇음. 마지막 장에서 멈춤 |
| `cast` | 4 | 강한 몹 | 큰 기술 모으기 (되풀이) |
| `strike` | 6 | 강한 몹 | 큰 기술. 첫 장에 닿음 |
| `pray` | 8 | priest | 성광 기도 (되풀이) |
| `flare` | 6 | hunter_knight | 성광탄 쏘아 올리기 |
| `turn` | 16 | turret | 탐조등 회전. n번째 장 = (n−1) × 22.5도, 0 = 오른쪽 · 90 = 화면 아래 (`beam_angle`과 같은 방향). 뒤집지 말 것 |

- 달아나기 = `walk`를 뒤집어 씀. 왼쪽을 볼 때는 동료처럼 `flip_h` + 발 자리도 뒤집기
- `wraith` · `abbot`은 반투명 픽셀이 있음

## 고치는 법

`.aseprite` · PNG는 스크립트가 만들어요 (직접 고치면 다시 돌릴 때 덮어써짐). `src` 값은 전체 경로이고 `/`로 끝나야 해요. 전체는 15분쯤, 한 종류는 20초쯤 걸려요.

```powershell
$ase = "C:\Program Files (x86)\Steam\steamapps\common\Aseprite\Aseprite.exe"
$src = "G:/LordOfTheNight/lord-of-thenight/art/source/battle_dot/enemy_night/src/"
& $ase -b --script-param "src=$src" --script-param "only=wolf,bandit" --script "${src}build.lua" | Out-Host   # only 를 빼면 전부
& $ase -b --script-param "src=$src" --script "${src}show.lua" | Out-Host    # 미리보기
```

| 파일 | 하는 일 |
| --- | --- |
| `list.lua` | 만들 목록 (이름 · 뼈대 · 큰 칸) |
| `kit.lua` | `hero_night/src`의 `brush.lua` · `figures.lua`를 **읽어서** 씀. 동료 파일은 안 고침. 동료 스크립트가 바뀌어 안 맞으면 오류로 알려 줌 |
| `anim.lua` | 자세 섞기 · 레이어 쌓기 · 출력 |
| `parts.lua` · `heads.lua` | 색 · 체격 (드워프 · 거구 · 마른 몸) · 갑옷 · 무기 / 얼굴 · 투구 · 모자 |
| `moves.lua` | 사람 모양의 동작 (베기 · 내려치기 · 찌르기 · 활 · 조준 · 던지기 · 할퀴기 · 기도) |
| `people.lua` · `folk.lua` / `folk2.lua` / `folk3.lua` | 도적 · 동쪽 / 교회 · 교단 · 추적자 / 망자 · 드워프 · 늑대인간 |
| `folk4.lua` | 시작 전투 (C-226): 은서약 병사 · 횃불병 · 석궁병 · 심판관 (`op_soldier` …), 서약기사 넷 (`op_knight1~4`). 41종에는 안 셈 |
| `beasts.lua` · `creatures.lua` | 늑대류 / 거미 · 박쥐 · 망령 · 포탑 · 석상 · 골렘 · 광물 짐승 |
