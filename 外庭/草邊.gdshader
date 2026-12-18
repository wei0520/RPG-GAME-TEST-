shader_type canvas_item;
// 整片素材的左、上、右、下柔化寬度，零代表與隔壁素材直接接合。
uniform vec2 span;
uniform vec4 widths;
varying vec2 point;
void vertex(){
	point = VERTEX;
}
void fragment(){
	vec4 edge = vec4(point,span-point);
	float grain = 0.93 + .18*sin(point.x*.81+sin(point.y*.5)) + .13*cos(point.y*.76);
	vec4 w = mix(vec4(1.),smoothstep(vec4(0.),max(widths,vec4(.001)),edge*grain),step(vec4(.1),widths));
	COLOR.a *= w.x*w.y*w.z*w.w;
}
