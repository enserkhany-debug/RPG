@tool
extends Node3D
# mewarnai bangunan jadi tema Ousia (cahaya): dinding putih, atap emas

const WARNA := {
	"MI_Plaster": Color(0.95, 0.93, 0.86),
	"MI_Brick": Color(0.82, 0.8, 0.74),
	"MI_UnevenBrick": Color(0.82, 0.8, 0.74),
	"MI_RockTrim": Color(0.88, 0.86, 0.8),
	"MI_RoundTiles": Color(0.93, 0.7, 0.22),
	"MI_WoodTrim": Color(0.72, 0.56, 0.28),
	"MI_WoodTrim_Wear": Color(0.72, 0.56, 0.28),
}

func _ready():
	var simpan := {}
	for mi in find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var asli = mi.mesh.surface_get_material(i)
			if asli == null:
				continue
			var nama: String = asli.resource_name
			if not simpan.has(nama):
				var baru: StandardMaterial3D = null
				if WARNA.has(nama):
					baru = asli.duplicate()
					baru.albedo_texture = null
					baru.albedo_color = WARNA[nama]
					if nama == "MI_RoundTiles":
						baru.metallic = 0.4
						baru.roughness = 0.45
				elif nama == "MI_WindowGlass":
					baru = asli.duplicate()
					baru.emission_enabled = true
					baru.emission = Color(1.0, 0.85, 0.45)
					baru.emission_energy_multiplier = 1.5
				simpan[nama] = baru
			if simpan[nama]:
				mi.set_surface_override_material(i, simpan[nama])
