shader_type canvas_item;
render_mode unshaded;

uniform float aspect_ratio = 1.77778;
uniform float ignition : hint_range(0.0, 1.0) = 0.0;
uniform float descent : hint_range(0.0, 1.0) = 0.0;
uniform float gust : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D landscape_ink : source_color, filter_linear, repeat_disable;

float ellipse(vec2 p, vec2 radius) {
	return 1.0 - smoothstep(0.93, 1.04, length(p / radius));
}

float grain(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float streak_distance(vec2 point, vec2 from, vec2 to) {
	vec2 edge = to - from;
	float along = clamp(dot(point - from, edge) / dot(edge, edge), 0.0, 1.0);
	return length(point - from - edge * along);
}

vec3 ignition_sparks(vec2 p) {
	float approach = smoothstep(0.07, 0.285, ignition);
	float incoming = smoothstep(0.071, 0.12, ignition) * (1.0 - smoothstep(0.24, 0.296, ignition));
	vec2 hot_tip = mix(vec2(0.118, -0.006), vec2(-0.003, 0.005), approach);
	hot_tip.y -= 0.040 * sin(PI * approach);
	float spark_head = exp(-length(p - hot_tip) * 391.0);
	float spark_tail = exp(-streak_distance(p, hot_tip, hot_tip + vec2(0.026, -0.014)) * 780.0);
	vec3 sparks = incoming * (vec3(1.0, 0.65, 0.25) * spark_head * 1.65 +
		vec3(0.40, 0.11, 0.020) * spark_tail);

	for (int i = 0; i < 5; i++) {
		float index = float(i);
		float lift = clamp((ignition - 0.267 - index * 0.022) / 0.30, 0.0, 1.0);
		float burst = smoothstep(0.0, 0.09, lift) * (1.0 - smoothstep(0.28, 0.95, lift));
		float scatter = (index - 2.1) * 0.035;
		vec2 ember = vec2(scatter * lift, 0.005 - lift * (0.087 + index * 0.012) + 0.028 * lift * lift);
		float heat = exp(-length(p - ember) * (505.0 + 48.0 * index));
		sparks += vec3(1.0, 0.40, 0.081) * burst * heat;
	}
	return sparks * (1.0 - descent);
}

void fragment() {
	float size = mix(1.15, 0.67, descent);
	float flicker = 0.88 + 0.07 * sin(TIME * 11.0) + 0.048 * sin(TIME * 18.0 + 0.7);
	vec2 light_at = vec2(0.5, mix(0.414, 0.831, descent));
	vec2 q = (UV - light_at) * vec2(aspect_ratio, 1.0);
	vec2 p = q / size;
	// The wick catches before the larger flame begins to illuminate the room.
	float catch_light = smoothstep(0.205, 0.30, ignition) * (1.0 - smoothstep(0.33, 0.59, ignition));
	float exposure = pow(smoothstep(0.30, 1.0, ignition), 1.25);
	float surface = max(smoothstep(0.245, 0.83, ignition), catch_light * 0.14);
	float light = exposure * flicker;
	float wax_light = max(light, surface * 0.17);
	float halo = exp(-length((q + vec2(0.0, 0.030)) * vec2(1.02, 0.94)) * mix(16.0, 7.9, exposure));
	float corona = exp(-length((q + vec2(0.0, 0.027)) * vec2(1.0, 0.9)) * 23.0);
	vec3 color = vec3(0.003, 0.0025, 0.003) * exposure;
	color += vec3(0.149, 0.064, 0.028) * light * halo;
	color += vec3(0.138, 0.037, 0.010) * light * corona;
	float coal = exp(-length((p - vec2(0.0, 0.006)) * vec2(1.0, 0.79)) * 62.0);
	color += vec3(0.45, 0.125, 0.018) * coal * catch_light;
	float speck = grain(floor(FRAGCOORD.xy));
	color += (speck - 0.5) * 0.018 * halo * light;

	float table = ellipse(p - vec2(0.0, 0.179), vec2(0.147, 0.019));
	color += table * vec3(0.037, 0.017, 0.007) * light;
	float saucer = ellipse(p - vec2(0.0, 0.168), vec2(0.107, 0.016));
	float rim = clamp(saucer - ellipse(p - vec2(0.0, 0.167), vec2(0.095, 0.011)), 0.0, 1.0);
	color = mix(color, vec3(0.052, 0.026, 0.015) * light, saucer * exposure);
	color += rim * vec3(0.140, 0.072, 0.035) * light;

	float wax_width = 0.042 - 0.003 * smoothstep(0.028, 0.156, p.y);
	float side = 1.0 - smoothstep(wax_width - 0.001, wax_width + 0.001, abs(p.x));
	float wax = side * smoothstep(0.029, 0.032, p.y) * (1.0 - smoothstep(0.155, 0.158, p.y));
	float foot = ellipse(p - vec2(0.0, 0.155), vec2(0.039, 0.010));
	float top = ellipse(p - vec2(0.0, 0.032), vec2(0.043, 0.012));
	float side_angle = (p.x + 0.012) / 0.063;
	float roll = sqrt(max(0.0, 1.0 - side_angle * side_angle));
	float falloff = exp(-max(p.y, 0.0) * 9.0);
	float streak = 0.025 * sin(145.0 * p.x + 1.8 * sin(p.y * 42.0));
	vec3 wax_color = mix(vec3(0.9, 0.63, 0.39), vec3(0.48, 0.21, 0.11), clamp(p.y * 5.0, 0.0, 1.0));
	wax_color *= wax_light * (falloff * (0.24 + 0.68 * roll) + streak) * 0.97;
	color = mix(color, wax_color, max(wax, foot) * surface);
	color = mix(color, vec3(0.84, 0.57, 0.29) * wax_light, top * surface);
	float pool = ellipse(p - vec2(0.0, 0.033), vec2(0.029, 0.007));
	color = mix(color, vec3(0.98, 0.63, 0.32) * wax_light, pool * 0.61 * surface);
	float drip_len = 0.093 + 0.023 * cos((p.x - 0.027) * 154.0);
	float drip = (1.0 - smoothstep(0.004, 0.009, abs(p.x - 0.027 + 0.009 * p.y))) *
		smoothstep(0.040, 0.044, p.y) * (1.0 - smoothstep(drip_len, drip_len + 0.004, p.y));
	color += drip * vec3(0.21, 0.13, 0.078) * light * falloff;
	float wick = (1.0 - smoothstep(0.002, 0.0036, abs(p.x + (p.y - 0.019) * 0.22))) *
		smoothstep(0.002, 0.006, p.y) * (1.0 - smoothstep(0.030, 0.033, p.y));
	color = mix(color, vec3(0.047, 0.021, 0.012), wick * max(surface, catch_light * 0.3));
	float wick_tip = ellipse(p - vec2(0.0, 0.004), vec2(0.0030, 0.0039));
	color += vec3(1.0, 0.35, 0.058) * wick_tip * catch_light;

	float growth = smoothstep(0.277, 0.77, ignition);
	float flame_height = (0.082 + 0.007 * sin(TIME * 14.0) + 0.004 * sin(TIME * 22.0)) * (0.11 + 0.89 * growth);
	flame_height *= mix(1.0, 0.54, gust);
	float t = clamp((0.008 - p.y) / flame_height, 0.0, 1.0);
	float breath = sin(ignition * 48.0) * growth * (1.0 - growth);
	float bend = (0.009 * sin(TIME * 7.0) + 0.013 * sin(TIME * 3.3 + 1.1) + 0.015 * breath
		+ gust * (0.115 + sin(TIME * 21.0) * 0.021)) * t * t;
	float width = 0.018 * (0.26 + 0.74 * growth + breath * 0.16) * pow(max(0.0, sin(pow(t, 0.66) * PI)), 0.72);
	float edge = abs(p.x - bend) - width;
	float flame = (1.0 - smoothstep(-0.0010, 0.0024, edge)) * smoothstep(0.004, 0.06, t) *
		(1.0 - smoothstep(0.975, 1.0, t));
	float core_x = 1.0 - smoothstep(0.001, max(0.004, width), abs(p.x - bend));
	float core = core_x * (1.0 - smoothstep(0.31, 0.91, t));
	vec3 hue = mix(vec3(1.0, 0.43, 0.114), vec3(1.0, 0.96, 0.72), core);
	hue = mix(hue, vec3(0.54, 0.44, 0.60), (1.0 - smoothstep(0.0, 0.16, t)) * 0.54);
	color = mix(color, hue, flame * smoothstep(0.276, 0.43, ignition));

	if (ignition < 0.70) {
		color += ignition_sparks(p);
	}

	for (int i = 0; i < 5; i++) {
		float f = float(i);
		float rise = fract(TIME * (0.33 + f * 0.037) + f * 0.23);
		vec2 ember_position = vec2(0.055 * (sin(f * 7.35) + sin(TIME + f) * 0.25) * rise, -0.036 - 0.157 * rise);
		float spark = exp(-length(p - ember_position) * (580.0 + 65.0 * f));
		color += vec3(0.85, 0.34, 0.078) * spark * sin(rise * PI) * light * (1.0 - descent * 0.65);
	}

	float brightness = dot(color, vec3(0.2126, 0.7152, 0.0722));
	color = mix(vec3(brightness), color, 0.19 + 0.43 * flame);
	vec2 texture_size = vec2(textureSize(landscape_ink, 0));
	float landscape_aspect = max(1.0, texture_size.x) / max(1.0, texture_size.y);
	vec2 image_span = min(vec2(1.0), vec2(aspect_ratio / landscape_aspect, landscape_aspect / aspect_ratio));
	vec3 landscape = texture(landscape_ink, vec2(0.5) + (UV - vec2(0.5)) * image_span).rgb;
	float ink = dot(landscape, vec3(0.2126, 0.7152, 0.0722));
	vec2 vignette = (UV - vec2(0.5, 0.43)) * vec2(0.91 * aspect_ratio, 1.25);
	float fade_in = smoothstep(0.46, 1.0, descent) * exposure;
	float wash = exp(-dot(vignette, vignette) * 3.5) * fade_in * (0.009 + ink * 0.11);
	color += vec3(wash);
	COLOR = vec4(max(color, vec3(0.0)), 1.0);
}
