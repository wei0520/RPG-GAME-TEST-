shader_type canvas_item;
render_mode blend_mul;
uniform float breeze;
varying vec2 cloud;
void vertex(){
	// 全村共用世界座標，雲影平移不受攝影機或區塊顯隱影響。
	cloud = VERTEX * vec2(.0088,.0093) - vec2(.065,.018)*breeze;
}
void fragment(){
	float veil = sin(cloud.x + .8*sin(cloud.y*1.5))
		+ .57*sin(1.87*cloud.x - cloud.y + .76*sin(cloud.y*2.1));
	float light = smoothstep(-1.18,1.18,veil);
	COLOR = vec4(mix(vec3(.945,.953,.978),vec3(1.053,1.039,1.007),light),1.);
}
