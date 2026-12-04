shader_type canvas_item;
render_mode unshaded;

uniform float wind_time = 0.0;

float noise_at(vec2 point) {
	vec2 cell = floor(point);
	vec2 fraction = fract(point);
	vec2 blend = fraction * fraction * (3.0 - 2.0 * fraction);
	float a = fract(sin(dot(cell, vec2(91.7, 27.3))) * 4375.23);
	float b = fract(sin(dot(cell + vec2(1.0, 0.0), vec2(91.7, 27.3))) * 4375.23);
	float c = fract(sin(dot(cell + vec2(0.0, 1.0), vec2(91.7, 27.3))) * 4375.23);
	float d = fract(sin(dot(cell + vec2(1.0, 1.0), vec2(91.7, 27.3))) * 4375.23);
	return mix(mix(a, b, blend.x), mix(c, d, blend.x), blend.y);
}

void fragment() {
	float open_ground = smoothstep(0.22, 0.63, UV.x);
	float hill = noise_at(UV * vec2(9.0, 6.0));
	float grass = noise_at(UV * vec2(122.0, 75.0));
	float grain = noise_at(UV * vec2(770.0, 376.0));
	float sunlight = noise_at(vec2(UV.x * 5.8 - wind_time * 0.055, UV.y * 4.9 + UV.x));
	float silver = smoothstep(0.42, 0.77, sunlight) * open_ground;
	float tone = 0.10 + open_ground * 0.094 + hill * 0.079 + grass * 0.027 + grain * 0.023 + silver * 0.11;
	tone *= 1.0 - smoothstep(0.70, 1.0, UV.y) * 0.29;
	float opacity = smoothstep(0.0, 0.135, UV.y);
	COLOR = vec4(vec3(tone), opacity);
}
