extends Node3D

@export var dialog: Array[String] = [
	"Halo, pendatang!",
	"Hutan di luar desa berbahaya.",
	"Hati-hati ya."
]

var teks := Label3D.new()
var urutan := -1
var e_ditekan := false

func _ready():
	var badan := MeshInstance3D.new()
	badan.mesh = CapsuleMesh.new()
	badan.position.y = 1
	add_child(badan)

	teks.position.y = 2.6
	teks.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	teks.font_size = 48
	add_child(teks)

func _process(_delta):
	var pemain: Node3D = get_node("../CharacterBody3D")
	var dekat := global_position.distance_to(pemain.global_position) < 3.0
	var e := Input.is_physical_key_pressed(KEY_E)

	if not dekat:
		urutan = -1
	elif e and not e_ditekan:
		urutan = (urutan + 1) % dialog.size()
	e_ditekan = e

	if not dekat:
		teks.text = ""
	elif urutan < 0:
		teks.text = "[E] Bicara"
	else:
		teks.text = dialog[urutan]
