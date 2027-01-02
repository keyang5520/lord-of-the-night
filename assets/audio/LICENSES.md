# 소리 출처 · 라이선스 목록

`sfx/`와 `music/`의 소리는 **모두 이 프로젝트가 코드로 직접 합성**한 것입니다 (외부 샘플 · 사운드폰트 · 악보 없음).
그래서 저작권은 이 프로젝트에 있고, **상업용 게임에 제한 없이 쓸 수 있습니다** (표기 의무 없음).
`pack/`의 22개만 받은 무료 소리 팩 둘에서 왔습니다. **파일을 나눠 주는 것이 금지라 GitHub에 올리지 않고** 컴퓨터마다 넣습니다 → 아래 「받은 소리 팩」.

- 만든 도구: `tools/make_audio.py` (효과음은 파이썬 표준 라이브러리만, 음악은 numpy로 계산, 사인파 · 사각파 · 톱니파 · 잡음 · Karplus-Strong 현 합성)
- 다시 만들기: `python tools/make_audio.py` (무작위 씨앗 고정이라 매번 같은 소리)
- 형식: wav, 22050Hz, 16비트, 모노
- 만든 날: 2026-12-21

## 외부 소스를 넣을 때 규칙

- **넣어도 됨**: CC0 (퍼블릭 도메인), 직접 만든 것, 상업용으로 쓸 수 있다고 제작자가 적어 둔 것. 넣으면 아래 표에 출처 URL · 조건 · 받은 날을 한 줄씩 적음
- 파일을 나눠 주는 것이 금지면 `pack/`에만 둠 (`.gitignore`에 있음)
- **넣지 않음**: CC-BY-NC (비상업), CC-BY-SA (동일조건), GPL, 라이선스가 불분명한 것
- CC-BY(표기만 하면 됨)는 쓰기 전에 먼저 물어볼 것 (크레딧 화면이 필요해짐)

## 파일 목록

| 파일 | 용도 | 출처 | 라이선스 |
| --- | --- | --- | --- |
| `sfx/ui_click.wav` | 버튼 클릭 | 자체 합성 | 자체 (상업용 가능) |
| `sfx/ui_confirm.wav` | 확인 · 결정 | 자체 합성 | 자체 |
| `sfx/ui_cancel.wav` | 취소 · 닫기 | 자체 합성 | 자체 |
| `sfx/build_hammer.wav` | 건설 시작 (망치 3번 + 쿵) | 자체 합성 | 자체 |
| `sfx/build_done.wav` | 건설 완료 (종 아르페지오) | 자체 합성 | 자체 |
| `sfx/coin.wav` | 금화 얻음 (즉결 결과 · 적의 금화 기술) | 자체 합성 | 자체 |
| `sfx/hit_blunt.wav` | 둔기 · 주먹 타격 | 자체 합성 | 자체 |
| `sfx/hit_slash.wav` | 베기 | 자체 합성 | 자체 |
| `sfx/blood_drain.wav` | 흡혈 | 자체 합성 | 자체 |
| `sfx/level_up.wav` | 레벨업 | 자체 합성 | 자체 |
| `sfx/night_bell.wav` | 밤 시작 (낮은 종) | 자체 합성 | 자체 |
| `sfx/gate_bell.wav` | 갈림길 면접 종 (C-220) | 자체 합성 | 자체 |
| `sfx/skill_*.wav` · `sfx/menace.wav` | 영주 스킬 8개 · 전투의 「노림」 | 자체 합성 | 자체 |
| `sfx/cart_wheels.wav` | 연출: 마차 바퀴와 말발굽 (「지하의 토빈」 · 도망 컷씬) | 자체 합성 (`sfx_scenes()`) | 자체 |
| `sfx/cry.wav` | 도망 컷씬: 관 속의 우는 소리 | 자체 합성 (`sfx_scenes()`) | 자체 |
| `sfx/chain_drag.wav` · `sfx/chain_open.wav` | 연출: 쇠사슬 끌리는 소리 · 철컥 | 자체 합성 (`sfx_scenes()`) | 자체 |
| `sfx/war_*.wav` · `sfx/door_bolt.wav` · `sfx/door_break.wav` · `sfx/torch_lit.wav` · `sfx/night_wind.wav` | 쳐들어오는 밤: 북 · 쿵 · 뿔피리 · 발소리 · 빗장 · 문 부서짐 · 횃불 · 바람 (임시) | 자체 합성 (`sfx_raid()`) | 자체 |
| `sfx/b_*.wav` (21개) | 건물 누르는 소리 | 자체 합성 (`tools/make_building_sounds.py`, numpy) | 자체 (상업용 가능) |
| `sfx/c_*.wav` (39개) | 1막 컷신의 소리 | 자체 합성 (`tools/make_cutscene_sounds.py`, numpy) | 자체 (상업용 가능) |
| `music/day_territory_loop.wav` | 낮 영지 · 타이틀 (G장조 3/4, 78초) | `music_day()` | 자체 |
| `music/night_loop.wav` | 밤 지도 · 타이틀 (D단조 4/4, 91초) | `music_night()` | 자체 |
| `music/battle_loop.wav` | 보통 전투 (D단조 4/4, 69초) | `music_battle()` | 자체 |
| `music/strong_loop.wav` | 강적 · 본모습 · 방어전 (E단조 7/8, 63초) | `music_strong()` | 자체 |
| `music/finale_loop.wav` | 결전 · 시작 전투 뒷부분 (C단조 3/4, 65초) | `music_finale()` | 자체 |
| `music/boss_loop.wav` · `music/boss_hot_loop.wav` | 보스전과 그 위에 겹치는 층 (D단조 4/4, 53초) | `tools/make_boss_sounds.py` (numpy) | 자체 (상업용 가능) |
| `music/finale_hot_loop.wav` | 남작전에서 결전 곡에 겹치는 층 (C단조 3/4, 65초) | `tools/make_boss_sounds.py` (numpy) | 자체 (상업용 가능) |
| `sfx/boss_*.wav` (5개) | 보스전: 등장 · 단계 · 쓰러짐 · 늑대 울음 · 천둥 | `tools/make_boss_sounds.py` (numpy) | 자체 (상업용 가능) |
| `music/supper_loop.wav` | 식탁 · 결말 (F장조와 D단조, 74초) | `music_supper()` | 자체 |

음악 여섯 곡과 `sfx/skill_*.wav` · `menace.wav`는 2026-12-28에 만들었습니다. 선율 · 화성 · 편곡은 `tools/make_audio.py`에 적은 대로 새로 지었고,
기존 곡 · 샘플 · 사운드폰트 · MIDI 등 외부 소재는 쓰지 않았습니다. 다시 만들기: `python tools/make_audio.py music` (numpy 필요) · `python tools/make_audio.py sfx`

## 받은 소리 팩 (`pack/`, GitHub에 없음)

넣는 법: 두 팩을 아래 페이지에서 직접 받아 (둘 다 0원) 바탕화면에 풀고 `python tools/import_pack_sounds.py`. 확인은 `--check`. 앞뒤 빈 곳을 자르고 크기를 맞춤 (배경 둘은 원본 그대로).

- **RPG Essentials SFX** · Leohpaz: 상업용 가능. 이름은 필수 아님. 팩을 팔거나 무료로 나눠 주면 안 됨
- **Fantasy 200 SFX** · TomMusic: 상업용 가능. 글에는 이름이 필수 아니지만 댓글에서 적어 달라고 함. 다시 팔거나 나눠 주면 안 됨
- 두 이름을 게임의 저작권 화면에 적음 (`scripts/ui/license_text.gd`)

| 파일 | 용도 | 원본 | 팩 · 제작자 | 받은 날 | 조건 |
| --- | --- | --- | --- | --- | --- |
| `pack/p_melee.wav` | 가까운 보통 공격 | Sword Impact Hit 1.wav | [Fantasy 200](https://tommusic.itch.io/free-fantasy-200-sfx-pack) · TomMusic | 2027-01-02 | 상업용 가능 · 나눠 주기 금지 |
| `pack/p_bite.wav` | 짐승의 보통 공격 | 08_Bite_04.wav | [RPG Essentials](https://leohpaz.itch.io/rpg-essentials-sfx-free) · Leohpaz | 2027-01-02 | 상업용 가능 · 나눠 주기 금지 |
| `pack/p_bow.wav` | 활을 쏨 | Bow Attack 1.wav | [Fantasy 200](https://tommusic.itch.io/free-fantasy-200-sfx-pack) · TomMusic | 2027-01-02 | 상업용 가능 · 나눠 주기 금지 |
| `pack/p_arrow.wav` | 화살이 닿음 | Bow Impact Hit 1.wav | [Fantasy 200](https://tommusic.itch.io/free-fantasy-200-sfx-pack) · TomMusic | 2027-01-02 | 상업용 가능 · 나눠 주기 금지 |
| `pack/p_hurt.wav` | 미라벨이 맞음 | 61_Hit_03.wav | [RPG Essentials](https://leohpaz.itch.io/rpg-essentials-sfx-free) · Leohpaz | 2027-01-02 | 상업용 가능 · 나눠 주기 금지 |
| `pack/p_enemy_down.wav` | 적이 쓰러짐 | Dirt Land.wav | [Fantasy 200](https://tommusic.itch.io/free-fantasy-200-sfx-pack) · TomMusic | 2027-01-02 | 상업용 가능 · 나눠 주기 금지 |
| `pack/p_ally_down.wav` | 동료가 쓰러짐 | 21_Debuff_01.wav | [RPG Essentials](https://leohpaz.itch.io/rpg-essentials-sfx-free) · Leohpaz | 2027-01-02 | 상업용 가능 · 나눠 주기 금지 |
| `pack/p_shield.wav` | 브란의 방패 | 39_Block_03.wav | [RPG Essentials](https://leohpaz.itch.io/rpg-essentials-sfx-free) · Leohpaz | 2027-01-02 | 상업용 가능 · 나눠 주기 금지 |
| `pack/p_trap.wav` | 하겐의 덫 | Lock Unlock.wav | [Fantasy 200](https://tommusic.itch.io/free-fantasy-200-sfx-pack) · TomMusic | 2027-01-02 | 상업용 가능 · 나눠 주기 금지 |
| `pack/p_douse.wav` | 세라가 모닥불을 끔 | Waterspray 1.wav | [Fantasy 200](https://tommusic.itch.io/free-fantasy-200-sfx-pack) · TomMusic | 2027-01-02 | 상업용 가능 · 나눠 주기 금지 |
| `pack/p_start.wav` | 밤 지도 → 전투 | 25_Wind_01.wav | [RPG Essentials](https://leohpaz.itch.io/rpg-essentials-sfx-free) · Leohpaz | 2027-01-02 | 상업용 가능 · 나눠 주기 금지 |
| `pack/p_step_1.wav` | 밤 지도 발소리 | Dirt Walk 1.wav | [Fantasy 200](https://tommusic.itch.io/free-fantasy-200-sfx-pack) · TomMusic | 2027-01-02 | 상업용 가능 · 나눠 주기 금지 |
| `pack/p_step_2.wav` | 밤 지도 발소리 | Dirt Walk 2.wav | [Fantasy 200](https://tommusic.itch.io/free-fantasy-200-sfx-pack) · TomMusic | 2027-01-02 | 상업용 가능 · 나눠 주기 금지 |
| `pack/p_step_3.wav` | 밤 지도 발소리 | Dirt Walk 3.wav | [Fantasy 200](https://tommusic.itch.io/free-fantasy-200-sfx-pack) · TomMusic | 2027-01-02 | 상업용 가능 · 나눠 주기 금지 |
| `pack/p_loot.wav` | 전리품 | Chest Open 1.wav | [Fantasy 200](https://tommusic.itch.io/free-fantasy-200-sfx-pack) · TomMusic | 2027-01-02 | 상업용 가능 · 나눠 주기 금지 |
| `pack/p_enter.wav` | 밤 마을 열림 | Door Open 1.wav | [Fantasy 200](https://tommusic.itch.io/free-fantasy-200-sfx-pack) · TomMusic | 2027-01-02 | 상업용 가능 · 나눠 주기 금지 |
| `pack/p_portal.wav` | 포탈 | 88_Teleport_02.wav | [RPG Essentials](https://leohpaz.itch.io/rpg-essentials-sfx-free) · Leohpaz | 2027-01-02 | 상업용 가능 · 나눠 주기 금지 |
| `pack/p_denied.wav` | 못 함 | 033_Denied_03.wav | [RPG Essentials](https://leohpaz.itch.io/rpg-essentials-sfx-free) · Leohpaz | 2027-01-02 | 상업용 가능 · 나눠 주기 금지 |
| `pack/p_equip.wav` | 장비를 낌 | 070_Equip_10.wav | [RPG Essentials](https://leohpaz.itch.io/rpg-essentials-sfx-free) · Leohpaz | 2027-01-02 | 상업용 가능 · 나눠 주기 금지 |
| `pack/p_trade.wav` | 사고팖 | 079_Buy_sell_01.wav | [RPG Essentials](https://leohpaz.itch.io/rpg-essentials-sfx-free) · Leohpaz | 2027-01-02 | 상업용 가능 · 나눠 주기 금지 |
| `pack/p_night_loop.ogg` | 밤 숲 배경 | Forest Night.ogg | [Fantasy 200](https://tommusic.itch.io/free-fantasy-200-sfx-pack) · TomMusic | 2027-01-02 | 상업용 가능 · 나눠 주기 금지 |
| `pack/p_day_loop.ogg` | 낮 숲 배경 | Forest Day.ogg | [Fantasy 200](https://tommusic.itch.io/free-fantasy-200-sfx-pack) · TomMusic | 2027-01-02 | 상업용 가능 · 나눠 주기 금지 |
