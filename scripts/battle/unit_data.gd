class_name UnitData
extends Resource
## 유닛(영주·동료·적)의 기본 수치.
## data/units, data/enemies의 .tres는 tools/csv_to_tres.gd가 docs/data/*.csv에서 만든다.

@export var id: String = ""
@export var display_name: String = ""
@export var color: Color = Color.GRAY
@export var max_hp: int = 10
@export var attack: int = 1
@export var defense: int = 0
## 직업 id (companions.csv의 job: warrior, archer …). 영주·적은 빈 값
@export var job: String = ""
## 6초마다 잃는 최대 HP % (은 무기를 쥔 영주, equipment.md 5장)
@export var self_damage_pct: int = 0
## 장신구 효과 id (equipment.csv의 option): holy_damage_cut_20 …
@export var gear_options: PackedStringArray = []
## 감독 ★1~5 (companions.csv star, C-099: 맞는 건물 · 다른 건물 보너스). 영주·적은 0
@export var star: int = 0
## 시작 충성도 0~100 (companions.csv, companion-roster.md 5-1: 시작 50 · 구출 60 · 방문 50)
@export var start_loyalty: int = 50
## 충성 성향 (companion-roster.md 5장): fear 두려움 · loyal 의리 · ambition 야심 · faith 신앙 · contract 계약. 혈족 반응에 씀
@export var loyalty_type: String = ""
## 레벨 (at_level()로 만든 사본만 2 이상)
@export var level: int = 1
## 레벨당 성장 (progression.md 3장, 방어력은 battle.md 2장). 방어력은 소수 누적 후 버림 (1/3 → 3레벨마다 +1)
@export var hp_per_level: int = 0
@export var atk_per_level: int = 0
@export var def_per_level: float = 0.0
## 박자 (초, C-051): 행동 하나 뒤 다음 행동까지. 아군 2 · 일반 적 3 · 보스 1.5~2
@export var beat: float = 2.0
## 영주: 혈통 규칙(갈증·처치 회복)을 받고, 쓰러지면 게임 오버
@export var is_lord: bool = false
## 보스: 매혹이 안 통한다. 기절 대신 다음 행동 +2초, 예고는 끊기지 않음
@export var is_boss: bool = false
## 인간형: HP가 낮으면 제압할 수 있다
@export var humanoid: bool = false
@export var basic_attack: SkillData
@export var skills: Array[SkillData] = []
## 레벨업 스킬 후보 id (skill-cards.md 4장): 동료는 3 · 6 · 9레벨, 영주는 매 레벨 2개 중 1개
@export var levelup_skills: PackedStringArray = []
@export var weaknesses: Array[BattleTypes.Element] = []

## 패시브 스킬 (kind=passive, 발동 조건이 맞으면 자동)
@export var passives: Array[SkillData] = []

@export_group("새 전투 「어둠 속의 손」 (C-203)")
## 걸음 속도 (초당, 무대 단위) · 사거리. 0이면 DarkRules의 기본값 (근접 · 원거리)
@export var speed: float = 0.0
@export var attack_range: float = 0.0
## 적의 빛 역할 (enemies.csv light_role): "" = 싸움꾼 · torch 빛잡이 · keeper 불지기 · boss 대장 · tracker 추적자
@export var light_role: String = ""
## 빛잡이가 든 빛의 반지름 (0이면 DarkRules.torch_radius)
@export var light_radius: float = 0.0
## 강한 몹의 고유 장치 (enemies.csv gimmick, C-260): bell · coins · gate_lamp · prayer · shell · moonbeam · bones · shield_wall ("" = 없음)
@export var gimmick: String = ""
## 적의 고유 기술 (FoeArts.ARTS의 id, "" = 없음)
@export var art: String = ""
## 동료 재주 id (trap · pull · torch_shot · grab · aid). 런이 사냥꾼 유닛을 만들 때 넣음. 비면 직업으로 (DarkRules.role_by_job)
@export var talent: String = ""
## ★3 사연에서 고른 재주의 갈래 ("a" · "b", C-203 4-2. 그 전엔 "")
@export var talent_branch: String = ""

@export_group("적 전용")
@export var ai: BattleTypes.Ai = BattleTypes.Ai.RANDOM
@export var tier: BattleTypes.Tier = BattleTypes.Tier.NORMAL
## 세력 id (beast, bandit, church …). 패시브 party_has가 쓴다
@export var faction: String = ""
@export var region: String = ""
## 피의 도감 (C-126): 쪽 (beast · bandit · church · dwarf · crusade, "" = 도감에 없음) · 기억 카드 스킬 id ("" = 카드 아직 · "none" = 피가 없어 기억 없음)
@export var book: String = ""
@export var memory_skill: String = ""
## HP가 이 % 이하가 되면 phase_skills·phase_passives가 더해진다 (0이면 페이즈 없음)
@export var phase_hp_pct: int = 0
@export var phase_skills: Array[SkillData] = []
@export var phase_passives: Array[SkillData] = []
## 쓰러뜨리거나 제압하면 얻는 피 (영지 자원, 영주 집으로)
@export var reward_blood: int = 0
## 금화 (인간형만, enemies.md 2-3)
@export var reward_gold: int = 0
## 경험치 (progression.md 1장)
@export var reward_exp: int = 0
@export var reward_items: PackedStringArray = []


## 이 레벨의 사본: 능력치 성장 + 고비 레벨에 도달한 고유 스킬은 강화판으로 (progression.md 4장)
func at_level(new_level: int) -> UnitData:
	var copy: UnitData = duplicate()
	var gained: int = maxi(new_level, 1) - 1
	copy.level = maxi(new_level, 1)
	copy.max_hp = max_hp + hp_per_level * gained
	copy.attack = attack + atk_per_level * gained
	copy.defense = defense + floori(def_per_level * gained + 0.0001)
	var list: Array[SkillData] = []
	for skill in skills:
		list.append(skill.upgraded_for(copy.level))
	copy.skills = list
	return copy
