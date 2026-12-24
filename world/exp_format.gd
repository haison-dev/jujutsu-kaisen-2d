extends RefCounted

static func compact(amount: float) -> String:
	var unit := 1.0
	var suffix := ""
	if amount >= 999_950_000.0:
		unit = 1_000_000_000.0
		suffix = " tỷ"
	elif amount >= 999_950.0:
		unit = 1_000_000.0
		suffix = " triệu"
	elif amount >= 1_000.0:
		unit = 1_000.0
		suffix = " nghìn"
	var digits := String.num(amount / unit, 2 if suffix.is_empty() else 1)
	if digits.contains("."):
		digits = digits.rstrip("0").trim_suffix(".").replace(".", ",")
	return digits + suffix
