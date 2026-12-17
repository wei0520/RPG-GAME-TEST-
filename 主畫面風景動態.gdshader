shader_type canvas_item;

uniform float elapsed = 0.0;
uniform sampler2D sky_art : source_color, filter_linear, repeat_disable;
uniform float settle : hint_range(0.0, 1.0) = 0.0;

float patch(vec2 uv, vec2 center, vec2 radius) {
	vec2 point = (uv - center) / radius;
	return 1.0 - smoothstep(0.25, 1.0, dot(point, point));
}

// 每叢共用風向，只有金色的穗尖跟著偏移。座標以 1280 × 720 原畫為準。
float ear_wind(vec2 p, vec2 tip, vec2 radius, float strength) {
	float mask = patch(p, tip, radius);
	float t = elapsed - tip.x * .0024;
	float gust = smoothstep(.02, .94, .62 * sin(t * .93) + .38 * sin(t * 1.73 + 1.2));
	float ease = .14 * sin(t * 1.87 + tip.y * .11);
	return strength * mask * (gust + ease - .22);
}

float straw(vec3 c) {
	return smoothstep(.065, .18, c.r - c.b) * smoothstep(.50, .73, c.r);
}

// 以原畫兩端的天空交疊成連續雲帶。接縫隨雲移動，不翻轉筆觸。
vec3 cloud_strip(vec2 p, vec2 du, vec2 dv) {
	const float overlap = .14;
	const float period = 1.0 - overlap;
	float x = mod(p.x, period);
	vec3 base = textureGrad(sky_art, vec2(x, p.y), du, dv).rgb;
	if (x < overlap) {
		vec3 tail = textureGrad(sky_art, vec2(x + period, p.y), du, dv).rgb;
		base = mix(tail, base, smoothstep(0., overlap, x));
	}
	return base;
}

// 兩層雲取自原畫不同高度，只改變水平位置。
vec3 sky_paint(vec2 uv, vec2 du, vec2 dv, vec3 original) {
	// 順著山線和右側樹冠收邊，在到達輪廓之前淡回原畫。
	float skyline = .285 + .025 * smoothstep(.25, .42, uv.x)
		- .041 * smoothstep(.48, .59, uv.x)
		- .064 * smoothstep(.76, .92, uv.x);
	float air = 1.0 - smoothstep(skyline - .085, skyline, uv.y);
	if (air <= 0.0) {
		return original;
	}

	// 高處雲團受風較明顯，風速緩慢增減，兩層都持續向右。
	float wind = elapsed + 1.1 * sin(elapsed * .094) + .6 * sin(elapsed * .16);
	vec2 near_uv = vec2(uv.x * .84 + .064 - .0067 * wind, min(uv.y, .203));
	vec3 high = cloud_strip(near_uv, du * vec2(.84, 1.), dv);
	vec3 warmth = vec3(.066, .049, .022) * (uv.x - .5);
	if (uv.y < .11) {
		return high + warmth;
	}
	// 低雲使用靠近地平線的橫向亮筆，取樣範圍不碰到樹葉。
	vec2 low_uv = vec2(uv.x * .765 + .095 - .00225 * elapsed, .047 + uv.y * .68);
	vec3 low = cloud_strip(low_uv, du * vec2(.765, 1.), dv * vec2(1., .68));
	float band = smoothstep(.11, .202, uv.y);
	// 用亮部的輪廓分層，避免固定水平線切斷雲緣。
	float light = smoothstep(.76, .96, high.r);
	float distant = smoothstep(.73, .92, low.r);
	float blend = clamp(band + band * (1.0 - band) * (distant - light) * 2., 0., 1.);
	vec3 clouds = mix(high, low, blend);
	// 暖光固定在右方。遠雲往山脊變淡，不讓白色雲塊蓋住山頭。
	clouds += warmth;
	clouds = mix(clouds, vec3(.87, .89, .94), .26 * smoothstep(.13, .26, uv.y));
	float mist = 1.0 - smoothstep(.192, .242, uv.y);
	return mix(original, clouds, air * mist);
}

void fragment() {
	vec2 uv = UV;
	vec3 paint = texture(TEXTURE, uv).rgb;
	vec2 du = dFdx(uv);
	vec2 dv = dFdy(uv);
	vec2 p = uv * vec2(1280., 720.);
	if (p.y > 338. && p.x > 400.) {
		float dx = 0.;
		if (p.y < 398. && p.x < 940.) {
			dx = ear_wind(p, vec2(824., 371.), vec2(59., 21.), .85);
		} else if (p.x < 715.) {
			dx = ear_wind(p, vec2(491., 577.), vec2(59., 36.), 1.8)
				+ ear_wind(p, vec2(581., 541.), vec2(57., 44.), 2.3)
				+ ear_wind(p, vec2(659., 541.), vec2(49., 37.), 1.8);
		} else if (p.x < 940.) {
			dx = ear_wind(p, vec2(847., 477.), vec2(62., 46.), 1.9);
		} else if (p.y < 520.) {
			dx = ear_wind(p, vec2(1132., 419.), vec2(44., 70.), 2.5);
		} else {
			dx = ear_wind(p, vec2(1131., 617.), vec2(53., 35.), 1.8);
		}
		if (abs(dx) > .001) {
			vec2 offset = vec2(dx, dx * .46) / vec2(1280., 720.);
			vec3 moved = textureGrad(TEXTURE, uv - offset, du, dv).rgb;
			paint = mix(paint, moved, max(straw(paint), straw(moved)));
		}
	}
	if (uv.y < .242) {
		paint = sky_paint(uv, du, dv, paint);
	}

	float shadow_x = fract(elapsed / 39.0) * 1.85 - 0.42;
	float shadow = patch(uv, vec2(shadow_x, 0.65), vec2(0.46, 0.32));
	float sunlight = patch(uv, vec2(0.98, 0.51), vec2(0.56, 0.26)) * (0.48 + 0.38 * sin(elapsed * 0.22));
	paint *= vec3(1.0) - 0.085 * shadow * vec3(1.0, 0.86, 0.76);
	paint *= vec3(1.0) + 0.20 * sunlight * vec3(1.0, 0.82, 0.46);
	float focus = patch(uv, vec2(0.21, 0.46), vec2(0.66, 0.62));
	paint = mix(paint, vec3(0.063, 0.086, 0.088), settle * (0.15 + 0.27 * (1.0 - focus)));
	COLOR = vec4(paint, 1.0);
}
