shader_type canvas_item;
render_mode unshaded;

uniform sampler2D paper_texture : filter_linear, repeat_disable;
uniform sampler2D wood_texture : filter_linear_mipmap, repeat_enable;
uniform vec2 room_size;
uniform vec2 window_sill;
uniform vec4 bed_bounds;

varying vec2 paper_position;

void vertex() {
	paper_position = VERTEX;
}

float paper_tone(vec2 uv) {
	return dot(texture(paper_texture, uv).rgb, vec3(.299, .587, .114));
}

void fragment() {
	vec2 p = paper_position;
	vec2 texture_size = vec2(textureSize(paper_texture, 0));
	vec2 uv = (p + (texture_size - room_size) * .5) / texture_size;
	float fibers = paper_tone(uv) - paper_tone(uv + vec2(5.0, 3.0) / texture_size);
	float grain = clamp(fibers * .23, -.010, .010);

	// 木紋按房間座標平鋪，床面與牆面不受地板投影影響。
	vec2 bed_edge = abs(p - bed_bounds.xy - .5 * bed_bounds.zw) - .5 * bed_bounds.zw;
	float bed_distance = max(bed_edge.x, bed_edge.y);
	float depth = p.y - window_sill.y;
	float boards = smoothstep(0.0, 2.0, depth) * smoothstep(0.0, 2.0, bed_distance);
	vec2 floor_uv = vec2(p.x / 415.0, depth / 271.0);
	float wood = dot(texture(wood_texture, floor_uv).rgb, vec3(.30, .59, .11)) - .385;

	// 窗格的影子沿地板向左延伸，離窗越遠邊界越柔。
	float across = p.x - window_sill.x + depth * .68;
	float width = 38.0 + max(depth, 0.0) * .14;
	float spread = 4.0 + max(depth, 0.0) * .05;
	float beam = 1.0 - smoothstep(width - spread, width + spread, abs(across));
	float panes = smoothstep(1.0, spread, abs(across)) * smoothstep(1.5, spread, abs(depth - 110.0));
	float patch = smoothstep(40.0, 54.0, depth) * (1.0 - smoothstep(165.0, 192.0, depth));
	float sun = beam * patch * mix(.19, 1.0, panes) * boards;
	vec2 halo_offset = (p - window_sill + vec2(0., 53.)) / vec2(106.0, 74.0);
	float halo = exp(-dot(halo_offset, halo_offset));
	float spill = exp(-abs(across) * .013 - abs(depth) * .005) * boards;
	float tone = wood * (.36 + .43 * sun + .14 * spill) * boards + grain;
	float lift = max(tone, 0.0) + .12 * sun + .058 * halo + .06 * spill;

	vec2 edge = abs(p / room_size * 2.0 - 1.0);
	float corners = .50 * smoothstep(.59, 1.0, edge.x) + .48 * smoothstep(.62, 1.0, edge.y);
	float contact = .57 * (1.0 - smoothstep(0.0, 16.0, bed_distance)) * boards;
	float shadow = clamp(corners + contact + max(-tone, 0.0) * 7.0, 0.0, .92);
	float alpha = shadow + lift * (1.0 - shadow);
	COLOR = vec4(vec3(lift * (1.0 - shadow) / max(alpha, .0001)), alpha * COLOR.a);
}
