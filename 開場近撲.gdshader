shader_type canvas_item;
render_mode unshaded;

uniform sampler2D shot : source_color, filter_linear, repeat_disable;
uniform float elapsed = 0.0;

vec2 turn(vec2 point, float angle) {
	float c = cos(angle);
	float s = sin(angle);
	return vec2(c * point.x - s * point.y, s * point.x + c * point.y);
}

float tapered_edge(vec2 point, vec2 from, vec2 to, float near_width, float far_width) {
	vec2 segment = to - from;
	float progress = clamp(dot(point - from, segment) / dot(segment, segment), 0.0, 1.0);
	return length(point - from - segment * progress) - mix(near_width, far_width, progress);
}

float claw(vec2 point, vec2 base, vec2 joint, vec2 bend, vec2 tip, float width) {
	float first = tapered_edge(point, base, joint, width, width * .65);
	float middle = tapered_edge(point, joint, bend, width * .65, width * .29);
	return min(min(first, middle), tapered_edge(point, bend, tip, width * .29, .0015));
}

float shadow_shape(vec2 point) {
	float palm = (length((point - vec2(.19, .12)) / vec2(.34, .167)) - 1.0) * .167;
	float upper = claw(point, vec2(.05, .017), vec2(-.132, -.067), vec2(-.25, -.02), vec2(-.311, .086), .072);
	float middle = claw(point, vec2(.032, .125), vec2(-.126, .078), vec2(-.253, .163), vec2(-.278, .283), .071);
	float lower = claw(point, vec2(.085, .207), vec2(-.057, .206), vec2(-.144, .284), vec2(-.145, .386), .056);
	return min(min(palm, upper), min(middle, lower));
}

void fragment() {
	float screen_aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 source_size = vec2(textureSize(shot, 0));
	float source_aspect = source_size.x / source_size.y;
	vec2 cover = min(vec2(1.0), vec2(screen_aspect / source_aspect, source_aspect / screen_aspect));
	float rise = 1.0 - pow(1.0 - clamp(elapsed / .124, 0.0, 1.0), 2.0);
	float shake = sin(elapsed * 96.0) * (1.0 - smoothstep(.018, .168, elapsed));
	vec2 center = mix(vec2(.51, .49), vec2(.68, .426), rise);
	center += vec2(.022, -.017) * shake;
	vec2 lens = turn((UV - .5) * cover, -.121 * shake);
	vec2 sample_uv = center + lens * (1.0 - .19 * dot(lens, lens)) / mix(1.065, 2.38, rise);
	float burst = 1.0 - smoothstep(.035, .141, elapsed);
	vec2 streak = lens * (.085 * burst) + vec2(.013, -.009) * burst;
	vec3 view = texture(shot, sample_uv).rgb * .57;
	view += texture(shot, sample_uv + streak).rgb * .27;
	view += texture(shot, sample_uv - streak).rgb * .16;
	view *= (.90 + .34 * burst) * (1.0 - .42 * smoothstep(.20, .65, length(lens)));

	// The foreground shadow crosses the wood in the existing shot and closes over the lens.
	float reach = smoothstep(.018, .163, elapsed);
	float follow = smoothstep(.119, .251, elapsed);
	vec2 hand_at = mix(vec2(1.22, .23), vec2(.435, .315), reach) + vec2(-.45, .215) * follow;
	vec2 close_up = (UV - hand_at) * vec2(clamp(screen_aspect / source_aspect, .78, 1.30), 1.0);
	vec2 hand = turn(close_up, .165 - .30 * reach) / (.36 + reach * 1.05 + follow * .83);
	float shape = shadow_shape(hand);
	float shadow = (1.0 - smoothstep(-.032, .011, shape)) * smoothstep(.022, .079, elapsed);
	float rim = exp(-104.0 * abs(shape)) * (1.0 - follow);
	vec3 silhouette = view * .044 + vec3(.013, .022, .037) * rim;
	float buried = smoothstep(.164, .252, elapsed);
	COLOR = vec4(mix(view, silhouette, shadow) * (1.0 - buried), COLOR.a);
}
