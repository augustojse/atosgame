class_name TestCase
extends RefCounted
## Base class for tests. Methods that start with "test_" run; they can await.

var tree: SceneTree
var failures: Array[String] = []


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func check_eq(actual: Variant, expected: Variant, message: String) -> void:
	check(actual == expected, "%s: expected %s, got %s" % [message, expected, actual])


func check_near(actual: float, expected: float, tolerance: float, message: String) -> void:
	check(absf(actual - expected) <= tolerance,
			"%s: expected %f +/- %f, got %f" % [message, expected, tolerance, actual])


func frames(count: int) -> void:
	for i in count:
		await tree.physics_frame
