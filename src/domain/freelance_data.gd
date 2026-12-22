class_name FreelanceData



















const FIRST_NAMES: = [
	"Amélie", "Clara", "Sophie", "Léa", "Camille", "Julie", "Manon", "Inès", 
	"Nora", "Emma", "Sarah", "Chloé", "Lucie", "Anaïs", "Elsa", "Marion", 
	"Céline", "Iris", "Maya", "Yasmine", "Alice", "Louise", "Jeanne", "Margaux", 
	"Pauline", "Charlotte", "Océane", "Mathilde", "Agathe", "Coralie", 
	"Delphine", "Éloïse", "Fanny", "Gaëlle", "Hélène", "Justine", "Laetitia", 
	"Morgane", "Noémie", "Ophélie", "Sandrine", "Valentine", "Adèle", 
	"Bérénice", "Capucine", "Estelle", "Flavie", "Garance", "Léonie", "Maëlle", 
	"Solène", "Aurore", "Clémence", "Sixtine", "Apolline", "Roxane", "Séverine", 
	"Amandine", "Bérangère", "Lisa", "Lucas", "Hugo", "Théo", "Antoine", 
	"Julien", "Maxime", "Raphaël", "Nicolas", "Adrien", "Damien", "Bastien", 
	"Yanis", "Rémi", "Olivier", "Fabien", "Mathis", "Kevin", "Simon", "Victor", 
	"Élias", "Arthur", "Baptiste", "Clément", "Corentin", "Dorian", "Enzo", 
	"Florian", "Gabriel", "Guillaume", "Jérémy", "Loïc", "Ludovic", "Marius", 
	"Nathan", "Quentin", "Romain", "Sébastien", "Thibault", "Tristan", 
	"Vincent", "Aurélien", "Grégoire", "Étienne", "Benoît", "Cédric", "Xavier", 
	"Alban", "Armand", "Marco", "Diego", "Elena", "Beatriz", "Pedro", "Tomas", 
	"Sofia", "Lorenzo", "Giulia", "Matteo", "Chiara", "Alessandro", "Francesca", 
	"Paolo", "Valentina", "Ricardo", "Joana", "Rafael", "Carmen", "Javier", 
	"Lucia", "Miguel", "Rocio", "Alvaro", "Nuria", "Bruno", "Silvia", 
	"Emanuele", "Martina", "Duarte", "Lars", "Ingrid", "Anja", "Freya", "Sven", 
	"Astrid", "Nils", "Katarzyna", "Piotr", "Magda", "Jakub", "Ewa", "Milan", 
	"Petra", "Tomasz", "Hanna", "Erik", "Johan", "Marit", "Kasper", "Sanne", 
	"Bram", "Lotte", "Nienke", "Klara", "Jonas", "Greta", "Felix", "Lena", 
	"Matthias", "Annika", "Henrik", "Sigrid", "Wouter", "Maarten", "Karim", 
	"Nadia", "Omar", "Layla", "Rania", "Tarek", "Amina", "Samir", "Leila", 
	"Bilal", "Salma", "Hicham", "Farah", "Youssef", "Dounia", "Mehdi", "Sana", 
	"Anouar", "Imane", "Nabil", "Soraya", "Rachid", "Yousra", "Adel", "Kenji", 
	"Mei", "Hana", "Wei", "Aiko", "Haruto", "Yuki", "Sora", "Jin", "Minji", 
	"Jisoo", "Daeun", "Ravi", "Priya", "Anika", "Arjun", "Neha", "Rohan", 
	"Divya", "Sanjay", "Linh", "Minh", "Thao", "Duc", "Ayumi", "Ren", "Chen", 
	"Ji-woo", "Dmitri", "Katya", "Ivan", "Olga", "Nikolai", "Vera", "Sergei", 
	"Ludmila", "Mila", "Boris", "Anton", "Irina", "Amara", "Kwame", "Zola", 
	"Thabo", "Aisha", "Kofi", "Nia", "Malik", "Ayanna", "Sekou", "Fatou", 
	"Ibrahim", "Adaeze", "Camila", "Mateo", "Valeria", "Santiago", "Isabela", 
	"Emilio", "Renata", "Andrés", "Paloma", "Tiago", 
]

const LAST_NAMES: = [
	"Martin", "Bernard", "Dubois", "Thomas", "Robert", "Petit", "Durand", 
	"Leroy", "Moreau", "Simon", "Laurent", "Lefèvre", "Michel", "Garcia", 
	"David", "Bertrand", "Roux", "Vincent", "Fournier", "Morel", "Girard", 
	"André", "Mercier", "Blanc", "Guérin", "Boyer", "Chevalier", "Duval", 
	"Renard", "Fontaine", "Lambert", "Fabre", "Rousseau", "Barbier", "Marchand", 
	"Dumont", "Aubert", "Charpentier", "Meunier", "Deschamps", "Gaillard", 
	"Perrin", "Colin", "Leclerc", "Poirier", "Brun", "Noël", "Rey", "Berger", 
	"Fleury", "Carpentier", "Delaunay", "Rossi", "Conti", "Ferrari", "Bianchi", 
	"Romano", "Costa", "Silva", "Santos", "Almeida", "Ribeiro", "Esposito", 
	"Ricci", "Marino", "Greco", "Bruno", "Gallo", "Fontana", "Serra", "Barbosa", 
	"Carvalho", "Pereira", "Teixeira", "Müller", "Schneider", "Weber", 
	"Fischer", "Becker", "Hoffmann", "Novak", "Kowalski", "Nowak", "Dvořák", 
	"Wagner", "Schulz", "Braun", "Krüger", "Hartmann", "Werner", "Lehmann", 
	"Kaiser", "Zimmermann", "Vogel", "Wójcik", "Kamiński", "Lewandowski", 
	"Zieliński", "Szymański", "Malý", "Beneš", "Horák", "Marek", "Nakamura", 
	"Tanaka", "Satō", "Kim", "Park", "Chen", "Wang", "Haddad", "Nasser", 
	"Okonkwo", "Yamamoto", "Watanabe", "Kobayashi", "Fujita", "Hayashi", 
	"Ishikawa", "Choi", "Jeong", "Kang", "Yoon", "Zhang", "Liu", "Huang", "Xu", 
	"Nguyen", "Tran", "Pham", "Vo", "Singh", "Sharma", "Patel", "Kapoor", 
	"Mehta", "Iyer", "Reddy", "Ivanov", "Petrov", "Sokolov", "Volkov", "Popov", 
	"Morozov", "Novikov", "Fedorov", "Orlov", "Kuznetsov", "Andersson", 
	"Larsson", "Nilsson", "Olsen", "Hansen", "Berg", "Lindqvist", "Dahl", 
	"Haugen", "Eriksen", "Jansen", "Visser", "Bakker", "Smit", "Meijer", 
	"Hendriks", "Vermeulen", "Kok", "Vandenberg", "Mulder", "Benali", "Cherif", 
	"Mansouri", "Zerouali", "Bouchard", "Khalil", "Farouk", "Rahmani", "Saidi", 
	"Toure", "Diallo", "Camara", "Sow", "Ndiaye", "Keita", "Traoré", "Sissoko", 
	"Fernández", "Gómez", "Rodríguez", "Álvarez", "Molina", "Navarro", "Ortega", 
	"Ramos", "Castillo", "Vargas", "Delgado", "Guzmán", "Herrera", "Peña", 
	"Aguilar", "Cabrera", "Salazar", "Rios", "Mendoza", "Palacios", "O'Brien", 
	"Murphy", "Kelly", "Walsh", "Byrne", "Doyle", "Quinn", "Fitzgerald", 
	"Clarke", "Hughes", "Wright", "Baker", "Turner", "Hall", "Ward", "Cooper", 
	"Foster", "Bennett", "Harper", "Sullivan", "Whitfield", "Ashworth", 
	"Radcliffe", "Ellison", "Sinclair", "Marlowe", "Pennington", "Hargreaves", 
	"Chandler", "Winslow", "Stratton", 
]




const COLOR_ORDER: = [
	"crimson", "coral", "amber", "gold", "olive", "emerald", "mint", "teal", 
	"sky", "cobalt", "indigo", "violet", "magenta", "rose", "charcoal", "sand", 
]

const COLORS: = {
	"crimson": {"label": "Crimson", "color": Color(0.851, 0.196, 0.271, 1.0)}, 
	"coral": {"label": "Coral", "color": Color(1.0, 0.435, 0.361, 1.0)}, 
	"amber": {"label": "Amber", "color": Color(0.965, 0.596, 0.129, 1.0)}, 
	"gold": {"label": "Gold", "color": Color(0.898, 0.769, 0.259, 1.0)}, 
	"olive": {"label": "Olive", "color": Color(0.502, 0.573, 0.239, 1.0)}, 
	"emerald": {"label": "Emerald", "color": Color(0.114, 0.671, 0.408, 1.0)}, 
	"mint": {"label": "Mint", "color": Color(0.443, 0.855, 0.686, 1.0)}, 
	"teal": {"label": "Teal", "color": Color(0.086, 0.596, 0.62, 1.0)}, 
	"sky": {"label": "Sky", "color": Color(0.322, 0.702, 0.941, 1.0)}, 
	"cobalt": {"label": "Cobalt", "color": Color(0.145, 0.361, 0.812, 1.0)}, 
	"indigo": {"label": "Indigo", "color": Color(0.325, 0.267, 0.671, 1.0)}, 
	"violet": {"label": "Violet", "color": Color(0.588, 0.365, 0.898, 1.0)}, 
	"magenta": {"label": "Magenta", "color": Color(0.839, 0.243, 0.612, 1.0)}, 
	"rose": {"label": "Rose", "color": Color(0.945, 0.482, 0.643, 1.0)}, 
	"charcoal": {"label": "Charcoal", "color": Color(0.196, 0.212, 0.243, 1.0)}, 
	"sand": {"label": "Sand", "color": Color(0.902, 0.827, 0.71, 1.0)}, 
}

const CATEGORY_ORDER: = ["restaurant", "tech", "music", "fashion", "realestate", "adult"]





const CATEGORIES: = {
	"restaurant": {
		"label": "Restaurant", 
		"accent": Color(0.965, 0.545, 0.196, 1.0), 
		"prefixes": [
			"Maison", "Bistro", "Trattoria", "Brasserie", "Osteria", "Cantina", 
			"Table", "Comptoir", "Grill", "Kitchen", "Taverna", "Auberge", "Épicerie", 
			"Marmite", "Fourneau", "Braise", "Cocotte", "Ardoise", "Guinguette", 
			"Buvette", "Cuisine", "Rôtisserie", "Chaudron", "Zinc", "Piano", 
			"Coquille", "Vigneron", "Potager", "Terroir", "Faubourg", "Halle", 
			"Bouchon", "Pergola", "Poêlon", "Cellier", "Gourmandise", "Fournil", 
			"Alcôve", "Ribote", "Estaminet", 
		], 
		"suffixes": [
			"Marceau", "Ferrand", "Solène", "Ambrosia", "Bellini", "Novara", "Sorel", 
			"Delmas", "Vaudois", "Lombard", "Castille", "Ravello", "Montclair", 
			"Beaumont", "Serrano", "Aubrac", "Valmont", "Cortina", "Rivoli", 
			"Bellecour", "Salers", "Andalou", "Verdon", "Tramonti", "Ostende", 
			"Perrault", 
		], 
		"briefs": [
			"We reopen next month and the old site is embarrassing. People need to see the room, the menu and the phone number without hunting for them.", 
			"Everything happens on the phone now — bookings, takeaway, everything. I want something warm that makes people hungry before they read a word.", 
			"Our chef changed and the whole menu with him. The site has to feel like the new place, not the one from six years ago.", 
			"Two rooms, one kitchen, and a queue outside on Fridays. I need a site that says that without me having to write it.", 
			"Small budget, clear need: a page that makes someone book a table in under a minute.", 
		], 
		"headers": [
			{"id": "menu_bar", "name": "Menu bar", "kind": "split", "note": "Logo on the left, menu links on the right."}, 
			{"id": "warm_banner", "name": "Warm banner", "kind": "banner", "note": "Wide photo band with the booking button on top."}, 
			{"id": "plate_center", "name": "Plated centre", "kind": "centered", "note": "Logo centred, links underneath, symmetrical."}, 
			{"id": "hours_strip", "name": "Hours strip", "kind": "stacked", "note": "Thin opening-hours strip above the main bar."}, 
			{"id": "quiet_top", "name": "Quiet top", "kind": "minimal", "note": "Almost nothing: name, three links, a hairline."}, 
		], 
		"sections": [
			{"id": "menu_grid", "name": "Menu grid", "kind": "grid", "note": "Dishes in a tidy grid with prices."}, 
			{"id": "dish_hero", "name": "Dish hero", "kind": "hero", "note": "One big plate, a short sentence, a button."}, 
			{"id": "course_list", "name": "Course list", "kind": "list", "note": "Starters, mains, desserts, one under the other."}, 
			{"id": "room_gallery", "name": "Room gallery", "kind": "gallery", "note": "Photos of the room and the kitchen."}, 
			{"id": "table_book", "name": "Booking panel", "kind": "columns", "note": "Three columns: hours, table booking, takeaway."}, 
		], 
		"footers": [
			{"id": "address_map", "name": "Address map", "kind": "map", "note": "Map block with the address beside it."}, 
			{"id": "hours_columns", "name": "Hours columns", "kind": "columns", "note": "Four columns: hours, contact, legal, social."}, 
			{"id": "thin_line", "name": "Thin line", "kind": "minimal", "note": "One line, phone number, copyright."}, 
			{"id": "table_alert", "name": "Table alert", "kind": "newsletter", "note": "Email field to hear about special evenings."}, 
			{"id": "social_plate", "name": "Social plate", "kind": "social", "note": "Centred logo with the social icons."}, 
		], 
		"logos": [
			{"id": "fork_round", "name": "Round seal", "shape": "circle", "mark": "fork"}, 
			{"id": "plate_ring", "name": "Plate ring", "shape": "ring", "mark": "dot"}, 
			{"id": "chef_shield", "name": "Chef crest", "shape": "shield", "mark": "leaf"}, 
			{"id": "knife_diamond", "name": "Cut diamond", "shape": "diamond", "mark": "bar"}, 
			{"id": "steam_wave", "name": "Steam mark", "shape": "wave", "mark": "wave"}, 
		], 
	}, 
	"tech": {
		"label": "Technology", 
		"accent": Color(0.322, 0.702, 0.941, 1.0), 
		"prefixes": [
			"Nexo", "Vantix", "Corelab", "Byteworks", "Helio", "Quantel", "Northbit", 
			"Orbital", "Cypher", "Datalis", "Fluxio", "Kernel", "Zenith", "Axiom", 
			"Neutron", "Vector", "Lumen", "Prisma", "Cobalt", "Stratos", "Vertex", 
			"Nimbus", "Cascad", "Ionos", "Pylon", "Bitforge", "Aureon", "Skylark", 
			"Tesserae", "Cognito", "Halcyon", "Perigee", "Meridian", "Solvent", 
			"Rankmind", "Quarklab", "Photon", "Silica", "Trellis", "Beacon", 
		], 
		"suffixes": [
			"Systems", "Labs", "Dynamics", "Cloud", "Digital", "Works", "Analytics", 
			"Robotics", "Networks", "Compute", "Interactive", "Technologies", 
			"Studio", "Engine", "Platform", "Ventures", "Research", "Automation", 
			"Infrastructure", "Solutions", "Collective", "Group", "Machines", 
			"Intelligence", "Software", "Devices", 
		], 
		"briefs": [
			"We raised a seed round and the site still looks like a student project. It has to hold up in front of investors.", 
			"Our product is hard to explain in one sentence. The site has to do it for us, with structure rather than adjectives.", 
			"Enterprise clients land on this page before a call. It needs to look like a company that will still exist in five years.", 
			"We ship an API. Developers want the docs link and the pricing, in that order, without scrolling for a minute.", 
			"Rebrand after the merger. Two logos became one, and nothing on the site reflects it yet.", 
		], 
		"headers": [
			{"id": "product_nav", "name": "Product nav", "kind": "split", "note": "Logo, product links, a sign-in button."}, 
			{"id": "gradient_top", "name": "Gradient top", "kind": "overlay", "note": "Colour gradient with the nav floating over it."}, 
			{"id": "status_strip", "name": "Status strip", "kind": "stacked", "note": "Release banner above the navigation bar."}, 
			{"id": "console_bar", "name": "Console bar", "kind": "minimal", "note": "Monospaced, tight, developer-facing."}, 
			{"id": "launch_banner", "name": "Launch banner", "kind": "banner", "note": "Full-width block announcing the product."}, 
		], 
		"sections": [
			{"id": "feature_grid", "name": "Feature grid", "kind": "grid", "note": "Six capability cards in a grid."}, 
			{"id": "product_hero", "name": "Product hero", "kind": "hero", "note": "Screenshot on the right, promise on the left."}, 
			{"id": "pricing_table", "name": "Pricing table", "kind": "table", "note": "Plans side by side with a highlighted tier."}, 
			{"id": "pillar_columns", "name": "Three pillars", "kind": "columns", "note": "Three columns: speed, security, scale."}, 
			{"id": "logo_wall", "name": "Client wall", "kind": "carousel", "note": "Customer logos sliding across."}, 
		], 
		"footers": [
			{"id": "site_columns", "name": "Sitemap columns", "kind": "columns", "note": "Product, company, docs, legal."}, 
			{"id": "status_line", "name": "Status line", "kind": "minimal", "note": "One line with the uptime dot."}, 
			{"id": "changelog_sub", "name": "Changelog signup", "kind": "newsletter", "note": "Email field for release notes."}, 
			{"id": "big_mark", "name": "Oversized mark", "kind": "big", "note": "Huge logotype with links beneath."}, 
			{"id": "social_dev", "name": "Dev socials", "kind": "social", "note": "Centred, with the repository links."}, 
		], 
		"logos": [
			{"id": "hex_core", "name": "Hex core", "shape": "hex", "mark": "dot"}, 
			{"id": "node_ring", "name": "Node ring", "shape": "ring", "mark": "cross"}, 
			{"id": "chip_square", "name": "Chip square", "shape": "square", "mark": "grid"}, 
			{"id": "signal_wave", "name": "Signal", "shape": "wave", "mark": "wave"}, 
			{"id": "prism", "name": "Prism", "shape": "diamond", "mark": "split"}, 
		], 
	}, 
	"music": {
		"label": "Music", 
		"accent": Color(0.702, 0.416, 0.949, 1.0), 
		"prefixes": [
			"Velvet", "Echo", "Neon", "Golden", "Wild", "Midnight", "Paper", "Silver", 
			"Electric", "Crimson", "Static", "Lunar", "Riot", "Sable", "Cobalt", 
			"Amber", "Hollow", "Feral", "Glass", "Iron", "Marble", "Opal", "Phantom", 
			"Quiet", "Ruby", "Saffron", "Thunder", "Umbra", "Vagrant", "Wire", 
			"Zephyr", "Blackbird", "Cinder", "Drift", "Ember", "Fable", "Grain", 
			"Halo", "Ivory", "Junction", 
		], 
		"suffixes": [
			"Records", "Studio", "Sessions", "Sound", "Collective", "Tapes", "Audio", 
			"Rooms", "House", "Recordings", "Music", "Society", "Works", "Label", 
			"Club", "Circuit", "Broadcast", "Archive", "Cassette", "Ensemble", 
			"Foundry", "Groove", "Union", "Wave", "Vinyl", "Chorus", 
		], 
		"briefs": [
			"The album drops in six weeks. The site has to be loud, dark, and hold the tour dates without a mess.", 
			"We book studio time and nobody can find the rates. That is the whole problem.", 
			"Three artists on the label, three very different sounds. One site, but it must not flatten them.", 
			"The tour sold out and we still have people asking where to buy tickets. Make that impossible to miss.", 
			"Vinyl press, merch, and a mailing list. Music first, shop second, but both visible.", 
		], 
		"headers": [
			{"id": "tour_bar", "name": "Tour bar", "kind": "split", "note": "Logo left, tour and shop links right."}, 
			{"id": "cover_overlay", "name": "Cover overlay", "kind": "overlay", "note": "Album art behind a transparent nav."}, 
			{"id": "marquee", "name": "Marquee", "kind": "banner", "note": "Full-width band with the release date."}, 
			{"id": "stage_center", "name": "Stage centre", "kind": "centered", "note": "Big centred name, links below."}, 
			{"id": "ticker_top", "name": "Ticker", "kind": "stacked", "note": "Scrolling date strip above the bar."}, 
		], 
		"sections": [
			{"id": "release_grid", "name": "Release grid", "kind": "grid", "note": "Album covers in a grid."}, 
			{"id": "track_list", "name": "Tracklist", "kind": "list", "note": "Numbered tracks with play buttons."}, 
			{"id": "tour_dates", "name": "Tour dates", "kind": "table", "note": "Date, city, venue, ticket link."}, 
			{"id": "artist_hero", "name": "Artist hero", "kind": "hero", "note": "One portrait, one sentence, one button."}, 
			{"id": "photo_wall", "name": "Live wall", "kind": "gallery", "note": "Concert photographs, edge to edge."}, 
		], 
		"footers": [
			{"id": "label_columns", "name": "Label columns", "kind": "columns", "note": "Artists, shop, press, contact."}, 
			{"id": "mailing", "name": "Mailing list", "kind": "newsletter", "note": "Email field for the next drop."}, 
			{"id": "streaming", "name": "Streaming row", "kind": "social", "note": "Centred logo, streaming platform icons."}, 
			{"id": "quiet_credit", "name": "Quiet credit", "kind": "minimal", "note": "One line, label and year."}, 
			{"id": "wordmark", "name": "Wordmark", "kind": "big", "note": "Huge name filling the bottom."}, 
		], 
		"logos": [
			{"id": "vinyl", "name": "Vinyl", "shape": "ring", "mark": "dot"}, 
			{"id": "note_circle", "name": "Note badge", "shape": "circle", "mark": "note"}, 
			{"id": "amp_square", "name": "Amp", "shape": "square", "mark": "bar"}, 
			{"id": "sound_wave", "name": "Waveform", "shape": "wave", "mark": "wave"}, 
			{"id": "pick", "name": "Plectrum", "shape": "shield", "mark": "split"}, 
		], 
	}, 
	"fashion": {
		"label": "Clothing & fashion", 
		"accent": Color(0.949, 0.482, 0.643, 1.0), 
		"prefixes": [
			"Atelier", "Maison", "Ivory", "Noir", "Linen", "Modé", "Aurore", "Calico", 
			"Verso", "Pale", "Étoile", "Muse", "Sable", "Lisière", "Cambre", "Drapé", 
			"Coton", "Serge", "Percale", "Tweed", "Organza", "Velours", "Camée", 
			"Filature", "Aiguille", "Ourlet", "Passementerie", "Alcove", "Marguerite", 
			"Ondine", "Havane", "Céruse", "Ombre", "Soie", "Grège", "Ganse", 
			"Bastide", "Rivière", "Clairière", "Tulle", 
		], 
		"suffixes": [
			"Paris", "Couture", "Milano", "Wardrobe", "Berlin", "Threads", 
			"Collection", "Boutique", "Studio", "Atelier", "Maison", "Society", 
			"House", "Label", "Édition", "Archive", "Gallery", "Room", "Line", 
			"Series", "Workshop", "Salon", "Rive", "Court", "Cabinet", "Étage", 
		], 
		"briefs": [
			"The autumn collection is shot and edited. I need somewhere to put it that does not look like a supermarket.", 
			"We sell online only. Big images, few words, and a basket that is never more than one click away.", 
			"Our pieces are expensive and handmade. The site currently makes them look cheap, which is the opposite of the problem.", 
			"A lookbook, a size guide, and a shop. That order matters more than anything else.", 
			"We are opening a second boutique. The site has to carry both addresses without becoming a directory.", 
		], 
		"headers": [
			{"id": "editorial", "name": "Editorial bar", "kind": "minimal", "note": "Thin, wide letter spacing, nothing else."}, 
			{"id": "lookbook_cover", "name": "Lookbook cover", "kind": "overlay", "note": "Full-bleed image with the nav on top."}, 
			{"id": "boutique_split", "name": "Boutique bar", "kind": "split", "note": "Logo left, shop and basket right."}, 
			{"id": "runway_center", "name": "Runway centre", "kind": "centered", "note": "Centred logotype, links underneath."}, 
			{"id": "season_strip", "name": "Season strip", "kind": "stacked", "note": "Free-delivery strip above the bar."}, 
		], 
		"sections": [
			{"id": "product_grid", "name": "Product grid", "kind": "grid", "note": "Garments in a grid with prices."}, 
			{"id": "lookbook", "name": "Lookbook", "kind": "gallery", "note": "Full-height photographs, no captions."}, 
			{"id": "piece_hero", "name": "Piece hero", "kind": "hero", "note": "One garment, a short line, a buy button."}, 
			{"id": "size_columns", "name": "Care columns", "kind": "columns", "note": "Fabric, sizing, delivery in three columns."}, 
			{"id": "season_carousel", "name": "Season carousel", "kind": "carousel", "note": "Looks sliding one after another."}, 
		], 
		"footers": [
			{"id": "shop_columns", "name": "Shop columns", "kind": "columns", "note": "Shop, care, stores, legal."}, 
			{"id": "signature", "name": "Signature", "kind": "minimal", "note": "One centred line under a hairline."}, 
			{"id": "list_signup", "name": "Private list", "kind": "newsletter", "note": "Email field for early access."}, 
			{"id": "store_map", "name": "Store map", "kind": "map", "note": "Map block with the boutique address."}, 
			{"id": "house_mark", "name": "House mark", "kind": "big", "note": "Oversized logotype across the bottom."}, 
		], 
		"logos": [
			{"id": "monogram", "name": "Monogram", "shape": "square", "mark": "monogram"}, 
			{"id": "thread_ring", "name": "Thread ring", "shape": "ring", "mark": "thread"}, 
			{"id": "petal", "name": "Petal", "shape": "wave", "mark": "leaf"}, 
			{"id": "seal", "name": "Wax seal", "shape": "circle", "mark": "star"}, 
			{"id": "facet", "name": "Facet", "shape": "diamond", "mark": "split"}, 
		], 
	}, 
	"realestate": {
		"label": "Real estate", 
		"accent": Color(0.325, 0.647, 0.549, 1.0), 
		"prefixes": [
			"Aurel", "Northgate", "Pierre", "Belvedere", "Hallmark", "Cedar", 
			"Marlow", "Kingsley", "Rivage", "Ashford", "Solene", "Granville", 
			"Vantage", "Ambleside", "Bellevue", "Carrington", "Dunmore", "Eastbrook", 
			"Fairhaven", "Greystone", "Highbury", "Inverness", "Jubilee", "Kensworth", 
			"Langford", "Merrick", "Norwood", "Oakhurst", "Prescott", "Queensbury", 
			"Ravenswood", "Stanmore", "Thornbury", "Ulverton", "Vauclair", "Westmere", 
			"Ivry", "Bréval", "Chantevent", "Domaine", 
		], 
		"suffixes": [
			"Immobilier", "Estates", "Properties", "Realty", "Residences", "Partners", 
			"Homes", "Group", "Assets", "Holdings", "Patrimoine", "Agency", 
			"Development", "Foncier", "Investments", "Advisors", "Company", "Trust", 
			"Collection", "Portfolio", "Chambers", "Courtyard", "Domaine", "Habitat", 
			"Living", "Quarter", 
		], 
		"briefs": [
			"Buyers search on their phone at eleven at night. If the listings are not readable there, we lose them.", 
			"We handle rentals and sales and the two get confused constantly. The site must separate them at a glance.", 
			"A new development, forty apartments, off-plan. People need floor plans and a way to book a viewing.", 
			"Our agents each have a patch. The site should make it obvious who to call for which street.", 
			"Trust is the whole business. The site has to look established, not like a shopfront that opened last week.", 
		], 
		"headers": [
			{"id": "agency_bar", "name": "Agency bar", "kind": "split", "note": "Logo left, buy/rent/sell links right."}, 
			{"id": "search_banner", "name": "Search banner", "kind": "banner", "note": "Wide block with the search field inside."}, 
			{"id": "contact_strip", "name": "Contact strip", "kind": "stacked", "note": "Phone number strip above the bar."}, 
			{"id": "estate_center", "name": "Estate centre", "kind": "centered", "note": "Centred crest, links underneath."}, 
			{"id": "district_view", "name": "District view", "kind": "overlay", "note": "Skyline photo with the nav floating over."}, 
		], 
		"sections": [
			{"id": "listing_grid", "name": "Listing grid", "kind": "grid", "note": "Property cards with price and surface."}, 
			{"id": "featured_hero", "name": "Featured hero", "kind": "hero", "note": "One property, its price, a viewing button."}, 
			{"id": "listing_rows", "name": "Listing rows", "kind": "list", "note": "One property per row, photo on the left."}, 
			{"id": "agent_columns", "name": "Agent columns", "kind": "columns", "note": "Three agents with their districts."}, 
			{"id": "price_table", "name": "Price table", "kind": "table", "note": "Type, surface, floor, price."}, 
		], 
		"footers": [
			{"id": "office_map", "name": "Office map", "kind": "map", "note": "Map with the office address."}, 
			{"id": "service_columns", "name": "Service columns", "kind": "columns", "note": "Buy, rent, sell, legal."}, 
			{"id": "licence_line", "name": "Licence line", "kind": "minimal", "note": "One line with the agency number."}, 
			{"id": "alert_signup", "name": "Property alerts", "kind": "newsletter", "note": "Email field for new listings."}, 
			{"id": "crest", "name": "Crest block", "kind": "big", "note": "Large crest with the offices listed."}, 
		], 
		"logos": [
			{"id": "roof", "name": "Roofline", "shape": "shield", "mark": "roof"}, 
			{"id": "key_circle", "name": "Key badge", "shape": "circle", "mark": "key"}, 
			{"id": "column_square", "name": "Colonnade", "shape": "square", "mark": "grid"}, 
			{"id": "estate_hex", "name": "Estate hex", "shape": "hex", "mark": "roof"}, 
			{"id": "horizon", "name": "Horizon", "shape": "wave", "mark": "bar"}, 
		], 
	}, 
	"adult": {
		"label": "Adult content", 
		"accent": Color(0.878, 0.259, 0.502, 1.0), 
		"prefixes": [
			"Velour", "Lush", "Nocturne", "Silk", "Ember", "Rouge", "Amber", "Sultry", 
			"Aphrodite", "Obsidian", "Vixen", "Divine", "Sable", "Carmine", "Opaline", 
			"Nocturnal", "Petal", "Mirage", "Solstice", "Tempest", "Vespers", 
			"Whisper", "Ardent", "Bijou", "Cendre", "Delirium", "Enclave", "Fauve", 
			"Gloss", "Halcyon", "Idyll", "Jasmine", "Kismet", "Lucent", "Mystique", 
			"Nectar", "Onyx", "Plush", "Reverie", "Serein", 
		], 
		"suffixes": [
			"Club", "Lounge", "Studios", "Suite", "Society", "Room", "Boudoir", 
			"Collective", "House", "Salon", "Circle", "Atelier", "Cabinet", "Chamber", 
			"Den", "Gallery", "Loft", "Parlour", "Quarters", "Retreat", "Sanctuary", 
			"Terrace", "Vault", "Villa", "Wing", "Nights", 
		], 
		"briefs": [
			"Members pay monthly and half of them cannot find the login. That is money walking out of the door.", 
			"The age gate has to be the first thing anyone sees, and it has to look deliberate rather than bolted on.", 
			"We are a small studio with a paid tier. Dark, expensive-looking, and absolutely not tacky.", 
			"Creators keep their own pages under our roof. One shell, many rooms, and a subscription button that never hides.", 
			"Everything is behind the paywall, so the public page has to sell the idea, not the content.", 
		], 
		"headers": [
			{"id": "member_bar", "name": "Member bar", "kind": "split", "note": "Logo left, join and log-in on the right."}, 
			{"id": "age_gate", "name": "Age gate", "kind": "banner", "note": "Full-width 21+ confirmation band."}, 
			{"id": "velvet_center", "name": "Velvet centre", "kind": "centered", "note": "Centred mark on a dark field."}, 
			{"id": "night_overlay", "name": "Night overlay", "kind": "overlay", "note": "Deep gradient with the nav on top."}, 
			{"id": "discreet", "name": "Discreet bar", "kind": "minimal", "note": "Almost invisible until you scroll."}, 
		], 
		"sections": [
			{"id": "creator_grid", "name": "Creator grid", "kind": "grid", "note": "Locked cards with a subscribe overlay."}, 
			{"id": "tier_table", "name": "Tier table", "kind": "table", "note": "Membership tiers side by side."}, 
			{"id": "feature_hero", "name": "Featured hero", "kind": "hero", "note": "One creator, one line, one button."}, 
			{"id": "teaser_gallery", "name": "Teaser gallery", "kind": "gallery", "note": "Blurred previews in a mosaic."}, 
			{"id": "benefit_columns", "name": "Benefit columns", "kind": "columns", "note": "Three reasons to subscribe."}, 
		], 
		"footers": [
			{"id": "legal_columns", "name": "Legal columns", "kind": "columns", "note": "Terms, 2257, billing, support."}, 
			{"id": "discreet_line", "name": "Discreet line", "kind": "minimal", "note": "One line with the billing name."}, 
			{"id": "members_signup", "name": "Members list", "kind": "newsletter", "note": "Email field for new drops."}, 
			{"id": "social_dark", "name": "Dark socials", "kind": "social", "note": "Centred mark with the socials."}, 
			{"id": "house_block", "name": "House block", "kind": "big", "note": "Large mark with the studio name."}, 
		], 
		"logos": [
			{"id": "heart", "name": "Heart", "shape": "circle", "mark": "heart"}, 
			{"id": "lips_wave", "name": "Curve", "shape": "wave", "mark": "wave"}, 
			{"id": "mask", "name": "Masquerade", "shape": "shield", "mark": "mask"}, 
			{"id": "diamond_night", "name": "Night facet", "shape": "diamond", "mark": "split"}, 
			{"id": "key_ring", "name": "Keyhole", "shape": "ring", "mark": "key"}, 
		], 
	}, 
}

const SLOT_ORDER: = ["header", "section", "footer", "logo"]

const TextCatalog = preload("res://src/services/text_catalog.gd")
const UiPreferences = preload("res://src/services/ui_preferences.gd")







static func _tr(key: String, fallback: String) -> String:
	return TextCatalog.ui_text(key, fallback)



static func get_category(category_id: String) -> Dictionary:
	var category = CATEGORIES.get(category_id, null)
	if typeof(category) != TYPE_DICTIONARY:
		return CATEGORIES[CATEGORY_ORDER[0]]
	return category

static func category_label(category_id: String) -> String:
	var fallback: = str(get_category(category_id).get("label", category_id))
	return _tr("freelance.category.%s" % category_id, fallback)

static func category_accent(category_id: String) -> Color:
	return get_category(category_id).get("accent", Color(0.6, 0.6, 0.6, 1.0))



static func components(category_id: String, slot: String) -> Array:
	var raw = get_category(category_id).get(slot + "s", [])
	return raw if typeof(raw) == TYPE_ARRAY else []

static func component(category_id: String, slot: String, component_id: String) -> Dictionary:
	for entry in components(category_id, slot):
		if typeof(entry) == TYPE_DICTIONARY and str(entry.get("id", "")) == component_id:
			return entry
	return {}

static func component_name(category_id: String, slot: String, component_id: String) -> String:
	var entry: = component(category_id, slot, component_id)
	if entry.is_empty():
		return "—"
	return _tr(
		"freelance.component.%s.%s.%s" % [category_id, slot, component_id], 
		str(entry.get("name", "—"))
	)

static func component_note(category_id: String, slot: String, component_id: String) -> String:
	var entry: = component(category_id, slot, component_id)
	if entry.is_empty():
		return ""
	return _tr(
		"freelance.note.%s.%s.%s" % [category_id, slot, component_id], 
		str(entry.get("note", ""))
	)

static func color_entry(color_id: String) -> Dictionary:
	var entry = COLORS.get(color_id, null)
	return entry if typeof(entry) == TYPE_DICTIONARY else COLORS[COLOR_ORDER[0]]

static func color_of(color_id: String) -> Color:
	return color_entry(color_id).get("color", Color(0.5, 0.5, 0.5, 1.0))

static func color_label(color_id: String) -> String:
	return _tr("freelance.color.%s" % color_id, str(color_entry(color_id).get("label", color_id)))



static func identity_count() -> int:
	return FIRST_NAMES.size() * LAST_NAMES.size()

static func company_count(category_id: String) -> int:
	var category: = get_category(category_id)
	var prefixes: Array = category.get("prefixes", [])
	var suffixes: Array = category.get("suffixes", [])
	return prefixes.size() * suffixes.size()



static func company_pool(category_id: String) -> Array:
	var category: = get_category(category_id)
	var prefixes: Array = category.get("prefixes", [])
	var suffixes: Array = category.get("suffixes", [])
	var pool: = []
	for prefix in prefixes:
		for suffix in suffixes:
			pool.append("%s %s" % [prefix, suffix])
	return pool

static func company_name(category_id: String, rng: RandomNumberGenerator) -> String:
	var category: = get_category(category_id)
	var prefixes: Array = category.get("prefixes", [])
	var suffixes: Array = category.get("suffixes", [])
	var prefix: = str(prefixes[rng.randi() % prefixes.size()])
	var suffix: = str(suffixes[rng.randi() % suffixes.size()])
	return "%s %s" % [prefix, suffix]

static func first_name(rng: RandomNumberGenerator) -> String:
	return str(FIRST_NAMES[rng.randi() % FIRST_NAMES.size()])

static func last_name(rng: RandomNumberGenerator) -> String:
	return str(LAST_NAMES[rng.randi() % LAST_NAMES.size()])



static func pick_brief(category_id: String, rng: RandomNumberGenerator) -> int:
	var briefs: Array = get_category(category_id).get("briefs", [])
	if briefs.is_empty():
		return -1
	return rng.randi() % briefs.size()

static func brief_text(category_id: String, index: int) -> String:
	var briefs: Array = get_category(category_id).get("briefs", [])
	if briefs.is_empty() or index < 0 or index >= briefs.size():
		return ""
	return _tr("freelance.brief.%s.%d" % [category_id, index], str(briefs[index]))

static func brief_count(category_id: String) -> int:
	var briefs: Array = get_category(category_id).get("briefs", [])
	return briefs.size()



static func pick_color_pair(rng: RandomNumberGenerator) -> Array:
	var first: = str(COLOR_ORDER[rng.randi() % COLOR_ORDER.size()])
	var second: = first
	var guard: = 0
	while guard < 24:
		second = str(COLOR_ORDER[rng.randi() % COLOR_ORDER.size()])
		if second != first and _color_gap(first, second) > 0.28:
			break
		guard += 1
	if second == first:
		second = str(COLOR_ORDER[(COLOR_ORDER.find(first) + 7) % COLOR_ORDER.size()])
	return [first, second]




static func _color_gap(a: String, b: String) -> float:
	var first: = color_of(a)
	var second: = color_of(b)
	var dr: = first.r - second.r
	var dg: = first.g - second.g
	var db: = first.b - second.b
	return sqrt(dr * dr * 0.5 + dg * dg * 0.8 + db * db * 0.3)

static func pick_component(category_id: String, slot: String, rng: RandomNumberGenerator) -> String:
	var entries: = components(category_id, slot)
	if entries.is_empty():
		return ""
	var entry: Dictionary = entries[rng.randi() % entries.size()]
	return str(entry.get("id", ""))

static func initials(first: String, last: String) -> String:
	var a: = first.strip_edges()
	var b: = last.strip_edges()
	var text: = ""
	if not a.is_empty():
		text += a.substr(0, 1).to_upper()
	if not b.is_empty():
		text += b.substr(0, 1).to_upper()
	return text if not text.is_empty() else "?"

static func company_initials(company: String) -> String:
	var words: = company.strip_edges().split(" ", false)
	var text: = ""
	for word in words:
		if str(word).is_empty():
			continue
		text += str(word).substr(0, 1).to_upper()
		if text.length() >= 2:
			break
	return text if not text.is_empty() else "W"
