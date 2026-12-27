shader_type canvas_item;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
uniform float strength;
uniform float sway;
uniform float drift;

void fragment() {
	vec2 p = SCREEN_UV - vec2(.5);
	float edge = smoothstep(.055, .56, length(p * vec2(1.12,1.)));
	// 視野先傾斜，再向另一側回穩。以畫面高度控制位移，避免超寬螢幕放大搖晃。
	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 v = p * vec2(aspect,1.);
	float roll = .024*sway;
	vec2 uv = vec2(.5) + ((v + vec2(-v.y,v.x)*roll)*(1.-.068*strength)
		+ vec2(.010*sway,.008*drift)) / vec2(aspect,1.);
	// 中心保留清晰輪廓，外圍往視野中心失焦。重影隨頭部晃動稍晚回位。
	vec2 blur = p * strength * (.002 + .022*edge);
	vec2 offset = vec2(.018*drift/aspect, .005*sway) * (.44 + edge);
	vec3 base = texture(scene,uv).rgb;
	vec3 fringe = (texture(scene,uv-blur).rgb + texture(scene,uv+blur).rgb)*.5;
	vec3 ink = mix(base,fringe,.64*edge*strength);
	ink = mix(ink,texture(scene,uv+offset).rgb,strength*(.22+.14*edge));
	ink = mix(ink,vec3(dot(ink,vec3(.213,.715,.072))),strength*.36);
	COLOR = vec4(ink * (1.-strength*(.13+.83*edge)),1.);
}
