# 2026-12-23 · 옛 전투 화면 · 사냥 접근 삭제, 밤 지도 · 전투 화면 그림 (C-203 6/6 일부 · C-214 · C-215)

## 한 일
- C-203 6/6 일부: 옛 전투 선택 화면 · 옛 전투 화면과 부품 · 「전투만 런」 삭제. 모든 전투가 새 전투 화면. 타이틀은 새 씬 `scenes/ui/title.tscn` (전에는 `battle_select.tscn`이라 에디터가 옛 화면으로 덮어씀)
- 사냥 접근 (C-165: 다가가기 · 숨기 · 돌 · 덮친다 · 몰래 물기) 전부 삭제. 전투 시작 「선제」 · 「기습당함」은 새 전투가 쓰므로 남김
- 새 전투 화면에 Esc 일시정지 메뉴 · 안 쓰는 전투 키 4 · 설정 2 삭제
- 새 전투 규칙: 처음부터 영주 혼자면 적이 달려듦 · 참았다 낚아채면 피해 최대 ×2 · 강한 몹 자리마다 배율 (1막 난이도 곡선 1차, 목표는 `enemies.md` 2-2)
- 첫날 밤 안내: 갈림길 고리 60초 · 서장 전투 1은 첫 낚아채기까지 멈춤 · 배운 버튼만 보임
- C-214 밤 지도 화면 그림 · C-215 전투 화면 그림과 칸: 구현 끝, 사용자 화면 확인 기다림
- 전투 캐릭터 도트 초안 (`art/source/battle_dot/`), 아직 게임에 안 씀

## 바뀐 곳
- 기준 문서: battle · controls · screens · field · field-play · enemies · game-plan · act1-tutorial
- 코드: scripts/battle/dark/ (새 dark_hud · dark_stage_view · 셰이더 2), scripts/field/ (새 night_map_art), scripts/ui/ (새 dev_test_list), autoload/
- 그림 · 글꼴: assets/pixel/battle · night_map, assets/fonts (갈무리, OFL), art/source/

## 테스트
- 통과: test_dark_* 전부 · test_night_map_logic · test_battle_* · test_save_migrate · test_test_preset · ui_* (아래 하나 빼고, 새 ui_battle_hud_click 포함) · smoke_run_ui. test_territory_logic은 사냥 접근 삭제 · 그림 작업 전에 통과
- 깨짐: ui_field_click 「도착 → [싸운다] / [즉결] 작은 창」 1개 (이 작업 전부터, 원인 안 봄)
- 안 돌림: ui_gate · land · portal · party · market · ledger · research · village · audit_click · economy_report. balance_night_map은 250초를 넘겨 끊김

## 기획과 다르게 한 것 · 남은 일 · 주의
- **pull 받은 뒤 에디터에 `battle_select.tscn`이 열려 있으면 저장하지 말고 닫기**
- 남은 옛 규칙 코드: `battle_logic.gd` · 스위치 `dark_kinds` / `kinds_override`. test_night_map_logic · test_territory_logic이 기대고 있어 같이 고쳐야 지움
- `battle.md` 본문은 아직 옛 규칙 (맨 위 ⚠) · `CLAUDE.md` 핵심 규칙 요약도 옛 전투 글
- C-215 남은 일: 서 · 남 · 북 배경 · 성 앞마당 · 낮 마당 배경 · 캐릭터 그림
- 임시 값은 C-004 206 ~ 211번. 다음 번호는 C-216
