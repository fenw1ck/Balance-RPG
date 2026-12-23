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
