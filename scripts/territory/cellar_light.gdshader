shader_type canvas_item;
render_mode blend_mul;
// 지하실 어둠과 불빛 (cellar_view.gd): 화면에 어둠을 곱하고, 불 둘레만 밝게. 도트 느낌이 나게 도트 하나 크기로 끊고 밝기도 층층이 끊음.

// cellar_view.gd가 이 파일로 한 벌 더 만듦 (blend_add · ADD = true): 1을 넘는 밝기는 곱하기로 못 내서 더함
const bool ADD = false;
const int MAX_LIGHTS = 14;
uniform vec2 origin;          // 지도 왼쪽 위 (화면)
uniform float dot_px = 1.5;   // 그림 도트 하나 = 화면 몇 px
uniform vec2 map_dots = vec2(512.0, 320.0);
uniform int light_count = 0;
uniform vec4 lights[MAX_LIGHTS];   // x, y, 반지름 (도트), 세기
uniform vec4 colors[MAX_LIGHTS];
uniform vec3 ambient = vec3(0.68, 0.63, 0.82);
varying vec2 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec2 p = floor((local - origin) / dot_px) + 0.5;
	vec3 sum = vec3(0.0);
	for (int i = 0; i < light_count; i++) {
		vec2 d = p - lights[i].xy;
		d.y *= 1.15;
		float near = clamp(1.0 - length(d) / (lights[i].z * 1.15), 0.0, 1.0);
		sum += colors[i].rgb * pow(near, 1.5) * lights[i].w * 0.8;
	}
	sum = floor(sum * 14.0 + 0.5) / 14.0;
	// 지도 밖은 멀어질수록 어둠
	vec2 out_by = max(max(vec2(0.0, -44.0) - p, p - map_dots), vec2(0.0));
	float fade = 1.0 - clamp(floor(length(out_by) / 12.0) / 8.0, 0.0, 1.0);
	vec3 total = (ambient + sum) * fade;
	COLOR = vec4(ADD ? min(max(total - 1.0, 0.0), 0.25) * 0.55 : min(total, vec3(1.0)), 1.0);
}
