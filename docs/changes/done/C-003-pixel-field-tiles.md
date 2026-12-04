# C-003 · 도트 그래픽: 필드 땅 타일 (2026-12-04, 옛 R-11의 남은 부분)

- **상태**: ✅ 2026-12-05 C-007에서 같이 구현 (필드 마름모 도트 32×16: 수풀·나무·물·다리·벽 — `done/C-007-territory-quarter-view.md` 구현 메모)
- **기획에서 정할 것**: 필드(검은 숲)가 지금 **마름모 쿼터뷰**인데, 도트 타일(수풀·나무·물·다리·벽)을 그대로 마름모에 얹을지, **위에서 본 네모 칸**으로 바꿀지
- **같이 볼 것**: C-007 (영지도 쿼터뷰로). 둘 다 쿼터뷰로 정하면 이 질문의 답은 "마름모 타일로 새로 그림"이에요.
- 그 밖의 도트 그래픽(영지·전투·아이콘·동료·적)은 끝났어요 (`changes/done/2026-12-04-R01-R13.md` R-11)

## 옛 기록

### R-11 · 도트 그래픽 1차 넣기 (2026-12-04) — 🔨 필드 땅 타일만 남음 (⏸ 기획 질문)

- **기준**: `design.md` 그래픽 방향, 채팅에서 받은 `lord-of-the-night-pixel-art.zip` (사람이 프로젝트 폴더에 풀어 줄 것)
- **zip 구성 → 넣을 곳**
  - `icons/` 19 · `tiles/` 14 · `buildings/` 21 · `characters/` 5 · `companions/` 9 · `enemies/` 8 → **`assets/pixel/`** 아래 같은 이름 폴더
  - `preview/` · `source/` (그림을 만든 Python 스크립트) → **`docs/art/`** (Godot이 무시)
- **할 일**
  - [x] 프로젝트 기본 텍스처 필터를 **Nearest** (도트가 번지지 않게), 필요하면 픽셀 배율 정수로
  - [x] 영지 지도: 땅 기호 → 타일 (`.` grass/grass2 · `H` herb · `M` mushroom · `F` forest · `R` rock · `C` castle_ground · `X` ruin, 길 path, 물 water), 건물 id → `buildings/<id>.png` (건물 id와 파일 이름 같음, 폐허 = ruin, 성 = castle)
  - [x] 하인 → `servant`/`servant2` 무작위, 구울 → `ghoul`, 세바스 → `sebas`, 영주 → `lord` (필드 영주도)
  - [x] 동료 → `companions/<이름>.png` (volk · lira · finch · martha · lu · osric · abel · garet · niel — 동료 id와 다르면 표로 맞추기), 전투 화면 칸·하인 목록·동료 창
  - [x] 적 → `enemies/<적 id>.png` (wolf · sigil_wolf · ash_fang · bandit · bandit_archer · bandit_accountant · priest · silver_monk = `data/enemies` 파일 이름과 같음). 전투 화면 + 필드 보스
  - [x] 도구 바 아이콘 (R-10 ⑥): `icons/<이름>.png` — select · demolish · clear · gather · house · food · material · blood · gold · craft · support · fear · special · repair · servants · companion · dispatch · orders · menu
  - [ ] ⏸ 필드(검은 숲): 수풀 → brush, 나무 → forest, 물 → water, 다리 → bridge, 벽 → wall (필드는 마름모 쿼터뷰라 그대로 쓸지, 위에서 본 칸으로 바꿀지는 기획에 물어볼 것)
- **확인**: F5 → 0일 영지가 도트 그림으로, 하인이 걸어 다님
- **구현 메모**
  - 그림 경로는 `scripts/ui/pixel_art.gd` (`PixelArt`) 한 곳에서: 동료 id → 파일 표 (`blacksmith` → volk, `hunter` → lira, `tax_officer` → finch, `cook` → martha, `wolf_child` → lu, `alchemist` → osric, `priest` → abel, `guard_captain` → garet, `mage` → niel). 그림이 없으면 예전 도형으로 그림.
  - `project.godot`: `default_texture_filter = Nearest`. Tabler SVG 아이콘(HUD 위 줄·작은 창)은 그 부분만 Linear로 둬서 번지지 않게.
  - **픽셀 배율**: 영지 칸은 지금 22px (16px 타일 × 1.375배)이라 정수 배율이 아님 → 도트 굵기가 조금 고르지 않음. 정수(16 또는 32)로 맞추면 지도가 320px로 작아지거나 640px로 화면을 넘어서 그대로 둠. 전투 칸 · 필드 영주/보스는 2배(32×48) 정수.
  - 영지: 건물 이름은 고르거나 마우스를 올렸을 때만 (짓는 날 · Lv2↑는 늘 작은 딱지). 짓는 중 = 반투명 + 비계 줄, 지을 자리 미리 보기도 그 건물 그림. 배치된 동료는 건물 오른쪽 아래에 동료 그림. 영주 · 세바스는 성문 앞에 서 있음 (지도에 원래 없던 것).
  - 하인 종족은 그림에 옅은 물빛 (드워프 주황 · 늑대인간 파랑), 굶으면 회색. `servant`/`servant2`는 하인 id 홀짝으로 고정.
  - 전투: 적 그림은 좌우로 뒤집어 아군 쪽을 보게, 정예 금 · 보스 붉은 테두리는 네모로. 하인 목록 버튼에 하인/구울 그림, 동료 창에 초상.
  - 영지 땅 기호에 길 · 물이 없어서 `path` · `water` · `dirt` 타일은 아직 안 씀 (지도 데이터 `home_basin.tres`에 기호를 더하면 바로 씀).
  - 프로젝트 루트의 `Claude outputs/` (zip · 미리보기)는 그대로 둠 — 필요 없으면 지워도 됨.

