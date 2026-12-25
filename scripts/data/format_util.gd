class_name FormatUtil
extends RefCounted

const SUFFIXES: Array[String] = ["", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc"]


static func format_num(value: float) -> String:
	var neg: bool = value < 0.0
	var v: float = absf(value)
	var prefix: String = "-" if neg else ""
	if v < 1000.0:
		if v == floorf(v) or v >= 100.0:
			return prefix + str(int(roundf(v)))
		return prefix + ("%.1f" % v)
	var tier: int = 0
	while v >= 1000.0 and tier < SUFFIXES.size() - 1:
		v /= 1000.0
		tier += 1
	if v >= 1000.0:
		return prefix + ("%.2e" % absf(value))
	if v >= 100.0:
		return prefix + ("%.0f%s" % [v, SUFFIXES[tier]])
	elif v >= 10.0:
		return prefix + ("%.1f%s" % [v, SUFFIXES[tier]])
	return prefix + ("%.2f%s" % [v, SUFFIXES[tier]])


static func format_pct(value: float) -> String:
	return "%d%%" % int(roundf(value * 100.0))
