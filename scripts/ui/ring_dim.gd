class_name RingDim
extends ColorRect
## 안내 고리 둘레를 살짝 어둡게 (C-316): 처음 안내 (FirstGuide) · 꼭 따라가기 (TerritoryGuide)가 같이 씀. 클릭은 안 막음.
## 매 프레임 follow()에 고리가 도는 대상을 주면 그 둘레만 밝게 남김. 길어도 SECONDS초, 그 뒤엔 고리 · 화살표만 남음

## 진하기 · 고리 바깥 끝부터 다 어두워질 때까지의 폭 · 켜지고 꺼지는 초 · 어두운 채로 있는 초 (임시 값, C-004)
const ALPHA: float = 0.35
const SOFT: float = 60.0
const FADE: float = 0.3
const SECONDS: float = 15.0
const SHADER: String = """shader_type canvas_item;
uniform vec2 center;
uniform vec2 half_size;
uniform float corner;
uniform float soft;
uniform float dark;
varying vec2 at;
void vertex() { at = VERTEX; }
void fragment() {
	vec2 q = abs(at - center) - half_size + vec2(corner);
	float d = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - corner;
	COLOR = vec4(0.0, 0.0, 0.0, dark * smoothstep(0.0, soft, d));
}"""

## 지금 진하기 0 ~ 1 · 이 고리가 보인 초
var now: float = 0.0
var shown: float = 0.0
var _paint: ShaderMaterial = ShaderMaterial.new()


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_paint.shader = Shader.new()
	_paint.shader.code = SHADER
	material = _paint


## 새 고리 · 고리가 다음 곳으로 옮겨 감: 다시 SECONDS초
func restart() -> void:
	shown = 0.0


## target 크기 0 = 고리 없음 (서서히 밝아짐). cut = 대화창 · 연출이 뜸 (바로 끔, C-270)
func follow(target: Rect2, delta: float, cut: bool = false) -> void:
	var lit: bool = target.size != Vector2.ZERO and not cut
	if lit:
		shown += delta
		var ring: Rect2 = FirstGuide.ring_extent(target)
		_paint.set_shader_parameter("center", ring.get_center())
		_paint.set_shader_parameter("half_size", ring.size / 2.0)
		_paint.set_shader_parameter("corner", FirstGuide.RING_CORNER if FirstGuide.ring_is_box(target) else ring.size.x / 2.0)
		_paint.set_shader_parameter("soft", SOFT)
	now = 0.0 if cut else move_toward(now, 1.0 if lit and shown < SECONDS else 0.0, delta / FADE)
	visible = now > 0.0
	_paint.set_shader_parameter("dark", ALPHA * now)
