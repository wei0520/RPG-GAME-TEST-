shader_type canvas_item;

// 所有投影都在未放大的村莊格子上查詢原圖的透明輪廓。
// 屋簷與煙囪保留剪影，地面凹凸只讓剪影邊線錯開一兩格。
varying vec4 shade;
varying vec2 ground;
void vertex() {
	shade = COLOR;
	ground = VERTEX;
}
void fragment() {
	vec2 p = floor(ground);
	vec2 delta = p + .5 - ground;
	float row = floor(p.y / 4.);
	float col = floor(p.x / 6.);
	delta.x += mod(row * 2. + floor(row * .43), 3.) - 1.;
	delta.y += mod(col + 2. * floor(col * .3), 3.) - 1.;
	// 補償斜投影的 UV 偏量，避免畫面放大後出現半格斜邊。
	vec2 pixel_uv = UV + dFdx(UV) * (delta.x / dFdx(ground.x))
		+ dFdy(UV) * (delta.y / dFdy(ground.y));
	float mask = texture(TEXTURE, pixel_uv).a;
	COLOR = vec4(shade.rgb, shade.a * step(.50,mask));
}
