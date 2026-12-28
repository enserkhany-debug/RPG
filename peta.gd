extends CanvasLayer
# Peta kecil di pojok kanan atas. Tekan M untuk peta besar.

const UKURAN := 512              # resolusi gambar peta
const LEBAR_DUNIA := 4096.0      # meter
const TINGGI_AIR := 2.1          # samakan dengan posisi Y node "Laut"
const RADIUS_MINI := 220.0       # meter yang terlihat dari pemain ke tepi peta kecil

@onready var dunia = get_parent()

var gambar: ImageTexture
var mini := Control.new()
var besar := Control.new()

func _ready():
	gambar = ImageTexture.create_from_image(buat_gambar())

	add_child(mini)
	mini.clip_contents = true
	mini.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mini.size = Vector2(220, 220)
	mini.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_KEEP_SIZE, 20)
	mini.draw.connect(gambar_mini)

	add_child(besar)
	besar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	besar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	besar.draw.connect(gambar_besar)
	besar.hide()

# mewarnai peta dari data tinggi dan splatmap
func buat_gambar() -> Image:
	var medan = dunia.get_node("Medan")
	var s1: Image = load("res://Dunia/Splatmap_0_0_0.res")
	var s2: Image = load("res://Dunia/Splatmap_0_0_1.res")
	var hasil := Image.create(UKURAN, UKURAN, false, Image.FORMAT_RGB8)
	var lompat := 2048 / UKURAN
	for y in UKURAN:
		for x in UKURAN:
			var i := x * lompat
			var j := y * lompat
			var h: float = medan.h(i, j)
			var warna: Color
			if h < TINGGI_AIR:
				warna = Color(0.20, 0.42, 0.62).darkened(clampf((TINGGI_AIR - h) / 12.0, 0.0, 0.5))
			else:
				var a := s1.get_pixel(i, j)
				var b := s2.get_pixel(i, j)
				var campur := [
					[a.r, Color(0.38, 0.56, 0.24)],  # rumput
					[a.g, Color(0.55, 0.42, 0.27)],  # tanah
					[a.b, Color(0.50, 0.50, 0.50)],  # batu
					[a.a, Color(0.92, 0.94, 0.96)],  # salju
					[b.r, Color(0.84, 0.76, 0.52)],  # pasir
					[b.g, Color(0.18, 0.36, 0.18)],  # hutan
				]
				var jumlah := 0.001
				var r := Vector3.ZERO
				for c in campur:
					jumlah += c[0]
					r += Vector3(c[1].r, c[1].g, c[1].b) * c[0]
				r /= jumlah
				# bayangan bukit
				var miring: float = medan.h(i - 4, j - 4) - medan.h(i + 4, j + 4)
				var terang := clampf(1.0 - miring * 0.025, 0.65, 1.3)
				warna = Color(r.x * terang, r.y * terang, r.z * terang)
			hasil.set_pixel(x, y, warna)
	return hasil

# posisi dunia (x, z) -> piksel di gambar peta
func ke_gambar(x: float, z: float) -> Vector2:
	return (Vector2(x, z) / LEBAR_DUNIA + Vector2(0.5, 0.5)) * UKURAN

func panah(kanvas: Control, pusat: Vector2):
	var arah: float = -dunia.pemain.get_node("SpringArm3D").rotation.y  # arah kamera
	var titik := PackedVector2Array()
	for t in [Vector2(0, -11), Vector2(7, 8), Vector2(0, 4), Vector2(-7, 8)]:
		titik.append(pusat + t.rotated(arah))
	kanvas.draw_colored_polygon(titik, Color(1.0, 0.25, 0.2))
	titik.append(titik[0])
	kanvas.draw_polyline(titik, Color.WHITE, 1.5, true)

func tulisan(kanvas: Control, posisi: Vector2, teks: String, ukuran: int):
	var font := ThemeDB.fallback_font
	var p := posisi - Vector2(font.get_string_size(teks, HORIZONTAL_ALIGNMENT_LEFT, -1, ukuran).x / 2.0, 9)
	kanvas.draw_string_outline(font, p, teks, HORIZONTAL_ALIGNMENT_LEFT, -1, ukuran, 5, Color.BLACK)
	kanvas.draw_string(font, p, teks, HORIZONTAL_ALIGNMENT_LEFT, -1, ukuran, Color.WHITE)

func gambar_mini():
	var p: Vector3 = dunia.pemain.position
	var tengah := mini.size / 2.0
	var skala := tengah.x / RADIUS_MINI  # piksel layar per meter
	var rentang := Vector2.ONE * RADIUS_MINI * 2.0 / LEBAR_DUNIA * UKURAN
	mini.draw_rect(Rect2(Vector2.ZERO, mini.size), Color(0.1, 0.22, 0.34))
	mini.draw_texture_rect_region(gambar, Rect2(Vector2.ZERO, mini.size),
		Rect2(ke_gambar(p.x, p.z) - rentang / 2.0, rentang))
	for w in dunia.info.wilayah:
		var q := tengah + Vector2(w[1] - p.x, w[3] - p.z) * skala
		if Rect2(Vector2.ZERO, mini.size).has_point(q):
			mini.draw_circle(q, 5.0, Color(1.0, 0.85, 0.2))
	panah(mini, tengah)
	tulisan(mini, Vector2(tengah.x, 26), "U", 18)
	mini.draw_rect(Rect2(Vector2.ZERO, mini.size), Color.BLACK, false, 3.0)

func gambar_besar():
	var sisi := minf(besar.size.x, besar.size.y) - 60.0
	var kotak := Rect2((besar.size - Vector2.ONE * sisi) / 2.0, Vector2.ONE * sisi)
	besar.draw_rect(Rect2(Vector2.ZERO, besar.size), Color(0, 0, 0, 0.7))
	besar.draw_texture_rect(gambar, kotak, false)
	var ke_layar := func(x: float, z: float) -> Vector2:
		return kotak.position + ke_gambar(x, z) / UKURAN * sisi
	for w in dunia.info.wilayah:
		var q: Vector2 = ke_layar.call(w[1], w[3])
		besar.draw_circle(q, 6.0, Color(1.0, 0.85, 0.2))
		tulisan(besar, q, w[0], 18)
	var p: Vector3 = dunia.pemain.position
	panah(besar, ke_layar.call(p.x, p.z))
	besar.draw_rect(kotak, Color.WHITE, false, 2.0)
	tulisan(besar, Vector2(besar.size.x / 2.0, besar.size.y - 2.0), "Tekan M untuk menutup", 16)

func _unhandled_key_input(event):
	if event.pressed and not event.echo and event.physical_keycode == KEY_M:
		besar.visible = not besar.visible
		mini.visible = not besar.visible

func _process(_delta):
	mini.queue_redraw()
	besar.queue_redraw()
