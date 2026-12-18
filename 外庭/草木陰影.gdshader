shader_type canvas_item;
varying vec2 spot;
void vertex(){
	spot = VERTEX / vec2(370.,86.);
}
void fragment(){
	float d = length(spot - vec2(.05,-.27));
	COLOR.a *= 1.-smoothstep(.45,1.,d);
}
