shader_type canvas_item;
render_mode unshaded;
uniform float elapsed;

void vertex() {
	// 每株共用同一陣風和相位，根部位移為零。
	float h = fract(UV.x) * 2.0;
	float phase = fract(UV.y) * TAU;
	float delay = floor(UV.y) * .02;
	float strength = floor(UV.x) * .18;
	float t = elapsed - delay;
	float gust = smoothstep(.02, .94, .62 * sin(t * .93) + .38 * sin(t * 1.73 + 1.2));
	float spring = sin(elapsed * (2.4 + .10 * phase) + phase) * (.12 + gust * .12);
	float bend = strength * (gust + spring - .15) * h * h;
	VERTEX += vec2(bend, bend * .46);
}
