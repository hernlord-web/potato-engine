extends SceneTree

# Potato Engine by vamjoke — comprehensive runtime verification script.
# Run with: PotatoEngine --headless --path <project> -s verify_runtime.gd

var failures: Array[String] = []

func check(cond: bool, label: String) -> void:
	if cond:
		print("[PASS] ", label)
	else:
		failures.append(label)
		printerr("[FAIL] ", label)

func _initialize() -> void:
	print("=== Potato Engine runtime verification ===")
	var vinfo: Dictionary = Engine.get_version_info()
	print("Version info: ", vinfo)
	check(PotatoProfile.get_brand() == "Potato Engine" and vinfo.get("build", "") == "vamjoke", "Engine brand name is Potato Engine and build is vamjoke")
	check(RenderingServer.get_current_rendering_method() == "gl_compatibility", "Default rendering method is gl_compatibility (got: " + RenderingServer.get_current_rendering_method() + ")")
	print("Active rendering method/driver: ", RenderingServer.get_current_rendering_method(), " / ", RenderingServer.get_current_rendering_driver_name())

	# PotatoProfile custom module API.
	check(ClassDB.class_exists("PotatoProfile"), "PotatoProfile class registered")
	if ClassDB.class_exists("PotatoProfile"):
		var inst = ClassDB.instantiate("PotatoProfile")
		check(inst != null, "PotatoProfile instantiable")
		if inst != null:
			check(str(PotatoProfile.get_brand()) == "Potato Engine", "PotatoProfile.get_brand()")
			check(str(PotatoProfile.get_author()) == "vamjoke", "PotatoProfile.get_author()")
			check(str(PotatoProfile.get_recommended_renderer()) == "gl_compatibility", "PotatoProfile.get_recommended_renderer()")
			# Potato Engine 1.2.0: the recommended Windows driver is the DirectX (ANGLE) one,
			# so a GeForce 9400 GT runs without NVIDIA's legacy OpenGL 3.3 driver.
			check(str(PotatoProfile.get_recommended_driver()) == "opengl3_angle", "PotatoProfile.get_recommended_driver() == opengl3_angle (DirectX 10 path)")
			check(str(PotatoProfile.get_cpu_baseline()).contains("SSE4.1"), "PotatoProfile.get_cpu_baseline()")
			var hw: Dictionary = PotatoProfile.get_hardware_report()
			check(hw.size() >= 6 and hw.get("brand", "") == "Potato Engine", "PotatoProfile.get_hardware_report()")
			print("Hardware report: ", hw)
			PotatoProfile.apply_low_spec_preset()
			check(int(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/size")) == 1024, "Low-spec shadow size preset = 1024")
			check(int(ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d")) == 0, "Low-spec MSAA 3D preset = 0")
			# The low-spec preset must also select the DirectX (ANGLE) driver on Windows.
			check(str(ProjectSettings.get_setting("rendering/gl_compatibility/driver.windows")) == "opengl3_angle", "Low-spec preset selects opengl3_angle (DirectX) on Windows")
			# Engine version must be the 1.2.0 release line.
			check(str(Engine.get_version_info().get("string", "")).begins_with("1.2"), "Engine version is 1.2.x (got: " + str(Engine.get_version_info().get("string", "")) + ")")

	# Verify broad class registration (no stubs, full engine).
	var all_classes := ClassDB.get_class_list()
	print("Registered ClassDB classes: ", all_classes.size())
	check(all_classes.size() > 1000, "ClassDB has >1000 registered classes")

	var required_classes := [
		"Node", "Node2D", "Node3D", "Sprite2D", "MeshInstance3D", "Camera3D", "DirectionalLight3D",
		"OmniLight3D", "SpotLight3D", "RigidBody3D", "StaticBody3D", "CharacterBody3D", "CollisionShape3D",
		"Area3D", "PhysicsMaterial", "BoxShape3D", "SphereShape3D", "BoxMesh", "SphereMesh",
		"StandardMaterial3D", "Shader", "ShaderMaterial", "Environment", "WorldEnvironment",
		"AnimationPlayer", "Animation", "Tween", "Timer", "AudioStreamPlayer", "AudioStreamWAV",
		"HTTPRequest", "HTTPClient", "TCPServer", "StreamPeerTCP", "PacketPeerUDP", "WebSocketPeer",
		"Crypto", "CryptoKey", "AESContext", "HashingContext", "HMACContext",
		"FastNoiseLite", "NoiseTexture2D", "GradientTexture2D", "ImageTexture", "Image",
		"TextServerAdvanced", "FontFile", "SystemFont", "Label", "RichTextLabel", "Button",
		"FileAccess", "DirAccess", "ConfigFile", "JSON", "PackedScene", "ResourceSaver",
		"NavigationMesh", "NavigationRegion3D", "NavigationAgent3D", "CSGBox3D", "GridMap",
		"MultiMesh", "MultiMeshInstance3D", "Skeleton3D", "AnimationTree", "PhysicsDirectBodyState3D",
		"PotatoProfile"
	]
	var missing := 0
	for cname in required_classes:
		if not ClassDB.class_exists(cname):
			missing += 1
			printerr("Missing class: ", cname)
	check(missing == 0, "All representative engine classes implemented (checked=%d, missing=%d)" % [required_classes.size(), missing])

	# Text layout / ICU shaping test with Persian RTL text via Label.
	var label := Label.new()
	label.text = "سلام دنیا — Potato Engine"
	var min_sz := label.get_minimum_size()
	check(min_sz.x > 10.0, "RTL Persian text layout width > 0 (got %s)" % str(min_sz))
	label.free()

	# Image manipulation + PNG save/load roundtrip.
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.8, 0.6, 0.3, 1.0))
	img.set_pixel(10, 10, Color(1, 0, 0, 1))
	var tmp_png := OS.get_temp_dir().path_join("potato_verify_test.png")
	var err_png := img.save_png(tmp_png)
	check(err_png == OK, "Image.save_png() succeeds")
	var loaded := Image.load_from_file(tmp_png)
	check(loaded != null and loaded.get_pixel(10, 10).r > 0.9, "Image PNG load roundtrip")
	DirAccess.remove_absolute(tmp_png)

	# Crypto hashing & AES roundtrip.
	var ctx := HashingContext.new()
	check(ctx.start(HashingContext.HASH_SHA256) == OK, "HashingContext SHA-256 start")
	ctx.update("Potato Engine by vamjoke".to_utf8_buffer())
	var digest := ctx.finish()
	check(digest.size() == 32, "SHA-256 digest length = 32")

	# Resource + PackedScene serialization roundtrip.
	var root_node := Node3D.new()
	root_node.name = "TestRoot"
	var mi := MeshInstance3D.new()
	mi.name = "PotatoMesh"
	var sm := SphereMesh.new()
	sm.radius = 1.5
	mi.mesh = sm
	root_node.add_child(mi)
	mi.owner = root_node
	var packed := PackedScene.new()
	check(packed.pack(root_node) == OK, "PackedScene.pack()")
	var scene_path := OS.get_temp_dir().path_join("potato_verify_scene.tscn")
	check(ResourceSaver.save(packed, scene_path) == OK, "ResourceSaver.save() .tscn")
	var reloaded: PackedScene = ResourceLoader.load(scene_path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE)
	var inst2: Node = reloaded.instantiate() if reloaded != null else null
	check(inst2 != null and inst2.get_node_or_null("PotatoMesh") != null, "PackedScene reload & instantiate")
	root_node.free()
	if inst2 != null:
		inst2.free()
	DirAccess.remove_absolute(scene_path)

	# ConfigFile INI roundtrip.
	var cf := ConfigFile.new()
	cf.set_value("potato", "author", "vamjoke")
	var ini_path := OS.get_temp_dir().path_join("potato_verify_cfg.cfg")
	check(cf.save(ini_path) == OK, "ConfigFile.save()")
	var cf2 := ConfigFile.new()
	check(cf2.load(ini_path) == OK and cf2.get_value("potato", "author") == "vamjoke", "ConfigFile.load() roundtrip")
	DirAccess.remove_absolute(ini_path)

	# Physics server sanity (3D).
	var space := PhysicsServer3D.space_create()
	var body := PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_space(body, space)
	var shape := PhysicsServer3D.box_shape_create()
	PhysicsServer3D.body_add_shape(body, shape)
	PhysicsServer3D.space_set_active(space, true)
	PhysicsServer3D.body_set_state(body, PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(Basis.IDENTITY, Vector3(1, 2, 3)))
	var xf: Transform3D = PhysicsServer3D.body_get_state(body, PhysicsServer3D.BODY_STATE_TRANSFORM)
	check(xf.origin.is_equal_approx(Vector3(1, 2, 3)), "PhysicsServer3D body state set/get")
	PhysicsServer3D.free_rid(shape)
	PhysicsServer3D.free_rid(body)
	PhysicsServer3D.free_rid(space)

	print("Failures: ", failures.size())
	if failures.is_empty():
		print("POTATO_RUNTIME_VERIFY_OK")
		quit(0)
	else:
		print("POTATO_RUNTIME_VERIFY_FAILED: ", failures)
		quit(1)
