class_name RulePath
extends RefCounted
## 자애와 공포가 플레이에 주는 것 (통치 저울 ±30부터, SecretLogic.scale_stage). 저울은 이미 있는 선택 (심부름 · 어젯밤 반응 · 피난민 · 빵 · 바르그 · 의사)이 움직임.
## 자애 love: 숨기는 일을 안 시켜도 마을이 대신 해 줌 · 의심이 빨리 식음 (−5) · 결전 첫 · 둘째 전투에 마을 사람이 따라나섬.
## 공포 fear: 심부름마다 마을을 부려 금화와 피를 짜냄 · 의심이 덜 오름 (−30%) · 결전 첫 전투에서 적 하나가 달아남. 대신 문을 잠그는 사람이 하루 하나 더 · 밀고.
## 깃발 rule_path = "love" | "fear" | "" (밤 지도 · 결전 · 엔딩이 읽음), rule_told:<길> 처음 들어선 새벽의 말을 함

const KEY: String = "rule_path"
const NEWS: Dictionary = {
	"love": "토빈이 우물가에서 말했답니다. 「영주님 흉은 우리끼리만 보는 겁니다.」 세바스: 「축하드립니다, 아가씨. 공범이 생겼습니다. 마을 하나만큼요.」 (자애: 숨기는 일을 마을이 거듦 · 의심이 빨리 식음)",
	"fear": "집집마다 문 안쪽에 마늘이 걸렸습니다. 인사는 전보다 깊어졌습니다. 세바스: 「조용하군요. 옛 성이 가장 크던 시절 같습니다. …그 성도 안에서 열렸지요.」 (공포: 심부름마다 금화 · 피 · 문을 잠그는 사람이 늘어남)",
}


## 결전을 시작할 때 한 줄: 누가 따라나섰나 / 누가 먼저 달아났나
const FINALE: Dictionary = {
	"love": "등 뒤에서 냄비 부딪히는 소리가 난다. 토빈네 옆집 사람이 냄비를 쓰고 서 있다. 「기침하시는 분을 혼자 보내면 저희가 욕먹습니다.」",
	"fear": "성벽 위 한 자리가 비어 있다. 창만 세워져 있고 신발이 가지런하다. 미라벨의 이야기가 미라벨보다 먼저 도착했다.",
}


static func of(t: TerritoryLogic) -> String:
	var stage: int = t.secret.scale_stage() if t != null else 0
	return "love" if stage >= 2 else "fear" if stage <= -2 else ""


static func word(path: String) -> String:
	return {"love": "자애", "fear": "공포"}.get(path, "보통")


## 새벽: 지금 길을 깃발로 · 처음 들어섰으면 한마디
static func dawn(run: RunState) -> Array[String]:
	var out: Array[String] = []
	var path: String = of(run.territory)
	run.field_flags[KEY] = path
	if path != "" and not run.field_flags.has("rule_told:" + path):
		run.field_flags["rule_told:" + path] = true
		out.append(String(NEWS[path]))
	return out


## 자애: 안 시킨 숨기기를 마을이 대신 함 → 그 새벽의 말 ("" = 아님)
static func covers(run: RunState, title: String) -> String:
	return "「%s」는 마을 사람들이 밤새 해 두었습니다. 아무도 했다고 말하지 않습니다. (자애)" % title if of(run.territory) == "love" else ""


## 공포: 심부름에 마을을 부림 → 얻은 것의 말 ("" = 아님)
static func squeeze(run: RunState) -> String:
	if of(run.territory) != "fear":
		return ""
	var r: TerritoryRules = run.territory.rules
	run.territory.gain("gold", r.fear_errand_gold)
	run.territory.gain("blood", r.fear_errand_blood)
	return "세바스: 「손이 모자라 몇 집을 두드렸습니다. 두 번 두드린 집은 없었습니다.」 (공포: 금화 +%d · 피 +%d)" % [r.fear_errand_gold, r.fear_errand_blood]
