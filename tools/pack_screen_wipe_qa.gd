extends SceneTree
func _initialize() -> void: pack.call_deferred()
func pack() -> void:
	var folder := "res://build/screen-wipe-qa"
	var config := ConfigFile.new()
	config.load("res://project.godot")
	config.erase_section("autoload")
	config.erase_section("editor_plugins")
	config.set_value("debug","trusted_level_select",false)
	config.set_value("application","run/main_scene","res://tests/screen_wipe_public.tscn")
	config.set_value("application","config/use_custom_user_dir",true)
	config.set_value("application","config/custom_user_dir_name","AdriaticUprising/IsolatedScreenWipeQA")
	var config_path := folder.path_join("public-project.godot")
	config.save(config_path)
	var packer := PCKPacker.new()
	assert(packer.pck_start(ProjectSettings.globalize_path(folder.path_join("public-lock.pck"))) == OK)
	assert(packer.add_file("res://project.godot",ProjectSettings.globalize_path(config_path)) == OK)
	assert(packer.add_file("res://.godot/global_script_class_cache.cfg",ProjectSettings.globalize_path("res://.godot/global_script_class_cache.cfg")) == OK)
	for filename in DirAccess.get_files_at("res://"):
		if filename.ends_with(".gd") or filename.ends_with(".res"):
			assert(packer.add_file("res://"+filename,ProjectSettings.globalize_path("res://"+filename)) == OK)
	for filename in ["screen_wipe_public.gd","screen_wipe_public.tscn"]:
		assert(packer.add_file("res://tests/"+filename,ProjectSettings.globalize_path("res://tests/"+filename)) == OK)
	assert(packer.flush() == OK)
	quit()
