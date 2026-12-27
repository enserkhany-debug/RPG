extends Control

const TUJUAN := "res://Dunia.tscn"

var bar := ProgressBar.new()
var waktu := 0.0

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var latar := ColorRect.new()
	latar.color = Color.BLACK
	add_child(latar)
	latar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var logo := Label.new()
	logo.text = "ENSER PRODUCTION"
	logo.add_theme_font_size_override("font_size", 64)
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	logo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(logo)
	logo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	logo.modulate.a = 0.0
	create_tween().tween_property(logo, "modulate:a", 1.0, 1.0)

	bar.custom_minimum_size = Vector2(400, 24)
	add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 80)

	ResourceLoader.load_threaded_request(TUJUAN)

func _process(delta):
	waktu += delta
	var proses := []
	var status := ResourceLoader.load_threaded_get_status(TUJUAN, proses)
	if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		bar.value = proses[0] * 100.0
	elif status == ResourceLoader.THREAD_LOAD_LOADED:
		bar.value = 100.0
		if waktu > 2.5:  # logo tampil minimal 2,5 detik
			set_process(false)
			get_tree().change_scene_to_packed(ResourceLoader.load_threaded_get(TUJUAN))
