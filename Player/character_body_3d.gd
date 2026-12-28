extends CharacterBody3D

const SPEED = 3.0
const LARI = 6.5
const JUMP = 4.5
const SENS = 0.003

const MODEL_RIG := "res://Player/Mc/KnightWitch.fbx"  # hasil download Mixamo
const WARNA := "res://Player/Mc/textures/knight_baseColor.png"
const GERAK := {
	"diam": "res://Player/Mc/Sad Idle.fbx",
	"jalan": "res://Player/Mc/Walking.fbx",
	"lari": "res://Player/Mc/Running.fbx",
	"lompat": "res://Player/Mc/Jump.fbx",
}

@export var tinggi_badan := 1.6  # tinggi tulang model, ubah kalau kebesaran/kekecilan

@onready var arm: SpringArm3D = $SpringArm3D

var badan: Node3D
var pemutar: AnimationPlayer

func _ready():
	arm.add_excluded_object(get_rid())
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	var bahan := StandardMaterial3D.new()
	bahan.albedo_texture = load(WARNA)

	if ResourceLoader.exists(MODEL_RIG):
		$MeshInstance3D.hide()
		badan = load(MODEL_RIG).instantiate()
		add_child(badan)
		for mi in badan.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = bahan
		pasang_animasi()
	else:
		# belum ada tulang: pakai model diam, tapi sudah berwarna
		badan = $MeshInstance3D
		badan.material_override = bahan
		badan.position = Vector3.ZERO
	badan.rotation.y = PI

# tulang "mixamorig_Hips", "mixamorig1_Hips", dst. -> "Hips"
func nama_pendek(tulang: String) -> String:
	return tulang.get_slice("_", 1) if tulang.begins_with("mixamorig") else tulang

func cari_tulang(rangka: Skeleton3D, nama: String) -> int:
	for i in rangka.get_bone_count():
		if nama_pendek(rangka.get_bone_name(i)) == nama:
			return i
	return -1

# ambil gerakan dari tiap file FBX lalu tempelkan ke rangka model
func pasang_animasi():
	var daftar_rangka := badan.find_children("*", "Skeleton3D", true, false)
	if daftar_rangka.is_empty():
		push_warning("KnightWitch.fbx belum punya tulang")
		return
	var rangka: Skeleton3D = daftar_rangka[0]
	sesuaikan_ukuran(rangka)

	var pustaka := AnimationLibrary.new()
	for nama in GERAK:
		var sumber: Node = load(GERAK[nama]).instantiate()
		var asal: AnimationPlayer = sumber.find_children("*", "AnimationPlayer", true, false)[0]
		var rangka_asal: Skeleton3D = sumber.find_children("*", "Skeleton3D", true, false)[0]
		var anim: Animation
		for a in asal.get_animation_list():
			if a != "RESET" and (anim == null or asal.get_animation(a).length > anim.length):
				anim = asal.get_animation(a).duplicate()
		for t in range(anim.get_track_count() - 1, -1, -1):
			var tulang := nama_pendek(anim.track_get_path(t).get_concatenated_subnames())
			var tujuan := cari_tulang(rangka, tulang)
			var jenis := anim.track_get_type(t)
			# selain pinggul, cukup rotasi supaya badan tidak melar
			if tujuan < 0 or (jenis != Animation.TYPE_ROTATION_3D and not (tulang == "Hips" and jenis == Animation.TYPE_POSITION_3D)):
				anim.remove_track(t)
				continue
			anim.track_set_path(t, "%s:%s" % [badan.get_path_to(rangka), rangka.get_bone_name(tujuan)])
			if jenis == Animation.TYPE_POSITION_3D:
				var skala := rangka.get_bone_rest(tujuan).origin.length() / rangka_asal.get_bone_rest(cari_tulang(rangka_asal, "Hips")).origin.length()
				var awal: Vector3 = anim.track_get_key_value(t, 0)
				for k in anim.track_get_key_count(t):
					var v: Vector3 = anim.track_get_key_value(t, k)
					# gerak maju dikunci, yang menggerakkan pemain adalah kode
					anim.track_set_key_value(t, k, Vector3(awal.x, v.y, awal.z) * skala)
		anim.loop_mode = Animation.LOOP_NONE if nama == "lompat" else Animation.LOOP_LINEAR
		pustaka.add_animation(nama, anim)
		sumber.free()

	pemutar = AnimationPlayer.new()
	badan.add_child(pemutar)
	pemutar.add_animation_library("", pustaka)
	pemutar.play("diam")

func sesuaikan_ukuran(rangka: Skeleton3D):
	var bawah := INF
	var atas := -INF
	var ke_badan := badan.global_transform.affine_inverse() * rangka.global_transform
	for i in rangka.get_bone_count():
		var y: float = (ke_badan * rangka.get_bone_global_rest(i).origin).y
		bawah = minf(bawah, y)
		atas = maxf(atas, y)
	if atas > bawah:
		badan.scale *= tinggi_badan / (atas - bawah)

func _unhandled_input(event):
	if event is InputEventMouseMotion:
		arm.rotation.y -= event.relative.x * SENS
		arm.rotation.x = clamp(arm.rotation.x - event.relative.y * SENS, -1.2, 0.4)
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _physics_process(delta):
	if not is_on_floor():
		velocity += get_gravity() * delta
	elif Input.is_physical_key_pressed(KEY_SPACE):
		velocity.y = JUMP

	var input := Vector2(
		int(Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_A)),
		int(Input.is_physical_key_pressed(KEY_S)) - int(Input.is_physical_key_pressed(KEY_W))
	).normalized()
	var dir := Vector3(input.x, 0, input.y).rotated(Vector3.UP, arm.rotation.y)
	var lari := Input.is_physical_key_pressed(KEY_SHIFT)
	var laju: float = LARI if lari else SPEED

	velocity.x = dir.x * laju
	velocity.z = dir.z * laju
	move_and_slide()

	# badan menghadap arah gerak
	if dir != Vector3.ZERO:
		badan.rotation.y = lerp_angle(badan.rotation.y, atan2(dir.x, dir.z), 12.0 * delta)

	if pemutar:
		var gerak := "diam"
		if not is_on_floor():
			gerak = "lompat"
		elif dir != Vector3.ZERO:
			gerak = "lari" if lari else "jalan"
		if pemutar.assigned_animation != gerak:
			pemutar.play(gerak, 0.2)
