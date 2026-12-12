shader_type canvas_item;
render_mode unshaded;

uniform vec2 room_size;
uniform vec2 window_sill;

varying vec2 paper_position;

void vertex() {
	paper_position = VERTEX;
}

float paper_hash(vec2 cell) {
	vec3 bits = fract(cell.xyx * vec3(.1031, .0973, .1099));
	bits += dot(bits, bits.yzx + 33.33);
	return fract((bits.x + bits.y) * bits.z);
}

float paper_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 blend = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	float ab = mix(paper_hash(cell), paper_hash(cell + vec2(1.0, 0.0)), blend.x);
	float cd = mix(paper_hash(cell + vec2(0.0, 1.0)), paper_hash(cell + vec2(1.0, 1.0)), blend.x);
	return mix(ab, cd, blend.y);
}

void fragment() {
	vec2 p = paper_position;
	float tooth = paper_hash(floor(p * 1.31));
	float fiber = paper_noise(p * vec2(.080, .63) + vec2(5.0, 17.0));
	float wash = paper_noise(p * vec2(.033, .046) + vec2(12.0, 29.0));
	float grain = .016 * (tooth - .5) + .018 * (fiber - .5) + .009 * (wash - .5);

	// The two panes spread on the floor, with a soft shadow from the center bar.
	float depth = p.y - window_sill.y;
	float distance_on_floor = max(0.0, depth);
	float across = p.x - window_sill.x - distance_on_floor * .40 + (wash - .5) * 10.0;
	float width = 37.0 + distance_on_floor * .20;
	float spill = 1.0 - smoothstep(width * .50, width, abs(across));
	float mullion = mix(.60, 1.0, smoothstep(1.3, 6.5 + distance_on_floor * .028, abs(across)));
	spill *= smoothstep(0.0, 11.0, depth) * (1.0 - smoothstep(14.0, 139.0, distance_on_floor));
	spill *= mullion * mix(.68, 1.12, wash);

	vec2 edge = abs(p / room_size * 2.0 - 1.0);
	float side = smoothstep(.55, 1.0, edge.x);
	float end = smoothstep(.42, 1.0, edge.y);
	float shadow = .10 * side + .10 * end + .16 * side * end;
	float floor_wash = (1.0 - smoothstep(.28, 1.0, length((p - vec2(160.0, 284.0)) / vec2(77.0, 24.0))))
		* smoothstep(.21, .70, wash);
	float lift = max(grain, 0.0) + .086 * spill + .008 * floor_wash;
	shadow += max(-grain, 0.0) * 2.8;
	float alpha = shadow + lift * (1.0 - shadow);
	COLOR = vec4(vec3(.74 * lift / max(alpha, .0001)), alpha * COLOR.a);
}
