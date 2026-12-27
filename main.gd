extends Node3D

const Army = preload("res://army.gd")
const SAVE := "user://save.cfg"
const SPEED := 8.0
const V = preload("res://visuals.gd")
const T = preload("res://traps.gd")
var env := Environment.new()
var sun := DirectionalLight3D.new()
var shake := 0.0
var bar := ProgressBar.new()
const Models = preload("res://models.gd")
var best_stars: Dictionary = {}
var crystals := 0
var target := 1

var level := 1
var coins := 0
var bonus := 0
var playing := false
var target_x := 0.0
var events: Array = []
var idx := 0
var trap_n := 0
var fight: Dictionary = {}
var tick := 0.0
var world: Node3D
var army: Army
var tag: Label3D
var cam := Camera3D.new()
var hud := Label.new()
var overlay := CenterContainer.new()
var msg := Label.new()
var play := Button.new()
var upgrade := Button.new()

func _ready() -> void:
	var we := WorldEnvironment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("87ceeb")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.6, 0.65)
	we.environment = env
	add_child(we)
	sun.rotation_degrees = Vector3(-50, -30, 0)
	add_child(sun)
	V.light(env, sun)
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.fov = 50
	cam.rotation_degrees.x = -39
	add_child(cam)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud.position = Vector2(24, 48)
	hud.add_theme_font_size_override("font_size", 30)
	layer.add_child(hud)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(overlay)
	var v := VBoxContainer.new()
	overlay.add_child(v)
	for c in [msg, play, upgrade]:
		c.add_theme_font_size_override("font_size", 48)
		v.add_child(c)
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.add_theme_font_size_override("font_size", 34)
	play.pressed.connect(start)
	upgrade.pressed.connect(buy)
	V.ui(hud, msg, play, upgrade, bar)
	load_game()
	build_level()
	show_menu("CROWD ARMY", "العب")

# ---------- القوائم والحفظ ----------
func show_menu(title: String, action: String) -> void:
	playing = false
	msg.text = "المرحلة %d: %s\n" % [level, V.TH[(level - 1) / 5].name]
	msg.text += "%s\n\nالهدف: استعد البلورات الأربع\nبهزيمة حراسها في المراحل 5 و10 و15 و20\nالبلورات %d/4 | النجوم %d/60" % [title, crystals, total_stars()]
	play.text = action
	refresh_upgrade()
	overlay.show()

func cost() -> int:
	return 100 * (bonus + 1)

func refresh_upgrade() -> void:
	upgrade.text = "جندي إضافي (%d عملة)" % cost()
	upgrade.disabled = coins < cost()

func buy() -> void:
	coins -= cost()
	bonus += 1
	save_game()
	build_level()
	refresh_upgrade()

func start() -> void:
	if idx > 0:
		build_level()
	overlay.hide()
	playing = true

func save_game() -> void:
	var c := ConfigFile.new()
	c.set_value("p", "level", level)
	c.set_value("p", "coins", coins)
	c.set_value("p", "bonus", bonus)
	c.set_value("p", "stars", best_stars)
	c.set_value("p", "crystals", crystals)
	c.save(SAVE)

func load_game() -> void:
	var c := ConfigFile.new()
	if c.load(SAVE) == OK:
		level = c.get_value("p", "level", 1)
		coins = c.get_value("p", "coins", 0)
		bonus = c.get_value("p", "bonus", 0)
		best_stars = c.get_value("p", "stars", {})
		crystals = c.get_value("p", "crystals", 0)
		if crystals == 3 and level < 16:
			level = 16

# ---------- توليد المرحلة ----------
func rand_gate(rng: RandomNumberGenerator, good: bool) -> Array:
	var r := rng.randf()
	if good:
		if r < 0.04:
			return ["×", 3]
		if r < 0.25:
			return ["×", 2]
		return ["+", [5, 10, 20][rng.randi() % 3]]
	if r < 0.45:
		return ["-", [5, 10, 25][rng.randi() % 3] + level * 2]
	if r < 0.8 or level < 4:
		return ["÷", 2]
	return ["÷", 3]

func apply(n: int, g: Array) -> int:
	match g[0]:
		"+": return n + g[1]
		"×": return n * g[1]
		"-": return maxi(n - g[1], 0)
		_: return ceili(float(n) / g[1])

func build_level() -> void:
	if world:
		world.queue_free()
	world = Node3D.new()
	add_child(world)
	events.clear()
	idx = 0
	trap_n = level
	fight = {}
	target_x = 0.0
	cam.position = Vector3(0, 10, 7)
	army = Army.new()
	army.hero = true
	army.count = 1 + bonus
	world.add_child(army)
	tag = text3d(str(army.count), Vector3.ZERO)
	tag.modulate = Color("ffe066")
	tag.no_depth_test = true
	var rng := RandomNumberGenerator.new()
	rng.seed = level * 7919
	var best := army.count # أفضل عدد ممكن، لضمان إمكانية الفوز
	var z := -20.0
	var th: int = (level - 1) / 5
	V.theme(env, sun, th)
	var kinds: Array = ["saw", "fire", "mines", "spikes", "axe", "move", "lava", "rotor", "hammer", "crusher", "log"].slice(0, mini(11, 4 + level))
	if level > 15:
		var nk: String = T.NEW[level - 16]
		kinds = []
		for old in T.NEW.slice(0, level - 16) + ["fire", "axe", "saw", "mines"]:
			kinds.append_array([nk, old])
		trap_n = 0
	for i in 6 + (mini(level, 15) + 2) / 3:
		var a := rand_gate(rng, true)
		var b := rand_gate(rng, i == 0)
		if i > 0 and best > 40 and rng.randf() < 0.08 + level * 0.02:
			a = rand_gate(rng, false)
			b = rand_gate(rng, false)
		if rng.randf() < 0.5:
			var swap := a
			a = b
			b = swap
		add_gates(z, a, b)
		add_trap(kinds, z - 12.0, rng)
		best = maxi(1, maxi(apply(best, a), apply(best, b)))
		z -= 24.0
		if i % 2 == 1:
			var hp := maxi(1, int(best * minf(0.2 + level * 0.025, 0.55)))
			add_enemy(z, hp)
			best = maxi(1, best - hp)
		else:
			add_trap(kinds, z, rng)
		if rng.randf() < 0.3 + level * 0.025:
			add_trap(kinds, z - 12.0, rng)
		else:
			add_rescue(z - 12.0, rng)
		z -= 24.0
	var boss_hp := maxi(1, int(best * minf(0.4 + level * 0.025, 0.75)))
	target = maxi(1, int((best - boss_hp) * 0.8))
	if level % 5 == 0:
		add_boss(z, boss_hp)
		add_crystal(z - 3.0)
	else:
		add_enemy(z, boss_hp, true)
	var road := V.shader_mat(V.ROAD)
	road.set_shader_parameter("tint", V.TH[th].road)
	box(Vector3(10, 0.2, 40 - z), Vector3(0, -0.1, z / 2.0), Color.WHITE).material_override = road
	V.decor(world, z - 8.0, th)
	scenery(z)

func box(size: Vector3, pos: Vector3, col: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	if col.a < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material = mat
	m.mesh = mesh
	m.position = pos
	world.add_child(m)
	return m

func text3d(s: String, pos: Vector3) -> Label3D:
	var l := Label3D.new()
	l.text = s
	l.position = pos
	l.font_size = 96
	l.outline_size = 24
	l.pixel_size = 0.01
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	world.add_child(l)
	return l

func add_gates(z: float, a: Array, b: Array) -> void:
	var nodes := []
	var labels := []
	for i in 2:
		var g: Array = [a, b][i]
		var x := -2.4 if i == 0 else 2.4
		var col := Color("22c55e")
		if g[0] == "-" or g[0] == "÷":
			col = Color("ef4444")
		elif g[0] == "×" and g[1] == 5:
			col = Color("f59e0b")
		nodes.append(V.gate(world, Vector3(x, 0, z), col))
		var l := text3d("%s%d" % [g[0], g[1]], Vector3(x, 1.4, z + 0.4))
		l.font_size = 128
		l.outline_size = 36
		l.outline_modulate = col.darkened(0.7)
		l.render_priority = 2
		l.outline_render_priority = 1
		labels.append(l)
	events.append({"type": "gate", "z": z, "ops": [a, b], "nodes": nodes, "labels": labels})

func add_wall(z: float, moving: bool) -> void:
	var node: MeshInstance3D
	var width := 3.0 if moving else 4.0
	if moving:
		node = box(Vector3(width, 1.5, 0.8), Vector3(0, 0.75, z), Color("8e24aa"))
	else:
		var x := -2.5 if level % 2 == 0 else 2.5
		node = box(Vector3(width, 0.05, 3), Vector3(x, 0.05, z), Color("1a1a1a"))
	V.hazard(node, width, moving)
	events.append({"type": "wall", "z": z, "node": node, "moving": moving, "w": width})

func add_trap(kinds: Array, z: float, rng: RandomNumberGenerator) -> void:
	events.append(T.boost(T.make(world, kinds[trap_n % kinds.size()], z, level, rng), world))
	trap_n += 1

func add_enemy(z: float, hp: int, boss_army := false) -> void:
	var e := Army.new()
	e.color = Color("e53935")
	e.enemy = true
	e.chief = boss_army
	e.count = hp
	e.position.z = z
	world.add_child(e)
	events.append({"type": "enemy", "z": z, "hp": hp, "node": e, "step": ceili(hp / 30.0), "label": text3d(str(hp), Vector3(0, 4.2 if boss_army else 2.5, z))})

func add_boss(z: float, hp: int) -> void:
	var golem: Node3D = load("res://golem.glb").instantiate()
	golem.position.z = z
	golem.scale = Vector3.ONE * 1.4
	world.add_child(golem)
	var parts := [golem]
	events.append({"type": "boss", "z": z, "hp": hp, "parts": parts, "slam": 0.0, "step": ceili(hp / 40.0), "label": text3d(str(hp), Vector3(0, 6.2, z))})

# ---------- اللعب ----------
func _unhandled_input(e: InputEvent) -> void:
	if playing and e is InputEventScreenDrag:
		target_x = clampf(target_x + e.relative.x * 0.018, -4.0, 4.0)

func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.002
	for ev in events:
		if ev.type == "wall":
			T.tick(ev, t, delta)
	shake = move_toward(shake, 0.0, delta * 1.2)
	cam.h_offset = randf_range(-shake, shake)
	if playing:
		var limit := 4.5 - army.half_w()
		army.position.x = lerpf(army.position.x, clampf(target_x, -limit, limit), minf(1.0, 12.0 * delta))
		if fight.is_empty():
			army.position.z -= (SPEED + mini(level, 15) * 0.25) * delta
			check_event()
		else:
			do_fight(delta)
	if idx < events.size() and events[idx].type == "gate":
		for s in 2:
			var g: Array = events[idx].ops[s]
			events[idx].labels[s].text = "%s%d\n= %d" % [g[0], g[1], apply(army.count, g)]
	var r := army.half_w()
	cam.position = cam.position.lerp(Vector3(0, 10 + r * 1.5, army.position.z + 7 + r * 1.2), minf(1.0, 5.0 * delta))
	tag.text = str(army.count)
	tag.position = army.position + Vector3(0, 0.6, army.half_w() * 1.2 + 1.2)
	hud.visible = playing
	bar.visible = playing
	bar.value = 100.0 * idx / maxi(1, events.size())
	hud.text = "الجنود: %d | المرحلة: %d/20 | العملات: %d\nالتقدم: %d%% | 3 نجوم: أنهِ بـ%d" % [army.count, level, coins, idx * 100 / maxi(1, events.size()), target]

func check_event() -> void:
	if idx >= events.size():
		return
	var ev: Dictionary = events[idx]
	var reach := 3.0 if ev.type in ["enemy", "boss"] else 0.0
	if army.position.z > ev.z + reach:
		return
	idx += 1
	match ev.type:
		"gate":
			var before := army.count
			army.count = apply(army.count, ev.ops[0 if army.position.x < 0 else 1])
			popup(army.count - before)
			for n in ev.nodes + ev.labels:
				n.queue_free()
		"wall":
			var w := army.half_w() + 0.2
			var ox: float = ev.get("hx", ev.node.position.x)
			var half: float = ev.w / 2.0
			var overlap := minf(army.position.x + w, ox + half) - maxf(army.position.x - w, ox - half)
			if overlap > 0.0:
				var lost := mini(army.count, ceili(army.count * overlap / (2.0 * w) * minf(0.25 + level * 0.02, 0.5)))
				army.count -= lost
				popup(-lost)
				Input.vibrate_handheld(80)
				if ev.get("kind") == "mines":
					V.burst(world, Vector3(ox, 0.5, ev.z), Color.ORANGE_RED)
					ev.part.hide()
		"rescue":
			if absf(army.position.x - ev.node.position.x) < army.half_w() + 0.8:
				army.count += ev.n
				popup(ev.n)
				ev.node.queue_free()
				ev.label.queue_free()
		_:
			fight = ev
			Input.vibrate_handheld(60)
	if army.count <= 0:
		lose()

func do_fight(delta: float) -> void:
	tick -= delta
	if tick > 0.0:
		return
	tick = 0.05
	shoot(fight)
	var k := mini(fight.step, mini(army.count, fight.hp))
	army.count -= k
	fight.hp -= k
	if fight.type == "boss":
		fight.slam += 0.05
		if fight.slam >= 1.0 and fight.hp > 0: # ضربة الأرض
			fight.slam = 0.0
			army.count -= ceili(army.count * 0.08)
			Input.vibrate_handheld(150)
	else:
		fight.node.count = fight.hp
	fight.label.text = str(fight.hp)
	if army.count <= 0:
		lose()
	elif fight.hp <= 0:
		fight.label.queue_free()
		if fight.type == "boss":
			for p in fight.parts:
				p.queue_free()
		else:
			fight.node.queue_free()
		fight = {}
		if idx >= events.size():
			win()

func win() -> void:
	var st := 3 if army.count >= target else (2 if army.count >= target / 2 else 1)
	var reward := army.count + 50 * level + 50 * st
	var done := level
	coins += reward
	best_stars[done] = maxi(st, best_stars.get(done, 0))
	if done % 5 == 0:
		crystals = maxi(crystals, done / 5)
	level = level % 20 + 1
	save_game()
	beep(880.0, 0.4)
	var title := "حررت الوادي!" if done == 20 else "فزت! نجوم المرحلة: %d/3" % st
	show_menu("%s\nالناجون: %d | +%d عملة" % [title, army.count, reward], "المرحلة التالية")

func lose() -> void:
	fight = {}
	beep(110.0, 0.4)
	show_menu("خسرت المرحلة %d" % level, "أعد المحاولة")

func total_stars() -> int:
	var n := 0
	for k in best_stars:
		n += best_stars[k]
	return n

func add_rescue(z: float, rng: RandomNumberGenerator) -> void:
	var g := Army.new()
	g.count = rng.randi_range(3, 8)
	g.color = Color("26c6da")
	g.position = Vector3(-3.2 if rng.randf() < 0.5 else 3.2, 0, z)
	world.add_child(g)
	var l := text3d("+%d" % g.count, g.position + Vector3(0, 2, 0))
	events.append({"type": "rescue", "z": z, "node": g, "label": l, "n": g.count})

func add_crystal(z: float) -> void:
	var m := MeshInstance3D.new()
	var gem := Models.ball(0.8, 2.4, false, 4, 1)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("00e5ff")
	mat.emission_enabled = true
	mat.emission = Color("00e5ff")
	gem.material = mat
	m.mesh = gem
	m.position = Vector3(0, 8, z)
	world.add_child(m)

func scenery(end_z: float) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var th: int = (level - 1) / 5
	mm.mesh = Models.prop(["pine", "cactus", "deadtree", "pine"][th])
	mm.instance_count = int((30.0 - end_z) / 7.0) * 2
	for i in mm.instance_count:
		var x: float = (8.0 + (i * 7 % 5) * 0.5) * (-1 if i % 2 == 0 else 1)
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(x, 0, 20.0 - (i / 2) * 7.0)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	world.add_child(mi)
	var ground := V.shader_mat(V.GRASS)
	for k in ["g1", "g2", "glow"]:
		ground.set_shader_parameter(k, V.TH[th][k])
	box(Vector3(120, 0.1, 100 - end_z), Vector3(0, -0.3, end_z / 2.0), Color.WHITE).material_override = ground

func popup(d: int) -> void:
	if d < 0:
		shake = 0.35
	var l := text3d("%+d" % d, army.position + Vector3(1.8, 3, -2))
	l.modulate = Color.GREEN if d >= 0 else Color.RED
	l.reparent(army)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", 5.0, 0.7)
	tw.tween_callback(l.queue_free)
	V.burst(world, army.position + Vector3(0, 1, -1), Color.GOLD if d >= 0 else Color.ORANGE_RED)
	beep(880.0 if d >= 0 else 220.0)

func beep(freq: float, dur := 0.12) -> void:
	var data := PackedByteArray()
	var n := int(22050 * dur)
	data.resize(n)
	for i in n:
		data[i] = int(sin(TAU * freq * i / 22050.0) * 50.0 * (1.0 - float(i) / n)) & 255
	var wav := AudioStreamWAV.new()
	wav.mix_rate = 22050
	wav.data = data
	var player := AudioStreamPlayer.new()
	player.stream = wav
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()

func shoot(ev: Dictionary) -> void:
	var from := army.position + Vector3(randf_range(-1, 1) * army.half_w(), 1.6, -0.5)
	var to := Vector3(randf_range(-1, 1), 3.2 if ev.type == "boss" else 1.0, ev.z)
	var b := box(Vector3(0.2, 0.2, 0.8), from, Color("ffee58"))
	var mat: StandardMaterial3D = b.mesh.material
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var tw := b.create_tween()
	tw.tween_property(b, "position", to, 0.18)
	tw.tween_callback(b.queue_free)
