shader_type canvas_item;

uniform float strike = 0.;
uniform vec2 hero;
uniform float radius;
uniform vec2 coals;
varying vec2 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	// 石屋與砧台共用爐心、擊打和遮擋座標，以原圖像素為單位分級上光。
	vec2 at = floor(local);
	vec2 p = at - coals;
	vec3 warm = vec3(1., .46, .13);
	float pulse = floor(1.5 + .8*sin(TIME*4.3) + .49*sin(TIME*7.8));
	float furnace = length((p + vec2(0., 4.)) / vec2(71., 56.));
	float pool = floor(4. * clamp(1. - furnace, 0., 1.)) * .25;
	float flame = 1. - step(1., length(p / vec2(38., 24.)));
	COLOR.rgb += warm * (pool * (.105 + pulse*.044) + flame * (pulse-.9)*.042);

	vec2 window = abs(at - vec2(-179., -81.));
	float pane = 1. - step(1., length(window/vec2(54., 36.)));
	COLOR.rgb += vec3(.054, .026, .008) * pane;
	vec2 touch = at - vec2(131., -38.);
	float light = 1. - smoothstep(.12, 1., length(touch / vec2(16., 5.)));
	COLOR.rgb += warm * light * (.095 + strike * .65);

	if (radius > 0.) {
		COLOR.a *= mix(.20, 1., smoothstep(radius*.35, radius, distance(hero, local)));
	}
}
