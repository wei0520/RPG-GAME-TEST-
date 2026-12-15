shader_type canvas_item;
render_mode unshaded;

// 保留少量原色，讓木頭、織物與陶器在灰階環境中仍有材質差別。
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	// 放大像素圖時，只在像素接縫做抗鋸齒，避免模糊細小的書脊與木框。
	vec2 texel = UV / TEXTURE_PIXEL_SIZE;
	vec2 footprint = max(fwidth(texel), vec2(.001));
	if (TEXTURE_PIXEL_SIZE.x < 1.0 && max(footprint.x, footprint.y) < 1.0) {
		vec2 center = floor(texel) + .5;
		vec2 offset = clamp((texel - center) / footprint, vec2(-.5), vec2(.5));
		COLOR = texture(TEXTURE, (center + offset) * TEXTURE_PIXEL_SIZE) * tint;
	}
	float luminance = dot(COLOR.rgb, vec3(.299, .587, .114));
	COLOR.rgb = mix(vec3(luminance), COLOR.rgb, .18);
}
