shader_type canvas_item;

// 對稱四角指定接地範圍。只畫一層平塗色，邊緣依長短不同的草缺退幾格。
varying vec2 ground;
varying vec2 radius;
void vertex() {
	ground = VERTEX;
	radius = abs(VERTEX);
}

void fragment() {
	vec2 p = floor(ground) + .5;
	vec2 q = p / radius;
	float shoulder = abs(q.x + q.y * .105);
	float slope = max(0., shoulder - .56);
	float reach = .72 - slope * 1.22;
	// 同一排共享一組缺口，避開重複的散點。
	float side = p.y < 0. ? 4. : 0.;
	float notch = mod(floor((p.x + side) / 7.) * 3. + floor(p.x / 17.), 5.);
	float tip = mod(floor((p.x + side) / 3.), 3.);
	float gap = (notch - 2.) * .87 + (tip - 1.) * .85;
	float limit = .93 * radius.x - mod(floor(p.y / 3.), 4.);
	float edge = min(reach * radius.y + gap - abs(p.y), limit - shoulder * radius.x);
	COLOR.a *= step(0.,edge);
}
