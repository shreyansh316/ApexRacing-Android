class_name TestPhase4UIUX
extends RefCounted

## Integration tests for Phase 4 Cinematic UI/UX Specification (Screens 1-8).


static func run(tree: SceneTree) -> Array[Dictionary]:
	var results: Array[Dictionary] = []

	results.append(await _test_ui_ux_scenes_load(tree))
	results.append(await _test_settings_language_and_reset(tree))
	results.append(await _test_stage_intro_and_loading_payload(tree))
	results.append(await _test_minimap_hud_and_split_pause(tree))

	return results


static func _test_ui_ux_scenes_load(tree: SceneTree) -> Dictionary:
	var paths: Array[String] = [
		GameConstants.SCENE_SPLASH,
		GameConstants.SCENE_MAIN_MENU,
		GameConstants.SCENE_MODE_TRACK_SELECT,
		GameConstants.SCENE_SETTINGS,
		GameConstants.SCENE_LOADING,
		GameConstants.SCENE_STAGE_INTRO,
		"res://scenes/ui/race_hud.tscn",
		"res://scenes/ui/pause_menu.tscn",
	]
	var failed: Array[String] = []
	for p in paths:
		var ps := load(p) as PackedScene
		if ps == null:
			failed.append(p)
			continue
		var inst := ps.instantiate()
		if inst == null:
			failed.append(p)
		else:
			inst.queue_free()
	await tree.process_frame
	return {
		"name": "Phase 4 UI/UX: All 8 UI/UX scenes load & instantiate cleanly",
		"passed": failed.is_empty(),
		"detail": "checked=%d failed=%s" % [paths.size(), str(failed)],
	}


static func _test_settings_language_and_reset(tree: SceneTree) -> Dictionary:
	var orig_lang: String = SettingsManager.language_code
	var orig_mph: bool = SettingsManager.speed_unit_mph
	var orig_scheme: int = SettingsManager.control_scheme

	SettingsManager.set_speed_unit_mph(true)
	SettingsManager.set_control_scheme(GameConstants.ControlScheme.TILT_STEER)
	SettingsManager.set_language_code("fr")
	var fr_title: String = TranslationServer.translate("SETTINGS")

	var sm_ps := load(GameConstants.SCENE_SETTINGS) as PackedScene
	var sm := sm_ps.instantiate()
	tree.root.add_child(sm)
	await tree.process_frame

	sm.call("select_tab", 2)
	var lang_tab_vis: bool = (sm.get_node("%LanguageTab") as Control).visible
	sm.call("select_tab", 4)
	var reset_tab_vis: bool = (sm.get_node("%ResetTab") as Control).visible

	# Verify SaveProfileManager.reset_progress() resets credits & intro state
	SaveProfileManager.credits = 2500
	SaveProfileManager.intro_completed = true
	SaveProfileManager.reset_progress()
	var reset_ok: bool = (SaveProfileManager.credits == 0 and not SaveProfileManager.intro_completed)

	sm.queue_free()
	await tree.process_frame

	# Restore original settings
	SettingsManager.set_language_code(orig_lang)
	SettingsManager.set_speed_unit_mph(orig_mph)
	SettingsManager.set_control_scheme(orig_scheme)

	var ok: bool = (fr_title == "PARAMÈTRES" and lang_tab_vis and reset_tab_vis and reset_ok)
	return {
		"name": "Phase 4 UI/UX: Two-column Settings, Language & Reset Progress",
		"passed": ok,
		"detail": "fr='%s' lang_tab=%s reset_tab=%s reset_ok=%s" % [fr_title, str(lang_tab_vis), str(reset_tab_vis), str(reset_ok)],
	}


static func _test_stage_intro_and_loading_payload(tree: SceneTree) -> Dictionary:
	var si_ps := load(GameConstants.SCENE_STAGE_INTRO) as PackedScene
	var si := si_ps.instantiate()
	tree.root.add_child(si)
	await tree.process_frame

	var tm := si.get_node("TrackManager") as TrackManager
	var cc := si.get_node("CutsceneController") as CutsceneController
	var track_built: bool = (tm != null and tm.total_length > 100.0 and tm.grid_transforms.size() >= 4)
	var cutscene_active: bool = (cc != null and cc.is_playing())

	si.queue_free()
	await tree.process_frame

	var ok: bool = (track_built and cutscene_active)
	return {
		"name": "Phase 4 UI/UX: Stage Intro builds real circuit & starts flyover",
		"passed": ok,
		"detail": "track_built=%s cutscene_active=%s" % [str(track_built), str(cutscene_active)],
	}


static func _test_minimap_hud_and_split_pause(tree: SceneTree) -> Dictionary:
	var mm := TrackMinimap.new()
	mm.size = Vector2(140, 120)
	var curve := Curve3D.new()
	curve.add_point(Vector3(0, 0, 0))
	curve.add_point(Vector3(100, 0, 0))
	curve.add_point(Vector3(100, 0, 100))
	curve.add_point(Vector3(0, 0, 100))
	curve.closed = true
	mm.set_track_curve(curve)

	var p_node := Node3D.new()
	p_node.position = Vector3(50, 0, 50)
	mm.update_racers([p_node], p_node)
	var mm_ok: bool = (mm._points_2d.size() >= 3 and mm._racer_dots.size() == 1)
	p_node.queue_free()
	mm.queue_free()

	var pm_ps := load("res://scenes/ui/pause_menu.tscn") as PackedScene
	var pm := pm_ps.instantiate() as PauseMenu
	tree.root.add_child(pm)
	await tree.process_frame

	pm._on_paused_changed(true)
	var split_vis: bool = pm.split_box.visible and pm.objective_panel.visible
	pm._on_settings_pressed()
	var opts_vis: bool = pm.settings_overlay.visible and not pm.split_box.visible
	pm._on_settings_back()
	var back_vis: bool = pm.split_box.visible and not pm.settings_overlay.visible
	pm._on_paused_changed(false)

	pm.queue_free()
	await tree.process_frame

	var ok: bool = (mm_ok and split_vis and opts_vis and back_vis)
	return {
		"name": "Phase 4 UI/UX: TrackMinimap & Split Pause Menu objective/options",
		"passed": ok,
		"detail": "mm=%s split=%s opts=%s back=%s" % [str(mm_ok), str(split_vis), str(opts_vis), str(back_vis)],
	}
