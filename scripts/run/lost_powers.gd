class_name LostPowers
extends RefCounted
## 「그날 밤 잃은 것」 네 칸 (일지 · BloodScene). 둘은 서약으로 그대로 돌아오고, 둘은 강적이 삼켜서 그 심장을 마시면 아는 스킬에 녹아듦 (LordTraining.hearts)

## 잃은 순서 (시작 전투의 칸 순서와 같음): [스킬, 지닌 이 — 동료 id 또는 강적의 자리]
const LOST: Array[Array] = [["dh_stroke", "h_bram"], ["dh_snuff", "h_sera"], ["dh_whisper", "s_t5"], ["dh_dread", "e_t5"]]
const GIVER_NAMES: Dictionary = {"h_bram": "하겐의 약속", "h_sera": "세라의 약속", "s_t5": "은도끼 수도사단의 심장", "e_t5": "검문소 대장의 심장"}


## [{id 스킬 그림, name, from 돌려준 이, at 지닌 이, lit 되찾았나}]. 심장으로 바뀐 칸은 바뀐 스킬의 그림 · 이름
static func lost(run: RunState) -> Array[Dictionary]:
	var known: Array = run.training.lord_known().map(func(s: SkillData) -> String: return s.id)
	var out: Array[Dictionary] = []
	for one: Array in LOST:
		var picked: String = String(run.training.hearts.get(one[1], ""))
		var row: Dictionary = {"id": one[0], "name": run.training.form(String(one[0])).display_name, "from": String(GIVER_NAMES[one[1]]), "at": one[1], "lit": known.has(one[0]) or picked != ""}
		if picked != "":
			row.name = String(run.training.pick_text("lord", picked).name)
			if picked.get_slice(":", 1) != LordTraining.SNATCH:
				row.id = picked.get_slice(":", 1)
		out.append(row)
	return out
