shader_type canvas_item;
// 밤 지도 바닥 (C-214): 배경 그림 + 어둠. mask = 보이는 자리 둘레 (흰색 = 밝음), 가장자리는 5단계 디더.
// 안 보이는 곳은 지형 윤곽만 남는 남색.

uniform sampler2D mask : filter_linear, repeat_disable;
uniform float cells = 2560.0;  // 디더 한 칸 = 화면 1픽셀 (지도 한 변의 화면 길이)
uniform vec3 night : source_color = vec3(0.04, 0.045, 0.1);

const int BAYER[16] = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);

void fragment() {
	vec3 col = texture(TEXTURE, UV).rgb;
	ivec2 cell = ivec2(floor(UV * cells));
	float d = (float(BAYER[(cell.y % 4) * 4 + cell.x % 4]) + 0.5) / 16.0;
	float lit = clamp(floor(texture(mask, UV).r * 4.0 + d) / 4.0, 0.0, 1.0);
	float lum = dot(col, vec3(0.3, 0.5, 0.2));
	vec3 dark = night + vec3(lum * 0.16) + col * 0.14;
	COLOR = vec4(mix(dark, col, lit), 1.0);
}
