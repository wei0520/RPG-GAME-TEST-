shader_type canvas_item;

// 保留樹冠左右翻轉的差異，影子一律由樹根往右上方延伸。
void vertex() {
	if (MODEL_MATRIX[0].x < 0.) {
		VERTEX.x -= 2.*(12.-VERTEX.y)*301./226.;
	}
}
