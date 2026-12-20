shader_type canvas_item;
instance uniform vec2 plot_size = vec2(500.,240.);
instance uniform vec2 plot_origin = vec2(0.);

void fragment() {
	// 取樣固定在畦面上，避免鏡頭移動或縮放時泥土在作物下滑動。
	vec2 local = UV * plot_size;
	vec2 p = floor((local + plot_origin)*.68)*1.47;
	float earth = texture(TEXTURE,p/212.).g;
	float chips = texture(TEXTURE,p.yx/87.).r;
	float clods = texture(TEXTURE,(p+165.)/435.).r;
	vec2 edge = min(local,plot_size-local);
	vec2 irregular = edge + vec2(5.*sin(p.y*.065),4.*sin(p.x*.077)) + 32.*(clods-.48);
	// 四角讓草地侵入一點，長邊保留起伏的土埂。
	float corner = length(max(vec2(36.)-irregular,vec2(0.)));
	float rim = min(min(irregular.x,irregular.y),36.-corner) + (earth+chips-.83)*45.;
	float furrow = sin((local.y-30.)*.131 + .41*sin(p.x*.039)+clods);
	float tone = floor(12.*clamp(earth*.79+chips*.47+(clods-.46)*.5+furrow*.062,0.,1.))/12.;
	vec3 dirt = mix(vec3(.158,.139,.114),vec3(.56,.455,.336),tone);
	vec3 bank = mix(vec3(.34,.313,.22),vec3(.63,.541,.36),tone);
	dirt = mix(bank,dirt,smoothstep(8.,27.,rim));
	float alpha = smoothstep(4.,19.,rim)*smoothstep(.0,13.,min(edge.x,edge.y));
	COLOR = vec4(dirt,alpha);
}
