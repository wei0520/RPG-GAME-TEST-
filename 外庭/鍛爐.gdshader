shader_type canvas_item;
const float masonry_pitch = 4.;

uniform float strike = 0.;
uniform vec2 hero;
uniform float radius;
uniform vec2 coals;
varying vec2 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	#include "res://外庭/建築筆觸.gdshaderinc"
	// 只照亮火床及周圍磚石，木架、鐵砧和整棟建築不隨火光閃爍。
	vec2 p = floor(local - coals);
	float heat = sin(TIME*4.3) * .14 + sin(TIME*7.8 + p.x*.11)*.16
		+ sin(TIME*13.2 + p.x*.31 + p.y*.23) * .075;
	float hearth = 1. - smoothstep(.12,1., length(p / vec2(39.,23.)));
	float brick = 1. - smoothstep(.15,1., length((p + vec2(0.,13.)) / vec2(68.,56.)));
	COLOR.rgb += vec3(1.,.49,.13) * (heat+.09) * (hearth*.68 + brick*.28);
	// 砧座埋入木墩，砧面只在工件接觸區反光。
	if (local.x>90. && local.x<161. && local.y> -65. && local.y< -21.) {
		vec2 q = floor(local);
		float foot = length((q-vec2(127.,-27.))/vec2(23.,3.8));
		COLOR.rgb *= 1.-vec3(.36,.45,.52)*(1.-smoothstep(.48,1.,foot));
		vec2 touch = q-vec2(131.,-60.);
		float contact = 1.-smoothstep(.67,1.,length(touch/vec2(11.,2.4)));
		COLOR.rgb *= 1.-contact*.41;
		float light = 1.-smoothstep(.12,1.,length(touch/vec2(15.,5.)));
		COLOR.rgb += vec3(1.,.43,.09)*light*(.12+strike*.65);
	}
	if (radius > 0.) {
		COLOR.a *= mix(.20,1.,smoothstep(radius*.35,radius,distance(hero,local)));
	}
}
