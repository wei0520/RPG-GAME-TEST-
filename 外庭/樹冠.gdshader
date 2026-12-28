shader_type canvas_item;
uniform float masonry_pitch = 0.;
uniform vec2 hero;
uniform float radius;
varying vec2 local;
void vertex() {
	local = VERTEX;
}
void fragment() {
	// 井畔的新圖直接保留原色，農舍和雜貨店每兩格採一次舊圖。
	if (masonry_pitch > 0. && COLOR.a > .9) {
		vec2 ink_grid = TEXTURE_PIXEL_SIZE * masonry_pitch * 2.;
		COLOR.rgb /= .91;
		#include "res://外庭/建築筆觸.gdshaderinc"
		COLOR.rgb *= .945;
	}
	if(radius > 0.0) {
		float d = distance(hero,local);
		COLOR.a *= mix(.20,1.,smoothstep(radius*.35,radius,d));
	}
}
