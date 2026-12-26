shader_type canvas_item;
uniform bool talking = false;
uniform bool impact = false;

void fragment() {
	vec2 p = floor(mod(UV / TEXTURE_PIXEL_SIZE, vec2(72.,80.)));
	if (talking && p.y < 41. && p.x < 41.) { discard; }
	vec3 c = COLOR.rgb;
	float dark = 1. - smoothstep(.15,.27,max(c.r,max(c.g,c.b)));
	c = mix(c,vec3(.231,.147,.115),dark*.84);
	// 與鍛爐中心共用時間及三組頻率，量化成三階火光。
	float heat = .14*sin(TIME*4.3)+.16*sin(TIME*7.8)+.075*sin(TIME*13.2);
	float level = step(-.09,heat)+step(.09,heat);
	float edge = 1.-texture(TEXTURE,UV+vec2(TEXTURE_PIXEL_SIZE.x,0.)).a;
	float inner = 1.-texture(TEXTURE,UV+vec2(2.*TEXTURE_PIXEL_SIZE.x,0.)).a;
	float mask = smoothstep(16.,31.,p.x)*(1.-smoothstep(55.,67.,p.y));
	float rim = max(edge,inner*.40)*mask;
	float warm = (.048+.020*level)*mask;
	if (impact) {
		warm += .24*(1.-smoothstep(12.,45.,distance(p,vec2(53.,59.))))*mask;
	}
	c += vec3(1.,.46,.105)*warm;
	c = mix(c,vec3(1.,.55,.19),rim*(.37+.105*level));
	COLOR.rgb = c;
}