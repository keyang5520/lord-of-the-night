shader_type canvas_item;
// 밤 지도 바닥 (C-214): 배경 그림 + 어둠. mask 빨강 = 보이는 자리 둘레 (밝음), 가장자리는 5단계 디더.
// 안 보이는 곳은 지형 윤곽만 남는 남색. 1막에는 성 둘레 원 (ring) 바깥이 짙은 안개, mask 초록 = 안개가 걷힌 큰길.

uniform sampler2D mask : filter_linear, repeat_disable;
uniform float cells = 2560.0;  // 디더 한 칸 = 화면 1픽셀 (지도 한 변의 화면 길이)
uniform vec3 night : source_color = vec3(0.04, 0.045, 0.1);
uniform vec2 ring_center = vec2(0.5);
uniform float ring = 0.0;  // 원 반지름 (지도 0~1), 0 = 원 없음
uniform vec3 fog_color : source_color = vec3(0.3, 0.31, 0.44);
uniform int lamps = 0;  // 안개 너머 주인들의 불빛 (안개 위에만 번짐)
uniform vec2 lamp_at[4];
uniform vec4 lamp_color[4] : source_color;
uniform float lamp_size = 0.075;  // 빛이 번지는 반지름 (지도 0~1)

const int BAYER[16] = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);

float spot(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(spot(i), spot(i + vec2(1.0, 0.0)), f.x), mix(spot(i + vec2(0.0, 1.0)), spot(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec3 col = texture(TEXTURE, UV).rgb;
	ivec2 cell = ivec2(floor(UV * cells));
	float d = (float(BAYER[(cell.y & 3) * 4 + (cell.x & 3)]) + 0.5) / 16.0;
	vec2 seen = texture(mask, UV).rg;
	float lit = clamp(floor(seen.r * 4.0 + d) / 4.0, 0.0, 1.0);
	float lum = dot(col, vec3(0.3, 0.5, 0.2));
	vec3 dark = night + vec3(lum * 0.16) + col * 0.14;
	vec3 land = mix(dark, col, lit);
	if (ring > 0.0) {
		float puff = cloud(UV * 38.0) * 0.6 + cloud(UV * 95.0) * 0.4;
		float fog = smoothstep(ring - 0.004, ring + 0.014, distance(UV, ring_center) + (puff - 0.5) * 0.012) * (1.0 - clamp(seen.g, 0.0, 1.0));
		fog = clamp(floor(fog * 6.0 + d) / 6.0, 0.0, 1.0);
		vec3 mist = fog_color * (0.55 + 0.6 * floor(puff * 6.0 + d) / 6.0);
		for (int i = 0; i < lamps; i++) {
			float near = clamp(1.0 - distance(UV, lamp_at[i]) / lamp_size + (puff - 0.5) * 0.25, 0.0, 1.0);
			near = floor(near * near * 8.0 + d) / 8.0;
			mist = mix(mist, lamp_color[i].rgb, clamp(near, 0.0, 1.0) * 0.8);
		}
		land = mix(land, mist, fog * 0.94);
	}
	COLOR = vec4(land, 1.0);
}
