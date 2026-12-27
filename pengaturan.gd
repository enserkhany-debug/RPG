extends Node

const FILE := "user://setting.cfg"

@onready var dunia = get_parent()

var panel := PanelContainer.new()
var tulisan := Label.new()
var slider := HSlider.new()

func _ready():
	var ui := CanvasLayer.new()
	add_child(ui)
	ui.add_child(panel)
	var kotak := VBoxContainer.new()
	panel.add_child(kotak)
	kotak.add_child(tulisan)

	slider.min_value = 80
	slider.max_value = 400
	slider.step = 20
	slider.custom_minimum_size = Vector2(300, 30)
	kotak.add_child(slider)

	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	panel.hide()

	var cfg := ConfigFile.new()
	cfg.load(FILE)
	slider.value = cfg.get_value("grafik", "jarak", dunia.jarak_pandang)
	tulisan.text = "Jarak pandang: %d m" % slider.value
	terapkan()

	slider.value_changed.connect(func(v): tulisan.text = "Jarak pandang: %d m" % v)
	slider.drag_ended.connect(func(_berubah): terapkan())

func terapkan():
	var j := slider.value
	dunia.jarak_pandang = j
	dunia.env.fog_depth_begin = j * 0.45
	dunia.env.fog_depth_end = j * 1.6
	get_viewport().get_camera_3d().far = j * 1.8

	# susun ulang pohon dengan jarak baru
	for node in dunia.tampil.values():
		node.queue_free()
	dunia.tampil.clear()
	dunia.perbarui_blok(1000)

	var cfg := ConfigFile.new()
	cfg.set_value("grafik", "jarak", j)
	cfg.save(FILE)

func _input(event):
	if event.is_action_pressed("ui_cancel"):
		panel.visible = not panel.visible
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if panel.visible else Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()

func _unhandled_input(event):
	if panel.visible and event is InputEventMouseMotion:
		get_viewport().set_input_as_handled()  # kamera diam saat menu terbuka
