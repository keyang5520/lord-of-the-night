class_name DarkUnit
extends BattleUnit
## 새 전투 「어둠 속의 손」 무대 위의 한 명 (C-186 10-1): 자리 · 걸음 · 역할 · 빛.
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

## 속삭임: 어둠으로 걸어 나오는 남은 초
var lured: float = 0.0
## 굳음 (목격 「!」): 남은 초 동안 못 움직이고 못 때림
var frozen: float = 0.0
## 목격자로 달아나는 중
var fleeing: bool = false
## 피의 가호: 공격 간격이 줄어든 남은 초
var haste: float = 0.0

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
