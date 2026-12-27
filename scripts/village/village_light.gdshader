shader_type canvas_item;
// 밤 마을 빛 (C-322): 그림에 밤빛 (tint)을 곱하고, 불빛 웅덩이 자리만 네 단계로 밝힘.
// 불빛 그림 (lights/<이름>.png)은 빨강에 2를 더해 그리면 원래 색으로 나옴

const int MAX_LIGHTS = 32;
uniform vec3 tint = vec3(0.5, 0.47, 0.58);
uniform int light_count = 0;
uniform vec4 lights[MAX_LIGHTS]; // x, y (화면 좌표) · 가로 반지름 · 세기
uniform vec3 light_colors[MAX_LIGHTS];
varying vec2 place;
varying float raw;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	raw = step(1.5, COLOR.r);
	COLOR.r -= 2.0 * raw;
}

void fragment() {
	if (raw < 0.5) {
		vec2 p = floor(place / 2.0) * 2.0;
		vec3 light = tint;
		for (int i = 0; i < light_count; i++) {
			vec2 d = (p - lights[i].xy) / vec2(lights[i].z, lights[i].z * 0.62);
			float v = 1.0 - dot(d, d);
			if (v > 0.0) {
				light += light_colors[i] * lights[i].w * ceil(v * 4.0) / 4.0;
			}
		}
		COLOR.rgb *= min(light, vec3(1.15));
	}
}
