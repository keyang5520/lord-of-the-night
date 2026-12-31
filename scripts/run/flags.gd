class_name Flags
extends RefCounted
## 런 깃발 (RunState.field_flags · NightMapLogic.flags)의 열쇠. 저장에 그대로 들어가니 값을 바꾸지 말 것.
## 콜론으로 끝나는 것은 앞글자: Flags.SLAIN + 자리 id

# 밤 지도의 자리 (뒤에 자리 id)
const SLAIN: String = "slain:"  # 강한 몹을 쓰러뜨림
const BASE_OPEN: String = "base_open:"  # 포탈 거점이 열림
const BASE_READY: String = "base_ready:"  # 마을 일은 풀었고 포탈만 누르면 됨 (C-335)
const LINK_TOLD: String = "link_told:"  # 포탈을 안 누르고 떠난다고 한 번 알려 줌
const RAIDED: String = "raided:"  # 털어 본 종족 마을 (한 번, C-332)
const BASE_CLOSED: String = "base_closed:"  # 거점이 닫힌 날
const HELD: String = "held:"  # 확보한 길 (어느 날까지)
const CLEARED: String = "cleared:"  # 한 번 비운 자리
const LOOTED: String = "looted:"  # 턴 날
const SEEN: String = "seen:"  # 본 자리 · 본 연출
const SHOWN: String = "shown:"  # 안개가 걷힌 자리
const CLOUDS: String = "clouds:"  # 구름이 걷히는 연출을 봄 (road · edict)
const HEARD: String = "heard:"  # 소문으로 들은 숨은 자리
const MAP: String = "map:"  # 지도로 아는 숨은 자리
const USED: String = "used:"  # 다 쓴 자리
const TWIG_TAKEN: String = "twig_taken:"  # 잔가지 보상을 가져감

# 영지 (뒤에 영지 id)
const GATE: String = "gate:"  # 문지기를 쓰러뜨림
const ARRIVED: String = "arrived:"  # 처음 들어섬
const CLUE: String = "clue:"  # 흔적 (영지:번호)
const WANTED: String = "wanted:"  # 현상수배를 잡음

# 마을 (뒤에 마을 id)
const OCCUPIED: String = "occupied:"  # 점령함
const HOSTILE: String = "hostile:"  # 등을 돌림
const FAVOR: String = "favor:"  # 호감
const ENTERED: String = "entered:"  # 들어가 봄
const QUEST_DAY: String = "quest_day:"  # 부탁을 받은 날
const QUEST_DONE: String = "quest_done:"  # 부탁을 끝냄
const VQ: String = "vq:"  # 부탁에서 고른 길
const RUMOR: String = "rumor:"  # 소문을 산 날
const GIFTED: String = "gifted:"  # 선물한 날
const BELL: String = "bell:"  # 종을 친 날
const STORIES: String = "stories:"  # 들은 이야기 수
const SAID: String = "said:"  # 이미 한 말

# 이야기 · 퀘스트
const OPENING: String = "opening:"  # 서장 단계 (뒤에 단계 id)
const MAIN: String = "main:"  # 메인 퀘스트
const SIDE: String = "side:"  # 서브 퀘스트 (id:단계)
const STORY: String = "story:"  # 사연
const PERK: String = "perk:"  # 사연 보상
const PREP10: String = "prep10:"  # 10일 준비를 끝냄
const AUDIT7: String = "audit7:"  # 7일 식탁에서 있었던 일
const LIE: String = "lie:"  # 거짓말 줄기
const LATE: String = "late:"  # 후반 며칠의 일
const ERRAND_DAY: String = "errand_day:"  # 세바스 심부름을 보낸 날
const FINALE_PARTY: String = "finale_party"  # 결전에 같이 간 사람들 (id를 쉼표로)
const ACT1_BARON: String = "act1_baron:"  # 남작의 끝
const RING: String = "ring:"  # 반지
const TOLD: String = "told:"  # 한 번만 하는 말
const MENACE_SEEN: String = "menace_seen:"  # 노림의 종류마다 답을 알려 준 횟수
const RULE_TOLD: String = "rule_told:"  # 공포 · 자애의 길 안내

# 하나짜리
const RULE_PATH: String = "rule_path"  # 다스리는 길 (love · fear · "")
const ACT_WON: String = "act_won"  # 결전을 이긴 영지
const JONAS: String = "jonas"  # 요나스의 피를 마셨나 (drank · 그 밖)
const JONAS_DAY: String = "jonas_day"  # 요나스를 만난 날
const JONAS_END: String = "jonas_end"  # 요나스 이야기의 끝
const VARG_ROAD: String = "varg_road"  # 금니의 길을 앎
const VARG_COIN: String = "varg_coin"  # 금니의 동전
const RAID_SEEN: String = "raid_seen"  # 횃불 행렬을 본 판 (두 번째부터는 짧게)
const VANGUARD: String = "vanguard"  # 선발대 방어전 (held · lost)
const PREP10_PICK: String = "prep10_pick"  # 10일 준비에서 고른 것
const ROAD10: String = "road10"  # 10일 옆길이 어느 길의 일인가 (love · fear · wolf), 준비를 고를 때 굳음
const ROAD10_DAY: String = "road10_day"  # 그 옆길이 열린 밤
const ROAD10_END: String = "road10_end"  # 그 옆길의 끝 (home · guide · drink · letter · missed)
const WOLF_PEACE_UNTIL: String = "wolf_peace_until"  # 늑대 마을 휴전이 끝나는 날
const ALIBI: String = "alibi"  # 알리바이를 지켰나
const ALIBI_SLIP: String = "alibi_slip"  # 알리바이가 샌 까닭
const TOLD_EDICT5: String = "told_edict5"  # 칙령 다섯 장 안내를 봄
const LOST_SUP: String = "lost_sup"  # 길 잃은 사람을 따라온 첫 관리인
const SUPPER12: String = "supper12"  # 12일 저녁을 먹음
const FIRST_OUT: String = "first_out"  # 처음으로 밤에 나간 날 (그 밤에 「지켜보는 불빛」)
const FIRST_MEAL_TOLD: String = "first_meal_told"  # 첫 식사 안내를 봄
const DUSK_AUTO: String = "dusk_auto"  # 저녁을 저절로 넘김
const GATE_FIXED: String = "gate_fixed"  # 성의 부서진 포탈을 고침 (C-335)
const ABBOT_PORTAL: String = "abbot_portal"  # 수도원 포탈
