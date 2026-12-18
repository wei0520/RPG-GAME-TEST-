shader_type canvas_item;
render_mode blend_mul;
uniform float breeze;
void fragment(){
	vec2 p = UV * vec2(20.67,34.1) - vec2(.12,.035)*breeze;
	float veil = sin(p.x+sin(p.y*1.5)) + .61*sin(2.03*p.x-p.y+.9*sin(p.y*2.1));
	float light = smoothstep(-.6,1.0,veil);
	COLOR = vec4(mix(vec3(.92,.93,.97),vec3(1.08,1.06,1.0),light),1.);
}
