# 2026-12-28 · 1막 개편 (브랜치 `eight-points`, main에 안 합침 · 4라운드 도중 멈춤)

독립 심사 6개 분야를 8점으로 올리는 작업. 점수 (개편 전 → 3차): 스토리 6.5 → 8.0 · 디자인 6.5 → 8.0 · 첫 플레이 5.5 → 7.5 · 전투 6 → 7.5 · 흐름 5 → 7.0 · 소스 5 → 6.5. 4라운드 뒤로는 안 매김.

## 받아서 실행하기
`git fetch` → `git checkout eight-points` → Godot에서 `project.godot` 열고 F5 → 「새 게임 시작」. 저장 폴더가 따로라 (`project.godot`의 `custom_user_dir_name`) main의 저장과 안 섞임. 옛 이야기 저장은 안 열림.

## 한 일
- 이야기: 새 게임 맨 앞 전투 → 「7년 뒤」, 첫날 핑계가 7일 식탁 · 9일 · 엔딩까지 돌아옴, 요나스 가족, 남작의 의사, 강적의 피로 잃은 힘을 되찾음, 엔딩 10장, 브람 → **하겐**
- 전투: 불빛 속 낚아채기의 보상과 벌, 「노림」, 스킬마다 다른 효과, 결전 새 단계, 동료 다섯까지 출전, 장신구 20 → 10종 (효과가 실제로 듣게)
- 낮과 살림: 하루 큰 일 하나로 덜어 냄, 공포 약버프 (피를 거둠) · 자애 약너프, 금화 벌이 줄이고 상품 셋 (피 · 용병 · 깃발), 칙령 40 → 32장 · 한 줄 다섯 칸 · 하루 한 장 내림, 연구 30칸
- 2막으로 미룸: 동료 3성, 연구 · 건물, 종족 마을 의뢰 등 (`docs/changes/draft/act2-*.md`)
- 화면: 식탁 · 엔딩 · 전투 배경 · 밤 지도 그림, 음악 6곡 (코드로 합성, 외부 소재 없음 `assets/audio/LICENSES.md`), 라이선스 화면
- 소스: 옛 이야기 · 옛 전투 · 걷는 필드 삭제, 큰 파일 나눔, 타입 검사 (`tests/test_typed_access.gd`), 테스트 실행 `python tests/run_tests.py`

## 테스트
- 통과: test_run_through · test_typed_access · test_save_migrate · test_day_flow · test_lie_thread · ui_people_click · ui_dark_battle_click · 켜기 오류 없음
- 빨강 (빠른 묶음 49개 중 10여 개, 규칙이 바뀐 탓인지 버그인지 안 가른 것 포함): test_town_land · hunters · homes · people · suspicion · nights, test_nightmap_story · villages, test_oath_story · main_quest_oath · baron_plan · dark_night · battle_power, test_day_scenes

## 남은 일 · 주의
- **안 잼**: 마지막에 바꾼 피 곡선. 바꾸기 전 한 판씩은 자애 12일 · 공포 13일 엔딩, 두 번째 각성에는 둘 다 못 닿았고 공포가 앞서지 못함 → 이어서 가장 먼저
- 화면으로 안 본 것: 여섯 명 전투, 상점 상품 셋, 용병이 나온 전투, 공포 한 줄, 6일 상자의 목표 표시
- 해골 (위험 표시)이 실제보다 무섭게 뜸 · 엘린 없이 결전은 25~44%로 어려움
- 기준 문서 일부가 옛 숫자 (economy · equipment · buildings · resources · battle 15장), `CLAUDE.md`도 옛 규칙 (없어진 테스트 이름, 의심 −5, 브람)
- main에 합치기 전에 `project.godot`의 `use_custom_user_dir` · `custom_user_dir_name` 두 줄을 뺄 것
