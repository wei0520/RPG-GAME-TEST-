extends RefCounted

# 以 1280 × 720 原畫定位。每列為草帶兩端、草高與叢數。
const STRIPS := [
	[Vector2(389, 651), Vector2(649, 598), 56, 19],
	[Vector2(583, 662), Vector2(726, 640), 42, 11],
	[Vector2(792, 549), Vector2(890, 506), 39, 10],
	[Vector2(1015, 498), Vector2(1118, 477), 58, 13],
	[Vector2(1106, 492), Vector2(1278, 428), 72, 18],
	[Vector2(1070, 716), Vector2(1141, 707), 61, 9],
	[Vector2(1221, 696), Vector2(1280, 669), 45, 9],
]


static func build() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7341
	var surface := SurfaceTool.new()
	var count := 0
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for strip in STRIPS:
		for i in strip[3]:
			var at: Vector2 = strip[0].lerp(strip[1], rng.randf())
			at.y += rng.randf_range(-8, 8)
			var delay := floorf(at.x * .12 + rng.randf_range(-5, 5))
			for j in rng.randi_range(3, 6):
				var root := at + Vector2(rng.randf_range(-9, 9), rng.randf_range(-5, 5))
				var height := floorf(strip[2] * rng.randf_range(.44, 1.16))
				var lean := rng.randf_range(.14, .86)
				var phase := rng.randf_range(.01, .99)
				var tint := Color("514c2c").lerp(Color("f5d284"), rng.randf())
				var width := rng.randf_range(.8, 2.1)
				for k in 7:
					var u := k / 6.0
					var center := root + Vector2(height * u * (lean + .26 * u), -height * u)
					var paint := tint.lerp(Color("ffe5a6"), .35 * u)
					paint.a = (.33 + .35 * phase) * smoothstep(0, .35, u)
					for side in [-1, 1]:
						surface.set_color(paint)
						surface.set_uv(Vector2(height + u * .5, delay + phase))
						surface.add_vertex(Vector3(center.x + side * width * .5 * (1.0 - u), center.y, 0))
					count += 2
					if k > 0:
						var p := count - 4
						for index in [0, 1, 2, 1, 3, 2]:
							surface.add_index(p + index)
	return surface.commit()
