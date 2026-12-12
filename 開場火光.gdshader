shader_type canvas_item;
render_mode unshaded;

uniform float elapsed = 0.0;
uniform bool woodpile = false;
varying vec4 picture_tint;

void vertex() {
	picture_tint = COLOR;
}

// 在原圖像素尺度上收斂細碎雜訊，保留屋簷、柴枝和牆上剪影的邊界。
vec3 paint_detail(sampler2D source_tex, vec2 uv, vec2 texel) {
	vec3 pigment = texture(source_tex, uv).rgb;
	vec2 offset = texel * .88;
	vec3 nearby = texture(source_tex, uv + offset).rgb + texture(source_tex, uv - offset).rgb
		+ texture(source_tex, uv + vec2(offset.x, -offset.y)).rgb
		+ texture(source_tex, uv + vec2(-offset.x, offset.y)).rgb;
	vec3 detail = pigment - nearby * .25;
	float edge = smoothstep(.005, .040, dot(detail, detail));
	return pigment + detail * mix(-.52, .10, edge);
}

float light_pool(vec2 uv, vec2 center, vec2 radius) {
	vec2 d = (uv - center) / radius;
	float intensity = max(0.0, 1.0 - dot(d, d));
	return intensity * intensity;
}

// 灰燼只在幾處火源上方翻飛。每顆都有自己的起始時間、速度和消散位置。
float drifting_sparks(vec2 uv, float time) {
	vec2 grid = uv * vec2(18.0, 9.0);
	vec2 cell = floor(grid);
	vec3 seed = fract(vec3(cell.xyx) * vec3(.1031, .1030, .0973));
	seed += dot(seed, seed.yzx + 33.33);
	seed = fract((seed.xxy + seed.yzz) * seed.zyx);
	float age = fract(seed.y + time * (.32 + seed.z * .42));
	float drift = .10 * sin(age * 5.0 + seed.x * 23.0) + .11 * (age - .5);
	vec2 at = vec2(.22 + seed.x * .56 + drift, .91 - age * .82);
	vec2 distance_px = (fract(grid) - at) * vec2(71.1, 80.0);
	distance_px.x += distance_px.y * (.08 + seed.z * .28);
	distance_px.y *= .42 + .32 * seed.z;
	float spark = 1.0 - smoothstep(.32, 1.45, length(distance_px));
	return spark * smoothstep(.0, .16, age) * (1.0 - smoothstep(.52, 1.0, age));
}

vec3 burning_street(sampler2D source_tex, vec3 paint, vec2 uv) {
	float heat = smoothstep(.025, .24, paint.r - paint.b) * smoothstep(.26, .76, paint.r);
	float reflection = smoothstep(.625, .685, uv.y);
	float phase = uv.x * 28.0 + uv.y * 8.0;
	float pulse = .55 * sin(elapsed * 5.4 + phase) + .27 * sin(elapsed * 10.8 - phase * .74)
		+ .18 * sin(elapsed * 2.3 - phase * 1.6);
	// 屋頂火舌向上飄，水面倒影則沿著街面橫向晃動。
	vec2 flutter = vec2(sin(uv.y * 76.0 + elapsed * 7.8), sin(uv.x * 117.0 - elapsed * 9.0));
	vec2 ripple = vec2(sin(uv.y * 242.0 + elapsed * 3.3), 0.0);
	vec2 displaced = uv + mix(flutter * vec2(.0016, .0038), ripple * .0024, reflection);
	paint = mix(paint, texture(source_tex, displaced).rgb, heat * .48);
	paint += heat * (vec3(.065, .012, -.055) + vec3(.13, .078, .034) * pulse);

	float roof = light_pool(uv, vec2(.335, .26), vec2(.18, .21));
	float window = light_pool(uv, vec2(.312, .545), vec2(.122, .19));
	float far_roof = light_pool(uv, vec2(.477, .429), vec2(.106, .146));
	float far_side = light_pool(uv, vec2(.75, .486), vec2(.151, .206));
	float right = light_pool(uv, vec2(.933, .451), vec2(.107, .223));
	float firelight = roof + window + far_roof + far_side + right;
	// 讓筆觸內的亮暗決定暖光的受光面，保持門框和屋樑的黑色。
	float surface = smoothstep(.055, .36, paint.b) * (1.0 - heat);
	paint += vec3(.125, .049, .011) * firelight * surface * (.86 + .30 * pulse);
	float updraft = roof + window + far_roof + far_side;
	if (updraft > .04) {
		paint += vec3(.84, .48, .18) * drifting_sparks(uv, elapsed) * smoothstep(.04, .72, updraft);
	}
	return paint;
}

void fragment() {
	float ratio = SCREEN_PIXEL_SIZE.y * TEXTURE_PIXEL_SIZE.x / (SCREEN_PIXEL_SIZE.x * TEXTURE_PIXEL_SIZE.y);
	vec2 cover = min(vec2(1.0), vec2(ratio, 1.0 / ratio));
	vec2 focus = woodpile ? vec2(.675, .43) : vec2(.558, .497);
	vec2 uv = (UV - focus) * cover + focus;
	if (!woodpile) {
		uv = mix(uv, focus, .028 * smoothstep(0.0, 12.0, elapsed));
	}
	vec3 paint = paint_detail(TEXTURE, uv, TEXTURE_PIXEL_SIZE);
	if (woodpile) {
		// 柴縫完全靜止，讓牆面反光襯出爪影，眨眼由上層遮罩處理。
		float wall = light_pool(uv, vec2(.681, .431), vec2(.252, .236));
		float ochre = smoothstep(.32, .82, paint.r);
		paint += vec3(.085, .047, .008) * wall * ochre;
		paint *= mix(vec3(.965, .965, .91), vec3(1.025, 1.01, 1.0), wall);
	} else {
		paint = burning_street(TEXTURE, paint, uv);
	}
	COLOR = vec4(clamp(paint, 0.0, 1.0), 1.0) * picture_tint;
}
