extends Node3D
# fungsi membangun dari aset Kenney Retro Fantasy (dipakai kota.gd)

const KIT := "res://kenney_retro-fantasy-kit/Models/GLB format/"

# titik sudut tembok, relatif ke pusat (x = timur, y = selatan), dalam meter
const KERAJAAN := {
	"Ousia": {
		"pusat": Vector2(892, -728), "warna": Color(1.25, 1.2, 1.05), "atap": Color(1.3, 1.0, 0.35),
		"sudut": [Vector2(-70,-210), Vector2(70,-210), Vector2(90,-130), Vector2(170,-150), Vector2(210,-70), Vector2(170,-40), Vector2(170,60), Vector2(210,90), Vector2(170,170), Vector2(80,140), Vector2(60,210), Vector2(-60,210), Vector2(-80,140), Vector2(-170,170), Vector2(-210,90), Vector2(-170,60), Vector2(-170,-40), Vector2(-210,-70), Vector2(-170,-150), Vector2(-90,-130)],
	},
	"Penumbra": {
		"pusat": Vector2(-1108, -848), "warna": Color(0.45, 0.42, 0.55), "atap": Color(0.55, 0.3, 0.8),
		"sudut": [Vector2(0,-230), Vector2(60,-130), Vector2(190,-160), Vector2(150,-40), Vector2(230,40), Vector2(130,80), Vector2(150,200), Vector2(40,140), Vector2(0,220), Vector2(-40,140), Vector2(-150,200), Vector2(-130,80), Vector2(-230,40), Vector2(-150,-40), Vector2(-190,-160), Vector2(-60,-130)],
	},
	"Hinega": {
		"pusat": Vector2(392, 1212), "warna": Color(1.05, 0.85, 0.65), "atap": Color(1.1, 0.4, 0.3),
		"sudut": [Vector2(-220,-130), Vector2(-130,-130), Vector2(-130,-180), Vector2(130,-180), Vector2(130,-130), Vector2(220,-130), Vector2(220,100), Vector2(100,100), Vector2(100,190), Vector2(-100,190), Vector2(-100,100), Vector2(-220,100)],
	},
}

var model := {}      # nama -> daftar [mesh, transform]
var kumpulan := {}   # [nama, jenis warna] -> daftar transform
var warna_batu: Color
var warna_atap: Color
var peta: Image
@onready var medan = get_node("../Medan")

func _ready():
	peta = load("res://Dunia/Splatmap_0_0_0.res")
	for nama in KERAJAAN:
		bangun(KERAJAAN[nama])

func tanah(p: Vector2) -> float:
	return medan.h(int(p.x / 2.0) + 1024, int(p.y / 2.0) + 1024)

func jalan(p: Vector2) -> bool:
	return peta.get_pixel(clampi(int(p.x / 2.0) + 1024, 0, 2047), clampi(int(p.y / 2.0) + 1024, 0, 2047)).g > 0.5

# pasang satu potongan aset
func potong(nama: String, di: Vector3, putar: float, skala: Vector3, atap := false):
	var t := Transform3D(Basis(Vector3.UP, putar) * Basis.from_scale(skala), di)
	kumpulan.get_or_add([nama, atap], []).append(t)

func padat(di: Vector3, putar: float, ukuran: Vector3):
	var badan := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bentuk := BoxShape3D.new()
	bentuk.size = ukuran
	cs.shape = bentuk
	badan.add_child(cs)
	badan.transform = Transform3D(Basis(Vector3.UP, putar), di + Vector3(0, ukuran.y / 2.0, 0))
	add_child(badan)

func menara(p: Vector2, lebar: float, tingkat: int):
	var y := tanah(p) - 0.5
	var s := Vector3(lebar, 7.0, lebar)
	potong("tower-base", Vector3(p.x, y, p.y), 0, s)
	for i in range(1, tingkat):
		potong("tower", Vector3(p.x, y + i * 7.0, p.y), 0, s)
	potong("tower-top", Vector3(p.x, y + tingkat * 7.0, p.y), 0, s)
	potong("roof", Vector3(p.x, y + tingkat * 7.0 + 2.0, p.y), 0, Vector3(lebar, 7.0, lebar), true)
	padat(Vector3(p.x, y, p.y), 0, Vector3(lebar, tingkat * 7.0, lebar))

# deretan tembok dari a ke b; gerbang dibuat otomatis di tempat jalan lewat
func ruas(a: Vector2, b: Vector2, tinggi: float, gerbang_tengah := false):
	var arah := (b - a).normalized()
	var panjang := a.distance_to(b)
	var n := maxi(1, roundi(panjang / 8.0))
	var lebar := panjang / n
	var putar := -arah.angle()
	var pintu := []
	if gerbang_tengah:
		pintu.append(n / 2)
	else:
		var mulai := -1
		for i in n + 1:
			var kena := i < n and jalan(a + arah * lebar * (i + 0.5))
			if kena and mulai < 0:
				mulai = i
			elif not kena and mulai >= 0:
				pintu.append((mulai + i - 1) / 2)
				mulai = -1
	for i in n:
		var p := a + arah * lebar * (i + 0.5)
		var y := tanah(p) - 0.5
		var di := Vector3(p.x, y, p.y)
		if i in pintu:
			potong("wall-fortified-gate", di, putar, Vector3(lebar, tinggi, 4.0))
			for sisi in [-0.4, 0.4]:
				var q: Vector2 = p + arah * lebar * sisi
				padat(Vector3(q.x, y, q.y), putar, Vector3(lebar * 0.2, tinggi, 4.0))
			for sisi in [-1.0, 1.0]:
				menara(p + arah * sisi * (lebar * 0.5 + 3.0), 6.0, 2)
		else:
			potong("wall-fortified", di, putar, Vector3(lebar, tinggi, 3.0))
			padat(di, putar, Vector3(lebar, tinggi, 3.0))
		for hadap in [0.0, PI]:
			potong("battlement", di + Vector3(0, tinggi, 0), putar + hadap, Vector3(lebar, 4.0, 3.0))

func rumah(p: Vector2, kolom: int, putar: float):
	var y := tanah(p) - 0.2
	var basis := Basis(Vector3.UP, putar)
	for k in kolom:
		var x := (k - (kolom - 1) / 2.0) * 5.0
		for sisi in [1.0, -1.0]:
			var jenis := "wall-paint-window"
			if sisi > 0 and k == 0:
				jenis = "wall-paint-door"
			potong(jenis, Vector3(p.x, y, p.y) + basis * Vector3(x, 0, sisi * 2.0), putar + (0.0 if sisi > 0 else PI), Vector3(5, 4.5, 4))
		potong("roof-high-side", Vector3(p.x, y + 4.5, p.y) + basis * Vector3(x, 0, 2.0), putar, Vector3(5, 3.5, 4.5), true)
		potong("roof-high-side", Vector3(p.x, y + 4.5, p.y) + basis * Vector3(x, 0, -2.0), putar + PI, Vector3(5, 3.5, 4.5), true)
	padat(Vector3(p.x, y, p.y), putar, Vector3(kolom * 5.0, 6.0, 8.0))

func dekat_garis(p: Vector2, a: Vector2, b: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))

func bangun(data: Dictionary):
	warna_batu = data.warna
	warna_atap = data.atap
	kumpulan = {}
	var c: Vector2 = data.pusat
	var sudut: Array = data.sudut
	var bentuk := PackedVector2Array(sudut)

	# tembok luar
	var gerbang := []
	for i in sudut.size():
		var a: Vector2 = c + sudut[i]
		var b: Vector2 = c + sudut[(i + 1) % sudut.size()]
		ruas(a, b, 10.0)
		menara(a, 11.0, 2)
		var n := int(a.distance_to(b) / 4.0)
		for k in n:
			var q: Vector2 = a.lerp(b, (k + 0.5) / n)
			if jalan(q) and (gerbang.is_empty() or gerbang[-1].distance_to(q) > 20.0):
				gerbang.append(q)

	# benteng istana di tengah
	var inti := [Vector2(-45,-45), Vector2(45,-45), Vector2(45,45), Vector2(-45,45)]
	for i in 4:
		var a: Vector2 = c + inti[i]
		var b: Vector2 = c + inti[(i + 1) % 4]
		ruas(a, b, 8.0, i == 2)
		menara(a, 9.0, 3)
	# menara utama
	for x in [-8.0, 0.0, 8.0]:
		for z in [-8.0, 0.0, 8.0]:
			var p := c + Vector2(x, z - 8.0)
			var y := tanah(c) - 0.5
			for t in 3:
				potong("wall-fortified-window" if t > 0 else "wall-fortified", Vector3(p.x, y + t * 7.0, p.y), 0, Vector3(8, 7, 8))
			potong("roof", Vector3(p.x, y + 21.0, p.y), 0, Vector3(8, 8, 8), true)
	padat(Vector3(c.x, tanah(c), c.y - 8.0), 0, Vector3(24, 21, 24))
	menara(c + Vector2(0, -8), 8.0, 5)

	# rumah berbaris, menyisakan jalan dari gerbang ke istana
	var acak := RandomNumberGenerator.new()
	acak.seed = int(c.x)
	for x in range(-200, 201, 30):
		for z in range(-200, 201, 24):
			var r := Vector2(x, z)
			var cocok := Geometry2D.is_point_in_polygon(r, bentuk) and (absf(r.x) > 70.0 or absf(r.y) > 70.0)
			for i in sudut.size():
				if dekat_garis(r, sudut[i], sudut[(i + 1) % sudut.size()]) < 22.0:
					cocok = false
			for g in gerbang:
				if dekat_garis(c + r, c, g) < 16.0:
					cocok = false
			if c.x > 800 and r.x > 20.0 and r.y > 20.0:
				cocok = false  # lahan kosong di Ousia untuk desa buatanmu
			if cocok and not jalan(c + r):
				rumah(c + r, 2 + acak.randi() % 2, 0.0 if acak.randf() < 0.75 else PI / 2.0)

	gambar()

func muat(nama: String) -> Array:
	if not model.has(nama):
		var asli: Node3D = load(KIT + nama + ".glb").instantiate()
		var daftar := []
		for mi in asli.find_children("*", "MeshInstance3D", true, false):
			var t: Transform3D = mi.transform
			var induk = mi.get_parent()
			while induk != asli:
				t = induk.transform * t
				induk = induk.get_parent()
			daftar.append([mi.mesh, t])
		asli.free()
		model[nama] = daftar
	return model[nama]

func gambar():
	for kunci in kumpulan:
		var daftar: Array = kumpulan[kunci]
		for bagian in muat(kunci[0]):
			var mesh: Mesh = bagian[0].duplicate()
			for i in mesh.get_surface_count():
				var bahan := mesh.surface_get_material(i).duplicate() as BaseMaterial3D
				bahan.albedo_color = warna_atap if kunci[1] else warna_batu
				bahan.cull_mode = BaseMaterial3D.CULL_DISABLED
				mesh.surface_set_material(i, bahan)
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = mesh
			mm.instance_count = daftar.size()
			var pusat: Vector3 = daftar[0].origin
			for i in daftar.size():
				var t: Transform3D = daftar[i] * bagian[1]
				t.origin -= pusat
				mm.set_instance_transform(i, t)
			var node := MultiMeshInstance3D.new()
			node.multimesh = mm
			node.position = pusat
			add_child(node)
