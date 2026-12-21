shader_type canvas_item;

instance uniform float slant = 0.;
varying vec2 ground;
// 保留樹冠左右翻轉的差異，影子一律由樹根往右上方延伸。
void vertex() {
	if (MODEL_MATRIX[0].x < 0.) {
		VERTEX.x -= 2.*(12.-VERTEX.y)*301./226.;
	}
	VERTEX.x += slant*(12.-VERTEX.y);
	ground = VERTEX;
}
void fragment() {
	float reach = smoothstep(0.,222.,12.-ground.y);
	vec2 chip = floor(ground/3.);
	float gap = fract(52.982*fract(dot(chip,vec2(.06711,.00584))));
	float opening = smoothstep(.14,.6,reach)*smoothstep(.69,.94,gap);
	COLOR.a *= mix(1.58,.39,reach)*(1.-opening*.85);
}
