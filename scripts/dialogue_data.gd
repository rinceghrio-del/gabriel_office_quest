extends RefCounted
# ============================================================
#  MGA TAO SA OPISINA  -  DITO MO PALITAN ANG MGA DIALOGUE
# ============================================================
# - 5 opisina staff (Ynah, Olay, Kathy, Noli, Boss Miguel): sa Opisina lang.
# - 2nd floor (3 kwarto): inuman barkada, si Alas at ang manok, at si Elvis.
# - Bawat tauhan may sariling usapan, at may linya depende sa kwarto.

const INTROS := {
	"ynah": "Uy, si Gabriel! Ako si Ynah, taga-reception. Kung may kailangan ka, dito lang ako palagi.",
	"olay": "Gabriel! Ako si Olay, IT dito. Ako bahala sa modem, WiFi, at sa lahat ng 'i-restart mo lang' moments.",
	"kathy": "Hi Gabriel! Kathy here, HR. Ngiti lang, ha? Bawal ang stress sa opisina... maliban na lang kapag deadline.",
	"noli": "Uy, Gabriel! Noli ako, taga-maintenance. Kung may sira, ako ang tinatawag... o kaya ang electrician.",
	"boss_miguel": "Gabriel! Ako si Boss Miguel. Trabaho muna, pero huwag kalimutang mag-break. Boss pa rin ang nagpapaalala.",
	"jimboy": "Uy, Gabriel! Jimboy. Tara, tagay muna bago tayo maghanap ng gamit. Isang baso lang, promise.",
	"ambida": "Ambida ako. 'Yung inuman, pang-relax lang. Huwag kang mag-alala, kaya pa natin magtrabaho.",
	"toto": "Toto! Dito kami sa gitnang kwarto, nag-iinuman... este, team building.",
	"macmac": "Mac-mac. Isang baso lang ako, promise. Charot.",
	"alas": "Alas ako. Huwag kang maingay, nahihimbing ang manok ko. Panabong 'yan, mamahalin.",
	"elvis": "Elvis... dito lang ako, nakahiga. Nagce-cellphone. Trabaho? Mamaya na, pagkatapos ng video.",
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
	"jimboy": [
		"Isang tagay lang, Gabriel. Para sa team morale.",
		"Ang pulutan namin, mani at chismis. Solid.",
		"Bukas babalik din tayo sa trabaho. Ngayon, inom muna.",
		"Kapag may boss na dumaan, sabihin mo wala kami. Joke lang.",
		"Ang baso, dapat laging may laman. Rule number one.",
	],
	"ambida": [
		"Ang alak dito, hindi nauubos. Ang pasensya ko, medyo.",
		"Kung may gamit kang nakita, itago mo muna. Mamaya na natin hanapin.",
		"Ang mahalaga, magkakasama tayo. At may baso.",
		"Isa pang tagay, tapos titigil na ako. Pangako.",
		"Ang tunay na tropa, hindi nang-iiwan... lalo na kapag may pulutan.",
	],
	"toto": [
		"Toto ako. Huwag mo akong tawaging 'yung lasing, tawagin mo akong 'yung masaya'.",
		"Ang tagay, parang buhay. Isang lunok lang, tapos.",
		"May meeting ba bukas? Wala akong narinig. Wala tayong narinig.",
		"Kung may problema ka, i-share mo. Tapos tagay natin.",
		"Ang gitnang kwarto, laging mainit. Pero masarap ang samahan.",
	],
	"macmac": [
		"Sabihin mo sa akin kung may bagong meme. Importante 'yun.",
		"Ang baso ko, hindi puno. Hindi rin tuyo. Balance.",
		"Kapag tapos na ang inuman, maghanap tayo ng gamit. Deal.",
		"Ang tawag nila sa akin na Mac-mac kasi... mak-mak lang. Wala lang.",
		"Ang alak, parang WiFi. Kailangan ng tamang signal.",
	],
	"alas": [
		"Ang manok ko, walong panalo na. Huwag mo lang siyang titigan nang masama.",
		"Hinihimas ko lang siya para kumalma. Ako rin, kinakabahan para sa laban.",
		"Kapag nanalo siya, libre ang tagay. Kapag natalo... wala tayong usapan.",
		"Ang sabong, parang opisina. Kailangan ng diskarte at timing.",
		"Ang pangalan niya ay... secret. Baka ma-jinx.",
	],
	"elvis": [
		"Nakahiga ako, pero nag-iisip. Malalim na pag-iisip.",
		"Ang tiyan ko, hindi taba. Investment 'yan.",
		"Ilang percent na ang cellphone ko? 12%. Mamaya na ako babangon.",
		"Pwede mo akong kausapin, pero dahan-dahan lang. Nakahiga ako, eh.",
		"Ang pahinga, bahagi rin ng produktibidad. Trust me.",
	],
}

const ROOM_LINES := {
	"lobby": [
		"Ang ganda ng lobby ngayon, 'no? Malinis at maliwanag.",
		"Ang reception area ang unang mukha ng opisina. Kaya dapat presentable.",
	],
	"conference": [
		"Dito nangyayari ang mga 'quick meeting' na tumatagal ng isang oras.",
		"Ang laki ng table, pero kulang pa rin ang upuan.",
	],
	"office": [
		"Tahimik dito kapag walang deadline. Kapag meron, parang palengke.",
		"Ang daming desk, pero ang daming gamit na nawawala. Classic.",
		"Dito kami nagtatrabaho. Huwag kang maingay, nakikinig kami sa radyo.",
		"Lima kami dito sa opisina. Parang isang maliit na pamilya... na may deadline.",
	],
	"warehouse": [
		"Ang daming box dito. Minsan may gamit, minsan alikabok lang.",
		"Ingat sa mga shelf. Bawal ang tumalon dito.",
	],
	"cr1": [
		"CR 'to. Bawal ang chismis... pero sige, ikaw naman.",
		"Ang sabon, dapat laging may laman. Reminder lang.",
	],
	"cr2": [
		"Second floor CR. Mas tahimik, mas presko.",
		"Ang pinto, i-lock mo ha. Basic.",
	],
	"hall_up": [
		"Ang pasilyo 'to. Dito dumadaan ang lahat... kahit 'yung ayaw magtrabaho.",
		"Ang hagdan papuntang 2nd floor, doon sa dulo. Ingat sa pag-akyat.",
	],
	"bed1": [
		"Kwarto 1. Tahimik dito... kapag wala si Alas at ang manok niya.",
		"Dito pumapasok ang hangin sa gabi. Presko.",
	],
	"bed2": [
		"Kwarto 2 ang tambayan. Dito ang tagayan, chismisan, at walang katapusang tawanan.",
		"Ang gitnang kwarto, laging maingay. Pero masaya.",
		"Kung may tagay, may kwento. Kung may kwento, may gulo.",
	],
	"bed3": [
		"Kwarto 3. Dito nagpapahinga ang mga pagod... at si Elvis.",
		"Ang kwartong 'to, parang spa. Mabagal ang oras.",
	],
}


static func get_office_cast() -> Array:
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


static func get_upstairs_cast() -> Dictionary:
	return {
		"bed1": [
			{
				"id": "alas", "name": "Alas",
				"accent": Color(0.6, 0.78, 1.0),
				"shirt": Color(0.24, 0.35, 0.62),
				"pants": Color(0.16, 0.18, 0.24),
				"skin": Color(0.8, 0.62, 0.47),
				"hair": Color(0.07, 0.05, 0.04),
				"hair_style": "short",
				"holding": "rooster",
			},
		],
		"bed2": [
			{
				"id": "jimboy", "name": "Jimboy",
				"accent": Color(1.0, 0.7, 0.35),
				"shirt": Color(0.92, 0.9, 0.82),
				"pants": Color(0.3, 0.3, 0.34),
				"skin": Color(0.78, 0.6, 0.45),
				"hair": Color(0.1, 0.07, 0.05),
				"hair_style": "short",
				"holding": "glass",
			},
			{
				"id": "ambida", "name": "Ambida",
				"accent": Color(0.6, 1.0, 0.6),
				"shirt": Color(0.3, 0.65, 0.4),
				"pants": Color(0.2, 0.22, 0.3),
				"skin": Color(0.85, 0.66, 0.5),
				"hair": Color(0.09, 0.06, 0.05),
				"hair_style": "short",
				"holding": "glass",
			},
			{
				"id": "toto", "name": "Toto",
				"accent": Color(1.0, 0.55, 0.5),
				"shirt": Color(0.78, 0.3, 0.3),
				"pants": Color(0.18, 0.2, 0.26),
				"skin": Color(0.75, 0.56, 0.4),
				"hair": Color(0.1, 0.08, 0.06),
				"hair_style": "short",
				"holding": "glass",
			},
			{
				"id": "macmac", "name": "Mac-mac",
				"accent": Color(1.0, 0.92, 0.5),
				"shirt": Color(0.85, 0.75, 0.3),
				"pants": Color(0.25, 0.25, 0.3),
				"skin": Color(0.86, 0.68, 0.52),
				"hair": Color(0.08, 0.06, 0.05),
				"hair_style": "short",
				"holding": "glass",
			},
		],
		"bed3": [
			{
				"id": "elvis", "name": "Elvis",
				"accent": Color(0.7, 1.0, 0.75),
				"shirt": Color(0.95, 0.95, 0.92),
				"pants": Color(0.35, 0.35, 0.38),
				"skin": Color(0.82, 0.63, 0.48),
				"hair": Color(0.08, 0.07, 0.06),
				"hair_style": "short",
				"pose": "lie", "holding": "phone", "belly": true, "scale": 1.02,
			},
		],
	}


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
