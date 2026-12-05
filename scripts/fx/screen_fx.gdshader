shader_type canvas_item;
// 화면 전체 효과 (C-013 B안): 채도 낮춤(빨강은 살림) · 낮 누런 빛 · 밤 어둡게 · 비네트 · 붉은 노이즈 · 갈증 가장자리 · 치명타 번쩍
// 강도는 data/ui/gore_rules.tres → ScreenFx가 넣어 줌

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float desaturate = 0.0;
uniform float red_keep = 0.85;
uniform vec4 tint : source_color = vec4(1.0);
uniform float tint_mix = 0.0;
uniform float darken = 0.0;
uniform float vignette = 0.0;
uniform float noise = 0.0;
uniform float thirst = 0.0;
uniform float flash = 0.0;

void fragment() {
	vec3 c = textureLod(screen_tex, SCREEN_UV, 0.0).rgb;
	float luma = dot(c, vec3(0.299, 0.587, 0.114));
	float red = clamp((c.r - max(c.g, c.b)) * 3.0, 0.0, 1.0);
	c = mix(c, vec3(luma), desaturate * (1.0 - red * red_keep));
	c = mix(c, c * tint.rgb, tint_mix);
	c *= 1.0 - darken;
	vec2 d = (SCREEN_UV - 0.5) * vec2(1.0, 0.8);
	float edge = smoothstep(0.22, 0.72, length(d));
	c *= 1.0 - vignette * edge;
	float n = fract(sin(dot(FRAGCOORD.xy + vec2(TIME * 37.0, TIME * 11.0), vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
	c += vec3(n, n * 0.25, n * 0.25) * noise;
	c = mix(c, vec3(0.5, 0.0, 0.04), clamp(thirst * edge * 1.4, 0.0, 1.0));
	c = mix(c, vec3(0.75, 0.04, 0.05), flash);
	COLOR = vec4(c, 1.0);
}
