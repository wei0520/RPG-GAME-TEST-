shader_type canvas_item;
render_mode unshaded;

void vertex() {
	// UV.x 標記輪廓與枝線，從實例讀取每棵樹的邊緣亮度。
	COLOR.rgb = mix(COLOR.rgb, vec3(INSTANCE_CUSTOM.x), UV.x);
}
