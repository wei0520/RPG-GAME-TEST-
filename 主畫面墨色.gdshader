shader_type canvas_item;

void fragment() {
	vec4 ink = texture(TEXTURE, UV);
	float grey = dot(ink.rgb, vec3(0.213, 0.715, 0.072));
	vec3 soft_ink = mix(vec3(grey), ink.rgb, 0.76);
	soft_ink = (clamp(soft_ink * 1.23, 0.0, 1.0) - 0.5) * 0.82 + 0.5;
	COLOR = vec4(soft_ink, ink.a);
}
