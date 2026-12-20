# C-172 · 출처 없는 재료 4개에 얻는 곳 주기 (잔불의 핵 · 화약 · 금니 조각 · 강화석) (2026-12-20)

- 상태: ⬜ 확정
- 묶음: C-169 → C-170 → C-171 → **C-172** → C-173
- 왜: 쓰는 곳은 있는데 새 밤 지도 (C-117)에서 나오는 곳이 없음. 잔불의 핵 = 마력 발전소 3레벨 · 니엘의 부탁 · 화염 속성 / 화약 = 군사시설 3레벨 (상점 밤 재료 칸만) / 금니 조각 = 핀치의 부탁 (지금 못 깸) / 강화석 = 장비 강화 (옛 검은 숲 지도에만 있어 장비 강화가 막힘)
- 사용자 결정 (2026-12-20): 초안 3장 ④ 추천안 그대로
- 초안: `draft/night-spoils-day-buildings.md` 3장 ④
- 영향 문서: `docs/data/enemies.csv` (`reward_items`) · `data/enemies/*.tres` · `systems/items.md` · `systems/resources.md` 3장 (재료 아이템 표) · `field-play.md` 16장 (숨은 자리 보상) · 보물 핀 (`field_rules.gd`)

## 바뀌는 규칙 (전 → 후)

| 재료 | 전 | 후 |
| --- | --- | --- |
| 잔불의 핵 | 나오는 곳 없음 | **북 문지기 국경 사령관 1** (`dwarf_commander`, 한 번) · **숨은 자리 잊힌 대장간 +1** (룬 돌 5 · 마석 3 · 설계도에 더함) |
| 화약 | 상점 밤 재료 칸만 | + **화약 도적 30%로 1** (`powder_bandit`, 동 · 고블린 마을 경비) |
| 금니 조각 | 없음 | **동 문지기 금니 바르그 1** (`gold_tooth_varg`, 한 번) → 핀치의 부탁을 깰 수 있음 |
| 강철 수염 | 없음 | **강철수염 브론 1** (`bron`, 핵심부 · 2막에 만남). 1막엔 그대로 못 얻음 |
| 강화석 | 옛 검은 숲에만 | **보물 핀 20%로 강화석 1** (아니면 지금처럼 숫돌). 값은 `C-004`에 임시 |

## 없어지는 말

- 없음

## 할 일

- [ ] `enemies.csv` · `data/enemies/`: `dwarf_commander` 「철 5 · 잔불의 핵 1」 · `gold_tooth_varg` 「금니 조각 1」 · `bron` 「철 5 · 강철 수염 1」 · `powder_bandit` 「화약 1」 30% (`reward_items`에 확률이 없으면 `field_rules.gd`에 `powder_drop_chance` 30 새 값)
- [ ] `night_map_logic.gd` `HIDDEN` `forgotten_forge` loot에 `ember_core: 1`
- [ ] `field_rules.gd`: `treasure_temper_chance` 20 (보물 핀에서 강화석 1, 아니면 `treasure_item` 숫돌)
- [ ] `C-004`에 임시 값 한 줄 (화약 30% · 강화석 20%)
- [ ] 문서: `items.md` · `resources.md` 3장 · `enemies.md` · `field-play.md` 16장

## 확인

- 국경 사령관을 잡으면 전리품에 잔불의 핵 1, 바르그를 잡으면 금니 조각 1 → 핀치의 부탁 [넘긴다]가 켜짐
- 동쪽에서 화약 도적을 여러 번 잡으면 가끔 화약
- 보물 핀을 여러 번 열면 가끔 강화석 → 대장간 강화가 됨
