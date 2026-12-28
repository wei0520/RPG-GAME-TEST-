shader_type canvas_item;
uniform float spacing = 2.;
uniform float weather = 0.;
uniform float fracture = 0.;
varying vec2 rock;
varying vec4 dye;
void vertex() {
	rock = VERTEX;
	dye = COLOR;
}
void fragment() {
	// 以岩腳為基準，沿著各片岩層的貼圖方向取樣，鏡頭平移時保持同一格。
	vec2 offset = (floor(rock/spacing)+.5)*spacing-rock;
	vec2 dx = dFdx(UV)/dFdx(rock.x);
	vec2 dy = dFdy(UV)/dFdy(rock.y);
	vec2 center = UV + dx*offset.x + dy*offset.y;
	vec2 a = (dx+dy)*spacing*.23;
	vec2 b = (dx-dy)*spacing*.23;
	vec4 tile = (texture(TEXTURE,center+a)+texture(TEXTURE,center-a)
		+texture(TEXTURE,center+b)+texture(TEXTURE,center-b))*.25;
	vec2 src = center/TEXTURE_PIXEL_SIZE;
	vec2 chip = floor((rock+offset)/spacing);
	float speck = fract(52.982*fract(dot(chip,vec2(.06711,.00584))+weather));
	float light = dot(tile.rgb,vec3(.27,.59,.14));
	float layer = sin(src.x*.051+src.y*.021+weather*18.) + .54*sin(src.y*.12);
	// 向陽岩面乾燥，苔色集中於少數背光裂隙。部分岩腳只留碎石。
	float dry = smoothstep(175.,360.,src.y)*smoothstep(.22,.67,weather);
	float moss = smoothstep(.042,.105,tile.g-tile.b);
	tile.rgb = mix(tile.rgb,vec3(.97,.92,.89)*light,dry*moss);
	if (src.y>307. && weather>.36) {
		float blooms = smoothstep(318.,355.,src.y)*smoothstep(.46,.66,light);
		tile.rgb = mix(tile.rgb,vec3(.32,.30,.25),blooms);
	}
	// 在兩種岩面各選一片較大的石板。裂縫沿石理折轉，留下中斷的亮邊。
	bool high = src.x>768.;
	vec2 q = src - (high ? vec2(1147.,297.) : vec2(433.,255.));
	// 讓裂縫起點與折角各有偏移，輪廓外不補線。
	q.x += fracture*12.;
	if (weather>.18 && q.y>0. && q.y<66. && abs(q.x)<68.) {
		float shift = min(q.y,21.)*.56 - clamp(q.y-21.,0.,8.)*.84 + max(q.y-29.,0.)*.38;
		float seam = q.x+(q.y-26.)*fracture+clamp(q.y-38.,0.,12.)*fracture*.72+(weather>.65 ? -shift : shift)+speck*1.7;
		float w = 2.8 - q.y*.032 + .5*layer;
		if (q.y<32.+fracture*18. || q.y>39.+fracture*18.) {
			tile.rgb *= 1.-.42*(1.-smoothstep(w,w+1.,abs(seam)));
			tile.rgb += vec3(.085)*(1.-smoothstep(.3,1.6,abs(seam-w-1.)));
		}
	}
	light = dot(tile.rgb,vec3(.27,.59,.14));
	tile.rgb += (floor(light*12.+.5)/12.-light)*.87;
	float ledge = fract(52.982*fract(dot(floor(chip*.44),vec2(.06711,.00584))+weather));
	tile.a = smoothstep(.16,.77,tile.a+(.5-speck)*.28+(.5-ledge)*.32);
	COLOR = mix(COLOR,tile*dye,.93);
}
