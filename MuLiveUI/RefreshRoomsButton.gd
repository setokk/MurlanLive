extends TextureButton

## However fast the response comes back, the spin itself always runs for at
## least this long - independent of when the results/skeleton are swapped in.
const MIN_SPIN_MSEC := 1000

var refresh_tween: Tween
var original_rotation: float
var _spin_started_msec: int = 0


func _ready() -> void:
	await get_tree().process_frame

	pivot_offset = size / 2.0
	original_rotation = rotation


func start_refresh_animation() -> void:
	if refresh_tween and refresh_tween.is_running():
		return

	_spin_started_msec = Time.get_ticks_msec()
	refresh_tween = create_tween()
	refresh_tween.set_loops()

	refresh_tween.tween_property(
		self,
		"rotation",
		rotation + TAU,
		0.8
	)


func stop_refresh_animation() -> void:
	var elapsed: int = Time.get_ticks_msec() - _spin_started_msec
	if elapsed < MIN_SPIN_MSEC:
		await get_tree().create_timer((MIN_SPIN_MSEC - elapsed) / 1000.0).timeout

	if refresh_tween and refresh_tween.is_running():
		refresh_tween.kill()

	var tween := create_tween()
	tween.tween_property(
		self,
		"rotation",
		original_rotation,
		0.2
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
