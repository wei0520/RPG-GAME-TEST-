shader_type canvas_item;
render_mode unshaded;

// 全院共用暖木與亞麻色，保留草木、釉料和布料的原色差異。
varying vec4 tint;
uniform ivec2 garden_size = ivec2(0);
uniform float dye_strength = .26;

void vertex() {
	tint = COLOR;
}

void fragment() {
	// 放大像素圖時，只在像素接縫做抗鋸齒，避免模糊細小的書脊與木框。
	vec2 texel = UV / TEXTURE_PIXEL_SIZE;
	vec2 footprint = max(fwidth(texel), vec2(.001));
	if (textureSize(TEXTURE, 0) == garden_size) {
		// 窗外樹冠取樣以原圖為準，縮放鏡頭時不切換濾鏡。
		vec2 leaf = floor(texel / 3.) * 3. + 1.5;
		// 平均一格中的九個像素，避免單片亮葉變成白點。
		vec2 d = vec2(2./3., -2./3.);
		COLOR = (texture(TEXTURE, (leaf + d.xx) * TEXTURE_PIXEL_SIZE)
			+ texture(TEXTURE, (leaf + d.xy) * TEXTURE_PIXEL_SIZE)
			+ texture(TEXTURE, (leaf - d.xy) * TEXTURE_PIXEL_SIZE)
			+ texture(TEXTURE, (leaf - d.xx) * TEXTURE_PIXEL_SIZE)) * .25 * tint;
	} else if (TEXTURE_PIXEL_SIZE.x < 1.0 && max(footprint.x, footprint.y) < 1.0) {
		vec2 center = floor(texel) + .5;
		// 像素內部採中心色，只有取樣範圍真的跨過邊界時才混入鄰色。
		vec2 d = texel - center;
		vec2 offset = sign(d) * max(vec2(0.), .5 - (.5 - abs(d)) / (.72 * footprint));
		COLOR = texture(TEXTURE, (center + offset) * TEXTURE_PIXEL_SIZE) * tint;
	}
	float luminance = dot(COLOR.rgb, vec3(.299, .587, .114));
	if (TEXTURE_PIXEL_SIZE.x < 1.0) {
		// 保留被面染色，暗木框帶暖棕，亮布料偏亞麻色。
		vec3 dye = COLOR.rgb - vec3(luminance);
		vec3 oak = vec3(.138,.095,.057) * smoothstep(0.,.14,luminance) * (1.0 - smoothstep(.19,.46,luminance));
		COLOR.rgb = vec3(1.04,1.,.916)*luminance + oak + dye_strength*dye;
	} else if (max(COLOR.r,COLOR.b) - min(COLOR.r,COLOR.b) < .005) {
		COLOR.rgb *= vec3(1.14,.98,.81);
	}
}
