shader_type canvas_item;
instance uniform float cut_seed = 0.;
varying vec2 leaf;
void vertex() {
	leaf = VERTEX;
}
void fragment() {
	// 只在半透明的葉片輪廓斷開幾處，保留整叢的主明暗。
	vec2 group = floor(leaf/11.);
	float chip = fract(52.982*fract(dot(group,vec2(.06711,.00584))+cut_seed));
	float rim = 1.-smoothstep(.08,.96,COLOR.a);
	COLOR.a *= 1.-smoothstep(.64,.93,chip)*rim;
	COLOR.rgb *= .97+.055*chip;
}
