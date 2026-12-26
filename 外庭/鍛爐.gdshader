shader_type canvas_item;
const float masonry_pitch = 4.;

uniform float strike = 0.;
uniform vec2 hero;
uniform float radius;
uniform vec2 coals;
varying vec2 local;
varying float foreground;

void vertex() {
	local = VERTEX;
	// 外觀是整張矩形，另層的砧座只使用爐前的裁切區。
	foreground = float(VERTEX.x > 80. && VERTEX.x < 180.);
}

void fragment() {
	#include "res://外庭/建築筆觸.gdshaderinc"
	// 原圖含舊砧面，移動前景後用同一排爐磚補回背牆。
	if (foreground < .5 && local.x >= 88. && local.x <= 166. && local.y >= -62. && local.y < -14.) {
		float brick_x = 168. + mod(floor((local.x-88.)*.5)*2.,34.);
		vec2 at = vec2(brick_x,local.y);
		COLOR.rgb = texture(TEXTURE,(at+vec2(302.4,361.2))/vec2(645.12,430.08)).rgb * .86;
	}
	// 只照亮火床及周圍磚石，木架、鐵砧和整棟建築不隨火光閃爍。
	vec2 p = floor(local - coals);
	float heat = sin(TIME*4.3) * .14 + sin(TIME*7.8 + p.x*.11)*.16
		+ sin(TIME*13.2 + p.x*.31 + p.y*.23) * .075;
	float hearth = 1. - smoothstep(.12,1., length(p / vec2(39.,23.)));
	float brick = 1. - smoothstep(.15,1., length((p + vec2(0.,13.)) / vec2(68.,56.)));
	COLOR.rgb += vec3(1.,.49,.13) * (heat+.09) * (hearth*.68 + brick*.28);
	// 砧座埋入木墩，砧面只在工件接觸區反光。
	if (foreground > .5 && local.x>90. && local.x<161. && local.y> -65. && local.y< -21.) {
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
		COLOR.a *= mix(.20,1.,smoothstep(radius*.35,radius,distance(hero,local+vec2(0.,22.*foreground))));
	}
}
