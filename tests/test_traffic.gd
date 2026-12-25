extends SceneTree
## Laesst den Verkehr 10 Minuten lang laufen: keine Zusammenstoesse, keine Staus, freie Fahrbahn.

func _initialize() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	for i in 5:
		await physics_frame
	var traffic = main.traffic
	traffic.set_process(false)
	traffic.player = null
	var failed := 0

	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var probe := BoxShape3D.new()
	probe.size = Vector3(2.0, 1.4, 4.3)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = probe
	query.collision_mask = 1
	var hits: Array[String] = []
	for route in traffic.ROUTES:
		var curve: Curve2D = traffic.make_route(route[0], route[1])
		for k in int(curve.get_baked_length()):
			var p := curve.sample_baked(k)
			var d := (curve.sample_baked(k + 1.3) - curve.sample_baked(k - 1.3)).normalized()
			query.transform = Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.y)), Vector3(p.x, 1.1, p.y))
			if not space.intersect_shape(query, 1).is_empty():
				hits.append("(%.0f, %.0f)" % [p.x, p.y])
	failed += 1 if hits else 0
	print("OK    " if hits.is_empty() else "FEHLER", "  Fahrbahn frei: %d Hindernisse %s" % [hits.size(), hits.slice(0, 12)])

	var distance: Array = traffic.cars.map(func(_c): return 0.0)
	var crashes := 0
	var examples: Array[String] = []
	for step in 18000:
		var before: Array = traffic.cars.map(func(c): return c.node.position)
		traffic.step(1.0 / 30.0)
		for i in traffic.cars.size():
			var a: Node3D = traffic.cars[i].node
			distance[i] += a.position.distance_to(before[i])
			for j in range(i + 1, traffic.cars.size()):
				var b: Node3D = traffic.cars[j].node
				if a.position.distance_to(b.position) > 5.0:
					continue
				var touching := false
				for u in [-1.3, 0.0, 1.3]:
					for v in [-1.3, 0.0, 1.3]:
						if (a.position - a.basis.z * u).distance_to(b.position - b.basis.z * v) < 1.8:
							touching = true
				if touching:
					crashes += 1
					if examples.size() < 5:
						examples.append("t=%.0fs (%.0f, %.0f)" % [step / 30.0, a.position.x, a.position.z])
	failed += 1 if crashes else 0
	print("OK    " if crashes == 0 else "FEHLER", "  Zusammenstoesse: %d %s" % [crashes, examples])
	var slowest: float = distance.min()
	var ok: bool = slowest > 2000.0 and traffic.forced == 0
	failed += 0 if ok else 1
	print("OK    " if ok else "FEHLER", "  %d Autos, langsamstes %.0f m in 10 min, Staus: %d" % [traffic.cars.size(), slowest, traffic.forced])
	print("Fehlgeschlagen: ", failed)
	quit(1 if failed else 0)
