extends SceneTree

# Potato Engine 1.2.0 — DirectX 10 + offline export-template verification.
#
# Run with:  PotatoEngine --headless --path <project> -s potato/verify_directx.gd
#            (or --path . from the repo root)
#
# This script checks the two things Potato Engine 1.2.0 promises on a GeForce 9400 GT /
# Core 2 Duo E8500 machine:
#   1. The engine is configured to use the DirectX 10 path by default (gl_compatibility +
#      opengl3_angle = ANGLE's Direct3D 11 backend at Feature Level 10_0), with fallbacks.
#   2. Every Windows export template (x86_64, x86_32, arm64 — release, debug, console) is
#      already installed inside the portable folder, so exporting never downloads anything.
#
# Exit code 0 + "POTATO_DIRECTX_VERIFY_OK" when everything passes.

var failures: Array[String] = []
var checks := 0

func check(cond: bool, label: String) -> void:
	checks += 1
	if cond:
		print("[PASS] ", label)
	else:
		failures.append(label)
		printerr("[FAIL] ", label)

func _initialize() -> void:
	print("=== Potato Engine DirectX 10 / offline-template verification ===")

	# --- 1. DirectX 10 default rendering path -------------------------------------------
	check(str(ProjectSettings.get_setting("rendering/renderer/rendering_method")) == "gl_compatibility",
			"Default rendering method is gl_compatibility")
	check(str(ProjectSettings.get_setting("rendering/gl_compatibility/driver.windows")) == "opengl3_angle",
			"Default Windows GL Compatibility driver is opengl3_angle (DirectX / ANGLE)")
	check(bool(ProjectSettings.get_setting("rendering/gl_compatibility/fallback_to_angle")) == true,
			"fallback_to_angle is enabled")
	check(bool(ProjectSettings.get_setting("rendering/gl_compatibility/fallback_to_native")) == true,
			"fallback_to_native is enabled")
	check(bool(ProjectSettings.get_setting("rendering/gl_compatibility/nvidia_disable_threaded_optimization")) == true,
			"NVIDIA threaded driver optimization disabled by default")

	# The DirectX path must be one of the drivers the engine knows about.
	var rendering_driver := RenderingServer.get_current_rendering_driver_name()
	print("Active rendering driver: ", rendering_driver)
	check(rendering_driver == "opengl3_angle" or rendering_driver == "opengl3",
			"Active driver is a Compatibility driver (opengl3_angle / opengl3)")

	# Low-spec preset must keep the DirectX driver selected.
	if ClassDB.class_exists("PotatoProfile"):
		PotatoProfile.apply_low_spec_preset()
		check(str(ProjectSettings.get_setting("rendering/gl_compatibility/driver.windows")) == "opengl3_angle",
				"apply_low_spec_preset() keeps opengl3_angle selected")
		check(str(PotatoProfile.get_recommended_driver()) == "opengl3_angle",
				"PotatoProfile.get_recommended_driver() == opengl3_angle")

	# --- 2. Offline export templates -----------------------------------------------------
	var templates_dir := OS.get_data_dir().path_join("export_templates")
	var version_cfg := str(Engine.get_version_info().get("string", ""))
	var ver: Dictionary = Engine.get_version_info()
	var full_config := "%d.%d.%d.%s" % [int(ver.get("major", 0)), int(ver.get("minor", 0)), int(ver.get("patch", 0)), str(ver.get("status", ""))]
	var version_dir := templates_dir.path_join(full_config)
	print("Export templates directory: ", version_dir, "  (engine ", version_cfg, ")")

	var required := [
		"windows_release_x86_64.exe", "windows_debug_x86_64.exe",
		"windows_release_x86_64_console.exe", "windows_debug_x86_64_console.exe",
		"windows_release_x86_32.exe", "windows_debug_x86_32.exe",
		"windows_release_arm64.exe", "windows_debug_arm64.exe",
	]
	for f in required:
		var p := version_dir.path_join(f)
		check(FileAccess.file_exists(p), "Offline template present: " + f)

	# No network is needed: the templates are local files.
	check(DirAccess.dir_exists_absolute(version_dir), "Templates directory exists on disk (no download needed)")

	print("Checks run: ", checks, "  Failures: ", failures.size())
	if failures.is_empty():
		print("POTATO_DIRECTX_VERIFY_OK")
		quit(0)
	else:
		print("POTATO_DIRECTX_VERIFY_FAILED: ", failures)
		quit(1)
