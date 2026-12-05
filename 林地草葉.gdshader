shader_type canvas_item;
render_mode unshaded;

// 陣風與草葉彎曲移植自 00GameDevs（見素材/風拂草地授權.txt）。
uniform float wind_time = 0.0;

void vertex() {
	vec2 root = CUSTOM0.xy;
	float blade_scale = CUSTOM0.z;
	float blade = CUSTOM0.w;
	float height = UV.x;
	float phase = dot(root, vec2(16.3, 7.8));
	float shape = sin(phase + blade * 2.39996);
	float wave = sin(dot(root, vec2(1.1, .7)) - wind_time * 1.45);
	float gust = .5 + .5 * sin(dot(root, vec2(.48, -.31)) - wind_time * .63);
	float flutter = sin(wind_time * 2.6 + phase + blade * .23 + root.x * 3.0) * .025;
	vec2 bend = vec2((.12 + wave * .11 + gust * .13) * 42.0, (.035 + wave * .045 + flutter) * 18.0);
	vec2 stem = vec2((blade - 1.0) * 3.7, -10.4 - shape * 3.3);
	vec2 tangent = stem + bend * (2.0 * height);
	vec2 across = normalize(vec2(-tangent.y, tangent.x));
	float depth = smoothstep(90.0, 740.0, root.y * 128.0);
	float radius = .60 + mix(.73, 1.05, depth) * .5;
	VERTEX += bend * (height * height * blade_scale) + across * (UV.y * radius);
}

void fragment() {
	COLOR.a *= 1.0 - smoothstep(.20, 1.0, abs(UV.y));
}
