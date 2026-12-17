shader_type canvas_item;

uniform vec2 origin_px;
uniform float blink_offset_px;
uniform bool sway;
uniform bool scene_actor = false;

// 只替換衣料色階，避開紅髮、皮膚、鈕扣與裙子。
vec3 linen(vec3 rgb) {
	ivec3 c = ivec3(round(rgb * 255.0));
	int key = (c.r << 16) | (c.g << 8) | c.b;
	float level = -1.0;
	switch (key) {
		case 0xf5d6af: case 0xecd8b4: level = 215.0; break;
		case 0xe5c7a2: case 0xd2bba0: level = 192.0; break;
		case 0xd7b797: level = 174.0; break;
		case 0xcfab8a: case 0xb79d85: level = 159.0; break;
		case 0xc09b7d: level = 143.0; break;
		case 0xac886f: case 0x997963: level = 125.0; break;
		case 0x9c705c: case 0x835d4c: level = 106.0; break;
		case 0x885a4b: case 0x735449: level = 84.0; break;
		case 0x70433c: case 0x60413c: level = 64.0; break;
		case 0x593236: case 0x50373a: level = 46.0; break;
	}
	return level < 0.0 ? rgb : vec3(level, level + 1.0, level + 2.0) / 255.0;
}
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 p = floor(UV / TEXTURE_PIXEL_SIZE) - origin_px;
	vec2 offset_px = vec2(0.0, blink_offset_px);
	// 僅抬動左側髮尾，靠近肩膀處逐步收窄，留下固定的髮根。
	if (sway && p.y >= 114.0 && p.x < min(23.0, (143.0 - p.y) * 2.0)) {
		offset_px.x = 1.0;
	}
	vec4 ink = texture(TEXTURE, UV + offset_px * TEXTURE_PIXEL_SIZE);
	if (scene_actor ? (p.y >= 20.0 && p.y < 36.0) : p.y >= 123.0) {
		ink.rgb = linen(ink.rgb);
	}
	COLOR = ink * tint;
}
