extends Control

const TUJUAN := "res://Dunia.tscn"
const UKURAN := Vector2(1016, 674)
const MINIMAL := 5.0  # detik, supaya animasi sempat selesai

var panggung := Control.new()
var persen := Label.new()
var isi := ColorRect.new()
var waktu := 0.0
var tampil := 0.0  # angka persen yang sedang ditampilkan

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var hitam := ColorRect.new()
	hitam.color = Color.BLACK
	add_child(hitam)
	hitam.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	panggung.size = UKURAN
	panggung.pivot_offset = UKURAN / 2.0
	add_child(panggung)
	resized.connect(atur_ukuran)
	atur_ukuran()

	var latar := lapis("latar")
	var aura := lapis("aura")
	var lambang := lapis("lambang")
	var pedang := lapis("pedang")
	var nama := lapis("nama")

	# urutan masuk: lambang -> pedang -> garis & nama -> aura
	lambang.pivot_offset = Vector2(508, 270)
	lambang.scale = Vector2(0.6, 0.6)
	pedang.position.y = -120
	nama.pivot_offset = Vector2(508, 378)
	nama.scale.x = 0.2
	for n in [latar, aura, lambang, pedang, nama]:
		n.modulate.a = 0.0

	var t := create_tween()
	t.tween_property(latar, "modulate:a", 1.0, 0.5)

	t.tween_property(lambang, "modulate:a", 1.0, 0.6)
	t.parallel().tween_property(lambang, "scale", Vector2.ONE, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	t.tween_property(pedang, "modulate:a", 1.0, 0.3)
	t.parallel().tween_property(pedang, "position:y", 0.0, 0.6).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)

	t.tween_property(nama, "modulate:a", 1.0, 0.5)
	t.parallel().tween_property(nama, "scale:x", 1.0, 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	t.tween_property(aura, "modulate:a", 1.0, 1.0)
	t.tween_callback(func():  # aura berdenyut pelan
		var d := create_tween().set_loops()
		d.tween_property(aura, "modulate:a", 0.65, 1.2).set_trans(Tween.TRANS_SINE)
		d.tween_property(aura, "modulate:a", 1.0, 1.2).set_trans(Tween.TRANS_SINE))

	buat_indikator()
	ResourceLoader.load_threaded_request(TUJUAN)

func lapis(nama_file: String) -> TextureRect:
	var r := TextureRect.new()
	r.texture = load("res://loading/%s.png" % nama_file)
	r.size = UKURAN
	panggung.add_child(r)
	return r

func buat_indikator():
	var ikon := TextureRect.new()
	ikon.texture = load("res://loading/ikon.png")
	ikon.position = Vector2(750, 519)
	panggung.add_child(ikon)

	persen.position = Vector2(875, 540)
	persen.add_theme_font_size_override("font_size", 40)
	persen.add_theme_color_override("font_color", Color(0.92, 0.85, 0.72))
	panggung.add_child(persen)

	var tulisan := Label.new()
	tulisan.text = "Loading..."
	tulisan.position = Vector2(878, 592)
	tulisan.add_theme_color_override("font_color", Color(0.72, 0.65, 0.52))
	panggung.add_child(tulisan)

	var dasar := ColorRect.new()
	dasar.color = Color(1, 1, 1, 0.15)
	dasar.position = Vector2(700, 642)
	dasar.size = Vector2(285, 2)
	panggung.add_child(dasar)
	isi.color = Color(1.0, 0.78, 0.4)
	isi.position = dasar.position
	isi.size = Vector2(0, 2)
	panggung.add_child(isi)

# gambar selalu pas di tengah layar tanpa gepeng
func atur_ukuran():
	var s := minf(size.x / UKURAN.x, size.y / UKURAN.y)
	panggung.scale = Vector2(s, s)
	panggung.position = (size - UKURAN) / 2.0

func _process(delta):
	waktu += delta
	var proses := []
	var status := ResourceLoader.load_threaded_get_status(TUJUAN, proses)
	var asli := 0.0
	if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		asli = proses[0]
	elif status == ResourceLoader.THREAD_LOAD_LOADED:
		asli = 1.0
	elif status == ResourceLoader.THREAD_LOAD_FAILED:
		persen.text = "Gagal"
		set_process(false)
		return

	# angka naik halus, tidak pernah melebihi proses asli
	tampil = move_toward(tampil, minf(asli, waktu / MINIMAL), delta)
	persen.text = "%d%%" % int(tampil * 100.0)
	isi.size.x = 285.0 * tampil

	if tampil >= 1.0:
		set_process(false)
		get_tree().change_scene_to_packed(ResourceLoader.load_threaded_get(TUJUAN))
