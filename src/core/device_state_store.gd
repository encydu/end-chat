class_name DeviceStateStore















static func export_table(table: Dictionary) -> Dictionary:
	return table.duplicate(true)

static func import_table(data: Dictionary) -> Dictionary:
	return data.duplicate(true)





static func restore_devices(table: Dictionary, device_ids: Array, incoming: Dictionary) -> Dictionary:
	var result: = table.duplicate(true)
	for device_id in device_ids:
		var key: = str(device_id)
		result.erase(key)
		var candidate: Variant = incoming.get(key, null)
		if typeof(candidate) == TYPE_DICTIONARY:
			result[key] = (candidate as Dictionary).duplicate(true)
	return result

static func forget_devices(table: Dictionary, device_ids: Array) -> Dictionary:
	var result: = table.duplicate(true)
	for device_id in device_ids:
		result.erase(str(device_id))
	return result
