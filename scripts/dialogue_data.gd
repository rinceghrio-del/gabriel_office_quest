extends RefCounted
# ============================================================
#  MGA TAO SA OPISINA  -  DITO MO PALITAN ANG MGA DIALOGUE
# ============================================================
# Bawat tauhan ay may sariling usapan, at may espesyal na linya
# depende sa kwarto kung saan siya nakatayo.

const INTROS := {
	"ynah": "Uy, si Gabriel! Ako si Ynah, taga-reception. Kung may kailangan ka, dito lang ako palagi.",
	"olay": "Gabriel! Ako si Olay, IT dito. Ako bahala sa modem, WiFi, at sa lahat ng 'i-restart mo lang' moments.",
	"kathy": "Hi Gabriel! Kathy here, HR. Ngiti lang, ha? Bawal ang stress sa opisina... maliban na lang kapag deadline.",
	"noli": "Uy, Gabriel! Noli ako, taga-maintenance. Kung may sira, ako ang tinatawag... o kaya ang electrician.",
	"boss_miguel": "Gabriel! Ako si Boss Miguel. Trabaho muna, pero huwag kalimutang mag-break. Boss pa rin ang nagpapaalala.",
}

const NPC_LINES := {
	"ynah": [
		"Ang daming bisita ngayon. Buti nandito ka, may kausap naman ako.",
		"Nakita mo ba 'yung modem? Parang kanina lang nandoon 'yun sa opisina.",
		"Kapag may delivery, ako muna ang tatanggap. Bawal ang tamad.",
		"Ang galing mo maghanap ng gamit, ah. Puwede ka nang maging staff.",
		"Ang reception ang unang mukha ng opisina. Kaya lagi akong naka-smile.",
	],
	"olay": [
		"Fiber optic? Paborito ko 'yan. Isang maling bend lang, goodbye signal.",
		"Try mo i-restart. Kapag hindi gumana, restart ulit. Classic IT.",
		"Ang bilis ng internet kanina, tapos biglang... wala. Normal day sa opisina.",
		"Kung may nakita kang connector, akin 'yun. Charot lang.",
		"Ang tawag ko sa splitter: hati-hati pero patas.",
	],
	"kathy": [
		"Na-submit mo na ba ang report? Charing. HR lang ako, hindi nanay.",
		"Breaktime sa 3pm. Utos ni Boss... este, suggestion ko lang.",
		"Ang importante, masaya ang team. At bayad ang overtime.",
		"May bagong memo: bawal ang stress. Effective immediately.",
		"Gabriel, 'yung ID mo, suot mo lagi ha. Safety first.",
	],
	"noli": [
		"Ako ang nag-aayos ng mga ilaw. Kaya kapag madilim, ako ang sisihin.",
		"Ang toolbox na 'yan, pinaghirapan ko 'yan. Ingatan mo.",
		"Kung may tumutulo, hindi 'yan ambon. Ibig sabihin, may leak.",
		"Ang warehouse, parang maze. Buti na lang may flashlight ako.",
		"Tulungan mo ako magbuhat mamaya, may bagong delivery.",
	],
	"boss_miguel": [
		"Magandang umaga! Kamusta ang trabaho? Aksyon, hindi puro plano.",
		"Ang goal natin ngayon: matapos ang lahat bago mag-5pm. Kaya natin 'to.",
		"Kung may problema, sabihin mo agad. Huwag mong itago sa drawer.",
		"Ang team na maayos ang komunikasyon, panalo. Ganoon tayo.",
		"Mag-coffee break muna tayo. Utos ng boss. Ako 'yun.",
	],
}

const ROOM_LINES := {
	"lobby": [
		"Ang ganda ng lobby ngayon, 'no? Malinis at maliwanag.",
		"Dito ako madalas mag-hi sa mga bisita. Smile lang.",
		"Ang reception area ang unang mukha ng opisina. Kaya dapat presentable.",
	],
	"conference": [
		"May meeting mamaya. Huwag kalimutang magdala ng notebook... at kape.",
		"Ang laki ng table, pero kulang pa rin ang upuan.",
		"Dito nangyayari ang mga 'quick meeting' na tumatagal ng isang oras.",
	],
	"office": [
		"Tahimik dito kapag walang deadline. Kapag meron, parang palengke.",
		"Ang daming desk, pero ang daming gamit na nawawala. Classic.",
		"Dito ako nagtatrabaho. Huwag kang maingay, nakikinig ako sa radyo.",
	],
	"warehouse": [
		"Ang daming box dito. Minsan may gamit, minsan alikabok lang.",
		"Dito nakatago ang mga spare. Kapag may sira, dito una ang tingin.",
		"Ingat sa mga shelf. Bawal ang tumalon dito.",
	],
	"cr1": [
		"CR 'to. Bawal ang chismis... pero sige, ikaw naman.",
		"Kung may tumutulo, si Noli ang tawagan. Hindi ako marunong mag-plumbing.",
		"Ang sabon, dapat laging may laman. Reminder lang.",
	],
	"cr2": [
		"Second floor CR. Mas tahimik, mas presko.",
		"Dito nagtatago ang mga ayaw mag-meeting. Secret lang natin.",
		"Ang pinto, i-lock mo ha. Basic.",
	],
	"hall_up": [
		"Ang pasilyo 'to. Dito dumadaan ang lahat... kahit 'yung ayaw magtrabaho.",
		"Ang hagdan papuntang 2nd floor, doon sa dulo. Ingat sa pag-akyat.",
		"Masarap tumambay dito kapag break. View ng lobby, libre.",
	],
	"bed1": [
		"Kwarto 1. Dito natutulog ang night shift. Silence please.",
		"Ang unan dito, parang ulap. Charot.",
	],
	"bed2": [
		"Kwarto 2. May alarm dito na hindi tumutunog... o natutulog lang talaga.",
		"Pinakamalapit 'to sa hagdan. Kaya laging may dumadaan.",
	],
	"bed3": [
		"Kwarto 3. Dito nagpapahinga ang mga galing sa field.",
		"Kapag pagod ka, pwede kang humiga dito. Bawal lang ang snore.",
	],
	"bed4": [
		"Kwarto 4. Pinakatahimik kasi pinakamalayo sa lahat.",
		"Ang kama dito, tested na. Sarap ng tulog.",
	],
}


static func get_roster() -> Array:
	return [
		{
			"id": "ynah", "name": "Ynah",
			"accent": Color(1.0, 0.65, 0.8),
			"shirt": Color(0.95, 0.58, 0.68),
			"pants": Color(0.3, 0.22, 0.32),
			"skin": Color(0.93, 0.78, 0.66),
			"hair": Color(0.2, 0.11, 0.08),
			"hair_style": "long", "skirt": true,
		},
		{
			"id": "olay", "name": "Olay",
			"accent": Color(0.45, 0.95, 0.9),
			"shirt": Color(0.18, 0.62, 0.6),
			"pants": Color(0.14, 0.17, 0.24),
			"skin": Color(0.8, 0.62, 0.47),
			"hair": Color(0.09, 0.06, 0.05),
			"hair_style": "bun", "skirt": true,
		},
		{
			"id": "kathy", "name": "Kathy",
			"accent": Color(1.0, 0.86, 0.45),
			"shirt": Color(0.95, 0.76, 0.3),
			"pants": Color(0.24, 0.22, 0.3),
			"skin": Color(0.9, 0.74, 0.6),
			"hair": Color(0.12, 0.09, 0.07),
			"hair_style": "long", "skirt": true,
		},
		{
			"id": "noli", "name": "Noli",
			"accent": Color(0.55, 0.75, 1.0),
			"shirt": Color(0.18, 0.35, 0.65),
			"pants": Color(0.17, 0.2, 0.27),
			"skin": Color(0.74, 0.55, 0.4),
			"hair": Color(0.07, 0.05, 0.04),
			"hair_style": "short", "cap": true,
		},
		{
			"id": "boss_miguel", "name": "Boss Miguel",
			"accent": Color(1.0, 0.8, 0.25),
			"shirt": Color(0.16, 0.18, 0.24),
			"pants": Color(0.12, 0.13, 0.17),
			"skin": Color(0.88, 0.7, 0.55),
			"hair": Color(0.1, 0.08, 0.07),
			"hair_style": "short", "tie": true, "glasses": true, "scale": 1.06,
		},
	]


static func get_lines(npc_id: String, room_id: String, first_time: bool, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	if first_time and INTROS.has(npc_id):
		out.append(INTROS[npc_id])

	var pool: Array = NPC_LINES.get(npc_id, ["Kumusta ka naman dito?"])
	out.append(pool[rng.randi() % pool.size()])

	var room_pool: Array = ROOM_LINES.get(room_id, [])
	if not room_pool.is_empty():
		out.append(room_pool[rng.randi() % room_pool.size()])

	if not first_time and rng.randf() < 0.45:
		var extra: String = pool[rng.randi() % pool.size()]
		if extra != out[out.size() - 1]:
			out.append(extra)
	return out
