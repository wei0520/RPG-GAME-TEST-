shader_type canvas_item;
varying vec2 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	// 河床固定在地圖上。流紋以河道中心為基準，沿彎道向南。
	vec2 p = floor(local * .5)*2. + 1.;
	float stones = texture(TEXTURE,p/346.).g;
	float coarse = texture(TEXTURE,p/976.).r;
	float side = abs(UV.x*2.-1.) + .13*(coarse-.4) + .09*(stones-.4);
	float shore = smoothstep(.58,.77,side);
	float shallows = smoothstep(.18,.69,side+.22*(coarse-.41));
	vec3 bottom = mix(vec3(.20,.24,.217),vec3(.78,.72,.59),clamp(1.47*stones-.12,0.,1.));
	float x = floor(UV.x*185.)/185.;
	vec2 channel = vec2(floor(x*82.)*4.,p.y);
	float ripple = texture(TEXTURE,(channel-vec2(0.,TIME*24.))/vec2(465.,142.)).g;
	float ripple2 = texture(TEXTURE,(channel-vec2(6.,TIME*39.))/vec2(721.,268.)).r;
	float gleam = ripple*.64 + ripple2*.36;
	float tone = floor((gleam*.45 + coarse*.4 + stones*.15)*9.)/9.;
	vec3 water = mix(vec3(.093,.157,.172),vec3(.46,.53,.52),tone);
	water = mix(water,bottom*vec3(.85,.96,.94),.08 + shallows*.55);
	water += vec3(.38,.415,.386)*smoothstep(.535,.68,gleam+.054*coarse);
	water += vec3(.24,.25,.235)*(1.-smoothstep(0.,.026,abs(side-.676)))*smoothstep(.39,.52,ripple);
	// 臨岸的碎浪斷續出現；不扭曲石灘輪廓。
	float foam = smoothstep(.33,.58,side)*(1.-smoothstep(.60,.73,side));
	water += vec3(.32,.34,.33)*foam*smoothstep(.37,.62,gleam + .08*stones);
	vec3 rgb = mix(water,bottom,shore);
	rgb *= .87 + .11*sin(.015*p.y+x*1.7) + .06*cos(.029*p.x-.019*p.y);
	// 水面成片留色，淺灘只留短亮筆。
	float light = dot(rgb, vec3(.28,.58,.14));
	rgb += (floor(light * 18. + .5) / 18. - light) * .75;
	COLOR = vec4(rgb, floor((1.-smoothstep(.79,.996,side))*6.+.5)/6.);
}
