@tool
extends Node3D
# menggambar tanah 4 x 4 km dari data di folder Dunia

const N := 2048          # ukuran data
const PETAK := 64        # titik mesh per potongan (x 4 m = 256 m)
var tinggi: PackedFloat32Array

func _ready():
	var peta: Image = load("res://Dunia/Heightmap_0_0.res")
	var d := peta.get_data().to_float32_array()
	tinggi = PackedFloat32Array()
	tinggi.resize(N * N)
	for i in N * N:
		tinggi[i] = d[i * 2]

	var bahan := ShaderMaterial.new()
	bahan.shader = load("res://medan.gdshader")
	bahan.set_shader_parameter("peta1", ImageTexture.create_from_image(load("res://Dunia/Splatmap_0_0_0.res")))
	bahan.set_shader_parameter("peta2", ImageTexture.create_from_image(load("res://Dunia/Splatmap_0_0_1.res")))
	var daftar := {
		"rumput": "Grass005_1K-JPG/Grass005_1K-JPG", "tanah": "Dirt/Dirt", "batu": "Rock/Rock",
		"salju": "Snow/Snow", "pasir": "Sand/Sand", "hutan": "Forest/Forest"
	}
	for nama in daftar:
		bahan.set_shader_parameter(nama, load("res://Terrain/%s_Color.jpg" % daftar[nama]))

	for x in 16:
		for z in 16:
			# dekat: detail, jauh: kasar
			potongan(x, z, 1, bahan, 0.0, 700.0)
			potongan(x, z, 4, bahan, 700.0, 0.0)

	# collision
	var badan := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bentuk := HeightMapShape3D.new()
	bentuk.map_width = 1025
	bentuk.map_depth = 1025
	var data := PackedFloat32Array()
	data.resize(1025 * 1025)
	for z in 1025:
		for x in 1025:
			data[z * 1025 + x] = h(x * 2, z * 2) / 4.0
	bentuk.map_data = data
	cs.shape = bentuk
	cs.scale = Vector3(4, 4, 4)
	badan.add_child(cs)
	add_child(badan)

func h(i: int, j: int) -> float:
	return tinggi[clampi(j, 0, N - 1) * N + clampi(i, 0, N - 1)]

func potongan(px: int, pz: int, lompat: int, bahan: Material, awal: float, akhir: float):
	var n := PETAK / lompat + 1
	var titik := PackedVector3Array()
	var normal := PackedVector3Array()
	var urut := PackedInt32Array()
	var pusat := Vector3((px - 8) * 256.0 + 128.0, 0, (pz - 8) * 256.0 + 128.0)
	for z in n:
		for x in n:
			var i := (px * PETAK + x * lompat) * 2
			var j := (pz * PETAK + z * lompat) * 2
			titik.append(Vector3((i - 1024) * 2.0 - pusat.x, h(i, j), (j - 1024) * 2.0 - pusat.z))
			normal.append(Vector3(h(i - 2, j) - h(i + 2, j), 8.0, h(i, j - 2) - h(i, j + 2)).normalized())
	for z in n - 1:
		for x in n - 1:
			var a := z * n + x
			urut.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
	# pinggiran ke bawah supaya tidak ada celah
	var tepi: Array = []
	for x in n: tepi.append(x)
	for z in range(1, n): tepi.append(z * n + n - 1)
	for x in range(n - 2, -1, -1): tepi.append((n - 1) * n + x)
	for z in range(n - 2, -1, -1): tepi.append(z * n)
	var mulai := titik.size()
	for t in tepi:
		titik.append(titik[t] - Vector3(0, 8, 0))
		normal.append(normal[t])
	for k in tepi.size() - 1:
		var a: int = tepi[k]
		var b: int = tepi[k + 1]
		urut.append_array([a, mulai + k, b, b, mulai + k, mulai + k + 1])

	var isi := []
	isi.resize(Mesh.ARRAY_MAX)
	isi[Mesh.ARRAY_VERTEX] = titik
	isi[Mesh.ARRAY_NORMAL] = normal
	isi[Mesh.ARRAY_INDEX] = urut
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, isi)
	mesh.surface_set_material(0, bahan)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pusat
	node.visibility_range_begin = awal
	node.visibility_range_end = akhir
	add_child(node)
