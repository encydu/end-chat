extends RefCounted

static func is_phone() -> bool:
	return Engine.has_meta("ec_phone_mode") and bool(Engine.get_meta("ec_phone_mode"))
