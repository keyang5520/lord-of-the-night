extends SceneTree
## 화면 없이 영지 로직만 확인하는 테스트 (territory.md, buildings.md 7장, resources.md).
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_territory_logic.gd

var _failures: int = 0
var _rules_keep: TerritoryRules  # 캐시가 풀리면 load가 새로 읽어 start_builder가 다시 켜짐 → 붙잡아 둠


func _init() -> void:
	DarkBattleLogic.kinds_override = PackedStringArray()  # 이 파일의 성장 검사 (방향 고르기 · 옛 영주 카드 · 상한 8)는 옛 규칙 기준. 새 규칙은 test_dark_lord_skills (C-203 단계 3)
	NightMapLogic.abilities_override = true  # 박쥐 둥지 등 지도 능력에 걸린 검사는 스위치를 켠 채 (C-205. 꺼진 것은 test_night_map_logic)
	RunState.hunt_on = true  # C-037: 사냥 규칙까지 확인 (꺼 둔 상태는 _test_hunt_off)
	_rules_keep = load("res://data/territory/rules.tres")
	_rules_keep.start_builder = false  # 첫 건축공 (C-063)은 _test_start_builder에서만 (옛 테스트는 영지민 0명에서 시작)
	_run("C-037: 밤 사냥 꺼 둠", _test_hunt_off)
	_run("C-039: 근무 시간", _test_work_hours)
	_run("버그: 근무 끝이 18:00 (12시간)이면 퇴근을 안 함", _test_work_end_dusk)
	_run("C-116: 식사 기준 (영주 지침) · 즉시 취침 · 칸 빼기", _test_meal_line_sleep_now)
	_run("C-307: 근무 중 식사 · 음식 경고 두 가지 · 목표 단추", _test_c307_food)
	_run("C-307: 설계도 목록 · 받은 알림 · 피의 분수 · 승급 피", _test_c307_blueprint)
	_run("C-307: 찾아온 관리인 카드 = 실제로 오는 관리인", _test_c307_supervisor)
	_run("C-040: 도로", _test_roads)
	_run("C-044: 복지 · 장식 · 기념물", _test_welfare)
	_run("C-069: 치료소 사혈 치료 · 빈혈 치료", _test_clinic)
	_run("영지민 혼잣말 말풍선", _test_chatter)
	_run("C-034 · C-068: 빈 시간 채우기 (광장 축제 · 고백 → 같은 방 바람 · 눈빛 · 서재)", _test_life)
	_run("본 분지·시작 상태", _test_start)
	_run("C-148: 재료를 따라 건물이 열림 (열림 사슬 · 옛 저장 · 서장 안전장치)", _test_unlock_chain)
	_run("C-154: 지하 연구실 (시작 조건 · 재료 · 시간 · 밤 한꺼번에 · 열림 · 모이는 칸 · 벽 · 효과 · 저장 · 옛 저장)", _test_research)
	_run("C-191: 낚시터 7×7 · 일 배정 걷기 · 모든 건물 3레벨 · 창고 연구", _test_levels_all)
	_run("C-188: 집 4종 × 3단계 (연구로 순서대로 · 기분 · 유지비 · 자는 사람 · 옛 저장 · 연구실 2일)", _test_home_tiers)
	_run("1일: 움막 완공 → 떠돌이 받기 = 빈 침대에 바로 (「집 없이」만 노숙)", _test_wanderers_home)
	_run("개간", _test_clear)
	_run("C-153: 치우기는 건축공이 시간을 들여 · 공사 줄 하나 · 미리 앉히기 · 밤 근무", _test_clear_jobs)
	_run("C-302: 낮 건축공은 새벽 02:00까지 이어서 지음", _test_late_build)
	_run("건설·일꾼·완공", _test_build)
	_run("생산: 징세소·사냥막·병원", _test_production)
	_run("동료 배치·효율", _test_efficiency)
	_run("음식·행복·주민", _test_food_and_people)
	_run("C-024: 식당과 조리 · 날것 · 배탈 · 상함 · 식재창고", _test_kitchen)
	_run("C-027: 1일 첫 텃밭 4시간 · 지붕 · 늦은 지원자 · 처음 빈 땅", _test_first_minutes)
	_run("C-032: 와인 9병 · 영주 굶주림 단계 · 참지 못한 밤", _test_lord_hunger)
	_run("C-033: 면접 인원 (기본 · 빈 침대 · 포만)", _test_gate_count)
	_run("교수대·식당 범위", _test_ranges)
	_run("피로", _test_fatigue)
	_run("저장", _test_save)
	_run("런 연결: 밤 전리품 → 영지, 피로, 리라·핀치", _test_run_link)
	_run("업그레이드·생산 증가", _test_upgrade)
	_run("C-054: 영지민 성장 · 장인 · 명품 · 설계도", _test_artisans)
	_run("밤 보너스 → 전투·런", _test_night_bonuses)
	_run("장비: 장착·능력치", _test_gear_equip)
	_run("장비: 대장간 제작·강화·속성", _test_gear_smithy)
	_run("C-056: 동료 방향 · 완성 보너스 · 특기 · 영주 카드 다듬기 · 장신구", _test_growth_paths)
	_run("폐허: 잔해 뒤지기 → 치움 · 우물 (C-038)", _test_ruins)
	_run("할 일 목록 없앰 · 처음 3일 잠금", _test_todos)
	_run("하루 흐름: 새벽 소식·쉬기", _test_day_flow)
	_run("영지민: 한 명씩·기분 이유·평균·일자리·떠남", _test_residents)
	_run("벌목장: 1단계 · 영지민 일손이 있어야 돌아감", _test_lumber_yard)
	_run("건설 시간: 10초 · 붙는 사람 수 (C-020 ③-2)", _test_build_time)
	_run("아이 없음: ♥ 짝은 남음 · 옛 저장 아이 → 어른 (C-062)", _test_children)
	_run("♥ 관계: 서로 좋아함 · 연인 · 부부 (C-256)", _test_bonds)
	_run("새 건물: 텃밭 · 낚시터 · 과일 덤불 (C-020 ⑦)", _test_new_food)
	_run("영지민 낮·밤 근무·수면", _test_shifts)
	_run("영지민: 사혈 정책·빼기·우선", _test_donation)
	_run("지하 감옥: 포로·심문·처형·탈옥", _test_prison)
	_run("알현: 청원·답", _test_audience)
	_run("상점 (C-086): 상인 방문 · 사기 · 팔기 · 장날", _test_market)
	_run("모험가 (C-099): 길드 칸 · 집 · 낮 일 · 부상 · 대련장", _test_hunters)
	_run("C-168: 밤 파티 고르기 (party_pick) · 저절로 넣기 · 옛 저장", _test_party_pick)
	_run("★1~3 얻는 곳 (C-099 3장): 면접 모험가 지원자 · 길 잃은 사람 · 설득 · 찾아온 사람", _test_star_sources)
	_run("영입 쪽지 (C-123): 단계 · 손님방 · 쉬운 길 / 어려운 길 특성 · ★4 자리 전투 · 아침 합류 · ★4 1~2명", _test_rescues)
	_run("어둠의 상인 (C-099 9장): 8일부터 · 칸 새로 · 노예 · 사람 · 의심 +3", _test_dark_merchant)
	_run("모험가는 밤에 구해서만 (C-277): 어둠의 상인 · 게시판은 관리인만", _test_no_hunter_sources)
	_run("★5 (C-099 6 · 7장 · C-123): 그 건물만 · ★5 효과 · 명인 계약서 (문지기 뒤) · 전설 모험가", _test_star5)
	_run("의뢰 게시판 (C-114): 쪽지 · 받기 · 넘기기 · 자동 완료 · 포기 · 지킬 조건 · 기한 없음", _test_quest_board)
	#_run("피의 서약: 구울·혈족", _test_oath)  # C-022: 구울 · 혈족 · 피의 서약 꺼 둠
	_run("뱀파이어 식사 · 포로 잡기 (런)", _test_meal_and_capture)
	_run("낮 시계: 한 시간마다 생산·공사·수면 (R-09)", _test_hours)
	_run("C-005: 집 직접 배정 · 기분 미리보기", _test_home_pref)
	_run("C-287: 사는 사람 바꾸기 (맞바꿈 · 노숙 · 모험가 · ♥)", _test_swap_home)
	_run("C-006: 경고 묶음 · 일 현황", _test_goal_hint)
	_run("C-006: 일손·일꾼 [−][+] · 산출 예상", _test_job_buttons)
	_run("C-020: 1~3일 할 일을 모두 끝낼 수 있음", _test_early_days)
	_run("C-059: 생산 바로 자원 · 상한 멈춤 · 넘침 · 저장 · 옛 저장", _test_logistics)
	_run("C-059: 건축공 동시 공사 (현장 하나에 한 명)", _test_hauling_hands)
	_run("C-100: 건축공이 현장으로 바로 출발 (쉬다가 · 돌아가던 길 · 예비 현장)", _test_builder_react)
	_run("C-059: 광산 → 제련소", _test_mine)
	_run("C-077: 가공 건물은 정한 수만큼만", _test_craft_count)
	_run("C-303: 판자 · 벽돌은 늘 30개까지 채움", _test_keep_filled)
	_run("C-305: 숨긴 건물 · 옛 저장은 거두고 재료 전부", _test_hidden_buildings)
	_run("C-112 ②: 마법 재료 · 연마소 · 연금 공방 · 건물 재료", _test_magic_materials)
	_run("C-078: 집이 완공되면 알아서 들어가 살기", _test_auto_move_in)
	_run("C-079: 자원 바 묶음 칸 · 숨김 · 오늘 + / −", _test_resource_bar_groups)
	_run("C-081: 예비 현장 (모자라도 놓고 들어오는 대로 묶임)", _test_blueprint)
	_run("C-083: 도로 종류 (흙 · 나무 · 돌)", _test_road_kinds)
	_run("C-052: 감독 칸 · 특수 효과", _test_supervise)
	_run("C-010: 256×256 한 장 · 구역 · 옛 저장", _test_big_map)
	#_run("C-011: 뱀파이어 건물 · 유지비 · 이름 바꾸기", _test_vampire_buildings)  # C-022: 뱀파이어 건물 없앰
	#_run("C-011: 관 안치소 · 준비물 · 박쥐 정찰 (런)", _test_vampire_run)  # C-022
	_run("C-012: 영지민 걷기 보간 (칸 사이를 같은 속도로)", _test_smooth_agents)
	#_run("C-014: 피의 목욕탕 · 혈족 기분", _test_blood_bath)  # C-022
	_run("C-015: 배고픔 표정", _test_hunger_faces)
	_run("C-020 ⑥: 갈림길 면접 (지원자 수 · 일 · 집 · ♥ · 수상한 지원자 · 동료 · 저장)", _test_gate)
	_run("C-020 ⑧: 의심 (하루 · 우물 · 사건 · 공공연한 비밀)", _test_suspicion)
	_run("C-157: 통치 저울 (7단계 경계 · 하루 이동 · 움직이는 것 · 엄격 · 성녀 영주 · 옛 저장)", _test_rule_scale)
	_run("C-158: 영지민 태도 7종 (경계 · 특성 4 · 효과 · 떠날 마음 예고 · 머리 위 아이콘 · 막대 단계)", _test_attitude)
	_run("C-159: 저울 사건 6개 (조건 · 1~3일 막힘 · 5일 간격 · 선택 효과 · 감싸 주기 · 저장)", _test_scale_events)
	_run("C-161: 의심 10구간 (기분 · 효율 · 떠남 · 지원자 · 저울 맞물림 · 새벽 한 줄 · 보고서 · 최후통첩 · 늑대 · 수배서)", _test_suspicion_bands)
	_run("C-161: 의심 10구간 · 이웃 영지 (밤 지도 · 공물 · 남 분노 · ⚑ · 늑대 지원)", _test_suspicion_bands_realms)
	_run("C-160: 저울과 게임 연결 (늦은 근무 · 자발적 일손 · 공사 거들기 · 저장)", _test_scale_links)
	_run("C-186: 금화 장부 (세율 · 급료 · 유지비 · 외상 → 태업 · 피의 압박 · 저장)", _test_wages)
	_run("C-317: ★마다 다른 품삯 (받는 사람 · 시작 날 · 빚 · 줄인다 · 옛 저장)", _test_star_wages)
	_run("C-186: 고용 (숙련 지원자 · 구인 공고 · 떠나보내기) · 빵 팔기", _test_hiring)
	_run("C-241: 면접으로 받은 사람은 노는 영지민 (일 자동 배정 없음)", _test_gate_no_job)
	_run("C-242: 이어하기 = 끝낸 자리 그대로 (사람 자리 · 하던 일 저장)", _test_resume_spots)
	_run("C-187: 상인 시세 (3일 · 찾는 것 · 장날 · 많이 팖) · 납품 계약 · 단골 · 저장", _test_shop_prices)
	_run("C-162: 의심 구간 사건 (1~3일 막힘 · 구간 밖 · 자리 나눔 · 선택 효과 · 밀정 · 유인 · 탈출 행렬 → 야반도주 · 저장)", _test_band_events)
	_run("C-162: 의심 구간 사건 · 밤 (은 십자가 길 막힘 · 유인 핀 · 순례자 늦게 · 분노)", _test_band_events_night)
	_run("C-030 · C-087: 7일 감찰 (장부 · 마을 · 밤 · 등급 · 취향, 예비 점검 없음)", _test_inspection)
	_run("C-136 감찰 이야기: 호칭 · 남작의 사자 · 에버른 가 공부 · 신분 확인 · 붉은달 성 질문", _test_inspection_story)
	_run("C-137 감찰 선택: 피난민 행렬 · 수색 명단 숨기기 · 진단서 · 남작의 덫", _test_inspection_choices)
	_run("C-138 영지를 키울 이유: 우물 옆 기침 · 큰길 봉쇄 · 유품 · 방어 권유", _test_territory_reasons)
	_run("C-140 창고 창: 버리기 (넘친 물건 창과 같은 함수)", _test_storage_drop)
	_run("C-197: 일 없는 영지민의 산책", _test_stroll)
	_run("C-230: 이름 있는 동료 도트 · 낮의 영지 돌아다니기", _test_town_hunters)
	_run("C-294: 대련장에서 대련하는 모습", _test_sparring)
	_run("C-232: 동료 카드 초상 · 특성 하나는 가운데", _test_companion_portraits)
	_run("C-233: 데이터는 한 번만 읽기 (도감 적 목록)", _test_kept_data)
	_run("C-234: 나무 · 돌은 하나씩 치우기", _test_clear_one_thing)
	_run("C-213: 손님 자리 (식당 · 선술집 · 치료소 · 병원) · 줄 서기", _test_guest_seats)
	_run("C-139 서장 메인 퀘스트: 25단계 · 브람 손님방 → 숙소 · 보상 · 저장", _test_opening_quest)
	_run("C-020 ⑪: 피로 · 식사 · 주인 없음 · 출산 (하루 흐름)", _test_first_day_needs)
	_run("C-050: 피 경제 · 영주 각성 · 의심 100 · 교단의 진격", _test_c050)
	_run("C-055: 칙령 효과 · 태그 보너스", _test_edict_effects)
	_run("C-297: 전투 칸 · 영지 칸 효과 · 채운 효과", _test_edict_sides)
	_run("C-297: 모든 칙령이 수치를 바꿈", _test_every_edict)
	_run("C-052: 도로 위 걷기 ×1.5", _test_road_speed)
	_run("C-131: 도로 없이도 건설", _test_build_without_roads)
	_run("C-057: 의심 단계 · 내리기 · 통치", _test_suspicion_rule)
	_run("성벽 지도: 영주 집 가운데 · 시작 건물 3칸 띄움 (2026-12-12)", _test_walled_start)
	_run("C-063 · C-076: 새 게임 = 건축소 + 건축소 앞 토빈 · 1일 떠돌이 오는 때", _test_start_builder)
	_run("C-307: 영지민 숫자 나이 (그림 범위 · 정해진 네 사람 · 옛 저장)", _test_resident_years)
	_run("C-065: 칸 「+」 목록 · 능률순 · 옮기기 · 감독 목록", _test_pick_list)
	_run("C-067: 식량 = 음식 + 과일 (채집꾼 오두막)", _test_edible)
	_run("C-072: 건물 이동 (무료 · 바로 · 배치 그대로)", _test_move)
	_run("C-244: 건물을 옮겨도 사람은 있던 자리에, 시간이 흐르면 걸어감", _test_move_people_stay)
	# C-019: 낮 영주 걷기 · 햇빛 · 장막탑 · 영지 사건 전투 · 마녀의 집 꺼 둠 → 테스트도 꺼 둠 (다시 켤 때 주석 해제)
	#_run("C-017: 영주 걷기 · 낮 햇빛 · 검은 장막탑", _test_lord_sun)
	#_run("C-017: 영지 사건 전투 4종", _test_territory_battles)
	#_run("C-017: 영지 전투 파티 · 결과 (런)", _test_territory_battle_run)
	#_run("C-018: 보라 늪 · 마녀의 집 (영지)", _test_witch_swamp)
	#_run("C-018: 마녀 상점 · 의뢰는 하루 단위 (런)", _test_witch_day)
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)


func _run(test_name: String, test: Callable) -> void:
	print("[%s]" % test_name)
	test.call()


## 지금 통치 저울 단계에서 의심 n이 오르면 실제로 오르는 양 (C-157: 보통 −10% · 공포의 길 −30% …)
func _up(t: TerritoryLogic, n: int) -> int:
	var gain: float = float(t.secret.scale_effect("sus_gain", 0.0))
	return maxi(roundi(n * (1.0 + gain)), 1) if gain != 0.0 else n


func _check(cond: bool, label: String) -> void:
	if cond:
		print("  ok   ", label)
	else:
		_failures += 1
		print("  FAIL ", label)


## C-307: 징세소 · 병원 · 대장간 · 건축소 사람도 배고프면 먹으러 감 · 재료가 없는지 만들 사람이 없는지 나눠 말함 · 목표 1일치 / 2일치 / 최대
func _test_c307_food() -> void:
	for id: String in ["tax_office", "hospital", "smithy", "carpenter"]:
		var t := _flat()
		t.rules.migrate_per_day = 0
		t.food = 999
		var p: Dictionary = t.book.people[0]
		p.satiety = 100
		var b: Dictionary = _put_building(t, id, Vector2i(28, 4))
		t.book.set_job(p, "gather" if id != "carpenter" else "build", b.uid)
		var key: String = "p:%d" % int(p.id)
		for i in 40:
			t.logistics.tick()
		var seated: bool = t.logistics.agents.has(key) and String(t.logistics.agents[key].kind) == "seat"
		p.satiety = 20
		var ate: bool = false
		for i in 240:
			t.logistics.tick()
			ate = ate or (t.logistics.agents.has(key) and String(t.logistics.agents[key].task.get("type", "")) == "eat")
			if ate and int(p.satiety) > 20:
				break
		_check(seated and ate and int(p.satiety) > 20, "%s 근무 중에도 먹으러 감 (포만감 20 → %d)" % [b.id, int(p.satiety)])
	# 음식 경고
	var w := _flat()
	w.food = 999
	_check(w.kitchen.shortage() == "" and w.food_short_text() == "", "음식 넉넉 → 경고 없음")
	w.food = 0
	for res: String in Kitchen.INGREDIENTS:
		w.logistics.stock_of[res] = 0
	_check(w.kitchen.shortage() == "food" and w.food_short_text().begins_with("식량이 모자랍니다"), "재료도 없음 → 「식량이 모자랍니다」")
	w.logistics.stock_of["grain"] = 200
	_check(w.kitchen.makeable() > 0 and w.kitchen.shortage() == "cook" and w.food_short_text().begins_with("식당이 모자랍니다"), "재료는 있고 식당이 없음 → 「식당이 모자랍니다」 (%d인분)" % w.kitchen.makeable())
	var hall: Dictionary = _put_building(w, "canteen", Vector2i(28, 4))
	_check(w.food_short_text().begins_with("요리사가 모자랍니다"), "식당은 있고 만든 음식 0 → 「요리사가 모자랍니다」")
	# 목표 단추
	var k: Kitchen = w.kitchen
	w.book.add_new(20, "migrant")
	var day: int = ceili(w.book.people.size() * w.rules.dish_day_per_person)
	_check(k.target_mode(hall) == "day1" and k.target(hall) == mini(maxi(day, w.rules.dish_target_min), k.cap(hall)), "처음 목표 1일치 = 사람 %d × 2 (%d)" % [w.book.people.size(), k.target(hall)])
	var was: int = k.target(hall)
	w.book.add_new(4, "migrant")
	_check(k.target(hall) == mini(was + 8, k.cap(hall)), "사람이 늘면 목표도 따라 오름 (%d → %d)" % [was, k.target(hall)])
	k.set_target_mode(hall, "max")
	_check(k.target(hall) == k.cap(hall), "최대 = 보관 상한 (%d)" % k.cap(hall))
	var copy := TerritoryLogic.from_dict(w.map, w.rules, JSON.parse_string(JSON.stringify(w.to_dict())))
	_check(copy.kitchen.target_mode(copy.by_uid(int(hall.uid))) == "max", "목표 단추 저장")
	k.set_target(hall, 25)
	_check(k.target(hall) == 25 and k.target_mode(hall) == "", "숫자를 직접 정하면 그 숫자 그대로")


func _test_c307_blueprint() -> void:
	var t := _flat()
	t.stage = 1
	var all: Array[String] = t.blueprint_options()
	_check(all.size() > 0 and not all.has("portal") and not all.has("lord_hall") and not all.has("blast_furnace") and not all.any(func(id: String) -> bool: return TerritoryLogic.build_hidden(id)), "1단계 설계도: 지금 지을 수 있는 것만 (%s)" % [all])
	_put_building(t, "smelter", Vector2i(28, 4))
	_check(t.blueprint_options().has("blast_furnace"), "제련소가 있으면 용광로 설계도도 나옴")
	var got: String = all[0]
	_check(t.grant_blueprint(t.rng, got) != "" and t.blueprints.has(got) and not t.blueprint_options().has(got), "받은 설계도는 다시 안 나옴 (%s)" % got)
	_check(t.unlocks.announce.any(func(a: Dictionary) -> bool: return String(a.key) == BuildUnlocks.BLUEPRINT_KEY + got), "받으면 영지에서 알림 카드가 뜸")
	# 피의 분수
	var kept: Dictionary = t.to_dict()
	var after: Array[int] = []
	for fountain: bool in [false, true]:
		var d := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(kept)))
		d.blood = 20
		if fountain:
			_put_building(d, "donor_fountain", Vector2i(4, 4))
		d.advance_day()
		after.append(d.blood)
	_check(after[1] - after[0] == t.rules.fountain_blood, "피의 분수: 새벽마다 피 +%d (없으면 %d · 있으면 %d)" % [t.rules.fountain_blood, after[0], after[1]])
	# 승급 피는 그 단계의 피 상한보다 적게
	var u := _flat()
	_real_cellar(u)
	_check(int(u.rules.stage_up[0].blood) < u.blood_cap(), "2단계 승급 피 (%d)가 피 상한 (%d)보다 적음" % [int(u.rules.stage_up[0].blood), u.blood_cap()])


func _test_c307_supervisor() -> void:
	var run := _field_run()
	var same: bool = true
	for i in 10:
		var card: String = run._visitor_supervisor(2)
		var who: Dictionary = run._visitor_sup_info(card)
		var info: Dictionary = run.spoil_info(card)
		same = same and String(info.name).contains(String(who.name)) and String(info.text).contains(TerritoryLogic.building_data(String(who.fit)).display_name)
		run.edict_offer = PackedStringArray([card])
		var had: Array = run.territory.companions.keys()
		same = same and run.pick_spoil(card)
		var come: Array = run.territory.companions.keys().filter(func(cid: String) -> bool: return not had.has(cid))
		same = same and come.size() == 1 and String(run.territory.companions[come[0]].get("name", "")) == String(who.name) and (run.territory.companions[come[0]].fit as Array) == [String(who.fit)]
		if i == 0:
			print("    카드: ", info)
	_check(same, "카드의 이름 · 맞는 건물 그대로 성에 옴 (10번)")


## 숲·바위 없는 빈 분지 (가운데 성)
func _flat() -> TerritoryLogic:
	var m := TerritoryMapData.new()
	var rows: PackedStringArray = []
	for y in 40:  # C-178: 칸 2배 (옛 20 × 20, 성 4 × 4)
		var row: String = ""
		for x in 40:
			row += "C" if x >= 16 and x < 24 and y >= 16 and y < 24 else "."
		rows.append(row)
	m.rows = rows
	var rules: TerritoryRules = _rules2()
	# 상한과 상관없는 테스트가 상한(C-059)에 걸리지 않게 영주 집 기본 상한을 크게. 상한 테스트는 _real_cellar()로 되돌림
	rules.start_village = []  # 시작 마을(C-021)은 _test_start에서만
	rules.cellar_storage = {"wood": 99999, "stone": 99999, "ore": 99999, "steel": 99999, "plank": 99999, "brick": 99999, "grain": 99999, "fish": 99999, "meat": 99999, "fruit": 99999, "flour": 99999, "smoked": 99999}
	var t := _open(TerritoryLogic.new(m, rules))
	t.rng.seed = 1
	t.plank = 200  # 4일부터 여는 건물은 판자 · 벽돌 (C-021)
	t.brick = 200
	_shop(t)
	return t


## 건축소 (C-059: 없으면 다른 건물을 못 지음). 오른쪽 아래 구석, 다 지은 채
func _shop(t: TerritoryLogic, pos: Vector2i = Vector2i(36, 36)) -> Dictionary:
	var shop: Dictionary = {"uid": t.next_uid, "id": "carpenter", "pos": pos, "days_left": 0, "assigned": "", "level": 1, "upgrading": false,
		"build_min": 0.0, "work_min": 0.0, "cost": {}, "start": true}
	t.next_uid += 1
	t.buildings.append(shop)
	t.logistics.dirty = true
	t.book.assign_jobs()
	return shop


## 상한 테스트용: 영주 집 기본 상한을 게임 값으로 (C-059 1장)
func _real_cellar(t: TerritoryLogic) -> void:
	t.rules.cellar_storage = TerritoryRules.new().cellar_storage.duplicate()


## 공사를 건너뜀 (C-059: 비용은 주문 때 이미 냄): build = true면 모든 현장 공사를 바로 끝냄
func _deliver(t: TerritoryLogic, build: bool = true) -> void:
	if build:
		for b in t.buildings.duplicate():
			if t.is_build_site(b):
				t.add_build_work(b, t.build_minutes(b))


## 낮을 h시간 돌림 (영지민이 걷고 캐고 나름)
func _test_move() -> void:
	var t := _flat()
	_rich(t)
	var rows: PackedStringArray = t.map.rows
	rows[15] = "F" + rows[15].substr(1)  # (0,15) 나무 칸
	t.map.rows = rows
	t.logistics.dirty = true
	t.place("house", Vector2i(0, 0))
	var house: Dictionary = t.buildings[-1]
	t.place("forager_hut", Vector2i(8, 0))
	var lodge: Dictionary = t.buildings[-1]
	_hours(t, 6)
	_check(house.days_left == 0 and lodge.days_left == 0, "오두막 · 채집꾼 오두막 완공")
	var p: Dictionary = t.book.people[0]
	t.book.set_home(p, int(house.uid))
	var seated: bool = t.book.seat(p, int(lodge.uid))
	var hs: Vector2i = TerritoryLogic.building_data(house.id).size
	_check(t.move_block_reason(int(house.uid), Vector2i(16, 16)) == "다른 건물과 겹쳐요", "영주 집 위 = 겹침")
	_check(t.move_block_reason(int(house.uid), lodge.pos) == "다른 건물과 겹쳐요", "다른 건물 위 = 겹침")
	_check(t.move_block_reason(int(house.uid), Vector2i(0, 15 - hs.y + 1)).begins_with("나무 · 돌 · 잔해는 철거 도구로"), "나무 칸 = 철거 도구로 먼저")
	_check(t.move_block_reason(int(house.uid), Vector2i(-2, 6)) == "여기엔 놓을 수 없어요", "지도 밖 = 못 놓음")
	_check(t.move_block_reason(int(house.uid), Vector2i(1, 0)) == "", "자기 자리와 겹쳐도 됨 (한 칸 밀기: %s · 집 %s %s · 채집꾼 오두막 %s)" % [t.move_block_reason(int(house.uid), Vector2i(1, 0)), house.pos, hs, lodge.pos])
	var far := Vector2i(28, 30)
	_check(t.move_block_reason(int(house.uid), far) == "", "도로망과 떨어진 곳도 됨 (도로 조건 없음)")
	t.roads["%d,%d" % [far.x, far.y]] = true
	_check(t.move_block_reason(int(house.uid), far) == TerritoryLogic.ON_ROAD and not t.move_building(int(house.uid), far), "도로 위로는 못 옮김 (C-306)")
	t.remove_road(far)
	var gold: int = t.gold
	var wood: int = t.wood
	var fear: int = t.fear_applied.size()
	_check(t.move_building(int(house.uid), far) and house.pos == far and t.by_uid(int(house.uid)) == house, "옮기기: pos만 바뀜")
	_check(t.gold == gold and t.wood == wood and t.fear_applied.size() == fear, "무료 (비용 0) · 한 번 효과 그대로")
	_check(int(p.home) == int(house.uid) and (not seated or int(p.work) == int(lodge.uid)), "집 · 일터 그대로 (uid: home %s/%s work %s/%s seated %s)" % [p.home, house.uid, p.work, lodge.uid, seated])
	# 일하던 사람: 문 앞에 있었으면 새 문 앞으로 바로
	_hours(t, 1)
	var a: Dictionary = t.logistics.agents.get("p:%d" % p.id, {})
	if not a.is_empty():
		a.path = [] as Array[Vector2i]
		a.cell = t.logistics.door(int(lodge.uid))
		var was: Vector2i = a.cell
		_check(t.move_building(int(lodge.uid), Vector2i(8, 10)) and a.cell == was and t.logistics.startled == [int(p.id)] and t.logistics.action(a).is_empty() and lodge.pos == Vector2i(8, 10),
			"채집꾼 오두막을 옮기면 일하던 사람은 그 자리에서 어리둥절 (「!?」, C-188)")
		t.logistics.tick()
		_check(a.cell == was and not t.logistics.is_walking(a), "잠깐은 안 걸음")
		for i in 60:
			t.logistics.tick()
		_check(a.cell == t.logistics.door(int(lodge.uid)) and a.path.is_empty() and int(a.home) == int(lodge.uid), "그다음 새 문까지 걸어가 다시 일함")
	else:
		_check(false, "옮기기 시험: 채집꾼 오두막에 일하는 사람이 있어야 함")
	# 짓는 중 현장: 진행도 그대로
	t.place("smithy", Vector2i(0, 8))
	var site: Dictionary = t.buildings[-1]
	site.work_min = 3.0
	_check(t.move_building(int(site.uid), Vector2i(0, 18)) and site.work_min == 3.0 and site.days_left > 0 and t.is_build_site(site), "짓는 중 현장도 옮김 · 진행도 그대로")


## 1일 [혼자 하기]: 움막이 완공되면 떠돌이 셋이 갈림길에 옴 → 받으면 움막 하나에 한 명 (C-188), 나머지는 노숙이지만 자동 대상
func _test_wanderers_home() -> void:
	var t := _open(TerritoryLogic.new(load("res://data/territory/home_basin.tres"), load("res://data/territory/rules.tres")))
	t.guide_on = false
	var hut: Dictionary = _put_building(t, "hovel", Vector2i(0, 8))  # 움막 완공
	_check(t.wanderers_ready() and t.gate.arrive_wanderers(), "움막 완공 → 떠돌이가 갈림길에 옴")
	t.gate.accept_wanderers()
	var hans: Dictionary = t.book.people[0]
	var greta: Dictionary = t.book.people[1]
	var elsie: Dictionary = t.book.people[2]
	_check(t.book.residents_of(int(hut.uid)).size() == 1 and int(hans.home) + int(greta.home) == int(hut.uid), "움막은 1인용: 한스 · 그레타 중 한 명만 바로 (%d, %d)" % [hans.home, greta.home])
	_check(int(elsie.home) == 0 and int(elsie.get("home_pref", 0)) == 0, "엘시는 빈 침대가 없어 노숙 · 「집 없이」가 아니라 자동 대상 (pref %d)" % int(elsie.get("home_pref", 0)))
	var hut2: Dictionary = _put_building(t, "hovel", Vector2i(4, 8))  # 다음 움막
	_put_building(t, "hovel", Vector2i(12, 8))
	_check(t.book.homeless().is_empty() and t.book.residents_of(int(hut2.uid)).size() == 1, "움막을 두 채 더 지으면 그날 바로 모두 들어감")
	# 1일 면접 한 명씩: 기본값(AUTO_HOME)은 빈 침대, 직접 「집 없이」(0)만 그날 자동에서 빠짐
	_put_building(t, "house", Vector2i(16, 8))
	t.gate.applicants.append(t.gate._make_normal("m"))
	t.gate.applicants.append(t.gate._make_normal("f"))
	var expect: int = t.gate.default_home(t.gate.applicants[0])
	t.gate.accept(0)
	var a: Dictionary = t.book.people[-1]
	_check(expect != 0 and int(a.home) == expect, "한 명씩 받기 기본값 → default_home 빈 침대 (%d)" % int(a.home))
	t.gate.accept(0, 0)
	var b: Dictionary = t.book.people[-1]
	t.book.assign_homes()
	_check(int(b.home) == 0 and int(b.home_pref) == -1, "직접 「집 없이」 → 빈자리가 있어도 그날은 노숙")


func _hours(t: TerritoryLogic, h: int) -> void:
	for i in h:
		t.work_hour()


## C-307: 숫자 나이 — 그림에 맞는 범위에서 번호로 고정 · 정해진 네 사람 · 나이대는 숫자에서 · 옛 저장
func _test_resident_years() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	var t := _open(TerritoryLogic.new(m, load("res://data/territory/rules.tres")))
	var book: ResidentBook = t.book
	var bad: Array[String] = []
	for id in range(1, 61):
		for gender: String in ["m", "f"]:
			var years: int = book.years_for(id, gender)
			var r: Array[int] = book.table.age_range(PixelArt.servant_art(id, gender))
			if years < 18 or years > 74 or years < r[0] or years > r[1] or years != book.years_for(id, gender) or not book.table.age_ranges.has(PixelArt.servant_art(id, gender)):
				bad.append("%d%s=%d" % [id, gender, years])
	_check(bad.is_empty(), "1 ~ 60번 남녀: 18 ~ 74세 · 자기 그림 범위 안 · 같은 번호는 같은 나이 %s" % [bad.slice(0, 5)])
	_check(book.table.age_ranges.size() == PixelArt.RESIDENTS_M.size() + PixelArt.RESIDENTS_F.size(), "영지민 그림 열 가지 모두 나이 범위가 있음")
	_check(book.table.age_band(34) == "young" and book.table.age_band(35) == "middle" and book.table.age_band(54) == "middle" and book.table.age_band(55) == "old", "나이대 경계: 34 젊음 · 35 · 54 중년 · 55 노년")
	t.gate.arrive_wanderers()
	t.gate.accept_wanderers()
	var ages: Dictionary = {}
	for p: Dictionary in book.people:
		ages[p.name] = int(p.years)
	_check(int(ages.get("한스", 0)) == 45 and int(ages.get("그레타", 0)) == 43 and int(ages.get("엘시", 0)) == 22, "한스 45 · 그레타 43 · 엘시 22 (%s)" % [ages])
	var tobin: Dictionary = book.make("native", "human", book.table.special.filter(func(s: Dictionary) -> bool: return s.name == "토빈")[0])
	_check(int(tobin.years) == 42 and tobin.age == "middle" and book.years_text(tobin) == "42세", "토빈 42세 (그림과 상관없이) · 화면 글 「42세」")
	var plain: Dictionary = book.make("migrant")
	_check(int(plain.years) == book.years_for(int(plain.id), String(plain.gender)) and plain.age == book.table.age_band(int(plain.years)), "보통 영지민: 그림 범위의 나이 · 나이대는 숫자에서 (%d세 %s)" % [int(plain.years), plain.age])
	book.people.append(plain)
	# 저장 → 불러오기 · 옛 저장 (years 없음)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	var copy := TerritoryLogic.from_dict(t.map, t.rules, saved)
	var years_of := func(b: ResidentBook) -> Array: return b.people.map(func(p: Dictionary) -> int: return int(p.years))
	_check(years_of.call(copy.book) == years_of.call(book), "저장 → 불러오기: 같은 나이 %s" % [years_of.call(copy.book)])
	var old_save: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	var stripped: int = _strip_years(old_save)
	var old := TerritoryLogic.from_dict(t.map, t.rules, old_save)
	var again := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(old.to_dict())))
	_check(stripped >= 4 and years_of.call(old.book) == years_of.call(book) and years_of.call(again.book) == years_of.call(book), "옛 저장 (나이 없음 %d명): 나이가 생기고 두 번 불러와도 같음 %s" % [stripped, years_of.call(old.book)])


## 저장 사전 안의 영지민 (id · name · gender가 있는 사전)에서 years · age를 지움 → 지운 수 (옛 저장 흉내)
func _strip_years(v: Variant) -> int:
	var n: int = 0
	if v is Dictionary:
		if v.has("years") and v.has("name") and v.has("gender"):
			v.erase("years")
			v.erase("age")
			n += 1
		for key: Variant in v:
			n += _strip_years(v[key])
	elif v is Array:
		for item: Variant in v:
			n += _strip_years(item)
	return n


func _test_start() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	_check(m != null and m.size() == Vector2i(40, 40), "본 분지 20 × 20")
	var t := _open(TerritoryLogic.new(m, load("res://data/territory/rules.tres")))
	_check(t.residents == 0, "시작 영지민 0명 — 1일 아침 갈림길에 떠돌이 3명 (2026-12-09)")
	t.gate.arrive_wanderers()  # C-076
	var cards: Array[Dictionary] = t.gate.open_today()
	_check(cards.size() == 3 and cards.all(func(a: Dictionary) -> bool: return a.kind == "wanderer"), "1일 아침 갈림길: 떠돌이 카드 3장만 (보통 지원자 · 수상한 지원자 없음)")
	var lines: Array[String] = t.gate.accept_wanderers()
	var names: Array = t.book.people.map(func(p: Dictionary) -> String: return "%s%s" % [p.name, p.gender])
	_check(t.residents == 3 and lines.size() == 3 and names == ["한스m", "그레타f", "엘시f"] and not t.gate.pending(), "모두 들어옴: 한스 · 그레타 · 엘시 (%s)" % [names])
	_check(t.book.people.all(func(p: Dictionary) -> bool: return p.skills.size() == 1 and p.skills.values()[0] == 1 and p.job_pref == "" and int(p.home) == 0), "셋 다 솜씨 ★1 하나 · 일 없음 · 노숙")
	_check(t.book.people[0].family.has(t.book.people[1].id) and t.book.people[1].family.has(t.book.people[0].id) and t.book.people[2].family.is_empty(), "한스 · 그레타는 부부 (가족)")
	var other := _open(TerritoryLogic.new(m, load("res://data/territory/rules.tres")))
	other.rng.seed = 987654
	other.gate.arrive_wanderers()  # 1일 떠돌이는 불러야 옴 (C-076)
	other.gate.accept_wanderers()
	var sig := func(p: Dictionary) -> String: return "%s %s %s %s %s %s" % [p.name, p.gender, p.age, p.taste, p.traits, p.skills]
	_check(t.book.people.map(sig) == other.book.people.map(sig), "언제 시작해도 셋은 같음 (나이 · 피 맛 · 특성 · 솜씨)")
	var village: Array = t.buildings.map(func(b: Dictionary) -> String: return "%s%s" % [b.id, "" if b.days_left == 0 else "(짓는 중)"])
	_check(village == ["carpenter"] and t.map.castle_rect().size == Vector2i(6, 6), "시작 마을: 영주 집 3×3 + 건축소만, 창고 없음 (C-063) (%s)" % [village])
	_check(t.wood == 35 and t.stone == 20 and t.gold == 40 and t.logistics.capacity("wood") == 40 and t.food == t.rules.start_bread and t.kitchen.store_total(Logistics.CASTLE) == 8 and t.logistics.stock("grain") == 15,
		"시작 나무 35 · 돌 20 · 금화 40 (C-023), 나무 상한 = 영주 집 40 (C-063: 창고 없음), 세바스의 빵 8인분은 영주 집에 · 곡식 15 (C-130)")
	_check(not t.todo_met({"check": "build", "arg": "hovel"}), "시작 움막은 할 일 「짓기」에 안 셈")
	_check(t.blood_cap() == 100, "피 상한 = 영주 집 1레벨 100 (C-022)")
	_check(t.stage_up_text() == "2단계: 영지민 20 + 피 40 + 판자 30 + 벽돌 30 + 경계 강적 1", "승급 조건 1 → 2: %s (buildings.md 3장)" % t.stage_up_text())
	t.stage = 2
	_check(t.stage_up_text() == "3단계: 영지민 45 + 피 80 + 금화 300 + 강철 15 + 문지기 1", "승급 조건 2 → 3: 영지민 45 (C-202)")
	_check(t.blood_cap() == 200, "2단계 = 영주 집 2레벨 → 피 상한 200 (C-022)")
	t.stage = 1
	_check(TerritoryLogic.buildable_list(1).size() == 44, "1단계 목록 44종 (C-336 의뢰 게시판은 영주 집에 붙음 · C-330 장인의 공방 숨김 · C-320 포탈 · C-305 울타리 · 빗물통 숨김 · C-188 대저택도 연구로 · C-170 마력 발전소 1막 숨김 · C-148: 2차 생산 8종도 1단계, 재료로 열림 + C-112 마구간 + C-099 길드 · 훈련장 (사냥꾼 숙소는 C-195에서 없앰) · C-086 상점 · C-084 분수대 · C-057 석궁 망대 · C-054 설계도 건물 4 · C-022 · C-024 · C-030 화단 · C-044 약초방 · 선술집 · 가로등 · 조각상 · 2026-12-11 제재소 · 벽돌 가마 · 채집꾼 오두막, 실제 %d)" % TerritoryLogic.buildable_list(1).size())
	var beds: Array = ["hovel", "house", "dormitory", "big_house"].map(func(id: String) -> String:
		var d: BuildingData = TerritoryLogic.building_data(id)
		return "%s %d/%d" % [d.display_name, d.beds, d.rooms])
	_check(beds == ["움막 1/1", "오두막 2/1", "여관 4/1", "대저택 4/2"] and TerritoryLogic.building_data("dormitory").cost().get("plank", 0) == 0,
		"집 4종: 정원 · 방 (C-188, 여관 1단계 판자 0, %s)" % [beds])


## 철거 클릭 (C-059 3장): 나무 칸 → 나무 2 · 돌 칸 → 돌 2 · 잔해 → 보상, 바로 빈 땅
func _test_clear() -> void:
	var t := _flat()
	t.map.rows[0] = "FFRR" + t.map.rows[0].substr(4)  # C-234: 나무 하나 · 돌 하나 (짝수 2×2칸)
	t.map.rows[1] = "FFRR" + t.map.rows[1].substr(4)
	var wood: int = t.wood
	var stone: int = t.stone
	_check(not t.logistics.walkable(Vector2i(0, 0)) and t.place_block_reason("hovel", Vector2i(0, 0)).begins_with("빈 땅이 아님"), "나무 칸은 못 지나가고 못 지음")
	_check(t.clear_cell_now(Vector2i(1, 1)).contains("나무 +4") and t.wood == wood + 4 and t.cleared.has("0,0") and t.cleared.has("1,1")
		and [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)].all(func(c: Vector2i) -> bool: return t.ground(c) == "."), "나무 하나 철거 → 네 칸 모두 빈 땅 · 나무 4 한 번")
	_check(t.clear_cell_now(Vector2i(2, 0)) != "" and t.stone == stone + 4 and t.ground(Vector2i(3, 1)) == ".", "돌 하나 철거 → 돌 4")
	_check(t.clear_cell_now(Vector2i(4, 0)).begins_with("못 함") and t.wood == wood + 4, "빈 땅은 철거할 것이 없음")
	_check(t.logistics.walkable(Vector2i(0, 0)) and t.place_block_reason("hovel", Vector2i(0, 0)) == "" and t.clears_today == 2, "치운 자리는 걷고 지을 수 있음 (오늘 2개)")
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.ground(Vector2i(0, 0)) == "." and copy.ground(Vector2i(3, 1)) == ".", "저장: 치운 칸")
	var old := TerritoryLogic.from_dict(t.map, t.rules, {"depleted": {"1,1": 5}, "node_left": {"3,3": 2}})
	_check(old.cleared.has("1,1") and old.cleared.has("3,3"), "옛 저장의 「다시 자랄 칸」 · 캐다 만 칸은 빈 땅으로")
	# 상한을 넘어도 철거한 몫은 다 들어오고 넘침 (C-059 1장)
	var o := _flat()
	_real_cellar(o)
	o.map.rows[0] = "F" + o.map.rows[0].substr(1)
	o.wood = o.logistics.capacity("wood")
	o.clear_cell_now(Vector2i(0, 0))
	_check(o.wood == o.logistics.capacity("wood") + 4 and o.logistics.overflowing(), "상한이면 넘침 (창에서 버릴 것을 고름)")


## C-153 · C-234: 철거 도구 = 치울 곳 표시 → 건축공이 옆 칸까지 걸어가 나무 60 · 돌 90 · 잔해 90분 → 보상. 공사 줄 하나 (site_seq) · 길 막힘 · 저장 · 미리 앉히기 · 밤 근무
func _test_clear_jobs() -> void:
	var t := _flat()
	t.book.set_job(t.book.people[0], "build")
	var row0: String = t.map.rows[0]
	t.map.rows[0] = "FFR" + row0.substr(3)  # 나무 하나 (0,0 · 1,0) + 돌 하나 (2,0)
	for y in range(4, 10):  # (6,6) 나무 하나를 나무가 둘러쌈 (옆 칸이 막힘)
		var r: String = t.map.rows[y]
		t.map.rows[y] = r.substr(0, 4) + "FFFFFF" + r.substr(10)
	t.logistics.dirty = true
	_check(t.demolish_cell(Vector2i(1, 0)) == "치울 곳으로 표시" and t.ground(Vector2i(0, 0)) == "F" and t.clear_jobs.size() == 1 and String(t.clear_jobs[0].key) == "0,0", "철거 클릭 = 치울 곳 표시 (나무 하나, 아직 나무)")
	_check(t.place_block_reason("hovel", Vector2i(0, 0)) == "빈 땅이 아님 (치우는 중)", "치울 곳 위엔 못 지음 (%s)" % t.place_block_reason("hovel", Vector2i(0, 0)))
	_check(t.demolish_cell(Vector2i(0, 0)) == "치우기 취소" and t.clear_jobs.is_empty(), "다른 칸을 눌러도 같은 나무 → 취소 (무료)")
	_check(t.demolish_cell(Vector2i(3, 0)).begins_with("못 함"), "빈 땅은 표시 안 됨")
	_check(t.mark_clear_box(Vector2i(2, 0), Vector2i(0, 0)) == 2 and t.clear_jobs.map(func(j: Dictionary) -> String: return String(j.key)) == ["0,0", "2,0"], "끌기 = 나무 하나 · 돌 하나를 왼쪽 위부터 (%s)" % [t.clear_jobs.map(func(j: Dictionary) -> String: return String(j.key))])
	_check(t.clear_jobs[0].min == 60.0 and t.clear_jobs[1].min == 90.0, "나무 60분 · 돌 90분 (★1 기준)")
	t.place("hovel", Vector2i(14, 2))
	var q: Array[Dictionary] = t.work_queue()
	_check(q.size() == 3 and q[2].kind == "site", "공사 줄 하나: 치울 곳 2 → 움막 현장 (주문 순서)")
	# C-326: 줄 순서 다시 세우기 (▲ ▼ 한 칸)
	var key_of := func(i: Dictionary) -> String: return t.work_key(i)
	var was: Array[String] = []
	was.assign(q.map(key_of))
	t.set_work_order([was[0], was[2], was[1]] as Array[String])
	_check(t.work_queue().map(key_of) == [was[0], was[2], was[1]], "움막을 한 칸 위로 → 나무 · 움막 · 돌")
	t.set_work_order(was)
	_check(t.work_queue().map(key_of) == was and t.site_seq > int(t.work_queue()[-1].order), "다시 한 칸 아래로 → 처음 순서, 새 일은 늘 맨 뒤")
	var wood: int = t.wood
	var stone: int = t.stone
	var started: int = -1
	for i in 300:
		if t.clears_today >= 1:
			break
		t.work_until(t.minute + 1)
		if started < 0 and t.logistics.crew_on_clear("0,0", false) > 0:
			started = t.minute
	_check(t.clear_jobs.size() == 1 and t.ground(Vector2i(0, 0)) == "." and t.ground(Vector2i(1, 0)) == "." and t.wood == wood + 4 and t.clears_today == 1 and t.minute - started >= 59 and t.minute - started <= 61,
		"건축공이 옆 칸까지 걸어가 60분 → 나무 하나가 통째로 빈 땅 · 나무 +4 (치운 시간 %d분)" % (t.minute - started))
	_check(t.take_clear_pops().size() == 1, "다 치운 나무 머리 위 「+나무 4」 한 번")
	var mid: Dictionary = t.to_dict()
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(mid)))
	_check(copy.clear_jobs.size() == 1 and copy.clear_jobs[0].cell == Vector2i(2, 0) and float(copy.clear_jobs[0].work_min) == float(t.clear_jobs[0].work_min), "저장: 치울 곳 · 진행")
	t.take_events()
	t.work_until(t.minute + 200)
	_check(t.clear_jobs.is_empty() and t.wood == wood + 4 and t.stone == stone + 4, "줄 순서대로 다 치움 (나무 +4 · 돌 +4)")
	var ev: Array[String] = t.take_events()
	_check(ev.filter(func(l: String) -> bool: return l.begins_with("치울 곳을 다 치웠습니다")).size() == 1, "줄이 비면 사건 기록 한 줄 (%s)" % [ev])
	# 길 막힘: 나무에 둘러싸인 나무는 건너뜀 → 옆 나무를 치우면 다시 차례
	_deliver(t)  # 움막 현장은 끝냄
	t.mark_clear(Vector2i(6, 6))
	t.work_until(t.minute + 5)
	_check(t.clear_jobs.size() == 1 and bool(t.clear_jobs[0].blocked), "닿을 옆 칸이 없으면 「길이 막힘」으로 건너뜀")
	t.mark_clear(Vector2i(6, 4))
	t.work_until(t.minute + 240)
	_check(t.clear_jobs.is_empty() and t.ground(Vector2i(6, 6)) == "." and t.ground(Vector2i(7, 7)) == ".", "옆 나무를 치우면 막힌 나무도 치움")
	# 공사 중 칸 미리 앉히기 (C-153 2장)
	t.place("lumber_yard", Vector2i(14, 6))
	var yard: Dictionary = t.buildings[-1]
	var p: Dictionary = t.book.people[1]
	_check(yard.days_left > 0 and t.book.seat(p, int(yard.uid)) and p.job == "idle" and t.book.idle_reason(p) == "site" and not t.idle_people().has(p),
		"공사 중 벌목장 칸에 미리 앉힘 → 「공사 중」 (노는 사람으로 안 셈)")
	_deliver(t)
	_check(int(p.work) == int(yard.uid) and p.job == "gather", "완공되면 바로 그 칸에서 일함")
	# 밤 근무 건축공: 밤새 480분 × ★ 어치를 줄 순서대로
	_check(t.rules.night_build_minutes == 480 and t.night_build_budget() == 0.0, "밤 근무 건축공이 없으면 밤 공사 0")


## C-302: 하루를 닫은 뒤 (22:00) 낮 건축공이 240분 더 (02:00까지). 근무 시간 · 즉시 취침 · 한 현장 한 명 · 저장 · 새벽 소식
func _late_site(setup: Callable, need: Array[float]) -> TerritoryLogic:
	var t := _flat()
	var x: int = 2
	for n in need:
		t.place("hovel", Vector2i(x, 30))
		t.buildings[-1].build_min = n
		x += 4
	setup.call(t)
	t.advance_day()
	return t


func _test_late_build() -> void:
	var base := func(t: TerritoryLogic) -> void:
		t.minute = t.sleep_minute()  # 낮 공사는 없이 밤 몫만 봄
		t.day_started = true
	var t := _late_site(base, [10000.0, 10000.0, 10000.0])
	var crew: Array[Dictionary] = t.book.builders("day")
	var want: float = 0.0
	for p in crew:
		want += 240.0 * t.book.star_speed(p, "build") * t.book.efficiency(p)
	_check(crew.size() > 0 and t.late_crew.size() == crew.size(), "22:00에 하루를 닫으면 낮 건축공 %d명이 밤 공사" % crew.size())
	var saved: TerritoryLogic = TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(saved.late_crew.size() == t.late_crew.size() and saved.night_sites == t.night_sites, "밤 중단 저장에도 남음")
	var tired: Array = t.book.people.map(func(p: Dictionary) -> int: return int(p.fatigue))
	var lines: Array[String] = t.night_work()
	var got: float = 0.0
	var worked: int = 0
	for b in t.buildings:
		if t.is_build_site(b):
			got += float(b.work_min)
			worked += 1 if float(b.work_min) > 0.0 else 0
	_check(got > 0.0 and worked == mini(crew.size(), 3) and absf(got - want) < want * 0.35, "02:00까지 240분 × ★ 어치 (%.0f분) · 현장 하나에 한 명 (%d곳)" % [got, worked])
	_check(t.book.people.all(func(p: Dictionary) -> bool: return int(p.fatigue) <= tired[t.book.people.find(p)]), "밤 공사로 피로가 늘지 않음")
	_check(lines.any(func(l: String) -> bool: return l.begins_with("아직 짓는 중: 움막")), "새벽 소식 「아직 짓는 중」")
	t = _late_site(base, [60.0])
	lines = t.night_work()
	_check(not t.is_build_site(t.buildings[-1]) and lines.has("밤사이 완공: 움막") and not t.events.has("완공: 움막"), "다 지으면 「밤사이 완공: 움막」 한 줄")
	_check(DawnAlerts.pick(lines).any(func(a: Dictionary) -> bool: return a.title == "움막 완공"), "결산 창 카드 「움막 완공」")
	t = _late_site(func(u: TerritoryLogic) -> void:
		u.work_hours = 20
		base.call(u), [10000.0])
	_check(t.late_crew.is_empty(), "근무 20시간 (02:00까지)이면 더 안 함")
	t = _late_site(func(u: TerritoryLogic) -> void:
		u.minute = 700
		u.day_started = true
		u.sleep_now(), [10000.0])
	_check(t.late_crew.is_empty(), "즉시 취침한 날은 건축공도 잠")


## C-234: 나무 · 돌 하나 (짝수 2×2칸) 단위 — 어느 칸이든 일 1개 · 사각형이 한 칸만 걸쳐도 · 옛 저장의 일 4개 → 1개 · 반만 남은 나무
func _test_clear_one_thing() -> void:
	var t := _flat()
	for y in [2, 3]:
		t.map.rows[y] = "..FF" + t.map.rows[y].substr(4)
	var cells: Array[Vector2i] = [Vector2i(2, 2), Vector2i(3, 2), Vector2i(2, 3), Vector2i(3, 3)]
	_check(t.thing_cells(Vector2i(3, 3)) == cells and t.thing_cells(Vector2i(1, 1)).is_empty(), "thing_cells = 같은 짝수 2×2칸의 나무 칸 (왼쪽 위부터)")
	var one: bool = true
	for c in cells:
		one = one and t.clear_key(c) == "2,2"
		t.demolish_cell(c)
		one = one and t.clear_jobs.size() == (1 if cells.find(c) % 2 == 0 else 0)
	_check(one, "네 칸 중 어느 칸을 눌러도 일 1개 · 다른 칸을 다시 누르면 취소")
	_check(t.mark_clear_box(Vector2i(0, 0), Vector2i(2, 2)) == 1 and t.clear_jobs.size() == 1 and t.clear_jobs[0].cell == Vector2i(2, 2), "사각형이 한 칸만 걸쳐도 나무 하나 (1개)")
	_check(t.clear_cells(t.clear_jobs[0]) == cells, "건축공이 볼 칸 = 나무 하나의 네 칸")
	_check(t.mark_clear_box(Vector2i(3, 3), Vector2i(5, 5), true) == 1 and t.clear_jobs.is_empty(), "끌어서 취소도 개수로")
	# 옛 저장: 한 나무에 칸마다 일 4개 → 1개 (진행은 큰 쪽 · 순서는 앞쪽)
	var d: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	var jobs: Array = []
	for i in 4:
		jobs.append({"key": "%d,%d" % [cells[i].x, cells[i].y], "cell": [cells[i].x, cells[i].y], "ruin": "", "kind": "F", "order": 10 - i, "min": 30.0, "work_min": float(i * 5)})
	jobs.append({"key": "9,9", "cell": [9, 9], "ruin": "", "kind": "F", "order": 1, "min": 30.0, "work_min": 0.0})  # 이미 빈 땅 → 버림
	d["clear_jobs"] = jobs
	var old := TerritoryLogic.from_dict(t.map, t.rules, d)
	_check(old.clear_jobs.size() == 1 and String(old.clear_jobs[0].key) == "2,2" and old.clear_jobs[0].cell == Vector2i(2, 2) and int(old.clear_jobs[0].order) == 7 and float(old.clear_jobs[0].work_min) == 15.0,
		"옛 저장의 일 4개 → 1개, 빈 땅 일은 버림 (%s)" % [old.clear_jobs])
	# 반만 남은 나무 (옛 저장에서 두 칸만 치운 것): 한 번에 남은 칸을 다 치우고 보상은 하나치
	t.cleared["2,2"] = true
	t.cleared["3,2"] = true
	var wood: int = t.wood
	_check(t.thing_cells(Vector2i(3, 3)) == [Vector2i(2, 3), Vector2i(3, 3)] and t.clear_key(Vector2i(3, 3)) == "2,3", "반만 남은 나무 = 남은 두 칸이 하나")
	t.clear_cell_now(Vector2i(3, 3))
	_check(t.ground(Vector2i(2, 3)) == "." and t.ground(Vector2i(3, 3)) == "." and t.wood == wood + 4, "반만 남은 나무도 한 번에 · 나무 4")
	# 자리 비우기 (시작 마을 · 테스트 영지): 걸친 나무는 통째로
	var f := _flat()
	for y in [2, 3]:
		f.map.rows[y] = "..FF" + f.map.rows[y].substr(4)
	f._free_cell_quietly(Vector2i(3, 3))
	_check(cells.all(func(c: Vector2i) -> bool: return f.ground(c) == "."), "자리 비우기는 걸친 나무를 통째로 (반쪽이 안 남게)")


func _test_build() -> void:
	var t := _flat()
	t.book.set_job(t.book.people[1], "build")  # 그레타도 건축 → 건축공 2명
	_check(t.place_block_reason("house", Vector2i(18, 18)).begins_with("빈 땅이 아님"), "성 위에는 못 지음")
	_check(t.place("house", Vector2i(0, 0)) and t.wood == 30 and t.stone == 34 and t.plank == 200 and t.available("wood") == 30,
		"오두막 주문: 나무 10 · 돌 6을 바로 냄 (C-059 · C-334)")
	var house: Dictionary = t.buildings[-1]
	_check(house.days_left == 1 and t.housing() == 0 and t.under_construction() == 1 and t.is_build_site(house) and t.build_queue() == [house],
		"현장 1곳: 건축공을 기다림")
	_hours(t, 4)
	_check(house.days_left == 0 and t.housing() == 2 and t.book.homeless().is_empty() and t.take_events().has("완공: 오두막"),
		"건축공이 걸어가 혼자 뚝딱 완공 (사건 기록에 완공)")
	_check(t.just_completed == house.uid, "방금 완공된 건물 (화면이 그 창을 엶)")
	_rich(t)
	_check(t.builders() == 2, "영지민 2명 모두 건축공 (건축소 1레벨 칸 2)")
	_check(t.place("tax_office", Vector2i(6, 0)) and t.buildings[-1].days_left == 1 and t.under_construction() == 1 and t.build_minutes(t.buildings[-1]) == 120.0, "징세소 현장: 2×2 120분 (C-153)")
	var vault_uid: int = t.buildings[-1].uid
	t.place("smithy", Vector2i(0, 8))
	var smithy_uid: int = t.buildings[-1].uid
	_check(t.place_block_reason("tax_office", Vector2i(12, 0)) == "", "주문 수 제한 없음 (동시에 짓는 수 = 건축공 수)")
	_check(t.place("hunting_lodge", Vector2i(12, 0)), "현장 셋째: 사냥막")
	_check(t.build_queue().map(func(b: Dictionary) -> int: return int(b.uid)) == [vault_uid, smithy_uid, t.buildings[-1].uid], "건축공은 주문 순서대로")
	_check(t.place_block_reason("house", Vector2i(1, 1)).begins_with("빈 땅이 아님"), "다른 건물과 겹치면 안 됨")
	var report: Array[String] = t.advance_day()
	_check(report.has("완공: 사냥막") and t.by_uid(vault_uid).days_left == 0 and t.by_uid(smithy_uid).days_left == 0,
		"건축공 2명이 하루 안에 현장 셋을 다 지음 (보고에 완공)")
	t.demolish(smithy_uid)
	_check(t.by_uid(smithy_uid).is_empty(), "철거")
	t.residents = 30
	_check(t.builders() == 2, "건축공은 건축소 칸만큼 (새 영지민은 칸 없음)")
	var hand: Dictionary = t.book.people[-1]
	var lodge: Dictionary = t.buildings.filter(func(b: Dictionary) -> bool: return b.id == "hunting_lodge")[0]
	_check(not t.book.set_job(hand, "food", lodge.uid) and t.book.free_seats(lodge) == 0, "사냥막엔 영지민 칸이 없음 (모험가만, C-195)")
	var night: Dictionary = t.book.people.filter(func(p: Dictionary) -> bool: return p.job == "build")[0]
	night.shift = "night"
	t.book.assign_jobs()
	_check(t.builders() == 1 and t.book.night_workers() == 1, "밤 근무 건축공은 낮에 짓는 사람 수에서 빠짐 (밤에만 일함, C-004 #8)")
	var told: Dictionary = t.book.people[-3]
	t.book.set_job(told, "")
	_check(told.job == "idle" and t.book.idle_reason(told) == "none", "일 없음 → 쉬는 중 (일 없음)")
	_check(not t.book.set_job(told, "owner") and told.job == "idle" and t.book.job_text(told) == "노는 중", "칸 없는 일은 못 고름 → 노는 영지민 (C-052)")
	# 건축소 (C-059 4장): 없으면 못 지음 · 짓는 중이면 영주가 지음 · 철거 환불
	var n := _flat()
	n.buildings.clear()
	n.book.assign_jobs()
	_check(n.place_block_reason("house", Vector2i(0, 0)) == "건축소가 필요해요" and n.place_block_reason("carpenter", Vector2i(0, 0)) == "", "건축소가 없으면 그것만 지을 수 있음")
	n.place("carpenter", Vector2i(0, 0))
	var shop: Dictionary = n.buildings[-1]
	n.work_until(n.minute + int(n.build_minutes(shop)) + 2)
	_check(shop.days_left == 0, "다 지은 건축소가 없으면 건축소 현장은 영주가 지음 (잠김 방지)")
	_check(TerritoryLogic.building_data("carpenter").slots("build", 1) == 2 and TerritoryLogic.building_data("carpenter").slots("build", 3) == 4, "건축 칸: 1레벨 2 → 3레벨 4")
	var r := _flat()
	_rich(r)
	var wood: int = r.wood
	r.place("house", Vector2i(0, 0))
	r.demolish(r.buildings[-1].uid)
	_check(r.wood == wood, "덜 지은 현장 철거 = 낸 비용 전부")
	r.place("house", Vector2i(0, 0))
	_deliver(r)
	r.demolish(r.buildings[-1].uid)
	_check(r.wood == wood - 5, "다 지은 건물 철거 = 50%% 바로 (나무 10 → 5)")


## 농장 · 빵집 · 낚시터 · 좋아하는 음식 (buildings.md 2장, C-059 5 · 6장)
func _test_new_food() -> void:
	var t := _flat()
	t.rules.migrate_per_day = 0
	_rich(t)
	var farm := _put_building(t, "farm", Vector2i(0, 0))
	var g: Dictionary = t.book.people[0]
	t.book.set_job(g, "food", farm.uid)
	t.food = 999
	var grain: int = t.logistics.stock("grain")
	t.work_until(t.minute + 6 * 60)
	_check(t.logistics.stock("grain") > grain, "농장: 칸 영지민이 곡식을 만들면 바로 자원에 (%d → %d)" % [grain, t.logistics.stock("grain")])
	# 빵집 (C-130): 식당과 같은 조리 고리. 밀가루 1 → 빵 3인분, 빵집 안 음식 보관
	var bakery := _put_building(t, "bakery", Vector2i(8, 0))
	t.book.set_job(t.book.people[1], "food", bakery.uid)
	t.logistics._put("flour", 2)
	t.work_until(t.minute + 3 * 60)
	var baked: int = int(t.kitchen.made.get("bread", 0))
	_check(t.logistics.stock("flour") == 0 and baked == 6 and not t.logistics.is_craft(bakery) and t.logistics.produce_res(bakery) == "", "빵집: 밀가루 1 → 빵 3 (빵집 안, 구운 빵 %d) · 가공 주문 아님" % baked)
	_check(t.kitchen.status_line(bakery) == "재료가 없어 쉼", "밀가루가 없으면 「재료가 없어 쉼」 (%s)" % t.kitchen.status_line(bakery))
	# 낚시터: 아무 데나 (C-059)
	var w := _flat()
	_rich(w)
	_check(w.place_block_reason("fishing_hut", Vector2i(4, 4)) == "", "낚시터: 물 없이 아무 데나")
	_check(w.logistics.produce_res(_put_building(w, "fishing_hut", Vector2i(0, 1))) == "fish", "낚시터 = 생선 (재료, C-024)")
	# 좋아하는 음식 (C-059 6장)
	var f := _flat()
	var hans: Dictionary = f.book.people[0]
	hans.favorite = "bread"
	hans.memories = []
	var bk := _put_building(f, "bakery", Vector2i(0, 0))
	f.kitchen.add_dish(int(bk.uid), "bread", 3)
	var src: Dictionary = f.kitchen.best_source(Vector2i(0, 10), hans)
	_check(not src.is_empty() and int(src.get("uid", -1)) == int(bk.uid), "빵을 좋아하면 빵집부터 (%s)" % [src])
	f.kitchen.eat(hans, src)
	_check(hans.memories.any(func(m: Dictionary) -> bool: return m.key == "favorite" and int(m.value) == f.rules.favorite_food_mood), "좋아하는 음식을 먹으면 기분 +%d" % f.rules.favorite_food_mood)
	_check(f.book.people.all(func(p: Dictionary) -> bool: return String(p.get("favorite", "")) in ["bread", "canteen"]), "영지민마다 좋아하는 음식 (빵 · 식당)")


## 아이 없음 (C-062): ♥ 짝은 남고 아이는 안 생김 · 옛 저장의 아이는 어른으로
func _test_children() -> void:
	var t := _flat()
	_plain(t)
	t.rules.migrate_per_day = 0
	t.day = 0
	t.food = 99
	var hans: Dictionary = t.book.people[0]
	var greta: Dictionary = t.book.people[1]
	var cottage := _put_building(t, "house", Vector2i(0, 0))
	t.book.assign_homes()
	_check(hans.home == cottage.uid and greta.home == cottage.uid and t.life.bond_of(int(hans.id)).get("kind", "") == "spouse" and int(t.life.bond_of(int(greta.id)).get("id", 0)) == int(hans.id),
		"오두막에 한스(남) · 그레타(여) 부부 (C-256)")
	for i in 3:
		t.advance_day()
		t.start_day()
	_check(t.book.population() == 2 and t.residents == 2, "짝이 맞아도 아이가 안 생김 (영지민 %d)" % t.book.population())
	_check(is_equal_approx(t.food_need_exact(), 3.2), "하루 음식 (대충): 영지민 2 × 1.6 = 3.2인분")
	# 옛 저장 (C-062 전): 아이 → 바로 어른 영지민
	var d: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	d.book["children"] = [{"id": 99, "name": "꼬마", "gender": "f", "mother": int(greta.id), "father": int(hans.id), "born_day": 1, "satiety": 60}]
	var copy := TerritoryLogic.from_dict(t.map, t.rules, d)
	var kid: Dictionary = copy.book.by_id(99)
	_check(not kid.is_empty() and kid.name == "꼬마" and copy.book.population() == 3 and kid.family.has(int(hans.id)) and copy.book.next_id > 99,
		"옛 저장의 아이 → 어른 영지민 (가족 = 부모, 영지민 %d)" % copy.book.population())
	_check(not JSON.stringify(copy.to_dict()).contains("\"children\""), "저장에 아이 목록 없음")


## 건설 시간 (buildings.md 2-0, C-059 4장): 건축공 한 명, 건축 ★1 10분 · ★2 ×1.5 빠름, 업그레이드 ×1.5
func _test_build_time() -> void:
	var took: Array[int] = []
	for star in [1, 2]:
		var t := _flat()
		t.residents = 3
		for i in 3:
			t.book.set_job(t.book.people[i], "build" if i == 0 else "")
		t.book.people[0].skills = {"build": star}
		_rich(t)
		t.place("house", Vector2i(0, 0))
		var b: Dictionary = t.buildings[-1]
		var start: int = -1
		var guard: int = 0
		while b.days_left > 0 and guard < 600:
			t.work_until(t.minute + 1)
			guard += 1
			if start < 0 and t.logistics.crew_on(b.uid, false) > 0:
				start = t.minute - 1
		took.append(t.minute - start)
	_check(took[0] >= 90 and took[0] <= 92 and took[1] >= 60 and took[1] <= 62, "오두막 90분 (C-188): 건축 ★1 %d분 · ★2 %d분 (×1.5 빠름)" % took)
	var u := _flat()
	_rich(u)
	var lodge := _built(u, "hunting_lodge", Vector2i(0, 0))
	u.buildings.append({"uid": 9901, "id": "hunters_guild", "pos": Vector2i(-100, -100), "days_left": 0, "level": 3, "assigned": "", "ruin": ""})  # 사냥막 2 · 3레벨 조건 (C-184)
	u.items["hide"] = 3
	u.upgrade(lodge.uid)
	_check(u.build_minutes(lodge) == 180.0 and u.upgrade_block_reason(lodge.uid) == "올리는 중", "업그레이드 2레벨: 120분 × 1.5 = 180분")
	_deliver(u)
	_check(lodge.level == 2 and not lodge.get("upgrading", false), "공사가 끝나면 바로 레벨이 오름 (낮이 끝날 때까지 안 기다림)")


func _built(t: TerritoryLogic, id: String, pos: Vector2i) -> Dictionary:
	_rich(t)
	t.blood += 999
	t.residents = maxi(t.residents, 50)
	t.place(id, pos)
	var b: Dictionary = t.buildings[-1]
	b.days_left = 0
	t.logistics.dirty = true
	return b


func _test_production() -> void:
	var t := _flat()
	t.rng.seed = 99
	t.residents = 20
	var tax := _built(t, "tax_office", Vector2i(0, 0))
	t.residents = 20
	_plain(t)
	t.gold = 0
	t.food = 999
	t.rules.critical_per_efficiency = 0.0
	_check(t.efficiency(tax) == 0.0 and t.work_status().any(func(x: Dictionary) -> bool: return x.id == "no_owner" and x.red) and t.empty_chair(tax) == "red",
		"주인 없는 징세소: 멈춤 (효율 0) · 「일 현황」 주인 없음 (빨강) · 지도 빨간 빈 의자")
	_check(t.book.set_job(t.book.people[0], "owner", tax.uid) and t.has_owner(tax) and t.efficiency(tax) == 1.0, "주인 칸에 영지민 → 돌아감")
	var work_hour: int = t.rules.rest_work_hour
	t.rules.rest_work_hour = 0  # 피로 30↑ 효율 −10% (C-052)를 빼고 세금만 셈
	t.advance_day()
	t.rules.rest_work_hour = work_hour
	_check(t.gold == 20, "징세소: 영지민 20 × 1 (공포 0, C-022: 영주 집 근처 공포 없음) = 금화 20 (06:00~22:00에 나눠 걷음, 실제 %d)" % t.gold)
	t.rule_scale = -60  # 통치 저울 공포의 길 (−50↓): 세금 +10% (C-157)
	for p in t.book.people:
		p.fatigue = 0  # 저녁에 피로 50을 넘으면 징세소 일하는 영지민 효율 −20% (C-020)
	t.gold = 0
	t.advance_day()
	_check(t.secret.scale_stage() == -2 and t.gold >= 18 and t.gold <= 24, "공포의 길 → 세금 +10%%: 22 안팎 (주인 기분에 따라 조금 덜, 실제 %d)" % t.gold)

	var lodge := _flat()
	lodge.rules.critical_per_efficiency = 0.0
	var lodge_b := _built(lodge, "hunting_lodge", Vector2i(0, 0))
	lodge.residents = 10  # _built이 50명으로 늘림
	_plain(lodge)
	lodge.hunters = [{"id": "h", "star": 1, "doing": "lodge", "post": lodge_b.uid}] as Array[Dictionary]  # 모험가만 (C-195)
	lodge.food = 100  # 고기를 날로 먹지 않게 (빵이 넉넉)
	var report: Array[String] = lodge.advance_day()
	var made: int = lodge.logistics.stock("meat")
	_check(made >= 13 and made <= 15,
		"사냥막 ★1 모험가 1명: 100분 ÷ 1.5마다 고기 1 × 16시간 → 하루 14쯤 (영지민일 때 6~10), 바로 자원에 (C-059, 만든 것 %d)" % made)
	_check(report.any(func(l: String) -> bool: return l.begins_with("사냥막: 고기 +")), "보고: 사냥막 만든 양")

	var vault := _flat()
	vault.rules.critical_per_efficiency = 0.0
	vault.stage = 2  # 병원은 2단계 (C-022: 사혈은 병원)
	var vault_b := _built(vault, "hospital", Vector2i(0, 0))
	vault.residents = 30
	_plain(vault)
	vault.book.set_job(vault.book.people[-1], "owner", vault_b.uid)
	vault.blood = 0
	vault.food = 999
	_check(vault.blood_cap() == 200, "피 상한 = 영주 집 2레벨 200 (C-022)")
	vault.advance_day()
	var donors: Array = vault.book.people.filter(func(p: Dictionary) -> bool: return p.donations == 1)
	_check(vault.blood == 5 and donors.size() == 5, "사혈: 자리 5명 × 피 1 × 1.05 → 피 5 (실제 %d, %d명)" % [vault.blood, donors.size()])
	_check(donors.all(func(p: Dictionary) -> bool: return p.blood_vol == 80 and p.memories.any(func(m: Dictionary) -> bool: return m.key == "donated")),
		"사혈을 받은 영지민: 혈액량 100 → 70 → 하루 회복 +10 = 80, \"어제 사혈을 받음\" 기억")


func _test_efficiency() -> void:
	var t := _flat()
	var b := _built(t, "tax_office", Vector2i(0, 0))
	t.companions = {"tax_officer": {"star": 4, "level": 1, "fatigue": 0}, "blacksmith": {"star": 4, "level": 3, "fatigue": 0}}
	_check(t.efficiency(b) == 0.0, "주인도 동료도 없음: 멈춤")
	t.book.set_job(t.book.people[0], "owner", b.uid)
	_check(is_equal_approx(t.efficiency(b), 1.0), "영지민 주인만: 100%")
	t.assign("blacksmith", b.uid)
	_check(is_equal_approx(t.efficiency(b), 1.34), "★4 볼크 (3레벨) 다른 건물: +30%% + 레벨 4%% = 134%% (%.2f)" % t.efficiency(b))
	t.assign("tax_officer", b.uid)
	_check(is_equal_approx(t.efficiency(b), 1.6) and b.assigned == "tax_officer", "★4 핀치 맞는 건물 ◎: +60%% = 160%% (%.2f)" % t.efficiency(b))
	t.book.seat(t.book.people[0], 0)
	_check(not t.has_owner(b) and t.efficiency(b) == 0.0, "감독 칸은 일꾼 칸과 따로: 동료만 있고 주인이 없으면 멈춤 (C-052)")
	t.book.seat(t.book.people[0], b.uid)
	t.companions.tax_officer.fatigue = 40
	_check(is_equal_approx(t.efficiency(b), 1.42), "피로 40: 더한 몫 × 70%% → 142%% (%.2f)" % t.efficiency(b))
	t.companions.tax_officer.fatigue = 0
	# ★ 표 (C-099 2장)
	t.companions["sup1"] = {"star": 1, "level": 1, "fatigue": 0, "fit": ["tax_office"]}
	t.assign("sup1", b.uid)
	_check(is_equal_approx(t.efficiency(b), 1.1), "★1 맞는 건물: +10%% (%.2f)" % t.efficiency(b))
	t.companions.sup1.fit = []
	_check(is_equal_approx(t.efficiency(b), 1.05), "★1 다른 건물: +5%% (%.2f)" % t.efficiency(b))
	t.companions["sup5"] = {"star": 5, "level": 1, "fatigue": 0, "fit": ["farm"]}
	_check(t.assign_block_reason("sup5", b.uid) == "★5 감독은 맞는 건물만", "★5는 다른 건물 감독 못 함")
	t.companions.sup1.traits = ["workaholic"]
	_check(is_equal_approx(t.efficiency(b), 1.2), "일벌레: +15%% (%.2f)" % t.efficiency(b))
	t.companions.sup1.traits = ["legend_hand"]
	_check(is_equal_approx(t.efficiency(b), 1.1), "전설의 손: 감독 보너스 ×2 (%.2f)" % t.efficiency(b))
	t.companions.sup1.traits = ["coward"]
	t.suspicion = 60
	_check(is_equal_approx(t.efficiency(b), 1.0), "겁쟁이: 의심 60↑이면 감독 안 함")
	t.suspicion = 0
	var lazy: Array[String] = TerritoryLogic.roll_sup_traits(t.rules, 4, t.rng)
	_check(lazy.size() == 2 and lazy.all(func(id: String) -> bool: return t.rules.sup_traits[id].tier == "good"), "★4 특성 = 좋은 2개 (%s)" % [lazy])
	var best: Array[String] = TerritoryLogic.roll_sup_traits(t.rules, 5, t.rng)
	_check(best.size() == 3 and t.rules.sup_traits[best[0]].tier == "best", "★5 특성 = 최상 1 + 좋은 2 (%s)" % [best])
	t.assign("tax_officer", b.uid)
	t.companions.tax_officer.fatigue = 85
	var house := _built(t, "house", Vector2i(10, 0))
	_check(t.assign_block_reason("tax_officer", house.uid) == "감독 칸이 없는 건물", "주거지엔 감독 칸 없음")
	_check(t.assign_block_reason("tax_officer", b.uid).begins_with("쓰러지기 직전"), "피로 80↑ 감독 불가")
	_check(not t.special(b, "tax_officer"), "피로 80↑이면 특수 효과도 꺼짐")
	var yard := _built(t, "sawmill", Vector2i(20, 28))
	_check(t.assign_block_reason("blacksmith", yard.uid) == "", "일꾼 칸이 있는 건물은 모두 감독 칸 (제재소, C-052)")


func _test_food_and_people() -> void:
	var t := _flat()
	var hall := _built(t, "canteen", Vector2i(0, 0))
	t.residents = 14
	for x in [4, 12, 20, 28]:  # 여관 4채 = 정원 16
		_put_building(t, "dormitory", Vector2i(x, 0))
	_plain(t)
	_check(not t.canteen_serving(), "주인 없는 식당은 조리를 안 함")
	t.book.set_job(t.book.people[-1], "owner", hall.uid)
	_check(t.canteen_serving(), "주인 칸에 영지민 → 식당이 돌아감")
	t.food = 100
	var report: Array[String] = t.advance_day()
	var eaten: int = 100 - t.food
	_check(eaten >= 14 and eaten <= 40 and t.hunger_days == 0, "배고프면 (포만감 50↓) 알아서 먹음: 14명이 하루 %d인분 (07:00 · 18:00 끼니 없음, C-024)" % eaten)
	_check(report.any(func(l: String) -> bool: return l.begins_with("음식 −")), "보고: 음식 −n인분")
	_check(t.book.people.all(func(p: Dictionary) -> bool: return int(p.satiety) >= 25), "다들 포만감 25↑로 하루를 마침")
	_check(t.residents == 14 and t.happiness >= 40, "행복(기분 평균) %d · 이주민이 저절로 안 옴 (사람은 갈림길 면접으로만, C-020 ⑥)" % t.happiness)
	t.food = 0
	t.logistics.remove("grain", t.logistics.stock("grain"))  # 시작 곡식 (C-130)도 치움
	report = t.advance_day()
	_check(t.hunger_days == 1 and report.any(func(l: String) -> bool: return l.contains("끼니를 걸렀습니다")), "음식 · 재료가 없음: 끼니를 거름")
	t.advance_day()
	t.advance_day()
	_check(t.book.people.all(func(p: Dictionary) -> bool: return p.satiety == 0), "사흘 굶으면 포만감 0")
	_check(t.book.mood_reasons(t.book.people[0]).any(func(r: Dictionary) -> bool: return r.text == "굶주림" and r.value == -15), "상태창 이유에 「굶주림 −15」")
	_check(t.residents < 16 + 2, "3일 연속 굶으면 영지민이 떠남 (%d)" % t.residents)
	var full := _flat()
	full.residents = 20
	full.food = 100
	full.advance_day()
	_check(full.residents == 20, "수용량(20)이 차면 더 안 옴")


## C-033: 면접 인원 = 기본 2 · 3 · 4 + 빈 어른 침대 2개당 +1 (최대 +2) + 어제 포만 60↑ +1
func _test_gate_count() -> void:
	var t := _flat()
	t.first_days = true
	t.day = 1
	_check(t.free_adult_beds() == 0 and t.gate.applicant_count(1) == 2, "1일 기본 2명 (빈 침대 없음)")
	for x in [0, 4]:
		_put_building(t, "house", Vector2i(x, 0))
	_check(t.free_adult_beds() == 2 and t.gate.applicant_count(1) == 3, "집을 지어 두면 빈 침대 2개당 +1")
	t.book.people.clear()
	_put_building(t, "dormitory", Vector2i(16, 0))
	_check(t.gate.applicant_count(2) == 3 + 2, "빈 침대 보너스는 최대 +2 (2일 기본 3)")
	t.yesterday_satiety = 60
	_check(t.gate.applicant_count(3) == 4 + 2 + 1, "어제 포만 평균 60↑ +1 (3일 기본 4)")


## C-024: 식당과 조리 · 날것 · 배탈 · 상함 · 식재창고
func _test_kitchen() -> void:
	var r: TerritoryRules = _rules2()
	var t := _flat()
	t.residents = 4
	_plain(t)
	var k: Kitchen = t.kitchen
	_check(t.book.add_new(1, "rescued")[0].satiety == t.rules.new_arrival_satiety, "새로 온 사람은 포만감 %d로 옴 (먼 길을 왔음)" % t.rules.new_arrival_satiety)
	# 날것: 음식이 없으면 과일 먼저 (탈 없음), 그다음 날생선 (배탈)
	t.food = 0
	t.logistics.add("fruit", 2)
	t.logistics.add("fish", 20)
	t.rules.raw_food = {"fruit": {"satiety": 15}, "fish": {"satiety": 20, "sick": 1.0}, "grain": {"satiety": 5}, "meat": {"satiety": 20, "sick": 1.0}}
	for p in t.book.people:
		p.satiety = 40
	t.work_until(t.minute + 60)
	_check(t.logistics.stock("fruit") == 0 and k.raw_eaten > 0 and k.sick_today > 0, "음식이 없으면 과일 → 날생선 (과일 %d · 날것 %d번 · 배탈 %d명)" % [t.logistics.stock("fruit"), k.raw_eaten, k.sick_today])
	var sick: Array = t.book.people.filter(func(p: Dictionary) -> bool: return t.book.is_sick(p))
	_check(not sick.is_empty() and not t.book.works_in(sick[0], "day") and sick[0].memories.any(func(m: Dictionary) -> bool: return m.text == "배탈" and m.value == -5),
		"배탈: 4시간 일 못 함 · 기분 −5 「배탈」")
	t.logistics.remove("fish", t.logistics.stock("fish"))  # 남은 날생선을 또 먹고 다시 배탈 나지 않게 (C-059: 재고가 하나라 곧바로 다시 먹음)
	t.work_until(t.minute + t.rules.sick_minutes + 10)
	_check(not t.book.is_sick(sick[0]), "4시간 지나면 다시 일함")
	# 시작 음식 (C-130): 세바스의 빵 8 (영주 집) + 곡식 15 → 1일 식당 + 요리사면 바로 귀리죽
	var ng := _flat()
	_check(ng.logistics.stock("grain") == 15 and int(ng.kitchen.dishes.get(Logistics.CASTLE, {}).get("sebas_bread", 0)) == 8, "새 게임: 곡식 15 · 영주 집 세바스의 빵 8 (곡식 %d · %s)" % [ng.logistics.stock("grain"), ng.kitchen.dishes_text()])
	var first_hall := _built(ng, "canteen", Vector2i(0, 0))
	ng.residents = 4
	_plain(ng)
	ng.book.set_job(ng.book.people[0], "owner", first_hall.uid)
	for q in ng.book.people:
		q.satiety = 95
	ng.work_until(ng.minute + 90)
	_check(ng.kitchen.made_ever.has("porridge") and ng.logistics.stock("grain") < 15, "1일 식당 + 요리사 → 시작 곡식으로 귀리죽 (곡식 %d 남음)" % ng.logistics.stock("grain"))
	# 조리: 식당 + 요리사 → 생선을 가져와 구운 생선
	var c := _flat()
	var hall := _built(c, "canteen", Vector2i(0, 0))
	c.residents = 4  # _built이 50명으로 늘림 → 4명으로
	_plain(c)
	c.food = 0
	var cook: Dictionary = c.book.people[0]
	c.book.set_job(cook, "owner", hall.uid)
	for q in c.book.people:
		q.satiety = 95  # 날생선을 먹지 않게 (요리가 먼저)
	c.logistics.add("fish", 10)
	c.work_until(c.minute + 150)
	_check(c.kitchen.made_ever.has("grilled_fish") and c.logistics.stock("fish") < 10 and c.kitchen.store_total(int(hall.uid)) >= 1, "요리사가 창고에서 생선을 가져와 구운 생선을 만듦 (생선 %d 남음, 음식 %s)" % [c.logistics.stock("fish"), c.kitchen.dishes_text()])
	# 고르기: 2레벨이면 생선 스튜 (포만감 35)가 먼저, 한 음식이 절반을 넘으면 다음 것, 넉넉하면 쉼
	hall.level = 2
	c.kitchen.dishes.clear()
	c.logistics.add("grain", 10)
	_check(String(c.kitchen.choose_recipe(hall).get("id", "")) == "fish_stew", "2레벨: 만들 수 있는 것 중 포만감이 가장 큰 생선 스튜")
	c.kitchen.dishes[int(hall.uid)] = {"fish_stew": 4}
	_check(String(c.kitchen.choose_recipe(hall).get("id", "")) != "fish_stew", "한 음식이 절반을 넘으면 다음 음식")
	# 목표량 (C-130): 이 건물 음식이 목표에 닿으면 쉼 · 상한보다 크게 못 정함 · 새로 지으면 30
	var kc: Kitchen = c.kitchen
	_check(kc.target_mode(hall) == "day1" and kc.target(hall) == maxi(c.book.people.size() * 2, c.rules.dish_target_min) and kc.menu(hall).size() == 8 and kc.unlocked(hall).size() == 8, "식당: 새로 지으면 목표 1일치 (사람 × 2, C-307) · 메뉴 8가지 (2레벨이면 다 열림)")
	hall.erase("cooking")  # 앞 조리가 남아 있으면 「만드는 중」
	kc.set_target(hall, 10)
	kc.dishes[int(hall.uid)] = {"porridge": 10}
	_check(kc.choose_recipe(hall).is_empty() and kc.status_line(hall) == "목표에 닿아 쉼" and kc.badge(hall) == "✓", "목표 10 → 10인분에서 쉼 · 머리 ✓")
	kc.dishes[int(hall.uid)] = {"porridge": 4}
	_check(not kc.choose_recipe(hall).is_empty() and kc.badge(hall) == "4/10", "목표보다 적으면 다시 만듦 · 머리 「4/10」")
	kc.set_target(hall, 999)
	_check(kc.target(hall) == kc.cap(hall) and kc.cap(hall) == 120, "목표를 상한보다 크게 → 상한 (2레벨 120)으로 잘림")
	kc.set_target(hall, 30)
	kc.dishes.clear()
	kc.toggle_menu(hall, "fish_stew")
	_check(String(kc.choose_recipe(hall).get("id", "")) not in ["fish_stew", ""] and not Kitchen.menu_on(hall, "fish_stew"), "메뉴 끄기 → 생선 스튜를 안 만듦")
	kc.toggle_menu(hall, "fish_stew")
	# 2레벨 새 메뉴: 고기 · 곡식 → 고기 스튜 / 고기 · 과일만 → 과일 소스 고기
	c.logistics.remove("fish", c.logistics.stock("fish"))
	c.logistics.add("meat", 5)
	_check(String(kc.choose_recipe(hall).get("id", "")) == "meat_stew", "2레벨 고기 · 곡식 → 고기 스튜 (%s)" % kc.choose_recipe(hall).get("id", ""))
	c.logistics.remove("grain", c.logistics.stock("grain"))
	c.logistics.add("fruit", 5)
	_check(String(kc.choose_recipe(hall).get("id", "")) == "fruit_glazed_meat", "2레벨 고기 · 과일만 → 과일 소스 고기")
	var stew: Dictionary = kc.menu(hall).filter(func(rec: Dictionary) -> bool: return rec.id == "meat_stew")[0]
	_check(kc.lacking(stew) == "곡식", "재료가 없는 메뉴는 「(곡식 없음)」")
	hall.level = 1
	c.logistics.remove("meat", c.logistics.stock("meat"))
	_check(String(kc.choose_recipe(hall).get("id", "")) == "fruit_compote" and kc.unlocked(hall).size() == 4, "1레벨 과일만 → 과일 졸임 (1레벨 메뉴 4가지)")
	hall.level = 2
	# 빵집 메뉴: 1레벨 빵 · 과일 빵, 2레벨 생선 파이 · 고기 파이 (60분)
	var oven: Dictionary = {"uid": c.next_uid, "id": "bakery", "pos": Vector2i(4, 4), "days_left": 0, "assigned": "", "level": 1, "upgrading": false}
	c.next_uid += 1
	c.buildings.append(oven)
	c.logistics.add("flour", 4)
	kc.dishes.clear()
	_check(kc.unlocked(oven).size() == 2 and String(kc.choose_recipe(oven).get("id", "")) == "fruit_bread", "빵집 1레벨 밀가루 + 과일 → 과일 빵 (빵과 포만감 같음, 기분 큰 쪽)")
	c.logistics.remove("fruit", c.logistics.stock("fruit"))
	_check(String(kc.choose_recipe(oven).get("id", "")) == "bread" and int(kc.dish("bread").satiety) == 30 and int(kc.dish("bread").get("mood", 0)) == 0, "밀가루만 → 빵 (포만감 +30 · 기분 없음)")
	oven.level = 2
	c.logistics.add("meat", 2)
	var pie: Dictionary = kc.choose_recipe(oven)
	_check(String(pie.get("id", "")) == "meat_pie" and int(pie.get("minutes", 0)) == 60, "빵집 2레벨 밀가루 + 고기 → 고기 파이 60분")
	c.logistics.remove("meat", c.logistics.stock("meat"))
	c.buildings.erase(oven)
	c.logistics.add("grain", 10)
	# 같은 음식 3번 연속 → 「또 귀리죽이야」
	var p: Dictionary = c.book.people[1]
	c.kitchen.dishes[int(hall.uid)] = {"porridge": 10}
	for i in 3:
		p.satiety = 10
		c.kitchen.eat(p, {"kind": "dish", "uid": int(hall.uid)})
	_check(p.memories.any(func(m: Dictionary) -> bool: return m.text == "또 귀리죽이야" and m.value == -2), "같은 음식 3번 연속 → 「또 귀리죽이야 −2」")
	c.kitchen.dishes[int(hall.uid)] = {"fish_stew": 1}
	c.kitchen.eat(p, {"kind": "dish", "uid": int(hall.uid)})
	_check(p.memories.any(func(m: Dictionary) -> bool: return m.text == "따뜻한 스튜" and m.value == 3), "생선 스튜 → 기분 +3 「따뜻한 스튜」 (하루)")
	# 상함 (C-059: 식재창고 없음): 생선은 하루 지나면 상함
	var s := _flat()
	s.food = 999
	s.logistics.add("fish", 5)
	_check(s.kitchen.spoil_check().is_empty(), "새벽에 장부에 올림 (어제 들어온 것), 아직 안 상함")
	s.day += 1
	var lines: Array[String] = s.kitchen.spoil_check()
	_check(s.logistics.stock("fish") == 0 and not lines.is_empty() and lines[0].contains("상했습니다"), "생선 5는 하루 지나면 상함 (%s)" % [lines])
	s.logistics.add("fish", 5)  # 아침 문장엔 한 번만 (하루 보고에는 다시 안 넣음: 다음 새벽에 또 나오지 않게)
	s.kitchen.spoil_check()
	s.day += 1
	var morning: Array[String] = s.start_day()
	_check(morning.filter(func(l: String) -> bool: return l.contains("상했습니다")).size() == 1 and not s._day_report.any(func(l: String) -> bool: return l.contains("상했습니다")), "상한 음식 줄은 아침 문장에 한 번만 (하루 보고에는 없음)")
	# 저장 · 불러오기
	c.kitchen.dishes[int(hall.uid)] = {"roast": 3}
	hall.cooking = {"dish": "porridge", "left": 12.0}
	var copy := TerritoryLogic.from_dict(c.map, c.rules, JSON.parse_string(JSON.stringify(c.to_dict())))
	_check(copy.kitchen.store_total(int(hall.uid)) == 3 and copy.by_uid(hall.uid).get("cooking", {}).get("dish", "") == "porridge" and copy.kitchen.made_ever.has("grilled_fish"),
		"저장: 음식 · 조리 중 · 만든 적 있는 음식")
	# 저장: 목표 · 끈 메뉴 (C-130) / 옛 저장: 빵집 빵 → 빵, 빵집 주문은 버리고 목표 30
	kc.set_target(hall, 15)
	kc.toggle_menu(hall, "porridge")
	var oven2 := _put_building(c, "bakery", Vector2i(12, 12))
	var saved: Dictionary = JSON.parse_string(JSON.stringify(c.to_dict()))
	for b: Dictionary in saved.buildings:
		if int(b.uid) == int(oven2.uid):
			b["craft"] = {"mode": "count", "goal": 3, "done": 0, "told": true}
	saved.kitchen.dishes[str(oven2.uid)] = {"bakery_bread": 4}
	var copy2 := TerritoryLogic.from_dict(c.map, c.rules, saved)
	var hall2: Dictionary = copy2.by_uid(hall.uid)
	var oven3: Dictionary = copy2.by_uid(oven2.uid)
	_check(copy2.kitchen.target(hall2) == 15 and not Kitchen.menu_on(hall2, "porridge") and Kitchen.menu_on(hall2, "roast"), "저장 → 불러오기: 목표 15 · 끈 메뉴")
	_check(int(copy2.kitchen.dishes.get(int(oven2.uid), {}).get("bread", 0)) == 4 and not oven3.has("craft") and copy2.kitchen.target_mode(oven3) == "day1",
		"옛 저장: 빵집 빵 → 빵 4 · 빵집 주문은 버림 · 목표 1일치")
	r = r


## C-027: 1일 첫 텃밭 4시간 · 10:00 「지붕」 · 14:00 늦은 지원자 · 처음 빈 땅
func _test_first_minutes() -> void:
	var t := _flat()
	t.first_days = true
	t.day = 1
	t.rules.migrate_per_day = 0
	_rich(t)
	t.food = 999
	var grain: int = t.logistics.stock("grain")
	t.place("farm", Vector2i(0, 0))
	_deliver(t)
	_check(t.logistics.stock("grain") == grain, "1일 첫 농장 완공: 곡식 자루 없음 (C-130: 시작 곡식으로)")
	var grain2: int = t.logistics.stock("grain")
	t.place("farm", Vector2i(8, 0))
	_deliver(t)
	_check(t.logistics.stock("grain") == grain2, "두 번째 농장은 곡식 없음")
	# 10:00 노숙자 「지붕」 (_flat은 집이 없어 모두 노숙)
	var lines: Array[String] = t.work_until(t.rules.roof_minute + 10)
	_check(t.roof_wish > 0 and lines.any(func(l: String) -> bool: return l.contains("지붕 밑에서 자고 싶어요")), "10:00 노숙자 한 명이 「지붕 밑에서 자고 싶어요」")
	var who: Dictionary = t.book.by_id(t.roof_wish)
	var hut := _put_building(t, "hovel", Vector2i(16, 0))
	t.book.set_home(who, hut.uid)
	t.work_until(t.minute + 20)
	_check(t.roof_wish == -1 and who.memories.any(func(m: Dictionary) -> bool: return m.text == "지붕이 생김" and m.value == t.rules.roof_mood), "집이 생기면 「고맙습니다」 · 기분 +5 「지붕이 생김」")
	# 14:00 늦은 지원자: 어른이 더 많은 성별의 반대 · 벌목 솜씨
	var men: int = t.book.people.filter(func(p: Dictionary) -> bool: return p.gender == "m").size()
	t.work_until(t.rules.late_applicant_minute + 10)
	var late: Dictionary = t.gate.applicants[-1] if not t.gate.applicants.is_empty() else {}
	_check(t.late_done and not late.is_empty() and late.person.gender == ("f" if men * 2 > t.book.people.size() else "m") and late.person.skills.has("wood"),
		"14:00 늦게 도착한 지원자 (성별 %s · 벌목 솜씨)" % [late.get("person", {}).get("gender", "?")])
	# 처음 빈 땅: 세바스 한 줄
	t.map.rows[10] = "F" + t.map.rows[10].substr(1)
	t.clear_cell_now(Vector2i(0, 10))
	var got: Array[String] = t.take_events()
	_check(t.first_clear_done and got.any(func(l: String) -> bool: return l.contains("땅이 생겼습니다")), "처음 빈 땅 → 「땅이 생겼습니다」 (반짝임 없음, C-250)")
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.late_done and copy.first_clear_done and copy.roof_wish == -1, "저장: 1일 장면 끝난 표시")


## C-032: 와인 9병 · 영주 굶주림 단계 · 참지 못한 밤
func _test_lord_hunger() -> void:
	var real: TerritoryRules = load("res://data/territory/rules.tres")
	_check(real.start_blood == 9, "시작 피(와인) 9: 하루 3 → 3일 18:00 마지막 3을 먹고 0")
	var t := _flat()
	t.blood = 0
	_check(t.hunger_pct() == 0 and t.next_hunger_pct() == 15, "안 굶은 날: 새벽 글 없음 · 해 질 녘 글 −15%")
	_check(t.lord_meal_result(false) == 15 and t.lord_hunger_days == 1, "1일째 굶음: 그 밤 −15%")
	_check(t.hunger_pct() == 15 and t.next_hunger_pct() == 30, "1일 굶은 뒤 글: 새벽 −15% · 해 질 녘 −30%")
	_check(t.lord_meal_result(false) == 30 and t.lord_thirsty(), "이틀 연속: −30% · 목마른 영주")
	_check(t.hunger_pct() == 30 and t.next_hunger_pct() == 45 and t.hunger_pct(9) == 45, "이틀 굶은 뒤 글: 새벽 −30% · 해 질 녘 −45% (그 뒤로도 −45%)")
	_check(t.lord_meal_result(true) == 0 and t.lord_hunger_days == 0, "먹으면 0일로")
	t.lord_hunger_days = 2
	t.minute = t.rules.hunger_event_minute
	var lines: Array[String] = []
	t._hunger_check(lines)
	_check(t.hunger_pending() and not lines.is_empty(), "사흘째 굶을 날 14:00: 「참지 못한 밤」 (%s)" % [lines])
	var sus: int = t.suspicion
	t.answer_hunger("resist")
	_check(t.suspicion == sus + 5 and t.lord_meal_result(false) == 45, "참는다: 의심 +5 · 그 밤 −45%")
	var b := _flat()
	b.blood = 0
	b.lord_hunger_days = 2
	b.minute = b.rules.hunger_event_minute
	b._hunger_check(lines)
	var victim: Dictionary = b.book.by_id(int(b.hunger_event.person))
	var fat: int = int(victim.fatigue)
	b.answer_hunger("bite")
	_check(b.blood == 10 and b.suspicion == _up(b, 20) and int(victim.fatigue) == mini(fat + 40, 100) and victim.memories.any(func(m: Dictionary) -> bool: return m.text == "영주님이…" and m.value == -15),
		"문다: 피 +10 · 의심 +20 · 그 사람 피로 +40 · 기분 −15 「영주님이…」")
	_check(not b.hunger_pending() and b.answer_hunger("bite") == "", "하루 한 번")
	var copy := TerritoryLogic.from_dict(b.map, b.rules, JSON.parse_string(JSON.stringify(b.to_dict())))
	_check(copy.lord_hunger_days == 2 and String(copy.hunger_event.choice) == "bite", "저장: 굶은 날 · 오늘 사건")


func _test_ranges() -> void:
	var t := _flat()
	t.food = 999
	var house := _built(t, "house", Vector2i(0, 0))
	_built(t, "canteen", Vector2i(6, 0))
	t.residents = 10
	_plain(t)
	t.book.assign_homes()
	var p: Dictionary = t.book.people[0]
	_check(p.home == house.uid, "주거지가 생기면 성에서 주거지로 이사")
	_check(not t.book.mood_reasons(p).any(func(r: Dictionary) -> bool: return String(r.text).contains("식당")), "식당 옆 집도 기분 이유에 식당 줄 없음 (C-109)")
	var g := _flat()
	g.food = 999
	_built(g, "house", Vector2i(0, 0))
	g.residents = 10
	_plain(g)
	_rich(g)
	g.place("gallows", Vector2i(6, 0))
	g.advance_day()
	var q: Dictionary = g.book.people[0]
	var after_gallows: int = g.rule_scale
	_check(g.fear_applied.size() == 1 and after_gallows <= -6 and not g.book.mood_reasons(q).any(func(r: Dictionary) -> bool: return String(r.text).contains("교수대")),
		"교수대 완공: 저울 −10 (그날 새벽 이동 포함 %d), 옆 집 기분은 그대로 (C-109, C-157)" % after_gallows)
	g.advance_day()
	_check(g.rule_scale >= after_gallows and g.rule_scale <= after_gallows + 3, "저울은 한 번만 (하루 이동만 %d → %d)" % [after_gallows, g.rule_scale])
	var before_demolish: int = g.rule_scale
	g.demolish(g.buildings[-1].uid)
	_check(g.rule_scale == before_demolish + 10, "교수대 철거: 저울 +10")


func _test_fatigue() -> void:
	var t := _flat()
	t.food = 999
	var b := _built(t, "tax_office", Vector2i(0, 0))
	_built(t, "barracks_rest", Vector2i(8, 0))
	t.companions = {"tax_officer": {"level": 1, "fatigue": 50}, "hunter": {"level": 1, "fatigue": 50}}
	t.assign("tax_officer", b.uid)
	t.advance_day()
	_check(t.companions.tax_officer.fatigue == 65 and t.companions.hunter.fatigue == 0, "감독하면 피로 +15, 숙소에서 쉬면 −60 (C-052)")


func _test_save() -> void:
	var t := _flat()
	_built(t, "house", Vector2i(0, 0))
	t.cleared["3,3"] = true
	t.items["hide"] = 2
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.buildings.size() == 2 and copy.buildings[-1].pos == Vector2i(0, 0) and copy.cleared.has("3,3") and copy.items.hide == 2,
		"저장 → 불러오기 (JSON)")


func _test_run_link() -> void:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	var t: TerritoryLogic = run.territory
	t.gate.arrive_wanderers()  # 1일 떠돌이는 불러야 옴 (C-076)
	t.gate.accept_wanderers()  # 1일 아침 떠돌이 3명
	_check(t != null and t.residents == 3 and not run.roster().has("blacksmith") and run.prologue and run.territory_day() == 1 and t.day == 1 and t.first_days and run.next_night_day() == 1,
		"필드 런은 1일 낮(영지)부터, 떠돌이 3명·동료 없음 → 첫 사냥은 1일 밤 (C-064)")
	run.leave_territory()
	_check(not run.prologue and run.current_day() == 1 and run.tutorial_step() == 1, "출발 → 1일 밤 (튜토리얼 밤 1)")
	run.depart()
	run.depart()
	_check(run.tonight_party_ids() == ["lord"] and run.fatigue.is_empty(), "면접에서 안 받았으면 첫 밤은 영주 혼자 (볼크 · 마르타는 갈림길 면접으로, C-020 ⑥)")
	var field := FieldLogic.new(load("res://data/field/black_forest.tres"), load("res://data/field/rules.tres"), 3)
	field.recruit_points = run.recruit_points()
	_check(field.recruit_points.is_empty(), "필드 모닥불에 숨은 동료 없음 (볼크는 2일 갈림길 면접)")
	run.recruit("blacksmith")  # 관리인는 밤 기한 구출로 (C-099 ⑤, _test_rescues)
	run.recruit("cook")
	t.day = 1
	_check(run.tonight_party_ids() == ["lord"], "C-099: 감독은 전투에 안 나감 · 길드가 없으면 영주 혼자 (%s)" % [run.tonight_party_ids()])
	field.party_ids = run.tonight_party_ids()
	var joined_copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(joined_copy.recruited == ["blacksmith", "cook"] and joined_copy.companion_roster().has("cook"), "저장: 합류한 관리인")
	var lonely := RunState.new(load("res://data/run/stage1_field.tres"))
	lonely.start()
	lonely.leave_territory()
	lonely.rest_night()
	_check(not lonely.roster().has("blacksmith") and lonely.last_night.joined.is_empty(), "면접에서 안 받으면 볼크는 새벽에 찾아오지 않음")
	field.loot = {"blood": 100, "gold": 30, "wood": 8, "stone": 2, "meat": 2, "hide": 1, "residents": 3, "potion_small": 1}
	run.end_field_night(field)
	_check(t.blood == 100 and t.gold == t.rules.start_gold + 30 and t.wood == t.rules.start_wood + 8 and t.stone == t.rules.start_stone + 2 and t.food == t.rules.start_bread and t.logistics.stock("meat") == 6, "피(상한 100까지, C-022)·금화는 바로, 나무·돌은 창고 (60칸), 식량은 급식소가 없어 땅 더미 (피 %d 금화 %d 나무 %d 돌 %d 식량 %d, C-021)" % [t.blood, t.gold, t.wood, t.stone, t.food])
	var portal: Vector2i = t.logistics.portal_door()
	_check(t.logistics.stock("meat") >= 6 and t.kitchen.store_total(Logistics.CASTLE) == t.rules.start_bread, "고기 2 → 고기 재료 6은 바로 자원에, 세바스의 빵 8인분 그대로 (C-024 · C-059, 포탈 %s)" % portal)
	_check(t.residents == 6 and t.items.get("hide") == 1 and run.inventory.potion_small == 4, "길 잃은 사람 → 영지민 +3 (3 → 6), 가죽 → 영지 재료, 포션 → 소지품")

	run.night_index = 3
	run.recruit("hunter")  # 리라 · 핀치 = 구해 온 감독 (C-099 ⑤)
	run.recruit("tax_officer")
	for unit_id: String in ["tax_officer", "hunter", "blacksmith", "cook"]:
		run.sup_traits[unit_id] = []  # 무작위 감독 특성 (C-099)이 피로 · 효율을 바꾸지 않게
	run.sync_companions_to_territory()
	t.day = 7  # 감찰 뒤 (처음 3일 잠금이 풀림)
	t.unlocks.open_all()  # 건물 잠금 없이 (C-148)
	_rich(t)
	t.residents = 40
	t.buildings.clear()
	var o: Vector2i = t.map.legacy_offset  # 256 지도: 옛 본 분지가 가운데 (C-010)
	var shop := _shop(t, o + Vector2i(62, 26))  # C-178: 성벽 지도 96×60
	_check(t.place("tax_office", o + Vector2i(56, 26)) and t.place("hunting_lodge", o + Vector2i(56, 32)), "성 옆 빈 땅에 징세소·사냥막")
	t.buildings.erase(shop)  # 아래는 징세소 · 사냥막만 봄
	for b in t.buildings:
		b.days_left = 0
	t.assign("tax_officer", t.buildings[0].uid)
	t.assign("hunter", t.buildings[1].uid)
	_check(run.enemy_sight_penalty() == 1, "리라가 사냥막에: 다음 밤 적 시야 -1칸")
	var gold: int = t.gold
	var night := FieldLogic.new(load("res://data/field/black_forest.tres"), load("res://data/field/rules.tres"), 4)
	night.loot = {"gold": 100}
	run.end_field_night(night)
	_check(t.gold == gold + 110, "핀치가 징세소에: 밤에 얻은 금화 +10%")
	run.fatigue["tax_officer"] = 50
	run.run_day()
	_check(run.fatigue.tax_officer == 65, "낮에 감독하면 피로 +15가 런에 반영")
	var copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(copy.territory.buildings.size() == 2 and copy.territory.buildings[0].assigned == "tax_officer" and copy.fatigue.tax_officer == 65, "저장 → 불러오기: 영지·배치·피로")


func _test_upgrade() -> void:
	var t := _flat()
	t.rules.critical_per_efficiency = 0.0
	var lodge := _built(t, "hunting_lodge", Vector2i(0, 0))
	t.buildings.append({"uid": 9901, "id": "hunters_guild", "pos": Vector2i(-100, -100), "days_left": 0, "level": 1, "assigned": "", "ruin": ""})
	_check(t.upgrade_block_reason(lodge.uid) == "길드 2레벨이 있어야 합니다", "업그레이드 조건 (C-184): 사냥막 2레벨은 길드 2레벨 (%s)" % t.upgrade_block_reason(lodge.uid))
	t.buildings[-1].level = 3
	t.gold = 100
	t.wood = 100
	t.stone = 100
	_check(t.upgrade_block_reason(lodge.uid).begins_with("가죽 부족"), "2레벨: 밤 재료(가죽 3) 없으면 못 올림 (%s)" % t.upgrade_block_reason(lodge.uid))
	t.items["hide"] = 3
	var cost: Dictionary = t.upgrade_cost(lodge)
	_check(cost == {"gold": 30, "plank": 16, "brick": 6, "hide": 3}, "비용: 금화 15 · 나무 16 · 돌 6 × 2 → 금화 30 · 판자 16 · 벽돌 6 (업그레이드는 가공 재료, C-021 · 배율 C-334) + 가죽 3 (%s)" % cost)
	var plank: int = t.plank
	_check(t.upgrade(lodge.uid) and t.available("hide") == 0 and t.plank == plank - 16 and t.under_construction() == 1,
		"업그레이드 주문: 금화 30 · 판자 16 · 벽돌 6 · 가죽 3을 바로 냄 (C-059), 현장 1곳")
	t.residents = 10
	_plain(t)
	t.hunters = [{"id": "h", "star": 1, "doing": "lodge", "post": lodge.uid}] as Array[Dictionary]  # 사냥막은 모험가만 (C-195)
	t.food = 100
	var yield1: float = float(t.daily_yield(lodge).get("meat", 0.0))
	t.book.people[-1].fatigue = 0
	t.advance_day()
	t.book.people[-1].fatigue = 0  # 피로 단계 (C-052) 빼고 레벨 효과만 비교
	_check(lodge.level == 2, "건축공이 15분 지으면 레벨이 오름")
	var yield2: float = float(t.daily_yield(lodge).get("meat", 0.0))
	_check(yield1 > 0.0 and is_equal_approx(yield2, yield1 * 1.2), "2레벨 사냥막: 작업 시간 ÷ 1.2 → 모험가 한 사람 산출 +20%% (%.1f → %.1f)" % [yield1, yield2])
	_check(t.night_bonuses() == ["sight_minus_10"], "밤 보너스: 적 시야 -10%")
	t.items["hide"] = 9
	t.items["ash_fur"] = 1
	_rich(t)
	_check(t.upgrade_block_reason(lodge.uid) == "3레벨은 영지 2단계부터", "3레벨은 영지 2단계부터")
	t.stage = 2
	_check(t.upgrade(lodge.uid), "영지 2단계: 3레벨 (가죽 5 + 잿빛 털 1)")
	_deliver(t)
	t.advance_day()
	_check(t.night_bonuses() == ["sight_minus_10", "cards_ready"] and t.upgrade_block_reason(lodge.uid) == "최고 레벨", "3레벨: 보너스 둘 다, 더는 못 올림")
	var tax := _built(t, "tax_office", Vector2i(8, 0))
	_check(t.upgrade_cost(tax) == {"gold": 40, "plank": 16, "brick": 24}, "징세소 2레벨: 건설비 (금화 20 · 판자 8 · 벽돌 12) × 2 (C-191 · C-334, %s)" % t.upgrade_cost(tax))


func _test_artisans() -> void:
	var t := _flat()
	t.rules = t.rules.duplicate()
	t.book.add_new(3, "migrant")
	var p: Dictionary = t.book.people[0]
	p.skills = {"smith": 1}
	p.traits = []
	var smelter: Dictionary = _hut(t, "smelter", Vector2i(1, 1), [p])
	# C-330: ★은 올라가지 않음 — 30일 일해도 솜씨 그대로, 새벽 보고에 솜씨 줄 없음
	t.food = 9999
	var base2: Dictionary = t.book.people[1]  # 30일 사이 떠나는 사람이 있어도 되게 먼저 잡아 둠
	var three: Dictionary = t.book.people[2]
	var day0: int = t.day
	var grown: Array[String] = []
	for i in 30:
		grown.append_array(t.advance_day())
	t.day = day0
	_check(int(p.skills.smith) == 1 and not p.has("exp") and String(p.get("grade", "")) == "" and not grown.any(func(l: String) -> bool: return l.contains("숙련공이 됐습니다") or l.contains("달인이 됐습니다")), "칸에서 30일: 솜씨 ★1 그대로 · 경험 · 직함 · 보고 줄 없음")
	# 도제 제도 · 스승: ★1 · ★2의 일 속도 ×1.2, 둘 다면 곱하되 ★3 값 (×2)까지
	base2.skills = {"smith": 2}
	three.skills = {"smith": 3}
	_check(is_equal_approx(t.book.star_speed(p, "smith", smelter), 1.0) and is_equal_approx(t.book.star_speed(base2, "smith", smelter), 1.5), "덤 없음: ★1 ×1 · ★2 ×1.5")
	t.edict_set.home.assign(["apprenticeship"])
	_check(is_equal_approx(t.book.star_speed(p, "smith", smelter), 1.2) and is_equal_approx(t.book.star_speed(base2, "smith", smelter), 1.8) and is_equal_approx(t.book.star_speed(three, "smith", smelter), 2.0), "도제 제도: ★1 ×1.2 · ★2 ×1.8 · ★3은 그대로 ×2")
	t.companions["teacher"] = {"level": 1, "fatigue": 0, "traits": ["mentor"]}
	t.assign("teacher", int(smelter.uid))
	_check(is_equal_approx(t.book.star_speed(p, "smith", smelter), 1.44) and is_equal_approx(t.book.star_speed(base2, "smith", smelter), 2.0), "도제 제도 + 스승: ★1 ×1.44 · ★2는 ★3 값 ×2에서 잘림 (%s)" % t.book.star_speed(base2, "smith", smelter))
	t.edict_set.home.clear()
	_check(is_equal_approx(t.book.star_speed(p, "smith", smelter), 1.2) and is_equal_approx(t.book.star_speed(p, "smith", {}), 1.2) and is_equal_approx(t.book.star_speed({"name": "세바스"}, "smith", smelter), 1.0), "스승만: ×1.2 (앉은 건물로도 셈) · 영지민이 아니면 덤 없음")
	t.unassign("teacher")
	t.companions.erase("teacher")
	# 장인 포로: 「?」 → 다음 날 공개 → 설득 → 영지민 장인
	t.castle.add_artisan_prisoner("forge_master")
	var q: Dictionary = t.castle.prisoners[-1]
	_check(String(q.name).ends_with("「?」") and t.artisan_kinds().has("forge_master"), "장인 포로는 「?」, 한 종류 한 명 (이미 있음으로 셈)")
	t.day += 1
	t.castle.reveal_artisans()
	_check(String(q.name) == "드워프 화덕장이", "하루 지나면 정체 공개")
	t.rules.persuade_base = 1.0
	t.castle.prisoner_action(int(q.id), "persuade")
	var master: Dictionary = t.book.people[-1]
	_check(t.castle.prisoners.is_empty() and master.artisan == "forge_master" and int(master.skills.smith) == 5 and master.race == "dwarf" and t.book.rank_label(master) == "★5 장인"
		and t.book.grade_text(master) == "장인 ★5 · 드워프 화덕장이 · 명품", "설득 → 영지민 장인 (드워프 · 대장일 ★5 · 「★5 장인」, C-258)")
	t.book.seat(master, int(smelter.uid))
	_check(is_equal_approx(t.masterwork(smelter), 1.0) and t.book.master_of(smelter) == master, "맞는 건물(제련소)에 앉으면 명품")
	t.steel = 0
	t.logistics._produce_one(smelter, "day")
	_check(t.steel == 2, "명품 제련소: 강철 ×2 (%d)" % t.steel)
	t.advance_day()
	_check(int(p.skills.smith) == 1 and t.book.grade_text(p) == "보통", "장인 밑에서 일해도 ★은 그대로 (배운 장인 없음, C-330)")
	t.book.set_job(master, "")
	_check(is_equal_approx(t.masterwork(smelter), 0.0), "데려온 장인이 자리를 뜨면 명품 없음")
	# 설계도
	var silk: int = t.logistics.stock("shadow_silk")
	_check(t.build_lock("bat_nest").contains("설계도") and t.unlocks.announce.is_empty() and t.grant_blueprint(t.rng, "bat_nest") == "bat_nest" and t.build_lock("bat_nest") == "", "설계도를 얻으면 그 건물이 열림 (영지에 하나)")
	_check(t.logistics.stock("shadow_silk") == silk + 3 and t.last_blueprint_bonus == " + 그림자 비단 3", "C-173: 박쥐 둥지 설계도 + 그림자 비단 3 (%s)" % t.last_blueprint_bonus)
	t.blueprints.erase("bat_nest")
	t.grant_blueprint(t.rng, "bat_nest")
	_check(t.logistics.stock("shadow_silk") == silk + 3 and t.blueprint_bonus_text("bat_nest") == "", "같은 설계도를 또 얻으면 재료는 안 늚")
	var rune: int = t.logistics.stock("rune_stone")
	var stone: int = t.logistics.stock("mana_stone")
	t.grant_blueprint(t.rng, "portal")
	_check(t.logistics.stock("rune_stone") == rune and t.logistics.stock("mana_stone") == stone and t.blueprint_bonus("portal").is_empty(), "포탈 설계도는 재료 없음")
	t.grant_blueprint(t.rng, "crossbow_tower")
	_check(t.last_blueprint_bonus == "", "마법 재료가 없는 설계도는 그대로")
	var copy := TerritoryLogic.from_dict(t.map, t.rules, t.to_dict())
	_check(copy.blueprint_mats.has("bat_nest"), "재료 받은 기록 저장")
	var cp: Dictionary = copy.book.by_id(int(p.id))
	_check(not cp.has("exp") and copy.blueprints.has("bat_nest"), "설계도 저장")
	# C-330 옛 저장: 저장된 ★은 그대로 굳고, 경험 · 특성 고르기 · 배운 장인 표시는 버림 (배운 장인은 ★5로 남되 명품 없음)
	var aged: Dictionary = t.to_dict()
	var learner: int = int(t.book.seated(int(smelter.uid))[0].id) if not t.book.seated(int(smelter.uid)).is_empty() else int(t.book.people[0].id)  # 30일 사이 p가 떠났을 수 있음
	for raw: Dictionary in aged.book.people:
		if int(raw.id) == learner:
			raw.skills = {"smith": 5}
			raw.exp = {"smith": 300}
			raw.heir = "forge_master"
			raw.trait_offer = ["sturdy", "chatty"]
	var aged_back := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(aged)))
	var ap: Dictionary = aged_back.book.by_id(learner)
	_check(int(ap.skills.smith) == 5 and not ap.has("exp") and not ap.has("heir") and not ap.has("trait_offer") and is_equal_approx(aged_back.masterwork(aged_back.by_uid(int(smelter.uid))), 0.0), "옛 저장의 배운 장인: ★5 그대로 · 명품 없음 · 경험 버림")
	# C-330: 장인의 공방은 숨긴 건물 — 불러오면 거두고 재료를 전부 돌려줌, 행상도 설계도를 안 팖
	var shop_t := _flat()
	_put_building(shop_t, "artisan_workshop", Vector2i(30, 30))
	var shop_cost: Dictionary = TerritoryLogic.building_data("artisan_workshop").cost()
	var had: Dictionary = {}
	for key: String in shop_cost:
		had[key] = shop_t.amount_of(key)
	var shop_back := TerritoryLogic.from_dict(shop_t.map, shop_t.rules, JSON.parse_string(JSON.stringify(shop_t.to_dict())))
	_check(TerritoryLogic.build_hidden("artisan_workshop") and not shop_back.buildings.any(func(b: Dictionary) -> bool: return b.id == "artisan_workshop") and not shop_cost.is_empty()
		and shop_cost.keys().all(func(key: String) -> bool: return shop_back.amount_of(key) == int(had[key]) + int(shop_cost[key])), "장인의 공방: 숨김 · 옛 저장에서 거두고 재료 %s 돌려받음" % shop_cost)
	# 옛 저장: 밤에 데려온 장인 ★4 → ★5 (C-258)
	var old: Dictionary = t.to_dict()
	for raw: Dictionary in old.book.people:
		if String(raw.get("artisan", "")) != "":
			raw.skills = {"smith": 4}
	var back := TerritoryLogic.from_dict(t.map, t.rules, old)
	_check(int(back.book.by_id(int(master.id)).skills.smith) == 5 and back.book.rank_label(back.book.by_id(int(master.id))) == "★5 장인", "옛 저장의 장인 ★4 → ★5")
	# 이름 옆 별이 붙은 사람 ⇔ 움막에서 −5 (모두)
	t.buildings.append({"uid": 9301, "id": "hovel", "pos": Vector2i(30, 30), "days_left": 0, "assigned": "", "level": 1, "upgrading": false})
	var same: bool = true
	for who in t.book.people:
		var home_was: int = int(who.home)
		who.home = 9301
		var poor: bool = t.book.place_reasons(who).any(func(x: Dictionary) -> bool: return String(x.text).ends_with("초라한 집") and int(x.value) == t.rules.home_paid_poor_mood)
		same = same and (poor == (t.book.rank_label(who) != ""))
		who.home = home_was
	_check(same, "이름 옆 별이 붙은 사람 ⇔ 움막에서 −5 (%d명 다)" % t.book.people.size())
	# 밤의 전리품 (C-054): 📐 설계도 · 👤 찾아온 사람
	var run := _field_run()
	run.edict_offer = PackedStringArray(["blueprint:lord_hall", "visitor:farm", "visitor:wood:crone"])
	_check(run.spoil_info("blueprint:lord_hall").name == "영주의 연회장 + 봉헌 촛농 3" and run.spoil_info("visitor:wood:crone").name == "숲의 노파", "전리품 글: 설계도 · 찾아온 장인")
	var before: int = run.territory.book.people.size()
	run.territory.stage = 2  # 연회장은 2단계 건물: 1단계에서는 설계도로도 안 나옴 (C-307)
	_check(run.pick_spoil("blueprint:lord_hall") and run.territory.blueprints.has("lord_hall"), "설계도 전리품 → 그 건물 열림")
	run.edict_offer = PackedStringArray(["visitor:wood:crone"])
	_check(run.pick_spoil("visitor:wood:crone") and run.territory.book.people.size() == before + 1 and run.territory.book.people[-1].artisan == "crone" and int(run.territory.book.people[-1].skills.wood) == 5, "찾아온 장인이 바로 영지민으로 (★5, C-258)")
	var drawn: int = 0
	for i in 40:
		run.rng.seed = i
		var v: String = run._random_visitor()
		drawn += 1 if v.get_slice_count(":") > 2 else 0
	_check(drawn > 0 and drawn < 20, "찾아온 사람은 가끔 장인 (%d/40)" % drawn)


func _test_night_bonuses() -> void:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.recruit("blacksmith")
	run.prologue = false
	var t: TerritoryLogic = run.territory
	t.stage = 2
	for id in ["smithy", "hospital", "canteen", "hunting_lodge", "barracks_rest", "gallows"]:  # C-022: 혈창고 → 병원
		t.buildings.append({"uid": t.next_uid, "id": id, "pos": Vector2i(0, 0), "days_left": 0, "assigned": "", "level": 3, "upgrading": false})
		t.next_uid += 1
	t.residents = 14
	var list: Array[String] = run.night_bonuses()
	_check(list.size() == 12, "1단계 건물 6개 × 3레벨 = 밤 보너스 12개 (%d)" % list.size())
	var encounter: EncounterData = run.make_field_encounter(["wolf", "wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST)
	var lord_base: UnitData = load("res://data/units/lord.tres")
	var logic := BattleLogic.from_encounter(encounter, run)
	var lord: BattleUnit = logic.get_lord()
	_check(lord.data.attack == lord_base.attack + 1 and lord.data.max_hp == roundi(lord_base.max_hp * 1.1), "대장간 공격력 +1, 식당 최대 HP +10%")
	logic.start()
	_check(lord.cooldowns.is_empty(), "사냥막 3레벨: 전투 시작 때 영주 카드가 모두 차 있음")
	_check(logic.units.all(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.PLAYER or u.has_status(BattleTypes.Status.WEAKEN)), "교수대 3레벨: 적 전원 약화")
	run.depart()
	_check(int(run.fatigue.get("blacksmith", 0)) == 0, "출정 피로 0 (C-052, 숙소 2레벨 보너스도 0)")
	_check(is_equal_approx(run.enemy_sight_scale(), 0.9), "사냥막 2레벨: 적 시야 ×0.9")


func _field_run() -> RunState:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.opening.skip()  # 서장 (C-139)을 건너뛰고 중간부터
	run.territory.gate.arrive_wanderers()  # 1일 떠돌이는 불러야 옴 (C-076)
	run.territory.gate.accept_wanderers()  # 1일 아침 떠돌이 3명
	run.recruit("blacksmith")
	run.prologue = false
	run.territory.rng.seed = 5
	run.rng.seed = 5
	run.recruit("blacksmith")  # 1일 밤 숲길 끝에서 찾았다고 침
	run.territory.unlocks.open_all()  # 규칙 테스트는 건물 잠금 없이 (C-148)
	return run


## C-055: 칙령 효과 · 태그 보너스 (cards.md 5장, card-list.md)
func _test_edict_effects() -> void:
	var run := _field_run()
	var t: TerritoryLogic = run.territory
	run.edict_set.wear(["iron_curfew"])
	_check(t.has_edict("iron_curfew"), "영지도 같은 칙령을 봄")
	run.edict_set.wear([])
	var scale0: int = t.rule_scale
	run.edict_set.wear(["iron_curfew"])
	t._edicts_new_day([] as Array[String])
	t._edicts_new_day([] as Array[String])
	_check(t.rule_scale == maxi(scale0 - 10, -100), "철의 통금: 처음 단 날 저울 −10, 한 번만 (%d → %d, C-157)" % [scale0, t.rule_scale])
	# 피 태그 2장: 피 +15%
	run.edict_set.wear(["sharp_fangs", "lord_of_thirst"])
	t.blood = 0
	run._deposit("blood", 20)
	_check(t.edict_blood(20) == 23 and t.blood == mini(23, t.blood_cap()), "피 태그 2장: 피 획득 +15%")
	# 전투: 송곳니 · 공포의 기운 · 차가운 눈빛 · 불사의 관 (밤에 한 번)
	run.edict_set.wear([])
	var plain: EncounterData = run.make_field_encounter(["wolf", "wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST)
	var atk_plain: int = BattleLogic.from_encounter(plain, run).get_lord().data.attack
	run.edict_set.wear(["sharp_fangs", "dread_aura", "undying_coffin"])
	var enc: EncounterData = run.make_field_encounter(["wolf", "wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST)
	_check(is_equal_approx(float(enc.edicts.get("sharp_fangs", 0)), 10.0) and enc.edicts.has("dread_aura") and enc.edicts.has("undying_coffin") and int(enc.edicts.tag_blood) == 2, "전투에 칙령 수치 · 태그 단계")
	var logic := BattleLogic.from_encounter(enc, run)
	logic.start()
	var enemies: Array = logic.units.filter(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.ENEMY)
	_check(enemies.all(func(u: BattleUnit) -> bool: return u.has_status(BattleTypes.Status.WEAKEN)), "공포의 기운: 전투 시작 적 전원 약화")
	var lord: BattleUnit = logic.get_lord()
	lord.take_damage(lord.hp + 50)
	logic._undying_coffin(lord)
	_check(lord.hp == maxi(floori(lord.data.max_hp * 0.3), 1) and logic.coffin_used, "불사의 관: 쓰러지면 HP 30%%로 (%d)" % lord.hp)
	run.record_battle(logic, enc)
	_check(run.has_edict("undying_coffin") and not run.make_field_encounter(["wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST).edicts.has("undying_coffin"), "불사의 관은 부서지지 않고 그 밤엔 다시 안 걸림")
	run._reset_night_edicts()
	_check(run.make_field_encounter(["wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST).edicts.has("undying_coffin"), "다음 밤엔 다시")
	# 갈증의 군주: 영지 피 50마다 +3%
	run.edict_set.wear(["lord_of_thirst"])
	t.blood = 100
	var atk: int = BattleLogic.from_encounter(run.make_field_encounter(["wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST), run).get_lord().data.attack
	_check(atk == roundi(atk_plain * 1.06), "갈증의 군주: 피 100 → 영주 공격력 +6%% (%d → %d)" % [atk_plain, atk])
	# 굶주린 밤: 그날 밤 첫 전투만 +20%
	run.edict_set.wear(["hungry_night"])
	t.blood = 0
	run.battles_tonight = 0
	var hungry: int = BattleLogic.from_encounter(run.make_field_encounter(["wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST), run).get_lord().data.attack
	run.battles_tonight = 1
	var later: int = BattleLogic.from_encounter(run.make_field_encounter(["wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST), run).get_lord().data.attack
	_check(hungry == roundi(atk_plain * 1.2) and later == atk_plain, "굶주린 밤: 첫 전투만 +20%% (%d · %d)" % [hungry, later])
	# 핏빛 계약: 영주 최대 HP −20% · 카드 재사용 −30%
	run.edict_set.wear([])
	var hp_plain: int = BattleLogic.from_encounter(plain, run).get_lord().data.max_hp
	run.edict_set.wear(["blood_pact"])
	var pact_logic := BattleLogic.from_encounter(run.make_field_encounter(["wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST), run)
	_check(pact_logic.get_lord().data.max_hp < hp_plain and is_equal_approx(pact_logic.edict_cooldown_cut(), 0.3), "핏빛 계약: 최대 HP ↓ · 재사용 −30%")
	# 밤 지도: 박쥐 떼 · 그림자 군주 · 새벽 지각생 · 피 냄새 맡는 개 · 관 밖의 새벽 · 그림자 4장
	run.edict_set.wear([])
	var base_night: NightMapLogic = run.make_night_map()
	run.edict_set.wear(["bat_swarm", "shadow_lord", "late_return", "blood_hound"])
	var night: NightMapLogic = run.make_night_map()
	_check(night.scout_left == base_night.scout_left + 1, "박쥐 떼: 박쥐 정찰 +1")
	_check(night.night_length == base_night.night_length + 60 and night.no_fog and night.map.sites.all(func(s: Dictionary) -> bool: return night.site_visible(String(s.id)) == (night.site_open(String(s.id)) and night.hidden_shown(String(s.id)))), "그림자 군주: 밤 +1시간 · 안개 없음 (숨은 칸만 빼고)")
	_check(night.sun_grace == 30 and night.scent_free, "새벽 지각생 30분 · 피 냄새 비용 0")
	run.edict_set.wear(["outside_dawn", "bat_swarm", "sebas_wit", "night_atlas"])
	night = run.make_night_map()
	_check(night.night_length == base_night.night_length + 120 + 60, "관 밖의 새벽 +2시간 · 그림자 4장 +1시간")
	var loaded: NightMapLogic = NightMapLogic.from_dict(night.to_dict(), night.rules)
	_check(loaded.night_length == night.night_length and loaded.sun_grace == night.sun_grace, "중단 저장에도 밤 길이 · 칙령 값")
	# 숨은 자리 여는 값 (C-176): 출발 때 영지 등불 · 강철 수 → 밤에 쓴 만큼 새벽에 영지에서 뺌
	run.territory.items["mana_lantern"] = 2
	var steel_before: int = run.territory.amount_of("steel")
	var stocked: NightMapLogic = run.make_night_map()
	_check(int(stocked.stock_have.get("mana_lantern", 0)) == 2 and int(stocked.stock_have.get("steel", -1)) == steel_before, "숨은 자리: 밤에 영지 등불 · 강철 수를 앎")
	night.stock_spent = {"mana_lantern": 1}
	# 밤의 지도책: 새로 밝힌 자리마다 이동 −1% (다음 밤부터)
	night.revealed = 5
	run.end_night_map(night)
	_check(int(run.territory.items.get("mana_lantern", 0)) == 1, "숨은 자리에 쓴 마석 등불 1개가 영지에서 빠짐")
	_check(is_equal_approx(run.edict_value("night_atlas"), 5.0) and is_equal_approx(run.make_night_map().move_mult, 0.95), "밤의 지도책: 5곳 → 이동 −5%")
	# 그림자 2장 · 세바스의 입담: 의심 사건 +10 → 절반 5 → −20% = 4
	run.edict_set.wear(["sebas_wit", "night_atlas"])
	t.suspicion = 0
	t.secret.add(10)
	_check(t.suspicion == _up(t, 8), "그림자 2장: 의심 +10 → +8 (그다음 보통 −10%%)")
	run.edict_set.wear(["night_atlas"])
	var plain_chance: float = t.secret.excuse_chance()
	run.edict_set.wear(["sebas_wit", "night_atlas"])
	_check(is_equal_approx(t.secret.excuse_chance(), minf(plain_chance + 0.2, 1.0)), "세바스의 입담: [둘러댐] 성공 +20%%p (C-057)")
	# 영지: 생산 배율 · 건설 시간 · 사혈 · 창고
	run.edict_set.home.assign(["night_workshop", "busy_hands", "golden_ledger"])
	run.edict_set.battle.clear()
	t.gold = 250
	_check(is_equal_approx(t.edict_production_mult(), 1.0 + (15 + 10 + 2 * 2) / 100.0), "번영 2장 +10%% · 밤샘 공방 +15%% · 황금 장부 금화 200 → +4%% (%.2f)" % t.edict_production_mult())
	_check(is_equal_approx(t.edict_build_mult(), 0.8), "부지런한 망치: 건설 −20%")
	run.edict_set.home.assign(["tithe_box", "benevolent_lord"])
	_check(is_equal_approx(t.edict_donation_mult(), 1.4), "헌금함 +20% · 자애로운 영주 +20% 사혈")


## C-297: 「둘 다」 칙령은 놓은 쪽 효과만 · 비어 있던 칙령과 태그 보너스
func _test_edict_sides() -> void:
	var run := _field_run()
	var t: TerritoryLogic = run.territory
	var B := CardData.Slot.BATTLE
	var H := CardData.Slot.HOME
	var attack: Callable = func() -> int: return BattleLogic.from_encounter(run.make_field_encounter(["wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST), run).get_lord().data.attack
	var put: Callable = func(battle: Array, home: Array) -> void:
		run.edict_set.battle.assign(battle)
		run.edict_set.home.assign(home)
	t.gold = 1000
	t.blood = 60
	put.call([], [])
	var atk: int = attack.call()
	put.call(["golden_ledger"], [])
	_check(attack.call() == roundi(atk * 1.1) and is_equal_approx(t.edict_production_mult(), 1.0), "황금 장부 전투 칸: 공격력 +10%%만 (%d → %d)" % [atk, attack.call()])
	put.call(["golden_ledger", "mirror_edict"], [])
	_check(attack.call() == roundi(atk * 1.2), "전투 칸의 거울 → 공격력도 두 번")
	put.call([], ["golden_ledger"])
	_check(attack.call() == atk and is_equal_approx(t.edict_production_mult(), 1.2), "황금 장부 영지 칸: 생산 +20%만")
	put.call(["blood_feast"], [])
	_check(attack.call() == roundi(atk * 1.08), "피의 연회 전투 칸: 공격력 +8%")
	put.call([], ["blood_feast"])
	_check(attack.call() == atk, "… 영지 칸: 공격력 그대로")
	put.call(["benevolent_lord"], [])
	t.rule_scale = 60
	_check(run.edict_battle_values().has("benevolent_lord") and is_equal_approx(t.edict_donation_mult(), 1.0), "자애로운 영주 전투 칸: 받는 피해만")
	put.call([], ["benevolent_lord"])
	_check(not run.edict_battle_values().has("benevolent_lord") and is_equal_approx(t.edict_donation_mult(), 1.2), "… 영지 칸: 사혈만")
	t.rule_scale = 0
	# 장인의 긍지: 밤의 장인의 명품 1 → 1.5 (배운 장인은 없음, C-330)
	var smelter: Dictionary = _hut(t, "smelter", Vector2i(0, 0), [t.book.people[0]])
	put.call([], ["artisan_pride"])
	_check(is_equal_approx(t.masterwork(smelter), 0.0), "장인의 긍지: 장인이 없으면 명품 0")
	t.book.people[0]["artisan"] = "forge_master"
	put.call([], ["artisan_pride"])
	_check(is_equal_approx(t.masterwork(smelter), 1.5), "진짜 장인은 1.5")
	# 길드 헌장: 그때 그때 셈, 최대 25%
	put.call([], ["guild_charter"])
	for p: Dictionary in t.book.people:
		p.skills = {"wood": 2}
	_check(is_equal_approx(t.edict_production_mult(), 1.0), "길드 헌장: ★3이 없으면 0")
	t.book.people[0].skills = {"wood": 3}
	t.book.people[1].skills = {"smith": 4, "wood": 1}
	_check(is_equal_approx(t.edict_production_mult(), 1.02), "★3 이상 2명 → +2%")
	# 도제 제도: ★1 · ★2 일 속도 +20% · 번영 4장: 생산 +10% 더 (2장과 합쳐 +20%, C-330)
	put.call([], [])
	var low: Dictionary = t.book.people[2]
	low.skills = {"smith": 2}
	var slow: float = t.book.star_speed(low, "smith")
	var made: float = t.edict_production_mult()
	put.call([], ["apprenticeship"])
	_check(is_equal_approx(t.book.star_speed(low, "smith"), slow * 1.2) and is_equal_approx(t.edict_production_mult(), made), "도제 제도: ★2 일 속도 ×1.2 (%s → %s)" % [slow, t.book.star_speed(low, "smith")])
	put.call([], ["apprenticeship", "stone_roads", "wide_storage", "busy_hands"])
	_check(is_equal_approx(t.edict_production_mult(), made + 0.2), "번영 4장: 생산 +20%% (2장 +10%% · 4장 +10%%, %s)" % t.edict_production_mult())
	# 충성의 맹세 +50% · 군림 4장 ×1.5
	run.recruit("m_mill")
	var sup: String = String(run.sup_list[-1].id)
	var mill := _hut(t, "mill", Vector2i(16, 0))
	put.call([], [])
	var bonus: float = t.sup_bonus(sup, mill)
	put.call([], ["oath_of_loyalty"])
	_check(is_equal_approx(t.sup_bonus(sup, mill), bonus * 1.5), "충성의 맹세: 감독 보너스 ×1.5")
	put.call(["cold_gaze", "dread_aura"], ["oath_of_loyalty", "iron_curfew"])
	_check(is_equal_approx(t.sup_bonus(sup, mill), bonus * 2.25), "군림 4장 (두 쪽 합쳐): ×1.5 더")
	# 군림 2장: 저울의 이로운 효과만 ×1.5
	t.rule_scale = -90
	put.call([], [])
	_check(is_equal_approx(float(t.secret.scale_effect("tax", 0.0)), 0.15) and is_equal_approx(float(t.secret.scale_effect("eff", 0.0)), -0.1), "얼어붙은 마을: 세금 +15% · 생산 −10%")
	put.call(["cold_gaze", "dread_aura"], [])
	_check(is_equal_approx(float(t.secret.scale_effect("tax", 0.0)), 0.225) and is_equal_approx(float(t.secret.scale_effect("sus_gain", 0.0)), -0.75) and is_equal_approx(float(t.secret.scale_effect("eff", 0.0)), -0.1)
		and int(t.secret.scale_effect("mood_cap", 100)) == 70, "군림 2장: 이로운 값만 ×1.5, 해로운 값은 그대로")
	t.rule_scale = 0
	# 조용한 손 −40% · 그림자 6장 절반, 내린 값은 그대로
	put.call([], ["quiet_hand"])
	_check(run._quiet_rage(20) == 12 and run._quiet_rage(-20) == -20, "조용한 손: 오른 분노 20 → 12, 내린 값은 그대로")
	put.call(["night_atlas", "outside_dawn", "late_return"], ["quiet_hand", "sebas_wit", "accomplice_village"])
	_check(run._quiet_rage(20) == 6, "그림자 6장: 절반 더 (→ 6)")
	# 깃발 꽂기: 새로 연 거점마다 +4% · 군림 6장: 열린 거점마다 +2%
	for key: String in run.field_flags.keys():
		if key.begins_with("base_open:"):
			run.field_flags.erase(key)
	put.call(["plant_banner"], [])
	var night: NightMapLogic = run.make_night_map()
	night.flags["base_open:w_t7"] = true
	night.flags["base_open:s_t7"] = true
	run._spoils_night_marks(night)
	_check(is_equal_approx(run.edict_value("plant_banner"), 8.0) and attack.call() == roundi(atk * 1.08), "깃발 꽂기: 거점 2곳 → +8%")
	run.field_flags["base_open:w_t7"] = true
	run.field_flags["base_open:s_t7"] = true
	put.call(["cold_gaze", "dread_aura", "blood_oath"], ["oath_of_loyalty", "iron_curfew", "bonfire_festival"])
	_check(run.open_base_count() == 2 and attack.call() == roundi(atk * 1.04), "군림 6장: 열린 거점 2곳 → +4%")
	_check(is_equal_approx(float(run.edict_battle_values().get("blood_oath_cost", 0.0)), 10.0), "피의 서약: 동료가 받는 피해 +10%를 전투에 넘김")
	# 공범의 마을: 기분 70↑는 의심 사건에 안 뽑힘
	put.call([], ["accomplice_village"])
	var picked: Array = []
	for i in 40:
		for p: Dictionary in t.book.people:
			t.book.add_memory_text(p, "test_mood", "시험", 60 if p == t.book.people[0] else -60, 9)
		t.day = 20
		t.suspicion = 45
		t.secret.event = {}
		t.secret.event_day = -1
		t.secret.morning([] as Array[String])
		if not t.secret.event.is_empty():
			picked.append(int(t.secret.event.person))
	_check(t.book.mood(t.book.people[0]) >= 70 and not picked.is_empty() and not picked.has(int(t.book.people[0].id)), "공범의 마을: 기분 70↑ 영지민은 의심 사건에 안 뽑힘 (%d번)" % picked.size())


## C-297: 꺼 둔 4장 말고는 끼우면 어떤 수치든 바뀜 (빈 효과가 다시 생기지 않게). 「둘 다」는 쪽마다 봄
func _test_every_edict() -> void:
	var off: PackedStringArray = (load("res://data/field/rules.tres") as FieldRules).map_ability_cards
	_check(off.size() == 4, "꺼 둔 칙령 4장 (%s)" % [off])
	var plain: String = _edict_numbers("", CardData.Slot.BATTLE)
	_check(plain == _edict_numbers("", CardData.Slot.BATTLE), "같은 상태면 같은 수치")
	var idle: PackedStringArray = []
	for card: CardData in RunState.all_edicts():
		if off.has(card.id) or card.id == EdictSet.MIRROR:
			continue
		for side: CardData.Slot in EdictSet.sides_for(card.id):
			if _edict_numbers(card.id, side) == plain:
				idle.append("%s (%s)" % [card.id, CardData.SIDE_NAMES[side]])
	_check(idle.is_empty(), "끼웠는데 아무 수치도 안 바뀌는 칙령 0장 (%s)" % " · ".join(idle))


## 칙령 하나를 끼운 새 런의 온갖 수치
func _edict_numbers(card_id: String, side: CardData.Slot) -> String:
	var run := _field_run()
	var t: TerritoryLogic = run.territory
	run.edict_set.growth = {"hunt_journal": 3, "night_atlas": 3, "plant_banner": 3}
	if card_id != "":
		run.edict_set.cells(side).append(card_id)
	t.gold = 1000
	t.blood = 60
	var p: Dictionary = t.book.people[0]
	p.skills = {"smith": 3}
	p["artisan"] = "forge_master"
	var smelter: Dictionary = _hut(t, "smelter", Vector2i(0, 0), [p])
	var smithy: Dictionary = _hut(t, "smithy", Vector2i(8, 0), [t.book.people[1]])
	_hut(t, "storehouse", Vector2i(24, 0))
	run.recruit("m_mill")
	var out: Array = [t.edict_production_mult(), t.edict_build_mult(), t.edict_donation_mult(), t.road_speed(), t.logistics.capacity("wood"), t.masterwork(smelter), t._efficiency_raw(smithy),
		t.sup_bonus(String(run.sup_list[-1].id), _hut(t, "mill", Vector2i(16, 0))), run._quiet_rage(20), t.secret.excuse_chance(), t.book.leave_days_needed()]
	for scale: int in [-60, 60]:
		t.rule_scale = scale
		var enc: EncounterData = run.make_field_encounter(["wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST)
		out.append(enc.edicts)
		for u: BattleUnit in BattleLogic.from_encounter(enc, run).units:
			out.append([u.data.id, u.data.attack, u.data.max_hp])
	t.rule_scale = 0
	var before: int = t.suspicion
	t._edicts_new_day([] as Array[String])
	t.life.open_festival()
	out.append([t.rule_scale, t.suspicion - before, p.fatigue, t.book.mood(p)])
	out.append([t.book.star_speed({"skills": {"wood": 1}}, "wood"), t.edict_production_mult()])  # 도제 제도 · 번영 4장 (C-330)
	var night: NightMapLogic = run.make_night_map()
	out.append([night.night_length, night.move_mult, night.no_fog, night.sun_grace])
	night.loot = {"wood": 10}
	out.append(run.end_night_map(night).get("wood", 0))
	return str(out)


func _test_road_speed() -> void:
	var t := _flat()
	t.logistics.walkable(Vector2i(1, 1))  # 길찾기 만들기
	var a: Dictionary = {"cell": Vector2i(4, 4), "path": [Vector2i(6, 4)], "step": 0.0, "step_cost": 0.0}
	t.logistics._next_step(a)
	_check(is_equal_approx(a.step_cost, 1.0), "맨땅 한 칸 1")
	t.lay_roads(TerritoryLogic.road_line(Vector2i(4, 4), Vector2i(12, 4)))
	a = {"cell": Vector2i(4, 4), "path": [Vector2i(6, 4)], "step": 0.0, "step_cost": 0.0}
	t.logistics._next_step(a)
	_check(is_equal_approx(a.step_cost, 1.0 / 1.5), "도로에서 도로로 ×1.5 (%.2f)" % a.step_cost)
	_check(is_equal_approx(t.logistics._astar.get_point_weight_scale(Vector2i(8, 4)), 1.0 / 1.5), "길찾기도 도로 칸을 싸게")
	t.edict_set.wear(["stone_roads"])
	_check(is_equal_approx(t.road_speed(), 1.75), "칙령 「돌길 장려」 ×1.75")
	t.edict_set.wear([])
	t.remove_road(Vector2i(8, 4))
	_check(is_equal_approx(t.logistics._astar.get_point_weight_scale(Vector2i(8, 4)), 1.0), "도로를 지우면 길찾기도 원래대로")


func _test_suspicion_rule() -> void:
	var t := _flat()
	t.rules.migrate_per_day = 0
	t.day = 9
	t.first_days = false
	t.residents = 40
	t.food = 999
	var sec: SecretLogic = t.secret
	for pair: Array in [[0, "평온"], [30, "소문"], [60, "감시"], [80, "수배"], [100, "발각"]]:
		t.suspicion = int(pair[0])
		_check(sec.stage_name() == pair[1], "의심 %d → %s" % pair)
	# 성장: 영지민 ÷ 20
	t.suspicion = 20
	sec.ledger.clear()
	var report: Array[String] = []
	for p in t.book.people:
		t.book.set_home(p, 0)
	sec.daily(report)
	_check(report.any(func(l: String) -> bool: return l.contains("성장 +2") and l.contains("하루 -5")), "성장: 영지민 40 ÷ 20 = +2, 새벽 내역 한 줄 (%s)" % [report])
	# 장날 · 면접
	t.suspicion = 40
	_check(t.castle.price_of({"price": 100}) == 110, "소문: 장날 +10%%")
	# 교회 헌금: 단계별 금화, 하루 1번
	t.gold = 500
	_check(sec.tithe_cost() == 80 and sec.pay_tithe() != "" and t.suspicion == 30 and t.gold == 420 and sec.tithe_block_reason() == "오늘은 이미 냄", "교회 헌금: 소문 금화 80 → −10, 하루 1번")
	# 마녀 재판: 60↑ 처음 된 다음 날 제안 → 18:00 재판
	t.suspicion = 55
	sec.add(10)
	_check(not sec.trial_open(), "60↑가 된 날엔 아직 재판 제안 없음")
	t.day = 10
	var dawn: Array[String] = []
	sec.morning(dawn)
	_check(sec.trial_open() and dawn.any(func(l: String) -> bool: return l.contains("마녀 재판")), "다음 날 새벽: 세바스가 마녀 재판 제안")
	var accused: Dictionary = t.book.people[3]
	var n0: int = t.book.people.size()
	_check(sec.schedule_trial(int(accused.id)) != "" and not sec.trial_open(), "영지민을 고름 → 오늘 18:00")
	t.minute = t.rules.trial_minute
	var before: int = t.suspicion
	var judged: Array[String] = sec.run_trial()
	var expect: int = t.rules.trial_value_gossip if t.book.has_trait(accused, "chatty") or t.book.has_trait(accused, "pious") else t.rules.trial_value
	_check(not judged.is_empty() and t.suspicion == maxi(before - expect, 0) and t.book.people.size() < n0 and t.book.by_id(int(accused.id)).is_empty(), "18:00 재판: 의심 −%d · 그 사람 떠남" % expect)
	_check(t.book.mood_reasons(t.book.people[0]).any(func(r: Dictionary) -> bool: return r.text.begins_with("마녀 재판")), "모두 기분 −5 (3일)")
	t.day = 12
	_check(not sec.trial_open(), "7일에 1번")
	# 가짜 뱀파이어 사냥: 50↑, 다음 날 −20
	t.suspicion = 70
	_check(sec.fake_hunt() and not sec.fake_hunt_open(), "밤 1번")
	t.day = 13
	dawn.clear()
	sec.morning(dawn)
	_check(t.suspicion == 50 and dawn.any(func(l: String) -> bool: return l.contains("뱀파이어의 시체")), "다음 날 새벽 −20")
	_check(sec.fake_hunt(), "7일에 2번까지")
	t.day = 14
	_check(not sec.fake_hunt_open(), "세 번째는 안 됨")
	# 공포의 길 · 자애의 길 (통치 저울 −50↓ · +50↑, C-157)
	t.rule_scale = -60
	t.suspicion = 0
	sec.add(10)
	_check(sec.scale_stage() == -2 and sec.path_name() == "공포의 길" and t.suspicion == 7, "공포의 길: 의심 오름 −30%% (10 → 7)")
	for p in t.book.people:
		t.book.add_memory_text(p, "test_joy", "기쁨", 40, 3)
	t.rule_scale = 60
	_check(sec.scale_stage() == 2 and sec.path_name() == "자애의 길", "자애의 길: 저울 +50↑")
	t.suspicion = 30
	sec.ledger.clear()
	report.clear()
	sec.daily(report)
	_check(t.suspicion == 30 + t.book.people.size() / 20 - 8, "자애의 길: 하루 감소 −8 (%d)" % t.suspicion)
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.secret.fake_hunt_days.size() == 2 and copy.secret.trials_done == 1 and copy.secret.tithe_day == sec.tithe_day, "저장: 헌금 · 재판 · 가짜 사냥")


func _test_build_without_roads() -> void:
	var t := _flat()
	_rich(t)
	_check(t.roads.is_empty(), "새 영지: 도로 0칸 (C-131: 시작 흙길 없음)")
	var why: String = t.place_block_reason("house", Vector2i(2, 2))
	_check(why == "" and t.place("house", Vector2i(2, 2)), "도로가 없어도 빈 땅이면 지음 (%s)" % why)
	var d: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	d.erase("roads")
	var old := TerritoryLogic.from_dict(t.map, t.rules, d)
	_check(old.roads.is_empty() and old.place_block_reason("house", Vector2i(16, 2)) == "", "도로 전 저장: 도로를 깔아 주지 않고 그대로 지음")
	t.lay_roads(TerritoryLogic.road_line(Vector2i(16, 2), Vector2i(17, 2)))
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.roads.size() == 2, "깔아 둔 도로는 저장 · 불러오기 그대로")


func _test_growth_paths() -> void:
	var run := _field_run()
	_hut(run.territory, "hunters_guild", Vector2i(0, 0))  # C-099: 모험가 칸 1
	var hb: String = run.add_hunter(3, "warrior")  # 레벨업 스킬 · 방향은 모험가 (전사 = 볼크 틀)
	run.levels[hb] = 3
	var pick: Dictionary = run.next_skill_pick()
	_check(pick.get("unit_id", "") == hb and Array(pick.ids) == ["brace", "shield_bash"], "볼크 3레벨: ① 수호 탱커 vs ② 반격 전사 두 장 (%s)" % [pick.get("ids", [])])
	_check(String(run.pick_text(hb, "brace").path).begins_with("① 수호 탱커"), "고를 때 방향 이름이 보임")
	run.choose_skill("brace")
	for lv in [5, 7]:
		run.levels[hb] = lv
		pick = run.next_skill_pick()
		var first: String = String(pick.ids[0])
		_check(int(pick.level) == lv and (run.choose_skill(first) or run.choose_skill(first, run.cards_of(hb)[0])), "%d레벨: ① 고름 (C-122: 3 · 5 · 7레벨 방향)" % lv)
	_check(run.path_complete(hb) == 0, "같은 방향 세 번 → 완성 보너스 ①")
	run.levels[hb] = 8
	pick = run.next_skill_pick()
	_check(Array(pick.ids).size() == 2 and String(pick.ids[0]).begins_with("perk:"), "8레벨: 특기 2장 중 1장")
	run.choose_skill(String(pick.ids[0]))
	_check(Array(run.perks[hb]).size() == 1, "특기를 고름")
	var encounter: EncounterData = run.make_field_encounter(["wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST)
	var base: UnitData = load("res://data/units/blacksmith.tres")
	var volk: UnitData = run.party_member(encounter, encounter.party.find(Units.of(hb)))
	_check(volk.max_hp >= roundi(base.at_level(8).max_hp * 1.2), "완성 보너스 ①: 최대 HP +20%% (%d)" % volk.max_hp)
	# 영주: 다 배우면 카드 다듬기
	var lord: UnitData = load("res://data/units/lord.tres")
	for sid in lord.levelup_skills:
		run.learn("lord", sid)
	run.levels["lord"] = 2
	run.skill_done["lord"] = 1
	pick = run.next_skill_pick()
	_check(pick.get("unit_id", "") == "lord" and String(pick.ids[0]).begins_with("refine_cd:") and String(pick.ids[1]).begins_with("refine_pow:"), "영주가 다 배우면 카드 다듬기: 재사용 −15% / 효과 +20%")
	var card_id: String = String(pick.ids[1]).get_slice(":", 1)
	run.choose_skill(String(pick.ids[1]))
	var plain: SkillData = RunState.load_card(card_id)
	_check(is_equal_approx(run._refined(lord, plain).power, plain.power * 1.2), "다듬은 카드: 효과(배율) +20%")
	var copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(copy.path_complete(hb) == 0 and Array(copy.perks[hb]).size() == 1 and int(copy.lord_refines[card_id].pow) == 1, "방향 · 특기 · 다듬기 저장")
	# 장신구 효과 (C-056)
	var plug: Dictionary = run.add_gear("dwarf_earplug")
	run.equip("lord", int(plug.uid))
	var logic := BattleLogic.from_encounter(encounter, run)
	var lord_unit: BattleUnit = logic.get_lord()
	_check(logic.is_immune(lord_unit, BattleTypes.Status.STUN), "드워프 귀마개: 기절 면역")
	_check(run.random_trinket("boss") != "" and run.spoil_info("trinket:iron_ring").text.contains("방어력 +3"), "장신구 무작위 · 전리품 글")


func _test_gear_equip() -> void:
	var run := _field_run()
	var blade := run.add_gear("iron_blade")
	var bow := run.add_gear("iron_bow")
	var plate := run.add_gear("iron_plate")
	var leather := run.add_gear("leather_armor")
	_check(run.equip_block_reason("lord", blade) == "" and run.equip_block_reason("hunter", blade) == "무기군이 다름", "철 칼: 영주는 됨, 리라(궁수)는 무기군이 다름")
	_check(run.equip_block_reason("hunter", bow) == "" and run.equip_block_reason("lord", plate).begins_with("갑옷 없음"), "리라: 활은 됨 · 갑옷은 아무도 못 낌 (C-056)")
	var ring: Dictionary = run.add_gear("iron_ring")
	_check(run.equip("lord", blade.uid) and not run.equip("lord", plate.uid) and run.equip("lord", ring.uid), "영주 칼 + 장신구 (쇠 반지)")
	var encounter: EncounterData = run.make_field_encounter(["wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST)
	var lord: UnitData = run.party_member(encounter, encounter.party.find(load("res://data/units/lord.tres")))
	var base: UnitData = load("res://data/units/lord.tres")
	_check(lord.attack == base.attack + 3 and lord.max_hp == base.max_hp and lord.defense == base.defense + 3, "영주: 철 칼 공격 +3 · 쇠 반지 방어 +3")
	run.equip("blacksmith", ring.uid)
	_check(run.equipped_gear("lord", "accessory").is_empty() and run.equipped_gear("blacksmith", "accessory").uid == ring.uid, "다른 사람이 끼면 원래 주인에게서 벗겨짐")
	_check(run.add_trinket("iron_ring").contains("+1") and int(ring.plus) == 1, "같은 장신구를 또 얻으면 「+」 (C-056)")
	blade.plus = 3
	blade.element = "fire"
	lord = run.party_member(encounter, encounter.party.find(load("res://data/units/lord.tres")))
	_check(lord.attack == base.attack + 6 and lord.basic_attack.element == BattleTypes.Element.FIRE, "+3 화염 칼: 공격 +6, 기본 공격 화염")
	blade.element = "silver"
	_check(run.equip_block_reason("lord", blade) == "은 무기는 영주가 못 쥠", "은 무기는 영주 불가 (C-056)")
	var logic := BattleLogic.from_encounter(encounter, run)
	var lord_unit: BattleUnit = logic.get_lord()
	logic.start()
	for unit in logic.units:
		unit.beat_timer = 9999.0
	logic.step()
	_check(lord_unit.hp == lord_unit.data.max_hp - floori(lord_unit.data.max_hp * 0.02), "전투: 영주는 6초마다 은이 손을 태움")
	logic.run_for(6.0)
	_check(lord_unit.hp == lord_unit.data.max_hp - floori(lord_unit.data.max_hp * 0.02) * 2, "6초 뒤 또")


func _test_gear_smithy() -> void:
	var run := _field_run()
	var t: TerritoryLogic = run.territory
	for p in t.book.people:  # 게임은 처음에 일 없음 (2026-12-09) → 재료를 나를 건축 영지민
		t.book.set_job(p, "build")
	var blade: EquipmentData = load("res://data/equipment/iron_blade.tres")
	_check(t.craft_block_reason(blade) == "대장간이 필요", "대장간이 없으면 제작 불가")
	t.gold += 200
	t.steel = 4
	t.ore = 4
	t.buildings.append({"uid": t.next_uid, "id": "smithy", "pos": Vector2i(24, 14), "days_left": 0, "assigned": "", "level": 1, "upgrading": false})
	t.next_uid += 1
	_check(t.items.get("iron_ore", 0) == 0 and t.craft_recipes().size() == 3, "철광석 아이템 없음 (자원 강철), 1단계 제작 목록: 철 무기 3 (갑옷 없음, C-056)")
	# 주인이 있어야 (C-281): 만들기 · 도구 · 강화 · 속성이 같은 까닭, 볼크 (감독)는 주인을 대신 못 함
	const NO_SMITH: String = "대장간에 일할 사람이 없습니다"
	var forge: Dictionary = t.smithy()
	var sample: Dictionary = {"uid": 0, "id": "iron_blade", "grade": 1, "plus": 3, "element": "", "label": "", "fails": 0}
	var blocks: Callable = func() -> Array: return [t.craft_block_reason(blade), t.tool_block_reason(), run.enhance_block_reason(sample), run.element_block_reason(sample, "dark")]
	_check(blocks.call().all(func(why: String) -> bool: return why == NO_SMITH) and not t.order_craft(blade) and not t.order_tool() and t.orders.is_empty() and t.steel == 4, "주인이 없으면 만들기 · 도구 · 강화 · 속성 모두 막힘 %s" % [blocks.call()])
	run.sync_companions_to_territory()
	t.assign("blacksmith", forge.uid)
	_check(String(forge.assigned) == "blacksmith" and t.smithy_block() == NO_SMITH, "볼크만 있어도 막힘")
	t.unassign("blacksmith")
	var smith: Dictionary = t.book.people[0]
	t.book.seat(smith, forge.uid)
	_check(t.smithy_block() == "" and t.craft_block_reason(blade) == "", "주인을 앉히면 됨")
	var was: int = t.minute
	_check(t.order_progress() == -1.0, "주문이 없으면 제작 진행 없음 (C-273)")
	t.minute = 120
	_check(t.order_craft(blade) and t.steel == 4 and t.ore == 2 and t.gold == t.rules.start_gold + 200 - 40,
		"철 칼 주문: 금화 40 · 철광석 2를 바로 냄 (강철은 그대로, C-280)")
	var steps: Array[float] = []
	for m: int in [120, 780, 1440]:
		t.minute = m
		steps.append(t.order_progress())
	_check(steps[0] == 0.0 and steps[1] == 0.5 and steps[2] == 1.0, "제작 진행: 주문한 시각 0 → 21:00 절반 → 새벽 06:00 가득 %s" % [steps])
	var saved: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	_check(int(TerritoryLogic.from_dict(t.map, t.rules, saved).orders[0].at) == 120, "저장 · 불러오기 뒤에도 주문한 시각 그대로")
	saved.orders[0].erase("at")
	_check(int(TerritoryLogic.from_dict(t.map, t.rules, saved).orders[0].at) == 0, "옛 저장 (시각 없음) = 06:00에 주문한 것으로")
	t.minute = was
	_check(t.craft_block_reason(load("res://data/equipment/iron_plate.tres")).begins_with("오늘 주문은 1개"), "하루 주문 1개 (효율 150% 미만)")
	t.book.unseat(smith)
	t.minute = 780
	_check(t.smithy_block() == NO_SMITH and t.order_progress() == 0.5, "주문한 뒤 주인을 빼도 진행은 계속 (C-281)")
	t.minute = was
	t.rules = t.rules.duplicate()
	t.rules.critical_per_efficiency = 0.0
	run.run_day()
	_check(run.gear.size() == 1 and run.gear[0].id == "iron_blade" and run.gear[0].grade == BattleTypes.Grade.COMMON, "낮이 지나면 일반 철 칼 완성 (주인을 뺐어도)")
	_check(t.orders.is_empty() and t.order_progress() == -1.0, "완성되면 주문 · 진행이 비워짐")
	t.steel = 4
	t.plank = 4
	t.book.seat(smith, forge.uid)
	_check(t.order_tool() and t.orders[-1].id == "tool", "도구 주문: 강철 2 · 판자 1 (C-052)")
	run.run_day()
	_check(int(t.items.get("tool", 0)) == 1 and run.gear.size() == 1, "낮이 지나면 도구 1개 (장비 목록엔 안 들어감)")
	var quarry: Dictionary = {"uid": t.next_uid, "id": "quarry", "pos": Vector2i(4, 4), "days_left": 0, "assigned": "", "level": 1, "upgrading": false}
	t.buildings.append(quarry)
	t.next_uid += 1
	var digger: Dictionary = t.book.people[1]
	t.book.seat(digger, quarry.uid)
	_check(t.has_tool(digger) and not t.has_tool(t.book.people[2]), "채집 칸에 앉은 사람만 도구 (앞에서부터 도구 수만큼)")
	run.sync_companions_to_territory()
	t.assign("blacksmith", t.smithy().uid)
	_check(t.craft_grade() == BattleTypes.Grade.UNCOMMON, "볼크 배치: 고급 제작")
	t.companions.blacksmith.level = 8
	_check(t.craft_grade() == BattleTypes.Grade.RARE, "볼크 8레벨: 희귀 제작")

	var g: Dictionary = run.gear[0]
	_check(run.enhance_block_reason(g) == "연구 「담금질」 필요" and run.enhance(g.uid) == "연구 「담금질」 필요" and g.plus == 0, "담금질 전엔 강화 막힘 (강화석보다 먼저, C-280)")
	t.research.done["temper"] = true
	_check(run.enhance_block_reason(g) == "강화석 부족", "강화석이 있어야 강화")
	t.items["temper_stone"] = 10
	t.companions.blacksmith.fatigue = 0
	t.book.seat(t.book.people[0], t.smithy().uid)  # 대장장이 칸 (C-052: 동료는 감독 칸이라 주인 대신 못 함)
	var eff: float = t.smithy_efficiency()
	_check(eff >= 1.5 and is_equal_approx(run.enhance_chance(g), 1.0), "볼크(영지 S) 감독 효율 %d%% → 강화 확률 95%% + 10%%p" % roundi(eff * 100))
	run.unequip("x", "")
	t.unassign("blacksmith")
	run.enhance(g.uid)
	_check(g.plus == 1 and t.items.temper_stone == 9, "+0 → +1 (강화석 1, 금화 0)")
	run.enhance(g.uid)
	run.enhance(g.uid)
	_check(g.plus == 3 and is_equal_approx(run.enhance_chance(g), 0.0), "+1 → +3 실패 없음 (C-056)")
	_check(run.enhance_block_reason(g) == "최대 +3", "최대 +3")
	_check(run.element_block_reason(g, "dark") == "연구 「속성 새김」 필요" and run.element_block_reason({"uid": 0, "id": "iron_blade", "plus": 2}, "dark") == "+3부터", "+3이어도 속성 새김 전엔 막힘 (「+3부터」가 먼저)")
	t.research.done["rune_etch"] = true
	_check(run.element_block_reason(g, "dark") == "피 30 필요", "어둠 속성: 피 30 필요 (피 %d)" % t.blood)
	t.blood = 50
	_check(run.element_block_reason(g, "dark") == "" and run.add_element(g.uid, "dark") and g.element == "dark", "+3 이상: 어둠 속성 (피 30)")
	var copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(copy.gear[0].plus == 3 and copy.gear[0].element == "dark", "저장 → 불러오기: 장비")
	# 강철 무기 (C-280): 제련소 + 연구 「강철 단조」
	var steel_blade: EquipmentData = load("res://data/equipment/steel_blade.tres")
	t.orders.clear()
	t.gold = 200
	t.steel = 8
	_check(t.craft_block_reason(steel_blade) == "연구 「강철 단조」 필요" and t.craft_list().size() == 6 and t.craft_recipes().size() == 3, "강철 단조 전: 목록엔 보이고 (6) 막힘")
	var smelter: Dictionary = {"uid": t.next_uid, "id": "smelter", "pos": Vector2i(-150, -150), "days_left": 0, "assigned": "", "level": 1, "upgrading": false}
	t.next_uid += 1
	t.buildings.append(smelter)
	_check(t.craft_block_reason(steel_blade) == "연구 「강철 단조」 필요" and not t.order_craft(steel_blade), "제련소만 있으면 아직 막힘")
	t.buildings.erase(smelter)
	t.research.done["steel_forge"] = true
	_check(t.craft_block_reason(steel_blade) == "제련소가 필요", "연구만 끝나면 「제련소가 필요」")
	t.buildings.append(smelter)
	_check(t.craft_block_reason(steel_blade) == "" and t.craft_recipes().size() == 6 and t.order_craft(steel_blade), "둘 다 되면 강철 칼 주문")
	# 옛 저장 (C-280 전): 하던 것은 끝난 연구로, 새 저장은 그대로
	const NEW_THREE: Array[String] = ["temper", "steel_forge", "rune_etch"]
	var reload: Callable = func(old_save: bool) -> Array:
		var d: Dictionary = JSON.parse_string(JSON.stringify(run.to_dict()))
		if old_save:
			d.territory.research.erase("smithy_research")
		var loaded: ResearchLogic = RunState.from_dict(run.plan, d).territory.research
		return NEW_THREE.filter(func(id: String) -> bool: return loaded.done.has(id))
	for id: String in NEW_THREE:
		t.research.done.erase(id)
	_check(reload.call(false).is_empty() and reload.call(true) == NEW_THREE, "옛 저장만 세 연구가 끝난 것으로 · 새 저장은 공짜로 안 끝남")
	g.element = ""
	t.buildings.erase(smelter)
	_check(reload.call(true) == ["temper"], "옛 저장: 강화한 장비만 → 담금질만")
	g.plus = 0
	_check(reload.call(true).is_empty(), "옛 저장: 해 둔 것이 없으면 없음")
	t.buildings.append(smelter)
	_check(reload.call(true) == ["steel_forge"], "옛 저장: 다 지은 제련소 → 강철 단조만")


func _test_ruins() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	var t := _open(TerritoryLogic.new(m, _rules2()))
	t.rng.seed = 5
	t.book.set_job(t.book.people[1], "build")  # 그레타도 건축 → 건축 2명
	t.plank = 10  # 오두막 비용 (C-021)
	_check(m.ruins.size() == 2 and m.ruin("cellar").is_empty() and m.ruins.all(func(r: Dictionary) -> bool: return r.name == "폐허"), "폐허 2곳 (이름 없이 「폐허」), 영주 집 지하실 뒤지기 없음")
	_check(t.ground(Vector2i(8, 18)) == "X" and t.ruin_at(Vector2i(10, 20)).id == "ruin_house_a", "폐허 칸은 X, 2×2 전체가 폐허")
	_check(TerritoryLogic.buildable_list(1).any(func(d: BuildingData) -> bool: return d.id == "well") and TerritoryLogic.building_data("castle_gate").unlock_stage == 3,
		"우물은 새로 지을 수 있음 (C-020), 바리케이드는 방어 시설 3단계 (C-057)")
	_check(t.place_block_reason("house", Vector2i(8, 18)).begins_with("빈 땅이 아님"), "폐허 위에는 새로 못 지음")
	# C-059: 잔해 철거 클릭 한 번 → 보상 + 재료가 바로 자원에, 폐허는 치워져 빈 땅
	var wood: int = t.wood
	var line: String = t.clear_cell_now(Vector2i(28, 28))
	_check(line.begins_with("잔해를 치웠습니다") and t.cleared_ruins.has("ruin_house_b") and t.ground(Vector2i(26, 26)) != "X" and t.ruin_at(Vector2i(28, 28)).is_empty(),
		"주거지 잔해 철거 → 바로 치워져 빈 땅 (%s)" % line)
	_check(t.wood >= wood + 4, "재료 나무 4 · 돌 2도 바로 자원에 (나무 %d → %d)" % [wood, t.wood])
	_check(t.searches_left("ruin_house_b") == 0 and t.place_block_reason("hovel", Vector2i(26, 26)) == "", "치운 자리는 다시 못 치우고, 새로 지을 수 있음")
	var gold2: int = t.gold
	t.clear_cell_now(Vector2i(8, 18))
	_check(t.gold >= gold2 + 10 and t.available("steel") >= 2 and t.cleared_ruins.has("ruin_house_a"), "다른 잔해: 금화 10 · 강철 2, 치워짐 (%d → %d, 강철 %d)" % [gold2, t.gold, t.available("steel")])
	# 우물: 새로 짓기 (C-038: 폐허 수리 없음), 행복 +5 (C-109: 둘레 효과 없음)
	_rich(t)
	_check(t.place("well", Vector2i(24, 22)), "우물 새로 짓기")
	_deliver(t)
	t.advance_day()
	_check(t.count_built("well") == 1 and not t.rules.mood_values.has("well"), "우물 완공 (둘레 집 기분 규칙 없음, C-109)")
	_check(t.place("canteen", Vector2i(22, 30)), "식당 주문 (우물 옆)")
	_deliver(t)
	t.advance_day()
	var canteen: Dictionary = t.buildings[-1]
	t.book.people[0].fatigue = 0  # 시작 집이 없어 (2026-12-09) 며칠 노숙하며 지침 → 이 테스트는 우물 옆 효율만 봄
	t.book.set_job(t.book.people[0], "owner", canteen.uid)
	_check(is_equal_approx(t.efficiency(canteen), 1.0), "우물 옆 식당도 효율 100%% (C-109, %.2f)" % t.efficiency(canteen))
	var d: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	var t2 := TerritoryLogic.from_dict(m, t.rules, d)
	_check(t2.cleared_ruins.has("ruin_house_b") and t2.ground(Vector2i(26, 26)) != "X", "저장: 치운 폐허")
	# 런: 소모품은 소지품으로
	var run := _field_run()
	run.territory = _open(TerritoryLogic.new(m, t.rules))
	run.territory.clear_cell_now(Vector2i(28, 28))
	run.run_day()
	_check(run.inventory.get("potion_small", 0) >= 1 and not run.territory.items.has("potion_small"), "잔해에서 나온 회복약은 소지품으로")


func _test_todos() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	var t := _open(TerritoryLogic.new(m, _rules2()))
	var list: TodoList = load(TerritoryLogic.TODO_PATH)
	_check(not "todos" in list and not "goals" in list and not list.tutorial.is_empty(), "1~5일 날마다 할 일 · 그날 목표 줄 없음 (C-141), 0일 안내만")
	_check(not t.has_method("todos_today") and not t.has_method("goal_today"), "할 일 · 목표 함수 없음 (C-141)")
	# 처음 3일 잠금 (C-020): 필드 런 새 게임만. 건물은 날짜로 안 잠김 (C-148 열림 사슬)
	var lock := _open(TerritoryLogic.new(m, t.rules))
	lock.first_days = true
	lock.day = 1
	_rich(lock)
	_check(lock.place_block_reason("tax_office", Vector2i(26, 14)) == "" and lock.place_block_reason("farm", _spot(lock, "farm")) == "",
		"1~3일: 열린 건물은 날짜와 상관없이 지을 수 있음 (C-148)")
	_check(lock.feature_lock() != "", "1~3일: 밤 근무 · 지침 잠김")
	lock.day = 4
	_check(lock.build_lock("smithy") == "" and lock.feature_lock() == "", "4일: 기능 잠금이 풀림")


func _test_day_flow() -> void:
	var run := _field_run()
	run.fatigue["blacksmith"] = 45
	run.rest_night()
	_check(run.night_done and run.fatigue["blacksmith"] == 0 and run.picks_left == 0, "쉬기: 밤 끝, 피로 0, 귀환 보상 없음")
	_check(run.dawn_pending and run.last_night.rested, "쉬기 뒤 새벽 소식 대기")
	var d: Dictionary = JSON.parse_string(JSON.stringify(run.to_dict()))
	var loaded := RunState.from_dict(run.plan, d)
	_check(loaded.dawn_pending and loaded.night_done and loaded.last_night.get("rested", false), "저장: 새벽 소식·쉬기 상태")
	var day: int = run.current_day()
	run.leave_territory()
	_check(run.current_day() == day + 1 and not run.night_done, "쉬어도 하루가 지나 다음 밤으로")
	var field := FieldLogic.new(load(run.plan.field_map), load("res://data/field/rules.tres"), run.current_day())
	field.loot = {"gold": 10}
	run.end_field_night(field)
	_check(run.last_night.gained.get("gold", 0) == 10 and not run.last_night.rested and run.dawn_pending, "귀환: 어젯밤 얻은 것 기록")


## 자원을 넉넉히 (건설 테스트용)
func _rich(t: TerritoryLogic) -> void:
	# 창고 없이도 담기게 시험용 보관 칸을 크게 (규칙은 복사해서 — 다른 테스트에 안 번지게)
	t.rules = t.rules.duplicate()
	t.rules.cellar_storage = {"wood": 99999, "stone": 99999, "ore": 99999, "steel": 99999, "plank": 99999, "brick": 99999, "grain": 99999, "fish": 99999, "meat": 99999, "fruit": 99999, "flour": 99999, "smoked": 99999}
	t.gold += 999
	t.wood += 999
	t.stone += 999
	t.steel += 999
	t.ore += 999
	t.plank += 999  # C-021
	t.brick += 999


## 영지민 특성·기억·공포를 비워 계산을 예측할 수 있게 (테스트용)
func _plain(t: TerritoryLogic) -> void:
	for p in t.book.people:
		p.traits = []
		p.skills = {"wood": 1}
		p.taste = "normal"
		p.memories = []
		p.family = []
		p.friends = []
		p.rivals = []


func _test_chatter() -> void:
	var t := _open(TerritoryLogic.new(load("res://data/territory/home_basin.tres"), load("res://data/territory/rules.tres")))
	t.gate.arrive_wanderers()  # 1일 떠돌이는 불러야 옴 (C-076)
	t.gate.accept_wanderers()
	var chat := ChatterLogic.new(t)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var p: Dictionary = t.book.people[0]
	var keys: Array = chat.topics(p).map(func(x: Dictionary) -> String: return x.key)
	_check(keys.has("homeless") and keys.has("idle"), "집 없음 · 일 없음 → 「지붕 밑에서 자고 싶어」 같은 말 (%s)" % [keys])
	_check(keys.has("family"), "부부는 서로 이름을 부름 (%s)" % [keys])
	t.suspicion = 85
	keys = chat.topics(p).map(func(x: Dictionary) -> String: return x.key)
	_check(keys.has("sus3") and not keys.has("sus1"), "의심 85 → 가장 센 의심 말만 (%s)" % [keys])
	var lines_ok: bool = true
	for k: String in ["homeless", "sus1", "sus2", "sus3", "mood_good", "mood_mid", "mood_bad", "crush", "family", "building", "hungry", "starving", "tired", "anemic", "idle"]:
		lines_ok = lines_ok and not (chat.table.lines.get(k, []) as Array).is_empty()
	_check(lines_ok, "대사 표에 열쇠가 다 있음")
	var said: Dictionary = chat.pick(rng)
	_check(not said.is_empty() and String(said.text) != "" and not String(said.text).contains("%s"), "한 명이 한마디 (%s)" % [said])
	var who: int = int(said.get("pid", -1))
	_check(not chat.ready(who), "말한 사람은 2시간 조용")
	t.minute += ChatterLogic.COOLDOWN_MIN
	_check(chat.ready(who), "2시간 뒤 다시 말함")
	var all_busy: Array = t.book.people.map(func(q: Dictionary) -> int: return int(q.id))
	_check(chat.pick(rng, all_busy).is_empty(), "모두 말풍선이 떠 있으면 아무도 안 함")


func _test_residents() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	var start := _open(TerritoryLogic.new(m, load("res://data/territory/rules.tres")))
	start.gate.arrive_wanderers()  # 1일 떠돌이는 불러야 옴 (C-076)
	start.gate.accept_wanderers()
	var first: Array[Dictionary] = start.book.people
	_check(first.all(func(p: Dictionary) -> bool: return p.job_pref == "" and p.job == "idle"), "떠돌이 3명은 일 없음 — 영주가 정해야 일함 (2026-12-09)")
	_check(first.size() == 3 and first[0].name == "한스" and first[1].name == "그레타" and first[2].name == "엘시", "1일 떠돌이: 한스 · 그레타 · 엘시")
	_check(is_equal_approx(start.book.star_speed({"skills": {"cook": 1}}, "cook"), 1.0) and is_equal_approx(start.book.star_speed({"skills": {"cook": 2}}, "cook"), 1.5) and is_equal_approx(start.book.star_speed({"skills": {"cook": 5}}, "cook"), 3.0) and is_equal_approx(start.book.star_speed({"skills": {"wood": 3}}, "cook"), 1.0),
		"솜씨 ★ 속도: ★1 ×1 · ★2 ×1.5 · ★5 ×3, 안 맞는 솜씨 ×1")
	_check(TerritoryLogic.building_data("canteen").slots("cook") == 2 and TerritoryLogic.building_data("canteen").slots("owner") == 0 and TerritoryLogic.building_data("tax_office").slot_kind() == "tax" and TerritoryLogic.building_data("smithy").slot_kind() == "owner", "식당 요리 칸 2 · 징세소 = 세금 · 대장간은 주인 (2026-12-09)")
	_check(ResidentBook.SKILL_FOR.get("tax_office") == "int", "징세소 솜씨 = 지능")
	_check(book_names_ok(start.book), "이름은 성별에 맞게 (남자 목록 / 여자 목록)")
	var rules: TerritoryRules = _rules2()
	rules.start_residents = 14  # 아래는 영지민이 많을 때를 봄
	rules.start_village = []  # 집 없는 경우를 봄 (시작 움막은 _test_start)
	var t := _open(TerritoryLogic.new(m, rules))
	t.rng.seed = 11
	var book: ResidentBook = t.book
	_check(book.people.all(func(p: Dictionary) -> bool: return p.traits.size() == 2 and not p.skills.is_empty() and p.origin in ["native", "prisoner"]),
		"영지민마다 특성 2개·솜씨·출신")
	_check(book.people.all(func(p: Dictionary) -> bool: return not book.table.conflicts(p.traits[0], p.traits[1])), "같이 못 가지는 특성은 안 겹침 (부지런함·게으름 …)")
	_check(book.people.any(func(p: Dictionary) -> bool: return not p.family.is_empty()), "가족이 있는 영지민이 있음")
	var total: int = 0
	for p in book.people:
		total += book.mood(p)
	_check(t.happiness == roundi(float(total) / 14), "영지 행복 = 영지민 기분 평균 (%d)" % t.happiness)
	_check(book.people.all(func(p: Dictionary) -> bool: return not p.has("fear")), "영지민마다 공포 없음 (통치 저울 하나, C-157)")
	book.assign_jobs()
	_check(book.people.all(func(p: Dictionary) -> bool: return p.job == p.job_pref or (p.job == "idle" and p.work == 0)), "자동 배정 없음: 고른 일 그대로, 앉을 칸이 없으면 쉼 (C-020)")
	# 떠남: 기분 15↓가 3일
	var sad: Dictionary = book.people[5]
	sad.memories.append({"key": "test", "text": "시험", "value": -80, "days": 99})
	var report: Array[String] = []
	for i in 3:
		book.end_of_day(report)
	_check(book.by_id(sad.id).is_empty() and report.any(func(l: String) -> bool: return l.contains("떠났습니다")), "기분 15↓ 3일 연속 → 그 영지민이 떠남")
	var scared: Dictionary = book.people[6]
	scared.memories.append({"key": "test", "text": "시험", "value": -80, "days": 99})
	t.rule_scale = -60
	for i in 4:
		book.end_of_day(report)
	_check(not book.by_id(scared.id).is_empty(), "저울 −50↓ (공포의 길)이면 못 떠남 (야반도주 후보)")
	t.rule_scale = 0
	# 이사·저장
	t.buildings.append({"uid": t.next_uid, "id": "house", "pos": Vector2i(1, 1), "days_left": 0, "assigned": "", "level": 1, "upgrading": false})
	t.next_uid += 1
	for p in book.people:
		p.home = 0
	var mover: Dictionary = book.people[0]
	var moved_to: int = book.move_home(mover)
	_check(moved_to == t.buildings[-1].uid and String(mover.log[-1]).contains("새 집"), "집 옮기기: 성 → 새 주거지, 일지에 기록")
	var copy := TerritoryLogic.from_dict(m, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	var again: Dictionary = copy.book.by_id(mover.id)
	_check(copy.residents == t.residents and again.name == mover.name and again.home == mover.home and again.traits == mover.traits,
		"저장 → 불러오기: 영지민 한 명씩 (이름·집·특성)")
	var old := TerritoryLogic.from_dict(m, t.rules, {"residents": 9})
	_check(old.residents == 9, "예전 저장 (영지민 수만) → 그 수만큼 새로 만듦")


func _test_donation() -> void:
	var t := _flat()
	t.residents = 10
	_plain(t)
	var book: ResidentBook = t.book
	book.people[0].donate = "priority"
	book.people[0].blood_vol = 55
	book.people[1].donate = "exclude"
	book.people[2].taste = "rare"
	book.policy = "light"
	for i in range(3, 10):
		book.people[i].blood_vol = 70
	var result: Dictionary = book.donate(5)
	_check(book.people[0].donations == 1, "「우선」 영지민은 기준 아래여도 먼저")
	_check(book.people[1].donations == 0, "「빼기」 영지민은 안 뽑음")
	_check(result.count == 2 and book.people[2].donations == 1, "가볍게 (혈액량 80↑): 70인 영지민은 안 뽑음 → 2명")
	_check(result.blood == 2 or result.blood == 3, "피 = 1 × 피 맛(귀한 피 1.5) … (%d)" % result.blood)
	book.policy = "squeeze"
	book.donate(5)
	_check(book.people[3].donations == 1, "짜내기 (40↑): 70인 영지민도 뽑음")
	var sq0: int = t.rule_scale
	t._donation_scale(1)
	_check(t.rule_scale == sq0 - t.rules.scale_squeeze_day, "짜내기로 뽑은 날 저울 −%d (C-157)" % t.rules.scale_squeeze_day)
	var worshipper: Dictionary = book.people[9]
	worshipper.traits = ["worshipper"]
	worshipper.blood_vol = 100
	book.donate(10)
	_check(worshipper.memories.any(func(m: Dictionary) -> bool: return m.key == "worship_donated" and m.value > 0), "뱀파이어 숭배자는 사혈을 받으면 기분 +")
	var p: Dictionary = book.people[4]
	p.blood_vol = 20
	_check(book.efficiency(p) == 0.0 and book.mood_reasons(p).any(func(r: Dictionary) -> bool: return r.text == "심한 빈혈"), "혈액량 25↓ 심한 빈혈: 일 못 함, 기분 −12")


func _test_prison() -> void:
	var t := _flat()
	t.rng.seed = 2
	var castle: CastleLogic = t.castle
	_check(castle.prison_cells() == 3, "감옥 3칸 (1단계)")
	for i in 3:
		castle.add_prisoner("bandit")
	var blood: int = t.blood
	var text: String = castle.add_prisoner("priest")
	_check(castle.prisoners.size() == 3 and t.blood == blood + 5 and text.contains("꽉 차서"), "꽉 차면 그 자리에서 피를 마심 (+5)")
	var a: int = castle.prisoners[0].id
	castle.prisoner_action(a, "interrogate")
	_check(castle.intel == 1 and castle.prisoner_block_reason(a, "donate") == "오늘은 이미 함", "심문: 다음 밤 정보 +1, 포로 1명당 하루 1개")
	var gold: int = t.gold
	var b: int = castle.prisoners[1].id  # C-312: 없어진 행동은 아무 일도 안 함
	castle.prisoner_action(b, "ransom")
	castle.prisoner_action(b, "memory")
	_check(CastleLogic.PRISONER_ACTIONS.keys() == ["interrogate", "donate", "persuade", "keep", "sell", "execute"] and t.gold == gold and castle.prisoners.size() == 3 and castle.prisoner_block_reason(b, "donate") == "", "포로 버튼 6개 · 옛 「몸값」 「기억 마시기」를 불러도 금화 · 포로 수 · 그날 행동 그대로")
	var old: Dictionary = castle.to_dict()  # 옛 저장의 없어진 값은 읽지 않고 버림
	old.merge({"memory_drunk": ["bandit"], "church_ransomed": 2, "dwarf_returned": 1})
	castle.load_dict(JSON.parse_string(JSON.stringify(old)))
	_check(castle.prisoners.size() == 3 and not castle.to_dict().has("dwarf_returned"), "옛 저장 (몸값 · 기억 기록)을 불러도 포로 그대로")
	castle.prisoners.erase(castle.prisoner_by_id(b))
	var c: int = castle.prisoners[1].id
	_check(castle.prisoner_block_reason(c, "sell") == "장날만", "팔기는 장날만")
	t.residents = 10
	_plain(t)
	blood = t.blood
	castle.prisoner_action(c, "execute")
	_check(t.blood == blood + 10 and int(t.scale_ledger.get("처형", 0)) == -10 and castle.faith_loyalty_change == -3, "처형: 피 +10, 저울 −10, 신앙형 동료 충성 −3")
	t.day += 1
	castle.prisoner_action(a, "donate")
	_check(castle.prisoner_by_id(a).health == 80, "피 뽑기: 피 2, 건강 −20")
	_check(String(CastleLogic.PRISONER_ACTIONS.donate) == "피 뽑기", "포로 버튼 donate의 글은 「피 뽑기」 (C-313)")
	_check(WorkMotion.KIND.herb_hut == "leech" and WorkMotion.KIND.hospital == "bleed" and not WorkMotion.PERIOD.has("hold") and WorkMotion.PERIOD.has("pestle"), "일하는 모습: 치료소 거머리 단지 · 병원 사혈칼 (C-313)")
	_check(t.food_need() == 17, "포로도 하루 1인분 (영지민 10 × 1.6 + 포로 1 → 17, C-024)")
	t.rules.escape_chance = 1.0
	var report: Array[String] = []
	castle.daily(true, report)
	_check(castle.prisoners.is_empty() and castle.rival_tension == 5, "탈옥: 라이벌 긴장도 +5")
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.castle.intel == 1 and copy.castle.rival_tension == 5, "저장: 감옥 정보")


func _test_audience() -> void:
	var t := _flat()
	t.rng.seed = 4
	t.residents = 6
	_plain(t)
	t.day = 3
	var book: ResidentBook = t.book
	var pious: Dictionary = book.people[0]
	pious.traits = ["pious"]
	pious.memories.append({"key": "test", "text": "시험", "value": -20, "days": 5})
	t.suspicion = 15  # 의심 구간 기분 0 (C-161: 0~9는 +3)
	var list: Array[Dictionary] = t.castle.make_petitions()
	_check(not list.is_empty() and list[0].resident == pious.id and list[0].petition == "pious", "기분 낮은 영지민이 먼저, 조건에 맞는 청원 (신앙심 → 마늘)")
	var text: String = t.castle.answer_petition(0, "a")
	_check(pious.memories.any(func(m: Dictionary) -> bool: return m.key == "petition_yes" and m.value == 10) and text != "", "받아들임: 기분 +10 (마늘)")
	_check(pious.petition_day == 3, "같은 영지민은 5일에 한 번")
	t.day = 4
	_check(not t.castle.make_petitions().any(func(e: Dictionary) -> bool: return e.resident == pious.id), "다음 날엔 다시 안 옴")
	var anemic: Dictionary = book.people[1]
	anemic.blood_vol = 20
	anemic.traits = ["stubborn"]
	t.castle.petitions = [{"petition": "anemic", "resident": anemic.id}]
	t.castle.answer_petition(0, "b")
	_check(anemic.memories.any(func(m: Dictionary) -> bool: return m.key == "stubborn_no" and m.value == -10) and int(t.scale_ledger.get("청원 겁주기", 0)) == -3, "거절: 고집쟁이 기분 −10, 저울 −3")
	var lines: Array[String] = t.castle.take_lines()
	_check(lines.size() == 2 and lines[0].begins_with("알현:"), "결과는 집사 보고에 한 줄씩")
	_check(t.castle.summon(book.people[2].id, true).contains("칭찬") and t.castle.summon(book.people[3].id, false) == "오늘은 이미 불렀습니다.", "알현에 부르기: 하루 1명")


func _test_market() -> void:
	var t := _flat()
	t.rng.seed = 8
	# ① 상점은 연구 「장사」로 열림 (C-189): 설계도 · 날짜 · 건물 수는 안 봄 → 끝나면 바로 지을 수 있고 상인이 찾아옴
	t.day = 9
	t.unlocks.opened.erase("shop")
	t.research.open_cellar(t)
	_check(t.build_lock("shop") == "지하 연구실: 「장사」 연구 뒤에 열립니다" and not t.shop.visit_due(), "연구 전: 상점 잠김 · 상인 안 옴 (%s)" % t.build_lock("shop"))
	_check(ResearchLogic.data("trade").parents == PackedStringArray(["ledger"]) and not t.research.available("trade") and not t.unlocks.is_next(TerritoryLogic.building_data("shop"), t), "「셈」 전엔 연구도 회색 칸도 없음")
	t.research.done["ledger"] = true
	_check(t.research.available("trade") and t.unlocks.is_next(TerritoryLogic.building_data("shop"), t), "「셈」 뒤 「장사」 연구 가능 · 상점 회색 칸")
	t.research.done["trade"] = true
	t.unlocks.check(t)
	_check(t.build_lock("shop") == "" and t.unlocks.fresh.has("shop") and t.shop.visit_due(), "「장사」 끝 → 상점 열림 · 상인이 옴")
	# ② [나중에] → 3일 뒤 다시 (상점은 계속 지을 수 있음)
	t.shop.postpone_visit()
	t.day = 11
	_check(not t.shop.visit_due() and t.build_lock("shop") == "", "[나중에]: 이틀 뒤엔 안 옴 · 상점은 그대로 열림")
	t.day = 12
	_check(t.shop.visit_due(), "[나중에] 3일 뒤 다시 옴")
	t.buildings.append({"uid": 9999, "id": "shop", "pos": Vector2i(-90, -90), "days_left": 1, "level": 1, "assigned": ""})
	_check(not t.shop.visit_due(), "상점을 이미 놓았으면 안 옴")
	t.buildings.pop_back()
	t.shop.accept_visit()
	_check(not t.blueprints.has("shop") and not t.shop.visit_due(), "[좋다] → 다시 안 옴 · 설계도 없음")
	# 옛 저장: 설계도가 있거나 상인이 다녀갔으면 열린 채, 아니면 연구해야
	for had: bool in [true, false]:
		var d: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
		d.erase("c189")
		d.shop.state = "none"
		d.blueprints = ["shop", "bat_nest"] if had else ["bat_nest"]
		d.research.done = []
		d.unlocks.opened.erase("shop")
		var old := TerritoryLogic.from_dict(t.map, t.rules, d)
		_check((old.build_lock("shop") == "") == had and old.research.done.has("trade") == had and old.blueprints == (["bat_nest"] as Array[String]), "옛 저장: 설계도 %s → 상점 %s" % ["있음" if had else "없음", "열림" if had else "연구 뒤"])
	_check(t.build_cost("shop") == {"gold": 15, "wood": 10, "stone": 11, "plank": 3}, "첫 상점은 재료 절반 (금화 15 · 나무 10 · 돌 11 · 판자 3, C-334): %s" % t.build_cost("shop"))
	# ③ 상점이 없으면 장날 칸 · 장날 없음
	t.day = 11
	_check(not t.castle.is_market_day() and t.shop.buy_entries().is_empty(), "상점이 없으면 장날도 물건도 없음")
	_check(not t.upcoming_events().any(func(e: Dictionary) -> bool: return String(e.get("text", "")) == "장날"), "상점이 없으면 카운트다운에 장날 없음")
	var shop := _hut(t, "shop", _spot_near(t, "shop", Vector2i.ZERO))
	_check(t.castle.is_market_day(), "상점이 있으면 11일은 장날")
	var list: Array[Dictionary] = t.shop.buy_entries()
	_check(list[0].festival and list.filter(func(e: Dictionary) -> bool: return e.festival and e.kind == "gear").size() == 2 + int(t.secret.band_effect("market_items", 0))
		and list.any(func(e: Dictionary) -> bool: return e.festival and e.kind == "bundle" and e.id == "ore" and e.amount == 10),
		"장날 칸이 맨 앞: 장비 2 (의심 0~19 +1, C-161) · 밤 재료 · 철광석 10")
	# ⑦ 노예 · 강철 묶음은 안 나옴
	_check(not list.any(func(e: Dictionary) -> bool: return e.kind == "slave" or e.id == "steel"), "노예 · 강철 묶음 없음 (1막)")
	# ④ 기본 칸: 사면 줄고, 다음 날 다시 채워짐
	t.gold = 500
	var potion: Dictionary = list.filter(func(e: Dictionary) -> bool: return e.id == "potion_small")[0]
	t.shop.buy(potion)
	_check(t.gold == 485 and int(t.items.get("potion_small", 0)) == 1, "회복약 사기: 금화 −15")
	_check(t.shop.buy_entries().filter(func(e: Dictionary) -> bool: return e.id == "potion_small")[0].left == 2, "남은 수 2 / 3")
	t.minute = 960
	_check(t.shop.buy_block(potion) == "문이 닫혔습니다", "22:00 뒤엔 문이 닫힘")
	t.minute = 0
	t.day = 12
	var next_day: Array[Dictionary] = t.shop.buy_entries()
	_check(next_day.filter(func(e: Dictionary) -> bool: return e.id == "potion_small")[0].left == 3 and not next_day.any(func(e: Dictionary) -> bool: return e.festival),
		"다음 날: 기본 칸 다시 3개 · 장날 칸 사라짐")
	_check(next_day.any(func(e: Dictionary) -> bool: return e.kind == "gear"), "기본 칸에 그 단계 무기 1개")
	var wood: int = t.wood
	t.shop.buy(next_day.filter(func(e: Dictionary) -> bool: return e.id == "wood")[0])
	_check(t.wood == wood + 20, "나무 20 묶음 사기 → 바로 자원")
	# ⑤ 자원 10개 팔기
	t.wood = 15
	var gold: int = t.gold
	t.shop.sell("resource", "wood")
	_check(t.wood == 5 and t.gold == gold + 5, "나무 10 팔기: 나무 −10 · 금화 +5")
	_check(t.shop.sell("resource", "wood") == "10개부터 팔 수 있습니다." and t.wood == 5, "10개가 안 되면 못 팖")
	t.items["gold_ring"] = 1
	gold = t.gold
	t.shop.sell("valuable", "gold_ring")
	_check(t.gold == gold + 48 and not t.items.has("gold_ring"), "귀중품 팔기: 정가 40 × 1.2 = 48")
	# ⑥ 핀치 감독: 사기 값 −20%, 파는 값은 그대로
	t.companions = {"tax_officer": {"fatigue": 0, "level": 1}}
	var office := _hut(t, "tax_office", _spot_near(t, "tax_office", Vector2i.ZERO))
	t.assign("tax_officer", office.uid)
	_check(t.shop.price_of(potion) == 12, "핀치가 징세소를 감독하면 사기 값 −20% (15 → 12)")
	var stone_sell: Dictionary = t.shop.sell_entries().filter(func(e: Dictionary) -> bool: return e.id == "stone")[0]
	_check(int(stone_sell.price) == 5, "파는 값은 그대로")
	t.unassign("tax_officer")
	# 저장 · 불러오기
	var saved: Dictionary = t.shop.to_dict()
	var copy := ShopLogic.new(t)
	copy.load_dict(saved)
	_check(copy.state == "unlocked" and copy.discount_used == t.shop.discount_used and copy.stock.size() == t.shop.stock.size(), "상점 저장 · 불러오기")
	_check(shop.id == "shop", "상점 건물")


func _test_oath() -> void:
	var t := _flat()
	t.rng.seed = 6
	t.residents = 10
	_plain(t)
	t.day = 7
	_check(t.castle.ghoul_block_reason() == "서약의 밤 새벽에만", "서약의 밤 새벽에만 (C-022 꺼 둠)")
	t.day = 8
	t.blood = 100
	t.castle.add_prisoner("bandit")
	var loyal: Dictionary = t.book.people[0]
	loyal.loyalty = 70
	var friend: Dictionary = t.book.people[1]
	friend.friends.append(loyal.id)
	loyal.friends.append(friend.id)
	var candidates: Array[Dictionary] = t.castle.ghoul_candidates()
	_check(candidates.any(func(c: Dictionary) -> bool: return c.kind == "prisoner") and candidates.any(func(c: Dictionary) -> bool: return c.id == loyal.id),
		"구울 후보: 포로 + 충성 60↑ 영지민")
	t.book.set_job(loyal, "")
	var workers: int = t.builders()
	t.castle.make_ghoul("prisoner", t.castle.prisoners[0].id)
	t.castle.make_ghoul("resident", loyal.id)
	_check(t.book.ghouls.size() == 2 and t.blood == 60 and t.builders() == workers + 2, "구울 2명: 피 20씩, 짓는 사람 +2")
	_check(t.residents == 9 and friend.memories.any(func(m: Dictionary) -> bool: return m.key == "family_ghoul") and int(t.scale_ledger.get("구울", 0)) == -2,
		"영지민이 구울이 되면 명단에서 빠지고, 친구 기분 −10, 저울 −2")
	t.castle.make_ghoul("resident", t.book.people[2].id)
	_check(t.castle.ghoul_block_reason().begins_with("한 번에 구울 3명"), "한 의식에 구울 3명까지")
	# 구울 식사: 피가 없으면 굶고, 3일이면 날뜀
	t.blood = 0
	for i in 3:
		t.castle.vampire_meal(0)
	_check(t.book.ghouls.size() == 3 and t.book.ghouls.all(func(g: Dictionary) -> bool: return g.get("rampage", false)) and t.castle.lines.any(func(l: String) -> bool: return l.contains("눈이 뒤집혔습니다")),
		"굶주린 구울 3일 → 눈이 뒤집힘 (다음 날 전투 사건 「날뛰는 구울」, C-017)")


func _test_meal_and_capture() -> void:
	var run := _field_run()
	var t: TerritoryLogic = run.territory
	run.leave_territory()
	t.blood = 10
	run.depart()
	_check(t.blood == 7 and run.last_meal.lord_fed and run.lord_hp_penalty == 0, "해 질 녘 출발: 영주 식사 피 3")
	run.night_done = true
	run.finish_return()
	t.blood = 2
	run.depart()
	var encounter: EncounterData = run.make_field_encounter(["wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST)
	var lord: UnitData = run.party_member(encounter, encounter.party.find(load("res://data/units/lord.tres")))
	var base: UnitData = (load("res://data/units/lord.tres") as UnitData).at_level(lord.level)
	_check(t.blood == 2 and run.lord_hp_penalty == 15 and lord.max_hp == roundi(base.max_hp * 0.85), "피가 모자라면 영주 굶주림: 이 밤 최대 HP −15%")
	# 포로 잡기: 제압한 도적 → 귀환하면 감옥
	var battle_encounter: EncounterData = run.make_field_encounter(["bandit", "wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST)
	var battle := BattleLogic.from_encounter(battle_encounter, run)
	for u in battle.units:
		if u.team == BattleUnit.Team.ENEMY:
			if u.data.id == "bandit":
				u.subdued = true
			else:
				u.hp = 0
	run.record_battle(battle, battle_encounter)
	_check(run.captives == ["bandit"], "제압한 도적 = 포로 (전리품 없음)")
	var field := FieldLogic.new(load(run.plan.field_map), load("res://data/field/rules.tres"), run.current_day())
	run.end_field_night(field)
	_check(t.castle.prisoners.size() == 1 and run.last_night.prisoners.size() == 1, "귀환: 포로는 지하 감옥으로, 새벽 소식에 한 줄")
	# C-022: 혈족 · 피의 서약 꺼 둠 → 혈족 테스트는 _test_oath와 같이 뺌
	_check(run.meal_cost() == 3, "식사: 영주 피 3 (혈족 없음, C-022)")


func _test_lumber_yard() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	var t := _open(TerritoryLogic.new(m, _rules2()))
	t.rules.critical_per_efficiency = 0.0
	t.rules.migrate_per_day = 0  # 이주민이 오면 결과가 흔들림
	t.food = 99
	# 숲 바로 옆 빈 땅 찾기
	var spot := Vector2i(-1, -1)
	for y in 19:
		for x in 19:
			if spot.x < 0 and t.place_block_reason("lumber_yard", Vector2i(x, y)) == "":
				var probe: Dictionary = {"id": "lumber_yard", "pos": Vector2i(x, y)}
				if t.next_to_ground(probe, "F"):
					spot = Vector2i(x, y)
	_check(spot.x >= 0 and TerritoryLogic.building_data("lumber_yard").unlock_stage == 1, "벌목장은 1단계, 숲 옆 자리 %s" % spot)
	t.wood = 10  # 창고에 원료가 있게
	var wood: int = t.wood
	t.place("lumber_yard", spot)
	_check(t.available("wood") == wood - 5, "벌목장 비용: 금화 10 · 나무 5 · 돌 5 (나무·돌은 건축 영지민이 날라 옴)")
	var yard: Dictionary = t.buildings[-1]
	_deliver(t)
	var hans: Dictionary = t.book.people[0]
	t.book.set_job(hans, "gather", yard.uid)
	wood = t.wood
	var report: Array[String] = t.advance_day()
	_check(hans.job == "gather" and hans.work == yard.uid, "0일: 짓는 동안 한스를 채집 칸에 보내 두면 완공된 날부터 앉아 일함")
	_check(t.wood > wood and report.any(func(l: String) -> bool: return l.begins_with("벌목장: 나무 +")),
		"한스가 벌목장에서 나무를 만들어 창고로 (원료 없음, 2026-12-11: 나무 %d → %d)" % [wood, t.wood])
	t.book.set_job(hans, "build")
	wood = t.wood
	report = t.advance_day()
	_check(t.book.seated(yard.uid).is_empty() and report.any(func(l: String) -> bool: return l.contains("벌목장: 칸에 앉은 영지민이 없어")), "채집 칸이 비면 멈춤 (한스는 건축 · 그레타는 칸 없는 채집)")


func _test_shifts() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	var shift_rules: TerritoryRules = _rules2()
	shift_rules.start_village = []  # 노숙 계산 그대로 (시작 움막은 _test_start)
	var t := _open(TerritoryLogic.new(m, shift_rules))
	_real_cellar(t)
	t.rules.critical_per_efficiency = 0.0
	t.rules.migrate_per_day = 0
	t.food = 99
	t.day = 0  # 0일 낮부터 (아직 밤이 없었음)
	t.buildings.append({"uid": t.next_uid, "id": "sawmill", "pos": Vector2i(30, 2), "days_left": 0, "assigned": "", "level": 1, "upgrading": false})
	t.next_uid += 1
	var yard: Dictionary = t.buildings[-1]
	var hans: Dictionary = t.book.people[0]
	var greta: Dictionary = t.book.people[1]
	t.book.set_job(hans, "gather", yard.uid)
	hans.shift = "night"
	hans.fatigue = 50
	t.wood = 0
	var wood: int = t.wood
	var report: Array[String] = t.advance_day()
	_check(t.wood == wood and not report.any(func(l: String) -> bool: return l.contains("제재소")), "밤 근무 한스: 낮엔 제재소 산출 없음 (멈춤 경고도 없음)")
	_check(hans.fatigue == 26, "밤 근무 한스는 06:00~14:00 낮잠 (집 없이 노숙 −3 × 8 → 피로 50 → 26, 실제 %d)" % hans.fatigue)
	t.wood = 20  # 밤 가공 원료 (C-021)
	wood = t.wood
	var plank0: int = t.plank
	var night: Array[String] = t.night_work()
	var made: int = t.plank - plank0
	_check(made >= 3 and t.wood == wood - made * 2 and night.any(func(l: String) -> bool: return l.begins_with("밤 근무 제재소: 판자 +")),
		"밤 근무: 제재소 가공 절반 × 효율 −10%% → 나무 2개씩 써서 판자 바로 (%d개, %s)" % [made, ", ".join(night)])
	_check(hans.fatigue == 50, "밤새 일함 (22:00~06:00): 피로 +3 × 8 → 50 (실제 %d)" % hans.fatigue)
	_check(t.night_work().is_empty(), "같은 밤은 한 번만")
	# 연속 근무: 낮 +48 · 밤 +24 → 다음 날 80에서 멈춤
	greta.shift = "both"
	greta.fatigue = 0
	t.advance_day()  # 이미 밤을 했으니 바로 낮
	_check(greta.fatigue == 48, "연속 근무 낮 (06:00~22:00): 피로 0 → 48 (실제 %d)" % greta.fatigue)
	t.night_work()
	_check(greta.fatigue == 72, "연속 근무 밤: 48 → 72 (실제 %d)" % greta.fatigue)
	t.advance_day()
	_check(greta.fatigue == 81 and t.book.efficiency(greta) == 0.0 and not t.book.works_in(greta, "day"), "피로 80↑: 일 안 함 (81에서 멈춤, 실제 %d)" % greta.fatigue)
	_check(t.book.mood_reasons(greta).any(func(r: Dictionary) -> bool: return r.text == "너무 지침" and r.value == -8), "피로 80↑: 기분 −8 「너무 지침」")
	t.night_work()
	_check(greta.fatigue == 57, "너무 지친 영지민은 밤 근무 대신 잠 (노숙 −3 × 8 → 57, 실제 %d)" % greta.fatigue)
	greta.fatigue = 60
	var tired_eff: float = t.book.efficiency(greta)
	greta.fatigue = 0
	_check(is_equal_approx(t.book.efficiency(greta) - tired_eff, 0.3), "피로 60↑ 녹초: 효율 −30%")
	greta.fatigue = 35
	_check(is_equal_approx(t.book.efficiency(greta) - tired_eff, 0.2), "피로 30↑ 지침: 효율 −10%")
	greta.fatigue = 0
	# 밤 근무로 피로 100 → 쓰러짐, 다음 날 오전 일 못 함
	greta.shift = "night"
	greta.fatigue = 79
	t.advance_day()
	greta.fatigue = 79  # 낮잠 회복은 빼고
	var down_lines: Array[String] = t.night_work()
	_check(greta.fatigue == 100 and int(greta.late_day) == t.day and not t.book.can_rest_work(greta, "day") and down_lines.any(func(l: String) -> bool: return l.contains("쓰러져")),
		"밤 근무로 피로 100: 쓰러져 다음 날 오전 일 못 함")
	greta.shift = "day"
	greta.fatigue = 0
	greta.late_day = -1
	# 밤 근무 일꾼: 짓는 건물 반나절씩
	_shop(t, Vector2i(1, 1))  # 건축 칸 (C-059)
	t.book.set_job(hans, "build")
	hans.fatigue = 0
	_rich(t)
	t.book.set_job(greta, "build")  # 낮에 짓는 사람이 있어야 주문할 수 있음
	t.place("tax_office", Vector2i(24, 14))
	var house: Dictionary = t.buildings[-1]
	t.slept_day = -1
	t.book.assign_jobs()
	t.slept_day = -1
	var lines: Array[String] = t.night_work()
	_check(house.days_left == 0 and lines.any(func(l: String) -> bool: return l.begins_with("밤사이 완공: ")), "밤 근무 건축 영지민: 밤새 현장 하나를 다 지음 (공사 10초 ≪ 8시간)")
	var copy := TerritoryLogic.from_dict(m, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.book.by_id(hans.id).shift == "night" and copy.slept_day == t.slept_day, "저장: 근무·밤 처리한 날")


func _test_hours() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	var t := _open(TerritoryLogic.new(m, _rules2()))
	t.rules.critical_per_efficiency = 0.0
	t.rules.migrate_per_day = 0
	t.food = 99
	t.day = 0
	t.buildings.append({"uid": t.next_uid, "id": "sawmill", "pos": Vector2i(30, 2), "days_left": 0, "assigned": "", "level": 1, "upgrading": false})
	t.next_uid += 1
	var yard: Dictionary = t.buildings[-1]
	var hans: Dictionary = t.book.people[0]
	t.book.set_job(hans, "gather", yard.uid)
	hans.fatigue = 0
	var wood: int = t.wood  # 시작 창고 나무 40 (C-021: 제재소은 나무 → 판자)
	var plank: int = t.plank
	for i in 6:
		t.work_hour()
	var half: int = t.plank - plank
	_check(t.hour == 6 and t.minute == 360 and half >= 3 and half <= 12 and t.wood < wood, "6시간 (12:00): 한스가 만든 판자를 창고로 날라 옴 (+%d, 나무 %d → %d)" % [half, wood, t.wood])
	_check(hans.fatigue == 18, "일하는 한스 6시간: 피로 +3 × 6 = 18 (실제 %d)" % hans.fatigue)
	var report: Array[String] = t.advance_day()
	var line: String = ""
	for l in report:
		if l.begins_with("제재소: 판자 +"):
			line = l
	_check(t.hour == 0 and t.day == 1, "18:00 보고: 남은 6시간을 빨리 감고 다음 날로")
	var made: int = int(line.get_slice("+", 1).get_slice(" ", 0))
	_check(made >= t.plank - plank and made >= 10, "보고 줄은 하루에 만든 판자 합 (%s, 창고에 들어온 판자 +%d)" % [line, t.plank - plank])
	_check(hans.fatigue == 48, "16시간 근무 (06:00~22:00): 피로 +48 (실제 %d)" % hans.fatigue)
	# 공사: 징세소 120분 (C-153) — 저장해도 진행이 남음
	_rich(t)
	t.book.set_job(t.book.people[1], "build")  # 그레타가 지음
	t.place("tax_office", Vector2i(24, 14))
	var house: Dictionary = t.buildings[-1]
	_deliver(t, false)
	var before: int = t.build_minutes_left(house)
	var guard: int = 0
	while t.logistics.crew_on(house.uid, false) == 0 and guard < 120:
		t.work_until(t.minute + 1)
		guard += 1
	t.work_until(t.minute + 4)
	var left: int = t.build_minutes_left(house)
	_check(before == 120 and left >= 115 and left <= 117, "공사: 건축 영지민이 붙어 4분 → 남은 시간 %d → %d분" % [before, left])
	var copy := TerritoryLogic.from_dict(m, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.minute == t.minute and copy.build_minutes_left(copy.buildings[-1]) == left, "저장: 낮 시각 · 공사 진행")
	t.work_until(t.minute + 120)
	_check(house.days_left == 0, "120분이 차면 완공")
	# 06:00 정리는 하루 한 번 (화면이 들어오자마자 부름)
	var g := _open(TerritoryLogic.new(m, t.rules))
	g.day = 0
	var g_yard := _put_building(g, "lumber_yard", _spot(g, "lumber_yard"))
	g.book.set_job(g.book.people[0], "gather", g_yard.uid)
	g.book.people[0].shift = "day"
	g.wood = 0
	g.food = 99
	g.start_day()
	_check(g.day_started and g.start_day().is_empty(), "06:00 정리는 한 번만 (두 번째는 빈 배열)")
	_check(g.change_since_yesterday("wood") == 0, "0일: 어제 기록이 없으면 ▲▼ 0")
	# 낮 도중 저장 → 불러와도 채집·보고가 이어짐
	var wood0: int = g.wood
	for i in 6:
		g.work_hour()
	var g2 := TerritoryLogic.from_dict(m, g.rules, JSON.parse_string(JSON.stringify(g.to_dict())))
	var gather_line: String = ""
	for l in g2.advance_day():
		if l.begins_with("벌목장"):
			gather_line = l
	var got: int = g2.wood - wood0
	_check(got >= 3 and gather_line.contains("나무 +%d" % got),
		"낮 도중 저장 → 불러오기: 벌목장 나무가 바로 자원에, 보고는 하루 합 (나무 +%d, %s)" % [got, gather_line])
	# 어제 이맘때와 비교: 다음 날 06:00은 어제 06:00, 3시간 뒤는 어제 09:00과
	g2.start_day()
	_check(g2.change_since_yesterday("wood") == g2.wood - wood0, "다음 날 06:00: 어제 06:00보다 %+d" % g2.change_since_yesterday("wood"))
	for i in 3:
		g2.work_hour()
	var yesterday_9: int = int(g2.yesterday_snaps[3].wood)
	_check(g2.change_since_yesterday("wood") == g2.wood - yesterday_9, "09:00: 어제 09:00 나무(%d)와 비교" % yesterday_9)


func _test_home_pref() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	var t := _open(TerritoryLogic.new(m, _rules2()))
	t.residents = 3  # 오두막 2채 = 정원 4 → 빈자리 하나
	_plain(t)
	_rich(t)
	_house_at(t, true)  # 성 가까이 (C-038: 폐허 수리 대신 새로)
	_house_at(t, false)
	_deliver(t)
	var houses: Array[Dictionary] = t.buildings.filter(func(b: Dictionary) -> bool: return b.id == "house")
	var near: int = houses[0].uid
	var far: int = houses[1].uid
	var p: Dictionary = t.book.people[0]
	var preview: Dictionary = t.book.home_mood_preview(p, far)
	_check(preview.has("mood") and preview.reasons is Array, "미리보기: 기분·공포 변화와 이유 (%s)" % [preview])
	_check(t.book.set_home(p, far) and p.home == far and p.home_pref == far, "집 직접 고르기")
	t.book.assign_homes()
	t.advance_day()
	_check(p.home == far, "새벽 자동 배정이 직접 고른 집을 덮어쓰지 않음")
	var q: Dictionary = t.book.people[1]
	_check(t.book.set_home(q, 0) and q.home == 0 and q.home_pref == -1, "내보내기 → 집 없음 (노숙)")
	t.book.assign_homes()
	_check(q.home == 0, "내보낸 영지민은 빈 집이 있어도 노숙 그대로")
	_check(t.book.place_text(near) != "", "자리 효과 한 줄: %s" % t.book.place_text(near))
	var copy := TerritoryLogic.from_dict(m, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.book.by_id(p.id).home_pref == far, "저장: 직접 고른 집")
	t.demolish(far)
	t.book.assign_homes()
	_check(p.home_pref == 0 and p.home != far, "고른 집이 없어지면 다시 자동")


func _test_swap_home() -> void:
	var t := _flat()
	t.residents = 5
	_plain(t)
	var one := _put_building(t, "house", Vector2i(0, 0))  # 오두막 = 2명
	var two := _put_building(t, "house", Vector2i(8, 0))
	var book: ResidentBook = t.book
	var a: Dictionary = book.people[0]
	var b: Dictionary = book.people[1]
	var c: Dictionary = book.people[2]
	var d: Dictionary = book.people[3]
	var e: Dictionary = book.people[4]
	var settle := func(homes: Array) -> void:
		for i in 5:
			book.people[i].home = int(homes[i])
			book.people[i].home_pref = 0
	settle.call([one.uid, one.uid, two.uid, two.uid, 0])
	_check(t.home_beds(one) == 2 and book.living_in(one.uid) == 2, "준비: 꽉 찬 오두막 둘 · 노숙 하나")
	var look: Dictionary = book.swap_home_preview(a, c, one.uid)
	_check(look.has("old_mood") and int(a.home) == one.uid and int(c.home) == two.uid, "미리 보기 뒤 두 사람의 집 그대로")
	_check(book.swap_home(a, c, one) and int(c.home) == one.uid and int(a.home) == two.uid and book.homeless().size() == 1 and int(a.home_pref) == two.uid, "집 있는 사람 → 둘이 맞바뀜 · 노숙 수 그대로")
	_check(not book.swap_home(a, d, one) and not book.swap_home(c, b, one) and int(a.home) == two.uid and int(d.home) == two.uid, "이 집에 안 사는 사람 · 이미 이 집 사람은 못 바꿈")
	settle.call([one.uid, one.uid, two.uid, two.uid, 0])
	_check(book.swap_home(a, e, one) and int(e.home) == one.uid and int(a.home) == 0 and int(a.home_pref) == 0, "노숙하는 사람 + 빈자리 없음 → 살던 사람이 노숙 (「내보내기」로는 안 침)")
	settle.call([one.uid, one.uid, two.uid, 0, 0])
	d.home_pref = -1  # 오늘 내보낸 사람: 자동으로 빈자리를 안 채움
	d.out_day = t.day
	_check(book.swap_home(a, e, one) and int(e.home) == one.uid and int(a.home) == two.uid, "다른 집에 빈자리가 있으면 살던 사람은 거기로")
	# 모험가 자리
	settle.call([one.uid, 0, two.uid, two.uid, 0])
	b.home_pref = -1
	b.out_day = t.day
	e.home_pref = -1
	e.out_day = t.day
	var h: Dictionary = {"id": "h1", "name": "가렛", "star": 2, "home": one.uid}
	t.hunters = [h] as Array[Dictionary]
	_check(int(book.swap_home_preview(h, c, one.uid).old_mood) == 0 and book.swap_home(h, c, one) and int(c.home) == one.uid and int(h.home) == two.uid, "모험가와 영지민도 맞바뀜")
	_check(book.swap_home(h, b, two) and int(b.home) == two.uid and int(h.home) == 0, "노숙하는 영지민이 오면 모험가는 빈자리 없이 노숙")
	t.hunters = [] as Array[Dictionary]
	# 서로 좋아하는 둘
	settle.call([one.uid, one.uid, two.uid, two.uid, 0])
	t.life.crushes = [[int(a.id), int(c.id)]]
	t.life.couples = []
	var with_a: String = "♥ %s 함께 삶" % BattleTypes.josa(String(a.name), "과", "와")
	_check((book.home_mood_preview(c, one.uid).reasons as Array).any(func(r: String) -> bool: return r.begins_with(with_a)) and not (book.swap_home_preview(a, c, one.uid).reasons as Array).any(func(r: String) -> bool: return r.begins_with(with_a)), "빈자리로 가면 「함께 삶」, 그 사람과 바꾸면 없음")
	_check((book.swap_home_preview(b, c, one.uid).reasons as Array).any(func(r: String) -> bool: return r.begins_with(with_a)), "같은 집의 다른 사람과 바꾸면 「함께 삶」")
	_check(book.swap_home(a, c, one) and t.life.couples.is_empty() and t.life.crushes.size() == 1, "좋아하는 둘을 맞바꿔도 연인이 안 됨")
	t.life.crushes = []


func _test_goal_hint() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	var t := _open(TerritoryLogic.new(m, _rules2()))
	# 칸 없는 채집 영지민 (그레타, C-059: 칸 없는 채집은 없음) → 쉬는 중
	_check(t.book.idle_reason(t.book.people[1]) == "no_seat" and t.work_status().any(func(x: Dictionary) -> bool: return x.id == "idle"), "칸 없는 채집 영지민 → 쉬는 중 (칸 없음)")
	# 「일 현황」 (screens.md ⑧-1, C-059): 건축공을 기다리는 현장 · 건축공이 없으면 빨강 + 「건축공 1명 더?」
	t.day = 1
	t.stone = 40
	t.book.set_job(t.book.people[0], "")
	t.book.set_job(t.book.people[1], "")
	t.wood += 20
	_check(t.place("hovel", _spot(t, "hovel")), "움막 주문 (비용은 바로)")
	var waiting: Array = t.work_status().filter(func(x: Dictionary) -> bool: return x.id == "waiting")
	_check(not waiting.is_empty() and waiting[0].red and waiting[0].builder_plus and t.work_status()[0].id == "idle",
		"건축공을 기다리는 현장 + 건축공 0 → 「건축공을 기다림」 빨강 · 「건축공 1명 더?」, 쉬는 영지민이 맨 위")
	t.book.add_builder()
	t.book.add_builder()
	_check(t.work_status().all(func(x: Dictionary) -> bool: return x.id != "idle"), "「건축공 1명 더?」 → 쉬는 영지민이 건축 칸으로")
	_deliver(t)
	# 쉬는 영지민 (주인인데 앉을 칸 없음)
	t.day = 5
	var greta: Dictionary = t.book.people[1]
	_check(not t.book.set_job(greta, "owner") and t.book.seat(greta, 0), "칸 없는 일은 못 고름 (C-052: 일 = 건물 칸)")
	_check(t.book.idle_reason(greta) == "none" and t.work_status().any(func(x: Dictionary) -> bool: return x.id == "idle" and x.count == 1), "칸에서 뺀 영지민 → 「일 현황」 노는 영지민 1")
	# 쓰러진 영지민 · 성 옆 영지민
	t.book.set_job(greta, "build")
	greta.fatigue = 85
	t.book.assign_jobs()
	_check(t.book.idle_reason(greta) == "rest" and t.warnings().any(func(x: Dictionary) -> bool: return x.id == "tired" and x.count == 1), "너무 지친 영지민 (1) → 쉬는 중")
	greta.fatigue = 0
	_rich(t)
	_house_at(t, true)  # 성 6칸 안
	var far := Vector2i(-1, -1)
	for y in m.rows.size():
		for x in m.rows[y].length():
			var pos := Vector2i(x, y)
			if far.x < 0 and t.place_block_reason("house", pos) == "" and (Vector2(pos) + Vector2.ONE).distance_to(t.castle_center()) > 8.0:
				far = pos
	_deliver(t)
	t.book.set_home(t.book.people[0], t.buildings[0].uid)
	t.place("house", far)
	_deliver(t)
	_check(not t.warnings().any(func(x: Dictionary) -> bool: return x.id == "castle_neighbor"), "C-022: 「성 옆에서 잠 못 자는 영지민」 경고 없음")
	# 피 보관이 거의 참 (C-022: 영주 집)
	t.buildings.append({"uid": t.next_uid, "id": "tax_office", "pos": Vector2i(0, 0), "days_left": 0, "assigned": "", "level": 1, "upgrading": false})
	t.next_uid += 1
	t.book.set_job(t.book.people[0], "owner", t.buildings[-1].uid)  # 징세소 주인 (주인 없는 건물 경고가 안 뜨게)
	t.blood = t.blood_cap()
	_check(t.warnings().size() <= 5, "경고는 최대 5개")
	var full: Array = t.warnings().filter(func(x: Dictionary) -> bool: return x.id == "blood_full")
	_check(not full.is_empty() and full[0].targets.is_empty(), "영주 집 피 보관이 거의 참 (C-022: 승급하면 늘어남)")
	t.blood = 0
	var far_uid: int = t.buildings.filter(func(b: Dictionary) -> bool: return b.id == "house")[-1].uid
	t.book.set_home(t.book.people[0], far_uid)
	t.book.set_home(greta, far_uid)
	_check(t.warnings().is_empty(), "막힌 곳이 없으면 경고 없음 (숨김): %s" % [t.warnings().map(func(x: Dictionary) -> String: return x.id)])


## 건물 칸 [−][+] · 건축 [−][+] (residents.md 7-1, C-020)
func _test_job_buttons() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	var t := _open(TerritoryLogic.new(m, _rules2()))
	t.residents = 6
	_plain(t)
	_rich(t)
	_shop(t)  # 건축 칸 (C-059: 건축공은 건축소 칸에 앉아야 함)
	t.book.add_builder()
	t.place("lumber_yard", Vector2i(30, 2))
	var yard: Dictionary = t.buildings[-1]
	_deliver(t)
	var book: ResidentBook = t.book
	_check(book.sent_to(yard.uid).is_empty() and book.free_seats(yard) == 2, "새 벌목장: 채집 칸 0/2 (자동으로 안 채움)")
	_check(t.work_status().any(func(x: Dictionary) -> bool: return x.id == "empty_gather" and x.count == 2) and t.empty_chair(yard) == "yellow", "「일 현황」 채집 칸 빔 (2) · 지도 노란 빈 의자")
	var lazy: Dictionary = book.people[-1]
	book.set_job(lazy, "")
	lazy.skills = {"wood": 2}
	_check(book.seat_best(yard) and book.sent_to(yard.uid) == [lazy] and lazy.job == "gather", "[+] → 쉬는 영지민 중 벌목 솜씨가 높은 사람부터 채집 칸에")
	_check(book.set_job(book.people[2], "gather", yard.uid) and book.free_seats(yard) == 0, "상태창에서 채집 · 벌목장 칸 고르기 → 2/2")
	_check(not book.set_job(book.people[3], "gather", yard.uid), "꽉 찬 칸은 못 고름")
	_check(not book.seat_best(yard), "꽉 찬 칸은 [+]도 못 함")
	var y: Dictionary = t.daily_yield(yard)
	_check(y.has("wood") and y.wood > 0.0, "산출 예상: 나무 %.1f/일 (2026-12-11 벌목장 = 나무)" % y.get("wood", 0.0))
	var out: Dictionary = book.unseat_last(yard.uid)
	_check(not out.is_empty() and out.job == "idle" and out.job_pref == "" and book.free_seats(yard) == 1, "[−] → 칸에서 뺀 영지민은 일 없음 (C-059: 칸 없는 채집은 없음)")
	var builders: int = t.builders()
	_check(book.remove_builder() and t.builders() == builders - 1, "건축공 [−] → 일 없음")
	_check(book.add_builder() and t.builders() == builders, "건축공 [+] → 쉬는 영지민을 건축 칸으로")
	book.unseat_last(yard.uid)
	_check(float(t.daily_yield(yard).get("plank", 0.0)) == 0.0, "벌목장 칸 0 → 산출 0")
	book.set_job(book.people[1], "gather", yard.uid)
	var copy := TerritoryLogic.from_dict(m, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.book.by_id(book.people[1].id).work_pref == yard.uid and copy.book.by_id(book.people[1].id).job == "gather", "저장: 고른 일 · 칸")
	# 예전 저장 (일꾼 · 일손 · 자동) → 일 4종
	var old: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	var people: Array = old.book.people
	people[0].job_pref = "worker"
	people[1].job_pref = "hand"
	people[1].work_pref = yard.uid
	people[2].job_pref = ""
	people[2].job = "hand"
	people[2].work = yard.uid
	people[3].job_pref = "idle"
	people[4].job_pref = ""
	people[4].job = "worker"
	var up := TerritoryLogic.from_dict(m, t.rules, old)
	var jobs: Array = up.book.people.slice(0, 5).map(func(p: Dictionary) -> String: return "%s:%d" % [p.job_pref, 1 if p.work_pref == yard.uid else 0])
	_check(jobs == [":0", "gather:1", "gather:1", ":0", "build:0"], "예전 저장: 칸 없는 일꾼 → 노는 영지민 (C-052) · 건축 칸에 있던 일꾼 → 건축공, 일손 → 그 건물 칸의 일, 놀게 함 → 노는 영지민 (%s)" % [jobs])


## C-059: 생산은 바로 자원 · 상한이면 멈춤 · 넘침 · 저장 · 옛 저장 옮기기
func _test_logistics() -> void:
	var t := _flat()
	_real_cellar(t)
	t.rules.critical_per_efficiency = 0.0
	t.rules.migrate_per_day = 0
	t.food = 999
	t.plank = 0  # _flat의 판자 · 벽돌 200 (상한 밖)
	t.brick = 0
	var lg: Logistics = t.logistics
	_check(lg.capacity("wood") == 40 and lg.capacity("plank") == 20 and lg.capacity("ore") == 10 and lg.capacity("steel") == 10 and lg.capacity("grain") == 30,
		"영주 집 기본 상한: 나무 40 · 판자 20 · 철광석 · 강철 10 · 곡식 30")
	var store := _put_building(t, "storehouse", Vector2i(0, 20))
	_check(lg.capacity("wood") == 100 and lg.capacity("plank") == 50 and lg.capacity("ore") == 30 and lg.capacity("grain") == 60, "창고 1채: 나무 +60 · 판자 +30 · 철광석 +20 · 곡식 +30")
	store.level = 2
	_check(lg.capacity("wood") == 190 and lg.capacity("plank") == 95 and t.home_name(store) == "중형 창고", "중형 창고: 나무 +150 · 판자 +75 (C-190, %d · %d)" % [lg.capacity("wood"), lg.capacity("plank")])
	store.level = 3
	_check(lg.capacity("wood") == 280 and t.home_name(store) == "대형 창고" and t.home_name(store, 1) == "창고", "대형 창고: 나무 +240 (%d)" % lg.capacity("wood"))
	store.level = 2
	store.level = 1
	# 생산 → 바로 자원
	var yard := _put_building(t, "lumber_yard", Vector2i(0, 0))
	t.book.set_job(t.book.people[0], "gather", yard.uid)
	t.wood = 0
	_hours(t, 2)
	_check(t.wood >= 1 and lg.deposits.any(func(d: Dictionary) -> bool: return d.res == "wood"), "벌목장: 45분마다 나무 1이 바로 자원에 (나무 %d, 「+1 나무」 알림)" % t.wood)
	# 상한이면 멈춤
	t.wood = lg.capacity("wood")
	_hours(t, 2)
	_check(t.wood == lg.capacity("wood") and lg.stop_reason(yard) == "full" and lg.action(lg.agents.get("p:%d" % t.book.people[0].id, {})).is_empty(), "나무가 상한이면 벌목장은 멈춤 (그 자리에서 쉼)")
	_check(t.warnings().any(func(w: Dictionary) -> bool: return w.id == "store_full" and w.targets[0].id == "storehouse"), "경고: 창고가 가득 차 쉬는 건물 → 창고")
	# 넘침: 한꺼번에 들어온 것은 다 들어오고 창
	t.gain("wood", 10)
	var rows: Array[Dictionary] = lg.overflow_rows()
	_check(t.wood == lg.capacity("wood") + 10 and lg.overflowing() and rows.size() == 1 and rows[0].res == "wood" and int(rows[0].over) == 10 and int(rows[0].incoming) == 10,
		"상한 위로 들어옴 → 넘침 (%s)" % [rows])
	lg.discard("wood", 10)
	_check(not lg.overflowing() and lg.incoming.is_empty(), "버리면 넘침이 풀림")
	t.demolish(store.uid)
	_check(lg.capacity("wood") == 40 and lg.overflowing(), "창고를 철거하면 상한이 줄어 넘침")
	lg.discard("wood", t.wood - 40)
	# 원료 없음
	var mill := _put_building(t, "sawmill", Vector2i(8, 0))
	t.wood = 1
	_check(lg.stop_reason(mill) == "input", "제재소: 나무 2가 없으면 「원료 없음」")
	# 저장
	t.plank = 7
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.wood == t.wood and copy.plank == 7, "저장 → 불러오기: 자원")
	# 옛 저장 (C-059 전): 보관 칸 · 더미 · 출고 칸 · 철 · 텃밭 · 건축소 없음 → 옮김
	var old: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	old.erase("c059")
	old.logistics = {"stores": {"0": {"wood": 10, "iron": 2}}, "piles": [{"x": 1, "y": 1, "res": "stone", "n": 4}]}
	old.buildings = (old.buildings as Array).filter(func(b: Dictionary) -> bool: return b.id != "carpenter")
	old.buildings.append({"uid": 90, "id": "garden", "x": 0, "y": 5, "days_left": 0, "assigned": "", "level": 1, "cost": {"wood": 6}})
	old.buildings.append({"uid": 91, "id": "quarry", "x": 4, "y": 5, "days_left": 0, "assigned": "", "level": 1, "output": {"stone": 3}})
	var moved := TerritoryLogic.from_dict(t.map, t.rules, old)
	_check(moved.wood == 16 and moved.steel == 2 and moved.stone == 7, "옛 저장: 창고 칸 · 더미 · 출고 칸 → 자원, 철 → 강철, 텃밭 → 비용 전부 (나무 %d · 강철 %d · 돌 %d)" % [moved.wood, moved.steel, moved.stone])
	_check(moved.count_built("carpenter") == 1 and not moved.buildings.any(func(b: Dictionary) -> bool: return b.id == "garden"), "옛 저장: 건축소가 없으면 영주 집 옆에 1채 · 텃밭 없앰")


const CASTLE_ID: int = 0


## 다 지은 건물 하나를 그냥 놓음 (자원을 안 건드림)
func _put_building(t: TerritoryLogic, id: String, pos: Vector2i) -> Dictionary:
	t.buildings.append({"uid": t.next_uid, "id": id, "pos": pos, "days_left": 0, "assigned": "", "level": 1, "upgrading": false})
	t.next_uid += 1
	t.logistics.dirty = true
	t.book.assign_homes()
	t.book.assign_jobs()
	return t.buildings[-1]


## C-059 4장: 건축공은 현장 하나에 한 명 · 동시에 짓는 수 = 건축공 수 · 주문 순서
func _test_hauling_hands() -> void:
	var t := _flat()
	_rich(t)
	t.food = 999
	t.rules.migrate_per_day = 0
	t.book.set_job(t.book.people[0], "build")
	t.book.set_job(t.book.people[1], "build")
	var lg: Logistics = t.logistics
	t.place("house", Vector2i(0, 0))
	t.place("house", Vector2i(6, 0))
	t.place("house", Vector2i(12, 0))
	var most: int = 0
	var double: bool = false
	for i in 400:
		t.work_until(t.minute + 1)
		var busy: int = 0
		for b in t.buildings:
			var n: int = lg.crew_on(int(b.uid))
			busy += 1 if n > 0 else 0
			double = double or n > 1
		most = maxi(most, busy)
	_check(most == 2 and not double, "건축공 2명: 현장 둘을 동시에, 한 현장엔 한 명만 (가장 많을 때 %d곳)" % most)
	_check(t.under_construction() == 0, "현장 셋을 다 지음")


## C-100: 건축공이 현장으로 바로 출발 — 쉬다가 · 돌아가던 길에서 · 예비 현장이 다 찬 순간
func _test_builder_react() -> void:
	var t := _flat()
	_rich(t)
	t.food = 999
	t.rules.migrate_per_day = 0
	var p: Dictionary = t.book.people[0]
	t.book.set_job(p, "build")
	var lg: Logistics = t.logistics
	var shop_door: Vector2i = Vector2i.ZERO
	for b in t.buildings:
		if b.id == "carpenter":
			shop_door = lg.door(int(b.uid))
	var key: String = "p:%d" % p.id
	for i in 30:  # 건축소 앞에 와서 쉼
		p.satiety = 100
		t.work_until(t.minute + 1)
	var a: Dictionary = lg.agents.get(key, {})
	_check(not a.is_empty() and a.cell == shop_door and a.path.is_empty() and a.task.is_empty(), "건축공이 건축소 앞에서 쉼")
	# ① 쉬던 건축공: 놓는 순간 출발 (시계를 안 돌려도)
	t.place("house", Vector2i(0, 0))
	var first: Dictionary = t.buildings[-1]
	_check(a.task.get("type", "") == "build" and int(a.task.uid) == int(first.uid) and not a.path.is_empty(), "놓자마자 바로 현장으로 걸음 (5분 멍 없음)")
	for i in 200:  # 다 지음 → 건축소로 돌아가기 시작
		p.satiety = 100
		t.work_until(t.minute + 1)
		if t.under_construction() == 0 and not a.path.is_empty():
			break
	_check(t.under_construction() == 0 and a.task.is_empty() and not a.path.is_empty() and (a.path as Array)[-1] == shop_door, "다 지었고 다른 현장이 없으면 건축소로 돌아감")
	for i in 2:
		p.satiety = 100
		t.work_until(t.minute + 1)
	var mid: Vector2i = a.cell
	_check(mid != shop_door and not a.path.is_empty(), "돌아가는 중 (%s)" % [mid])
	# ② 돌아가던 길: 놓는 순간 그 자리에서 방향을 바꿈
	t.place("house", Vector2i(0, 8))
	var second: Dictionary = t.buildings[-1]
	_check(a.task.get("type", "") == "build" and int(a.task.uid) == int(second.uid) and (a.path as Array)[-1] in lg._site_spots(second) and a.cell == mid,
		"돌아가던 건축공이 걷던 자리에서 바로 현장으로 방향을 바꿈")
	# 둘레 여러 쪽에서 짓기 · 치우기: 서는 칸은 모두 현장 밖 옆 칸, 현장마다 첫 자리가 다름
	var site_box := Rect2i(second.pos, TerritoryLogic.building_data(second.id).size)
	_check(lg._site_spots(second).all(func(c: Vector2i) -> bool: return not site_box.has_point(c) and site_box.grow(1).has_point(c)), "공사 자리는 현장 둘레 옆 칸")
	var sides: Dictionary = {}
	for uid in 12:
		var ring: Array[Vector2i] = lg._mixed([Vector2i(-1, 0), Vector2i(2, 0), Vector2i(0, 2), Vector2i(0, -1)], [Vector2i(0, 0), Vector2i(1, 1)], str(uid))
		sides[ring[0]] = true
		_check(ring[-1] == Vector2i(0, -1), "위쪽 자리는 맨 나중")
	_check(sides.size() == 3, "일하러 서는 쪽이 왼쪽 · 오른쪽 · 아래로 갈림 (%d쪽)" % sides.size())
	# 건물 앞 일꾼 자리: 몇 명이든 소품까지 안 겹침
	var clash: Array[String] = []
	for b_id: String in WorkMotion.KIND:
		for n in range(1, 9):
			var spots: Array = WorkMotion.layout(b_id, 3, n).spots
			for i in n:
				for j in i:
					if (spots[i].box as Rect2).grow(-0.02).intersects((spots[j].box as Rect2).grow(-0.02)):
						clash.append("%s %d명" % [b_id, n])
	_check(clash.is_empty(), "일꾼 자리가 서로 안 겹침 %s" % [clash])
	# ②' 알림 없이 생긴 현장도 걷는 중에 1분 안에 봄 (안전장치)
	a.task = {}
	lg._go(a, shop_door)
	second.order = -99
	t.work_until(t.minute + 1)
	_check(a.task.get("type", "") == "build" and (a.path.is_empty() or (a.path as Array)[-1] in lg._site_spots(second)), "걷는 중에도 다음 1분에 현장을 다시 봄")
	for i in 200:
		p.satiety = 100
		t.work_until(t.minute + 1)
		if t.under_construction() == 0:
			break
	# ③ 예비 현장: 마지막 재료가 들어온 순간 출발
	t.wood = 0
	t.place("house", Vector2i(8, 0))
	var third: Dictionary = t.buildings[-1]
	_check(t.is_pending_site(third) and a.task.get("type", "") != "build", "나무가 없으면 예비 현장 · 건축공은 안 감")
	lg.add("wood", 99)
	_check(not t.is_pending_site(third) and a.task.get("type", "") == "build" and int(a.task.uid) == int(third.uid), "예비 현장에 재료가 다 찬 순간 출발")


## C-059 5장: 광산 → 제련소 (철광석 2 → 강철 1), 1단계부터 아무 데나
func _test_mine() -> void:
	var t := _flat()
	t.rules.critical_per_efficiency = 0.0
	t.rules.migrate_per_day = 0
	t.food = 999
	_check(t.place_block_reason("mine", Vector2i(0, 0)) == "", "광산: 1단계 · 빈 땅 아무 데나")
	var mine := _put_building(t, "mine", Vector2i(0, 0))
	var smelter := _put_building(t, "smelter", Vector2i(8, 0))
	t.ore = 0
	t.steel = 0
	_check(t.logistics.produce_res(mine) == "ore" and t.logistics.produce_res(smelter) == "steel" and t.logistics.stop_reason(smelter) == "input", "광산 = 철광석 · 제련소 = 강철 (철광석이 없으면 원료 없음)")
	t.book.set_job(t.book.people[0], "gather", mine.uid)
	t.book.set_job(t.book.people[1], "gather", smelter.uid)
	_hours(t, 8)
	_check(t.steel >= 1, "8시간: 광산 철광석 → 제련소 강철 %d (철광석 %d)" % [t.steel, t.ore])


## C-112 ②: 마법 재료 8 + 가공 2 = 상한 있는 재고 자원 · 「마법」 묶음 · 연마소 · 연금 공방 · 건물 재료 · 상점
func _test_magic_materials() -> void:
	var t := _flat()
	_real_cellar(t)
	t.rules.critical_per_efficiency = 0.0
	_check(t.logistics.capacity("mana_ore") == 10 and TerritoryLogic.resource_name("mana_ore") == "마석 원석" and t.logistics.group_of("arcane_ink") == "magic" and Logistics.BAR_GROUPS.has("magic"), "마석 원석: 상한 10 (영주 집) · 「마법」 묶음 · 이름")
	_put_building(t, "storehouse", Vector2i(16, 0))
	_check(t.logistics.capacity("moon_herb") == 30, "창고 1레벨: 마법 재료 상한 +20 (%d)" % t.logistics.capacity("moon_herb"))
	t.gain("mana_ore", 6)
	_check(t.logistics.stock("mana_ore") == 6 and t.items.get("mana_ore", 0) == 0 and t.logistics.group_rows("magic") == ["mana_ore"], "밤에 얻은 마석 원석은 창고로 (펼침 목록에 그 줄만)")
	var grinder := _put_building(t, "mana_grinder", Vector2i(0, 0))
	var lab := _put_building(t, "alchemy_lab", Vector2i(8, 0))
	_check(t.logistics.produce_res(grinder) == "mana_stone" and t.logistics.produce_res(lab) == "arcane_ink" and t.logistics.is_craft(grinder), "연마소 = 마석 · 연금 공방 = 마법 잉크 (주문 수만큼)")
	t.logistics.set_total("mana_ore", 6)
	t.logistics.set_craft_goal(grinder, 1)
	_check(t.logistics.has_input(grinder) and t.logistics.stop_reason(grinder) == "", "원석이 있으면 연마소가 일함")
	t.logistics.use_input(grinder)
	t.logistics._produce_one(grinder, "day")
	_check(t.logistics.stock("mana_stone") == 1 and t.logistics.stock("mana_ore") == 4, "마석 원석 2 → 마석 1")
	t.gain("moon_herb", 1)
	t.gain("soul_ash", 1)
	t.logistics.set_craft_goal(lab, 1)
	t.logistics.use_input(lab)
	t.logistics._produce_one(lab, "day")
	_check(t.logistics.stock("arcane_ink") == 1 and t.logistics.stock("moon_herb") == 0 and t.logistics.stock("soul_ash") == 0, "월광초 1 + 영혼 재 1 → 마법 잉크 1")
	var lamp: Dictionary = TerritoryLogic.building_data("streetlamp").cost()
	_check(int(lamp.get("mana_ore", 0)) == 1 and int(TerritoryLogic.building_data("mana_plant").cost().get("mana_stone", 0)) == 3 and int(TerritoryLogic.building_data("mana_grinder").cost().get("mana_ore", 0)) == 4, "건물 재료: 가로등 마석 원석 1 · 마력 발전소 마석 3 · 연마소 마석 원석 4")
	t.logistics.set_total("mana_ore", 0)
	_check(not t.can_pay(lamp), "마석 원석이 없으면 가로등을 못 지음")
	t.gain("mana_ore", 1)
	_check(t.can_pay(lamp), "마석 원석 1이 있으면 지음")
	_check(t.rules.shop_stock.any(func(s: Dictionary) -> bool: return s.id == "moon_herb") and t.rules.shop_stock.any(func(s: Dictionary) -> bool: return s.id == "alch_oil") and t.rules.shop_festival_bundles.any(func(s: Dictionary) -> bool: return s.key == "mana_ore"), "상점: 월광초 · 연금 기름 늘 · 장날 마석 원석 묶음")
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	var before: int = run.territory.logistics.stock("soul_ash")
	run._deposit("soul_ash", 3)
	_check(run.territory.logistics.stock("soul_ash") == before + 3 and run.territory.items.get("soul_ash", 0) == 0, "밤 전리품 영혼 재 → 영지 창고 (아이템 칸이 아니라)")


## C-256: ♥ 관계 세 가지 (서로 좋아함 · 연인 · 부부) · 같은 집이면 연인 · 떠나면 지움 · ♥인 둘만 +3
func _test_bonds() -> void:
	# 부부: 떠돌이 한스 · 그레타
	var w := _open(TerritoryLogic.new(load("res://data/territory/home_basin.tres"), load("res://data/territory/rules.tres")))
	w.gate.arrive_wanderers()
	w.gate.accept_wanderers()
	var hans: Dictionary = w.book.people[0]
	var greta: Dictionary = w.book.people[1]
	_check(w.life.bond_of(int(hans.id)).get("kind", "") == "spouse" and w.life.bond_text(hans) == "♥ 그레타와 부부" and not w.life._single(hans),
		"떠돌이 부부 → 「♥ 그레타와 부부」 · 고백에 안 뽑힘 (%s)" % w.life.bond_text(hans))
	var said: Array = ChatterLogic.new(w).topics(greta).filter(func(x: Dictionary) -> bool: return x.key == "crush")
	_check(not said.is_empty() and String(said[0].name) == "한스", "혼잣말에 진짜 상대 이름 (%s)" % [said])
	# 부부 카드
	var husband: Dictionary = w.gate._make_normal("m")
	var wife: Dictionary = w.gate._make_normal("f")
	husband.family = [wife.person]
	w.gate.applicants.assign([husband])
	w.gate.accept(0, GateLogic.AUTO_HOME)
	var hb: Dictionary = w.book.people[-2]
	_check(w.life.bond_of(int(hb.id)).get("kind", "") == "spouse" and int(w.life.bond_of(int(hb.id)).id) == int(w.book.people[-1].id) and not w.life._single(hb), "부부 카드 → 부부 · 고백에 안 뽑힘")
	# 옛 저장: spouse가 없고 서로 family 한 명뿐 · 성별이 다르면 부부로 되살림
	var old: Dictionary = w.to_dict()
	for raw: Dictionary in old.book.people:
		raw.erase("spouse")
	var back := TerritoryLogic.from_dict(w.map, w.rules, old)
	_check(back.life.bond_of(int(hans.id)).get("kind", "") == "spouse", "옛 저장의 부부도 되살림")
	# 서로 좋아함 → 같은 집 → 연인
	var t := _flat()
	t.rules.migrate_per_day = 0
	t.book.people.clear()
	var mk := func(gender: String, fatigue: int) -> Dictionary:
		var p: Dictionary = t.book.make("migrant", "human", {"gender": gender})
		t.book.next_id += 1
		p.fatigue = fatigue
		t.book.people.append(p)
		return p
	var a: Dictionary = mk.call("m", 10)
	var b: Dictionary = mk.call("f", 10)
	var c: Dictionary = mk.call("m", 10)
	var d: Dictionary = mk.call("f", 10)
	t.life.crushes = [[int(a.id), int(b.id)]]
	_check(t.life.bond_of(int(a.id)).get("kind", "") == "crush" and int(t.life.bond_of(int(b.id)).id) == int(a.id) and t.life.bond_text(a) == "♥ %s 서로 좋아함" % BattleTypes.josa(String(b.name), "과", "와"),
		"고백한 둘 → 서로 좋아함 (%s)" % t.life.bond_text(a))
	said = ChatterLogic.new(t).topics(a).filter(func(x: Dictionary) -> bool: return x.key == "crush")
	_check(not said.is_empty() and String(said[0].name) == String(b.name), "첫 쌍의 혼잣말에도 진짜 상대 이름")
	t.buildings.append({"uid": 9201, "id": "house", "pos": Vector2i(0, 0), "days_left": 0, "assigned": "", "level": 1, "upgrading": false})
	t.buildings.append({"uid": 9202, "id": "house", "pos": Vector2i(8, 0), "days_left": 0, "assigned": "", "level": 1, "upgrading": false})
	t.buildings.append({"uid": 9203, "id": "dormitory", "pos": Vector2i(0, 8), "days_left": 0, "assigned": "", "level": 1, "upgrading": false})
	t.book.set_home(a, 9201)
	_check(t.life.bond_of(int(a.id)).kind == "crush" and t.life.take_notes().is_empty(), "한 사람만 들어가면 아직 서로 좋아함")
	t.book.set_home(b, 9201)
	var together := func(who: Dictionary) -> int:
		return who.memories.filter(func(m: Dictionary) -> bool: return m.key == "together").size()
	var notes: Array[String] = t.life.take_notes()
	_check(t.life.bond_of(int(a.id)).kind == "couple" and t.life.bond_text(b).ends_with("연인") and together.call(a) == 1 and together.call(b) == 1 and notes.size() == 1,
		"직접 같은 집에 넣어도 연인 · 기분 +5 한 번 · 문장 한 줄 (%s)" % [notes])
	t.book.set_home(a, 9203)
	t.book.set_home(a, 9201)
	_check(together.call(a) == 1 and t.life.bond_of(int(a.id)).kind == "couple", "나갔다 다시 들어와도 +5는 한 번 · 따로 살아도 연인")
	var copy := TerritoryLogic.from_dict(t.map, t.rules, t.to_dict())
	_check(copy.life.bond_of(int(a.id)).get("kind", "") == "couple", "저장하고 불러와도 연인")
	# ♥인 둘이면 여관에서도 +3
	var plus := func(who: Dictionary) -> bool:
		return t.book.place_reasons(who).any(func(x: Dictionary) -> bool: return String(x.text).begins_with("♥ ") and int(x.value) == t.rules.home_together_mood)
	t.book.set_home(a, 9203)
	t.book.set_home(b, 9203)
	_check(plus.call(a) and plus.call(b), "♥인 둘이면 여관에서도 둘 다 +3")
	# 한집에 사는 남남이 고백하면 바로 연인 · 같은 방 바람 없음
	t.book.set_home(c, 9202)
	t.book.set_home(d, 9202)
	_check(not plus.call(c) and t.life.bond_of(int(c.id)).is_empty(), "남남인 남녀가 같은 집: ♥ 없음 · +3 없음")
	t.life.festival_day = t.day
	t.life.festival_rolled_day = t.day
	for q in [c, d]:
		q.festival_day = t.day
	var lines: Array[String] = t.life.confess()
	_check(t.life.bond_of(int(c.id)).get("kind", "") == "couple" and plus.call(c) and t.life.together_queue.is_empty() and lines.size() == 2 and lines[0].ends_with("서로 좋아하게 됐습니다. ♥"),
		"한집의 남남이 고백 → 바로 연인 · +3 (%s)" % [lines])
	# 떠나보내면 상대의 관계가 비고 다시 고백 대상
	t.book.dismiss(d)
	_check(t.life.bond_of(int(c.id)).is_empty() and t.life._single(c) and c.memories.any(func(m: Dictionary) -> bool: return m.text == "짝을 떠나보냄") and not t.life.couples.any(func(x: Array) -> bool: return x.has(int(d.id))),
		"한쪽을 떠나보내면 관계가 지워지고 다시 고백할 수 있음")
	# 노숙하는 연인은 새 집에 같이 · 나머지는 피로 순
	for q in t.book.people:
		q.home = 0
		q.home_pref = 0
	a.fatigue = 5
	b.fatigue = 5
	c.fatigue = 90
	t.buildings = t.buildings.filter(func(x: Dictionary) -> bool: return int(x.uid) != 9202 and int(x.uid) != 9203)
	t.book.assign_homes()
	_check(int(a.home) == 9201 and int(b.home) == 9201 and int(c.home) == 0, "노숙하는 연인이 먼저 같이 들어감 (피로 높은 혼자보다)")


## C-078: 집이 완공되면 노숙하던 사람이 바로 들어감 (♥? → 남녀 쌍 → 피로 순) · 자동 이사 없음 · 내보낸 날만 제외 · 걸어가기 · 퇴근 걷기
func _test_auto_move_in() -> void:
	var t := _flat()
	t.rules.migrate_per_day = 0
	t.book.people.clear()
	var mk := func(gender: String, fatigue: int) -> Dictionary:
		var p: Dictionary = t.book.make("migrant", "human", {"gender": gender})
		t.book.next_id += 1
		p.fatigue = fatigue
		t.book.people.append(p)
		return p
	var a: Dictionary = mk.call("m", 60)
	var b: Dictionary = mk.call("f", 20)
	var c: Dictionary = mk.call("m", 90)
	var d: Dictionary = mk.call("f", 10)
	t.life.crushes = [[int(a.id), int(d.id)]]
	var build := func(id: String, pos: Vector2i) -> Dictionary:
		t.buildings.append({"uid": t.next_uid, "id": id, "pos": pos, "days_left": 0, "assigned": "", "level": 1, "upgrading": false})
		t.next_uid += 1
		t.logistics.dirty = true
		t._complete_now(t.buildings[-1], "완공")
		return t.buildings[-1]
	var hovel: Dictionary = build.call("house", Vector2i(4, 4))
	_check(int(a.home) == int(hovel.uid) and int(d.home) == int(hovel.uid) and t.life.crushes.is_empty() and a.memories.filter(func(m: Dictionary) -> bool: return m.key == "together").size() == 1,
		"오두막 완공 → ♥ 둘(피로와 상관없이)이 먼저 같이 들어감 · 기분 +5 「같은 집에 삶 ♥」 한 번")
	var settled: Array[String] = t.life.take_notes()
	_check(t.life.bond_of(int(a.id)).get("kind", "") == "couple" and settled.size() == 1 and settled[0].contains("같이 삽니다. ♥"), "자동 입주한 쌍은 연인 · 문장 한 줄 (%s)" % [settled])
	_check(t.move_in_text == "오두막 완공: %s 외 1명이 들어가 삽니다" % [a.name if t.book.people.find(a) < t.book.people.find(d) else d.name] or t.move_in_text.begins_with("오두막 완공: ") and t.move_in_text.ends_with("외 1명이 들어가 삽니다"),
		"알림 한 줄 (%s)" % t.move_in_text)
	var e: Dictionary = mk.call("m", 95)
	var house: Dictionary = build.call("house", Vector2i(12, 4))
	_check(int(e.home) == int(house.uid) and int(c.home) == int(house.uid) and int(b.home) == 0 and t.life.bond_of(int(e.id)).is_empty(),
		"오두막 완공 → 성별과 상관없이 피로 높은 %s · %s, %s는 노숙 · ♥ 없음 (C-256)" % [e.name, c.name, b.name])
	_check(t.logistics.agents.has("p:%d" % int(e.id)) and t.logistics.agents["p:%d" % int(e.id)].kind == "home", "노는 사람은 갈림길에서 새 집으로 걸어감")
	for i in 60:
		t.logistics.tick()
	_check(not t.logistics.agents.has("p:%d" % int(e.id)), "집 문에 닿으면 들어감 (걷기 끝)")
	var dorm: Dictionary = build.call("dormitory", Vector2i(4, 24))
	_check(int(b.home) == int(dorm.uid) and int(a.home) == int(hovel.uid) and int(e.home) == int(house.uid), "여관 완공: 노숙하던 사람만 · 집이 있는 사람은 안 옮김")
	t.book.assign_homes()
	_check(int(a.home) == int(hovel.uid) and int(c.home) == int(house.uid), "새벽 정리에도 안 옮김")
	# 내보내기: 그날만 빠짐 → 다음 날 다시 자동
	t.book.set_home(c, 0)
	t.book.assign_homes()
	_check(int(c.home) == 0 and int(c.home_pref) == -1, "내보낸 날: 빈자리가 있어도 노숙")
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	var c2: Dictionary = copy.book.by_id(int(c.id))
	_check(int(c2.home) == 0 and int(c2.out_day) == t.day, "저장 → 불러오기: 내보낸 날")
	t.day += 1
	t.book.assign_homes()
	_check(int(c.home) != 0 and int(c.home_pref) == 0, "다음 날 아침: 다시 자동으로 빈자리에 (%d)" % int(c.home))
	# 퇴근 걷기: 일하던 사람은 근무가 끝나면 일터에서 집 문까지 걸어감
	var yard: Dictionary = _put_building(t, "lumber_yard", Vector2i(28, 4))
	t.book.set_job(b, "gather", yard.uid)
	for i in 30:
		t.logistics.tick()
	var key: String = "p:%d" % int(b.id)
	_check(t.logistics.agents.has(key) and t.logistics.agents[key].kind == "seat", "근무 중: 벌목장 칸에서 일함")
	t.logistics.end_day()
	_check(t.logistics.agents.has(key) and t.logistics.agents[key].kind == "home" and not t.logistics.agents[key].path.is_empty(), "근무 끝 → 집으로 걷기 시작")
	for i in 60:
		t.logistics.walk_tick()
	_check(not t.logistics.agents.has(key), "저녁 동안 걸어 집에 들어감")


## C-077: 가공 건물은 정한 수만큼만 (새로 지으면 0개 · n개 만들기 · ∞ 계속 · 원료 모자라면 쉬고 이어짐 · 칸 2 · 저장 · 옛 저장)
func _test_craft_count() -> void:
	var t := _flat()
	t.rules.critical_per_efficiency = 0.0
	t.rules.migrate_per_day = 0
	t.rules.produce_minutes = t.rules.produce_minutes.merged({"smelter": 30}, true)
	var saw := _built(t, "smelter", Vector2i(8, 0))
	t.logistics._put("ore", 100)
	t.food = 999
	var lg: Logistics = t.logistics
	var p: Dictionary = t.book.people[0]
	t.book.set_job(p, "gather", saw.uid)
	_check(lg.is_craft(saw) and lg.craft(saw).mode == "count" and int(lg.craft(saw).goal) == 0 and lg.stop_reason(saw) == "order", "새로 지은 제련소: 0개 · 「주문 끝」으로 쉼")
	_check(lg.is_craft(_put_building(t, "smokehouse", Vector2i(28, 0))) and not lg.is_craft(_put_building(t, "lumber_yard", Vector2i(28, 8))), "훈제막도 주문 · 벌목장은 그대로")
	var ore: int = t.ore
	var steel: int = t.steel
	p.fatigue = 10
	_hours(t, 2)
	_check(t.ore == ore and t.steel == steel and int(p.fatigue) <= 10, "0개: 앉아도 철광석이 안 줄고 피로도 안 쌓임 (피로 %d)" % int(p.fatigue))
	lg.set_craft_goal(saw, 3)
	_hours(t, 4)
	_check(t.steel == steel + 3 and t.ore == ore - 6 and lg.stop_reason(saw) == "order", "3개 주문 → 강철 3 (철광석 −6) 뒤 멈춤 (강철 +%d)" % (t.steel - steel))
	_check(t.warnings().any(func(w: Dictionary) -> bool: return String(w.id) == "craft_done:%d" % saw.uid and String(w.text) == "제련소: 강철 3개를 다 만들었습니다"), "다 만들면 알림 「제련소: 강철 3개를 다 만들었습니다」")
	lg.set_craft_goal(saw, 5)
	_check(not t.warnings().any(func(w: Dictionary) -> bool: return String(w.id).begins_with("craft_done")) and lg.craft_left(saw) == 2, "수를 올리면 알림이 지워지고 남은 2개")
	_hours(t, 3)
	_check(t.steel == steel + 5 and lg.craft_left(saw) == 0, "이어서 2개 더 → 강철 +5")
	lg.set_craft_loop(saw, true)
	_hours(t, 2)
	_check(t.steel > steel + 5 and lg.craft_left(saw) == -1, "∞ 계속: 원료가 있는 한 (강철 +%d)" % (t.steel - steel))
	lg.set_craft_loop(saw, false)
	_check(lg.craft(saw).mode == "count" and int(lg.craft(saw).goal) == 5 and lg.craft_left(saw) == 5, "∞를 끄면 마지막 수 5로 새 주문")
	# 원료가 모자라면 쉬고 (주문은 그대로) 원료가 오면 이어짐
	lg.set_craft_goal(saw, 4)
	lg.craft(saw).done = 0
	t.ore = 2
	steel = t.steel
	_hours(t, 2)
	_check(t.steel == steel + 1 and lg.stop_reason(saw) == "input" and lg.craft_left(saw) == 3, "철광석 2뿐: 1개 만들고 「원료 없음」, 남은 3")
	t.ore = 100
	_hours(t, 3)
	_check(t.steel == steel + 4 and lg.craft_left(saw) == 0, "철광석이 오면 이어서 4개까지")
	# 빵집 (칸 2, C-130): 가공 주문이 아니라 목표량. 두 사람이 한 판을 같이 구움 → 목표 6이면 두 판 (빵 6인분) 뒤 쉼
	var f := _flat()
	f.rules.critical_per_efficiency = 0.0
	f.rules.migrate_per_day = 0
	f.food = 999
	var bakery := _put_building(f, "bakery", Vector2i(0, 8))
	f.logistics.new_craft(bakery)
	_check(not bakery.has("craft") and f.logistics.craft_badge(bakery) == "", "빵집: 가공 주문 없음 (「만들 수」 · ∞ 없음)")
	f.book.set_job(f.book.people[0], "food", bakery.uid)
	f.book.set_job(f.book.people[1], "food", bakery.uid)
	for q in f.book.people:
		q.satiety = 100  # 구운 빵을 먹지 않게
	f.logistics._put("flour", 20)
	f.kitchen.set_target(bakery, 6)
	var flour: int = f.logistics.stock("flour")
	_hours(f, 4)
	_check(flour - f.logistics.stock("flour") == 2 and int(f.kitchen.made.get("bread", 0)) == 6 and f.kitchen.status_line(bakery) == "목표에 닿아 쉼",
		"빵집 목표 6 (칸 2명) → 밀가루 2 · 두 판 (빵 6인분) 뒤 쉼 (밀가루 −%d · 만든 빵 %d · %s)" % [flour - f.logistics.stock("flour"), int(f.kitchen.made.get("bread", 0)), f.kitchen.status_line(bakery)])
	# 저장 · 옛 저장
	lg.set_craft_goal(saw, 7)
	var d: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	var copy := TerritoryLogic.from_dict(t.map, t.rules, d)
	var saw2: Dictionary = copy.by_uid(saw.uid)
	_check(copy.logistics.craft(saw2).mode == "count" and int(copy.logistics.craft(saw2).goal) == 7, "저장 → 불러오기: 모드 · 만들 수")
	for b: Dictionary in d.buildings:
		b.erase("craft")
	var old := TerritoryLogic.from_dict(t.map, t.rules, d)
	_check(old.logistics.craft_left(old.by_uid(saw.uid)) == -1 and old.logistics.craft_left(old.by_uid(saw.uid + 1)) == -1, "옛 저장: 가공 건물은 「∞ 계속」")


## C-303: 제재소 · 벽돌 가마는 채울 수 (처음 30)까지 저절로 · 두 채가 숫자 하나 · 상한 · 현장 몫 · 저장 · 옛 저장
func _test_keep_filled() -> void:
	var t := _flat()
	t.rules.critical_per_efficiency = 0.0
	t.rules.migrate_per_day = 0
	var saw := _built(t, "sawmill", Vector2i(8, 0))
	t.food = 999
	var lg: Logistics = t.logistics
	var p: Dictionary = t.book.people[0]
	t.book.set_job(p, "gather", saw.uid)
	t.wood = 200
	t.plank = 28
	_check(lg.is_keep(saw) and lg.craft(saw).is_empty() and not saw.has("craft") and lg.keep_of("plank") == 30 and lg.keep_of("brick") == 30 and lg.stop_reason(saw) == "" and lg.craft_badge(saw) == "28/30", "새 제재소: 정하지 않아도 30까지 (머리 %s)" % lg.craft_badge(saw))
	_hours(t, 3)
	_check(t.plank == 30 and t.wood == 196 and lg.stop_reason(saw) == "order" and lg.craft_badge(saw) == "✓" and lg.craft_status(saw) == "판자 30 / 30 · 쓰면 다시 채움", "28 → 30에서 멈춤 (%d · %s)" % [t.plank, lg.craft_status(saw)])
	_check(t.craft_notices().is_empty(), "「다 만들었습니다」 알림 없음")
	p.fatigue = 10
	_hours(t, 1)
	_check(int(p.fatigue) <= 10, "다 차서 쉬는 동안 피로 안 쌓임 (%d)" % int(p.fatigue))
	t = _keep_yard(1)
	t.plank = 25
	_hours(t, 4)
	_check(t.plank == 30, "5개 쓰면 저절로 다시 30 (%d)" % t.plank)
	t = _keep_yard(2)
	lg = t.logistics
	t.plank = 27
	_hours(t, 5)
	_check(t.plank == 30, "제재소 두 채도 30을 안 넘김 (%d)" % t.plank)
	var first: Dictionary = t.buildings.filter(func(b: Dictionary) -> bool: return b.id == "sawmill")[0]
	var second: Dictionary = t.buildings.filter(func(b: Dictionary) -> bool: return b.id == "sawmill")[1]
	lg.set_craft_goal(first, 40)
	_check(lg.craft_badge(second) == "30/40" and lg.keep_of("brick") == 30, "숫자 하나를 같이 씀 (다른 제재소 %s) · 벽돌은 따로" % lg.craft_badge(second))
	t.plank = 45
	_check(lg.stop_reason(first) == "order" and t.plank == 45, "보상으로 넘으면 그대로 두고 쉼")
	lg.set_craft_loop(first, true)
	_check(lg.craft_left(second) == -1 and lg.craft_badge(second) == "∞" and lg.stop_reason(second) == "" and lg.craft_status(second).begins_with("∞ 계속 · 오늘 판자 "), "∞ 계속 (%s)" % lg.craft_status(second))
	lg.set_craft_loop(first, false)
	_check(lg.keep_of("plank") == 30, "∞를 끄면 30으로")
	lg.set_craft_goal(first, 0)
	_check(lg.stop_reason(first) == "order" and lg.craft_badge(first) == "0" and lg.craft_status(first) == "채울 수 0 — 정해야 일합니다", "0 = 안 만듦")
	# 상한이 30보다 작음
	t = _keep_yard(1)
	lg = t.logistics
	saw = t.buildings.filter(func(b: Dictionary) -> bool: return b.id == "sawmill")[0]
	t.rules.cellar_storage = t.rules.cellar_storage.merged({"plank": 20}, true)
	t.plank = 19
	_hours(t, 2)
	_check(t.plank == 20 and lg.stop_reason(saw) == "full" and lg.craft_status(saw) == "판자 20 / 30 · 창고가 가득 참 (상한 20)", "창고 상한 20이면 20에서 멈춤 (%s)" % lg.craft_status(saw))
	# 맨 앞 현장이 기다리는 나무는 남겨 둠
	t = _keep_yard(1)
	lg = t.logistics
	saw = t.buildings.filter(func(b: Dictionary) -> bool: return b.id == "sawmill")[0]
	t.plank = 10
	t.place("hovel", Vector2i(30, 30))
	var site: Dictionary = t.buildings[-1]
	site.need = {"wood": 15, "stone": 5}
	t.stone = 0
	t.wood = 16
	_check(lg.raw_held("wood") == 15 and lg.stop_reason(saw) == "held" and lg.craft_status(saw) == "판자 10 / 30 · 공사에 쓸 나무 15를 남겨 둠", "나무 16 (현장 몫 15): 쉼 (%s)" % lg.craft_status(saw))
	_hours(t, 2)
	_check(t.wood == 16 and t.plank == 10, "현장 몫은 안 씀")
	t.wood = 17
	_check(lg.stop_reason(saw) == "", "나무 17: 일함")
	_hours(t, 2)
	_check(t.wood == 15 and t.plank == 11, "남는 2만 씀 (나무 %d · 판자 %d)" % [t.wood, t.plank])
	t.wood = 1
	_check(lg.stop_reason(saw) == "input" and lg.craft_status(saw) == "판자 11 / 30 · 나무 모자람", "아예 없으면 「나무 모자람」")
	t.rules.cellar_storage = t.rules.cellar_storage.merged({"wood": 10}, true)
	_check(lg.raw_held("wood") == 0, "상한보다 많이 드는 현장 몫은 안 남김")
	# 밤 근무도 채울 수까지 · 저장 · 옛 저장
	t = _keep_yard(1)
	lg = t.logistics
	saw = t.buildings.filter(func(b: Dictionary) -> bool: return b.id == "sawmill")[0]
	for q in t.book.seated(int(saw.uid), "day"):
		q.shift = "night"
	t.plank = 29
	t.slept_day = -1
	t.night_work()
	_check(t.plank == 30, "밤 근무도 30까지만 (%d)" % t.plank)
	lg.set_craft_goal(saw, 12)
	var d: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	var copy := TerritoryLogic.from_dict(t.map, t.rules, d)
	_check(copy.logistics.keep_of("plank") == 12 and typeof(copy.logistics.keep_goal.plank) == TYPE_INT, "저장 → 불러오기")
	d.logistics.erase("keep_goal")
	for b: Dictionary in d.buildings:
		if b.id == "sawmill":
			b["craft"] = {"mode": "loop", "goal": 7, "done": 3, "told": false}
	var old := TerritoryLogic.from_dict(t.map, t.rules, d)
	_check(old.logistics.keep_of("plank") == 30 and not old.by_uid(int(saw.uid)).has("craft") and old.craft_notices().is_empty(), "옛 저장: 전에 정한 수는 버리고 30")


## 제재소 n채에 한 명씩 앉힌 영지 (나무 200)
func _keep_yard(n: int) -> TerritoryLogic:
	var t := _flat()
	t.rules.critical_per_efficiency = 0.0
	t.rules.migrate_per_day = 0
	for i in n:
		var saw := _built(t, "sawmill", Vector2i(8 + i * 18, 0))
		t.book.set_job(t.book.people[i], "gather", saw.uid)
	t.food = 999
	t.wood = 200
	return t


## C-305: 숨긴 다섯 · 불러올 때 셋을 거두고 재료 전부 · 두 번 안 돌려줌 · 방어 시설 안내
func _test_hidden_buildings() -> void:
	_check(["veil_tower", "school", "mana_plant", "fence", "torch_pillar"].all(func(id: String) -> bool: return TerritoryLogic.build_hidden(id)) and not TerritoryLogic.build_hidden("watchtower"), "숨긴 다섯 · 망루는 그대로")
	NightMapLogic.abilities_override = true
	_check(TerritoryLogic.build_hidden("mana_plant") and not TerritoryLogic.build_hidden("bat_nest"), "지도 능력을 켜도 숨긴 건물은 숨김")
	NightMapLogic.abilities_override = null
	var t := _flat()
	t.wood = 0
	t.stone = 0
	t.gold = 10
	var fence: Dictionary = _put_building(t, "fence", Vector2i(30, 30))
	fence.level = 2
	var lv2: Dictionary = t.upgrade_cost({"id": "fence", "level": 1})
	var barrel: Dictionary = _put_building(t, "torch_pillar", Vector2i(33, 30))
	barrel.merge({"days_left": 1, "cost": {"wood": 3, "stone": 1}, "build_min": 60.0, "work_min": 10.0}, true)
	var waiting: Dictionary = _put_building(t, "fence", Vector2i(35, 30))
	waiting.merge({"days_left": 1, "cost": {"wood": 4}, "need": {"wood": 4}, "build_min": 60.0}, true)
	var plant: Dictionary = _put_building(t, "mana_plant", Vector2i(38, 30))
	plant.assigned = "sera"
	var school: Dictionary = _put_building(t, "school", Vector2i(46, 30))
	var p: Dictionary = t.book.people[0]
	_check(t.book.set_job(p, "owner", int(plant.uid)) and int(p.work) == int(plant.uid), "발전소에 앉은 영지민")
	t.late_crew.assign([1.0])
	t.night_sites.assign([int(barrel.uid)])
	var before: Dictionary = {"wood": t.wood, "stone": t.stone, "plank": t.plank, "brick": t.brick, "steel": t.steel, "mana": t.amount_of("mana_stone")}
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(not copy.buildings.any(func(b: Dictionary) -> bool: return b.id in ["fence", "torch_pillar", "mana_plant"]) and not copy.by_uid(int(school.uid)).is_empty(), "셋은 사라지고 교리당은 남음")
	var base: Dictionary = TerritoryLogic.building_data("mana_plant").cost()
	_check(copy.wood - before.wood == 7 + int(lv2.get("wood", 0)) and copy.stone - before.stone == 1 + int(lv2.get("stone", 0)) and copy.plank - before.plank == int(base.plank) + int(lv2.get("plank", 0))
		and copy.brick - before.brick == int(base.brick) and copy.steel - before.steel == int(base.steel) and copy.gold == 40 + int(lv2.get("gold", 0)) and copy.amount_of("mana_stone") - before.mana == 3,
		"재료 전부: 울타리 4 + 2레벨 %s · 빗물통 3 + 1 · 예비 현장 0 · 발전소 (나무 +%d · 판자 +%d · 금화 %d)" % [lv2, copy.wood - before.wood, copy.plank - before.plank, copy.gold])
	var q: Dictionary = copy.book.by_id(int(p.id))
	_check(int(q.work) == 0 and q.job == "idle" and int(q.work_pref) == 0 and copy.assigned_building("sera").is_empty() and copy.night_sites.is_empty(), "앉았던 사람은 일 없음 · 감독은 쉬기 · 밤 현장도 비움")
	_check(copy.events.has("나무 울타리 2채 · 빗물통 1채 · 마력 발전소 1채를 거두고 재료를 돌려받았습니다."), "사건 기록 한 줄 (%s)" % [copy.events])
	var again := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(copy.to_dict())))
	_check(again.wood == copy.wood and again.plank == copy.plank and again.gold == copy.gold and not again.events.any(func(l: String) -> bool: return l.contains("거두고")), "다시 저장 · 불러와도 두 번 안 돌려줌")
	# 부서져 정비 중인 울타리 (저장엔 표시가 없음): 다 지은 값 + 정비에 낸 것
	var fix: Dictionary = {"id": "fence", "level": 1, "days_left": 1, "cost": {"wood": 2}}
	_check(int(t.full_refund(fix).wood) == 6, "정비 중이던 울타리: 짓는 값 4 + 정비 2")
	# 방어 시설 안내: 1단계 새 영지 없음 → 2단계 망루
	var s := _flat()
	s.stage = 1
	s.blueprints.clear()
	_check(not s.defense_ready(), "1단계 새 영지: 손볼 방어 시설 없음")
	_put_building(s, "fence", Vector2i(30, 30))
	_check(not s.defense_ready(), "숨긴 울타리가 서 있어도 없음")
	s.day = 9
	s.secret.crusade_day = 10
	var news: Array[String] = []
	s.secret.morning(news)
	_check(news.has("세바스: 교단 도착까지 하루. 함정에 쓸 판자와 강철을 챙겨 두시죠."), "시설이 없으면 새벽 소식은 함정 말")
	s.stage = 2
	news.clear()
	s.secret.morning(news)
	_check(news.has("세바스: 교단 도착까지 하루. 방어 시설을 손보시죠.") and DawnAlerts.pick(news)[0].sub == "방어 시설을 손볼 것", "있으면 방어 시설 말 · 챙길 일 카드도")
	_check(s.defense_ready(), "2단계: 망루를 지을 수 있음")
	s.stage = 1
	_put_building(s, "watchtower", Vector2i(34, 30))
	_check(s.defense_ready(), "서 있는 망루가 있으면 있음")


## C-010: 256×256 한 장 · 구역 · 철광맥 · 옛 저장 옮기기
func _test_big_map() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_256.tres")
	var t := _open(TerritoryLogic.new(m, _rules2()))
	var o: Vector2i = m.legacy_offset
	_check(m.size() == Vector2i(256, 256) and m.castle_rect() == Rect2i(124, 124, 6, 6) and t.castle_center() == Vector2(127, 127), "256×256, 영주 집 6×6이 가운데 (124~129, C-021 · C-178)")
	_check(o == Vector2i(108, 108) and m.portal_rect().position == o + Vector2i(12, 18) and m.portal_rect().size == Vector2i(4, 4) and m.ruin("ruin_house_a").x == 113, "본 분지 40×40이 가운데에 그대로 (포탈 4×4 · 자리 + 108, 폐허는 C-038로 넓게, C-178)")
	_check(m.tile(Vector2i(2, 128)) == "#" and m.tile(Vector2i(128, 2)) == "#" and m.tile(Vector2i(-1, 0)) == "#", "가장자리 5칸 = 절벽")
	var counts: Dictionary = {}
	for y in 256:
		for x in 256:
			counts[m.rows[y][x]] = int(counts.get(m.rows[y][x], 0)) + 1
	_check(int(counts.get("W", 0)) > 500 and int(counts.get("=", 0)) > 0, "강·호수 · 다리 (%s)" % counts)
	_check(m.zone_at(Vector2i(128, 128)).id == "main" and m.zone_at(Vector2i(40, 128)).id == "rock" and m.zone_at(Vector2i(220, 128)).id == "river", "구역: 가운데 본 분지 · 서쪽 바위 · 동쪽 강가")
	# 물·다리·절벽에는 못 지음, 서쪽 바위 지대 채석장 효율 +30%
	t.gold = 999
	t.stage = 3
	var water := _first(m, "W")
	var bridge := _first(m, "=")
	_check(t.place_block_reason("house", water) != "" and t.place_block_reason("house", bridge) != "", "물·다리에는 못 지음")
	var quarry := {"uid": 99, "id": "quarry", "pos": Vector2i(40, 128), "days_left": 0, "assigned": "", "level": 1}
	var smithy := {"uid": 98, "id": "storehouse", "pos": Vector2i(140, 140), "days_left": 0, "assigned": "", "level": 1}
	_check(is_equal_approx(t.efficiency(quarry), 1.3) and is_equal_approx(t.efficiency(smithy), 1.0) and t.zone_name(quarry.pos) == "바위 지대", "바위 지대 채석장 효율 130% · 본 분지 창고 100%")
	# 길: 물은 못 지나가고 다리로 건넘
	var lg: Logistics = t.logistics
	_check(not lg.walkable(water) and lg.walkable(bridge), "물은 못 지나감 · 다리는 지나감")
	var walker: Dictionary = {"cell": lg.door(Logistics.CASTLE), "path": [], "step": 0.0, "step_cost": 0.0}
	var east := Vector2i(230, 128)
	_check(lg._go(walker, lg.nearest_walkable(east)), "성 → 강 건너 동쪽 (다리로)")
	# 철거 클릭으로 빈 땅 → 그 칸만 길찾기·그림 갱신
	var tree := m.legacy_offset + Vector2i(0, 0)
	while m.tile(tree) != "F":
		tree.x += 1
	t.ground_rebuild = false
	t.clear_cell_now(tree)
	_check(t.ground(tree) == "." and t.ground_changes.has(tree) and not lg.dirty and lg.walkable(tree), "나무 칸을 치우면 그 칸만 고침 (길찾기 전체를 다시 안 만듦)")
	# 옛 20×20 저장 → 가운데로 옮김
	var old_map: TerritoryMapData = load("res://data/territory/home_basin.tres")
	var old := _open(TerritoryLogic.new(old_map, t.rules))
	old.gold = 999
	old.wood = 30
	old.plank = 5  # 오두막 판자 2 (C-021)
	old.place("house", Vector2i(24, 14))
	old.cleared["0,0"] = true
	var save: Dictionary = JSON.parse_string(JSON.stringify(old.to_dict()))
	save.erase("map_id")  # 옛 저장에는 없음
	var moved := TerritoryLogic.from_dict(m, t.rules, save)
	_check(moved.buildings.filter(func(b: Dictionary) -> bool: return b.id == "house" and not b.get("start", false))[0].pos == o + Vector2i(24, 14) and moved.cleared.has("%d,%d" % [o.x, o.y]),
		"옛 저장: 건물 · 치운 칸이 가운데로 (+108)")
	save.erase("cells2")
	var half := TerritoryLogic.from_dict(m, t.rules, save)
	_check(not half.buildings.any(func(b: Dictionary) -> bool: return b.id == "house"), "C-178 전 저장 (건물 칸 절반): 영지는 새로 시작")
	var again := TerritoryLogic.from_dict(m, t.rules, JSON.parse_string(JSON.stringify(moved.to_dict())))
	_check(again.buildings[0].pos == moved.buildings[0].pos, "새 저장(map_id 있음)은 안 옮김")


func _first(m: TerritoryMapData, ch: String) -> Vector2i:
	for y in m.rows.size():
		var x: int = m.rows[y].find(ch)
		if x >= 0:
			return Vector2i(x, y)
	return Vector2i(-1, -1)


## 이 건물을 지을 수 있는 첫 빈 자리 (없으면 (-1, -1))
func _spot(t: TerritoryLogic, id: String) -> Vector2i:
	for y in t.map.rows.size():
		for x in t.map.rows[y].length():
			if t.place_block_reason(id, Vector2i(x, y)) == "":
				return Vector2i(x, y)
	return Vector2i(-1, -1)


## 오두막 하나 주문: near면 영주 집 가운데에서 6칸 안, 아니면 8칸 밖 (C-038: 폐허 수리 대신)
func _house_at(t: TerritoryLogic, near: bool) -> void:
	for y in t.map.rows.size():
		for x in t.map.rows[y].length():
			var pos := Vector2i(x, y)
			var d: float = (Vector2(pos) + Vector2.ONE).distance_to(t.castle_center())
			if (d <= 5.0 if near else d > 8.0) and t.place_block_reason("house", pos) == "":
				t.place("house", pos)
				return

## 숲 옆 벌목장 자리
func _yard_spot(t: TerritoryLogic) -> Vector2i:
	for y in t.map.rows.size():
		for x in t.map.rows[y].length():
			var pos := Vector2i(x, y)
			if t.place_block_reason("lumber_yard", pos) == "" and t.map.tile(pos + Vector2i(4, 0)) == "F":
				return pos
	return _spot(t, "lumber_yard")


## 1~3일 할 일 (day-play.md 9-2, C-020)을 실제 자원 · 운반으로 다 끝낼 수 있나 (본 분지, 성 지하 창고 40칸)
func _test_early_days() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	var r: TerritoryRules = _rules2()
	var real: TerritoryRules = load("res://data/territory/rules.tres")
	r.start_gold = real.start_gold  # 게임 시작 자원 그대로 (C-023: 금화 40 · 나무 35 · 돌 20)
	r.start_wood = real.start_wood
	r.start_stone = real.start_stone
	var t := _open(TerritoryLogic.new(m, r))
	t.rng.seed = 7
	t.day = 1
	t.rules.migrate_per_day = 0
	var hans: Dictionary = t.book.people[0]
	var greta: Dictionary = t.book.people[1]
	t.book.set_job(greta, "build")  # 그레타가 건축공
	# 1일: 첫 결정 벌목장 (한스 채집 칸) · 움막 2채 · 식당 + 주인
	_check(t.place("lumber_yard", _spot(t, "lumber_yard")), "1일: 벌목장 주문 (나무 · 돌을 바로 냄)")
	var yard: Dictionary = t.buildings[-1]
	t.book.set_job(hans, "gather", yard.uid)
	_check(t.builders() == 1 and t.book.sent_to(yard.uid) == [hans], "한스를 채집 칸에 보내면 건축공 1 (그레타) · 한스는 벌목장이 서면 앉음")
	var took: int = 0
	while yard.days_left > 0 and took < 6:
		t.work_hour()
		took += 1
	_check(yard.days_left == 0 and hans.job == "gather" and hans.work == yard.uid, "그레타 혼자 공사 → %d시간 만에 완공, 한스가 채집 칸에" % took)
	_check(t.place("hovel", _spot(t, "hovel")) and t.place("hovel", _spot(t, "hovel")), "1일: 움막 2채 (C-038)")
	t.wood += maxi(35 - t.available("wood"), 0)  # 나무 칸 철거 몫 (철거 자체는 _test_clear)
	_check(t.place("canteen", _spot(t, "canteen")), "1일: 식당 (돌 %d · 나무 %d)" % [t.available("stone"), t.available("wood")])
	var hall: Dictionary = t.buildings[-1]
	t.residents = 4  # 1일 면접 (⑥ 전까지는 직접)
	t.book.set_job(t.book.people[2], "owner", hall.uid)
	_hours(t, 6)
	t.advance_day()
	# 2일: 집 2채 더 (움막 2) · 채석장 · 우물
	t.residents = 6
	t.start_day()
	t.wood += 30  # 나무 칸 철거 몫
	_check(t.place("hovel", _spot(t, "hovel")) and t.place("hovel", _spot(t, "hovel")), "2일: 움막 2채 (나무 %d)" % t.available("wood"))
	_check(t.place("quarry", _spot(t, "quarry")) and t.place("farm", _spot(t, "farm")), "2일: 채석장 · 농장 (C-059, 돌 %d)" % t.available("stone"))
	t.advance_day()
	# 3일: 판자 10 · 벽돌 5 (C-021) · 공동 숙소 · 식단 2종 (사냥꾼 오두막 → 고기). 돌이 모자라면 바위 개간
	t.residents = 8
	t.start_day()
	t.wood += 30  # 나무 칸 철거 몫
	t.stone = maxi(t.stone, 6)  # 돌 칸 철거 몫 (철거 자체는 _test_clear)
	_check(t.place("dormitory", _spot(t, "dormitory")), "3일: 공동 숙소 (나무 %d 판자 %d 돌 %d)" % [t.available("wood"), t.available("plank"), t.available("stone")])
	t.wood += 10  # 나무 칸 철거 몫
	t.wood += 15
	_check(t.place("hunting_lodge", _spot(t, "hunting_lodge")), "3일: 사냥막")
	_deliver(t)
	var lodge: Dictionary = t.buildings.filter(func(b: Dictionary) -> bool: return b.id == "hunting_lodge")[0]
	t.book.set_job(t.book.people[-2], "food", lodge.uid)
	_hours(t, 4)
	t.plank = maxi(t.plank, 10)  # 가공 자체는 _test_lumber · _test_hours에서
	t.kitchen.made_ever["porridge"] = true  # 조리 자체는 _test_kitchen에서 (C-024: 3일 「음식 2가지 이상 만들기」)
	t.kitchen.made_ever["roast"] = true
	t.brick = maxi(t.brick, 5)


# ── C-011 뱀파이어 건물 ───────────────────────────────

func _test_vampire_buildings() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	var t := _open(TerritoryLogic.new(m, _rules2()))
	t.stage = 3
	var all: Array[BuildingData] = TerritoryLogic.buildable_list(3)
	_check(all.all(func(d: BuildingData) -> bool: return not d.tooltip.is_empty()) and not all.any(func(d: BuildingData) -> bool: return d.castle_part),
		"짓기 목록 건물 모두 툴팁 · 심문실(성 안)은 목록에 없음")
	_check(TerritoryLogic.building_data("canteen").display_name == "식당" and TerritoryLogic.building_data("hospital").display_name == "병원"
		and TerritoryLogic.building_data("school").display_name == "교리당", "이름: 식당 · 병원 · 교리당")
	_check(t.place_block_reason("interrogation_room", Vector2i(4, 4)) != "", "심문실은 지도에 못 놓음")
	# 유지비: 피 2를 못 내면 그날 꺼짐
	var garden: Dictionary = _put_building(t, "blood_rose_garden", Vector2i(1, 1))
	t.blood = 1
	t.start_day()
	_check(not t.is_on(garden) and t.efficiency(garden) == 0.0 and t.blood == 1, "장미 정원: 유지비 피 2를 못 내면 그날 꺼짐")
	t.advance_day()
	_check(int(t.items.get("black_rose", 0)) == 0, "꺼진 날은 검은 장미 없음")
	t.blood = 10
	t.start_day()
	_check(t.is_on(garden) and t.blood == 8, "피가 있으면 06:00에 유지비 2를 내고 켜짐 (%d)" % t.blood)
	t.advance_day()
	_check(int(t.items.get("black_rose", 0)) == 1, "검은 장미 1/일")
	t.items["black_rose"] = 2
	t.blood = 10
	_check(t.make_rose_potion() and int(t.items.get("rose_potion", 0)) == 1 and t.blood == 5 and int(t.items.get("black_rose", 0)) == 0, "장미 물약: 검은 장미 2 + 피 5")
	_check(t.rose_potion_block_reason() != "", "장미가 없으면 못 만듦")
	# 반경: 피의 분수 (성 가운데에 겹쳐 놓아 성에 사는 영지민이 반경 안)
	var p: Dictionary = t.book.people[0]
	var fountain: Dictionary = _put_building(t, "blood_fountain", Vector2i(t.castle_center()) - Vector2i.ONE)
	_check(t.book.mood_reasons(p).any(func(r: Dictionary) -> bool: return r.text == "피의 분수" and r.value == -3), "피의 분수: 기분 −3")
	p.traits.append("worshipper")
	_check(t.book.mood_reasons(p).any(func(r: Dictionary) -> bool: return r.text == "피의 분수 (숭배자)" and r.value == 10), "숭배자는 기분 +10")
	p.traits.erase("worshipper")
	t.buildings.erase(fountain)
	# 안개 제단: 영지 전체 기분 −2 · 농장 −10%
	var mist: Dictionary = _put_building(t, "mist_altar", Vector2i(28, 2))
	var farm: Dictionary = _put_building(t, "farm", Vector2i(28, 8))
	_check(t.book.mood_reasons(p).any(func(r: Dictionary) -> bool: return r.text == "축축함" and r.value == -2) and is_equal_approx(t.efficiency(farm), 0.9),
		"안개 제단: 영지민 전체 기분 −2, 농장 효율 90%")
	t.buildings.erase(mist)
	t.buildings.erase(farm)
	# 구울 우리: 상한 +5, 식사 0.5 (올림)
	var cap: int = t.castle.ghoul_cap()
	_check(t.castle.ghoul_meal(3) == 3, "구울 3명 식사 피 3")
	_put_building(t, "ghoul_pen", Vector2i(2, 28))
	_check(t.castle.ghoul_cap() == cap + 5 and t.castle.ghoul_meal(3) == 2, "구울 우리: 상한 +5, 구울 3명 식사 피 2 (0.5씩 올림)")
	# 피 증류소: 주인 1명, 피 10 → 진한 피 3
	var still: Dictionary = _put_building(t, "blood_distillery", Vector2i(10, 28))
	_check(TerritoryLogic.building_data("blood_distillery").slots_owner == 1 and t.book.free_seats(still) == 1, "증류소 주인 칸 1")
	t.book.set_job(t.book.people[0], "")
	_check(t.book.seat_best(still) and t.book.sent_to(still.uid).size() == 1 and not t.book.seat_best(still), "주인은 1명까지")
	t.blood = 30
	t.advance_day()
	_check(int(t.items.get("thick_blood", 0)) == 3, "하루 피 10 → 진한 피 3 (%s)" % t.items)
	# 심문실 (성 안): 비용은 바로, 다음 날부터
	t.gold = 100
	t.gain("steel", 5)
	t.brick = 8  # C-021: 돌 15 → 벽돌 8
	_check(t.castle.part_block_reason("interrogation_room") == "", "심문실 지을 수 있음")
	t.castle.build_part("interrogation_room")
	_check(not t.castle.has_part("interrogation_room") and t.gold == 50, "심문실: 금화 50 바로, 오늘은 아직")
	t.day += 1
	_check(t.castle.has_part("interrogation_room"), "다음 날 심문실 문을 엶")
	_check(t.aura_sources().any(func(s: Dictionary) -> bool: return s.id == "interrogation_room" and s.global), "심문실: 영지 전체 효과 (밤마다 비명)")
	t.castle.add_prisoner("bandit")
	var prisoner: Dictionary = t.castle.prisoners[-1]
	var intel: int = t.castle.intel
	t.castle.prisoner_action(prisoner.id, "interrogate")
	_check(t.castle.intel == intel + 2, "심문 1번에 정보 2")
	_check(is_equal_approx(t.castle.persuade_chance(prisoner), minf(t.rules.persuade_base + 0.2, 1.0)), "심문실: 설득 +20%")
	# 핏빛 예배당: 숭배자 2명 · 공포 → 충성 · 아벨 충성 −5
	while t.book.people.size() < 4:
		t.book.add(t.book.make("migrant"))
	for person in t.book.people:
		person.traits.erase("worshipper")
		person.traits.erase("pious")
		person.loyalty = 30
	t.companions["priest"] = {"loyalty": 50}
	_put_building(t, "blood_chapel", Vector2i(18, 28))
	var report: Array[String] = []
	t._chapel_mass(report)
	var worshippers: int = t.book.people.filter(func(q: Dictionary) -> bool: return q.traits.has("worshipper")).size()
	_check(worshippers == 2 and int(t.scale_ledger.get("밤의 미사", 0)) == t.rules.chapel_scale and int(t.companions.priest.loyalty) == 45,
		"밤의 미사: 숭배자 2명, 저울 +5, 아벨 충성 −5")
	# 가면 무도회장: 연회 7일에 1번
	_put_building(t, "masquerade_hall", Vector2i(28, 28))
	t.blood = 40
	t.gold = 200
	t.castle.rival_tension = 15
	t.hold_banquet()
	_check(t.castle.rival_tension == 5 and t.blood == 10 and t.gold == 100 and int(t.companions.priest.loyalty) == 48, "연회: 피 30 · 금화 100 → 긴장도 −10, 동료 충성 +3")
	_check(t.banquet_block_reason() != "", "연회는 7일에 1번")
	# 저장
	var copy := TerritoryLogic.from_dict(m, t.rules, t.to_dict())
	_check(copy.castle.has_part("interrogation_room") and copy.last_banquet == t.last_banquet, "저장: 심문실 · 마지막 연회")


func _test_vampire_run() -> void:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.prologue = false
	var t: TerritoryLogic = run.territory
	var o: Vector2i = t.map.legacy_offset
	_put_building(t, "coffin_crypt", o + Vector2i(1, 1))
	_put_building(t, "bat_roost", o + Vector2i(2, 8))
	_check(t.kin_cap_bonus() == 1 and run.night_bonuses().has("lord_max_hp_10") and run.night_bonuses().has("bat_scout"), "관 안치소: 혈족 상한 +1 · 밤 보너스, 박쥐 둥지 정찰")
	_check(t.upkeep_total() == 1, "유지비 합: 관 안치소 피 1")
	var encounter: EncounterData = run.make_field_encounter(["wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST)
	var lord_base: UnitData = load("res://data/units/lord.tres")
	var lord: BattleUnit = BattleLogic.from_encounter(encounter, run).get_lord()
	_check(lord.data.max_hp == roundi(lord_base.max_hp * 1.1), "관 안치소: 영주 최대 HP +10%% (%d)" % lord.data.max_hp)
	t.items["thick_blood"] = 1
	t.items["rose_potion"] = 2
	run.leave_territory()
	run.depart()
	_check(run.night_bonuses().has("hp_cost_minus_2") and run.night_bonuses().has("drain_plus_15") and not t.items.has("thick_blood") and int(t.items.rose_potion) == 1,
		"출발 때 진한 피 · 장미 물약을 하나씩 마심 → 이 밤 보너스")
	var field := FieldLogic.new(load("res://data/field/black_forest.tres"), load("res://data/field/rules.tres"), 1)
	t.castle.intel = 0
	_check(run.reveal_intel(field) == 1, "박쥐 정찰: 정보가 없어도 숨은 곳 1곳 표시")
	_check(run.card_slots("blacksmith") == run.plan.companion_learned_slots, "혈족 회랑이 없으면 스킬 칸 그대로")


## C-012: 그림 자리는 칸 사이를 같은 속도로 미끄러지고, 분이 끝나면 로직 칸과 딱 맞음 (로직은 그대로)
func _test_smooth_agents() -> void:
	var t := _flat()
	var lg: Logistics = t.logistics
	var path: Array[Vector2i] = [Vector2i(6, 5), Vector2i(7, 6), Vector2i(8, 6), Vector2i(9, 6)]
	var a: Dictionary = {"key": "test", "cell": Vector2i(5, 5), "path": path, "carry_n": 0, "step": 0.0, "step_cost": 0.0}
	lg._next_step(a)
	var start: Vector2 = lg.draw_pos(a, 0.0)
	_check(start == Vector2(5.5, 5.5), "0분: 지금 칸 가운데 (%s)" % start)
	var half: Vector2 = lg.draw_pos(a, 0.5)
	var full: Vector2 = lg.draw_pos(a, 1.0)
	_check(half.distance_to(start) > 0.01 and half.distance_to(full) > 0.01, "반 분: 칸 사이 (%s)" % half)
	# 1분을 실제로 걸으면 그 자리가 frac=1 자리와 같음 (분이 바뀔 때 튀지 않음)
	var b: Dictionary = a.duplicate(true)
	lg._move(b)
	var after: Vector2 = lg.draw_pos(b, 0.0)
	_check(after.distance_to(full) < 0.001, "1분 뒤 로직 자리 = 보간 끝 자리 (%s · %s)" % [after, full])
	# 같은 속도: 프레임마다 움직인 거리가 고름 (대각선 칸 포함 — 1분에 3칸 넘게 가도록 빠르게)
	var walk_was: float = t.rules.walk_minutes
	t.rules.walk_minutes = 0.25
	var steps: Array[float] = []
	var prev: Vector2 = start
	for i in range(1, 101):
		var p: Vector2 = lg.draw_pos(a, i / 100.0)
		steps.append(p.distance_to(prev))
		prev = p
	_check(prev.distance_to(Vector2(8.5, 6.5)) < 0.01 or prev.x > 8.0, "빠르게 하면 대각선 칸을 지나감 (%s)" % prev)
	_check(steps.max() - steps.min() < steps.max() * 0.1, "대각선도 같은 속도 (한 조각 %.3f ~ %.3f)" % [steps.min(), steps.max()])
	t.rules.walk_minutes = walk_was


## C-014: 피의 목욕탕 (2단계, 영지에 1채) — 새벽 06:00에 쿨타임이 끝난 혈족만 알아서 목욕 → 기분 +10 (24시간), 쿨타임 24시간
func _test_blood_bath() -> void:
	var t := _flat()
	t.gold = 9999
	t.wood = 999
	t.stone = 999
	t.steel = 99
	t.blood = 999
	_check(t.place_block_reason("blood_bath", Vector2i(0, 0)) == "영지 2단계부터", "2단계부터")
	t.stage = 2
	_put_building(t, "blood_bath", Vector2i(2, 28))
	_check(t.place_block_reason("blood_bath", Vector2i(0, 0)) == "영지에 1채만", "영지에 1채만")
	var b: Dictionary = t.buildings[-1]
	_check(BuildingTip.bath_text(t) == "혈족이 없습니다", "혈족이 없으면 툴팁 '혈족이 없습니다'")
	t.companions = {"hunter": {"kin": true}, "cook": {"kin": false}}
	t.day = 3
	t.minute = 0
	t.day_started = false
	_check(t.kin_mood("hunter") == t.rules.kin_mood_base, "혈족 기분 기본 %d" % t.rules.kin_mood_base)
	var lines: Array[String] = t.start_day()
	_check(t.kin_mood("hunter") == t.rules.kin_mood_base + t.rules.bath_mood and t.kin_mood_reasons("hunter")[0].text == "피의 목욕",
		"06:00 자동 목욕: 기분 %d ('피의 목욕' +%d)" % [t.kin_mood("hunter"), t.rules.bath_mood])
	_check(lines.any(func(l: String) -> bool: return l.contains("피의 목욕탕")) and t.bathed_this_morning() == ["hunter"], "집사 보고 + 지도: 오늘 새벽 목욕한 혈족")
	_check(not t.kin_state.has("cook"), "인간 동료는 안 씀")
	t.minute = 600  # 16:00
	_check(t.bath_cooldown_left("hunter") == 1440 - 600 and BuildingTip.bath_text(t).contains("다시 목욕까지 14:00"), "툴팁: %s" % BuildingTip.bath_text(t))
	# 저장하고 불러와도 그대로
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	copy.companions = t.companions
	copy.minute = 600
	_check(copy.bath_cooldown_left("hunter") == t.bath_cooldown_left("hunter") and copy.kin_mood("hunter") == t.kin_mood("hunter"), "저장·불러오기: 쿨타임·기분 그대로")
	# 다음 새벽: 쿨타임이 딱 끝나 다시 목욕 → 끊기지 않음
	t.day = 4
	t.minute = 0
	t.day_started = false
	t.start_day()
	_check(t.kin_mood("hunter") == t.rules.kin_mood_base + t.rules.bath_mood and t.kin_mood_reasons("hunter").size() == 1, "다음 새벽에도 다시 목욕 (기분 이유는 하나)")
	# 목욕탕이 없으면 24시간 뒤 효과가 끝남
	t.buildings.erase(b)
	t.day = 5
	t.minute = 0
	t.day_started = false
	t.start_day()
	_check(t.kin_mood("hunter") == t.rules.kin_mood_base, "목욕탕이 없으면 목욕 안 함 → 24시간 뒤 기분 %d" % t.rules.kin_mood_base)
	_check(t.book.people.all(func(p: Dictionary) -> bool: return not p.memories.any(func(m: Dictionary) -> bool: return m.key == "blood_bath")), "영지민 기분에는 변화 없음")


## C-015: 배고픔 단계 — 인간은 포만감 30/10 + 식량 예고, 혈족은 오늘 먹음 / 피 모자람 / 어제 굶음
func _test_hunger_faces() -> void:
	var t := _flat()
	var p: Dictionary = t.book.people[0]
	t.food = 9999
	p.satiety = 75
	_check(t.hunger_stage(p) == 0, "포만감 75 · 식량 넉넉: 괜찮음")
	t.food = 0
	_check(t.hunger_stage(p) == 1 and t.hunger_tip(p).begins_with("배고픔"), "식량이 저녁 끼니에 모자람 → 배고픔 (%s)" % t.hunger_tip(p))
	t.food = 9999
	p.satiety = 20
	_check(t.hunger_stage(p) == 1, "포만감 20: 배고픔")
	p.satiety = 0
	_check(t.hunger_stage(p) == 2 and t.hunger_tip(p).begins_with("굶주림"), "포만감 0: 굶주림")
	_check(t.resident_warnings().hungry == 1 and t.resident_matches(p, "hungry"), "경고 묶음·목록 거르기: 굶주림 1")
	# 인간 동료: 급식소 규칙 그대로
	t.companions = {"hunter": {"kin": false}, "cook": {"kin": true}}
	t.hunger_days = 0
	_check(t.companion_hunger_stage("hunter") == 0, "인간 동료: 식량 넉넉하면 괜찮음")
	t.food = 0
	_check(t.companion_hunger_stage("hunter") == 1, "인간 동료: 식량 예고가 모자라면 배고픔")
	t.hunger_days = 1
	_check(t.companion_hunger_stage("hunter") == 2, "인간 동료: 어제 식량이 모자랐으면 굶주림")
	# 혈족
	t.blood = 999
	_check(t.kin_thirst_stage("cook") == 0, "혈족: 피 넉넉 → 괜찮음")
	t.blood = 0
	t.items.erase("thick_blood")
	_check(t.kin_thirst_stage("cook") == 1 and t.kin_thirst_tip("cook").begins_with("목마름"), "혈족: 피가 해 질 녘 식사에 모자람 → 목마름")
	t.items["thick_blood"] = 5
	_check(t.kin_thirst_stage("cook") == 0, "진한 피가 있으면 목마르지 않음")
	t.kin_unfed.assign(["cook"])
	_check(t.kin_thirst_stage("cook") == 2 and t.companion_hunger_stage("cook") == 2, "어제 못 마심 → 갈증")
	_check(t.warnings().any(func(w: Dictionary) -> bool: return w.id == "kin_thirst" and w.count == 1), "경고 묶음: 갈증 혈족 1")
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.kin_unfed == t.kin_unfed, "저장·불러오기: 갈증 혈족 그대로")
	# 그림이 만들어지는지 (표정 3 × 인간/혈족, 아이콘)
	var ok: bool = true
	for kin: bool in [false, true]:
		for s in 3:
			ok = ok and HungerFace.face(s, kin).get_width() == 12
		ok = ok and HungerFace.icon(0, kin) == null and HungerFace.icon(2, kin).get_width() == 8
	_check(ok, "표정 12×12 · 아이콘 8×8")


func _test_lord_sun() -> void:
	var t := _flat()
	var gate: Vector2i = t.logistics.door(Logistics.CASTLE)
	_check(t.lord_at() == gate, "영주는 처음 갈림길 %s" % gate)
	_check(t.in_shade(Vector2(gate) + Vector2(0.5, 0.5)), "성 둘레는 그늘")
	var far := Vector2(19.5, 19.5)
	_check(not t.in_shade(far), "성에서 %d칸 넘으면 햇빛" % roundi(t.rules.castle_shade_radius))
	_check(t.sun_step(9, far) == 0 and t.sun_step(1, far) == 1, "그늘 밖 10분마다 1번")
	t.sun_step(5, far)
	_check(t.sun_step(3, Vector2(gate)) == 0 and t.sun_carry == 0, "그늘에 들면 처음부터")
	var path: Array[Vector2i] = t.logistics.path_for_lord(gate, Vector2i(38, 38))
	_check(not path.is_empty() and path[-1] == Vector2i(38, 38) and path.all(func(c: Vector2i) -> bool: return t.logistics.walkable(c)), "오른쪽 클릭 길찾기: %d칸" % path.size())
	_check(t.logistics.path_for_lord(gate, Vector2i(18, 18)).size() > 0 and not t.castle_center().is_zero_approx(), "막힌 칸(성)을 누르면 그 옆까지")
	# 검은 장막탑: 첫 채 무료, 반경 10 그늘
	_check(t.build_cost("veil_tower").is_empty(), "첫 검은 장막탑은 무료")
	t.gold = 0
	t.wood = 0
	_check(t.place("veil_tower", Vector2i(34, 34)), "돈이 없어도 지음")
	var tower: Dictionary = t.buildings[-1]
	_deliver(t)
	_check(tower.days_left == 0, "재료가 없으니 바로 완공")
	_check(t.in_shade(far) and t.nearest_shade(far).distance_to(t.center_of(tower)) < 0.1, "반경 10칸 그늘 + 화살표는 가까운 탑 쪽")
	_check(not t.build_cost("veil_tower").is_empty() and t.veil_freebie_used, "두 번째부터는 돈")
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.veil_freebie_used and copy.lord_at() == t.lord_at(), "저장: 무료 쓴 것 · 영주 자리")
	# 안개 제단이 있으면 영지 전체 그늘
	var t2 := _flat()
	t2.buildings.append({"uid": 99, "id": "mist_altar", "pos": Vector2i(0, 0), "days_left": 0, "assigned": "", "level": 1})
	_check(t2.count_on("mist_altar") == 0 or t2.in_shade(far), "안개 제단 = 영지 전체 그늘")


## 숲(F)이 왼쪽 줄에 있는 빈 분지
func _forest_flat() -> TerritoryLogic:
	var t := _flat()
	var rows: PackedStringArray = t.map.rows.duplicate()
	for y in rows.size():
		rows[y] = "F" + rows[y].substr(1)
	t.map.rows = rows
	t.logistics.dirty = true
	return t


func _test_territory_battles() -> void:
	var t := _flat()
	t.gold = 9999
	t.day_started = true
	t.minute = 0
	_check(t.battle_kinds_possible().is_empty(), "포로·첩자·늑대 조건이 없으면 사건 후보 없음")
	# 날뛰는 구울: 굶어 눈이 뒤집힌 구울이 있으면 다음 날 꼭
	t.book.ghouls.append({"id": 900, "name": "구울 갑", "rampage": true, "hungry_days": 3, "fed": true})
	t.day = 4
	t.plan_battle_event([])
	_check(t.battle_plan.get("kind", "") == "rampage" and int(t.battle_plan.at) >= t.rules.battle_event_from, "날뛰는 구울: 그날 꼭 (%s)" % t.battle_plan)
	t.battle_plan.at = 5
	var lines: Array[String] = t.work_until(6)
	_check(t.battle_event.get("kind", "") == "rampage" and t.battle_event.enemies == ["starving_ghoul"] and lines.any(func(l: String) -> bool: return l.contains("영주님이 가셔야")), "정한 시각에 나타남 + 알림")
	_check(t.logistics.walkable(t.battle_event_cell()), "사건 자리는 걸어갈 수 있는 칸")
	var fear: int = t.rule_scale
	lines = t.win_battle_event()
	_check(t.battle_event.is_empty() and not t.book.ghouls[0].rampage and t.rule_scale == fear - t.rules.rampage_win_scale, "이김: 구울 진정 · 저울 −%d" % t.rules.rampage_win_scale)
	t.book.ghouls[0].rampage = true
	t.start_battle_event("rampage")
	var deadline: int = int(t.battle_event.deadline)
	_check(deadline == t.minute + t.rules.battle_event_deadline, "기한 2시간")
	fear = t.rule_scale
	lines = t.work_until(deadline)
	_check(t.battle_event.is_empty() and t.rule_scale <= fear - t.rules.rampage_fail_scale,
		"기한 지남: 저울 −%d" % t.rules.rampage_fail_scale)
	# 탈옥
	t.castle.add_prisoner("bandit")
	_check(t.battle_kinds_possible() == ["jailbreak"], "포로가 있으면 탈옥 후보")
	t.rules = t.rules.duplicate()
	t.rules.jailbreak_helper_chance = 1.0
	t.start_battle_event("jailbreak")
	_check(t.battle_event.enemies == ["bandit", "bandit"] and t.battle_event.has("helper"), "포로 + 도운 영지민 (충성 가장 낮은)")
	var helper: int = int(t.battle_event.helper)
	var people: int = t.residents
	t.win_battle_event()
	_check(t.castle.prisoners.size() == 2 and t.residents == people - 1 and t.book.by_id(helper).is_empty(), "이김: 포로 그대로 + 도운 영지민도 감옥")
	var tension: int = t.castle.rival_tension
	t.start_battle_event("jailbreak")
	t.fail_battle_event()
	_check(t.castle.prisoners.size() == 1 and t.castle.rival_tension == tension + t.rules.jailbreak_fail_tension, "놓침: 포로 도망 · 긴장도 +%d" % t.rules.jailbreak_fail_tension)
	# 사냥꾼 첩자: 2단계 · 긴장도 50
	t.castle.rival_tension = 60
	_check(not t.battle_kinds_possible().has("spy"), "1단계엔 첩자 없음")
	t.stage = 2
	_check(t.battle_kinds_possible().has("spy"), "2단계 · 긴장도 60 → 첩자 후보")
	t.start_battle_event("spy")
	_check(t.battle_event.enemies == ["empire_scout", "bandit"] and t.battle_level() == 3, "첩자 + 도적, 레벨 3")
	t.win_battle_event()
	_check(t.castle.intel == 1, "이김: 정보 +1")
	t.start_battle_event("spy")
	t.fail_battle_event()
	_check(t.raid_bonus_pct == t.rules.spy_fail_raid_pct, "놓침: 다음 보복 +%d%% (기록만)" % t.rules.spy_fail_raid_pct)
	# 늑대 떼: 숲 3칸 안 농장
	var w := _forest_flat()
	w.gold = 9999
	w.wood = 999
	w.stone = 999
	_put_building(w, "farm", Vector2i(26, 4))
	_check(w.battle_kinds_possible().is_empty(), "숲에서 먼 농장은 늑대 없음")
	_put_building(w, "farm", Vector2i(4, 28))
	var farm: Dictionary = w.buildings[-1]
	_check(w.battle_kinds_possible() == ["wolves"], "숲 3칸 안 농장 → 늑대 후보")
	w.start_battle_event("wolves")
	_check(int(w.battle_event.farm) == int(farm.uid) and w.battle_event.enemies.size() in [2, 3] and w.battle_event.enemies.all(func(e: String) -> bool: return e == "wolf"), "늑대 2~3")
	var eff: float = w.efficiency(farm)
	w.fail_battle_event()
	_check(is_equal_approx(w.efficiency(farm), eff * w.rules.wolves_fail_output), "놓침: 그날 농장 산출 −50%")
	w.day += 1
	_check(is_equal_approx(w.efficiency(farm), eff), "다음 날은 그대로")
	# 저장
	t.start_battle_event("spy")
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.battle_event == t.battle_event and copy.raid_bonus_pct == t.raid_bonus_pct and copy.battle_event_cell() == t.battle_event_cell(), "저장·불러오기: 사건 그대로")
	# 하루 1번, 확률
	var count: int = 0
	var r := _forest_flat()
	_put_building(r, "farm", Vector2i(4, 28))
	for d in 300:
		r.day = d
		r.plan_battle_event([])
		if not r.battle_plan.is_empty():
			count += 1
	_check(count > 60 and count < 140, "1단계: 3일에 1번꼴 (300일 중 %d)" % count)


func _test_territory_battle_run() -> void:
	var run := _field_run()
	var t: TerritoryLogic = run.territory
	run.leave_territory()
	run.kin.append("blacksmith")
	var choices: Array[Dictionary] = run.territory_battle_choices(true)
	var smith: Dictionary = choices.filter(func(c: Dictionary) -> bool: return c.id == "blacksmith")[0]
	_check(smith.reason.begins_with("혈족"), "낮엔 혈족 못 나옴 (%s)" % smith.reason)
	_check(not choices.any(func(c: Dictionary) -> bool: return c.id == "lord"), "영주는 고르는 칸이 아니라 늘 나감")
	var free: Array = choices.filter(func(c: Dictionary) -> bool: return c.reason == "").map(func(c: Dictionary) -> String: return c.id)
	t.start_battle_event("spy")
	var encounter: EncounterData = run.make_territory_encounter(free)
	_check(encounter.party[0].is_lord and encounter.party.size() == 1 + mini(free.size(), 4) and encounter.enemies.size() == 2, "파티: 영주 + 고른 %d명 · 적 2" % free.size())
	_check(encounter.title.contains("사냥꾼 첩자"), "제목: %s" % encounter.title)
	# 햇빛 피해는 그 밤까지 이어짐, 0이면 죽음
	run.hp.clear()
	_check(run.apply_sun_damage(3, 10) and absf(run.lord_hp_ratio() - 0.7) < 0.02, "햇빛 3번 → HP 70%")
	_check(not run.apply_sun_damage(7, 10), "HP 0 → 영주 사망")
	run.hp.clear()
	run.depart()


func _test_witch_swamp() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_256.tres")
	var t := _open(TerritoryLogic.new(m, _rules2()))
	var hut: Rect2i = m.witch_rect()
	var door: Vector2i = m.witch_door()
	var dist: float = m.swamp_center().distance_to(t.castle_center())
	_check(hut.size == Vector2i(6, 6) and hut.position.x < 100 and hut.position.y < 100 and dist > 50.0 and dist < 70.0, "마녀의 집 3×3, 성에서 북서쪽 %d칸 (%s)" % [roundi(dist), hut])
	_check(m.swamp_radius == 12.0 and m.tile(door) == "K", "늪 반경 12 · 문 앞은 오솔길")
	var kinds: Dictionary = {}
	for y in range(hut.position.y - 14, hut.end.y + 14):
		for x in range(hut.position.x - 14, hut.end.x + 14):
			var ch: String = m.tile(Vector2i(x, y))
			if TerritoryMapData.SWAMP.contains(ch):
				kinds[ch] = int(kinds.get(ch, 0)) + 1
	_check(kinds.size() == 6 and int(kinds.V) > 50 and int(kinds.U) > 100, "늪 칸 6종 (%s)" % kinds)
	# 영지민은 늪에 안 들어감 · 짓기·개간 안 됨
	var mud := Vector2i(-1, -1)
	for y in range(hut.position.y - 6, hut.end.y + 6):
		for x in range(hut.position.x - 6, hut.end.x + 6):
			if m.tile(Vector2i(x, y)) == "U" and mud.x < 0:
				mud = Vector2i(x, y)
	_check(not t.logistics.walkable(door) and not t.logistics.walkable(mud), "영지민 길: 늪 칸 못 지나감")
	t.gold = 999
	t.wood = 999
	_check(t.place_block_reason("house", mud) != "" and t.clear(mud) != "", "늪은 짓기·개간 안 됨 (%s)" % t.place_block_reason("house", mud))
	# 영주: 3일 06:00 전엔 못 들어감
	var gate: Vector2i = t.logistics.door(Logistics.CASTLE)
	t.day = 2
	_check(not t.swamp_open() and t.logistics.path_for_lord(gate, door).is_empty() and not t.near_witch(door), "2일: 늪이 짙은 안개 (영주도 못 감)")
	t.day = 3
	var path: Array[Vector2i] = t.logistics.path_for_lord(gate, door)
	_check(t.swamp_open() and not path.is_empty() and path[-1] == door and path.any(func(c: Vector2i) -> bool: return m.tile(c) == "K"), "3일: 갈림길 → 판자 길 → 문 앞 (%d칸)" % path.size())
	_check(t.logistics.lord_walkable(mud) and not t.logistics.lord_walkable(hut.position) and t.near_witch(door), "영주는 진흙을 걷고, 집·늪물은 못 지나감")
	var water := Vector2i(-1, -1)
	for y in range(hut.position.y - 10, hut.end.y + 10):
		for x in range(hut.position.x - 10, hut.end.x + 10):
			if m.tile(Vector2i(x, y)) == "V" and water.x < 0:
				water = Vector2i(x, y)
	_check(not t.logistics.lord_walkable(water), "늪물은 영주도 못 지나감")
	_check(is_equal_approx(t.logistics._lord_grid().get_point_weight_scale(mud), Logistics.MUD_SLOW), "진흙은 1.5배 느림 (길찾기 무게)")
	# 그늘: 늪 안은 햇빛 없음
	_check(t.in_shade(m.swamp_center() + Vector2(0, 8)) and not t.in_shade(m.swamp_center() + Vector2(0, 30)), "늪 안 = 그늘, 늪 밖(성에서 먼 곳) = 햇빛")
	# 늪 냄새: 늪 경계 + 4칸
	_check(t.smells_swamp(m.swamp_center() + Vector2(0, 15)) and not t.smells_swamp(m.swamp_center() + Vector2(0, 17)), "늪 냄새: 경계 + 4칸까지")
	# 3일 새벽 소식
	t.day = 2
	t.day_started = false
	t.minute = 0
	t.companions = {"hunter": {}}
	t.day = 3
	var lines: Array[String] = t.start_day()
	_check(lines.any(func(l: String) -> bool: return l.contains("북서쪽 늪의 안개")) and lines.any(func(l: String) -> bool: return l.contains("리라")), "3일 새벽: 안개가 옅어짐 + 리라 한 줄")


func _test_witch_day() -> void:
	var run := _field_run()
	var t: TerritoryLogic = run.territory
	t.day = 3
	t.gold = 200
	t.blood = 100
	run.witch_open()
	var shop: Array[Dictionary] = run.witch.visible_stock()
	_check(run.witch.stock_day == 3 and shop.size() == 4 and shop[0].item == "witch_heal", "3일 상점: 고정 2 + 무작위 2")
	run.witch_buy(0, false)
	run.witch_buy(0, true)
	_check(t.gold == 180 and t.blood == 90 and run.inventory.get("witch_heal", 0) == 2 and run.witch_buy_block(shop[0], false) == "다 팔림", "치유 물약 금화 20 · 피 10, 하루 한 칸 2개")
	run.witch_open()  # 같은 날 다시 들어가도 그대로
	_check(run.witch_buy_block(run.witch.visible_stock()[0], false) == "다 팔림", "같은 날 다시 와도 다 팔림")
	t.day = 4
	run.witch_open()
	_check(run.witch.stock_day == 4 and int(run.witch.visible_stock()[0].left) == 2, "다음 날 06:00: 상점이 바뀜")
	# 재료 팔기 · 모아 오기: 창고 + 소지품
	t.items["herb"] = 2
	run.inventory["herb"] = 1
	_check(run.witch_holding("herb") == 3, "가진 약초: 창고 2 + 소지품 1")
	run.witch_sell("herb")
	_check(t.gold == 180 + 3 * run.witch_sell_price("herb") and run.witch_holding("herb") == 0, "약초 3개 팔기")
	run.witch.offer = run.witch.rules.quests[0].duplicate(true)
	run.witch_accept()
	_check(int(run.witch.quest.deadline) == 7, "모아 오기: 받은 날 + 3일 낮까지")
	t.items["herb"] = 5
	var gold: int = t.gold
	var text: String = run.witch_turn_in(1)
	_check(t.gold == gold + 40 and run.witch.friendship == 10 and not t.items.has("herb"), "약초 5 넘김 → 금화 40 + 친분 10 (%s)" % text)
	_check(run.witch._make_offer(4, t.rng).is_empty() and not run.witch._make_offer(5, t.rng).is_empty(), "새 의뢰는 다음 날")
	# 사냥 의뢰: 받은 뒤 첫 사냥 밤 → 그 새벽(다음 날)까지 넘김, 그다음 날이면 실패
	t.day = 5
	run.witch.offer = run.witch.rules.quests[3].duplicate(true)
	run.witch_accept()
	_check(int(run.witch.quest.deadline) == 6 and run.witch.quest.text.contains("다음 사냥 밤"), "사냥: 5일 낮에 받아 6일 밤 사냥 → 6일 낮까지")
	var copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(copy.witch.friendship == 10 and copy.witch.quest.id == "hunt_wolves" and copy.witch.stock_day == 4, "저장·불러오기: 친분 · 받은 의뢰 · 상점 그대로")
	t.day = 6
	run.witch_open()
	_check(not run.witch.quest.is_empty(), "6일 낮: 아직 기한 안")
	t.day = 7
	run.witch_open()
	_check(run.witch.quest.is_empty() and run.witch.friendship == 5, "7일: 기한이 지나 실패 (친분 −5)")
	# 단골 · 밤의 벗
	run.witch.friendship = 30
	_check(run.witch.visible_stock().size() == 6 and run.witch.tier_name() == "단골", "단골: 흡혈 강화 약 · 희귀 재료 칸")
	run.witch.quest = {"id": "x", "kind": "gather", "item": "herb", "need": 1, "rewards": [{"gold": 40}], "text": "x"}
	_check(run.witch.reward_options()[0].gold == 60, "단골: 의뢰 보상 ×1.5")
	run.witch.quest = {}
	run.witch.friendship = 70
	var last: Dictionary = run.witch.visible_stock()[-1]
	_check(last.name == "저주 장신구" and run.witch_buy_block(last, false) == "구현 전", "밤의 벗: 저주 장신구 칸 (구현 전)")
	var encounter: EncounterData = run.make_field_encounter(["wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST)
	_check(Array(encounter.items).any(func(i: ItemData) -> bool: return i.id == "witch_heal"), "산 물약은 다음 전투 아이템에")


## C-020 ⑥: 갈림길 면접 (residents.md 9장)
func _test_gate() -> void:
	var t := _flat()
	t.first_days = true
	t.day = 1
	t.rules.gate_applicants = PackedInt32Array([4, 6, 8])  # 면접 흐름은 예전 인원으로 봄 (C-033 공식은 _test_gate_count)
	t.rules.gate_bed_max = 0
	t.rules.gate_fed_bonus = 0
	t.rules.gate_couple_every = 0  # 부부 카드는 _test_life에서
	var list: Array[Dictionary] = t.gate.open_today()
	_check(list.size() == 4 and list.all(func(a: Dictionary) -> bool: return a.kind == "normal"), "1일 지원자 4명 (동료 · 수상한 지원자 없음)")
	_check(list.filter(func(a: Dictionary) -> bool: return a.person.gender == "m").size() == 2, "1일은 남 2 · 여 2")
	_check(t.gate.pending() and t.residents == 2, "받기 전엔 영지민 그대로 (지원자는 명단 밖)")
	_check(t.gate.open_today() == list, "같은 날 다시 열면 남은 지원자 그대로")
	var lumber := _put_building(t, "lumber_yard", Vector2i(0, 0))
	var a: Dictionary = list[0]
	a.person.skills = {"wood": 2}
	_check(t.gate.home_choices(a).is_empty() and t.gate.default_home(a) == 0, "빈 집이 없으면 노숙")
	var hut := _put_building(t, "hovel", Vector2i(0, 8))
	_put_building(t, "hovel", Vector2i(4, 8))
	_check(t.book.residents_of(hut.uid).size() == 1 and t.book.homeless().is_empty(), "움막 (1명) 두 채에 한스 · 그레타가 먼저 들어감")
	var cottage := _put_building(t, "house", Vector2i(8, 0))
	var p: Dictionary = a.person
	var lumber_free: int = t.book.free_seats(lumber)
	_check(t.gate.accept(0, cottage.uid).contains("받았습니다") and t.residents == 3 and p.home == cottage.uid
		and int(p.work_pref) == 0 and t.book.free_seats(lumber) == lumber_free and p.job == "idle",
		"받기: 영지민 +1 · 고른 집 · 벌목 ★2여도 일 없음 = 노는 영지민, 벌목장 빈 칸 그대로 (C-241)")
	_check(t.book.seat(p, lumber.uid) and p.job == "gather" and int(p.work_pref) == lumber.uid, "받은 사람을 벌목장 칸에 앉히면 바로 일함")
	t.book.seat(p, 0)
	var b: Dictionary = list[0]
	if b.person.gender == p.gender:
		b.person.gender = "f" if p.gender == "m" else "m"
	var choices: Array[Dictionary] = t.gate.home_choices(b)
	_check(not choices.is_empty() and choices[0].uid == cottage.uid and choices[0].heart and t.gate.default_home(b) == cottage.uid,
		"반대 성별이 혼자 사는 오두막이 맨 앞 · 기본")
	_check(not String(choices[0].text).contains("♥") and String(choices[0].text).contains(" · " + String(p.name)), "면접 집 글에는 ♥ 없이 이름만 (C-256: %s)" % choices[0].text)
	var left: int = list.size()
	_check(t.gate.reject(0).contains("돌려보냈습니다") and list.size() == left - 1 and t.residents == 3, "돌려보내기: 사라짐")
	t.gate.accept(0, 0)
	_check(t.book.people[-1].home == 0 and int(t.book.people[-1].home_pref) == -1, "빈자리가 있어도 「집 없이」 → 노숙 (그대로)")
	t.gate.reject_rest()
	_check(not t.gate.pending() and t.gate.accepted_today == 2, "다 끝남: 오늘 2명")
	# 2일: 볼크 — 새 게임이 아닌 영지(first_days 끔)에선 바로 동료 카드. 새 게임은 보통 지원자 모양 (C-026 · C-064, _test_run_link)
	t.first_days = false
	t.gate.offers = {"blacksmith": 2, "cook": 3}
	t.rules.suspicious_chance = 0.0
	t.day = 2
	list = t.gate.open_today()
	var volk: int = list.find_custom(func(x: Dictionary) -> bool: return x.kind == "companion")
	_check(list.size() == 1 and volk >= 0 and list[volk].unit == "blacksmith" and not list.any(func(x: Dictionary) -> bool: return x.kind == "hunter"), "2일 아침: 볼크 (첫 동료 두 장은 없음 — 첫 동료는 서장 브람, C-139)")
	_check(t.gate.companion_due("cook") == false, "마르타는 3일 · 식당이 있어야 옴")
	# 저장: 남은 지원자 (영지민 사전은 int로)
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.gate.applicants.size() == 1 and copy.gate.gate_day == 2 and copy.gate.offered == ["blacksmith"]
		and copy.gate.applicants.all(func(x: Dictionary) -> bool: return x.person.is_empty() or typeof(x.person.id) == TYPE_INT), "저장 → 불러오기: 남은 지원자 그대로")
	_check(t.gate.accept(volk, 0).contains("동료로 합류") and t.gate.take_joined() == ["blacksmith"] and t.gate.take_joined().is_empty(), "볼크를 받음 → 런에 넘길 동료")
	t.first_days = true
	# 볼크를 돌려보내면 4일 면접에 다시 옴
	var g := _flat()
	g.gate.offers = {"blacksmith": 2}
	g.day = 2
	var gl: Array[Dictionary] = g.gate.open_today()
	var vi: int = gl.find_custom(func(x: Dictionary) -> bool: return x.kind == "companion")
	_check(g.gate.reject(vi).contains("4일"), "볼크를 돌려보냄 → 4일 면접에 다시 옴")
	g.day = 3
	var back3: bool = g.gate.open_today().any(func(x: Dictionary) -> bool: return x.kind == "companion")
	g.day = 4
	var back4: bool = g.gate.open_today().any(func(x: Dictionary) -> bool: return x.kind == "companion")
	_check(not back3 and back4, "3일엔 없고 4일에 다시")
	# 3일: 8명 + 마르타 + 수상한 지원자 (마늘 목걸이)
	_put_building(t, "canteen", Vector2i(26, 0))
	t.rules.suspicious_chance = 1.0
	t.rules.gate_hunter_chance = 0.0  # 3일부터 확률 모험가 지원자는 여기선 빼고
	t.gate.table = t.gate.table.duplicate()
	t.gate.table.suspicious = [t.gate.table.suspicious[0]]
	t.day = 3
	list = t.gate.open_today()
	_check(list.size() == 1 and list[0].unit == "cook", "3일 아침: 마르타만 (식당이 있음)")
	t.gate.applicants.clear()
	t.rules.gate_visit_chance = 1.0
	t.rules.gate_visit_min = 2
	t.rules.gate_visit_max = 2
	var came: String = t.gate.visit_hour()
	list = t.gate.applicants
	var sus: int = list.find_custom(func(x: Dictionary) -> bool: return x.kind == "suspicious")
	_check(came.contains("나그네가 3명") and list.size() == 3 and sus >= 0 and t.book.has_trait(list[sus].person, "pious") and list[sus].person.skills.values().max() >= 2,
		"한 시간마다 확률로 나그네 2명 + 수상한 지원자 (신앙심 깊음 · 솜씨 ★2) — %s" % came)
	_check(t.gate.visit_hour() == "", "면접이 밀려 있으면 더 안 옴")
	t.suspicion = 0
	t.gate.accept(sus, 0)
	_check(t.suspicion == 5, "수상한 지원자를 받음 → 의심 +5")
	t.gate.applicants.clear()
	t.rules.gate_visit_chance = 0.0
	_check(t.gate.visit_hour() == "" and not t.gate.pending(), "확률이 안 맞으면 아무도 안 옴")
	var day1 := _flat()
	day1.day = 1
	day1.rules.gate_visit_chance = 1.0
	_check(day1.gate.visit_hour() == "" or day1.gate.applicants.size() > 0, "1일은 아침 면접 · 14:00 늦은 지원자만")
	# 4일부터 2~4명 (+ 감찰 통과 뒤 7일 +2)
	t.day = 4
	t.rules.suspicious_chance = 0.0
	t.gate.offers = {}
	var n: int = t.gate.applicant_count(4)
	_check(n >= 2 and n <= 5, "4일부터 2~4명 (기분 60↑ +1) — %d" % n)
	t.audit.result = {"done": true, "day": 3, "grade": "A", "dine": ""}  # 감찰 결과는 audit (C-030)
	_check(t.secret.applicant_change(10) == t.rules.gate_pass_bonus and t.secret.applicant_change(11) == 0, "감찰 통과 뒤 7일 +2, 그 뒤엔 없음")


## C-020 ⑧: 의심 (residents.md 10장, day-events.md 8장)
func _test_suspicion() -> void:
	var t := _flat()
	t.first_days = true
	t.day = 1
	_put_building(t, "dormitory", Vector2i(26, 14))  # 성(8~11) 바로 옆: 의심과 상관없음 (C-283)
	t.book.assign_homes()
	_check(t.book.people.any(func(p: Dictionary) -> bool: return int(p.home) != 0) and t.secret.possible_events().has("noise"), "성 옆집에 삶 · 「이상한 소리」 사건은 영지민만 있으면")
	t.suspicion = 20
	var report: Array[String] = []
	t.secret.daily(report)
	_check(t.suspicion == 15 and report.any(func(l: String) -> bool: return l.begins_with("의심 20 → 15") and not l.contains("성 이웃") and l.contains("하루 -5")) and report.any(func(l: String) -> bool: return l.begins_with("영지민들 사이 소문")),
		"하루 끝: 성 옆집이어도 하루 −5만 = 15 (C-283), 새벽 내역 한 줄 「의심 20 → 15」 · 소문 한 줄 (C-057)")
	var rumor0: Array = Array(t.secret.table.rumors[0])
	_check(t.book.people.any(func(p: Dictionary) -> bool: return p.log.any(func(l: String) -> bool: return rumor0.any(func(r: String) -> bool: return l.contains(r)))), "의심 0~29 소문이 일지에")
	for p in t.book.people:
		t.book.set_home(p, 0)
	report.clear()
	t.secret.daily(report)
	_check(t.suspicion == 10, "노숙도 −5만")
	var well := _put_building(t, "well", Vector2i(0, 0))
	t.secret.on_built(well, report)
	t.secret.on_built(_put_building(t, "well", Vector2i(4, 0)), report)
	_check(t.suspicion == 5 and t.secret.well_done, "우물 처음 −5 (두 번째는 없음)")
	t.secret.on_built(_put_building(t, "gallows", Vector2i(8, 0)), report)
	_check(t.suspicion == 10, "교수대 +5")
	# 사건: 2일은 창문의 그림자
	t.day = 2
	var lines: Array[String] = []
	t.secret.morning(lines)
	_check(t.secret.event.get("id", "") == "window" and t.secret.due_event().is_empty(), "2일: 창문의 그림자 (정한 시각 전엔 안 뜸)")
	t.minute = int(t.secret.event.minute)
	var due: Dictionary = t.secret.due_event()
	_check(due.get("id", "") == "window", "시각이 되면 뜸")
	var before_ignore: int = t.suspicion
	t.secret.answer_event("ignore")
	_check(t.suspicion == before_ignore + _up(t, 8) and t.secret.due_event().is_empty(), "[못 본 척] → 원래 값 +8 (보통 −10%%), 한 번만 (C-057)")
	t.rules.excuse_success = PackedFloat32Array([1.0, 1.0, 1.0, 1.0])
	t.secret.event = {"id": "mirror", "minute": 0, "person": 0, "done": false}
	_check(t.secret.choice_block_reason("hush") != "", "[입막음]은 사람이 있어야")
	t.secret.answer_event("excuse")
	_check(t.suspicion == before_ignore + _up(t, 8) - 5, "[둘러댐] 성공 → −5")
	var keep: int = t.suspicion
	t.secret.daily(report)
	_check(t.secret.accomplice_day == 0 and t.book.people.any(func(p: Dictionary) -> bool: return p.log.any(func(l: String) -> bool: return SecretLogic.ACCOMPLICE_LINES.any(func(a: String) -> bool: return l.contains(a)))),
		"C-132 공범 줄: 핑계가 먹힌 날 하루 끝 → 영지민 일지에 그 핑계를 따라 한 줄")
	t.suspicion = keep
	t.rules.excuse_success = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	t.secret.event = {"id": "noise", "minute": 0, "person": 0, "done": false}
	t.secret.answer_event("excuse")
	_check(t.suspicion == keep + _up(t, 6), "[둘러댐] 실패 → 원래 4 × 1.5 = +6 (보통 −10%%)")
	var after_fail: int = t.suspicion
	var hushed: Dictionary = t.book.people[0]
	var fear0: int = t.rule_scale
	t.secret.event = {"id": "wine", "minute": 0, "person": int(hushed.id), "done": false}
	t.secret.answer_event("hush")
	_check(t.suspicion == after_fail and t.rule_scale == fear0 - 5 and t.book.mood_reasons(hushed).any(func(r: Dictionary) -> bool: return r.text.begins_with("입막음")), "[입막음] → 의심 그대로, 저울 −5 · 그 사람 기분 −10")
	t.suspicion = 17
	_check(t.secret.possible_events().has("window") and not t.secret.possible_events().has("mirror"), "거울 사건은 영지민 15명부터")
	# 100 → (8일 전 처음) 공공연한 비밀 → 60 · 이름 「소문」 (C-050)
	t.suspicion = 98
	t.secret.add(5)
	_check(t.secret.open_secret and t.suspicion == t.rules.open_secret_reset and t.book.people[0].log[-1].contains("밤형 인간") and t.secret.gauge_name() == "소문", "100 → 공공연한 비밀 → 60 · 「소문」 (일지가 바뀜)")
	t.secret.add(50)
	_check(t.suspicion == 99 and not t.secret.hunters_tonight, "8일 전 두 번째 100: 99에서 멈춤 (사냥꾼 안 옴)")
	t.secret.add(-50)
	_check(t.suspicion == 49, "게이지는 계속 움직임")
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.secret.open_secret and copy.secret.well_done and copy.secret.counted.size() == 1, "저장 → 불러오기")


## C-020 ⑩: 감찰 (day-play.md 12장)
func _test_inspection() -> void:
	# C-087: 3일 예비 점검 없음 — 3일 16:00이 지나도 아무 일 없음 · 지원자 수 그대로
	var t := _flat()
	t.first_days = true
	t.day = 3
	t.minute = 600
	t.book.add_new(18, "migrant")
	t.audit.taste = "plenty"
	_check(not t.secret.has_method("inspect") and not t.secret.has_method("checklist") and t.secret.applicant_change(4) == 0, "예비 점검 없음 (점검표 · 보상 · 다음 날 면접 +1 없음)")
	# 7일 감찰: 장부 (취향 ×2만) · 마을 · 밤 · 등급
	t.day = 4
	_check(t.audit.days_left() == 3, "4일: 감찰 D-3")
	var ledger: Array[Dictionary] = t.audit.ledger()
	var mults: Dictionary = {}
	for r: Dictionary in ledger:
		mults[r.id] = int(r.mult)
	_check(ledger.size() == 5 and mults.fed_rest == 2 and mults.housed == 1 and mults.suspicion == 1 and mults.tax == 1, "장부 5칸, 취향 「풍요」 항목 「먹고 쉬는 영지」만 ×2 (%s)" % [mults])
	var people: int = t.book.population()
	var tax: int = people * t.rules.audit_tax_per_resident * (2 if t.audit.taste == "tax" else 1)
	_check(t.audit.tax_amount() == tax and tax > 0, "C-035 세금 = 영지민 %d × 2 (「세금」 취향이면 × 4) = %d" % [people, tax])
	t.gold = tax - 1
	_check(t.audit.pay_tax().contains("모자랍니다") and not t.audit.tax_paid, "세금: 금화가 모자라면 못 냄")
	t.gold = tax + 50
	_check(t.audit.pay_tax().contains("냈습니다") and t.audit.tax_paid and t.gold == 50, "세금 금화 %d 납부" % tax)
	t.book.add(t.book.make("native"))
	_check(not t.audit.tax_paid and t.audit.tax_due() == t.rules.audit_tax_per_resident * (2 if t.audit.taste == "tax" else 1), "낸 뒤 영지민이 늘면 모자란 만큼 더 내야 함 (%d)" % t.audit.tax_due())
	_check(t.audit.pay_tax().contains("더 냈습니다") and t.audit.tax_paid, "모자란 만큼 더 냄")
	t.day = t.rules.audit_day
	t.minute = t.rules.audit_minute
	_check(t.audit.due(), "7일 18:00: 감찰관 오토 도착")
	t.audit.taste = "clean"  # 마을 가점 ×2 검사
	_put_building(t, "flowerbed", Vector2i(t.map.castle_rect().position) + Vector2i(4, 10))
	_check(int(t.audit.village_seen().plus.get("화단", 0)) == 1 and not t.audit.village_tally().plus.has("화단"), "화단 1개: 눈에는 띄지만 가점은 2개부터")
	_put_building(t, "flowerbed", Vector2i(t.map.castle_rect().position) + Vector2i(30, 30))  # 성에서 멀어도 셈 (C-209)
	var res: Dictionary = t.audit.start()
	_check(not t.audit.due() and int(res.walk.plus.get("화단", 0)) == 1, "화단 2개 (하나는 멀리) → 가점 1단계 (%s)" % [res.walk])
	var many: Dictionary = t.audit.village_tally({"minus": {"노숙자": 3, "무너진 폐허": 6}, "plus": {"빈자리 없는 집": 40, "2레벨 이상 건물": 2, "우물": 1}})
	_check(many.minus == {"노숙자": 2, "무너진 폐허": 2} and many.plus == {"빈자리 없는 집": 3, "우물": 1}, "영지가 커도 종류마다 최대 3단계, 감점은 올림 · 가점은 내림 (%s)" % [many])
	_check(int(res.walk_score) == clampi(20 - 4 * _sum(res.walk.minus) + 8 * _sum(res.walk.plus), 0, 40), "취향 깔끔함: 가점 ×2 (마을 %d)" % res.walk_score)
	t.rng.seed = 1
	t.rules.audit_sneak_caught = 1.0
	var sus: int = t.suspicion
	t.audit.choose_night("sneak")
	_check(bool(t.audit.result.caught) and int(t.audit.result.night_score) == 0 and t.suspicion == sus + _up(t, 20), "몰래 사냥 → 들킴: 밤 0점 · 의심 +20")
	t.day = t.rules.audit_day + 1
	var lines: Array[String] = t.audit.finish()
	var total: int = int(res.ledger_score) + int(res.walk_score)
	var grade: String = "S" if total >= 90 else ("A" if total >= 70 else ("B" if total >= 50 else "C"))
	_check(String(t.audit.result.grade) == grade and lines[0].contains("%s등급" % grade), "8일 06:00 등급 %s (%d점)" % [grade, total])
	_check(t.audit.finish().is_empty(), "등급은 한 번만")
	if grade == "C":
		_check(t.audit.breakfast(true) != "" and t.audit.applicant_change(t.day + 1) == -2, "C → 아침 식사 예: 면접 −2")
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.audit.taste == "clean" and copy.audit.tax_paid and String(copy.audit.result.grade) == grade, "저장: 취향 · 세금 · 등급")
	# 등급 경계 · 저녁 식사 점수
	var g := _flat()
	g.first_days = true
	g.audit.result = {"day": 7, "ledger": {"population": true, "housed": true, "fed_rest": false, "suspicion": true, "tax": true}, "ledger_score": 40, "walk_score": 40, "night": "", "night_score": 0, "done": false, "grade": "", "dine": ""}
	g.audit.choose_night("dine")
	_check(int(g.audit.result.night_score) == mini(g.audit.questions().filter(func(q: Dictionary) -> bool: return q.ok).size() * 7, 20), "저녁 식사: 좋은 답 하나 +7 (최대 20)")
	g.day = 8
	g.audit.finish()
	_check(String(g.audit.result.grade) == ("S" if int(g.audit.result.total) >= 90 else "A") and g.audit.applicant_change(9) == 2, "S · A → 7일 동안 면접 +2 (%d점 %s)" % [g.audit.result.total, g.audit.result.grade])
	# 3일 아침 30명 → 금화 +50
	var c := _flat()
	c.first_days = true
	c.day = 3
	c.book.add_new(28, "migrant")
	var gold: int = c.gold
	var morning: Array[String] = []
	c.secret.morning(morning)
	c.secret.morning(morning)
	_check(c.gold == gold + 50 and morning.size() == 1, "3일 아침 영지민 30명↑: 금화 +50 (한 번)")


func _sum(d: Dictionary) -> int:
	var n: int = 0
	for k: String in d:
		n += int(d[k])
	return n


## C-020 ⑪: 하루 흐름 — 피로 · 식사 · 주인 없음 · 출산
func _test_first_day_needs() -> void:
	var t := _flat()
	t.first_days = true
	t.day = 1
	t.slept_day = 1  # 새 게임 1일 06:00 (전날 밤 없음)
	t.food = 99
	var cottage := _put_building(t, "house", Vector2i(0, 0))
	var hall := _put_building(t, "canteen", Vector2i(26, 0))
	t.book.assign_homes()
	_check(not t.has_owner(hall) and t.work_status().any(func(w: Dictionary) -> bool: return w.id == "no_owner") and not t.canteen_serving(),
		"주인 없는 식당: 「주인 없음」 · 밥을 안 줌 (찬 음식)")
	t.work_until(t.rules.work_end_minute)
	var hans: Dictionary = t.book.people[0]
	_check(hans.fatigue >= 40 and hans.fatigue <= 56, "모닥불 없음 (C-068): 22:00까지 일함 → 피로 약 +48 (%d)" % hans.fatigue)
	_check(t.book.average_satiety() >= 50, "찬 음식 두 끼로도 포만감 평균 50↑")
	t.advance_day()
	var lines: Array[String] = t.start_day()
	_check(t.book.people.all(func(p: Dictionary) -> bool: return p.fatigue == 0) and not lines.any(func(l: String) -> bool: return l.contains("울음소리")),
		"오두막에서 자면 피로 0 · 아이는 안 생김 (C-062, 영지민 %d)" % t.book.population())
	_check(t.secret.housed_count() == t.book.population(), "모두 집 있음 (%d/%d)" % [t.secret.housed_count(), t.book.population()])
	t.book.set_job(hans, "owner", hall.uid)
	_check(t.canteen_serving(), "주인을 앉히면 밥을 줌")


## 예전 테스트용 규칙: 시작 영지민 2명 (한스 · 그레타). C-022부터 게임은 5명 — _test_start에서 따로 확인
func _rules2() -> TerritoryRules:
	var rules: TerritoryRules = (load("res://data/territory/rules.tres") as TerritoryRules).duplicate()
	rules.start_residents = 2
	rules.audience_on = true  # 알현 규칙은 그대로 봄 (게임은 꺼 둠, 2026-12-09)
	rules.start_wanderers = 0  # 규칙 테스트는 예전 1일 면접 (떠돌이 3명은 _test_wanderers)
	rules.late_applicant = true
	rules.auto_jobs = true  # 규칙 테스트는 예전처럼 처음 일이 정해져 있음 (게임은 일 없음, _test_residents가 봄)
	# 규칙 테스트는 예전 시작 자원(금화 60 · 나무 40 · 돌 40)을 기준으로 씀. 게임 시작값(C-023)은 _test_start가 봄
	rules.start_gold = 60
	rules.start_wood = 40
	rules.start_stone = 40
	return rules


## C-037: 밤 사냥 꺼 둠 — 3일이 지나도 조용한 날 (22:00 취침 → 다음 날), 동료 안 드러남, 피를 못 먹어도 굶주림 없음
func _test_hunt_off() -> void:
	RunState.hunt_on = false
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	for i in 5:
		_check(run.is_quiet_day() and run.manual_bedtime(), "%d일: 조용한 날 · 근무가 끝나면 잠" % run.territory_day())
		run.run_day()
		run.end_quiet_day()
	_check(run.prologue and run.territory_day() == 6 and not run.territory.companions_revealed, "6일 낮까지 사냥 없이 이어짐 · 동료 안 드러남")
	run.territory.blood = 0
	_check(run.territory.lord_meal_result(false) == 0 and run.territory.lord_hunger_days == 0, "피를 못 먹어도 굶주림 없음")
	RunState.hunt_on = true


## C-068: 광장 축제 (광장 · 20% · 감찰 날 X) · 모이기 · 고백 → ♥? → 「같은 방」 바람 → 같은 집 · 22:00 해산 · 바람 · 창가의 눈빛 · 일기
func _test_life() -> void:
	var t := _flat()
	t.first_days = true
	t.day = 1
	t.food = 999
	t.book.people.clear()
	for g: String in ["m", "f", "m", "f", "m", "f", "m", "f"]:
		t.book.add(t.book.make("native", "human", {"gender": g}))
	var life: VillageLife = t.life
	# ① 광장이 없으면 축제 없음 · 근무 끝 뒤에도 시계는 새벽까지 (C-068)
	t.rules.festival_chance = 1.0
	t.work_until(t.rules.dusk_minute)
	_check(not life.roll_festival(), "광장이 없으면 축제를 안 굴림")
	t.work_until(1000)
	_check(t.minute == 1000 and not life.evening() and life.crushes.is_empty(), "축제가 없으면 근무 끝 (22:00) 뒤에도 시계가 흐름 · ♥? 없음")
	t.advance_day()
	t.start_day()
	# ② 광장 · 확률 1 → 18:00 굴림 → 열기: 휴식 중인 사람은 집에 · 기분 「축제」 · 의심 −5 · 공포 −3
	var plaza := _put_building(t, "plaza", Vector2i(12, 12))
	t.work_until(t.rules.dusk_minute)
	_check(life.roll_festival() and not life.roll_festival(), "광장이 있으면 18:00에 굴림 (하루 한 번)")
	var tired_one: Dictionary = t.book.people[7]
	tired_one.fatigue = 90
	t.suspicion = 30
	var fear_before: int = t.rule_scale
	life.open_festival()
	_check(life.festival_today() and life.evening() and t.work_end() == t.rules.dusk_minute and t.sleep_minute() == 960, "축제 날: 18:00에 일이 끝나고 22:00에 잠")
	_check(not life.attending(tired_one) and t.book.people.slice(0, 7).all(func(p: Dictionary) -> bool: return life.attending(p) and p.memories.any(func(m: Dictionary) -> bool: return m.key == "festival" and int(m.value) >= t.rules.festival_mood)),
		"휴식 중 (피로 80↑)은 집에 · 모인 7명 기분 +%d 「축제」" % t.rules.festival_mood)
	_check(t.suspicion == 30 + t.rules.festival_suspicion and t.rule_scale == fear_before + t.rules.scale_festival, "의심 %d · 저울 +%d" % [t.rules.festival_suspicion, t.rules.scale_festival])
	# ③ 20:00 고백: 짝 없는 어른 7명 → 1 + 7/6 = 2쌍 · 기분 「고백」 · ♥? · 22:00 해산 피로 −20
	var fat_before: int = int(t.book.people[0].fatigue)
	t.work_until(900)
	_check(life.confessed.size() == 2 and life.crushes.size() == 2 and life.together_queue.size() == 2, "고백 2쌍 → ♥? 2쌍 (%d)" % life.confessed.size())
	var lover: Dictionary = t.book.by_id(int(life.confessed[0][0]))
	_check(lover.memories.any(func(m: Dictionary) -> bool: return m.key == "confess" and int(m.value) == t.rules.confession_mood), "고백한 사람 기분 +%d 「고백」" % t.rules.confession_mood)
	t.work_until(960)
	_check(int(t.book.people[0].fatigue) <= maxi(fat_before + t.rules.festival_fatigue, 0) + 1 and not life.evening(), "22:00 해산: 모인 사람 피로 %d" % t.rules.festival_fatigue)
	var report: Array[String] = t.advance_day()
	_check(report.filter(func(l: String) -> bool: return l.begins_with("어젯밤 광장 축제: ") and l.ends_with("서로 좋아하게 됐습니다. ♥")).size() == 2, "영주가 없던 축제의 고백은 아침 보고에 쌍마다 한 줄")
	var morning: Array[String] = t.start_day()
	_check(not morning.any(func(l: String) -> bool: return l.contains("울음소리")), "축제 다음 날도 아이 없음 (C-062)")
	# ④ 다음 날 07:00 첫 바람 = 「같은 방을 쓰고 싶어요」 → 같은 집 → ♥
	t.work_until(t.rules.together_wish_minute)
	_check(life.wish.get("kind", "") == "together" and life.wish_text().contains("같은 방을 쓰고 싶어요"), "07:00 첫 바람: 「%s」" % life.wish_text())
	var pair: Array = life.crushes[0]
	_put_building(t, "house", Vector2i(0, 0))
	for p in t.book.people:  # C-078: 노숙하는 사람이 생기면 ♥? 둘이 먼저 같은 집에 (place_together 없이)
		p.home = 0
		p.home_pref = 0
	life.crushes = [pair]
	life.couples = []
	t.book.assign_homes()
	var lovers: Dictionary = t.book.by_id(int(pair[0]))
	_check(int(lovers.home) != 0 and int(lovers.home) == int(t.book.by_id(int(pair[1])).home) and not life.crushes.has(pair) and life.couples.has(pair)
		and lovers.memories.any(func(m: Dictionary) -> bool: return m.key == "together"), "서로 좋아하는 쌍은 빈 집에 먼저 같이 들어감 → 연인 (C-078 · C-256)")
	var copy := TerritoryLogic.from_dict(t.map, t.rules, t.to_dict())
	_check(copy.life.festival_day == life.festival_day and copy.life.festival_count == 1 and copy.life.crushes.size() == life.crushes.size() and copy.life.couples == life.couples and copy.dusk_day == t.dusk_day, "축제 · ♥ 저장")
	# 감찰 날 · 28일은 굴리지 않음
	t.day = t.rules.audit_day
	_check(not life.roll_festival(), "감찰 날은 축제 없음")
	t.day = t.rules.festival_last_day
	_check(not life.roll_festival(), "1막 마지막 날은 축제 없음")
	t.day = 2
	# ② 바람: 들어주면 기분 +5 · 무시해도 하루 끝에 그냥 사라짐
	var tired: Dictionary = t.book.people[2]
	tired.fatigue = 80
	life.wish = {"person": int(tired.id), "kind": "tired", "day": t.day}
	tired.fatigue = 10
	var lines: Array[String] = []
	life.tick(lines)
	_check(life.wish.is_empty() and tired.memories.any(func(m: Dictionary) -> bool: return m.key == "wish" and int(m.value) == t.rules.wish_mood), "바람을 들어주면 기분 +%d" % t.rules.wish_mood)
	life.wish = {"person": int(tired.id), "kind": "flowers", "day": t.day}
	t.advance_day()
	t.start_day()
	_check(life.wish.is_empty(), "못 들어준 바람은 하루 끝에 사라짐 (불이익 없음)")
	# ⑥ 창가의 눈빛: 하루 3번 · 의심 +3 · 목마른 영주면 ×2
	var lucky: Dictionary = t.book.people[5]
	for i in [4, 5, 6, 7]:
		t.book.people[i].home = 0  # 영주 집 문 앞 = 창가 반경 안
	t.suspicion = 0
	t.lord_hunger_days = 0
	life.gaze(lucky)
	_check(life.charmed(lucky) and t.suspicion == _up(t, t.rules.gaze_suspicion), "눈빛: 매혹 · 의심 +%d" % t.rules.gaze_suspicion)
	t.lord_hunger_days = 2
	life.gaze(t.book.people[6])
	_check(t.suspicion == _up(t, t.rules.gaze_suspicion) + _up(t, t.rules.gaze_suspicion * 2), "목마른 영주면 눈빛 의심 ×2 (%d, 보통 −10%%)" % t.suspicion)
	life.gaze(t.book.people[7])
	_check(life.gaze_left() == 0 and life.gaze_block(t.book.people[4]) != "", "하루 3번까지")
	# ⑧ 일기: 하루 끝마다 한 장 · 새 쪽 표시
	life.unread = false
	var pages_before: int = life.diary.size()
	t.advance_day()
	_check(life.diary.size() == pages_before + 1 and life.unread, "하루 끝에 영주의 일기 한 장 · 안 읽음 표시")


## C-039: 근무 시간 2~20시간 (기본 16 = 22:00), 오늘부터 바로 · 지금보다 짧게는 못 줄임 · 짧게 일하면 오래 자서 피로가 더 풀림 · 저장
func _test_work_hours() -> void:
	var t := _flat()
	_check(t.work_hours == 16 and t.work_end() == 960, "기본 16시간 = 22:00까지")
	_check(not t.set_work_hours(1) and not t.set_work_hours(21) and t.set_work_hours(20) and t.work_end() == 1200, "2~20시간만 (20 = 02:00)")
	t.set_work_hours(16)
	t.work_until(300)  # 11:00
	_check(not t.set_work_hours(5) and t.set_work_hours(6) and t.work_hours == 6, "지금(11:00)보다 짧게는 못 줄임, 12:00까지는 됨")
	t.work_until(2000)
	_check(t.minute == TerritoryLogic.NIGHT_END and t.hour == 6, "근무 끝(12:00) 뒤에는 일 없이 시계만 새벽까지 (모두 잠, C-068)")
	var copy := TerritoryLogic.from_dict(t.map, t.rules, t.to_dict())
	_check(copy.work_hours == 6, "근무 시간은 저장되고 다음 날로 이어짐")
	# 짧은 하루 = 오래 잠 = 피로가 더 풀림
	var long := _flat()
	var short := _flat()
	short.set_work_hours(2)
	for x: TerritoryLogic in [long, short]:
		for p in x.book.people:
			p.fatigue = 60
		x.advance_day()
	var avg := func(x: TerritoryLogic) -> float:
		return x.book.people.reduce(func(s: float, p: Dictionary) -> float: return s + float(p.fatigue), 0.0) / x.book.people.size()
	_check(avg.call(short) < avg.call(long), "2시간 근무가 16시간보다 피로가 더 풀림 (%.1f < %.1f)" % [avg.call(short), avg.call(long)])
	_check(short.bed_minute == 120 and long.bed_minute == 960, "잔 시각 = 근무 끝 (08:00 · 22:00)")


## 버그 (2026-12-15): 근무 끝이 정확히 18:00 (12시간)이면 낮 시계가 18:00에서 멈추고 (영주 18:00 순서 전),
## work_until(720)이 퇴근 (logistics.end_day)을 안 불러 일터에 서 있었음
func _test_work_end_dusk() -> void:
	var t := _flat()
	t.rules.migrate_per_day = 0
	t.food = 999
	var p: Dictionary = t.book.people[0]
	var yard: Dictionary = _put_building(t, "lumber_yard", Vector2i(28, 4))
	t.book.set_job(p, "gather", yard.uid)
	t.set_work_hours(12)
	t.work_until(600)  # 16:00
	var key: String = "p:%d" % int(p.id)
	_check(t.logistics.agents.has(key) and String(t.logistics.agents[key].kind) == "seat", "16:00: 벌목장 칸에서 일함")
	t.work_until(t.rules.dusk_minute)  # 낮 화면은 영주 18:00 순서 전엔 18:00 (720)에서 멈춤
	_check(t.minute == 720 and not (t.logistics.agents.has(key) and String(t.logistics.agents[key].kind) == "seat"),
		"근무 끝 18:00에 딱 멈춰도 퇴근 (%s)" % [t.logistics.agents.get(key, {}).get("kind", "없음")])


## C-116 ③ 식사 기준 = 영주 지침 (30~80, 저장) · ④ 즉시 취침 (오늘 근무 끝 = 지금, 내일은 원래대로) · ② 칸 빼기
func _test_meal_line_sleep_now() -> void:
	var t := _flat()
	t.rules.migrate_per_day = 0
	t.food = 999
	_check(t.meal_line == t.rules.eat_below and t.meal_line == 50, "식사 기준 처음 50")
	_check(not t.set_meal_line(20) and not t.set_meal_line(90) and t.set_meal_line(80) and t.meal_line == 80, "30~80만")
	t.set_meal_line(30)
	var p: Dictionary = t.book.people[0]
	var yard: Dictionary = _put_building(t, "lumber_yard", Vector2i(28, 4))
	t.book.set_job(p, "gather", yard.uid)
	var key: String = "p:%d" % int(p.id)
	for i in 30:
		t.logistics.tick()
	_check(t.logistics.agents.has(key) and String(t.logistics.agents[key].kind) == "seat", "칸에서 일함")
	p.satiety = 40
	for i in 30:
		t.logistics.tick()
	_check(String(t.logistics.agents[key].task.get("type", "")) != "eat", "식사 기준 30: 포만감 40이면 계속 일함")
	t.set_meal_line(50)
	for i in 120:
		t.logistics.tick()
		if String(t.logistics.agents[key].task.get("type", "")) == "eat":
			break
	_check(String(t.logistics.agents[key].task.get("type", "")) == "eat", "식사 기준 50: 포만감 40이면 밥 먹으러 (%s)" % [t.logistics.agents[key].task])
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.meal_line == 50, "식사 기준 저장")
	# ④ 즉시 취침
	var u := _flat()
	u.rules.migrate_per_day = 0
	u.food = 999
	var q: Dictionary = u.book.people[0]
	var yard2: Dictionary = _put_building(u, "lumber_yard", Vector2i(28, 4))
	u.book.set_job(q, "gather", yard2.uid)
	u.work_until(300)  # 11:00
	var key2: String = "p:%d" % int(q.id)
	_check(u.can_sleep_now() and u.sleep_now() and u.work_end() == 300 and u.sleep_minute() == 300, "11:00 즉시 취침 → 오늘 근무 끝 11:00")
	u.work_until(u.minute)
	_check(not (u.logistics.agents.has(key2) and String(u.logistics.agents[key2].kind) == "seat"), "그 자리에서 퇴근")
	var wood: int = u.wood
	u.work_until(600)
	_check(u.wood == wood and u.minute == 600, "자는 동안 생산 없음 · 시계는 흐름 (18:00 순서 그대로)")
	_check(not u.can_sleep_now() and not u.sleep_now(), "근무가 끝나면 다시 못 누름")
	var copy2 := TerritoryLogic.from_dict(u.map, u.rules, JSON.parse_string(JSON.stringify(u.to_dict())))
	_check(copy2.work_end() == 300, "즉시 취침 저장 (그날)")
	u.advance_day()
	_check(u.work_end() == u.work_hours * 60 and u.sleep_now_day != u.day, "다음 날은 원래 근무 시간 (%d)" % u.work_end())
	# ② 칸 빼기 (오른쪽 클릭 · 상태창 버튼이 부름)
	u.book.set_job(q, "gather", yard2.uid)
	u.book.unseat(q)
	_check(int(q.work_pref) == 0 and u.book.sent_to(yard2.uid).is_empty(), "칸에서 빼면 노는 영지민")
	_check(u.book.pick_list(yard2)[0].id == q.id or int(u.book.pick_list(yard2)[0].get("work_pref", 0)) == 0, "「+」 목록 맨 위 = 노는 사람")


## C-040: 도로 — 직선 · 빈 땅만 · 다시 끌면 지움 · 한 칸 지움 · 건물을 지으면 밑 도로 없어짐 · 저장 · 무료
func _test_roads() -> void:
	var t := _flat()
	_check(TerritoryLogic.road_line(Vector2i(2, 2), Vector2i(6, 3)) == [Vector2i(2, 2), Vector2i(3, 2), Vector2i(4, 2), Vector2i(5, 2), Vector2i(6, 2)],
		"끌면 가로 · 세로 중 긴 쪽으로 곧게 (누른 칸에서 시작)")
	_check(TerritoryLogic.road_line(Vector2i(2, 5), Vector2i(3, 2)).size() == 4 and TerritoryLogic.road_line(Vector2i(4, 4), Vector2i(4, 4)) == [Vector2i(4, 4)], "세로 줄 · 한 칸")
	t.map.rows[2] = t.map.rows[2].substr(0, 4) + "F" + t.map.rows[2].substr(5)
	var gold: int = t.gold
	var wood: int = t.wood
	var r: Dictionary = t.lay_roads(TerritoryLogic.road_line(Vector2i(2, 2), Vector2i(6, 2)))
	_check(r.added == 4 and t.is_road(Vector2i(3, 2)) and not t.is_road(Vector2i(4, 2)), "빈 땅 4칸만 깔림 (숲 칸은 건너뜀)")
	_check(t.gold == gold and t.wood == wood and t.ground(Vector2i(3, 2)) == ".", "무료 · 땅은 그대로 빈 땅 (모양만)")
	r = t.lay_roads(TerritoryLogic.road_line(Vector2i(2, 2), Vector2i(6, 2)))
	_check(r.removed == 4 and t.roads.is_empty(), "다 깔린 줄을 다시 끌면 지움")
	t.lay_roads(TerritoryLogic.road_line(Vector2i(0, 8), Vector2i(5, 8)))
	_check(t.remove_road(Vector2i(1, 8)) and not t.is_road(Vector2i(1, 8)) and not t.remove_road(Vector2i(1, 8)), "한 칸 지우기")
	var copy := TerritoryLogic.from_dict(t.map, t.rules, t.to_dict())
	_check(copy.is_road(Vector2i(0, 8)) and copy.roads.size() == 5, "저장되고 불러와짐")
	_rich(t)
	_check(t.place_block_reason("hovel", Vector2i(3, 8)) == TerritoryLogic.ON_ROAD and not t.place("hovel", Vector2i(3, 8)) and t.is_road(Vector2i(3, 8)), "도로 위에는 못 지음 (C-306)")


## C-044: 건설 칩 · 장식 겹침 +6 · 영주의 동상 · 약초방 · 목욕탕 · 선술집
func _test_clinic() -> void:
	_check(TerritoryLogic.building_data("herb_hut").display_name == "치료소" and TerritoryLogic.building_data("herb_hut").max_level == 3, "약초방 → 치료소 (id herb_hut 그대로 · 최대 3레벨)")
	var t := _flat()
	_rich(t)
	for i in 6:
		t.book.add(t.book.make("native"))
	var clinic: Dictionary = _put_building(t, "herb_hut", Vector2i(2, 28))
	for p in t.book.people:
		p.blood_vol = 100
		p.donated_today = false
		p.memories = []
	t.book.people[0].blood_vol = 70  # 80 아래는 사혈 안 받음
	var lines: Array[String] = []
	t._checkups(lines)
	_check(t.checkups_today == 0 and lines.is_empty() and not t.clinic_staffed(), "주인(약초사)이 없으면 사혈 0")
	t.book.set_job(t.book.people[1], "")
	t.book.set_job(t.book.people[2], "")
	_check(t.book.seat_best(clinic) and t.clinic_staffed() and t.clinic_slots() == 3, "주인이 앉으면 하루 사혈 3명")
	var blood0: int = t.blood
	var sus0: int = t.suspicion
	t._checkups(lines)
	var checked: Array = t.book.people.filter(func(p: Dictionary) -> bool: return p.donated_today)
	_check(t.checkups_today == 3 and checked.size() == 3 and t.blood > blood0 and t.suspicion == sus0, "3명 사혈 · 피 +%d · 의심 그대로" % (t.blood - blood0))
	_check(checked.all(func(p: Dictionary) -> bool: return int(p.blood_vol) == 80 and int(p.donations) == 0 and str(t.book.mood_reasons(p).map(func(r: Dictionary) -> String: return String(r.text))).contains("영주님이 건강을 챙겨 주심")), "사혈: 혈액량 −20 · 사혈 횟수 안 셈 · 기분 「영주님이 건강을 챙겨 주심」")
	_check(not t.book.people[0].donated_today, "혈액량 80 아래는 안 받음")
	var donated: Dictionary = t.book.donate(10)
	_check(int(donated.count) == t.book.people.filter(func(p: Dictionary) -> bool: return int(p.donations) > 0).size() and checked.all(func(p: Dictionary) -> bool: return int(p.donations) == 0), "같은 날 사혈 받은 사람은 병원 사혈에서 안 뽑힘")
	clinic.level = 2
	_check(t.clinic_slots() == 5, "2레벨 사혈 5명")
	# 빈혈 치료: 혈액량 회복 2배
	var sick: Dictionary = t.book.people[0]
	sick.blood_vol = 40
	var other: Dictionary = t.book.people[1]
	other.blood_vol = 60
	t.book.daily_needs(false)
	var base: int = t.rules.blood_regen + (t.rules.blood_regen_trait if t.book.has_trait(sick, "sturdy") else (-t.rules.blood_regen_trait if t.book.has_trait(sick, "frail") else 0))
	_check(int(sick.blood_vol) == 40 + base + t.rules.blood_regen, "빈혈(50↓) 혈액량 회복 2배 (40 → %d)" % sick.blood_vol)
	_check(int(other.blood_vol) > 60 and int(other.blood_vol) <= 60 + t.rules.blood_regen + t.rules.blood_regen_trait, "빈혈 아니면 그대로 (60 → %d)" % other.blood_vol)
	var t2: TerritoryLogic = TerritoryLogic.from_dict(t.map, t.rules, t.to_dict())
	_check(t2.checkups_total == 3 and t2.checkups_today == 3, "사혈 수 저장")


func _test_welfare() -> void:
	var ids: Array = TerritoryTabs.CHIPS.map(func(c: Array) -> String: return String(c[0]))
	_check(ids.has("welfare") and ids.has("decor") and ids.has("monument") and (TerritoryTabs.CHIPS[2][2] as Array).has("mine"), "건설 칩: 복지 · 장식 · 기념물 (재료에 광산)")
	_check(TerritoryLogic.building_data("hospital").category == "welfare" and TerritoryLogic.building_data("flowerbed").category == "decor" and TerritoryLogic.building_data("plaza").category == "decor", "병원 → 복지 · 화단 · 광장 → 장식")
	var t := _flat()
	_rich(t)
	_plain(t)
	var home: Dictionary = _put_building(t, "dormitory", Vector2i(1, 1))
	var p: Dictionary = t.book.people.filter(func(x: Dictionary) -> bool: return int(x.home) == int(home.uid))[0]
	var base: int = t.book.mood(p)
	_put_building(t, "streetlamp", Vector2i(8, 2))
	_put_building(t, "statue", Vector2i(8, 4))
	_check(t.book.mood(p) == base, "가로등 · 조각상은 꾸미기: 기분 그대로 (C-109, %d → %d)" % [base, t.book.mood(p)])
	_put_building(t, "statue", Vector2i(8, 6))
	_put_building(t, "flowerbed", Vector2i(10, 2))
	_check(t.book.mood(p) == base and not TerritoryLogic.building_data("flowerbed").has_aura() and TerritoryLogic.building_data("statue").aura_radius == 0.0, "화단 · 조각상 여럿도 기분 그대로 · 반경 데이터 없음 (C-109)")
	# 분수대 (C-084): 효과 없는 장식 — 기분 · 공포 · 의심 그대로
	var fd: BuildingData = TerritoryLogic.building_data("fountain")
	_check(fd != null and fd.category == "decor" and fd.size == Vector2i(4, 4) and fd.cost_stone == 8 and fd.cost_brick == 4 and fd.unlock_stage == 1 and (TerritoryTabs.CHIPS.filter(func(ch: Array) -> bool: return ch[0] == "decor")[0][2] as Array).has("fountain"), "분수대: 장식 칩 · 2×2 · 돌 8 · 벽돌 4 · 1단계")
	var mood_before: int = t.book.mood(p)
	var fear_before: int = t.rule_scale
	var sus_before: int = t.suspicion
	var fountain: Dictionary = _put_building(t, "fountain", Vector2i(10, 6))
	t.secret.on_built(fountain, [] as Array[String])
	_check(t.book.mood(p) == mood_before and t.rule_scale == fear_before and t.suspicion == sus_before, "분수대는 기분 · 저울 · 의심을 안 바꿈")
	t.secret.add(30)
	var sus: int = t.suspicion
	var statue: Dictionary = _put_building(t, "lord_statue", Vector2i(28, 28))
	var report: Array[String] = []
	t.secret.on_built(statue, report)
	t.secret.on_built(statue, report)
	_check(t.suspicion == sus - 10 and report.size() == 1 and t.book.mood(p) == base + 8 - int(t.rules.suspicion_bands[0].mood), "영주의 동상: 의심 −10 (한 번만) · 영지 전체 기분 +8 (반경 아님, C-109에도 그대로)")
	t.stage = 2
	_check(t.place_block_reason("lord_statue", Vector2i(28, 2)).contains("1채만"), "동상은 1채만")

	# 목욕탕: 피로 높은 순 · 피로 −15 · 그날 사혈 표시
	for x in t.book.people:
		x.fatigue = 50
	_put_building(t, "bathhouse", Vector2i(28, 2))
	var lines: Array[String] = []
	t._evening_visits(lines)
	_check(t.book.people.all(func(x: Dictionary) -> bool: return int(x.fatigue) == 35 and int(x.get("bath_day", -1)) == t.day) and lines.size() == 1, "목욕탕: 근무가 끝나면 피로 −15 · 오늘 사혈 +10%")
	# 선술집: 주인이 없으면 안 열림 → 주인이 있으면 기분 +4
	var bar: Dictionary = _put_building(t, "tavern", Vector2i(2, 8))
	t.book.set_job(t.book.people[0], "")  # 주인을 앉힐 쉬는 영지민
	lines.clear()
	t._evening_visits(lines)
	_check(t.book.people.all(func(x: Dictionary) -> bool: return x.memories.all(func(m: Dictionary) -> bool: return m.key != "tavern")), "선술집: 주인이 없으면 손님 없음")
	t.book.seat_best(bar)
	t._evening_visits(lines)
	_check(t.book.people.all(func(x: Dictionary) -> bool: return x.memories.any(func(m: Dictionary) -> bool: return m.key == "tavern" and int(m.value) == 4 and int(m.days) == 2)), "선술집: 주인이 있으면 들른 사람 기분 +4 (다음 날까지)")


func book_names_ok(book: ResidentBook) -> bool:
	var rng := RandomNumberGenerator.new()
	for i in 40:
		if not book.table.names.has(book.table.pick_name("m", rng)) or not book.table.names_f.has(book.table.pick_name("f", rng)):
			return false
	return true


## C-050: 영주 식사 단계별 · 적 피 분류 × 단계 · 영주 각성 · 의심 100 → 교단의 진격 · 결과
func _test_c050() -> void:
	var t := _flat()
	_check(t.lord_meal() == 3, "1단계 영주 식사 피 3")
	t.stage = 2
	_check(t.lord_meal() == 5 and t.castle.meal_cost(0) >= 5, "2단계 5")
	t.stage = 3
	_check(t.lord_meal() == 10, "3단계 10")
	t.stage = 1
	var br: BattleRules = load("res://data/battle/rules.tres")
	var wolf: UnitData = load("res://data/enemies/wolf.tres")
	var bandit: UnitData = load("res://data/enemies/bandit.tres")
	var priest: UnitData = load("res://data/enemies/priest.tres")
	var sigil: UnitData = load("res://data/enemies/sigil_wolf.tres")
	var fang: UnitData = load("res://data/enemies/ash_fang.tres")
	_check(BattleLogic.stage_blood(wolf, 1, br) == 1 and BattleLogic.stage_blood(wolf, 3, br) == 2, "짐승 피 1 · 1 · 2")
	_check(BattleLogic.stage_blood(bandit, 1, br) == 2 and BattleLogic.stage_blood(bandit, 2, br) == 3 and BattleLogic.stage_blood(bandit, 3, br) == 4, "인간 피 2 · 3 · 4")
	_check(BattleLogic.stage_blood(priest, 3, br) == 6, "교회 피 3단계 6")
	_check(BattleLogic.stage_blood(sigil, 1, br) == 3 and BattleLogic.stage_blood(fang, 1, br) == 30 and BattleLogic.stage_blood(fang, 2, br) == 50, "정예 짐승 ×3 · 보스 30 · 50")
	_check(BattleLogic.stage_blood(wolf, 0, br) == wolf.reward_blood, "단계 0 = 데이터 값 (테스트 전투)")
	var knight: UnitData = load("res://data/enemies/hunter_knight.tres")
	_check(knight != null and knight.tier == BattleTypes.Tier.ELITE and load("res://data/enemies/vigilante.tres") != null and load("res://data/enemies/crossbowman.tres") != null, "새 적 3: 자경단 · 석궁병 · 사냥꾼 기사(정예)")
	# 나그네 피는 단계별 (15 / 25 / 40)
	var night := NightMapLogic.new(load("res://data/field/maps/frontier.tres"), load("res://data/field/rules.tres"), 9)
	night.stage = 2
	night.pins = {"w_t1": {"kind": "traveler", "site": "w_t1", "battles": [], "level": 1, "enemy_first": [], "index": 0, "event": "traveler", "done": false}}
	night.move_to("w_t1")
	NightMapLogic.blood_override = 1.0  # 비율 전 값 (C-321: 게임은 1/3)
	night.act("choice:0")
	NightMapLogic.blood_override = null
	_check(int(night.loot.get("blood", 0)) == 25, "2단계 나그네 피 +25")
	_check(night.suspicion == 8, "소각로가 없으면 내일 의심 +8")
	for want: Array in [[3, 0, 5], [4, 0, 4], [5, 0, 3], [5, 1, 2]]:  # 소각로 1 · 2 · 3레벨 · 「조금만」은 그대로 (C-201)
		night.suspicion = 0
		night.traveler_cut = want[0]
		night.pins = {"w_t1": {"kind": "traveler", "site": "w_t1", "battles": [], "level": 1, "enemy_first": [], "index": 0, "event": "traveler", "done": false}}
		night.act("choice:%d" % want[1])
		_check(night.suspicion == want[2], "소각로 −%d · 선택 %d → 내일 의심 +%d (%d)" % [want[0], want[1], want[2], night.suspicion])

	# 영주 각성
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 5
	run.start()
	run.prologue = false
	var lord: UnitData = load("res://data/units/lord.tres")
	var base_hp: int = run.party_member(run.make_field_encounter(["wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST), 0).max_hp
	run.territory.blood = 50
	_check(run.awaken_block_reason() != "" and run.awaken() != "" and run.awakening == 0, "피 60이 없으면 각성 못 함")
	run.territory.blood = 60
	_check(run.awaken_block_reason().contains("피의 제단") and run.awaken().contains("피의 제단") and run.awakening == 0, "피의 제단이 없으면 각성 못 함 (C-201)")
	run.territory.research.done["blood_altar"] = true
	run.awaken()
	var hp1: int = run.party_member(run.make_field_encounter(["wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST), 0).max_hp
	_check(run.awakening == 1 and run.territory.blood == 0 and hp1 == roundi(base_hp * 1.2), "각성 1: 피 −60 · 최대 HP +20%% (%d → %d)" % [base_hp, hp1])
	run.territory.blood = 250
	var slots: int = run.lord_equip_slots()
	_check(run.awaken_block_reason().contains("붉은 제단") and run.awaken() != "" and run.awakening == 1, "1레벨 제단은 각성 1단계까지")
	run.territory.research.done["blood_altar_2"] = true
	run.awaken()
	_check(run.awakening == 2 and run.awaken_block_reason().contains("밤의 제단"), "붉은 제단은 2단계까지")
	run.territory.research.done["blood_altar_3"] = true
	run.awaken()
	_check(run.awakening == 3 and run.territory.blood == 0 and run.lord_equip_slots() == slots + 1 and is_equal_approx(run.awakening_thirst_shift(), 0.1), "각성 2 · 3: 피 100 · 150, 스킬 칸 +1, 갈증 구간 +10%p")
	var logic := BattleLogic.from_encounter(run.make_field_encounter(["wolf"], 1, FieldLogic.Initiative.PLAYER_FIRST), run)
	_check(logic.blood_stage == 1 and is_equal_approx(logic.thirst_shift, 0.1), "전투: 피 단계 · 갈증 이동이 넘어감")
	_check(lord != null and run.awaken_cost() == 0, "3번 뒤엔 더 없음")

	# 의심 100: 8일부터 교단의 진격
	var s := _flat()
	s.day = 8
	s.suspicion = 98
	s.secret.add(5)
	_check(not s.secret.hunters_tonight and s.secret.crusade_day == 9 and s.suspicion == 100 and not s.secret.open_secret, "8일 의심 100 → 「내일 밤 도착」 예고 (공공연한 비밀 회의 없음, C-057)")
	s.secret.add(-30)
	_check(s.suspicion == 100 and s.secret.crusade_minutes_left() > 0, "예고 뒤엔 100에서 멈춤 · 도착까지 남은 시간")
	s.day = 9
	var dawn: Array[String] = []
	s.secret.morning(dawn)
	_check(s.secret.hunters_tonight and dawn.any(func(l: String) -> bool: return l.contains("오늘 밤")), "다음 날 새벽: 오늘 밤 교단의 진격")
	var r: TerritoryRules = s.rules
	var plain: Array[Dictionary] = HuntersLogic.waves(r, 2, 0, {})
	_check(plain[0].enemies.size() == 3 and plain[1].enemies.has("priest") and plain[2].enemies.count("hunter_knight") == r.hunters_knight_max and plain[2].enemies.count("crossbowman") == 2, "교단의 진격: 자경단 3 / 수도사 2 + 사제 / 심판관 최대 + 석궁병 2")
	_check(int(plain[0].level) == r.hunters_level and r.hunters_level == 14, "C-119: 적 레벨 14 (핵심부 12 + 2) — 거의 못 이김")
	var prepped: Array[Dictionary] = HuntersLogic.waves(r, 3, 1, {"barrier": true, "donation": true})
	_check(prepped[0].enemies.size() == 2 and not prepped[1].enemies.has("priest") and prepped[2].enemies.count("hunter_knight") == 3, "결계 −1 · 헌금 사제 없음")
	_check(HuntersLogic.waves(r, 1, 0, {"gate": true})[0].enemies.size() == 2 and HuntersLogic.waves(r, 1, 0, {"informant": true})[0].enemies.size() == 4, "바리케이드 1웨이브 −1 · 밀고자 +1 (C-057)")
	var f := _flat()
	f.book.add_new(3, "migrant")
	var grumpy: Dictionary = f.book.people[0]
	f.book.add_memory_text(grumpy, "test_sad", "시험", -80, 3)
	_check(not f.secret.informant_at_gate(), "공포의 길이 아니면 밀고자 없음")
	f.rule_scale = -60
	_check(f.secret.scale_stage() == -2 and f.book.attitude(grumpy) == "grudge" and f.secret.informant_at_gate(), "공포의 길 + 태도 「원망」 영지민 → 밀고자가 문을 엶 (저울 %d · 기분 %d, C-158)" % [f.rule_scale, f.book.mood(grumpy)])
	_check(HuntersLogic.leave_count(40, 0, r, false) == 4 and HuntersLogic.leave_count(40, 1, r, false) == 3 and HuntersLogic.leave_count(40, 2, r, false) == 2 and HuntersLogic.leave_count(40, 0, r, true) == 2 and HuntersLogic.leave_count(40, 3, r, false) == 0,
		"떠나는 사람: 0웨이브 10%% · 1웨이브 5%% (최소 3) · 2웨이브 2명 · 숨기면 절반 · 이기면 0")

	# 0웨이브 결과: 가까운 비싼 건물 2채 전소 · 영지민 10% · 공포 · 의심 60 · 3일 쉼
	var near_big: Dictionary = _put_building(s, "dormitory", Vector2i(26, 14))
	var near_small: Dictionary = _put_building(s, "hovel", Vector2i(26, 24))
	var far: Dictionary = _put_building(s, "hovel", Vector2i(2, 2))
	var pop: int = s.book.population()
	var fear_before: int = s.rule_scale
	var res: Dictionary = HuntersLogic.apply_result(s, 0, {})
	_check(String(near_big.get("damaged", "")) == "burned" and int(near_big.days_left) == 1 and not (near_big.cost as Dictionary).is_empty(), "영주 집 가까운 건물 전소 → 재료 50%%로 다시 짓는 공사")
	_check(String(near_small.get("damaged", "")) == "burned" and String(far.get("damaged", "")) == "burned", "못 막은 웨이브마다 1채: 0웨이브 = 가까운 순 3채 (울타리 없음, C-057)")
	_check(s.book.population() <= pop - 1 and s.rule_scale == maxi(fear_before - r.hunters_scale[0], -100) and s.suspicion == 60 and int(res.lord_hp_penalty) == r.hunters_zero_lord_hp_pct, "영지민이 떠남 · 저울 −10 · 의심 60 · 다음 밤 영주 HP −30%%")
	_check(not s.secret.hunters_tonight and s.secret.hunters_rest_until == s.day + 3, "진 뒤 3일은 안 옴")
	s.suspicion = 98
	s.secret.add(5)
	_check(s.suspicion == 99 and not s.secret.hunters_tonight, "쉬는 동안엔 99에서 멈춤")
	# 승리: 의심 40 · 피 · 은 조각
	var w := _flat()
	w.day = 9
	w.stage = 2
	w.blood = 0
	w.secret.hunters_tonight = true
	var won: Dictionary = HuntersLogic.apply_result(w, 3, {})
	_check(w.suspicion == 40 and w.blood == 30 and int(w.items.get("silver_shard", 0)) == 3 and int(won.blood) == 30 and w.secret.hunters_rest_until == 0 and w.secret.hunters_count == 1, "3웨이브 승리: 의심 40 · 피 30 · 은 조각 3")
	# 2웨이브 (C-057): 방어선 안 시설이 먼저 부서짐 → 정비 공사 30%, 다 고치면 다시 셈
	var h := _flat()
	h.day = 9
	var house: Dictionary = _put_building(h, "dormitory", Vector2i(26, 14))
	house.level = 2
	var fence: Dictionary = _put_building(h, "fence", Vector2i(24, 24))
	_check(int(h.defense_counts().get("fence", 0)) == 1, "방어선 안 울타리 1")
	var h_lines: Array = HuntersLogic.apply_result(h, 2, {}).lines
	_check(String(fence.get("damaged", "")) == "broken" and int(fence.days_left) == 1 and String(house.get("damaged", "")) == "" and int(house.level) == 2 and h.defense_counts().is_empty()
		and h_lines.any(func(l: String) -> bool: return l.begins_with("정비가 필요한 건물")), "2웨이브: 울타리가 대신 부서짐 (집은 무사) · 「정비가 필요한 건물 1」")
	HuntersLogic.apply_result(h, 2, {})
	_check(String(house.get("damaged", "")) == "half" and int(house.days_left) == 1 and not (house.cost as Dictionary).is_empty(), "시설이 없으면 가까운 건물 반파 → 재료 30%% 정비 공사")

	# 런 흐름: 해 질 녘 사냥꾼 → 성을 지킨다 → 3웨이브 → 새벽
	run.territory.day = 9
	run.territory.secret.hunters_tonight = true
	_check(run.hunters_due(), "해 질 녘: 교단의 진격")
	run.territory.blood = 30
	run.start_hunters({"barrier": true, "donation": true})
	_check(run.territory.blood <= 10 and bool(run.hunters.prep.get("barrier", false)) and not run.hunters.prep.has("donation"), "결계 피 20 (식사 포함) · 금화 없으면 헌금 안 됨")
	var enc: EncounterData = run.hunters_encounter()
	_check(enc.enemies.size() == 2, "1웨이브: 자경단 2 (결계)")
	_check(run.hunters_battle_done(BattleLogic.Result.VICTORY) and run.hunters_battle_done(BattleLogic.Result.VICTORY) and not run.hunters_battle_done(BattleLogic.Result.VICTORY), "3웨이브까지")
	var lines: Array[String] = run.finish_hunters()
	_check(run.night_done and run.picks_left == 0 and bool(run.last_night.get("hunters", false)) and not lines.is_empty() and run.territory.suspicion == 40, "끝: 새벽으로 · 귀환 보상 없음 · 의심 40")
	_check(run.act_over == "", "3웨이브를 다 막으면 1막은 이어짐")
	# [사냥을 나간다] → 0웨이브 결과 = 「들킨 영주」 (C-119: 날짜로 오는 강제 판은 없음)
	run.territory.day = 28
	_check(not run.hunters_due(), "28일이어도 의심이 100이 아니면 교단은 안 옴")
	run.territory.secret.hunters_tonight = true
	_check(run.hunters_due(), "의심 100 다음 날 밤: 교단의 진격")
	run.skip_hunters()
	_check(not run.hunters_due(), "사냥을 나가면 해 질 녘 창은 안 뜸")
	var away := run.make_night_map()
	var count_before: int = run.territory.secret.hunters_count
	run.end_night_map(away)
	_check(run.territory.secret.hunters_count == count_before + 1 and run.act_over == "exposed" and run.is_finished() and Array(run.last_night.notes).any(func(l: String) -> bool: return l.contains("사냥꾼")), "귀환하면 0웨이브 결과 → 「들킨 영주」로 1막 끝")
	var copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(copy.awakening == 3 and copy.act_over == "exposed", "저장: 각성 · 1막 끝")
	# 승급 의식 (buildings.md 3장): 어른 영지민 20 · 피 40 · 판자 · 벽돌 30 · 경계 강적 → 2단계 (식사 5 · 피 상한 200)
	var g := _flat()
	g.blood = 100
	_check(g.stage_up_block_reason().contains("경계 강적 0 / 1") and g.stage_up_block_reason().contains("영지민"), "모자라면 이유: 영지민 · 경계 강적")
	while g.book.people.size() < 20:
		g.book.add_new(1, "rescued")
	g.strong_kills = 1
	g.logistics.remove("plank", g.logistics.stock("plank"))
	_check(g.stage_up_block_reason().contains("판자 0 / 30"), "재료 (판자 · 벽돌 30)도 있어야 (C-202)")
	g.gain("plank", 200)
	g.gain("brick", 200)
	_check(g.stage_up_block_reason() == "", "조건을 채우면 가능")
	var planks: int = g.amount_of("plank")
	g.stage_up()
	_check(g.amount_of("plank") == planks - 30 and g.research.level == 1, "승급: 판자 30을 냄 · 지하실 벽은 그대로 (연구 「지하실 증축」으로, C-331)")
	# 경계 강적은 밤 깃발에서 (C-202): 잿빛 송곳니는 안 셈
	run.field_flags = {"slain:w_t5": true}
	run.count_strong_kills()
	_check(run.territory.strong_kills == 0 and run.territory.gate_kills == 0, "서장 잿빛 송곳니는 경계 강적으로 안 셈")
	run.field_flags = {"slain:w_t5": true, "slain:e_t5": true, "slain:e_t17": true, "gate:east": true}
	run.territory.stage = 2
	run.territory.research.level = 1
	var again := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(again.territory.strong_kills == 1 and again.territory.gate_kills == 1 and again.territory.research.level == 1, "저장을 열면 깃발에서 다시 셈 · 벽은 연구해야")
	_check(g.stage == 2 and g.blood == 60 and g.blood_cap() == 200 and g.lord_meal() == 5, "2단계: 피 −40 (C-307) · 피 상한 200 · 영주 식사 5")
	_check(g.stage_up_block_reason().contains("문지기 0 / 1") and g.stage_up_block_reason().contains("강철"), "3단계엔 문지기 · 강철")


func _hut(t: TerritoryLogic, id: String, pos: Vector2i, who: Array = []) -> Dictionary:
	t.buildings.append({"uid": t.next_uid, "id": id, "pos": pos, "days_left": 0, "assigned": "", "level": 1, "upgrading": false,
		"build_min": 0.0, "work_min": 0.0, "need": {}, "cost": {}})
	t.next_uid += 1
	t.logistics.dirty = true
	var b: Dictionary = t.buildings[-1]
	for p: Dictionary in who:
		t.book.seat(p, int(b.uid))
	return b


## near에서 가장 가까운, 이 건물을 놓을 빈 땅 (비용 · 도로는 안 봄)


func _spot_near(t: TerritoryLogic, id: String, near: Vector2i) -> Vector2i:
	var size: Vector2i = TerritoryLogic.building_data(id).size
	var best := Vector2i(-1, -1)
	var best_d: float = INF
	for y in t.map.rows.size() - size.y + 1:
		for x in t.map.rows[0].length() - size.x + 1:
			var ok: bool = true
			for dy in size.y:
				for dx in size.x:
					if t.ground(Vector2i(x + dx, y + dy)) != ".":
						ok = false
			var d: float = Vector2(x, y).distance_to(near)
			if ok and d < best_d:
				best_d = d
				best = Vector2i(x, y)
	return best


## 낮을 h시간 돌림 (영지민이 걷고 캐고 나름)


func _test_supervise() -> void:
	var t := _flat()
	_rich(t)
	t.food = 999
	var info := func() -> Dictionary: return {"fatigue": 0, "level": 1}
	t.companions = {"hunter": info.call(), "alchemist": info.call(), "wolf_child": info.call(), "cook": info.call()}
	var lodge: Dictionary = _hut(t, "hunting_lodge", Vector2i(0, 0))
	t.hunters = [{"id": "h", "star": 1, "doing": "lodge", "post": lodge.uid}] as Array[Dictionary]
	_check(t.assign("hunter", lodge.uid) and t.special(lodge, "hunter"), "리라 → 사냥막 감독: 맞는 건물 (특수 효과)")
	var rounds: PackedInt32Array = t.rules.inspect_wait
	t.rules.inspect_wait = [9999, 9999]  # 순시 (C-290) 시각은 무작위라 끄고 잼
	t.work_until(t.minute + 40)
	t.rules.inspect_wait = rounds
	var walker: Dictionary = t.logistics.agents.get("c:hunter", {})
	_check(not walker.is_empty() and walker.cell == t.logistics.door(lodge.uid), "관리인는 성에서 그 건물 문 앞으로 걸어감")
	t.work_until(t.minute + 300)
	var meat: int = int(t._got.get("b:%d:day:meat" % lodge.uid, 0))
	_check(meat >= 2 and meat % 2 == 0, "리라 감독: 사냥막 고기 ×2 (만든 고기 %d)" % meat)
	var yard: Dictionary = _hut(t, "lumber_yard", Vector2i(12, 0), [t.book.people[1]])
	_check(t.assign("wolf_child", yard.uid) and t.special(yard, "wolf_child"), "루 → 벌목장 감독: 맞는 건물 (C-059 7장)")
	t.work_until(t.minute + 300)
	var wood: int = int(t._got.get("b:%d:day:wood" % yard.uid, 0))
	_check(wood >= 2 and wood % 2 == 0, "루 감독: 벌목장 나무 ×2 (만든 나무 %d)" % wood)
	var run := _field_run()
	run.territory.companions["hunter"] = info.call()
	var lodge2: Dictionary = _hut(run.territory, "hunting_lodge", _spot_near(run.territory, "hunting_lodge", Vector2i(0, 0)))
	run.territory.assign("hunter", lodge2.uid)
	_check(run.make_night_map().extra_battle_pins == 1, "리라 감독: 다음 밤 사냥 핀 +1")
	# 피로 80↑: 하루가 끝나면 감독을 그만둠
	t.companions.hunter.fatigue = 75
	var report: Array[String] = t.advance_day()
	_check(t.assigned_building("hunter").is_empty() and report.any(func(l: String) -> bool: return l.contains("감독을 그만두고")), "피로 80↑ → 감독 해제 · 보고 한 줄")


func _test_walled_start() -> void:
	var map: TerritoryMapData = load("res://data/territory/home_ruins.tres")
	var t := _open(TerritoryLogic.new(map, load("res://data/territory/rules.tres")))
	var home: Rect2i = map.castle_rect()
	var mid := Vector2(map.size()) / 2.0
	_check(Vector2(home.get_center()).distance_to(mid) <= 2.0, "영주 집이 지도 한가운데 (%s, 지도 %s)" % [home, map.size()])
	_check(not t.buildings.any(func(x: Dictionary) -> bool: return x.id == "storehouse"), "시작 창고 없음 (C-063)")
	for id: String in ["carpenter"]:
		var b: Dictionary = {}
		for x in t.buildings:
			if x.id == id:
				b = x
		var rect := Rect2i(b.pos, TerritoryLogic.building_data(id).size)
		var gap: int = maxi(rect.position.x - home.end.x, home.position.x - rect.end.x)
		_check(not b.is_empty() and gap >= 3, "%s가 영주 집과 %d칸 떨어짐 (3칸 이상)" % [id, gap])


## C-063: 새 게임 06:00 = 건축소 칸에 첫 건축공 토빈 한 명 (노숙 · 포만 70 · 건축 ★2), 1일 면접 떠돌이 3명 → 4명
func _test_start_builder() -> void:
	var rules: TerritoryRules = (load("res://data/territory/rules.tres") as TerritoryRules).duplicate()
	rules.start_builder = true
	var t := _open(TerritoryLogic.new(load("res://data/territory/home_ruins.tres"), rules))
	var shop: Dictionary = t.buildings.filter(func(b: Dictionary) -> bool: return b.id == "carpenter").front()
	_check(t.buildings.size() == 1 and t.logistics.capacity("wood") == 40 and t.logistics.capacity("stone") == 40, "건물은 건축소 하나 (영주 집은 지도) · 상한 = 영주 집 기본 40")
	_check(t.residents == 1, "06:00 영지민 1명 (%d)" % t.residents)
	var p: Dictionary = t.book.people[0]
	_check(p.name == "토빈" and p.gender == "m" and int(p.skills.get("build", 0)) == 2 and p.skills.size() == 1, "토빈 · 남 · 건축 ★2 하나 (%s %s)" % [p.name, p.skills])
	_check(int(p.get("work_pref", 0)) == 0 and t.book.sent_to(shop.uid).is_empty() and int(p.stand) == int(shop.uid), "06:00 토빈은 건축소 앞에 서 있음 (칸은 빔, C-076)")
	_check(t.life.person_cell(p) == Vector2(t.logistics.door(int(shop.uid))), "서 있는 자리 = 건축소 문 앞")
	_check(int(p.home) == 0 and int(p.satiety) == 70 and int(p.fatigue) == 0 and int(p.blood_vol) == 85 and p.taste == "thin" and String(p.get("quote", "")) != "",
		"노숙 · 포만 70 · 피로 0 · 혈액량 85 · 묽은 피 · 한마디")
	_check(t.book.seat(p, int(shop.uid)) and t.builders() == 1, "건축소 칸에 앉히면 건축공 1명")
	# C-076: 1일 떠돌이는 아침엔 안 옴 → [안내 받기] 벌목장 놓기 · [혼자 하기] 첫 완공 또는 10:00
	_check(t.gate.open_today().is_empty() and t.gate.wanderers_waiting and not t.gate.pending(), "06:00 갈림길은 비어 있음 (떠돌이는 아직)")
	t.guide_on = true
	t.minute = 300
	_check(not t.wanderers_ready(), "[안내 받기]: 10:00이 지나도 벌목장 전엔 안 옴")
	t.minute = 0
	var free: Vector2i = Vector2i.ZERO
	for y in t.map.size().y:
		for x in t.map.size().x:
			if free == Vector2i.ZERO and t.place_block_reason("lumber_yard", Vector2i(x, y)) == "":
				free = Vector2i(x, y)
	_check(t.place("lumber_yard", free), "시작 자원으로 벌목장 놓기 (%s)" % free)
	_check(t.wanderers_ready(), "[안내 받기]: 벌목장을 놓는 순간 (완공 전) 떠돌이가 올 때")
	t.guide_on = false
	_check(not t.wanderers_ready(), "[혼자 하기]: 놓기만 해선 안 옴 (첫 완공 또는 10:00)")
	t.minute = t.rules.wanderers_minute
	_check(t.wanderers_ready(), "[혼자 하기]: 10:00이면 옴")
	t.minute = 0
	for b in t.buildings:
		if b.id == "lumber_yard":
			b.days_left = 0
	_check(t.wanderers_ready(), "[혼자 하기]: 첫 건물 완공이면 10:00 전에도 옴")
	t.rules.late_applicant = true
	t.first_days = true
	t.minute = t.rules.late_applicant_minute
	var dummy: Array[String] = []
	t._first_day_scenes(dummy)
	_check(not t.late_done, "14:00 늦은 지원자: 첫 면접 전이면 기다림")
	_check(t.gate.arrive_wanderers() and not t.gate.arrive_wanderers(), "떠돌이 도착은 한 번만")
	var cards: Array[Dictionary] = t.gate.open_today()
	var names: Array = cards.map(func(a: Dictionary) -> String: return String(a.person.name))
	_check(names == ["한스", "그레타", "엘시"] and t.gate.first_interview_pending(), "1일 면접 떠돌이 3명은 그대로 (토빈은 면접에 안 나옴) (%s)" % [names])
	var copy0 := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(not copy0.gate.wanderers_waiting and copy0.gate.applicants.size() == 3, "저장 · 불러오기: 와 있는 떠돌이 그대로")
	t.gate.accept_wanderers()
	_check(t.residents == 4 and not t.gate.first_interview_pending(), "면접 뒤 영지민 4명 (%d)" % t.residents)
	t._first_day_scenes(dummy)
	_check(t.late_done and t.gate.applicants.size() == 1, "첫 면접 뒤 → 늦은 지원자 (C-076)")
	t.rules.late_applicant = false
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.book.people.any(func(q: Dictionary) -> bool: return q.name == "토빈" and String(q.get("quote", "")) != ""), "저장 · 불러오기 뒤에도 토빈 · 한마디")


func _test_pick_list() -> void:
	var t := _flat()
	var book: ResidentBook = t.book
	var yard := _built(t, "lumber_yard", Vector2i(0, 0))
	var mill := _built(t, "lumber_yard", Vector2i(8, 0))
	book.people.clear()  # 이 테스트의 네 사람만
	var a: Dictionary = book.add(book.make("migrant", "human", {"name": "가", "skills": {"wood": 1}}))
	var b: Dictionary = book.add(book.make("migrant", "human", {"name": "나", "skills": {"wood": 3}}))
	var c: Dictionary = book.add(book.make("migrant", "human", {"name": "다", "skills": {"wood": 5}}))
	var d: Dictionary = book.add(book.make("migrant", "human", {"name": "라", "skills": {}}))
	for p in [a, b, c, d]:
		p.fatigue = 0
	for p in [a, b, c, d]:
		book.seat(p, 0)  # 건축 칸에 저절로 간 사람도 빼서 모두 노는 사람으로
	_check(book.seat(c, mill.uid), "다 = 다른 벌목장에서 일함")
	var list: Array[Dictionary] = book.pick_list(yard)
	var names: Array = list.map(func(p: Dictionary) -> String: return p.name)
	_check(names == ["나", "가", "라", "다"], "능률순: 노는 사람 먼저 (벌목 ★3 → ★1 → 없음), 일하는 사람은 아래 (%s)" % [names])
	b.fatigue = 50  # 지침 (−10%): ★3 ×2 × 0.9 = 1.8 > ★1
	a.fatigue = 10
	names = book.pick_list(yard, "fatigue").map(func(p: Dictionary) -> String: return p.name)
	_check(names == ["라", "가", "나", "다"] or names == ["가", "라", "나", "다"], "피로 낮은 순 (묶음 안에서, %s)" % [names])
	names = book.pick_list(yard, "name").map(func(p: Dictionary) -> String: return p.name)
	_check(names == ["가", "나", "라", "다"], "이름순 (%s)" % [names])
	_check(book.seat_from_list(c, yard) and int(c.work_pref) == yard.uid and book.sent_to(mill.uid).is_empty(), "다른 칸에서 일하던 사람을 고르면 옮겨 오고, 그 칸은 빔")
	_check(not book.pick_list(yard).has(c), "이미 이 칸에 앉은 사람은 목록에서 빠짐")
	d.fatigue = 85
	_check(book.pick_block_reason(d) != "" and not book.seat_from_list(d, yard) and int(d.get("work_pref", 0)) == 0, "피로 85: 못 고름 (%s)" % book.pick_block_reason(d))
	_check(book.seat_from_list(b, yard) and book.free_seats(yard) == 0 and not book.seat_from_list(a, yard), "칸이 다 차면 더 못 앉힘")
	# 앉은 사람 바꾸기 (C-282)
	var full: int = book.sent_to(yard.uid).size()
	_check(book.swap_seat(b, a, yard) and int(a.work_pref) == yard.uid and int(b.work_pref) == 0 and book.job_text(b) != "" and book.sent_to(yard.uid).size() == full and int(b.get("self_off_day", -1)) == t.day, "꽉 찬 칸에서 바꾸기: 새 사람이 앉고 옛 사람은 노는 영지민 · 앉은 수 그대로")
	_check(book.seat(b, mill.uid) and book.swap_seat(a, b, yard) and int(b.work_pref) == yard.uid and book.sent_to(mill.uid).is_empty() and book.sent_to(yard.uid).size() == full, "다른 건물 사람을 고르면 그쪽 칸이 빔")
	_check(not book.swap_seat(b, d, yard) and int(b.work_pref) == yard.uid and int(d.get("work_pref", 0)) == 0, "피로로 못 고르는 사람이면 둘 다 그대로")
	_check(not book.swap_seat(b, c, yard) and not book.swap_seat(a, d, yard) and book.sent_to(yard.uid).size() == full, "이미 이 칸에 있는 사람 · 이 칸에 없는 사람은 못 바꿈")
	a.down = true
	_check(not book.swap_seat(b, a, yard) and int(b.work_pref) == yard.uid, "쓰러진 사람으로는 못 바꿈")
	a.down = false
	# 감독 목록: 맞는 건물(루 = 벌목장) 먼저 → 피로 낮은 순
	t.companions["blacksmith"] = {"fatigue": 0, "loyalty": 50}
	t.companions["wolf_child"] = {"fatigue": 40, "loyalty": 50}
	t.companions["cook"] = {"fatigue": 90, "loyalty": 50}
	var ids: Array[String] = t.supervise_list(yard)
	_check(ids == ["wolf_child", "blacksmith", "cook"], "감독 능률순: 맞는 동료(루) → 피로 낮은 순 (%s)" % [ids])
	_check(t.assign_block_reason("cook", yard.uid) != "", "피로 90 동료는 못 고름")
	t.assign("blacksmith", mill.uid)
	_check(t.supervising("blacksmith").uid == mill.uid and t.assign_block_reason("blacksmith", yard.uid) == "", "다른 건물을 감독 중이어도 고를 수 있음")
	_check(t.assign("blacksmith", yard.uid) and String(yard.assigned) == "blacksmith" and String(mill.assigned) == "", "한 동료 = 한 건물: 옮기면 원래 건물 감독 칸이 빔 (C-074)")
	t.pick_sort = "fatigue"
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.pick_sort == "fatigue", "저장: 마지막 정렬 기억")


func _test_edible() -> void:
	var t := _flat()
	var book: ResidentBook = t.book
	var hut := _built(t, "forager_hut", Vector2i(0, 0))
	_real_cellar(t)  # 과일 상한 (영주 집 기본, _built 뒤에)
	book.people.clear()  # _built가 채운 50명은 빼고 (먹어 버리지 않게)
	var p: Dictionary = book.add(book.make("migrant", "human", {"name": "과일꾼", "skills": {}}))
	p.fatigue = 0
	p.satiety = 100  # 이 사이에 먹지 않게
	_check(book.seat(p, hut.uid), "채집꾼 오두막에 1명")
	t.kitchen.dishes[0] = {"bread": 5}  # 영주 집 세바스의 빵 5인분
	t.logistics.stock_of["fruit"] = 0
	var food_before: int = t.food
	var edible_before: int = t.edible()
	t.work_until(t.minute + 90)  # 걸어가서 60분마다 과일 1 (C-196)
	_check(t.edible() > edible_before and t.edible() - edible_before <= 2 and t.food == food_before, "과일을 따면 식량(먹을 것)이 늘어남 · 음식 인분은 그대로 (%d → %d, 인분 %d → %d)" % [edible_before, t.edible(), food_before, t.food])
	_check(t.edible() == t.kitchen.total() + t.logistics.stock("fruit"), "식량 = 음식 인분 + 과일")
	# 과일만 있고 요리 0: 숫자 > 0, 영지민 수보다 넉넉하면 노랑 아님 (노랑과 같은 기준)
	for uid: int in t.kitchen.dishes.keys():
		t.kitchen.dishes[uid] = {}
	t.logistics.stock_of["fruit"] = 20
	_check(t.edible() == 20 and not t.food_short(), "과일 20 · 요리 0 · 영지민 1: 식량 20, 노랑 아님 (영지민 %d)" % book.people.size())
	t.logistics.stock_of["fruit"] = 0
	_check(t.edible() == 0 and t.food_short(), "다 비면 0 · 노랑")
	var cap: int = t.logistics.capacity("fruit")
	t.logistics.stock_of["fruit"] = cap
	p.satiety = 100
	t.work_until(t.minute + 41)
	_check(t.logistics.stock("fruit") == cap, "과일이 상한이면 오두막은 쉼 (%d / %d)" % [t.logistics.stock("fruit"), cap])


## C-079: 묶음 합계 (나무류 = 나무 + 판자 …) · 한 번도 생긴 적 없는 자원은 숨김 · 오늘 들어온 / 나간 양 (06:00에 0) · 저장
func _test_resource_bar_groups() -> void:
	var t := _flat()
	var lg: Logistics = t.logistics
	_check(Logistics.BAR_GROUPS == ["blood", "gold", "wood", "stone", "metal", "food", "magic"], "묶음 칸 7개 순서 (C-112 마법)")
	_check(lg.group_of("plank") == "wood" and lg.group_of("brick") == "stone" and lg.group_of("ore") == "metal" and lg.group_of("grain") == "food" and lg.group_of("fruit") == "food", "판자 → 나무류 · 벽돌 → 돌류 · 철광석 → 금속류 · 곡식 · 과일 → 식량")
	lg.stock_of.clear()
	lg.seen.clear()
	lg.add("wood", 22)
	lg.add("plank", 5)
	lg.add("stone", 3)
	_check(lg.group_total("wood") == 27 and lg.group_total("stone") == 3, "묶음 합계: 나무류 27 · 돌류 3 (%d · %d)" % [lg.group_total("wood"), lg.group_total("stone")])
	_check(lg.group_total("blood") == t.blood and lg.group_total("gold") == t.gold and lg.group_total("food") == t.edible(), "피 · 금화 · 식량 칸은 그대로")
	_check(lg.group_rows("stone") == ["stone"], "벽돌은 한 번도 없어서 숨김 (%s)" % [lg.group_rows("stone")])
	_check(lg.group_empty("metal") and not lg.group_empty("wood"), "금속류는 전부 숨김 → 흐린 칸")
	lg.add("ore", 1)
	lg.remove("ore", 1)
	_check(lg.group_rows("metal") == ["ore"] and not lg.group_empty("metal"), "한 번 생겼던 철광석은 0이어도 줄이 남음")
	lg.start_day()
	lg.add("wood", 14)
	lg.remove("wood", 6)
	_check(lg.row_tip("wood") == "나무 30 / %d · 오늘 +14 · −6" % lg.capacity("wood"), "줄 툴팁 (%s)" % lg.row_tip("wood"))
	var d: Dictionary = lg.to_dict()
	var u := _flat()
	u.logistics.load_dict(JSON.parse_string(JSON.stringify(d)))
	_check(u.logistics.row_tip("wood") == lg.row_tip("wood") and u.logistics.seen.has("ore"), "저장 · 불러오기: 오늘 + / − · 생긴 적 있는 자원")
	lg.start_day()
	_check(lg.row_tip("wood").ends_with("오늘 +0 · −0"), "06:00이면 오늘 + / − 다시 0")
	_check(lg.producers("wood") == [] or lg.producers("wood").all(func(uid: int) -> bool: return t.by_uid(uid).id == "lumber_yard"), "나무를 만드는 건물 = 벌목장")


## C-081 · C-116: 재료가 모자라도 놓음 → 예비 현장. 놓을 때는 아무것도 안 묶고, 창고에 비용이 다 모인 순간 한꺼번에 차감.
## 놓은 순서 유지 (앞 현장이 기다리는 자원은 뒤가 못 씀, 다른 자원만 쓰는 뒤 현장은 먼저 됨) · 먼저 ▲ · 철거 · 금화 · 저장 · 옛 저장
func _test_blueprint() -> void:
	var t := _flat()
	t.food = 999
	t.rules.migrate_per_day = 0
	t.book.set_job(t.book.people[0], "build")
	var cost: Dictionary = t.build_cost("house")
	_check(int(cost.get("wood", 0)) == 10 and int(cost.get("stone", 0)) == 6, "오두막 = 나무 10 · 돌 6 (C-334, %s)" % [cost])
	t.wood = 0
	t.stone = 0
	t.gold = 0
	_check(t.place_block_reason("house", Vector2i(0, 0)) == "", "나무 0이어도 놓을 수 있음")
	_check(t.place("house", Vector2i(0, 0)), "놓음")
	var a: Dictionary = _house_site(t)
	_check(t.is_pending_site(a) and a.need == {"wood": 6, "stone": 2}, "예비 현장: 나무 6 · 돌 2 모자람 (%s)" % [a.get("need")])
	_check(t.build_queue().is_empty() and not t.waiting_carpenter(a), "건축공은 예비 현장을 건너뜀")
	t.work_until(t.minute + 30)
	_check(float(a.get("work_min", 0.0)) == 0.0, "30분 지나도 안 지어짐")
	# 둘째: 돌 · 금화만 필요하게 꾸밈 / 셋째: 오두막 그대로
	t.place("house", Vector2i(6, 0))
	var b: Dictionary = t.buildings[-1]
	b.cost = {"stone": 4, "gold": 3}
	b.need = {"stone": 4, "gold": 3}
	t.place("house", Vector2i(12, 0))
	var c: Dictionary = t.buildings[-1]
	c.cost = {"wood": 6, "stone": 2, "steel": 1}  # 셋째는 강철이 없어 계속 기다림
	c.need = c.cost.duplicate()
	_check(t.pending_sites().size() == 3 and t.pending_rank(c) == 3, "예비 현장 3개, 셋째 = 3번째")
	t.logistics.add("wood", 5)
	_check(t.wood == 5 and t.bound(a).is_empty() and t.bound_total("wood") == 0, "들어온 나무 5 → 창고에 그대로 (아무것도 안 묶임)")
	_check(t.blueprint_text(a) == "나무 5 / 6 · 돌 0 / 2", "머리 글자 = 창고 / 비용 (%s)" % t.blueprint_text(a))
	_check(t.pending_need_total("wood") == 12 and t.logistics.bound_line("wood") == "\n기다리는 현장에 필요 12", "툴팁 「기다리는 현장에 필요 12」 (%s)" % t.logistics.bound_line("wood"))
	t.logistics.add("stone", 10)
	_check(t.stone == 10 and t.is_pending_site(a), "돌 10: 첫째는 나무가 모자라 그대로 · 돌도 창고에 (%d)" % t.stone)
	_check(t.is_pending_site(b), "둘째 (돌 · 금화)는 첫째가 기다리는 돌을 먼저 못 씀")
	t.gold += 3
	_check(t.is_pending_site(b) and t.gold == 3, "금화가 다 있어도 돌은 첫째가 기다려 줄 섬")
	t.logistics.add("wood", 1)
	_check(not t.is_pending_site(a) and t.wood == 0 and t.stone == 4 and t.bound(a) == {"wood": 6, "stone": 2}, "나무 6이 된 순간 첫째 비용 한꺼번에 차감 (나무 %d · 돌 %d)" % [t.wood, t.stone])
	_check(not t.is_pending_site(b) and t.gold == 0, "첫째가 빠지면 둘째도 바로 (돌 4 · 금화 3 차감)")
	# 다른 자원만 쓰는 뒤 현장은 먼저 됨
	t.place("house", Vector2i(18, 0))
	var d: Dictionary = t.buildings[-1]
	d.cost = {"gold": 2}
	d.need = {"gold": 2}
	t.gold += 2
	_check(not t.is_pending_site(d) and t.is_pending_site(c) and t.gold == 0, "금화만 쓰는 뒤 현장은 앞(나무 · 돌 기다림)보다 먼저")
	t.stone = 0
	t.logistics.add("wood", 6)
	t.place("house", Vector2i(24, 0))
	var e: Dictionary = _house_site(t)
	_check(t.is_pending_site(e) and t.wood == 6, "처음부터 나무가 있어도 앞에 나무를 기다리는 현장이 있으면 줄을 섬")
	t.blueprint_first(int(e.uid))
	_check(t.pending_rank(e) == 1 and t.is_pending_site(e), "먼저 ▲ → 1번째 (돌이 없어 아직)")
	t.logistics.add("stone", 2)
	_check(not t.is_pending_site(e) and t.is_pending_site(c) and t.wood == 0, "먼저 ▲ 한 현장부터 차감")
	# 철거: 예비 현장은 낸 것이 없음 → 돌려받는 것 없음
	_check(t.wood == 0 and t.stone == 0, "창고 나무 0 · 돌 0 (%d · %d)" % [t.wood, t.stone])
	t.place("house", Vector2i(0, 8))
	var f: Dictionary = _house_site(t)
	_check(t.demolish_refund(c).is_empty(), "예비 현장 철거 = 돌려받는 것 없음")
	t.demolish(int(c.uid))
	_check(t.is_pending_site(f) and t.wood == 0 and t.stone == 0 and t.pending_rank(f) == 1, "앞 현장을 철거해도 비용이 덜 모인 현장은 그대로")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	var u: TerritoryLogic = TerritoryLogic.from_dict(t.map, t.rules, saved)
	var uf: Dictionary = u.by_uid(int(f.uid))
	_check(u.is_pending_site(uf) and uf.need == f.need and int(uf.order) == int(f.order) and u.wood == 0, "저장 · 불러오기: 모자란 것 · 순서 · 창고 (%s)" % [uf.get("need")])
	# 옛 저장 (C-081): 이미 묶인 몫은 그대로, 남은 것만 새 규칙
	saved.buildings[-1]["need"] = {"wood": 2, "stone": 2}
	var old: TerritoryLogic = TerritoryLogic.from_dict(t.map, t.rules, saved)
	var of: Dictionary = old.by_uid(int(f.uid))
	_check(int(old.bound(of).get("wood", 0)) == 4 and old.is_pending_site(of) and old.wood == 0, "옛 저장: 나무 4는 묶인 채 · 나머지는 창고에서 기다림")
	old.logistics.add("stone", 2)
	_check(old.is_pending_site(of), "옛 저장: 돌만 와서는 아직")
	old.logistics.add("wood", 3)
	_check(not old.is_pending_site(of) and old.wood == 1 and old.stone == 0, "옛 저장: 남은 나무 2 · 돌 2가 모이면 그만큼만 차감 (나무 %d · 돌 %d)" % [old.wood, old.stone])
	t.logistics.add("wood", 999)
	t.logistics.add("stone", 999)
	_check(t.pending_sites().is_empty(), "다 모이면 예비 현장 없음")
	for i in 900:
		t.work_until(t.minute + 1)
		if t.under_construction() == 0:
			break
	_check(t.under_construction() == 0, "건축공이 현장을 다 지음")
	t.place("house", Vector2i(8, 8))
	_check(not t.is_pending_site(t.buildings[-1]), "비용이 다 있으면 바로 보통 현장")
	_check(t.over_capacity({"wood": t.logistics.capacity("wood") + 1}).size() == 1 and t.over_capacity(cost).is_empty(), "비용 > 창고 상한이면 경고 목록")


## 방금 놓은 오두막 현장의 비용을 나무 6 · 돌 2로 맞춤 (판자는 _flat 창고에 많아 테스트를 흐림). 모자란 것 = 비용 − 이미 낸 것 없음
func _house_site(t: TerritoryLogic) -> Dictionary:
	var b: Dictionary = t.buildings[-1]
	if t.is_pending_site(b):
		b.cost = {"wood": 6, "stone": 2}
		b.need = {"wood": 6, "stone": 2}
	return b


## C-083: 흙길 무료 · 나무길 칸마다 나무 1 · 돌길 칸마다 돌 1, 바꿔 깔면 전 종류 돌려받음 · 지우면 돌려받음 · 모자라면 앞에서부터 · 속도 같음 · 저장
func _test_road_kinds() -> void:
	var t := _flat()
	t.roads.clear()
	t.wood = 10
	t.stone = 3
	var line: Array[Vector2i] = TerritoryLogic.road_line(Vector2i(0, 5), Vector2i(4, 5))
	var r: Dictionary = t.lay_roads(line, "wood")
	_check(int(r.added) == 5 and t.wood == 5 and t.road_kind(Vector2i(2, 5)) == "wood", "나무길 5칸 → 나무 −5 (%d)" % t.wood)
	r = t.lay_roads(line, "stone")
	_check(int(r.changed) == 3 and r.short == "stone" and t.stone == 0 and t.wood == 8, "돌길로 바꿔 깔기: 돌 3뿐 → 앞 3칸만, 나무 +3 (나무 %d · 돌 %d)" % [t.wood, t.stone])
	_check(t.road_kind(Vector2i(0, 5)) == "stone" and t.road_kind(Vector2i(3, 5)) == "wood", "앞에서부터 바뀜, 뒤 2칸은 나무길 그대로")
	_check(t.remove_road(Vector2i(4, 5)) and t.wood == 9, "나무길 한 칸 지우기 → 나무 +1")
	t.lay_roads(TerritoryLogic.road_line(Vector2i(0, 7), Vector2i(3, 7)), "dirt")
	_check(t.road_kind(Vector2i(1, 7)) == "dirt" and t.wood == 9 and t.stone == 0, "흙길은 무료")
	var w0: Vector2i = Vector2i(1, 5)
	_check(t.is_road(w0) and t.road_speed() == t.rules.road_speed, "어느 종류든 걷기 배율 같음 (×%.1f)" % t.road_speed())
	var saved: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	var u: TerritoryLogic = TerritoryLogic.from_dict(t.map, t.rules, saved)
	_check(u.road_kind(Vector2i(0, 5)) == "stone" and u.road_kind(Vector2i(3, 5)) == "wood" and u.road_kind(Vector2i(1, 7)) == "dirt", "저장 · 불러오기: 종류 그대로")
	var stone_line: Array[Vector2i] = TerritoryLogic.road_line(Vector2i(0, 5), Vector2i(2, 5))
	r = t.lay_roads(stone_line, "stone")
	_check(int(r.removed) == 3 and t.stone == 3, "다 깔린 돌길 줄을 다시 끌면 지움 → 돌 +3")


func _test_hunters() -> void:
	var run := _field_run()
	var t: TerritoryLogic = run.territory
	t.buildings = t.buildings.filter(func(b: Dictionary) -> bool: return b.id != "hospital" and b.id != "herb_hut")
	var a: String = run.add_hunter(1)
	var b: String = run.add_hunter(5, "archer")
	_check(run.tonight_party_ids() == ["lord"], "길드가 없으면 영주 혼자")
	var guild := _hut(t, "hunters_guild", Vector2i(0, 0))
	_check(run.tonight_party_ids() == ["lord", a, b], "길드 1레벨 → 동료 2명 (C-168, %s)" % [run.tonight_party_ids()])
	guild.level = 2
	_check(run.tonight_party_ids() == ["lord", a, b] and run.party_capacity() == 3, "길드 2레벨 → 3칸 (동료 2명뿐)")
	_check(Units.of(b).max_hp >= roundi((load("res://data/units/hunter.tres") as UnitData).max_hp * 1.25) and Units.of(b).display_name == run.hunter(b).name, "★5 궁수: 궁수 틀 × 1.25 · 이름")
	_check(Array(run.hunter(b).traits).size() == 3 and Array(run.hunter(a).traits).size() == 1, "특성 수: ★5 = 3개 · ★1 = 1개")
	guild.level = 1
	_check(run.hunter_cap() == 3 and run.hunter_slots() == 2 and run.hunter_room(), "길드 1레벨: 둘 수 있는 모험가 3 · 밤에 2 (C-195)")
	guild.level = 3
	_check(run.hunter_cap() == 6 and run.hunter_slots() == 4 and TerritoryLogic.building_data("hunters_guild").max_level == 3 and TerritoryLogic.building_data("hunters_guild").display_name == "길드", "길드 3레벨: 둘 수 있는 모험가 6 · 밤에 4 (영주 포함 5)")
	guild.level = 2
	var beast: String = run.add_hunter(2, "beast")
	var healer: String = run.add_hunter(2, "healer")
	_check(Units.template_of(beast) == "wolf_child" and Units.of(beast).max_hp == roundi(110 * 0.9) and is_equal_approx(Units.of(beast).beat, 1.6) and Units.template_of(healer) == "alchemist" and Units.of(healer).attack == roundi(9 * 0.9)
		and Units.of(healer).skills.size() >= 1 and (load("res://data/units/alchemist.tres") as UnitData).levelup_skills.size() == 6, "C-121: 수인 (HP 110 · 박자 1.6) · 힐러 (공격 9) 직업 틀 · 레벨업 스킬 6")
	run.hunter(beast).traits = ["h_vampiric", "h_undying"]
	run._refresh_hunter_units()
	_check(Units.of(beast).gear_options.has("h_vampiric") and Units.of(beast).gear_options.has("h_undying"), "동료 특성이 전투 유닛에 실림")
	run.hunter(healer).traits = ["h_glutton"]
	t.food = 0
	var meal_notes: Array = []
	run.fatigue[healer] = 0
	run._glutton_meal(meal_notes)
	_check(int(run.fatigue[healer]) == t.rules.hunter_glutton_fatigue and meal_notes.size() == 1, "먹보: 먹을 게 없으면 피로 +10")
	t.food = 5
	var food_before: int = t.food
	run._glutton_meal(meal_notes)
	_check(t.food == food_before - 1 and meal_notes.size() == 1, "먹보: 하루 음식 1인분을 더 먹음")
	run.dismiss_hunter(beast)
	run.dismiss_hunter(healer)
	for id: String in t.rules.hunter_traits:
		_check(not String(t.rules.hunter_traits[id].text).contains("아직"), "특성 %s: 효과 있음" % String(t.rules.hunter_traits[id].name))
	run.hunter(a).traits = []
	_check(run.injury_length(a) == 4, "병원 · 치료소가 없으면 부상 4일")
	_hut(t, "herb_hut", Vector2i(16, 0))
	_check(run.injury_length(a) == 2, "치료소 2일")
	_hut(t, "hospital", Vector2i(24, 0))
	_check(run.injury_length(a) == 1, "병원 1일")
	run.injury_days[a] = 1
	run._carry_injuries()
	_check(run.tonight_party_ids() == ["lord", b], "다친 모험가는 출정 못 함")
	var report: Array[String] = []
	run._hunter_daytime(report)
	_check(not run.injury_days.has(a) and not run.injured.has(a) and report.any(func(l: String) -> bool: return l.contains("부상이 나았습니다")), "하루 지나면 나음")
	_hut(t, "training_yard", Vector2i(32, 0))
	run.hunter(b).duty = "train"
	run.fatigue[b] = 0
	run.levels["lord"] = 3
	run.night_exp = 100
	run._hunter_daytime(report)
	_check(int(run.exp.get(b, 0)) == 60 and int(run.fatigue[b]) == 15, "대련장 (C-122): 지난밤 파티가 받은 경험 100의 60% · 피로 +15")
	run.night_exp = 0
	run.fatigue[b] = 0
	run._hunter_daytime(report)
	_check(int(run.exp.get(b, 0)) == 60 and int(run.fatigue[b]) == 15, "아무도 안 나간 밤 뒤엔 경험 0 (피로는 그대로 +15)")
	run.night_exp = 1000
	run._hunter_daytime(report)
	_check(int(run.levels[b]) == 2 and int(run.exp.get(b, 0)) == 0 and report.any(func(l: String) -> bool: return l.contains("대련으로 레벨 2")), "영주 레벨 −1 (2레벨)에서 멈춤")
	run._hunter_daytime(report)
	_check(int(run.levels[b]) == 2 and int(run.exp.get(b, 0)) == 0, "상한에 닿으면 더 안 오름")
	run.night_exp = 0
	run.levels["lord"] = 1
	run.fatigue[a] = 70
	run._hunter_daytime(report)
	_check(int(run.fatigue[a]) == 40, "집이 없으면 쉬어도 영주 집 바닥 −30 (C-195)")
	_test_hunter_days(run, a, b)
	var copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(copy.hunter_list.size() == 2 and copy.hunter(b).job == "archer" and int(copy.hunter(b).star) == 5 and Units.exists(b), "모험가 저장 · 불러오기")


## 모험가의 낮 일 · 집 (C-195)
func _test_hunter_days(run: RunState, a: String, b: String) -> void:
	var t: TerritoryLogic = run.territory
	var report: Array[String] = []
	run.hunter(a).duty = "rest"
	run.hunter(b).duty = "rest"
	var small := _hut(t, "hovel", Vector2i(0, 12))
	var good := _hut(t, "big_house", Vector2i(8, 12))
	for p in t.book.people:  # 영지민은 모두 집이 있음
		p.home = int(small.uid) if p == t.book.people[0] else 0
		p.home_pref = -1 if p != t.book.people[0] else 0
		p.out_day = t.day
	run.sync_companions_to_territory()
	_check(int(run.hunter(a).home) == int(good.uid) and t.book.living_in(int(good.uid)) == 2 and run.hunter_rest(a) == -90, "모험가는 남은 자리 중 가장 좋은 집에 · 대저택에서 쉬면 −90")
	_check(t.book.home_options({"home": 0}).has(int(good.uid)) and t.free_adult_beds() == t.housing() - 3, "모험가도 집 자리를 차지함")
	_check(run.set_duty(a, "lodge") == "사냥막이 없음" and run.duty_of(a) == "rest", "사냥막이 없으면 사냥막 일을 못 고름")
	var lodge := _hut(t, "hunting_lodge", Vector2i(16, 12))
	_check(TerritoryLogic.building_data("hunting_lodge").slot_kind() == "" and not t.book.seat(t.book.people[0], int(lodge.uid)), "영지민은 사냥막에 못 앉음")
	_check(run.set_duty(a, "lodge") == "" and t.lodge_crew(int(lodge.uid)).size() == 1 and run.set_duty(b, "lodge").contains("자리가 찼음"), "사냥막 1레벨 = 모험가 1명")
	var meat: int = t.logistics.stock("meat")
	for i in 100:
		t.logistics.tick()
	_check(t.logistics.stock("meat") > meat, "사냥막 일: 고기를 잡음 (%d → %d)" % [meat, t.logistics.stock("meat")])
	run.fatigue[a] = 65
	_check(run.evening_fatigue(a) == 85 and run.too_tired(a), "낮에 일하면 저녁 피로 65 → 85, 오늘 밤 못 나감")
	run.set_duty(a, "guard")
	_check(run.evening_fatigue(a) == 75 and not run.too_tired(a) and t.guard_count() == 1 and run.set_duty(b, "guard").contains("자리가 찼음"), "경비 +10 · 자리 = 갈림길 1")
	var tower := _hut(t, "watchtower", Vector2i(24, 12))
	_check(run.set_duty(b, "guard") == "" and t.guard_count() == 2, "망루가 있으면 경비 자리 +1")
	t.buildings.erase(tower)
	run.sync_duties()
	_check(run.duty_of(b) == "rest", "자리가 없어지면 쉬기")
	run.fatigue[a] = 20
	run.fatigue[b] = 0
	run._apply_duties()
	_check(int(run.fatigue[a]) == 30 and run.duty_block(b, "train") == "오늘 낮은 끝났음", "해 질 녘에 피로를 한 번 셈 · 그 뒤엔 못 바꿈")
	run._hunter_daytime(report)
	_check(int(run.fatigue[a]) == 30 and not run.duty_applied, "새벽에 두 번 셈하지 않음")
	# 다툼 말리기
	var p: Dictionary = t.book.people[0]
	var q: Dictionary = t.book.people[1]
	p.rivals = [q.id]
	for who in [p, q]:
		who.health = 100
		t.book.add_memory_text(who, "x", "x", -100, 3)
	t.rules.fight_chance = 1.0
	var said: Array[String] = []
	t.book.end_of_day(said)
	_check(said.any(func(l: String) -> bool: return l.contains("경비가 말렸습니다")) and int(p.health) == 100, "경비가 있으면 다툼을 말림")
	run.hunter(a).duty = "rest"
	run.hunter(b).duty = "rest"
	# 옛 저장: 사냥꾼 숙소 → 오두막 · 사냥 솜씨 → 농사
	var old := _hut(t, "house", Vector2i(24, 20))
	old.level = 2
	var d: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	d.erase("c195")
	d.buildings[-1].id = "hunters_quarters"
	var who_d: Dictionary = (d.book.people if d.has("book") else d.people)[0]
	who_d.skills = {"hunt": 3}
	var moved := TerritoryLogic.from_dict(t.map, t.rules, d)
	_check(moved.by_uid(int(old.uid)).id == "house" and int(moved.by_uid(int(old.uid)).level) == 2 and int(moved.book.people[0].skills.get("farm", 0)) == 3 and not moved.book.people[0].skills.has("hunt"), "옛 저장: 사냥꾼 숙소 → 같은 레벨 오두막 · 사냥 ★3 → 농사 ★3")


## 손님 자리 (C-213): 자리만큼만 앉고, 차면 온 순서대로 기다렸다가 앉음. 레벨이 오르면 자리가 늘어남
func _test_guest_seats() -> void:
	var t := _flat()
	_rich(t)
	t.rules = t.rules.duplicate(true)  # 다른 테스트와 같이 쓰는 규칙은 그대로
	t.rules.migrate_per_day = 0
	t.rules.guest_seats["canteen"] = [2, 4, 6]
	while t.book.people.size() < 8:
		t.book.add(t.book.make("native"))
	var hall: Dictionary = _hut(t, "canteen", Vector2i(4, 28))
	var uid: int = int(hall.uid)
	t.kitchen.dishes.clear()
	t.kitchen.add_dish(uid, "porridge", 50)
	for p in t.book.people:
		t.book.unseat(p)
		p.fatigue = 0
		p.memories = []
		p.favorite = "canteen"
		p.satiety = 10
	_check(t.guest_seats_of(hall) == 2 and t.guest_seats("canteen", 3) == 6 and t.guest_seats("bakery", 1) == 0, "자리 수는 레벨별 · 표에 없는 건물은 제한 없음")
	var most: int = 0
	var line: int = 0
	var order: Array[int] = []
	var sat: Array[int] = []
	for i in 240:
		t.logistics.tick()
		most = maxi(most, t.logistics.guests_seated(uid))
		line = maxi(line, t.logistics.guests_waiting(uid))
		var here: Array = t.logistics.agents.values().filter(func(a: Dictionary) -> bool: return a.task.has("ticket"))
		here.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.task.ticket) < int(b.task.ticket))
		for a: Dictionary in here:
			if not order.has(int(a.task.ticket)):
				order.append(int(a.task.ticket))
			if a.task.stage == "eat" and not sat.has(int(a.task.ticket)):
				sat.append(int(a.task.ticket))
	_check(most == 2 and line >= 3, "2자리: 한 번에 2명까지만 앉고 나머지는 기다림 (앉음 %d · 줄 %d)" % [most, line])
	_check(sat == order, "온 순서대로 앉음 (%s)" % [sat])
	_check(t.kitchen.eaten >= 8 and t.book.people.all(func(p: Dictionary) -> bool: return int(p.satiety) > 10), "기다린 사람도 모두 먹음 (%d끼)" % t.kitchen.eaten)
	# 레벨이 오르면 동시에 더 앉음
	hall.level = 2
	for p in t.book.people:
		p.satiety = 10
	most = 0
	for i in 60:
		t.logistics.tick()
		most = maxi(most, t.logistics.guests_seated(uid))
	_check(most == 4, "2레벨 식당은 4명이 같이 앉음 (%d)" % most)
	# 기다리는 사이 음식이 떨어지면 줄이 풀림
	hall.level = 1
	for a: Dictionary in t.logistics.agents.values():
		t.logistics._clear_task(a)
	for p in t.book.people:
		p.satiety = 10
	for i in 60:
		t.logistics.tick()
		if t.logistics.guests_waiting(uid) > 0:
			break
	_check(t.logistics.guests_waiting(uid) > 0 and t.guest_text(hall).contains("기다림"), "줄 선 사람 수 표시 (%s)" % t.guest_text(hall))
	t.kitchen.dishes.clear()
	t.logistics.tick()
	_check(t.logistics.guests_waiting(uid) == 0, "음식이 떨어지면 줄이 풀림")
	# 지도에 없는 사람 (쉬는 근무)도 자리가 있어야 먹음
	t.logistics.agents.clear()
	t.kitchen.add_dish(uid, "porridge", 50)
	t.kitchen.eaten = 0
	for p in t.book.people:
		p.satiety = 10
	t.kitchen.feed_idle()
	_check(t.kitchen.eaten == 2 and t.logistics.guests_seated(uid) == 2, "feed_idle도 자리만큼만 (%d명)" % t.kitchen.eaten)
	# 식당이 둘이면 덜 붐비는 곳으로
	var hall2: Dictionary = _hut(t, "canteen", Vector2i(28, 28))
	t.kitchen.add_dish(int(hall2.uid), "porridge", 50)
	t.logistics._rebuild()
	var src: Dictionary = t.kitchen.best_source(t.logistics.door(uid), t.book.people[7])
	_check(int(src.uid) == int(hall2.uid), "앞 식당이 차 있으면 빈 식당으로")
	# 퇴근길: 치료소 1자리 · 선술집 4자리에 줄 서기
	var v := _flat()
	_rich(v)
	v.food = 999
	while v.book.people.size() < 14:
		v.book.add(v.book.make("native"))
	var clinic: Dictionary = _put_building(v, "herb_hut", Vector2i(2, 28))
	var bar: Dictionary = _put_building(v, "tavern", Vector2i(28, 28))
	for p in v.book.people:
		v.book.unseat(p)
		p.blood_vol = 100
		p.donated_today = false
		p.memories = []
	v.book.seat(v.book.people[0], int(clinic.uid))
	v.book.seat(v.book.people[1], int(bar.uid))
	_check(v.tavern_quota(bar) == 12 and v.clinic_quota(clinic) == 3, "선술집 1레벨 저녁 손님 = 4자리 × 3")
	v.logistics.start_visits(v.visit_plan())
	var top: Dictionary = {"clinic": 0, "bar": 0, "wait": 0}
	for i in 400:
		v.logistics.walk_tick()
		top.clinic = maxi(top.clinic, v.logistics.guests_seated(int(clinic.uid)))
		top.bar = maxi(top.bar, v.logistics.guests_seated(int(bar.uid)))
		top.wait = maxi(top.wait, v.logistics.guests_waiting(int(bar.uid)))
	_check(top.clinic == 1 and top.bar == 4 and top.wait >= 2, "치료소 1명 · 선술집 4명까지 앉고 줄 섬 (%s)" % [top])
	_check(not v.logistics.walking_home(), "다 들른 뒤 모두 집으로")
	var seat_of := func(id: String, lv: int) -> String:
		for r: Dictionary in v.level_rows({"id": id, "level": lv}, lv):
			if r.key == "seats":
				return "%s %s" % [r.name, r.value]
		return ""
	_check(seat_of.call("canteen", 2) == "식탁 자리 10" and seat_of.call("hospital", 3) == "병상 4", "건물 창 단계 줄에 자리 수 (C-255 level_rows)")


## 일 없는 영지민의 산책 (C-197)
func _test_stroll() -> void:
	var t := _flat()
	_rich(t)
	t.food = 999
	t.residents = 3
	var yard := _hut(t, "lumber_yard", Vector2i(8, 8))
	var p: Dictionary = t.book.people[0]
	for q in t.book.people:
		q.fatigue = 0
		t.book.unseat(q)
	var seen: Dictionary = {}
	for i in 240:
		t.logistics.tick()
		seen[t.logistics.agents["p:%d" % int(p.id)].cell] = true
	var a: Dictionary = t.logistics.agents["p:%d" % int(p.id)]
	_check(a.kind == "stroll" and seen.size() >= 10 and t.idle_people().has(p), "일 없는 영지민은 마을을 돌아다님 (4시간에 %d칸)" % seen.size())
	_check(seen.keys().all(func(c: Vector2i) -> bool: return t.logistics.walkable(c)), "건물 · 나무를 뚫지 않음")
	p.satiety = 0
	for i in 120:
		t.logistics.tick()
		if int(p.satiety) > 0:
			break
	_check(int(p.satiety) > 0, "산책 중에도 배고프면 걸어가서 먹음")
	for i in 5:
		t.logistics.tick()
	var here: Vector2i = a.cell
	t.book.seat(p, int(yard.uid))
	t.logistics._sync_agents()
	_check(t.logistics.agents["p:%d" % int(p.id)].kind == "seat" and t.logistics.agents["p:%d" % int(p.id)].cell == here, "일을 맡기면 서 있던 자리에서 일하러")
	t.logistics.end_day()
	for i in 200:
		t.logistics.walk_tick()
	_check(t.logistics.agents.is_empty(), "근무가 끝나면 모두 집으로")


## 대련장에서 대련 (C-294): 대련장까지 와서 머묾 · 짝 짓기 · 넓어진 대련장의 옛 저장
func _test_sparring() -> void:
	_check(TerritoryLogic.building_data("training_yard").size == Vector2i(8, 6), "대련장 = 8×6칸")
	for count in range(1, 5):
		var solo: int = 0
		var spots: Dictionary = {}
		for i in count:
			var s: Dictionary = SparMotion.place(i, count, 600)
			spots[s.at] = true
			solo += 1 if int(s.pair) < 0 else 0
			_check(Rect2(0.6, 2.0, 6.8, 3.4).has_point(s.at), "%d명 중 %d번째 자리가 대련장 안 (%s)" % [count, i, s.at])
		_check(spots.size() == count and solo == count % 2, "%d명: 자리가 안 겹치고 허수아비는 %d명" % [count, count % 2])
	var resting: Dictionary = {}
	for h in 3:
		for i in 3:
			if int(SparMotion.place(i, 3, 600 + h * SparMotion.SWAP_MIN).pair) < 0:
				resting[i] = true
	_check(resting.size() == 3, "셋이면 한 시간마다 허수아비 치는 사람이 바뀜")
	var clash: bool = false
	var both: bool = false
	for i in 400:
		var a: Dictionary = SparMotion.pose(0, 0, i * 0.05)
		var b: Dictionary = SparMotion.pose(0, 1, i * 0.05)
		clash = clash or a.clash >= 0.0 or b.clash >= 0.0
		both = both or (a.stage in ["strike", "hit"] and b.stage in ["strike", "hit"])
	_check(clash and not both, "한 사람이 치면 다른 사람은 막거나 피함 (같이 치지 않음)")
	var t := _flat()
	_rich(t)
	var yard: Dictionary = _put_building(t, "training_yard", Vector2i(8, 8))
	t.hunters = [{"id": "h1", "name": "브람", "job": "archer", "star": 2, "named": "h_bram", "doing": "train", "duty": "train", "home": 0, "post": 0},
		{"id": "h2", "name": "브란", "job": "warrior", "star": 1, "named": "h_brann", "doing": "train", "duty": "train", "home": 0, "post": 0}]
	var lg: Logistics = t.logistics
	lg._sync_agents()
	for i in 240:
		lg.tick()
	_check(lg.sparring() == (["h:h1", "h:h2"] as Array[String]) and lg.agents["h:h1"].cell == lg.door(int(yard.uid)), "대련하는 둘이 대련장에 와 머묾 (둘레를 안 돌아다님)")
	t.hunters[1].doing = "rest"
	lg._sync_agents()
	_check(lg.sparring() == (["h:h1"] as Array[String]), "쉬기로 바꾸면 대련에서 빠짐")
	var saved: Dictionary = t.to_dict()  # 6×4이던 옛 저장: 옆 건물이 새 크기와 겹침
	saved.erase("c294")
	saved.buildings.append({"uid": 900, "id": "lumber_yard", "x": 14, "y": 8, "days_left": 0, "assigned": ""})
	var back: TerritoryLogic = TerritoryLogic.from_dict(t.map, t.rules, saved)
	var moved: Dictionary = back.logistics.spar_yard()
	var box := Rect2i(moved.pos, TerritoryLogic.building_data("training_yard").size)
	_check(back.buildings.all(func(b: Dictionary) -> bool: return b.id == "training_yard" or not box.intersects(Rect2i(b.pos, TerritoryLogic.building_data(b.id).size))) and moved.pos != Vector2i(8, 8),
		"옛 저장: 넓어진 대련장이 옆 건물과 겹치면 가까운 빈자리로 (%s)" % moved.pos)
	saved.buildings.pop_back()
	_check(TerritoryLogic.from_dict(t.map, t.rules, saved).logistics.spar_yard().pos == Vector2i(8, 8), "겹치지 않으면 제자리")


## C-293: 이름 없는 ★1~3 관리인 = 제복 도트 (얼굴 여덟 × ★ 색 셋), ★5 명인은 영지민 그림
func _check_foremen() -> void:
	var file := func(id: String, info: Dictionary) -> String: return PixelArt.overseer(id, info).resource_path.get_file()
	_check(file.call("s1", {"star": 1, "name": "한스", "master": ""}).match("foreman_m?_1.png") and file.call("s2", {"star": 2, "name": "그레타"}).match("foreman_f?_2.png"), "한스 ★1 · 그레타 ★2 → 제복 (%s · %s)" % [file.call("s1", {"star": 1, "name": "한스"}), file.call("s2", {"star": 2, "name": "그레타"})])
	_check(file.call("s1", {"star": 3, "name": "약초꾼 노파"}) == "foreman_f3_3.png", "영입 쪽지 네 사람은 정한 얼굴")
	_check(not file.call("s3", {"star": 5, "name": "한스", "master": "m_smith"}).begins_with("foreman") and not file.call("hunter", {"star": 3}).begins_with("foreman"), "★5 명인은 영지민 그림 · 이름 있는 관리인은 자기 그림")
	var missing: Array = []
	for sex: String in ["m", "f"]:
		for face in range(1, 5):
			for star in range(1, 4):
				var tex: Texture2D = PixelArt.texture("companions", "foreman_%s%d_%d" % [sex, face, star])
				var sheet: Texture2D = PixelArt.walk_sheet(tex) if tex != null else null
				if tex == null or sheet == null or PixelArt.walk_cell(sheet) != Vector2(40, 40):
					missing.append("%s%d_%d" % [sex, face, star])
	_check(missing.is_empty(), "24벌 모두 앞모습 · 걷기 시트가 있음 %s" % [missing])


## C-230: 시트 칸 크기 · 동료 그림 · 쉬면 산책 (안 먹음) · 부상 · 낮 일이면 그 자리 · 영지민 1번과 안 섞임
func _test_town_hunters() -> void:
	_check_foremen()
	_check(PixelArt.walk_cell(PixelArt.walk_sheet(PixelArt.character("residents/farmer"))) == Vector2(18, 29), "영지민 시트 칸 = 18×29")
	_check(PixelArt.walk_cell(PixelArt.walk_sheet(PixelArt.character("lord"))) == Vector2(40, 40), "미라벨 시트 칸 = 40×40")
	var all_art: bool = true
	for named: String in ["h_bram", "h_brann", "h_sera", "h_kas", "h_elin"]:
		var tex: Texture2D = PixelArt.hunter({"id": "h1", "named": named})
		all_art = all_art and tex != null and PixelArt.walk_cell(PixelArt.walk_sheet(tex)) == Vector2(40, 40)
	_check(all_art, "다섯 명 모두 PixelArt.hunter가 그림 (시트 칸 40×40)")
	_check(PixelArt.hunter({"id": "h9", "named": ""}) == null, "이름 없는 모험가는 null")
	var sup_art: bool = true  # 관리인 여섯 (C-274)
	for id: String in ["blacksmith", "hunter", "tax_officer", "cook", "wolf_child", "alchemist"]:
		var tex: Texture2D = PixelArt.overseer(id)
		var file: String = String(PixelArt.COMPANION_FILES[id])
		sup_art = sup_art and tex != null and tex.get_size() == Vector2(40, 40) and PixelArt.walk_cell(PixelArt.walk_sheet(tex)) == Vector2(40, 40) \
			and tex.resource_path.get_file() == file + ".png" and PixelArt.walk_sheet(tex).resource_path.get_file() == file + ".png" \
			and PixelArt.overseer_face(id).get_size() == PixelArt.OVERSEER_FACE.size
	_check(sup_art, "관리인 여섯: 앞모습 40×40 · 같은 이름의 걷기 시트 (칸 40×40) · 얼굴은 몸만 잘라서")
	_check(PixelArt.overseer("s1") != null and PixelArt.overseer("s1") == PixelArt.servant(absi(hash("s1"))), "이름 없는 관리인 = 영지민 그림 (id마다 늘 같은 것)")
	var t := _flat()
	_rich(t)
	t.food = 999
	t.residents = 3
	var yard := _hut(t, "lumber_yard", Vector2i(8, 8))
	var p: Dictionary = t.book.people[0]
	for q in t.book.people:
		q.fatigue = 0
		t.book.unseat(q)
	var hid: String = "h%d" % int(p.id)  # int("h1") = 1이라 영지민과 번호가 같은 동료
	var hk: String = "h:" + hid
	var pk: String = "p:%d" % int(p.id)
	var h: Dictionary = {"id": hid, "name": "브람", "job": "archer", "star": 2, "named": "h_bram", "doing": "rest", "duty": "rest", "home": 0, "post": 0}
	t.hunters = [h, {"id": "hx", "name": "누군가", "job": "archer", "star": 1, "named": "", "doing": "rest"}]
	var lg: Logistics = t.logistics
	var seen: Dictionary = {}
	for i in 240:
		lg.tick()
		seen[lg.agents[hk].cell] = true
	_check(lg.agents[hk].kind == "stroll" and seen.size() >= 10, "쉬는 동료는 영지를 돌아다님 (4시간에 %d칸)" % seen.size())
	_check(not lg.agents.has("h:hx"), "이름 없는 모험가는 영지에 안 나옴")
	_check(lg.agents.has(pk) and lg.agents[pk].who == p, "동료 %s가 있어도 영지민 %d번은 그대로" % [hid, int(p.id)])
	p.satiety = 0
	for i in 120:
		lg.tick()
		if int(p.satiety) > 0:
			break
	_check(int(p.satiety) > 0 and String(lg.agents[hk].task.get("type", "")) != "eat", "영지민은 먹으러 가고, 동료는 먹으러 가지 않음")
	h.doing = "guard"
	var from: Vector2i = lg.agents[hk].cell
	lg._sync_agents()
	var spot: Vector2i = lg.hunter_spot(h)
	_check(lg.agents[hk].kind == "post" and lg.agents[hk].task.at == spot and spot.distance_to(lg.portal_door()) <= 3.0 and (lg.agents[hk].cell == from),
		"경비로 바꾸면 서 있던 자리에서 갈림길로 걸어감")
	var beat: Dictionary = {}  # C-290: 갈림길 ↔ 건물 앞 순찰
	var back: int = 0
	for i in 600:
		lg.tick()
		beat[lg.agents[hk].cell] = true
		if lg.agents[hk].cell == spot and lg.agents[hk].path.is_empty():
			back += 1
	_check(back > 0 and beat.size() >= 10 and lg.agents[hk].kind == "post", "경비는 갈림길과 건물 앞을 오감 (10시간에 %d칸 · 갈림길에 선 %d분)" % [beat.size(), back])
	from = lg.agents[hk].cell
	h.doing = "rest"
	lg._sync_agents()
	_check(lg.agents[hk].kind == "stroll" and lg.agents[hk].cell == from, "다시 쉬기 → 그 자리에서 산책 시작")
	t.hunter_injury = {hid: 2}
	lg._sync_agents()
	_check(lg.agents[hk].kind == "post" and lg.hunter_spot(h) == lg.rest_door(h), "부상이면 집 앞 (집이 없으면 영주 집 앞)에 섬")
	for i in 300:
		lg.tick()
	var far: float = 0.0
	beat.clear()
	for i in 300:
		lg.tick()
		beat[lg.agents[hk].cell] = true
		far = maxf(far, (lg.agents[hk].cell as Vector2i).distance_to(lg.rest_door(h)))
	_check(beat.size() >= 2 and far <= 8.0, "다친 동료는 집 앞에서만 천천히 (5시간에 %d칸 · 가장 멀리 %.1f칸)" % [beat.size(), far])
	t.companions["s9"] = {"name": "감독", "loyalty": 50}
	beat.clear()
	for i in 240:
		lg.tick()
		beat[lg.agents["c:s9"].cell] = true
	_check(lg.agents["c:s9"].kind == "stroll" and beat.size() >= 10, "맡은 건물이 없는 관리인도 돌아다님 (4시간에 %d칸)" % beat.size())
	yard.assigned = "s9"
	beat.clear()
	for i in 600:
		lg.tick()
		if i >= 200:
			beat[lg.agents["c:s9"].cell] = true
	_check(lg.agents["c:s9"].kind == "super" and beat.size() >= 3 and t.assigned_building("s9") == yard, "감독 중이면 건물 둘레를 순시 (%d칸)" % beat.size())
	h.doing = "guard"  # 저장 → 이어하기: 순찰 · 순시 도중 그대로 (C-242)
	t.hunter_injury = {}
	lg._sync_agents()
	for i in 400:
		lg.tick()
		if not lg.agents[hk].path.is_empty() and bool(lg.agents["c:s9"].task.get("round", false)):
			break
	var saved: Array = [hk, "c:s9"].map(func(k: String) -> Dictionary: return lg._agent_save(lg.agents[k]))
	var same: bool = true
	for e: Dictionary in saved:
		var got: Dictionary = lg._agent_back(t, JSON.parse_string(JSON.stringify(e)))
		same = same and not got.is_empty() and JSON.stringify(lg._agent_save(got)) == JSON.stringify(e)
		lg.agents[e.key] = got
	var cells: Array = [lg.agents[hk].cell, lg.agents[hk].path.duplicate(), lg.agents["c:s9"].cell]
	lg._sync_agents()
	_check(same and bool(lg.agents["c:s9"].task.get("round", false)) and [lg.agents[hk].cell, lg.agents[hk].path, lg.agents["c:s9"].cell] == cells, "이어하기: 가던 길 · 순시가 그대로 이어짐")
	from = lg.agents["c:s9"].cell
	yard.assigned = ""
	lg._sync_agents()
	_check(lg.agents["c:s9"].kind == "stroll" and lg.agents["c:s9"].cell == from and from != lg.door(Logistics.CASTLE), "감독을 풀면 서 있던 자리에서 산책 시작")
	t.companions.erase("s9")
	lg._sync_agents()
	_check(not lg.agents.has("c:s9"), "떠난 관리인은 지도에서 빠짐")
	t.hunter_injury = {}
	lg.end_day()
	for i in 300:
		lg.walk_tick()
	_check(lg.agents.is_empty(), "근무가 끝나면 동료도 집으로")


## C-232: 이름 있는 동료 다섯은 그린 초상 (336×360, 부드럽게 줄임), 나머지는 조합 얼굴 24×24 · 카드 칩이 하나면 가운데
func _test_companion_portraits() -> void:
	var drawn: bool = true
	for named: String in ["h_bram", "h_brann", "h_sera", "h_kas", "h_elin"]:
		var tex: Texture2D = PortraitArt.hunter("h1", named, "archer")
		drawn = drawn and tex != null and Vector2i(tex.get_size()) == Vector2i(336, 360) and PortraitArt.filter_for(tex) == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_check(drawn, "다섯 명은 PortraitArt.hunter가 336×360 초상 · 부드럽게 줄임")
	var odo: Texture2D = PortraitArt.hunter("h2", "h_odo", "warrior")
	var mixed: Texture2D = PortraitArt.hunter("h3", "", "archer")
	_check(Vector2i(odo.get_size()) == Vector2i(24, 24) and Vector2i(mixed.get_size()) == Vector2i(24, 24) and PortraitArt.filter_for(mixed) == CanvasItem.TEXTURE_FILTER_NEAREST,
		"그림 없는 이름 있는 동료 · 무작위 동료는 조합 얼굴 24×24 (도트는 또렷하게)")
	var one: Control = CardTile.create().setup({"id": "a", "star": 2, "name": "브람", "chips": [{"text": "회복 빠름", "color": Color.GRAY}], "art": PortraitArt.hunter("h1", "h_bram", "archer")})
	var two: Control = CardTile.create().setup({"id": "b", "star": 2, "name": "누구", "chips": [{"text": "가", "color": Color.GRAY}, {"text": "나", "color": Color.GRAY}]})
	var c1: HFlowContainer = one.find_child("Chips", true, false)
	var c2: HFlowContainer = two.find_child("Chips", true, false)
	_check(c1 != null and c1.alignment == FlowContainer.ALIGNMENT_CENTER and c2 != null and c2.alignment == FlowContainer.ALIGNMENT_BEGIN, "특성 칩이 하나면 가운데, 둘이면 왼쪽부터")
	var fit: AspectRatioContainer = one.find_child("ArtFit", true, false)
	_check(fit != null and fit.alignment_vertical == AspectRatioContainer.ALIGNMENT_END and (fit.get_child(0) as TextureRect).texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS,
		"카드의 큰 초상은 바닥에 붙이고 부드럽게 줄임")
	one.free()
	two.free()


## C-233: 장비 데이터는 한 번만 읽고 기억 (같은 객체)
func _test_kept_data() -> void:
	_check(RunState.gear_data({"id": "bat_brooch"}) != null and RunState.gear_data({"id": "bat_brooch"}) == RunState.gear_data({"id": "bat_brooch"}), "장비 데이터도 같은 객체")


func _test_star_sources() -> void:
	var run := _field_run()
	var t: TerritoryLogic = run.territory
	var r: TerritoryRules = t.rules
	# 3일부터 면접: 모험가 지원자 (확률), 침대가 없으면 못 받음 (C-139: 2일 고정 두 장은 없음)
	t.rules.gate_hunter_chance = 1.0
	t.day = 3
	t.gate.gate_day = -1
	run.sync_companions_to_territory()
	var list: Array[Dictionary] = t.gate.open_today()
	var i: int = list.find_custom(func(a: Dictionary) -> bool: return a.kind == "hunter")
	_check(i >= 0 and int(list[i].star) >= 1 and not t.gate.hunter_room_free(), "3일 면접: 모험가 지원자 · 길드가 없으면 못 받음")
	_check(not list.any(func(a: Dictionary) -> bool: return a.kind == "companion"), "감독은 면접으로 안 옴")
	_hut(t, "hunters_guild", Vector2i(0, 0))
	run.sync_companions_to_territory()
	_check(t.gate.hunter_room_free(), "길드를 지으면 받을 수 있음")
	var job: String = String(list[i].job)
	t.gate.accept(i, 0)
	for h: Dictionary in t.gate.take_hunters():
		run.add_hunter(int(h.star), String(h.job), String(h.name))
	_check(run.hunter_list.size() == 1 and run.hunter_list[0].job == job, "받으면 동료 (%s)" % job)
	# 길 잃은 사람 → 다음 새벽에 감독 ★1
	r.lost_sup_chance = 1.0
	run._roll_lost_recruit()
	var notes: Array[String] = []
	run._take_arrivals(notes)
	var sid: String = String(run.sup_list[0].id)
	_check(run.sup_list.size() == 1 and t.companions.has(sid) and t.sup_star(sid) == 1 and not Array(t.companions[sid].fit).is_empty() and notes[0].contains("길 잃은 사람"),
		"길 잃은 사람 → 감독 ★1, 맞는 건물 1개 (%s)" % [notes])
	_check(t.companion_name(sid) == String(run.sup_list[0].name) and run.tonight_party_ids().find(sid) < 0, "무작위 감독: 이름 · 밤 파티엔 안 나감")
	var farm := _hut(t, String(Array(t.companions[sid].fit)[0]), Vector2i(40, 0))
	_check(t.assign_block_reason(sid, farm.uid) == "" and t.sup_fits(sid, farm.id), "맞는 건물을 감독할 수 있음 (◎)")
	# 설득한 포로 · 모험가인데 침대가 꽉 참
	t.arrivals.append({"type": "hunter", "star": 2, "why": "설득한 포로"})
	run.add_hunter(1)
	run.add_hunter(1)
	notes.clear()
	run._take_arrivals(notes)
	_check(run.hunter_list.size() == 3 and run.hunter_waiting.size() == 1 and notes[0].contains("한 명을 내보내야"), "길드가 차면 (1레벨 3명) 새 동료는 기다림 — 한 명을 내보내야 받음 (C-121) (%s)" % [notes])
	var waiting_name: String = String(run.hunter_waiting[0].name)
	var out_id: String = String(run.hunter_list[0].id)
	var out_name: String = String(run.hunter_list[0].name)
	var people: int = t.book.people.size()
	var said: String = run.resolve_waiting(out_id)
	_check(run.hunter_waiting.is_empty() and run.hunter_list.size() == 3 and run.hunter(out_id).is_empty() and run.hunter_list.any(func(h: Dictionary) -> bool: return String(h.name) == waiting_name and int(h.star) == 2)
		and t.book.people.size() == people and said.contains("떠났") and said.contains(RunState.OATH_LEAVE_LINE), "내보낸 동료는 영지를 떠나고 (영지민 안 됨, C-166) 새 동료가 들어옴 (%s · %s)" % [said, out_name])
	var oath_notes: Array[String] = run.take_party_notes()
	_check(oath_notes.has(RunState.oath_banner(waiting_name)) and oath_notes.any(func(n: String) -> bool: return n.contains(RunState.OATH_RULE)), "무작위 동료: 길드 계약서 한 줄 + 「🩸 ○○: 밤의 서약」 (C-166, %s)" % [oath_notes])
	run.add_hunter(3, "warrior", "리라", "lira_test")
	var named_notes: Array[String] = run.take_party_notes()
	_check(named_notes.has(RunState.oath_banner("리라")) and not named_notes.any(func(n: String) -> bool: return n.contains("길드 계약서")), "이름 있는 동료: 서약 띠만 (%s)" % [named_notes])
	run.dismiss_hunter(String(run.hunter_list[-1].id))
	var card: Dictionary = CompanionCards.info_hunter(run, t.rules, String(run.hunter_list[0].id))
	_check(String(card.role).begins_with("🩸") and CompanionCards.tip(card).contains(RunState.OATH_TIP), "동료 카드 🩸 · 툴팁 「아가씨의 정체를 알고 따르는 사람」")
	t.arrivals.append({"type": "hunter", "star": 1, "why": "길 잃은 사람"})
	run._take_arrivals(notes)
	var before_ids: Array = run.hunter_list.map(func(h: Dictionary) -> String: return String(h.id))
	run.resolve_waiting("")
	_check(run.hunter_waiting.is_empty() and run.hunter_list.map(func(h: Dictionary) -> String: return String(h.id)) == before_ids, "새 사람을 돌려보내면 그대로")
	var same: String = String(run.hunter_list[0].job)
	run.dismiss_hunter(String(run.hunter_list[2].id))
	run.dismiss_hunter(String(run.hunter_list[1].id))
	run.add_hunter(1, same)
	_check(run.hunter_list.size() == 2 and run.hunter_list.all(func(h: Dictionary) -> bool: return String(h.job) == same), "같은 직업 여러 명 됨 (%s 둘)" % same)
	# 찾아온 사람 (전리품): 감독 ★2 · 8일부터 모험가 ★3
	r.visitor_sup_chance = 1.0
	_check(run._random_visitor().begins_with("visitor:sup:2:") and run.spoil_info("visitor:sup:2").name.contains("관리인 후보"), "찾아온 사람: 관리인 ★2 (옛 저장의 카드도)")
	r.visitor_sup_chance = 0.0
	r.visitor_hunter_chance = 1.0
	t.day = 7
	_check(not run._random_visitor().contains("hunter"), "7일엔 모험가 ★3 없음")
	t.day = 8
	_check(run._random_visitor() == "visitor:hunter:3" and run.spoil_info("visitor:hunter:3").name.contains("동료 후보"), "8일부터 동료 ★3 (침대가 차 있어도 — 한 명을 내보내고 받음)")
	var copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	copy.sync_companions_to_territory()
	_check(copy.sup_list.size() == 1 and copy.territory.companions.has(sid) and copy.territory.sup_fits(sid, farm.id), "무작위 감독 저장 · 불러오기")


func _test_rescues() -> void:
	var run := _field_run()
	var t: TerritoryLogic = run.territory
	var board: QuestBoard = t.quest_board
	run.recruited.clear()
	run.rescue_done.clear()
	run.sync_companions_to_territory()
	var notes: Array[QuestData] = QuestBoard.all().filter(func(q: QuestData) -> bool: return q.kind == "recruit")
	var named: Array = notes.filter(func(q: QuestData) -> bool: return q.recruit.begins_with("named:") and int(QuestBoard.recruit_info(q).star) <= 4)
	_check(notes.size() >= 24 and named.size() == 12 and notes.all(func(q: QuestData) -> bool: return q.easy != "" and q.hard != "" and not QuestBoard.recruit_info(q).is_empty()), "영입 쪽지: 후보 ★2~3 · 이름 있는 ★4 12 · ★5 (%d장)" % notes.size())
	_check(["abel_silver", "niel_core", "finch_valuable", "wolf_quiet", "bandit_toll"].all(func(id: String) -> bool: return QuestBoard.data(id) == null), "이상한 의뢰 다섯은 없음 (C-336)")
	_check(QuestBoard.recruit_task(QuestBoard.data("rc_hunter"), "easy") == "need:wins:e_t1:1" and QuestBoard.task_text(QuestBoard.data("elite_ghoul")) == "구울 2 처치", "리라 쉬운 길 = 한 번 이기기 · 무덤의 그것 = 「구울 2 처치」 (%s)" % QuestBoard.task_text(QuestBoard.data("elite_ghoul")))
	# 단계
	_check(run.recruit_stage() == 0, "단계 0: 송곳니 전")
	run.field_flags["slain:w_t5"] = true
	_check(run.recruit_stage() == 1, "단계 1: 잿빛 송곳니를 잡음")
	for i in range(1, 4):
		run.field_flags["clue:north:%d" % i] = true
	_check(run.recruit_stage() == 2, "단계 2: 어느 영지든 흔적 3")
	run.field_flags["slain:n_t17"] = true
	_check(run.recruit_stage() == 3, "단계 3: 문지기를 잡음")
	for key: String in ["slain:w_t5", "clue:north:1", "clue:north:2", "clue:north:3", "slain:n_t17"]:
		run.field_flags.erase(key)
	# 게시판이 붙으면 → ★2 쪽지 · 숙소가 없으면 못 받음
	t.quest_board.built_before = true
	t.day = 4
	board.fill_recruit(t.rng)
	_check(not board.recruit_offer.is_empty() and int(QuestBoard.recruit_info(QuestBoard.data(String(board.recruit_offer.id))).star) == 2 and board.offers.all(func(o: Dictionary) -> bool: return QuestBoard.data(String(o.id)).kind != "recruit"), "게시판이 붙으면 영입 쪽지 1장 (★2, 일반 쪽지와 따로)")
	var qd: QuestData = QuestBoard.data("rc_debt_archer")
	board.recruit_offer = {"uid": 900, "id": "rc_debt_archer", "name": "토마스"}
	_check(board.recruit_accept_block().contains("길드"), "동료 쪽지: 길드가 있어야 받음 (%s)" % board.recruit_accept_block())
	_hut(t, "hunters_guild", Vector2i(8, 0)).level = 2
	_check(board.recruit_accept_block() == "" and board.accept_recruit("hard") and board.recruit_offer.is_empty() and String(board.recruit_active.path) == "hard", "어려운 길로 받기 → 손님방")
	var food: int = t.food
	board.start_day([], t.rng)
	_check(t.food == maxi(food - QuestBoard.GUEST_FOOD, 0) and board.recruit_offer.is_empty(), "손님방은 식량 1 · 머무는 동안 새 영입 쪽지 없음")
	var lines: Array[String] = board.on_night({"bandit": 2, "bandit_archer": 1}, 3, 0, 0, 0)
	_check(bool(board.recruit_active.ready) and lines.any(func(l: String) -> bool: return l.contains("토마스")), "어려운 길: 도적 3 처치 → 끝")
	run.night_index = 5
	var level: int = run.join_level()
	var dawn: Array[String] = []
	run._recruit_dawn(dawn)
	var h: Dictionary = run.hunter_list.filter(func(x: Dictionary) -> bool: return x.name == "토마스")[0] if run.hunter_list.any(func(x: Dictionary) -> bool: return x.name == "토마스") else {}
	_check(not h.is_empty() and int(h.star) == 2 and h.job == "archer" and Array(h.traits) == ["h_vital"] and int(run.levels[String(h.id)]) == level and board.recruit_active.is_empty() and board.recruit_gone.has("rc_debt_archer") and dawn[0].contains("토마스"),
		"아침에 합류: ★2 궁수 · 어려운 길 특성 (급소) · 영주 −2레벨 · 새벽 소식")
	board.fill_recruit(t.rng)
	_check(not board.recruit_offer.is_empty() and String(board.recruit_offer.id) != "rc_debt_archer", "끝낸 쪽지는 다시 안 나옴 · 새 쪽지")
	# 쉬운 길 · 건네기 · 포기
	board.recruit_offer = {"uid": 901, "id": "rc_maid", "name": "안나"}
	board.accept_recruit("easy")
	t.gold = 10
	_check(board.recruit_turn_in_block().contains("금화"), "건네기: 금화가 모자라면 못 함")
	t.gold = 100
	_check(board.recruit_turn_in() != "" and t.gold == 60 and bool(board.recruit_active.ready), "쉬운 길: 금화 40 건네기 → 내일 아침 합류")
	dawn.clear()
	run._recruit_dawn(dawn)
	_check(run.hunter_list.any(func(x: Dictionary) -> bool: return x.name == "안나" and Array(x.traits) == ["h_quick_heal"]), "쉬운 길 특성 (회복 빠름)")
	board.recruit_offer = {"uid": 902, "id": "rc_sword", "name": "카를"}
	board.accept_recruit("easy")
	_check(board.give_up_recruit().contains("떠났") and board.recruit_active.is_empty() and board.recruit_gone.has("rc_sword"), "포기하면 떠남 (그 판엔 다시 안 나옴)")
	# 관리인 쪽지: 동료 숙소 · 조건 길
	board.recruit_offer = {"uid": 903, "id": "rc_carpenter", "name": "베른"}
	_check(board.recruit_accept_block().contains("동료 숙소"), "관리인 쪽지: 동료 숙소가 있어야 받음")
	_hut(t, "barracks_rest", Vector2i(16, 0))
	board.accept_recruit("easy")
	t.book.add_new(3, "migrant")
	dawn.clear()
	run._recruit_dawn(dawn)
	var mood_ok: bool = t.book.average_mood() >= 55
	_check(mood_ok == run.sup_list.any(func(s: Dictionary) -> bool: return s.name == "베른"), "조건 길 (영지민 기분 55): 맞으면 아침에 관리인으로 (기분 %d)" % t.book.average_mood())
	if not mood_ok:
		board.recruit_mark_ready()
		run._recruit_dawn(dawn)
	var bern: Dictionary = run.sup_list.filter(func(s: Dictionary) -> bool: return s.name == "베른")[0]
	_check(Array(bern.fit) == ["carpenter"] and Array(bern.traits) == ["kind"] and int(bern.star) == 2, "관리인 ★2 건축소 · 쉬운 길 특성 (친절함)")
	# ★4: 단계 2 · ★4 자리 전투 · 아침 합류 · 1명 뒤엔 단계 3까지 안 나옴
	for i in range(1, 4):
		run.field_flags["clue:west:%d" % i] = true
	board.recruit_offer = {}
	board.recruit_gone.clear()
	var seen4: bool = false
	for s in 30:
		board.recruit_offer = {}
		board.fill_recruit(t.rng)
		var star: int = int(QuestBoard.recruit_info(QuestBoard.data(String(board.recruit_offer.get("id", "rc_debt_archer")))).star)
		if not star in [3, 4]:
			_check(false, "단계 2 쪽지는 ★3 · ★4 (%d)" % star)
		seen4 = seen4 or star == 4
	_check(seen4, "단계 2: 가끔 이름 있는 ★4 쪽지")
	board.recruit_offer = {"uid": 904, "id": "rc_h_sera", "name": "세라"}
	board.accept_recruit("hard")
	var pins: Dictionary = run.rescue_pins(9)
	_check(pins.has("w_tw13_3") and String(pins.w_tw13_3.id) == "note:rc_h_sera" and String(pins.w_tw13_3.guard) == RunState.rescue_data("h_sera").guard, "어려운 길: 서쪽 ★4 자리 (바깥 잔가지 끝)에 지키는 적 핀")
	var night := NightMapLogic.new(load(run.night_map_path()), load("res://data/field/rules.tres"), 9)
	night.party_ids = ["lord"]
	night.rescue_pins = pins
	night.place_pins()
	_check(night.pins.w_tw13_3.kind == "rescue" and night.recruit_points.get("w_tw13_3", "") == "note:rc_h_sera" and String(night.pins.w_tw13_3.title).contains("세라"), "밤 지도: ☠ 영입 전투 핀")
	run.on_rescued("note:rc_h_sera")
	_check(bool(board.recruit_active.ready) and run.rescue_pins(10).is_empty(), "이기면 끝 (핀 없어짐)")
	dawn.clear()
	run._recruit_dawn(dawn)
	_check(run.hunter_list.any(func(x: Dictionary) -> bool: return x.named == "h_sera" and int(x.star) == 4 and x.job == "archer" and Array(x.traits) == ["h_vital", "h_gale"]) and board.named_joined == 1 and run.rescue_done.has("h_sera"), "아침에 ★4 세라 합류 (어려운 길: 급소 · 질풍)")
	var any4: bool = false
	for s in 20:
		board.recruit_offer = {}
		board.fill_recruit(t.rng)
		any4 = any4 or int(QuestBoard.recruit_info(QuestBoard.data(String(board.recruit_offer.get("id", "rc_debt_archer")))).star) == 4
	_check(not any4, "★4를 한 명 데려오면 단계 3 전엔 ★4 쪽지 없음")
	# 이름 있는 관리인 (볼크): 조건 길
	board.recruit_offer = {"uid": 905, "id": "rc_blacksmith", "name": "볼크"}
	board.accept_recruit("easy")
	dawn.clear()
	run._recruit_dawn(dawn)
	_check(not run.recruited.has("blacksmith"), "볼크 쉬운 길: 대장간 2레벨 전엔 아직")
	var smithy := _hut(t, "smithy", Vector2i(24, 0))
	smithy.level = 2
	run._recruit_dawn(dawn)
	_check(run.recruited.has("blacksmith") and t.companions.has("blacksmith") and not run.tonight_party_ids().has("blacksmith"), "대장간 2레벨 → 아침에 볼크 (관리인)")
	var copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(copy.territory.quest_board.named_joined == 2 and copy.territory.quest_board.recruit_gone.has("rc_h_sera") and copy.rescue_done.has("h_sera") and copy.territory.quest_board.stage_of.is_valid(), "저장: 영입 기록 · 불러오면 단계 연결 (%s · %s · %s · %s)" % [copy.territory.quest_board.named_joined, copy.territory.quest_board.recruit_gone, copy.rescue_done, copy.territory.quest_board.stage_of.is_valid()])


## C-277: 모험가는 밤에 구해서만. 어둠의 상인의 사람 칸 · 게시판 영입 쪽지는 관리인만 (새 전투 스위치가 켜진 런)
func _test_no_hunter_sources() -> void:
	var was: Variant = DarkBattleLogic.kinds_override
	DarkBattleLogic.kinds_override = null
	_check(RunState.named_only(), "새 전투 스위치가 켜져 있음")
	var run := _field_run()
	var t: TerritoryLogic = run.territory
	var dm: DarkMerchantLogic = t.dark_merchant
	var ids: Dictionary = {}
	for i in 60:
		t.rng.seed = i + 1
		dm.fill(9 + i % 12, t.rng)
		for e: Dictionary in dm.buy_entries():
			if e.kind == "person":
				ids[String(e.id)] = int(ids.get(String(e.id), 0)) + 1
	_check(ids.size() == 1 and int(ids.get("sup", 0)) == 60, "사람 칸은 늘 관리인 (%s)" % [ids])
	t.gold = 500
	t.blood = 50
	t.hunter_room_free = 0
	var person: Dictionary = dm.buy_entries().filter(func(e: Dictionary) -> bool: return e.kind == "person")[0]
	_check(dm.buy_block(person) == "" and dm.entry_name(person).begins_with("관리인 후보"), "길드가 없어도 살 수 있음 (%s)" % dm.entry_name(person))
	dm.buy(person)
	var sups: int = run.sup_list.size()
	var hunters: int = run.hunter_list.size()
	var report: Array[String] = []
	run._take_arrivals(report)
	_check(run.sup_list.size() == sups + 1 and run.hunter_list.size() == hunters and int(run.sup_list[-1].star) == int(person.star), "산 다음 새벽에 관리인이 옴 (%s)" % [report])
	# 저장에 진열된 모험가 칸
	var d: Dictionary = dm.to_dict()
	for e: Dictionary in d.stock:
		if e.kind == "person":
			e.id = "hunter"
			e.star = 3
			e.price = 150
			e.left = 1
	dm.load_dict(JSON.parse_string(JSON.stringify(d)))
	var old: Dictionary = dm.buy_entries().filter(func(e: Dictionary) -> bool: return e.kind == "person")[0]
	_check(dm.entry_name(old) == "관리인 후보 ★★★" and dm.price_of(old) == 150 and int(old.left) == 1, "옛 저장의 모험가 칸 → 관리인 후보, 값 · ★ · 남은 수 그대로 (%s)" % dm.entry_name(old))
	# 게시판 (새 이야기): 단계 0 ~ 3 모두 관리인만
	run.oath_story = true
	t.quest_board.built_before = true
	_hut(t, "hunters_guild", Vector2i(8, 16))
	t.day = 12
	var board: QuestBoard = t.quest_board
	for stage in 4:
		board.stage_of = func() -> int: return stage
		var kinds: Dictionary = {}
		for i in 40:
			t.rng.seed = i + 1
			board.recruit_offer = {}
			board.fill_recruit(t.rng)
			if not board.recruit_offer.is_empty():
				var kind: String = String(QuestBoard.recruit_info(QuestBoard.data(String(board.recruit_offer.id))).kind)
				kinds[kind] = int(kinds.get(kind, 0)) + 1
		_check(kinds.keys() == ["sup"], "게시판 단계 %d: 영입 쪽지는 관리인만 (%s)" % [stage, kinds])
	DarkBattleLogic.kinds_override = was


func _test_dark_merchant() -> void:
	var run := _field_run()
	var t: TerritoryLogic = run.territory
	var dm: DarkMerchantLogic = t.dark_merchant
	_check(not dm.cart_due(7, true, 0.0) and dm.cart_due(8, true, 0.0) and not dm.cart_due(8, false, 0.0) and not dm.cart_due(8, true, 0.5), "8일 전엔 안 옴 · 초소 출전 밤엔 안 옴 · 30%")
	dm.last_visit_day = 8
	_check(not dm.cart_due(10, true, 0.0) and dm.cart_due(11, true, 0.0), "들른 뒤 2밤은 안 옴")
	t.rng.seed = 7
	dm.fill(9, t.rng)
	var kinds: Array = dm.buy_entries().map(func(e: Dictionary) -> String: return String(e.kind))
	_check(kinds.count("slave") >= 1 and kinds.count("person") == 1 and kinds.count("gear") == 2 and kinds.count("item") + kinds.count("bundle") == 2, "칸: 노예 1~2 · 사람 1 · 장비 2 · 밤 재료 (마법 재료 묶음일 수도, C-112) · 수상한 소모품 (%s)" % [kinds])
	var first: Array = dm.buy_entries().map(func(e: Dictionary) -> String: return dm.entry_name(e))
	dm.fill(12, t.rng)
	_check(dm.buy_entries().map(func(e: Dictionary) -> String: return dm.entry_name(e)) != first, "올 때마다 칸을 새로 채움")
	_check(not dm.buy_entries().any(func(e: Dictionary) -> bool: return e.kind == "person" and int(e.star) == 3), "15일 전엔 ★3 사람 없음")
	t.gold = 500
	t.blood = 50
	var people: int = t.book.people.size()
	var sus: int = t.suspicion
	var slave: Dictionary = dm.buy_entries().filter(func(e: Dictionary) -> bool: return e.kind == "slave")[0]
	dm.buy(slave)
	var bought: Dictionary = t.book.people[-1]
	_check(t.book.people.size() == people + 1 and bought.origin == "slave" and not bought.has("fear") and (bought.skills as Dictionary).values() == [2] and t.suspicion == sus + 3,
		"노예: 영지민 (솜씨 ★★ 하나) · 의심 +3")
	var person: Dictionary = dm.buy_entries().filter(func(e: Dictionary) -> bool: return e.kind == "person")[0]
	t.hunter_room_free = 0
	if String(person.id) == "hunter":  # 옛 전투 스위치일 때만
		_check(dm.buy_block(person).contains("길드"), "모험가 칸은 길드가 있어야")
		t.hunter_room_free = 1
	dm.buy(person)
	_check(t.arrivals.size() == 1 and int(t.arrivals[0].star) == 2 and t.blood == 40 and t.gold == 500 - int(slave.price) - 80, "사람 ★2: 금화 80 · 피 10 → 새벽에 성으로")
	_check(dm.buy_block(person) == "다 팔림", "한 칸 = 한 명")
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.dark_merchant.buy_entries().size() == dm.buy_entries().size() and copy.dark_merchant.last_visit_day == 8, "어둠의 상인 저장 (칸 · 들른 날)")
	# 밤 지도: 성 칸에 마차 → 들르면 +30분 · 화면 신호
	var night := NightMapLogic.new(load(run.night_map_path()), load("res://data/field/rules.tres"), 9)
	night.cart = true
	night.place_pins()
	var opened: Array[bool] = []
	night.cart_opened.connect(func() -> void: opened.append(true))
	var before: int = night.minutes
	_check(night.pin_here().kind == "black_cart" and night.pin_options()[0].id == "cart", "성 칸에 검은 마차 핀 (출발 직후 들를 수 있음)")
	night.act("cart")
	night.act("cart")
	_check(opened.size() == 2 and night.minutes == before + 30 and night.cart_visited, "들르면 +30분은 한 번만 · 상점 화면 신호")


func _test_star5() -> void:
	var run := _field_run()
	var t: TerritoryLogic = run.territory
	var masters: Array = RunState.rescues().filter(func(r: RescueData) -> bool: return r.fit != "")
	_check(masters.size() == 21 and masters.filter(func(r: RescueData) -> bool: return r.source == "contract").size() == 9, "★5 감독 21 (밤 핀 12 · 명인 계약서 9) + 드워프 호감 2")
	_check(run.rescue_pins(15).is_empty(), "밤 핀으로 오는 ★5는 없음 (영입 쪽지 · 계약서로만, C-123)")
	run.recruit("m_lodge")
	var sid: String = String(run.sup_list[-1].id)
	var lodge := _hut(t, "hunting_lodge", Vector2i(0, 0))
	var smithy := _hut(t, "smithy", Vector2i(8, 0))
	_check(t.sup_star(sid) == 5 and t.companion_name(sid) == "짐승 무덤지기" and t.assign_block_reason(sid, lodge.uid) == "" and t.assign_block_reason(sid, smithy.uid) != "",
		"★5 짐승 무덤지기: 사냥막만 감독")
	_check(t.sup_effect_text(sid).contains("적 1마리"), "★5 효과 글")
	run.recruit("m_mill")
	var mid: String = String(run.sup_list[-1].id)
	var mill := _hut(t, "mill", Vector2i(16, 0))
	t.companions[mid].effect_kind = ""
	var base: float = t.sup_bonus(mid, mill)
	run.sync_companions_to_territory()
	_check(is_equal_approx(t.sup_bonus(mid, mill) - base, 1.0 * t.rules.fatigue_supervise_mult[0]), "★5 풍차 주인: 방앗간 효율 +100%%p 더 (%.2f → %.2f)" % [base, t.sup_bonus(mid, mill)])
	run.recruit("m_training")
	var tid: String = String(run.sup_list[-1].id)
	var yard := _hut(t, "training_yard", Vector2i(24, 0))
	t.assign(tid, yard.uid)
	_check(is_equal_approx(run._training_mult(), t.rules.spar_ratio[0] * 2.0), "★5 뼈 교관: 대련 경험 ×2 (60% → 120%)")
	run.dwarf_favor = 40
	run.recruit("m_smith")
	_check(run.dwarf_favor == 10, "드워프 공방장을 끌고 오면 호감 −30")
	# 명인 계약서
	t.rules.dark_contract_chance = 1.0
	t.dark_merchant.fill(15, t.rng)
	_check(not t.dark_merchant.buy_entries().any(func(e: Dictionary) -> bool: return e.kind == "contract"), "문지기를 잡기 전엔 명인 계약서 없음")
	t.dark_merchant.contract_open = true
	t.dark_merchant.fill(15, t.rng)
	var contract: Array = t.dark_merchant.buy_entries().filter(func(e: Dictionary) -> bool: return e.kind == "contract")
	_check(contract.size() == 1 and RunState.rescue_data(String(contract[0].id)).source == "contract", "문지기를 잡은 뒤 (단계 3) 어둠의 상인에 명인 계약서")
	t.gold = 999
	t.blood = 99
	t.dark_merchant.buy(contract[0])
	var notes: Array[String] = []
	run._take_arrivals(notes)
	_check(int(run.sup_list[-1].star) == 5 and String(run.sup_list[-1].master) == String(contract[0].id) and t.blood == 39 and notes[0].contains("계약서"), "계약서 → 새벽에 ★5 (금화 300 · 피 60)")
	t.dark_merchant.fill(16, t.rng)
	_check(not t.dark_merchant.buy_entries().any(func(e: Dictionary) -> bool: return e.kind == "contract" and e.id == contract[0].id), "이미 있는 ★5는 계약서에 안 나옴")
	# 전설 모험가
	_hut(t, "hunters_guild", Vector2i(32, 0)).level = 3
	run.recruit("h_nia")
	_check(run.hunter_list.any(func(h: Dictionary) -> bool: return h.named == "h_nia" and int(h.star) == 5 and h.job == "archer"), "구하면 ★5 궁수 니아")
	_check(run.rescue_usable(RunState.rescue_data("h_ironclaw")) and run.rescue_usable(RunState.rescue_data("h_cecil")), "수인 · 힐러 ★5 (쇠발톱 · 세실)도 나옴 (C-121)")
	var copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	copy.sync_companions_to_territory()
	_check(copy.territory.sup_effect_text(tid).contains("대련") and copy.territory.sup_star(mid) == 5, "★5 감독 저장")


## 의뢰 게시판 (C-114 · C-336): 영주 집에 붙음 (옛 이야기 = 연구 「셈」 뒤 · 새 이야기 = 8일) · 단계 = 영주 집 단계 · 받기 · 넘기기 · 자동 완료 · 포기 벌칙 · 지킬 조건 · 기한 없음 · 옛 저장
func _test_quest_board() -> void:
	var run := _field_run()
	var t: TerritoryLogic = run.territory
	var qb: QuestBoard = t.quest_board
	t.unlocks.open_all()
	t.day = 4
	t.research.done.erase("ledger")
	_check(TerritoryLogic.build_hidden("quest_board") and not TerritoryLogic.buildable_list(3).any(func(d: BuildingData) -> bool: return d.id == "quest_board")
		and not TerritoryTabs.CHIPS.any(func(chip: Array) -> bool: return (chip[2] as Array).has("quest_board")) and not BuildUnlocks.REALM_BUILDINGS.has("quest_board"), "짓지 않음: 건설 창 · 마을 칩에 없음 (C-336)")
	_check(not qb.is_up() and qb.level() == 0 and qb.offer_slots() == 0 and HouseBuildFx.art(1, qb.is_up()) == "manor", "옛 이야기: 「셈」 전엔 안 붙음 · 그림도 그대로")
	t.research.done["ledger"] = true
	_check(qb.is_up() and qb.level() == 1 and HouseBuildFx.art(1, true) == "manor_board" and HouseBuildFx.art(2, true) == "castle_board" and HouseBuildFx.art(3, true) == "castle_3_board", "「셈」이 끝나면 붙음 · 그림 이름 「_board」")
	var art_ok: bool = true
	for id: String in ["manor", "castle", "castle_3"]:
		var with: Texture2D = PixelArt.td_building(id + "_board")
		if with == null or with.get_size() != PixelArt.td_building(id).get_size() or not Rect2(Vector2.ZERO, with.get_size()).encloses(HouseBuildFx.BOARD_BOX[id + "_board"]):
			art_ok = false
	_check(art_ok, "게시판 그림 셋: 크기는 그대로 · 게시판 네모가 그림 안")
	_check(ResearchLogic.opens_text("ledger").contains("영주 집에 의뢰 게시판") and not Array(ResearchLogic.data("ledger").opens_building).has("quest_board"), "연구 「셈」 글 (옛 이야기): %s" % ResearchLogic.opens_text("ledger"))
	t.realm_money = true  # 새 이야기: 연구와 상관없이 8일 아침
	t.day = t.wages.realm_day() - 1
	_check(not qb.is_up(), "새 이야기: 7일까지는 안 붙음")
	t.day = t.wages.realm_day()
	var morning: Array[String] = []
	qb.start_day(morning, t.rng)
	_check(qb.is_up() and qb.first_filled and not qb.offers.is_empty() and morning.has(QuestBoard.NEW_LINE) and qb.fresh, "8일 아침에 붙고 첫 쪽지가 바로 (%d장 · %s)" % [qb.offers.size(), morning])
	t.realm_money = false
	t.day = 4
	qb.offers.clear()
	t.stage = 2
	var two: Array[int] = [qb.level(), qb.offer_slots(), qb.active_slots()]
	t.stage = 3
	var three: Array[int] = [qb.level(), qb.offer_slots(), qb.active_slots()]
	t.stage = 1
	_check(two == ([2, 4, 2] as Array[int]) and three == ([3, 4, 3] as Array[int]) and qb.offer_slots() == 3 and qb.active_slots() == 2, "단계 = 영주 집 단계: 쪽지 3 / 4 / 4 · 받기 2 / 2 / 3")
	qb.fill(t.rng)
	_check(qb.offers.size() >= 1 and qb.offers.size() <= 3, "쪽지는 3장까지 (조건이 맞는 것만, %d)" % qb.offers.size())
	# 가져오기: 가죽 5 → 넘기기 → 보상
	qb.offers.clear()
	qb.offers.append(qb._make(QuestBoard.data("lodge_hide"), t.rng))
	qb.offers.append(qb._make(QuestBoard.data("wolf_pack"), t.rng))
	qb.offers.append(qb._make(QuestBoard.data("lost_family"), t.rng))
	var hide_uid: int = int(qb.offers[0].uid)
	var wolf_uid: int = int(qb.offers[1].uid)
	var lost_uid: int = int(qb.offers[2].uid)
	var regular: Dictionary = t.book.by_id(int(qb.offers[0].who_id))
	_check(String(qb.offers[0].who) == "resident" and not regular.is_empty() and String(qb.offers[0].who_name) == "사냥막 단골 %s" % regular.name, "사냥막 의뢰한 사람 = 기분이 바뀌는 그 영지민 (%s)" % qb.offers[0].who_name)
	_check(qb.accept(hide_uid) and qb.accept(wolf_uid) and not qb.accept(lost_uid) and qb.accept_block(lost_uid).contains("가득"), "받기 2개까지, 3개째는 못 받음")
	t.items["hide"] = 3
	_check(qb.turn_in_block(hide_uid).contains("모자람") and qb.progress_text(QuestBoard.find(qb.active, hide_uid)).contains("3 / 5"), "가죽 3 / 5 → 아직 못 넘김")
	t.items["hide"] = 6
	var gold: int = t.gold
	var said: String = qb.turn_in(hide_uid)
	_check(said.begins_with("의뢰 끝") and t.items.hide == 1 and t.gold == gold + QuestRewards.row(1).gold and int(qb.discounts.get("hunting_lodge", 0)) == 30, "넘기기 → 가죽 −5 · 💀1 기본 금화 · 사냥막 할인 (C-141, %s)" % said)
	# 처치: 늑대 3 → 다음 새벽 자동 완료 → 보상 받기
	var lines: Array[String] = qb.on_night({"wolf": 2, "wolf_alpha": 1}, 0, 0, 0, 0)
	var wolf: Dictionary = QuestBoard.find(qb.active, wolf_uid)
	_check(bool(wolf.ready) and lines.size() == 1 and lines[0].contains("영주 집에서 보상을 받으세요") and qb.any_ready(), "늑대 3 처치 → 자동 완료 (%s)" % [lines])
	_check(qb.claim(wolf_uid).begins_with("의뢰 끝") and qb.active.is_empty(), "보상 받기")
	# 지킬 조건: 「인간은 죽이지 말 것」 중 인간을 죽이면 실패 · 의심 +5 (쓰는 의뢰가 없어 테스트용 의뢰로, C-336)
	var quiet := QuestData.new()
	quiet.id = "t_quiet"
	quiet.title = "테스트: 조용히"
	quiet.kind = "kill"
	quiet.requester = "resident"
	quiet.need = {"wolf": 2}
	quiet.keep = "no_human"
	quiet.suspicion = true
	QuestBoard.all().append(quiet)
	qb.offers.append(qb._make(quiet, t.rng))
	var quiet_uid: int = int(qb.offers[-1].uid)
	qb.accept(quiet_uid)
	var before: int = t.suspicion
	lines = qb.on_night({"bandit": 1}, 1, 0, 0, 0)
	_check(lines.size() == 1 and lines[0].contains("약속을 어겼") and qb.active.is_empty() and t.suspicion > before, "인간을 죽이면 실패 · 의심 %d → %d (%s)" % [before, t.suspicion, lines])
	QuestBoard.all().erase(quiet)
	qb.history.erase("t_quiet")
	# 포기: 의뢰한 사람 기분 −5 · 👁 의심 +3
	var lost: Dictionary = QuestBoard.find(qb.offers, lost_uid)
	lost.who = "resident"
	lost.who_id = int(t.book.people[0].id)
	qb.accept(lost_uid)
	var p: Dictionary = t.book.people[0]
	said = qb.give_up(lost_uid)
	_check(said.contains("기분 -5") and said.contains("의심 +3") and p.memories.any(func(m: Dictionary) -> bool: return m.key == "quest_failed" and int(m.value) == -5), "포기 → 기분 −5 · 👁 의심 +3 (%s)" % said)
	# 기한 없음: 며칠이 지나도 그대로, 빈 자리만 채움
	qb.offers.clear()
	qb.offers.append(qb._make(QuestBoard.data("hungry_meat"), t.rng))
	qb.offers.append(qb._make(QuestBoard.data("bakery_build"), t.rng))
	var keep: Array = qb.offers.map(func(q: Dictionary) -> int: return int(q.uid))
	qb.accept(int(qb.offers[0].uid))
	for i in 5:
		var out: Array[String] = []
		qb.start_day(out, t.rng)
	_check(qb.active.size() == 1 and int(qb.active[0].uid) == keep[0] and qb.offers.size() <= 3 and qb.offers.any(func(q: Dictionary) -> bool: return int(q.uid) == keep[1]), "받은 의뢰 · 걸린 쪽지는 며칠 지나도 그대로 · 빈 자리만 새로")
	_check(qb.offers.all(func(q: Dictionary) -> bool: return not qb.history.has(String(q.id))), "끝낸 · 포기한 쪽지는 다시 안 붙음 (C-141)")
	# 승급하면 다음 06:00에 빈 자리가 늘어난 만큼
	qb.history.clear()
	t.day = 9
	t.stage = 1
	qb.offers.clear()
	qb.fill(t.rng)
	var at_one: int = qb.offers.size()
	t.stage = 2
	var up: Array[String] = []
	qb.start_day(up, t.rng)
	_check(at_one == 3 and qb.offers.size() == 4, "승급 → 다음 아침 쪽지 4장 (%d → %d)" % [at_one, qb.offers.size()])
	t.stage = 1
	t.day = 4
	# 영지 일: 빵집이 되면 자동 완료
	qb.active.clear()
	qb.offers.clear()
	qb.offers.append(qb._make(QuestBoard.data("bakery_build"), t.rng))
	qb.accept(int(qb.offers[0].uid))
	var bakery: Dictionary = {}
	t.stage = 2  # 빵집은 2단계부터
	_rich(t)
	t.blood += 999
	for y in range(8, 40):
		for x in range(8, 40):
			if bakery.is_empty() and t.place_block_reason("bakery", Vector2i(x, y)) == "" and t.place("bakery", Vector2i(x, y)):
				bakery = t.buildings[-1]
	bakery.days_left = 0
	lines.clear()
	qb.check_build(lines)
	_check(not bakery.is_empty() and bool(qb.active[0].ready), "빵집을 지으면 「빵집을 지어 주세요」 완료")
	# 저장
	var copy := QuestBoard.new(t)
	copy.load_dict(qb.to_dict())
	_check(copy.active.size() == 1 and copy.offers.size() == qb.offers.size() and copy.seq == qb.seq, "저장 · 불러오기")
	# 옛 저장 (C-336): 서 있던 게시판은 거두고 재료를 돌려줌 · 붙은 것으로 · 없어진 의뢰는 벌칙 없이 사라짐
	t.research.done.erase("ledger")
	qb.built_before = false
	var saved: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	var cost: Dictionary = TerritoryLogic.building_data("quest_board").cost()
	var stood: Dictionary = (saved.buildings[0] as Dictionary).duplicate(true)  # 다 지은 건물 하나를 본떠 게시판으로
	stood.merge({"uid": 99001, "id": "quest_board", "days_left": 0, "level": 2, "assigned": ""}, true)
	saved.buildings.append(stood)
	saved.quests.active.append({"uid": 900, "id": "wolf_quiet", "who": "wanderer", "who_id": "", "who_name": "늙은 행상", "progress": 0, "ready": false})
	saved.quests.offers.append({"uid": 901, "id": "bandit_toll", "who": "wanderer", "who_id": "", "who_name": "늙은 행상", "progress": 0, "ready": false})
	saved.quests.history["finch_valuable"] = {"status": "done", "day": 5}
	var sus: int = t.suspicion
	var old := TerritoryLogic.from_dict(t.map, t.rules, saved)
	_check(not old.buildings.any(func(b: Dictionary) -> bool: return String(b.id) == "quest_board") and old.wood >= t.wood + int(cost.get("wood", 0)) and old.events.any(func(e: String) -> bool: return e.contains("의뢰 게시판 1채를 거두고")),
		"옛 저장: 서 있던 게시판을 거두고 재료를 돌려받음 (나무 %d → %d)" % [t.wood, old.wood])
	_check(old.quest_board.built_before and old.quest_board.is_up() and old.quest_board.level() == clampi(old.stage, 1, 3), "이미 지어 쓰던 저장은 연구 · 날짜와 상관없이 붙은 것으로 · 단계는 영주 집 단계")
	_check(old.quest_board.active.size() == qb.active.size() and old.quest_board.offers.size() == qb.offers.size() and not old.quest_board.history.has("finch_valuable") and old.suspicion == sus,
		"없어진 의뢰는 벌칙 없이 사라지고 남은 의뢰는 이어짐")
	var again := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(old.to_dict())))
	_check(again.quest_board.built_before and again.quest_board.is_up(), "다시 저장해도 붙은 채")
	var log := QuestLog.new(run)
	log.load_dict({"sides": {"sq_b_wolf_quiet": {"status": "active", "pinned": true}, "sq_b_wolf_pack": {"status": "active"}}})
	_check(not log.sides.has("sq_b_wolf_quiet") and log.sides.has("sq_b_wolf_pack"), "일지: 없어진 의뢰 줄은 지움")


func _test_inspection_story() -> void:
	var t := _flat()
	t.first_days = true
	t.day = 1
	_check(t.audit.place_name() == "…" and t.audit.shown_days_left() == -1 and t.audit.days_left() == 6, "장부 대화 전 (C-150): 이름 칸 「…」 · 감찰 D-n 안 보임")
	t.audit.ledger_told = true
	_check(t.audit.place_name() == "잿불 마을" and t.audit.shown_days_left() == 6 and t.audit.lord_title() == "마을 주인" and not t.audit.registered(), "1~7일: 「잿불 마을」 · 「마을 주인」")
	var saved: Dictionary = t.audit.to_dict()
	saved.erase("ledger_told")
	var told := _flat()
	told.audit.load_dict(saved)
	_check(told.audit.ledger_told, "옛 저장 (C-150 전): 장부 대화는 들은 것으로")
	# 남작의 사자 (4일)
	var sus: int = t.suspicion
	var said: Array[String] = t.audit.meet_envoy("bold")
	_check(t.suspicion == sus + t.rules.audit_envoy_bold_suspicion and said.any(func(l: String) -> bool: return l.contains("맹랑하다")) and said[-1].contains("법은 우리 편") and t.audit.meet_envoy("polite").is_empty(), "남작의 사자: 직접 나서면 의심 +3 · 한 번만")
	# 에버른 가 공부
	_check(t.audit.study_block(1) != "" and t.audit.study_block(2) == "" and t.audit.study_card() == "crest", "공부는 2~6일, 첫 장은 문장")
	var wrong: Array[String] = t.audit.study("crest", "붉은 달과 박쥐", 2)
	_check(wrong[0].contains("아가씨 댁 문장") and t.audit.studied.is_empty() and t.audit.study_block(2).contains("내일"), "틀리면 세바스 한마디 · 내일 다시")
	var right: Array[String] = t.audit.study("crest", "은 백합과 물레방아", 3)
	_check(t.audit.studied == ["crest"] and right[0].contains("1/3") and t.audit.study_card() == "mother", "맞히면 외움 ✓ → 다음 장")
	t.audit.study("mother", "엘레오노라 에버른", 4)
	var last: Array[String] = t.audit.study("river", "은여울 강", 5)
	_check(t.audit.studied.size() == 3 and last[-1].contains("죽은 사람들뿐") and t.audit.study_block(6) == "다 외움", "셋 다 외우면 세바스")
	var copy := AuditLogic.new(t)
	copy.load_dict(JSON.parse_string(JSON.stringify(t.audit.to_dict())))
	_check(copy.studied.size() == 3 and copy.envoy_choice == "bold" and copy.study_day == 5, "저장: 공부 · 사자")
	# 신분 확인: 외웠으면 저절로 맞음 / 안 외웠으면 틀리면 의심 +15
	t.day = t.rules.audit_day
	t.audit.start()
	var ok_lines: Array[String] = t.audit.answer_identity("")
	_check(bool(t.audit.result.identity_ok) and ok_lines[0].contains(String(AuditLogic.STUDY[t.audit.identity_card()].answer)), "외웠으면 신분 확인 저절로 통과")
	t.audit.studied.clear()
	t.audit.start()
	sus = t.suspicion
	var bad: Array[String] = t.audit.answer_identity("모름")
	_check(not bool(t.audit.result.identity_ok) and t.suspicion == sus + _up(t, t.rules.audit_identity_suspicion) and bad.any(func(l: String) -> bool: return l.contains("열병")), "안 외우고 틀리면 의심 +15 · 세바스 둘러댐 (감찰은 계속)")
	# 저녁 질문: 새 3개 · 셋째에 일부러 나쁜 답
	var qs: Array[Dictionary] = t.audit.questions()
	_check(qs.size() == 3 and String(qs[0].q).contains("낮에 한 번도") and String(qs[1].q).contains("마늘 수프") and String(qs[2].q).contains("붉은달 성"), "저녁 질문 3개 (수색 명령서)")
	for key in ["population", "housed", "fed_rest", "suspicion", "tax"]:
		t.audit.result.ledger[key] = true
	t.audit.choose_night("dine")
	var full: int = int(t.audit.result.night_score)
	sus = t.suspicion
	var slip: String = t.audit.castle_slip()
	_check(full == 20 and int(t.audit.result.night_score) == 14 and t.suspicion == sus + _up(t, t.rules.audit_castle_suspicion) and slip.contains("하지 마시죠") and not t.audit.questions()[2].ok, "셋째 질문에 일부러 나쁜 답: 0점 (20 → 14) · 의심 +10")
	_check(t._day_report.any(func(l: String) -> bool: return l.contains("연기를 망쳤다")), "다음 날 일기")
	# 등급 → 호칭
	t.audit.result.night = "dine"
	t.audit.result.ledger_score = 40
	t.audit.result.walk_score = 40
	var lines: Array[String] = t.audit.finish()
	_check(t.audit.registered() and t.audit.place_name() == "잿불령" and t.audit.lord_title() == "영주" and lines.any(func(l: String) -> bool: return l.contains("법은 끝났다")), "S · A: 오토 「법은 끝났다」 · 「잿불령」 · 「영주」")
	t.secret.set_estate_name("안개골")
	_check(t.audit.place_name() == "안개골", "정한 이름이 있으면 그 이름")
	var c := _flat()
	c.audit.ledger_told = true
	c.audit.start()
	c.audit.result.night = "rest"
	c.audit.result.ledger_score = 0
	c.audit.result.walk_score = 0
	var c_lines: Array[String] = c.audit.finish()
	_check(String(c.audit.result.grade) == "C" and not c.audit.registered() and c.audit.place_name() == "잿불 마을" and c_lines.any(func(l: String) -> bool: return l.contains("등록 보류")), "C: 등록 보류 · 「잿불 마을」 그대로")


func _test_inspection_choices() -> void:
	var t := _flat()
	t.first_days = true
	t.day = 5
	var people: int = t.book.people.size()
	var sus: int = t.suspicion
	_check(t.audit.refugee_due(5) and not t.audit.refugee_due(4), "피난민 행렬은 5일")
	var took: Array[String] = t.audit.take_refugees("all")
	var wanted: Array = t.book.people.filter(func(p: Dictionary) -> bool: return bool(p.get("wanted", false)))
	_check(t.book.people.size() == people + 4 and wanted.size() == 4 and t.suspicion == sus + _up(t, t.rules.refugee_suspicion_all) and took[0].contains("수색 명단") and not t.audit.refugee_due(5), "모두 받음: 영지민 +4 (수색 명단) · 의심 +8 · 한 번만")
	_check(wanted.filter(func(p: Dictionary) -> bool: return String(p.race) == "werewolf").size() == 2 and t.book.people[0].memories.any(func(m: Dictionary) -> bool: return String(m.text) == "같은 처지"), "수인 가족 2 · 마을 기분 「같은 처지」")
	var t2 := _flat()
	t2.audit.take_refugees("no_priest")
	_check(t2.book.people.filter(func(p: Dictionary) -> bool: return bool(p.get("wanted", false))).size() == 3, "사제만 빼고: 3명")
	var t3 := _flat()
	var size3: int = t3.book.people.size()
	t3.audit.take_refugees("away")
	_check(t3.book.people.size() == size3 and t3._day_report.any(func(l: String) -> bool: return l.contains("끌고 갔다")), "돌려보냄: 일지")
	# 7일 마을: 수색 명단 감점 · 숨기기
	t.day = t.rules.audit_day
	for p in wanted:
		p.home = 0
		p.job = "build"
		p.shift = "day"
	var seen: Array = t.audit.wanted_seen()
	var tally: Dictionary = t.audit.village_tally()
	_check(seen.size() == 4 and int(tally.minus.get("수색 명단", 0)) == 3, "눈에 띄는 수색 명단: 한 명당 −4 (최대 3번)")
	wanted[0].shift = "night"
	wanted[1].job = "gather"
	_check(t.audit.wanted_seen().size() == 2, "밤 근무 · 채집 칸이면 안 보임")
	var hid: String = t.audit.hide_wanted()
	_check(hid.contains("2명") and t.audit.wanted_seen().is_empty() and not t.audit.village_tally().minus.has("수색 명단"), "지하 창고에 숨기면 감점 없음")
	# 진단서
	var n := _flat()
	n.gold = 100
	_check(n.audit.note_block().contains("치료소"), "진단서: 사람이 앉은 치료소 · 병원이 있어야")
	# 남작의 덫
	var d := _flat()
	d.audit.trap = "missed"
	sus = d.suspicion
	d.day = d.rules.audit_day
	var res: Dictionary = d.audit.start()
	_check(int(res.walk.minus.get("수상한 상자", 0)) == 2 and bool(res.trap) and d.suspicion == sus + _up(d, d.rules.audit_trap_suspicion), "못 치운 상자: 길 −8 (4 × 2) · 의심 +10")
	var e := _flat()
	e.audit.sun_note = true
	e.audit.start()
	_check(e.audit.questions()[0].ok, "진단서가 있으면 첫 질문은 저절로 좋은 답")
	var copy := AuditLogic.new(t)
	t.audit.sun_note = true
	t.audit.trap = "cleared"
	copy.load_dict(JSON.parse_string(JSON.stringify(t.audit.to_dict())))
	_check(copy.refugee_choice == "all" and copy.sun_note and copy.trap == "cleared", "저장")


func _test_territory_reasons() -> void:
	var t := _flat()
	t.day = t.rules.reason_cough_day
	_check(t.reasons.cough_due(t.day) and not t.reasons.cough_due(t.day - 1), "우물 옆 기침은 6일")
	_check(t.reasons.cough_auto() == "", "치료소가 없으면 고르기")
	t.reasons.choose_cough("ignore")
	_check(not t.reasons.cough_due(t.day) and t.book.people[0].memories.any(func(mm: Dictionary) -> bool: return int(mm.value) == -t.rules.reason_cough_mood), "무시한다: 기분 −3")
	var c := _flat()
	c.reasons.choose_cough("clinic")
	c.buildings.append({"uid": 9901, "id": "herb_hut", "pos": Vector2i(80, 80), "level": 1, "days_left": 0})
	var lines: Array[String] = []
	c.reasons.check_clinic_built(lines)
	_check(c.reasons.cough == "built" and lines.size() == 1 and c.book.people[0].memories.any(func(mm: Dictionary) -> bool: return String(mm.text) == "치료소가 생겼다"), "서두른 치료소가 완공되면 기분 +3")
	var h := _flat()
	h.buildings.append({"uid": 9902, "id": "herb_hut", "pos": Vector2i(80, 80), "level": 1, "days_left": 0})
	_check(h.reasons.cough_auto().contains("다행히 치료소"), "이미 치료소가 있으면 기분 +2")
	# 큰길 봉쇄
	var mk := _flat()
	_hut(mk, "shop", _spot_near(mk, "shop", Vector2i.ZERO))
	var md: int = mk.rules.market_days[1]
	mk.day = md
	var ml: Array[String] = []
	mk.reasons.start_day(md, ml)
	_check(mk.shop.festival_today() and mk.reasons.blockade == "", "⚑ 전엔 장날 그대로")
	mk.reasons.baron_seen = true
	mk.reasons.start_day(md, ml)
	_check(mk.reasons.blockade == "on" and not mk.shop.festival_today() and ml.any(func(l: String) -> bool: return l.contains("큰길을 막았")) and mk.reasons.road_todo().contains("검문소 대장"), "⚑ 뒤 첫 장날: 봉쇄 · 할 일 「큰길 열기」")
	_check(mk.reasons.open_road(md + 3) != "" and mk.reasons.road_todo() == "", "남작군을 밀어냄 → 길 열림")
	mk.day = md + 3
	ml.clear()
	mk.reasons.start_day(mk.day, ml)
	_check(mk.shop.festival_today() and mk.reasons.blockade == "done" and ml.any(func(l: String) -> bool: return l.contains("임시 장날")), "다음 날 임시 장날")
	mk.day = mk.rules.market_days[2]
	_check(mk.shop.festival_today(), "다음 장날은 그대로")
	# 유품
	var s := _flat()
	s.reasons.on_stage(2)
	s.reasons.on_stage(2)
	s.reasons.on_stage(5)
	_check(s.reasons.relic_queue.size() == 1 and s.reasons.relic_queue[0] == 2 and ResourceLoader.exists("res://data/scenes/%s.tres" % ReasonEvents.RELICS[2]) and ResourceLoader.exists("res://data/scenes/relic_sword.tres") and ResourceLoader.exists("res://data/scenes/relic_diary_last.tres"), "영주 집 2레벨 → 어머니의 일기 (한 번)")
	s.reasons.advise_defense()
	var copy := ReasonEvents.new(s)
	copy.load_dict(JSON.parse_string(JSON.stringify(mk.reasons.to_dict())))
	_check(copy.blockade == "done" and copy.baron_seen and s.reasons.defense_advice == "due", "저장 · 방어 권유")


## C-140: 창고 창 버리기 = Logistics.discard (넘친 물건 창과 같음) — 줄어듦 · 0 아래로 안 감 · 상한 표시는 그대로
func _test_storage_drop() -> void:
	var run := _field_run()
	var lg: Logistics = run.territory.logistics
	lg.set_total("stone", 25)
	var cap: int = lg.capacity("stone")
	lg.discard("stone", 10)
	_check(lg.stock("stone") == 15 and lg.capacity("stone") == cap, "버리기 10 → 15 (상한 그대로)")
	lg.discard("stone", 99)
	_check(lg.stock("stone") == 0 and lg.seen.has("stone"), "많이 버려도 0에서 멈춤 · 얻은 적 있는 자원은 칸이 남음 (흐린 칸)")

## C-139 · C-143 · C-150: 서장 표 20단계 · 지금 단계 줄 · 밤 단계 · 구출 → 브람 바로 동료 · 동행 · 숨 고르기 · 송곳니 → 서쪽만 끝 · 길드 · 보상 · 저장 · 건너뛰기
func _test_opening_quest() -> void:
	var table: OpeningTable = load(OpeningQuest.TABLE_PATH)
	var ids: Array = table.steps.map(func(s: Dictionary) -> String: return String(s.id))
	_check(ids == ["p_carpenter", "p_hut", "p_storage", "p_lumber", "p_interview", "p_worker", "p_canteen", "p_depart", "p_wolves", "p_alpha", "p_tracks", "p_rescue", "p_rest", "p_fang", "p_return1",
		"p_spoils", "p_equip", "p_edict", "p_farm", "p_guild"], "서장 표 20단계 (C-150 · C-206: 길 · 브람의 기술 · 브람 알기 없음 · 창고는 움막 뒤 · 2일 장비 · 칙령 먼저) %s" % [ids])
	_check(int(OpeningQuest.step_of("p_worker").reward.get("wood", 0)) == 15 and int(OpeningQuest.step_of("p_storage").reward.get("wood", 0)) == 10,
		"보상: 일할 손 나무 15 · 쌓아 둘 곳 나무 10")
	_check(table.steps.filter(func(s: Dictionary) -> bool: return bool(s.night)).size() == 8 and table.chapters.size() == 3, "밤 단계 8개 (2장만) · 장 3개")
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	var op: OpeningQuest = run.opening
	_check(op.active() and String(op.current(false).id) == "p_carpenter" and op.line(false).begins_with("서장 1/20 · 수다쟁이 목수"), "새 게임: 서장 1/20 · 수다쟁이 목수 (%s)" % op.line(false))
	for id: String in ["p_carpenter", "p_hut", "p_storage", "p_lumber", "p_interview", "p_worker", "p_canteen"]:
		op.done.append(id)
	_check(op.line(false).ends_with(OpeningQuest.WAIT_DUSK) and op.tick().is_empty(), "낮엔 밤 단계를 기다림 — 갈림길을 누르면 넘김 (%s)" % op.line(false))
	var night: NightMapLogic = run.make_night_map()
	_check(night.west_only and op.west_phase() and night.party_ids == ["lord"], "1밤: 서쪽만 · 영주 혼자")
	night.flags["opening:p_wolves"] = true
	night.flags["clue:west_tutorial:1"] = true
	var got: Array[Dictionary] = op.tick({"night": night})
	_check(got.size() == 3 and String(got[2].id) == "p_alpha", "밤: 출발 → 늑대 → 우두머리 차례로 (%d)" % got.size())
	night.flags["clue:west_tutorial:2"] = true
	night.flags["clue:west_tutorial:3"] = true
	op.tick({"night": night})
	var bram: String = op.bram_id()
	_check(op.bram == "joined" and bram != "" and run.hunter_slots() == 0 and run.hunter_cap() == 0 and run.hunter_party_ids() == [bram] and night.party_ids.has(bram) and night.bram_id == bram,
		"구출 → 브람은 바로 정식 동료 (C-204) · 길드가 없어도 이 밤부터 동행")
	_check(op.take_messages().any(func(l: String) -> bool: return l.contains("동행")) and String(op.current(true).id) == "p_rest", "다음: 숨 고르기")
	run.hp["lord"] = 10
	run.heal_party_floor_pct(50)
	var lord_max: int = Units.of("lord").at_level(run.levels.get("lord", 1)).max_hp
	_check(int(run.hp["lord"]) == ceili(lord_max * 0.5), "숨 고르기: HP를 최대의 50%%까지 (%d/%d)" % [int(run.hp["lord"]), lord_max])
	run.heal_party_floor_pct(30)
	_check(int(run.hp["lord"]) == ceili(lord_max * 0.5), "이미 넘으면 그대로")
	night.site = NightMapLogic.FANG_SITE
	op.tick({"night": night})
	_check(op.is_done("p_rest") and not op.is_done("p_fang"), "숨 고르기를 안 하고 송곳니 굴로 가면 「숨 고르기」는 그냥 완료")
	night.flags["slain:" + NightMapLogic.FANG_SITE] = true
	op.tick({"night": night})
	_check(op.is_done("p_fang") and op.reveal_pending, "송곳니 처치 → 지도 공개 표시")
	op.bram = "guest"
	op.tick()
	_check(op.bram == "joined" and run.hunter_list.size() == 1, "옛 저장의 영주 집 앞 브람 → 정식 동료 (C-204)")
	op.tick({"returned": true})
	run.field_flags["slain:" + NightMapLogic.FANG_SITE] = true
	_check(op.is_done("p_return1") and String(op.current(false).id) == "p_spoils", "돌아오면 3장 「첫 전리품」")
	_check(not op.west_phase() and op.active() and not run.make_night_map().west_only and run.hunter_party_ids() == [bram], "송곳니 뒤: 서쪽만 끝 (2일 밤 네 방향) · 서장 동안 브람은 계속 동행")
	op.note("spoils")
	op.tick()
	_check(String(op.current(false).id) == "p_equip", "전리품 → 「장비 장착」 (C-150: 2일 낮은 장비 · 칙령 먼저)")
	op.done.append_array(["p_equip", "p_edict"])
	_check(String(op.current(false).id) == "p_farm", "칙령 장착 → 바로 「곡식은 자라야 한다」 (C-206: 「브람 알기」 없음)")
	op.done.append("p_farm")
	_check(String(op.current(false).id) == "p_guild", "→ 「함께 나갈 자리」")
	var wood: int = run.territory.available("wood")
	_hut(run.territory, "hunters_guild", Vector2i(0, 0))
	op.tick()
	_check(op.bram == "joined" and op.bram_id() == bram and run.hunter_list.size() == 1 and String(run.hunter_list[0].name) == "브람" and String(run.hunter_list[0].job) == "archer" and int(run.hunter_list[0].star) == 2 and op.is_done("p_guild"),
		"길드가 생기면 「함께 나갈 자리」 끝 (브람은 그대로 ★2 궁수)")
	_check(not op.take_messages().any(func(l: String) -> bool: return l.contains("들어갑니다")), "입주 안내 줄 없음 (C-204)")
	_check(run.territory.available("wood") >= wood, "단계 보상 (자원)")
	var copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(copy.opening.done == op.done and copy.opening.bram == "joined" and copy.opening.bram_id() == op.bram_id(), "저장 → 불러오기: 서장 진행 · 브람")
	_check(op.number("p_storage") == 3 and op.number("p_rest") == 13 and op.number("p_fang") == 14 and op.number("p_edict") == 18 and op.number("p_guild") == 20, "단계 번호 (창고 3 · 숨 고르기 13 · 송곳니 14 · 칙령 18 · 길드 20)")
	op.done.assign(table.steps.map(func(s: Dictionary) -> String: return String(s.id)))
	_check(not op.active() and run.main_quest_stage() == 2, "20단계 끝 → 메인 퀘스트 ② (서장 끝)")
	var old := OpeningQuest.new(run)
	old.load_dict({"done": ["p_road", "p_party", "p_ambush", "p_skill", "p_carpenter"], "bram": ""})
	_check(old.done == (["p_carpenter"] as Array[String]) and String(old.current(false).id) == "p_hut", "옛 저장의 없어진 단계 (p_road · p_skill …)는 버리고 다음 안 한 단계부터")
	var skip := RunState.new(load("res://data/run/stage1_field.tres"))
	skip.start()
	skip.opening.skip()
	_check(not skip.opening.active() and not skip.make_night_map().west_only, "건너뛰면 서장 없음 (서쪽만 아님)")


## C-148 열림 사슬 (buildings.md 1장): 새 게임 4종 → 처음 얻은 것마다 2~4종 · 한 번 열리면 안 잠김 · 「다음 고리」 · 강철 업그레이드 · 저장 · 옛 저장 · 서장 안전장치
func _test_unlock_chain() -> void:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	var t: TerritoryLogic = run.territory
	var u: BuildUnlocks = t.unlocks
	var start: Array = u.opened.keys()
	start.sort()
	_check(start == ["canteen", "hovel", "lumber_yard", "quarry"], "새 게임: 움막 · 벌목장 · 채석장 · 식당만 (C-177 · 농장은 연구 「농사」 C-204, %s)" % [start])
	_check(t.build_lock("carpenter") == "" and t.build_lock("house") == "지하 연구실: 「주거 확장 I」 연구 뒤에 열립니다" and t.build_lock("well") == "돌을 처음 얻으면 열립니다",
		"건축소는 늘 열림 · 잠긴 칸은 조건 한 줄 (%s · %s)" % [t.build_lock("house"), t.build_lock("well")])
	_check(u.is_next(TerritoryLogic.building_data("flowerbed"), t) and not u.is_next(TerritoryLogic.building_data("house"), t) and not u.is_next(TerritoryLogic.building_data("brick_kiln")) and not u.is_next(TerritoryLogic.building_data("mana_grinder")),
		"회색 칸은 다음 고리만: 화단은 보이고 오두막 (연구, C-188) · 벽돌 가마 · 마석 연마소는 아직 안 보임")
	_check(u.is_next(TerritoryLogic.building_data("plaza")) and t.build_lock("plaza") == "승급 의식 뒤에 열립니다", "승급 것은 늘 회색으로 보임")
	_check(run.sync_unlocks().is_empty(), "시작 짐 (나무 35 · 돌 20)은 처음 얻은 것이 아님")
	# 서장 안전장치: 지금 단계가 지으라는 건물은 엶 (1장 p_hut … 움막은 이미 열림)
	run.opening.done.assign(["p_road", "p_carpenter", "p_hut", "p_lumber", "p_interview", "p_worker", "p_canteen", "p_depart", "p_wolves", "p_alpha", "p_tracks", "p_rescue", "p_rest", "p_fang", "p_return1", "p_spoils"])
	var forced: Array[String] = run.sync_unlocks()
	_check(forced.has("storehouse") and u.is_open("storehouse"), "서장 안전장치: 창고 단계가 되면 나무 전에도 창고가 열림 (%s)" % [forced])
	_check(not u.is_open("house"), "안전장치는 그 단계 건물만 (오두막은 그대로 잠김)")
	run.opening.skip()
	u.announce.clear()
	# 처음 얻은 것
	t.logistics.produce("wood", 1)
	var fresh: Array[String] = run.sync_unlocks()
	fresh.sort()
	_check(fresh == ["flowerbed"] and u.fresh.has("flowerbed"), "첫 나무 → 화단 (창고는 이미) · 「새로」 점 (%s)" % [fresh])
	_check(u.announce.size() == 1 and String(u.announce[0].sebas).contains("나무가 들어왔습니다"), "알림 한 묶음 + 세바스 한 줄")
	t.logistics.remove("wood", t.logistics.stock("wood"))
	run.sync_unlocks()
	_check(u.is_open("flowerbed"), "자원을 다 써도 다시 잠기지 않음")
	t.gain("stone", 1)
	_check(run.sync_unlocks().size() == 2, "첫 돌 (어디서든 같은 기록) → 우물 · 조각상")
	u.note("first_cook")
	_check(run.sync_unlocks().is_empty() and not u.is_open("forager_hut"), "식당 첫 요리로는 안 열림 (C-177)")
	_check(not u.is_next(TerritoryLogic.building_data("fishing_hut"), t) and t.build_lock("fishing_hut").begins_with("지하 연구실: 「낚시」"), "낚시터 · 사냥막 · 채집꾼 오두막: 지하 연구 「먹거리 · 사냥」 뒤 (지하실 전엔 회색 칸도 없음, C-180: %s)" % t.build_lock("fishing_hut"))
	while t.book.population() < 8:
		t.book.add(t.book.make("native"))
	_check(run.sync_unlocks().is_empty(), "영지민 8명으로는 안 열림 (C-180)")
	for id: String in ["forage", "fishing", "trapping"]:
		t.research.done[id] = true
	var food: Array[String] = run.sync_unlocks()
	food.sort()
	_check(food == ["fishing_hut", "forager_hut", "hunting_lodge"] and u.fresh.has("fishing_hut"), "연구 채집 · 낚시 · 덫 사냥 → 채집꾼 오두막 · 낚시터 · 사냥막 「새로」 (%s)" % [food])
	_check(u.announce.any(func(a: Dictionary) -> bool: return String(a.key) == "research:forage" and String(a.sebas).contains("인간은 많이 먹으니까요")), "세바스 한 줄은 채집 연구 때")
	for id: String in ["forage", "fishing", "trapping"]:
		t.research.done.erase(id)
	u.announce.clear()
	_check(not u.is_open("hunters_guild"), "사냥 건물은 첫 귀환 전엔 잠김")
	u.note("night_return")
	_check(run.sync_unlocks().size() == 2 and u.is_open("farm") and u.is_open("hunters_guild") and not u.is_open("sawmill"), "첫 밤 귀환 → 길드 · 농장 (기본 건물, C-320). 제재소는 연구로 (C-326)")
	t.buildings.append({"uid": 9001, "id": "storehouse", "pos": Vector2i(-100, -100), "days_left": 0, "level": 1, "assigned": "", "ruin": ""})
	# ② · ③ 재료 고리는 없어짐 (C-154): 창고 완공 · 첫 판자 · 마석 원석 · 철광석 10 · 강철 · 동료 2 · 송곳니로는 안 열림 → 지하 연구
	t.logistics.produce("plank", 1)
	t.items["mana_ore"] = 1
	t.logistics.produce("ore", 10)
	t.logistics.produce("steel", 1)
	run.hunter_list.append({"id": "x1"})
	run.hunter_list.append({"id": "x2"})
	run.field_flags["slain:" + OpeningQuest.FANG_SITE] = true
	run.sync_unlocks()
	var lab_ids: Array[String] = ["sawmill", "brick_kiln", "tax_office", "streetlamp", "mine", "smelter", "mana_grinder", "training_yard", "stable"]
	_check(not lab_ids.any(func(id: String) -> bool: return u.is_open(id)), "재료 · 사건으로는 ② · ③ 건물이 안 열림 (연구로, C-154)")
	_check(["hovel", "lumber_yard", "quarry", "canteen", "storehouse", "farm", "hunters_guild"].all(func(id: String) -> bool: return u.is_open(id)) and TerritoryLogic.building_data("smithy").unlock_by == "fang", "기본 건물은 연구 없이 (대장간은 송곳니를 이기면, C-320)")
	_check(t.build_lock("brick_kiln") == "지하 연구실: 「가마」 연구 뒤에 열립니다", "잠긴 까닭 = 그 연구 (%s)" % t.build_lock("brick_kiln"))
	_check(not u.is_next(TerritoryLogic.building_data("brick_kiln"), t), "지하실이 열리기 전엔 회색 칸도 안 보임")
	t.research.open_cellar(t)
	_check(not u.is_next(TerritoryLogic.building_data("brick_kiln"), t), "앞 연구 (목공)가 안 끝난 가마는 아직 안 보임")
	t.research.done["woodwork"] = true
	_check(u.is_next(TerritoryLogic.building_data("brick_kiln"), t) and run.sync_unlocks() == (["sawmill"] as Array[String]), "「목공」 끝 → 제재소가 열리고 벽돌 가마가 회색 칸으로 (C-326)")
	t.research.done["kiln"] = true
	_check(run.sync_unlocks() == (["brick_kiln"] as Array[String]), "연구 「가마」 끝 → 벽돌 가마")
	_check(u.announce.any(func(a: Dictionary) -> bool: return String(a.key) == "research:kiln"), "알림은 연구 키로 (화면은 「연구 끝」 줄이 대신)")
	# 강철 업그레이드 (C-154: 연구 「제련」 뒤)
	t.buildings.append({"uid": 9005, "id": "storehouse", "pos": Vector2i(-100, -100), "days_left": 0, "level": 2, "assigned": "", "ruin": ""})
	var store: Dictionary = t.buildings[-1]
	_check(t.upgrade_cost(store).get("steel", 0) == 2, "창고 3레벨 강철 2")
	_rich(t)
	t.stage = 2
	var forge: Dictionary = _put_building(t, "smithy", Vector2i(-120, -120))
	_check(t.upgrade_block_reason(int(forge.uid)) == "지하 연구실: 「제련」 연구 뒤에 열립니다", "제련 전엔 강철 업그레이드 (대장간 2레벨)를 못 함 (%s)" % t.upgrade_block_reason(int(forge.uid)))
	t.research.done["smelting"] = true
	_check(not t.upgrade_block_reason(int(forge.uid)).contains("제련"), "제련 뒤엔 다음 조건으로 (%s)" % t.upgrade_block_reason(int(forge.uid)))
	t.buildings.erase(forge)
	t.research.done["store_big"] = true  # 대형 창고 연구 (C-191)
	_check(t.upgrade_block_reason(int(store.uid)).begins_with("영지민 30명"), "대형 창고 연구 뒤엔 다음 조건 「영지민 30」 (C-184 · C-191) (%s)" % t.upgrade_block_reason(int(store.uid)))
	var lifted: Array[String] = run.sync_unlocks()
	_check(lifted.has("smelter") and not lifted.has("big_house") and lifted.has("plaza") and lifted.has("lord_statue"), "제련 → 제련소 · 승급 (2단계) → 광장 · 영주의 동상 (대저택은 연구로, %s)" % [lifted])
	t.stage = 1
	t.buildings.append({"uid": 9002, "id": "herb_hut", "pos": Vector2i(-120, -120), "days_left": 0, "level": 2, "assigned": "", "ruin": ""})
	_check(run.sync_unlocks().has("hospital"), "치료소 2레벨 → 병원 · 목욕탕")
	_check(not u.stage_line, "승급 진행 줄은 대장간 전엔 없음")
	t.buildings.append({"uid": 9003, "id": "smithy", "pos": Vector2i(-140, -140), "days_left": 0, "level": 1, "assigned": "", "ruin": ""})
	run.sync_unlocks()
	_check(u.stage_line, "대장간 첫 완공 → 승급 진행 줄")
	# 저장
	var d: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	var back := TerritoryLogic.from_dict(t.map, t.rules, d)
	_check(back.unlocks.opened.size() == u.opened.size() and back.unlocks.got.has("plank") and int(back.unlocks.peak.get("ore", 0)) >= 10 and back.unlocks.stage_line, "저장: 열린 건물 · 처음 얻은 것 · 최대치")
	# 옛 저장 (C-148 전): 5일 → 그때 지을 수 있던 건물이 하나도 안 잠김
	d.erase("unlocks")
	d["day"] = 5
	d["first_days"] = true
	d["stage"] = 1
	var old := TerritoryLogic.from_dict(t.map, t.rules, d)
	_check(old.build_lock("smithy") == "" and old.build_lock("gallows") == "" and old.build_lock("stable") == "" and old.build_lock("tax_office") == "", "옛 저장 5일: 대장간 · 교수대 · 마구간 · 징세소 열림")
	_check(not old.unlocks.is_open("smelter") or old.buildings.any(func(b: Dictionary) -> bool: return b.id == "smelter"), "옛 저장 1단계: 2차 생산은 옛 규칙대로 (있는 건물만)")
	d["day"] = 2
	var early := TerritoryLogic.from_dict(t.map, t.rules, d)
	_check(early.build_lock("farm") == "" and early.build_lock("flowerbed") == "" and early.build_lock("herb_hut") == "" , "옛 저장 2일: 감찰 전 건물 · 화단 열림 · 지금 있는 건물 (치료소)도 열림")
	_check(BuildUnlocks.josa("돌", "을", "를") == "돌을" and BuildUnlocks.josa("나무", "을", "를") == "나무를", "조사: 돌을 · 나무를")


## C-154 지하 연구실 (territory.md 지하실 지도 · research.csv): 세바스 혼자 · 한 번에 하나 · 앞 칸 하나 · 재료는 시작 때 · 영지 시계 그대로
func _test_research() -> void:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.opening.skip()
	var t: TerritoryLogic = run.territory
	var r: ResearchLogic = t.research
	var hours: int = 0
	for id: String in ResearchLogic.order():
		hours += ResearchLogic.data(id).hours
	_check(ResearchLogic.all().size() == 51 and ResearchLogic.order()[0] == "woodwork" and ResearchLogic.data("mana") == null and ResearchLogic.data(ResearchLogic.order()[-1]).row == 7 and hours == 870,
		"1막 연구 나무 51칸 (대장간 3칸 C-280 · 피 9칸 C-201 · 먹거리 4칸 C-180 · C-204 · 주거 10칸 C-188 · 장사 C-189 · 창고 C-191) · 7줄 · 870시간 (C-334), 「마력」 없음 (C-170, %d시간)" % hours)
	var lv1_ok: bool = ResearchLogic.order().all(func(id: String) -> bool: var d: ResearchData = ResearchLogic.data(id); return d.lab_level != 1 or id == "farming" or (d.hours >= 4 and d.hours <= 12))
	var no_shorter: bool = ResearchLogic.order().all(func(id: String) -> bool: return Array(ResearchLogic.data(id).parents).all(func(p: String) -> bool: return ResearchLogic.data(p) == null or ResearchLogic.data(p).hours <= ResearchLogic.data(id).hours))
	_check(ResearchLogic.data("farming").hours == 2 and lv1_ok and no_shorter, "연구 시간 (C-334): 농사 2시간 · 농사를 뺀 1레벨 칸 4 ~ 12시간 · 앞 칸보다 짧은 칸 없음")
	var first_ok: bool = ResearchLogic.order().all(func(id: String) -> bool: var d: ResearchData = ResearchLogic.data(id); return d.hours > 6 or not (d.cost.has("faded_scripture") or d.cost.has("ore_husk") or d.cost.has("realm_mark")))
	_check(first_ok and ["mine_shaft", "care", "trade"].all(func(id: String) -> bool: return int(ResearchLogic.data(id).cost.get("realm_mark", 0)) == 1), "1단계 연구는 서 · 동 재료만 · 갱도 · 돌봄 · 장사는 경계의 표식 1")
	_swap(t, r)
	_check(ResearchLogic.data("forage").lane == "food" and ResearchLogic.data("farming").parents.is_empty() and int(ResearchLogic.data("farming").effect.get("yield_farm", 0)) == 25 and ResearchLogic.data("forage").parents.has("farming") and ResearchLogic.data("trapping").opens_building[0] == "hunting_lodge" and ResearchLogic.data("horses").parents.has("trapping"),
		"먹거리 갈래: 농사 (곡식 +25%, C-320) → 채집 → 낚시 → 덫 사냥 (사냥막) → 말 다루기 (C-180)")
	_check(not TerritoryLogic.buildable_list(9).any(func(d: BuildingData) -> bool: return d.id == "mana_plant") and TerritoryLogic.building_data("mana_plant") != null, "마력 발전소: 짓기 목록에 없음 (데이터는 남음, 지은 건물은 그대로)")
	_check(ResearchLogic.opens_text("temper") == "장비 강화 +1 ~ +3" and ResearchLogic.finish_line("temper") == "연구 끝: 담금질 — 대장간: 장비 강화 +1 ~ +3" and Array(ResearchLogic.data("steel_forge").parents) == ["smelting"] and Array(ResearchLogic.data("rune_etch").parents) == ["steel_forge"],
		"대장간 연구 셋: 여는 것 · 끝 알림 · 앞 칸 (C-280)")
	var old_r := ResearchLogic.new()
	old_r.load_dict({"open": true, "level": 2, "done": ["mana_cut", "alchemy", "mana"], "current": "mana", "left_min": 100.0})
	_check(old_r.current == "" and not ResearchLogic.order().any(func(id: String) -> bool: return old_r.available(id) and ResearchLogic.data(id).parents.has("mana_cut") and ResearchLogic.data(id).parents.has("alchemy")), "옛 저장: 하던 「마력」은 멈춤 · 마석 깎기 · 연금술 다음 고리 없음")
	_check(not r.open and not r.available("woodwork"), "지하실이 열리기 전엔 연구 없음")
	r.open_cellar(t)
	_check(r.available("woodwork") and not r.available("kiln"), "처음 칸만 「연구 가능」")
	t.wood = 0
	t.logistics.remove("wood", t.logistics.stock("wood"))
	_check(not r.can_start(t, "woodwork") and not r.start(t, "woodwork"), "재료 (나무 10)가 모자라면 회색 · 안 눌림")
	t.gain("wood", 15)
	_check(r.can_start(t, "woodwork") and r.start(t, "woodwork") and t.amount_of("wood") == 5 and r.current == "woodwork", "「연구하기」 → 재료를 한꺼번에 냄 (나무 15 → 5)")
	r.done["kiln"] = false
	r.done.erase("kiln")
	_check(not r.can_start(t, "woodwork"), "한 번에 하나 (지금 연구 중)")
	var m0: int = t.minute
	t.work_until(m0 + 239)
	_check(r.current == "woodwork" and r.progress() > 0.99, "4시간에서 1분 모자라면 아직 (%.3f)" % r.progress())
	t.take_events()
	t.work_until(m0 + 240)
	_check(r.done.has("woodwork") and r.current == "" and t.take_events().has("연구 끝: 목공 — 새 건물: 제재소"), "4시간 → 연구 끝 · 사건 기록")
	_check(r.effect("yield_sawmill") == 0 and ResearchLogic.opens_text("woodwork") == "제재소" and r.announce == (["woodwork"] as Array[String]), "목공은 제재소를 엶 (판자 +25%는 없음, C-326) · 화면 알림 하나")
	_check(r.available("kiln") and r.available("ledger") and r.available("millstone") and not r.available("care"), "목공 끝 → 가마 · 셈 · 맷돌 「연구 가능」 (돌봄은 아직)")
	r.done["kiln"] = true
	_check(r.available("care") and not r.available("tavern"), "모이는 칸: 앞 칸 하나만 끝나도 (가마 ✓ → 돌봄 ○ · 주막은 셈 · 맷돌 중 하나가 있어야)")
	r.done["mine_shaft"] = true
	r.done["bellows"] = true
	_check(not r.available("smelting") and ResearchLogic.data("smelting").lab_level == 2, "5줄 (제련)은 무너진 벽을 치워야")
	_rich(t)
	_check(t.stage == 1 and not r.available(ResearchLogic.EXPAND) and r.level == 1, "영지 1단계엔 「지하실 증축」이 잠김 (C-331)")
	var opens: Dictionary = {}
	for line: Array in t.stage_opens():
		opens[line[0]] = line[1]
	_check(["광장", "영주의 동상", "망루", "영주의 연회장 (설계도 필요)"].all(func(n: String) -> bool: return String(opens["새 건물"]).contains(n)) and not String(opens["새 건물"]).contains("교리당"), "2단계에 열리는 것: 건물 (%s)" % opens["새 건물"])
	_check(String(opens["지하 연구"]).contains("23칸") and opens["영주 식사"] == "하루 피 3 → 5", "2단계에 열리는 것: 연구 23칸 · 식사 (%s)" % opens["지하 연구"])
	t.stage = 2
	_check(t.stage_opens().is_empty(), "2단계부터는 목록 없음 (3단계 몫은 안 정함)")
	var old_wall := ResearchLogic.new()
	old_wall.load_dict({"open": true, "level": 2, "done": ["bellows"]})
	t.stage = 1
	_check(old_wall.level == 2 and old_wall.done.has(ResearchLogic.EXPAND) and old_wall.available("smelting"), "옛 저장: 1단계에 이미 치운 벽은 그대로 · 연구도 그대로")
	t.stage = 2
	r.stage = 2
	_check(r.available(ResearchLogic.EXPAND) and not r.available("smelting"), "2단계 → 「지하실 증축」 가능 · 뒤쪽 칸은 아직")
	var expand_cost: Dictionary = ResearchLogic.data(ResearchLogic.EXPAND).cost  # 금화 40 · 나무 30 · 돌 40 · 벽돌 10 (C-334)
	for key: String in expand_cost:
		t.gain(key, int(expand_cost[key]))
	_check(r.start(t, ResearchLogic.EXPAND), "「지하실 증축」 시작 (%s)" % [expand_cost])
	r.advance(t, 12 * 60.0)
	_check(r.level == 2 and r.available("smelting") and t.take_events().any(func(e: String) -> bool: return e.contains("지하실 증축")), "12시간 뒤 벽이 치워짐 · 연구대 2레벨 · 제련 「연구 가능」 (C-331)")
	# 네 번째 칸부터 승급 뒤
	_check(ResearchLogic.order().all(func(id: String) -> bool: var d: ResearchData = ResearchLogic.data(id); return d.lane == "blood" or (d.step >= 4) == (d.lab_level >= 2)), "연구 창 세 번째 칸까지 1레벨 · 네 번째 칸부터 2레벨 (피 갈래 빼고)")
	var probe := ResearchLogic.new()
	probe.open = true
	for id: String in ResearchLogic.order():
		if ResearchLogic.data(id).lab_level == 1 and id != ResearchLogic.EXPAND:
			probe.done[id] = true
	_check(not ResearchLogic.order().any(func(id: String) -> bool: return probe.available(id)), "1단계 연구를 다 끝내도 승급 전엔 다음 칸이 안 열림")
	probe.stage = 2
	_check(ResearchLogic.order().filter(func(id: String) -> bool: return probe.available(id)) == [ResearchLogic.EXPAND], "승급하면 「지하실 증축」 하나만 가능")
	probe.expand()
	_check(["store_big", "bellows", "checkup", "guestroom", "sparring", "trapping", "masonry", "inn_2", "smelting", "healing_prayer"].all(func(id: String) -> bool: return probe.available(id)), "증축하면 대형 창고 등 · 제련 · 치유의 기도가 바로 가능")
	for id: String in ResearchLogic.order():
		if ResearchLogic.data(id).need_stage < 3:
			probe.done[id] = true
	var last: Array = ["deep_vein", "bloodletter", "full_moon_hunt", "noble", "blood_jar_3", "blood_altar_3", "ash_furnace_3"]
	_check(not last.any(func(id: String) -> bool: return probe.available(id)), "3단계 연구 일곱은 2단계에 잠김")
	probe.stage = 3
	_check(last.all(func(id: String) -> bool: return probe.available(id)) and probe.effect("yield_smelter") == 0, "3단계면 일곱 다 가능")
	for id: String in last:
		probe.done[id] = true
	_check(probe.effect("yield_smelter") == 25 and probe.effect("yield_mine") == 25 and probe.effect("clinic_checkup_plus") == 3 and probe.effect("night_party_max_hp_pct") == 20, "3단계 연구 효과: 광산 · 제련소 +25% · 사혈 합계 +3명 · 파티 HP 합계 +20%")
	# 밤 (사냥 · 잠) 동안은 영지 시계대로 한꺼번에 · 두 번 세지 않음
	t.items["beast_sinew"] = 0
	t.gain("beast_sinew", 5)  # 맷돌 = 금화 10 · 돌 10 · 짐승 힘줄 5 (C-334)
	t.gold = maxi(t.gold, 10)
	t.stone = maxi(t.stone, 10)
	t.work_until(1100)
	_check(r.start(t, "millstone"), "저녁에 「맷돌」 (5시간) 시작")
	r.left_min = 720.0  # 밤을 넘기게
	t.advance_day()
	t.start_day()
	_check(r.current == "millstone" and absf(r.left_min - (720.0 - (1440 - 1100))) < 0.5, "밤새 06:00까지 340분만 (남은 %.0f분)" % r.left_min)
	t.night_work()
	t.start_day()
	_check(absf(r.left_min - 380.0) < 0.5, "night_work · start_day를 또 불러도 두 번 안 셈")
	# 효과
	var clinic: Dictionary = {"uid": 9301, "id": "herb_hut", "pos": Vector2i(-160, -160), "days_left": 0, "level": 1, "assigned": "", "ruin": ""}
	t.buildings.append(clinic)
	var slots0: int = t.rules.checkup_slots[0] + r.effect("clinic_checkup_plus")
	r.done["checkup"] = true
	_check(r.effect("clinic_checkup_plus") == 1 and t.rules.checkup_slots[0] + r.effect("clinic_checkup_plus") == slots0 + 1, "사혈 요령 → 치료소 사혈 정원 +1")
	_check(t.upgrade_block_reason(9301) == "지하 연구실: 「치유의 기도」 연구 뒤에 열립니다", "치료소 2레벨은 「치유의 기도」 뒤 (%s)" % t.upgrade_block_reason(9301))
	# 지하실 시설 (C-201)
	var cap0: int = t.blood_cap()
	_check(t.stage == 2 and r.stage == 2 and r.facility_level("jar") == 0 and r.available("blood_jar") and not r.available("blood_altar") and not r.available("ash_furnace"), "피 항아리는 처음 칸 · 제단 · 소각로는 그 뒤")
	r.done["blood_jar"] = true
	_check(t.blood_cap() == cap0 + 50 and r.available("blood_altar") and r.available("blood_jar_2") and r.available("ash_furnace"), "피 항아리 → 피 상한 +50 · 다음 칸이 열림")
	r.done["blood_jar_2"] = true
	_check(t.blood_cap() == cap0 + 100 and r.facility_level("jar") == 2 and not r.available("blood_jar_3"), "큰 피 항아리 +100 · 저수조는 영지 3단계부터")
	t.stage = 3
	_check(r.available("blood_jar_3"), "영지 3단계 → 피의 저수조 「연구 가능」")
	r.done["blood_jar_3"] = true
	_check(t.blood_cap() == cap0 + 100 + 150, "피의 저수조 +150 (3단계 상한 300 + 150)")
	t.stage = 2
	r.level = 1
	_check(not r.available("ash_furnace"), "벽을 치우기 전엔 소각로 연구 못 함")
	r.level = 2
	_check(ResearchLogic.finish_line("blood_altar") == "연구 끝: 피의 제단 — 지하실: 영주 각성 1단계까지", "연구 끝 줄: 지하실 시설")
	r.done["moon_hunt"] = true
	_check(r.effect("night_party_max_hp_pct") == 10, "달밤 사냥 → 밤 파티 최대 HP +10%")
	# 저장
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.research.stage == 2 and copy.research.facility_level("jar") == 3 and copy.blood_cap() == t.blood_cap(), "저장: 시설 · 피 상한 · 연구실의 영지 단계")
	_check(copy.research.open and copy.research.level == 2 and copy.research.done.has("woodwork") and copy.research.current == "millstone" and absf(copy.research.left_min - r.left_min) < 0.01, "저장: 열림 · 레벨 · 끝난 칸 · 지금 연구 · 남은 분")
	# 옛 저장 (C-154 전): 열려 있는 건물을 여는 연구는 끝난 것으로 (+ 앞 칸)
	var d: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	d.erase("research")
	d.unlocks.opened = ["hovel", "canteen", "lumber_yard", "quarry", "sawmill", "brick_kiln", "smithy"]
	d.unlocks.got = ["wood", "stone"]  # 강철을 만든 옛 저장이면 「제련」도 끝난 것으로 (강철 업그레이드가 열려 있었음)
	var old := TerritoryLogic.from_dict(t.map, t.rules, d)
	var got: Array = old.research.done.keys()
	got.sort()
	_check(got == ["kiln", "woodwork"] and not old.research.open, "옛 저장: 벽돌 가마 → 목공 · 가마 끝 (지하실은 런이 엶, %s)" % [got])


## 방향 재료 바꾸기 (C-320): 남는 것 2 → 모자란 것 1, 이 연구에 쓸 몫은 남김
func _swap(t: TerritoryLogic, r: ResearchLogic) -> void:
	var had: Dictionary = {}
	for mat: String in ResearchLogic.SWAP_MATS:
		had[mat] = t.amount_of(mat)
		t.logistics.remove(mat, int(had[mat]))
	t.gain("beast_sinew", 7)
	t.gain("ledger_scrap", 1)
	_check(r.swap_offer(t, "mine_shaft") == {"want": "ledger_scrap", "pay": {"beast_sinew": 2}} and r.swap(t, "mine_shaft") and t.amount_of("ledger_scrap") == 2 and t.amount_of("beast_sinew") == 5, "힘줄 7 · 쪽지 1 → 힘줄 2로 쪽지 1")
	_check(r.swap_offer(t, "mine_shaft").is_empty() and not r.swap(t, "mine_shaft"), "쓸 몫 (힘줄 5)은 안 건드림")
	_check(r.swap_offer(t, "woodwork").is_empty(), "방향 재료가 안 드는 연구는 없음")
	for mat: String in ResearchLogic.SWAP_MATS:
		t.logistics.remove(mat, t.amount_of(mat))
		t.gain(mat, int(had[mat]))


## C-191: 낚시터 7×7 (옛 저장은 빈자리로) · 일 배정은 지금 자리에서 걷기 · 장식을 뺀 건물 3레벨 (이름 · 효과) · 중형 · 대형 창고 연구
func _test_levels_all() -> void:
	var t := _flat()
	t.rules.migrate_per_day = 0
	# 일 배정: 지금 서 있는 자리에서
	t.book.people.clear()
	var p: Dictionary = t.book.make("migrant", "human", {"gender": "m"})
	t.book.next_id += 1
	t.book.people.append(p)
	_plain(t)
	var a: Dictionary = _put_building(t, "lumber_yard", Vector2i(2, 2))
	var b: Dictionary = _put_building(t, "quarry", Vector2i(32, 2))
	t.book.set_job(p, "gather", a.uid)
	for i in 80:
		t.logistics.tick()
	var key: String = "p:%d" % int(p.id)
	var at: Vector2i = t.logistics.agents[key].cell
	_check(at == t.logistics.door(int(a.uid)), "벌목장 앞에서 일하는 중 (%s)" % at)
	t.book.set_job(p, "gather", b.uid)
	t.logistics.tick()
	var now: Vector2i = t.logistics.agents[key].cell
	_check(int(t.logistics.agents[key].home) == int(b.uid) and Vector2(now - at).length() <= 4.0, "채석장으로 옮기면 영주 집이 아니라 서 있던 자리에서 출발 (%s → %s)" % [at, now])
	for i in 6:
		t.logistics.tick()
	at = t.logistics.agents[key].cell
	t.book.set_job(p, "", 0)
	t.logistics.tick()
	_check(t.logistics.agents.has(key) and t.logistics.agents[key].kind == "home" and Vector2(t.logistics.agents[key].cell - at).length() <= 4.0, "일을 빼면 서 있던 자리에서 걸어 돌아감")
	at = t.logistics.agents[key].cell
	t.book.set_job(p, "gather", a.uid)
	t.logistics.tick()
	_check(t.logistics.agents[key].kind == "seat" and Vector2(t.logistics.agents[key].cell - at).length() <= 4.0, "돌아가던 길에 다시 일을 주면 그 자리에서 (%s)" % t.logistics.agents[key].cell)
	# 모든 건물 3레벨 · 장식은 레벨 없음
	var bad: Array[String] = []
	for file in DirAccess.get_files_at("res://data/buildings/"):
		var data: BuildingData = load("res://data/buildings/" + file.trim_suffix(".remap"))
		if data.proto and not data.castle_part and not data.ruin_only:
			var names: Array = t.rules.level_names.get(data.id, [])
			if data.category == "decor" or data.id == "donor_fountain":
				if data.max_level != 1:
					bad.append(data.id)
			elif data.max_level != 3 or (data.beds == 0 and (names.size() != 3 or (names[0] != data.display_name and data.id != "portal"))):
				bad.append(data.id)
	_check(bad.is_empty(), "장식 · 피의 분수 = 레벨 없음, 나머지는 3레벨 + 단계 이름 3개 (%s)" % [bad])
	_check(t.home_name({"id": "farm", "level": 3}) == "대농장" and t.level_rows({"id": "tax_office"}, 3)[-1].value == "×1.5" and t.level_rows({"id": "watchtower"}, 2)[0].value == "HP 45%" and t.level_rows({"id": "portal"}, 3)[0].value == "5번", "단계 이름 · 효과 한 줄")
	_check(t.upgrade_block_reason(int(_put_building(t, "plaza", Vector2i(2, 28)).uid)) == "업그레이드 없음", "광장(장식)은 업그레이드 없음")
	# 효과
	var minutes: float = t.logistics.produce_minutes(a)
	a.level = 3
	_check(is_equal_approx(t.logistics.produce_minutes(a), minutes / 1.4), "벌목장 3레벨: 한 사람 생산 ×1.4 (C-194)")
	# 일하는 칸 (C-194): 2 · 3 · 4 (1명짜리 생산 건물은 1 · 2 · 2, 주인 건물은 늘 1)
	var seats: Callable = func(id: String) -> Array:
		var bd: BuildingData = TerritoryLogic.building_data(id)
		return [bd.slots(bd.slot_kind(), 1), bd.slots(bd.slot_kind(), 2), bd.slots(bd.slot_kind(), 3)]
	for id: String in ["canteen", "farm", "lumber_yard", "quarry", "mine", "forager_hut", "smelter", "mana_grinder", "alchemy_lab", "bakery", "carpenter"]:
		_check(seats.call(id) == [2, 3, 4], "%s 칸 2 · 3 · 4 (%s)" % [id, seats.call(id)])
	for id: String in ["fishing_hut", "mill", "smokehouse", "sawmill", "brick_kiln"]:
		_check(seats.call(id) == [1, 2, 2], "%s 칸 1 · 2 · 2 (%s)" % [id, seats.call(id)])
	_check(seats.call("smithy") == [1, 1, 1] and is_equal_approx(t.level_step("hospital"), 0.5) and is_equal_approx(t.level_step("farm"), 0.2), "주인 건물은 칸 1 그대로 · 배율도 그대로")
	# 옛 저장: 농장에 3명 → 2명, 한 명은 노는 영지민
	var three := _flat()
	while three.book.people.size() < 4:
		three.book.add_new(1, "rescued")
	var old_farm: Dictionary = _put_building(three, "farm", Vector2i(2, 2))
	for i in 3:
		three.book.people[i].job_pref = "food"
		three.book.people[i].work_pref = int(old_farm.uid)
	var three_d: Dictionary = three.to_dict()
	three_d.erase("c194")
	var three_new := TerritoryLogic.from_dict(three.map, three.rules, three_d)
	_check(three_new.book.sent_to(int(old_farm.uid)).size() == 2, "옛 저장: 농장 3명 → 2명 (%d)" % three_new.book.sent_to(int(old_farm.uid)).size())
	var tax: Dictionary = _put_building(t, "tax_office", Vector2i(10, 2))
	t.book.set_job(p, "tax", tax.uid)
	var one: float = float(t.daily_yield(tax).get("gold", 0.0))
	tax.level = 3
	_check(one > 0.0 and is_equal_approx(float(t.daily_yield(tax).gold), one * 1.5), "징세소 3레벨: 세금 ×1.5 (%.2f → %.2f)" % [one, float(t.daily_yield(tax).gold)])
	var mood: int = t.book.mood(p)
	_put_building(t, "well", Vector2i(16, 2)).level = 3
	_check(t.book.mood(p) == mood + 4, "우물 3레벨: 기분 +4 (%d → %d)" % [mood, t.book.mood(p)])
	var fence: Dictionary = _put_building(t, "fence", Vector2i(14, 18))
	_check(not t.defense_counts().has("fence_lv"), "1레벨 울타리는 레벨 표시 없음")
	fence.level = 3
	_check(int(t.defense_counts().get("fence_lv", 0)) == 3, "방어선은 가장 높은 레벨을 넘김")
	var count: Callable = func(prep: Dictionary) -> Array: return HuntersLogic.waves(t.rules, 1, 0, prep).map(func(w: Dictionary) -> int: return w.enemies.size())
	var base: Array = count.call({})
	_check(count.call({"gate": 1}) == [base[0] - 1, base[1], base[2]] and count.call({"gate": 3}) == [base[0] - 1, base[1] - 1, base[2] - 1], "바리케이드 1 · 3레벨: 1웨이브 · 세 웨이브 적 −1")
	# 창고 연구
	var u := _flat()
	_rich(u)
	u.stage = 2
	var store: Dictionary = _put_building(u, "storehouse", Vector2i(2, 2))
	_check(u.upgrade_block_reason(int(store.uid)) == "지하 연구실: 「중형 창고」 연구 뒤에 열립니다", "중형 창고는 연구 뒤 (%s)" % u.upgrade_block_reason(int(store.uid)))
	u.research.done["store_mid"] = true
	_check(u.upgrade_block_reason(int(store.uid)) == "", "연구 「중형 창고」 뒤 올릴 수 있음")
	store.level = 2
	_check(u.upgrade_block_reason(int(store.uid)).contains("대형 창고"), "대형 창고도 연구 뒤 (%s)" % u.upgrade_block_reason(int(store.uid)))
	# 옛 저장: 2×4 낚시터가 옆 건물과 겹치게 커짐 → 가까운 빈자리 · 올려 둔 창고의 연구는 끝
	u.research.done.clear()
	var hut: Dictionary = _put_building(u, "fishing_hut", Vector2i(10, 2))
	_put_building(u, "well", Vector2i(12, 2))
	var gate: Dictionary = _put_building(u, "castle_gate", Vector2i(30, 30))
	var d: Dictionary = JSON.parse_string(JSON.stringify(u.to_dict()))
	d.erase("c191")
	var old := TerritoryLogic.from_dict(u.map, u.rules, d)
	var grown: Dictionary = old.by_uid(int(hut.uid))
	var area := Rect2i(grown.pos, Vector2i(7, 7))
	var hits: int = old.buildings.filter(func(x: Dictionary) -> bool: return x.uid != grown.uid and area.intersects(Rect2i(x.pos, TerritoryLogic.building_data(x.id).size))).size()
	_check(TerritoryLogic.building_data("fishing_hut").size == Vector2i(7, 7) and hits == 0 and grown.pos != hut.pos and Vector2(grown.pos - hut.pos).length() < 12.0, "옛 저장: 커진 낚시터는 겹치지 않는 가까운 자리로 (%s → %s)" % [hut.pos, grown.pos])
	_check(old.research.done.has("store_mid") and not old.research.done.has("store_big"), "옛 저장: 2레벨 창고 → 「중형 창고」 연구 끝")
	_check(not old.by_uid(int(gate.uid)).is_empty(), "바리케이드는 저장 → 불러오기 뒤에도 남음")
	var again := TerritoryLogic.from_dict(u.map, u.rules, JSON.parse_string(JSON.stringify(old.to_dict())))
	_check(again.by_uid(int(hut.uid)).pos == grown.pos, "한 번만 옮김")


## C-188 집 4종 × 3단계 (buildings.md 2-1장): 주거 연구를 순서대로 · 단계 값 · 숙련공 · 같이 사는 집 · 유지비 · 효율 · 의심 · 자는 사람 · 옛 저장
func _test_home_tiers() -> void:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	var t: TerritoryLogic = run.territory
	var r: ResearchLogic = t.research
	# 연구실은 2일 06:00 (서장 중이어도)
	_check(run.opening.active() and not run.cellar_due(), "1일: 연구실 닫힘")
	t.day = 2
	_check(run.cellar_due() and run.cellar_scene_due(), "2일 06:00: 서장 중이어도 연구실이 열림 (「관과 책상」)")
	r.open_cellar(t)
	# 순서대로: 앞 칸이 끝나야 다음 칸
	_check(r.available("home_expand_1") and not ["home_improve_1", "mass_housing", "home_improve_2", "inn_1", "masonry"].any(func(id: String) -> bool: return r.available(id)), "주거 갈래는 주거 확장 I부터")
	var chain: Array[Array] = [["home_expand_1", "home_improve_1"], ["home_improve_1", "home_improve_2"], ["home_improve_2", "masonry"], ["masonry", "fine_home"],
		["home_expand_1", "mass_housing"], ["mass_housing", "inn_1"], ["inn_1", "inn_2"], ["inn_2", "luxury"], ["luxury", "noble"]]
	_check(chain.all(func(c: Array) -> bool: return ResearchLogic.data(String(c[1])).parents == PackedStringArray([String(c[0])])), "앞 칸은 하나씩, 한 줄로 이어짐")
	_check(t.build_lock("house") != "" and t.build_lock("dormitory") != "" and t.build_lock("big_house") != "" and t.build_lock("hovel") == "", "처음엔 움막만")
	r.done["home_expand_1"] = true
	run.sync_unlocks()
	_check(t.build_lock("house") == "" and t.build_lock("dormitory") != "", "주거 확장 I → 오두막만")
	_check(ResearchLogic.finish_line("home_improve_1") == "연구 끝: 주거 개선 I — 집 올리기: 움막 → 판자집", "올리기 연구는 무엇이 오르는지 알림")
	t.unlocks.open_all()
	_rich(t)
	var homes: Dictionary = {}
	var n: int = 0
	for id: String in ["hovel", "house", "dormitory", "big_house"]:
		homes[id] = {"uid": 9101 + n, "id": id, "pos": Vector2i(-80 - 20 * n, -80), "days_left": 0, "level": 1, "assigned": "", "ruin": ""}
		t.buildings.append(homes[id])
		n += 1
	t.stage = 3
	var needs: Dictionary = {"hovel": ["home_improve_1", "masonry"], "house": ["home_improve_2", "fine_home"], "dormitory": ["inn_1", "inn_2"], "big_house": ["noble", ""]}
	for id: String in needs:
		var b: Dictionary = homes[id]
		for lv in [1, 2]:
			b.level = lv
			var need: String = needs[id][lv - 1]
			if need != "":
				_check(t.upgrade_block_reason(int(b.uid)).contains("「%s」" % ResearchLogic.data(need).display_name), "%s은 「%s」 연구 뒤 (%s)" % [t.home_tier(b, lv + 1).name, ResearchLogic.data(need).display_name, t.upgrade_block_reason(int(b.uid))])
				r.done[need] = true
			_check(t.upgrade_block_reason(int(b.uid)) == "", "→ %s 올릴 수 있음 (%s)" % [t.home_tier(b, lv + 1).name, t.upgrade_block_reason(int(b.uid))])
		b.level = 3
		_check(t.upgrade_block_reason(int(b.uid)) == "최고 레벨", "3단계가 끝")
	t.stage = 2
	homes.big_house.level = 2
	_check(t.upgrade_block_reason(9104).begins_with("영지 3단계") and t.upgrade_conditions(homes.big_house).size() == 1, "밤의 장원은 영지 3단계 (%s)" % t.upgrade_block_reason(9104))
	# 단계 값
	var names: Array[String] = []
	var beds: Array[int] = []
	for id: String in needs:
		for lv in [1, 2, 3]:
			homes[id].level = lv
			names.append(t.home_name(homes[id]))
			beds.append(t.home_beds(homes[id]))
			_check(lv == 1 or t.home_sleep(homes[id]) > int(t.home_tier(homes[id], lv - 1).sleep), "%s: 앞 단계보다 잘 쉼" % names[-1])
	_check(names == ["움막", "판자집", "석조 주택", "오두막", "연립 주택", "이층 저택", "여관", "중형 여관", "대형 여관", "대저택", "귀족의 관저", "밤의 장원"], "이름 %s" % [names])
	_check(beds == [1, 1, 1, 2, 2, 2, 4, 6, 8, 4, 4, 4], "정원 %s" % [beds])
	_check(["hovel", "house", "dormitory", "big_house"].all(func(id: String) -> bool:
		var d: BuildingData = TerritoryLogic.building_data(id)
		var first: Dictionary = t.rules.home_tiers[id][0]
		return d.display_name == first.name and d.beds == int(first.beds) and d.upkeep_gold == int(first.upkeep)), "buildings.csv 1단계 = rules.home_tiers 1단계")
	# 올리는 동안 · 뒤에도 사는 사람 그대로, 여관은 빈자리만 늘어남
	while t.book.people.size() < 5:
		t.book.add_new(1, "migrant")
	var p: Dictionary = t.book.people[0]
	var q: Dictionary = t.book.people[1]
	for x in t.book.people:
		x.home = 0
		x.traits = []
	homes.dormitory.level = 1
	for i in 4:
		t.book.set_home(t.book.people[i], 9103)
	_check(not t.book.home_options(t.book.people[4]).has(9103), "여관 4명이 차면 못 들어감")
	_check(t.upgrade(9103) and t.book.residents_of(9103).size() == 4 and t.home_beds(homes.dormitory) == 4, "올리는 동안 사는 사람 그대로")
	homes.dormitory.level = 2
	homes.dormitory.upgrading = false
	_check(t.book.residents_of(9103).size() == 4 and t.book.home_options(t.book.people[4]).has(9103), "중형 여관: 넷 그대로 + 빈자리")
	# 기분: 같이 사는 집 · 숙련공
	var has := func(who: Dictionary, text: String, value: int) -> bool:
		return t.book.place_reasons(who).any(func(x: Dictionary) -> bool: return x.text == text and int(x.value) == value)
	homes.house.level = 2
	t.book.set_home(p, 9102)
	var with_q: String = "♥ %s 함께 삶" % BattleTypes.josa(String(q.name), "과", "와")
	var with_p: String = "♥ %s 함께 삶" % BattleTypes.josa(String(p.name), "과", "와")
	_check(has.call(p, "연립 주택", 5) and not has.call(p, with_q, 3), "연립 주택 +5, 혼자면 ♥ 없음")
	t.book.set_home(q, 9102)
	_check(not has.call(p, with_q, 3) and not has.call(q, with_p, 3), "♥ 아닌 둘이 살면 +3 없음 (C-256)")
	t.life.crushes = [[int(p.id), int(q.id)]]
	_check(has.call(p, with_q, 3) and has.call(q, with_p, 3), "♥인 둘이 같은 집이면 둘 다 +3")
	t.book.set_home(q, 9103 if t.book.home_options(q).has(9103) else 0)
	_check(not has.call(p, with_q, 3), "한 명이 나가면 +3 없음")
	t.book.set_home(q, 9102)
	t.life.crushes = []
	t.life.couples = []
	homes.hovel.level = 2
	t.book.set_home(p, 9101)
	var p_skills: Dictionary = p.skills.duplicate()
	p.skills = {"wood": 2, "cook": 1}
	_check(not t.book.place_reasons(p).any(func(x: Dictionary) -> bool: return String(x.text).ends_with("초라한 집")) and t.book.rank_label(p) == "", "★2는 판자집도 괜찮음 · 이름 옆 글자 없음")
	for star: int in [3, 4, 5]:
		p.skills = {"wood": 1, "cook": star}
		var word: String = {3: "숙련공", 4: "달인", 5: "장인"}[star]
		_check(has.call(p, "★%d %s에겐 초라한 집" % [star, word], -5) and t.book.rank_label(p) == "★%d %s" % [star, word] and not bool(p.get("paid", false)),
			"★%d %s: 품삯이 없어도 판자집 −5 (C-258)" % [star, word])
	homes.hovel.level = 1
	_check(has.call(p, "★5 장인에겐 초라한 집", -5), "움막도 −5")
	homes.hovel.level = 3
	_check(not t.book.place_reasons(p).any(func(x: Dictionary) -> bool: return String(x.text).ends_with("초라한 집")) and has.call(p, "석조 주택", 7), "석조 주택이면 면제")
	p.skills = p_skills
	# 유지비
	for x: Array in [["hovel", 1], ["house", 1], ["dormitory", 1], ["big_house", 1]]:
		homes[x[0]].level = x[1]
	_check(t.wages.upkeep_of(homes.hovel) == 0 and t.wages.upkeep_of(homes.house) == 0 and t.wages.upkeep_of(homes.dormitory) == 1 and t.wages.upkeep_of(homes.big_house) == 4, "유지비: 움막 · 오두막 0 · 여관 1 · 대저택 4")
	homes.hovel.level = 3
	t.gold = 0
	t.wages.pending = true
	var lines: Array[String] = t.wages.settle("debt")
	_check(lines.any(func(l: String) -> bool: return l.contains("집 기분 보너스가 없습니다")) and not has.call(p, "석조 주택", 7) and int(p.home) == 9101 and t.is_on(homes.hovel), "유지비를 못 내면 그날 집 기분만 없음, 쫓겨나지 않음 (%s)" % [lines])
	t.day += 1
	_check(has.call(p, "석조 주택", 7), "다음 날은 다시")
	# 여관 기분 (C-257): −3 / −1 / 0 · 유지비를 못 낸 날도 − 는 그대로 · 숙련공도 「초라한 집」 없음
	t.book.set_home(q, 9103)
	q.paid = true
	homes.dormitory.level = 1
	_check(has.call(q, "여관", -3) and not t.book.place_reasons(q).any(func(x: Dictionary) -> bool: return String(x.text).contains("초라한 집")), "여관 −3 · 숙련공이어도 「초라한 집」 없음")
	homes.dormitory.level = 2
	_check(has.call(q, "중형 여관", -1), "중형 여관 −1")
	homes.dormitory.level = 3
	_check(not t.book.place_reasons(q).any(func(x: Dictionary) -> bool: return String(x.text) == "대형 여관"), "대형 여관 0 → 이유 줄 없음")
	_check(t.level_changes(homes.dormitory, 2, 3).any(func(x: Dictionary) -> bool: return String(x.name) == "기분" and String(x.now) == "−1" and String(x.next) == "0"), "업그레이드 상자: 0은 「0」 (%s)" % [t.level_changes(homes.dormitory, 2, 3)])
	homes.dormitory.level = 1
	q.paid = false
	t.gold = 0
	t.wages.pending = true
	lines = t.wages.settle("debt")
	_check(t.wages.upkeep_short(homes.dormitory) and has.call(q, "여관", -3) and not lines.any(func(l: String) -> bool: return l.contains("보너스가 없습니다") and l.contains("여관")),
		"유지비를 못 낸 날도 여관 −3은 그대로 · 「보너스 없음」 줄에 여관은 없음 (%s)" % [lines])
	t.day += 1
	var upgrade_words: Array = []
	for f: String in DirAccess.get_files_at("res://data/buildings"):
		if f.ends_with(".tres") and (load("res://data/buildings/" + f) as BuildingData).purpose.contains("올리면"):
			upgrade_words.append(f)
	_check(upgrade_words.is_empty(), "건물 용도 줄에 「올리면」 없음 (%s)" % [upgrade_words])
	# 최고급: 효율 · 의심
	homes.big_house.level = 1
	t.book.set_home(p, 9104)
	var eff: float = t.book.efficiency(p) - (t.rules.eff_mood_high if t.book.mood(p) >= t.rules.mood_high else 0.0)
	homes.big_house.level = 2
	var eff2: float = t.book.efficiency(p) - (t.rules.eff_mood_high if t.book.mood(p) >= t.rules.mood_high else 0.0)
	_check(absf(eff2 - eff - 0.1) < 0.001 and t.book.suspicion_share(p) == 1.0, "귀족의 관저: 효율 +10%% (%.2f → %.2f)" % [eff, eff2])
	homes.big_house.level = 3
	_check(t.book.suspicion_share(p) == 0.5 and t.book.suspicion_share(q) == 1.0, "밤의 장원에 살면 의심 셈 절반")
	# 자는 사람: 근무가 끝나고 집에 들어간 뒤만
	t.minute = 0
	t.logistics.agents.clear()
	p.shift = "day"
	_check(not t.book.asleep_inside(p), "낮에는 보임")
	t.minute = t.work_end()
	_check(t.book.asleep_inside(p), "근무가 끝나 집에 들어가면 안 보임")
	# 불 꺼진 집: 그 집 사람이 모두 자러 들어간 뒤
	var q_home: int = int(q.home)
	q.home = p.home
	t.logistics.agents["p:%d" % int(q.id)] = {"kind": "home"}
	_check(not t.book.dark_homes().has(int(p.home)), "한 사람이 아직 오는 중이면 집 불이 켜져 있음")
	t.logistics.agents.clear()
	_check(t.book.dark_homes().has(int(p.home)), "모두 자러 들어가면 집 불이 꺼짐")
	q.home = q_home
	t.logistics.agents["p:%d" % int(p.id)] = {"kind": "home"}
	_check(not t.book.asleep_inside(p), "집으로 걷는 중엔 보임")
	t.logistics.agents.clear()
	p.home = 0
	_check(not t.book.asleep_inside(p), "노숙은 보임")
	# 옛 저장 (C-188 전): 공동 숙소 8명 → 대형 여관, 움막 둘째 사람은 빈자리로, 연구는 끝난 것으로
	homes.dormitory.level = 1
	homes.house.level = 2
	homes.hovel.level = 1
	homes.big_house.days_left = 1
	r.done.clear()
	for x in t.book.people:
		x.home = 0
		x.home_pref = 0
	p.home = 9101
	q.home = 9101
	var d: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	_check(d.has("c188"), "새 저장 표시")
	var same := TerritoryLogic.from_dict(t.map, t.rules, d.duplicate(true))
	_check(same.home_beds(same.by_uid(9103)) == 4, "새 저장은 그대로 (여관 4명)")
	d.erase("c188")
	var old := TerritoryLogic.from_dict(t.map, t.rules, d)
	_check(old.home_name(old.by_uid(9103)) == "대형 여관" and old.home_beds(old.by_uid(9103)) == 8, "옛 공동 숙소 → 대형 여관 8명")
	_check(old.book.residents_of(9101).size() == 1 and int(old.book.by_id(int(q.id)).home) != 0, "움막의 둘째 사람은 빈자리로")
	_check(["home_expand_1", "home_improve_1", "home_improve_2", "mass_housing", "inn_1", "inn_2"].all(func(id: String) -> bool: return old.research.done.has(id)), "이미 있는 집의 연구는 끝난 것으로 (%s)" % [old.research.done.keys()])


## 규칙 테스트는 건물 잠금 없이 (C-148 열림 사슬은 _test_unlock_chain이 따로 봄)
func _open(t: TerritoryLogic) -> TerritoryLogic:
	t.unlocks.open_all()
	return t


## C-168: 영주 메뉴 「파티」 창의 규칙 (RunState.party_pick)
func _test_party_pick() -> void:
	var run := _field_run()
	var t: TerritoryLogic = run.territory
	var a: String = run.add_hunter(1)
	var joined: Array[String] = run.take_party_notes()
	_check(run.party_pick.is_empty() and joined.size() == 2 and String(joined[1]).contains("밤의 서약"), "길드가 없으면 합류해도 파티 밖 (서약 알림만, C-166: %s)" % [joined])
	_check(run.party_toggle(a) == "길드를 지으면 동료를 데려갈 수 있어요", "길드 없이 넣기 → 거절 한 줄")
	var guild := _hut(t, "hunters_guild", Vector2i(0, 0))
	run.sync_party()
	var built: Array[String] = run.take_party_notes()
	_check(run.party_pick == [a] and built.size() == 2 and built[0] == RunState.OATH_GUILD_LINE, "길드 완공 → 세바스 길드 규칙 첫 줄 (C-166) + 늘어난 칸을 목록 위부터 채움 + 알림")
	run.party_slots_known = 0
	run.sync_party()
	_check(not run.take_party_notes().has(RunState.OATH_GUILD_LINE), "길드 규칙 첫 줄은 한 번만")
	var b: String = run.add_hunter(2, "archer")
	_check(run.party_pick == [a, b] and String(run.take_party_notes()[-1]).contains("파티에 들어갔습니다"), "새 동료: 빈 칸이 있으면 저절로 파티에")
	var c: String = run.add_hunter(3, "beast")
	_check(run.party_pick == [a, b] and String(run.take_party_notes()[-1]).contains("파티 칸이 찼습니다"), "칸이 차 있으면 밖 + 「파티 칸이 찼습니다」")
	_check(run.party_toggle(c).contains("칸이 찼습니다") and run.party_pick == [a, b], "꽉 찬 칸에 넣기 → 거절")
	_check(run.party_toggle(a) == "out" and run.party_pick == [b], "파티 동료를 누르면 빠짐")
	_check(run.party_toggle(c) == "in" and run.party_pick == [b, c] and run.tonight_party_ids() == ["lord", b, c], "밖의 동료를 누르면 빈 칸 (뒤)으로 · 고른 순서 = 칸 순서")
	guild.level = 2
	run.sync_party()
	_check(run.party_pick == [b, c] and run.party_free() == 1, "칸이 늘어도 플레이어가 뺀 동료는 다시 안 넣음")
	run.injury_days[b] = 2
	run.injured.append(b)
	_check(run.party_pick.has(b) and run.tonight_party_ids() == ["lord", c] and run.party_block_reason(b).begins_with("부상 2일"), "다친 동료: 파티에 남되 그 밤엔 안 나감 (칸이 붉게)")
	_check(run.party_toggle(a) == "in" and run.tonight_party_ids() == ["lord", c, a], "빈 자리는 플레이어가 메움")
	var rows: Dictionary = run.party_rows(run.tonight_party())
	_check(rows.get("lord", "") != "" and rows.size() == 3, "앞줄 / 뒷줄 미리 보기 (%s)" % [rows])
	var saved: Dictionary = JSON.parse_string(JSON.stringify(run.to_dict()))
	var loaded: RunState = RunState.from_dict(load("res://data/run/stage1_field.tres"), saved)
	_check(loaded.party_pick == run.party_pick and loaded.party_out == run.party_out and loaded.tonight_party_ids() == run.tonight_party_ids(), "저장 · 불러오기: 고른 순서 그대로")
	saved.erase("party_pick")
	saved.erase("party_out")
	for h: Dictionary in saved.hunter_list:
		h["out"] = String(h.id) != a  # 옛 저장의 「출정 ✗」
	var old: RunState = RunState.from_dict(load("res://data/run/stage1_field.tres"), saved)
	_check(old.party_pick == [c], "옛 저장: 지금 나가는 사람 (출정 표시 · 안 다침 · 목록 위부터 칸만큼, %s)" % [old.party_pick])
	run.dismiss_hunter(c)
	_check(not run.party_pick.has(c), "동료가 떠나면 파티에서도 빠짐")


## C-157: 통치 저울 −100 ~ +100 하나 (residents.md 10-2장)
## C-186 금화 장부: 세율 · 급료 · 유지비 · 외상 → 태업 · 피의 압박 · 고용 · 떠나보내기 · 팔기 · 저장
func _wage_town(gold: int, paid: int = 2) -> TerritoryLogic:
	var t := _flat()
	t.residents = 8
	_plain(t)
	t.day = 2
	for i in paid:
		t.book.people[i].paid = true
		t.book.people[i].skills = {"farm": 3}
		t.book.people[i].grade = "skilled"
	if paid > 0:  # 일터가 있어야 품삯 (C-317)
		_hut(t, "farm", Vector2i(18, 0), t.book.people.slice(0, paid))
	t.gold = gold
	t.wages.reset_flow()
	return t


func _test_wages() -> void:
	# ① 세율
	var t := _wage_town(100, 0)
	var office := _hut(t, "tax_office", Vector2i(0, 0), [t.book.people[7]])
	var normal: float = float(t.daily_yield(office).get("gold", 0.0))
	t.wages.rate = "heavy"
	var heavy: float = float(t.daily_yield(office).get("gold", 0.0))
	t.wages.rate = "light"
	var light: float = float(t.daily_yield(office).get("gold", 0.0))
	_check(normal > 0.0 and is_equal_approx(heavy, normal * 1.5) and is_equal_approx(light, normal * 0.5), "세율: 가볍게 %.1f · 보통 %.1f · 무겁게 %.1f (×0.5 · ×1.5)" % [light, normal, heavy])
	t.wages.rate = "heavy"
	var who: Dictionary = t.book.people[0]
	_check(t.book.mood_reasons(who).any(func(m: Dictionary) -> bool: return m.text == "세금이 무거움" and m.value == -2), "무겁게: 기분 −2 「세금이 무거움」")
	t.rule_scale = 0
	t.wages.daily_scale()
	_check(t.rule_scale == -1, "무겁게: 매일 저울 −1")
	t.wages.rate = "light"
	for i in 3:
		t.wages.daily_scale()
	_check(t.rule_scale == 0 and t.wages.light_days == 0, "가볍게 3일째: 저울 +1")
	# ② 급료 · 유지비 계산과 내기
	t = _wage_town(100)
	t.book.people[1].skills = {"farm": 4}
	t.companions = {"sup_a": {"name": "감독", "star": 2, "traits": [], "kin": false, "loyalty": 50, "fatigue": 0, "injured": false, "level": 1, "exp": 0}}
	var smelter := _hut(t, "smelter", Vector2i(0, 0))
	_hut(t, "farm", Vector2i(6, 0))
	var d: Dictionary = t.wages.dues()
	_check(d.wages == 10 and d.sups == 4 and d.upkeep == 4 and d.total == 18, "품삯 ★3 4 + ★4 6 · 관리인 ★2 = 4 · 제련소 4 → 18 (%d)" % d.total)
	t.wages.tag("sale", "판자 10")
	t.gold += 20
	t.wages.start_day()
	_check(t.wages.pending and t.wages.yesterday.sale == 20 and t.wages.today.sale == 0, "06:00: 어제 판 돈 20이 「어제」 칸으로 · 결산 창이 뜰 차례")
	t.wages.pay_rule = "bonus"
	t.rule_scale = 0
	t.wages.settle("pay")
	_check(t.gold == 120 - 18 - 7 and not t.wages.pending, "웃돈: 품삯 14의 절반 7을 더 냄 → 금화 95 (%d)" % t.gold)
	_check(t.wages.today.spent == 0, "급료는 「그 밖에 쓴 돈」에 안 들어감")
	_check(int(t.companions.sup_a.loyalty) == 55, "관리인은 기분 대신 충성 +5")
	_check(t.wages.history.size() == 1 and int(t.wages.history[0].day) == 1 and int(t.wages.history[0].net) == 20 - 18 - 7, "1일 수지 = 판 돈 20 − 품삯 · 유지비 25 (C-205) %s" % str(t.wages.history))
	_check(t.rule_scale == 0 and t.wages.bonus_days == 1, "웃돈 첫날은 저울 그대로")
	for i in 2:
		t.day += 1
		t.gold = 200
		t.wages.start_day()
		t.wages.settle("pay")
	_check(t.rule_scale == 1 and t.wages.bonus_days == 0, "웃돈이 이어진 3일째: 저울 +1")
	t.gold = 20
	t.wages.start_day()
	t.wages.settle("pay")
	_check(t.gold == 2 and not t.wages.pending and t.wages.bonus_days == 0, "웃돈까지는 모자란 날: 정액만 (%d)" % t.gold)
	t.wages.pay_rule = "cut"
	d = t.wages.dues()
	_check(d.wages == 3 + 4 and d.sups == 3 and d.total == 14 and t.wages.pay_total("normal") == 14 and t.wages.pay_total("cut") == 10 and t.wages.pay_total("bonus") == 21, "줄인다 70%%: ★3 3 + ★4 4 · 관리인 3 + 유지비 4 = 14 (%d)" % d.total)
	t.gold = 50
	t.companions.sup_a.loyalty = 50
	t.wages.start_day()
	t.wages.settle("pay")
	_check(t.gold == 36 and t.wages.total_debt() == 0 and int(t.companions.sup_a.loyalty) == 45, "줄인 만큼은 빚이 아님 · 관리인 충성 −5")
	_check(t.book.mood_reasons(t.book.people[0]).any(func(m: Dictionary) -> bool: return m.text.begins_with("품삯이 깎임") and m.value == -5) and not t.book.mood_reasons(t.book.people[0]).any(func(m: Dictionary) -> bool: return m.text.begins_with("웃돈")), "품삯 받는 사람 기분 −5 (웃돈 기분은 바뀜)")
	for i in 9:
		t.day += 1
		t.gold = 100
		t.wages.start_day()
		t.wages.settle("pay")
	_check(t.wages.history.size() == 6 and int(t.wages.history[-1].day) == t.day - 1, "지난 6일만 남김")
	var f: Dictionary = t.wages.forecast()
	_check(f.tomorrow == t.gold - 14 and f.net == -14 and f.tax_left == 0, "내일 아침 예상 = 금고 − 14")
	var saved := WageLedger.new(t)
	saved.load_dict(JSON.parse_string(JSON.stringify(t.wages.to_dict())))
	_check(saved.pay_rule == "cut" and saved.history == t.wages.history, "저장: 지침 · 7일 수지")
	t = _wage_town(100, 0)
	_hut(t, "tax_office", Vector2i(0, 0), [t.book.people[7]])
	var day_tax: float = t.wages.tax_per_day()
	var ahead: int = t.wages.forecast().tax_left
	_check(ahead == roundi(day_tax) and is_equal_approx(t.wages.tax_per_day("heavy"), day_tax * 1.5) and t.wages.rate == "normal", "아침: 하루 세금이 다 남음 (%d) · 세율 미리 셈" % ahead)
	t.minute = t.work_end()
	_check(int(t.wages.forecast().tax_left) == 0, "근무가 끝나면 더 들어올 세금 0")
	# 낼 것도 변화도 없는 날 · 1일
	t = _wage_town(100, 0)
	t.wages.start_day()
	_check(not t.wages.pending, "낼 것 · 어제 변화가 없으면 창 없음")
	var wants: Dictionary = {  # 결산 창 챙길 일 (C-203): 게임이 실제로 내는 문장 → [태그, 제목, 바로가기]. 급한 것부터
		"세바스: 오늘 밤입니다. 교단이 국경을 넘었습니다. (교단의 진격 — 18:00에 [성을 지킨다])": ["오늘 밤", "교단이 쳐들어옵니다", "defense"],
		"세바스: 남작군이 대문 앞에 깃발을 꽂았습니다. 오늘 밤 성으로 옵니다. 방어 시설을 손봐 두십시오.": ["오늘 밤", "남작군이 성으로 옵니다", "defense"],
		"세바스: 남작군 깃발이 옛 역참에 닿았습니다. 오늘 밤 거점이 포위됩니다. 거기서 출전하면 막을 수 있습니다.": ["오늘 밤", "옛 역참 거점이 포위됩니다", "deploy"],
		"세바스: 수도원의 분노가 끓어 넘쳤습니다. 2일 뒤 밤 성전 기사단이 성으로 옵니다. 방어 시설을 손봐 두십시오.": ["2일 뒤 밤", "성전 기사단이 성으로 옵니다", "defense"],
		"세바스: 늑대 무리이 성으로 옵니다. 2일 뒤 밤입니다. 그 밤을 못 넘기면… 끝입니다, 아가씨.": ["2일 뒤 밤", "늑대 무리이 성으로 옵니다", "defense"],
		"세바스: 교단이 움직입니다 (의심 92). 내일 100이 되면 그날 밤 진격입니다. 헌금 · 핑계로 지금 낮추십시오.": ["의심 92", "교단이 움직이려 합니다", "lower"],
		"은갈기에서 사신이 왔습니다. 「돌아가라.」 통행료 금화 80를 내면 분노가 30 내려갑니다. (영주 집 창)": ["사신", "은갈기에서 사신이 왔습니다", "envoy"],
		"남작군 깃발이 다가왔습니다: 8칸 → 7칸 (어젯밤 영지를 넓히지 않음)": ["남작군", "깃발이 성 앞 7칸까지 왔습니다", "defense"],
		"⚠ 토빈가 짐을 싸고 있습니다. 이대로면 내일 떠납니다. (기분 10가 2일째)": ["내일", "토빈이 떠나려 합니다", "person"],
		"순이 가족이 밤사이 짐을 싸서 떠났습니다. (의심 70↑ · 기분 30↓)": ["떠남", "순이가 영지를 떠났습니다", ""],
		"정비가 필요한 건물 2 (고칠 때까지 일 멈춤)": ["건물", "건물 2채가 부서졌습니다", "repair"],
		"구출: 동료로 쓸 만했지만 길드가 없어 데려올 수 없었습니다.": ["동료", "구출: 동료로 쓸 만했지만 길드가 없어 데려올 수 없었습니다.", ""],
		"한스: 벌목 ★3 — 숙련공이 됐습니다! 「나무꾼」. 특성 하나를 골라 주세요 (영지민 창).": ["숙련", "한스의 특성을 골라 주세요", "person"],
	}
	var news: Array[String] = ["여행자가 노래를 흥얼거렸습니다."]
	news.append_array(wants.keys())
	news.reverse()
	var picked: Array[Dictionary] = DawnAlerts.pick(news)
	_check(picked.map(func(a: Dictionary) -> String: return a.line) == wants.keys(), "챙길 일: 급한 것부터 · 보통 소식은 빠짐 (%d)" % picked.size())
	for a in picked:
		_check([a.tag, a.title, a.go] == wants.get(a.line), "챙길 일 카드: [%s] %s → %s" % [a.tag, a.title, a.go])
	for pair: Array in [  # 받침이 있든 없든 · 옛 저장의 「이(가)」도 같은 카드
			["토빈이 밤사이 짐을 싸서 떠났습니다. (의심 70↑ · 기분 30↓)", "토빈이 영지를 떠났습니다"], ["젤마가 밤사이 짐을 싸서 떠났습니다. (의심 70↑ · 기분 30↓)", "젤마가 영지를 떠났습니다"],
			["로이가 영지를 떠났습니다. (기분 9가 3일째)", "로이가 영지를 떠났습니다"], ["토빈이(가) 밤사이 짐을 싸서 떠났습니다.", "토빈이 영지를 떠났습니다"],
			["⚠ 토빈이 짐을 싸고 있습니다. 이대로면 내일 떠납니다. (기분 10가 2일째)", "토빈이 떠나려 합니다"], ["토빈이 교회에 영주님 이야기를 일러바치고 영지를 떠났습니다. (밀고)", "토빈이 교회에 일러바치고 떠났습니다"],
			["포로 토빈이 탈옥했습니다!", "포로 토빈이 탈옥했습니다"], ["포로 젤마가 굶어 죽었습니다.", "포로 젤마가 굶어 죽었습니다"]]:
		var one: Array[String] = [String(pair[0])]
		var card: Array[Dictionary] = DawnAlerts.pick(one)
		_check(card.size() == 1 and card[0].title == pair[1], "챙길 일: %s → %s" % [pair[0], card])
	_check(BattleTypes.josa("「은빛 반지」", "을", "를") == "「은빛 반지」를" and BattleTypes.josa("「검은 돌」", "을", "를") == "「검은 돌」을" and BattleTypes.josa("나무 20", "을", "를") == "나무 20을" and BattleTypes.josa("돌 4", "을", "를") == "돌 4를", "조사: 괄호 · 숫자")
	_check(BattleTypes.fill_name("%s와 다퉜다.", "토빈") == "토빈과 다퉜다." and BattleTypes.fill_name("%s랑 같은 방", "토빈") == "토빈이랑 같은 방" and BattleTypes.fill_name("%s네 식구", "젤마") == "젤마네 식구", "조사: 글 틀에 이름 넣기")
	t = _wage_town(100)
	t.day = 1
	t.wages.start_day()
	_check(not t.wages.pending, "1일 아침엔 장부가 없음")
	# ③ 외상 → 2일째 태업
	t = _wage_town(5)
	smelter = _hut(t, "smelter", Vector2i(0, 0))
	t.suspicion = 20
	t.wages.start_day()
	t.wages.settle("debt")
	var owed: Dictionary = t.book.people[0] if int(t.book.people[0].get("debt", 0)) > 0 else t.book.people[1]
	_check(t.gold == 0 and t.wages.total_debt() == 7 and not t.wages.upkeep_short(smelter), "외상: 유지비 4 먼저 → 품삯은 1만 · 빚 7 (%d)" % t.wages.total_debt())
	_check(t.suspicion > 20 and t.book.mood_reasons(owed).any(func(m: Dictionary) -> bool: return String(m.text).begins_with("품삯이 밀림") and m.value == -10), "외상: 의심이 오르고 못 받은 사람 기분 −10")
	t.day = 3
	_check(t.wages.strike_check() == "", "빚 1일째: 태업 없음")
	t.day = 4
	for p in t.book.people.slice(2):
		t.book.seat(p, int(_hut(t, "farm", Vector2i(6, 0)).uid))
	var said: String = t.wages.strike_check()
	_check(said != "" and t.wages.strike_due() and t.wages.strikers().size() == 4, "빚 2일째 07:00: 태업 4명 (%d · %s)" % [t.wages.strikers().size(), said])
	var one: Dictionary = t.wages.strikers()[1]
	_check(not t.book.works_in(one, "day") and t.book.head_icon(one) in ["strike", "leaving"], "태업한 사람은 일을 안 함 · 머리 위 ✊")
	_check(t.wages.answer_strike("pay") == "" and t.wages.strike_due(), "금고가 모자라면 「다 준다」 안 됨")
	t.gold = 50
	t.wages.answer_strike("pay")
	_check(t.gold == 43 and t.wages.total_debt() == 0 and t.book.works_in(one, "day") and t.wages.strike_check() == "", "빚을 다 주면 바로 일터로 · 같은 날 다시 안 함")
	# 교수대 구경 · 하루 쉬게
	for choice: String in ["rest", "show"]:
		t = _wage_town(0)
		t.wages.start_day()
		t.wages.settle("debt")
		t.day = 4
		t.wages.strike_check()
		t.rule_scale = 0
		var leader: Dictionary = t.book.by_id(int(t.wages.strike.leader))
		t.wages.answer_strike(choice)
		if choice == "rest":
			_check(t.rule_scale == 2 and t.wages.striking(leader) and t.wages.total_debt() == 8, "하루 쉬게: 저울 +2 · 오늘은 안 일함 · 빚 그대로")
		else:
			_check(t.rule_scale == -5 and not t.wages.striking(leader) and t.book.attitude(leader) == "leaving", "본보기 (교수대 없음): 저울 −5 · 바로 일터 · 앞장선 사람 「떠날 마음」")
	# ④ 피의 압박 · 유지비가 모자란 건물
	t = _wage_town(1)
	smelter = _hut(t, "smelter", Vector2i(0, 0))
	t.rule_scale = 0
	t.wages.start_day()
	t.wages.settle("squeeze")
	_check(t.rule_scale == -10 and t.wages.total_debt() == 0 and t.gold == 1 and t.wages.upkeep_short(smelter) and not t.is_on(smelter), "피의 압박: 품삯 없음 · 저울 −10 · 제련소는 유지비가 밀려 멈춤")
	# 저장
	t = _wage_town(0)
	t.wages.rate = "heavy"
	t.wages.start_day()
	t.wages.settle("debt")
	t.day = 4
	t.wages.strike_check()
	t.gate.notice_day = 4
	t.gate.notice_at = 100
	var back := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(back.wages.rate == "heavy" and back.wages.total_debt() == 8 and back.wages.strike_due() and back.wages.strikers().size() == t.wages.strikers().size() and back.gate.notice_at == 100 and back.wages.today == t.wages.today,
		"저장 · 불러오기: 세율 · 빚 · 태업 · 공고 · 장부")


func _test_star_wages() -> void:
	# 받는 사람 · 금액
	var t := _wage_town(100, 0)
	var w: WageLedger = t.wages
	var who: Array[Dictionary] = t.book.people
	for p in who:  # 테스트 규칙은 처음부터 앉아 있음 → 모두 비우고 시작
		t.book.seat(p, 0)
	var farms: Array[Dictionary] = [_hut(t, "farm", Vector2i(0, 0), who.slice(0, 2)), _hut(t, "farm", Vector2i(6, 0), who.slice(2, 4)), _hut(t, "farm", Vector2i(12, 0), who.slice(4, 6))]
	for i in 5:
		who[i].skills = {"wood": 1, "farm": i + 1}
	who[5].skills = {}
	_check(who.slice(0, 6).all(func(p: Dictionary) -> bool: return int(p.work_pref) != 0) and int(who[6].work_pref) == 0, "여섯은 칸에 · 나머지는 노는 사람")
	_check(w.wage_from_day == -1 and w.dues().wages == 0 and w.wage_text(who[0]) == "", "징세소가 없으면 품삯 없음 · 글자도 없음")
	who[0].paid = true
	_check(w.wage_of(who[0]) == 1 and w.paid_people().size() == 1, "계약한 사람은 시작 날 전에도")
	who[0].paid = false
	# 낮 공사로 완공 → 다음 날 06:00부터
	var office: Dictionary = _hut(t, "tax_office", Vector2i(0, 8))
	office.days_left = 1
	office.build_min = 10.0
	t.day_started = true
	_check(t.add_build_work(office, 10.0) and w.wage_from_day == 3, "2일 낮 완공 → 3일 06:00부터 (%d)" % w.wage_from_day)
	_check(w.dues().wages == 0 and w.forecast().dues.wages == 22, "완공한 날은 0 · 금고 창 「내일」엔 22 (%d)" % w.forecast().dues.wages)
	t.day = 3
	_check(who.slice(0, 6).map(func(p: Dictionary) -> int: return w.wage_of(p)) == [1, 2, 4, 6, 8, 1], "★1 ~ ★5 = 1 · 2 · 4 · 6 · 8 · 솜씨가 없으면 ★1")
	_check(w.wage_of(who[6]) == 0 and w.wage_text(who[6]) == "품삯 없음" and w.wage_text(who[4]) == "품삯 8", "일터가 없으면 0 「품삯 없음」")
	_check(w.first_pay_line().contains("영지민 6명 · 금화 22"), "처음 나가는 날 한 줄 (%s)" % w.first_pay_line())
	who[1].down = true
	t.book.assign_jobs()
	_check(int(who[1].work) == 0 and w.wage_of(who[1]) == 2, "칸은 있는데 쓰러진 날도 받음")
	who[1].down = false
	who[6].companion_id = "blacksmith"
	who[6].work_pref = int(farms[0].uid)
	_check(w.wage_of(who[6]) == 0 and w.wage_text(who[6]) == "", "정체를 숨긴 동료는 안 받음")
	who[6].work_pref = 0
	who[6].erase("companion_id")
	var d: Dictionary = w.dues()
	_check(d.wage_count == 6 and d.wage_list[0][2] == "★1 2명 × 1 = 2" and d.wage_list.size() == 5, "내역은 ★별 묶음 (%s)" % [d.wage_list])
	# 줄인다: 1 · 1 · 3 · 4 · 6, 줄어든 사람만 기분
	w.pay_rule = "cut"
	d = w.dues()
	_check(d.wages == 1 + 1 + 1 + 3 + 4 + 6 and d.wage_list[2][2] == "★3 1명 × 3 = 3", "줄인다 = 1 · 1 · 3 · 4 · 6 (%d)" % d.wages)
	w.pending = true
	w.settle("pay")
	var cut := func(p: Dictionary) -> bool: return t.book.mood_reasons(p).any(func(m: Dictionary) -> bool: return m.text.begins_with("품삯이 깎임"))
	_check(not cut.call(who[0]) and cut.call(who[1]) and cut.call(who[4]) and not cut.call(who[6]), "★1은 기분 그대로 · 줄어든 사람만 −5")
	w.pay_rule = "normal"
	# 빚은 일터를 잃어도 남음
	t.gold = 0
	w.pending = true
	w.settle("debt")
	_check(w.total_debt() == 22, "외상 22 (%d)" % w.total_debt())
	t.book.seat(who[4], 0)
	d = w.dues()
	_check(w.wage_of(who[4]) == 0 and d.debt == 22 and d.wages == 14 and w.total_debt() == 22, "일터를 잃어도 빚은 남음")
	for i in 6:
		who[i].debt = 0 if i != 4 else 8
	t.day = 5
	_check(w.strike_check() != "" and int(w.strike.leader) == int(who[4].id), "일터 없는 빚쟁이도 태업에 앞장섬")
	w.pending = true
	w.settle("squeeze")
	_check(w.total_debt() == 0 and int(who[4].debt) == 0, "피의 압박: 일터 없는 사람의 빚도 사라짐")
	# 징세소를 부숴도 계속 · 저장
	t.buildings.erase(office)
	_check(w.dues().wages == 14, "징세소를 부숴도 품삯은 계속")
	w.open_wages(9)
	_check(w.wage_from_day == 3, "두 번째 징세소는 시작 날을 안 바꿈")
	var data: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	_check(TerritoryLogic.from_dict(t.map, t.rules, data).wages.wage_from_day == 3, "저장: 시작 날")
	# 밤 공사로 완공 (day는 이미 다음 날) → 그날 06:00부터
	t = _wage_town(100, 0)
	office = _hut(t, "tax_office", Vector2i(0, 8))
	office.days_left = 1
	office.build_min = 10.0
	office.cost = {}
	t.day_started = false
	t.day = 3
	t.late_crew.assign([20.0])
	t.slept_day = 2
	t.start_day()  # 안에서 지난밤 공사
	_check(int(office.days_left) == 0 and t.wages.wage_from_day == 3, "2일 밤 완공 → 3일 06:00부터 (%d)" % t.wages.wage_from_day)
	# 옛 저장
	data = JSON.parse_string(JSON.stringify(t.to_dict()))
	data.wages.erase("wage_from_day")
	data.castle.petitions = [{"petition": "raise", "resident": 1}]
	var old := TerritoryLogic.from_dict(t.map, t.rules, data)
	_check(old.wages.wage_from_day == 4 and old.castle.petitions.is_empty(), "옛 저장: 징세소가 있으면 다음 날부터 · 남은 품삯 청원은 버림 (%d)" % old.wages.wage_from_day)
	data.buildings = data.buildings.filter(func(b: Dictionary) -> bool: return b.id != "tax_office")
	_check(TerritoryLogic.from_dict(t.map, t.rules, data).wages.wage_from_day == -1, "옛 저장: 징세소가 없으면 아직")


func _sell_price(t: TerritoryLogic, id: String) -> int:
	return int(t.shop.sell_entries().filter(func(e: Dictionary) -> bool: return e.id == id)[0].price)


func _test_shop_prices() -> void:
	# ① 상점이 없으면 안 돌아감 · 완공 다음 06:00에 첫 기간
	var t := _wage_town(100, 0)
	var m: MarketLogic = t.shop.market
	t.rng.seed = 5
	_check(m.morning().is_empty() and not m.on(), "상점이 없으면 시세 없음")
	t.day = 5
	_hut(t, "shop", Vector2i(0, 0))
	_check(not m.on() and _sell_price(t, "wood") == 5 and m.todo_text() == "", "완공한 날엔 아직 기본 값")
	t.day = 6
	m.morning()
	_check(m.on() and m.start_day == 6 and MarketLogic.RAWS.has(String(m.wanted[0].id)) and m.contract.is_empty(), "만드는 건물이 없으면: ①은 원료에서 · 계약 없음")
	# ② 만드는 건물이 있는 가공품만 ① · 겹치지 않음 · 3일마다
	var mill := _hut(t, "sawmill", Vector2i(4, 0), [t.book.people[0], t.book.people[1]])
	_hut(t, "brick_kiln", Vector2i(8, 0))
	var good: bool = true
	var days: Array[int] = []
	var last: int = m.start_day
	for d in range(7, 67):
		t.day = d
		m.morning()
		if m.start_day != last:
			days.append(m.start_day - last)
			last = m.start_day
			var ids: Array = [m.wanted[0].id, m.wanted[1].id, m.glut.id]
			good = good and String(ids[0]) in ["plank", "brick"] and ids[0] != ids[1] and not ids.slice(0, 2).has(ids[2]) and MarketLogic.RAWS.has(String(ids[2])) and String(m.contract.item) in ["plank", "brick"] and m.contract.item != ids[0]
	_check(days.size() == 20 and days.all(func(n: int) -> bool: return n == 3), "시세는 3일마다 바뀜 (%s)" % [days])
	_check(good, "①은 만드는 건물이 있는 가공품 · 셋이 서로 다름 · 계약은 ①과 다른 가공품")
	# ③ 값: 찾는 것 · 넘쳐 나는 것 · 3번째 묶음 ×0.7 · 순서
	t.day = 5
	m.start_day = 5
	m.fair_extra = {}
	m.sold_today = {}
	m.sold_day = 5
	m.wanted.assign([{"id": "brick", "mult": 1.8}, {"id": "ore", "mult": 1.5}])
	m.glut = {"id": "wood", "mult": 0.6}
	_check(_sell_price(t, "brick") == 36 and _sell_price(t, "ore") == 15 and _sell_price(t, "wood") == 3 and _sell_price(t, "plank") == 20, "값: 벽돌 20 → 36 · 철광석 10 → 15 · 나무 5 → 3 · 판자 그대로")
	var order: Array = t.shop.sell_entries().filter(func(e: Dictionary) -> bool: return e.kind == "resource").map(func(e: Dictionary) -> String: return e.id)
	_check(order.slice(0, 2).has("brick") and order.slice(0, 2).has("ore") and order[-1] == "wood", "팔기 순서: 찾는 것 먼저 · 넘쳐 나는 것 끝")
	t.logistics.capacity("brick")
	t.brick = 50
	var gold: int = t.gold
	for i in 3:
		t.shop.sell("resource", "brick")
	_check(t.gold == gold + 36 + 36 + 26 and m.reasons("brick") == ["상인이 찾음 ×1.8", "오늘 많이 팖 ×0.7"] and _sell_price(t, "ore") == 15, "같은 날 3번째 묶음 ×0.7 (36 · 36 · 26) · 다른 물건은 그대로 (%d)" % (t.gold - gold))
	t.day = 6
	m.morning()
	_check(_sell_price(t, "brick") == 36, "다음 날 06:00: 많이 팖이 풀림")
	# ④ 장날 ③ 하루만
	t.day = 11
	m.start_day = 10
	m.morning()
	_check(m.wanted_now().size() == 3 and bool(m.wanted_now()[2].fair) and m.news().contains("장날"), "장날: 찾는 것 하나 더 (%s)" % m.news())
	t.day = 12
	m.morning()
	_check(m.wanted_now().size() == 2 and m.news() == "", "장날 다음 날: 둘로 돌아감 · 결산 창 줄 없음")
	# ⑤ 계약: 양 · 보상 · 넘기기
	t.day = 13
	t.wages.reset_flow()
	m.contract = {}
	m.wanted.assign([{"id": "brick", "mult": 1.8}, {"id": "ore", "mult": 1.5}])
	m.start_day = 13
	m._offer()
	var want: int = clampi(ceili(float(t.daily_yield(mill).plank) * 2.0 / 5.0) * 5, 10, 60)
	_check(m.contract.item == "plank" and int(m.contract.qty) == want and want > 10 and int(m.contract.reward) == ceili(want / 10.0 * 20 * 1.3 / 5.0 - 0.0001) * 5 and int(m.contract.deadline_day) == 15, "계약: 하루 생산량 × 2 = 판자 %d · 금화 %d · 15일까지" % [int(m.contract.qty), int(m.contract.reward)])
	_check(m.todo_text() == "상인의 계약 제안 (상점)" and m.contract_text().begins_with("사흘 안에 판자"), "할 일: 제안 줄")
	t.plank = want - 1
	m.accept()
	_check(m.todo_text() == "상인 계약: 판자 %d / %d · 2일 남음" % [want - 1, want] and m.deliver().is_empty(), "받으면 진행 줄 · 모자라면 못 넘김 (%s)" % m.todo_text())
	t.plank = want + 3
	t.minute = 960
	_check(m.deliver().is_empty(), "문 닫힌 시간엔 못 넘김")
	t.minute = 0
	gold = t.gold
	var pay: int = int(m.contract.reward)
	m.deliver()
	_check(t.plank == 3 and t.gold == gold + pay and int(t.wages.today.contract) == pay and int(t.wages.today.sale) == 0 and m.streak == 1 and m.contract.is_empty(), "넘기기: 판자 −%d · 금화 +%d · 장부 「상인 계약」 줄" % [want, pay])
	# ⑥ 빵 계약은 빵집 음식으로
	var bakery := _hut(t, "bakery", Vector2i(12, 0), [t.book.people[2]])
	_check(m.daily_output("bread") > 0.0, "빵 하루 생산량 (%.1f)" % m.daily_output("bread"))
	t.kitchen.add_dish(int(bakery.uid), "bread", 30)
	m.contract = {"item": "bread", "qty": 30, "reward": 90, "deadline_day": 15, "state": "accepted"}
	m.deliver()
	_check(t.kitchen.total_kind("bread") == 0 and m.streak == 2, "빵 30 넘기기 (빵집에서 나감)")
	# ⑦ 세 번 이어서 → 단골: 무기 칸 2 · 보상 ×1.2
	m.contract = {"item": "plank", "qty": 0, "reward": 5, "deadline_day": 15, "state": "accepted"}
	var said: Array[String] = m.deliver()
	t.day = 14
	var guns: int = t.shop.buy_entries().filter(func(e: Dictionary) -> bool: return e.kind == "gear" and not e.festival).size()
	_check(m.regular and said.size() == 2 and guns == 2, "3번 지키면 단골 · 무기 칸 2 (%d)" % guns)
	m._offer()
	_check(int(m.contract.reward) == ceili(want / 10.0 * 20 * 1.3 * 1.2 / 5.0 - 0.0001) * 5 or m.contract.item != "plank", "단골 보상 ×1.2 (%s)" % m.contract)
	# ⑧ 저장 · 불러오기
	m.accept()
	var back := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(back.shop.market.to_dict() == m.to_dict(), "저장 · 불러오기: 시세 · 계약 · 단골")
	var old := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict()).replace("\"market\":", "\"none\":")))
	_check(not old.shop.market.on(), "옛 저장: 다음 06:00에 시작")
	# ⑨ 기한 22:00를 넘기면 이어 지킨 수 0 · 단골 풀림 (벌은 그것뿐). 제안만 받은 것은 그냥 사라짐
	t.day = int(m.contract.deadline_day)
	t.minute = 959
	var lines: Array[String] = []
	m.lapse(lines)
	_check(lines.is_empty() and m.accepted(), "마지막 날 22:00 전엔 아직 살아 있음")
	t.minute = 960
	gold = t.gold
	var suspicion: int = t.suspicion
	m.lapse(lines)
	_check(lines.size() == 1 and m.streak == 0 and not m.regular and m.contract.is_empty() and t.gold == gold and t.suspicion == suspicion, "기한을 넘기면 0 / 3 · 단골 풀림 · 벌금 없음")
	m.streak = 2
	m._offer()
	m.lapse(lines)
	_check(m.contract.is_empty() and m.streak == 2, "안 받은 제안은 그냥 사라짐")
	t.minute = 0
	m._offer()
	m.accept()
	m.abandon()
	_check(m.streak == 0 and m.contract.is_empty(), "포기하면 이어 지킨 수 0")
	# ⑩ 하루 흐름: 22:00에 기한이 지남 · 다음 06:00에 새 기간
	t = _wage_town(100, 0)
	m = t.shop.market
	_hut(t, "shop", Vector2i(0, 0))
	t.day = 9
	m.start_day = 7
	m.wanted.assign([{"id": "brick", "mult": 1.8}, {"id": "ore", "mult": 1.5}])
	m.glut = {"id": "wood", "mult": 0.6}
	m.streak = 2
	m.contract = {"item": "plank", "qty": 60, "reward": 5, "deadline_day": 9, "state": "accepted"}
	t.day_started = true
	t.minute = 940
	t.hour = 15
	t.work_until(959)
	_check(m.accepted(), "21:59: 계약이 살아 있음")
	t.work_until(965)
	_check(m.contract.is_empty() and m.streak == 0, "22:00: 어김")


func _test_hiring() -> void:
	# ① 숙련 지원자
	var t := _wage_town(20, 0)
	var gate: GateLogic = t.gate
	gate.applicants.assign([gate._make_skilled("smith")])
	var a: Dictionary = gate.applicants[0]
	_check(int(a.fee) == 30 and int(a.person.skills.smith) == 3 and a.person.traits.size() == 1, "숙련 지원자: 계약금 30 · ★3 솜씨 하나 · 특성 하나")
	_check(gate.accept(0, GateLogic.AUTO_HOME) == "" and gate.applicants.size() == 1, "금화가 모자라면 계약 안 됨")
	t.gold = 100
	t.wages.reset_flow()
	gate.accept(0, GateLogic.AUTO_HOME)
	var hired: Dictionary = t.book.people[-1]
	_check(t.gold == 70 and bool(hired.paid) and t.wages.star_wage(hired) == 4 and t.wages.wage_of(hired) == 0 and int(t.wages.today.detail.spent["계약금"]) == 30, "계약: 금화 −30 · 일하면 하루 4 (일터가 없으면 0) · 장부에 계약금")
	gate.opening = true
	var fees: int = 0
	t.rules.skilled_applicant_chance = 1.0
	for i in 30:
		t.minute = 60 * (i % 10 + 1)
		gate.visit_hour()
	for x in gate.applicants:
		fees += int(x.get("fee", 0))
	_check(fees == 0, "서장 동안엔 숙련 지원자 없음")
	gate.opening = false
	gate.applicants.clear()
	# ② 구인 공고
	_check(gate.notice_block() != "", "선술집이 없으면 공고 못 냄")
	_hut(t, "tavern", Vector2i(0, 0), [t.book.people[0]])
	t.minute = 60
	t.gold = 100
	gate.post_notice("smith")
	_check(t.gold == 80 and gate.notice_block() != "" and gate.notice_at > 60 and gate.notice_at <= 240, "공고 10 + 솜씨 10 · 하루 한 번 · 3시간 안 (%d분)" % gate.notice_at)
	_check(gate.notice_tick() == "", "아직 안 옴")
	t.minute = gate.notice_at
	var came: String = gate.notice_tick()
	_check(came != "" and gate.applicants.size() in [1, 2] and int(gate.applicants[0].person.skills.get("smith", 0)) >= 2, "공고를 보고 1~2명 · 한 명은 대장일 ★2 이상 (%s)" % came)
	# 무너진 벽 뒤의 연구 (주거 · 피 갈래 빼고)는 금화도 냄 (C-193, 값은 C-334: 40 ~ 120) · 시간은 그대로
	for rid: String in ResearchLogic.order():
		var rd: ResearchData = ResearchLogic.data(rid)
		if rd.lab_level >= 2 and not rd.lane in ["home", "blood"]:
			_check(int(rd.cost.get("gold", 0)) >= 40 and int(rd.cost.gold) <= 120, "연구 %s (%d시간): 금화 %d" % [rd.display_name, rd.hours, int(rd.cost.get("gold", 0))])
	var lab: TerritoryLogic = _wage_town(100, 0)
	lab.research.open = true
	lab.research.level = 2
	lab.research.mark_done("bellows")
	var steel_cost: Dictionary = ResearchLogic.data("smelting").cost
	for key: String in steel_cost:
		if key != "gold":
			lab.logistics.add(key, int(steel_cost[key]))
	lab.gold = int(steel_cost.gold) - 1
	_check(not lab.research.can_start(lab, "smelting"), "금화가 모자라면 연구 못 시작")
	lab.gold = 100
	_check(lab.research.start(lab, "smelting") and lab.gold == 100 - int(steel_cost.gold) and lab.research.left_min == 20 * 60, "연구 시작: 금화가 빠지고 시간은 20시간 (%d)" % lab.gold)
	# ②-2 선술집 레벨 (C-192): 2레벨 지원자 +1 · 숙련 45%, 3레벨 하루 두 번 (두 번째 +10 · 덤 없음)
	var bar: Dictionary = t.buildings.filter(func(x: Dictionary) -> bool: return x.id == "tavern")[0]
	bar.level = 2
	_check(gate.notice_block() != "" and gate.notice_people(0) == [2, 3] and is_equal_approx(gate.notice_skilled(), 0.45), "선술집 2레벨: 지원자 2~3명 · 숙련 45% · 여전히 하루 한 번")
	bar.level = 3
	t.gold = 100
	t.minute = 300
	_check(gate.notice_block() == "" and gate.notice_cost() == 20 and gate.notice_people(1) == [1, 2], "선술집 3레벨: 두 번째 공고 금화 20 · 지원자 1~2명")
	gate.post_notice()
	_check(t.gold == 80 and gate.notices_today() == 2 and gate.notice_block().contains("2번"), "두 번 붙이면 끝 (%s)" % gate.notice_block())
	var kept: TerritoryLogic = TerritoryLogic.from_dict(t.map, t.rules, t.to_dict())
	_check(kept.gate.notices_today() == 2, "저장 · 불러오기: 오늘 붙인 공고 수")
	gate.applicants.clear()
	t.minute = gate.notice_at
	gate.notice_tick()
	_check(gate.applicants.size() in [1, 2], "두 번째 공고: 1~2명")
	t.day += 1
	t.minute = 60
	_check(gate.notice_block() == "" and gate.notice_cost() == 10, "다음 날: 다시 금화 10")
	gate.post_notice()
	_check(gate.notice_block().contains("기다리는"), "앞 공고 사람이 오기 전엔 두 번째를 못 붙임")
	for x in t.book.seated(bar.uid):
		t.book.unseat(x)
	_check(gate.notice_block().contains("주인장"), "주인장이 없으면 공고 못 냄 (%s)" % gate.notice_block())
	# ③ 품삯 요청 없음 (C-317): ★3이 돼도 새벽에 품삯을 달라고 안 옴
	t = _wage_town(100, 0)
	t.book.people[0].skills = {"farm": 3}
	t.book.people[0].grade = "skilled"
	t.rules.audience_on = false  # 게임 설정: 청원은 꺼 둠
	for d in range(3, 9):
		t.day = d
		_check(t.castle.make_petitions().is_empty(), "%d일 새벽: 알현 없음" % d)
	var q: Dictionary = t.book.people[1]
	# ④ 떠나보내기
	t.suspicion = 20
	q.debt = 3
	var before: int = t.book.people.size()
	var line: String = t.book.dismiss(q)
	_check(t.book.people.size() == before - 1 and t.book.by_id(int(q.id)).is_empty() and t.suspicion > 20 and line.contains("+4") and t.wages.total_debt() == 0, "떠나보내기: 그 사람만 · 빚이 있었으면 의심 +2 +2 · 빚은 사라짐 (%s)" % line)
	# ⑤ 빵 · 밀가루 팔기
	var bakery := _hut(t, "bakery", Vector2i(8, 8))
	t.kitchen.add_dish(int(bakery.uid), "bread", 12)
	t.pay({"flour": t.amount_of("flour")})
	t.logistics.add("flour", 10)
	var sells: Array = t.shop.sell_entries()
	var bread: Array = sells.filter(func(e: Dictionary) -> bool: return e.id == "bread")
	_check(bread.size() == 1 and int(bread[0].price) == 15 and sells.any(func(e: Dictionary) -> bool: return e.id == "flour" and int(e.price) == 10), "상점 팔기: 빵 10 = 15 · 밀가루 10 = 10")
	t.gold = 0
	t.wages.reset_flow()
	t.shop.sell("resource", "bread")
	_check(t.gold == 15 and t.kitchen.total_kind("bread") == 2 and t.wages.today.sale == 15, "빵 10을 팔면 빵집에서 빠지고 장부 「판 돈」 +15")


func _test_rule_scale() -> void:
	var t := _flat()
	var sec: SecretLogic = t.secret
	_check(t.rule_scale == 0 and sec.scale_stage() == 0 and sec.scale_name() == "보통", "새 게임: 저울 0 「보통」")
	# 7단계 경계
	var bounds: Dictionary = {-100: -3, -80: -3, -79: -2, -50: -2, -49: -1, -20: -1, -19: 0, 0: 0, 19: 0, 20: 1, 49: 1, 50: 2, 79: 2, 80: 3, 100: 3}
	var wrong: Array = []
	for v: int in bounds:
		t.rule_scale = v
		if sec.scale_stage() != int(bounds[v]):
			wrong.append(v)
	_check(wrong.is_empty(), "7단계 경계 (−80 · −50 · −20 · +20 · +50 · +80), 틀린 값 %s" % [wrong])
	t.rule_scale = 0
	_check(t.add_scale(150, "시험") == 100 and t.rule_scale == 100 and t.add_scale(-300, "시험") == -200 and t.rule_scale == -100, "저울은 −100 ~ +100 안")
	# 보통: 의심 오름 −10% · 새벽 내역에 보임
	t.rule_scale = 0
	t.scale_ledger.clear()
	t.suspicion = 0
	sec.ledger.clear()
	sec.add(10, "시험")
	_check(t.suspicion == 9 and sec.ledger_line().contains("오름 -10%"), "보통 「눈에 안 띄는 영주」: 의심 오름 −10%% (10 → 9) · 내역 %s" % sec.ledger_line())
	# 하루 이동: 0 쪽으로 2, 한 줄
	t.rule_scale = 35
	var report: Array[String] = []
	t._scale_daily(report)
	_check(t.rule_scale == 33 and report[-1].begins_with("저울 +35 → +33 (고마움)") and report[-1].contains("하루 -2"), "새벽: 0 쪽으로 2 (%s)" % report[-1])
	t.rule_scale = -1
	t._scale_daily(report)
	_check(t.rule_scale == 0, "0을 넘어가지 않음 (−1 → 0)")
	# 칭찬 3번 + 노숙 0 · 굶주림 0 사흘 → 고마움
	var g := _flat()
	g.food = 999
	_built(g, "house", Vector2i(0, 0))
	g.residents = 2
	_plain(g)
	g.book.assign_homes()
	for p in g.book.people:
		p.satiety = 100
		g.book.add_memory_text(p, "test_joy", "기쁨", 40, 9)
	g.rule_scale = 15
	for i in 3:
		g.castle.summon_day = -1
		g.castle.summon(int(g.book.people[0].id), true)
		var lines: Array[String] = []
		g._scale_daily(lines)
	_check(g.book.homeless().is_empty() and g.rule_scale >= 20 and g.secret.scale_name() == "고마움", "칭찬 +2 · 노숙 · 굶주림 없음 +1 · 기분 70↑ +1 · 하루 −2 사흘 → 고마움 (15 → %d)" % g.rule_scale)
	g.castle.summon_day = -1
	var warned: int = g.rule_scale
	g.castle.summon(int(g.book.people[1].id), false)
	_check(g.rule_scale == warned - 3 and int(g.scale_ledger.get("경고", 0)) == -3, "알현 경고: 저울 −3")
	# 교수대 + 처형 → 엄격 (퇴근 1시간 일찍 · 눈빛 5시간 · 설득 +10%p)
	var h := _flat()
	h.food = 999
	_built(h, "house", Vector2i(0, 0))
	h.residents = 2
	_plain(h)
	h.castle.add_prisoner("bandit")
	var gallows: Dictionary = _put_building(h, "gallows", Vector2i(6, 0))
	h._on_completed(gallows, "완공", [] as Array[String])
	h.castle.prisoner_action(int(h.castle.prisoners[0].id), "execute")
	_check(h.rule_scale == -20 and h.secret.scale_name() == "엄격", "교수대 −10 + 처형 −10 → −20 「엄격」 (%d)" % h.rule_scale)
	_check(h.work_end() == h.work_hours * 60 - 60 and h.life.gaze_minutes() == h.rules.gaze_minutes + 60, "엄격: 근무 끝 1시간 일찍 (22 → 21시) · 창가의 눈빛 4 → 5시간")
	h.castle.add_prisoner("bandit")
	_check(is_equal_approx(h.castle.persuade_chance(h.castle.prisoners[0]), h.rules.persuade_base + 0.1), "엄격: 포로 설득 +10%p")
	# 얼어붙은 마을: 기분 최대 70 · 혼잣말 없음
	h.rule_scale = -90
	h.book.add_memory_text(h.book.people[0], "test_joy", "기쁨", 90, 3)
	_check(h.book.mood(h.book.people[0]) == 70 and ChatterLogic.new(h).pick(h.rng).is_empty(), "얼어붙은 마을: 기분 최대 70 · 혼잣말 없음")
	# 성녀 영주: 마녀 재판 막힘 · 「마을이 감싸 줌」 한 번만
	var s := _flat()
	s.book.add_new(3, "migrant")
	s.rule_scale = 90
	s.day = 10
	s.secret.high_seen_day = 5
	_check(s.secret.trial_due() and not s.secret.trial_open() and s.secret.trial_block() == "영지민들이 따르지 않아요", "성녀 영주: 마녀 재판 못 함 (서재 회색 버튼)")
	s.suspicion = 95
	s.secret.add(10, "시험")
	_check(s.suspicion == 90 and s.secret.embraced and s.secret.crusade_day < 0, "의심 100이 되는 날: 마을이 감싸 줌 → 90")
	s.secret.add(20, "시험")
	_check(s.suspicion == 100 and s.secret.crusade_day == s.day + 1, "감싸 줌은 한 번뿐: 두 번째 100은 교단의 진격 예고")
	s.rule_scale = 0
	_check(s.secret.trial_open(), "보통으로 돌아오면 마녀 재판 다시 열림")
	# 저장 · 옛 저장 (영지민마다 공포) → 저울
	s.rule_scale = -37
	var copy := TerritoryLogic.from_dict(s.map, s.rules, JSON.parse_string(JSON.stringify(s.to_dict())))
	_check(copy.rule_scale == -37 and copy.secret.embraced, "저장 → 불러오기: 저울 · 감싸 줌 그대로")
	var old: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	old.erase("rule_scale")
	var fears: Array = [50, 30, 40]
	for i in (old.book.people as Array).size():
		old.book.people[i]["fear"] = fears[i % fears.size()]
	var loaded := TerritoryLogic.from_dict(s.map, s.rules, old)
	_check(loaded.rule_scale == -32 and loaded.book.people.all(func(p: Dictionary) -> bool: return not p.has("fear")), "옛 저장: 공포 평균 40 × 0.8 → 저울 −32, 개인 공포는 지움 (%d)" % loaded.rule_scale)


## 기분을 target으로 맞춤 (시험 기억 하나로 차이를 메움)
func _set_mood(t: TerritoryLogic, p: Dictionary, target: int) -> void:
	t.book.add_memory_text(p, "test_mood", "시험", 0, 99)
	var now: int = t.book.mood(p)
	t.book.add_memory_text(p, "test_mood", "시험", target - now, 99)


## C-158: 영지민 태도 7종 (residents.md 4-1장)
func _test_attitude() -> void:
	var t := _flat()
	t.book.add_new(6, "migrant")
	_plain(t)
	var book: ResidentBook = t.book
	var p: Dictionary = book.people[0]
	# 경계: [저울, 기분, low_days, 태도]
	var cases: Array = [[0, 50, 0, "follow"], [50, 70, 0, "adore"], [49, 70, 0, "follow"], [50, 69, 0, "follow"],
		[-20, 40, 0, "wary"], [-19, 40, 0, "follow"], [-20, 41, 0, "follow"], [-49, 20, 0, "wary"],
		[-50, 31, 0, "scared"], [-50, 30, 0, "grudge"], [-90, 10, 0, "grudge"], [-49, 41, 0, "follow"],
		[0, 15, 2, "leaving"], [0, 15, 1, "follow"], [0, 16, 2, "follow"], [-30, 10, 2, "leaving"], [-50, 10, 5, "grudge"]]
	var wrong: Array = []
	for c: Array in cases:
		t.rule_scale = int(c[0])
		_set_mood(t, p, int(c[1]))
		p.low_days = int(c[2])
		if book.attitude(p) != String(c[3]):
			wrong.append("%s → %s" % [c, book.attitude(p)])
	_check(wrong.is_empty(), "태도 경계 (경애 70 · +50 / 눈치 40 · −20 ~ −49 / 겁먹음 −50 · 30 초과 / 원망 30↓ / 떠날 마음 15↓ 2일째 · −50 초과), 틀린 것 %s" % [wrong])
	p.low_days = 0
	p.traits = ["worshipper"]
	t.rule_scale = -90
	_check(book.attitude(p) == "worship", "뱀파이어 숭배자 = 숭배 (저울 · 기분과 상관없음)")
	# 특성 4
	var trait_cases: Array = [["coward", -20, 50, "scared"], ["coward", -19, 50, "follow"], ["pious", 60, 75, "follow"], ["pious", 80, 75, "adore"],
		["stubborn", -60, 50, "grudge"], ["chatty", -30, 35, "follow"], ["", -30, 35, "wary"]]
	wrong.clear()
	for c: Array in trait_cases:
		p.traits = [String(c[0])] if String(c[0]) != "" else []
		t.rule_scale = int(c[1])
		_set_mood(t, p, int(c[2]))
		if book.attitude(p) != String(c[3]):
			wrong.append("%s → %s" % [c, book.attitude(p)])
	_check(wrong.is_empty(), "특성: 겁쟁이 −20↓ 겁먹음 · 신앙심 깊음 경애는 +80↑ · 고집쟁이 겁먹음 대신 원망 · 수다쟁이 눈치 대신 따름, 틀린 것 %s" % [wrong])
	p.traits = []
	_check(book.attitude_reason(p).contains("저울 -30") and book.attitude_reason(p).ends_with("→ 눈치"), "이유 한 줄: %s" % book.attitude_reason(p))
	# 효과: 밀고는 원망만 · 경애는 의심 사건에 안 낌
	var a: Dictionary = book.people[1]
	var b: Dictionary = book.people[2]
	t.rule_scale = -60
	for q in book.people:
		_set_mood(t, q, 50)
	_set_mood(t, a, 25)
	_check(book.attitude(a) == "grudge" and book.attitude(b) == "scared" and t.secret.informant_at_gate(), "저울 −60 · 기분 25 = 원망 (기분 50 = 겁먹음) → 밀고자")
	var chance: float = t.rules.informant_chance
	t.rules.informant_chance = 1.0
	var report: Array[String] = []
	var before: int = book.people.size()
	t.secret.daily(report)
	t.rules.informant_chance = chance
	_check(book.by_id(a.id).is_empty() and book.people.size() == before - 1, "밀고: 원망인 사람만 일러바치고 떠남 (%d → %d명)" % [before, book.people.size()])
	_check(book.with_attitude("grudge").is_empty() and not t.secret.informant_at_gate(), "원망이 없으면 진격 밀고자도 없음")
	# 효율: 겁먹음만 공포의 길 +10% · 경애 +5%
	var eff_scared: float = book.efficiency(b)
	t.rule_scale = 0
	var eff_plain: float = book.efficiency(b)
	_check(is_equal_approx(eff_scared - eff_plain, 0.1), "공포의 길 효율 +10%%는 겁먹은 영지민이 받음 (%.2f → %.2f)" % [eff_plain, eff_scared])
	t.rule_scale = 60
	_set_mood(t, b, 75)
	var adore_eff: float = book.efficiency(b)
	_set_mood(t, b, 69)
	_check(book.attitude(b) == "follow" and is_equal_approx(adore_eff - book.efficiency(b), t.rules.attitude_adore_eff), "경애 효율 +5%")
	# 의심 사건: 경애 · 숭배는 안 낌
	for q in book.people:
		_set_mood(t, q, 75)
	var keep: Dictionary = book.people[-1]
	_set_mood(t, keep, 50)
	var picked: Dictionary = {}
	t.suspicion = 0
	for i in 30:
		t.secret.event = {}
		t.secret.event_day = -1
		t.day = 10 + i
		var morning: Array[String] = []
		t.secret.morning(morning)
		if not t.secret.event.is_empty():
			picked[int(t.secret.event.person)] = true
	_check(picked.size() == 1 and picked.has(int(keep.id)), "저울 +60 · 기분 75 = 경애 → 의심 사건 대상에서 빠짐 (고른 사람 %s, 경애 아닌 사람 %d)" % [picked.keys(), keep.id])
	# 민병 = 경애 수까지
	t.rule_scale = 60
	for q in book.people:
		_set_mood(t, q, 50)
	_set_mood(t, book.people[0], 80)
	_check(t.secret.militia_count() == 1, "자애의 길 민병 2칸이라도 경애 1명이면 1칸 (%d)" % t.secret.militia_count())
	# 떠날 마음: 기분 15↓ 이틀째 ⚠ → 다음 날 떠남
	t.rule_scale = 0
	var sad: Dictionary = book.people[0]
	_set_mood(t, sad, 5)
	sad.low_days = 0
	var lines: Array[String] = []
	book.end_of_day(lines)
	_check(book.attitude(sad) != "leaving", "기분 15↓ 첫날: 아직 떠날 마음 아님")
	lines.clear()
	book.end_of_day(lines)
	_check(book.attitude(sad) == "leaving" and lines.any(func(l: String) -> bool: return l.begins_with("⚠ %s" % sad.name)) and book.head_icon(sad) == "leaving", "이틀째: 떠날 마음 · 새벽 소식 ⚠ · 머리 위 ⚠ (%s)" % [lines])
	book.end_of_day(lines)
	_check(book.by_id(sad.id).is_empty(), "다음 날 떠남")
	# 머리 위 아이콘 우선순위 (하나만)
	t.food = 999  # 하루치가 모자라면 모두 「배고픔」 (C-307)
	var h: Dictionary = book.people[0]
	_set_mood(t, h, 50)
	h.low_days = 0
	h.satiety = 100
	h.blood_vol = 100
	h.fatigue = 0
	h.down = false
	t.rule_scale = 0
	_check(book.head_icon(h) == "", "아무 일 없으면 아이콘 없음")
	t.rule_scale = 60
	_set_mood(t, h, 80)
	_check(book.head_icon(h) == "adore", "경애 ♥")
	h.blood_vol = 40
	_check(book.head_icon(h) == "anemia", "빈혈 > 경애")
	h.satiety = 20
	_check(book.head_icon(h) == "hungry", "배고픔 > 빈혈")
	t.rule_scale = -60
	_set_mood(t, h, 20)
	_check(book.head_icon(h) == "grudge", "원망 > 배고픔")
	h.fatigue = 100
	_check(book.head_icon(h) == "down", "쓰러짐 > 원망")
	h.blood_vol = 10
	_check(book.head_icon(h) == "severe_anemia", "심한 빈혈 > 쓰러짐")
	h.satiety = 0
	_check(book.head_icon(h) == "starving", "굶주림 > 심한 빈혈")
	t.rule_scale = 0
	_set_mood(t, h, 5)
	h.low_days = 2
	_check(book.head_icon(h) == "leaving", "떠날 마음 > 굶주림")
	# 막대 단계 이름 (값 경계는 그대로)
	var bars: Array = [["mood", 80, "신남"], ["mood", 79, ""], ["mood", 30, "우울"], ["mood", 15, "절망"], ["satiety", 70, "배부름"], ["satiety", 29, "배고픔"], ["satiety", 9, "굶주림"],
		["fatigue", 10, "개운함"], ["fatigue", 30, "지침"], ["fatigue", 60, "녹초"], ["fatigue", 80, "쓰러짐"], ["blood_vol", 80, "넉넉함"], ["blood_vol", 50, "빈혈"], ["blood_vol", 25, "심한 빈혈"]]
	wrong.clear()
	for c: Array in bars:
		if book.bar_stage_text(String(c[0]), int(c[1])) != String(c[2]):
			wrong.append(c)
	_check(wrong.is_empty(), "막대 단계 이름 (기분 · 포만 · 피로 · 혈액량), 틀린 것 %s" % [wrong])
	# 혼잣말: 태도 말 · 겁먹음은 말 없음
	var talk := ChatterLogic.new(t)
	t.rule_scale = 60
	_set_mood(t, h, 80)
	h.low_days = 0
	h.satiety = 100
	h.blood_vol = 100
	h.fatigue = 0
	_check(talk.topics(h).any(func(x: Dictionary) -> bool: return x.key == "att_adore"), "경애 혼잣말 「영주님 기침이…」")
	t.rule_scale = -60
	_set_mood(t, h, 50)
	_check(not talk.topics(h).any(func(x: Dictionary) -> bool: return String(x.group) == "mood"), "겁먹음은 말 없음 (떨림 아이콘만)")


## C-159: 저울 사건 6개 (day-events.md 9장)
func _scale_town(scale: int) -> TerritoryLogic:
	var t := _flat()
	t.book.add_new(6, "migrant")
	_plain(t)
	for p in t.book.people:
		_set_mood(t, p, 50)
	t.rule_scale = scale
	t.day = 4
	t.secret.event = {}
	return t


func _test_scale_events() -> void:
	var se: ScaleEvents
	# 조건: 저울 단계마다 나올 수 있는 사건 (표 순서 = 끝 쪽 먼저)
	var t := _scale_town(-25)
	_check(str(t.scale_events.possible()) == str(["closed_evening"]), "저울 −25: 문 닫힌 저녁만 (%s)" % [t.scale_events.possible()])
	t.rule_scale = -19
	_check(t.scale_events.possible().is_empty(), "저울 −19: 없음")
	t.rule_scale = -60
	_check(str(t.scale_events.possible()) == str(["closed_evening"]), "저울 −60 · 원망 0명: 밤의 편지 안 나옴")
	_set_mood(t, t.book.people[0], 20)
	_set_mood(t, t.book.people[1], 20)
	_check(t.book.with_attitude("grudge").size() == 2 and str(t.scale_events.possible()) == str(["night_letter", "closed_evening"]), "저울 −60 · 원망 2명: 밤의 편지 (%s)" % [t.scale_events.possible()])
	t.rule_scale = 30
	_check(str(t.scale_events.possible()) == str(["flowers"]), "저울 +30: 창가의 꽃")
	t.rule_scale = 60
	_check(str(t.scale_events.possible()) == str(["cough_syrup", "flowers"]), "저울 +60: 기침약 · 창가의 꽃")
	t.rule_scale = 85
	_check(not t.scale_events.possible().has("shield"), "저울 +85라도 오늘 의심 사건이 없으면 감싸 주기 없음")
	# 1~3일 막힘
	var early := _scale_town(-85)
	early.day = 3
	var lines: Array[String] = []
	early.scale_events.morning(lines)
	_check(early.scale_events.possible().is_empty() and early.scale_events.event.is_empty(), "1~3일엔 안 나옴")
	# 저울 −85, 4일: 야반도주 → [보내 준다] 그 가족이 떠남
	var f := _scale_town(-85)
	var a: Dictionary = f.book.people[0]
	var b: Dictionary = f.book.people[1]
	a.family = [b.id]
	b.family = [a.id]
	_set_mood(f, a, 10)
	f.scale_events.morning(lines)
	se = f.scale_events
	_check(se.event.get("id", "") == "night_flight" and int(se.event.person) == a.id, "저울 −85 · 4일: 야반도주 (기분 가장 낮은 %s네)" % a.name)
	_check(se.due().is_empty(), "정한 시각 전엔 안 뜸")
	f.minute = int(se.event.minute)
	var due: Dictionary = se.due()
	_check(String(due.get("text", "")).contains(a.name) and due.choices.size() == 2, "시각이 되면 뜸 (이름이 글에)")
	var pop: int = f.book.people.size()
	var sus: int = f.suspicion
	var line: String = se.answer("let_go")
	_check(f.book.by_id(a.id).is_empty() and f.book.by_id(b.id).is_empty() and f.book.people.size() == pop - 2, "[보내 준다]: 그 가족 2명이 떠남 (%s)" % line)
	_check(f.rule_scale == -82 and f.suspicion > sus and se.due().is_empty() and se.answer("hold") == "", "저울 +3 · 의심 + · 한 번만 고름")
	# 5일 간격: 다음 날은 다른 사건, 5일 뒤 다시
	f.day = 5
	f.minute = 0
	se.morning(lines)
	_check(se.event.get("id", "") == "closed_evening", "다음 날: 야반도주는 5일 간격 → 문 닫힌 저녁 (%s)" % se.event.get("id", ""))
	f.day = 8
	_check(not se.possible().has("night_flight"), "8일 (4일 뒤): 아직 막힘")
	f.day = 9
	_check(se.possible().has("night_flight"), "9일 (5일 뒤): 다시 나옴")
	# [붙잡는다]: 저울 −5 · 그 가족 기분 −10 (5일)
	var h := _scale_town(-85)
	var h_pop: int = h.book.people.size()
	h.scale_events.morning(lines)
	var who: Dictionary = h.book.by_id(int(h.scale_events.event.person))
	h.scale_events.answer("hold")
	_check(h.rule_scale == -90 and who.memories.any(func(m: Dictionary) -> bool: return int(m.value) == -10 and int(m.days) == 5) and h.book.people.size() == h_pop, "[붙잡는다]: 저울 −5 · 기분 −10 (5일) · 아무도 안 떠남")
	# 밤의 편지: 쓴 사람 = 원망
	var l := _scale_town(-60)
	_set_mood(l, l.book.people[2], 20)
	_set_mood(l, l.book.people[3], 20)
	l.scale_events.morning(lines)
	var writer: Dictionary = l.book.by_id(int(l.scale_events.event.get("person", 0)))
	_check(l.scale_events.event.get("id", "") == "night_letter" and l.book.attitude(writer) == "grudge", "밤의 편지: 쓴 사람은 「원망」")
	l.scale_events.answer("summon")
	_check(l.rule_scale == -65 and writer.memories.any(func(m: Dictionary) -> bool: return int(m.value) == -5 and int(m.days) == 3), "[쓴 사람을 부른다]: 저울 −5 · 그 사람 기분 −5 (3일)")
	var l2 := _scale_town(-60)
	_set_mood(l2, l2.book.people[2], 20)
	_set_mood(l2, l2.book.people[3], 20)
	l2.scale_events.morning(lines)
	l2.suspicion = 10
	l2.scale_events.answer("rewrite")
	_check(l2.suspicion > 10 and l2.rule_scale == -60, "[편지를 고쳐 쓴다]: 의심 +")
	# 문 닫힌 저녁: 금화가 모자라면 소문 못 냄
	var c := _scale_town(-25)
	c.scale_events.morning(lines)
	var rumor: Dictionary = (c.scale_events.data("closed_evening").choices as Array)[1]
	c.gold = 10
	_check(c.scale_events.choice_block_reason(rumor) != "" and c.scale_events.answer("rumor") == "", "금화 20이 없으면 [소문을 낸다] 못 고름")
	c.gold = 50
	c.scale_events.answer("rumor")
	_check(c.gold == 30 and c.rule_scale == -22, "[소문을 낸다]: 금화 −20 · 저울 +3")
	var c2 := _scale_town(-25)
	c2.scale_events.morning(lines)
	c2.scale_events.answer("leave_be")
	_check(c2.rule_scale == -26, "[그대로 둔다]: 저울 −1")
	# 창가의 꽃: 답례 빵 = 식량 −5 · 모두 기분 +3 (2일)
	var fl := _scale_town(30)
	fl.food = 20
	fl.scale_events.morning(lines)
	_check(fl.scale_events.event.get("id", "") == "flowers", "저울 +30: 창가의 꽃")
	fl.scale_events.answer("bread")
	_check(fl.food == 15 and fl.book.people.all(func(q: Dictionary) -> bool: return q.memories.any(func(m: Dictionary) -> bool: return int(m.value) == 3 and int(m.days) == 2)), "[답례 빵]: 식량 −5 · 모두 기분 +3 (2일)")
	var fl2 := _scale_town(30)
	fl2.scale_events.morning(lines)
	fl2.scale_events.answer("accept")
	_check(fl2.rule_scale == 31, "[받는다]: 저울 +1")
	# 기침약: 마신다 = 의심 −3 · 대사
	var cs := _scale_town(60)
	cs.suspicion = 20
	cs.scale_events.morning(lines)
	_check(cs.scale_events.event.get("id", "") == "cough_syrup", "저울 +60: 기침약 (꽃보다 먼저)")
	var said: String = cs.scale_events.answer("drink")
	_check(cs.suspicion == 17 and said.contains("끔찍한 맛"), "[마신다]: 의심 −3 · 「…끔찍한 맛이군.」")
	var cs2 := _scale_town(60)
	cs2.suspicion = 20
	cs2.scale_events.morning(lines)
	cs2.scale_events.answer("sebas")
	_check(cs2.suspicion == 20 and cs2.rule_scale == 60, "[세바스가 대신 받음]: 아무 일 없음")
	# 감싸 주기 (저울 +85): 오늘 의심 사건 하나가 없어지고 새벽 소식에 한 줄
	var sh := _scale_town(85)
	sh.secret.event = {"id": "window", "minute": 100, "person": 0, "done": false}
	sh.secret.event_day = sh.day
	var dawn: Array[String] = []
	sh.scale_events.morning(dawn)
	_check(sh.secret.event.is_empty() and sh.scale_events.event.is_empty() and dawn.size() == 1 and dawn[0].begins_with("감싸 주기"), "저울 +85: 감싸 주기 → 의심 사건 없어짐 · 보고 한 줄 (%s)" % [dawn])
	# start_day 순서: 의심 사건을 정한 뒤 감싸 주기
	_check(sh.scale_events.last_day.get("shield", -1) == sh.day, "감싸 주기도 5일 간격")
	# 하루 최대 1개 · 확률 0이면 없음
	var z := _scale_town(-85)
	z.rules.scale_event_chance = 0.0
	z.scale_events.morning(lines)
	_check(z.scale_events.event.is_empty(), "확률 0: 안 나옴")
	# 저장
	var sv := _scale_town(-25)
	sv.scale_events.morning(lines)
	var copy := ScaleEvents.new(sv)
	copy.load_dict(JSON.parse_string(JSON.stringify(sv.scale_events.to_dict())))
	_check(copy.event.get("id", "") == "closed_evening" and int(copy.last_day.get("closed_evening", -1)) == 4 and copy.event_day == 4, "저장 · 불러오기")


## C-161: 의심 10구간 (residents.md 10장)
func _test_suspicion_bands() -> void:
	var t := _scale_town(0)
	var sec: SecretLogic = t.secret
	var cases: Dictionary = {0: 0, 9: 0, 10: 1, 69: 6, 70: 7, 89: 8, 90: 9, 99: 9, 100: 10}
	var ok: bool = true
	for v: int in cases:
		ok = ok and sec.band(v) == int(cases[v])
	_check(ok, "구간 = 의심 ÷ 10 (9/10 · 69/70 · 89/90 경계, 100은 10)")
	# 기분 (상시)
	var p: Dictionary = t.book.people[0]
	t.suspicion = 15
	var m0: int = t.book.mood(p)
	var moods: Array[int] = []
	for v: int in [5, 9, 10, 55, 69, 70, 85, 90, 95]:
		t.suspicion = v
		moods.append(t.book.mood(p) - m0)
	_check(str(moods) == str([3, 3, 0, -3, -3, -5, -5, -8, -8]), "기분: 0~9 +3 · 50~69 −3 · 70~89 −5 · 90~99 −8 (%s)" % [moods])
	t.suspicion = 85
	t.rule_scale = 25
	_check(t.book.mood(p) - m0 == -2, "저울 +20↑ (고마움): − 값 절반 (−5 → −2)")
	t.rule_scale = 5
	t.suspicion = 5
	_check(t.book.mood(p) - m0 == 3, "+3은 저울과 상관없음")
	# 의심 85 + 저울 +60: 경애는 그대로, 다른 사람은 −5 → 절반 −2
	var love := _scale_town(60)
	var fan: Dictionary = love.book.people[0]
	var plain: Dictionary = love.book.people[1]
	love.suspicion = 15
	_set_mood(love, fan, 80)
	var fan0: int = love.book.mood(fan)
	var plain0: int = love.book.mood(plain)
	love.suspicion = 85
	_check(love.book.attitude(fan) == "adore" and love.book.mood(fan) == fan0 and love.book.mood(plain) == plain0 - 2, "의심 85 + 저울 +60: 경애 기분 그대로 (%d) · 다른 사람 −2 (%d → %d)" % [love.book.mood(fan), plain0, love.book.mood(plain)])
	_check(love.book.band_efficiency(fan, love.book.mood(fan)) == 0.0 and is_equal_approx(love.book.band_efficiency(plain, love.book.mood(plain)), -0.1), "경애는 효율 − 안 받음 · 다른 사람 −10%")
	# 효율
	var w := _scale_town(0)
	var pi: Dictionary = w.book.people[0]
	var other: Dictionary = w.book.people[1]
	pi.traits = ["pious"]
	w.suspicion = 25
	var e_pi: float = w.book.efficiency(pi)
	var e_other: float = w.book.efficiency(other)
	w.suspicion = 35
	_check(is_equal_approx(w.book.efficiency(pi), e_pi - 0.05) and is_equal_approx(w.book.efficiency(other), e_other), "30~79: 신앙심만 효율 −5%")
	w.suspicion = 85
	_check(is_equal_approx(w.book.band_efficiency(other, w.book.mood(other)), -0.1) and is_equal_approx(w.book.band_efficiency(pi, w.book.mood(pi)), -0.1), "80↑: 모두 −10% (신앙심 −5%는 79까지)")
	w.rule_scale = -60
	_check(w.book.band_efficiency(other, w.book.mood(other)) == 0.0, "공포의 길 (저울 −60): 80↑ 효율 − 안 받음 (겁에 질려 일함)")
	# 갈림길 지원자
	var g := _scale_town(0)
	g.day = 10
	g.rules.gate_applicants_min = 3
	g.rules.gate_applicants_max = 3
	var counts: Array[int] = []
	for v: int in [25, 30, 69, 70, 89, 90]:
		g.suspicion = v
		counts.append(g.gate.applicant_count(10))
	var base_n: int = counts[1]
	_check(counts[0] == base_n + 1 and counts[2] == base_n and counts[3] == base_n - 1 and counts[4] == base_n - 1 and counts[5] == base_n - 2, "지원자: 0~29 +1 · 70↑ −1 · 90↑ −2 (%s)" % [counts])
	# 떠남: 70↑ 기분 30↓ 하루 10% (시험에선 100%) · 가족째 · 경애 제외 · 저울 −50↓이면 떠남 대신 밀고
	var l := _scale_town(0)
	l.rules.suspicion_bands = l.rules.suspicion_bands.duplicate(true)
	l.rules.suspicion_bands[7].leave = 1.0
	l.rules.suspicion_bands[9].leave = 1.0
	var sad: Dictionary = l.book.people[0]
	var kin: Dictionary = l.book.people[1]
	sad.family = [kin.id]
	kin.family = [sad.id]
	_set_mood(l, sad, 20)
	l.suspicion = 75
	var report: Array[String] = []
	l.secret._band_leave(report)
	_check(l.book.by_id(sad.id).is_empty() and l.book.by_id(kin.id).is_empty() and report.size() == 1 and report[0].contains("가족이") and report[0].contains("의심 70↑"), "70↑: 기분 30↓ 영지민 가족째 떠남 · 새벽 한 줄 (%s)" % [report])
	var stay := _scale_town(0)
	stay.rules.suspicion_bands = stay.rules.suspicion_bands.duplicate(true)
	stay.rules.suspicion_bands[9].leave = 1.0
	for q in stay.book.people:
		_set_mood(stay, q, 20)
	stay.suspicion = 95
	report.clear()
	stay.secret._band_leave(report)
	_check(report.size() == 2, "90↑: 하루 최대 2 (%d)" % report.size())
	stay.rule_scale = -60
	var pop: int = stay.book.people.size()
	report.clear()
	stay.secret._band_leave(report)
	_check(stay.book.people.size() == pop and report.is_empty(), "의심 95 + 저울 −60: 구간 떠남 없음 (밀고 규칙이 대신)")
	var keep := _scale_town(60)
	keep.rules.suspicion_bands = keep.rules.suspicion_bands.duplicate(true)
	keep.rules.suspicion_bands[8].leave = 1.0
	var adored: Dictionary = keep.book.people[0]
	adored.traits = ["worshipper"]
	_set_mood(keep, adored, 20)
	keep.suspicion = 85
	report.clear()
	keep.secret._band_leave(report)
	_check(not keep.book.by_id(adored.id).is_empty(), "저울 +60: 숭배 영지민은 기분이 낮아도 안 떠남")
	# 새벽 한 줄 (구간이 바뀐 날만) · 남작의 보고서 · 최후통첩
	var d := _scale_town(0)
	d.suspicion = 52
	report.clear()
	d.secret.daily(report)
	var first_band: String = "\n".join(report)
	d.suspicion = 61 + d.rules.suspicion_decay
	report.clear()
	d.secret.daily(report)
	var joined: String = "\n".join(report)
	_check(not first_band.contains("마을이 불안해합니다") and joined.contains("→ %d · 감시 — 수도원 교회 핀" % d.suspicion), "새벽: 구간이 바뀐 날만 「의심 a → b · 감시 — …」 (%s)" % joined)
	d.suspicion = 72 + d.rules.suspicion_decay  # 새벽 값 (하루 감소 뒤) 72
	report.clear()
	d.secret.daily(report)
	_check(d.secret.baron_report == "audit" and d.secret.audit_suspicion_limit() == d.rules.audit_suspicion - 10 and "\n".join(report).contains("보고서"), "70↑ · 감찰 전: 남작의 보고서 → 감찰 의심 기준 −10")
	var row: Dictionary = d.audit.ledger().filter(func(x: Dictionary) -> bool: return x.id == "suspicion")[0] if d.audit.has_method("ledger") else {}
	_check(row.is_empty() or String(row.value).contains("%d↓" % (d.rules.audit_suspicion - 10)), "감찰 장부 「의심」 줄도 기준 −10")
	var late := _scale_town(0)
	late.day = late.rules.audit_day + 1
	late.suspicion = 75
	report.clear()
	late.secret.daily(report)
	_check(late.secret.baron_report == "flag" and late.secret.take_baron_flag_report() and late.secret.baron_report == "done" and not late.secret.take_baron_flag_report(), "감찰 뒤: ⚑ +1칸을 한 번 (런이 가져감)")
	var u := _scale_town(0)
	var who: Dictionary = u.book.people[2]
	var mu: int = u.book.mood(who)
	u.suspicion = 93 + u.rules.suspicion_decay  # 새벽 값 93
	var mu_band: int = u.book.mood(who)
	report.clear()
	u.secret.daily(report)
	_check(u.secret.ultimatum_done and u.book.mood(who) == mu_band - u.rules.ultimatum_mood and "\n".join(report).contains("최후통첩"), "90↑ 처음: 최후통첩 모두 기분 −3 (%d → %d → %d)" % [mu, mu_band, u.book.mood(who)])
	report.clear()
	u.secret.daily(report)
	_check(not "\n".join(report).contains("최후통첩"), "최후통첩은 한 번")
	# 늑대 거래 · 늑대 굴 · 수배서 조각
	var wt := _scale_town(0)
	wt.blood = 100
	wt.suspicion = 55
	_check(wt.secret.wolf_trade_block() != "", "늑대 거래: 60 아래는 막힘")
	wt.suspicion = 65
	_check(wt.secret.wolf_trade_block().contains("제안"), "60↑라도 늑대 거래 첫 제안 (C-162) 전엔 막힘")
	wt.secret.wolf_offered = true
	wt.suspicion = 65
	var said: String = wt.secret.wolf_trade("ally")
	_check(said != "" and wt.blood == 100 - wt.rules.wolf_trade_first_blood and wt.secret.wolf_tonight() == "ally", "제안 받은 뒤 첫 거래: 피 10 → 오늘 밤 늑대 지원")
	wt.day += 1
	_check(wt.secret.wolf_tonight() == "" and wt.secret.wolf_trade_block() != "", "다음 날: 지원 없음 · 3일에 한 번")
	wt.day += 2
	_check(wt.secret.wolf_trade_block() == "" and wt.secret.wolf_trade_cost() == wt.rules.wolf_trade_blood, "3일 뒤 다시 (이제 피 20)")
	wt.suspicion = 85
	_check(wt.secret.wolf_den_block() != "", "늑대 굴: 예고된 진격이 없으면 막힘")
	wt.secret.crusade_day = wt.day + 1
	var den_day: int = wt.secret.crusade_day
	_check(wt.secret.wolf_den() != "" and wt.secret.crusade_day == den_day + 1 and wt.secret.wolf_den_block() != "", "80↑ · 진격 예고: 피 50 → 하루 미룸 (한 번)")
	var sc := _scale_town(0)
	sc.suspicion = 50
	var notes: Array[String] = []
	var gold0: int = sc.gold
	sc.secret.night_catches(1, 2, notes)
	_check(sc.suspicion == 45 and sc.gold == gold0 + 2 * sc.rules.bounty_gold and sc.secret.bounty_scraps == 2 and notes.size() == 2, "끄나풀 → 의심 −5 · 사냥꾼 2 → 금화 +30 · 조각 2")
	_check(sc.secret.burn_scraps_block() != "", "조각 2개는 못 태움")
	sc.secret.night_catches(0, 1, notes)
	sc.suspicion = 50
	_check(sc.secret.burn_scraps() != "" and sc.suspicion == 35 and sc.secret.bounty_scraps == 0, "조각 3개 태우기: 의심 −15")
	# 말풍선 · 툴팁 · 저장
	var ch := _scale_town(0)
	ch.suspicion = 5
	var chat := ChatterLogic.new(ch)
	_check(chat.topics(ch.book.people[0]).any(func(x: Dictionary) -> bool: return x.key == "sus0") and chat.table.lines.has("sus0"), "0~9: 말풍선 sus0 「좋은 분」")
	ch.suspicion = 15
	_check(not chat.topics(ch.book.people[0]).any(func(x: Dictionary) -> bool: return String(x.key).begins_with("sus")), "10~29: 의심 말 없음")
	ch.suspicion = 72
	_check(ch.secret.band_tooltip().contains("구간 70~79") and ch.secret.band_tooltip().contains("다음 구간 (80)까지 +8") and ch.secret.band_tooltip().contains("기분 -5"), "툴팁: 구간 · 영지민 줄 · 다음 구간까지 (%s)" % ch.secret.band_tooltip())
	sc.secret.wolf_day = 9
	sc.secret.wolf_pick = "sight"
	sc.secret.baron_report = "audit"
	sc.secret.ultimatum_done = true
	sc.secret.bounty_scraps = 2
	sc.secret.band_seen = 5
	var copy := TerritoryLogic.from_dict(sc.map, sc.rules, JSON.parse_string(JSON.stringify(sc.to_dict())))
	var cs: SecretLogic = copy.secret
	_check(cs.wolf_day == 9 and cs.wolf_pick == "sight" and cs.baron_report == "audit" and cs.ultimatum_done and cs.bounty_scraps == 2 and cs.band_seen == 5, "저장: 구간 · 보고서 · 최후통첩 · 늑대 · 조각")


## C-161: 이웃 영지 (밤 지도 · 공물 · 남 분노 · 남작군 ⚑)
func _test_suspicion_bands_realms() -> void:
	var fr: FieldRules = load("res://data/field/rules.tres")
	var tr: TerritoryRules = load("res://data/territory/rules.tres")
	_check(SecretLogic.band_realm_line(72, "south", fr, tr) == "의심 70↑ — 수도원 적 +1레벨", "밤 지도 한 줄: 「의심 70↑ — 수도원 적 +1레벨」 (%s)" % SecretLogic.band_realm_line(72, "south", fr, tr))
	_check(SecretLogic.band_realm_line(45, "east", fr, tr).contains("끄나풀") and SecretLogic.band_realm_line(45, "west", fr, tr) == "", "45: 동 끄나풀 · 서는 없음")
	_check(SecretLogic.band_realm_line(85, "west", fr, tr).contains("현상금 사냥꾼") and SecretLogic.band_realm_line(85, "west", fr, tr).contains("늑대"), "85: 서 현상금 사냥꾼 · 늑대 거래")
	# NightSuspicion: 첫 전투에만 섞임 · 잡으면 셈 · 레벨 · 시야 · 지원
	var ns := NightSuspicion.new()
	ns.spy = true
	ns.bounty = true
	ns.south_level = 1
	var east: Array[String] = ["bandit", "bandit_archer"]
	var added: Dictionary = ns.add_extras("east", east)
	_check(east.has("baron_spy") and east.has("bounty_hunter") and added.has("spy") and added.has("bounty"), "동 첫 전투: 끄나풀 + 현상금 사냥꾼 (%s)" % [east])
	var east2: Array[String] = ["bandit"]
	_check(ns.add_extras("east", east2).is_empty() and east2.size() == 1, "동 두 번째 전투: 안 섞임")
	var south: Array[String] = ["priest", "silver_monk", "ghoul", "ghoul", "wraith"]
	ns.add_extras("south", south)
	_check(south.size() == 5 and south[-1] == "bounty_hunter" and not south.has("baron_spy"), "남 첫 전투: 5칸이면 마지막을 사냥꾼으로 · 끄나풀은 동만")
	ns.won(added)
	_check(ns.spies_caught == 1 and ns.hunters_caught == 1, "이기면 잡은 셈")
	_check(ns.level_bonus("south") == 1 and ns.level_bonus("east") == 0, "수도원 적 +1레벨 (남만)")
	ns.wolf = "sight"
	_check(ns.sight_bonus("west") == 1 and ns.sight_bonus("north") == 0 and ns.take_ally("west") == "", "늑대 거래 시야: 서 +1칸 · 지원 없음")
	ns.wolf = "ally"
	_check(ns.take_ally("east") == "" and ns.take_ally("west") == "wolf" and ns.take_ally("west") == "", "늑대 지원: 서 전투 한 번")
	var copy := NightSuspicion.from_dict(JSON.parse_string(JSON.stringify(ns.to_dict())))
	_check(copy.fought.has("east") and copy.spies_caught == 1 and copy.wolf_used and copy.south_level == 1, "밤 저장")
	# 런: 공물 값 · 분노 · 강철 막힘
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.territory = _scale_town(0)
	run.dwarf_rage = 50
	run.territory.gold = 999
	run.territory.suspicion = 5
	_check(run.tribute_rage() == fr.rage_tribute + fr.tribute_calm_bonus and run.tribute_cost("gold") == fr.tribute_gold, "0~9: 공물 분노 −20 · 값 그대로")
	run.territory.suspicion = 55
	_check(run.tribute_rage() == fr.rage_tribute and run.tribute_cost("gold") == ceili(fr.tribute_gold * 1.1 - 0.0001), "50↑: 공물 값 +10%% (%d)" % run.tribute_cost("gold"))
	run.territory.suspicion = 75
	_check(run.tribute_cost("gold") == ceili(fr.tribute_gold * 1.2 - 0.0001) and run.tribute_cost("steel") == ceili(fr.tribute_iron * 1.2 - 0.0001), "70↑: +20%")
	run.territory.suspicion = 95
	_check(run.tribute_block("steel").contains("금화만") and run.tribute_block("gold") == "", "90↑: 강철 공물 안 받음 (금화만)")
	var before: int = run.dwarf_rage
	run.pay_tribute("gold")
	_check(run.dwarf_rage == maxi(before - fr.rage_tribute, run.rage_floor()) and run.territory.gold == 999 - ceili(fr.tribute_gold * 1.2 - 0.0001), "공물을 내면 오른 값만큼 금화")


## C-160: 저울과 게임 연결 1차 — 늦은 근무 (공포 −20↓) · 자발적 일손 · 공사 거들기 (자애 +50↑)
func _test_scale_links() -> void:
	var t := _flat()
	var book: ResidentBook = t.book
	var yard := _built(t, "lumber_yard", Vector2i(0, 0))
	var quarry := _built(t, "quarry", Vector2i(8, 0))
	var shop := _built(t, "carpenter", Vector2i(0, 8))
	book.people.clear()
	var a: Dictionary = book.add(book.make("migrant", "human", {"name": "가", "skills": {"wood": 3}}))
	var b: Dictionary = book.add(book.make("migrant", "human", {"name": "나", "skills": {"stone": 2}}))
	var c: Dictionary = book.add(book.make("migrant", "human", {"name": "다", "skills": {}}))
	for p in [a, b, c]:
		p.fatigue = 0
		book.seat(p, 0)
		p.erase("self_off_day")
	# 자발적 일손: 저울 +50 아래면 안 앉음
	t.rule_scale = 49
	_check(book.volunteer_hour().is_empty() and t.idle_people().size() == 3, "저울 +49: 노는 사람이 스스로 앉지 않음 (자동 배정 없음)")
	t.rule_scale = 60
	var first: Dictionary = book.volunteer_hour()
	_check(first == a and int(a.work_pref) == int(yard.uid), "저울 +60: 매 시각 1명 — 솜씨 ★가 가장 높은 칸 먼저 (가 벌목 ★3 → 벌목장)")
	_check(book.shout_queue.has(int(a.id)) and book.self_found.has(int(a.id)) and t.rules.volunteer_line == "제가 해 볼게요!", "머리 위 「제가 해 볼게요!」 · 새벽 소식에 셈")
	var second: Dictionary = book.volunteer_hour()
	_check(second == b and int(b.work_pref) == int(quarry.uid), "다음 시각: 나 채광 ★2 → 채석장")
	book.unseat(a)  # 영주가 뺌
	_check(int(a.get("self_off_day", -1)) == t.day, "영주가 칸에서 뺀 사람 = 그날 표시")
	var third: Dictionary = book.volunteer_hour()
	_check(third == c and int(c.work_pref) != int(shop.uid) and int(c.work_pref) != 0, "맞는 솜씨가 없으면 아무 빈 칸 (건축소 칸은 뺌) — 뺀 가는 그날 다시 안 앉음")
	_check(book.volunteer_hour().is_empty() and int(a.get("work_pref", 0)) == 0, "뺀 사람만 남으면 아무도 안 앉음")
	# 한 시간 돌리기 (work_hour → _end_hour): 다음 날이면 가도 다시 앉음
	a.self_off_day = t.day - 1
	t.work_hour()
	_check(int(a.work_pref) != 0, "시계로 한 시간: 노는 영지민이 빈 칸에 앉음 (가 → %s)" % book.job_text(a))
	# 대성공 +5%p는 _close_work_day 확률에 (값만 확인)
	_check(t.volunteers_on() and is_equal_approx(t.rules.volunteer_crit, 0.05), "자애 +50↑: 대성공 +5%p")
	# 공사 거들기: 건축공이 도착해 짓는 현장마다 노는 1명
	book.seat(c, 0)
	c.erase("self_off_day")
	t.place("house", Vector2i(24, 0))
	var site: Dictionary = t.buildings[-1]
	site.days_left = 1
	book.assign_helpers()
	_check(not book.site_helped(int(site.uid)), "건축공이 없는 현장은 안 거듦")
	t.logistics.agents["p:test"] = {"key": "p:test", "task": {"type": "build", "uid": int(site.uid)}, "path": []}
	book.assign_helpers()
	_check(book.site_helped(int(site.uid)) and book.helping_site(c) == int(site.uid) and book.activity(c).contains("거드는"), "건축공이 짓는 현장: 노는 영지민 1명이 거듦 (공사 +%d%%, %s)" % [roundi(t.rules.helper_build_bonus * 100), book.activity(c)])
	t.rule_scale = 40
	book.assign_helpers()
	_check(not book.site_helped(int(site.uid)), "저울이 +50 아래로 내려가면 그만둠")
	t.logistics.agents.erase("p:test")
	# 새벽 소식 한 줄
	var report: Array[String] = t.advance_day()
	_check(report.any(func(l: String) -> bool: return l.begins_with("스스로 일을 찾은 영지민")) and book.self_found.is_empty(), "새벽 소식 「스스로 일을 찾은 영지민 n명」")
	# 늦은 근무 (공포 쪽)
	var h := _flat()
	var hy := _built(h, "lumber_yard", Vector2i(0, 0))
	h.rule_scale = -19
	_check(not h.can_late_shift() and not h.set_late_shift(true), "저울 −19: 「늦은 근무」 못 켬")
	h.rule_scale = -30
	var end0: int = h.work_end()
	var eff0: float = h._efficiency_raw(hy)
	_check(h.set_late_shift(true) and h.late_shift, "저울 −30: 「늦은 근무」 켬")
	_check(h.work_end() == mini(h.work_hours * 60 + 120, h.rules.work_hours_max * 60) and h.work_end() > end0, "근무 +2시간 (엄격의 1시간 일찍 대신, %d → %d분)" % [end0, h.work_end()])
	_check(is_equal_approx(h._efficiency_raw(hy) - eff0, h.rules.late_shift_eff), "생산 +15%")
	h.book.people.clear()
	var w: Dictionary = h.book.add(h.book.make("migrant", "human", {"name": "라", "skills": {"wood": 1}}))
	w.fatigue = 10
	h.book.seat(w, int(hy.uid))
	h._close_work_day()
	_check(int(w.fatigue) == 10 + h.rules.late_shift_fatigue, "일한 사람 피로 하루 +6 (%d)" % int(w.fatigue))
	var lines: Array[String] = []
	h.scale_ledger.clear()
	h._scale_daily(lines)
	_check(lines[-1].contains("늦은 근무 -1") and h.rule_scale == -30 - 1 + 2, "켠 날마다 저울 −1 (%s)" % lines[-1])
	var copy := TerritoryLogic.from_dict(h.map, h.rules, JSON.parse_string(JSON.stringify(h.to_dict())))
	_check(copy.late_shift, "저장 · 불러오기: 늦은 근무 그대로")
	h.add_scale(15, "시험")
	_check(not h.late_shift and h.work_end() == h.work_hours * 60, "저울이 −20을 넘으면 저절로 꺼짐 (−29 → −14)")
## C-162: 의심 구간 사건 (day-events.md 8-1)
func _band_town(sus: int, scale: int = 0) -> TerritoryLogic:
	var t := _scale_town(scale)
	for p in t.book.people:
		p.arrived = 0  # 오래 산 사람들 (밀정 「최근 들어온 사람」에서 빠짐)
	t.suspicion = sus
	t.band_events.begin_day()
	return t


func _test_band_events() -> void:
	var lines: Array[String] = []
	# 조건: 1~3일 막힘 · 구간 밖이면 후보 아님
	var t := _band_town(5)
	var ids: Array[String] = t.band_events.possible()
	_check(ids.has("gift") and ids.has("pilgrim") and ids.size() == 2, "4일 의심 5: 감사 선물 · 순례자 (%s)" % [ids])
	t.day = 3
	_check(t.band_events.possible().is_empty(), "3일: 구간 사건 없음 (감찰 기간)")
	t.day = 4
	t.suspicion = 15
	_check(str(t.band_events.possible()) == str(["child_question"]), "의심 15: 아이의 질문만")
	t.suspicion = 45
	_check(str(t.band_events.possible()) == str(["silver_cross", "wolf_envoy"]), "의심 45: 은 십자가 · 늑대인간 사자")
	t.suspicion = 95
	_check(str(t.band_events.possible()) == str(["exodus"]), "의심 95 · 신앙심 없음: 탈출 행렬만 (최후의 고해는 신앙심 영지민이 있어야)")
	# 자리 나눔: 고르면 그날 의심 사건 자리를 씀 · 5일에 한 번
	var s := _band_town(15)
	_check(s.band_events.pick(lines) and s.band_events.event.get("id", "") == "child_question", "확률이 맞은 날: 구간 사건이 자리를 씀")
	s.day += 1
	s.band_events.begin_day()
	_check(not s.band_events.pick(lines), "같은 사건은 5일 안에 다시 안 나옴 (→ 옛 의심 사건)")
	s.day += 4
	_check(s.band_events.possible().has("child_question"), "5일 뒤 다시 후보")
	# 창 · 선택: 아이의 질문 [사탕을 준다] (금화 모자라면 회색)
	var c := _band_town(15)
	c.band_events._start("child_question", {})
	c.minute = 0
	_check(c.band_events.due().is_empty(), "정한 시각 전엔 안 뜸")
	c.minute = 700
	var due: Dictionary = c.band_events.due()
	_check(due.get("name", "") == "아이의 질문", "시각이 지나면 창")
	var candy: Dictionary = (due.choices as Array)[1]
	c.gold = 3
	_check(c.band_events.choice_block_reason(candy) != "" and c.band_events.answer("candy") == "", "금화 5가 없으면 [사탕을 준다] 못 고름")
	c.gold = 10
	var sus0: int = c.suspicion
	_check(c.band_events.answer("candy") != "" and c.gold == 5 and c.suspicion == sus0 and c.band_events.due().is_empty() and c.band_events.answer("laugh") == "", "[사탕을 준다]: 금화 −5 · 의심 그대로 · 한 번만")
	# 순회 수사: 전날 예고 → 다음 날 자리 · [쉬게 한다]
	var f := _band_town(35)
	lines.clear()
	_check(not f.band_events.pick(lines) and f.band_events.friar_day == f.day + 1 and "\n".join(lines).contains("예고"), "의심 35: 순회 수사는 하루 전 새벽 예고 (오늘 자리는 안 씀)")
	f.day += 1
	f.band_events.begin_day()
	lines.clear()
	_check(f.band_events.forced(lines) and f.band_events.event.get("id", "") == "friar", "다음 날 새벽: 순회 수사가 자리를 씀")
	f.minute = 700
	f.band_events.answer("rest")
	_check(f.band_events.rest_day == f.day, "[🦇 건물을 쉬게 한다] → 오늘 뱀파이어 건물 멈춤")
	# 은 십자가 [떼어 낸다] / [그대로 둔다]
	var x := _band_town(45)
	x.band_events._start("silver_cross", {})
	x.minute = 700
	var sx: int = x.suspicion
	x.band_events.answer("remove")
	_check(x.suspicion == sx + _up(x, 3) and x.rule_scale == -2, "[떼어 낸다]: 의심 +3 · 저울 −2")
	var x2 := _band_town(45)
	x2.band_events._start("silver_cross", {})
	x2.minute = 700
	x2.band_events.answer("leave")
	_check(x2.band_events.tonight_cross(), "[그대로 둔다]: 오늘 밤 길 막힘 표시")
	# 늑대인간 사자: 서 분노 (런이 가져감)
	var w := _band_town(45)
	w.band_events._start("wolf_envoy", {})
	w.minute = 715
	w.band_events.answer("listen")
	_check(int(w.band_events.rage.get("west", 0)) == -10 and int(w.band_events.take_rage().get("west", 0)) == -10 and w.band_events.rage.is_empty(), "[이야기를 듣는다]: 서 분노 −10 (런이 가져감)")
	# 가족의 이사 상담 [보낸다]: 가족째 떠남 · 의심 −5 · 저울 +2 (C-157 보내 줌)
	var m := _band_town(55)
	var low: Dictionary = m.book.people[0]
	_set_mood(m, low, 20)
	m.band_events._start("moving_family", m.band_events._pick_person(m.band_events.data("moving_family")))
	m.minute = 700
	var pop: int = m.book.people.size()
	var sm: int = m.suspicion
	m.band_events.answer("let_go")
	_check(m.book.by_id(low.id).is_empty() and m.book.people.size() < pop and m.suspicion == sm - 5 and m.rule_scale == m.rules.scale_let_go, "[보낸다]: 기분 낮은 가족 떠남 · 의심 −5 · 저울 +%d" % m.rules.scale_let_go)
	# 헌금 요구 [낸다]: 값 ×1.5 · 의심 −10 · 그날 헌금
	var h := _band_town(55)
	h.gold = 999
	h.band_events._start("tithe_demand", {})
	h.minute = 700
	var cost: int = roundi(h.secret.tithe_cost() * 1.5)
	h.band_events.answer("pay")
	_check(h.gold == 999 - cost and h.suspicion == 45 and h.secret.tithe_day == h.day and h.secret.tithe_block_reason() != "", "[낸다]: 금화 −%d · 의심 −10 · 오늘 헌금으로 침" % cost)
	# 안부 편지 [헌금 약속]: 헌금 반값 · 안 내면 의심 +3
	var l := _band_town(25)
	var full: int = l.secret.tithe_cost()
	l.band_events._start("letter", {})
	l.minute = 700
	l.band_events.answer("promise")
	_check(l.secret.tithe_cost() == roundi(full * 0.5), "[헌금 약속]: 다음 헌금 값 −50%% (%d → %d)" % [full, l.secret.tithe_cost()])
	l.day = l.band_events.promise_until
	var sl: int = l.suspicion
	var rep: Array[String] = []
	l.band_events.daily(rep)
	_check(l.suspicion == sl + _up(l, 3) and l.band_events.promise_until == -1 and l.secret.tithe_cost() == full, "약속한 날까지 안 내면 의심 +3")
	# 수도원 밀정: 최근 들어온 사람 · 단서 3일 · 지목
	var sp := _band_town(63)
	_check(not sp.band_events.possible().has("monastery_spy"), "최근 들어온 사람이 없으면 밀정 사건 없음")
	var newcomer: Dictionary = sp.book.add(sp.book.make("migrant", "human"))
	_check(int(newcomer.arrived) == sp.day and sp.band_events.possible().has("monastery_spy"), "최근 들어온 사람 → 밀정 후보")
	sp.band_events._start("monastery_spy", newcomer)
	sp.minute = 700
	_check(not String(sp.band_events.due().text).contains(String(newcomer.name)), "창에 밀정 이름은 안 나옴")
	sp.band_events.answer("watch")
	_check(String(newcomer.log[-1]).contains(sp.rules.band_spy_clues[0]), "첫 단서가 그 사람 일지에")
	rep.clear()
	sp.band_events.daily(rep)
	_check(String(newcomer.log[-1]).contains(sp.rules.band_spy_clues[1]), "다음 날 새벽 두 번째 단서")
	var cands: Array[Dictionary] = sp.band_events.accuse_candidates()
	_check(cands.has(newcomer) and cands.size() <= sp.rules.band_spy_pick, "지목 후보에 밀정이 낌 (%d명)" % cands.size())
	var other: Dictionary = sp.book.people[0]
	var ss: int = sp.suspicion
	sp.day += 1
	_check(sp.band_events.accuse(other.id) != "" and sp.rule_scale == -sp.rules.band_spy_wrong_scale and sp.band_events.accuse_block() != "", "틀리면 저울 −3 · 그날은 다시 못 지목")
	sp.day += 1
	_check(sp.band_events.accuse(newcomer.id).contains("밀정") and sp.suspicion == ss - 10 and sp.book.by_id(newcomer.id).is_empty() and int(sp.band_events.rage.get("south", 0)) == -10 and sp.band_events.spy.is_empty(), "맞히면 의심 −10 · 남 분노 −10 · 그 사람 떠남")
	var miss := _band_town(63)
	var guy: Dictionary = miss.book.add(miss.book.make("migrant", "human"))
	miss.band_events._start("monastery_spy", guy)
	miss.minute = 700
	miss.band_events.answer("watch")
	var sm2: int = miss.suspicion
	for i in miss.rules.band_spy_days:
		rep.clear()
		miss.band_events.daily(rep)
		miss.day += 1
	_check(miss.suspicion == sm2 + _up(miss, 15) and miss.band_events.spy.is_empty(), "3일 지나도록 못 찾으면 의심 +15")
	# 늑대 거래 첫 제안 [받아들인다] → 서재 거래가 열림 · 첫 거래 피 10
	var wo := _band_town(65)
	wo.blood = 100
	_check(wo.secret.wolf_trade_block() != "" and wo.band_events.possible().has("wolf_offer"), "제안 전엔 늑대 거래 막힘")
	wo.band_events._start("wolf_offer", {})
	wo.minute = 700
	wo.band_events.answer("accept")
	_check(wo.secret.wolf_trade_block() == "" and wo.secret.wolf_trade_cost() == 10 and not wo.band_events.possible().has("wolf_offer"), "[받아들인다]: 거래 열림 · 첫 거래 피 10")
	# 밀고자 회유: 기분 30↓ 영지민 · 저울 −50↓이면 안 나옴 (밀고 규칙)
	var inf := _band_town(75)
	_set_mood(inf, inf.book.people[1], 25)
	_check(inf.band_events.possible().has("informant"), "의심 75 · 기분 30↓: 밀고자 회유")
	inf.band_events._start("informant", inf.book.people[1])
	inf.minute = 700
	inf.band_events.answer("heart")
	_check(int(inf.book.people[1].get("off_day", -1)) == inf.day and inf.book.efficiency(inf.book.people[1]) == 0.0, "[마음을 산다]: 그 사람 오늘 일 안 함")
	inf.rule_scale = -60
	_check(not inf.band_events.possible().has("informant"), "저울 −60: 밀고자 회유 대신 밀고 규칙")
	# 현상금 사냥꾼 탐문 [유인한다]: 밤 정산 / 안 나가면 +10
	var b := _band_town(85)
	b.band_events._start("bounty_inquiry", {})
	b.minute = 700
	b.band_events.answer("lure")
	_check(b.band_events.tonight_lure(), "[유인한다]: 오늘 밤 유인 핀")
	var notes: Array[String] = []
	var sb: int = b.suspicion
	b.band_events.night_lure(true, notes)
	_check(b.suspicion == sb - 15 and b.secret.bounty_scraps == 1 and notes.size() == 1 and b.band_events.lure_day == -1, "이기면 의심 −15 · 조각 +1")
	var b2 := _band_town(85)
	b2.band_events._start("bounty_inquiry", {})
	b2.minute = 700
	b2.band_events.answer("lure")
	var sb2: int = b2.suspicion
	rep.clear()
	b2.band_events.daily(rep)
	_check(b2.suspicion == sb2 + _up(b2, 10), "유인하고 밤에 안 나가면 의심 +10")
	# 최후의 고해 [세바스가 따라간다]: 예고 없으면 +10 / 예고 있으면 오늘 밤
	var cf := _band_town(92)
	cf.book.people[0].traits = ["pious"]
	_check(cf.band_events.possible().has("last_confession"), "신앙심 영지민 → 최후의 고해")
	var chance0: float = cf.rules.band_confess_chance
	cf.rules.band_confess_chance = 0.0
	cf.band_events._start("last_confession", cf.book.people[0])
	cf.minute = 700
	var sc: int = cf.suspicion
	cf.band_events.answer("sebas")
	_check(int(cf.secret.ledger.get("최후의 고해", 0)) > 0 and not cf.secret.hunters_tonight, "[세바스] 실패 · 예고 없음: 의심 + (%d → %d)" % [sc, cf.suspicion])
	var cf2 := _band_town(92)
	cf2.book.people[0].traits = ["pious"]
	cf2.secret.crusade_day = cf2.day + 1
	cf2.band_events._start("last_confession", cf2.book.people[0])
	cf2.minute = 700
	cf2.band_events.answer("sebas")
	cf2.rules.band_confess_chance = chance0
	_check(cf2.secret.crusade_day == cf2.day and cf2.secret.hunters_tonight, "[세바스] 실패 · 예고 있음: 교단의 진격이 오늘 밤으로")
	# 탈출 행렬: [보내 준다] 20% · 저울 −50↓이면 야반도주
	var ex := _band_town(95)
	ex.band_events._start("exodus", {})
	ex.minute = 700
	var pop_ex: int = ex.book.people.size()
	ex.band_events.answer("let_go")
	_check(ex.book.people.size() <= pop_ex - ceili(pop_ex * 0.2) and ex.rule_scale == 3, "[보내 준다]: 영지민 20%% 이상 떠남 · 저울 +3 (%d → %d)" % [pop_ex, ex.book.people.size()])
	var ex2 := _band_town(95)
	ex2.band_events._start("exodus", {})
	ex2.minute = 700
	var going: Array[Dictionary] = ex2.band_events.exodus_people()
	ex2.band_events.answer("close")
	var eff_ok: bool = going.all(func(q: Dictionary) -> bool: return int(q.get("eff_cut_until", -1)) == ex2.day + 2)
	_check(eff_ok and ex2.rule_scale == -10, "[길을 막는다]: 그 가족들 효율 −30%% (3일) · 저울 −10")
	var fl := _band_town(95, -60)
	lines.clear()
	_check(fl.band_events.pick(lines) and fl.band_events.event.is_empty() and fl.scale_events.forced == "night_flight", "의심 95 + 저울 −60: 탈출 행렬 대신 야반도주")
	fl.scale_events.morning(lines)
	_check(fl.scale_events.event.get("id", "") == "night_flight", "그날 저울 사건 = 야반도주 (저울 −80 조건 없이)")
	# 감싸 주기 (저울 +80↑)가 구간 사건도 없앰
	var sh := _band_town(15, 85)
	sh.band_events._start("child_question", {})
	_check(sh.scale_events.possible().has("shield"), "구간 사건이 있는 날: 감싸 주기 후보")
	lines.clear()
	sh.scale_events.morning(lines)
	_check(sh.band_events.event.is_empty() and "\n".join(lines).contains("아이의 질문"), "감싸 주기: 구간 사건 하나가 없어짐")
	# 순례자 [재운다]: 의심 −5 · 다음 날 신앙심 지원자
	var pg := _band_town(5)
	pg.band_events._start("pilgrim", {})
	pg.minute = 700
	pg.band_events.answer("host")
	_check(pg.suspicion == 0 and pg.band_events.tonight_late() == 30, "[재운다]: 의심 −5 · 오늘 밤 30분 늦게")
	pg.day += 1
	var apps: Array[Dictionary] = pg.gate.open_today()
	_check(apps.any(func(a: Dictionary) -> bool: return pg.book.has_trait(a.person, "pious")), "다음 날 갈림길: 신앙심 지원자")
	# 저장
	var sv := _band_town(63)
	sv.band_events._start("monastery_spy", sv.book.people[0])
	sv.band_events.spy = {"person": int(sv.book.people[0].id), "from": 4, "guessed": -1}
	sv.band_events.promise_until = 7
	sv.band_events.lure_day = 4
	sv.band_events.rage = {"west": -10}
	sv.secret.wolf_offered = true
	var copy := TerritoryLogic.from_dict(sv.map, sv.rules, JSON.parse_string(JSON.stringify(sv.to_dict())))
	var cb: BandEvents = copy.band_events
	_check(cb.event.get("id", "") == "monastery_spy" and int(cb.spy.person) == int(sv.book.people[0].id) and cb.promise_until == 7 and cb.lure_day == 4 and int(cb.rage.west) == -10 and copy.secret.wolf_offered, "저장: 오늘 사건 · 밀정 · 약속 · 유인 · 분노 · 늑대 제안")


func _test_band_events_night() -> void:
	# 런: 순례자 (늦게 나감) · 낮에 바뀐 분노 · 밤에 건네는 표시
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.territory = _band_town(45)
	var plain: NightMapLogic = run.make_night_map()
	run.territory.band_events.cross_day = run.territory.day
	run.territory.band_events.lure_day = run.territory.day
	run.territory.band_events.pilgrim_day = run.territory.day
	run.territory.band_events.rage = {"west": 10}
	var rage0: int = int(run.realm_rage.get("west", 0))
	var made: NightMapLogic = run.make_night_map()
	_check(made.sus.cross and made.sus.lure and made.sus.lure_group == run.territory.rules.band_lure_group, "밤 시작: 은 십자가 · 유인 표시가 밤으로")
	_check(made.start_clock == plain.start_clock + 30 and made.night_length == plain.night_length - 30, "순례자: 30분 늦게 나감")
	_check(int(run.realm_rage.get("west", 0)) == clampi(rage0 + 10, run.rage_floor(), 100) and run.territory.band_events.rage.is_empty(), "낮에 바뀐 서 분노가 밤 시작 때 들어감")
	# 밤 지도 (서장 뒤 보통 밤): 길 막힘 · 유인 핀
	var night := NightMapLogic.new(load(run.night_map_path()), load("res://data/field/rules.tres"), 9)
	night.rng.seed = 7
	night.sus.cross = true
	night.sus.lure = true
	night.place_pins()
	_check(night.sus.blocked_road != "", "은 십자가: 출발 칸 옆 길 하나 막힘 (%s)" % night.sus.blocked_road)
	var parts: PackedStringArray = night.sus.blocked_road.split("|")
	var other: String = parts[1] if parts[0] == night.home_site else parts[0]
	_check(night.move_block_reason(other) == NightMapLogic.CROSS_LINE, "막힌 길로는 못 감 (%s)" % night.move_block_reason(other))
	var lure: Dictionary = night.pin_at(night.sus.lure_site)
	_check(not lure.is_empty() and bool(lure.get("lure", false)) and String(lure.battles[0]).contains("bounty_hunter") and night.sites_within(night.home_site, 2).has(night.sus.lure_site), "유인 핀: 성에서 2칸 안 현상금 사냥꾼")
	if not lure.is_empty():
		night._pin_won(lure)
	_check(night.sus.lure_won, "유인 핀을 이기면 표시")
	var copy := NightSuspicion.from_dict(JSON.parse_string(JSON.stringify(night.sus.to_dict())))
	_check(copy.blocked_road == night.sus.blocked_road and copy.lure_won, "밤 저장: 막힌 길 · 유인")
	var notes: Array[String] = []
	var sus0: int = run.territory.suspicion
	run.territory.band_events.night_lure(night.sus.lure_won, notes)
	_check(run.territory.suspicion == sus0 - 15 and run.territory.secret.bounty_scraps == 1, "밤 끝: 유인 승리 정산 (의심 −15 · 조각 +1)")


func _test_gate_no_job() -> void:
	var t := _wage_town(200, 0)
	var keep_auto: bool = t.rules.auto_jobs
	t.rules.auto_jobs = false  # 게임 규칙 (지원자는 일 없이 만들어짐)
	var gate: GateLogic = t.gate
	var yard := _put_building(t, "lumber_yard", Vector2i(0, 0))
	for p: Dictionary in t.book.people:
		if int(p.work_pref) == int(yard.uid):
			t.book.seat(p, 0)
	var free: int = t.book.free_seats(yard)
	# 숙련 지원자 [계약]
	gate.applicants.assign([gate._make_skilled("wood")])
	gate.accept(0, GateLogic.AUTO_HOME)
	var hired: Dictionary = t.book.people[-1]
	_check(bool(hired.paid) and hired.job_pref == "" and int(hired.work_pref) == 0 and hired.job == "idle" and t.book.free_seats(yard) == free,
		"[계약] 숙련 지원자: 계약했지만 일 없음 = 노는 영지민 · 벌목장 칸 그대로")
	# 부부 카드: 둘 다 노는 영지민, 같은 집
	var husband: Dictionary = gate._make_normal("m")
	var wife: Dictionary = gate._make_normal("f")
	husband.person.skills = {"wood": 2}
	wife.person.skills = {"cook": 2}
	husband.family = [wife.person]
	_put_building(t, "house", Vector2i(8, 0))
	gate.applicants.assign([husband])
	gate.accept(0, GateLogic.AUTO_HOME)
	var h: Dictionary = t.book.people[-2]
	var w: Dictionary = t.book.people[-1]
	_check(h.job_pref == "" and w.job_pref == "" and h.job == "idle" and w.job == "idle" and int(h.home) == int(w.home),
		"부부 카드: 둘 다 노는 영지민 · 같은 집")
	# 「모두 받기」
	var x: Dictionary = gate._make_normal("m")
	var y: Dictionary = gate._make_normal("f")
	x.person.skills = {"wood": 3}
	gate.applicants.assign([x, y])
	var before: int = t.book.people.size()
	_check(gate.accept_all() == 2 and t.book.people.size() == before + 2
		and t.book.people.slice(before).all(func(p: Dictionary) -> bool: return p.job_pref == "" and int(p.work_pref) == 0 and p.job == "idle") and t.book.free_seats(yard) == free,
		"「모두 받기」: 두 명 다 노는 영지민")
	# 저울 +50이면 받은 사람도 스스로 빈 칸에 앉을 수 있음
	var mine: Dictionary = t.book.people[before]
	_check(int(mine.get("self_off_day", -1)) != t.day, "면접으로 받은 사람은 「영주가 뺀 사람」이 아님")
	t.rule_scale = t.rules.volunteer_scale
	for p: Dictionary in t.book.people:
		if p != mine and t.idle_people().has(p):
			p.self_off_day = t.day  # 다른 노는 사람은 빼 두고 봄
	var went: Dictionary = t.book.volunteer_hour()
	_check(not went.is_empty() and int(mine.work_pref) != 0, "저울 +50: 받은 사람이 스스로 빈 칸에 앉음 (%s)" % went.get("name", ""))
	t.rules.auto_jobs = keep_auto


## 저장 → JSON → 불러오기: 사람마다 자리 · 가던 길 · 하던 일이 같음 (C-242)
func _same_agents(a: Logistics, b: Logistics) -> Array[String]:
	var bad: Array[String] = []
	for key: String in a.agents:
		var x: Dictionary = a.agents[key]
		var y: Dictionary = b.agents.get(key, {})
		if (y.is_empty() or x.cell != y.cell or x.path != y.path or x.kind != y.kind or x.task != y.task or int(x.home) != int(y.home)
				or absf(float(x.step) - float(y.step)) > 0.01 or absf(float(x.work) - float(y.work)) > 0.01):
			bad.append(key)
	if b.agents.size() != a.agents.size():
		bad.append("수 %d ≠ %d" % [a.agents.size(), b.agents.size()])
	return bad


func _reload(t: TerritoryLogic) -> TerritoryLogic:
	return TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))


func _test_resume_spots() -> void:
	var t := _flat()
	_rich(t)
	t.food = 999
	t.rules = t.rules.duplicate(true)
	t.rules.migrate_per_day = 0
	t.rules.guest_seats["canteen"] = [1, 2, 3]  # 줄이 서게
	while t.book.people.size() < 10:
		t.book.add(t.book.make("native"))
	var yard := _hut(t, "lumber_yard", Vector2i(8, 8))
	var hall := _hut(t, "canteen", Vector2i(4, 28))
	var lodge := _hut(t, "hunting_lodge", Vector2i(28, 8))
	t.kitchen.dishes.clear()
	t.kitchen.add_dish(int(hall.uid), "porridge", 80)
	for p in t.book.people:
		t.book.unseat(p)
		p.fatigue = 0
		p.memories = []
		p.satiety = 80
	for i in 3:
		t.book.seat(t.book.people[i], int(yard.uid))
	for i in range(3, 8):
		t.book.people[i].satiety = 5  # 산책하다 배고파 식당으로 → 줄
	lodge.hunt_left = 17.5
	var kinds: Dictionary = {}
	var stages: Dictionary = {}
	for i in 90:
		t.logistics.tick()
		t.minute += 1
		var w: int = t.logistics.guests_waiting(int(hall.uid))
		if w > 0 and t.logistics.agents.values().any(func(a: Dictionary) -> bool: return a.kind == "seat" and float(a.work) > 0.0) \
				and t.logistics.agents.values().any(func(a: Dictionary) -> bool: return a.kind == "stroll" and not a.path.is_empty()):
			break
	for a: Dictionary in t.logistics.agents.values():
		kinds[a.kind] = true
		stages[String(a.task.get("type", "")) + ":" + String(a.task.get("stage", ""))] = true
	var u := _reload(t)
	var bad: Array[String] = _same_agents(t.logistics, u.logistics)
	_check(bad.is_empty() and u.logistics.agents.size() >= 8, "저장 → 불러오기: %d명 자리 · 길 · 하던 일 그대로 (%s · %s) %s" % [u.logistics.agents.size(), kinds.keys(), stages.keys(), bad])
	_check(t.logistics.guests_waiting(int(hall.uid)) > 0 and u.logistics.guests_waiting(int(hall.uid)) == t.logistics.guests_waiting(int(hall.uid))
		and u.logistics._ticket == t.logistics._ticket, "줄 선 사람 · 순서표 그대로 (%d명)" % t.logistics.guests_waiting(int(hall.uid)))
	_check(is_equal_approx(float(u.by_uid(int(lodge.uid)).get("hunt_left", 0.0)), 17.5), "사냥막 진행 그대로")
	var pk: String = "p:%d" % int(t.book.people[0].id)
	_check(is_same(u.logistics.agents[pk].who, u.book.by_id(int(t.book.people[0].id))), "되살린 사람은 영지민 명단과 같은 사전 (사본 아님)")
	u.book.by_id(int(t.book.people[0].id)).satiety = 33
	_check(int(u.logistics.agents[pk].who.satiety) == 33, "포만감을 바꾸면 지도 위 사람도 같이 바뀜")
	u.book.by_id(int(t.book.people[0].id)).satiety = t.book.people[0].satiety
	# 1분 뒤: 일하던 사람은 그 자리에서 일을 이어 감 (집에서 다시 안 나옴)
	var workers: Array = t.logistics.agents.keys().filter(func(k: String) -> bool: return t.logistics.agents[k].kind == "seat" and t.logistics.agents[k].path.is_empty())
	t.logistics.tick()
	u.logistics.tick()
	var same: bool = not workers.is_empty()
	for k: String in workers:
		same = same and u.logistics.agents.has(k) and u.logistics.agents[k].cell == t.logistics.agents[k].cell and u.logistics.agents[k].kind == "seat" \
			and absf(float(u.logistics.agents[k].work) - float(t.logistics.agents[k].work)) < 0.01
	_check(same, "1분 뒤: 일하던 %d명은 그대로 자리에서 일이 이어짐" % workers.size())
	var walkers: int = 0
	var near: bool = true
	for k: String in u.logistics.agents:
		var before: Vector2i = t.logistics.agents.get(k, {}).get("cell", Vector2i(-99, -99))
		if before.x < 0:
			continue
		walkers += 1
		near = near and Vector2(u.logistics.agents[k].cell).distance_to(Vector2(before)) <= 3.0
	_check(near and walkers > 0, "1분 뒤: 걷던 사람도 한 분치만 움직임 (집 문으로 순간이동 없음)")
	# 옛 저장 (자리 없음) · 없는 사람 · 없는 건물
	var d: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	(d.logistics as Dictionary).erase("agents")
	var old := TerritoryLogic.from_dict(t.map, t.rules, d)
	old.logistics.tick()
	_check(old.book.people.size() == t.book.people.size(), "자리 기록이 없는 옛 저장도 열림 (집 문에서 새로 나옴)")
	d = JSON.parse_string(JSON.stringify(t.to_dict()))
	var list: Array = d.logistics.agents
	list.append({"key": "p:99999", "kind": "stroll", "home": -1, "cell": [5, 5], "path": [], "task": {"type": "stroll"}})
	list.append({"key": pk, "kind": "seat", "home": 9999, "cell": [5, 5], "path": [], "task": {}})
	list.append({"key": "p:%d" % int(t.book.people[9].id), "kind": "stroll", "home": -1, "cell": [9999, 5], "path": [], "task": {"type": "stroll"}})
	var broken := TerritoryLogic.from_dict(t.map, t.rules, d)
	_check(not broken.logistics.agents.has("p:99999") and broken.logistics.agents.has(pk) and int(broken.logistics.agents[pk].home) == int(yard.uid), "없는 사람 · 없는 건물 · 지도 밖 칸은 버리고 나머지는 열림")
	broken.logistics.tick()
	# 저녁: 선술집에 앉아 있던 사람은 불러온 뒤에도 집으로 안 돌아섬 (_evening_day 저장)
	var v := _flat()
	_rich(v)
	v.food = 999
	while v.book.people.size() < 8:
		v.book.add(v.book.make("native"))
	var bar: Dictionary = _put_building(v, "tavern", Vector2i(28, 28))
	for p in v.book.people:
		v.book.unseat(p)
		p.blood_vol = 100
		p.memories = []
	v.book.seat(v.book.people[1], int(bar.uid))
	v.minute = v.work_end() + 1
	v._evening_day = v.day
	v.logistics.end_day()
	v.logistics.start_visits(v.visit_plan())
	var guest: String = ""
	for i in 300:
		v.logistics.walk_tick()
		v.minute += 1
		for k: String in v.logistics.agents:
			var a: Dictionary = v.logistics.agents[k]
			if a.kind == "visit" and String(a.task.get("stage", "")) == "eat":
				guest = k
		if guest != "":
			break
	var vu := _reload(v)
	_check(guest != "" and vu._evening_day == v.day and vu.logistics.agents.has(guest), "저녁 저장: 퇴근 부른 날 · 선술집 손님 그대로 (%s)" % guest)
	vu.work_until(vu.minute + 1)
	_check(guest != "" and vu.logistics.agents.has(guest) and vu.logistics.agents[guest].kind == "visit", "1분 뒤에도 손님 (집으로 돌아서지 않음)")
	# 런: 이름 있는 동료 · 관리인 자리 (런이 목록을 채운 뒤 되살림, 그 전에 다시 저장해도 안 사라짐)
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	var rt: TerritoryLogic = run.territory
	_rich(rt)
	rt.food = 999
	var hid: String = run.add_hunter(2, "archer", "브람", "h_bram")
	run.recruit("blacksmith")
	var shop := _hut(rt, "lumber_yard", Vector2i(rt.lord_at().x + 6, rt.lord_at().y + 6))
	run.sync_companions_to_territory()
	rt.assign("blacksmith", int(shop.uid))
	for i in 40:
		rt.logistics.tick()
		rt.minute += 1
	var hk: String = "h:" + hid
	var keys: Array = rt.logistics.agents.keys().filter(func(k: String) -> bool: return k.begins_with("h:") or k.begins_with("c:"))
	var copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(not copy.territory.logistics.agents.has(hk), "동료 목록을 채우기 전엔 아직 안 나옴")
	var copy2 := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(copy.to_dict())))
	copy2.sync_companions_to_territory()
	var ok: bool = rt.logistics.agents.has(hk)
	for k: String in keys:
		ok = ok and copy2.territory.logistics.agents.has(k) and copy2.territory.logistics.agents[k].cell == rt.logistics.agents[k].cell \
			and copy2.territory.logistics.agents[k].kind == rt.logistics.agents[k].kind
	_check(ok, "동료 · 관리인 자리 그대로 (%s), 채우기 전에 다시 저장해도 안 사라짐" % [keys])
	_check(is_same(copy2.territory.logistics.agents[hk].who, copy2.territory.hunters.filter(func(h: Dictionary) -> bool: return String(h.id) == hid)[0]), "동료는 모험가 목록의 그 사전")


## 빈 땅 찾기: from에서 dist칸 넘게 떨어진, 옮길 수 있는 자리
func _move_spot(t: TerritoryLogic, uid: int, from: Vector2i, dist: float, near: float = 999.0) -> Vector2i:
	var size: Vector2i = t.map.size()
	for r in range(int(dist) + 1, 40):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var c: Vector2i = from + Vector2i(dx, dy)
				if c.x < 0 or c.y < 0 or c.x >= size.x or c.y >= size.y:
					continue
				var d: float = Vector2(c).distance_to(Vector2(from))
				if d > dist and d <= near and t.move_block_reason(uid, c) == "":
					return c
	return Vector2i(-1, -1)


func _test_move_people_stay() -> void:
	var rules: TerritoryRules = (load("res://data/territory/rules.tres") as TerritoryRules).duplicate()
	rules.start_builder = true  # 새 게임처럼 토빈이 건축소 앞에 (C-076)
	var t := _open(TerritoryLogic.new(load("res://data/territory/home_ruins.tres"), rules))
	var lg: Logistics = t.logistics
	var tobin: Dictionary = {}
	for p: Dictionary in t.book.people:
		if int(p.get("stand", 0)) != 0 and int(p.get("home", 0)) == 0:
			tobin = p
	_check(not tobin.is_empty(), "새 게임: 건축소 앞에 선 토빈")
	if tobin.is_empty():
		return
	var shop: Dictionary = t.by_uid(int(tobin.stand))
	var key: String = "p:%d" % int(tobin.id)
	var old_door: Vector2i = lg.door(int(shop.uid))
	_check(not lg.agents.has(key) and lg.standing_at(int(shop.uid)).has(tobin), "시계가 가기 전: 토빈은 지도를 걷지 않고 건축소 앞에 그려짐")
	var spot: Vector2i = _move_spot(t, int(shop.uid), shop.pos, 4.0, 12.0)
	var shop_was: Vector2i = shop.pos
	_check(spot.x >= 0 and t.move_building(int(shop.uid), spot), "건축소를 옮김 (%s → %s)" % [shop_was, spot])
	var a: Dictionary = lg.agents.get(key, {})
	_check(not a.is_empty() and a.cell == old_door and a.kind == "home" and not a.path.is_empty() and a.path[-1] == lg.door(int(shop.uid)),
		"옮겨도 토빈은 옛 문 자리에 그대로 · 새 문까지 갈 길만 생김")
	# 옮긴 직후 저장 → 불러오기 (C-242)
	var u := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(u.logistics.agents.has(key) and u.logistics.agents[key].cell == a.cell and u.logistics.agents[key].path == a.path, "옮긴 직후 저장 → 불러오기: 자리 · 길 그대로")
	# 걷던 사람의 길만 바뀜: 그리는 자리가 그대로
	lg.walk_tick()
	var before: Vector2 = lg.draw_pos(a, 0.0)
	var spot2: Vector2i = _move_spot(t, int(shop.uid), shop.pos, 3.0, 10.0)
	t.move_building(int(shop.uid), spot2)
	_check(lg.agents.has(key) and lg.draw_pos(a, 0.0).is_equal_approx(before) and a.path[-1] == lg.door(int(shop.uid)), "걷는 중에 또 옮겨도 그 자리에서 방향만 바꿈 (%s → %s)" % [before, lg.draw_pos(a, 0.0)])
	# 저녁 어리둥절 (daze)도 walk_tick이 줄임
	a.daze = 2
	var at: Vector2i = a.cell
	lg.walk_tick()
	lg.walk_tick()
	_check(a.cell == at and int(a.daze) == 0, "어리둥절한 동안은 저녁에도 안 걸음")
	var last: Vector2i = a.cell
	for i in 300:
		if not lg.agents.has(key):
			break
		last = lg.agents[key].cell
		lg.walk_tick()
	_check(not lg.agents.has(key) and (last == lg.door(int(shop.uid)) or last.distance_to(lg.door(int(shop.uid))) <= 1.5), "새 건축소 앞까지 걸어간 뒤 지도에서 빠짐 (%s)" % last)
	# 집: 집 앞 사람은 남고, 안에서 자는 사람은 걷지 않음
	var g := _flat()  # 막힌 데 없는 평지에서 (길이 아예 없으면 바로 새 문 앞에 서는 것이 규칙)
	g.residents = 0
	g.book.people.clear()
	var hut := _hut(g, "hovel", Vector2i(4, 4))
	var home_id: int = int(hut.uid)
	var dweller: Dictionary = g.book.add_new(1, "migrant")[0]
	dweller.home = home_id
	var sleeper: Dictionary = g.book.add_new(1, "migrant")[0]
	sleeper.home = home_id
	sleeper.shift = "rest"
	var outside: Array[Dictionary] = g.logistics.standing_at(home_id)
	var door_was: Vector2i = g.logistics.door(home_id)
	_check(g.move_building(home_id, Vector2i(10, 4)) and outside.has(dweller) and not outside.has(sleeper)
		and g.logistics.agents.has("p:%d" % int(dweller.id)) and g.logistics.agents["p:%d" % int(dweller.id)].cell == door_was
		and not g.logistics.agents.has("p:%d" % int(sleeper.id)), "집을 옮김: 집 앞 사람은 옛 문에 · 안에서 자는 사람은 걷지 않음")
	# 짓는 중 현장: 건축공이 새 현장까지 걸어가는 동안 진행 없음
	var f := _flat()
	_rich(f)
	f.food = 999
	var carp := _hut(f, "carpenter", Vector2i(4, 4))
	var builder: Dictionary = f.book.people[0]
	for q in f.book.people:
		q.fatigue = 0
		f.book.unseat(q)
	f.book.seat(builder, int(carp.uid))
	f.place("smithy", Vector2i(10, 4))
	var site: Dictionary = f.buildings[-1]
	var bk: String = "p:%d" % int(builder.id)
	for i in 200:
		f.logistics.tick()
		if f.logistics.agents.has(bk) and String(f.logistics.agents[bk].task.get("type", "")) == "build" and float(site.work_min) > 0.0 and f.logistics.agents[bk].path.is_empty():
			break
	var ba: Dictionary = f.logistics.agents.get(bk, {})
	_check(not ba.is_empty() and float(site.work_min) > 0.0, "건축공이 현장에서 짓는 중 (%.1f분)" % float(site.work_min))
	var sspot: Vector2i = _move_spot(f, int(site.uid), site.pos, 8.0, 16.0)
	var progress: float = float(site.work_min)
	_check(f.move_building(int(site.uid), sspot) and not ba.path.is_empty() and f.logistics.startled.has(int(builder.id)), "현장을 옮기면 건축공도 「!?」 → 새 현장으로 걸어감")
	f.logistics.tick()
	_check(is_equal_approx(float(site.work_min), progress), "걷는 동안은 진행이 안 오름")
	var arrived: bool = false
	for i in 200:
		f.logistics.tick()
		if ba.path.is_empty():
			arrived = true
			break
		if not is_equal_approx(float(site.work_min), progress):
			break
	_check(arrived and (f.logistics._site_spots(site).has(ba.cell) or ba.cell == f.logistics.door(int(site.uid))), "새 현장 둘레에 닿음 (%s · 현장 %s)" % [ba.cell, site.pos])
	for i in 5:
		f.logistics.tick()
	_check(float(site.work_min) > progress or not f.is_build_site(site), "닿은 뒤 다시 지음 (%.1f → %.1f)" % [progress, float(site.work_min)])
