shader_type canvas_item;
uniform vec2 hero;
uniform float radius;
varying vec2 local;
void vertex() {
	local = VERTEX;
}
void fragment() {
	if(radius > 0.0) {
		float d = distance(hero,local);
		COLOR.a *= mix(.20,1.,smoothstep(radius*.35,radius,d));
	}
}
