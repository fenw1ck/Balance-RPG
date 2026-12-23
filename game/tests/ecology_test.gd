extends SceneTree
## Headless check: godot --headless --path game -s tests/ecology_test.gd
## The ecosystems at work (docs/ecosystems.md): every zone of the sheet's Ecology tab holds steady at its
## baselines; the owner's cascade follows a cull (fewer wolves: more moose, less streamside willow, warmer
## water, fewer fish), heals as the wolves breed back, and encounters follow what's left. Saved and loaded.
var fails: Array = []


func ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails.append(what)


func _pieces(z: String) -> Array:
	var adj := {}
	for k in Ecology.counts[z]:
		var s: Dictionary = Ecology.species[z][k]
		for x in s.prey + s.preds:
			adj[k] = adj.get(k, []) + [x]
			adj[x] = adj.get(x, []) + [k]
	var seen := {}
	var sizes := []
	for k in Ecology.counts[z]:
		if seen.has(k):
			continue
		var stack := [k]
		var n := 0
		while not stack.is_empty():
			var u = stack.pop_back()
			if seen.has(u):
				continue
			seen[u] = true
			n += 1
			stack.append_array(adj.get(u, []))
		sizes.append(n)
	return sizes


func _initialize():
	Ecology.loaded = false
	Ecology.ensure_loaded()
	ok(Ecology.zones().size() >= 12, "every zone of the Ecology tab (%d)" % Ecology.zones().size())
	ok(Ecology.base("N Arctic", "Gray wolf") == 60.0 and Ecology.base("N Arctic", "Moose") == 300.0, "N Arctic baselines: 60 wolves, 300 moose")
	Ecology.step(112)
	var drift := 0.0
	for z in Ecology.counts:
		for k in Ecology.counts[z]:
			drift = maxf(drift, absf(Ecology.counts[z][k] / Ecology.base(z, k) - 1.0))
	ok(drift < 0.001, "left alone, every zone holds at balance for a year (largest drift %.4f)" % drift)
	ok(is_equal_approx(Ecology.water_temp("N Arctic"), 10.0), "streams at 10 °C with the banks shaded")
	# the whole zone is one web: every wild species linked to the rest by what it eats or what eats it
	for z in Ecology.zones():
		var pieces := _pieces(z)
		ok(pieces.size() == 1, "%s: all %d wild species in one web (pieces: %s)" % [z, Ecology.counts[z].size(), str(pieces)])
	# stable: shaken by up to 30%, every zone works its way back toward balance (no runaways, nothing lost)
	var rs := RandomNumberGenerator.new()
	rs.seed = 1
	for z in Ecology.zones():
		for k in Ecology.counts[z]:
			Ecology.counts[z][k] = Ecology.base(z, k) * rs.randf_range(0.7, 1.3)
	Ecology.step(112 * 5)
	var worst := 0.0
	var lost := 0
	for z in Ecology.counts:
		for k in Ecology.counts[z]:
			worst = maxf(worst, absf(Ecology.counts[z][k] / Ecology.base(z, k) - 1.0))
			lost += 1 if Ecology.counts[z][k] == 0.0 else 0
	ok(worst < 0.25 and lost == 0, "shaken by 30%%, every zone settles back (furthest off after five years: %d%%, none lost)" % int(worst * 100))
	# disruptable: halve a zone's predators and most of the zone moves
	for z in Ecology.zones():
		Ecology.reset()
		var pick: Array = Ecology.counts[z].keys().filter(func(k): return float(Ecology.species[z][k].row.level) >= 3.0 and Ecology.species[z][k].row["class"] != "Fish")
		for k in pick:
			Ecology.counts[z][k] *= 0.5
		var moved := {}
		for d in 336:
			Ecology.step()
			for k in Ecology.counts[z]:
				if not k in pick and absf(Ecology.abundance(z, k) - 1.0) > 0.05:
					moved[k] = true
		ok(pick.is_empty() or moved.size() >= 5, "%s: half its predators gone moves %d other species" % [z, moved.size()])
	Ecology.reset()
	# the owner's example: 30 of the 60 wolves killed
	Ecology.take("N Arctic", "Gray wolf", 30)
	var w0 := Ecology.weight("N Arctic", "Gray wolf")
	ok(is_equal_approx(w0, 0.08 * 0.5), "half the wolves: met half as often (rare × 0.5)")
	var peak_moose := 0.0
	var low_willow := 1.0
	var low_char := 1.0
	var hot := 0.0
	var trace := []
	for day in 336:
		Ecology.step()
		peak_moose = maxf(peak_moose, Ecology.abundance("N Arctic", "Moose"))
		low_willow = minf(low_willow, Ecology.abundance("N Arctic", "feltleaf willow"))
		low_char = minf(low_char, Ecology.abundance("N Arctic", "Char"))
		hot = maxf(hot, Ecology.water_temp("N Arctic"))
		if day % 56 == 55:
			trace.append("day %d: wolves %d, moose %d, willow %d, water %.1f, char %d" % [day + 1, Ecology.count("N Arctic", "Gray wolf"),
				Ecology.count("N Arctic", "Moose"), Ecology.count("N Arctic", "feltleaf willow"), Ecology.water_temp("N Arctic"), Ecology.count("N Arctic", "Char")])
	for t in trace:
		print("     " + t)
	ok(peak_moose > 1.1, "more moose (peak %+d%%)" % int((peak_moose - 1.0) * 100))
	ok(low_willow < 0.95, "less streamside willow (low %+d%%)" % int((low_willow - 1.0) * 100))
	ok(hot > 10.5, "warmer streams (up to %.1f °C)" % hot)
	ok(low_char < 0.95, "fewer char (low %+d%%)" % int((low_char - 1.0) * 100))
	ok(Ecology.count("N Arctic", "Gray wolf") > 31.0, "the wolves breed back (%d after three years)" % Ecology.count("N Arctic", "Gray wolf"))
	# encounters follow what's left; gone is gone
	var r := RandomNumberGenerator.new()
	r.seed = 4
	Ecology.take("S Arctic", "Guanaco", 99999)
	var seen := {}
	for i in 400:
		var p := Ecology.pick("S Arctic", ["Guanaco", "Darwin's fox"], r)
		seen[p] = seen.get(p, 0) + 1
	ok(not seen.has("Guanaco") and seen.get("Darwin's fox", 0) == 400, "a species hunted out is never met again")
	ok(Ecology.weight("S Arctic", "Not a species") == 1.0, "anything the web doesn't track keeps its usual chance")
	var saved := Ecology.pack()
	Ecology.reset()
	ok(Ecology.abundance("S Arctic", "Guanaco") == 1.0, "a new game starts at balance")
	Ecology.unpack(saved)
	ok(Ecology.count("S Arctic", "Guanaco") == 0.0 and Ecology.count("N Arctic", "Gray wolf") > 31.0, "a save's counts come back")
	print("ecology: %d failed" % fails.size())
	quit(1 if fails.size() > 0 else 0)
