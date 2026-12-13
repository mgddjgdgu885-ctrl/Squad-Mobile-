extends StaticBody3D
class_name Pickup

# kind: "ammo" or "medkit"
var kind := "ammo"

func _ready() -> void:
	collision_layer = 16
	collision_mask = 0
	var sz := Vector3(0.45, 0.28, 0.3)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	bm.material = FX.mat(Color(0.28, 0.33, 0.2) if kind == "ammo" else Color(0.9, 0.9, 0.9), 0.6)
	mi.mesh = bm
	mi.position = Vector3(0, sz.y * 0.5, 0)
	add_child(mi)
	if kind == "medkit":
		for s in [Vector3(0.22, 0.04, 0.06), Vector3(0.06, 0.04, 0.22)]:
			var c := MeshInstance3D.new()
			var cb := BoxMesh.new()
			cb.size = s
			cb.material = FX.unlit(Color(0.85, 0.1, 0.1))
			c.mesh = cb
			c.position = Vector3(0, sz.y + 0.01, 0)
			add_child(c)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	cs.shape = bs
	cs.position = mi.position
	add_child(cs)

func prompt() -> String:
	return "pick" if kind == "ammo" else "use"

func use(p: Node) -> void:
	if kind == "ammo":
		p.call("add_ammo")
	else:
		p.call("heal")
	Sfx.play(p, "click", 0.0, 1.4)
	queue_free()
