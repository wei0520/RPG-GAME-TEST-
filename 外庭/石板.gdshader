shader_type canvas_item;
// 道路邊緣依圖集座標淡入相鄰的地表，鋪在任何一格都維持石頭的位置。
void fragment(){
	vec2 ink_grid = 2. * TEXTURE_PIXEL_SIZE;
	#include "res://外庭/建築筆觸.gdshaderinc"
	vec2 px = UV / TEXTURE_PIXEL_SIZE;
	float axis = mix(835.,787.,smoothstep(437.,755.,px.y));
	float dist = abs(px.x-axis) + sin(px.y*.33)*2.4 + (COLOR.g-.45)*14.;
	float opacity = (1.-smoothstep(50.,75.,dist)) * smoothstep(384.,406.,px.y);
	opacity *= 1.-smoothstep(804.,831.,px.y);
	COLOR.a *= floor(opacity * 5. + .5) * .2;
}
