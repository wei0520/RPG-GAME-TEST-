shader_type canvas_item;
uniform vec2 hero;
uniform float radius;
instance uniform float pixel_step = 2.15;
instance uniform float sun_patch = 0.;
instance uniform float depth = .95;
varying vec2 local;
varying vec4 dye;
void vertex() {
	local = VERTEX;
	dye = COLOR;
}
void fragment() {
	vec2 cell = (floor(local/pixel_step)+.5)*pixel_step;
	vec2 dx = dFdx(UV)/dFdx(local.x);
	vec2 dy = dFdy(UV)/dFdy(local.y);
	vec2 uv = UV + dx*(cell.x-local.x) + dy*(cell.y-local.y);
	// 遠樹採樣範圍較寬。近處保留葉梢、枝椏的銳邊。
	float r = mix(.42,.18,depth)*pixel_step;
	vec4 paint = (texture(TEXTURE,uv+r*dx)+texture(TEXTURE,uv-r*dx)
		+texture(TEXTURE,uv+r*dy)+texture(TEXTURE,uv-r*dy))*.25;
	float value = dot(paint.rgb,vec3(.28,.58,.14));
	float light = .5+.28*sin(cell.x*.038+cell.y*.029+sun_patch)
		+.22*cos(cell.x*.014-cell.y*.056+sun_patch);
	float leaf = smoothstep(.30,.66,value)*smoothstep(75.,155.,-cell.y);
	paint.rgb *= 1.+leaf*mix(-.32,.12,smoothstep(.21,.79,light));
	value = dot(paint.rgb,vec3(.28,.58,.14));
	paint.rgb += (floor(value*15.+.5)/15.-value)*.74;
	paint.rgb = mix(paint.rgb,vec3(.43,.46,.39),.09*(1.-depth));
	paint.a = smoothstep(.15,.80,paint.a);
	COLOR = mix(COLOR,paint*dye,.87);
	if (radius>0.) {
		COLOR.a *= mix(.20,1.,smoothstep(radius*.35,radius,distance(hero,local)));
	}
}
