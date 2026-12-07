extends RefCounted
# ============================================================
#  MGA LEVEL  -  DITO MO PALITAN / DAGDAGAN ANG MGA GAMIT
# ============================================================
# Iisa lang ang gusali; ang bawat level ay magkaibang listahan ng gamit.
#
# beacon : true = may dilaw na ilaw sa itaas ng gamit (madali)
# arrow  : true = may arrow na tumuturo sa pinakamalapit na gamit
# items  : listahan ng hahanapin
#   style : modem / adaptor / connector / toolbox / box / cylinder
#   color : (para sa box / cylinder)
#   rooms : saang kwarto pwedeng lumabas (random sa isa sa mga ito)
#           kung walang "rooms", kahit saang kwarto (pati taas)
#
# ROOM IDs:
#   lobby, conference, office, warehouse, cr1   (Ground floor)
#   bed1, bed2, bed3, bed4, cr2                 (2nd floor)

static func get_levels() -> Array:
	return [
		{
			"name": "Hanapin sa Ground Floor",
			"beacon": true, "arrow": true,
			"items": [
				{"name": "Modem", "style": "modem", "rooms": ["office"]},
				{"name": "Adaptor", "style": "adaptor", "rooms": ["cr1"]},
				{"name": "Fiber Optic Connector", "style": "connector", "rooms": ["warehouse"]},
				{"name": "FTTH Install Tools", "style": "toolbox", "rooms": ["conference"]},
			],
		},
		{
			"name": "Hanapin sa Buong Gusali",
			"beacon": false, "arrow": true,
			"items": [
				{"name": "OLT Card", "style": "box", "color": Color(0.1, 0.55, 0.3), "rooms": ["office", "lobby"]},
				{"name": "Splitter 1:8", "style": "box", "color": Color(0.2, 0.4, 0.85), "rooms": ["bed1", "bed2", "bed3", "bed4"]},
				{"name": "Patch Cord", "style": "cylinder", "color": Color(0.95, 0.8, 0.1), "rooms": ["conference"]},
				{"name": "Fiber Cleaver", "style": "toolbox", "rooms": ["warehouse"]},
				{"name": "Power Meter", "style": "box", "color": Color(0.9, 0.35, 0.1), "rooms": ["cr2", "cr1"]},
				{"name": "Cable Tester", "style": "adaptor", "rooms": ["bed3", "bed4", "bed1"]},
			],
		},
		{
			"name": "Lahat ng Kwarto (Mahirap)",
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
