class_name EnemyAI
extends RefCounted
## Einfache Gegner-KI: prüft alle erreichbaren Felder und alle möglichen Ziele,
## bewertet jeden Angriff und wählt den besten. Ohne Ziel läuft sie auf die
## nächste feindliche Einheit zu (außer im Modus "wache").


static func plan(b, u: Unit) -> Dictionary:
	var reach: Dictionary = b.compute_reach(u)
	var options: Array = [{}]
	for ab_id in u.abilities:
		var ab: Dictionary = Data.abilities.get(ab_id, {}).duplicate()
		ab["id"] = ab_id
		# Blutmagie nur, wenn danach genug Leben übrig bleibt
		if u.hp > int(ab.get("lp_kosten", 0)) * 2 + 2:
			options.append(ab)
	var foes: Array = b.foes_of(u)
	# Anführer achten darauf, wie viele Feinde sie danach angreifen können.
	var threat: Dictionary = _threat_map(b, foes) if u.is_leader else {}
	var best := {"score": -1.0e9, "cell": u.cell, "target": null, "ability": {}, "reach": reach}
	for c in reach.cells:
		var ter: Dictionary = b.terrain(c)
		for opt in options:
			var src: Dictionary = opt if not opt.is_empty() else u.weapon
			for f in foes:
				var dist := CombatRules.distance(c, f.cell)
				if not CombatRules.in_range(src, dist):
					continue
				var fc := CombatRules.forecast(u, ter, f, b.terrain(f.cell), opt, dist)
				var score := _score(u, f, fc, opt)
				score += float(ter.get("ausweichen", 0)) * 0.05 - float(reach.dist[c]) * 0.01
				score -= float(threat.get(c, 0)) * 4.0
				if score > best.score:
					best = {"score": score, "cell": c, "target": f, "ability": opt, "reach": reach}
	if best.target != null:
		return best
	if u.ai_mode == "wache":
		return best
	# Kein Ziel erreichbar: auf den nächsten Feind zugehen
	var dmap: Dictionary = b.distance_map(foes.map(func(f: Unit) -> Vector2i: return f.cell))
	var best_d := 1.0e9
	for c in reach.cells:
		var d := float(dmap.get(c, 999)) - float(b.terrain(c).get("ausweichen", 0)) * 0.01
		d += float(threat.get(c, 0)) * 3.0
		if d < best_d:
			best_d = d
			best.cell = c
	return best


## Zählt für jedes Feld, wie viele Feinde es im nächsten Zug angreifen könnten.
static func _threat_map(b, foes: Array) -> Dictionary:
	var threat := {}
	for f in foes:
		var hit := {}
		for c in b.compute_reach(f).cells:
			for y in b.height:
				for x in b.width:
					var t := Vector2i(x, y)
					if not hit.has(t) and CombatRules.in_range(f.weapon, CombatRules.distance(c, t)):
						hit[t] = true
		for t in hit:
			threat[t] = int(threat.get(t, 0)) + 1
	return threat


static func _score(u: Unit, target: Unit, fc: Dictionary, ability: Dictionary) -> float:
	var a: Dictionary = fc.atk
	var expected := float(a.damage * a.hits) * float(a.hit) / 100.0
	var score := expected
	if a.damage * a.hits >= target.hp:
		score += 25.0 * float(a.hit) / 100.0
	if fc.def.get("can_counter", false):
		var d: Dictionary = fc.def
		score -= float(d.damage * d.hits) * float(d.hit) / 100.0 * 0.6
	if target.is_leader:
		score += 6.0
	elif target.guest:
		score += 3.0
	score -= float(ability.get("lp_kosten", 0)) * 0.8
	if expected <= 0.0:
		score -= 100.0
	return score
