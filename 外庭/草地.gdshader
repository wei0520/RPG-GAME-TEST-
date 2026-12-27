shader_type canvas_item;
uniform vec2 village_origin = vec2(0.);
varying vec2 yard;
void vertex() {
	// TileMap 每個繪製區塊的原點不同。取回村莊座標，讓草紋跨區連續。
	vec2 origin = (MODEL_MATRIX[3].xy - village_origin) / MODEL_MATRIX[0].x;
	yard = VERTEX + round(origin);
}
void fragment(){
	vec2 pixel = UV / TEXTURE_PIXEL_SIZE;
	vec2 local = mod(pixel,64.);
	vec2 margin = min(local,64.-local);
	float weight = smoothstep(0.,16.,min(margin.x,margin.y));
	// 交界借用同一小片草，避免在圖磚邊緣拉伸草葉。
	vec2 span = vec2(159.,129.);
	vec2 plot = floor(yard*.50)*2.+1.;
	vec2 sample_pos = abs(mod(mat2(vec2(.94,.34),vec2(-.34,.94))*plot + vec2(36.,58.),2.*span) - span);
	vec3 base = texture(TEXTURE,(vec2(1213.,588.)+sample_pos)*TEXTURE_PIXEL_SIZE).rgb;
	vec3 grass = mix(base, COLOR.rgb, .52*weight);
	// 用較大尺度的草色打散規律斜紋，避免道路兩側出現平行的亮帶。
	vec2 patch_pos = abs(mod(plot * .21 + vec2(71., 23.), 2.*span) - span);
	float patch_tone = texture(TEXTURE,(vec2(1213.,588.)+patch_pos)*TEXTURE_PIXEL_SIZE).g;
	float sun = smoothstep(.37,.61,patch_tone);
	float fleck = smoothstep(.47,.62, grass.g*.5 + base.g*.67);
	grass += vec3(.061,.051,.025)*sun*fleck;
	float d = .25+.46*sun+.13*sin(yard.x*.013+yard.y*.031)+.10*sin(yard.y*.022-yard.x*.009);
	grass *= mix(vec3(.90,.915,.94),vec3(1.065,1.052,1.02),d);
	// 草色沿碎斑成片變化。低窪處偏冷，枯草露出少量土色。
	vec2 fold = abs(mod(plot.yx*.073 + vec2(13.,46.),2.*span) - span);
	float hollow = texture(TEXTURE,(vec2(1213.,588.)+fold)*TEXTURE_PIXEL_SIZE).g;
	float patch = (hollow-.42)*.72 + (patch_tone-.42)*.56 + (base.r-.44)*.21;
	float field = .47*sin(plot.x*.011+plot.y*.009+1.8*sin(plot.y*.013))
		+.31*cos(plot.y*.018-plot.x*.008)+.22*sin(plot.x*.027-plot.y*.021);
	patch += field*.11;
	grass *= mix(vec3(.77,.86,.91),vec3(1.),smoothstep(-.14,-.01,patch));
	grass *= mix(vec3(1.),vec3(1.15,1.075,.94),smoothstep(.02,.16,patch));
	float lum = dot(grass,vec3(.26,.61,.13));
	// 收斂細碎草點，大塊草色依地貌分布，不做逐幀噪點。
	grass += (floor(lum*17.+.5)/17.-lum)*.66;
	grass *= mix(vec3(.95,.97,.96),vec3(1.045,1.025,.98),smoothstep(-.065,.085,patch));
	COLOR = vec4(grass,1.);
}
