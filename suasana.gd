extends Node3D
# kunang-kunang di malam hari, mengikuti pemain

const JUMLAH := 120
const LUAS := 40.0  # meter

@onready var dunia = get_parent()
var node := MultiMeshInstance3D.new()

func _ready():
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
void vertex() {
	float n = float(INSTANCE_ID);
	vec3 gerak = vec3(sin(TIME * 0.5 + n), sin(TIME * 0.9 + n * 2.0) * 0.4, cos(TIME * 0.4 + n * 3.0));
	vec3 pusat = MODEL_MATRIX[3].xyz + gerak;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(1,0,0,0), vec4(0,1,0,0), vec4(0,0,1,0), vec4(pusat, 1));
	COLOR.a = max(0.0, sin(TIME * 2.0 + n * 7.0));
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(0.8, 1.0, 0.3) * 1.5;
	ALPHA = smoothstep(1.0, 0.0, r) * COLOR.a;
}
"""
	var bahan := ShaderMaterial.new()
	bahan.shader = shader
	var titik := QuadMesh.new()
	titik.size = Vector2(0.16, 0.16)
	titik.material = bahan

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = titik
	mm.instance_count = JUMLAH
	var acak := RandomNumberGenerator.new()
	acak.seed = 5
	for i in JUMLAH:
		var p := Vector3(acak.randf_range(-0.5, 0.5) * LUAS, acak.randf_range(0.4, 2.5), acak.randf_range(-0.5, 0.5) * LUAS)
		mm.set_instance_transform(i, Transform3D(Basis(), p))
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

func _process(_delta):
	node.visible = dunia.jam < 5.5 or dunia.jam > 18.3
	var p: Vector3 = dunia.pemain.position
	# pindah hanya kalau pemain sudah jauh, supaya tidak ikut menempel
	if node.position.distance_to(p) > LUAS * 0.3:
		node.position = p
