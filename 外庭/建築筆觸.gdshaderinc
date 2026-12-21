// 取樣格固定在圖集上，鏡頭移動時保持穩定。pitch 是一格對應的原圖像素。
if (masonry_pitch > 0. && COLOR.a > .9) {
	vec2 cell = TEXTURE_PIXEL_SIZE * masonry_pitch;
	vec2 anchor = (floor(UV/cell) + .5) * cell;
	vec2 d = cell * .28;
	vec3 block = (texture(TEXTURE, anchor+d).rgb + texture(TEXTURE, anchor-d).rgb
		+ texture(TEXTURE, anchor+vec2(d.x,-d.y)).rgb
		+ texture(TEXTURE, anchor+vec2(-d.x,d.y)).rgb) * .25;
	// 保留深色木樑與門框，把細碎的磚瓦高光併入相近色階。
	float light = dot(block, vec3(.28,.58,.14));
	float value = floor(light*19.+.5)/19.;
	vec3 paint = mix(block, vec3(light), .09) + (value-light)*.65;
	paint = (paint-.40)*.91+.40;
	COLOR.rgb = mix(COLOR.rgb, paint, .57+.25*smoothstep(.07,.2,light));
}
