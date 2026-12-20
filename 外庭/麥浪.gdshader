shader_type canvas_item;

void vertex() {
	// UV.y 是離地高度權重，莖根不滑動。
	float x = VERTEX.x + UV.x;
	float wind = sin(TIME*1.67-x*.012) + .57*sin(TIME*2.43-x*.023+VERTEX.y*.028);
	VERTEX.x += (1.4+wind*2.7)*UV.y*UV.y;
}
