shader_type canvas_item;
// 건물 뒤에 선 사람 둘레만 앞 그림을 도트로 뚫음 (body_hole.gd). 영지 지도 (GridView) 한 노드에 걸고,
// BodyHole.paint로 그린 솟는 그림만 뚫림: UV.x에 더해 둔 큰 수가 그 그림의 바닥 줄이라, 땅 · 글자는 그대로 지나감.

const float MARK = 1024.0;     // body_hole.gd의 MARK와 같게
const int MAX_HOLES = 48;      // body_hole.gd의 MOST와 같게
const vec2 HALF = vec2(11.0, 15.0);  // 다 뚫는 곳의 반 (도트)
const float ROUND = 9.0;
const float RIM = 3.0;         // 둘레 체크무늬

uniform float dot_px = 2.0;    // 그림 도트 하나 = 화면 몇 px
uniform int hole_count = 0;
uniform vec4 holes[MAX_HOLES]; // 구멍 가운데 x, y (지도 화면 px) · 사람의 줄 (그림의 줄과 같은 셈) · 열린 정도 0 ~ 1

varying flat float row;        // 이 그림의 바닥 줄 (-1 = 안 뚫는 그림)
varying flat vec2 corner;      // 그림 왼쪽 위 (지도 화면 px)
varying vec2 art_uv;
varying vec4 tint;

void vertex() {
	row = -1.0;
	corner = vec2(0.0);
	art_uv = UV;
	tint = COLOR;
	if (UV.x >= MARK - 0.5) {
		row = floor((UV.x - MARK + 0.25) / 2.0);
		art_uv.x = UV.x - MARK - row * 2.0;
		corner = VERTEX - art_uv / TEXTURE_PIXEL_SIZE * dot_px;
	}
}

void fragment() {
	if (row >= 0.0) {
		COLOR = tint * texture(TEXTURE, art_uv);
		vec2 k = floor(art_uv / TEXTURE_PIXEL_SIZE);
		bool open = false;
		bool rim = false;
		for (int i = 0; i < hole_count; i++) {
			vec4 h = holes[i];
			if (h.z >= row) {  // 사람이 이 그림보다 앞줄
				continue;
			}
			vec2 c = floor((h.xy - corner) / dot_px + 0.01);
			vec2 q = abs(k - c) - (HALF - ROUND) * h.w;
			float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - ROUND * h.w;
			open = open || d <= 0.0;
			rim = rim || d <= RIM * h.w;
		}
		if (open || (rim && mod(k.x + k.y, 2.0) < 0.5)) {
			COLOR.a = 0.0;
		}
	}
}
