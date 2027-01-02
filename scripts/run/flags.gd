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
const CLOUDS: String = "clouds:"  # 구름이 걷히는 연출을 봄 (road. edict는 없어진 칙령 「그림자 군주」의 것)
const HEARD: String = "heard:"  # 소문으로 들은 숨은 자리
const MAP: String = "map:"  # 지도로 아는 숨은 자리
const USED: String = "used:"  # 다 쓴 자리
const TWIG_TAKEN: String = "twig_taken:"  # 잔가지 보상을 가져감
const BOSS_MET: String = "boss_met:"  # 등장 연출을 본 보스 (다음엔 짧게, 뒤에 적 id)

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
const GUILD_ROOM: String = "guild_room:"  # + 동료 id: 길드 자리가 모자라 못 나간다고 알려 준 날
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
const ACT1_ENDING_SEEN: String = "act1_ending_seen"  # 엔딩을 끝까지 봄
const ACT2: String = "act2"  # 2막이 시작된 날 (1막을 이긴 다음 날)
const ACT2_TRIAL: String = "act2_trial"  # 타이틀의 「2막 시작 (시험판)」으로 만든 판이라는 표시
const ACT2_ROAD: String = "act2_road:"  # 2막에 열린 땅 (뒤에 영지 id): road = 14칸까지 줄기만 · dark = 옆 가지까지 (Act2Plan)
const ACT2_LAMP: String = "act2_lamp:"  # 그 땅 주인의 등 (뒤에 영지 id): stolen · missed · asked (정문으로 감)
const ACT2_DUEL: String = "act2_duel:"  # 결판: open 갈 수 있음 · guard 경비를 넘음 · won · folded 접어 둠
const ACT2_OUT: String = "act2_out:"  # 얻은 땅: occupy 점령 · ally 동맹
const ACT2_LOST: String = "act2_lost:"  # 결판을 놓친 밤 수
const ACT2_DEMAND: String = "act2_demand:"  # 주인의 요구를 들어줌
const ACT2_MET: String = "act2_met:"  # 그 땅의 동료를 만남 (새 스킬)
const ACT2_KEEP: String = "act2_keep:"  # 지킴이로 선 동료 id
const ACT2_ASK: String = "act2_ask:"  # 들어준 부탁 수
const ACT2_ASK_DAY: String = "act2_ask_day:"  # 마지막으로 부탁을 들어준 날
const ACT2_HELP: String = "act2_help"  # 오늘 밤 도우러 올 이웃 땅 (새벽에 지움)
const ACT2_HELPED: String = "act2_helped"  # 도움을 받은 밤 (뒤에 : 와 땅)
const ACT2_TALE: String = "act2_tale"  # 두 땅을 마친 다음 날 (편지가 오는 날)
const ACT2_REVEAL: String = "act2_reveal"  # 정체가 드러난 길: told 내 입으로 · denied 부인 · mirror 거울
const ACT2_HELD: String = "act2_held"  # 성 앞에서 막은 웨이브 수 (끝난 뒤)
const ACT2_DAY19: String = "act2_day19"  # 방어전 다음 날 = 기획의 19일
const ACT2_SLIP: String = "act2_slip"  # 19일 뒤로 밀린 날 수
const ACT2_NORTH: String = "act2_north"  # 북쪽으로 갈 수 있음 (20일부터)
const ACT2_GO: String = "act2_go"  # 오늘 밤 내가 직접 막거나 되찾을 땅
const ACT2_RAID: String = "act2_raid:"  # 이 밤 그 땅에서 직접 이김
const ACT2_TAKEN: String = "act2_taken:"  # 행렬에 등을 빼앗긴 땅
const ACT2_SOLDIERS: String = "act2_soldiers"  # 병사 한 무리를 둠
const ACT2_POST: String = "act2_post"  # 병사가 선 땅
const ACT2_FEAST: String = "act2_feast"  # 오늘 밤 연회로 맡긴 땅
const ACT2_FEASTED: String = "act2_feasted"  # 연회를 씀 (한 번)
const ACT2_LEFT: String = "act2_left"  # 공개 때 떠난 사람 수
const ACT2_GONE: String = "act2_gone"  # 떠난 사람들의 기록 (JSON 글). 사과하면 그 사람으로 돌아옴
const ACT2_IDLE: String = "act2_idle"  # 다음 땅을 안 고르고 보낸 밤 수
const ACT2_EASED: String = "act2_eased"  # 백야 요새에서 져서 줄어든 요새의 빛 (1까지만 줄어듦)
const ACT2_FALLS: String = "act2_falls"  # 백야 요새에서 진 수 (「이번 밤들」)
const ACT2_WAITED: String = "act2_waited"  # 24일부터 요새에 안 간 밤 수 (요새의 빛 +1씩)
const ACT2_MEND: String = "act2_mend"  # 어젯밤 요새에서 짐: 오늘 밤은 쉬어도 빛이 안 오름
const ACT2_SORRY: String = "act2_sorry"  # 떠난 사람을 찾아감
const ACT2_FIVE: String = "act2_five"  # 5성 물음을 미룸 (아침에 저절로는 안 뜨고 할 일 줄에서 다시 들음)
const ACT2_VOW: String = "act2_vow:"  # 5성의 약속을 쓴 밤 (뒤에 동료 id)
const ACT2_TRIED: String = "act2_tried"  # 이 밤 등 앞에서 싸우기는 함 (새벽에 지움)
const ACT2_RESTED: String = "act2_rested:"  # 싸우러도 안 가고 등을 놓친 땅 (없으면 가서 실패한 것)
const ACT2_PREP: String = "act2_prep:"  # 그 땅의 재료로 해 둔 요새 준비
const ACT2_PREPPED: String = "act2_prepped"  # 요새 준비를 한 번이라도 함 (부서져도 요새의 빛 −1은 남음)
const ACT2_FELL: String = "act2_fell"  # 이 밤 백야 요새에서 짐 (새벽에 값을 치르고 지움)
const ACT2_STILL: String = "act2_still:"  # 점령한 땅의 등으로 빛을 끈 밤 (뒤에 땅)
const ACT2_STILL_MORE: String = "act2_still_more:"  # 등을 닦아 둔 날 붉은 갓을 두 번째로 내린 밤 (뒤에 땅)
const ACT2_BEATEN: String = "act2_beaten"  # 행렬을 직접 돌려보낸 수 (요새의 빛 −1씩)
const ACT2_LIGHT: String = "act2_light"  # 요새를 넘은 밤의 요새의 빛 (「이번 밤들」)
const ACT2_ASKED: String = "act2_asked"  # 마지막으로 아침 물음을 받은 날 (하루 하나)
const ACT2_FOUGHT: String = "act2_fought"  # 이 밤 결판 · 행렬 · 되찾기에 나가서 짐 (새벽에 지움. 없으면 쉰 것)
const ACT2_SPILL: String = "act2_spill"  # 요새의 빛이 0 ~ 3을 넘쳐 덜어 낸 만큼
const ACT2_SCARS: String = "act2_scars"  # 공개 뒤 결판에서 진 수 (요새의 빛 +1씩)
const ACT2_FORT_AT: String = "act2_fort_at"  # 백야 요새에서 이미 넘은 판 수
const ACT2_RECAP: String = "act2_recap"  # 「이번 밤들」을 봄
const ACT2_DONE: String = "act2_done"  # 백야 요새를 넘음
const ACT2_SCENE: String = "act2_scene:"  # 본 아침 장면 (뒤에 장면 id)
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
