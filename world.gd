extends Node3D

@export var menit_per_hari := 10.0      # 1 hari game = 10 menit asli
@export_range(0, 24) var jam := 8.0     # jam mulai
@export var jarak_pandang := 120.0

@onready var matahari: DirectionalLight3D = $DirectionalLight3D
@onready var env: Environment = $WorldEnvironment.environment

var label := Label.new()

func _ready():
	var ui := CanvasLayer.new()
	add_child(ui)
	ui.add_child(label)
	label.position = Vector2(20, 20)
	label.add_theme_font_size_override("font_size", 28)

	# tampilan tajam dan tidak silau
	get_viewport().scaling_3d_scale = 1.0
	get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	get_viewport().msaa_3d = Viewport.MSAA_2X
	env.glow_enabled = false
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC

	# warna lebih hidup
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.2

	# bayangan
	matahari.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	matahari.directional_shadow_max_distance = 50.0

	# jarak pandang dan kabut
	get_viewport().get_camera_3d().far = jarak_pandang
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = jarak_pandang * 0.35
	env.fog_depth_end = jarak_pandang * 0.95
	env.fog_sky_affect = 0.2  # langit tetap kelihatan

	gabungkan_alam()
	pakai_toon(self)

# Model yang sama digambar sekaligus (MultiMesh)
func gabungkan_alam():
	const PETAK := 32.0
	var grup := {}

	for benda in $Alam.get_children():
		if benda is StaticBody3D:
			continue  # collision tetap dipakai
		var kecil := false
		for awalan in ["Grass", "Flower", "Mushroom", "Fern", "Bush"]:
			if benda.name.begins_with(awalan):
				kecil = true
		for mi in benda.find_children("*", "MeshInstance3D", true, false):
			var t: Transform3D = mi.global_transform
			var petak := Vector2i((Vector2(t.origin.x, t.origin.z) / PETAK).floor())
			grup.get_or_add([mi.mesh, petak, kecil], []).append(t)
		benda.queue_free()

	for kunci in grup:
		var petak: Vector2i = kunci[1]
		var kecil: bool = kunci[2]
		var pusat := Vector3((petak.x + 0.5) * PETAK, 0, (petak.y + 0.5) * PETAK)

		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = kunci[0]
		mm.instance_count = grup[kunci].size()
		for i in mm.instance_count:
			var t: Transform3D = grup[kunci][i]
			t.origin -= pusat
			mm.set_instance_transform(i, t)

		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.position = pusat
		node.visibility_range_end = 45.0 if kecil else jarak_pandang
		if kecil:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)

# Ubah material jadi gaya kartun
func pakai_toon(node: Node):
	if node.name == "Laut":
		return  # air dibiarkan tetap mengilap

	var mesh: Mesh = null
	if node is MeshInstance3D:
		mesh = node.mesh
	elif node is MultiMeshInstance3D:
		mesh = node.multimesh.mesh

	if mesh:
		for i in mesh.get_surface_count():
			var mat = mesh.surface_get_material(i)
			if mat is BaseMaterial3D:
				mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
				mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
				mat.roughness = 0.3

	for anak in node.get_children():
		pakai_toon(anak)

func _process(delta):
	jam = fmod(jam + delta * 24.0 / (menit_per_hari * 60.0), 24.0)

	var sudut := (jam - 6.0) / 24.0 * TAU
	matahari.rotation = Vector3(-sudut, deg_to_rad(-30), 0)

	var terang: float = clamp(sin(sudut) * 2.0, 0.0, 1.0)
	matahari.light_energy = terang * 0.6
	matahari.visible = terang > 0.0
	env.sky.sky_material.energy_multiplier = lerp(0.08, 0.6, terang)
	env.fog_light_color = Color(0.02, 0.03, 0.06).lerp(Color(0.45, 0.52, 0.6), terang)

	label.text = "%02d:%02d  |  FPS %d" % [int(jam), int(fmod(jam, 1.0) * 60), Engine.get_frames_per_second()]
