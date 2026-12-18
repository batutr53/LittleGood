extends Node
# Review launcher: fresh private world, never the user's campaign save.
var frame_times: Array[float] = []
var profile_time: float = 0.0
var profile_done: bool = false
var started_ms: int = Time.get_ticks_msec()
var ready_ms: int = 0
var previous_frame_us: int = 0
func _enter_tree() -> void:
	# Non-exported script fields in inherited scenes are not retained by every
	# export mode. Set them explicitly before the game's _ready() can load saves.
	$Game.is_test_session = true
	$Game.combat_3d_preview = true
	$Game.save_path = "user://combat-3d-preview-private.json"

func _ready() -> void:
	var game = $Game
	var world: Dictionary = WorldGen.generate(20261029, "3D Arena")
	preload("res://scripts/estate.gd").start(world)
	preload("res://scripts/parallel_play.gd").ensure(world)
	game.world = world
	game.view.world = world
	game.has_player_world = true
	game.paused = true
	game.show_world(true)
	game.ui.language = "tr"
	game.ui.build()
	game.ui.close()
	game.enter_adventure("wildwood")
	ready_ms = Time.get_ticks_msec()-started_ms

func _process(delta: float) -> void:
	if profile_done or not OS.has_feature("android"):return
	var now: int = Time.get_ticks_usec()
	var elapsed: float = float(now-previous_frame_us)/1000.0 if previous_frame_us>0 else 0.0
	previous_frame_us = now
	profile_time += delta
	if profile_time > 3.0 and elapsed>0:frame_times.append(elapsed)
	if profile_time < 33.0:return
	profile_done = true
	var sum: float = 0.0
	for ms in frame_times:sum += ms
	frame_times.sort()
	var report: Dictionary = {
		"platform":OS.get_name(),"renderer":RenderingServer.get_current_rendering_method(),
		"gpu":RenderingServer.get_video_adapter_name(),"frames":frame_times.size(),
		"mean_ms":sum/maxi(1,frame_times.size()),
		"p95_ms":frame_times[int((frame_times.size()-1)*.95)] if not frame_times.is_empty() else 0,
		"max_ms":frame_times.back() if not frame_times.is_empty() else 0,
		"ready_ms":ready_ms,"fps":Engine.get_frames_per_second(),
		"draw_calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"primitives":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		"static_mb":Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.0,
		"video_mb":Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0,
		"process_ms":Performance.get_monitor(Performance.TIME_PROCESS)*1000.0,
		"physics_ms":Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.0,
		"save_valid":Persistence.validate($Game.world),"review":true
	}
	var file := FileAccess.open("user://three-d-profile.json",FileAccess.WRITE)
	if file:file.store_string(JSON.stringify(report,"  "));file.close()
	print("THREE_D_REVIEW_PROFILE ",JSON.stringify(report))
