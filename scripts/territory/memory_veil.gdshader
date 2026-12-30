shader_type canvas_item;
// 회상 화면 (memory_veil.gd): 뒤에 그려진 지도를 거의 흑백으로 바꾸고 가장자리를 어둡게. flash = 하얗게 번쩍임.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_nearest;
uniform float gray = 0.0;
uniform float flash = 0.0;
uniform float keep = 0.12;  // 남기는 색
uniform float gain = 2.0;  // 밤 그림이라 밝게
uniform float lift = 0.09;

void fragment() {
	vec3 seen = texture(screen, SCREEN_UV).rgb;
	float light = dot(seen, vec3(0.3, 0.55, 0.15));
	vec3 old = mix(vec3(light), seen, keep) * gain + lift * smoothstep(0.0, 0.06, light);
	old *= 1.0 - 0.55 * smoothstep(0.35, 0.85, distance(UV, vec2(0.5)));
	COLOR = vec4(mix(mix(seen, old, gray), vec3(1.0), flash), 1.0);
}
