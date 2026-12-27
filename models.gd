extends RefCounted

const RUN := """shader_type spatial;
uniform vec3 tint = vec3(1.0);
void vertex() {
	float s = TIME * 12.0 + float(INSTANCE_ID);
	if (UV.x != 0.0) {
		float a = sin(s) * 0.8 * UV.x;
		float y = VERTEX.y - UV.y;
		float z = VERTEX.z;
		VERTEX.y = UV.y + y * cos(a) - z * sin(a);
		VERTEX.z = y * sin(a) + z * cos(a);
	}
	VERTEX.y += abs(sin(s)) * 0.07;
}
void fragment() {
	ALBEDO = COLOR.rgb * tint;
	ROUGHNESS = 0.6;
}
"""
static var shader: Shader

static func part(d: Dictionary, m: PrimitiveMesh, pos: Vector3, col: Color, swing := 0.0, pivot := 0.0) -> void:
	var a := m.get_mesh_arrays()
	var base: int = d.v.size()
	for i in a[Mesh.ARRAY_VERTEX].size():
		d.v.append(a[Mesh.ARRAY_VERTEX][i] + pos)
		d.n.append(a[Mesh.ARRAY_NORMAL][i])
		d.c.append(col)
		d.u.append(Vector2(swing, pivot))
	for i in a[Mesh.ARRAY_INDEX]:
		d.i.append(base + i)

static func bake(d: Dictionary, mat: Material) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array(d.v)
	a[Mesh.ARRAY_NORMAL] = PackedVector3Array(d.n)
	a[Mesh.ARRAY_COLOR] = PackedColorArray(d.c)
	a[Mesh.ARRAY_TEX_UV] = PackedVector2Array(d.u)
	a[Mesh.ARRAY_INDEX] = PackedInt32Array(d.i)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	mesh.surface_set_material(0, mat)
	return mesh

static func b(x: float, y: float, z: float) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = Vector3(x, y, z)
	return m

static func ball(r: float, h: float, hemi := false, seg := 10, rings := 5) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = h
	m.is_hemisphere = hemi
	m.radial_segments = seg
	m.rings = rings
	return m

static func cone(top: float, bottom: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	m.radial_segments = 8
	m.rings = 1
	return m

static func soldier(team: Color, enemy := false, hero := false) -> ArrayMesh:
	var d := {"v": [], "n": [], "c": [], "u": [], "i": []}
	var dark := team.darkened(0.35)
	var skin := Color("7cb342") if enemy else Color("ffcc99")
	for s in [-1.0, 1.0]:
		part(d, b(0.13, 0.32, 0.14), Vector3(s * 0.1, 0.22, 0), dark, s, 0.38)
		part(d, b(0.15, 0.1, 0.22), Vector3(s * 0.1, 0.05, -0.03), Color("3e2723"), s, 0.38)
		part(d, b(0.1, 0.32, 0.12), Vector3(s * 0.26, 0.56, 0), team, -s, 0.7)
		part(d, ball(0.06, 0.12), Vector3(s * 0.26, 0.38, 0), skin, -s, 0.7)
		part(d, b(0.05, 0.05, 0.03), Vector3(s * 0.07, 0.9, -0.175), Color.BLACK)
		if enemy:
			part(d, cone(0.0, 0.05, 0.18), Vector3(s * 0.13, 1.14, 0), Color.WHITE)
	part(d, b(0.38, 0.36, 0.24), Vector3(0, 0.56, 0), team)
	part(d, b(0.4, 0.07, 0.26), Vector3(0, 0.4, 0), Color("ffd54f"))
	part(d, b(0.24, 0.24, 0.1), Vector3(0, 0.6, 0.17), dark)
	part(d, ball(0.18, 0.36), Vector3(0, 0.9, 0), skin)
	part(d, ball(0.2, 0.2, true), Vector3(0, 0.95, 0), dark)
	if hero:
		part(d, cone(0.15, 0.1, 0.14), Vector3(0, 1.2, 0), Color("ffeb3b"))
		part(d, b(0.36, 0.55, 0.04), Vector3(0, 0.5, 0.25), Color("d32f2f"))
	if shader == null:
		shader = Shader.new()
		shader.code = RUN
	var mat := ShaderMaterial.new()
	mat.shader = shader
	return bake(d, mat)

static func tree() -> ArrayMesh:
	var d := {"v": [], "n": [], "c": [], "u": [], "i": []}
	part(d, cone(0.2, 0.25, 1.0), Vector3(0, 0.5, 0), Color("6d4c41"))
	part(d, cone(0.0, 1.0, 1.4), Vector3(0, 1.6, 0), Color("2e7d32"))
	part(d, cone(0.0, 0.75, 1.2), Vector3(0, 2.4, 0), Color("43a047"))
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	return bake(d, mat)

static var cache := {}

static func glb(n: String) -> Array:
	var s: Node = load("res://%s.glb" % n).instantiate()
	var a: Array = s.find_children("*", "MeshInstance3D", true, false)[0].mesh.surface_get_arrays(0)
	s.free()
	return a

static func mk(a: Array, mat: Material) -> ArrayMesh:
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.surface_set_material(0, mat)
	return m

static func prop(n: String) -> ArrayMesh:
	if not cache.has(n):
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.roughness = 0.75
		if n == "pine":
			mat.albedo_color = Color(1.8, 1.7, 1.5)
		cache[n] = mk(glb(n), mat)
	return cache[n]

static func unit(n: String, flip: bool, tint: Vector3) -> ArrayMesh:
	var a := glb(n)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var nr: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv := PackedVector2Array()
	uv.resize(v.size())
	for i in v.size():
		var p := v[i]
		if flip:
			v[i] = Vector3(-p.x, p.y, -p.z)
			nr[i] = Vector3(-nr[i].x, nr[i].y, -nr[i].z)
			p = v[i]
		if p.y < 0.385:
			uv[i] = Vector2(signf(p.x), 0.38)
		elif absf(p.x) > 0.21 and p.y < 0.64:
			uv[i] = Vector2(-signf(p.x), 0.68)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = nr
	a[Mesh.ARRAY_TEX_UV] = uv
	if shader == null:
		shader = Shader.new()
		shader.code = RUN
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("tint", tint)
	return mk(a, mat)
