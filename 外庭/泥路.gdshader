shader_type canvas_item;
uniform bool clearing = false;
varying vec2 ground;

void vertex() {
	ground = VERTEX;
}

void fragment() {
	// 取樣實物砂礫的明暗，壓成暖灰階。紋理不跟著路徑拉伸。
	vec2 p = floor(ground*0.8)*1.25;
	float soil = texture(TEXTURE, p/528.).g;
	float fines = texture(TEXTURE, (p.yx+121.)/173.).g;
	float side = abs(UV.y*2.-1.);
	if (clearing) {
		side = length((UV - .5) * 2.);
	}
	float d = side + .06*sin(p.y*.044 + p.x*.021) + .04*cos(p.x*.081-p.y*.065);
	float erode = texture(TEXTURE,(floor(p/6.)+vec2(70.))/221.).r;
	float wear = d + (erode-.51)*.84 + (fines-.40)*.77 + (soil-.4)*.5;
	float cover = (1.-smoothstep(.52, .97,wear))*(1.-smoothstep(.86,1.,side));
	float tracks = smoothstep(.12,.28,side)*(1.-smoothstep(.31,.49,side));
	if (clearing) { tracks = 0.; }
	float tone = floor(clamp(.55+(soil-.36)*1.1+(fines-.41)*.34-.2*d+tracks*.085+(erode-.52)*.51,0.,1.)*8.)/8.;
	vec3 dust = mix(vec3(.33,.295,.248),vec3(.88,.79,.65),tone);
	dust *= .96+.04*sin(p.x*.014+p.y*.02);
	COLOR = vec4(dust,cover*.95);
}
