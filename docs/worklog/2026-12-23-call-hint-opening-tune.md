# 2026-12-23 · 이름 부를 만한 순간에 카드 반짝임, 시작 전투 손질 (C-223 · C-226)

## 한 일
- C-223: 지금 부르면 도움이 되는 동료 한 명의 카드가 금색으로 깜빡임. 올리면 까닭 한 줄. 보기만 하고 전투 결과는 그대로. [자동] · 서장 · 시작 전투에는 없음
- C-226: 심판관 걸음 110 → 330 (걷는 그림도 빨라짐, 기사에게 달려들 때 배율 2.2 → 1.3) · 변신 전에도 낚아채기 피해 ×0.45 (빠져 있던 것)

## 바뀐 곳
- 기준 문서: systems/screens.md · data/battle_beats.csv
- 코드: scripts/battle/dark/ (dark_battle_logic `call_hint()` · dark_battle_scene · dark_hud · dark_rules · dark_types · dark_beat_runner · dark_foe_actor)

## 테스트
- 통과 16개: test_dark_ (beats · companions · battle_logic · foe_art · lord_ai · lord_skills · prologue · defense · night) · ui_ (battle_hud · dark_battle · ai_finish · opening_battle · party_fx · prologue · hunters)
- 안 돌림: 영지 · 밤 지도 테스트 (바뀐 코드 없음) · 밸런스 리포트

## 남은 일 · 주의
- C-223 · C-224 · C-225 · C-227 · C-229는 사용자 화면 확인 뒤 정리. 다음 번호 C-230
- 반짝임 기준 (HP 40% · 대기 2초 · 낚아챌 적 없음 3초)은 `dark_rules.gd` 값
