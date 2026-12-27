extends RefCounted
const M = preload("res://models.gd")
const V = preload("res://visuals.gd")

const NEW := ["icicles", "jaws", "spikeball", "spinner", "cannon"]

static func piece(parent: Node3D, n: String, y: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = M.prop(n)
	mi.position.y = y
	parent.add_child(mi)
	return mi

static func make(world: Node3D, kind: String, z: float, level: int, rng: RandomNumberGenerator) -> Dictionary:
	var root := Node3D.new()
	root.position.z = z
	world.add_child(root)
	var side := 2.4 if rng.randf() < 0.5 else -2.4
	var ev := {"type": "wall", "z": z, "node": root, "kind": kind, "w": 2.4, "spd": 1.0 + mini(level, 15) * 0.07}
	match kind:
		"move":
			ev.w = 3.0
			var box := V.shape(root, M.b(3, 1.5, 0.8), Vector3(0, 0.75, 0), Color("8e24aa"))
			V.hazard(box, 3.0, true)
		"lava":
			ev.w = 4.0
			root.position.x = side
			V.shape(root, M.b(4, 0.08, 3), Vector3(0, 0.05, 0), Color("ff5a00"), true)
			for i in 10:
				var r := piece(root, "rock", 0.0)
				r.scale = Vector3.ONE * 0.45
				r.position = Vector3(-2.0 + (i % 5), 0, -1.6 if i < 5 else 1.6)
		"saw":
			ev.part = piece(root, "saw", 0.9)
		"hammer":
			ev.w = 2.2
			ev.part = piece(root, "hammer", 0.0)
		"spikes":
			ev.w = 3.8
			ev.full = 3.8
			root.position.x = side
			V.shape(world, M.b(4, 0.04, 1.8), Vector3(side, 0.02, z), Color("b71c1c"))
			ev.part = piece(root, "spikes", 0.0)
		"log":
			ev.w = 3.4
			ev.part = piece(root, "log", 0.75)
		"fire":
			ev.w = 4.6
			ev.full = 4.6
			root.position.x = side
			V.shape(root, M.b(4.6, 0.1, 1.6), Vector3(0, 0.05, 0), Color("37474f"))
			var flames := Node3D.new()
			root.add_child(flames)
			for i in 7:
				V.shape(flames, M.cone(0.0, 0.34, 1.8), Vector3((i - 3) * 0.65, 0.9, 0), Color("ff5d00") if i % 2 == 0 else Color("ffc400"), true)
			ev.part = flames
		"mines":
			ev.w = 4.0
			root.position.x = side * 0.7
			var group := Node3D.new()
			root.add_child(group)
			for i in 5:
				var p := Vector3((i - 2) * 0.85, 0.15, 0.7 if i % 2 == 0 else -0.5)
				V.shape(group, M.cone(0.32, 0.42, 0.28), p, Color("263238"))
				V.shape(group, M.ball(0.14, 0.28), p + Vector3(0, 0.22, 0), Color("ff1744"), true)
			ev.part = group
		"axe":
			ev.w = 2.4
			ev.hx = 0.0
			for x in [-4.7, 4.7]:
				V.shape(root, M.b(0.35, 5.4, 0.35), Vector3(x, 2.7, 0), Color("5d4037"))
			V.shape(root, M.b(9.8, 0.4, 0.4), Vector3(0, 5.3, 0), Color("4e342e"))
			var pivot := Node3D.new()
			pivot.position.y = 5.0
			root.add_child(pivot)
			V.shape(pivot, M.b(0.18, 3.6, 0.18), Vector3(0, -1.8, 0), Color("8d6e63"))
			V.shape(pivot, M.b(2.4, 0.9, 0.16), Vector3(0, -3.9, 0), Color("cfd8dc"))
			V.shape(pivot, M.b(2.4, 0.12, 0.2), Vector3(0, -4.4, 0), Color("d50000"), true)
			ev.part = pivot
		"rotor":
			ev.w = 6.4
			V.shape(root, M.cone(0.35, 0.55, 1.1), Vector3(0, 0.55, 0), Color("455a64"))
			var arm := Node3D.new()
			arm.position.y = 0.9
			root.add_child(arm)
			V.shape(arm, M.b(6.4, 0.3, 0.3), Vector3.ZERO, Color("ff6f00"))
			for x in [-3.2, -2.1, 2.1, 3.2]:
				V.shape(arm, M.ball(0.38, 0.76), Vector3(x, 0, 0), Color("b0bec5"))
			ev.part = arm
		"crusher":
			ev.w = 4.0
			ev.full = 4.0
			root.position.x = side
			V.shape(root, M.b(4.0, 0.04, 1.8), Vector3(0, 0.03, 0), Color("3e2723"))
			for x in [-2.2, 2.2]:
				V.shape(root, M.b(0.35, 5.2, 0.5), Vector3(x, 2.6, 0), Color("546e7a"))
			var block := Node3D.new()
			block.position.y = 3.8
			root.add_child(block)
			V.shape(block, M.b(3.9, 1.2, 1.6), Vector3(0, 0.4, 0), Color("78909c"))
			V.shape(block, M.b(4.0, 0.25, 1.7), Vector3(0, 0.9, 0), Color("ffca28"))
			for i in 6:
				var tooth := V.shape(block, M.cone(0.22, 0.0, 0.6), Vector3((i - 2.5) * 0.62, -0.45, 0), Color("eceff1"))
				tooth.position.z = 0.4
			ev.part = block
		"icicles":
			ev.w = 3.8
			ev.full = 3.8
			root.position.x = side
			V.shape(root, M.b(3.8, 0.04, 1.6), Vector3(0, 0.03, 0), Color("0277bd"))
			ev.part = piece(root, "icicles", 4.0)
		"jaws":
			ev.w = 3.8
			ev.full = 3.8
			root.position.x = side
			var group := Node3D.new()
			root.add_child(group)
			ev.part = group
			ev.jaws = []
			for i in 2:
				var holder := Node3D.new()
				holder.rotation.y = PI * i
				group.add_child(holder)
				ev.jaws.append(piece(holder, "jaw", 0.0))
		"spikeball":
			ev.w = 2.4
			ev.part = piece(root, "spikeball", 1.1)
		"spinner":
			ev.w = 3.0
			ev.part = piece(root, "spinner", 0.0)
		"cannon":
			ev.w = 1.8
			ev.hx = 0.0
			ev.dir = signf(side)
			var gun := piece(root, "cannon", 0.0)
			gun.position.x = -5.4 * ev.dir
			gun.rotation.y = 0.0 if side > 0.0 else PI
			var holder := Node3D.new()
			holder.position.y = 0.9
			root.add_child(holder)
			piece(holder, "spikeball", 0.0).scale = Vector3.ONE * 0.6
			ev.part = holder
	return ev

static func tick(ev: Dictionary, t: float, dt: float) -> void:
	var s: float = t * ev.spd + ev.z
	if ev.kind in ["move", "saw", "hammer", "log", "spikeball", "spinner"]:
		ev.node.position.x = sin(s) * 3.0
	match ev.kind:
		"icicles":
			var fall := fposmod(s * 0.45, 1.0) > 0.6
			ev.part.position.y = lerpf(ev.part.position.y, 0.0 if fall else 4.0, minf(1.0, dt * (16.0 if fall else 3.0)))
			ev.w = ev.full if ev.part.position.y < 1.5 else 0.0
		"jaws":
			var shut := fposmod(s * 0.5, 1.0) > 0.6
			for j in ev.jaws:
				j.rotation.x = lerpf(j.rotation.x, -1.45 if shut else 0.0, minf(1.0, dt * 14.0))
			ev.w = ev.full if shut else 0.0
		"spikeball":
			ev.part.rotation.z = -ev.node.position.x
		"spinner":
			ev.part.rotation.y += dt * 8.0
		"cannon":
			ev.hx = lerpf(-4.8, 4.8, fposmod(s * 0.4, 1.0)) * ev.dir
			ev.part.position.x = ev.hx
			ev.part.rotation.z -= dt * 10.0 * ev.dir
		"fire":
			var on := sin(s * 1.5) > -0.1
			ev.w = ev.full if on else 0.0
			ev.part.scale.y = lerpf(ev.part.scale.y, 1.0 + sin(t * 9.0) * 0.15 if on else 0.05, minf(1.0, dt * 12.0))
		"axe":
			var a: float = sin(s * 1.2) * 0.8
			ev.part.rotation.z = a
			ev.hx = sin(a) * 4.0
		"rotor":
			ev.part.rotation.y = s * 1.3
			ev.w = maxf(0.8, 6.4 * absf(cos(s * 1.3)))
		"crusher":
			var down := fposmod(s * 0.45, 1.0) > 0.55
			ev.part.position.y = lerpf(ev.part.position.y, 0.8 if down else 3.8, minf(1.0, dt * (16.0 if down else 4.0)))
			ev.w = ev.full if ev.part.position.y < 2.0 else 0.0
		"saw":
			ev.part.rotation.z -= dt * 9.0
		"hammer":
			ev.part.rotation.z = -cos(s) * 0.25
		"log":
			ev.part.rotation.x += dt * 7.0
		"spikes":
			var up := sin(s * 1.6) > -0.2
			ev.w = ev.full if up else 0.0
			ev.part.position.y = lerpf(ev.part.position.y, 0.0 if up else -1.1, minf(1.0, dt * 14.0))

static func boost(ev: Dictionary, world: Node3D) -> Dictionary:
	if ev.has("part"):
		var k: float = {"saw": 1.3, "hammer": 1.35, "spikes": 1.0, "log": 1.15}.get(ev.kind, 1.0)
		ev.part.scale = Vector3(k, 1.5 if ev.kind == "spikes" else k, k)
		if ev.kind == "saw" or ev.kind == "hammer":
			ev.w *= k
	V.shape(world, M.b(9.6, 0.03, 0.3), Vector3(0, 0.02, ev.z + 1.8), Color("ff1744"), true)
	return ev
