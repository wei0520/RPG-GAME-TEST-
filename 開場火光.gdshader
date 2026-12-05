shader_type canvas_item;
render_mode unshaded;

uniform float elapsed = 0.0;
varying vec4 picture_tint;

void vertex() {
	picture_tint = COLOR;
}

void fragment() {
	vec2 uv = mix(UV, vec2(.55, .51), .025 * smoothstep(0.0, 15.0, elapsed));
	vec4 paint = texture(TEXTURE, uv);
	float ember_light = smoothstep(.06, .36, paint.r - paint.b);
	float hot_edge = ember_light * smoothstep(.43, .83, paint.r);
	vec2 flicker_uv = uv + vec2(sin(uv.y * 79.0 - elapsed * 10.0),
		sin(uv.x * 65.0 - elapsed * 8.0)) * .002 * hot_edge;
	paint.rgb = mix(paint.rgb, texture(TEXTURE, flicker_uv).rgb, hot_edge);

	// Let the painted fires cast light independently along the street.
	float phase = uv.x * 26.0 + uv.y * 9.0;
	float flicker = .13 * sin(elapsed * 6.4 + phase) + .075 * sin(elapsed * 13.1 - phase * .7);
	paint.rgb *= 1.0 + flicker * ember_light;
	COLOR = vec4(clamp(paint.rgb, 0.0, 1.0), paint.a) * picture_tint;
}
