shader_type canvas_item;

uniform vec2 hero;
uniform float radius;
uniform vec2 coals;
varying vec2 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	// 只照亮火床及周圍磚石，木架、鐵砧和整棟建築不隨火光閃爍。
	vec2 p = floor(local - coals);
	float heat = sin(TIME*4.3) * .14 + sin(TIME*7.8 + p.x*.11)*.16
		+ sin(TIME*13.2 + p.x*.31 + p.y*.23) * .075;
	float hearth = 1. - smoothstep(.12,1., length(p / vec2(39.,23.)));
	float brick = 1. - smoothstep(.15,1., length((p + vec2(0.,13.)) / vec2(68.,56.)));
	COLOR.rgb += vec3(1.,.49,.13) * (heat+.09) * (hearth*.68 + brick*.28);
	if (radius > 0.) {
		COLOR.a *= mix(.20,1.,smoothstep(radius*.35,radius,distance(hero,local)));
	}
}
