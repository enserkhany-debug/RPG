extends Node3D
# hamparan rumput bergoyang, hanya di sekitar pemain

const SEL := 12.0          # ukuran petak (meter)
const JARAK := 30.0        # turunkan kalau FPS drop
const PER_SEL := 150       # turunkan kalau FPS drop

var petak := {}
var mesh: ArrayMesh
var peta: Image
@onready var medan = get_node("../Medan")
@onready var pemain: Node3D = get_node("../CharacterBody3D")

func _ready():
	peta = load("res://Dunia/Splatmap_0_0_0.res")
	mesh = buat_rumpun()
	isi(1000)

func buat_rumpun() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var acak := RandomNumberGenerator.new()
	acak.seed = 3
	for i in 6:
		var a := acak.randf() * TAU
		var dasar := Vector3(acak.randf_range(-0.25, 0.25), 0, acak.randf_range(-0.25, 0.25))
		var lebar := Vector3(cos(a), 0, sin(a)) * 0.035
		var ujung := dasar + Vector3(acak.randf_range(-0.12, 0.12), acak.randf_range(0.25, 0.5), acak.randf_range(-0.12, 0.12))
		for v in [[dasar - lebar, Color(0.10, 0.19, 0.04)], [dasar + lebar, Color(0.10, 0.19, 0.04)], [ujung, Color(0.30, 0.45, 0.10)]]:
			st.set_normal(Vector3.UP)
			st.set_color(v[1])
			st.add_vertex(v[0])
	var hasil := st.commit()
	var bahan := ShaderMaterial.new()
	bahan.shader = load("res://rumput.gdshader")
	hasil.surface_set_material(0, bahan)
	return hasil

# tinggi tanah persis mengikuti mesh medan (titik tiap 4 m)
func tinggi(x: float, z: float) -> float:
	var u := x / 4.0 + 512.0
	var v := z / 4.0 + 512.0
	var i := int(u)
	var j := int(v)
	var a := u - i
	var b := v - j
	var h10: float = medan.h(i * 2 + 2, j * 2)
	var h01: float = medan.h(i * 2, j * 2 + 2)
	if a + b <= 1.0:
		var h00: float = medan.h(i * 2, j * 2)
		return h00 + (h10 - h00) * a + (h01 - h00) * b
	var h11: float = medan.h(i * 2 + 2, j * 2 + 2)
	return h11 + (h01 - h11) * (1.0 - a) + (h10 - h11) * (1.0 - b)

func buat_petak(sel: Vector2i):
	var acak := RandomNumberGenerator.new()
	acak.seed = hash(sel)
	var pusat := Vector3((sel.x + 0.5) * SEL, 0, (sel.y + 0.5) * SEL)
	var daftar := []
	for k in PER_SEL:
		var x := (sel.x + acak.randf()) * SEL
		var z := (sel.y + acak.randf()) * SEL
		var px := clampi(int(x / 2.0) + 1024, 0, 2047)
		var pz := clampi(int(z / 2.0) + 1024, 0, 2047)
		if peta.get_pixel(px, pz).r < 0.6:  # bukan tanah berumput
			continue
		var b := Basis(Vector3.UP, acak.randf() * TAU).scaled(Vector3.ONE * acak.randf_range(0.7, 1.3))
		daftar.append(Transform3D(b, Vector3(x, tinggi(x, z), z) - pusat))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = daftar.size()
	for i in daftar.size():
		mm.set_instance_transform(i, daftar[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.position = pusat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	petak[sel] = node

func isi(maks: int):
	var p := Vector2(pemain.position.x, pemain.position.z)
	for sel in petak.keys():
		if ((Vector2(sel) + Vector2(0.5, 0.5)) * SEL).distance_to(p) > JARAK + SEL:
			petak[sel].queue_free()
			petak.erase(sel)
	var tengah := Vector2i((p / SEL).floor())
	var r := int(JARAK / SEL) + 1
	for x in range(-r, r + 1):
		for y in range(-r, r + 1):
			var sel := tengah + Vector2i(x, y)
			if petak.has(sel) or ((Vector2(sel) + Vector2(0.5, 0.5)) * SEL).distance_to(p) > JARAK:
				continue
			buat_petak(sel)
			maks -= 1
			if maks <= 0:
				return

func _process(_delta):
	isi(1)
