extends RefCounted
# ============================================================
#  MGA LEVEL NG LARO  -  DITO MO PALITAN / DAGDAGAN ANG LEVELS
# ============================================================
# size      : laki ng kwarto (x, z) sa meters
# desk_cols / desk_rows : dami ng mga mesa
# racks     : dami ng server rack sa gilid
# crates    : dami ng kahon na nakakalat
# beacon    : true = may dilaw na ilaw sa itaas ng gamit (madali)
# arrow     : true = may arrow na tumuturo sa pinakamalapit na gamit
# items     : listahan ng hahanapin. style = modem / adaptor /
#             connector / toolbox / box / cylinder
#             (para sa box/cylinder pwede ang "color")

static func get_levels() -> Array:
	return [
		{
			"name": "Reception ng Opisina",
			"size": Vector2(26, 18),
			"floor": Color(0.76, 0.72, 0.64),
			"wall": Color(0.93, 0.94, 0.96),
			"desk_cols": 3, "desk_rows": 2,
			"racks": 0, "crates": 3,
			"beacon": true, "arrow": true,
			"items": [
				{"name": "Modem", "style": "modem"},
				{"name": "Adaptor", "style": "adaptor"},
				{"name": "Fiber Optic Connector", "style": "connector"},
				{"name": "FTTH Install Tools", "style": "toolbox"},
			],
		},
		{
			"name": "Server Room at Bodega",
			"size": Vector2(34, 22),
			"floor": Color(0.55, 0.58, 0.62),
			"wall": Color(0.85, 0.88, 0.92),
			"desk_cols": 4, "desk_rows": 2,
			"racks": 4, "crates": 6,
			"beacon": false, "arrow": true,
			"items": [
				{"name": "OLT Card", "style": "box", "color": Color(0.1, 0.55, 0.3)},
				{"name": "Splitter 1:8", "style": "box", "color": Color(0.2, 0.4, 0.85)},
				{"name": "Patch Cord", "style": "cylinder", "color": Color(0.95, 0.8, 0.1)},
				{"name": "Fiber Cleaver", "style": "toolbox"},
				{"name": "Power Meter", "style": "box", "color": Color(0.9, 0.35, 0.1)},
				{"name": "Cable Tester", "style": "adaptor"},
			],
		},
		{
			"name": "Warehouse ng Technician",
			"size": Vector2(42, 28),
			"floor": Color(0.5, 0.5, 0.48),
			"wall": Color(0.8, 0.82, 0.8),
			"desk_cols": 4, "desk_rows": 3,
			"racks": 6, "crates": 12,
			"beacon": false, "arrow": false,
			"items": [
				{"name": "Drop Cable Roll", "style": "cylinder", "color": Color(0.1, 0.1, 0.1)},
				{"name": "Fusion Splicer", "style": "toolbox"},
				{"name": "Fast Connector", "style": "connector"},
				{"name": "WiFi Router", "style": "modem"},
				{"name": "UPS", "style": "box", "color": Color(0.25, 0.25, 0.3)},
				{"name": "Visual Fault Locator", "style": "cylinder", "color": Color(0.9, 0.1, 0.1)},
				{"name": "ONU", "style": "modem"},
				{"name": "Laptop", "style": "box", "color": Color(0.7, 0.7, 0.75)},
			],
		},
	]
