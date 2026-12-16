extends SceneTree
## Package isolated measurement scenes for the installed genuine release template.
func _initialize() -> void: pack.call_deferred()
func pack() -> void:
	var baseline := "--baseline" in OS.get_cmdline_user_args()
	var folder := "res://build/spawn-intro-qa"
	var config := ConfigFile.new()
	config.load("res://project.godot")
	config.erase_section("autoload")
	config.erase_section("editor_plugins")
	config.set_value("application","run/main_scene","res://tests/spawn_intro_profile.tscn")
	config.set_value("application","config/use_custom_user_dir",true)
	config.set_value("application","config/custom_user_dir_name","AdriaticUprising/IsolatedSpawnIntroQA")
	var config_path := folder.path_join("pack-project.godot")
	config.save(config_path)
	var packer := PCKPacker.new()
	var path := folder.path_join("release-before.pck" if baseline else "release-after.pck")
	assert(packer.pck_start(ProjectSettings.globalize_path(path)) == OK)
	assert(packer.add_file("res://project.godot",ProjectSettings.globalize_path(config_path)) == OK)
	if FileAccess.file_exists("res://.godot/global_script_class_cache.cfg"):
		assert(packer.add_file("res://.godot/global_script_class_cache.cfg",ProjectSettings.globalize_path("res://.godot/global_script_class_cache.cfg")) == OK)
	for filename in DirAccess.get_files_at("res://"):
		if not filename.ends_with(".gd") and not filename.ends_with(".res") and filename != "main.tscn": continue
		var source := "res://"+filename
		if baseline and FileAccess.file_exists(folder.path_join("baseline/"+filename)): source = folder.path_join("baseline/"+filename)
		assert(packer.add_file("res://"+filename,ProjectSettings.globalize_path(source)) == OK)
	for filename in DirAccess.get_files_at("res://tests"):
		if filename.ends_with(".gd") or filename.ends_with(".tscn"):
			assert(packer.add_file("res://tests/"+filename,ProjectSettings.globalize_path("res://tests/"+filename)) == OK)
	assert(packer.flush() == OK)
	print("RELEASE QA PCK: ",path)
	quit()
