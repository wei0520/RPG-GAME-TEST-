shader_type canvas_item;
render_mode unshaded;

uniform float closure : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float across = (UV.x - 0.5) * 2.0;
	float opening = (0.65 - 0.08 * across * across) * (1.0 - closure);
	float center = 0.49 + 0.035 * closure;
	float edge = abs(UV.y - center) - opening;
	float lid = smoothstep(-0.024, 0.024, edge);
	lid = mix(lid, 1.0, smoothstep(0.92, 1.0, closure));
	COLOR = vec4(0.0, 0.0, 0.0, lid);
}
