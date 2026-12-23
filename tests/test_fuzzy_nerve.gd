extends SceneTree
## Run with:  godot --headless -s tests/test_fuzzy_nerve.gd

var _failed := 0


func _init() -> void:
	var brain := FuzzyNerve.new()

	for i in 101:
		var sum := 0.0
		for degree in FuzzyNerve.fuzzify(i / 100.0):
			sum += degree
		_check(is_equal_approx(sum, 1.0), "memberships sum to 1 at %d%%" % i)

	_check(is_equal_approx(brain.evaluate(1, 1, 0), 90.0), "healthy, crowd, calm is furious")
	_check(is_equal_approx(brain.evaluate(0, 0, 1), 4.0), "dying, alone, horrified is terrified")

	# Each input must always push nerve in the direction a player would expect.
	for a in 11:
		for b in 11:
			for i in 20:
				var x := i / 20.0
				var y := (i + 1) / 20.0
				var p := a / 10.0
				var q := b / 10.0
				_check(brain.evaluate(y, p, q) > brain.evaluate(x, p, q), "more health, more nerve")
				_check(brain.evaluate(p, y, q) > brain.evaluate(p, x, q), "more friends, more nerve")
				_check(brain.evaluate(p, q, y) < brain.evaluate(p, q, x), "more dread, less nerve")

	print("FuzzyNerve: %s" % ("all tests passed" if _failed == 0 else "%d checks failed" % _failed))
	quit(mini(_failed, 1))


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		if _failed <= 10:
			printerr("FAILED: " + what)
