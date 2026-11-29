shader_type canvas_item;

uniform float elapsed = 0.0;
uniform float settle : hint_range(0.0, 1.0) = 0.0;

float patch(vec2 uv, vec2 center, vec2 radius) {
	vec2 point = (uv - center) / radius;
	return 1.0 - smoothstep(0.25, 1.0, dot(point, point));
}

void fragment() {
	vec2 uv = UV;
	float sky = (1.0 - smoothstep(0.13, 0.205, uv.y)) *
		smoothstep(0.0, 0.07, uv.x) * (1.0 - smoothstep(0.92, 1.0, uv.x));
	float cloud_phase = fract(elapsed / 28.0);
	float shift_a = (cloud_phase - 0.5) * 0.34;
	float shift_b = (fract(cloud_phase + 0.5) - 0.5) * 0.34;
	float cloud_blend = pow(sin(cloud_phase * PI), 2.0);
	vec2 cloud_a = vec2(clamp(uv.x - shift_a, 0.0, 1.0), uv.y);
	vec2 cloud_b = vec2(clamp(uv.x - shift_b, 0.0, 1.0), uv.y);

	float grass = max(
		patch(uv, vec2(0.895, 0.58), vec2(0.11, 0.11)),
		max(patch(uv, vec2(0.67, 0.56), vec2(0.07, 0.09)),
			patch(uv, vec2(0.48, 0.81), vec2(0.12, 0.10)))
	);
	float gust = sin((uv.x * 1280.0 - elapsed * 19.0) * 0.027 + uv.y * 16.0);
	float blade = sin(uv.x * 169.0 + uv.y * 29.0 - elapsed * 2.1);
	vec2 source = uv + vec2(0.009 * (0.36 + 0.61 * gust + 0.24 * blade), 0.0016 * gust) * grass;
	vec3 paint = texture(TEXTURE, source).rgb;
	vec3 clouds = mix(texture(TEXTURE, cloud_b).rgb, texture(TEXTURE, cloud_a).rgb, cloud_blend);
	paint = mix(paint, clouds, 0.83 * sky);

	float shadow_x = fract(elapsed / 39.0) * 1.85 - 0.42;
	float shadow = patch(uv, vec2(shadow_x, 0.65), vec2(0.46, 0.32));
	float sunlight = patch(uv, vec2(0.98, 0.51), vec2(0.56, 0.26)) * (0.48 + 0.38 * sin(elapsed * 0.22));
	paint *= vec3(1.0) - 0.13 * shadow * vec3(1.0, 0.86, 0.76);
	paint *= vec3(1.0) + 0.20 * sunlight * vec3(1.0, 0.82, 0.46);
	float focus = patch(uv, vec2(0.21, 0.46), vec2(0.66, 0.62));
	paint = mix(paint, vec3(0.063, 0.086, 0.088), settle * (0.15 + 0.27 * (1.0 - focus)));
	COLOR = vec4(paint, 1.0);
}
