shader_type canvas_item;
// 밤 지도 바닥: 배경 그림 + 구름. mask 빨강 = 보이는 자리 둘레 (구름이 걷힌 곳), 초록 = 1막 원 바깥에서 열린 큰길.
// 구름은 흐르지 않음 (멈춘 그림). 걷히는 동안만 움직임.
// 구름은 미리 그려 둔 무늬 (clouds: 점마다 덩이 한가운데 · 반지름 · 밝기, tools/make_night_clouds.gd)를 세 겹으로 되풀이.
// 덩이 한가운데가 걷힌 곳에 들면 그 덩이가 통째로 작아지며 사라짐. 원 (ring) 바깥은 더 어둡고 안 걷힘.

uniform sampler2D mask : filter_linear, repeat_disable;
uniform sampler2D opening : filter_linear, repeat_disable;  // 지금 열리는 곳 (빨강 · 초록 · 파랑 = 연출 셋)
uniform vec4 waves[3];  // 연출마다: 열리기 시작하는 자리 (지도 0~1) · 구름이 밀려난 거리 (음수 = 그 자리에서 저절로) · 걷힌 정도 0~1
uniform bool moving = false;  // 열리는 연출이 하나라도 있나
uniform sampler2D clouds : filter_nearest, repeat_disable;
uniform float art = 3840.0;  // 배경 그림 한 변 (px)
uniform float grain = 1.0;  // 구름의 한 도트 = 배경 몇 px (멀리 볼수록 크게)
uniform sampler2D range_mask : filter_linear, repeat_disable;  // 오늘 밤 갈 만한 땅: 빨강 = 해 뜨기 전에 다녀옴 · 초록 = 해 뜬 뒤에 돌아옴
uniform bool ranged = false;  // 해 뜬 뒤에 돌아오는 자리가 하나라도 보이나
uniform vec2 ring_center = vec2(0.5);
uniform float ring = 0.0;  // 원 반지름 (지도 0~1), 0 = 원 없음
uniform float road_front = 9.0;  // 큰길이 성에서 이만큼까지 열림 (지도 0~1)
uniform int lamps = 0;  // 원 바깥 주인들의 불빛: 구름을 안쪽에서 물들임
uniform vec2 lamp_at[4];
uniform vec4 lamp_color[4] : source_color;
uniform float lamp_size = 0.065;  // 빛이 번지는 반지름 (지도 0~1)

const vec3 TONES[5] = vec3[5](vec3(0.155, 0.145, 0.27), vec3(0.235, 0.228, 0.4), vec3(0.32, 0.32, 0.525), vec3(0.41, 0.425, 0.64), vec3(0.5, 0.53, 0.745));
const vec3 FAR_TONES[5] = vec3[5](vec3(0.06, 0.06, 0.1), vec3(0.095, 0.095, 0.15), vec3(0.135, 0.14, 0.205), vec3(0.18, 0.187, 0.265), vec3(0.225, 0.235, 0.325));
const float FLAT = 1.25;  // 덩이가 옆으로 퍼진 정도 (tools/make_night_clouds.gd와 같은 값)
const float SOFT = 0.02;  // 밀려나는 구름 끝의 폭 (지도 0~1)
const float PUSH = 0.012;  // 구름이 밀려나는 거리

float spot(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float haze(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(spot(i), spot(i + vec2(1.0, 0.0)), f.x), mix(spot(i + vec2(0.0, 1.0)), spot(i + vec2(1.0, 1.0)), f.x), f.y);
}

// 걷힌 정도 (x) · 원 바깥에서 열린 큰길인가 (y)
vec2 seen(vec2 p) {
	vec2 m = texture(mask, p).rg;
	if (moving) {
		vec3 o = texture(opening, p).rgb;
		for (int i = 0; i < 3; i++) {
			vec4 w = waves[i];
			m.r += o[i] * (w.z < 0.0 ? w.w : 1.0 - smoothstep(w.z - SOFT, w.z, distance(p, w.xy)));
		}
		m.r = min(m.r, 1.0);
	}
	m.g *= step(distance(p, ring_center), road_front);
	return m;
}

bool is_far(vec2 p, float road) {
	return ring > 0.0 && distance(p, ring_center) > ring && road < 0.5;
}

// 영주 쪽에서 바깥으로 밀려나는 만큼 (지도 0~1)
vec2 pushed(vec2 p) {
	vec2 sum = vec2(0.0);
	if (moving) {
		for (int i = 0; i < 3; i++) {
			vec4 w = waves[i];
			if (w.z >= 0.0) {
				vec2 way = p - w.xy;
				float far = length(way);
				sum += way / max(far, 0.0001) * PUSH * (1.0 - w.w) * exp(-pow((far - w.z) / 0.03, 2.0));
			}
		}
	}
	return sum;
}

// 이 점을 덮은 덩이: xy = 덩이 한가운데 (지도 0~1), z = 밝기 0~4 (음수 = 구름 없음), w = 1이면 원 바깥 구름
vec4 cloud(vec2 uv, vec2 here) {
	vec2 slide = pushed(uv);
	ivec2 p = ivec2(floor((uv - slide) * art / grain));
	bool far_here = is_far(uv, here.y);
	for (int i = 0; i < 3; i++) {
		ivec2 flow = ivec2(83, 47) * i;
		ivec2 q = p - flow;
		vec4 t = texelFetch(clouds, ivec2(q.x & 255, (q.y & 255) + i * 256), 0) * 255.0;
		if (t.a < 1.0) {
			continue;
		}
		vec2 off = floor(t.rg + 0.5) - 128.0;
		vec2 mid = (vec2(p) + off + 0.5) * grain / art + slide;
		vec2 there = seen(mid);
		bool far = is_far(mid, there.y);
		float open = far ? 0.0 : smoothstep(0.05, 0.55, there.x);
		if (!far_here) {
			open = max(open, smoothstep(0.45, 0.95, here.x));
		}
		if (length(off * vec2(1.0, FLAT)) < t.a / 8.0 * (1.0 - open)) {
			return vec4(mid, floor(t.b / 63.0 + 0.5), far ? 1.0 : 0.0);
		}
	}
	if (far_here || here.x < 0.12) {  // 덩이 사이 틈: 땅이 안 비치게
		return vec4(uv, 0.0, far_here ? 1.0 : 0.0);
	}
	return vec4(uv, -1.0, 0.0);
}

// 오늘 밤 다녀올 수 있는 땅의 끝: 그 너머는 어둡고 붉게, 경계는 밝은 주황 줄
vec3 day_edge(vec3 col, vec2 r, float wide) {
	float d = r.g - r.r;
	float late = smoothstep(-wide, wide, d) * smoothstep(0.0, 0.08, r.g);
	col = mix(col, vec3(dot(col, vec3(0.3, 0.5, 0.2))) * vec3(0.95, 0.44, 0.48), late * 0.6);
	float both = smoothstep(0.02, 0.1, min(r.r, r.g));
	float glow = (1.0 - smoothstep(0.0, wide * 14.0, abs(d))) * both;
	float line = (1.0 - smoothstep(wide * 1.0, wide * 2.2, abs(d))) * both;
	col = mix(col, vec3(1.0, 0.55, 0.2), glow * 0.28);
	return mix(col, vec3(1.0, 0.74, 0.36), line);
}

void fragment() {
	vec2 here = seen(UV);
	vec2 day = texture(range_mask, UV).rg;
	float wide = max(fwidth(day.g - day.r), 0.0001);
	vec2 lit = UV - vec2(5.0, 9.0) * grain / art;  // 왼쪽 위 달빛 → 오른쪽 아래로 그림자
	if (!moving && here.x > 0.97 && texture(mask, lit).r > 0.97) {  // 다 걷힌 땅: 구름도 그림자도 없음 (화면의 거의 전부라 여기서 끝냄)
		vec3 bare = texture(TEXTURE, UV).rgb;
		COLOR = vec4(ranged ? day_edge(bare, day, wide) : bare, 1.0);
	} else {
	vec4 c = cloud(UV, here);
	vec3 col;
	if (c.z >= 0.0) {
		int tone = int(c.z);
		float clump = 0.72 + 0.34 * haze(c.xy * art / grain / 95.0);  // 덩이 무리마다 밝기가 조금씩 다름
		if (c.w < 0.5) {
			col = TONES[tone] * clump;
		} else {
			col = FAR_TONES[tone] * clump;
			for (int i = 0; i < lamps; i++) {
				float near = clamp(1.0 - distance(mix(UV, c.xy, 0.5), lamp_at[i]) / lamp_size, 0.0, 1.0);
				near = smoothstep(0.0, 0.75, near);
				col = mix(col, lamp_color[i].rgb * (0.3 + 0.21 * float(tone)), near * 0.92);
			}
		}
	} else {
		col = texture(TEXTURE, UV).rgb;
		if (ranged) {
			col = day_edge(col, day, wide);
		}
		if (cloud(lit, seen(lit)).z >= 0.0) {
			col = col * vec3(0.42, 0.42, 0.55);
		}
	}
	COLOR = vec4(col, 1.0);
	}
}
