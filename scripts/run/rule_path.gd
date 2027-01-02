class_name RulePath
extends RefCounted
## 자애와 공포가 플레이에 주는 것 (통치 저울 +30 · −20부터, SecretLogic.scale_stage). 저울은 이미 있는 선택 (심부름 · 어젯밤 반응 · 피난민 · 빵 · 바르그 · 의사)이 움직임.
## 자애 love: 숨기는 일을 안 시켜도 하루걸러 마을이 대신 함 · 의심이 빨리 식음 · 결전 첫 · 둘째 전투에 마을 사람이 따라나섬.
## 공포 fear: 영지민이 더 오래, 더 빨리 일하고 새벽마다 피와 재료를 냄 · 적은 사람으로도 승급. 대신 겁에 질려 일을 못 하고, 밀고하고, 의심 70부터는 달아남. 적에게 직접 닿는 것은 없음.
## 깃발 rule_path = "love" | "fear" | "" (밤 지도 · 결전 · 엔딩이 읽음), rule_told:<길> 처음 들어선 새벽의 말을 함

const NEWS: Dictionary = {
	"love": "토빈이 우물가에서 말했답니다. 「영주님 흉은 우리끼리만 보는 겁니다.」 세바스: 「축하드립니다, 아가씨. 공범이 생겼습니다. 마을 하나만큼요.」 (자애: 숨기는 일을 마을이 거듦 · 의심이 빨리 식음)",
	"fear": "집집마다 문 안쪽에 마늘이 걸렸습니다. 인사는 전보다 깊어졌습니다. 세바스: 「조용하군요. 옛 성이 가장 크던 시절 같습니다.」 (공포: 더 오래, 더 빨리 일함 · 새벽마다 피 · 겁에 질려 일을 못 하는 사람과 밀고가 늘어남)",
}


## 결전을 시작할 때 한 줄: 마을에서 누가 따라나섰나
const FINALE: Dictionary = {
	"love": "등 뒤에서 냄비 부딪히는 소리가 난다. 토빈네 옆집 사람이 냄비를 쓰고 서 있다. 「기침하시는 분을 혼자 보내면 저희가 욕먹습니다.」",
	"fear": "따라나선 사람은 없다. 마을은 문을 잠그고 촛불까지 껐다. 대신 수레에 병이 가득하다. 이름표는 하나도 없다.",
}


static func of(t: TerritoryLogic) -> String:
	var stage: int = t.secret.scale_stage() if t != null else 0
	return "love" if stage >= 2 else "fear" if stage <= -2 else ""


static func word(path: String) -> String:
	return {"love": "자애", "fear": "공포"}.get(path, "보통")


## 새벽: 지금 길을 깃발로 · 처음 들어섰으면 한마디
static func dawn(t: TerritoryLogic, flags: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var path: String = of(t)
	flags[Flags.RULE_PATH] = path
	if path != "" and not flags.has(Flags.RULE_TOLD + path):
		flags[Flags.RULE_TOLD + path] = true
		out.append(String(NEWS[path]))
	if path == "fear":
		out.append_array(_collect(t))
	return out


## 자애: 안 시킨 숨기기를 마을이 대신 함 → 그 새벽의 말 ("" = 아님)
static func covers(t: TerritoryLogic, flags: Dictionary, title: String) -> String:
	if of(t) != "love" or t.day - int(flags.get("rule_cover", -9)) < 2:  # 하루걸러 한 번까지
		return ""
	flags["rule_cover"] = t.day
	return "「%s」는 마을 사람들이 밤새 해 두었습니다. 아무도 했다고 말하지 않습니다. (자애)" % title


# ── 공포: 이득도 대가도 영지민에게서 ─────────────────

## 의심이 어느 칸인가 (0 = 40 아래 · 1 = 40부터 · 2 = 70부터). 이득과 대가가 함께 커짐
static func band(t: TerritoryLogic) -> int:
	var n: int = 0
	for edge: int in t.rules.fear_band:
		n += int(t.suspicion >= edge)
	return n


## 일하는 사람마다 더 내는 효율 (생산 · 공사). 군림 칙령 둘이면 더
static func eff(t: TerritoryLogic) -> float:
	if of(t) != "fear":
		return 0.0
	return float(t.rules.fear_eff[band(t)]) * (t.rules.edict_dominion2_scale if t.edict_tag_level("dominion") >= 2 else 1.0)


## 더 겁에 질리는 사람 수
static func shut(t: TerritoryLogic) -> int:
	return int(t.rules.fear_shut[band(t)]) if of(t) == "fear" else 0


static func _shut_today(t: TerritoryLogic) -> int:
	return t.book.people.filter(func(p: Dictionary) -> bool: return t.secret.is_shut(p)).size()


static func _blood_due(t: TerritoryLogic) -> int:
	var hands: int = t.book.people.filter(func(p: Dictionary) -> bool: return not t.secret.is_shut(p)).size()
	return mini(int(t.rules.fear_blood[band(t)]), hands)


## 2단계 승급에 드는 것: 공포면 사람은 적어도 되고, 모자란 사람만큼 피를 더 냄
static func stage_cost(t: TerritoryLogic, cost: Dictionary) -> Dictionary:
	if of(t) != "fear" or not cost.has("residents") or int(cost.residents) <= t.rules.fear_stage_residents or t.stage != 1:
		return cost
	var out: Dictionary = cost.duplicate()
	out.blood = int(cost.get("blood", 0)) + t.rules.fear_stage_blood * clampi(int(cost.residents) - t.book.people.size(), 0, int(cost.residents) - t.rules.fear_stage_residents)
	out.residents = t.rules.fear_stage_residents
	return out


## 새벽마다: 거두는 피와 재료, 대신 밀고와 도주
static func _collect(t: TerritoryLogic) -> Array[String]:
	var r: TerritoryRules = t.rules
	var out: Array[String] = []
	var blood: int = _blood_due(t)
	var got: PackedStringArray = []
	if blood > 0:
		t.gain("blood", blood)
		got.append("피 +%d" % blood)
	var doors: int = _shut_today(t)
	if doors > 0:
		for key: String in r.fear_levy:
			t.gain(key, int(r.fear_levy[key]) * doors)
			got.append("%s +%d" % [Goods.title(key), int(r.fear_levy[key]) * doors])
	t.secret.add(int(r.fear_word[band(t)]), "밀고")
	out.append("공포: 문 앞마다 작은 병이 놓여 있습니다. 아무도 시키지 않았다고 합니다. (거둔 %s · 의심 +%d)" % [" · ".join(got), int(r.fear_word[band(t)])])
	if band(t) >= 2 and t.book.people.size() > 1 and t.rng.randf() < r.fear_flee:
		var p: Dictionary = t.book.people[t.rng.randi_range(0, t.book.people.size() - 1)]
		t.book.remove(p)
		t.secret.add(r.fear_flee_suspicion, "도주")
		out.append("%s 밤사이 사라졌습니다. 이불은 개어 두고 갔습니다. (영지민 −1 · 의심 +%d)" % [BattleTypes.josa(String(p.name), "이", "가"), r.fear_flee_suspicion])
	return out


## 할 일 상자의 한 줄: 지금 길이 주는 것과 드는 것 ("" = 보통)
static func line(t: TerritoryLogic) -> String:
	match of(t):
		"fear":
			var text: String = "공포: 일 +%d%% · 새벽 피 +%d · 의심 +%d" % [roundi(eff(t) * 100.0), _blood_due(t), int(t.rules.fear_word[band(t)])]
			if band(t) < t.rules.fear_band.size():  # 다음 단계: 이득과 대가가 함께 커짐
				var next: int = band(t) + 1
				text += "
의심 %d부터 일 +%d%% · 피 +%d · 의심 +%d%s" % [t.rules.fear_band[band(t)], roundi(float(t.rules.fear_eff[next]) * 100.0), t.rules.fear_blood[next], t.rules.fear_word[next], " · 도주" if next >= 2 else ""]
			return text
		"love":
			if t.secret.baron_gone:  # 2막: 결전은 끝남. 공개 뒤에는 의심도 없음
				return "자애: 이웃의 요구가 절반" + ("" if t.secret.revealed else " · 의심이 하루 %d 저절로 식음" % int(t.secret.scale_effect("sus_decay", 0)))
			return "자애: 의심이 하루 %d 저절로 식음 · 결전에 마을 사람이 따라나섬" % int(t.secret.scale_effect("sus_decay", 0))
	return ""
