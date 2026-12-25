extends RefCounted
## NovaShop layout math and reveal slot geometry, extracted verbatim from
## nova_shop_screen.gd. Static builders receive the screen instance as `host`.

const CardScript = preload("res://src/apps/novashop/shop_card_3d.gd")

const RAIL_W:= 256.0

static func ensure_layout(host: NovaShopScreen) -> void:
	if not host._layout_dirty and host._layout_size == host.size and not host._layout.is_empty():
		return
	host._layout_dirty = false
	host._layout_size = host.size
	host._pose_dirty = 2
	var scale:= host.get_global_transform_with_canvas().get_scale().x if host.is_inside_tree() else 1.0
	var window:= host.get_viewport().get_final_transform().get_scale().x if host.is_inside_tree() and host.get_viewport() != null else 1.0
	host._stage.resize(host.size, scale * window)
	host._compute_layout()
	if not host._offer_id.is_empty() and host.shop != null:
		var offer: Dictionary = host.shop.offer_of(host._offer_id)
		if not offer.is_empty():
			host._build_constellation(offer)
static func compute_layout(host: NovaShopScreen) -> void:
	var W:= maxf(host.size.x, 2.0)
	var H:= maxf(host.size.y, 2.0)
	var L:= {}
	var D:= 2.1 if host.phone_layout else 2.62
	L["D"] = D
	var unit: float = host._stage.px_per_unit(D)
	var free:= Rect2(0, 0, W, H) if host.phone_layout else Rect2(RAIL_W, 0, W - RAIL_W, H)
	L["free"] = free

	var top:= host._s(250) if host.phone_layout else 110.0
	var bottom:= H - (host._s(330) if host.phone_layout else 200.0)
	var card_h:= minf(W * 0.5 / CardScript.W if host.phone_layout else free.size.x * 0.3 / CardScript.W, (bottom - top) * 0.82)
	card_h = maxf(card_h, host._s(120))
	var cy:= top + (bottom - top) * 0.44
	var cx:= free.get_center().x
	L["front"] = host._stage.at(Vector2(cx, cy), D)
	L["front_px"] = Vector2(cx, cy)
	L["sc"] = card_h / unit
	L["card_h"] = card_h
	L["R"] = (1.5 if host.phone_layout else 2.7) * float(L["sc"])
	L["step"] = 0.42 if host.phone_layout else 0.4
	L["step_px"] = float(L["R"]) * sin(float(L["step"])) * unit

	var big_h:= 0.0
	var big_c:= Vector2.ZERO
	if host.phone_layout:
		big_h = minf(W * 0.78 / CardScript.W, H - host._s(140) - host._s(340))
		big_c = Vector2(W * 0.5, host._s(120) + big_h * 0.5)
	else:
		big_h = minf(H * 0.74, free.size.x * 0.4 / CardScript.W)
		big_c = Vector2(free.position.x + free.size.x * 0.34, H * 0.48)
	L["big"] = host._stage.at(big_c, D - 0.3)
	L["big_sc"] = big_h / host._stage.px_per_unit(D - 0.3)
	L["big_px"] = big_c
	L["big_h"] = big_h

	var rh:= minf(H * 0.4, W * 0.58 / CardScript.W) if host.phone_layout else minf(H * 0.56, W * 0.36 / CardScript.W)
	var rc:= Vector2(W * 0.5, H * (0.4 if host.phone_layout else 0.42))
	L["single"] = host._stage.at(rc, D - 0.25)
	L["single_sc"] = rh / host._stage.px_per_unit(D - 0.25)
	L["single_px"] = rc
	L["single_h"] = rh
	L["from"] = host._stage.at(Vector2(W * 0.5 + host._s(60), rc.y - H * 0.25), D + 9.0)
	host._layout = L
	host._compute_home_layout()
static func compute_home_layout(host: NovaShopScreen) -> void:
	var L:= host._layout
	var W:= maxf(host.size.x, 2.0)
	var H:= maxf(host.size.y, 2.0)
	var free: Rect2 = L["free"]
	var offers:= host._offers()
	var packs: Array = []
	var orbs: Array = []
	for raw in offers:
		var offer: Dictionary = raw
		if host._is_orb(offer):
			orbs.append(str(offer.get("id", "")))
		else:
			packs.append(str(offer.get("id", "")))
	var DH:= 3.2 if host.phone_layout else 3.0
	var unit: float = host._stage.px_per_unit(DH)
	var marks: Dictionary = {}
	var pack_h:= 0.0
	var pack_y:= 0.0
	if host.phone_layout:
		pack_h = minf(W * 0.36, H * 0.19)
		if packs.size() > 1:
			pack_h *= 0.78
		pack_y = host._s(150) + pack_h * 0.5 + host._s(26)
	else:
		pack_h = minf(H * 0.32, free.size.x * 0.24)
		if packs.size() > 1:
			pack_h *= 0.8
		pack_y = 96.0 + pack_h * 0.5 + 16.0
	var pack_w:= pack_h * CardScript.W
	var gap:= maxf(pack_w * 1.7, host._s(150) if host.phone_layout else 180.0)
	for i in packs.size():
		var x:= free.get_center().x + (float(i) - (packs.size() - 1) * 0.5) * gap
		marks[packs[i]] = {"pos": host._stage.at(Vector2(x, pack_y), DH), "scale": pack_h / unit, "orb": false}
	var start:= pack_y + pack_h * 0.5 + host._s(84) if not packs.is_empty() else host._s(170)
	var end:= H - host._s(150) if host.phone_layout else H - 30.0
	if host.phone_layout:
		var n:= maxi(orbs.size(), 1)
		var dy:= (end - start) / float(n)
		var quad:= minf(W * 0.3, dy * 1.5)
		for i in orbs.size():
			var x:= W * (0.29 if i % 2 == 0 else 0.71)
			var y:= start + dy * (i + 0.5) - host._s(18)
			marks[orbs[i]] = {"pos": host._stage.at(Vector2(x, y), DH), "scale": quad / unit, "orb": true}
	else:
		var n2:= maxi(orbs.size(), 1)
		var span:= free.size.x * 0.86
		var stepx:= span / float(n2)
		var quad2:= minf(stepx * 1.2, (end - start) * 0.8)
		var base_y:= start + (end - start) * 0.38
		for i in orbs.size():
			var off:= float(i) - (orbs.size() - 1) * 0.5
			var x2:= free.get_center().x + off * stepx
			var y2:= base_y + off * off * quad2 * 0.06
			marks[orbs[i]] = {"pos": host._stage.at(Vector2(x2, y2), DH), "scale": quad2 / unit, "orb": true}
	L["marks"] = marks
static func mark_pos(host: NovaShopScreen, offer_id: String) -> Vector3:
	var marks: Dictionary = host._layout.get("marks", {})
	if marks.has(offer_id):
		return (marks[offer_id] as Dictionary)["pos"]
	return Vector3(0, 0, -3)
static func fan_slot(host: NovaShopScreen, i: int, n: int) -> Dictionary:
	var W:= host.size.x
	var H:= host.size.y
	var D: float = host._layout["D"]
	var off:= float(i) - (n - 1) * 0.5
	var h:= 0.0
	var step:= 0.0
	var cy:= 0.0
	if host.phone_layout:
		h = minf(W * (0.37 if n >= 5 else 0.44), H * 0.3)
		step = W * (0.142 if n >= 5 else 0.2)
		cy = H * 0.4
	else:
		h = H * (0.4 if n >= 5 else 0.46)
		step = minf(H * (0.235 if n >= 5 else 0.33), (W * 0.86 - h * CardScript.W) / maxf(1.0, n - 1.0))
		cy = H * 0.44
	var unit: float = host._stage.px_per_unit(D)
	var p: Vector3 = host._stage.at(Vector2(W * 0.5 + off * step, cy + off * off * h * 0.03), D + absf(off) * 0.02)
	var rotz:= - off * (0.11 if host.phone_layout else 0.08)
	return {"pos": p, "rotz": rotz, "scale": h / unit}
static func phone_grid(host: NovaShopScreen) -> Dictionary:
	var W:= host.size.x
	var H:= host.size.y
	var gap:= host._s(14)
	var label:= host._s(58)
	var top:= host._s(96) + host._s(70)
	var bottom:= H - host._s(40) - host._s(64) - host._s(36)
	var w_max:= (W - host._s(32) - gap * 2.0) / 3.0
	var h:= minf(w_max / CardScript.W, (bottom - top - label * 2.0 - gap * 2.0) / 2.0)
	var rows_h:= (h + label) * 2.0 + gap

	var head:= host._s(70)
	var tail:= host._s(28) + host._s(64)
	var block:= head + rows_h + tail
	var y0:= maxf(host._s(40), (H - block) * 0.5) + head
	return {"h": h, "w": h * CardScript.W, "gap": gap, "label": label, "y0": y0, "end": y0 + rows_h}
static func grid_slot(host: NovaShopScreen, i: int, n: int) -> Dictionary:
	var W:= host.size.x
	var H:= host.size.y
	var D: float = host._layout["D"]
	var unit: float = host._stage.px_per_unit(D)
	if host.phone_layout:
		var g:= host._phone_grid()
		var h: float = g["h"]
		var step: float = float(g["w"]) + float(g["gap"])
		var row:= 0 if (n < 5 or i < 3) else 1
		var col:= float(i) - 1.0 if row == 0 else (float(i) - 3.5)
		var cy: float = float(g["y0"]) + h * 0.5 + row * (h + float(g["label"]) + float(g["gap"]))
		if n < 5:
			cy = float(g["y0"]) + h * 0.5 + (h + float(g["label"])) * 0.5
		return {"pos": host._stage.at(Vector2(W * 0.5 + col * step, cy), D), "rotz": 0.0, "scale": h / unit}
	var hd:= H * (0.36 if n >= 5 else 0.42)
	var step2:= minf(hd * CardScript.W * 1.3, (W * 0.9 - hd * CardScript.W) / maxf(1.0, n - 1.0))
	var x:= W * 0.5 + (float(i) - (n - 1) * 0.5) * step2
	return {"pos": host._stage.at(Vector2(x, H * 0.43), D), "rotz": 0.0, "scale": hd / unit}
