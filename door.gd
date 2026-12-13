extends StaticBody3D
class_name Door

# Interactive door: hinge at the node origin, slab extends along +X.
var width := 1.3
var is_open := false
var base_yaw := 0.0
var tw: Tween

func _ready() -> void:
	collision_layer = 1 | 16
	collision_mask = 0
	base_yaw = rotation.y
	var sz := Vector3(width, 2.35, 0.08)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	bm.material = FX.mat(Color(0.33, 0.21, 0.11), 0.7)
	mi.mesh = bm
	mi.position = Vector3(width * 0.5, 1.175, 0)
	add_child(mi)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	cs.shape = bs
	cs.position = mi.position
	add_child(cs)
	var h := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.04
	sm.height = 0.08
	sm.material = FX.mat(Color(0.7, 0.6, 0.2), 0.3, 0.8)
	h.mesh = sm
	h.position = Vector3(width - 0.12, 1.05, 0.07)
	add_child(h)

func prompt() -> String:
	return "close" if is_open else "open"

func use(_p: Node) -> void:
	is_open = not is_open
	if tw != null:
		tw.kill()
	tw = create_tween()
	var target: float = base_yaw + (deg_to_rad(-105.0) if is_open else 0.0)
	tw.tween_property(self, "rotation:y", target, 0.35)
	Sfx.play3d(get_parent(), "click", global_position, 2.0, 0.6)
