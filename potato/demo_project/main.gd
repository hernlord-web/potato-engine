extends Node3D

var potato_mesh: MeshInstance3D
var ui_label: Label
var fps_label: Label
var elapsed: float = 0.0

func _ready() -> void:
	# Environment tuned for OpenGL 3.3 Compatibility (DirectX 10-class GPUs).
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.16, 0.12, 0.10)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.78, 0.68)
	env.ambient_light_energy = 0.6
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 35, 0)
	sun.shadow_enabled = true
	add_child(sun)

	var camera := Camera3D.new()
	camera.position = Vector3(0, 2.2, 5.2)
	camera.rotation_degrees = Vector3(-18, 0, 0)
	add_child(camera)

	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(16, 16)
	floor_mesh.mesh = plane
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.32, 0.24, 0.18)
	floor_mesh.material_override = floor_mat
	floor_mesh.position.y = -1.0
	add_child(floor_mesh)

	potato_mesh = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 32
	sphere.rings = 16
	potato_mesh.mesh = sphere
	potato_mesh.scale = Vector3(1.15, 0.92, 1.0)
	var potato_mat := StandardMaterial3D.new()
	potato_mat.albedo_color = Color(0.82, 0.62, 0.36)
	potato_mat.roughness = 0.85
	potato_mesh.material_override = potato_mat
	add_child(potato_mesh)

	var layer := CanvasLayer.new()
	add_child(layer)

	var title := Label.new()
	title.position = Vector2(20, 16)
	title.text = "Potato Engine by vamjoke"
	title.add_theme_font_size_override("font_size", 26)
	layer.add_child(title)

	ui_label = Label.new()
	ui_label.position = Vector2(20, 58)
	ui_label.text = "Initializing hardware report..."
	layer.add_child(ui_label)

	fps_label = Label.new()
	fps_label.position = Vector2(20, 240)
	layer.add_child(fps_label)

	if ClassDB.class_exists("PotatoProfile"):
		ui_label.text = "Brand: %s | Author: %s\nRenderer: %s (%s)\nCPU cores: %d | CPU: %s\nBaseline: %s" % [
			PotatoProfile.get_brand(), PotatoProfile.get_author(),
			RenderingServer.get_current_rendering_method(), RenderingServer.get_current_rendering_driver_name(),
			OS.get_processor_count(), OS.get_processor_name(), PotatoProfile.get_cpu_baseline()
		]
	else:
		ui_label.text = "Renderer: %s (%s)" % [RenderingServer.get_current_rendering_method(), RenderingServer.get_current_rendering_driver_name()]

var verify_frames: int = 0
var verify_shot_path: String = ""

func _process(delta: float) -> void:
	elapsed += delta
	if potato_mesh:
		potato_mesh.rotation.y += delta * 0.8
		potato_mesh.position.y = sin(elapsed * 2.0) * 0.15
	fps_label.text = "FPS: %d | Press ESC to quit" % Engine.get_frames_per_second()

	if verify_shot_path.is_empty():
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--potato-verify-shot="):
				verify_shot_path = arg.get_slice("=", 1)
	elif DisplayServer.get_name() != "headless":
		verify_frames += 1
		if verify_frames >= 20:
			var img := get_viewport().get_texture().get_image()
			if img != null and not img.is_empty():
				img.save_png(verify_shot_path)
				print("POTATO_RENDER_VERIFY_OK saved=", verify_shot_path, " size=", img.get_size())
				get_tree().quit(0)
			else:
				printerr("POTATO_RENDER_VERIFY_FAILED empty viewport image")
				get_tree().quit(2)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_tree().quit()
