extends "res://kit.gd"
# kota awal: rumah padat, jalan menanjak, tembok tidak beraturan

const DESA := "res://Medieval Village Pack-glb/"
const PROP := "res://Fantasy Props MegaKit[Standard]/Exports/glTF/"
const RUMAH := ["Fantasy House-BH2XHWUNmF", "Fantasy House-dcPho4SUA3"]
const PUSAT := Vector2(32, -1028)

var data: Dictionary
var benda := {}      # [path, petak] -> daftar transform
var ukuran := {}     # path -> [daftar [mesh, transform], AABB]
var lampu: Array[OmniLight3D] = []

func di(dx: float, dy: float) -> Vector2:  # titik di denah -> dunia
	return PUSAT + Vector2(dx - 106, dy - 104) * 1.3

func _ready():
	peta = load("res://Dunia/Splatmap_0_0_0.res")
	data = JSON.parse_string(FileAccess.get_file_as_string("res://Dunia/kota.json"))
	buat_tembok()
	buat_rumah()
	buat_hiasan()
	tampilkan()
	# rumah lama di desa diganti kota ini
	var lama = get_node_or_null("../Rumah'")
	if lama:
		lama.queue_free()
	var npc = get_node_or_null("../Npc")
	if npc:
		var p := di(112, 146)
		npc.position = Vector3(p.x, tanah(p), p.y)
	var pemain: Node3D = get_node("../CharacterBody3D")
	var g := di(106, 182)
	pemain.position = Vector3(g.x, tanah(g) + 1.0, g.y)

func buat_tembok():
	warna_batu = Color(0.85, 0.82, 0.78)
	warna_atap = Color(1.0, 0.5, 0.35)
	kumpulan = {}
	var t: Array = data.tembok
	for i in t.size():
		var a := Vector2(t[i][0], t[i][1])
		var b := Vector2(t[(i + 1) % t.size()][0], t[(i + 1) % t.size()][1])
		var selatan := a.distance_to(di(106, 190)) + b.distance_to(di(106, 190)) < 40.0
		ruas(a, b, 8.0, selatan)
		if not selatan:
			menara(a, 9.0, 2)
	gambar()

func muat_benda(path: String) -> Array:
	if not ukuran.has(path):
		var asli: Node3D = load(path).instantiate()
		var daftar := []
		var kotak := AABB()
		for mi in asli.find_children("*", "MeshInstance3D", true, false):
			var t: Transform3D = mi.transform
			var induk = mi.get_parent()
			while induk != asli:
				t = induk.transform * t
				induk = induk.get_parent()
			t = asli.transform * t
			var k: AABB = t * mi.mesh.get_aabb()
			kotak = k if daftar.is_empty() else kotak.merge(k)
			daftar.append([mi.mesh, t])
		asli.free()
		ukuran[path] = [daftar, kotak]
	return ukuran[path]

# taruh model: alasnya di titik p, diskalakan ke lebar/tinggi/dalam tertentu
func taruh(path: String, p: Vector3, putar: float, skala: Vector3):
	var k: AABB = muat_benda(path)[1]
	var alas := Vector3(k.get_center().x, k.position.y, k.get_center().z)
	var t := Transform3D(Basis(Vector3.UP, putar) * Basis.from_scale(skala), p) * Transform3D(Basis(), -alas)
	var petak := Vector2i((Vector2(p.x, p.z) / 48.0).floor())
	benda.get_or_add([path, petak], []).append(t)

# model setinggi 'tinggi' meter di posisi tanah
func hias(path: String, p: Vector2, putar: float, tinggi: float, naik := 0.0):
	var k: AABB = muat_benda(path)[1]
	var s: float = tinggi / max(k.size.y, 0.01)
	taruh(path, Vector3(p.x, tanah(p) + naik, p.y), putar, Vector3(s, s, s))

func buat_rumah():
	var acak := RandomNumberGenerator.new()
	acak.seed = 11
	for r in data.rumah:
		var p := Vector2(r[0], r[1])
		var putar: float = r[2]
		var lebar: float = r[3]
		var dalam: float = r[4]
		var path: String = DESA + RUMAH[acak.randi() % RUMAH.size()] + ".glb"
		var k: AABB = muat_benda(path)[1]
		var sx: float = lebar / k.size.x
		var sz: float = dalam / k.size.z
		var sy: float = (sx + sz) / 2.0 * acak.randf_range(0.9, 1.25)
		# alas mengikuti sudut terendah supaya tidak melayang di tanjakan
		var basis := Basis(Vector3.UP, putar)
		var bawah := tanah(p)
		for sudut in [Vector3(lebar, 0, dalam), Vector3(-lebar, 0, dalam), Vector3(lebar, 0, -dalam), Vector3(-lebar, 0, -dalam)]:
			var q: Vector3 = basis * (sudut * 0.4)
			bawah = min(bawah, tanah(p + Vector2(q.x, q.z)))
		taruh(path, Vector3(p.x, bawah - 0.2, p.y), putar, Vector3(sx, sy, sz))
		padat(Vector3(p.x, bawah - 0.2, p.y), putar, Vector3(lebar * 0.92, k.size.y * sy * 0.8, dalam * 0.92))

func buat_hiasan():
	# balai kota
	hias(DESA + "Fantasy Barracks.glb", di(113, 22), 0.0, 13.0)
	padat(Vector3(di(113, 22).x, tanah(di(113, 22)), di(113, 22).y), 0, Vector3(16, 10, 10))
	hias(DESA + "Bell Tower.glb", di(127, 20), 0.0, 16.0)
	for x in [99.0, 127.0]:
		hias(PROP + "Banner_1.gltf", di(x, 31), 0.0, 4.0, 2.0)
	# pasar
	var lapak := [[95, 143, 0.6], [95, 150, 1.2], [118, 143, -0.6], [119, 150, -1.4]]
	for i in lapak.size():
		var p := di(lapak[i][0], lapak[i][1])
		hias(DESA + ("Market Stand.glb" if i % 2 == 0 else "Market Stand-DGIM5HGISb.glb"), p, lapak[i][2], 3.2)
		padat(Vector3(p.x, tanah(p), p.y), lapak[i][2], Vector3(2.5, 2.0, 1.8))
		hias(PROP + "Barrel_Apples.gltf", p + Vector2(2.6, 0.5), 0.0, 1.0)
		hias(PROP + "FarmCrate_Carrot.gltf", p + Vector2(-2.4, 1.0), 0.7, 0.6)
	var sumur := di(108, 149)
	hias(DESA + "Well.glb", sumur, 0.0, 2.8)
	padat(Vector3(sumur.x, tanah(sumur), sumur.y), 0, Vector3(2.2, 1.2, 2.2))
	hias(DESA + "Bonfire.glb", di(101, 146), 0.0, 0.8)
	hias(DESA + "Bench.glb", di(114, 141), 3.14, 1.0)
	# gerobak, tong, peti di sudut jalan
	for c in [[42, 136], [184, 132], [180, 56]]:
		var p := di(c[0], c[1])
		hias(DESA + "Cart.glb", p + Vector2(1.5, 0), 1.1, 1.8)
		hias(DESA + "Barrel.glb", p + Vector2(-1.0, 1.5), 0.0, 1.1)
		hias(DESA + "Crate.glb", p + Vector2(-2.0, 0.0), 0.4, 0.9)
		hias(DESA + "Hay.glb", p + Vector2(0.5, -2.0), 0.0, 0.8)
	# bendera di gerbang
	for x in [99.0, 113.0]:
		hias(PROP + "Banner_2.gltf", di(x, 193), 0.0, 4.0, 2.5)
	# tangga batu di tanjakan
	var batu := []
	for s in data.tangga:
		var arah := Vector2(s[2], s[3])
		for k in 10:
			var p := Vector2(s[0], s[1]) + arah * (k * 1.1)
			var t := Transform3D(Basis(Vector3.UP, -arah.angle() - PI / 2.0), Vector3(p.x, tanah(p) + 0.04, p.y))
			batu.append(t)
	var papan := BoxMesh.new()
	papan.size = Vector3(5.5, 0.12, 0.45)
	papan.material = bahan_polos(Color(0.42, 0.38, 0.33))
	multi(papan, batu, false)
	# lentera sepanjang jalan utama
	var tiang := []
	for l in data.lentera:
		var p := Vector2(l[0], l[1])
		tiang.append(Transform3D(Basis(), Vector3(p.x, tanah(p) + 1.5, p.y)))
		var depan := Vector2(sin(l[2]), cos(l[2])) * 0.25
		hias(PROP + "Lantern_Wall.gltf", p + depan, l[2], 0.8, 2.3)
		var cahaya := OmniLight3D.new()
		cahaya.position = Vector3(p.x + depan.x * 2, tanah(p) + 2.6, p.y + depan.y * 2)
		cahaya.light_color = Color(1.0, 0.65, 0.3)
		cahaya.omni_range = 9.0
		cahaya.light_energy = 1.6
		cahaya.distance_fade_enabled = true
		cahaya.distance_fade_begin = 35.0
		cahaya.distance_fade_length = 10.0
		add_child(cahaya)
		lampu.append(cahaya)
	var kayu := BoxMesh.new()
	kayu.size = Vector3(0.18, 3.0, 0.18)
	kayu.material = bahan_polos(Color(0.25, 0.17, 0.1))
	multi(kayu, tiang, false)

func bahan_polos(warna: Color) -> StandardMaterial3D:
	var b := StandardMaterial3D.new()
	b.albedo_color = warna
	b.roughness = 1.0
	return b

func multi(mesh: Mesh, daftar: Array, bayangan: bool):
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = daftar.size()
	var pusat: Vector3 = daftar[0].origin
	for i in daftar.size():
		var t: Transform3D = daftar[i]
		t.origin -= pusat
		mm.set_instance_transform(i, t)
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.position = pusat
	if not bayangan:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

func tampilkan():
	for kunci in benda:
		for bagian in muat_benda(kunci[0])[0]:
			var daftar := []
			for t in benda[kunci]:
				daftar.append(t * bagian[1])
			multi(bagian[0], daftar, true)

# lentera hanya menyala saat malam
func _process(_delta):
	var jam: float = get_parent().jam
	var malam := jam < 6.3 or jam > 17.7
	for l in lampu:
		l.visible = malam
