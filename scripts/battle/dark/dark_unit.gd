class_name DarkUnit
extends BattleUnit
## 새 전투 「어둠 속의 손」 무대 위의 한 명 (C-203 10-1): 자리 · 걸음 · 역할 · 빛.
## HP · 상태 · 데이터는 BattleUnit 것을 그대로 쓴다 (밖의 정산이 BattleUnit으로 읽음). slot은 안 씀 (늘 0).

## 무대 자리 (로직 단위)
var pos: Vector2 = Vector2.ZERO
## 걸음 (초당) · 사거리 · 원거리인가
var speed: float = 60.0
var attack_range: float = 30.0
var ranged: bool = false
## 다음 공격까지 남은 초 (공격 간격 = 데이터의 beat)
var attack_cd: float = 0.0

## 적의 빛 역할
var role: DarkTypes.Role = DarkTypes.Role.FIGHTER
## 든 횃불 반지름 (0이면 없음) · 꺼져 있는 남은 초
var torch_radius: float = 0.0
var torch_off: float = 0.0
## 불지기 · 대장 · 빛잡이가 돌아갈 고정 빛 (DarkBattleLogic.fires의 번호, -1 = 없음)
var home_fire: int = -1
## 무대에 들어왔나 (추적자는 늦게 들어옴). 안 들어온 적은 싸움에 없는 것으로 셈
var entered: bool = true
## 추적자가 가서 설 자리
var post: Vector2 = Vector2.ZERO
## 동료를 알아챘나 (적). 맞으면 바로 알아챔
var noticed: bool = false
## 불지기가 닿지 않는 상대를 바라만 본 초 (C-263, 넘으면 불을 두고 나옴)
var idle_for: float = 0.0

## 속삭임: 어둠으로 걸어 나오는 남은 초
var lured: float = 0.0
## 홀린 등: 속삭임에 끌려 어둠에 닿은 뒤 남은 초 (다음 낚아채기 한 번이 더 아픔)
var charmed: float = 0.0
## 빛 속에서 영주의 손을 보고 버팀: 어둠에 들어가기 전까지 빛 속 손이 잘 안 통함
var wary: bool = false
## 굳음 (목격 「!」): 남은 초 동안 못 움직이고 못 때림
var frozen: float = 0.0
## 목격자로 달아나는 중
var fleeing: bool = false
## 피의 가호: 공격 간격이 줄어든 남은 초
var haste: float = 0.0

## 동료 재주 (4-2): id ("" = 없음) · ★ 단계 (1 · 2) · 대기 남은 초 · 남은 덫 수
var talent: String = ""
var talent_star: int = 1
var talent_cd: float = 0.0
## 이 전투 (방어전은 웨이브)에서 이름을 불렀나
var called: bool = false
## 동료의 낮 (C-309): 이 전투에서 재주를 처음 쓴 뒤 대기 없이 한 번 더
var encore: bool = false
var traps_left: int = 0
## 향 피우기 대기 (엘린은 재주가 둘이라 따로)
var incense_cd: float = 0.0
## 끌어내기: 어둠으로 물러나는 남은 초 · 그동안 받는 피해 −비율
var pulling: float = 0.0
var pull_cut: float = 0.0
## 붙잡기: 쫓는 대상 (달아나는 적)
var grab_target: DarkUnit = null
## 발 묶임 (덫): 남은 초 동안 못 움직임 (공격은 함)
var rooted: float = 0.0
## 전용 아이템이 보는 표시 (C-264): 카스가 붙잡은 남은 초 · 브란이 끌어낸 적인가 (낚아채면 지워짐)
var seized: float = 0.0
var pulled: bool = false
## 도발: 이 동료를 쫓음 · 남은 초
var taunt_by: DarkUnit = null
var taunt_left: float = 0.0
## 되받아침 패시브 재사용 남은 초 · 불사 (한 번 HP 1로 버팀)를 썼나
var counter_wait: float = 0.0
var survived: bool = false
## 아이템: 다음 공격에 출혈 확정 (숫돌) · 다음 공격 피해 +% (화살촉)
var next_bleed: bool = false
var next_up: int = 0
## 화약: 다음 화약까지 남은 초
var powder_cd: float = 0.0
## 도망꾼으로 달아나는 중 (목격자가 아님: 빠져나가도 목격 의심은 안 오름)
var coward_run: bool = false

## 영주 스킬 (3-1): 표식 남은 초 · 지난 계산 때 불빛 안이었나 (어둠에 들어서는 순간 굳음) · 「돌아보지 마」로 어둠 속으로 치는 남은 초 ·
## 꼭두각시 남은 초 · 걸어갈 곳 · 다시 걸 수 있는 전투 시각
## 마지막으로 혼자 남아 달아나지 않고 영주에게 덤비는 중 (C-204 덧붙임)
var hunting: bool = false
## 남 · 북의 특별한 적 표시 (enemies.csv light_role 그대로: priest · turret · silver · shield · golem · bat · wraith · judge) ·
## 기도가 끊긴 남은 초 · 탐조등 방향 · 성광탄 대기 · 큰 기술 대기 / 모으는 남은 초
var tag: String = ""
## 영주 집 문을 부수기까지 남은 초 (-1 = 아직 안 두드림)
var door_left: float = -1.0
var pray_break: float = 0.0
var beam_angle: float = PI
var judge_cd: float = 6.0
var wind_cd: float = 8.0
var wind_left: float = 0.0
## ★3 갈래 ("a" 어둠 쪽 · "b" 불빛 쪽, 4-2) · 끌려 나오는 동안 지난 계산 때 불빛 안이었나 · 「살아 계시죠」를 썼나
var talent_branch: String = ""
var taunt_lit: bool = false
var revive_used: bool = false
## 불빛 안 낚아채기를 본 사람 적: 드러난 영주를 먼저 한 대 치고 달아남 (그때까지 true)
var strike_first: bool = false
var marked: float = 0.0
var mark_lit: bool = false
var shrouded: float = 0.0
var puppet: float = 0.0
var puppet_spot: Vector2 = Vector2.ZERO
var puppet_resist_until: float = -1.0
## 「내던지기」로 날아가는 중: 남은 길 (ZERO = 안 남) · 이번에 이미 부딪힌 적
var fly: Vector2 = Vector2.ZERO
var fly_hits: Array[DarkUnit] = []
## 「그림자 목줄」: 남은 초 · 묶인 자리
var leash: float = 0.0
var leash_spot: Vector2 = Vector2.ZERO

## 싸우지 않는 물건 (거울): 동료와 적이 노리지 않음
var scenery: bool = false
## 5성의 약속 (2막): 이 밤에 아직 쓸 수 있나 · 이 전투에서 썼나
var call_rest: float = 0.0  # ★4: 이름을 다시 부를 수 있을 때까지의 초
var vow_ready: bool = false
var vow_used: bool = false

## 화면용: 방금 맞아 번쩍이는 남은 초
var flash: float = 0.0


func _init(p_data: UnitData, p_team: BattleUnit.Team) -> void:
	super(p_data, p_team, 0)


## 싸움에 있는가: 서 있고 (쓰러짐 · 제압 · 빠져나감 아님) 무대에 들어옴
func on_stage() -> bool:
	return entered and is_active()


func is_ally() -> bool:
	return team == BattleUnit.Team.PLAYER


## 목격자가 될 수 있나 (2-6): 사람 적이고 대장 · 강한 몹 · 추적자가 아님
func can_witness() -> bool:
	return team == BattleUnit.Team.ENEMY and data.humanoid and not data.is_boss \
			and role != DarkTypes.Role.BOSS and role != DarkTypes.Role.TRACKER


## 속삭임이 통하나 (3-1): 대장 · 강한 몹 · 추적자는 안 넘어감. 달아나는 중에도 안 됨
func can_be_lured() -> bool:
	return team == BattleUnit.Team.ENEMY and not data.is_boss and not fleeing \
			and role != DarkTypes.Role.BOSS and role != DarkTypes.Role.TRACKER


## 지금 못 움직이고 못 때리나: 굳음 · 기절
func is_held() -> bool:
	return frozen > 0.0 or has_status(BattleTypes.Status.STUN)
