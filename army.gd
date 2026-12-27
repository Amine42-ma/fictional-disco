extends MultiMeshInstance3D

const Models = preload("res://models.gd")
const MAX_VISIBLE := 300
var count := 1
var color := Color("1e88e5")
var hero := false
var enemy := false
var leader: Node3D
var chief := false
var shown := -1

func _ready() -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = Models.unit("grunt" if enemy else "soldier", not enemy, Vector3.ONE if enemy or color == Color("1e88e5") else Vector3(0.7, 1.8, 1.3))
	multimesh.instance_count = MAX_VISIBLE
	if hero or chief:
		leader = load("res://%s.glb" % ("hero" if hero else "chief")).instantiate()
		leader.rotation.y = PI if hero else 0.0
		leader.scale = Vector3.ONE * (1.25 if hero else 1.5)
		add_child(leader)

func full_radius() -> float:
	return 0.36 * sqrt(float(clampi(count, 1, MAX_VISIBLE)))

func half_w() -> float:
	return minf(full_radius(), 2.4)

func _process(_delta: float) -> void:
	if leader:
		leader.position.y = absf(sin(Time.get_ticks_msec() * 0.008)) * 0.1
	if count == shown:
		return
	shown = count
	var off := 4 if leader else 0
	var n := clampi(count - (1 if leader else 0), 0, MAX_VISIBLE)
	var squash := half_w() / full_radius()
	if leader:
		leader.visible = count > 0
	multimesh.visible_instance_count = n
	for i in n:
		var r := 0.36 * sqrt(float(i + off))
		var a: float = i * 2.39996
		multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3(cos(a) * r * squash, 0, sin(a) * r / sqrt(squash))))
