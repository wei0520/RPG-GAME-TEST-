shader_type canvas_item;

uniform vec2 village_origin = vec2(0.);
varying vec2 yard;

void vertex() {
	// 圖塊跨越 TileMap 的繪製分區，定位在同一張村莊格線上。
	vec2 origin = (MODEL_MATRIX[3].xy - village_origin) / MODEL_MATRIX[0].x;
	yard = VERTEX + round(origin);
}

void fragment() {
	vec2 p = floor(yard);
	vec2 tile = mod(p, vec2(textureSize(TEXTURE, 0)));
	vec3 grass = texelFetch(TEXTURE, ivec2(tile), 0).rgb;
	// 大面積日照和低地冷影只改一階，草葉保留原色塊。
	float field = sin(p.x*.007 - p.y*.004) + cos(p.y*.013 + p.x*.004);
	field += (grass.r - .411) * 6.;
	if (field < -1.26) grass -= vec3(.024, .018, .006);
	if (field > 1.46) grass += vec3(.024, .018, .006);
	COLOR = vec4(grass, 1.);
}
