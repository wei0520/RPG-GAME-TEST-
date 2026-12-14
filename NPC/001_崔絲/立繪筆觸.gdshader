shader_type canvas_item;
uniform vec2 origin_px;
uniform bool reaching;
varying vec4 tint;
void vertex() {
	tint = COLOR;
}
void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE - origin_px;
	vec2 uv = UV;
	// 從手腕到指尖逐步放鬆，手肘與袖口仍固定。
	if (reaching) {
		float palm = smoothstep(490.0, 599.0, p.x);
		float fingers = smoothstep(574.0, 640.0, p.x);
		float lower = smoothstep(495.0, 535.0, p.y);
		float bend = -6.0 * palm + fingers * (10.0 + 9.0 * lower);
		float area = smoothstep(390., 450., p.y) * (1.0 - smoothstep(640., 668., p.x));
		uv += vec2(fingers * (1.5 + lower * 5.0), -bend) * TEXTURE_PIXEL_SIZE * area;
	}
	vec4 ink = texture(TEXTURE, uv);
	// 放大時沿輪廓混合覆蓋率，保留內側排線。
	if (fwidth(p.x) < 1.5) {
		vec2 dx = vec2(.72 * TEXTURE_PIXEL_SIZE.x, 0.);
		vec2 dy = vec2(0., .72 * TEXTURE_PIXEL_SIZE.y);
		float edges = texture(TEXTURE, uv + dx).a + texture(TEXTURE, uv - dx).a
			+ texture(TEXTURE, uv + dy).a + texture(TEXTURE, uv - dy).a;
		ink.a = mix(ink.a, edges * .25, .56);
	}
	// 只改變紅髮亮部，明暗依髮束方向錯開，不隨時間跳動。
	float red = smoothstep(.12, .29, ink.r - ink.g) * (1.0 - smoothstep(.37,.49,ink.g));
	float crown = 1.0 - smoothstep(175., 213., p.y);
	float strand = p.x + .83 * p.y + 19.0 * sin(p.x * .016 + p.y * .013);
	float glint = sin(strand * .074) + .45 * sin(strand * .27) - .65;
	ink.rgb *= 1.0 + .21 * glint * red * crown * smoothstep(.41,.68,ink.r);
	COLOR = ink * tint;
}