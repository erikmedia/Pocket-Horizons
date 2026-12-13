extends RefCounted
## Unit tests for GameClock (1 day = 15s at 1x, 2x/4x speeds, pause-on-background).

const EPS := 0.001


static func run() -> Array[String]:
	var failures: Array[String] = []

	# 1. 1x speed: 15s = 1 full day
	var clock := GameClock.new()
	clock.advance(15.0)
	if clock.day != 2 or absf(clock.day_progress - 0.0) > EPS:
		failures.append("1x 15s expected day=2 progress=0, got day=%d progress=%.4f" % [clock.day, clock.day_progress])

	# 2. 2x speed: 7.5s = 1 full day
	clock.set_speed(2.0)
	clock.advance(7.5)
	if clock.day != 3:
		failures.append("2x 7.5s expected day=3, got day=%d" % clock.day)

	# 3. 4x speed: 3.75s = 1 full day
	clock.set_speed(4.0)
	clock.advance(3.75)
	if clock.day != 4:
		failures.append("4x 3.75s expected day=4, got day=%d" % clock.day)

	# 4. Paused clock does not advance
	clock.toggle_pause()
	clock.advance(30.0)
	if clock.day != 4 or absf(clock.day_progress) > EPS:
		failures.append("paused clock advanced to day=%d progress=%.4f" % [clock.day, clock.day_progress])

	# 5. Background notification pauses clock
	clock.toggle_pause()  # unpause
	clock._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	if not clock.is_paused:
		failures.append("expected NOTIFICATION_APPLICATION_PAUSED to pause clock")

	clock.free()
	return failures
