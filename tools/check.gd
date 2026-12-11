# Quick error check: appended to main.gd by tools/run.ps1, runs ~60 frames (startup, a first refresh of the panel), then quits.
# & .\tools\run.ps1 -Harness tools\check.gd   → errors 칸이 비어 있으면 통과
var _check_frames := 0
func _physics_process(_d: float) -> void:
	_check_frames += 1
	if _check_frames == 30:
		panel.visible = true # the detail window refreshes every frame while shown
	if _check_frames == 60:
		print("CHECK_OK day=", day_of(game_time), " wallet=", int(wallet))
		get_tree().quit()
