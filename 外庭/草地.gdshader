shader_type canvas_item;
varying vec2 yard;
void vertex() {
	yard = VERTEX;
}
void fragment(){
	vec2 pixel = UV / TEXTURE_PIXEL_SIZE;
	vec2 local = mod(pixel,64.);
	vec2 margin = min(local,64.-local);
	float weight = smoothstep(0.,9.,min(margin.x,margin.y));
	// 交界借用同一小片草，避免在圖磚邊緣拉伸草葉。
	vec2 span = vec2(159.,129.);
	vec2 sample_pos = abs(mod(mat2(vec2(.94,.34),vec2(-.34,.94))*yard + vec2(36.,58.),2.*span) - span);
	vec3 base = texture(TEXTURE,(vec2(1213.,588.)+sample_pos)*TEXTURE_PIXEL_SIZE).rgb;
	vec3 grass = mix(base, COLOR.rgb, .71*weight);
	float sun = smoothstep(.48,.92, sin(yard.x*.012-yard.y*.027)*.35+sin(yard.x*.006+yard.y*.022)*.65);
	float fleck = smoothstep(.47,.62, grass.g*.5 + base.g*.67);
	grass += vec3(.14,.112,.047)*sun*fleck;
	float d = .5+.27*sin(yard.x*.013+yard.y*.031)+.23*sin(yard.y*.022-yard.x*.009);
	grass *= mix(vec3(.86,.89,.92),vec3(1.09,1.07,1.02),d);
	COLOR = vec4(grass,1.);
}
