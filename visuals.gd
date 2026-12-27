extends RefCounted

const M = preload("res://models.gd")

const TH := [
	{"name": "الوادي الأخضر", "top": Color("1e90ff"), "hor": Color("bfe9ff"), "sun": Color("fff1d6"), "road": Vector3(1, 1, 1), "g1": Vector3(0.04, 0.2, 0.03), "g2": Vector3(0.13, 0.42, 0.05), "glow": Vector3.ZERO, "wa": Vector3(0.02, 0.2, 0.45), "wb": Vector3(0.45, 0.8, 0.95), "wg": 0.05},
	{"name": "صحراء الرمال", "top": Color("3a8fd6"), "hor": Color("ffdfa8"), "sun": Color("ffdc9c"), "road": Vector3(1.15, 0.85, 0.65), "g1": Vector3(0.5, 0.27, 0.08), "g2": Vector3(0.75, 0.48, 0.18), "glow": Vector3.ZERO, "wa": Vector3(0.0, 0.28, 0.3), "wb": Vector3(0.5, 0.85, 0.75), "wg": 0.05},
	{"name": "أرض الحمم", "top": Color("14081f"), "hor": Color("8a2a1a"), "sun": Color("ffb090"), "road": Vector3(0.5, 0.45, 0.6), "g1": Vector3(0.012, 0.008, 0.012), "g2": Vector3(0.07, 0.035, 0.035), "glow": Vector3(1.6, 0.25, 0.02), "wa": Vector3(0.7, 0.07, 0.0), "wb": Vector3(1.0, 0.65, 0.05), "wg": 1.1},
	{"name": "أرض الجليد", "top": Color("4a7fd9"), "hor": Color("e8f4ff"), "sun": Color("e6f0ff"), "road": Vector3(0.75, 0.95, 1.25), "g1": Vector3(0.45, 0.58, 0.72), "g2": Vector3(0.82, 0.88, 0.95), "glow": Vector3.ZERO, "wa": Vector3(0.03, 0.2, 0.45), "wb": Vector3(0.75, 0.92, 1.0), "wg": 0.1}]

static func theme(env: Environment, sun: DirectionalLight3D, th: int) -> void:
	var sm: ProceduralSkyMaterial = env.sky.sky_material
	sm.sky_top_color = TH[th].top
	sm.sky_horizon_color = TH[th].hor
	sm.ground_horizon_color = TH[th].hor
	sm.ground_bottom_color = TH[th].hor
	env.fog_light_color = TH[th].hor
	sun.light_color = TH[th].sun

const ROAD := """shader_type spatial;
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
uniform vec3 tint = vec3(1.0);
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9, 78.2))) * 43758.5); }
void fragment() {
	vec2 p = vec2(w.x / 1.25, w.z / 0.95);
	p.x += mod(floor(p.y), 2.0) * 0.5;
	vec2 f = fract(p);
	vec2 d = min(f, 1.0 - f);
	vec3 st = mix(vec3(0.38, 0.29, 0.19), vec3(0.66, 0.53, 0.35), h(floor(p)));
	st *= 0.88 + 0.24 * h(floor(w.xz * 14.0));
	vec3 c = mix(vec3(0.12, 0.08, 0.05), st, smoothstep(0.02, 0.12, min(d.x, d.y * 0.8)));
	c *= 1.0 - 0.3 * smoothstep(3.0, 4.3, abs(w.x));
	if (abs(w.x) < 0.09 && mod(w.z, 3.0) < 1.6) c = vec3(0.95, 0.82, 0.4);
	if (mod(w.z, 24.0) < 0.5) c *= 0.55;
	if (abs(w.x) > 4.3) c = mix(vec3(0.85), vec3(0.65, 0.04, 0.03), step(1.0, mod(w.z, 2.0)));
	ALBEDO = c * tint;
	ROUGHNESS = 0.85;
}
"""
const GRASS := """shader_type spatial;
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
uniform vec3 g1;
uniform vec3 g2;
uniform vec3 glow;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9, 78.2))) * 43758.5); }
void fragment() {
	vec2 q = w.xz * 0.6;
	vec2 i = floor(q);
	vec2 f = smoothstep(0.0, 1.0, fract(q));
	float n = mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + 1.0), f.x), f.y);
	ALBEDO = mix(g1, g2, n) * (0.9 + h(floor(w.xz * 9.0)) * 0.2);
	EMISSION = glow * (1.0 - smoothstep(0.0, 0.035, abs(n - 0.5)));
	ROUGHNESS = 1.0;
}
"""
const GATE := """shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix;
uniform vec4 tint : source_color;
void fragment() {
	float edge = pow(abs(UV.x - 0.5) * 2.0, 4.0) + pow(abs(UV.y - 0.5) * 2.0, 4.0);
	float lines = step(0.6, fract(UV.y * 6.0 + TIME * 1.5));
	ALBEDO = tint.rgb + vec3(edge * 0.35 + lines * 0.15);
	ALPHA = clamp(0.4 + lines * 0.12 + edge * 0.4, 0.0, 0.85);
}
"""

static func shader_mat(code: String) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = code
	var m := ShaderMaterial.new()
	m.shader = sh
	return m

static func shape(parent: Node3D, m: PrimitiveMesh, pos: Vector3, col: Color, glow := false) -> MeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.45
	if glow:
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = 0.6
	m.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.position = pos
	parent.add_child(mi)
	return mi

static func light(env: Environment, sun: DirectionalLight3D) -> void:
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("1e90ff")
	sm.sky_horizon_color = Color("bfe9ff")
	sm.ground_bottom_color = Color("bfe9ff")
	sm.ground_horizon_color = Color("bfe9ff")
	var sky := Sky.new()
	sky.sky_material = sm
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_color = Color("b8c8e8")
	env.ambient_light_energy = 0.45
	env.fog_enabled = true
	env.fog_light_color = Color("bfe9ff")
	env.fog_density = 0.003
	env.fog_sky_affect = 0.0
	env.glow_enabled = true
	sun.light_color = Color("fff1d6")
	sun.light_energy = 0.8
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45.0

static func gate(parent: Node3D, pos: Vector3, col: Color) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	var field := QuadMesh.new()
	field.size = Vector2(4.2, 2.6)
	var mat := shader_mat(GATE)
	mat.set_shader_parameter("tint", col)
	field.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = field
	mi.position.y = 1.35
	root.add_child(mi)
	for x in [-2.15, 2.15]:
		shape(root, M.cone(0.16, 0.2, 2.9), Vector3(x, 1.45, 0), col.darkened(0.25))
		shape(root, M.ball(0.28, 0.56), Vector3(x, 3.05, 0), col, true)
		shape(root, M.b(0.6, 0.25, 0.6), Vector3(x, 0.12, 0), Color("eceff1"))
	shape(root, M.b(4.3, 0.45, 0.3), Vector3(0, 2.8, 0), col)
	shape(root, M.b(4.3, 0.1, 0.34), Vector3(0, 3.05, 0), Color.WHITE)
	return root

static func hazard(node: Node3D, width: float, moving: bool) -> void:
	if moving:
		for i in 5:
			shape(node, M.cone(0.0, 0.22, 0.5), Vector3((i - 2) * 0.6, 1.0, 0), Color("eceff1"))
		for y in [-0.45, 0.45]:
			shape(node, M.b(width + 0.05, 0.18, 0.85), Vector3(0, y, 0), Color("ffca28"))
	else:
		shape(node, M.b(width - 0.5, 0.06, 2.5), Vector3(0, 0.02, 0), Color("ff5722"), true)

static func scatter(parent: Node3D, n: String, count: int, x0: float, x1: float, end_z: float, tint := Color.WHITE) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = M.prop(n)
	mm.instance_count = count
	var rng := RandomNumberGenerator.new()
	rng.seed = count + int(x0 * 10.0)
	for i in count:
		var x := rng.randf_range(x0, x1) * (1.0 if i % 2 == 0 else -1.0)
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.3))
		mm.set_instance_transform(i, Transform3D(basis, Vector3(x, -0.2, rng.randf_range(end_z, 15.0))))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	if tint != Color.WHITE:
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.albedo_color = tint
		mi.material_override = mat
	parent.add_child(mi)

static func decor(world: Node3D, end_z: float, th: int) -> void:
	var far := end_z - 40.0
	var sets: Array = [
		[["bush", 90, 7.7, 12], ["flower", 260, 7.5, 10], ["rock", 50, 7.6, 13], ["oak", 36, 9.5, 14], ["house", 16, 11, 16]],
		[["cactus", 70, 7.6, 15], ["rock", 100, 7.6, 14]],
		[["deadtree", 70, 7.6, 15], ["rock", 100, 7.6, 14]],
		[["pine", 80, 8, 15], ["rock", 90, 7.6, 14]]][th]
	for s in sets:
		scatter(world, s[0], s[1], s[2], s[3], end_z)
	scatter(world, "mountain", 28, 30, 46, far, [Color.WHITE, Color(1.7, 1.0, 0.6), Color(0.55, 0.25, 0.3), Color(1.3, 1.5, 1.9)][th])
	var flags := MultiMesh.new()
	flags.transform_format = MultiMesh.TRANSFORM_3D
	flags.mesh = M.prop("banner")
	flags.instance_count = int((10.0 - end_z) / 20.0) * 2
	for i in flags.instance_count:
		var left := i % 2 == 0
		var basis := Basis(Vector3.UP, 0.0 if left else PI)
		flags.set_instance_transform(i, Transform3D(basis, Vector3(-5.15 if left else 5.15, 0, -(i / 2) * 20.0)))
	var fl := MultiMeshInstance3D.new()
	fl.multimesh = flags
	world.add_child(fl)
	var length := 20.0 - end_z
	moat(world, th, length)
	for x in [-4.95, 4.95]:
		shape(world, M.b(0.14, 0.14, length), Vector3(x, 0.6, 20.0 - length / 2.0), Color.WHITE)
		var tw := MeshInstance3D.new()
		tw.mesh = M.prop("tower")
		tw.position = Vector3(x * 1.6, 0, end_z)
		world.add_child(tw)
	shape(world, M.b(11.0, 0.8, 0.8), Vector3(0, 6.0, end_z), Color("b0bec5"))
	var post := M.cone(0.14, 0.18, 0.7)
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color("1565c0")
	post.material = pm
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = post
	mm.instance_count = int(length / 4.0) * 2
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(-4.95 if i % 2 == 0 else 4.95, 0.35, 20.0 - (i >> 1) * 4.0)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	world.add_child(mi)

static func burst(parent: Node3D, pos: Vector3, col: Color) -> void:
	var p := CPUParticles3D.new()
	var m := M.b(0.16, 0.16, 0.16)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material = mat
	p.mesh = m
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 40
	p.lifetime = 0.8
	p.direction = Vector3.UP
	p.spread = 60.0
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 9.0
	p.position = pos
	parent.add_child(p)
	p.emitting = true
	parent.get_tree().create_timer(1.2).timeout.connect(p.queue_free)

static func flat(col: Color, margin := 24, radius := 28) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(margin)
	s.border_width_bottom = margin / 3
	s.border_color = col.darkened(0.4)
	return s

static func ui(hud: Label, msg: Label, play: Button, upgrade: Button, bar: ProgressBar) -> void:
	hud.add_theme_stylebox_override("normal", flat(Color(0.05, 0.1, 0.25, 0.8)))
	msg.add_theme_stylebox_override("normal", flat(Color(0.05, 0.1, 0.25, 0.9)))
	for pair in [[play, Color("16a34a")], [upgrade, Color("d97706")]]:
		var btn: Button = pair[0]
		for state in ["normal", "hover", "pressed"]:
			btn.add_theme_stylebox_override(state, flat(pair[1]))
		btn.add_theme_stylebox_override("disabled", flat(Color("64748b")))
		btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	msg.get_parent().add_theme_constant_override("separation", 24)
	bar.show_percentage = false
	bar.position = Vector2(24, 195)
	bar.size = Vector2(672, 22)
	bar.add_theme_stylebox_override("background", flat(Color(0, 0, 0, 0.45), 0, 11))
	bar.add_theme_stylebox_override("fill", flat(Color("facc15"), 0, 11))
	hud.get_parent().add_child(bar)

const WATER := """shader_type spatial;
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
uniform vec3 a;
uniform vec3 b;
uniform float glow;
void fragment() {
	float n = sin(w.z * 1.7 + TIME * 2.0 + sin(w.x * 3.0)) * sin(w.x * 2.3 - TIME + w.z * 0.6);
	vec3 c = mix(a, b, smoothstep(0.45, 0.85, n));
	ALBEDO = c;
	EMISSION = c * glow;
	ROUGHNESS = 0.25;
}
"""

static func moat(world: Node3D, th: int, length: float) -> void:
	var mid := 20.0 - length / 2.0
	var mat := shader_mat(WATER)
	mat.set_shader_parameter("a", TH[th].wa)
	mat.set_shader_parameter("b", TH[th].wb)
	mat.set_shader_parameter("glow", TH[th].wg)
	for x in [-6.2, 6.2]:
		var water := shape(world, M.b(1.8, 0.1, length), Vector3(x, -0.2, mid), Color.WHITE)
		water.material_override = mat
		for dx in [-1.0, 1.0]:
			shape(world, M.b(0.25, 0.35, length), Vector3(x + dx, -0.1, mid), Color("78716c"))
	for i in int(length / 12.0):
		for x in [-5.2, 5.2]:
			var p := Vector3(x, 0.65, 14.0 - i * 12.0)
			shape(world, M.b(0.42, 1.3, 0.42), p, Color("57534e"))
			shape(world, M.ball(0.24, 0.6), p + Vector3(0, 0.9, 0), Color("ff8f00"), true)
