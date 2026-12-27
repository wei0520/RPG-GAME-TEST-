shader_type canvas_item;
uniform bool clearing = false;
varying vec2 ground;

void vertex() {
	ground = VERTEX;
}

void fragment() {
	// 取樣實物砂礫的明暗，壓成暖灰階。紋理不跟著路徑拉伸。
	vec2 p = floor(ground*.5)*2.+1.;
	float soil = texture(TEXTURE, p/528.).g;
	float fines = texture(TEXTURE, (p.yx+121.)/173.).g;
	float side = abs(UV.y*2.-1.);
	if (clearing) {
		side = length((UV - .5) * 2.);
	}
	// 兩側草土交界隨土塊深淺內縮，讓路肩有缺口。保留中線的通行辨識度。
	float bank = texture(TEXTURE, (floor(p/3.)+vec2(39.,18.))/104.).g;
	float rut = texture(TEXTURE, (p.yx+vec2(87.,169.))/766.).g;
	float shoulder = smoothstep(.26,.74,side);
	float d = side + .06*sin(p.y*.044 + p.x*.021) + .04*cos(p.x*.081-p.y*.065)
		+ shoulder*clamp((bank-.42)*1.35 + (rut-.42)*.77,-.17,.24);
	float erode = texture(TEXTURE,(floor(p/6.)+vec2(70.))/221.).r;
	float wear = d + (erode-.51)*.84 + (fines-.40)*.77 + (soil-.4)*.5;
	float cover = (1.-smoothstep(.52, .97,wear))*(1.-smoothstep(.86,1.,side));
	float track_dist = abs(side-.31+(bank-.43)*.32+(rut-.4)*.14);
	float tracks = (1.-smoothstep(.025,.115,track_dist))*smoothstep(.29,.54,rut);
	if (clearing) { tracks = 0.; }
	float tone = floor(clamp(.55+(soil-.36)*1.23+(fines-.41)*.24-.2*d-tracks*.105+(erode-.52)*.51+(bank-.42)*.37,0.,1.)*9.)/9.;
	vec3 dust = mix(vec3(.33,.295,.248),vec3(.88,.79,.65),tone);
	dust *= .92+.10*smoothstep(.29,.55,rut+.16*(bank-.42));
	dust = mix(dust,vec3(.37,.345,.262),smoothstep(.44,.86,d)*.45);
	COLOR = vec4(dust,cover*.95);
}
