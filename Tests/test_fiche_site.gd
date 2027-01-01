extends Node

## Les LIEUX de la région (FicheSite) : ce qu'ils déclarent, et comment les écrans s'y
## raccrochent. Un site est une donnée pure — il désigne une ville ou un donjon, et les
## règles (Repos, Marche, DefinitionsPersonnage) restent la seule source de vérité.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	# ⚠️⚠️ CHAQUE ESSAI REPART DU SYSTÈME DU PROJET (24 déc. 2026) : un fichier qui pose un autre système
	# et se fait interrompre par une assertion ne le rend JAMAIS, et tous les fichiers suivants héritent du sien.
	GameState.systeme_de_regles = GameConstants.SYSTEME_DE_REGLES
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	if echecs.is_empty():
		print("OK : ", nom_test)
		return
	for message in echecs:
		push_error("%s -> %s" % [nom_test, message])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [nom_test, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(valeur: Variant, attendu: Variant, message: String) -> void:
	if valeur != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(valeur)])


## Un site bricolé de toutes pièces, pour tester un cas précis sans dépendre des .tres
func _creer_site_bidon(nom: String) -> FicheSite:
	var site := FicheSite.new()
	site.id = nom.to_lower().replace(" ", "_")
	site.nom = nom
	return site


func _isoler_sauvegardes() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	Options.chemin = "user://sauvegardes_test" + "/options_test.cfg"  # ⚠️ le fichier des options aussi : sinon le test lit le réglage du JOUEUR
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Test sites"


func _rendre_les_sauvegardes() -> void:
	GameState.dossier_sauvegardes = GameState.DOSSIER_SAUVEGARDES_DEFAUT
	Options.chemin = Options.CHEMIN_DEFAUT  # ⚠️ le fichier des options aussi : sinon le test lit le réglage du JOUEUR
	GameState.slot_actuel = GameState.SLOT_AUCUN
	GameState.nom_sauvegarde_actuelle = ""
	GameState.reinitialiser_partie()


## ==============================================================================
## 1. LES LIEUX DU PROJET
## ==============================================================================

## Demande de l'auteur : le champ competence d'un lieu se CHOISIT dans la liste du catalogue (comme pour
## FicheArtisanat et les événements de voyage), plus une case de texte libre où une faute de frappe ne se
## verrait qu'en jeu.
func test_le_menu_des_competences_d_un_lieu() -> void:
	_debut("Le champ competence d'un lieu propose la liste du catalogue")
	var site := FicheSite.new()
	var script: Script = site.get_script()
	_verifier(
		script != null and str(script.source_code).begins_with("@tool"),
		"FicheSite est @tool, sinon l'inspecteur n'appelle jamais son menu"
	)
	var attendu: Array[String] = []
	for id in Competences.get_ids():
		attendu.append(str(id))
	_verifier(not attendu.is_empty(), "Le catalogue des compétences porte des entrées")
	var propose := ""
	for propriete in site.get_property_list():
		if str(propriete.get("name", "")) == "competence":
			propose = str(propriete.get("hint_string", ""))
	_egal(propose, ",".join(attendu), "Le menu de competence propose exactement les compétences du catalogue")
	_fin("Le champ competence d'un lieu propose la liste du catalogue")


func test_sites_du_projet() -> void:
	_debut("Les sites sont trouvés tout seuls")

	var sites := DefinitionsSites.get_tous()
	_verifier(sites.size() >= 2, "Le dossier %s contient au moins une ville et un donjon (vu : %d)" % [
		DefinitionsSites.DOSSIER_SITES, sites.size()
	])

	var cendregarde := DefinitionsSites.get_site("cendregarde")
	_verifier(cendregarde != null, "Cendregarde est retrouvable par son identifiant")
	_verifier(cendregarde != null and cendregarde.nom == "Cendregarde", "…et porte son nom")
	_verifier(cendregarde != null and cendregarde.est_une_ville(), "…et c'est une ville")

	_egal(DefinitionsSites.get_site("ville_qui_n_existe_pas"), null, "Un identifiant inconnu ne renvoie rien")
	_egal(DefinitionsSites.get_site(""), null, "Un identifiant vide ne renvoie rien non plus")

	var depart := DefinitionsSites.get_site_de_depart()
	_verifier(depart != null, "Il y a un site de départ")
	_verifier(depart != null and depart.id == "cendregarde", "C'est Cendregarde qui accueille la nouvelle partie")

	var villes := DefinitionsSites.get_villes()
	var donjons := DefinitionsSites.get_donjons()
	# ⚠️⚠️ ON NE FIGE PAS LE NOMBRE DE LIEUX (24 déc. 2026) : cet essai réclamait « une ville, un donjon »,
	# et il est tombé le jour où l'auteur a ajouté une seconde ville. Ce qui doit être vrai, c'est que le
	# DOSSIER se lit, que chaque lieu se range dans son genre, et que Cendregarde est de ceux-là.
	_verifier(
		not villes.is_empty(),
		"Le dossier %s a ses villes (%d : %s)" % [
			DefinitionsSites.DOSSIER_SITES, villes.size(),
			", ".join(PackedStringArray(villes.map(func(v): return v.id)))
		]
	)
	_verifier(not donjons.is_empty(), "…et ses donjons (%d)" % donjons.size())
	_verifier(
		villes.size() + donjons.size() <= sites.size(),
		"Chaque lieu est une ville ou un donjon (%d + %d sur %d)" % [villes.size(), donjons.size(), sites.size()]
	)
	_verifier(villes.any(func(v): return v.id == "cendregarde"), "Cendregarde est une ville du catalogue")
	_verifier(donjons[0].est_un_donjon(), "Le premier donjon est bien un donjon")
	_verifier(not donjons[0].get_titre().is_empty(), "Le donjon a un nom à afficher")

	_fin("Les sites sont trouvés tout seuls")


## ==============================================================================
## 2. LES VOYAGES ENTRE LIEUX
## ==============================================================================

func test_voyages_entre_sites() -> void:
	var titre := "Les voyages entre lieux : la joignabilité vient du chemin hexagonal"
	_debut(titre)

	var region := DefinitionsRegions.get_region_par_defaut()
	_verifier(region != null and region.get_sites().size() >= 2, "La région par défaut déclare au moins deux lieux")
	if region == null or region.get_sites().size() < 2:
		_fin(titre)
		return
	var lieu := region.get_sites()[0]
	var autre := region.get_sites()[1]

	# Chaque lieu porte une CASE de la grille de sa région (plus de pixels, plus de liste de voisins).
	for site in region.get_sites():
		_verifier(
			region.est_dans_la_grille(site.case_carte),
			"Le lieu « %s » est sur la grille de la région (%s)" % [site.nom, site.case_carte]
		)

	# Le chemin hexagonal est une relation de terrain, pas une table de liens orientés : le retour existe dès
	# que l'aller existe.
	_verifier(
		Voyage.est_joignable(region, lieu.case_carte, autre.case_carte),
		"Un chemin relie les deux premiers lieux de la région"
	)
	_verifier(
		Voyage.est_joignable(region, autre.case_carte, lieu.case_carte),
		"…et le retour existe aussi : la route n'est plus orientée par une liste"
	)
	_verifier(
		Voyage.duree_heures(region, lieu.case_carte, autre.case_carte) > 0.0,
		"Le trajet coûte des heures de marche"
	)
	_egal(Voyage.duree_heures(region, lieu.case_carte, lieu.case_carte), 0.0, "Sur place, la marche est nulle")
	var hors_grille := Vector2i(-5, -5)
	_verifier(
		not Voyage.est_joignable(region, lieu.case_carte, hors_grille),
		"Une case hors de la grille n'est joignable depuis rien"
	)

	# Le graphe de liens déclarés a disparu : ni `voisins` sur la fiche, ni `peut_aller`/`get_voisins` au catalogue.
	_verifier(FicheSite.new().get("voisins") == null, "FicheSite n'a plus de champ voisins")
	var catalogue: Object = DefinitionsSites.new()
	_verifier(
		not catalogue.has_method("peut_aller"),
		"DefinitionsSites n'a plus peut_aller : la route se demande à Voyage"
	)
	_verifier(not catalogue.has_method("get_voisins"), "…ni get_voisins")

	_fin(titre)


## ==============================================================================
## 3. CE QUE LE LIEU PROPOSE
## ==============================================================================

func test_services_du_lieu() -> void:
	_debut("Les services d'un lieu")

	var ville := DefinitionsSites.get_site("cendregarde")
	_verifier(ville != null, "Cendregarde existe")
	if ville == null:
		_fin("Les services d'un lieu")
		return

	_verifier(ville.has_guild, "On y trouve la guilde")
	_verifier(ville.a_un_service("guilde"), "…et elle le dit par son identifiant")
	_verifier(ville.a_un_service("auberge"), "…de même pour l'auberge")
	_verifier(ville.a_un_service("marchand"), "…et pour le marchand")
	_verifier(ville.a_un_service("entrainement"), "…et pour l'entraînement")
	_verifier(ville.a_un_service("temple"), "Cendregarde a maintenant un temple")
	_verifier(ville.has_temple, "…et le dit franchement")
	_verifier(not ville.a_un_service("n_importe_quoi"), "Un service inconnu est refusé")

	# Un donjon, lui, n'offre aucun service de ville
	var donjon := DefinitionsSites.get_donjons()[0]
	_verifier(not donjon.a_un_service("auberge"), "On ne dort pas dans un donjon")
	_verifier(not donjon.est_une_ville(), "…ce n'est pas une ville")

	_fin("Les services d'un lieu")


## ==============================================================================
## 3. L'AUBERGE DU LIEU : QUALITÉS ET PRIX
## ==============================================================================

func test_auberge_du_lieu() -> void:
	_debut("L'auberge suit son lieu")

	var ville := DefinitionsSites.get_site("cendregarde")
	_verifier(ville != null, "Cendregarde existe")
	if ville == null:
		_fin("L'auberge suit son lieu")
		return

	# ⚠️⚠️ LES QUALITÉS DE L'AUBERGE SUIVENT LE LIEU, ELLES NE SONT PAS FIGÉES (24 déc. 2026) : cet essai
	# réclamait « trois qualités, pas d'écurie », et il est tombé le jour où l'auteur a ouvert l'écurie de
	# Cendregarde. Ce qui doit être vrai : la liste est un SOUS-ENSEMBLE des qualités que les règles
	# connaissent (et un lieu qui n'en déclare aucune les propose toutes — vérifié juste après).
	var qualites := ville.get_qualites_auberge()
	var ids: Array[String] = []
	for qualite in qualites:
		ids.append(qualite.id)
	_verifier(
		not qualites.is_empty(),
		"L'auberge de Cendregarde propose ses qualités (%d : %s)" % [qualites.size(), ", ".join(ids)]
	)
	for id in ids:
		_verifier(
			Repos.get_qualite(id) != null,
			"Chaque qualité proposée existe dans les règles (« %s »)" % id
		)

	# Un lieu sans choix déclaré propose tout ce que les règles connaissent
	var bidon := _creer_site_bidon("Bourgade")
	_egal(bidon.get_qualites_auberge().size(), Repos.get_qualites().size(), "Sans choix déclaré : toutes les qualités")

	# Prix normal
	var dortoir := Repos.get_qualite("dortoir")
	_egal(ville.get_prix_auberge(dortoir, 4), 20, "Dortoir pour quatre : 5 po × 4")

	# Un lieu isolé peut majorer ses prix (1.5 = 50 % plus cher)
	bidon.majoration_prix_auberge = 1.5
	_egal(bidon.get_prix_auberge(dortoir, 4), 32, "Avec 50 % de plus : 8 po × 4")
	_egal(Repos.cout_total(dortoir, 4, 1.5), 32, "Les règles savent appliquer la majoration")
	_egal(Repos.get_texte_cout(dortoir, 4, 1.5), "8 po × 4 = 32 po", "…et l'afficher : %s" % Repos.get_texte_cout(dortoir, 4, 1.5))
	_egal(Repos.get_texte_cout(dortoir, 4), "5 po × 4 = 20 po", "Sans majoration, le prix des règles")

	_fin("L'auberge suit son lieu")


## ==============================================================================
## 4. LE MARCHAND DU LIEU
## ==============================================================================

## ⭐ LE MARCHAND D'UN LIEU, DANS LE MODÈLE DES BOUTIQUES : le lieu déclare ses BOUTIQUES (des .tres
## de FicheBoutique), et un lieu qui n'en déclare aucune reçoit un ÉTAL — plus jamais un assortiment
## automatique (l'ancienne liste `merchant` n'existe plus).
func test_marchand_du_lieu() -> void:
	_debut("Le marchand suit son lieu")

	var ville := DefinitionsSites.get_site("cendregarde")
	_verifier(ville != null, "Cendregarde existe")
	if ville == null:
		_fin("Le marchand suit son lieu")
		return

	# Le marchand de Cendregarde est maintenant une BOUTIQUE : un .tres de res://Resources/Shops.
	var boutiques := Marche.get_boutiques(ville)
	# ⚠️⚠️ LE NOMBRE N'EST PAS VERROUILLÉ (18 déc. 2026) : un lieu peut déclarer PLUSIEURS marchands —
	# Cendregarde en a quatre depuis que l'auteur s'y est fait un marché, une épicerie, un apothicaire
	# et un bazar. Ce qui compte ici est le MÉCANISME : le lieu DÉCLARE ses boutiques (et non plus un
	# assortiment fabriqué), et la première de la liste est le marché de la ville.
	_verifier(boutiques.size() >= 1, "Cendregarde déclare ses boutiques (%d)" % boutiques.size())
	var marchand := boutiques[0]
	_verifier(marchand.id == "cendregarde_marchand", "…celle de son marchand (%s)" % marchand.id)
	_egal(marchand.site_id, "cendregarde", "…qui sait de quel lieu il vient")
	_verifier(marchand.a_du_stock_a_l_ouverture(), "…et il a de la marchandise : ce n'est pas un étal")

	# Son état part de sa définition, et l'achat se fait LÀ — sur l'objet du rayon, dont on emporte
	# une copie (c'est la règle du rayon : il n'est jamais vidé par ce qu'on emporte).
	var etat := Boutique.depuis(marchand)
	_egal(etat.stock.size(), marchand.stock_initial.size(), "Son état part de son rayon déclaré")
	var item: FicheItem = marchand.stock_initial[0]["item"]
	_verifier(item.nom.length() > 0, "L'objet a un nom : %s" % item.nom)
	_verifier(item.valeur_or > 0, "…et un prix")

	var achat := etat.acheter(marchand, item, 1000)
	_verifier(achat["succes"], "On peut acheter chez le marchand du lieu")
	_verifier(achat["item"] != null and achat["item"] != item, "…et l'objet reçu est une copie")

	# Le catalogue général du projet reste une SOURCE de données (pour écrire un rayon) : il n'est
	# plus servi automatiquement à un lieu qui n'aurait rien déclaré.
	_verifier(Marche.get_catalogue().size() >= 1, "Le catalogue général reprend les objets du projet")

	_fin("Le marchand suit son lieu")


## ==============================================================================
## 5. LE LIEU SE SAUVEGARDE
## ==============================================================================

func test_lieu_sauvegarde() -> void:
	_debut("Le lieu est sauvegardé")
	_isoler_sauvegardes()

	var ville := DefinitionsSites.get_site("cendregarde")
	GameState.site_actuel = ville
	_verifier(GameState.sauvegarder_partie(), "La partie se sauvegarde")

	# On repart d'ailleurs : le chargement doit nous remettre à Cendregarde
	GameState.site_actuel = null
	_verifier(GameState.charger_partie(), "La partie se recharge")
	_verifier(GameState.site_actuel != null, "Le lieu est restauré")
	_verifier(GameState.site_actuel != null and GameState.site_actuel.id == "cendregarde", "…c'est bien Cendregarde")

	# Un lieu supprimé depuis ne doit pas casser le chargement
	var save: SaveData = ResourceLoader.load(GameState.chemin_slot(8), "", ResourceLoader.CACHE_MODE_IGNORE)
	_verifier(save != null, "La sauvegarde est lisible")
	if save != null:
		save.site_actuel_id = "site_disparu"
		ResourceSaver.save(save, GameState.chemin_slot(8))
		GameState.site_actuel = null
		_verifier(GameState.charger_partie(), "Une sauvegarde citant un lieu inconnu se charge quand même")
		_egal(GameState.site_actuel, null, "Le lieu inconnu ne remonte pas : le jeu repartira du site de départ")

	_rendre_les_sauvegardes()
	_fin("Le lieu est sauvegardé")


## ==============================================================================
## 6. LE HUB SUIT SON LIEU
## ==============================================================================

func test_hub_du_lieu() -> void:
	_debut("Le hub suit son lieu")
	_isoler_sauvegardes()

	# Première ouverture : le hub résout le site de départ tout seul
	var hub := (load("res://Scenes/Hub/town_hub.tscn") as PackedScene).instantiate()
	add_child(hub)
	_verifier(GameState.site_actuel != null, "Le hub a résolu son lieu")
	_verifier(GameState.site_actuel != null and GameState.site_actuel.id == "cendregarde", "…au site de départ")

	var label_lieu: Label = hub.find_child("LabelLieu", true, false)
	_verifier(label_lieu != null and label_lieu.text.contains("Cendregarde"), "Le hub affiche où l'on se trouve : %s" % (label_lieu.text if label_lieu != null else ""))

	for nom_bouton in ["GestionEquipe", "Auberge", "Marchand", "TrainingGrounds", "Temple"]:
		var bouton: Button = hub.find_child(nom_bouton, true, false)
		_verifier(bouton != null and not bouton.disabled, "%s est ouvert à Cendregarde" % nom_bouton)

	remove_child(hub)
	hub.free()

	# Un lieu sans auberge ni marchand : les portes correspondantes se ferment
	var pauvre := _creer_site_bidon("Hameau")
	GameState.site_actuel = pauvre
	var hub_pauvre := (load("res://Scenes/Hub/town_hub.tscn") as PackedScene).instantiate()
	add_child(hub_pauvre)

	var auberge: Button = hub_pauvre.find_child("Auberge", true, false)
	var marchand: Button = hub_pauvre.find_child("Marchand", true, false)
	_verifier(auberge != null and auberge.disabled, "Pas d'auberge : la porte est fermée")
	_verifier(marchand != null and marchand.disabled, "Pas de marchand : la porte est fermée")
	_verifier(marchand != null and not marchand.tooltip_text.is_empty(), "…et la raison est écrite")

	remove_child(hub_pauvre)
	hub_pauvre.free()
	_rendre_les_sauvegardes()

	_fin("Le hub suit son lieu")

