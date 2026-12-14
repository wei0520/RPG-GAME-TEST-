shader_type canvas_item;

uniform vec2 origin_px;
uniform float blink_offset_px;
uniform bool sway;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 p = floor(UV / TEXTURE_PIXEL_SIZE) - origin_px;
	vec2 offset_px = vec2(0.0, blink_offset_px);
	// 僅抬動左側髮尾，靠近肩膀處逐步收窄，留下固定的髮根。
	if (sway && p.y >= 114.0 && p.x < min(23.0, (143.0 - p.y) * 2.0)) {
		offset_px.x = 1.0;
	}
	COLOR = texture(TEXTURE, UV + offset_px * TEXTURE_PIXEL_SIZE) * tint;
}
