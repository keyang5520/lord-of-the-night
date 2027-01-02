shader_type canvas_item;
// 영주가 드러남 · 맞음 (C-215): 화면 가장자리만 붉은 도트로 번짐. 가운데는 그대로 보임.
// 웹으로 치면 화면을 덮는 vignette 오버레이. 세기는 strength (0 = 안 보임), 도트 한 칸 = 화면 2픽셀.

uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tint = vec4(0.82, 0.10, 0.18, 0.85); // 보스전은 어두운 보라 (BossShow)
uniform vec2 view_size = vec2(1152.0, 648.0);

void fragment() {
	vec2 p = floor(UV * view_size / 2.0);
	vec2 size = floor(view_size / 2.0);
	float edge = min(min(p.x, size.x - 1.0 - p.x), min(p.y, size.y - 1.0 - p.y));
	ivec2 i = ivec2(mod(p, 4.0));
	int m[16] = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	float b = (float(m[i.y * 4 + i.x]) + 0.5) / 16.0;
	float t = clamp(1.0 - edge / (46.0 * strength + 0.01), 0.0, 1.0) * strength;
	COLOR = vec4(tint.rgb, step(b, t) * tint.a);
}
