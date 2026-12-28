// 僅供外庭舊圖集使用。色階固定在素材座標上，保留木紋與石牆原有的冷暖色。
// 在 fragment 內直接取樣，無畫面測試也能使用同一套程式。
{
	vec2 center = (floor(UV / ink_grid) + .5) * ink_grid;
	vec2 d = ink_grid * .48;
	vec3 stroke = (texture(TEXTURE,center + d).rgb + texture(TEXTURE,center - d).rgb
		+ texture(TEXTURE,center - vec2(d.x,-d.y)).rgb
		+ texture(TEXTURE,center + vec2(d.x,-d.y)).rgb) * .25;
	vec3 anchor = texture(TEXTURE,center).rgb;
	float contrast = dot(anchor-stroke, vec3(.28,.58,.14));
	vec3 ink = mix(stroke, anchor, .28 + .56 * smoothstep(.08,.22,abs(contrast)));
	// 深色窗櫺和木框保留一格的線幅。
	float groove = step(.106, dot(ink - COLOR.rgb, vec3(.28,.58,.14)));
	ink = mix(ink, COLOR.rgb, groove * .86);
	float light = dot(ink, vec3(.28, .58, .14));
	float value = clamp((light - .41) * 1.025 + .41, .10, .90);
	float band = floor(value * 14. + .5) / 14.;
	vec3 tint = floor((ink - light) * 20. + .5) / 20.;
	vec3 warmth = mix(vec3(-.011, -.005, .012), vec3(.036, .008, -.035), band);
	COLOR.rgb = clamp(vec3(band) + tint + warmth, vec3(.065), vec3(.95));
}
