shader_type canvas_item;
uniform float breeze;
void vertex(){
	float wind = sin(breeze * 1.65 - VERTEX.x * .014 + VERTEX.y * .025);
	float gust = .55 + .45 * sin(breeze*.67 - VERTEX.x*.009);
	VERTEX.x += UV.y * (1.2 + gust * (2.7 * wind + .9 * sin(3.3*breeze + VERTEX.y*.12)));
}
