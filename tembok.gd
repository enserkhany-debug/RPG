extends Node3D
# tembok penanda tiga kerajaan

const RADIUS := 90.0
const KERAJAAN := {
	# nama: [pusat, warna batu, warna bendera, arah gerbang (derajat)]
	"Penumbra": [Vector3(-1108, 8.4, -848), Color(0.34, 0.33, 0.40), Color(0.45, 0.15, 0.65), [0.5, 66.5, 99.0, 124.0]],
	"Ousia": [Vector3(892, 19.7, -728), Color(1.25, 1.2, 1.1), Color(0.95, 0.72, 0.1), [17.0, 97.5, 194.0]],
	"Hinega": [Vector3(392, 15.0, 1212), Color(0.95, 0.72, 0.5), Color(0.75, 0.1, 0.08), [264.5, 273.0, 304.0]],
}

func _ready():
	for nama in KERAJAAN:
		buat(KERAJAAN[nama])

func bahan_batu(warna: Color) -> StandardMaterial3D:
	var b := StandardMaterial3D.new()
	b.albedo_texture = load("res://Terrain/Rock/Rock_Color.jpg")
	b.albedo_color = warna
	b.uv1_triplanar = true
	b.uv1_world_triplanar = true
	b.uv1_scale = Vector3(0.25, 0.25, 0.25)
	b.roughness = 1.0
	return b

func gambar_banyak(mesh: Mesh, daftar: Array, pusat: Vector3):
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = daftar.size()
	for i in daftar.size():
		var t: Transform3D = daftar[i]
		t.origin -= pusat
		mm.set_instance_transform(i, t)
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.position = pusat
	add_child(node)

func padat(t: Transform3D, ukuran: Vector3):
	var badan := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bentuk := BoxShape3D.new()
	bentuk.size = ukuran
	cs.shape = bentuk
	badan.add_child(cs)
	badan.transform = t
	add_child(badan)

func buat(data: Array):
	var pusat: Vector3 = data[0]
	var batu := bahan_batu(data[1])
	var kain := StandardMaterial3D.new()
	kain.albedo_color = data[2]
	kain.cull_mode = BaseMaterial3D.CULL_DISABLED

	var jumlah := 72
	var lebar := TAU * RADIUS / jumlah + 0.3
	var dinding := []
	var gerigi := []
	var menara := []
	var atap := []
	var tiang := []
	var bendera := []
	var ada := []

	for i in jumlah:
		var derajat := 360.0 * (i + 0.5) / jumlah
		var buka := false
		for g in data[3]:
			if absf(wrapf(derajat - g, -180.0, 180.0)) < 5.0:
				buka = true
		ada.append(not buka)
		if buka:
			continue
		var a := deg_to_rad(derajat)
		var putar := Basis(Vector3.UP, -a - PI / 2.0)
		var titik := pusat + Vector3(cos(a), 0, sin(a)) * RADIUS
		var t := Transform3D(putar, titik + Vector3(0, 3.0, 0))
		dinding.append(t)
		padat(t, Vector3(lebar, 8.0, 2.0))
		for k in [-0.3, 0.3]:
			gerigi.append(Transform3D(putar, titik + Vector3(0, 7.6, 0) + putar.x * lebar * k))

	# menara di tiap 9 ruas dan di kanan kiri gerbang
	for i in jumlah:
		if not (i % 9 == 0 or ada[i] != ada[i - 1]):
			continue
		if not ada[i] and not ada[i - 1]:
			continue
		var a := TAU * i / jumlah
		var titik := pusat + Vector3(cos(a), 0, sin(a)) * RADIUS
		menara.append(Transform3D(Basis(), titik + Vector3(0, 5.0, 0)))
		atap.append(Transform3D(Basis(), titik + Vector3(0, 14.0, 0)))
		tiang.append(Transform3D(Basis(), titik + Vector3(0, 19.0, 0)))
		bendera.append(Transform3D(Basis(), titik + Vector3(1.6, 20.0, 0)))
		padat(Transform3D(Basis(), titik + Vector3(0, 5.0, 0)), Vector3(5.0, 12.0, 5.0))

	var kotak := BoxMesh.new()
	kotak.size = Vector3(lebar, 8.0, 2.0)
	kotak.material = batu
	gambar_banyak(kotak, dinding, pusat)

	var gigi := BoxMesh.new()
	gigi.size = Vector3(1.8, 1.2, 2.2)
	gigi.material = batu
	gambar_banyak(gigi, gerigi, pusat)

	var silinder := CylinderMesh.new()
	silinder.top_radius = 3.0
	silinder.bottom_radius = 3.4
	silinder.height = 12.0
	silinder.radial_segments = 12
	silinder.material = batu
	gambar_banyak(silinder, menara, pusat)

	var kerucut := CylinderMesh.new()
	kerucut.top_radius = 0.0
	kerucut.bottom_radius = 4.0
	kerucut.height = 6.0
	kerucut.radial_segments = 12
	kerucut.material = kain
	gambar_banyak(kerucut, atap, pusat)

	var batang := CylinderMesh.new()
	batang.top_radius = 0.1
	batang.bottom_radius = 0.1
	batang.height = 4.0
	batang.material = batu
	gambar_banyak(batang, tiang, pusat)

	var lembar := QuadMesh.new()
	lembar.size = Vector2(3.0, 1.8)
	lembar.material = kain
	gambar_banyak(lembar, bendera, pusat)
