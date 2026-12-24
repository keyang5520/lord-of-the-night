class_name OathTrial
extends RefCounted
## 새 이야기 시험판 (C-228): 새 런을 「1일 낮을 끝내고 막 출발한」 상태로 맞춤. 시작 화면의 「새 이야기 · 1일 밤」이 씀.
## 나중에 새 이야기를 1일 낮부터 이어 붙이면 이 파일은 지움


static func to_first_night(run: RunState) -> void:
	run.oath_story = true
	for s: Dictionary in OpeningQuest.steps():  # 1장 (낮)만 끝낸 것으로. 보상은 안 줌 (밤에는 안 씀)
		if int(s.chapter) == 1:
			run.opening.done.append(String(s.id))
	run.opening.chapter_shown = 1
	run.territory.guide_on = true  # [안내 받기]를 고른 것으로: 장 제목 · 단계마다 세바스 한 줄
	run.field_flags[TestPreset.NO_CUTSCENES] = true
	run.leave_territory()


## 시험판 끝에 보여 줄 줄 (2일 새벽 두 줄 + 어디까지 했나)
static func end_lines(run: RunState) -> PackedStringArray:
	if run.opening.is_done("p_howl"):
		return PackedStringArray(["토빈: 「활 든 양반이 밤새 문밖에 서 있었어요. 들어오래도 숲만 보던데요.」", "세바스: 「지하에 등이 하나 켜졌더군요, 아가씨. 오래 꺼져 있던 것인데요.」"])
	if run.opening.is_done("p_rescue"):
		return PackedStringArray(["세바스: 「불가에 늑대가 남았습니다. 다음 밤에 마저 하시지요.」"])
	return PackedStringArray(["세바스: 「숲에서 사람 비명이 들렸는데, 그냥 오셨군요.」"])
