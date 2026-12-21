shader_type canvas_item;
render_mode unshaded;

uniform sampler2D paper_texture : filter_linear, repeat_disable;
uniform sampler2D wood_texture : filter_linear_mipmap, repeat_enable;
uniform vec2 room_size;
uniform vec2 ember_origin = vec2(-1.);
uniform vec2 lamp_origin = vec2(-1.);
uniform int cover_count = 0;
uniform vec4 covers[8];
uniform vec2 hall_edges;
uniform vec2 entry_center;
uniform vec2 window_sill;
uniform bool has_window = true;
uniform vec2 room_origin;
uniform bool corridor = false;
uniform vec2 traveler_position;
uniform float exploring = 0.0;
uniform vec2 passage = vec2(-1.0);
uniform vec4 bed_bounds = vec4(-100., -100., 0., 0.);
uniform vec4 other_beds = vec4(-100.0);
uniform float wood_strength : hint_range(0.0, 1.0) = 1.0;
uniform float conversation : hint_range(0.0, 1.0) = 0.0;

varying vec2 paper_position;

void vertex() {
	paper_position = VERTEX;
}

float paper_tone(vec2 uv) {
	return dot(texture(paper_texture, uv).rgb, vec3(.299, .587, .114));
}

// 灰塵在各自的小範圍內緩降，淡出後才回到上方。
float drifting_dust(vec2 p, float pixel) {
	vec2 spacing = vec2(37.0, 43.0);
	vec2 cell = floor(p / spacing);
	vec3 seed = fract(cell.xyx * vec3(.1031, .1030, .0973));
	seed += dot(seed, seed.yzx + 33.33);
	seed = fract((seed.xxy + seed.yzz) * seed.zyx);
	float age = fract(seed.x + TIME * (.051 + .038 * seed.z));
	float drift = sin(TIME * .43 + seed.y * 13.0) * .105;
	vec2 center = vec2(.29 + .51 * seed.y + drift - age * .09, .15 + age * .7);
	vec2 offset = (fract(p / spacing) - center) * spacing;
	float radius = .50 + .27 * seed.z;
	float coverage = 1.0 - smoothstep(radius - pixel, radius + pixel, length(offset));
	float fade = smoothstep(.0, .25, age) * (1.0 - smoothstep(.64, 1.0, age));
	return coverage * fade;
}

float distance_from_bed(vec2 p, vec2 origin) {
	vec2 edge = abs(p - origin - .5 * bed_bounds.zw) - .5 * bed_bounds.zw;
	return max(edge.x, edge.y);
}

void fragment() {
	// 木紋、窗影以全院原點對齊，內廊與橫廊之間不重置格距。
	const float cell = 4.0 / 3.0;
	vec2 p = (floor((paper_position + room_origin) / cell) + .5) * cell - room_origin;
	vec2 texture_size = vec2(textureSize(paper_texture, 0));
	vec2 uv = fract((p + room_origin + (texture_size - room_size) * .5) / texture_size);
	float fibers = paper_tone(uv) - paper_tone(uv + vec2(5.0, 3.0) / texture_size);
	float grain = clamp(fibers * .30, -.013, .013) * .48;

	// 木紋按房間座標平鋪，床面與牆面不受地板投影影響。
	float bed_distance = 1000.;
	if (bed_bounds.z > 0.0) {
		bed_distance = distance_from_bed(p, bed_bounds.xy);
		bed_distance = min(bed_distance, min(distance_from_bed(p, other_beds.xy), distance_from_bed(p, other_beds.zw)));
	}
	float depth = p.y - window_sill.y;
	bool doorway = p.x > passage.x && p.x < passage.y;
	float boards = (doorway ? 1.0 : smoothstep(0.0, 2.0, depth)) * smoothstep(0.0, 2.0, bed_distance);
	vec2 floor_scale = vec2(415., 271.);
	vec2 floor_uv = (p + room_origin - vec2(0.0, window_sill.y)) / floor_scale;
	vec3 timber = textureGrad(wood_texture, floor_uv, dFdx(paper_position)/floor_scale, dFdy(paper_position)/floor_scale).rgb;
	float wood = dot(timber, vec3(.30, .59, .11)) - .385;

	// 窗格的影子沿地板向左延伸，離窗越遠邊界越柔。
	float across = p.x - window_sill.x + depth * .68;
	float width = 38.0 + max(depth, 0.0) * .14;
	float spread = 4.0 + max(depth, 0.0) * .05;
	float beam = 1.0 - smoothstep(width - spread, width + spread, abs(across));
	float panes = smoothstep(1.0, spread, abs(across)) * smoothstep(1.5, spread, abs(depth - 110.0));
	float patch = smoothstep(40.0, 54.0, depth) * (1.0 - smoothstep(165.0, 192.0, depth));
	float edge_distance = min(p.x, room_size.x - p.x);
	float sun = has_window ? beam * patch * mix(.19, 1.0, panes) * boards * smoothstep(.0, 31., edge_distance) : 0.0;
	sun = mix(sun, floor(sun*7. + .5)/7., .55);
	float pixel = max(.44, fwidth(paper_position.x) * .65);
	float dust = 0.0;
	if (sun > .01) {
		dust = drifting_dust(paper_position, pixel) * sun;
		// 緩慢掠過的雲影，窗格與木紋都維持在原位。
		sun *= 1.0 + .021 * sin(TIME * .34 + across * .018) + .009 * sin(TIME * .58 - depth * .029);
	}
	vec2 halo_offset = (p - window_sill + vec2(0., 53.)) / vec2(106.0, 74.0);
	float halo = has_window ? exp(-dot(halo_offset, halo_offset)) : 0.0;
	float spill = has_window ? exp(-abs(across) * .013 - abs(depth) * .005) * boards : 0.0;
	for (int i = 0; i < cover_count; i++) {
		vec2 margin = min(p - covers[i].xy, covers[i].zw - p);
		wood *= 1.0 - smoothstep(-1.0, 1.0, min(margin.x, margin.y));
	}
	float tone = wood * wood_strength * (.36 + .43 * sun + .14 * spill) * boards + grain;
	float lift = max(tone, 0.0) + .202 * sun + .135 * halo + .104 * spill + .16 * dust;
	if (bed_bounds.z > 0.) {
		// 被面高於地板，窗格投影往窗邊收。木紋與塵點只留在原本的地面層。
		float cloth = 1. - smoothstep(-4., 1., distance_from_bed(p, other_beds.zw));
		float reflected = smoothstep(-57.,-36.,across - 12.) * smoothstep(41.,66.,depth);
		lift += .093*cloth*reflected;
	}

	vec2 edge = abs(p / room_size * 2.0 - 1.0);
	float corners = .30 * smoothstep(.7, 1.0, edge.x) + .30 * smoothstep(.72, 1.0, edge.y);
	if (corridor) {
		// 內廊與橫廊在轉角共用木板，亮度依整條走廊的位置計算。
		vec2 at = p + room_origin;
		corners *= 1.0 - smoothstep(hall_edges.x - 28., hall_edges.x + 32., at.y);
		corners += .25 * smoothstep(hall_edges.y - 53., hall_edges.y, at.y);
		vec2 entry = (at - entry_center) / vec2(95., 123.);
		float light = exp(-dot(entry, entry)) * boards;
		lift += .062 * light;
	}
	if (doorway && depth < .0) {
		corners *= .34;
	}
	float plaster = doorway ? 0. : (1. - smoothstep(-41.,-37.,depth)) * (1. - halo);
	float feet = 1. - smoothstep(0., 9., bed_distance);
	float shadow = clamp(.72*corners + .30*feet*boards + max(-tone,0.)*3.6
		+ plaster*(.13 + .055*(paper_tone(uv)-.5)), 0., .86);
	// 用同一個世界座標計算明暗，門洞兩邊不會在鏡頭經過時突然變色。
	float distance_to_player = distance(p + room_origin, traveler_position);
	float falloff = .58 * smoothstep(158., 464., distance_to_player) * exploring;
	shadow = mix(shadow, 1., falloff);
	lift *= 1. - falloff;
	// 推近時讓房間邊界和被裁到的門漸隱，保留床邊與窗光。人物、對話框在這層之上。
	if (conversation > 0.0) {
		vec2 focus = (SCREEN_UV - vec2(.48, .40)) / vec2(.38, .57);
		float edge_fade = 1.0 - smoothstep(0.0, 72.0, min(p.x, room_size.x - p.x));
		float dim = conversation * max(edge_fade, smoothstep(.53, 1.1, length(focus)));
		shadow = mix(shadow, 1.0, dim);
		lift *= 1.0 - dim;
	}
	// 室內局部光源只影響附近陳設，保持遠處和接鄰空間的原色。
	vec3 tint = COLOR.rgb * mix(vec3(.91,.89,.84),vec3(1.,.886,.653),sun);
	float warmth = 0.;
	if (ember_origin.x > 0.) {
		vec2 d = (p - ember_origin) / vec2(27., 13.);
		float ember = exp(-dot(d,d));
		vec2 spread = (p - ember_origin - vec2(2., 30.)) / vec2(57., 41.);
		float flame = .96 + .09*sin(4.8*TIME) + .055*sin(8.7*TIME);
		warmth = (.24 * ember + .095 * exp(-dot(spread,spread))) * flame;
		vec2 steam = floor(p - ember_origin + vec2(0.,26.));
		if (abs(steam.x)<16. && steam.y<0. && steam.y>-31.) {
			float curl = steam.x + 2.5*sin(steam.y*.24 + TIME*2.);
			float mist = exp(-.13*curl*curl)+.65*exp(-.25*(curl-6.)*(curl-6.));
			lift += .14*mist*(1.+steam.y/31.)*(.72+.28*sin(TIME*3.+steam.y*.36));
		}
	} else if (lamp_origin.x > 0.) {
		vec2 pool = (p - lamp_origin - vec2(-4.,13.)) / vec2(31.,16.);
		warmth = .105 * exp(-dot(pool,pool));
	}
	if (warmth > .001) {
		warmth *= (1. - falloff)*(1. - shadow);
		tint = mix(tint, vec3(1.,.64,.32), warmth / max(.0001, lift + warmth));
		lift += warmth;
	}
	float alpha = shadow + lift * (1.0 - shadow);
	COLOR = vec4(tint * (lift * (1.0 - shadow) / max(alpha, .0001)), alpha * COLOR.a);
}
