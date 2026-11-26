class_name MathUtils
extends RefCounted

static func percentage(numerator: int, denominator: int) -> float:
	var percentage: float = 0.0
	if denominator != 0:
		percentage = (float(numerator) / denominator) * 100.0
	return percentage
