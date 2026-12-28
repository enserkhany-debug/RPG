extends Node3D

@export var menit_per_hari := 10.0
@export_range(0, 24) var jam := 9.0
@export var jarak_pandang := 200.0  # turunkan kalau FPS drop

const MODEL := ["Pine_1", "Pine_2", "Pine_3", "Pine_4", "Pine_5", "CommonTree_1", "CommonTree_2", "CommonTree_3", "CommonTree_4", "CommonTree_5", "DeadTree_1", "DeadTree_2", "TwistedTree_1", "TwistedTree_2", "Rock_Medium_1", "Rock_Medium_2", "Rock_Medium_3", "Bush_Common", "Fern_1", "Grass_Common_Tall", "Grass_Wispy_Tall", "Flower_3_Group", "Mushroom_Common"]
const BLOK := 128.0

@onready var matahari: DirectionalLight3D = $DirectionalLight3D
@onready var env: Environment = $WorldEnvironment.environment
@onready var pemain: CharacterBody3D = $CharacterBody3D

var label := Label.new()
var langit := ShaderMaterial.new()
var bulan := DirectionalLight3D.new()
var info: Dictionary
var data := {}      # blok -> daftar benda
var tampil := {}    # blok -> node yang sedang tampil
var bagian := []    # per model: daftar [mesh, transform]
var pohon := {}     # petak 16 m -> batang untuk collision
var badan: Array[StaticBody3D] = []
var cek := 0.0

func _ready():
	info = JSON.parse_string(FileAccess.get_file_as_string("res://Dunia/info.json"))

	var ui := CanvasLayer.new()
	add_child(ui)
	ui.add_child(label)
	label.position = Vector2(20, 20)
	label.add_theme_font_size_override("font_size", 28)

	get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	env.glow_enabled = false
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_sky_affect = 0.0
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = jarak_pandang * 0.45
	env.fog_depth_end = jarak_pandang * 1.6
	get_viewport().get_camera_3d().far = jarak_pandang * 1.8
	matahari.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	matahari.directional_shadow_max_distance = 60.0

	buat_langit()

	# hemat FPS
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
	get_viewport().scaling_3d_scale = 0.8
	matahari.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	matahari.directional_shadow_max_distance = 35.0

	muat_model()
	beri_angin()
	muat_data()
	add_child(load("res://tembok.gd").new())
	add_child(load("res://rumput.gd").new())
	buat_collision()
	buat_papan()
	for j in info.jembatan:
		buat_jembatan(Vector3(j[0], j[1], j[2]), Vector3(j[3], j[4], j[5]))
	perbarui_blok(1000)

	add_child(load("res://pengaturan.gd").new())
	add_child(load("res://peta.gd").new())
	add_child(load("res://suasana.gd").new())
	
	
func buat_langit():
	var derau := FastNoiseLite.new()
	derau.frequency = 0.012
	var gambar := NoiseTexture2D.new()
	gambar.width = 512
	gambar.height = 512
	gambar.seamless = true
	gambar.noise = derau
	langit.shader = load("res://langit.gdshader")
	langit.set_shader_parameter("awan", gambar)

	var s := Sky.new()
	s.sky_material = langit
	s.radiance_size = Sky.RADIANCE_SIZE_32
	s.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.sky = s
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED

	bulan.light_color = Color(0.55, 0.65, 1.0)
	bulan.rotation = Vector3(deg_to_rad(-50), deg_to_rad(40), 0)
	add_child(bulan)

func muat_model():
	var folder := "res://Stylized Nature MegaKit[Standard]/glTF/"
	if not DirAccess.dir_exists_absolute(folder):
		folder = "res://Asset/Stylized Nature MegaKit[Standard]/glTF/"
	for nama in MODEL:
		var asli: Node3D = load(folder + nama + ".gltf").instantiate()
		var daftar := []
		for mi in asli.find_children("*", "MeshInstance3D", true, false):
			var t: Transform3D = mi.transform
			var induk = mi.get_parent()
			while induk != asli:
				t = induk.transform * t
				induk = induk.get_parent()
			daftar.append([mi.mesh, t])
		bagian.append(daftar)
		asli.free()

# daun pohon, rumput, bunga, pakis, dan semak bergoyang
func beri_angin():
	var semak: Shader = load("res://angin.gdshader")
	var daun: Shader = load("res://angin_pohon.gdshader")
	for id in range(22):
		if id >= 14 and id < 17:  # batu tidak bergoyang
			continue
		for b in bagian[id]:
			var mesh: Mesh = b[0].duplicate()
			for i in mesh.get_surface_count():
				var lama := mesh.surface_get_material(i) as BaseMaterial3D
				if lama == null:
					continue
				if id < 14 and lama.transparency == 0:  # batang tetap diam
					continue
				var baru := ShaderMaterial.new()
				baru.shader = daun if id < 14 else semak
				baru.set_shader_parameter("gambar", lama.albedo_texture)
				baru.set_shader_parameter("warna", lama.albedo_color)
				baru.set_shader_parameter("pakai_warna_titik", lama.vertex_color_use_as_albedo)
				baru.set_shader_parameter("potong", lama.alpha_scissor_threshold if lama.transparency != 0 else 0.0)
				mesh.surface_set_material(i, baru)
			b[0] = mesh

func muat_data():
	var d := FileAccess.get_file_as_bytes("res://Dunia/alam.bin").to_float32_array()
	for i in range(0, d.size(), 6):
		var p := Vector3(d[i], d[i + 1], d[i + 2])
		var id := int(d[i + 5])
		var s := d[i + 4]
		var blok := Vector2i((Vector2(p.x, p.z) / BLOK).floor())
		data.get_or_add(blok, {}).get_or_add(id, []).append(
			Transform3D(Basis(Vector3.UP, d[i + 3]).scaled(Vector3.ONE * s), p))
		if id < 17:
			var sel := Vector2i((Vector2(p.x, p.z) / 16.0).floor())
			pohon.get_or_add(sel, []).append([p, 0.45 * s if id < 14 else s])

# hanya alam di sekitar pemain yang dibuat
func perbarui_blok(maks: int):
	var p := Vector2(pemain.position.x, pemain.position.z)
	var batas := jarak_pandang + BLOK * 0.75
	for blok in tampil.keys():
		if (Vector2(blok) + Vector2(0.5, 0.5)).distance_to(p / BLOK) * BLOK > batas + 64.0:
			tampil[blok].queue_free()
			tampil.erase(blok)
	var r := int(batas / BLOK) + 1
	var tengah := Vector2i((p / BLOK).floor())
	for x in range(-r, r + 1):
		for y in range(-r, r + 1):
			var blok := tengah + Vector2i(x, y)
			if tampil.has(blok) or not data.has(blok):
				continue
			if ((Vector2(blok) + Vector2(0.5, 0.5)) * BLOK).distance_to(p) > batas:
				continue
			buat_blok(blok)
			maks -= 1
			if maks <= 0:
				return

func buat_blok(blok: Vector2i):
	var induk := Node3D.new()
	add_child(induk)
	tampil[blok] = induk
	for id in data[blok]:
		# dipecah 64 m supaya yang di luar kamera tidak digambar
		var petak := {}
		for t in data[blok][id]:
			petak.get_or_add(Vector2i((Vector2(t.origin.x, t.origin.z) / 64.0).floor()), []).append(t)
		for sel in petak:
			var pusat := Vector3((sel.x + 0.5) * 64.0, petak[sel][0].origin.y, (sel.y + 0.5) * 64.0)
			for b in bagian[id]:
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.mesh = b[0]
				mm.instance_count = petak[sel].size()
				for i in mm.instance_count:
					var t: Transform3D = petak[sel][i] * b[1]
					t.origin -= pusat
					mm.set_instance_transform(i, t)
				var node := MultiMeshInstance3D.new()
				node.multimesh = mm
				node.position = pusat
				node.visibility_range_end = jarak_pandang if id < 17 else (90.0 if id < 19 else 45.0)
				if id >= 17:
					node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				induk.add_child(node)

func buat_collision():
	for i in 48:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bentuk := CylinderShape3D.new()
		bentuk.height = 4.0
		cs.shape = bentuk
		sb.add_child(cs)
		sb.position.y = -500
		add_child(sb)
		badan.append(sb)

func buat_papan():
	for w in info.wilayah:
		var papan := Label3D.new()
		papan.text = w[0]
		papan.font_size = 160
		papan.outline_size = 32
		papan.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		papan.position = Vector3(w[1], w[2] + 7.0, w[3] - 8.0)
		add_child(papan)

func balok(induk: Node3D, ukuran: Vector3, posisi: Vector3, warna: Color):
	var mi := MeshInstance3D.new()
	var kotak := BoxMesh.new()
	kotak.size = ukuran
	var bahan := StandardMaterial3D.new()
	bahan.albedo_color = warna
	kotak.material = bahan
	mi.mesh = kotak
	mi.position = posisi
	induk.add_child(mi)

func buat_jembatan(a: Vector3, b: Vector3):
	var tinggi: float = max(a.y, b.y, 1.2)
	a.y = max(a.y, 0.6)
	b.y = max(b.y, 0.6)
	var t1 := a.lerp(b, 0.25)
	var t2 := a.lerp(b, 0.75)
	t1.y = tinggi + 0.6
	t2.y = tinggi + 0.6
	var titik := [a, t1, t2, b]
	for i in 3:
		var dari: Vector3 = titik[i]
		var ke: Vector3 = titik[i + 1]
		var panjang := dari.distance_to(ke) + 0.3
		var lantai := StaticBody3D.new()
		add_child(lantai)
		lantai.look_at_from_position((dari + ke) / 2.0, ke)
		var cs := CollisionShape3D.new()
		var bentuk := BoxShape3D.new()
		bentuk.size = Vector3(5.0, 0.4, panjang)
		cs.shape = bentuk
		cs.position.y = -0.2
		lantai.add_child(cs)
		balok(lantai, Vector3(5.0, 0.4, panjang), Vector3(0, -0.2, 0), Color(0.36, 0.23, 0.13))
		for sisi in [-2.4, 2.4]:
			balok(lantai, Vector3(0.2, 0.2, panjang), Vector3(sisi, 1.0, 0), Color(0.25, 0.16, 0.09))
			for k in int(panjang / 3.0) + 1:
				balok(lantai, Vector3(0.25, 1.2, 0.25), Vector3(sisi, 0.5, -panjang / 2.0 + k * 3.0), Color(0.25, 0.16, 0.09))

func _process(delta):
	jam = fmod(jam + delta * 24.0 / (menit_per_hari * 60.0), 24.0)
	var sudut := (jam - 6.0) / 24.0 * TAU
	matahari.rotation = Vector3(-sudut, deg_to_rad(-30), 0)
	var terang: float = clamp(sin(sudut) * 2.0, 0.0, 1.0)
	matahari.light_energy = terang * 0.6
	# matahari jingga saat terbit dan terbenam
	matahari.light_color = Color(1.0, 0.55, 0.3).lerp(Color(1.0, 0.97, 0.92), clamp(sin(sudut) * 2.0, 0.0, 1.0))
	matahari.visible = terang > 0.0
	langit.set_shader_parameter("terang", terang)
	langit.set_shader_parameter("arah_matahari", matahari.global_basis.z)
	langit.set_shader_parameter("geser", fmod(Time.get_ticks_msec() * 0.000004, 100.0))
	env.ambient_light_color = Color(0.22, 0.28, 0.45).lerp(Color(0.55, 0.6, 0.68), terang)
	env.ambient_light_energy = lerp(1.1, 0.65, terang)
	bulan.rotation = Vector3(-sudut - PI, deg_to_rad(-30), 0)  # searah bulan di langit
	bulan.light_energy = 0.45 * (1.0 - terang)
	bulan.visible = terang < 1.0
	var senja: float = 1.0 - clamp(abs(sin(sudut)) * 3.0, 0.0, 1.0)
	env.fog_light_color = Color(0.05, 0.09, 0.19).lerp(Color(0.55, 0.66, 0.78), terang).lerp(Color(0.75, 0.42, 0.28), senja * 0.6)
	# saat senja tanah jangan terlalu gelap
	env.ambient_light_color = env.ambient_light_color.lerp(Color(0.72, 0.52, 0.48), senja * 0.7)
	env.ambient_light_energy += senja * 0.45
	label.text = "%02d:%02d  |  FPS %d" % [int(jam), int(fmod(jam, 1.0) * 60), Engine.get_frames_per_second()]
	perbarui_blok(1)

func _physics_process(delta):
	if pemain.position.y < -8.0:
		var w = info.wilayah[0]
		pemain.position = Vector3(w[1], w[2] + 3.0, w[3])
		pemain.velocity = Vector3.ZERO
	cek -= delta
	if cek > 0.0:
		return
	cek = 0.25
	var sel := Vector2i((Vector2(pemain.position.x, pemain.position.z) / 16.0).floor())
	var dekat := []
	for x in range(-1, 2):
		for y in range(-1, 2):
			dekat.append_array(pohon.get(sel + Vector2i(x, y), []))
	dekat.sort_custom(func(a, b): return a[0].distance_squared_to(pemain.position) < b[0].distance_squared_to(pemain.position))
	for i in badan.size():
		if i < dekat.size():
			badan[i].position = dekat[i][0] + Vector3(0, 2, 0)
			badan[i].get_child(0).shape.radius = dekat[i][1]
		else:
			badan[i].position.y = -500
