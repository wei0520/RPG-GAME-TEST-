extends RefCounted

# 每組依序為「近側上臂、前臂、遠側上臂、前臂」的方向，接著是前傾與低頭角度、動作秒數。
# 使用肩和肘的角度插值，轉換時保持臂長。空字串表示沒有在說話。
const POSES := {
	"": [Vector4(101, 84, 79, 92), Vector2(0, 0), .26],
	"驚慌": [Vector4(18, -12, 80, 92), Vector2(6, -4), .15],
	"開心": [Vector4(119, 108, 96, 132), Vector2(5, -6), .28],
	"生氣": [Vector4(76, -18, 93, 191), Vector2(-2, 8), .30],
	"安撫": [Vector4(93, -38, 73, 88), Vector2(2, -2), .26],
	"擔憂": [Vector4(72, -6, 89, 100), Vector2(1, 10), .32],
	"平常": [Vector4(101, 84, 79, 92), Vector2(0, 1), .32],
}

var expression := ""
var arms: Vector4 = POSES[""][0]
var posture: Vector2 = POSES[""][1]
var _motion: Tween


func change(mood: String, actor: Node2D) -> void:
	if not POSES.has(mood):
		mood = ""
	if mood == expression:
		return
	# 連按快進時從當下的角度接續，不補播前一句的動作。
	if _motion and _motion.is_valid():
		_motion.kill()
	expression = mood
	var pose: Array = POSES[mood]
	_motion = actor.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_motion.tween_method(_move.bind(arms, posture, pose, actor), 0.0, 1.0, pose[2])


func _move(progress: float, start_arms: Vector4, start_posture: Vector2, pose: Array, actor: Node2D) -> void:
	arms = start_arms.lerp(pose[0], progress)
	posture = start_posture.lerp(pose[1], progress)
	actor.queue_redraw()
