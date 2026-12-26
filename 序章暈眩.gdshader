shader_type canvas_item;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
uniform float strength;
uniform float sway;
void fragment() {
	vec2 p = SCREEN_UV - vec2(.5);
	float edge = smoothstep(.045,.57,length(p));
	float roll = sway * .0022;
	vec2 uv = vec2(.5) + (p + vec2(-p.y, p.x)*roll) * (1.-.052*strength)
		+ SCREEN_PIXEL_SIZE * vec2(sway, .4*sway) * (.25+.75*edge);
	vec2 shift = SCREEN_PIXEL_SIZE * vec2(11.,3.) * strength * (.32 + edge);
	vec3 base = texture(scene,uv).rgb;
	vec3 ghost = texture(scene,uv+shift).rgb;
	vec3 ink = mix(base,ghost,strength*(.19+.24*edge));
	COLOR = vec4(ink * (1.-strength*(.22+.73*edge)),1.);
}