shader_type canvas_item;

// 以門前石徑的圖稿座標定位反光，不染到人物和屋後草地。
void fragment() {
	vec2 p = floor(UV / TEXTURE_PIXEL_SIZE) - vec2(320.,32.);
	vec2 foot = p - vec2(144., 19.);
	// 暖色沿鋪石和積炭散開，在木墩前緣留一段短影。
	float chips = sin(p.x*.17 + p.y*.21) + .5*sin(p.x*.61 - p.y*.37);
	foot.x += .25*foot.y;
	float heat = length(foot / vec2(111., 52.)) + .045 * chips;
	float flame = floor(1.5 + .8*sin(TIME*4.3) + .49*sin(TIME*7.8));
	float fire = max(0., 6. - floor(heat*6.)) * (.063 + .008*flame);
	// 木墩的接觸陰影和投向右方的暗面。
	if (abs(foot.x-6.) < 31. && foot.y < 9.) fire *= .18;
	if (foot.x > -23. && foot.x < 20.+foot.y*.36 && foot.y < 37.) fire *= .44;
	// 光從窄窗向左前方展開。最亮處在窗下，越靠近小徑越淡。
	vec2 glass = p - vec2(-181., 0.);
	float depth = glass.y + 4.;
	glass.x += depth * .39;
	float half_width = 22. + depth * .48;
	float lateral = abs(glass.x) + 1.7 * chips;
	float side = 1. - smoothstep(half_width * .39, half_width + 9., lateral);
	float end_fade = 1. - smoothstep(9., 91., depth + 3. * chips);
	float lamp = .305 * side * end_fade * smoothstep(3., 14., depth);
	// 隨距離軟化窗櫺，定格的四階抖色不會隨鏡頭游動。
	float bar = min(abs(glass.x), abs(glass.y - 25.));
	lamp *= mix(.49, 1., smoothstep(.4, 3.1 + depth*.049, bar));
	vec2 g = mod(p, 4.);
	vec2 h = mod(g, 2.);
	vec2 b = floor(g*.5);
	float bayer = (4.*(2.*abs(h.x-h.y)+h.y) + 2.*abs(b.x-b.y)+b.y+.5)/16.;
	lamp = floor(lamp * 24. + bayer) / 24.;
	vec3 lit = fire > 0. ? vec3(1., .49, .13) : vec3(1., .69, .23);
	float weight = p.y > 0. ? max(fire, lamp) : 0.;
	float alpha = weight + COLOR.a * (1. - weight);
	COLOR = vec4(mix(COLOR.rgb, lit, weight / max(.001, alpha)), alpha);
}
