# 소리 출처 · 라이선스 목록

이 폴더의 소리는 **모두 이 프로젝트가 코드로 직접 합성**한 것입니다.
외부 소리 파일 · 샘플 · 사운드폰트 · 악보를 하나도 쓰지 않았어요.
그래서 저작권은 이 프로젝트에 있고, **상업용 게임에 제한 없이 쓸 수 있습니다** (표기 의무 없음).

- 만든 도구: `tools/make_audio.py` (효과음은 파이썬 표준 라이브러리만, 음악은 numpy로 계산, 사인파 · 사각파 · 톱니파 · 잡음 · Karplus-Strong 현 합성)
- 다시 만들기: `python tools/make_audio.py` (무작위 씨앗 고정이라 매번 같은 소리)
- 형식: wav, 22050Hz, 16비트, 모노
- 만든 날: 2026-12-21

## 외부 소스를 넣을 때 규칙

- **넣어도 됨**: CC0 (퍼블릭 도메인), 직접 만든 것. 넣으면 아래 표에 출처 URL · 라이선스 · 받은 날을 한 줄씩 적음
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
| `sfx/coin.wav` | 금화 얻음 | 자체 합성 | 자체 |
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
