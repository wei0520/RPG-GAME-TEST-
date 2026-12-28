shader_type canvas_item;

uniform bool clearing = false;
instance uniform vec2 start_at;
instance uniform vec2 end_at;
varying vec2 ground;

void vertex() {
	ground = VERTEX;
}

void fragment() {
	// 路徑與工棚空地共用同一張夯土圖，交叉處的土色連續。
	vec2 p = floor(ground);
	vec2 tile = mod(p, vec2(textureSize(TEXTURE, 0)));
	vec4 soil = texelFetch(TEXTURE, ivec2(tile), 0);
	// 路緣、輪痕和底土共用同一格的中心，避免斜邊落在半格上。
	vec2 shift = p + .5 - ground;
	vec2 mark = UV + dFdx(UV) * (shift.x / dFdx(ground.x))
		+ dFdy(UV) * (shift.y / dFdy(ground.y));
	float side = clearing ? length(mark*2. - 1.) : abs(mark.y*2. - 1.);
	// 透明通道存路肩的凹凸，土塊只取實色。輪轍在路口斷開。
	float bank = soil.a - .5;
	float bend = sin(p.x*.027 + p.y*.019) + cos(p.x*.012 - p.y*.038);
	float edge = clearing ? .81 + bank*.24 + bend*.025 : .72 + bank*.49 + bend*.053;
	float lip = clamp(edge, .52, .98) - side;
	vec3 dust = soil.rgb;
	if (lip < 0.) discard;
	if (lip < .037) dust = vec3(.503,.446,.33);
	else if (lip < .105) dust = mix(dust, vec3(.49,.422,.326), .72);
	else if (lip < .185) dust = mix(dust, vec3(.57,.49,.36), .42);
	// 空地和端點接入既有路面時，省掉橫穿路口的深色邊線。
	float meeting = min(distance(p, start_at), distance(p, end_at));
	float border = clearing ? .12 : smoothstep(90., 158., meeting);
	dust = mix(soil.rgb, dust, floor(border * 5. + .5) * .2);
	// 提水濺濕的地面、踩實的爐前與農舍門口。按整格分階，不讓輪印穿過工作區。
	float well = distance(p,vec2(810.,2820.));
	float forge = distance(p,vec2(558.,4630.));
	float farm = distance(p,vec2(-1490.,1360.));
	float traffic = min(well,min(forge,farm)) + bank*36. + bend*6.;
	float worn = floor(4.*(1.-smoothstep(85.,229.,traffic))) * .25;
	dust = mix(dust, vec3(.62,.51,.398), worn*.42);
	if (well+bank*50.+bend*10. < 167.) dust *= vec3(.88,.9,.94);
	if (forge+bank*42.+bend*8. < 145.) dust *= vec3(.93,.91,.89);
	if (!clearing) {
		// 兩側共享同一條車軸曲線。以世界座標控制泥濘長短，輪痕各自斷開。
		float curve = sin(p.x*.014 + p.y*.009)*.028 + bend*.017;
		float signed_side = mark.y*2. - 1. + curve;
		float wheel = abs(signed_side) - .29 + bank*.029;
		float field = sin(p.x*.021 + p.y*.026) + .73*cos(p.x*.038 - p.y*.013);
		float wet = field + .31*sin(p.x*.077 + p.y*.043 + sign(signed_side)*1.6);
		float groove = 1. - smoothstep(.018, .041, abs(wheel));
		float raised = 1. - smoothstep(.009, .022, abs(wheel - .049));
		float trace = smoothstep(.14, 1.18, wet + bank*.32);
		float cut = floor((raised*.46 - groove) * trace * (1.-worn) * border * 4. + .5) * .25;
		dust += vec3(.067,.057,.046) * cut;
	}
	COLOR = vec4(dust, 1.);
}
