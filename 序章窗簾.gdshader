shader_type canvas_item;
render_mode unshaded;

uniform float side = 1.0;

void vertex() {
	// 簾頂與束帶保持固定，鬆開的下襬晚半拍才跟上風。
	float y = VERTEX.y;
	float folds = smoothstep(3.0, 23.0, y) * (1.0 - smoothstep(23.0, 43.0, y));
	float hem = smoothstep(51.0, 79.0, y);
	float t = TIME + side * .13;
	float breeze = .59 * sin(t * .71 + 1.3) + .41 * sin(t * .43 - .8);
	float gust = .16 + .84 * smoothstep(.06, .86, breeze);
	float lag = y * .034 + VERTEX.x * .013;
	float sway = .9 + 1.08 * sin(t * 1.76 - lag) + .51 * sin(t * 2.83 - lag * .82);
	// 兩側布料的繪製座標互為鏡像，風向仍然一致。
	VERTEX.x += side * (.32 * folds + hem) * gust * sway;
	VERTEX.y -= hem * gust * (.23 + .15 * sin(t * 1.76 - lag));
}
