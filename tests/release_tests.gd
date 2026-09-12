extends "res://tests/quest_tests.gd"
func run(owner_tree: SceneTree, check: Callable) -> void:
	tree = owner_tree
	report = check
	capture = "--capture" in OS.get_cmdline_user_args()
	await start()
	var font: Font = world.hud.get_theme_default_font()
	report.call(font.resource_path == "res://assets/fonts/GameFont.tres","F05 bundled font used by UI")
	var covered := true
	for ch in "下班许可证申请表街道酒馆今日停业保存继续":
		covered = covered and font.has_char(ch.unicode_at(0))
	report.call(covered,"F05 bundled Chinese glyph coverage")
	await walk_to(350)
	await tap(KEY_E)
	report.call(world.sound.counts.get("interact",0)>0,"F05 interaction triggers audio player")
	await choose("borrow_key")
	report.call(world.sound.counts.get("pickup",0)>0,"F05 item receipt triggers pickup cue")
	await choose("close")
	await walk_to(875)
	await tap(KEY_E)
	await choose("open_key")
	report.call(world.sound.counts.get("open",0)>0,"F05 cabinet triggers open cue")
	await choose("close")
	await tap(KEY_ESCAPE)
	await choose("menu_sound")
	report.call(world.sound.muted and AudioServer.is_bus_mute(AudioServer.get_bus_index("GameEffects")) and not world.sound.player.playing,"F05 native mute stops and mutes audio")
	await shot("F05-muted")
	await choose("menu_resume")
	var before: Dictionary = world.sound.counts.duplicate()
	await tap(KEY_E)
	report.call(world.sound.counts == before,"F05 muted interaction produces no playback")
	await choose("close")
	await tap(KEY_ESCAPE)
	await choose("menu_sound")
	report.call(not world.sound.muted and not AudioServer.is_bus_mute(AudioServer.get_bus_index("GameEffects")),"F05 native unmute restores audio")
	await choose("menu_resume")
	if capture:
		var bus := AudioServer.get_bus_index("GameEffects")
		var effect := AudioEffectCapture.new()
		AudioServer.add_bus_effect(bus,effect)
		for cue in ["interact","pickup","open"]:
			effect.clear_buffer()
			world.sound.play(cue)
			var deadline: int = Time.get_ticks_msec() + 350
			while Time.get_ticks_msec() < deadline:
				await tree.process_frame
			var samples: PackedVector2Array = effect.get_buffer(effect.get_frames_available())
			var peak := 0.0
			for sample in samples:
				peak = maxf(peak,absf(sample.x))
			report.call(samples.size()>0 and peak>0.001,"F05 actual mixer nonzero PCM " + cue + " peak=" + str(peak))
		AudioServer.remove_bus_effect(bus,0)
	await stop()
