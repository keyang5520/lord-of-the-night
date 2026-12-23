shader_type canvas_item;
// 전투 무대 배경 (C-215): 같은 장면의 「밤 그림」과 「불빛 그림」을 겹쳐, 불빛 안에서만 불빛 그림이 보이게.
// 웹으로 치면 그림 두 장 + mask. 계산은 배경 도트 (576 x 324) 한 칸 단위라 가장자리도 도트로 끊김.
// 우선순위는 DarkBattleLogic.is_lit와 같음: 달 가리기 > 새벽빛 > 왼쪽 어둠 · 연기 > 불빛 (달빛 · 햇빛 포함) > 어둠

uniform sampler2D night_tex : filter_nearest, repeat_disable;
uniform sampler2D lit_tex : filter_nearest, repeat_disable;
uniform vec2 view_size = vec2(1152.0, 648.0);
uniform vec2 origin = vec2(0.0);
uniform float px = 2.0;
uniform vec4 lights[32]; // x, y, 반지름, 종류 (0 불 · 1 성광 · 2 용광로)
uniform int light_count = 0;
uniform vec3 darks[24]; // 연기 · 밤안개 · 향
uniform int dark_count = 0;
uniform vec3 eclipses[8];
uniform int eclipse_count = 0;
uniform vec3 shades[12]; // 낮 전투의 그늘
uniform int shade_count = 0;
uniform vec2 clouds[8]; // 가운데 x, 너비
uniform int cloud_count = 0;
uniform vec4 beams[4]; // x, y, 방향, 반각
uniform int beam_count = 0;
uniform float beam_length = 0.0;
uniform bool moon = false;
uniform bool sun = false;
uniform float left_dark = -1.0;
uniform float dawn_edge = -1.0; // 새벽빛의 앞 가장자리 x (없으면 -1)
uniform bool dawn_left = false;
uniform bool aiming = false;
uniform float red_night = 0.0; // 불빛 밖이 붉은 달빛에 물든 정도 (시작 전투)

float bayer(vec2 p) {
	ivec2 i = ivec2(mod(p, 4.0));
	int m[16] = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return float(m[i.y * 4 + i.x]) / 16.0;
}

void fragment() {
	vec2 p = floor((UV * view_size - origin) / px);
	vec2 size = vec2(576.0, 324.0);
	vec2 q = mod(p, size * 2.0); // 창이 더 넓으면 숲을 거울처럼 이어 붙임
	q = min(q, size * 2.0 - 1.0 - q);
	vec2 uv = (q + 0.5) / size;
	vec3 night = texture(night_tex, uv).rgb;
	vec3 lit = texture(lit_tex, uv).rgb;
	float b = bayer(p);

	// 바탕: 밤 (화면 가장자리로 갈수록 어둡게)
	vec2 far = vec2(abs(p.x - 288.0) / 288.0 - 0.72, abs(p.y - 150.0) / 174.0 - 0.80);
	float edge = floor(clamp(max(far.x, far.y) * 1.6, 0.0, 0.6) * 5.0 + b) / 5.0;
	vec3 base = night * vec3(1.05, 1.02, 1.12) * (1.0 - edge * 0.8);

	// 달빛: 구름 그림자 밖은 푸르게 밝음 · 햇빛: 그늘 밖은 낮
	if (moon) {
		float open = 1.0;
		for (int i = 0; i < cloud_count; i++) {
			open = min(open, step(clouds[i].y * 0.5, abs(p.x - clouds[i].x) + (b - 0.5) * 6.0));
		}
		vec3 silver = mix(night * vec3(1.55, 1.65, 1.85), lit * vec3(0.55, 0.68, 0.95), 0.45) + vec3(0.02, 0.03, 0.06);
		base = mix(base * 0.8, silver, open);
	}
	if (sun) {
		float open = 1.0;
		for (int i = 0; i < shade_count; i++) {
			open = min(open, step(shades[i].z, distance(p, shades[i].xy) + (b - 0.5) * 3.0));
		}
		base = mix(base * 1.1, lit * vec3(1.12, 1.12, 1.05), open);
	}

	base = mix(base, dot(base, vec3(0.42)) * vec3(1.75, 0.62, 0.72), red_night);

	// 불빛: 세 단 계단 (안쪽이 더 밝음). 끝은 점선 = 여기부터 어둠
	float w = 0.0;
	float ring = 0.0;
	float holy = 0.0;
	int inside = 0;
	int ring_in = 0;
	for (int i = 0; i < light_count; i++) {
		vec2 d = p - lights[i].xy;
		float r = lights[i].z;
		float len = length(d);
		float t = len / max(r, 1.0) + (b - 0.5) * 0.07;
		float v = t < 0.45 ? 1.0 : (t < 0.75 ? 0.8 : (t < 1.0 ? 0.55 : 0.0));
		if (v > w) {
			w = v;
			holy = lights[i].w == 1.0 ? 1.0 : 0.0;
		}
		if (len < r - 1.0) {
			inside++;
		} else if (len < r + 0.2 && mod(floor((atan(d.y, d.x) + PI) * r / 4.0), 2.0) < 1.0) {
			ring_in++;
		}
	}
	for (int i = 0; i < beam_count; i++) {
		vec2 d = p - beams[i].xy;
		float turn = abs(mod(atan(d.y, d.x) - beams[i].z + PI, TAU) - PI);
		if (length(d) < beam_length && turn < beams[i].w) {
			w = max(w, 0.8);
			holy = 1.0;
		}
	}
	if (inside == 0 && ring_in > 0) {
		ring = 1.0;
	}
	vec3 warm = clamp(lit * mix(vec3(1.18, 1.08, 0.92), vec3(1.05, 1.08, 1.2), holy) + 0.024, 0.0, 1.0);
	vec3 col = mix(base, warm, w);
	col = mix(col, mix(vec3(1.0, 0.81, 0.48), vec3(0.85, 0.9, 1.0), holy), ring);

	// 어둠 구역: 연기 · 왼쪽의 못 밝히는 어둠
	bool dim = p.x < left_dark;
	for (int i = 0; i < dark_count; i++) {
		dim = dim || distance(p, darks[i].xy) + (b - 0.5) * 5.0 < darks[i].z;
	}
	if (dim) {
		col = night * vec3(0.52, 0.48, 0.68) + vec3(0.02, 0.01, 0.05);
	}

	// 새벽빛
	if (dawn_edge >= 0.0) {
		float into = dawn_left ? dawn_edge - p.x : p.x - dawn_edge;
		into += sin(p.y * 0.09) * 1.5;
		if (into > 0.0) {
			float t = floor(clamp(into / 80.0 + 0.3, 0.0, 1.0) * 4.0 + b) / 4.0 * 0.62;
			col = mix(col, clamp(lit * vec3(1.15, 1.0, 1.0) + 0.15, 0.0, 1.0), t);
			if (into < 1.5) {
				col = mix(col, vec3(1.0, 0.9, 0.7), 0.55);
			}
		}
	}
	for (int i = 0; i < eclipse_count; i++) {
		if (distance(p, eclipses[i].xy) + (b - 0.5) * 5.0 < eclipses[i].z) {
			col = night * vec3(0.34, 0.32, 0.55) + vec3(0.0, 0.0, 0.03);
		}
	}
	if (aiming) { // 조준 중: 시간이 느려진 것이 보이게 보랏빛으로 가라앉음
		col = col * vec3(0.72, 0.66, 0.92) + vec3(0.024, 0.0, 0.063);
	}
	COLOR = vec4(col, 1.0);
}
